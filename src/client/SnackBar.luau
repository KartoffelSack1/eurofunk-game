--!strict
-- The counter with six things to eat. Bus "OpenSnack" opens it. Keys 1 to 6 or a click: eat, a short moment, done.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bus = require(script.Parent:WaitForChild("Bus"))
local FullScreen = require(script.Parent:WaitForChild("FullScreen"))
local SnackArt = require(script.Parent:WaitForChild("SnackArt"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayEvents = require(Shared:WaitForChild("DayEvents"))
local Game = require(Shared:WaitForChild("Game"))
local Snacks = require(Shared:WaitForChild("Snacks"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = {
	title = "Mahlzeit!",
	hint = "One snack at a time. Each one lasts for a few tasks.",
	full = "Still full of %s. %s.",
	leave = "Leave",
	one = "1 task",
	many = "%d tasks",
	oneLeft = "One more task",
	manyLeft = "%d more tasks",
	free = "On the house",
	today = "%s: %s",
	soldOut = "Sold out today",
	noCake = "No cake today",
	cakeDay = "Next cake: day %d",
	missing = "%s missing",
	later = "Later",
	enjoy = "%s, for %s",
	proud = "Everybody is proud of you",
}
local WHY =
	{ SoldOut = STRINGS.soldOut, Full = STRINGS.later, Closed = STRINGS.later, NoCake = STRINGS.noCake }
local KEYS = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
}
local WIDE, TALL = 1160, 636
local BITE = 0.34 -- seconds
local colors = UIKit.colors
local hex = Color3.fromHex
local box, text = UIKit.box, FullScreen.text

local SnackBar = {}

local function tasksText(count: number): string
	return if count == 1 then STRINGS.one else string.format(STRINGS.many, count)
end

function SnackBar.start()
	local page: FullScreen.Page
	local eating: string? = nil -- the server said yes, the bites run
	local asked = 0 -- os.clock of the last question to the server

	local function eat(id: string)
		local state = Store.get()
		if state == nil or eating or os.clock() - asked < 0.4 then
			return
		elseif Game.snackRefusal(state, id) or state.money < Game.snackPrice(state, id) then
			local card = page.holder:FindFirstChild("Eat" .. id, true)
			Bus.fire("Sound", "wrong")
			if card and card:IsA("GuiObject") then
				UIKit.shake(card :: GuiObject)
			end
			return
		end
		asked = os.clock()
		Store.send({ type = "EatSnack", id = id })
	end

	local function drawCard(
		at: Frame,
		state: Types.State,
		index: number,
		snack: Snacks.Snack,
		x: number,
		y: number
	)
		local w, h = 362, 224
		local refusal = Game.snackRefusal(state, snack.id)
		local price = Game.snackPrice(state, snack.id)
		local poor = state.money < price
		local mine = state.snack ~= nil and state.snack.id == snack.id
		local open = refusal == nil and not poor
		local card = UIKit.button({
			Name = "Eat" .. snack.id,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			kind = "ghost",
			radius = 20,
			shade = 0.86,
			stroke = if mine then colors.green elseif snack.rare and open then colors.yellow else colors.white,
			strokeAlpha = if mine or (snack.rare and open) then 0.2 else 0.88,
			ZIndex = 3,
			Parent = at,
		}, function()
			eat(snack.id)
		end)
		SnackArt.draw(card, snack.id, 72, 78, 116, 2)
		text(card, 144, 16, w - 188, 30, snack.name, if #snack.name > 16 then 21 else 24, { bold = true })
		UIKit.keycap(tostring(index), { Position = UDim2.fromOffset(w - 42, 16), ZIndex = 3, Parent = card })
		text(card, 144, 48, w - 156, 28, snack.what, 21, { color = colors.green, bold = true })
		for i = 1, snack.tasks do -- one dot for each task that it lasts
			box(card, 150 + (i - 1) * 16, 92, 10, 10, colors.yellow, { c = true, rr = 0.5 })
		end
		text(
			card,
			144 + snack.tasks * 16 + 6,
			80,
			120,
			24,
			tasksText(snack.tasks),
			18,
			{ color = colors.muted }
		)
		text(card, 144, 106, w - 160, 46, snack.joke, 17, { color = colors.muted, wrap = true })

		local label =
			box(card, 14, h - 58, w - 28, 44, if open then hex("#1C9A5F") else colors.card, { r = 12 })
		local words, icon, tone = UIKit.money(price), "coin", colors.white
		if mine and state.snack then
			local left = state.snack.left
			words = if left == 1 then STRINGS.oneLeft else string.format(STRINGS.manyLeft, left)
			icon, tone = "check", colors.green
		elseif refusal then
			words, icon, tone = (WHY :: any)[refusal], "lock", colors.muted
			if refusal == "NoCake" then
				words = string.format(STRINGS.cakeDay, (state.day // Snacks.CAKE_DAYS + 1) * Snacks.CAKE_DAYS)
				icon = "calendar"
			end
		elseif poor then
			words, icon, tone =
				string.format(STRINGS.missing, UIKit.money(price - state.money)), "lock", colors.muted
		end
		local long = (utf8.len(words) or #words) * 10
		FullScreen.icon(label, icon, (w - 28 - long) / 2 - 6, 22, 20, if icon == "coin" then nil else tone, 2)
		text(
			label,
			(w - 28 - long) / 2 + 14,
			0,
			long + 60,
			44,
			words,
			22,
			{ color = tone, bold = true, z = 2 }
		)
	end

	local function draw(w: number, h: number)
		local state = Store.get()
		if state == nil then
			return
		end
		local fit = math.min((w - 24) / WIDE, (h - 16) / TALL, 1.1)
		local bar = box(page.holder, w / 2, h / 2, WIDE, TALL, hex("#3A2B20"), {
			c = true,
			r = 26,
			to = hex("#241A13"),
			name = "Counter",
			stroke = hex("#6B4F39"),
			sw = 2,
		})
		local scale = Instance.new("UIScale")
		scale.Scale = fit
		scale.Parent = bar
		-- a red and white roof, like at a market
		local COUNT = 20
		local stripe = (WIDE - 8) / COUNT
		for i = 0, COUNT - 1 do
			local paint = if i % 2 == 0 then colors.red else hex("#F7F3EA")
			box(bar, 4 + i * stripe, 4, stripe, 44, paint, { r = if i == 0 or i == COUNT - 1 then 10 else 0 })
			box(bar, 4 + i * stripe, 30, stripe, 32, paint, { r = 14, to = paint:Lerp(colors.black, 0.14) })
		end
		text(bar, 34, 72, 300, 44, STRINGS.title, 40, { heavy = true })
		local mine = Snacks.current(state)
		local hint = STRINGS.hint
		if mine and state.snack then
			local left = state.snack.left
			hint = string.format(
				STRINGS.full,
				mine.short,
				if left == 1 then STRINGS.oneLeft else string.format(STRINGS.manyLeft, left)
			)
		end
		text(bar, 36, 112, 620, 26, hint, 20, { color = if mine then colors.green else hex("#D9C7B2") })
		local event = DayEvents.today(state)
		if event and (event.factors.snack or event.soldOut or event.cake) then
			local note = box(bar, 800, 104, 330, 36, hex(event.color), { c = true, r = 8, rot = -1.5 })
			text(
				note,
				0,
				0,
				330,
				36,
				DayEvents.effect(event),
				20,
				{ color = colors.ink, bold = true, align = "center" }
			)
		end
		UIKit.button({
			Name = "Leave",
			Position = UDim2.fromOffset(WIDE - 24 - 140, 80),
			Size = UDim2.fromOffset(140, 48),
			kind = "ghost",
			Text = STRINGS.leave,
			TextSize = 20,
			key = "Q",
			radius = 12,
			Parent = bar,
		}, function()
			page.close()
		end)
		for i, snack in Snacks.list do
			drawCard(bar, state, i, snack, 24 + (i - 1) % 3 * 375, 148 + (i - 1) // 3 * 238)
		end
	end

	-- The moment: a big plate, four bites, and what it does.
	local function enjoy(id: string)
		local snack = Snacks.get(id)
		if snack == nil or not page.isOpen() then
			return
		end
		eating = id
		page.redraw()
		local run = page.run()
		local w, h = 1280, 662
		local real = page.holder.AbsoluteSize / UIKit.scaleOf(page.gui)
		if real.X > 1 then
			w, h = real.X, real.Y
		end
		local cover = box(page.holder, 0, 0, w, h, colors.black, { t = 0.35, z = 30, name = "Eating" })
		cover.Active = true
		UIKit.glow(cover, w / 2, h * 0.42, 620, hex("#FFD27A"), 0.35, 1)
		local art = SnackArt.draw(cover, id, w / 2, h * 0.42, 330, 2)
		local plate = art.frame
		if not UIKit.reducedMotion() then
			local home = plate.Position
			plate.Position = home + UDim2.fromOffset(0, 120)
			UIKit.tween(plate, 0.3, { Position = home }, Enum.EasingStyle.Back)
		end
		task.spawn(function()
			task.wait(0.35)
			for number = 1, SnackArt.BITES do
				if page.run() ~= run then
					return
				end
				art.bite(number)
				Bus.fire("Sound", "bite")
				UIKit.shake(plate)
				UIKit.burst(cover, w / 2 + 90 - number * 36, h * 0.4, {
					count = 9,
					colors = { hex("#D9A35B"), hex("#F5C330"), colors.white },
					speed = 260,
					size = 8,
				})
				task.wait(BITE)
			end
			if page.run() ~= run then
				return
			end
			Bus.fire("Sound", if snack.id == "Salat" then "cheer" else "upgrade")
			local words = if snack.id == "Salat"
				then STRINGS.proud
				else string.format(STRINGS.enjoy, snack.what, tasksText(snack.tasks))
			local pill = box(cover, w / 2, h * 0.42 + 218, 560, 60, colors.card, { c = true, r = 30, z = 5 })
			text(pill, 0, 0, 560, 60, words, 28, { color = colors.green, bold = true, align = "center" })
			task.wait(1.25)
			if page.run() == run then
				page.close()
			end
		end)
	end

	page = FullScreen.new("SnackBar", 50, {
		draw = draw,
		closed = function()
			eating = nil
		end,
		key = function(key)
			local index = table.find(KEYS, key)
			if index and not eating then
				eat(Snacks.list[index].id)
			end
		end,
	})
	page.dim.BackgroundTransparency = 0.3
	Bus.on("OpenSnack", function()
		local state = Store.get()
		if state and state.step == "Done" and state.trip == nil and page.open() then
			Bus.fire("Sound", "click")
		end
	end)
	local money = -1
	Store.subscribe(function(state, effects)
		for _, effect in effects do
			if effect.type == "SnackEaten" then
				enjoy(effect.id)
			elseif effect.type == "NotEnough" and page.isOpen() then
				Bus.fire("Sound", "wrong")
			end
		end
		-- income runs: prices on the cards can become payable
		if page.isOpen() and not eating and money ~= state.money then
			local before = money
			money = state.money
			for _, snack in Snacks.list do
				local price = Game.snackPrice(state, snack.id)
				if (before < price) ~= (state.money < price) then
					page.redraw()
					break
				end
			end
		end
	end)
end

return SnackBar
