--!strict
-- lune run tests/game.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local task = require("@lune/task")

local Economy = require("../src/shared/Economy")
local Game = require("../src/shared/Game")
local Steps = require("../src/shared/Steps")
local Types = require("../src/shared/Types")

type State = Types.State

local checks, failures = 0, 0
local function check(name: string, ok: boolean)
	checks += 1
	if not ok then
		failures += 1
		print("FAIL " .. name)
	end
end

local function same(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not same(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end
local function equal(name: string, got: any, want: any)
	check(`{name}: got {tostring(got)}, want {tostring(want)}`, same(got, want))
end

local function freeze(value: any): any
	if type(value) == "table" and not table.isfrozen(value) then
		for _, child in value do
			freeze(child)
		end
		table.freeze(value)
	end
	return value
end

-- Every state is deep frozen, so any mutation inside Game.apply is an error.
local function apply(state: State, action: any, now: number?): (State, { any })
	return Game.apply(freeze(state), freeze(action), now or 1000)
end
local function find(effects: { any }, kind: string): any
	for _, effect in effects do
		if effect.type == kind then
			return effect
		end
	end
	return nil
end
local function refuse(name: string, state: State, action: any, now: number?)
	local after, effects = apply(state, action, now)
	check(name .. " returns the same state", after == state)
	check(name .. " has no effects", #effects == 0)
end
local function with(state: State, changes: { [string]: any }): State
	local copy: any = table.clone(state)
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

local PARTS = { "Frame", "RackBody", "Backbone", "Top", "Touchscreen", "Monitors", "LightBar" }
local CABLES = { "Uplink", "Desk", "Radio", "Phone", "VideoWall" }

-- Every row of the step table: the actions that leave the step, and its waypoint.
local STORY: { { id: string, waypoint: string?, actions: { any } } } = {
	{ id = "MeetFrontDesk", waypoint = "FrontDesk", actions = { { type = "Talk", npc = "FrontDesk" } } },
	{ id = "ClockIn", waypoint = "TimeClock", actions = { { type = "ClockIn" } } },
	{ id = "GoComSol", waypoint = "ComSol", actions = { { type = "Talk", npc = "ComSolLead" } } },
	{
		id = "DeskFit",
		waypoint = "ComSolBench",
		actions = {
			{ type = "StartDeskFit", level = 1 },
			{ type = "FinishDeskFit", level = 1, mistakes = 0 },
		},
	},
	{ id = "BuyLaptop", actions = { { type = "BuyUpgrade", id = "Laptop" } } },
	{ id = "HearFlurfunk", waypoint = "CoffeeKitchen", actions = { { type = "HearFlurfunk" } } },
	{ id = "LoadVan", waypoint = "LoadingBay", actions = { { type = "AcceptTrip" } } },
	{ id = "BuildDesk", waypoint = "BuildDesk", actions = {} },
	{ id = "WireRack", waypoint = "ServerRack", actions = {} },
	{
		id = "ConnectDevices",
		waypoint = "DeviceShelf",
		actions = {
			{ type = "ConnectDevice", device = "Radio", port = "Radio" },
			{ type = "ConnectDevice", device = "Phone", port = "Phone" },
		},
	},
	{
		id = "TestCall",
		waypoint = "TestPhone",
		actions = {
			{ type = "AnswerCall" },
			{ type = "LocateCall", place = "OldOak" },
			{ type = "SendUnit", unit = "Fire" },
		},
	},
	{ id = "GoHome", waypoint = "VanMusterstadt", actions = { { type = "ReturnHome" } } },
	{ id = "ClockOut", waypoint = "TimeClock", actions = { { type = "ClockOut" } } },
	{ id = "Done", actions = {} },
}
for _, part in PARTS do
	table.insert(STORY[8].actions, { type = "PlacePart", part = part })
end
for _, cable in CABLES do
	table.insert(STORY[9].actions, { type = "PatchCable", cable = cable, port = cable })
end

local JUNK: { any } =
	{ 0 / 0, math.huge, -math.huge, -1, 0, 0.5, 4, 1e308, "", "Nope", "__index", true, false, {} }
local FIELDS: { [string]: { string } } = {
	Talk = { "npc" },
	StartDeskFit = { "level" },
	FinishDeskFit = { "level", "mistakes" },
	BuyUpgrade = { "id" },
	PlacePart = { "part" },
	PatchCable = { "cable", "port" },
	ConnectDevice = { "device", "port" },
	LocateCall = { "place" },
	SendUnit = { "unit" },
	SetSetting = { "key", "value" },
}
local NO_FIELDS = {
	"ClockIn",
	"ClockOut",
	"CancelDeskFit",
	"LockLaptop",
	"HearFlurfunk",
	"AcceptTrip",
	"AnswerCall",
	"ReturnHome",
}

-- Story, step by step
local at: { [string]: State } = {}
local state = Game.new()
local now = 1000
equal("number of steps", #Steps.list, #STORY)
for index, row in STORY do
	equal(`step {index}`, state.step, row.id)
	equal(`list {index}`, Steps.list[index].id, row.id)
	equal(`waypoint of {row.id}`, Steps.waypoint(row.id), row.waypoint)
	equal(`waypointFor {row.id}`, Steps.waypointFor(state), row.waypoint)
	at[row.id] = state
	for number, action in row.actions do
		equal(`{row.id} is not left early`, state.step, row.id)
		now += 5
		local effects
		state, effects = apply(state, action, now)
		local changed = find(effects, "StepChanged")
		if number == #row.actions then
			equal(`next of {row.id}`, Steps.next(row.id :: any), STORY[index + 1].id)
			equal(`{row.id} announces the next step`, changed and changed.step, STORY[index + 1].id)
		else
			check(`{row.id} no early StepChanged`, changed == nil)
		end
	end
end
equal("Done stays", Steps.next("Done"), "Done")
equal("money after the story", state.money, 310) -- 15 - 10 laptop - 5 Jause + 300 trip + 10 for clocking out
equal("16:00 after the story", state.minutes, 16 * 60)
equal(
	"chip and clock after the story",
	{ state.chip, state.clockedIn, state.day } :: any,
	{ true, false, 1 } :: any
)
equal("xp after the story", state.xp, 100)
equal("back home", state.place, "EF1")
check("trip is over", state.trip == nil)

-- Every story action in every step: only those allowed there may do anything
local allowedIn: { [string]: { [string]: boolean } } = {
	MeetFrontDesk = { ["Talk:FrontDesk"] = true },
	ClockIn = { ClockIn = true },
	GoComSol = { ["Talk:ComSolLead"] = true },
	DeskFit = { StartDeskFit = true },
	BuyLaptop = { StartDeskFit = true, BuyUpgrade = true },
	HearFlurfunk = { StartDeskFit = true },
	LoadVan = { StartDeskFit = true, AcceptTrip = true },
	BuildDesk = { PlacePart = true },
	WireRack = { PatchCable = true },
	ConnectDevices = { ConnectDevice = true },
	TestCall = { AnswerCall = true },
	GoHome = { ReturnHome = true, BuyUpgrade = true }, -- the trip is already paid
	ClockOut = { StartDeskFit = true, ClockOut = true, BuyUpgrade = true },
	Done = { ClockIn = true, StartDeskFit = true, AcceptTrip = true, BuyUpgrade = true },
}
for id, allowed in allowedIn do
	for _, row in STORY do
		for _, action in row.actions do
			local key = if action.type == "Talk" then "Talk:" .. action.npc else action.type
			if allowed[key] then
				check(`{key} works in {id}`, (apply(at[id], action, 9e5)) ~= at[id])
			elseif key == "HearFlurfunk" then
				equal(`{key} in {id}`, (apply(at[id], action)) ~= at[id], at[id].place == "EF1")
			elseif key == "BuyUpgrade" then
				local after, effects = apply(at[id], action)
				check(
					`no money in {id}`,
					after == at[id] and #effects == 1 and find(effects, "NotEnough") ~= nil
				)
			else
				refuse(`{key} in {id}`, at[id], action, 9e5)
			end
		end
	end
end

-- Desk-Fit
local round = apply(at.DeskFit, { type = "StartDeskFit", level = 1 }, 100)
refuse("finish after 3.9 s", round, { type = "FinishDeskFit", level = 1, mistakes = 0 }, 103.9)
refuse("finish another level", round, { type = "FinishDeskFit", level = 2, mistakes = 0 }, 110)
refuse("finish without start", at.DeskFit, { type = "FinishDeskFit", level = 1, mistakes = 0 }, 9e5)
refuse("cancel without start", at.DeskFit, { type = "CancelDeskFit" })
refuse("locked level", at.DeskFit, { type = "StartDeskFit", level = 2 })
local cancelled = apply(round, { type = "CancelDeskFit" })
equal("cancel stops the round", cancelled.deskFitPlaying, 0)
equal("cancel keeps the step", cancelled.step, "DeskFit")
refuse("finish after cancel", cancelled, { type = "FinishDeskFit", level = 1, mistakes = 0 }, 9e5)
local finished = apply(round, { type = "FinishDeskFit", level = 1, mistakes = 3 }, 104)
equal("finish at 4 s pays", finished.money, 15)
equal("one star", finished.deskFitStars, 1)
equal("next level unlocked", finished.deskFitLevel, 2)
refuse("finish twice", finished, { type = "FinishDeskFit", level = 1, mistakes = 0 }, 9e5)

for _, count in { -1, 0.5, 21, 10000, 0 / 0, math.huge, "3", false } :: { any } do
	refuse(`{count} mistakes`, round, { type = "FinishDeskFit", level = 1, mistakes = count }, 110)
end
refuse("no mistakes field", round, { type = "FinishDeskFit", level = 1 }, 110)
for count = 0, 20 do
	local done = apply(round, { type = "FinishDeskFit", level = 1, mistakes = count }, 110)
	equal(`{count} mistakes are fine`, done.deskFitStars, Economy.deskFitStars(count))
end

-- Economy
local pay = { { 10, 20, 35 }, { 12, 25, 43 }, { 15, 30, 52 } }
for laptop, row in pay do
	for level, money in row do
		equal(`pay {level} laptop {laptop - 1}`, Economy.deskFitPay(level, laptop - 1), money)
	end
end
equal("best pay", Economy.deskFitPay(3, 10), 122)
for level, cost in { 10, 12, 15, 19, 24, 30, 38, 47, 59, 74 } do
	equal(`laptop cost {level}`, Economy.laptopCost(level - 1), cost)
end
equal("no level 11", Economy.laptopCost(10), nil)
for mistakes, stars in { [0] = 3, [1] = 2, [2] = 2, [3] = 1, [99] = 1 } do
	equal(`desk stars {mistakes}`, Economy.deskFitStars(mistakes), stars)
end
for mistakes, stars in { [0] = 3, [1] = 3, [2] = 2, [4] = 2, [5] = 1, [99] = 1 } do
	equal(`trip stars {mistakes}`, Economy.tripStars(mistakes), stars)
end
local rich = with(at.Done, { money = 1000, laptop = 0 })
for level = 1, 10 do
	local effects
	rich, effects = apply(rich, { type = "BuyUpgrade", id = "Laptop" })
	equal(
		`bought {level}`,
		find(effects, "UpgradeBought"),
		{ type = "UpgradeBought", id = "Laptop", level = level }
	)
end
equal("ten laptops cost", rich.money, 1000 - 328)
refuse("laptop level 11", rich, { type = "BuyUpgrade", id = "Laptop" })
local _, poor = apply(with(at.Done, { money = 11, laptop = 1 }), { type = "BuyUpgrade", id = "Laptop" })
equal("NotEnough", poor, { { type = "NotEnough", need = 12 } })

-- Trip mistakes
local trip, effects = apply(at.BuildDesk, { type = "PlacePart", part = "Top" })
equal("wrong order effect", effects, { { type = "Mistake", what = "Part" } })
check("wrong part is not placed", (trip.trip :: any).parts.Top == nil and (trip.trip :: any).mistakes == 1)
refuse("unknown part", at.BuildDesk, { type = "PlacePart", part = "Nope" })
trip = apply(at.BuildDesk, { type = "PlacePart", part = "Frame" })
refuse("part twice", trip, { type = "PlacePart", part = "Frame" })
-- Server rack: any order, a wrong port costs one mistake
trip = at.WireRack
for index = #CABLES, 1, -1 do
	equal("still wiring", trip.step, "WireRack")
	trip, effects = apply(trip, { type = "PatchCable", cable = CABLES[index], port = CABLES[index] })
	equal("patched", effects[1], { type = "CablePatched", cable = CABLES[index] })
	equal("effects per cable", #effects, if index == 1 then 2 else 1)
end
equal("all cables leave the step", trip.step, "ConnectDevices")
refuse("patch after the step", trip, { type = "PatchCable", cable = "Desk", port = "Desk" })
trip, effects = apply(at.WireRack, { type = "PatchCable", cable = "Desk", port = "Radio" })
equal("wrong rack port", effects, { { type = "Mistake", what = "Cable" } })
equal("wrong port patches nothing", trip.trip, with(at.WireRack.trip :: any, { mistakes = 1 }))
trip = apply(trip, { type = "PatchCable", cable = "Desk", port = "Desk" })
refuse("cable twice", trip, { type = "PatchCable", cable = "Desk", port = "Desk" })
refuse("cable twice, wrong port", trip, { type = "PatchCable", cable = "Desk", port = "Radio" })
refuse("unknown cable", trip, { type = "PatchCable", cable = "Nope", port = "Nope" })
refuse("cable without port", trip, { type = "PatchCable", cable = "Radio" })
equal("rejoin keeps the cables", Game.restore(trip), trip)
trip, effects = apply(at.ConnectDevices, { type = "ConnectDevice", device = "Radio", port = "Phone" })
equal("wrong port", effects, { { type = "Mistake", what = "Port" } })
trip = apply(trip, { type = "ConnectDevice", device = "Radio", port = "Radio" })
refuse("device twice", trip, { type = "ConnectDevice", device = "Radio", port = "Radio" })
trip = apply(at.TestCall, { type = "AnswerCall" })
refuse("answer twice", trip, { type = "AnswerCall" })
refuse("send before locate", trip, { type = "SendUnit", unit = "Fire" })
for number = 1, 4 do
	trip, effects = apply(trip, { type = "LocateCall", place = "Church" })
	equal(`wrong place {number}`, effects, { { type = "Mistake", what = "Place" } })
end
trip = apply(trip, { type = "LocateCall", place = "OldOak" })
refuse("locate twice", trip, { type = "LocateCall", place = "OldOak" })
trip, effects = apply(trip, { type = "SendUnit", unit = "Police" })
equal("wrong unit", effects, { { type = "Mistake", what = "Unit" } })
local moneyBefore = trip.money
trip, effects = apply(trip, { type = "SendUnit", unit = "Fire" })
equal("5 mistakes give 1 star", find(effects, "Stars"), { type = "Stars", stars = 1, what = "Trip" })
equal("1 star pays 100", trip.money - moneyBefore, 100)
refuse("send twice", trip, { type = "SendUnit", unit = "Fire" })

-- Free play after Done: the whole trip three times
local free = at.Done
for number = 1, 3 do
	local before = free.money
	for index = 7, 12 do
		if index > 7 then
			equal("repeat trip waypoint", Steps.waypointFor(free), STORY[index].waypoint)
		end
		for _, action in STORY[index].actions do
			free, effects = apply(free, action)
			check("no StepChanged in free play", find(effects, "StepChanged") == nil)
			equal("still Done", free.step, "Done")
		end
	end
	equal(`trip {number} pays`, free.money - before, 300)
	equal(`trip {number} is back`, free.place, "EF1")
end
local again = apply(free, { type = "StartDeskFit", level = 2 }, 100)
again = apply(again, { type = "FinishDeskFit", level = 2, mistakes = 0 }, 104)
equal("free Desk-Fit pays with laptop 1", again.money - free.money, 25)
equal("level 3 unlocked", again.deskFitLevel, 3)
local away = apply(apply(free, { type = "StartDeskFit", level = 1 }), { type = "AcceptTrip" })
equal("a trip ends the round", away.deskFitPlaying, 0)

-- Unlocked laptop
local FLURFUNK, ACCEPT, LOCK = { type = "HearFlurfunk" }, { type = "AcceptTrip" }, { type = "LockLaptop" }
equal("first laptop is left open", at.HearFlurfunk.laptopOpen, true)
refuse("lock without laptop", at.BuyLaptop, LOCK)
equal(
	"no laptop, no open laptop",
	(apply(at.BuyLaptop, { type = "StartDeskFit", level = 1 })).laptopOpen,
	false
)
equal("5 are left after the laptop", at.HearFlurfunk.money, 5)
local broke = with(at.HearFlurfunk, { money = 0 })
local heard
heard, effects = apply(at.HearFlurfunk, FLURFUNK)
equal("the first Jause costs something", { heard.money, effects[1].cost }, { 0, 5 })
heard, effects = apply(broke, FLURFUNK)
equal(
	"poor player pays 0 and goes on",
	effects,
	{
		{ type = "Jause", cost = 0 },
		{ type = "Flurfunk", index = 1 },
		{ type = "StepChanged", step = "LoadVan" },
	} :: any
)
equal(
	"poor Jause",
	{ heard.money, heard.jausen, heard.laptopOpen, heard.step },
	{ 0, 1, false, "LoadVan" } :: any
)
heard, effects = apply(heard, FLURFUNK)
equal("only one Jause per open laptop", { heard.jausen, #effects }, { 1, 1 })
for money, cost in { [0] = 0, [7] = 7, [15] = 15, [16] = 15, [300] = 15 } do
	for _, action in { FLURFUNK, ACCEPT } do
		local open = with(at.Done, { money = money, laptopOpen = true, jausen = 4 })
		local after
		after, effects = apply(open, action)
		equal(`Jause with {money}`, find(effects, "Jause"), { type = "Jause", cost = cost })
		equal(
			`paid from {money}`,
			{ after.money, after.jausen, after.laptopOpen },
			{ money - cost, 5, false } :: any
		)
		check("the action still happens", if action == ACCEPT then after.trip ~= nil else #effects == 2)
	end
end
local open = apply(at.Done, { type = "StartDeskFit", level = 1 }, 100)
equal("a round opens the laptop", open.laptopOpen, true)
equal("a refused round does not", (apply(at.Done, { type = "StartDeskFit", level = 3 })).laptopOpen, false)
local locked
locked, effects = apply(open, LOCK)
equal("locked", { locked.laptopOpen, effects } :: any, { false, { { type = "LaptopLocked" } } } :: any)
refuse("lock twice", locked, LOCK)
for _, action in { FLURFUNK, ACCEPT } do
	local after
	after, effects = apply(locked, action)
	check("a locked laptop is free", find(effects, "Jause") == nil and after.money == locked.money)
end
local twice = open
for number = 1, 2 do
	twice = apply(twice, FLURFUNK)
	equal(
		`Jause {number}`,
		{ twice.money, twice.jausen },
		{ at.Done.money - 15 * number, number + at.Done.jausen }
	)
	twice = apply(twice, { type = "StartDeskFit", level = 1 }, 200)
end
refuse("trip refused, no Jause", with(at.LoadVan, { step = "BuyLaptop", laptopOpen = true }), ACCEPT)
refuse("no lock on a trip", with(at.GoHome, { laptopOpen = true }), LOCK)
local upgraded = apply(with(at.Done, { money = 50 }), { type = "BuyUpgrade", id = "Laptop" })
equal("level 2 does not open it", { upgraded.laptop, upgraded.laptopOpen } :: any, { 2, false } :: any)

-- Chip and time clock
local IN, OUT = { type = "ClockIn" }, { type = "ClockOut" }
equal("a new Lehrling has no chip", { at.MeetFrontDesk.chip, at.MeetFrontDesk.clockedIn }, { false, false })
local chipped
chipped, effects = apply(at.MeetFrontDesk, { type = "Talk", npc = "FrontDesk" })
equal(
	"the front desk gives the chip",
	{ chipped.chip, chipped.clockedIn, effects } :: any,
	{ true, false, { { type = "ChipReceived" }, { type = "StepChanged", step = "ClockIn" } } } :: any
)
refuse("no clocking in without a chip", at.MeetFrontDesk, IN)
refuse("no talk before the time clock", at.ClockIn, { type = "Talk", npc = "ComSolLead" })
local clocked = apply(with(at.ClockIn, { minutes = 700 }), IN)
equal(
	"clock in",
	{ clocked.step, clocked.clockedIn, clocked.day, clocked.minutes } :: any,
	{ "GoComSol", true, 1, 480 } :: any
)
refuse("clock in twice", clocked, IN)
refuse("no clocking out in the middle of the story", clocked, OUT)
refuse("no clocking out on a trip", with(at.GoHome, { step = "Done" }), OUT)
refuse("no clocking in on a trip", with(at.GoHome, { step = "Done", clockedIn = false }), IN)
local day
day, effects = apply(at.ClockOut, OUT)
equal(
	"clock out",
	effects,
	{ { type = "DayDone", day = 1, money = 10 }, { type = "StepChanged", step = "Done" } } :: any
)
equal("the bonus is paid", day.money - at.ClockOut.money, 10)
refuse("clock out twice", day, OUT)
for number = 2, 4 do
	local money = day.money
	day, effects = apply(day, IN)
	equal(
		`day {number} begins`,
		{ day.day, day.minutes, day.clockedIn, #effects, effects[1].type } :: any,
		{ number, 480, true, 1, "NewDay" } :: any
	)
	refuse("no bonus for a day without work", day, OUT)
	check("not even with an old save", not Game.canClockOut(Game.restore(day)))
	day = apply(day, FLURFUNK)
	day, effects = apply(day, OUT)
	equal(`day {number} is over`, effects, { { type = "DayDone", day = number, money = 10 } })
	equal(`day {number} pays`, day.money - money, 10)
	equal("free play stays free play", day.step, "Done")
end
local late = apply(apply(at.Done, IN), { type = "StartDeskFit", level = 1 }, 100)
equal("clocking out ends a round", (apply(with(late, { minutes = 500 }), OUT)).deskFitPlaying, 0)

-- Game clock
equal("DeskFit takes 30 minutes", at.BuyLaptop.minutes - at.DeskFit.minutes, 30)
equal("Flurfunk and Jause take 15 each", at.LoadVan.minutes - at.HearFlurfunk.minutes, 30)
equal("Flurfunk alone takes 15", (apply(at.LoadVan, FLURFUNK)).minutes - at.LoadVan.minutes, 15)
equal("the trip counts when it is over", { at.GoHome.minutes, at.ClockOut.minutes }, { 540, 960 })
equal("nobody works past midnight", (apply(with(at.Done, { minutes = 1430 }), FLURFUNK)).minutes, 1439)
equal("cancelled work takes no time", cancelled.minutes, 480)
equal("clock is saved", (Game.restore(late)).clockedIn, true)
for _, junk in { -1, 0, 479, 1440, 0.5, "x", 0 / 0 } :: { any } do
	equal("junk minutes", (Game.restore(with(at.Done, { minutes = junk }))).minutes, 480)
	if junk ~= 479 and junk ~= 1440 then
		equal("junk day", (Game.restore(with(at.Done, { day = junk }))).day, 1)
	end
end
equal(
	"a save cannot lose the chip",
	(Game.restore(with(at.DeskFit, { chip = false, clockedIn = false }))).chip,
	true
)
equal("a save cannot invent a chip", (Game.restore(with(at.MeetFrontDesk, { chip = true }))).chip, false)

-- First DeskFit
equal("first DeskFit pays 15", at.BuyLaptop.money, 15)
local second = apply(
	apply(at.BuyLaptop, { type = "StartDeskFit", level = 1 }, 100),
	{ type = "FinishDeskFit", level = 1, mistakes = 0 },
	110
)
equal("the next one pays 10 again", second.money - at.BuyLaptop.money, 10)

-- Doors
for _, row in
	{
		-- step, minutes, access, room, leaving, answer
		{ "MeetFrontDesk", 480, "Entrance", nil, false, "Open" },
		{ "MeetFrontDesk", 480, "Entrance", nil, true, "NoChip" },
		{ "MeetFrontDesk", 480, "Department", "ComSol", false, "NoChip" },
		{ "MeetFrontDesk", 480, "Inside", nil, false, "Open" },
		{ "MeetFrontDesk", 1020, "Inside", nil, false, "NoChip" },
		{ "ClockIn", 480, "Entrance", nil, true, "Chip" },
		{ "ClockIn", 480, "Department", "ComSol", false, "Unknown" },
		{ "GoComSol", 480, "Department", "ComSol", false, "Chip" },
		{ "Done", 480, "Department", "ComSol", true, "Chip" },
		{ "Done", 480, "Department", "Garage", false, "Chip" },
		{ "Done", 480, "Department", "ITSol", false, "Unknown" },
		{ "Done", 1300, "Department", nil, false, "Unknown" },
		{ "Done", 1019, "Inside", nil, false, "Open" },
		{ "Done", 1020, "Inside", nil, false, "Chip" },
		{ "Done", 1020, "Entrance", nil, false, "Chip" },
		{ "Done", 1300, nil, nil, false, "Open" },
		{ "Done", 1300, 7, {}, false, "Open" },
		{ "WireRack", 480, "Department", "ServerRoom", false, "Chip" },
	} :: { any }
do
	local here = with(at[row[1]], { minutes = row[2] })
	equal(`door {row[1]} {row[2]} {row[3]} {row[4]}`, Game.door(here, row[3], row[4], row[5]), row[6])
end

-- Settings
local function set(key: any, value: any): any
	return apply(at.Done, { type = "SetSetting", key = key, value = value }).settings
end
equal("music clamps up", set("music", 7).music, 1)
equal("sfx clamps down", set("sfx", -7).sfx, 0)
equal("reducedMotion", set("reducedMotion", true).reducedMotion, true)
for _, value in { 0 / 0, math.huge, -math.huge, "1", true, {} } :: { any } do
	refuse("bad volume", at.Done, { type = "SetSetting", key = "music", value = value })
end
refuse("bad reducedMotion", at.Done, { type = "SetSetting", key = "reducedMotion", value = 1 })

-- Junk: every field of every action, in every step
local function healthy(value: State): boolean
	return value.money >= 0
		and value.money % 1 == 0
		and value.xp % 1 == 0
		and value.laptop <= 10
		and value.jausen % 1 == 0
		and (value.laptop >= 1 or not value.laptopOpen)
		and value.deskFitPlaying <= value.deskFitLevel
		and value.settings.music == math.clamp(value.settings.music, 0, 1)
		and Steps.index(value.step) ~= nil
		and value.day >= 1
		and value.minutes >= 480
		and value.minutes < 24 * 60
		and value.chip == (value.step ~= "MeetFrontDesk")
		and (value.chip or not value.clockedIn)
end
for id, start in at do
	for _, payload in
		{ false, 1, "Talk", {}, { type = 1 }, { type = {} }, { type = "Nope" }, { type = "__index" } } :: { any }
	do
		refuse(`junk payload in {id}`, start, payload)
	end
	refuse(`nil payload in {id}`, start, nil)
	refuse(`NaN time in {id}`, start, { type = "HearFlurfunk" }, 0 / 0)
	for kind, fields in FIELDS do
		refuse(`{kind} without fields in {id}`, start, { type = kind })
		for _, first in JUNK do
			for _, second in JUNK do
				local action: any = { type = kind, [fields[1]] = first }
				if fields[2] then
					action[fields[2]] = second
				end
				check(`junk {kind} in {id}`, healthy((apply(start, action))))
			end
		end
	end
end

-- Random play, 40000 actions, never stuck in a broken state
local random = Game.new()
math.randomseed(7)
local pool: { any } = {}
for _, row in STORY do
	table.move(row.actions, 1, #row.actions, #pool + 1, pool)
end
for _, kind in NO_FIELDS do
	table.insert(pool, { type = kind })
end
for number = 1, 40000 do
	random = apply(random, pool[math.random(#pool)], number)
	if not healthy(random) or not same(Game.restore(random).trip, random.trip) then
		check(`random action {number}`, false)
		break
	end
end
equal("random play reaches the end", random.step, "Done")

-- Saved data
equal("nothing saved", Game.restore(nil), Game.new())
for _, junk in { 1, "x", {}, { step = 5, money = 0 / 0, trip = 3, settings = 1, laptop = 99 } } :: { any } do
	equal("junk save", Game.restore(junk), Game.new())
end
for id, start in at do
	equal(`restore {id}`, Game.restore(freeze(start)), start)
end
local rejoined = Game.restore(round)
equal("rejoin resets the round", { rejoined.deskFitPlaying, rejoined.deskFitStartedAt }, { 0, 0 })
equal("rejoin keeps the step", rejoined.step, "DeskFit")
local lost = Game.restore(with(at.TestCall, { trip = false }))
equal("lost trip starts again", { lost.step, lost.place }, { "LoadVan", "EF1" })
equal("open laptop is saved", (Game.restore(open)).laptopOpen, true)
equal("open without a laptop", (Game.restore(with(at.DeskFit, { laptopOpen = true }))).laptopOpen, false)
for _, junk in { -1, 0.5, "2", 0 / 0 } :: { any } do
	equal("junk jausen", (Game.restore(with(at.Done, { jausen = junk }))).jausen, 0)
end

-- Saves of version 2: no chip, no time clock. Version 1: also no laptopOpen, no jausen, no cables
local OLD_MINUTES: { [string]: number } = { BuyLaptop = 510, HearFlurfunk = 510, Done = 945 }
for _, id in { "LoadVan", "BuildDesk", "WireRack", "ConnectDevices", "TestCall", "GoHome" } do
	OLD_MINUTES[id] = 525
end
local function versionTwo(value: State): any
	local old: any = table.clone(value)
	old.version, old.chip, old.clockedIn, old.day, old.minutes = 2, nil, nil, nil, nil
	return freeze(old)
end
local function versionOne(value: State): any
	local old: any = table.clone(value)
	old.version, old.laptopOpen, old.jausen = 1, nil, nil
	old.chip, old.clockedIn, old.day, old.minutes = nil, nil, nil, nil
	if old.trip then
		old.trip = table.clone(old.trip)
		old.trip.cables = nil
	end
	return freeze(old)
end
equal("version", Game.new().version, 6)
for id, start in at do
	if id == "ClockIn" or id == "ClockOut" then
		continue -- these steps are new
	end
	local loaded = Game.restore(versionTwo(start))
	equal(`version 2 save at {id}`, loaded, with(start, { minutes = OLD_MINUTES[id] or 480 }))
	equal(`{id}: the chip follows from the step`, loaded.chip, id ~= "MeetFrontDesk")
	if id ~= "WireRack" then
		equal(
			`old save at {id}`,
			Game.restore(versionOne(start)),
			with(start, { laptopOpen = false, jausen = 0, minutes = OLD_MINUTES[id] or 480 })
		)
	end
end
local midDesk = apply(at.BuildDesk, { type = "PlacePart", part = "Frame" })
local oldDesk = Game.restore(versionOne(midDesk))
equal("old save in the desk", { oldDesk.step, oldDesk.trip } :: any, { "BuildDesk", midDesk.trip } :: any)
local oldRepeat = Game.restore(versionOne(with(at.GoHome, { step = "Done" })))
equal("old repeat trip is at GoHome", Steps.waypointFor(oldRepeat), "VanMusterstadt")
refuse("an old trip is not paid twice", oldRepeat, { type = "SendUnit", unit = "Fire" })
equal("old repeat trip ends", (apply(oldRepeat, { type = "ReturnHome" })).place, "EF1")
for _, junk in { 3, {}, { parts = 1 }, { parts = {}, cables = 5 } } :: { any } do
	local old = Game.restore({ version = 1, step = "TestCall", trip = junk })
	check("junk old trip", old.step == (if type(junk) == "table" then "BuildDesk" else "LoadVan"))
end

Game.VERSION = 7
Game.migrations[6] = function(raw: { [string]: any })
	raw.money = raw.coins
	return raw
end
local migrated = Game.restore({ version = 1, coins = 42 })
equal("migrations run in a row", { migrated.money, migrated.version }, { 42, 7 })
Game.migrations[6] = nil
Game.VERSION = 6

-- The real server scripts with fake Roblox services
local function signal(): any
	local listeners = {}
	return {
		Connect = function(_, fn)
			table.insert(listeners, fn)
		end,
		Fire = function(_, ...)
			for _, fn in listeners do
				task.spawn(fn, ...)
			end
		end,
		Wait = function()
			task.wait()
		end,
	}
end

local function startServer(vendor: any): any
	local sent: { any } = {}
	local players: any = { PlayerAdded = signal(), PlayerRemoving = signal() }
	function players.GetPlayers()
		return {}
	end
	local clock = { value = 0 }
	local spawns: { any } = {}
	for index, id in { "EF1", "Musterstadt" } do
		table.insert(spawns, {
			CFrame = index * 1000,
			IsA = function()
				return true
			end,
			GetAttribute = function()
				return id
			end,
		})
	end
	local modules: any = { Game = Game, Types = Types }
	local tree: any = {}
	function tree.WaitForChild(_, name)
		return modules[name] or tree
	end
	function tree.FindFirstChild()
		return vendor
	end
	local services: any = {
		Players = players,
		ReplicatedStorage = tree,
		ServerScriptService = tree,
		RunService = {
			Heartbeat = signal(),
			IsStudio = function()
				return true
			end,
		},
		CollectionService = {
			GetTagged = function()
				return spawns
			end,
		},
	}
	local env: any = {
		game = {
			GetService = function(_, name)
				return services[name]
			end,
		},
		task = task,
		warn = function() end,
		os = {
			clock = function()
				return clock.value
			end,
		},
		DateTime = {
			now = function()
				return { UnixTimestampMillis = clock.value * 1000 }
			end,
		},
		Vector3 = {
			new = function(_, y)
				return y
			end,
			zero = 0,
		},
		Instance = {
			new = function()
				return {
					OnServerEvent = signal(),
					FireClient = function(_, player, newState, newEffects)
						table.insert(sent, { player = player, state = newState, effects = newEffects })
					end,
				}
			end,
		},
	}
	local folder: any = {}
	folder.Parent = folder
	env.script = folder
	env.require = function(module)
		if type(module) == "function" then
			return module()
		end
		return module
	end
	for _, name in { "Remotes", "PlayerData", "Actions" } do
		folder[name] =
			luau.load(fs.readFile(`src/server/{name}.luau`), { debugName = name, environment = env })()
	end
	luau.load(fs.readFile("src/server/init.server.luau"), { debugName = "init", environment = env })()

	local server: any = { sent = sent, clock = clock, data = folder.PlayerData, clean = folder.Actions.clean }
	function server.join(userId: number): any
		local player: any = { UserId = userId, Parent = players, CharacterAdded = signal(), kicked = false }
		function player.Kick()
			player.kicked = true
		end
		local character: any = { PrimaryPart = {}, at = 0 }
		function character.WaitForChild()
			return character.PrimaryPart
		end
		function character.FindFirstChildOfClass()
			return nil
		end
		function character.PivotTo(_, position)
			character.at = position
		end
		player.Character = character
		players.PlayerAdded:Fire(player)
		task.wait(0.1)
		return player
	end
	function server.leave(player: any)
		player.Parent = nil
		players.PlayerRemoving:Fire(player)
	end
	function server.send(player: any, action: any, seconds: number?)
		clock.value += seconds or 5
		folder.Remotes.Action.OnServerEvent:Fire(player, action)
	end
	return server
end

local function playServer(name: string, server: any)
	local player = server.join(1)
	equal(name .. " sends the state on join", server.sent[1] and server.sent[1].state.step, "MeetFrontDesk")
	for index = 1, 7 do
		for _, action in STORY[index].actions do
			server.send(player, action)
		end
	end
	equal(name .. " trip started", server.data.get(player).step, "BuildDesk")
	equal(name .. " teleports to Musterstadt", player.Character.at, 2003)
	server.leave(player)
	player = server.join(1)
	equal(name .. " trip survives a rejoin", server.data.get(player).step, "BuildDesk")
	equal(name .. " rejoin puts the player there", player.Character.at, 2003)
	for index = 8, 13 do
		for _, action in STORY[index].actions do
			server.send(player, action)
		end
	end
	equal(name .. " finished", server.data.get(player).step, "Done")
	equal(name .. " teleports home", player.Character.at, 1003)
	server.send(player, { type = "StartDeskFit", level = 1 })
	equal(name .. " round runs", server.data.get(player).deskFitPlaying, 1)
	server.leave(player)
	player = server.join(1)
	equal(name .. " rejoin resets the round", server.data.get(player).deskFitPlaying, 0)
	equal(name .. " money is kept", server.data.get(player).money, at.Done.money)
	return player
end

local memoryServer = startServer(function()
	error("no vendor")
end)
local player = playServer("memory", memoryServer)

local before = #memoryServer.sent
for _, raw in
	{
		0 / 0,
		"x",
		true,
		{},
		{ type = "Nope" },
		{ type = "Talk", npc = 1 },
		{ type = "Talk", npc = string.rep("x", 65) },
	} :: { any }
do
	memoryServer.send(player, raw)
end
memoryServer.send(player, { type = "PatchCable", cable = "Desk" })
memoryServer.send(player, { type = "PatchCable", cable = "Desk", port = 1 })
memoryServer.send(player, { type = "FinishDeskFit", level = 0 / 0, mistakes = 0 })
memoryServer.send(player, { type = "FinishDeskFit", level = 1, mistakes = math.huge })
equal("bad payloads are dropped", #memoryServer.sent, before)
equal(
	"extra fields are dropped",
	memoryServer.clean({ type = "Talk", npc = "FrontDesk", money = 5 }),
	{ type = "Talk", npc = "FrontDesk" }
)
memoryServer.clock.value += 60
before = #memoryServer.sent
for _ = 1, 100 do
	memoryServer.send(player, { type = "CancelDeskFit" }, 0)
end
equal("burst limit", #memoryServer.sent - before, 30)
before = #memoryServer.sent
for _ = 1, 100 do
	memoryServer.send(player, { type = "CancelDeskFit" }, 1 / 64)
end
equal("15 per second", #memoryServer.sent - before, 23) -- 100/64 s

-- ProfileStore with the same calls as the real one
local saves: { [string]: any } = {}
local opened: { any } = {}
local hang = false
local storeServer = startServer(function()
	return {
		New = function()
			return {
				StartSessionAsync = function(_, key, params)
					task.wait()
					while hang and not params.Cancel() do
						task.wait()
					end
					if hang then
						return nil
					end
					local profile: any = { Data = saves[key] or {}, OnSessionEnd = signal(), ended = false }
					saves[key] = profile.Data
					function profile.AddUserId() end
					function profile.EndSession()
						profile.ended = true
						profile.OnSessionEnd:Fire()
					end
					table.insert(opened, profile)
					return profile
				end,
			}
		end,
	}
end)
player = playServer("store", storeServer)
equal(
	"sessions of leavers are closed",
	{ opened[1].ended, opened[2].ended, opened[3].ended },
	{ true, true, false }
)
opened[3]:EndSession()
check("a stolen session kicks", player.kicked)

hang = true
local waiting = storeServer.join(2)
check("still loading", storeServer.data.get(waiting) == nil)
storeServer.clock.value += 9
task.wait(0.2)
check("gives up after 8 s in Studio", storeServer.data.get(waiting) ~= nil)

-- The real ProfileStore file on a fake DataStore that keeps JSON text, like Roblox does
local disk: { [string]: string } = {}
local realStore: any = nil
local realServer = startServer(function()
	realStore = luau.load(fs.readFile("src/vendor/ProfileStore.luau"), {
		debugName = "ProfileStore",
		environment = {
			script = { Name = "ProfileStore" },
			print = function() end,
			task = task,
			typeof = type,
			Instance = {
				new = function()
					return { SetExperimentalFeatures = function() end }
				end,
			},
			game = {
				PlaceId = 1,
				JobId = "job",
				BindToClose = function() end,
				GetService = function(_, name): any
					if name == "RunService" then
						return {
							Heartbeat = signal(),
							IsStudio = function()
								return true
							end,
						}
					elseif name == "HttpService" then
						return {
							GenerateGUID = function()
								return tostring(math.random(1e9))
							end,
						}
					elseif name == "MessagingService" then
						return {
							SubscribeAsync = function()
								return { Disconnect = function() end }
							end,
						}
					end
					return {
						GetDataStore = function()
							return {
								SetAsync = function() end,
								UpdateAsync = function(_, key, transform)
									task.wait()
									local info: any = {
										GetUserIds = function()
											return {}
										end,
										GetMetadata = function()
											return {}
										end,
									}
									local text = disk[key]
									local new =
										transform(if text then serde.decode("json", text) else nil, info)
									if new == nil then
										return nil
									end
									disk[key] = serde.encode("json", new)
									return serde.decode("json", disk[key]), info
								end,
							}
						end,
					}
				end,
			},
		} :: any,
	})()
	return realStore
end)
player = playServer("real ProfileStore", realServer)
equal("saves are really used", realStore and realStore.DataStoreState, "Access")
realServer.leave(player)
task.wait(0.1)
local saved = serde.decode("json", disk["1"] or "{}")
equal("session is closed on leave", saved.MetaData and saved.MetaData.ActiveSession, nil)
saved.Data.state = versionOne(at.TestCall)
disk["1"] = serde.encode("json", saved)
player = realServer.join(1)
local loaded = realServer.data.get(player)
equal(
	"old save through ProfileStore",
	loaded,
	with(at.TestCall, { laptopOpen = false, jausen = 0, minutes = 525 })
)
equal("old save spawns on the trip", player.Character.at, 2003)
realServer.leave(player)
task.wait(0.1)
equal("the new version is saved", serde.decode("json", disk["1"]).Data.state.version, 6)

print(`{checks - failures} of {checks} checks passed`)
process.exit(if failures == 0 then 0 else 1)
