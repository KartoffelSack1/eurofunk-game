--!strict
--[[
Station Display: read the alarm slip, drag tiles onto the display, send it, and watch the crew read it.
Rules and stories: shared/tasks/StationDisplayLogic. Everything is built on the Board of the station:
slips left (and right at level 3), the display, the tray with tiles, and below it a small model of the fire station.
For the robot: models Tile1.. (Kind, Value, State), parts SlotN (Kind, Need, Alarm), Send, folder attribute Phase.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("StationDisplayLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	first = "Read the slip, then drag the right tiles onto the display.",
	clock = "The crew is already on the stairs. Read the slip and build the display.",
	two = "Two crews, one display. The left slip is for the left half.",
	language = "Somebody changed the language of the display. The button at the top changes it back.",
	full = "Looks complete. Press Space or the red button.",
	missing = "%d empty slots. The crew does not like riddles.",
	missingOne = "One slot is still empty.",
	slotsLeft = "%d slots to go.",
	lastSlot = "One slot to go.",
	next = "The next alarm. Everything new.",
	wants = "This slot wants something else.",
	run = "Here they come ...",
	look = "They look up for one second ...",
	right = { "Off they go!", "Read, run, gone.", "One look was enough.", "Clear as mountain water." },
	out = "They saw it, they got it, they are gone.",
	impatient = "The crew is here and there is no picture. They tap their feet.",
	late = "The crew waits!",
	confused = "The crew is confused",
	blocked = "Gate %s is blocked, a delivery of Leberkäse stands in front of it. Take gate %s!",
	alarm = "ALARM %d of %d",
	crew = { "CREW A", "CREW B" },
	where = "Where",
	people = "Crew",
	onePerson = "1 person",
	manyPeople = "%d people",
	send = "Send",
	gate = "Gate",
	way = "Way",
	needs = "Needs",
	station = "Station Musterstadt",
	button = "SEND",
	space = "Space",
	stairs = "Crew on the stairs",
	noStress = "No stress today",
	thanks = "Thank you!",
	final = "All engines are out. Somebody left something for you.",
}
local hex = Color3.fromHex
local C = {
	ink = hex("#10151B"),
	well = hex("#1E2733"),
	paper = hex("#FBF6E8"),
	red = hex("#E4003B"),
	redDark = hex("#A8002C"),
	white = hex("#FFFFFF"),
	black = hex("#050607"),
	steel = hex("#9AA2AD"),
	dark = hex("#2A3038"),
	tray = hex("#3B434E"),
	yellow = hex("#FFC83D"),
	green = hex("#3DD68C"),
	grey = hex("#8A9099"),
	road = hex("#555B64"),
	wall = hex("#F0E9DC"),
}
local KIND: { [string]: Color3 } = {
	vehicle = hex("#F5F1E8"),
	street = hex("#1D5FC2"),
	gate = hex("#FFC83D"),
	arrow = hex("#179A5C"),
	gear = hex("#E2703A"),
}
local HALF = { hex("#E4003B"), hex("#2FA8FF") } -- crew A and B at level 3
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local CENTER = Enum.TextXAlignment.Center

local TILE_W, TILE_H = 2.42, 1.0
local DISPLAY = { y = 1.86, w = 13.9, h = 4.96 }
local TRAY = { y = -1.95, w = 13.9, h = 2.4 }
local TABLE_Y = -5.6
local GATE_X = { -1.35, 0.95, 3.25, 5.55 }
local GATE_W, GATE_H, FRONT_Z = 1.8, 1.42, 1.5
local LOOK_Z = 2.35
local DOOR_X = -5.7

type Slot = {
	alarm: number,
	kind: string,
	x: number,
	y: number,
	size: number,
	card: Frame,
	edge: UIStroke,
	tile: TileView?,
}
type TileView = {
	tile: Logic.Tile,
	move: BoardKit.Mover,
	home: Vector2,
	size: number,
	slot: Slot?,
	flash: Frame,
	falling: number?,
}
type Actor = {
	prop: BoardKit.Prop,
	x: number,
	z: number,
	fromX: number,
	fromZ: number,
	toX: number,
	toZ: number,
	time: number,
	length: number, -- seconds of the walk
	delay: number,
	turn: number, -- degrees, 0 = looks at the player, 180 = looks at the display
	mood: string, -- "stand", "look", "hop"
	phase: number,
	after: (() -> ())?,
}
type Crew = { actors: { Actor }, bubble: BoardKit.Mover?, spot: number }

-- Drawings on tiles, 100 x 60 units ----------------------------------------------------------
type Bit = { any } -- x, y, w, h, colour, radius, turn
local W, G, K, R = "#DCEBF7", "#8A9099", "#1A1D21", "#E4003B"
local ART: { [string]: { Bit } } = {
	quad = {
		{ 30, 26, 40, 14, R, 6 },
		{ 44, 18, 20, 9, K, 4 },
		{ 26, 16, 5, 16, G, 2, -20 },
		{ 20, 14, 14, 4, K, 2 },
		{ 16, 34, 24, 24, K, 12 },
		{ 60, 34, 24, 24, K, 12 },
		{ 23, 41, 10, 10, G, 5 },
		{ 67, 41, 10, 10, G, 5 },
	},
	car = {
		{ 6, 26, 88, 20, R, 6 },
		{ 22, 10, 50, 20, R, 8 },
		{ 27, 14, 18, 13, W, 3 },
		{ 49, 14, 18, 13, W, 3 },
		{ 42, 5, 12, 6, "#4AA8FF", 3 },
		{ 6, 33, 88, 4, "#FFFFFF" },
		{ 16, 36, 20, 20, K, 10 },
		{ 64, 36, 20, 20, K, 10 },
		{ 22, 42, 8, 8, G, 4 },
		{ 70, 42, 8, 8, G, 4 },
	},
	tanker = {
		{ 2, 14, 24, 32, R, 5 },
		{ 5, 18, 13, 12, W, 3 },
		{ 28, 10, 68, 32, "#C9D3DE", 15 },
		{ 28, 22, 68, 6, "#3D8BD9" },
		{ 2, 42, 94, 6, K, 2 },
		{ 8, 40, 18, 18, K, 9 },
		{ 52, 40, 18, 18, K, 9 },
		{ 74, 40, 18, 18, K, 9 },
		{ 8, 8, 10, 6, "#4AA8FF", 3 },
	},
	van = {
		{ 4, 10, 90, 36, R, 8 },
		{ 4, 28, 90, 5, "#FFFFFF" },
		{ 8, 15, 14, 12, W, 3 },
		{ 26, 15, 18, 12, W, 3 },
		{ 47, 15, 18, 12, W, 3 },
		{ 68, 15, 18, 12, W, 3 },
		{ 14, 4, 12, 7, "#4AA8FF", 3 },
		{ 14, 38, 20, 20, K, 10 },
		{ 66, 38, 20, 20, K, 10 },
		{ 20, 44, 8, 8, G, 4 },
		{ 72, 44, 8, 8, G, 4 },
	},
	engine = {
		{ 1, 12, 32, 34, R, 5 },
		{ 5, 17, 11, 13, W, 3 },
		{ 19, 17, 11, 13, W, 3 },
		{ 35, 12, 63, 34, "#C4002F", 4 },
		{ 39, 18, 16, 18, "#C9D3DE", 2 },
		{ 58, 18, 16, 18, "#C9D3DE", 2 },
		{ 77, 18, 16, 18, "#C9D3DE", 2 },
		{ 30, 3, 68, 4, G, 1 },
		{ 30, 9, 68, 2, G },
		{ 40, 3, 2, 8, G },
		{ 54, 3, 2, 8, G },
		{ 68, 3, 2, 8, G },
		{ 82, 3, 2, 8, G },
		{ 8, 6, 12, 6, "#4AA8FF", 3 },
		{ 1, 39, 97, 4, "#FFFFFF" },
		{ 9, 40, 18, 18, K, 9 },
		{ 52, 40, 18, 18, K, 9 },
		{ 74, 40, 18, 18, K, 9 },
	},
	pump = {
		{ 26, 16, 34, 38, "#2F6FDE", 6 },
		{ 22, 48, 42, 8, K, 3 },
		{ 34, 8, 18, 10, K, 4 },
		{ 58, 22, 18, 9, G, 3 },
		{ 72, 22, 9, 24, G, 4 },
		{ 72, 48, 8, 9, "#8FD0FF", 4 },
		{ 31, 24, 24, 5, "#8FB4F0", 2 },
		{ 31, 33, 24, 5, "#8FB4F0", 2 },
	},
	rope = {
		{ 24, 6, 50, 50, "#E8C98F", 25 },
		{ 31, 13, 36, 36, "#A8743A", 18 },
		{ 35, 17, 28, 28, "#E8C98F", 14 },
		{ 41, 23, 16, 16, "#7A4B2B", 8 },
		{ 66, 42, 26, 7, "#E8C98F", 3, 18 },
		{ 86, 42, 10, 14, G, 5 },
	},
	broom = {
		{ 46, 0, 6, 38, "#B47C4C", 3 },
		{ 30, 34, 38, 9, R, 3 },
		{ 32, 42, 6, 16, "#F0CF6A" },
		{ 40, 42, 6, 16, "#E0B94C" },
		{ 48, 42, 6, 16, "#F0CF6A" },
		{ 56, 42, 5, 16, "#E0B94C" },
		{ 62, 42, 5, 16, "#F0CF6A" },
	},
	fan = {
		{ 22, 2, 56, 52, K, 26 },
		{ 26, 6, 48, 44, "#C9D3DE", 22 },
		{ 46, 8, 8, 20, R, 4 },
		{ 46, 28, 8, 20, R, 4 },
		{ 30, 24, 20, 8, R, 4 },
		{ 50, 24, 20, 8, R, 4 },
		{ 44, 22, 12, 12, K, 6 },
		{ 28, 54, 44, 5, K, 2 },
	},
	lamp = {
		{ 18, 20, 34, 18, K, 5 },
		{ 48, 14, 14, 30, K, 4 },
		{ 62, 12, 6, 34, "#FFF3B0", 3 },
		{ 72, 14, 22, 5, "#FFE169", 2, -16 },
		{ 74, 27, 24, 5, "#FFE169", 2 },
		{ 72, 40, 22, 5, "#FFE169", 2, 16 },
		{ 24, 15, 14, 5, G, 2 },
	},
	ladder = {
		{ 34, 0, 6, 60, "#D9A441", 2 },
		{ 60, 0, 6, 60, "#D9A441", 2 },
		{ 38, 6, 24, 5, "#F2C96B", 1 },
		{ 38, 18, 24, 5, "#F2C96B", 1 },
		{ 38, 30, 24, 5, "#F2C96B", 1 },
		{ 38, 42, 24, 5, "#F2C96B", 1 },
		{ 38, 53, 24, 5, "#F2C96B", 1 },
	},
	cake = {
		{ 24, 24, 52, 30, "#F7D9C4", 5 },
		{ 24, 24, 52, 11, "#FF8FB1", 5 },
		{ 32, 32, 6, 9, "#FF8FB1", 3 },
		{ 50, 32, 6, 12, "#FF8FB1", 3 },
		{ 48, 10, 4, 14, W, 1 },
		{ 47, 3, 6, 8, "#FFC83D", 3 },
		{ 18, 53, 64, 5, "#FFFFFF", 2 },
	},
	glasses = {
		{ 12, 20, 34, 24, K, 10 },
		{ 54, 20, 34, 24, K, 10 },
		{ 42, 24, 16, 5, K, 2 },
		{ 18, 24, 12, 5, "#5E6A78", 2, -20 },
		{ 60, 24, 12, 5, "#5E6A78", 2, -20 },
	},
	guitar = {
		{ 16, 22, 34, 34, "#B8692B", 17 },
		{ 40, 26, 26, 26, "#B8692B", 13 },
		{ 28, 33, 13, 13, K, 7 },
		{ 60, 35, 34, 7, "#6B3C1C", 2 },
		{ 90, 32, 9, 13, K, 3 },
	},
}
local function draw(parent: Instance, id: string, x: number, y: number, unit: number, alpha: number?)
	for _, b in ART[id] do
		local w, h = b[3] * unit, b[4] * unit
		local bit = UIKit.box(parent, x + b[1] * unit + w / 2, y + b[2] * unit + h / 2, w, h, hex(b[5]), {
			c = true,
			r = if b[6] then b[6] * unit else nil,
			rot = b[7],
			t = alpha,
		})
		bit.Name = "Art"
	end
end
local function arrow(
	parent: Instance,
	way: string,
	x: number,
	y: number,
	size: number,
	color: Color3,
	alpha: number?
)
	local holder = UIKit.box(parent, x, y, size, size, color, {
		c = true,
		t = 1,
		rot = if way == "left" then -90 elseif way == "right" then 90 else 0,
	})
	local bar = size * 0.2
	UIKit.box(holder, size / 2, size * 0.58, bar, size * 0.72, color, { c = true, r = bar / 3, t = alpha })
	local reach = size * 0.17
	UIKit.box(
		holder,
		size / 2 - reach,
		size * 0.33,
		bar,
		size * 0.6,
		color,
		{ c = true, r = bar / 3, rot = 45, t = alpha }
	)
	UIKit.box(
		holder,
		size / 2 + reach,
		size * 0.33,
		bar,
		size * 0.6,
		color,
		{ c = true, r = bar / 3, rot = -45, t = alpha }
	)
end
local function words(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3,
	more: { [string]: any }?
): TextLabel
	local props: { [string]: any } = {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = text,
		TextColor3 = color,
		TextSize = size,
		Parent = parent,
	}
	for key, value in more or {} do
		props[key] = value
	end
	return UIKit.label(props)
end

-- Small 3D things ----------------------------------------------------------------------------
type Lump = { any } -- w, h, l, x, y, z, colour, shape
local MINI: { [string]: { Lump } } = {
	quad = {
		{ 0.4, 0.2, 0.75, 0, 0.32, 0, R },
		{ 0.26, 0.12, 0.34, 0, 0.47, -0.1, K },
		{ 0.5, 0.06, 0.06, 0, 0.56, 0.24, K },
	},
	car = {
		{ 0.78, 0.26, 1.15, 0, 0.3, 0, R },
		{ 0.68, 0.24, 0.62, 0, 0.54, -0.08, R },
		{ 0.6, 0.18, 0.66, 0, 0.54, -0.08, W },
		{ 0.8, 0.05, 1.16, 0, 0.3, 0, "#FFFFFF" },
		{ 0.3, 0.08, 0.1, 0, 0.7, 0, "#4AA8FF", "neon" },
	},
	tanker = {
		{ 0.86, 0.6, 0.4, 0, 0.5, 0.42, R },
		{ 0.76, 0.24, 0.04, 0, 0.62, 0.63, W },
		{ 0.86, 0.12, 1.2, 0, 0.22, 0, K },
		{ 0.8, 0.66, 0.66, 0, 0.6, -0.2, "#C9D3DE" },
		{ 0.82, 0.1, 0.68, 0, 0.6, -0.2, "#3D8BD9" },
		{ 0.4, 0.08, 0.1, 0, 0.84, 0.4, "#4AA8FF", "neon" },
	},
	van = {
		{ 0.84, 0.66, 1.15, 0, 0.52, 0, R },
		{ 0.74, 0.24, 0.04, 0, 0.68, 0.58, W },
		{ 0.86, 0.2, 0.8, 0, 0.68, -0.05, W },
		{ 0.86, 0.07, 1.16, 0, 0.44, 0, "#FFFFFF" },
		{ 0.4, 0.08, 0.1, 0, 0.89, 0.35, "#4AA8FF", "neon" },
	},
	engine = {
		{ 0.94, 0.8, 1.2, 0, 0.6, 0, R },
		{ 0.84, 0.28, 0.04, 0, 0.78, 0.61, W },
		{ 0.96, 0.24, 0.3, 0, 0.78, 0.32, W },
		{ 0.96, 0.4, 0.5, 0, 0.62, -0.26, "#C9D3DE" },
		{ 0.96, 0.08, 1.21, 0, 0.36, 0, "#FFFFFF" },
		{ 0.1, 0.07, 1.05, -0.18, 1.07, -0.05, G },
		{ 0.1, 0.07, 1.05, 0.18, 1.07, -0.05, G },
		{ 0.4, 0.05, 0.08, 0, 1.08, -0.3, G },
		{ 0.4, 0.05, 0.08, 0, 1.08, 0.05, G },
		{ 0.6, 0.09, 0.12, 0, 1.05, 0.5, "#4AA8FF", "neon" },
	},
}
local function miniVehicle(board: BoardKit.Board, id: string): BoardKit.Prop
	local prop = BoardKit.prop(board, "Mini_" .. id)
	local widest = 0
	for i, l in MINI[id] do
		widest = math.max(widest, l[1])
		prop.add("P" .. i, Vector3.new(l[1], l[2], l[3]), CFrame.new(l[4], l[5], l[6]), {
			Color = hex(l[7]),
			Material = if l[8] == "neon" then NEON else Enum.Material.SmoothPlastic,
		})
	end
	for i, at in { { -1, 0.36 }, { 1, 0.36 }, { -1, -0.36 }, { 1, -0.36 } } do
		prop.add(
			"Wheel" .. i,
			Vector3.new(0.14, 0.34, 0.34),
			CFrame.new(at[1] * (widest / 2 - 0.04), 0.17, at[2]),
			{
				Shape = Enum.PartType.Cylinder,
				Color = C.black,
			}
		)
	end
	for i = -1, 1, 2 do
		prop.add(
			"Light" .. i,
			Vector3.new(0.12, 0.08, 0.04),
			CFrame.new(i * (widest / 2 - 0.12), 0.3, if id == "quad" then 0.38 else 0.6),
			{ Color = hex("#FFF3C4"), Material = NEON }
		)
	end
	return prop
end
local SKIN = { "#F2C9A5", "#D9A074", "#8E5B3A", "#F6D7BD", "#B97B50" }

local function play(ctx: TaskCtx.Ctx)
	local random = ctx.random
	local waves = Logic.deal(ctx.level, function()
		return random:NextNumber()
	end)
	local gloves = ctx.tools.MSol == true
	local board = BoardKit.open(ctx, 4.4, 2.5, 2)
	ctx.camera(BoardKit.view(board, 0.1, 4.6), 0.6) -- both slips fit with a margin at 16:9 and 16:10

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
	local function box(
		parent: Instance,
		x: number,
		y: number,
		w: number,
		h: number,
		color: Color3,
		options: any?
	): Frame
		return UIKit.box(parent, x, y, w, h, color, options)
	end

	local waveIndex = 0
	local wave: Logic.Wave
	local language = if ctx.level == 3 then 2 else 1
	local tiles: { TileView } = {}
	local slots: { Slot } = {}
	local slotParts: { BasePart } = {}
	local movers: { BoardKit.Mover } = {} -- everything on springs, tiles too
	local crews: { Crew } = {}
	local away: { [number]: boolean } = {} -- alarms of this wave that are done
	local phase = "build"
	local clock, timeLeft = 0, nil :: number?
	local late = false
	local swapped = false
	local waveTime = 0
	local allAlarms, doneAlarms = 0, 0
	for _, w in waves do
		allAlarms += #w.alarms
	end
	local function setPhase(name: string)
		phase = name
		board.folder:SetAttribute("Phase", name)
		board.folder:SetAttribute("Wave", waveIndex)
	end

	-- Light -----------------------------------------------------------------------------------
	for i = -1, 1, 2 do
		local lamp = part("Lamp", 0.2, 0.2, 0.2, i * 5, -2.4, 6, { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 15, 1, hex("#FFF1E0")
		light.Parent = lamp
	end

	-- The display -----------------------------------------------------------------------------
	part("Cabinet", 15.96, 9.1, 0.12, 0, 0, 0.12, { Color = C.black })
	part("DisplayBody", DISPLAY.w + 0.24, DISPLAY.h + 0.2, 0.3, 0, DISPLAY.y, 0.22, { Color = C.black })
	local screen = part("Display", DISPLAY.w, DISPLAY.h, 0.05, 0, DISPLAY.y, 0.39, { Color = C.ink })
	local gui = BoardKit.screen(screen, 1390, 496)
	local layer = box(gui, 0, 0, 1390, 496, C.ink)
	local chip: Frame? = nil
	local chipSpot = Vector2.new(DISPLAY.w / 2 - 1.48, DISPLAY.y + DISPLAY.h / 2 - 0.32)

	-- where the slots of a wave are: x, y in studs, size of the tile, label left or above
	local function places(
		count: number,
		alarms: number
	): { { x: number, y: number, size: number, side: boolean } }
		local list = {}
		if alarms == 1 and count == 3 then
			for i = 1, 3 do
				list[i] = { x = (i - 2) * 4.56, y = DISPLAY.y - 0.55, size = 1.76, side = false }
			end
		elseif alarms == 1 then
			for i = 1, 4 do
				list[i] = {
					x = if i % 2 == 1 then -1.96 else 4.96,
					y = DISPLAY.y + (if i <= 2 then 0.78 else -1.42),
					size = 1.5,
					side = true,
				}
			end
		else
			for i = 1, count do
				local col, row = (i - 1) % 2, (i - 1) // 2
				list[i] = {
					x = if count == 3 and i == 3 then 0 else (col - 0.5) * 3.38,
					y = DISPLAY.y + (if row == 0 then 0.55 else -1.54),
					size = 1.3,
					side = false,
				}
			end
		end
		return list
	end
	local function drawDisplay()
		layer:Destroy()
		layer = box(gui, 0, 0, 1390, 496, C.ink, { to = hex("#18222E") })
		local lang = Logic.languages[language]
		local two = #wave.alarms == 2
		if two then
			for i, color in HALF do
				box(layer, (i - 1) * 695, 0, 695, 62, color)
				words(layer, TEXT.crew[i], 24 + (i - 1) * 695, 6, 220, 50, 44, C.white, { heavy = true })
			end
			box(layer, 691, 62, 8, 434, C.black)
			words(layer, lang.title, 250, 6, 300, 50, 40, C.white, { bold = true })
		else
			box(layer, 0, 0, 1390, 62, C.red)
			words(layer, lang.title, 24, 5, 400, 52, 46, C.white, { heavy = true })
			words(layer, TEXT.station, 395, 6, 600, 50, 38, C.white, { TextXAlignment = CENTER })
		end
		local bubble = box(layer, 1112, 9, 260, 44, C.white, { r = 22 })
		words(bubble, lang.name, 0, 0, 260, 44, 32, C.ink, { bold = true, TextXAlignment = CENTER })
		chip = bubble
		for _, slot in slots do
			local cx = (slot.x + DISPLAY.w / 2) * 100
			local cy = (DISPLAY.y + DISPLAY.h / 2 - slot.y) * 100
			local w, h = TILE_W * slot.size * 100, TILE_H * slot.size * 100
			local side = not two and #wave.alarms[1].slots == 4
			local label = lang[slot.kind]
			local tint = if slot.kind == "vehicle" then C.red else KIND[slot.kind]
			if side then
				box(layer, cx - w / 2 - 306, cy - h / 2 - 12, w + 318, h + 24, C.well, { r = 14 })
				box(layer, cx - w / 2 - 306, cy - h / 2 - 12, 10, h + 24, tint, { r = 5 })
				words(layer, label, cx - w / 2 - 282, cy - 45, 270, 90, 44, C.white, { bold = true })
			else
				words(
					layer,
					label,
					cx - w / 2,
					cy - h / 2 - 50,
					w,
					46,
					40,
					C.white,
					{ bold = true, TextXAlignment = CENTER }
				)
			end
			slot.card = box(layer, cx, cy, w, h, hex("#0B0F14"), { c = true, r = 12 })
			local edge = Instance.new("UIStroke")
			edge.Color, edge.Thickness, edge.Transparency = tint, 3, 0.35
			edge.Parent = slot.card
			slot.edge = edge
			-- a pale hint of what goes in here
			local unit = h / 100
			if slot.kind == "vehicle" then
				draw(slot.card, "engine", w / 2 - 55 * unit, 18 * unit, unit * 1.1, 0.86)
			elseif slot.kind == "arrow" then
				arrow(slot.card, "straight", w / 2, h / 2, h * 0.7, C.white, 0.88)
			elseif slot.kind == "gate" then
				for i = 0, 3 do
					box(
						slot.card,
						w / 2,
						h * (0.26 + i * 0.16),
						h * 0.8,
						h * 0.09,
						C.white,
						{ c = true, t = 0.88, r = 3 }
					)
				end
			elseif slot.kind == "street" then
				box(slot.card, w / 2, h * 0.34, w * 0.6, h * 0.3, C.white, { c = true, t = 0.88, r = 6 })
				box(slot.card, w / 2, h * 0.68, h * 0.08, h * 0.4, C.white, { c = true, t = 0.88 })
			else
				draw(slot.card, "rope", w / 2 - 50 * unit, 20 * unit, unit, 0.86)
			end
		end
	end

	-- The tray, the button, the stairs ---------------------------------------------------------
	part("Tray", TRAY.w + 0.24, TRAY.h, 0.24, 0, TRAY.y, 0.2, { Color = C.tray, Material = METAL })
	for i = -1, 1, 2 do
		part(
			"TrayRim",
			TRAY.w + 0.3,
			0.09,
			0.4,
			0,
			TRAY.y + i * TRAY.h / 2,
			0.28,
			{ Color = C.steel, Material = METAL }
		)
	end
	local sendAt = Vector2.new(9.35, -2.3)
	part("SendPlate", 3.8, 2.1, 0.3, sendAt.X, sendAt.Y, 0.4, { Color = C.dark, Material = METAL })
	for i = 0, 5 do -- warning stripes, very small
		part(
			"SendEdge",
			0.58,
			0.12,
			0.05,
			sendAt.X - 1.55 + i * 0.62,
			sendAt.Y - 0.92,
			0.57,
			{ Color = if i % 2 == 0 then C.yellow else C.black }
		)
	end
	local send = BoardKit.prop(board, "SendButton")
	send.add("Send", Vector3.new(3.1, 1.4, 0.4), CFrame.new(), { Color = C.red })
	local sendGui = BoardKit.screen(send.parts.Send, 320, 155)
	local sendFace = box(sendGui, 0, 0, 320, 155, C.red, { to = hex("#C40033") })
	words(sendFace, TEXT.button, 0, 14, 320, 84, 84, C.white, { heavy = true, TextXAlignment = CENTER })
	words(sendFace, TEXT.space, 0, 98, 320, 40, 36, hex("#FFD0DA"), { TextXAlignment = CENTER })
	local sendMove = BoardKit.mover(send, sendAt.X, sendAt.Y + 0.1, 0.75)
	table.insert(movers, sendMove)

	local stairs = part("Stairs", 4, 2.1, 0.3, -9.4, -2.3, 0.4, { Color = C.dark })
	local stairsGui = BoardKit.screen(stairs, 400, 210)
	local stairsLabel =
		words(stairsGui, TEXT.noStress, 60, 6, 400, 40, 34, C.white, { TextXAlignment = CENTER, bold = true })
	for i = 0, 6 do
		box(stairsGui, 40 + i * 46, 60 + i * 20, 46, 150 - i * 20, hex("#4A5462"))
		box(stairsGui, 40 + i * 46, 60 + i * 20, 46, 6, C.steel)
	end
	local runner = box(stairsGui, 0, 0, 40, 56, C.white, { t = 1 })
	box(runner, 11, 20, 18, 24, hex("#27406B"), { r = 5 })
	box(runner, 11, 30, 18, 5, C.yellow)
	box(runner, 13, 6, 14, 14, hex(SKIN[1]), { r = 7 })
	box(runner, 9, 2, 22, 9, C.red, { r = 5 })
	box(runner, 13, 44, 6, 11, C.black, { r = 2 })
	box(runner, 21, 44, 6, 11, C.black, { r = 2 })
	local function stairsShow()
		local total = wave and wave.seconds
		local share = if total and timeLeft then 1 - math.clamp(timeLeft / total, 0, 1) else 0
		local step = share * 6.4
		local hop = if total and not ctx.reducedMotion then math.abs(math.sin(clock * 5)) * 6 else 0
		runner.Position = UDim2.fromOffset(40 + step * 46 + 4, 4 + math.floor(step) * 20 - hop)
		stairsLabel.Text = if not total then TEXT.noStress elseif late then TEXT.late else TEXT.stairs
		stairsLabel.TextColor3 = if late or share > 0.75 then C.yellow else C.white
	end

	-- The small fire station --------------------------------------------------------------------
	part("Table", 18.6, 0.3, 3.3, 0, TABLE_Y - 0.15, 1.65, { Color = C.road })
	part("TableFront", 18.6, 1.4, 3, 0, TABLE_Y - 1, 1.5, { Color = C.dark })
	part("Grass", 18.6, 0.04, 0.4, 0, TABLE_Y + 0.02, 3.1, { Color = hex("#5DAA42") })
	for i = -5, 5 do
		part("RoadLine", 0.7, 0.02, 0.07, i * 1.5, TABLE_Y + 0.02, 2.62, { Color = C.white })
	end
	part("BackWall", 14.2, 2.3, 0.1, 0, TABLE_Y + 1.15, 0.3, { Color = hex("#3A3F47") })
	local roofY = TABLE_Y + GATE_H
	part("Lintel", 14.4, 0.62, 0.3, 0, roofY + 0.31, FRONT_Z - 0.02, { Color = C.wall })
	part("Roof", 14.8, 0.14, 1.6, 0, roofY + 0.69, 0.95, { Color = C.redDark })
	local function pillar(from: number, to: number)
		part(
			"Pillar",
			to - from,
			GATE_H,
			0.3,
			(from + to) / 2,
			TABLE_Y + GATE_H / 2,
			FRONT_Z - 0.02,
			{ Color = C.wall }
		)
	end
	pillar(-7.2, DOOR_X - 0.5)
	pillar(DOOR_X + 0.5, GATE_X[1] - GATE_W / 2)
	for i = 1, 3 do
		pillar(GATE_X[i] + GATE_W / 2, GATE_X[i + 1] - GATE_W / 2)
	end
	pillar(GATE_X[4] + GATE_W / 2, 7.2)
	part(
		"Pole",
		0.09,
		GATE_H + 0.4,
		0.09,
		DOOR_X,
		TABLE_Y + GATE_H / 2,
		0.9,
		{ Color = C.yellow, Material = METAL }
	)
	part(
		"Window",
		1.5,
		0.6,
		0.05,
		-3.75,
		TABLE_Y + 0.85,
		FRONT_Z + 0.15,
		{ Color = hex("#FFE3A0"), Material = NEON }
	)
	part("WindowBar", 0.07, 0.6, 0.06, -3.75, TABLE_Y + 0.85, FRONT_Z + 0.16, { Color = C.wall })
	local lintel = part("Signs", 14.4, 0.56, 0.02, 0, roofY + 0.31, FRONT_Z + 0.15, { Color = C.wall })
	local lintelGui = BoardKit.screen(lintel, 1440, 56, 0.6)
	words(lintelGui, "FIRE STATION", 200, 2, 330, 52, 48, C.red, { heavy = true })
	local doors: { { part: BasePart, open: BoardKit.Spring, shake: number } } = {}
	for i, x in GATE_X do
		local px = (x + 7.2) * 100
		box(lintelGui, px, 28, 54, 54, C.yellow, { c = true, rr = 0.5 })
		words(
			lintelGui,
			tostring(i),
			px - 40,
			2,
			80,
			52,
			48,
			C.black,
			{ heavy = true, TextXAlignment = CENTER }
		)
		local door = part(
			"Gate" .. i,
			GATE_W,
			GATE_H,
			0.08,
			x,
			TABLE_Y + GATE_H / 2,
			FRONT_Z - 0.06,
			{ Color = C.red }
		)
		local g = BoardKit.screen(door, 180, 142, 0.7)
		for k = 0, 4 do
			box(g, 0, k * 29, 180, 3, C.redDark)
		end
		for k = 0, 2 do
			box(g, 18 + k * 52, 38, 40, 18, hex("#FFD9E2"), { r = 3 })
		end
		doors[i] = { part = door, open = BoardKit.spring(0, 90, 17), shake = 0 }
	end
	-- hills at both ends: the engines drive behind them
	for i = -1, 1, 2 do
		for _, h in { { 8.5, -0.3, 2.3, 2.9 }, { 7.75, -0.45, 2.75, 1.9 }, { 9.6, -0.2, 2.5, 2.4 } } do
			local size = h[4]
			part("Hill", size, size, size, i * h[1], TABLE_Y + h[2], h[3], {
				Color = if size > 2.5
					then hex("#5DAA42")
					elseif size > 2 then hex("#4C9436")
					else hex("#6DBB50"),
				Shape = Enum.PartType.Ball,
			})
		end
		part("Trunk", 0.12, 0.6, 0.12, i * 8.2, TABLE_Y + 1.2, 2.6, { Color = hex("#7A4B2B") })
		part(
			"Tree",
			0.9,
			0.9,
			0.9,
			i * 8.2,
			TABLE_Y + 1.8,
			2.6,
			{ Color = hex("#2F7A3E"), Shape = Enum.PartType.Ball }
		)
		part(
			"Tree",
			0.6,
			0.6,
			0.6,
			i * 8.5,
			TABLE_Y + 1.6,
			2.8,
			{ Color = hex("#3B8F4C"), Shape = Enum.PartType.Ball }
		)
	end

	-- The slips -------------------------------------------------------------------------------
	local slips: { { move: BoardKit.Mover, gui: SurfaceGui } } = {}
	local function drawSlip(index: number, struck: string?)
		local slip, alarm = slips[index], wave.alarms[index]
		slip.gui:ClearAllChildren()
		local two = #wave.alarms == 2
		local color = if two then HALF[index] else C.red
		local page = box(slip.gui, 0, 0, 430, 520, C.paper)
		box(page, 0, 0, 430, 64, color)
		words(
			page,
			if two then TEXT.crew[index] else string.format(TEXT.alarm, waveIndex, #waves),
			22,
			8,
			390,
			50,
			46,
			C.white,
			{ heavy = true }
		)
		words(
			page,
			alarm.story.what,
			22,
			74,
			392,
			148,
			36,
			C.ink,
			{ TextYAlignment = Enum.TextYAlignment.Top, bold = true }
		)
		local y = 226
		local gap = if #alarm.slots == 4 then 54 else 70
		local function line(name: string, value: string, old: string?)
			box(page, 22, y, 386, 2, hex("#D8CFB8"))
			words(page, name, 22, y + 6, 110, 44, 34, hex("#6E675A"))
			if old then
				words(page, old, 134, y + 6, 110, 44, 42, hex("#A69D8B"), { bold = true })
				box(page, 130, y + 28, 96, 6, C.red, { rot = -7 })
				words(page, value, 250, y + 2, 170, 52, 52, C.red, { heavy = true })
			else
				words(page, value, 134, y + 6, 285, 44, 42, C.ink, { bold = true })
			end
			y += gap
		end
		line(TEXT.where, alarm.street)
		if ctx.level == 1 then
			line(TEXT.send, Logic.vehicle(alarm.vehicle).name)
		else
			line(
				TEXT.people,
				if alarm.people == 1 then TEXT.onePerson else string.format(TEXT.manyPeople, alarm.people)
			)
		end
		line(TEXT.gate, alarm.gate, struck)
		for _, kind in alarm.slots do
			if kind == "arrow" then
				line(TEXT.way, alarm.arrow)
			elseif kind == "gear" then
				local hint = Logic.gear(alarm.gear).hint or ""
				box(page, 22, y, 386, 2, hex("#D8CFB8"))
				words(page, TEXT.needs, 22, y + 6, 110, 44, 34, hex("#6E675A"))
				words(
					page,
					hint .. ".",
					134,
					y + 4,
					285,
					100,
					36,
					C.ink,
					{ bold = true, TextYAlignment = Enum.TextYAlignment.Top }
				)
			end
		end
	end
	local function newSlip(index: number, late_: number)
		local x = if index == 1 then -9.4 else 9.4
		local prop = BoardKit.prop(board, "Slip" .. index)
		local paper = prop.add("Paper", Vector3.new(4, 4.84, 0.05), CFrame.new(0, 0, 0), { Color = C.paper })
		prop.add("Board", Vector3.new(4.2, 5.1, 0.12), CFrame.new(0, 0, -0.1), { Color = hex("#8A5A35") })
		prop.add(
			"Clip",
			Vector3.new(1.5, 0.3, 0.2),
			CFrame.new(0, 2.46, 0.05),
			{ Color = C.steel, Material = METAL }
		)
		local move = BoardKit.mover(prop, x, 9, 0.9)
		move.y.stiff, move.y.damp = 110, 15
		move.roll.value = if index == 1 then -14 else 14
		move.roll.damp = 7
		slips[index] = { move = move, gui = BoardKit.screen(paper, 430, 520) }
		table.insert(movers, move)
		drawSlip(index)
		ctx.after(late_, function()
			move.go(x, 1.55, 0.9)
			Bus.fire("Sound", "phone")
		end)
	end

	-- Tiles -----------------------------------------------------------------------------------
	local function tileFace(tile: Logic.Tile, g: Instance)
		local face = box(g, 0, 0, 480, 198, KIND[tile.kind])
		if tile.kind == "vehicle" then
			local v = Logic.vehicle(tile.value)
			draw(face, v.id, 24, 14, 2.05)
			words(face, v.name, 22, 140, 330, 56, 50, C.ink, { bold = true })
			box(face, 338, 0, 142, 198, C.ink)
			words(
				face,
				tostring(v.seats),
				338,
				4,
				142,
				116,
				112,
				C.white,
				{ heavy = true, TextXAlignment = CENTER }
			)
			box(face, 409, 134, 26, 26, C.white, { c = true, rr = 0.5 })
			box(face, 409, 168, 48, 32, C.white, { c = true, r = 14 })
		elseif tile.kind == "street" then
			box(face, 240, 99, 456, 174, KIND.street, { c = true, r = 10, stroke = C.white, sw = 6 })
			words(
				face,
				tile.value,
				0,
				40,
				480,
				112,
				if #tile.value > 10 then 78 else 88,
				C.white,
				{ heavy = true, TextXAlignment = CENTER, TextWrapped = false }
			)
		elseif tile.kind == "gate" then
			box(face, 30, 22, 220, 154, C.ink, { r = 10 })
			for i = 0, 4 do
				box(
					face,
					44,
					38 + i * 28,
					192,
					20,
					if i == 1 then hex("#FFE9AE") else hex("#C98F1E"),
					{ r = 3 }
				)
			end
			words(face, tile.value, 260, 2, 200, 190, 180, C.ink, { heavy = true, TextXAlignment = CENTER })
		elseif tile.kind == "arrow" then
			arrow(face, tile.value, 118, 99, 150, C.white)
			words(
				face,
				tile.value,
				212,
				44,
				260,
				110,
				if #tile.value > 6 then 76 else 96,
				C.white,
				{ heavy = true, TextXAlignment = CENTER }
			)
		else
			box(face, 16, 16, 206, 166, hex("#FFF3E6"), { r = 14 })
			draw(face, tile.value, 26, 38, 1.86)
			words(
				face,
				Logic.gear(tile.value).name,
				228,
				40,
				246,
				118,
				if #tile.value > 6 then 50 else 66,
				C.white,
				{ heavy = true, TextXAlignment = CENTER, TextWrapped = false }
			)
		end
		box(face, 0, 0, 480, 80, C.white, { fade = { 0.82, 1 }, z = 3 })
		return box(g, 0, 0, 480, 198, C.red, { t = 1, z = 5 })
	end
	local function clearTiles()
		for _, view in tiles do
			local index = table.find(movers, view.move)
			if index then
				table.remove(movers, index)
			end
			view.move.prop.model:Destroy()
		end
		tiles = {}
	end
	local function goHome(view: TileView)
		view.slot = nil
		view.move.go(view.home.X, view.home.Y, 0.55, view.size)
		view.move.roll.goal, view.move.pitch.goal, view.move.yaw.goal = 0, 0, 0
		view.move.prop.model:SetAttribute("State", "tray")
	end
	local function newTiles()
		local count = #wave.tiles
		local cols = math.ceil(count / 2)
		local pitch = math.min(TRAY.w / cols, 3.1)
		local size = math.min((pitch - 0.14) / TILE_W, 1.06)
		for i, tile in wave.tiles do
			local col, row = (i - 1) % cols, (i - 1) // cols
			local home = Vector2.new((col - (cols - 1) / 2) * pitch, TRAY.y + (0.5 - row) * 1.14)
			local prop = BoardKit.prop(board, "Tile" .. i)
			prop.add("Body", Vector3.new(TILE_W, TILE_H, 0.16), CFrame.new(), { Color = C.white })
			local face = prop.add(
				"Face",
				Vector3.new(TILE_W - 0.06, TILE_H - 0.06, 0.03),
				CFrame.new(0, 0, 0.085),
				{ Color = KIND[tile.kind] }
			)
			prop.model:SetAttribute("Kind", tile.kind)
			prop.model:SetAttribute("Value", tile.value)
			prop.model:SetAttribute("State", "tray")
			local move = BoardKit.mover(prop, home.X, home.Y - 0.2, 0.5, 0.01)
			local flash = tileFace(tile, BoardKit.screen(face, 480, 198))
			local view: TileView = { tile = tile, move = move, home = home, size = size, flash = flash }
			tiles[i] = view
			table.insert(movers, move)
			ctx.after(0.25 + i * 0.045, function()
				if not view.slot then
					move.go(home.X, home.Y, 0.55, size)
				end
			end)
		end
	end

	-- The crew --------------------------------------------------------------------------------
	local function walk(
		actor: Actor,
		x: number,
		z: number,
		seconds: number,
		delay: number,
		after: (() -> ())?
	)
		actor.fromX, actor.fromZ, actor.toX, actor.toZ = actor.x, actor.z, x, z
		actor.time, actor.length, actor.delay, actor.after = 0, seconds, delay, after
		actor.mood = "stand"
	end
	local function poseActor(actor: Actor, delta: number)
		actor.time += delta
		local t = math.clamp((actor.time - actor.delay) / math.max(actor.length, 0.01), 0, 1)
		local walking = t > 0 and t < 1
		actor.x = actor.fromX + (actor.toX - actor.fromX) * t
		actor.z = actor.fromZ + (actor.toZ - actor.fromZ) * t
		local goal = 180
		if walking then
			goal = math.deg(math.atan2(actor.toX - actor.fromX, actor.toZ - actor.fromZ))
		elseif actor.mood == "stand" or actor.mood == "hop" then
			goal = 0
		end
		local turn = (goal - actor.turn + 180) % 360 - 180
		actor.turn += turn * math.min(delta * 14, 1)
		local beat = clock * 15 + actor.phase
		local up, swing = 0, 0
		if walking and not ctx.reducedMotion then
			up, swing = math.abs(math.sin(beat)) * 0.1, math.sin(beat) * 0.6
		elseif actor.mood == "hop" and not ctx.reducedMotion then
			up = math.max(math.sin(clock * 7 + actor.phase), 0) * 0.13
		end
		local prop = actor.prop
		prop.move("LegA", CFrame.new(-0.09, 0.22, 0) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -0.11, 0))
		prop.move("LegB", CFrame.new(0.09, 0.22, 0) * CFrame.Angles(-swing, 0, 0) * CFrame.new(0, -0.11, 0))
		prop.move("ArmA", CFrame.new(-0.23, 0.52, 0) * CFrame.Angles(-swing, 0, 0) * CFrame.new(0, -0.13, 0))
		prop.move("ArmB", CFrame.new(0.23, 0.52, 0) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -0.13, 0))
		local look = if actor.mood == "look" and not walking then 0.55 else 0
		local head = CFrame.new(0, 0.56, 0) * CFrame.Angles(-look, 0, 0)
		prop.move("Head", head * CFrame.new(0, 0.15, 0))
		prop.move("Helmet", head * CFrame.new(0, 0.21, -0.01))
		prop.move("Brim", head * CFrame.new(0, 0.2, 0.02) * CFrame.Angles(0, 0, math.pi / 2))
		prop.pose(
			CFrame.new(actor.x, TABLE_Y + up, actor.z) * CFrame.Angles(0, math.rad(actor.turn), 0),
			1.12
		)
		if t >= 1 and actor.after then
			local after = actor.after
			actor.after = nil
			after()
		end
	end
	local function newCrew(index: number): Crew
		local alarm = wave.alarms[index]
		local two = #wave.alarms == 2
		local crew: Crew = { actors = {}, spot = if two then (if index == 1 then -2.2 else 3.6) else 0.8 }
		for i = 1, alarm.people do
			local prop = BoardKit.prop(board, "Crew" .. index .. "_" .. i)
			local coat, helmet = hex("#27406B"), if two then HALF[index] else C.yellow
			prop.add("Body", Vector3.new(0.34, 0.36, 0.22), CFrame.new(0, 0.4, 0), { Color = coat })
			prop.add("Stripe", Vector3.new(0.35, 0.06, 0.23), CFrame.new(0, 0.38, 0), { Color = C.yellow })
			for _, id in { "LegA", "LegB" } do
				prop.add(id, Vector3.new(0.13, 0.22, 0.15), CFrame.new(), { Color = C.black })
			end
			for _, id in { "ArmA", "ArmB" } do
				prop.add(id, Vector3.new(0.1, 0.28, 0.12), CFrame.new(), { Color = coat })
			end
			prop.add(
				"Head",
				Vector3.new(0.27, 0.27, 0.27),
				CFrame.new(),
				{ Color = hex(SKIN[random:NextInteger(1, #SKIN)]), Shape = Enum.PartType.Ball }
			)
			prop.add(
				"Helmet",
				Vector3.new(0.34, 0.34, 0.34),
				CFrame.new(),
				{ Color = helmet, Shape = Enum.PartType.Ball }
			)
			prop.add(
				"Brim",
				Vector3.new(0.05, 0.44, 0.44),
				CFrame.new(),
				{ Color = helmet, Shape = Enum.PartType.Cylinder }
			)
			local actor: Actor = {
				prop = prop,
				x = DOOR_X,
				z = 0.9,
				fromX = DOOR_X,
				fromZ = 0.9,
				toX = DOOR_X,
				toZ = 0.9,
				time = 0,
				length = 0,
				delay = 0,
				turn = 0,
				mood = "stand",
				phase = i * 1.3,
			}
			crew.actors[i] = actor
			poseActor(actor, 0)
		end
		return crew
	end
	local function spotOf(crew: Crew, i: number): (number, number)
		local n = #crew.actors
		return crew.spot + (i - (n + 1) / 2) * 0.56, LOOK_Z + (if i % 2 == 0 then 0.32 else 0)
	end
	local function gather(crew: Crew, mood: string)
		for i, actor in crew.actors do
			local x, z = spotOf(crew, i)
			local far = math.abs(x - actor.x) + math.abs(z - actor.z)
			if far < 0.1 then
				actor.mood = mood
			else
				local through = actor.z < 1.6 -- first out of the door
				local function go()
					walk(actor, x, z, math.clamp(math.abs(x - actor.x) / 9, 0.2, 0.9), 0, function()
						actor.mood = mood
					end)
				end
				if through then
					walk(actor, DOOR_X, 2, 0.18, (i - 1) * 0.1, go)
				else
					go()
				end
			end
		end
	end
	local function bubble(crew: Crew, text: string?)
		local old = crew.bubble
		if old then
			local index = table.find(movers, old)
			if index then
				table.remove(movers, index)
			end
			old.prop.model:Destroy()
			crew.bubble = nil
		end
		if text then
			local prop = BoardKit.prop(board, "Bubble")
			local face = prop.add("Face", Vector3.new(0.9, 0.8, 0.06), CFrame.new(), { Color = C.white })
			prop.add(
				"Tip",
				Vector3.new(0.22, 0.22, 0.05),
				CFrame.new(0, -0.4, 0) * CFrame.Angles(0, 0, math.rad(45)),
				{ Color = C.white }
			)
			local g = BoardKit.screen(face, 90, 80)
			words(g, text, 0, 0, 90, 80, 76, C.red, { heavy = true, TextXAlignment = CENTER })
			local move = BoardKit.mover(prop, crew.spot, TABLE_Y + 1.55, LOOK_Z + 0.3, 0.05)
			move.size.goal = 1
			move.size.damp = 13
			table.insert(movers, move)
			crew.bubble = move
		end
	end
	local function removeCrew(crew: Crew)
		bubble(crew, nil)
		for _, actor in crew.actors do
			actor.prop.model:Destroy()
		end
		crew.actors = {}
	end

	-- Engines ---------------------------------------------------------------------------------
	type Ride = { prop: BoardKit.Prop, time: number, x: number, way: string, gate: number }
	local rides: { Ride } = {}
	local function poseRide(ride: Ride, delta: number): boolean
		ride.time += delta
		local t = ride.time
		local z, x, turn = 0.8, ride.x, 0
		local out = math.clamp(t / 0.55, 0, 1)
		z = 0.85 + (2.15 - 0.85) * out * out
		if t > 0.55 then
			local s = t - 0.55
			if ride.way == "straight" then
				z = 2.15 + s * 5
			else
				local side = if ride.way == "left" then -1 else 1
				turn = side * math.min(s / 0.28, 1) * 90
				x += side * math.max(s - 0.1, 0) ^ 1.3 * 9
			end
		end
		local bump = if ctx.reducedMotion then 0 else math.abs(math.sin(t * 26)) * 0.025
		ride.prop.pose(CFrame.new(x, TABLE_Y + bump, z) * CFrame.Angles(0, math.rad(turn), 0), 1)
		return if ride.way == "straight" then z > 5.4 else math.abs(x) > 8.4
	end

	-- Slots and dragging ----------------------------------------------------------------------
	local dragged: TileView? = nil
	local hovered: TileView? = nil
	local target: Slot? = nil
	local grab = Vector2.zero
	local pressedAt, pressedPoint = 0, Vector2.zero
	local lastX = 0
	local overSend, overChip = false, false

	local function emptySlots(): number
		local count = 0
		for _, slot in slots do
			if not slot.tile and not away[slot.alarm] then
				count += 1
			end
		end
		return count
	end
	local function paintSlots()
		for _, slot in slots do
			local active = slot == target
			slot.edge.Thickness = if active then 9 else 3
			slot.edge.Transparency = if active then 0 else 0.35
			slot.edge.Color = if active
				then C.white
				elseif slot.kind == "vehicle" then C.red
				else KIND[slot.kind]
		end
	end
	local function lift(view: TileView)
		local slot = view.slot
		if slot then
			slot.tile = nil
			view.slot = nil
		end
	end
	local function put(view: TileView, slot: Slot)
		local before = slot.tile
		if before and before ~= view then
			lift(before)
			goHome(before)
		end
		lift(view)
		slot.tile, view.slot = view, slot
		view.move.go(slot.x, slot.y, 0.36, slot.size)
		view.move.roll.goal, view.move.pitch.goal, view.move.yaw.goal = 0, 0, 0
		view.move.prop.model:SetAttribute("State", "slot")
		ctx.after(0.13, function()
			Bus.fire("Sound", "plug")
			if view.slot == slot then
				view.flash.BackgroundColor3 = C.white
				view.flash.BackgroundTransparency = 0.35
				UIKit.tween(view.flash, 0.3, { BackgroundTransparency = 1 })
			end
		end)
		local empty = emptySlots()
		if empty == 0 then
			ctx.status(TEXT.full)
		else
			ctx.status(if empty == 1 then TEXT.lastSlot else string.format(TEXT.slotsLeft, empty))
		end
	end
	-- off the display: jumps forward, falls, and climbs back into the tray
	local function fall(view: TileView)
		lift(view)
		view.move.prop.model:SetAttribute("State", "falling")
		view.flash.BackgroundColor3 = C.red
		view.flash.BackgroundTransparency = 0.2
		UIKit.tween(view.flash, 0.9, { BackgroundTransparency = 1 })
		if ctx.reducedMotion then
			goHome(view)
			return
		end
		view.falling = 0
		view.move.y.speed = 6
		view.move.roll.goal = if random:NextNumber() < 0.5 then -38 else 38
	end
	local function find(): TileView?
		local best: TileView? = nil
		for _, view in tiles do
			if view ~= dragged and not view.falling and not (view.slot and away[view.slot.alarm]) then
				local m = view.move
				local at = board.hit(m.z.value + 0.1)
				local k = m.size.value / 2
				if
					math.abs(at.X - m.x.value) < TILE_W * k + 0.03
					and math.abs(at.Y - m.y.value) < TILE_H * k + 0.03
				then
					best = view
				end
			end
		end
		return best
	end
	local function near(at: Vector2, kind: string): (Slot?, boolean)
		local best: Slot? = nil
		local far = if gloves then 3.4 else 1.9
		local other = false
		for _, slot in slots do
			if not away[slot.alarm] then
				local dx, dy = at.X - slot.x, (at.Y - slot.y) * 1.5
				local distance = math.sqrt(dx * dx + dy * dy)
				if slot.kind == kind then
					if distance < far then
						best, far = slot, distance
					end
				elseif math.abs(dx) < TILE_W * slot.size / 2 and math.abs(dy) < TILE_H * slot.size * 0.75 then
					other = true
				end
			end
		end
		return best, other
	end
	local function drop(cancelled: boolean)
		local view = dragged
		if not view then
			return
		end
		dragged = nil
		local slot = target
		target = nil
		local at = board.hit(0.5)
		local quick = clock - pressedAt < 0.25 and (at - pressedPoint).Magnitude < 0.3
		if cancelled or phase ~= "build" then
			goHome(view)
		elseif quick then
			-- a click is enough: into the first free slot of its kind, or back to the tray
			local free: Slot? = nil
			if view.move.prop.model:GetAttribute("State") == "tray" then
				for _, s in slots do
					if s.kind == view.tile.kind and not s.tile and not away[s.alarm] and not free then
						free = s
					end
				end
			end
			if free then
				put(view, free)
			else
				goHome(view)
			end
		elseif slot then
			put(view, slot)
		else
			local _, other = near(at + grab, view.tile.kind)
			if other then
				ctx.status(TEXT.wants)
				Bus.fire("Sound", "locked")
			else
				Bus.fire("Sound", "step")
			end
			goHome(view)
		end
		paintSlots()
	end

	local newWave: () -> ()
	local finale: () -> ()

	local function depart(index: number, wait_: number)
		away[index] = true
		local alarm, crew = wave.alarms[index], crews[index]
		local gate = tonumber(alarm.gate) :: number
		local x = GATE_X[gate]
		local prop = miniVehicle(board, alarm.vehicle)
		prop.pose(CFrame.new(x, TABLE_Y, 0.85), 1)
		local taken = {} -- the tiles stay on the display until the next alarm
		for _, slot in slots do
			if slot.alarm == index and slot.tile then
				table.insert(taken, slot.tile)
			end
		end
		for _, view in taken do
			view.flash.BackgroundColor3 = C.green
			view.flash.BackgroundTransparency = 0.3
			UIKit.tween(view.flash, 0.7, { BackgroundTransparency = 1 })
		end
		ctx.after(wait_, function()
			Bus.fire("Sound", "door")
			doors[gate].open.goal = 1
			for i, actor in crew.actors do
				walk(
					actor,
					x + (i % 2 - 0.5) * 0.5,
					1.75,
					0.25 + math.abs(actor.x - x) / 11,
					(i - 1) * 0.05,
					function()
						walk(actor, x, 1.3, 0.1, 0, function()
							actor.prop.pose(CFrame.new(0, -30, 0), 1)
							actor.prop.model:SetAttribute("Inside", true)
						end)
					end
				)
			end
		end)
		ctx.after(wait_ + 1.05, function()
			removeCrew(crew)
			Bus.fire("Sound", "van")
			table.insert(rides, { prop = prop, time = 0, x = x, way = alarm.arrow, gate = gate })
		end)
	end

	local function judge()
		local wrongAll: { { slot: Slot, view: TileView } } = {}
		local fine = {}
		local text: string? = nil
		for index, alarm in wave.alarms do
			if not away[index] then
				local placed: { [string]: Logic.Tile } = {}
				for _, slot in slots do
					local view = slot.tile
					if slot.alarm == index and view then
						placed[slot.kind] = view.tile
					end
				end
				local _, wrong = Logic.check(alarm, placed)
				if #wrong == 0 then
					table.insert(fine, index)
				else
					text = text or Logic.confusedText(alarm, wrong[1], placed[wrong[1]])
					for _, slot in slots do
						local view = slot.tile
						if slot.alarm == index and view and table.find(wrong, slot.kind) then
							table.insert(wrongAll, { slot = slot, view = view })
						end
					end
					local crew = crews[index]
					bubble(crew, "?")
					local gate = placed.gate
					if gate and gate.value ~= alarm.gate then
						-- they run against the wrong gate
						local g = tonumber(gate.value) :: number
						for i, actor in crew.actors do
							walk(actor, GATE_X[g] + (i % 3 - 1) * 0.5, 1.8, 0.4, i * 0.04, function()
								doors[g].shake = 0.35
							end)
						end
						ctx.after(0.95, function()
							gather(crew, "hop")
						end)
					else
						for _, actor in crew.actors do
							actor.mood = "hop"
						end
					end
				end
			end
		end
		for i, index in fine do
			depart(index, (i - 1) * 0.35)
			doneAlarms += 1
			ctx.status(TEXT.out)
			ctx.good(if i == 1 then TEXT.right[random:NextInteger(1, #TEXT.right)] else nil)
		end
		ctx.progress(doneAlarms / allAlarms)
		if text then
			ctx.status(text)
			ctx.mistake(TEXT.confused)
			ctx.after(0.35, function()
				for _, pair in wrongAll do
					fall(pair.view)
				end
			end)
			ctx.after(1.1, function()
				setPhase("build")
			end)
			return
		end
		ctx.after(1.7, function()
			if waveIndex < #waves then
				newWave()
			else
				finale()
			end
		end)
	end

	local function sendIt()
		if phase ~= "build" or dragged then
			return
		end
		sendMove.z.value = 0.55
		sendMove.awake = true
		local empty = emptySlots()
		if empty > 0 then
			ctx.status(if empty == 1 then TEXT.missingOne else string.format(TEXT.missing, empty))
			Bus.fire("Sound", "locked")
			for _, slot in slots do
				if not slot.tile then
					slot.card.BackgroundColor3 = C.yellow
					UIKit.tween(slot.card, 0.7, { BackgroundColor3 = hex("#0B0F14") })
				end
			end
			return
		end
		setPhase("run")
		Bus.fire("Sound", "beep")
		ctx.status(TEXT.run)
		local walking = false
		for index in wave.alarms do
			if not away[index] then
				local crew = crews[index]
				if not crew or #crew.actors == 0 then
					crews[index] = newCrew(index)
					walking = true
				end
				bubble(crews[index], nil)
				gather(crews[index], "look")
				Bus.fire("Sound", "step")
			end
		end
		local arrive = if walking then 1.45 else 0.25
		ctx.after(arrive, function()
			ctx.status(TEXT.look)
			for index, crew in crews do
				if not away[index] and #crew.actors > 0 then
					bubble(crew, "!")
				end
			end
		end)
		ctx.after(arrive + 0.75, function()
			for index, crew in crews do
				if not away[index] then
					bubble(crew, nil)
				end
			end
			judge()
		end)
	end

	local function changeLanguage()
		language = language % #Logic.languages + 1
		Bus.fire("Sound", "click")
		drawDisplay()
		paintSlots()
	end

	-- A pallet of Leberkäse in front of a gate
	local pallet: BoardKit.Mover? = nil
	local function blockGate()
		local swap = wave.swap
		if not swap or swapped then
			return
		end
		swapped = true
		Logic.block(wave)
		for _, slotPart in slotParts do
			if slotPart:GetAttribute("Alarm") == swap.alarm and slotPart:GetAttribute("Kind") == "gate" then
				slotPart:SetAttribute("Need", swap.to)
			end
		end
		local prop = BoardKit.prop(board, "Pallet")
		prop.add("Wood", Vector3.new(1.3, 0.14, 0.7), CFrame.new(0, 0.07, 0), { Color = hex("#B47C4C") })
		for i = -1, 1 do
			prop.add(
				"Box" .. i,
				Vector3.new(0.4, 0.44, 0.56),
				CFrame.new(i * 0.42, 0.37, 0),
				{ Color = hex(if i == 0 then "#EE9C8E" else "#F2B5A8") }
			)
			prop.add(
				"Crust" .. i,
				Vector3.new(0.41, 0.07, 0.57),
				CFrame.new(i * 0.42, 0.6, 0),
				{ Color = hex("#7A3F1D") }
			)
		end
		local cross =
			prop.add("Sign", Vector3.new(0.9, 0.42, 0.05), CFrame.new(0, 0.92, 0.2), { Color = C.red })
		local g = BoardKit.screen(cross, 90, 42)
		words(g, "STOP", 0, 0, 90, 42, 38, C.white, { heavy = true, TextXAlignment = CENTER })
		local move =
			BoardKit.mover(prop, GATE_X[tonumber(swap.from) :: number], TABLE_Y + 2.5, FRONT_Z + 0.55, 1)
		move.y.goal = TABLE_Y
		move.y.stiff, move.y.damp = 160, 12
		table.insert(movers, move)
		pallet = move
		drawSlip(swap.alarm, swap.from)
		slips[swap.alarm].move.roll.speed = 160
		slips[swap.alarm].move.awake = true
		Bus.fire("Sound", "phone")
		ctx.after(0.3, function()
			Bus.fire("Sound", "locked")
		end)
		ctx.status(string.format(TEXT.blocked, swap.from, swap.to))
		for _, slot in slots do
			local view = slot.tile
			if slot.alarm == swap.alarm and slot.kind == "gate" and view and view.tile.value == swap.from then
				fall(view)
			end
		end
	end

	-- Waves -----------------------------------------------------------------------------------
	newWave = function()
		waveIndex += 1
		wave = waves[waveIndex]
		away, crews, slots, target, hovered = {}, {}, {}, nil, nil
		late, swapped, waveTime = false, false, 0
		timeLeft = wave.seconds
		clearTiles()
		for _, slip in slips do
			local index = table.find(movers, slip.move)
			if index then
				table.remove(movers, index)
			end
			slip.move.prop.model:Destroy()
		end
		slips = {}
		for _, old in slotParts do
			old:Destroy()
		end
		slotParts = {}
		if pallet then
			pallet.go(pallet.x.value, TABLE_Y - 2, pallet.z.value, 0.01)
			pallet = nil
		end
		for index, alarm in wave.alarms do
			local shift = if #wave.alarms == 2 then (index - 1.5) * DISPLAY.w / 2 else 0
			for i, place in places(#alarm.slots, #wave.alarms) do
				local kind = alarm.slots[i]
				local slot =
					{ alarm = index, kind = kind, x = place.x + shift, y = place.y, size = place.size } :: any
				table.insert(slots, slot)
				local mark = part(
					"Slot" .. #slots,
					TILE_W * place.size,
					TILE_H * place.size,
					0.05,
					slot.x,
					slot.y,
					0.45,
					{ Transparency = 1 }
				)
				mark:SetAttribute("Alarm", index)
				mark:SetAttribute("Kind", kind)
				mark:SetAttribute("Need", (alarm :: any)[kind])
				table.insert(slotParts, mark)
			end
			newSlip(index, 0.05 + (index - 1) * 0.25)
		end
		drawDisplay()
		paintSlots()
		newTiles()
		setPhase("build")
		if waveIndex > 1 then
			ctx.status(TEXT.next)
		else
			ctx.status(if ctx.level == 1 then TEXT.first elseif ctx.level == 2 then TEXT.clock else TEXT.two)
		end
		if ctx.level == 3 and waveIndex == 1 then
			ctx.after(5, function()
				if language ~= 1 and phase == "build" then
					ctx.status(TEXT.language)
				end
			end)
		end
	end

	finale = function()
		setPhase("final")
		clearTiles()
		ctx.status(TEXT.final)
		Bus.fire("Sound", "promotion")
		slots = {}
		layer:Destroy()
		layer = box(gui, 0, 0, 1390, 496, C.ink, { to = hex("#24364A") })
		UIKit.box(layer, 0, 0, 1390, 62, C.green)
		words(layer, TEXT.station, 0, 6, 1390, 50, 42, C.ink, { TextXAlignment = CENTER, heavy = true })
		-- the note
		local note = BoardKit.prop(board, "Note")
		local paper = note.add("Paper", Vector3.new(8.6, 3.5, 0.05), CFrame.new(), { Color = C.paper })
		note.add(
			"Tape",
			Vector3.new(1.4, 0.4, 0.06),
			CFrame.new(0, 1.75, 0.02),
			{ Color = C.yellow, Transparency = 0.25 }
		)
		local g = BoardKit.screen(paper, 860, 350)
		words(g, TEXT.thanks, 0, 22, 860, 110, 96, C.red, { heavy = true, TextXAlignment = CENTER })
		words(
			g,
			wave.alarms[1].story.thanks,
			50,
			136,
			760,
			140,
			58,
			C.ink,
			{ TextXAlignment = CENTER, bold = true }
		)
		for i = -1, 1 do
			UIKit.icon("star", {
				Position = UDim2.fromOffset(405 + i * 70, 282),
				Size = UDim2.fromOffset(50, 50),
				color = hex("#E0A92B"),
				Parent = g,
			})
		end
		local move = BoardKit.mover(note, 0, 9, 2.2)
		move.y.stiff, move.y.damp = 90, 12
		move.roll.value, move.roll.goal, move.roll.damp = 20, -3, 6
		move.go(0, DISPLAY.y - 0.3, 1.2)
		table.insert(movers, move)
		-- the Leberkäsesemmel
		local roll = BoardKit.prop(board, "Semmel")
		local up = CFrame.Angles(0, 0, math.pi / 2)
		local function disc(name: string, tall: number, wide: number, y: number, color: string)
			roll.add(
				name,
				Vector3.new(tall, wide, wide),
				CFrame.new(0, y, 0) * up,
				{ Color = hex(color), Shape = Enum.PartType.Cylinder }
			)
		end
		disc("Plate", 0.08, 2.1, 0.04, "#FFFFFF")
		disc("BunA", 0.24, 1.3, 0.2, "#D98A35")
		roll.add("Meat", Vector3.new(1.32, 0.3, 1.1), CFrame.new(0, 0.46, 0), { Color = hex("#EE9C8E") })
		roll.add("Crust", Vector3.new(1.35, 0.07, 1.13), CFrame.new(0, 0.6, 0), { Color = hex("#7A3F1D") })
		disc("Mustard", 0.07, 1.36, 0.66, "#F5C518")
		disc("BunB", 0.2, 1.36, 0.78, "#E09A45")
		disc("BunC", 0.14, 1.16, 0.94, "#E09A45")
		disc("BunD", 0.1, 0.8, 1.05, "#EFB868")
		local serve = BoardKit.mover(roll, 0.8, TABLE_Y, 2.35, 0.02)
		serve.size.damp = 9
		table.insert(movers, serve)
		ctx.after(0.55, function()
			serve.size.goal = 1.35
			serve.awake = true
			Bus.fire("Sound", "cheer")
			local at = BoardKit.toStage(ctx, board, Vector3.new(0.8, TABLE_Y + 1, 2.35))
			UIKit.burst(ctx.stage, at.X, at.Y, {
				count = 34,
				speed = 560,
				life = 1.3,
				size = 10,
				up = true,
				gravity = 700,
				colors = { C.red, C.yellow, C.white, C.green },
			})
		end)
		ctx.after(2.9, ctx.finish)
	end

	-- Input -----------------------------------------------------------------------------------
	local function onSend(): boolean
		local at = board.hit(0.95)
		return math.abs(at.X - sendAt.X) < 1.65 and math.abs(at.Y - sendAt.Y - 0.1) < 0.82
	end
	local function onChip(): boolean
		local at = board.hit(0.42)
		return math.abs(at.X - chipSpot.X) < 1.4 and math.abs(at.Y - chipSpot.Y) < 0.28
	end
	ctx.key(Enum.KeyCode.Space, sendIt)
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 or phase ~= "build" or dragged then
			return
		end
		if onSend() then
			sendIt()
			return
		elseif onChip() then
			changeLanguage()
			return
		end
		local view = find()
		if view then
			dragged = view
			hovered = nil
			local m = view.move
			local at = board.hit(m.z.value + 0.1)
			grab = Vector2.new(m.x.value - at.X, m.y.value - at.Y) * 0.8
			pressedAt, pressedPoint = clock, board.hit(0.5)
			lastX = at.X
			lift(view)
			Bus.fire("Sound", "click")
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			drop(false)
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		drop(true)
	end)

	ctx.every(function(delta: number)
		clock += delta
		if phase == "build" then
			waveTime += delta
			if timeLeft and not late then
				timeLeft = (timeLeft :: number) - delta
				if (timeLeft :: number) <= 0 then
					late = true
					ctx.mistake(TEXT.late)
					ctx.status(TEXT.impatient)
					for index in wave.alarms do
						if not away[index] and not crews[index] then
							crews[index] = newCrew(index)
							gather(crews[index], "hop")
						end
					end
				end
			end
			if
				wave.swap
				and not swapped
				and (#slots - emptySlots() >= 5 or waveTime > 25)
				and not dragged
			then
				blockGate()
			end
		end
		stairsShow()

		-- what is under the mouse
		if not dragged then
			local now = if phase == "build" then find() else nil
			if now ~= hovered then
				local old = hovered
				if old and not old.slot and not old.falling then
					goHome(old)
				elseif old and old.slot then
					old.move.z.goal = 0.36
					old.move.awake = true
				end
				hovered = now
				if now then
					now.move.z.goal += 0.35
					if not now.slot then
						now.move.size.goal = now.size * 1.08
					end
					now.move.awake = true
				end
			end
		end
		local ready = phase == "build" and #slots > 0 and emptySlots() == 0
		local hot = phase == "build" and not dragged and onSend()
		if hot ~= overSend then
			overSend = hot
		end
		sendMove.z.goal = if hot then 0.92 elseif phase == "build" then 0.78 else 0.62
		sendMove.size.goal = if ready and not ctx.reducedMotion then 1.03 + 0.03 * math.sin(clock * 6) else 1
		sendMove.awake = true
		local chipHot = phase == "build" and not dragged and onChip()
		if chipHot ~= overChip and chip then
			overChip = chipHot
			chip.BackgroundColor3 = if chipHot then C.yellow else C.white
		end

		local view = dragged
		if view then
			local at = board.hit(0.5) + grab
			local slot = near(at, view.tile.kind)
			if slot ~= target then
				target = slot
				paintSlots()
				if slot then
					Bus.fire("Sound", "step")
				end
			end
			local to, z, size = at, 1.6, view.size * 1.12
			if slot then
				to = at:Lerp(Vector2.new(slot.x, slot.y), if gloves then 0.6 else 0.3)
				z, size = 1, slot.size
			end
			local eye = board.eye()
			local k = (eye.Z - z) / (eye.Z - 0.5)
			view.move.go(eye.X + (to.X - eye.X) * k, eye.Y + (to.Y - eye.Y) * k, z, size)
			local speed = (at.X - lastX) / math.max(delta, 1 / 240)
			lastX = at.X
			view.move.roll.goal = if ctx.reducedMotion then 0 else math.clamp(speed * 0.7, -16, 16)
			view.move.yaw.goal = if ctx.reducedMotion then 0 else math.clamp(speed * 0.8, -20, 20)
		end
		for _, tileView in tiles do
			local time = tileView.falling
			if time then
				time += delta
				tileView.falling = time
				local m = tileView.move
				m.z.goal = 1.8
				m.y.goal = m.y.value + 6 * math.max(0.12 - time, -1) * 4
				m.awake = true
				if time > 0.55 then
					tileView.falling = nil
					goHome(tileView)
				end
			end
		end
		for _, move in movers do
			move.update(delta, ctx.reducedMotion)
		end
		for _, crew in crews do
			for _, actor in crew.actors do
				if not actor.prop.model:GetAttribute("Inside") then
					poseActor(actor, delta)
				end
			end
		end
		for i, door in doors do
			local was = door.open.value
			BoardKit.step(door.open, delta)
			door.shake = math.max(door.shake - delta, 0)
			if math.abs(was - door.open.value) > 1e-4 or door.shake > 0 then
				local tall = GATE_H * math.clamp(1 - door.open.value, 0.04, 1)
				door.part.Size = Vector3.new(GATE_W, tall, 0.08)
				local wobble = if door.shake > 0 then math.sin(clock * 70) * 0.05 else 0
				door.part.CFrame = board.at
					* CFrame.new(GATE_X[i] + wobble, TABLE_Y + GATE_H - tall / 2, FRONT_Z - 0.06)
			end
		end
		for i = #rides, 1, -1 do
			local ride = rides[i]
			if poseRide(ride, delta) then
				ride.prop.model:Destroy()
				table.remove(rides, i)
			elseif ride.time > 0.9 then
				doors[ride.gate].open.goal = 0
			end
		end
	end)

	ctx.progress(0)
	newWave()
end

return { play = play } :: TaskCtx.Task
