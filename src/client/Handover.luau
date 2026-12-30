--!strict
-- The handover: the CEO gives the company to a new apprentice and starts again, with legacy. Bus "OpenHandover".
-- A quiet screen around the old cap, a button that has to be held, then a short scene in the lobby.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Bus = require(script.Parent:WaitForChild("Bus"))
local Figure = require(script.Parent:WaitForChild("Figure"))
local FullScreen = require(script.Parent:WaitForChild("FullScreen"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Company = require(Shared:WaitForChild("Company"))
local Departments = require(Shared:WaitForChild("Departments"))
local Game = require(Shared:WaitForChild("Game"))
local Shop = require(Shared:WaitForChild("Shop"))
local Text = require(Shared:WaitForChild("Text"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = {
	title = "The old cap",
	hint = "Somebody wore it on the first day. That was you.",
	leave = "Not today",
	plate = "Year one",
	stays = "STAYS WITH YOU",
	goes = "GOES TO THE NEXT ONE",
	skills = "Your skills",
	skillsInfo = "Laptop %d, %d certificates",
	tools = "Your tools",
	toolsInfo = "%d of %d, all of them used",
	stars = "Your stars",
	starsInfo = "%d stars and the rank CEO",
	legacy = "Your legacy",
	legacyInfo = "%d points, for ever",
	money = "The money",
	business = "The business",
	businessInfo = "%d upgrades, all of them loud",
	places = "The places",
	placesInfo = "%d of %d, with all the stamps",
	chair = "The chair",
	chairInfo = "Only for a coffee break",
	points = "+%d legacy",
	means = "Every point is %d%% more income. For ever.",
	change = "Your legacy factor: %s  >  %s",
	great = "A very good moment. The apprentice is already in the lobby.",
	good = "Worth it. A little later is worth more.",
	early = "You can. But a bit more patience pays off.",
	hold = "Hold to hand over",
	holding = "Hold on ...",
	soon = "The cap can wait",
	missing = "Your company has earned %s. For a real handover it needs %s.",
	still = "Still %s to go. No hurry, the cap has time.",
	busy = "First finish the job that you are doing. Then we talk about the future.",
	-- scene
	morning = "Monday, 07:58. Somebody stands in the lobby.",
	you = "You",
	apprentice = "New apprentice",
	answer = "Servus! Nice shoes. Where is the coffee machine?",
	last = "Second door. Take the cap too. It brought me quite far.",
	skip = "Next",
	endTitle = "The globe is dark again. But warm.",
	endHint = "Two scripts, one cap and a lot of friends. You have done this before.",
	endPoints = "+%d legacy points",
	endFactor = "All income %s, for ever",
	again = "Start again",
}
local HOLD = 2 -- seconds
local WARM, WARM_LOW = Color3.fromHex("#33241C"), Color3.fromHex("#120D0C")

local colors = UIKit.colors
local box, text, icon = UIKit.box, FullScreen.text, FullScreen.icon
local hex = Color3.fromHex
local GOLD = hex("#FFC96B")

type State = Types.State

local Handover = {}

-- A small key card on its ring, like the one from the front desk.
local function chip(parent: Instance, x: number, y: number): Frame
	local at = box(parent, x, y, 36, 44, colors.white, { c = true, t = 1, z = 12, name = "Chip" })
	box(at, 18, 6, 11, 11, colors.white, { c = true, t = 1, rr = 0.5, stroke = hex("#C5CCD4"), sw = 2 })
	box(at, 4, 11, 28, 31, hex("#F7F9FB"), { r = 10, to = hex("#AEB6C0"), z = 2 })
	box(at, 18, 27, 15, 15, colors.red, { c = true, r = 5, z = 3 })
	return at
end

function Handover.start()
	local page: FullScreen.Page
	local mode: "ask" | "scene" | "done" = "ask"
	local result: { points: number, legacy: number } = { points = 0, legacy = 0 }
	local holding = false
	local held = 0
	local fill: Frame? = nil
	local button: TextButton? = nil
	local waiting = -10
	local shownPoints = -1
	local width, height = 1280, 662
	local nextLine: () -> () = function() end

	local function backdrop(at: Frame, w: number, h: number, top: Color3, low: Color3)
		box(at, -300, -300, w + 600, h + 600, top, { to = low, name = "Backdrop" })
	end

	-- The cap under glass --------------------------------------------------------------------------
	local function drawDome(at: Frame, x: number, y: number, allowed: boolean)
		UIKit.glow(at, x, y + 110, 460, GOLD, if allowed then 0.42 else 0.2, 1)
		local dome = box(at, x - 110, y, 220, 258, colors.white, { t = 1, z = 3, name = "Dome" })
		box(dome, 42, 224, 136, 16, hex("#A3122F"), { rr = 0.5, z = 1 })
		Figure.cap(dome, 44, 142, 132, 2)
		box(dome, 14, 20, 192, 210, hex("#DCEBFA"), {
			r = 96,
			t = 0.9,
			stroke = hex("#EAF4FF"),
			sw = 2,
			st = 0.45,
			z = 4,
		})
		box(dome, 34, 52, 16, 110, colors.white, { r = 8, t = 0.72, rot = 7, z = 5 })
		box(dome, 58, 42, 7, 46, colors.white, { r = 4, t = 0.8, rot = 12, z = 5 })
		box(dome, 100, 8, 20, 20, hex("#D8B264"), { rr = 0.5, to = hex("#8D6A2C"), z = 5 })
		box(dome, 0, 230, 220, 14, hex("#D8B264"), { r = 6, to = hex("#8D6A2C"), z = 4 })
		box(dome, 10, 244, 200, 30, hex("#6A452C"), { r = 6, to = hex("#3F271A"), z = 3 })
		local plate = box(dome, 66, 249, 88, 20, hex("#D8B264"), { r = 4, z = 5 })
		text(
			plate,
			0,
			0,
			88,
			20,
			STRINGS.plate,
			16,
			{ bold = true, align = "center", color = hex("#3F271A") }
		)
	end

	type Line = { icon: string, name: string, info: string }
	local function drawList(at: Frame, x: number, y: number, title: string, lines: { Line }, stays: boolean)
		local paint = if stays then colors.green else hex("#D98A6A")
		local card = UIKit.panel({
			Name = if stays then "Stays" else "Goes",
			BackgroundTransparency = 0.25,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(344, 318),
			radius = 20,
			stroke = colors.white,
			strokeAlpha = 0.9,
			ZIndex = 3,
			Parent = at,
		})
		text(card, 22, 16, 300, 24, title, 18, { bold = true, color = paint })
		for i, line in lines do
			local row = box(card, 14, 48 + (i - 1) * 65, 316, 58, colors.black, { r = 14, t = 0.7 })
			local tile = box(row, 10, 10, 38, 38, colors.cardSoft, { r = 11 })
			icon(tile, line.icon, 19, 19, 20, paint)
			text(row, 60, 6, 250, 26, line.name, 21, { bold = true })
			text(row, 60, 31, 250, 22, line.info, 17, { color = colors.muted })
		end
	end

	local function starCount(state: State): number
		local sum = 0
		for _, dept in Departments.list do
			sum += (Departments.stars(state, dept.id))
		end
		for _, stars in state.projects do
			sum += stars
		end
		return sum
	end

	local function drawAsk(at: Frame, w: number, h: number, state: State)
		local points, allowed = Game.handover(state)
		shownPoints = points
		backdrop(at, w, h, WARM, WARM_LOW)
		UIKit.topBar(at, {
			title = STRINGS.title,
			hint = STRINGS.hint,
			leave = STRINGS.leave,
			name = "Leave",
			onLeave = function()
				page.close()
			end,
		})
		local middle = w / 2
		local top = 100 + math.max(0, (h - 662) / 3)
		local tools = 0
		for _ in Departments.tools(state) do
			tools += 1
		end
		local business = 0
		for _, id in { "Scripts", "Contracts", "Teams", "DataCentre", "Academy" } do
			business += state.upgrades[id] or 0
		end
		local certificates = state.upgrades.Certificates or 0
		drawList(at, middle - 580, top, STRINGS.stays, {
			{
				icon = "laptop",
				name = STRINGS.skills,
				info = string.format(STRINGS.skillsInfo, state.laptop, certificates),
			},
			{
				icon = "tool",
				name = STRINGS.tools,
				info = string.format(STRINGS.toolsInfo, tools, #Departments.list),
			},
			{
				icon = "star",
				name = STRINGS.stars,
				info = string.format(STRINGS.starsInfo, starCount(state)),
			},
			{ icon = "cap", name = STRINGS.legacy, info = string.format(STRINGS.legacyInfo, state.legacy) },
		}, true)
		drawList(at, middle + 236, top, STRINGS.goes, {
			{ icon = "coin", name = STRINGS.money, info = UIKit.moneyShort(state.money) },
			{
				icon = "contract",
				name = STRINGS.business,
				info = string.format(STRINGS.businessInfo, business),
			},
			{
				icon = "globe",
				name = STRINGS.places,
				info = string.format(STRINGS.placesInfo, state.sites, #Company.sites),
			},
			{ icon = "chair", name = STRINGS.chair, info = STRINGS.chairInfo },
		}, false)
		drawDome(at, middle, top - 2, allowed)

		local y = top + 284
		if points >= Company.LEGACY_LEAST then
			local now, after =
				1 + Company.LEGACY_EACH * state.legacy, 1 + Company.LEGACY_EACH * (state.legacy + points)
			text(at, middle - 230, y, 460, 58, string.format(STRINGS.points, points), 54, {
				heavy = true,
				align = "center",
				color = GOLD,
				name = "Points",
				z = 4,
			})
			local each = string.format(STRINGS.means, math.floor(Company.LEGACY_EACH * 100 + 0.5))
			text(at, middle - 300, top + 344, 600, 28, each, 22, { align = "center", z = 4 })
			local change = string.format(STRINGS.change, Shop.times(now), Shop.times(after))
			text(at, middle - 300, top + 372, 600, 28, change, 22, { align = "center", bold = true, z = 4 })
			local ratio = after / now
			local verdict = if not allowed
				then STRINGS.busy
				elseif ratio >= 2 then STRINGS.great
				elseif ratio >= 1.4 then STRINGS.good
				else STRINGS.early
			text(
				at,
				middle - 400,
				top + 402,
				800,
				26,
				verdict,
				20,
				{ align = "center", color = colors.muted, z = 4 }
			)
		else
			local need = Company.earnedFor(Company.LEGACY_LEAST)
			text(at, middle - 230, y, 460, 50, STRINGS.soon, 40, { heavy = true, align = "center", z = 4 })
			local words =
				string.format(STRINGS.missing, UIKit.moneyShort(state.runEarned), UIKit.moneyShort(need))
			text(at, middle - 400, top + 340, 800, 28, words, 21, { align = "center", z = 4 })
			UIKit.bar({
				BackgroundColor3 = colors.black,
				Position = UDim2.fromOffset(middle - 260, top + 378),
				Size = UDim2.fromOffset(520, 12),
				radius = 6,
				color = GOLD,
				ZIndex = 4,
				Parent = at,
			}, state.runEarned / need)
			local left = string.format(STRINGS.still, UIKit.moneyShort(math.max(need - state.runEarned, 0)))
			text(
				at,
				middle - 400,
				top + 400,
				800,
				26,
				left,
				20,
				{ align = "center", color = colors.muted, z = 4 }
			)
		end

		button, fill = nil, nil
		local hold = UIKit.button({
			Name = "Hold",
			Position = UDim2.fromOffset(middle - 210, math.min(top + 446, h - 84)),
			Size = UDim2.fromOffset(420, 66),
			Text = if allowed then "" else STRINGS.soon,
			TextSize = 22,
			radius = 18,
			ZIndex = 4,
			Parent = at,
		})
		if not allowed then
			UIKit.setEnabled(hold, false)
			return
		end
		local clip = box(hold, 0, 0, 420, 66, colors.redDark, { r = 18, t = 1, clip = true })
		local bar = box(clip, 0, 0, 0, 66, GOLD, { r = 18, to = hex("#E08A2E"), dir = 0, name = "Fill" })
		text(hold, 0, 0, 420, 66, STRINGS.hold, 27, { bold = true, align = "center", z = 3, name = "Words" })
		UIKit.keycap("E", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -16, 0.5, 0),
			ZIndex = 3,
			Parent = hold,
		})
		button, fill = hold, bar
		hold.MouseButton1Down:Connect(function()
			holding = true
		end)
		hold.MouseLeave:Connect(function()
			if not UserInputService:IsKeyDown(Enum.KeyCode.E) then
				holding = false
			end
		end)
	end

	-- The scene -----------------------------------------------------------------------------------------
	local function endCard(at: Frame, w: number, h: number)
		backdrop(at, w, h, hex("#0A0C12"), hex("#1A120C"))
		local x, y = w / 2, h / 2 - 90
		UIKit.glow(at, x, y, 640, GOLD, 0.2, 1)
		-- the dark globe: only one light, and a glow that gets larger with every handover
		local ball = box(
			at,
			x,
			y,
			268,
			268,
			hex("#1C2532"),
			{ c = true, rr = 0.5, to = hex("#0B0F16"), z = 3, name = "DarkGlobe" }
		)
		for _, land in
			{
				{ 96, 70, 70, 34, 12 },
				{ 134, 92, 52, 40, -14 },
				{ 132, 150, 50, 74, 6 },
				{ 184, 80, 64, 50, 20 },
				{ 58, 160, 34, 64, -12 },
				{ 204, 168, 40, 26, 0 },
			}
		do
			box(
				ball,
				land[1],
				land[2],
				land[3],
				land[4],
				hex("#33404F"),
				{ c = true, rr = 0.42, rot = land[5], z = 2 }
			)
		end
		box(
			ball,
			134,
			134,
			268,
			268,
			GOLD,
			{ c = true, rr = 0.5, t = 1, stroke = GOLD, sw = 3, st = 0.35, z = 4 }
		)
		UIKit.glow(ball, 140, 80, 110, GOLD, 0.8, 5)
		box(ball, 140, 80, 10, 10, colors.white, { c = true, rr = 0.5, z = 6 })
		text(at, x - 500, y + 156, 1000, 50, STRINGS.endTitle, 40, { heavy = true, align = "center", z = 4 })
		text(
			at,
			x - 500,
			y + 204,
			1000,
			28,
			STRINGS.endHint,
			21,
			{ align = "center", color = colors.muted, z = 4 }
		)
		local factor = Shop.times(1 + Company.LEGACY_EACH * result.legacy)
		for i, words in
			{ string.format(STRINGS.endPoints, result.points), string.format(STRINGS.endFactor, factor) }
		do
			local pill = box(at, x + (if i == 1 then -326 else 8), y + 244, 318, 44, hex("#3B2A14"), {
				r = 22,
				stroke = GOLD,
				st = 0.5,
				z = 4,
			})
			text(pill, 0, 0, 318, 44, words, 22, { bold = true, align = "center", color = GOLD })
		end
		UIKit.button({
			Name = "Again",
			Position = UDim2.fromOffset(x - 170, y + 308),
			Size = UDim2.fromOffset(340, 58),
			Text = STRINGS.again,
			TextSize = 25,
			radius = 16,
			key = "E",
			ZIndex = 4,
			Parent = at,
		}, function()
			page.close()
		end)
	end

	local function drawLobby(
		at: Frame,
		w: number,
		h: number
	): (Figure.Person, Figure.Person, Frame, TextLabel, TextLabel)
		backdrop(at, w, h, hex("#F3E3CB"), hex("#C9A887"))
		local floor = h - 150
		-- morning sun through the glass front, mountains outside
		local glass =
			box(at, w / 2 - 340, 46, 680, floor - 46, hex("#BFE0F2"), { to = hex("#FBE6C4"), clip = true })
		for i, peak in { { 90, 210 }, { 300, 240 }, { 470, 190 }, { 640, 250 } } do
			box(
				glass,
				peak[1],
				floor - 30 - peak[2] / 3,
				peak[2],
				peak[2],
				hex(if i % 2 == 0 then "#8FB3C4" else "#7BA3B4"),
				{
					c = true,
					rot = 45,
				}
			)
		end
		UIKit.glow(glass, 520, 80, 240, hex("#FFF3CF"), 0.7)
		for i = 0, 4 do
			box(at, w / 2 - 340 + i * 168, 46, 8, floor - 46, hex("#4A4F57"), { z = 2 })
		end
		box(at, w / 2 - 340, 118, 680, 8, colors.red, { z = 2 })
		box(at, w / 2 - 340, 40, 680, 8, hex("#4A4F57"), { z = 2 })
		local sign = box(at, w / 2 - 100, 62, 200, 44, colors.white, { r = 8, z = 3 })
		box(sign, 14, 11, 22, 22, colors.red, { r = 4 })
		text(sign, 44, 0, 150, 44, "eurofunk", 30, { heavy = true, color = hex("#22272D") })
		box(at, -300, floor, w + 600, 500, hex("#B99B7C"), { to = hex("#8C7058"), z = 2 })
		for i = 0, 3 do
			box(at, w / 2 - 330 + i * 168, floor + 6, 150, 60, hex("#FFF1D0"), { t = 0.72, z = 2, rot = -4 })
		end
		-- the front desk
		local desk =
			box(at, w / 2 - 560, floor - 118, 210, 130, hex("#7A5236"), { r = 8, to = hex("#573722"), z = 3 })
		box(desk, -8, -10, 226, 16, hex("#F2F4F6"), { r = 5 })
		box(desk, 0, 34, 210, 5, colors.red)
		box(desk, 126, -56, 56, 44, hex("#22272D"), { r = 5 })
		box(desk, 24, -30, 22, 22, colors.white, { r = 4 })
		-- the cap is a part of its own, because it changes the head
		local boss = table.clone(Figure.ranks[5])
		boss.hat = nil
		local you = Figure.new(at, w / 2 - 250, floor - 322, 1.15, boss)
		Figure.cap(you.frame, 32, -6, 76, 9)
		local new =
			Figure.new(at, w + 60, floor - 322, 1.15, { pack = true, hair = "#C99A4B", coat = "#3A414B" })
		you.frame.ZIndex, new.frame.ZIndex = 5, 5
		local card = chip(you.hand, 11, 26)
		local bubble = UIKit.panel({
			Name = "Talk",
			Position = UDim2.fromOffset(w / 2 - 430, h - 112),
			Size = UDim2.fromOffset(860, 96),
			radius = 22,
			shadow = 16,
			ZIndex = 20,
			Parent = at,
		})
		local who =
			text(bubble, 28, 12, 400, 24, "", 19, { bold = true, color = colors.yellow, name = "Who" })
		local words = text(bubble, 28, 38, 660, 44, "", 24, { name = "Words" })
		UIKit.button({
			Name = "Next",
			Position = UDim2.fromOffset(714, 22),
			Size = UDim2.fromOffset(128, 52),
			Text = STRINGS.skip,
			TextSize = 21,
			TextXAlignment = Enum.TextXAlignment.Left,
			kind = "ghost",
			key = "E",
			Parent = bubble,
		}, function()
			nextLine()
		end)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 16)
		pad.Parent = bubble:FindFirstChild("Next")
		return you, new, card, who, words
	end

	local function finishScene()
		if page.isOpen() and mode ~= "done" then
			mode = "done"
			page.redraw()
			Bus.fire("Sound", "warm")
		end
	end
	local function playScene()
		local run = page.run()
		mode = "scene"
		page.holder:ClearAllChildren()
		local you, new, card, who, words = drawLobby(page.holder, width, height)
		local calm = UIKit.reducedMotion()
		local go = false
		function nextLine()
			go = true
		end
		local function on(): boolean
			return page.run() == run and mode == "scene" and words.Parent ~= nil
		end
		-- waits; E or the button goes on at once
		local function pause(seconds: number): boolean
			go = false
			local time = 0
			while on() and not go and time < seconds do
				time += task.wait()
			end
			return on()
		end
		local function say(name: string, line: string)
			who.Text, words.Text = name, line
			words.TextSize = if #line > 62 then 21 else 24
			words.MaxVisibleGraphemes = if calm then -1 else 0
			if not calm then
				task.spawn(function()
					for i = 1, (utf8.len(line) or #line) do
						if not on() or words.Text ~= line then
							return
						end
						words.MaxVisibleGraphemes = i
						task.wait(0.022)
					end
					words.MaxVisibleGraphemes = -1
				end)
			end
		end
		Bus.fire("Sound", "warm")
		new.smile(false)
		say("", STRINGS.morning)
		local floorY = new.frame.Position.Y.Offset
		-- the first steps into the company
		if calm then
			new.frame.Position = UDim2.fromOffset(width / 2 + 86, floorY)
		else
			UIKit.tween(
				new.frame,
				2.4,
				{ Position = UDim2.fromOffset(width / 2 + 86, floorY) },
				Enum.EasingStyle.Sine
			)
			task.spawn(function()
				for i = 1, 8 do
					if not on() then
						return
					end
					Bus.fire("Sound", "step")
					UIKit.tween(new.frame, 0.14, { Rotation = if i % 2 == 0 then 1.5 else -1.5 })
					task.wait(0.28)
				end
				new.frame.Rotation = 0
			end)
		end
		if not pause(2.8) then
			return
		end
		-- the same words as on your own first day
		say(STRINGS.you, Text.dialog.FrontDesk[1][1])
		if not pause(3.4) then
			return
		end
		say(STRINGS.apprentice, STRINGS.answer)
		new.smile(true)
		if not pause(3) then
			return
		end
		-- the chip goes from hand to hand
		say(STRINGS.you, STRINGS.last)
		UIKit.tween(you.arm, 0.5, { Rotation = -84 }, Enum.EasingStyle.Back)
		task.wait(if calm then 0 else 0.55)
		if not on() then
			return
		end
		Bus.fire("Sound", "beep")
		card.Parent = new.hand
		UIKit.burst(
			page.holder,
			width / 2 + 20,
			height / 2,
			{ count = 16, colors = { GOLD, colors.white }, speed = 180, z = 12 }
		)
		UIKit.tween(you.arm, 0.5, { Rotation = -6 })
		if not pause(1.2) then
			return
		end
		local cap = you.frame:FindFirstChild("Cap") :: Frame?
		if cap then
			cap.Parent = new.frame
			cap.Position = UDim2.fromOffset(32, -46)
			UIKit.tween(cap, 0.4, { Position = UDim2.fromOffset(32, -6) }, Enum.EasingStyle.Bounce)
			Bus.fire("Sound", "plug")
		end
		if not pause(2.6) then
			return
		end
		-- the light goes down
		local dark =
			box(page.holder, -300, -300, width + 600, height + 600, hex("#0A0C12"), { t = 1, z = 40 })
		UIKit.tween(dark, 0.9, { BackgroundTransparency = 0 })
		if pause(if calm then 0.1 else 1) then
			finishScene()
		end
	end

	page = FullScreen.new("Handover", 45, {
		draw = function(w, h)
			width, height = w, h
			local state = Store.get()
			if mode == "scene" then
				mode = "done" -- another size of the window: straight to the end
			end
			if mode == "done" then
				endCard(page.holder, w, h)
			elseif state then
				drawAsk(page.holder, w, h, state)
			end
		end,
		closed = function()
			mode = "ask"
			holding, held = false, 0
			button, fill = nil, nil
		end,
		back = function()
			if mode == "scene" then
				finishScene()
			else
				page.close()
			end
		end,
		key = function(key)
			if key == Enum.KeyCode.E or key == Enum.KeyCode.Return then
				if mode == "scene" then
					nextLine()
				elseif mode == "done" then
					page.close()
				elseif button then
					holding = true
				end
			end
		end,
	})
	local function release()
		holding = false
	end
	UserInputService.InputEnded:Connect(function(input)
		local mouse = input.UserInputType == Enum.UserInputType.MouseButton1
		if mouse or input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Return then
			release()
		end
	end)
	UserInputService.WindowFocusReleased:Connect(release)

	Bus.on("OpenHandover", function()
		local state = Store.get()
		if not state or Departments.rank(state) < 4 then
			return
		end
		mode, held, holding = "ask", 0, false
		if not page.open() then
			return
		end
		Bus.fire("Sound", "warm")
		local run = page.run()
		while page.run() == run and mode == "ask" do
			local delta = task.wait()
			local bar, at = fill, button
			if not bar or not at or os.clock() - waiting < 2 then
				continue
			end
			local before = held
			held = math.clamp(held + (if holding then delta else -delta * 3), 0, HOLD)
			if held ~= before then
				bar.Size = UDim2.fromOffset(420 * held / HOLD, 66)
				local words = at:FindFirstChild("Words")
				if words and words:IsA("TextLabel") then
					words.Text = if holding then STRINGS.holding else STRINGS.hold
				end
				if holding and math.floor(held * 2.5) > math.floor(before * 2.5) then
					Bus.fire("Sound", "click")
				end
			end
			if held >= HOLD then
				held, holding = 0, false
				waiting = os.clock()
				Store.send({ type = "Handover" })
			end
		end
	end)

	Store.subscribe(function(state, effects)
		if not page.isOpen() then
			return
		end
		for _, effect in effects do
			if effect.type == "HandedOver" then
				waiting = -10
				result = { points = effect.points, legacy = effect.legacy }
				task.spawn(playScene)
				return
			end
		end
		-- the points grow while somebody thinks about it
		if mode == "ask" and not holding and held == 0 then
			local points = Game.handover(state)
			if points ~= shownPoints then
				page.redraw()
			end
		end
	end)
end

return Handover
