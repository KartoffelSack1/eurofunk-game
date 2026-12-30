--!strict
--[[
Rules of the Laptop Pit Stop. No Roblox services.
A laptop has three parts that can be swapped (slots) and four jobs without a part. The slip lists the jobs, but on one
laptop it can be wrong: `wrong.says` is on the slip, `wrong.real` is what is really broken.
A part that comes out goes into a box: what still works to "reuse", what is dead to "recycle".
]]
type Rand = () -> number -- 0 <= n < 1
export type Slot = {
	kind: string, -- battery, memory, screen
	fit: string, -- "13" or "15" (inch), memory "4" or "5" (type)
	state: string, -- old, hand, empty, new
	works: boolean, -- the old part
}
export type Update = { value: number, jumps: number, asks: number, asking: boolean, speed: number }
export type Laptop = {
	id: number,
	name: string,
	owner: string,
	inch: string,
	ram: string,
	look: number,
	slots: { [string]: Slot },
	jobs: { string }, -- what is really to do
	slip: { string }, -- what the slip says
	quotes: { [string]: string },
	wrong: { says: string, real: string }?,
	done: { [string]: boolean },
	update: Update?, -- runs since the sticker is off
}
export type Level = {
	jobs: { number }, -- per laptop
	bays: number,
	lookalikes: boolean,
	lies: number,
	updates: number, -- fixed number of long updates; 0 = an update is a normal quick job
}

local Logic = {}

Logic.levels = {
	{ jobs = { 1, 1, 2 }, bays = 1, lookalikes = false, lies = 0, updates = 0 },
	{ jobs = { 1, 2, 1, 2 }, bays = 1, lookalikes = true, lies = 1, updates = 0 },
	{ jobs = { 2, 2, 2, 1, 2 }, bays = 2, lookalikes = true, lies = 1, updates = 2 },
} :: { Level }
Logic.kinds = { "battery", "memory", "screen", "crumbs", "dust", "smudge", "update" }
Logic.side = {
	battery = "bottom",
	memory = "bottom",
	dust = "bottom",
	screen = "top",
	crumbs = "top",
	smudge = "top",
	update = "top",
} :: { [string]: string }
Logic.swaps = { battery = true, memory = true, screen = true } :: { [string]: boolean }
Logic.SWINGS = 7 -- how often a laptop has to change its direction until it is free of crumbs
Logic.SWING = 0.55 -- how far one swing goes, studs

Logic.names = {
	"Klappi",
	"Sir Hangs-a-lot",
	"Toaster 3000",
	"The Good One",
	"Brotkastl",
	"Lady Lag",
	"Old Reliable",
	"New Unreliable",
	"Schnecki",
	"Captain Reboot",
	"Hot Potato",
	"Tab Collector",
	"Do Not Touch",
	"Do Not Touch 2",
	"Turbo (not really)",
	"Professor Fan",
	"Windy",
	"Beep",
	"Knödel",
	"Final_v7_really",
	"Miss Click",
	"The Brick",
	"Bluetooth Bandit",
	"Mister Freeze",
	"Coffee Survivor",
	"Desk Heater",
	"Lost and Found",
	"Gerät 17",
	"Not My Laptop",
	"Test123",
}
Logic.owners = {
	"Sales, back row",
	"The night shift",
	"Meeting room 3",
	"Somebody in Marketing",
	"The apprentice before you",
	"Reception",
	"The person who never logs out",
	"Accounting, window seat",
	"Home office, balcony",
	"The coffee corner",
	"Purchasing",
	"The project with no name",
	"Nobody. It came by itself",
	"Quality, of all people",
	"The one with 84 tabs",
	"Canteen planning",
	"The forklift office",
	"Travel team, gate B12",
	"The printer room",
	"A very quiet developer",
	"A very loud developer",
	"The intern of the intern",
	"Workshop, bench 2",
	"The plant care group",
	"Facility, basement",
	"The person on holiday",
	"Training room, last chair",
	"The Friday committee",
}
Logic.quotes = {
	battery = { "It dies when I look at it.", "Lives only on the cable.", "Three percent since Easter." },
	memory = { "It forgets. I forget what.", "Two tabs and it cries.", "Thinks a lot. Says little." },
	screen = { "I only closed it. On a pen.", "It was like that. Honest.", "Modern art since Monday." },
	crumbs = {
		"I never eat at my desk.",
		"The E key crunches.",
		"There is a Semmel in there. Half of one.",
	},
	dust = {
		"Sounds like a helicopter.",
		"My tea stays warm on it.",
		"It coughs when it starts.",
	},
	smudge = { "Is it foggy or is it me?", "My cat likes videos.", "The screen is so soft today." },
	update = {
		"It asks. I say later. Since 2 years.",
		"The sticker is important!",
		"Later. Later. Later.",
	},
} :: { [string]: { string } }

local function pick(random: Rand, count: number): number
	return math.clamp(math.floor(random() * count) + 1, 1, count)
end
local function shuffled(list: { any }, random: Rand): { any }
	local copy = table.clone(list)
	for i = #copy, 2, -1 do
		local j = pick(random, i)
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

local function clash(jobs: { string }, kind: string): boolean
	if table.find(jobs, kind) then
		return true
	end
	return (kind == "screen" and table.find(jobs, "smudge") ~= nil)
		or (kind == "smudge" and table.find(jobs, "screen") ~= nil)
end

function Logic.deal(level: number, random: Rand): { Laptop }
	local info = Logic.levels[level]
	local names, owners = shuffled(Logic.names, random), shuffled(Logic.owners, random)
	local kinds = table.clone(Logic.kinds)
	if info.updates > 0 then
		table.remove(kinds, table.find(kinds, "update"))
	end
	local bag: { string } = {}
	local lastSwap = random() < 0.5
	local function draw(jobs: { string }): string
		for _ = 1, 3 do
			-- a part and hand work by turns, so that no round is only wiping
			for _, strict in { true, false } do
				for i, kind in bag do
					if not clash(jobs, kind) and (not strict or (Logic.swaps[kind] == true) ~= lastSwap) then
						table.remove(bag, i)
						lastSwap = Logic.swaps[kind] == true
						return kind
					end
				end
			end
			for _, kind in shuffled(kinds, random) do
				table.insert(bag, kind)
			end
		end
		error("no job left")
	end
	local oneInch, oneRam = if random() < 0.5 then "13" else "15", if random() < 0.5 then "4" else "5"
	-- never the last one, or there would be nothing to do while it runs
	local firstUpdate, secondUpdate = pick(random, 2), 2 + pick(random, 2)
	local list: { Laptop } = {}
	for id, count in info.jobs do
		local jobs: { string } = {}
		if info.updates > 0 and (id == firstUpdate or id == secondUpdate) then
			table.insert(jobs, "update")
		end
		while #jobs < count do
			table.insert(jobs, draw(jobs))
		end
		local inch = if info.lookalikes then (if random() < 0.5 then "13" else "15") else oneInch
		local ram = if info.lookalikes then (if random() < 0.5 then "4" else "5") else oneRam
		local slots: { [string]: Slot } = {}
		for _, kind in { "battery", "memory", "screen" } do
			local works = if not table.find(jobs, kind)
				then true
				elseif kind == "screen" then false
				elseif level == 1 then kind == "memory"
				elseif kind == "battery" then random() < 0.4
				else random() < 0.6
			slots[kind] =
				{ kind = kind, fit = if kind == "memory" then ram else inch, state = "old", works = works }
		end
		local quotes = {}
		for _, kind in Logic.kinds do
			quotes[kind] = Logic.quotes[kind][pick(random, #Logic.quotes[kind])]
		end
		list[id] = {
			id = id,
			name = names[id],
			owner = owners[id],
			inch = inch,
			ram = ram,
			look = pick(random, 5),
			slots = slots,
			jobs = jobs,
			slip = table.clone(jobs),
			quotes = quotes,
			done = {},
		}
	end
	-- the slip that is wrong: never the first laptop
	for _ = 1, info.lies do
		local able: { Laptop } = {}
		for id = 2, #list do
			local jobs = list[id].jobs
			if not list[id].wrong and jobs[if jobs[1] == "update" then #jobs else 1] ~= "update" then
				table.insert(able, list[id])
			end
		end
		local laptop = able[pick(random, #able)]
		if not laptop then
			break
		end
		local at = if laptop.jobs[1] == "update" then #laptop.jobs else 1
		local real = laptop.jobs[at]
		for _, says: string in shuffled({ "battery", "memory", "dust", "crumbs", "screen" }, random) do
			if not clash(laptop.jobs, says) then
				laptop.slip[at] = says
				laptop.wrong = { says = says, real = real }
				break
			end
		end
	end
	return list
end

function Logic.has(laptop: Laptop, kind: string): boolean
	return table.find(laptop.jobs, kind) ~= nil
end
function Logic.missing(laptop: Laptop): { string }
	local list = {}
	for _, kind in laptop.jobs do
		if not laptop.done[kind] then
			table.insert(list, kind)
		end
	end
	return list
end
-- Marks a job as done. True only the first time.
function Logic.clean(laptop: Laptop, kind: string): boolean
	if laptop.done[kind] or not Logic.has(laptop, kind) then
		return false
	end
	laptop.done[kind] = true
	return true
end

-- Parts --------------------------------------------------------------------------------------

-- "ok": the old part is in the hand now. "fine": nothing wrong with it. "updating": hands off (a mistake).
function Logic.take(laptop: Laptop, kind: string): "ok" | "fine" | "new" | "updating"
	local slot = laptop.slots[kind]
	if slot.state ~= "old" then
		return "new"
	elseif laptop.update and not laptop.done.update then
		return "updating"
	elseif not Logic.has(laptop, kind) then
		return "fine"
	end
	slot.state = "hand"
	return "ok"
end
function Logic.back(laptop: Laptop, kind: string)
	if laptop.slots[kind].state == "hand" then
		laptop.slots[kind].state = "old"
	end
end
function Logic.boxOf(slot: Slot): string
	return if slot.works then "reuse" else "recycle"
end
-- The old part from the hand into a box. False = wrong box, it goes back into the laptop.
function Logic.bin(laptop: Laptop, kind: string, box: string): boolean
	local slot = laptop.slots[kind]
	if box ~= Logic.boxOf(slot) then
		slot.state = "old"
		return false
	end
	slot.state = "empty"
	return true
end
function Logic.put(laptop: Laptop, kind: string, fit: string): "ok" | "wrong" | "full"
	local slot = laptop.slots[kind]
	if slot.state ~= "empty" then
		return "full"
	elseif slot.fit ~= fit then
		return "wrong"
	end
	slot.state = "new"
	laptop.done[kind] = true
	return "ok"
end
-- What lies in the shelf, "kind:fit".
function Logic.shelf(level: number, laptops: { Laptop }): { string }
	if Logic.levels[level].lookalikes then
		return { "battery:13", "battery:15", "memory:4", "memory:5", "screen:13", "screen:15" }
	end
	return { "battery:" .. laptops[1].inch, "memory:" .. laptops[1].ram, "screen:" .. laptops[1].inch }
end

-- Updates ------------------------------------------------------------------------------------

function Logic.startUpdate(laptop: Laptop, level: number)
	local long = Logic.levels[level].updates > 0
	laptop.update = {
		value = 0,
		jumps = if long then 1 else 0,
		asks = if long then 1 else 0,
		asking = false,
		speed = if long then 14 else 48,
	}
end
-- One frame. Answers with what just happened: "jump" (99 back to 12), "ask" (it waits for a click), "done".
function Logic.stepUpdate(laptop: Laptop, delta: number): string?
	local u = laptop.update
	if not u or laptop.done.update or u.asking then
		return nil
	end
	u.value += u.speed * delta
	if u.jumps == 0 and u.asks > 0 and u.value >= 55 then
		u.asks -= 1
		u.asking = true
		return "ask"
	elseif u.value >= 99 and u.jumps > 0 then
		u.jumps -= 1
		u.value = 12
		u.speed *= 1.35
		return "jump"
	elseif u.value >= 100 then
		u.value = 100
		laptop.done.update = true
		return "done"
	end
	return nil
end
function Logic.answer(laptop: Laptop): boolean
	local u = laptop.update
	if u and u.asking then
		u.asking = false
		return true
	end
	return false
end

-- Shaking ------------------------------------------------------------------------------------

export type Swing = { far: number, way: number, count: number }
function Logic.swing(): Swing
	return { far = 0, way = 0, count = 0 }
end
-- x = where the laptop is pulled to. True when it just changed its direction after a real swing.
function Logic.swung(s: Swing, x: number): boolean
	if s.way == 0 then
		if math.abs(x - s.far) > Logic.SWING then
			s.way = math.sign(x - s.far)
			s.far = x
		end
	elseif (x - s.far) * s.way >= 0 then
		s.far = x
	elseif math.abs(x - s.far) > Logic.SWING then
		s.way = -s.way
		s.far = x
		s.count += 1
		return true
	end
	return false
end

-- Help ---------------------------------------------------------------------------------------

function Logic.par(laptop: Laptop): number
	return 6 + 8 * #laptop.jobs
end
-- The next hand grip: flip, take:<kind>, box:<name>, part:<kind>:<fit>, shake, can, cloth, peel, wait, answer, sticker
function Logic.next(laptop: Laptop, side: string): string
	local missing = Logic.missing(laptop)
	if #missing == 0 then
		return "sticker"
	end
	local running = laptop.update ~= nil and not laptop.done.update
	if running and (laptop.update :: Update).asking then
		return if side == "top" then "answer" else "flip"
	end
	local other = false
	-- an update blocks the parts, so it comes last
	for _, last in { false, true } do
		for _, kind in missing do
			if (kind == "update") ~= last then
				continue
			elseif running and (kind == "update" or Logic.swaps[kind]) then
				continue
			elseif Logic.side[kind] ~= side then
				other = true
				continue
			elseif last and other then
				continue
			end
			local slot = laptop.slots[kind]
			if slot then
				return if slot.state == "old"
					then "take:" .. kind
					elseif slot.state == "hand" then "box:" .. Logic.boxOf(slot)
					else `part:{kind}:{slot.fit}`
			end
			return ({ crumbs = "shake", dust = "can", smudge = "cloth", update = "peel" } :: any)[kind]
		end
	end
	return if other then "flip" else "wait"
end

return Logic
