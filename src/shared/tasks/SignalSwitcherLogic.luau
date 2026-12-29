--!strict
--[[
Signal Switcher: rules without Roblox. The control room wishes for pictures, the player switches them.
`random` returns a number in [0, 1). All functions change the round and return what happened, in order.
A wish that nobody fulfils in time is done by a colleague: one mistake, and the shift goes on.
]]
export type Kind = "Show" | "Spare" | "Swap" | "All"
export type Wish = {
	id: number,
	kind: Kind,
	source: string?, -- nil for Spare and Swap
	screen: number, -- Swap: the first one. All: 0
	other: number?, -- Swap: the second one
	text: string,
	place: string, -- the screens in words
	seat: number, -- 1..4, who is asking
	left: number, -- seconds
	total: number,
	late: boolean, -- only the last wish: it waits, but it was late
}
export type Event = {
	kind: string, -- Wish, Right, Wrong, Late, Dark, Nothing or Over
	wish: Wish?,
	screen: number?,
	source: string?,
	why: string?, -- Nothing: "Quiet", "Broken" or "Same"
}
export type Level = {
	columns: number,
	rows: number,
	sources: number,
	wishes: number, -- before the last big one
	atOnce: { number }, -- at the start and at the end; everything here goes from the first to the second
	seconds: { number },
	gap: { number },
	indirect: number, -- share of wishes that do not name the source
	swaps: { number }, -- wish numbers
	darks: { number },
	last: string, -- source of the last wish
}
export type Round = {
	level: number,
	spec: Level,
	random: () -> number,
	screens: { string }, -- screen -> source, "" = black
	sources: { string },
	broken: string?, -- the source whose cable is out
	wishes: { Wish },
	made: number,
	done: number,
	gap: number, -- seconds to the next wish
	lastSeat: number,
	asked: { [string]: number },
	over: boolean,
}

local Logic = {}

Logic.SEATS = 4
Logic.levels = {
	{
		columns = 3,
		rows = 1,
		sources = 6,
		wishes = 9,
		atOnce = { 1, 1 },
		seconds = { 24, 18 },
		gap = { 1.1, 0.5 },
		indirect = 0,
		swaps = {},
		darks = {},
		last = "Coffee",
	},
	{
		columns = 2,
		rows = 2,
		sources = 7,
		wishes = 14,
		atOnce = { 1, 2 },
		seconds = { 18, 14 },
		gap = { 1.2, 0.5 },
		indirect = 0.6,
		swaps = {},
		darks = {},
		last = "Oak",
	},
	{
		columns = 3,
		rows = 2,
		sources = 9,
		wishes = 18,
		atOnce = { 1, 2.6 },
		seconds = { 18, 14 },
		gap = { 1.1, 0.45 },
		indirect = 0.5,
		swaps = { 3, 7, 11, 16 },
		darks = { 5, 9, 14 },
		last = "Mountain",
	},
} :: { Level }

Logic.sources = { "Map", "Radar", "Traffic", "Vehicles", "News", "Coffee", "Oak", "Mountain", "River" }
Logic.names = {
	Map = "City map",
	Radar = "Rain radar",
	Traffic = "Traffic cam",
	Vehicles = "Vehicle list",
	News = "News",
	Coffee = "Coffee cam",
	Oak = "Old oak cam",
	Mountain = "Mountain cam",
	River = "River level",
} :: { [string]: string }
-- What people say when they do not say what they mean.
Logic.hints = {
	Map = {
		"Where exactly is Mill Street?",
		"Which road goes to the old bakery?",
		"Is that street a dead end?",
	},
	Radar = {
		"Where is all that rain coming from?",
		"Do I need my umbrella at six?",
		"How long until the storm is here?",
	},
	Traffic = {
		"Is the big junction still full?",
		"Why is everybody honking out there?",
		"Can I still get home by car?",
	},
	Vehicles = {
		"Which engine is free right now?",
		"Who is back at the station?",
		"Do we have a ladder left?",
	},
	News = {
		"What do they say about us on TV?",
		"Did we make the headlines?",
		"Is that reporter still talking?",
	},
	Coffee = { "Is there anything left in the pot?", "Who took the last cup?", "Is the kitchen queue short?" },
	Oak = {
		"Is Schnitzel up there again?",
		"I heard a meow. Where is he?",
		"Trudi asks about her cat again.",
	},
	Mountain = { "Can you see the summit today?", "Is there snow up there already?", "How is the sunset?" },
	River = {
		"Is the bridge still dry?",
		"How high is the water now?",
		"Do we need the sandbags?",
	},
} :: { [string]: { string } }
Logic.last = {
	"Shift is over! Coffee cam, please. The whole wall!",
	"Schnitzel is in the tree again! Everybody wants to see it. The whole wall!",
	"The storm is over! Show us the mountains. The whole wall!",
}
local SPARE = { "Black screen! Any spare picture, quick!", "It went dark! Give me something that works!" }
local SWAP = { "Please swap these two.", "These two the other way round, please." }
local DIRECT = { "%s, please!", "I need the %s.", "%s for me, thank you." }

local FORGIVE = 4 -- extra seconds for everybody after a wrong picture
local PAIR = { 2.6, 0.7 } -- seconds until the second wish, first and last in the round
local SPARE_SHARE = 0.85 -- a black screen is a bit more urgent

local function pickFrom(round: Round, count: number): number
	return math.clamp(math.floor(round.random() * count) + 1, 1, count)
end
local function between(pair: { number }, share: number): number
	return pair[1] + (pair[2] - pair[1]) * math.clamp(share, 0, 1)
end

function Logic.screenName(round: Round, screen: number): string
	local spec = round.spec
	local column = (screen - 1) % spec.columns + 1
	local side = if column == 1 then "left" elseif column == spec.columns then "right" else "middle"
	if spec.rows == 1 then
		return side
	end
	return (if screen <= spec.columns then "top " else "bottom ") .. side
end

function Logic.new(level: number, random: () -> number): Round
	local spec = Logic.levels[math.clamp(level, 1, #Logic.levels)]
	local round: Round = {
		level = level,
		spec = spec,
		random = random,
		screens = {},
		sources = {},
		broken = nil,
		wishes = {},
		made = 0,
		done = 0,
		gap = 0.8,
		lastSeat = 0,
		asked = {},
		over = false,
	}
	for i = 1, spec.sources do
		round.sources[i] = Logic.sources[i]
	end
	local deck = table.clone(round.sources)
	for i = #deck, 2, -1 do
		local j = pickFrom(round, i)
		deck[i], deck[j] = deck[j], deck[i]
	end
	for i = 1, spec.columns * spec.rows do
		round.screens[i] = deck[i]
	end
	return round
end

function Logic.onWall(round: Round, source: string): boolean
	return table.find(round.screens, source) ~= nil
end
local function wantedScreen(round: Round, screen: number): boolean
	for _, wish in round.wishes do
		if wish.screen == screen or wish.other == screen then
			return true
		end
	end
	return false
end
local function wantedSource(round: Round, source: string): boolean
	for _, wish in round.wishes do
		if wish.source == source then
			return true
		end
	end
	return false
end

-- Working sources that are not on the wall. `free` leaves out those that somebody is asking for.
function Logic.spares(round: Round, free: boolean): { string }
	local list = {}
	for _, source in round.sources do
		if
			source ~= round.broken
			and not Logic.onWall(round, source)
			and not (free and wantedSource(round, source))
		then
			table.insert(list, source)
		end
	end
	return list
end
local function freeScreens(round: Round): { number }
	local list = {}
	for screen, source in round.screens do
		if source ~= "" and not wantedScreen(round, screen) then
			table.insert(list, screen)
		end
	end
	return list
end

-- The free seat that is not on the side of the last one, so the eyes go left and right.
local function nextSeat(round: Round): number
	local taken: { [number]: boolean } = {}
	for _, wish in round.wishes do
		taken[wish.seat] = true
	end
	for _, seat in if round.lastSeat % 2 == 1 then { 2, 4, 1, 3 } else { 1, 3, 2, 4 } do
		if not taken[seat] and seat ~= round.lastSeat then
			return seat
		end
	end
	return if taken[round.lastSeat] then 1 else math.max(round.lastSeat, 1)
end

local function add(round: Round, kind: Kind, screen: number, seconds: number, text: string): Wish
	round.made += 1
	local wish: Wish = {
		id = round.made,
		kind = kind,
		source = nil,
		screen = screen,
		other = nil,
		text = text,
		place = if screen > 0 then Logic.screenName(round, screen) else "all screens",
		seat = nextSeat(round),
		left = seconds,
		total = seconds,
		late = false,
	}
	round.lastSeat = wish.seat
	table.insert(round.wishes, wish)
	return wish
end

local function newWish(round: Round, events: { Event })
	local spec = round.spec
	local number = round.made + 1
	local share = (number - 1) / (spec.wishes - 1)
	local seconds = between(spec.seconds, share)
	if number > spec.wishes then
		if #round.wishes == 0 then
			local wish = add(round, "All", 0, seconds + 4, Logic.last[round.level])
			wish.source = spec.last
			table.insert(events, { kind = "Wish", wish = wish })
		end
		return
	end
	local screens = freeScreens(round)
	if table.find(spec.darks, number) and not round.broken and #screens > 0 then
		local screen = screens[pickFrom(round, #screens)]
		local source = round.screens[screen]
		round.screens[screen] = ""
		round.broken = source
		local wish = add(round, "Spare", screen, seconds * SPARE_SHARE, SPARE[pickFrom(round, #SPARE)])
		table.insert(events, { kind = "Dark", screen = screen, source = source, wish = wish })
		table.insert(events, { kind = "Wish", wish = wish })
		return
	end
	if table.find(spec.swaps, number) and #screens >= 2 then
		local first = pickFrom(round, #screens)
		local one = screens[first]
		table.remove(screens, first)
		local two = screens[pickFrom(round, #screens)]
		if round.screens[one] ~= round.screens[two] then
			local low, high: number = math.min(one, two), math.max(one, two)
			local wish = add(round, "Swap", low, seconds, SWAP[pickFrom(round, #SWAP)])
			wish.other = high
			wish.place = Logic.screenName(round, low) .. " and " .. Logic.screenName(round, high)
			table.insert(events, { kind = "Wish", wish = wish })
			return
		end
		screens = freeScreens(round)
	end
	local sources = Logic.spares(round, true)
	if #sources == 0 or #screens == 0 then
		return -- a moment later there is room again
	end
	local source = sources[pickFrom(round, #sources)]
	local text: string
	if round.random() < spec.indirect then
		local asked = (round.asked[source] or pickFrom(round, 3)) + 1
		round.asked[source] = asked
		local hints = Logic.hints[source]
		text = hints[asked % #hints + 1]
	else
		text = string.format(DIRECT[pickFrom(round, #DIRECT)], Logic.names[source])
	end
	local wish = add(round, "Show", screens[pickFrom(round, #screens)], seconds, text)
	wish.source = source
	table.insert(events, { kind = "Wish", wish = wish })
end

local function drop(round: Round, wish: Wish)
	local index = table.find(round.wishes, wish)
	if index then
		table.remove(round.wishes, index)
	end
	round.done += 1
	local share = round.made / round.spec.wishes
	round.gap = if round.made >= round.spec.wishes then 1.2 else between(round.spec.gap, share)
end

-- Makes the wish true on the wall.
local function apply(round: Round, wish: Wish, source: string?)
	local screens = round.screens
	if wish.kind == "Swap" then
		local a, b = wish.screen, wish.other :: number
		screens[a], screens[b] = screens[b], screens[a]
	elseif wish.kind == "All" then
		for screen in screens do
			screens[screen] = wish.source :: string
		end
	else
		screens[wish.screen] = (source or wish.source) :: string
		if wish.kind == "Spare" then
			round.broken = nil -- somebody has put the cable back
		end
	end
end

local function right(round: Round, wish: Wish, source: string?): { Event }
	apply(round, wish, source)
	drop(round, wish)
	local events: { Event } =
		{ { kind = "Right", wish = wish, screen = wish.screen, source = source or wish.source } }
	if wish.kind == "All" then
		round.over = true
		table.insert(events, { kind = "Over" })
	end
	return events
end
local function wrong(round: Round, screen: number, source: string?): { Event }
	for _, wish in round.wishes do
		wish.left = math.min(wish.total, wish.left + FORGIVE)
	end
	return { { kind = "Wrong", screen = screen, source = source } }
end

-- Two screens change their pictures (level 3).
function Logic.swap(round: Round, a: number, b: number): { Event }
	if round.over or a == b then
		return {}
	end
	for _, wish in round.wishes do
		if
			wish.kind == "Swap"
			and ((wish.screen == a and wish.other == b) or (wish.screen == b and wish.other == a))
		then
			return right(round, wish, nil)
		end
	end
	if #round.wishes == 0 then
		return { { kind = "Nothing", why = "Quiet", screen = b } }
	end
	return wrong(round, b, round.screens[a])
end

-- A source goes to a screen.
function Logic.put(round: Round, source: string, screen: number): { Event }
	if round.over or round.screens[screen] == nil or not table.find(round.sources, source) then
		return {}
	elseif source == round.broken then
		return { { kind = "Nothing", why = "Broken", screen = screen, source = source } }
	end
	for _, wish in round.wishes do
		if wish.kind == "All" then
			if wish.source == source then
				return right(round, wish, nil)
			end
		elseif wish.kind == "Swap" then
			-- one half of a swap is clear enough
			local a, b = wish.screen, wish.other :: number
			if
				(screen == a and source == round.screens[b]) or (screen == b and source == round.screens[a])
			then
				return right(round, wish, nil)
			end
		elseif wish.screen == screen then
			if wish.kind == "Show" and wish.source == source then
				return right(round, wish, nil)
			elseif wish.kind == "Spare" and not Logic.onWall(round, source) then
				return right(round, wish, source)
			end
		end
	end
	if #round.wishes == 0 then
		return { { kind = "Nothing", why = "Quiet", screen = screen, source = source } }
	elseif round.screens[screen] == source then
		return { { kind = "Nothing", why = "Same", screen = screen, source = source } }
	end
	return wrong(round, screen, source)
end

function Logic.tick(round: Round, delta: number): { Event }
	local events: { Event } = {}
	if round.over then
		return events
	end
	for _, wish in table.clone(round.wishes) do
		wish.left = math.max(0, wish.left - delta)
		if wish.left > 0 or wish.late then
			continue
		end
		if wish.kind == "All" then
			wish.late = true
			table.insert(events, { kind = "Late", wish = wish, screen = 0 })
		else
			local source = wish.source
			if wish.kind == "Spare" then
				local spares = Logic.spares(round, true)
				source = spares[1] or Logic.spares(round, false)[1] or round.broken
			end
			apply(round, wish, source)
			drop(round, wish)
			table.insert(events, { kind = "Late", wish = wish, screen = wish.screen, source = source })
		end
	end
	round.gap -= delta
	local share = round.made / round.spec.wishes
	local most = math.floor(between(round.spec.atOnce, share) + 0.5)
	if round.gap <= 0 and #round.wishes < most then
		newWish(round, events)
		-- the second one comes while the first is still being read
		round.gap = between(PAIR, share)
	end
	return events
end

function Logic.progress(round: Round): number
	return round.done / (round.spec.wishes + 1)
end

return Logic
