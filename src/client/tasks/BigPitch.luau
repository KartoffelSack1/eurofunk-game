--!strict
--[[
The Big Pitch: pick the slide that the people want to see, then say the sentence in its rhythm (Space or click).
Rules: shared/tasks/BigPitchLogic, people and stage: BigPitchThings.
The rhythm runs on os.clock(), not on frames. For the robot: the folder Board has the attributes State (wait, pick,
draw, beat, question), Step, Best, Nobody, Good; the models Card1.., Mark1.. (Phone), Dot1.. and the part Ring.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("BigPitchLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Things = require(script.Parent:WaitForChild("BigPitchThings"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	pick = "Which slide makes most of them happy? Click it.",
	star = "The golden bubble counts double. Crossed out = it bores them.",
	beat = "Now talk. Press Space or click when a word is in the ring.",
	phone = "Somebody's phone rings. Never press on a grey phone.",
	draw = "No projector. Hold the mouse and follow the dots.",
	drawMore = "Go on at the red dot.",
	question = "A question from the audience. What do you say?",
	dead = "The projector is dead. Long live the flip chart!",
	best = { "Everybody wants this!", "Perfect slide!", "They lean forward!", "That is the one!" },
	fine = { "Fine. Some of them like it.", "Okay. One smile is a smile." },
	nobody = "Nobody wanted that one.",
	flawless = { "Perfect rhythm!", "You could sell sand!", "What a voice!" },
	passed = { "Good talk!", "Breathing helped.", "They nod!" },
	lost = "You lost the rhythm.",
	goodAnswer = { "Good answer!", "They write it down!" },
	silly = "Honest. But they wanted the other one.",
	done = "Standing ovation!",
	awake = "Standing ovation! Even the thinking one is awake.",
	misses = { "ähm", "öhm", "...", "also" },
}
local hex = Color3.fromHex
local INK, WHITE, RED, GREEN, YELLOW, GREY =
	hex("#1A1D21"), hex("#FFFFFF"), hex("#E4003B"), hex("#3DD68C"), hex("#FFC83D"), hex("#8A9099")
local NEON = Enum.Material.Neon
local CENTER = Enum.TextXAlignment.Center
local FACING = Things.FACING
local CARD = { y = -5.42, z = 3.6, w = 4.1, h = 2.7 }
local LANE = { y = -5.3, z = 3.5, ring = -6.3, up = 0.1, beat = 2.55 } -- studs per beat
local SCREEN = Vector3.new(0, 4.05, 0.6)

type Card = { mover: BoardKit.Mover, id: number }
type MarkView = {
	mark: Logic.Mark,
	prop: BoardKit.Prop,
	label: TextLabel,
	labelY: number,
	state: string, -- coming, hit, gone
	since: number,
}

local function pick(ctx: TaskCtx.Ctx, list: { string }): string
	return list[ctx.random:NextInteger(1, #list)]
end

local function play(ctx: TaskCtx.Ctx)
	local function rand(): number
		return ctx.random:NextNumber()
	end
	local info = Logic.levels[ctx.level]
	local round = Logic.deal(ctx.level, rand)
	local still = ctx.reducedMotion
	local board = BoardKit.open(ctx, 6.4, 3.6, 2.05)
	ctx.camera(BoardKit.view(board, 0.55, 5.6), 0.6)
	local folder = board.folder
	local stage = Things.stage(board)

	local people: { Things.Person } = {}
	local bubbles: { Things.Bubble } = {}
	local gap = if #round.people == 3 then 5.8 else 4.15
	for i, who in round.people do
		local x = (i - (#round.people + 1) / 2) * gap
		people[i] = Things.person(board, who, x)
		people[i].asleep = who == "sleepy"
		bubbles[i] = Things.bubble(board, x + 0.35, 1.45)
	end
	local zeds: { BasePart } = {}
	for i = 1, 3 do
		local part =
			BoardKit.part(board, "Z", Vector3.new(0.7, 0.8, 0.02), CFrame.new(0, 0, -2), { Transparency = 1 })
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = "Z",
			TextSize = 76,
			TextXAlignment = CENTER,
			heavy = true,
			Parent = BoardKit.screen(part, 70, 80),
		})
		zeds[i] = part
	end

	local clock = 0
	local state = "wait"
	local index = 0
	local step = round.steps[1]
	local mood, moodShown = 0.12, 0
	local cards: { Card } = {}
	local hovered: Card? = nil
	local flying: { BoardKit.Mover } = {}
	local shown = "" -- main picture of the slide on the screen
	local dead = false -- the projector
	local reminder: BoardKit.Mover? = nil -- the chosen slide, small, next to the flip chart
	local chart: BoardKit.Mover? = nil
	local bravo = false
	local told: { [string]: boolean } = {}
	local function set(name: string)
		state = name
		folder:SetAttribute("State", name)
	end
	set("wait")
	local function hint(text: string, key: string): boolean
		if told[key] then
			return false
		end
		told[key] = true
		ctx.status(text)
		return true
	end
	local function spark(x: number, y: number, z: number, how: any)
		local at = BoardKit.toStage(ctx, board, Vector3.new(x, y, z))
		UIKit.burst(ctx.stage, at.X, at.Y, how)
	end
	local parts = 0
	for _, one in round.steps do
		parts += 2 + (if one.question then 1 else 0) + (if one.draw then 1 else 0)
	end
	local partsDone = 0
	local function advance(gain: number)
		partsDone += 1
		mood = math.clamp(mood + gain, 0.05, 1)
		ctx.progress(partsDone / parts)
	end

	-- the screen ---------------------------------------------------------------------------
	local words: TextLabel? = nil
	local spoken: { string } = {}
	local function screenText(text: string, size: number)
		if dead then
			return
		end
		stage.gui:ClearAllChildren()
		UIKit.box(stage.gui, 0, 0, 720, 400, hex("#2A313A"), { to = hex("#12161B") })
		UIKit.box(stage.gui, 0, 0, 720, 10, RED)
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = text,
			TextSize = size,
			TextXAlignment = CENTER,
			heavy = true,
			Parent = stage.gui,
		})
	end
	local function showSlide(slide: Logic.Slide)
		shown = slide.icons[1]
		stage.gui:ClearAllChildren()
		Things.slide(stage.gui, slide.icons, slide.title, 720, 400)
		local flashBox = UIKit.box(stage.gui, 0, 0, 720, 400, WHITE, { z = 8 })
		UIKit.tween(flashBox, 0.35, { BackgroundTransparency = 1 })
	end
	screenText("THE BIG PITCH", 88)

	-- phase A: the slides ------------------------------------------------------------------
	local dealStep: () -> ()
	local startBeat: () -> ()
	local startDraw: () -> ()
	local ask: () -> ()
	local finale: () -> ()

	local function dropCards()
		for _, card in cards do
			card.mover.go(card.mover.x.value, -11, CARD.z, 0.8)
			table.insert(flying, card.mover)
			local model = card.mover.prop.model
			ctx.after(0.6, function()
				model:Destroy()
			end)
		end
		cards = {}
		hovered = nil
	end
	local function makeCard(id: number, x: number, w: number, h: number): (Card, SurfaceGui)
		local prop = BoardKit.prop(board, "Card" .. id)
		prop.add(
			"Shade",
			Vector3.new(w, h, 0.02),
			CFrame.new(0.14, -0.16, -0.14),
			{ Color = Color3.new(0, 0, 0), Transparency = 0.7 }
		)
		prop.add("Rim", Vector3.new(w + 0.16, h + 0.16, 0.08), CFrame.new(0, 0, -0.03), { Color = INK })
		local face = prop.add("Face", Vector3.new(w, h, 0.1), CFrame.new(), { Color = WHITE })
		local mover = BoardKit.mover(prop, x, -11, CARD.z, 1)
		local card = { mover = mover, id = id }
		table.insert(cards, card)
		ctx.after(id * 0.07, function()
			mover.go(x, CARD.y, CARD.z, 1)
			mover.roll.speed = 90
			Bus.fire("Sound", "step")
		end)
		return card, BoardKit.screen(face, math.round(w * 100), math.round(h * 100))
	end
	dealStep = function()
		index += 1
		local old = reminder
		if old then
			reminder = nil
			old.go(-16, 3.2, 1.2, 0.5)
			ctx.after(0.6, function()
				old.prop.model:Destroy()
			end)
		end
		if index > #round.steps then
			finale()
			return
		end
		step = round.steps[index]
		local strip = stage.gui:FindFirstChild("Strip")
		if strip then
			strip:Destroy()
		end
		folder:SetAttribute("Step", index)
		folder:SetAttribute("Best", step.best)
		for i, person in people do
			local wish = step.wishes[i]
			person.mood.goal = if wish.bored then -0.45 else -0.1
			person.asleep = person.who == "sleepy"
			ctx.after(0.1 + i * 0.08, function()
				bubbles[i].show(wish.want, wish.bored, wish.star)
				Bus.fire("Sound", "click")
			end)
		end
		local count = #step.slides
		for i, slide in step.slides do
			if Logic.judge(step, i) == "nobody" then
				folder:SetAttribute("Nobody", i)
			end
			local wide = if count == 3 then 5.1 else 4.45
			local _, gui = makeCard(i, (i - (count + 1) / 2) * wide, CARD.w, CARD.h)
			Things.slide(gui, slide.icons, slide.title, CARD.w * 100, CARD.h * 100)
		end
		ctx.after(if still then 0.2 else 0.7, function()
			set("pick")
			if not (ctx.level > 1 and index == 1 and hint(TEXT.star, "star")) then
				ctx.status(TEXT.pick)
			end
		end)
	end
	local function choose(card: Card)
		set("wait")
		local slide = step.slides[card.id]
		local answer = Logic.judge(step, card.id)
		table.remove(cards, table.find(cards, card) :: number)
		dropCards()
		table.insert(flying, card.mover)
		if dead then
			card.mover.go(0, 3.9, 4, 0.9)
		else
			card.mover.go(SCREEN.X, SCREEN.Y, SCREEN.Z, 1.55)
		end
		Bus.fire("Sound", "upgrade")
		ctx.after(if still then 0.1 else 0.42, function()
			for i, wish in step.wishes do
				local feels = Logic.feels(wish, slide.icons)
				local person = people[i]
				ctx.after(i * 0.05, function()
					bubbles[i].answer(feels)
					person.mood.goal = if feels > 0 then 1 elseif feels < 0 then -1 else -0.25
					person.surprise = if feels > 0 then 0.45 else 0
					if feels > 0 then
						person.asleep = false
						spark(person.x, 0.3, 2.6, {
							count = 9,
							speed = 190,
							life = 0.6,
							size = 7,
							colors = { GREEN, WHITE, YELLOW },
						})
					elseif feels < 0 and person.who == "sleepy" then
						person.asleep = true
					end
				end)
			end
			local fall = if answer == "nobody" then slide else nil
			if answer == "best" then
				ctx.good(pick(ctx, TEXT.best))
				advance(0.15)
			elseif answer == "fine" then
				ctx.good(pick(ctx, TEXT.fine))
				advance(0.06)
			else
				local right = step.slides[step.best]
				ctx.mistake(TEXT.nobody)
				ctx.status(`They wanted "{right.title}". The office manager changes the slide.`)
				advance(-0.1)
			end
			if not dead then
				showSlide(slide)
				card.mover.prop.model:Destroy()
			end
			local pause = if answer == "nobody" then 2 else 1.1
			if fall then
				local right = step.slides[step.best]
				ctx.after(1.1, function()
					if dead then
						shown = right.icons[1]
					else
						showSlide(right)
					end
					Bus.fire("Sound", "beep")
					for i, wish in step.wishes do
						people[i].mood.goal = Logic.feels(wish, right.icons) * 0.6
					end
				end)
			end
			ctx.after(pause, function()
				for _, bubble in bubbles do
					bubble.hide()
				end
				if dead then
					if not fall then
						shown = slide.icons[1]
					end
					card.mover.go(-9.2, 3.2, 1.2, 0.62)
					reminder = card.mover
					startDraw()
				else
					startBeat()
				end
			end)
		end)
	end

	-- the flip chart -----------------------------------------------------------------------
	local dots: { { number } } = {}
	local dotParts: { BasePart } = {}
	local dotsDone = 0
	local lineFrom: Vector2? = nil
	local drawing = false
	local strokes = 0
	local function paperPoint(dot: { number }): Vector2 -- on the paper, studs
		return Vector2.new((dot[1] - 0.5) * (Things.PAPER.X - 0.8), (0.5 - dot[2]) * (Things.PAPER.Y - 0.8))
	end
	local function marker(a: Vector2, b: Vector2, color: Color3, wide: number)
		local way = b - a
		if way.Magnitude < 0.01 or strokes > 500 then
			return
		end
		strokes += 1
		local c = chart :: BoardKit.Mover
		local middle = (a + b) / 2
		c.prop.add(
			"Ink" .. strokes,
			Vector3.new(way.Magnitude + wide * 0.8, wide, 0.04),
			CFrame.new(middle.X, middle.Y, 0.09) * CFrame.Angles(0, 0, math.atan2(way.Y, way.X)),
			{ Color = color }
		)
	end
	local function newSheet(keep: boolean?)
		local c = chart :: BoardKit.Mover
		local old = c.prop.parts.Paper:FindFirstChildOfClass("SurfaceGui")
		if old and not keep then
			old:Destroy()
		end
		for id, part in c.prop.parts do
			if string.sub(id, 1, 3) == "Ink" then
				part.Transparency = 1
			end
		end
		c.awake = true
	end
	startDraw = function()
		newSheet()
		dots = Logic.dots(shown, 0.08)
		dotsDone = 0
		lineFrom = nil
		drawing = false
		local c = chart :: BoardKit.Mover
		for _, part in dotParts do
			part:Destroy()
		end
		dotParts = {}
		for i, dot in dots do
			local at = paperPoint(dot)
			dotParts[i] = BoardKit.part(
				board,
				"Dot" .. i,
				Vector3.new(0.05, 0.13, 0.13),
				CFrame.new(c.x.goal + at.X, c.y.goal + at.Y, c.z.goal + 0.1) * FACING,
				{ Shape = Enum.PartType.Cylinder, Color = GREY }
			)
		end
		set("draw")
		ctx.status(TEXT.draw)
	end
	local function onChart(): Vector2
		local c = chart :: BoardKit.Mover
		return board.hit(c.z.value + 0.1) - Vector2.new(c.x.value, c.y.value)
	end
	local function drawTo(at: Vector2)
		local x = at.X / (Things.PAPER.X - 0.8) + 0.5
		local y = 0.5 - at.Y / (Things.PAPER.Y - 0.8)
		local before = dotsDone
		dotsDone = Logic.trace(dots, dotsDone, x, y, if ctx.tools.MSol then 0.14 else 0.1)
		if dotsDone > before then
			for i = math.max(before, 1), dotsDone do
				dotParts[i].Transparency = 1
				if i < dotsDone then
					marker(paperPoint(dots[i]), paperPoint(dots[i + 1]), INK, 0.17)
				end
			end
			if dotsDone % 4 == 0 then
				Bus.fire("Sound", "step")
			end
		end
		if dotsDone == #dots then
			set("wait")
			drawing = false
			-- the sketch gets its colours
			local paper = (chart :: BoardKit.Mover).prop.parts.Paper
			local gui = BoardKit.screen(paper, 450, 400)
			local cover = UIKit.box(gui, 0, 0, 450, 400, hex("#FDFCF7"), { t = 1 })
			Things.picture(cover, shown, 85, 18, 280)
			words = UIKit.label({
				Position = UDim2.fromOffset(8, 306),
				Size = UDim2.fromOffset(434, 90),
				Text = "",
				TextColor3 = INK,
				TextSize = 40,
				TextXAlignment = CENTER,
				bold = true,
				Parent = cover,
			})
			newSheet(true)
			local easel = chart :: BoardKit.Mover
			easel.size.speed, easel.awake = 2.4, true
			ctx.good("Art! Real art!")
			advance(0.08)
			for _, person in people do
				person.surprise = 0.5
				person.mood.goal = math.max(person.mood.goal, 0.4)
			end
			spark(
				0,
				3.9,
				1.5,
				{ count = 20, speed = 320, life = 0.8, size = 8, colors = { RED, YELLOW, WHITE } }
			)
			ctx.after(0.9, startBeat)
		end
	end
	local function dies()
		set("wait")
		dead = true
		ctx.status(TEXT.dead)
		Bus.fire("Sound", "buzz")
		local cover = UIKit.box(stage.gui, 0, 0, 720, 400, hex("#0B0D10"), { z = 20, t = 1 })
		for i = 1, 5 do
			ctx.after(i * 0.13, function()
				cover.BackgroundTransparency = if i % 2 == 1 then 0 else 0.4
				if i == 5 then
					Bus.fire("Sound", "locked")
				end
			end)
		end
		ctx.after(0.75, function()
			UIKit.label({
				Position = UDim2.fromOffset(14, 15),
				Size = UDim2.fromOffset(110, 90),
				Text = "no\nsignal",
				TextColor3 = GREY,
				TextSize = 40,
				ZIndex = 21,
				Parent = stage.gui,
			})
			for _, light in stage.lights do
				UIKit.tween(light, 0.4, { Brightness = 0.55 })
			end
			for _, person in people do
				person.surprise = 1.2
				person.asleep = false
			end
			chart = Things.flipchart(board)
			local c = chart :: BoardKit.Mover
			c.x.stiff, c.x.damp = 60, 13
			c.roll.stiff = 60
			c.go(0, 3.9, 0.95, 1)
			c.roll.speed = if still then 0 else -60
			Bus.fire("Sound", "swoosh")
		end)
		-- a bit of smoke
		if not still then
			for i = 1, 7 do
				ctx.after(0.3 + i * 0.09, function()
					local puff = BoardKit.part(
						board,
						"Smoke",
						Vector3.new(0.5, 0.5, 0.5),
						CFrame.new(1.8 + i * 0.12, 5.8, 1),
						{
							Shape = Enum.PartType.Ball,
							Color = hex("#B9C0C8"),
							Transparency = 0.45,
						}
					)
					UIKit.tween(puff, 1.1, {
						CFrame = board.at * CFrame.new(1.6 + i * 0.35, 8, 1.4),
						Size = Vector3.new(1.7, 1.7, 1.7),
						Transparency = 1,
					})
					ctx.after(1.2, function()
						puff:Destroy()
					end)
				end)
			end
		end
		ctx.after(1.9, dealStep)
	end

	-- phase B: the rhythm ------------------------------------------------------------------
	local ring: { BasePart } = {}
	local countLabel: TextLabel
	local laneUp = BoardKit.spring(0, 120, 17)
	local views: { MarkView } = {}
	local marksNow: { Logic.Mark } = {}
	local gone: { [number]: boolean } = {}
	local base, finish = 0, 0
	local hits, stumbles, total, lastBeat = 0, 0, 0, -99
	local kick = BoardKit.spring(0, 320, 17)
	local laneProp = BoardKit.prop(board, "Lane")
	do
		laneProp.add("Plate", Vector3.new(21.6, 2.7, 0.14), CFrame.new(0, 0, -0.16), { Color = INK })
		laneProp.add(
			"Top",
			Vector3.new(21.6, 0.07, 0.18),
			CFrame.new(0, 1.35, -0.14),
			{ Color = RED, Material = NEON }
		)
		laneProp.add(
			"Line",
			Vector3.new(19.4, 0.09, 0.05),
			CFrame.new(1, LANE.up, -0.06),
			{ Color = hex("#5C636D") }
		)
		laneProp.add(
			"Zone",
			Vector3.new(info.window * 2 / info.beat * LANE.beat + 0.5, 1.9, 0.03),
			CFrame.new(LANE.ring, LANE.up, -0.07),
			{ Color = hex("#39424D") }
		)
		laneProp.add(
			"Ring",
			Vector3.new(0.06, 0.9, 0.9),
			CFrame.new(LANE.ring, LANE.up, -0.03) * FACING,
			{ Shape = Enum.PartType.Cylinder, Color = hex("#14171B") }
		)
		for i = 1, 16 do
			local a = i / 16 * math.pi * 2
			ring[i] = laneProp.add(
				"Ring" .. i,
				Vector3.new(0.13, 0.27, 0.1),
				CFrame.new(LANE.ring + math.cos(a) * 0.62, LANE.up + math.sin(a) * 0.62, 0)
					* CFrame.Angles(0, 0, a),
				{ Color = WHITE, Material = NEON }
			)
		end
		local keycap =
			laneProp.add("Key", Vector3.new(2.5, 0.95, 0.12), CFrame.new(-9.1, LANE.up, 0), { Color = WHITE })
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = "SPACE",
			TextColor3 = INK,
			TextSize = 74,
			TextXAlignment = CENTER,
			heavy = true,
			Parent = BoardKit.screen(keycap, 250, 95),
		})
		local count = laneProp.add(
			"Count",
			Vector3.new(1.6, 1.6, 0.02),
			CFrame.new(LANE.ring, LANE.up, 0.3),
			{ Transparency = 1 }
		)
		countLabel = UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = "",
			TextColor3 = YELLOW,
			TextSize = 100,
			TextXAlignment = CENTER,
			heavy = true,
			Parent = BoardKit.screen(count, 160, 160),
		})
		laneProp.pose(CFrame.new(0, -11, LANE.z))
	end
	local function wordsOnScreen()
		local label = words
		if label then
			label.Text = table.concat(spoken, " ")
		end
	end
	startBeat = function()
		set("wait")
		local _, marks, long = Logic.sentence(ctx.level, shown, rand)
		marksNow = marks
		laneUp.goal = 1
		hits, stumbles, total, lastBeat = 0, 0, 0, -99
		gone, views, spoken = {}, {}, {}
		local lastTime, lowWord = -9, false
		for i, mark in marks do
			local prop = BoardKit.prop(board, "Mark" .. i)
			local round_ =
				{ Shape = Enum.PartType.Cylinder, Color = if mark.phone then hex("#5C636D") else WHITE }
			prop.add(
				"Rim",
				Vector3.new(0.08, 0.98, 0.98),
				CFrame.new(0, 0, -0.02) * FACING,
				{ Shape = Enum.PartType.Cylinder, Color = INK }
			)
			prop.add("Disc", Vector3.new(0.12, 0.86, 0.86), CFrame.new() * FACING, round_)
			-- quick words change between below and above
			lowWord = if mark.time - lastTime < info.beat * 0.8 then not lowWord else true
			if not mark.phone then
				lastTime = mark.time
			end
			local labelY = if lowWord then -0.84 else 0.8
			local text = prop.add(
				"Word",
				Vector3.new(2.9, 0.7, 0.02),
				CFrame.new(0, labelY, 0.08),
				{ Transparency = 1 }
			)
			local label = UIKit.label({
				Size = UDim2.fromScale(1, 1),
				Text = mark.word,
				TextSize = 66,
				TextWrapped = false,
				TextXAlignment = CENTER,
				bold = true,
				Parent = BoardKit.screen(text, 290, 70),
			})
			if mark.phone then
				prop.add("PhoneBody", Vector3.new(0.36, 0.6, 0.06), CFrame.new(0, 0, 0.09), { Color = INK })
				prop.add(
					"PhoneGlass",
					Vector3.new(0.28, 0.42, 0.06),
					CFrame.new(0, 0.02, 0.11),
					{ Color = hex("#7CC4FF"), Material = NEON }
				)
			else
				total += 1
				prop.add(
					"Dot",
					Vector3.new(0.14, 0.42, 0.42),
					CFrame.new(0, 0, 0.02) * FACING,
					{ Shape = Enum.PartType.Cylinder, Color = RED }
				)
			end
			prop.model:SetAttribute("Phone", mark.phone)
			prop.pose(CFrame.new(30, LANE.y, LANE.z))
			views[i] =
				{ mark = mark, prop = prop, label = label, labelY = labelY, state = "coming", since = 0 }
		end
		-- the sentence appears word by word: on the slide, or below the drawing
		if not dead then
			local strip = UIKit.box(stage.gui, 0, 292, 720, 108, INK, { z = 9, name = "Strip" })
			words = UIKit.label({
				Position = UDim2.fromOffset(12, 0),
				Size = UDim2.fromOffset(696, 108),
				Text = "",
				TextSize = 52,
				TextXAlignment = CENTER,
				bold = true,
				ZIndex = 10,
				Parent = strip,
			})
		end
		base = os.clock() + Logic.LEAD * info.beat + 0.25
		finish = long
		set("beat")
		if not ((ctx.level == 3 and hint(TEXT.phone, "phone")) or hint(TEXT.beat, "beat")) then
			ctx.status("Your talk. Stay on the beat.")
		end
	end
	local function strike()
		if state ~= "beat" then
			return
		end
		local now = os.clock() - base
		if now < -info.beat * 0.6 then
			return -- clapping along before the start is fine
		end
		kick.speed = 9
		local id, off = Logic.press(marksNow, gone, now, info.window)
		if id then
			local view = views[id]
			gone[id] = true
			view.since = clock
			if view.mark.phone then
				view.state = "gone"
				stumbles += 1
				table.insert(spoken, "hello?")
				Bus.fire("Sound", "phone")
			else
				view.state = "hit"
				hits += 1
				table.insert(spoken, view.mark.word)
				local sharp = off < info.window * 0.45
				Bus.fire("Sound", if sharp then "coin" else "click")
				spark(LANE.ring, LANE.y + LANE.up, LANE.z, {
					count = if sharp then 12 else 6,
					speed = if sharp then 260 else 170,
					life = 0.4,
					size = 6,
					colors = if sharp then { YELLOW, WHITE } else { GREEN, WHITE },
				})
				for _, person in people do
					person.mood.goal = math.min(person.mood.goal + 0.12, 1)
				end
			end
			wordsOnScreen()
		else
			stumbles += 1
			Bus.fire("Sound", "locked")
		end
	end
	local function endBeat()
		set("wait")
		laneUp.goal = 0
		countLabel.Text = ""
		for _, view in views do
			local model = view.prop.model
			ctx.after(0.3, function()
				model:Destroy()
			end)
		end
		if Logic.passed(total, hits, stumbles) then
			local flawless = hits == total and stumbles == 0
			ctx.good(
				if flawless then pick(ctx, TEXT.flawless) else `{hits} of {total}. {pick(ctx, TEXT.passed)}`
			)
			advance(if flawless then 0.12 else 0.09)
			for _, person in people do
				person.mood.goal = if flawless then 1 else 0.6
				person.clap = if flawless then 11 else 0
			end
			if flawless then
				spark(
					0,
					1.4,
					2.4,
					{ count = 24, speed = 360, life = 0.8, up = true, colors = { RED, YELLOW, WHITE } }
				)
			end
		else
			ctx.mistake(TEXT.lost)
			ctx.status(`Only {hits} of {total} words. Follow the ring, not the keyboard.`)
			advance(-0.08)
			for _, person in people do
				person.mood.goal = -0.8
			end
		end
		ctx.after(if still then 0.6 else 1.1, function()
			for _, person in people do
				person.clap = 0
			end
			if step.question then
				ask()
			elseif info.dies == index then
				dies()
			else
				dealStep()
			end
		end)
	end

	-- a question from the audience ----------------------------------------------------------
	local speech: BoardKit.Mover? = nil
	local asker: Things.Person? = nil
	ask = function()
		local question = Logic.questions[step.question :: number]
		local who = table.find(round.people, question.who) :: number
		local person = people[who]
		asker = person
		person.stand.goal = 0.7
		person.asleep = false
		person.surprise = 0.6
		person.mood.goal = 0.1
		local prop = BoardKit.prop(board, "Speech")
		local w = 7.6
		prop.add("Rim", Vector3.new(w + 0.2, 1.65, 0.1), CFrame.new(0, 0, -0.06), { Color = RED })
		local face = prop.add("Face", Vector3.new(w, 1.45, 0.12), CFrame.new(), { Color = WHITE })
		local tipX = math.clamp(person.x, -7, 7)
		prop.add(
			"Tip",
			Vector3.new(0.6, 0.6, 0.1),
			CFrame.new(person.x - tipX, -0.75, -0.04) * CFrame.Angles(0, 0, math.pi / 4),
			{ Color = WHITE }
		)
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = question.ask,
			TextColor3 = INK,
			TextSize = 74,
			TextXAlignment = CENTER,
			TextWrapped = false,
			heavy = true,
			Parent = BoardKit.screen(face, 760, 145),
		})
		local mover = BoardKit.mover(prop, tipX, 2, 2.4, 0.05)
		mover.go(tipX, 2.35, 2.4, 1)
		speech = mover
		table.insert(flying, mover)
		Bus.fire("Sound", "phone")
		for i, text in
			if step.flip then { question.silly, question.good } else { question.good, question.silly }
		do
			local _, gui = makeCard(i, (i - 1.5) * 9.4, 8.8, 1.9)
			UIKit.box(gui, 0, 0, 880, 190, hex("#F4F6F9"))
			UIKit.box(gui, 0, 0, 16, 190, RED)
			UIKit.label({
				Position = UDim2.fromOffset(34, 0),
				Size = UDim2.fromOffset(832, 190),
				Text = text,
				TextColor3 = INK,
				TextSize = 70,
				TextXAlignment = CENTER,
				bold = true,
				Parent = gui,
			})
		end
		folder:SetAttribute("Good", if step.flip then 2 else 1)
		ctx.status(TEXT.question)
		ctx.after(0.5, function()
			set("question")
		end)
	end
	local function reply(card: Card)
		set("wait")
		local good = card.id == (if step.flip then 2 else 1)
		local person = asker :: Things.Person
		card.mover.z.speed = 14
		if good then
			ctx.good(pick(ctx, TEXT.goodAnswer))
			advance(0.12)
			for _, other in people do
				other.mood.goal = 0.8
			end
			person.mood.goal, person.clap = 1, 10
			spark(
				person.x,
				1,
				2.6,
				{ count = 18, speed = 280, life = 0.7, colors = { GREEN, WHITE, YELLOW } }
			)
		else
			-- no mistake: a silly answer only costs a bit of mood
			ctx.status(TEXT.silly)
			Bus.fire("Sound", "locked")
			advance(-0.06)
			for _, other in people do
				other.mood.goal = -0.4
				other.surprise = 0.7
			end
		end
		ctx.after(1.1, function()
			person.stand.goal, person.clap = 0, 0
			local bubble = speech
			if bubble then
				bubble.go(bubble.x.value, 1, 1.8, 0.01)
				ctx.after(0.5, function()
					bubble.prop.model:Destroy()
				end)
			end
			dropCards()
			ctx.after(0.3, dealStep)
		end)
	end

	-- input --------------------------------------------------------------------------------
	local function cardUnderMouse(): Card?
		for _, card in cards do
			local face = card.mover.prop.parts.Face
			local at = board.hit(card.mover.z.value)
			if
				math.abs(at.X - card.mover.x.value) < face.Size.X / 2
				and math.abs(at.Y - card.mover.y.goal) < face.Size.Y / 2 + 0.3
			then
				return card
			end
		end
		return nil
	end
	local function take(card: Card?)
		if card and state == "pick" then
			choose(card)
		elseif card and state == "question" then
			reply(card)
		end
	end
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if state == "beat" then
				strike()
			elseif state == "draw" then
				drawing = true
				lineFrom = nil
			else
				take(cardUnderMouse())
			end
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 and drawing then
			drawing = false
			if state == "draw" then
				ctx.status(TEXT.drawMore)
			end
		end
	end)
	ctx.key(Enum.KeyCode.Space, strike)
	for i, code in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four } do
		ctx.key(code, function()
			for _, card in cards do
				if card.id == i then
					take(card)
					break
				end
			end
		end)
	end

	-- every frame ---------------------------------------------------------------------------
	local confetti: { { part: BasePart, x: number, y: number, z: number, speed: number, spin: number } } = {}
	ctx.every(function(delta: number)
		clock += delta
		local mouse = board.hit(2.5)
		-- rhythm
		local nod = 0
		if state == "beat" then
			if delta > 0.25 then
				base += delta - 0.05 -- the computer slept, not the player
			end
			local now = os.clock() - base
			local beats = now / info.beat
			local whole = math.floor(beats + 0.001)
			nod = math.max(0, 1 - (beats - math.floor(beats)) * 3)
			if whole ~= lastBeat then
				lastBeat = whole
				kick.speed += 4.5
				Bus.fire("Sound", "step") -- a soft metronome
				countLabel.Text = if whole < 0 and whole >= -3 then tostring(-whole) else ""
			end
			for i, view in views do
				local x = LANE.ring + (view.mark.time - now) / info.beat * LANE.beat
				if view.state == "coming" then
					if now > view.mark.time + info.window then
						gone[i] = true
						view.state, view.since = "gone", clock
						if not view.mark.phone then
							table.insert(spoken, TEXT.misses[(i - 1) % #TEXT.misses + 1])
							wordsOnScreen()
						end
					end
					local shake = if view.mark.phone and not still then math.sin(clock * 38) * 0.16 else 0
					local near = math.clamp(1 - math.abs(view.mark.time - now) / info.beat, 0, 1)
					local visible = x < 10.4
					view.prop.pose(
						CFrame.new(if visible then x else 30, LANE.y + LANE.up, LANE.z + 0.1)
							* CFrame.Angles(0, 0, shake),
						1 + near * 0.12
					)
				else
					local t = clock - view.since
					if view.state == "hit" then
						view.prop.pose(
							CFrame.new(LANE.ring, LANE.y + LANE.up + t * 9, LANE.z + 0.3),
							math.max(1.2 - t * 3.4, 0.01)
						)
					else
						view.label.TextColor3 = GREY
						view.prop.parts.Disc.Color = hex("#5C636D")
						view.prop.pose(
							CFrame.new(x, LANE.y + LANE.up - t * t * 8, LANE.z),
							math.max(1 - t * 2, 0.01)
						)
					end
				end
			end
			if now > finish + info.window then
				endBeat()
			end
		else
			for _, view in views do
				if view.state ~= "coming" and view.prop.model.Parent then
					view.prop.pose(CFrame.new(30, LANE.y, LANE.z))
				end
			end
		end
		if
			math.abs(laneUp.goal - laneUp.value) > 0.001
			or math.abs(kick.speed) > 0.01
			or math.abs(kick.value) > 0.001
		then
			BoardKit.step(laneUp, delta)
			BoardKit.step(kick, delta)
			local k = if still then 0 else kick.value
			for i, bit in ring do
				local a = i / 16 * math.pi * 2
				local r = 0.62 + k * 0.6
				laneProp.move(
					"Ring" .. i,
					CFrame.new(LANE.ring + math.cos(a) * r, LANE.up + math.sin(a) * r, 0)
						* CFrame.Angles(0, 0, a)
				)
				bit.Color = if k > 0.06 then YELLOW else WHITE
			end
			laneProp.pose(CFrame.new(0, -11 + (LANE.y + 11) * math.min(laneUp.value, 1.05), LANE.z))
		end
		-- cards
		if state == "pick" or state == "question" then
			local now = cardUnderMouse()
			if now ~= hovered then
				hovered = now
				if now then
					Bus.fire("Sound", "click")
				end
			end
		end
		for _, card in cards do
			local m = card.mover
			local up = card == hovered and (state == "pick" or state == "question")
			if m.y.goal > -10 then
				m.y.goal = CARD.y + (if up then 0.3 else 0)
				m.z.goal = CARD.z + (if up then 0.3 else 0)
				m.size.goal = if up then 1.05 else 1
				m.yaw.goal = if up and not still then math.clamp((mouse.X - m.x.value) * 5, -9, 9) else 0
				m.awake = true
			end
			m.prop.parts.Rim.Color = if up then RED else INK
			m.update(delta, still)
		end
		for _, m in flying do
			if m.prop.model.Parent then
				m.update(delta, still)
			end
		end
		-- drawing
		if chart then
			chart.update(delta, still)
			if state == "draw" then
				local at = onChart()
				if drawing then
					local from = lineFrom or at
					local steps = math.clamp(math.ceil((at - from).Magnitude / 0.12), 1, 60)
					for i = 1, steps do
						if state == "draw" then
							drawTo(from:Lerp(at, i / steps))
						end
					end
					lineFrom = at
				end
				local nextDot = dotParts[dotsDone + 1]
				for i = dotsDone + 1, #dotParts do
					local part = dotParts[i]
					local first = part == nextDot
					local size = if first
						then 0.36 + 0.08 * math.sin(clock * 9)
						elseif i <= dotsDone + 4 then 0.2
						else 0.13
					part.Size = Vector3.new(0.05, size, size)
					part.Color = if first then RED else GREY
				end
			end
		end
		-- people
		for i, person in people do
			person.look = if state == "pick" and hovered
				then Vector2.new(hovered.mover.x.value, CARD.y)
				elseif state == "draw" then Vector2.new(0, 4)
				else mouse
			person.step(delta, clock, nod, still)
			bubbles[i].mover.update(delta, still)
			if person.who == "sleepy" then
				for k, part in zeds do
					local t = (clock * 0.45 + k / 3) % 1
					local on = person.asleep and (state ~= "wait" or t > 0.1)
					local gui = part:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui
					gui.Enabled = on
					part.CFrame = board.at * CFrame.new(person.x - 1.2 - t * 0.7, -0.4 + t * 1.5, 2.7)
				end
			end
		end
		moodShown += (mood - moodShown) * math.min(delta * 3, 1)
		stage.mood(if bravo then math.min(moodShown + 0.4, 1) else moodShown, if still then 0 else clock)
		for _, bit in confetti do
			bit.y -= bit.speed * delta
			if bit.y < -6.6 then
				bit.y += 13.5
			end
			bit.part.CFrame = board.at
				* CFrame.new(bit.x + math.sin(clock * 2 + bit.spin) * 0.5, bit.y, bit.z)
				* CFrame.Angles(clock * bit.spin, clock * 2.2, bit.spin)
		end
		if bravo and not still then
			for i, glass in stage.spots do
				glass.Color = ({ RED, WHITE, YELLOW, WHITE })[(math.floor(clock * 6) + i) % 4 + 1]
			end
		end
	end)

	-- standing ovation ------------------------------------------------------------------------
	finale = function()
		set("wait")
		bravo = true
		mood = 1
		ctx.status(if table.find(round.people, "sleepy") then TEXT.awake else TEXT.done)
		Bus.fire("Sound", "promotion")
		for i, person in people do
			local sleeper = person.who == "sleepy"
			ctx.after((i - 1) * 0.12, function()
				person.asleep = false
				person.stand.goal = if sleeper then 1.35 else 1
				person.mood.goal = 1
				person.clap = if sleeper then 26 else 15 + i
				person.surprise = 0.4
				Bus.fire("Sound", if i % 2 == 0 then "step" else "coin")
			end)
		end
		for _, light in stage.lights do
			UIKit.tween(light, 0.4, { Brightness = 1.5 })
		end
		if chart then
			newSheet()
			chart.go(0, 3.9, 0.95, 1)
			chart.size.speed = 3
			local paper = chart.prop.parts.Paper
			UIKit.label({
				Size = UDim2.fromScale(1, 1),
				Text = "BRAVO!",
				TextColor3 = RED,
				TextSize = 100,
				TextXAlignment = CENTER,
				heavy = true,
				Parent = BoardKit.screen(paper, 340, 300),
			})
		else
			screenText("BRAVO!", 100)
		end
		if not still then
			for i = 1, 90 do
				local size = 0.16 + ctx.random:NextNumber() * 0.16
				confetti[i] = {
					part = BoardKit.part(
						board,
						"Confetti",
						Vector3.new(size, size * 0.6, 0.03),
						CFrame.new(0, 20, 0),
						{
							Color = ({ RED, WHITE, GREY, RED, hex("#C9CED6") })[i % 5 + 1],
							Material = if i % 4 == 0 then NEON else Enum.Material.SmoothPlastic,
						}
					),
					x = (ctx.random:NextNumber() - 0.5) * 21,
					y = 6.6 + ctx.random:NextNumber() * 7,
					z = 1 + ctx.random:NextNumber() * 4,
					speed = 4.5 + ctx.random:NextNumber() * 3.5,
					spin = (ctx.random:NextNumber() - 0.5) * 9,
				}
			end
		end
		for i = 0, 2 do
			ctx.after(0.25 + i * 0.55, function()
				Bus.fire("Sound", "cheer")
				spark((i - 1) * 6, 0, 3, {
					count = 26,
					speed = 480,
					life = 1.1,
					size = 9,
					up = true,
					colors = { RED, WHITE, GREY },
				})
			end)
		end
		ctx.after(2.6, ctx.finish)
	end

	ctx.progress(0)
	ctx.after(0.5, dealStep)
end

return { play = play }
