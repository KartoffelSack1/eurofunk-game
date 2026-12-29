--!strict
--[[
Building the desk in Musterstadt. BuildDesk.open(session), session comes from Trip.luau.
Left: free view of the real desk. Right: the parts as shuffled cards. Right card -> small action
(hold, slide or tap the beat, see TripLogic) -> PlacePart. World shows the 3D part from the state.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
		Hold = "Hold the button until all 4 bolts are tight.",
		Slide = "Slide the part all the way in. It is heavy.",
		Rhythm = "Tap when the ring meets the circle. 4 times.",
	} :: { [TripLogic.Mechanic]: string },
	hold = "Hold",
	tap = "Tap",
	early = "Almost. Wait for the ring.",
	placed = "Fits!",
	finished = "The desk stands. The goblin would nod.",
}
local PANEL = 300 -- width of the side panel
local FOV = 70

local BuildDesk = {}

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
	local box, size = desk:GetBoundingBox()
	local middle = box.Position
	-- the operator sits on the side where the keyboard is, seen from the monitors
	local front = box.LookVector * -1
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

type Runner = (parent: Frame, done: () -> (), say: (string) -> ()) -> { frame: (dt: number) -> (), stop: () -> () }

local function holdAction(parent: Frame, done: () -> ()): any
	local holding, progress, finished = false, 0, false
	local fills: { (number) -> () } = {}
	for i = 1, TripLogic.BOLTS do
		local _, set = UIKit.bar({
			Position = UDim2.new((i - 1) / TripLogic.BOLTS, 4, 0, 8),
			Size = UDim2.new(1 / TripLogic.BOLTS, -8, 0, 14),
			Parent = parent,
		}, 0)
		fills[i] = set
	end
	local button = UIKit.button({
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.new(1, 0, 0, 72),
		Text = TEXT.hold,
		TextSize = 22,
		Parent = parent,
	})
	local off = UIKit.drag(button, {
		began = function()
			holding = true
		end,
		ended = function()
			holding = false
		end,
	})
	local drawn = -1
	return {
		frame = function(dt: number)
			if finished then
				return
			end
			local before = math.floor(progress)
			progress = TripLogic.hold(progress, holding, dt)
			-- a bar only needs a new tween when it has visibly moved
			if math.abs(progress - drawn) > 0.04 or progress >= TripLogic.BOLTS then
				drawn = progress
				for i, set in fills do
					set(math.clamp(progress - (i - 1), 0, 1))
				end
			end
			if math.floor(progress) > before then
				Bus.fire("Sound", "plug")
			end
			if progress >= TripLogic.BOLTS then
				finished = true
				done()
			end
		end,
		stop = off,
	}
end

local function slideAction(parent: Frame, done: () -> ()): any
	local position, target, finished, notch = 0, 0, false, 0
	local HANDLE = 72
	local rail = UIKit.panel({
		Active = true,
		BackgroundColor3 = UIKit.colors.cardSoft,
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 0, 72),
		Parent = parent,
	})
	-- the empty place at the end of the rail
	UIKit.panel({
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(HANDLE, 72),
		stroke = UIKit.colors.green,
		Parent = rail,
	})
	local handle = UIKit.panel({
		BackgroundColor3 = UIKit.colors.red,
		Size = UDim2.fromOffset(HANDLE, 72),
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
				done()
			end
		end,
		stop = off,
	}
end

local function rhythmAction(parent: Frame, done: () -> (), say: (string) -> ()): any
	local elapsed, hits, lastBeat, finished = 0, 0, -1, false
	local relaxed = UIKit.reducedMotion()
	local SIZE = 88
	local dots: { Frame } = {}
	local button = UIKit.button({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(SIZE, SIZE),
		Text = TEXT.tap,
		radius = SIZE / 2,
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
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, (i - (TripLogic.HITS + 1) / 2) * 24, 1, 0),
			Size = UDim2.fromOffset(14, 14),
			radius = 7,
			Parent = parent,
		})
	end
	-- InputBegan, not Activated: the beat counts when the finger comes down
	local off = UIKit.drag(button, {
		began = function()
			if finished then
				return
			end
			local beat = TripLogic.tap(elapsed, relaxed)
			if beat and beat > lastBeat then
				lastBeat = beat
				hits += 1
				dots[hits].BackgroundColor3 = UIKit.colors.green
				Bus.fire("Sound", "plug")
				if hits >= TripLogic.HITS then
					finished = true
					done()
				end
			elseif not beat then
				say(TEXT.early)
			end
		end,
	})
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
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.new(0, PANEL, 1, -16),
		padding = 12,
		Active = true,
		Parent = session.root,
	})
	UIKit.label({ Size = UDim2.new(1, -84, 0, 44), Text = TEXT.title, bold = true, Parent = panel })
	UIKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(78, 44),
		Text = TEXT.leave,
		TextSize = 16,
		kind = "secondary",
		Parent = panel,
	}, session.close)
	local body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(0, 62)
	body.Size = UDim2.new(1, 0, 1, -62)
	body.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.fromScale(1, 1)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = colors.grey
	list.Parent = body
	local order = Instance.new("UIListLayout")
	order.Padding = UDim.new(0, 8)
	order.SortOrder = Enum.SortOrder.LayoutOrder
	order.Parent = list

	-- one line of text under the desk
	local speech = UIKit.panel({ Visible = false, Parent = session.root })
	local speechText = UIKit.label({
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = speech,
	})
	local speechRun = 0
	local function say(text: string)
		speechRun += 1
		local run = speechRun
		speechText.Text = text
		speech.Visible = true
		session.after(3.5, function()
			if speechRun == run then
				speech.Visible = false
			end
		end)
	end
	session.layout(function(width)
		local free = width - PANEL - 8
		speech.Size = UDim2.fromOffset(math.min(free - 24, 420), 60)
		speech.Position = UDim2.fromOffset((free - math.min(free - 24, 420)) / 2, 12)
	end)

	local function stopAction()
		if running then
			running.stop()
			running.page:Destroy()
			running = nil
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
		local page = Instance.new("Frame")
		page.BackgroundTransparency = 1
		page.Size = UDim2.fromScale(1, 1)
		page.Parent = body
		UIKit.label({ Text = TEXT.names[id], TextSize = 22, bold = true, Parent = page })
		local kind = TripLogic.mechanics[id]
		UIKit.label({
			Position = UDim2.fromOffset(0, 28),
			Size = UDim2.new(1, 0, 0, 46),
			Text = TEXT.action[kind],
			TextColor3 = colors.muted,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = page,
		})
		local area = Instance.new("Frame")
		area.BackgroundTransparency = 1
		area.Position = UDim2.fromOffset(0, 80)
		area.Size = UDim2.new(1, 0, 0, 126)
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
		UIKit.tween(card, 0.8, { BackgroundColor3 = colors.cardSoft })
	end

	local clock = os.clock() * 1000
	local generator = Random.new(math.floor(clock))
	local shuffled = TripLogic.shuffled(Steps.partOrder, function()
		return generator:NextNumber() * 0.999999
	end)
	for i, id in shuffled do
		local card: TextButton
		card = UIKit.button({
			LayoutOrder = i,
			Size = UDim2.new(1, -10, 0, 86),
			Text = "",
			kind = "secondary",
			Parent = list,
		}, function()
			pick(id, card)
		end)
		UIKit.label({
			Position = UDim2.fromOffset(12, 6),
			Size = UDim2.new(1, -24, 0, 24),
			Text = TEXT.names[id],
			bold = true,
			Parent = card,
		})
		UIKit.label({
			Position = UDim2.fromOffset(12, 30),
			Size = UDim2.new(1, -20, 0, 50),
			Text = Text.partHints[id],
			TextColor3 = colors.muted,
			TextSize = 16,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = card,
		})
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
			Bus.fire("Sound", "done")
			session.after(2.2, session.close)
		end
	end)

	local view = deskView(1 - (PANEL + 8) / math.max(session.root.AbsoluteSize.X / UIKit.scaleOf(session.root.Parent :: ScreenGui), 640))
	if view then
		session.focus(view)
	end
end

return BuildDesk
