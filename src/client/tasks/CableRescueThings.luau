--!strict
-- The things of Cable Rescue as small 3D models: everything with a plug, and the cat.
-- Middle of a thing = its socket on the wall. "Glow" parts are dark until the power is on.
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local hex = Color3.fromHex
local WHITE, INK, DARK, STEEL = hex("#EEF1F4"), hex("#15181C"), hex("#3B434E"), hex("#A7AFBA")
local OFF = hex("#20262E")
local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
local ROUND, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local V = Vector3.new

type Prop = BoardKit.Prop
export type Thing = {
	prop: Prop,
	glows: { { part: BasePart, color: Color3 } },
	light: PointLight?,
	screen: SurfaceGui?,
	tick: ((time: number) -> ())?, -- only while the power is on
}

local Things = {}

local function at(x: number, y: number, z: number, roll: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(roll or 0))
end
-- a disc that looks at the player
local function disc(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0)
end
local function upright(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2)
end
local function egg(part: BasePart)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

local function glow(
	thing: Thing,
	name: string,
	size: Vector3,
	where: CFrame,
	color: Color3,
	shape: any?
): BasePart
	local part = thing.prop.add(name, size, where, { Color = OFF, Shape = shape })
	table.insert(thing.glows, { part = part, color = color })
	return part
end

local build: { [string]: (thing: Thing) -> () } = {}

function build.Socket(t)
	local add = t.prop.add
	add("Body", V(2.5, 0.86, 0.42), at(0, 0, 0.3), { Color = WHITE })
	add("Edge", V(2.62, 0.7, 0.3), at(0, 0, 0.26), { Color = hex("#C9CFD7") })
	for i = 0, 2 do
		local x = -0.86 + i * 0.66
		add("Hole" .. i, V(0.1, 0.56, 0.56), disc(x, 0, 0.5), { Color = hex("#B7BEC8"), Shape = ROUND })
		add("Deep" .. i, V(0.1, 0.44, 0.44), disc(x, 0, 0.52), { Color = INK, Shape = ROUND })
		for k = -1, 1, 2 do
			add(
				`Pin{i}{k}`,
				V(0.12, 0.09, 0.09),
				disc(x + k * 0.11, 0, 0.53),
				{ Color = STEEL, Shape = ROUND }
			)
		end
	end
	add("Frame", V(0.36, 0.54, 0.1), at(0.98, 0, 0.5), { Color = INK })
	glow(t, "Switch", V(0.24, 0.4, 0.12), at(0.98, 0, 0.55), hex("#FF3B30"))
end
function build.Charger(t)
	local add = t.prop.add
	add("Body", V(1.3, 1.15, 0.5), at(0, -0.05, 0.36), { Color = hex("#F4F5F7") })
	add("Lip", V(1.4, 0.16, 0.56), at(0, 0.5, 0.36), { Color = STEEL })
	add("Cable", V(0.1, 0.5, 0.5), disc(0, -0.05, 0.6), { Color = hex("#D5DAE0"), Shape = ROUND })
	glow(t, "BoltA", V(0.13, 0.36, 0.06), at(0.07, 0.06, 0.67, -22), hex("#3DD68C"))
	glow(t, "BoltB", V(0.13, 0.36, 0.06), at(-0.07, -0.15, 0.67, -22), hex("#3DD68C"))
end
function build.Lamp(t)
	local add = t.prop.add
	add("Foot", V(0.2, 1.3, 1.1), upright(-0.25, -0.85, 0.6), { Color = hex("#E4003B"), Shape = ROUND })
	add("ArmA", V(0.15, 1, 0.15), at(-0.42, -0.36, 0.6, 20), { Color = STEEL, Material = METAL })
	add("ArmB", V(0.15, 1, 0.15), at(-0.24, 0.42, 0.6, -46), { Color = STEEL, Material = METAL })
	add("Joint", V(0.28, 0.28, 0.28), at(-0.58, 0.08, 0.6), { Color = INK, Shape = BALL })
	local head = CFrame.new(0.36, 0.6, 0.66) * CFrame.Angles(0, 0, math.rad(70))
	add("Cap", V(0.34, 0.5, 0.5), head * CFrame.new(0.32, 0, 0), { Color = hex("#A8002C"), Shape = ROUND })
	add("Shade", V(0.3, 0.8, 0.8), head * CFrame.new(0.08, 0, 0), { Color = hex("#E4003B"), Shape = ROUND })
	add(
		"Brim",
		V(0.24, 1.12, 1.12),
		head * CFrame.new(-0.16, 0, 0),
		{ Color = hex("#E4003B"), Shape = ROUND }
	)
	local bulb = glow(t, "Bulb", V(0.6, 0.6, 0.6), head * CFrame.new(-0.3, 0, 0), hex("#FFE2A0"), BALL)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = hex("#FFD68A"), 9, 0
	light.Parent = bulb
	t.light = light
end
function build.Phone(t)
	local add = t.prop.add
	add("Body", V(1, 1.66, 0.2), at(0, 0, 0.5, -6), { Color = INK, Material = METAL })
	local glass = glow(t, "Glass", V(0.86, 1.48, 0.04), at(0, 0, 0.62, -6), hex("#4FA3F7"))
	local gui = BoardKit.screen(glass, 86, 148)
	UIKit.box(gui, 43, 40, 44, 14, WHITE, { c = true, r = 4 })
	for i = 0, 5 do
		UIKit.box(
			gui,
			19 + i % 3 * 24,
			84 + i // 3 * 26,
			17,
			17,
			hex(({ "#FFC83D", "#3DD68C", "#FF7A98" })[i % 3 + 1]),
			{
				c = true,
				r = 5,
			}
		)
	end
	gui.Enabled = false
	t.screen = gui
end
function build.Mouse(t)
	local add = t.prop.add
	egg(add("Body", V(1.15, 1.7, 0.8), at(0, 0, 0.42, 14), { Color = hex("#D9DEE5") }))
	add("Split", V(0.05, 0.66, 0.1), at(-0.1, 0.42, 0.75, 14), { Color = DARK })
	glow(t, "Wheel", V(0.16, 0.34, 0.2), at(-0.09, 0.4, 0.78, 14), hex("#FF3B6B"))
	local tag = add("Tag", V(0.92, 0.46, 0.05), at(0.42, -0.62, 0.86, -9), { Color = hex("#FFF0B8") })
	local gui = BoardKit.screen(tag, 184, 92, 0.6)
	UIKit.label({
		Text = "WHOSE?",
		heavy = true,
		TextSize = 44,
		TextColor3 = INK,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		Parent = gui,
	})
end
function build.Router(t)
	local add = t.prop.add
	add("Body", V(1.95, 0.62, 0.5), at(0, -0.25, 0.4), { Color = hex("#28303A") })
	add("Top", V(1.95, 0.08, 0.54), at(0, 0.08, 0.4), { Color = hex("#E4003B") })
	for k = -1, 1, 2 do
		add("Antenna" .. k, V(0.12, 1.05, 0.12), at(k * 0.78, 0.55, 0.35, -k * 9), { Color = INK })
	end
	for i = 0, 4 do
		glow(t, "Led" .. i, V(0.16, 0.12, 0.05), at(-0.6 + i * 0.3, -0.25, 0.67), hex("#3DD68C"))
	end
	t.tick = function(time: number)
		for i: number, bit in t.glows do
			bit.part.Transparency = if math.sin(time * (7 + i * 2.3) + i * 4) > -0.4 then 0 else 0.7
		end
	end
end
function build.Fan(t)
	local add = t.prop.add
	add("Foot", V(1, 0.14, 0.6), at(0, -0.92, 0.5), { Color = WHITE })
	add("Neck", V(0.16, 0.5, 0.16), at(0, -0.7, 0.4), { Color = STEEL, Material = METAL })
	add("Ring", V(0.3, 1.66, 1.66), disc(0, 0.12, 0.42), { Color = WHITE, Shape = ROUND })
	add("Cage", V(0.3, 1.44, 1.44), disc(0, 0.12, 0.45), { Color = OFF, Shape = ROUND })
	for i = 0, 2 do
		add("Blade" .. i, V(0.36, 0.66, 0.05), CFrame.new(), { Color = hex("#4FA3F7") })
	end
	glow(t, "Hub", V(0.12, 0.32, 0.32), disc(0, 0.12, 0.72), hex("#7CC4FF"), ROUND)
	local function turn(angle: number)
		for i = 0, 2 do
			t.prop.move(
				"Blade" .. i,
				CFrame.new(0, 0.12, 0.65)
					* CFrame.Angles(0, 0, angle + i * math.pi * 2 / 3)
					* CFrame.new(0, 0.34, 0)
			)
		end
	end
	turn(0.3)
	t.tick = function(time: number)
		turn(-time * 13)
		t.prop.pose(t.prop.at, t.prop.scale)
	end
end
function build.Speaker(t)
	local add = t.prop.add
	add("Body", V(1.15, 1.75, 0.6), at(0, 0, 0.36), { Color = hex("#5B4636"), Material = Enum.Material.Wood })
	add("RingA", V(0.1, 0.94, 0.94), disc(0, -0.28, 0.66), { Color = STEEL, Shape = ROUND })
	add("Cone", V(0.12, 0.8, 0.8), disc(0, -0.28, 0.68), { Color = INK, Shape = ROUND })
	add("RingB", V(0.1, 0.46, 0.46), disc(0, 0.52, 0.66), { Color = STEEL, Shape = ROUND })
	glow(t, "Heart", V(0.14, 0.36, 0.36), disc(0, -0.28, 0.72), hex("#C77DFF"), ROUND)
	glow(t, "Tweeter", V(0.14, 0.24, 0.24), disc(0, 0.52, 0.7), hex("#C77DFF"), ROUND)
	t.tick = function(time: number)
		local k = 1 + 0.22 * math.abs(math.sin(time * 6.3))
		t.prop.parts.Heart.Size = V(0.14, 0.36, 0.36) * k * t.prop.scale
	end
end
function build.Screen(t)
	local add = t.prop.add
	add("Stand", V(0.24, 0.5, 0.14), at(0, -0.72, 0.4), { Color = STEEL, Material = METAL })
	add("Foot", V(1, 0.12, 0.6), at(0, -0.96, 0.5), { Color = STEEL, Material = METAL })
	add("Body", V(2.1, 1.36, 0.18), at(0, 0.1, 0.5), { Color = INK })
	local glass = glow(t, "Glass", V(1.92, 1.16, 0.04), at(0, 0.12, 0.61), hex("#0E2A44"))
	local gui = BoardKit.screen(glass, 192, 116)
	for i = 0, 6 do
		local h = 14 + (i * 37 % 40)
		UIKit.box(gui, 20 + i * 25, 96 - h, 16, h, hex(if i == 4 then "#E4003B" else "#4FA3F7"), { r = 3 })
	end
	UIKit.box(gui, 18, 14, 90, 10, WHITE, { r = 4 })
	gui.Enabled = false
	t.screen = gui
end
function build.Mug(t)
	local add = t.prop.add
	add("Plate", V(0.18, 1.5, 1.2), upright(0, -0.66, 0.6), { Color = INK, Shape = ROUND })
	glow(t, "Heat", V(0.1, 1.25, 1), upright(0, -0.55, 0.6), hex("#FF7A2E"), ROUND)
	add("Mug", V(1.05, 1, 0.96), upright(-0.06, 0, 0.6), { Color = WHITE, Shape = ROUND })
	add("Band", V(0.2, 1.03, 0.99), upright(-0.06, -0.1, 0.6), { Color = hex("#E4003B"), Shape = ROUND })
	add("Coffee", V(0.06, 0.84, 0.82), upright(-0.06, 0.52, 0.6), { Color = hex("#4A2C1A"), Shape = ROUND })
	add("EarA", V(0.42, 0.13, 0.16), at(0.6, 0.22, 0.6), { Color = WHITE })
	add("EarB", V(0.42, 0.13, 0.16), at(0.6, -0.22, 0.6), { Color = WHITE })
	add("EarC", V(0.13, 0.56, 0.16), at(0.78, 0, 0.6), { Color = WHITE })
	for i = 1, 3 do
		add(
			"Steam" .. i,
			V(0.14, 0.14, 0.14),
			at(0, 0.5, 0.6),
			{ Color = WHITE, Shape = BALL, Transparency = 1 }
		)
	end
	t.tick = function(time: number)
		for i = 1, 3 do
			local k = (time * 0.55 + i / 3) % 1
			t.prop.move("Steam" .. i, at(-0.06 + math.sin(k * 7 + i) * 0.14, 0.55 + k * 0.9, 0.6))
			t.prop.parts["Steam" .. i].Transparency = 0.35 + k * 0.65
		end
		t.prop.pose(t.prop.at, t.prop.scale)
	end
end
function build.Headset(t)
	local add = t.prop.add
	for i = 0, 8 do
		local a = math.rad(-8 + i * 24.5)
		add(
			"Band" .. i,
			V(0.2, 0.36, 0.3),
			CFrame.new(math.cos(a) * 0.78, 0.02 + math.sin(a) * 0.78, 0.5) * CFrame.Angles(0, 0, a),
			{ Color = INK }
		)
	end
	for k = -1, 1, 2 do
		egg(add("Cup" .. k, V(0.5, 0.92, 0.7), at(k * 0.72, -0.36, 0.55), { Color = DARK }))
		glow(t, "Ring" .. k, V(0.08, 0.36, 0.36), CFrame.new(k * 0.94, -0.36, 0.6), hex("#3DD68C"), ROUND)
	end
	add("Arm", V(0.09, 0.09, 0.62), at(-0.62, -0.72, 0.8, 0), { Color = INK })
	add("Mic", V(0.5, 0.1, 0.1), at(-0.36, -0.8, 1, -12), { Color = INK })
	glow(t, "Tip", V(0.2, 0.2, 0.2), at(-0.1, -0.86, 1), hex("#FF3B6B"), BALL)
end

function Things.make(board: BoardKit.Board, name: string, model: string): Thing
	local prop = BoardKit.prop(board, model)
	local thing: Thing = { prop = prop, glows = {} }
	build[name](thing)
	return thing
end
function Things.power(thing: Thing)
	for _, bit in thing.glows do
		bit.part.Color = bit.color
		bit.part.Material = NEON
	end
	if thing.screen then
		thing.screen.Enabled = true
	end
	if thing.light then
		thing.light.Brightness = 2.6
	end
end

-- The cat ------------------------------------------------------------------------------------
-- Looks to +x. Middle = the point under her belly.

export type Cat = {
	prop: Prop,
	say: (text: string) -> (),
	pose: (
		how: "nap" | "run" | "fly" | "sit",
		time: number,
		x: number,
		y: number,
		z: number,
		look: number,
		lean: number
	) -> (),
}
function Things.cat(board: BoardKit.Board): Cat
	local prop = BoardKit.prop(board, "Cat")
	local add = prop.add
	local fur, darkFur, light, pink = hex("#F0953F"), hex("#C96F22"), hex("#FBE3C6"), hex("#F48FA0")
	egg(add("Body", V(2.2, 1.15, 1.15), at(0, 0.5, 0), { Color = fur }))
	egg(add("Belly", V(1.6, 0.8, 1), at(0.1, 0.34, 0.12), { Color = light }))
	for i = 1, 3 do
		egg(add("Stripe" .. i, V(0.17, 0.98, 1.12), at(-0.75 + i * 0.36, 0.56, 0), { Color = darkFur }))
	end
	for _, name in
		{ "Head", "Muzzle", "EarL", "EarR", "InL", "InR", "EyeL", "EyeR", "DotL", "DotR", "Nose", "Mark" }
	do
		if name == "Head" then
			egg(add(name, V(1.14, 1, 1), CFrame.new(), { Color = fur }))
		elseif name == "Muzzle" then
			egg(add(name, V(0.62, 0.4, 0.4), CFrame.new(), { Color = light }))
		elseif name == "Nose" then
			egg(add(name, V(0.15, 0.11, 0.12), CFrame.new(), { Color = pink }))
		elseif string.sub(name, 1, 3) == "Ear" then
			add(name, V(0.16, 0.42, 0.4), CFrame.new(), { Class = "WedgePart", Color = fur })
		elseif string.sub(name, 1, 2) == "In" then
			add(name, V(0.05, 0.26, 0.24), CFrame.new(), { Class = "WedgePart", Color = pink })
		elseif string.sub(name, 1, 3) == "Eye" then
			egg(add(name, V(0.24, 0.26, 0.14), CFrame.new(), { Color = INK }))
		elseif string.sub(name, 1, 3) == "Dot" then
			egg(add(name, V(0.08, 0.08, 0.06), CFrame.new(), { Color = WHITE, Material = NEON }))
		else
			egg(add(name, V(0.14, 0.4, 0.3), CFrame.new(), { Color = darkFur }))
		end
	end
	for i = 1, 4 do
		add("Leg" .. i, V(0.3, 0.75, 0.3), CFrame.new(), { Color = fur })
		egg(add("Paw" .. i, V(0.42, 0.28, 0.42), CFrame.new(), { Color = light }))
	end
	for i = 1, 6 do
		egg(
			add("Tail" .. i, V(0.44, 0.3, 0.3), CFrame.new(), { Color = if i % 2 == 0 then darkFur else fur })
		)
	end
	local bubble = Instance.new("BillboardGui")
	bubble.Name = "Say"
	bubble.Size = UDim2.fromScale(3.2, 0.9)
	bubble.StudsOffset = V(0.6, 1.5, 0.6)
	bubble.Enabled = false
	bubble.Parent = prop.parts.Head
	local words = UIKit.label({
		Text = "",
		heavy = true,
		TextScaled = true,
		TextColor3 = WHITE,
		TextStrokeTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		Parent = bubble,
	})

	local function pose(
		how: string,
		time: number,
		x: number,
		y: number,
		z: number,
		look: number,
		lean: number
	)
		local breath = 0.03 * math.sin(time * 2.2)
		local nap, run, sit = how == "nap", how == "run", how == "sit"
		local head = if nap then CFrame.new(1, 0.62 + breath, 0.42) else CFrame.new(1.05, 1.02, 0.2)
		if run then
			head *= CFrame.new(0, 0.08 * math.sin(time * 26), 0)
		end
		head *= CFrame.Angles(math.rad(if nap then 8 else 0), math.rad(look), math.rad(lean * 0.4))
		local move = prop.move
		move("Head", head)
		move("Muzzle", head * at(0, -0.2, 0.4))
		move("Nose", head * at(0, -0.1, 0.6))
		move("Mark", head * at(0, 0.3, 0.33))
		for side = -1, 1, 2 do
			local name = if side < 0 then "L" else "R"
			-- the wedge stands on its foot and leans outwards
			local ear = head * CFrame.new(side * 0.36, 0.52, 0) * CFrame.Angles(0, math.rad(side * 90), 0)
			move("Ear" .. name, ear * CFrame.new(0, 0, 0))
			move("In" .. name, ear * CFrame.new(0, -0.05, 0))
			local shut = nap and math.sin(time * 0.7) < 0.82
			prop.parts["Eye" .. name].Transparency = 0
			move("Eye" .. name, head * at(side * 0.25, 0.08, if shut then 0.37 else 0.43))
			prop.parts["Dot" .. name].Transparency = if shut then 1 else 0
			move("Dot" .. name, head * at(side * 0.25 + 0.05, 0.14, 0.5))
		end
		for i = 1, 4 do
			local front, near = i <= 2, i % 2 == 1
			local side = if near then 0.36 else -0.3
			local fx = if front then 0.72 else -0.72
			local swing = 0
			if nap then
				-- the legs hang down on both sides of the cable
				swing = 0.12 * math.sin(time * 1.3 + i)
			elseif run then
				swing = 0.85 * math.sin(time * 26 + (if front then 0 else 2.4) + (if near then 0 else 0.6))
			elseif how == "fly" then
				swing = if front then 0.9 else -0.9
			elseif sit and front and near then
				swing = 0.5 + 0.35 * math.sin(time * 5) -- plays with the wool
			end
			local leg = CFrame.new(fx, 0.2, side) * CFrame.Angles(0, 0, swing)
			move("Leg" .. i, leg * CFrame.new(0, -0.32, 0))
			move("Paw" .. i, leg * CFrame.new(0.05, -0.68, 0.02))
		end
		local tail = CFrame.new(-1, 0.6, 0)
		local wag = math.sin(time * (if nap then 1.6 else 5))
		for i = 1, 6 do
			local bow = if nap then 0.42 + 0.05 * wag elseif run then -0.1 + 0.1 * wag else -0.38 + 0.12 * wag
			tail *= CFrame.Angles(0, 0, bow * (if i > 3 and not run then -0.5 else 1)) * CFrame.new(
				-0.27,
				0,
				0
			)
			move("Tail" .. i, tail)
		end
		prop.pose(CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(lean)), prop.scale)
	end
	return {
		prop = prop,
		say = function(text)
			words.Text = text
			bubble.Enabled = text ~= ""
		end,
		pose = pose,
	}
end

return Things
