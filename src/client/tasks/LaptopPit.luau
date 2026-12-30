--!strict
--[[
Laptop Pit Stop: laptops roll in, get opened, repaired by hand and roll out. Rules: shared/tasks/LaptopPitLogic.
Everything is played in 3D on the Board. A Rig is one laptop on its trolley, a Bay the place where it stands.
An Item is a loose thing for the hand (old and new parts, tools, stickers); it always glides towards its goal.
Frames of a laptop: F middle of the base, T keyboard side, B bottom side, L lid (from the hinge up), each with +Z out.
For the robot: the folder has the attributes Rig<bay> (laptop id) and Next<bay> (see Logic.next).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("LaptopPitLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = {
		"The first customer rolls in. Read the slip.",
		"Same shape is not same size. Read the labels. And do not trust every slip.",
		"Two bays at once. While one updates, fix the other.",
	},
	hints = {
		flip = "That is on the other side. Press the yellow button, or F.",
		take = "Pull the old part out.",
		reuse = "It still works: into the green box.",
		recycle = "It is dead: into the red box.",
		part = "Now the new one. Shape and label must fit.",
		shake = "Grab the laptop and shake it left and right.",
		can = "Take the air can and hold it over the dust.",
		cloth = "Rub the screen with the cloth.",
		peel = "Pull that sticker off. The update has waited long enough.",
		wait = "It updates. Let it.",
		waitDouble = "It updates. Look after the other one.",
		answer = "It wants a click. Of course it does.",
		sticker = "All done. Slap the OK sticker on it.",
	} :: { [string]: string },
	jobs = {
		battery = "Battery empty",
		memory = "Too little memory",
		screen = "Screen broken",
		crumbs = "Crumbs in the keys",
		dust = "Fan full of dust",
		smudge = "Screen dirty",
		update = "Needs the update",
	} :: { [string]: string },
	good = {
		battery = "Full of energy.",
		memory = "It remembers you.",
		screen = "Clear view.",
		crumbs = "Breakfast is over.",
		dust = "It can breathe.",
		smudge = "Spotless.",
		update = "Up to date. A miracle.",
	} :: { [string]: string },
	faces = {
		battery = "3 %  ... yaaawn",
		memory = "What was I doing?",
		screen = "Ouch.",
		crumbs = "eeeeeeeeeeeeeee",
		dust = "96 °C. Phew.",
		smudge = "Who made this fog?",
		update = "412 updates are waiting",
		ok = "Ready!",
		party = "Danke!",
	} :: { [string]: string },
	fine = "That part is fine. Leave it in.",
	lie = "That part is fine! The slip is wrong. Look at the laptop.",
	corrected = "Wrong slip, right repair. Good eye!",
	updating = "Never pull parts out during an update!",
	wrongBox = { reuse = "That one is dead. Red box.", recycle = "That one still works! Green box." },
	wrongFit = {
		battery = "Wrong size. This laptop has %s inch.",
		screen = "Wrong size. This laptop has %s inch.",
		memory = "Wrong notch. This laptop takes type %s.",
	} :: { [string]: string },
	full = "First take the old one out.",
	side = "It goes in on the other side.",
	missing = "Not ready yet: %s.",
	fast = "%.1f seconds. The racing team wants your number.",
	slow = "Clean work. Next one!",
	jump = "99 %% ... and back to 12. Classic.",
	ask = "The update has a question. Click its screen.",
	parade = "The parade! Everybody smile.",
	left = "%d laptops to go.",
	last = "The last laptop.",
}
local hex = Color3.fromHex
local COLORS = {
	white = hex("#FFFFFF"),
	black = hex("#0B0D10"),
	ink = hex("#22262C"),
	body = hex("#1B1F25"),
	steel = hex("#A9B1BC"),
	steelDark = hex("#565E69"),
	rubber = hex("#17191D"),
	red = hex("#E4003B"),
	redDark = hex("#A8002C"),
	green = hex("#2FBF71"),
	greenDark = hex("#1C8A50"),
	yellow = hex("#FFC928"),
	board = hex("#1D5A3E"),
	copper = hex("#C77A45"),
	gold = hex("#E3B64A"),
	paper = hex("#F6F1E3"),
	dust = hex("#7F776B"),
	road = hex("#33383F"),
	cream = hex("#EFE6D2"),
}
local LOOKS = { hex("#8F97A3"), hex("#3B4250"), hex("#C9CDD3"), hex("#5B3A46"), hex("#33566B") }
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local THICK = 0.36 -- of the base
local HELD = 5.2 -- z of a thing in the hand
local SIZES: { [string]: Vector2 } = { ["13"] = Vector2.new(6.2, 4), ["15"] = Vector2.new(7.2, 4.5) }
local PARTS: { [string]: Vector2 } = {
	["battery:13"] = Vector2.new(3.6, 1.5),
	["battery:15"] = Vector2.new(4.8, 1.5),
	["memory:4"] = Vector2.new(2.7, 1),
	["memory:5"] = Vector2.new(2.7, 1),
	["screen:13"] = Vector2.new(5.8, 3.6),
	["screen:15"] = Vector2.new(6.8, 4.1),
}

type Item = {
	prop: BoardKit.Prop,
	kind: string,
	fit: string,
	size: Vector2,
	at: CFrame,
	k: number,
	mode: string, -- home, seat, hand, fly, gone
	home: CFrame,
	homeK: number,
	rig: any,
	new: boolean,
	bulge: number,
	time: number,
	from: CFrame,
	to: CFrame,
	misfit: number,
	arrive: (() -> ())?,
}
type Face = { set: (mood: string) -> (), tick: (time: number) -> (), gui: SurfaceGui, w: number, h: number }

local function rad(degrees: number): number
	return math.rad(degrees)
end
-- an offset inside something that is k times as big
local function rel(frame: CFrame, offset: CFrame, k: number): CFrame
	return frame * (offset - offset.Position + offset.Position * k)
end
local SIDE_DOWN = CFrame.Angles(math.pi / 2, 0, 0) -- +Z looks out of the bottom
local SIDE_UP = CFrame.Angles(-math.pi / 2, 0, 0)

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

-- The face on a screen: tells what hurts, also when the slip says something else.
local function buildFace(part: BasePart, w: number, h: number): Face
	local gui = BoardKit.screen(part, 480, math.round(480 * h / w))
	local tall = math.round(480 * h / w)
	local back = UIKit.box(gui, 0, 0, 480, tall, hex("#14304A"))
	local eyes: { Frame } = {}
	for i = 1, 2 do
		eyes[i] = UIKit.box(
			back,
			if i == 1 then 165 else 315,
			tall * 0.34,
			46,
			62,
			COLORS.white,
			{ c = true, r = 23 }
		)
	end
	local smile = UIKit.box(back, 170, tall * 0.52, 140, 62, COLORS.white, { t = 1, clip = true })
	UIKit.box(smile, 14, -56, 112, 104, COLORS.white, { t = 1, rr = 0.5, stroke = COLORS.white, sw = 12 })
	local flat = UIKit.box(back, 240, tall * 0.6, 90, 12, COLORS.white, { c = true, r = 6 })
	local round = UIKit.box(back, 240, tall * 0.61, 44, 44, COLORS.white, { c = true, rr = 0.5 })
	local cheeks = {
		UIKit.box(back, 108, tall * 0.5, 50, 28, hex("#FF7D9C"), { c = true, rr = 0.5, t = 0.35 }),
		UIKit.box(back, 372, tall * 0.5, 50, 28, hex("#FF7D9C"), { c = true, rr = 0.5, t = 0.35 }),
	}
	local drops = {
		UIKit.box(back, 72, tall * 0.2, 16, 28, hex("#8ED8FF"), { c = true, r = 8 }),
		UIKit.box(back, 412, tall * 0.28, 16, 28, hex("#8ED8FF"), { c = true, r = 8 }),
	}
	local words = text(back, 10, tall * 0.76, 460, 60, "", { TextSize = 46, bold = true })
	local now = ""
	local moods: { [string]: { any } } = {
		-- background, eye heights, mouth, sweat
		battery = { "#3A1420", 12, 12, "flat" },
		memory = { "#27214A", 62, 34, "round" },
		screen = { "#2A2F38", 30, 30, "flat" },
		crumbs = { "#4A3413", 62, 62, "flat" },
		dust = { "#7A2312", 14, 14, "round", true },
		smudge = { "#1D3C55", 34, 34, "flat" },
		update = { "#123A6B", 26, 26, "flat" },
		ok = { "#0F6B45", 62, 62, "smile" },
		party = { "#0F6B45", 62, 62, "smile" },
	}
	return {
		gui = gui,
		w = 480,
		h = tall,
		set = function(mood: string)
			if mood == now then
				return
			end
			now = mood
			local m = moods[mood]
			back.BackgroundColor3 = hex(m[1])
			eyes[1].Size, eyes[2].Size = UDim2.fromOffset(46, m[2]), UDim2.fromOffset(46, m[3])
			smile.Visible, flat.Visible, round.Visible = m[4] == "smile", m[4] == "flat", m[4] == "round"
			for i = 1, 2 do
				cheeks[i].Visible = m[4] == "smile"
				drops[i].Visible = m[5] == true
			end
			words.Text = TEXT.faces[mood]
		end,
		tick = function(time: number)
			local m = moods[now]
			if not m then
				return
			end
			local blink = time % 3.1 < 0.12
			for i = 1, 2 do
				eyes[i].Size = UDim2.fromOffset(46, if blink then 6 else m[i + 1])
				drops[i].Position = UDim2.fromOffset(
					if i == 1 then 72 else 412,
					tall * (0.16 + 0.24 * ((time * 0.8 + i * 0.4) % 1))
				)
			end
		end,
	}
end

local function play(ctx: TaskCtx.Ctx)
	local info = Logic.levels[ctx.level]
	local laptops = Logic.deal(ctx.level, function()
		return ctx.random:NextNumber()
	end)
	local board = BoardKit.open(ctx, 6, 3.4, 2)
	ctx.camera(BoardKit.view(board, -0.4, 5.15), 0.6)
	local floor = board.floor
	local gloves = ctx.tools.MSol == true
	local double = info.bays == 2
	local still = ctx.reducedMotion
	local clock = 0
	local quiet = 0 -- seconds since the last good thing
	local busy = false -- the final moment runs
	local gone = 0 -- laptops that are finished
	local jobsDone, jobsAll = 0, 0
	local found: { [any]: boolean } = {} -- wrong slips that were noticed
	for _, laptop in laptops do
		jobsAll += #laptop.jobs + 1
	end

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

	-- Pointer ---------------------------------------------------------------------------------
	-- where the mouse touches the plane of a frame (its +Z side), in the units of the frame
	local function touch(frame: CFrame): Vector3
		local from, to = board.pointer()
		local a = frame:PointToObjectSpace(from)
		local b = frame:VectorToObjectSpace(to)
		local k = if math.abs(b.Z) < 1e-4 then 0 else -a.Z / b.Z
		return a + b * k
	end
	local function over(frame: CFrame, w: number, h: number): boolean
		local p = touch(frame)
		return math.abs(p.X) < w / 2 and math.abs(p.Y) < h / 2
	end
	local function spark(at: Vector3, how: any)
		local p = BoardKit.toStage(ctx, board, at)
		UIKit.burst(ctx.stage, p.X, p.Y, how)
	end

	-- Loose bits: crumbs and dust that fly ------------------------------------------------------
	type Bit = { part: BasePart, at: Vector3, speed: Vector3, spin: number, life: number, heavy: number }
	local bits: { Bit } = {}
	local function loose(bit: BasePart, at: Vector3, speed: Vector3, heavy: number)
		if still then
			bit:Destroy()
			return
		end
		table.insert(
			bits,
			{ part = bit, at = at, speed = speed, spin = math.random() * 6, life = 1.4, heavy = heavy }
		)
	end

	-- The pit -----------------------------------------------------------------------------------
	local colX = if double then 8.5 else 8.05
	local colW = if double then 4.1 else 5
	do
		-- lane with a chequered line on both sides
		part(
			"Lane",
			21.4,
			0.12,
			6.4,
			0,
			floor + 0.06,
			3.1,
			{ Color = COLORS.road, Material = Enum.Material.Asphalt }
		)
		for i = 0, 20 do
			part("Curb", 1.02, 0.16, 0.34, -10.2 + i * 1.02, floor + 0.08, 6.4, {
				Color = if i % 2 == 0 then COLORS.red else COLORS.white,
			})
		end
		if not ctx.board then -- the station has its own garage wall
			part("Wall", 21.4, 12.2, 0.2, 0, floor + 6.1, -0.35, { Color = hex("#2A2F37") })
			for i = 0, 3 do
				part("Rib", 0.12, 12.2, 0.1, -8 + i * 5.33, floor + 6.1, -0.2, { Color = hex("#343A44") })
			end
			part("WallStripe", 21.4, 0.24, 0.06, 0, floor + 2.7, -0.2, { Color = COLORS.red })
			for i = 0, 41 do
				for row = 0, 1 do
					part("Flag", 0.51, 0.26, 0.05, -10.45 + i * 0.51, 4.98 + row * 0.26, -0.2, {
						Color = if (i + row) % 2 == 0 then COLORS.white else COLORS.black,
					})
				end
			end
		end
		for i = -1, 1 do
			local lamp = part("Lamp", 0.2, 0.2, 0.2, i * 7.5, 3.4, 9, { Transparency = 1 })
			local light = Instance.new("PointLight")
			light.Range, light.Brightness, light.Color = 24, if ctx.board then 0.3 else 0.8, hex("#FFF3E2")
			light.Parent = lamp
		end
	end

	-- Boxes -------------------------------------------------------------------------------------
	type Box = {
		id: string,
		prop: BoardKit.Prop,
		bounce: BoardKit.Spring,
		x: number,
		count: number,
		label: TextLabel,
		w: number,
		rim: BasePart,
	}
	local boxes: { Box } = {}
	local BOX_H = if double then 2.5 else 2.9
	for i, id in { "reuse", "recycle" } do
		local w = colW / 2 - 0.12
		local x = -colX + (i - 1.5) * (colW / 2 + 0.02)
		local color = if id == "reuse" then COLORS.green else COLORS.red
		local dark = if id == "reuse" then COLORS.greenDark else COLORS.redDark
		local prop = BoardKit.prop(board, "Box_" .. id)
		local front =
			prop.add("Front", Vector3.new(w, BOX_H, 0.14), CFrame.new(0, BOX_H / 2, 0.9), { Color = color })
		prop.add(
			"Back",
			Vector3.new(w, BOX_H + 0.3, 0.14),
			CFrame.new(0, BOX_H / 2 + 0.15, -0.9),
			{ Color = dark }
		)
		prop.add(
			"Left",
			Vector3.new(0.14, BOX_H, 1.8),
			CFrame.new(-w / 2 + 0.07, BOX_H / 2, 0),
			{ Color = dark }
		)
		prop.add(
			"Right",
			Vector3.new(0.14, BOX_H, 1.8),
			CFrame.new(w / 2 - 0.07, BOX_H / 2, 0),
			{ Color = dark }
		)
		prop.add(
			"Inside",
			Vector3.new(w - 0.2, 0.1, 1.7),
			CFrame.new(0, BOX_H * 0.7, 0),
			{ Color = COLORS.black }
		)
		local rim = prop.add(
			"Rim",
			Vector3.new(w + 0.08, 0.14, 0.2),
			CFrame.new(0, BOX_H, 0.92),
			{ Color = COLORS.white }
		)
		local gui = BoardKit.screen(front, 240, math.round(240 * BOX_H / w), 0.4)
		local tall = 240 * BOX_H / w
		-- a tick for what works, a cross for what is dead: the same signs as on the parts
		UIKit.box(gui, 120, tall * 0.34, 104, 104, COLORS.white, { c = true, rr = 0.5 })
		if id == "reuse" then
			UIKit.box(gui, 102, tall * 0.34 + 10, 40, 15, color, { c = true, rot = 45, r = 4 })
			UIKit.box(gui, 132, tall * 0.34 - 1, 66, 15, color, { c = true, rot = -50, r = 4 })
		else
			UIKit.box(gui, 120, tall * 0.34, 72, 15, color, { c = true, rot = 45, r = 4 })
			UIKit.box(gui, 120, tall * 0.34, 72, 15, color, { c = true, rot = -45, r = 4 })
		end
		text(
			gui,
			0,
			tall * 0.56,
			240,
			54,
			if id == "reuse" then "REUSE" else "RECYCLE",
			{ TextSize = 50, heavy = true }
		)
		local label = text(
			gui,
			0,
			tall * 0.74,
			240,
			40,
			if id == "reuse" then "still works" else "dead",
			{ TextSize = 34 }
		)
		boxes[i] = {
			id = id,
			prop = prop,
			bounce = BoardKit.spring(1, 300, 12),
			x = x,
			count = 0,
			label = label,
			w = w,
			rim = rim,
		}
		prop.pose(CFrame.new(x, floor + 0.12, 2.4))
	end
	local function boxFrame(box: Box): CFrame
		return CFrame.new(box.x, floor + BOX_H * 0.62, 3.3)
	end

	-- Shelf and bench -----------------------------------------------------------------------------
	local items: { Item } = {}
	local shelf = Logic.shelf(ctx.level, laptops)
	local shelfTop = if double then 4.05 else 3.95
	local shelfLow = if double then floor + 0.5 else -2.75
	local benchX = if double then -colX else colX
	local benchY = if double then -1.75 else -4.65
	local rows = if double then 6 else 3
	local perRow = #shelf / rows
	-- height of the rows from the top; a narrow shelf has one row for each part
	local shares = if double then { 1.7, 1.7, 1.45, 1.45, 2.15, 2.15 } else { 1, 1, 1 }
	local rowTop, rowH: { number } = { shelfTop }, {}
	do
		local sum = 0
		for _, h in shares do
			sum += h
		end
		for i, h in shares do
			rowH[i] = h * (shelfTop - shelfLow) / sum
			rowTop[i + 1] = rowTop[i] - rowH[i]
		end
	end
	local cellW = colW / perRow
	do
		local wood = { Color = hex("#4B535F"), Material = METAL }
		part(
			"ShelfBack",
			colW,
			shelfTop - shelfLow,
			0.12,
			colX,
			(shelfTop + shelfLow) / 2,
			0.7,
			{ Color = hex("#23282F") }
		)
		for i = -1, 1, 2 do
			part(
				"ShelfSide",
				0.14,
				shelfTop - shelfLow + 0.1,
				1.5,
				colX + i * colW / 2,
				(shelfTop + shelfLow) / 2,
				1.4,
				wood
			)
		end
		for i = 0, rows do
			part("ShelfPlate", colW, 0.12, 1.5, colX, rowTop[i + 1], 1.4, wood)
			if i > 0 then
				part("ShelfLip", colW, 0.2, 0.08, colX, rowTop[i + 1] + 0.05, 2.18, { Color = COLORS.red })
			end
		end
		local glow = part(
			"ShelfGlow",
			colW - 0.3,
			0.06,
			0.1,
			colX,
			shelfTop - 0.1,
			2,
			{ Color = COLORS.white, Material = NEON }
		)
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 8, 0.7, hex("#DCEBFF")
		light.Parent = glow
		part(
			"Bench",
			colW + 0.1,
			0.18,
			1.9,
			benchX,
			benchY - 1.05,
			1.9,
			{ Color = hex("#8A5A33"), Material = Enum.Material.Wood }
		)
		part(
			"BenchEdge",
			colW + 0.1,
			0.12,
			0.06,
			benchX,
			benchY - 1.05,
			2.88,
			{ Color = COLORS.steel, Material = METAL }
		)
		part("PegBoard", colW, 1.95, 0.1, benchX, benchY - 0.05, 0.9, { Color = hex("#343B45") })
		if not double then
			for i = -1, 1, 2 do
				part(
					"BenchLeg",
					0.24,
					benchY - 1.1 - floor,
					1.7,
					benchX + i * (colW / 2 - 0.2),
					(benchY - 1.1 + floor) / 2,
					1.9,
					wood
				)
			end
			part("BenchDrawer", colW - 0.6, 0.7, 1.5, benchX, benchY - 1.5, 1.9, { Color = COLORS.redDark })
			part(
				"BenchGrip",
				1.2,
				0.1,
				0.1,
				benchX,
				benchY - 1.5,
				2.72,
				{ Color = COLORS.steel, Material = METAL }
			)
		else
			for i = -1, 1, 2 do
				part("BenchArm", 0.16, 0.9, 1.4, benchX + i * (colW / 2 - 0.2), benchY - 1.55, 1.6, wood)
			end
		end
	end

	local function newItem(
		name: string,
		kind: string,
		fit: string,
		size: Vector2,
		home: CFrame,
		homeK: number
	): Item
		local item: Item = {
			prop = BoardKit.prop(board, name),
			kind = kind,
			fit = fit,
			size = size,
			at = home,
			k = homeK,
			mode = "home",
			home = home,
			homeK = homeK,
			rig = nil,
			new = true,
			bulge = 0,
			time = 0,
			from = home,
			to = home,
			misfit = 0,
		}
		table.insert(items, item)
		return item
	end

	-- The parts, all built the same way: old ones carry a tag WORKS or DEAD, new ones a label
	local function buildPart(item: Item, works: boolean?)
		local kind, w, h = item.kind, item.size.X, item.size.Y
		local add = item.prop.add
		local old = works ~= nil
		if kind == "battery" then
			add(
				"Body",
				Vector3.new(w, h, 0.34),
				CFrame.new(0, 0, 0.05),
				{ Color = if old then hex("#3A3F47") else hex("#20252C") }
			)
			add(
				"Cap",
				Vector3.new(w * 0.36, 0.16, 0.24),
				CFrame.new(if item.fit == "13" then -w * 0.2 else w * 0.2, h / 2 + 0.05, 0.05),
				{
					Color = COLORS.gold,
					Material = METAL,
				}
			)
			for i = 1, 3 do
				local sick = works == false
				add(
					"Cell" .. i,
					Vector3.new(w / 3 - 0.12, h - 0.16, if sick then 0.4 else 0.06),
					CFrame.new((i - 2) * w / 3, 0, if sick then 0.26 else 0.23)
						* CFrame.Angles(
							if sick then rad(i * 9 - 18) else 0,
							if sick then rad((i - 2) * 9) else 0,
							0
						),
					{ Color = if sick then hex("#6B7A3E") elseif old then hex("#4A505A") else hex("#2E3540") }
				)
			end
		elseif kind == "memory" then
			add(
				"Body",
				Vector3.new(w, h * 0.8, 0.12),
				CFrame.new(0, h * 0.1, 0),
				{ Color = if old then hex("#4A5A44") else hex("#157A4C") }
			)
			for i = 1, 4 do
				add(
					"Chip" .. i,
					Vector3.new(w / 4 - 0.14, h * 0.36, 0.1),
					CFrame.new((i - 2.5) * w / 4, h * 0.28, 0.08),
					{ Color = COLORS.ink }
				)
			end
			local notch = if item.fit == "4" then -0.55 else 0.55
			local left, right = notch - 0.13 + w / 2, w / 2 - notch - 0.13
			add(
				"GoldA",
				Vector3.new(left, 0.24, 0.1),
				CFrame.new(-w / 2 + left / 2, -h / 2 + 0.12, 0),
				{ Color = COLORS.gold, Material = METAL }
			)
			add(
				"GoldB",
				Vector3.new(right, 0.24, 0.1),
				CFrame.new(w / 2 - right / 2, -h / 2 + 0.12, 0),
				{ Color = COLORS.gold, Material = METAL }
			)
		end
		if kind ~= "screen" then
			local lw, lh =
				if kind == "battery" then w * 0.9 else w * 0.94,
				if kind == "battery" then h * 0.72 else h * 0.4
			local ly = if kind == "battery" then 0 else -h * 0.09
			if not old and info.lookalikes and kind == "memory" then
				lh, ly = h * 0.66, h * 0.06
			end
			local sticker = add(
				"Label",
				Vector3.new(lw, lh, 0.03),
				CFrame.new(0, ly, if kind ~= "battery" then 0.15 elseif works == false then 0.56 else 0.28),
				{
					Color = if old then hex("#C9C3B2") else COLORS.white,
				}
			)
			local pixels = 400
			local tall = pixels * lh / lw
			local gui = BoardKit.screen(sticker, pixels, math.round(tall), 0.3)
			local size = if kind == "battery"
				then (if item.fit == "13" then "13 inch" else "15 inch")
				else "TYPE " .. item.fit
			if works == nil then
				UIKit.box(gui, 0, 0, 16, tall, if kind == "battery" then COLORS.green else COLORS.steelDark)
				text(gui, 24, 0, if info.lookalikes then 366 else 250, tall, size, {
					TextSize = math.min(tall * 0.92, if info.lookalikes then 98 else 84),
					heavy = true,
					TextColor3 = COLORS.ink,
					TextXAlignment = if info.lookalikes
						then Enum.TextXAlignment.Center
						else Enum.TextXAlignment.Left,
				})
				text(
					gui,
					250,
					0,
					140,
					tall,
					if info.lookalikes then "" elseif kind == "battery" then "100 %" else "16 GB",
					{
						TextSize = math.min(tall * 0.6, 48),
						bold = true,
						TextColor3 = COLORS.greenDark,
						TextXAlignment = Enum.TextXAlignment.Right,
					}
				)
			else
				local tone = if works then COLORS.greenDark else COLORS.red
				UIKit.box(gui, 206, tall * 0.1, 184, tall * 0.8, tone, { r = 8 })
				text(gui, 206, tall * 0.1, 184, tall * 0.8, if works then "WORKS" else "DEAD", {
					TextSize = math.min(tall * 0.7, 56),
					heavy = true,
				})
				text(gui, 12, 0, 190, tall, if kind == "battery" then size else "2 GB", {
					TextSize = math.min(tall * 0.66, 52),
					bold = true,
					TextColor3 = COLORS.ink,
					TextXAlignment = Enum.TextXAlignment.Left,
				})
			end
		end
	end
	local function newScreen(item: Item): Face
		local w, h = item.size.X, item.size.Y
		item.prop.add("Body", Vector3.new(w, h, 0.12), CFrame.new(), { Color = COLORS.black })
		local glass = item.prop.add(
			"Glass",
			Vector3.new(w - 0.24, h - 0.24, 0.03),
			CFrame.new(0, 0, 0.07),
			{ Color = COLORS.black }
		)
		return buildFace(glass, w - 0.24, h - 0.24)
	end
	local screenFaces: { [any]: Face } = {}
	local function stock(index: number, slide: boolean)
		local name = shelf[index]
		local bits2 = string.split(name, ":")
		local col, row = (index - 1) % perRow, (index - 1) // perRow
		local size = PARTS[name]
		local k = math.min((cellW - 0.34) / size.X, (rowH[row + 1] - 0.45) / size.Y, 1.25)
		if perRow == 2 and bits2[1] ~= "memory" then
			-- both sizes at the same scale, so that the eye can compare
			local big = PARTS[bits2[1] .. ":15"]
			k = math.min(
				(colW - 0.5) / (PARTS[bits2[1] .. ":13"].X + big.X),
				(rowH[row + 1] - 0.45) / big.Y,
				1.25
			)
		end
		if double then
			k = math.min(
				(colW - 0.4) / size.X,
				(rowH[row + 1] - 0.45) / PARTS[bits2[1] .. (if bits2[1] == "memory" then ":4" else ":15")].Y,
				0.82
			)
		end
		local x = colX - colW / 2 + (col + 0.5) * cellW
		if perRow == 2 and bits2[1] ~= "memory" then
			local share = PARTS[bits2[1] .. ":13"].X
				/ (PARTS[bits2[1] .. ":13"].X + PARTS[bits2[1] .. ":15"].X)
			x = colX - colW / 2 + colW * (if col == 0 then share / 2 else (1 + share) / 2)
		end
		local y = rowTop[row + 2] + 0.14 + size.Y * k / 2
		local home = CFrame.new(x, y, 1.75) * CFrame.Angles(rad(-7), 0, 0)
		local item = newItem("Shelf_" .. bits2[1] .. bits2[2], bits2[1], bits2[2], size, home, k)
		if bits2[1] == "screen" then
			local face = newScreen(item)
			face.set("ok")
			-- the film that is on every new screen
			local cover =
				UIKit.box(face.gui, 0, 0, 480, face.h, hex("#CFE3F2"), { t = 0.03, z = 20, name = "Film" })
			text(
				cover,
				0,
				face.h * 0.14,
				480,
				170,
				bits2[2],
				{ TextSize = 100, heavy = true, TextColor3 = COLORS.ink, ZIndex = 21 }
			)
			text(
				cover,
				0,
				face.h * 0.56,
				480,
				80,
				"INCH",
				{ TextSize = 80, bold = true, TextColor3 = COLORS.ink, ZIndex = 21 }
			)
			screenFaces[item] = face
		else
			buildPart(item)
		end
		if slide then
			item.at = home * CFrame.new(0, 0, -1.4)
			item.k = 0.05
		end
		item.prop.pose(item.at, item.k)
	end
	for i = 1, #shelf do
		stock(i, false)
	end

	-- Tools ---------------------------------------------------------------------------------------
	local toolX = { -colW / 3, 0, colW / 3 }
	local can = newItem(
		"Can",
		"can",
		"",
		Vector2.new(1, 1.9),
		CFrame.new(benchX + toolX[1], benchY, 2.1),
		if double then 0.85 else 1
	)
	can.prop.add(
		"Body",
		Vector3.new(1.35, 0.8, 0.8),
		CFrame.new(0, -0.22, 0) * CFrame.Angles(0, 0, math.pi / 2),
		{ Shape = Enum.PartType.Cylinder, Color = hex("#2C7BD6") }
	)
	can.prop.add(
		"Band",
		Vector3.new(0.4, 0.83, 0.83),
		CFrame.new(0, -0.3, 0) * CFrame.Angles(0, 0, math.pi / 2),
		{ Shape = Enum.PartType.Cylinder, Color = COLORS.white }
	)
	can.prop.add(
		"Neck",
		Vector3.new(0.16, 0.56, 0.56),
		CFrame.new(0, 0.52, 0) * CFrame.Angles(0, 0, math.pi / 2),
		{ Shape = Enum.PartType.Cylinder, Color = COLORS.steel, Material = METAL }
	)
	can.prop.add("Head", Vector3.new(0.34, 0.24, 0.34), CFrame.new(0, 0.7, 0), { Color = COLORS.red })
	can.prop.add("Straw", Vector3.new(0.9, 0.08, 0.08), CFrame.new(-0.58, 0.74, 0), { Color = COLORS.red })
	do
		local label = can.prop.add(
			"Label",
			Vector3.new(0.6, 0.4, 0.03),
			CFrame.new(0, -0.3, 0.43),
			{ Color = COLORS.white }
		)
		local gui = BoardKit.screen(label, 150, 100, 0.3)
		text(gui, 0, 0, 150, 100, "AIR", { TextSize = 74, heavy = true, TextColor3 = hex("#2C7BD6") })
	end
	local cloth = newItem(
		"Cloth",
		"cloth",
		"",
		Vector2.new(1.5, 1.2),
		CFrame.new(benchX + toolX[2], benchY - 0.35, 2.1),
		if double then 0.85 else 1
	)
	for i = 0, 3 do
		cloth.prop.add(
			"Fold" .. i,
			Vector3.new(1.4 - i * 0.12, 0.98 - i * 0.1, 0.14),
			CFrame.new(i * 0.05, i * 0.05, -0.18 + i * 0.1) * CFrame.Angles(0, 0, rad(i * 5 - 6)),
			{
				Color = if i % 2 == 0 then hex("#FFD23F") else hex("#F2B90F"),
				Material = Enum.Material.Fabric,
			}
		)
	end
	local function newRoll()
		local item = newItem(
			"OkRoll",
			"ok",
			"",
			Vector2.new(1.5, 1.5),
			CFrame.new(benchX + toolX[3], benchY - 0.05, 2.25),
			if double then 0.85 else 1
		)
		item.prop.add(
			"Disc",
			Vector3.new(0.06, 1.44, 1.44),
			CFrame.Angles(0, math.pi / 2, 0),
			{ Shape = Enum.PartType.Cylinder, Color = COLORS.white }
		)
		item.prop.add(
			"Green",
			Vector3.new(0.07, 1.28, 1.28),
			CFrame.new(0, 0, 0.01) * CFrame.Angles(0, math.pi / 2, 0),
			{ Shape = Enum.PartType.Cylinder, Color = COLORS.greenDark }
		)
		local plate = item.prop.add(
			"Label",
			Vector3.new(1, 0.7, 0.02),
			CFrame.new(0, 0, 0.05),
			{ Color = COLORS.greenDark }
		)
		local gui = BoardKit.screen(plate, 200, 140, 0.2)
		text(gui, 0, 0, 200, 140, "OK", { TextSize = 100, heavy = true })
		return item
	end
	local roll = newRoll()
	do
		local x = benchX + toolX[3]
		local k = if double then 0.85 else 1
		BoardKit.part(
			board,
			"RollCore",
			Vector3.new(0.34, 1.6 * k, 1.6 * k),
			CFrame.new(x, benchY - 0.05, 1.95) * CFrame.Angles(0, math.pi / 2, 0),
			{ Shape = Enum.PartType.Cylinder, Color = COLORS.cream }
		)
	end

	-- What marks the next grip ----------------------------------------------------------------------
	local marker: { BasePart } = {}
	for i = 1, 8 do
		marker[i] = part(
			"Marker",
			0.1,
			0.1,
			0.05,
			0,
			0,
			0,
			{ Color = COLORS.yellow, Material = NEON, Transparency = 1 }
		)
	end
	local function showMarker(frame: CFrame?, w: number, h: number, pulse: number)
		for i, bar in marker do
			if not frame then
				bar.Transparency = 1
				continue
			end
			local sx, sy = if i % 2 == 0 then 1 else -1, if (i - 1) % 4 < 2 then 1 else -1
			local lying = i <= 4
			local long = math.min(0.5, math.min(w, h) * 0.3)
			local hw, hh = w / 2 + 0.12 + pulse * 0.1, h / 2 + 0.12 + pulse * 0.1
			bar.Size = if lying then Vector3.new(long, 0.09, 0.05) else Vector3.new(0.09, long, 0.05)
			bar.CFrame = board.at
				* frame
				* CFrame.new(
					sx * (hw - (if lying then long / 2 else 0)),
					sy * (hh - (if lying then 0 else long / 2)),
					0.12
				)
			bar.Transparency = 0.1 + pulse * 0.5
		end
	end

	-- Laptops -----------------------------------------------------------------------------------------
	type Rig = {
		l: Logic.Laptop,
		bay: any,
		w: number,
		d: number,
		scale: number,
		state: string, -- in, work, close, out, away, parade
		side: string,
		x: BoardKit.Spring,
		z: BoardKit.Spring,
		shake: BoardKit.Spring,
		theta: BoardKit.Spring,
		lid: BoardKit.Spring,
		cover: BoardKit.Spring,
		lift: BoardKit.Spring,
		hop: number,
		baseProp: BoardKit.Prop,
		lidProp: BoardKit.Prop,
		coverProp: BoardKit.Prop,
		fanProp: BoardKit.Prop,
		cart: BoardKit.Prop,
		wheels: { BoardKit.Prop },
		slots: { [string]: Item },
		face: Face,
		crumbs: { { part: BasePart, at: CFrame } },
		dust: { { part: BasePart, at: CFrame, left: number, size: number } },
		smudges: { { frame: Frame, x: number, y: number, left: number } },
		peel: Item?,
		swing: Logic.Swing,
		time: number, -- on the pit clock
		fan: number,
		turn: number,
		bar: { box: Frame, fill: Frame, label: TextLabel, ask: Frame }?,
		F: CFrame,
		T: CFrame,
		B: CFrame,
		L: CFrame,
	}
	type Bay = {
		id: number,
		x: number,
		rig: Rig?,
		lamps: { BasePart },
		glow: PointLight,
		clockLabel: TextLabel,
		slip: BoardKit.Mover,
		slipGui: SurfaceGui,
		slipW: number,
		slipH: number,
		slipHome: Vector3,
		stopped: number,
	}
	local rigs: { Rig } = {}
	local bays: { Bay } = {}
	local SCALE = if double then 0.74 else 1
	local nextLaptop = 1
	local function deck(rig: Rig): number
		return floor + 3.1 * rig.scale
	end

	local function slotFrame(rig: Rig, kind: string): CFrame
		local k = rig.scale
		if kind == "battery" then
			return rel(rig.B, CFrame.new(0, -rig.d / 2 + 1.02, 0.02), k)
		elseif kind == "memory" then
			return rel(rig.B, CFrame.new(-rig.w / 2 + 1.68, rig.d / 2 - 1.02, 0.06), k)
		end
		return rel(rig.L, CFrame.new(0, rig.d / 2 + 0.05, 0.06), k)
	end
	local function fanFrame(rig: Rig): CFrame
		return rel(rig.B, CFrame.new(rig.w / 2 - 1.55, rig.d / 2 - 1.06, 0.05), rig.scale)
	end
	local function peelFrame(rig: Rig): CFrame
		return rel(rig.L, CFrame.new(rig.w / 2 - 1.55, 0.85, 0.34) * CFrame.Angles(0, 0, rad(-6)), rig.scale)
	end

	local function buildRig(laptop: Logic.Laptop, bay: Bay): Rig
		local size = SIZES[laptop.inch]
		local w, d = size.X, size.Y
		local look = LOOKS[laptop.look]
		local id = tostring(laptop.id)
		local metal = { Color = look, Material = METAL }

		-- the trolley: a small racing car without the car
		local cart = BoardKit.prop(board, "Cart" .. id)
		cart.add("Frame", Vector3.new(6.6, 0.5, 2.6), CFrame.new(0, 1.25, 0), { Color = COLORS.red })
		cart.add("Nose", Vector3.new(6, 0.26, 2.9), CFrame.new(0, 1.05, 0), { Color = COLORS.ink })
		cart.add("Stripe", Vector3.new(6.62, 0.12, 2.62), CFrame.new(0, 1.3, 0), { Color = COLORS.white })
		local plate = cart.add(
			"Plate",
			Vector3.new(1.3, 0.84, 0.06),
			CFrame.new(-1.1, 1.75, 1.32),
			{ Color = COLORS.white }
		)
		local plateGui = BoardKit.screen(plate, 180, 116, 0.3)
		text(
			plateGui,
			0,
			0,
			180,
			116,
			tostring(laptop.id),
			{ TextSize = 96, heavy = true, TextColor3 = COLORS.ink }
		)
		cart.add("Box", Vector3.new(4.2, 0.9, 1.9), CFrame.new(0, 1.9, 0.1), { Color = hex("#2B3038") })
		local button = cart.add(
			"Flip" .. bay.id,
			Vector3.new(0.2, 0.94, 0.94),
			CFrame.new(1.1, 1.9, 1.15) * CFrame.Angles(0, math.pi / 2, 0),
			{
				Shape = Enum.PartType.Cylinder,
				Color = COLORS.yellow,
			}
		)
		button:SetAttribute("Flip", true)
		cart.add(
			"FlipRing",
			Vector3.new(0.16, 1.14, 1.14),
			CFrame.new(1.1, 1.9, 1.08) * CFrame.Angles(0, math.pi / 2, 0),
			{
				Shape = Enum.PartType.Cylinder,
				Color = COLORS.black,
			}
		)
		local face = cart.add(
			"FlipFace",
			Vector3.new(0.66, 0.66, 0.02),
			CFrame.new(1.1, 1.9, 1.26),
			{ Color = COLORS.yellow }
		)
		local faceGui = BoardKit.screen(face, 100, 100, 0.3)
		text(faceGui, 0, -4, 100, 100, "F", { TextSize = 92, heavy = true, TextColor3 = COLORS.ink })
		cart.add(
			"Post",
			Vector3.new(0.5, 1, 0.5),
			CFrame.new(0, 2.8, 0),
			{ Color = COLORS.steel, Material = METAL }
		)
		cart.add(
			"Deck",
			Vector3.new(5.2, 0.16, 1.5),
			CFrame.new(0, 3, 0),
			{ Color = COLORS.steelDark, Material = METAL }
		)
		cart.add("DeckLip", Vector3.new(5.2, 0.3, 0.12), CFrame.new(0, 3.08, 0.8), { Color = COLORS.rubber })
		local wheels = {}
		for i = 1, 4 do
			local wheel = BoardKit.prop(board, "Wheel" .. id .. "_" .. i)
			local turned = CFrame.Angles(0, math.pi / 2, 0)
			wheel.add(
				"Tyre",
				Vector3.new(0.72, 1.9, 1.9),
				turned,
				{ Shape = Enum.PartType.Cylinder, Color = COLORS.rubber }
			)
			if i <= 2 then
				wheel.add(
					"Mark",
					Vector3.new(0.04, 1.56, 1.56),
					CFrame.new(0, 0, 0.36) * turned,
					{ Shape = Enum.PartType.Cylinder, Color = COLORS.yellow }
				)
				wheel.add(
					"Side",
					Vector3.new(0.05, 1.44, 1.44),
					CFrame.new(0, 0, 0.37) * turned,
					{ Shape = Enum.PartType.Cylinder, Color = COLORS.rubber }
				)
				wheel.add(
					"Rim",
					Vector3.new(0.06, 1.02, 1.02),
					CFrame.new(0, 0, 0.38) * turned,
					{ Shape = Enum.PartType.Cylinder, Color = COLORS.steel, Material = METAL }
				)
				for s = 0, 2 do
					wheel.add(
						"Spoke" .. s,
						Vector3.new(0.14, 0.96, 0.05),
						CFrame.new(0, 0, 0.42) * CFrame.Angles(0, 0, s * math.pi / 3),
						{ Color = COLORS.ink }
					)
				end
				wheel.add(
					"Nut",
					Vector3.new(0.12, 0.26, 0.26),
					CFrame.new(0, 0, 0.45) * turned,
					{ Shape = Enum.PartType.Cylinder, Color = COLORS.red }
				)
			end
			wheels[i] = wheel
		end

		-- base
		local base = BoardKit.prop(board, "Base" .. id)
		base.add("Body", Vector3.new(w, THICK, d), CFrame.new(), metal)
		local keys = base.add(
			"Keys",
			Vector3.new(w - 0.24, d - 0.24, 0.04),
			CFrame.new(0, THICK / 2 + 0.01, 0) * SIDE_UP,
			{ Color = look }
		)
		do
			local kw = 600
			local kh = math.round(600 * (d - 0.24) / (w - 0.24))
			local gui = BoardKit.screen(keys, kw, kh, 0.55)
			UIKit.box(gui, 0, 0, kw, kh, look:Lerp(COLORS.black, 0.25))
			UIKit.box(gui, 18, 16, kw - 36, kh * 0.58, COLORS.black, { r = 10 })
			local rowsOfKeys = { 13, 12, 12, 11 }
			local keyH = (kh * 0.58 - 16) / 5
			for row, count in rowsOfKeys do
				local keyW = (kw - 52) / count
				for i = 1, count do
					local special = laptop.id % 3 == 0 and row == 2 and i == 3
					UIKit.box(
						gui,
						26 + (i - 1) * keyW + 2,
						24 + (row - 1) * keyH + 2,
						keyW - 5,
						keyH - 5,
						if special then COLORS.red else hex("#3A414C"),
						{ r = 5 }
					)
				end
			end
			UIKit.box(gui, 170, 24 + 4 * keyH + 2, 260, keyH - 5, hex("#3A414C"), { r = 5 })
			for i = 0, 5 do
				UIKit.box(
					gui,
					if i < 3 then 28 + i * 46 else 298 + i * 46,
					24 + 4 * keyH + 2,
					41,
					keyH - 5,
					hex("#3A414C"),
					{ r = 5 }
				)
			end
			UIKit.box(gui, 200, kh * 0.67, 200, kh * 0.27, look:Lerp(COLORS.white, 0.12), { r = 8 })
		end
		-- inside, seen when the cover is open
		local inner = base.add(
			"Inner",
			Vector3.new(w - 0.2, d - 0.2, 0.04),
			CFrame.new(0, -THICK / 2 - 0.0, 0) * SIDE_DOWN,
			{ Color = COLORS.board }
		)
		do
			local iw = 600
			local ih = math.round(600 * (d - 0.2) / (w - 0.2))
			local gui = BoardKit.screen(inner, iw, ih, 0.4)
			UIKit.box(gui, 0, 0, iw, ih, hex("#174B35"))
			for i = 1, 9 do
				UIKit.box(gui, 20, 14 + i * 19, 560, 3, hex("#2F7A57"), { t = 0.2 })
				UIKit.box(gui, 40 + i * 58, 12, 3, ih - 24, hex("#2F7A57"), { t = 0.35 })
			end
			for i = 0, 3 do
				UIKit.box(
					gui,
					290 + (i % 2) * 34,
					40 + i * 40,
					26,
					26,
					COLORS.ink,
					{ r = 3, stroke = COLORS.gold, sw = 2 }
				)
			end
			for _, at in { { 8, 8 }, { iw - 26, 8 }, { 8, ih - 26 }, { iw - 26, ih - 26 } } do
				UIKit.box(gui, at[1], at[2], 18, 18, COLORS.steel, { rr = 0.5 })
			end
		end
		local battery = PARTS["battery:" .. laptop.inch]
		local function flatBox(
			name: string,
			bw: number,
			bh: number,
			x: number,
			y: number,
			z: number,
			thick: number,
			props: any
		): BasePart
			return base.add(
				name,
				Vector3.new(bw, bh, thick),
				CFrame.new(0, -THICK / 2, 0) * SIDE_DOWN * CFrame.new(x, y, z),
				props
			)
		end
		local bx, by = 0, -d / 2 + 1.02
		local slotBattery = flatBox(
			"Slot_battery",
			battery.X + 0.16,
			battery.Y + 0.14,
			bx,
			by,
			0.02,
			0.04,
			{ Color = COLORS.black }
		)
		do
			local gui = BoardKit.screen(slotBattery, 400, math.round(400 * battery.Y / battery.X), 0.3)
			UIKit.box(
				gui,
				8,
				8,
				384,
				400 * battery.Y / battery.X - 16,
				COLORS.black,
				{ t = 1, stroke = COLORS.yellow, sw = 5, r = 10 }
			)
			text(
				gui,
				0,
				0,
				400,
				400 * battery.Y / battery.X,
				laptop.inch .. " inch battery",
				{ TextSize = 48, bold = true, TextColor3 = COLORS.yellow }
			)
		end
		flatBox(
			"BatteryGold",
			battery.X * 0.36,
			0.14,
			if laptop.inch == "13" then -battery.X * 0.2 else battery.X * 0.2,
			by + battery.Y / 2 + 0.12,
			0.1,
			0.2,
			{ Color = COLORS.gold, Material = METAL }
		)
		local mx, my = -w / 2 + 1.68, d / 2 - 1.02
		local slotMemory =
			flatBox("Slot_memory", 2.86, 1.1, mx, my + 0.04, 0.02, 0.04, { Color = COLORS.black })
		do
			local gui = BoardKit.screen(slotMemory, 400, 154, 0.3)
			text(
				gui,
				0,
				4,
				400,
				100,
				"TYPE " .. laptop.ram,
				{ TextSize = 72, bold = true, TextColor3 = COLORS.yellow }
			)
		end
		flatBox("MemoryRail", 2.9, 0.18, mx, my - 0.6, 0.1, 0.22, { Color = COLORS.white })
		flatBox(
			"MemoryKey",
			0.2,
			0.3,
			mx + (if laptop.ram == "4" then -0.55 else 0.55),
			my - 0.42,
			0.1,
			0.14,
			{ Color = COLORS.yellow }
		)
		for i = -1, 1, 2 do
			flatBox(
				"MemoryClip" .. i,
				0.1,
				0.9,
				mx + i * 1.46,
				my,
				0.1,
				0.2,
				{ Color = COLORS.steel, Material = METAL }
			)
		end
		flatBox(
			"Pipe",
			w * 0.3,
			0.22,
			w / 2 - 3,
			d / 2 - 0.36,
			0.06,
			0.12,
			{ Color = COLORS.copper, Material = METAL }
		)
		base.add(
			"FanRing",
			Vector3.new(0.12, 2, 2),
			CFrame.new(0, -THICK / 2, 0)
				* SIDE_DOWN
				* CFrame.new(w / 2 - 1.55, d / 2 - 1.06, 0.03)
				* CFrame.Angles(0, math.pi / 2, 0),
			{ Shape = Enum.PartType.Cylinder, Color = COLORS.ink }
		)
		local fan = BoardKit.prop(board, "Fan" .. id)
		for i = 0, 6 do
			fan.add(
				"Blade" .. i,
				Vector3.new(0.3, 0.72, 0.05),
				CFrame.Angles(0, 0, i * 2 * math.pi / 7)
					* CFrame.new(0, 0.52, 0.1)
					* CFrame.Angles(0, rad(28), 0),
				{ Color = hex("#5E6B7C") }
			)
		end
		fan.add(
			"Hub",
			Vector3.new(0.16, 0.56, 0.56),
			CFrame.new(0, 0, 0.12) * CFrame.Angles(0, math.pi / 2, 0),
			{ Shape = Enum.PartType.Cylinder, Color = COLORS.red }
		)

		-- lid
		local lid = BoardKit.prop(board, "Lid" .. id)
		lid.add("Body", Vector3.new(w, d, 0.16), CFrame.new(0, d / 2, -0.12), metal)
		lid.add(
			"Slot_screen",
			Vector3.new(w - 0.16, d - 0.16, 0.04),
			CFrame.new(0, d / 2, -0.02),
			{ Color = hex("#262B33") }
		)
		for i = -1, 1, 2 do
			lid.add(
				"Hinge" .. i,
				Vector3.new(0.9, 0.24, 0.24),
				CFrame.new(i * w * 0.3, 0, -0.05),
				{ Shape = Enum.PartType.Cylinder, Color = COLORS.ink }
			)
			lid.add(
				"Cable" .. i,
				Vector3.new(0.14, d * 0.5, 0.04),
				CFrame.new(i * w * 0.2, d * 0.35, 0.01),
				{ Color = if i < 0 then COLORS.yellow else COLORS.red }
			)
		end
		-- the outside of the lid: a badge with the name
		local badge = lid.add(
			"Badge",
			Vector3.new(w * 0.62, 1, 0.03),
			CFrame.new(0, d * 0.32, -0.22) * CFrame.Angles(math.pi, 0, 0),
			{ Color = COLORS.white }
		)
		local badgeGui = BoardKit.screen(badge, 460, math.round(460 / (w * 0.62)), 0.4)
		text(
			badgeGui,
			0,
			0,
			460,
			460 / (w * 0.62),
			laptop.name,
			{ TextSize = 66, heavy = true, TextColor3 = COLORS.ink }
		)
		lid.add(
			"Dot",
			Vector3.new(0.03, 0.7, 0.7),
			CFrame.new(0, d * 0.7, -0.21) * CFrame.Angles(0, math.pi / 2, 0),
			{ Shape = Enum.PartType.Cylinder, Color = look:Lerp(COLORS.white, 0.5) }
		)

		-- cover of the bottom, a tailgate
		local cover = BoardKit.prop(board, "Cover" .. id)
		cover.add(
			"Body",
			Vector3.new(w - 0.06, d - 0.06, 0.1),
			CFrame.new(0, d / 2, 0.06),
			{ Color = look:Lerp(COLORS.black, 0.35), Material = METAL }
		)
		for i = -1, 1, 2 do
			for y = 0, 1 do
				cover.add(
					`Foot{i}{y}`,
					Vector3.new(0.8, 0.2, 0.12),
					CFrame.new(i * (w / 2 - 0.7), 0.4 + y * (d - 0.8), 0.14),
					{ Color = COLORS.rubber }
				)
			end
		end
		for i = 0, 5 do
			cover.add(
				"Vent" .. i,
				Vector3.new(0.12, 0.9, 0.04),
				CFrame.new(w / 2 - 2.1 + i * 0.24, d * 0.6, 0.11),
				{ Color = COLORS.black }
			)
		end

		local rig: Rig = {
			l = laptop,
			bay = bay,
			w = w,
			d = d,
			scale = SCALE,
			state = "in",
			side = "lid",
			x = BoardKit.spring(if double and bay.id == 2 then 19 else -19, 26, 9.4),
			z = BoardKit.spring(5, 26, 10),
			shake = BoardKit.spring(0, 420, 20),
			theta = BoardKit.spring(75, 60, 12),
			lid = BoardKit.spring(0, 60, 11),
			cover = BoardKit.spring(0, 70, 9),
			lift = BoardKit.spring(0, 80, 14),
			hop = 0,
			baseProp = base,
			lidProp = lid,
			coverProp = cover,
			fanProp = fan,
			cart = cart,
			wheels = wheels,
			slots = {},
			face = nil :: any,
			crumbs = {},
			dust = {},
			smudges = {},
			swing = Logic.swing(),
			time = 0,
			fan = 0,
			turn = 0,
			F = CFrame.new(),
			T = CFrame.new(),
			B = CFrame.new(),
			L = CFrame.new(),
		}
		-- the old parts
		for kind, slot in laptop.slots do
			local item = newItem(
				"Old_" .. kind .. id,
				kind,
				slot.fit,
				PARTS[kind .. ":" .. slot.fit],
				CFrame.new(),
				rig.scale
			)
			item.mode, item.rig, item.new = "seat", rig, false
			if kind == "screen" then
				local screen = newScreen(item)
				rig.face = screen
				screenFaces[item] = screen
				if Logic.has(laptop, "screen") then
					local gui = screen.gui
					local cx, cy = ctx.random:NextInteger(120, 360), ctx.random:NextInteger(60, 160)
					UIKit.box(gui, cx - 90, 0, 26, screen.h, COLORS.black, { z = 11 })
					for i, tone in { "#19F0FF", "#FF2BD6", "#4DFF3D" } do
						UIKit.box(gui, cx - 90 + i * 7, 0, 3, screen.h, hex(tone), { z = 12 })
					end
					for i = 1, 11 do
						local angle = i * 360 / 11 + ctx.random:NextInteger(-12, 12)
						local long = ctx.random:NextInteger(110, 330)
						local a = rad(angle)
						UIKit.box(
							gui,
							cx + math.cos(a) * long / 2,
							cy + math.sin(a) * long / 2,
							long,
							5,
							COLORS.white,
							{ c = true, rot = angle, z = 13, t = 0.05 }
						)
						local b = rad(angle + 16)
						UIKit.box(
							gui,
							cx + math.cos(b) * 62,
							cy + math.sin(b) * 62,
							40,
							4,
							COLORS.white,
							{ c = true, rot = angle + 106, z = 13, t = 0.2 }
						)
					end
					UIKit.box(gui, cx, cy, 30, 30, COLORS.white, { c = true, rr = 0.5, z = 14, t = 0.1 })
				end
			else
				buildPart(item, slot.works)
			end
			rig.slots[kind] = item
		end
		if Logic.has(laptop, "crumbs") then
			local tones = { hex("#D9A55B"), hex("#B97A35"), hex("#EBCB8B"), hex("#8A5A2B") }
			for i = 1, 26 do
				local big = i <= 3
				local s = if big then 0.5 else 0.14 + ctx.random:NextNumber() * 0.2
				local crumb = part(
					"Crumb",
					s * 1.2,
					s,
					s * (if big then 0.7 else 0.9),
					0,
					-50,
					0,
					{ Color = tones[i % 4 + 1] }
				)
				if big then
					(crumb :: any).Shape = Enum.PartType.Ball
				end
				table.insert(rig.crumbs, {
					part = crumb,
					at = CFrame.new(
						(ctx.random:NextNumber() - 0.5) * (w - 0.9),
						(ctx.random:NextNumber() * 0.75 - 0.32) * (d - 0.6),
						s * 0.4
					) * CFrame.Angles(ctx.random:NextNumber() * 3, 0, ctx.random:NextNumber() * 3),
				})
			end
		end
		if Logic.has(laptop, "dust") then
			for i = 1, 20 do
				local angle, far = i * 2.4, 1.02 * math.sqrt(i / 20)
				local s = 0.4 + ctx.random:NextNumber() * 0.4
				table.insert(rig.dust, {
					part = part("Dust", s, s, s, 0, -50, 0, {
						Shape = Enum.PartType.Ball,
						Color = COLORS.dust:Lerp(COLORS.white, ctx.random:NextNumber() * 0.25),
						Material = Enum.Material.Fabric,
					}),
					at = CFrame.new(math.cos(angle) * far, math.sin(angle) * far, 0.2),
					left = 1,
					size = s,
				})
			end
		end
		if Logic.has(laptop, "smudge") then
			local layer = UIKit.box(
				rig.face.gui,
				0,
				0,
				480,
				rig.face.h,
				COLORS.white,
				{ t = 1, z = 15, name = "Smudges" }
			)
			for i = 1, 9 do
				local x = 60 + ((i - 1) % 3) * 180 + ctx.random:NextInteger(-34, 34)
				local y = rig.face.h * (0.2 + 0.3 * ((i - 1) // 3)) + ctx.random:NextInteger(-18, 18)
				local blob = UIKit.box(
					layer,
					x,
					y,
					ctx.random:NextInteger(110, 160),
					ctx.random:NextInteger(70, 100),
					hex("#CDBB97"),
					{ c = true, rr = 0.5, t = 0.25, z = 15, rot = ctx.random:NextInteger(-40, 40) }
				)
				for ring = 1, 3 do
					local ringBox = UIKit.box(
						blob,
						0,
						0,
						0,
						0,
						COLORS.white,
						{ t = 1, rr = 0.5, z = 16, stroke = hex("#8C7A58"), sw = 4, st = 0.2 }
					)
					ringBox.AnchorPoint = Vector2.new(0.5, 0.5)
					ringBox.Position, ringBox.Size =
						UDim2.fromScale(0.5, 0.5), UDim2.fromScale(ring * 0.24, ring * 0.26)
				end
				table.insert(rig.smudges, { frame = blob, x = x, y = y, left = 1 })
			end
		end
		if Logic.has(laptop, "update") then
			local item = newItem("Peel" .. id, "peel", "", Vector2.new(2.7, 1.25), CFrame.new(), rig.scale)
			item.mode, item.rig = "seat", rig
			local paper =
				item.prop.add("Label", Vector3.new(2.7, 1.25, 0.03), CFrame.new(), { Color = COLORS.yellow })
			local gui = BoardKit.screen(paper, 270, 125, 0.2)
			UIKit.box(gui, 0, 0, 270, 125, COLORS.yellow, { stroke = COLORS.black, sw = 6 })
			text(gui, 0, 8, 270, 54, "DO NOT", { TextSize = 58, heavy = true, TextColor3 = COLORS.ink })
			text(gui, 0, 58, 270, 54, "UPDATE", { TextSize = 58, heavy = true, TextColor3 = COLORS.ink })
			rig.peel = item
		end
		table.insert(rigs, rig)
		return rig
	end

	-- Bays ----------------------------------------------------------------------------------------------
	for i = 1, info.bays do
		local x = if double then (i - 1.5) * 6.15 else 0
		local gantryY = if double then 4.35 else 4.1
		local wide = if double then 5.4 else 6.4
		part("Gantry", wide, 0.95, 0.4, x, gantryY, 0, { Color = COLORS.black })
		-- a painted front, so that the lights do not wash out the black
		local front = part("Clock", wide, 0.95, 0.04, x, gantryY, 0.2, { Color = COLORS.black })
		local gui = BoardKit.screen(front, 640, math.round(640 * 0.95 / wide))
		local high = 640 * 0.95 / wide
		UIKit.box(gui, 0, 0, 640, high, hex("#0E1115"))
		UIKit.box(gui, 0, high - 6, 640, 6, COLORS.red)
		UIKit.box(gui, 340, 10, 284, high - 26, hex("#25070D"), { r = 8 })
		local label = text(gui, 340, 6, 284, high - 22, "0.0", {
			TextSize = 84,
			heavy = true,
			TextColor3 = hex("#FF4B5C"),
		})
		local lamps = {}
		for lamp = 1, 3 do
			local lx = x - wide * 0.4 + (lamp - 1) * 0.92
			BoardKit.part(
				board,
				"LampRing",
				Vector3.new(0.16, 0.8, 0.8),
				CFrame.new(lx, gantryY, 0.2) * CFrame.Angles(0, math.pi / 2, 0),
				{ Shape = Enum.PartType.Cylinder, Color = COLORS.steelDark }
			)
			lamps[lamp] = part(
				"Light",
				0.62,
				0.62,
				0.62,
				lx,
				gantryY,
				0.2,
				{ Shape = Enum.PartType.Ball, Color = COLORS.ink }
			)
		end
		local glow = Instance.new("PointLight")
		glow.Range, glow.Brightness = 8, 0
		glow.Parent =
			part("GlowSpot", 0.2, 0.2, 0.2, x - wide * 0.25, gantryY - 0.4, 3.2, { Transparency = 1 })
		for side = -1, 1, 2 do
			part(
				"GantryPost",
				0.14,
				9.6,
				0.14,
				x + side * (wide / 2 - 0.1),
				floor + 4.8,
				-0.15,
				{ Color = COLORS.steelDark, Material = METAL }
			)
		end

		local slipW, slipH = if double then 5.3 else 4.8, if double then 2.75 else 5.6
		local prop = BoardKit.prop(board, "Slip" .. i)
		prop.add(
			"Clip",
			Vector3.new(slipW + 0.24, slipH + 0.24, 0.14),
			CFrame.new(0, 0, -0.1),
			{ Color = hex("#7A4A28"), Material = Enum.Material.Wood }
		)
		local paper =
			prop.add("Paper", Vector3.new(slipW, slipH, 0.04), CFrame.new(), { Color = COLORS.paper })
		prop.add(
			"ClipIron",
			Vector3.new(1.3, 0.3, 0.2),
			CFrame.new(0, slipH / 2 + 0.08, 0.04),
			{ Color = COLORS.steel, Material = METAL }
		)
		local home = if double then Vector3.new(x, 2.28, 0.35) else Vector3.new(-colX, 1, 1.4)
		local mover = BoardKit.mover(prop, home.X, 12, home.Z)
		bays[i] = {
			id = i,
			x = x,
			lamps = lamps,
			glow = glow,
			clockLabel = label,
			slip = mover,
			slipGui = BoardKit.screen(paper, 480, math.round(480 * slipH / slipW), 0.15),
			slipW = 480,
			slipH = 480 * slipH / slipW,
			slipHome = home,
			stopped = 0,
		}
	end

	local function setLight(bay: Bay, which: number)
		local tones = { hex("#FF2338"), hex("#FFB41F"), hex("#2BE07A") }
		for i, lamp in bay.lamps do
			lamp.Color = if i == which then tones[i] else tones[i]:Lerp(COLORS.black, 0.86)
			lamp.Material = if i == which then NEON else Enum.Material.SmoothPlastic
		end
		bay.glow.Color = tones[which]
		bay.glow.Brightness = 1.4
	end

	local function drawSlip(bay: Bay)
		local rig = bay.rig
		bay.slipGui:ClearAllChildren()
		if not rig then
			return
		end
		local l = rig.l
		local gui, w, h = bay.slipGui, bay.slipW, bay.slipH
		local top = if double then 62 else 96
		UIKit.box(gui, 0, 0, w, top, COLORS.red)
		text(
			gui,
			18,
			0,
			w - 110,
			top,
			l.name,
			{ TextSize = if double then 46 else 48, heavy = true, TextXAlignment = Enum.TextXAlignment.Left }
		)
		text(
			gui,
			w - 90,
			0,
			76,
			top,
			"#" .. l.id,
			{ TextSize = 40, bold = true, TextXAlignment = Enum.TextXAlignment.Right }
		)
		local y = top + 6
		text(gui, 18, y, w - 36, 36, l.owner, {
			TextSize = 30,
			bold = true,
			TextColor3 = hex("#6A6457"),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		y += if double then 38 else 44
		if not double then
			text(gui, 18, y, w - 36, 84, `"{l.quotes[l.slip[1]]}"`, {
				TextSize = 40,
				TextColor3 = COLORS.ink,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
			})
			y += 92
		end
		local corrected = false
		for _, kind in l.slip do
			local lie = l.wrong and l.wrong.says == kind
			local known = lie and found[l]
			local done = if lie then false else l.done[kind] == true
			local row = if double then 52 else 62
			UIKit.box(gui, 18, y + 8, 38, 38, COLORS.white, { stroke = COLORS.ink, sw = 4, r = 5 })
			if done then
				UIKit.box(gui, 29, y + 30, 20, 9, COLORS.greenDark, { c = true, rot = 45, r = 3 })
				UIKit.box(gui, 44, y + 24, 36, 9, COLORS.greenDark, { c = true, rot = -52, r = 3 })
			end
			text(gui, 72, y, w - 80, row - 4, TEXT.jobs[kind], {
				TextSize = 42,
				bold = true,
				TextColor3 = if done then hex("#7F8A7C") else COLORS.ink,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			if known then
				UIKit.box(gui, 66, y + row / 2 - 4, 340, 7, COLORS.red, { rot = -1.5 })
				corrected = true
				if double then
					local wide = 210
					UIKit.box(gui, w - wide - 8, y + 2, wide, row - 6, COLORS.paper)
				end
			end
			y += row
			if known and l.wrong then
				local fixed = l.done[l.wrong.real]
				text(gui, 72, y - 6, w - 80, 44, TEXT.jobs[l.wrong.real] .. "!", {
					TextSize = 40,
					heavy = true,
					TextColor3 = if fixed then COLORS.greenDark else COLORS.red,
					TextXAlignment = Enum.TextXAlignment.Left,
				})
				y += 40
			end
		end
		if not double then
			-- the house rule for old parts
			UIKit.box(gui, 0, h - 78, w, 78, hex("#E9E0C8"))
			UIKit.box(gui, 0, h - 78, w, 3, hex("#CFC4A6"))
			for i, words in { "works", "dead" } do
				local x = if i == 1 then 18 else w / 2 + 10
				UIKit.box(gui, x, h - 56, 36, 36, if i == 1 then COLORS.greenDark else COLORS.red, { r = 6 })
				text(gui, x + 46, h - 60, 180, 44, words, {
					TextSize = 36,
					bold = true,
					TextColor3 = COLORS.ink,
					TextXAlignment = Enum.TextXAlignment.Left,
				})
			end
		end
		if corrected and not double then
			text(
				gui,
				18,
				h - 122,
				w - 36,
				40,
				"corrected by the pit crew",
				{ TextSize = 28, TextColor3 = COLORS.red }
			)
		end
	end

	-- What happens ----------------------------------------------------------------------------------------
	local hand: Item? = nil
	local hovered: Item? = nil
	local grab = Vector3.zero
	local shaking: Rig? = nil
	local shakeFrom = 0
	local finale: () -> ()

	local function working(rig: Rig?): boolean
		return rig ~= nil and rig.state == "work"
	end
	local function settled(rig: Rig): boolean
		return math.abs(rig.theta.value - rig.theta.goal) < 14
	end
	local function mood(rig: Rig)
		if rig.state == "parade" then
			rig.face.set("party")
			return
		end
		local missing = Logic.missing(rig.l)
		if #missing == 0 then
			rig.face.set("ok")
			return
		end
		-- what the slip does not tell comes first
		local first = missing[1 + math.floor(clock / 2.2) % #missing]
		if rig.l.wrong and not rig.l.done[rig.l.wrong.real] and clock % 6 < 4 then
			first = rig.l.wrong.real
		end
		rig.face.set(first)
	end
	local function light(rig: Rig)
		setLight(rig.bay, if rig.state == "close" then 3 elseif #Logic.missing(rig.l) == 0 then 2 else 1)
	end
	local function turnTo(rig: Rig, side: string)
		if rig.side == side then
			return
		end
		rig.side = side
		rig.theta.goal = if side == "top" then 30 elseif side == "bottom" then -106 else 75
		rig.lid.goal = if side == "top" then 126 else 0
		rig.cover.goal = if side == "bottom" then 98 else 0
		rig.lift.goal = if side == "bottom" then 1.55 else 0
		rig.hop = 1
		Bus.fire("Sound", "door")
	end
	local function flip(rig: Rig?)
		if rig and working(rig) and not busy then
			if hand and hand.rig == rig and not hand.new and hand.kind ~= "peel" then
				ctx.status(TEXT.hints[Logic.boxOf(rig.l.slots[hand.kind])])
				return
			end
			turnTo(rig, if rig.side == "top" then "bottom" else "top")
		end
	end
	local function progress()
		ctx.progress(math.min(jobsDone / jobsAll, 1))
	end
	local function jobDone(rig: Rig, kind: string)
		jobsDone += 1
		quiet = 0
		progress()
		local l = rig.l
		if l.wrong and l.wrong.real == kind then
			found[l] = true
			ctx.good(TEXT.corrected)
		else
			ctx.good(TEXT.good[kind])
		end
		drawSlip(rig.bay)
		light(rig)
		if #Logic.missing(l) == 0 then
			ctx.status(TEXT.hints.sticker)
		end
	end

	local function enter(bay: Bay)
		local laptop = laptops[nextLaptop]
		if not laptop then
			bay.rig = nil
			bay.slip.go(bay.slipHome.X, 13, bay.slipHome.Z)
			for _, lamp in bay.lamps do
				lamp.Color, lamp.Material = COLORS.ink, Enum.Material.SmoothPlastic
			end
			bay.glow.Brightness = 0
			return
		end
		nextLaptop += 1
		local rig = buildRig(laptop, bay)
		bay.rig = rig
		rig.x.goal = bay.x
		rig.z.goal = 2.5
		drawSlip(bay)
		bay.slip.jump(bay.slipHome.X, 11, bay.slipHome.Z)
		bay.slip.go(bay.slipHome.X, bay.slipHome.Y, bay.slipHome.Z)
		bay.slip.roll.speed = 40
		setLight(bay, 1)
		mood(rig)
		Bus.fire("Sound", "swoosh")
		ctx.after(if still then 0.1 else 0.75, function()
			rig.state = "work"
			turnTo(rig, "top")
		end)
	end

	local function finishRig(rig: Rig)
		local bay = rig.bay
		rig.state = "close"
		jobsDone += 1
		progress()
		turnTo(rig, "lid")
		light(rig)
		local fast = rig.time <= Logic.par(rig.l)
		ctx.after(0.55, function()
			Bus.fire("Sound", "clock")
			ctx.good(nil)
			quiet = 0
			rig.hop = 0.7
			spark(rig.F.Position + Vector3.new(0, 0, 1), {
				count = if fast then 30 else 14,
				speed = if fast then 460 else 280,
				colors = { COLORS.green, COLORS.white, COLORS.yellow },
				size = 9,
			})
			ctx.status(if fast then string.format(TEXT.fast, rig.time) else TEXT.slow)
			if fast then
				ctx.after(0.25, function()
					Bus.fire("Sound", "coin")
				end)
			end
		end)
		ctx.after(1.15, function()
			rig.state = "out"
			rig.x.goal = if double and bay.id == 1 then -24 else 24
			rig.z.goal = 5
			Bus.fire("Sound", "van")
			gone += 1
			if gone == #laptops then
				busy = true
				ctx.after(0.55, function()
					finale()
				end)
				return
			end
			ctx.after(0.35, function()
				enter(bay)
				local left = #laptops - gone
				if left > 1 then
					ctx.status(string.format(TEXT.left, left))
				elseif left == 1 then
					ctx.status(TEXT.last)
				end
			end)
		end)
	end

	local function goHome(item: Item)
		if item.rig and not item.new then
			item.mode = "seat"
			Logic.back(item.rig.l, item.kind)
		elseif item.kind == "peel" then
			item.mode = "seat"
		else
			item.mode = "home"
		end
	end
	local function fly(item: Item, to: CFrame, arrive: (() -> ())?)
		item.mode, item.time, item.from, item.to, item.arrive = "fly", 0, item.at, to, arrive
	end
	local function remove(item: Item)
		item.mode = "gone"
		item.prop.model:Destroy()
		screenFaces[item] = nil
		local at = table.find(items, item)
		if at then
			table.remove(items, at)
		end
	end

	-- What the mouse touches ----------------------------------------------------------------------------------
	local function itemFrame(item: Item): (CFrame, number, number)
		return item.at, item.size.X * item.k, item.size.Y * item.k
	end
	local function visible(rig: Rig, item: Item): boolean
		if not working(rig) or not settled(rig) then
			return false
		end
		local side = if item.kind == "peel" then "top" else Logic.side[item.kind]
		return side == rig.side
	end
	local function findItem(): Item?
		local best: Item?, order = nil, 0
		for _, item in items do
			local rank = 0
			if item.mode == "home" then
				rank = 1
			elseif
				item.mode == "seat" and item.kind ~= "ok" and not item.new
				or (item.mode == "seat" and item.kind == "peel")
			then
				if visible(item.rig, item) and not (item.kind == "peel" and (item.rig :: Rig).l.update) then
					rank = if item.kind == "peel" then 3 else 2
				end
			end
			if rank > order then
				local frame, w, h = itemFrame(item)
				if over(frame, w + 0.16, h + 0.16) then
					best, order = item, rank
				end
			end
		end
		return best
	end
	local function rigUnder(): Rig?
		for _, bay in bays do
			local rig = bay.rig
			if rig and working(rig) then
				if over(rig.T, rig.w * rig.scale, rig.d * rig.scale) and rig.side ~= "bottom" then
					return rig
				elseif over(rig.B, rig.w * rig.scale, rig.d * rig.scale) and rig.side == "bottom" then
					return rig
				elseif
					rig.side == "top"
					and over(
						rel(rig.L, CFrame.new(0, rig.d / 2, 0), rig.scale),
						rig.w * rig.scale,
						rig.d * rig.scale
					)
				then
					return rig
				end
			end
		end
		return nil
	end
	local function buttonUnder(): Rig?
		for _, bay in bays do
			local rig = bay.rig
			if rig and working(rig) then
				local k = rig.scale
				local frame = CFrame.new(rig.x.value + 1.1 * k, floor + 1.9 * k, rig.z.value + 1.26 * k)
				if over(frame, 1.3 * k, 1.3 * k) then
					return rig
				end
			end
		end
		return nil
	end

	local function sayFine(rig: Rig, item: Item)
		Bus.fire("Sound", "buzz")
		item.k *= 1.1
		local wrong = rig.l.wrong
		if wrong and wrong.says == item.kind then
			found[rig.l] = true
			drawSlip(rig.bay)
			ctx.status(TEXT.lie)
		else
			ctx.status(TEXT.fine)
		end
	end
	local function take(item: Item)
		local rig = item.rig :: Rig?
		if item.mode == "seat" and rig then
			if item.kind ~= "peel" then
				local answer = Logic.take(rig.l, item.kind)
				if answer == "updating" then
					ctx.mistake(TEXT.updating)
					return
				elseif answer ~= "ok" then
					sayFine(rig, item)
					return
				end
				ctx.status(TEXT.hints[Logic.boxOf(rig.l.slots[item.kind])])
			end
		end
		hand = item
		item.mode = "hand"
		local at = board.hit(HELD)
		grab = Vector3.new(item.at.X - at.X, item.at.Y - at.Y, 0) * 0.35
		if item.kind == "can" or item.kind == "cloth" then
			grab = Vector3.zero
		end
		Bus.fire("Sound", "click")
	end

	local function finishUpdate(rig: Rig)
		local bar = rig.bar
		if bar then
			bar.box:Destroy()
			rig.bar = nil
		end
		jobDone(rig, "update")
		spark(
			rig.L.Position + Vector3.new(0, 2, 1),
			{ count = 16, colors = { hex("#5BB8FF"), COLORS.white } }
		)
	end
	local function startUpdate(rig: Rig)
		Logic.startUpdate(rig.l, ctx.level)
		local gui, h = rig.face.gui, rig.face.h
		local box = UIKit.box(gui, 0, 0, 480, h, hex("#0B57A4"), { z = 8, name = "Update" })
		local label =
			text(box, 0, h * 0.12, 480, 90, "Updating  0 %", { TextSize = 62, bold = true, ZIndex = 9 })
		UIKit.box(box, 50, h * 0.48, 380, 34, hex("#083B70"), { r = 17, z = 9 })
		local fill = UIKit.box(box, 50, h * 0.48, 34, 34, COLORS.white, { r = 17, z = 10 })
		text(box, 0, h * 0.68, 480, 60, "Please do not switch off.", { TextSize = 36, ZIndex = 9 })
		local ask = UIKit.box(
			gui,
			240,
			h / 2,
			400,
			h * 0.72,
			COLORS.white,
			{ c = true, r = 12, z = 17, name = "Ask" }
		)
		text(
			ask,
			0,
			16,
			400,
			100,
			"Are you still there?",
			{ TextSize = 44, bold = true, TextColor3 = COLORS.ink, ZIndex = 18 }
		)
		local yes = UIKit.box(ask, 110, h * 0.42, 180, 70, COLORS.greenDark, { r = 10, z = 18 })
		text(yes, 0, 0, 180, 70, "YES", { TextSize = 50, heavy = true, ZIndex = 19 })
		ask.Visible = false
		rig.bar = { box = box, fill = fill, label = label, ask = ask }
		Bus.fire("Sound", "upgrade")
	end

	local function dropOld(item: Item, rig: Rig)
		for _, box in boxes do
			if
				over(
					boxFrame(box),
					box.w * (if gloves then 1.5 else 1.15),
					BOX_H * (if gloves then 2 else 1.6)
				)
			then
				if Logic.bin(rig.l, item.kind, box.id) then
					fly(
						item,
						CFrame.new(box.x, floor + 1, 2.4) * CFrame.Angles(rad(40), rad(20), rad(35)),
						function()
							Bus.fire("Sound", "locked")
							box.bounce.speed = 5
							box.count += 1
							box.label.Text = box.count .. (if box.count == 1 then " part" else " parts")
							remove(item)
						end
					)
					ctx.good(nil)
					quiet = 0
					ctx.status(TEXT.hints.part)
				else
					item.mode = "seat"
					box.bounce.speed = -4
					ctx.mistake((TEXT.wrongBox :: any)[box.id])
				end
				return
			end
		end
		goHome(item)
		Bus.fire("Sound", "step")
	end
	local function dropNew(item: Item)
		for _, bay in bays do
			local rig = bay.rig
			if rig and working(rig) then
				local slot = slotFrame(rig, item.kind)
				local reach = if gloves then 1.7 else 1.25
				local right = Logic.side[item.kind] == rig.side
				if
					right
					and settled(rig)
					and over(slot, item.size.X * rig.scale * reach, item.size.Y * rig.scale * reach * 1.15)
				then
					local answer = Logic.put(rig.l, item.kind, item.fit)
					if answer == "ok" then
						item.mode, item.rig, item.new = "seat", rig, true
						item.prop.model.Name = "Built"
						rig.slots[item.kind] = item
						if item.kind == "screen" then
							local gui = screenFaces[item].gui
							local film = gui:FindFirstChild("Film")
							if film then
								film:Destroy()
							end
							rig.face = screenFaces[item]
							rig.face.set("ok")
						end
						ctx.after(0.12, function()
							Bus.fire("Sound", "plug")
							spark(
								slotFrame(rig, item.kind).Position + Vector3.new(0, 0, 0.5),
								{ count = 14, size = 7 }
							)
						end)
						local index = table.find(shelf, item.kind .. ":" .. item.fit) :: number
						ctx.after(0.5, function()
							stock(index, true)
						end)
						jobDone(rig, item.kind)
					elseif answer == "wrong" then
						item.mode, item.misfit, item.rig = "misfit", 0.75, rig
						ctx.mistake(
							string.format(
								TEXT.wrongFit[item.kind],
								if item.kind == "memory" then rig.l.ram else rig.l.inch
							)
						)
					else
						goHome(item)
						ctx.status(TEXT.full)
						Bus.fire("Sound", "buzz")
					end
					return
				elseif not right and rigUnder() == rig then
					goHome(item)
					ctx.status(TEXT.side)
					Bus.fire("Sound", "buzz")
					return
				end
			end
		end
		goHome(item)
		Bus.fire("Sound", "step")
	end
	local function dropOk(item: Item)
		local rig = rigUnder()
		if not rig then
			goHome(item)
			return
		end
		local missing = Logic.missing(rig.l)
		if #missing > 0 then
			goHome(item)
			local words = {}
			for _, kind in missing do
				table.insert(words, string.lower(TEXT.jobs[kind]))
			end
			if rig.l.wrong and table.find(missing, rig.l.wrong.real) then
				found[rig.l] = true
				drawSlip(rig.bay)
			end
			rig.shake.speed = 26
			rig.bay.slip.roll.speed = 160
			rig.bay.slip.awake = true
			ctx.mistake(string.format(TEXT.missing, table.concat(words, ", ")))
			return
		end
		item.mode, item.rig, item.kind = "seat", rig, "okDone"
		item.prop.model.Name = "OkDone"
		finishRig(rig)
		ctx.after(0.4, function()
			roll = newRoll()
			roll.at = roll.home * CFrame.new(0, 0, -0.6)
			roll.k = 0.1
		end)
	end
	local function drop()
		if shaking then
			shaking.shake.goal = 0
			shaking = nil
		end
		local item = hand
		if not item then
			return
		end
		hand = nil
		if item.kind == "peel" and not busy then
			local rig = item.rig :: Rig
			local far = (item.at.Position - peelFrame(rig).Position).Magnitude
			if far < 2.6 * rig.scale + 1.2 or not working(rig) then
				goHome(item)
				return
			end
			-- it sails to the floor
			fly(item, CFrame.new(item.at.X, floor + 0.2, 5) * CFrame.Angles(rad(-80), 0, rad(40)), function()
				remove(item)
			end)
			rig.peel = nil
			startUpdate(rig)
			ctx.status(if double then TEXT.hints.waitDouble else TEXT.hints.wait)
			drawSlip(rig.bay)
		elseif item.kind == "ok" and not busy then
			dropOk(item)
		elseif busy or item.kind == "can" or item.kind == "cloth" then
			goHome(item)
		elseif item.new then
			dropNew(item)
		else
			dropOld(item, item.rig)
		end
	end

	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if busy then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			flip(rigUnder())
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not hand then
			local button = buttonUnder()
			if button then
				flip(button)
				return
			end
			local rig = rigUnder()
			if rig and rig.bar and rig.side == "top" and Logic.answer(rig.l) then
				local bar = rig.bar
				bar.ask.Visible = false
				Bus.fire("Sound", "beep")
				ctx.good(nil)
				quiet = 0
				return
			end
			local item = findItem()
			if item then
				take(item)
			elseif rig and rig.side == "top" then
				shaking = rig
				shakeFrom = touch(CFrame.new(0, 0, rig.z.value)).X
				rig.swing = Logic.swing()
				Bus.fire("Sound", "step")
			end
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			drop()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		if shaking then
			shaking.shake.goal = 0
			shaking = nil
		end
		if hand then
			goHome(hand)
			hand = nil
		end
	end)
	ctx.key(Enum.KeyCode.F, function()
		-- with two bays the one under the mouse, or the nearer one
		local best: Rig?, far = nil, math.huge
		local x = board.hit(2.5).X
		for _, bay in bays do
			if bay.rig and working(bay.rig) and math.abs(bay.x - x) < far then
				best, far = bay.rig, math.abs(bay.x - x)
			end
		end
		flip(best)
	end)

	-- Hand work ------------------------------------------------------------------------------------------------
	local spray: { BasePart } = {}
	for i = 1, 5 do
		spray[i] = part(
			"Spray",
			0.2,
			0.2,
			0.2,
			0,
			0,
			0,
			{ Shape = Enum.PartType.Ball, Color = COLORS.white, Material = NEON, Transparency = 1 }
		)
	end
	local hiss = 0
	local function blow(item: Item, delta: number): boolean
		for _, bay in bays do
			local rig = bay.rig
			if rig and working(rig) and rig.side == "bottom" and settled(rig) then
				local frame = fanFrame(rig)
				local p = touch(frame) / rig.scale
				if math.abs(p.X) < 1.9 and math.abs(p.Y) < 1.9 then
					rig.fan = math.max(rig.fan, 6)
					local left = 0
					for _, clump in rig.dust do
						if clump.left > 0 then
							local dx, dy = clump.at.X - p.X, clump.at.Y - p.Y
							if dx * dx + dy * dy < (if gloves then 1 else 0.62) then
								clump.left -= delta * 4.5
							end
							if clump.left <= 0 then
								local away = Vector3.new(dx, dy, 0)
								away = if away.Magnitude > 0.05 then away.Unit else Vector3.new(1, 0, 0)
								loose(
									clump.part,
									(frame * CFrame.new(clump.at.Position * rig.scale)).Position,
									away * 7 + Vector3.new(0, 3, 5),
									7
								)
								Bus.fire("Sound", "step")
							else
								left += 1
							end
						end
					end
					if left == 0 and #rig.dust > 0 and Logic.clean(rig.l, "dust") then
						rig.fan = 26
						jobDone(rig, "dust")
					end
					hiss += delta
					if hiss > 0.16 then
						hiss = 0
						Bus.fire("Sound", "step")
					end
					local to = (frame * CFrame.new(p * rig.scale)).Position
					local from = (item.at * CFrame.new(-1 * item.k, 0.74 * item.k, 0)).Position
					for i, puff in spray do
						local t = (clock * 5 + i / #spray) % 1
						local s = 0.12 + t * 0.7
						puff.Size = Vector3.new(s, s, s)
						puff.CFrame = board.at * CFrame.new(from:Lerp(to, t))
						puff.Transparency = 0.45 + 0.5 * t
					end
					return true
				end
			end
		end
		return false
	end
	local lastWipe = Vector3.zero
	local function wipe()
		for _, bay in bays do
			local rig = bay.rig
			if rig and working(rig) and rig.side == "top" and settled(rig) and #rig.smudges > 0 then
				local size = PARTS["screen:" .. rig.l.inch]
				local p = touch(slotFrame(rig, "screen")) / rig.scale
				local px = (p.X / (size.X - 0.24) + 0.5) * 480
				local py = (0.5 - p.Y / (size.Y - 0.24)) * rig.face.h
				local way = (p - lastWipe).Magnitude
				lastWipe = p
				if px < -60 or px > 540 or py < -60 or py > rig.face.h + 60 or way < 0.02 or way > 3 then
					continue
				end
				local left = 0
				for _, blob in rig.smudges do
					if blob.left > 0 then
						local dx, dy = blob.x - px, blob.y - py
						if dx * dx + dy * dy < (if gloves then 130 else 96) ^ 2 then
							blob.left -= way * 0.42
							blob.frame.BackgroundTransparency = 1 - math.max(blob.left, 0) * 0.75
							if blob.left <= 0 then
								blob.frame:Destroy()
								Bus.fire("Sound", "click")
							end
						end
						if blob.left > 0 then
							left += 1
						end
					end
				end
				if left == 0 and Logic.clean(rig.l, "smudge") then
					jobDone(rig, "smudge")
					spark(
						slotFrame(rig, "screen").Position,
						{ count = 18, colors = { COLORS.white, hex("#BFE6FF") } }
					)
				end
			end
		end
	end
	local function shake(rig: Rig)
		local x = touch(CFrame.new(0, 0, rig.z.value)).X - shakeFrom
		local most = if double then 0.9 else 1.7
		rig.shake.goal = math.clamp(x, -most, most)
		if Logic.swung(rig.swing, rig.shake.goal) then
			Bus.fire("Sound", "step")
			local count = math.ceil(26 / Logic.SWINGS)
			for _ = 1, count do
				local crumb = table.remove(rig.crumbs)
				if crumb then
					local at = rel(rig.T, crumb.at, rig.scale).Position
					loose(
						crumb.part,
						at,
						Vector3.new(
							-rig.swing.way * (4 + math.random() * 6),
							6 + math.random() * 6,
							3 + math.random() * 3
						),
						30
					)
				end
			end
			if #rig.crumbs == 0 and Logic.clean(rig.l, "crumbs") then
				jobDone(rig, "crumbs")
			end
		end
	end

	-- Every frame -------------------------------------------------------------------------------------------------
	local rollers: { [any]: number } = {}
	local function poseRig(rig: Rig, delta: number)
		local springs = { rig.x, rig.z, rig.shake, rig.theta, rig.lid, rig.cover, rig.lift }
		local before = rig.x.value
		for _, spring in springs do
			if still then
				BoardKit.set(spring, spring.goal)
			end
			BoardKit.step(spring, delta)
		end
		rig.hop = math.max(rig.hop - delta * 2.4, 0)
		local k = rig.scale
		local theta = rad(rig.theta.value)
		local x, z = rig.x.value, rig.z.value
		local hop = if still then 0 else math.sin(rig.hop * math.pi) * 0.9
		local y = deck(rig)
			+ rig.lift.value * k
			+ (rig.d / 2 * math.abs(math.sin(theta)) + THICK / 2 * math.abs(math.cos(theta)) + hop) * k
		local lean = math.clamp(rig.x.speed * -0.6, -9, 9) + rig.shake.speed * 0.25
		rig.F = CFrame.new(x + rig.shake.value, y, z)
			* CFrame.Angles(0, 0, rad(math.clamp(lean, -12, 12)))
			* CFrame.Angles(theta, 0, 0)
		rig.T = rel(rig.F, CFrame.new(0, THICK / 2 + 0.03, 0) * SIDE_UP, k)
		rig.B = rel(rig.F, CFrame.new(0, -THICK / 2, 0) * SIDE_DOWN, k)
		rig.L = rel(
			rig.F,
			CFrame.new(0, THICK / 2 + 0.1, -rig.d / 2) * CFrame.Angles(rad(90 - rig.lid.value), 0, 0),
			k
		)
		rig.baseProp.pose(rig.F, k)
		rig.lidProp.pose(rig.L, k)
		rig.coverProp.pose(
			rel(rig.B, CFrame.new(0, -rig.d / 2, 0) * CFrame.Angles(rad(rig.cover.value), 0, 0), k),
			k
		)
		rig.turn += rig.fan * delta
		rig.fanProp.pose(fanFrame(rig) * CFrame.Angles(0, 0, rig.turn), k)
		-- trolley: the post grows with the lift
		local bounce = if still
			then 0
			else math.abs(math.sin(clock * 9)) * math.min(math.abs(rig.x.speed), 6) * 0.012
		local lift = rig.lift.value
		rig.cart.move("Deck", CFrame.new(0, 3 + lift, 0))
		rig.cart.move("DeckLip", CFrame.new(0, 3.08 + lift, 0.8))
		rig.cart.move("Post", CFrame.new(0, 2.8 + lift - 0.2, 0))
		rig.cart.parts.Post.Size = Vector3.new(0.5, 1 + lift, 0.5) * k
		rig.cart.move("Post", CFrame.new(0, 2.4 + lift / 2, 0))
		rig.cart.pose(CFrame.new(x, floor + bounce, z), k)
		rollers[rig] = (rollers[rig] or 0) - (rig.x.value - before) / (0.95 * k)
		for i, wheel in rig.wheels do
			local wx, wz = if i % 2 == 1 then -2.45 else 2.45, if i <= 2 then 1.25 else -1.1
			wheel.pose(
				CFrame.new(x + wx * k, floor + 0.95 * k + 0.12, z + wz * k)
					* CFrame.Angles(0, 0, rollers[rig]),
				k
			)
		end
		for _, crumb in rig.crumbs do
			crumb.part.CFrame = board.at * rel(rig.T, crumb.at, k)
			crumb.part.Transparency = if rig.lid.value < 8 then 1 else 0
		end
		for _, clump in rig.dust do
			if clump.left > 0 then
				local s = clump.size * k * (0.5 + 0.5 * clump.left)
				clump.part.Size = Vector3.new(s, s, s)
				clump.part.CFrame = board.at
					* rel(rig.B, CFrame.new(rig.w / 2 - 1.55, rig.d / 2 - 1.06, 0.05) * clump.at, k)
				clump.part.Transparency = if rig.cover.value < 8 then 1 else 0
			end
		end
		mood(rig)
		rig.face.tick(clock + rig.l.id)
	end
	local function poseItem(item: Item, delta: number)
		if item.mode == "gone" then
			return
		end
		local goal, k, rate = item.home, item.homeK, 14
		local rig = item.rig :: Rig?
		if item.mode == "hand" then
			local at = board.hit(HELD) + Vector2.new(grab.X, grab.Y)
			local lean = math.clamp((at.X - item.at.X) * 9, -24, 24)
			goal = CFrame.new(at.X, at.Y, HELD) * CFrame.Angles(0, rad(lean), rad(-lean * 0.35))
			if item.kind == "can" then
				goal = CFrame.new(at.X + 1.5, at.Y - 1.1, HELD) * CFrame.Angles(0, 0, rad(-12))
			end
			k = if item.kind == "can" or item.kind == "cloth" or item.kind == "ok" then 1 else SCALE * 0.86
			rate = 26
		elseif item.mode == "seat" and rig then
			k = rig.scale
			rate = if rig.state == "work" then 22 else 60
			if item.kind == "peel" then
				goal = peelFrame(rig)
			elseif item.kind == "okDone" then
				goal = rel(
					rig.L,
					CFrame.new(rig.w * 0.3, rig.d * 0.72, -0.26)
						* CFrame.Angles(math.pi, 0, 0)
						* CFrame.Angles(0, 0, rad(-12)),
					k
				)
				k *= 1.05
			else
				goal = slotFrame(rig, item.kind) * CFrame.new(0, 0, 0.1 * k)
			end
			-- once it sits, it sticks
			if (item.at.Position - goal.Position).Magnitude < 0.12 or item.time < 0 then
				rate, item.time = 1e4, -1
			end
		elseif item.mode == "misfit" and rig then
			item.misfit -= delta
			k = rig.scale
			goal = slotFrame(rig, item.kind)
				* CFrame.new(0.25 * k, 0.2 * k, 0.5)
				* CFrame.Angles(rad(-8), 0, rad(7 + math.sin(clock * 50) * 2.5))
			if item.misfit <= 0 then
				item.mode, item.rig = "home", nil
			end
		elseif item.mode == "fly" then
			item.time += delta / 0.42
			local t = math.min(item.time, 1)
			local at = item.from:Lerp(item.to, t)
			item.at = at + Vector3.new(0, math.sin(t * math.pi) * 2.2, 0)
			item.prop.pose(item.at, item.k * (1 - 0.35 * t))
			if t >= 1 and item.arrive then
				item.arrive()
			end
			return
		end
		if item.mode ~= "seat" then
			item.time = 0
		end
		if item.mode == "home" and not hand and not busy and hovered == item then
			goal *= CFrame.new(0, 0.1, 0.5)
			k *= 1.08
		elseif item.mode == "seat" and hovered == item and not hand then
			goal *= CFrame.new(0, 0, 0.16)
		end
		local share = if still then 1 else 1 - math.exp(-rate * delta)
		item.at = item.at:Lerp(goal, share)
		item.k += (k - item.k) * share
		item.prop.pose(item.at, item.k)
	end

	local function markerFor(rig: Rig): (CFrame?, number, number)
		local step = string.split(Logic.next(rig.l, rig.side), ":")
		local what, k = step[1], rig.scale
		if what == "flip" then
			return CFrame.new(rig.x.value + 1.1 * k, floor + 1.9 * k, rig.z.value + 1.3 * k), 1.1 * k, 1.1 * k
		elseif what == "take" then
			local item = rig.slots[step[2]]
			return item.at, item.size.X * item.k, item.size.Y * item.k
		elseif what == "box" then
			local box = boxes[if step[2] == "reuse" then 1 else 2]
			return CFrame.new(box.x, floor + BOX_H / 2 + 0.1, 3.4), box.w, BOX_H
		elseif what == "part" then
			if hand and hand.kind == step[2] and hand.fit == step[3] then
				local size = PARTS[step[2] .. ":" .. step[3]]
				return slotFrame(rig, step[2]), size.X * k, size.Y * k
			end
			for _, item in items do
				if item.mode == "home" and item.kind == step[2] and item.fit == step[3] then
					return item.at, item.size.X * item.k, item.size.Y * item.k
				end
			end
		elseif what == "shake" then
			return rig.T, rig.w * k, rig.d * k
		elseif what == "peel" then
			local item = rig.peel
			if item then
				return item.at, item.size.X * item.k, item.size.Y * item.k
			end
		elseif what == "answer" then
			return slotFrame(rig, "screen"), rig.w * k, rig.d * k
		elseif what == "can" or what == "cloth" or what == "sticker" then
			local tool = if what == "can" then can elseif what == "cloth" then cloth else roll
			if hand ~= tool then
				return tool.at, tool.size.X * tool.k, tool.size.Y * tool.k
			elseif what == "can" then
				return fanFrame(rig), 2.2 * k, 2.2 * k
			elseif what == "cloth" then
				return slotFrame(rig, "screen"), rig.w * k, rig.d * k
			end
			return if rig.side == "top" then rel(rig.L, CFrame.new(0, rig.d / 2, 0), k) else rig.B,
				rig.w * k,
				rig.d * k
		end
		return nil, 0, 0
	end

	local lastHint = ""
	ctx.every(function(delta: number)
		clock += delta
		quiet += delta
		if not busy then
			local now = if hand or shaking then nil else findItem()
			if now ~= hovered then
				hovered = now
				if now then
					Bus.fire("Sound", "step")
				end
			end
		end
		if shaking then
			if working(shaking) then
				shake(shaking)
			else
				shaking = nil
			end
		end
		for _, bay in bays do
			local rig = bay.rig
			bay.slip.update(delta, still)
			if rig then
				if rig.state == "work" then
					rig.time += delta
				end
				bay.clockLabel.Text = string.format("%.1f s", rig.time)
				-- nobody has to watch a bar when the other bay is empty
				local alone = double and bays[3 - bay.id].rig == nil
				local event = Logic.stepUpdate(rig.l, if alone then delta * 2.5 else delta)
				local u, bar = rig.l.update, rig.bar
				if u and bar then
					bar.label.Text = `Updating  {math.floor(u.value)} %`
					bar.fill.Size = UDim2.fromOffset(34 + 346 * math.min(u.value, 100) / 100, 34)
				end
				if event == "jump" then
					ctx.status(TEXT.jump)
					Bus.fire("Sound", "wrong")
				elseif event == "ask" and bar then
					bar.ask.Visible = true
					Bus.fire("Sound", "phone")
					ctx.status(TEXT.ask)
				elseif event == "done" then
					finishUpdate(rig)
				end
				local step = Logic.next(rig.l, rig.side)
				board.folder:SetAttribute("Rig" .. bay.id, rig.l.id)
				board.folder:SetAttribute(
					"Lie" .. bay.id,
					if rig.l.wrong and not found[rig.l] then rig.l.wrong.says else ""
				)
				board.folder:SetAttribute(
					"Next" .. bay.id,
					if rig.state == "work" and settled(rig) then step else "busy"
				)
			else
				board.folder:SetAttribute("Next" .. bay.id, "none")
			end
		end
		for _, rig in rigs do
			if rig.state ~= "away" and rig.state ~= "parade" then
				poseRig(rig, delta)
				if rig.state == "out" and math.abs(rig.x.value) > 21 then
					rig.state = "away"
				end
			end
		end
		for i = #items, 1, -1 do
			local item = items[i]
			if item and not (item.rig and (item.rig :: Rig).state == "away") then
				poseItem(item, delta)
			end
		end
		local blowing = false
		if hand and hand.kind == "can" then
			blowing = blow(hand, delta)
		elseif hand and hand.kind == "cloth" then
			wipe()
		end
		if not blowing then
			for _, puff in spray do
				puff.Transparency = 1
			end
		end
		for _, box in boxes do
			BoardKit.step(box.bounce, delta)
			box.prop.pose(CFrame.new(box.x, floor + 0.12, 2.4), if still then 1 else box.bounce.value)
			local near = hand ~= nil
				and not hand.new
				and hand.rig ~= nil
				and hand.kind ~= "peel"
				and over(boxFrame(box), box.w * 1.15, BOX_H * 1.6)
			box.rim.Color = if near then COLORS.yellow else COLORS.white
			box.rim.Material = if near then NEON else Enum.Material.SmoothPlastic
		end
		for i = #bits, 1, -1 do
			local bit = bits[i]
			bit.life -= delta
			bit.speed -= Vector3.new(0, bit.heavy * delta, 0)
			bit.at += bit.speed * delta
			if bit.at.Y < floor + 0.25 then
				bit.at = Vector3.new(bit.at.X, floor + 0.25, bit.at.Z)
				bit.speed = Vector3.new(bit.speed.X * 0.5, math.abs(bit.speed.Y) * 0.3, bit.speed.Z * 0.5)
			end
			bit.part.CFrame = board.at
				* CFrame.new(bit.at)
				* CFrame.Angles(clock * bit.spin, 0, clock * bit.spin)
			bit.part.Transparency = math.clamp(1 - bit.life * 2, 0, 1)
			if bit.life <= 0 then
				bit.part:Destroy()
				table.remove(bits, i)
			end
		end
		-- the next grip: always at level 1, later only when nothing happens for a while
		local rig = bays[1].rig
		if double and rig and (string.find(Logic.next(rig.l, rig.side), "wait") or not working(rig)) then
			rig = bays[2].rig or rig
		elseif not rig and double then
			rig = bays[2].rig
		end
		local help = not ctx.exam and (ctx.level == 1 or quiet > 13)
		if help and not busy and rig and working(rig) and settled(rig) then
			local step = Logic.next(rig.l, rig.side)
			local frame, w, h = markerFor(rig)
			showMarker(frame, w, h, 0.5 + 0.5 * math.sin(clock * 5))
			if step ~= lastHint and ctx.level == 1 then
				lastHint = step
				local words = string.split(step, ":")
				ctx.status(TEXT.hints[if words[1] == "box" then words[2] else words[1]])
			end
		else
			showMarker(nil, 0, 0, 0)
		end
	end)

	-- The parade ------------------------------------------------------------------------------------------------------
	finale = function()
		ctx.status(TEXT.parade)
		board.folder:SetAttribute("Parade", true)
		showMarker(nil, 0, 0, 0)
		for _, bay in bays do
			bay.slip.go(bay.slipHome.X, 13, bay.slipHome.Z)
			for i, lamp in bay.lamps do
				lamp.Material, lamp.Color = NEON, ({ COLORS.green, COLORS.green, COLORS.green })[i]
			end
			bay.glow.Color = COLORS.green
		end
		Bus.fire("Sound", "van")
		local gap = math.min(18 / #laptops, 5)
		local size = gap / 7.9
		for i, rig in rigs do
			rig.state, rig.scale, rig.side = "parade", size, "top"
			BoardKit.set(rig.x, -17 - (i - 1) * gap * 1.15)
			BoardKit.set(rig.z, 4.6)
			rig.x.stiff, rig.x.damp = 14, 7.2
			rig.x.goal = ((#rigs + 1) / 2 - i) * gap
			BoardKit.set(rig.theta, 30)
			BoardKit.set(rig.lid, 0)
			BoardKit.set(rig.cover, 0)
			BoardKit.set(rig.lift, 0)
			ctx.after(0.75 + i * 0.1, function()
				rig.lid.goal = 126
			end)
			for _, item in rig.slots do
				item.time = -1
			end
		end
		local time = 0
		local popped = false
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function(delta: number)
			time += delta
			if not ctx.alive() then
				clock += delta
				for i = #items, 1, -1 do
					if items[i].rig then
						poseItem(items[i], delta)
					end
				end
			end
			for i, rig in rigs do
				if time > 1.4 and not still then
					rig.hop = 0.5 * math.abs(math.sin((time - i * 0.14) * 5)) ^ 2
				end
				poseRig(rig, delta)
			end
			if time > 1.5 and not popped then
				popped = true
				Bus.fire("Sound", "promotion")
				for side = -1, 1, 2 do
					spark(Vector3.new(side * 9, floor + 1, 4), {
						count = 30,
						speed = 760,
						life = 1.4,
						size = 11,
						up = true,
						gravity = 760,
						colors = { COLORS.red, COLORS.white, COLORS.yellow, COLORS.green },
					})
				end
			end
		end)
		ctx.cleanup(function()
			connection:Disconnect()
		end)
		if not still then
			ctx.camera(BoardKit.view(board, -1.5, 4.5), 1.4)
		end
		ctx.after(2.1, function()
			Bus.fire("Sound", "cheer")
		end)
		ctx.after(3, ctx.finish)
	end

	ctx.progress(0)
	ctx.status(TEXT.start[ctx.level])
	enter(bays[1])
	if double then
		ctx.after(0.5, function()
			enter(bays[2])
		end)
	end
end

return { play = play } :: TaskCtx.Task
