--!strict
--[[
Cool the Servers: a server room as a cut-away model. Air guides from the tray lead the cold air to the racks.
Rules: shared/tasks/CoolServersLogic. The air is made of small bodies that read the pieces themselves, cell by cell.
For the robot: the folder Board carries Room, Busy, HintPiece, HintX, HintY, HintTurn; Dot<x>_<y> are the cells,
the models Piece1.. carry Kind, Turn, X, Y (0 = in the tray).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("CoolServersLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = {
		"Click a guide to turn it. Blue air into the blue mouths of the racks.",
		"A splitter makes two half streams. The one with the hat wants only half.",
		"Lead the cold air to the racks. And do not trust the big fan.",
	},
	room = {
		"Next room. Same summer.",
		"Next room. It smells like warm dust in here.",
		"Last room. The racks already look at you.",
	},
	printer = "An old printer blows hot air at a rack. Put the plate in between.",
	closed = "One rack has a closed ceiling. Its hot air needs a way out too.",
	fan = "The air runs out of breath after a while. A fan pushes it on.",
	hold = "Hold on, everybody is getting comfortable ...",
	happy = {
		"Ahhh.",
		"Much better.",
		"That is the spot.",
		"Cool.",
		"Fresh as May.",
		"Thank you, says the rack.",
	},
	off = {
		"Too hot. That rack needs a little lie-down.",
		"One rack switched itself off. It comes back.",
		"That was 40 degrees too many.",
	},
	clonk = "CLONK. The big fan is broken!",
	other = "The spare cooler starts on the other side. Move the guides!",
	roomDone = { "Room %d is cool.", "Room %d: 21 degrees and happy." },
	hint = "Look at the yellow frame. Just saying.",
	cold = "Brrr. The one with the hat wants only half the air.",
	final = "Mmmh. Who opened the winter?",
	tray = "AIR GUIDES",
	turnKey = "Click or R turns",
	names = { curve = "Curve", split = "Splitter", fan = "Fan", panel = "Plate" },
	printerName = "OLD PRINTER",
	half = "HALF AIR",
}
local function hex(text: string): Color3
	return Color3.fromHex(text)
end
local COLORS = {
	wall = hex("#2B3645"),
	wallLine = hex("#3A485A"),
	floor = hex("#5B6470"),
	floorLine = hex("#454D58"),
	steel = hex("#A9B2BE"),
	steelDark = hex("#59626E"),
	white = hex("#EEF2F6"),
	black = hex("#15181C"),
	rack = hex("#2B313A"),
	cold = hex("#46B4FF"),
	coldSoft = hex("#A8E2FF"),
	hot = hex("#FF6A33"),
	hotSoft = hex("#FFB070"),
	green = hex("#3DD68C"),
	mint = hex("#5CF0D0"),
	yellow = hex("#FFC43D"),
	red = hex("#E4003B"),
	guide = hex("#F2F5F8"),
	guideBase = hex("#3A4653"),
	split = hex("#3DD6C3"),
	fan = hex("#FFC43D"),
	panel = hex("#C98A3C"),
	beige = hex("#D8CDB4"),
	skin = hex("#FFFFFF"),
}
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local CYLINDER, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local COLS, ROWS = Logic.COLS, Logic.ROWS
local DX, DY = Logic.DX, Logic.DY
local C = 1.56 -- one cell, studs
local ROOM_W, ROOM_H = C * COLS, C * ROWS
local LEFT = -ROOM_W / 2 - 2.1 -- left edge of the grid
local BOTTOM = -6.05
local AIR_Z = 1.05
local TRAY_X = LEFT + ROOM_W + 3.75
local TRAY_W = 3.5
local TURN = math.pi / 2
local FACE = CFrame.Angles(0, TURN, 0) -- a cylinder that looks at the player

local function cellX(x: number): number
	return LEFT + (x - 0.5) * C
end
local function cellY(y: number): number
	return BOTTOM + (y - 0.5) * C
end

-- blue, green, orange, red with the temperature
local HEAT = {
	{ 0, hex("#7FD0FF") },
	{ 0.2, hex("#4CC4FF") },
	{ 0.3, hex("#35D6A0") },
	{ 0.56, hex("#3DD68C") },
	{ 0.66, hex("#FFC23D") },
	{ 0.8, hex("#FF8330") },
	{ 1, hex("#FF2A2A") },
} :: { { any } }
local function heatColor(t: number): Color3
	for i = 2, #HEAT do
		if t <= HEAT[i][1] then
			local a, b = HEAT[i - 1], HEAT[i]
			return (a[2] :: Color3):Lerp(b[2], math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1))
		end
	end
	return HEAT[#HEAT][2]
end

-- The way of the air through a cell: k from 0 to 1, side = distance to the middle line.
local function along(dir: number, out: number, k: number, side: number): (number, number, number)
	if dir == out then
		local x, y = DX[dir] * (k - 0.5) * C, DY[dir] * (k - 0.5) * C
		return x - DY[dir] * side, y + DX[dir] * side, dir * TURN
	end
	-- quarter circle around the corner between the two open sides
	local from = (dir + 2) % 4
	local cx, cy = (DX[from] + DX[out]) * C / 2, (DY[from] + DY[out]) * C / 2
	local left = (dir + 1) % 4 == out
	local r = C / 2 + (if left then -side else side)
	local a = math.atan2(-DY[out], -DX[out]) + (if left then 1 else -1) * k * TURN
	return cx + math.cos(a) * r, cy + math.sin(a) * r, a + (if left then TURN else -TURN)
end

type PieceView = {
	piece: Logic.Piece,
	mover: BoardKit.Mover,
	turn: number, -- quarter turns shown, counts on
	rotor: number,
}
type Mood = "hot" | "warm" | "good" | "cold" | "off"
type RackView = {
	rack: Logic.Rack,
	prop: BoardKit.Prop,
	size: BoardKit.Spring,
	hop: BoardKit.Spring,
	mood: Mood?,
	fresh: boolean, -- was happy in this part of the room already
	face: { [string]: any },
	leds: { Frame },
	shade: number,
}
type NozzleView = { prop: BoardKit.Prop, cooler: number, speed: number, dir: number, x: number, y: number }
type Bit = {
	part: BasePart,
	live: boolean,
	free: boolean, -- left its stream and fades
	hot: boolean,
	x: number,
	y: number,
	dir: number,
	out: number,
	k: number,
	side: number,
	z: number,
	left: number,
	age: number,
	px: number,
	py: number,
	vx: number,
	vy: number,
	size: number,
}

-- pieces ------------------------------------------------------------------------------------------

local function buildPiece(board: BoardKit.Board, name: string, kind: Logic.Kind): BoardKit.Prop
	local prop = BoardKit.prop(board, name)
	local s = C * 0.94
	prop.add("Base", Vector3.new(s, s, 0.12), CFrame.new(0, 0, -0.42), { Color = COLORS.guideBase })
	-- corners, so that the base reads as a mounting plate
	for i = 0, 3 do
		prop.add(
			"Screw" .. i,
			Vector3.new(0.06, 0.15, 0.15),
			CFrame.Angles(0, 0, i * TURN + TURN / 2) * CFrame.new(s * 0.62, 0, -0.34) * FACE,
			{ Shape = CYLINDER, Color = COLORS.steelDark, Material = METAL }
		)
	end
	local function rail(id: string, x: number, y: number, angle: number, long: number, color: Color3)
		prop.add(
			id,
			Vector3.new(long, 0.13, 0.78),
			CFrame.new(x, y, 0) * CFrame.Angles(0, 0, angle),
			{ Color = color }
		)
		prop.add(
			id .. "Edge",
			Vector3.new(long, 0.16, 0.06),
			CFrame.new(x, y, 0.41) * CFrame.Angles(0, 0, angle),
			{ Color = COLORS.steel, Material = METAL }
		)
	end
	-- a rail around the corner at (sx, sy) * C/2
	local function arc(id: string, sx: number, sy: number, r: number, count: number, color: Color3)
		local from = math.atan2(-sy, -sx) - TURN / 2
		for i = 1, count do
			local a = from + (i - 0.5) / count * TURN
			rail(
				id .. i,
				sx * C / 2 + math.cos(a) * r,
				sy * C / 2 + math.sin(a) * r,
				a + TURN,
				TURN * r / count * 1.08,
				color
			)
		end
	end
	if kind == "curve" then
		arc("Outer", 1, 1, C * 0.86, 6, COLORS.guide)
		arc("Inner", 1, 1, C * 0.2, 2, COLORS.guide)
	elseif kind == "split" then -- stem on the right, arms up and down
		arc("Up", 1, 1, C * 0.2, 2, COLORS.split)
		arc("Down", 1, -1, C * 0.2, 2, COLORS.split)
		rail("Back", -C * 0.37, 0, TURN, C * 0.94, COLORS.split)
		-- the nose that cuts the air
		for i = -1, 1, 2 do
			rail("Nose" .. i, -C * 0.22, i * C * 0.13, i * 0.72, C * 0.42, COLORS.split)
		end
	elseif kind == "fan" then -- blows to the right
		for i = -1, 1, 2 do
			rail("Side" .. i, 0, i * C * 0.42, 0, C * 0.94, COLORS.fan)
		end
		prop.add("Ring", Vector3.new(0.1, C * 0.8, C * 0.8), CFrame.new(0, 0, -0.3) * FACE, {
			Shape = CYLINDER,
			Color = hex("#4A3B14"),
		})
		for i = 1, 4 do
			prop.add("Blade" .. i, Vector3.new(C * 0.36, 0.26, 0.05), CFrame.new(), {
				Color = COLORS.fan,
				Transparency = 0.15,
			})
		end
		prop.add("Hub", Vector3.new(0.4, 0.34, 0.34), CFrame.new(0, 0, 0.02) * FACE, {
			Shape = CYLINDER,
			Color = COLORS.black,
		})
		for i = 1, 2 do -- arrow
			for side = -1, 1, 2 do
				prop.add(
					"Arrow" .. i .. side,
					Vector3.new(0.34, 0.1, 0.06),
					CFrame.new(C * (0.1 + i * 0.13), side * 0.11, 0.38) * CFrame.Angles(0, 0, -side * 0.75),
					{ Color = COLORS.white, Material = NEON }
				)
			end
		end
	else
		prop.add("Plate", Vector3.new(C * 0.86, C * 0.86, 0.7), CFrame.new(0, 0, -0.02), {
			Color = COLORS.panel,
			Material = METAL,
		})
		for i = -1, 1 do
			prop.add(
				"Stripe" .. i,
				Vector3.new(C * 0.7, 0.12, 0.06),
				CFrame.new(0, i * 0.36, 0.35) * CFrame.Angles(0, 0, 0.6),
				{ Color = COLORS.black }
			)
		end
		prop.add("Knob", Vector3.new(0.2, 0.36, 0.36), CFrame.new(0, 0, 0.42) * FACE, {
			Shape = CYLINDER,
			Color = COLORS.white,
		})
	end
	return prop
end
local function spinPiece(view: PieceView)
	for i = 1, 4 do
		view.mover.prop.move(
			"Blade" .. i,
			CFrame.Angles(0, 0, view.rotor + i * TURN)
				* CFrame.new(C * 0.2, 0, 0.12)
				* CFrame.Angles(0.45, 0, 0)
		)
	end
	view.mover.awake = true
end

-- racks -------------------------------------------------------------------------------------------

local FW, FH = 280, 600 -- canvas of a rack front
local function buildRack(board: BoardKit.Board, rack: Logic.Rack): RackView
	local prop = BoardKit.prop(board, "Rack" .. rack.id)
	local w, h, d = C * 0.92, C * 1.96, 1.35
	local z = 0.95
	local function add(
		id: string,
		sw: number,
		sh: number,
		sd: number,
		x: number,
		y: number,
		pz: number,
		p: any
	)
		return prop.add(id, Vector3.new(sw, sh, sd), CFrame.new(x, y, pz), p)
	end
	add("Body", w, h, d, 0, 0, z, { Color = COLORS.rack })
	add("Top", w * 0.7, 0.1, d * 0.7, 0, h / 2 + 0.03, z, { Color = COLORS.hot, Material = NEON })
	for i = -2, 2 do
		add("Grate" .. i, 0.07, 0.14, d * 0.74, i * w * 0.15, h / 2 + 0.05, z, { Color = COLORS.black })
	end
	local front = add("Front", w * 0.84, h * 0.94, 0.08, 0, 0, z + d / 2 + 0.03, { Color = COLORS.black })
	for side = -1, 1, 2 do
		add("Strip" .. side, 0.1, h * 0.96, 0.14, side * w * 0.46, 0, z + d / 2 + 0.03, { Material = NEON })
	end
	-- the mouth for the cold air
	local dir = if rack.side == 0 then 1 else -1
	local my = (rack.inlet - 0.5) * C
	add(
		"Mouth",
		0.12,
		C * 0.66,
		d * 0.8,
		dir * (w / 2 + 0.03),
		my,
		z,
		{ Color = COLORS.cold, Material = NEON }
	)
	for i = -1, 1, 2 do
		prop.add(
			"Lip" .. i,
			Vector3.new(0.52, 0.14, d * 0.95),
			CFrame.new(dir * (w / 2 + 0.1), my + i * C * 0.4, z) * CFrame.Angles(0, 0, dir * i * 0.5),
			{ Color = COLORS.cold }
		)
	end
	if rack.shy then
		add(
			"Hat",
			w * 0.8,
			0.34,
			0.5,
			0,
			h / 2 - 0.1,
			z + 0.6,
			{ Color = COLORS.red, Material = Enum.Material.Fabric }
		)
		add("Brim", w * 0.92, 0.2, 0.6, 0, h / 2 - 0.3, z + 0.62, {
			Color = COLORS.white,
			Material = Enum.Material.Fabric,
		})
		add("Bobble", 0.36, 0.36, 0.36, 0, h / 2 + 0.14, z + 0.62, { Shape = BALL, Color = COLORS.white })
	end
	-- the scarf for cold times
	for i = 1, 5 do
		add("Scarf" .. i, w * 0.21, 0.36, 0.24, (i - 3) * w * 0.2, 0.02, z + d / 2 + 0.14, {
			Color = if i % 2 == 0 then COLORS.white else COLORS.red,
			Material = Enum.Material.Fabric,
			Transparency = 1,
		})
	end
	for i = 1, 3 do
		add("Tail" .. i, 0.34, 0.24, 0.16, w * 0.24, -0.1 - i * 0.23, z + d / 2 + 0.2, {
			Color = if i % 2 == 0 then COLORS.white else COLORS.red,
			Material = Enum.Material.Fabric,
			Transparency = 1,
		})
	end

	local gui = BoardKit.screen(front, FW, FH)
	local back = UIKit.box(gui, 0, 0, FW, FH, COLORS.white, { name = "Back" })
	local face: { [string]: any } = { back = back }
	local top = if rack.shy then 118 else 70
	UIKit.box(back, 12, top - 40, FW - 24, 236, COLORS.black, { t = 0.82, r = 40 })
	for i, x in { 78, 202 } do
		local eye = UIKit.box(back, x, top + 46, 74, 84, COLORS.skin, { c = true, rr = 0.5 })
		local pupil = UIKit.box(eye, 40, 46, 38, 44, COLORS.black, { c = true, rr = 0.5 })
		UIKit.box(pupil, 25, 12, 13, 14, COLORS.white, { c = true, rr = 0.5 })
		face["eye" .. i], face["pupil" .. i] = eye, pupil
		face["lid" .. i] = UIKit.box(back, x, top + 46, 78, 12, COLORS.black, { c = true, r = 6 })
		face["brow" .. i] = UIKit.box(back, x, top - 8, 66, 13, COLORS.black, { c = true, r = 6 })
		face["cheek" .. i] = UIKit.box(
			back,
			if i == 1 then 44 else 236,
			top + 104,
			44,
			26,
			hex("#FF7C9A"),
			{ c = true, rr = 0.5, t = 0.35 }
		)
	end
	-- mouths: a circle behind a window
	local smile = UIKit.box(back, FW / 2, top + 134, 110, 46, COLORS.black, { c = true, t = 1, clip = true })
	UIKit.box(smile, 55, -8, 104, 104, COLORS.black, { c = true, rr = 0.5 })
	local tongue = UIKit.box(smile, 55, 44, 56, 34, hex("#FF5C7A"), { c = true, rr = 0.5 })
	tongue.ZIndex = 2
	local sad = UIKit.box(back, FW / 2, top + 134, 110, 40, COLORS.black, { c = true, t = 1, clip = true })
	UIKit.box(sad, 55, 48, 92, 92, COLORS.black, { c = true, rr = 0.5 })
	face.smile, face.sad = smile, sad
	face.line = UIKit.box(back, FW / 2, top + 132, 64, 12, COLORS.black, { c = true, r = 6 })
	face.teeth = UIKit.box(
		back,
		FW / 2,
		top + 134,
		96,
		30,
		COLORS.white,
		{ c = true, r = 8, stroke = COLORS.black, sw = 6 }
	)
	for i = 1, 5 do
		UIKit.box(face.teeth, i * 16, 15, 4, 30, COLORS.black, { c = true })
	end
	for i = 1, 4 do
		local drop = UIKit.box(back, 0, 0, 20, 30, hex("#5CC8FF"), { c = true, rr = 0.5, z = 3 })
		UIKit.box(drop, 7, 10, 5, 9, COLORS.white, { c = true, rr = 0.5 })
		face["drop" .. i] = drop
	end
	-- servers with lamps
	local leds = {}
	for i = 0, 2 do
		local y = 322 + i * 58
		local unit = UIKit.box(back, 16, y, FW - 32, 48, COLORS.black, { r = 8, t = 0.12 })
		UIKit.box(unit, 16, 21, 92, 6, COLORS.steelDark, { r = 3 })
		for k = 0, 4 do
			table.insert(
				leds,
				UIKit.box(unit, 136 + k * 22, 24, 13, 13, COLORS.green, { c = true, rr = 0.5 })
			)
		end
	end
	-- thermometer
	local scale = UIKit.box(back, 18, 520, FW - 36, 40, COLORS.black, { r = 20, t = 0.1 })
	local long = FW - 56
	UIKit.box(scale, 10, 12, long, 16, hex("#4CB8FF"), { r = 8 })
	UIKit.box(scale, 10 + long * 0.66, 12, long * 0.34, 16, hex("#FF5A2A"), { r = 8 })
	UIKit.box(scale, 10 + long * Logic.LOW, 8, long * (Logic.HIGH - Logic.LOW), 24, COLORS.green, { r = 6 })
	local pin = UIKit.box(
		scale,
		10,
		20,
		14,
		52,
		COLORS.white,
		{ c = true, r = 7, stroke = COLORS.black, sw = 4, z = 3 }
	)
	face.pin, face.long = pin, long
	local sleep = UIKit.label({
		Parent = back,
		Text = "z z z",
		TextSize = 54,
		Position = UDim2.fromOffset(30, top - 60),
		Size = UDim2.fromOffset(FW - 60, 60),
		TextColor3 = COLORS.white,
		FontFace = UIKit.fontHeavy,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
	})
	face.sleep = sleep
	if rack.shy then
		local sign = UIKit.box(back, 18, 262, FW - 36, 50, COLORS.white, { r = 10, z = 2 })
		UIKit.label({
			Parent = sign,
			Text = TEXT.half,
			TextSize = 40,
			Size = UDim2.fromScale(1, 1),
			TextColor3 = COLORS.red,
			FontFace = UIKit.fontHeavy,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			ZIndex = 3,
		})
	end
	return {
		rack = rack,
		prop = prop,
		size = BoardKit.spring(0.01, 260, 18),
		hop = BoardKit.spring(0, 320, 12),
		mood = nil,
		fresh = false,
		face = face,
		leds = leds,
		shade = rack.id * 1.7,
	}
end
local function moodOf(rack: Logic.Rack): Mood
	if rack.off > 0 then
		return "off"
	elseif rack.temp < Logic.LOW then
		return "cold"
	elseif rack.temp <= Logic.HIGH then
		return "good"
	end
	return if rack.temp > 0.84 then "hot" else "warm"
end
local function showMood(view: RackView, mood: Mood)
	view.mood = mood
	local f = view.face
	f.smile.Visible = mood == "good"
	f.sad.Visible = mood == "warm" or mood == "hot"
	f.teeth.Visible = mood == "cold"
	f.line.Visible = mood == "off"
	f.sleep.Visible = mood == "off"
	for i = 1, 2 do
		f["eye" .. i].Visible = mood ~= "off"
		f["lid" .. i].Visible = mood == "off"
		f["cheek" .. i].Visible = mood == "good" or mood == "hot"
		f["brow" .. i].Visible = mood ~= "off"
		local out = if i == 1 then -1 else 1
		f["brow" .. i].Rotation = if mood == "good" then out * 8 else out * 20
	end
	for i = 1, 4 do
		f["drop" .. i].Visible = false
	end
	for i = 1, 5 do
		view.prop.parts["Scarf" .. i].Transparency = if mood == "cold" then 0 else 1
	end
	for i = 1, 3 do
		view.prop.parts["Tail" .. i].Transparency = if mood == "cold" then 0 else 1
	end
end

-- the task ----------------------------------------------------------------------------------------

local function play(ctx: TaskCtx.Ctx)
	local info = Logic.levels[ctx.level]
	local gloves = ctx.tools.MSol == true
	local calm = ctx.reducedMotion
	local board = BoardKit.open(ctx, 6.4, 3.6, 2.05)
	local middle = 0.25
	ctx.camera(BoardKit.view(board, middle, 5.05), 0.6)
	local function roll(): number
		return ctx.random:NextNumber()
	end
	-- small things of the picture may be random without the seed
	local loose = Random.new(ctx.random:NextInteger(1, 1e6))
	local function pick(list: { string }): string
		return list[loose:NextInteger(1, #list)]
	end

	local roomIndex = 0
	local room: Logic.Room
	local busy = true -- no input: a room is coming or going, or the end
	local clock = 0
	local pieces: { PieceView } = {}
	local racks: { RackView } = {}
	local nozzles: { NozzleView } = {}
	local extras: { { prop: BoardKit.Prop, spin: number? } } = {}
	local loadParts: { Instance } = {} -- things that only belong to this room
	local dragged: PieceView? = nil
	local pressed = Vector2.zero
	local wentFar = false
	local hovered: PieceView? = nil
	local hintAfter = info.hint
	local hintSpot: Logic.Spot? = nil
	local hintPiece: Logic.Piece? = nil
	local shake = 0
	local wave = -10 -- when the wave of light started
	local breeze = false
	local folder = board.folder
	folder:SetAttribute("Busy", true)

	local function part(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		props: any
	)
		return BoardKit.part(board, name, Vector3.new(w, h, d), CFrame.new(x, y, z), props)
	end

	-- the room itself
	local right = LEFT + ROOM_W
	local ceiling = BOTTOM + ROOM_H
	local midX = LEFT + ROOM_W / 2
	part("Wall", ROOM_W + 2, ROOM_H, 0.2, midX, BOTTOM + ROOM_H / 2, 0.1, { Color = COLORS.wall })
	for x = 1, COLS - 1 do
		part("Seam", 0.05, ROOM_H, 0.05, LEFT + x * C, BOTTOM + ROOM_H / 2, 0.21, { Color = COLORS.wallLine })
	end
	for y = 1, ROWS - 1 do
		part("Seam", ROOM_W, 0.05, 0.05, midX, BOTTOM + y * C, 0.21, { Color = COLORS.wallLine })
	end
	for x = 1, COLS do
		for y = 1, ROWS do
			part(`Dot{x}_{y}`, 0.05, 0.16, 0.16, cellX(x), cellY(y), 0.24, { Color = COLORS.steelDark }).CFrame = board.at
				* CFrame.new(cellX(x), cellY(y), 0.24)
				* FACE
		end
	end
	part(
		"Floor",
		ROOM_W + 2.2,
		0.36,
		2.6,
		midX,
		BOTTOM - 0.18,
		1.3,
		{ Color = COLORS.floor, Material = METAL }
	)
	for x = 0, COLS do
		part("Tile", 0.05, 0.02, 2.6, LEFT + x * C, BOTTOM + 0.01, 1.3, { Color = COLORS.floorLine })
	end
	local floorLight =
		part("FloorLight", ROOM_W + 2.2, 0.16, 0.08, midX, BOTTOM - 0.2, 2.63, { Color = COLORS.black })
	local holdLight =
		part("HoldLight", 0.05, 0.2, 0.1, LEFT, BOTTOM - 0.2, 2.65, { Color = COLORS.mint, Material = NEON })
	for side = -1, 1, 2 do
		local x = midX + side * (ROOM_W / 2 + 0.98)
		part(
			"Side",
			0.24,
			ROOM_H + 1.1,
			0.6,
			x,
			BOTTOM + ROOM_H / 2 + 0.55,
			0.3,
			{ Color = COLORS.steelDark, Material = METAL }
		)
	end
	part(
		"Roof",
		ROOM_W + 2.2,
		0.16,
		1.2,
		midX,
		ceiling + 1.08,
		0.6,
		{ Color = COLORS.steelDark, Material = METAL }
	)
	part("RoofBack", ROOM_W + 2, 1, 0.2, midX, ceiling + 0.55, 0.1, { Color = hex("#2A1F1C") })
	local lamp = part("Lamp", 0.2, 0.2, 0.2, midX, 0, 9, { Transparency = 1 })
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color = 26, 0.9, hex("#EAF4FF")
	light.Parent = lamp
	-- quiet light in the colour of the room
	local mood = part("MoodLamp", 0.2, 0.2, 0.2, midX, -1, 5.5, { Transparency = 1 })
	local moodLight = Instance.new("PointLight")
	moodLight.Range, moodLight.Brightness = 20, 0.7
	moodLight.Parent = mood

	-- the tray
	local slots: { [string]: { x: number, y: number, label: TextLabel, sign: BasePart } } = {}
	do
		local top, low = ceiling + 1.16, BOTTOM - 0.36
		part("Tray", TRAY_W, top - low, 0.3, TRAY_X, (top + low) / 2, 0.15, { Color = hex("#39424E") })
		part("TrayEdge", TRAY_W + 0.14, 0.12, 0.9, TRAY_X, low, 0.45, { Color = COLORS.red })
		local head = part("TrayHead", TRAY_W - 0.2, 1.7, 0.1, TRAY_X, top - 1, 0.36, { Color = COLORS.black })
		local gui = BoardKit.screen(head, 400, 206)
		UIKit.box(gui, 0, 0, 400, 206, COLORS.black)
		UIKit.label({
			Name = "RoomText",
			Parent = gui,
			Text = "",
			TextSize = 46,
			Position = UDim2.fromOffset(20, 8),
			Size = UDim2.fromOffset(360, 56),
			TextColor3 = COLORS.white,
			FontFace = UIKit.fontBold,
		})
		for i = 1, 4 do
			local lampBox =
				UIKit.box(gui, 20 + (i - 1) * 92, 76, 78, 54, COLORS.red, { r = 12, name = "Rack" .. i })
			UIKit.label({
				Name = "Text",
				Parent = lampBox,
				Text = "",
				TextSize = 34,
				Size = UDim2.fromScale(1, 1),
				TextColor3 = COLORS.black,
				FontFace = UIKit.fontHeavy,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
			})
		end
		UIKit.box(gui, 20, 148, 360, 36, hex("#2A323C"), { r = 18 })
		UIKit.box(gui, 20, 148, 0, 36, COLORS.mint, { r = 18, name = "Hold" })
	end
	local head = folder:FindFirstChild("TrayHead") :: BasePart
	local headGui = head:FindFirstChild("Screen") :: SurfaceGui
	local roomText = headGui:FindFirstChild("RoomText") :: TextLabel
	local holdBar = headGui:FindFirstChild("Hold") :: Frame

	-- the frame that shows where a piece would go, and the yellow one of the hint
	local function frame(name: string, color: Color3): { BasePart }
		local list = {}
		for i = 0, 3 do
			local long = i % 2 == 0
			local bar = part(name .. i, if long then 0.1 else C, if long then C else 0.1, 0.1, 0, 0, 0, {
				Color = color,
				Material = NEON,
				Transparency = 1,
			})
			list[i + 1] = bar
		end
		return list
	end
	local ghost, hintFrame = frame("Ghost", COLORS.mint), frame("Hint", COLORS.yellow)
	local function showFrame(list: { BasePart }, x: number?, y: number?, color: Color3?, grow: number?)
		for i, bar in list do
			bar.Transparency = if x then 0.1 else 1
			if x and y then
				local d = (i - 1) % 4
				local r = C / 2 * (grow or 1)
				bar.CFrame = board.at * CFrame.new(cellX(x) + DX[d] * r, cellY(y) + DY[d] * r, 0.42)
				bar.Color = color or bar.Color
			end
		end
	end

	-- the glow along the streams
	local glows: { { part: BasePart, at: CFrame, hot: boolean, far: number, thin: number, t: number } } = {}
	local glowPool: { BasePart } = {}
	local flowAge = 0
	local function showFlow()
		local used = 0
		table.clear(glows)
		local function put(x: number, y: number, angle: number, long: number, step: Logic.Step, z: number)
			used += 1
			local bar = glowPool[used]
			if not bar then
				if used > 260 then
					return
				end
				bar = part(
					"Glow",
					1,
					1,
					0.1,
					0,
					0,
					0,
					{ Material = NEON, Transparency = 1, CastShadow = false }
				)
				glowPool[used] = bar
			end
			local wide = (if step.hot then 0.34 else 0.62) * math.sqrt(step.amount) + 0.12
			bar.Size = Vector3.new(long, wide, 0.08)
			bar.CFrame = board.at * CFrame.new(x, y, z) * CFrame.Angles(0, 0, angle)
			bar.Color = if step.hot then COLORS.hot else COLORS.cold
			bar.Transparency = 0.6 + (1 - step.left) * 0.28
		end
		for i, step in room.flow.steps do
			local x, y = cellX(step.x), cellY(step.y)
			local z = AIR_Z - 0.3 + (i % 7) * 0.012 + if step.hot then -0.12 else 0
			if not step.out then
				local ax, ay, a = along(step.dir, step.dir, 0.25, 0)
				put(x + ax, y + ay, a, C / 2, step, z)
			elseif step.out == step.dir then
				put(x, y, step.dir * TURN, C, step, z)
			else
				for k = 1, 4 do
					local ax, ay, a = along(step.dir, step.out, (k - 0.5) / 4, 0)
					put(x + ax, y + ay, a, C * TURN / 2 / 4 * 1.12, step, z + k * 0.002)
				end
			end
		end
		for i = used + 1, #glowPool do
			glowPool[i].Transparency = 1
		end
	end

	-- the air
	local bits: { Bit } = {}
	local MAX = if calm then 90 else 190
	for i = 1, MAX do
		local b =
			part("Air", 0.6, 0.15, 0.15, 0, -60, 0, { Material = NEON, Transparency = 1, CastShadow = false })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = b
		bits[i] = {
			part = b,
			live = false,
			free = false,
			hot = false,
			x = 0,
			y = 0,
			dir = 0,
			out = 0,
			k = 0,
			side = 0,
			z = 0,
			left = 0,
			age = 0,
			px = 0,
			py = 0,
			vx = 0,
			vy = 0,
			size = 1,
		}
	end
	local nextBit = 1
	local function newBit(hot: boolean): Bit
		local bit = bits[nextBit]
		for _ = 1, 12 do
			if not bit.live then
				break
			end
			nextBit = nextBit % MAX + 1
			bit = bits[nextBit]
		end
		nextBit = nextBit % MAX + 1
		bit.live, bit.free, bit.hot, bit.age = true, false, hot, 0
		bit.size = loose:NextNumber(0.75, 1.25)
		bit.z = AIR_Z + loose:NextNumber(-0.28, 0.4)
		bit.part.Color = if hot
			then COLORS.hot:Lerp(COLORS.hotSoft, loose:NextNumber())
			else COLORS.cold:Lerp(COLORS.white, loose:NextNumber(0.15, 0.95))
		return bit
	end
	local function release(bit: Bit, power: number)
		bit.free, bit.age = true, 0
		local d = bit.dir
		bit.vx = -DX[d] * power * loose:NextNumber(0.2, 1) + DY[d] * loose:NextNumber(-1, 1) * power * 1.3
		bit.vy = -DY[d] * power * loose:NextNumber(0.2, 1) + DX[d] * loose:NextNumber(-1, 1) * power * 1.3
	end
	local function choose(bit: Bit, fromEntry: boolean) -- reads the piece of the cell
		local piece = Logic.pieceAt(room, bit.x, bit.y)
		if not piece then
			bit.out = bit.dir
			return
		end
		local outs = Logic.through(piece.kind, piece.turn, bit.dir)
		if #outs == 0 then
			release(bit, 3)
		else
			bit.out = outs[loose:NextInteger(1, #outs)]
			if fromEntry and piece.kind == "fan" then
				bit.left = room.reach
				bit.size = 1.4
			end
		end
	end
	local function enter(bit: Bit)
		local x, y = bit.x, bit.y
		if x < 1 or x > COLS or y < 1 or y > ROWS then
			if bit.hot and y > ROWS and room.open[x] then
				bit.free, bit.age, bit.vx, bit.vy = true, 0.1, 0, 5
			else
				release(bit, 3)
			end
			return
		end
		local rack = Logic.rackAt(room, x, y)
		if rack then
			if not bit.hot and y == rack.y + rack.inlet and (bit.dir + 2) % 4 == rack.side then
				bit.live = false
				bit.part.Transparency = 1
			else
				release(bit, 3)
			end
			return
		end
		if not Logic.free(room, x, y) then
			release(bit, 3)
			return
		end
		choose(bit, true)
	end
	local function emit(x: number, y: number, dir: number, hot: boolean)
		local bit = newBit(hot)
		bit.x, bit.y, bit.dir, bit.k = x, y, dir, 0
		bit.side = loose:NextNumber(-1, 1) * (if hot then 0.24 else 0.36)
		bit.left = if hot then 99 else room.reach
		enter(bit)
		if bit.free then
			bit.px, bit.py = cellX(x) - DX[dir] * C / 2, cellY(y) - DY[dir] * C / 2
		end
	end
	local function moveBit(bit: Bit, delta: number)
		bit.age += delta
		if bit.free then
			bit.px += bit.vx * delta
			bit.py += bit.vy * delta
			bit.vx *= math.max(1 - 3 * delta, 0)
			bit.vy *= math.max(1 - 3 * delta, 0)
			local life = if breeze then 1.6 else 0.45
			local k = bit.age / life
			if k >= 1 then
				bit.live = false
				bit.part.Transparency = 1
				return
			end
			local s = bit.size * (1 - k * 0.6)
			bit.part.Size = Vector3.new(if breeze then 1.6 else 0.3, 0.17, 0.17) * s
			bit.part.CFrame = board.at
				* CFrame.new(bit.px, bit.py, bit.z)
				* CFrame.Angles(0, 0, if breeze then math.atan2(bit.vy, bit.vx) else 0)
			bit.part.Transparency = 0.25 + k * 0.75
			return
		end
		local breath = if bit.hot then 1 else math.clamp(bit.left / room.reach, 0, 1)
		bit.k += delta * (if bit.hot then 3.4 else 4.6 + breath * 2.4)
		while bit.k >= 1 and not bit.free and bit.live do
			bit.k -= 1
			bit.left -= 1
			bit.x += DX[bit.out]
			bit.y += DY[bit.out]
			bit.dir = bit.out
			if bit.left <= 0 then
				release(bit, 1.2)
				bit.vy -= 1
			else
				enter(bit)
			end
			if bit.free then
				bit.px = cellX(bit.x) - DX[bit.dir] * C / 2 - DY[bit.dir] * bit.side
				bit.py = cellY(bit.y) - DY[bit.dir] * C / 2 + DX[bit.dir] * bit.side
			end
		end
		if bit.free or not bit.live then
			return
		end
		local ax, ay, a = along(bit.dir, bit.out, bit.k, bit.side + math.sin(clock * 5 + bit.z * 30) * 0.05)
		bit.px, bit.py = cellX(bit.x) + ax, cellY(bit.y) + ay
		bit.part.CFrame = board.at * CFrame.new(bit.px, bit.py, bit.z) * CFrame.Angles(0, 0, a)
		local s = bit.size * (0.6 + breath * 0.4)
		bit.part.Size = Vector3.new((if bit.hot then 0.42 else 0.78) * s, 0.17 * s, 0.17 * s)
		bit.part.Transparency = 0.15 + (1 - breath) * 0.4
	end

	local function rackView(id: number?): RackView?
		return if id then racks[id] else nil
	end
	local function progress()
		local fine = 0
		for _, rack in room.racks do
			fine += if Logic.happy(room, rack) then 1 else 0
		end
		local parts, done = 0, 0
		for i, how in info.rooms do
			local two = if how.breaks then 2 else 1
			parts += two
			if i < roomIndex then
				done += two
			elseif i == roomIndex then
				done += room.active - 1 + (if room.done then 1 else fine / #room.racks * 0.9)
			end
		end
		ctx.progress(done / parts)
	end

	-- after every change of the pieces
	local function changed()
		showFlow()
		for _, view in pieces do
			local model, piece = view.mover.prop.model, view.piece
			model:SetAttribute("Turn", piece.turn)
			model:SetAttribute("X", piece.x or 0)
			model:SetAttribute("Y", piece.y or 0)
		end
		for _, bit in bits do
			if bit.live and not bit.free then
				local was = bit.out
				choose(bit, false)
				if not bit.free and was ~= bit.out then
					bit.k *= 0.6
				end
			end
		end
		local spot, piece = Logic.hint(room)
		hintSpot, hintPiece = spot, piece
		folder:SetAttribute("HintPiece", if piece then piece.id else 0)
		folder:SetAttribute("HintX", if spot then spot.x else 0)
		folder:SetAttribute("HintY", if spot then spot.y else 0)
		folder:SetAttribute("HintTurn", if spot then spot.turn else 0)
	end

	-- where each piece belongs: on its cell, or on its pile in the tray
	local function settle()
		local pile: { [string]: number } = {}
		for _, view in pieces do
			local piece = view.piece
			if view == dragged then
				continue
			end
			if piece.x and piece.y then
				view.mover.go(cellX(piece.x), cellY(piece.y), AIR_Z - 0.1, 1)
			else
				local n = (pile[piece.kind] or 0)
				pile[piece.kind] = n + 1
				local slot = slots[piece.kind]
				if slot then
					local shift = math.min(n, 4)
					view.mover.go(slot.x + shift * 0.1, slot.y + shift * 0.07, 0.8 - shift * 0.1, 0.72)
				end
			end
		end
		for kind, slot in slots do
			local n = pile[kind] or 0
			slot.label.Text = "x" .. n
			slot.label.TextColor3 = if n > 0 then COLORS.white else COLORS.steelDark
		end
	end

	local function clearRoom()
		for _, view in pieces do
			view.mover.prop.model:Destroy()
		end
		for _, view in racks do
			view.prop.model:Destroy()
		end
		for _, view in nozzles do
			view.prop.model:Destroy()
		end
		for _, extra in extras do
			extra.prop.model:Destroy()
		end
		for _, thing in loadParts do
			thing:Destroy()
		end
		table.clear(pieces)
		table.clear(racks)
		table.clear(nozzles)
		table.clear(extras)
		table.clear(loadParts)
		table.clear(slots)
	end

	local function buildNozzle(index: number, cooler: Logic.Cooler)
		for _, n in cooler.nozzles do
			local prop = BoardKit.prop(board, "Nozzle")
			-- local space: blows to the right
			prop.add(
				"Box",
				Vector3.new(0.9, C * 0.94, 1.9),
				CFrame.new(-0.46, 0, 1),
				{ Color = COLORS.white }
			)
			prop.add("Ring", Vector3.new(0.1, 0.86, 0.86), CFrame.new(-0.46, 0, 1.96) * FACE, {
				Shape = CYLINDER,
				Color = COLORS.black,
			})
			for i = 1, 3 do
				prop.add(
					"Blade" .. i,
					Vector3.new(0.38, 0.2, 0.05),
					CFrame.new(),
					{ Color = COLORS.coldSoft }
				)
			end
			prop.add("Hub", Vector3.new(0.14, 0.2, 0.2), CFrame.new(-0.46, 0, 2.05) * FACE, {
				Shape = CYLINDER,
				Color = COLORS.white,
			})
			prop.add(
				"Lamp",
				Vector3.new(0.14, C * 0.8, 0.14),
				CFrame.new(-0.06, 0, 1.98),
				{ Material = NEON }
			)
			for i = -1, 1, 2 do
				prop.add(
					"Lip" .. i,
					Vector3.new(0.4, 0.1, 1.2),
					CFrame.new(0.16, i * C * 0.36, 1) * CFrame.Angles(0, 0, i * 0.35),
					{ Color = COLORS.steel, Material = METAL }
				)
			end
			local view: NozzleView = { prop = prop, cooler = index, speed = 0, dir = n.dir, x = n.x, y = n.y }
			table.insert(nozzles, view)
			prop.pose(
				CFrame.new(cellX(n.x) - DX[n.dir] * C / 2, cellY(n.y) - DY[n.dir] * C / 2, 0)
					* CFrame.Angles(0, 0, n.dir * TURN)
			)
		end
		-- the body that joins the nozzles of a wall
		if cooler.side ~= 1 then
			local x = if cooler.side == 2 then LEFT - 0.46 else right + 0.46
			local body =
				part("Cooler", 0.78, ROOM_H, 1.5, x, BOTTOM + ROOM_H / 2, 0.85, { Color = hex("#C9D2DC") })
			table.insert(loadParts, body)
			for y = 1, ROWS * 2 do
				local rib = part(
					"Rib",
					0.6,
					0.05,
					0.06,
					x,
					BOTTOM + (y - 0.5) * C / 2,
					1.62,
					{ Color = COLORS.steelDark }
				)
				table.insert(loadParts, rib)
			end
		end
	end

	local function nextRoom()
		roomIndex += 1
		busy = true
		clearRoom()
		room = Logic.room(ctx.level, roomIndex, roll)
		folder:SetAttribute("Room", roomIndex)
		roomText.Text = `ROOM {roomIndex} / {#info.rooms}`
		-- ceiling
		for x = 1, COLS do
			local cx = cellX(x)
			if room.open[x] then
				for i = -2, 2 do
					table.insert(
						loadParts,
						part("Grille", 0.1, 0.14, 1.9, cx + i * C * 0.19, ceiling + 0.07, 1.1, {
							Color = COLORS.hot:Lerp(COLORS.black, 0.35),
							Material = METAL,
						})
					)
				end
				local fan = BoardKit.prop(board, "Exhaust")
				fan.add(
					"Disc",
					Vector3.new(0.06, 0.82, 0.82),
					FACE,
					{ Shape = CYLINDER, Color = COLORS.black }
				)
				for i = 1, 3 do
					fan.add(
						"Blade" .. i,
						Vector3.new(0.36, 0.2, 0.04),
						CFrame.Angles(0, 0, i * math.pi * 2 / 3)
							* CFrame.new(0.2, 0, 0.08)
							* CFrame.Angles(0.4, 0, 0),
						{ Color = COLORS.hotSoft }
					)
				end
				fan.pose(CFrame.new(cx, ceiling + 0.58, 0.5))
				table.insert(extras, { prop = fan, spin = x })
			else
				table.insert(
					loadParts,
					part("Closed", C * 0.98, 0.98, 1.9, cx, ceiling + 0.52, 1.1, {
						Color = COLORS.steel,
						Material = METAL,
					})
				)
			end
		end
		for i, cooler in room.coolers do
			buildNozzle(i, cooler)
		end
		-- racks and their shelves
		for i, rack in room.racks do
			local view = buildRack(board, rack)
			racks[i] = view
			showMood(view, moodOf(rack))
			ctx.after(if calm then 0 else 0.1 + i * 0.09, function()
				view.size.goal = 1
			end)
			if rack.y > 1 then
				local y = BOTTOM + (rack.y - 1) * C
				table.insert(
					loadParts,
					part(
						"Shelf",
						C * 1.02,
						0.13,
						1.7,
						cellX(rack.x),
						y - 0.05,
						1,
						{ Color = COLORS.steel, Material = METAL }
					)
				)
				for side = -1, 1, 2 do
					table.insert(
						loadParts,
						part(
							"Leg",
							0.1,
							y - BOTTOM,
							0.1,
							cellX(rack.x) + side * C * 0.45,
							(y + BOTTOM) / 2,
							0.35,
							{
								Color = COLORS.steelDark,
								Material = METAL,
							}
						)
					)
				end
			end
		end
		local b = room.blower
		if b then
			local prop = BoardKit.prop(board, "Printer")
			local s = C * 0.9
			prop.add(
				"Body",
				Vector3.new(s, s * 0.74, 1.5),
				CFrame.new(0, -s * 0.12, 1),
				{ Color = COLORS.beige }
			)
			prop.add(
				"Lid",
				Vector3.new(s * 0.8, 0.16, 1.2),
				CFrame.new(0, s * 0.3, 0.95) * CFrame.Angles(0, 0, 0.06),
				{
					Color = hex("#B9AC90"),
				}
			)
			prop.add(
				"Paper",
				Vector3.new(s * 0.56, 0.5, 0.04),
				CFrame.new(0, s * 0.45, 0.7) * CFrame.Angles(-0.3, 0, 0),
				{
					Color = COLORS.white,
				}
			)
			local dir = DX[b.dir]
			prop.add("Mouth", Vector3.new(0.14, s * 0.5, 1), CFrame.new(dir * s * 0.5, -s * 0.12, 1), {
				Color = COLORS.hot,
				Material = NEON,
			})
			local plate =
				prop.add("Face", Vector3.new(s * 0.9, s * 0.62, 0.05), CFrame.new(0, -s * 0.12, 1.78), {
					Color = COLORS.beige,
				})
			local gui = BoardKit.screen(plate, 240, 165, 0.4)
			UIKit.box(gui, 0, 0, 240, 165, COLORS.beige)
			for i = -1, 1, 2 do
				UIKit.box(gui, 120 + i * 44, 56, 34, 34, COLORS.black, { c = true, rr = 0.5 })
				UIKit.box(gui, 120 + i * 44, 34, 58, 12, COLORS.black, { c = true, r = 6, rot = i * -22 })
			end
			UIKit.box(gui, 120, 96, 66, 11, COLORS.black, { c = true, r = 5 })
			UIKit.label({
				Parent = gui,
				Text = TEXT.printerName,
				TextSize = 32,
				Position = UDim2.fromOffset(0, 116),
				Size = UDim2.fromOffset(240, 40),
				TextColor3 = COLORS.red,
				FontFace = UIKit.fontHeavy,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			prop.pose(CFrame.new(cellX(b.x), cellY(b.y), 0))
			table.insert(extras, { prop = prop })
		end
		-- tray: one pile for each kind of this room
		local kinds: { string } = {}
		for _, kind in Logic.KINDS do
			for _, piece in room.pieces do
				if piece.kind == kind then
					table.insert(kinds, kind)
					break
				end
			end
		end
		local high = math.min((ROOM_H - 1) / #kinds, 2.5)
		local top = ceiling - 0.95
		for i, kind in kinds do
			local y = top - (i - 0.5) * high
			local plate =
				part("Slot", TRAY_W - 0.3, high - 0.16, 0.08, TRAY_X, y, 0.34, { Color = hex("#262D36") })
			table.insert(loadParts, plate)
			local wpx = 400
			local hpx = wpx * (high - 0.16) / (TRAY_W - 0.3)
			local gui = BoardKit.screen(plate, wpx, hpx)
			UIKit.label({
				Parent = gui,
				Text = (TEXT.names :: any)[kind],
				TextSize = 42,
				Position = UDim2.fromOffset(236, hpx / 2 - 54),
				Size = UDim2.fromOffset(180, 50),
				TextColor3 = COLORS.white,
				FontFace = UIKit.fontBold,
			})
			local label = UIKit.label({
				Parent = gui,
				Text = "",
				TextSize = 56,
				Position = UDim2.fromOffset(236, hpx / 2 - 6),
				Size = UDim2.fromOffset(180, 60),
				TextColor3 = COLORS.white,
				FontFace = UIKit.fontHeavy,
			})
			slots[kind] = { x = TRAY_X - 1.05, y = y, label = label, sign = plate }
		end
		local keyY = top - #kinds * high - 0.4
		if keyY - 0.3 > BOTTOM - 0.3 then
			local plate = part("Keys", TRAY_W - 0.3, 0.62, 0.08, TRAY_X, keyY, 0.34, { Color = COLORS.black })
			table.insert(loadParts, plate)
			UIKit.label({
				Parent = BoardKit.screen(plate, 400, 78),
				Text = TEXT.turnKey,
				TextSize = 42,
				Size = UDim2.fromScale(1, 1),
				TextColor3 = COLORS.yellow,
				FontFace = UIKit.fontBold,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
			})
		end
		for i, piece in room.pieces do
			local prop = buildPiece(board, "Piece" .. i, piece.kind)
			prop.model:SetAttribute("Kind", piece.kind)
			local view: PieceView = {
				piece = piece,
				mover = BoardKit.mover(prop, TRAY_X, 0, 1, 0.05),
				turn = piece.turn,
				rotor = 0,
			}
			local x = if piece.x then cellX(piece.x) else TRAY_X
			local y = if piece.y then cellY(piece.y) else 0
			view.mover.jump(x, y, 1, 0.05)
			BoardKit.set(view.mover.roll, -piece.turn * 90)
			if piece.kind == "fan" then
				spinPiece(view)
			end
			pieces[i] = view
		end
		for i = 1, 4 do
			(headGui:FindFirstChild("Rack" .. i) :: Frame).Visible = i <= #room.racks
		end
		settle()
		changed()
		progress()
		hintAfter = if ctx.level == 1 and roomIndex == 1 then 9 else info.hint
		if roomIndex == 1 then
			ctx.status(TEXT.start[ctx.level])
		else
			ctx.status(pick(TEXT.room))
		end
		local function also(text: string)
			ctx.after(if roomIndex == 1 then 6 else 2.6, function()
				if not room.broken then
					ctx.status(text)
				end
			end)
		end
		local closed = false
		for _, rack in room.racks do
			closed = closed or not room.open[rack.x]
		end
		if b then
			also(TEXT.printer)
		elseif closed then
			also(TEXT.closed)
		elseif slots.fan then
			also(TEXT.fan)
		end
		ctx.after(if calm then 0.05 else 0.45, function()
			busy = false
			folder:SetAttribute("Busy", false)
			Bus.fire("Sound", "swoosh")
		end)
	end

	-- input ---------------------------------------------------------------------------------------

	local function find(): PieceView?
		local best, near = nil, 1e9
		for _, view in pieces do
			local at = board.hit(view.mover.z.goal + 0.3)
			local s = C / 2 * view.mover.size.goal
			local dx, dy = math.abs(at.X - view.mover.x.goal), math.abs(at.Y - view.mover.y.goal)
			if dx < s and dy < s and dx + dy - view.mover.z.goal < near then
				best, near = view, dx + dy - view.mover.z.goal
			end
		end
		return best
	end
	-- the free cell under the mouse; the gloves reach further
	local function cellAt(at: Vector2): (number?, number?)
		local fx, fy = (at.X - LEFT) / C + 0.5, (at.Y - BOTTOM) / C + 0.5
		local x, y = math.floor(fx + 0.5), math.floor(fy + 0.5)
		if Logic.free(room, x, y) then
			return x, y
		end
		local reach = if gloves then 1.3 else 0.72
		local bx, by, near = nil, nil, reach
		for nx = x - 1, x + 1 do
			for ny = y - 1, y + 1 do
				local far = math.sqrt((nx - fx) ^ 2 + (ny - fy) ^ 2)
				if far < near and Logic.free(room, nx, ny) then
					bx, by, near = nx, ny, far
				end
			end
		end
		return bx, by
	end
	local function turn(view: PieceView?)
		if busy or not view then
			return
		end
		if view.piece.kind == "panel" then
			view.mover.roll.speed += 500
			view.mover.awake = true
			return
		end
		Logic.turn(room, view.piece)
		view.mover.roll.goal += 90
		view.mover.size.speed += 2.4
		view.mover.awake = true
		Bus.fire("Sound", "click")
		changed()
		progress()
	end
	-- a dragged piece is really there while it hangs over an empty cell, so the air shows what will happen
	local function preview(view: PieceView, x: number?, y: number?)
		local piece = view.piece
		if x and y and Logic.pieceAt(room, x, y) == nil then
			Logic.put(room, piece, x, y)
			changed()
		elseif piece.x and not (piece.x == x and piece.y == y) then
			Logic.take(room, piece)
			changed()
		end
	end
	local homeX: number?, homeY: number? = nil, nil
	local function grab()
		local view = find()
		if busy or dragged or not view then
			return
		end
		dragged = view
		pressed = board.hit(AIR_Z)
		wentFar = false
		homeX, homeY = view.piece.x, view.piece.y
		Bus.fire("Sound", "click")
	end
	local function drop(cancel: boolean?)
		local view = dragged
		if not view then
			return
		end
		dragged = nil
		showFrame(ghost, nil)
		local piece = view.piece
		if not wentFar then
			piece.x, piece.y = homeX, homeY
			Logic.trace(room)
			turn(view)
		elseif cancel then
			piece.x, piece.y = homeX, homeY
			Logic.trace(room)
			changed()
		else
			local x, y = cellAt(board.hit(AIR_Z))
			if x and y then
				local other = Logic.pieceAt(room, x, y)
				if other and other ~= piece then
					piece.x, piece.y = homeX, homeY -- they change places
					Logic.put(room, piece, x, y)
					Bus.fire("Sound", "door")
				else
					Logic.put(room, piece, x, y)
					Bus.fire("Sound", "plug")
				end
				view.mover.size.speed -= 3
			else
				Logic.take(room, piece)
				Bus.fire("Sound", "step")
			end
			changed()
		end
		settle()
		progress()
	end
	ctx.key(Enum.KeyCode.R, function()
		turn(dragged or hovered)
	end)
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			grab()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			turn(dragged or find())
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			drop()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		drop(true)
	end)

	-- what happens in the room --------------------------------------------------------------------

	local function sparks(x: number, y: number, colors: { Color3 }, count: number)
		local at = BoardKit.toStage(ctx, board, Vector3.new(x, y, 2))
		UIKit.burst(
			ctx.stage,
			at.X,
			at.Y,
			{ count = count, colors = colors, speed = 260, life = 0.7, size = 9 }
		)
	end

	local snow: BoardKit.Prop? = nil
	local snowSize = BoardKit.spring(0.01, 240, 13)
	local function snowman()
		local prop = BoardKit.prop(board, "Snowman")
		local function ball(id: string, y: number, r: number)
			prop.add(id, Vector3.new(r, r, r), CFrame.new(0, y, 0), {
				Shape = BALL,
				Color = COLORS.white,
				Material = Enum.Material.Sand,
			})
		end
		ball("Belly", -0.95, 2.1)
		ball("Chest", 0.35, 1.6)
		ball("Head", 1.45, 1.2)
		prop.add(
			"Nose",
			Vector3.new(0.55, 0.2, 0.2),
			CFrame.new(0.14, 1.42, 0.66) * CFrame.Angles(0, -0.9, 0),
			{
				Color = hex("#FF8A2A"),
			}
		)
		for i = -1, 1, 2 do
			prop.add("Eye" .. i, Vector3.new(0.17, 0.17, 0.17), CFrame.new(i * 0.22, 1.66, 0.54), {
				Shape = BALL,
				Color = COLORS.black,
			})
			prop.add(
				"Arm" .. i,
				Vector3.new(1.1, 0.1, 0.1),
				CFrame.new(i * 1.15, 0.6, 0.1) * CFrame.Angles(0, 0, i * 0.6),
				{
					Color = hex("#6B4A2C"),
				}
			)
			prop.add("Button" .. i, Vector3.new(0.15, 0.15, 0.15), CFrame.new(0, 0.35 + i * 0.25, 0.78), {
				Shape = BALL,
				Color = COLORS.black,
			})
		end
		for i = -2, 2 do
			prop.add(
				"Smile" .. i,
				Vector3.new(0.09, 0.09, 0.09),
				CFrame.new(i * 0.11, 1.12 + i * i * 0.03, 0.55),
				{
					Shape = BALL,
					Color = COLORS.black,
				}
			)
		end
		-- a scarf of patch cable and a hat that was a waste bin
		prop.add("Scarf", Vector3.new(0.26, 1.15, 1.15), CFrame.new(0, 0.96, 0) * CFrame.Angles(0, 0, TURN), {
			Shape = CYLINDER,
			Color = COLORS.red,
		})
		prop.add("Brim", Vector3.new(0.1, 1.3, 1.3), CFrame.new(0, 1.98, 0) * CFrame.Angles(0, 0, TURN), {
			Shape = CYLINDER,
			Color = COLORS.black,
		})
		prop.add("Hat", Vector3.new(0.7, 0.86, 0.86), CFrame.new(0, 2.3, 0) * CFrame.Angles(0, 0, TURN), {
			Shape = CYLINDER,
			Color = COLORS.black,
		})
		snow = prop
		snowSize.goal = 1
	end

	local function finale()
		busy = true
		folder:SetAttribute("Busy", true)
		ctx.status(TEXT.final)
		breeze = true
		wave = clock
		Bus.fire("Sound", "swoosh")
		for i, view in racks do
			ctx.after(0.15 + view.rack.x / COLS * 0.9, function()
				view.hop.speed += if calm then 2 else 7
				Bus.fire("Sound", if i == #racks then "coin" else "beep")
			end)
		end
		ctx.after(1.15, function()
			local pickRack = racks[loose:NextInteger(1, #racks)].rack
			local x, y = cellX(pickRack.x), cellY(pickRack.y) + C * 0.5
			snowman();
			(snow :: BoardKit.Prop).pose(CFrame.new(x, y, 2.6), 0.01)
			folder:SetAttribute("SnowX", x)
			sparks(x, y, { COLORS.white, COLORS.coldSoft, COLORS.mint }, 34)
			Bus.fire("Sound", "cheer")
			ctx.every(function()
				if snow then
					local k = math.max(snowSize.value, 0.01)
					snow.pose(
						CFrame.new(x, y - 0.1, 2.6)
							* CFrame.Angles(0, 0, math.sin(clock * 6) * (if calm then 0 else 0.07)),
						k * 0.92
					)
				end
			end)
		end)
		ctx.after(2.75, ctx.finish)
	end

	local function handle(event: Logic.Event)
		local view = rackView(event.rack)
		if event.what == "happy" and view then
			view.hop.speed += if calm then 2 else 6
			if not view.fresh then
				view.fresh = true
				ctx.good(pick(TEXT.happy))
				sparks(cellX(view.rack.x), cellY(view.rack.y) + C * 0.9, { COLORS.mint, COLORS.green }, 12)
			end
		elseif event.what == "off" and view then
			ctx.mistake(pick(TEXT.off))
			Bus.fire("Sound", "locked")
			sparks(cellX(view.rack.x), cellY(view.rack.y) + C, { COLORS.steelDark, COLORS.steel }, 14)
		elseif event.what == "on" then
			Bus.fire("Sound", "beep")
		elseif event.what == "break" then
			for _, other in racks do
				other.fresh = false
			end
			shake = 1
			Bus.fire("Sound", "locked")
			ctx.after(0.14, function()
				Bus.fire("Sound", "door")
			end)
			for _, nozzle in nozzles do
				if nozzle.cooler == 1 then
					sparks(
						cellX(nozzle.x) - DX[nozzle.dir] * C * 0.7,
						cellY(nozzle.y) - DY[nozzle.dir] * C * 0.7,
						{ COLORS.steelDark, COLORS.yellow, COLORS.steel },
						18
					)
				end
			end
			ctx.status(TEXT.clonk)
			ctx.after(2, function()
				ctx.status(TEXT.other)
				Bus.fire("Sound", "swoosh")
			end)
			changed()
		elseif event.what == "done" then
			drop()
			busy = true
			folder:SetAttribute("Busy", true)
			showFrame(hintFrame, nil)
			if roomIndex >= #info.rooms then
				finale()
			else
				wave = clock
				ctx.good(string.format(TEXT.roomDone[loose:NextInteger(1, #TEXT.roomDone)], roomIndex))
				Bus.fire("Sound", "done")
				for _, other in racks do
					other.hop.speed += if calm then 2 else 8
				end
				ctx.after(1.1, function()
					for _, other in racks do
						other.size.goal = 0.01
					end
					for _, other in pieces do
						other.mover.size.goal = 0.05
						other.mover.awake = true
					end
				end)
				ctx.after(1.45, nextRoom)
			end
		end
	end

	local spawnCold, spawnHot = 0, 0
	local lastText, told = "", false
	ctx.every(function(delta: number)
		delta = math.min(delta, 0.1)
		clock += delta
		flowAge += delta
		if not room then
			return
		end
		if not busy then
			for _, event in Logic.step(room, delta) do
				handle(event)
				if event.what == "happy" or event.what == "break" then
					progress()
				end
			end
		end
		-- mouse
		local view = dragged
		if view then
			local at = board.hit(AIR_Z)
			if not wentFar and (at - pressed).Magnitude > 0.42 then
				wentFar = true
			end
			if wentFar and not busy then
				local x, y = cellAt(at)
				local taken = if x and y then Logic.pieceAt(room, x, y) else nil
				preview(view, x, y)
				if x and y then
					showFrame(
						ghost,
						x,
						y,
						if taken and taken ~= view.piece then COLORS.yellow else COLORS.mint
					)
					local pull = if gloves then 0.8 else 0.55
					local goal = at:Lerp(Vector2.new(cellX(x), cellY(y)), pull)
					view.mover.go(goal.X, goal.Y, 2.1, 1.05)
				else
					showFrame(ghost, nil)
					view.mover.go(at.X, at.Y, 2.5, 1)
				end
				if not calm then
					view.mover.yaw.goal = math.clamp((view.mover.x.goal - view.mover.x.value) * 14, -30, 30)
				end
			end
		else
			local over = if busy then nil else find()
			if over ~= hovered then
				local old = hovered
				hovered = over
				if old then
					settle()
				end
				if over then
					over.mover.z.goal += 0.35
					over.mover.size.goal *= 1.07
					over.mover.awake = true
				end
			end
		end
		for _, other in pieces do
			if other ~= dragged and other.mover.yaw.goal ~= 0 then
				other.mover.yaw.goal = 0
				other.mover.awake = true
			end
			if other.piece.kind == "fan" and other.piece.x then
				other.rotor += delta * (if calm then 3 else 16)
				spinPiece(other)
			end
			other.mover.update(delta, false)
		end
		-- a quiet hint when it takes long
		if not busy and not ctx.exam then
			local spot, piece = hintSpot, hintPiece
			local show = room.clock > hintAfter and room.hold == 0 and not dragged
			if show and piece then
				local x = if spot then spot.x else piece.x
				local y = if spot then spot.y else piece.y
				showFrame(hintFrame, x, y, COLORS.yellow, 1 + math.sin(clock * 6) * 0.05)
				if math.floor(clock * 1.2) ~= math.floor((clock - delta) * 1.2) and not calm then
					local pv = pieces[piece.id]
					pv.mover.size.speed += 1.6
					pv.mover.awake = true
				end
				if not told then
					told = true
					ctx.status(TEXT.hint)
				end
			else
				showFrame(hintFrame, nil)
			end
		end
		-- coolers
		shake = math.max(shake - delta * 1.4, 0)
		for _, nozzle in nozzles do
			local on = nozzle.cooler == room.active
			local waiting = nozzle.cooler > room.active
			local goal = if on then 17 else 0
			nozzle.speed += (goal - nozzle.speed) * math.min(delta * (if on then 2 else 5), 1)
			for i = 1, 3 do
				local a = i * math.pi * 2 / 3 + clock * (if calm then nozzle.speed * 0.2 else nozzle.speed)
				nozzle.prop.move(
					"Blade" .. i,
					CFrame.new(-0.46, if not on and not waiting and i == 1 then -0.2 else 0, 2.02)
						* CFrame.Angles(0, 0, a)
						* CFrame.new(0.2, 0, 0)
						* CFrame.Angles(0.5, 0, 0)
				)
			end
			local lampPart = nozzle.prop.parts.Lamp
			nozzle.prop.parts.Box.Color = if on
				then COLORS.white
				elseif waiting then COLORS.steel
				else COLORS.steelDark
			lampPart.Color = if on
				then COLORS.cold
				elseif waiting then COLORS.steelDark
				else (if clock % 0.8 < 0.45 then COLORS.red else COLORS.black)
			local jerk = if not on and not waiting then shake * 0.16 * math.sin(clock * 70) else 0
			nozzle.prop.pose(
				CFrame.new(
					cellX(nozzle.x) - DX[nozzle.dir] * C / 2 + jerk,
					cellY(nozzle.y) - DY[nozzle.dir] * C / 2 + jerk,
					0
				) * CFrame.Angles(0, 0, nozzle.dir * TURN + (if on or waiting then 0 else 0.07))
			)
		end
		for _, extra in extras do
			if extra.spin and not calm then
				local at = extra.prop.at
				extra.prop.pose(CFrame.new(at.Position) * CFrame.Angles(0, 0, clock * 9 + extra.spin))
			end
		end
		-- racks
		local worst, fine = 0, 0
		for i, rv in racks do
			local rack = rv.rack
			worst = math.max(worst, rack.temp)
			local now = moodOf(rack)
			if now ~= rv.mood then
				if now == "cold" and rack.shy then
					ctx.status(TEXT.cold)
				end
				showMood(rv, now)
			end
			local happy = Logic.happy(room, rack)
			fine += if happy then 1 else 0
			BoardKit.step(rv.size, delta)
			BoardKit.step(rv.hop, delta)
			local shiver = if calm
				then 0
				elseif now == "cold" then math.sin(clock * 55) * 0.035
				elseif now == "hot" then math.sin(clock * 24) * 0.02
				else 0
			rv.prop.pose(
				CFrame.new(
					cellX(rack.x) + shiver,
					cellY(rack.y) + C / 2 + math.max(rv.hop.value, 0) * 0.35,
					0
				) * CFrame.Angles(0, 0, if now == "off" then 0.05 else 0),
				math.max(rv.size.value, 0.01)
			)
			-- the wave of light runs from left to right
			local lit = clock - wave - (rack.x / COLS) * 0.9
			local color = if now == "off" then COLORS.steelDark else heatColor(rack.temp)
			if lit > 0 and lit < 0.8 then
				color = color:Lerp(COLORS.mint, 1 - lit / 0.8)
			elseif breeze and lit > 0 then
				color = COLORS.mint
			end
			rv.prop.parts["Strip-1"].Color = color
			rv.prop.parts["Strip1"].Color = color
			rv.prop.parts.Top.Transparency = if now == "off" then 0.9 else 0.1
			rv.prop.parts.Mouth.Color = if rack.cold > 0
				then COLORS.coldSoft
				else COLORS.cold:Lerp(COLORS.black, 0.35 + math.sin(clock * 5) * 0.2)
			local f = rv.face
			f.back.BackgroundColor3 = color:Lerp(COLORS.white, 0.12)
			f.pin.Position = UDim2.fromOffset(10 + f.long * math.clamp(rack.temp, 0.02, 0.98), 20)
			-- eyes look at the mouse or, when hot, at the cold air
			local t = clock + rv.shade
			local blink = t % 3.7 < 0.12
			for k = 1, 2 do
				f["eye" .. k].Size =
					UDim2.fromOffset(74, if blink then 10 elseif now == "good" then 78 else 88)
				f["pupil" .. k].Position = UDim2.fromOffset(
					37 + math.sin(t * 0.9) * 9,
					(if now == "hot" then 52 else 44) + math.cos(t * 0.7) * 5
				)
				local lift = if now == "hot" then math.sin(clock * 9) * 3 else 0
				local top = if rack.shy then 118 else 70
				f["brow" .. k].Position = UDim2.fromOffset(if k == 1 then 78 else 202, top - 12 + lift)
			end
			if now == "hot" or now == "warm" then
				for k = 1, if now == "hot" then 4 else 2 do
					local fall = (t * 0.55 + k * 0.27) % 1
					local sweat = f["drop" .. k]
					sweat.Visible = true
					sweat.Position = UDim2.fromOffset(({ 34, 246, 62, 220 })[k], 40 + fall * 250)
					sweat.BackgroundTransparency = fall * fall
				end
			elseif now == "off" then
				f.sleep.TextTransparency = 0.2 + math.sin(clock * 4) * 0.2
			end
			for k, led in rv.leds do
				local on = (math.floor(t * (3 + k % 4)) + k * 7) % 5 > 0
				led.BackgroundColor3 = if now == "off"
					then COLORS.steelDark
					elseif on then (if breeze then COLORS.mint else color)
					else COLORS.black
			end
			local box = headGui:FindFirstChild("Rack" .. i) :: Frame
			box.BackgroundColor3 = color
			local label = box:FindFirstChild("Text") :: TextLabel
			label.Text = if happy then "OK" else tostring(math.floor(14 + rack.temp * 32 + 0.5)) .. "°"
		end
		local hold = if room.done then 1 else math.clamp(room.hold / Logic.HOLD, 0, 1)
		holdBar.Size = UDim2.fromOffset(360 * hold, 36)
		holdLight.Size = Vector3.new(math.max((ROOM_W + 2) * hold, 0.02), 0.2, 0.1)
		holdLight.CFrame = board.at * CFrame.new(LEFT - 1 + (ROOM_W + 2) * hold / 2, BOTTOM - 0.2, 2.65)
		floorLight.Color = if fine == #racks then COLORS.black else heatColor(worst):Lerp(COLORS.black, 0.55)
		moodLight.Color = if breeze then COLORS.mint else heatColor(if fine == #racks then 0.45 else worst)
		local text = if room.hold > 0.1 and not room.done then "hold" else ""
		if text ~= lastText then
			lastText = text
			if text == "hold" then
				ctx.status(TEXT.hold)
			end
		end
		-- air
		if breeze then
			spawnCold += delta * (if calm then 25 else 95)
			while spawnCold >= 1 do
				spawnCold -= 1
				local bit = newBit(false)
				bit.free = true
				bit.px, bit.py =
					LEFT + loose:NextNumber(-0.5, ROOM_W * 0.5), BOTTOM + loose:NextNumber(0.3, ROOM_H - 0.3)
				bit.vx, bit.vy = loose:NextNumber(18, 34), loose:NextNumber(-2, 2.5)
				bit.z = loose:NextNumber(1.6, 2.6)
				bit.part.Color = COLORS.coldSoft:Lerp(COLORS.white, loose:NextNumber())
			end
			BoardKit.step(snowSize, delta)
		elseif not busy or roomIndex > 0 then
			spawnCold += delta * (if calm then 9 else 24)
			while spawnCold >= 1 do
				spawnCold -= 1
				for _, n in room.coolers[room.active].nozzles do
					if not room.broken or room.clock > 0.9 then
						emit(n.x, n.y, n.dir, false)
					end
				end
			end
			spawnHot += delta * (if calm then 3 else 8)
			while spawnHot >= 1 do
				spawnHot -= 1
				for _, rack in room.racks do
					if rack.off <= 0 then
						emit(rack.x, rack.y + 2, 1, true)
					end
				end
				local b = room.blower
				if b then
					emit(b.x + DX[b.dir], b.y, b.dir, true)
				end
			end
		end
		for _, bit in bits do
			if bit.live then
				moveBit(bit, delta)
			end
		end
	end)

	ctx.progress(0)
	nextRoom()
end

return { play = play }
