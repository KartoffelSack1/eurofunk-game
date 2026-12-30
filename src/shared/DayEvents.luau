--!strict
-- The surprise of the day: one small event for the whole day, from day 2 on. Pure: only the day number decides.
-- `factors` is the only place with effects. Game reads them, and the texts for the player are made from them.
local Types = require("./Types")

export type Factors = {
	pay: number?, -- all tasks
	level1: number?, -- tasks of this level
	level2: number?,
	level3: number?,
	xp: number?,
	walk: number?,
	snack: number?, -- price of snacks
	dayEnd: number?, -- the bonus at the time clock
	lost: number?, -- money for lost things
}
-- A paper sign in the world. tag and id name an anchor of the map, without id all of them.
export type Sign = { tag: string, id: string?, text: string }
export type Event = {
	id: string,
	title: string,
	joke: string,
	icon: string,
	color: string,
	factors: Factors,
	soldOut: string?, -- a snack that is missing today
	cake: boolean?, -- the cake is there
	signs: { Sign },
}

local DayEvents = {}
DayEvents.FIRST = 2
local STEP = 3 -- each round through the list starts three events later

DayEvents.list = {
	{
		id = "Leberkaese",
		title = "Leberkäse Wednesday",
		joke = "It is not even Wednesday. Nobody complains.",
		icon = "flame",
		color = "#F08A24",
		factors = { snack = 0.5 },
		signs = { { tag = "Interact", id = "Snack", text = "HALF PRICE!\nMahlzeit!" } },
	},
	{
		id = "NoCoffee",
		title = "The coffee machine is broken",
		joke = "Nobody stands around today. Nobody smiles either.",
		icon = "cup",
		color = "#9A6A43",
		factors = { pay = 1.1, walk = 0.9 },
		soldOut = "Coffee",
		signs = { { tag = "Interact", id = "HearFlurfunk", text = "Out of order.\nWe are all very sad." } },
	},
	{
		id = "Labels",
		title = "Somebody labelled everything",
		joke = "Even the label printer has a label now.",
		icon = "tool",
		color = "#F5C330",
		factors = { level3 = 1.2 },
		signs = {
			{ tag = "Door", text = "DOOR" },
			{ tag = "NPC", text = "PERSON" },
			{ tag = "Interact", id = "Lift", text = "GOES UP\n(and down)" },
			{ tag = "Interact", id = "TimeClock", text = "CLOCK" },
		},
	},
	{
		id = "Network",
		title = "The network is fast today",
		joke = "IT Core says: do not touch anything. Do not even look.",
		icon = "bolt",
		color = "#4AA8FF",
		factors = { pay = 1.1 },
		signs = { { tag = "Interact", id = "TimeClock", text = "Network: FAST\nPlease do not ask why." } },
	},
	{
		id = "Visitors",
		title = "Visitors in the house: smile!",
		joke = "Somebody even hid the box of old cables.",
		icon = "team",
		color = "#37B97A",
		factors = { dayEnd = 1.5 },
		signs = {
			{ tag = "NPC", id = "FrontDesk", text = "Please smile.\nBoth sides of the mouth." },
			{ tag = "Interact", id = "Lift", text = "VISITORS:\nthe stairs are nicer." },
		},
	},
	{
		id = "LiftMusic",
		title = "The lift plays music",
		joke = "One song, very short, very often. You will hum it.",
		icon = "speaker",
		color = "#B07CE8",
		factors = { xp = 1.25 },
		signs = { { tag = "Interact", id = "Lift", text = "NOW PLAYING:\nLift song no. 1" } },
	},
	{
		id = "Fenstertag",
		title = "Fenstertag",
		joke = "Half of the colleagues are away. The other half is you.",
		icon = "calendar",
		color = "#E8587A",
		factors = { xp = 2 },
		signs = { { tag = "Interact", id = "TimeClock", text = "Fenstertag.\nBack on Monday. Maybe." } },
	},
	{
		id = "Updates",
		title = "Update day",
		joke = "Please do not switch off the building.",
		icon = "server",
		color = "#4AA8FF",
		factors = { level1 = 1.25 },
		signs = { { tag = "Station", text = "Updating ... 99%\nSince 7:30." } },
	},
	{
		id = "Chairs",
		title = "New chairs with better wheels",
		joke = "There was a race. There will be a form about it.",
		icon = "chair",
		color = "#5FC7BE",
		factors = { walk = 1.15 },
		signs = { { tag = "Interact", id = "TimeClock", text = "No chair races!\nRecord: 4.2 seconds." } },
	},
	{
		id = "Birthday",
		title = "The goblin has his birthday",
		joke = "He is 200, or 34. He does not like the question.",
		icon = "star",
		color = "#F5B92E",
		factors = { xp = 1.1 },
		cake = true,
		signs = { { tag = "NPC", id = "GoblinHero", text = "BIRTHDAY GOBLIN\nNo hugs." } },
	},
	{
		id = "NoMeeting",
		title = "The big meeting is cancelled",
		joke = "Eight people were seen working at the same time.",
		icon = "clock",
		color = "#37B97A",
		factors = { dayEnd = 2 },
		signs = { { tag = "Interact", id = "TimeClock", text = "Meeting: CANCELLED\nPlease stay calm." } },
	},
	{
		id = "Cleaning",
		title = "Big cleaning day",
		joke = "Under the cupboards is a second company.",
		icon = "home",
		color = "#7CC4FF",
		factors = { lost = 2 },
		signs = { { tag = "Interact", id = "TimeClock", text = "Found something?\nToday it pays double." } },
	},
	{
		id = "Rain",
		title = "Rain on the balcony",
		joke = "So everybody is inside, and strangely busy.",
		icon = "mountain",
		color = "#8FA9C4",
		factors = { level2 = 1.2 },
		signs = { { tag = "Interact", id = "TimeClock", text = "Balcony closed.\nThe fish are happy." } },
	},
	{
		id = "Fruit",
		title = "The fruit basket is full",
		joke = "Two apples and a banana. People are taking photos.",
		icon = "cup",
		color = "#9BE05A",
		factors = { snack = 0.75, xp = 1.1 },
		signs = { { tag = "Interact", id = "Snack", text = "One apple each.\nWe count them." } },
	},
} :: { Event }

function DayEvents.ofDay(day: number): Event?
	if day < DayEvents.FIRST then
		return nil
	end
	local index, all = day - DayEvents.FIRST, #DayEvents.list
	return DayEvents.list[(index + index // all * STEP) % all + 1]
end

-- nil during the story and before day 2
function DayEvents.today(state: Types.State): Event?
	return if state.step == "Done" then DayEvents.ofDay(state.day) else nil
end

function DayEvents.factor(state: Types.State, key: string): number
	local event = DayEvents.today(state)
	return if event then (event.factors :: any)[key] or 1 else 1
end

local WORDS: { { string } } = {
	{ "pay", "Tasks pay" },
	{ "level1", "Level 1 tasks pay" },
	{ "level2", "Level 2 tasks pay" },
	{ "level3", "Level 3 tasks pay" },
	{ "xp", "XP" },
	{ "walk", "Walking" },
	{ "snack", "Snack prices" },
	{ "dayEnd", "Clock-out bonus" },
	{ "lost", "Lost things pay" },
}
-- "Tasks pay +10%, walking -10%"
function DayEvents.effect(event: Event): string
	local parts: { string } = {}
	for _, one in WORDS do
		local factor = (event.factors :: any)[one[1]]
		if factor then
			local change = math.floor((factor - 1) * 100 + 0.5)
			local much = if factor >= 2 then `x{factor}` elseif change > 0 then `+{change}%` else `{change}%`
			local words = if #parts > 0 and one[1] ~= "xp" then string.lower(one[2]) else one[2]
			table.insert(parts, `{words} {much}`)
		end
	end
	if event.cake then
		table.insert(parts, "cake at the counter")
	end
	return table.concat(parts, ", ")
end

return DayEvents
