--!strict
-- The Upgrades app of the phone: what tasks pay now, and one card for each upgrade.
-- Used by Phone.luau only. render(state) may come every second: it changes only what is different.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Bus = require(script.Parent.Bus)
local Store = require(script.Parent.Store)
local UIKit = require(script.Parent.UIKit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Departments = require(Shared:WaitForChild("Departments"))
local Economy = require(Shared:WaitForChild("Economy"))
local Game = require(Shared:WaitForChild("Game"))
local Shop = require(Shared:WaitForChild("Shop"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = {
	pays = "Tasks pay",
	income = "Income",
	perSecond = "+%s/s",
	buy = "Buy for %s",
	need = "%s more",
	max = "Max level",
	level = "Lv %d",
	new = "New",
	desks = "A desk pays %s",
	business = "Business",
	businessHint = "Earns money all by itself",
	hold = "Hold the button to buy again and again.",
}
local HOLD = 0.4 -- seconds until holding buys again
local AGAIN = 0.16 -- seconds between two of them
local PATIENCE = 1 -- seconds without an answer until the next message may go out
local QUICK = 8 -- after so many of them the long press buys ten at once
local MANY = 12 -- more levels than this: a bar instead of pips
local BAR = 44

local hex = Color3.fromHex
local colors = UIKit.colors
local box = UIKit.box
local TILES: { [string]: { Color3 } } = {
	Laptop = { hex("#5AB0FF"), hex("#1F5FBF") },
	Certificates = { hex("#FFC94D"), hex("#D98512") },
	Coffee = { hex("#C98B5E"), hex("#7A4526") },
	Scripts = { hex("#58DE9D"), hex("#1C8F5C") },
	Contracts = { hex("#FF5C82"), hex("#B8002F") },
	Teams = { hex("#58CFE0"), hex("#1B7F92") },
	DataCentre = { hex("#8FA3BC"), hex("#435468") },
	Academy = { hex("#B79CFF"), hex("#5B3FB8") },
}
local OTHER = { hex("#A78BFA"), hex("#5B3FB8") }

type Page = { scroll: ScrollingFrame, refresh: () -> () }
type Card = {
	frame: Frame,
	tile: Frame,
	level: TextLabel,
	levelPill: Frame,
	setLevel: (level: number, max: number) -> (),
	now: TextLabel,
	arrow: Frame,
	next: TextLabel,
	desk: TextLabel?,
	buy: TextButton,
	price: TextLabel,
	need: TextLabel,
	progress: Frame,
	setProgress: (share: number) -> (),
	reason: Frame,
	reasonText: TextLabel,
	key: string,
	money: number,
}
export type View = {
	render: (state: Types.State) -> (),
	effect: (effect: Types.Effect, visible: boolean) -> (),
	stop: () -> (),
}

local PhoneShop = {}

function PhoneShop.build(page: Page, width: number): View
	local items: { [string]: Shop.Item } = {}
	local cards: { [string]: Card } = {}

	-- What all tasks pay -----------------------------------------------------------------------
	local summary = box(page.scroll, 0, 0, width, 140, hex("#2C5E93"), {
		r = 20,
		to = hex("#173252"),
		name = "Summary",
	})
	summary.LayoutOrder = 1
	UIKit.label({
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.fromOffset(150, 24),
		Text = STRINGS.pays,
		TextColor3 = hex("#CFE4F8"),
		TextSize = 20,
		TextWrapped = false,
		Parent = summary,
	})
	local total = UIKit.label({
		Name = "Total",
		Position = UDim2.fromOffset(18, 30),
		Size = UDim2.fromOffset(190, 50),
		TextSize = 50,
		TextWrapped = false,
		heavy = true,
		Parent = summary,
	})
	local incomeLabel = UIKit.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(width - 18, 10),
		Size = UDim2.fromOffset(120, 24),
		Text = STRINGS.income,
		TextColor3 = hex("#CFE4F8"),
		TextSize = 20,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = summary,
	})
	local income = UIKit.label({
		Name = "Income",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(width - 18, 38),
		Size = UDim2.fromOffset(140, 36),
		TextColor3 = colors.green,
		TextSize = 30,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		bold = true,
		Parent = summary,
	})
	type Cell = { frame: Frame, value: TextLabel, name: TextLabel, icon: Frame }
	local cells: { Cell } = {}
	local wide = (width - 24) / 4
	for i = 1, 8 do -- the second row holds the extras and is there only when one of them does something
		local cell = box(
			summary,
			12 + (i - 1) % 4 * wide + 2,
			86 + (i - 1) // 4 * 48,
			wide - 4,
			44,
			colors.black,
			{ r = 10, t = 0.72 }
		)
		cells[i] = {
			frame = cell,
			icon = box(cell, 7, 6, 14, 14, colors.white, { t = 1 }),
			value = UIKit.label({
				Position = UDim2.fromOffset(25, 2),
				Size = UDim2.new(1, -26, 0, 22),
				TextSize = 19,
				TextWrapped = false,
				bold = true,
				Parent = cell,
			}),
			name = UIKit.label({
				Position = UDim2.fromOffset(7, 22),
				Size = UDim2.new(1, -8, 0, 20),
				TextColor3 = hex("#CFE4F8"),
				TextSize = 17,
				TextWrapped = false,
				Parent = cell,
			}),
		}
	end

	-- Buying -----------------------------------------------------------------------------------
	local waiting = 0 -- a buy message is on its way since this moment
	local holding: string? = nil
	local holdRun, heldBuys = 0, 0
	local function send(id: string, count: number?): boolean
		if os.clock() - waiting <= PATIENCE then
			return false
		end
		waiting = os.clock()
		Store.send({ type = "BuyUpgrade", id = id, count = count } :: any)
		return true
	end
	local function press(id: string)
		holding = id
		holdRun += 1
		heldBuys = 0
		local mine = holdRun
		task.delay(HOLD, function()
			while holding == id and holdRun == mine do
				local item = items[id]
				if not item or not item.canBuy then
					break
				end
				if send(id, if heldBuys >= QUICK then 10 else nil) then
					heldBuys += 1
				end
				task.wait(AGAIN)
			end
		end)
	end
	local function release()
		holding = nil
	end
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			release()
		end
	end)
	UserInputService.WindowFocusReleased:Connect(release)

	-- Cards ------------------------------------------------------------------------------------
	local function newCard(item: Shop.Item, order: number): Card
		local laptop = item.id == "Laptop"
		local extra = if laptop then 24 else 0
		local frame = UIKit.panel({
			Name = "Card" .. item.id,
			BackgroundColor3 = colors.raised,
			LayoutOrder = order,
			Size = UDim2.fromOffset(width, 168 + extra),
			radius = 20,
			shade = 0.82,
			Parent = page.scroll,
		})
		local paint = TILES[item.id] or OTHER
		local tile = box(frame, 12, 12, 56, 56, paint[1], { r = 15, to = paint[2], name = "Tile" })
		box(tile, 28, 15, 48, 24, colors.white, { c = true, r = 11, fade = { 0.74, 1 } })
		UIKit.icon(item.icon, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(28, 28),
			color = colors.white,
			ZIndex = 2,
			Parent = tile,
		})
		UIKit.label({
			Position = UDim2.fromOffset(80, 10),
			Size = UDim2.fromOffset(width - 80 - 76, 30),
			Text = item.name,
			TextSize = 25,
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
			bold = true,
			Parent = frame,
		})
		local pill = box(frame, width - 12 - 56, 13, 56, 24, colors.card, { r = 12, name = "Level" })
		local level = UIKit.label({
			Size = UDim2.fromScale(1, 1),
			TextSize = 18,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = pill,
		})
		-- now -> next, and what it is
		local now = UIKit.label({
			Name = "Now",
			Position = UDim2.fromOffset(80, 41),
			Size = UDim2.fromOffset(70, 28),
			TextSize = 23,
			TextWrapped = false,
			bold = true,
			Parent = frame,
		})
		local arrow = UIKit.icon("arrow", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(140, 55),
			Size = UDim2.fromOffset(12, 12),
			color = colors.grey,
			Parent = frame,
		})
		local next_ = UIKit.label({
			Name = "Next",
			Position = UDim2.fromOffset(160, 41),
			Size = UDim2.fromOffset(74, 28),
			TextColor3 = colors.green,
			TextSize = 23,
			TextWrapped = false,
			bold = true,
			Parent = frame,
		})
		UIKit.label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(width - 14, 44),
			Size = UDim2.fromOffset(110, 24),
			Text = item.what,
			TextColor3 = colors.muted,
			TextSize = 18,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = frame,
		})
		-- levels: pips, or a bar when there are many
		local setLevel: (number, number) -> ()
		if item.max <= MANY then
			local pips: { Frame } = {}
			local step = (width - 28 + 4) / item.max
			for i = 1, item.max do
				pips[i] = box(frame, 14 + (i - 1) * step, 78, step - 4, 6, colors.line, { r = 3 })
			end
			setLevel = function(now_: number, max: number)
				for i, pip in pips do
					pip.BackgroundColor3 = if i <= now_
						then (if now_ >= max then colors.yellow else colors.white)
						else colors.line
				end
			end
		else
			local _, setBar = UIKit.bar({
				BackgroundColor3 = colors.line,
				Position = UDim2.fromOffset(14, 78),
				Size = UDim2.fromOffset(width - 28, 6),
				color = colors.white,
				Parent = frame,
			}, item.level / item.max)
			setLevel = function(now_: number, max: number)
				setBar(now_ / max)
			end
		end
		UIKit.label({
			Position = UDim2.fromOffset(14, 89),
			Size = UDim2.fromOffset(width - 28, 24),
			Text = item.joke,
			TextColor3 = colors.muted,
			TextSize = 18,
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = frame,
		})
		local desk: TextLabel? = nil
		if laptop then
			desk = UIKit.label({
				Name = "Desks",
				Position = UDim2.fromOffset(14, 112),
				Size = UDim2.fromOffset(width - 28, 22),
				TextSize = 18,
				TextWrapped = false,
				Parent = frame,
			})
		end
		local y = 116 + extra
		local buy = UIKit.button({
			Name = if laptop then "Buy" else "Buy" .. item.id,
			Position = UDim2.fromOffset(10, y),
			Size = UDim2.fromOffset(width - 20, BAR),
			radius = 13,
			kind = "good",
			TextSize = 23,
			Parent = frame,
		}, function()
			if heldBuys > 0 then
				heldBuys = 0 -- the end of a long press is not one more
				return
			end
			send(item.id)
		end)
		buy.MouseButton1Down:Connect(function()
			press(item.id)
		end)
		buy.MouseLeave:Connect(release)
		-- not enough money: the price, what is missing and how far it is
		local track =
			box(buy, 14, BAR - 10, width - 48, 4, colors.black, { r = 2, t = 0.6, name = "Progress" })
		local fill = box(track, 0, 0, 0, 0, colors.yellow, { r = 2 })
		fill.Size = UDim2.fromScale(0, 1)
		local price = UIKit.label({
			Position = UDim2.fromOffset(14, 4),
			Size = UDim2.fromOffset(150, 28),
			TextSize = 22,
			TextWrapped = false,
			bold = true,
			Parent = buy,
		})
		local need = UIKit.label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 0, 4),
			Size = UDim2.fromOffset(150, 28),
			TextColor3 = colors.yellow,
			TextSize = 19,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = buy,
		})
		local reason = box(frame, 10, y, width - 20, BAR, colors.card, { r = 13, name = "Locked" })
		UIKit.icon("lock", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 14, 0.5, 0),
			Size = UDim2.fromOffset(16, 16),
			color = colors.grey,
			Parent = reason,
		})
		return {
			frame = frame,
			tile = tile,
			level = level,
			levelPill = pill,
			setLevel = setLevel,
			now = now,
			arrow = arrow,
			next = next_,
			desk = desk,
			buy = buy,
			price = price,
			need = need,
			progress = track,
			setProgress = function(share)
				fill.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
			end,
			reason = reason,
			reasonText = UIKit.label({
				Position = UDim2.fromOffset(40, 0),
				Size = UDim2.new(1, -50, 1, 0),
				TextColor3 = colors.muted,
				TextSize = 19,
				TextWrapped = false,
				Parent = reason,
			}),
			key = "",
			money = -1,
		}
	end

	local function deskLine(laptop: number): string
		local pays = {}
		for level = 1, Economy.MAX_DESKFIT_LEVEL do
			table.insert(pays, tostring(Economy.deskFitPay(level, laptop)))
		end
		return table.concat(pays, " / ") .. " €"
	end
	local function drawCard(card: Card, item: Shop.Item, state: Types.State)
		local key = `{item.level} {item.canBuy} {item.locked}`
		if key ~= card.key then
			card.key = key
			card.money = -1
			local topped, locked = item.cost == nil, item.locked ~= nil
			card.level.Text = if topped
				then "MAX"
				elseif item.level == 0 then STRINGS.new
				else string.format(STRINGS.level, item.level)
			card.level.TextColor3 = if topped then colors.ink else colors.white
			card.levelPill.BackgroundColor3 = if topped then colors.yellow else colors.card
			card.levelPill.Visible = not locked
			card.setLevel(item.level, item.max)
			card.now.Text = item.now
			card.next.Text = item.next or ""
			card.arrow.Visible = item.next ~= nil
			-- letters of about 11 pixels; numbers get longer with the levels
			local after = 80 + math.max((utf8.len(item.now) or 4) * 10.5, 32) + 8
			card.arrow.Position = UDim2.fromOffset(after, 55)
			card.next.Position = UDim2.fromOffset(after + 20, 41)
			card.tile.BackgroundTransparency = if locked then 0.6 else 0
			local desk = card.desk
			if desk then
				desk.Text = string.format(STRINGS.desks, deskLine(item.level))
			end
			card.reason.Visible, card.buy.Visible = locked, not locked
			card.reasonText.Text = item.locked or ""
			card.buy:SetAttribute("Kind", if item.canBuy then "good" else "quiet")
			UIKit.setEnabled(card.buy, not topped)
			local short = not topped and not item.canBuy
			card.progress.Visible, card.price.Visible, card.need.Visible = short, short, short
			card.buy.Text = if topped
				then STRINGS.max
				elseif item.canBuy and item.cost then string.format(
					STRINGS.buy,
					UIKit.moneyShort(item.cost)
				)
				else ""
			card.price.Text = if item.cost then UIKit.moneyShort(item.cost) else ""
		end
		local cost = item.cost
		if cost and not item.canBuy and card.money ~= state.money then
			card.money = state.money
			card.need.Text = string.format(STRINGS.need, UIKit.moneyShort(cost - state.money))
			card.setProgress(state.money / cost)
		end
	end

	local section = box(page.scroll, 0, 0, width, 54, colors.white, { t = 1, name = "Business" })
	UIKit.label({
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(width - 8, 30),
		Text = STRINGS.business,
		TextSize = 26,
		TextWrapped = false,
		bold = true,
		Parent = section,
	})
	UIKit.label({
		Position = UDim2.fromOffset(4, 31),
		Size = UDim2.fromOffset(width - 8, 20),
		Text = STRINGS.businessHint,
		TextColor3 = colors.muted,
		TextSize = 18,
		TextWrapped = false,
		Parent = section,
	})
	local bonusKey = ""
	local function render(state: Types.State)
		local before = page.scroll:FindFirstChild("CardLaptop") ~= nil
		local business = Departments.rank(state) >= 2
		local changed, firstBusiness = false, 1000
		for order, item in Shop.items(state) do
			items[item.id] = item
			local card = cards[item.id]
			if not card then
				card = newCard(item, order * 2)
				cards[item.id] = card
			end
			drawCard(card, item, state)
			local upgrade = Economy.upgrade(item.id)
			if upgrade and upgrade.rank then
				-- an own part of the shop, from the first business upgrade on
				firstBusiness = math.min(firstBusiness, order * 2)
				if card.frame.Visible ~= business then
					card.frame.Visible = business
					changed = true
				end
			end
		end
		section.LayoutOrder, section.Visible = firstBusiness - 1, business
		local factors = Shop.factors(state)
		local perSecond = Game.income(state, workspace:GetServerTimeNow())
		local key = UIKit.moneyShort(perSecond)
		for _, one in factors do
			key ..= " " .. one.factor
		end
		if key ~= bonusKey then
			bonusKey = key
			local all = 1
			local extras = false
			for i, one in factors do
				extras = extras or (i > 4 and one.factor ~= 1)
			end
			local tall = if extras then 188 else 140
			if summary.Size.Y.Offset ~= tall then
				summary.Size = UDim2.fromOffset(width, tall)
				page.refresh()
			end
			for i, one in factors do
				local cell = cells[i]
				cell.frame.Visible = i <= 4 or extras
				all *= one.factor
				if #cell.icon:GetChildren() == 0 then
					UIKit.icon(
						one.icon,
						{ Size = UDim2.fromScale(1, 1), color = colors.white, Parent = cell.icon }
					)
				end
				cell.name.Text = one.name
				cell.value.Text = Shop.times(one.factor)
				cell.value.TextTransparency = if one.factor > 1 then 0 else 0.5
				cell.name.TextTransparency = if one.factor > 1 then 0 else 0.4
			end
			total.Text = Shop.times(all)
			income.Text = string.format(STRINGS.perSecond, UIKit.moneyShort(perSecond))
			income.Visible, incomeLabel.Visible = perSecond > 0, perSecond > 0
		end
		-- the first laptop is a step of the story: nothing stands above it
		local show = state.laptop > 0
		if not before or changed or summary.Visible ~= show then
			summary.Visible = show
			page.refresh()
		end
	end

	local hint = UIKit.label({
		LayoutOrder = 90,
		Size = UDim2.fromOffset(width, 32),
		Text = STRINGS.hold,
		TextColor3 = colors.grey,
		TextSize = 18,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = page.scroll,
	})
	hint.Name = "HoldHint"

	return {
		render = render,
		effect = function(effect, visible)
			if effect.type == "UpgradeBought" then
				waiting = 0
				Bus.fire("Sound", "upgrade")
				local card = cards[effect.id]
				if not card or not visible then
					return
				end
				-- the picture jumps, the card lights up, the number grows
				local scale = card.tile:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
				scale.Parent = card.tile
				if not UIKit.reducedMotion() then
					scale.Scale = 1.3
					card.next.TextSize = 30
				end
				UIKit.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
				UIKit.tween(card.next, 0.3, { TextSize = 23 })
				card.frame.BackgroundColor3 = colors.green
				UIKit.tween(card.frame, 0.5, { BackgroundColor3 = colors.raised })
				total.TextColor3 = colors.yellow
				UIKit.tween(total, 0.8, { TextColor3 = colors.white })
				UIKit.burst(card.tile, 28, 28, {
					count = 18,
					colors = { colors.green, colors.white, colors.yellow },
					speed = 260,
				})
			elseif effect.type == "NotEnough" then
				waiting = 0
				release()
				if visible then
					Bus.fire("Sound", "wrong")
					for _, item in items do
						if item.cost == effect.need then
							UIKit.shake(cards[item.id].buy)
						end
					end
				end
			end
		end,
		stop = release,
	}
end

return PhoneShop
