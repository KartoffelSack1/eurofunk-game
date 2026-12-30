--[[
Lift, phone shop, career page and HUD with a player after the story day, in the fake Roblox with the real server.
    lune run tests/sim/lift.luau           SIZE=1920x1080 changes the screen, CALM=1 = reduced motion
Exit code 1 when something was found. The prompt of the lift is used when the map has one, else the Bus event.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox") :: any

local Sim = require("./runtime")
local Player = require("./player")
local Game = require("../../src/shared/Game") :: any
local Places = require("../../src/shared/Places") :: any
local read = Sim.read

local size = string.split(process.env.SIZE or "1280x720", "x")
local save = Game.new()
save.step, save.chip, save.clockedIn, save.place = "Done", true, true, "EF1"
save.money, save.xp, save.laptop, save.minutes = 3000, 400, 1, 540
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
	PlayerData.set(player, new)
	Sim.run(1.3)
end
local function shown(name: string): boolean
	return read(me:gui(name), "Enabled")
end
local function free(where: string)
	Sim.run(0.5)
	check(not uikit.isBusy() and not shown("Lift"), "everything is given back " .. where)
	check(shown("Hud"), "HUD is back " .. where)
	local before = me:at()
	local root = me:root()
	me:walkTo(before + root.CFrame.LookVector * 5, 1.5, 4)
	check((me:at() - before).Magnitude > 1.5, "the player can walk " .. where)
end

-- Lift
-- the camera of the fake Roblox goes back behind the player each frame, so remember what the lift asked for
local looked: any = nil
Sim.as(client, function()
	client.camera:GetPropertyChangedSignal("CFrame"):Connect(function()
		looked = read(client.camera, "CFrame").LookVector
	end)
end)
if me:tagged("Interact", "Action", "Lift") and me:interact("Lift") then
	print("lift opened with its prompt")
else
	table.clear(Player.bugs)
	fire("OpenLift")
end
Sim.run(0.6)
check(shown("Lift"), "the lift opens")
for _, place in Places.list do
	check(#me:all("Lift", function(o)
		return o._class.name == "TextLabel" and read(o, "Text") == place.name
	end) == 1, "directory: " .. place.name)
end
me:key("P")
check(not shown("Phone"), "no phone over the lift")
me:key("One")
Sim.run(0.4)
check(state().place == "EF1" and shown("Lift"), "the floor where I am does nothing")
me:key("Q")
free("after Q")

fire("OpenLift")
Sim.run(0.6)
local from = Sim.now
me:click(me:button("Lift", "Floor4"), "floor 4") -- the top floor of EF2 is the fourth in Places.list
me:untilTrue("the ride ends", 6, function()
	return not shown("Lift")
end)
print(string.format("ride: %.2f s", Sim.now - from))
check(Sim.now - from < 2.4, "the ride is short")
check(state().place == "EF2Top", "the state is on the top floor")
check(math.abs(me:at().X - 16000) < 300, "the player stands there")
if me:tagged("Spawn", "Id", "EF2Top") then
	local ahead = me:tagged("Spawn", "Id", "EF2Top").CFrame.LookVector
	check(looked ~= nil and looked:Dot(ahead) > 0.8, "the camera looks into the floor")
	free("on the top floor")
end

-- a new conversation with the lead
fire("Dialog", "MSolLead")
for _ = 1, 14 do
	me:key("E")
end
Sim.run(0.5)
check(state().met.MSol == true, "the lead is met after the talk")

-- Phone: shop
me:key("P")
Sim.run(0.6)
me:click(me:button("Phone", "Upgrades"), "Upgrades")
Sim.run(0.4)
local function buy(name: string, id: string, price: number)
	local money, level = state().money, state().upgrades[id] or 0
	me:click(me:button("Phone", name), name)
	Sim.run(0.5)
	check((state().upgrades[id] or 0) == level + 1, `{id}: level {state().upgrades[id]}`)
	check(math.abs(state().money - (money - price)) <= 3, `{id} costs {price}: {money} -> {state().money}`)
end
buy("BuyCertificates", "Certificates", 60)
buy("BuyScripts", "Scripts", 400)
local button = me:button("Phone", "BuyCertificates")
me:reveal(button)
local level = state().upgrades.Certificates
local press = me:down(me:centre(button))
Sim.run(1.6)
me:up(press, me:centre(button))
Sim.run(0.5)
local held = state().upgrades.Certificates - level
print("holding for 1.6 s buys", held)
check(held >= 3 and held <= 9, "holding buys again and again")
local after = state().upgrades.Certificates
Sim.run(1)
check(state().upgrades.Certificates == after, "and stops with the mouse button")
give({ money = 5 })
me:click(me:button("Phone", "BuyCoffee"), "BuyCoffee")
Sim.run(0.5)
check((state().upgrades.Coffee or 0) == 0, "nothing without money")
me:click(me:button("Phone", "Tasks"), "Tasks")
Sim.run(0.4)
check(me:gui("Phone"):FindFirstChild("WallBuilder", true) ~= nil, "career shows the tasks")
me:key("P")
Sim.run(0.5)
local money = state().money
Sim.run(3)
check(state().money >= money + 2, "income comes in")
check(me:gui("Hud"):FindFirstChild("Income", true).Text == "+1 €/s", "HUD shows the income")

-- the server says no: the doors open here again
give({
	trip = {
		parts = {},
		cables = {},
		devices = {},
		answered = false,
		located = false,
		dispatched = false,
		mistakes = 0,
		startedAt = 0,
		stars = 0,
	},
})
fire("OpenLift")
Sim.run(0.5)
me:key("One")
Sim.run(4)
check(shown("Lift") and state().place == "EF2Top", "a refused ride opens the doors here")
me:key("Q")
give({ trip = nil :: any })
local new = table.clone(PlayerData.get(client.serverPlayer))
new.trip = nil
PlayerData.set(client.serverPlayer, new)
Sim.run(1.3)

-- death behind closed doors
fire("OpenLift")
Sim.run(0.5)
me:key("One")
Sim.run(0.5)
Sim.as(Sim.server, function()
	read(client.serverPlayer, "Character"):FindFirstChild("Humanoid").Health = 0
end)
Sim.run(8)
free("after death in the lift")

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
print(if found == 0 then "lift: all good" else `lift: {found} checks failed`)
process.exit(if found + #Sim.errors + #Player.bugs > 0 then 1 else 0)
