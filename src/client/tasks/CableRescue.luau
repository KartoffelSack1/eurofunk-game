--!strict
--[[
Cable Rescue: untangle the nest under a desk. Rules: shared/tasks/CableRescueLogic, models: CableRescueThings.
The Board is the wall under the desk. Plugs sit in sockets, cables hang between them, red knots show trouble.
For the robot: models Plug1.. (attributes Pin, State), parts Pin1.., Wool, Power; folder "Board" has the attributes
Plan ("plug>pin,..."), Knots, Moves, Stage, Late ("plug>pin"), Short ("plug>plug>length"), Cat ("nap" or "away").
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("CableRescueLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Things = require(script.Parent:WaitForChild("CableRescueThings"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = "Red knot: two cables lie on each other. Drag a plug to another socket.",
	next = "Desk two. The same person, with more hobbies.",
	rich = "Striped cables are short. Bolted plugs stay where they are.",
	cat = "The cat is on the line. She likes wool: roll the ball away.",
	knots = "%d knots left.",
	oneKnot = "One knot left. It knows it.",
	ready = "Everything is free. Power on!",
	catLast = "No knots left. Now convince the cat: roll the wool.",
	early = { "Pff. That was the fuse. %d knots left.", "Not yet! It smells warm. %d knots left." },
	snap = "Snap! That cable was shorter than your plan.",
	short = "Too far for the striped cable.",
	fixed = "That one is bolted to the wall. Since 1998.",
	held = "The cat is working here. Roll the wool away first.",
	hobby = "She has a new hobby.",
	late = "Somebody plugs in one more. 'Only for five minutes.'",
	free = { "Free!", "It breathes again.", "Straight as a ruler.", "One less.", "Tidy!", "Velcro. Finally." },
	left = "One cable is left over. Nobody knows. We keep it.",
}
local hex = Color3.fromHex
local C = {
	wall = hex("#36404D"),
	dot = hex("#252C35"),
	line = hex("#465262"),
	wood = hex("#8A5F3C"),
	woodDark = hex("#6B4729"),
	carpet = hex("#4A5A6E"),
	carpetDark = hex("#3C4A5C"),
	pin = hex("#566273"),
	pinIn = hex("#12161B"),
	steel = hex("#9AA2AD"),
	ink = hex("#15181C"),
	white = hex("#FFFFFF"),
	red = hex("#FF2E4D"),
	brand = hex("#E4003B"),
	green = hex("#3DD68C"),
	greenDark = hex("#239A60"),
	yellow = hex("#FFC83D"),
	orange = hex("#FF8A1F"),
	wool = hex("#E8478B"),
	woolDark = hex("#B52A66"),
}
local CABLES = {
	hex("#E9EDF2"),
	hex("#4FA3F7"),
	hex("#F2A33C"),
	hex("#C77DFF"),
	hex("#F5DC7A"),
	hex("#8A9099"),
	hex("#FF9EB1"),
	hex("#4FC9D6"),
	hex("#B98A62"),
	hex("#C9D3F5"),
	hex("#5F7FE8"),
	hex("#D9B8A0"),
	hex("#AEB6C0"),
	hex("#E7C2FF"),
}
local FAIRY = { hex("#FFD25E"), hex("#FF5E7E"), hex("#5EC8FF"), hex("#7CF08A"), hex("#FF9E4A") }
local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
local ROUND, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local PIECES = 12 -- of a cable
local BULBS = 9
local CAM_Y, CAM_FAR = 0.95, 4.85
local LEDGE = -5.98 -- top of the carpet
local COLUMN = 9.05 -- middle of the power column
local FACE = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder as a disc that looks at the player
local V = Vector3.new

type Rope = {
	cable: Logic.Cable,
	pieces: { BasePart },
	bulbs: { BasePart },
	straps: { BasePart },
	strap: BoardKit.Spring,
	base: { Color3 },
	green: BoardKit.Spring, -- 0 own colour, 1 free
	hot: BoardKit.Spring, -- pulled too far
	x: BoardKit.Spring, -- swing
	y: BoardKit.Spring,
	wave: BoardKit.Spring,
	layer: number,
	ends: { number }, -- last place of both ends
	free: boolean,
	praised: boolean,
	awake: boolean,
}
type View = {
	plug: Logic.Plug,
	thing: Things.Thing,
	m: BoardKit.Mover,
	halo: BasePart,
	glow: number,
}
type KnotView = { bits: { BasePart }, size: BoardKit.Spring, x: number, y: number, going: boolean }

local best: { [number]: number } = {} -- fewest moves over the plan in this session, per level

local function pick(ctx: TaskCtx.Ctx, list: { string }): string
	return list[ctx.random:NextInteger(1, #list)]
end

local function play(ctx: TaskCtx.Ctx)
	local rules = Logic.levels[ctx.level]
	local gloves = ctx.tools.MSol == true
	local still = ctx.reducedMotion
	local board = BoardKit.open(ctx, 6, 3.4, 2)
	local folder = board.folder
	ctx.camera(BoardKit.view(board, CAM_Y, CAM_FAR), 0.6)
	local function next01(): number
		return ctx.random:NextNumber()
	end

	local clock = 0
	local busy = true -- no input: something is built, or the final moment runs
	local stage = 0
	local puzzle: Logic.Puzzle
	local views: { View } = {}
	local ropes: { Rope } = {}
	local pins: { { ring: BasePart, hole: BasePart, glow: number } } = {}
	local knotViews: { [string]: KnotView } = {}
	local knots: { Logic.Knot } = {}
	local hovered: View? = nil
	local held: View? = nil
	local target: number? = nil
	local pulling = 0
	local powered = false
	local totalMoves, totalPlan = 0, 0
	local plate: Folder -- things of this puzzle

	local function part(name: string, size: Vector3, at: CFrame, props: { [string]: any }?): BasePart
		return BoardKit.part(board, name, size, at, props)
	end
	local function spark(x: number, y: number, z: number, how: any)
		local p = BoardKit.toStage(ctx, board, V(x, y, z))
		UIKit.burst(ctx.stage, p.X, p.Y, how)
	end

	-- The place under the desk ----------------------------------------------------------------
	local strip: BasePart
	local lamps: { PointLight } = {}
	do
		local wall = part("Wall", V(21.4, 12, 0.3), CFrame.new(0, 0, -0.15), { Color = C.wall })
		local gui = BoardKit.screen(wall, 1070, 600, 1)
		for i = 0, 20 do
			for k = 0, 10 do
				UIKit.box(gui, 35 + i * 50, 50 + k * 50, 9, 9, C.dot, { c = true, rr = 0.5 })
			end
		end
		part("Edge", V(0.12, 11.4, 0.34), CFrame.new(7.45, -0.2, 0.02), { Color = C.line })
		for k = -1, 1, 2 do
			part(
				"Leg",
				V(0.6, 12, 1.5),
				CFrame.new(k * 10.9, 0, 0.45),
				{ Color = C.wood, Material = Enum.Material.Wood }
			)
			part("LegFoot", V(0.7, 0.25, 1.7), CFrame.new(k * 10.9, -5.95, 0.45), { Color = C.ink })
		end
		part(
			"Desk",
			V(22.6, 0.62, 3),
			CFrame.new(0, 5.72, 1.1),
			{ Color = C.wood, Material = Enum.Material.Wood }
		)
		part("DeskEdge", V(22.6, 0.14, 0.06), CFrame.new(0, 5.5, 2.62), { Color = C.woodDark })
		part("Cover", V(22.4, 0.24, 0.3), CFrame.new(0, 5.3, 0.3), { Color = C.ink })
		strip = part("Strip", V(21, 0.1, 0.12), CFrame.new(0, 5.2, 0.5), { Color = C.brand, Material = NEON })
		part("Carpet", V(21.4, 0.3, 3.2), CFrame.new(0, LEDGE - 0.15, 1.6), {
			Color = C.carpet,
			Material = Enum.Material.Fabric,
		})
		part("CarpetEdge", V(21.4, 0.34, 0.12), CFrame.new(0, LEDGE - 0.17, 3.24), { Color = C.carpetDark })
		for i = 0, 2 do
			local lamp =
				part("WorkLight", V(0.2, 0.2, 0.2), CFrame.new(-9 + i * 9, 1, 13), { Transparency = 1 })
			local light = Instance.new("PointLight")
			light.Range, light.Brightness, light.Color = 34, 1.1, hex("#FFF3E4")
			light.Parent = lamp
			lamps[i + 1] = light
		end
		-- what lives down here
		for _ = 1, 5 do
			local x = ctx.random:NextNumber(-7, 6)
			local size = ctx.random:NextNumber(0.24, 0.5)
			part(
				"Dust",
				V(size, size, size),
				CFrame.new(x, LEDGE + size * 0.4, ctx.random:NextNumber(0.4, 1)),
				{
					Color = hex("#7C8490"),
					Material = Enum.Material.Fabric,
					Shape = BALL,
				}
			)
		end
		local px = ctx.random:NextNumber(-3, 3)
		part("Pen", V(1.5, 0.12, 0.12), CFrame.new(px, LEDGE + 0.06, 2.5) * CFrame.Angles(0, 0.35, 0), {
			Color = C.brand,
			Shape = ROUND,
		})
		part(
			"Cookie",
			V(0.12, 0.56, 0.56),
			CFrame.new(px + 3.4, LEDGE + 0.06, 2.4) * CFrame.Angles(0, 0, math.pi / 2),
			{
				Color = hex("#C98E4B"),
				Shape = ROUND,
			}
		)
	end

	-- The power column ------------------------------------------------------------------------
	local rocker = BoardKit.prop(board, "PowerSwitch")
	local rock = BoardKit.spring(-14, 420, 20)
	local rockerGlow: BasePart
	local knotLabel: TextLabel
	local moveLabel: TextLabel
	do
		part("Box", V(2.7, 3, 0.5), CFrame.new(COLUMN, 2.75, 0.25), { Color = C.ink })
		local screen =
			part("Counter", V(2.44, 2.74, 0.06), CFrame.new(COLUMN, 2.75, 0.52), { Color = hex("#0B0E12") })
		local gui = BoardKit.screen(screen, 244, 274)
		UIKit.box(gui, 0, 0, 244, 274, hex("#0B0E12")) -- stays dark in every light
		local function label(text: string, y: number, size: number, color: Color3): TextLabel
			return UIKit.label({
				Text = text,
				heavy = true,
				TextSize = size,
				TextColor3 = color,
				TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.new(1, 0, 0, size),
				Parent = gui,
			})
		end
		label("KNOTS", 14, 34, hex("#8A9099"))
		knotLabel = label("0", 42, 118, C.red)
		UIKit.box(gui, 122, 176, 200, 3, hex("#2B323B"), { c = true })
		label("MOVES", 188, 26, hex("#8A9099"))
		moveLabel = label("0", 212, 48, C.white)
		part("SwitchBox", V(2.7, 3.7, 0.5), CFrame.new(COLUMN, -1.15, 0.25), { Color = hex("#D5DAE0") })
		part("SwitchHole", V(1.7, 2.3, 0.12), CFrame.new(COLUMN, -0.85, 0.52), { Color = C.ink })
		for i = -1, 1, 2 do
			for k = -1, 1, 2 do
				part(
					"Screw",
					V(0.08, 0.2, 0.2),
					CFrame.new(COLUMN + i * 1.15, -1.15 + k * 1.65, 0.52) * FACE,
					{
						Color = C.steel,
						Material = METAL,
						Shape = ROUND,
					}
				)
			end
		end
		rocker.add("Body", V(1.5, 2.1, 0.42), CFrame.new(0, 0, 0.1), { Color = hex("#2B323B") })
		rockerGlow = rocker.add(
			"Glow",
			V(1.14, 0.3, 0.06),
			CFrame.new(0, 0.68, 0.32),
			{ Color = C.red, Material = NEON }
		)
		rocker.add(
			"Zero",
			V(0.06, 0.62, 0.62),
			CFrame.new(0, -0.5, 0.31) * FACE,
			{ Color = hex("#8A9099"), Shape = ROUND }
		)
		rocker.add("ZeroIn", V(0.08, 0.44, 0.44), CFrame.new(0, -0.5, 0.31) * FACE, {
			Color = hex("#2B323B"),
			Shape = ROUND,
		})
		local sign =
			part("PowerSign", V(2.2, 0.6, 0.04), CFrame.new(COLUMN, -2.5, 0.52), { Transparency = 1 })
		local signGui = BoardKit.screen(sign, 220, 60, 0.6)
		UIKit.label({
			Text = "POWER",
			heavy = true,
			TextSize = 36,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.new(1, 0, 0, 34),
			Parent = signGui,
		})
		UIKit.label({
			Text = "or press Space",
			bold = true,
			TextSize = 22,
			TextColor3 = hex("#565E69"),
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(0, 32),
			Size = UDim2.new(1, 0, 0, 24),
			Parent = signGui,
		})
		part("Power", V(2, 2.4, 0.1), CFrame.new(COLUMN, -0.85, 0.9), { Transparency = 1 })
	end
	local function poseRocker(delta: number)
		local angle = BoardKit.step(rock, delta)
		rocker.pose(CFrame.new(COLUMN, -0.85, 0.6) * CFrame.Angles(math.rad(angle), 0, 0))
	end
	poseRocker(0)

	-- Cables ----------------------------------------------------------------------------------
	local function makeRope(cable: Logic.Cable, count: number): Rope
		local rope: Rope = {
			cable = cable,
			pieces = {},
			bulbs = {},
			straps = {},
			strap = BoardKit.spring(0, 260, 14),
			base = {},
			green = BoardKit.spring(0, 90, 18),
			hot = BoardKit.spring(0, 200, 24),
			x = BoardKit.spring(0, 95, 5.5),
			y = BoardKit.spring(0, 120, 5.5),
			wave = BoardKit.spring(0, 210, 7),
			layer = (cable.id - 1) / count,
			ends = {},
			free = false,
			praised = false,
			awake = true,
		}
		local own = if cable.fairy then hex("#3C6B4A") else CABLES[(cable.color - 1) % #CABLES + 1]
		local thick = if cable.fairy then 0.13 else 0.21
		for i = 1, PIECES do
			rope.base[i] = if cable.length then (if i % 2 == 0 then C.yellow else hex("#2F3640")) else own
			local bit = part(
				"Cable" .. cable.id,
				V(1, thick, thick),
				CFrame.new(),
				{ Color = rope.base[i], Shape = ROUND }
			)
			bit.Parent = plate
			rope.pieces[i] = bit
		end
		if cable.fairy then
			for i = 1, BULBS do
				local bit = part("Bulb", V(0.34, 0.34, 0.34), CFrame.new(), {
					Color = FAIRY[(i - 1) % #FAIRY + 1]:Lerp(C.ink, 0.35),
					Shape = BALL,
				})
				bit.Parent = plate
				rope.bulbs[i] = bit
			end
		end
		for i = 1, 2 do
			local bit = part(
				"Velcro",
				V(0.4, 0.4, 0.4),
				CFrame.new(),
				{ Color = C.ink, Shape = ROUND, Transparency = 1 }
			)
			bit.Parent = plate
			rope.straps[i] = bit
		end
		return rope
	end
	-- the held plug is drawn closer to the player, its cable end stays on the wall under it
	local function endAt(view: View): (number, number)
		if view.plug.x and view.plug.y then
			return view.plug.x, view.plug.y
		end
		return view.m.x.value, view.m.y.value
	end
	local points: { Vector3 } = {}
	local function poseRope(rope: Rope, delta: number)
		local a, b = views[rope.cable.a], views[rope.cable.b]
		local ax, ay = endAt(a)
		local bx, by = endAt(b)
		local last = rope.ends
		if last[1] then
			-- the middle stays behind when an end moves
			local dx, dy = (ax - last[1] + bx - last[3]) * 0.42, (ay - last[2] + by - last[4]) * 0.42
			if math.abs(dx) + math.abs(dy) > 1e-4 and not still then
				rope.x.value = math.clamp(rope.x.value - dx, -1.5, 1.5)
				rope.y.value = math.clamp(rope.y.value - dy, -1.5, 1.5)
				rope.wave.value = math.clamp(rope.wave.value + dx * 0.35, -0.7, 0.7)
				rope.awake = true
			end
			if math.abs(dx) + math.abs(dy) > 1e-5 then
				rope.awake = true
			end
		end
		last[1], last[2], last[3], last[4] = ax, ay, bx, by
		if not rope.awake then
			return
		end
		local moving = false
		for _, s in { rope.x, rope.y, rope.wave, rope.green, rope.hot, rope.strap } do
			BoardKit.step(s, delta)
			if math.abs(s.value - s.goal) > 0.002 or math.abs(s.speed) > 0.01 then
				moving = true
			else
				BoardKit.set(s, s.goal)
			end
		end
		rope.awake = moving
		local sx, sy, wave = rope.x.value, rope.y.value, rope.wave.value
		local tight = rope.hot.value
		local az, bz = 0.3 + math.max(a.m.z.value, 0) * 0.55, 0.3 + math.max(b.m.z.value, 0) * 0.55
		local span = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
		for i = 0, PIECES do
			local t = i / PIECES
			local x, y = Logic.curve(ax, ay, bx, by, t)
			local belly = 4 * t * (1 - t)
			local s2 = math.sin(t * math.pi * 2)
			y += tight * belly * Logic.SAG * (bx - ax) ^ 2 / 4
			-- out from behind its own plug, then in front of everything else
			local far = math.min(t, 1 - t) * span
			local rise = math.clamp((far - 0.6) / 1.1, 0, 1)
			local z = az + (bz - az) * t + rise * rise * (3 - 2 * rise) * (0.72 + rope.layer * 0.5)
			points[i + 1] = V(x + sx * belly, y + sy * belly + wave * s2, z)
		end
		local green, hot = rope.green.value, math.clamp(rope.hot.value, 0, 1)
		for i, bit in rope.pieces do
			local from, to = points[i], points[i + 1]
			local long = (to - from).Magnitude
			local thick = bit.Size.Y
			bit.Size = V(long + 0.1, thick, thick)
			if long > 1e-3 then
				bit.CFrame = board.at * CFrame.lookAt((from + to) / 2, to) * FACE
			end
			local mine = rope.base[i]
			local free = if rope.cable.length and i % 2 == 1 then C.greenDark else C.green
			bit.Color = mine:Lerp(free, math.clamp(green, 0, 1) * 0.86):Lerp(C.orange, hot)
		end
		for i, bit in rope.bulbs do
			local k = (i - 0.5) / BULBS * PIECES
			local index = math.floor(k)
			local p = points[index + 1]:Lerp(points[index + 2], k - index)
			bit.CFrame = board.at * CFrame.new(p + V(0, -0.2, 0.05))
		end
		for i, bit in rope.straps do
			local k = if i == 1 then 4 else 9
			local size = math.max(rope.strap.value, 0)
			bit.Transparency = if size < 0.05 then 1 else 0
			bit.Size = V(0.3, 0.36 * size + 0.01, 0.36 * size + 0.01)
			bit.CFrame = board.at * CFrame.lookAt((points[k] + points[k + 1]) / 2, points[k + 1]) * FACE
		end
	end

	-- Knots -----------------------------------------------------------------------------------
	local function showKnots()
		local now = {}
		local fresh = false
		for _, knot in knots do
			now[knot.key] = true
			local view = knotViews[knot.key]
			if not view then
				local bits = {}
				for i = 1, 2 do
					bits[i] = part(
						"Knot",
						V(0.9, 0.2, 0.2),
						CFrame.new(),
						{ Color = C.red, Material = NEON, Shape = ROUND }
					)
				end
				bits[3] = part(
					"Knot",
					V(0.44, 0.44, 0.44),
					CFrame.new(),
					{ Color = C.red, Material = NEON, Shape = BALL }
				)
				bits[4] = part("KnotGlow", V(0.04, 1.1, 1.1), CFrame.new(), {
					Color = C.red,
					Material = NEON,
					Shape = ROUND,
					Transparency = 0.72,
				})
				for _, bit in bits do
					bit.Parent = plate
				end
				view =
					{ bits = bits, size = BoardKit.spring(0, 320, 15), x = knot.x, y = knot.y, going = false }
				knotViews[knot.key] = view
				fresh = true
			end
			view.x, view.y, view.going = knot.x, knot.y, false
			view.size.goal = 1
		end
		local gone = false
		for key, view in knotViews do
			if not now[key] and not view.going then
				view.going = true
				view.size.goal = 0
				view.size.speed = 6 -- one last breath before it opens
				gone = true
			end
		end
		if held and (fresh or gone) then
			Bus.fire("Sound", "step") -- cables slide over each other
		end
		knotLabel.Text = tostring(#knots)
		knotLabel.TextColor3 = if #knots == 0 then C.green else C.red
		folder:SetAttribute("Knots", #knots)
	end
	local function poseKnots(delta: number)
		for key, view in knotViews do
			local size = BoardKit.step(view.size, delta)
			if view.going and size <= 0.03 then
				for _, bit in view.bits do
					bit:Destroy()
				end
				knotViews[key] = nil
				continue
			end
			size = math.max(size, 0.01)
			local beat = if still then 1 else 1 + 0.12 * math.sin(clock * 5 + view.x)
			local at = CFrame.new(view.x, view.y, 1.72)
			for i = 1, 2 do
				view.bits[i].Size = V(0.95, 0.2, 0.2) * size * beat
				view.bits[i].CFrame = board.at
					* at
					* CFrame.Angles(0, 0, math.rad(if i == 1 then 45 else -45))
			end
			view.bits[3].Size = V(0.44, 0.44, 0.44) * size * beat
			view.bits[3].CFrame = board.at * at * CFrame.new(0, 0, 0.06)
			view.bits[4].Size = V(0.04, 1.15 * size * beat, 1.15 * size * beat)
			view.bits[4].CFrame = board.at * at * CFrame.new(0, 0, -0.2) * FACE
		end
	end

	-- Reads the picture again. settled = the plug sits, so free cables may be praised.
	local arrive: () -> ()
	local catAway = true
	local function progress()
		local open = 0
		for _, rope in ropes do
			if not rope.free then
				open += 1
			end
		end
		local share = 1 - open / math.max(#ropes, 1)
		ctx.progress((stage - 1 + share * 0.95) / rules.puzzles)
	end
	local function look(settled: boolean)
		knots = Logic.knots(puzzle)
		showKnots()
		local tangled = Logic.tangled(knots)
		local count = 0
		for _, rope in ropes do
			local cable = rope.cable
			local here = not (puzzle.plugs[cable.a].hidden or puzzle.plugs[cable.b].hidden)
			local free = here and not tangled[cable.id]
			if free ~= rope.free then
				rope.free = free
				rope.green.goal = if free then 1 else 0
				rope.awake = true
			end
			rope.strap.goal = if free and (settled or rope.strap.goal == 1) then 1 else 0
			if settled and free and not rope.praised then
				rope.praised = true
				count += 1
			end
		end
		if not settled then
			return
		end
		progress()
		local ready = #knots == 0 and catAway
		rockerGlow.Color = if ready then C.green else C.red
		if count > 0 and puzzle.moves > 0 then
			ctx.good(if ctx.random:NextNumber() < 0.5 then pick(ctx, TEXT.free) else nil)
		end
		if ready then
			ctx.status(TEXT.ready)
			strip.Color = C.yellow
			Bus.fire("Sound", "upgrade")
		elseif #knots == 0 then
			ctx.status(TEXT.catLast)
		elseif puzzle.moves > 0 then
			ctx.status(if #knots == 1 then TEXT.oneKnot else string.format(TEXT.knots, #knots))
			strip.Color = C.brand
		end
	end

	-- Plugs -----------------------------------------------------------------------------------
	local function makeView(plug: Logic.Plug): View
		local thing = Things.make(board, plug.device, "Plug" .. plug.id)
		local prop = thing.prop
		prop.model.Parent = plate
		local pin = puzzle.pins[plug.pin]
		local halo = prop.add("Halo", V(0.06, 2.75, 2.75), CFrame.new(0, 0, 0.06) * FACE, {
			Color = C.white,
			Material = NEON,
			Shape = ROUND,
			Transparency = 1,
		})
		if plug.fixed then
			prop.add(
				"Plate",
				V(2.95, 1.95, 0.12),
				CFrame.new(0, 0, 0.1),
				{ Color = C.steel, Material = METAL }
			)
			for i = -1, 1, 2 do
				for k = -1, 1, 2 do
					local at = CFrame.new(i * 1.28, k * 0.78, 0.2)
					prop.add(
						`Bolt{i}{k}`,
						V(0.12, 0.3, 0.3),
						at * FACE,
						{ Color = hex("#5B636E"), Shape = ROUND }
					)
					prop.add(
						`Slot{i}{k}`,
						V(0.2, 0.05, 0.05),
						at * CFrame.new(0, 0, 0.06) * CFrame.Angles(0, 0, i + k),
						{
							Color = C.ink,
						}
					)
				end
			end
		end
		prop.model:SetAttribute("Pin", plug.pin)
		prop.model:SetAttribute("State", if plug.hidden then "away" else "wall")
		local m = BoardKit.mover(prop, pin.x, pin.y, 0, 0.01)
		m.size.goal = if plug.hidden then 0.01 else 1
		return { plug = plug, thing = thing, m = m, halo = halo, glow = 0 }
	end
	local function home(view: View)
		local pin = puzzle.pins[view.plug.pin]
		view.m.go(pin.x, pin.y, 0, 1)
		view.m.roll.goal, view.m.pitch.goal, view.m.yaw.goal = 0, 0, 0
		view.thing.prop.model:SetAttribute("Pin", view.plug.pin)
	end
	local function wiggle(view: View)
		view.m.roll.speed = 160
		view.m.awake = true
		Bus.fire("Sound", "locked")
	end

	-- The cat and the wool --------------------------------------------------------------------
	local cat: Things.Cat? = nil
	local catHow: "nap" | "wake" | "fly" | "run" | "sit" = "nap"
	local catX, catY, catTime = 0, 0, 0
	local fromX, fromY = 0, 0
	local wool: BoardKit.Prop? = nil
	local woolX, woolY, woolSpeed, woolRoll, woolHeld, woolGone = -9.2, LEDGE + 0.62, 0, 0, false, false
	local woolHover = BoardKit.spring(1, 300, 14)
	local thread: BasePart? = nil
	local WOOL_END = 6.3
	local function makeCat()
		local cable = puzzle.cables[puzzle.cat :: number]
		local ax, ay = Logic.at(puzzle, cable.a)
		local bx, by = Logic.at(puzzle, cable.b)
		catX, catY = Logic.curve(ax, ay, bx, by, 0.5)
		catAway, catHow = false, "nap"
		cat = Things.cat(board)
		local ball = BoardKit.prop(board, "Wool")
		ball.add(
			"Ball",
			V(1.2, 1.2, 1.2),
			CFrame.new(),
			{ Color = C.wool, Shape = BALL, Material = Enum.Material.Fabric }
		)
		for i = 1, 6 do
			local turn = CFrame.Angles(i * 1.1, i * 0.7, i * 2.3)
			ball.add("Turn" .. i, V(0.1, 1.24, 1.24), turn * CFrame.new((i % 3 - 1) * 0.16, 0, 0), {
				Color = if i % 2 == 0 then C.woolDark else hex("#F58CB8"),
				Shape = ROUND,
			})
		end
		wool = ball
		thread = part(
			"Thread",
			V(0.1, 0.07, 0.07),
			CFrame.new(-9.9, LEDGE + 0.05, 1.6),
			{ Color = C.wool, Shape = ROUND }
		)
		folder:SetAttribute("Cat", "nap")
	end
	local function rollWool(speed: number)
		if woolGone or not cat then
			return
		end
		woolGone, woolHeld = true, false
		woolSpeed = math.max(speed, 9)
		catHow, catTime = "wake", 0
		(cat :: Things.Cat).say("!")
		Bus.fire("Sound", "meow")
	end
	local function catFree()
		puzzle.cat = nil
		catAway = true
		folder:SetAttribute("Cat", "away")
		for _, rope in ropes do
			rope.y.speed += 7 * (if ctx.random:NextNumber() < 0.5 then 1 else 0.6)
			rope.awake = true
		end
		ctx.good(TEXT.hobby)
		look(true)
	end
	local function moveCat(delta: number)
		local c, ball = cat, wool
		if not c or not ball then
			return
		end
		catTime += delta
		-- wool
		if woolHeld then
			local at = board.hit(1.8)
			local x = math.clamp(at.X, -9.7, -4)
			woolSpeed = math.clamp((x - woolX) / math.max(delta, 1 / 240), -20, 24)
			woolX = x
			if x > -6 then
				rollWool(woolSpeed)
			end
		elseif woolGone then
			woolX = math.min(woolX + woolSpeed * delta, WOOL_END)
			if woolX >= WOOL_END then
				woolSpeed = 0
			end
			woolX += if catHow == "sit" then 0.02 * math.sin(clock * 5) else 0
		end
		woolRoll = -(woolX + 9.2) / 0.6
		local grow = BoardKit.step(woolHover, delta)
		local hop = if not woolGone
				and not woolHeld
				and puzzle.moves > 0
				and not still
			then math.max(math.sin(clock * 3), 0) * 0.16
			else 0
		ball.pose(CFrame.new(woolX, woolY + hop, 1.8) * CFrame.Angles(0, 0, woolRoll), grow)
		if thread then
			local long = math.max(woolX + 9.9, 0.1)
			thread.Size = V(long, 0.07, 0.07)
			thread.CFrame = board.at * CFrame.new(-9.9 + long / 2, LEDGE + 0.05, 1.8)
		end
		-- cat
		if catHow == "nap" then
			local cable = puzzle.cables[puzzle.cat :: number]
			local rope = ropes[cable.id]
			c.pose(
				"nap",
				clock,
				catX + rope.x.value,
				catY + rope.y.value - 0.05,
				1.3,
				24,
				-4 + 2 * math.sin(clock * 1.3)
			)
		elseif catHow == "wake" then
			c.pose(
				"sit",
				clock * 0.2,
				catX,
				catY + 0.1 * math.sin(math.min(catTime / 0.4, 1) * math.pi),
				1.5,
				40,
				0
			)
			if catTime > 0.45 then
				catHow, catTime, fromX, fromY = "fly", 0, catX, catY
				c.say("")
				catFree()
			end
		elseif catHow == "fly" then
			local t = math.min(catTime / 0.55, 1)
			local ground = LEDGE + 0.8
			catX = fromX + 2.2 * t
			catY = fromY + (ground - fromY) * t * t + 1.5 * math.sin(t * math.pi) * (1 - t * 0.5)
			c.pose("fly", clock, math.min(catX, 4.4), catY, 1.5 + 0.6 * t, 15, 18 - 40 * t)
			if t >= 1 then
				catHow, catX, catY = "run", math.min(catX, 4.4), ground
				Bus.fire("Sound", "step")
			end
		elseif catHow == "run" then
			catX = math.min(catX + 11 * delta, math.max(woolX - 1.75, catX))
			c.pose("run", clock, catX, catY + 0.12 * math.abs(math.sin(clock * 13)), 2.1, 10, 0)
			if woolX >= WOOL_END and catX >= WOOL_END - 1.8 then
				catHow, catTime = "sit", 0
			end
		else
			c.pose("sit", clock, catX, catY, 2.1, 30 + 14 * math.sin(clock * 0.9), 0)
			local purrs = powered and clock % 1.6 < 1.1
			c.say(if purrs then "purr" else "")
			if purrs then
				Bus.fire("Hum", "purr")
			end
		end
	end
	local function onWool(): boolean
		if not wool or woolGone then
			return false
		end
		local at = board.hit(1.8)
		return (at - Vector2.new(woolX, woolY)).Magnitude < 0.95
	end

	-- Building and clearing a desk ------------------------------------------------------------
	local function build()
		stage += 1
		puzzle = Logic.build(ctx.level, stage, next01)
		plate = Instance.new("Folder")
		plate.Name = "Desk" .. stage
		plate.Parent = folder
		views, ropes, pins, knotViews, knots = {}, {}, {}, {}, {}
		for i, pin in puzzle.pins do
			local ring = part("Pin" .. i, V(0.14, 1.05, 1.05), CFrame.new(pin.x, pin.y, 0.03) * FACE, {
				Color = C.pin,
				Shape = ROUND,
			})
			local hole = part("Hole", V(0.16, 0.74, 0.74), CFrame.new(pin.x, pin.y, 0.03) * FACE, {
				Color = C.pinIn,
				Shape = ROUND,
			})
			for k = -1, 1, 2 do
				local dot =
					part("Contact", V(0.18, 0.13, 0.13), CFrame.new(pin.x + k * 0.17, pin.y, 0.03) * FACE, {
						Color = C.steel,
						Shape = ROUND,
					})
				dot.Parent = plate
			end
			ring.Parent, hole.Parent = plate, plate
			pins[i] = { ring = ring, hole = hole, glow = 0 }
		end
		for i, plug in puzzle.plugs do
			views[i] = makeView(plug)
		end
		for i, cable in puzzle.cables do
			ropes[i] = makeRope(cable, #puzzle.cables)
			ropes[i].wave.value = if still then 0 else 0.5 * (if i % 2 == 0 then 1 else -1)
		end
		if puzzle.cat then
			makeCat()
		end
		local plan = {}
		for i, step in puzzle.plan do
			plan[i] = `{step[1]}>{step[2]}`
		end
		folder:SetAttribute("Plan", table.concat(plan, ","))
		for _, cable in puzzle.cables do
			if cable.length then
				local a, b = cable.a, cable.b
				if puzzle.plugs[a].fixed then
					a, b = b, a
				end
				folder:SetAttribute("Short", `{a}>{b}>{cable.length}`)
			end
		end
		folder:SetAttribute("Moves", 0)
		folder:SetAttribute("Stage", stage)
		totalPlan += #puzzle.plan + (if puzzle.late then 1 else 0)
		powered = false
		rock.goal = -14
		strip.Color = C.brand
		look(false)
		look(true)
		ctx.status(
			if stage > 1
				then TEXT.next
				elseif ctx.level == 1 then TEXT.start
				elseif ctx.level == 2 then TEXT.rich
				else TEXT.cat
		)
		ctx.after(0.35, function()
			busy = false
			folder:SetAttribute("Ready", true)
		end)
	end

	arrive = function()
		local id = Logic.arrive(puzzle)
		if not id then
			return
		end
		local view = views[id]
		local pin = puzzle.pins[view.plug.pin]
		local model = view.thing.prop.model
		view.m.jump(pin.x, 7.5, 1.6, 1)
		view.m.go(pin.x, pin.y, 0, 1)
		view.m.roll.speed = 260
		model:SetAttribute("State", "wall")
		model:SetAttribute("Pin", view.plug.pin)
		folder:SetAttribute("Late", `{id}>{view.plug.goal}`)
		for _, rope in ropes do
			if rope.cable.a == id or rope.cable.b == id then
				rope.ends = {}
				rope.awake = true
			end
		end
		Bus.fire("Sound", "phone")
		ctx.after(0.4, function()
			Bus.fire("Sound", "plug")
			spark(pin.x, pin.y, 1, { count = 10, speed = 200, life = 0.4, size = 6 })
		end)
		look(true)
		ctx.status(TEXT.late)
	end

	-- Hands -----------------------------------------------------------------------------------
	local hands = 0 -- plugs that were taken so far
	local function find(): View?
		local best_: View?, near = nil, 1.25
		for _, view in views do
			if not view.plug.hidden then
				local at = board.hit(0.6)
				local d = math.max(math.abs(at.X - view.m.x.value) / 1.15, math.abs(at.Y - view.m.y.value))
				if d < near then
					best_, near = view, d
				end
			end
		end
		return best_
	end
	local function markPins(view: View?)
		for i, pin in pins do
			local goal = 0
			if view then
				local why = Logic.refuse(puzzle, view.plug.id, i)
				goal = if why == nil then 1 elseif why == "same" then 0.5 else -1
			end
			pin.glow = goal
			pin.ring.Color = if goal == 1
				then C.green
				elseif goal == 0.5 then C.white
				elseif goal < 0 then hex("#39424E")
				else C.pin
			pin.ring.Material = if goal > 0 then NEON else Enum.Material.SmoothPlastic
		end
	end
	local function letGo(view: View)
		view.plug.x, view.plug.y = nil, nil
		held, target, pulling = nil, nil, 0
		view.thing.prop.model:SetAttribute("State", "wall")
		markPins(nil)
		for _, rope in ropes do
			if rope.hot.goal ~= 0 then
				rope.hot.goal = 0
				rope.awake = true
			end
		end
	end
	local function grab(view: View)
		local why = Logic.held(puzzle, view.plug.id)
		if why then
			wiggle(view)
			ctx.status(if why == "cat" then TEXT.held else TEXT.fixed)
			if why == "cat" then
				woolHover.speed = 7
			end
			return
		end
		held = view
		hands += 1
		view.thing.prop.model:SetAttribute("State", "hand")
		markPins(view)
		Bus.fire("Sound", "click")
	end
	local function drop()
		local view = held
		if not view then
			return
		end
		local pin = target
		local x, y = view.plug.x, view.plug.y
		letGo(view)
		if x and y then
			view.m.x.value, view.m.y.value = x, y
		end
		local before = view.plug.pin
		local why = if pin then Logic.refuse(puzzle, view.plug.id, pin) else "same"
		if pin and not why then
			local other = Logic.plugOn(puzzle, pin)
			Logic.move(puzzle, view.plug.id, pin)
			totalMoves += 1
			folder:SetAttribute("Moves", puzzle.moves)
			moveLabel.Text = tostring(totalMoves)
			if other then
				home(views[other.id])
				views[other.id].m.z.speed = 14 -- hops over
			end
			local spot = puzzle.pins[pin]
			ctx.after(0.09, function()
				Bus.fire("Sound", "plug")
				spark(spot.x, spot.y, 0.8, { count = 8, speed = 170, life = 0.35, size = 5 })
			end)
		elseif why == "short" then
			ctx.status(TEXT.short)
		end
		home(view)
		look(view.plug.pin ~= before)
		if puzzle.late and puzzle.plugs[puzzle.late].hidden and Logic.halfDone(puzzle) then
			busy = true
			ctx.after(0.45, function()
				arrive()
				busy = false
			end)
		end
	end
	local function snap(view: View, which: number)
		letGo(view)
		home(view)
		view.m.roll.speed = 500
		local rope = ropes[which]
		rope.wave.speed = 14
		rope.y.speed = -9
		rope.awake = true
		look(false)
		spark(view.m.x.value, view.m.y.value, 1, {
			count = 16,
			speed = 320,
			life = 0.5,
			size = 7,
			colors = { C.yellow, C.orange, C.white },
		})
		ctx.mistake(TEXT.snap)
	end

	local finale: () -> ()
	local powerReady = 0
	local function power()
		if busy or held or clock < powerReady then
			return
		end
		powerReady = clock + 0.9
		if Logic.solved(puzzle) then
			busy = true
			rock.goal = 14
			Bus.fire("Sound", "clock")
			finale()
			return
		end
		rock.goal, rock.speed = 6, 300
		ctx.after(0.16, function()
			if not powered then
				rock.goal = -14
			end
		end)
		if #knots == 0 then
			woolHover.speed = 7
			ctx.status(TEXT.catLast)
			return
		end
		for _, light in lamps do
			light.Brightness = 0.25
			UIKit.tween(light, 0.7, { Brightness = 1.1 })
		end
		spark(COLUMN, 0.2, 1, { count = 18, speed = 300, life = 0.5, colors = { C.yellow, C.white } })
		ctx.mistake(string.format(pick(ctx, TEXT.early), #knots))
	end

	ctx.key(Enum.KeyCode.Space, power)
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if busy or held or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if onWool() then
			woolHeld = true
			Bus.fire("Sound", "click")
			return
		end
		local view = find()
		if view then
			grab(view)
			return
		end
		local at = board.hit(0.8)
		if math.abs(at.X - COLUMN) < 1.1 and math.abs(at.Y + 0.85) < 1.35 then
			power()
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if woolHeld then
				rollWool(math.abs(woolSpeed))
			else
				drop()
			end
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		local view = held
		woolHeld = false
		if view then
			letGo(view)
			home(view)
			look(false)
		end
	end)

	local handX, handY = 0, 0
	local function carry(view: View, delta: number)
		local at = board.hit(0.7)
		local id = view.plug.id
		local x = math.clamp(at.X, -10, 7)
		local y = math.clamp(at.Y, -5.2, 5)
		local px, py, over, which = Logic.reach(puzzle, id, x, y)
		local pin = Logic.pinAt(puzzle, px, py, gloves)
		if pin and Logic.refuse(puzzle, id, pin) then
			pin = nil
		end
		if pin ~= target then
			target = pin
			if pin then
				Bus.fire("Sound", "step")
			end
		end
		if pin then
			local spot = puzzle.pins[pin]
			local k = if gloves then 0.75 else 0.5
			px, py = px + (spot.x - px) * k, py + (spot.y - py) * k
		end
		-- the picture follows softly, the cable end too
		local soft = 1 - math.exp(-delta * 26)
		local cx, cy = view.plug.x or view.m.x.value, view.plug.y or view.m.y.value
		cx, cy = cx + (px - cx) * soft, cy + (py - cy) * soft
		view.plug.x, view.plug.y = cx, cy
		local eye = board.eye()
		local z = if pin then 0.5 else 1.5
		local k = (eye.Z - view.m.z.value - 0.4) / (eye.Z - 0.7)
		BoardKit.set(view.m.x, eye.X + (cx - eye.X) * k)
		BoardKit.set(view.m.y, eye.Y + (cy - eye.Y) * k)
		view.m.z.goal, view.m.size.goal = z, 1.04
		local vx, vy = (at.X - handX) / math.max(delta, 1 / 240), (at.Y - handY) / math.max(delta, 1 / 240)
		handX, handY = at.X, at.Y
		view.m.roll.goal = if still then 0 else math.clamp(vx * 0.9, -22, 22)
		view.m.pitch.goal = if still then 0 else math.clamp(-vy * 0.7, -16, 16)
		view.m.awake = true
		for _, rope in ropes do
			local cable = rope.cable
			if cable.length and (cable.a == id or cable.b == id) then
				rope.hot.goal = if cable.id == which then math.clamp(over / Logic.PULL, 0, 1) else 0
				rope.awake = true
				if over > 0.3 and cable.id == which and not still then
					rope.wave.value += (math.random() - 0.5) * 0.05 * math.min(over, 3)
				end
			end
		end
		look(false)
		if which and over > Logic.PULL then
			pulling += delta
			if pulling > Logic.PATIENCE then
				snap(view, which)
			end
		else
			pulling = 0
		end
	end

	-- Every frame -----------------------------------------------------------------------------
	local function draw(delta: number)
		clock += delta
		poseRocker(delta)
		for i, view in views do
			view.m.update(delta, false)
			local goal = 0
			if view == held then
				goal = 0.36
			elseif view == hovered then
				goal = 0.26
			elseif hands == 0 and ctx.level == 1 and not busy and puzzle.plan[1][1] == i then
				goal = 0.2 + 0.2 * math.sin(clock * 5) -- take me
			end
			view.glow += (goal - view.glow) * math.min(delta * 14, 1)
			local shine = 1 - math.max(view.glow, 0)
			if math.abs(view.halo.Transparency - shine) > 0.004 then
				view.halo.Transparency = shine
			end
			if powered and view.thing.tick then
				(view.thing.tick :: any)(clock)
			end
		end
		for _, rope in ropes do
			if not puzzle.plugs[rope.cable.a].hidden and not puzzle.plugs[rope.cable.b].hidden then
				poseRope(rope, delta)
			end
		end
		poseKnots(delta)
		moveCat(delta)
	end
	ctx.every(function(delta: number)
		local view = held
		if view then
			carry(view, delta)
		elseif not busy then
			local wool_ = onWool()
			woolHover.goal = if wool_ then 1.16 else 1
			local now = if wool_ then nil else find()
			if now ~= hovered then
				if hovered then
					(hovered :: View).m.size.goal = 1
					(hovered :: View).m.awake = true
				end
				hovered = now
				if now then
					local stuck = Logic.held(puzzle, now.plug.id)
					now.halo.Color = if stuck then C.orange else C.white
					now.m.size.goal = if stuck then 1 else 1.09
					now.m.awake = true
				end
			end
		end
		draw(delta)
	end)

	-- Power on --------------------------------------------------------------------------------
	local function wakeAll(): number
		powered = true
		hovered = nil
		rockerGlow.Color = C.green
		strip.Color = C.green
		for _, light in lamps do
			UIKit.tween(light, 0.25, { Brightness = 0.35 })
		end
		local wait = 0.25
		local gap = if #views > 6 then 0.13 else 0.17
		for i, view in views do
			ctx.after(wait + i * gap, function()
				Things.power(view.thing)
				view.m.size.speed = 5
				view.m.awake = true
				Bus.fire("Sound", if i % 2 == 0 then "beep" else "click")
				spark(view.m.x.value, view.m.y.value, 1, { count = 7, speed = 190, life = 0.4, size = 6 })
			end)
		end
		for _, rope in ropes do
			for i, bulb in rope.bulbs do
				ctx.after(wait + 0.3 + i * 0.07, function()
					bulb.Material = NEON
					bulb.Color = FAIRY[(i - 1) % #FAIRY + 1]
					bulb.Size = V(0.42, 0.42, 0.42)
				end)
			end
		end
		return wait + #views * gap
	end

	local function clearDesk()
		for _, view in views do
			view.m.size.goal = 0.01
			view.m.y.goal -= 1
			view.m.awake = true
		end
		for i, rope in ropes do
			rope.wave.speed = if i % 2 == 0 then 6 else -6
			rope.awake = true
		end
		local old = plate
		Bus.fire("Sound", "swoosh")
		ctx.after(0.3, function()
			old:Destroy()
			for _, light in lamps do
				UIKit.tween(light, 0.3, { Brightness = 1.1 })
			end
			build()
		end)
	end

	finale = function()
		ctx.progress(stage / rules.puzzles)
		local wait = wakeAll()
		if stage < rules.puzzles then
			ctx.after(wait + 0.2, function()
				Bus.fire("Sound", "done")
			end)
			ctx.after(wait + 0.9, clearDesk)
			return
		end
		-- goes on behind the result card, until the host clears the world
		local after: RBXScriptConnection
		local time = 0
		local drop_: BoardKit.Mover? = nil
		after = RunService.RenderStepped:Connect(function(delta: number)
			time += delta
			if not ctx.alive() then
				draw(delta)
			end
			if drop_ then
				(drop_ :: BoardKit.Mover).update(delta, false)
			end
			for _, rope in ropes do
				for i, bulb in rope.bulbs do
					if bulb.Material == NEON then
						bulb.Transparency = 0.18 + 0.18 * math.sin(time * 4 + i * 1.9)
					end
				end
			end
		end)
		ctx.cleanup(function()
			after:Disconnect()
		end)
		ctx.after(wait + 0.25, function()
			Bus.fire("Sound", "promotion")
			if cat then
				Bus.fire("Sound", "meow")
			end
			for _, x in { -9, 6.5 } do
				spark(x, -5, 1, {
					count = 24,
					speed = 640,
					life = 1.2,
					size = 10,
					up = true,
					gravity = 720,
					colors = { C.green, C.white, C.yellow },
				})
			end
		end)
		ctx.after(wait + 0.75, function()
			-- the one that is left over
			local prop = BoardKit.prop(board, "Leftover")
			for i = 0, 15 do
				local a = i / 16 * math.pi * 2
				prop.add(
					"Loop" .. i,
					V(0.34, 0.17, 0.17),
					CFrame.new(math.cos(a) * 0.72, math.sin(a) * 0.62, i * 0.012)
						* CFrame.Angles(0, 0, a + math.pi / 2),
					{ Color = hex("#B9A98C"), Shape = ROUND }
				)
			end
			prop.add(
				"Tail",
				V(0.9, 0.17, 0.17),
				CFrame.new(0.98, -0.6, 0.1),
				{ Color = hex("#B9A98C"), Shape = ROUND }
			)
			prop.add("End", V(0.46, 0.4, 0.34), CFrame.new(1.6, -0.6, 0.1), { Color = C.ink })
			for k = -1, 1 do
				prop.add(
					"Prong" .. k,
					V(0.26, 0.07, 0.07),
					CFrame.new(1.92, -0.6 + k * 0.12, 0.1),
					{ Color = C.steel }
				)
			end
			local tag = prop.add(
				"Tag",
				V(0.95, 0.95, 0.06),
				CFrame.new(-0.05, 0.02, 0.34) * CFrame.Angles(0, 0, 0.1),
				{
					Color = hex("#FFF0B8"),
				}
			)
			UIKit.label({
				Text = "?",
				heavy = true,
				TextSize = 90,
				TextColor3 = C.brand,
				TextXAlignment = Enum.TextXAlignment.Center,
				Size = UDim2.fromScale(1, 1),
				Parent = BoardKit.screen(tag, 95, 95, 0.2),
			})
			local m = BoardKit.mover(prop, -1.4, 6.5, 2.4, 1.15)
			m.y.stiff, m.y.damp = 90, 9
			m.go(-1.4, LEDGE + 0.95, 2.4)
			m.roll.speed = 200
			drop_ = m
			ctx.status(TEXT.left)
			Bus.fire("Sound", "swoosh")
		end)
		ctx.after(wait + 1.5, function()
			local verdict = Logic.verdict(totalMoves, totalPlan)
			local over = totalMoves - totalPlan
			if not best[ctx.level] or over < best[ctx.level] then
				verdict ..= if best[ctx.level] then " New record of the day." else ""
				best[ctx.level] = over
			end
			ctx.status(verdict)
			ctx.good(TEXT.left)
		end)
		ctx.after(wait + 2.5, ctx.finish)
	end

	build()
end

return { play = play }
