--!strict
-- Desk Fit: the 45 second minigame of Communication Solutions. Opens on Bus "OpenDeskFit".
-- All rules live in shared/DeskFitLogic; this file draws a round and forwards mouse and touch.
-- One ScreenGui is made once and reused, everything inside it belongs to a session and dies with it.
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

local HEADER = 48
local PLUG = 56
local WAVE_BARS = 21
local colors = UIKit.colors
local METAL = Color3.fromHex("#D5DAE0")
local PLATE = Color3.fromHex("#4A525D")
local DEVICE = Color3.fromHex("#1E2329")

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

local function drawBits(parent: Instance, bits: { Bit }, color: Color3)
	for _, bit in bits do
		local frame = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(bit[1], bit[2]),
			Size = UDim2.fromScale(bit[3], bit[4]),
			Rotation = bit[6],
			BackgroundColor3 = color,
			radius = 0,
			Parent = parent,
		})
		if bit[5] > 0 then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(bit[5], 0)
			corner.Parent = frame
		end
	end
end

local function drawArt(id: string, parent: Instance, x: number, y: number, size: number, color: Color3)
	local box = rect(parent, x, y, size, size, color)
	box.BackgroundTransparency = 1
	drawBits(box, PART_ART[id], color)
end

-- Plugs and ports share this, so a port always has exactly the outline of its plug.
local function drawConnector(
	shape: string,
	parent: Instance,
	x: number,
	y: number,
	fill: Color3,
	pins: Color3
): Frame
	local isRound = string.sub(shape, 1, 5) == "Round"
	if not isRound then
		local side = if shape == "SquareTop" then -1 else 1
		rect(parent, x, y + side * PLUG * 0.52, PLUG * 0.42, PLUG * 0.26, fill, 4)
	end
	local body = rect(parent, x, y, PLUG, PLUG, fill, if isRound then PLUG / 2 else 6)
	drawBits(body, PINS[shape], pins)
	return body
end

-- Session ------------------------------------------------------------------------------------

type Session = {
	root: Frame,
	cleanup: { () -> () },
	playing: boolean, -- the server has a round of ours that is not finished
	waiting: boolean,
}

local gui: ScreenGui
local width, height = 640, 302
local relayout: (() -> ())? = nil
local session: Session? = nil
local random = Random.new()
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
	if current.playing then
		Store.send({ type = "CancelDeskFit" })
	end
	clearPage(current)
	current.root:Destroy()
	gui.Enabled = false
	Bus.fire("UiBusy", false)
end

local function setLayout(fn: () -> ())
	relayout = fn
	fn()
end

local function header(current: Session, title: string): TextButton
	UIKit.label({
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.fromOffset(150, HEADER),
		Text = title,
		TextSize = UIKit.sizes.title,
		bold = true,
		Parent = current.root,
	})
	local button = UIKit.button({
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, -4), -- 56 high on touch, centred on the header
		Size = UDim2.fromOffset(56, 56),
		BackgroundTransparency = 1,
		kind = "ghost",
		ZIndex = 30,
		Parent = current.root,
	}, close)
	UIKit.icon("close", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(20, 20),
		Parent = button,
	})
	return button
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

-- Pointer ------------------------------------------------------------------------------------

type PointerHandlers = {
	began: (position: Vector2, touch: boolean) -> boolean, -- false refuses the press
	moved: (position: Vector2) -> (),
	ended: (position: Vector2, cancelled: boolean) -> (),
}

-- Follows one finger or the mouse. UIKit.drag is not enough here: when the mouse button is let go
-- outside the window no InputEnded comes, so the state of the pointer is also checked every frame.
local function follow(current: Session, on: PointerHandlers): (GuiObject) -> ()
	local active: InputObject? = nil
	local touch = false
	local last = Vector2.zero
	local lostFrames = 0

	local function finish(cancelled: boolean)
		if active then
			active = nil
			on.ended(last, cancelled)
		end
	end
	local function at(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y)
	end

	onClear(
		current,
		UserInputService.InputChanged:Connect(function(input)
			if
				active
				and (
					input == active
					or (not touch and input.UserInputType == Enum.UserInputType.MouseMovement)
				)
			then
				last = at(input)
				on.moved(last)
			end
		end)
	)
	onClear(
		current,
		UserInputService.InputEnded:Connect(function(input)
			if
				active
				and (
					input == active
					or (not touch and input.UserInputType == Enum.UserInputType.MouseButton1)
				)
			then
				last = at(input)
				finish(input.UserInputState == Enum.UserInputState.Cancel)
			end
		end)
	)
	onClear(
		current,
		UserInputService.WindowFocusReleased:Connect(function()
			finish(true)
		end)
	)
	onClear(
		current,
		RunService.RenderStepped:Connect(function()
			local input = active
			if not input then
				return
			end
			local held: boolean
			if touch then
				held = input.UserInputState ~= Enum.UserInputState.End
					and input.UserInputState ~= Enum.UserInputState.Cancel
			else
				held = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
			end
			-- Wait one more frame, a normal InputEnded may still be on its way.
			lostFrames = if held then 0 else lostFrames + 1
			if lostFrames >= 2 then
				finish(true)
			end
		end)
	)

	return function(object: GuiObject)
		object.Active = true
		onClear(
			current,
			object.InputBegan:Connect(function(input)
				local isTouch = input.UserInputType == Enum.UserInputType.Touch
				if
					active -- a second finger never takes over
					or input.UserInputState ~= Enum.UserInputState.Begin
					or not (isTouch or input.UserInputType == Enum.UserInputType.MouseButton1)
				then
					return
				end
				touch = isTouch
				last = at(input)
				lostFrames = 0
				if on.began(last, isTouch) then
					active = input
				end
			end)
		)
	end
end

-- Round --------------------------------------------------------------------------------------

type PartView = { frame: Frame, name: TextLabel, tween: Tween?, spin: Tween?, plug: UIScale }

local function showRound(current: Session, level: number)
	local root = current.root
	local confirmedAt = os.clock()
	local round = Logic.new(level, function()
		return random:NextNumber()
	end)
	local closeButton = header(current, TEXT.title)

	local hint = UIKit.label({
		Position = UDim2.fromOffset(166, 0),
		Size = UDim2.new(1, -312, 0, HEADER),
		Text = LEVELS[level].hint,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = root,
	})
	local clock = UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -76, 0, 0),
		Size = UDim2.fromOffset(64, HEADER),
		Text = tostring(Logic.ROUND_SECONDS),
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = root,
	})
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
				hint.TextColor3 = colors.white
			end
		end)
	end

	-- The board is drawn in the units of DeskFitLogic and scaled as a whole.
	local holder = UIKit.panel({ BackgroundTransparency = 1, radius = 0, Parent = root })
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

	-- Device: a dark wedge, its two loudspeakers and the plate with the ports.
	local device = rect(board, 500, 64, 900, 128, DEVICE, 22)
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(Color3.fromHex("#FFFFFF"), Color3.fromHex("#8C949E"))
	shade.Parent = device
	rect(board, 500, 6, 820, 8, PLATE, 4)
	for _, x in { 140, 860 } do
		rect(board, x, 60, 96, 96, colors.black, 48)
		rect(board, x, 60, 84, 84, DEVICE, 42)
		for ring = 0, 2 do
			local count = math.max(ring * 6, 1)
			for i = 1, count do
				local angle = i / count * 2 * math.pi
				rect(board, x + math.cos(angle) * ring * 15, 60 + math.sin(angle) * ring * 15, 7, 7, PLATE, 4)
			end
		end
	end
	rect(board, 500, 60, 520, 88, colors.black, 10)
	local bars: { Frame } = {}
	for i = 1, WAVE_BARS do
		bars[i] = rect(board, 500 + (i - (WAVE_BARS + 1) / 2) * 23, 60, 10, 4, colors.line, 4)
	end

	local plateWidth = #round.ports * (if #round.ports > 3 then 130 else 190) + 20
	local plate = rect(board, 500, 174, plateWidth, 104, PLATE, 12)
	local portRings: { [string]: UIStroke } = {}
	for _, port in round.ports do
		local x, y = port.baseX - 500 + plateWidth / 2, port.y - 174 + 52
		drawConnector(port.shape, plate, x, y, colors.black, colors.grey)
		local ring = rect(plate, x, y, PLUG + 26, PLUG + 26, colors.white, (PLUG + 26) / 2)
		ring.BackgroundTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = colors.white
		stroke.Enabled = false
		stroke.Parent = ring
		portRings[port.id] = stroke
		-- Icon next to the port; from level 2 on it has no colour to help.
		local color = if level == 1 then PART_COLORS[port.id] or colors.white else colors.white
		drawArt(port.id, plate, x - 47, y - 30, 30, color)
	end

	local views: { [string]: PartView } = {}
	local dragged: Logic.Part? = nil
	local dragTouch = false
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

	local follower = follow(current, {
		began = function(position, touch)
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
					dragged = part
					dragTouch = touch
					pointer = position
					grab = Vector2.new(part.homeX, part.homeY) - point
					return true
				end
			end
			return false
		end,
		moved = function(position)
			pointer = position
		end,
		ended = function(position, cancelled)
			local part = dragged
			dragged = nil
			if not part then
				return
			end
			local tip = toBoard(position) + grab
			local result: Logic.DropResult = "Missed"
			if not cancelled then
				result = Logic.drop(round, part.id, tip.X, tip.Y, dragTouch)
			end
			if result == "Plugged" then
				local view = views[part.id]
				view.frame.ZIndex = 4
				view.name.Visible = false
				view.plug.Scale = 1.25
				UIKit.tween(view.plug, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
				Bus.fire("Sound", "plug")
				if round.phase == "Voice" then
					hintText = TEXT.voice
					say(TEXT.voice, colors.white)
				end
			else
				if result == "Wrong" then
					Bus.fire("Sound", "wrong")
					say(TEXT.wrong, colors.yellow)
				end
				goHome(part, result == "Wrong")
			end
		end,
	})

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
		rect(frame, 64, 66, 10, 20, color, 3)
		drawArt(part.id, frame, 64, 104, 60, color)
		local head = rect(frame, 64, 36, PLUG, PLUG, METAL)
		head.BackgroundTransparency = 1
		drawConnector(part.shape, head, PLUG / 2, PLUG / 2, METAL, colors.black)
		local plug = Instance.new("UIScale")
		plug.Parent = head
		local name = UIKit.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(part.homeX, Logic.BOARD_HEIGHT),
			Size = UDim2.fromOffset(188, 32),
			Text = PART_NAMES[part.id],
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = false,
			Parent = board,
		})
		views[part.id] = { frame = frame, name = name, plug = plug }
		follower(frame)
	end

	-- Voice test, takes the place of the empty tray.
	local voice = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(600, 72),
		BackgroundColor3 = colors.cardSoft,
		Visible = false,
		ZIndex = 10,
		Parent = root,
	})
	local area = UIKit.panel({
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -176, 1, 0),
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
		BackgroundTransparency = 0.45,
		stroke = colors.green,
		radius = 8,
		Parent = rail,
	})
	local knob = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = colors.white,
		stroke = colors.black,
		radius = 16,
		Parent = rail,
	})
	local talkButton = UIKit.panel({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(152, 56),
		BackgroundColor3 = colors.red,
		ClipsDescendants = true,
		Parent = voice,
	})
	local talkFill = UIKit.panel({
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = colors.redDark,
		Parent = talkButton,
	})
	UIKit.label({
		Size = UDim2.fromScale(1, 1),
		Text = TEXT.talk,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
		bold = true,
		Parent = talkButton,
	})
	local waveText = UIKit.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(500, 90),
		Size = UDim2.fromOffset(300, 30),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		Parent = board,
	})

	local function volumeFrom(position: Vector2)
		local size = math.max(rail.AbsoluteSize.X, 1)
		Logic.setVolume(round, (position.X - rail.AbsolutePosition.X) / size)
	end
	-- Slider and TALK have their own pointers, so two fingers can work together.
	follow(current, {
		began = function(position)
			volumeFrom(position)
			return true
		end,
		moved = volumeFrom,
		ended = function() end,
	})(area)
	follow(current, {
		began = function()
			Logic.setTalking(round, true)
			return round.talking
		end,
		moved = function() end,
		ended = function()
			Logic.setTalking(round, false)
		end,
	})(talkButton)

	setLayout(function()
		local free = Vector2.new(width - 16, height - HEADER - 8)
		local scale = math.min(free.X / Logic.BOARD_WIDTH, free.Y / Logic.BOARD_HEIGHT)
		local used = Logic.BOARD_HEIGHT * scale
		holder.Position = UDim2.fromOffset(8, HEADER + (free.Y - used) / 2)
		holder.Size = UDim2.fromOffset(free.X, used)
		boardScale.Scale = scale
		voice.Size = UDim2.fromOffset(math.min(width - 24, 640), 72)
		voice.Position = UDim2.new(0.5, 0, 0, HEADER + (free.Y + used) / 2)
		-- Text on the board keeps its real size of 16 when the board shrinks.
		waveText.TextSize = math.min(16 / scale, 100)
		for _, view in views do
			view.name.TextSize = math.min(16 / scale, 100)
		end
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
			bar.Size = UDim2.fromOffset(10, math.min(size, 52))
			bar.Position = UDim2.fromOffset(bar.Position.X.Offset, if isVoice then 46 else 60)
			bar.BackgroundColor3 = if not isVoice
				then colors.line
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
		closeButton.Visible = false
		voice.Visible = false
		clock.Visible = false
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
			Position = UDim2.fromScale(0.5, 0.56),
			Size = UDim2.new(0.9, 0, 0, 128),
			stroke = colors.line,
			ZIndex = 40,
			Parent = root,
		})
		local limit = Instance.new("UISizeConstraint")
		limit.MaxSize = Vector2.new(440, 128)
		limit.Parent = card
		local pop = Instance.new("UIScale")
		pop.Scale = 0.8
		pop.Parent = card
		UIKit.tween(pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		drawStars(card, 0, 36, 32, stars)
		UIKit.label({
			Position = UDim2.fromOffset(12, 60),
			Size = UDim2.new(1, -24, 0, 56),
			Text = message,
			TextSize = 20,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = card,
		})
		local wait = if round.timedOut then 2.4 else 1.4
		task.delay(math.max(wait, Logic.MIN_SECONDS - (os.clock() - confirmedAt)), function()
			if session == current then
				current.playing = false
				Store.send({ type = "FinishDeskFit", level = level, mistakes = math.min(round.mistakes, 20) })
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
				target = Logic.nearestPort(round, tip.X, tip.Y, dragTouch)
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
	header(current, TEXT.title)
	UIKit.label({
		Position = UDim2.fromOffset(16, HEADER),
		Size = UDim2.new(1, -32, 1, -HEADER * 2),
		Text = TEXT.starting,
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

function showLevels(current: Session, message: string?)
	clearPage(current)
	local root = current.root
	header(current, TEXT.title)
	local state = Store.get()
	local unlocked = if state then state.deskFitLevel else 1
	local best = if state then state.deskFitStars else 0
	local laptop = if state then state.laptop else 0

	local top = UIKit.panel({
		Position = UDim2.fromOffset(166, 0),
		Size = UDim2.new(1, -240, 0, HEADER),
		BackgroundTransparency = 1,
		radius = 0,
		Parent = root,
	})
	local showsStars = message == nil and best > 0
	UIKit.label({
		Size = if showsStars then UDim2.new(0.5, -10, 1, 0) else UDim2.fromScale(1, 1),
		Text = message or if showsStars then TEXT.best else TEXT.noBest,
		TextSize = 16,
		TextColor3 = if message then colors.yellow else colors.muted,
		TextXAlignment = if showsStars then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center,
		Parent = top,
	})
	if showsStars then
		drawStars(top, 48, HEADER / 2, 24, best)
	end

	local cards: { Frame } = {}
	for level, info in LEVELS do
		local open = level <= unlocked
		local card = UIKit.panel({ stroke = colors.line, padding = 12, Parent = root })
		cards[level] = card
		UIKit.label({
			Size = UDim2.new(1, 0, 0, 20),
			Text = string.format(TEXT.level, level),
			TextSize = 16,
			TextColor3 = colors.muted,
			Parent = card,
		})
		UIKit.label({
			Position = UDim2.fromOffset(0, 20),
			Size = UDim2.new(1, 0, 0, 28),
			Text = info.name,
			TextSize = UIKit.sizes.title,
			TextColor3 = if open then colors.white else colors.muted,
			bold = true,
			Parent = card,
		})
		UIKit.label({
			Position = UDim2.fromOffset(0, 50),
			Size = UDim2.new(1, 0, 1, -140),
			Text = info.info,
			TextSize = 16,
			TextColor3 = colors.muted,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = card,
		})
		if open then
			UIKit.label({
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1, -62),
				Size = UDim2.new(1, 0, 0, 24),
				Text = string.format(TEXT.pay, UIKit.money(Economy.deskFitPay(level, laptop))),
				TextSize = 16,
				Parent = card,
			})
			UIKit.button({
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 56),
				Text = TEXT.start,
				Parent = card,
			}, function()
				startLevel(current, level)
			end)
		else
			UIKit.icon("lock", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 0, 1, -28),
				Size = UDim2.fromOffset(22, 22),
				color = colors.muted,
				Parent = card,
			})
			UIKit.label({
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 32, 1, 0),
				Size = UDim2.new(1, -32, 0, 56),
				Text = string.format(TEXT.locked, level - 1),
				TextSize = 16,
				TextColor3 = colors.muted,
				Parent = card,
			})
		end
	end

	setLayout(function()
		local cardWidth = math.min((width - 16 - 2 * 8) / 3, 300)
		local cardHeight = math.min(height - HEADER - 12, 280)
		local left = (width - 3 * cardWidth - 16) / 2
		local y = HEADER + (height - HEADER - 12 - cardHeight) / 2
		for i, card in cards do
			card.Position = UDim2.fromOffset(left + (i - 1) * (cardWidth + 8), y)
			card.Size = UDim2.fromOffset(cardWidth, cardHeight)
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
	local current: Session = { root = root, cleanup = {}, playing = false, waiting = false }
	session = current
	gui.Enabled = true
	Bus.fire("UiBusy", true)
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
	UIKit.dim(gui).BackgroundTransparency = 0.12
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
