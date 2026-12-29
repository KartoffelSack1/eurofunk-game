--!strict
-- Always-visible game info: money, current task, level, phone button, short banners.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Bus = require(script.Parent.Bus)
local Store = require(script.Parent.Store)
local UIKit = require(script.Parent.UIKit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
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
	laptopOpen = "Laptop open",
	laptopLocked = "Locked",
	jause = "Leberkäsjause!",
	jausePay = "You pay %s",
}
local STUDS_PER_METRE = 3.571
local XP_PER_LEVEL = 100
local SIDE_WIDTH = 136
local SIDE_HEIGHT = 48
local PHONE_SIZE = 64
local JUMP_GAP = 12
local COINS = 7
local CHIP_HEIGHT = 32
local LOCKED_SECONDS = 1.5
local JAUSE_WIDTH, JAUSE_HEIGHT = 400, 116

local colors = UIKit.colors

local Hud = {}

function Hud.level(xp: number): (number, number)
	return math.floor(xp / XP_PER_LEVEL) + 1, xp % XP_PER_LEVEL
end

-- On a repeat trip the story step stays "Done", so show what the trip needs instead.
local function shownStep(state: Types.State): Types.StepId
	local trip = state.trip
	return if state.step == "Done" and trip then Steps.ofTrip(trip) else state.step
end

local function waypointPosition(id: string): Vector3?
	for _, anchor in CollectionService:GetTagged("Waypoint") do
		if anchor:IsA("BasePart") and anchor:GetAttribute("Id") == id then
			return anchor.Position
		end
	end
	return nil
end

local function stepText(step: string): { title: string, hint: string }
	return (Text.steps :: { [string]: any })[step] or { title = step, hint = "" }
end

-- A Leberkässemmel, 72 x 56, drawn from frames.
local function drawSemmel(parent: Instance)
	local box = UIKit.panel({
		Name = "Semmel",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(72, 56),
		Parent = parent,
	})
	local function bit(
		x: number,
		y: number,
		w: number,
		h: number,
		color: string,
		radius: number,
		order: number
	)
		UIKit.panel({
			BackgroundColor3 = Color3.fromHex(color),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			ZIndex = order,
			radius = radius,
			Parent = box,
		})
	end
	bit(6, 38, 60, 16, "#C98A45", 8, 1) -- lower half of the Semmel
	bit(6, 2, 60, 30, "#DDA35A", 14, 1) -- upper half
	bit(14, 6, 26, 5, "#EDC184", 2, 2) -- light on the crust
	bit(28, 14, 3, 12, "#B87A38", 1, 2) -- cuts in the crust
	bit(41, 14, 3, 12, "#B87A38", 1, 2)
	bit(1, 28, 70, 13, "#D98877", 4, 3) -- thick slice of Leberkäse
	bit(1, 28, 70, 4, "#9C5638", 2, 4) -- its brown crust
	bit(10, 38, 48, 5, "#F2C230", 2, 5) -- mustard
	bit(46, 40, 6, 9, "#F2C230", 3, 5)
end

function Hud.start()
	local gui = UIKit.screen("Hud", 10)
	local busy = UIKit.isBusy()
	gui.Enabled = not busy
	local margin, width, height = 8, 640, 302

	-- Money
	local money =
		UIKit.panel({ Name = "Money", Size = UDim2.fromOffset(SIDE_WIDTH, SIDE_HEIGHT), Parent = gui })
	UIKit.icon("coin", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(26, 26),
		Parent = money,
	})
	local moneyText = UIKit.label({
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -50, 1, 0),
		TextSize = 20,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		bold = true,
		Parent = money,
	})
	local gain = UIKit.label({
		Name = "Gain",
		Size = UDim2.fromOffset(SIDE_WIDTH, 28),
		TextSize = 16,
		TextColor3 = colors.yellow,
		TextStrokeColor3 = colors.black,
		TextStrokeTransparency = 0.4,
		TextTransparency = 1,
		TextWrapped = false,
		Visible = false,
		bold = true,
		Parent = gui,
	})

	-- Level
	local level = UIKit.panel({
		Name = "Level",
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(SIDE_WIDTH, SIDE_HEIGHT),
		Parent = gui,
	})
	local levelText = UIKit.label({
		Position = UDim2.fromOffset(10, 5),
		Size = UDim2.new(1, -20, 0, 26),
		TextWrapped = false,
		bold = true,
		Parent = level,
	})
	local xpText = UIKit.label({
		Position = UDim2.fromOffset(10, 5),
		Size = UDim2.new(1, -20, 0, 26),
		TextColor3 = colors.muted,
		TextSize = 16,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = level,
	})
	local _, setXp =
		UIKit.bar({ Position = UDim2.fromOffset(10, 35), Size = UDim2.new(1, -20, 0, 6), Parent = level }, 0)

	-- Laptop left unlocked: a chip below the level card. A short green tick when it gets locked.
	local chip = UIKit.panel({
		Name = "LaptopChip",
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(SIDE_WIDTH, CHIP_HEIGHT),
		Visible = false,
		radius = 10,
		Parent = gui,
	})
	local function chipIcon(name: string, color: Color3): Frame
		return UIKit.icon(name, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
			color = color,
			Parent = chip,
		})
	end
	local openIcon = chipIcon("laptop", colors.yellow)
	local lockedIcon = chipIcon("check", colors.green)
	local chipText = UIKit.label({
		Position = UDim2.fromOffset(38, 0),
		Size = UDim2.new(1, -42, 1, 0),
		TextSize = 16,
		TextWrapped = false,
		bold = true,
		Parent = chip,
	})
	local laptopOpen = false
	local lockedRun, lockedShown = 0, false
	local function drawChip()
		chip.Visible = laptopOpen or lockedShown
		openIcon.Visible = laptopOpen
		lockedIcon.Visible = not laptopOpen
		chipText.Text = if laptopOpen then STRINGS.laptopOpen else STRINGS.laptopLocked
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
	local task_ = UIKit.panel({ Name = "Task", AnchorPoint = Vector2.new(0.5, 0), Parent = gui })
	local title = UIKit.label({
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.new(1, -28, 0, 28),
		TextSize = 20,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
		bold = true,
		Parent = task_,
	})
	local hint = UIKit.label({
		Position = UDim2.fromOffset(14, 34),
		Size = UDim2.new(1, -28, 0, 80),
		LineHeight = 0.9,
		TextColor3 = colors.muted,
		TextSize = 16,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = task_,
	})
	local distance = UIKit.label({
		Name = "Distance",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = colors.red,
		BackgroundTransparency = 0,
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(62, 24),
		TextSize = 16,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		bold = true,
		radius = 12,
		Parent = task_,
	})
	-- Card height follows the hint: 1 to 3 lines. Measured in design pixels, so UIScale does not matter.
	local function fitTask()
		local cardWidth = math.min(440, width - 2 * (SIDE_WIDTH + 2 * margin))
		task_.Size = UDim2.fromOffset(cardWidth, 90)
		local words = hint.Text
		task.spawn(function()
			local params = Instance.new("GetTextBoundsParams")
			params.Text = words
			params.Font = UIKit.font
			params.Size = 16
			params.Width = cardWidth - 28
			local ok, bounds = pcall(function()
				return TextService:GetTextBoundsAsync(params)
			end)
			if ok and hint.Text == words and task_.Size.X.Offset == cardWidth then
				task_.Size = UDim2.fromOffset(cardWidth, 40 + math.ceil(bounds.Y))
			end
		end)
	end

	-- Phone button
	local phone = UIKit.button({
		Name = "PhoneButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(PHONE_SIZE, PHONE_SIZE),
		radius = 18,
		Parent = gui,
	}, function()
		Bus.fire("OpenPhone")
	end)
	local touch = UIKit.isTouch()
	UIKit.icon("phone", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, if touch then 0 else -9),
		Size = UDim2.fromOffset(32, 32),
		Parent = phone,
	})
	if not touch then
		UIKit.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -1),
			Size = UDim2.fromOffset(40, 20),
			Text = STRINGS.phoneKey,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = phone,
		})
	end
	local badge = UIKit.panel({
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = colors.yellow,
		Position = UDim2.new(1, -5, 0, 5),
		Size = UDim2.fromOffset(18, 18),
		Visible = false,
		radius = 9,
		stroke = colors.black,
		Parent = phone,
	})

	-- Sits above the real jump button. Until that exists: its default place, or the corner on PC.
	local function placePhone()
		local scale = UIKit.scaleOf(gui)
		local touchGui = Players.LocalPlayer.PlayerGui:FindFirstChild("TouchGui")
		local jump = touchGui and touchGui:FindFirstChild("JumpButton", true)
		local x, bottom = width - margin - PHONE_SIZE / 2, height - 24
		if jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X > 0 then
			local topLeft = (jump.AbsolutePosition - gui.AbsolutePosition) / scale
			x = topLeft.X + jump.AbsoluteSize.X / scale / 2
			bottom = topLeft.Y - JUMP_GAP
		elseif UIKit.isTouch() then
			local small = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= 500
			x = width - (if small then 60 else 110) / scale
			bottom = height - (if small then 90 else 210) / scale - JUMP_GAP
		end
		local half = PHONE_SIZE / 2
		x = math.clamp(x, half + margin, math.max(width - half - margin, half + margin))
		-- never up into the level card and the laptop chip
		bottom = math.max(bottom, margin + SIDE_HEIGHT + CHIP_HEIGHT + 16 + PHONE_SIZE)
		phone.Position = UDim2.fromOffset(math.round(x), math.round(bottom))
	end

	-- Banner: one at a time, below the task card, waits while another screen is open.
	local banner = UIKit.panel({
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Visible = false,
		stroke = colors.line,
		Parent = gui,
	})
	local bannerText = UIKit.label({
		Position = UDim2.fromOffset(46, 0),
		Size = UDim2.new(1, -58, 1, 0),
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
		stroke = colors.yellow,
		Parent = gui,
	})
	drawSemmel(jause)
	UIKit.label({
		Position = UDim2.fromOffset(98, 8),
		Size = UDim2.new(1, -226, 0, 26),
		Text = STRINGS.jause,
		TextWrapped = false,
		bold = true,
		Parent = jause,
	})
	local jauseCost = UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		Size = UDim2.fromOffset(112, 26),
		TextColor3 = colors.yellow,
		TextSize = 16,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = jause,
	})
	local jauseText = UIKit.label({
		Position = UDim2.fromOffset(98, 36),
		Size = UDim2.new(1, -110, 0, 74),
		LineHeight = 0.9,
		TextSize = 16,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = jause,
	})
	type Notice = { text: string, icon: string, color: Color3, sound: string?, jauseCost: number? }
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
						Position = UDim2.new(0, 14, 0.5, 0),
						Size = UDim2.fromOffset(22, 22),
						color = notice.color,
						Parent = banner,
					})
					bannerText.Text = notice.text
				end
				local y = margin + task_.Size.Y.Offset + 8
				card.Size = UDim2.fromOffset(
					math.min(if cost then JAUSE_WIDTH else 340, width - 2 * margin),
					if cost then JAUSE_HEIGHT else 44
				)
				card.Position = UDim2.new(0.5, 0, 0, y - 24)
				card.Visible = true
				if notice.sound then
					Bus.fire("Sound", notice.sound)
				end
				UIKit.tween(card, 0.3, { Position = UDim2.new(0.5, 0, 0, y) }, Enum.EasingStyle.Back)
				local left = if cost then 5 else 2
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
	local function flyCoins()
		local from = Vector2.new(width / 2, height * 0.6)
		local to = Vector2.new(margin + 23, margin + SIDE_HEIGHT / 2)
		for index = 1, COINS do
			local coin = UIKit.icon("coin", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(from.X, from.Y),
				ZIndex = 5,
				Parent = gui,
			})
			local angle = index / COINS * math.pi * 2
			UIKit.tween(coin, 0.25, {
				Position = UDim2.fromOffset(from.X + math.cos(angle) * 46, from.Y + math.sin(angle) * 34),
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
			gain.Text = if earned > 0
				then string.format(STRINGS.reward, UIKit.money(earned), xp)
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
			if moving then
				flyCoins()
			end
			task.delay(if moving then 0.75 else 0, function()
				Bus.fire("Sound", "coin")
				UIKit.count(moneyText, from, shownMoney or from, 0.6, UIKit.money)
			end)
		elseif from ~= state.money or moneyText.Text == "" then
			UIKit.count(moneyText, from, state.money, 0.4, UIKit.money)
		end
	end

	-- State
	local shown: Types.StepId? = nil
	local shownLevel: number? = nil
	local function render(state: Types.State)
		local step = shownStep(state)
		if step ~= shown then
			local text = stepText(step)
			title.Text = text.title
			hint.Text = text.hint
			fitTask()
			if shown and shown ~= "Done" then
				-- only the newest finished task matters
				for index = #notices, 1, -1 do
					if notices[index].icon == "check" then
						table.remove(notices, index)
					end
				end
				notify({
					text = string.format(STRINGS.done, stepText(shown).title),
					icon = "check",
					color = colors.green,
					sound = "done",
				})
				task_.BackgroundColor3 = colors.red
				UIKit.tween(task_, 0.8, { BackgroundColor3 = colors.card })
			end
			shown = step
		end
		local now, into = Hud.level(state.xp)
		levelText.Text = string.format(STRINGS.level, now)
		xpText.Text = string.format("%d/%d", into, XP_PER_LEVEL)
		setXp(into / XP_PER_LEVEL)
		if shownLevel and now > shownLevel then
			notify({
				text = string.format(STRINGS.levelUp, now),
				icon = "star",
				color = colors.yellow,
				sound = "promotion",
			})
		end
		shownLevel = now
		local cost = Economy.laptopCost(state.laptop)
		laptopOpen = state.laptopOpen == true
		drawChip()
		badge.Visible = step == "BuyLaptop" or (state.laptop > 0 and cost ~= nil and state.money >= cost)
	end

	Store.subscribe(function(state, effects)
		for _, effect in effects do
			if effect.type == "Reward" then
				gotMoney += effect.money
				gotXp += effect.xp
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
		margin = if w >= 900 then 16 else 8
		money.Position = UDim2.fromOffset(margin, margin)
		gain.Position = UDim2.fromOffset(margin + 6, margin + SIDE_HEIGHT + 2)
		level.Position = UDim2.new(1, -margin, 0, margin)
		chip.Position = UDim2.new(1, -margin, 0, margin + SIDE_HEIGHT + 8)
		task_.Position = UDim2.new(0.5, 0, 0, margin)
		fitTask()
		placePhone()
	end)

	task.spawn(function()
		while true do
			local state = Store.get()
			local character = Players.LocalPlayer.Character
			local id = if state then Steps.waypointFor(state) else nil
			local target = if id then waypointPosition(id) else nil
			local visible = false
			if target and character then
				local studs = (character:GetPivot().Position - target).Magnitude
				distance.Text = string.format(STRINGS.metres, math.round(studs / STUDS_PER_METRE))
				visible = true
			end
			distance.Visible = visible
			title.Size = UDim2.new(1, if visible then -94 else -28, 0, 28)
			placePhone()
			-- a calm pulse while the phone is the next thing to use
			if shown == "BuyLaptop" and gui.Enabled and not UIKit.reducedMotion() then
				badge.Size = UDim2.fromOffset(26, 26)
				UIKit.tween(badge, 0.24, { Size = UDim2.fromOffset(18, 18) })
			end
			task.wait(0.25)
		end
	end)
end

return Hud
