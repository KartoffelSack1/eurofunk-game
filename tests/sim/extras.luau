--[[
Snacks, lost things and the surprise of the day in the fake Roblox with the real server.
    lune run tests/sim/extras.luau         SIZE=1920x1080 changes the screen, CALM=1 = reduced motion
Uses the spots and counters of the map. What the map does not have yet is built here as a plain part.
SHOTS=/tmp/dir saves the 3D scene of some moments for build/taskpics.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox") :: any

local Sim = require("./runtime")
local Player = require("./player")
local DayEvents = require("../../src/shared/DayEvents") :: any
local Game = require("../../src/shared/Game") :: any
local LostThings = require("../../src/shared/LostThings") :: any
local read = Sim.read

local size = string.split(process.env.SIZE or "1280x720", "x")
local save = Game.new()
save.step, save.chip, save.clockedIn, save.place = "Done", true, false, "EF1"
save.money, save.xp, save.laptop, save.minutes, save.day = 3000, 400, 2, 480, 1
save.settings.reducedMotion = process.env.CALM ~= nil

local bus: any, store: any, uikit: any
Sim.onRequire.Bus = function(module)
	bus = module
end
Sim.onRequire.Store = function(module)
	store = module
end
Sim.onRequire.UIKit = function(module)
	uikit = module
end
Sim.startServer()
local PlayerData = Sim.require(Sim.server.game:GetService("ServerScriptService").Server.PlayerData)
PlayerData.load = function(player)
	PlayerData.set(player, save)
	return save
end
local client =
	Sim.join(4242, { viewport = roblox.Vector2.new(tonumber(size[1]), tonumber(size[2])), touch = false })
local me = Player.new(client)
me:untilTrue("client is ready", 30, function()
	local script = client.scripts and client.scripts:FindFirstChild("Client")
	return script and script:GetAttribute("Ready")
end)
Sim.run(2)

local found = 0
local function check(ok: any, text: string)
	print((if ok then "ok    " else "FAIL  ") .. text)
	found += if ok then 0 else 1
end
local function state(): any
	return store.get()
end
local function fire(name: string, ...)
	local args = table.pack(...)
	Sim.as(client, function()
		bus.fire(name, table.unpack(args))
	end)
	Sim.flush()
end
local function give(changes: { [string]: any })
	local player = client.serverPlayer
	local new = table.clone(PlayerData.get(player))
	for name, value in changes do
		new[name] = value
	end
	if changes.snack == false then
		new.snack = nil
	end
	PlayerData.set(player, new)
	Sim.as(Sim.server, function()
		Sim.server.game:GetService("ReplicatedStorage").Remotes.State:FireClient(player, new, {})
	end)
	Sim.run(1.3)
end
local function shown(name: string): boolean
	local gui = me:gui(name)
	return gui ~= nil and read(gui, "Enabled")
end
local function says(gui: string, words: string): boolean
	return #me:all(gui, function(o)
		return o._class.name == "TextLabel" and string.find(read(o, "Text"), words, 1, true) ~= nil
	end) > 0
end
local function free(where: string)
	Sim.run(0.5)
	check(not uikit.isBusy() and shown("Hud"), "everything is given back " .. where)
end
local function picture(name: string)
	if process.env.SHOTS then
		(require("../../build/taskpics/export") :: any).save(client, process.env.SHOTS .. "/" .. name)
	end
end

-- Morning --------------------------------------------------------------------------------------------------------
check(DayEvents.today(state()) == nil, "no surprise before day 2")
me:interact("TimeClock")
Sim.run(1)
check(state().day == 2 and state().clockedIn, "a new day")
local event = DayEvents.today(state())
check(shown("Morning") and says("Morning", event.title), "the morning card shows " .. event.title)
check(says("Morning", DayEvents.effect(event)), "with its effect")
check(not uikit.isBusy(), "nobody has to wait for it")
picture("morning")
Sim.run(8)
check(not shown("Morning"), "it closes by itself")
give({ clockedIn = false })
me:interact("TimeClock")
Sim.run(1)
check(shown("Morning"), "the next morning")
me:key("Escape")
Sim.run(0.2)
check(not shown("Morning"), "Esc closes it early")
check(state().day == 3 and DayEvents.today(state()).id ~= event.id, "another surprise")

-- Snacks ---------------------------------------------------------------------------------------------------------
give({ day = 4, money = 3000 })
local counter = false
for _, anchor in client.tags.Interact or {} do
	counter = counter or anchor:GetAttribute("Action") == "Snack"
end
print(if counter then "the map has a counter" else "the map has no counter yet")
fire("OpenSnack")
Sim.run(0.6)
check(shown("SnackBar"), "the counter opens")
me:key("Escape")
free("after Esc")
fire("OpenSnack")
Sim.run(0.6)
me:key("Six")
Sim.run(0.5)
check(state().snack == nil, "no cake on day 4")
local price = Game.snackPrice(state(), "Semmel")
local before = state().money
me:click(me:button("SnackBar", "EatSemmel"), "Semmel")
Sim.run(0.6)
check(state().snack ~= nil and state().snack.id == "Semmel", "eaten")
check(state().money == before - price, "it costs its price")
me:key("Two")
Sim.run(3.5)
check(not shown("SnackBar"), "the screen closes after the last bite")
check(state().snack.id == "Semmel" and state().snack.left == 3, "only one snack")
free("after eating")
local chip = me:gui("Hud"):FindFirstChild("SnackChip")
check(chip and read(chip, "Visible"), "the HUD shows it")
fire("OpenSnack")
Sim.run(0.5)
me:key("Two")
Sim.run(0.5)
check(state().snack.id == "Semmel" and says("SnackBar", "Still full"), "still full")
me:key("Q")
free("after Q")
give({ snack = { id = "Coffee", left = 2 } })
local speed = client.serverPlayer.Character:FindFirstChildOfClass("Humanoid").WalkSpeed
check(math.abs(speed - Game.walkSpeed(state())) < 0.01 and speed > 19, "coffee makes fast: " .. speed)
client.keys.LeftShift = true
Sim.run(0.2)
local function pace(): number
	return client.player.Character:FindFirstChildOfClass("Humanoid").WalkSpeed
end
check(math.abs(pace() - Game.walkSpeed(state()) * 1.6) < 0.01, "Shift runs: " .. pace())
client.keys.LeftShift = nil
Sim.run(0.2)
check(math.abs(pace() - Game.walkSpeed(state())) < 0.01, "and walks again")
give({ snack = false })
check(not read(chip, "Visible"), "the chip goes away")

-- Lost things ----------------------------------------------------------------------------------------------------
for _, floor in LostThings.floors do
	local real = 0
	for number = 1, 4 do
		for _, spot in client.tags.LostSpot or {} do
			real += if spot:GetAttribute("Id") == floor.place .. number then 1 else 0
		end
	end
	print(`{floor.place}: {real} of 4 spots in the map`)
end
local function spotOf(id: string): any
	for _, spot in client.tags.LostSpot or {} do
		if spot:GetAttribute("Id") == id then
			return spot
		end
	end
	Sim.as(client, function()
		local workspace = client.game:GetService("Workspace")
		local at = me:tagged("Spawn", "Id", "EF1").Position + roblox.Vector3.new(0, 2.5, 0)
		for number = 1, 4 do
			local part = Sim.newInstance("Part", client)
			part.Name = "LostSpot"
			part.Anchored, part.CanCollide = true, false
			part.Size = roblox.Vector3.new(1.8, 1.8, 1.8)
			part.CFrame = roblox.CFrame.new(at + roblox.Vector3.new(number * 7 - 17, 0, -6))
			part:SetAttribute("Id", string.sub(id, 1, -2) .. number)
			part.Parent = workspace
			client.game:GetService("CollectionService"):AddTag(part, "LostSpot")
		end
	end)
	Sim.run(0.3)
	return true
end
local function thingOf(id: string): any
	local folder = client.game:GetService("Workspace"):FindFirstChild("LostThings")
	return folder and folder:FindFirstChild("Lost" .. id)
end
local function pick(id: string)
	local spot = spotOf(id)
	local thing = thingOf(id)
	check(thing ~= nil, id .. " lies on the floor")
	if thing == nil then
		return
	end
	local heart = thing:FindFirstChild("Heart")
	if spot then
		me:walkTo(heart.Position, 4)
	end
	picture("lost-" .. id)
	local money, pay = state().money, Game.lostPay(state())
	if not me:trigger(heart, "pick up " .. id) then
		return
	end
	Sim.run(0.6)
	check(state().lost[id] == true and state().money >= money + pay, id .. " is found and paid")
	check(
		shown("LostCard") and says("LostCard", LostThings.get(id).name),
		"the card shows " .. LostThings.get(id).name
	)
	check(thingOf(id) == nil, id .. " is gone from the floor")
end
pick("EF11")
me:key("E")
free("after the card")
for number = 2, 4 do
	pick("EF1" .. number)
	if number == 4 then
		check(says("LostCard", "Floor complete"), "the floor is complete")
	end
	me:key(if number == 2 then "Escape" else "E")
	free("after card " .. number)
end
check(LostThings.factor(state()) == 1.02, "2% more for ever")

-- another floor, and the last find
local lost = {}
for _, thing in LostThings.list do
	lost[thing.id] = if thing.id ~= "EF14" then true else nil
end
give({ lost = lost })
pick("EF14")
check(says("LostCard", "32 / 32") and says("LostCard", "glove"), "the glove")
Sim.run(1.2)
check(
	string.find(client.serverPlayer.Character:FindFirstChildOfClass("Humanoid").DisplayName, "glove") ~= nil,
	"the title is on the name tag"
)
me:key("E")
free("after the last card")

-- Phone ----------------------------------------------------------------------------------------------------------
me:key("P")
Sim.run(0.6)
me:click(me:button("Phone", "Lost"), "Lost")
Sim.run(0.4)
check(says("Phone", "32 / 32"), "the shelf is full")
me:click(me:button("Phone", "ThingEF11"), "a find")
Sim.run(0.2)
check(says("Phone", LostThings.get("EF11").joke), "a find tells its joke again")
me:click(me:button("Phone", "Tasks"), "Tasks")
Sim.run(0.4)
check(says("Phone", DayEvents.today(state()).title), "the surprise is on the Today card")
me:click(me:button("Phone", "Upgrades"), "Upgrades")
Sim.run(0.4)
check(says("Phone", "x1.26"), "the finds are one of the factors")
me:key("Escape")
me:key("Escape")
Sim.run(0.4)
me:key("P")
Sim.run(0.5)
if uikit.isBusy() then
	me:key("P")
end
free("after the phone")

-- People and signs -----------------------------------------------------------------------------------------------
give({ lost = {} })
for _, id in { "Cook8", "Storekeeper" } do
	fire("Dialog", id)
	Sim.run(3)
	check(shown("Dialog") and #read(
		me:all("Dialog", function(o)
			return o.Name == "Role"
		end)[1],
		"Text"
	) > 0, id .. " talks and has a role")
	for _ = 1, 3 do
		me:key("E")
		Sim.run(0.1)
		if id == "Storekeeper" and says("Dialog", "jingle") then
			print("   " .. read(
				me:all("Dialog", function(o)
					return o.Name == "Line"
				end)[1],
				"Text"
			))
			id = "done"
		end
	end
	check(id ~= "Storekeeper", id .. " gives a hint")
	me:key("Escape")
	free("after the talk")
end
-- The real counters and people of the map, once they are there
local everything: { [string]: boolean } = {}
for _, dept in (require("../../src/shared/Departments") :: any).list do
	everything[dept.id] = true
end
give({ passed = everything, met = everything, day = 4, money = 5000, lost = {} })
for _, stop in { { "EF8Top", "Cook8" }, { "EF2First", "Storekeeper" } } do
	Sim.as(client, function()
		store.send({ type = "TravelTo", place = stop[1] })
	end)
	Sim.run(1.5)
	check(state().place == stop[1], "on the floor " .. stop[1])
	check(me:interact("Talk:" .. stop[2]) and shown("Dialog"), stop[2] .. " has a prompt")
	me:key("Escape")
	free("after " .. stop[2])
	local near: any, far = nil, 400
	for _, anchor in client.tags.Interact do
		local distance = (anchor.Position - me:at()).Magnitude
		if anchor:GetAttribute("Action") == "Snack" and distance < far then
			near, far = anchor, distance
		end
	end
	if near then
		me:walkTo(near.Position, 3)
		check(
			me:trigger(near, "counter in " .. stop[1]) and shown("SnackBar"),
			"the counter opens with its prompt"
		)
		me:key("Escape")
		free("after the counter")
	else
		print("   no counter in " .. stop[1])
	end
end
for day = 2, #DayEvents.list + 1 do
	give({ day = day })
	local signs = #client.game:GetService("Workspace").DaySigns:GetChildren()
	print(`   day {day}, {DayEvents.ofDay(day).id}: {signs} signs on this floor`)
	if DayEvents.ofDay(day).id == "Labels" then
		check(signs >= 3, "everything has a label")
		picture("labels")
	end
end

local function list(title: string, items: { any })
	print(`{title}: {#items}`)
	for _, item in items do
		print("  ", item.file, item.line, item.message)
	end
end
list("script errors", Sim.errors)
list("warnings", Sim.warnings)
print(`play findings: {#Player.bugs}`)
for _, text in Player.bugs do
	print("   " .. text)
end
print(if found == 0 then "extras: all good" else `extras: {found} checks failed`)
process.exit(if found + #Sim.errors + #Player.bugs > 0 then 1 else 0)
