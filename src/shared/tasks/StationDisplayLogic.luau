--!strict
--[[
Rules and texts of the Station Display. No Roblox services.
A round has waves. A wave has one alarm, or two at level 3 (one for each half of the display). Each alarm has slots;
a slot takes tiles of its own kind, and it is right when tile.value == alarm[kind].
]]
type Rand = () -> number -- 0 <= n < 1
export type Story = { what: string, gear: string, thanks: string }
export type Alarm = {
	story: Story,
	street: string,
	people: number,
	vehicle: string,
	gate: string,
	arrow: string,
	gear: string,
	slots: { string }, -- kinds
}
export type Tile = { id: number, kind: string, value: string }
export type Swap = { alarm: number, from: string, to: string } -- a gate that gets blocked in the middle
export type Wave = { alarms: { Alarm }, tiles: { Tile }, seconds: number?, swap: Swap? }

local Logic = {}

Logic.vehicles = {
	{ id = "quad", name = "Quad", seats = 1 },
	{ id = "car", name = "Command car", seats = 2 },
	{ id = "tanker", name = "Water truck", seats = 3 },
	{ id = "van", name = "Crew van", seats = 4 },
	{ id = "engine", name = "Fire engine", seats = 6 },
}
Logic.gates = { "1", "2", "3", "4" }
Logic.arrows = { "left", "straight", "right" }
-- hint = what the slip says, so the player finds the thing himself
Logic.gears = {
	{ id = "pump", name = "Pump", hint = "Water has to go out" },
	{ id = "rope", name = "Rope", hint = "Something has to be pulled" },
	{ id = "broom", name = "Broom", hint = "Something has to be swept" },
	{ id = "fan", name = "Big fan", hint = "Smoke has to go out" },
	{ id = "lamp", name = "Lamp", hint = "It is too dark there" },
	{ id = "ladder", name = "Ladder", hint = "It is too high up" },
}
Logic.jokes = {
	{ id = "cake", name = "Cake" },
	{ id = "glasses", name = "Sunglasses" },
	{ id = "guitar", name = "Guitar" },
}
-- names in a group look alike, the wrong ones on the tiles come from the same group
Logic.streets = {
	{ "Lindengasse", "Lindenweg", "Lindenplatz" },
	{ "Marktplatz", "Marktgasse", "Marktsteig" },
	{ "Am Funkturm", "Am Funkweg", "Am Turm" },
	{ "Seeblick", "Seeweg", "Seegasse" },
	{ "Mühlgasse", "Mühlweg", "Mühlbach" },
	{ "Kirchplatz", "Kirchweg", "Kirchsteig" },
	{ "Sonnenhang", "Sonnenweg", "Sonnalm" },
	{ "Apfelgasse", "Apfelweg", "Apfelhof" },
	{ "Kuhweide", "Kuhgasse", "Kuhsteig" },
}
Logic.stories = {
	{
		what = "A cat sits on a tree. The owner sits under it and sings.",
		gear = "ladder",
		thanks = "The cat says thank you. Well, she looked at us.",
	},
	{
		what = "A forgotten Leberkäse in the oven. The kitchen is full of smoke.",
		gear = "fan",
		thanks = "The second Leberkäse is for you!",
	},
	{
		what = "A cow stands on the road and does not discuss.",
		gear = "rope",
		thanks = "The cow is home. She sends her regards.",
	},
	{
		what = "A tractor is stuck in the mud. So is the second tractor.",
		gear = "rope",
		thanks = "Both tractors are clean again. Almost.",
	},
	{
		what = "The cellar is a swimming pool. Nobody ordered one.",
		gear = "pump",
		thanks = "The cellar is dry. The ducks have moved out.",
	},
	{
		what = "The washing machine won. Water in the whole flat.",
		gear = "pump",
		thanks = "Thank you! All socks were found. Not in pairs.",
	},
	{
		what = "A parrot sits on the church clock and shouts the wrong time.",
		gear = "ladder",
		thanks = "It is quiet again at seven. Or at nine.",
	},
	{
		what = "A truck lost 4,000 bread rolls in the roundabout.",
		gear = "broom",
		thanks = "The pigeons are a little sad. We are not.",
	},
	{
		what = "The disco fog machine cannot stop. Grandma still dances.",
		gear = "fan",
		thanks = "Grandma says: same time next week.",
	},
	{
		what = "The hiking club took the scenic way. It is night now.",
		gear = "lamp",
		thanks = "All 12 hikers are back. They want to do it again.",
	},
	{
		what = "A goat stands on a garage roof and looks proud.",
		gear = "ladder",
		thanks = "The goat came down when nobody looked.",
	},
	{
		what = "A tree lies across the bike path. Nobody was near.",
		gear = "rope",
		thanks = "The path is free. The tree becomes a bench.",
	},
	{
		what = "The brass band is stuck in the lift. They practise.",
		gear = "lamp",
		thanks = "We played a march for you. Sorry about the volume.",
	},
	{
		what = "A pond moved into the underground car park.",
		gear = "pump",
		thanks = "The car park is a car park again.",
	},
	{
		what = "Confetti cannon at the wedding. The road is pink now.",
		gear = "broom",
		thanks = "There is still confetti. There will always be confetti.",
	},
	{
		what = "Someone grills on the balcony. It smells great and looks grey.",
		gear = "fan",
		thanks = "Next time we grill outside. You are invited.",
	},
	{
		what = "A drone hangs in the maypole. The pilot is eight.",
		gear = "ladder",
		thanks = "The drone is grounded. The pilot too.",
	},
	{
		what = "The treasure hunt went into a very dark cave.",
		gear = "lamp",
		thanks = "Treasure found! It was chocolate. It was.",
	},
	{
		what = "A camper van tried a short cut over the meadow.",
		gear = "rope",
		thanks = "The navigation system has apologised.",
	},
	{
		what = "Broken jars in front of the shop. The road is jam.",
		gear = "broom",
		thanks = "Take a jar with you. We have a few left.",
	},
	{
		what = "The fountain on the square is too motivated.",
		gear = "pump",
		thanks = "The fountain is calm. The tourists dry.",
	},
	{
		what = "Burnt popcorn at the cinema. The film was good, they say.",
		gear = "fan",
		thanks = "Two free tickets are in the box. No popcorn.",
	},
	{
		what = "A black cow is lost at night. Please be patient.",
		gear = "lamp",
		thanks = "Found. She was behind us the whole time.",
	},
	{
		what = "A hot-air balloon parked on the school roof.",
		gear = "ladder",
		thanks = "Best school day of the year, say the kids.",
	},
	{
		what = "Snow slid from the roof. The front door is somewhere below.",
		gear = "broom",
		thanks = "We found the door. And last year's sledge.",
	},
	{
		what = "A tourist bus is stuck in the narrowest lane of the town.",
		gear = "rope",
		thanks = "The bus is out. Everybody has 200 photos of it.",
	},
} :: { Story }

-- Words of the display. The first language is the one it should have.
Logic.languages = {
	{
		name = "English",
		title = "ALARM",
		vehicle = "Vehicle",
		street = "Street",
		gate = "Gate",
		arrow = "Way",
		gear = "Bring along",
	},
	{
		name = "Pongauerisch",
		title = "HOPPAUF!",
		vehicle = "Wos foahrt?",
		street = "Wohi?",
		gate = "Wöchas Toa?",
		arrow = "Wo aussi?",
		gear = "Wos brauch ma?",
	},
	{
		name = "Latina",
		title = "CITO!",
		vehicle = "Currus",
		street = "Via",
		gate = "Porta",
		arrow = "Directio",
		gear = "Instrumentum",
	},
} :: { { [string]: string } }

-- What the crew thinks when a tile is wrong. %s is what the tile says.
Logic.confused = {
	vehicle = "%d people, but the display says: %s.",
	street = "%s? There is no alarm in that street.",
	gate = "Gate %s stays shut. Our engine is somewhere else.",
	arrow = "The display says %s. The street is the other way.",
	gear = "%s? For this? The crew looks at each other.",
}

local SECONDS = { 0, 34, 75 }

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
local function find(list: { any }, id: string): any
	for _, item in list do
		if item.id == id then
			return item
		end
	end
	return nil
end
function Logic.vehicle(id: string): { id: string, name: string, seats: number }
	return find(Logic.vehicles, id)
end
function Logic.gear(id: string): { id: string, name: string, hint: string? }
	return find(Logic.gears, id) or find(Logic.jokes, id)
end
-- The words on a tile.
function Logic.name(kind: string, value: string): string
	if kind == "vehicle" then
		return Logic.vehicle(value).name
	elseif kind == "gear" then
		return Logic.gear(value).name
	elseif kind == "gate" then
		return "Gate " .. value
	end
	return value
end

function Logic.deal(level: number, random: Rand): { Wave }
	local stories = shuffled(Logic.stories, random)
	local groups = shuffled(Logic.streets, random)
	local vehicles = shuffled(Logic.vehicles, random)
	local extras = shuffled({ "arrow", "gear", if random() < 0.5 then "arrow" else "gear" }, random)
	local used = 0
	local function alarm(slots: { string }, gate: string, arrow: string, gears: { [string]: boolean }?): Alarm
		used += 1
		-- two crews at the same time never need the same thing
		local at = used
		while gears and gears[stories[at].gear] do
			at += 1
		end
		local story = stories[at]
		stories[at], stories[used] = stories[used], stories[at]
		if gears then
			gears[story.gear] = true
		end
		local vehicle = vehicles[(used - 1) % #vehicles + 1]
		return {
			story = story,
			street = groups[used][pick(random, 3)],
			people = vehicle.seats,
			vehicle = vehicle.id,
			gate = gate,
			arrow = arrow,
			gear = story.gear,
			slots = slots,
		}
	end
	-- the right tiles and `wrong[kind]` others of each kind
	local function tiles(alarms: { Alarm }, wrong: { [string]: number }): { Tile }
		local list: { Tile } = {}
		local known: { [string]: boolean } = {}
		local function put(kind: string, value: string): boolean
			local key = kind .. ":" .. value
			if known[key] then
				return false
			end
			known[key] = true
			table.insert(list, { id = 0, kind = kind, value = value })
			return true
		end
		for _, a in alarms do
			for _, kind in a.slots do
				put(kind, (a :: any)[kind])
			end
		end
		for kind, count in wrong do
			local options: { string } = {}
			if kind == "vehicle" then
				for _, v in shuffled(Logic.vehicles, random) do
					table.insert(options, v.id)
				end
			elseif kind == "gate" then
				options = shuffled(Logic.gates, random)
			elseif kind == "arrow" then
				options = shuffled(Logic.arrows, random)
			elseif kind == "street" then
				for i, a in shuffled(alarms, random) do
					for _, group in Logic.streets do
						if table.find(group, a.street) then
							for k, name in shuffled(group, random) do
								table.insert(options, math.min((k - 1) * i + 1, #options + 1), name)
							end
						end
					end
				end
			else
				table.insert(options, Logic.jokes[pick(random, #Logic.jokes)].id)
				for _, g in shuffled(Logic.gears, random) do
					table.insert(options, g.id)
				end
			end
			for _, value in options do
				if count <= 0 then
					break
				end
				if put(kind, value) then
					count -= 1
				end
			end
		end
		list = shuffled(list, random)
		for id, tile in list do
			tile.id = id
		end
		return list
	end

	local waves: { Wave } = {}
	local gates = shuffled(Logic.gates, random)
	if level == 1 then
		for i = 1, 2 do
			local a = alarm({ "vehicle", "street", "gate" }, gates[i], Logic.arrows[pick(random, 3)])
			table.insert(
				waves,
				{ alarms = { a }, tiles = tiles({ a }, { vehicle = 1, street = 1, gate = 1 }) }
			)
		end
	elseif level == 2 then
		for i = 1, 3 do
			local extra = extras[i]
			local a = alarm({ "vehicle", "street", "gate", extra }, gates[i], Logic.arrows[pick(random, 3)])
			local wrong = { vehicle = 1, street = 1, gate = 1, [extra] = 1 }
			table.insert(waves, { alarms = { a }, tiles = tiles({ a }, wrong), seconds = SECONDS[2] })
		end
	else
		for i = 1, 2 do
			local g = shuffled(Logic.gates, random)
			local ways = shuffled(Logic.arrows, random)
			local gears = {}
			local one, two = { "vehicle", "street", "gate" }, { "vehicle", "street", "gate" }
			if i == 2 then
				table.insert(one, extras[1])
				table.insert(two, if extras[1] == "arrow" then "gear" else "arrow")
			end
			local a = alarm(one, g[1], ways[1], gears)
			local b = alarm(two, g[2], ways[2], gears)
			local wrong = if i == 1
				then { vehicle = 1, street = 1, gate = 1 }
				else { gate = 2, gear = 1, arrow = 1 }
			local swap: Swap? = nil
			if i == 2 then
				local who = pick(random, 2)
				swap = { alarm = who, from = g[who], to = g[3] }
			end
			table.insert(
				waves,
				{ alarms = { a, b }, tiles = tiles({ a, b }, wrong), seconds = SECONDS[3], swap = swap }
			)
		end
	end
	return waves
end

-- `placed[kind]` = tile in the slot of that kind. Returns the kinds that are empty and the kinds that are wrong.
function Logic.check(alarm: Alarm, placed: { [string]: Tile }): ({ string }, { string })
	local missing, wrong = {}, {}
	for _, kind in alarm.slots do
		local tile = placed[kind]
		if not tile then
			table.insert(missing, kind)
		elseif tile.value ~= (alarm :: any)[kind] then
			table.insert(wrong, kind)
		end
	end
	return missing, wrong
end
-- The gate is blocked: from now on the other one is right.
function Logic.block(wave: Wave)
	local swap = wave.swap
	if swap then
		wave.alarms[swap.alarm].gate = swap.to
	end
end
function Logic.confusedText(alarm: Alarm, kind: string, tile: Tile): string
	local name = Logic.name(kind, tile.value)
	if kind == "vehicle" then
		return string.format(Logic.confused.vehicle, alarm.people, name)
	elseif kind == "gate" then
		return string.format(Logic.confused.gate, tile.value)
	end
	return string.format((Logic.confused :: any)[kind], name)
end

return Logic
