--!strict
-- Desk Fit: the 45 second minigame of Communication Solutions. Opens on Bus "OpenDeskFit".
-- All rules live in shared/DeskFitLogic; this file draws the workbench and forwards the mouse.
-- One ScreenGui is made once and reused, everything inside it belongs to a session and dies with it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Bus = require(script.Parent.Bus)
local Store = require(script.Parent.Store)
local UIKit = require(script.Parent.UIKit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local Logic = require(Shared:WaitForChild("DeskFitLogic"))

local TEXT = {
	title = "Desk Fit",
	round = "Desk Fit: %s",
	choose = "Choose a desk. Your best result opens the next one.",
	leave = "Leave",
	best = "Best result",
	noBest = "No stars yet",
	start = "Start",
	level = "Level %d",
	pay = "Pays %s",
	locked = "Finish level %d first",
	starting = "Getting the parts ...",
	noStart = "The bench is not free yet. Try again.",
	timeOver = "Take your time. We help you with the rest.",
	perfect = "Perfect fit!",
	good = "Everything is connected!",
	wrong = "Not this port. Look at the plug.",
	noisy = "Not clean. Move the volume into the green zone.",
	voice = "Volume into the green zone, then hold TALK.",
	talk = "TALK",
	talkKey = "Space",
	tooQuiet = "Too quiet",
	tooLoud = "Too loud",
	clean = "Clean",
}
local LEVELS = {
	{ name = "First cables", info = "Three parts, three ports.", hint = "Drag each part to its port." },
	{
		name = "Moving plate",
		info = "Five parts. The plugs look similar and the ports move.",
		hint = "Count the pins, watch the clip.",
	},
	{
		name = "Noisy room",
		info = "Plug in, set the volume, test your voice.",
		hint = "Connect all parts, then test the voice.",
	},
}
local PART_NAMES: { [string]: string } = {
	Handset = "Handset",
	Headset = "Headset",
	Microphone = "Microphone",
	Speaker = "Speaker",
	FootSwitch = "Foot switch",
}
local PART_COLORS: { [string]: Color3 } = {
	Handset = Color3.fromHex("#5AB0FF"),
	Headset = Color3.fromHex("#FFC83D"),
	Microphone = Color3.fromHex("#FF8FA9"),
}

local HEADER = 96
local PLUG = 56
local WAVE_BARS = 21
local colors = UIKit.colors
local box = UIKit.box
local HEX = Color3.fromHex
local METAL, METAL_LOW = HEX("#EEF1F4"), HEX("#9AA3AE")
local PLATE, PLATE_LOW = HEX("#717B88"), HEX("#454E59")
local DEVICE, DEVICE_LOW = HEX("#333A44"), HEX("#14181D")
local WOOD, WOOD_LOW = HEX("#B98552"), HEX("#7C5430")
local MAT, MAT_LOW = HEX("#1F6B5C"), HEX("#154A41")

-- Numbers are 0..1 of the box: centre x, centre y, width, height, corner, rotation.
type Bit = { number }
local PART_ART: { [string]: { Bit } } = {
	Handset = {
		{ 0.5, 0.32, 0.84, 0.2, 0.5, 0 },
		{ 0.18, 0.54, 0.28, 0.42, 0.3, 0 },
		{ 0.82, 0.54, 0.28, 0.42, 0.3, 0 },
	},
	Headset = {
		{ 0.5, 0.14, 0.4, 0.1, 0.5, 0 },
		{ 0.24, 0.26, 0.34, 0.1, 0.5, -48 },
		{ 0.76, 0.26, 0.34, 0.1, 0.5, 48 },
		{ 0.15, 0.56, 0.22, 0.42, 0.4, 0 },
		{ 0.85, 0.56, 0.22, 0.42, 0.4, 0 },
		{ 0.68, 0.87, 0.4, 0.08, 0.5, -24 },
		{ 0.47, 0.94, 0.16, 0.12, 0.5, 0 },
	},
	Microphone = {
		{ 0.74, 0.17, 0.3, 0.3, 0.5, 0 },
		{ 0.58, 0.37, 0.3, 0.08, 0.5, -55 },
		{ 0.5, 0.64, 0.08, 0.36, 0.5, 0 },
		{ 0.5, 0.88, 0.66, 0.18, 0.4, 0 },
	},
	Speaker = {
		{ 0.24, 0.5, 0.08, 0.92, 0.5, 0 },
		{ 0.76, 0.5, 0.08, 0.92, 0.5, 0 },
		{ 0.5, 0.08, 0.58, 0.08, 0.5, 0 },
		{ 0.5, 0.92, 0.58, 0.08, 0.5, 0 },
		{ 0.5, 0.64, 0.36, 0.36, 0.5, 0 },
		{ 0.5, 0.28, 0.18, 0.18, 0.5, 0 },
	},
	FootSwitch = {
		{ 0.5, 0.82, 0.94, 0.16, 0.4, 0 },
		{ 0.48, 0.54, 0.84, 0.18, 0.4, -16 },
		{ 0.84, 0.66, 0.1, 0.24, 0.3, 0 },
	},
}
local CONTACTS: { Bit } = {
	{ 0.23, 0.5, 0.09, 0.44, 0, 0 },
	{ 0.41, 0.5, 0.09, 0.44, 0, 0 },
	{ 0.59, 0.5, 0.09, 0.44, 0, 0 },
	{ 0.77, 0.5, 0.09, 0.44, 0, 0 },
}
local PINS: { [string]: { Bit } } = {
	SquareTop = CONTACTS,
	SquareBottom = CONTACTS,
	Round2 = { { 0.29, 0.5, 0.19, 0.19, 0.5, 0 }, { 0.71, 0.5, 0.19, 0.19, 0.5, 0 } },
	Round3 = {
		{ 0.29, 0.36, 0.19, 0.19, 0.5, 0 },
		{ 0.71, 0.36, 0.19, 0.19, 0.5, 0 },
		{ 0.5, 0.74, 0.19, 0.19, 0.5, 0 },
	},
	Round5 = {
		{ 0.5, 0.2, 0.16, 0.16, 0.5, 0 },
		{ 0.21, 0.42, 0.16, 0.16, 0.5, 0 },
		{ 0.79, 0.42, 0.16, 0.16, 0.5, 0 },
		{ 0.32, 0.74, 0.16, 0.16, 0.5, 0 },
		{ 0.68, 0.74, 0.16, 0.16, 0.5, 0 },
	},
}

-- Drawing ------------------------------------------------------------------------------------

local function rect(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	radius: number?
): Frame
	return UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color,
		radius = radius or 0,
		Parent = parent,
	})
end

local function drawBits(parent: Instance, bits: { Bit }, color: Color3, flat: boolean?)
	for _, bit in bits do
		UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(bit[1], bit[2]),
			Size = UDim2.fromScale(bit[3], bit[4]),
			Rotation = bit[6],
			BackgroundColor3 = color,
			radius = 0,
			shade = if flat then nil else 0.62,
			Parent = parent,
		})
	end
	for i, frame in parent:GetChildren() do
		local bit = bits[i]
		if bit and bit[5] > 0 and frame:IsA("Frame") then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(bit[5], 0)
			corner.Parent = frame
		end
	end
end

local function drawArt(
	id: string,
	parent: Instance,
	x: number,
	y: number,
	size: number,
	color: Color3,
	flat: boolean?
)
	local at = box(parent, x, y, size, size, color, { c = true, t = 1 })
	drawBits(at, PART_ART[id], color, flat)
end

-- Plugs and ports share this, so a port always has exactly the outline of its plug.
local function drawConnector(
	shape: string,
	parent: Instance,
	x: number,
	y: number,
	fill: Color3,
	low: Color3,
	pins: Color3
): Frame
	local isRound = string.sub(shape, 1, 5) == "Round"
	if not isRound then
		local side = if shape == "SquareTop" then -1 else 1
		box(parent, x, y + side * PLUG * 0.52, PLUG * 0.42, PLUG * 0.26, fill, { c = true, r = 4, to = low })
	end
	local body =
		box(parent, x, y, PLUG, PLUG, fill, { c = true, r = if isRound then PLUG / 2 else 6, to = low })
	local face = box(body, PLUG / 2, PLUG / 2, PLUG, PLUG, fill, { c = true, t = 1 })
	drawBits(face, PINS[shape], pins, true)
	return body
end

-- The workbench of Com-Sol, in board units. It reaches far over the edges of the board.
local function drawBench(parent: Instance)
	local at = box(parent, 0, 0, 1000, 480, colors.white, { t = 1, z = 0, name = "Bench" })
	box(at, -900, -500, 2800, 652, HEX("#8894A3"), { to = HEX("#525D6B") })
	-- pegboard with tools on both sides of the device
	box(at, -600, -260, 2200, 384, HEX("#37414E"), { r = 8, to = HEX("#29313B") })
	for column = 0, 41 do
		for line = 0, 3 do
			if column < 16 or column > 34 or line == 0 then
				box(at, -266 + column * 30, 4 + line * 30, 5, 5, HEX("#1B2129"), { rr = 0.5 })
			end
		end
	end
	local function screwdriver(x: number, color: Color3, long: number)
		box(at, x, 20, 5, long, METAL, { to = METAL_LOW, z = 2 })
		box(at, x - 5, 20 + long, 15, 36, color, { r = 5, to = color:Lerp(colors.black, 0.4), z = 3 })
	end
	screwdriver(-24, colors.red, 32)
	screwdriver(4, colors.yellow, 24)
	screwdriver(28, HEX("#4AA8FF"), 38)
	for i, paint in { colors.red, HEX("#4AA8FF"), colors.yellow } do
		box(
			at,
			966 + (i - 1) * 6,
			34 + (i - 1) * 24,
			34,
			34,
			paint,
			{ c = true, t = 1, rr = 0.5, stroke = paint, sw = 7, z = 2 }
		)
	end
	UIKit.glow(at, 500, 0, 1500, HEX("#FFE9C4"), 0.4, 2)
	-- table top
	box(at, -900, 150, 2800, 900, WOOD, { to = WOOD_LOW, z = 3 })
	box(at, -900, 148, 2800, 5, HEX("#E3B582"), { z = 4 })
	for i = 0, 4 do
		box(at, -900, 222 + i * 74, 2800, 2, HEX("#6E4826"), { t = 0.55, z = 4 })
	end
	for i = 0, 13 do
		box(
			at,
			-380 + i * 137,
			168 + i * 97 % 330,
			60 + i * 31 % 70,
			2,
			HEX("#6E4826"),
			{ t = 0.7, r = 1, z = 4 }
		)
	end
	UIKit.glow(at, 500, 300, 1200, HEX("#FFE3B0"), 0.3, 4)
	-- cutting mat for the parts
	box(at, 24, 262, 952, 222, colors.black, { r = 14, t = 0.7, z = 5 })
	local mat = box(at, 20, 254, 960, 222, MAT, { r = 12, to = MAT_LOW, z = 6 })
	box(mat, 10, 10, 940, 202, MAT, { t = 1, r = 6, stroke = HEX("#7FC4B4"), st = 0.5 })
	for i = 1, 22 do
		box(mat, 10 + i * 41, 10, 1, 202, HEX("#7FC4B4"), { t = 0.82 })
	end
	for i = 1, 4 do
		box(mat, 10, 10 + i * 41, 940, 1, HEX("#7FC4B4"), { t = 0.82 })
	end
	-- a few loose screws and the coffee
	for _, spot in { { -60, 330 }, { -34, 372 }, { 1032, 420 }, { 1060, 398 } } do
		box(at, spot[1], spot[2], 13, 13, METAL, { c = true, rr = 0.5, to = METAL_LOW, z = 6 })
		box(at, spot[1], spot[2], 9, 2, HEX("#4B525B"), { c = true, rot = 32, z = 7 })
	end
	return at
end

-- Session ------------------------------------------------------------------------------------

type Session = {
	root: Frame,
	cleanup: { () -> () },
	finish: (() -> ())?, -- a played round that still has to be reported
	playing: boolean, -- the server has a round of ours that is not finished
	waiting: boolean,
}

local gui: ScreenGui
local width, height = 1280, 662
local relayout: (() -> ())? = nil
local session: Session? = nil
local random = Random.new()
local guards: { () -> () } = {} -- undone when the screen closes, whatever the page
local showLevels: (current: Session, message: string?) -> ()

-- Ends the current page: its connections, its layout function and everything it drew.
local function clearPage(current: Session)
	relayout = nil
	local list = current.cleanup
	current.cleanup = {}
	for _, fn in list do
		fn()
	end
	current.root:ClearAllChildren()
end

local function onClear(current: Session, connection: RBXScriptConnection)
	table.insert(current.cleanup, function()
		connection:Disconnect()
	end)
end

local function close()
	local current = session
	if not current then
		return
	end
	session = nil
	if current.finish then
		current.finish()
	end
	if current.playing then
		Store.send({ type = "CancelDeskFit" })
	end
	clearPage(current)
	current.root:Destroy()
	gui.Enabled = false
	Bus.fire("UiBusy", false)
	UIKit.holdStill("DeskFit", false)
	for _, fn in guards do
		fn()
	end
	table.clear(guards)
end

local function setLayout(fn: () -> ())
	relayout = fn
	fn()
end

local function header(current: Session, title: string, hint: string): UIKit.TopBar
	return UIKit.topBar(current.root, {
		title = title,
		hint = hint,
		leave = TEXT.leave,
		name = "Close",
		onLeave = close,
	})
end

local function drawStars(parent: Instance, x: number, y: number, size: number, stars: number)
	for i = 1, 3 do
		UIKit.icon("star", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, x + (i - 2) * (size + 4), 0, y),
			Size = UDim2.fromOffset(size, size),
			color = if i <= stars then colors.yellow else colors.line,
			Parent = parent,
		})
	end
end

-- Follows the mouse on one object. `began` may refuse the press.
type PointerHandlers = {
	began: (position: Vector2) -> boolean,
	moved: (position: Vector2) -> (),
	ended: (position: Vector2) -> (),
}
local function follow(current: Session, object: GuiObject, on: PointerHandlers)
	object.Active = true
	local held = false
	table.insert(
		current.cleanup,
		UIKit.drag(object, {
			began = function(position)
				held = on.began(position)
			end,
			moved = function(position)
				if held then
					on.moved(position)
				end
			end,
			ended = function(position)
				if held then
					held = false
					on.ended(position)
				end
			end,
		})
	)
end

-- Round --------------------------------------------------------------------------------------

type PartView = { frame: Frame, name: TextLabel, shadow: Frame, tween: Tween?, spin: Tween?, plug: UIScale }

local function showRound(current: Session, level: number)
	local root = current.root
	local confirmedAt = os.clock()
	local round = Logic.new(level, function()
		return random:NextNumber()
	end)
	-- the board is drawn first, the bar lies over it
	local holder = UIKit.panel({ BackgroundTransparency = 1, radius = 0, Parent = root })
	local top = header(current, string.format(TEXT.round, LEVELS[level].name), LEVELS[level].hint)
	local hint = top.hint
	hint.Size = UDim2.new(1, -420, 0, 24)
	local clockIcon = UIKit.icon("clock", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(1, -256, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		color = colors.muted,
		Parent = top.bar,
	})
	local clock = UIKit.label({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -164, 0.5, 0),
		Size = UDim2.fromOffset(56, 48),
		Text = tostring(Logic.ROUND_SECONDS),
		TextSize = 44,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = top.bar,
	})
	local timeLine = box(top.bar, 16, 69, 0, 3, colors.white, { r = 2, t = 0.35 })
	local hintRun = 0
	local hintText = LEVELS[level].hint
	local function say(text: string, color: Color3)
		hintRun += 1
		local run = hintRun
		hint.Text = text
		hint.TextColor3 = color
		task.delay(2.5, function()
			if run == hintRun and hint.Parent then
				hint.Text = hintText
				hint.TextColor3 = colors.muted
			end
		end)
	end

	-- The board is drawn in the units of DeskFitLogic and scaled as a whole.
	local board = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(Logic.BOARD_WIDTH, Logic.BOARD_HEIGHT),
		BackgroundTransparency = 1,
		radius = 0,
		Parent = holder,
	})
	local boardScale = Instance.new("UIScale")
	boardScale.Parent = board
	local function toBoard(position: Vector2): Vector2
		local unit = math.max(board.AbsoluteSize.X / Logic.BOARD_WIDTH, 0.001)
		return (position - board.AbsolutePosition) / unit
	end
	drawBench(board)

	-- Device: a dark console with two loudspeakers, a display and the plate with the ports.
	box(board, 500, 142, 800, 26, colors.black, { c = true, rr = 0.5, t = 0.6 })
	local device = box(board, 500, 66, 840, 138, DEVICE, { c = true, r = 26, to = DEVICE_LOW })
	box(device, 20, 3, 800, 3, colors.white, { r = 2, t = 0.7 })
	box(device, 0, 126, 840, 12, colors.black, { r = 6, t = 0.6 })
	for _, x in { 150, 850 } do
		box(board, x, 64, 104, 104, HEX("#4B5460"), { c = true, rr = 0.5, to = HEX("#12161A") })
		box(board, x, 64, 92, 92, HEX("#0D1013"), { c = true, rr = 0.5, to = HEX("#262C34") })
		for ring = 0, 3 do
			local count = math.max(ring * 6, 1)
			for i = 1, count do
				local angle = i / count * 2 * math.pi
				local dx, dy = math.cos(angle) * ring * 12, math.sin(angle) * ring * 12
				box(board, x + dx, 64 + dy, 6, 6, HEX("#5B6571"), { c = true, rr = 0.5 })
			end
		end
	end
	local screen = box(board, 500, 62, 524, 96, HEX("#0A1016"), {
		c = true,
		r = 12,
		to = HEX("#142130"),
		stroke = HEX("#5B6571"),
		sw = 2,
	})
	for i = 1, 3 do
		box(screen, 12, i * 24, 500, 1, HEX("#5AB0FF"), { t = 0.86 })
	end
	box(screen, 12, 5, 500, 2, colors.white, { t = 0.75, r = 1 })
	local bars: { Frame } = {}
	for i = 1, WAVE_BARS do
		bars[i] = rect(board, 500 + (i - (WAVE_BARS + 1) / 2) * 23, 60, 12, 4, colors.line, 4)
	end

	local plateWidth = #round.ports * (if #round.ports > 3 then 130 else 190) + 32
	box(
		board,
		500,
		180,
		plateWidth + 40 + Logic.PLATE_SWING * 2,
		16,
		HEX("#1B2026"),
		{ c = true, r = 8, to = HEX("#454E59") }
	)
	local plate = box(board, 500, 174, plateWidth, 104, PLATE, {
		c = true,
		r = 14,
		to = PLATE_LOW,
		stroke = HEX("#A8B2BE"),
		st = 0.4,
	})
	for _, x in { 13, plateWidth - 13 } do
		for _, y in { 13, 91 } do
			box(plate, x, y, 10, 10, METAL, { c = true, rr = 0.5, to = METAL_LOW })
			box(plate, x, y, 7, 2, HEX("#4B525B"), { c = true, rot = x + y })
		end
	end
	local portRings: { [string]: UIStroke } = {}
	local portLights: { [string]: Frame } = {}
	for _, port in round.ports do
		local x, y = port.baseX - 500 + plateWidth / 2, port.y - 174 + 52
		box(plate, x, y, PLUG + 18, PLUG + 18, HEX("#39414B"), { c = true, r = 18, to = HEX("#59636F") })
		drawConnector(port.shape, plate, x, y, HEX("#050607"), HEX("#1A1F25"), HEX("#B9C1CB"))
		local ring = rect(plate, x, y, PLUG + 26, PLUG + 26, colors.white, (PLUG + 26) / 2)
		ring.BackgroundTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = colors.white
		stroke.Enabled = false
		stroke.Parent = ring
		portRings[port.id] = stroke
		portLights[port.id] = box(
			plate,
			x + 46,
			y - 34,
			10,
			10,
			HEX("#2A3038"),
			{ c = true, rr = 0.5, stroke = HEX("#9AA3AE"), st = 0.5 }
		)
		-- Icon next to the port; from level 2 on it has no colour to help.
		local color = if level == 1 then PART_COLORS[port.id] or colors.white else colors.white
		drawArt(port.id, plate, x - 48, y - 28, 30, color, true)
	end

	local views: { [string]: PartView } = {}
	local dragged: Logic.Part? = nil
	local grab = Vector2.zero
	local pointer = Vector2.zero

	local function place(view: PartView, x: number, y: number)
		view.frame.Position = UDim2.fromOffset(x, y)
	end
	local function stopTweens(view: PartView)
		if view.tween then
			view.tween:Cancel()
			view.tween = nil
		end
		if view.spin then
			view.spin:Cancel()
			view.spin = nil
		end
		view.frame.Rotation = 0
	end
	local function goHome(part: Logic.Part, bounce: boolean)
		local view = views[part.id]
		view.frame.ZIndex = 5
		view.shadow.Visible = true
		view.tween = UIKit.tween(
			view.frame,
			if bounce then 0.45 else 0.2,
			{ Position = UDim2.fromOffset(part.homeX, part.homeY) },
			if bounce then Enum.EasingStyle.Back else Enum.EasingStyle.Quad
		)
		if bounce and not UIKit.reducedMotion() then
			view.frame.Rotation = 14
			view.spin = UIKit.tween(view.frame, 0.6, { Rotation = 0 }, Enum.EasingStyle.Elastic)
		end
	end

	local pointers: PointerHandlers = {
		began = function(position)
			local point = toBoard(position)
			for _, part in round.parts do
				local dx, dy = point.X - part.homeX, point.Y - part.homeY
				if not part.plugged and math.abs(dx) <= 70 and dy >= -50 and dy <= 140 then
					if round.phase ~= "Plug" then
						return false
					end
					local view = views[part.id]
					stopTweens(view)
					view.frame.ZIndex = 20
					view.shadow.Visible = false
					dragged = part
					pointer = position
					grab = Vector2.new(part.homeX, part.homeY) - point
					Bus.fire("Sound", "click")
					return true
				end
			end
			return false
		end,
		moved = function(position)
			pointer = position
		end,
		ended = function(position)
			local part = dragged
			dragged = nil
			if not part then
				return
			end
			local tip = toBoard(position) + grab
			local result = Logic.drop(round, part.id, tip.X, tip.Y, false)
			if result == "Plugged" then
				local view = views[part.id]
				view.frame.ZIndex = 4
				view.name.Visible = false
				view.plug.Scale = 1.25
				UIKit.tween(view.plug, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
				local light = portLights[part.id]
				light.BackgroundColor3 = colors.green
				local port = Logic.nearestPort(round, -999, -999, false)
				for _, one in round.ports do
					port = if one.id == part.id then one else port
				end
				if port then
					local x, y = Logic.portPosition(round, port)
					UIKit.burst(board, x, y, {
						count = 18,
						colors = { colors.white, colors.green, PART_COLORS[part.id] or colors.yellow },
						speed = 300,
						size = 8,
					})
				end
				Bus.fire("Sound", "plug")
				if round.phase == "Voice" then
					hintText = TEXT.voice
					say(TEXT.voice, colors.white)
				end
			else
				if result == "Wrong" then
					Bus.fire("Sound", "wrong")
					say(TEXT.wrong, colors.yellow)
					UIKit.shake(holder)
				end
				goHome(part, result == "Wrong")
			end
		end,
	}

	for _, part in round.parts do
		-- The frame hangs below its plug: the anchor is the tip, so finger and plug stay apart.
		local frame = UIKit.panel({
			Name = part.id,
			AnchorPoint = Vector2.new(0.5, 36 / 140),
			Position = UDim2.fromOffset(part.homeX, part.homeY),
			Size = UDim2.fromOffset(128, 140),
			BackgroundTransparency = 1,
			radius = 0,
			ZIndex = 5,
			Parent = board,
		})
		local color = PART_COLORS[part.id] or colors.white
		local shadow = box(
			board,
			part.homeX,
			part.homeY + 118,
			104,
			18,
			colors.black,
			{ c = true, rr = 0.5, t = 0.62, z = 4 }
		)
		box(frame, 64, 68, 12, 24, HEX("#262B32"), { c = true, r = 3 })
		box(frame, 64, 68, 4, 24, colors.white, { c = true, r = 2, t = 0.75 })
		drawArt(part.id, frame, 64, 106, 66, color)
		local head = rect(frame, 64, 36, PLUG, PLUG, METAL)
		head.BackgroundTransparency = 1
		drawConnector(part.shape, head, PLUG / 2, PLUG / 2, METAL, METAL_LOW, HEX("#14181D"))
		local plug = Instance.new("UIScale")
		plug.Parent = head
		local name = UIKit.label({
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = colors.ink,
			BackgroundTransparency = 0.35,
			Position = UDim2.fromOffset(part.homeX, Logic.BOARD_HEIGHT - 6),
			Size = UDim2.fromOffset(124, 24),
			Text = PART_NAMES[part.id],
			TextSize = 20,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = false,
			ZIndex = 4,
			bold = true,
			radius = 12,
			Parent = board,
		})
		views[part.id] = { frame = frame, name = name, shadow = shadow, plug = plug }
		follow(current, frame, pointers)
	end

	-- Voice test, takes the place of the empty tray.
	local voice = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(760, 104),
		BackgroundTransparency = 0.04,
		Visible = false,
		ZIndex = 10,
		radius = 24,
		shadow = 20,
		stroke = colors.white,
		strokeAlpha = 0.85,
		Parent = root,
	})
	UIKit.icon("speaker", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 24, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		color = colors.muted,
		Parent = voice,
	})
	local area = UIKit.panel({
		Name = "Volume",
		Position = UDim2.fromOffset(64, 0),
		Size = UDim2.new(1, -320, 1, 0),
		BackgroundTransparency = 1,
		radius = 0,
		Parent = voice,
	})
	local rail = UIKit.panel({
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 18, 0.5, 0),
		Size = UDim2.new(1, -36, 0, 12),
		BackgroundColor3 = colors.line,
		radius = 6,
		Parent = area,
	})
	local zone = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(Logic.ZONE_HALF * 2, 0, 0, 40),
		BackgroundColor3 = colors.green,
		BackgroundTransparency = 0.6,
		stroke = colors.green,
		radius = 12,
		Parent = rail,
	})
	local knob = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = colors.white,
		radius = 16,
		shade = 0.85,
		shadow = 8,
		ZIndex = 2,
		Parent = rail,
	})
	local talkButton = UIKit.panel({
		Name = "Talk",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -20, 0.5, 0),
		Size = UDim2.fromOffset(220, 64),
		BackgroundColor3 = colors.red,
		radius = 16,
		shade = 0.85,
		Parent = voice,
	})
	local talkFill = UIKit.panel({
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = colors.green,
		radius = 16,
		Parent = talkButton,
	})
	UIKit.label({
		Position = UDim2.fromOffset(24, 0),
		Size = UDim2.new(1, -108, 1, 0),
		Text = TEXT.talk,
		TextSize = 28,
		TextWrapped = false,
		ZIndex = 2,
		bold = true,
		Parent = talkButton,
	})
	UIKit.keycap(TEXT.talkKey, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(68, 32),
		ZIndex = 2,
		Parent = talkButton,
	})
	local waveText = UIKit.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(500, 90),
		Size = UDim2.fromOffset(300, 30),
		Text = "",
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		Parent = board,
	})

	local function volumeFrom(position: Vector2)
		local size = math.max(rail.AbsoluteSize.X, 1)
		Logic.setVolume(round, (position.X - rail.AbsolutePosition.X) / size)
	end
	follow(current, area, {
		began = function(position)
			volumeFrom(position)
			return true
		end,
		moved = volumeFrom,
		ended = function() end,
	})
	follow(current, talkButton, {
		began = function()
			Logic.setTalking(round, true)
			return round.talking
		end,
		moved = function() end,
		ended = function()
			Logic.setTalking(round, false)
		end,
	})
	for _, name in { "InputBegan", "InputEnded" } do
		onClear(
			current,
			(UserInputService :: any)[name]:Connect(function(input: InputObject)
				if input.KeyCode == Enum.KeyCode.Space then
					Logic.setTalking(round, name == "InputBegan")
				end
			end)
		)
	end

	setLayout(function()
		local free = Vector2.new(width - 16, height - HEADER - 8)
		local scale = math.min(free.X / Logic.BOARD_WIDTH, free.Y / Logic.BOARD_HEIGHT)
		local used = Logic.BOARD_HEIGHT * scale
		holder.Position = UDim2.fromOffset(8, HEADER + (free.Y - used) / 2)
		holder.Size = UDim2.fromOffset(free.X, used)
		boardScale.Scale = scale
		voice.Size = UDim2.fromOffset(math.min(width - 24, 760), 104)
		voice.Position = UDim2.new(0.5, 0, 0, HEADER + (free.Y + used) / 2 - 44)
	end)

	local function drawWave(now: number)
		local isVoice = round.phase == "Voice"
		local isClean = Logic.isClean(round)
		local still = UIKit.reducedMotion()
		for i, bar in bars do
			local size = 4
			if isVoice then
				local loud = 6 + 34 * round.volume
				if not round.talking then
					size = 4 + loud * 0.15
				elseif isClean then
					size = 4 + loud * (0.55 + 0.45 * math.sin(i * 0.7 - (if still then 0 else now * 7)))
				else
					local seed = if still then 0 else math.floor(now * 14)
					size = 4 + (loud + 8) * math.abs(math.noise(i * 1.7, seed * 0.37)) * 1.8
				end
			end
			bar.Size = UDim2.fromOffset(12, math.min(size, 56))
			bar.Position = UDim2.fromOffset(bar.Position.X.Offset, if isVoice then 48 else 60)
			bar.BackgroundColor3 = if not isVoice
				then HEX("#2F6FA8")
				elseif isClean then colors.green
				else colors.yellow
		end
		if isVoice then
			waveText.Text = if isClean
				then TEXT.clean
				elseif round.volume < round.zone then TEXT.tooQuiet
				else TEXT.tooLoud
			waveText.TextColor3 = if isClean then colors.green else colors.yellow
		else
			waveText.Text = ""
		end
	end

	local finished = false
	local function finishRound()
		finished = true
		-- From here on the result belongs to the player, closing would only throw it away.
		top.leave.Visible = false
		voice.Visible = false
		clock.Visible, clockIcon.Visible = false, false
		hintRun += 1
		hint.Text = ""
		local part = dragged
		dragged = nil
		if part then
			goHome(part, false)
		end
		local stars = Economy.deskFitStars(round.mistakes)
		local message = if round.timedOut
			then TEXT.timeOver
			elseif round.mistakes == 0 then TEXT.perfect
			else TEXT.good
		Bus.fire("Sound", if round.timedOut then "done" else "correct")
		local card = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, HEADER / 2),
			Size = UDim2.fromOffset(560, 184),
			radius = 28,
			shade = 0.8,
			shadow = 32,
			stroke = colors.white,
			strokeAlpha = 0.82,
			ZIndex = 40,
			Parent = root,
		})
		local pop = Instance.new("UIScale")
		pop.Scale = 0.8
		pop.Parent = card
		UIKit.tween(pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		drawStars(card, 0, 60, 60, stars)
		UIKit.label({
			Position = UDim2.fromOffset(24, 104),
			Size = UDim2.new(1, -48, 0, 60),
			Text = message,
			TextSize = 28,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = card,
		})
		if stars == 3 then
			UIKit.burst(
				card,
				280,
				60,
				{ count = 30, colors = { colors.yellow, colors.white, colors.green }, speed = 480, size = 10 }
			)
		end
		local wait = if round.timedOut then 2.4 else 1.4
		local readyAt = confirmedAt + Logic.MIN_SECONDS
		current.finish = function()
			if os.clock() >= readyAt then
				current.playing = false
				Store.send({ type = "FinishDeskFit", level = level, mistakes = math.min(round.mistakes, 20) })
			end
		end
		task.delay(math.max(wait, readyAt - os.clock()), function()
			if session == current then
				close()
			end
		end)
	end

	onClear(
		current,
		RunService.RenderStepped:Connect(function(dt)
			if finished then
				return
			end
			for _, event in Logic.step(round, dt) do
				if event == "Noisy" then
					Bus.fire("Sound", "wrong")
					say(TEXT.noisy, colors.yellow)
				end
			end
			plate.Position = UDim2.fromOffset(500 + round.plateOffset, 174)

			local target: Logic.Port? = nil
			local part = dragged
			if part and round.phase == "Plug" then
				local tip = toBoard(pointer) + grab
				target = Logic.nearestPort(round, tip.X, tip.Y, false)
				if target then
					-- Magnet: the plug leans to the port it would go into, right or wrong.
					local x, y = Logic.portPosition(round, target)
					tip = tip:Lerp(Vector2.new(x, y), 0.65)
				end
				place(views[part.id], tip.X, tip.Y)
			end
			for _, port in round.ports do
				portRings[port.id].Enabled = target == port
				local owner = Logic.part(round, port.id)
				if owner and owner.plugged then
					place(views[port.id], Logic.portPosition(round, port))
				end
			end

			clock.Text = tostring(math.ceil(round.timeLeft))
			timeLine.Size = UDim2.new(round.timeLeft / Logic.ROUND_SECONDS, -32, 0, 3)
			clock.TextColor3 = if round.timeLeft <= 10 then colors.yellow else colors.white
			voice.Visible = round.phase == "Voice"
			zone.Position = UDim2.fromScale(round.zone, 0.5)
			knob.Position = UDim2.fromScale(round.volume, 0.5)
			talkFill.Size = UDim2.fromScale(round.talkTime / Logic.TALK_SECONDS, 1)
			drawWave(os.clock())
			if round.phase == "Done" then
				finishRound()
			end
		end)
	)
end

-- Level choice -------------------------------------------------------------------------------

local function startLevel(current: Session, level: number)
	if current.waiting then
		return
	end
	current.waiting = true
	clearPage(current)
	header(current, TEXT.title, LEVELS[level].name)
	UIKit.label({
		Position = UDim2.fromOffset(16, HEADER),
		Size = UDim2.new(1, -32, 1, -HEADER * 2),
		Text = TEXT.starting,
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = current.root,
	})

	-- The clock starts when the server says yes. A round left over from before has another start time.
	local before = Store.get()
	local oldStart = if before then before.deskFitStartedAt else 0
	current.playing = true
	table.insert(
		current.cleanup,
		Store.subscribe(function(state)
			if
				session == current
				and current.waiting
				and state.deskFitPlaying == level
				and state.deskFitStartedAt ~= oldStart
			then
				current.waiting = false
				clearPage(current)
				showRound(current, level)
			end
		end)
	)
	Store.send({ type = "StartDeskFit", level = level })
	local timeout = task.delay(4, function()
		if session == current and current.waiting then
			current.waiting = false
			current.playing = false
			Store.send({ type = "CancelDeskFit" })
			showLevels(current, TEXT.noStart)
		end
	end)
	table.insert(current.cleanup, function()
		-- The timeout itself also gets here, and a thread cannot cancel itself.
		if coroutine.running() ~= timeout then
			task.cancel(timeout)
		end
	end)
end

-- The picture on a level card, 320 x 168
local function drawLevel(parent: Instance, level: number, open: boolean)
	local tint = ({ HEX("#2C7A6B"), HEX("#2C5E93"), HEX("#8A3A57") })[level]
	local at = box(parent, 0, 0, 320, 168, tint, { r = 20, to = tint:Lerp(colors.ink, 0.55), clip = true })
	UIKit.glow(at, 160, 84, 300, colors.white, 0.28)
	box(at, 160, 142, 236, 14, colors.black, { c = true, rr = 0.5, t = 0.6 })
	local device = box(at, 160, 84, 232, 84, DEVICE, { c = true, r = 16, to = DEVICE_LOW, z = 2 })
	box(device, 12, 2, 208, 2, colors.white, { t = 0.7 })
	for _, x in { 32, 200 } do
		box(device, x, 32, 38, 38, HEX("#0D1013"), { c = true, rr = 0.5, stroke = HEX("#4B5460"), sw = 2 })
		box(device, x, 32, 12, 12, HEX("#5B6571"), { c = true, rr = 0.5 })
	end
	box(device, 62, 12, 108, 40, HEX("#0A1016"), { r = 6, to = HEX("#142130") })
	for i = 1, 9 do
		local tall = if level == 3 then 8 + 22 * math.abs(math.sin(i * 1.1)) else 4
		box(
			device,
			116 + (i - 5) * 11,
			32,
			6,
			tall,
			if level == 3 then colors.green else HEX("#2F6FA8"),
			{ c = true, r = 3, z = 2 }
		)
	end
	local shift = if level == 2 then 16 else 0
	local plate = box(
		at,
		160 + shift,
		124,
		if level == 2 then 178 else 128,
		38,
		PLATE,
		{ c = true, r = 8, to = PLATE_LOW, z = 3 }
	)
	local count = if level == 2 then 5 else 3
	for i = 1, count do
		local x = (i - 0.5) / count * (if level == 2 then 178 else 128)
		box(plate, x, 19, 24, 24, HEX("#0D1013"), { c = true, r = if i % 2 == 0 then 12 else 4 })
		if i == 1 or level == 3 then
			box(
				plate,
				x,
				19,
				20,
				20,
				METAL,
				{ c = true, r = if i % 2 == 0 then 10 else 3, to = METAL_LOW, z = 2 }
			)
		end
	end
	if level == 2 then
		for _, side in { -1, 1 } do
			UIKit.icon(if side > 0 then "arrow" else "back", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(160 + shift + side * 108, 124),
				Size = UDim2.fromOffset(18, 18),
				ZIndex = 3,
				Parent = at,
			})
		end
	end
	if not open then
		box(at, 0, 0, 320, 168, colors.ink, { t = 0.3, r = 20, z = 8 })
		UIKit.icon("lock", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(160, 84),
			Size = UDim2.fromOffset(44, 44),
			ZIndex = 9,
			Parent = at,
		})
	end
end

function showLevels(current: Session, message: string?)
	clearPage(current)
	local root = current.root
	local scene = UIKit.panel({ BackgroundTransparency = 1, radius = 0, Parent = root })
	local sceneScale = Instance.new("UIScale")
	sceneScale.Parent = scene
	drawBench(scene)
	box(root, -400, -300, 3000, 2000, colors.ink, { t = 0.35 })
	local top = header(current, TEXT.title, message or TEXT.choose)
	if message then
		top.say(message, colors.yellow)
	end
	local state = Store.get()
	local unlocked = if state then state.deskFitLevel else 1
	local best = if state then state.deskFitStars else 0
	local laptop = if state then state.laptop else 0

	UIKit.label({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -276, 0.5, 0),
		Size = UDim2.fromOffset(140, 32),
		Text = if best > 0 then TEXT.best else TEXT.noBest,
		TextSize = 20,
		TextColor3 = colors.muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextWrapped = false,
		Parent = top.bar,
	})
	for i = 1, 3 do
		UIKit.icon("star", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -278 + i * 30, 0.5, 0),
			Size = UDim2.fromOffset(28, 28),
			color = if i <= best then colors.yellow else colors.line,
			Parent = top.bar,
		})
	end

	local CARD, TALL, SPACE = 352, 440, 24
	local cards: { Frame } = {}
	for level, info in LEVELS do
		local open = level <= unlocked
		local card = UIKit.panel({
			Size = UDim2.fromOffset(CARD, TALL),
			radius = 28,
			shade = 0.8,
			shadow = 24,
			stroke = colors.white,
			strokeAlpha = 0.85,
			Parent = root,
		})
		cards[level] = card
		local picture = box(card, 16, 16, 320, 168, colors.white, { t = 1 })
		drawLevel(picture, level, open)
		UIKit.label({
			Position = UDim2.fromOffset(24, 200),
			Size = UDim2.new(1, -48, 0, 24),
			Text = string.format(TEXT.level, level),
			TextSize = 20,
			TextColor3 = colors.muted,
			Parent = card,
		})
		UIKit.label({
			Position = UDim2.fromOffset(24, 224),
			Size = UDim2.new(1, -48, 0, 40),
			Text = info.name,
			TextSize = 34,
			TextColor3 = if open then colors.white else colors.muted,
			TextWrapped = false,
			bold = true,
			Parent = card,
		})
		UIKit.label({
			Position = UDim2.fromOffset(24, 268),
			Size = UDim2.new(1, -48, 0, 52),
			Text = info.info,
			TextSize = 22,
			TextColor3 = colors.muted,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = card,
		})
		if open then
			UIKit.icon("coin", {
				Position = UDim2.fromOffset(24, 328),
				Size = UDim2.fromOffset(24, 24),
				Parent = card,
			})
			UIKit.label({
				Position = UDim2.fromOffset(58, 324),
				Size = UDim2.new(1, -82, 0, 32),
				Text = string.format(TEXT.pay, UIKit.money(Economy.deskFitPay(level, laptop))),
				TextSize = 22,
				bold = true,
				Parent = card,
			})
			UIKit.button({
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 16, 1, -16),
				Size = UDim2.new(1, -32, 0, 56),
				Text = TEXT.start,
				kind = if level == unlocked then "primary" else "secondary",
				radius = 16,
				shade = 0.85,
				Parent = card,
			}, function()
				startLevel(current, level)
			end)
		else
			UIKit.label({
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = colors.ink,
				BackgroundTransparency = 0.3,
				Position = UDim2.new(0, 16, 1, -16),
				Size = UDim2.new(1, -32, 0, 56),
				Text = string.format(TEXT.locked, level - 1),
				TextSize = 22,
				TextColor3 = colors.muted,
				TextXAlignment = Enum.TextXAlignment.Center,
				radius = 16,
				Parent = card,
			})
		end
	end

	setLayout(function()
		sceneScale.Scale = 1.2
		scene.Position = UDim2.fromOffset(width / 2 - 600, HEADER)
		local left = (width - 3 * CARD - 2 * SPACE) / 2
		local y = HEADER + (height - HEADER - TALL) / 2
		for i, card in cards do
			card.Position = UDim2.fromOffset(left + (i - 1) * (CARD + SPACE), y)
		end
	end)
end

local function open()
	if session then
		return
	end
	local root = UIKit.panel({
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		radius = 0,
		Parent = gui,
	})
	local current: Session = { root = root, cleanup = {}, playing = false, waiting = false, finish = nil }
	session = current
	gui.Enabled = true
	Bus.fire("UiBusy", true)
	UIKit.holdStill("DeskFit", true)
	table.insert(guards, UIKit.onEscape(close))
	-- like in Trip.luau: death or a new character ends the screen
	local player = Players.LocalPlayer
	local removing = player.CharacterRemoving:Connect(close)
	table.insert(guards, function()
		removing:Disconnect()
	end)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local died = humanoid.Died:Connect(close)
		table.insert(guards, function()
			died:Disconnect()
		end)
	end
	showLevels(current)
end

local started = false
local function start()
	if started then
		return
	end
	started = true
	gui = UIKit.screen("DeskFit", 40)
	gui.Enabled = false
	UIKit.dim(gui).BackgroundTransparency = 0
	-- UIKit gives no way to stop onLayout, so it is connected once and asks the open page.
	UIKit.onLayout(gui, function(newWidth, newHeight)
		width, height = newWidth, newHeight
		if relayout then
			relayout()
		end
	end)
	Bus.on("OpenDeskFit", open)
end

return { start = start }
