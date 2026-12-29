--!strict
--[[
Building the desk in Musterstadt. BuildDesk.open(session), session comes from Trip.luau.
Left: free view of the real desk. Right: the parts as shuffled cards, each with a drawing of its place. Right card -> small action
(hold, slide or tap the beat, see TripLogic) -> PlacePart. World shows the 3D part from the state.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Steps = require(Shared:WaitForChild("Steps"))
local Text = require(Shared:WaitForChild("Text"))
local TripLogic = require(Shared:WaitForChild("TripLogic"))
local Types = require(Shared:WaitForChild("Types"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

type PartId = Types.PartId
type Session = TripLogic.Session

local TEXT = {
	title = "Which part is next?",
	leave = "Leave",
	names = {
		Frame = "Frame",
		RackBody = "Rack body",
		Backbone = "Backbone",
		Top = "Table top",
		Touchscreen = "Touchscreen",
		Monitors = "Monitors",
		LightBar = "Light bar",
	} :: { [PartId]: string },
	-- shown when the part is picked too early
	wrong = {
		Frame = "The frame is already busy standing.",
		RackBody = "The cabinet needs a frame to sit in. It is not a stray cat.",
		Backbone = "A spine without a body? This is not the biology lab.",
		Top = "The top would float. The physics department says no.",
		Touchscreen = "You can touch it, but it has nothing to stand on.",
		Monitors = "Five monitors, zero desk. That is called a pile.",
		LightBar = "Light on top comes last. Now it lights up your mistake.",
	} :: { [PartId]: string },
	action = {
		Hold = "Hold until all four bolts are tight.",
		Slide = "Slide the part all the way in. It is heavy.",
		Rhythm = "Tap when the ring meets the button. Four times.",
	} :: { [TripLogic.Mechanic]: string },
	hold = "Hold",
	tap = "Tap",
	early = "Almost. Wait for the ring.",
	placed = "Fits!",
	point = "Point at a part to read what it is for.",
	key = "Space",
	finished = "The desk stands. The goblin would nod.",
}
local PANEL = 392 -- width of the side panel
local CARD_W, CARD_H, CARD_GAP = 176, 124, 8
local FOV = 70

local HEX = Color3.fromHex
local WHITE = HEX("#FFFFFF")
local BOLT, BOLT_LOW = HEX("#EEF1F4"), HEX("#8E98A4")
local box = UIKit.box

local BuildDesk = {}

-- The desk from the front, 152 x 84. The wanted part has its colours, the others are only a shadow.
local function drawDesk(parent: Instance, wanted: PartId, scale: number): Frame
	local at = box(parent, 0, 0, 152, 84, WHITE, { t = 1 })
	local size = Instance.new("UIScale")
	size.Scale = scale
	size.Parent = at
	local ghost = HEX("#7F8B99")
	local function bit(
		id: PartId,
		x: number,
		y: number,
		w: number,
		h: number,
		color: Color3,
		r: number?,
		z: number?
	)
		local on = id == wanted
		box(at, x, y, w, h, if on then color else ghost, {
			r = r or 1,
			t = if on then 0 else 0.78,
			z = (z or 1) + (if on then 10 else 0),
			to = if on then color:Lerp(HEX("#050607"), 0.35) else nil,
		})
	end
	bit("Frame", 18, 44, 7, 34, HEX("#C5CCD4"))
	bit("Frame", 127, 44, 7, 34, HEX("#C5CCD4"))
	bit("Frame", 10, 76, 23, 5, HEX("#C5CCD4"), 2)
	bit("Frame", 119, 76, 23, 5, HEX("#C5CCD4"), 2)
	bit("Frame", 25, 60, 102, 4, HEX("#C5CCD4"))
	bit("RackBody", 46, 50, 60, 27, HEX("#6F7D8E"), 3, 2)
	bit("RackBody", 50, 54, 24, 19, HEX("#A9B5C2"), 2, 3)
	bit("RackBody", 78, 54, 24, 19, HEX("#A9B5C2"), 2, 3)
	bit("Backbone", 22, 44, 108, 6, HEX("#FFC83D"), 2, 3)
	bit("Top", 6, 38, 140, 6, HEX("#D9A36A"), 3, 4)
	bit("Touchscreen", 58, 29, 36, 10, HEX("#4AA8FF"), 2, 6)
	for i = 0, 4 do
		bit("Monitors", 9 + i * 27, 9, 26, 19, HEX("#4AA8FF"), 2, 5)
		bit("Monitors", 20 + i * 27, 28, 3, 10, HEX("#A9B5C2"), 1, 4)
	end
	bit("LightBar", 24, 2, 104, 4, HEX("#FF4D77"), 2, 5)
	if wanted == "LightBar" then
		for i = 1, 3 do
			box(at, 76, 4, 104 + i * 8, 4 + i * 7, HEX("#FF4D77"), { c = true, rr = 0.5, t = 0.85, z = 4 })
		end
	end
	return at
end

-- Space does the same as the big button
local function onSpace(down: () -> (), up: () -> ()): () -> ()
	local began = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space then
			down()
		end
	end)
	local ended = UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space then
			up()
		end
	end)
	return function()
		began:Disconnect()
		ended:Disconnect()
	end
end

-- View of the desk from the operator side, moved so the desk is left of the panel.
local function deskView(freeShare: number): CFrame?
	local map = workspace:FindFirstChild("Map")
	local town = map and map:FindFirstChild("Musterstadt")
	local desk: Model? = nil
	for _, item in if town then town:GetDescendants() else {} do
		if item.Name == "BuildDesk" and item:IsA("Model") then
			desk = item
			break
		end
	end
	if not desk then
		return nil
	end
	local bounds, size = desk:GetBoundingBox()
	local middle = bounds.Position
	-- the operator sits on the side where the keyboard is, seen from the monitors
	local front = bounds.LookVector * -1
	local touch, monitors = desk:FindFirstChild("Touchscreen"), desk:FindFirstChild("Monitors")
	if touch and touch:IsA("Model") and monitors and monitors:IsA("Model") then
		front = touch:GetBoundingBox().Position - monitors:GetBoundingBox().Position
	end
	front = Vector3.new(front.X, 0, front.Z)
	front = if front.Magnitude > 0.05 then front.Unit else Vector3.zAxis

	local camera = workspace.CurrentCamera
	local aspect = if camera then camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1) else 16 / 9
	local tangent = math.tan(math.rad((if camera then camera.FieldOfView else FOV) / 2))
	local width = math.max(size.X, size.Z)
	local distance = math.max(width / (2 * tangent * aspect * freeShare), size.Y / (2 * tangent)) * 1.15 + 2
	local direction = (front + Vector3.new(0, 0.5, 0)).Unit

	-- stay on this side of the walls
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { desk }
	local character = game:GetService("Players").LocalPlayer.Character
	if character then
		table.insert(ignore, character)
	end
	params.FilterDescendantsInstances = ignore
	local wall = workspace:Raycast(middle, direction * (distance + 1), params)
	if wall and wall.Distance > width * 0.6 then
		distance = math.min(distance, wall.Distance - 1)
	end
	local view = CFrame.lookAt(middle + direction * distance, middle)
	return view * CFrame.new(distance * tangent * aspect * (1 - freeShare), 0, 0)
end

type Runner = (
	parent: Frame,
	done: () -> (),
	say: (string) -> ()
) -> { frame: (dt: number) -> (), stop: () -> () }

local function holdAction(parent: Frame, done: () -> ()): any
	local holding, progress, finished = false, 0, false
	type Bolt = { head: Frame, light: Frame, arc: Frame }
	local bolts: { Bolt } = {}
	for i = 1, TripLogic.BOLTS do
		local x = (i - 0.5) * 360 / TripLogic.BOLTS
		local seat = box(parent, x, 44, 72, 72, HEX("#0E1115"), { c = true, rr = 0.5 })
		local arc = box(seat, 36, 36, 72, 72, UIKit.colors.yellow, { c = true, rr = 0.5, t = 1 })
		local head = box(seat, 36, 36, 54, 54, BOLT, { c = true, rr = 0.5, to = BOLT_LOW, z = 2 })
		-- a hexagon out of three bars
		for turn = 0, 2 do
			box(head, 27, 27, 34, 19.6, HEX("#59636F"), { c = true, rot = turn * 60 })
		end
		box(head, 27, 27, 14, 14, HEX("#2B3138"), { c = true, rr = 0.5, z = 2 })
		bolts[i] = {
			head = head,
			light = box(parent, x, 94, 10, 10, UIKit.colors.line, { c = true, rr = 0.5 }),
			arc = arc,
		}
	end
	local button = UIKit.button({
		Position = UDim2.fromOffset(0, 120),
		Size = UDim2.new(1, 0, 0, 72),
		Text = TEXT.hold,
		TextSize = 28,
		radius = 18,
		shade = 0.85,
		Parent = parent,
	})
	UIKit.keycap(TEXT.key, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(68, 32),
		Parent = button,
	})
	local function hold(on: boolean)
		return function()
			holding = on
		end
	end
	local off = UIKit.drag(button, { began = hold(true), ended = hold(false) })
	local offKeys = onSpace(hold(true), hold(false))
	return {
		frame = function(dt: number)
			if finished then
				return
			end
			local before = math.floor(progress)
			progress = TripLogic.hold(progress, holding, dt)
			for i, bolt in bolts do
				local own = math.clamp(progress - (i - 1), 0, 1)
				bolt.head.Rotation = if UIKit.reducedMotion() then 0 else own * 360
				bolt.arc.BackgroundTransparency = if own >= 1 then 0 else 1 - own * 0.8
				bolt.arc.BackgroundColor3 = if own >= 1 then UIKit.colors.green else UIKit.colors.yellow
				bolt.light.BackgroundColor3 = if own >= 1 then UIKit.colors.green else UIKit.colors.line
			end
			local now = math.floor(progress)
			if now > before then
				Bus.fire("Sound", "plug")
				UIKit.burst(parent, (now - 0.5) * 360 / TripLogic.BOLTS, 44, {
					count = 12,
					colors = { UIKit.colors.yellow, WHITE },
					speed = 260,
				})
			end
			if progress >= TripLogic.BOLTS then
				finished = true
				done()
			end
		end,
		stop = function()
			off()
			offKeys()
		end,
	}
end

local function slideAction(parent: Frame, done: () -> ()): any
	local position, target, finished, notch = 0, 0, false, 0
	local HANDLE = 72
	local rail = UIKit.panel({
		Active = true,
		BackgroundColor3 = UIKit.colors.ink,
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 0, 72),
		radius = 18,
		stroke = WHITE,
		strokeAlpha = 0.85,
		Parent = parent,
	})
	for i = 1, 7 do
		UIKit.icon("arrow", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(62 + i * 30, 36),
			Size = UDim2.fromOffset(16, 16),
			color = UIKit.colors.line,
			Parent = rail,
		})
	end
	-- the empty place at the end of the rail
	UIKit.panel({
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(HANDLE, 72),
		radius = 18,
		stroke = UIKit.colors.green,
		Parent = rail,
	})
	local handle = UIKit.panel({
		BackgroundColor3 = UIKit.colors.red,
		Size = UDim2.fromOffset(HANDLE, 72),
		ZIndex = 2,
		radius = 18,
		shade = 0.75,
		shadow = 10,
		Parent = rail,
	})
	UIKit.icon("arrow", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = handle,
	})
	local function follow(point: Vector2)
		local size = rail.AbsoluteSize
		local grip = size.Y / 2 -- the handle is as wide as the rail is high
		target = (point.X - rail.AbsolutePosition.X - grip) / math.max(size.X - 2 * grip, 1)
	end
	local off = UIKit.drag(rail, {
		began = follow,
		moved = follow,
		ended = function()
			target = position
		end,
	})
	return {
		frame = function(dt: number)
			if finished then
				return
			end
			position = TripLogic.slide(position, target, dt)
			handle.Position = UDim2.new(position, -HANDLE * position, 0, 0)
			local now = math.floor(position * 4)
			if now > notch then
				notch = now
				Bus.fire("Sound", "step")
			end
			if position >= 1 then
				finished = true
				Bus.fire("Sound", "plug")
				UIKit.burst(
					parent,
					324,
					76,
					{ count = 18, colors = { UIKit.colors.green, WHITE }, speed = 320 }
				)
				done()
			end
		end,
		stop = off,
	}
end

local function rhythmAction(parent: Frame, done: () -> (), say: (string) -> ()): any
	local elapsed, hits, lastBeat, finished = 0, 0, -1, false
	local relaxed = UIKit.reducedMotion()
	local SIZE = 120
	local dots: { Frame } = {}
	local button = UIKit.button({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 92),
		Size = UDim2.fromOffset(SIZE, SIZE),
		Text = TEXT.tap,
		TextSize = 34,
		radius = SIZE / 2,
		shade = 0.8,
		ZIndex = 2,
		Parent = parent,
	})
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = button.Position
	ring.BackgroundTransparency = 1
	ring.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = UIKit.colors.yellow
	stroke.Parent = ring
	for i = 1, TripLogic.HITS do
		dots[i] = UIKit.panel({
			BackgroundColor3 = UIKit.colors.line,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, (i - (TripLogic.HITS + 1) / 2) * 32, 0, 208),
			Size = UDim2.fromOffset(18, 18),
			radius = 9,
			Parent = parent,
		})
	end
	UIKit.keycap(TEXT.key, {
		Position = UDim2.new(1, -72, 0, 76),
		Size = UDim2.fromOffset(68, 32),
		Parent = parent,
	})
	-- InputBegan, not Activated: the beat counts when the button goes down
	local function tap()
		if finished then
			return
		end
		local beat = TripLogic.tap(elapsed, relaxed)
		if beat and beat > lastBeat then
			lastBeat = beat
			hits += 1
			dots[hits].BackgroundColor3 = UIKit.colors.green
			Bus.fire("Sound", "plug")
			UIKit.burst(parent, 180, 92, {
				count = 16,
				colors = { UIKit.colors.yellow, UIKit.colors.green, WHITE },
				speed = 380,
				z = 1,
			})
			if hits >= TripLogic.HITS then
				finished = true
				done()
			end
		elseif not beat then
			say(TEXT.early)
		end
	end
	local offButton = UIKit.drag(button, { began = tap })
	local offKeys = onSpace(tap, function() end)
	local function off()
		offButton()
		offKeys()
	end
	return {
		frame = function(dt: number)
			elapsed += dt
			local _, phase = TripLogic.beat(elapsed)
			local size = if relaxed then SIZE + 8 else SIZE + 70 * (1 - phase)
			ring.Size = UDim2.fromOffset(size, size)
			stroke.Transparency = if relaxed then 0 else 0.6 * (1 - phase)
		end,
		stop = off,
	}
end

local ACTIONS: { [TripLogic.Mechanic]: Runner } = {
	Hold = holdAction,
	Slide = slideAction,
	Rhythm = rhythmAction,
}

function BuildDesk.open(session: Session)
	local colors = UIKit.colors
	local busy = false -- an action runs, or the server has not answered yet
	local waiting: PartId? = nil
	local parts: { [string]: boolean } = {}
	local cards: { [string]: TextButton } = {}
	local running: any = nil
	local finished = false

	local panel = UIKit.panel({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 8),
		Size = UDim2.new(0, PANEL, 1, -24),
		padding = 16,
		Active = true,
		radius = 28,
		shade = 0.8,
		shadow = 28,
		stroke = WHITE,
		strokeAlpha = 0.85,
		Parent = session.root,
	})
	session.add(UIKit.onEscape(session.close))
	UIKit.label({
		Size = UDim2.new(1, -120, 0, 48),
		Text = TEXT.title,
		TextSize = 26,
		TextWrapped = false,
		bold = true,
		Parent = panel,
	})
	local leave = UIKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(116, 48),
		Text = TEXT.leave,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
		kind = "ghost",
		key = "Q",
		Parent = panel,
	}, session.close)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.Parent = leave
	-- seven steps, one for each part
	local pips: { Frame } = {}
	for i = 1, #Steps.partOrder do
		pips[i] = box(panel, (i - 1) * 360 / 7, 60, 360 / 7 - 6, 6, colors.line, { r = 3 })
	end
	local body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(0, 80)
	body.Size = UDim2.new(1, 0, 1, -80)
	body.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	-- wider than the panel content, so the edges of the cards are not cut off
	list.Position = UDim2.fromOffset(-4, -4)
	list.Size = UDim2.new(1, 12, 1, 8)
	list.CanvasSize = UDim2.fromOffset(0, 4 * (CARD_H + CARD_GAP))
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = colors.grey
	list.Parent = body

	-- one line of text under the desk
	local speech = UIKit.panel({
		radius = 20,
		shadow = 20,
		stroke = WHITE,
		strokeAlpha = 0.85,
		Parent = session.root,
	})
	local speechText = UIKit.label({
		Position = UDim2.fromOffset(24, 0),
		Size = UDim2.new(1, -48, 1, 0),
		Text = TEXT.point,
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = speech,
	})
	local speechRun = 0
	local about: PartId? = nil -- the part under the mouse
	local talking = false
	local function showAbout()
		if not talking then
			speechText.Text = if about then Text.partHints[about] else TEXT.point
			speechText.TextColor3 = if about then colors.white else colors.muted
		end
	end
	local function say(text: string)
		speechRun += 1
		local run = speechRun
		talking = true
		speechText.Text = text
		speechText.TextColor3 = colors.white
		session.after(3.5, function()
			if speechRun == run then
				talking = false
				showAbout()
			end
		end)
	end
	showAbout()
	local middle = 0
	session.layout(function(width, height)
		local free = width - PANEL - 16
		local wide = math.min(free - 48, 640)
		middle = free / 2
		speech.Size = UDim2.fromOffset(wide, 72)
		speech.Position = UDim2.fromOffset((free - wide) / 2, height - 72 - 24)
	end)

	local function stopAction()
		if running then
			running.stop()
			running.page:Destroy()
			running = nil
			about = nil
			showAbout()
		end
		list.Visible = true
	end
	session.add(stopAction)

	local function place(id: PartId)
		waiting = id
		Store.send({ type = "PlacePart", part = id })
		-- the server always answers; this only covers a lost message
		session.after(5, function()
			if waiting == id then
				waiting = nil
				busy = false
				stopAction()
			end
		end)
	end

	local function startAction(id: PartId)
		busy = true
		list.Visible = false
		about = id
		showAbout()
		local page = Instance.new("Frame")
		page.BackgroundTransparency = 1
		page.Size = UDim2.fromScale(1, 1)
		page.Parent = body
		local picture = box(page, 0, 0, 360, 184, HEX("#2C4560"), { r = 18, to = HEX("#17222F") })
		drawDesk(picture, id, 1.9).Position = UDim2.fromOffset(36, 12)
		UIKit.label({
			Position = UDim2.fromOffset(0, 196),
			Size = UDim2.new(1, 0, 0, 36),
			Text = TEXT.names[id],
			TextSize = 32,
			bold = true,
			Parent = page,
		})
		local kind = TripLogic.mechanics[id]
		UIKit.label({
			Position = UDim2.fromOffset(0, 234),
			Size = UDim2.new(1, 0, 0, 52),
			Text = TEXT.action[kind],
			TextColor3 = colors.muted,
			TextSize = 22,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = page,
		})
		local area = Instance.new("Frame")
		area.BackgroundTransparency = 1
		area.Position = UDim2.fromOffset(0, 292)
		area.Size = UDim2.new(1, 0, 0, 224)
		area.Parent = page
		local action = ACTIONS[kind](area, function()
			place(id)
		end, say)
		running = { page = page, stop = action.stop, frame = action.frame }
	end
	session.frame(function(dt)
		if running then
			running.frame(dt)
		end
	end)

	local function pick(id: PartId, card: TextButton)
		if busy or finished then
			return
		end
		if TripLogic.nextPart(parts) == id then
			startAction(id)
			return
		end
		busy = true
		place(id) -- the server counts the mistake
		say(TEXT.wrong[id])
		Bus.fire("Sound", "wrong")
		card.BackgroundColor3 = colors.redDark
		UIKit.tween(card, 0.8, { BackgroundColor3 = colors.raised })
		UIKit.shake(card)
	end

	local clock = os.clock() * 1000
	local generator = Random.new(math.floor(clock))
	local shuffled = TripLogic.shuffled(Steps.partOrder, function()
		return generator:NextNumber() * 0.999999
	end)
	for i, id in shuffled do
		local x = 4 + (i - 1) % 2 * (CARD_W + CARD_GAP)
		local y = 4 + (i - 1) // 2 * (CARD_H + CARD_GAP)
		local last = i == #shuffled -- the seventh card fills its row
		local wide = if last then CARD_W * 2 + CARD_GAP else CARD_W
		-- what stays when the part is placed
		local slot = box(list, x, y, wide, CARD_H, colors.ink, { r = 16, t = 0.4, z = 0 })
		UIKit.icon("check", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(28, 28),
			color = colors.green,
			Parent = slot,
		})
		local card: TextButton
		card = UIKit.button({
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(wide, CARD_H),
			Text = "",
			kind = "secondary",
			radius = 16,
			shade = 0.8,
			Parent = list,
		}, function()
			pick(id, card)
		end)
		drawDesk(card, id, 0.98).Position = UDim2.fromOffset(wide / 2 - 74, 8)
		UIKit.label({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 8, 1, -4),
			Size = UDim2.new(1, -16, 0, 26),
			Text = TEXT.names[id],
			TextSize = 22,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = card,
		})
		card.MouseEnter:Connect(function()
			about = id
			showAbout()
		end)
		card.MouseLeave:Connect(function()
			if about == id and not busy then
				about = nil
				showAbout()
			end
		end)
		cards[id] = card
	end

	session.state(function(state, effects)
		local trip = state.trip
		if not trip then
			session.close()
			return
		end
		parts = trip.parts
		for id, card in cards do
			card.Visible = not parts[id]
		end
		for i, id in Steps.partOrder do
			pips[i].BackgroundColor3 = if parts[id] then colors.green else colors.line
		end
		local placed = false
		for _, effect in effects do
			placed = placed or effect.type == "PartPlaced"
		end
		if placed then
			say(TEXT.placed)
			Bus.fire("Sound", "correct")
		end
		-- any answer to our message ends the wait, a settings change in between does not
		if waiting and (parts[waiting] or #effects > 0) then
			waiting = nil
			busy = false
			stopAction()
		end
		if TripLogic.nextPart(parts) == nil and not finished then
			finished = true
			panel.Visible = false
			say(TEXT.finished)
			UIKit.burst(session.root, middle, 240, {
				count = 60,
				colors = { colors.red, colors.yellow, colors.white, colors.green },
				speed = 620,
				life = 1.6,
				size = 12,
			})
			Bus.fire("Sound", "done")
			session.after(2.2, session.close)
		end
	end)

	local view = deskView(
		1
			- (PANEL + 16)
				/ math.max(session.root.AbsoluteSize.X / UIKit.scaleOf(session.root.Parent :: ScreenGui), 640)
	)
	if view then
		session.focus(view)
	end
end

return BuildDesk
