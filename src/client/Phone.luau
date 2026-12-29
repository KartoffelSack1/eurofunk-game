--!strict
-- The in-game smartphone. Key P opens the home screen; every app keeps a dock at the bottom.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Bus = require(script.Parent.Bus)
local Store = require(script.Parent.Store)
local UIKit = require(script.Parent.UIKit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local Steps = require(Shared:WaitForChild("Steps"))
local Text = require(Shared:WaitForChild("Text"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = {
	apps = {
		Tasks = "Tasks",
		Upgrades = "Upgrades",
		Career = "Career",
		Benefits = "Benefits",
		Settings = "Settings",
		PutAway = "Put away",
	} :: { [string]: string },
	benefitsHeading = "Benefits & forms",
	day = "Day %d",
	clockedIn = "Day %d, clocked in",
	clockedOut = "Day %d, clocked out",
	level = "Level %d",
	gym = "Free gym",
	gymMark = "Actually good",
	forms = "Forms",
	refund = "Refund form",
	status = "Status: %s",
	notSubmitted = "Not submitted yet.",
	inReview = "In review since 1969.",
	stamp = "IN REVIEW",
	submit = "Submit",
	submitAgain = "Submit again",
	laptop = "Laptop",
	laptopLevel = "Level %d of %d",
	laptopNow = "Desk fitting pays +%d %% now.",
	laptopNext = "Next level: +%d %%.",
	laptopMax = "This is the best laptop in the building.",
	pays = "What a desk pays",
	desk = "Desk Fit level %d",
	buy = "Buy for %s",
	max = "Max level",
	needMore = "Need %s more",
	departments = "Departments",
	path = "Your way up",
	here = "You are here",
	soon = "Coming soon",
	music = "Music",
	sfx = "Sounds",
	reducedMotion = "Reduced motion",
	keys = "Keys",
	keyList = {
		{ "P", "Phone" },
		{ "E", "Talk, use, next" },
		{ "Q", "Close a screen (or Esc)" },
	},
}
local HEX = Color3.fromHex
type App = { id: string, icon: string, top: Color3, low: Color3 }
local APPS: { App } = {
	{ id = "Tasks", icon = "list", top = HEX("#FF4D77"), low = HEX("#C10032") },
	{ id = "Upgrades", icon = "laptop", top = HEX("#5AB0FF"), low = HEX("#1F5FBF") },
	{ id = "Career", icon = "career", top = HEX("#FFC94D"), low = HEX("#D98512") },
	{ id = "Benefits", icon = "dumbbell", top = HEX("#58DE9D"), low = HEX("#1C8F5C") },
	{ id = "Settings", icon = "sliders", top = HEX("#9BA5B2"), low = HEX("#59626E") },
}
-- In the order of the apprenticeship. Only HERE can be played in this version.
local DEPARTMENTS = { "First Level Support", "IT Core", "Production", "Com-Sol", "M-Sol", "IT-Sol" }
local HERE = "Com-Sol"
local CAREER = { "Final exam", "Technician", "Project lead", "Department head", "CEO" }

local LAPTOP_PERCENT = 25 -- per level, same as Economy.deskFitPay
local WIDTH, HEIGHT = 400, 646
local BEZEL = 10
local PAD = 20
local HEADER = 104 -- status bar and title
local DOCK = 72
local GAP = 8
local ROW = 48
local HINT_ROW = 116
local SEND_EVERY = 0.2 -- seconds between setting messages while a slider moves

local colors = UIKit.colors
local box = UIKit.box

local Phone = {}

type Page = { scroll: ScrollingFrame, refresh: () -> () }

local function newPage(parent: Instance): Page
	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.CanvasSize = UDim2.new()
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = colors.grey
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Visible = false
	scroll.Parent = parent
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = scroll
	-- Row heights are known, so the canvas is simply their sum (AutomaticCanvasSize is off with UIScale).
	local function refresh()
		local total, count = 0, 0
		for _, child in scroll:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				total += child.Size.Y.Offset
				count += 1
			end
		end
		scroll.CanvasSize = UDim2.fromOffset(0, total + math.max(count - 1, 0) * GAP)
	end
	return { scroll = scroll, refresh = refresh }
end

local function appIcon(button: Instance, app: App, size: number)
	local tile = box(button, 0, 0, size, size, app.top, { to = app.low, r = size * 0.27, name = "Tile" })
	box(tile, size / 2, size * 0.26, size * 0.86, size * 0.42, colors.white, {
		c = true,
		r = size * 0.2,
		fade = { 0.72, 1 },
	})
	UIKit.icon(app.icon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size * 0.46, size * 0.46),
		ZIndex = 2,
		Parent = tile,
	})
end

-- Evening in the mountains. Nothing of it touches the round corners of the glass.
local function drawWallpaper(glass: Frame, width: number, height: number)
	local paper =
		box(glass, 0, 0, width, height, HEX("#24476E"), { r = 38, to = HEX("#E58A6B"), name = "Wallpaper" })
	local view = box(paper, 0, 48, width, height - 48 - 160, colors.white, { t = 1, clip = true })
	UIKit.glow(view, width * 0.7, 300, 340, HEX("#FFE3B0"), 0.8)
	box(view, width * 0.7, 300, 52, 52, HEX("#FFF3D6"), { c = true, rr = 0.5 })
	local low = height - 208
	local function peak(x: number, tall: number, color: Color3, dark: Color3, snow: boolean)
		local side = tall * 1.414
		box(view, x, low, side, side, color, { c = true, rot = 45, to = dark, dir = 0 })
		if snow then
			local cap = tall * 0.24 * 1.414
			box(view, x, low - tall + tall * 0.24, cap, cap, HEX("#E9D9DF"), {
				c = true,
				rot = 45,
				to = HEX("#B9A9BD"),
				dir = 0,
			})
		end
	end
	peak(70, 190, HEX("#8F7E98"), HEX("#5D5A80"), true)
	peak(360, 230, HEX("#8F7E98"), HEX("#5D5A80"), true)
	peak(214, 150, HEX("#6B6587"), HEX("#434A6E"), false)
	peak(10, 110, HEX("#50537A"), HEX("#353E60"), false)
	peak(330, 90, HEX("#454C72"), HEX("#2E3758"), false)
	-- the last hills fade into the dark valley
	box(view, 0, low - 60, width, 60, HEX("#2A3150"), { fade = { 1, 0 } })
	box(paper, 0, height - 161, width, 161, HEX("#2A3150"), { r = 38, to = HEX("#12172A") })
	box(paper, 0, height - 161, width, 60, HEX("#2A3150"), { to = HEX("#212743") })
end

function Phone.start()
	local gui = UIKit.screen("Phone", 30)
	gui.Enabled = false
	local isOpen = false
	local close: () -> ()
	UIKit.dim(gui).Activated:Connect(function()
		close()
	end)

	-- The device: metal edge, buttons at the sides, black border, glass
	local innerW, innerH = WIDTH - 2 * BEZEL, HEIGHT - 2 * BEZEL
	local body = UIKit.panel({
		Name = "Body",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Active = true,
		BackgroundColor3 = colors.black,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		radius = 48,
		shadow = 40,
		Parent = gui,
	})
	local fit = Instance.new("UIScale")
	fit.Parent = body
	for _, at in { { -5, 150, 52 }, { -5, 212, 52 }, { WIDTH + 1, 178, 84 } } do
		box(body, at[1], at[2], 4, at[3], HEX("#8E969F"), { r = 2, to = HEX("#565D66"), z = 0 })
	end
	for i, metal in { "#4B525B", "#D5DAE0", "#7C848E" } do
		local edge = Instance.new("UIStroke")
		edge.Color = HEX(metal)
		edge.Thickness = 5 - i
		edge.Parent = body
	end
	local glass = UIKit.panel({
		Name = "Glass",
		BackgroundColor3 = colors.ink,
		Position = UDim2.fromOffset(BEZEL, BEZEL),
		Size = UDim2.fromOffset(innerW, innerH),
		radius = 38,
		Parent = body,
	})
	drawWallpaper(glass, innerW, innerH)
	local home = box(glass, 0, 0, innerW, innerH, colors.white, { t = 1, z = 2, name = "Home" })
	local window = UIKit.panel({
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = colors.card,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(innerW, innerH),
		Visible = false,
		ZIndex = 3,
		radius = 38,
		shade = 0.72,
		Parent = glass,
	})
	local windowScale = Instance.new("UIScale")
	windowScale.Parent = window

	-- Status bar, above everything
	local bar = box(glass, 0, 0, innerW, 48, colors.white, { t = 1, z = 10, name = "StatusBar" })
	box(bar, innerW / 2, 26, 104, 28, colors.black, { c = true, rr = 0.5 })
	box(bar, innerW / 2 + 36, 26, 10, 10, HEX("#1B2A44"), { c = true, rr = 0.5, z = 2 })
	local clock = UIKit.label({
		Position = UDim2.fromOffset(32, 12),
		Size = UDim2.fromOffset(80, 28),
		TextSize = 22,
		TextWrapped = false,
		bold = true,
		Parent = bar,
	})
	for i = 1, 4 do
		box(bar, innerW - 92 + i * 6, 34 - i * 4, 4, i * 4, colors.white, { r = 1 })
	end
	box(bar, innerW - 60, 19, 26, 14, colors.white, { t = 1, r = 4, stroke = colors.white, st = 0.3 })
	box(bar, innerW - 58, 21, 18, 10, colors.white, { r = 2 })
	box(bar, innerW - 31, 23, 2, 6, colors.white, { r = 1, t = 0.3 })

	-- Home screen ----------------------------------------------------------------------------
	local openApp: (id: string) -> ()
	local bigClock = UIKit.label({
		Position = UDim2.fromOffset(0, 60),
		Size = UDim2.new(1, 0, 0, 84),
		TextSize = 108,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		Parent = home,
	})
	local dayText = UIKit.label({
		Position = UDim2.fromOffset(0, 146),
		Size = UDim2.new(1, 0, 0, 28),
		TextSize = 22,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = home,
	})
	local nextApp = "Tasks"
	local widget = UIKit.button({
		Name = "NextTask",
		BackgroundTransparency = 0.12,
		Position = UDim2.fromOffset(PAD, 188),
		Size = UDim2.fromOffset(innerW - 2 * PAD, 104),
		kind = "ghost",
		radius = 22,
		Parent = home,
	}, function()
		openApp(nextApp)
	end)
	local widgetTitle = UIKit.label({
		Position = UDim2.fromOffset(20, 12),
		Size = UDim2.new(1, -40, 0, 28),
		TextSize = 24,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
		bold = true,
		Parent = widget,
	})
	local widgetHint = UIKit.label({
		Position = UDim2.fromOffset(20, 42),
		Size = UDim2.new(1, -40, 0, 52),
		TextColor3 = colors.muted,
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = widget,
	})
	local ICON = 76
	local grid = table.clone(APPS)
	table.insert(grid, { id = "PutAway", icon = "phone", top = HEX("#3E4654"), low = HEX("#1D222B") })
	local badges: { [string]: Frame } = {}
	for index, app in grid do
		local column, line = (index - 1) % 3, (index - 1) // 3
		local gap = (innerW - 2 * PAD - 3 * ICON) / 3
		local button = UIKit.button({
			Name = app.id,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(PAD + gap / 2 + column * (ICON + gap), 320 + line * 124),
			Size = UDim2.fromOffset(ICON, ICON),
			radius = 20,
			Parent = home,
		}, function()
			if app.id == "PutAway" then
				close()
			else
				openApp(app.id)
			end
		end)
		appIcon(button, app, ICON)
		UIKit.label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, 6),
			Size = UDim2.fromOffset(112, 24),
			Text = STRINGS.apps[app.id],
			TextSize = 20,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = button,
		})
		badges[app.id] = box(
			button,
			ICON - 6,
			6,
			22,
			22,
			colors.red,
			{ c = true, rr = 0.5, z = 5, stroke = colors.white, sw = 2 }
		)
		badges[app.id].Visible = false
	end

	-- App window -----------------------------------------------------------------------------
	local goHome: () -> ()
	local back = UIKit.button({
		Name = "Back",
		Position = UDim2.fromOffset(PAD - 4, 52),
		Size = UDim2.fromOffset(44, 44),
		kind = "ghost",
		radius = 22,
		Parent = window,
	}, function()
		goHome()
	end)
	UIKit.icon("back", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(20, 20),
		Parent = back,
	})
	local heading = UIKit.label({
		Position = UDim2.fromOffset(PAD + 52, 52),
		Size = UDim2.fromOffset(216, 44),
		TextSize = 28,
		TextWrapped = false,
		bold = true,
		Parent = window,
	})
	local wallet = UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -PAD, 0, 52),
		Size = UDim2.fromOffset(100, 44),
		TextColor3 = colors.yellow,
		TextSize = 24,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = window,
	})
	local content = UIKit.panel({
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(PAD, HEADER),
		Size = UDim2.fromOffset(innerW - 2 * PAD, innerH - HEADER - DOCK - 32),
		radius = 0,
		Parent = window,
	})
	-- The dock never moves, so the next app is always one click away.
	local dock = box(glass, 12, innerH - DOCK - 22, innerW - 24, DOCK, colors.white, {
		t = 0.9,
		r = 24,
		z = 5,
		name = "Dock",
		stroke = colors.white,
		st = 0.88,
	})
	dock.Visible = false
	local homeBar = UIKit.button({
		Name = "HomeBar",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 1, 12),
		Size = UDim2.fromOffset(180, 44),
		ZIndex = 6,
		Parent = glass,
	}, function()
		goHome()
	end)
	box(homeBar, 90, 22, 128, 5, colors.white, { c = true, rr = 0.5, t = 0.25 })
	homeBar.Visible = false

	local pages: { [string]: Page } = {}
	for _, app in APPS do
		pages[app.id] = newPage(content)
	end
	local rowWidth = UDim.new(1, -8) -- leaves room for the scroll bar
	local function rowSize(height: number): UDim2
		return UDim2.new(rowWidth.Scale, rowWidth.Offset, 0, height)
	end

	-- Tasks: a line through the day -----------------------------------------------------------
	type TaskRow = {
		frame: Frame,
		node: Frame,
		ring: UIStroke,
		check: Frame,
		title: TextLabel,
		hint: TextLabel,
	}
	local taskRows: { TaskRow } = {}
	for index, step in Steps.list do
		local frame = UIKit.panel({
			BackgroundColor3 = colors.raised,
			LayoutOrder = index,
			Size = rowSize(ROW),
			radius = 16,
			Parent = pages.Tasks.scroll,
		})
		if index < #Steps.list then
			local rail = box(frame, 27, 24, 2, 0, colors.line, { z = 0 })
			rail.Size = UDim2.new(0, 2, 1, GAP)
		end
		local text = (Text.steps :: { [string]: any })[step.id] or { title = step.id, hint = "" }
		local node = box(
			frame,
			28,
			24,
			22,
			22,
			colors.card,
			{ c = true, rr = 0.5, z = 2, stroke = colors.line, sw = 2 }
		)
		taskRows[index] = {
			frame = frame,
			node = node,
			ring = node:FindFirstChildOfClass("UIStroke") :: UIStroke,
			check = UIKit.icon("check", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(12, 12),
				color = colors.ink,
				Parent = node,
			}),
			title = UIKit.label({
				Position = UDim2.fromOffset(56, 8),
				Size = UDim2.new(1, -68, 0, 32),
				Text = text.title,
				TextSize = 22,
				TextWrapped = false,
				TextTruncate = Enum.TextTruncate.AtEnd,
				bold = true,
				Parent = frame,
			}),
			hint = UIKit.label({
				Position = UDim2.fromOffset(56, 40),
				Size = UDim2.new(1, -72, 0, 72),
				Text = text.hint,
				TextColor3 = colors.muted,
				TextSize = 20,
				TextYAlignment = Enum.TextYAlignment.Top,
				Visible = false,
				Parent = frame,
			}),
		}
	end
	local shownStep = 0
	local function renderTasks(state: Types.State)
		local current = Steps.index(state.step) or 1
		if current == shownStep then
			return
		end
		shownStep = current
		for index, row in taskRows do
			local active, done = index == current, index < current
			row.check.Visible = done
			row.node.BackgroundColor3 = if done
				then colors.green
				elseif active then colors.red
				else colors.card
			row.ring.Color = if done then colors.green elseif active then colors.white else colors.line
			row.hint.Visible = active
			row.title.TextColor3 = if active then colors.white else colors.muted
			row.frame.BackgroundTransparency = if active then 0 else 1
			row.frame.Size = rowSize(if active then HINT_ROW else ROW)
		end
		pages.Tasks.refresh()
	end
	local function showCurrentTask()
		-- the finished row above stays in view, so the tick is seen
		pages.Tasks.scroll.CanvasPosition =
			Vector2.new(0, math.max(shownStep - 2, 0) * (ROW + GAP) * UIKit.scaleOf(gui) * fit.Scale)
	end

	-- Upgrades -------------------------------------------------------------------------------
	local shop = UIKit.panel({
		BackgroundColor3 = colors.raised,
		LayoutOrder = 1,
		Size = rowSize(296),
		radius = 20,
		shade = 0.8,
		Parent = pages.Upgrades.scroll,
	})
	local stageBox = UIKit.box(
		shop,
		0,
		0,
		innerW - 2 * PAD - 8,
		124,
		HEX("#2C5E93"),
		{ r = 20, to = HEX("#173252"), clip = true }
	)
	UIKit.glow(stageBox, 166, 64, 190, HEX("#8CC8FF"), 0.5)
	local machine = box(stageBox, 166, 62, 150, 92, HEX("#D5DAE0"), { c = true, t = 1, z = 2 })
	box(machine, 20, 2, 110, 74, HEX("#262B32"), { r = 7, stroke = HEX("#C5CCD4"), sw = 2 })
	box(machine, 26, 8, 98, 60, HEX("#16202E"), { r = 3, to = HEX("#26405E"), z = 2 })
	box(machine, 26, 8, 98, 8, colors.red, { r = 3, z = 3 })
	for i = 0, 3 do
		box(machine, 32, 22 + i * 10, 26 + i * 13 % 22, 4, HEX("#8CB4DA"), { r = 2, z = 3 })
	end
	box(machine, 82, 24, 34, 32, colors.green, { r = 3, z = 3, to = HEX("#1C8F5C") })
	box(machine, 4, 78, 142, 9, HEX("#E8ECF0"), { r = 4, to = HEX("#8E969F"), z = 2 })
	box(machine, 58, 78, 34, 4, HEX("#8E969F"), { r = 2, z = 3 })
	UIKit.label({
		Position = UDim2.fromOffset(20, 134),
		Size = UDim2.new(0.5, 0, 0, 32),
		Text = STRINGS.laptop,
		TextSize = 28,
		bold = true,
		Parent = shop,
	})
	local laptopLevel = UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 136),
		Size = UDim2.new(0.5, -20, 0, 28),
		TextColor3 = colors.muted,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = shop,
	})
	local pips: { Frame } = {}
	for i = 1, Economy.MAX_LAPTOP do
		local pip = box(shop, 0, 172, 0, 6, colors.line, { r = 3 })
		pip.Position = UDim2.new((i - 1) / Economy.MAX_LAPTOP, 20 - (i - 1) * 4, 0, 172)
		pip.Size = UDim2.new(1 / Economy.MAX_LAPTOP, -8, 0, 6)
		pips[i] = pip
	end
	local laptopEffect = UIKit.label({
		Position = UDim2.fromOffset(20, 184),
		Size = UDim2.new(1, -40, 0, 48),
		TextColor3 = colors.muted,
		TextSize = 20,
		Parent = shop,
	})
	local waiting = 0 -- a buy message is on its way since this moment
	local buy = UIKit.button({
		Name = "Buy",
		Position = UDim2.fromOffset(16, 236),
		Size = UDim2.new(1, -32, 0, 48),
		radius = 14,
		shade = 0.85,
		Parent = shop,
	}, function()
		if os.clock() - waiting > 1 then
			waiting = os.clock()
			Store.send({ type = "BuyUpgrade", id = "Laptop" })
		end
	end)
	local need = UIKit.label({
		LayoutOrder = 2,
		Size = rowSize(24),
		TextColor3 = colors.yellow,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		Parent = pages.Upgrades.scroll,
	})
	UIKit.label({
		LayoutOrder = 3,
		Size = rowSize(28),
		Text = STRINGS.pays,
		TextColor3 = colors.muted,
		TextSize = 20,
		bold = true,
		Parent = pages.Upgrades.scroll,
	})
	type Pay = { now: TextLabel, later: TextLabel, arrow: Frame }
	local pays: { Pay } = {}
	for level = 1, Economy.MAX_DESKFIT_LEVEL do
		local row = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			LayoutOrder = 3 + level,
			Size = rowSize(ROW),
			radius = 14,
			Parent = pages.Upgrades.scroll,
		})
		UIKit.label({
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -180, 1, 0),
			Text = string.format(STRINGS.desk, level),
			TextSize = 20,
			TextWrapped = false,
			Parent = row,
		})
		local function amount(right: number, color: Color3): TextLabel
			return UIKit.label({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, right, 0, 0),
				Size = UDim2.new(0, 72, 1, 0),
				TextColor3 = color,
				TextSize = 22,
				TextWrapped = false,
				TextXAlignment = Enum.TextXAlignment.Right,
				bold = true,
				Parent = row,
			})
		end
		pays[level] = {
			now = amount(-88, colors.white),
			later = amount(-16, colors.green),
			arrow = UIKit.icon("arrow", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -72, 0.5, 0),
				Size = UDim2.fromOffset(12, 12),
				color = colors.grey,
				Parent = row,
			}),
		}
	end
	pages.Upgrades.refresh()
	local function renderShop(state: Types.State)
		local cost = Economy.laptopCost(state.laptop)
		laptopLevel.Text = string.format(STRINGS.laptopLevel, state.laptop, Economy.MAX_LAPTOP)
		for i, pip in pips do
			pip.BackgroundColor3 = if i <= state.laptop then colors.white else colors.line
		end
		laptopEffect.Text = string.format(STRINGS.laptopNow, state.laptop * LAPTOP_PERCENT)
			.. "\n"
			.. (
				if cost
					then string.format(STRINGS.laptopNext, (state.laptop + 1) * LAPTOP_PERCENT)
					else STRINGS.laptopMax
			)
		for level, row in pays do
			row.now.Text = UIKit.money(Economy.deskFitPay(level, state.laptop))
			row.later.Text = if cost then UIKit.money(Economy.deskFitPay(level, state.laptop + 1)) else ""
			row.arrow.Visible = cost ~= nil
		end
		buy.Text = if cost then string.format(STRINGS.buy, UIKit.money(cost)) else STRINGS.max
		buy:SetAttribute("Kind", if cost and state.money < cost then "quiet" else "primary")
		UIKit.setEnabled(buy, cost ~= nil)
		if cost and state.money < cost then
			-- still pressable: the answer is a shake and this text
			need.Text = string.format(STRINGS.needMore, UIKit.money(cost - state.money))
			need.Visible = true
		else
			need.Visible = false
		end
		pages.Upgrades.refresh()
		badges.Upgrades.Visible = state.step == "BuyLaptop"
			or (state.laptop > 0 and cost ~= nil and state.money >= cost)
	end

	-- Career: the same line, from the first department to the big chair ------------------------
	local order = 0
	local function section(page: Page, text: string)
		order += 1
		UIKit.label({
			LayoutOrder = order,
			Size = rowSize(32),
			Text = text,
			TextColor3 = colors.muted,
			TextSize = 20,
			bold = true,
			Parent = page.scroll,
		})
	end
	local function careerRow(name: string, here: boolean, last: boolean)
		order += 1
		local row = UIKit.panel({
			BackgroundColor3 = colors.raised,
			BackgroundTransparency = if here then 0 else 1,
			LayoutOrder = order,
			Size = rowSize(ROW),
			radius = 16,
			Parent = pages.Career.scroll,
		})
		if not last then
			box(row, 27, 24, 2, ROW + GAP, colors.line, { z = 0 })
		end
		local node = box(row, 28, 24, 28, 28, if here then colors.red else colors.cardSoft, {
			c = true,
			rr = 0.5,
			z = 2,
			stroke = if here then colors.white else colors.line,
			sw = 2,
		})
		UIKit.icon(if here then "arrow" else "lock", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(14, 14),
			color = if here then colors.white else colors.grey,
			Parent = node,
		})
		UIKit.label({
			Position = UDim2.fromOffset(60, 0),
			Size = UDim2.new(1, -170, 1, 0),
			Text = name,
			TextSize = 20,
			TextColor3 = if here then colors.white else colors.muted,
			TextWrapped = false,
			bold = true,
			Parent = row,
		})
		UIKit.label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 0),
			Size = UDim2.new(0, 104, 1, 0),
			Text = if here then STRINGS.here else STRINGS.soon,
			TextColor3 = if here then colors.white else colors.grey,
			TextSize = 18,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = row,
		})
	end
	section(pages.Career, STRINGS.departments)
	for i, name in DEPARTMENTS do
		careerRow(name, name == HERE, i == #DEPARTMENTS)
	end
	section(pages.Career, STRINGS.path)
	for i, name in CAREER do
		careerRow(name, false, i == #CAREER)
	end
	pages.Career.refresh()

	-- Benefits and forms ---------------------------------------------------------------------
	local benefits = (Text :: any).benefits or {}
	order += 1
	local gym = UIKit.panel({
		Name = "Gym",
		BackgroundColor3 = HEX("#23865A"),
		LayoutOrder = order,
		Size = rowSize(116),
		radius = 20,
		shade = 0.72,
		Parent = pages.Benefits.scroll,
	})
	UIKit.icon("dumbbell", {
		Position = UDim2.fromOffset(20, 16),
		Size = UDim2.fromOffset(44, 44),
		Parent = gym,
	})
	UIKit.label({
		Position = UDim2.fromOffset(80, 20),
		Size = UDim2.new(1, -220, 0, 36),
		Text = STRINGS.gym,
		TextSize = 28,
		TextWrapped = false,
		bold = true,
		Parent = gym,
	})
	UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = colors.white,
		BackgroundTransparency = 0,
		Position = UDim2.new(1, -12, 0, 24),
		Size = UDim2.fromOffset(124, 28),
		Text = STRINGS.gymMark,
		TextColor3 = HEX("#14573A"),
		TextSize = 20,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		radius = 14,
		Parent = gym,
	})
	UIKit.label({
		Position = UDim2.fromOffset(20, 64),
		Size = UDim2.new(1, -40, 0, 46),
		Text = benefits.truth or "",
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = gym,
	})
	for _, praise in benefits.posters or {} do
		order += 1
		local row = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			LayoutOrder = order,
			Size = rowSize(68),
			radius = 16,
			Parent = pages.Benefits.scroll,
		})
		UIKit.icon("star", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 16, 0.5, 0),
			Size = UDim2.fromOffset(22, 22),
			color = colors.grey,
			Parent = row,
		})
		UIKit.label({
			Position = UDim2.fromOffset(52, 0),
			Size = UDim2.new(1, -64, 1, 0),
			Text = praise,
			TextColor3 = colors.muted,
			TextSize = 20,
			Parent = row,
		})
	end

	section(pages.Benefits, STRINGS.forms)
	local refund = (Text :: any).refundForm or {}
	local statuses: { string } = refund.statuses or {}
	if #statuses == 0 then
		statuses = { STRINGS.inReview }
	end
	order += 1
	local ink, paperInk = HEX("#1A1D21"), HEX("#59626E")
	local form = UIKit.panel({
		Name = "RefundForm",
		BackgroundColor3 = HEX("#F6F3EC"),
		LayoutOrder = order,
		Size = rowSize(260),
		radius = 8,
		shade = 0.93,
		Parent = pages.Benefits.scroll,
	})
	UIKit.label({
		Position = UDim2.fromOffset(20, 14),
		Size = UDim2.new(1, -40, 0, 30),
		Text = refund.title or STRINGS.refund,
		TextColor3 = ink,
		TextSize = 24,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
		bold = true,
		Parent = form,
	})
	UIKit.label({
		Position = UDim2.fromOffset(20, 44),
		Size = UDim2.new(1, -40, 0, 24),
		Text = refund.contact or "",
		TextColor3 = paperInk,
		TextSize = 20,
		TextWrapped = false,
		Parent = form,
	})
	for i = 0, 2 do
		box(form, 20, 88 + i * 18, 150 + i * 37 % 60, 6, HEX("#D3CFC4"), { r = 3 })
	end
	-- lands on the paper with every submit
	local stamp = UIKit.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -84, 0, 106),
		Rotation = -11,
		Size = UDim2.fromOffset(128, 40),
		Text = STRINGS.stamp,
		TextColor3 = colors.red,
		TextSize = 26,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		bold = true,
		radius = 6,
		stroke = colors.red,
		Parent = form,
	})
	local stampScale = Instance.new("UIScale")
	stampScale.Parent = stamp
	local formStatus = UIKit.label({
		Position = UDim2.fromOffset(20, 142),
		Size = UDim2.new(1, -40, 0, 50),
		Text = string.format(STRINGS.status, STRINGS.notSubmitted),
		TextColor3 = ink,
		TextSize = 20,
		Parent = form,
	})
	local submitted = 0
	local submit: TextButton
	submit = UIKit.button({
		Name = "Submit",
		Position = UDim2.fromOffset(16, 196),
		Size = UDim2.new(1, -32, 0, 48),
		Text = STRINGS.submit,
		kind = "secondary",
		radius = 14,
		Parent = form,
	}, function()
		-- goes round in circles on purpose: this form is never approved
		formStatus.Text = string.format(STRINGS.status, statuses[submitted % #statuses + 1])
		submitted += 1
		submit.Text = STRINGS.submitAgain
		stamp.Visible = true
		stampScale.Scale = if UIKit.reducedMotion() then 1 else 1.8
		UIKit.tween(stampScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	pages.Benefits.refresh()

	-- Settings -------------------------------------------------------------------------------
	local touchedAt: { [string]: number } = {} -- the server's echo must not undo a newer change
	local function settingRow(text: string, index: number): Frame
		local row = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			LayoutOrder = index,
			Size = rowSize(64),
			radius = 16,
			Parent = pages.Settings.scroll,
		})
		UIKit.label({
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -96, 1, 0),
			Text = text,
			TextSize = 22,
			bold = true,
			Parent = row,
		})
		return row
	end
	local function volumeRow(key: string, text: string, index: number, value: number): (number) -> ()
		local sentAt = 0
		local _, set = UIKit.slider(
			{
				Position = UDim2.fromOffset(112, 4),
				Size = UDim2.new(1, -124, 0, UIKit.sizes.touch),
				Parent = settingRow(text, index),
			},
			value,
			function(new, done)
				touchedAt[key] = os.clock()
				if done or os.clock() - sentAt > SEND_EVERY then
					sentAt = os.clock()
					Store.send({ type = "SetSetting", key = key, value = new })
				end
				if done and key == "sfx" then
					task.delay(0.2, Bus.fire, "Sound", "click") -- lets the player hear the new volume
				end
			end
		)
		return set
	end
	local setMusic = volumeRow("music", STRINGS.music, 1, 0.5)
	local setSfx = volumeRow("sfx", STRINGS.sfx, 2, 0.8)
	local _, setReduced = UIKit.toggle(
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 4),
			Parent = settingRow(STRINGS.reducedMotion, 3),
		},
		false,
		function(on)
			touchedAt.reducedMotion = os.clock()
			Store.send({ type = "SetSetting", key = "reducedMotion", value = on })
		end
	)
	UIKit.label({
		LayoutOrder = 4,
		Size = rowSize(32),
		Text = STRINGS.keys,
		TextColor3 = colors.muted,
		TextSize = 20,
		bold = true,
		Parent = pages.Settings.scroll,
	})
	for i, pair in STRINGS.keyList do
		local row = UIKit.panel({
			BackgroundTransparency = 1,
			LayoutOrder = 4 + i,
			Size = rowSize(40),
			Parent = pages.Settings.scroll,
		})
		UIKit.keycap(pair[1], { Position = UDim2.fromOffset(16, 6), Parent = row })
		UIKit.label({
			Position = UDim2.fromOffset(60, 0),
			Size = UDim2.new(1, -64, 1, 0),
			Text = pair[2],
			TextSize = 20,
			TextWrapped = false,
			Parent = row,
		})
	end
	pages.Settings.refresh()
	local function renderSettings(settings: Types.Settings)
		local function fresh(key: string): boolean
			return os.clock() - (touchedAt[key] or 0) > 1
		end
		if fresh("music") then
			setMusic(settings.music)
		end
		if fresh("sfx") then
			setSfx(settings.sfx)
		end
		if fresh("reducedMotion") then
			setReduced(settings.reducedMotion)
		end
	end

	-- Moving around --------------------------------------------------------------------------
	type DockIcon = { button: TextButton, mark: Frame }
	local dockIcons: { [string]: DockIcon } = {}
	local current: string? = nil
	local function showPage(id: string)
		heading.Text = if id == "Benefits" then STRINGS.benefitsHeading else STRINGS.apps[id]
		for name, page in pages do
			page.scroll.Visible = name == id
			dockIcons[name].mark.Visible = name == id
		end
		if id == "Tasks" then
			showCurrentTask()
		end
	end
	function openApp(id: string)
		local fresh = current == nil
		if current == id then
			return
		end
		current = id
		showPage(id)
		home.Visible = false
		dock.Visible, homeBar.Visible, window.Visible = true, true, true
		if fresh then
			-- the window grows out of the home screen
			windowScale.Scale = if UIKit.reducedMotion() then 1 else 0.86
			UIKit.tween(windowScale, 0.24, { Scale = 1 }, Enum.EasingStyle.Quint)
		else
			content.Position = UDim2.fromOffset(PAD + (if UIKit.reducedMotion() then 0 else 24), HEADER)
			UIKit.tween(content, 0.2, { Position = UDim2.fromOffset(PAD, HEADER) }, Enum.EasingStyle.Quint)
		end
	end
	local homeRun = 0
	function goHome()
		if not current then
			return
		end
		current = nil
		homeRun += 1
		local run = homeRun
		dock.Visible, homeBar.Visible = false, false
		home.Visible = true
		UIKit.tween(windowScale, 0.16, { Scale = 0.86 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(if UIKit.reducedMotion() then 0 else 0.13, function()
			if homeRun == run and current == nil then
				window.Visible = false
				windowScale.Scale = 1
			end
		end)
	end
	for index, app in APPS do
		local slot = (innerW - 24) / #APPS
		local button = UIKit.button({
			Name = app.id,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset((index - 0.5) * slot, DOCK / 2 - 3),
			Size = UDim2.fromOffset(48, 48),
			radius = 13,
			Parent = dock,
		}, function()
			openApp(app.id)
		end)
		appIcon(button, app, 48)
		dockIcons[app.id] = {
			button = button,
			mark = box(button, 24, 57, 6, 6, colors.white, { c = true, rr = 0.5 }),
		}
	end

	UIKit.onLayout(gui, function(_, height)
		fit.Scale = math.min((height - 16) / HEIGHT, 1.1)
	end)

	-- Open and close -------------------------------------------------------------------------
	local run = 0
	local offEscape: (() -> ())? = nil
	local away = UDim2.new(0.5, 0, 1.5, 120)
	function close()
		if not isOpen then
			return
		end
		isOpen = false
		run += 1
		local mine = run
		if offEscape then
			offEscape()
			offEscape = nil
		end
		UIKit.setBusy("Phone", false)
		UIKit.holdStill("Phone", false)
		UIKit.tween(body, 0.25, { Rotation = 6 })
		local tween =
			UIKit.tween(body, 0.25, { Position = away }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween.Completed:Once(function()
			if run == mine then
				gui.Enabled = false
			end
		end)
	end
	local function open()
		if isOpen or UIKit.isBusy() then
			return
		end
		isOpen = true
		run += 1
		UIKit.setBusy("Phone", true)
		UIKit.holdStill("Phone", true)
		offEscape = UIKit.onEscape(function()
			if current then
				goHome()
			else
				close()
			end
		end)
		current = nil
		window.Visible, dock.Visible, homeBar.Visible, home.Visible = false, false, false, true
		body.Position = away
		body.Rotation = if UIKit.reducedMotion() then 0 else 8
		gui.Enabled = true
		UIKit.tween(body, 0.4, { Rotation = 0 }, Enum.EasingStyle.Quint)
		UIKit.tween(body, 0.38, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quint)
	end
	local function toggle()
		if isOpen then
			close()
		else
			open()
		end
	end
	Bus.on("OpenPhone", toggle)
	Bus.on("UiBusy", function()
		if isOpen and UIKit.othersBusy() then
			close() -- a dialog or minigame started
		end
	end)
	Players.LocalPlayer.CharacterRemoving:Connect(function()
		close()
	end)
	UserInputService.InputBegan:Connect(function(input, typed)
		if not typed and input.KeyCode == Enum.KeyCode.P then
			toggle()
		end
	end)

	local function renderHome(state: Types.State)
		local data = state :: any -- older saves know nothing about the chip
		local minutes = math.floor(tonumber(data.minutes) or 480)
		local time = string.format("%02d:%02d", minutes // 60 % 24, minutes % 60)
		clock.Text, bigClock.Text = time, time
		dayText.Text = string.format(
			if not data.chip
				then STRINGS.day
				elseif data.clockedIn then STRINGS.clockedIn
				else STRINGS.clockedOut,
			tonumber(data.day) or 1
		)
		local trip = state.trip
		local step: string = if state.step == "Done" and trip then Steps.ofTrip(trip) else state.step
		local text = (Text.steps :: { [string]: any })[step] or { title = step, hint = "" }
		widgetTitle.Text, widgetHint.Text = text.title, text.hint
		nextApp = if step == "BuyLaptop" then "Upgrades" else "Tasks"
	end

	local shownMoney: number? = nil
	Store.subscribe(function(state, effects)
		renderHome(state)
		renderTasks(state)
		renderShop(state)
		renderSettings(state.settings)
		UIKit.count(wallet, shownMoney or state.money, state.money, 0.4, UIKit.money)
		shownMoney = state.money
		for _, effect in effects do
			if effect.type == "UpgradeBought" then
				waiting = 0
				Bus.fire("Sound", "upgrade")
				stageBox.BackgroundColor3 = colors.green
				UIKit.tween(stageBox, 0.6, { BackgroundColor3 = colors.white })
				if isOpen then
					UIKit.burst(
						stageBox,
						166,
						64,
						{ count = 24, colors = { colors.green, colors.white, colors.yellow }, speed = 320 }
					)
				end
			elseif effect.type == "NotEnough" then
				waiting = 0
				if isOpen then
					Bus.fire("Sound", "wrong")
					UIKit.shake(buy)
				end
			end
		end
	end)
end

return Phone
