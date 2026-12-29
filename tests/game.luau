--!strict
-- lune run tests/game.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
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

-- Every row of the step table: the actions that leave the step, and its waypoint.
local STORY: { { id: string, waypoint: string?, actions: { any } } } = {
	{ id = "MeetFrontDesk", waypoint = "FrontDesk", actions = { { type = "Talk", npc = "FrontDesk" } } },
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
	{ id = "Done", actions = {} },
}
for _, part in PARTS do
	table.insert(STORY[7].actions, { type = "PlacePart", part = part })
end

local JUNK: { any } =
	{ 0 / 0, math.huge, -math.huge, -1, 0, 0.5, 4, 1e308, "", "Nope", "__index", true, false, {} }
local FIELDS = {
	Talk = { "npc" },
	StartDeskFit = { "level" },
	FinishDeskFit = { "level", "mistakes" },
	BuyUpgrade = { "id" },
	PlacePart = { "part" },
	ConnectDevice = { "device", "port" },
	LocateCall = { "place" },
	SendUnit = { "unit" },
	SetSetting = { "key", "value" },
}
local NO_FIELDS = { "CancelDeskFit", "HearFlurfunk", "AcceptTrip", "AnswerCall", "ReturnHome" }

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
equal("money after the story", state.money, 300)
equal("xp after the story", state.xp, 100)
equal("back home", state.place, "EF1")
check("trip is over", state.trip == nil)

-- Every story action in every step: only those allowed there may do anything
local allowedIn: { [string]: { [string]: boolean } } = {
	MeetFrontDesk = { ["Talk:FrontDesk"] = true },
	GoComSol = { ["Talk:ComSolLead"] = true },
	DeskFit = { StartDeskFit = true },
	BuyLaptop = { StartDeskFit = true, BuyUpgrade = true },
	HearFlurfunk = { StartDeskFit = true },
	LoadVan = { StartDeskFit = true, AcceptTrip = true },
	BuildDesk = { PlacePart = true },
	ConnectDevices = { ConnectDevice = true },
	TestCall = { AnswerCall = true },
	GoHome = { ReturnHome = true, BuyUpgrade = true }, -- the trip is already paid
	Done = { StartDeskFit = true, AcceptTrip = true, BuyUpgrade = true },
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
equal("finish at 4 s pays", finished.money, 10)
equal("one star", finished.deskFitStars, 1)
equal("next level unlocked", finished.deskFitLevel, 2)
refuse("finish twice", finished, { type = "FinishDeskFit", level = 1, mistakes = 0 }, 9e5)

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
	for index = 6, 10 do
		if index > 6 then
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
		and value.deskFitPlaying <= value.deskFitLevel
		and value.settings.music == math.clamp(value.settings.music, 0, 1)
		and Steps.index(value.step) ~= nil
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
Game.VERSION = 2
Game.migrations[1] = function(raw)
	raw.money = raw.coins
	return raw
end
local migrated = Game.restore({ version = 1, coins = 42 })
equal("migration", { migrated.money, migrated.version }, { 42, 2 })
Game.migrations[1] = nil
Game.VERSION = 1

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
	for index = 1, 6 do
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
	for index = 7, 10 do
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
	equal(name .. " money is kept", server.data.get(player).money, 300)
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

print(`{checks - failures} of {checks} checks passed`)
process.exit(if failures == 0 then 0 else 1)
