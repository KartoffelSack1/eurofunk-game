--!strict
--[[
Rules of Frame Fit. No Roblox services. All sizes in mm, x to the right, y up, z to the front, floor at y = 0.
A desk frame has places (numbers on the drawing); each takes a profile with the right length and the right ends.
After each group of places four bolts have to be tightened crosswise: any bolt, then the one opposite, then any, then
the last. Bolts are counted clockwise from the top left, so 1 3 2 4 is the classic order.
]]
type Rand = () -> number -- 0 <= n < 1
export type Vec = { x: number, y: number, z: number }
export type Place = {
	id: number,
	name: string,
	group: number,
	axis: string, -- x, y or z
	at: Vec, -- the middle
	len: number,
	ends: string, -- plate or open
	needs: { number },
	hidden: boolean, -- under the coffee stain
	profile: number?, -- what sits there
}
export type Profile = { id: number, len: number, ends: string, used: boolean }
export type Measure = { name: string, value: number, parts: { number }, add: number } -- value = sum of places + add
export type BoltGroup = {
	nm: number,
	half: number, -- green zone = nm - half to nm + half
	at: Vec, -- where the plate sits
	loose: boolean, -- one comes loose again after the last
	torque: { number },
	tight: { boolean },
	order: { number },
	current: number?, -- started but not finished
	slipped: number?, -- the one that came loose
}
export type Round = {
	level: number,
	places: { Place },
	profiles: { Profile }, -- in the order of the rack
	groups: { BoltGroup },
	group: number,
	bolting: boolean,
	width: number,
	depth: number,
	height: number,
	measures: { Measure },
	done: boolean,
}

local Logic = {}
Logic.P = 80 -- the profiles are square, 80 x 80 mm
Logic.MAX = 100 -- end of the dial, Nm; the bolt breaks earlier, at the end of its red zone
Logic.levels = {
	{ labels = true, spare = 1, zones = { { 45, 8 } } },
	{ labels = false, spare = 3, zones = { { 35, 6 }, { 70, 6 } } },
	{ labels = false, spare = 4, zones = { { 40, 5 }, { 75, 5 } } },
}

local function pick(random: Rand, list: { any }): any
	return list[math.clamp(math.floor(random() * #list) + 1, 1, #list)]
end
local function shuffle(list: { any }, random: Rand)
	for i = #list, 2, -1 do
		local j = math.clamp(math.floor(random() * i) + 1, 1, i)
		list[i], list[j] = list[j], list[i]
	end
end

function Logic.deal(level: number, random: Rand): Round
	local info = Logic.levels[level]
	local P = Logic.P
	local places: { Place } = {}
	local measures: { Measure } = {}
	local function place(
		name: string,
		group: number,
		axis: string,
		x: number,
		y: number,
		z: number,
		len: number,
		ends: string,
		needs: { number }
	)
		local id = #places + 1
		places[id] = {
			id = id,
			name = name,
			group = group,
			axis = axis,
			at = { x = x, y = y, z = z },
			len = len,
			ends = ends,
			needs = needs,
			hidden = false,
		}
	end
	local width, depth, height = 0, 0, 0
	local spots: { Vec } = {}
	if level == 1 then
		local foot, leg = pick(random, { 660, 700, 740, 780 }), pick(random, { 540, 560, 580, 600 })
		local top = pick(random, { 1500, 1600, 1700, 1800 })
		local x = top / 2 - 200
		place("Foot left", 1, "z", -x, P / 2, 0, foot, "open", {})
		place("Foot right", 1, "z", x, P / 2, 0, foot, "open", {})
		place("Leg left", 1, "y", -x, P + leg / 2, 0, leg, "plate", { 1 })
		place("Leg right", 1, "y", x, P + leg / 2, 0, leg, "plate", { 2 })
		place("Cross beam", 1, "x", 0, P + leg * 0.45, 0, x * 2 - P, "plate", { 3, 4 })
		place("Top beam", 1, "x", 0, P * 1.5 + leg, 0, top, "open", { 3, 4 })
		width, depth, height = top, foot, leg + P * 2
		spots = { { x = x, y = P + leg * 0.45, z = P / 2 } }
	elseif level == 2 then
		local foot, leg = pick(random, { 640, 660, 680, 700 }), pick(random, { 560, 580, 600 })
		local top = pick(random, { 1500, 1540, 1580, 1620 })
		local cross = top - 400 - P
		local wing = cross + pick(random, { -60, -40, 40, 60 })
		local x, b = top / 2 - 200, P / 2 + wing - 160
		place("Foot corner", 1, "z", -x, P / 2, 0, foot, "open", {})
		place("Foot right", 1, "z", x, P / 2, 0, foot + 40, "open", {})
		place("Foot wing", 1, "x", -x, P / 2, b, foot - 40, "open", {})
		place("Leg corner", 1, "y", -x, P + leg / 2, 0, leg, "plate", { 1 })
		place("Leg right", 1, "y", x, P + leg / 2, 0, leg, "plate", { 2 })
		place("Leg wing", 1, "y", -x, P + leg / 2, b, leg, "plate", { 3 })
		place("Cross beam", 2, "x", 0, P + leg * 0.45, 0, cross, "plate", { 4, 5 })
		place("Top main", 2, "x", 0, P * 1.5 + leg, 0, top, "open", { 4, 5 })
		place("Top wing", 2, "z", -x, P * 1.5 + leg, P / 2 + wing / 2, wing, "plate", { 6, 8 })
		width, depth, height = top, b + 300, leg + P * 2
		spots = { { x = -x, y = P + 90, z = b + P / 2 }, { x = -x, y = P * 1.5 + leg, z = P / 2 + wing } }
	else
		local foot, leg = pick(random, { 660, 700, 740 }), pick(random, { 540, 560, 580, 620 })
		local left = pick(random, { 900, 1000, 1100 })
		local right = left + pick(random, { -200, -100, 100 })
		local total = left + right
		local x1, x2, x3 = -total / 2 + 150, left - total / 2, total / 2 - 150
		place("Foot left", 1, "z", x1, P / 2, 0, foot, "open", {})
		place("Foot middle", 1, "z", x2, P / 2, 0, foot, "open", {})
		place("Foot right", 1, "z", x3, P / 2, 0, foot, "open", {})
		place("Leg left", 1, "y", x1, P + leg / 2, 0, leg, "plate", { 1 })
		place("Leg middle", 1, "y", x2, P + leg / 2, 0, leg, "plate", { 2 })
		place("Leg right", 1, "y", x3, P + leg / 2, 0, leg, "plate", { 3 })
		place("Cross beam", 2, "x", (x1 + x2) / 2, P + leg * 0.45, 0, x2 - x1 - P, "plate", { 4, 5 })
		place("Top left", 2, "x", (-total / 2 + x2) / 2, P * 1.5 + leg, 0, left, "open", { 4, 5 })
		place("Top right", 2, "x", (total / 2 + x2) / 2, P * 1.5 + leg, 0, right, "open", { 5, 6 })
		width, depth, height = total, foot, leg + P * 2
		spots = { { x = x3, y = P + 90, z = P / 2 }, { x = x2, y = P * 1.5 + leg, z = P / 2 } }
		-- the coffee: the legs and one of the top beams
		for id = 4, 6 do
			places[id].hidden = true
		end
		places[if random() < 0.5 then 8 else 9].hidden = true
		measures = {
			{ name = "Total width", value = total, parts = { 8, 9 }, add = 0 },
			{ name = "Total height", value = height, parts = { 4 }, add = P * 2 },
		}
	end

	local profiles: { Profile } = {}
	local taken: { [string]: boolean } = {}
	for _, p in places do
		table.insert(profiles, { id = 0, len = p.len, ends = p.ends, used = false })
		taken[p.len .. p.ends] = true
	end
	-- spare ones: a little too long, a little too short, or the right length with the wrong ends
	local guard = 0
	while #profiles < #places + info.spare and guard < 200 do
		guard += 1
		local like = pick(random, places)
		local len, ends = like.len, like.ends
		if level > 1 and guard % 3 == 1 then
			ends = if ends == "plate" then "open" else "plate"
		else
			len += pick(random, if level == 3 then { -100, -40, 40, 100 } else { -60, -40, 40, 60 })
		end
		if not taken[len .. ends] and len >= 480 and len <= 1840 then
			taken[len .. ends] = true
			table.insert(profiles, { id = 0, len = len, ends = ends, used = false })
		end
	end
	shuffle(profiles, random)
	for i, profile in profiles do
		profile.id = i
	end
	local groups: { BoltGroup } = {}
	for i, zone in info.zones do
		groups[i] = {
			nm = zone[1] :: number,
			half = zone[2] :: number,
			at = spots[i] :: any,
			loose = level == 3 and i == 2,
			torque = { 0, 0, 0, 0 },
			tight = { false, false, false, false },
			order = {},
		}
	end
	return {
		level = level,
		places = places,
		profiles = profiles,
		groups = groups,
		group = 1,
		bolting = false,
		width = width,
		depth = depth,
		height = height,
		measures = measures,
		done = false,
	}
end

-- Profiles -----------------------------------------------------------------------------------

function Logic.isOpen(round: Round, id: number): boolean
	local place = round.places[id]
	if round.bolting or round.done or place.profile or place.group ~= round.group then
		return false
	end
	for _, other in place.needs do
		if not round.places[other].profile then
			return false
		end
	end
	return true
end
function Logic.open(round: Round): { number }
	local list = {}
	for id in round.places do
		if Logic.isOpen(round, id) then
			table.insert(list, id)
		end
	end
	return list
end
-- "ok" keeps the profile there. The number is how much too long (+) or too short (-) it is.
function Logic.fit(
	round: Round,
	id: number,
	profile: Profile
): ("ok" | "long" | "short" | "ends" | "closed", number)
	if profile.used or not Logic.isOpen(round, id) then
		return "closed", 0
	end
	local place = round.places[id]
	local off = profile.len - place.len
	if off ~= 0 then
		return if off > 0 then "long" else "short", off
	elseif profile.ends ~= place.ends then
		return "ends", 0
	end
	place.profile = profile.id
	profile.used = true
	local full = true
	for _, other in round.places do
		if other.group == round.group and not other.profile then
			full = false
		end
	end
	round.bolting = full
	return "ok", 0
end

-- Bolts --------------------------------------------------------------------------------------

function Logic.opposite(bolt: number): number
	return (bolt + 1) % 4 + 1
end
function Logic.press(round: Round, bolt: number): "ok" | "order" | "done" | "other"
	local g = round.groups[round.group]
	if not round.bolting or g.tight[bolt] then
		return "done"
	elseif g.current and g.current ~= bolt then
		return "other"
	elseif #g.order == 1 and Logic.opposite(g.order[1]) ~= bolt then
		return "order"
	end
	g.current = bolt
	return "ok"
end
-- One frame with the wrench on the bolt. True when it breaks: far above the green zone.
function Logic.turn(round: Round, bolt: number, delta: number): boolean
	local g = round.groups[round.group]
	local now = g.torque[bolt]
	g.torque[bolt] = now + (22 + now * 0.36) * delta
	return g.torque[bolt] > g.nm + g.half + 14
end
-- Lets go. "ok" = tight, "under" = go on later, "over" = a mistake, a new bolt goes in. "slip" = ok, but one came loose.
function Logic.release(round: Round, bolt: number): "ok" | "under" | "over" | "slip" | "group" | "all"
	local g = round.groups[round.group]
	local now = g.torque[bolt]
	if now < g.nm - g.half then
		return "under"
	elseif now > g.nm + g.half then
		g.torque[bolt] = 0
		g.current = nil
		return "over"
	end
	g.tight[bolt] = true
	g.current = nil
	table.insert(g.order, bolt)
	if #g.order < 4 then
		return "ok"
	elseif g.loose then
		g.loose = false
		local slipped = g.order[2]
		g.slipped = slipped
		g.tight[slipped] = false
		g.torque[slipped] = math.floor(g.nm * 0.35)
		table.remove(g.order, 2)
		return "slip"
	end
	round.bolting = false
	if round.group == #round.groups then
		round.done = true
		return "all"
	end
	round.group += 1
	return "group"
end

-- Help ---------------------------------------------------------------------------------------

-- "place:<place>:<profile>", "bolt:<number>" or "done"
function Logic.next(round: Round): string
	if round.done then
		return "done"
	elseif round.bolting then
		local g = round.groups[round.group]
		if g.current then
			return "bolt:" .. g.current
		end
		if #g.order == 1 or #g.order == 3 then
			for bolt = 1, 4 do
				if not g.tight[bolt] and (#g.order == 3 or Logic.opposite(g.order[1]) == bolt) then
					return "bolt:" .. bolt
				end
			end
		end
		return "bolt:" .. (if g.tight[1] then 2 else 1)
	end
	local id = Logic.open(round)[1]
	for _, profile in round.profiles do
		if
			not profile.used
			and profile.len == round.places[id].len
			and profile.ends == round.places[id].ends
		then
			return `place:{id}:{profile.id}`
		end
	end
	return "stuck"
end

return Logic
