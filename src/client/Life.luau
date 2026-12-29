--!strict
-- Small signs of life in the rooms: blinking LEDs, screens, steam over the coffee, plants, dust in the light.
-- Everything runs in one loop, only close to the camera, and stands still with reduced motion.
--   LedBlink   parts with this name blink; attribute `Rate` = blinks per second (default 1)
local RunService = game:GetService("RunService")

local Bus = require(script.Parent:WaitForChild("Bus"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

local NEAR = 60 -- studs from the camera
local PLANTS_NEAR = 45
local SEARCH_SECONDS = 0.5 -- how often the list of near things is made
local PLANT_STEP, SCREEN_STEP = 1 / 30, 1 / 12
local SWAY = math.rad(0.9)
local LED_OFF = 0.18 -- share of the colour that is left while an LED is off
local SCREENS: { [string]: boolean } = {
	Screen = true,
	InfoScreen = true,
	TrainingScreen = true,
	LaptopScreen = true,
	VideoWall = true,
	TesterScreen = true,
}
local DUSTY: { [string]: boolean } = { Lobby = true, Office = true, Kitchen = true, ControlRoom = true }
local DUST_BOX = Vector3.new(30, 9, 30)

type Led = { part: BasePart, on: Color3, off: Color3, rate: number, phase: number, lit: boolean }
type Screen = { part: BasePart, guis: { SurfaceGui }, brightness: { number }, phase: number }
type Leaf = { part: BasePart, at: CFrame } -- relative to the pivot of the plant
type Plant = { pivot: CFrame, leaves: { Leaf }, phase: number }

local Life = {}
local started = false

local leds: { Led } = {}
local screens: { Screen } = {}
local plants: { Plant } = {}
local steams: { { emitter: ParticleEmitter, at: Vector3 } } = {}
local nearLeds: { Led } = {}
local nearScreens: { Screen } = {}
local nearPlants: { Plant } = {}
local dustBox: Part? = nil
local dust: ParticleEmitter? = nil
local area = ""

local function newSteam(owner: BasePart, position: Vector3)
	local spot = Instance.new("Attachment")
	spot.Name = "Steam"
	spot.Parent = owner
	spot.WorldPosition = position
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Rate = 3
	emitter.Lifetime = NumberRange.new(1.2, 2)
	emitter.Speed = NumberRange.new(0.35, 0.6)
	emitter.SpreadAngle = Vector2.new(8, 8)
	emitter.RotSpeed = NumberRange.new(-25, 25)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.08),
		NumberSequenceKeypoint.new(1, 0.45),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.78),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Enabled = false
	emitter.Parent = spot
	table.insert(steams, { emitter = emitter, at = position })
end

local function newDust()
	local box = Instance.new("Part")
	box.Name = "Dust"
	box.Size = DUST_BOX
	box.Transparency = 1
	box.Anchored = true
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	box.CastShadow = false
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Rate = 9
	emitter.Lifetime = NumberRange.new(6, 10)
	emitter.Speed = NumberRange.new(0.05, 0.2)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.05)
	emitter.LightInfluence = 1 -- so the motes only shine where the sun comes in
	emitter.LightEmission = 0.3
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(0.7, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Enabled = false
	emitter.Parent = box
	box.Parent = workspace
	dustBox, dust = box, emitter
end

local function addLed(part: BasePart)
	local rate = part:GetAttribute("Rate")
	table.insert(leds, {
		part = part,
		on = part.Color,
		off = Color3.new(part.Color.R * LED_OFF, part.Color.G * LED_OFF, part.Color.B * LED_OFF),
		rate = if type(rate) == "number" and rate > 0 then math.min(rate, 6) else 1,
		phase = math.random(),
		lit = true,
	})
end

local function addScreen(part: BasePart)
	local screen: Screen = { part = part, guis = {}, brightness = {}, phase = math.random() * 40 }
	for _, gui in part:GetChildren() do
		if gui:IsA("SurfaceGui") then
			table.insert(screen.guis, gui)
			table.insert(screen.brightness, gui.Brightness)
		end
	end
	if #screen.guis > 0 then
		table.insert(screens, screen)
	end
end

local function isGreen(color: Color3): boolean
	return color.G > color.R and color.G > color.B * 1.15
end

local function addPlant(model: Model)
	local box, size = model:GetBoundingBox()
	-- the plant bends at the rim of its pot
	local pivot = CFrame.new(box.Position - Vector3.new(0, size.Y * 0.25, 0))
	local plant: Plant = { pivot = pivot, leaves = {}, phase = math.random() * 6 }
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not part.CanCollide and isGreen(part.Color) then
			table.insert(plant.leaves, { part = part, at = pivot:ToObjectSpace(part.CFrame) })
		end
	end
	if #plant.leaves > 0 then
		table.insert(plants, plant)
	end
end

local function addCoffee(inst: Instance)
	if inst:IsA("Model") then
		local mug = inst:FindFirstChild("Mug")
		local owner = inst:FindFirstChildWhichIsA("BasePart", true)
		if owner then
			local box, size = (if mug and mug:IsA("Model") then mug else inst):GetBoundingBox()
			newSteam(owner, box.Position + Vector3.new(0, size.Y / 2, 0))
		end
	elseif inst:IsA("BasePart") then
		newSteam(inst, inst.Position + Vector3.new(0, inst.Size.Y / 2, 0))
	end
end

local function collect(map: Instance)
	for _, inst in map:GetDescendants() do
		if inst.Name == "CoffeeMachine" then
			addCoffee(inst)
		elseif inst:IsA("BasePart") then
			if inst.Name == "LedBlink" then
				addLed(inst)
			elseif SCREENS[inst.Name] then
				addScreen(inst)
			end
		elseif inst:IsA("Model") and inst.Name == "Plant" then
			addPlant(inst)
		end
	end
end

local function light(led: Led, on: boolean)
	if led.lit ~= on then
		led.lit = on
		led.part.Color = if on then led.on else led.off
	end
end

local function rest(plant: Plant)
	for _, leaf in plant.leaves do
		leaf.part.CFrame = plant.pivot * leaf.at
	end
end

local function restScreen(screen: Screen)
	for index, gui in screen.guis do
		gui.Brightness = screen.brightness[index]
	end
end

-- Things that leave the list go back to how the map made them.
local function search(eye: Vector3, calm: boolean)
	local function close(position: Vector3, limit: number): boolean
		return not calm and (position - eye).Magnitude < limit
	end
	for _, led in nearLeds do
		if not close(led.part.Position, NEAR) then
			light(led, true)
		end
	end
	for _, screen in nearScreens do
		if not close(screen.part.Position, NEAR) then
			restScreen(screen)
		end
	end
	for _, plant in nearPlants do
		if not close(plant.pivot.Position, PLANTS_NEAR) then
			rest(plant)
		end
	end
	table.clear(nearLeds)
	table.clear(nearScreens)
	table.clear(nearPlants)
	for _, led in leds do
		if close(led.part.Position, NEAR) then
			table.insert(nearLeds, led)
		end
	end
	for _, screen in screens do
		if close(screen.part.Position, NEAR) then
			table.insert(nearScreens, screen)
		end
	end
	for _, plant in plants do
		if close(plant.pivot.Position, PLANTS_NEAR) then
			table.insert(nearPlants, plant)
		end
	end
	for _, steam in steams do
		steam.emitter.Enabled = close(steam.at, NEAR)
	end
	if dust and dustBox then
		dust.Enabled = not calm and DUSTY[area] == true
		dustBox.CFrame = CFrame.new(eye)
	end
end

local sinceSearch, sincePlants, sinceScreens = math.huge, 0, 0

local function step(delta: number)
	local camera = workspace.CurrentCamera
	if camera == nil then
		return
	end
	local clock = os.clock()
	sinceSearch += delta
	if sinceSearch >= SEARCH_SECONDS then
		sinceSearch = 0
		search(camera.CFrame.Position, UIKit.reducedMotion())
	end
	for _, led in nearLeds do
		light(led, (clock * led.rate + led.phase) % 1 < 0.55)
	end
	sinceScreens += delta
	if sinceScreens >= SCREEN_STEP then
		sinceScreens = 0
		for _, screen in nearScreens do
			-- slow drift and a tiny shiver, never a flash
			local t = clock + screen.phase
			local factor = 1 + 0.025 * math.sin(t * 1.3) + 0.015 * math.sin(t * 17)
			for index, gui in screen.guis do
				gui.Brightness = screen.brightness[index] * factor
			end
		end
	end
	sincePlants += delta
	if sincePlants >= PLANT_STEP then
		sincePlants = 0
		for _, plant in nearPlants do
			local t = clock + plant.phase
			local bend = plant.pivot
				* CFrame.Angles(
					SWAY * (math.sin(t * 0.9) + 0.4 * math.sin(t * 2.3)),
					0,
					SWAY * math.sin(t * 0.7 + 1)
				)
			for _, leaf in plant.leaves do
				leaf.part.CFrame = bend * leaf.at
			end
		end
	end
end

function Life.start()
	if started then
		return
	end
	started = true
	Bus.on("Ambience", function(id)
		area = if type(id) == "string" then id else ""
	end)
	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		local map = workspace:WaitForChild("Map", 10)
		if map == nil then
			return
		end
		collect(map)
		newDust()
		RunService.RenderStepped:Connect(step)
	end)
end

return Life
