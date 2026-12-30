--!strict
--[[
UIKit: the look of the game. Graphite surfaces, white text, one red accent for the main action only.

SIZES. All offsets are "design pixels". Each screen has a UIScale: 1 at 1280x720, 1.5 at 1920x1080, 2 at 2560x1440.
The free area below the Roblox top bar is about 1280 x 662 at 720p and 1280 x 681 at 1080p.
Spacing goes in steps of 8. A Roblox TextSize is the height of the whole line, so 20 looks like 13 px in CSS.

  UIKit.screen(name, order) -> ScreenGui      safe insets, scaling, survives respawn
      orders: HUD 10, prompts/dialog 20, phone 30, minigames 40, result 50, toast 60
  UIKit.dim(gui) -> TextButton                dark full-screen backdrop that swallows clicks
  UIKit.onLayout(gui, fn(w, h))               runs now and on each resize, free area in design pixels
  UIKit.scaleOf(gui) -> number                screen pixels per design pixel (for AbsolutePosition maths)

PROPS. `props` holds normal Roblox properties (Size, Position, Parent, ...) plus lower-case extras:
  radius = number        corner radius (panel and button default 12, 0 = square)
  stroke = Color3        1 px outline; strokeAlpha = its transparency
  shade = number         soft gradient, the bottom has this share of the brightness (0.85 = a little darker)
  shadow = number        soft shadow that reaches so many pixels
  padding = number       same inner space on all sides
  bold = true            label/button text weight; heavy = true for the biggest numbers

  UIKit.panel(props) -> Frame                 graphite card
  UIKit.label(props) -> TextLabel             white, left aligned, wrapped; TextSize is never below 16
  UIKit.button(props, onClick) -> TextButton  extra: kind = "primary" (red) | "good" (green) | "secondary" | "quiet" | "ghost",
                                              key = "E" shows a key cap at the right edge
  UIKit.setEnabled(button, on)                greys the button out and blocks clicks
  UIKit.keycap(text, props) -> Frame          a small keyboard key
  UIKit.icon(name, props) -> Frame            drawn icon, props.color; default 24x24. Names:
      coin check close lock phone laptop list career sliders star radio arrow back warning clock chip dumbbell
      mic speaker home certificate cup code tool flame up down pin bolt calendar
      contract team server academy cable power wall mountain moon globe folder chair cap
  UIKit.tint(icon, color)
  UIKit.slider(props, value, onChange(value, done)) -> Frame, set(value)      value 0..1
  UIKit.toggle(props, on, onChange(on)) -> TextButton, set(on)
  UIKit.bar(props, value) -> Frame, set(value)                                progress bar 0..1

SCREENS OF THE JOBS
  UIKit.topBar(parent, { title, hint, leave, onLeave, name }) -> { bar, title, hint, say(text, color?) }
  UIKit.holdStill(owner, on)                  no walking while a screen is open
  UIKit.onEscape(fn) -> off                   Q or Esc closes the newest screen

DRAWING. Pictures are made of frames, no uploads needed.
  UIKit.box(parent, x, y, w, h, color, opts?) -> Frame     opts: r radius px, rr radius share, rot, t transparency,
      z, to = second colour (gradient, dir = angle), fade = { from, to } transparency, stroke, sw, st, c = centred
  UIKit.glow(parent, x, y, size, color, strength, z)        soft round light
  UIKit.cable(parent, color, thick) -> holder, draw(ax, ay, bx, by, sag)
  UIKit.portrait(id, props) -> Frame, talk(on)               id = NPC id, "Flurfunk" or "Trudi"

MOTION. All of these follow reduced motion.
  UIKit.tween(inst, seconds, goals, style?, direction?) -> Tween    instant with reduced motion
  UIKit.shake(guiObject)
  UIKit.burst(parent, x, y, { count, colors, speed, life, size, gravity, up, z })   sparks and confetti
  UIKit.count(label, from, to, seconds, format(n) -> string)
  UIKit.reducedMotion() -> boolean

INPUT
  UIKit.drag(guiObject, { began, moved, ended }) -> off    Each callback gets a Vector2 in the same space as
      AbsolutePosition. Use Active = true on the object. `ended` always comes, also when the mouse is
      released outside the window.
  UIKit.money(n) -> "1,250 €"
  UIKit.moneyShort(n) -> the same up to 99,999 €, then "125.3k €", "4.20M €" (k M B T Qa): for narrow places
  UIKit.setBusy(owner, on)     optional: like Bus.fire("UiBusy", on), but several screens can be open at once

  UIKit.colors: ink card cardSoft raised line white muted red redDark green yellow grey black
  UIKit.type:   small(18) body(20) lead(24) title(30) big(44) huge(64)
  UIKit.sizes:  old names, still used by the world signs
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
	ink = Color3.fromHex("#0E1115"),
	card = Color3.fromHex("#1A1D21"),
	cardSoft = Color3.fromHex("#262B32"),
	raised = Color3.fromHex("#323943"),
	line = Color3.fromHex("#414A56"),
	white = Color3.fromHex("#FFFFFF"),
	muted = Color3.fromHex("#B6BEC8"),
	red = Color3.fromHex("#E4003B"),
	redDark = Color3.fromHex("#A8002C"),
	green = Color3.fromHex("#3DD68C"),
	yellow = Color3.fromHex("#FFC83D"),
	grey = Color3.fromHex("#8A9099"),
	black = Color3.fromHex("#050607"),
}
UIKit.type = { small = 18, body = 20, lead = 24, title = 30, big = 44, huge = 64 }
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
UIKit.fontHeavy = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Heavy)

local colors = UIKit.colors
local EXTRAS: { [string]: boolean } = {
	radius = true,
	stroke = true,
	strokeAlpha = true,
	shade = true,
	shadow = true,
	padding = true,
	bold = true,
	heavy = true,
	kind = true,
	key = true,
	color = true,
}

-- Outlines that lie around each other and get weaker: a soft shadow that needs no picture and no extra frame.
local function addShadow(inst: Instance, reach: number)
	for i = 1, 6 do
		local stroke = Instance.new("UIStroke")
		stroke.Name = "Shadow"
		stroke.Color = colors.black
		stroke.Thickness = reach * (i / 6) ^ 1.5 + 0.5
		stroke.Transparency = 0.945
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = inst
	end
end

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
		stroke.Transparency = props.strokeAlpha or 0
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = inst
	end
	if props.shadow then
		addShadow(inst, props.shadow)
	end
	if props.shade then
		local low = math.clamp(props.shade, 0, 1)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new(colors.white, Color3.new(low, low, low))
		gradient.Parent = inst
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

local SHORT = { { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "k" } }
function UIKit.moneyShort(n: number): string
	if n >= 1e5 then
		for _, unit in SHORT do
			local size, letter = unit[1] :: number, unit[2] :: string
			if n >= size then
				-- rounded down, so nobody sees more than there is
				local value = n / size
				local digits = if value >= 100 then 1 else 2
				local cut = math.floor(value * 10 ^ digits) / 10 ^ digits
				return string.format("%." .. digits .. "f", cut) .. letter .. " €"
			end
		end
	end
	return UIKit.money(n)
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
	return math.clamp(math.min(size.X / 1280, size.Y / 720), 0.7, 3)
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
	dim.BackgroundColor3 = colors.ink
	dim.BackgroundTransparency = 0.3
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
		FontFace = if props.heavy then UIKit.fontHeavy elseif props.bold then UIKit.fontBold else UIKit.font,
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

type Look = { base: Color3, hover: Color3, press: Color3 }
local KINDS: { [string]: Look } = {
	primary = { base = colors.red, hover = Color3.fromHex("#F7134D"), press = colors.redDark },
	secondary = { base = colors.raised, hover = Color3.fromHex("#424B57"), press = colors.cardSoft },
	quiet = { base = colors.line, hover = Color3.fromHex("#525D6B"), press = colors.cardSoft },
	good = {
		base = Color3.fromHex("#1C9A5F"),
		hover = Color3.fromHex("#25B371"),
		press = Color3.fromHex("#14744A"),
	},
	ghost = { base = colors.cardSoft, hover = colors.raised, press = colors.card },
}

function UIKit.setEnabled(button: TextButton, on: boolean)
	button:SetAttribute("Disabled", not on)
	button.Active = on
	button.Selectable = on
	button.TextColor3 = if on then colors.white else colors.muted
	local look = KINDS[button:GetAttribute("Kind") :: string] or KINDS.primary
	-- a tween, so it replaces a hover tween that is still running
	UIKit.tween(button, 0.12, { BackgroundColor3 = if on then look.base else colors.cardSoft })
end

function UIKit.keycap(text: string, props: Props): Frame
	local full = table.clone(props)
	full.radius = 6
	full.BackgroundColor3 = colors.white
	full.Size = props.Size or UDim2.fromOffset(if #text > 1 then 44 else 28, 28)
	local cap = UIKit.panel(full)
	cap.Name = "Key"
	local top = UIKit.panel({
		BackgroundColor3 = colors.ink,
		Position = UDim2.fromOffset(1, 1),
		Size = UDim2.new(1, -2, 1, -4),
		radius = 5,
		Parent = cap,
	})
	UIKit.label({
		Size = UDim2.fromScale(1, 1),
		Text = text,
		TextSize = 18,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		Parent = top,
	})
	return cap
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
		TextSize = UIKit.type.lead,
	}, props, UIKit.sizes.radius)
	button.TextSize = math.max(button.TextSize, 16)
	button:SetAttribute("Kind", kind)

	-- a thin light edge that wakes up under the mouse
	local edge: UIStroke
	if props.stroke then
		edge = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	else
		edge = Instance.new("UIStroke")
		edge.Color = colors.white
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Transparency = 0.88
		edge.Parent = button
	end
	local invisible = props.BackgroundTransparency == 1
	if invisible and not props.stroke then
		edge.Transparency = 1
	end
	local rest = edge.Transparency
	local press = Instance.new("UIScale")
	press.Name = "Press"
	press.Parent = button
	if props.key then
		UIKit.keycap(props.key, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Parent = button,
		})
	end

	-- "Kind" may change later, so look it up each time
	local over = false
	local function paint(state: "base" | "hover" | "press")
		if button:GetAttribute("Disabled") then
			press.Scale = 1
			return
		end
		local now = KINDS[button:GetAttribute("Kind") :: string] or KINDS.primary
		UIKit.tween(button, 0.12, {
			BackgroundColor3 = if state == "base"
				then now.base
				elseif state == "hover" then now.hover
				else now.press,
		})
		UIKit.tween(edge, 0.12, { Transparency = if state == "base" then rest else math.min(rest, 0.45) })
		UIKit.tween(press, 0.08, { Scale = if state == "press" then 0.97 else 1 })
	end
	button.MouseEnter:Connect(function()
		over = true
		paint("hover")
	end)
	button.MouseLeave:Connect(function()
		over = false
		paint("base")
	end)
	button.MouseButton1Down:Connect(function()
		paint("press")
	end)
	button.MouseButton1Up:Connect(function()
		paint(if over then "hover" else "base")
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
type Shape = {
	x: number,
	y: number,
	w: number,
	h: number,
	r: number?,
	rot: number?,
	line: boolean?,
	paint: Color3?,
}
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
	back = {
		{ x = 0.46, y = 0.32, w = 0.56, h = 0.14, rot = -45, r = 1 },
		{ x = 0.46, y = 0.66, w = 0.56, h = 0.14, rot = 45, r = 1 },
	},
	clock = {
		{ x = 0.5, y = 0.5, w = 0.88, h = 0.88, r = 1, line = true },
		{ x = 0.5, y = 0.36, w = 0.1, h = 0.34, r = 1 },
		{ x = 0.62, y = 0.5, w = 0.32, h = 0.1, r = 1 },
	},
	chip = {
		{ x = 0.5, y = 0.16, w = 0.3, h = 0.26, r = 0.5, line = true },
		{ x = 0.5, y = 0.62, w = 0.66, h = 0.68, r = 0.35 },
	},
	dumbbell = {
		{ x = 0.5, y = 0.5, w = 0.5, h = 0.12, r = 0.3 },
		{ x = 0.24, y = 0.5, w = 0.14, h = 0.72, r = 0.4 },
		{ x = 0.76, y = 0.5, w = 0.14, h = 0.72, r = 0.4 },
		{ x = 0.08, y = 0.5, w = 0.12, h = 0.44, r = 0.4 },
		{ x = 0.92, y = 0.5, w = 0.12, h = 0.44, r = 0.4 },
	},
	mic = {
		{ x = 0.5, y = 0.34, w = 0.32, h = 0.6, r = 0.5 },
		{ x = 0.5, y = 0.8, w = 0.1, h = 0.2, r = 0 },
		{ x = 0.5, y = 0.92, w = 0.5, h = 0.1, r = 1 },
	},
	speaker = {
		{ x = 0.14, y = 0.5, w = 0.22, h = 0.34, r = 0.15 },
		{ x = 0.3, y = 0.5, w = 0.16, h = 0.52, r = 0.15 },
		{ x = 0.42, y = 0.5, w = 0.14, h = 0.76, r = 0.2 },
		{ x = 0.66, y = 0.5, w = 0.1, h = 0.34, r = 1 },
		{ x = 0.88, y = 0.5, w = 0.1, h = 0.62, r = 1 },
	},
	home = {
		{ x = 0.5, y = 0.42, w = 0.54, h = 0.54, rot = 45, r = 0.12 },
		{ x = 0.5, y = 0.7, w = 0.6, h = 0.46, r = 0.12 },
	},
	certificate = {
		{ x = 0.5, y = 0.4, w = 0.92, h = 0.68, r = 0.14, line = true },
		{ x = 0.44, y = 0.28, w = 0.5, h = 0.09, r = 1 },
		{ x = 0.34, y = 0.48, w = 0.3, h = 0.09, r = 1 },
		{ x = 0.72, y = 0.62, w = 0.34, h = 0.34, r = 1 },
		{ x = 0.64, y = 0.84, w = 0.12, h = 0.3, r = 0.2, rot = 14 },
		{ x = 0.8, y = 0.84, w = 0.12, h = 0.3, r = 0.2, rot = -14 },
	},
	cup = {
		{ x = 0.42, y = 0.66, w = 0.6, h = 0.56, r = 0.22 },
		{ x = 0.76, y = 0.62, w = 0.26, h = 0.3, r = 0.5, line = true },
		{ x = 0.3, y = 0.18, w = 0.08, h = 0.26, r = 1, rot = 12 },
		{ x = 0.52, y = 0.18, w = 0.08, h = 0.26, r = 1, rot = 12 },
	},
	code = {
		{ x = 0.18, y = 0.38, w = 0.36, h = 0.11, rot = -45, r = 1 },
		{ x = 0.18, y = 0.6, w = 0.36, h = 0.11, rot = 45, r = 1 },
		{ x = 0.82, y = 0.38, w = 0.36, h = 0.11, rot = 45, r = 1 },
		{ x = 0.82, y = 0.6, w = 0.36, h = 0.11, rot = -45, r = 1 },
		{ x = 0.5, y = 0.49, w = 0.72, h = 0.11, rot = -70, r = 1 },
	},
	tool = {
		{ x = 0.42, y = 0.6, w = 0.82, h = 0.2, rot = -45, r = 0.5 },
		{ x = 0.72, y = 0.28, w = 0.42, h = 0.42, r = 1, line = true },
		{ x = 0.2, y = 0.82, w = 0.26, h = 0.26, r = 1 },
	},
	flame = {
		{ x = 0.5, y = 0.65, w = 0.7, h = 0.7, r = 1 },
		{ x = 0.5, y = 0.39, w = 0.36, h = 0.36, r = 0.03, rot = 45 },
		{ x = 0.5, y = 0.78, w = 0.36, h = 0.36, r = 1, paint = Color3.fromHex("#FFE08A") },
		{ x = 0.5, y = 0.64, w = 0.18, h = 0.18, r = 0.03, rot = 45, paint = Color3.fromHex("#FFE08A") },
	},
	up = {
		{ x = 0.32, y = 0.5, w = 0.6, h = 0.17, rot = -45, r = 1 },
		{ x = 0.68, y = 0.5, w = 0.6, h = 0.17, rot = 45, r = 1 },
	},
	down = {
		{ x = 0.32, y = 0.5, w = 0.6, h = 0.17, rot = 45, r = 1 },
		{ x = 0.68, y = 0.5, w = 0.6, h = 0.17, rot = -45, r = 1 },
	},
	pin = {
		{ x = 0.5, y = 0.36, w = 0.62, h = 0.62, r = 1 },
		{ x = 0.5, y = 0.6, w = 0.4, h = 0.4, r = 0.12, rot = 45 },
	},
	bolt = {
		{ x = 0.58, y = 0.28, w = 0.18, h = 0.6, r = 0.3, rot = 28 },
		{ x = 0.5, y = 0.5, w = 0.56, h = 0.15, r = 0.3 },
		{ x = 0.42, y = 0.72, w = 0.18, h = 0.6, r = 0.3, rot = 28 },
	},
	calendar = {
		{ x = 0.5, y = 0.56, w = 0.86, h = 0.76, r = 0.16, line = true },
		{ x = 0.5, y = 0.32, w = 0.86, h = 0.2, r = 0.2 },
		{ x = 0.28, y = 0.12, w = 0.1, h = 0.22, r = 1 },
		{ x = 0.72, y = 0.12, w = 0.1, h = 0.22, r = 1 },
		{ x = 0.64, y = 0.68, w = 0.2, h = 0.2, r = 0.2 },
	},
	contract = {
		{ x = 0.46, y = 0.5, w = 0.7, h = 0.92, r = 0.12, line = true },
		{ x = 0.42, y = 0.26, w = 0.4, h = 0.08, r = 1 },
		{ x = 0.42, y = 0.43, w = 0.4, h = 0.08, r = 1 },
		{ x = 0.68, y = 0.7, w = 0.62, h = 0.13, r = 0.4, rot = -45 },
		{ x = 0.4, y = 0.78, w = 0.3, h = 0.07, r = 1 },
	},
	team = {
		{ x = 0.2, y = 0.36, w = 0.24, h = 0.24, r = 1 },
		{ x = 0.8, y = 0.36, w = 0.24, h = 0.24, r = 1 },
		{ x = 0.18, y = 0.7, w = 0.3, h = 0.34, r = 0.45 },
		{ x = 0.82, y = 0.7, w = 0.3, h = 0.34, r = 0.45 },
		{ x = 0.5, y = 0.24, w = 0.32, h = 0.32, r = 1 },
		{ x = 0.5, y = 0.72, w = 0.42, h = 0.52, r = 0.45 },
	},
	server = {
		{ x = 0.5, y = 0.2, w = 0.92, h = 0.24, r = 0.25 },
		{ x = 0.5, y = 0.5, w = 0.92, h = 0.24, r = 0.25 },
		{ x = 0.5, y = 0.8, w = 0.92, h = 0.24, r = 0.25 },
		{ x = 0.2, y = 0.2, w = 0.09, h = 0.09, r = 1, paint = colors.green },
		{ x = 0.2, y = 0.5, w = 0.09, h = 0.09, r = 1, paint = colors.green },
		{ x = 0.2, y = 0.8, w = 0.09, h = 0.09, r = 1, paint = colors.red },
	},
	academy = {
		{ x = 0.5, y = 0.36, w = 0.56, h = 0.56, r = 0.06, rot = 45 },
		{ x = 0.5, y = 0.68, w = 0.5, h = 0.3, r = 0.3 },
		{ x = 0.9, y = 0.56, w = 0.07, h = 0.4, r = 1 },
		{ x = 0.9, y = 0.8, w = 0.14, h = 0.16, r = 0.4 },
	},
	cable = {
		{ x = 0.24, y = 0.24, w = 0.34, h = 0.3, r = 0.3 },
		{ x = 0.16, y = 0.06, w = 0.07, h = 0.16, r = 0.4 },
		{ x = 0.32, y = 0.06, w = 0.07, h = 0.16, r = 0.4 },
		{ x = 0.24, y = 0.6, w = 0.1, h = 0.5, r = 1 },
		{ x = 0.5, y = 0.88, w = 0.6, h = 0.1, r = 1 },
		{ x = 0.76, y = 0.6, w = 0.1, h = 0.62, r = 1 },
		{ x = 0.76, y = 0.26, w = 0.3, h = 0.22, r = 0.3 },
	},
	power = {
		{ x = 0.5, y = 0.56, w = 0.8, h = 0.8, r = 1, line = true },
		{ x = 0.5, y = 0.26, w = 0.13, h = 0.52, r = 1 },
	},
	wall = {
		{ x = 0.24, y = 0.26, w = 0.42, h = 0.34, r = 0.14 },
		{ x = 0.76, y = 0.26, w = 0.42, h = 0.34, r = 0.14 },
		{ x = 0.24, y = 0.68, w = 0.42, h = 0.34, r = 0.14 },
		{ x = 0.76, y = 0.68, w = 0.42, h = 0.34, r = 0.14 },
		{ x = 0.5, y = 0.94, w = 0.56, h = 0.08, r = 1 },
	},
	mountain = {
		{ x = 0.36, y = 0.58, w = 0.14, h = 0.8, r = 1, rot = 32 },
		{ x = 0.6, y = 0.5, w = 0.14, h = 0.52, r = 1, rot = -32 },
		{ x = 0.76, y = 0.7, w = 0.14, h = 0.5, r = 1, rot = -32 },
		{ x = 0.5, y = 0.9, w = 0.96, h = 0.1, r = 1 },
		{ x = 0.84, y = 0.18, w = 0.2, h = 0.2, r = 1 },
	},
	moon = {
		{ x = 0.5, y = 0.5, w = 0.9, h = 0.9, r = 1 },
		{ x = 0.36, y = 0.36, w = 0.2, h = 0.2, r = 1, paint = colors.grey },
		{ x = 0.64, y = 0.56, w = 0.28, h = 0.28, r = 1, paint = colors.grey },
		{ x = 0.38, y = 0.72, w = 0.13, h = 0.13, r = 1, paint = colors.grey },
	},
	globe = {
		{ x = 0.5, y = 0.5, w = 0.92, h = 0.92, r = 1, line = true },
		{ x = 0.5, y = 0.5, w = 0.4, h = 0.92, r = 1, line = true },
		{ x = 0.5, y = 0.5, w = 0.92, h = 0.08, r = 1 },
	},
	folder = {
		{ x = 0.3, y = 0.26, w = 0.46, h = 0.24, r = 0.3 },
		{ x = 0.5, y = 0.56, w = 0.96, h = 0.62, r = 0.14 },
	},
	cap = { -- the baseball cap of the apprentice, from the side
		{ x = 0.42, y = 0.42, w = 0.68, h = 0.6, r = 0.5 },
		{ x = 0.42, y = 0.62, w = 0.68, h = 0.22, r = 0.1 },
		{ x = 0.72, y = 0.7, w = 0.52, h = 0.12, r = 1 },
		{ x = 0.42, y = 0.12, w = 0.12, h = 0.1, r = 1 },
	},
	chair = {
		{ x = 0.5, y = 0.3, w = 0.5, h = 0.54, r = 0.3 },
		{ x = 0.5, y = 0.64, w = 0.72, h = 0.16, r = 0.4 },
		{ x = 0.5, y = 0.8, w = 0.1, h = 0.22, r = 0 },
		{ x = 0.5, y = 0.92, w = 0.6, h = 0.1, r = 1 },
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

-- The red mark of eurofunk: a rounded square ring that is open at its upper right corner. ground = colour behind it.
function UIKit.logo(parent: Instance, x: number, y: number, size: number, ground: Color3, z: number?): Frame
	local mark = UIKit.box(parent, x, y, size, size, ground, { t = 1, z = z, name = "Mark" })
	mark:SetAttribute("Logo", true)
	UIKit.box(mark, 0, 0, size, size, UIKit.colors.red, { rr = 0.39 })
	UIKit.box(mark, size * 0.19, size * 0.19, size * 0.62, size * 0.62, ground, { rr = 0.32, z = 2 })
	UIKit.box(mark, size * 0.7225, size * 0.006, size * 0.4, size * 0.233, ground, { rot = -45, z = 3 })
	return mark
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
		elseif shape.paint then
			bit.BackgroundColor3 = shape.paint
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
local shaking: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any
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

type Burst = {
	count: number?,
	colors: { Color3 }?,
	speed: number?,
	life: number?,
	size: number?,
	gravity: number?,
	up: boolean?, -- only upwards, like a fountain
	z: number?,
}
-- Sparks or confetti from one point. The pieces remove themselves.
function UIKit.burst(parent: GuiObject, x: number, y: number, how: Burst)
	if UIKit.reducedMotion() then
		return
	end
	local paints = how.colors or { colors.yellow, colors.white }
	local speed, life, size, gravity = how.speed or 260, how.life or 0.7, how.size or 7, how.gravity or 500
	local pieces: { { frame: Frame, vx: number, vy: number, spin: number, life: number } } = {}
	for i = 1, how.count or 14 do
		local angle = if how.up then -math.pi * (0.15 + 0.7 * math.random()) else math.random() * 2 * math.pi
		local push = speed * (0.45 + 0.55 * math.random())
		local wide = size * (0.6 + 0.8 * math.random())
		local frame = UIKit.panel({
			Name = "Spark",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = paints[i % #paints + 1],
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(wide, wide * (if i % 3 == 0 then 1 else 0.55)),
			ZIndex = how.z or 50,
			radius = 2,
			Parent = parent,
		})
		pieces[i] = {
			frame = frame,
			vx = math.cos(angle) * push,
			vy = math.sin(angle) * push,
			spin = (math.random() - 0.5) * 900,
			life = life * (0.7 + 0.3 * math.random()),
		}
	end
	task.spawn(function()
		local time = 0
		while time < life and parent.Parent do
			time += RunService.RenderStepped:Wait()
			for _, piece in pieces do
				local t = math.min(time, piece.life)
				piece.frame.Position =
					UDim2.fromOffset(x + piece.vx * t, y + piece.vy * t + gravity * t * t / 2)
				piece.frame.Rotation = piece.spin * t
				piece.frame.BackgroundTransparency = math.clamp((time / piece.life - 0.6) / 0.4, 0, 1)
			end
		end
		for _, piece in pieces do
			piece.frame:Destroy()
		end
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
			local text = show(math.floor(from + (to - from) * (1 - (1 - t) ^ 3) + 0.5))
			if label.Text ~= text then
				label.Text = text
			end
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
	fill.BackgroundColor3 = props.color or colors.red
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
	addShadow(knob, 6)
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
		shadow = 4,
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

-- Drawing ------------------------------------------------------------------------------------

export type BoxOptions = {
	r: number?,
	rr: number?,
	rot: number?,
	t: number?,
	z: number?,
	to: Color3?,
	dir: number?,
	fade: { number }?,
	stroke: Color3?,
	sw: number?,
	st: number?,
	c: boolean?,
	name: string?,
	clip: boolean?,
}
local NO_OPTIONS: BoxOptions = {}

function UIKit.box(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	options: BoxOptions?
): Frame
	local o = options or NO_OPTIONS
	local frame = Instance.new("Frame")
	if o.name then
		frame.Name = o.name
	end
	if o.c then
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(w, h)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Rotation = o.rot or 0
	frame.BackgroundTransparency = o.t or 0
	frame.ZIndex = o.z or 1
	frame.ClipsDescendants = o.clip == true
	if o.r or o.rr then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(o.rr or 0, o.r or 0)
		corner.Parent = frame
	end
	if o.to or o.fade then
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = o.dir or 90
		if o.to then
			frame.BackgroundColor3 = colors.white
			gradient.Color = ColorSequence.new(color, o.to)
		end
		if o.fade then
			gradient.Transparency = NumberSequence.new(o.fade[1], o.fade[2])
		end
		gradient.Parent = frame
	end
	if o.stroke then
		local stroke = Instance.new("UIStroke")
		stroke.Color = o.stroke
		stroke.Thickness = o.sw or 1
		stroke.Transparency = o.st or 0
		stroke.Parent = frame
	end
	frame.Parent = parent
	return frame
end
local box = UIKit.box

function UIKit.glow(
	parent: Instance,
	x: number,
	y: number,
	size: number,
	color: Color3,
	strength: number,
	z: number?
): Frame
	local holder = box(parent, x, y, size, size, color, { c = true, t = 1, z = z })
	holder.Name = "Glow"
	for i = 1, 12 do
		local share = i / 12
		local ring = box(holder, 0, 0, 0, 0, color, { c = true, rr = 0.5, t = 1 - strength / 13 })
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.fromScale(share, share)
	end
	return holder
end

-- A hanging cable: dark edge, colour, and a light line on top.
function UIKit.cable(
	parent: Instance,
	color: Color3,
	thick: number,
	z: number?
): (Frame, (ax: number, ay: number, bx: number, by: number, sag: number) -> ())
	local COUNT = 18
	local holder = box(parent, 0, 0, 0, 0, color, { t = 1, z = z })
	holder.Name = "Cable"
	holder.Size = UDim2.fromScale(1, 1)
	local layers: { { Frame } } = {}
	for i = 1, COUNT do
		layers[i] = {
			box(holder, 0, 0, 0, 0, color:Lerp(colors.black, 0.65), { c = true, rr = 0.5, z = 1 }),
			box(holder, 0, 0, 0, 0, color, { c = true, rr = 0.5, z = 2 }),
			box(holder, 0, 0, 0, 0, color:Lerp(colors.white, 0.55), { c = true, rr = 0.5, z = 3, t = 0.25 }),
		}
	end
	local function at(
		t: number,
		ax: number,
		ay: number,
		bx: number,
		by: number,
		sag: number
	): (number, number)
		local bend = 4 * t * (1 - t) * sag
		return ax + (bx - ax) * t, ay + (by - ay) * t + bend
	end
	return holder,
		function(ax: number, ay: number, bx: number, by: number, sag: number)
			local lastX, lastY = ax, ay
			for i = 1, COUNT do
				local x, y = at(i / COUNT, ax, ay, bx, by, sag)
				local dx, dy = x - lastX, y - lastY
				local length = math.sqrt(dx * dx + dy * dy)
				local angle = math.deg(math.atan2(dy, dx))
				local bits = layers[i]
				local midX, midY = (x + lastX) / 2, (y + lastY) / 2
				for index, bit in bits do
					bit.Position = UDim2.fromOffset(midX, midY - (if index == 3 then thick * 0.2 else 0))
					bit.Rotation = angle
				end
				bits[1].Size = UDim2.fromOffset(length + thick, thick + 4)
				bits[2].Size = UDim2.fromOffset(length + thick * 0.8, thick)
				bits[3].Size = UDim2.fromOffset(length + thick * 0.2, thick * 0.22)
				lastX, lastY = x, y
			end
		end
end

-- Portraits, drawn in a field of 160 x 160. They look like the people of Npc.luau.
type Face = {
	skin: string,
	hair: string?,
	style: string?, -- short | bun | long | curly | cap | braid | beanie | helmet | bald
	shirt: string,
	back: string,
	headset: boolean?,
	jacket: boolean?,
	goblin: boolean?,
	glasses: boolean?,
	rims: string?, -- colour of the glasses
	neckset: boolean?, -- headset hanging around the neck
	gloves: boolean?, -- yellow work gloves, thumbs up
	beard: boolean?,
	crown: boolean?,
	hood: boolean?,
	vest: string?,
	held: string?, -- in the corner: tester | laptop | can | tea | labeler | tape | calendar | calculator | ladle
	hat: string?, -- colour of the beanie or helmet
	scarf: string?,
	overall: string?,
	apron: string?,
	goggles: boolean?, -- safety glasses on the hair
	muffs: string?, -- ear defenders
	screwdriver: boolean?, -- behind the ear
	chain: boolean?, -- glasses on a golden chain
	braces: string?,
	bow: string?, -- bow tie
	chef: boolean?, -- white hat and apron with the red mark
	kitchen: string?, -- cloth apron and headscarf
	wide: boolean?, -- very big glasses (with `glasses`)
	moustache: boolean?,
	pencil: boolean?, -- behind the ear
}
local FACES: { [string]: Face } = {
	FrontDesk = {
		skin = "#8D5A3B",
		hair = "#1F1613",
		style = "bun",
		shirt = "#262B31",
		back = "#C9D6E2",
		jacket = true,
	},
	ComSolLead = {
		skin = "#F1C9A5",
		hair = "#8A8F96",
		style = "short",
		shirt = "#262B31",
		back = "#9DB7C9",
		headset = true,
		jacket = true,
	},
	Colleague1 = {
		skin = "#D9A066",
		hair = "#3A2418",
		style = "long",
		shirt = "#262B31",
		back = "#E3CFA8",
		jacket = true,
	},
	Colleague2 = {
		skin = "#5C3A28",
		hair = "#15110F",
		style = "short",
		shirt = "#262B31",
		back = "#B9CDB4",
		jacket = true,
	},
	Dispatcher = {
		skin = "#F6D7BD",
		hair = "#B5652A",
		style = "bun",
		shirt = "#24507A",
		back = "#7FA6C4",
		headset = true,
	},
	MSolLead = {
		skin = "#EBC2A0",
		hair = "#A3A8AF",
		style = "short",
		shirt = "#363D47",
		back = "#B7A6CF",
		jacket = true,
		glasses = true,
		rims = "#14171B",
	},
	MSolMate1 = {
		skin = "#C98F63",
		hair = "#2A1B15",
		style = "curly",
		shirt = "#C8102E",
		back = "#A9C6D6",
		neckset = true,
	},
	MSolMate2 = {
		skin = "#F0C9A6",
		hair = "#7A4B2A",
		style = "cap",
		shirt = "#3B5F7D",
		back = "#D8C79A",
		gloves = true,
	},
	GoblinHero = { skin = "#5FA83C", shirt = "#6B4A2B", back = "#3F4B66", goblin = true },
	ITSolLead = { skin = "#5FA83C", shirt = "#6B4A2B", back = "#2C6E74", goblin = true, crown = true },
	ITSolMate1 = {
		skin = "#F2CDB0",
		hair = "#DDB663",
		style = "bun",
		shirt = "#2C7A78",
		back = "#A9C6D6",
		neckset = true,
		held = "tester",
	},
	ITSolMate2 = {
		skin = "#5E3D2B",
		hair = "#17120F",
		style = "curly",
		shirt = "#2F6FB3",
		back = "#D8C79A",
		held = "laptop",
	},
	FirstLevelLead = {
		skin = "#F0C9AC",
		hair = "#B5402A",
		style = "short",
		shirt = "#3F8F6B",
		back = "#E8D3A6",
		headset = true,
	},
	FirstLevelMate1 = {
		skin = "#E2B189",
		hair = "#4A2F1E",
		style = "short",
		shirt = "#5A55A8",
		back = "#A7D3C4",
		glasses = true,
		rims = "#14171B",
		hood = true,
		held = "can",
	},
	FirstLevelMate2 = {
		skin = "#EBC3A2",
		hair = "#A5A8AD",
		style = "short",
		shirt = "#DDE3EA",
		back = "#C7B7A4",
		beard = true,
		vest = "#6B4F3A",
		held = "tea",
	},
	ITCoreLead = {
		skin = "#E3B48C",
		hair = "#17130F",
		style = "bun",
		shirt = "#EE7A24",
		back = "#A9C3CF",
		beard = true,
		hood = true,
		screwdriver = true,
	},
	ITCoreMate1 = {
		skin = "#F2CDB0",
		hair = "#EF6FA6",
		style = "short",
		shirt = "#2F4B57",
		back = "#F3D28C",
		glasses = true,
		rims = "#14171B",
		held = "labeler",
	},
	ITCoreMate2 = {
		skin = "#7A4E36",
		hair = "#1A1412",
		style = "beanie",
		hat = "#2C7FA8",
		shirt = "#363D47",
		back = "#BFE0EE",
		beard = true,
		scarf = "#F0832B",
		held = "tea",
	},
	ProductionLead = {
		skin = "#EBC09A",
		hair = "#A5A8AD",
		style = "braid",
		shirt = "#DDE3EA",
		back = "#E5CF8E",
		overall = "#22406B",
		goggles = true,
	},
	ProductionMate1 = {
		skin = "#D9A277",
		hair = "#6E3B20",
		style = "short",
		shirt = "#8C3B33",
		back = "#A8B9C4",
		beard = true,
		apron = "#7A5233",
		muffs = "#F2C230",
	},
	ProductionMate2 = {
		skin = "#F0C6A4",
		hair = "#7A4B28",
		style = "helmet",
		hat = "#F7C51E",
		shirt = "#2F6FB3",
		back = "#C3CBD2",
		held = "tape",
	},
	BoardLead = {
		skin = "#EFC9AC",
		hair = "#CDD2D8",
		style = "short",
		shirt = "#1F5C46",
		back = "#D9CBA8",
		chain = true,
		held = "calendar",
	},
	BoardMate1 = {
		skin = "#E3B48C",
		hair = "#5A3420",
		style = "short",
		shirt = "#EAF0F6",
		back = "#9FB6A6",
		glasses = true,
		rims = "#14171B",
		braces = "#E4003B",
		bow = "#E4003B",
		held = "calculator",
	},
	BoardMate2 = {
		skin = "#D9A277",
		hair = "#2A1B15",
		style = "short",
		shirt = "#E4E6EA",
		back = "#E8C48A",
		chef = true,
		held = "ladle",
	},
	Cook8 = {
		skin = "#F2C9A8",
		hair = "#8E3B22",
		style = "curly",
		shirt = "#FFF3DF",
		back = "#F6D08A",
		glasses = true,
		wide = true,
		rims = "#F2A900",
		kitchen = "#F0832B",
		held = "ladle",
	},
	Storekeeper = {
		skin = "#E6BC98",
		hair = "#9AA0A7",
		style = "bald",
		shirt = "#DCE5EE",
		back = "#A9BCD0",
		moustache = true,
		pencil = true,
		vest = "#3B5673",
		bow = "#F5C024",
	},
	Trudi = {
		skin = "#F2C29B",
		hair = "#E3E6EA",
		style = "bun",
		shirt = "#7A5BB5",
		back = "#E7C9B0",
		glasses = true,
	},
}
local hex = Color3.fromHex

local function drawMug(at: Frame): Frame
	box(at, 0, 0, 160, 160, hex("#D9B48A"), { to = hex("#8F6644"), r = 14 })
	box(at, 0, 120, 160, 40, hex("#6B4A2F"), { to = hex("#4E3522"), r = 14, z = 2 })
	local steam = box(at, 0, 0, 160, 160, colors.white, { t = 1, z = 3 })
	for i, x in { 58, 80, 102 } do
		box(steam, x, 34 + (i % 2) * 6, 7, 34, colors.white, { c = true, rr = 0.5, t = 0.45, rot = 12 })
		box(steam, x + 5, 14 + (i % 2) * 6, 6, 26, colors.white, { c = true, rr = 0.5, t = 0.65, rot = -12 })
	end
	box(at, 112, 72, 34, 38, colors.white, { t = 1, r = 14, stroke = hex("#EEF1F4"), sw = 8, z = 4 })
	box(at, 38, 56, 84, 78, hex("#FFFFFF"), { to = hex("#C7CDD4"), r = 14, dir = 0, z = 5 })
	box(at, 80, 60, 84, 16, hex("#EEF1F4"), { c = true, rr = 0.5, z = 6 })
	box(at, 80, 60, 72, 10, hex("#4A2C18"), { c = true, rr = 0.5, z = 7 })
	box(at, 80, 102, 26, 26, colors.red, { c = true, r = 9, z = 7 })
	box(at, 80, 102, 14, 14, hex("#EDF0F3"), { c = true, r = 5, z = 8 })
	return steam
end

-- What somebody holds into the picture, lower right corner
local function drawHeld(at: Frame, what: string, skin: Color3)
	local ink = hex("#1A1D21")
	if what == "tester" then
		box(at, 116, 96, 30, 50, hex("#F2B632"), { r = 7, z = 9, to = hex("#D99A1E") })
		box(at, 120, 102, 22, 14, hex("#BFF5D8"), { r = 3, z = 10 })
		for i = 0, 2 do
			box(at, 122 + i * 7, 121, 5, 5, if i == 2 then colors.red else colors.green, { rr = 0.5, z = 10 })
		end
		box(at, 129, 74, 4, 24, hex("#3BA0FF"), { r = 2, z = 8 })
	elseif what == "laptop" then
		box(at, 104, 112, 50, 40, hex("#B9BEC5"), { r = 5, z = 9, rot = -10, to = hex("#8E959D") })
		box(at, 121, 124, 14, 14, colors.red, { r = 4, z = 10, rot = -10 })
	elseif what == "labeler" then
		box(at, 124, 70, 14, 30, colors.white, { r = 2, z = 8 })
		box(at, 128, 75, 6, 12, ink, { r = 1, z = 9 })
		box(at, 112, 92, 38, 52, hex("#FFC531"), { r = 8, z = 9, to = hex("#E09A16") })
		box(at, 117, 98, 28, 12, hex("#CFE9D2"), { r = 3, z = 10 })
		for i = 0, 5 do
			local tone = if i == 5 then colors.red else hex("#3A424C")
			box(at, 118 + (i % 3) * 9, 115 + i // 3 * 9, 7, 6, tone, { r = 2, z = 10 })
		end
	elseif what == "tape" then
		box(at, 134, 62, 10, 50, hex("#FFE27A"), { r = 1, z = 8 })
		for i = 0, 6 do
			box(at, 134, 66 + i * 6, if i % 3 == 0 then 8 else 5, 1, ink, { z = 9 })
		end
		box(at, 132, 59, 14, 4, hex("#8A9099"), { r = 1, z = 9 })
		box(at, 112, 100, 36, 40, hex("#F2B632"), { r = 9, z = 9, to = hex("#D99A1E") })
		box(at, 130, 120, 20, 20, colors.red, { c = true, rr = 0.5, z = 10 })
	elseif what == "calendar" then
		box(at, 108, 88, 44, 58, hex("#8C2437"), { r = 5, z = 9, rot = 6, to = hex("#6B1A2A") })
		box(at, 113, 98, 33, 38, colors.white, { r = 3, z = 10, rot = 6 })
		for i = 0, 8 do
			local tone = if i % 4 == 1 then colors.red elseif i % 3 == 0 then colors.yellow else hex("#A9B7C4")
			box(at, 116 + (i % 3) * 10, 103 + i // 3 * 10, 7, 7, tone, { r = 2, z = 11, rot = 6 })
		end
	elseif what == "calculator" then
		box(at, 112, 88, 36, 54, hex("#3A424C"), { r = 6, z = 9, to = ink })
		box(at, 117, 93, 26, 11, hex("#BFF5D8"), { r = 2, z = 10 })
		for i = 0, 8 do
			local tone = if i == 8 then colors.red else colors.white
			box(at, 117 + (i % 3) * 9, 109 + i // 3 * 8, 7, 6, tone, { r = 2, z = 10 })
		end
	elseif what == "ladle" then
		box(at, 127, 74, 6, 62, hex("#D3D8DD"), { r = 3, z = 8, rot = 8 })
		box(at, 118, 56, 32, 24, hex("#C6CBD1"), { r = 11, z = 9, to = hex("#8A9099") })
		box(at, 122, 58, 24, 7, hex("#D9A441"), { rr = 0.5, z = 10 })
	elseif what == "can" then
		box(at, 118, 92, 24, 48, hex("#2FD08A"), { r = 6, z = 9, to = hex("#1C8F5F") })
		box(at, 118, 106, 24, 16, ink, { z = 10 })
		box(at, 128, 104, 5, 20, colors.yellow, { z = 11, rot = 18 })
		box(at, 121, 90, 18, 4, hex("#D3D8DD"), { r = 2, z = 10 })
	else
		box(at, 132, 104, 18, 20, colors.white, { t = 1, r = 8, z = 8, stroke = colors.white, sw = 4 })
		box(at, 108, 98, 32, 34, colors.white, { r = 7, z = 9, to = hex("#C7CDD4") })
		box(at, 124, 100, 28, 7, hex("#B5702A"), { c = true, rr = 0.5, z = 10 })
		box(at, 113, 102, 2, 18, hex("#B9A98A"), { z = 11 })
		box(at, 109, 118, 10, 10, colors.yellow, { r = 2, z = 11 })
	end
	box(at, 110, 132, 40, 22, skin, { r = 10, z = 10, to = skin:Lerp(colors.black, 0.12) })
end

function UIKit.portrait(id: string, props: Props): (Frame, (talking: boolean) -> ())
	local given = table.clone(props)
	given.BackgroundTransparency = 1
	given.Size = props.Size or UDim2.fromOffset(160, 160)
	local holder = UIKit.panel(given)
	holder.Name = "Portrait"
	local at = box(holder, 0, 0, 160, 160, colors.white, { t = 1 })
	local zoom = Instance.new("UIScale")
	zoom.Scale = given.Size.X.Offset / 160
	zoom.Parent = at
	local face = FACES[id]
	if not face then
		local steam = drawMug(at)
		return holder,
			function(talking)
				UIKit.tween(steam, 0.5, { Position = UDim2.fromOffset(0, if talking then -5 else 0) })
			end
	end
	local back, skin, shirt = hex(face.back), hex(face.skin), hex(face.shirt)
	local hair = if face.hair then hex(face.hair) else skin
	local shadow = skin:Lerp(colors.black, 0.18)
	local rims = hex(face.rims or "#6B4A2F")
	box(at, 0, 0, 160, 160, back, { to = back:Lerp(colors.ink, 0.55), r = 14, clip = true })
	UIKit.glow(at, 80, 66, 150, colors.white, 0.35, 2)
	-- shoulders end at the lower edge of the picture
	box(at, 22, 116, 116, 44, shirt, { to = shirt:Lerp(colors.black, 0.35), r = 14, z = 4 })
	box(at, 30, 108, 100, 30, shirt, { r = 15, z = 3 })
	box(at, 80, 108, 30, 30, shadow, { c = true, r = 10, z = 5 })
	local head = box(at, 0, 0, 160, 160, skin, { t = 1, z = 6 })
	if face.style == "braid" then
		for i = 0, 4 do -- over the shoulder, in front of the clothes
			local tone = if i % 2 == 0 then hair else hair:Lerp(colors.black, 0.18)
			local turn = if i % 2 == 0 then 24 else -24
			box(head, 42 + i, 84 + i * 13, 22 - i, 18, tone, { c = true, rr = 0.5, z = 9, rot = turn })
		end
		box(head, 47, 146, 14, 5, colors.red, { c = true, r = 2, z = 10 })
	elseif face.style == "bun" then
		box(head, 80, 20, 34, 32, hair, { c = true, rr = 0.5, to = hair:Lerp(colors.black, 0.3) })
	elseif face.style == "long" then
		box(head, 40, 36, 80, 92, hair, { r = 30, to = hair:Lerp(colors.black, 0.35) })
	elseif face.style == "curly" then
		-- a cloud of curls behind the head
		for i = 0, 10 do
			local angle = math.rad(150 + i * 24)
			local x, y = 80 + math.cos(angle) * 40, 62 + math.sin(angle) * 38
			box(head, x, y, 32, 32, hair:Lerp(colors.white, if i % 2 == 0 then 0.03 else 0.09), {
				c = true,
				rr = 0.5,
			})
		end
	end
	if face.goblin then
		for _, side in { -1, 1 } do
			box(head, 80 + side * 48, 66, 46, 20, shadow, { c = true, rr = 0.5, rot = side * -24 })
			box(head, 80 + side * 45, 67, 30, 9, hex("#D98B7A"), { c = true, rr = 0.5, rot = side * -24 })
		end
	else
		for _, side in { -1, 1 } do
			box(head, 80 + side * 34, 72, 12, 18, shadow, { c = true, rr = 0.5 })
		end
	end
	box(head, 80, 68, 66, 78, skin, { c = true, r = 28, z = 2, to = skin:Lerp(colors.black, 0.1) })
	if face.crown then
		local gold, rune = hex("#E8B23A"), hex("#5CF2E3")
		for i = -2, 2 do
			local high = if i % 2 == 0 then 30 else 20
			box(head, 80 + i * 15, 34 - high / 2, 13, high, gold, { c = true, r = 3, z = 4, rot = i * 5 })
			if i % 2 == 0 then
				box(head, 80 + i * 17, 34 - high, 10, 10, rune, { c = true, rr = 0.5, z = 5 })
			end
		end
		box(head, 80, 36, 78, 16, gold, { c = true, r = 5, z = 5, to = hex("#B9861F") })
		box(head, 80, 36, 11, 11, colors.red, { c = true, r = 2, z = 6, rot = 45 })
	elseif face.goblin then
		box(head, 80, 36, 72, 18, colors.red, { c = true, r = 9, z = 4 }) -- a hero wears a headband
		box(head, 122, 44, 24, 8, colors.redDark, { c = true, r = 4, rot = 28, z = 3 })
	elseif face.style == "cap" then
		for _, x in { 45, 105 } do
			box(head, x, 40, 10, 26, hair, { r = 5, z = 3 })
		end
		box(head, 44, 16, 72, 34, hex("#2B3038"), { r = 17, z = 4, to = hex("#1A1D21") })
		box(head, 44, 38, 72, 10, hex("#1A1D21"), { r = 3, z = 5 })
		box(head, 54, 42, 74, 10, colors.red, { r = 5, z = 6, to = colors.redDark })
		box(head, 80, 29, 14, 14, colors.red, { c = true, r = 5, z = 5 })
		box(head, 80, 29, 7, 7, colors.white, { c = true, r = 2, z = 6 })
	elseif face.style == "beanie" then
		local knit = hex(face.hat or "#2C7FA8")
		box(head, 80, 6, 22, 22, colors.white, { c = true, rr = 0.5, z = 6 })
		box(head, 42, 12, 76, 38, knit, { r = 19, z = 4, to = knit:Lerp(colors.black, 0.25) })
		for i = 0, 7 do
			local tone = knit:Lerp(colors.white, if i % 2 == 0 then 0.6 else 0.4)
			box(head, 40 + i * 10, 36, 11, 16, tone, { r = 5, z = 5 })
		end
	elseif face.style == "helmet" then
		local shell = hex(face.hat or "#F7C51E")
		for _, x in { 45, 105 } do
			box(head, x, 42, 10, 40, hair, { r = 5, z = 3 })
		end
		box(head, 41, 6, 78, 42, shell, { r = 21, z = 4, to = shell:Lerp(colors.black, 0.15) })
		for _, x in { 64, 77, 90 } do
			box(head, x, 6, 6, 32, shell:Lerp(colors.white, 0.4), { r = 3, z = 5 })
		end
		box(head, 36, 40, 88, 9, shell:Lerp(colors.black, 0.12), { r = 4, z = 6 })
		box(head, 80, 30, 14, 12, colors.red, { c = true, r = 3, z = 6 })
	elseif face.style == "curly" then
		for i, x in { 50, 64, 80, 96, 110 } do
			local lift = if i == 3 then 0 elseif i % 2 == 0 then 2 else 9
			box(head, x, 31 + lift, 25, 23, hair:Lerp(colors.white, if i % 2 == 0 then 0.1 else 0.04), {
				c = true,
				rr = 0.5,
				z = 4,
			})
		end
	elseif face.style == "bald" then
		box(head, 60, 32, 30, 10, colors.white, { rr = 0.5, t = 0.75, z = 4, rot = -14 }) -- it shines
		for _, side in { -1, 1 } do
			box(head, 80 + side * 32, 62, 11, 26, hair, { c = true, rr = 0.5, z = 4 })
		end
	else
		box(head, 46, 24, 68, 28, hair, { r = 14, z = 4, to = hair:Lerp(colors.white, 0.08) })
		box(head, 44, 34, 12, if face.style == "short" then 24 else 40, hair, { r = 6, z = 4 })
		box(head, 104, 34, 12, if face.style == "short" then 24 else 40, hair, { r = 6, z = 4 })
	end
	for _, side in { -1, 1 } do
		box(head, 80 + side * 14, 68, 13, 11, colors.white, { c = true, rr = 0.5, z = 5 })
		box(head, 80 + side * 13, 68, 7, 8, hex("#1A1D21"), { c = true, rr = 0.5, z = 6 })
		box(head, 80 + side * 12, 66, 2, 2, colors.white, { c = true, rr = 0.5, z = 7 })
		box(
			head,
			80 + side * 15,
			58,
			14,
			3,
			hair:Lerp(colors.black, 0.25),
			{ c = true, r = 2, z = 5, rot = side * 6 }
		)
		box(head, 80 + side * 22, 82, 12, 7, hex("#E5726A"), { c = true, rr = 0.5, t = 0.65, z = 5 })
		if face.glasses then
			box(
				head,
				80 + side * 14,
				69,
				if face.wide then 27 else 22,
				if face.wide then 27 else 18,
				colors.white,
				{
					c = true,
					t = 0.8,
					r = if face.wide then 13 else 8,
					z = 8,
					stroke = rims,
					sw = if face.wide then 3 else 2,
				}
			)
		end
	end
	if face.glasses then
		box(head, 80, if face.wide then 66 else 68, if face.wide then 5 else 7, 2, rims, { c = true, z = 8 })
	end
	box(
		head,
		80,
		78,
		if face.goblin then 16 else 9,
		if face.goblin then 14 else 10,
		shadow,
		{ c = true, rr = 0.5, z = 6 }
	)
	if face.beard then
		box(head, 80, 96, 62, 28, hair, { c = true, r = 13, z = 3, to = hair:Lerp(colors.white, 0.15) })
		for _, side in { -1, 1 } do
			box(head, 80 + side * 11, 84, 22, 6, hair, { c = true, r = 3, z = 9, rot = side * 10 })
			box(head, 80 + side * 30, 80, 7, 28, hair, { c = true, r = 3, z = 4 })
		end
	end
	if face.moustache then
		for _, side in { -1, 1 } do
			box(head, 80 + side * 10, 85, 23, 9, hair, { c = true, rr = 0.5, z = 9, rot = side * 12 })
			box(head, 80 + side * 21, 85, 11, 6, hair, { c = true, rr = 0.5, z = 9, rot = side * -34 })
		end
	end
	-- a smile: a dark oval whose upper part is covered by skin
	local mouth = box(head, 80, 90, 24, 14, hex("#7A2E2E"), { c = true, rr = 0.5, z = 5 })
	local lip = box(head, 80, 86, 28, 10, skin:Lerp(colors.black, 0.065), { c = true, z = 5 })
	if face.goblin then
		box(head, 73, 92, 4, 6, colors.white, { c = true, r = 1, z = 7 })
		box(head, 87, 92, 4, 6, colors.white, { c = true, r = 1, z = 7 })
	end
	if face.headset then
		box(
			head,
			80,
			64,
			82,
			76,
			colors.white,
			{ c = true, t = 1, r = 38, z = 1, stroke = hex("#14171B"), sw = 5 }
		)
		for _, side in { -1, 1 } do
			box(
				head,
				80 + side * 38,
				70,
				14,
				26,
				hex("#14171B"),
				{ c = true, r = 6, z = 9, stroke = hex("#4A515A") }
			)
		end
		box(head, 54, 96, 30, 4, hex("#14171B"), { c = true, rot = 22, r = 2, z = 9 })
		box(head, 68, 101, 10, 7, hex("#14171B"), { c = true, r = 3, z = 9 })
	end
	if face.goggles then
		box(head, 44, 30, 72, 6, hex("#14171B"), { r = 3, z = 9 })
		for _, side in { -1, 1 } do
			box(head, 80 + side * 15, 32, 26, 17, hex("#BFE6F3"), {
				c = true,
				r = 7,
				z = 10,
				to = hex("#7FB9CE"),
				stroke = hex("#E8B023"),
				sw = 3,
			})
		end
	end
	if face.muffs then
		local cup = hex(face.muffs)
		for i = -5, 5 do -- the band goes over the hair, not around the chin
			local turn = i * 17
			local x, y = 80 + math.sin(math.rad(turn)) * 40, 58 - math.cos(math.rad(turn)) * 42
			box(head, x, y, 14, 6, hex("#14171B"), { c = true, r = 2, z = 5, rot = turn })
		end
		for _, side in { -1, 1 } do
			box(head, 80 + side * 40, 72, 20, 36, cup, {
				c = true,
				r = 9,
				z = 9,
				to = cup:Lerp(colors.black, 0.2),
				stroke = hex("#14171B"),
			})
		end
	end
	if face.screwdriver then
		box(head, 113, 48, 13, 26, colors.red, { c = true, r = 4, z = 9, rot = 24, to = colors.redDark })
		box(head, 119, 35, 10, 5, colors.yellow, { c = true, r = 2, z = 10, rot = 24 })
		box(head, 105, 67, 4, 18, hex("#D3D8DD"), { c = true, r = 1, z = 9, rot = 24 })
	end
	if face.pencil then
		box(head, 114, 50, 7, 34, hex("#F5C024"), { c = true, r = 2, z = 9, rot = 28 })
		box(head, 122.5, 34, 7, 6, hex("#E88CA0"), { c = true, r = 2, z = 9, rot = 28 })
		box(head, 105, 66, 5, 5, hex("#E9C9A0"), { c = true, r = 2, z = 9, rot = 28 })
	end
	if face.scarf then
		local wool = hex(face.scarf)
		for i = -3, 3 do
			local tone = if i % 2 == 0 then wool else wool:Lerp(colors.white, 0.7)
			box(at, 80 + i * 11, 113 - math.abs(i) * 2, 18, 22, tone, { c = true, r = 8, z = 9, rot = i * 7 })
		end
		for i = 0, 2 do
			local tone = if i % 2 == 0 then wool:Lerp(colors.white, 0.7) else wool
			box(at, 56, 120 + i * 13, 20, 14, tone, { r = 2, z = 8 })
		end
	end
	if face.overall then
		local cloth = hex(face.overall)
		for _, side in { -1, 1 } do
			box(at, 80 + side * 25, 126, 11, 36, cloth, { c = true, r = 3, z = 6, rot = side * -8 })
			box(at, 80 + side * 24, 134, 8, 8, hex("#E8B23A"), { c = true, rr = 0.5, z = 8 })
		end
		box(at, 52, 130, 56, 30, cloth, { r = 5, z = 7, to = cloth:Lerp(colors.black, 0.25) })
		box(at, 66, 140, 28, 20, cloth:Lerp(colors.white, 0.14), { r = 3, z = 8 })
		box(at, 86, 133, 4, 14, colors.yellow, { r = 1, z = 9 })
	end
	if face.apron then
		local leather = hex(face.apron)
		for _, side in { -1, 1 } do
			box(
				at,
				80 + side * 22,
				124,
				7,
				30,
				leather:Lerp(colors.black, 0.3),
				{ c = true, z = 6, rot = side * -14 }
			)
		end
		box(at, 48, 130, 64, 30, leather, { r = 4, z = 7, to = leather:Lerp(colors.black, 0.25) })
		box(at, 58, 142, 44, 18, leather:Lerp(colors.black, 0.2), { r = 3, z = 8 })
		box(at, 66, 134, 5, 14, colors.red, { r = 2, z = 9 })
	end
	if face.kitchen then
		local cloth = hex(face.kitchen)
		local soft = cloth:Lerp(colors.white, 0.3)
		for _, side in { -1, 1 } do
			box(at, 80 + side * 23, 124, 8, 30, cloth, { c = true, z = 6, rot = side * -13 })
		end
		box(at, 48, 130, 64, 30, cloth, { r = 4, z = 7, to = cloth:Lerp(colors.black, 0.2) })
		box(at, 58, 143, 44, 17, soft, { r = 3, z = 8 })
		-- headscarf with a knot
		for i = -3, 3 do
			local tone = if i % 2 == 0 then cloth else soft
			box(head, 80 + i * 11, 26 + i * i * 1.3, 18, 13, tone, { c = true, r = 5, z = 7, rot = i * 9 })
		end
		for _, side in { -1, 1 } do
			box(head, 80 + side * 9, 15, 18, 11, cloth, { c = true, rr = 0.5, z = 8, rot = side * -28 })
		end
		box(head, 80, 18, 8, 9, cloth:Lerp(colors.black, 0.2), { c = true, rr = 0.5, z = 9 })
	end
	if face.braces then
		for _, side in { -1, 1 } do
			box(at, 80 + side * 26, 134, 8, 54, hex(face.braces), { c = true, r = 2, z = 6, rot = side * -4 })
		end
	end
	if face.bow then
		local silk = hex(face.bow)
		for _, side in { -1, 1 } do
			box(at, 80 + side * 11, 122, 20, 15, silk, { c = true, r = 5, z = 8, rot = side * 12 })
		end
		box(at, 80, 122, 8, 10, silk:Lerp(colors.black, 0.3), { c = true, r = 3, z = 9 })
	end
	if face.chain then
		local gold = hex("#E8B23A")
		for _, side in { -1, 1 } do
			box(at, 80 + side * 15, 124, 2, 30, gold, { c = true, z = 7, rot = side * 16 })
			box(at, 80 + side * 9, 144, 14, 12, colors.white, {
				c = true,
				t = 0.6,
				r = 6,
				z = 8,
				stroke = gold,
				sw = 2,
			})
		end
	end
	if face.chef then
		box(head, 80, 91, 24, 5, colors.white, { c = true, r = 2, z = 7 })
		for _, side in { -1, 1 } do
			box(at, 80 + side * 24, 124, 8, 30, colors.white, { c = true, z = 6, rot = side * -12 })
		end
		box(at, 48, 130, 64, 30, colors.white, { r = 4, z = 7, to = hex("#DDE0E4") })
		box(at, 80, 146, 17, 17, colors.red, { c = true, r = 6, z = 8 })
		box(at, 80, 146, 8, 8, colors.white, { c = true, r = 3, z = 9 })
		for i, x in { 52, 108, 66, 94, 80 } do
			box(head, x, if i < 3 then 18 else 11, 36, 32, colors.white, {
				c = true,
				rr = 0.5,
				z = 5 + i,
				to = hex("#D9DDE2"),
			})
		end
		box(head, 47, 26, 66, 20, colors.white, { r = 5, z = 11, to = hex("#E4E7EB") })
	end
	if face.neckset then
		local dark = hex("#14171B")
		box(at, 80, 116, 62, 26, dark, { c = true, t = 1, r = 13, z = 7, stroke = dark, sw = 5 })
		box(at, 80, 102, 58, 14, skin, { c = true, t = 1, z = 7 })
		for _, side in { -1, 1 } do
			box(at, 80 + side * 32, 122, 17, 26, dark, {
				c = true,
				r = 7,
				z = 8,
				rot = side * -14,
				stroke = hex("#4A515A"),
			})
		end
	end
	if face.crown then -- the fur of the royal cape
		for i = -3, 3 do
			local tone = if i % 2 == 0 then hex("#F3EEE2") else hex("#DDD5C4")
			box(at, 80 + i * 17, 116 + math.abs(i) * 2, 24, 20, tone, { c = true, rr = 0.5, z = 6 })
		end
	end
	if face.hood then
		box(at, 80, 116, 82, 24, shirt:Lerp(colors.black, 0.22), { c = true, r = 12, z = 5 })
		box(at, 80, 111, 34, 14, skin, { c = true, r = 7, z = 6 })
		for _, side in { -1, 1 } do
			box(at, 80 + side * 14, 134, 3, 24, colors.white, { c = true, r = 1, z = 7 })
		end
	end
	if face.vest then
		for _, side in { -1, 1 } do
			local cloth = hex(face.vest)
			box(at, 80 + side * 30, 139, 34, 42, cloth, { c = true, r = 9, z = 6 })
		end
		for i = 0, 1 do
			box(at, 80, 142 + i * 12, 5, 5, hex("#D9A53A"), { c = true, rr = 0.5, z = 7 })
		end
	end
	if face.held then
		drawHeld(at, face.held, skin)
	end
	if face.gloves then
		-- one thumb up in the corner
		local glove, seam = hex("#F2B705"), hex("#B98600")
		box(at, 116, 134, 32, 26, seam, { r = 6, z = 8 })
		box(at, 112, 112, 38, 32, glove, { r = 10, z = 9, to = hex("#D99E00") })
		box(at, 118, 92, 13, 30, glove, { r = 6, z = 9, rot = -8 })
		for i = 0, 2 do
			box(at, 128, 119 + i * 8, 20, 2, seam, { r = 1, z = 10 })
		end
	end
	if face.jacket then
		box(at, 79, 124, 3, 36, hex("#5B636D"), { z = 7 })
		box(at, 98, 132, 12, 12, colors.red, { r = 4, z = 7 })
		box(at, 101, 135, 6, 6, shirt, { r = 2, z = 8 })
		box(at, 112, 136, 16, 3, colors.white, { z = 7 })
	end
	local run = 0
	return holder,
		function(talking)
			run += 1
			local mine = run
			lip.Position = UDim2.fromOffset(80, 86)
			mouth.Size = UDim2.fromOffset(24, 14)
			if not talking or UIKit.reducedMotion() then
				UIKit.tween(head, 0.2, { Position = UDim2.fromOffset(0, 0) })
				return
			end
			task.spawn(function()
				local step = 0
				while run == mine and holder.Parent do
					step += 1
					lip.Position = UDim2.fromOffset(80, 86 - (step * 7 % 3) * 3)
					mouth.Size = UDim2.fromOffset(24 - (step % 3) * 3, 14)
					UIKit.tween(
						head,
						0.16,
						{ Position = UDim2.fromOffset(0, if step % 2 == 0 then -2 else 0) }
					)
					task.wait(0.11)
				end
			end)
		end
end

-- Screens of the jobs ------------------------------------------------------------------------

-- The controls belong to Roblox's PlayerModule. Trip.luau switches them itself during its sessions.
local holds: { [string]: boolean } = {}
local controls: any = nil

function UIKit.holdStill(owner: string, on: boolean)
	local before = next(holds) ~= nil
	holds[owner] = if on then true else nil
	local now = next(holds) ~= nil
	if before == now then
		return
	end
	pcall(function()
		if not controls then
			local module = Players.LocalPlayer:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
			controls = if module then (require :: any)(module):GetControls() else nil
		end
		if controls and now then
			controls:Disable()
		elseif controls and not othersBusy then
			controls:Enable()
		end
	end)
end

-- Newest screen last. Esc also opens the Roblox menu, a game cannot stop that, so Q does the same job.
local escapes: { () -> () } = {}
local escapedAt = 0
local function escape()
	local fn = escapes[#escapes]
	if fn and os.clock() - escapedAt > 0.25 then
		escapedAt = os.clock()
		fn()
	end
end
UserInputService.InputBegan:Connect(function(input, typed)
	if input.KeyCode == Enum.KeyCode.Escape or (input.KeyCode == Enum.KeyCode.Q and not typed) then
		escape()
	end
end)
GuiService.MenuOpened:Connect(escape)

function UIKit.onEscape(fn: () -> ()): () -> ()
	table.insert(escapes, fn)
	return function()
		local index = table.find(escapes, fn)
		if index then
			table.remove(escapes, index)
		end
	end
end

export type TopBar = {
	bar: Frame,
	title: TextLabel,
	hint: TextLabel,
	leave: TextButton,
	say: (text: string, color: Color3?) -> (),
}
function UIKit.topBar(
	parent: Instance,
	about: { title: string, hint: string, leave: string, onLeave: () -> (), name: string? }
): TopBar
	local bar = UIKit.panel({
		Name = "TopBar",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -32, 0, 72),
		ZIndex = 60,
		radius = 16,
		stroke = colors.white,
		strokeAlpha = 0.88,
		shadow = 16,
		Parent = parent,
	})
	local title = UIKit.label({
		Position = UDim2.fromOffset(24, 8),
		Size = UDim2.new(1, -360, 0, 32),
		Text = about.title,
		TextSize = UIKit.type.title,
		TextWrapped = false,
		bold = true,
		Parent = bar,
	})
	local hint = UIKit.label({
		Position = UDim2.fromOffset(24, 40),
		Size = UDim2.new(1, -360, 0, 24),
		Text = about.hint,
		TextColor3 = colors.muted,
		TextSize = UIKit.type.body,
		TextWrapped = false,
		Parent = bar,
	})
	local leave = UIKit.button({
		Name = about.name,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(136, 48),
		Text = about.leave,
		TextSize = UIKit.type.body,
		TextXAlignment = Enum.TextXAlignment.Left,
		kind = "ghost",
		key = "Q",
		Parent = bar,
	}, about.onLeave)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 20)
	pad.Parent = leave
	local result = { bar = bar, title = title, hint = hint, leave = leave }
	return {
		bar = bar,
		title = title,
		hint = hint,
		leave = leave,
		say = function(text: string, color: Color3?)
			result.hint.Text = text
			result.hint.TextColor3 = color or colors.muted
		end,
	}
end

return UIKit
