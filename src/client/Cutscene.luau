--!strict
--[[
The drive between St. Johann and Musterstadt, a layered 2D picture made only of Frames.
Alps in the morning, a tunnel, then flat land in warm light. The picture swaps while rock fills the view.
  Cutscene.play(kind, onCovered, ready, timeout)   kind = "out" (8 s) or "home" (4 s, same road backwards)
Yields until it is over. onCovered runs when the picture hides the world; the picture stays until
ready() is true (at most `timeout` seconds longer). Always removes itself, also after an error.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Text = require(Shared:WaitForChild("Text"))
local TripLogic = require(Shared:WaitForChild("TripLogic"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

local TEXT = {
	skip = "Skip",
	brand = "eurofunk",
	from = "St. Johann",
	border = "Deutschland",
	town = "Musterstadt",
	home = { "Goodbye, flat country.", "The Alps are back. So is the Feierabend." },
}
local HEX = Color3.fromHex
local C = {
	skyAlps = HEX("#2F8FDB"),
	skyAlpsLow = HEX("#D6F0FA"),
	skyFlat = HEX("#6FB7DE"),
	skyFlatLow = HEX("#FFE9BE"),
	rock = HEX("#6B7F95"),
	rockDark = HEX("#465261"),
	rockDeep = HEX("#2C343E"),
	snow = HEX("#F8FBFE"),
	meadow = HEX("#7CC465"),
	meadowDark = HEX("#4E9A50"),
	field = HEX("#E3C95C"),
	fieldGreen = HEX("#A5CE6C"),
	line = HEX("#F5F6F8"),
	lamp = HEX("#FFD98A"),
	tree = HEX("#2F7D4F"),
	treeDark = HEX("#1D5840"),
	trunk = HEX("#6B4A2F"),
	wood = HEX("#A8764A"),
	woodDark = HEX("#6F4A2C"),
	glass = HEX("#D3EEF8"),
	tyre = HEX("#15181C"),
	silver = HEX("#E3E7EB"),
	silverDark = HEX("#8F98A3"),
	signBlue = HEX("#1F5FBF"),
	signYellow = HEX("#FFD23F"),
	skin = HEX("#F2C29B"),
	wall = HEX("#F4EADB"),
	black = HEX("#000000"),
}
local W, H = 1600, 900 -- size of the drawing
local GROUND = 660
local ROAD_LENGTH = 8400 -- the near layer; the layers behind it move slower
local TRAVEL = ROAD_LENGTH - W
local TUNNEL_FROM, TUNNEL_TO = 2700, 4900
local SWAP = 3000 -- here the rock fills the whole view, Alps and flat land change places
local CAR_X = 520
local LIFT = 120 -- the picture sits higher, so the text plate lies on the road and not on the van

local Cutscene = {}
local screen: ScreenGui? = nil
local stopKeys: (() -> ())? = nil
local box = UIKit.box

local function word(parent: Instance, text: string, size: number, color: Color3, z: number): TextLabel
	return UIKit.label({
		Size = UDim2.fromScale(1, 1),
		Text = text,
		TextSize = size,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = false,
		ZIndex = z,
		bold = true,
		Parent = parent,
	})
end
local function layer(parent: Instance, z: number): Frame
	return box(parent, 0, 0, W, H, C.snow, { t = 1, z = z })
end
-- A square on its corner with a lit left side and a dark right side
local function facet(
	parent: Instance,
	x: number,
	y: number,
	half: number,
	lit: Color3,
	dark: Color3,
	z: number
)
	local side = half * math.sqrt(2)
	local square = box(parent, x, y, side, side, C.line, { c = true, rot = 45, z = z })
	local paint = Instance.new("UIGradient")
	paint.Rotation = -45
	paint.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, lit),
		ColorSequenceKeypoint.new(0.495, lit),
		ColorSequenceKeypoint.new(0.505, dark),
		ColorSequenceKeypoint.new(1, dark),
	})
	paint.Parent = square
end
-- The ground hides the lower half of a mountain.
local function mountain(
	parent: Instance,
	x: number,
	height: number,
	lit: Color3,
	dark: Color3,
	snowDark: Color3,
	z: number
)
	local top = GROUND - height
	facet(parent, x, GROUND, height, lit, dark, z)
	local cap = height * 0.15
	facet(parent, x, top + cap, cap, C.snow, snowDark, z)
	facet(parent, x - cap * 1.25, top + cap * 1.75, cap * 0.5, C.snow, C.snow, z)
	facet(parent, x + cap * 1.3, top + cap * 1.9, cap * 0.6, snowDark, snowDark, z)
end
local function cloud(parent: Instance, x: number, y: number, size: number)
	local at = box(parent, x, y, 220 * size, 70 * size, C.line, { t = 1 })
	for _, puff in { { 0, 34, 220, 36 }, { 34, 10, 84, 58 }, { 92, -8, 88, 74 } } do
		box(
			at,
			puff[1] * size,
			puff[2] * size,
			puff[3] * size,
			puff[4] * size,
			C.line,
			{ rr = 0.5, t = 0.12 }
		)
	end
end
local function fir(parent: Instance, x: number, y: number, size: number, z: number)
	box(parent, x - 5 * size, y - 24 * size, 10 * size, 28 * size, C.trunk, { z = z })
	for i = 0, 2 do
		local half = (44 - i * 10) * size
		facet(parent, x, y - (28 + i * 32) * size, half, C.tree, C.treeDark, z + i)
	end
end
local function tree(parent: Instance, x: number, size: number, z: number)
	box(parent, x, GROUND + 6, 110 * size, 18, C.black, { c = true, rr = 0.5, t = 0.8, z = z })
	box(parent, x - 7 * size, GROUND - 60 * size, 14 * size, 66 * size, C.trunk, { to = C.woodDark, z = z })
	for _, crown in { { -30, -96, 76 }, { 28, -100, 80 }, { 0, -136, 92 } } do
		box(
			parent,
			x + crown[1] * size,
			GROUND + crown[2] * size,
			crown[3] * size,
			crown[3] * size,
			HEX("#4FA45C"),
			{
				c = true,
				rr = 0.5,
				to = C.tree,
				z = z + 1,
			}
		)
	end
end
local function house(parent: Instance, x: number, w: number, h: number, wall: Color3, roof: Color3, z: number)
	local half = w * 0.56
	box(parent, x, GROUND + 6, w * 1.25, 20, C.black, { c = true, rr = 0.5, t = 0.8, z = z })
	facet(parent, x, GROUND - h + 6, half, roof:Lerp(C.line, 0.12), roof:Lerp(C.black, 0.25), z)
	box(parent, x - w / 2, GROUND - h, w, h + 6, wall, { to = wall:Lerp(C.rockDark, 0.18), z = z + 1 })
	for i = 0, 1 do
		local pane =
			box(parent, x - w * 0.36 + i * w * 0.42, GROUND - h * 0.74, w * 0.24, h * 0.32, C.glass, {
				to = HEX("#7FA9C4"),
				stroke = C.line,
				sw = 2,
				z = z + 2,
			})
		box(pane, w * 0.115, 0, 2, h * 0.32, C.line)
	end
	box(parent, x - w * 0.09, GROUND - h * 0.36, w * 0.18, h * 0.36 + 6, C.woodDark, { r = 2, z = z + 2 })
end
-- An Alpine hut with a balcony and flowers
local function hut(parent: Instance, x: number, z: number)
	house(parent, x, 200, 150, C.wood, HEX("#7A4B3A"), z)
	box(parent, x - 112, GROUND - 78, 224, 8, C.woodDark, { z = z + 3 })
	for i = 0, 10 do
		box(parent, x - 108 + i * 21, GROUND - 98, 5, 22, C.woodDark, { z = z + 3 })
		box(parent, x - 111 + i * 21, GROUND - 106, 14, 12, if i % 2 == 0 then UIKit.colors.red else C.line, {
			rr = 0.5,
			z = z + 4,
		})
	end
end

type Turbine = { blades: { Frame }, speed: number }
local function turbine(parent: Instance, x: number, height: number, z: number): Turbine
	box(parent, x - 6, GROUND - height, 12, height, C.line, { to = HEX("#C6D3DC"), dir = 0, z = z, r = 4 })
	local blades = {}
	for i = 1, 3 do
		-- the frame turns around its middle, only its upper half is painted
		local arm = box(parent, x - 5, GROUND - height - 120, 10, 240, C.line, { t = 1, z = z + 1 })
		box(arm, 0, 0, 10, 120, C.line, { rr = 0.5, to = HEX("#D5DFE6") })
		arm.Rotation = i * 120
		blades[i] = arm
	end
	box(parent, x, GROUND - height, 22, 22, C.silver, { c = true, rr = 0.5, z = z + 2 })
	return { blades = blades, speed = 60 + (x % 5) * 9 }
end

-- The red mark: a rounded square ring that is open at its upper right corner.
local function ringMark(parent: Instance, x: number, y: number, size: number, ground: Color3, z: number)
	local mark = box(parent, x, y, size, size, ground, { t = 1, z = z })
	mark:SetAttribute("Logo", true)
	box(mark, 0, 0, size, size, UIKit.colors.red, { rr = 0.39 })
	box(mark, size * 0.19, size * 0.19, size * 0.62, size * 0.62, ground, { rr = 0.32, z = 2 })
	box(mark, size * 0.7225, size * 0.006, size * 0.4, size * 0.233, ground, { rot = -45, z = 3 })
end

type Van = { car: Frame, body: Frame, head: Frame, wheels: { Frame }, beam: Frame }
-- Silver, small word on the front door, big mark on the rear side.
local function van(parent: Instance): Van
	local car = box(parent, CAR_X, 494, 490, 236, C.snow, { t = 1 })
	box(car, 240, 220, 500, 30, C.black, { c = true, rr = 0.5, t = 0.65 })
	local beam = box(car, 470, 60, 620, 190, C.lamp, { fade = { 0.35, 1 }, dir = 0, rr = 0.4, z = 1 })
	local body = box(car, 0, 0, 490, 236, C.snow, { t = 1, z = 2 })
	local paint = C.silver
	box(body, 30, -4, 250, 8, C.rockDark, { r = 3 }) -- roof rack
	for i = 0, 3 do
		box(body, 48 + i * 68, -2, 8, 14, C.rockDark)
	end
	box(body, 340, 25, 92, 120, paint, { rot = 30, r = 18, z = 2 })
	box(body, 0, 6, 378, 182, paint, { r = 24, z = 2 })
	box(body, 290, 88, 190, 100, paint, { r = 28, z = 2 })
	-- light on top, shade below
	box(body, 18, 11, 330, 5, C.line, { r = 3, z = 3 })
	box(body, 2, 128, 476, 50, C.silverDark, { fade = { 1, 0.35 }, r = 6, z = 3 })
	box(body, 0, 166, 480, 24, HEX("#4B545F"), { r = 10, to = HEX("#2B3139"), z = 4 })
	box(body, 334, 34, 74, 62, HEX("#8CC3DE"), { r = 12, to = C.glass, z = 4 })
	box(body, 380, 40, 32, 60, HEX("#A9D6E9"), { rot = 30, r = 8, z = 4 })
	-- the Lehrling looks out of the window
	local head = box(body, 350, 46, 38, 46, C.skin, { t = 1, z = 5 })
	box(head, 2, 5, 34, 40, C.skin, { rr = 0.5 })
	box(head, 0, 0, 37, 17, C.trunk, { rr = 0.45, z = 2 })
	box(head, 25, 21, 5, 7, C.tyre, { rr = 0.5, z = 2 })
	box(head, 21, 33, 11, 3, HEX("#B5654A"), { r = 2, z = 2 })
	box(body, 334, 92, 86, 10, paint, { z = 6 })
	ringMark(body, 34, 34, 104, paint, 5)
	local door = box(body, 292, 95, 132, 26, paint, { t = 1, z = 5 })
	word(door, TEXT.brand, 28, C.tyre, 1):SetAttribute("Logo", true)
	for _, x in { 170, 292 } do
		box(body, x, 24, 2, 142, HEX("#A4ADB7"), { z = 5 })
	end
	box(body, 268, 92, 18, 6, HEX("#77818C"), { r = 3, z = 5 })
	box(body, 412, 78, 12, 26, C.tyre, { r = 5, z = 7 }) -- mirror
	box(body, 456, 108, 22, 30, C.lamp, { r = 8, to = C.line, dir = 0, z = 5 })
	box(body, 0, 102, 9, 40, UIKit.colors.red, { r = 4, z = 5 })
	box(body, 444, 152, 40, 24, HEX("#3A424C"), { r = 9, z = 5 })
	local wheels = {}
	for i, x in { 92, 384 } do
		box(body, x, 176, 100, 100, HEX("#20252B"), { c = true, rr = 0.5, z = 5 })
		local wheel = box(car, x, 184, 82, 82, C.tyre, { c = true, rr = 0.5, z = 6 })
		box(wheel, 41, 41, 54, 54, HEX("#CBD2D9"), { c = true, rr = 0.5, to = HEX("#8A949F") })
		for k = 0, 2 do
			box(wheel, 41, 41, 8, 50, HEX("#3A424C"), { c = true, rot = k * 60, z = 2 })
		end
		box(wheel, 41, 41, 18, 18, HEX("#E6EAEE"), { c = true, rr = 0.5, z = 3 })
		wheels[i] = wheel
	end
	return { car = car, body = body, head = head, wheels = wheels, beam = beam }
end

type Scene = { update: (progress: number, seconds: number, moving: boolean) -> () }

local function draw(stage: Frame, home: boolean): Scene
	local alps, flat = layer(stage, 1), layer(stage, 1)
	local moves: { { frame: Frame, speed: number } } = {}
	-- A layer with its own speed. The second result turns the way out into the way home.
	local function deep(parent: Frame, z: number, speed: number): (Frame, (number) -> number)
		local frame = layer(parent, z)
		table.insert(moves, { frame = frame, speed = speed })
		return frame, function(x: number): number
			return if home then W + TRAVEL * speed - x else x
		end
	end

	-- the Alps: fresh morning
	box(alps, -W, -300, W * 3, GROUND + 300, C.skyAlps, { to = C.skyAlpsLow })
	UIKit.glow(alps, 1240, 170, 620, C.line, 0.65, 2)
	box(alps, 1240, 170, 104, 104, HEX("#FFF6D8"), { c = true, rr = 0.5, z = 3 })
	local high, hx = deep(alps, 4, 0.05)
	for i = 0, 5 do
		cloud(high, hx(120 + i * 330) - 110, 90 + i * 83 % 170, 0.8 + i % 3 * 0.25)
	end
	local far, fx = deep(alps, 5, 0.1)
	for i, tall in { 380, 470, 400, 520, 430, 480, 390, 450 } do
		mountain(far, fx(-120 + i * 260), tall, HEX("#A9C6DF"), HEX("#8DAFCC"), HEX("#D5E5F1"), i % 2 + 1)
	end
	box(alps, -W, GROUND - 330, W * 3, 330, C.skyAlpsLow, { fade = { 1, 0.35 }, z = 6 })
	local mid, mx = deep(alps, 7, 0.24)
	for i, tall in { 330, 480, 360, 540, 390, 450, 340 } do
		mountain(mid, mx(-160 + i * 380), tall, HEX("#8496AB"), HEX("#5A6C82"), HEX("#C3D4E4"), i % 2 + 1)
	end
	box(alps, -W, GROUND - 200, W * 3, 200, HEX("#CFE7D8"), { fade = { 1, 0.4 }, z = 8 })
	local wood, wx = deep(alps, 9, 0.5)
	for i = 0, 8 do
		box(
			wood,
			wx(i * 420),
			GROUND + 60,
			640,
			300,
			HEX("#8CCB74"),
			{ c = true, rr = 0.5, to = C.meadowDark }
		)
	end
	for i = 0, 46 do
		local x = i * 74 + i * 31 % 40
		fir(wood, wx(x), GROUND - 40 + i * 17 % 34, 0.62 + i * 7 % 5 * 0.09, 2 + i % 3)
	end

	-- the flat land: warm light, much sky
	box(flat, -W, -300, W * 3, GROUND + 300, C.skyFlat, { to = C.skyFlatLow })
	UIKit.glow(flat, 330, 330, 900, HEX("#FFE9A8"), 0.75, 2)
	box(flat, 330, 330, 124, 124, HEX("#FFF3C9"), { c = true, rr = 0.5, z = 3 })
	local wide, cx = deep(flat, 4, 0.06)
	for i = 0, 6 do
		cloud(wide, cx(200 + i * 330) - 110, 60 + i * 97 % 230, 0.7 + i % 3 * 0.3)
	end
	local plain, px = deep(flat, 5, 0.16)
	for i = 0, 9 do
		box(
			plain,
			px(300 + i * 280),
			GROUND + 30,
			520,
			150 + i % 3 * 36,
			HEX("#A9C9B4"),
			{ c = true, rr = 0.5 }
		)
	end
	local turbines: { Turbine } = {}
	local mills, tx = deep(flat, 6, 0.3)
	for i = 0, 9 do
		table.insert(turbines, turbine(mills, tx(1000 + i * 290), 230 + i % 3 * 80, 1 + i % 3))
	end
	local crops, qx = deep(flat, 7, 0.55)
	for i = 0, 11 do
		local color = if i % 3 == 0 then C.field elseif i % 3 == 1 then C.fieldGreen else HEX("#8DBF68")
		box(crops, qx(1500 + i * 330), GROUND + 20, 560, 110, color, { c = true, rr = 0.5, z = 1 + i % 3 })
		for k = 0, 3 do
			box(crops, qx(1400 + i * 330 + k * 46), GROUND - 34 + k * 5, 44, 40, C.treeDark, {
				c = true,
				rr = 0.5,
				to = C.tree,
				t = 0.15,
			})
		end
	end

	-- near: the roadside
	local ground = box(stage, -W, GROUND, W * 3, H, C.meadow, { to = C.meadowDark, z = 2 })
	local near, nx = deep(stage, 3, 1)
	local function patch(from: number, to: number, color: Color3)
		box(
			near,
			math.min(nx(from), nx(to)),
			GROUND,
			to - from,
			70,
			color,
			{ to = color:Lerp(C.meadowDark, 0.35) }
		)
	end
	patch(4900, 5700, C.field)
	patch(5700, 6300, C.fieldGreen)
	patch(6300, 7100, C.field)
	for i, x in { 60, 210, 330, 1010, 1130, 1290, 1420, 2010, 2140, 2330, 2480 } do
		fir(near, nx(x), GROUND + 8, 1.3 + i % 3 * 0.3, 2)
	end
	hut(near, nx(680), 2)
	hut(near, nx(1740), 2)
	for i, x in { 5080, 5720, 6240, 6420, 7130 } do
		tree(near, nx(x), 1 + i % 3 * 0.18, 2)
	end
	for i = 0, 5 do -- straw bales
		local x = nx(5830 + i * 62 + i // 3 * 640)
		box(near, x, GROUND - 14, 56, 56, HEX("#E9CF7C"), { c = true, rr = 0.5, to = HEX("#B08F3C"), z = 3 })
		box(near, x, GROUND - 14, 30, 30, HEX("#B08F3C"), { c = true, rr = 0.5, t = 0.5, z = 4 })
	end
	-- Musterstadt
	local paints = { C.wall, HEX("#F2D9A6"), HEX("#D9E4EA"), HEX("#F0C9B5") }
	for i, x in { 7560, 7700, 8210, 8350 } do
		house(
			near,
			nx(x),
			124,
			130 + i % 2 * 50,
			paints[i],
			if i % 2 == 0 then HEX("#8C3B2E") else HEX("#B5533C"),
			3
		)
	end
	local office = box(
		near,
		nx(7950) - 150,
		GROUND - 230,
		300,
		236,
		HEX("#3A4552"),
		{ r = 6, to = HEX("#222A33"), z = 5 }
	)
	box(office, 0, 14, 300, 8, UIKit.colors.red)
	for i = 0, 11 do
		box(
			office,
			18 + i % 4 * 68,
			42 + i // 4 * 58,
			58,
			42,
			HEX("#BFE6F5"),
			{ r = 3, to = HEX("#5C8CA6"), dir = 60 }
		)
	end
	box(near, nx(7950) + 90, GROUND - 350, 6, 124, C.silverDark, { z = 4 })
	for i = 0, 2 do
		box(near, nx(7950) + 93, GROUND - 330 + i * 26, 50 - i * 8, 4, C.silverDark, { c = true, z = 4 })
	end

	-- the tunnel: a cut through the mountain, with lamps
	local left = math.min(nx(TUNNEL_FROM), nx(TUNNEL_TO))
	local long = TUNNEL_TO - TUNNEL_FROM
	for side = 0, 1 do
		box(near, left + (if side == 0 then 260 else long - 260), 240, 440, 1500, C.rock, {
			c = true,
			rot = if side == 0 then 12 else -12,
			r = 30,
			to = C.rockDark,
			z = 7,
		})
	end
	box(near, left + 230, -300, long - 460, 1100, C.rock, { to = C.rockDark, z = 8 })
	for i = 0, 15 do -- layers of stone
		box(
			near,
			left + 290 + i * 108,
			20 + i * 131 % 310,
			190 + i % 3 * 60,
			16 + i % 4 * 8,
			if i % 2 == 0 then HEX("#7F93A8") else HEX("#3E4957"),
			{
				c = true,
				rot = -14 + i % 3 * 6,
				r = 8,
				t = 0.55,
				z = 9,
			}
		)
	end
	box(near, left, 384, long, 400, HEX("#14181D"), { to = HEX("#333B45"), z = 10 })
	box(near, left, 384, long, 10, C.rockDeep, { z = 12 })
	box(near, left, 580, long, 90, HEX("#59636F"), { to = HEX("#3B434D"), z = 11 })
	box(near, left, 576, long, 5, HEX("#8792A0"), { z = 12 })
	for i = 0, 10 do
		local x = left + 60 + i * 200
		box(near, x - 60, 420, 200, 300, C.lamp, { fade = { 0.55, 1 }, r = 40, z = 12 })
		box(near, x, 410, 80, 12, HEX("#FFF4D2"), { r = 6, z = 13 })
		box(near, x + 98, 596, 12, 26, C.signYellow, { r = 3, z = 13 })
	end
	for _, x in { left - 34, left + long - 26 } do -- portals
		box(near, x, 346, 60, 440, HEX("#C3CBD4"), { r = 12, to = HEX("#7E8996"), z = 14 })
		for k = 0, 6 do
			box(near, x, 392 + k * 46, 60, 3, HEX("#6B7683"), { t = 0.4, z = 15 })
		end
	end
	local function sign(x: number, text: string, color: Color3, ink: Color3, width: number)
		local centre = nx(x)
		for _, side in { -1, 1 } do
			box(
				near,
				centre + side * (width / 2 - 34) - 6,
				430,
				12,
				240,
				HEX("#AEB8C2"),
				{ to = HEX("#76818D"), z = 6 }
			)
		end
		local plate = box(near, centre - width / 2, 340, width, 112, color, { r = 14, z = 7 })
		box(plate, 6, 6, width - 12, 100, color, { r = 10, stroke = ink, sw = 3 })
		word(plate, text, 52, ink, 2)
	end
	sign(5400, TEXT.border, C.signBlue, C.line, 360)
	sign(7330, TEXT.town, C.signYellow, C.tyre, 360)

	-- road, guard rail, moving dashes
	local rail = layer(alps, 3)
	rail.Parent = stage
	rail.ZIndex = 4
	for i = -2, 14 do
		box(rail, i * 160, 676, 10, 40, HEX("#8D98A4"))
	end
	box(rail, -400, 674, W + 800, 14, HEX("#E3E8EC"), { to = HEX("#96A1AD"), r = 4, z = 2 })
	box(stage, -W, 700, W * 3, 142, HEX("#5B626C"), { to = HEX("#3A4048"), z = 5 })
	box(stage, -W, 708, W * 3, 5, C.line, { t = 0.25, z = 6 })
	box(stage, -W, 828, W * 3, 6, C.line, { t = 0.15, z = 6 })
	local dashes = layer(stage, 7)
	for i = -4, 16 do
		box(dashes, i * 160, 764, 90, 8, C.line, { r = 2 })
	end
	local verge = box(stage, -W, 842, W * 3, H, HEX("#5FAF57"), { to = HEX("#2F6E43"), dir = 90, z = 8 })
	local lit = van(layer(stage, 9))

	-- darkness lies over everything, only the beam and the flash of daylight shine through
	local dark = box(stage, -W, -H, W * 3, H * 3, HEX("#05080C"), { t = 1, z = 10 })
	local front, gx = deep(stage, 11, 1.7)
	for i = 0, 40 do
		local x = i * 330 + i * 71 % 160
		local at = x - 700
		-- nothing grows inside the tunnel
		if at < TUNNEL_FROM * 1.7 - 900 or at > TUNNEL_TO * 1.7 - 700 then
			for k = 0, 2 do
				box(front, gx(x + k * 62), 905 - k % 2 * 14, 130, 96 + i % 3 * 18, HEX("#245C3A"), {
					c = true,
					rr = 0.5,
					to = HEX("#123322"),
				})
			end
		end
	end
	local streaks = layer(stage, 12)
	for i = 0, 7 do
		box(
			streaks,
			i * 410 + i * 97 % 200,
			120 + i * 173 % 560,
			200,
			3,
			C.line,
			{ fade = { 0.55, 1 }, dir = 0, r = 2 }
		)
	end
	local flash = box(stage, -W, -H, W * 3, H * 3, HEX("#FFFBEF"), { t = 1, z = 13 })

	return {
		update = function(progress, seconds, moving)
			local camera = progress * TRAVEL
			local road = if home then TRAVEL - camera else camera
			local inAlps = road < SWAP
			alps.Visible = inAlps
			rail.Visible = inAlps
			flat.Visible = not inAlps
			ground.BackgroundColor3 = if inAlps then C.line else HEX("#FFF1C4")
			verge.BackgroundColor3 = ground.BackgroundColor3
			for _, item in moves do
				item.frame.Position = UDim2.fromOffset(-camera * item.speed, 0)
			end
			dashes.Position = UDim2.fromOffset(-camera % 160, 0)
			rail.Position = dashes.Position

			-- how deep the van is in the tunnel, 0 to 1
			local at = camera + CAR_X + 240
			local inside = math.clamp(math.min(at - left, left + long - at) / 260, 0, 1)
			dark.BackgroundTransparency = 1 - inside * 0.42
			lit.beam.Visible = inside > 0
			lit.beam.BackgroundTransparency = 1 - inside
			local out = at - (left + long)
			flash.BackgroundTransparency = if moving
					and out > -160
					and out < 520
				then 1 - 0.75 * (if out < 0 then 1 + out / 160 else 1 - out / 520)
				else 1

			streaks.Visible = moving
			if moving then
				streaks.Position = UDim2.fromOffset(W - (seconds * 2600) % (W + 3300), 0)
				local bounce = math.sin(seconds * 11) * 2 + math.sin(seconds * 5.3) * 2
				lit.body.Position = UDim2.fromOffset(0, bounce)
				lit.body.Rotation = math.sin(seconds * 6.1) * 0.35
				lit.head.Position = UDim2.fromOffset(350, 46 + math.sin(seconds * 8) * 2)
				for _, wheel in lit.wheels do
					wheel.Rotation = (seconds * 1000) % 360
				end
				for _, item in turbines do
					for i, blade in item.blades do
						blade.Rotation = i * 120 + seconds * item.speed
					end
				end
			end
		end,
	}
end

local function run(
	gui: ScreenGui,
	root: Frame,
	kind: string,
	onCovered: () -> (),
	ready: () -> boolean,
	timeout: number
)
	local reduced = UIKit.reducedMotion()
	local home = kind == "home"
	local captions: { string } = if home then TEXT.home else Text.cutscene
	local seconds = TripLogic.RIDE_SECONDS[kind] or 8

	-- also swallows clicks on the world
	local cover = UIKit.dim(gui)
	cover.Parent = root
	cover.BackgroundTransparency = 1
	UIKit.tween(cover, 0.3, { BackgroundTransparency = 0 })
	task.wait(if reduced then 0 else 0.32)
	cover.BackgroundTransparency = 0
	onCovered()

	local stage = box(root, 0, 0, W, H, C.skyAlps)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	local zoom = Instance.new("UIScale")
	zoom.Parent = stage
	local scene = draw(stage, home)

	local plate = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(720, 104),
		ZIndex = 3,
		radius = 24,
		shade = 0.8,
		shadow = 24,
		stroke = C.line,
		strokeAlpha = 0.85,
		Parent = root,
	})
	local line = UIKit.label({
		Position = UDim2.fromOffset(24, 10),
		Size = UDim2.new(1, -48, 0, 44),
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = plate,
	})
	-- the way on a line, from town to town
	for i, name in if home then { TEXT.town, TEXT.from } else { TEXT.from, TEXT.town } do
		UIKit.label({
			Position = UDim2.fromOffset(if i == 1 then 24 else 556, 62),
			Size = UDim2.fromOffset(140, 26),
			Text = name,
			TextColor3 = UIKit.colors.muted,
			TextSize = 20,
			TextWrapped = false,
			TextXAlignment = if i == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
			Parent = plate,
		})
	end
	local track = box(plate, 172, 73, 376, 6, UIKit.colors.raised, { r = 3, z = 2 })
	local done = box(track, 0, 0, 0, 6, UIKit.colors.red, { r = 3 })
	local dot =
		box(track, 0, 3, 18, 18, C.line, { c = true, rr = 0.5, stroke = UIKit.colors.red, sw = 4, z = 2 })

	local skipped = false
	local function skip()
		skipped = true
	end
	UIKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 24),
		Size = UDim2.fromOffset(152, 48),
		Text = TEXT.skip,
		TextSize = 20,
		ZIndex = 4,
		kind = "ghost",
		key = "Q",
		shadow = 12,
		Parent = root,
	}, skip)
	stopKeys = UIKit.onEscape(skip)
	Bus.fire("Sound", "van")

	local elapsed, shown = 0, 0
	while elapsed < seconds and not skipped do
		-- a little larger than the free area, so the strip of the Roblox bar is covered too
		local free = root.AbsoluteSize / UIKit.scaleOf(gui)
		zoom.Scale = math.max((free.X + 40) / W, (free.Y + 120) / H, 0.1)
		stage.Position = UDim2.new(0.5, 0, 0.5, -LIFT * zoom.Scale)
		local now = TripLogic.ride(elapsed, seconds, #captions, reduced)
		scene.update(now.progress, elapsed, not reduced)
		done.Size = UDim2.new(now.progress, 0, 1, 0)
		dot.Position = UDim2.new(now.progress, 0, 0, 3)
		if now.caption ~= shown then
			shown = now.caption
			line.Text = captions[shown]
			if not reduced then
				line.TextTransparency = 1
				UIKit.tween(line, 0.3, { TextTransparency = 0 })
			end
		end
		elapsed += RunService.RenderStepped:Wait()
	end
	local waited = 0
	while not ready() and waited < timeout do
		waited += task.wait()
	end
	task.wait(0.1) -- the character has arrived before the picture goes
	if not reduced then
		-- the picture goes dark, then the world comes up
		cover.ZIndex = 50
		cover.BackgroundTransparency = 1
		UIKit.tween(cover, 0.2, { BackgroundTransparency = 0 })
		task.wait(0.22)
		for _, child in root:GetChildren() do
			if child ~= cover then
				child:Destroy()
			end
		end
		UIKit.tween(cover, 0.25, { BackgroundTransparency = 1 })
		task.wait(0.27)
	end
end

function Cutscene.play(kind: string, onCovered: () -> (), ready: () -> boolean, timeout: number)
	local gui = screen or UIKit.screen("Cutscene", 70)
	screen = gui
	local root = Instance.new("Frame")
	root.Name = "Ride"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui
	local ok, problem = pcall(run, gui, root, kind, onCovered, ready, timeout)
	if stopKeys then
		stopKeys()
		stopKeys = nil
	end
	root:Destroy()
	if not ok then
		error(problem, 0)
	end
end

return Cutscene
