--!strict
-- The cards around a department task: briefing, exam title, result and the big reward after an exam.
-- Only drawing and buttons. TaskHost decides when a card opens and what a button does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Bus = require(script.Parent:WaitForChild("Bus"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Departments = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Departments"))

local STRINGS = {
	upTo = "up to %s",
	levelDone = "Done",
	levelOpen = "Open",
	levelLocked = "Finish level %d first",
	level = "LEVEL %d",
	best = "Your best",
	new = "Not played yet",
	howTo = "HOW IT WORKS",
	keys = "KEYS",
	start = "Start",
	back = "Back",
	again = "Again",
	next = "Next level",
	retry = "Try again",
	go = "Continue",
	exam = "%s  ·  EXAM",
	reward = "YOUR REWARD",
	part = "Part %d of %d",
	partLevel = "All parts on level %d",
	project = "%s  ·  PROJECT",
	pays = "THE CUSTOMER PAYS",
	paysExam = "FOR PASSING",
	forgiven = "Up to %d mistakes are fine, all parts together.",
	xp = "XP",
	mistakes = "%d mistakes, %d were allowed",
	mistakeCount = "%d mistakes",
	mistakeOne = "1 mistake",
	mistakeNone = "clean",
	newTool = "NEW TOOL",
	examPassed = "Exam passed!",
	nextDept = "Next stop: %s",
	allDone = "You passed every open department. Everything stays playable.",
	examBar = "%d of %d stars for the exam",
	examReady = "%d stars. The exam is open!",
	examDone = "%d of %d department stars",
}

local colors = UIKit.colors
local GOLD, GOLD_DARK, GOLD_LIGHT = colors.yellow, Color3.fromHex("#B97A12"), Color3.fromHex("#FFE08A")
local PARTY = { colors.red, colors.yellow, colors.white, colors.green, Color3.fromHex("#4AA8FF") }
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local Cards = {}
Cards.GOLD = GOLD

export type Card = {
	alive: () -> boolean,
	close: () -> (),
	line: (text: string, bad: boolean?) -> (), -- one friendly line above the buttons
}

-- Pieces -------------------------------------------------------------------------------------

function Cards.star(parent: Instance, x: number, y: number, size: number, on: boolean): Frame
	local star = UIKit.box(parent, x, y, size, size, colors.white, { c = true, t = 1, name = "Star" })
	local function glyph(share: number, color: Color3, dy: number, z: number)
		UIKit.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, dy),
			Size = UDim2.fromScale(share, share),
			Text = "★",
			TextColor3 = color,
			TextScaled = true,
			TextWrapped = false,
			TextXAlignment = CENTER,
			ZIndex = z,
			Parent = star,
		})
	end
	if on then
		glyph(1, GOLD_DARK, size * 0.05, 1)
		glyph(1, GOLD, 0, 2)
		glyph(0.6, GOLD_LIGHT, -size * 0.02, 3)
	else
		glyph(1, colors.line, 0, 1)
		glyph(0.82, colors.cardSoft, 0, 2)
	end
	return star
end

local function tag(parent: Instance, text: string, color: Color3, icon: string?): Frame
	local width = math.ceil(#text * 8.4) + (if icon then 58 else 32)
	local pill = UIKit.panel({
		Name = "Tag",
		BackgroundColor3 = colors.ink,
		Size = UDim2.fromOffset(width, 36),
		radius = 18,
		stroke = color,
		strokeAlpha = 0.35,
		Parent = parent,
	})
	if icon then
		UIKit.icon(icon, {
			Position = UDim2.fromOffset(14, 9),
			Size = UDim2.fromOffset(18, 18),
			color = color,
			Parent = pill,
		})
	end
	UIKit.label({
		Position = UDim2.fromOffset(if icon then 40 else 0, 0),
		Size = UDim2.new(1, if icon then -48 else 0, 1, 0),
		Text = text,
		TextColor3 = color,
		TextSize = 18,
		TextWrapped = false,
		TextXAlignment = if icon then Enum.TextXAlignment.Left else CENTER,
		bold = true,
		Parent = pill,
	})
	return pill
end

local function row(parent: Instance, props: { [string]: any }, gap: number, align: Enum.HorizontalAlignment)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	for key, value in props do
		(holder :: any)[key] = value
	end
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = align
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, gap)
	list.Parent = holder
	holder.Parent = parent
	return holder
end

-- The tools as small drawings, 100 x 100. Unknown ones are a star.
function Cards.tool(parent: Instance, id: string, x: number, y: number, size: number): Frame
	local at = UIKit.box(parent, x, y, 100, 100, colors.white, { c = true, t = 1, name = "Tool" })
	local scale = Instance.new("UIScale")
	scale.Scale = size / 100
	scale.Parent = at
	local hex = Color3.fromHex
	if id == "MSol" then -- a glove with a magnet in the palm
		for i, tall in { 34, 42, 40, 30 } do
			UIKit.box(at, 12 + i * 14, 54 - tall, 13, tall + 16, hex("#F2F5F8"), {
				r = 6,
				to = hex("#B4BDC8"),
			})
		end
		UIKit.box(at, 12, 52, 34, 15, hex("#DDE3EA"), { r = 7, rot = 38 })
		UIKit.box(at, 26, 42, 55, 40, hex("#E4E9EF"), { r = 12, to = hex("#A6B0BC"), z = 2 })
		UIKit.box(at, 24, 84, 59, 12, colors.red, { r = 4, to = colors.redDark, z = 2 })
		UIKit.box(at, 39, 48, 9, 24, colors.red, { r = 3, z = 3 })
		UIKit.box(at, 59, 48, 9, 24, colors.red, { r = 3, z = 3 })
		UIKit.box(at, 39, 64, 29, 11, colors.red, { r = 5, z = 3 })
		UIKit.box(at, 39, 46, 9, 8, colors.white, { r = 2, z = 4 })
		UIKit.box(at, 59, 46, 9, 8, colors.white, { r = 2, z = 4 })
	elseif id == "ITSol" then -- two servers, one catches the other
		for i, py in { 14, 56 } do
			UIKit.box(
				at,
				12,
				py,
				60,
				30,
				hex("#2A3038"),
				{ r = 6, to = hex("#15181C"), stroke = hex("#8A9099"), sw = 2 }
			)
			for slot = 0, 2 do
				UIKit.box(at, 34 + slot * 11, py + 11, 7, 8, hex("#5B6570"), { r = 2, z = 2 })
			end
			UIKit.box(at, 19, py + 11, 8, 8, if i == 1 then colors.red else colors.green, { r = 4, z = 2 })
		end
		UIKit.box(at, 72, 25, 16, 6, colors.yellow, { r = 3, z = 3 })
		UIKit.box(at, 82, 25, 6, 48, colors.yellow, { r = 3, z = 3 })
		UIKit.box(at, 74, 67, 14, 6, colors.yellow, { r = 3, z = 3 })
		UIKit.box(at, 72, 63, 11, 5, colors.yellow, { r = 2, rot = -45, z = 3 })
		UIKit.box(at, 72, 72, 11, 5, colors.yellow, { r = 2, rot = 45, z = 3 })
	elseif id == "FirstLevel" then -- the golden headset
		local gold, dark = hex("#FFD75A"), hex("#C98A12")
		UIKit.box(at, 22, 16, 56, 56, colors.white, { t = 1, rr = 0.5, stroke = gold, sw = 8 })
		UIKit.box(at, 10, 52, 80, 40, colors.card, { t = 1 })
		for _, px in { 10, 72 } do
			UIKit.box(at, px, 42, 18, 34, gold, { r = 8, to = dark, z = 3 })
		end
		UIKit.box(at, 76, 74, 6, 14, dark, { r = 3, z = 2 })
		UIKit.box(at, 54, 83, 28, 6, dark, { r = 3, z = 2 })
		UIKit.box(at, 44, 79, 16, 13, gold, { r = 6, to = dark, z = 3 })
	elseif id == "ComSol" then -- two plugs on one line
		UIKit.box(at, 20, 46, 60, 8, colors.red, { r = 4 })
		for _, px in { 8, 62 } do
			UIKit.box(at, px, 32, 30, 36, hex("#E4E9EF"), { r = 8, to = hex("#A6B0BC"), z = 2 })
			UIKit.box(at, px + 8, 42, 14, 16, hex("#3A424C"), { r = 4, z = 3 })
		end
	elseif id == "ITCore" then -- label maker with a fresh label
		UIKit.box(at, 30, 4, 34, 32, hex("#F5F7FA"), { r = 3 })
		UIKit.box(at, 36, 11, 22, 4, hex("#1A1D21"), { r = 2, z = 2 })
		UIKit.box(at, 36, 19, 15, 4, hex("#1A1D21"), { r = 2, z = 2 })
		UIKit.box(at, 17, 26, 66, 66, hex("#FFD04A"), { r = 14, to = hex("#E89A12"), z = 2 })
		UIKit.box(at, 24, 26, 46, 5, hex("#3A2A08"), { r = 2, z = 3 })
		UIKit.box(at, 26, 36, 48, 17, hex("#22301F"), { r = 5, z = 3 })
		UIKit.box(at, 31, 42, 24, 5, hex("#B9F2C0"), { r = 2, z = 4 })
		for i = 0, 7 do
			local tone = if i == 7 then colors.red else hex("#3A424C")
			UIKit.box(at, 27 + (i % 4) * 12, 60 + i // 4 * 13, 9, 9, tone, { r = 3, z = 3 })
		end
	elseif id == "Production" then -- magnetic screwdriver, a screw jumps to its tip
		local all = UIKit.box(at, 50, 50, 100, 100, colors.white, { c = true, t = 1, rot = 40 })
		UIKit.box(all, 37, -2, 26, 46, colors.red, { r = 10, to = colors.redDark, z = 2 })
		for _, px in { 43, 54 } do
			UIKit.box(all, px, 6, 4, 28, hex("#FF8DA6"), { r = 2, z = 3 })
		end
		UIKit.box(all, 40, 42, 20, 8, hex("#1A1D21"), { r = 3, z = 3 })
		UIKit.box(all, 46, 48, 8, 30, hex("#E4E9EF"), { r = 2, to = hex("#8E98A4"), z = 2 })
		UIKit.box(all, 41, 86, 18, 6, colors.yellow, { r = 3, z = 2 })
		UIKit.box(all, 47, 91, 6, 15, colors.yellow, { r = 3, to = hex("#C98A12"), z = 2 })
		for i, px in { 30, 64 } do
			UIKit.box(all, px, 74, 6, 14, hex("#4FB6FF"), { r = 3, rot = if i == 1 then 25 else -25, z = 2 })
		end
	elseif id == "Board" then -- golden fountain pen, it has just written a line
		local gold, dark = hex("#FFD75A"), hex("#C98A12")
		UIKit.box(at, 4, 88, 40, 4, colors.red, { r = 2 })
		UIKit.box(at, 40, 85, 9, 4, colors.red, { r = 2, rot = -35 })
		local all = UIKit.box(at, 54, 46, 100, 100, colors.white, { c = true, t = 1, rot = 40 })
		UIKit.box(all, 39, -8, 22, 46, gold, { r = 9, to = dark, z = 2 })
		UIKit.box(all, 43, -2, 4, 34, hex("#FFF3C4"), { r = 2, z = 3 })
		UIKit.box(all, 61, -2, 4, 30, dark, { r = 2, z = 3 })
		UIKit.box(all, 38, 36, 24, 6, colors.red, { r = 2, z = 3 })
		UIKit.box(all, 41, 42, 18, 30, gold, { r = 4, to = dark, z = 2 })
		UIKit.box(all, 45, 45, 3, 24, hex("#FFF3C4"), { r = 1, z = 3 })
		UIKit.box(all, 42, 71, 16, 6, colors.red, { r = 2, z = 3 })
		-- the nib gets narrow in steps
		for i, wide in { 14, 11, 8, 5, 2 } do
			UIKit.box(all, 50 - wide / 2, 73 + i * 4, wide, 5, gold, { r = 1, to = dark, z = 2 })
		end
		UIKit.box(all, 49, 80, 2, 12, hex("#7A5208"), { z = 3 })
		UIKit.box(all, 50, 80, 5, 5, hex("#7A5208"), { c = true, rr = 0.5, z = 3 })
	else
		Cards.star(at, 50, 50, 96, true)
	end
	return at
end

-- Slow rays of light behind something great.
local function addRays(parent: Instance, position: UDim2, turns: { (number) -> () })
	local rays = UIKit.box(parent, 0, 0, 0, 0, colors.white, { c = true, t = 1, name = "Rays" })
	rays.Position = position
	for i = 1, 12 do
		local thick = if i % 2 == 0 then 54 else 30
		local arm = UIKit.box(rays, 0, 0, 1500, thick, GOLD, { c = true, rot = i * 15, t = 1 })
		UIKit.box(arm, 0, 0, 750, thick, GOLD, { dir = 0, fade = { 1, 0.86 } })
		UIKit.box(arm, 750, 0, 750, thick, GOLD, { dir = 0, fade = { 0.86, 1 } })
	end
	table.insert(turns, function(time: number)
		rays.Rotation = time * 9
	end)
end

function Cards.party(parent: Frame)
	local gui = parent:FindFirstAncestorOfClass("ScreenGui")
	if not gui then
		return
	end
	local free = parent.AbsoluteSize / UIKit.scaleOf(gui)
	for _, x in { 40, free.X - 40 } do
		UIKit.burst(parent, x, free.Y, {
			count = 34,
			colors = PARTY,
			speed = 950,
			gravity = 900,
			life = 1.8,
			size = 12,
			up = true,
		})
	end
end

-- The frame of every card: dark veil, panel in the middle, keys, one clean end.
type Base = Card & {
	root: Frame,
	panel: Frame,
	keys: { [Enum.KeyCode]: () -> () },
	turns: { (number) -> () },
	after: (number, () -> ()) -> (),
	button: (props: { [string]: any }, key: Enum.KeyCode?, fn: () -> ()) -> TextButton,
	foot: number,
}
local function newCard(gui: ScreenGui, name: string, width: number, height: number, dy: number?): Base
	local alive = true
	local root = UIKit.box(gui, 0, 0, 0, 0, colors.white, { t = 1, z = 50, name = name })
	root.Size = UDim2.fromScale(1, 1)
	local veil = UIKit.dim(gui)
	veil.Name = "Veil"
	veil.BackgroundTransparency = 1
	veil.Parent = root
	UIKit.tween(veil, 0.25, { BackgroundTransparency = 0.22 })
	local home = UDim2.new(0.5, 0, 0.5, dy or 0)
	local panel = UIKit.panel({
		Name = "Card",
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = home + UDim2.fromOffset(0, 48),
		Size = UDim2.fromOffset(width, height),
		ZIndex = 3,
		radius = 28,
		shade = 0.82,
		shadow = 32,
		stroke = colors.white,
		strokeAlpha = 0.84,
		Parent = root,
	})
	UIKit.tween(panel, 0.28, { Position = home }, Enum.EasingStyle.Back)
	local keys: { [Enum.KeyCode]: () -> () } = {}
	local turns: { (number) -> () } = {}
	local born = os.clock()
	local time = 0
	local connections = {
		UserInputService.InputBegan:Connect(function(input, typed)
			local fn = keys[input.KeyCode]
			-- a key that was still meant for the game must not press a button here
			if fn and not typed and alive and os.clock() - born > 0.3 then
				Bus.fire("Sound", "click")
				fn()
			end
		end),
		RunService.RenderStepped:Connect(function(delta)
			if not UIKit.reducedMotion() then
				time += delta
				for _, turn in turns do
					turn(time)
				end
			end
		end),
	}
	local text = UIKit.label({
		Name = "Line",
		TextSize = 20,
		TextXAlignment = CENTER,
		Parent = panel,
	})
	local card = {} :: Base
	card.root, card.panel, card.keys, card.turns, card.foot = root, panel, keys, turns, height
	function card.alive()
		return alive
	end
	function card.close()
		if alive then
			alive = false
			for _, connection in connections do
				connection:Disconnect()
			end
			root:Destroy()
		end
	end
	function card.after(seconds, fn)
		task.delay(seconds, function()
			if alive then
				fn()
			end
		end)
	end
	function card.line(words, bad)
		text.Text = words
		text.TextColor3 = if bad then colors.yellow else colors.muted
	end
	function card.button(props, key, fn)
		props.Parent = panel
		props.TextXAlignment = Enum.TextXAlignment.Left
		local button = UIKit.button(props, function()
			if alive then
				fn()
			end
		end)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 24)
		pad.PaddingRight = UDim.new(0, 4)
		pad.Parent = button
		if key then
			keys[key] = fn
		end
		return button
	end
	return card
end

local function heading(panel: Instance, eyebrow: string, title: string, short: string?)
	UIKit.label({
		Position = UDim2.fromOffset(40, 26),
		Size = UDim2.fromOffset(620, 24),
		Text = string.upper(eyebrow),
		TextColor3 = Color3.fromHex("#FF4D78"),
		TextSize = 18,
		TextWrapped = false,
		bold = true,
		Parent = panel,
	})
	UIKit.label({
		Name = "Title",
		Position = UDim2.fromOffset(40, 50),
		Size = UDim2.fromOffset(640, 56),
		Text = title,
		TextSize = 52,
		TextWrapped = false,
		heavy = true,
		Parent = panel,
	})
	if short then
		UIKit.label({
			Position = UDim2.fromOffset(40, 106),
			Size = UDim2.fromOffset(640, 28),
			Text = short,
			TextColor3 = colors.muted,
			TextSize = 22,
			TextWrapped = false,
			Parent = panel,
		})
	end
end
local function caption(parent: Instance, x: number, y: number, text: string)
	UIKit.label({
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(300, 20),
		Text = text,
		TextColor3 = colors.grey,
		TextSize = 16,
		TextWrapped = false,
		bold = true,
		Parent = parent,
	})
end
local function numbered(parent: Instance, y: number, index: number, text: string, width: number)
	local dot = UIKit.box(parent, 40, y, 28, 28, colors.raised, { rr = 0.5 })
	UIKit.label({
		Size = UDim2.fromScale(1, 1),
		Text = tostring(index),
		TextSize = 18,
		TextXAlignment = CENTER,
		bold = true,
		Parent = dot,
	})
	UIKit.label({
		Position = UDim2.fromOffset(82, y),
		Size = UDim2.fromOffset(width, 28),
		Text = text,
		TextSize = 21,
		TextWrapped = false,
		Parent = parent,
	})
end

-- Briefing of a task -------------------------------------------------------------------------

export type Level = { name: string, open: boolean, done: boolean, pay: number }
export type Briefing = {
	department: string,
	name: string,
	short: string,
	how: { string },
	keys: { { string } },
	levels: { Level },
	picked: number,
	stars: number, -- best result, 0 = never played
	urgent: string?,
	streak: string?,
	snack: string?,
	refusal: string?, -- a friendly reason why it cannot start
}

function Cards.briefing(
	gui: ScreenGui,
	data: Briefing,
	on: { start: (level: number) -> (), back: () -> () }
): Card
	local card = newCard(gui, "Briefing", 1000, 604)
	local panel = card.panel
	heading(panel, data.department, data.name, data.short)

	local tags = row(panel, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -40, 0, 28),
		Size = UDim2.fromOffset(460, 36),
	}, 10, Enum.HorizontalAlignment.Right)
	if data.snack and not (data.streak and data.urgent) then -- three do not fit
		tag(tags, data.snack, Color3.fromHex("#FF9A3D"), "cup")
	end
	if data.streak then
		tag(tags, data.streak, colors.green, "career")
	end
	if data.urgent then
		tag(tags, data.urgent, GOLD, "clock")
	end
	UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -172, 0, 84),
		Size = UDim2.fromOffset(200, 36),
		Text = if data.stars > 0 then STRINGS.best else STRINGS.new,
		TextColor3 = colors.muted,
		TextSize = 18,
		TextWrapped = false,
		TextXAlignment = RIGHT,
		Parent = panel,
	})
	for i = 1, 3 do
		Cards.star(panel, 1000 - 40 - 20 - (3 - i) * 42, 100, 40, i <= data.stars)
	end
	UIKit.box(panel, 40, 150, 920, 1, colors.line)

	caption(panel, 40, 168, STRINGS.howTo)
	for i, text in data.how do
		numbered(panel, 196 + (i - 1) * 38, i, text, 520)
	end
	caption(panel, 660, 168, STRINGS.keys)
	for i, pair in data.keys do
		local y = 196 + (i - 1) * 38
		UIKit.keycap(pair[1], {
			Position = UDim2.fromOffset(660, y),
			Size = UDim2.fromOffset(math.max(32, #pair[1] * 10 + 20), 28),
			Parent = panel,
		})
		UIKit.label({
			Position = UDim2.fromOffset(660 + 84, y),
			Size = UDim2.fromOffset(230, 28),
			Text = pair[2],
			TextSize = 20,
			TextWrapped = false,
			Parent = panel,
		})
	end

	local picked = math.clamp(data.picked, 1, #data.levels)
	local paints: { () -> () } = {}
	local function pick(level: number)
		if data.levels[level] and data.levels[level].open then
			picked = level
			for _, paint in paints do
				paint()
			end
		end
	end
	local NUMBER_KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }
	for i, level in data.levels do
		local button = UIKit.button({
			Name = "Level" .. i,
			Position = UDim2.fromOffset(40 + (i - 1) * 312, 324),
			Size = UDim2.fromOffset(296, 156),
			kind = "ghost",
			radius = 18,
			stroke = colors.line,
			Parent = panel,
		}, function()
			pick(i)
		end)
		card.keys[NUMBER_KEYS[i]] = function()
			pick(i)
		end
		local edge = button:FindFirstChildOfClass("UIStroke") :: UIStroke
		local strong = if level.open then colors.white else colors.grey
		UIKit.label({
			Position = UDim2.fromOffset(24, 16),
			Size = UDim2.fromOffset(120, 20),
			Text = string.format(STRINGS.level, i),
			TextColor3 = if level.open then colors.muted else colors.grey,
			TextSize = 16,
			bold = true,
			Parent = button,
		})
		UIKit.label({
			Position = UDim2.fromOffset(24, 38),
			Size = UDim2.fromOffset(250, 34),
			Text = level.name,
			TextColor3 = strong,
			TextSize = 28,
			TextWrapped = false,
			bold = true,
			Parent = button,
		})
		local info = UIKit.label({
			Position = UDim2.fromOffset(24, 80),
			Size = UDim2.fromOffset(250, 28),
			Text = string.format(STRINGS.upTo, UIKit.money(level.pay)),
			TextColor3 = if level.open then GOLD else colors.grey,
			TextSize = 22,
			TextWrapped = false,
			bold = true,
			Parent = button,
		})
		local note = if not level.open
			then string.format(STRINGS.levelLocked, i - 1)
			elseif level.done then STRINGS.levelDone
			else STRINGS.levelOpen
		local noteColor = if not level.open
			then colors.muted
			elseif level.done then colors.green
			else colors.white
		UIKit.icon(if not level.open then "lock" elseif level.done then "check" else "arrow", {
			Position = UDim2.fromOffset(24, 117),
			Size = UDim2.fromOffset(18, 18),
			color = noteColor,
			Parent = button,
		})
		UIKit.label({
			Position = UDim2.fromOffset(52, 112),
			Size = UDim2.fromOffset(220, 28),
			Text = note,
			TextColor3 = noteColor,
			TextSize = 18,
			TextWrapped = false,
			Parent = button,
		})
		table.insert(paints, function()
			local mine = picked == i
			edge.Color = if mine then colors.red else colors.line
			edge.Thickness = if mine then 4 else 1
			button:SetAttribute("Kind", if mine then "secondary" else "ghost")
			button:SetAttribute("Picked", mine)
			button.BackgroundColor3 = if mine
				then colors.raised
				elseif level.open then colors.cardSoft
				else colors.card
			info.TextSize = if mine then 26 else 22
		end)
	end
	pick(picked)

	local line = panel:FindFirstChild("Line") :: TextLabel
	line.Position = UDim2.fromOffset(220, 512)
	line.Size = UDim2.fromOffset(460, 64)
	card.button({
		Name = "Back",
		Position = UDim2.fromOffset(40, 512),
		Size = UDim2.fromOffset(160, 64),
		Text = STRINGS.back,
		kind = "ghost",
		key = "Q",
	}, nil, on.back)
	local function start()
		if not data.refusal then
			on.start(picked)
		end
	end
	local button = card.button({
		Name = "Start",
		Position = UDim2.fromOffset(700, 512),
		Size = UDim2.fromOffset(260, 64),
		Text = STRINGS.start,
		TextSize = 28,
		key = "E",
		shade = 0.85,
	}, Enum.KeyCode.E, start)
	card.keys[Enum.KeyCode.Return] = start
	if data.refusal then
		card.line(data.refusal, true)
		UIKit.setEnabled(button, false)
	end
	return card
end

-- Exams --------------------------------------------------------------------------------------

export type ExamStory = {
	department: string,
	dept: string,
	name: string,
	story: { string },
	parts: { { name: string, level: string } },
	fail: number,
	pay: number,
	tool: string,
	info: string,
	level: number,
	project: { icon: string, final: boolean }?, -- no tool then
	passed: boolean,
	refusal: string?,
}

function Cards.exam(gui: ScreenGui, data: ExamStory, on: { start: () -> (), back: () -> () }): Card
	local card = newCard(gui, "Briefing", 1000, 604)
	local panel = card.panel
	heading(
		panel,
		string.format(
			if data.project and not data.project.final then STRINGS.project else STRINGS.exam,
			data.department
		),
		data.name
	)
	for i, text in data.story do
		UIKit.label({
			Position = UDim2.fromOffset(40, 112 + (i - 1) * 30),
			Size = UDim2.fromOffset(900, 28),
			Text = text,
			TextColor3 = if i == #data.story then colors.white else colors.muted,
			TextSize = 23,
			TextWrapped = false,
			Parent = panel,
		})
	end
	caption(panel, 40, 226, string.upper(string.format(STRINGS.partLevel, data.level)))
	local count = #data.parts
	local wide = (920 - (count - 1) * 36) / count
	for i, part in data.parts do
		local x = 40 + (i - 1) * (wide + 36)
		local at = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			Position = UDim2.fromOffset(x, 254),
			Size = UDim2.fromOffset(wide, 88),
			radius = 16,
			stroke = colors.line,
			Parent = panel,
		})
		local dot = UIKit.box(at, 20, 24, 40, 40, colors.red, { rr = 0.5 })
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = tostring(i),
			TextSize = 24,
			TextXAlignment = CENTER,
			bold = true,
			Parent = dot,
		})
		UIKit.label({
			Position = UDim2.fromOffset(76, 16),
			Size = UDim2.new(1, -84, 0, 30),
			Text = part.name,
			TextSize = 24,
			TextWrapped = false,
			bold = true,
			Parent = at,
		})
		UIKit.label({
			Position = UDim2.fromOffset(76, 44),
			Size = UDim2.new(1, -84, 0, 26),
			Text = part.level,
			TextColor3 = colors.muted,
			TextSize = 19,
			TextWrapped = false,
			Parent = at,
		})
		if i < count then
			UIKit.icon("arrow", {
				Position = UDim2.fromOffset(x + wide + 9, 289),
				Size = UDim2.fromOffset(18, 18),
				color = colors.grey,
				Parent = panel,
			})
		end
	end
	local prize = UIKit.panel({
		BackgroundColor3 = colors.ink,
		Position = UDim2.fromOffset(40, 366),
		Size = UDim2.fromOffset(920, 124),
		radius = 18,
		stroke = GOLD,
		strokeAlpha = 0.5,
		Parent = panel,
	})
	UIKit.glow(prize, 74, 62, 118, GOLD, 0.25)
	local project = data.project
	if project then
		local tile = UIKit.box(prize, 74, 62, 80, 80, GOLD, { c = true, r = 20, to = GOLD_DARK, z = 2 })
		UIKit.icon(project.icon, {
			Position = UDim2.fromOffset(20, 20),
			Size = UDim2.fromOffset(40, 40),
			color = colors.ink,
			Parent = tile,
		})
	else
		Cards.tool(prize, data.dept, 74, 62, 84).ZIndex = 2
	end
	caption(
		prize,
		150,
		18,
		if not project then STRINGS.reward elseif project.final then STRINGS.paysExam else STRINGS.pays
	)
	UIKit.label({
		Position = UDim2.fromOffset(150, 38),
		Size = UDim2.fromOffset(540, 36),
		Text = data.tool,
		TextSize = 30,
		TextWrapped = false,
		bold = true,
		Parent = prize,
	})
	UIKit.label({
		Position = UDim2.fromOffset(150, 74),
		Size = UDim2.fromOffset(560, 28),
		Text = data.info,
		TextColor3 = colors.muted,
		TextSize = 19,
		TextWrapped = false,
		Parent = prize,
	})
	UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -28, 0, 38),
		Size = UDim2.fromOffset(200, 48),
		Text = "+" .. UIKit.money(data.pay),
		TextColor3 = GOLD,
		TextSize = 40,
		TextWrapped = false,
		TextXAlignment = RIGHT,
		heavy = true,
		Parent = prize,
	})

	local line = panel:FindFirstChild("Line") :: TextLabel
	line.Position = UDim2.fromOffset(220, 512)
	line.Size = UDim2.fromOffset(460, 64)
	card.line(string.format(STRINGS.forgiven, data.fail))
	card.button({
		Name = "Back",
		Position = UDim2.fromOffset(40, 512),
		Size = UDim2.fromOffset(160, 64),
		Text = STRINGS.back,
		kind = "ghost",
		key = "Q",
	}, nil, on.back)
	local function start()
		if not data.refusal then
			on.start()
		end
	end
	local button = card.button({
		Name = "Start",
		Position = UDim2.fromOffset(700, 512),
		Size = UDim2.fromOffset(260, 64),
		Text = STRINGS.start,
		TextSize = 28,
		key = "E",
		shade = 0.85,
	}, Enum.KeyCode.E, start)
	card.keys[Enum.KeyCode.Return] = start
	if data.refusal then
		card.line(data.refusal, true)
		UIKit.setEnabled(button, false)
	end
	return card
end

-- Between the parts of an exam. Goes away by itself; any of the keys is quicker.
function Cards.part(
	gui: ScreenGui,
	data: { index: number, count: number, name: string, how: { string }, keys: { { string } } },
	seconds: number,
	done: () -> ()
): Card
	local card = newCard(gui, "Part", 760, 340)
	local panel = card.panel
	local ended = false
	local function finish()
		if not ended and card.alive() then
			ended = true
			done()
		end
	end
	heading(panel, string.format(STRINGS.part, data.index, data.count), data.name)
	for i = 1, data.count do
		UIKit.box(
			panel,
			760 - 40 - (data.count - i + 1) * 40 + 8,
			34,
			32,
			8,
			if i < data.index then colors.green elseif i == data.index then colors.red else colors.raised,
			{ r = 4 }
		)
	end
	for i, text in data.how do
		numbered(panel, 126 + (i - 1) * 38, i, text, 620)
	end
	local keys = row(panel, {
		Position = UDim2.fromOffset(40, 264),
		Size = UDim2.fromOffset(500, 40),
	}, 10, Enum.HorizontalAlignment.Left)
	for i, pair in data.keys do
		UIKit.keycap(pair[1], {
			Size = UDim2.fromOffset(math.max(32, #pair[1] * 10 + 20), 28),
			LayoutOrder = i * 2,
			Parent = keys,
		})
		UIKit.label({
			Size = UDim2.fromOffset(#pair[2] * 8 + 14, 28),
			Text = pair[2],
			TextSize = 18,
			TextColor3 = colors.muted,
			TextWrapped = false,
			LayoutOrder = i * 2 + 1,
			Parent = keys,
		})
	end
	card.button({
		Name = "Go",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -40, 1, -28),
		Size = UDim2.fromOffset(160, 56),
		Text = "Go",
		key = "E",
	}, Enum.KeyCode.E, finish)
	card.keys[Enum.KeyCode.Return] = finish
	card.after(seconds, finish)
	return card
end

-- Result -------------------------------------------------------------------------------------

local SLOTS = {
	{ x = -140, y = 8, size = 112, turn = -12 },
	{ x = 0, y = -24, size = 148, turn = 0 },
	{ x = 140, y = 8, size = 112, turn = 12 },
}
-- Three empty places on the upper edge; returns pop(i), which lets star i fall in.
local function starSlots(card: Base, scale: number): (index: number) -> ()
	local panel = card.panel
	local places: { Frame } = {}
	for i, at in SLOTS do
		local place = UIKit.box(panel, 0, 0, at.size * scale, at.size * scale, colors.white, {
			c = true,
			t = 1,
			rot = at.turn,
			z = 3,
		})
		place.Position = UDim2.new(0.5, at.x * scale, 0, at.y * scale)
		Cards.star(place, at.size * scale / 2, at.size * scale / 2, at.size * scale, false)
		places[i] = place
	end
	return function(index)
		local at = SLOTS[index]
		local size = at.size * scale
		local star = Cards.star(places[index], size / 2, size / 2, size, true)
		star.Name = "Won"
		star.ZIndex = 5
		local grow = Instance.new("UIScale")
		grow.Scale = if UIKit.reducedMotion() then 1 else 2.4
		grow.Parent = star
		UIKit.tween(grow, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
		Bus.fire("Sound", "correct")
		card.after(0.14, function()
			UIKit.burst(panel, panel.Size.X.Offset / 2 + at.x * scale, at.y * scale, {
				count = 16,
				colors = { GOLD, colors.white, GOLD_LIGHT },
				speed = 340,
				size = 9,
				z = 6,
			})
		end)
	end
end

local function counter(parent: Instance, x: number, y: number, width: number, icon: string, color: Color3)
	local at = UIKit.panel({
		BackgroundColor3 = colors.ink,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, 64),
		radius = 16,
		Parent = parent,
	})
	UIKit.icon(icon, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 22, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		color = color,
		Parent = at,
	})
	return UIKit.label({
		Position = UDim2.fromOffset(72, 0),
		Size = UDim2.new(1, -80, 1, 0),
		TextSize = 36,
		TextWrapped = false,
		bold = true,
		Parent = at,
	})
end
local function plusMoney(n: number): string
	return "+" .. UIKit.money(n)
end
local function plusXp(n: number): string
	return string.format("+%d %s", n, STRINGS.xp)
end

export type News = { text: string, icon: string, tone: string } -- tone: good, gold or plain
export type Outcome = {
	title: string,
	hint: string,
	stars: number,
	money: number,
	xp: number,
	news: { News },
	department: { have: number, need: number, all: number, passed: boolean }?,
	next: string?, -- name of the next level, when there is one
	nextFirst: boolean, -- the red button is "Next level", else "Again"
}

function Cards.result(
	gui: ScreenGui,
	data: Outcome,
	on: { again: () -> (), next: () -> (), back: () -> () }
): Card
	local WIDTH = 680
	local height = 356 + (if #data.news > 0 then 52 else 0) + (if data.department then 60 else 0)
	local card = newCard(gui, "TaskResult", WIDTH, height, 40)
	local panel = card.panel
	local best = data.stars == 3
	if best then
		addRays(card.root, UDim2.new(0.5, 0, 0.5, 40 - height / 2), card.turns)
	end
	local pop = starSlots(card, 1)
	UIKit.label({
		Name = "Title",
		Position = UDim2.fromOffset(24, 68),
		Size = UDim2.new(1, -48, 0, 54),
		Text = data.title,
		TextSize = 50,
		TextWrapped = false,
		TextXAlignment = CENTER,
		heavy = true,
		Parent = panel,
	})
	UIKit.label({
		Position = UDim2.fromOffset(24, 120),
		Size = UDim2.new(1, -48, 0, 28),
		Text = data.hint,
		TextColor3 = colors.muted,
		TextSize = 22,
		TextWrapped = false,
		TextXAlignment = CENTER,
		Parent = panel,
	})
	local money = counter(panel, 32, 168, 370, "coin", GOLD)
	local xp = counter(panel, 418, 168, 230, "career", colors.white)
	money.Text, xp.Text = plusMoney(0), plusXp(0)
	local y = 252

	if #data.news > 0 then
		local line = row(panel, {
			Position = UDim2.fromOffset(16, y),
			Size = UDim2.new(1, -32, 0, 36),
		}, 10, Enum.HorizontalAlignment.Center)
		for i, news in data.news do
			local color = if news.tone == "good"
				then colors.green
				elseif news.tone == "gold" then GOLD
				else colors.white
			local pill = tag(line, news.text, color, news.icon)
			pill.LayoutOrder = i
			local grow = Instance.new("UIScale")
			grow.Scale = if UIKit.reducedMotion() then 1 else 0
			grow.Parent = pill
			card.after(0.75 + data.stars * 0.26 + i * 0.14, function()
				UIKit.tween(grow, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
				Bus.fire("Sound", "plug")
			end)
		end
		y += 52
	end
	local dept = data.department
	if dept then
		local ready = dept.have >= dept.need
		UIKit.label({
			Position = UDim2.fromOffset(32, y - 2),
			Size = UDim2.new(1, -64, 0, 24),
			Text = if dept.passed
				then string.format(STRINGS.examDone, dept.have, dept.all)
				elseif ready then string.format(STRINGS.examReady, dept.have)
				else string.format(STRINGS.examBar, dept.have, dept.need),
			TextColor3 = if ready and not dept.passed then colors.green else colors.muted,
			TextSize = 18,
			TextWrapped = false,
			TextXAlignment = CENTER,
			Parent = panel,
		})
		local goal = if dept.passed then dept.all else dept.need
		local _, fill = UIKit.bar({
			Position = UDim2.fromOffset(32, y + 28),
			Size = UDim2.new(1, -64, 0, 8),
			color = if ready then colors.green else GOLD,
			radius = 4,
			Parent = panel,
		}, 0)
		card.after(0.9, function()
			fill(dept.have / goal)
		end)
	end

	local wide = if data.next then 196 else 302
	local bottom = height - 32 - 60
	card.button({
		Name = "Back",
		Position = UDim2.fromOffset(32, bottom),
		Size = UDim2.fromOffset(wide, 60),
		Text = STRINGS.back,
		kind = "ghost",
		key = "Q",
	}, nil, on.back)
	local first = data.next ~= nil and data.nextFirst
	card.button({
		Name = "Again",
		Position = UDim2.fromOffset(32 + wide + 12, bottom),
		Size = UDim2.fromOffset(wide, 60),
		Text = STRINGS.again,
		kind = if first then "secondary" else "primary",
		key = "R",
	}, Enum.KeyCode.R, on.again)
	if data.next then
		card.button({
			Name = "Next",
			Position = UDim2.fromOffset(32 + (wide + 12) * 2, bottom),
			Size = UDim2.fromOffset(616 - (wide + 12) * 2, 60),
			Text = STRINGS.next,
			kind = if first then "primary" else "secondary",
			key = "E",
		}, Enum.KeyCode.E, on.next)
	end
	card.keys[Enum.KeyCode.Return] = if first then on.next else on.again

	for i = 1, data.stars do
		card.after(0.24 + (i - 1) * 0.26, function()
			pop(i)
		end)
	end
	card.after(0.3 + data.stars * 0.26, function()
		Bus.fire("Sound", if best then "cheer" else "done")
		UIKit.count(money, 0, data.money, 0.7, plusMoney)
		UIKit.count(xp, 0, data.xp, 0.7, plusXp)
		if best then
			Cards.party(card.root)
		end
		card.after(0.7, function()
			Bus.fire("Sound", "coin")
		end)
	end)
	return card
end

-- The big moment: the exam is passed for the first time.
export type Reward = {
	department: string,
	dept: string,
	stars: number,
	money: number,
	xp: number,
	tool: string,
	info: string,
	next: string?,
	nextGoal: string?,
}
function Cards.reward(gui: ScreenGui, data: Reward, done: () -> ()): Card
	local card = newCard(gui, "TaskResult", 760, 516, 36)
	local panel = card.panel
	addRays(card.root, UDim2.new(0.5, 0, 0.5, -40), card.turns)
	local pop = starSlots(card, 0.78)
	UIKit.label({
		Name = "Title",
		Position = UDim2.fromOffset(24, 54),
		Size = UDim2.new(1, -48, 0, 58),
		Text = STRINGS.examPassed,
		TextSize = 54,
		TextWrapped = false,
		TextXAlignment = CENTER,
		heavy = true,
		Parent = panel,
	})
	UIKit.label({
		Position = UDim2.fromOffset(24, 110),
		Size = UDim2.new(1, -48, 0, 28),
		Text = data.department,
		TextColor3 = colors.muted,
		TextSize = 22,
		TextWrapped = false,
		TextXAlignment = CENTER,
		Parent = panel,
	})
	local money = counter(panel, 146, 148, 244, "coin", GOLD)
	local xp = counter(panel, 402, 148, 212, "career", colors.white)
	money.Text, xp.Text = plusMoney(0), plusXp(0)

	local prize = UIKit.panel({
		BackgroundColor3 = colors.ink,
		Position = UDim2.fromOffset(40, 232),
		Size = UDim2.fromOffset(680, 164),
		radius = 22,
		stroke = GOLD,
		strokeAlpha = 0.2,
		Parent = panel,
	})
	local grow = Instance.new("UIScale")
	grow.Scale = if UIKit.reducedMotion() then 1 else 0
	grow.Parent = prize
	UIKit.glow(prize, 104, 82, 158, GOLD, 0.35)
	local tool = Cards.tool(prize, data.dept, 104, 82, 124)
	tool.ZIndex = 2
	table.insert(card.turns, function(time: number)
		tool.Rotation = math.sin(time * 2.2) * 6
	end)
	caption(prize, 208, 26, STRINGS.newTool)
	UIKit.label({
		Position = UDim2.fromOffset(208, 46),
		Size = UDim2.fromOffset(450, 46),
		Text = data.tool,
		TextSize = 40,
		TextWrapped = false,
		bold = true,
		Parent = prize,
	})
	UIKit.label({
		Position = UDim2.fromOffset(208, 92),
		Size = UDim2.fromOffset(450, 52),
		Text = data.info,
		TextColor3 = colors.muted,
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = prize,
	})

	UIKit.label({
		Position = UDim2.fromOffset(40, 420),
		Size = UDim2.fromOffset(450, if data.nextGoal then 30 else 64),
		Text = if data.next then string.format(STRINGS.nextDept, data.next) else STRINGS.allDone,
		TextSize = if data.next then 24 else 20,
		TextColor3 = if data.next then colors.white else colors.muted,
		TextWrapped = data.next == nil,
		bold = data.next ~= nil,
		Parent = panel,
	})
	if data.nextGoal then
		UIKit.label({
			Position = UDim2.fromOffset(40, 450),
			Size = UDim2.fromOffset(450, 34),
			Text = data.nextGoal,
			TextColor3 = colors.muted,
			TextSize = 18,
			TextWrapped = true,
			Parent = panel,
		})
	end
	card.button({
		Name = "Back",
		Position = UDim2.fromOffset(500, 420),
		Size = UDim2.fromOffset(220, 64),
		Text = STRINGS.go,
		key = "E",
		shade = 0.85,
	}, Enum.KeyCode.E, done)
	card.keys[Enum.KeyCode.Return] = done

	for i = 1, data.stars do
		card.after(0.24 + (i - 1) * 0.26, function()
			pop(i)
		end)
	end
	local late = 0.4 + data.stars * 0.26
	card.after(late, function()
		UIKit.count(money, 0, data.money, 0.8, plusMoney)
		UIKit.count(xp, 0, data.xp, 0.8, plusXp)
		Bus.fire("Sound", "coin")
	end)
	card.after(late + 0.6, function()
		UIKit.tween(grow, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		Bus.fire("Sound", "promotion")
		UIKit.burst(panel, 144, 314, { count = 30, colors = PARTY, speed = 520, size = 10, z = 8 })
		Cards.party(card.root)
	end)
	return card
end

-- Not enough this time. Shows where it went wrong, and that it is close.
function Cards.failed(
	gui: ScreenGui,
	data: {
		title: string,
		hint: string,
		mistakes: number,
		allowed: number,
		parts: { { name: string, mistakes: number } },
	},
	on: { again: () -> (), back: () -> () }
): Card
	local count = #data.parts
	local height = 296 + count * 48
	local card = newCard(gui, "TaskResult", 640, height)
	local panel = card.panel
	UIKit.label({
		Name = "Title",
		Position = UDim2.fromOffset(40, 28),
		Size = UDim2.new(1, -80, 0, 52),
		Text = data.title,
		TextSize = 46,
		TextWrapped = false,
		heavy = true,
		Parent = panel,
	})
	UIKit.label({
		Position = UDim2.fromOffset(40, 80),
		Size = UDim2.new(1, -80, 0, 28),
		Text = data.hint,
		TextColor3 = colors.muted,
		TextSize = 21,
		TextWrapped = false,
		Parent = panel,
	})
	UIKit.label({
		Position = UDim2.fromOffset(40, 124),
		Size = UDim2.new(1, -80, 0, 24),
		Text = string.format(STRINGS.mistakes, data.mistakes, data.allowed),
		TextColor3 = GOLD,
		TextSize = 20,
		bold = true,
		Parent = panel,
	})
	local _, fill = UIKit.bar({
		Position = UDim2.fromOffset(40, 154),
		Size = UDim2.new(1, -80, 0, 10),
		color = GOLD,
		radius = 5,
		Parent = panel,
	}, 0)
	card.after(0.3, function()
		fill(data.allowed / math.max(data.mistakes, 1))
	end)
	for i, part in data.parts do
		local at = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			Position = UDim2.fromOffset(40, 184 + (i - 1) * 48),
			Size = UDim2.new(1, -80, 0, 40),
			radius = 10,
			Parent = panel,
		})
		UIKit.label({
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(0.6, 0, 1, 0),
			Text = part.name,
			TextSize = 20,
			TextWrapped = false,
			bold = true,
			Parent = at,
		})
		UIKit.label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 0),
			Size = UDim2.new(0.35, 0, 1, 0),
			Text = if part.mistakes == 0
				then STRINGS.mistakeNone
				elseif part.mistakes == 1 then STRINGS.mistakeOne
				else string.format(STRINGS.mistakeCount, part.mistakes),
			TextColor3 = if part.mistakes == 0 then colors.green else colors.muted,
			TextSize = 20,
			TextWrapped = false,
			TextXAlignment = RIGHT,
			Parent = at,
		})
	end
	card.button({
		Name = "Back",
		Position = UDim2.fromOffset(40, height - 92),
		Size = UDim2.fromOffset(180, 60),
		Text = STRINGS.back,
		kind = "ghost",
		key = "Q",
	}, nil, on.back)
	card.button({
		Name = "Again",
		Position = UDim2.fromOffset(236, height - 92),
		Size = UDim2.fromOffset(364, 60),
		Text = STRINGS.retry,
		key = "R",
	}, Enum.KeyCode.R, on.again)
	card.keys[Enum.KeyCode.Return], card.keys[Enum.KeyCode.E] = on.again, on.again
	Bus.fire("Sound", "locked")
	return card
end

-- One line for lists: names of a department that is next.
function Cards.departmentName(id: string?): string?
	local dept = Departments.get(id)
	return if dept then dept.name else nil
end

return Cards
