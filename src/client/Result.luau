--!strict
-- The screen after a Desk-Fit round or a trip: stars one by one, then money and XP.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bus = require(script.Parent.Bus)
local Store = require(script.Parent.Store)
local UIKit = require(script.Parent.UIKit)
local Text = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Text"))

local STRINGS = {
	continue = "Continue",
	xp = "XP",
}
local WIDTH, HEIGHT = 400, 282
local STAR = 60
local MAX_WAIT = 3 -- seconds a finished minigame gets to close itself first

local colors = UIKit.colors

type Entry = { what: string, stars: number, money: number, xp: number }

local Result = {}

function Result.start()
	local gui = UIKit.screen("Result", 50)
	gui.Enabled = false
	UIKit.dim(gui)
	local card = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Active = true,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		stroke = colors.line,
		Parent = gui,
	})
	local slots: { Frame } = {}
	for index = 1, 3 do
		local x = (index - 2) * (STAR + 12)
		local place = {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, x, 0, 44),
			Size = UDim2.fromOffset(STAR, STAR),
			Parent = card,
		}
		local empty: { [string]: any } = table.clone(place) :: any
		empty.color = colors.line
		UIKit.icon("star", empty)
		slots[index] = UIKit.icon("star", place)
	end
	local center = Enum.TextXAlignment.Center
	local title = UIKit.label({
		Position = UDim2.fromOffset(16, 78),
		Size = UDim2.new(1, -32, 0, 34),
		TextSize = 24,
		TextXAlignment = center,
		bold = true,
		Parent = card,
	})
	local hint = UIKit.label({
		Position = UDim2.fromOffset(16, 112),
		Size = UDim2.new(1, -32, 0, 46),
		LineHeight = 0.9,
		TextColor3 = colors.muted,
		TextSize = 16,
		TextXAlignment = center,
		Parent = card,
	})
	-- Two equal boxes: money and XP
	local function counter(left: boolean, icon: string): TextLabel
		local box = UIKit.panel({
			BackgroundColor3 = colors.cardSoft,
			Position = UDim2.new(if left then 0 else 0.5, if left then 16 else 4, 0, 164),
			Size = UDim2.new(0.5, -20, 0, 40),
			radius = 10,
			Parent = card,
		})
		UIKit.icon(icon, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(22, 22),
			Parent = box,
		})
		return UIKit.label({
			Position = UDim2.fromOffset(42, 0),
			Size = UDim2.new(1, -48, 1, 0),
			TextSize = 20,
			bold = true,
			Parent = box,
		})
	end
	local moneyText = counter(true, "coin")
	local xpText = counter(false, "career")

	local queue: { Entry } = {}
	local running = false
	local closed = false
	UIKit.button({
		Name = "Continue",
		Position = UDim2.fromOffset(16, 214),
		Size = UDim2.new(1, -32, 0, UIKit.sizes.touch),
		Text = STRINGS.continue,
		Parent = card,
	}, function()
		closed = true
	end)

	local function plusMoney(n: number): string
		return "+" .. UIKit.money(n)
	end
	local function plusXp(n: number): string
		return string.format("+%d %s", n, STRINGS.xp)
	end
	local function pause(seconds: number)
		local limit = os.clock() + seconds
		while not closed and os.clock() < limit do
			task.wait()
		end
	end

	local function show(entry: Entry)
		closed = false
		local texts = Text.results[entry.what]
		local text = texts and texts[entry.stars]
		title.Text = if text then text.title else ""
		hint.Text = if text then text.hint else ""
		moneyText.Text = plusMoney(0)
		xpText.Text = plusXp(0)
		for _, star in slots do
			star.Visible = false
		end
		gui.Enabled = true
		card.Position = UDim2.new(0.5, 0, 0.5, 40)
		UIKit.tween(card, 0.25, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
		pause(0.35)
		for index = 1, entry.stars do
			if closed then
				break
			end
			local star = slots[index]
			star.Size = UDim2.fromOffset(STAR / 4, STAR / 4)
			star.Visible = true
			UIKit.tween(star, 0.35, { Size = UDim2.fromOffset(STAR, STAR) }, Enum.EasingStyle.Back)
			Bus.fire("Sound", "correct")
			pause(0.4)
		end
		if not closed then
			UIKit.count(moneyText, 0, entry.money, 0.7, plusMoney)
			UIKit.count(xpText, 0, entry.xp, 0.7, plusXp)
			Bus.fire("Sound", if entry.stars == 3 then "cheer" else "done")
		end
		while not closed do
			task.wait()
		end
		gui.Enabled = false
	end

	local function run()
		if running then
			return
		end
		running = true
		UIKit.setBusy("Result", true) -- at once, so the HUD keeps its coins until this screen closes
		task.spawn(function()
			local limit = os.clock() + MAX_WAIT
			task.wait(0.1)
			while UIKit.othersBusy() and os.clock() < limit do
				task.wait()
			end
			while #queue > 0 do
				show(table.remove(queue, 1) :: Entry)
			end
			running = false
			UIKit.setBusy("Result", false)
		end)
	end

	Store.subscribe(function(_state, effects)
		local money, xp = 0, 0
		for _, effect in effects do
			if effect.type == "Reward" then
				money += effect.money
				xp += effect.xp
			end
		end
		for _, effect in effects do
			if effect.type == "Stars" then
				table.insert(queue, {
					what = effect.what,
					stars = math.clamp(effect.stars, 1, 3),
					money = money,
					xp = xp,
				})
				money, xp = 0, 0
				run()
			end
		end
	end)
end

return Result
