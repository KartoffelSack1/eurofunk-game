--!strict
--[[
Plugging in the radio and the phone. Devices.open(session), session comes from Trip.luau.
Drag the plug of a device to its port. The third port belongs to the coffee machine.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TripLogic = require(Shared:WaitForChild("TripLogic"))
local Types = require(Shared:WaitForChild("Types"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

type Session = TripLogic.Session

local TEXT = {
	title = "Plug it in",
	hint = "Drag each plug to the port with the same picture.",
	leave = "Leave",
	devices = { Radio = "Radio", Phone = "Phone" } :: { [string]: string },
	ports = { Radio = "RADIO", Phone = "PHONE", Coffee = "COFFEE MACHINE" } :: { [string]: string },
	wrong = {
		Radio = "This is the radio port. The phone has nothing to say on air.",
		Phone = "This is the phone port. The radio is not a phone, only a talker.",
		Coffee = "Nobody unplugs the coffee machine. Nobody.",
	} :: { [string]: string },
	connected = { Radio = "Radio is on air.", Phone = "Phone has a dial tone." } :: { [string]: string },
	finished = "Everything is plugged in. Time for a test call.",
	offline = "no signal",
	online = { Radio = "ON AIR", Phone = "READY" } :: { [string]: string },
}
local COLORS: { [string]: Color3 } = { Radio = Color3.fromHex("#4AA8FF"), Phone = Color3.fromHex("#FFB43B") }
local PLUG = 56
local FIELD_W, FIELD_H = 1200, 536
local TOP = 96
local PORT_X, PORT_W, PORT_H = 800, 352, 136
local SOCKET = 76 -- middle of the socket, from the left edge of the port
local HEX = Color3.fromHex
local WHITE, BLACK = HEX("#FFFFFF"), HEX("#050607")
local STEEL, STEEL_LOW = HEX("#EEF1F4"), HEX("#9AA3AE")

local Devices = {}
local box = UIKit.box

local function drawRoom(at: Frame)
	box(at, -900, -300, 3000, 1300, HEX("#8FA2B4"), { to = HEX("#5D6C7C") })
	-- a window to the flat country
	local window = box(
		at,
		430,
		-36,
		250,
		176,
		HEX("#A9DBF2"),
		{ to = HEX("#E8F4F4"), clip = true, stroke = HEX("#E8ECF0"), sw = 8 }
	)
	box(window, 0, 128, 250, 60, HEX("#8CC56A"), { to = HEX("#6DAA55") })
	box(window, 30, 34, 60, 16, WHITE, { rr = 0.5, t = 0.15 })
	box(window, 52, 24, 34, 26, WHITE, { rr = 0.5, t = 0.15 })
	box(window, 176, 66, 4, 64, WHITE)
	for i = 0, 2 do
		box(window, 178, 66, 4, 74, WHITE, { c = true, rot = i * 60 + 12, r = 2 })
	end
	box(at, 551, -36, 8, 176, HEX("#E8ECF0"), { z = 2 })
	UIKit.glow(at, 556, 80, 900, HEX("#FFF6DD"), 0.35, 2)
	-- skirting and floor
	box(at, -900, 500, 3000, 14, HEX("#E8ECF0"), { z = 2, to = HEX("#B9C1CB") })
	box(at, -900, 514, 3000, 600, HEX("#4B5663"), { z = 2, to = HEX("#2C343E") })
	-- shelf on the left
	box(at, 36, 24, 416, 500, BLACK, { r = 10, t = 0.72, z = 2 })
	box(at, 24, 8, 416, 508, HEX("#A8764A"), { r = 6, to = HEX("#8A5C36"), z = 3 })
	box(at, 40, 24, 384, 220, HEX("#5E3F26"), { to = HEX("#7A5434"), z = 4 })
	box(at, 40, 262, 384, 224, HEX("#5E3F26"), { to = HEX("#7A5434"), z = 4 })
	box(at, 24, 244, 416, 5, HEX("#D3A274"), { z = 5 })
	box(at, 24, 486, 416, 5, HEX("#D3A274"), { z = 5 })
end

-- 300 x 170. Returns the parts that come alive: display text and light.
local function drawRadio(at: Frame): (TextLabel, Frame)
	box(at, 150, 166, 290, 18, BLACK, { c = true, rr = 0.5, t = 0.5 })
	box(at, 250, -30, 7, 70, HEX("#2B3138"), { r = 3, to = HEX("#14181D") })
	box(at, 253, -32, 13, 13, HEX("#4B5460"), { c = true, rr = 0.5 })
	local case = box(at, 0, 24, 300, 140, HEX("#3A424D"), { r = 16, to = HEX("#1B2026"), z = 2 })
	box(case, 14, 3, 272, 2, WHITE, { t = 0.7 })
	for i = 0, 6 do
		box(case, 18, 26 + i * 13, 84, 5, HEX("#0D1013"), { r = 3 })
	end
	local screen = box(
		case,
		118,
		22,
		164,
		58,
		HEX("#0F2A20"),
		{ r = 8, to = HEX("#143A2B"), stroke = HEX("#5B6571"), sw = 2 }
	)
	local words = UIKit.label({
		Size = UDim2.fromScale(1, 1),
		TextSize = 26,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		Parent = screen,
	})
	box(
		case,
		142,
		110,
		40,
		40,
		HEX("#59636F"),
		{ c = true, rr = 0.5, to = HEX("#20262D"), stroke = HEX("#0D1013"), sw = 2 }
	)
	box(case, 142, 98, 4, 12, WHITE, { c = true, r = 2, z = 2 })
	for i = 0, 2 do
		box(case, 180 + i * 28, 101, 20, 18, HEX("#59636F"), { r = 4, to = HEX("#343C46") })
	end
	local light = box(case, 272, 110, 12, 12, HEX("#4B2A2A"), { c = true, rr = 0.5 })
	return words, light
end

local function drawPhone(at: Frame): (TextLabel, Frame)
	box(at, 150, 166, 290, 18, BLACK, { c = true, rr = 0.5, t = 0.5 })
	local case = box(at, 0, 30, 300, 134, HEX("#3A424D"), { r = 18, to = HEX("#1B2026"), z = 2 })
	box(case, 14, 3, 272, 2, WHITE, { t = 0.7 })
	-- the handset lies on the left
	box(case, 14, -10, 78, 150, BLACK, { r = 24, t = 0.6, z = 2 })
	box(case, 22, -18, 60, 156, HEX("#4B5460"), { r = 22, to = HEX("#20262D"), z = 3, dir = 0 })
	box(case, 30, -8, 44, 34, HEX("#2B3138"), { r = 14, z = 4 })
	box(case, 30, 92, 44, 34, HEX("#2B3138"), { r = 14, z = 4 })
	local screen = box(
		case,
		112,
		16,
		174,
		44,
		HEX("#0F2A20"),
		{ r = 8, to = HEX("#143A2B"), stroke = HEX("#5B6571"), sw = 2 }
	)
	local words = UIKit.label({
		Size = UDim2.fromScale(1, 1),
		TextSize = 24,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		Parent = screen,
	})
	for i = 0, 11 do
		box(case, 114 + i % 4 * 32, 72 + i // 4 * 18, 26, 13, HEX("#EEF1F4"), { r = 4, to = HEX("#AEB6C0") })
	end
	local light = box(case, 266, 98, 12, 12, HEX("#4B2A2A"), { c = true, rr = 0.5 })
	box(case, 256, 72, 22, 13, UIKit.colors.red, { r = 4 })
	return words, light
end

-- small picture on the port plate, 72 x 72
local function drawSign(at: Frame, id: string)
	local paint = COLORS[id]
	if paint then
		UIKit.icon(if id == "Radio" then "radio" else "phone", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(48, 48),
			color = paint,
			Parent = at,
		})
		return
	end
	box(at, 14, 26, 40, 34, STEEL, { r = 8, to = STEEL_LOW, dir = 0 })
	box(at, 50, 32, 14, 18, WHITE, { t = 1, r = 7, stroke = STEEL, sw = 4 })
	box(at, 34, 28, 34, 7, HEX("#4A2C18"), { c = true, rr = 0.5, z = 2 })
	for i, x in { 24, 34, 44 } do
		box(at, x, 14 + i % 2 * 3, 4, 14, WHITE, { c = true, rr = 0.5, rot = 14, t = 0.3 })
	end
end

function Devices.open(session: Session)
	local colors = UIKit.colors
	local connected: { [string]: boolean } = {}
	local waiting: string? = nil
	local finished = false
	local gui = session.root.Parent :: ScreenGui

	local dim = UIKit.dim(gui)
	dim.Parent = session.root
	local field = box(session.root, 0, 0, FIELD_W, FIELD_H, colors.white, { t = 1, name = "Field" })
	drawRoom(box(field, 0, 0, FIELD_W, FIELD_H, colors.white, { t = 1, z = 0 }))
	local top = UIKit.topBar(session.root, {
		title = TEXT.title,
		hint = TEXT.hint,
		leave = TEXT.leave,
		onLeave = session.close,
	})
	session.add(UIKit.onEscape(session.close))

	-- ports on the right, in a new order each time
	local generator = Random.new()
	local ports: { [string]: Frame } = {}
	local lights: { [string]: Frame } = {}
	local edges: { [string]: UIStroke } = {}
	local panel = box(field, PORT_X - 24, 8, PORT_W + 48, 508, HEX("#DDE2E7"), {
		r = 18,
		to = HEX("#A4ADB8"),
		z = 2,
		stroke = colors.white,
		st = 0.5,
	})
	box(field, PORT_X - 12, 22, PORT_W + 48, 508, BLACK, { r = 18, t = 0.72, z = 1 })
	for _, x in { 14, PORT_W + 34 } do
		for _, y in { 14, 494 } do
			box(panel, x, y, 12, 12, STEEL, { c = true, rr = 0.5, to = HEX("#7C848E") })
			box(panel, x, y, 9, 2, HEX("#4B525B"), { c = true, rot = x + y })
		end
	end
	local portOrder = TripLogic.shuffled({ "Radio", "Phone", "Coffee" }, function()
		return generator:NextNumber() * 0.999999
	end)
	for i, id in portOrder do
		local port = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			Position = UDim2.fromOffset(PORT_X, 32 + (i - 1) * (PORT_H + 26)),
			Size = UDim2.fromOffset(PORT_W, PORT_H),
			radius = 16,
			shade = 0.72,
			stroke = colors.white,
			strokeAlpha = 0.8,
			ZIndex = 3,
			Parent = field,
		})
		edges[id] = port:FindFirstChildOfClass("UIStroke") :: UIStroke
		local hole =
			box(port, SOCKET, PORT_H / 2, 92, 92, HEX("#59636F"), { c = true, r = 20, to = HEX("#343C46") })
		box(hole, 46, 46, 68, 68, HEX("#0D1013"), { c = true, r = 14, to = HEX("#1E242B") })
		for pin = 0, 3 do
			box(hole, 28 + pin * 12, 46, 5, 26, HEX("#C99B3F"), { c = true, r = 2 })
		end
		if id == "Coffee" then
			-- taken, for ever
			box(hole, 46, 46, 56, 50, STEEL, { c = true, r = 10, to = STEEL_LOW, z = 2 })
			box(hole, 46, 46, 22, 22, HEX("#6B4A2F"), { c = true, r = 7, z = 3 })
			local wire = box(hole, 46, 90, 12, 70, HEX("#6B4A2F"), { r = 5, c = true, z = 1 })
			wire.Visible = i < #portOrder
		end
		drawSign(box(port, 160, 32, 72, 72, colors.white, { t = 1 }), id)
		UIKit.label({
			Position = UDim2.fromOffset(238, 0),
			Size = UDim2.new(1, -246, 1, 0),
			Text = TEXT.ports[id],
			TextSize = 22,
			bold = true,
			Parent = port,
		})
		lights[id] =
			box(port, PORT_W - 20, 20, 12, 12, if id == "Coffee" then colors.green else HEX("#4B2A2A"), {
				c = true,
				rr = 0.5,
			})
		ports[id] = port
	end

	type Cable = {
		plug: Frame,
		draw: (number, number, number, number, number) -> (),
		start: Vector2,
		home: Vector2,
		at: Vector2,
		words: TextLabel,
		light: Frame,
		run: number,
	}
	local cables: { [string]: Cable } = {}

	-- positions inside the field, in design pixels
	local function toField(point: Vector2): Vector2
		return (point - field.AbsolutePosition) / UIKit.scaleOf(gui)
	end
	local function moveTo(cable: Cable, at: Vector2)
		cable.at = at
		cable.plug.Position = UDim2.fromOffset(at.X, at.Y)
		local far = (at - cable.start).Magnitude
		cable.draw(cable.start.X, cable.start.Y, at.X - 24, at.Y, math.clamp(150 - far * 0.16, 24, 120))
	end
	local function socketOf(id: string): Vector2
		local place = ports[id].Position
		return Vector2.new(place.X.Offset + SOCKET, place.Y.Offset + PORT_H / 2)
	end
	local function rest(id: string)
		local cable = cables[id]
		cable.run += 1
		local run = cable.run
		local goal = if connected[id] then socketOf(id) else cable.home
		local from = cable.at
		if UIKit.reducedMotion() or (goal - from).Magnitude < 2 then
			moveTo(cable, goal)
			return
		end
		local time = 0
		task.spawn(function()
			while cable.run == run and session.alive() and time < 0.25 do
				time += task.wait()
				local t = math.min(time / 0.25, 1)
				if cable.run == run and session.alive() then
					moveTo(cable, from:Lerp(goal, 1 - (1 - t) ^ 3))
				end
			end
		end)
	end
	local function mark(port: string?)
		for id, edge in edges do
			edge.Transparency = if id == port then 0 else 0.8
		end
	end
	local function portAt(point: Vector2): string?
		local rects: { [string]: TripLogic.Rect } = {}
		for portId, port in ports do
			local at, size = port.AbsolutePosition, port.AbsoluteSize
			rects[portId] = { x = at.X, y = at.Y, w = size.X, h = size.Y }
		end
		return TripLogic.hit(rects, point.X, point.Y, 24 * UIKit.scaleOf(gui))
	end
	local function drop(id: string, point: Vector2)
		mark(nil)
		local port = portAt(point)
		if not port then
			rest(id)
			return
		end
		waiting = id
		Store.send({ type = "ConnectDevice", device = id, port = port })
		if port ~= id then
			top.say(TEXT.wrong[port], colors.yellow)
			Bus.fire("Sound", "wrong")
			UIKit.shake(ports[port])
			rest(id)
		else
			moveTo(cables[id], socketOf(id))
		end
		session.after(5, function()
			if waiting == id then
				waiting = nil
				rest(id)
			end
		end)
	end

	for i, id in { "Radio", "Phone" } do
		local y = 46 + (i - 1) * 242
		local device = box(field, 78, y, 300, 170, colors.white, { t = 1, z = 6 })
		local words, light
		if id == "Radio" then
			words, light = drawRadio(device)
		else
			words, light = drawPhone(device)
		end
		words.Text = TEXT.offline
		words.TextColor3 = HEX("#4F7A68")
		local holder, draw = UIKit.cable(field, COLORS[id], 13, 7)
		holder.Name = "Wire"
		local plug = UIKit.panel({
			Name = "Plug",
			Active = true,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1, -- larger than the picture, easy to grab
			Size = UDim2.fromOffset(PLUG, PLUG),
			ZIndex = 8,
			Parent = field,
		})
		box(plug, 30, 36, 60, 44, BLACK, { c = true, r = 12, t = 0.7 })
		box(plug, 2, 28, 26, 26, COLORS[id], { c = true, r = 6, to = COLORS[id]:Lerp(BLACK, 0.4), z = 2 })
		box(plug, 30, 28, 48, 42, STEEL, { c = true, r = 10, to = STEEL_LOW, z = 3 })
		box(plug, 30, 28, 24, 24, COLORS[id], { c = true, r = 7, z = 4 })
		for pin = 0, 3 do
			box(plug, 56, 17 + pin * 7, 8, 3, HEX("#E5B95A"), { c = true, r = 1, z = 2 })
		end
		local start = Vector2.new(376, y + 116)
		cables[id] = {
			plug = plug,
			draw = draw,
			start = start,
			home = Vector2.new(580, y + 128),
			at = Vector2.new(580, y + 128),
			words = words,
			light = light,
			run = 0,
		}
		moveTo(cables[id], cables[id].home)
		local held = false
		session.add(UIKit.drag(plug, {
			began = session.guard(function(point: Vector2)
				held = not connected[id] and not waiting and not finished
				if held then
					Bus.fire("Sound", "click")
					cables[id].run += 1
					moveTo(cables[id], toField(point))
				end
			end),
			moved = session.guard(function(point: Vector2)
				if held then
					moveTo(cables[id], toField(point))
					mark(portAt(point))
				end
			end),
			ended = session.guard(function(point: Vector2)
				if held then
					held = false
					drop(id, point)
				end
			end),
		}))
	end

	session.layout(function(width, height)
		field.Position = UDim2.fromOffset(
			math.round((width - FIELD_W) / 2),
			math.round(TOP + math.max(height - TOP - FIELD_H, 0) / 2)
		)
	end)

	session.state(function(state: Types.State, effects: { Types.Effect })
		local trip = state.trip
		if not trip then
			session.close()
			return
		end
		connected = trip.devices
		for _, effect in effects do
			if effect.type == "DeviceConnected" then
				top.say(TEXT.connected[effect.device] or "", colors.green)
				Bus.fire("Sound", "plug")
				local at = socketOf(effect.device)
				UIKit.burst(field, at.X, at.Y, {
					count = 24,
					colors = { COLORS[effect.device] or colors.white, colors.white, colors.green },
					speed = 380,
					size = 9,
				})
			end
		end
		if #effects > 0 then
			waiting = nil
		end
		for id, cable in cables do
			local on = connected[id] == true
			cable.light.BackgroundColor3 = if on then colors.green else HEX("#4B2A2A")
			lights[id].BackgroundColor3 = cable.light.BackgroundColor3
			cable.words.Text = if on then TEXT.online[id] else TEXT.offline
			cable.words.TextColor3 = if on then colors.green else HEX("#4F7A68")
			if on or waiting ~= id then
				rest(id)
			end
		end
		if connected.Radio and connected.Phone and not finished then
			finished = true
			top.say(TEXT.finished, colors.green)
			Bus.fire("Sound", "done")
			session.after(1.8, session.close)
		end
	end)
end

return Devices
