--!strict
--[[
Panel Cutter: lead the laser along the lines of a steel sheet. Rules: shared/tasks/PanelCutterLogic.
The Board is a laser cutter that stands upright: sheet, gantry with the head, tray below, control panel on the right.
For the robot: folder "Board" has Phase ("film", "cut", "end") and Left; folders Contour1.. have Order, Hole, Open and
Mirror, their parts S1.. lie on the line (attribute Cut); part Axis<piece> is the mirror axis; Film is the pull tab.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("PanelCutterLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = "Hold the mouse button on a blue line and follow it. Start anywhere.",
	rich = "Holes first, then the outline: follow the numbers. The dark plate is thick, go slower there.",
	film = "Protective film! Take the red tab and pull it to the left.",
	filmFirst = "First the film. Nobody wants melted plastic.",
	peeled = "The best feeling in the whole building.",
	warm = "The sheet gets warm and bends. Go with the line.",
	mirror = "Maintenance mode: here the machine goes right when you go left.",
	nothing = "No line here. The laser stays off.",
	order = "Holes first. A piece that has fallen down holds still for nobody.",
	off = {
		"Off the line. That was a good sheet.",
		"The line was over there.",
		"Modern art. We needed a panel.",
	},
	burn = { "Burned. It smells like Monday.", "Too long in one place. Crispy.", "A burn mark. Keep moving." },
	fast = "TOO FAST",
	slow = "HOT!",
	wide = "BACK TO THE LINE",
	hole = "Hole %d is out.",
	left = "%d pieces to go.",
	last = "The last piece.",
	again = "There is still a bit of line left. Go over it once more.",
	twin = "The second leg is from yesterday. You have seen nothing.",
	finish = "%.1f mm on average. %s",
	record = " Best of the day!",
}
local hex = Color3.fromHex
local C = {
	frame = hex("#2B323B"),
	frameLight = hex("#4A5462"),
	bed = hex("#0F1216"),
	rib = hex("#1E242B"),
	sheet = hex("#AEB7C2"),
	thick = hex("#7E8896"),
	streak = hex("#BBC3CD"),
	line = hex("#1746C8"),
	lineOff = hex("#6E7E9E"),
	kerf = hex("#14171B"),
	edge = hex("#5B6470"),
	steel = hex("#C6CDD6"),
	white = hex("#FFFFFF"),
	ink = hex("#15181C"),
	red = hex("#E4003B"),
	green = hex("#3DD68C"),
	yellow = hex("#FFC83D"),
	orange = hex("#FF7A1F"),
	blue = hex("#4FA3F7"),
	film = hex("#3E9BFF"),
}
-- the paint at the end
local PAINT: { [string]: Color3 } = {
	Doorstop = hex("#FFC83D"),
	Arrow = hex("#E4003B"),
	House = hex("#D98E4B"),
	Star = hex("#FFD84D"),
	Tree = hex("#2FA866"),
	Crown = hex("#FFC83D"),
	Opener = hex("#E4003B"),
	Leberkaes = hex("#D9896A"),
	Sign = hex("#E4003B"),
	Cat = hex("#F0953F"),
	Mug = hex("#4FA3F7"),
	Gear = hex("#8A9099"),
	Cloud = hex("#DDEBFA"),
}
local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
local ROUND = Enum.PartType.Cylinder
local FACE = CFrame.Angles(0, math.pi / 2, 0)
local V = Vector3.new
local FRONT = 0.2 -- front of the sheet
local CAM_Y, CAM_FAR = 0.95, 4.85
local PANEL_X = 9.3
local TRAY_Y = -5.05
local GLOW = 1.7 -- seconds until a cut is cold

type Segment = {
	part: BasePart,
	a: number,
	b: number,
	long: number,
	state: "line" | "hot" | "cold",
	age: number,
}
type Line = {
	contour: Logic.Contour,
	piece: Logic.Piece,
	folder: Folder,
	segments: { Segment },
	number: { BasePart },
	numberX: number,
	numberY: number,
	gone: boolean,
	blocked: boolean?,
}
type Loose = {
	prop: BoardKit.Prop,
	m: BoardKit.Mover,
	piece: Logic.Piece,
	paint: { BasePart },
	rim: { BasePart },
}

local best: { [number]: number } = {} -- average of this session, per level

local function pick(ctx: TaskCtx.Ctx, list: { string }): string
	return list[ctx.random:NextInteger(1, #list)]
end
-- white hot to cold
local function heatColor(k: number): Color3
	if k < 0.15 then
		return hex("#FFFBE6"):Lerp(C.yellow, k / 0.15)
	elseif k < 0.45 then
		return C.yellow:Lerp(C.orange, (k - 0.15) / 0.3)
	elseif k < 0.75 then
		return C.orange:Lerp(hex("#C22312"), (k - 0.45) / 0.3)
	end
	return hex("#C22312"):Lerp(C.kerf, (k - 0.75) / 0.25)
end

local function play(ctx: TaskCtx.Ctx)
	local rules = Logic.levels[ctx.level]
	local still = ctx.reducedMotion
	local round = Logic.build(ctx.level, function()
		return ctx.random:NextNumber()
	end, ctx.tools.MSol == true)
	local board = BoardKit.open(ctx, 6, 3.4, 2)
	local folder = board.folder
	ctx.camera(BoardKit.view(board, CAM_Y, CAM_FAR), 0.6)

	local clock = 0
	local ending = false
	local left = #round.pieces
	local sheetW, sheetH = Logic.RIGHT - Logic.LEFT, Logic.TOP - Logic.BOTTOM
	local sheetX, sheetY = (Logic.RIGHT + Logic.LEFT) / 2, (Logic.TOP + Logic.BOTTOM) / 2

	local function part(name: string, size: Vector3, at: CFrame, props: { [string]: any }?): BasePart
		return BoardKit.part(board, name, size, at, props)
	end
	local function spark(x: number, y: number, z: number, how: any)
		local p = BoardKit.toStage(ctx, board, V(x, y, z))
		UIKit.burst(ctx.stage, p.X, p.Y, how)
	end
	local function label(
		gui: Instance,
		text: string,
		x: number,
		y: number,
		w: number,
		size: number,
		color: Color3,
		align: any?
	): TextLabel
		return UIKit.label({
			Text = text,
			bold = true,
			TextSize = size,
			TextColor3 = color,
			TextXAlignment = align or Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, size * 1.15),
			Parent = gui,
		})
	end

	-- The machine -----------------------------------------------------------------------------
	local lamps: { PointLight } = {}
	local tower: BasePart
	do
		local metal = { Color = C.frame, Material = METAL }
		part(
			"Bed",
			V(sheetW + 2.6, sheetH + 0.7, 0.2),
			CFrame.new(sheetX - 0.4, sheetY, -0.5),
			{ Color = C.bed }
		)
		for i = 0, 15 do
			part(
				"Rib",
				V(0.1, sheetH + 0.6, 0.3),
				CFrame.new(Logic.LEFT + 0.5 + i, sheetY, -0.3),
				{ Color = C.rib }
			)
		end
		part("RailTop", V(18.4, 0.5, 0.9), CFrame.new(-1.6, Logic.TOP + 0.42, 0), metal)
		part(
			"RailTopLine",
			V(18.4, 0.08, 0.06),
			CFrame.new(-1.6, Logic.TOP + 0.3, 0.48),
			{ Color = C.red, Material = NEON }
		)
		part("RailBottom", V(18.4, 0.36, 0.9), CFrame.new(-1.6, Logic.BOTTOM - 0.3, 0), metal)
		part("PostLeft", V(0.9, 12.4, 1.2), CFrame.new(-10.55, -0.1, 0), metal)
		part("PostRight", V(0.4, 12.4, 0.7), CFrame.new(7.35, -0.1, -0.15), metal)
		for i = 0, 3 do
			for k = -1, 1, 2 do
				part(
					"Clamp",
					V(0.7, 0.36, 0.5),
					CFrame.new(Logic.LEFT + 2 + i * 4, sheetY + k * (sheetH / 2 + 0.02), 0.2),
					{ Color = C.yellow }
				)
			end
		end
		-- tray
		part("TrayBack", V(17.4, 1.9, 0.12), CFrame.new(-1.4, TRAY_Y, 0.1), { Color = hex("#1A1F25") })
		part(
			"TrayFloor",
			V(17.4, 0.16, 2.1),
			CFrame.new(-1.4, TRAY_Y - 0.98, 1),
			{ Color = C.frameLight, Material = METAL }
		)
		part(
			"TrayLip",
			V(17.4, 0.5, 0.12),
			CFrame.new(-1.4, TRAY_Y - 0.86, 2.05),
			{ Color = C.frameLight, Material = METAL }
		)
		part("Floor", V(23, 0.3, 4), CFrame.new(0, board.floor + 0.1, 1), { Color = C.frame })
		for i = 0, 2 do
			local lamp =
				part("WorkLight", V(0.2, 0.2, 0.2), CFrame.new(-9 + i * 9, 2, 13), { Transparency = 1 })
			local light = Instance.new("PointLight")
			light.Range, light.Brightness, light.Color = 34, 0.95, hex("#F2F6FF")
			light.Parent = lamp
			lamps[i + 1] = light
		end
		part("PanelBody", V(3.3, 9.4, 0.7), CFrame.new(PANEL_X, 0.75, 0), { Color = hex("#D5DAE0") })
		part(
			"PanelFoot",
			V(1.2, 3.4, 0.6),
			CFrame.new(PANEL_X, -5, -0.1),
			{ Color = C.frameLight, Material = METAL }
		)
		tower = part(
			"Tower",
			V(3.3, 0.34, 0.74),
			CFrame.new(PANEL_X, 5.6, 0),
			{ Color = C.green, Material = NEON }
		)
		-- emergency stop that nobody needs
		part(
			"StopRing",
			V(0.1, 1.3, 1.3),
			CFrame.new(PANEL_X, -3.05, 0.36) * FACE,
			{ Color = C.yellow, Shape = ROUND }
		)
		part(
			"StopKnob",
			V(0.4, 0.86, 0.86),
			CFrame.new(PANEL_X, -3.05, 0.5) * FACE,
			{ Color = C.red, Shape = ROUND }
		)
	end

	-- Sheet, thick plate
	local sheet = part("Sheet", V(sheetW, sheetH, 0.2), CFrame.new(sheetX, sheetY, FRONT - 0.1), {
		Color = C.sheet,
		Material = METAL,
		Reflectance = 0.08,
	})
	local sheetGui = BoardKit.screen(sheet, 1600, math.round(1600 * sheetH / sheetW), 1)
	for i = 1, 26 do -- brushed steel
		UIKit.box(
			sheetGui,
			ctx.random:NextInteger(-200, 1400),
			ctx.random:NextInteger(0, 900),
			ctx.random:NextInteger(300, 1100),
			ctx.random:NextInteger(1, 3),
			if i % 3 == 0 then C.white else hex("#8E98A5"),
			{ t = 0.6 }
		)
	end
	label(
		sheetGui,
		"eurofunk · sheet 4711 · this side up",
		24,
		math.round(1600 * sheetH / sheetW) - 40,
		700,
		22,
		hex("#6B7684")
	)
	local warmth = UIKit.box(sheetGui, 0, 0, 1600, 920, C.orange, { t = 1 })
	for _, piece in round.pieces do
		if piece.thick then
			local w, h = piece.w + 0.6, piece.h + 0.6
			local plate = part("Thick", V(w, h, 0.1), CFrame.new(piece.x, piece.y, FRONT + 0.03), {
				Color = C.thick,
				Material = METAL,
			})
			local gui = BoardKit.screen(plate, math.round(w * 100), math.round(h * 100), 1)
			label(gui, "8 mm · SLOW", 10, 6, 300, 30, hex("#2B323B"))
		end
	end

	-- The control panel -----------------------------------------------------------------------
	local rows: { { value: TextLabel, bar: Frame, name: TextLabel } } = {}
	local modeLabel: TextLabel
	local modeBox: Frame
	do
		local screen =
			part("PanelScreen", V(3, 6.9, 0.06), CFrame.new(PANEL_X, 1.75, 0.38), { Color = hex("#0B0E12") })
		local gui = BoardKit.screen(screen, 300, 690)
		label(gui, "ORDER", 18, 14, 200, 30, hex("#8A9099"))
		label(gui, "mm", 210, 14, 72, 30, hex("#8A9099"), Enum.TextXAlignment.Right)
		for i, piece in round.pieces do
			local y = 62 + (i - 1) * 118
			UIKit.box(gui, 12, y, 276, 106, hex("#171C22"), { r = 10 })
			local bar = UIKit.box(gui, 12, y, 8, 106, hex("#39424E"), { r = 4 })
			local name = label(gui, piece.name, 30, y + 4, 170, 28, C.white)
			name.TextWrapped = true
			name.Size = UDim2.fromOffset(170, 98)
			rows[i] = {
				bar = bar,
				name = name,
				value = label(gui, "-", 196, y + 24, 84, 50, hex("#5B6470"), Enum.TextXAlignment.Right),
			}
		end
		modeBox = UIKit.box(gui, 12, 552, 276, 124, hex("#171C22"), { r = 10 })
		modeLabel = label(modeBox, "READY", 0, 0, 276, 34, C.green, Enum.TextXAlignment.Center)
		modeLabel.Size = UDim2.fromScale(1, 1)
		modeLabel.TextWrapped = true
	end
	local mode = ""
	local function setMode(text: string, color: Color3)
		if mode ~= text then
			mode = text
			modeLabel.Text, modeLabel.TextColor3 = text, color
			tower.Color = color
		end
	end

	-- Lines -----------------------------------------------------------------------------------
	local lines: { Line } = {}
	local function place(line: Line, segment: Segment)
		local cells = line.contour.cells
		local a, b = cells[segment.a], cells[segment.b]
		local cut = segment.state ~= "line"
		local ka, kb = if cut then a.off else 0, if cut then b.off else 0
		local x1, y1 = Logic.out(round, line.piece, a.x + a.nx * ka, a.y + a.ny * ka)
		local x2, y2 = Logic.out(round, line.piece, b.x + b.nx * kb, b.y + b.ny * kb)
		local z = FRONT + (if line.piece.thick then 0.1 else 0.02)
		segment.part.CFrame = board.at
			* CFrame.new((x1 + x2) / 2, (y1 + y2) / 2, z)
			* CFrame.Angles(0, 0, math.atan2(y2 - y1, x2 - x1))
	end
	for i, contour in round.contours do
		local piece = round.pieces[contour.piece]
		local home = Instance.new("Folder")
		home.Name = "Contour" .. i
		home:SetAttribute("Order", contour.order)
		home:SetAttribute("Hole", contour.hole)
		home:SetAttribute("Open", contour.open)
		home:SetAttribute("Mirror", piece.mirror)
		home:SetAttribute("Piece", piece.id)
		home.Parent = folder
		local line: Line = {
			contour = contour,
			piece = piece,
			folder = home,
			segments = {},
			number = {},
			numberX = 0,
			numberY = 0,
			gone = false,
		}
		local n = #contour.cells
		for index, joint in Logic.joints(contour) do
			local k, b = joint[1], joint[2]
			local p, q = contour.cells[k], contour.cells[b]
			local long = math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2)
			local bit = part("S" .. index, V(long + 0.03, 0.13, 0.06), CFrame.new(), { Color = C.line })
			bit:SetAttribute("Cut", false)
			bit.Parent = home
			local segment: Segment = { part = bit, a = k, b = b, long = long, state = "line", age = 0 }
			table.insert(line.segments, segment)
			place(line, segment)
		end
		if #piece.contours > 1 then
			-- the order number: in the middle of a hole, or beside the outline
			local x, y = 0, 0
			if contour.hole then
				for _, cell in contour.cells do
					x, y = x + cell.x / n, y + cell.y / n
				end
			else
				local far = -math.huge
				for _, cell in contour.cells do
					local score = cell.y - cell.x
					if score > far then
						far, x, y = score, cell.x + cell.nx * 0.36, cell.y + cell.ny * 0.36
					end
				end
			end
			local size = 0.5
			local disc = part("Number", V(0.05, size, size), CFrame.new(x, y, FRONT + 0.1) * FACE, {
				Color = C.line,
				Shape = ROUND,
			})
			local face =
				part("NumberText", V(size, size, 0.02), CFrame.new(x, y, FRONT + 0.14), { Transparency = 1 })
			local text = label(
				BoardKit.screen(face, 60, 60),
				tostring(contour.order),
				0,
				0,
				60,
				46,
				C.white,
				Enum.TextXAlignment.Center
			)
			text.Size = UDim2.fromScale(1, 1)
			line.number, line.numberX, line.numberY = { disc, face }, x, y
		end
		lines[i] = line
	end
	-- the piece with the mirrored axis
	local axes: { BasePart } = {}
	for _, piece in round.pieces do
		if piece.mirror then
			for i = -5, 5 do
				local bit = part(
					if i == 0 then "Axis" .. piece.id else "AxisDash",
					V(0.07, piece.h / 16, 0.04),
					CFrame.new(piece.x, piece.y + i * piece.h / 10, FRONT + 0.03),
					{ Color = C.orange, Material = NEON }
				)
				table.insert(axes, bit)
			end
			local plate = part(
				"MirrorSign",
				V(2.9, 0.52, 0.05),
				CFrame.new(piece.x, piece.y + piece.h / 2 + 0.38, FRONT + 0.05),
				{
					Color = C.yellow,
				}
			)
			local text = label(
				BoardKit.screen(plate, 290, 52, 0.3),
				"< WARTUNGSMODUS >",
				0,
				0,
				290,
				28,
				C.ink,
				Enum.TextXAlignment.Center
			)
			text.Size = UDim2.fromScale(1, 1)
			table.insert(axes, plate)
		end
	end

	local function showOrder()
		for _, line in lines do
			local blocked = Logic.blocked(round, line.contour)
			if blocked ~= line.blocked then
				line.blocked = blocked
				for _, segment in line.segments do
					if segment.state == "line" then
						segment.part.Color = if blocked then C.lineOff else C.line
					end
				end
				if line.number[1] then
					line.number[1].Color = if blocked then C.lineOff else C.line
				end
			end
		end
	end
	showOrder()

	-- The head --------------------------------------------------------------------------------
	local ARM = -1.75 -- the gantry stands left of the laser, so that it never hides the line
	local gantry = BoardKit.prop(board, "Gantry")
	gantry.add(
		"Beam",
		V(0.42, sheetH + 1.1, 0.34),
		CFrame.new(ARM, 0, 0),
		{ Color = C.frameLight, Material = METAL }
	)
	gantry.add("Stripe", V(0.1, sheetH + 1, 0.04), CFrame.new(ARM, 0, 0.19), { Color = C.red })
	local head = BoardKit.prop(board, "Head")
	head.add("Carriage", V(0.9, 1.1, 0.5), CFrame.new(ARM, 0.55, 1.5), { Color = C.white })
	head.add("Badge", V(0.5, 0.16, 0.04), CFrame.new(ARM, 0.8, 1.77), { Color = C.red })
	local lens =
		head.add("Lens", V(0.2, 0.2, 0.06), CFrame.new(ARM, 0.38, 1.77), { Color = C.green, Material = NEON })
	head.add("Arm", V(1.35, 0.26, 0.26), CFrame.new(-1.02, 0.78, 1.55) * CFrame.Angles(0, 0, 0.12), {
		Color = C.frameLight,
		Material = METAL,
	})
	local tip = CFrame.lookAt(V(-0.24, 0.55, 1.3), V(0, 0, FRONT)) * FACE
	head.add("Body", V(0.6, 0.46, 0.46), tip * CFrame.new(0.2, 0, 0), { Color = C.ink, Shape = ROUND })
	head.add("Collar", V(0.12, 0.52, 0.52), tip * CFrame.new(0.06, 0, 0), { Color = C.red, Shape = ROUND })
	head.add(
		"Nozzle",
		V(0.44, 0.22, 0.22),
		tip * CFrame.new(-0.26, 0, 0),
		{ Color = C.steel, Material = METAL, Shape = ROUND }
	)
	local ray = part(
		"Ray",
		V(0.8, 0.07, 0.07),
		CFrame.new(),
		{ Color = hex("#FFE9E9"), Material = NEON, Shape = ROUND, Transparency = 1 }
	)
	local rayGlow = part(
		"RayGlow",
		V(0.8, 0.2, 0.2),
		CFrame.new(),
		{ Color = C.red, Material = NEON, Shape = ROUND, Transparency = 1 }
	)
	local spot = part(
		"Spot",
		V(0.05, 0.3, 0.3),
		CFrame.new(),
		{ Color = C.white, Material = NEON, Shape = ROUND, Transparency = 1 }
	)
	local halo = part(
		"Halo",
		V(0.04, 0.8, 0.8),
		CFrame.new(),
		{ Color = C.orange, Material = NEON, Shape = ROUND, Transparency = 1 }
	)
	local fire = Instance.new("PointLight")
	fire.Color, fire.Range, fire.Brightness = C.orange, 9, 0
	fire.Parent = spot
	local dot =
		part("Pointer", V(0.05, 0.16, 0.16), CFrame.new(), { Color = C.red, Material = NEON, Shape = ROUND })

	local twinDot = part("Hand", V(0.05, 0.42, 0.42), CFrame.new(), {
		Color = C.yellow,
		Material = NEON,
		Shape = ROUND,
		Transparency = 1,
	})

	-- sparks fall down in front of the sheet
	type Spark = {
		part: BasePart,
		x: number,
		y: number,
		z: number,
		vx: number,
		vy: number,
		vz: number,
		life: number,
	}
	local sparks: { Spark } = {}
	for i = 1, 26 do
		sparks[i] = {
			part = part(
				"Spark",
				V(0.16, 0.05, 0.05),
				CFrame.new(0, -50, 0),
				{ Color = C.yellow, Material = NEON, Transparency = 1 }
			),
			x = 0,
			y = 0,
			z = 0,
			vx = 0,
			vy = 0,
			vz = 0,
			life = 0,
		}
	end
	local nextSpark, sparkDue = 1, 0
	local function throw(x: number, y: number, power: number)
		local s = sparks[nextSpark]
		nextSpark = nextSpark % #sparks + 1
		s.x, s.y, s.z = x, y, FRONT + 0.1
		s.vx, s.vy, s.vz =
			(math.random() - 0.5) * 9 * power, (math.random() * 7 - 1) * power, 2 + math.random() * 5
		s.life = 0.35 + math.random() * 0.35
	end
	local function moveSparks(delta: number)
		for _, s in sparks do
			if s.life > 0 then
				s.life -= delta
				s.vy -= 26 * delta
				s.x, s.y, s.z = s.x + s.vx * delta, s.y + s.vy * delta, s.z + s.vz * delta
				s.part.Transparency = if s.life <= 0 then 1 else math.clamp(1 - s.life * 5, 0, 1)
				s.part.Color = C.yellow:Lerp(C.orange, math.clamp(1 - s.life * 2, 0, 1))
				s.part.CFrame = board.at
					* CFrame.new(s.x, s.y, s.z)
					* CFrame.Angles(0, 0, math.atan2(s.vy, s.vx))
			end
		end
	end

	-- The speed gauge around the head
	local TICKS = 22
	local gauge = UIKit.box(ctx.stage, 0, 0, 140, 140, C.white, { c = true, t = 1, name = "Gauge" })
	local ticks: { Frame } = {}
	for i = 1, TICKS do
		local a = math.rad(-230 + (i - 0.5) / TICKS * 280)
		ticks[i] = UIKit.box(gauge, 70 + math.cos(a) * 56, 70 + math.sin(a) * 56, 14, 6, C.white, {
			c = true,
			r = 3,
			rot = math.deg(a),
			stroke = C.ink,
			sw = 1.5,
			st = 0.3,
		})
	end
	local word = UIKit.box(gauge, 70, 142, 190, 30, C.ink, { c = true, r = 15, t = 0.1 })
	local wordText = label(word, "", 0, 0, 190, 20, C.white, Enum.TextXAlignment.Center)
	wordText.Size = UDim2.fromScale(1, 1)
	word.Visible = false
	local shown = 0
	local looks: { number } = {}
	local function drawGauge(delta: number)
		local at = BoardKit.toStage(ctx, board, V(round.x, round.y, FRONT))
		gauge.Position = UDim2.fromOffset(at.X, at.Y)
		local piece = if round.beam then round.pieces[round.beam.piece] else round.mirror
		local slow, fast = Logic.limits(piece)
		local top = fast * 1.45
		local on = round.beam ~= nil
		shown += (round.speed - shown) * math.min(delta * 14, 1)
		for i, tick_ in ticks do
			local from = (i - 1) / TICKS * top
			local zone = if from >= fast then C.red elseif from + top / TICKS < slow then C.yellow else C.green
			local lit = on and shown >= from
			local look = (if lit then 1 elseif on then 2 else 3)
				+ (if zone == C.red then 10 elseif zone == C.yellow then 20 else 30)
			if looks[i] == look then
				continue
			end
			looks[i] = look
			tick_.BackgroundColor3 = if lit then zone else zone:Lerp(C.ink, 0.45)
			tick_.BackgroundTransparency = if lit then 0 elseif on then 0.15 else 0.7
			tick_.Size = UDim2.fromOffset(if lit then 18 else 11, 6)
		end
		local text = if round.state == "fast"
			then TEXT.fast
			elseif round.state == "wide" then TEXT.wide
			elseif round.state == "slow" and round.heat > 0.35 then TEXT.slow
			else ""
		word.Visible = text ~= ""
		if wordText.Text ~= text then
			wordText.Text = text
		end
		wordText.TextColor3 = if text == TEXT.slow then C.yellow else hex("#FF7A98")
	end

	-- Pieces that come out --------------------------------------------------------------------
	local loose: { Loose } = {}
	local movers: { BoardKit.Mover } = {}
	local function rings(line: { Logic.Contour }): { { any } }
		local result = {}
		for i, contour in line do
			local points = {}
			for k, cell in contour.cells do
				points[k] = { x = cell.x + cell.nx * cell.off, y = cell.y + cell.ny * cell.off }
			end
			result[i] = points
		end
		return result
	end
	-- a dark hole in the sheet
	local function openHole(contour: Logic.Contour, piece: Logic.Piece)
		local z = FRONT + (if piece.thick then 0.1 else 0.02)
		local _, _, turn = Logic.sway(round, piece)
		for _, bar in Logic.strips(rings({ contour }), 0.14) do
			local x, y = Logic.out(round, piece, bar[1], bar[2])
			local bit = part(
				"Opening",
				V(bar[3] + 0.02, bar[4] + 0.02, 0.05),
				CFrame.new(x, y, z - 0.005) * CFrame.Angles(0, 0, turn),
				{ Color = C.bed }
			)
			bit.Parent = folder
		end
	end
	local function solid(
		piece: Logic.Piece,
		name: string,
		flip: boolean?
	): (BoardKit.Prop, { BasePart }, { BasePart })
		local prop = BoardKit.prop(board, name)
		local side = if flip then -1 else 1
		local depth = if piece.thick then 0.42 else 0.28
		local paint, rim = {}, {}
		for i, bar in Logic.strips(rings(piece.contours), 0.15) do
			local bit = prop.add(
				"Fill" .. i,
				V(bar[3], bar[4] + 0.015, depth),
				CFrame.new((bar[1] - piece.x) * side, bar[2] - piece.y, 0),
				{ Color = if piece.thick then C.thick else C.steel, Material = METAL, Reflectance = 0.06 }
			)
			table.insert(paint, bit)
		end
		for k, points in rings(piece.contours) do
			for i, joint in Logic.joints(piece.contours[k]) do
				local a, b = points[joint[1]], points[joint[2]]
				local long = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
				local bit = prop.add(
					`Rim{k}-{i}`,
					V(long + 0.05, 0.1, depth + 0.05),
					CFrame.new(((a.x + b.x) / 2 - piece.x) * side, (a.y + b.y) / 2 - piece.y, 0)
						* CFrame.Angles(0, 0, math.atan2(b.y - a.y, (b.x - a.x) * side)),
					{ Color = C.orange, Material = NEON }
				)
				table.insert(rim, bit)
			end
		end
		return prop, paint, rim
	end
	local function trayPlace(i: number, piece: Logic.Piece): (number, number, number)
		local wide = 17 / #round.pieces
		local k = math.min((wide - 0.6) / piece.w, 1.65 / piece.h)
		return -1.4 + (i - (#round.pieces + 1) / 2) * wide, TRAY_Y - 0.88 + piece.h * k / 2, k
	end
	local slots: { TextLabel } = {}
	for i, piece in round.pieces do
		local x = trayPlace(i, piece)
		local tag = part(
			"Tag",
			V(17 / #round.pieces - 0.5, 0.42, 0.04),
			CFrame.new(x, TRAY_Y - 0.86, 2.14),
			{ Color = C.ink }
		)
		local gui = BoardKit.screen(tag, math.round((17 / #round.pieces - 0.5) * 100), 42)
		slots[i] = label(gui, "", 0, 0, 100, 32, C.white, Enum.TextXAlignment.Center)
		slots[i].Size = UDim2.fromScale(1, 1)
	end
	local function comeOut(piece: Logic.Piece)
		local dx, dy = Logic.out(round, piece, piece.x, piece.y)
		local prop, paint, rim = solid(piece, "Piece" .. piece.id)
		openHole(piece.contours[#piece.contours], piece)
		for _, line in lines do
			if line.piece == piece and not line.gone then
				line.gone = true
				-- the kerf stays as a clean edge around the hole
				for _, segment in line.segments do
					segment.part.Color, segment.part.Material = C.kerf, Enum.Material.SmoothPlastic
					segment.part.Size = V(segment.long + 0.07, 0.19, 0.07)
				end
				for _, bit in line.number do
					bit:Destroy()
				end
			end
		end
		if piece.mirror then
			for _, bit in axes do
				bit:Destroy()
			end
		end
		local m = BoardKit.mover(prop, dx, dy, FRONT + 0.1)
		local _, _, turn = Logic.sway(round, piece)
		BoardKit.set(m.roll, -math.deg(turn))
		m.roll.goal = 0
		table.insert(movers, m)
		loose[piece.id] = { prop = prop, m = m, piece = piece, paint = paint, rim = rim }
		-- a short look at it, then it falls
		m.go(dx, dy, 1.5, 1.05)
		m.roll.speed = if still then 0 else (if piece.id % 2 == 0 then 50 else -50)
		local x, y, k = trayPlace(piece.id, piece)
		ctx.after(0.55, function()
			m.y.stiff, m.y.damp = 95, 13
			m.x.stiff, m.x.damp = 95, 17
			m.go(x, y, 1, k)
			m.roll.speed = if still then 0 else 300
			for _, bit in rim do
				bit.Color = hex("#C22312")
			end
		end)
		ctx.after(0.85, function()
			Bus.fire("Sound", "locked")
			Bus.fire("Sound", "plug")
			slots[piece.id].Text = string.format("%.1f mm", Logic.mm(piece))
			for _, bit in rim do
				bit.Color, bit.Material = C.edge, METAL
			end
			spark(x, y, 1, { count = 12, speed = 260, life = 0.4, size = 6 })
		end)
	end

	-- The protective film ---------------------------------------------------------------------
	local film: BasePart? = nil
	local filmRoll: BasePart? = nil
	local filmFlap: BasePart? = nil
	local filmTab: BasePart? = nil
	local filmX = Logic.RIGHT - 0.35
	local filmHeld = false
	local filmGone = 0
	if round.film then
		film = part("FilmSkin", V(sheetW, sheetH, 0.04), CFrame.new(), { Color = C.film, Transparency = 0.3 })
		filmRoll = part(
			"FilmRoll",
			V(sheetH, 0.7, 0.7),
			CFrame.new(),
			{ Color = hex("#6FB6FF"), Shape = ROUND, Transparency = 0.1 }
		)
		filmFlap = part(
			"FilmFlap",
			V(1, sheetH, 0.04),
			CFrame.new(),
			{ Color = hex("#A9D4FF"), Transparency = 0.25 }
		)
		filmTab = part("Film", V(0.8, 1.7, 0.1), CFrame.new(), { Color = C.red })
		local text =
			label(BoardKit.screen(filmTab, 80, 170), "<<", 0, 0, 80, 60, C.white, Enum.TextXAlignment.Center)
		text.Size = UDim2.fromScale(1, 1)
	end
	local function poseFilm()
		local skin, roll, flap, tab = film, filmRoll, filmFlap, filmTab
		if not (skin and roll and flap and tab) then
			return
		end
		local lift = filmGone * filmGone
		local wide = math.max(filmX - Logic.LEFT, 0.05)
		skin.Size = V(wide, sheetH, 0.04)
		skin.CFrame = board.at
			* CFrame.new(Logic.LEFT + wide / 2 - lift * 16, sheetY + lift * 3, FRONT + 0.12 + lift * 5)
		-- what is off the sheet lies folded over to the left
		local off = Logic.RIGHT - filmX
		local fold = 0.4 + math.min(off * 0.14, 0.6)
		roll.Size = V(sheetH, fold, fold)
		roll.CFrame = board.at
			* CFrame.new(filmX - lift * 16, sheetY + lift * 3, FRONT + fold / 2 + lift * 5)
			* CFrame.Angles(0, 0, math.pi / 2)
		local long = math.clamp(off, 0.3, 3.2)
		local swing = if still then 0 else 0.05 * math.sin(clock * 6)
		flap.Size = V(long, sheetH, 0.04)
		local at = CFrame.new(filmX - lift * 16, sheetY + lift * 3, FRONT + fold + lift * 5)
			* CFrame.Angles(0, 0.14 + swing, 0)
		flap.CFrame = board.at * at * CFrame.new(-long / 2, 0, 0)
		tab.CFrame = board.at * at * CFrame.new(-long - 0.1, 0, 0.06)
	end
	local function moveFilm(delta: number)
		if not film then
			return
		end
		if round.film then
			if filmHeld then
				local x = board.hit(FRONT + 0.6).X
				-- the sticky side holds back a little
				local goal = math.clamp((x + Logic.RIGHT + 0.6) / 2, Logic.LEFT, filmX)
				filmX += (goal - filmX) * (1 - math.exp(-delta * 16))
				ctx.progress(0)
				if filmX < sheetX + sheetW * 0.12 then
					Logic.peel(round)
					filmHeld = false
					folder:SetAttribute("Phase", "cut")
					Bus.fire("Sound", "swoosh")
					ctx.good(TEXT.peeled)
					ctx.status(TEXT.start)
				end
			end
		else
			filmX += (Logic.LEFT - filmX) * (1 - math.exp(-delta * 14))
			filmGone = math.min(filmGone + delta / 0.6, 1)
			if filmGone >= 1 then
				for _, bit in { film, filmRoll, filmFlap, filmTab } do
					(bit :: BasePart):Destroy()
				end
				film, filmRoll, filmFlap, filmTab = nil, nil, nil, nil
				return
			end
		end
		poseFilm()
	end
	poseFilm()

	-- What the rules say ----------------------------------------------------------------------
	local finale: () -> ()
	local warned = false
	local function scar(x: number, y: number, long: boolean)
		part(
			"Scar",
			if long then V(0.7, 0.16, 0.03) else V(0.03, 0.5, 0.5),
			CFrame.new(x, y, FRONT + 0.115) * (if long then CFrame.Angles(0, 0, math.random() * 3) else FACE),
			{
				Color = if long then C.kerf else hex("#3A2A20"),
				Shape = if long then nil else ROUND,
			}
		)
	end
	local function react(event: Logic.Event)
		local contour, piece = event.contour, event.piece
		if event.what == "start" then
			Bus.fire("Sound", "beep")
			setMode("CUTTING", C.orange)
		elseif event.what == "nothing" then
			Bus.fire("Sound", "step")
			ctx.status(TEXT.nothing)
		elseif event.what == "film" then
			Bus.fire("Sound", "buzz")
			ctx.status(TEXT.filmFirst)
		elseif event.what == "order" then
			Bus.fire("Sound", "buzz")
			ctx.status(TEXT.order)
			for _, line in lines do
				if
					piece
					and line.piece == piece
					and line.contour.hole
					and line.number[1]
					and line.contour.open > 0
				then
					line.number[1].Color = C.red
					UIKit.tween(line.number[1], 0.8, { Color = C.line })
				end
			end
		elseif event.what == "off" then
			scar(event.x, event.y, true)
			ctx.mistake(pick(ctx, TEXT.off))
		elseif event.what == "burn" then
			scar(event.x, event.y, false)
			spark(event.x, event.y, 1, {
				count = 18,
				speed = 260,
				life = 0.7,
				size = 9,
				colors = { hex("#5B6470"), hex("#8A9099"), C.orange },
			})
			ctx.mistake(pick(ctx, TEXT.burn))
		elseif event.what == "contour" and contour and piece then
			lines[contour.id].folder:SetAttribute("Open", 0)
			if contour.hole then
				openHole(contour, piece)
				for _, bit in lines[contour.id].number do
					bit:Destroy()
				end
				lines[contour.id].number = {}
				Bus.fire("Sound", "plug")
				ctx.good(string.format(TEXT.hole, contour.order))
				showOrder()
				for _ = 1, 8 do
					throw(event.x, event.y, 1.2)
				end
			end
		elseif event.what == "piece" and piece then
			left -= 1
			local mm = Logic.mm(piece)
			comeOut(piece)
			rows[piece.id].value.Text = string.format("%.1f", mm)
			rows[piece.id].value.TextColor3 = if mm <= 0.3
				then C.green
				elseif mm <= 0.65 then C.white
				else C.yellow
			rows[piece.id].bar.BackgroundColor3 = C.green
			ctx.good(string.format("%.1f mm", mm))
			ctx.status(
				if left == 1 then TEXT.last elseif left > 1 then string.format(TEXT.left, left) else ""
			)
			if rules.bend > 0 and not warned then
				warned = true
				ctx.status(TEXT.warm)
			end
		elseif event.what == "done" then
			ending = true
			folder:SetAttribute("Phase", "end")
			ctx.after(1.15, finale)
		end
	end

	local down = false
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 and not ending then
			if round.film and filmTab then
				local at = board.hit(FRONT + 0.8)
				if
					at.X > filmX - 4.6
					and at.X < Logic.RIGHT + 0.8
					and math.abs(at.Y - sheetY) < sheetH / 2
				then
					filmHeld = true
					Bus.fire("Sound", "click")
					return
				end
			end
			down = true
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			down, filmHeld = false, false
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		down, filmHeld = false, false
	end)

	-- Every frame -----------------------------------------------------------------------------
	local lastOpen = round.left
	local beamWas = false
	local mirrorTold = false
	local function drawLines(delta: number)
		local bends = rules.bend > 0 and not round.film
		local active = round.beam
		for i, line in lines do
			if line.gone then
				continue
			end
			local cells = line.contour.cells
			local sways = bends and not line.piece.mirror
			local live = active == line.contour
			for _, segment in line.segments do
				if segment.state == "line" then
					if live and cells[segment.a].cut and cells[segment.b].cut then
						segment.state, segment.age = "hot", 0
						segment.part.Material = NEON
						segment.part.Size = V(segment.long + 0.05, 0.16, 0.06)
						segment.part:SetAttribute("Cut", true)
						place(line, segment)
					elseif live and line.contour.open < #cells * 0.35 then
						-- the rest calls for attention
						segment.part.Color = C.line:Lerp(C.blue, 0.5 + 0.5 * math.sin(clock * 9))
					end
				elseif segment.state == "hot" then
					segment.age += delta
					local k = math.min(segment.age / GLOW, 1)
					segment.part.Color = heatColor(k)
					if k >= 1 then
						segment.state = "cold"
						segment.part.Material = Enum.Material.SmoothPlastic
						segment.part.Size = V(segment.long + 0.05, 0.12, 0.06)
					end
				end
				if sways then
					place(line, segment)
				end
			end
			if sways and line.number[1] then
				local x, y = Logic.out(round, line.piece, line.numberX, line.numberY)
				line.number[1].CFrame = board.at * CFrame.new(x, y, FRONT + 0.1) * FACE
				line.number[2].CFrame = board.at * CFrame.new(x, y, FRONT + 0.14)
			end
			if lastOpen ~= round.left then
				line.folder:SetAttribute("Open", lines[i].contour.open)
			end
		end
	end
	local function drawHead(delta: number)
		local x, y = round.x, round.y
		gantry.pose(CFrame.new(x, sheetY, 1.3))
		head.pose(CFrame.new(x, y, 0))
		local cutting = round.beam ~= nil and round.state ~= "fast" and round.state ~= "wide"
		local on = round.beam ~= nil
		local flick = 0.85 + 0.15 * math.sin(clock * 47)
		local from, to = V(x - 0.17, y + 0.38, 0.95), V(x, y, FRONT + 0.06)
		local middle = CFrame.lookAt((from + to) / 2, to) * FACE
		local long = (from - to).Magnitude
		ray.Size, rayGlow.Size = V(long, 0.07, 0.07), V(long, 0.2 * flick, 0.2 * flick)
		ray.CFrame, rayGlow.CFrame = board.at * middle, board.at * middle
		ray.Transparency = if on then 0 else 1
		rayGlow.Transparency = if cutting then 0.5 elseif on then 0.8 else 1
		-- the longer it stands, the bigger and redder the glow
		local heat = round.heat
		local size = 0.26 + heat * 0.35
		local at = board.at * CFrame.new(x, y, FRONT + 0.14) * FACE
		spot.Size, spot.CFrame = V(0.05, size, size), at
		halo.Size = V(0.04, (0.7 + heat * 1.3) * flick, (0.7 + heat * 1.3) * flick)
		halo.CFrame = at * CFrame.new(0, 0, 0)
		spot.Color = C.white:Lerp(C.yellow, math.min(heat * 2, 1))
		halo.Color = C.yellow:Lerp(C.red, heat)
		spot.Transparency = if cutting then 0 else 1
		halo.Transparency = if cutting then 0.55 - heat * 0.3 else 1
		fire.Brightness = if cutting then (2.4 + heat * 3) * flick else 0
		fire.Color = C.orange:Lerp(C.red, heat)
		dot.CFrame = board.at * CFrame.new(x, y, FRONT + 0.13) * FACE
		dot.Transparency = if on or ending or round.film then 1 else 0.1
		-- in maintenance mode the hand is on the other side of the axis
		local hand = round.mirror
		twinDot.Transparency = if hand and not ending then 0.25 else 1
		if hand then
			twinDot.CFrame = board.at * CFrame.new(2 * hand.x - x, y, FRONT + 0.16) * FACE
		end
		lens.Color = if on then C.red elseif round.mirror then C.yellow else C.green
		if cutting then
			Bus.fire("Hum", "laser")
		end
		if cutting and not still then
			sparkDue += delta * (24 + round.speed * 9)
			while sparkDue > 1 do
				sparkDue -= 1
				throw(x, y, 0.7 + math.min(round.speed, 4) * 0.12)
			end
		end
	end
	ctx.every(function(delta: number)
		clock += delta
		if not ending then
			local at = board.hit(FRONT)
			if not filmHeld then
				for _, event in Logic.step(round, math.min(delta, 0.1), at.X, at.Y, down) do
					react(event)
				end
			end
			if beamWas and not round.beam and not round.latch and round.left > 0 then
				for _, line in lines do
					if line.contour.open > 0 and line.contour.open < 12 then
						ctx.status(TEXT.again)
					end
				end
			end
			beamWas = round.beam ~= nil
			if not round.beam and not ending then
				if round.film then
					setMode("FILM ON", C.blue)
				elseif round.mirror then
					if not mirrorTold then
						mirrorTold = true
						Bus.fire("Sound", "buzz")
						ctx.status(TEXT.mirror)
					end
					setMode("WARTUNGS-\nMODUS\nX mirrored", C.yellow)
				else
					setMode("READY", C.green)
				end
			elseif round.beam then
				if round.state == "fast" then
					setMode("TOO FAST", C.red)
				elseif round.pieces[round.beam.piece].mirror then
					setMode("X mirrored", C.yellow)
				else
					setMode("CUTTING", C.orange)
				end
			end
		end
		moveFilm(delta)
		drawLines(delta)
		if lastOpen ~= round.left then
			lastOpen = round.left
			folder:SetAttribute("Left", round.left)
			ctx.progress(1 - round.left / round.cells)
			if rules.bend > 0 then
				warmth.BackgroundTransparency = 1 - 0.13 * (1 - round.left / round.cells)
			end
		end
		drawHead(delta)
		moveSparks(delta)
		if ending or round.film then
			gauge.Visible = false
		else
			gauge.Visible = true
			drawGauge(delta)
		end
		for _, m in movers do
			m.update(delta, false)
		end
	end)

	folder:SetAttribute("Phase", if round.film then "film" else "cut")
	folder:SetAttribute("Left", round.left)
	ctx.status(if round.film then TEXT.film elseif rules.curves then TEXT.rich else TEXT.start)

	-- The pieces build themselves together ----------------------------------------------------
	finale = function()
		gauge.Visible = false
		setMode("DONE", C.green)
		Bus.fire("Sound", "upgrade")
		-- the head goes home, the sheet with the holes becomes art
		local time = 0
		local fromX, fromY = round.x, round.y
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function(delta: number)
			time += delta
			local k = math.min(time / 0.6, 1)
			k = k * k * (3 - 2 * k)
			round.x, round.y = fromX + (Logic.LEFT + 0.6 - fromX) * k, fromY + (Logic.TOP - 0.6 - fromY) * k
			if not ctx.alive() then
				clock += delta
				moveSparks(delta)
				for _, m in movers do
					m.update(delta, false)
				end
			end
		end)
		ctx.cleanup(function()
			connection:Disconnect()
		end)
		for _, light in lamps do
			UIKit.tween(light, 0.5, { Brightness = 0.55 })
		end
		local show = part("ShowLight", V(0.2, 0.2, 0.2), CFrame.new(sheetX, 2, 8), { Transparency = 1 })
		local glow = Instance.new("PointLight")
		glow.Range, glow.Brightness, glow.Color = 16, 0, hex("#FFE9C8")
		glow.Parent = show
		UIKit.tween(glow, 0.6, { Brightness = 1.6 })

		local side, top = loose[1], loose[2]
		local leg = math.min(4 / side.piece.h, 0.62)
		local wide = 10.5 / top.piece.w
		local ground = TRAY_Y + 0.4
		local legH, topH = side.piece.h * leg, top.piece.h * math.min(wide, 0.8)
		local z = 3.1
		local deskTop = ground + legH + topH * 0.9
		local function fly(
			m: BoardKit.Mover,
			x: number,
			y: number,
			deep: number,
			k: number,
			wait: number,
			done: () -> ()
		)
			ctx.after(wait, function()
				m.x.stiff, m.x.damp, m.y.stiff, m.y.damp = 110, 15, 110, 13
				m.go(x, y, deep, k)
				m.roll.speed = if still then 0 else 420
				Bus.fire("Sound", "step")
			end)
			ctx.after(wait + 0.38, function()
				Bus.fire("Sound", "plug")
				spark(x, y, deep, { count = 12, speed = 280, life = 0.45, size = 7 })
				done()
			end)
		end
		local function paint(bits: { BasePart }, color: Color3)
			for _, bit in bits do
				UIKit.tween(bit, 0.35, { Color = color })
			end
		end
		local cx = sheetX
		fly(side.m, cx - 3.6, ground + legH / 2, z, leg, 0, function()
			paint(side.paint, C.white)
		end)
		local twin, twinPaint, twinRim = solid(side.piece, "Twin", true)
		for _, bit in twinRim do
			bit.Color, bit.Material = C.edge, METAL
		end
		local tm = BoardKit.mover(twin, cx + 12, ground + 3, z, leg)
		table.insert(movers, tm)
		fly(tm, cx + 3.6, ground + legH / 2, z, leg, 0.14, function()
			paint(twinPaint, C.white)
		end)
		ctx.status(TEXT.twin)
		-- wide enough for both legs, lying on them
		fly(top.m, cx, ground + legH + topH / 2 - 0.05, z + 0.25, math.min(wide, 0.8), 0.34, function()
			paint(top.paint, C.red)
		end)
		local gifts_ = #round.pieces - 2
		for i = 1, gifts_ do
			local gift = loose[i + 2]
			local k = math.min(2.9 / gift.piece.h, 3.6 / gift.piece.w)
			local x = cx + (i - (gifts_ + 1) / 2) * 4.2
			fly(gift.m, x, deskTop + gift.piece.h * k / 2 + 0.02, z + 0.1, k, 0.5 + i * 0.16, function()
				paint(gift.paint, PAINT[gift.piece.kind] or C.yellow)
			end)
		end
		ctx.after(1.25, function()
			-- the frame around the sheet
			for i = -1, 1, 2 do
				part(
					"ArtFrame",
					V(sheetW + 0.8, 0.4, 0.5),
					CFrame.new(sheetX, sheetY + i * (sheetH / 2 + 0.1), 0.45),
					{
						Color = hex("#C99A3B"),
						Material = METAL,
					}
				)
				part(
					"ArtFrame",
					V(0.4, sheetH + 0.6, 0.5),
					CFrame.new(sheetX + i * (sheetW / 2 + 0.2), sheetY, 0.45),
					{
						Color = hex("#C99A3B"),
						Material = METAL,
					}
				)
			end
			for _, slot in slots do
				slot.Text = ""
			end
			local plate = part(
				"ArtPlate",
				V(6.4, 0.62, 0.08),
				CFrame.new(sheetX, TRAY_Y - 0.86, 2.24),
				{ Color = hex("#E8D9A8") }
			)
			local text = label(
				BoardKit.screen(plate, 640, 62, 0.3),
				'"What is missing" · steel, laser, coffee',
				0,
				0,
				640,
				34,
				C.ink,
				Enum.TextXAlignment.Center
			)
			text.Size = UDim2.fromScale(1, 1)
			local mm = Logic.average(round)
			local line = string.format(TEXT.finish, mm, Logic.verdict(mm))
			if best[ctx.level] and mm < best[ctx.level] then
				line ..= TEXT.record
			end
			best[ctx.level] = math.min(best[ctx.level] or math.huge, mm)
			ctx.status(line)
			Bus.fire("Sound", "promotion")
			for i = 1, 26 do
				throw(cx + (i / 26 - 0.5) * 11, deskTop, 1.4)
			end
			for _, x in { cx - 6, cx + 6 } do
				spark(x, ground, z, {
					count = 24,
					speed = 640,
					life = 1.2,
					size = 10,
					up = true,
					gravity = 720,
					colors = { C.yellow, C.white, C.red },
				})
			end
		end)
		ctx.after(2.4, ctx.finish)
	end
end

return { play = play }
