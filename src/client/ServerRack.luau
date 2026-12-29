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
	patched = "%s is patched.",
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
local HEX = Color3.fromHex
local WHITE, BLACK = HEX("#FFFFFF"), HEX("#050607")
local METAL = HEX("#454E59")
local LED_OFF = HEX("#6B4A1E")
local TOP = 88 -- the bar with title and hint
local FIELD_W = 1000
local THICK = 11
local ANSWER_SECONDS = 5
local box = UIKit.box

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
	local screens = UIKit.panel(props)
	for i = 0, 5 do
		UIKit.panel({
			BackgroundColor3 = color,
			Position = UDim2.fromScale((i % 3) * 0.35, 0.16 + (i // 3) * 0.36),
			Size = UDim2.fromScale(0.3, 0.3),
			radius = 1,
			Parent = screens,
		})
	end
	return screens
end

-- A cable as a chain of short bars with a dark edge, so you can see which one lies on top.
local function newLine(parent: Instance, color: Color3): (Frame, ({ Point }) -> (), (Color3) -> ())
	local holder = Instance.new("Frame")
	holder.Name = "Line"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = parent
	local shadows: { Frame }, edges: { Frame }, cores: { Frame }, shines: { Frame } = {}, {}, {}, {}
	for i = 1, RackLogic.POINTS - 1 do
		shadows[i] = box(holder, 0, 0, 0, 0, BLACK, { c = true, rr = 0.5, z = 1, t = 0.75 })
		edges[i] = box(holder, 0, 0, 0, 0, color:Lerp(BLACK, 0.7), { c = true, rr = 0.5, z = 2 })
		cores[i] = box(holder, 0, 0, 0, 0, color, { c = true, rr = 0.5, z = 3 })
		shines[i] = box(holder, 0, 0, 0, 0, WHITE, { c = true, rr = 0.5, z = 4, t = 0.55 })
	end
	local function draw(points: { Point })
		for i, core in cores do
			local a, b = points[i], points[i + 1]
			local dx, dy = b.x - a.x, b.y - a.y
			local length = math.sqrt(dx * dx + dy * dy)
			local x, y = (a.x + b.x) / 2, (a.y + b.y) / 2
			local rotation = math.deg(math.atan2(dy, dx))
			-- the light comes from the upper left
			local nx, ny = if length > 0 then dy / length else 0, if length > 0 then -dx / length else 0
			if nx + ny > 0 then
				nx, ny = -nx, -ny
			end
			for _, bit in { core, edges[i], shadows[i], shines[i] } do
				bit.Rotation = rotation
			end
			core.Position, edges[i].Position = UDim2.fromOffset(x, y), UDim2.fromOffset(x, y)
			shadows[i].Position = UDim2.fromOffset(x + 5, y + 7)
			shines[i].Position = UDim2.fromOffset(x + nx * THICK * 0.22, y + ny * THICK * 0.22)
			core.Size = UDim2.fromOffset(length + THICK * 0.8, THICK)
			edges[i].Size = UDim2.fromOffset(length + THICK * 0.9, THICK + 4)
			shadows[i].Size = UDim2.fromOffset(length + THICK * 0.4, THICK + 2)
			shines[i].Size = UDim2.fromOffset(length + 1, 2)
		end
	end
	local function paint(new: Color3)
		for _, core in cores do
			core.BackgroundColor3 = new
		end
	end
	return holder, draw, paint
end

-- The room behind the rack: a cold aisle with racks on both sides. Returns the lights that blink.
local function drawRoom(at: Frame, floorY: number): { Frame }
	local blinking: { Frame } = {}
	box(at, -900, -400, 2800, 1000, HEX("#16202E"), { to = HEX("#2A3B52") })
	box(at, -900, floorY - 128, 2800, 900, HEX("#4A5C74"), { to = HEX("#1B2532"), z = 2 })
	box(at, -900, floorY - 130, 2800, 4, HEX("#7FA6D0"), { z = 3, t = 0.3 })
	-- floor tiles run to one point far behind the rack
	for i = -9, 9 do
		box(
			at,
			500 + i * 150,
			floorY + 60,
			2,
			520,
			HEX("#0F1620"),
			{ c = true, rot = -i * 8.5, z = 3, t = 0.35 }
		)
	end
	for i, y in { -98, -56, 4, 90 } do
		box(at, -900, floorY + y, 2800, 1 + i * 0.5, HEX("#0F1620"), { z = 3, t = 0.35 })
	end
	UIKit.glow(at, 500, 60, 1300, HEX("#6FA8E8"), 0.4, 3)
	for _, x in { 120, 700 } do
		box(at, x, -74, 180, 10, HEX("#EAF4FF"), { r = 5, z = 4 })
	end
	for _, side in { -1, 1 } do
		for depth = 0, 1 do
			local w, h = 190 - depth * 40, 560 - depth * 90
			local x = 500 + side * (720 - depth * 135) - w / 2
			local tower = box(at, x, floorY - h - 20 - depth * 70, w, h, HEX("#1A212B"), {
				r = 6,
				to = HEX("#0C1016"),
				z = 6 - depth,
				stroke = HEX("#3A4A5E"),
			})
			local count = 13 - depth * 2
			for i = 0, count - 1 do
				local slot =
					box(tower, 10, 12 + i * (h - 20) / count, w - 20, (h - 20) / count - 5, HEX("#28323F"), {
						r = 2,
						to = HEX("#161C25"),
					})
				for k = 0, 2 do
					local color = if (i * 3 + k * 5) % 7 == 0 then HEX("#FFC83D") else HEX("#3DD68C")
					local light = box(slot, 10 + k * 10, 10, 5, 5, color, { rr = 0.5 })
					if (i + k) % 2 == 0 then
						table.insert(blinking, light)
					end
				end
				box(slot, 48, 8, w - 84, 4, HEX("#0C1016"), { r = 2 })
			end
		end
	end
	return blinking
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
	local layout = RackLogic.layout(FIELD_W, 560)
	local held: string? = nil
	local waiting: string? = nil
	local waitRun = 0
	local finished = false

	-- Frame of the screen -----------------------------------------------------------------------

	UIKit.dim(gui).Parent = session.root
	local field = box(session.root, 0, 0, FIELD_W, 560, WHITE, { t = 1 }) -- keeps the name "Frame"
	local room = box(field, 0, 0, FIELD_W, 560, WHITE, { t = 1, z = 0, name = "Room" })
	local blinking = drawRoom(room, 540)
	local top = UIKit.topBar(session.root, {
		title = TEXT.title,
		hint = TEXT.start,
		leave = TEXT.leave,
		onLeave = session.close,
	})
	session.add(UIKit.onEscape(session.close))
	-- one dot for each cable
	local count = UIKit.label({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -176, 0.5, 0),
		Size = UDim2.fromOffset(120, 48),
		TextSize = 34,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = top.bar,
	})

	-- Rack --------------------------------------------------------------------------------------

	local rack = UIKit.panel({
		BackgroundColor3 = HEX("#12161C"),
		radius = 10,
		shadow = 28,
		stroke = HEX("#6F7D8E"),
		Parent = field,
	})
	-- the two posts with their screw holes
	for _, right in { false, true } do
		local post = box(rack, 0, 0, 22, 0, HEX("#59636F"), { r = 5, to = HEX("#343C46"), dir = 0 })
		post.AnchorPoint = Vector2.new(if right then 1 else 0, 0)
		post.Position = UDim2.new(if right then 1 else 0, if right then -3 else 3, 0, 3)
		post.Size = UDim2.new(0, 22, 1, -6)
		for i = 0, 7 do
			box(post, 11, 18 + i * 32, 6, 10, HEX("#12161C"), { c = true, r = 3 })
		end
	end
	local function led(parent: Instance): Frame
		return UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = LED_OFF,
			Size = UDim2.fromOffset(10, 10),
			radius = 5,
			Parent = parent,
		})
	end
	local function unit(text: string): Frame
		local case = UIKit.panel({ BackgroundColor3 = METAL, radius = 4, shade = 0.62, Parent = rack })
		local shine = box(case, 0, 0, 0, 1, WHITE, { t = 0.7 })
		shine.Size = UDim2.new(1, 0, 0, 1)
		UIKit.label({
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(0, 120, 1, 0),
			Text = text,
			TextColor3 = HEX("#C9D2DC"),
			TextSize = 20,
			TextWrapped = false,
			bold = true,
			Parent = case,
		})
		return case
	end
	local servers: { Frame } = {}
	local serverLeds: { Frame } = {}
	for i = 1, 4 do
		local case = unit(string.format(TEXT.server, i))
		-- drive bays
		for bay = 0, 7 do
			local drive = box(case, 0, 4, 0, 0, HEX("#1B2129"), { r = 3, to = HEX("#333B46") })
			drive.Position = UDim2.new(0.17 + bay * 0.088, 0, 0, 4)
			drive.Size = UDim2.new(0.08, 0, 1, -8)
			box(drive, 5, 5, 26, 3, HEX("#59636F"), { r = 1 })
			table.insert(blinking, box(drive, 6, 13, 4, 4, HEX("#4AA8FF"), { rr = 0.5 }))
		end
		for i_ = 0, 4 do
			local vent = box(case, 0, 6, 4, 0, HEX("#12161C"), { r = 2 })
			vent.Position = UDim2.new(1, -86 + i_ * 9, 0, 6)
			vent.Size = UDim2.new(0, 4, 1, -12)
		end
		local light = led(case)
		light.Position = UDim2.new(1, -18, 0.5, 0)
		servers[i], serverLeds[i] = case, light
	end
	local switch = unit(TEXT.switch)
	local patchPanel =
		UIKit.panel({ BackgroundColor3 = HEX("#6B7684"), radius = 4, shade = 0.7, Parent = rack })
	local bar = UIKit.panel({ BackgroundColor3 = HEX("#0C0F13"), radius = 4, Parent = rack })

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
			Position = UDim2.fromOffset(12, 5),
			Size = UDim2.fromOffset(18, 18),
			color = colors.white,
			Parent = cell,
		})
		UIKit.label({
			Position = UDim2.fromOffset(40, 2),
			Size = UDim2.new(1, -44, 0, 24),
			Text = names[id].name,
			TextSize = 22,
			TextWrapped = false,
			bold = true,
			Parent = cell,
		})
		local jack = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = BLACK,
			Size = UDim2.fromOffset(46, 34),
			radius = 5,
			stroke = HEX("#9AA3AE"),
			Parent = cell,
		})
		for pin = 0, 5 do
			box(jack, 10 + pin * 5, 5, 2, 9, HEX("#C99B3F"), { r = 1 })
		end
		local plug = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = COLORS[id],
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(34, 26),
			Visible = false,
			ZIndex = 2,
			radius = 4,
			shade = 0.65,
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
		-- the tag is larger than its picture, easy to grab
		local tag = UIKit.panel({
			Active = true,
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			radius = 0,
			Parent = field,
		})
		-- the clear plug with its gold contacts
		local plug = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = HEX("#E8F0F6"),
			Position = UDim2.new(0.5, 0, 0, -10),
			Size = UDim2.fromOffset(32, 26),
			radius = 4,
			shade = 0.72,
			Parent = tag,
		})
		for pin = 0, 5 do
			box(plug, 5 + pin * 4, 2, 2, 9, HEX("#D9A93F"), { r = 1 })
		end
		local card = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			Position = UDim2.fromOffset(0, 10),
			ZIndex = 2,
			radius = 10,
			shade = 0.8,
			stroke = COLORS[id],
			Parent = tag,
		})
		drawIcon(id, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromOffset(18, 18),
			color = COLORS[id],
			Parent = card,
		})
		UIKit.label({
			Position = UDim2.fromOffset(34, 0),
			Size = UDim2.new(1, -34, 1, 0),
			Text = names[id].name,
			TextSize = 22,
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
		local linked = 0
		for _, id in ids do
			local cable, port = cables[id], ports[id]
			local done = patched[id] == true
			local strand = cable.strand
			if done then
				linked += 1
			end
			cable.tag.Visible = not done
			cable.line.ZIndex = if done
				then 5
				elseif held == id then 40
				else 10 + (if strand then strand.layer else 0)
			cable.tag.ZIndex = if held == id then 41 else 30
			local free = #RackLogic.blockers(tangle, patched, id) == 0
			cable.border.Color = if free then COLORS[id] else colors.line
			cable.card.BackgroundColor3 = if free then colors.raised else colors.ink
			port.plug.Visible = done
			setLed(port.led, done)
			setLed(port.link, done)
		end
		for i, light in serverLeds do
			setLed(light, linked >= math.min(i + 1, #ids))
		end
		count.Text = string.format("%d / %d", linked, #ids)
	end
	local function arrange()
		local l = layout
		local inner = l.right - l.left
		rack.Size = UDim2.new(1, 0, 0, l.rackH)
		for i, case in servers do
			case.Visible = i <= l.servers
			case.Position = UDim2.fromOffset(l.left, l.serverY + (i - 1) * (l.unit + 2))
			case.Size = UDim2.fromOffset(inner, l.unit)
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
			port.led.Position = UDim2.new(0.5, 42, 0, y)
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
		local h = math.clamp(height - TOP - 24, 440, 620)
		field.Position = UDim2.fromOffset(math.round((width - FIELD_W) / 2), TOP + 8)
		field.Size = UDim2.fromOffset(FIELD_W, h)
		room.Position = UDim2.fromOffset(0, h - 540)
		layout = RackLogic.layout(FIELD_W, h)
		arrange()
	end)
	refresh()

	local blinkAt, seed = 0, 0
	session.frame(function(dt)
		blinkAt += dt
		if blinkAt > 0.14 and not UIKit.reducedMotion() then
			blinkAt = 0
			seed += 1
			-- a few lights at a time
			for i = seed % 9 + 1, #blinking, 9 do
				blinking[i].BackgroundTransparency = if blinking[i].BackgroundTransparency > 0.3
					then 0
					else 0.7
			end
		end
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
			top.say(string.format(TEXT.wrong, names[port].name), colors.yellow)
			UIKit.shake(ports[port].jack)
			Bus.fire("Sound", "wrong")
			goHome(id, true)
		end
		session.after(ANSWER_SECONDS, function()
			if waiting == id and waitRun == run then
				waiting = nil
				if port == id then
					top.say(TEXT.timeout, colors.yellow)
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
					top.say(string.format(TEXT.blocked, names[over[1].id].name), colors.yellow)
					Bus.fire("Sound", "locked")
					for _, strand in over do
						flash(strand.id)
					end
					goHome(id, true)
					return
				end
				held = id
				cable.animate = nil
				grab = Vector2.new(cable.x, cable.y) - toField(point)
				top.say(names[id].hint)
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
		local done = 0
		for _, id in ids do
			if trip.cables[id] then
				done += 1
				if not patched[id] then
					patched[id] = true
					tidyUp(id)
					top.say(string.format(TEXT.patched, names[id].name), colors.green)
					UIKit.burst(
						field,
						RackLogic.column(layout, table.find(portOrder, id) or 1, #portOrder),
						layout.jackY,
						{ count = 20, colors = { COLORS[id], WHITE, colors.green }, speed = 320, size = 8 }
					)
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
		if done == #ids and not finished then
			finished = true
			top.say(TEXT.finished, colors.green)
			Bus.fire("Sound", "done")
			session.after(2, session.close)
		end
	end)
end

return ServerRack
