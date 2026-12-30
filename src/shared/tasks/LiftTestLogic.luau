--!strict
--[[
Rules and physics of "Lift Test". Pure: no Roblox in here, fixed steps, the same input always gives the same result.
Lengths in cm: x along the top from its middle, height of the top at each leg. Angles in radians, positive = right side higher.
`roll()` gives numbers from 0 to 1 and is only used when a round is dealt.
]]
export type Roll = () -> number
export type Leg = { h: number, v: number, input: number, gain: number, push: number }
export type ItemKind = "cup" | "screens" | "semmel" | "plant" | "toolbox"
export type Item = {
	kind: ItemKind,
	x: number,
	v: number,
	home: number,
	half: number,
	grip: number, -- radians: up to here it stays where it is
	state: "on" | "gone",
	side: number, -- where it fell, -1 left, 1 right
	time: number, -- seconds since it fell or came back
}
export type Cup = {
	wave: number, -- angle of the coffee against the horizon
	speed: number,
	slope: number, -- angle of the coffee against the cup: this is what spills
	level: number, -- 1 full
	rest: number, -- seconds until it can spill again
	pour: number, -- seconds of pouring left
}
export type Trouble = { kind: "lean" | "drawer" | "sit", side: number, after: number }
export type Target = { h: number, trouble: Trouble? }
export type Round = {
	level: number,
	legs: { Leg },
	tilt: number,
	turning: number, -- speed of the tilt
	items: { Item },
	cup: Cup,
	targets: { Target },
	index: number,
	held: number, -- seconds inside the zone
	break_: number, -- short rest between two heights
	time: number, -- since this height was announced
	lean: { side: number, warn: number, left: number }?,
	drawer: { side: number, warn: number, out: number, shut: boolean }?,
	sit: number?, -- seconds left to sit down
	quiet: number, -- seconds since the last mistake
	left: number, -- time not simulated yet
	done: boolean,
	total: number,
}
export type Event = {
	what: "zone"
		| "tick"
		| "next"
		| "done"
		| "spill"
		| "fall"
		| "slam"
		| "late"
		| "warnLean"
		| "lean"
		| "leanEnd"
		| "warnDrawer"
		| "drawer"
		| "drawerShut"
		| "sit"
		| "back",
	mistake: boolean?,
	item: number?,
	side: number?,
}

local Logic = {}
Logic.MIN, Logic.MAX = 62, 128
Logic.SPAN = 150 -- between the legs
Logic.EDGE = 100 -- half of the top
Logic.STEP = 1 / 120
Logic.WARN = 1.1
Logic.DRAWER_OUT = 34
Logic.levels = {
	{
		speed = 6.5,
		soft = 0.28, -- seconds the motors need to start and stop
		zone = 4,
		hold = 2,
		spill = 11.5, -- degrees
		heights = 3,
		gain = 1,
		uneven = 4,
		items = { "cup" } :: { ItemKind },
	},
	{
		speed = 9,
		soft = 0.3,
		zone = 3,
		hold = 2,
		spill = 8.5,
		heights = 5,
		gain = 1.25,
		uneven = 7,
		items = { "screens", "cup", "semmel", "plant" } :: { ItemKind },
	},
	{
		speed = 10,
		soft = 0.3,
		zone = 3,
		hold = 2,
		spill = 8.5,
		heights = 6,
		gain = 1.18,
		uneven = 7,
		items = { "screens", "cup", "semmel", "plant", "toolbox" } :: { ItemKind },
	},
}
Logic.kinds = {
	cup = { half = 5, grip = 9 },
	screens = { half = 30, grip = 10 },
	semmel = { half = 9, grip = 2.1 }, -- greasy paper
	plant = { half = 8, grip = 6.5 },
	toolbox = { half = 13, grip = 5.5 },
} :: { [string]: { half: number, grip: number } }
Logic.SIT_TIME = 9
local GRAVITY = 210 -- cm/s2, slower than the real thing, so that there is time to save a Semmel

local function int(roll: Roll, low: number, high: number): number
	return low + math.min(math.floor(roll() * (high - low + 1)), high - low)
end

function Logic.deal(level: number, roll: Roll): Round
	local info = Logic.levels[level]
	local start = int(roll, 84, 96)
	local tip = (if roll() < 0.5 then -1 else 1) * info.uneven / 2 * (0.6 + roll() * 0.4)
	-- heights: far enough apart, never close to an end stop
	local targets: { Target } = {}
	local last = start
	local up = roll() < 0.5
	for i = 1, info.heights do
		local h
		repeat
			h = int(roll, 74, 118)
		until math.abs(h - last) >= 18
			and math.abs(h - last) <= 42
			and (h > last) == (if last > 100 then false elseif last < 92 then true else up)
		up = roll() < 0.5
		targets[i] = { h = h }
		last = h
	end
	if level == 3 then
		local side = if roll() < 0.5 then -1 else 1
		targets[2].trouble = { kind = "lean", side = side, after = 7 }
		-- the fast ride needs a high place before it
		local fast = int(roll, 4, 5)
		targets[fast - 1].h = int(roll, 110, 117)
		targets[fast].h = int(roll, 70, 74)
		targets[fast].trouble = { kind = "sit", side = 0, after = 0 }
		targets[fast - 2].h = int(roll, 82, 92)
		targets[fast + 1].h = int(roll, 92, 106)
		if fast == 5 then
			targets[2].h = int(roll, 104, 114)
			targets[3].h = int(roll, 82, 90)
		else
			targets[6].h = int(roll, 74, 80)
		end
		targets[1].h = if targets[2].h > 100 then int(roll, 74, 84) else int(roll, 108, 116)
		local other = if fast == 4 then 5 else 4
		-- the drawer comes in the third or in the free place, the second lean in the last one
		local place = if other == 4 or roll() < 0.5 then 3 else other
		targets[place].trouble = { kind = "drawer", side = if roll() < 0.5 then -1 else 1, after = 0.6 }
		targets[6].trouble = { kind = "lean", side = -side, after = 7 }
	end
	-- the things on the top: screens in the middle, the rest beside them
	local items: { Item } = {}
	local spots = if level == 1 then { int(roll, -40, 40) } else { -78, -52, 52, 78 }
	for i = #spots, 2, -1 do
		local j = int(roll, 1, i)
		spots[i], spots[j] = spots[j], spots[i]
	end
	local next = 1
	for _, kind in info.items :: { ItemKind } do
		local how = Logic.kinds[kind]
		local x = 0
		if kind ~= "screens" then
			x = spots[next]
			next += 1
		end
		local item: Item = {
			kind = kind,
			x = x,
			v = 0,
			home = x,
			half = how.half,
			grip = math.rad(how.grip),
			state = "on",
			side = 0,
			time = 9,
		}
		table.insert(items, item)
	end
	local strong = if level == 3 and roll() < 0.5 then 2 else 1
	local function leg(index: number): Leg
		return {
			h = start + (if index == 1 then -tip else tip),
			v = 0,
			input = 0,
			gain = if index == strong then info.gain else 1,
			push = 0,
		}
	end
	local round: Round = {
		level = level,
		legs = { leg(1), leg(2) },
		tilt = 0,
		turning = 0,
		items = items,
		cup = { wave = 0, speed = 0, slope = 0, level = 1, rest = 1, pour = 0 },
		targets = targets,
		index = 1,
		held = 0,
		break_ = 0,
		time = 0,
		quiet = 9,
		left = 0,
		done = false,
		total = 0,
	}
	round.tilt = math.atan((round.legs[2].h - round.legs[1].h) / Logic.SPAN)
	round.cup.wave = round.tilt
	return round
end

function Logic.target(round: Round): Target
	return round.targets[math.min(round.index, #round.targets)]
end
function Logic.inZone(round: Round, side: number): boolean
	return math.abs(round.legs[side].h - Logic.target(round).h) <= Logic.levels[round.level].zone
end
-- Height of the top at a place, for drawing.
function Logic.heightAt(round: Round, x: number): number
	return (round.legs[1].h + round.legs[2].h) / 2 + math.tan(round.tilt) * x
end

local function tick(round: Round, events: { Event })
	local d = Logic.STEP
	local info = Logic.levels[round.level]
	round.total += d
	round.time += d
	round.quiet += d
	local cup = round.cup
	-- a mistake counts once, not again for everything that follows from it
	local function wrong(event: Event)
		event.mistake = round.quiet > 1.5
		if event.mistake then
			round.quiet = 0
		end
		table.insert(events, event)
	end

	-- legs
	local lean, drawer = round.lean, round.drawer
	for i, leg in round.legs do
		local side = if i == 1 then -1 else 1
		leg.push = 0
		if lean and lean.warn <= 0 and lean.side == side then
			leg.push += 4
		end
		if drawer and drawer.side == side then
			leg.push += 1.8 * drawer.out
		end
		local wish = math.clamp(leg.input, -1, 1) * info.speed * leg.gain - leg.push
		leg.v += (wish - leg.v) * math.min(d / info.soft * 1.6, 1)
		leg.h += leg.v * d
		local stop = if leg.h < Logic.MIN then Logic.MIN elseif leg.h > Logic.MAX then Logic.MAX else nil
		if stop then
			if math.abs(leg.v) > 5 then
				cup.speed += 1.3 * side
				wrong({ what = "slam", side = side })
			end
			leg.h, leg.v = stop, 0
		end
	end

	-- top
	local was, wasTurning = round.tilt, round.turning
	round.tilt = math.atan((round.legs[2].h - round.legs[1].h) / Logic.SPAN)
	round.turning = (round.tilt - was) / d
	local jerk = math.clamp((round.turning - wasTurning) / d, -4, 4)

	-- coffee: a pendulum that wants to be level
	cup.speed += (-46 * cup.wave - 2.6 * cup.speed - 0.35 * jerk) * d
	cup.wave += cup.speed * d
	local cupItem: Item? = nil
	for _, item in round.items do
		if item.kind == "cup" then
			cupItem = item
		end
	end
	cup.slope = cup.wave - round.tilt
	cup.rest -= d
	if cup.pour > 0 then
		cup.pour -= d
		cup.level = math.min(cup.level + d * 0.45, 1)
	end
	if cupItem and cupItem.state == "on" and cup.rest <= 0 and math.abs(cup.slope) > math.rad(info.spill) then
		cup.rest, cup.pour = 3, 1.6
		cup.level = 0.5
		cup.speed *= 0.3
		wrong({ what = "spill", side = if cup.slope > 0 then -1 else 1 })
	end

	-- things that slide
	local sin = math.sin(round.tilt)
	for index, item in round.items do
		item.time += d
		if item.state == "gone" then
			if item.time > 1.7 then
				item.state, item.x, item.v, item.time = "on", item.home, 0, 0
				if item.kind == "cup" then
					cup.level, cup.wave, cup.speed, cup.rest = 1, round.tilt, 0, 1.5
				end
				table.insert(events, { what = "back", item = index } :: Event)
			end
			continue
		end
		-- a hand holds what it just put back
		local grip = item.grip + if item.time < 2 then 0.3 else 0
		if math.abs(item.v) < 0.4 and math.abs(round.tilt) < grip then
			item.v = 0
		else
			local before = item.v
			item.v -= GRAVITY * sin * d
			local brake = GRAVITY * math.sin(grip) * 0.72 * d
			if math.abs(item.v) <= brake and math.abs(round.tilt) < grip then
				item.v = 0
			else
				item.v -= math.sign(if before ~= 0 then before else item.v) * math.min(
					brake,
					math.abs(item.v)
				)
			end
			item.v *= 1 - 0.5 * d
			item.x += item.v * d
		end
	end
	for i, a in round.items do
		for j = i + 1, #round.items do
			local b = round.items[j]
			local gap = b.x - a.x
			local need = a.half + b.half
			if a.state == "on" and b.state == "on" and math.abs(gap) < need then
				local way = if gap == 0 then 1 else math.sign(gap)
				local push = (need - math.abs(gap)) / 2 * way
				-- the heavy screens move less than a Semmel
				local share = b.half / need
				a.x -= push * 2 * share
				b.x += push * 2 * (1 - share)
				local v = a.v * (1 - share) + b.v * share
				a.v, b.v = v, v
			end
		end
	end
	for index, item in round.items do
		if item.state == "on" and math.abs(item.x) > Logic.EDGE - item.half * 0.15 then
			item.state, item.time = "gone", 0
			item.side = math.sign(item.x)
			wrong({ what = "fall", item = index, side = item.side })
		end
	end

	-- troubles
	if lean then
		if lean.warn > 0 then
			lean.warn -= d
			if lean.warn <= 0 then
				table.insert(events, { what = "lean", side = lean.side } :: Event)
			end
		else
			lean.left -= d
			if lean.left <= 0 then
				round.lean = nil
				table.insert(events, { what = "leanEnd", side = lean.side } :: Event)
			end
		end
	end
	if drawer then
		if drawer.warn > 0 then
			drawer.warn -= d
			if drawer.warn <= 0 then
				table.insert(events, { what = "drawer", side = drawer.side } :: Event)
			end
		elseif drawer.shut then
			drawer.out -= 2 * d
			if drawer.out <= 0 then
				round.drawer = nil
			end
		else
			drawer.out = math.min(drawer.out + 1.6 * d, 1)
		end
	end

	-- the protocol
	if round.break_ > 0 then
		round.break_ -= d
		if round.break_ <= 0 then
			round.index += 1
			round.time, round.held = 0, 0
			table.insert(events, { what = "next" } :: Event)
			local trouble = Logic.target(round).trouble
			if trouble and trouble.kind == "sit" then
				round.sit = Logic.SIT_TIME
				table.insert(events, { what = "sit" } :: Event)
			end
		end
		return
	end
	local trouble = Logic.target(round).trouble
	-- the colleague comes when the measuring starts. Of course.
	local now = round.time >= (if trouble then trouble.after else 0) or round.held > 0.3
	if trouble and trouble.after >= 0 and now then
		if trouble.kind == "lean" then
			round.lean = { side = trouble.side, warn = Logic.WARN, left = 3 }
			table.insert(events, { what = "warnLean", side = trouble.side } :: Event)
		elseif trouble.kind == "drawer" then
			round.drawer = { side = trouble.side, warn = Logic.WARN, out = 0, shut = false }
			table.insert(events, { what = "warnDrawer", side = trouble.side } :: Event)
		end
		trouble.after = -1
	end
	if round.sit then
		round.sit -= d
		if round.sit <= 0 then
			round.sit = nil
			wrong({ what = "late" })
		end
	end
	if Logic.inZone(round, 1) and Logic.inZone(round, 2) then
		if round.held == 0 then
			table.insert(events, { what = "zone" } :: Event)
		end
		round.held += d
		if round.held >= info.hold then
			round.sit = nil
			if round.drawer then
				round.drawer.shut = true
				table.insert(events, { what = "drawerShut", side = round.drawer.side } :: Event)
			end
			if trouble and trouble.kind == "lean" then
				trouble.after = -1 -- too fast for the colleague
			end
			table.insert(events, { what = "tick" } :: Event)
			if round.index >= #round.targets then
				round.done = true
				table.insert(events, { what = "done" } :: Event)
			else
				round.break_ = 0.7
			end
		end
	else
		round.held = math.max(round.held - 1.5 * d, 0)
	end
end

-- left and right: -1 down, 0 stop, 1 up
function Logic.step(round: Round, delta: number, left: number, right: number): { Event }
	local events: { Event } = {}
	round.legs[1].input, round.legs[2].input = left, right
	round.left += math.min(delta, 0.25)
	while round.left >= Logic.STEP and not round.done do
		round.left -= Logic.STEP
		tick(round, events)
	end
	return events
end

-- What good hands would do now; the tests and the robot use it. -1, 0 or 1 for each leg.
function Logic.pilot(round: Round, careful: number?): (number, number)
	local info = Logic.levels[round.level]
	local goal = Logic.target(round).h
	local out = {}
	for i, leg in round.legs do
		local rest = goal - (leg.h + leg.v * info.soft / 1.6)
		local near = info.zone * 0.35
		out[i] = if math.abs(rest) < near then 0 else math.sign(rest)
		if leg.push > 0 and rest > -near and rest < near and leg.h < goal then
			out[i] = 1
		end
	end
	-- the one that is ahead waits
	local gap = round.legs[2].h - round.legs[1].h
	local most = careful or 4
	if gap > most then
		if out[2] > 0 then
			out[2] = 0
		end
		if out[1] < 0 then
			out[1] = 0
		end
	elseif gap < -most then
		if out[1] > 0 then
			out[1] = 0
		end
		if out[2] < 0 then
			out[2] = 0
		end
	end
	return out[1], out[2]
end

return Logic
