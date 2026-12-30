--!strict
--[[
Frame Fit: build the steel frame of a desk and tighten it. Rules: shared/tasks/FrameFitLogic (sizes in mm).
Left the drawing, right the rack, in the middle the frame on a turntable. Everything that belongs to the frame is posed
with `desk` (board space, turns with the table) times `toStuds` of its mm. Profiles are built along their own Y axis.
For the robot: the folder has Next (see Logic.next), Torque and Zone; models Profile<id>, Ghost<place>, Bolt<n>.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("FrameFitLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = {
		"Find the length on the drawing, take that profile to its number.",
		"No labels today. Hold the mouse over a profile to measure it.",
		"Somebody had coffee over the drawing. The totals are still dry.",
	},
	title = { "DESK, STRAIGHT", "DESK, CORNER", "DESK, LONG" },
	good = {
		"Sits.",
		"Like it grew there.",
		"Not a hair of a gap.",
		"Exactly to the millimetre.",
		"Clack. Lovely.",
	},
	long = "%d mm too long.",
	short = "%d mm too short.",
	plate = "Right length, but this place needs end plates.",
	open = "Right length, but this place needs open ends.",
	stain = "Under the stain? Total minus the parts you can read.",
	left = "%d profiles to go.",
	last = "The last one of this drawing.",
	bolts = "Now the bolts, crosswise: %d Nm. Hold the mouse on a bolt, let go in the green.",
	order = "Crosswise! The next one is on the opposite corner.",
	other = "Finish the one you started.",
	under = "Still loose. Go on turning.",
	over = "Too tight. The bolt is broken, here is a new one.",
	tight = { "Click.", "Sits.", "That one stays.", "Tight is tight." },
	slip = "Hear that? One is loose again.",
	group = "This joint will not move. Next profiles.",
	hammer = "And now the test ...",
	ring = "It rings like a bell!",
	wobble = "Wobble: 0.0 mm. This desk stays.",
}
local hex = Color3.fromHex
local COLORS = {
	white = hex("#FFFFFF"),
	black = hex("#0B0D10"),
	ink = hex("#1F242B"),
	profile = hex("#B9C1CC"),
	groove = hex("#6E7784"),
	plate = hex("#F0A92B"),
	cap = hex("#1B1E23"),
	steel = hex("#8B94A1"),
	dark = hex("#3A414C"),
	red = hex("#E4003B"),
	green = hex("#35D07F"),
	yellow = hex("#FFC928"),
	paper = hex("#17518F"),
	line = hex("#D8E9FF"),
	soft = hex("#6E9CCB"),
	coffee = hex("#5B3413"),
	wood = hex("#C99A62"),
}
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local ROUND = Enum.PartType.Cylinder
local HELD = 5
local FACE = CFrame.Angles(0, math.pi / 2, 0) -- turns the axis of a cylinder to the player
local YAW = { 32, -34, 28 }

type Bar = {
	p: Logic.Profile,
	prop: BoardKit.Prop,
	home: CFrame,
	at: CFrame,
	mode: string, -- rack, hand, built, wrong
	place: number?,
	wait: number,
	stuck: boolean,
	label: BasePart?,
	pop: number,
}
type Bolt = { prop: BoardKit.Prop, turn: number, out: BoardKit.Spring, glow: BasePart }

local function rad(degrees: number): number
	return math.rad(degrees)
end
local function text(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	words: string,
	props: any
): TextLabel
	local all = {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = words,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = parent,
	} :: any
	for key, value in props do
		all[key] = value
	end
	return UIKit.label(all)
end

local function play(ctx: TaskCtx.Ctx)
	local info = Logic.levels[ctx.level]
	local round = Logic.deal(ctx.level, function()
		return ctx.random:NextNumber()
	end)
	local board = BoardKit.open(ctx, 6.4, 3.6, 2.05)
	local home = BoardKit.view(board, -0.35, 5.4)
	ctx.camera(home, 0.6)
	local floor = board.floor
	local still = ctx.reducedMotion
	local gloves = ctx.tools.MSol == true
	local clock, quiet = 0, 0
	local busy = false
	local steps, stepsAll = 0, #round.places + 4 * #round.groups + (if ctx.level == 3 then 1 else 0)

	-- mm -> studs: as big as the space between drawing and rack allows
	local yaw = rad(YAW[ctx.level])
	local zMiddle = if ctx.level == 2 then (round.depth - 300) / 2 else 0
	local spread = round.width * math.cos(yaw) + round.depth * math.abs(math.sin(yaw))
	local K = math.min((if ctx.level == 2 then 8.9 else 9.8) / spread, 0.0056)
	local side = Logic.P * K
	local tableY = floor + 2.35

	local function part(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		props: any?
	): BasePart
		return BoardKit.part(board, name, Vector3.new(w, h, d), CFrame.new(x, y, z), props)
	end
	local function toStuds(at: Logic.Vec): Vector3
		return Vector3.new(at.x, at.y, at.z - zMiddle) * K
	end
	local AXES: { [string]: CFrame } = {
		x = CFrame.Angles(0, 0, -math.pi / 2),
		y = CFrame.new(),
		z = CFrame.Angles(math.pi / 2, 0, 0),
	}
	local turn = BoardKit.spring(yaw, 42, 11)
	local shiver = 0 -- the ringing of the frame
	local desk = CFrame.new()
	local function poseDesk()
		local buzz = if still then 0 else math.sin(clock * 95) * 0.02 * shiver
		desk = CFrame.new(0.15 + buzz, tableY + 0.16, 2.2) * CFrame.Angles(0, turn.value, buzz * 0.4)
	end
	poseDesk()
	local function placeFrame(id: number): CFrame
		local p = round.places[id]
		return desk * CFrame.new(toStuds(p.at)) * AXES[p.axis]
	end
	local function spark(at: Vector3, how: any)
		local p = BoardKit.toStage(ctx, board, at)
		UIKit.burst(ctx.stage, p.X, p.Y, how)
	end

	-- The workshop ------------------------------------------------------------------------------
	local rackX, rackW = 8.15, 6.2
	local rackY = floor + 0.7
	do
		for i = -1, 1 do
			local lamp = part("Lamp", 0.2, 0.2, 0.2, i * 8, 3.6, 9, { Transparency = 1 })
			local light = Instance.new("PointLight")
			light.Range, light.Brightness, light.Color = 24, if ctx.board then 0.35 else 0.8, hex("#FFF2DF")
			light.Parent = lamp
		end
		-- lifting table with a turning plate
		part("TableFoot", 6.4, 0.3, 4.4, 0.15, floor + 0.15, 2.2, { Color = COLORS.ink })
		for i = -1, 1, 2 do
			BoardKit.part(
				board,
				"Scissor",
				Vector3.new(5.4, 0.26, 0.3),
				CFrame.new(0.15, floor + 1.15, 2.2 + i * 1.4) * CFrame.Angles(0, 0, rad(i * 17)),
				{ Color = COLORS.steel, Material = METAL }
			)
			BoardKit.part(
				board,
				"Scissor",
				Vector3.new(5.4, 0.26, 0.3),
				CFrame.new(0.15, floor + 1.15, 2.2 + i * 1.75) * CFrame.Angles(0, 0, rad(-i * 17)),
				{ Color = COLORS.steel, Material = METAL }
			)
		end
		part("TableTop", 7.4, 0.34, 5.2, 0.15, tableY - 0.2, 2.2, { Color = COLORS.dark, Material = METAL })
		for i = 0, 13 do
			part(
				"Stripe",
				0.5,
				0.26,
				0.04,
				0.15 - 3.45 + i * 0.53,
				tableY - 0.2,
				4.82,
				{ Color = if i % 2 == 0 then COLORS.yellow else COLORS.black }
			)
		end
		BoardKit.part(
			board,
			"Turntable",
			Vector3.new(0.16, 9.6, 9.6),
			CFrame.new(0.15, tableY + 0.06, 2.2) * CFrame.Angles(0, 0, math.pi / 2),
			{ Shape = ROUND, Color = hex("#525B67"), Material = METAL }
		)
		BoardKit.part(
			board,
			"TurntableRing",
			Vector3.new(0.12, 9.9, 9.9),
			CFrame.new(0.15, tableY + 0.02, 2.2) * CFrame.Angles(0, 0, math.pi / 2),
			{ Shape = ROUND, Color = COLORS.red }
		)

		-- rack: the profiles stand in it like the pipes of an organ
		local tall = 1900 * K + 0.5
		part(
			"RackBase",
			rackW + 0.3,
			0.7,
			1.9,
			rackX,
			floor + 0.35,
			1.5,
			{ Color = COLORS.dark, Material = METAL }
		)
		part("RackEdge", rackW + 0.3, 0.16, 0.08, rackX, floor + 0.62, 2.48, { Color = COLORS.red })
		local back =
			part("RackBack", rackW, tall, 0.12, rackX, rackY + tall / 2, 0.75, { Color = hex("#262C34") })
		for i = -1, 1, 2 do
			part(
				"RackPost",
				0.24,
				tall + 0.3,
				0.5,
				rackX + i * (rackW / 2 + 0.05),
				rackY + tall / 2,
				0.95,
				{ Color = COLORS.steel, Material = METAL }
			)
		end
		part(
			"RackTop",
			rackW + 0.4,
			0.24,
			0.6,
			rackX,
			rackY + tall + 0.1,
			0.95,
			{ Color = COLORS.steel, Material = METAL }
		)
		-- a ruler is painted on its back
		local gui = BoardKit.screen(back, 620, math.round(620 * tall / rackW), 0.2)
		local pixel = 620 / rackW
		local high = 620 * tall / rackW
		for mm = 100, 1900, 100 do
			local y = high - mm * K * pixel
			local big = mm % 500 == 0
			UIKit.box(
				gui,
				0,
				y - 1,
				620,
				if big then 4 else 2,
				if big then hex("#8793A3") else hex("#414A56")
			)
			if big then
				text(gui, 6, y - 42, 100, 40, tostring(mm), {
					TextSize = 36,
					bold = true,
					TextColor3 = hex("#A9B5C4"),
					TextXAlignment = Enum.TextXAlignment.Left,
				})
			end
		end
	end

	-- The drawing -----------------------------------------------------------------------------------
	local drawX, drawW, drawH = -8.05, 6.5, 7.3
	local drawY = 0.95
	part(
		"Easel",
		0.24,
		drawY - drawH / 2 - floor,
		0.24,
		drawX - 2.4,
		(floor + drawY - drawH / 2) / 2,
		0.7,
		{ Color = COLORS.steel, Material = METAL }
	)
	part(
		"Easel",
		0.24,
		drawY - drawH / 2 - floor,
		0.24,
		drawX + 2.4,
		(floor + drawY - drawH / 2) / 2,
		0.7,
		{ Color = COLORS.steel, Material = METAL }
	)
	part("EaselBar", 5.4, 0.2, 0.2, drawX, floor + 1.1, 0.7, { Color = COLORS.steel, Material = METAL })
	part(
		"EaselTray",
		drawW + 0.2,
		0.14,
		0.8,
		drawX,
		drawY - drawH / 2 - 0.12,
		1.1,
		{ Color = COLORS.dark, Material = METAL }
	)
	part("DrawBoard", drawW + 0.3, drawH + 0.3, 0.16, drawX, drawY, 0.7, { Color = COLORS.white })
	local sheet = part("Drawing", drawW, drawH, 0.04, drawX, drawY, 0.82, { Color = COLORS.paper })
	-- pencil and cup on the tray
	BoardKit.part(
		board,
		"Pencil",
		Vector3.new(1.3, 0.12, 0.12),
		CFrame.new(drawX + 1.2, drawY - drawH / 2 + 0.02, 1.3) * CFrame.Angles(0, rad(8), 0),
		{ Color = COLORS.yellow }
	)
	if ctx.level == 3 then
		BoardKit.part(
			board,
			"GuiltyCup",
			Vector3.new(0.7, 0.62, 0.62),
			CFrame.new(rackX + 2.3, rackY + 1900 * K + 1.03, 0.95) * CFrame.Angles(0, 0, math.pi / 2),
			{ Shape = ROUND, Color = COLORS.white }
		)
		BoardKit.part(
			board,
			"GuiltyCoffee",
			Vector3.new(0.02, 0.52, 0.52),
			CFrame.new(rackX + 2.3, rackY + 1900 * K + 1.385, 0.95) * CFrame.Angles(0, 0, math.pi / 2),
			{ Shape = ROUND, Color = COLORS.coffee }
		)
	end
	type Mark = { line: Frame, circle: Frame, number: TextLabel, cell: Frame, tick: Frame, value: TextLabel }
	local marks: { Mark } = {}
	do
		local W, H = 620, math.round(620 * drawH / drawW)
		local gui = BoardKit.screen(sheet, W, H, 0.1)
		UIKit.box(gui, 0, 0, W, H, COLORS.paper)
		for i = 1, 30 do
			UIKit.box(gui, i * 20, 0, 1, H, COLORS.line, { t = if i % 5 == 0 then 0.8 else 0.91 })
		end
		for i = 1, H // 20 do
			UIKit.box(gui, 0, i * 20, W, 1, COLORS.line, { t = if i % 5 == 0 then 0.8 else 0.91 })
		end
		UIKit.box(gui, 8, 8, W - 16, H - 16, COLORS.paper, { t = 1, stroke = COLORS.line, sw = 3 })
		text(
			gui,
			24,
			12,
			400,
			46,
			TEXT.title[ctx.level],
			{ TextSize = 38, heavy = true, TextXAlignment = Enum.TextXAlignment.Left }
		)
		text(
			gui,
			W - 210,
			12,
			186,
			46,
			"mm",
			{ TextSize = 34, TextColor3 = COLORS.soft, TextXAlignment = Enum.TextXAlignment.Right }
		)
		-- the frame, seen like it stands on the table
		local pitch = rad(20)
		local function flat(x: number, y: number, z: number): (number, number)
			local u = x * math.cos(yaw) + z * math.sin(yaw)
			local near = -x * math.sin(yaw) + z * math.cos(yaw)
			return u, -y * math.cos(pitch) + near * math.sin(pitch)
		end
		local us: { number }, vs: { number } = {}, {}
		local ends: { { number } } = {}
		for id, p in round.places do
			local h = { x = 0, y = 0, z = 0 } :: any
			h[p.axis] = p.len / 2
			local au, av = flat(p.at.x - h.x, p.at.y - h.y, p.at.z - h.z)
			local bu, bv = flat(p.at.x + h.x, p.at.y + h.y, p.at.z + h.z)
			ends[id] = { au, av, bu, bv }
			for _, u in { au, bu } do
				table.insert(us, u)
			end
			for _, v in { av, bv } do
				table.insert(vs, v)
			end
		end
		table.sort(us)
		table.sort(vs)
		local minU, maxU, minV, maxV = us[1], us[#us], vs[1], vs[#vs]
		local measured = #round.measures > 0
		local left, areaW, areaH =
			if measured then 110 else 50, if measured then 450 else 520, if measured then 220 else 266
		local top = 86
		local k = math.min(areaW / (maxU - minU), areaH / (maxV - minV))
		local ox, oy =
			left + (areaW - (maxU - minU) * k) / 2 - minU * k,
			top + (areaH - (maxV - minV) * k) / 2 - minV * k
		local rows = 5
		local tableTop = H - rows * 62 - 16
		for id, p in round.places do
			local e = ends[id]
			local ax, ay, bx, by = ox + e[1] * k, oy + e[2] * k, ox + e[3] * k, oy + e[4] * k
			local long = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
			local line = UIKit.box(
				gui,
				(ax + bx) / 2,
				(ay + by) / 2,
				long,
				13,
				COLORS.soft,
				{ c = true, r = 3, rot = math.deg(math.atan2(by - ay, bx - ax)), z = 3 }
			)
			-- the number sits a little off the middle, so that it does not hide a crossing
			local f = if p.axis == "x" then 0.36 elseif p.axis == "z" then 0.9 else 0.5
			local cx, cy = ax + (bx - ax) * f, ay + (by - ay) * f
			local circle = UIKit.box(
				gui,
				cx,
				cy,
				44,
				44,
				COLORS.paper,
				{ c = true, rr = 0.5, z = 6, stroke = COLORS.line, sw = 3 }
			)
			local number =
				text(circle, 0, -1, 44, 44, tostring(id), { TextSize = 34, heavy = true, ZIndex = 7 })
			-- the table below: number, length, ends
			local col, row = (id - 1) // rows, (id - 1) % rows
			local cell = UIKit.box(
				gui,
				20 + col * 292,
				tableTop + row * 62,
				286,
				56,
				COLORS.line,
				{ r = 8, t = 0.93, z = 3 }
			)
			local badge = UIKit.box(
				cell,
				30,
				28,
				44,
				44,
				COLORS.paper,
				{ c = true, rr = 0.5, z = 4, stroke = COLORS.line, sw = 3 }
			)
			text(badge, 0, -1, 44, 44, tostring(id), { TextSize = 34, heavy = true, ZIndex = 5 })
			local value = text(
				cell,
				62,
				0,
				116,
				56,
				if p.hidden then "" else tostring(p.len),
				{ TextSize = 50, bold = true, ZIndex = 4 }
			)
			-- the ends: yellow plates or black caps, like on the real thing
			UIKit.box(cell, 192, 23, 74, 10, COLORS.line, { z = 4 })
			for i = 0, 1 do
				if p.ends == "plate" then
					UIKit.box(cell, 188 + i * 74, 10, 9, 36, COLORS.plate, { z = 5, r = 2 })
				else
					UIKit.box(cell, 186 + i * 74, 21, 13, 14, COLORS.black, { z = 5, r = 2 })
				end
			end
			local tick = UIKit.box(cell, 0, 0, 286, 56, COLORS.green, { r = 8, t = 0.45, z = 3 })
			tick.Visible = false
			marks[id] =
				{ line = line, circle = circle, number = number, cell = cell, tick = tick, value = value }
		end
		-- the free cell explains the ends
		if #round.places == 9 then
			text(
				gui,
				312,
				tableTop + 4 * 62,
				286,
				30,
				"yellow: end plate",
				{ TextSize = 27, TextColor3 = COLORS.plate }
			)
			text(
				gui,
				312,
				tableTop + 4 * 62 + 28,
				286,
				30,
				"black: open end",
				{ TextSize = 27, TextColor3 = COLORS.line }
			)
		else
			text(
				gui,
				312,
				tableTop + 2 * 62,
				286,
				40,
				"yellow: end plate",
				{ TextSize = 30, TextColor3 = COLORS.plate }
			)
			text(
				gui,
				312,
				tableTop + 2 * 62 + 42,
				286,
				40,
				"black: open end",
				{ TextSize = 30, TextColor3 = COLORS.line }
			)
			text(
				gui,
				312,
				tableTop + 3 * 62 + 42,
				286,
				60,
				"bolts: 45 Nm",
				{ TextSize = 34, bold = true, TextColor3 = COLORS.line }
			)
		end
		if measured then
			local y = tableTop - 34
			local x1, x2 = ox + minU * k, ox + maxU * k
			UIKit.box(gui, (x1 + x2) / 2, y, x2 - x1, 4, COLORS.yellow, { c = true, z = 3 })
			UIKit.box(gui, x1, y, 4, 30, COLORS.yellow, { c = true, z = 3 })
			UIKit.box(gui, x2, y, 4, 30, COLORS.yellow, { c = true, z = 3 })
			local plate = UIKit.box(gui, (x1 + x2) / 2, y, 236, 46, COLORS.paper, { c = true, z = 4 })
			text(
				plate,
				0,
				-2,
				236,
				46,
				`8 + 9 = {round.measures[1].value}`,
				{ TextSize = 40, bold = true, TextColor3 = COLORS.yellow, ZIndex = 5 }
			)
			-- the height as a small sum of three profiles
			local h = areaH * 0.86
			local hy = top + 14
			UIKit.box(gui, 78, hy + h / 2, 4, h, COLORS.yellow, { c = true, z = 3 })
			UIKit.box(gui, 78, hy, 26, 4, COLORS.yellow, { c = true, z = 3 })
			UIKit.box(gui, 78, hy + h, 26, 4, COLORS.yellow, { c = true, z = 3 })
			for i, words in { "80", "leg", "80" } do
				local at = if i == 1 then 16 elseif i == 2 then h / 2 else h - 16
				local label = UIKit.box(gui, 78, hy + at, 74, 34, COLORS.paper, { c = true, z = 4 })
				text(
					label,
					0,
					-2,
					74,
					34,
					words,
					{ TextSize = 32, bold = true, TextColor3 = COLORS.yellow, ZIndex = 5 }
				)
			end
			text(
				gui,
				22,
				hy + h + 4,
				116,
				44,
				"= " .. round.measures[2].value,
				{ TextSize = 38, bold = true, TextColor3 = COLORS.yellow, ZIndex = 5 }
			)
			-- coffee
			for id, p in round.places do
				if p.hidden then
					local col, row = (id - 1) // rows, (id - 1) % rows
					local x, cy = 20 + col * 292 + 122, tableTop + row * 62 + 28
					local function blot(bx: number, by: number, wide: number, high: number)
						local turned = if wide > 120 then id * 3 - 20 else 0
						UIKit.box(
							gui,
							bx,
							by,
							wide,
							high,
							COLORS.coffee,
							{ c = true, rr = 0.5, z = 8, t = 0.06, rot = turned }
						)
					end
					blot(x, cy, 124, 40)
					blot(x, cy, 104, 50)
					blot(x + 24, cy - 3, 70, 52)
					blot(x - 30, cy + 4, 50, 44)
				end
			end
			for i, at in { { 150, tableTop + 264, 164 }, { 432, tableTop + 16, 88 } } do
				for ring = 0, 2 do
					UIKit.box(gui, at[1], at[2], at[3] - ring * 9, at[3] - ring * 7, COLORS.coffee, {
						c = true,
						rr = 0.5,
						t = 1,
						z = 9,
						stroke = COLORS.coffee,
						sw = 5 - ring,
						st = 0.25 + ring * 0.2,
						rot = i * 20,
					})
				end
				UIKit.box(
					gui,
					at[1] + 104,
					at[2] - 40,
					16,
					16,
					COLORS.coffee,
					{ c = true, rr = 0.5, z = 9, t = 0.15 }
				)
				UIKit.box(
					gui,
					at[1] + 96,
					at[2] + 30,
					9,
					9,
					COLORS.coffee,
					{ c = true, rr = 0.5, z = 9, t = 0.15 }
				)
			end
		end
	end

	-- Profiles ------------------------------------------------------------------------------------------
	local bars: { Bar } = {}
	local pitch = rackW / #round.profiles
	for i, p in round.profiles do
		local long = p.len * K
		local prop = BoardKit.prop(board, "Profile" .. p.id)
		local metal = { Color = COLORS.profile, Material = METAL }
		local inner = if p.ends == "plate" then long - 0.16 else long - 0.12
		prop.add("Body", Vector3.new(side, inner, side), CFrame.new(), metal)
		-- grooves like on real aluminium profiles
		for face = 0, 3 do
			prop.add(
				"Groove" .. face,
				Vector3.new(side * 0.26, inner - 0.04, 0.02),
				CFrame.Angles(0, face * math.pi / 2, 0) * CFrame.new(0, 0, side / 2),
				{ Color = COLORS.groove }
			)
		end
		for e = -1, 1, 2 do
			if p.ends == "plate" then
				local w = math.min(side * 1.3, pitch - 0.03)
				prop.add(
					"End" .. e,
					Vector3.new(w, 0.08, side * 1.3),
					CFrame.new(0, e * (long / 2 - 0.04), 0),
					{ Color = COLORS.plate }
				)
			else
				prop.add(
					"End" .. e,
					Vector3.new(side * 1.02, 0.07, side * 1.02),
					CFrame.new(0, e * (long / 2 - 0.035), 0),
					{ Color = COLORS.cap }
				)
			end
		end
		local x = rackX - rackW / 2 + (i - 0.5) * pitch
		local place = CFrame.new(x, rackY + long / 2 + 0.02, 1.5)
		local label: BasePart? = nil
		if info.labels then
			local tag = prop.add(
				"Tag",
				Vector3.new(pitch - 0.06, 0.46, 0.04),
				CFrame.new(0, long / 2 + 0.32, 0),
				{ Color = COLORS.white }
			)
			local gui = BoardKit.screen(tag, 160, math.round(160 * 0.46 / (pitch - 0.06)), 0.2)
			text(
				gui,
				0,
				-2,
				160,
				160 * 0.46 / (pitch - 0.06),
				tostring(p.len),
				{ TextSize = 72, heavy = true, TextColor3 = COLORS.ink }
			)
			label = tag
		end
		bars[i] = {
			p = p,
			prop = prop,
			home = place,
			at = place,
			mode = "rack",
			wait = 0,
			stuck = false,
			label = label,
			pop = 0,
		}
		prop.pose(place)
	end

	-- measuring tape for the profile under the mouse
	local tape = part("Tape", 0.2, 1, 0.04, 0, 0, 0, { Color = COLORS.yellow, Transparency = 1 })
	local tapeCase = part("TapeCase", 0.62, 0.5, 0.4, 0, 0, 0, { Color = COLORS.red, Transparency = 1 })
	local sign = part("Sign", 2.3, 0.86, 0.05, 0, 0, 0, { Color = COLORS.ink, Transparency = 1 })
	local signGui = BoardKit.screen(sign, 230, 86)
	local signBack = UIKit.box(signGui, 0, 0, 230, 86, COLORS.ink, { r = 14, stroke = COLORS.yellow, sw = 5 })
	local signText = text(signBack, 0, -3, 230, 86, "", { TextSize = 62, heavy = true })
	signGui.Enabled = false
	local tapeLong = 0
	local signTime = 0

	-- Ghosts of the open places ----------------------------------------------------------------------------
	local ghosts: { BasePart } = {}
	local flags: { { part: BasePart, back: Frame } } = {}
	for id, p in round.places do
		ghosts[id] = part(
			"Ghost" .. id,
			side * 0.96,
			p.len * K - 0.04,
			side * 0.96,
			0,
			-60,
			0,
			{ Color = COLORS.white, Material = NEON, Transparency = 1 }
		)
		local flag = part("Flag" .. id, 0.7, 0.7, 0.03, 0, -60, 0, { Color = COLORS.paper, Transparency = 1 })
		local gui = BoardKit.screen(flag, 100, 100)
		local back = UIKit.box(gui, 6, 6, 88, 88, COLORS.paper, { rr = 0.5, stroke = COLORS.white, sw = 6 })
		text(back, 0, -3, 88, 88, tostring(id), { TextSize = 74, heavy = true })
		flags[id] = { part = flag, back = back }
	end

	-- Gauge ---------------------------------------------------------------------------------------------------
	-- the big dial: torque while bolting, wobble at the end
	local gauge = BoardKit.prop(board, "Gauge")
	gauge.add(
		"Rim",
		Vector3.new(0.3, 3.7, 3.7),
		CFrame.new(0, 0, -0.1) * FACE,
		{ Shape = ROUND, Color = COLORS.red }
	)
	gauge.add(
		"Case",
		Vector3.new(0.34, 3.4, 3.4),
		CFrame.new(0, 0, -0.08) * FACE,
		{ Shape = ROUND, Color = COLORS.ink }
	)
	local glass = gauge.add("Glass", Vector3.new(3.2, 3.2, 0.02), CFrame.new(0, 0, 0.1), { Transparency = 1 })
	local dialGui = BoardKit.screen(glass, 400, 400)
	local dial = UIKit.box(dialGui, 0, 0, 400, 400, hex("#12161B"), { rr = 0.5 })
	local ticks: { { frame: Frame, at: number } } = {}
	for i = 0, 40 do
		local nm = i * 2.5
		local holder =
			UIKit.box(dial, 200, 200, 4, 372, COLORS.white, { c = true, t = 1, rot = -130 + nm * 2.6 })
		local big = i % 4 == 0
		ticks[i + 1] =
			{ frame = UIKit.box(holder, -3, 0, 11, if big then 44 else 32, COLORS.soft, { r = 3 }), at = nm }
	end
	local needle = UIKit.box(dial, 200, 200, 10, 330, COLORS.white, { c = true, t = 1, z = 3 })
	UIKit.box(needle, 0, 0, 10, 178, COLORS.white, { r = 5, z = 3 })
	UIKit.box(dial, 200, 200, 46, 46, COLORS.red, { c = true, rr = 0.5, z = 4 })
	local dialText = text(dial, 100, 246, 200, 70, "", { TextSize = 60, heavy = true, ZIndex = 5 })
	local dialUnit =
		text(dial, 100, 306, 200, 44, "Nm", { TextSize = 38, TextColor3 = COLORS.soft, ZIndex = 5 })
	local gaugeHome = CFrame.new(0.15, 2.55, 0.4)
	local gaugeAt, gaugeSize = gaugeHome, 1
	local needleSpring = BoardKit.spring(0, 220, 16)
	part("GaugeChain", 0.08, 3, 0.08, -1.2, 5.6, 0.2, { Color = COLORS.steel, Material = METAL })
	part("GaugeChain", 0.08, 3, 0.08, 1.5, 5.6, 0.2, { Color = COLORS.steel, Material = METAL })
	local function paintDial(g: Logic.BoltGroup?)
		for _, tick in ticks do
			local tone = hex("#5A6675")
			if g then
				if tick.at > g.nm + g.half then
					tone = COLORS.red
				elseif tick.at >= g.nm - g.half then
					tone = COLORS.green
				end
			end
			tick.frame.BackgroundColor3 = tone
		end
	end
	paintDial(nil)

	-- Bolts ---------------------------------------------------------------------------------------------------------
	local PLATE = math.max(300 * K, 1.5)
	local bolts: { Bolt } = {}
	local plates: { { prop: BoardKit.Prop, group: number, pop: BoardKit.Spring } } = {}
	local oldBolts: { { prop: BoardKit.Prop, joint: number, spot: CFrame, turn: number } } = {}
	local function plateFrame(group: number): CFrame
		return desk * CFrame.new(toStuds(round.groups[group].at) + Vector3.new(0, 0, 0.05))
	end
	local function boltSpot(bolt: number): CFrame
		local s = PLATE * 0.3
		return CFrame.new(if bolt == 1 or bolt == 4 then -s else s, if bolt <= 2 then s else -s, 0.06)
	end
	local wrench = BoardKit.prop(board, "Wrench")
	wrench.add(
		"Socket",
		Vector3.new(0.34, 0.5, 0.5),
		CFrame.new(0, 0, 0.42) * FACE,
		{ Shape = ROUND, Color = COLORS.steel, Material = METAL }
	)
	wrench.add(
		"Head",
		Vector3.new(0.3, 0.62, 0.62),
		CFrame.new(0, 0, 0.66) * FACE,
		{ Shape = ROUND, Color = COLORS.dark, Material = METAL }
	)
	wrench.add(
		"Bar",
		Vector3.new(0.18, 2.1, 0.16),
		CFrame.new(0, -1.2, 0.66),
		{ Color = COLORS.steel, Material = METAL }
	)
	wrench.add("Collar", Vector3.new(0.27, 0.2, 0.24), CFrame.new(0, -2.05, 0.66), { Color = COLORS.black })
	wrench.add("Grip", Vector3.new(0.3, 1.2, 0.28), CFrame.new(0, -2.75, 0.66), { Color = COLORS.red })
	local wrenchAt = CFrame.new(0, -60, 0)
	wrench.pose(wrenchAt)
	local zoomed = false

	local held: Bar? = nil
	local hovered: Bar? = nil
	local target: number? = nil
	local turning: number? = nil
	local stroke = 0
	local finale: () -> ()

	local function pick(list: { string }): string
		return list[math.random(1, #list)]
	end
	local function counted()
		steps += 1
		quiet = 0
		ctx.progress(math.min(steps / stepsAll, 1))
	end
	local function left(): number
		local count = 0
		for _, p in round.places do
			if not p.profile then
				count += 1
			end
		end
		return count
	end

	local function startBolts()
		local group = round.group
		local g = round.groups[group]
		local prop = BoardKit.prop(board, "Joint" .. group)
		prop.add(
			"Plate",
			Vector3.new(PLATE, PLATE, 0.1),
			CFrame.new(),
			{ Color = COLORS.plate, Material = METAL }
		)
		prop.add(
			"Rib",
			Vector3.new(PLATE * 0.12, PLATE * 0.9, 0.05),
			CFrame.new(0, 0, 0.06),
			{ Color = hex("#D58E14"), Material = METAL }
		)
		table.insert(plates, { prop = prop, group = group, pop = BoardKit.spring(0.05, 240, 14) })
		plates[#plates].pop.goal = 1
		for i = 1, 4 do
			local bolt = BoardKit.prop(board, "Bolt" .. i)
			local s = PLATE * 0.24
			bolt.add(
				"Washer",
				Vector3.new(0.05, s * 1.24, s * 1.24),
				CFrame.new(0, 0, 0.02) * FACE,
				{ Shape = ROUND, Color = COLORS.steel, Material = METAL }
			)
			for k = 0, 2 do
				bolt.add(
					"Hex" .. k,
					Vector3.new(s, s * 0.577, 0.18),
					CFrame.new(0, 0, 0.12) * CFrame.Angles(0, 0, k * math.pi / 3),
					{ Color = COLORS.profile, Material = METAL }
				)
			end
			bolt.add(
				"Shaft",
				Vector3.new(0.6, s * 0.5, s * 0.5),
				CFrame.new(0, 0, -0.24) * FACE,
				{ Shape = ROUND, Color = COLORS.steel, Material = METAL }
			)
			bolt.add(
				"Dot",
				Vector3.new(s * 0.16, s * 0.34, 0.03),
				CFrame.new(0, s * 0.26, 0.215),
				{ Color = COLORS.red }
			)
			local glow = bolt.add(
				"Glow",
				Vector3.new(0.03, s * 1.6, s * 1.6),
				CFrame.new(0, 0, 0.005) * FACE,
				{ Shape = ROUND, Color = COLORS.white, Material = NEON, Transparency = 1 }
			)
			bolts[i] = { prop = bolt, turn = i * 0.7, out = BoardKit.spring(1.6, 200, 15), glow = glow }
			bolts[i].out.goal = 0.34
		end
		turn.goal = if group == 2 and ctx.level == 2 then rad(-8) else rad(6)
		paintDial(g)
		zoomed = true
		Bus.fire("Sound", "locked")
		ctx.status(string.format(TEXT.bolts, g.nm))
		-- camera close to the joint, but only when the table has turned
		local after = CFrame.new(0.15, tableY + 0.16, 2.2) * CFrame.Angles(0, turn.goal, 0)
		local spot = (after * CFrame.new(toStuds(g.at))).Position
		local size = workspace.CurrentCamera.ViewportSize
		local far = PLATE * 3.25 * math.max(1, 1.7 / (size.X / math.max(size.Y, 1)))
		ctx.camera(
			board.at * CFrame.new(spot.X + PLATE * 0.62, spot.Y + PLATE * 0.16, spot.Z + far),
			if still then 0 else 0.9
		)
	end
	local function endBolts()
		zoomed = false
		for i, bolt in bolts do
			table.insert(
				oldBolts,
				{ prop = bolt.prop, joint = #plates, spot = boltSpot(i), turn = bolt.turn }
			)
			bolt.prop.model.Name = "Done"
			bolt.glow.Transparency = 1
		end
		table.clear(bolts)
		plates[#plates].pop.goal = 0.6 -- it was only big for the close look
		paintDial(nil)
		turn.goal = yaw
		ctx.camera(home, if still then 0 else 0.9)
	end

	-- Hand --------------------------------------------------------------------------------------------------------------
	local function mouse2d(): Vector2
		local at = board.hit(2)
		return BoardKit.toStage(ctx, board, Vector3.new(at.X, at.Y, 2))
	end
	local function barUnder(): Bar?
		local at = board.hit(1.5 + side / 2)
		for _, bar in bars do
			if bar.mode == "rack" and not bar.p.used then
				local long = bar.p.len * K
				if
					math.abs(at.X - bar.home.X) < pitch / 2
					and math.abs(at.Y - bar.home.Y) < long / 2 + (if info.labels then 0.55 else 0.15)
				then
					return bar
				end
			end
		end
		return nil
	end
	local function boltUnder(): number?
		if not zoomed or not round.bolting then
			return nil
		end
		local frame = plateFrame(round.group)
		local from, to = board.pointer()
		local a, b = frame:PointToObjectSpace(from), frame:VectorToObjectSpace(to)
		local p = a + b * (if math.abs(b.Z) < 1e-4 then 0 else (0.2 - a.Z) / b.Z)
		local best, far = nil :: number?, PLATE * (if gloves then 0.34 else 0.24)
		for i = 1, 4 do
			local spot = boltSpot(i).Position
			local d = math.sqrt((p.X - spot.X) ^ 2 + (p.Y - spot.Y) ^ 2)
			if d < far then
				best, far = i, d
			end
		end
		return best
	end
	-- the open place whose line is nearest to the mouse on the screen
	local function placeUnder(): number?
		local m = mouse2d()
		local best, far = nil :: number?, if gloves then 120 else 74
		for _, id in Logic.open(round) do
			local frame = placeFrame(id)
			local half = round.places[id].len * K / 2
			local a = BoardKit.toStage(ctx, board, (frame * CFrame.new(0, -half, 0)).Position)
			local b = BoardKit.toStage(ctx, board, (frame * CFrame.new(0, half, 0)).Position)
			local way = b - a
			local t = math.clamp((m - a):Dot(way) / math.max(way:Dot(way), 1), 0, 1)
			local d = (a + way * t - m).Magnitude
			if d < far then
				best, far = id, d
			end
		end
		return best
	end
	local function showSign(words: string, at: Vector3, tone: Color3, seconds: number, size: number?)
		signText.Text = words
		local stroke2 = signBack:FindFirstChildOfClass("UIStroke")
		if stroke2 then
			stroke2.Color = tone
		end
		local k = size or 1
		sign.Size = Vector3.new(2.3, 0.86, 0.05) * k
		sign.CFrame = board.at * CFrame.new(at)
		signGui.Enabled = true
		signTime = seconds
	end

	local function flash(bar: Bar, tone: Color3?)
		bar.prop.parts.Body.Color = tone or COLORS.profile
		bar.prop.parts.Body.Material = if tone then NEON else METAL
	end
	local function drop()
		local bar = held
		if not bar then
			return
		end
		held = nil
		local id = target
		target = nil
		bar.mode = "rack"
		if not id then
			Bus.fire("Sound", "step")
			return
		end
		local answer, off = Logic.fit(round, id, bar.p)
		if answer == "ok" then
			bar.mode, bar.place, bar.stuck, bar.pop = "built", id, false, 1
			if bar.label then
				bar.label.Transparency = 1
				local gui = bar.label:FindFirstChildOfClass("SurfaceGui")
				if gui then
					gui:Destroy()
				end
			end
			marks[id].tick.Visible = true
			marks[id].value.Text = tostring(bar.p.len)
			counted()
			ctx.good(if left() % 2 == 0 then pick(TEXT.good) else nil)
			ctx.after(0.14, function()
				Bus.fire("Sound", "plug")
				local frame, half = placeFrame(id), bar.p.len * K / 2
				for e = -1, 1, 2 do
					spark((frame * CFrame.new(0, e * half, 0)).Position, {
						count = 8,
						size = 6,
						speed = 220,
						life = 0.45,
						colors = { COLORS.yellow, COLORS.white, hex("#FF9A3D") },
					})
				end
			end)
			if round.bolting then
				busy = true
				ctx.after(0.7, function()
					busy = false
					startBolts()
				end)
			else
				ctx.status(if left() == 1 then TEXT.last else string.format(TEXT.left, left()))
			end
		else
			bar.mode, bar.place, bar.wait = "wrong", id, 1.05
			flash(bar, hex("#FF5A6E"))
			ctx.after(0.3, function()
				flash(bar, nil)
			end)
			local frame = placeFrame(id)
			local tip = (frame * CFrame.new(0, round.places[id].len * K / 2, 0)).Position
			if answer == "ends" then
				ctx.mistake(if round.places[id].ends == "plate" then TEXT.plate else TEXT.open)
			else
				ctx.mistake(string.format(if off > 0 then TEXT.long else TEXT.short, math.abs(off)))
				showSign(
					(if off > 0 then "+" else "") .. off,
					Vector3.new(tip.X, math.min(tip.Y + 0.8, 3), tip.Z + 1.2),
					COLORS.red,
					1.2
				)
			end
		end
	end

	local function release()
		local bolt = turning
		if not bolt then
			return
		end
		turning = nil
		local g = round.groups[round.group]
		local answer = Logic.release(round, bolt)
		local spot = (plateFrame(round.group) * boltSpot(bolt)).Position
		if answer == "under" then
			ctx.status(TEXT.under)
			Bus.fire("Sound", "step")
			return
		elseif answer == "over" then
			bolts[bolt].out.value, bolts[bolt].out.goal = 2.2, 0.34
			Bus.fire("Sound", "locked")
			spark(
				spot + Vector3.new(0, 0, 0.3),
				{ count = 16, colors = { COLORS.red, COLORS.steel }, size = 8 }
			)
			ctx.mistake(TEXT.over)
			return
		end
		counted()
		Bus.fire("Sound", "plug")
		bolts[bolt].out.goal = 0
		spark(
			spot + Vector3.new(0, 0, 0.4),
			{ count = 12, colors = { COLORS.green, COLORS.white }, size = 7, speed = 240 }
		)
		ctx.good(pick(TEXT.tight))
		if answer == "slip" then
			local slipped = g.slipped :: number
			ctx.after(0.45, function()
				bolts[slipped].out.goal = 0.5
				bolts[slipped].out.speed = 9
				Bus.fire("Sound", "buzz")
				ctx.status(TEXT.slip)
			end)
		elseif answer == "group" or answer == "all" then
			busy = true
			ctx.after(0.65, function()
				endBolts()
				if answer == "all" then
					ctx.after(0.8, finale)
				else
					ctx.status(TEXT.group)
					ctx.after(0.5, function()
						busy = false
					end)
				end
			end)
		end
	end

	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if busy or input.UserInputType ~= Enum.UserInputType.MouseButton1 or held or turning then
			return
		end
		if round.bolting then
			local bolt = boltUnder()
			if not bolt then
				return
			end
			local answer = Logic.press(round, bolt)
			if answer == "ok" then
				turning = bolt
				Bus.fire("Sound", "click")
			elseif answer == "order" then
				bolts[bolt].out.speed = 6
				ctx.mistake(TEXT.order)
			elseif answer == "other" then
				ctx.status(TEXT.other)
				Bus.fire("Sound", "buzz")
			end
			return
		end
		local bar = barUnder()
		if bar then
			held = bar
			bar.mode = "hand"
			Bus.fire("Sound", "click")
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			drop()
			release()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		if held then
			held.mode = "rack"
			held, target = nil, nil
		end
		-- no punishment for a phone call: the bolt just waits
		turning = nil
	end)

	-- Every frame ----------------------------------------------------------------------------------------------------------
	local function poseBar(bar: Bar, delta: number)
		local goal, rate = bar.home, 13
		local long = bar.p.len * K
		if bar.mode == "hand" then
			rate = 22
			local at = board.hit(HELD)
			goal = CFrame.new(at.X, at.Y, HELD)
			if target then
				-- already in its direction and close to its place, so that the eye can compare
				local place = placeFrame(target)
				goal = place + Vector3.new(0, 0.18, 0.62)
			else
				local lean = math.clamp((at.X - bar.at.X) * 8, -22, 22)
				goal *= CFrame.Angles(0, 0, rad(-lean))
			end
		elseif bar.mode == "built" and bar.place then
			rate = 26
			goal = placeFrame(bar.place)
			if not bar.stuck and (bar.at.Position - goal.Position).Magnitude < 0.05 then
				bar.stuck = true
			end
			if bar.stuck then
				rate = 1e4
			end
		elseif bar.mode == "wrong" and bar.place then
			rate = 24
			local place = round.places[bar.place]
			-- one end sits right, so the other one tells the story
			goal = placeFrame(bar.place) * CFrame.new(0, (bar.p.len - place.len) * K / 2, 0)
			goal += Vector3.new(0, 0.05 + math.sin(clock * 45) * 0.02, 0.1)
			bar.wait -= delta
			if bar.wait <= 0 then
				bar.mode, bar.place = "rack", nil
				Bus.fire("Sound", "step")
			end
		elseif hovered == bar then
			goal *= CFrame.new(0, 0.12, 0.55)
		end
		local share = if still then 1 else 1 - math.exp(-rate * delta)
		bar.at = bar.at:Lerp(goal, share)
		bar.pop = math.max(bar.pop - delta * 4, 0)
		bar.prop.pose(bar.at)
		if bar.label and bar.mode ~= "built" then
			-- the label stays upright and readable
			local lying = math.abs(bar.at.UpVector.Y) < 0.7
			bar.prop.move(
				"Tag",
				CFrame.new(0, if lying then 0 else long / 2 + 0.32, if lying then 0.5 else 0)
					* (if lying then bar.at.Rotation:Inverse() else CFrame.new())
			)
		end
	end

	local function sawtooth(t: number): number
		return (t % 1) * (if t % 1 < 0.7 then 1 / 0.7 else 0)
			+ (if t % 1 >= 0.7 then (1 - t % 1) / 0.3 else 0)
	end
	local clicks = 0
	local function poseBolts(delta: number)
		for _, plate in plates do
			plate.prop.pose(plateFrame(plate.group), math.max(BoardKit.step(plate.pop, delta), 0.05))
		end
		for _, old in oldBolts do
			local k = plates[old.joint].pop.value
			local at = old.spot - old.spot.Position + old.spot.Position * k
			old.prop.pose(plateFrame(old.joint) * at * CFrame.Angles(0, 0, old.turn), k)
		end
		if #bolts == 0 then
			wrenchAt = wrenchAt:Lerp(CFrame.new(4, -14, 6), 1 - math.exp(-5 * delta))
			wrench.pose(wrenchAt)
			return
		end
		local g = round.groups[#plates]
		local under = turning or boltUnder()
		local hint = tonumber(string.match(Logic.next(round), "^bolt:(%d)") or "")
		local help = not ctx.exam and (ctx.level == 1 or quiet > 10)
		for i, bolt in bolts do
			if turning == i then
				local before = g.torque[i]
				local broken = Logic.turn(round, i, delta)
				bolt.turn -= delta * 3.4
				bolt.out.goal = 0.34 * math.clamp(1 - g.torque[i] / g.nm, 0, 1)
				stroke += delta * 2.6
				if math.floor(g.torque[i] / 9) > math.floor(before / 9) then
					clicks += 1
					Bus.fire("Sound", "step")
				end
				if broken then
					release()
				end
			end
			local wiggle = if g.slipped == i
					and not g.tight[i]
					and not still
				then math.sin(clock * 16) * 0.08
				else 0
			bolt.prop.pose(
				plateFrame(#plates)
					* boltSpot(i)
					* CFrame.new(0, 0, math.max(BoardKit.step(bolt.out, delta), 0) * PLATE * 0.4)
					* CFrame.Angles(wiggle, wiggle, bolt.turn)
			)
			local tone = if g.tight[i] then COLORS.green elseif under == i then COLORS.white else COLORS.yellow
			bolt.glow.Color = tone
			bolt.glow.Transparency = if g.tight[i]
				then 0.1
				elseif under == i then 0.05
				elseif help and hint == i then 0.25 + 0.35 * math.sin(clock * 6)
				else 1
		end
		if under and not (g.tight[under] and not turning) then
			local spot = plateFrame(#plates) * boltSpot(under)
			local swing = if turning then -20 - 48 * sawtooth(stroke) else -20
			local goal = spot
				* CFrame.new(0, 0, bolts[under].out.value * PLATE * 0.4)
				* CFrame.Angles(0, 0, rad(swing))
			wrenchAt = wrenchAt:Lerp(goal, 1 - math.exp(-(if turning then 40 else 18) * delta))
		else
			local rest = plateFrame(#plates)
				* CFrame.new(-PLATE * 1.35, PLATE * 0.1, 0.4)
				* CFrame.Angles(0, 0, rad(-12))
			wrenchAt = wrenchAt:Lerp(rest, 1 - math.exp(-9 * delta))
		end
		wrench.pose(wrenchAt, PLATE / 1.9)
	end

	local tint: { [number]: string } = {}
	local function paintPlaces()
		local open = Logic.open(round)
		local first = open[1]
		local pulse = 0.5 + 0.5 * math.sin(clock * 4.5)
		for id, p in round.places do
			local isOpen = table.find(open, id) ~= nil and not busy
			local ghost, flag = ghosts[id], flags[id]
			local how = if p.profile
				then "done"
				elseif target == id then "target"
				elseif isOpen and id == first then "first"
				elseif isOpen then "open"
				else "closed"
			if isOpen or tint[id] ~= how then
				local frame = placeFrame(id)
				ghost.CFrame = board.at * frame
				ghost.Transparency = if how == "target"
					then 0.35
					elseif how == "first" then 0.55 + 0.2 * pulse
					elseif how == "open" then 0.86
					else 1
				ghost.Color = if how == "target" then COLORS.yellow else hex("#7FB8FF")
				local shown = isOpen and not (held and target == id)
				local gui = flag.part:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui
				gui.Enabled = shown
				local up = if p.axis == "y" then 0 else 0.1
				-- flags of the feet sit at their front end, or they hide behind the legs
				local along = if p.axis == "z"
					then p.len * K * 0.42
					elseif p.axis == "x" then -p.len * K * 0.16
					else 0
				local spot = (frame * CFrame.new(0, along, 0)).Position
				flag.part.CFrame = board.at * CFrame.new(spot.X, spot.Y + up, spot.Z + 0.6)
				flag.back.BackgroundColor3 = if how == "first" or how == "target"
					then COLORS.red
					else COLORS.paper
			end
			if tint[id] ~= how then
				tint[id] = how
				local mark = marks[id]
				local tone = if how == "done"
					then COLORS.green
					elseif how == "closed" then COLORS.soft
					elseif how == "open" then COLORS.line
					else COLORS.yellow
				mark.line.BackgroundColor3 = tone
				mark.circle.BackgroundColor3 = if how == "done"
					then hex("#1C8A50")
					elseif how == "first" or how == "target" then COLORS.red
					else COLORS.paper
				mark.cell.BackgroundColor3 = if how == "first" or how == "target"
					then COLORS.yellow
					else COLORS.line
				mark.cell.BackgroundTransparency = if how == "first" or how == "target" then 0.62 else 0.93
			end
		end
	end

	ctx.every(function(delta: number)
		clock += delta
		quiet += delta
		if still then
			BoardKit.set(turn, turn.goal)
		end
		BoardKit.step(turn, delta)
		shiver = math.max(shiver - delta * 0.7, 0)
		poseDesk()
		if held then
			local now = placeUnder()
			if now ~= target then
				target = now
				if now then
					Bus.fire("Sound", "step")
				end
			end
		end
		if not held and not round.bolting then
			local now = if busy then nil else barUnder()
			if now ~= hovered then
				hovered = now
				tapeLong = 0
				if now then
					Bus.fire("Sound", "step")
				end
			end
		else
			hovered = nil
		end
		for _, bar in bars do
			poseBar(bar, delta)
		end
		-- the tape runs along the profile and shows its length
		local measured = hovered
		if measured and not info.labels then
			local long = measured.p.len * K
			tapeLong = if still then long else math.min(tapeLong + delta * 26, long)
			local x, z = measured.at.X, measured.at.Z + side / 2 + 0.05
			tape.Transparency, tapeCase.Transparency = 0, 0
			tape.Size = Vector3.new(0.17, math.max(tapeLong, 0.05), 0.03)
			tape.CFrame = board.at * CFrame.new(x, measured.at.Y - long / 2 + tapeLong / 2, z)
			tapeCase.CFrame = board.at * CFrame.new(x, measured.at.Y - long / 2 - 0.2, z)
			local mm = math.round(tapeLong / K / 10) * 10
			showSign(
				tostring(mm),
				Vector3.new(
					math.clamp(x, rackX - 2.2, rackX + 2),
					measured.at.Y - long / 2 + math.max(tapeLong * 0.62, 0.6),
					z + 0.5
				),
				COLORS.yellow,
				0.05
			)
		else
			tape.Transparency, tapeCase.Transparency = 1, 1
		end
		signTime -= delta
		if signTime <= 0 then
			signGui.Enabled = false
		end
		paintPlaces()
		poseBolts(delta)

		-- the gauge comes along when the camera goes close
		local goal, size = gaugeHome, 1
		if zoomed then
			local spot = plateFrame(#plates).Position
			goal, size =
				CFrame.new(spot.X + PLATE * 1.42, spot.Y + PLATE * 0.1, spot.Z + 0.5), PLATE / 3.7 * 1.12
			local g = round.groups[#plates]
			local now = if turning then g.torque[turning] else 0
			needleSpring.goal = now
			local value = if turning then now elseif g.current then g.torque[g.current] else 0
			needleSpring.goal = value
			dialText.Text = tostring(math.round(value))
			dialText.TextColor3 = if value > g.nm + g.half
				then COLORS.red
				elseif value >= g.nm - g.half then COLORS.green
				else COLORS.white
			dialUnit.Text = `goal {g.nm} Nm`
			board.folder:SetAttribute("Torque", value)
			board.folder:SetAttribute("Zone", g.nm)
		elseif not busy then
			needleSpring.goal = 0
			dialText.Text, dialUnit.Text = tostring(left()), "to go"
			dialText.TextColor3 = COLORS.white
		end
		local share = if still then 1 else 1 - math.exp(-6 * delta)
		gaugeAt, gaugeSize = gaugeAt:Lerp(goal, share), gaugeSize + (size - gaugeSize) * share
		gauge.pose(gaugeAt, gaugeSize)
		needle.Rotation = -130 + BoardKit.step(needleSpring, delta) * 2.6
		board.folder:SetAttribute(
			"Next",
			if round.done then "done" elseif busy then "busy" else Logic.next(round)
		)
		if
			ctx.level == 3
			and not ctx.exam
			and quiet > 12
			and quiet < 12 + delta * 1.5
			and not round.bolting
		then
			ctx.status(TEXT.stain)
		end
	end)

	-- The test ----------------------------------------------------------------------------------------------------------------
	finale = function()
		ctx.status(TEXT.hammer)
		local mallet = BoardKit.prop(board, "Mallet")
		mallet.add(
			"Handle",
			Vector3.new(0.3, 3.4, 0.3),
			CFrame.new(0, 1.7, 0),
			{ Color = COLORS.wood, Material = Enum.Material.Wood }
		)
		mallet.add(
			"Head",
			Vector3.new(1.7, 0.95, 0.95),
			CFrame.new(0, 3.5, 0),
			{ Shape = ROUND, Color = COLORS.ink }
		)
		mallet.add(
			"Band",
			Vector3.new(0.3, 1, 1),
			CFrame.new(0, 3.5, 0),
			{ Shape = ROUND, Color = COLORS.red }
		)
		-- desk top: one board, or two on the corner desk
		local over = Logic.P * K
		local tops: { { part: BasePart, at: Vector3 } } = {}
		local thick = 0.2
		local topY = round.height * K + thick / 2
		local wood = { Color = hex("#E8E4DB") }
		local function top(w: number, d: number, x: number, z: number)
			local plate = part("DeskTop", w, thick, d, 0, -60, 0, wood)
			local edge = part("DeskEdge", w + 0.04, 0.07, d + 0.04, 0, -60, 0, { Color = COLORS.red })
			table.insert(tops, { part = plate, at = Vector3.new(x, topY, z) })
			table.insert(tops, { part = edge, at = Vector3.new(x, topY - thick / 2, z) })
		end
		local z0 = -zMiddle * K
		local depth = 760 * K
		top(round.width * K + over, depth, 0, z0)
		if ctx.level == 2 then
			local wing = round.places[9]
			local long = (wing.at.z + wing.len / 2 + 40) * K - depth / 2
			top(700 * K, long, wing.at.x * K, z0 + depth / 2 + long / 2)
		end
		local cup = BoardKit.prop(board, "Cup")
		local mug = CFrame.Angles(0, 0, math.pi / 2)
		cup.add("Mug", Vector3.new(0.6, 0.52, 0.52), mug, { Shape = ROUND, Color = COLORS.white })
		cup.add(
			"Coffee",
			Vector3.new(0.02, 0.42, 0.42),
			CFrame.new(0, 0.3, 0) * mug,
			{ Shape = ROUND, Color = COLORS.coffee }
		)
		cup.add("Band", Vector3.new(0.16, 0.54, 0.54), mug, { Shape = ROUND, Color = COLORS.red })
		cup.add("Ear", Vector3.new(0.12, 0.34, 0.1), CFrame.new(0.36, 0, 0), { Color = COLORS.white })
		cup.pose(CFrame.new(0, -60, 0))

		local leg = if ctx.level == 2 then 5 else (if ctx.level == 1 then 4 else 6)
		local time = 0
		local rang, slid, landed, zero = false, false, false, false
		paintDial(nil)
		dialText.Text, dialUnit.Text = "?", "wobble"
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function(delta: number)
			time += delta
			if not ctx.alive() then
				clock += delta
				shiver = math.max(shiver - delta * 0.7, 0)
				poseDesk()
			end
			local spot = placeFrame(leg).Position
			-- the mallet swings around its handle end, right of the leg
			local swing = if time < 0.42
				then 62 * math.sin(time / 0.42 * math.pi / 2)
				elseif time < 0.54 then 62 * (1 - (time - 0.42) / 0.12)
				else math.min((time - 0.54) * 110, 80)
			local away = if time > 0.9 then (time - 0.9) * 22 else 0
			mallet.pose(
				CFrame.new(spot.X + 0.86 + side / 2 + away, spot.Y - 3.4, spot.Z + 0.2)
					* CFrame.Angles(0, 0, rad(-swing))
			)
			if time >= 0.54 and not rang then
				rang = true
				shiver = 1
				Bus.fire("Sound", "coin")
				ctx.after(0.16, function()
					Bus.fire("Sound", "done")
				end)
				ctx.status(TEXT.ring)
				needleSpring.speed = 900
				local at = BoardKit.toStage(ctx, board, spot)
				spark(spot, { count = 14, colors = { COLORS.yellow, COLORS.white }, speed = 300 })
				if not still then
					for i = 0, 3 do
						ctx.after(i * 0.13, function()
							local ring = UIKit.box(
								ctx.stage,
								at.X,
								at.Y,
								30,
								30,
								COLORS.white,
								{ c = true, rr = 0.5, t = 1, stroke = COLORS.yellow, sw = 6, z = 40 }
							)
							UIKit.tween(ring, 0.8, { Size = UDim2.fromOffset(620, 620) })
							local line = ring:FindFirstChildOfClass("UIStroke")
							if line then
								UIKit.tween(line, 0.8, { Transparency = 1 })
							end
							ctx.after(0.82, function()
								ring:Destroy()
							end)
						end)
					end
				end
			end
			local slide = math.clamp((time - 1.35) / 0.55, 0, 1)
			if slide > 0 then
				if not slid then
					slid = true
					Bus.fire("Sound", "door")
				end
				local ease = 1 - (1 - slide) ^ 3
				for _, plate in tops do
					plate.part.CFrame = board.at
						* desk
						* CFrame.new(plate.at + Vector3.new((1 - ease) * 16, (1 - ease) * 1.1, 0))
				end
			end
			if slide >= 1 and not landed then
				landed = true
				Bus.fire("Sound", "plug")
			end
			local fall = math.clamp((time - 1.9) / 0.3, 0, 1)
			if fall > 0 then
				local x = if ctx.level == 3 then -round.width * K * 0.3 else round.width * K * 0.26
				cup.pose(desk * CFrame.new(x, topY + thick / 2 + 0.32 + (1 - fall * fall) * 4, z0 + 0.3))
			end
			if time > 2.25 and not zero then
				zero = true
				for _, tick in ticks do
					tick.frame.BackgroundColor3 = COLORS.green
				end
				dialText.Text, dialText.TextColor3, dialUnit.Text = "0.0", COLORS.green, "mm wobble"
				Bus.fire("Sound", "promotion")
				ctx.status(TEXT.wobble)
				for s = -1, 1, 2 do
					spark((desk * CFrame.new(s * round.width * K / 2, topY, z0)).Position, {
						count = 24,
						up = true,
						speed = 560,
						life = 1.2,
						size = 10,
						gravity = 700,
						colors = { COLORS.red, COLORS.white, COLORS.yellow },
					})
				end
			end
		end)
		ctx.cleanup(function()
			connection:Disconnect()
		end)
		if not still then
			ctx.after(1.9, function()
				ctx.camera(BoardKit.view(board, -0.7, 4.7), 1.2)
			end)
		end
		ctx.after(2.9, function()
			Bus.fire("Sound", "cheer")
		end)
		ctx.after(3.6, ctx.finish)
	end

	ctx.progress(0)
	ctx.status(TEXT.start[ctx.level])
end

return { play = play } :: TaskCtx.Task
