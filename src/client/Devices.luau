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
	title = "Drag each plug to its port",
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
}
local COLORS: { [string]: Color3 } = { Radio = Color3.fromHex("#4AA8FF"), Phone = Color3.fromHex("#FFB43B") }
local ICONS: { [string]: string } = { Radio = "radio", Phone = "phone", Coffee = "warning" }
local PLUG = 56

local Devices = {}

function Devices.open(session: Session)
	local colors = UIKit.colors
	local connected: { [string]: boolean } = {}
	local waiting: string? = nil
	local finished = false

	local dim = UIKit.dim(session.root.Parent :: ScreenGui)
	dim.Parent = session.root
	local panel = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Active = true,
		Parent = session.root,
	})
	session.layout(function(width, height)
		panel.Size = UDim2.fromOffset(math.min(width - 24, 620), math.min(height - 12, 330))
	end)
	UIKit.label({
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -120, 0, 48),
		Text = TEXT.title,
		TextSize = 22,
		bold = true,
		Parent = panel,
	})
	UIKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(84, 48),
		Text = TEXT.leave,
		TextSize = 16,
		kind = "secondary",
		Parent = panel,
	}, session.close)
	local status = UIKit.label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -4),
		Size = UDim2.new(1, -32, 0, 40),
		TextColor3 = colors.muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = panel,
	})
	local field = Instance.new("Frame")
	field.BackgroundTransparency = 1
	field.Position = UDim2.fromOffset(16, 60)
	field.Size = UDim2.new(1, -32, 1, -106)
	field.Parent = panel

	-- ports on the right, in a new order each time
	local generator = Random.new()
	local ports: { [string]: Frame } = {}
	local portOrder = TripLogic.shuffled({ "Radio", "Phone", "Coffee" }, function()
		return generator:NextNumber() * 0.999999
	end)
	for i, id in portOrder do
		local port = UIKit.panel({
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = colors.cardSoft,
			Position = UDim2.new(1, 0, (i - 1) / 3, 3),
			Size = UDim2.new(0, 230, 1 / 3, -6),
			stroke = colors.line,
			Parent = field,
		})
		UIKit.panel({
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = colors.black,
			Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromOffset(36, 28),
			radius = 6,
			Parent = port,
		})
		UIKit.icon(ICONS[id], {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 58, 0.5, 0),
			color = COLORS[id] or colors.muted,
			Parent = port,
		})
		UIKit.label({
			Position = UDim2.fromOffset(90, 0),
			Size = UDim2.new(1, -96, 1, 0),
			Text = TEXT.ports[id],
			TextSize = 16,
			bold = true,
			Parent = port,
		})
		ports[id] = port
	end

	type Cable = { plug: Frame, wire: Frame, start: Vector2, home: Vector2 }
	local cables: { [string]: Cable } = {}
	local gui = session.root.Parent :: ScreenGui

	-- positions inside the field, in design pixels
	local function toField(point: Vector2): Vector2
		return (point - field.AbsolutePosition) / UIKit.scaleOf(gui)
	end
	local function moveTo(cable: Cable, at: Vector2)
		cable.plug.Position = UDim2.fromOffset(at.X, at.Y)
		local line = at - cable.start
		local middle = cable.start + line / 2
		cable.wire.Position = UDim2.fromOffset(middle.X, middle.Y)
		cable.wire.Size = UDim2.fromOffset(math.max(line.Magnitude, 1), 8)
		cable.wire.Rotation = math.deg(math.atan2(line.Y, line.X))
	end
	local function socketOf(id: string): Vector2
		local port = ports[id]
		return toField(port.AbsolutePosition + Vector2.new(0, port.AbsoluteSize.Y / 2)) + Vector2.new(28, 0)
	end
	local function rest(id: string)
		moveTo(cables[id], if connected[id] then socketOf(id) else cables[id].home)
	end
	local function drop(id: string, point: Vector2)
		local rects: { [string]: TripLogic.Rect } = {}
		for portId, port in ports do
			local at, size = port.AbsolutePosition, port.AbsoluteSize
			rects[portId] = { x = at.X, y = at.Y, w = size.X, h = size.Y }
		end
		local port = TripLogic.hit(rects, point.X, point.Y, 24 * UIKit.scaleOf(gui))
		if not port then
			rest(id)
			return
		end
		waiting = id
		Store.send({ type = "ConnectDevice", device = id, port = port })
		if port ~= id then
			status.Text = TEXT.wrong[port]
			Bus.fire("Sound", "wrong")
			UIKit.shake(ports[port])
			rest(id)
		end
		session.after(5, function()
			if waiting == id then
				waiting = nil
				rest(id)
			end
		end)
	end

	for i, id in { "Radio", "Phone" } do
		local y = (i - 0.5) / 2
		local device = UIKit.panel({
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = colors.cardSoft,
			Position = UDim2.fromScale(0, y),
			Size = UDim2.fromOffset(112, 64),
			ZIndex = 2,
			Parent = field,
		})
		UIKit.icon(ICONS[id], {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0),
			color = COLORS[id],
			Parent = device,
		})
		UIKit.label({
			Position = UDim2.fromOffset(42, 0),
			Size = UDim2.new(1, -46, 1, 0),
			Text = TEXT.devices[id],
			bold = true,
			Parent = device,
		})
		local wire = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = COLORS[id],
			radius = 4,
			ZIndex = 3,
			Parent = field,
		})
		local plug = UIKit.panel({
			Active = true,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1, -- larger than the picture, easy to grab with a finger
			Size = UDim2.fromOffset(PLUG, PLUG),
			ZIndex = 4,
			Parent = field,
		})
		local head = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = colors.white,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(36, 24),
			radius = 5,
			Parent = plug,
		})
		UIKit.panel({
			BackgroundColor3 = COLORS[id],
			Size = UDim2.new(0, 12, 1, 0),
			radius = 5,
			Parent = head,
		})
		cables[id] = { plug = plug, wire = wire, start = Vector2.zero, home = Vector2.zero }
		local held = false
		session.add(UIKit.drag(plug, {
			began = session.guard(function(point: Vector2)
				held = not connected[id] and not waiting and not finished
				if held then
					Bus.fire("Sound", "click")
					moveTo(cables[id], toField(point))
				end
			end),
			moved = session.guard(function(point: Vector2)
				if held then
					moveTo(cables[id], toField(point))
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

	local function arrange()
		local size = field.AbsoluteSize / UIKit.scaleOf(gui)
		for i, id in { "Radio", "Phone" } do
			local y = (i - 0.5) / 2 * size.Y
			cables[id].start = Vector2.new(108, y)
			cables[id].home = Vector2.new(168, y)
			rest(id)
		end
	end
	session.layout(function()
		-- AbsoluteSize of the children follows one step later
		task.defer(session.guard(arrange))
	end)

	session.state(function(state, effects)
		local trip = state.trip
		if not trip then
			session.close()
			return
		end
		connected = trip.devices
		for _, effect in effects do
			if effect.type == "DeviceConnected" then
				status.Text = TEXT.connected[effect.device] or ""
				Bus.fire("Sound", "plug")
			end
		end
		if #effects > 0 then
			waiting = nil
		end
		arrange()
		if connected.Radio and connected.Phone and not finished then
			finished = true
			status.Text = TEXT.finished
			Bus.fire("Sound", "done")
			session.after(1.8, session.close)
		end
	end)
end

return Devices
