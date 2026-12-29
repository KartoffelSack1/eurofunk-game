--[[
Runs the real client in tests/sim, opens screens and writes each one as HTML. Started by shoot.sh.
    lune run build/ui/export.luau OUT_DIR FONT_DIR WIDTHxHEIGHT [screen ...]

More screens: every file build/ui/extra/*.luau runs after the ones below, in the order of its name. It looks like this:
    return function(api)
        api.group({ "wall-1", "wall-2" }, function()    -- runs only when all screens or one of these is wanted
            api.push({ step = "Done", place = "EF2Top" }, { effect, ... })  -- a state the server never sent
            api.fire("OpenTask", "WallBuilder")         -- Bus event
            api.run(1.5)                                -- seconds of game time
            api.save("wall-1", "ef1-comsol")            -- picture name; optional backdrop out/<name>.png
        end)
    end
api: me (tests/sim/player: click, drag, key, button ...), client, Sim, V2, read(instance, property), bus, store, state (the made-up
state, change it with push only), push(changes, effects?), fire(event, ...), run(seconds), key(name), save(name, backdrop?),
group(names, fn), wanted (set of names asked for), career(changes?) = push of a player after the story day, in M-Sol.
In push the value "nil" clears a field. The server does not answer: `store.send` can be replaced by the file, put it back after.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox") :: any
local Sim = require("../../tests/sim/runtime")
local Player = require("../../tests/sim/player")
local Html = require("./html")
local V2, read = roblox.Vector2, Sim.read

local dir, fonts, size = process.args[1], process.args[2], string.split(process.args[3], "x")
local wanted: { [string]: boolean } = {}
for i = 4, #process.args do wanted[process.args[i]] = true end
if process.env.TEXT then Html.lineRatio = tonumber(process.env.TEXT) or Html.lineRatio end

local bus: any, store: any
Sim.onRequire.Bus = function(module) bus = module end
-- the real server must not answer the made-up states
Sim.onRequire.Store = function(module)
	store = module
	module.send = function() end
end
Sim.startServer()
local client = Sim.join(4242, { viewport = V2.new(tonumber(size[1]), tonumber(size[2])), touch = false })
local me = Player.new(client)
me:untilTrue("client is ready", 30, function()
	local script = client.scripts and client.scripts:FindFirstChild("Client")
	return script and script:GetAttribute("Ready")
end)
Sim.run(1)

-- Shows the client a state that the server never sent.
local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, item in value do result[key] = copy(item) end
	return result
end
local state = copy(store.get())
local function push(changes: { [string]: any }, effects: { any }?)
	for key, value in changes do state[key] = if value == "nil" then nil else value end
	local remote = client.game:GetService("ReplicatedStorage").Remotes.State
	Sim.as(client, function() Sim.fire(remote, "OnClientEvent", copy(state), effects or {}) end)
	Sim.flush()
	Sim.run(0.05)
end
local function fire(name: string, ...)
	local args = table.pack(...)
	Sim.as(client, function() bus.fire(name, table.unpack(args)) end)
	Sim.flush()
end
local function trip(done: { [string]: any }?): any
	local base = { parts = {}, cables = {}, devices = {}, answered = false, located = false, dispatched = false, mistakes = 0, startedAt = 0, stars = 0 }
	for key, value in done or {} do base[key] = value end
	return base
end
local PARTS = { Frame = true, RackBody = true, Backbone = true, Top = true, Touchscreen = true, Monitors = true, LightBar = true }
local CABLES = { Uplink = true, Desk = true, Radio = true, Phone = true, VideoWall = true }
local DEVICES = { Radio = true, Phone = true }

local function save(name: string, backdrop: string?)
	if next(wanted) and not wanted[name] then return end
	fs.writeFile(`{dir}/{name}.html`, Html.page(client, if backdrop then `file://{process.cwd}/out/{backdrop}.png` else nil, fonts))
	print("page", name)
	for _, text in Html.tooLong(client) do print("   tight: " .. text) end
end
-- a group of screens runs when one of them is wanted
local function group(names: { string }, fn: () -> ())
	local run = next(wanted) == nil
	for _, name in names do run = run or wanted[name] == true end
	if not run then return end
	local before = #Sim.errors
	local ok, problem = xpcall(fn, function(p) return tostring(p) .. "\n" .. debug.traceback() end)
	if not ok then print("FAILED", names[1], problem) end
	for i = before + 1, #Sim.errors do print("ERROR", Sim.errors[i].file, Sim.errors[i].line, Sim.errors[i].message, Sim.errors[i].trace) end
end
local function hover(p: any)
	local press = me:down(p)
	me:up(press, p)
end
local _ = hover
local function key(name: string)
	me:key(name)
	Sim.run(0.6)
end

group({ "hud-start", "hud", "hud-jause", "hud-banner" }, function()
	save("hud-start", "ef1-lobby")
	push({ chip = true, clockedIn = true, minutes = 525, day = 1, step = "GoComSol", money = 0 })
	Sim.run(1.2)
	save("hud-banner", "ef1-lobby")
	push({ chip = true, clockedIn = true, minutes = 1005, day = 3, step = "LoadVan", money = 1285, xp = 265, laptop = 3, laptopOpen = true, deskFitStars = 3 })
	Sim.run(12)
	save("hud", "ef1-comsol")
	push({ money = 1270 }, { { type = "Jause", cost = 15 } })
	Sim.run(1.2)
	save("hud-jause", "ef1-kitchen")
	Sim.run(6)
end)
group({ "phone-home", "phone-tasks", "phone-upgrades", "phone-career", "phone-benefits", "phone-forms", "phone-settings" }, function()
	push({ chip = true, clockedIn = true, minutes = 645, day = 2, step = "HearFlurfunk", money = 64, xp = 145, laptop = 3, laptopOpen = false })
	key("P")
	save("phone-home", "ef1-comsol")
	for _, tab in { "Tasks", "Upgrades", "Career", "Benefits", "Settings" } do
		me:click(me:button("Phone", tab), tab)
		Sim.run(0.6)
		save("phone-" .. string.lower(tab), "ef1-comsol")
		if tab == "Benefits" then
			me:click(me:button("Phone", "Submit"), "Submit")
			Sim.run(0.5)
			save("phone-forms", "ef1-comsol")
		end
	end
	key("P")
end)
group({ "dialog", "dialog-goblin", "dialog-flurfunk", "dialog-comsollead", "dialog-dispatcher", "dialog-colleague1", "dialog-colleague2" }, function()
	push({ step = "MeetFrontDesk" })
	fire("Dialog", "FrontDesk")
	Sim.run(1)
	save("dialog", "ef1-lobby")
	for _ = 1, 8 do me:key("E") end
	Sim.run(0.5)
	for _, id in { "GoblinHero", "Flurfunk", "ComSolLead", "Dispatcher", "Colleague1", "Colleague2" } do
		fire("Dialog", id)
		Sim.run(4)
		save(if id == "GoblinHero" then "dialog-goblin" elseif id == "Flurfunk" then "dialog-flurfunk" else "dialog-" .. string.lower(id), "ef1-comsol")
		for _ = 1, 12 do me:key("E") end
		Sim.run(0.5)
	end
end)
group({ "deskfit-levels", "deskfit-1", "deskfit-2", "deskfit-3" }, function()
	push({ step = "Done", deskFitLevel = 2, deskFitStars = 2, laptop = 2, trip = "nil" })
	fire("OpenDeskFit")
	Sim.run(0.5)
	save("deskfit-levels")
	for level = 1, 3 do
		push({ deskFitLevel = 3 })
		local starts = me:all("DeskFit", function(o) return o._class.name == "TextButton" and read(o, "Text") == "Start" end)
		if #starts < 3 then
			me:click(me:button("DeskFit", "Close"), "Close")
			Sim.run(0.5)
			fire("OpenDeskFit")
			Sim.run(0.5)
			starts = me:all("DeskFit", function(o) return o._class.name == "TextButton" and read(o, "Text") == "Start" end)
		end
		table.sort(starts, function(a, b) return Sim.rectOf(a).x < Sim.rectOf(b).x end)
		me:click(starts[level], "Start")
		push({ deskFitPlaying = level, deskFitStartedAt = 1000 + level })
		Sim.run(1.5)
		local gui = me:gui("DeskFit")
		local function rings()
			return me:all("DeskFit", function(o)
				local stroke = o:FindFirstChildOfClass("UIStroke")
				return stroke and read(stroke, "Thickness") == 3
			end)
		end
		local function tip(part: any): (any, any)
			local r = Sim.rectOf(part)
			return V2.new(r.x + r.w / 2, r.y + r.h * 0.6), V2.new(r.x + r.w / 2, r.y + r.h * 36 / 140)
		end
		local limit = if level == 3 then 3 elseif level == 2 then 2 else 1
		for index, name in { "Handset", "Headset", "Microphone", "Speaker", "FootSwitch" } do
			if index > limit then break end
			for _, ring in rings() do
				local part = gui:FindFirstChild(name, true)
				if not part then break end
				local from, top = tip(part)
				me.lastSound = nil
				me:drag(from, me:centre(ring) + (from - top), 0.15)
				Sim.run(0.7)
				local _, now = tip(gui:FindFirstChild(name, true))
				if math.abs(now.Y - top.Y) > 40 then break end
			end
		end
		if level < 3 then
			local part = gui:FindFirstChild("Microphone", true)
			local from, top = tip(part)
			local press = me:down(from)
			for i = 1, 20 do
				me:move(press, from:Lerp(me:centre(rings()[2]) + (from - top) + V2.new(30, 60), i / 20))
				Sim.frame()
			end
			save("deskfit-" .. level)
			me:up(press, from)
		else
			local talk = me:all("DeskFit", function(o) return o._class.name == "TextLabel" and read(o, "Text") == "TALK" end)[1]
			local zone = me:all("DeskFit", function(o) return o._class.name == "Frame" and read(o, "Size").Y.Offset == 40 and read(o, "Size").X.Scale > 0.2 end)[1]
			me:drag(me:centre(zone) - V2.new(20, 0), me:centre(zone), 0.2)
			local press = me:down(me:centre(talk))
			Sim.run(1.1)
			save("deskfit-3")
			me:up(press, me:centre(talk))
		end
		me:click(me:button("DeskFit", "Close"), "Close")
		Sim.run(0.5)
		fire("OpenDeskFit")
		Sim.run(0.5)
	end
	me:click(me:button("DeskFit", "Close"), "Close")
	Sim.run(0.5)
end)
group({ "result", "result-deskfit" }, function()
	push({ trip = "nil", place = "EF1" }, { { type = "Reward", money = 300, xp = 90 }, { type = "Stars", stars = 3, what = "Trip" } })
	Sim.run(2.6)
	save("result", "mu-room")
	me:click(me:button("Result", "Continue"), "Continue")
	Sim.run(1)
	push({}, { { type = "Reward", money = 15, xp = 10 }, { type = "Stars", stars = 2, what = "DeskFit" } })
	Sim.run(2.6)
	save("result-deskfit", "ef1-comsol")
	me:click(me:button("Result", "Continue"), "Continue")
	Sim.run(1)
end)
group({ "build", "build-hold", "build-slide", "build-rhythm", "build-say" }, function()
	push({ place = "Musterstadt", step = "BuildDesk", trip = trip() })
	Sim.run(0.5)
	fire("OpenBuildDesk")
	Sim.run(1)
	save("build", "mu-desk-operator")
	me:click(me:button("Trip", "Light bar"), "wrong")
	Sim.run(0.3)
	save("build-say", "mu-desk-operator")
	Sim.run(5.5)
	me:click(me:button("Trip", "Frame"), "Frame")
	Sim.run(0.3)
	local hold = me:button("Trip", "Hold")
	local press = me:down(me:centre(hold))
	Sim.run(1.9)
	save("build-hold", "mu-desk-operator")
	me:up(press, me:centre(hold))
	me:click(me:button("Trip", "Leave"), "Leave")
	Sim.run(1)
	push({ trip = trip({ parts = { Frame = true } }) })
	fire("OpenBuildDesk")
	Sim.run(0.6)
	me:click(me:button("Trip", "Rack body"), "Rack body")
	Sim.run(0.3)
	local rail = me:all("Trip", function(o) return o._class.name == "Frame" and read(o, "Active") and Sim.rectOf(o).h == 72 * Sim.rectOf(o).s end)[1]
	local r = Sim.rectOf(rail)
	local from = V2.new(r.x + r.h / 2, r.y + r.h / 2)
	local slide = me:down(from)
	me:move(slide, V2.new(r.x + r.w, r.y + r.h / 2))
	Sim.run(1.3)
	save("build-slide", "mu-desk-operator")
	me:up(slide, from)
	me:click(me:button("Trip", "Leave"), "Leave")
	Sim.run(1)
	push({ trip = trip({ parts = { Frame = true, RackBody = true, Backbone = true, Top = true, Touchscreen = true } }) })
	fire("OpenBuildDesk")
	Sim.run(0.6)
	me:click(me:button("Trip", "Monitors"), "Monitors")
	Sim.run(0.55)
	save("build-rhythm", "mu-desk-operator")
	me:click(me:button("Trip", "Leave"), "Leave")
	Sim.run(1)
end)
group({ "rack", "rack-half", "rack-drag" }, function()
	push({ place = "Musterstadt", step = "WireRack", trip = trip({ parts = PARTS }) })
	Sim.run(0.5)
	fire("OpenServerRack")
	Sim.run(1)
	save("rack")
	local tags = me:all("Trip", function(o) return o._class.name == "Frame" and read(o, "Active") and o._parent._name == "Frame" and read(o, "BackgroundTransparency") == 1 end)
	for _, tag in tags do
		local start = Sim.rectOf(tag)
		local at = me:centre(tag)
		local press = me:down(at)
		for i = 1, 12 do
			me:move(press, at - V2.new(-90, 120) * (start.s * i / 12))
			Sim.frame()
		end
		if math.abs(Sim.rectOf(tag).y - start.y) > 50 then
			save("rack-drag")
			me:up(press, at)
			break
		end
		me:up(press, at)
		Sim.run(0.8)
	end
	Sim.run(1)
	push({ trip = trip({ parts = PARTS, cables = { Uplink = true, Radio = true, VideoWall = true } }) })
	Sim.run(1)
	save("rack-half")
	me:click(me:button("Trip", "Leave"), "Leave")
	Sim.run(1)
end)
group({ "devices", "devices-drag" }, function()
	push({ place = "Musterstadt", step = "ConnectDevices", trip = trip({ parts = PARTS, cables = CABLES }) })
	Sim.run(0.5)
	fire("OpenDevices")
	Sim.run(1)
	save("devices")
	push({ trip = trip({ parts = PARTS, cables = CABLES, devices = { Radio = true } }) }, { { type = "DeviceConnected", device = "Radio" } })
	Sim.run(0.3)
	local plug = me:all("Trip", function(o) return o._class.name == "Frame" and read(o, "Active") and Sim.rectOf(o).w == 56 * Sim.rectOf(o).s end)[2]
	local at = me:centre(plug)
	local press = me:down(at)
	me:move(press, at + V2.new(200, -60) * Sim.rectOf(plug).s)
	Sim.run(0.1)
	save("devices-drag")
	me:up(press, at)
	me:click(me:button("Trip", "Leave"), "Leave")
	Sim.run(1)
end)
group({ "call-ring", "call-map", "call-units", "call-film", "call-wall" }, function()
	push({ place = "Musterstadt", step = "TestCall", trip = trip({ parts = PARTS, cables = CABLES, devices = DEVICES }) })
	Sim.run(0.5)
	fire("OpenTestPhone")
	Sim.run(0.5)
	save("call-ring")
	push({ trip = trip({ parts = PARTS, cables = CABLES, devices = DEVICES, answered = true }) }, { { type = "CallAnswered" } })
	Sim.run(3.6)
	save("call-map")
	push({ trip = trip({ parts = PARTS, cables = CABLES, devices = DEVICES, answered = true, located = true }) }, { { type = "X" } })
	Sim.run(0.5)
	save("call-units")
	me:click(me:button("Trip", "Fire brigade"), "fire")
	Sim.run(3)
	save("call-film", "mu-room")
	local function findFilm(at: any): any
		for _, kid in at._kids do
			if kid._class.name == "SurfaceGui" and kid.Name == "Rescue" then return kid end
			local found = findFilm(kid)
			if found then return found end
		end
		return nil
	end
	for i = 1, 3 do
		if not next(wanted) or wanted["call-wall"] then
			fs.writeFile(`{dir}/call-wall-{i}.html`, Html.page(client, nil, fonts, assert(findFilm(client.game:GetService("Workspace")), "no film")))
			print("page", `call-wall-{i}`)
		end
		Sim.run(1.1)
	end
	me:click(me:button("Trip", "Leave"), "Leave")
	Sim.run(1)
end)
group({ "drive-1", "drive-2", "drive-3", "drive-4", "drive-5", "drive-home" }, function()
	push({ place = "EF1", step = "Done", trip = "nil" })
	Sim.run(1)
	fire("Interact", "AcceptTrip")
	Sim.run(1.1)
	save("drive-1")
	Sim.run(1.2)
	save("drive-2")
	Sim.run(1.2)
	save("drive-3")
	Sim.run(1.9)
	save("drive-4")
	Sim.run(1.8)
	save("drive-5")
	Sim.run(1)
	push({ place = "Musterstadt", trip = trip({ parts = PARTS, cables = CABLES, devices = DEVICES, answered = true, located = true, dispatched = true, stars = 3 }) })
	Sim.run(4)
	fire("Interact", "ReturnHome")
	Sim.run(3.4)
	save("drive-home")
end)
-- A player after the story day: clocked in, on the M-Sol floor, met the lead.
local function career(changes: { [string]: any }?)
	local base: { [string]: any } = {
		chip = true, clockedIn = true, minutes = 615, day = 5, step = "Done", place = "EF2Top", trip = "nil", money = 640, xp = 520,
		laptop = 4, laptopOpen = true, deskFitStars = 3, met = { MSol = true }, passed = {}, tasks = {}, task = "nil", streak = 0,
		dayEarned = 0, upgrades = {},
	}
	for name, value in changes or {} do base[name] = value end
	push(base)
end
local api = {
	me = me, client = client, Sim = Sim, V2 = V2, read = read, bus = bus, store = store, state = state, push = push, fire = fire,
	run = Sim.run, key = key, save = save, group = group, wanted = wanted, career = career,
}
if fs.isDir("build/ui/extra") then
	local files = fs.readDir("build/ui/extra")
	table.sort(files)
	for _, file in files do
		local name = string.match(file, "^(.+)%.luau$")
		if name then
			local ok, problem = pcall(function() (require("./extra/" .. name) :: any)(api) end)
			if not ok then print("FAILED extra", name, problem) end
		end
	end
end
for _, item in Sim.errors do print("ERROR", item.file, item.line, item.message) end
for _, item in Sim.warnings do print("WARN", item.file, item.line, item.message) end
for _, bug in Player.bugs do print("note", bug) end
process.exit(0)
