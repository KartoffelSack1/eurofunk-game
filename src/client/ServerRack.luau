--!strict
--[[
The technical room: patching the server rack. ServerRack.open(session), session comes from Trip.luau.
Five labelled cables lie in a tangle on the floor. Only a cable with nothing on top of it can be pulled out.
Pull it up and drop it on the port with the same name. The rules and all curves are in RackLogic.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RackLogic = require(Shared:WaitForChild("RackLogic"))
local Steps = require(Shared:WaitForChild("Steps"))
local Text = require(Shared:WaitForChild("Text"))
local TripLogic = require(Shared:WaitForChild("TripLogic"))
local Types = require(Shared:WaitForChild("Types"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

type Session = TripLogic.Session
type Point = RackLogic.Point

local TEXT = {
	title = "Patch the server rack",
	start = "Pull out a cable that lies on top. Same name, same port.",
	leave = "Leave",
	blocked = "%s lies on top of it. Pull that one first.",
	wrong = "That is the %s port. It politely gives your cable back.",
	timeout = "The rack did not answer. Try that cable again.",
	finished = "All lights green, all cables tidy. The goblin would cry a little.",
	server = "SERVER %d",
	switch = "SWITCH",
}
local COLORS: { [string]: Color3 } = {
	Uplink = Color3.fromHex("#B48CFF"),
	Desk = Color3.fromHex("#FF8A5C"),
	Radio = Color3.fromHex("#4AA8FF"),
	Phone = Color3.fromHex("#FFB43B"),
	VideoWall = Color3.fromHex("#FF6FB1"),
}
local METAL = Color3.fromHex("#2E343C")
local LED_OFF = Color3.fromHex("#6B5A2A")
local HEADER = 60
local THICK = 7
local ANSWER_SECONDS = 5

local ServerRack = {}

local names = Text.cables :: { [string]: { name: string, hint: string } }

local function drawIcon(id: string, props: { [string]: any }): Frame
	if id == "Uplink" then
		props.Rotation = -90
		return UIKit.icon("arrow", props)
	elseif id ~= "VideoWall" then
		return UIKit.icon(if id == "Desk" then "laptop" elseif id == "Radio" then "radio" else "phone", props)
	end
	-- six small screens
	local color = props.color
	props.color = nil
	props.BackgroundTransparency = 1
	props.radius = 0
	local box = UIKit.panel(props)
	for i = 0, 5 do
		UIKit.panel({
			BackgroundColor3 = color,
			Position = UDim2.fromScale((i % 3) * 0.35, 0.16 + (i // 3) * 0.36),
			Size = UDim2.fromScale(0.3, 0.3),
			radius = 1,
			Parent = box,
		})
	end
	return box
end

-- A cable as a chain of short bars with a dark edge, so you can see which one lies on top.
local function newLine(parent: Instance, color: Color3): (Frame, ({ Point }) -> (), (Color3) -> ())
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = parent
	local edges: { Frame }, cores: { Frame } = {}, {}
	for i = 1, RackLogic.POINTS - 1 do
		local function bar(barColor: Color3, layer: number): Frame
			return UIKit.panel({
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = barColor,
				ZIndex = layer,
				radius = 6,
				Parent = holder,
			})
		end
		edges[i], cores[i] = bar(UIKit.colors.black, 1), bar(color, 2)
	end
	local function draw(points: { Point })
		for i, core in cores do
			local a, b = points[i], points[i + 1]
			local dx, dy = b.x - a.x, b.y - a.y
			local length = math.sqrt(dx * dx + dy * dy)
			local position = UDim2.fromOffset((a.x + b.x) / 2, (a.y + b.y) / 2)
			local rotation = math.deg(math.atan2(dy, dx))
			core.Position, edges[i].Position = position, position
			core.Rotation, edges[i].Rotation = rotation, rotation
			core.Size = UDim2.fromOffset(length + THICK * 0.7, THICK)
			edges[i].Size = UDim2.fromOffset(length + THICK * 0.7, THICK + 4)
		end
	end
	local function paint(new: Color3)
		for _, core in cores do
			core.BackgroundColor3 = new
		end
	end
	return holder, draw, paint
end

type Cable = {
	strand: RackLogic.Strand?, -- nil when it was patched before the screen opened
	line: Frame,
	draw: ({ Point }) -> (),
	paint: (Color3) -> (),
	tag: Frame,
	card: Frame,
	border: UIStroke,
	points: { Point }, -- as drawn now
	x: number, -- top centre of the tag
	y: number,
	animate: ((dt: number) -> boolean)?, -- true = finished
	flash: number, -- number of the last flash
}
type Port = { cell: Frame, border: UIStroke, jack: Frame, plug: Frame, led: Frame, link: Frame }

function ServerRack.open(session: Session)
	local colors = UIKit.colors
	local gui = session.root.Parent :: ScreenGui
	local generator = Random.new()
	local function random(): number
		return generator:NextNumber() * 0.999999
	end
	local ids = (Steps.cables :: any) :: { string }
	local patched: { [string]: boolean } = {}
	local first = Store.get()
	if first and first.trip then
		patched = table.clone(first.trip.cables)
	end
	local loose: { string } = {}
	for _, id in ids do
		if not patched[id] then
			table.insert(loose, id)
		end
	end
	local tangle = RackLogic.deal(loose, random)
	local portOrder = RackLogic.ports(random)
	local layout = RackLogic.layout(620, 236)
	local held: string? = nil
	local waiting: string? = nil
	local waitRun = 0
	local finished = false

	-- Frame of the screen -----------------------------------------------------------------------

	UIKit.dim(gui).Parent = session.root
	local panel = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Active = true,
		Parent = session.root,
	})
	UIKit.label({
		Position = UDim2.fromOffset(14, 2),
		Size = UDim2.new(1, -120, 0, 22),
		Text = TEXT.title,
		bold = true,
		Parent = panel,
	})
	local status = UIKit.label({
		Position = UDim2.fromOffset(14, 24),
		Size = UDim2.new(1, -120, 0, 35),
		Text = TEXT.start,
		TextColor3 = colors.muted,
		TextSize = 16,
		LineHeight = 0.9,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = panel,
	})
	UIKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 2),
		Size = UDim2.fromOffset(84, 48),
		Text = TEXT.leave,
		TextSize = 16,
		kind = "secondary",
		Parent = panel,
	}, session.close)
	local field = Instance.new("Frame")
	field.BackgroundTransparency = 1
	field.Position = UDim2.fromOffset(6, HEADER)
	field.Size = UDim2.new(1, -12, 1, -HEADER - 2)
	field.Parent = panel

	-- Rack --------------------------------------------------------------------------------------

	local rack =
		UIKit.panel({ BackgroundColor3 = colors.black, radius = 6, stroke = colors.line, Parent = field })
	local function led(parent: Instance): Frame
		return UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = LED_OFF,
			Size = UDim2.fromOffset(8, 8),
			radius = 4,
			Parent = parent,
		})
	end
	local function unit(text: string): Frame
		local box = UIKit.panel({ BackgroundColor3 = METAL, radius = 3, Parent = rack })
		UIKit.label({
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(0, 100, 1, 0),
			Text = text,
			TextColor3 = colors.muted,
			TextSize = 16,
			TextWrapped = false,
			Parent = box,
		})
		return box
	end
	local servers: { Frame } = {}
	local serverLeds: { Frame } = {}
	for i = 1, 4 do
		local box = unit(string.format(TEXT.server, i))
		-- drive bays
		for bay = 0, 5 do
			UIKit.panel({
				BackgroundColor3 = colors.card,
				Position = UDim2.new(0.3 + bay * 0.1, 0, 0, 4),
				Size = UDim2.new(0.09, 0, 1, -8),
				radius = 2,
				Parent = box,
			})
		end
		local light = led(box)
		light.Position = UDim2.new(1, -14, 0.5, 0)
		servers[i], serverLeds[i] = box, light
	end
	local switch = unit(TEXT.switch)
	local patchPanel = UIKit.panel({ BackgroundColor3 = METAL, radius = 3, Parent = rack })
	local bar = UIKit.panel({ BackgroundColor3 = colors.card, radius = 3, Parent = rack })

	local ports: { [string]: Port } = {}
	for i, id in portOrder do
		local cell = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			Position = UDim2.new((i - 1) / #portOrder, 2, 0, 1),
			Size = UDim2.new(1 / #portOrder, -4, 1, -2),
			radius = 4,
			stroke = colors.line,
			Parent = patchPanel,
		})
		drawIcon(id, {
			Position = UDim2.fromOffset(5, 3),
			Size = UDim2.fromOffset(18, 18),
			color = colors.white,
			Parent = cell,
		})
		UIKit.label({
			Position = UDim2.fromOffset(28, 0),
			Size = UDim2.new(1, -28, 0, 22),
			Text = names[id].name,
			TextSize = 16,
			TextWrapped = false,
			bold = true,
			Parent = cell,
		})
		local jack = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = colors.black,
			Size = UDim2.fromOffset(32, 22),
			radius = 3,
			stroke = colors.grey,
			Parent = cell,
		})
		local plug = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = COLORS[id],
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(24, 16),
			Visible = false,
			ZIndex = 2,
			radius = 3,
			Parent = jack,
		})
		local link = led(switch)
		link.Position = UDim2.new((i - 0.5) / #portOrder, 30, 0.5, 0)
		ports[id] = {
			cell = cell,
			border = cell:FindFirstChildOfClass("UIStroke") :: UIStroke,
			jack = jack,
			plug = plug,
			led = led(cell),
			link = link,
		}
	end

	-- Cables ------------------------------------------------------------------------------------

	local cables: { [string]: Cable } = {}
	for _, id in ids do
		local line, draw, paint = newLine(field, COLORS[id])
		-- the tag is larger than its picture, easy to grab with a finger
		local tag = UIKit.panel({
			Active = true,
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			radius = 0,
			Parent = field,
		})
		UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = COLORS[id],
			Position = UDim2.new(0.5, 0, 0, 0),
			Size = UDim2.fromOffset(24, 16),
			radius = 3,
			Parent = tag,
		})
		local card = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			Position = UDim2.fromOffset(0, 10),
			ZIndex = 2,
			radius = 6,
			stroke = COLORS[id],
			Parent = tag,
		})
		drawIcon(id, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 5, 0.5, 0),
			Size = UDim2.fromOffset(18, 18),
			color = COLORS[id],
			Parent = card,
		})
		UIKit.label({
			Position = UDim2.fromOffset(28, 0),
			Size = UDim2.new(1, -28, 1, 0),
			Text = names[id].name,
			TextSize = 16,
			TextWrapped = false,
			bold = true,
			Parent = card,
		})
		local border = card:FindFirstChildOfClass("UIStroke") :: UIStroke
		border.Thickness = 2
		cables[id] = {
			line = line,
			draw = draw,
			paint = paint,
			tag = tag,
			card = card,
			border = border,
			points = {},
			x = 0,
			y = 0,
			flash = 0,
		}
	end
	for _, strand in tangle do
		cables[strand.id].strand = strand
	end

	local function slotX(slot: number): number
		return RackLogic.column(layout, slot, math.max(#tangle, 1))
	end
	local function show(cable: Cable, points: { Point })
		cable.points = points
		cable.draw(points)
	end
	-- moves the plug, the cable follows
	local function moveTo(cable: Cable, x: number, y: number)
		cable.x, cable.y = x, y
		cable.tag.Position = UDim2.fromOffset(x, y - 10)
		local strand = cable.strand
		if strand then
			show(cable, RackLogic.loose(slotX(strand.floor), layout.floorY, x, y + layout.tagH - 2))
		end
	end
	local function tidyPoints(id: string): { Point }
		return RackLogic.tidy(layout, table.find(portOrder, id) or 1, #portOrder)
	end
	local function goHome(id: string, wobbles: boolean)
		local cable = cables[id]
		local strand = cable.strand
		if not strand then
			return
		end
		local fromX: number, fromY: number, time = cable.x, cable.y, 0
		if UIKit.reducedMotion() then
			cable.animate = nil
			moveTo(cable, slotX(strand.plug), layout.tagY)
			return
		end
		cable.animate = function(dt: number): boolean
			time += dt
			local p, wobble = RackLogic.pop(time / (if wobbles then 0.55 else 0.22))
			local toX = slotX(strand.plug)
			moveTo(
				cable,
				fromX + (toX - fromX) * p + (if wobbles then wobble else 0),
				fromY + (layout.tagY - fromY) * p
			)
			return p >= 1
		end
	end
	-- green = this link is up
	local function setLed(light: Frame, on: boolean)
		light.BackgroundColor3 = if on then colors.green else LED_OFF
	end
	-- layers, lights and which plugs look free
	local function refresh()
		local count = 0
		for _, id in ids do
			local cable, port = cables[id], ports[id]
			local done = patched[id] == true
			local strand = cable.strand
			if done then
				count += 1
			end
			cable.tag.Visible = not done
			cable.line.ZIndex = if done
				then 5
				elseif held == id then 40
				else 10 + (if strand then strand.layer else 0)
			cable.tag.ZIndex = if held == id then 41 else 30
			local free = #RackLogic.blockers(tangle, patched, id) == 0
			cable.border.Color = if free then COLORS[id] else colors.line
			cable.card.BackgroundColor3 = if free then colors.cardSoft else colors.card
			port.plug.Visible = done
			setLed(port.led, done)
			setLed(port.link, done)
		end
		for i, light in serverLeds do
			setLed(light, count >= math.min(i + 1, #ids))
		end
	end
	local function arrange()
		local l = layout
		local inner = l.right - l.left
		rack.Size = UDim2.new(1, 0, 0, l.rackH)
		for i, box in servers do
			box.Visible = i <= l.servers
			box.Position = UDim2.fromOffset(l.left, l.serverY + (i - 1) * (l.unit + 2))
			box.Size = UDim2.fromOffset(inner, l.unit)
		end
		switch.Position = UDim2.fromOffset(l.left, l.switchY)
		switch.Size = UDim2.fromOffset(inner, l.unit)
		patchPanel.Position = UDim2.fromOffset(l.left, l.panelY)
		patchPanel.Size = UDim2.fromOffset(inner, l.panelH)
		bar.Position = UDim2.fromOffset(l.left, l.barY)
		bar.Size = UDim2.fromOffset(inner, l.rackH - l.barY - 2)
		for _, port in ports do
			local y = l.jackY - l.panelY - 1
			port.jack.Position = UDim2.new(0.5, 0, 0, y)
			port.led.Position = UDim2.new(0.5, 30, 0, y)
		end
		for _, id in ids do
			local cable = cables[id]
			cable.tag.Size = UDim2.fromOffset(l.tagW, math.max(l.tagH + 20, RackLogic.TOUCH))
			cable.card.Size = UDim2.new(1, 0, 0, l.tagH)
			if patched[id] then
				cable.animate = nil
				show(cable, tidyPoints(id))
			elseif held ~= id and waiting ~= id and cable.strand then
				cable.animate = nil
				moveTo(cable, slotX(cable.strand.plug), l.tagY)
			end
		end
	end
	session.layout(function(width, height)
		local w, h = math.min(width - 8, 868), math.min(height - 4, 600)
		panel.Size = UDim2.fromOffset(w, h)
		layout = RackLogic.layout(w - 12, h - HEADER - 2)
		arrange()
	end)
	refresh()

	session.frame(function(dt)
		for _, cable in cables do
			local animate = cable.animate
			if animate and animate(dt) and cable.animate == animate then
				cable.animate = nil
			end
		end
	end)

	-- Playing -----------------------------------------------------------------------------------

	local function toField(point: Vector2): Vector2
		return (point - field.AbsolutePosition) / UIKit.scaleOf(gui)
	end
	local function portAt(x: number, y: number): string?
		local rects: { [string]: TripLogic.Rect } = {}
		local cellW = (layout.right - layout.left) / #portOrder
		for i, id in portOrder do
			-- a patched port is full
			if not patched[id] then
				rects[id] = {
					x = layout.left + (i - 1) * cellW,
					y = layout.panelY,
					w = cellW,
					h = layout.panelH,
				}
			end
		end
		return TripLogic.hit(rects, x, y, 14)
	end
	local function mark(target: string?)
		for id, port in ports do
			port.border.Color = if id == target then colors.white else colors.line
		end
	end
	local function flash(id: string)
		local cable = cables[id]
		cable.flash += 1
		local run = cable.flash
		cable.paint(colors.white)
		session.after(0.6, function()
			if cable.flash == run then
				cable.paint(COLORS[id])
			end
		end)
	end
	local function drop(id: string)
		local cable = cables[id]
		local port = portAt(cable.x, cable.y)
		if not port then
			goHome(id, false)
			return
		end
		waiting = id
		waitRun += 1
		local run = waitRun
		moveTo(cable, RackLogic.column(layout, table.find(portOrder, port) or 1, #portOrder), layout.jackY)
		Store.send({ type = "PatchCable", cable = id, port = port })
		if port ~= id then
			status.Text = string.format(TEXT.wrong, names[port].name)
			Bus.fire("Sound", "wrong")
			goHome(id, true)
		end
		session.after(ANSWER_SECONDS, function()
			if waiting == id and waitRun == run then
				waiting = nil
				if port == id then
					status.Text = TEXT.timeout
					goHome(id, false)
				end
			end
		end)
	end

	for _, id in ids do
		local cable = cables[id]
		local grab = Vector2.zero
		session.add(UIKit.drag(cable.tag, {
			began = session.guard(function(point: Vector2)
				if held or waiting or finished or patched[id] or not cable.strand then
					return
				end
				local over = RackLogic.blockers(tangle, patched, id)
				if #over > 0 then
					status.Text = string.format(TEXT.blocked, names[over[1].id].name)
					Bus.fire("Sound", "locked")
					for _, strand in over do
						flash(strand.id)
					end
					goHome(id, true)
					return
				end
				held = id
				cable.animate = nil
				-- on touch the plug sits above the finger, so its name stays readable
				grab = Vector2.new(cable.x, cable.y) - toField(point)
				if UIKit.isTouch() then
					grab -= Vector2.new(0, 30)
				end
				status.Text = names[id].hint
				Bus.fire("Sound", "click")
				refresh()
			end),
			moved = session.guard(function(point: Vector2)
				if held == id then
					local at = toField(point) + grab
					local half = layout.tagW / 2
					moveTo(
						cable,
						math.clamp(at.X, half, math.max(layout.right + layout.left - half, half)),
						math.clamp(at.Y, 0, layout.floorY - layout.tagH)
					)
					mark(portAt(cable.x, cable.y))
				end
			end),
			ended = session.guard(function()
				if held == id then
					held = nil
					mark(nil)
					drop(id)
					refresh()
				end
			end),
		}))
	end

	local function tidyUp(id: string)
		local cable = cables[id]
		if held == id then
			held = nil
			mark(nil)
		end
		local from, time = cable.points, 0
		if #from == 0 or UIKit.reducedMotion() then
			cable.animate = nil
			show(cable, tidyPoints(id))
			return
		end
		cable.animate = function(dt: number): boolean
			time = math.min(time + dt / 0.4, 1)
			show(cable, RackLogic.blend(from, tidyPoints(id), 1 - (1 - time) ^ 3))
			return time >= 1
		end
	end

	session.state(function(state: Types.State, effects: { Types.Effect })
		local trip = state.trip
		if not trip then
			session.close()
			return
		end
		local count = 0
		for _, id in ids do
			if trip.cables[id] then
				count += 1
				if not patched[id] then
					patched[id] = true
					tidyUp(id)
					status.Text = string.format("%s: %d / %d", names[id].name, count, #ids)
					Bus.fire("Sound", "plug")
				end
				if waiting == id then
					waiting = nil
				end
			end
		end
		for _, effect in effects do
			if effect.type == "Mistake" and effect.what == "Cable" then
				waiting = nil
			end
		end
		refresh()
		if count == #ids and not finished then
			finished = true
			status.Text = TEXT.finished
			Bus.fire("Sound", "done")
			session.after(2, session.close)
		end
	end)
end

return ServerRack
