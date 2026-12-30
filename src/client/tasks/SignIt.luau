--!strict
--[[
Sign It: papers come from the pile, the player signs them for OUT or feeds them to the shredder.
Rules: shared/tasks/SignItLogic, the things on the desk: SignItThings. Seen from above, the Board is the desk.
For the robot: the folder Board carries the attributes State, Paper, Answer, Signed, Page2, Small, Wind, Pinned.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("SignItLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Things = require(script.Parent:WaitForChild("SignItThings"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = "Fits all rules? Sign on the line, then drag it to OUT. If not: shredder.",
	next = "Sign it or shred it. %d to go.",
	last = "The last paper. The desk can feel it.",
	signed = "Signed. Now drag it to OUT.",
	more = "A bit more ink. That could be a fly.",
	unsigned = "OUT takes only signed papers. Draw on the line first.",
	change = "New rules! The old note does not count any more.",
	page = "This one has a second page. Hold the yellow tab to look under it.",
	small = "A little star! Drag the reading glass to the small print.",
	wind = "Somebody opened the window. Put the cup on the paper!",
	flown = "Gone. The porter brings it back.",
	held = "The cup holds it. Good cup.",
	copy = "Copies of signed papers go into the shredder. So remember the titles.",
	click = "Click to go on",
	form = "The refund form is back. It has stamped itself.",
	good = {
		"What a signature!",
		"Very official.",
		"The pen likes you.",
		"One paper less in the world.",
		"Nice swoosh.",
	},
	eaten = { "Crunch.", "Delicious.", "He wants more.", "A bit dry. Very good.", "Nom." },
	formEaten = { "See you next time.", "It will come back.", "It tasted of hope." },
	fast = "Fast and right!",
	done = "The desk is empty. Nobody has ever seen this before.",
}
local hex = Color3.fromHex
local PAPER, PINK, COPY, NOTE = hex("#FCFAF4"), hex("#F9A8C6"), hex("#DDE0E4"), hex("#FFDF5C")
local INKBLUE, INK, RED, MUTED = hex("#1B3FA8"), hex("#1A1D21"), hex("#E4003B"), hex("#6B7079")
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local W, H, BANDS = 6.6, 8.4, 10
local HOME = Vector3.new(0, -1.35, 0.35)
local PILE = Vector3.new(-8.2, -3.35, 0.4)
local OUT = Vector3.new(7.95, 2.95, 0.2)
local SHRED = Vector2.new(7.95, -3.6)
local NOTE_AT = Vector3.new(-7.9, 2.95, 0.16)
local CUP, LENS, PEN =
	Vector3.new(-5.15, -4.95, 0), Vector3.new(-7.7, -0.45, 0.35), Vector3.new(4.72, -3.4, 0.2)
local LENS_SMALL = 0.7
local SMALL_Y = 804 -- of the small print on the canvas
-- the field for the signature, studs from the middle of the paper
local SIGN = { left = -3, right = 1.05, top = -1.75, bottom = -3.72 }

local function pick(ctx: TaskCtx.Ctx, list: { string }): string
	return list[ctx.random:NextInteger(1, #list)]
end

local function frontPage(paper: Logic.Paper, tone: Color3): { Things.Item }
	local list: { Things.Item } = {}
	Things.box(list, 0, 0, 660, 12, RED)
	if paper.copyOf then
		for _, x in { 96, 402, 575 } do
			Things.box(list, x, 0, 5, 840, hex("#9BA1A9"), { t = 0.45 })
		end
	end
	Things.text(
		list,
		34,
		26,
		596,
		134,
		paper.title,
		68,
		{ heavy = true, TextYAlignment = Enum.TextYAlignment.Center }
	)
	Things.text(list, 34, 162, 600, 46, paper.joke, 42, { TextColor3 = MUTED })
	Things.box(list, 34, 214, 592, 4, tone:Lerp(INK, 0.3))
	for i, row in paper.rows do
		local y = 230 + (i - 1) * 90
		local away = row.kind == paper.page2
		if i % 2 == 0 then
			Things.box(list, 24, y, 612, 86, tone:Lerp(INK, 0.06), { r = 10 })
		end
		Things.picture(list, row.icon, 40, y + 7, 72)
		local text = if away
			then "see page 2"
			else row.text .. (if row.kind == paper.smallKind then " *" else "")
		Things.text(list, 134, y, 500, 86, text, if #text > 18 then 58 else 70, {
			bold = true,
			TextColor3 = if away then MUTED else INK,
			TextWrapped = false,
		})
	end
	Things.box(list, 40, 768, 400, 5, INK)
	Things.text(list, 40, 706, 60, 60, "x", 60, { bold = true, TextColor3 = RED })
	if paper.small then
		Things.text(
			list,
			40,
			SMALL_Y - 13,
			560,
			26,
			paper.small,
			17,
			{ TextWrapped = false, TextColor3 = MUTED }
		)
	end
	return list
end
local function secondPage(paper: Logic.Paper, tone: Color3): { Things.Item }
	local list: { Things.Item } = {}
	for _, row in paper.rows do
		if row.kind == paper.page2 then
			Things.box(list, 40, 512, 580, 200, tone, { r = 16, stroke = RED, sw = 6 })
			Things.picture(list, row.icon, 60, 562, 100)
			local text = row.text .. (if row.kind == paper.smallKind then " *" else "")
			Things.text(list, 180, 512, 430, 200, text, 80, { bold = true })
		end
	end
	Things.text(list, 40, 745, 580, 60, "page 2 of 2", 46, { TextColor3 = MUTED })
	return list
end
local function noteItems(rules: { Logic.Rule }): { Things.Item }
	local list: { Things.Item } = {}
	Things.text(
		list,
		0,
		14,
		500,
		60,
		"RULES OF TODAY",
		56,
		{ heavy = true, TextXAlignment = Enum.TextXAlignment.Center }
	)
	Things.box(list, 60, 76, 380, 6, RED, { r = 3 })
	local tall = if #rules == 2 then 190 else 136
	for i, rule in rules do
		local y = 92 + (i - 1) * tall
		if i > 1 then
			Things.box(list, 30, y, 440, 3, hex("#D9B22E"))
		end
		Things.picture(list, rule.icon, 24, y + tall / 2 - 48, 96)
		Things.text(list, 140, y, 350, tall, rule.text, if #rules == 2 then 66 else 62, { bold = true })
	end
	return list
end

-- a scribble for the helper of the player, points 0..1
local function scribble(random: Random): { Vector2 }
	local points = {}
	local waves = 3 + random:NextNumber() * 2
	for i = 0, 44 do
		local t = i / 44
		table.insert(
			points,
			Vector2.new(
				t * 0.85 + 0.05 * math.sin(t * waves * 13),
				0.5 + 0.42 * (1 - t * 0.7) * math.sin(t * waves * 6.28)
			)
		)
	end
	return points
end

local function play(ctx: TaskCtx.Ctx)
	local round = Logic.deal(ctx.level, function()
		return ctx.random:NextNumber()
	end)
	local gloves = ctx.tools.MSol == true
	local still = ctx.reducedMotion
	local board = BoardKit.open(ctx, 6, 3.4, 2)
	ctx.camera(BoardKit.view(board, 1.55, 4.75), 0.6)
	local folder = board.folder
	local clock = 0
	local desk = Things.desk(board, ctx.random)
	local audit = if ctx.level == 3 then Things.auditor(board) else nil
	if not audit then
		Things.decor(board)
	end
	local rim = Things.tray(board, OUT.X, OUT.Y, 4.9, 5.1, "OUT")
	local shredder = Things.shredder(board, SHRED.X, SHRED.Y, ctx.random)
	local cup = BoardKit.mover(Things.cup(board), CUP.X, CUP.Y, CUP.Z)
	local lensProp, lensText = Things.lens(board)
	local lens = BoardKit.mover(lensProp, LENS.X, LENS.Y, LENS.Z, LENS_SMALL)
	if ctx.level < 3 then
		lensProp.model:Destroy()
	end
	local penProp = Things.pen(board)
	local pen = BoardKit.mover(penProp, PEN.X, PEN.Y, PEN.Z)
	for _, spring in { pen.x, pen.y } do
		spring.stiff, spring.damp = 900, 48
	end
	-- the pile
	BoardKit.part(board, "PileTray", Vector3.new(4, 4.9, 0.08), CFrame.new(PILE.X, PILE.Y, 0.05), {
		Color = hex("#343B44"),
		Material = METAL,
	})
	local pile: { BasePart } = {}
	for i = 1, #round.papers do
		pile[i] = BoardKit.part(
			board,
			"Pile",
			Vector3.new(W * 0.5, H * 0.5, 0.045),
			CFrame.new(PILE.X, PILE.Y, 0.1 + (#round.papers - i) * 0.05)
				* CFrame.Angles(0, 0, (ctx.random:NextNumber() - 0.5) * 0.2),
			{ Color = PAPER:Lerp(INK, if i % 2 == 0 then 0.07 else 0.02) }
		)
	end

	-- one paper at a time -------------------------------------------------------------------
	local index = 0
	local noteNumber = 0
	local paper: Logic.Paper = round.papers[1]
	local sheet: Things.Sheet? = nil
	local state = "wait" -- wait, home, explain, done
	local since = 0
	local note: Things.Sheet? = nil
	local noteSign: BasePart? = nil
	local done: { Things.Sheet } = {} -- in OUT
	local leaving: { Things.Sheet } = {} -- on the way into the shredder or off the desk
	local originals: { [number]: Things.Sheet } = {}
	local drag: string? = nil
	local grab = Vector2.zero
	local last = Vector2.zero
	local ink, inkLeft, inkRight = 0, math.huge, -math.huge
	local strokes = 0
	local inkAt: Vector2? = nil
	local signed, pinned, lensOn = false, false, false
	local gust = 0 -- speed of the wind on the paper
	local windIn = 0
	local lifted = 0 -- seconds the front page stays up
	local pressed = 0
	local tab: BasePart? = nil
	local target: string? = nil
	local marks: { BasePart } = {}
	local explainLeft = 0
	local angry = 0
	local told: { [string]: boolean } = {}
	local planes: { any } = {}
	local streaks: { { part: BasePart, x: number, y: number, speed: number } } = {}
	local shine = 0
	local finishing = false

	local function set(name: string)
		state = name
		folder:SetAttribute("State", name)
	end
	set("wait")
	local function spark(x: number, y: number, how: any)
		local at = BoardKit.toStage(ctx, board, Vector3.new(x, y, 1))
		UIKit.burst(ctx.stage, at.X, at.Y, how)
	end
	local function goHome()
		local s = sheet :: Things.Sheet
		s.x.goal, s.y.goal, s.z.goal = HOME.X, HOME.Y, HOME.Z
		s.size.goal, s.roll.goal, s.pitch.goal, s.yaw.goal, s.bend.goal = 1, 0, 0, 0, 0
		s.grab = 0.5
		s.rest = 0.22
	end
	local function cupHome()
		if pinned then
			pinned = false
			folder:SetAttribute("Pinned", false)
		end
		cup.go(CUP.X, CUP.Y, CUP.Z, 1)
	end
	local function lensHome()
		lensOn = false
		lensText.Text = ""
		if ctx.level == 3 then
			lens.go(LENS.X, LENS.Y, LENS.Z, LENS_SMALL)
		end
	end
	local function lensOver()
		lensOn = true
		lensText.Text = paper.small or ""
		local s = sheet :: Things.Sheet
		lens.go(s.x.value - 0.1, s.y.value + H / 2 - SMALL_Y / 100 + 0.32, 1, 1)
		Bus.fire("Sound", "beep")
	end
	local function hint(text: string, key: string)
		if not told[key] then
			told[key] = true
			ctx.status(text)
			return true
		end
		return false
	end

	-- the note
	local function showNote(number: number)
		local rules = round.notes[number]
		local old = note
		if old then
			old.x.goal, old.y.goal, old.z.goal = -17, 5, 6
			old.roll.goal, old.pitch.goal = -60, 40
			table.insert(leaving, old)
			ctx.after(0.9, old.destroy)
		end
		local new = Things.sheet(board, "Note", 5, 5.2, 6, NOTE, 1)
		new.items(1, noteItems(rules))
		new.rest = 0.5
		local steps = if still then { new.x, new.y, new.z, new.roll } else {}
		for i, spring in { new.x, new.y, new.z, new.roll } do
			BoardKit.set(spring, ({ NOTE_AT.X, 12, 4, 25 })[i])
			spring.goal = ({ NOTE_AT.X, NOTE_AT.Y, NOTE_AT.Z, 1.5 })[i]
			if steps[i] then
				BoardKit.set(spring, spring.goal)
			end
		end
		note = new
		noteNumber = number
		ctx.after(0.35, function()
			Bus.fire("Sound", "locked")
		end)
		if old then
			-- only the new line gets the sign
			for i, rule in rules do
				if round.notes[number - 1][i] ~= rule then
					local tall = if #rules == 2 then 1.9 else 1.36
					local at = 5.2 / 2 - 0.92 - (i - 0.5) * tall
					local sign = new.stick(
						"New",
						1.85,
						at + tall / 2 - 0.12,
						Vector3.new(1.35, 0.56, 0.06),
						-5,
						{ Color = RED }
					)
					UIKit.label({
						Size = UDim2.fromScale(1, 1),
						Text = "NEW",
						TextSize = 52,
						TextXAlignment = Enum.TextXAlignment.Center,
						heavy = true,
						Parent = BoardKit.screen(sign, 135, 56),
					})
					noteSign = sign
				end
			end
			Bus.fire("Sound", "phone")
		end
	end
	-- a red frame around a line of the note
	local function frame(s: Things.Sheet, x: number, y: number, w: number, h: number, color: Color3)
		for _, bar in
			{
				{ 0, h / 2, w, 0.1 },
				{ 0, -h / 2, w, 0.1 },
				{ -w / 2, 0, 0.1, h + 0.1 },
				{ w / 2, 0, 0.1, h + 0.1 },
			}
		do
			table.insert(
				marks,
				s.stick(
					"Mark",
					x + bar[1],
					y + bar[2],
					Vector3.new(bar[3], bar[4], 0.05),
					0,
					{ Color = color, Material = NEON }
				)
			)
		end
	end
	local function clearMarks()
		for _, s in { sheet, note } do
			for _, part in marks do
				if part.Parent == (s :: Things.Sheet).model then
					(s :: Things.Sheet).unstick(part)
				end
			end
		end
		marks = {}
	end

	local function stamp(
		s: Things.Sheet,
		id: string,
		text: string,
		x: number,
		y: number,
		w: number,
		h: number,
		turn: number,
		color: Color3,
		size: number
	): BasePart
		local part = s.stick(id, x, y, Vector3.new(w, h, 0.02), turn, { Transparency = 1 })
		local gui = BoardKit.screen(part, math.round(w * 100), math.round(h * 100), 0.2)
		UIKit.box(gui, 8, 8, w * 100 - 16, h * 100 - 16, color, { t = 1, stroke = color, sw = 8, r = 16 })
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = text,
			TextColor3 = color,
			TextSize = size,
			TextXAlignment = Enum.TextXAlignment.Center,
			heavy = true,
			Parent = gui,
		})
		return part
	end
	local function dress(s: Things.Sheet, p: Logic.Paper, tone: Color3)
		s.items(1, frontPage(p, tone))
		if p.page2 then
			s.items(2, secondPage(p, tone))
			local flag =
				s.stick("Tab", 3.15, -3.55, Vector3.new(1.3, 0.8, 0.08), 0, { Color = hex("#FFC83D") })
			UIKit.label({
				Size = UDim2.fromScale(1, 1),
				Text = "PAGE 2",
				TextColor3 = INK,
				TextSize = 38,
				TextXAlignment = Enum.TextXAlignment.Center,
				heavy = true,
				Parent = BoardKit.screen(flag, 130, 80),
			})
			tab = flag
		end
		if p.stampShown then
			local x, y = 2.1, -1.85
			if p.breaks == "stamp" and not p.small or not p.truth.stamp and not p.small then
				local part = s.stick("Field", x, y, Vector3.new(2, 1.7, 0.01), 0, { Transparency = 1 })
				local gui = BoardKit.screen(part, 200, 170, 0.3)
				UIKit.box(
					gui,
					6,
					6,
					188,
					158,
					hex("#A9AEB6"),
					{ t = 1, stroke = hex("#A9AEB6"), sw = 4, r = 8 }
				)
				UIKit.label({
					Size = UDim2.fromScale(1, 1),
					Text = if p.form then "stamp is on holiday" else "no stamp",
					TextColor3 = MUTED,
					TextSize = 46,
					TextXAlignment = Enum.TextXAlignment.Center,
					bold = true,
					Parent = gui,
				})
			else
				local part = s.stick("Stamp", x, y, Vector3.new(1.95, 1.95, 0.02), 9, { Transparency = 1 })
				local gui = BoardKit.screen(part, 195, 195, 0.2)
				UIKit.box(gui, 97, 97, 172, 172, RED, { c = true, t = 1, stroke = RED, sw = 9, rr = 0.5 })
				UIKit.box(gui, 97, 97, 140, 140, RED, { c = true, t = 1, stroke = RED, sw = 4, rr = 0.5 })
				UIKit.label({
					Size = UDim2.fromScale(1, 1),
					Text = "STAMP",
					TextColor3 = RED,
					TextSize = 58,
					TextXAlignment = Enum.TextXAlignment.Center,
					heavy = true,
					Parent = gui,
				})
			end
		end
		if p.truth.stain then
			local part = s.stick("Stain", 1.9, 0.75, Vector3.new(2.3, 2.3, 0.01), 0, { Transparency = 1 })
			local gui = BoardKit.screen(part, 230, 230, 0.3)
			local brown = hex("#8A5A2B")
			UIKit.box(
				gui,
				115,
				115,
				180,
				180,
				brown,
				{ c = true, t = 1, stroke = brown, sw = 13, st = 0.25, rr = 0.5 }
			)
			UIKit.box(
				gui,
				118,
				112,
				168,
				172,
				brown,
				{ c = true, t = 1, stroke = brown, sw = 5, st = 0.5, rr = 0.5 }
			)
			UIKit.box(gui, 196, 190, 24, 24, brown, { c = true, t = 0.3, rr = 0.5 })
			UIKit.box(gui, 24, 60, 14, 14, brown, { c = true, t = 0.3, rr = 0.5 })
		end
		if p.truth.urgent then
			local part = s.stick("Urgent", 1.75, 0.85, Vector3.new(2.7, 0.95, 0.03), 10, { Color = RED })
			UIKit.label({
				Size = UDim2.fromScale(1, 1),
				Text = "URGENT!",
				TextSize = 68,
				TextXAlignment = Enum.TextXAlignment.Center,
				heavy = true,
				Parent = BoardKit.screen(part, 270, 95),
			})
		end
	end

	local finale: () -> ()
	local function arrive()
		local p = paper
		local tone = if p.truth.pink then PINK elseif p.copyOf then COPY else PAPER
		tab, signed, ink, inkLeft, inkRight, strokes = nil, false, 0, math.huge, -math.huge, 0
		gust, windIn, lifted, target = 0, 1.6, 0, nil
		local s = Things.sheet(board, "Paper", W, H, BANDS, tone, if p.page2 then 2 else 1)
		dress(s, p, tone)
		for i, spring in { s.x, s.y, s.z, s.size, s.yaw, s.bend } do
			BoardKit.set(spring, ({ PILE.X, PILE.Y, PILE.Z + 0.3, 0.5, if still then 0 else 180, 0.8 })[i])
		end
		sheet = s
		goHome()
		if index <= #pile then
			pile[index].Transparency = 1
		end
		Bus.fire("Sound", "paper")
		for name, value in
			{
				Paper = p.id,
				Answer = if p.breaks then "shred" else "sign",
				Page2 = p.page2 ~= nil,
				Small = p.small ~= nil,
				Wind = p.wind,
				Signed = false,
			} :: { [string]: any }
		do
			folder:SetAttribute(name, value)
		end
		set("wait")
		ctx.after(if still then 0.1 else 0.45, function()
			set("home")
			since = clock
			if p.form then
				ctx.after(0.35, function()
					if sheet == s then
						local mark =
							stamp(s, "Review", "IN REVIEW", 1.15, 2.1, 3.7, 0.95, -7, hex("#7A4FC9"), 70)
						Bus.fire("Sound", "locked")
						s.z.speed = 7
						s.bend.speed = -6
						local gui = mark:FindFirstChildOfClass("SurfaceGui")
						if gui and not still then
							gui.Enabled = false
							ctx.after(0.06, function()
								gui.Enabled = true
							end)
						end
						hint(TEXT.form, "form")
					end
				end)
			end
			local left = #round.papers - index + 1
			local said = (index == 1 and hint(TEXT.start, "start"))
				or (p.wind and hint(TEXT.wind, "wind"))
				or (p.page2 ~= nil and hint(TEXT.page, "page"))
				or (p.small ~= nil and hint(TEXT.small, "small"))
				or (index == 2 and ctx.level == 3 and hint(TEXT.copy, "copy"))
			if not said then
				ctx.status(if left == 1 then TEXT.last else string.format(TEXT.next, left))
			end
		end)
	end
	local function nextPaper()
		ctx.progress(index / #round.papers)
		index += 1
		sheet = nil
		if index > #round.papers then
			set("done")
			ctx.after(0.7, finale)
			return
		end
		paper = round.papers[index]
		if paper.note ~= noteNumber then
			ctx.status(TEXT.change)
			showNote(paper.note)
			ctx.after(if still then 0.6 else 1.7, arrive)
		else
			arrive()
		end
	end

	-- ink --------------------------------------------------------------------------------------
	local function addInk(s: Things.Sheet, from: Vector2, to: Vector2)
		local way = to - from
		if way.Magnitude < 1e-3 then
			return
		end
		strokes += 1
		if strokes < 420 then
			local middle = (from + to) / 2
			local wide = math.clamp(0.15 - way.Magnitude * 0.08, 0.075, 0.13) -- quick lines are thin
			s.stick(
				"Ink",
				middle.X,
				middle.Y,
				Vector3.new(way.Magnitude + wide * 0.8, wide, 0.02),
				math.deg(math.atan2(way.Y, way.X)),
				{
					Color = INKBLUE,
					Reflectance = 0.05,
				}
			)
		end
		ink += way.Magnitude
		inkLeft = math.min(inkLeft, from.X, to.X)
		inkRight = math.max(inkRight, from.X, to.X)
	end
	local function local_(s: Things.Sheet, z: number?): Vector2
		local at = board.hit(z or s.z.value) - Vector2.new(s.x.value, s.y.value)
		local turn = math.rad(s.roll.value)
		return Vector2.new(
			at.X * math.cos(turn) - at.Y * math.sin(turn),
			at.X * math.sin(turn) + at.Y * math.cos(turn)
		) / s.size.value
	end
	local function inSign(at: Vector2, more: number): boolean
		return at.X > SIGN.left - more
			and at.X < SIGN.right + more
			and at.Y < SIGN.top + more
			and at.Y > SIGN.bottom - more
	end
	local function swoosh(s: Things.Sheet)
		-- a fast line below, nobody can sign without it
		local a, b = math.max(inkLeft - 0.1, SIGN.left), math.min(inkRight + 0.55, 1.6)
		local steps = 9
		for i = 1, steps do
			ctx.after(i * 0.016, function()
				if sheet == s then
					local function at(t: number): Vector2
						return Vector2.new(
							a + (b - a) * t,
							SIGN.bottom + 0.42 + 0.22 * t * t + 0.1 * math.sin(t * 3.1)
						)
					end
					addInk(s, at((i - 1) / steps), at(i / steps))
					if i == steps then
						local p = s.at * Vector3.new(b, SIGN.bottom + 0.6, 0)
						spark(p.X, p.Y, {
							count = 12,
							speed = 200,
							life = 0.5,
							size = 6,
							colors = { INKBLUE, hex("#FFFFFF"), hex("#7CC4FF") },
						})
					end
				end
			end)
		end
	end
	local function sign()
		signed = true
		folder:SetAttribute("Signed", true)
		Bus.fire("Sound", "upgrade")
		swoosh(sheet :: Things.Sheet)
		ctx.status(TEXT.signed)
	end

	-- decisions --------------------------------------------------------------------------------
	local function toOut(s: Things.Sheet)
		local n = #done
		s.x.goal = OUT.X + (ctx.random:NextNumber() - 0.5) * 0.7
		s.y.goal = OUT.Y + 0.15 + (ctx.random:NextNumber() - 0.5) * 0.3
		s.z.goal = 0.16 + n * 0.09
		s.size.goal, s.roll.goal = 0.53, (ctx.random:NextNumber() - 0.5) * 16
		s.pitch.goal, s.yaw.goal, s.bend.goal, s.rest, s.grab = 0, 0, 0, 0.1, 0.5
		s.bend.speed = -9
		s.lift.goal = 0
		table.insert(done, s)
		originals[paper.id] = s
		ctx.after(0.22, function()
			Bus.fire("Sound", "plug")
		end)
	end
	local function toShredder(s: Things.Sheet, tone: Color3)
		s.floor = shredder.mouth - 0.05
		s.size.goal, s.roll.goal, s.pitch.goal, s.yaw.goal, s.bend.goal, s.rest, s.grab =
			0.52, 0, 0, 0, 0, 0, 0.5
		s.lift.goal = 0
		s.x.goal, s.z.goal = SHRED.X, 0.62
		s.y.goal = shredder.mouth + H * 0.26 - 0.2
		shredder.open.goal = 1
		local function bite()
			s.y.goal = shredder.mouth - H * 0.3
			s.y.stiff, s.y.damp = 60, 17
			shredder.feed(tone)
			shredder.open.goal = 0
			Bus.fire("Sound", "shred")
			spark(SHRED.X, shredder.mouth, {
				count = 16,
				speed = 230,
				life = 0.7,
				size = 8,
				up = true,
				colors = { tone, hex("#FFFFFF"), RED },
			})
		end
		if still then
			bite()
		else
			ctx.after(0.24, bite)
		end
		table.insert(leaving, s)
		ctx.after(1.7, s.destroy)
	end
	local function tone(): Color3
		return if paper.truth.pink then PINK elseif paper.copyOf then COPY else PAPER
	end
	local function resolved(pause: number)
		set("wait")
		tab = nil
		cupHome()
		lensHome()
		ctx.after(pause, nextPaper)
	end
	local function right(choice: "sign" | "shred")
		local s = sheet :: Things.Sheet
		local fast = clock - since < Logic.FAST
		if choice == "sign" then
			toOut(s)
			ctx.good(if fast and ctx.level > 1 then TEXT.fast else pick(ctx, TEXT.good))
			spark(
				OUT.X,
				OUT.Y,
				{ count = if fast then 26 else 14, speed = if fast then 340 else 240, life = 0.6 }
			)
		else
			toShredder(s, tone())
			ctx.good(if paper.form then pick(ctx, TEXT.formEaten) else pick(ctx, TEXT.eaten))
		end
		resolved(if still then 0.3 else 0.62)
	end
	local function wrong()
		local s = sheet :: Things.Sheet
		set("explain")
		explainLeft = 8
		angry = 3
		goHome()
		s.z.goal = 0.8
		cupHome()
		local text = Logic.explain(paper)
		ctx.mistake(text)
		ctx.status(text .. " " .. TEXT.click)
		local id = paper.breaks
		local rules = round.notes[paper.note]
		local color = if id then RED else hex("#22B26B")
		if id then
			local kind = Logic.rules[id].kind
			for i, row in paper.rows do
				if row.kind == kind and row.kind ~= paper.page2 then
					frame(s, 0, H / 2 - 2.73 - (i - 1) * 0.9, 6.15, 0.86, color)
				end
			end
			if kind == "stamp" then
				frame(s, 2.1, -1.85, 2.2, 2.05, color)
			elseif id == "stain" or id == "urgent" then
				frame(s, 1.85, 0.8, 2.6, 2.2, color)
			elseif kind == "look" or kind == "copy" then
				frame(s, 0, 0, W - 0.1, H - 0.1, color)
				local original = originals[paper.copyOf or -1]
				if original then
					original.size.speed = 5
					original.z.speed = 9
				end
			end
			if paper.page2 == kind then
				lifted = 8
			end
			if paper.small and paper.smallKind == kind then
				lensOver()
			end
		end
		local tall = if #rules == 2 then 1.9 else 1.36
		for i, rule in rules do
			if id == nil or rule.id == id then
				frame(note :: Things.Sheet, 0, 2.6 - 0.92 - (i - 0.5) * tall, 4.8, tall - 0.1, color)
			end
		end
	end
	local function goOn()
		if state ~= "explain" then
			return
		end
		clearMarks()
		lifted = 0
		local s = sheet :: Things.Sheet
		if paper.breaks then
			toShredder(s, tone())
			resolved(0.8)
		else
			set("wait")
			local before: Vector2? = nil
			for i, point in if signed then {} else scribble(ctx.random) do
				ctx.after(i * 0.009, function()
					local at = Vector2.new(SIGN.left + 0.4 + point.X * 3, SIGN.bottom + 0.55 + point.Y * 1.15)
					if before then
						addInk(s, before, at)
					end
					before = at
				end)
			end
			ctx.after(0.55, function()
				toOut(s)
				resolved(0.7)
			end)
		end
	end
	local function zone(at: Vector2): string?
		local edge = if gloves then 3.6 else 4.5
		if at.X < edge then
			return nil
		end
		return if at.Y > -0.45 then "sign" else "shred"
	end

	-- the mouse --------------------------------------------------------------------------------
	local function near(at: Vector2, x: number, y: number, r: number): boolean
		return (at - Vector2.new(x, y)).Magnitude < r
	end
	local function onTab(at: Vector2): boolean
		return tab ~= nil and at.X > 2.4 and at.X < 3.9 and at.Y > -4.05 and at.Y < -3.05
	end
	local function onSmall(at: Vector2): boolean
		return paper.small ~= nil
			and at.X > -3.2
			and at.X < 2.4
			and math.abs(at.Y - (H / 2 - SMALL_Y / 100)) < 0.24
	end
	local function windy(): boolean
		return paper.wind and not pinned and state == "home" and drag ~= "paper"
	end
	local function press()
		if state == "explain" then
			if explainLeft < 7.2 then
				goOn()
			end
			return
		end
		local s = sheet
		if state ~= "home" or not s then
			return
		end
		local flat = board.hit(0.8)
		if near(flat, cup.x.value, cup.y.value, 1) then
			drag = "cup"
			Bus.fire("Sound", "click")
			return
		end
		if ctx.level == 3 then
			local k = lens.size.value
			local at = board.hit(lens.z.value)
			if
				math.abs(at.X - lens.x.value - 0.5 * k) < 3.4 * k
				and math.abs(at.Y - lens.y.value) < 0.9 * k
			then
				drag = "lens"
				lensOn = false
				grab = Vector2.new(lens.x.value, lens.y.value) - at
				Bus.fire("Sound", "click")
				return
			end
		end
		local at = local_(s)
		if onTab(at) then
			drag = "tab"
			pressed = clock
			Bus.fire("Sound", "paper")
		elseif onSmall(at) and ctx.level == 3 then
			lensOver()
		elseif not signed and inSign(at, 0.1) then
			drag = "ink"
			inkAt = at
			lifted = 0
		elseif math.abs(at.X) < W / 2 + 0.1 and math.abs(at.Y) < H / 2 + 0.1 then
			drag = "paper"
			grab = at
			s.grab = math.clamp(0.5 - at.Y / H, 0, 0.99)
			last = board.hit(HOME.Z)
			cupHome()
			lensHome()
			lifted = 0
			Bus.fire("Sound", "step")
		end
	end
	local function release()
		local was = drag
		drag = nil
		local s = sheet
		if not s or state ~= "home" then
			if was == "cup" then
				cupHome()
			elseif was == "lens" then
				lensHome()
			end
			return
		end
		if was == "cup" then
			local at = local_(s, 0.4)
			if math.abs(at.X) < W / 2 + 0.7 and math.abs(at.Y) < H / 2 + 0.7 then
				pinned = true
				folder:SetAttribute("Pinned", true)
				gust = 0
				s.x.goal = s.x.value
				Bus.fire("Sound", "plug")
				if paper.wind then
					ctx.status(TEXT.held)
				end
			else
				cupHome()
			end
		elseif was == "lens" then
			local at = local_(s, 0.6)
			if paper.small and math.abs(at.X) < W / 2 + 1.5 and at.Y < -1.6 and at.Y > -5.4 then
				lensOver()
			else
				lensHome()
			end
		elseif was == "tab" then
			if clock - pressed < 0.3 then
				lifted = 3.5
			end
		elseif was == "ink" then
			inkAt = nil
			if Logic.signed(ink, inkRight - inkLeft, gloves) then
				sign()
			else
				ctx.status(TEXT.more)
			end
		elseif was == "paper" then
			local choice = target
			target = nil
			if choice == "sign" and not signed then
				goHome()
				Bus.fire("Sound", "locked")
				ctx.status(TEXT.unsigned)
			elseif choice then
				if Logic.right(paper, choice :: any) then
					right(choice :: any)
				else
					wrong()
				end
			else
				goHome()
				Bus.fire("Sound", "step")
			end
		end
	end
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 and not finishing then
			press()
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			release()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		target = nil
		release()
	end)

	for i = 1, 9 do
		streaks[i] = {
			part = BoardKit.part(board, "Wind", Vector3.new(2.6, 0.04, 0.03), CFrame.new(0, 0, -3), {
				Color = hex("#FFFFFF"),
				Material = NEON,
				Transparency = 1,
			}),
			x = -11 + ctx.random:NextNumber() * 22,
			y = -5.5 + i * 1.15,
			speed = 15 + ctx.random:NextNumber() * 10,
		}
	end
	local scratch = 0
	local gustSeen = 0

	ctx.every(function(delta: number)
		clock += delta
		local mouse = board.hit(0.4)
		local s = sheet
		local wet = false
		if s and (state == "home" or state == "explain") then
			-- the front page
			if drag == "tab" then
				lifted = math.max(lifted, 0.05)
			end
			local hoverTab = state == "home" and drag == nil and onTab(local_(s))
			s.lift.goal = if lifted > 0 then 1 elseif hoverTab then 0.18 else 0
			lifted -= delta
			if state == "home" then
				local at = local_(s)
				if drag == "ink" then
					wet = true
					local from = inkAt :: Vector2
					local to = Vector2.new(
						math.clamp(at.X, SIGN.left - 0.1, 1.9),
						math.clamp(at.Y, SIGN.bottom - 0.05, SIGN.top + 0.5)
					)
					if (to - from).Magnitude > 0.05 then
						-- long steps of a slow computer stay smooth
						addInk(s, from, to)
						inkAt = to
						scratch += (to - from).Magnitude
						if scratch > 1.1 then
							scratch = 0
							Bus.fire("Sound", "paper")
						end
					end
				elseif drag == nil and not signed and inSign(at, 0.25) and lifted <= 0 then
					wet = true
				end
				if drag == "paper" then
					local speed = (mouse - last) / math.max(delta, 1 / 240)
					last = mouse
					local was = target
					target = zone(mouse)
					if target ~= was and target then
						Bus.fire("Sound", "click")
					end
					local size = if target then 0.56 else 0.86
					s.size.goal = size
					local hold = grab * s.size.value
					s.x.goal, s.y.goal, s.z.goal = mouse.X - hold.X, mouse.Y - hold.Y, 2.3
					if target == "shred" then
						s.x.goal = s.x.goal * 0.4 + SHRED.X * 0.6
						s.y.goal = math.max(s.y.goal, shredder.mouth + 1.5)
					elseif target == "sign" then
						s.x.goal = s.x.goal * 0.6 + OUT.X * 0.4
						s.y.goal = s.y.goal * 0.6 + OUT.Y * 0.4
					end
					if not still then
						s.bend.goal = 0.35 + math.clamp(speed.Magnitude * 0.035, 0, 1.3)
						s.yaw.goal = math.clamp(speed.X * 0.9, -28, 28)
						s.roll.goal = math.clamp(speed.X * 0.35 + grab.X * -1.2, -14, 14)
						s.pitch.goal = math.clamp(-speed.Y * 0.6, -20, 20)
					end
				elseif windy() then
					windIn -= delta
					if windIn < 0 then
						gust = math.min(gust + delta * 0.5, 1.5)
						s.x.goal += gust * delta
						s.y.goal += gust * delta * 0.12
						if not still then
							s.bend.goal = 0.25 * math.sin(clock * 9)
							s.roll.goal = 3 * math.sin(clock * 5)
						end
						if s.x.value > 5.2 then
							-- through the door and back over the pile
							ctx.status(TEXT.flown)
							s.x.goal, s.y.goal, s.z.goal, s.roll.goal = 16, 3, 5, 70
							set("wait")
							drag = nil
							cupHome()
							lensHome()
							Bus.fire("Sound", "swoosh")
							ctx.after(0.8, function()
								s.x.value, s.y.value, s.roll.value = -15, -3, -40
								goHome()
								set("home")
								gust, windIn = 0, 2.2
							end)
						end
					end
				elseif drag == nil and state == "home" and not paper.wind then
					-- it greets the mouse
					local inside = math.abs(at.X) < W / 2 and math.abs(at.Y) < H / 2 and not wet
					s.z.goal = HOME.Z + (if inside then 0.14 else 0)
				end
				if pinned and drag ~= "cup" then
					s.bend.goal, s.roll.goal = 0, 0
					cup.go(s.x.value - W / 2 - 0.05, s.y.value + 3.5, s.z.value, 1)
				end
			end
		end
		if state == "explain" then
			explainLeft -= delta
			local on = math.sin(clock * 9) > -0.3
			for _, part in marks do
				part.Transparency = if on then 0 else 0.65
			end
			if explainLeft <= 0 then
				goOn()
			end
		end
		if drag == "cup" then
			cup.go(mouse.X, mouse.Y, 1.1, 1.08)
		elseif drag == "lens" then
			local at = board.hit(1.2) + grab
			lens.go(at.X, at.Y, 1.2, 1)
			if s and paper.small then
				local p = Vector2.new(lens.x.value - s.x.value, lens.y.value - s.y.value)
				local over = math.abs(p.X) < 2.6 and math.abs(p.Y - (H / 2 - SMALL_Y / 100)) < 0.9
				lensText.Text = if over then paper.small :: string else ""
			end
		elseif state == "home" and drag == nil and not pinned then
			cup.size.goal = if near(mouse, CUP.X, CUP.Y, 1) or (windy() and windIn < 0.4)
				then 1.1 + 0.05 * math.sin(clock * 8)
				else 1
			cup.awake = true
		end
		-- pen
		if not finishing then
			if wet and s then
				local at = board.hit(s.z.value + 0.05)
				pen.go(at.X, at.Y, s.z.value + (if drag == "ink" then 0.06 else 0.3), 1)
				pen.roll.goal, pen.pitch.goal = 36, 34
			else
				pen.go(PEN.X, PEN.Y, PEN.Z, 1)
				pen.roll.goal, pen.pitch.goal = 0, 0
			end
		end
		if lensOn and s and (state == "home" or state == "explain") then
			lens.go(s.x.value - 0.1, s.y.value + H / 2 - SMALL_Y / 100 + 0.32, 1.1, 1)
		end
		for i, spring in { pen, cup, lens } do
			if i < 3 or ctx.level == 3 then
				spring.update(delta, still)
			end
		end
		if s then
			s.step(delta, still)
		end
		if note then
			note.step(delta, still)
			if noteSign then
				noteSign.Color = if math.sin(clock * 7) > 0 then RED else hex("#FF6C8F")
			end
		end
		for _, list in { done, leaving } do
			for _, one in list do
				if one.model.Parent then
					one.step(delta, still)
				end
			end
		end
		-- the shredder watches the paper and hopes
		if drag == "paper" then
			shredder.open.goal = if target == "shred" then 1 else 0.25
		elseif state == "home" then
			shredder.open.goal = 0
		end
		shredder.look = if s and drag == "paper" then Vector2.new(s.x.value, s.y.value) else mouse
		shredder.step(delta, clock, still)
		for _, part in rim do
			part.Color = if (signed and state == "home") or target == "sign"
				then hex("#59616C"):Lerp(hex("#3DD68C"), 0.6 + 0.4 * math.sin(clock * 6))
				else hex("#59616C")
		end
		if audit then
			angry -= delta
			audit(
				clock,
				if s and drag == "paper" then Vector2.new(s.x.value, s.y.value) else mouse,
				angry > 0
			)
		end
		-- wind
		local blow = if paper.wind
				and state == "home"
				and windIn < 0.5
			then (if pinned then 0.35 else 1)
			else 0
		gustSeen += (blow - gustSeen) * math.min(delta * 4, 1)
		if gustSeen > 0.02 or finishing then
			for _, line in streaks do
				line.x += line.speed * delta
				if line.x > 12.5 then
					line.x = -12.5
				end
				line.part.CFrame = board.at
					* CFrame.new(math.clamp(line.x, -9.4, 9.4), line.y + 0.25 * math.sin(line.x * 0.6), 1.5)
					* CFrame.Angles(0, 0, 0.14 * math.cos(line.x * 0.6))
				line.part.Transparency = if math.abs(line.x) > 9.4 or still then 1 else 1 - 0.4 * gustSeen
			end
		end
		-- the end
		if finishing then
			shine += delta
			for _, beam in desk.beams do
				beam.Transparency = 0.86 - 0.22 * math.clamp(shine * 2, 0, 1)
			end
			for _, plane in planes do
				local t = math.clamp((shine - plane.at) / 1.4, 0, 1)
				if t > 0 and t < 1 then
					local function place(k: number): Vector3
						local e = k * k * (3 - 2 * k)
						return Vector3.new(
							plane.from.X + (plane.to.X - plane.from.X) * e + math.sin(k * 3.1) * plane.swing,
							plane.from.Y + (plane.to.Y - plane.from.Y) * k + math.sin(k * 3.1) * -1.6,
							0.8 + 6 * k * k
						)
					end
					local at, ahead = place(t), place(t + 0.02)
					local way = ahead - at
					plane.prop.pose(
						CFrame.new(at)
							* CFrame.Angles(0, 0, math.atan2(-way.X, way.Y))
							* CFrame.Angles(0, math.sin(shine * 7 + plane.at * 9) * 0.5, 0),
						math.min(t * 6, 1)
					)
				elseif t >= 1 then
					plane.prop.model.Parent = nil
				end
			end
		end
	end)

	finale = function()
		finishing = true
		ctx.status(TEXT.done)
		lensHome()
		cupHome()
		pen.go(0, -1.6, 3.2, 1.9)
		pen.roll.goal, pen.pitch.goal = 20, 0
		if not still then
			pen.yaw.goal = 720
			pen.yaw.stiff, pen.yaw.damp = 22, 8
		end
		pen.awake = true
		Bus.fire("Sound", "upgrade")
		ctx.after(0.45, function()
			Things.gild(penProp)
			Bus.fire("Sound", "promotion")
			spark(0, -0.4, {
				count = 34,
				speed = 420,
				life = 1.1,
				size = 9,
				colors = { hex("#FFC83D"), hex("#FFF1C2"), hex("#FFFFFF") },
			})
		end)
		for i, s in done do
			ctx.after((i - 1) * 0.13, function()
				local tint = PAPER
				s.destroy()
				local prop = Things.plane(board, tint)
				prop.pose(CFrame.new(s.x.value, s.y.value, 0.5), 0.05)
				table.insert(planes, {
					prop = prop,
					at = if still then 99 else shine,
					from = Vector2.new(s.x.value, s.y.value),
					to = Vector2.new(-15, -3 + (i * 2.3) % 7),
					swing = (ctx.random:NextNumber() - 0.5) * 3,
				})
				Bus.fire("Sound", if i % 2 == 0 then "step" else "coin")
			end)
		end
		for _, light in desk.lights do
			UIKit.tween(light, 0.6, { Brightness = 1.7 })
		end
		-- one bright line runs over the empty desk
		local wipe = BoardKit.part(board, "Shine", Vector3.new(0.5, 8.9, 0.03), CFrame.new(-4, -1.35, 0.1), {
			Color = hex("#FFFFFF"),
			Material = NEON,
			Transparency = if still then 1 else 0.45,
		})
		UIKit.tween(wipe, 0.8, { CFrame = board.at * CFrame.new(4, -1.35, 0.1) }, Enum.EasingStyle.Sine)
		ctx.after(0.8, function()
			wipe:Destroy()
		end)
		ctx.after(1.5, function()
			spark(0, 1, {
				count = 26,
				speed = 460,
				life = 1,
				size = 9,
				up = true,
				colors = { RED, hex("#FFFFFF"), hex("#FFC83D") },
			})
			Bus.fire("Sound", "cheer")
		end)
		ctx.after(2.5, ctx.finish)
	end

	index = 1
	paper = round.papers[1]
	showNote(1)
	ctx.progress(0)
	ctx.after(0.5, arrive)
end

return { play = play }
