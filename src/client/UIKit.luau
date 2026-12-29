--!strict
--[[
UIKit: the look of the game. Near-black cards, white text, one red accent.

SIZES. All offsets are "design pixels". Each screen has a UIScale: 1 on phones, 1.5 at 1920x1080.
Design for the smallest free area: 640 x 302 (a 640x360 phone minus the Roblox top bar).
On PC the free area is about 1280 x 681.

  UIKit.screen(name, order) -> ScreenGui      safe insets, scaling, survives respawn
      orders: HUD 10, prompts/dialog 20, phone 30, minigames 40, result 50, toast 60
  UIKit.dim(gui) -> TextButton                dark full-screen backdrop that swallows clicks
  UIKit.onLayout(gui, fn(w, h))               runs now and on each resize, free area in design pixels
  UIKit.scaleOf(gui) -> number                screen pixels per design pixel (for AbsolutePosition maths)

PROPS. `props` holds normal Roblox properties (Size, Position, Parent, ...) plus lower-case extras:
  radius = number        corner radius (panel and button default 12, 0 = square)
  stroke = Color3        1 px outline
  padding = number       same inner space on all sides
  bold = true            label/button text weight

  UIKit.panel(props) -> Frame                 near-black card
  UIKit.label(props) -> TextLabel             white, left aligned, wrapped; TextSize is never below 16
  UIKit.button(props, onClick) -> TextButton  extra: kind = "primary" (red) | "secondary" | "quiet" | "ghost"
      plays "click" on its own; at least 56 high on touch, 44 on PC
  UIKit.setEnabled(button, on)                greys the button out and blocks clicks
  UIKit.icon(name, props) -> Frame            drawn icon, props.color; default 24x24. Names:
      coin check close lock phone laptop list career sliders star radio arrow warning
  UIKit.tint(icon, color)
  UIKit.slider(props, value, onChange(value, done)) -> Frame, set(value)      value 0..1
  UIKit.toggle(props, on, onChange(on)) -> TextButton, set(on)
  UIKit.bar(props, value) -> Frame, set(value)                                progress bar 0..1

MOTION. All of these follow reduced motion.
  UIKit.tween(inst, seconds, goals, style?, direction?) -> Tween    instant with reduced motion
  UIKit.shake(guiObject)
  UIKit.count(label, from, to, seconds, format(n) -> string)
  UIKit.reducedMotion() -> boolean

INPUT
  UIKit.drag(guiObject, { began, moved, ended }) -> off    mouse and touch. Each callback gets a
      Vector2 in the same space as AbsolutePosition. Use Active = true on the object.
      `ended` always comes, also when the mouse is released outside the window.
  UIKit.isTouch() -> boolean
  UIKit.money(n) -> "1,250 €"
  UIKit.setBusy(owner, on)     optional: like Bus.fire("UiBusy", on), but several screens can be open at once

  UIKit.colors: card cardSoft line white muted red redDark green yellow grey black
  UIKit.sizes:  radius gap pad small(16) body(18) title(22) big(32) touch(56)
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Bus = require(script.Parent.Bus)
local Store = require(script.Parent.Store)

type Props = { [string]: any }

local UIKit = {}

UIKit.colors = {
	card = Color3.fromHex("#14171B"),
	cardSoft = Color3.fromHex("#242930"),
	line = Color3.fromHex("#3A414B"),
	white = Color3.fromHex("#FFFFFF"),
	muted = Color3.fromHex("#B4BBC4"),
	red = Color3.fromHex("#E4003B"),
	redDark = Color3.fromHex("#A8002C"),
	green = Color3.fromHex("#3DD68C"),
	yellow = Color3.fromHex("#FFC83D"),
	grey = Color3.fromHex("#8A9099"),
	black = Color3.fromHex("#050607"),
}
UIKit.sizes = {
	radius = 12,
	gap = 8,
	pad = 12,
	small = 16,
	body = 18,
	title = 22,
	big = 32,
	touch = 56,
}
UIKit.font = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Regular)
UIKit.fontBold = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)

local colors = UIKit.colors
local EXTRAS = { radius = true, stroke = true, padding = true, bold = true, kind = true, color = true }

local function apply(inst: Instance, defaults: Props, props: Props, radius: number)
	for key, value in defaults do
		if props[key] == nil then
			(inst :: any)[key] = value
		end
	end
	for key, value in props do
		if key ~= "Parent" and not EXTRAS[key] then
			(inst :: any)[key] = value
		end
	end
	local r = props.radius or radius
	if r > 0 then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, r)
		corner.Parent = inst
	end
	if props.stroke then
		local stroke = Instance.new("UIStroke")
		stroke.Color = props.stroke
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = inst
	end
	if props.padding then
		local pad = UDim.new(0, props.padding)
		local padding = Instance.new("UIPadding")
		padding.PaddingTop, padding.PaddingBottom = pad, pad
		padding.PaddingLeft, padding.PaddingRight = pad, pad
		padding.Parent = inst
	end
	inst.Parent = props.Parent
end

function UIKit.isTouch(): boolean
	return UserInputService.TouchEnabled
end

function UIKit.reducedMotion(): boolean
	local state = Store.get()
	return GuiService.ReducedMotionEnabled or (state ~= nil and state.settings.reducedMotion)
end

function UIKit.money(n: number): string
	local text = string.format("%d", math.floor(n + 0.5))
	local grouped = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (grouped:gsub("^(%-?),", "%1")) .. " €"
end

-- "UiBusy" is one boolean for many screens. Owners registered here keep it true until all are closed.
-- `othersBusy` is what the modules that fire UiBusy directly said last.
local owners: { [string]: boolean } = {}
local othersBusy = false
local emitting = false

local function emitBusy()
	emitting = true
	Bus.fire("UiBusy", othersBusy or next(owners) ~= nil)
	emitting = false
end

Bus.on("UiBusy", function(on)
	if emitting then
		return
	end
	othersBusy = on == true
	if not othersBusy and next(owners) ~= nil then
		task.defer(emitBusy)
	end
end)

function UIKit.setBusy(owner: string, on: boolean)
	owners[owner] = if on then true else nil
	emitBusy()
end

function UIKit.othersBusy(): boolean
	return othersBusy
end

function UIKit.isBusy(): boolean
	return othersBusy or next(owners) ~= nil
end

-- Screens ------------------------------------------------------------------------------------

local function wantedScale(): number
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return math.clamp(math.min(size.X / 1280, size.Y / 720), 1, 3)
end

local function onViewport(fn: () -> ())
	local sizeChanged: RBXScriptConnection? = nil
	local function hook()
		if sizeChanged then
			sizeChanged:Disconnect()
		end
		local camera = workspace.CurrentCamera
		if camera then
			sizeChanged = camera:GetPropertyChangedSignal("ViewportSize"):Connect(fn)
		end
		fn()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hook)
	hook()
end

function UIKit.screen(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = order
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ClipToDeviceSafeArea = false
	local scale = Instance.new("UIScale")
	scale.Name = "ScreenScale"
	scale.Parent = gui
	onViewport(function()
		scale.Scale = wantedScale()
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

function UIKit.scaleOf(gui: ScreenGui): number
	local scale = gui:FindFirstChildOfClass("UIScale")
	return if scale then scale.Scale else 1
end

function UIKit.onLayout(gui: ScreenGui, fn: (width: number, height: number) -> ())
	local function run()
		local size = gui.AbsoluteSize / UIKit.scaleOf(gui)
		if size.X > 1 and size.Y > 1 then
			fn(size.X, size.Y)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(run)
	local scale = gui:FindFirstChildOfClass("UIScale")
	if scale then
		scale:GetPropertyChangedSignal("Scale"):Connect(run)
	end
	run()
end

function UIKit.dim(gui: ScreenGui): TextButton
	local dim = Instance.new("TextButton")
	dim.Name = "Dim"
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.Selectable = false
	dim.BackgroundColor3 = colors.black
	dim.BackgroundTransparency = 0.4
	dim.BorderSizePixel = 0
	-- reaches past the safe area so the top bar strip is dark too
	dim.Position = UDim2.fromOffset(-300, -300)
	dim.Size = UDim2.new(1, 600, 1, 600)
	dim.ZIndex = 0
	dim.Parent = gui
	return dim
end

-- Building blocks ----------------------------------------------------------------------------

function UIKit.panel(props: Props): Frame
	local frame = Instance.new("Frame")
	apply(frame, { BackgroundColor3 = colors.card, BorderSizePixel = 0 }, props, UIKit.sizes.radius)
	return frame
end

function UIKit.label(props: Props): TextLabel
	local label = Instance.new("TextLabel")
	apply(label, {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		FontFace = if props.bold then UIKit.fontBold else UIKit.font,
		Size = UDim2.new(1, 0, 0, 24),
		Text = "",
		TextColor3 = colors.white,
		TextSize = UIKit.sizes.body,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, props, 0)
	label.TextSize = math.max(label.TextSize, 16)
	return label
end

local KINDS: { [string]: { base: Color3, hover: Color3, press: Color3 } } = {
	primary = { base = colors.red, hover = Color3.fromHex("#C90034"), press = colors.redDark },
	secondary = { base = colors.cardSoft, hover = colors.line, press = colors.card },
	quiet = { base = colors.line, hover = Color3.fromHex("#4A525E"), press = colors.cardSoft },
	ghost = { base = colors.card, hover = colors.cardSoft, press = colors.black },
}

function UIKit.setEnabled(button: TextButton, on: boolean)
	button:SetAttribute("Disabled", not on)
	button.Active = on
	button.Selectable = on
	button.TextColor3 = if on then colors.white else colors.muted
	local look = KINDS[button:GetAttribute("Kind") :: string] or KINDS.primary
	-- a tween, so it replaces a hover tween that is still running
	UIKit.tween(button, 0.1, { BackgroundColor3 = if on then look.base else colors.cardSoft })
end

function UIKit.button(props: Props, onClick: (() -> ())?): TextButton
	local button = Instance.new("TextButton")
	local kind: string = props.kind or "primary"
	local look = KINDS[kind] or KINDS.primary
	apply(button, {
		AutoButtonColor = false,
		BackgroundColor3 = look.base,
		BorderSizePixel = 0,
		FontFace = UIKit.fontBold,
		Size = UDim2.fromOffset(160, UIKit.sizes.touch),
		Text = "",
		TextColor3 = colors.white,
		TextSize = UIKit.sizes.body,
	}, props, UIKit.sizes.radius)
	button.TextSize = math.max(button.TextSize, 16)
	button:SetAttribute("Kind", kind)

	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(44, if UIKit.isTouch() then UIKit.sizes.touch else 44)
	limit.Parent = button

	-- "Kind" may change later, so look it up each time
	local function paint(state: "base" | "hover" | "press")
		if not button:GetAttribute("Disabled") then
			local now = KINDS[button:GetAttribute("Kind") :: string] or KINDS.primary
			UIKit.tween(button, 0.1, {
				BackgroundColor3 = if state == "base"
					then now.base
					elseif state == "hover" then now.hover
					else now.press,
			})
		end
	end
	button.MouseEnter:Connect(function()
		if not UserInputService.TouchEnabled then
			paint("hover")
		end
	end)
	button.MouseLeave:Connect(function()
		paint("base")
	end)
	button.MouseButton1Down:Connect(function()
		paint("press")
	end)
	button.MouseButton1Up:Connect(function()
		paint("base")
	end)
	button.Activated:Connect(function()
		if button:GetAttribute("Disabled") then
			return
		end
		Bus.fire("Sound", "click")
		if onClick then
			onClick()
		end
	end)
	return button
end

-- Icons are drawn from frames, so they need no uploaded images. Numbers are 0..1 of the icon box.
type Shape = { x: number, y: number, w: number, h: number, r: number?, rot: number?, line: boolean? }
local ICONS: { [string]: { Shape } } = {
	check = {
		{ x = 0.3, y = 0.6, w = 0.36, h = 0.14, rot = 45, r = 1 },
		{ x = 0.6, y = 0.48, w = 0.66, h = 0.14, rot = -50, r = 1 },
	},
	close = {
		{ x = 0.5, y = 0.5, w = 0.9, h = 0.13, rot = 45, r = 1 },
		{ x = 0.5, y = 0.5, w = 0.9, h = 0.13, rot = -45, r = 1 },
	},
	lock = {
		{ x = 0.5, y = 0.36, w = 0.42, h = 0.5, r = 0.5, line = true },
		{ x = 0.5, y = 0.68, w = 0.74, h = 0.5, r = 0.2 },
	},
	phone = {
		{ x = 0.5, y = 0.5, w = 0.54, h = 0.92, r = 0.2, line = true },
		{ x = 0.5, y = 0.78, w = 0.2, h = 0.07, r = 1 },
	},
	laptop = {
		{ x = 0.5, y = 0.4, w = 0.7, h = 0.52, r = 0.15, line = true },
		{ x = 0.5, y = 0.8, w = 1, h = 0.12, r = 1 },
	},
	list = {
		{ x = 0.12, y = 0.2, w = 0.16, h = 0.16, r = 1 },
		{ x = 0.12, y = 0.5, w = 0.16, h = 0.16, r = 1 },
		{ x = 0.12, y = 0.8, w = 0.16, h = 0.16, r = 1 },
		{ x = 0.65, y = 0.2, w = 0.66, h = 0.12, r = 1 },
		{ x = 0.65, y = 0.5, w = 0.66, h = 0.12, r = 1 },
		{ x = 0.65, y = 0.8, w = 0.66, h = 0.12, r = 1 },
	},
	career = {
		{ x = 0.18, y = 0.76, w = 0.24, h = 0.36, r = 0.2 },
		{ x = 0.5, y = 0.62, w = 0.24, h = 0.64, r = 0.2 },
		{ x = 0.82, y = 0.48, w = 0.24, h = 0.92, r = 0.2 },
	},
	sliders = {
		{ x = 0.5, y = 0.28, w = 1, h = 0.1, r = 1 },
		{ x = 0.5, y = 0.72, w = 1, h = 0.1, r = 1 },
		{ x = 0.7, y = 0.28, w = 0.3, h = 0.3, r = 1 },
		{ x = 0.3, y = 0.72, w = 0.3, h = 0.3, r = 1 },
	},
	radio = {
		{ x = 0.5, y = 0.62, w = 0.5, h = 0.72, r = 0.2, line = true },
		{ x = 0.32, y = 0.16, w = 0.1, h = 0.32, r = 1 },
		{ x = 0.5, y = 0.5, w = 0.26, h = 0.12, r = 0.3 },
	},
	arrow = {
		{ x = 0.54, y = 0.32, w = 0.56, h = 0.14, rot = 45, r = 1 },
		{ x = 0.54, y = 0.66, w = 0.56, h = 0.14, rot = -45, r = 1 },
	},
	warning = {
		{ x = 0.5, y = 0.38, w = 0.16, h = 0.6, r = 1 },
		{ x = 0.5, y = 0.86, w = 0.18, h = 0.18, r = 1 },
	},
	coin = { { x = 0.5, y = 0.5, w = 1, h = 1, r = 1 } },
	star = {},
}
local GLYPHS = { coin = "€", star = "★" }

function UIKit.tint(icon: Instance, color: Color3)
	for _, child in icon:GetDescendants() do
		local role = child:GetAttribute("Tint")
		if role == "fill" and child:IsA("Frame") then
			child.BackgroundColor3 = color
		elseif role == "line" and child:IsA("UIStroke") then
			child.Color = color
		elseif role == "text" and child:IsA("TextLabel") then
			child.TextColor3 = color
		end
	end
end

function UIKit.icon(name: string, props: Props?): Frame
	local given: Props = props or {}
	local box = Instance.new("Frame")
	box.Name = "Icon_" .. name
	apply(box, { BackgroundTransparency = 1, Size = UDim2.fromOffset(24, 24) }, given, 0)
	for _, shape in ICONS[name] or ICONS.warning do
		local bit = Instance.new("Frame")
		bit.AnchorPoint = Vector2.new(0.5, 0.5)
		bit.Position = UDim2.fromScale(shape.x, shape.y)
		bit.Size = UDim2.fromScale(shape.w, shape.h)
		bit.Rotation = shape.rot or 0
		bit.BorderSizePixel = 0
		if shape.r then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(shape.r, 0)
			corner.Parent = bit
		end
		if shape.line then
			bit.BackgroundTransparency = 1
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 2
			stroke:SetAttribute("Tint", "line")
			stroke.Parent = bit
		else
			bit:SetAttribute("Tint", "fill")
		end
		bit.Parent = box
	end
	local glyph = (GLYPHS :: { [string]: string })[name]
	if glyph then
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(1, 1)
		text.FontFace = UIKit.fontBold
		text.Text = glyph
		text.TextScaled = true
		text.TextColor3 = colors.card
		if name == "star" then
			text:SetAttribute("Tint", "text")
		end
		text.Parent = box
	end
	UIKit.tint(box, given.color or if name == "coin" or name == "star" then colors.yellow else colors.white)
	return box
end

-- Motion -------------------------------------------------------------------------------------

function UIKit.tween(
	inst: Instance,
	seconds: number,
	goals: Props,
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
): Tween
	local info = TweenInfo.new(
		if UIKit.reducedMotion() then 0 else seconds,
		style or Enum.EasingStyle.Quad,
		direction or Enum.EasingDirection.Out
	)
	local tween = TweenService:Create(inst, info, goals)
	tween:Play()
	return tween
end

-- With reduced motion nothing moves; callers also show a text, so no information is lost.
local shaking: { [GuiObject]: boolean } = {}
function UIKit.shake(object: GuiObject)
	if shaking[object] or UIKit.reducedMotion() then
		return
	end
	shaking[object] = true
	local home = object.Position
	task.spawn(function()
		for _, x in { 8, -8, 6, -6, 3, 0 } do
			UIKit.tween(object, 0.045, { Position = home + UDim2.fromOffset(x, 0) })
			task.wait(0.05)
		end
		object.Position = home
		shaking[object] = nil
	end)
end

local countRun: { [TextLabel]: number } = {}
function UIKit.count(
	label: TextLabel,
	from: number,
	to: number,
	seconds: number,
	format: ((n: number) -> string)?
)
	local show = format or function(n: number): string
		return tostring(n)
	end
	local run = (countRun[label] or 0) + 1
	countRun[label] = run
	if from == to or UIKit.reducedMotion() then
		label.Text = show(to)
		countRun[label] = nil
		return
	end
	task.spawn(function()
		local start = os.clock()
		while countRun[label] == run and label.Parent do
			local t = math.min((os.clock() - start) / seconds, 1)
			label.Text = show(math.floor(from + (to - from) * (1 - (1 - t) ^ 3) + 0.5))
			if t >= 1 then
				break
			end
			task.wait()
		end
		if countRun[label] == run then
			countRun[label] = nil
		end
	end)
end

-- Input --------------------------------------------------------------------------------------

export type DragHandlers = {
	began: ((position: Vector2) -> ())?,
	moved: ((position: Vector2) -> ())?,
	ended: ((position: Vector2) -> ())?,
}

-- Follows one pointer from press to release; a second finger is ignored. `ended` runs exactly once per
-- `began`, also when no InputEnded comes: mouse released outside the window, or window focus lost.
function UIKit.drag(object: GuiObject, on: DragHandlers): () -> ()
	local active: InputObject? = nil
	local touch = false
	local last = Vector2.zero
	local seenPressed = false
	local lostFrames = 0
	local function at(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y)
	end
	local function finish()
		if active then
			active = nil
			if on.ended then
				on.ended(last)
			end
		end
	end
	-- A mouse reports press, movement and release with different InputObjects; a touch keeps its own.
	local function follows(input: InputObject, mouseType: Enum.UserInputType): boolean
		return active ~= nil and (input == active or (not touch and input.UserInputType == mouseType))
	end
	local function released(input: InputObject): boolean
		if touch then
			local state = input.UserInputState
			return state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel
		end
		local pressed = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		seenPressed = seenPressed or pressed
		return seenPressed and not pressed
	end
	local connections = {
		object.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
				return
			end
			local old = active
			if old then
				-- a new mouse press, or a finger that is already up, means that the old release got lost
				local lost = if touch then released(old) else kind == Enum.UserInputType.MouseButton1
				if not lost then
					return
				end
				finish()
			end
			active = input
			touch = kind == Enum.UserInputType.Touch
			last = at(input)
			seenPressed, lostFrames = false, 0
			if on.began then
				on.began(last)
			end
		end),
		UserInputService.InputChanged:Connect(function(input)
			if follows(input, Enum.UserInputType.MouseMovement) then
				last = at(input)
				if on.moved then
					on.moved(last)
				end
			end
		end),
		UserInputService.InputEnded:Connect(function(input)
			if follows(input, Enum.UserInputType.MouseButton1) then
				last = at(input)
				finish()
			end
		end),
		UserInputService.WindowFocusReleased:Connect(finish),
		RunService.RenderStepped:Connect(function()
			local input = active
			if input then
				-- one more frame of patience: a normal InputEnded may still be on its way
				lostFrames = if released(input) then lostFrames + 1 else 0
				if lostFrames >= 2 then
					finish()
				end
			end
		end),
	}
	local function off()
		active = nil
		for _, connection in connections do
			connection:Disconnect()
		end
	end
	table.insert(connections, object.Destroying:Connect(off))
	return off
end

-- Controls -----------------------------------------------------------------------------------

function UIKit.bar(props: Props, value: number): (Frame, (value: number) -> ())
	local track = Instance.new("Frame")
	apply(track, {
		BackgroundColor3 = colors.line,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 6),
	}, props, 3)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = colors.red
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(math.clamp(value, 0, 1), 1)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = fill
	fill.Parent = track
	return track,
		function(new: number)
			UIKit.tween(fill, 0.4, { Size = UDim2.fromScale(math.clamp(new, 0, 1), 1) })
		end
end

function UIKit.slider(
	props: Props,
	value: number,
	onChange: (value: number, done: boolean) -> ()
): (Frame, (value: number) -> ())
	local KNOB = 28
	local area = Instance.new("Frame")
	apply(area, {
		Active = true,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, UIKit.sizes.touch),
	}, props, 0)
	local rail = Instance.new("Frame")
	rail.AnchorPoint = Vector2.new(0, 0.5)
	rail.Position = UDim2.new(0, KNOB / 2, 0.5, 0)
	rail.Size = UDim2.new(1, -KNOB, 0, 8)
	rail.BackgroundTransparency = 1
	rail.Parent = area
	local _, setFill = UIKit.bar({ Size = UDim2.fromScale(1, 1), radius = 4, Parent = rail }, value)
	local fill = rail:FindFirstChild("Fill", true) :: Frame
	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.fromOffset(KNOB, KNOB)
	knob.BackgroundColor3 = colors.white
	knob.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = knob
	knob.Parent = rail

	local now = math.clamp(value, 0, 1)
	local dragging = false
	local function draw()
		knob.Position = UDim2.fromScale(now, 0.5)
		fill.Size = UDim2.fromScale(now, 1)
	end
	local function move(position: Vector2, done: boolean)
		now = math.clamp((position.X - rail.AbsolutePosition.X) / math.max(rail.AbsoluteSize.X, 1), 0, 1)
		draw()
		onChange(now, done)
	end
	UIKit.drag(area, {
		began = function(position)
			dragging = true
			move(position, false)
		end,
		moved = function(position)
			move(position, false)
		end,
		ended = function(position)
			dragging = false
			move(position, true)
		end,
	})
	draw()
	return area,
		function(new: number)
			-- never pull the knob out of the player's finger
			if not dragging then
				now = math.clamp(new, 0, 1)
				setFill(now)
				knob.Position = UDim2.fromScale(now, 0.5)
			end
		end
end

function UIKit.toggle(
	props: Props,
	on: boolean,
	onChange: (on: boolean) -> ()
): (TextButton, (on: boolean) -> ())
	local value = on
	local knob: Frame
	local pill: Frame
	local function draw()
		UIKit.tween(pill, 0.15, { BackgroundColor3 = if value then colors.red else colors.line })
		UIKit.tween(
			knob,
			0.15,
			{ Position = UDim2.new(if value then 1 else 0, if value then -16 else 16, 0.5, 0) }
		)
	end
	local full = table.clone(props)
	full.Text = ""
	full.BackgroundTransparency = 1
	full.Size = props.Size or UDim2.fromOffset(64, UIKit.sizes.touch)
	local button = UIKit.button(full, function()
		value = not value
		draw()
		onChange(value)
	end)
	pill = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(56, 32),
		radius = 16,
		Parent = button,
	})
	knob = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = colors.white,
		Size = UDim2.fromOffset(24, 24),
		radius = 12,
		Parent = pill,
	})
	draw()
	return button, function(new: boolean)
		if new ~= value then
			value = new
			draw()
		end
	end
end

return UIKit
