--!strict
--[[
Signal Switcher: a video wall, a console with living sources, and people who wish for pictures.
The rules are in shared/tasks/SignalSwitcherLogic. Everything here is drawn in stage coordinates (1240 x 600):
the wall is at WALL. With a station the camera is placed so that the real board covers exactly that rectangle,
the picture goes on the board and the invisible buttons "Screen1".. in the stage lie on top of its screens.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Bus = require(Client:WaitForChild("Bus"))
local TaskCtx = require(Client:WaitForChild("TaskCtx"))
local UIKit = require(Client:WaitForChild("UIKit"))
local Pictures = require(script.Parent:WaitForChild("SignalSwitcherPictures"))
local Logic = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("tasks"):WaitForChild("SignalSwitcherLogic")
)

local STRINGS = {
	first = "Pick the %s below, then click the %s screen.",
	goOn = "Every wish has its own clock. Nobody is in a hurry yet.",
	pick = "First pick a source below.",
	pickSwap = "Pick a source below, or click a second screen to swap.",
	quiet = "Nobody asked for that. Yet.",
	same = "That picture is already there.",
	broken = "That cable is out. Take another source.",
	dark = "A cable dropped out! Any picture that is not on the wall yet will do.",
	swap = "To swap: click one screen, then the other.",
	last = "One last wish: pick the source, then click anywhere on the wall.",
	done = "The whole wall. Beautiful.",
	flow = "%d wishes to go",
	late = "Too late, a colleague did it",
	wrong = "Wrong picture",
	noSignal = "NO SIGNAL",
	out = "CABLE OUT",
	thanks = { "Thanks!", "Perfect!", "Great!", "That is it!", "Servus!" },
	lateBubble = "Never mind, I did it myself.",
	allScreens = "whole wall",
	plate = "CONTROL ROOM MUSTERSTADT",
	good = { [5] = "Nice flow!", [10] = "What a rhythm!", [15] = "The maestro is in the house!" },
}

local WALL = { x = 245, y = 0, w = 750, h = 400 }
local HEAD, EDGE, GAP = 30, 10, 8 -- inside the wall: title strip, frame, space between the screens
local BUBBLE = { w = 228, h = 188 }
local SEATS = {
	{ x = 4, y = 6 },
	{ x = 1240 - 232, y = 6 },
	{ x = 4, y = 206 },
	{ x = 1240 - 232, y = 206 },
}
local PEOPLE = {
	{ skin = "#F1C9A5", hair = "#5B3A24", shirt = "#2A7BD6" },
	{ skin = "#8D5A3B", hair = "#1F1613", shirt = "#E4003B" },
	{ skin = "#D9A066", hair = "#C9A24A", shirt = "#2F9E6B" },
	{ skin = "#E9BC97", hair = "#8A8F96", shirt = "#7A4FC0" },
}
local CONSOLE_Y, CONSOLE_H = 414, 186
local DOTS = 20
local PAPER, INK = Color3.fromHex("#F5F7FA"), Color3.fromHex("#14181D")

local colors = UIKit.colors
local box = UIKit.box
local GOLD = colors.yellow
local CENTER = Enum.TextXAlignment.Center

type Picture = { frame: Frame, update: (number) -> (), born: number }
type Screen = { holder: Frame, picture: Picture?, edge: UIStroke, w: number, h: number, x: number, y: number }
type SourceCard = {
	button: TextButton,
	update: (number) -> (),
	edge: UIStroke,
	air: Frame,
	out: Frame,
	x: number,
}
type Bubble = {
	wish: Logic.Wish,
	frame: Frame,
	dots: { Frame },
	lit: number,
	scale: UIScale,
}

local SignalSwitcher = {}

-- Where screen i is on the wall, in design pixels of the wall.
local function screenRect(spec: Logic.Level, i: number): (number, number, number, number)
	local w = (WALL.w - 2 * EDGE - (spec.columns - 1) * GAP) / spec.columns
	local h = (WALL.h - HEAD - EDGE - (spec.rows - 1) * GAP) / spec.rows
	local column, row = (i - 1) % spec.columns, (i - 1) // spec.columns
	return EDGE + column * (w + GAP), HEAD + row * (h + GAP), w, h
end

-- The small plan of the wall in a bubble; the wanted screens are red.
local function miniWall(
	parent: Instance,
	round: Logic.Round,
	wish: Logic.Wish,
	x: number,
	y: number,
	unit: number
)
	local spec = round.spec
	local cell = if spec.columns == 2 then unit * 1.4 else unit
	local tall = if spec.rows == 1 then unit * 1.1 else unit * 0.68
	local plan = box(
		parent,
		x,
		y,
		spec.columns * (cell + 3) + 3,
		spec.rows * (tall + 3) + 3,
		INK,
		{ r = 4, name = "Plan" }
	)
	for i = 1, spec.columns * spec.rows do
		local column, row = (i - 1) % spec.columns, (i - 1) // spec.columns
		local on = wish.kind == "All" or wish.screen == i or wish.other == i
		box(
			plan,
			3 + column * (cell + 3),
			3 + row * (tall + 3),
			cell,
			tall,
			if on then colors.red else Color3.fromHex("#5A6470"),
			{ r = 2 }
		)
	end
	return plan.Size.X.Offset
end

local function face(parent: Instance, seat: number, size: number)
	local who = PEOPLE[seat]
	local hex = Color3.fromHex
	local at = box(parent, 14, 12, 44, 44, hex("#CBD5DF"), { rr = 0.5 })
	local scale = Instance.new("UIScale")
	scale.Scale = size / 44
	scale.Parent = at
	box(at, 10, 32, 24, 11, hex(who.shirt), { r = 5 })
	box(at, 12, 9, 20, 24, hex(who.skin), { r = 9, z = 2 })
	box(at, 11, 7, 22, 9, hex(who.hair), { r = 5, z = 3 })
	box(at, 16, 20, 3, 4, INK, { rr = 0.5, z = 3 })
	box(at, 25, 20, 3, 4, INK, { rr = 0.5, z = 3 })
	box(at, 8, 16, 5, 10, INK, { r = 2, z = 4 })
	box(at, 31, 16, 5, 10, INK, { r = 2, z = 4 })
	box(at, 11, 4, 22, 3, INK, { r = 2, z = 4 })
	box(at, 18, 28, 8, 2.4, hex("#8E3B3B"), { r = 1, z = 4 })
end

function SignalSwitcher.play(ctx: TaskCtx.Ctx)
	local round = Logic.new(ctx.level, function()
		return ctx.random:NextNumber()
	end)
	local spec = round.spec
	local count = spec.columns * spec.rows
	local stage = ctx.stage
	local still = ctx.reducedMotion
	local clock = 0
	local served = 0
	local tutorial = ctx.level == 1 and not ctx.exam

	-- The wall --------------------------------------------------------------------------------
	local wall = box(stage, WALL.x, WALL.y, WALL.w, WALL.h, colors.black, { name = "Wall", r = 10 })
	local board = ctx.board
	if board then
		local gui = Instance.new("SurfaceGui")
		gui.Name = "SignalSwitcherWall"
		gui.Adornee = board
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(WALL.w * 2, WALL.h * 2)
		gui.LightInfluence = 0
		gui.Brightness = 1.15
		gui.ResetOnSpawn = false
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Active = false
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		ctx.cleanup(function()
			gui:Destroy()
		end)
		wall.Position = UDim2.new()
		local double = Instance.new("UIScale")
		double.Scale = 2
		double.Parent = wall
		wall.Parent = gui

		-- the light of the wall falls into the room
		local lamp = Instance.new("Part")
		lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = true, false, false, false
		lamp.Transparency = 1
		lamp.Size = Vector3.new(board.Size.X, board.Size.Y, 0.05)
		lamp.CFrame = board.CFrame * CFrame.new(0, 0, -board.Size.Z / 2 - 0.1)
		local light = Instance.new("SurfaceLight")
		light.Face = Enum.NormalId.Front
		light.Color = Color3.fromHex("#BFD8FF")
		light.Brightness, light.Range, light.Angle = 1.6, 26, 120
		light.Parent = lamp
		lamp.Parent = ctx.world

		local function aim(seconds: number)
			local camera = workspace.CurrentCamera
			local scale = stage.AbsoluteSize.X / 1240
			if not camera or scale <= 0 then
				return
			end
			local view = camera.ViewportSize
			local inset = GuiService:GetGuiInset()
			-- studs per screen pixel on the board, then the distance at which a FOV of 50 shows just that
			local studs = board.Size.X / (WALL.w * scale)
			local distance = view.Y * studs / 2 / math.tan(math.rad(25))
			local middle = stage.AbsolutePosition
				+ inset
				+ Vector2.new(WALL.x + WALL.w / 2, WALL.y + WALL.h / 2) * scale
			local off = (middle - view / 2) * studs
			local front = board.CFrame * CFrame.new(0, 0, -board.Size.Z / 2)
			-- the camera looks along +Z of the board, so its right side is the board's -X
			local at = front * CFrame.new(off.X, off.Y, -distance)
			ctx.camera(CFrame.lookAlong(at.Position, -front.LookVector, front.UpVector), seconds)
		end
		aim(0.6)
		ctx.connect(stage:GetPropertyChangedSignal("AbsoluteSize") :: any, function()
			aim(0)
		end)
	else
		box(stage, WALL.x - 6, WALL.y - 3, WALL.w + 12, WALL.h + 9, Color3.fromHex("#20262D"), {
			r = 16,
			z = 0,
			stroke = colors.white,
			st = 0.85,
		})
	end
	box(wall, 0, 0, WALL.w, HEAD - 4, Color3.fromHex("#12171D"), { r = 8 })
	local tally = box(wall, 14, 8, 10, 10, colors.red, { rr = 0.5, z = 2 })
	local function small(x: number, width: number, text: string, align: Enum.TextXAlignment): TextLabel
		return UIKit.label({
			Position = UDim2.fromOffset(x, 0),
			Size = UDim2.fromOffset(width, HEAD - 4),
			Text = text,
			TextColor3 = colors.muted,
			TextSize = 16,
			TextWrapped = false,
			TextXAlignment = align,
			ZIndex = 2,
			bold = true,
			Parent = wall,
		})
	end
	small(32, 300, STRINGS.plate, Enum.TextXAlignment.Left)
	local wallClock = small(WALL.w - 114, 100, "", Enum.TextXAlignment.Right)
	-- a line of small lights fills with every wish: the wall warms up for the finale
	local lights: { Frame } = {}
	for i = 1, spec.wishes + 1 do
		local wide = 250 / (spec.wishes + 1)
		lights[i] = box(wall, 344 + (i - 1) * wide, 10, wide - 3, 6, colors.raised, { r = 3, z = 2 })
	end

	local screens: { Screen } = {}
	for i = 1, count do
		local x, y, w, h = screenRect(spec, i)
		local holder = box(wall, x, y, w, h, Color3.fromHex("#0B0E12"), { clip = true, name = "Tile" .. i })
		UIKit.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.new(1, 0, 0, 30),
			Text = STRINGS.noSignal,
			TextColor3 = Color3.fromHex("#7C8794"),
			TextSize = 26,
			TextWrapped = false,
			TextXAlignment = CENTER,
			bold = true,
			Parent = holder,
		})
		local name = Logic.screenName(round, i)
		local chip = box(holder, 6, h - 26, #name * 7.6 + 14, 20, INK, { r = 5, z = 30, t = 0.06 })
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = name,
			TextSize = 16,
			TextWrapped = false,
			TextXAlignment = CENTER,
			bold = true,
			Parent = chip,
		})
		local frame = box(wall, x, y, w, h, colors.white, {
			t = 1,
			z = 5,
			stroke = GOLD,
			sw = 5,
			st = 1,
		})
		screens[i] = {
			holder = holder,
			edge = frame:FindFirstChildOfClass("UIStroke") :: UIStroke,
			w = w,
			h = h,
			x = x,
			y = y,
		}
	end

	-- A new picture slides in over the old one, like a wipe on a mixer.
	local function show(i: number, source: string, from: number)
		local screen = screens[i]
		local old = screen.picture
		if source == "" then
			screen.picture = nil
			if old then
				old.frame:Destroy()
			end
			-- a moment of snow, then nothing
			local snow = box(screen.holder, 0, 0, screen.w, screen.h, colors.ink, { z = 10, clip = true })
			for n = 1, 60 do
				box(
					snow,
					ctx.random:NextInteger(0, math.floor(screen.w)),
					ctx.random:NextInteger(0, math.floor(screen.h)),
					ctx.random:NextInteger(8, 40),
					4,
					if n % 2 == 0 then colors.white else colors.grey,
					{ t = ctx.random:NextNumber() * 0.6 }
				)
			end
			task.delay(if still then 0 else 0.35, snow.Destroy, snow)
			return
		end
		local frame, update = Pictures.draw(screen.holder, source, screen.w, screen.h)
		screen.picture = { frame = frame, update = update, born = clock }
		frame.ZIndex = 4
		if from ~= 0 and not still then
			frame.Position = UDim2.fromOffset(from * screen.w, 0)
			UIKit.tween(frame, 0.32, { Position = UDim2.new() }, Enum.EasingStyle.Quint)
			local line = box(screen.holder, 0, 0, 10, screen.h, colors.white, { z = 6, t = 0.15 })
			line.Position = UDim2.fromOffset(from * screen.w - 5, 0)
			UIKit.tween(
				line,
				0.32,
				{ Position = UDim2.fromOffset(-from * 12, 0), BackgroundTransparency = 1 }
			)
			task.delay(0.35, line.Destroy, line)
		end
		if old then
			old.frame.ZIndex = 2
			task.delay(if still then 0 else 0.34, old.frame.Destroy, old.frame)
		end
	end
	local function edge(i: number, color: Color3, seconds: number)
		local stroke = screens[i].edge
		stroke.Color = color
		stroke.Transparency = 0
		UIKit.tween(stroke, seconds, { Transparency = 1 }, Enum.EasingStyle.Sine)
	end
	for i, source in round.screens do
		show(i, source, 0)
	end

	-- The console -----------------------------------------------------------------------------
	local console = UIKit.panel({
		Name = "Console",
		BackgroundColor3 = Color3.fromHex("#171B20"),
		Position = UDim2.fromOffset(0, CONSOLE_Y),
		Size = UDim2.fromOffset(1240, CONSOLE_H),
		ZIndex = 2,
		radius = 20,
		shade = 0.75,
		shadow = 20,
		stroke = colors.white,
		strokeAlpha = 0.86,
		Parent = stage,
	})
	local cards: { [string]: SourceCard } = {}
	local wide = math.min(170, (1240 - 28 - (#round.sources - 1) * 10) / #round.sources)
	local start = (1240 - #round.sources * wide - (#round.sources - 1) * 10) / 2
	local held: string? = nil -- source in the hand
	local heldScreen: number? = nil -- or a screen, to swap (level 3)
	local ghost: Frame? = nil
	local ghostUpdate: ((number) -> ())? = nil

	local function paintCards()
		for source, card in cards do
			local mine = held == source
			local broken = round.broken == source
			local air = Logic.onWall(round, source)
			card.edge.Color = if mine then GOLD else colors.white
			card.edge.Thickness = if mine then 4 else 1
			card.edge.Transparency = if mine then 0 else 0.85
			card.air.BackgroundColor3 = if air then colors.red else Color3.fromHex("#3A424C")
			card.out.Visible = broken
			UIKit.tween(card.button, 0.14, {
				Position = UDim2.fromOffset(card.x, if mine then 2 else 12),
			})
		end
	end
	local function letGo()
		held, heldScreen = nil, nil
		if ghost then
			ghost:Destroy()
		end
		ghost, ghostUpdate = nil, nil
		for _, screen in screens do
			screen.edge.Transparency = 1
		end
		paintCards()
	end
	local function follow()
		local at = ghost
		if at then
			local scale = stage.AbsoluteSize.X / 1240
			local mouse = (
				UserInputService:GetMouseLocation()
				- GuiService:GetGuiInset()
				- stage.AbsolutePosition
			) / math.max(scale, 0.01)
			at.Position = UDim2.fromOffset(mouse.X + 18, mouse.Y + 14)
		end
	end
	local function takeGhost(source: string)
		local holder = box(stage, 0, 0, 104, 70, colors.black, { z = 40, r = 6, name = "InHand" })
		local frame, update = Pictures.draw(holder, source, 104, 70)
		frame.Name = "Thumb"
		box(holder, 0, 0, 104, 70, colors.white, { t = 1, z = 9, stroke = GOLD, sw = 3, r = 4 })
		ghost, ghostUpdate = holder, update
		follow()
	end
	local function take(source: string)
		local again = held == source
		letGo()
		if again then
			return
		end
		if source == round.broken then
			ctx.status(STRINGS.broken)
			Bus.fire("Sound", "locked")
			UIKit.shake(cards[source].button)
			return
		end
		held = source
		takeGhost(source)
		paintCards()
		Bus.fire("Sound", "click")
	end

	local KEYS = {
		Enum.KeyCode.One,
		Enum.KeyCode.Two,
		Enum.KeyCode.Three,
		Enum.KeyCode.Four,
		Enum.KeyCode.Five,
		Enum.KeyCode.Six,
		Enum.KeyCode.Seven,
		Enum.KeyCode.Eight,
		Enum.KeyCode.Nine,
	}
	for i, source in round.sources do
		local x = start + (i - 1) * (wide + 10)
		local button = Instance.new("TextButton")
		button.Name = "Source_" .. source
		button.AutoButtonColor = false
		button.BackgroundColor3 = colors.cardSoft
		button.BorderSizePixel = 0
		button.Position = UDim2.fromOffset(x, 12)
		button.Size = UDim2.fromOffset(wide, CONSOLE_H - 24)
		button.Text = ""
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = colors.white
		stroke.Transparency = 0.85
		stroke.Parent = button
		button.Parent = console
		local _, update = Pictures.draw(button, source, wide - 12, 112)
		local picture = button:FindFirstChild("Picture") :: Frame
		picture.Position = UDim2.fromOffset(6, 6)
		UIKit.keycap(tostring(i), {
			Position = UDim2.fromOffset(12, 12),
			ZIndex = 5,
			Parent = button,
		})
		local air = box(button, 15, 141, 9, 9, colors.red, { c = true, rr = 0.5, z = 3 })
		UIKit.label({
			Position = UDim2.fromOffset(24, 122),
			Size = UDim2.new(1, -28, 0, 36),
			Text = Logic.names[source],
			TextSize = if wide < 140 then 16 else 19,
			TextWrapped = false,
			bold = true,
			Parent = button,
		})
		local out = box(button, 6, 6, wide - 12, 112, INK, { z = 4, t = 0.12, name = "Out" })
		out.Visible = false
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = STRINGS.out,
			TextColor3 = colors.yellow,
			TextSize = 20,
			TextXAlignment = CENTER,
			bold = true,
			Parent = out,
		})
		cards[source] = { button = button, update = update, edge = stroke, air = air, out = out, x = x }
		ctx.connect(button.MouseEnter :: any, function()
			UIKit.tween(button, 0.1, { BackgroundColor3 = colors.raised })
		end)
		ctx.connect(button.MouseLeave :: any, function()
			UIKit.tween(button, 0.1, { BackgroundColor3 = colors.cardSoft })
		end)
		ctx.connect(button.MouseButton1Down :: any, function()
			take(source)
		end)
		ctx.key(KEYS[i], function()
			take(source)
		end)
	end
	paintCards()

	-- People and their wishes -----------------------------------------------------------------
	local bubbles: { Bubble } = {}
	local function bubbleOf(wish: Logic.Wish): Bubble?
		for _, bubble in bubbles do
			if bubble.wish == wish then
				return bubble
			end
		end
		return nil
	end
	local function newBubble(wish: Logic.Wish)
		local last = wish.kind == "All"
		local seat = SEATS[wish.seat]
		local left = wish.seat % 2 == 1
		local tall = if last then 388 else BUBBLE.h
		local frame = box(stage, 0, 0, BUBBLE.w, tall, colors.white, { t = 1, z = 6, name = "Wish" })
		frame.AnchorPoint = Vector2.new(if left then 0 else 1, 0)
		frame.Position =
			UDim2.fromOffset(if left then seat.x else seat.x + BUBBLE.w, if last then 6 else seat.y)
		local scale = Instance.new("UIScale")
		scale.Scale = if still then 1 else 0.4
		scale.Parent = frame
		UIKit.tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		local paper = if wish.kind == "Spare"
			then Color3.fromHex("#FFE9A8")
			elseif last then Color3.fromHex("#FFF4D6")
			else PAPER
		box(
			frame,
			if left then BUBBLE.w - 2 else 2,
			34,
			20,
			20,
			paper,
			{ c = true, rot = 45, r = 3, name = "Tail" }
		)
		local panel = UIKit.panel({
			Name = "Paper",
			BackgroundColor3 = paper,
			Size = UDim2.fromOffset(BUBBLE.w, tall),
			ZIndex = 2,
			radius = 18,
			shadow = 12,
			Parent = frame,
		})
		face(panel, wish.seat, 44)
		UIKit.label({
			Name = "Text",
			Position = UDim2.fromOffset(16, 60),
			Size = UDim2.fromOffset(BUBBLE.w - 30, tall - 60 - 50),
			Text = wish.text,
			TextColor3 = INK,
			TextSize = if last then 30 elseif #wish.text < 27 then 28 else 23,
			TextYAlignment = Enum.TextYAlignment.Center,
			bold = true,
			Parent = panel,
		})
		local planWide = miniWall(panel, round, wish, 14, tall - 42, if spec.rows == 1 then 15 else 14)
		UIKit.label({
			Name = "Where",
			Position = UDim2.fromOffset(14 + planWide + 9, tall - 44),
			Size = UDim2.fromOffset(BUBBLE.w - planWide - 30, 34),
			Text = if last then STRINGS.allScreens else wish.place,
			TextColor3 = colors.redDark,
			TextSize = if wish.kind == "Swap" then 16 else 20,
			bold = true,
			Parent = panel,
		})
		-- a studio clock: dots that go out one by one
		local dial = box(panel, BUBBLE.w - 34, 34, 46, 46, INK, { c = true, rr = 0.5, name = "Clock" })
		local dots = {}
		for i = 1, DOTS do
			local angle = (i - 1) / DOTS * 2 * math.pi - math.pi / 2
			dots[i] =
				box(dial, 23 + math.cos(angle) * 18, 23 + math.sin(angle) * 18, 4.6, 4.6, colors.green, {
					c = true,
					rr = 0.5,
				})
		end
		table.insert(bubbles, { wish = wish, frame = frame, dots = dots, lit = DOTS, scale = scale })
		Bus.fire("Sound", if wish.kind == "Spare" then "buzz" else "phone")
	end
	local function endBubble(wish: Logic.Wish, fine: boolean)
		local bubble = bubbleOf(wish)
		if not bubble then
			return
		end
		table.remove(bubbles, table.find(bubbles, bubble) :: number)
		local panel = bubble.frame:FindFirstChild("Paper") :: Frame
		local tail = bubble.frame:FindFirstChild("Tail") :: Frame
		local paint = if fine then Color3.fromHex("#C9F5DC") else Color3.fromHex("#D5DAE0")
		panel.BackgroundColor3, tail.BackgroundColor3 = paint, paint
		local text = panel:FindFirstChild("Text") :: TextLabel
		text.Text = if fine then STRINGS.thanks[wish.id % #STRINGS.thanks + 1] else STRINGS.lateBubble
		text.TextXAlignment = if fine then CENTER else Enum.TextXAlignment.Left
		text.TextSize = if fine then 34 else 22
		for _, name in { "Plan", "Where", "Clock" } do
			local bit = panel:FindFirstChild(name) :: GuiObject
			if bit then
				bit.Visible = false
			end
		end
		local wait = if fine then 0.45 else 1.1
		local frame, scale = bubble.frame, bubble.scale
		task.delay(wait, function()
			UIKit.tween(scale, 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.wait(0.2)
			frame:Destroy()
		end)
	end

	-- What happens ----------------------------------------------------------------------------
	local hint: Frame? = nil
	local function clearHint()
		if hint then
			hint:Destroy()
			hint = nil
		end
	end
	local function middle(i: number): (number, number)
		return WALL.x + screens[i].x + screens[i].w / 2, WALL.y + screens[i].y + screens[i].h / 2
	end
	local function status()
		if round.broken then
			ctx.status(STRINGS.dark)
			return
		end
		for _, wish in round.wishes do
			if wish.kind == "All" then
				ctx.status(STRINGS.last)
				return
			elseif wish.kind == "Swap" then
				ctx.status(STRINGS.swap)
				return
			end
		end
		local go = spec.wishes + 1 - round.done
		if tutorial and round.done == 1 then
			ctx.status(STRINGS.goOn)
		elseif go > 0 and not (tutorial and round.done == 0) then
			ctx.status(string.format(STRINGS.flow, go))
		end
	end

	local finale: ((number) -> ())? = nil
	-- All screens close their shutters, behind them one picture grows over the whole wall, then they open.
	local function playFinale(source: string)
		letGo()
		clearHint()
		ctx.status(STRINGS.done)
		local w, h = WALL.w - 2 * EDGE, WALL.h - HEAD - EDGE
		local big, update = Pictures.draw(wall, source, w, h)
		big.Position = UDim2.fromOffset(EDGE, HEAD)
		big.ZIndex = 8
		big.Visible = still
		finale = update
		update(clock)
		for i, screen in screens do
			-- the thin black lines between the screens stay, it is still a wall of single ones
			if (i - 1) % spec.columns > 0 then
				box(wall, screen.x - GAP / 2 - 1, HEAD, 2, h, colors.black, { z = 9 })
			end
			if i > spec.columns and (i - 1) % spec.columns == 0 then
				box(wall, EDGE, screen.y - GAP / 2 - 1, w, 2, colors.black, { z = 9 })
			end
			if still then
				continue
			end
			local lid = box(wall, screen.x, screen.y, screen.w, 0, colors.black, { z = 12 })
			local late = (i - 1) * 0.07
			ctx.after(late, function()
				UIKit.tween(lid, 0.2, { Size = UDim2.fromOffset(screen.w + GAP, screen.h + GAP) })
			end)
			ctx.after(0.65 + late, function()
				big.Visible = true
				Bus.fire("Sound", "correct")
				UIKit.tween(lid, 0.35, {
					Position = UDim2.fromOffset(screen.x, screen.y + screen.h + GAP),
					Size = UDim2.fromOffset(screen.w + GAP, 0),
				}, Enum.EasingStyle.Quint)
			end)
		end
		for i, light in lights do
			ctx.after(0.6 + i * 0.03, function()
				light.BackgroundColor3 = GOLD
			end)
		end
		ctx.after(1.15, function()
			Bus.fire("Sound", "cheer")
			for _, x in { WALL.x + 30, WALL.x + WALL.w - 30 } do
				UIKit.burst(stage, x, WALL.h, {
					count = 34,
					colors = { colors.red, GOLD, colors.white, colors.green },
					speed = 780,
					gravity = 800,
					life = 1.7,
					size = 11,
					up = true,
				})
			end
		end)
		ctx.after(3.1, ctx.finish)
	end

	local function handle(events: { Logic.Event })
		for _, event in events do
			local wish, at = event.wish, event.screen or 0
			if event.kind == "Wish" and wish then
				newBubble(wish)
				if tutorial and wish.id == 1 and wish.source then
					ctx.status(string.format(STRINGS.first, Logic.names[wish.source], wish.place))
				else
					status()
				end
			elseif event.kind == "Dark" then
				show(at, "", 0)
				edge(at, colors.yellow, 1.2)
				if held == event.source or heldScreen == at then
					letGo()
				end
				paintCards()
			elseif event.kind == "Right" and wish then
				served += 1
				endBubble(wish, true)
				Bus.fire("Sound", "plug")
				ctx.good(STRINGS.good[served])
				letGo()
				clearHint()
				if wish.kind == "Swap" then
					local other = wish.other :: number
					show(wish.screen, round.screens[wish.screen], 1)
					show(other, round.screens[other], -1)
					edge(wish.screen, colors.green, 0.7)
					edge(other, colors.green, 0.7)
				elseif wish.kind ~= "All" then
					show(at, round.screens[at], if wish.seat % 2 == 1 then -1 else 1)
					edge(at, colors.green, 0.7)
					local x, y = middle(at)
					UIKit.burst(stage, x, y, {
						count = 14,
						colors = { colors.green, colors.white, GOLD },
						speed = 320,
						size = 8,
						z = 30,
					})
				end
				status()
			elseif event.kind == "Late" and wish then
				ctx.mistake(STRINGS.late)
				served = 0
				if wish.kind ~= "All" then
					endBubble(wish, false)
					for _, i in { wish.screen, wish.other or 0 } do
						if i > 0 then
							show(i, round.screens[i], 1)
							edge(i, colors.grey, 1)
						end
					end
					letGo()
					clearHint()
				end
				status()
			elseif event.kind == "Wrong" then
				ctx.mistake(STRINGS.wrong)
				served = 0
				edge(at, Color3.fromHex("#FF3B5C"), 0.9)
				local screen = screens[at]
				local source = event.source
				if source and source ~= "" then
					-- the wrong picture looks in for a moment
					local frame, update = Pictures.draw(screen.holder, source, screen.w, screen.h)
					update(clock)
					frame.ZIndex = 12
					box(frame, 0, 0, screen.w, screen.h, Color3.fromHex("#E4003B"), { z = 40, t = 0.5 })
					UIKit.icon("close", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(70, 70),
						ZIndex = 41,
						Parent = frame,
					})
					task.delay(0.35, function()
						UIKit.tween(frame, 0.25, { Position = UDim2.fromOffset(0, screen.h) })
						task.wait(0.26)
						frame:Destroy()
					end)
				end
				letGo()
			elseif event.kind == "Nothing" then
				ctx.status(
					if event.why == "Broken"
						then STRINGS.broken
						elseif event.why == "Same" then STRINGS.same
						else STRINGS.quiet
				)
				letGo()
			elseif event.kind == "Over" then
				playFinale(spec.last)
			end
		end
		if #events > 0 then
			paintCards()
			ctx.progress(Logic.progress(round))
			for i, light in lights do
				light.BackgroundColor3 = if i <= round.done then GOLD else colors.raised
			end
		end
	end

	-- A click on a screen: put the source there, or start and end a swap.
	local function press(i: number)
		if round.over then
			return
		end
		if held then
			handle(Logic.put(round, held, i))
		elseif heldScreen then
			if heldScreen == i then
				letGo()
			else
				handle(Logic.swap(round, heldScreen, i))
			end
		elseif #spec.swaps > 0 and round.screens[i] ~= "" then
			letGo()
			heldScreen = i
			takeGhost(round.screens[i])
			screens[i].edge.Color = GOLD
			screens[i].edge.Transparency = 0
			Bus.fire("Sound", "click")
			ctx.status(STRINGS.pickSwap)
		else
			ctx.status(STRINGS.pick)
			UIKit.shake(console)
		end
	end
	local overScreen: number? = nil
	for i, screen in screens do
		local button = Instance.new("TextButton")
		button.Name = "Screen" .. i
		button.BackgroundTransparency = 1
		button.Text = ""
		button.AutoButtonColor = false
		button.ZIndex = 5
		-- half of the space between two screens belongs to each of them: no click gets lost
		button.Position = UDim2.fromOffset(WALL.x + screen.x - GAP / 2, WALL.y + screen.y - GAP / 2)
		button.Size = UDim2.fromOffset(screen.w + GAP, screen.h + GAP)
		button.Parent = stage
		ctx.connect(button.MouseButton1Down :: any, function()
			press(i)
		end)
		ctx.connect(button.MouseEnter :: any, function()
			overScreen = i
			if (held or heldScreen) and heldScreen ~= i then
				screen.edge.Color = colors.white
				screen.edge.Transparency = 0.1
			end
		end)
		ctx.connect(button.MouseLeave :: any, function()
			if overScreen == i then
				overScreen = nil
			end
			if heldScreen ~= i then
				screen.edge.Transparency = 1
			end
		end)
	end
	-- dragging a source onto the wall works too; the right mouse button puts it back
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if
			input.UserInputType ~= Enum.UserInputType.MouseButton1
			or not (held or heldScreen)
			or round.over
		then
			return
		end
		local scale = math.max(stage.AbsoluteSize.X / 1240, 0.01)
		local x = (input.Position.X - stage.AbsolutePosition.X) / scale - WALL.x
		local y = (input.Position.Y - stage.AbsolutePosition.Y) / scale - WALL.y
		for i, screen in screens do
			if
				i ~= heldScreen
				and x >= screen.x
				and x <= screen.x + screen.w
				and y >= screen.y
				and y <= screen.y + screen.h
			then
				press(i)
				return
			end
		end
	end)
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			letGo()
		end
	end)

	-- On level 1 a soft light shows the way to the first wish, and later to one that waits for long.
	local function guide()
		local wish = round.wishes[1]
		if ctx.level ~= 1 or ctx.exam or not wish or not wish.source or round.over then
			clearHint()
			return
		end
		if wish.id > 1 and wish.total - wish.left < 10 then
			clearHint()
			return
		end
		local x, y, w, h
		if held == wish.source then
			local screen = screens[math.max(wish.screen, 1)]
			x, y, w, h = WALL.x + screen.x, WALL.y + screen.y, screen.w, screen.h
			if wish.kind == "All" then
				x, y, w, h = WALL.x + EDGE, WALL.y + HEAD, WALL.w - 2 * EDGE, WALL.h - HEAD - EDGE
			end
		else
			x, y, w, h = cards[wish.source].x, CONSOLE_Y + 12, wide, CONSOLE_H - 24
		end
		local ring = hint
		if not ring then
			ring = box(stage, 0, 0, 10, 10, colors.white, {
				t = 1,
				z = 20,
				r = 14,
				stroke = GOLD,
				sw = 5,
				name = "Hint",
			})
			hint = ring
		end
		local grow = if still then 4 else 4 + math.sin(clock * 6) * 4
		local frame = ring :: Frame
		frame.Position = UDim2.fromOffset(x - grow, y - grow)
		frame.Size = UDim2.fromOffset(w + 2 * grow, h + 2 * grow)
	end

	local minutes = 7 * 60 + ctx.level * 211
	local turn = 0
	ctx.every(function(delta)
		clock += delta
		turn += 1
		handle(Logic.tick(round, delta))
		for _, screen in screens do
			if screen.picture and not finale then
				screen.picture.update(clock)
			end
		end
		if finale then
			finale(clock)
		end
		-- the small ones take turns
		for i, source in round.sources do
			if (i + turn) % 3 == 0 then
				cards[source].update(clock + i)
			end
		end
		if ghostUpdate then
			ghostUpdate(clock)
		end
		follow()
		tally.BackgroundTransparency = if clock % 1.4 < 0.9 then 0 else 0.7
		local shown = minutes + math.floor(clock / 2)
		wallClock.Text = string.format("%02d:%02d", shown // 60 % 24, shown % 60)
		for _, bubble in bubbles do
			local wish = bubble.wish
			local share = wish.left / wish.total
			local lit = math.ceil(share * DOTS)
			if lit ~= bubble.lit then
				bubble.lit = lit
				local color = if share > 0.5
					then colors.green
					elseif share > 0.25 then colors.yellow
					else Color3.fromHex("#FF4D6A")
				for i, dot in bubble.dots do
					dot.BackgroundColor3 = if i <= lit then color else Color3.fromHex("#3A424C")
				end
				if share < 0.25 and lit > 0 and not still then
					bubble.scale.Scale = 1.05
					UIKit.tween(bubble.scale, 0.3, { Scale = 1 })
				end
			end
		end
		guide()
	end)
end

return SignalSwitcher
