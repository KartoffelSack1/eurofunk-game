--[[
Plays the whole game headless, with the real scripts and the real map.
    lune run tests/sim/playthrough.luau            all variants at the same time
    lune run tests/sim/playthrough.luau phone      one variant: pc | phone | deferred | nosave
Exit code 1 when something was found. See runtime.luau for what is simulated.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox") :: any
local task = require("@lune/task")

local VARIANTS: { [string]: any } = {
	pc = { viewport = roblox.Vector2.new(1280, 720), touch = false },
	phone = { viewport = roblox.Vector2.new(640, 360), touch = true, reverse = true },
	deferred = {
		viewport = roblox.Vector2.new(844, 390),
		touch = true,
		deferred = true,
		insets = { top = 58, left = 47, right = 47 },
	},
	nosave = { viewport = roblox.Vector2.new(1920, 1080), touch = false, studio = true, calm = true }, -- reduced motion, Studio without API access
}
local variant = process.args[1]
if variant == nil then
	local failed, open = 0, 0
	for _, name in { "pc", "phone", "deferred", "nosave" } do
		open += 1
		task.spawn(function()
			local result = process.exec("lune", { "run", "tests/sim/playthrough.luau", name })
			print(result.stdout)
			if result.code ~= 0 then
				failed += 1
				if result.stderr ~= "" then
					print(result.stderr)
				end
			end
			open -= 1
		end)
	end
	while open > 0 do
		task.wait(0.1)
	end
	process.exit(if failed > 0 then 1 else 0)
end
local device = VARIANTS[variant] or error("unknown variant " .. variant)

local Sim = require("./runtime")
local Player = require("./player")
local V2, read, E = roblox.Vector2, Sim.read, Sim.E
local realClock = os.clock()
Sim.deferred = device.deferred == true
Sim.reverse = device.reverse == true
Sim.studio = device.studio == true
Sim.dataStoreAccess = not device.studio
local USER = 4242

-- Watches the subscriptions that are no Roblox events -------------------------------------------------
local listeners: { [string]: number } = {}
local busEvents: { [string]: number } = {}
local function source(): string
	for level = 3, 9 do
		local s, line = debug.info(level, "sl")
		local file = s and string.match(s, "src/[%w_%./]+")
		if file and not string.find(file, "Bus.luau") and not string.find(file, "Store.luau") then
			return file .. ":" .. line
		end
	end
	return "?"
end
local function count(module: any, name: string)
	local real = module[name]
	module[name] = function(...)
		local at = name .. " " .. source()
		listeners[at] = (listeners[at] or 0) + 1
		local off = real(...)
		local open = true
		return function()
			if open then
				open = false
				listeners[at] -= 1
			end
			off()
		end
	end
end
local bus: any, store: any, uikit: any
Sim.onRequire.Bus = function(module)
	bus = module
	count(module, "on")
	local fire = module.fire
	module.fire = function(name, ...)
		busEvents[name] = (busEvents[name] or 0) + 1
		fire(name, ...)
	end
end
Sim.onRequire.Store = function(module)
	store = module
	count(module, "subscribe")
end
Sim.onRequire.UIKit = function(module)
	uikit = module
end

local client: any, me: any
local log: { string } = {}
local function say(text: string)
	table.insert(log, string.format("  %6.1f s  %s", Sim.now, text))
end
local function phase(name: string, fn: () -> ())
	Player.context = name
	local errors, warnings = #Sim.errors, #Sim.warnings
	local ok, problem = xpcall(fn, function(p)
		return tostring(p) .. "\n" .. debug.traceback()
	end)
	if not ok then
		Player.bug("the test itself stopped: " .. tostring(problem))
	end
	for i = errors + 1, #Sim.errors do
		Sim.errors[i].phase = name
	end
	for i = warnings + 1, #Sim.warnings do
		Sim.warnings[i].phase = name
	end
	local state = store and store.get()
	say(
		string.format(
			"%-28s %s",
			name,
			if state then `step={state.step} money={state.money} xp={state.xp} place={state.place}` else ""
		)
	)
end
local function state(): any
	return store.get()
end
local function check(value: any, text: string)
	if not value then
		Player.bug(text)
	end
end
-- Sends an action past the screens, so the test can go on after a problem
local function force(action: any)
	Player.bug("had to be forced: " .. action.type)
	Sim.as(client, function()
		store.send(action)
	end)
	Sim.run(0.3)
end

-- Idle checks -----------------------------------------------------------------------------------------
type Snapshot = { [string]: number }
local function snapshot(): Snapshot
	local result: Snapshot = {}
	for conn, at in Sim.connections do
		if conn._dm == client then
			result["event " .. at] = (result["event " .. at] or 0) + 1
		end
	end
	for at, n in listeners do
		if n > 0 then
			result["listener " .. at] = n
		end
	end
	for _, gui in client.playerGui._kids do
		local key = "objects in " .. gui._name
		result[key] = (result[key] or 0) + #Sim.descendants(gui) + 1
	end
	result["objects in Workspace"] = #Sim.descendants(client.workspace)
	local sounds = client.game:GetService("SoundService")
	result["objects in SoundService"] = #Sim.descendants(sounds)
	return result
end
local ALWAYS_OPEN = { Hud = true, Trip = true, Cutscene = true, TouchGui = true }
local function idle(label: string)
	Player.context = label
	local open = {}
	for _, gui in client.playerGui._kids do
		if gui._class.name == "ScreenGui" and read(gui, "Enabled") then
			if not ALWAYS_OPEN[gui._name] then
				table.insert(open, gui._name)
			end
			if gui._name == "Trip" or gui._name == "Cutscene" then
				for _, kid in gui._kids do
					if kid._class.chain.GuiObject then
						table.insert(open, gui._name .. "." .. kid._name)
					end
				end
			end
		end
	end
	check(#open == 0, "screens still open: " .. table.concat(open, ", "))
	check(not uikit.isBusy(), "UiBusy is still true")
	local hud = me:gui("Hud")
	check(hud and read(hud, "Enabled"), "HUD is hidden")
	check(read(client.camera, "CameraType") == E.CameraType.Custom, "camera is not given back")
	check(read(client.camera, "CameraSubject") == client.humanoid, "camera follows the wrong character")
	check(client.controls.on, "controls are still off")
	check(read(client.game:GetService("GuiService"), "TouchControlsEnabled"), "touch controls are still off")
	check(
		#client.actions == 0,
		"ContextAction still bound: " .. if client.actions[1] then client.actions[1].name else ""
	)
	-- nothing invisible may swallow a click in the middle of the screen
	local p = V2.new(client.viewport.X / 2, client.viewport.Y / 2)
	for _, o in Sim.hits(client, p.X, p.Y) do
		if Sim.sinks(o) then
			check(false, "clicks in the middle are swallowed by " .. o:GetFullName())
			break
		end
	end
end
local function compare(label: string, before: Snapshot, after: Snapshot)
	Player.context = label
	local keys = {}
	for key in after do
		table.insert(keys, key)
	end
	table.sort(keys)
	for _, key in keys do
		local old = before[key] or 0
		-- a screen that is made at its first use is no leak
		local first = old == 0 and string.sub(key, 1, 7) == "objects"
		if key == "objects in Hud" then
			old += 3
		end -- the icon of the last banner
		if key == "objects in SoundService" then
			old += 6
		end -- notes of the made-up music, each lives for a second
		if after[key] > old and not first then
			Player.bug(`leak: {key}: {old} -> {after[key]}`)
		end
	end
end

-- Doing things ------------------------------------------------------------------------------------------
local function next_() -- one step in a dialog
	if client.touch then
		me:click(me:button("Dialog", "Box"), "dialog box")
	else
		me:key("E")
	end
end
local function talkThrough(limit: number?)
	if not me:untilTrue("dialog opens", 2, function()
		return read(me:gui("Dialog"), "Enabled")
	end) then
		return
	end
	Sim.run(1.2)
	for i = 1, limit or 60 do
		if not read(me:gui("Dialog"), "Enabled") then
			break
		end
		next_()
		if i % 3 == 0 then
			Sim.run(0.8)
		end
	end
	check(not read(me:gui("Dialog"), "Enabled"), "dialog never ends")
	Sim.run(0.3)
end
local function closeResult(wanted: boolean)
	local open = me:untilTrue("result screen", 8, function()
		return read(me:gui("Result"), "Enabled")
	end)
	if not open then
		return
	end
	if wanted then
		Sim.run(3)
	end
	for _ = 1, 3 do -- the card still moves in the first moment
		if not read(me:gui("Result"), "Enabled") then
			break
		end
		me:click(me:button("Result", "Continue"), "Continue")
		Sim.run(0.2)
	end
	me:untilTrue("result screen closes", 2, function()
		return not read(me:gui("Result"), "Enabled")
	end)
	Sim.run(0.5)
end
local function phone(open: boolean)
	if client.touch then
		if open then
			me:click(me:button("Hud", "PhoneButton"), "phone button")
		else
			me:click(me:button("Phone", "Close"), "phone close")
		end
	else
		me:key("P")
	end
	Sim.run(0.5)
	check(
		read(me:gui("Phone"), "Enabled") == open,
		if open then "phone does not open" else "phone does not close"
	)
end

local PARTS = { "Handset", "Headset", "Microphone", "Speaker", "FootSwitch" }
-- tries the ports from left to right, so there are wrong ones too
local function deskFit(level: number)
	if me:interact("DeskFit") then
		me:untilTrue("DeskFit opens", 1, function()
			return read(me:gui("DeskFit"), "Enabled")
		end)
	end
	Sim.run(0.3)
	local starts = me:all("DeskFit", function(o)
		return o._class.name == "TextButton" and read(o, "Text") == "Start"
	end)
	table.sort(starts, function(a, b)
		return Sim.rectOf(a).x < Sim.rectOf(b).x
	end)
	if not me:click(starts[level], `Start of level {level}`) then
		return
	end
	Sim.run(0.4)
	local gui = me:gui("DeskFit")
	local function rings()
		return me:all("DeskFit", function(o)
			local stroke = o:FindFirstChildOfClass("UIStroke")
			return stroke and read(stroke, "Thickness") == 3
		end)
	end
	for _, name in PARTS do
		local part = gui:FindFirstChild(name, true)
		if not part then
			continue
		end
		for _, ring in rings() do
			if not gui:FindFirstChild(name, true) or me:button("DeskFit", "Start") then
				return
			end
			local r = Sim.rectOf(part)
			local from = V2.new(r.x + r.w / 2, r.y + r.h * 0.6)
			local tip = V2.new(r.x + r.w / 2, r.y + r.h * 36 / 140)
			me.lastSound = nil
			local to = me:centre(ring) + (from - tip)
			me:drag(from, to, 0.2)
			Sim.run(0.1)
			local sound = me.lastSound
			if sound == "plug" or sound == "correct" then
				break
			end
			Sim.run(0.6)
		end
	end
	if level == 3 then
		local talk = me:all("DeskFit", function(o)
			return o._class.name == "TextLabel" and read(o, "Text") == "TALK"
		end)[1]
		if
			not me:untilTrue("voice test", 2, function()
				talk = me:all("DeskFit", function(o)
					return o._class.name == "TextLabel" and read(o, "Text") == "TALK"
				end)[1]
				return talk
			end)
		then
			return
		end
		for try = 1, 4 do
			local zone = me:all("DeskFit", function(o)
				return o._class.name == "Frame"
					and read(o, "Size").Y.Offset == 40
					and read(o, "Size").X.Scale > 0.2
			end)[1]
			if not zone then
				break
			end
			if try == 4 then
				Player.bug("voice test: 3 tries were not enough")
				break
			end
			-- first the slider into the green zone, then hold TALK, as with one finger
			local at = me:centre(zone)
			me:drag(at - V2.new(20, 0), at, 0.2)
			local press = me:down(me:centre(talk))
			Sim.run(2.3)
			me:up(press, me:centre(talk))
		end
	end
	return
end

local function toggleLock()
	if me:interact("LockLaptop") then
		me:untilTrue("laptop locked", 1, function()
			return not state().laptopOpen
		end)
	end
end

local function rideTrip(label: string)
	phase(label .. "van", function()
		me:interact("AcceptTrip")
		me:untilTrue("arrive in Musterstadt", 16, function()
			return state().place == "Musterstadt"
		end)
		if state().place ~= "Musterstadt" then
			force({ type = "AcceptTrip" })
		end
		me:untilTrue("cutscene ends", 14, function()
			return not uikit.isBusy()
		end)
		Sim.run(0.8)
		local at = me:at()
		check(at and at.X > 1500, "the player was not teleported")
		idle(label .. "after the drive")
	end)
end
local function openJob(action: string): boolean
	if not me:interact(action) then
		return false
	end
	return me:untilTrue(action .. " screen opens", 1, function()
		return me:gui("Trip"):FindFirstChild("Session")
	end) and true or false
end
local PART_ORDER = { "Frame", "RackBody", "Backbone", "Top", "Touchscreen", "Monitors", "LightBar" }
local NAMES = {
	Frame = "Frame",
	RackBody = "Rack body",
	Backbone = "Backbone",
	Top = "Table top",
	Touchscreen = "Touchscreen",
	Monitors = "Monitors",
	LightBar = "Light bar",
}
local function buildPart(id: string)
	local card = me:untilTrue("card " .. id, 6, function()
		local list = me:all("Trip", function(o)
			return o._class.name == "ScrollingFrame"
		end)[1]
		return list and me:button("Trip", NAMES[id])
	end)
	if not card or not me:click(card, "card " .. id) then
		return
	end
	Sim.run(0.2)
	local hold, tap = me:button("Trip", "Hold"), me:button("Trip", "Tap")
	local function placed()
		return state().trip and state().trip.parts[id]
	end
	if hold then
		local press = me:down(me:centre(hold))
		me:untilTrue("bolts of " .. id, 6, placed)
		me:up(press, me:centre(hold))
	elseif tap then
		local start = Sim.now
		for _ = 1, 40 do
			if placed() or not me:button("Trip", "Tap") then
				break
			end
			-- the ring is smallest at the end of the beat
			local ring = me:all("Trip", function(o)
				local s = o:FindFirstChildOfClass("UIStroke")
				return s and read(s, "Thickness") == 4
			end)[1]
			if ring and Sim.rectOf(ring).w < Sim.rectOf(tap).w + 12 * Sim.rectOf(tap).s then
				me:click(tap, "Tap")
				Sim.run(0.5)
			else
				Sim.frame()
			end
			if Sim.now - start > 12 then
				break
			end
		end
		for _ = 1, 300 do
			if placed() or not me:button("Trip", "Tap") then
				break
			end
			local ring = me:all("Trip", function(o)
				local s = o:FindFirstChildOfClass("UIStroke")
				return s and read(s, "Thickness") == 4
			end)[1]
			if ring and Sim.rectOf(ring).w < Sim.rectOf(tap).w + 12 * Sim.rectOf(tap).s then
				me:click(tap, "Tap")
				Sim.run(0.4)
			end
			Sim.frame()
		end
	else
		local rail = me:all("Trip", function(o)
			return o._class.name == "Frame"
				and read(o, "Active")
				and Sim.rectOf(o).h == 72 * Sim.rectOf(o).s
				and o._parent._class.name == "Frame"
		end)[1]
		if not rail then
			Player.bug("no action for " .. id)
			return
		end
		local r = Sim.rectOf(rail)
		local from, to = V2.new(r.x + r.h / 2, r.y + r.h / 2), V2.new(r.x + r.w - 5, r.y + r.h / 2)
		local press = me:down(from)
		for i = 1, 30 do
			me:move(press, from:Lerp(to, i / 30))
			Sim.frame()
		end
		me:untilTrue("slide of " .. id, 6, placed)
		me:up(press, to)
	end
	Sim.run(0.3)
	if not placed() then
		force({ type = "PlacePart", part = id })
	end
end
local function buildDesk(label: string, dies: boolean, mistake: boolean)
	phase(label .. "desk", function()
		openJob("BuildDesk")
		if mistake then
			me:click(me:button("Trip", "Light bar"), "wrong card")
			Sim.run(0.6)
			check(state().trip.mistakes == 1, "a wrong part is no mistake")
		end
		for i, id in PART_ORDER do
			if dies and i == 3 then
				local press = me:down(me:centre(me:button("Trip", NAMES[id]) or me:gui("Trip")))
				Sim.as(Sim.server, function()
					read(client.serverPlayer, "Character"):FindFirstChild("Humanoid").Health = 0
				end)
				Sim.run(0.3)
				check(me:gui("Trip"):FindFirstChild("Session") == nil, "the screen stays open after death")
				me:up(press, me:centre(me:gui("Trip")))
				Sim.run(6)
				idle(label .. "after death")
				local at = me:at()
				check(at and at.X > 1500, "after death the player is not in Musterstadt")
				openJob("BuildDesk")
			end
			buildPart(id)
		end
		me:untilTrue("desk screen closes", 5, function()
			return not uikit.isBusy()
		end)
		Sim.run(0.8)
		check(state().trip and state().trip.parts.LightBar, "desk is not finished")
		idle(label .. "after the desk")
	end)
end
local CABLES = { Uplink = "", Desk = "", Radio = "", Phone = "", VideoWall = "" }
local function wireRack(label: string, mistake: boolean)
	phase(label .. "rack", function()
		openJob("ServerRack")
		Sim.run(0.5)
		local text = Sim.require(client.game:GetService("ReplicatedStorage").Shared.Text)
		local function labelled(name: string, tag: boolean): any -- the tag of a cable, or its port
			for _, o in
				me:all("Trip", function(l)
					return l._class.name == "TextLabel" and read(l, "Text") == name
				end)
			do
				local card = o._parent
				if
					(
						card._parent._class.name == "Frame"
						and read(card._parent, "Active")
						and card._parent._name ~= "Session"
					) == tag
				then
					return if tag then card._parent else card
				end
			end
			return nil
		end
		local tries = 0
		while tries < 25 do
			local left = 0
			for id in CABLES do
				if state().trip.cables[id] then
					continue
				end
				left += 1
				tries += 1
				local name = text.cables[id].name
				local cable, port = labelled(name, true), labelled(name, false)
				if not cable or not port then
					Player.bug("rack: no " .. (if cable then "port " else "cable ") .. id)
					continue
				end
				local function target(o)
					local r = Sim.rectOf(o)
					return V2.new(r.x + r.w / 2, r.y + r.h * 0.6)
				end
				local lift = if client.touch then V2.new(0, 30) * Sim.rectOf(cable).s else V2.zero
				local from = me:centre(cable)
				if mistake then
					local other = labelled(text.cables[if id == "Desk" then "Radio" else "Desk"].name, false)
					local before = state().trip.mistakes
					me:drag(from, target(other) + lift, 0.4)
					Sim.run(1)
					if state().trip.mistakes > before then
						mistake = false
					else
						continue
					end
					from = me:centre(cable)
				end
				me:drag(from, target(port) + lift, 0.4)
				Sim.run(0.8)
			end
			if left == 0 then
				break
			end
		end
		for id in CABLES do
			if not state().trip.cables[id] then
				force({ type = "PatchCable", cable = id, port = id })
			end
		end
		me:untilTrue("rack screen closes", 5, function()
			return not uikit.isBusy()
		end)
		Sim.run(0.8)
		idle(label .. "after the rack")
	end)
end
local function devices(label: string, mistake: boolean)
	phase(label .. "devices", function()
		openJob("Devices")
		Sim.run(0.5)
		local function port(name: string)
			local l = me:all("Trip", function(o)
				return o._class.name == "TextLabel" and read(o, "Text") == name
			end)[1]
			return l and me:centre(l._parent)
		end
		for i, id in { "Radio", "Phone" } do
			local function plug()
				local all = me:all("Trip", function(o)
					return o._class.name == "Frame"
						and read(o, "Active")
						and Sim.rectOf(o).w == 56 * Sim.rectOf(o).s
				end)
				return all[i]
			end
			if not plug() then
				Player.bug("no plug for " .. id)
				continue
			end
			if mistake then
				mistake = false
				me:drag(me:centre(plug()), port("COFFEE MACHINE"), 0.3)
				Sim.run(0.8)
			end
			me:drag(me:centre(plug()), port(string.upper(id)), 0.3)
			Sim.run(0.6)
			if state().trip and not state().trip.devices[id] then
				force({ type = "ConnectDevice", device = id, port = id })
			end
		end
		me:untilTrue("devices screen closes", 4, function()
			return not uikit.isBusy()
		end)
		Sim.run(0.8)
		idle(label .. "after the devices")
	end)
end
local function testCall(label: string, early: boolean)
	phase(label .. "test call", function()
		openJob("TestPhone")
		Sim.run(0.5)
		me:click(me:button("Trip", "Answer"), "Answer")
		Sim.run(1)
		local text = Sim.require(client.game:GetService("ReplicatedStorage").Shared.Text)
		me:click(me:button("Trip", text.call.places.Pond), "wrong place")
		Sim.run(0.8)
		me:click(me:button("Trip", text.call.places.OldOak), "Old Oak")
		Sim.run(0.8)
		check(state().trip.located, "Old Oak is not accepted")
		me:click(me:button("Trip", text.call.units.Fire), "fire brigade")
		Sim.run(1)
		if early then
			me:click(me:button("Trip", "Leave"), "Leave")
		end
		me:untilTrue("unit is sent", 12, function()
			return state().trip.dispatched
		end)
		if not state().trip.dispatched then
			force({ type = "AnswerCall" })
			force({ type = "LocateCall", place = "OldOak" })
			force({ type = "SendUnit", unit = "Fire" })
		end
		closeResult(not early)
		me:untilTrue("film ends", 6, function()
			return not uikit.isBusy()
		end)
		Sim.run(1)
		idle(label .. "after the call")
	end)
end
local function goHome(label: string)
	phase(label .. "home", function()
		me:interact("ReturnHome")
		me:untilTrue("back in EF1", 12, function()
			return state().place == "EF1"
		end)
		if state().place ~= "EF1" then
			force({ type = "ReturnHome" })
		end
		me:untilTrue("cutscene ends", 10, function()
			return not uikit.isBusy()
		end)
		Sim.run(1)
		local at = me:at()
		check(at and at.X < 1000, "the player was not brought home")
		idle(label .. "after coming home")
	end)
end

-- The floor arrows must show a way to the target of the step
local function arrows(label: string)
	Sim.run(1.2)
	local folder, shown = client.workspace:FindFirstChild("WaypointArrows"), 0
	for _, part in if folder then folder._kids else {} do
		if part._name == "Arrow" and read(part, "Transparency") < 1 then
			shown += 1
		end
	end
	check(shown > 0, "no floor arrows " .. label)
end
local function heard(key: string): number
	return me.sounds[key] or 0
end
local function timeClock(kind: string): boolean
	if not me:interact("TimeClock") then
		return false
	end
	return me:untilTrue(kind, 1, function()
		return state().clockedIn == (kind == "clock in")
	end) and true or false
end
local function door(name: string): any
	for _, model in client.tags.Door or {} do
		if model._name == name then
			return model:FindFirstChild("Leaf")
		end
	end
	Player.bug("map: no door " .. name)
	return nil
end

local function start()
	client = Sim.join(USER, device)
	if device.calm then
		client.game:GetService("GuiService")._props.ReducedMotionEnabled = true
	end
	me = Player.new(client)
	me.sounds = {}
	table.clear(listeners)
	me:untilTrue("client is ready", 20, function()
		local script = client.scripts and client.scripts:FindFirstChild("Client")
		return script and script:GetAttribute("Ready")
	end)
	local script = client.scripts:FindFirstChild("Client")
	check(script:GetAttribute("Failed") == nil, "modules failed: " .. tostring(script:GetAttribute("Failed")))
	Sim.as(client, function()
		bus.on("Sound", function(key)
			me.sounds[key] = (me.sounds[key] or 0) + 1
			if key ~= "beep" and key ~= "buzz" and key ~= "click" and key ~= "door" and key ~= "step" then
				me.lastSound = key
			end
		end)
	end)
	Sim.run(1.5)
end

-- The game --------------------------------------------------------------------------------------------
phase("start", function()
	Sim.startServer()
	start()
	idle("after joining")
end)
if not client or not store or not store.get() then
	print("The game does not even start:", table.concat(Player.bugs, "\n"))
	for _, item in Sim.errors do
		print(item.file, item.line, item.message, item.trace)
	end
	for _, item in Sim.warnings do
		print(item.file, item.line, item.message)
	end
	process.exit(1)
end
phase("front desk", function()
	me:interact("Talk:FrontDesk")
	talkThrough()
	if state().step == "MeetFrontDesk" then
		force({ type = "Talk", npc = "FrontDesk" })
	end
end)
phase("chip: Com-Sol door stays shut", function()
	check(state().chip and state().step == "ClockIn", "no chip after the front desk")
	arrows("to the time clock")
	local leaf = door("Door_ComSol")
	if not leaf then
		return
	end
	local at, buzz = read(leaf, "CFrame"), heard("buzz")
	me:walkTo(at.Position - roblox.Vector3.new(0, 0, 3.5), 1)
	Sim.run(1)
	check(heard("buzz") > buzz, "the reader does not say no")
	check(read(leaf, "CFrame") == at and read(leaf, "CanCollide"), "the Com-Sol door opens too early")
	local note = me:gui("WorldNote")
	check(note and read(note, "Enabled"), "the door gives no hint")
	Sim.run(4)
end)
phase("clock in", function()
	if not timeClock("clock in") then
		force({ type = "ClockIn" })
	end
	check(state().step == "GoComSol" and state().minutes == 480, "clocking in does not start the day")
	arrows("to Com-Sol")
	idle("after clocking in")
end)
phase("Com-Sol", function()
	local beep = heard("beep")
	me:interact("Talk:ComSolLead")
	talkThrough()
	check(heard("beep") > beep, "no beep at the Com-Sol door")
	if state().step == "GoComSol" then
		force({ type = "Talk", npc = "ComSolLead" })
	end
end)
phase("desk fit 1", function()
	deskFit(1)
	closeResult(true)
	check(state().step == "BuyLaptop", "step is " .. state().step)
	idle("after desk fit 1")
end)
phase("phone and laptop", function()
	phone(true)
	for _, tab in { "Tasks", "Career", "Benefits", "Settings", "Upgrades" } do
		me:click(me:button("Phone", tab), "tab " .. tab)
		if tab == "Benefits" then
			me:click(me:button("Phone", "Submit"), "Submit")
		end
		if tab == "Settings" then
			local slider = me:all("Phone", function(o)
				return o._class.name == "Frame" and read(o, "Active") and o._name == "Frame"
			end)
			for _, s in slider do
				local r = Sim.rectOf(s)
				me:drag(V2.new(r.x + r.w * 0.5, r.y + r.h / 2), V2.new(r.x + r.w * 0.3, r.y + r.h / 2), 0.4)
			end
			Sim.run(0.3)
			check(
				math.abs(state().settings.music - 0.3) < 0.1 and math.abs(state().settings.sfx - 0.3) < 0.1,
				`volume sliders do not work: {state().settings.music}, {state().settings.sfx}`
			)
		end
	end
	me:click(me:button("Phone", "Buy"), "Buy")
	Sim.run(1)
	if state().laptop == 0 then
		force({ type = "BuyUpgrade", id = "Laptop" })
	end
	phone(false)
	check(state().laptopOpen, "a new laptop is not open")
	idle("after the phone")
end)
phase("coffee kitchen, laptop left open", function()
	local money = state().money
	me:interact("HearFlurfunk")
	talkThrough()
	if state().step == "HearFlurfunk" then
		force({ type = "HearFlurfunk" })
	end
	check(
		state().jausen == 1 and state().money == money - math.min(money, 15),
		`Jause: {state().jausen} rounds, {money} -> {state().money}`
	)
	local card = me:all("Hud", function(o)
		return o._name == "Jause"
	end)[1]
	check(card, "no Jause card on the HUD")
	Sim.run(6)
end)
phase("small talk and locked doors", function()
	for _, id in { "FrontDesk", "Colleague1", "GoblinHero" } do
		local marker = me:tagged("NPC", "Id", id)
		if marker and me:walkTo(marker.Position, 5) and me:trigger(marker, "Chat " .. id) then
			talkThrough()
		end
	end
	for door in client.prompts do
		if
			read(door, "ActionText")
				== Sim.require(client.game:GetService("ReplicatedStorage").Shared.Text).prompts.Locked
			and door._parent.Position.X < 1000
		then
			me:walkTo(door._parent.Position, 6)
			me:trigger(door._parent, "locked door")
			Sim.run(0.5)
			local sign = me:gui("WorldNote")
			check(sign and read(sign, "Enabled"), "locked door shows no reason")
			break
		end
	end
	Sim.run(5)
	idle("after small talk")
end)
local beforeTrip: Snapshot
phase("before trip 1", function()
	Sim.run(4)
	beforeTrip = snapshot()
end)
rideTrip("trip 1: ")
phase("trip 1: jobs in the wrong order", function()
	-- the prompt is off, but the bus may still be asked
	bus.fire("OpenTestPhone")
	Sim.run(0.5)
	check(me:gui("Trip"):FindFirstChild("Session") == nil, "TestPhone opens too early")
	Sim.run(4)
end)
buildDesk("trip 1: ", true, true)
wireRack("trip 1: ", true)
phase("rejoin during the trip", function()
	local saved = state()
	Sim.leave(client)
	Sim.run(3)
	start()
	local now = state()
	if device.studio then
		check(now.step == saved.step, "memory save is lost")
	end
	check(
		now.step == saved.step and now.money == saved.money and now.place == saved.place,
		`saved step={saved.step} money={saved.money}, loaded step={now.step} money={now.money}`
	)
	Sim.run(1)
	local at = me:at()
	check(at and at.X > 1500, "after a rejoin the player is not in Musterstadt")
	idle("after the rejoin")
	arrows("after the rejoin")
end)
devices("trip 1: ", true)
testCall("trip 1: ", false)
goHome("trip 1: ")
phase("clock out", function()
	local money = state().money
	check(
		state().step == "ClockOut" and state().minutes == 960,
		`step {state().step}, {state().minutes} minutes`
	)
	arrows("to the time clock")
	if not timeClock("clock out") then
		force({ type = "ClockOut" })
	end
	check(state().money == money + 10, "no bonus for the day")
	Sim.run(8)
end)
phase("done", function()
	check(state().step == "Done", "step is " .. state().step)
	Sim.run(8)
end)
local roundA: Snapshot, roundB: Snapshot
phase("desk fit 2", function()
	deskFit(2)
	closeResult(false)
	Sim.run(8)
	idle("after desk fit 2")
	roundA = snapshot()
end)
phase("lock the laptop", function()
	check(state().laptopOpen, "DeskFit does not open the laptop")
	local rounds = state().jausen
	toggleLock()
	check(state().jausen == rounds, "locking costs a Jause")
end)
phase("desk fit 3", function()
	deskFit(3)
	closeResult(false)
	Sim.run(8)
	idle("after desk fit 3")
	roundB = snapshot()
	compare("desk fit twice", roundA, roundB)
	check(state().deskFitLevel == 3, "level 3 is not open")
	check(state().laptopOpen, "DeskFit does not open the laptop")
end)
phase("desk fit: leave and time over", function()
	me:interact("DeskFit")
	Sim.run(0.3)
	me:click(me:button("DeskFit", "Start"), "Start")
	Sim.run(1)
	me:click(me:button("DeskFit", "Close"), "Close")
	Sim.run(0.5)
	check(state().deskFitPlaying == 0, "the round goes on after closing")
	idle("after leaving desk fit")
	me:interact("DeskFit")
	Sim.run(0.3)
	me:click(me:button("DeskFit", "Start"), "Start")
	Sim.run(46)
	closeResult(false)
	idle("after time over")
end)
phase("evening doors", function()
	check(state().minutes >= 1020, `it is not evening: {state().minutes}`)
	local beep, coffee = heard("beep"), me:tagged("Waypoint", "Id", "CoffeeKitchen")
	me:walkTo(coffee.Position, 2)
	check(heard("beep") > beep, "inside doors do not beep in the evening")
	Sim.run(5)
end)
phase("a new day", function()
	timeClock("clock in")
	check(state().day == 2 and state().minutes == 480, `day {state().day}, {state().minutes} minutes`)
	local buzz = heard("buzz")
	me:interact("TimeClock")
	Sim.run(0.5)
	check(state().clockedIn and heard("buzz") > buzz, "clocking out at once is not refused")
	local beep = heard("beep")
	me:interact("HearFlurfunk")
	talkThrough()
	me:interact("DeskFit")
	Sim.run(0.3)
	me:click(me:button("DeskFit", "Close"), "Close")
	Sim.run(0.5)
	check(heard("beep") > beep, "no beep at the Com-Sol door by day")
	local money = state().money
	timeClock("clock out")
	check(state().money == money + 10 and state().step == "Done", "day 2 is not paid")
	Sim.run(8)
end)
phase("work for the open laptop", function()
	deskFit(1)
	closeResult(false)
	Sim.run(8)
end)
local afterOne = snapshot()
local moneyBefore, jausenBefore = state().money, state().jausen
rideTrip("trip 2: ")
phase("trip 2: left with an open laptop", function()
	check(
		state().jausen == jausenBefore + 1 and state().money == moneyBefore - 15,
		`no Jause: {moneyBefore} -> {state().money}`
	)
end)
buildDesk("trip 2: ", false, false)
wireRack("trip 2: ", false)
devices("trip 2: ", false)
testCall("trip 2: ", true)
goHome("trip 2: ")
phase("after trip 2", function()
	Sim.run(8)
	compare("one more trip", afterOne, snapshot())
end)
phase("death at home", function()
	Sim.as(Sim.server, function()
		read(client.serverPlayer, "Character"):FindFirstChild("Humanoid").Health = 0
	end)
	Sim.run(7)
	idle("after death at home")
	local before = snapshot()
	Sim.as(Sim.server, function()
		read(client.serverPlayer, "Character"):FindFirstChild("Humanoid").Health = 0
	end)
	Sim.run(7)
	compare("one more death", before, snapshot())
end)

-- Things a person does at the wrong moment ----------------------------------------------------------------
local function die()
	Sim.as(Sim.server, function()
		read(client.serverPlayer, "Character"):FindFirstChild("Humanoid").Health = 0
	end)
end
phase("phone key during other screens", function()
	local marker = me:tagged("NPC", "Id", "ComSolLead")
	me:walkTo(marker.Position, 4)
	me:trigger(marker, "Chat ComSolLead")
	Sim.run(0.3)
	if not client.touch then
		me:key("P")
		Sim.run(0.4)
		check(not read(me:gui("Phone"), "Enabled"), "the phone opens over a dialog")
	end
	talkThrough()
	phone(true)
	local press = me:down(V2.new(4, 200)) -- beside the phone
	me:up(press, V2.new(4, 200))
	Sim.run(0.5)
	check(not read(me:gui("Phone"), "Enabled"), "a click beside the phone does not close it")
	idle("after the phone during a dialog")
end)
phase("death during a dialog", function()
	local marker = me:tagged("NPC", "Id", "ComSolLead")
	me:walkTo(marker.Position, 4)
	me:trigger(marker, "Chat ComSolLead")
	Sim.run(0.3)
	die()
	Sim.run(7)
	idle("after death during a dialog")
end)
phase("death during desk fit", function()
	me:interact("DeskFit")
	Sim.run(0.3)
	me:click(me:button("DeskFit", "Start"), "Start")
	Sim.run(1)
	die()
	Sim.run(7)
	if read(me:gui("DeskFit"), "Enabled") then
		say("(note) DeskFit stays open after death; it can still be closed")
		me:click(me:button("DeskFit", "Close"), "Close")
		Sim.run(0.5)
	end
	idle("after death during desk fit")
end)
phase("two clicks on everything", function()
	local money, level = state().money, state().laptop
	phone(true)
	me:click(me:button("Phone", "Upgrades"), "tab Upgrades")
	local buy = me:button("Phone", "Buy")
	me:click(buy, "Buy")
	me:click(buy, "Buy")
	Sim.run(1.5)
	local paid = 0
	for i = level, state().laptop - 1 do
		paid += math.floor(10 * 1.25 ^ i)
	end
	check(
		state().laptop > level and state().money == money - paid,
		`bought {state().laptop - level} levels, money {money} -> {state().money}`
	)
	phone(false)
end)
phase("death during the drive", function()
	me:interact("AcceptTrip")
	Sim.run(3)
	die()
	me:untilTrue("cutscene ends", 20, function()
		return not uikit.isBusy()
	end)
	Sim.run(7)
	check(state().place == "Musterstadt", "the trip got lost")
	local at = me:at()
	check(at and at.X > 1500, "the player is not in Musterstadt")
	idle("after death during the drive")
end)
phase("trip 3: skip and leave", function()
	openJob("BuildDesk")
	me:click(me:button("Trip", "Leave"), "Leave")
	Sim.run(1)
	idle("after leaving the desk")
end)
buildDesk("trip 3: ", false, false)
phase("trip 3: death with a cable in the hand", function()
	openJob("ServerRack")
	Sim.run(0.5)
	local tags = me:all("Trip", function(o)
		return o._class.name == "Frame"
			and read(o, "Active")
			and o._parent._class.name == "Frame"
			and o._parent._name == "Frame"
			and read(o, "BackgroundTransparency") == 1
	end)
	for _, tag in tags do
		if not me:gui("Trip"):FindFirstChild("Session") then
			break
		end
		local press = me:down(me:centre(tag))
		me:move(press, me:centre(tag) - V2.new(0, 40))
		Sim.run(0.1)
		if tag == tags[#tags] then
			die()
		end
		me:up(press, V2.new(300, 100))
		Sim.run(0.2)
	end
	Sim.run(7)
	idle("after death at the rack")
end)
wireRack("trip 3: ", false)
devices("trip 3: ", false)
phase("trip 3: death during the film", function()
	openJob("TestPhone")
	Sim.run(0.5)
	local text = Sim.require(client.game:GetService("ReplicatedStorage").Shared.Text)
	me:click(me:button("Trip", "Answer"), "Answer")
	Sim.run(0.6)
	me:click(me:button("Trip", text.call.places.OldOak), "Old Oak")
	Sim.run(0.6)
	me:click(me:button("Trip", text.call.units.Fire), "fire brigade")
	Sim.run(2)
	die()
	Sim.run(7)
	check(state().trip.dispatched, "the call got lost")
	closeResult(false)
	idle("after death during the film")
end)
goHome("trip 3: ")
if not device.studio then
	phase("server restart", function()
		local saved = state()
		Sim.leave(client)
		Sim.run(1)
		Sim.stopServer()
		Sim.run(1)
		Sim.startServer()
		start()
		local now = state()
		check(
			now.step == saved.step
				and now.money == saved.money
				and now.xp == saved.xp
				and now.laptop == saved.laptop,
			`saved money={saved.money} xp={saved.xp}, loaded money={now.money} xp={now.xp}`
		)
	end)
end

-- Report ----------------------------------------------------------------------------------------------
print(
	`=== {variant}: {math.round(Sim.now)} s of play in {math.round((os.clock() - realClock) * 10) / 10} s ===`
)
print(table.concat(log, "\n"))
local function list(title: string, items: { any })
	print(`\n{title}: {#items}`)
	for _, item in items do
		print(
			`  [{item.side}] {item.file}:{item.line} (x{item.count}, first at {math.round(item.at)} s, {item.phase or "?"})`
		)
		print("      " .. string.gsub(item.message, "\n", "\n      "))
		if process.args[2] == "-v" then
			print("      " .. string.gsub(item.trace, "\n", "\n      "))
		end
	end
end
list("script errors", Sim.errors)
list("warnings", Sim.warnings)
print(`\nplay findings: {#Player.bugs}`)
for _, text in Player.bugs do
	print("  " .. text)
end
local blocked = {}
for way, at in Sim.noPath do
	table.insert(blocked, string.format("%s at %.1f s", way, at))
end
print(
	`\nPathfindingService found no way: {if #blocked == 0
		then "never"
		else "\n  " .. table.concat(blocked, "\n  ")}`
)
local old = {}
for at in Sim.deprecated do
	table.insert(old, at)
end
print(`\ndeprecated members: {if #old == 0 then "none" else table.concat(old, "; ")}`)
process.exit(if #Sim.errors + #Sim.warnings + #Player.bugs > 0 then 1 else 0)
