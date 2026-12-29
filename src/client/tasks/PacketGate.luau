--!strict
--[[
Packet Gate: the firewall as a border control. Rules and texts: shared/tasks/PacketGateLogic.
On the Board: the rules on the left, the label of the packet in the middle, the rack with the tunnel on the right,
the queue on the belt below the rules, the packet at the gate on two trap doors, two big buttons.
For the robot: the folder has the attributes Phase (wait, ready, end) and Packet (id at the gate), Scanned, Left;
parts ButtonOut and ButtonIn, models Packet<id> with a Body and the attributes Allowed and Odd.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("PacketGateLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = "Compare the label with the rules. A keeps out, D lets in.",
	glows = "This rule decides. Look at the line that glows.",
	allFine = "Every rule is fine with this one.",
	joins = "One more rule, fresh from the printer.",
	change = "New rules! Forget the old ones.",
	odd = "Looks odd? Hold S, or hold the mouse on the packet: the lamp shows the truth.",
	oddExam = "Looks odd? Hold S.",
	left = "%d packets in the queue.",
	last = "The last one for today.",
	paid = "The lamp says: %s.",
	real = "Nothing hidden. It only looks odd.",
	combo = { [5] = "Like a machine!", [10] = "The queue loves you!", [15] = "Border boss!" },
	closing = "Feierabend. The gate closes ...",
	tiny = "Oh. There is one more.",
	badge = "Everybody inside is happy. Even the small one.",
}
local hex = Color3.fromHex
local COLORS = {
	wall = hex("#1B2129"),
	wallLine = hex("#2A323D"),
	body = hex("#39424E"),
	bodyDark = hex("#222932"),
	steel = hex("#98A1AD"),
	steelDark = hex("#565E69"),
	belt = hex("#15181C"),
	belt2 = hex("#2C333C"),
	red = hex("#E4003B"),
	green = hex("#3DD68C"),
	blue = hex("#4AA3FF"),
	yellow = hex("#FFC83D"),
	violet = hex("#A66BFF"),
	paper = hex("#F6F0E1"),
	paperDark = hex("#E3D8BE"),
	ink = hex("#22262C"),
	inkSoft = hex("#7A7466"),
	white = hex("#FFFFFF"),
	black = hex("#07090B"),
	hair = hex("#3B2418"),
	portal = hex("#5CF2C0"),
}
local STAMP = {
	green = hex("#1FA45F"),
	blue = hex("#2476D8"),
	red = hex("#D22B3F"),
	none = hex("#B3AA97"),
} :: { [string]: Color3 }
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local CENTER, LEFT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Left

local BELT = -3.2 -- top of the belt, studs
local GATE_Z = 1
local LINE_X, LINE_STEP, LINE_SCALE = -3.75, 1.95, 0.62
local LINE_COUNT = 4
local START_X = -13.2
local PORTAL = Vector3.new(8.1, -1.45, 0.3)
local CARD = Vector3.new(0, 3.35, 0.9)
local BUTTON_X, BUTTON_Y = 6, -5.1
local BUTTON_W, BUTTON_H = 5.4, 1.9
local PULL = 2.2 -- how far a packet is dragged for a decision

type Props = { [string]: any }
type Actor = {
	id: number,
	prop: BoardKit.Prop,
	w: number,
	x: number,
	goal: number,
	speed: number,
	mode: string, -- line, in, gate, pass, fall, back
	t: number,
	step: number, -- phase of the legs
	lean: BoardKit.Spring,
	jump: BoardKit.Spring,
	mood: (name: string) -> (),
	look: (x: number, y: number) -> (),
	blink: number,
	lids: { Frame },
	sweat: Frame?,
	hair: BoardKit.Spring?, -- 0 = on, 1 = fell off
	good: boolean,
	from: Vector3,
}

local function label(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3,
	props: Props?
): TextLabel
	local all: Props = {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = text,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = false,
		TextXAlignment = LEFT,
		TextYAlignment = Enum.TextYAlignment.Center,
		bold = true,
	}
	for key, value in props or {} do
		all[key] = value
	end
	all.Parent = parent
	return UIKit.label(all)
end
local box = UIKit.box

-- Small pictures, drawn in a square of 100 --------------------------------------------------

local function emblem(parent: Instance, kind: string, x: number, y: number, size: number, z: number?): Frame
	local holder = box(parent, x, y, size, size, COLORS.white, { c = true, t = 1, z = z or 3 })
	local k = size / 100
	local ink, soft, red = COLORS.ink, hex("#8C95A3"), COLORS.red
	local function b(bx: number, by: number, w: number, h: number, color: Color3, o: any?)
		local options = o or {}
		options.c = true
		if options.r then
			options.r *= k
		end
		if options.sw then
			options.sw = math.max(options.sw * k, 1)
		end
		options.z = options.z or 3
		return box(holder, bx * k, by * k, w * k, h * k, color, options)
	end
	if kind == "mail" then
		b(50, 50, 88, 62, COLORS.white, { r = 8, stroke = ink, sw = 6 })
		b(33, 42, 48, 6, ink, { rot = 38 })
		b(67, 42, 48, 6, ink, { rot = -38 })
	elseif kind == "cat" then
		b(30, 26, 26, 26, ink, { rot = 45, r = 4 })
		b(70, 26, 26, 26, ink, { rot = 45, r = 4 })
		b(50, 54, 74, 60, ink, { r = 28 })
		b(35, 50, 13, 16, COLORS.yellow, { rr = 0.5 })
		b(65, 50, 13, 16, COLORS.yellow, { rr = 0.5 })
		b(50, 65, 10, 7, hex("#FF8FA3"), { rr = 0.5 })
	elseif kind == "backup" then
		for i = 0, 2 do
			b(50, 24 + i * 26, 80, 20, ink, { r = 6 })
			b(26, 24 + i * 26, 9, 9, COLORS.green, { rr = 0.5 })
		end
	elseif kind == "update" then
		b(50, 60, 20, 52, ink, { r = 4 })
		b(38, 34, 44, 16, ink, { rot = -45, r = 4 })
		b(62, 34, 44, 16, ink, { rot = 45, r = 4 })
	elseif kind == "print" then
		b(50, 24, 50, 32, COLORS.white, { stroke = ink, sw = 5 })
		b(50, 52, 86, 40, ink, { r = 8 })
		b(50, 76, 54, 34, COLORS.white, { stroke = ink, sw = 5 })
		b(50, 74, 34, 5, soft)
	elseif kind == "photo" then
		b(50, 50, 88, 70, hex("#8FD3FF"), { r = 6, stroke = COLORS.white, sw = 8 })
		b(70, 34, 18, 18, COLORS.yellow, { rr = 0.5 })
		b(38, 66, 34, 34, hex("#3C8D5A"), { rot = 45 })
		b(50, 80, 84, 14, hex("#3C8D5A"))
	elseif kind == "invoice" then
		b(50, 50, 62, 86, COLORS.white, { stroke = ink, sw = 6 })
		b(50, 26, 36, 8, red)
		b(50, 44, 40, 6, soft)
		b(50, 58, 40, 6, soft)
		b(60, 74, 20, 9, ink)
	elseif kind == "list" then
		b(50, 50, 84, 74, COLORS.white, { r = 6, stroke = ink, sw = 6 })
		b(50, 24, 80, 18, hex("#1FA45F"))
		b(38, 56, 5, 56, ink)
		b(50, 50, 80, 5, ink)
		b(50, 68, 80, 5, ink)
	elseif kind == "voice" then
		b(50, 36, 34, 56, ink, { rr = 0.5 })
		b(50, 72, 8, 24, ink)
		b(50, 86, 42, 8, ink, { r = 4 })
	else -- meeting
		b(50, 54, 82, 72, COLORS.white, { r = 8, stroke = ink, sw = 6 })
		b(50, 28, 82, 20, red, { r = 6 })
		b(36, 54, 14, 12, soft)
		b(58, 54, 14, 12, soft)
		b(36, 74, 14, 12, soft)
		b(58, 74, 14, 12, ink)
	end
	return holder
end

local function stampPicture(parent: Instance, stamp: string, x: number, y: number, size: number): Frame
	local color = STAMP[stamp]
	local holder = box(parent, x, y, size, size, color, { c = true, t = 1, z = 4 })
	local k = size / 200
	local function b(bx: number, by: number, w: number, h: number, options: any)
		options.c, options.z = true, 4
		return box(holder, bx * k, by * k, w * k, h * k, color, options)
	end
	if stamp == "none" then
		-- an empty dashed place
		for i = 0, 11 do
			local a = i * math.pi / 6
			b(100 + 78 * math.cos(a), 100 + 78 * math.sin(a), 24, 7, { rot = math.deg(a) + 90, t = 0.3 })
		end
		label(
			holder,
			"no stamp",
			0,
			70 * k,
			size,
			60 * k,
			40 * k,
			color,
			{ TextXAlignment = CENTER, ZIndex = 4 }
		)
		return holder
	end
	b(100, 100, 180, 180, { rr = 0.5, t = 1, stroke = color, sw = 12 * k })
	b(100, 100, 146, 146, { rr = 0.5, t = 1, stroke = color, sw = 4 * k })
	-- a shape for each colour, so nobody has to trust colours alone
	if stamp == "green" then
		b(80, 84, 44, 16, { rot = 45, r = 3 * k })
		b(112, 74, 72, 16, { rot = -50, r = 3 * k })
	elseif stamp == "blue" then
		for i = 0, 3 do
			b(100, 76, 16, 66, { rot = i * 45, r = 3 * k })
		end
	else
		b(100, 76, 70, 18, { r = 3 * k })
		b(100, 76, 18, 62, { r = 3 * k, rot = 0, t = 1 })
		b(100, 52, 40, 9, { r = 3 * k })
		b(100, 100, 40, 9, { r = 3 * k })
	end
	label(holder, string.upper(stamp), 0, 116 * k, size, 50 * k, 46 * k, color, {
		TextXAlignment = CENTER,
		ZIndex = 4,
	})
	return holder
end

local function play(ctx: TaskCtx.Ctx)
	local info = Logic.levels[ctx.level]
	local function rand(): number
		return ctx.random:NextNumber()
	end
	local round = Logic.deal(ctx.level, rand)
	local still = ctx.reducedMotion
	local board = BoardKit.open(ctx, 6.4, 3.4, 2)
	local folder = board.folder
	ctx.camera(BoardKit.view(board, 0.62, 5.6), 0.6)

	local function part(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		props: Props?
	): BasePart
		return BoardKit.part(board, name, Vector3.new(w, h, d), CFrame.new(x, y, z), props)
	end
	-- a round plate that looks at the player
	local function disc(
		name: string,
		wide: number,
		deep: number,
		x: number,
		y: number,
		z: number,
		props: Props
	)
		props.Shape = Enum.PartType.Cylinder
		return BoardKit.part(
			board,
			name,
			Vector3.new(deep, wide, wide),
			CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0),
			props
		)
	end
	local function spark(x: number, y: number, how: any)
		local at = BoardKit.toStage(ctx, board, Vector3.new(x, y, 1.2))
		UIKit.burst(ctx.stage, at.X, at.Y, how)
	end
	local function lamp(
		x: number,
		y: number,
		z: number,
		color: Color3,
		range: number,
		bright: number
	): PointLight
		local holder = part("Lamp", 0.2, 0.2, 0.2, x, y, z, { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color, light.Shadows = range, bright, color, false
		light.Parent = holder
		return light
	end

	local clock = 0
	local over = false

	-- The hall --------------------------------------------------------------------------------
	local lamps = {
		lamp(-6, 3, 8, hex("#FFF1E0"), 26, 1.5),
		lamp(6, 3, 8, hex("#E6F0FF"), 24, 0.9),
		lamp(0, -2.4, 5.5, hex("#FFF1E0"), 13, 0.7),
	}
	part("Wall", 22.9, 9.4, 0.2, 0, 1.4, -0.55, { Color = COLORS.wall })
	for i = 0, 8 do
		part("Seam", 0.06, 9.2, 0.06, -11.2 + i * 2.8, 1.4, -0.42, { Color = COLORS.wallLine })
	end
	part("TopRail", 22.9, 0.24, 0.5, 0, 6.05, -0.3, { Color = COLORS.steelDark, Material = METAL })
	part("RedLine", 22.9, 0.08, 0.1, 0, 5.86, -0.1, { Color = COLORS.red, Material = NEON })

	-- The machine under the belt, with the shaft in the middle
	local low = board.floor
	local tall = BELT - 0.25 - low
	for _, side in { -1, 1 } do
		local x, w = side * 6.7, 9.5
		part("Body", w, tall, 1.6, x, low + tall / 2, 0.35, { Color = COLORS.body, Material = METAL })
		part("Skirt", w, 0.5, 1.7, x, low + 0.25, 0.4, { Color = COLORS.bodyDark })
		part("Edge", w, 0.12, 0.1, x, BELT - 0.42, 1.2, { Color = COLORS.steel, Material = METAL })
		for i = 0, 7 do -- hazard stripes at the hole
			part("Hazard", 0.24, 0.42, 0.06, side * 2.07, BELT - 0.75 - i * 0.42, 1.17, {
				Color = if i % 2 == 0 then COLORS.yellow else COLORS.ink,
			})
		end
	end
	part("Shaft", 3.9, tall, 0.2, 0, low + tall / 2, -0.45, { Color = COLORS.black })
	for i = 1, 4 do
		part("ShaftRing", 3.9, 0.07, 0.07, 0, BELT - i * 0.8, -0.3, {
			Color = COLORS.red,
			Material = NEON,
			Transparency = 0.25 + i * 0.13,
		})
	end
	local lip = part("Lip", 3.9, 1, 0.14, 0, low + 0.5, 1.9, { Color = COLORS.bodyDark, Material = METAL })
	label(BoardKit.screen(lip, 390, 100), "RETURN TO SENDER", 0, 0, 390, 100, 44, COLORS.yellow, {
		TextXAlignment = CENTER,
	})

	-- The belt
	part("Belt", 9.5, 0.26, 1.7, -6.7, BELT - 0.13, 0.4, { Color = COLORS.belt })
	part("Bridge", 9.5, 0.26, 1.7, 6.7, BELT - 0.13, 0.4, { Color = COLORS.steelDark, Material = METAL })
	local ribs: { BasePart } = {}
	for i = 1, 12 do
		ribs[i] = part("Rib", 0.12, 0.05, 1.7, 0, BELT + 0.01, 0.42, { Color = COLORS.belt2 })
	end
	local arrows: { BasePart } = {}
	for i = 1, 5 do
		arrows[i] = part("Arrow", 0.34, 0.07, 0.5, 2.1 + i * 0.75, BELT + 0.02, 0.8, {
			Color = COLORS.portal,
			Material = NEON,
			Transparency = 0.7,
		})
	end
	-- the queue comes out of the big ring of the station; without a station there is a little house
	local ring = ctx.board ~= nil
	if not ring then
		part("House", 1.5, 2.9, 1.9, -11.75, BELT + 1.45, 0.75, { Color = COLORS.body, Material = METAL })
		part("Roof", 1.8, 0.2, 2.1, -11.7, BELT + 2.95, 0.75, { Color = COLORS.red })
		part("Door", 0.1, 2.3, 1.3, -10.98, BELT + 1.15, 0.7, { Color = COLORS.black })
		local net = part("Net", 1.4, 0.5, 0.05, -11.75, BELT + 2.4, 1.73, { Color = COLORS.bodyDark })
		label(
			BoardKit.screen(net, 140, 50),
			"OUTSIDE",
			0,
			0,
			140,
			50,
			34,
			COLORS.white,
			{ TextXAlignment = CENTER }
		)
	end

	-- Trap doors. They turn at their outer edges.
	local flaps = {}
	for i, side in { -1, 1 } do
		flaps[i] = BoardKit.prop(board, "Flap")
		flaps[i].add("Plate", Vector3.new(1.88, 0.2, 1.9), CFrame.new(-side * 0.94, -0.1, 0), {
			Color = COLORS.steel,
			Material = METAL,
		})
		flaps[i].add("Stripe", Vector3.new(1.7, 0.1, 0.06), CFrame.new(-side * 0.94, -0.1, 0.97), {
			Color = COLORS.yellow,
			Material = NEON,
		})
	end
	local flap = BoardKit.spring(0, 420, 24)

	-- Barrier
	part("Pole", 0.44, 2.1, 0.44, 2.75, BELT + 1.05, 1.9, { Color = COLORS.steel, Material = METAL })
	part("PoleCap", 0.54, 0.16, 0.54, 2.75, BELT + 2.15, 1.9, { Color = COLORS.red })
	local boom = BoardKit.prop(board, "Boom")
	for i = 0, 5 do
		boom.add("Bar" .. i, Vector3.new(0.42, 0.26, 0.16), CFrame.new(0.3 + i * 0.42, 0, 0), {
			Color = if i % 2 == 0 then COLORS.red else COLORS.white,
		})
	end
	boom.add(
		"Tip",
		Vector3.new(0.12, 0.34, 0.24),
		CFrame.new(2.68, 0, 0),
		{ Color = COLORS.yellow, Material = NEON }
	)
	local boomTurn = BoardKit.spring(0, 330, 17)

	-- The rack with the tunnel ----------------------------------------------------------------
	part("Rack", 6.6, 9.1, 0.3, 8.1, 1.35, -0.35, { Color = COLORS.bodyDark })
	for _, x in { 4.85, 11.35 } do
		part("RackPost", 0.24, 9.2, 0.7, x, 1.35, 0, { Color = COLORS.steelDark, Material = METAL })
	end
	disc("Hole", 3.3, 0.1, PORTAL.X, PORTAL.Y, -0.1, { Color = COLORS.black })
	local rings: { BasePart } = {}
	for i = 1, 4 do
		rings[i] = disc("Ring", 3, 0.04, PORTAL.X, PORTAL.Y, -0.06 + i * 0.02, {
			Color = COLORS.portal,
			Material = NEON,
			Transparency = 0.8,
		})
	end
	local rim: { BasePart } = {}
	for i = 1, 20 do
		local a = i / 20 * 2 * math.pi
		rim[i] = BoardKit.part(
			board,
			"Rim",
			Vector3.new(0.24, 0.56, 0.36),
			CFrame.new(PORTAL.X + 1.72 * math.cos(a), PORTAL.Y + 1.72 * math.sin(a), 0.05)
				* CFrame.Angles(0, 0, a),
			{ Color = COLORS.portal, Material = NEON }
		)
	end
	local portalLight = lamp(PORTAL.X, PORTAL.Y, 1.6, COLORS.portal, 9, 1.4)
	local flare = 0 -- the tunnel likes what it gets
	local flareColor = COLORS.portal

	type Slot = {
		part: BasePart,
		gui: SurfaceGui,
		led: BasePart,
		face: Frame?,
		good: boolean?,
		y: number,
		x: number,
	}
	local slots: { Slot } = {}
	for row = 0, 3 do
		for col = 0, 3 do
			local x, y = 5.95 + col * 1.43, 1.15 + row * 1.2
			local p = part("Slot", 1.32, 1.02, 0.12, x, y, -0.12, { Color = COLORS.black })
			table.insert(slots, {
				part = p,
				gui = BoardKit.screen(p, 132, 102),
				led = part("Led", 1.2, 0.06, 0.06, x, y - 0.56, -0.05, { Color = COLORS.steelDark }),
				x = x,
				y = y,
			})
			box(slots[#slots].gui, 6, 6, 120, 90, COLORS.wall, { r = 8 })
		end
	end
	local filled = 0
	local function moveIn(kind: string, good: boolean)
		filled = filled % #slots + 1
		local slot = slots[filled]
		if slot.face then
			slot.face:Destroy()
		end
		local face =
			box(slot.gui, 66, 56, 92, 74, hex(Logic.kinds[kind].color), { c = true, r = 14, name = "Face" })
		for _, side in { -1, 1 } do
			local eye = box(face, 46 + side * 17, 30, 22, 22, COLORS.white, { c = true, rr = 0.5, z = 2 })
			box(eye, 11, 12, 11, 11, COLORS.ink, { c = true, rr = 0.5, z = 3 })
			if not good then
				box(face, 46 + side * 17, 17, 28, 7, COLORS.ink, { c = true, rot = side * -22, z = 4 })
			end
		end
		box(face, 46, 55, 30, if good then 12 else 5, COLORS.ink, { c = true, r = 6, z = 2 })
		slot.face, slot.good = face, good
		slot.led.Material, slot.led.Color = NEON, if good then COLORS.green else COLORS.red
		UIKit.tween(face, 0.3, { Position = UDim2.fromOffset(66, 51) }, Enum.EasingStyle.Back)
	end

	-- Rules -----------------------------------------------------------------------------------
	part("RulesBack", 6.9, 6, 0.3, -7.85, 2.75, -0.25, { Color = COLORS.bodyDark, Material = METAL })
	local head = part("RulesHead", 6.6, 0.74, 0.3, -7.85, 5.3, 0, { Color = COLORS.red })
	local headLabel =
		label(BoardKit.screen(head, 660, 74), "RULES OF THE DAY", 24, 0, 612, 74, 52, COLORS.white)
	type Row = {
		prop: BoardKit.Prop,
		gui: SurfaceGui,
		bar: BasePart,
		back: Frame?,
		turn: BoardKit.Spring,
		y: number,
		state: string,
		pop: BoardKit.Spring,
	}
	local rows: { Row } = {}
	local function writeRow(row: Row, rule: Logic.Rule?, fresh: boolean)
		row.gui:ClearAllChildren()
		local back = box(row.gui, 0, 0, 640, 150, hex("#F4F6F8"), { to = hex("#D8DEE6"), name = "Back" })
		row.back = back
		if not rule then
			back.BackgroundColor3 = hex("#4A525E")
			return
		end
		box(back, 16, 21, 108, 108, hex("#DCE2EA"), { r = 18, z = 2 })
		if rule.field == "stamp" then
			stampPicture(
				back,
				string.match(rule.id, "green") or string.match(rule.id, "blue") or "red",
				70,
				75,
				98
			)
		elseif rule.field == "weight" then
			box(back, 70, 86, 74, 58, COLORS.ink, { c = true, r = 12, z = 3 })
			box(
				back,
				70,
				48,
				32,
				28,
				COLORS.ink,
				{ c = true, rr = 0.5, t = 1, stroke = COLORS.ink, sw = 9, z = 3 }
			)
			label(back, "kg", 30, 62, 80, 48, 42, COLORS.white, { TextXAlignment = CENTER, ZIndex = 4 })
		elseif rule.field == "name" then
			box(back, 70, 75, 84, 60, COLORS.white, { c = true, r = 8, z = 3, stroke = COLORS.ink, sw = 5 })
			box(back, 70, 56, 84, 20, COLORS.red, { c = true, r = 6, z = 4 })
			box(back, 70, 84, 58, 9, COLORS.ink, { c = true, r = 4, z = 4 })
		elseif rule.field == "to" then
			box(back, 60, 75, 56, 16, COLORS.ink, { c = true, z = 3 })
			box(back, 86, 63, 36, 14, COLORS.ink, { c = true, rot = 45, z = 3 })
			box(back, 86, 87, 36, 14, COLORS.ink, { c = true, rot = -45, z = 3 })
		else
			local kind = nil
			for id in Logic.kinds do
				if rule.id == "kind" .. id or string.sub(rule.id, 1, #id + 4) == id .. "from" then
					kind = id
				end
			end
			if kind then
				emblem(back, kind, 70, 75, 84)
			else -- a town
				for i, h in { 40, 62, 50 } do
					box(back, 20 + i * 25, 108 - h / 2, 23, h, COLORS.ink, { c = true, z = 3 })
				end
			end
		end
		label(back, rule.text, 142, 4, 486, 142, 54, COLORS.ink, { TextWrapped = true, ZIndex = 3 })
		if fresh then
			local tag = box(back, 584, 22, 92, 36, COLORS.red, { c = true, r = 8, z = 5 })
			label(tag, "NEW", 0, 0, 92, 36, 32, COLORS.white, { TextXAlignment = CENTER, ZIndex = 6 })
		end
	end
	for i = 1, 3 do
		local prop = BoardKit.prop(board, "Rule" .. i)
		local plank =
			prop.add("Plank", Vector3.new(6.4, 1.5, 0.2), CFrame.new(), { Color = COLORS.steelDark })
		local bar = prop.add("Bar", Vector3.new(0.14, 1.5, 0.26), CFrame.new(-3.27, 0, 0.02), {
			Color = COLORS.steelDark,
			Material = NEON,
		})
		rows[i] = {
			prop = prop,
			gui = BoardKit.screen(plank, 640, 150),
			bar = bar,
			back = nil,
			turn = BoardKit.spring(0, 150, 13),
			y = 5.75 - i * 1.68,
			state = "",
			pop = BoardKit.spring(1, 300, 16),
		}
		writeRow(rows[i], round.phases[1].rules[i], false)
	end
	local function mark(i: number, state: string)
		local row = rows[i]
		if row.state == state or not round.phases[1] then
			return
		end
		row.state = state
		local paint = if state == "bad"
			then COLORS.red
			elseif state == "glow" then COLORS.yellow
			elseif state == "good" then COLORS.green
			else COLORS.steelDark
		row.bar.Color = paint
		local back = row.back
		if back then
			local tint = if state == "bad"
				then hex("#FFC4D0")
				elseif state == "glow" then hex("#FFE9A8")
				elseif state == "good" then hex("#CBF5DE")
				else COLORS.white
			back.BackgroundColor3 = tint
		end
		if state ~= "" then
			row.pop.speed = 1.6
		end
	end
	local function unmark()
		for i = 1, 3 do
			mark(i, "")
		end
	end

	-- The label of the packet -----------------------------------------------------------------
	local cardProp = BoardKit.prop(board, "Card")
	local cardPart = cardProp.add("Paper", Vector3.new(7.6, 4.9, 0.1), CFrame.new(), { Color = COLORS.paper })
	cardProp.add(
		"Clip",
		Vector3.new(1.5, 0.3, 0.3),
		CFrame.new(0, 2.5, 0.04),
		{ Color = COLORS.steel, Material = METAL }
	)
	cardProp.add(
		"Shade",
		Vector3.new(7.6, 4.9, 0.05),
		CFrame.new(0.14, -0.16, -0.1),
		{ Color = COLORS.black }
	)
	local card = BoardKit.mover(cardProp, CARD.X, CARD.Y, 0.3, 0.03)
	card.size.stiff, card.size.damp = 420, 24
	local cardGui = BoardKit.screen(cardPart, 760, 490)
	local fields: { [string]: { row: Frame, value: TextLabel?, y: number } } = {}
	local stampHolder: Frame? = nil

	local function writeCard(packet: Logic.Packet)
		cardGui:ClearAllChildren()
		table.clear(fields)
		local face = packet.label
		local root = box(cardGui, 0, 0, 760, 490, COLORS.paper, { to = COLORS.paperDark, name = "Root" })
		box(root, 0, 0, 760, 54, COLORS.red, { z = 2 })
		label(root, "PACKET PASS", 24, 0, 400, 54, 36, COLORS.white, { ZIndex = 3 })
		label(
			root,
			string.format("No. %04d", (packet.id * 733 + 418) % 10000),
			480,
			0,
			256,
			54,
			34,
			COLORS.white,
			{
				ZIndex = 3,
				TextXAlignment = Enum.TextXAlignment.Right,
				bold = false,
			}
		)
		local list =
			{ { "name", "" }, { "from", "FROM" }, { "to", "TO" }, { "kind", "KIND" }, { "weight", "WEIGHT" } }
		for i, item in list do
			local key = item[1]
			local y = if i == 1 then 62 else 74 + (i - 1) * 80
			local h = if i == 1 then 84 else 74
			local w = if i == 1 then 728 else 530
			local row = box(root, 16, y, w, h, COLORS.yellow, { r = 10, t = 1, z = 2, name = key })
			local value = Logic.show(face, key)
			local text
			if i == 1 then
				text = label(row, value, 14, 0, w - 20, h, 70, COLORS.ink, { ZIndex = 4 })
			else
				label(row, item[2], 14, 0, 120, h, 32, COLORS.inkSoft, { ZIndex = 4 })
				text = label(row, value, 136, 0, w - 140, h, 54, COLORS.ink, { ZIndex = 4 })
				box(root, 30, y - 3, 500, 2, COLORS.inkSoft, { t = 0.6, z = 2 })
			end
			if key == "kind" then
				emblem(row, face.kind, w - 36, h / 2, 58, 4)
			end
			if packet.tell == "strip" and packet.field == key then
				-- somebody glued a new line over the old one
				local strip = box(row, 262, h / 2 + 1, 330, 62, hex("#FFFDF5"), {
					c = true,
					rot = -4,
					z = 3,
					stroke = hex("#B9AC8C"),
					sw = 2,
				})
				for _, x in { 8, 322 } do
					box(strip, x, 30, 40, 26, hex("#D9C98F"), { c = true, rot = 58, z = 5, t = 0.15 })
				end
				text.Rotation = -4
			end
			fields[key] = { row = row, value = text, y = y }
		end
		local holder = stampPicture(root, face.stamp, 652, 300, 196)
		holder.Rotation = if packet.tell == "stamp" then 180 else (packet.id * 37 % 5 - 2) * 5
		stampHolder = holder
		fields.stamp = {
			row = box(root, 554, 196, 196, 208, COLORS.yellow, { r = 16, t = 1, z = 2, name = "stamp" }),
			y = 196,
		}
	end
	local function tint(field: string, color: Color3?)
		local item = fields[field]
		if item then
			item.row.BackgroundTransparency = if color then 0.35 else 1
			item.row.BackgroundColor3 = color or COLORS.yellow
		end
	end
	local function slam(text: string, color: Color3)
		local sign = box(cardGui, 380, 270, 560, 170, color, {
			c = true,
			t = 1,
			z = 20,
			rot = -9,
			r = 22,
			stroke = color,
			sw = 14,
			name = "Slam",
		})
		label(sign, text, 0, 0, 560, 170, 96, color, { TextXAlignment = CENTER, ZIndex = 21, heavy = true })
		card.size.speed = -3.2
		card.z.speed = -3
	end

	-- Speech bubbles --------------------------------------------------------------------------
	local bubbles: { { part: BasePart, t: number, life: number, at: Vector3, w: number, tail: string } } = {}
	local say: (string, number, number, number, string, number?) -> ()
	-- what the packet at the gate says, left of its head
	local function gateSays(text: string, life: number)
		say(text, -1.5 - (#text * 0.24 + 0.8) / 2, -0.75, 2.2, "right", life)
	end
	function say(text: string, x: number, y: number, z: number, tail: string, life: number?)
		local w = math.max(#text * 0.24 + 0.8, 2)
		for i = #bubbles, 1, -1 do
			if (bubbles[i].at - Vector3.new(x, y, z)).Magnitude < 1.4 then
				bubbles[i].part:Destroy()
				table.remove(bubbles, i)
			end
		end
		local p = part("Bubble", w, 1.3, 0.05, x, y, z, { Transparency = 1 })
		local gui = BoardKit.screen(p, w * 100, 130)
		local mid = w * 50
		box(
			gui,
			if tail == "up" then mid elseif tail == "right" then w * 100 - 40 else mid - w * 22,
			if tail == "up" then 28 else 100,
			34,
			34,
			COLORS.white,
			{
				c = true,
				rot = 45,
			}
		)
		box(gui, 0, 25, w * 100, 82, COLORS.white, { r = 34, z = 2 })
		label(gui, text, 0, 25, w * 100, 82, 52, COLORS.ink, { TextXAlignment = CENTER, ZIndex = 3 })
		table.insert(
			bubbles,
			{ part = p, t = 0, life = life or 1.3, at = Vector3.new(x, y, z), w = w, tail = tail }
		)
	end

	-- Buttons ---------------------------------------------------------------------------------
	type Button = {
		prop: BoardKit.Prop,
		press: BoardKit.Spring,
		x: number,
		glow: BasePart,
		face: Frame,
		hot: number,
	}
	local function newButton(name: string, side: number, key: string, text: string, color: Color3): Button
		local x = side * BUTTON_X
		part("ButtonBase", BUTTON_W + 0.4, BUTTON_H + 0.4, 0.2, x, BUTTON_Y, 1.2, { Color = COLORS.bodyDark })
		local prop = BoardKit.prop(board, name)
		local cap = prop.add(name, Vector3.new(BUTTON_W, BUTTON_H, 0.5), CFrame.new(), { Color = color })
		local gui = BoardKit.screen(cap, 540, 190)
		local face = box(gui, 0, 0, 540, 190, color:Lerp(COLORS.white, 0.12), {
			to = color:Lerp(COLORS.black, 0.22),
			name = "Face",
		})
		local kx = if side < 0 then 28 else 402
		box(face, kx, 38, 110, 118, COLORS.black, { r = 20, t = 0.5, z = 2 })
		box(face, kx, 32, 110, 112, COLORS.white, { r = 20, z = 3 })
		label(face, key, kx, 32, 110, 112, 88, COLORS.ink, { TextXAlignment = CENTER, ZIndex = 4 })
		label(face, text, if side < 0 then 158 else 10, 0, 374, 190, 78, COLORS.white, {
			TextXAlignment = CENTER,
			ZIndex = 4,
			heavy = true,
		})
		local glow = part("ButtonGlow", BUTTON_W + 0.2, 0.1, 0.12, x, BUTTON_Y - BUTTON_H / 2 - 0.12, 1.35, {
			Color = color,
			Material = NEON,
			Transparency = 0.6,
		})
		return { prop = prop, press = BoardKit.spring(0, 520, 22), x = x, glow = glow, face = face, hot = 0 }
	end
	local buttonOut = newButton("ButtonOut", -1, "A", "KEEP OUT", hex("#C9123F"))
	local buttonIn = newButton("ButtonIn", 1, "D", "LET IN", hex("#1E9E62"))

	-- The packets -----------------------------------------------------------------------------
	local function newActor(packet: Logic.Packet): Actor
		local face = packet.label
		local paint = hex(Logic.kinds[face.kind].color)
		local dark = paint:Lerp(COLORS.ink, 0.35)
		local fat = packet.tell == "fat"
		local w = if fat then 3.15 else 2 + math.min(face.weight, 12) * 0.07
		local h, d = if fat then 2.05 else 2.1, 1.4
		local prop = BoardKit.prop(board, "Packet" .. packet.id)
		local body = prop.add("Body", Vector3.new(w, h, d), CFrame.new(0, 0.5 + h / 2, 0), { Color = paint })
		prop.add(
			"Lid",
			Vector3.new(w + 0.14, 0.24, d + 0.14),
			CFrame.new(0, 0.5 + h - 0.1, 0),
			{ Color = dark }
		)
		prop.add(
			"Tape",
			Vector3.new(0.5, 0.28, d + 0.18),
			CFrame.new(0, 0.5 + h - 0.1, 0),
			{ Color = COLORS.paperDark }
		)
		for i, side in { -1, 1 } do
			prop.add(
				"Leg" .. i,
				Vector3.new(0.2, 0.6, 0.2),
				CFrame.new(side * w * 0.24, 0.3, 0),
				{ Color = COLORS.ink }
			)
			prop.add("Shoe" .. i, Vector3.new(0.46, 0.22, 0.68), CFrame.new(side * w * 0.24, 0.11, 0.12), {
				Color = if packet.extra % 2 == 0 then COLORS.red else COLORS.white,
			})
			prop.add("Arm" .. i, Vector3.new(0.2, 0.86, 0.22), CFrame.new(side * (w / 2 + 0.13), 1.25, 0.1), {
				Color = dark,
			})
		end
		local gui = BoardKit.screen(body, math.round(w * 100), math.round(h * 100), 0.25)
		local mid = w * 50
		local pupils: { Frame }, lids: { Frame } = {}, {}
		for i, side in { -1, 1 } do
			local x = mid + side * 38
			local eye = box(gui, x, 68, 62, 66, COLORS.white, { c = true, rr = 0.5, z = 2, clip = false })
			pupils[i] = box(eye, 31, 35, 30, 34, COLORS.ink, { c = true, rr = 0.5, z = 3 })
			box(pupils[i], 20, 10, 11, 11, COLORS.white, { c = true, rr = 0.5, z = 4 })
			lids[i] = box(gui, x, 68, 66, 70, paint, { c = true, rr = 0.5, z = 5 })
			lids[i].Visible = false
			box(gui, mid + side * 76, 112, 30, 18, hex("#FF8FA3"), { c = true, rr = 0.5, t = 0.45, z = 2 })
		end
		local mouths: { [string]: Frame } = {}
		local function mouth(name: string, make: (Frame) -> ())
			mouths[name] = box(gui, mid, 118, 90, 40, COLORS.ink, { c = true, t = 1, z = 3, name = name })
			mouths[name].Visible = false
			make(mouths[name])
		end
		mouth("smile", function(m)
			box(m, 45, 20, 48, 22, COLORS.ink, { c = true, r = 11, z = 3 })
			box(m, 45, 12, 54, 14, paint, { c = true, z = 4 })
		end)
		mouth("laugh", function(m)
			box(m, 45, 22, 56, 34, COLORS.ink, { c = true, r = 15, z = 3 })
			box(m, 45, 32, 30, 12, COLORS.red, { c = true, r = 6, z = 4 })
		end)
		mouth("flat", function(m)
			box(m, 45, 20, 36, 7, COLORS.ink, { c = true, r = 3, z = 3 })
		end)
		mouth("oh", function(m)
			box(m, 45, 20, 26, 32, COLORS.ink, { c = true, rr = 0.5, z = 3 })
		end)
		emblem(gui, face.kind, mid, h * 100 - 37, 54, 3)

		local top = 0.5 + h
		local extra = packet.extra
		if extra == 1 then -- cap
			prop.add("Cap", Vector3.new(1.1, 0.42, 1), CFrame.new(0, top + 0.2, 0), { Color = COLORS.red })
			prop.add(
				"Visor",
				Vector3.new(1.1, 0.1, 0.6),
				CFrame.new(0, top + 0.06, 0.8),
				{ Color = COLORS.red }
			)
		elseif extra == 2 then -- bow
			for i, side in { -1, 1 } do
				prop.add(
					"Bow" .. i,
					Vector3.new(0.56, 0.42, 0.2),
					CFrame.new(side * 0.36, top + 0.24, 0.2) * CFrame.Angles(0, 0, side * 0.4),
					{ Color = hex("#FF6FA8") }
				)
			end
			prop.add(
				"Knot",
				Vector3.new(0.24, 0.24, 0.28),
				CFrame.new(0, top + 0.2, 0.2),
				{ Color = hex("#C93B78") }
			)
		elseif extra == 3 then -- glasses
			for i, side in { -1, 1 } do
				box(gui, mid + side * 38, 68, 70, 70, COLORS.ink, {
					c = true,
					t = 1,
					rr = 0.5,
					stroke = COLORS.ink,
					sw = 7,
					z = 6,
				})
				prop.add(
					"Glass" .. i,
					Vector3.new(0.06, 0.08, 0.7),
					CFrame.new(side * (w / 2 + 0.02), top - 0.6, 0.4),
					{
						Color = COLORS.ink,
					}
				)
			end
		elseif extra == 4 then -- headphones
			prop.add(
				"Band",
				Vector3.new(w + 0.3, 0.16, 0.3),
				CFrame.new(0, top + 0.12, 0),
				{ Color = COLORS.ink }
			)
			for i, side in { -1, 1 } do
				prop.add(
					"Ear" .. i,
					Vector3.new(0.28, 0.8, 0.7),
					CFrame.new(side * (w / 2 + 0.16), top - 0.5, 0),
					{
						Color = COLORS.red,
					}
				)
			end
		elseif extra == 5 then -- a small plant
			prop.add(
				"Stem",
				Vector3.new(0.1, 0.5, 0.1),
				CFrame.new(0, top + 0.25, 0),
				{ Color = hex("#3C8D5A") }
			)
			for i, side in { -1, 1 } do
				prop.add(
					"Leaf" .. i,
					Vector3.new(0.5, 0.12, 0.3),
					CFrame.new(side * 0.26, top + 0.54, 0) * CFrame.Angles(0, 0, side * 0.5),
					{ Color = hex("#6FD08A") }
				)
			end
		elseif extra == 6 then -- wool hat
			prop.add(
				"Wool",
				Vector3.new(1.3, 0.5, 1.1),
				CFrame.new(0, top + 0.24, 0),
				{ Color = COLORS.blue }
			)
			prop.add(
				"Brim",
				Vector3.new(1.42, 0.2, 1.2),
				CFrame.new(0, top + 0.08, 0),
				{ Color = COLORS.white }
			)
			prop.add("Bobble", Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, top + 0.6, 0), {
				Color = COLORS.white,
				Shape = Enum.PartType.Ball,
			})
		elseif extra == 7 then -- antenna
			prop.add(
				"Mast",
				Vector3.new(0.08, 0.6, 0.08),
				CFrame.new(0.3, top + 0.3, 0),
				{ Color = COLORS.steel }
			)
			prop.add("Top", Vector3.new(0.26, 0.26, 0.26), CFrame.new(0.3, top + 0.64, 0), {
				Color = COLORS.yellow,
				Material = NEON,
				Shape = Enum.PartType.Ball,
			})
		end
		local hair = nil
		if packet.tell == "moustache" then
			for i = 1, 2 do
				prop.add("HairA" .. i, Vector3.new(0.62, 0.27, 0.2), CFrame.new(), { Color = COLORS.hair })
				prop.add("HairB" .. i, Vector3.new(0.34, 0.18, 0.18), CFrame.new(), { Color = COLORS.hair })
			end
			hair = BoardKit.spring(0, 90, 11)
		end
		local sweat = nil
		if fat then
			sweat = box(gui, mid + 100, 40, 16, 24, hex("#9ADBFF"), { c = true, rr = 0.5, z = 6 })
		end
		local allowed = #Logic.broken(Logic.rulesOf(round, packet), packet.truth) == 0
		prop.model:SetAttribute("Allowed", allowed)
		prop.model:SetAttribute("Odd", packet.tell ~= nil)
		local actor: Actor = {
			id = packet.id,
			prop = prop,
			w = w,
			x = START_X,
			goal = LINE_X,
			speed = 0,
			mode = "line",
			t = 0,
			step = 0,
			lean = BoardKit.spring(0, 200, 14),
			jump = BoardKit.spring(0, 260, 13),
			mood = function(name)
				for key, m in mouths do
					m.Visible = key == name
				end
			end,
			look = function(x, y)
				for _, pupil in pupils do
					pupil.Position = UDim2.fromOffset(31 + x * 13, 33 + y * 13)
				end
			end,
			blink = 1 + rand() * 3,
			lids = lids,
			sweat = sweat,
			hair = hair,
			good = false,
			from = Vector3.zero,
		}
		actor.mood(if fat or packet.id % 3 == 0 then "flat" else "smile")
		prop.pose(CFrame.new(START_X, BELT, 0.4), 0.02)
		return actor
	end

	local function poseHair(actor: Actor)
		local hair = actor.hair
		if not hair then
			return
		end
		local k = hair.value
		local wiggle = if k < 0 then math.sin(clock * 40) * 0.2 else 0
		for i, side in { -1, 1 } do
			local base = CFrame.new(0, 1.42 - math.max(k, 0) * 1.25, 0.78 + math.max(k, 0) * 0.5)
				* CFrame.Angles(0, 0, math.max(k, 0) * 0.5 + wiggle)
			actor.prop.move(
				"HairA" .. i,
				base * CFrame.new(side * 0.29, 0, 0) * CFrame.Angles(0, 0, side * -0.25)
			)
			actor.prop.move(
				"HairB" .. i,
				base * CFrame.new(side * 0.68, 0.02, 0) * CFrame.Angles(0, 0, side * 0.6)
			)
		end
	end

	local actors: { Actor } = {} -- everybody who is drawn
	local line: { Actor } = {} -- waiting, first = next
	local todo: { number } = {} -- ids still to come, todo[1] is at the gate or next
	for _, packet in round.packets do
		table.insert(todo, packet.id)
	end
	local gate: Actor? = nil
	local phase = 1
	local ready, readyAt = false, 0
	local decided, combo = 0, 0
	local patience = 0
	local helpAt: number? = nil
	local scan, scanned, scanTold = 0, false, false
	local grab: { x: number, y: number, at: number, moved: boolean }? = nil
	local pull = 0
	local stampMark = "" -- what the packet looks like while it is dragged

	local function setPhase(name: string)
		folder:SetAttribute("Phase", name)
	end
	setPhase("wait")
	folder:SetAttribute("Left", #todo)

	local function remove(actor: Actor)
		local at = table.find(actors, actor)
		if at then
			table.remove(actors, at)
		end
		actor.prop.model:Destroy()
	end
	-- Brings the line up to date with todo: the first ones are visible.
	local function fillLine()
		local skip = if gate then 1 else 0
		while #line < LINE_COUNT and todo[#line + 1 + skip] do
			local actor = newActor(round.packets[todo[#line + 1 + skip]])
			actor.x = math.min(START_X, if #line > 0 then line[#line].x - LINE_STEP else START_X)
			table.insert(line, actor)
			table.insert(actors, actor)
		end
		for i, actor in line do
			actor.goal = LINE_X - (i - 1) * LINE_STEP
		end
	end

	local finale: () -> ()
	local nextPacket: () -> ()

	local function help(packet: Logic.Packet)
		local bad = Logic.broken(Logic.rulesOf(round, packet), packet.truth)[1]
		if bad then
			local rule = Logic.rulesOf(round, packet)[bad]
			mark(bad, "glow")
			tint(rule.field, COLORS.yellow)
			ctx.status(TEXT.glows)
		else
			for i = 1, #Logic.rulesOf(round, packet) do
				mark(i, "good")
			end
			ctx.status(TEXT.allFine)
		end
	end

	local function arrive()
		local actor = gate :: Actor
		local packet = round.packets[actor.id]
		ready, readyAt = true, clock
		scan, scanned = 0, false
		patience = info.patience or 0
		folder:SetAttribute("Packet", packet.id)
		folder:SetAttribute("Scanned", false)
		setPhase("ready")
		-- level 1 shows how it works, later it only helps who hesitates
		if ctx.level == 1 and not ctx.exam then
			local first = packet.id <= 3 or packet.id == 6
			helpAt = clock + (if first then 0.9 else 7)
		end
		if ctx.level == 3 and packet.tell and not scanTold then
			ctx.status(if ctx.exam then TEXT.oddExam else TEXT.odd)
		elseif #todo == 1 then
			ctx.status(TEXT.last)
		elseif ctx.level > 1 or packet.id > 3 then
			ctx.status(string.format(TEXT.left, #todo - 1))
		end
	end

	nextPacket = function()
		unmark()
		if #todo == 0 then
			finale()
			return
		end
		local packet = round.packets[todo[1]]
		local actor = table.remove(line, 1) :: Actor
		gate = actor
		actor.mode, actor.t = "in", 0
		actor.from = Vector3.new(actor.x, BELT, 0.45)
		fillLine()
		writeCard(packet)
		BoardKit.set(card.yaw, -80)
		card.yaw.goal = 0
		card.jump(CARD.X, CARD.Y + 0.5, CARD.Z, 0.8)
		card.go(CARD.X, CARD.Y, CARD.Z, 1)
		BoardKit.set(card.roll, 0)
		Bus.fire("Sound", "step")
		ctx.after(0.26, function()
			if gate == actor then
				arrive()
			end
		end)
	end

	-- New rules: the planks turn over, one after the other, and everybody jumps
	local function changeRules()
		unmark()
		local old = round.phases[phase].rules
		phase += 1
		local new = round.phases[phase].rules
		local joins = #old < #new
		ctx.status(if joins then TEXT.joins else TEXT.change)
		headLabel.Text = if joins then "RULES OF THE DAY" else "NEW RULES!"
		card.go(CARD.X, CARD.Y + 0.6, 0.3, 0.03)
		Bus.fire("Sound", "phone")
		local n = 0
		for i, rule in new do
			if old[i] ~= rule then
				n += 1
				ctx.after(0.25 + n * 0.32, function()
					local row = rows[i]
					Bus.fire("Sound", "locked")
					BoardKit.set(row.turn, 0)
					row.turn.goal = 360
					ctx.after(0.09, function()
						writeRow(row, rule, true)
					end)
					ctx.after(0.32, function()
						mark(i, "glow")
						Bus.fire("Sound", "plug")
						spark(
							-7.8,
							row.y,
							{ count = 14, speed = 380, colors = { COLORS.yellow, COLORS.white }, life = 0.6 }
						)
						for _, actor in line do
							actor.jump.speed = 7 + rand() * 4
							actor.mood("oh")
						end
					end)
				end)
			end
		end
		ctx.after(1.35 + n * 0.45, function()
			for _, actor in line do
				actor.mood("smile")
			end
			nextPacket()
		end)
	end

	local function decide(letIn: boolean)
		local actor = gate
		if not ready or not actor or over then
			return
		end
		ready, helpAt, grab = false, nil, nil
		setPhase("wait")
		local packet = round.packets[actor.id]
		local verdict = Logic.judge(round, packet, letIn)
		local button = if letIn then buttonIn else buttonOut
		button.press.speed = 9
		button.hot = 1
		actor.t, actor.good = 0, verdict.right
		actor.from = Vector3.new(actor.x, BELT, GATE_Z)
		gate = nil
		scan = 0
		for _, bubble in bubbles do
			if bubble.tail == "right" then
				bubble.t = math.max(bubble.t, bubble.life - 0.12)
			end
		end
		table.remove(todo, 1)
		decided += 1
		folder:SetAttribute("Left", #todo)
		ctx.progress(decided / #round.packets)
		slam(if letIn then "WILLKOMMEN" else "NO ENTRY", if letIn then STAMP.green else STAMP.red)
		if letIn then
			actor.mode = "pass"
			actor.mood("laugh")
			boomTurn.goal = 78
			ctx.after(0.55, function()
				moveIn(packet.label.kind, verdict.right)
				flare = 1
				flareColor = if verdict.right then COLORS.portal else COLORS.red
				Bus.fire("Sound", if verdict.right then "beep" else "buzz")
				say(
					Logic.pick(rand, if verdict.right then Logic.joy else Logic.sneaky),
					PORTAL.X,
					PORTAL.Y + 2.35,
					1.5,
					"down"
				)
			end)
			ctx.after(0.5, function()
				boomTurn.goal = 0
			end)
		else
			actor.mode = "fall"
			actor.mood("oh")
			actor.look(0, 0)
			flap.goal = 1
			Bus.fire("Sound", "door")
			ctx.after(0.3, function()
				say(
					Logic.pick(rand, if verdict.right then Logic.protest else Logic.sad),
					0,
					-5.05,
					2.3,
					"up",
					1.4
				)
			end)
			ctx.after(0.55, function()
				flap.goal = 0
			end)
		end

		local pause
		if verdict.right then
			combo += 1
			ctx.good(TEXT.combo[combo])
			unmark()
			pause = 0.34
			spark(0, CARD.Y, {
				count = math.min(5 + combo, 16),
				speed = 340,
				life = 0.5,
				size = 6,
				colors = { if letIn then COLORS.green else COLORS.red, COLORS.white },
			})
			if combo % 5 == 0 then
				-- a wave goes through the queue
				for i, waiting in line do
					ctx.after(i * 0.09, function()
						waiting.jump.speed = 9
						waiting.mood("laugh")
					end)
				end
			end
		else
			combo = 0
			unmark()
			ctx.mistake(verdict.reason .. ".")
			ctx.status(verdict.reason .. ".")
			ctx.after(0.55, function()
				local sign = cardGui:FindFirstChild("Slam")
				if sign then
					sign:Destroy() -- the reason has to be readable
				end
			end)
			local rules = Logic.rulesOf(round, packet)
			if packet.lie then
				local value = fields[packet.field :: string]
				if value.value and not scanned then
					(value.value :: TextLabel).Text = Logic.show(packet.truth, packet.field :: string)
				end
			end
			if verdict.rule then
				mark(verdict.rule, "bad")
				tint(rules[verdict.rule].field, COLORS.red)
			else
				for i = 1, #rules do
					mark(i, "good")
				end
			end
			pause = 1.7
		end
		ctx.after(pause - 0.12, function()
			card.go(if letIn then 9 else -1, if letIn then -1 else -7, 0.6, 0.1)
			card.roll.goal = if letIn then 40 else -30
		end)
		ctx.after(pause, function()
			local coming = todo[1]
			if coming and round.packets[coming].phase > phase then
				changeRules()
			else
				nextPacket()
			end
		end)
	end

	-- Too slow: it goes to the back of the queue. Not a mistake, only a longer day.
	local function tooSlow()
		local actor = gate :: Actor
		if not Logic.later(round, todo) then
			patience = info.patience or 0
			gateSays("Take your time. I live here now.", 1.6)
			return
		end
		ready, grab, scan = false, nil, 0
		setPhase("wait")
		gate = nil
		actor.mode, actor.t = "back", 0
		actor.from = Vector3.new(actor.x, BELT, GATE_Z)
		gateSays(Logic.pick(rand, Logic.waits), 1.5)
		Bus.fire("Sound", "step")
		card.go(CARD.X, CARD.Y + 0.6, 0.3, 0.03)
		-- the visible line may be too short or in a new order at its end
		for i = #line, 1, -1 do
			if line[i].id ~= todo[i] then
				remove(line[i])
				table.remove(line, i)
			end
		end
		ctx.after(0.5, nextPacket)
	end

	-- The lamp --------------------------------------------------------------------------------
	local scanBar: BasePart?, scanGlow: BasePart?, scanLight: PointLight? = nil, nil, nil
	local lampProp: BoardKit.Prop? = nil
	local lampOut = BoardKit.spring(0, 220, 18)
	if ctx.level == 3 then
		scanBar = part(
			"ScanBar",
			3.6,
			0.09,
			0.1,
			0,
			0,
			1.95,
			{ Color = COLORS.violet, Material = NEON, Transparency = 1 }
		)
		scanGlow = part("ScanGlow", 3.7, 3.3, 0.05, 0, BELT + 1.65, 1.9, {
			Color = COLORS.violet,
			Material = NEON,
			Transparency = 1,
		})
		scanLight = lamp(0, BELT + 2, 3, COLORS.violet, 9, 0)
		local prop = BoardKit.prop(board, "ScanLamp")
		local tilt = CFrame.Angles(0, 0, math.rad(-38))
		prop.add(
			"Arm",
			Vector3.new(3, 0.14, 0.14),
			CFrame.new(1.7, 0.22, -0.2),
			{ Color = COLORS.steel, Material = METAL }
		)
		prop.add("Head", Vector3.new(1.5, 0.42, 0.7), tilt * CFrame.new(0, 0.2, 0), { Color = COLORS.ink })
		prop.add(
			"Tube",
			Vector3.new(1.3, 0.14, 0.4),
			tilt * CFrame.new(0, -0.06, 0),
			{ Color = COLORS.violet, Material = NEON }
		)
		lampProp = prop
	end
	local function reveal()
		local actor = gate :: Actor
		local packet = round.packets[actor.id]
		scanned = true
		folder:SetAttribute("Scanned", true)
		if not packet.tell then
			gateSays("I have nothing to hide!", 1.2)
			ctx.status(TEXT.real)
			Bus.fire("Sound", "beep")
			return
		end
		scanTold = true
		local field = packet.field :: string
		gateSays(packet.hello, 1.8)
		actor.jump.speed = 6
		if packet.lie then
			Bus.fire("Sound", "meow")
			actor.mood("oh")
			local truth = Logic.show(packet.truth, field)
			tint(field, COLORS.violet)
			if field == "stamp" then
				if stampHolder then
					stampHolder:Destroy()
				end
				stampHolder = stampPicture(
					(fields.stamp.row.Parent :: any) :: Instance,
					packet.truth.stamp,
					652,
					300,
					196
				)
				ctx.status(
					string.format(
						TEXT.paid,
						if packet.truth.stamp == "none"
							then "the stamp is painted"
							else "the stamp is " .. packet.truth.stamp
					)
				)
			else
				local value = fields[field].value :: TextLabel
				value.Text = truth
				value.Rotation = 0
				ctx.status(string.format(TEXT.paid, truth))
			end
			card.size.speed = 2.4
			if actor.hair then
				actor.hair.goal = 1
			end
		else
			Bus.fire("Sound", "beep")
			actor.mood("smile")
			ctx.status(TEXT.real)
			if actor.hair then
				actor.hair.speed = -4
			end
		end
	end

	-- Input -----------------------------------------------------------------------------------
	local function over_(button: Button): boolean
		local at = board.hit(1.6)
		return math.abs(at.X - button.x) < BUTTON_W / 2 + 0.1
			and math.abs(at.Y - BUTTON_Y) < BUTTON_H / 2 + 0.1
	end
	local function onPacket(): boolean
		local actor = gate
		if not actor or not ready then
			return false
		end
		local at = board.hit(GATE_Z + 0.7)
		return math.abs(at.X - actor.x) < actor.w / 2 + 0.3 and at.Y > BELT - 0.2 and at.Y < BELT + 3.2
	end
	ctx.key(Enum.KeyCode.A, function()
		decide(false)
	end)
	ctx.key(Enum.KeyCode.Left, function()
		decide(false)
	end)
	ctx.key(Enum.KeyCode.D, function()
		decide(true)
	end)
	ctx.key(Enum.KeyCode.Right, function()
		decide(true)
	end)
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 or over then
			return
		end
		if over_(buttonOut) then
			decide(false)
		elseif over_(buttonIn) then
			decide(true)
		elseif onPacket() then
			local at = board.hit(GATE_Z + 0.7)
			grab = { x = at.X, y = at.Y, at = clock, moved = false }
		end
	end)
	local function drop()
		local held = grab
		grab = nil
		if held and held.moved and math.abs(pull) >= PULL and ready then
			decide(pull > 0)
		end
	end
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			drop()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		grab = nil
	end)

	-- Every frame -----------------------------------------------------------------------------
	local belt = 0
	local cheer = 0 -- everybody jumps at the end
	local function poseActor(actor: Actor, delta: number)
		actor.t += delta
		local x, y, z = actor.x, BELT, 0.45
		local size, roll, yaw = LINE_SCALE, 0, 0
		local walk = 0
		local mode = actor.mode
		if mode == "line" then
			local far = actor.goal - actor.x
			local pace = math.clamp(far * 6, -9, 9)
			actor.speed += (pace - actor.speed) * math.min(delta * 14, 1)
			actor.x += actor.speed * delta
			walk = math.abs(actor.speed)
			x = actor.x
			yaw = math.clamp(walk * 0.12, 0, 0.6)
			if ring then
				-- hops out of the ring onto the belt
				local k = math.clamp((x - START_X) / 2.3, 0, 1)
				size *= k
				y += (1 - k) * 1.7 + math.sin(k * math.pi) * 0.5
				z = 0.75 - 0.3 * k
			end
		elseif mode == "in" then
			local k = math.min(actor.t / 0.26, 1)
			local from = actor.from
			x = from.X * (1 - k)
			y = BELT + math.sin(k * math.pi) * 0.9
			z = from.Z + (GATE_Z - from.Z) * k
			size = LINE_SCALE + (1 - LINE_SCALE) * k
			actor.x = x
			if k >= 1 then
				actor.mode, actor.t = "gate", 0
				actor.jump.speed = -3
			end
		elseif mode == "gate" then
			actor.x += (pull - actor.x) * math.min(delta * 22, 1)
			x, z, size = actor.x, GATE_Z, 1
			if grab and (grab :: any).moved then
				y = BELT + 0.35
			end
			roll = -actor.x * 0.09
		elseif mode == "pass" then
			local k = math.min(actor.t / 0.55, 1)
			x = actor.from.X + (PORTAL.X - actor.from.X) * k
			y = BELT + math.abs(math.sin(k * math.pi * 2)) * 1.1 + math.max(k - 0.75, 0) * 3
			local into = math.max(k - 0.72, 0) / 0.28
			z = GATE_Z - into * 0.9
			size = 1 - into * 0.86
			roll = -math.sin(k * math.pi * 2) * 0.22
			walk = 12
			yaw = 0.5 * (1 - into)
			if k >= 1 then
				remove(actor)
				return
			end
		elseif mode == "fall" then
			local hang = 0.16 -- as in every good cartoon
			local t = math.max(actor.t - hang, 0)
			x = actor.from.X * math.max(1 - actor.t * 6, 0)
			y = BELT - 15 * t * t
			z = 0.75
			size = math.max(1 - t * 0.6, 0.5)
			roll = t * (if actor.id % 2 == 0 then 3.4 else -3.4)
			walk = 26
			if y < board.floor - 2.4 then
				remove(actor)
				return
			end
		elseif mode == "back" then
			local k = math.min(actor.t / 0.9, 1)
			x = actor.from.X + (-12.6 - actor.from.X) * k
			y = BELT + math.abs(math.sin(k * math.pi * 4)) * 0.5 + 0.2
			z = 1.9
			size = (1 - 0.38 * k) * (if ring then math.min((1 - k) * 5, 1) else 1)
			yaw = -0.6
			walk = 14
			if k >= 1 then
				remove(actor)
				return
			end
		elseif mode == "tiny" then
			local k = math.min(actor.t / 0.75, 1)
			x = -11 + -1 * 0 + 11 * k
			y = BELT + math.abs(math.sin(k * math.pi * 5)) * 0.4
			z, size, walk = GATE_Z, 0.5, if k < 1 then 14 else 0
			actor.x = x
		end
		actor.step += walk * delta * 1.6
		BoardKit.step(actor.lean, delta)
		if not still then
			y += math.max(BoardKit.step(actor.jump, delta), 0)
			if cheer > 0 and mode == "tiny" then
				y += math.abs(math.sin(clock * 9)) * 0.55
			end
		end
		-- legs and arms
		local prop = actor.prop
		local swing = if walk > 0.5 then math.sin(actor.step * 3) else 0
		local breath = if still then 0 else math.sin(clock * 3 + actor.id) * 0.03
		for i, side in { -1, 1 } do
			local s = swing * side
			local lx = side * actor.w * 0.24
			prop.move("Leg" .. i, CFrame.new(lx, 0.32 + math.max(s, 0) * 0.14, s * 0.2))
			prop.move("Shoe" .. i, CFrame.new(lx, 0.11 + math.max(s, 0) * 0.28, 0.12 + s * 0.34))
			local up = if mode == "fall"
					or (mode == "pass" and actor.good)
					or (mode == "tiny" and side == 1)
				then 1
				else 0
			local wave = if up == 1 then math.sin(clock * 16 + side) * 0.35 else -s * 0.3
			prop.move(
				"Arm" .. i,
				CFrame.new(side * (actor.w / 2 + 0.13 + up * 0.1), 1.25 + up * 0.75, 0.1)
					* CFrame.Angles(
						if up == 1 then 0 else wave,
						0,
						if up == 1 then side * -0.4 + wave else side * 0.12
					)
			)
		end
		if actor.hair then
			BoardKit.step(actor.hair, delta)
			poseHair(actor)
		end
		if actor.sweat then
			local k = (clock * 0.8) % 1
			actor.sweat.Position = UDim2.fromOffset(actor.w * 50 + 108, 24 + k * 70)
			actor.sweat.BackgroundTransparency = k * 0.8
		end
		-- eyes
		actor.blink -= delta
		local shut = actor.blink < 0.1 and mode ~= "fall"
		for _, lid in actor.lids do
			lid.Visible = shut
		end
		if actor.blink < 0 then
			actor.blink = 1.6 + math.random() * 3
		end
		prop.pose(
			CFrame.new(x, y + breath * size, z)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(0, 0, roll + actor.lean.value),
			math.max(size, 0.02)
		)
	end

	-- goes on behind the result card, until the host clears the world
	local connection = RunService.RenderStepped:Connect(function(delta: number)
		delta = math.min(delta, 0.1)
		clock += delta
		if not over and not ctx.alive() then
			over = true
		end
		-- the packet in the hand
		local held = grab
		pull = 0
		if held and ready then
			local at = board.hit(GATE_Z + 0.7)
			if not held.moved and math.abs(at.X - held.x) > 0.35 then
				held.moved = true
				scan = 0
				Bus.fire("Sound", "click")
			end
			if held.moved then
				pull = math.clamp(at.X - held.x, -4.4, 4.4)
			end
		end
		local want = if held
				and held.moved
				and math.abs(pull) >= PULL
			then (if pull > 0 then "in" else "out")
			else ""
		if want ~= stampMark then
			stampMark = want
			if want ~= "" then
				Bus.fire("Sound", "step")
			end
		end

		if ready and gate then
			if helpAt and clock >= helpAt then
				helpAt = nil
				help(round.packets[gate.id])
			end
			-- lamp
			local holding = ctx.level == 3
				and not scanned
				and clock > readyAt + 0.05
				and (
					UserInputService:IsKeyDown(Enum.KeyCode.S)
					or (held ~= nil and not held.moved and clock - held.at > 0.12)
				)
			if holding then
				scan += delta / Logic.SCAN_SECONDS
				if scan >= 1 then
					reveal()
				end
			elseif not scanned then
				scan = math.max(scan - delta * 3, 0)
			end
			if info.patience and not holding and not (held and held.moved) then
				patience -= delta
				if patience <= 0 then
					tooSlow()
				end
			end
			local actor = gate
			if actor then
				local at = board.hit(GATE_Z + 0.7)
				actor.look(
					math.clamp((at.X - actor.x) / 5, -1, 1),
					math.clamp(-(at.Y - BELT - 1.8) / 4, -1, 1)
				)
			end
		end
		if scanBar and scanGlow and scanLight and lampProp then
			local on = scan > 0 and ready and not scanned
			lampOut.goal = if on or (scanned and ready) then 1 else 0
			BoardKit.step(lampOut, delta)
			lampProp.pose(CFrame.new(5 - lampOut.value * 3, 0.45, 1.4), 1)
			local shown = lampOut.value > 0.06
			for _, name in { "Arm", "Head", "Tube" } do
				lampProp.parts[name].Transparency = if shown then 0 else 1
			end
			scanBar.Transparency = if on then 0 else 1
			scanBar.CFrame = board.at * CFrame.new(0, BELT + 3.1 - math.min(scan, 1) * 3, 1.95)
			scanGlow.Transparency = if on then 0.72 else (if scanned and ready then 0.88 else 1)
			scanLight.Brightness = if on then 3 else (if scanned and ready then 1.4 else 0)
		end

		for i = #actors, 1, -1 do
			local actor = actors[i]
			if actor then
				poseActor(actor, delta)
			end
		end
		card.update(delta, still)

		-- belt
		local moving = 0
		for _, actor in line do
			moving = math.max(moving, math.abs(actor.speed))
		end
		belt = (belt + moving * delta) % 0.79
		for i, rib in ribs do
			rib.CFrame = board.at * CFrame.new(-11.4 + (i - 1) * 0.79 + belt, BELT + 0.01, 0.42)
		end
		for i, arrow in arrows do
			local k = (clock * (1.2 + math.min(combo, 12) * 0.12) - i * 0.18) % 1
			arrow.Transparency = 0.25 + 0.65 * k
		end

		BoardKit.step(flap, delta)
		for i, side in { -1, 1 } do
			flaps[i].pose(
				CFrame.new(side * 1.88, BELT, 0.5)
					* CFrame.Angles(0, 0, side * math.max(flap.value, -0.05) * 1.45)
			)
		end
		BoardKit.step(boomTurn, delta)
		boom.pose(
			CFrame.new(2.75, BELT + 1.75, 1.9) * CFrame.Angles(0, 0, math.rad(math.max(boomTurn.value, -2)))
		)

		-- rules
		for _, row in rows do
			BoardKit.step(row.turn, delta)
			BoardKit.step(row.pop, delta)
			local shine = if row.state == "glow" then 0.012 * math.sin(clock * 7) else 0
			row.prop.pose(
				CFrame.new(
					-7.8,
					row.y,
					0.05 + math.sin(math.rad(math.clamp(row.turn.value, 0, 360)) / 2) * 0.9
				) * CFrame.Angles(math.rad(row.turn.value), 0, 0),
				row.pop.value + shine
			)
		end

		-- buttons
		for _, button in { buttonOut, buttonIn } do
			local here = not over
				and (over_(button) or (stampMark ~= "" and (stampMark == "in") == (button == buttonIn)))
			button.hot += ((if here then 1 else 0) - button.hot) * math.min(delta * 14, 1)
			BoardKit.step(button.press, delta)
			button.prop.pose(
				CFrame.new(button.x, BUTTON_Y, 1.5 + button.hot * 0.14 - math.max(button.press.value, 0)),
				1 + button.hot * 0.025
			)
			button.glow.Transparency = if ready then 0.45 - button.hot * 0.45 else 0.8
		end

		-- the tunnel
		flare = math.max(flare - delta * 1.8, 0)
		local warm = math.min(combo, 12) / 12
		for i, wave in rings do
			local k = (clock * (0.35 + warm * 0.4) + i / 4) % 1
			local size = 3.2 * (1 - k)
			wave.Size = Vector3.new(0.04, math.max(size, 0.05), math.max(size, 0.05))
			wave.Color = flareColor:Lerp(COLORS.blue, k * 0.6)
			wave.Transparency = 0.93 - k * 0.28 - flare * 0.35
		end
		for i, bit in rim do
			local k = (clock * (0.6 + warm) + i / 20) % 1
			bit.Color = flareColor:Lerp(COLORS.white, math.max(0, 1 - k * 5) * 0.7 + flare * 0.3)
		end
		portalLight.Color = flareColor
		portalLight.Brightness = 1.2 + warm * 1.2 + flare * 4
		if flare == 0 then
			flareColor = COLORS.portal
		end

		for i = #bubbles, 1, -1 do
			local bubble = bubbles[i]
			bubble.t += delta
			local grow = math.min(bubble.t / 0.14, 1)
			local leave = math.clamp((bubble.life - bubble.t) / 0.12, 0, 1)
			local k = math.max(grow * leave * (1 + 0.12 * math.sin(grow * math.pi)), 0.02)
			bubble.part.Size = Vector3.new(bubble.w * k, 1.3 * k, 0.05)
			bubble.part.CFrame = board.at * CFrame.new(bubble.at + Vector3.new(0, bubble.t * 0.12, 0))
			if bubble.t >= bubble.life then
				bubble.part:Destroy()
				table.remove(bubbles, i)
			end
		end
	end)
	ctx.cleanup(function()
		connection:Disconnect()
	end)

	-- Feierabend ------------------------------------------------------------------------------
	local slats: { BasePart } = {}
	finale = function()
		setPhase("end")
		ready = false
		ctx.status(TEXT.closing)
		card.go(CARD.X, CARD.Y + 0.6, 0.3, 0.03)
		for _, light in lamps do
			UIKit.tween(light, 0.7, { Brightness = 0.35, Color = hex("#FFB072") })
		end
		Bus.fire("Sound", "door")
		for i = 1, 7 do
			slats[i] = part("Slat", 3.7, 0.5, 0.12, PORTAL.X, 0.4, 0.5, {
				Color = if i == 4 then COLORS.red else COLORS.steel,
				Material = METAL,
				Transparency = 1,
			})
			local slat = slats[i]
			ctx.after(0.15 + (7 - i) * 0.05, function()
				slat.Transparency = 0
				UIKit.tween(slat, 0.12 + i * 0.035, {
					CFrame = board.at * CFrame.new(PORTAL.X, 0.35 - i * 0.51, 0.5),
				}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
		end
		ctx.after(0.62, function()
			Bus.fire("Sound", "locked")
			label(BoardKit.screen(slats[4], 370, 50), "FEIERABEND", 0, 0, 370, 50, 44, COLORS.white, {
				TextXAlignment = CENTER,
			})
		end)
		-- the green wave
		for i, slot in slots do
			local row, col = (i - 1) // 4, (i - 1) % 4
			ctx.after(0.85 + row * 0.16 + col * 0.05, function()
				slot.led.Material, slot.led.Color = NEON, COLORS.green
				local flash = box(slot.gui, 0, 0, 132, 102, COLORS.green, { z = 8, t = 0.1 })
				UIKit.tween(flash, 0.55, { BackgroundTransparency = 1 })
				if slot.face then
					UIKit.tween(
						slot.face,
						0.18,
						{ Position = UDim2.fromOffset(66, 38) },
						Enum.EasingStyle.Back
					)
				end
				if col == 0 then
					Bus.fire("Sound", "correct")
				end
			end)
		end
		-- and the smallest packet of the world
		ctx.after(1.15, function()
			ctx.status(TEXT.tiny)
			local packet: Logic.Packet = {
				id = 99,
				label = {
					name = "Tiny.txt",
					from = "Musterstadt",
					to = "Everybody",
					kind = "mail",
					weight = 1,
					stamp = "green",
				},
				truth = round.packets[1].truth,
				tell = nil,
				field = nil,
				lie = false,
				phase = 1,
				extra = 6,
				hello = "",
			}
			local tiny = newActor(packet)
			tiny.mode = "tiny"
			tiny.mood("laugh")
			table.insert(actors, tiny)
			ctx.after(0.8, function()
				say("Hallo? Am I late?", 0.4, -0.75, 1.9, "down", 1.1)
				Bus.fire("Sound", "phone")
			end)
			ctx.after(1.5, function()
				local badge = BoardKit.prop(board, "Badge")
				local plate =
					badge.add("Plate", Vector3.new(3.4, 1.9, 0.12), CFrame.new(), { Color = COLORS.white })
				badge.add("Hook", Vector3.new(0.5, 0.24, 0.2), CFrame.new(0, 1, 0), { Color = COLORS.steel })
				local gui = BoardKit.screen(plate, 340, 190)
				box(gui, 0, 0, 340, 62, COLORS.red)
				label(
					gui,
					"VISITOR",
					0,
					0,
					340,
					62,
					54,
					COLORS.white,
					{ TextXAlignment = CENTER, ZIndex = 2 }
				)
				label(gui, "Tiny.txt", 0, 62, 340, 124, 74, COLORS.ink, { TextXAlignment = CENTER })
				local mover = BoardKit.mover(badge, 5, 3, 2.4, 0.2)
				mover.go(0, 1.5, 1.8, 1.25)
				mover.roll.speed = 500
				local badgeRun = RunService.RenderStepped:Connect(function(delta: number)
					mover.update(delta, still)
				end)
				ctx.cleanup(function()
					badgeRun:Disconnect()
				end)
				cheer = 1
				ctx.status(TEXT.badge)
				Bus.fire("Sound", "cheer")
				ctx.after(0.25, function()
					Bus.fire("Sound", "promotion")
					spark(0, 1.4, {
						count = 34,
						speed = 640,
						life = 1.2,
						size = 10,
						up = true,
						gravity = 700,
						colors = { COLORS.green, COLORS.yellow, COLORS.white, COLORS.red },
					})
				end)
				ctx.after(1.35, ctx.finish)
			end)
		end)
	end

	ctx.progress(0)
	ctx.status(if ctx.level == 3 then (if ctx.exam then TEXT.oddExam else TEXT.odd) else TEXT.start)
	fillLine()
	for _, actor in line do
		actor.x = math.max(actor.goal - 3, START_X)
	end
	ctx.after(0.55, nextPacket)
end

return { play = play } :: TaskCtx.Task
