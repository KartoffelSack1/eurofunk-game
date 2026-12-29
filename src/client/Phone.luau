--!strict
-- The in-game smartphone: tasks, upgrades, career, benefits, settings. Upright on PC, sideways on phones.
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
	tabs = {
		Tasks = "Tasks",
		Upgrades = "Upgrades",
		Career = "Career",
		Benefits = "Benefits",
		Settings = "Settings",
	},
	benefitsHeading = "Benefits & forms",
	benefits = "Benefits",
	gym = "Free gym",
	gymMark = "Actually good",
	forms = "Forms",
	refund = "Refund form",
	status = "Status: %s",
	notSubmitted = "Not submitted yet.",
	inReview = "In review since 1969.",
	submit = "Submit",
	submitAgain = "Submit again",
	laptop = "Laptop",
	laptopLevel = "Level %d of %d",
	laptopNow = "Desk fitting pays +%d %% now.",
	laptopNext = "Next level: +%d %%.",
	laptopMax = "This is the best laptop in the building.",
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
}
local TABS = {
	{ id = "Tasks", icon = "list" },
	{ id = "Upgrades", icon = "laptop" },
	{ id = "Career", icon = "career" },
	{ id = "Benefits", icon = "star" },
	{ id = "Settings", icon = "sliders" },
}
-- In the order of the apprenticeship. Only HERE can be played in this version.
local DEPARTMENTS = { "First Level Support", "IT Core", "Production", "Com-Sol", "M-Sol", "IT-Sol" }
local HERE = "Com-Sol"
local CAREER = { "Final exam", "Technician", "Project lead", "Department head", "CEO" }

local LAPTOP_PERCENT = 25 -- per level, same as Economy.deskFitPay
local BEZEL = 10
local HEADER = 56
local ROW = 48
local SEND_EVERY = 0.2 -- seconds between setting messages while a slider moves

local colors = UIKit.colors

local Phone = {}

type Page = { scroll: ScrollingFrame, list: UIListLayout, refresh: () -> () }

local function newPage(parent: Instance): Page
	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.CanvasSize = UDim2.new()
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = colors.grey
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	scroll.Visible = false
	scroll.Parent = parent
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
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
		scroll.CanvasSize = UDim2.fromOffset(0, total + math.max(count - 1, 0) * 6)
	end
	return { scroll = scroll, list = list, refresh = refresh }
end

function Phone.start()
	local gui = UIKit.screen("Phone", 30)
	gui.Enabled = false
	local isOpen = false
	local close: () -> ()
	UIKit.dim(gui).Activated:Connect(function()
		close()
	end)

	local body = UIKit.panel({
		Name = "Body",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Active = true,
		BackgroundColor3 = colors.black,
		ClipsDescendants = true,
		Position = UDim2.fromScale(0.5, 0.5),
		radius = 28,
		stroke = colors.grey,
		Parent = gui,
	})
	local glass = UIKit.panel({
		Name = "Glass",
		Position = UDim2.fromOffset(BEZEL, BEZEL),
		Size = UDim2.new(1, -2 * BEZEL, 1, -2 * BEZEL),
		radius = 20,
		Parent = body,
	})
	local header = UIKit.panel({ Name = "Header", BackgroundTransparency = 1, Parent = glass })
	local heading = UIKit.label({
		Position = UDim2.fromOffset(4, 0),
		Size = UDim2.new(1, -190, 1, 0),
		TextSize = 24,
		TextWrapped = false,
		bold = true,
		Parent = header,
	})
	local wallet = UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -64, 0, 0),
		Size = UDim2.new(0, 120, 1, 0),
		TextColor3 = colors.yellow,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = header,
	})
	local closeButton = UIKit.button({
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(HEADER, HEADER),
		kind = "ghost",
		Parent = header,
	}, function()
		close()
	end)
	UIKit.icon("close", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(20, 20),
		Parent = closeButton,
	})
	local content = UIKit.panel({ Name = "Content", BackgroundTransparency = 1, Parent = glass })
	local rail = UIKit.panel({ Name = "Tabs", BackgroundTransparency = 1, Parent = glass })

	local pages: { [string]: Page } = {}
	for _, tab in TABS do
		pages[tab.id] = newPage(content)
	end

	-- Tasks ----------------------------------------------------------------------------------
	type TaskRow = { frame: Frame, mark: Frame, title: TextLabel, hint: TextLabel }
	local taskRows: { TaskRow } = {}
	for index, step in Steps.list do
		local frame = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			LayoutOrder = index,
			Size = UDim2.new(1, -4, 0, ROW),
			Parent = pages.Tasks.scroll,
		})
		local text = (Text.steps :: { [string]: any })[step.id] or { title = step.id, hint = "" }
		taskRows[index] = {
			frame = frame,
			mark = UIKit.icon("check", {
				Position = UDim2.fromOffset(14, 14),
				Size = UDim2.fromOffset(20, 20),
				color = colors.green,
				Parent = frame,
			}),
			title = UIKit.label({
				Position = UDim2.fromOffset(46, 10),
				Size = UDim2.new(1, -58, 0, 28),
				Text = text.title,
				TextWrapped = false,
				TextTruncate = Enum.TextTruncate.AtEnd,
				bold = true,
				Parent = frame,
			}),
			hint = UIKit.label({
				Position = UDim2.fromOffset(46, 38),
				Size = UDim2.new(1, -58, 0, 66),
				LineHeight = 0.9,
				Text = text.hint,
				TextSize = 16,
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
			local active = index == current
			row.mark.Visible = index < current
			row.hint.Visible = active
			row.title.TextColor3 = if active then colors.white else colors.muted
			row.frame.BackgroundColor3 = if active then colors.redDark else colors.cardSoft
			row.frame.BackgroundTransparency = if index > current then 0.5 else 0
			row.frame.Size = UDim2.new(1, -4, 0, if active then 108 else ROW)
		end
		pages.Tasks.refresh()
	end
	local function showCurrentTask()
		-- the finished row above stays in view, so the tick is seen
		pages.Tasks.scroll.CanvasPosition =
			Vector2.new(0, math.max(shownStep - 2, 0) * (ROW + 6) * UIKit.scaleOf(gui))
	end

	-- Upgrades -------------------------------------------------------------------------------
	local shop = UIKit.panel({
		BackgroundColor3 = colors.cardSoft,
		Size = UDim2.new(1, -4, 0, 196),
		Parent = pages.Upgrades.scroll,
	})
	UIKit.icon("laptop", {
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.fromOffset(40, 40),
		Parent = shop,
	})
	UIKit.label({
		Position = UDim2.fromOffset(68, 6),
		Size = UDim2.new(1, -80, 0, 30),
		Text = STRINGS.laptop,
		TextSize = 22,
		bold = true,
		Parent = shop,
	})
	local laptopLevel = UIKit.label({
		Position = UDim2.fromOffset(68, 34),
		Size = UDim2.new(1, -80, 0, 24),
		TextColor3 = colors.muted,
		TextSize = 16,
		Parent = shop,
	})
	local _, setLaptopBar = UIKit.bar({
		Position = UDim2.fromOffset(14, 64),
		Size = UDim2.new(1, -28, 0, 6),
		BackgroundColor3 = colors.line,
		Parent = shop,
	}, 0)
	local laptopEffect = UIKit.label({
		Position = UDim2.fromOffset(14, 76),
		Size = UDim2.new(1, -28, 0, 50),
		TextSize = 16,
		Parent = shop,
	})
	local waiting = 0 -- a buy message is on its way since this moment
	local buy = UIKit.button({
		Name = "Buy",
		Position = UDim2.fromOffset(14, 132),
		Size = UDim2.new(0.5, -14, 0, UIKit.sizes.touch),
		Parent = shop,
	}, function()
		if os.clock() - waiting > 1 then
			waiting = os.clock()
			Store.send({ type = "BuyUpgrade", id = "Laptop" })
		end
	end)
	local need = UIKit.label({
		Position = UDim2.new(0.5, 12, 0, 132),
		Size = UDim2.new(0.5, -24, 0, UIKit.sizes.touch),
		TextColor3 = colors.yellow,
		TextSize = 16,
		bold = true,
		Parent = shop,
	})
	pages.Upgrades.refresh()
	local function renderShop(state: Types.State)
		local cost = Economy.laptopCost(state.laptop)
		laptopLevel.Text = string.format(STRINGS.laptopLevel, state.laptop, Economy.MAX_LAPTOP)
		setLaptopBar(state.laptop / Economy.MAX_LAPTOP)
		laptopEffect.Text = string.format(STRINGS.laptopNow, state.laptop * LAPTOP_PERCENT)
			.. "\n"
			.. (
				if cost
					then string.format(STRINGS.laptopNext, (state.laptop + 1) * LAPTOP_PERCENT)
					else STRINGS.laptopMax
			)
		buy.Text = if cost then string.format(STRINGS.buy, UIKit.money(cost)) else STRINGS.max
		buy:SetAttribute("Kind", if cost and state.money < cost then "quiet" else "primary")
		UIKit.setEnabled(buy, cost ~= nil)
		if cost and state.money < cost then
			-- still pressable: the answer is a shake and this text
			need.Text = string.format(STRINGS.needMore, UIKit.money(cost - state.money))
		else
			need.Text = ""
		end
	end

	-- Career ---------------------------------------------------------------------------------
	local order = 0
	local function section(page: Page, text: string)
		order += 1
		UIKit.label({
			LayoutOrder = order,
			Size = UDim2.new(1, -4, 0, 28),
			Text = text,
			TextColor3 = colors.muted,
			TextSize = 16,
			bold = true,
			Parent = page.scroll,
		})
	end
	local function careerRow(name: string, open: boolean)
		order += 1
		local row = UIKit.panel({
			BackgroundColor3 = if open then colors.redDark else colors.cardSoft,
			LayoutOrder = order,
			Size = UDim2.new(1, -4, 0, ROW),
			Parent = pages.Career.scroll,
		})
		UIKit.icon(if open then "arrow" else "lock", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
			color = if open then colors.white else colors.grey,
			Parent = row,
		})
		UIKit.label({
			Position = UDim2.fromOffset(42, 0),
			Size = UDim2.new(1, -142, 1, 0),
			Text = name,
			TextSize = 17,
			TextColor3 = if open then colors.white else colors.muted,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextWrapped = false,
			bold = true,
			Parent = row,
		})
		UIKit.label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 0),
			Size = UDim2.new(0, 96, 1, 0),
			Text = if open then STRINGS.here else STRINGS.soon,
			TextColor3 = if open then colors.white else colors.muted,
			TextSize = 16,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = row,
		})
	end
	section(pages.Career, STRINGS.departments)
	for _, name in DEPARTMENTS do
		careerRow(name, name == HERE)
	end
	section(pages.Career, STRINGS.path)
	for _, name in CAREER do
		careerRow(name, false)
	end
	pages.Career.refresh()

	-- Benefits and forms ---------------------------------------------------------------------
	local benefits = (Text :: any).benefits or {}
	section(pages.Benefits, STRINGS.benefits)
	for _, praise in benefits.posters or {} do
		order += 1
		local row = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			LayoutOrder = order,
			Size = UDim2.new(1, -4, 0, 56),
			Parent = pages.Benefits.scroll,
		})
		UIKit.icon("star", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
			color = colors.grey,
			Parent = row,
		})
		UIKit.label({
			Position = UDim2.fromOffset(42, 0),
			Size = UDim2.new(1, -54, 1, 0),
			LineHeight = 0.9,
			Text = praise,
			TextColor3 = colors.muted,
			TextSize = 16,
			Parent = row,
		})
	end
	order += 1
	local gym = UIKit.panel({
		Name = "Gym",
		BackgroundColor3 = colors.cardSoft,
		LayoutOrder = order,
		Size = UDim2.new(1, -4, 0, 96),
		Parent = pages.Benefits.scroll,
	})
	-- a green edge on the inside: an outline would be cut off by the scrolling page
	UIKit.panel({
		BackgroundColor3 = colors.green,
		Position = UDim2.fromOffset(0, 12),
		Size = UDim2.new(0, 4, 1, -24),
		radius = 2,
		Parent = gym,
	})
	UIKit.label({
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -154, 0, 30),
		Text = STRINGS.gym,
		TextSize = 20,
		TextWrapped = false,
		bold = true,
		Parent = gym,
	})
	UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = colors.green,
		BackgroundTransparency = 0,
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(120, 26),
		Text = STRINGS.gymMark,
		TextColor3 = colors.black,
		TextSize = 16,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		radius = 13,
		Parent = gym,
	})
	UIKit.label({
		Position = UDim2.fromOffset(16, 40),
		Size = UDim2.new(1, -28, 0, 48),
		LineHeight = 0.9,
		Text = benefits.truth or "",
		TextSize = 16,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = gym,
	})

	section(pages.Benefits, STRINGS.forms)
	local refund = (Text :: any).refundForm or {}
	local statuses: { string } = refund.statuses or {}
	if #statuses == 0 then
		statuses = { STRINGS.inReview }
	end
	order += 1
	local form = UIKit.panel({
		Name = "RefundForm",
		BackgroundColor3 = colors.cardSoft,
		LayoutOrder = order,
		Size = UDim2.new(1, -4, 0, 196),
		Parent = pages.Benefits.scroll,
	})
	UIKit.label({
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -28, 0, 28),
		Text = refund.title or STRINGS.refund,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
		bold = true,
		Parent = form,
	})
	UIKit.label({
		Position = UDim2.fromOffset(14, 36),
		Size = UDim2.new(1, -28, 0, 24),
		Text = refund.contact or "",
		TextColor3 = colors.muted,
		TextSize = 16,
		TextWrapped = false,
		Parent = form,
	})
	local formStatus = UIKit.label({
		Position = UDim2.fromOffset(14, 64),
		Size = UDim2.new(1, -28, 0, 56),
		LineHeight = 0.9,
		Text = string.format(STRINGS.status, STRINGS.notSubmitted),
		TextColor3 = colors.yellow,
		TextSize = 16,
		Parent = form,
	})
	local submitted = 0
	local submit: TextButton
	submit = UIKit.button({
		Name = "Submit",
		Position = UDim2.fromOffset(14, 128),
		Size = UDim2.new(1, -28, 0, UIKit.sizes.touch),
		Text = STRINGS.submit,
		Parent = form,
	}, function()
		-- goes round in circles on purpose: this form is never approved
		formStatus.Text = string.format(STRINGS.status, statuses[submitted % #statuses + 1])
		submitted += 1
		submit.Text = STRINGS.submitAgain
	end)
	pages.Benefits.refresh()

	-- Settings -------------------------------------------------------------------------------
	local touchedAt: { [string]: number } = {} -- the server's echo must not undo a newer change
	local function settingRow(text: string, index: number): Frame
		local row = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			LayoutOrder = index,
			Size = UDim2.new(1, -4, 0, 60),
			Parent = pages.Settings.scroll,
		})
		UIKit.label({
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(1, -90, 1, 0),
			Text = text,
			bold = true,
			Parent = row,
		})
		return row
	end
	local function volumeRow(key: string, text: string, index: number, value: number): (number) -> ()
		local sentAt = 0
		local _, set = UIKit.slider(
			{
				Position = UDim2.fromOffset(92, 2),
				Size = UDim2.new(1, -104, 0, UIKit.sizes.touch),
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
			Position = UDim2.new(1, -10, 0, 2),
			Parent = settingRow(STRINGS.reducedMotion, 3),
		},
		false,
		function(on)
			touchedAt.reducedMotion = os.clock()
			Store.send({ type = "SetSetting", key = "reducedMotion", value = on })
		end
	)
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

	-- Tabs -----------------------------------------------------------------------------------
	type TabButton = { button: TextButton, icon: Frame, label: TextLabel }
	local tabButtons: { [string]: TabButton } = {}
	local function showTab(id: string)
		heading.Text = if id == "Benefits"
			then STRINGS.benefitsHeading
			else (STRINGS.tabs :: { [string]: string })[id]
		for name, tab in tabButtons do
			local on = name == id
			pages[name].scroll.Visible = on
			tab.label.TextColor3 = if on then colors.white else colors.muted
			UIKit.tint(tab.icon, if on then colors.red else colors.muted)
		end
		if id == "Tasks" then
			showCurrentTask()
		end
	end
	for index, tab in TABS do
		local button = UIKit.button({
			Name = tab.id,
			Position = UDim2.fromScale((index - 1) / #TABS, 0),
			Size = UDim2.fromScale(1 / #TABS, 1),
			kind = "ghost",
			Parent = rail,
		}, function()
			showTab(tab.id)
		end)
		tabButtons[tab.id] = {
			button = button,
			icon = UIKit.icon(tab.icon, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 7),
				Size = UDim2.fromOffset(22, 22),
				Parent = button,
			}),
			label = UIKit.label({
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -2),
				Size = UDim2.new(1, 0, 0, 24),
				Text = (STRINGS.tabs :: { [string]: string })[tab.id],
				TextSize = 16,
				TextWrapped = false,
				TextXAlignment = Enum.TextXAlignment.Center,
				bold = true,
				Parent = button,
			}),
		}
	end

	-- Portrait: header, page, tabs below. Landscape (little height): the tabs take the place of the heading.
	-- 640x302: glass 560x266, five tabs of 77x56, page 540x200. 1280x681: glass 400x620, tabs 77x60, page 376x476.
	UIKit.onLayout(gui, function(width, height)
		local tall = height >= 560
		local w = if tall then 420 else math.min(580, width - 16)
		local h = if tall then math.min(640, height - 32) else math.min(320, height - 16)
		body.Size = UDim2.fromOffset(w, h)
		local innerW, innerH = w - 2 * BEZEL, h - 2 * BEZEL
		heading.Visible = tall
		wallet.Size = UDim2.new(0, if tall then 120 else 92, 1, 0)
		if tall then
			local tabH = 60
			header.Position = UDim2.fromOffset(12, 8)
			header.Size = UDim2.fromOffset(innerW - 24, HEADER)
			content.Position = UDim2.fromOffset(12, HEADER + 14)
			content.Size = UDim2.fromOffset(innerW - 24, innerH - HEADER - tabH - 28)
			rail.Position = UDim2.fromOffset(8, innerH - tabH - 8)
			rail.Size = UDim2.fromOffset(innerW - 16, tabH)
		else
			header.Position = UDim2.fromOffset(8, 4)
			header.Size = UDim2.fromOffset(innerW - 16, HEADER)
			content.Position = UDim2.fromOffset(10, HEADER + 6)
			content.Size = UDim2.fromOffset(innerW - 20, innerH - HEADER - 10)
			rail.Position = UDim2.fromOffset(8, 4)
			-- 156 = wallet, close button and the gap between them
			rail.Size = UDim2.fromOffset(innerW - 16 - 156, HEADER)
		end
	end)

	-- Open and close -------------------------------------------------------------------------
	local run = 0
	function close()
		if not isOpen then
			return
		end
		isOpen = false
		run += 1
		local mine = run
		UIKit.setBusy("Phone", false)
		local tween = UIKit.tween(body, 0.2, { Position = UDim2.new(0.5, 0, 1.5, 80) })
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
		local state = Store.get()
		showTab(if state and state.step == "BuyLaptop" then "Upgrades" else "Tasks")
		body.Position = UDim2.new(0.5, 0, 1.5, 80)
		gui.Enabled = true
		UIKit.tween(body, 0.3, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quint)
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
	UserInputService.InputBegan:Connect(function(input, typed)
		if not typed and input.KeyCode == Enum.KeyCode.P then
			toggle()
		end
	end)

	local shownMoney: number? = nil
	Store.subscribe(function(state, effects)
		renderTasks(state)
		renderShop(state)
		renderSettings(state.settings)
		UIKit.count(wallet, shownMoney or state.money, state.money, 0.4, UIKit.money)
		shownMoney = state.money
		for _, effect in effects do
			if effect.type == "UpgradeBought" then
				waiting = 0
				Bus.fire("Sound", "upgrade")
				shop.BackgroundColor3 = colors.green
				UIKit.tween(shop, 0.6, { BackgroundColor3 = colors.cardSoft })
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
