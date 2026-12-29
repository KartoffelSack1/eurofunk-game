--!strict
--[[
The drive between St. Johann and Musterstadt, a layered 2D picture made only of Frames.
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
	border = "Deutschland",
	town = "Musterstadt",
	home = { "Goodbye, flat country.", "The Alps are back. So is the Feierabend." },
}
local HEX = Color3.fromHex
local C = {
	skyAlps = HEX("#7CC4EE"),
	skyFlat = HEX("#BFE3F0"),
	rockFar = HEX("#8FA5BC"),
	rock = HEX("#6B7F95"),
	rockDark = HEX("#4A5766"),
	snow = HEX("#F5F8FB"),
	meadow = HEX("#6DBB63"),
	field = HEX("#D9C65A"),
	fieldGreen = HEX("#8CC56A"),
	road = HEX("#4A4F57"),
	line = HEX("#F5F6F8"),
	tunnel = HEX("#23272C"),
	lamp = HEX("#FFD98A"),
	tree = HEX("#2F7D4F"),
	trunk = HEX("#6B4A2F"),
	wood = HEX("#9A6B43"),
	glass = HEX("#BFE3F0"),
	tyre = HEX("#1A1D21"),
	silver = HEX("#C6CBD1"),
	silverDark = HEX("#9BA2AB"),
	signBlue = HEX("#1F5FBF"),
	signYellow = HEX("#FFD23F"),
	skin = HEX("#F2C29B"),
}
local W, H = 1600, 900 -- size of the drawing
local GROUND = 660
local ROAD_LENGTH = 6400 -- the near layer; the far layer moves slower

local Cutscene = {}
local screen: ScreenGui? = nil

local function box(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	z: number
): Frame
	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(w, h)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	frame.Parent = parent
	return frame
end
local function round(frame: Frame, scale: number): Frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(scale, 0)
	corner.Parent = frame
	return frame
end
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
	local frame = box(parent, 0, 0, W, H, C.snow, z)
	frame.BackgroundTransparency = 1
	return frame
end

-- A mountain is a square standing on its corner; the ground hides the lower half.
local function mountain(parent: Instance, x: number, height: number, color: Color3, z: number)
	local side = height * math.sqrt(2)
	local body = box(parent, x - side / 2, GROUND - side / 2, side, side, color, z)
	body.Rotation = 45
	local cap = height * 0.26
	local capSide = cap * math.sqrt(2)
	local snow =
		box(parent, x - capSide / 2, GROUND - height + cap - capSide / 2, capSide, capSide, C.snow, z)
	snow.Rotation = 45
end
local function tree(parent: Instance, x: number, z: number)
	box(parent, x - 7, GROUND - 40, 14, 44, C.trunk, z)
	round(box(parent, x - 34, GROUND - 130, 68, 100, C.tree, z), 0.5)
end
local function hut(parent: Instance, x: number, z: number)
	local roof = box(parent, x - 62, GROUND - 142, 124, 124, C.rockDark, z)
	roof.Rotation = 45
	box(parent, x - 78, GROUND - 78, 156, 82, C.wood, z)
	box(parent, x - 48, GROUND - 58, 32, 32, C.lamp, z)
	box(parent, x + 18, GROUND - 52, 34, 56, C.trunk, z)
end

type Turbine = { blades: { Frame }, speed: number }
local function turbine(parent: Instance, x: number, height: number, z: number): Turbine
	box(parent, x - 6, GROUND - height, 12, height, C.snow, z)
	local blades = {}
	for i = 1, 3 do
		-- the frame turns around its middle, only its upper half is painted
		local arm = box(parent, x - 5, GROUND - height - 120, 10, 240, C.snow, z)
		arm.BackgroundTransparency = 1
		round(box(arm, 0, 0, 10, 120, C.snow, z), 0.5)
		arm.Rotation = i * 120
		blades[i] = arm
	end
	round(box(parent, x - 11, GROUND - height - 11, 22, 22, C.rock, z), 1)
	return { blades = blades, speed = 60 + (x % 5) * 9 }
end

-- The red mark: a rounded square ring that is open at its upper right corner.
local function ringMark(parent: Instance, x: number, y: number, size: number, ground: Color3, z: number)
	local mark = box(parent, x, y, size, size, ground, z)
	mark.BackgroundTransparency = 1
	mark:SetAttribute("Logo", true)
	round(box(mark, 0, 0, size, size, UIKit.colors.red, 1), 0.39)
	round(box(mark, size * 0.19, size * 0.19, size * 0.62, size * 0.62, ground, 2), 0.32)
	local gap = box(mark, size * 0.7225, size * 0.006, size * 0.4, size * 0.233, ground, 3)
	gap.Rotation = -45
end

-- Silver, small word on the front door, big mark on the rear side.
local function van(parent: Instance): (Frame, { Frame })
	local car = box(parent, 520, 505, 470, 220, C.snow, 1)
	car.BackgroundTransparency = 1
	round(box(car, 18, 196, 440, 24, C.tyre, 1), 1).BackgroundTransparency = 0.7 -- shadow
	round(box(car, 0, 10, 370, 170, C.silver, 2), 0.1)
	round(box(car, 300, 74, 166, 106, C.silver, 2), 0.2)
	local slope = box(car, 320, 32, 86, 90, C.silver, 2)
	slope.Rotation = 32
	round(box(car, 312, 40, 74, 56, C.glass, 3), 0.15)
	-- the Lehrling looks out of the window
	round(box(car, 336, 50, 34, 38, C.skin, 4), 0.5)
	round(box(car, 334, 46, 38, 15, C.trunk, 5), 0.4)
	round(box(car, 356, 66, 5, 6, C.tyre, 5), 1)
	box(car, 8, 164, 450, 12, C.silverDark, 3)
	ringMark(car, 26, 26, 116, C.silver, 4)
	local door = box(car, 304, 100, 138, 34, C.silver, 4)
	door.BackgroundTransparency = 1
	word(door, TEXT.brand, 28, C.tyre, 5):SetAttribute("Logo", true)
	box(car, 298, 34, 3, 136, C.rockFar, 4)
	round(box(car, 448, 100, 16, 22, C.lamp, 5), 0.3)
	round(box(car, 0, 100, 10, 24, UIKit.colors.redDark, 5), 0.3)
	local wheels = {}
	for i, x in { 62, 336 } do
		local wheel = round(box(car, x, 144, 74, 74, C.tyre, 5), 1)
		round(box(wheel, 19, 19, 36, 36, C.rockFar, 6), 1)
		box(wheel, 34, 19, 6, 36, C.tyre, 7)
		box(wheel, 19, 34, 36, 6, C.tyre, 7)
		wheels[i] = wheel
	end
	return car, wheels
end

type Scene = { update: (progress: number, seconds: number, moving: boolean) -> () }

local function draw(stage: Frame, home: boolean): Scene
	local sky = box(stage, -W, -H, W * 3, H * 3, C.skyAlps, 1)
	round(box(stage, 1240, 90, 120, 120, C.lamp, 2), 1)
	local far, near = layer(stage, 3), layer(stage, 5)
	box(stage, -W, GROUND, W * 3, H, C.meadow, 4)

	local nearTravel = ROAD_LENGTH - W
	local farTravel = nearTravel * 0.35
	local farLength = farTravel + W
	-- the way home is the same road drawn from the other end
	local function nx(x: number): number
		return if home then ROAD_LENGTH - x else x
	end
	local function fx(x: number): number
		return if home then farLength - x else x
	end

	for i, item in { { -150, 420 }, { 220, 560 }, { 560, 440 }, { 900, 600 }, { 1240, 400 }, { 1500, 260 } } do
		mountain(
			far,
			fx(item[1]),
			item[2],
			if i % 2 == 0 then C.rock else C.rockFar,
			if i % 2 == 0 then 2 else 1
		)
	end
	local turbines: { Turbine } = {}
	for i, x in { 2050, 2380, 2650, 2940, 3200 } do
		table.insert(turbines, turbine(far, fx(x), 200 + (i % 2) * 70, 1))
	end

	-- near: ground patches, Alps, tunnel, border, fields, town
	local function patch(from: number, to: number, color: Color3)
		box(near, math.min(nx(from), nx(to)), GROUND, to - from, 70, color, 1)
	end
	patch(3500, 4300, C.field)
	patch(4300, 5000, C.fieldGreen)
	patch(5000, 5700, C.field)
	for _, x in { 120, 330, 980, 1240, 3300, 6150 } do
		tree(near, nx(x), 2)
	end
	hut(near, nx(660), 2)
	-- tunnel: rock, dark tube with lamps, two bright portals
	local tubeLeft = math.min(nx(1750), nx(2750))
	round(box(near, tubeLeft - 60, 60, 1120, 700, C.rockDark, 3), 0.16)
	box(near, tubeLeft, 380, 1000, 400, C.tunnel, 4)
	for i = 0, 6 do
		round(box(near, tubeLeft + 60 + i * 140, 420, 60, 12, C.lamp, 5), 1)
	end
	for _, x in { tubeLeft - 26, tubeLeft + 1000 - 14 } do
		round(box(near, x, 350, 40, 430, C.rockFar, 6), 0.2)
	end
	local function sign(x: number, text: string, color: Color3, ink: Color3, width: number)
		local centre = nx(x)
		box(near, centre - width / 2 + 20, 440, 12, 230, C.rockFar, 2)
		box(near, centre + width / 2 - 32, 440, 12, 230, C.rockFar, 2)
		local plate = round(box(near, centre - width / 2, 350, width, 110, color, 3), 0.12)
		word(plate, text, 48, ink, 4)
	end
	sign(3080, TEXT.border, C.signBlue, C.line, 340)
	sign(5650, TEXT.town, C.signYellow, C.tyre, 340)

	-- road with moving dashes
	box(stage, -W, 716, W * 3, 120, C.road, 6)
	local dashes = layer(stage, 7)
	for i = -12, 24 do
		box(dashes, i * 160, 770, 90, 10, C.line, 1)
	end
	local grass = box(stage, -W, 830, W * 3, H, C.meadow, 8)

	local carLayer = layer(stage, 9)
	local car, wheels = van(carLayer)

	return {
		update = function(progress, seconds, moving)
			local flat = math.clamp(((if home then 1 - progress else progress) - 0.45) / 0.12, 0, 1)
			sky.BackgroundColor3 = C.skyAlps:Lerp(C.skyFlat, flat)
			grass.BackgroundColor3 = C.meadow:Lerp(C.fieldGreen, flat)
			near.Position = UDim2.fromOffset(-progress * nearTravel, 0)
			far.Position = UDim2.fromOffset(-progress * farTravel, 0)
			dashes.Position = UDim2.fromOffset(-(progress * nearTravel) % 160, 0)
			if moving then
				car.Position = UDim2.fromOffset(520, 505 + math.sin(seconds * 9) * 3)
				for _, wheel in wheels do
					wheel.Rotation = (seconds * 620) % 360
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

	local stage = box(root, 0, 0, W, H, C.skyAlps, 1)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	local zoom = Instance.new("UIScale")
	zoom.Parent = stage
	local scene = draw(stage, home)

	local plate = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(420, 58),
		ZIndex = 3,
		Parent = root,
	})
	local line = UIKit.label({
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = plate,
	})
	local skipped = false
	UIKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(110, UIKit.sizes.touch),
		Text = TEXT.skip,
		ZIndex = 4,
		kind = "ghost",
		Parent = root,
	}, function()
		skipped = true
	end)
	Bus.fire("Sound", "van")

	local elapsed, shown = 0, 0
	while elapsed < seconds and not skipped do
		-- a little larger than the free area, so the strips beside a notch are covered too
		local free = root.AbsoluteSize / UIKit.scaleOf(gui)
		zoom.Scale = math.max((free.X + 200) / W, (free.Y + 120) / H, 0.1)
		local now = TripLogic.ride(elapsed, seconds, #captions, reduced)
		scene.update(now.progress, elapsed, not reduced)
		if now.caption ~= shown then
			shown = now.caption
			line.Text = captions[shown]
		end
		elapsed += RunService.RenderStepped:Wait()
	end
	local waited = 0
	while not ready() and waited < timeout do
		waited += task.wait()
	end
	task.wait(0.1) -- the character has arrived before the picture goes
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
	root:Destroy()
	if not ok then
		error(problem, 0)
	end
end

return Cutscene
