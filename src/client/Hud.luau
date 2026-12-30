--!strict
-- Always-visible game info: chip card with the game clock, current task, money and level, phone button, banners.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Bus = require(script.Parent.Bus)
local SnackArt = require(script.Parent.SnackArt)
local Store = require(script.Parent.Store)
local UIKit = require(script.Parent.UIKit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Company = require(Shared:WaitForChild("Company"))
local Economy = require(Shared:WaitForChild("Economy"))
local Departments = require(Shared:WaitForChild("Departments"))
local Game = require(Shared:WaitForChild("Game"))
local Goals = require(Shared:WaitForChild("Goals"))
local Shop = require(Shared:WaitForChild("Shop"))
local Snacks = require(Shared:WaitForChild("Snacks"))
local Steps = require(Shared:WaitForChild("Steps"))
local Text = require(Shared:WaitForChild("Text"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = {
	level = "Level %d",
	metres = "%d m",
	done = "Done: %s",
	levelUp = "You reached level %d!",
	needMore = "Need %s more",
	reward = "+%s   +%d XP",
	rewardXp = "+%d XP",
	phoneKey = "P",
	runKey = "Shift",
	run = "Run",
	day = "Day %d",
	noChip = "No chip yet",
	clockedIn = "Clocked in",
	clockedOut = "Clocked out",
	chipNew = "You have your own chip now",
	laptopOpen = "Laptop open",
	laptopLocked = "Locked",
	jause = "Leberkäsjause!",
	jausePay = "You pay %s",
	money = "+%s",
	perSecond = "+%s/s",
	streak = "%d in a row, %s",
	met = "Welcome to %s",
	passed = "%s passed. New tool: %s",
	siteOpened = "%s is open. Place %d of %d.",
	boost = "CEO boost +%d%%",
	dayDone = "Day %d is done. Bonus: %s",
}
local STUDS_PER_METRE = 3.571
local XP_PER_LEVEL = 100
local CHIP_WIDTH = 248
local SIDE_WIDTH = 276
local SIDE_HEIGHT = 72
local EXTRA_HEIGHT = 34 -- of the money card, for income and streak
local PHONE_SIZE = 72
local COINS = 9
local LAPTOP_HEIGHT = 40
local BOOST_WIDTH, BOOST_HEIGHT = 200, 44
local SNACK_WIDTH, SNACK_HEIGHT = 200, 52
local RANK_WIDTH = 150 -- of the rank name in the money card
local FIRE = Color3.fromHex("#FF9A3D")
local EVENING = 1020 -- minutes, 17:00
local LOCKED_SECONDS = 1.5
local BANNER_HEIGHT = 48
local JAUSE_WIDTH, JAUSE_HEIGHT = 480, 136

local colors = UIKit.colors

local Hud = {}

function Hud.level(xp: number): (number, number)
	return math.floor(xp / XP_PER_LEVEL) + 1, xp % XP_PER_LEVEL
end

local function waypointPosition(id: string, from: Vector3): Vector3?
	local best: Vector3?, bestStuds = nil, math.huge
	for _, anchor in CollectionService:GetTagged("Waypoint") do
		if anchor:IsA("BasePart") and anchor:GetAttribute("Id") == id then
			local studs = (anchor.Position - from).Magnitude
			if studs < bestStuds then
				best, bestStuds = anchor.Position, studs
			end
		end
	end
	return best
end

-- A Leberkässemmel, 104 x 88, drawn from frames.
local function drawSemmel(parent: Instance)
	local hex, box = Color3.fromHex, UIKit.box
	local at = box(parent, 16, 24, 104, 88, colors.white, { t = 1, name = "Semmel" })
	box(at, 52, 84, 92, 10, colors.black, { c = true, rr = 0.5, t = 0.6 })
	box(at, 9, 56, 86, 24, hex("#D79A52"), { r = 12, to = hex("#A96E31"), z = 1 })
	box(at, 9, 4, 86, 44, hex("#EDB96E"), { r = 22, to = hex("#C98A45"), z = 2 })
	box(at, 24, 9, 34, 6, hex("#FBDDA6"), { r = 3, z = 3, t = 0.2 })
	for _, x in { 36, 52, 68 } do
		box(at, x, 25, 4, 18, hex("#A86C30"), { c = true, r = 2, z = 3, rot = 14 })
	end
	box(at, 2, 42, 100, 20, hex("#EBA08F"), { r = 5, to = hex("#CC7766"), z = 4 })
	box(at, 2, 42, 100, 5, hex("#8E4B30"), { r = 3, z = 5 })
	box(at, 14, 58, 70, 7, hex("#F2C230"), { r = 3, z = 6 })
	box(at, 66, 60, 9, 14, hex("#F2C230"), { r = 4, z = 6 })
end

-- The chip on its ring, 48 x 56. Returns the small light.
local function drawFob(parent: Instance): (Frame, Frame)
	local hex, box = Color3.fromHex, UIKit.box
	local at = box(parent, 14, 8, 48, 56, colors.white, { t = 1, name = "Fob" })
	box(at, 24, 8, 12, 12, colors.white, { c = true, t = 1, rr = 0.5, stroke = hex("#C5CCD4"), sw = 2 })
	box(at, 5, 14, 38, 40, hex("#F7F9FB"), { r = 14, to = hex("#AEB6C0"), z = 2 })
	box(at, 24, 35, 22, 22, colors.red, { c = true, r = 8, z = 3 })
	box(at, 24, 35, 12, 12, hex("#DDE2E7"), { c = true, r = 4, z = 4 })
	local light = box(at, 38, 19, 8, 8, colors.grey, { c = true, rr = 0.5, z = 5 })
	return light, at
end

function Hud.start()
	local gui = UIKit.screen("Hud", 10)
	local busy = UIKit.isBusy()
	gui.Enabled = not busy
	local margin, width, height = 24, 1280, 662

	-- Chip card: the game clock and whether the player is clocked in
	local function side(name: string, width_: number): Frame
		return UIKit.panel({
			Name = name,
			BackgroundTransparency = 0.04,
			Size = UDim2.fromOffset(width_, SIDE_HEIGHT),
			radius = 16,
			shade = 0.82,
			stroke = colors.white,
			strokeAlpha = 0.88,
			shadow = 14,
			Parent = gui,
		})
	end
	local badgeCard = side("ChipCard", CHIP_WIDTH)
	local light, fob = drawFob(badgeCard)
	local timeText = UIKit.label({
		Name = "Time",
		Position = UDim2.fromOffset(76, 8),
		Size = UDim2.fromOffset(104, 36),
		TextSize = 40,
		TextWrapped = false,
		bold = true,
		Parent = badgeCard,
	})
	local dayText = UIKit.label({
		Position = UDim2.new(1, -80, 0, 14),
		Size = UDim2.fromOffset(64, 28),
		TextColor3 = colors.muted,
		TextSize = 20,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = badgeCard,
	})
	local chipState = UIKit.label({
		Position = UDim2.fromOffset(76, 42),
		Size = UDim2.new(1, -88, 0, 22),
		TextColor3 = colors.muted,
		TextSize = 20,
		TextWrapped = false,
		Parent = badgeCard,
	})

	-- Money and level share one card
	local money = side("Money", SIDE_WIDTH)
	money.AnchorPoint = Vector2.new(1, 0)
	local coinIcon = UIKit.icon("coin", {
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.fromOffset(28, 28),
		Parent = money,
	})
	local moneyText = UIKit.label({
		Position = UDim2.fromOffset(54, 10),
		Size = UDim2.new(1, -138, 0, 32),
		TextSize = 30,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		bold = true,
		Parent = money,
	})
	local gain = UIKit.label({
		Name = "Gain",
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(SIDE_WIDTH, 32),
		TextSize = 24,
		TextColor3 = colors.yellow,
		TextStrokeColor3 = colors.black,
		TextStrokeTransparency = 0.4,
		TextTransparency = 1,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
		bold = true,
		Parent = gui,
	})
	local levelText = UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 12),
		Size = UDim2.fromOffset(84, 28),
		TextSize = 20,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = money,
	})
	local xpText = UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 42),
		Size = UDim2.fromOffset(72, 20),
		TextColor3 = colors.muted,
		TextSize = 18,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = money,
	})
	local _, setXp = UIKit.bar({
		BackgroundColor3 = colors.line,
		Name = "Xp",
		Position = UDim2.fromOffset(16, 50),
		Size = UDim2.new(1, -112, 0, 6),
		color = colors.white,
		Parent = money,
	}, 0)
	-- after the story day the rank stands here, the bar gets shorter
	local shownRank = ""
	local function drawRank(state: Types.State)
		local name = if state.step == "Done" then Departments.ranks[Departments.rank(state) + 1] else ""
		if name == shownRank then
			return
		end
		shownRank = name
		xpText.Size = UDim2.fromOffset(if name ~= "" then RANK_WIDTH else 72, 20)
		xpText.TextColor3 = if name ~= "" then colors.yellow else colors.muted
		local bar = money:FindFirstChild("Xp") :: Frame
		bar.Size = UDim2.new(1, -40 - (if name ~= "" then RANK_WIDTH else 72), 0, 6)
	end

	-- Second line of the card: money that comes by itself, and perfect tasks in a row
	local extra = UIKit.box(money, 0, SIDE_HEIGHT - 4, SIDE_WIDTH, EXTRA_HEIGHT, colors.white, {
		t = 1,
		name = "Extra",
	})
	UIKit.box(extra, 16, 0, SIDE_WIDTH - 32, 1, colors.line)
	local incomeText = UIKit.label({
		Name = "Income",
		Position = UDim2.fromOffset(16, 4),
		Size = UDim2.fromOffset(124, 28),
		TextColor3 = colors.green,
		TextSize = 20,
		TextWrapped = false,
		bold = true,
		Parent = extra,
	})
	local flame = UIKit.icon("flame", {
		Name = "Flame",
		Size = UDim2.fromOffset(18, 18),
		color = FIRE,
		Parent = extra,
	})
	local flameScale = Instance.new("UIScale")
	flameScale.Parent = flame
	local streakText = UIKit.label({
		Name = "Streak",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(SIDE_WIDTH - 16, 4),
		Size = UDim2.fromOffset(124, 28),
		TextColor3 = FIRE,
		TextSize = 20,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		bold = true,
		Parent = extra,
	})
	extra.Visible = false

	-- Laptop left unlocked: a chip below the level card. A short green tick when it gets locked.
	local chip = UIKit.panel({
		Name = "LaptopChip",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 0.04,
		Size = UDim2.fromOffset(152, LAPTOP_HEIGHT),
		Visible = false,
		radius = 12,
		stroke = colors.white,
		strokeAlpha = 0.88,
		shadow = 10,
		Parent = gui,
	})
	local function chipIcon(name: string, color: Color3): Frame
		return UIKit.icon(name, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 14, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
			color = color,
			Parent = chip,
		})
	end
	local openIcon = chipIcon("laptop", colors.yellow)
	local lockedIcon = chipIcon("check", colors.green)
	local chipText = UIKit.label({
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -52, 1, 0),
		TextSize = 18,
		TextWrapped = false,
		bold = true,
		Parent = chip,
	})
	-- The CEO boost: a pill with a clock that runs out
	local boost = UIKit.panel({
		Name = "Boost",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 0.04,
		Size = UDim2.fromOffset(BOOST_WIDTH, BOOST_HEIGHT),
		Visible = false,
		radius = 14,
		stroke = colors.yellow,
		strokeAlpha = 0.45,
		shadow = 10,
		Parent = gui,
	})
	UIKit.icon("bolt", {
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.fromOffset(20, 20),
		color = colors.yellow,
		Parent = boost,
	})
	local boostText = UIKit.label({
		Position = UDim2.fromOffset(38, 4),
		Size = UDim2.fromOffset(120, 28),
		TextSize = 18,
		TextWrapped = false,
		bold = true,
		Parent = boost,
	})
	local boostClock = UIKit.label({
		Name = "Clock",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 4),
		Size = UDim2.fromOffset(50, 28),
		TextColor3 = colors.yellow,
		TextSize = 20,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = boost,
	})
	local boostTrack = UIKit.box(boost, 12, BOOST_HEIGHT - 10, BOOST_WIDTH - 24, 4, colors.line, { r = 2 })
	local boostFill = UIKit.box(boostTrack, 0, 0, 0, 0, colors.yellow, { r = 2 })
	-- The snack: picture, what it does, one dot for each task that it still lasts
	local snackChip = UIKit.panel({
		Name = "SnackChip",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 0.04,
		Size = UDim2.fromOffset(SNACK_WIDTH, SNACK_HEIGHT),
		Visible = false,
		radius = 14,
		stroke = colors.white,
		strokeAlpha = 0.88,
		shadow = 10,
		Parent = gui,
	})
	local laptopOpen = false
	local lockedRun, lockedShown = 0, false
	local place: () -> () = function() end -- puts the things under the money card in their place
	local function drawChip()
		chip.Visible = laptopOpen or lockedShown
		place()
		openIcon.Visible = laptopOpen
		lockedIcon.Visible = not laptopOpen
		chipText.Text = if laptopOpen then STRINGS.laptopOpen else STRINGS.laptopLocked
	end
	local function drawBoost()
		local state = Store.get()
		local left = if state then state.boostUntil - workspace:GetServerTimeNow() else 0
		if boost.Visible ~= (left > 0) then
			boost.Visible = left > 0
			place()
		end
		if state and left > 0 then
			local share = Company.BOOST + Company.perk(state.sites, "Boost")
			boostText.Text = string.format(STRINGS.boost, math.floor(share * 100 + 0.5))
			boostClock.Text = string.format("%d:%02d", left // 60, left % 60)
			boostFill.Size = UDim2.fromScale(math.clamp(left / Company.BOOST_SECONDS, 0, 1), 1)
			boostClock.TextColor3 = if left < 30 then colors.white else colors.yellow
		end
	end
	local shownSnack = ""
	local function drawSnack(state: Types.State)
		local snack, eaten = Snacks.current(state), state.snack
		local key = if snack and eaten then `{snack.id} {eaten.left}` else ""
		if key == shownSnack then
			return
		end
		shownSnack = key
		snackChip.Visible = snack ~= nil
		place()
		for _, name in { "Snack", "What", "Left" } do
			local old = snackChip:FindFirstChild(name)
			if old then
				old:Destroy()
			end
		end
		if snack == nil or eaten == nil then
			return
		end
		SnackArt.draw(snackChip, snack.id, 30, SNACK_HEIGHT / 2, 42)
		UIKit.label({
			Name = "What",
			Position = UDim2.fromOffset(60, 4),
			Size = UDim2.fromOffset(SNACK_WIDTH - 66, 26),
			Text = `{snack.short} {snack.tag}`,
			TextSize = 18,
			TextWrapped = false,
			bold = true,
			Parent = snackChip,
		})
		local dots = UIKit.box(snackChip, 62, 34, 100, 9, colors.white, { t = 1, name = "Left" })
		for i = 1, snack.tasks do
			local paint = if i <= eaten.left then colors.yellow else colors.line
			UIKit.box(dots, (i - 1) * 15, 0, 9, 9, paint, { rr = 0.5 })
		end
	end
	local function showLocked()
		lockedRun += 1
		local run = lockedRun
		lockedShown = true
		Bus.fire("Sound", "correct")
		task.delay(LOCKED_SECONDS, function()
			if lockedRun == run then
				lockedShown = false
				drawChip()
			end
		end)
	end

	-- Task
	local task_ = side("Task", 480)
	task_.AnchorPoint = Vector2.new(0.5, 0)
	local title = UIKit.label({
		Position = UDim2.fromOffset(24, 10),
		Size = UDim2.new(1, -48, 0, 30),
		TextSize = 28,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
		bold = true,
		Parent = task_,
	})
	local hint = UIKit.label({
		Position = UDim2.fromOffset(24, 40),
		Size = UDim2.new(1, -48, 0, 80),
		TextColor3 = colors.muted,
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = task_,
	})
	-- red like the marker in the world
	local distance = UIKit.label({
		Name = "Distance",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = colors.red,
		BackgroundTransparency = 0,
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(72, 28),
		TextSize = 20,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		bold = true,
		radius = 14,
		Parent = task_,
	})
	-- Card height follows the hint: 1 to 3 lines. Measured in design pixels, so UIScale does not matter.
	local function fitTask()
		local cardWidth = math.min(480, width - 2 * (SIDE_WIDTH + 2 * margin))
		task_.Size = UDim2.fromOffset(cardWidth, SIDE_HEIGHT)
		local words = hint.Text
		task.spawn(function()
			local params = Instance.new("GetTextBoundsParams")
			params.Text = words
			params.Font = UIKit.font
			params.Size = 20
			params.Width = cardWidth - 48
			local ok, bounds = pcall(function()
				return TextService:GetTextBoundsAsync(params)
			end)
			if ok and hint.Text == words and task_.Size.X.Offset == cardWidth then
				task_.Size = UDim2.fromOffset(cardWidth, math.max(SIDE_HEIGHT, 52 + math.ceil(bounds.Y)))
			end
		end)
	end

	-- Phone button
	local phone = UIKit.button({
		Name = "PhoneButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -24),
		Size = UDim2.fromOffset(PHONE_SIZE, PHONE_SIZE),
		kind = "ghost",
		radius = 20,
		shade = 0.7,
		shadow = 14,
		Parent = gui,
	}, function()
		Bus.fire("OpenPhone")
	end)
	local handset = UIKit.box(phone, 36, 36, 28, 48, colors.black, {
		c = true,
		r = 7,
		stroke = Color3.fromHex("#C5CCD4"),
		sw = 2,
	})
	UIKit.box(handset, 2, 2, 24, 44, Color3.fromHex("#5C7FA8"), { r = 5, to = Color3.fromHex("#1E2A3C") })
	for i, paint in { colors.red, colors.yellow, colors.green, colors.white } do
		UIKit.box(handset, 6 + (i - 1) % 2 * 9, 24 + (i - 1) // 2 * 9, 7, 7, paint, { r = 2, z = 2 })
	end
	UIKit.box(handset, 9, 4, 10, 3, colors.black, { r = 2, z = 2 })
	UIKit.keycap(STRINGS.phoneKey, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(2, PHONE_SIZE - 6),
		ZIndex = 3,
		Parent = phone,
	})
	-- only until the player has run once
	local runHint = UIKit.panel({
		Name = "RunHint",
		AnchorPoint = Vector2.new(1, 1),
		BackgroundColor3 = colors.ink,
		BackgroundTransparency = 0.15,
		Position = UDim2.new(1, -48 - PHONE_SIZE, 1, -24),
		Size = UDim2.fromOffset(116, 44),
		radius = 14,
		Parent = gui,
	})
	UIKit.keycap(
		STRINGS.runKey,
		{ Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(52, 28), Parent = runHint }
	)
	UIKit.label({
		Position = UDim2.fromOffset(72, 0),
		Size = UDim2.new(1, -76, 1, 0),
		Text = STRINGS.run,
		TextSize = 20,
		TextWrapped = false,
		bold = true,
		Parent = runHint,
	})
	Bus.on("Ran", function()
		runHint.Visible = false
	end)
	local badge = UIKit.panel({
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = colors.red,
		Position = UDim2.new(1, -5, 0, 5),
		Size = UDim2.fromOffset(24, 24),
		Visible = false,
		radius = 12,
		stroke = colors.white,
		ZIndex = 3,
		Parent = phone,
	})
	local badgeText = UIKit.label({
		Size = UDim2.fromScale(1, 1),
		TextSize = 18,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		Parent = badge,
	})

	-- Banner: one at a time, below the task card, waits while another screen is open.
	local banner = UIKit.panel({
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Visible = false,
		radius = 24,
		stroke = colors.white,
		strokeAlpha = 0.85,
		shadow = 14,
		Parent = gui,
	})
	local bannerText = UIKit.label({
		Position = UDim2.fromOffset(56, 0),
		Size = UDim2.new(1, -72, 1, 0),
		TextSize = 22,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
		bold = true,
		Parent = banner,
	})
	-- The same queue also shows this bigger card, when a round of Leberkäse has to be paid.
	local jause = UIKit.panel({
		Name = "Jause",
		AnchorPoint = Vector2.new(0.5, 0),
		Visible = false,
		radius = 20,
		shade = 0.85,
		stroke = colors.yellow,
		strokeAlpha = 0.3,
		shadow = 18,
		Parent = gui,
	})
	drawSemmel(jause)
	UIKit.label({
		Position = UDim2.fromOffset(144, 16),
		Size = UDim2.new(1, -290, 0, 32),
		Text = STRINGS.jause,
		TextSize = 28,
		TextWrapped = false,
		bold = true,
		Parent = jause,
	})
	local jauseCost = UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 18),
		Size = UDim2.fromOffset(140, 28),
		TextColor3 = colors.yellow,
		TextSize = 22,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = jause,
	})
	local jauseText = UIKit.label({
		Position = UDim2.fromOffset(144, 52),
		Size = UDim2.new(1, -168, 0, 72),
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = jause,
	})
	type Notice = {
		text: string,
		icon: string,
		color: Color3,
		sound: string?,
		jauseCost: number?,
		wide: number?,
	}
	local notices: { Notice } = {}
	local showing = false
	local function showNotices()
		if showing then
			return
		end
		showing = true
		task.spawn(function()
			while true do
				task.wait(0.15) -- lets a result screen from the same message open first
				if busy or #notices == 0 then
					break
				end
				local notice = table.remove(notices, 1) :: Notice
				local cost = notice.jauseCost
				local card = if cost then jause else banner
				if cost then
					jauseText.Text = notice.text
					jauseCost.Text = string.format(STRINGS.jausePay, UIKit.money(cost))
				else
					local old = banner:FindFirstChild("Mark")
					if old then
						old:Destroy()
					end
					UIKit.icon(notice.icon, {
						Name = "Mark",
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, 20, 0.5, 0),
						Size = UDim2.fromOffset(24, 24),
						color = notice.color,
						Parent = banner,
					})
					bannerText.Text = notice.text
				end
				local y = margin + task_.Size.Y.Offset + 16
				card.Size = UDim2.fromOffset(
					math.min(if cost then JAUSE_WIDTH else notice.wide or 400, width - 2 * margin),
					if cost then JAUSE_HEIGHT else BANNER_HEIGHT
				)
				card.Position = UDim2.new(0.5, 0, 0, y - 24)
				card.Visible = true
				if notice.sound then
					Bus.fire("Sound", notice.sound)
				end
				UIKit.tween(card, 0.3, { Position = UDim2.new(0.5, 0, 0, y) }, Enum.EasingStyle.Back)
				local left = if cost then 5 elseif notice.wide then 3.5 else 2
				while left > 0 do
					local passed = task.wait()
					if not busy then -- time behind another screen does not count
						left -= passed
					end
				end
				card.Visible = false
			end
			showing = false
		end)
	end
	local function notify(notice: Notice)
		table.insert(notices, notice)
		showNotices()
	end

	-- Money and coins. Rewards that arrive behind another screen are played when it closes.
	local shownMoney: number? = nil
	local gotMoney, gotXp = 0, 0
	local landing = 0 -- coins are in the air until this moment
	local function flyCoins()
		local from = Vector2.new(width / 2, height * 0.6)
		local to = Vector2.new(width - margin - SIDE_WIDTH + 30, margin + 26)
		for index = 1, COINS do
			local coin = UIKit.icon("coin", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(from.X, from.Y),
				Size = UDim2.fromOffset(32, 32),
				ZIndex = 5,
				Parent = gui,
			})
			local angle = index / COINS * math.pi * 2
			UIKit.tween(coin, 0.25, {
				Position = UDim2.fromOffset(from.X + math.cos(angle) * 84, from.Y + math.sin(angle) * 60),
			})
			task.delay(0.25 + index * 0.05, function()
				UIKit.tween(
					coin,
					0.45,
					{ Position = UDim2.fromOffset(to.X, to.Y) },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				task.wait(0.45)
				coin:Destroy()
			end)
		end
	end
	local gainRun = 0
	local function playMoney()
		local state = Store.get()
		if not state or busy then
			return
		end
		local from = shownMoney or state.money
		shownMoney = state.money
		local earned, xp = gotMoney, gotXp
		gotMoney, gotXp = 0, 0
		if earned > 0 or xp > 0 then
			gainRun += 1
			local run = gainRun
			gain.Text = if earned > 0 and xp == 0
				then string.format(STRINGS.money, UIKit.money(earned))
				elseif earned > 0 then string.format(STRINGS.reward, UIKit.money(earned), xp)
				else string.format(STRINGS.rewardXp, xp)
			gain.TextTransparency = 0
			gain.TextStrokeTransparency = 0.4
			gain.Visible = true
			task.delay(1.8, function()
				if gainRun == run then
					UIKit.tween(gain, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
				end
			end)
		end
		if earned > 0 then
			local moving = not UIKit.reducedMotion()
			landing = os.clock() + (if moving then 1.35 else 0)
			if moving then
				flyCoins()
			end
			task.delay(if moving then 0.75 else 0, function()
				Bus.fire("Sound", "coin")
				if moving then
					coinIcon.Size = UDim2.fromOffset(34, 34)
					UIKit.tween(coinIcon, 0.3, { Size = UDim2.fromOffset(28, 28) })
				end
				UIKit.count(moneyText, from, shownMoney or from, 0.6, UIKit.moneyShort)
			end)
		elseif moneyText.Text == "" then
			moneyText.Text = UIKit.moneyShort(state.money)
		elseif from ~= state.money and os.clock() >= landing then
			-- income runs through the whole second, so it never looks like steps
			local calm = state.money > from and Game.income(state, workspace:GetServerTimeNow()) > 0
			UIKit.count(moneyText, from, state.money, if calm then 0.9 else 0.4, UIKit.moneyShort)
		end
	end

	-- The clock only moves through finished work, so the minutes run quickly to the new time.
	local shownMinutes: number? = nil
	local shownClock = ""
	local clockRun = 0
	local function drawClock(state: Types.State)
		local data = state :: any -- older saves know nothing about the chip
		local minutes = math.floor(tonumber(data.minutes) or 480)
		local chipped, working = data.chip == true, data.clockedIn == true
		local key = `{minutes} {chipped} {working} {data.day}`
		if key == shownClock then
			return
		end
		shownClock = key
		dayText.Text = string.format(STRINGS.day, tonumber(data.day) or 1)
		chipState.Text = if not chipped
			then STRINGS.noChip
			elseif working then STRINGS.clockedIn
			else STRINGS.clockedOut
		light.BackgroundColor3 = if working then colors.green elseif chipped then colors.red else colors.grey
		for _, part in fob:GetDescendants() do
			if part:IsA("Frame") and part.BackgroundTransparency < 1 then
				part.BackgroundTransparency = if chipped then 0 else 0.65
			end
		end
		timeText.TextColor3 = if minutes >= EVENING then colors.yellow else colors.white
		local from = shownMinutes or minutes
		shownMinutes = minutes
		clockRun += 1
		local run = clockRun
		local function show(now: number)
			timeText.Text = string.format("%02d:%02d", now // 60 % 24, now % 60)
		end
		if from >= minutes or UIKit.reducedMotion() then
			show(minutes)
			return
		end
		task.spawn(function()
			for i = 1, 24 do
				if clockRun ~= run then
					return
				end
				show(math.floor(from + (minutes - from) * i / 24))
				task.wait(0.03)
			end
		end)
	end

	-- State
	local shown: string? = nil
	local shownTitle = ""
	local shownLevel: number? = nil
	local shownXp: number? = nil
	local shownExtra, shownStreak = "", 0
	local function drawExtra(state: Types.State)
		local perSecond, streak = Game.income(state, workspace:GetServerTimeNow()), state.streak
		local hot = streak >= 2
		local key = `{perSecond} {if hot then streak else 0}`
		if key ~= shownExtra then
			shownExtra = key
			extra.Visible = perSecond > 0 or hot
			money.Size =
				UDim2.fromOffset(SIDE_WIDTH, SIDE_HEIGHT + (if extra.Visible then EXTRA_HEIGHT else 0))
			incomeText.Visible = perSecond > 0
			incomeText.Text = string.format(STRINGS.perSecond, UIKit.moneyShort(perSecond))
			flame.Visible, streakText.Visible = hot, hot
			if hot then
				local factor = 1 + Economy.STREAK_STEP * math.min(streak, Economy.STREAK_MAX)
				streakText.Text = string.format(STRINGS.streak, streak, Shop.times(factor))
				-- stands at the right edge, or at the left when there is no income
				local x = if perSecond > 0 then SIDE_WIDTH - 140 else 16
				flame.Position = UDim2.fromOffset(x, 9)
				streakText.Position = UDim2.fromOffset(x + 148, 4)
				if streak > shownStreak and not UIKit.reducedMotion() then
					flameScale.Scale = 1.8
					UIKit.tween(flameScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
				end
			end
		end
		shownStreak = streak
	end
	local function render(state: Types.State)
		local goal = Goals.current(state)
		local step = goal.id
		if step == shown and hint.Text ~= goal.hint then
			hint.Text = goal.hint -- the lift moved the player
			fitTask()
		end
		if step ~= shown then
			title.Text = goal.title
			hint.Text = goal.hint
			fitTask()
			if shown and shown ~= "Done" and shown ~= "NewDay" and Steps.index(shown) then
				-- only the newest finished task matters
				for index = #notices, 1, -1 do
					if notices[index].icon == "check" then
						table.remove(notices, index)
					end
				end
				notify({
					text = string.format(STRINGS.done, shownTitle),
					icon = "check",
					color = colors.green,
					sound = "done",
				})
				task_.BackgroundColor3 = colors.red
				UIKit.tween(task_, 0.8, { BackgroundColor3 = colors.card })
			end
			shown, shownTitle = step, goal.title
		end
		local now, into = Hud.level(state.xp)
		if shownXp ~= state.xp then
			shownXp = state.xp
			levelText.Text = string.format(STRINGS.level, now)
			setXp(into / XP_PER_LEVEL)
		end
		drawRank(state)
		xpText.Text = if shownRank ~= "" then shownRank else string.format("%d/%d", into, XP_PER_LEVEL)
		if shownLevel and now > shownLevel then
			notify({
				text = string.format(STRINGS.levelUp, now),
				icon = "star",
				color = colors.yellow,
				sound = "promotion",
			})
		end
		shownLevel = now
		drawClock(state)
		drawExtra(state)
		drawSnack(state)
		laptopOpen = state.laptopOpen == true
		drawChip()
		local buys = Shop.affordable(state)
		badge.Visible = step == "BuyLaptop" or buys > 0
		badgeText.Text = if buys > 0 then tostring(buys) else ""
	end

	Store.subscribe(function(state, effects)
		for _, effect in effects do
			if effect.type == "Reward" then
				gotMoney += effect.money
				gotXp += effect.xp
			elseif effect.type == "ChipReceived" then
				notify({ text = STRINGS.chipNew, icon = "chip", color = colors.white, sound = "correct" })
			elseif effect.type == "DepartmentMet" then
				local dept = Departments.get(effect.dept)
				if dept then
					notify({
						text = string.format(STRINGS.met, dept.name),
						icon = "chip",
						color = colors.white,
						sound = "done",
						wide = 440,
					})
				end
			elseif effect.type == "DepartmentPassed" then
				local dept = Departments.get(effect.dept)
				if dept then
					notify({
						text = string.format(STRINGS.passed, dept.name, dept.tool.name),
						icon = "tool",
						color = colors.green,
						wide = 600,
					})
				end
			elseif effect.type == "DayDone" then
				gotMoney += effect.money
				notify({
					text = string.format(STRINGS.dayDone, effect.day, UIKit.money(effect.money)),
					icon = "calendar",
					color = colors.yellow,
					wide = 440,
				})
			elseif effect.type == "SiteOpened" and not UIKit.isBusy() then
				-- the globe screen has its own moment
				local site = Company.site(effect.id)
				if site then
					notify({
						text = string.format(STRINGS.siteOpened, site.name, effect.count, #Company.sites),
						icon = "globe",
						color = colors.yellow,
						sound = "done",
						wide = 480,
					})
				end
			elseif effect.type == "LaptopLocked" then
				showLocked()
			elseif effect.type == "Jause" then
				local lines = (Text :: any).jause
				local count = if type(lines) == "table" then #lines else 0
				notify({
					text = if count > 0 then lines[(math.max(state.jausen or 1, 1) - 1) % count + 1] else "",
					icon = "coin",
					color = colors.yellow,
					sound = "cheer",
					jauseCost = tonumber(effect.cost) or 0,
				})
			elseif effect.type == "NotEnough" and not busy then
				UIKit.shake(money)
				Bus.fire("Sound", "wrong")
				notify({
					text = string.format(
						STRINGS.needMore,
						UIKit.money(math.max(effect.need - state.money, 0))
					),
					icon = "coin",
					color = colors.yellow,
				})
			end
		end
		render(state)
		task.defer(playMoney) -- after a result screen had the chance to open
	end)

	function place()
		local y = margin + money.Size.Y.Offset + 8
		boost.Position = UDim2.new(1, -margin, 0, y)
		y += if boost.Visible then BOOST_HEIGHT + 8 else 0
		snackChip.Position = UDim2.new(1, -margin, 0, y)
		y += if snackChip.Visible then SNACK_HEIGHT + 8 else 0
		chip.Position = UDim2.new(1, -margin, 0, y)
		gain.Position = UDim2.new(1, -margin - 8, 0, if chip.Visible then y + LAPTOP_HEIGHT + 4 else y)
	end

	Bus.on("UiBusy", function(on)
		busy = on == true
		gui.Enabled = not busy
		if not busy then
			task.defer(playMoney)
			showNotices()
		end
	end)

	UIKit.onLayout(gui, function(w, h)
		width, height = w, h
		margin = 24
		badgeCard.Position = UDim2.fromOffset(margin, margin)
		money.Position = UDim2.new(1, -margin, 0, margin)
		task_.Position = UDim2.new(0.5, 0, 0, margin)
		place()
		fitTask()
	end)

	task.spawn(function()
		while true do
			drawBoost()
			local state = Store.get()
			local character = Players.LocalPlayer.Character
			local id = if state then Goals.current(state).waypoint else nil
			local target = if id and character
				then waypointPosition(id, character:GetPivot().Position)
				else nil
			local visible = false
			if target and character then
				local studs = (character:GetPivot().Position - target).Magnitude
				distance.Text = string.format(STRINGS.metres, math.round(studs / STUDS_PER_METRE))
				visible = true
			end
			distance.Visible = visible
			title.Size = UDim2.new(1, if visible then -120 else -48, 0, 30)
			-- a calm pulse while the phone is the next thing to use
			if shown == "BuyLaptop" and gui.Enabled and not UIKit.reducedMotion() then
				badge.Size = UDim2.fromOffset(30, 30)
				UIKit.tween(badge, 0.24, { Size = UDim2.fromOffset(24, 24) })
			end
			task.wait(0.25)
		end
	end)
end

return Hud
