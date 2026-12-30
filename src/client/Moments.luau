--!strict
-- The big moments of the career: money while away, a finished project, and the letter for a new rank.
-- They wait until no other screen is open (a result card, the lift, the loading) and come one after the other.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bus = require(script.Parent:WaitForChild("Bus"))
local Figure = require(script.Parent:WaitForChild("Figure"))
local FullScreen = require(script.Parent:WaitForChild("FullScreen"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Company = require(Shared:WaitForChild("Company"))
local Departments = require(Shared:WaitForChild("Departments"))
local Projects = require(Shared:WaitForChild("Projects"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = {
	go = "Continue",
	-- while away
	awayTitle = "While you were away",
	awayHint = "The business worked on. Nobody asked for you. Twice.",
	awayTime = "You were away for",
	awayMost = "The night shift counts at most %d hours.",
	awayShare = "of your income, all by itself",
	awayGo = "Thank you, team",
	hours = "%d h %d min",
	minutes = "%d min",
	-- project
	protocol = "Abnahmeprotokoll",
	protocolHint = "The customer says yes. In writing.",
	project = "Project",
	customer = "Customer",
	words = "What the customer wrote",
	signed = "Signed, with a real pen",
	accepted = "ACCEPTED",
	progress = "Projects as %s: %d of %d",
	-- letter
	company = "eurofunk",
	town = "St. Johann im Pongau",
	subject = "Subject: your new job",
	stamp = "PROMOTED",
	new = "NEW FOR YOU",
	from = "Head office, second floor, behind the plant",
	badgeRole = "%s",
	badgeNumber = "Day %d",
	letterGo = "Thank you",
	letterGoCeo = "Sit down",
}
-- What each customer writes, by project id.
local QUOTES: { [string]: string } = {
	ProjectKabel = "We can see the floor of the server room again. It is green. Nobody knew.",
	ProjectFunkloch = "The first call since 1974! It was a wrong number, but the sound was beautiful.",
	ProjectWackel = "Nothing is loose any more. We told him he can let go now. He is still holding it.",
	ProjectNeustart = "We restarted everything one last time. For the memories.",
	ProjectStadt = "The whole floor works. The second coffee machine works a little too hard.",
	ProjectBerg = "Best view of all control rooms. Worst parking.",
	ProjectNacht = "2:01, and nobody noticed anything. That is the best thing I can write.",
}
type Letter = { dear: string, lines: { string }, new: { string } }
-- One letter per rank, 1 Technician to 4 CEO.
local LETTERS: { Letter } = {
	{
		dear = "Dear former apprentice,",
		lines = {
			"you passed the Lehrabschlussprüfung. We are proud, and a little surprised about the steel part.",
			"From today you are a Technician. You may now answer every question with: it depends.",
			"Your years of coffee service are over. A new apprentice starts on Monday. Please be nice.",
			"PS: The refund form for the school costs is still in review.",
		},
		new = { "4 customer projects on the project table" },
	},
	{
		dear = "Dear Technician,",
		lines = {
			"four projects are finished and all four customers still pick up the phone. That is rare.",
			"From today you are a Project lead. You no longer lose screws. You lose people who have the screws.",
			"You get your own calendar. It is already full.",
			"PS: The white helmet is yours. It is also the meeting room when it rains.",
		},
		new = { "3 big projects on the project table", "Service contracts in the phone, Business" },
	},
	{
		dear = "Dear Project lead,",
		lines = {
			"three big projects, all on time. Finance asked if our clock is broken.",
			"From today you are Head of department. You get a desk plant. It reports to you.",
			"You may now end meetings. Please use this power often.",
			"PS: The tie is only for photos. There are no photos.",
		},
		new = { "The management: three new tasks up here", "Control-room teams in the phone, Business" },
	},
	{
		dear = "Dear you,",
		lines = {
			"a few years ago somebody stood in our lobby, with new shoes and an old cap, and asked where the "
				.. "coffee machine is.",
			"The same person has cut panels, saved laptops, calmed servers, tested lifts and signed 400 papers. "
				.. "One of them was the refund form. Approved? No. But very nicely signed.",
			"From today the company is yours: the globe, the calendar, the balcony and the big chair. "
				.. "It squeaks. We left it like that, so everybody hears it when the boss gets up.",
			"Be good to the new apprentices. One of them will sit in that chair after you.",
			"PS: The coffee machine is in the Kaffeeküche, second door. It always was.",
		},
		new = { "The globe: places all over the world", "Data centres and the Academy" },
	},
}
local QUIET = 0.45 -- seconds without another screen before a moment may start
local PARTY = {
	UIKit.colors.red,
	UIKit.colors.yellow,
	UIKit.colors.white,
	UIKit.colors.green,
	Color3.fromHex("#4AA8FF"),
}

local colors = UIKit.colors
local box, text, icon = UIKit.box, FullScreen.text, FullScreen.icon
local hex = Color3.fromHex
local INK, SOFT, PAPER = hex("#22272D"), hex("#5B646F"), hex("#FBFAF6")

type Effect = Types.Effect
local Moments = {}

function Moments.time(seconds: number): string
	local minutes = math.max(math.floor(seconds / 60 + 0.5), 1)
	if minutes < 60 then
		return string.format(STRINGS.minutes, minutes)
	end
	return string.format(STRINGS.hours, minutes // 60, minutes % 60)
end

function Moments.start()
	local page: FullScreen.Page
	local queue: { Effect } = {}
	local now: Effect? = nil
	local fresh = false -- the first drawing moves, a new size of the window does not

	-- Light rays that turn slowly around a point.
	local function rays(at: Frame, x: number, y: number, color: Color3)
		local holder = box(at, x, y, 0, 0, color, { t = 1, z = 1 })
		for i = 1, 10 do
			local arm = box(
				holder,
				0,
				0,
				1800,
				if i % 2 == 0 then 70 else 34,
				color,
				{ c = true, t = 1, rot = i * 18 }
			)
			box(arm, 0, 0, 900, if i % 2 == 0 then 70 else 34, color, { dir = 0, fade = { 1, 0.9 } })
			box(arm, 900, 0, 900, if i % 2 == 0 then 70 else 34, color, { dir = 0, fade = { 0.9, 1 } })
		end
		UIKit.glow(at, x, y, 700, color, 0.3, 1)
		if not UIKit.reducedMotion() then
			task.spawn(function()
				while holder.Parent do
					holder.Rotation += task.wait() * 4
				end
			end)
		end
	end
	local function goButton(at: Instance, x: number, y: number, w: number, words: string)
		UIKit.button({
			Name = "Go",
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, 58),
			Text = words,
			TextSize = 25,
			key = "E",
			radius = 14,
			ZIndex = 5,
			Parent = at,
		}, function()
			page.close()
		end)
	end
	-- Comes in from below on the first drawing.
	local function rise(frame: Frame)
		if fresh and not UIKit.reducedMotion() then
			local home = frame.Position
			frame.Position = home + UDim2.fromOffset(0, 90)
			UIKit.tween(frame, 0.45, { Position = home }, Enum.EasingStyle.Back)
		end
	end

	-- While you were away --------------------------------------------------------------------------
	local function drawAway(at: Frame, w: number, h: number, effect: Effect)
		local wide, tall = 760, 470
		local card = UIKit.panel({
			Name = "Away",
			Position = UDim2.fromOffset((w - wide) / 2, (h - tall) / 2),
			Size = UDim2.fromOffset(wide, tall),
			radius = 26,
			shade = 0.8,
			shadow = 30,
			stroke = colors.white,
			strokeAlpha = 0.85,
			ZIndex = 2,
			Parent = at,
		})
		-- the building at night; the windows with the servers never sleep
		local sky = box(card, 0, 0, wide, 176, hex("#16233F"), { r = 26, to = hex("#2C4468"), clip = true })
		box(sky, 0, 150, wide, 26, hex("#1A2A45"))
		local random = Random.new(5)
		for _ = 1, 40 do
			local size = random:NextNumber(1.5, 3.5)
			box(sky, random:NextNumber(10, wide - 10), random:NextNumber(8, 96), size, size, colors.white, {
				rr = 0.5,
				t = random:NextNumber(0.2, 0.7),
			})
		end
		UIKit.glow(sky, wide - 176, 42, 130, hex("#FFF0C4"), 0.4)
		box(sky, wide - 202, 16, 52, 52, hex("#FFF3D0"), { rr = 0.5 })
		box(sky, wide - 188, 8, 48, 48, hex("#1B2A48"), { rr = 0.5 })
		for i, peak in { { -30, 92 }, { 150, 116 }, { 560, 112 }, { 700, 82 } } do
			box(sky, peak[1], peak[2] + 94, 220, 220, hex(if i % 2 == 0 then "#1D2F4E" else "#22375A"), {
				c = true,
				rot = 45,
			})
		end
		local house = box(sky, 210, 72, 340, 110, hex("#0E1626"), { r = 6 })
		box(house, 0, 12, 340, 4, colors.red)
		local lights: { Frame } = {}
		for row = 0, 2 do
			for column = 0, 11 do
				local lit = random:NextNumber() < 0.34
				local window = box(
					house,
					14 + column * 26.5,
					26 + row * 27,
					19,
					17,
					if lit then hex("#FFD98A") else hex("#22304A"),
					{ r = 2 }
				)
				if lit then
					table.insert(lights, window)
				end
			end
		end
		text(card, 40, 190, wide - 80, 44, STRINGS.awayTitle, 38, { bold = true })
		text(card, 40, 232, wide - 80, 26, STRINGS.awayHint, 21, { color = colors.muted })
		local time = box(card, 40, 274, 250, 86, colors.ink, { r = 16 })
		icon(time, "clock", 34, 43, 28, colors.muted)
		text(time, 64, 14, 180, 24, STRINGS.awayTime, 19, { color = colors.muted })
		text(time, 64, 38, 180, 34, Moments.time(effect.seconds), 29, { bold = true })
		local sum =
			box(card, 306, 274, wide - 346, 86, colors.ink, { r = 16, stroke = colors.yellow, st = 0.6 })
		icon(sum, "coin", 46, 43, 44, colors.yellow)
		local money =
			text(sum, 82, 6, 320, 50, "", 44, { heavy = true, color = colors.yellow, name = "Money" })
		local percent = `{math.floor(effect.share * 100 + 0.5)}% {STRINGS.awayShare}`
		text(sum, 82, 53, 320, 24, percent, 18, { color = colors.muted })
		if effect.seconds >= Company.AWAY_HOURS * 3600 then
			text(card, 40, 378, 420, 58, string.format(STRINGS.awayMost, Company.AWAY_HOURS), 19, {
				color = colors.grey,
			})
		end
		goButton(card, wide - 40 - 300, 378, 300, STRINGS.awayGo)
		local function show(n: number): string
			return "+" .. UIKit.moneyShort(n)
		end
		money.Text = show(if fresh then 0 else effect.money)
		if not fresh then
			return
		end
		rise(card)
		local mine = page.run()
		task.delay(0.5, function()
			if page.run() ~= mine or not money.Parent then
				return
			end
			UIKit.count(money, 0, effect.money, 1.8, show)
			for i = 1, 6 do
				if page.run() ~= mine then
					return
				end
				Bus.fire("Sound", "coin")
				local window = lights[(i * 5) % #lights + 1]
				if window then
					window.BackgroundColor3 = colors.white
					UIKit.tween(window, 0.4, { BackgroundColor3 = hex("#FFD98A") })
				end
				task.wait(0.3)
			end
			if page.run() == mine then
				UIKit.burst(sum, 46, 43, { count = 22, up = true, speed = 420 })
			end
		end)
	end

	-- A project is accepted ------------------------------------------------------------------------
	local function drawProject(at: Frame, w: number, h: number, effect: Effect)
		local project = Projects.get(effect.project) :: Projects.Project
		local state = Store.get()
		rays(at, w / 2, h / 2, colors.yellow)
		local wide, tall = 820, 500
		local paper = box(at, (w - wide) / 2, (h - tall) / 2, wide, tall, PAPER, {
			r = 10,
			to = hex("#ECE9E1"),
			z = 3,
			name = "Protocol",
		})
		box(paper, 0, 0, wide, 8, colors.red, { r = 4 })
		text(paper, 48, 30, 500, 44, STRINGS.protocol, 38, { bold = true, color = INK })
		text(paper, 48, 72, 500, 26, STRINGS.protocolHint, 20, { color = SOFT })
		local tile = box(paper, wide - 128, 34, 80, 80, INK, { r = 20 })
		icon(tile, project.icon, 40, 40, 44, colors.white)
		for i, row in { { STRINGS.customer, project.customer }, { STRINGS.project, project.name } } do
			local y = 124 + (i - 1) * 46
			text(paper, 48, y, 120, 34, row[1], 20, { color = SOFT })
			text(paper, 170, y, wide - 220, 34, row[2], 25, { bold = true, color = INK })
			box(paper, 48, y + 38, wide - 96, 1, hex("#CFCAC0"))
		end
		text(paper, 48, 224, 400, 24, STRINGS.words, 18, { color = SOFT })
		local quote = text(paper, 48, 250, wide - 96, 74, `"{QUOTES[project.id] or ""}"`, 28, {
			color = hex("#1F3E78"),
			wrap = true,
		})
		quote.Rotation = -0.6
		-- a signature: loops of ink
		local ink = box(paper, 48, 346, 220, 50, INK, { t = 1 })
		for i = 0, 7 do
			box(ink, 14 + i * 21, 20 - (i % 3) * 5, 25, 26 + (i % 2) * 10, INK, {
				c = true,
				t = 1,
				rr = 0.5,
				rot = 24,
				stroke = hex("#1F3E78"),
				sw = 2,
			})
		end
		box(ink, 0, 42, 210, 2, hex("#1F3E78"), { rot = -3 })
		text(paper, 48, 396, 300, 22, STRINGS.signed, 17, { color = SOFT })
		for i = 1, 3 do
			icon(
				paper,
				"star",
				332 + (i - 1) * 50,
				372,
				50,
				if i <= effect.stars then hex("#E09A00") else hex("#CFCAC0")
			)
		end
		local stamp = FullScreen.stamp(paper, wide - 170, 370, 220, 70, STRINGS.accepted, hex("#17794D"), -8)
		if state then
			local done, all = Departments.projects(state, project.tier)
			local words = string.format(STRINGS.progress, Departments.ranks[project.tier + 1], done, all)
			text(paper, 48, 438, 360, 26, words, 20, { bold = true, color = INK })
			for i = 1, all do
				box(
					paper,
					48 + (i - 1) * 60,
					466,
					54,
					8,
					if i <= done then hex("#17794D") else hex("#CFCAC0"),
					{ r = 4 }
				)
			end
		end
		goButton(paper, wide - 48 - 260, 426, 260, STRINGS.go)
		if fresh then
			rise(paper)
			stamp.Visible = false
			task.delay(0.7, function()
				if stamp.Parent then
					stamp.Visible = true
					FullScreen.slam(stamp, function()
						Bus.fire("Sound", "stamp")
						UIKit.shake(paper)
						UIKit.burst(
							paper,
							wide - 170,
							370,
							{ count = 34, colors = PARTY, speed = 460, life = 1.2 }
						)
					end)
				end
			end)
		end
	end

	-- The letter -------------------------------------------------------------------------------------
	local function drawBadge(at: Frame, x: number, y: number, rank: number, day: number): Frame
		local badge =
			box(at, x, y, 240, 316, hex("#FDFDFC"), { r = 18, to = hex("#E3E6EA"), z = 4, name = "Badge" })
		box(badge, 108, -170, 24, 178, colors.red, { to = colors.redDark, z = 0 })
		box(badge, 96, 10, 48, 10, hex("#AEB5BD"), { r = 5 })
		box(badge, 0, 30, 240, 44, colors.red)
		text(badge, 0, 30, 240, 44, STRINGS.company, 27, { heavy = true, align = "center" })
		local photo =
			box(badge, 45, 88, 150, 136, hex("#C9D6E4"), { r = 14, to = hex("#8FA5BD"), clip = true })
		Figure.new(photo, 5, 14, 1, Figure.ranks[rank + 1])
		local role = Departments.ranks[rank + 1]
		text(badge, 6, 230, 228, 38, string.format(STRINGS.badgeRole, role), if #role > 14 then 24 else 32, {
			bold = true,
			color = INK,
			align = "center",
			name = "Role",
		})
		text(
			badge,
			0,
			268,
			240,
			24,
			string.format(STRINGS.badgeNumber, day),
			18,
			{ color = SOFT, align = "center" }
		)
		for i = 0, 25 do
			box(badge, 46 + i * 5.8, 294, if i % 3 == 0 then 4 else 2, 12, INK)
		end
		return badge
	end
	-- The big chair, from the front.
	local function drawChair(at: Frame, x: number, y: number): Frame
		local chair = box(at, x, y, 220, 250, colors.white, { t = 1, z = 3, name = "Chair" })
		local dark, light = hex("#1C1F24"), hex("#434A54")
		box(chair, 44, 0, 132, 150, light, { r = 34, to = dark })
		box(chair, 58, 14, 104, 38, hex("#535B66"), { r = 18, to = hex("#30353C") })
		for i = 0, 2 do
			box(chair, 60, 62 + i * 26, 100, 2, dark, { t = 0.2 })
		end
		for _, side in { -1, 1 } do
			box(chair, 110 + side * 82 - 13, 92, 26, 14, light, { r = 7 })
			box(chair, 110 + side * 80 - 5, 104, 10, 44, hex("#9CA3AC"), { r = 4 })
			box(chair, 110 + side * 46, 226, 96, 9, hex("#9CA3AC"), { c = true, rot = side * 9, r = 4 })
			box(chair, 110 + side * 88, 238, 18, 18, dark, { c = true, rr = 0.5 })
		end
		box(chair, 30, 142, 160, 34, light, { r = 16, to = dark })
		box(chair, 102, 174, 16, 52, hex("#9CA3AC"), { r = 4 })
		box(chair, 110, 238, 18, 18, dark, { c = true, rr = 0.5 })
		return chair
	end

	local function drawLetter(at: Frame, w: number, h: number, effect: Effect)
		local rank = math.clamp(effect.rank, 1, 4)
		local letter = LETTERS[rank]
		local ceo = rank == 4
		local state = Store.get()
		local day = if state then state.day else 1
		rays(at, w / 2 + 290, h / 2 - 30, if ceo then colors.yellow else colors.white)
		local wide = 660
		local tall = math.min(h - 32, 630)
		local left = w / 2 - 580
		local top = (h - tall) / 2
		local sheet = box(at, left, top, wide, tall, colors.white, { t = 1, z = 3, name = "Letter" })
		box(sheet, 8, 10, wide, tall, hex("#D8D4CA"), { r = 6, rot = 1.6 })
		local paper = box(sheet, 0, 0, wide, tall, PAPER, { r = 6, to = hex("#EFECE4"), z = 2 })
		box(paper, 48, 34, 26, 26, colors.red, { r = 5 })
		box(paper, 54, 41, 14, 4, colors.white)
		box(paper, 54, 49, 9, 4, colors.white)
		text(paper, 84, 28, 260, 38, STRINGS.company, 32, { heavy = true, color = INK })
		text(paper, wide - 308, 34, 260, 26, STRINGS.town, 19, { color = SOFT, align = "right" })
		box(paper, 48, 74, wide - 96, 2, colors.red)
		text(paper, 48, 86, 300, 28, STRINGS.subject, 20, { bold = true, color = INK })
		text(paper, 48, 116, 400, 34, letter.dear, 25, { bold = true, color = INK })
		-- the lines share the free height
		local size = if ceo then 22 else 26
		local perLine = (wide - 96) / (size * 0.41)
		local rows: { number } = {}
		local all = 0
		for i, line in letter.lines do
			rows[i] = math.ceil(#line / perLine)
			all += rows[i]
		end
		local space = tall - 156 - 96
		local gap = math.min((space - all * size * 1.22) / #letter.lines, 20)
		local y = 154
		for i, line in letter.lines do
			local high = rows[i] * size * 1.22
			local ps = string.sub(line, 1, 3) == "PS:"
			text(
				paper,
				48,
				y,
				wide - 96,
				high + 8,
				line,
				size,
				{ color = if ps then SOFT else INK, wrap = true }
			)
			y += high + gap
		end
		for i = 0, 8 do
			box(paper, 62 + i * 16, tall - 66 - (i * 7) % 11, 20, 24 + (i % 2) * 10, INK, {
				c = true,
				t = 1,
				rr = 0.5,
				rot = 26,
				stroke = hex("#1F3E78"),
				sw = 2,
			})
		end
		text(paper, 48, tall - 42, 400, 24, STRINGS.from, 17, { color = SOFT })
		local stamp = FullScreen.stamp(paper, wide - 138, tall - 72, 190, 62, STRINGS.stamp, colors.red, -10)

		-- right: the new name tag and what is new
		local rx = w / 2 + 150
		local badgeX = if ceo then rx - 40 else rx + 80
		if ceo then
			local chair = drawChair(at, rx + 206, top + 96)
			if fresh and not UIKit.reducedMotion() then
				local home = chair.Position
				chair.Position = home + UDim2.fromOffset(420, 0)
				task.delay(0.9, function()
					Bus.fire("Sound", "door")
					UIKit.tween(chair, 0.7, { Position = home }, Enum.EasingStyle.Back)
				end)
			end
		end
		local badge = drawBadge(at, badgeX, top + 34, rank, day)
		local newY = top + 372
		text(at, rx, newY, 400, 24, STRINGS.new, 18, { bold = true, color = colors.yellow })
		for i, line in letter.new do
			local row = box(at, rx, newY + 28 + (i - 1) * 44, 420, 38, colors.card, { r = 12, z = 3 })
			icon(row, "arrow", 20, 19, 14, colors.red)
			text(row, 40, 0, 374, 38, line, 19, { bold = true })
		end
		goButton(at, rx, top + tall - 62, 420, if ceo then STRINGS.letterGoCeo else STRINGS.letterGo)
		if not fresh then
			return
		end
		rise(sheet)
		stamp.Visible = false
		local moving = not UIKit.reducedMotion()
		if moving then
			-- the old tag falls, the new one comes down on its ribbon
			local old = drawBadge(at, badgeX, top + 34, rank - 1, day)
			old.ZIndex = 5
			badge.Position = UDim2.fromOffset(badgeX, top - 520)
			task.delay(0.9, function()
				UIKit.tween(old, 0.7, {
					Position = UDim2.fromOffset(badgeX - 40, h + 300),
					Rotation = -24,
				}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			task.delay(1.35, function()
				UIKit.tween(
					badge,
					0.55,
					{ Position = UDim2.fromOffset(badgeX, top + 34) },
					Enum.EasingStyle.Back
				)
			end)
			task.delay(1.75, function()
				if badge.Parent then
					Bus.fire("Sound", "plug")
				end
			end)
		end
		task.delay(if moving then 2 else 0, function()
			if not stamp.Parent then
				return
			end
			stamp.Visible = true
			FullScreen.slam(stamp, function()
				Bus.fire("Sound", "stamp")
				Bus.fire("Sound", "promotion")
				UIKit.shake(sheet)
				UIKit.burst(at, badgeX + 120, top + 180, {
					count = if ceo then 90 else 50,
					colors = PARTY,
					speed = if ceo then 760 else 560,
					life = 1.8,
					size = 10,
				})
				if ceo then
					task.wait(0.5)
					Bus.fire("Sound", "cheer")
				end
			end)
		end)
	end

	page = FullScreen.new("Moments", 55, {
		draw = function(w, h)
			local effect = now
			if not effect then
				return
			elseif effect.type == "WelcomeBack" then
				drawAway(page.holder, w, h, effect)
			elseif effect.type == "ProjectDone" then
				drawProject(page.holder, w, h, effect)
			else
				drawLetter(page.holder, w, h, effect)
			end
			fresh = false
		end,
		key = function(key)
			if key == Enum.KeyCode.E or key == Enum.KeyCode.Return then
				page.close()
			end
		end,
	})
	page.dim.BackgroundTransparency = 0.12

	local working = false
	local function work()
		if working then
			return
		end
		working = true
		task.spawn(function()
			while #queue > 0 do
				-- a screen that hands over to another one is closed for a moment only
				local quiet = 0
				while quiet < QUIET do
					local passed = task.wait()
					local ready = script.Parent:GetAttribute("Ready") == true
					quiet = if ready and not UIKit.isBusy() then quiet + passed else 0
				end
				now = queue[1]
				fresh = true
				if page.open() then
					table.remove(queue, 1)
					Bus.fire("Sound", "done")
					while page.isOpen() do
						task.wait()
					end
				end
			end
			working = false
		end)
	end
	local function take(effects: { Effect })
		for _, effect in effects do
			local isProject = effect.type == "ProjectDone" and effect.project ~= Projects.FINAL
			if isProject or effect.type == "Promoted" or effect.type == "WelcomeBack" then
				table.insert(queue, effect)
			end
		end
		if #queue > 0 then
			work()
		end
	end
	take(Store.early)
	Store.subscribe(function(_, effects)
		take(effects)
	end)
end

return Moments
