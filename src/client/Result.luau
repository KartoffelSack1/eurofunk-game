--!strict
-- The screen after a Desk-Fit round or a trip: rays of light, stars one by one, confetti, then money and XP.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Bus = require(script.Parent.Bus)
local Store = require(script.Parent.Store)
local UIKit = require(script.Parent.UIKit)
local Text = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Text"))

local STRINGS = {
	continue = "Continue",
	xp = "XP",
}
local WIDTH, HEIGHT = 560, 336
local STARS = {
	{ x = -140, y = 8, size = 112, turn = -12 },
	{ x = 0, y = -24, size = 148, turn = 0 },
	{ x = 140, y = 8, size = 112, turn = 12 },
}
local RAYS = 12
local MAX_WAIT = 3 -- seconds a finished minigame gets to close itself first

local colors = UIKit.colors
local GOLD, GOLD_DARK = colors.yellow, Color3.fromHex("#B97A12")
local PARTY = { colors.red, colors.yellow, colors.white, colors.green, Color3.fromHex("#4AA8FF") }

type Entry = { what: string, stars: number, money: number, xp: number }

local Result = {}

function Result.start()
	local gui = UIKit.screen("Result", 50)
	gui.Enabled = false
	UIKit.dim(gui).BackgroundTransparency = 0.14
	local center = Enum.TextXAlignment.Center

	-- Light behind the stars; it turns slowly
	local rays = UIKit.box(gui, 0, 0, 0, 0, colors.white, { c = true, t = 1, name = "Rays" })
	rays.Position = UDim2.new(0.5, 0, 0.5, -152)
	for i = 1, RAYS do
		local arm = UIKit.box(rays, 0, 0, 1500, if i % 2 == 0 then 54 else 30, GOLD, {
			c = true,
			rot = i * 180 / RAYS,
			t = 1,
		})
		UIKit.box(arm, 0, 0, 750, if i % 2 == 0 then 54 else 30, GOLD, { dir = 0, fade = { 1, 0.86 } })
		UIKit.box(arm, 750, 0, 750, if i % 2 == 0 then 54 else 30, GOLD, { dir = 0, fade = { 0.86, 1 } })
	end
	local shine = UIKit.glow(gui, 0, 0, 760, GOLD, 0.34, 1)
	shine.Position = rays.Position

	local card = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0),
		Active = true,
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		ZIndex = 2,
		radius = 28,
		shade = 0.8,
		shadow = 32,
		stroke = colors.white,
		strokeAlpha = 0.82,
		Parent = gui,
	})
	-- each star sits in an empty place
	type Slot = { star: Frame, shadow: TextLabel, x: number, y: number, size: number }
	local slots: { Slot } = {}
	for index, at in STARS do
		local function glyph(size: number, color: Color3, dy: number, z: number, parent: Instance): TextLabel
			return UIKit.label({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, dy),
				Size = UDim2.fromOffset(size, size),
				Text = "★",
				TextColor3 = color,
				TextScaled = true,
				TextWrapped = false,
				TextXAlignment = center,
				ZIndex = z,
				Parent = parent,
			})
		end
		local place =
			UIKit.box(card, 0, 0, at.size, at.size, colors.white, { c = true, t = 1, rot = at.turn, z = 2 })
		place.Position = UDim2.new(0.5, at.x, 0, at.y)
		glyph(at.size, colors.ink, 4, 1, place)
		glyph(at.size, colors.line, 0, 2, place)
		glyph(at.size * 0.84, colors.cardSoft, 0, 3, place)
		local star = UIKit.box(place, 0, 0, at.size, at.size, colors.white, { c = true, t = 1, z = 4 })
		star.Position = UDim2.fromScale(0.5, 0.5)
		local size = Instance.new("UIScale")
		size.Parent = star
		local dark = glyph(at.size, GOLD_DARK, 6, 1, star)
		glyph(at.size, GOLD, 0, 2, star)
		glyph(at.size * 0.62, Color3.fromHex("#FFE08A"), -at.size * 0.02, 3, star)
		slots[index] = { star = star, shadow = dark, x = at.x, y = at.y, size = at.size }
	end
	local title = UIKit.label({
		Position = UDim2.fromOffset(24, 72),
		Size = UDim2.new(1, -48, 0, 52),
		TextSize = 46,
		TextWrapped = false,
		TextXAlignment = center,
		bold = true,
		Parent = card,
	})
	local hint = UIKit.label({
		Position = UDim2.fromOffset(40, 124),
		Size = UDim2.new(1, -80, 0, 48),
		TextColor3 = colors.muted,
		TextSize = 22,
		TextXAlignment = center,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = card,
	})
	local function counter(left: boolean, icon: string, color: Color3): TextLabel
		local box = UIKit.panel({
			BackgroundColor3 = colors.ink,
			Position = UDim2.new(if left then 0 else 0.5, if left then 24 else 8, 0, 180),
			Size = UDim2.new(0.5, -32, 0, 56),
			radius = 14,
			Parent = card,
		})
		UIKit.icon(icon, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 20, 0.5, 0),
			Size = UDim2.fromOffset(28, 28),
			color = color,
			Parent = box,
		})
		return UIKit.label({
			Position = UDim2.fromOffset(64, 0),
			Size = UDim2.new(1, -72, 1, 0),
			TextSize = 32,
			TextWrapped = false,
			bold = true,
			Parent = box,
		})
	end
	local moneyText = counter(true, "coin", colors.yellow)
	local xpText = counter(false, "career", colors.white)

	local queue: { Entry } = {}
	local running = false
	local closed = false
	UIKit.button({
		Name = "Continue",
		Position = UDim2.new(0, 24, 1, -80),
		Size = UDim2.new(1, -48, 0, 56),
		Text = STRINGS.continue,
		key = "E",
		radius = 14,
		shade = 0.85,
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

	local home = UDim2.new(0.5, 0, 0.5, -104)
	local function show(entry: Entry)
		closed = false
		local texts = Text.results[entry.what]
		local text = texts and texts[entry.stars]
		title.Text = if text then text.title else ""
		hint.Text = if text then text.hint else ""
		moneyText.Text = plusMoney(0)
		xpText.Text = plusXp(0)
		for _, slot in slots do
			slot.star.Visible = false
		end
		gui.Enabled = true
		local still = UIKit.reducedMotion()
		local best = entry.stars == 3
		rays.Visible = best
		shine.Visible = false
		card.Position = home + UDim2.fromOffset(0, 80)
		UIKit.tween(card, 0.35, { Position = home }, Enum.EasingStyle.Back)

		local confetti = UIKit.box(gui, 0, 0, 0, 0, colors.white, { t = 1, z = 1, name = "Confetti" })
		confetti.Size = UDim2.fromScale(1, 1)
		local rain: { { piece: Frame, x: number, speed: number, start: number } } = {}
		local raining = false
		local time = 0
		local motion = RunService.RenderStepped:Connect(function(dt)
			time += dt
			if not still then
				rays.Rotation = time * 9
			end
			if raining then
				for i, drop in rain do
					local y = (drop.start + time * drop.speed) % 1.2 - 0.1
					drop.piece.Position = UDim2.new(drop.x, math.sin(time * 2 + i) * 18, y, 0)
					drop.piece.Rotation = (i * 47 + time * 160) % 360
				end
			end
		end)
		local keys = UserInputService.InputBegan:Connect(function(input, typed)
			if not typed and (input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Return) then
				closed = true
			end
		end)
		local offEscape = UIKit.onEscape(function()
			closed = true
		end)

		pause(0.4)
		for index = 1, entry.stars do
			if closed then
				break
			end
			local slot = slots[index]
			local size = slot.star:FindFirstChildOfClass("UIScale") :: UIScale
			size.Scale = if still then 1 else 2.4
			slot.star.Visible = true
			UIKit.tween(size, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			Bus.fire("Sound", "correct")
			pause(0.18)
			local middle = card.AbsoluteSize.X / UIKit.scaleOf(gui) / 2
			UIKit.burst(card, middle + slot.x, slot.y, {
				count = 16,
				colors = { GOLD, colors.white, Color3.fromHex("#FFE08A") },
				speed = 340,
				size = 9,
				z = 5,
			})
			pause(0.28)
		end
		if not closed then
			UIKit.count(moneyText, 0, entry.money, 0.7, plusMoney)
			UIKit.count(xpText, 0, entry.xp, 0.7, plusXp)
			Bus.fire("Sound", if best then "cheer" else "done")
			if best then
				shine.Visible = true
				if not still then
					for i = 1, 64 do
						local piece =
							UIKit.box(confetti, 0, 0, 8 + i % 3 * 3, 14 - i % 4 * 2, PARTY[i % #PARTY + 1], {
								c = true,
								r = 2,
							})
						piece.Position = UDim2.fromScale(0, -1)
						rain[i] = {
							piece = piece,
							x = (i * 0.618) % 1,
							speed = 0.16 + (i % 7) * 0.025,
							start = -time * 0.2 - (i * 0.37) % 1.1,
						}
					end
					raining = true
					local free = gui.AbsoluteSize / UIKit.scaleOf(gui)
					for _, x in { 40, free.X - 40 } do
						UIKit.burst(confetti, x, free.Y, {
							count = 32,
							colors = PARTY,
							speed = 900,
							gravity = 900,
							life = 1.8,
							size = 12,
							up = true,
						})
					end
				end
			end
		end
		while not closed do
			task.wait()
		end
		motion:Disconnect()
		keys:Disconnect()
		offEscape()
		confetti:Destroy()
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
			UIKit.holdStill("Result", true)
			while #queue > 0 do
				local ok, problem = pcall(show, table.remove(queue, 1) :: Entry)
				if not ok then
					warn("[eurofunk] Result:", problem)
					gui.Enabled = false
				end
			end
			running = false
			UIKit.holdStill("Result", false)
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
