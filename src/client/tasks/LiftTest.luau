--!strict
--[[
Lift Test: a real height-adjustable desk on the test bench. Rules and physics: shared/tasks/LiftTestLogic.
W S and Up Down run the two motors, the three handles on the console do the same with the mouse (the middle one moves both).
For the robot: the folder Board carries Want1, Want2 (what good hands would do), Index, Held, Done; Knob1, KnobBoth, Knob2 are the handles.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("LiftTestLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = {
		"Hold %s together. Bring the top into the green light and keep it there.",
		"The left motor is stronger than the right one. Nobody knows why.",
		"Test it like real life: people lean on desks.",
	},
	next = {
		"Next height: %d cm.",
		"%d cm, please.",
		"Now %d cm. Gently.",
		"The protocol wants %d cm.",
	},
	tick = { "Tick!", "Noted.", "That stands.", "Smooth.", "Like an elevator, but nicer." },
	hold = "Hold it ...",
	spill = {
		"The coffee! The good coffee!",
		"Splash. Somebody pours you a new one.",
		"Coffee belongs in the cup.",
	},
	fall = {
		semmel = "The Leberkässemmel! Five second rule.",
		plant = "The plant wanted to see the floor.",
		screens = "Not the screens! Lucky, they are test screens.",
		toolbox = "Klonk. That was the toolbox.",
		cup = "The whole cup. Impressive.",
	},
	slam = "End stop! Let go a little earlier.",
	late = "Too slow, he sits on the floor now. No hurry anymore.",
	warnLean = "Careful, a colleague needs something to lean on ...",
	lean = "He leans on it. Push against it!",
	leanEnd = "He goes for lunch.",
	warnDrawer = "The drawer rattles ...",
	drawer = "The drawer is open, that side gets heavy.",
	sit = "Sit down quickly! Down to %d cm, but keep the coffee.",
	bubble = { "Servus!", "Uff, my back.", "Is this one new?", "Nice height!" },
	final = "Geprüft. It even dances.",
	stamp = "GEPRÜFT",
	protocol = "TEST PROTOCOL",
	desk = "Desk no. %d",
	left = "LEFT",
	right = "RIGHT",
	both = "BOTH",
	level = "LEVEL",
}
local function hex(text: string): Color3
	return Color3.fromHex(text)
end
local COLORS = {
	top = hex("#C9A777"),
	topEdge = hex("#8E6D44"),
	leg = hex("#C3CAD3"),
	legDark = hex("#8A93A0"),
	foot = hex("#3B434E"),
	black = hex("#15181C"),
	steel = hex("#A9B2BE"),
	steelDark = hex("#525B67"),
	white = hex("#F4F6F8"),
	red = hex("#E4003B"),
	green = hex("#3DD68C"),
	greenDark = hex("#12824C"),
	yellow = hex("#FFC43D"),
	blue = hex("#46B4FF"),
	coffee = hex("#4A2A16"),
	foam = hex("#B98A5A"),
	bench = hex("#39424E"),
	wall = hex("#2A333E"),
	wallLine = hex("#3A4553"),
	skin = hex("#E8B48E"),
	shirt = hex("#E4003B"),
	jeans = hex("#34507A"),
	bun = hex("#D99A4E"),
	bunDark = hex("#B9772F"),
	kaes = hex("#E58E86"),
	leaf = hex("#3FA65A"),
	leafLight = hex("#63C97C"),
	pot = hex("#D9674A"),
	paper = hex("#FBF7EA"),
}
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local CYLINDER, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local K = 0.0571 -- studs per cm: the desk is bigger than in real life
local MIDX = -1.45 -- middle of the desk on the board
local GROUND = -5.75
local LEG_X = Logic.SPAN / 2 * K
local HALF = Logic.EDGE * K
local THICK = 0.34
local DEEP = 3.1
local DESK_Z = 2.1
local TURN = math.pi / 2
local FACE = CFrame.Angles(0, TURN, 0)
local UPRIGHT = CFrame.Angles(0, 0, TURN)
local RULER_X = HALF + 0.95
local RULER_Z = 1.9
local KNOB_Z = 4.5
local KNOB_Y = -6.2
local KNOB_X = { -2.3, 0, 2.3 }

local function yOf(h: number): number -- height in cm -> y of the middle of the top
	return GROUND + h * K
end

type Fly = { x: number, y: number, vx: number, vy: number, roll: number }

local function play(ctx: TaskCtx.Ctx)
	local info = Logic.levels[ctx.level]
	local calm = ctx.reducedMotion
	local board = BoardKit.open(ctx, 6, 3.6, 2.05)
	ctx.camera(BoardKit.view(board, -0.7, 5.15), 0.6)
	local folder = board.folder
	local round = Logic.deal(ctx.level, function()
		return ctx.random:NextNumber()
	end)
	local loose = Random.new(ctx.random:NextInteger(1, 1e6))
	local function pick(list: { string }): string
		return list[loose:NextInteger(1, #list)]
	end
	local clock = 0
	local over = 0 -- seconds since the last tick of the protocol
	local danceHeight = 0
	local finished = false

	local function part(name: string, size: Vector3, at: CFrame, props: any): BasePart
		return BoardKit.part(board, name, size, at, props)
	end
	local function box(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		props: any
	): BasePart
		return part(name, Vector3.new(w, h, d), CFrame.new(x, y, z), props)
	end
	local function text(
		parent: Instance,
		words: string,
		size: number,
		x: number,
		y: number,
		w: number,
		h: number,
		color: Color3,
		heavy: boolean?
	): TextLabel
		return UIKit.label({
			Parent = parent,
			Text = words,
			TextSize = size,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			TextColor3 = color,
			FontFace = if heavy then UIKit.fontHeavy else UIKit.fontBold,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
	end

	-- the test bench --------------------------------------------------------------------------
	local wallW = RULER_X * 2 + 1.3
	box("Wall", wallW, 11.2, 0.2, MIDX, -0.35, 0.1, { Color = COLORS.wall })
	for h = 60, 160, 10 do
		box(
			"Line",
			wallW - 1.6,
			if h % 50 == 0 then 0.06 else 0.03,
			0.04,
			MIDX,
			yOf(h),
			0.21,
			{ Color = COLORS.wallLine }
		)
	end
	for i = -3, 3 do
		box("Post", 0.03, 11, 0.04, MIDX + i * 1.9, -0.35, 0.21, { Color = COLORS.wallLine })
	end
	box("Bench", wallW + 0.8, 0.5, 3.9, MIDX, GROUND - 0.25, 1.95, { Color = COLORS.bench, Material = METAL })
	box("BenchEdge", wallW + 0.8, 0.14, 0.06, MIDX, GROUND - 0.1, 3.92, { Color = COLORS.red })
	for i = 0, 13 do -- hazard tape
		part(
			"Tape",
			Vector3.new(0.5, 0.02, 0.34),
			CFrame.new(MIDX - wallW / 2 + 0.5 + i * (wallW - 1) / 13, GROUND + 0.01, 3.72)
				* CFrame.Angles(0, 0.6, 0),
			{ Color = if i % 2 == 0 then COLORS.yellow else COLORS.black }
		)
	end
	local lamp = box("Lamp", 0.2, 0.2, 0.2, MIDX, 3, 9, { Transparency = 1 })
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color = 26, 0.8, hex("#FFF4E6")
	light.Parent = lamp

	-- two light columns in the corners of the eye: green when that side is right (they also hide the painted scale of the hall)
	local columns: { BasePart } = {}
	for i = 1, 2 do
		local x = if i == 1 then -13.15 else 13.15
		box("Column", 2.2, 12.7, 0.2, x, 0, 0.1, { Color = COLORS.black })
		columns[i] =
			box("ColumnLight", 0.5, 11.6, 0.1, x, 0, 0.24, { Color = COLORS.steelDark, Material = NEON })
	end

	-- rulers with numbers, and what the desk really measures
	local tags: { { part: BasePart, label: TextLabel, laser: BasePart, back: Frame } } = {}
	for i = 1, 2 do
		local side = if i == 1 then -1 else 1
		local x = MIDX + side * RULER_X
		local low, high = Logic.MIN - 6, Logic.MAX + 6
		local ruler = box(
			"Ruler",
			0.95,
			(high - low) * K,
			0.12,
			x,
			(yOf(low) + yOf(high)) / 2,
			RULER_Z,
			{ Color = COLORS.black }
		)
		local px = 95
		local tall = (high - low) * K * 100
		local gui = BoardKit.screen(ruler, px, tall)
		for h = Logic.MIN - 2, Logic.MAX + 2, 2 do
			local y = (high - h) * K * 100
			local ten = h % 10 == 0 and h > Logic.MIN and h < Logic.MAX
			local long = if ten then 34 else 16
			UIKit.box(
				gui,
				if side < 0 then px - long else 0,
				y - 1.5,
				long,
				if ten then 4 else 2,
				if ten then COLORS.white else COLORS.steelDark
			)
			if ten then
				text(gui, tostring(h), 27, if side < 0 then 2 else 38, y - 16, 56, 32, COLORS.white)
			end
		end
		for _, h in { Logic.MIN, Logic.MAX } do
			box(
				"Stop",
				0.95,
				0.1,
				0.2,
				x,
				yOf(h) + (if h == Logic.MIN then -1 else 1) * THICK / 2,
				RULER_Z + 0.04,
				{ Color = COLORS.red, Material = NEON }
			)
		end
		local tag = box("Tag" .. i, 1.05, 0.62, 0.16, x, 0, 0.62, { Color = COLORS.white })
		local tagGui = BoardKit.screen(tag, 105, 62)
		local back = UIKit.box(tagGui, 0, 0, 105, 62, COLORS.white)
		local label = text(back, "", 50, 0, 0, 105, 62, COLORS.black, true)
		local laser = box(
			"Laser" .. i,
			2.1,
			0.05,
			0.05,
			MIDX + side * (LEG_X + 1.05),
			0,
			0.5,
			{ Color = COLORS.red, Material = NEON }
		)
		tags[i] = { part = tag, label = label, laser = laser, back = back }
	end
	-- the green light at the wanted height
	local bandH = info.zone * 2 * K + THICK
	local band = box(
		"Band",
		RULER_X * 2 - 0.9,
		bandH,
		0.06,
		MIDX,
		0,
		0.3,
		{ Color = COLORS.green, Material = NEON, Transparency = 0.72 }
	)
	local bandFill = box(
		"BandFill",
		0.05,
		bandH,
		0.07,
		MIDX,
		0,
		0.32,
		{ Color = COLORS.green, Material = NEON, Transparency = 0.25 }
	)
	local bandEdges = {
		box(
			"BandLow",
			RULER_X * 2 - 0.9,
			0.05,
			0.08,
			MIDX,
			0,
			0.34,
			{ Color = COLORS.green, Material = NEON }
		),
		box(
			"BandHigh",
			RULER_X * 2 - 0.9,
			0.05,
			0.08,
			MIDX,
			0,
			0.34,
			{ Color = COLORS.green, Material = NEON }
		),
	}
	local bandY = BoardKit.spring(yOf(Logic.target(round).h), 120, 17)

	-- the desk ----------------------------------------------------------------------------------
	local top = BoardKit.prop(board, "Desk")
	top.add(
		"Top",
		Vector3.new(HALF * 2, THICK, DEEP),
		CFrame.new(),
		{ Color = COLORS.top, Material = Enum.Material.Wood }
	)
	top.add(
		"Edge",
		Vector3.new(HALF * 2 + 0.06, THICK * 0.9, 0.08),
		CFrame.new(0, -0.01, DEEP / 2 + 0.03),
		{ Color = COLORS.topEdge }
	)
	top.add(
		"Glow",
		Vector3.new(HALF * 2 - 0.5, 0.06, 0.1),
		CFrame.new(0, -THICK / 2 - 0.03, DEEP / 2 - 0.05),
		{ Material = NEON }
	)
	top.add(
		"Beam",
		Vector3.new(LEG_X * 2, 0.26, 0.5),
		CFrame.new(0, -THICK / 2 - 0.14, -0.2),
		{ Color = COLORS.steelDark, Material = METAL }
	)
	-- spirit level
	local levelPart = top.add(
		"Level",
		Vector3.new(4.2, 0.62, 0.14),
		CFrame.new(0, -THICK / 2 - 0.42, DEEP / 2),
		{ Color = COLORS.yellow }
	)
	local levelGui = BoardKit.screen(levelPart, 420, 62)
	UIKit.box(levelGui, 0, 0, 420, 62, COLORS.yellow)
	local tube =
		UIKit.box(levelGui, 60, 9, 300, 44, hex("#B8F060"), { r = 22, stroke = COLORS.black, sw = 4 })
	local bubble = UIKit.box(
		tube,
		150,
		22,
		58,
		34,
		hex("#F4FFE0"),
		{ c = true, r = 17, stroke = hex("#6FA32A"), sw = 3 }
	)
	for i = -1, 1, 2 do
		UIKit.box(tube, 150 + i * 40, 22, 4, 44, COLORS.black, { c = true })
	end

	local legs: { { stages: { BasePart }, motor: BasePart, led: BasePart, arrow: TextLabel } } = {}
	for i = 1, 2 do
		local side = if i == 1 then -1 else 1
		local x = MIDX + side * LEG_X
		box(
			"Foot",
			1.3,
			0.22,
			DEEP * 0.95,
			x,
			GROUND + 0.11,
			DESK_Z,
			{ Color = COLORS.foot, Material = METAL }
		)
		for k = -1, 1, 2 do
			part(
				"Pad",
				Vector3.new(0.12, 0.5, 0.5),
				CFrame.new(x, GROUND + 0.04, DESK_Z + k * DEEP * 0.42) * UPRIGHT,
				{
					Shape = CYLINDER,
					Color = COLORS.black,
				}
			)
		end
		local stages = {}
		for s = 1, 3 do
			local w = ({ 0.95, 0.76, 0.58 })[s]
			stages[s] = box("Stage" .. s, w, 1.6, w * 1.1, x, 0, DESK_Z, {
				Color = if s == 2 then COLORS.legDark else COLORS.leg,
				Material = METAL,
			})
		end
		local motor = box("Motor" .. i, 1.35, 0.78, 1.2, x, 0, DESK_Z, { Color = COLORS.black })
		local gui = BoardKit.screen(motor, 135, 78)
		UIKit.box(gui, 0, 0, 135, 78, COLORS.black)
		text(gui, if i == 1 then TEXT.left else TEXT.right, 30, 0, 2, 135, 32, COLORS.white)
		local arrow = text(gui, "", 44, 0, 30, 135, 44, COLORS.green, true)
		local led = box("Led", 1.35, 0.07, 0.07, x, 0, DESK_Z + 0.62, { Material = NEON })
		legs[i] = { stages = stages, motor = motor, led = led, arrow = arrow }
	end

	-- things on the top -------------------------------------------------------------------------
	type Thing = {
		prop: BoardKit.Prop,
		item: Logic.Item,
		tall: number,
		fly: Fly?,
		drop: BoardKit.Spring,
		hop: BoardKit.Spring,
	}
	local things: { Thing } = {}
	local coffee: { [string]: any } = {}
	local screens: { Frame } = {}
	for index, item in round.items do
		local prop = BoardKit.prop(board, "Item_" .. item.kind)
		local tall = 1
		if item.kind == "cup" then
			tall = 1.3
			prop.add(
				"Coaster",
				Vector3.new(0.07, 1.3, 1.3),
				CFrame.new(0, 0.04, 0) * UPRIGHT,
				{ Shape = CYLINDER, Color = COLORS.red }
			)
			prop.add(
				"Coffee",
				Vector3.new(0.8, 0.98, 0.98),
				CFrame.new(0, 0.5, 0) * UPRIGHT,
				{ Shape = CYLINDER, Color = COLORS.coffee }
			)
			prop.add(
				"Surface",
				Vector3.new(0.2, 0.99, 0.99),
				CFrame.new(0, 0.95, 0) * UPRIGHT,
				{ Shape = CYLINDER, Color = COLORS.coffee }
			)
			prop.add(
				"Foam",
				Vector3.new(0.05, 0.94, 0.94),
				CFrame.new(0, 1.05, 0) * UPRIGHT,
				{ Shape = CYLINDER, Color = COLORS.foam }
			)
			prop.add("Glass", Vector3.new(1.25, 1.12, 1.12), CFrame.new(0, 0.7, 0) * UPRIGHT, {
				Shape = CYLINDER,
				Color = COLORS.white,
				Material = Enum.Material.Glass,
				Transparency = 0.78,
			})
			prop.add("Rim", Vector3.new(0.05, 1.18, 1.18), CFrame.new(0, 1.33, 0) * UPRIGHT, {
				Shape = CYLINDER,
				Color = COLORS.white,
				Transparency = 0.35,
			})
			for k = -1, 1, 2 do
				prop.add(
					"Grip" .. k,
					Vector3.new(0.34, 0.11, 0.16),
					CFrame.new(0.7, 0.7 + k * 0.28, 0),
					{ Color = COLORS.white }
				)
			end
			prop.add(
				"Grip",
				Vector3.new(0.11, 0.66, 0.16),
				CFrame.new(0.85, 0.7, 0),
				{ Color = COLORS.white }
			)
			for k = 1, 3 do
				prop.add(
					"Steam" .. k,
					Vector3.new(0.12, 0.3, 0.12),
					CFrame.new(0, 1.8, 0),
					{ Color = COLORS.white, Transparency = 1 }
				)
			end
		elseif item.kind == "semmel" then
			tall = 0.95
			prop.add(
				"Paper",
				Vector3.new(1.5, 0.04, 1.2),
				CFrame.new(0, 0.03, 0) * CFrame.Angles(0, 0.2, 0),
				{ Color = COLORS.paper }
			)
			local function round_(id: string, h: number, r: number, y: number, color: Color3)
				local p = prop.add(id, Vector3.new(r * 2, h, r * 1.7), CFrame.new(0, y, 0), { Color = color })
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = p
			end
			round_("Low", 0.5, 0.6, 0.24, COLORS.bunDark)
			prop.add(
				"Kaes",
				Vector3.new(1.16, 0.24, 0.8),
				CFrame.new(0.04, 0.42, 0.06),
				{ Color = COLORS.kaes }
			)
			prop.add(
				"Mustard",
				Vector3.new(0.9, 0.06, 0.84),
				CFrame.new(0.04, 0.56, 0.06),
				{ Color = COLORS.yellow }
			)
			round_("High", 0.72, 0.62, 0.66, COLORS.bun)
		elseif item.kind == "plant" then
			tall = 2
			prop.add(
				"Pot",
				Vector3.new(0.75, 0.85, 0.85),
				CFrame.new(0, 0.38, 0) * UPRIGHT,
				{ Shape = CYLINDER, Color = COLORS.pot }
			)
			prop.add(
				"PotRim",
				Vector3.new(0.16, 1, 1),
				CFrame.new(0, 0.74, 0) * UPRIGHT,
				{ Shape = CYLINDER, Color = COLORS.pot }
			)
			for k = 1, 7 do
				prop.add(
					"Leaf" .. k,
					Vector3.new(0.2, 1.25, 0.1),
					CFrame.new(),
					{ Color = if k % 2 == 0 then COLORS.leaf else COLORS.leafLight }
				)
			end
			for k = -1, 1, 2 do -- it has a face, of course
				prop.add(
					"Eye" .. k,
					Vector3.new(0.1, 0.13, 0.13),
					CFrame.new(k * 0.14, 0.45, 0.42) * FACE,
					{ Shape = CYLINDER, Color = COLORS.black }
				)
			end
		elseif item.kind == "toolbox" then
			tall = 1
			prop.add(
				"Body",
				Vector3.new(1.5, 0.62, 0.8),
				CFrame.new(0, 0.31, 0),
				{ Color = COLORS.red, Material = METAL }
			)
			prop.add(
				"Lid",
				Vector3.new(1.54, 0.16, 0.84),
				CFrame.new(0, 0.69, 0),
				{ Color = COLORS.steelDark, Material = METAL }
			)
			prop.add("Handle", Vector3.new(0.8, 0.1, 0.12), CFrame.new(0, 1, 0), { Color = COLORS.black })
			for k = -1, 1, 2 do
				prop.add(
					"Arm" .. k,
					Vector3.new(0.08, 0.26, 0.12),
					CFrame.new(k * 0.36, 0.88, 0),
					{ Color = COLORS.black }
				)
				prop.add(
					"Lock" .. k,
					Vector3.new(0.2, 0.2, 0.06),
					CFrame.new(k * 0.45, 0.6, 0.42),
					{ Color = COLORS.steel, Material = METAL }
				)
			end
		else -- two screens
			tall = 2.6
			prop.add(
				"Stand",
				Vector3.new(1.5, 0.1, 0.9),
				CFrame.new(0, 0.05, 0),
				{ Color = COLORS.steelDark, Material = METAL }
			)
			prop.add(
				"Pole",
				Vector3.new(0.24, 1.4, 0.2),
				CFrame.new(0, 0.7, -0.2),
				{ Color = COLORS.steelDark, Material = METAL }
			)
			for k = -1, 1, 2 do
				local at = CFrame.new(k * 0.98, 1.55, 0.05) * CFrame.Angles(0, -k * 0.16, 0)
				prop.add("Case" .. k, Vector3.new(1.94, 1.3, 0.14), at, { Color = COLORS.black })
				local face = prop.add(
					"Face" .. k,
					Vector3.new(1.8, 1.14, 0.04),
					at * CFrame.new(0, 0, 0.09),
					{ Color = COLORS.black }
				)
				local gui = BoardKit.screen(face, 180, 114)
				local bg = UIKit.box(gui, 0, 0, 180, 114, hex("#0E3A52"), { to = hex("#0A1C2C") })
				if k < 0 then
					for b = 1, 7 do
						screens[b] = UIKit.box(
							bg,
							8 + b * 21,
							96,
							14,
							40,
							if b == 4 then COLORS.yellow else COLORS.green,
							{ c = true, r = 3 }
						)
					end
				else
					for b = 0, 3 do
						UIKit.box(
							bg,
							14,
							18 + b * 22,
							14,
							12,
							if b == 1 then COLORS.yellow else COLORS.green,
							{ r = 6 }
						)
						UIKit.box(bg, 38, 20 + b * 22, 124 - b * 17, 8, COLORS.blue, { r = 4, t = 0.2 })
					end
				end
			end
		end
		things[index] = {
			prop = prop,
			item = item,
			tall = tall,
			fly = nil,
			drop = BoardKit.spring(0, 130, 16),
			hop = BoardKit.spring(0, 300, 13),
		}
		if item.kind == "cup" then
			coffee.thing = things[index]
		end
	end

	-- spilled coffee on the top, drops in the air
	local puddles: { { part: BasePart, x: number, age: number } } = {}
	for i = 1, 5 do
		puddles[i] = {
			part = part(
				"Puddle",
				Vector3.new(0.05, 0.8, 0.8),
				CFrame.new(0, -60, 0),
				{ Shape = CYLINDER, Color = COLORS.coffee, Transparency = 1 }
			),
			x = 0,
			age = 99,
		}
	end
	local nextPuddle = 1
	local drops: { { part: BasePart, x: number, y: number, z: number, vx: number, vy: number, age: number } } =
		{}
	for i = 1, 16 do
		drops[i] = {
			part = part(
				"Drop",
				Vector3.new(0.17, 0.17, 0.17),
				CFrame.new(0, -60, 0),
				{ Shape = BALL, Color = COLORS.coffee, Transparency = 1 }
			),
			x = 0,
			y = 0,
			z = 0,
			vx = 0,
			vy = 0,
			age = 99,
		}
	end

	-- the hand that helps: puts things back and pours coffee
	local hand = BoardKit.prop(board, "Hand")
	hand.add(
		"Sleeve",
		Vector3.new(2.6, 0.72, 0.72),
		CFrame.new(-2.1, 0, 0),
		{ Shape = CYLINDER, Color = COLORS.shirt }
	)
	hand.add(
		"Arm",
		Vector3.new(0.9, 0.5, 0.5),
		CFrame.new(-0.6, 0, 0),
		{ Shape = CYLINDER, Color = COLORS.skin }
	)
	hand.add("Palm", Vector3.new(0.62, 0.62, 0.3), CFrame.new(0.05, 0, 0), { Color = COLORS.skin })
	for i = 1, 3 do
		hand.add(
			"Finger" .. i,
			Vector3.new(0.4, 0.15, 0.26),
			CFrame.new(0.5, 0.42 - i * 0.2, 0.05),
			{ Color = COLORS.skin }
		)
	end
	hand.add("Thumb", Vector3.new(0.16, 0.36, 0.2), CFrame.new(0.1, 0.42, 0.05), { Color = COLORS.skin })
	local pot = BoardKit.prop(board, "Pot")
	pot.add(
		"Body",
		Vector3.new(1.2, 1.15, 1.15),
		UPRIGHT,
		{ Shape = CYLINDER, Color = COLORS.steel, Material = METAL }
	)
	pot.add(
		"Lid",
		Vector3.new(0.14, 1.2, 1.2),
		CFrame.new(0, 0.62, 0) * UPRIGHT,
		{ Shape = CYLINDER, Color = COLORS.black }
	)
	pot.add(
		"Spout",
		Vector3.new(0.7, 0.24, 0.24),
		CFrame.new(-0.75, 0.24, 0) * CFrame.Angles(0, 0, -0.6),
		{ Color = COLORS.steel, Material = METAL }
	)
	pot.add("Handle", Vector3.new(0.14, 0.9, 0.2), CFrame.new(0.85, 0, 0), { Color = COLORS.black })
	local stream = box("Stream", 0.12, 1, 0.12, 0, -60, 0, { Color = COLORS.coffee, Transparency = 1 })
	local pourIn = BoardKit.spring(0, 90, 15)
	hand.pose(CFrame.new(0, -60, 0))
	pot.pose(CFrame.new(0, -60, 0))

	-- the drawer of level 3
	local drawer: BoardKit.Prop? = nil
	if ctx.level == 3 then
		local prop = BoardKit.prop(board, "Drawer")
		prop.add(
			"Box",
			Vector3.new(2.3, 0.7, 1.5),
			CFrame.new(),
			{ Color = COLORS.steelDark, Material = METAL }
		)
		prop.add("Front", Vector3.new(0.12, 0.8, 1.6), CFrame.new(1.2, 0, 0), { Color = COLORS.red })
		prop.add("Grip", Vector3.new(0.14, 0.14, 0.7), CFrame.new(1.32, 0.1, 0), { Color = COLORS.white })
		for i = 1, 3 do -- full of "important" things
			prop.add(
				"Stuff" .. i,
				Vector3.new(0.42, 0.42, 0.9),
				CFrame.new(-0.9 + i * 0.55, 0.4, 0) * CFrame.Angles(0, 0, i * 0.4),
				{
					Color = ({ COLORS.yellow, COLORS.blue, COLORS.white })[i],
				}
			)
		end
		prop.pose(CFrame.new(0, -60, 0))
		drawer = prop
	end

	-- the colleague of level 3
	type Man = {
		prop: BoardKit.Prop,
		arm: BasePart,
		fist: BasePart,
		x: BoardKit.Spring,
		bend: BoardKit.Spring,
		side: number,
		sign: BasePart,
		label: TextLabel,
	}
	local man: Man? = nil
	local AWAY = 15
	if ctx.level == 3 then
		local prop = BoardKit.prop(board, "Colleague") -- looks to the right, feet at 0
		for k = -1, 1, 2 do
			prop.add(
				"Leg" .. k,
				Vector3.new(0.95, 4, 0.9),
				CFrame.new(0.1, 2.3, k * 0.5),
				{ Color = COLORS.jeans }
			)
			prop.add(
				"Shoe" .. k,
				Vector3.new(1.5, 0.4, 0.95),
				CFrame.new(0.35, 0.2, k * 0.5),
				{ Color = COLORS.black }
			)
		end
		for _, id in
			{
				"Belly",
				"Badge",
				"Neck",
				"Head",
				"Hair",
				"Fringe",
				"Ear",
				"Eye",
				"Brow",
				"Mouth",
				"Nose",
				"BackArm",
			}
		do
			prop.add(id, Vector3.one, CFrame.new(), {})
		end
		local function set(id: string, size: Vector3, color: Color3, ball: boolean?)
			-- Size again through the bits: a prop remembers the size it was made with
			local p = prop.parts[id]
			p.Size, p.Color = size, color
			if ball then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = p
			end
		end
		set("Belly", Vector3.new(1.35, 3.3, 2), COLORS.shirt)
		set("Badge", Vector3.new(0.05, 0.5, 0.4), COLORS.white)
		set("Neck", Vector3.new(0.6, 0.5, 0.6), COLORS.skin)
		set("Head", Vector3.new(1.5, 1.65, 1.5), COLORS.skin, true)
		set("Hair", Vector3.new(1.6, 1, 1.62), hex("#5A3A22"), true)
		set("Fringe", Vector3.new(0.5, 0.36, 1.2), hex("#5A3A22"), true)
		set("Ear", Vector3.new(0.3, 0.42, 0.14), COLORS.skin, true)
		set("Eye", Vector3.new(0.13, 0.24, 0.12), COLORS.black, true)
		set("Brow", Vector3.new(0.34, 0.08, 0.1), hex("#5A3A22"))
		set("Mouth", Vector3.new(0.4, 0.1, 0.1), hex("#8A3A34"), true)
		set("Nose", Vector3.new(0.34, 0.3, 0.3), COLORS.skin, true)
		set("BackArm", Vector3.new(0.6, 2.6, 0.55), COLORS.shirt)
		local arm = box("ManArm", 0.62, 1, 0.62, 0, -60, 0, { Color = COLORS.shirt })
		local fist = box("ManHand", 0.6, 0.4, 0.6, 0, -60, 0, { Color = COLORS.skin })
		local sign = box("Bubble", 3.4, 0.95, 0.1, 0, -60, 3.6, { Color = COLORS.white })
		local gui = BoardKit.screen(sign, 340, 95)
		UIKit.box(gui, 0, 0, 340, 95, COLORS.white)
		local label = text(gui, "", 42, 0, 0, 340, 95, COLORS.black)
		man = {
			prop = prop,
			arm = arm,
			fist = fist,
			x = BoardKit.spring(AWAY, 40, 11),
			bend = BoardKit.spring(0, 110, 13),
			side = -1,
			sign = sign,
			label = label,
		}
	end

	-- an office chair for the fast ride
	local chair: BoardKit.Prop? = nil
	local chairX = BoardKit.spring(-15, 30, 9)
	if ctx.level == 3 then
		local prop = BoardKit.prop(board, "Chair")
		prop.add(
			"Seat",
			Vector3.new(2, 0.4, 1.9),
			CFrame.new(0, 2.7, 0),
			{ Color = COLORS.black, Material = Enum.Material.Fabric }
		)
		prop.add(
			"Back",
			Vector3.new(0.35, 2.7, 1.7),
			CFrame.new(-0.95, 4.2, 0) * CFrame.Angles(0, 0, 0.1),
			{ Color = COLORS.red, Material = Enum.Material.Fabric }
		)
		prop.add(
			"Pole",
			Vector3.new(0.26, 1.7, 0.26),
			CFrame.new(0, 1.65, 0),
			{ Color = COLORS.steel, Material = METAL }
		)
		for k = -1, 1, 2 do
			prop.add(
				"Bar" .. k,
				Vector3.new(1.3, 0.2, 0.3),
				CFrame.new(k * 0.55, 0.62, 0) * CFrame.Angles(0, 0, -k * 0.25),
				{ Color = COLORS.steelDark }
			)
			prop.add(
				"Wheel" .. k,
				Vector3.new(0.2, 0.42, 0.42),
				CFrame.new(k * 1.1, 0.24, 0) * FACE,
				{ Shape = CYLINDER, Color = COLORS.black }
			)
		end
		prop.pose(CFrame.new(0, -60, 0))
		chair = prop
	end

	-- the protocol --------------------------------------------------------------------------------
	local paperX = MIDX + RULER_X + 2.6
	box(
		"Clipboard",
		3.55,
		7.2,
		0.16,
		paperX,
		0.2,
		0.5,
		{ Color = hex("#7A5432"), Material = Enum.Material.Wood }
	)
	box("Clip", 1.3, 0.42, 0.34, paperX, 3.78, 0.68, { Color = COLORS.steel, Material = METAL })
	local sheet = box("Sheet", 3.2, 6.6, 0.05, paperX, 0.08, 0.61, { Color = COLORS.paper })
	local paper = BoardKit.screen(sheet, 320, 660, 0.15)
	UIKit.box(paper, 0, 0, 320, 660, COLORS.paper)
	text(paper, TEXT.protocol, 36, 0, 26, 320, 44, COLORS.black, true)
	text(paper, string.format(TEXT.desk, loose:NextInteger(112, 989)), 24, 0, 66, 320, 30, COLORS.steelDark)
	local rows: { { back: Frame, fill: Frame, label: TextLabel, tick: Frame, size: BoardKit.Spring } } = {}
	local gap = math.min(84, 480 / #round.targets)
	for i, target in round.targets do
		local y = 112 + (i - 1) * gap
		local back = UIKit.box(paper, 18, y, 284, gap - 12, hex("#ECE4CE"), { r = 10 })
		local fill = UIKit.box(back, 0, 0, 0, gap - 12, COLORS.green, { r = 10, t = 0.35 })
		local label = text(back, `{target.h} cm`, 40, 14, 0, 170, gap - 12, COLORS.black, true)
		label.ZIndex = 2
		local square = UIKit.box(
			back,
			246,
			(gap - 12) / 2,
			46,
			46,
			COLORS.white,
			{ c = true, r = 8, stroke = COLORS.steelDark, sw = 4, z = 2 }
		)
		local mark = UIKit.box(square, 23, 23, 60, 60, COLORS.white, { c = true, t = 1, z = 3 })
		UIKit.box(mark, 21, 38, 26, 11, COLORS.greenDark, { c = true, r = 5, rot = 45, z = 3 })
		UIKit.box(mark, 38, 28, 48, 11, COLORS.greenDark, { c = true, r = 5, rot = -52, z = 3 })
		mark.Visible = false
		rows[i] = { back = back, fill = fill, label = label, tick = mark, size = BoardKit.spring(0, 320, 14) }
	end

	-- the console ----------------------------------------------------------------------------------
	box("Console", 7.4, 1.5, 0.7, MIDX, KNOB_Y, KNOB_Z - 0.5, { Color = COLORS.black, Material = METAL })
	box(
		"ConsoleEdge",
		7.5,
		0.08,
		0.74,
		MIDX,
		KNOB_Y + 0.77,
		KNOB_Z - 0.5,
		{ Color = COLORS.red, Material = NEON }
	)
	type Knob = { prop: BoardKit.Prop, y: BoardKit.Spring, x: number, hover: boolean, size: BoardKit.Spring }
	local knobs: { Knob } = {}
	for i, words in { "W  S", TEXT.both, "UP DOWN" } do
		local x = MIDX + KNOB_X[i]
		box("Slit", 0.24, 1.3, 0.05, x, KNOB_Y, KNOB_Z - 0.13, { Color = COLORS.steelDark })
		local prop = BoardKit.prop(board, if i == 2 then "KnobBoth" elseif i == 1 then "Knob1" else "Knob2")
		local color = if i == 2 then COLORS.steel else COLORS.white
		prop.add("Body", Vector3.new(1.75, 0.62, 0.42), CFrame.new(), { Color = color })
		local face =
			prop.add("Face", Vector3.new(1.65, 0.54, 0.04), CFrame.new(0, 0, 0.23), { Color = color })
		local gui = BoardKit.screen(face, 165, 54)
		UIKit.box(gui, 0, 0, 165, 54, color)
		text(gui, words, 34, 0, 0, 165, 54, COLORS.black, true)
		knobs[i] = {
			prop = prop,
			y = BoardKit.spring(0, 300, 20),
			x = x,
			hover = false,
			size = BoardKit.spring(1, 300, 18),
		}
	end

	-- input -----------------------------------------------------------------------------------------
	local down: { [Enum.KeyCode]: boolean } = {}
	local KEYS = { Enum.KeyCode.W, Enum.KeyCode.S, Enum.KeyCode.Up, Enum.KeyCode.Down }
	local held: number? = nil -- which handle the mouse holds
	local grabY, pull = 0, 0
	local function knobUnder(): number?
		local at = board.hit(KNOB_Z + 0.2)
		for i, knob in knobs do
			if math.abs(at.X - knob.x) < 1 and math.abs(at.Y - KNOB_Y - knob.y.value) < 0.45 then
				return i
			end
		end
		return nil
	end
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if table.find(KEYS, input.KeyCode) then
			down[input.KeyCode] = true
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			held = knobUnder()
			if held then
				grabY, pull = board.hit(KNOB_Z + 0.2).Y, 0
				Bus.fire("Sound", "click")
			end
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		down[input.KeyCode] = nil
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			held, pull = nil, 0
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		table.clear(down)
		held, pull = nil, 0
	end)
	local function hands(): (number, number)
		local function pair(up: Enum.KeyCode, low: Enum.KeyCode): number
			return (if down[up] then 1 else 0) - (if down[low] then 1 else 0)
		end
		local l, r = pair(Enum.KeyCode.W, Enum.KeyCode.S), pair(Enum.KeyCode.Up, Enum.KeyCode.Down)
		if held then
			if held ~= 3 then
				l = if l == 0 then pull else l
			end
			if held ~= 1 then
				r = if r == 0 then pull else r
			end
		end
		return l, r
	end

	-- helpers ----------------------------------------------------------------------------------------
	local function sparks(x: number, y: number, colors: { Color3 }, count: number)
		local at = BoardKit.toStage(ctx, board, Vector3.new(x, y, DESK_Z + 1))
		UIKit.burst(
			ctx.stage,
			at.X,
			at.Y,
			{ count = count, colors = colors, speed = 280, life = 0.7, size = 9 }
		)
	end
	local function splash(x: number, y: number, side: number, count: number)
		for _, drop in drops do
			if count <= 0 then
				break
			end
			if drop.age > 1.5 then
				count -= 1
				drop.x, drop.y, drop.z = x, y, DESK_Z + loose:NextNumber(-0.2, 0.6)
				drop.vx, drop.vy = side * loose:NextNumber(1, 5), loose:NextNumber(3, 8)
				drop.age = 0
				drop.part.Transparency = 0
			end
		end
	end
	local shake = 0
	local told: { [string]: boolean } = {}
	local stampAt = 0
	local stampSize = BoardKit.spring(3.4, 420, 24)
	local stamp: BoardKit.Prop? = nil
	local tool: BoardKit.Prop? = nil

	local function announce(first: boolean?)
		local target = Logic.target(round)
		bandY.goal = yOf(target.h)
		local trouble = target.trouble
		if first then
			local words = if target.h > round.legs[1].h then "W and Up" else "S and Down"
			ctx.status(string.format(TEXT.start[ctx.level], words))
		elseif trouble and trouble.kind == "sit" then
			ctx.status(string.format(TEXT.sit, target.h))
		else
			ctx.status(string.format(pick(TEXT.next), target.h))
		end
	end

	local function handle(event: Logic.Event)
		local what = event.what
		if what == "tick" then
			local row = rows[round.index]
			row.tick.Visible = true
			row.size.value, row.size.goal = 2.2, 1
			ctx.good(pick(TEXT.tick))
			ctx.progress(round.index / #round.targets)
			sparks(paperX + 1, 2.3 - round.index * gap / 100, { COLORS.green, COLORS.white }, 12)
			for _, thing in things do
				thing.hop.speed += if calm then 0 else 2.2
			end
			chairX.goal = -15
		elseif what == "next" then
			announce()
			Bus.fire("Sound", "beep")
		elseif what == "zone" then
			Bus.fire("Sound", "click")
			if not told.zone then
				told.zone = true
				ctx.status(TEXT.hold)
			end
		elseif what == "spill" then
			local thing: any = coffee.thing
			local side = event.side or 1
			local x = MIDX + thing.item.x * K
			splash(x + side * 0.5, thing.prop.at.Y + 1.2, side, 12)
			local puddle = puddles[nextPuddle]
			nextPuddle = nextPuddle % #puddles + 1
			puddle.x, puddle.age = thing.item.x + side * 15, 0
			Bus.fire("Sound", "meow")
			if event.mistake then
				ctx.mistake(pick(TEXT.spill))
			end
		elseif what == "fall" then
			local thing = things[event.item or 1]
			local side = event.side or 1
			thing.fly = {
				x = thing.prop.at.X,
				y = thing.prop.at.Y,
				vx = thing.item.v * K + side * 1.6,
				vy = 1.5,
				roll = 0,
			}
			Bus.fire("Sound", "step")
			ctx.after(0.55, function()
				Bus.fire("Sound", "locked")
			end)
			if event.mistake then
				ctx.mistake((TEXT.fall :: any)[thing.item.kind])
			end
		elseif what == "back" then
			local thing = things[event.item or 1]
			thing.fly = nil
			BoardKit.set(thing.drop, 7)
			thing.drop.goal = 0
			Bus.fire("Sound", "plug")
		elseif what == "slam" then
			shake = 1
			Bus.fire("Sound", "locked")
			for _, thing in things do
				thing.hop.speed += 7
			end
			if event.mistake then
				ctx.mistake(TEXT.slam)
			end
		elseif what == "late" then
			ctx.mistake(TEXT.late)
		elseif what == "sit" then
			chairX.goal = -HALF - 0.6
			Bus.fire("Sound", "phone")
		elseif what == "warnLean" and man then
			man.side = event.side or 1
			BoardKit.set(man.x, AWAY)
			man.x.goal = HALF + 1.9
			man.label.Text = pick(TEXT.bubble)
			ctx.status(TEXT.warnLean)
			Bus.fire("Sound", "phone")
		elseif what == "lean" and man then
			man.bend.goal = 1
			ctx.status(TEXT.lean)
			Bus.fire("Sound", "door")
		elseif what == "leanEnd" and man then
			man.bend.goal = 0
			man.x.goal = AWAY + 1
			ctx.status(TEXT.leanEnd)
		elseif what == "warnDrawer" then
			ctx.status(TEXT.warnDrawer)
			Bus.fire("Sound", "step")
		elseif what == "drawer" then
			ctx.status(TEXT.drawer)
			Bus.fire("Sound", "door")
		elseif what == "drawerShut" then
			Bus.fire("Sound", "door")
		elseif what == "done" then
			finished = true
			if man then
				man.bend.goal, man.x.goal = 0, AWAY + 1
			end
			chairX.goal = -15
			danceHeight = (round.legs[1].h + round.legs[2].h) / 2
			folder:SetAttribute("Done", true)
			ctx.status(TEXT.final)
			Bus.fire("Sound", "done")
			for i = 0, 3 do
				ctx.after(0.25 + i * 0.42, function()
					Bus.fire("Sound", if i % 2 == 0 then "beep" else "click")
				end)
			end
			-- the stamp falls from above, the word stays on the desk
			ctx.after(1.75, function()
				local t = BoardKit.prop(board, "StampTool")
				t.add("Plate", Vector3.new(4.9, 1.7, 0.4), CFrame.new(), { Color = COLORS.greenDark })
				t.add("Block", Vector3.new(4.3, 1.3, 0.5), CFrame.new(0, 0, 0.45), { Color = COLORS.black })
				t.add(
					"Neck",
					Vector3.new(1.2, 0.5, 0.5),
					CFrame.new(0, 0, 1) * FACE,
					{ Shape = CYLINDER, Color = COLORS.steel, Material = METAL }
				)
				t.add(
					"Ball",
					Vector3.new(1.4, 1.4, 1.4),
					CFrame.new(0, 0, 1.8),
					{ Shape = BALL, Color = COLORS.red }
				)
				tool = t
				stampAt = clock
				folder:SetAttribute("Stamp", true)
			end)
			ctx.after(2.05, function()
				local s = BoardKit.prop(board, "Stamp")
				local plate =
					s.add("Plate", Vector3.new(5.6, 1.9, 0.08), CFrame.new(), { Color = COLORS.white })
				local gui = BoardKit.screen(plate, 560, 190)
				UIKit.box(gui, 0, 0, 560, 190, COLORS.white)
				UIKit.box(
					gui,
					280,
					95,
					524,
					154,
					COLORS.white,
					{ c = true, r = 20, stroke = COLORS.greenDark, sw = 12 }
				)
				text(gui, TEXT.stamp, 116, 0, 0, 560, 186, COLORS.greenDark, true)
				stamp = s
				shake = 1
				for _, thing in things do
					thing.hop.speed += if calm then 2 else 9
				end
				Bus.fire("Sound", "clock")
				sparks(
					MIDX,
					yOf(danceHeight) - 0.6,
					{ COLORS.green, COLORS.greenDark, COLORS.white, COLORS.yellow },
					40
				)
				-- and on the paper
				local small = UIKit.box(
					paper,
					160,
					590,
					250,
					84,
					COLORS.paper,
					{ c = true, r = 12, rot = -7, stroke = COLORS.greenDark, sw = 7, z = 5 }
				)
				local word = text(small, TEXT.stamp, 52, 0, 0, 250, 84, COLORS.greenDark, true)
				word.ZIndex = 6
			end)
			ctx.after(2.5, function()
				Bus.fire("Sound", "cheer")
			end)
			ctx.after(3.3, ctx.finish)
		end
	end

	-- every frame --------------------------------------------------------------------------------------
	local hum = 0
	local function pose(delta: number)
		local h1, h2 = round.legs[1].h, round.legs[2].h
		if finished then
			-- the dance: up and down in time, legs take turns, everything settles for the stamp
			over += delta
			local power = math.clamp(over * 3, 0, 1)
				* math.clamp((1.85 - over) * 3, 0, 1)
				* (if calm then 0.3 else 1)
			local beat = over / 0.42 * math.pi
			danceHeight += (100 - danceHeight) * math.min(delta * 4, 1)
			local mid = danceHeight + math.abs(math.sin(beat)) * 9 * power
			local tip = math.sin(beat * 0.5 + 0.4) * 5 * power
			h1, h2 = mid - tip, mid + tip
			round.cup.wave *= math.max(1 - delta * 6, 0)
		end
		local tilt = math.atan((h2 - h1) / Logic.SPAN)
		shake = math.max(shake - delta * 3.5, 0)
		local jolt = if calm then 0 else math.sin(clock * 60) * shake * 0.07
		local frame = CFrame.new(MIDX, yOf((h1 + h2) / 2) + jolt, DESK_Z) * CFrame.Angles(0, 0, tilt)
		top.pose(frame)
		local limit = info.spill
		local degrees = math.deg(tilt)
		local bad = math.clamp(math.abs(degrees) / limit, 0, 1)
		top.parts.Glow.Color = if bad < 0.35
			then COLORS.green
			elseif bad < 0.7 then COLORS.yellow
			else COLORS.red
		bubble.Position = UDim2.fromOffset(150 + math.clamp(degrees / limit, -1, 1) * 116, 22)

		for i, leg in legs do
			local side = if i == 1 then -1 else 1
			local h = if i == 1 then h1 else h2
			local x = MIDX + side * LEG_X
			local high = yOf(h) - THICK / 2 - 0.1
			local long = high - GROUND - 0.2
			local stage = 2.6
			local move = long - stage
			for s, p in leg.stages do
				local y = GROUND + 0.2 + stage / 2 + move * (s - 1) / 2
				p.Size = Vector3.new(p.Size.X, stage, p.Size.Z)
				p.CFrame = board.at * CFrame.new(x, y, DESK_Z)
			end
			leg.motor.CFrame = board.at * CFrame.new(x, high - 0.35, DESK_Z)
			leg.led.CFrame = board.at * CFrame.new(x, high - 0.78, DESK_Z + 0.62)
			local v = round.legs[i].v
			local on = math.abs(v) > 0.4 and not finished
			leg.led.Color = if on then COLORS.green else COLORS.steelDark
			local pushed = round.legs[i].push > 0.5 and not finished
			leg.arrow.Text = if pushed and clock % 0.5 < 0.3
				then "!!"
				elseif not on then "="
				elseif v > 0 then "▲"
				else "▼"
			leg.arrow.TextColor3 = if pushed then COLORS.yellow elseif on then COLORS.green else COLORS.steel
			local tag = tags[i]
			local fine = Logic.inZone(round, i) or finished
			tag.part.CFrame = board.at * CFrame.new(MIDX + side * (RULER_X + 0.28), yOf(h), RULER_Z + 0.22)
			tag.laser.CFrame = board.at * CFrame.new(MIDX + side * (LEG_X + 1.05), yOf(h), 0.5)
			columns[i].Color = if fine then COLORS.green elseif pushed then COLORS.yellow else COLORS.steelDark
			tag.label.Text = tostring(math.floor(h + 0.5))
			tag.back.BackgroundColor3 = if fine then COLORS.green else COLORS.white
		end

		-- the light of the wanted height
		BoardKit.step(bandY, delta)
		local y = bandY.value
		local hurry = round.sit ~= nil
		local color = if hurry then COLORS.yellow else COLORS.green
		local wide = RULER_X * 2 - 0.9
		local gone = finished
		local pulse = math.sin(clock * (if hurry then 9 else 3)) * 0.06
		band.CFrame, band.Color, band.Transparency =
			board.at * CFrame.new(MIDX, y, 0.3), color, if gone then 1 else 0.7 + pulse
		for k, edge in bandEdges do
			edge.CFrame = board.at * CFrame.new(MIDX, y + (if k == 1 then -1 else 1) * bandH / 2, 0.34)
			edge.Color, edge.Transparency = color, if gone then 1 else 0
		end
		local share = if gone then 0 else math.clamp(round.held / info.hold, 0, 1)
		bandFill.Size = Vector3.new(math.max(wide * share, 0.02), bandH, 0.07)
		bandFill.CFrame = board.at * CFrame.new(MIDX, y, 0.32)
		bandFill.Transparency = if share <= 0 then 1 else 0.3
		bandFill.Color = COLORS.green
		if round.sit then -- the time runs out from both sides
			local rest = round.sit / Logic.SIT_TIME
			band.Size = Vector3.new(wide * rest, bandH, 0.06)
		else
			band.Size = Vector3.new(wide, bandH, 0.06)
		end
		for i, row in rows do
			local now = i == round.index and not finished
			row.back.BackgroundColor3 = if now
				then (if hurry then hex("#FFE3A0") else hex("#D6F3DF"))
				else hex("#ECE4CE")
			row.fill.Size =
				UDim2.fromOffset(if row.tick.Visible then 0 else 284 * (if now then share else 0), gap - 12)
			if row.tick.Visible then
				BoardKit.step(row.size, delta)
				local s = row.size.value
				for _, line in row.tick:GetChildren() do
					if line:IsA("Frame") then
						line.BackgroundTransparency = math.clamp((s - 1) * 0.6, 0, 1)
					end
				end
				row.tick.Rotation = (s - 1) * 40
			end
		end

		-- things on the top
		for _, thing in things do
			local item, prop = thing.item, thing.prop
			BoardKit.step(thing.drop, delta)
			BoardKit.step(thing.hop, delta)
			local fly = thing.fly
			if fly then
				fly.vy -= 26 * delta
				fly.x += fly.vx * delta
				fly.y += fly.vy * delta
				fly.roll -= math.sign(fly.vx) * delta * 5
				if fly.y < GROUND + 0.4 then
					fly.y, fly.vy = GROUND + 0.4, math.abs(fly.vy) * 0.35
					fly.vx *= 0.6
				end
				prop.pose(CFrame.new(fly.x, fly.y, DESK_Z + 0.9) * CFrame.Angles(0, 0, fly.roll))
			else
				local lift = math.max(thing.hop.value, 0) * 0.25 + math.max(thing.drop.value, 0)
				if finished and not calm then
					lift += math.abs(math.sin(over / 0.42 * math.pi + item.home)) * 0.22 * math.clamp(
						(1.8 - over) * 3,
						0,
						1
					)
				end
				prop.pose(
					frame
						* CFrame.new(
							item.x * K,
							THICK / 2 + lift,
							if item.kind == "screens" then -0.45 else 0.45
						)
				)
			end
			if item.kind == "plant" then
				for k = 1, 7 do
					local a = (k - 4) * 0.3 + math.sin(clock * 2 + k) * 0.05 - tilt * 2.2 - item.v * 0.012
					prop.move(
						"Leaf" .. k,
						CFrame.new(0, 0.75, (k % 3 - 1) * 0.16)
							* CFrame.Angles(0, 0, -a)
							* CFrame.new(0, 0.55 + (k % 2) * 0.12, 0)
					)
				end
			end
		end
		-- the coffee stays level while the cup does not
		local cup = round.cup
		local thing: any = coffee.thing
		local slope = if finished then math.sin(over * 14) * 0.03 else math.clamp(cup.slope, -0.5, 0.5)
		local level = 0.2 + cup.level * 0.82
		local prop = thing.prop
		prop.move("Coffee", CFrame.new(0, (level - 0.1) / 2 + 0.08, 0) * UPRIGHT)
		prop.parts.Coffee.Size = Vector3.new(math.max(level - 0.1, 0.1), 0.98, 0.98)
		prop.move("Surface", CFrame.new(0, level - 0.02, 0) * CFrame.Angles(0, 0, slope * 1.6) * UPRIGHT)
		prop.move("Foam", CFrame.new(0, level + 0.07, 0) * CFrame.Angles(0, 0, slope * 1.6) * UPRIGHT)
		for k = 1, 3 do
			local t = (clock * 0.5 + k / 3) % 1
			prop.move("Steam" .. k, CFrame.new(math.sin(t * 5 + k) * 0.16 - tilt * 2, 1.5 + t * 1.3, 0))
			prop.parts["Steam" .. k].Transparency = 0.55 + t * 0.45
		end
		if #screens > 0 then
			for b, bar in screens do
				local high = 18 + 60 * math.abs(math.sin(clock * (0.7 + b * 0.13) + b * 1.7))
				bar.Size = UDim2.fromOffset(14, high)
				bar.Position = UDim2.fromOffset(8 + b * 21, 104 - high / 2)
			end
		end

		-- the helping hand
		local pouring = cup.pour > 0 and thing.fly == nil
		pourIn.goal = if pouring then 1 else 0
		BoardKit.step(pourIn, delta)
		local cx, cy = thing.prop.at.X, thing.prop.at.Y
		local dropping: any = nil
		for _, other in things do
			if other.drop.value > 0.05 then
				dropping = other
			end
		end
		if pourIn.value > 0.03 then
			local away = (1 - pourIn.value) * 9
			local at = CFrame.new(cx + 1.15 + away, cy + 2.5 + away * 0.35, DESK_Z + 0.5)
			local lean = CFrame.Angles(0, 0, 0.75 * math.clamp(pourIn.value * 1.4 - 0.4, 0, 1))
			pot.pose(at * lean)
			hand.pose(at * lean * CFrame.new(0.95, 0, 0.1) * CFrame.Angles(0, math.pi, 0))
			local flowing = pouring and pourIn.value > 0.75
			stream.Transparency = if flowing then 0 else 1
			if flowing then
				local from, to = cy + 2.35, cy + level
				stream.Size = Vector3.new(0.13, math.max(from - to, 0.1), 0.13)
				stream.CFrame = board.at * CFrame.new(cx + 0.12, (from + to) / 2, DESK_Z + 0.5)
			end
		elseif dropping then
			local at = dropping.prop.at
			hand.pose(
				CFrame.new(at.X, at.Y + dropping.tall + 0.35 + dropping.drop.value * 0.3, at.Z)
					* CFrame.Angles(0, 0, -TURN)
			)
			pot.pose(CFrame.new(0, -60, 0))
			stream.Transparency = 1
		else
			hand.pose(CFrame.new(0, -60, 0))
			pot.pose(CFrame.new(0, -60, 0))
			stream.Transparency = 1
		end
		for _, puddle in puddles do
			puddle.age += delta
			if puddle.age < 6 then
				local grow = math.min(puddle.age * 3, 1)
				puddle.part.Size = Vector3.new(0.04, 1.3 * grow, 0.9 * grow)
				puddle.part.CFrame = board.at
					* frame
					* CFrame.new(math.clamp(puddle.x, -90, 90) * K, THICK / 2 + 0.02, 0.6)
					* UPRIGHT
				puddle.part.Transparency = math.clamp((puddle.age - 4) / 2, 0.1, 1)
			else
				puddle.part.Transparency = 1
			end
		end
		for _, drop in drops do
			drop.age += delta
			if drop.age < 1.4 then
				drop.vy -= 26 * delta
				drop.x += drop.vx * delta
				drop.y += drop.vy * delta
				drop.part.CFrame = board.at * CFrame.new(drop.x, drop.y, drop.z)
				if drop.y < GROUND then
					drop.age = 2
				end
			else
				drop.part.Transparency = 1
			end
		end

		-- trouble
		if drawer then
			local d = round.drawer
			local side = if d then d.side else 1
			local out = if d then math.max(d.out, 0) else 0
			local rattle = if d and d.warn > 0 and not calm then math.sin(clock * 50) * 0.06 else 0
			drawer.pose(
				frame
					* CFrame.new(side * (2.35 + out * 2.1) + rattle, -THICK / 2 - 0.52, 0.7)
					* CFrame.Angles(0, if side < 0 then math.pi else 0, 0)
			)
		end
		if man then
			BoardKit.step(man.x, delta)
			BoardKit.step(man.bend, delta)
			local side, bend = man.side, man.bend.value
			local walk = math.abs(man.x.speed)
			local x = MIDX + side * man.x.value
			local bob = if walk > 1 and not calm then math.abs(math.sin(clock * 11)) * 0.18 else 0
			-- turned towards the desk: local x points to it
			local feet = CFrame.new(x, GROUND + bob, 2.6)
				* CFrame.Angles(0, if side < 0 then 0 else math.pi, 0)
			local swing = if walk > 1 then math.sin(clock * 11) * 0.4 else 0
			local p = man.prop
			local z = if side < 0 then 1 else -1 -- the side of the player in local space
			for k = -1, 1, 2 do
				local a = CFrame.new(0, 4.2, k * 0.5) * CFrame.Angles(0, 0, swing * k)
				p.move("Leg" .. k, a * CFrame.new(0, -1.95, 0))
				p.move("Shoe" .. k, a * CFrame.new(0.28, -4, 0))
			end
			local body = CFrame.new(0, 4.2, 0) * CFrame.Angles(0, 0, -0.42 * bend)
			local head = body * CFrame.new(0.1, 4.35, 0) * CFrame.Angles(0, -z * 0.5, 0.35 * bend)
			p.move("Belly", body * CFrame.new(0, 1.6, 0))
			p.move("Badge", body * CFrame.new(0.69, 2.2, z * 0.5))
			p.move("Neck", body * CFrame.new(0.05, 3.4, 0))
			p.move("Head", head)
			p.move("Hair", head * CFrame.new(-0.14, 0.42, 0))
			p.move("Fringe", head * CFrame.new(0.52, 0.55, 0))
			p.move("Ear", head * CFrame.new(-0.1, -0.05, z * 0.74))
			p.move("Eye", head * CFrame.new(0.55, 0.12, z * 0.46))
			p.move("Brow", head * CFrame.new(0.55, 0.36 + bend * 0.05, z * 0.5))
			p.move("Mouth", head * CFrame.new(0.58, -0.38, z * 0.3) * CFrame.Angles(0, 0, 0.25))
			p.move("Nose", head * CFrame.new(0.78, -0.08, z * 0.12))
			p.move(
				"BackArm",
				body * CFrame.new(-0.1, 1.9, -z * 1.2) * CFrame.Angles(0, 0, -swing * 0.8 + 0.1)
			)
			p.pose(feet)
			-- the near arm reaches for the edge of the desk
			local shoulder = (feet * body * CFrame.new(0.1, 2.9, z * 1.25)).Position
			local edgeY = yOf((h1 + h2) / 2) + math.tan(tilt) * side * (HALF - 0.4) + THICK / 2 + 0.2
			local onDesk = Vector3.new(MIDX + side * (HALF - 0.35), edgeY, 2.9)
			local hang = shoulder + Vector3.new(side * swing, -2.6, 0)
			local palm = hang:Lerp(onDesk, math.clamp(bend, 0, 1))
			local far = (palm - shoulder).Magnitude
			man.arm.Size = Vector3.new(0.6, 0.6, far)
			man.arm.CFrame = board.at * CFrame.lookAt((palm + shoulder) / 2, palm)
			man.fist.CFrame = board.at * CFrame.new(palm)
			local talk = man.x.goal < AWAY and man.x.value < HALF + 3 and man.bend.value < 0.9
			man.sign.CFrame = board.at
				* CFrame.new(if talk then x - side * 4.4 else 0, if talk then GROUND + 8.4 else -60, 3.4)
		end
		if chair then
			BoardKit.step(chairX, delta)
			chair.pose(
				if chairX.value > -14
					then CFrame.new(MIDX + chairX.value, GROUND, 3.2) * CFrame.Angles(
						0,
						0,
						math.clamp(-chairX.speed * 0.01, -0.15, 0.15)
					)
					else CFrame.new(0, -60, 0)
			)
		end
		if tool then
			local t = clock - stampAt
			local z = if t < 0.3 then 8 - (t / 0.3) ^ 2 * 4.2 else 3.8 + (t - 0.3) * 16
			local lift = if t < 0.3 then 0 else (t - 0.3) * 14
			tool.pose(CFrame.new(MIDX, yOf(100) - 0.7 + lift, z) * CFrame.Angles(0, 0, 0.06))
			if t > 1.2 then
				tool.model:Destroy()
				tool = nil
			end
		end
		if stamp then
			stampSize.goal = 1
			BoardKit.set(stampSize, 1 + (stampSize.value - 1) * math.max(1 - delta * 16, 0))
			stamp.pose(
				frame * CFrame.new(0, -0.7, DEEP / 2 + 0.2) * CFrame.Angles(0, 0, 0.06),
				stampSize.value
			)
		end
	end

	ctx.every(function(delta: number)
		delta = math.min(delta, 0.1)
		clock += delta
		local l, r = 0, 0
		if not finished then
			if held then
				pull = math.clamp((board.hit(KNOB_Z + 0.2).Y - grabY) / 0.55, -1, 1)
				pull = if math.abs(pull) < 0.15 then 0 else pull
			end
			l, r = hands()
			for _, event in Logic.step(round, delta, l, r) do
				handle(event)
			end
			local a, b = Logic.pilot(round)
			folder:SetAttribute("Want1", a)
			folder:SetAttribute("Want2", b)
			folder:SetAttribute("Index", round.index)
			folder:SetAttribute("Held", round.held)
		end
		-- a quiet tick of the motors
		local speed = math.abs(round.legs[1].v) + math.abs(round.legs[2].v)
		hum += speed * delta
		if hum > 7 and not finished then
			hum = 0
			Bus.fire("Sound", "step")
		end
		local under = if held or finished then nil else knobUnder()
		for i, knob in knobs do
			knob.y.goal = if i == 1
				then l * 0.42
				elseif i == 3 then r * 0.42
				else (if l == r then l * 0.42 else 0)
			knob.size.goal = if held == i then 1.12 elseif under == i then 1.07 else 1
			BoardKit.step(knob.y, delta)
			BoardKit.step(knob.size, delta)
			knob.prop.pose(CFrame.new(knob.x, KNOB_Y + knob.y.value, KNOB_Z + 0.1), knob.size.value)
		end
		pose(delta)
	end)

	ctx.progress(0)
	announce(true)
	pose(0)
end

return { play = play }
