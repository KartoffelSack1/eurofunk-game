--!strict
--[[
Hot Phones: a little service desk. Callers appear on their lines with a problem, the mouse brings the card to the right desk.
Rules and all calls: shared/tasks/HotPhonesLogic. Everything stands on the Board; the wall behind it is built here too.
For the robot: the models Call<line> carry Desk, Text, Outage, Vip, State (waiting, held, gone); Desk<name> are the drop
places, HangSign the sign, Notice the place for it, MusicBox the hold music.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Logic =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("tasks"):WaitForChild("HotPhonesLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = {
		"Drag every caller to the desk that can help.",
		"Red callers first. Frozen things go to the lever. M plays hold music.",
		"It is Monday. If many people have the same problem, hang up the sign.",
	},
	left = "%d calls to go.",
	leftOne = "One more call.",
	title = "SERVICE DESK",
	flow = "FLOW x%d",
	gone = "He hung up. Now he writes a mail.",
	same = "The same problem again? There was a sign for that.",
	early = "Know about what? Everything runs.",
	known = "Ah. They know about it.",
	hung = "%s is down, and now everybody knows that we know.",
	sign = "WE KNOW ABOUT IT",
	down = "%s is down. Coffee works.",
	signSub = "drag me up there",
	notice = "HANG SIGN HERE",
	music = "HOLD MUSIC",
	musicKey = "Press M",
	musicOn = "la la la",
	musicBusy = "The band needs a break.",
	musicPlay = "Everybody hums. The callers wait gladly.",
	vip = "VIP",
	silence = "SILENCE",
	quiet = "Listen. Nothing.",
	last = "Wrong number.",
	wrong = {
		hardware = "The hardware colleague only repairs things you can touch.",
		network = "The network runs. This is something else.",
		software = "This is no program. Try another desk.",
		accounts = "The account is fine. This is something else.",
		lever = "Off and on only helps when something is frozen.",
	},
	answers = {
		hardware = {
			"New one is on the way.",
			"Did you hit it? Good.",
			"I have a spare one.",
			"Put it into rice.",
		},
		network = { "Three bars. Now four!", "It was the plug.", "Move the plant.", "The WLAN says hello." },
		software = { "Close it. Open it. Voila.", "That is a feature.", "Click the other one.", "Updated!" },
		accounts = { "Unlocked. Be nice.", "New password: a secret.", "I believe you.", "You are you again." },
		lever = {
			"It works. Nobody knows why.",
			"Off. On. Magic.",
			"The oldest trick.",
			"Solved by physics.",
		},
	},
}
local C = {
	ink = Color3.fromHex("#1A1D21"),
	soft = Color3.fromHex("#5B6470"),
	white = Color3.fromHex("#FFFFFF"),
	paper = Color3.fromHex("#FFFBF2"),
	red = Color3.fromHex("#E4003B"),
	green = Color3.fromHex("#2FBF71"),
	gold = Color3.fromHex("#FFC53D"),
	wall = Color3.fromHex("#2C5561"),
	wallDark = Color3.fromHex("#21424C"),
	wood = Color3.fromHex("#C89664"),
	woodDark = Color3.fromHex("#8F6640"),
	steel = Color3.fromHex("#9AA2AD"),
	dark = Color3.fromHex("#23282F"),
	calm = Color3.fromHex("#4FC38A"),
	warm = Color3.fromHex("#FFB02E"),
	hot = Color3.fromHex("#F0283C"),
	trousers = Color3.fromHex("#34404F"),
	glow = Color3.fromHex("#FFE9B8"),
}
local DESKS: { [string]: { name: string, color: Color3 } } = {
	hardware = { name = "HARDWARE", color = Color3.fromHex("#F27A3A") },
	network = { name = "NETWORK", color = Color3.fromHex("#3E8EF7") },
	software = { name = "SOFTWARE", color = Color3.fromHex("#9B6BE8") },
	accounts = { name = "ACCOUNTS", color = Color3.fromHex("#1FA88F") },
	lever = { name = "OFF AND ON", color = Color3.fromHex("#E4003B") },
}
local SKINS = { "#F3C9A5", "#E0A97E", "#B97F56", "#8A5A3B", "#F7D7BC" }
local HAIRS = { "#2B1D14", "#6B4226", "#D9A441", "#B8B8B8", "#A63D1E", "#111418" }
local SHIRTS = { "#D9534F", "#4F8AD9", "#5DB07A", "#E0A030", "#8E6BD0", "#D86BA4", "#4AA7B0" }
local METAL, NEON, WOOD = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Wood
local CENTER = Enum.TextXAlignment.Center
local CAMERA_Y, CAMERA_FAR = 0.62, 5.8
local LINE_Y = 2.72 -- middle of the cards
local CARD_W, CARD_H = 5.9, 3.3
local CARD_Z = 0.75
local SHELF_Y = 0.55
local HELD_Z = 3
local DESK_TOP = -4.75

type Person = {
	head: BasePart,
	skin: Color3,
	eyes: { Frame },
	mouth: Frame,
	smile: Frame,
	hot: BasePart?,
}
type CardView = {
	call: Logic.Call,
	line: number,
	move: BoardKit.Mover,
	home: Vector3,
	person: Person,
	text: TextLabel,
	bar: Frame,
	edge: BasePart,
	tail: BasePart,
	state: string, -- waiting, held, gone
	born: number,
	shownMood: number,
	bump: number,
}
type DeskView = {
	id: string,
	x: number,
	zone: BasePart,
	sign: BasePart,
	bulb: BasePart,
	light: PointLight,
	agent: BoardKit.Prop?,
	handset: BoardKit.Prop?,
	arm: BoardKit.Prop?,
	pop: BoardKit.Spring, -- agent hops
	busy: number, -- seconds he talks
	near: BoardKit.Spring, -- hover 0..1
	pull: BoardKit.Spring, -- lever 0..1
	hint: boolean,
	bubble: BoardKit.Mover,
	bubbleText: TextLabel,
	bubbleFor: number,
	count: TextLabel,
	solved: number,
	screen: Frame?,
}

-- short texts are bigger, all of them fill the card
local function textSize(text: string): number
	return math.clamp(math.floor(math.sqrt(343 * 236 / (#text * 0.66))), 38, 54)
end

local lastTexts: { [string]: boolean } = {}

local function icon(parent: Instance, kind: string, x: number, y: number, k: number, color: Color3)
	local at = UIKit.box(parent, x, y, 100 * k, 100 * k, color, { t = 1, c = true, z = 2 })
	local function box(bx: number, by: number, w: number, h: number, c: Color3, o: any?)
		if o and o.r then
			o.r *= k
		end
		return UIKit.box(at, bx * k, by * k, w * k, h * k, c, o)
	end
	local back = Color3.new(1, 1, 1)
	if kind == "hardware" then
		box(50, 42, 80, 54, back, { c = true, r = 8 })
		box(50, 42, 66, 40, color, { c = true, r = 4 })
		box(50, 76, 14, 16, back, { c = true })
		box(50, 86, 44, 9, back, { c = true, r = 4 })
	elseif kind == "network" then
		box(50, 82, 16, 16, back, { c = true, rr = 0.5 })
		for i = 1, 3 do
			local w = 10 + i * 24
			box(50, 78 - i * 18, w, 10, back, { c = true, r = 5 })
		end
	elseif kind == "software" then
		box(50, 50, 82, 68, back, { c = true, r = 9 })
		box(50, 58, 70, 44, color, { c = true, r = 4 })
		for i = 0, 2 do
			box(20 + i * 12, 25, 7, 7, color, { c = true, rr = 0.5 })
		end
		box(38, 52, 30, 6, back, { c = true, r = 2 })
		box(46, 66, 46, 6, back, { c = true, r = 2 })
	elseif kind == "accounts" then
		box(34, 50, 46, 46, back, { c = true, rr = 0.5 })
		box(34, 50, 20, 20, color, { c = true, rr = 0.5 })
		box(72, 50, 44, 12, back, { c = true, r = 3 })
		box(76, 62, 10, 18, back, { c = true, r = 2 })
		box(90, 62, 8, 18, back, { c = true, r = 2 })
	else
		box(50, 54, 74, 74, back, { c = true, rr = 0.5 })
		box(50, 54, 50, 50, color, { c = true, rr = 0.5 })
		box(50, 26, 30, 34, color, { c = true })
		box(50, 28, 12, 42, back, { c = true, r = 5 })
	end
end

local function play(ctx: TaskCtx.Ctx)
	local info = Logic.levels[ctx.level]
	local session = Logic.deal(ctx.level, function()
		return ctx.random:NextNumber()
	end, lastTexts)
	lastTexts = {}
	for _, call in session.queue do
		lastTexts[call.text] = true
	end
	local gloves = ctx.tools.MSol == true
	local calm = ctx.reducedMotion
	local board = BoardKit.open(ctx, 7, 3.6, 2)
	ctx.camera(BoardKit.view(board, CAMERA_Y, CAMERA_FAR), 0.6)
	local clock = 0
	local over = false
	local held: CardView? = nil
	local signHeld = false

	local function choose(list: { string }): string
		return list[ctx.random:NextInteger(1, #list)]
	end
	local function part(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		props: { [string]: any }?
	): BasePart
		return BoardKit.part(board, name, Vector3.new(w, h, d), CFrame.new(x, y, z), props)
	end
	local function spark(x: number, y: number, how: any)
		local at = BoardKit.toStage(ctx, board, Vector3.new(x, y, 1))
		UIKit.burst(ctx.stage, at.X, at.Y, how)
	end
	local function write(
		parent: Instance,
		x: number,
		y: number,
		w: number,
		h: number,
		text: string,
		size: number,
		color: Color3
	): TextLabel
		return UIKit.label({
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			Text = text,
			TextSize = size,
			TextColor3 = color,
			TextXAlignment = CENTER,
			TextWrapped = false,
			heavy = true,
			ZIndex = 3,
			Parent = parent,
		})
	end

	-- A little person. Its middle is the middle of the breast.
	local function person(
		prop: BoardKit.Prop,
		at: CFrame,
		k: number,
		shirt: Color3,
		seed: number,
		headset: boolean
	): Person
		local skin = Color3.fromHex(SKINS[seed % #SKINS + 1])
		local hair = Color3.fromHex(HAIRS[(seed * 5 + seed // 5) % #HAIRS + 1])
		local function add(
			name: string,
			w: number,
			h: number,
			d: number,
			x: number,
			y: number,
			z: number,
			props: any
		)
			return prop.add(name, Vector3.new(w, h, d) * k, at * CFrame.new(x * k, y * k, z * k), props)
		end
		add("Body", 0.92, 0.95, 0.5, 0, 0, 0, { Color = shirt })
		add("Collar", 0.4, 0.1, 0.52, 0, 0.44, 0.01, { Color = C.white })
		add("ArmL", 0.28, 0.85, 0.36, -0.61, 0, 0, { Color = shirt })
		add("HandL", 0.27, 0.2, 0.34, -0.61, -0.48, 0, { Color = skin })
		local head = add("Head", 0.84, 0.82, 0.78, 0, 0.92, 0, { Color = skin })
		local style = seed % 4
		add("Hair", 0.92, 0.26, 0.88, 0, 1.33, -0.02, { Color = hair })
		add(
			"HairBack",
			0.92,
			if style == 1 then 0.95 else 0.55,
			0.16,
			0,
			if style == 1 then 0.95 else 1.1,
			-0.4,
			{ Color = hair }
		)
		if style == 1 then
			add("HairL", 0.12, 0.8, 0.6, -0.46, 0.96, -0.1, { Color = hair })
			add("HairR", 0.12, 0.8, 0.6, 0.46, 0.96, -0.1, { Color = hair })
		elseif style == 2 then
			add("Bun", 0.4, 0.34, 0.4, 0, 1.6, -0.1, { Color = hair })
		elseif style == 3 and not headset then
			-- a hat with a feather
			local felt = Color3.fromHex("#3E6B3A")
			add("Brim", 1.2, 0.1, 1.1, 0, 1.4, 0, { Color = felt })
			add("Hat", 0.8, 0.36, 0.7, 0, 1.6, 0, { Color = felt })
			add("Band", 0.83, 0.1, 0.73, 0, 1.5, 0, { Color = C.ink })
			add("Feather", 0.08, 0.5, 0.16, 0.36, 1.85, 0, { Color = C.white })
		end
		local face = add("Face", 0.84, 0.82, 0.02, 0, 0.92, 0.41, { Transparency = 1 })
		local gui = BoardKit.screen(face, 84, 82, 0.4)
		local eyes = {
			UIKit.box(gui, 25, 36, 9, 13, C.ink, { c = true, rr = 0.5 }),
			UIKit.box(gui, 59, 36, 9, 13, C.ink, { c = true, rr = 0.5 }),
		}
		if seed % 5 == 2 then
			for _, x in { 25, 59 } do
				UIKit.box(gui, x, 37, 28, 24, C.white, { c = true, r = 6, t = 0.6, stroke = C.ink, sw = 3 })
			end
			UIKit.box(gui, 42, 35, 8, 3, C.ink, { c = true })
		end
		local mouth = UIKit.box(gui, 42, 62, 26, 7, Color3.fromHex("#7A2E2A"), { c = true, rr = 0.5 })
		mouth.Visible = false
		local smile = UIKit.box(gui, 42, 64, 34, 15, C.white, { c = true, t = 1, clip = true })
		UIKit.box(smile, 17, 0, 32, 30, Color3.fromHex("#7A2E2A"), { c = true, rr = 0.5 })
		UIKit.box(smile, 17, 0, 24, 8, C.white, { c = true, r = 2 })
		if headset then
			add("Band", 0.98, 0.1, 0.16, 0, 1.44, 0.06, { Color = C.dark })
			add("EarL", 0.14, 0.34, 0.34, -0.48, 0.95, 0.04, { Color = C.red })
			add("EarR", 0.14, 0.34, 0.34, 0.48, 0.95, 0.04, { Color = C.red })
			add("Mic", 0.3, 0.06, 0.06, -0.3, 0.66, 0.44, { Color = C.dark })
		else
			add("ArmR", 0.28, 0.62, 0.36, 0.61, 0.14, 0.02, { Color = shirt })
			add("HandR", 0.27, 0.28, 0.4, 0.62, 0.62, 0.16, { Color = skin })
			-- the phone at the ear
			add("PhoneBar", 0.16, 0.8, 0.18, 0.56, 0.86, 0.28, { Color = C.dark })
			add("PhoneTop", 0.2, 0.22, 0.32, 0.52, 1.2, 0.26, { Color = C.dark })
			add("PhoneLow", 0.2, 0.22, 0.32, 0.52, 0.52, 0.3, { Color = C.dark })
		end
		return { head = head, skin = skin, eyes = eyes, mouth = mouth, smile = smile }
	end

	-- The room --------------------------------------------------------------------------------
	local WIDE = 24.6
	do
		local top = 6.5
		part("Wall", WIDE, top - board.floor, 0.2, 0, (top + board.floor) / 2, -0.12, { Color = C.wall })
		part("Lower", WIDE, 3.2, 0.24, 0, board.floor + 1.6, -0.08, { Color = C.wallDark })
		part("LowerLine", WIDE, 0.12, 0.34, 0, board.floor + 3.2, -0.06, { Color = C.wood, Material = WOOD })
		for i = -6, 6 do
			part(
				"Stripe",
				0.06,
				top - board.floor - 3.3,
				0.04,
				i * 1.95,
				(top + board.floor + 3.3) / 2,
				0.0,
				{ Color = C.wallDark }
			)
		end
		part("Floor", WIDE, 0.16, 4.4, 0, board.floor + 0.08, 2.1, { Color = C.woodDark, Material = WOOD })
		for _, x in { -8, 0, 8 } do
			local lamp = part("Lamp", 0.2, 0.2, 0.2, x, 1.2, 8, { Transparency = 1 })
			local light = Instance.new("PointLight")
			light.Range, light.Brightness, light.Color = 22, 0.6, Color3.fromHex("#FFF0DA")
			light.Parent = lamp
		end
	end

	-- The LED sign on top: calls to go, flow, and the place for the sign ----------------------
	local right = ctx.level > 1
	local lineX: { number } = if info.lines == 2 then { -3.6, 3.6 } else { -9.05, -2.85, 3.35 }
	local bannerX = if right then -2.85 else 0
	local bannerW = if right then 18.3 else 13.4
	local notice =
		part("Notice", bannerW, 1.24, 0.3, bannerX, 5.36, 0.3, { Color = C.dark, Material = METAL })
	local ledPart = part("Led", bannerW - 0.3, 1, 0.04, bannerX, 5.36, 0.47, { Color = C.ink })
	local ledW = (bannerW - 0.3) * 100
	local led = UIKit.box(
		BoardKit.screen(ledPart, math.round(ledW), 100),
		0,
		0,
		ledW,
		100,
		Color3.fromHex("#10151A"),
		{}
	)
	local ledTitle = write(led, 24, 10, 620, 80, TEXT.title, 62, C.gold)
	ledTitle.TextXAlignment = Enum.TextXAlignment.Left
	local ledCount = write(led, ledW - 640, 10, 616, 80, "", 46, C.white)
	ledCount.TextXAlignment = Enum.TextXAlignment.Right
	local flowDots: { Frame } = {}
	for i = 1, 8 do
		flowDots[i] = UIKit.box(
			led,
			ledW / 2 - 175 + i * 34,
			50,
			24,
			42,
			Color3.fromHex("#2A323B"),
			{ c = true, r = 6, z = 2 }
		)
	end
	local function showCount()
		local left = #session.queue - session.done
		ledCount.Text = if left == 1 then TEXT.leftOne else string.format(TEXT.left, left)
	end
	showCount()

	-- The lines: a shelf with a phone each ----------------------------------------------------
	local phones: { { base: BoardKit.Prop, handset: BoardKit.Prop, lamp: BasePart, x: number, ring: number } } =
		{}
	for line, x in lineX do
		part("Shelf", CARD_W - 0.2, 0.16, 1.1, x, SHELF_Y - 0.08, 0.5, { Color = C.wood, Material = WOOD })
		for side = -1, 1, 2 do
			part(
				"ShelfArm",
				0.14,
				0.4,
				0.7,
				x + side * 2.3,
				SHELF_Y - 0.34,
				0.3,
				{ Color = C.steel, Material = METAL }
			)
		end
		local px = x + 1.9
		local base = BoardKit.prop(board, "Phone" .. line)
		base.add("Base", Vector3.new(1.3, 0.34, 0.8), CFrame.new(0, 0.17, 0), { Color = C.red })
		base.add("Dial", Vector3.new(0.5, 0.04, 0.36), CFrame.new(0, 0.36, 0.12), { Color = C.white })
		for side = -1, 1, 2 do
			base.add(
				"Fork" .. side,
				Vector3.new(0.14, 0.18, 0.3),
				CFrame.new(side * 0.42, 0.42, -0.12),
				{ Color = C.red }
			)
		end
		base.pose(CFrame.new(px, SHELF_Y, 0.6))
		local handset = BoardKit.prop(board, "Handset" .. line)
		handset.add("Bar", Vector3.new(1.1, 0.16, 0.22), CFrame.new(0, 0.1, 0), { Color = C.ink })
		handset.add("L", Vector3.new(0.3, 0.24, 0.32), CFrame.new(-0.5, 0, 0), { Color = C.ink })
		handset.add("R", Vector3.new(0.3, 0.24, 0.32), CFrame.new(0.5, 0, 0), { Color = C.ink })
		local plate = part("Number", 1.5, 0.42, 0.05, x - 1.9, SHELF_Y - 0.36, 0.98, { Color = C.paper })
		write(BoardKit.screen(plate, 150, 42), 0, 0, 150, 42, "Line " .. line, 32, C.ink)
		local lamp =
			part("RingLamp", 0.26, 0.26, 0.1, px, SHELF_Y - 0.32, 0.98, { Color = C.dark, Material = NEON })
		phones[line] = { base = base, handset = handset, lamp = lamp, x = px, ring = 0 }
	end

	-- The desks -------------------------------------------------------------------------------
	local deskViews: { DeskView } = {}
	local function makeBubble(x: number): (BoardKit.Mover, TextLabel)
		local prop = BoardKit.prop(board, "Answer")
		local paper = prop.add("Paper", Vector3.new(4.3, 0.95, 0.1), CFrame.new(), { Color = C.ink })
		prop.add(
			"Tail",
			Vector3.new(0.4, 0.4, 0.08),
			CFrame.new(0, 0.45, -0.01) * CFrame.Angles(0, 0, math.pi / 4),
			{ Color = C.ink }
		)
		local label = write(BoardKit.screen(paper, 430, 95), 0, 0, 430, 95, "", 38, C.white)
		local mover = BoardKit.mover(prop, x, -5.4, 2.3, 0.01)
		return mover, label
	end
	do
		local many = #session.desks
		local step = math.min(WIDE / many, 6.4)
		local w = step - 0.5
		for i, id in session.desks do
			local look = DESKS[id]
			local x = (i - (many + 1) / 2) * step
			local floor = board.floor + 0.16
			local zone =
				part("Desk" .. id, w, 6.2, 0.05, x, -3.9, 0.02, { Color = look.color, Transparency = 1 })
			-- a light carpet in the colour of the desk
			part("Rug", w, 0.05, 3.3, x, floor + 0.03, 1.9, { Color = look.color:Lerp(C.ink, 0.35) })
			local sign = part("DeskSign", w, 1.12, 0.22, x, -0.98, 0.35, { Color = look.color })
			part("SignEdge", w + 0.12, 1.24, 0.12, x, -0.98, 0.27, { Color = C.white })
			local gui = BoardKit.screen(sign, math.round(w * 100), 112, 0.1)
			icon(gui, id, 58, 56, 0.86, look.color)
			local name = write(
				gui,
				112,
				6,
				w * 100 - 122,
				100,
				look.name,
				math.floor(math.min((w * 100 - 130) / (#look.name * 0.56), 64)),
				C.white
			)
			name.TextXAlignment = Enum.TextXAlignment.Left
			local bulb = part(
				"Bulb",
				0.3,
				0.3,
				0.3,
				x + w / 2 - 0.3,
				-0.28,
				0.4,
				{ Color = C.dark, Shape = Enum.PartType.Ball, Material = NEON }
			)
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = look.color, 9, 0
			light.Parent = part("DeskGlow", 0.1, 0.1, 0.1, x, -3.2, 2.6, { Transparency = 1 })
			local bubble, bubbleText = makeBubble(x)
			local view: DeskView = {
				id = id,
				x = x,
				zone = zone,
				sign = sign,
				bulb = bulb,
				light = light,
				agent = nil,
				handset = nil,
				arm = nil,
				pop = BoardKit.spring(0, 220, 11),
				busy = 0,
				near = BoardKit.spring(0, 260, 22),
				pull = BoardKit.spring(0, 200, 15),
				hint = false,
				bubble = bubble,
				bubbleText = bubbleText,
				bubbleFor = 0,
				count = nil :: any,
				solved = 0,
				screen = nil,
			}
			local front: BasePart
			if id == "lever" then
				-- the oldest trick, as a machine
				front =
					part("Machine", 3.4, 3.5, 1.5, x, floor + 1.75, 1.2, { Color = C.dark, Material = METAL })
				part("MachineTop", 3.6, 0.2, 1.7, x, floor + 3.55, 1.2, { Color = C.steel, Material = METAL })
				part(
					"MachineFoot",
					3.6,
					0.24,
					1.7,
					x,
					floor + 0.12,
					1.2,
					{ Color = C.steel, Material = METAL }
				)
				part("Slit", 0.34, 1.7, 0.06, x + 1.05, floor + 1.9, 1.98, { Color = C.ink })
				local arm = BoardKit.prop(board, "Lever")
				arm.add(
					"Rod",
					Vector3.new(0.18, 0.2, 1.3),
					CFrame.new(0, 0, 0.65),
					{ Color = C.steel, Material = METAL }
				)
				arm.add(
					"Knob",
					Vector3.new(0.72, 0.72, 0.72),
					CFrame.new(0, 0, 1.4),
					{ Color = C.red, Shape = Enum.PartType.Ball }
				)
				view.arm = arm
				local panel = part("Panel", 2.1, 2.2, 0.05, x - 0.5, floor + 2, 1.98, { Color = C.paper })
				local pg = BoardKit.screen(panel, 210, 220)
				write(pg, 0, 8, 210, 50, "DID YOU TRY", 32, C.ink)
				write(pg, 0, 44, 210, 60, "OFF", 58, C.red)
				write(pg, 0, 96, 210, 40, "and", 30, C.soft)
				write(pg, 0, 126, 210, 60, "ON", 58, C.green)
			else
				front = part(
					"DeskFront",
					w - 0.5,
					DESK_TOP - floor,
					0.14,
					x,
					(DESK_TOP + floor) / 2,
					2.05,
					{ Color = C.paper }
				)
				part(
					"DeskTop",
					w - 0.2,
					0.18,
					1.7,
					x,
					DESK_TOP + 0.09,
					1.4,
					{ Color = C.wood, Material = WOOD }
				)
				part("DeskBand", w - 0.5, 0.26, 0.04, x, DESK_TOP - 0.3, 2.14, { Color = look.color })
				for side = -1, 1, 2 do
					part(
						"DeskSide",
						0.14,
						DESK_TOP - floor,
						1.3,
						x + side * (w / 2 - 0.32),
						(DESK_TOP + floor) / 2,
						1.4,
						{ Color = C.paper }
					)
				end
				local top = DESK_TOP + 0.18
				-- screen, seen from behind, with a sticker, and things on the desk
				part("ScreenBack", 1.3, 0.85, 0.1, x + 1.25, top + 0.75, 1.5, { Color = C.dark })
				part(
					"ScreenFoot",
					0.2,
					0.4,
					0.1,
					x + 1.25,
					top + 0.2,
					1.45,
					{ Color = C.steel, Material = METAL }
				)
				part(
					"ScreenPlate",
					0.7,
					0.06,
					0.4,
					x + 1.25,
					top + 0.03,
					1.45,
					{ Color = C.steel, Material = METAL }
				)
				local sticker =
					part("Sticker", 0.5, 0.5, 0.02, x + 1.25, top + 0.78, 1.57, { Color = look.color })
				icon(BoardKit.screen(sticker, 100, 100, 0.2), id, 50, 50, 0.9, look.color)
				part("Mug", 0.3, 0.34, 0.3, x - 1.6, top + 0.17, 1.8, { Color = look.color })
				part(
					"Coffee",
					0.24,
					0.02,
					0.24,
					x - 1.6,
					top + 0.35,
					1.8,
					{ Color = Color3.fromHex("#3A2214") }
				)
				if i % 2 == 1 then
					part("Pot", 0.36, 0.34, 0.36, x + w / 2 - 0.6, top + 0.17, 1.2, { Color = C.white })
					for leaf = -1, 1 do
						BoardKit.part(
							board,
							"Leaf",
							Vector3.new(0.12, 0.62, 0.2),
							CFrame.new(x + w / 2 - 0.6 + leaf * 0.13, top + 0.6, 1.2)
								* CFrame.Angles(0, 0, -leaf * 0.45),
							{ Color = Color3.fromHex("#3FA05A") }
						)
					end
				else
					for k = 0, 2 do
						part(
							"Folder",
							0.7,
							0.1,
							0.5,
							x + w / 2 - 0.7 + k * 0.05,
							top + 0.05 + k * 0.1,
							1.3,
							{ Color = Color3.fromHex(SHIRTS[(i + k) % #SHIRTS + 1]) }
						)
					end
				end
				local agent = BoardKit.prop(board, "Agent" .. id)
				person(
					agent,
					CFrame.new(),
					1.24,
					look.color:Lerp(C.ink, 0.12),
					i * 7 + ctx.random:NextInteger(0, 30),
					true
				)
				view.agent = agent
				local arm = BoardKit.prop(board, "AgentArm" .. id)
				arm.add(
					"Sleeve",
					Vector3.new(0.34, 0.8, 0.4),
					CFrame.new(0, 0.4, 0),
					{ Color = look.color:Lerp(C.ink, 0.12) }
				)
				arm.add(
					"Hand",
					Vector3.new(0.33, 0.28, 0.38),
					CFrame.new(0, 0.92, 0),
					{ Color = Color3.fromHex(SKINS[1]) }
				)
				view.arm = arm
			end
			-- solved calls
			local plate = part(
				"Solved",
				0.95,
				0.62,
				0.05,
				if id == "lever" then x + 1.05 else x,
				if id == "lever" then floor + 0.62 else (DESK_TOP + floor) / 2 - 0.22,
				if id == "lever" then 1.98 else 2.15,
				{ Color = C.ink }
			)
			view.count = write(BoardKit.screen(plate, 95, 62), 0, 0, 95, 62, "0", 52, C.gold)
			front:SetAttribute("Desk", id)
			deskViews[i] = view
		end
	end
	local function deskOf(id: string): DeskView
		for _, view in deskViews do
			if view.id == id then
				return view
			end
		end
		return deskViews[1]
	end

	-- Right side: hold music and the sign -----------------------------------------------------
	local sideX = 9.55
	local boxX, boxY = sideX, if info.outage > 0 then 4.25 else 3.4
	local music: BoardKit.Prop? = nil
	local musicLabel: TextLabel? = nil
	local musicBar: Frame? = nil
	local notes: { { part: BasePart, label: TextLabel, age: number, x: number } } = {}
	if right then
		local prop = BoardKit.prop(board, "MusicBox")
		prop.add("Case", Vector3.new(4.4, 2.5, 0.8), CFrame.new(), { Color = C.woodDark, Material = WOOD })
		prop.add(
			"Front",
			Vector3.new(4.1, 2.2, 0.1),
			CFrame.new(0, 0, 0.4),
			{ Color = Color3.fromHex("#E9DCC3") }
		)
		for side = -1, 1, 2 do
			prop.add(
				"Speaker" .. side,
				Vector3.new(0.12, 1.15, 1.15),
				CFrame.new(side * 1.35, 0.28, 0.47) * CFrame.Angles(0, math.pi / 2, 0),
				{ Color = C.dark, Shape = Enum.PartType.Cylinder }
			)
			prop.add(
				"Cone" .. side,
				Vector3.new(0.14, 0.5, 0.5),
				CFrame.new(side * 1.35, 0.28, 0.49) * CFrame.Angles(0, math.pi / 2, 0),
				{ Color = C.gold, Shape = Enum.PartType.Cylinder }
			)
			prop.add(
				"Foot" .. side,
				Vector3.new(0.4, 0.16, 0.6),
				CFrame.new(side * 1.5, -1.32, 0),
				{ Color = C.ink }
			)
		end
		prop.add(
			"Handle",
			Vector3.new(2, 0.14, 0.2),
			CFrame.new(0, 1.6, 0),
			{ Color = C.steel, Material = METAL }
		)
		prop.add(
			"HandleL",
			Vector3.new(0.14, 0.4, 0.2),
			CFrame.new(-0.95, 1.42, 0),
			{ Color = C.steel, Material = METAL }
		)
		prop.add(
			"HandleR",
			Vector3.new(0.14, 0.4, 0.2),
			CFrame.new(0.95, 1.42, 0),
			{ Color = C.steel, Material = METAL }
		)
		local face =
			prop.add("Face", Vector3.new(4.1, 2.2, 0.02), CFrame.new(0, 0, 0.58), { Transparency = 1 })
		local gui = BoardKit.screen(face, 410, 220)
		write(gui, 135, 46, 140, 40, "M", 60, C.red)
		local label = write(gui, 0, 156, 410, 44, TEXT.music, 38, C.ink)
		musicLabel = label
		UIKit.box(gui, 45, 200, 320, 10, Color3.fromHex("#BFAE8C"), { r = 5, z = 2 })
		musicBar = UIKit.box(gui, 45, 200, 320, 10, C.green, { r = 5, z = 3 })
		prop.pose(CFrame.new(boxX, boxY, 0.6))
		music = prop
		part("BoxShelf", 4.8, 0.16, 1.2, boxX, boxY - 1.48, 0.5, { Color = C.wood, Material = WOOD })
		for i = 1, 6 do
			local bit = part("Note", 0.9, 0.9, 0.02, 0, -40, 0, { Transparency = 1 })
			local text = write(
				BoardKit.screen(bit, 90, 90),
				0,
				0,
				90,
				90,
				if i % 2 == 0 then "♪" else "♫",
				78,
				C.gold
			)
			notes[i] = { part = bit, label = text, age = -i * 0.35, x = (i - 3.5) * 0.5 }
		end
	end
	local sign: BoardKit.Mover? = nil
	local signHome = Vector3.new(sideX, 1.35, 0.9)
	local signDone = false
	local banner: BoardKit.Mover? = nil -- the big sign of the end
	local signText: TextLabel
	if info.outage > 0 then
		part("Hook", 0.14, 0.3, 0.5, sideX, 2.42, 0.4, { Color = C.steel, Material = METAL })
		local prop = BoardKit.prop(board, "HangSign")
		prop.add("Edge", Vector3.new(4.7, 1.5, 0.12), CFrame.new(0, 0, -0.04), { Color = C.red })
		prop.add("Plate", Vector3.new(4.5, 1.3, 0.16), CFrame.new(), { Color = C.gold })
		for side = -1, 1, 2 do
			prop.add(
				"Rope" .. side,
				Vector3.new(0.06, 1.5, 0.06),
				CFrame.new(side * 0.7, 0.98, -0.04) * CFrame.Angles(0, 0, side * 1.02),
				{ Color = C.steel }
			)
		end
		local face =
			prop.add("Face", Vector3.new(4.5, 1.3, 0.02), CFrame.new(0, 0, 0.1), { Transparency = 1 })
		local gui = BoardKit.screen(face, 450, 130)
		write(gui, 0, 14, 450, 66, TEXT.sign, 47, C.ink)
		signText = write(gui, 0, 82, 450, 34, TEXT.signSub, 30, C.soft)
		sign = BoardKit.mover(prop, signHome.X, signHome.Y, signHome.Z, 1)
	end

	-- The cards -------------------------------------------------------------------------------
	local cards: { [number]: CardView } = {}
	local fading: { CardView } = {}
	local answered = 0
	local sameHint = false

	local function makeCard(line: number, call: Logic.Call): CardView
		local prop = BoardKit.prop(board, "Call" .. line)
		local seed = call.id * 5 + #call.text
		local gold = call.vip ~= nil
		local edge =
			prop.add("Edge", Vector3.new(CARD_W, CARD_H, 0.14), CFrame.new(0, 0, -0.06), { Color = C.calm })
		prop.add(
			"Paper",
			Vector3.new(CARD_W - 0.24, CARD_H - 0.24, 0.16),
			CFrame.new(),
			{ Color = if gold then Color3.fromHex("#FFF0C2") else C.paper }
		)
		local tail = prop.add(
			"Tail",
			Vector3.new(0.6, 0.6, 0.12),
			CFrame.new(1.9, -CARD_H / 2, -0.05) * CFrame.Angles(0, 0, math.pi / 4),
			{ Color = C.calm }
		)
		local stage = Color3.fromHex(SHIRTS[seed % #SHIRTS + 1])
		-- a coloured window behind the person
		prop.add(
			"Window",
			Vector3.new(1.86, CARD_H - 0.5, 0.06),
			CFrame.new(-CARD_W / 2 + 1.16, 0, 0.08),
			{ Color = stage:Lerp(C.white, 0.62) }
		)
		local who = person(
			prop,
			CFrame.new(-CARD_W / 2 + 1.14, -0.72, 0.42) * CFrame.Angles(0, 0.18, 0),
			1.12,
			if gold then C.ink else stage,
			seed,
			false
		)
		if gold then
			prop.add(
				"Tie",
				Vector3.new(0.18, 0.6, 0.04),
				CFrame.new(-CARD_W / 2 + 1.18, -0.6, 0.76),
				{ Color = C.gold }
			)
			local star = prop.add(
				"Vip",
				Vector3.new(1.3, 0.52, 0.08),
				CFrame.new(-CARD_W / 2 + 1.16, -CARD_H / 2 + 0.36, 0.86),
				{ Color = C.gold }
			)
			write(BoardKit.screen(star, 130, 52), 0, 0, 130, 52, TEXT.vip, 46, C.ink)
		end
		local face = prop.add(
			"Text",
			Vector3.new(3.55, CARD_H - 0.4, 0.02),
			CFrame.new(CARD_W / 2 - 1.96, 0, 0.1),
			{ Transparency = 1 }
		)
		local gui = BoardKit.screen(face, 355, 290)
		local label = UIKit.label({
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.fromOffset(343, 240),
			Text = call.text,
			TextColor3 = C.ink,
			TextSize = textSize(call.text),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			bold = true,
			Parent = gui,
		})
		local track = UIKit.box(gui, 8, 262, 336, 16, Color3.fromHex("#E4DDCD"), { r = 8 })
		track.Visible = info.patience ~= nil
		local bar = UIKit.box(track, 0, 0, 336, 16, C.calm, { r = 8, z = 2 })
		local x = lineX[line]
		local move = BoardKit.mover(prop, x + 1.9, SHELF_Y + 0.7, 0.6, 0.05)
		local view: CardView = {
			call = call,
			line = line,
			move = move,
			home = Vector3.new(x, LINE_Y, CARD_Z),
			person = who,
			text = label,
			bar = bar,
			edge = edge,
			tail = tail,
			state = "waiting",
			born = clock,
			shownMood = -1,
			bump = 0,
		}
		local model = prop.model
		model:SetAttribute("Desk", call.desk)
		model:SetAttribute("Text", call.text)
		model:SetAttribute("Outage", call.outage)
		model:SetAttribute("Vip", gold)
		model:SetAttribute("State", "waiting")
		return view
	end
	local function goHome(view: CardView)
		local h = view.home
		view.move.go(h.X, h.Y, h.Z, 1)
		view.move.yaw.goal, view.move.pitch.goal, view.move.roll.goal = 0, 0, 0
	end
	local function setState(view: CardView, state: string)
		view.state = state
		view.move.prop.model:SetAttribute("State", state)
	end
	local function dismiss(view: CardView, x: number, y: number, z: number)
		setState(view, "gone")
		if cards[view.line] == view then
			cards[view.line] = nil :: any
		end
		view.born = clock
		view.move.go(x, y, z, 0.03)
		table.insert(fading, view)
	end
	local function say(desk: DeskView, text: string)
		desk.bubbleText.Text = text
		desk.bubbleText.TextSize = math.clamp(math.floor(410 / (#text * 0.46)), 24, 40)
		desk.bubbleFor = 1.7
		desk.bubble.go(desk.x, -5.72, 2.75, 1)
	end
	local function mood(view: CardView)
		local call = view.call
		local value = math.clamp(call.mood, 0, 1)
		if math.abs(value - view.shownMood) < 0.01 then
			return
		end
		view.shownMood = value
		local color = if value > 0.6
			then C.warm:Lerp(C.calm, (value - 0.6) / 0.4)
			else C.hot:Lerp(C.warm, value / 0.6)
		view.edge.Color, view.tail.Color = color, color
		view.bar.BackgroundColor3 = color
		view.bar.Size = UDim2.fromOffset(math.max(336 * value, 1), 16)
		view.person.head.Color = view.person.skin:Lerp(C.hot, (1 - value) * 0.75)
		-- the mouth: a smile, a line, a shout
		local shout = math.clamp((0.45 - value) / 0.45, 0, 1)
		view.person.smile.Visible = value > 0.72
		view.person.mouth.Visible = value <= 0.72
		view.person.mouth.Size = UDim2.fromOffset(28 - shout * 4, 6 + shout * 20)
		for i, eye in view.person.eyes do
			eye.Rotation = (if i == 1 then 1 else -1) * (1 - value) * -28
			eye.Size = UDim2.fromOffset(9 + shout * 4, 13 - (1 - value) * 5)
		end
	end

	-- What happens ----------------------------------------------------------------------------
	local finale: () -> ()
	local function counted()
		showCount()
		ctx.progress(session.done / #session.queue)
		if Logic.over(session) and not over then
			over = true
			ctx.after(0.5, finale)
		end
	end
	local function flowShow()
		for i, dot in flowDots do
			local on = i <= session.streak
			UIKit.tween(dot, 0.15, {
				BackgroundColor3 = if not on
					then Color3.fromHex("#2A323B")
					elseif Logic.flow(session) then C.gold
					else C.green,
			})
		end
		ledTitle.Text = if Logic.flow(session) then string.format(TEXT.flow, session.streak) else TEXT.title
	end
	local function solved(view: CardView, desk: DeskView)
		answered += 1
		desk.solved += 1
		desk.count.Text = tostring(desk.solved)
		desk.busy = 1.5
		desk.pop.speed += 9
		desk.hint = false
		local text = choose(TEXT.answers[desk.id])
		say(desk, text)
		ctx.good(nil)
		if desk.id == "lever" then
			desk.pull.goal = 1
			ctx.after(0.16, function()
				Bus.fire("Sound", "locked")
				spark(
					desk.x + 0.9,
					-5,
					{ count = 14, speed = 320, life = 0.5, size = 7, colors = { C.gold, C.white } }
				)
			end)
			ctx.after(0.45, function()
				desk.pull.goal = 0
				Bus.fire("Sound", "upgrade")
			end)
		else
			ctx.after(0.12, function()
				Bus.fire("Sound", "plug")
			end)
		end
		spark(desk.x, -3, {
			count = 12,
			speed = 260,
			life = 0.5,
			size = 7,
			colors = { DESKS[desk.id].color, C.white, C.gold },
		})
		dismiss(view, desk.x, DESK_TOP + 0.9, 1.9)
		flowShow()
		if session.streak == Logic.FLOW then
			Bus.fire("Sound", "cheer")
			for _, one in deskViews do
				one.pop.speed += 12
			end
		end
		counted()
	end
	local function changeMind(view: CardView)
		local call = view.call
		view.text.Text = call.text
		view.text.TextSize = textSize(call.text)
		view.move.prop.model:SetAttribute("Desk", call.desk)
		view.move.prop.model:SetAttribute("Text", call.text)
		view.bump = 1
		view.move.size.speed = 9
		Bus.fire("Sound", "beep")
		local x, y = view.move.x.value, view.move.y.value
		spark(x, y, { count = 10, speed = 260, life = 0.5, size = 7, colors = { C.gold, C.white } })
	end

	local function deskUnder(at: Vector2): DeskView?
		local best: DeskView?, near = nil, math.huge
		for _, desk in deskViews do
			local far = math.abs(at.X - desk.x)
			if far < near then
				best, near = desk, far
			end
		end
		local wide = if gloves then 4 else deskViews[1].zone.Size.X / 2 + 0.3
		if best and near < wide and at.Y < (if gloves then 0.8 else -0.1) then
			return best
		end
		return nil
	end
	local function overNotice(at: Vector2): boolean
		return at.Y > (if gloves then 3.6 else 4.3) and math.abs(at.X - bannerX) < bannerW / 2 + 1.5
	end

	local function cardAt(): CardView?
		local at = board.hit(CARD_Z)
		for _, view in cards do
			if
				view.state == "waiting"
				and math.abs(at.X - view.home.X) < CARD_W / 2
				and math.abs(at.Y - view.home.Y) < CARD_H / 2 + 0.1
			then
				return view
			end
		end
		return nil
	end
	local function onSign(): boolean
		local at = board.hit(signHome.Z)
		return sign ~= nil
			and not signDone
			and math.abs(at.X - signHome.X) < 2.4
			and math.abs(at.Y - signHome.Y) < 0.85
	end
	local function onBox(): boolean
		local at = board.hit(1)
		return music ~= nil and math.abs(at.X - boxX) < 2.2 and math.abs(at.Y - boxY) < 1.3
	end
	local function playMusic()
		if not music or over then
			return
		end
		if Logic.play(session) then
			ctx.status(TEXT.musicPlay)
			ctx.after(Logic.MUSIC, function()
				if not signDone and not over then
					ctx.status(if sameHint then TEXT.same else TEXT.start[ctx.level])
				end
			end)
			Bus.fire("Sound", "done")
			for i = 1, 5 do
				ctx.after(i * 0.9, function()
					Bus.fire("Sound", if i % 2 == 0 then "coin" else "upgrade")
				end)
			end
		else
			ctx.status(TEXT.musicBusy)
			Bus.fire("Sound", "buzz")
		end
	end
	local function dropSign()
		signHeld = false
		local mover = sign :: BoardKit.Mover
		if overNotice(board.hit(1)) then
			local answer = Logic.hang(session)
			if answer == "ok" then
				signDone = true
				-- on the left, the middle belongs to the little messages of the game
				mover.go(bannerX - 5.9, 5.2, 1.2, 1.18)
				ledTitle.Visible = false
				signText.Text = string.format(TEXT.down, session.system or "")
				mover.roll.speed = 160
				Bus.fire("Sound", "locked")
				Bus.fire("Sound", "promotion")
				ctx.good(nil)
				ctx.status(string.format(TEXT.hung, session.system or ""))
				spark(
					bannerX - 5.9,
					5,
					{ count = 30, speed = 480, life = 0.9, size = 9, colors = { C.gold, C.white, C.red } }
				)
				return
			end
			ctx.mistake(TEXT.early)
			flowShow()
		else
			Bus.fire("Sound", "step")
		end
		mover.go(signHome.X, signHome.Y, signHome.Z, 1)
		mover.roll.speed = 120
	end
	local function drop()
		if signHeld then
			dropSign()
			return
		end
		local view = held
		if not view then
			return
		end
		held = nil
		view.call.held = false
		local desk = deskUnder(board.hit(1.5))
		if not desk then
			setState(view, "waiting")
			goHome(view)
			Bus.fire("Sound", "step")
			return
		end
		local answer = Logic.give(session, view.line, desk.id)
		if answer == "ok" then
			solved(view, desk)
		elseif answer == "changed" then
			setState(view, "waiting")
			changeMind(view)
			goHome(view)
		else
			setState(view, "waiting")
			goHome(view)
			view.move.yaw.speed = 500
			ctx.mistake(TEXT.wrong[desk.id])
			flowShow()
			if not ctx.exam then
				deskOf(view.call.desk).hint = true
			end
		end
	end

	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if over or input.UserInputType ~= Enum.UserInputType.MouseButton1 or held or signHeld then
			return
		end
		local view = cardAt()
		if view then
			held = view
			view.call.held = true
			setState(view, "held")
			view.bump = 0
			Bus.fire("Sound", "click")
			-- the VIP thinks again as soon as he is on his way
			if view.call.vip and #view.call.vip > 0 then
				ctx.after(0.45, function()
					if held == view and Logic.change(view.call) then
						changeMind(view)
					end
				end)
			end
		elseif onSign() then
			signHeld = true
			Bus.fire("Sound", "click")
		elseif onBox() then
			playMusic()
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			drop()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		local view = held
		if view then
			held = nil
			view.call.held = false
			setState(view, "waiting")
			goHome(view)
		elseif signHeld and sign then
			signHeld = false
			sign.go(signHome.X, signHome.Y, signHome.Z, 1)
		end
	end)
	ctx.key(Enum.KeyCode.M, playMusic)

	local function rules(delta: number)
		if over then
			return
		end
		for _, event in Logic.step(session, delta) do
			local call, line = event.call, event.line
			if event.kind == "arrive" then
				local view = makeCard(line, call)
				cards[line] = view
				phones[line].ring = 0.9
				Bus.fire("Sound", "phone")
				ctx.after(0.25, function()
					if view.state == "waiting" then
						goHome(view)
					end
				end)
				if call.outage and not session.sign and not sameHint then
					local many = 0
					for _, other in session.queue do
						if other.id <= call.id and other.outage then
							many += 1
						end
					end
					if many >= 3 then
						sameHint = true
						ctx.status(TEXT.same)
					end
				end
			else
				local view = cards[line]
				if not view then
					continue
				end
				if event.kind == "gone" then
					ctx.mistake(TEXT.gone)
					view.move.roll.speed = 300
					dismiss(view, view.home.X + 1.9, SHELF_Y + 0.3, 0.4)
				else
					ctx.good(TEXT.known)
					spark(view.home.X, view.home.Y, {
						count = 14,
						speed = 300,
						life = 0.6,
						size = 8,
						colors = { C.green, C.white, C.gold },
					})
					dismiss(view, view.home.X, 5.4, 0.6)
				end
				flowShow()
				counted()
			end
		end
		-- level 1 shows the way when somebody waits for long
		if ctx.level == 1 and not ctx.exam then
			for _, view in cards do
				if view.call.waited > 8 then
					deskOf(view.call.desk).hint = true
				end
			end
		end
	end

	-- Every frame, also behind the result card ------------------------------------------------
	local lastX, lastY = 0, 0
	local function frame(delta: number)
		clock += delta
		local flow = Logic.flow(session) or over
		for line, phone in phones do
			phone.ring = math.max(phone.ring - delta, 0)
			local view = cards[line]
			local busy = view ~= nil and view.state ~= "gone"
			local shake = if phone.ring > 0 and not calm then math.sin(clock * 70) else 0
			local up = if busy then 0.12 else 0
			phone.base.pose(CFrame.new(phone.x, SHELF_Y, 0.6) * CFrame.Angles(0, 0, shake * 0.06))
			phone.handset.pose(
				CFrame.new(phone.x, SHELF_Y + 0.6 + up + math.abs(shake) * 0.1, 0.5)
					* CFrame.Angles(0, 0, shake * 0.14)
			)
			phone.lamp.Color = if phone.ring > 0 and clock * 8 % 1 < 0.5
				then C.gold
				elseif busy then (view :: CardView).edge.Color
				else C.dark
		end
		for _, view in cards do
			mood(view)
			view.bump = math.max(view.bump - delta * 1.4, 0)
			if view.state == "waiting" and clock - view.born > 0.6 and not calm then
				-- angry callers tremble
				local rage = math.clamp((0.45 - view.call.mood) / 0.45, 0, 1)
				local sway = if session.music > 0 then math.sin(clock * 5 + view.line) * 3 else 0
				view.move.roll.goal = sway + math.sin(clock * 38 + view.line) * rage * 1.6
				view.move.awake = true
			end
			view.move.update(delta, calm)
		end
		for i = #fading, 1, -1 do
			local view = fading[i]
			view.move.update(delta, calm)
			if clock - view.born > 0.5 then
				view.move.prop.model:Destroy()
				table.remove(fading, i)
			end
		end
		local floor = board.floor + 0.16
		for i, desk in deskViews do
			local near = BoardKit.step(desk.near, delta)
			desk.busy = math.max(desk.busy - delta, 0)
			BoardKit.step(desk.pop, delta)
			if desk.pop.value < 0 then
				desk.pop.value, desk.pop.speed = 0, math.abs(desk.pop.speed) * 0.35
			end
			local look = DESKS[desk.id]
			local pulse = if desk.hint then 0.5 + 0.5 * math.sin(clock * 7) else 0
			local beat = if flow and not calm then math.max(0, 1 - (clock * 2 + i * 0.5) % 1 * 1.6) else 0
			desk.sign.Color =
				look.color:Lerp(C.white, math.clamp(near * 0.25 + pulse * 0.35 + beat * 0.12, 0, 0.6))
			desk.light.Brightness = 0.25
				+ near * 1.4
				+ pulse * 1.8
				+ (if desk.busy > 0 then 1.2 else 0)
				+ beat * 0.5
			desk.bulb.Color = if desk.busy > 0
				then C.green
				elseif desk.hint then C.gold:Lerp(C.dark, pulse)
				else C.dark
			local agent = desk.agent
			if agent then
				local bob = if calm then 0 else math.sin(clock * 2 + i * 1.7) * 0.03 + beat * 0.14
				local y = DESK_TOP + 0.72 + desk.pop.value * 0.35 + near * 0.12 + bob
				local tilt = if desk.busy > 0 and not calm then math.sin(clock * 13) * 0.05 else 0
				local body = CFrame.new(desk.x - 0.35, y, 0.75) * CFrame.Angles(0, near * -0.1, tilt)
				agent.pose(body)
				local arm = desk.arm
				if arm then
					-- hangs down, points up for a new card, waves in the end
					local raise = math.clamp(
						math.max(near, if desk.busy > 0 then 0.85 else 0, if over then 1 else 0),
						0,
						1
					)
					local wave = if (over or near > 0.5) and not calm
						then math.sin(clock * 11 + i) * 0.3
						else 0
					arm.pose(
						body
							* CFrame.new(0.8, 0.45 - (1 - raise) * 0.05, 0.1)
							* CFrame.Angles(0, 0, -(math.pi * 0.98 * (1 - raise) + 0.25 * raise + wave))
					)
				end
			elseif desk.arm then
				BoardKit.step(desk.pull, delta)
				local angle = 0.75 - 1.5 * desk.pull.value + near * 0.12
				desk.arm.pose(CFrame.new(desk.x + 1.05, floor + 1.9, 1.75) * CFrame.Angles(-angle, 0, 0))
			end
			if desk.bubbleFor > 0 then
				desk.bubbleFor -= delta
				if desk.bubbleFor <= 0 then
					desk.bubble.go(desk.x, -5.2, 2.2, 0.01)
				end
			end
			desk.bubble.update(delta, calm)
		end
		if music and musicLabel and musicBar then
			local on = session.music > 0
			local thump = if on and not calm then 1 + 0.035 * math.abs(math.sin(clock * 8)) else 1
			music.pose(
				CFrame.new(boxX, boxY, 0.6)
					* CFrame.Angles(0, 0, if on and not calm then math.sin(clock * 8) * 0.025 else 0),
				thump
			)
			musicLabel.Text = if on then TEXT.musicOn else TEXT.music
			local ready = 1 - session.rest / Logic.MUSIC_REST
			musicBar.Size =
				UDim2.fromOffset(math.max(320 * (if on then session.music / Logic.MUSIC else ready), 1), 10)
			musicBar.BackgroundColor3 = if on then C.gold elseif ready >= 1 then C.green else C.steel
			for i, note in notes do
				note.age += delta
				if note.age > 2 then
					note.age = 0
				end
				local show = on and note.age > 0 and note.age < 2
				note.label.TextTransparency = if show then math.clamp(note.age - 1, 0, 1) else 1
				if show then
					-- they fly over to the callers
					local t = note.age / 2
					note.part.CFrame = board.at
						* CFrame.new(
							boxX - 1.5 - t * 13 + note.x,
							boxY - 0.3 + math.sin(t * 9 + i) * 0.7,
							2.1
						)
						* CFrame.Angles(0, 0, math.sin(clock * 4 + i) * 0.3)
				end
			end
		end
		if banner then
			banner.update(delta, calm)
		end
		if sign then
			if not signDone and not signHeld and sameHint and not calm then
				sign.roll.goal = math.sin(clock * 6) * 4
				sign.awake = true
			elseif signDone or signHeld then
				sign.roll.goal = 0
			end
			sign.update(delta, calm)
		end
		if Logic.flow(session) and not over then
			for i, dot in flowDots do
				dot.BackgroundColor3 = C.gold:Lerp(C.white, math.max(0, math.sin(clock * 8 - i * 0.7)) * 0.6)
			end
		end
	end
	local connection = RunService.RenderStepped:Connect(frame)
	ctx.cleanup(function()
		connection:Disconnect()
	end)

	local hovered: CardView? = nil
	ctx.every(function(delta: number)
		rules(math.min(delta, 0.1))
		-- hover
		local now = if held or signHeld or over then nil else cardAt()
		if now ~= hovered then
			if hovered and hovered.state == "waiting" then
				goHome(hovered)
			end
			hovered = now
			if now and clock - now.born > 0.5 then
				now.move.go(now.home.X, now.home.Y + 0.08, now.home.Z + 0.4, 1.03)
			end
		end
		local near: DeskView? = nil
		local view = held
		if view then
			local at = board.hit(1.5)
			near = deskUnder(at)
			local eye = board.eye()
			local k = (eye.Z - HELD_Z) / (eye.Z - 1.5)
			local x, y = eye.X + (at.X - eye.X) * k, eye.Y + (at.Y - eye.Y) * k
			-- small enough to see the desks, held a little above the mouse
			view.move.go(x, y + 0.55, HELD_Z, 0.62)
			if not calm then
				view.move.yaw.goal = math.clamp((at.X - lastX) / math.max(delta, 1 / 240) * 0.8, -24, 24)
				view.move.pitch.goal = math.clamp(-(at.Y - lastY) / math.max(delta, 1 / 240) * 0.6, -16, 16)
				view.move.roll.goal = math.clamp((at.X - lastX) / math.max(delta, 1 / 240) * 0.3, -9, 9)
			end
			lastX, lastY = at.X, at.Y
		elseif signHeld and sign then
			local at = board.hit(1.5)
			local eye = board.eye()
			local k = (eye.Z - 2.4) / (eye.Z - 1.5)
			sign.go(eye.X + (at.X - eye.X) * k, eye.Y + (at.Y - eye.Y) * k, 2.4, 1.05)
			local hot = overNotice(at)
			ledTitle.Text = TEXT.notice
			notice.Color = if hot then C.gold else C.red
		end
		if not signHeld and notice.Color ~= C.dark then
			notice.Color = C.dark
			flowShow()
		end
		for _, desk in deskViews do
			local goal = if desk == near then 1 else 0
			if desk.near.goal ~= goal then
				desk.near.goal = goal
				if goal == 1 then
					Bus.fire("Sound", "step")
				end
			end
		end
	end)

	-- The best sound of the day: nothing --------------------------------------------------------
	finale = function()
		board.folder:SetAttribute("Over", true)
		ctx.status(TEXT.quiet)
		Bus.fire("Sound", "promotion")
		ledCount.Text = ""
		for i, dot in flowDots do
			dot.BackgroundColor3 = C.green
			dot.Visible = i > 0
		end
		local prop = BoardKit.prop(board, "Silence")
		prop.add(
			"Edge",
			Vector3.new(13.4, 3.2, 0.2),
			CFrame.new(0, 0, -0.08),
			{ Color = C.green, Material = NEON }
		)
		prop.add("Plate", Vector3.new(13.1, 2.9, 0.26), CFrame.new(), { Color = C.ink })
		local face =
			prop.add("Face", Vector3.new(13.1, 2.9, 0.02), CFrame.new(0, 0, 0.15), { Transparency = 1 })
		local gui = BoardKit.screen(face, 655, 145) -- half the pixels, so that the letters may be twice as big
		local big = write(gui, 0, 0, 655, 145, TEXT.silence, 96, C.white)
		local mover = BoardKit.mover(prop, bannerX, 10, 1.6, 1)
		mover.go(bannerX, 2.5, 1.6, 1)
		mover.roll.speed = 60
		banner = mover
		ctx.after(2.2, function()
			big.Text = TEXT.last
			big.TextSize = 72
			big.TextColor3 = C.gold
			mover.size.speed = 2.5
			mover.awake = true
		end)
		for k = 1, 3 do
			ctx.after(0.25 + k * 0.22, function()
				spark(bannerX + (k - 2) * 5, 3.6, {
					count = 22,
					speed = 520,
					life = 1.2,
					size = 10,
					up = true,
					gravity = 640,
					colors = { C.gold, C.white, C.green, C.red },
				})
			end)
		end
		for i, desk in deskViews do
			desk.hint = false
			ctx.after(i * 0.07, function()
				desk.pop.speed += 13
				desk.busy = 9
				spark(desk.x, -2.4, {
					count = 14,
					speed = 460,
					life = 1,
					size = 9,
					up = true,
					gravity = 700,
					colors = { DESKS[desk.id].color, C.white, C.gold },
				})
			end)
		end
		ctx.after(0.9, function()
			Bus.fire("Sound", "cheer")
		end)
		-- one last ring
		ctx.after(1.6, function()
			phones[2].ring = 0.7
			Bus.fire("Sound", "phone")
		end)
		ctx.after(2.2, function()
			ctx.status(TEXT.last)
			for _, desk in deskViews do
				desk.pop.speed += 7
			end
		end)
		ctx.after(3, ctx.finish)
	end

	ctx.progress(0)
	flowShow()
	ctx.status(TEXT.start[ctx.level])
end

return { play = play } :: TaskCtx.Task
