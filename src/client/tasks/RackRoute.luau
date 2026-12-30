--!strict
--[[
Rack & Route: cables from port to port on the back of a server rack. Rules: shared/tasks/RackRouteLogic.
Everything stands on the Board of the station. The mouse drags the cables, R or right click pulls one out.
For the robot: folder Rack<n> with the parts Cell1.. and the models Port<wire>a and Port<wire>b (attributes Cell, Way = the
solution, Done); the folder has the attributes Open (takes input), Moved, Pulled.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("RackRouteLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = "Drag a cable from a port to the port with the same number.",
	start2 = "Fans and power supplies need their place. Go around them.",
	start3 = "The cables from 2009 stay where they are. The tunnel is yours.",
	left = "%d cables to go.",
	last = "One cable left.",
	pull = "R or right click pulls a cable out.",
	good = {
		"Link up!",
		"Green light.",
		"One gigabit of joy.",
		"Sits.",
		"Ordnung!",
		"No spaghetti.",
		"It blinks. Good.",
	},
	wrong = "Socket %d wants its own cable. This is number %d.",
	oldFirst = "2009. Do not touch. Nobody knows what it does.",
	oldAgain = "The old cable! Somewhere a printer just stopped.",
	block = { fan = "The fan wins against every cable.", power = "The power supply was here first." },
	spare = "Empty place. Nobody needs it. Yet.",
	plan = "The goblin changed the plan. Socket %d moves.",
	replan = "Finish number %d at its new place.",
	full = "No free duct left. The goblin nods.",
	next = "Next rack.",
	online = "Everything green. Close the door, quick.",
	tag = "2009\nDO NOT\nTOUCH",
}
local RACKS = { "RACK B-07", "RACK K-12", "RACK A-01", "RACK C-33", "RACK F-04", "RACK 404" }
local OLD_RACK = "SCHRANK 1"

local function hex(text: string): Color3
	return Color3.fromHex(text)
end
local WIRES =
	{ hex("#F0123F"), hex("#2F86FF"), hex("#FFC61A"), hex("#25C46A"), hex("#B06CFF"), hex("#F2F5F8") }
local C = {
	back = hex("#0D1013"),
	tile = hex("#4A5564"),
	tileHot = hex("#56616F"),
	peg = hex("#14171B"),
	frame = hex("#23282F"),
	steel = hex("#A3ABB6"),
	steelDark = hex("#5A636F"),
	port = hex("#1A1D21"),
	black = hex("#050607"),
	gold = hex("#E9B949"),
	red = hex("#E4003B"),
	green = hex("#3DF08C"),
	amber = hex("#FF9A2E"),
	white = hex("#FFFFFF"),
	paper = hex("#F6F1E3"),
	ink = hex("#22262C"),
	tunnel = hex("#2EE6F2"),
	old = hex("#A8977A"),
	oldDark = hex("#77694F"),
	oldFrame = hex("#8B8671"),
	oldTile = hex("#4F4D45"),
	skin = hex("#76B043"),
	skinDark = hex("#568430"),
}
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local MIDDLE_Y = -0.7 -- the header of the game hides the top
local CABLE_Z = 0.34
local PIECES = 6 -- of a cable in each cell
local OPEN = { math.rad(104), math.rad(97), math.rad(97) } -- wide racks: the room next to them is full
local CYLINDER = Enum.PartType.Cylinder
local BALL = Enum.PartType.Ball

type Port = {
	prop: BoardKit.Prop,
	wire: number,
	cell: number,
	led: BasePart,
	glow: BasePart,
	size: BoardKit.Spring,
	at: Vector3,
}
type Cable = {
	color: Color3,
	bits: { BasePart },
	used: number,
	points: { Vector3 }, -- middle line, a point with gaps[i] starts a new piece behind the tunnel
	gaps: { [number]: boolean },
	plugs: { BoardKit.Prop },
	size: { BoardKit.Spring },
	dots: { BasePart },
	shake: BoardKit.Spring,
	bright: BoardKit.Spring,
	awake: boolean,
	pulse: number, -- 0..1 runs once through the new cable
	phase: number,
}
type Falling = { part: BasePart, speed: Vector3, spin: Vector3, life: number }
type View = {
	rack: Logic.Rack,
	board: BoardKit.Board,
	unit: number,
	width: number, -- of the rack
	height: number,
	tiles: { [number]: BasePart },
	shown: { [number]: Color3 },
	ports: { [string]: Port }, -- "1a", "1b"
	cables: { Cable },
	old: { [number]: BasePart }, -- cell -> tag
	fans: { { prop: BoardKit.Prop, at: Vector3, speed: number } },
	mouths: { BasePart },
	trail: { BasePart },
	spare: BoardKit.Prop?,
	leds: { { part: BasePart, x: number, y: number } },
	sign: TextLabel,
}
type Door = {
	paper: BasePart,
	prop: BoardKit.Prop,
	side: number,
	dots: { { frame: Frame, x: number, y: number } },
	rows: { [number]: TextLabel },
}

local function pick(ctx: TaskCtx.Ctx, list: { string }): string
	return list[ctx.random:NextInteger(1, #list)]
end
local function middle(view: { rack: Logic.Rack, unit: number }, cell: number): Vector3
	local col, row = Logic.spot(view.rack, cell)
	return Vector3.new(
		(col - (view.rack.cols + 1) / 2) * view.unit,
		MIDDLE_Y - (row - (view.rack.rows + 1) / 2) * view.unit,
		0
	)
end
local function text(
	parent: Instance,
	words: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3,
	props: { [string]: any }?
): TextLabel
	local all: { [string]: any } = {
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		Text = words,
		TextColor3 = color,
		TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Center,
		heavy = true,
		Parent = parent,
	}
	for key, value in props or {} do
		all[key] = value
	end
	return UIKit.label(all)
end
-- a cylinder lies along its x axis; this one looks at the player
local FACING = CFrame.Angles(0, math.pi / 2, 0)

-- The rack ------------------------------------------------------------------------------------

local function addPort(view: View, wire: number, letter: string, cell: number)
	local board, u = view.board, view.unit
	local color = WIRES[wire]
	local prop = BoardKit.prop(board, "Port" .. wire .. letter)
	local at = middle(view, cell)
	local glow = prop.add("Glow", Vector3.new(u * 0.98, u * 0.98, 0.06), CFrame.new(0, 0, -0.2), {
		Color = color,
		Material = NEON,
		Transparency = 1,
	})
	prop.add("Rim", Vector3.new(u * 0.86, u * 0.86, 0.26), CFrame.new(0, 0, -0.14), { Color = color })
	local face =
		prop.add("Face", Vector3.new(u * 0.74, u * 0.74, 0.1), CFrame.new(0, 0, 0), { Color = C.port })
	local gui = BoardKit.screen(face, 200, 200, 0.35)
	if wire % 2 == 1 then
		-- RJ45 with eight gold pins
		UIKit.box(gui, 100, 104, 112, 84, C.black, { c = true, r = 8, stroke = C.steelDark, sw = 5 })
		UIKit.box(gui, 100, 152, 52, 24, C.black, { c = true, r = 4 })
		for i = 0, 7 do
			UIKit.box(gui, 58 + i * 12, 82, 6, 34, C.gold, { c = true, r = 2 })
		end
	else
		-- fibre, two lanes
		for i = -1, 1, 2 do
			UIKit.box(
				gui,
				100 + i * 32,
				104,
				54,
				74,
				C.black,
				{ c = true, r = 8, stroke = C.steelDark, sw = 5 }
			)
			UIKit.box(gui, 100 + i * 32, 104, 26, 26, C.white, { c = true, rr = 0.5 })
			UIKit.box(gui, 100 + i * 32, 104, 10, 10, C.red, { c = true, rr = 0.5 })
		end
	end
	local badge = prop.add(
		"Badge",
		Vector3.new(0.12, u * 0.36, u * 0.36),
		CFrame.new(-u * 0.32, u * 0.32, 0.62) * FACING,
		{ Color = color, Shape = CYLINDER }
	)
	-- the number sits on a thin plate, a cylinder has no flat front for a picture
	badge.Name = "Badge"
	local plate =
		prop.add("Number", Vector3.new(u * 0.36, u * 0.36, 0.02), CFrame.new(-u * 0.32, u * 0.32, 0.7), {
			Transparency = 1,
		})
	text(
		BoardKit.screen(plate, 100, 100),
		tostring(wire),
		0,
		-0.04,
		1,
		1,
		84,
		if wire == 3 or wire == 6 then C.ink else C.white
	)
	local led =
		prop.add("Led", Vector3.new(0.16, 0.16, 0.16) * (u / 1.6), CFrame.new(u * 0.33, u * 0.33, 0.1), {
			Color = C.amber,
			Material = NEON,
			Shape = BALL,
		})
	prop.model:SetAttribute("Cell", cell)
	view.ports[wire .. letter] = {
		prop = prop,
		wire = wire,
		cell = cell,
		led = led,
		glow = glow,
		size = BoardKit.spring(1, 300, 16),
		at = at,
	}
	prop.pose(CFrame.new(at))
end

local function addFan(view: View, thing: Logic.Thing, at: Vector3)
	local size = thing.w * view.unit - 0.14
	local prop = BoardKit.prop(view.board, "Fan")
	prop.add(
		"Plate",
		Vector3.new(size, size, 0.3),
		CFrame.new(0, 0, -0.1),
		{ Color = C.steelDark, Material = METAL }
	)
	prop.add(
		"Ring",
		Vector3.new(0.34, size * 0.94, size * 0.94),
		CFrame.new(0, 0, -0.05) * FACING,
		{ Color = C.frame, Shape = CYLINDER }
	)
	prop.add(
		"Hole",
		Vector3.new(0.34, size * 0.84, size * 0.84),
		CFrame.new(0, 0, -0.02) * FACING,
		{ Color = C.black, Shape = CYLINDER }
	)
	for i = 1, 4 do
		local turn = CFrame.Angles(0, 0, i * math.pi / 2 + math.pi / 4)
		prop.add(
			"Screw",
			Vector3.new(0.1, 0.18, 0.18),
			turn * CFrame.new(size * 0.62, 0, 0.06) * FACING,
			{ Color = C.steel, Shape = CYLINDER, Material = METAL }
		)
	end
	prop.pose(CFrame.new(at))
	local blades = BoardKit.prop(view.board, "Blades")
	for i = 1, 7 do
		local turn = CFrame.Angles(0, 0, i * math.pi * 2 / 7)
		blades.add(
			"Blade",
			Vector3.new(size * 0.36, size * 0.2, 0.05),
			turn * CFrame.new(size * 0.22, 0, 0) * CFrame.Angles(0.5, 0, 0.25),
			{ Color = C.steel }
		)
	end
	blades.add(
		"Hub",
		Vector3.new(0.2, size * 0.26, size * 0.26),
		CFrame.new(0, 0, 0.06) * FACING,
		{ Color = C.red, Shape = CYLINDER }
	)
	blades.pose(CFrame.new(at + Vector3.new(0, 0, 0.24)))
	-- the guard in front
	local guard = BoardKit.prop(view.board, "Guard")
	for i = 0, 1 do
		guard.add(
			"Bar",
			Vector3.new(size * 0.86, 0.06, 0.05),
			CFrame.Angles(0, 0, math.pi / 4 + i * math.pi / 2),
			{ Color = C.steel, Material = METAL }
		)
	end
	guard.pose(CFrame.new(at + Vector3.new(0, 0, 0.5)))
	table.insert(view.fans, { prop = blades, at = at + Vector3.new(0, 0, 0.24), speed = 9 / thing.w })
end

local function addPower(view: View, thing: Logic.Thing, at: Vector3)
	local w, h = thing.w * view.unit - 0.14, view.unit - 0.14
	local prop = BoardKit.prop(view.board, "Power")
	prop.add("Case", Vector3.new(w, h, 0.5), CFrame.new(0, 0, 0), { Color = C.steel, Material = METAL })
	local face = prop.add(
		"Front",
		Vector3.new(w - 0.12, h - 0.12, 0.06),
		CFrame.new(0, 0, 0.25),
		{ Color = C.steelDark, Material = METAL }
	)
	local gui = BoardKit.screen(face, 400, math.round(400 * (h - 0.12) / (w - 0.12)), 0.6)
	local tall = 400 * (h - 0.12) / (w - 0.12)
	for row = 0, 5 do
		for col = 0, 8 do
			UIKit.box(
				gui,
				40 + col * 20 + (row % 2) * 10,
				40 + row * 22,
				15,
				15,
				C.black,
				{ c = true, rr = 0.5 }
			)
		end
	end
	UIKit.box(gui, 312, tall * 0.4, 110, 74, C.black, { c = true, r = 14 })
	for i = -1, 1 do
		UIKit.box(
			gui,
			312 + i * 28,
			tall * 0.4 + (if i == 0 then 14 else -8),
			9,
			24,
			C.steel,
			{ c = true, r = 2 }
		)
	end
	text(
		gui,
		"230 V  2x 800 W",
		0.04,
		0.78,
		0.6,
		0.18,
		24,
		C.white,
		{ TextXAlignment = Enum.TextXAlignment.Left }
	)
	UIKit.box(gui, 300, tall * 0.86, 20, 20, C.green, { c = true, rr = 0.5 })
	UIKit.box(gui, 330, tall * 0.86, 20, 20, C.green, { c = true, rr = 0.5 })
	prop.add("Grip", Vector3.new(0.12, h * 0.6, 0.12), CFrame.new(-w / 2 + 0.16, 0, 0.5), { Color = C.red })
	prop.pose(CFrame.new(at))
end

-- A segment of a cable as a cylinder between two points of board space.
local function stretch(board: BoardKit.Board, part: BasePart, from: Vector3, to: Vector3, thick: number)
	local way = to - from
	local length = math.max(way.Magnitude, 0.01)
	local x = way / length
	local y = x:Cross(if math.abs(x.Z) < 0.9 then Vector3.zAxis else Vector3.xAxis).Unit
	local size = Vector3.new(length + thick * 0.16, thick, thick)
	if (part.Size - size).Magnitude > 0.004 then
		part.Size = size
	end
	part.CFrame = board.at * CFrame.fromMatrix((from + to) / 2, x, y)
end

local function addOld(view: View, thing: Logic.Thing, random: Random)
	local u = view.unit
	local down = thing.h > thing.w
	local cells = thing.cells
	local first, last = middle(view, cells[1]), middle(view, cells[#cells])
	if not down and thing.col > 1 then
		first, last = last, first
	end
	local out = if down then Vector3.new(0, u, 0) else Vector3.new(if thing.col == 1 then -u else u, 0, 0)
	local side = if down then Vector3.xAxis else Vector3.yAxis
	for _, cell in cells do
		view.tiles[cell].Color = C.oldDark:Lerp(C.black, 0.55)
	end
	for k = -1, 1 do
		local thick = u * (if k == 0 then 0.3 else 0.22)
		local points: { Vector3 } = {}
		for i = 0, 12 do
			local t = i / 12
			local p = (first + out * 0.62):Lerp(last, t)
			local wave = math.sin(t * 5 + k * 1.7 + random:NextNumber() * 0.25) * u * 0.07
			table.insert(
				points,
				p
					+ side * (k * u * 0.25 * (1 - t * 0.55) + wave)
					+ Vector3.new(0, 0, 0.1 + 0.16 * math.abs(k) + t * 0.06)
			)
		end
		for i = 1, #points - 1 do
			local part = BoardKit.part(view.board, "Old", Vector3.one, CFrame.new(), {
				Shape = CYLINDER,
				Color = (if k == 0 then C.old else C.oldDark):Lerp(C.black, random:NextNumber() * 0.12),
				Material = Enum.Material.Fabric,
			})
			stretch(view.board, part, points[i], points[i + 1], thick)
		end
	end
	-- it ends in a connector nobody has seen for years
	BoardKit.part(
		view.board,
		"OldPlug",
		if down then Vector3.new(u * 0.7, u * 0.34, 0.5) else Vector3.new(u * 0.34, u * 0.7, 0.5),
		CFrame.new(last + Vector3.new(0, 0, 0.18)),
		{ Color = C.oldFrame }
	)
	for i = -1, 1, 2 do
		BoardKit.part(
			view.board,
			"OldScrew",
			Vector3.new(0.12, 0.16, 0.16),
			CFrame.new(last + side * (i * u * 0.27) + Vector3.new(0, 0, 0.46)) * FACING,
			{ Color = C.steel, Shape = CYLINDER, Material = METAL }
		)
	end
	local place = first:Lerp(last, 0.38)
	local tag = BoardKit.part(
		view.board,
		"Tag",
		Vector3.new(u * 0.82, u * 0.82, 0.04),
		CFrame.new(place + Vector3.new(0, 0, 0.66))
			* CFrame.Angles(math.rad(-4), 0, math.rad(random:NextInteger(-9, 9))),
		{ Color = C.paper }
	)
	local gui = BoardKit.screen(tag, 200, 200, 0.4)
	UIKit.box(gui, 100, 8, 200, 16, C.red, { c = true })
	UIKit.box(gui, 100, 28, 20, 20, C.oldDark, { c = true, rr = 0.5 })
	text(gui, TEXT.tag, 0, 0.18, 1, 0.8, 46, C.red)
	for _, cell in cells do
		view.old[cell] = tag
	end
end

local function build(ctx: TaskCtx.Ctx, base: BoardKit.Board, rack: Logic.Rack, number: number): View
	local folder = Instance.new("Folder")
	folder.Name = "Rack" .. number
	folder.Parent = base.folder
	local board = table.clone(base)
	board.folder = folder
	local ancient = rack.level == 3
	local unit = if rack.level == 3 then 1.64 elseif rack.level == 2 then 1.88 else 1.96
	local gridW, gridH = rack.cols * unit, rack.rows * unit
	local width, height = gridW + 2.1, gridH + 1.6
	local steel = if ancient then C.oldFrame else C.frame
	local view: View = {
		rack = rack,
		board = board,
		unit = unit,
		width = width,
		height = height,
		tiles = {},
		shown = {},
		ports = {},
		cables = {},
		old = {},
		fans = {},
		mouths = {},
		trail = {},
		spare = nil,
		leds = {},
		sign = nil :: any,
	}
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
	part("Back", width, height, 0.2, 0, MIDDLE_Y, -0.62, { Color = C.back })
	-- frame: two posts with holes, top and bottom beam, feet
	for side = -1, 1, 2 do
		local x = side * (gridW / 2 + 0.58)
		local post = part(
			"Post",
			0.94,
			height,
			0.8,
			x,
			MIDDLE_Y,
			-0.2,
			{ Color = steel, Material = if ancient then Enum.Material.SmoothPlastic else METAL }
		)
		local tall = math.round(100 * height / 0.94)
		local gui = BoardKit.screen(post, 100, tall, 0.85)
		local count = 20
		for i = 1, count do
			local y = (i - 0.5) / count * (tall - 60) + 30
			UIKit.box(gui, 50 + side * 24, y, 17, 17, C.black, { c = true, r = 3 })
			if i % 2 == 0 then
				text(
					gui,
					tostring(42 - i),
					0,
					y / tall - 0.02,
					if side < 0 then 0.42 else 1,
					0.04,
					17,
					C.steel,
					{
						Position = UDim2.fromScale(if side < 0 then 0.36 else 0.2, y / tall - 0.02),
						Size = UDim2.fromScale(0.44, 0.04),
					}
				)
			end
		end
		part(
			"Rail",
			0.14,
			height,
			0.9,
			side * (gridW / 2 + 0.07),
			MIDDLE_Y,
			-0.14,
			{ Color = C.steelDark, Material = METAL }
		)
		part(
			"Edge",
			0.12,
			height + 0.2,
			0.9,
			side * (width / 2 + 0.05),
			MIDDLE_Y,
			-0.16,
			{ Color = if ancient then C.oldDark else C.red }
		)
		for i = 1, 14 do
			local y = MIDDLE_Y + ((i - 0.5) / 14 - 0.5) * (height - 1.2)
			local led = part(
				"Light",
				0.1,
				0.2,
				0.1,
				side * (gridW / 2 + 0.28),
				y,
				0.23,
				{ Color = C.amber:Lerp(C.black, 0.55), Material = NEON }
			)
			table.insert(view.leds, { part = led, x = side * (gridW / 2), y = y })
		end
		-- feet and wheels
		local bottom = MIDDLE_Y - height / 2
		part(
			"Leg",
			0.7,
			math.max(bottom - base.floor - 0.4, 0.1),
			0.7,
			x,
			(bottom + base.floor + 0.4) / 2,
			-0.2,
			{ Color = C.steelDark, Material = METAL }
		)
		part("Wheel", 0.4, 0.5, 0.5, x, base.floor + 0.25, -0.2, { Color = C.black, Shape = CYLINDER })
	end
	local top = part(
		"Top",
		width + 0.2,
		0.86,
		1,
		0,
		MIDDLE_Y + gridH / 2 + 0.5,
		-0.12,
		{ Color = steel, Material = METAL }
	)
	part(
		"Bottom",
		width + 0.2,
		0.8,
		1,
		0,
		MIDDLE_Y - gridH / 2 - 0.46,
		-0.12,
		{ Color = steel, Material = METAL }
	)
	do
		local gui = BoardKit.screen(top, 1000, math.round(1000 * 0.86 / (width + 0.2)), 0.2)
		view.sign = text(
			gui,
			if ancient then OLD_RACK else RACKS[ctx.random:NextInteger(1, #RACKS)],
			0.3,
			0,
			0.4,
			0.94,
			40,
			C.white
		)
		UIKit.box(gui, 28, 26, 26, 26, C.red, { c = true, r = 4 })
		text(gui, "BACK SIDE", 0.05, 0, 0.3, 0.94, 24, C.steel, { TextXAlignment = Enum.TextXAlignment.Left })
		text(
			gui,
			string.format("%d x 10 Gbit/s", #rack.wires),
			0.66,
			0,
			0.31,
			0.94,
			24,
			C.steel,
			{ TextXAlignment = Enum.TextXAlignment.Right }
		)
	end
	-- ducts: a tile for each cell, a peg on each crossing
	for cell = 1, rack.cols * rack.rows do
		local at = middle(view, cell)
		local color = if ancient then C.oldTile else C.tile
		view.tiles[cell] =
			part("Cell" .. cell, unit - 0.09, unit - 0.09, 0.16, at.X, at.Y, -0.36, { Color = color })
		view.shown[cell] = color
	end
	for col = 0, rack.cols do
		for row = 0, rack.rows do
			local x, y = (col - rack.cols / 2) * unit, MIDDLE_Y + (rack.rows / 2 - row) * unit
			local thick = unit * 0.16
			BoardKit.part(
				board,
				"Peg",
				Vector3.new(0.42, thick, thick),
				CFrame.new(x, y, -0.2) * FACING,
				{ Color = C.steelDark, Shape = CYLINDER, Material = METAL }
			)
			BoardKit.part(
				board,
				"Cap",
				Vector3.new(0.1, thick * 1.3, thick * 1.3),
				CFrame.new(x, y, 0.02) * FACING,
				{ Color = C.peg, Shape = CYLINDER }
			)
		end
	end
	for _, thing in rack.things do
		local at = (middle(view, thing.cells[1]) + middle(view, thing.cells[#thing.cells])) / 2
		if thing.kind == "fan" then
			addFan(view, thing, at)
		elseif thing.kind == "power" then
			addPower(view, thing, at)
		else
			addOld(view, thing, ctx.random)
		end
	end
	local tunnel = rack.tunnel
	if tunnel then
		for _, cell in tunnel do
			local at = middle(view, cell)
			local function ring(
				name: string,
				size: number,
				deep: number,
				z: number,
				props: { [string]: any }
			): BasePart
				props.Shape = CYLINDER
				return BoardKit.part(
					board,
					name,
					Vector3.new(deep, unit * size, unit * size),
					CFrame.new(at + Vector3.new(0, 0, z)) * FACING,
					props
				)
			end
			ring("Collar", 0.94, 0.3, -0.2, { Color = C.steel, Material = METAL })
			table.insert(view.mouths, ring("Mouth", 0.8, 0.3, -0.16, { Color = C.tunnel, Material = NEON }))
			ring("Hole", 0.66, 0.3, -0.12, { Color = C.black })
		end
		local a, b = middle(view, tunnel[1]), middle(view, tunnel[2])
		local count = math.round((b - a).Magnitude / unit * 3)
		for i = 1, count do
			local at = a:Lerp(b, i / (count + 1))
			view.trail[i] = part(
				"Trail",
				0.13,
				0.13,
				0.05,
				at.X,
				at.Y,
				-0.26,
				{ Color = C.tunnel, Material = NEON, Transparency = 0.6 }
			)
		end
	end
	local move = rack.move
	if move then
		local spare = BoardKit.prop(board, "Spare")
		local plate = spare.add(
			"Plate",
			Vector3.new(unit * 0.86, unit * 0.86, 0.2),
			CFrame.new(0, 0, -0.16),
			{ Color = C.steel, Material = METAL }
		)
		local gui = BoardKit.screen(plate, 200, 200, 0.8)
		for _, corner in { { 26, 26 }, { 174, 26 }, { 26, 174 }, { 174, 174 } } do
			UIKit.box(gui, corner[1], corner[2], 26, 26, C.steelDark, { c = true, rr = 0.5 })
			UIKit.box(gui, corner[1], corner[2], 18, 5, C.black, { c = true, rot = 40 })
		end
		text(gui, "SPARE", 0, 0.3, 1, 0.4, 44, C.ink)
		spare.pose(CFrame.new(middle(view, move.to)))
		view.spare = spare
	end
	for i, wire in rack.wires do
		addPort(view, i, "a", wire.a)
		addPort(view, i, "b", wire.b)
		local way = {}
		for _, cell in wire.solution do
			table.insert(way, tostring(cell))
		end
		view.ports[i .. "a"].prop.model:SetAttribute("Way", table.concat(way, ","))
		local color = WIRES[i]
		local plugs = {}
		for k = 1, 2 do
			local plug = BoardKit.prop(board, "Plug")
			if i % 2 == 1 then
				plug.add(
					"Clear",
					Vector3.new(unit * 0.2, unit * 0.27, unit * 0.2),
					CFrame.new(unit * 0.13, 0, 0),
					{ Color = C.white, Transparency = 0.25 }
				)
				plug.add(
					"Pins",
					Vector3.new(unit * 0.1, unit * 0.2, unit * 0.04),
					CFrame.new(unit * 0.17, 0, unit * 0.1),
					{ Color = C.gold, Material = METAL }
				)
			else
				-- fibre: two white pins
				for side = -1, 1, 2 do
					plug.add(
						"Pin" .. side,
						Vector3.new(unit * 0.22, unit * 0.09, unit * 0.09),
						CFrame.new(unit * 0.13, side * unit * 0.09, 0),
						{ Color = C.white, Shape = CYLINDER }
					)
				end
			end
			plug.add(
				"Body",
				Vector3.new(unit * 0.24, unit * 0.36, unit * 0.3),
				CFrame.new(-unit * 0.08, 0, 0),
				{ Color = color:Lerp(C.black, 0.12) }
			)
			plug.add(
				"Clip",
				Vector3.new(unit * 0.26, unit * 0.1, unit * 0.06),
				CFrame.new(-unit * 0.04, 0, unit * 0.17),
				{ Color = color:Lerp(C.white, 0.35) }
			)
			plug.model.Parent = nil
			plugs[k] = plug
		end
		view.cables[i] = {
			color = color,
			bits = {},
			used = 0,
			points = {},
			gaps = {},
			plugs = plugs,
			size = { BoardKit.spring(1, 320, 14), BoardKit.spring(1, 320, 14) },
			dots = {},
			shake = BoardKit.spring(0, 150, 7),
			bright = BoardKit.spring(0, 120, 16),
			awake = true,
			pulse = 1,
			phase = i * 1.3,
		}
	end
	folder:SetAttribute("Open", false)
	return view
end

-- Cables --------------------------------------------------------------------------------------

local function bend(points: { Vector3 }, a: Vector3, b: Vector3, c: Vector3)
	for k = if #points == 0 then 0 else 1, PIECES do
		local t = k / PIECES
		table.insert(points, a:Lerp(b, t):Lerp(b:Lerp(c, t), t))
	end
end

-- The middle line through all cells of the cable. `tip` = where the loose end looks to.
local function trace(view: View, cable: Cable, wire: Logic.Wire, tip: Vector3)
	local up = Vector3.new(0, 0, CABLE_Z)
	local points: { Vector3 } = {}
	local path = wire.path
	table.clear(cable.gaps)
	for i, cell in path do
		local here = middle(view, cell) + up
		local before, after = path[i - 1], path[i + 1]
		local twin = Logic.twin(view.rack, cell)
		local from = if before and before ~= twin then (middle(view, before) + up + here) / 2 else nil
		local to = if after and after ~= twin then (middle(view, after) + up + here) / 2 else nil
		local deep = here - Vector3.new(0, 0, 0.75)
		if from and to then
			bend(points, from, here, to)
		elseif from then
			bend(points, from, here, if after then deep elseif wire.done then here else here + tip)
		elseif before then
			cable.gaps[#points + 1] = true
			table.insert(points, deep)
			bend(points, deep, here, to or here + tip)
		else
			bend(points, here, here:Lerp(to or here + tip, 0.5), to or here + tip)
		end
	end
	cable.points = points
end

local function along(cable: Cable, share: number): (Vector3, boolean)
	local points = cable.points
	local at = 1 + share * (#points - 1)
	local i = math.clamp(math.floor(at), 1, #points - 1)
	return points[i]:Lerp(points[i + 1], at - i), cable.gaps[i + 1] ~= true
end

local function direction(from: Vector3, to: Vector3): CFrame
	local way = to - from
	return CFrame.Angles(0, 0, if way.Magnitude < 1e-3 then 0 else math.atan2(way.Y, way.X))
end

local function drawCable(view: View, index: number, tip: Vector3, held: boolean, clock: number, calm: boolean)
	local cable, wire = view.cables[index], view.rack.wires[index]
	trace(view, cable, wire, tip)
	local points = cable.points
	local thick = view.unit * 0.29
	local total = #points
	-- slack: a slow wave, and a quick one right after something happened
	local moved: { Vector3 } = table.create(total) :: any
	for i, p in points do
		local a, b = points[math.max(i - 1, 1)], points[math.min(i + 1, total)]
		local way = b - a
		local s = (i - 1) / PIECES
		local fade = math.clamp(math.min(s, (total - 1) / PIECES - s) * 0.8, 0, 1)
		if cable.gaps[i] or cable.gaps[i + 1] then
			fade = 0
		end
		local swing = 0.045 * math.sin(s * 2.3 + cable.phase)
		if not calm then
			swing += cable.shake.value * 0.13 * math.sin(s * 3.1 + clock * 24)
		end
		local normal = if way.Magnitude < 1e-3
			then Vector3.zero
			else Vector3.new(-way.Y, way.X, 0) / way.Magnitude
		moved[i] = p
			+ normal * (swing * fade * view.unit)
			+ Vector3.new(0, -math.abs(normal.Y) * fade * 0.05, 0)
	end
	cable.points = moved
	local used = 0
	for i = 1, total - 1 do
		if cable.gaps[i + 1] then
			continue
		end
		used += 1
		local bit = cable.bits[used]
		if not bit then
			bit = BoardKit.part(
				view.board,
				"Cable" .. index,
				Vector3.one,
				CFrame.new(),
				{ Shape = CYLINDER, Color = cable.color }
			)
			cable.bits[used] = bit
		end
		bit.Transparency = 0
		stretch(view.board, bit, moved[i], moved[i + 1], thick)
	end
	for i = used + 1, cable.used do
		cable.bits[i].Transparency = 1
	end
	cable.used = used
	for k, plug in cable.plugs do
		local visible = total > 1 and (k == 1 or #wire.path > 1 or held)
		plug.model.Parent = if visible then view.board.folder else nil
		if visible then
			local a = if k == 1 then moved[1] else moved[total]
			local b = if k == 1 then moved[2] else moved[total - 1]
			plug.pose(CFrame.new(a) * direction(b, a), math.max(cable.size[k].value, 0.05))
		end
	end
end

-- Doors ---------------------------------------------------------------------------------------

local function buildDoor(board: BoardKit.Board, view: View, side: number, random: Random): Door
	local prop = BoardKit.prop(board, if side < 0 then "DoorLeft" else "DoorRight")
	local w, h = view.width / 2 - 0.04, view.height + 0.3
	local ancient = view.rack.level == 3
	local frame = { Color = if ancient then C.oldFrame else C.frame, Material = METAL }
	local mid = -side * w / 2 -- closed: from the hinge towards the middle
	prop.add(
		"Pane",
		Vector3.new(w - 0.5, h - 0.5, 0.08),
		CFrame.new(mid, 0, 0),
		{ Color = C.back, Transparency = 0.3 }
	)
	prop.add("Up", Vector3.new(w, 0.34, 0.24), CFrame.new(mid, h / 2 - 0.17, 0), frame)
	prop.add("Down", Vector3.new(w, 0.34, 0.24), CFrame.new(mid, -h / 2 + 0.17, 0), frame)
	prop.add("Hinge", Vector3.new(0.34, h, 0.24), CFrame.new(-side * 0.17, 0, 0), frame)
	prop.add("Inner", Vector3.new(0.34, h, 0.24), CFrame.new(-side * (w - 0.17), 0, 0), frame)
	for i = 1, 5 do
		prop.add(
			"Rib",
			Vector3.new(w - 0.5, 0.05, 0.14),
			CFrame.new(mid, (i / 6 - 0.5) * h, 0),
			{ Color = C.steelDark, Material = METAL }
		)
	end
	prop.add("Grip", Vector3.new(0.16, 1.7, 0.2), CFrame.new(-side * (w - 0.2), 0, 0.24), { Color = C.red })
	-- the lights of the machines shine through the door
	local glass = prop.add(
		"Lights",
		Vector3.new(w - 0.6, h - 0.7, 0.02),
		CFrame.new(mid, 0, 0.07),
		{ Transparency = 1 }
	)
	local pixels = Vector2.new(60 * (w - 0.6), 60 * (h - 0.7))
	local gui = BoardKit.screen(glass, math.round(pixels.X), math.round(pixels.Y))
	local dots = {}
	local cols, rows = math.round(w * 1.15), math.round(h * 1.05)
	for col = 1, cols do
		for row = 1, rows do
			local x, y = (col - 0.5) / cols * pixels.X, (row - 0.5) / rows * pixels.Y
			local wide = random:NextNumber() < 0.3
			local dot =
				UIKit.box(gui, x, y, if wide then 26 else 13, 13, C.amber, { c = true, rr = 0.5, t = 0.65 })
			table.insert(dots, {
				frame = dot,
				x = side * (w - (col - 0.5) / cols * w) * side * side,
				y = (0.5 - (row - 0.5) / rows) * h,
			})
			if side > 0 then
				dots[#dots].x = (col - 0.5) / cols * w
			else
				dots[#dots].x = -w + (col - 0.5) / cols * w
			end
		end
	end
	-- inside of the door: the plan on the left, a word from the goblin on the right
	local lines: { [number]: TextLabel } = {}
	local paperW, paperH = math.min(w - 1.4, 4.6), 6
	local paper = prop.add(
		"Paper",
		Vector3.new(paperW, paperH, 0.03),
		CFrame.new(-side * (paperW / 2 + 0.6), 0.2, -0.16),
		{ Color = C.paper }
	)
	local sheet = BoardKit.screen(paper, 400, math.round(400 * paperH / paperW), 0.5)
	sheet.Face = Enum.NormalId.Front
	local tall = 400 * paperH / paperW
	UIKit.box(sheet, 0, 0, 400, 14, C.red)
	if side < 0 then
		text(sheet, "CABLE PLAN", 0, 0.05, 1, 0.12, 52, C.ink)
		local count = #view.rack.wires
		for i = 1, count do
			local y = tall * (0.2 + 0.74 * (i - 0.5) / count)
			UIKit.box(sheet, 70, y, 62, 62, WIRES[i], { c = true, rr = 0.5, stroke = C.ink, sw = 3 })
			text(sheet, tostring(i), 0, 0, 0, 0, 44, if i == 3 or i == 6 then C.ink else C.white, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(70, y - 2),
				Size = UDim2.fromOffset(60, 60),
			})
			UIKit.box(sheet, 128, y + 20, 160, 4, C.steel)
			lines[i] = text(sheet, "", 0, 0, 0, 0, 44, hex("#118A49"), {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(300, y),
				Size = UDim2.fromOffset(90, 60),
			})
		end
	else
		text(sheet, "NO\nSPAGHETTI", 0, 0.12, 1, 0.34, 68, C.red)
		text(sheet, "(food is fine)", 0, 0.46, 1, 0.1, 40, C.ink)
		-- his signature: a face with ears
		local x, y = 200, tall * 0.74
		for i = -1, 1, 2 do
			UIKit.box(sheet, x + i * 92, y - 12, 96, 34, C.skin, { c = true, r = 16, rot = i * -18 })
		end
		UIKit.box(sheet, x, y, 134, 122, C.skin, { c = true, rr = 0.5 })
		for i = -1, 1, 2 do
			UIKit.box(sheet, x + i * 28, y - 8, 30, 34, C.gold, { c = true, rr = 0.5 })
			UIKit.box(sheet, x + i * 26, y - 5, 12, 16, C.ink, { c = true, rr = 0.5 })
		end
		UIKit.box(sheet, x, y + 32, 52, 8, C.ink, { c = true, r = 4 })
	end
	return { prop = prop, paper = paper, side = side, dots = dots, rows = lines }
end
local function poseDoor(view: View, door: Door, angle: number)
	local hinge = CFrame.new(door.side * (view.width / 2 + 0.1), MIDDLE_Y, 1.02)
	door.prop.pose(hinge * CFrame.Angles(0, door.side * angle, 0))
	-- the back of the paper would cover the lights
	local seen = angle > 0.7
	door.paper.Transparency = if seen then 0 else 1
	(door.paper:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui).Enabled = seen
end

-- The goblin looks up from below, only for important news.
local function buildGoblin(board: BoardKit.Board): BoardKit.Prop
	local prop = BoardKit.prop(board, "Goblin")
	local function ball(
		name: string,
		size: number,
		x: number,
		y: number,
		z: number,
		color: Color3,
		props: { [string]: any }?
	)
		local all: { [string]: any } = { Color = color, Shape = BALL }
		for key, value in props or {} do
			all[key] = value
		end
		prop.add(name, Vector3.one * size, CFrame.new(x, y, z), all)
	end
	ball("Head", 2, 0, 0, 0, C.skin)
	ball("Chin", 1.4, 0, -0.62, 0.2, C.skin)
	ball("Nose", 0.5, 0, -0.18, 1.02, C.skinDark)
	for i = -1, 1, 2 do
		ball("Eye", 0.56, i * 0.42, 0.22, 0.74, hex("#FFE98C"), { Material = NEON })
		ball("Pupil", 0.22, i * 0.4, 0.2, 0.96, C.black)
		prop.add(
			"Brow",
			Vector3.new(0.62, 0.14, 0.2),
			CFrame.new(i * 0.42, 0.6, 0.84) * CFrame.Angles(0, 0, i * 0.35),
			{ Color = C.skinDark }
		)
		prop.add(
			"Ear",
			Vector3.new(0.22, 0.62, 1.5),
			CFrame.new(i * 1.5, 0.32, -0.05)
				* CFrame.Angles(0, i * math.pi / 2, 0)
				* CFrame.Angles(0.28, 0, 0)
				* CFrame.Angles(math.pi, 0, 0),
			{ Class = "WedgePart", Color = C.skin }
		)
		ball("Hand", 0.7, i * 1.5, -1.5, 0.7, C.skin)
	end
	prop.add("Mouth", Vector3.new(0.7, 0.08, 0.1), CFrame.new(0, -0.72, 0.9), { Color = C.ink })
	prop.add("Tooth", Vector3.new(0.12, 0.18, 0.1), CFrame.new(0.2, -0.62, 0.93), { Color = C.white })
	prop.add("Cap", Vector3.new(1.5, 0.5, 1.5), CFrame.new(0, 0.95, -0.05), { Color = C.red })
	prop.add("Peak", Vector3.new(1.3, 0.12, 0.8), CFrame.new(0, 0.76, 0.9), { Color = C.red })
	prop.add("Body", Vector3.new(2.2, 1.8, 1), CFrame.new(0, -2.2, -0.2), { Color = C.ink })
	return prop
end

-- The game ------------------------------------------------------------------------------------

local function play(ctx: TaskCtx.Ctx)
	local info = Logic.levels[ctx.level]
	local gloves = ctx.tools.MSol == true
	local calm = ctx.reducedMotion
	local base = BoardKit.open(ctx, 5, 3.2, 1.95)
	ctx.camera(BoardKit.view(base, 0, 4.9), 0.6)
	local function rand(): number
		return ctx.random:NextNumber()
	end
	for i = -1, 1, 2 do
		local lamp =
			BoardKit.part(base, "Lamp", Vector3.one * 0.2, CFrame.new(i * 5.5, 4, 9), { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 22, 1.3, hex("#EAF2FF")
		light.Parent = lamp
	end

	local number = 0
	local all, before = 0, 0 -- cables of the whole round, of finished racks
	for _, count in info.colours do
		all += count
	end
	local view: View
	local rack: Logic.Rack
	local doors: { Door } = {}
	local doorAngle = BoardKit.spring(0, 70, 13)
	local open = false -- takes input
	local clock, sinceRack = 0, 0
	local held: number? = nil
	local hover: number? = nil -- cell
	local lastHit = Vector2.zero
	local tip = Vector3.zero
	local praised: { [string]: boolean } = {}
	local falling: { Falling } = {}
	local oldTouched = false
	local touched = false -- the player has understood how it works
	local straps: { { prop: BoardKit.Prop, at: CFrame, size: BoardKit.Spring } } = {}
	local wave: number? = nil -- seconds of the green wave
	local slide: { port: Port, points: { Vector3 }, time: number }? = nil
	local goblin: BoardKit.Prop? = nil
	local goblinY = BoardKit.spring(-5, 110, 13)
	local goblinNod = 0
	local goblinX = 0
	local hintDot: BasePart? = nil

	local function setOpen(on: boolean)
		open = on
		view.board.folder:SetAttribute("Open", on)
	end
	local function spark(at: Vector3, how: any)
		local p = BoardKit.toStage(ctx, base, at)
		UIKit.burst(ctx.stage, p.X, p.Y, how)
	end
	local function report()
		local done = Logic.count(rack)
		ctx.progress(math.min((before + done) / all, 1))
		local left = #rack.wires - done
		if left == 1 then
			ctx.status(TEXT.last)
		elseif left > 1 then
			ctx.status(string.format(TEXT.left, left))
		end
	end
	local function refresh(index: number)
		local cable, wire = view.cables[index], rack.wires[index]
		cable.awake = true
		cable.bright.goal = if wire.done then 1 else 0
		if not wire.done then
			for _, dot in cable.dots do
				dot.Transparency = 1
			end
		end
		local left = doors[1]
		if left and left.rows[index] then
			left.rows[index].Text = if wire.done then "OK" else ""
		end
		for _, letter in { "a", "b" } do
			local port = view.ports[index .. letter]
			port.led.Color = if wire.done then C.green else C.amber
			port.prop.model:SetAttribute("Done", wire.done)
			local light = port.led:FindFirstChildOfClass("PointLight")
			if wire.done and not light then
				local new = Instance.new("PointLight")
				new.Color, new.Range, new.Brightness = C.green, 4, 1.4
				new.Parent = port.led
			elseif light and not wire.done then
				light:Destroy()
			end
		end
	end
	-- the pieces of a pulled cable drop out of the picture
	local function drop(index: number)
		local cable = view.cables[index]
		for i = 1, cable.used do
			local bit = cable.bits[i]
			bit.Transparency = 1
			if not calm and i % 2 == 0 and #falling < 60 then
				local part = bit:Clone()
				part.Transparency = 0
				part.Parent = view.board.folder
				table.insert(falling, {
					part = part,
					speed = Vector3.new(math.random() * 6 - 3, 2 + math.random() * 3, 3 + math.random() * 3),
					spin = Vector3.new(math.random() * 8 - 4, math.random() * 8 - 4, math.random() * 8 - 4),
					life = 0.8,
				})
			end
		end
		cable.used = 0
		for _, plug in cable.plugs do
			plug.model.Parent = nil
		end
		view.board.folder:SetAttribute(
			"Pulled",
			((view.board.folder:GetAttribute("Pulled") or 0) :: number) + 1
		)
		refresh(index)
	end

	local finale: () -> ()
	local function letGo()
		held = nil
		tip = Vector3.zero
	end

	-- the goblin ------------------------------------------------------------------------------
	local function callGoblin(seconds: number, nod: boolean)
		local him = goblin or buildGoblin(base)
		goblin = him
		goblinX = (view.width / 2 - 0.6) * (if rand() < 0.5 then -1 else 1)
		goblinY.goal = -5.2
		if nod then
			ctx.after(0.55, function()
				goblinNod = 1.2
			end)
		end
		ctx.after(seconds, function()
			goblinY.goal = -10.5
		end)
	end
	local changePlan: () -> ()
	changePlan = function()
		local move = rack.move
		if not move or move.done or not open then
			return
		end
		if held then
			ctx.after(0.3, changePlan) -- never out of the hand
			return
		end
		setOpen(false)
		Bus.fire("Sound", "phone")
		callGoblin(2, false)
		ctx.status(string.format(TEXT.plan, move.wire))
		local spare = view.spare
		ctx.after(0.7, function()
			local index = move.wire
			local wire = rack.wires[index]
			local letter = if wire.a == move.from then "a" else "b"
			local port = view.ports[index .. letter]
			Logic.shift(rack)
			if #wire.path == 0 then
				drop(index)
			end
			view.cables[index].shake.value = 1
			refresh(index)
			local points: { Vector3 } = {}
			for _, cell in move.along do
				table.insert(points, middle(view, cell))
			end
			slide = { port = port, points = points, time = 0 }
			port.cell = move.to
			port.prop.model:SetAttribute("Cell", move.to)
			if spare then
				spare.model:Destroy()
				view.spare = nil
			end
			Bus.fire("Sound", "swoosh")
			spark(
				points[#points],
				{ count = 14, speed = 260, life = 0.5, size = 7, colors = { C.steel, C.white } }
			)
		end)
		ctx.after(1.75, function()
			Bus.fire("Sound", "plug")
			view.board.folder:SetAttribute("Moved", true)
			setOpen(true)
			ctx.status(string.format(TEXT.replan, move.wire))
			report()
			ctx.status(string.format(TEXT.replan, move.wire))
		end)
	end

	local function connected(index: number)
		local wire = rack.wires[index]
		local cable = view.cables[index]
		letGo()
		touched = true
		cable.shake.value = 1
		cable.pulse = 0
		cable.size[2].value = 1.5
		refresh(index)
		Bus.fire("Sound", "plug")
		local key = number .. ":" .. index
		if praised[key] then
			Bus.fire("Sound", "beep")
		else
			praised[key] = true
			ctx.good(if rand() < 0.5 then pick(ctx, TEXT.good) else nil)
		end
		for _, letter in { "a", "b" } do
			local port = view.ports[index .. letter]
			port.size.value = 1.22
			spark(
				port.at + Vector3.new(0, 0, 0.5),
				{ count = 9, speed = 230, life = 0.45, size = 7, colors = { cable.color, C.green, C.white } }
			)
		end
		report()
		if Logic.finished(rack) then
			setOpen(false)
			finale()
			return
		end
		local move = rack.move
		if
			move
			and not move.done
			and (Logic.count(rack) >= math.floor(#rack.wires / 2) or wire.done and index == move.wire)
		then
			ctx.after(0.6, changePlan)
		end
	end
	local function handle(index: number, step: Logic.Step)
		for _, other in step.popped do
			drop(other)
			Bus.fire("Sound", "door")
			report()
		end
		if step.moved then
			view.cables[index].awake = true
			if step.tunnel then
				Bus.fire("Sound", "beep")
				spark(
					middle(view, rack.wires[index].path[#rack.wires[index].path]),
					{ count = 10, speed = 220, life = 0.4, size = 6, colors = { C.tunnel, C.white } }
				)
			else
				Bus.fire("Sound", "step")
			end
		end
		if step.done then
			connected(index)
		end
	end

	local function over(z: number): (number?, Vector2)
		local at = base.hit(z)
		local u = view.unit
		local x = at.X / u + rack.cols / 2 + 1
		local y = (MIDDLE_Y - at.Y) / u + rack.rows / 2 + 1
		-- a bit outside still counts for the edge
		if x < 0.5 or y < 0.5 or x > rack.cols + 1.5 or y > rack.rows + 1.5 then
			return nil, at
		end
		return Logic.cell(
			rack,
			math.clamp(math.floor(x), 1, rack.cols),
			math.clamp(math.floor(y), 1, rack.rows)
		),
			at
	end
	local function cellAt(point: Vector2): number?
		local u = view.unit
		return Logic.cell(
			rack,
			math.clamp(math.floor(point.X / u + rack.cols / 2 + 1), 1, rack.cols),
			math.clamp(math.floor((MIDDLE_Y - point.Y) / u + rack.rows / 2 + 1), 1, rack.rows)
		)
	end

	local function pull()
		if not open then
			return
		end
		local index = held or (if hover then Logic.wireAt(rack, hover) or Logic.portAt(rack, hover) else nil)
		if index and Logic.pull(rack, index) then
			letGo()
			drop(index)
			Bus.fire("Sound", "door")
			report()
		end
	end
	local function press()
		if not open or held then
			return
		end
		local cell, at = over(CABLE_Z)
		if not cell then
			return
		end
		if view.old[cell] then
			local tag = view.old[cell]
			spark(
				middle(view, cell) + Vector3.new(0, 0, 0.6),
				{ count = 12, speed = 120, life = 0.8, size = 9, gravity = 60, colors = { C.old, C.oldDark } }
			)
			if oldTouched then
				ctx.mistake(TEXT.oldAgain)
			else
				oldTouched = true
				Bus.fire("Sound", "buzz")
				ctx.status(TEXT.oldFirst)
			end
			tag.Color = hex("#FFC9C9")
			UIKit.tween(tag, 0.6, { Color = C.paper })
			return
		end
		if rack.blocked[cell] then
			Bus.fire("Sound", "locked")
			local said = TEXT.spare
			for _, thing in rack.things do
				if table.find(thing.cells, cell) then
					said = (TEXT.block :: any)[thing.kind]
				end
			end
			ctx.status(said)
			return
		end
		local wasDone = Logic.wireAt(rack, cell)
		local index = Logic.grab(rack, cell)
		if index then
			held = index
			lastHit = at
			tip = Vector3.zero
			view.cables[index].shake.value = 0.35
			if wasDone then
				report()
			end
			refresh(index)
			Bus.fire("Sound", "click")
			local port = Logic.portAt(rack, cell)
			if port then
				view.cables[index].size[1].value = 1.4
			end
		end
	end
	local function release()
		local index = held
		if not index then
			return
		end
		local cell = over(CABLE_Z)
		local answer, step = Logic.release(rack, index, cell, gloves)
		letGo()
		view.cables[index].shake.value = 0.4
		refresh(index)
		if #rack.wires[index].path == 0 then
			drop(index)
		end
		if step then
			handle(index, step)
		elseif answer == "wrong" and cell then
			local port = Logic.portAt(rack, cell) :: number
			for _, letter in { "a", "b" } do
				local p = view.ports[port .. letter]
				if p.cell == cell then
					p.size.value = 0.8
					p.led.Color = C.red
					ctx.after(0.7, function()
						if not rack.wires[port].done then
							p.led.Color = C.amber
						end
					end)
				end
			end
			ctx.mistake(string.format(TEXT.wrong, port, index))
		else
			Bus.fire("Sound", "step")
		end
	end

	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			press()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			pull()
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			release()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		local index = held
		if index then
			letGo()
			Logic.release(rack, index, nil, false)
			refresh(index)
			if #rack.wires[index].path == 0 then
				drop(index)
			end
		end
	end)
	ctx.key(Enum.KeyCode.R, pull)

	local function newRack()
		number += 1
		if view then
			before += #rack.wires
			view.board.folder:Destroy()
			for _, door in doors do
				door.prop.model:Destroy()
			end
			for _, strap in straps do
				strap.prop.model:Destroy()
			end
		end
		table.clear(straps)
		table.clear(falling)
		wave = nil
		rack = Logic.deal(ctx.level, number, rand)
		view = build(ctx, base, rack, number)
		doors = { buildDoor(base, view, -1, ctx.random), buildDoor(base, view, 1, ctx.random) }
		sinceRack = 0
		for i in rack.wires do
			refresh(i)
		end
		for _, door in doors do
			poseDoor(view, door, doorAngle.value)
		end
	end

	-- one frame of everything that lives ------------------------------------------------------
	local function dragTo(index: number)
		local cell, at = over(CABLE_Z)
		local way = at - lastHit
		local count = math.clamp(math.ceil(way.Magnitude / view.unit * 4), 1, 60)
		for i = 1, count do
			local passed = if i == count then cell else cellAt(lastHit + way * (i / count))
			if passed and held == index then
				local step = Logic.drag(rack, index, passed)
				if step.moved or #step.popped > 0 then
					handle(index, step)
				end
			end
		end
		lastHit = at
		if held == index then
			local path = rack.wires[index].path
			local here = middle(view, path[#path])
			local to = Vector3.new(at.X - here.X, at.Y - here.Y, 0)
			local far = view.unit * 0.42
			if rack.flying then
				to = Vector3.zero
			elseif to.Magnitude > far then
				to = to.Unit * far
			end
			tip = tip:Lerp(to + Vector3.new(0, 0, 0.32), if calm then 1 else 0.45)
			view.cables[index].awake = true
		end
	end
	local function paint(delta: number)
		local blend = math.min(delta * 14, 1)
		local ground = if ctx.level == 3 then C.oldTile else C.tile
		for cell, tile in view.tiles do
			if view.old[cell] then
				continue
			end
			local owner = Logic.wireAt(rack, cell)
			local color = ground
			if owner then
				color = ground:Lerp(WIRES[owner], if owner == held then 0.42 else 0.26)
			end
			local mine = held
			if cell == hover and open and not rack.blocked[cell] then
				color = if mine then color:Lerp(WIRES[mine], 0.4) else color:Lerp(C.tileHot, 0.75)
			end
			local now = view.shown[cell]
			if now ~= color then
				local new = now:Lerp(color, blend)
				if
					math.abs(new.R - color.R) + math.abs(new.G - color.G) + math.abs(new.B - color.B) < 0.01
				then
					new = color
				end
				view.shown[cell] = new
				tile.Color = new
			end
		end
	end
	local function tick(delta: number)
		clock += delta
		sinceRack += delta
		hover = if open then (over(CABLE_Z)) else nil
		if held then
			dragTo(held)
		end
		paint(delta)
		local hoverPort = if hover and not held then Logic.portAt(rack, hover) else nil
		for _, port in view.ports do
			local wire = rack.wires[port.wire]
			local target = held == port.wire and port.cell == Logic.goal(rack, port.wire)
			local hot = target or hoverPort == port.wire
			port.size.goal = if hoverPort and hover == port.cell then 1.1 elseif target then 1.06 else 1
			local wasAt = port.size.value
			BoardKit.step(port.size, delta)
			if calm then
				BoardKit.set(port.size, port.size.goal)
			end
			local beat = 0.5 + 0.5 * math.sin(clock * 8)
			port.glow.Transparency = if hot then 0.1 + 0.5 * beat elseif wire.done then 0.35 else 1
			local gliding = slide
			if gliding and gliding.port == port then
				gliding.time += delta
				local t = math.clamp(gliding.time / 0.85, 0, 1)
				t = t * t * (3 - 2 * t)
				local points = gliding.points
				local s = t * (#points - 1)
				local i = math.clamp(math.floor(s) + 1, 1, #points - 1)
				port.at = points[i]:Lerp(points[i + 1], s - i + 1)
					+ Vector3.new(0, 0, math.sin(t * math.pi) * 1.3)
				port.prop.pose(CFrame.new(port.at), port.size.value)
				if t >= 1 then
					slide = nil
				end
			elseif math.abs(wasAt - port.size.value) > 1e-4 then
				port.prop.pose(CFrame.new(port.at), port.size.value)
			end
		end
		for i, cable in view.cables do
			local wire = rack.wires[i]
			BoardKit.step(cable.shake, delta)
			BoardKit.step(cable.size[1], delta)
			BoardKit.step(cable.size[2], delta)
			local restless = math.abs(cable.shake.value) > 0.01
				or math.abs(cable.size[1].value - 1) > 0.005
				or math.abs(cable.size[2].value - 1) > 0.005
			if #wire.path > 0 and (cable.awake or restless) then
				drawCable(view, i, if held == i then tip else Vector3.zero, held == i, clock, calm)
			end
			cable.awake = false
			-- light runs through a new cable, then data dots forever
			if math.abs(cable.bright.goal - cable.bright.value) > 0.004 or cable.pulse < 1 then
				BoardKit.step(cable.bright, delta)
				cable.pulse = math.min(cable.pulse + delta / 0.55, 1)
				local lit = cable.color:Lerp(C.white, 0.1 * math.clamp(cable.bright.value, 0, 1))
				for k = 1, cable.used do
					local near = 1 - math.abs(k / cable.used - cable.pulse * 1.2) * 5
					local neon = cable.pulse < 1 and near > 0
					cable.bits[k].Material = if neon then NEON else Enum.Material.SmoothPlastic
					cable.bits[k].Color = if neon then lit:Lerp(C.white, near * 0.8) else lit
				end
			end
			if wire.done and #cable.points > 2 then
				local count = math.max(math.round(#wire.path / 2), 2)
				for k = 1, count do
					local dot = cable.dots[k]
					if not dot then
						dot =
							BoardKit.part(view.board, "Data", Vector3.one * view.unit * 0.33, CFrame.new(), {
								Shape = BALL,
								Material = NEON,
								Color = if i == 6 then hex("#8CF5C0") else cable.color:Lerp(C.white, 0.72),
							})
						cable.dots[k] = dot
					end
					local share = ((if calm then 0 else clock * 1.9 / #wire.path) + k / count) % 1
					local at, solid = along(cable, share)
					dot.CFrame = view.board.at * CFrame.new(at)
					dot.Transparency = if solid and share > 0.04 and share < 0.96 then 0 else 1
				end
			end
		end
		for i = #falling, 1, -1 do
			local f = falling[i]
			f.life -= delta
			f.speed -= Vector3.new(0, 55 * delta, 0)
			if f.life <= 0 then
				f.part:Destroy()
				table.remove(falling, i)
			else
				local move = base.at:VectorToWorldSpace(f.speed * delta)
				f.part.CFrame = (f.part.CFrame + move)
					* CFrame.Angles(f.spin.X * delta, f.spin.Y * delta, f.spin.Z * delta)
				f.part.Transparency = math.clamp(1 - f.life / 0.4, 0, 1)
			end
		end
		for _, fan in view.fans do
			fan.prop.pose(CFrame.new(fan.at) * CFrame.Angles(0, 0, -(if calm then 0 else clock * fan.speed)))
		end
		for i, dot in view.trail do
			local near = (i / #view.trail * 2 - clock * 0.9) % 1
			dot.Transparency = 0.25 + 0.6 * near
		end
		for _, mouth in view.mouths do
			mouth.Color = C.tunnel:Lerp(if held then C.white else C.black, 0.25 + 0.2 * math.sin(clock * 4))
		end
		for _, strap in straps do
			if math.abs(strap.size.value - 1) > 0.002 or strap.size.speed ~= 0 then
				BoardKit.step(strap.size, delta)
				strap.prop.pose(strap.at, math.max(strap.size.value, 0.05))
			end
		end
		if math.abs(doorAngle.value - doorAngle.goal) > 0.0005 or math.abs(doorAngle.speed) > 0.001 then
			if calm then
				BoardKit.set(doorAngle, doorAngle.goal)
			end
			BoardKit.step(doorAngle, delta)
			if doorAngle.value < 0 then
				doorAngle.value, doorAngle.speed = 0, -doorAngle.speed * 0.25
			end
			for _, door in doors do
				poseDoor(view, door, doorAngle.value)
			end
		end
		if wave then
			wave += delta
			local front = wave * 17
			for _, led in view.leds do
				local d = front - Vector2.new(led.x, led.y).Magnitude
				if d > 0 then
					led.part.Color = C.green
				end
			end
			for _, door in doors do
				for _, dot in door.dots do
					local d = front - math.sqrt(dot.x * dot.x + dot.y * dot.y)
					if d > 0 then
						local flash = math.clamp(1 - d / 5, 0, 1)
						dot.frame.BackgroundColor3 = C.green:Lerp(C.white, flash)
						dot.frame.BackgroundTransparency = if flash > 0
							then 0
							else 0.25 + 0.2 * math.sin(clock * 3 + dot.x * 5 + dot.y * 3)
					end
				end
			end
		end
		local him = goblin
		if him then
			if calm then
				BoardKit.set(goblinY, goblinY.goal)
			end
			BoardKit.step(goblinY, delta)
			goblinNod = math.max(goblinNod - delta, 0)
			local nod = if goblinNod > 0 then math.sin(goblinNod / 1.2 * math.pi * 4) * 0.28 else 0
			him.pose(
				CFrame.new(goblinX, goblinY.value, 3.2)
					* CFrame.Angles(
						math.abs(nod),
						-goblinX * 0.05,
						if calm then 0 else math.sin(clock * 5) * 0.05
					)
			)
		end
		-- nobody has drawn yet: a light shows the first way
		if ctx.level == 1 and number == 1 and not ctx.exam and open and not touched then
			local wire = rack.wires[1]
			if sinceRack > 3 and not held then
				local dot = hintDot
				if not dot then
					dot = BoardKit.part(
						view.board,
						"Hint",
						Vector3.one * 0.6,
						CFrame.new(),
						{ Shape = BALL, Material = NEON, Color = C.white }
					)
					hintDot = dot
				end
				local s = math.clamp((clock % 2.4) / 1.8, 0, 1) * (#wire.solution - 1)
				local i = math.clamp(math.floor(s) + 1, 1, #wire.solution - 1)
				local at = middle(view, wire.solution[i]):Lerp(middle(view, wire.solution[i + 1]), s - i + 1);
				(dot :: BasePart).CFrame = base.at * CFrame.new(at + Vector3.new(0, 0, 0.8));
				(dot :: BasePart).Transparency = 0.2
			elseif hintDot then
				hintDot.Transparency = 1
			end
		elseif hintDot then
			hintDot:Destroy()
			hintDot = nil
		end
		local move = rack.move
		if move and not move.done and open and not held and sinceRack > 40 then
			changePlan()
		end
	end

	-- the door opens on a new rack
	local function show()
		doorAngle.goal = OPEN[ctx.level]
		Bus.fire("Sound", "door")
		ctx.after(0.45, function()
			setOpen(true)
			if number > 1 then
				report()
			end
		end)
	end

	finale = function()
		local last = number == info.racks
		local full = Logic.free(rack) == 0
		if full then
			ctx.status(TEXT.full)
			callGoblin(2, true)
			Bus.fire("Sound", "coin")
		else
			ctx.status(if last then TEXT.online else TEXT.next)
		end
		local wait = if full then 1.5 else 0.5
		for i in rack.wires do
			ctx.after(wait + i * 0.11, function()
				-- velcro: around a straight piece in the middle of the cable
				local cable = view.cables[i]
				local at = 1 + math.floor(#cable.points / 2)
				while
					at < #cable.points - 2 and (cable.gaps[at] or cable.gaps[at + 1] or cable.gaps[at + 2])
				do
					at += 3 -- not inside the tunnel
				end
				local a, b = cable.points[math.max(at - 1, 1)], cable.points[math.min(at + 1, #cable.points)]
				local u = view.unit
				local prop = BoardKit.prop(base, "Strap")
				prop.add(
					"Band",
					Vector3.new(u * 0.2, u * 0.4, u * 0.38),
					CFrame.new(),
					{ Color = C.ink, Material = Enum.Material.Fabric }
				)
				prop.add(
					"Tab",
					Vector3.new(u * 0.2, u * 0.16, u * 0.06),
					CFrame.new(0, u * 0.24, u * 0.12),
					{ Color = C.red, Material = Enum.Material.Fabric }
				)
				local size = BoardKit.spring(if calm then 1 else 2.2, 340, 20)
				size.goal = 1
				local place = CFrame.new((a + b) / 2) * direction(a, b)
				prop.pose(place, size.value)
				table.insert(straps, { prop = prop, at = place, size = size })
				Bus.fire("Sound", "plug")
				spark(
					(a + b) / 2,
					{ count = 5, speed = 150, life = 0.3, size = 5, colors = { C.white, cable.color } }
				)
			end)
		end
		wait += #rack.wires * 0.11 + 0.35
		ctx.after(wait, function()
			doorAngle.goal = 0
			Bus.fire("Sound", "door")
		end)
		ctx.after(wait + 0.62, function()
			wave = 0
			Bus.fire("Sound", if last then "promotion" else "done")
			view.sign.TextColor3 = C.green
		end)
		if last then
			ctx.after(wait + 1, function()
				Bus.fire("Sound", "cheer")
				for side = -1, 1, 2 do
					spark(Vector3.new(side * view.width / 2, MIDDLE_Y - view.height / 2, 1), {
						count = 24,
						speed = 640,
						life = 1.2,
						size = 11,
						up = true,
						gravity = 700,
						colors = { C.green, C.white, C.red },
					})
				end
			end)
			ctx.after(wait + 2.1, ctx.finish)
		else
			ctx.after(wait + 1.5, function()
				newRack()
				show()
			end)
		end
	end

	newRack()
	ctx.every(tick)
	-- the lights go on behind the result card
	local rest = RunService.RenderStepped:Connect(function(delta: number)
		if not ctx.alive() and wave then
			tick(delta)
		end
	end)
	ctx.cleanup(function()
		rest:Disconnect()
	end)
	ctx.after(0.35, show)
	ctx.progress(0)
	ctx.status(if ctx.level == 3 then TEXT.start3 elseif ctx.level == 2 then TEXT.start2 else TEXT.start)
end

return { play = play } :: TaskCtx.Task
