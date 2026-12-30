--!strict
-- What all big screens of the career share: open, close, Q and Esc, keys, layout, and giving everything back
-- when the character dies or a cutscene starts. Used by ProjectTable, Globe, Handover and Moments.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Bus = require(script.Parent:WaitForChild("Bus"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

export type Handlers = {
	draw: (width: number, height: number) -> (), -- after opening and after each resize; the holder is empty
	closed: (() -> ())?,
	key: ((key: Enum.KeyCode) -> ())?,
	back: (() -> ())?, -- Q and Esc, closes when missing
}
export type Page = {
	gui: ScreenGui,
	dim: TextButton,
	holder: Frame, -- everything that `draw` makes
	isOpen: () -> boolean,
	run: () -> number, -- another number after each opening and closing, for threads that wait
	open: () -> boolean, -- false while another screen is open
	close: () -> (),
	redraw: () -> (),
}

local FullScreen = {}

function FullScreen.new(name: string, order: number, on: Handlers): Page
	local gui = UIKit.screen(name, order)
	gui.Enabled = false
	local dim = UIKit.dim(gui)
	local holder = UIKit.box(gui, 0, 0, 0, 0, UIKit.colors.black, { t = 1, z = 2, name = "Holder" })
	holder.Size = UDim2.fromScale(1, 1)
	local opened, count = false, 0
	local width, height = 1280, 662
	local offEscape: (() -> ())? = nil

	local function close()
		if not opened then
			return
		end
		opened = false
		count += 1
		gui.Enabled = false
		holder:ClearAllChildren()
		if offEscape then
			offEscape()
			offEscape = nil
		end
		if on.closed then
			on.closed()
		end
		UIKit.holdStill(name, false)
		UIKit.setBusy(name, false)
	end
	local function redraw()
		if opened then
			holder:ClearAllChildren()
			on.draw(width, height)
		end
	end
	local function open(): boolean
		if opened or UIKit.isBusy() then
			return false
		end
		opened = true
		count += 1
		UIKit.setBusy(name, true)
		UIKit.holdStill(name, true)
		offEscape = UIKit.onEscape(on.back or close)
		gui.Enabled = true
		local ok, problem = pcall(redraw)
		if not ok then
			warn(`[eurofunk] {name}: {problem}`)
			close()
		end
		return ok
	end

	UserInputService.InputBegan:Connect(function(input, typed)
		if opened and not typed and on.key and input.UserInputType == Enum.UserInputType.Keyboard then
			on.key(input.KeyCode)
		end
	end)
	UIKit.onLayout(gui, function(w, h)
		if w ~= width or h ~= height then
			width, height = w, h
			redraw()
		end
	end)
	Bus.on("UiBusy", function()
		if opened and UIKit.othersBusy() then
			close() -- a cutscene started
		end
	end)
	Players.LocalPlayer.CharacterRemoving:Connect(close)
	return {
		gui = gui,
		dim = dim,
		holder = holder,
		isOpen = function()
			return opened
		end,
		run = function()
			return count
		end,
		open = open,
		close = close,
		redraw = redraw,
	}
end

export type TextOptions = {
	color: Color3?,
	bold: boolean?,
	heavy: boolean?,
	align: ("left" | "center" | "right")?,
	wrap: boolean?, -- several lines from the top
	name: string?,
	z: number?,
	cut: boolean?, -- "..." at the end
}
local ALIGN = {
	left = Enum.TextXAlignment.Left,
	center = Enum.TextXAlignment.Center,
	right = Enum.TextXAlignment.Right,
}
-- One line of text in a box of design pixels.
function FullScreen.text(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	words: string,
	size: number,
	options: TextOptions?
): TextLabel
	local o: TextOptions = options or {}
	return UIKit.label({
		Name = o.name or "Label",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = words,
		TextSize = size,
		TextColor3 = o.color or UIKit.colors.white,
		TextWrapped = o.wrap == true,
		TextXAlignment = ALIGN[o.align or "left"],
		TextYAlignment = if o.wrap then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center,
		TextTruncate = if o.cut then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None,
		ZIndex = o.z or 1,
		bold = o.bold,
		heavy = o.heavy,
		Parent = parent,
	})
end

function FullScreen.icon(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	size: number,
	color: Color3?,
	z: number?
): Frame
	return UIKit.icon(name, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
		color = color,
		ZIndex = z or 1,
		Parent = parent,
	})
end

-- A rubber stamp: two frames and the word, a little crooked.
function FullScreen.stamp(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	words: string,
	color: Color3,
	turn: number
): Frame
	local stamp = UIKit.box(parent, x, y, w, h, color, {
		c = true,
		t = 0.9,
		r = h * 0.18,
		rot = turn,
		stroke = color,
		sw = math.max(2, h * 0.07),
		z = 20,
		name = "Stamp",
	})
	UIKit.box(stamp, w / 2, h / 2, w - h * 0.28, h - h * 0.28, color, {
		c = true,
		t = 1,
		r = h * 0.1,
		stroke = color,
		sw = 1,
	})
	FullScreen.text(stamp, 0, 0, w, h, words, h * 0.6, { color = color, heavy = true, align = "center" })
	return stamp
end

-- The stamp comes down from above; `down` runs when it hits the paper.
function FullScreen.slam(stamp: Frame, down: (() -> ())?)
	local scale = Instance.new("UIScale")
	scale.Scale = if UIKit.reducedMotion() then 1 else 2.6
	scale.Parent = stamp
	UIKit.tween(scale, 0.16, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(if UIKit.reducedMotion() then 0 else 0.16, function()
		if stamp.Parent and down then
			down()
		end
	end)
end

return FullScreen
