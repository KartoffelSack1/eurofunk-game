--!strict
-- The people, the pictures and the stage of The Big Pitch.
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local Things = {}
local hex = Color3.fromHex
local INK, WHITE, RED = hex("#1A1D21"), hex("#FFFFFF"), hex("#E4003B")
local METAL, NEON, WOOD, FABRIC =
	Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Wood, Enum.Material.Fabric
local CYLINDER, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local FACING = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder that looks at the player
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
local CENTER = Enum.TextXAlignment.Center
Things.FACING = FACING
type Props = { [string]: any }

-- Pictures on a square of 100 units --------------------------------------------------------

function Things.picture(parent: Instance, name: string, x: number, y: number, size: number)
	local k = size / 100
	local function b(
		px: number,
		py: number,
		w: number,
		h: number,
		color: string,
		r: number?,
		rot: number?
	): Frame
		return UIKit.box(parent, x + (px + w / 2) * k, y + (py + h / 2) * k, w * k, h * k, hex(color), {
			c = true,
			r = if r then r * k else nil,
			rot = rot,
		})
	end
	local function ring(px: number, py: number, w: number, line: number, color: string)
		UIKit.box(
			parent,
			x + (px + w / 2) * k,
			y + (py + w / 2) * k,
			(w - line) * k,
			(w - line) * k,
			hex(color),
			{
				c = true,
				t = 1,
				rr = 0.5,
				stroke = hex(color),
				sw = line * k,
			}
		)
	end
	-- a triangle of thin bars; down = the tip is below
	local function tri(px: number, py: number, w: number, h: number, color: string, down: boolean?)
		local bars = 14
		for i = 1, bars do
			local share = (i - 0.5) / bars
			local wide = w * (if down then 1 - share else share)
			b(px + (w - wide) / 2, py + (i - 1) * h / bars, wide, h / bars + 0.6, color)
		end
	end
	if name == "chart" then
		b(8, 6, 7, 86, "#1A1D21", 3)
		b(8, 86, 86, 7, "#1A1D21", 3)
		b(22, 62, 13, 24, "#A9B0BA", 2)
		b(40, 50, 13, 36, "#8A9099", 2)
		b(58, 34, 13, 52, "#5C636D", 2)
		b(76, 18, 13, 68, "#E4003B", 2)
		b(20, 32, 54, 6, "#2FB878", 3, -32)
		b(58, 9, 18, 6, "#2FB878", 3)
		b(70, 9, 6, 18, "#2FB878", 3)
	elseif name == "shield" then
		b(12, 8, 76, 44, "#1F5FBF", 12)
		tri(12, 50, 76, 46, "#1F5FBF", true)
		b(20, 16, 60, 36, "#5A9BFF", 8)
		tri(20, 51, 60, 35, "#5A9BFF", true)
		b(29, 47, 24, 10, "#FFFFFF", 4, 45)
		b(38, 40, 40, 10, "#FFFFFF", 4, -50)
	elseif name == "desk" then
		b(6, 14, 28, 24, "#1A1D21", 3)
		b(36, 10, 28, 28, "#1A1D21", 3)
		b(66, 14, 28, 24, "#1A1D21", 3)
		b(9, 17, 22, 18, "#7CC4FF", 2)
		b(39, 13, 22, 22, "#3DD68C", 2)
		b(69, 17, 22, 18, "#FFC83D", 2)
		b(18, 37, 4, 14, "#5C636D")
		b(48, 37, 4, 14, "#5C636D")
		b(78, 37, 4, 14, "#5C636D")
		b(2, 50, 96, 11, "#C99A62", 4)
		b(2, 59, 96, 5, "#8A6336", 2)
		b(12, 62, 10, 30, "#5C636D", 2)
		b(78, 62, 10, 30, "#5C636D", 2)
		b(6, 90, 22, 5, "#1A1D21", 2)
		b(72, 90, 22, 5, "#1A1D21", 2)
	elseif name == "coffee" then
		ring(58, 40, 34, 9, "#E4003B")
		b(14, 32, 58, 50, "#E4003B", 12)
		b(14, 32, 58, 12, "#FFFFFF", 5)
		b(18, 35, 50, 8, "#5A3416", 4)
		b(6, 84, 76, 8, "#8A9099", 4)
		b(26, 8, 6, 20, "#A9B0BA", 3, 14)
		b(41, 4, 6, 24, "#A9B0BA", 3, -12)
		b(56, 8, 6, 20, "#A9B0BA", 3, 14)
	elseif name == "mountain" then
		b(66, 6, 24, 24, "#FFC83D", 12)
		tri(34, 30, 66, 62, "#8A9099")
		tri(54, 30, 26, 24, "#FFFFFF")
		tri(0, 12, 72, 80, "#5C636D")
		tri(23, 12, 26, 28, "#FFFFFF")
		b(0, 88, 100, 8, "#3F9F5F", 3)
	elseif name == "dog" then
		b(6, 16, 24, 48, "#6E4424", 12, 14)
		b(70, 16, 24, 48, "#6E4424", 12, -14)
		b(18, 10, 64, 72, "#C98B4F", 28)
		b(42, 12, 16, 36, "#F1D9BA", 8)
		b(29, 36, 13, 15, "#1A1D21", 7)
		b(58, 36, 13, 15, "#1A1D21", 7)
		b(33, 38, 5, 5, "#FFFFFF", 3)
		b(62, 38, 5, 5, "#FFFFFF", 3)
		b(28, 54, 44, 32, "#F1D9BA", 15)
		b(43, 76, 14, 20, "#FF7A98", 7)
		b(39, 54, 22, 14, "#1A1D21", 7)
		b(48, 66, 4, 12, "#1A1D21", 2)
	elseif name == "cable" then
		b(4, 64, 40, 10, "#1A1D21", 5)
		b(36, 40, 10, 34, "#1A1D21", 5)
		b(36, 34, 20, 10, "#1A1D21", 5)
		b(50, 20, 28, 38, "#E4003B", 7)
		b(56, 27, 5, 24, "#A8002C", 2)
		b(65, 27, 5, 24, "#A8002C", 2)
		b(78, 26, 16, 7, "#8A9099", 2)
		b(78, 45, 16, 7, "#8A9099", 2)
		b(12, 56, 18, 26, "#FFFFFF", 3)
		b(12, 56, 18, 7, "#FFC83D", 2)
		b(16, 68, 10, 3, "#8A9099")
		b(16, 74, 10, 3, "#8A9099")
	else -- cake
		b(47, 4, 6, 16, "#FFC83D", 3)
		b(45, 18, 10, 18, "#7CC4FF", 2)
		b(12, 36, 76, 20, "#FFF1F4", 9)
		for i = 0, 4 do
			b(16 + i * 15, 48, 9, 15, "#FFF1F4", 4)
		end
		b(12, 56, 76, 14, "#D88A4A")
		b(12, 68, 76, 6, "#E4003B")
		b(12, 74, 76, 14, "#D88A4A", 3)
		for i = 0, 3 do
			b(17 + i * 15, 50, 8, 11, "#FFF1F4", 4)
		end
		b(20, 28, 12, 12, "#E4003B", 6)
		b(68, 28, 12, 12, "#E4003B", 6)
		b(4, 88, 92, 7, "#8A9099", 3)
	end
end

-- The whole slide, in a canvas of w x h.
function Things.slide(gui: Instance, icons: { string }, title: string, w: number, h: number)
	UIKit.box(gui, 0, 0, w, h, WHITE, { to = hex("#E9EDF2") })
	UIKit.box(gui, 0, 0, w, h * 0.035, RED)
	local size = math.min(w * 0.42, h * 0.62)
	for i, icon in icons do
		local x = w / 2 + (if i == 1 then -1 else 1) * w * 0.235 - size / 2
		Things.picture(gui, icon, x, h * 0.075, size)
	end
	UIKit.box(gui, 0, h * 0.73, w, h * 0.27, INK)
	UIKit.label({
		Position = UDim2.fromOffset(w * 0.02, h * 0.73),
		Size = UDim2.fromOffset(w * 0.96, h * 0.27),
		Text = title,
		TextSize = if #title > 23 then math.min(h * 0.15, 98) else math.min(h * 0.185, w * 0.108, 98),
		TextXAlignment = CENTER,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = #title > 23,
		bold = true,
		Parent = gui,
	})
end

-- The stage --------------------------------------------------------------------------------

export type Stage = {
	screen: BasePart,
	gui: SurfaceGui,
	lights: { PointLight },
	spots: { BasePart },
	mood: (share: number, time: number) -> (),
}
function Things.stage(board: BoardKit.Board): Stage
	local function part(
		id: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		props: Props?
	)
		return BoardKit.part(board, id, Vector3.new(w, h, d), CFrame.new(x, y, z), props)
	end
	local W = board.size.X
	local floor = board.floor
	local tall = 6.6 - floor
	part("Back", W, tall, 0.1, 0, 6.6 - tall / 2, 0.02, { Color = hex("#262C34") })
	for i = 0, 26 do
		part("Slat", 0.34, tall, 0.12, -W / 2 + 0.6 + i * (W - 1.2) / 26, 6.6 - tall / 2, 0.1, {
			Color = hex(if i % 2 == 0 then "#39424D" else "#323A44"),
			Material = WOOD,
		})
	end
	for side = -1, 1, 2 do
		for i = 0, 5 do
			local x = side * (W / 2 - 0.1 - i * 0.42)
			BoardKit.part(
				board,
				"Curtain",
				Vector3.new(tall, 0.62, 0.62),
				CFrame.new(x, 6.6 - tall / 2, 0.42) * UPRIGHT,
				{
					Shape = CYLINDER,
					Color = hex(if i % 2 == 0 then "#B00430" else "#8E0326"),
					Material = FABRIC,
				}
			)
		end
	end
	part("Valance", W + 0.4, 0.6, 0.9, 0, 6.55, 0.5, { Color = hex("#8E0326"), Material = FABRIC })
	-- the screen
	part("ScreenFrame", 7.5, 4.3, 0.2, 0, 4.05, 0.3, { Color = hex("#0E1115") })
	local screen = part("Screen", 7.2, 4, 0.06, 0, 4.05, 0.43, { Color = hex("#0B0D10") })
	local gui = BoardKit.screen(screen, 720, 400)
	-- the mood, a tube left of the screen
	part("Tube", 0.8, 3.4, 0.24, -4.7, 4.5, 0.34, { Color = hex("#0E1115") })
	local fill = part("TubeFill", 0.5, 0.1, 0.12, -4.7, 2.2, 0.5, { Color = RED, Material = NEON })
	local face = BoardKit.part(
		board,
		"TubeFace",
		Vector3.new(0.14, 1.15, 1.15),
		CFrame.new(-4.7, 2.2, 0.62) * FACING,
		{
			Shape = CYLINDER,
			Color = hex("#FFC83D"),
		}
	)
	local eyes: { BasePart } = {}
	for i = 1, 2 do
		eyes[i] = BoardKit.part(
			board,
			"TubeEye",
			Vector3.new(0.05, 0.17, 0.17),
			CFrame.new(),
			{ Shape = CYLINDER, Color = INK }
		)
	end
	local lips: { BasePart } = {}
	for i = 1, 5 do
		lips[i] = part("TubeLip", 0.16, 0.08, 0.05, 0, 0, 0, { Color = INK })
	end
	-- the long table
	part("Table", W - 1, 0.24, 2.1, 0, -2.92, 2.2, { Color = hex("#D9B68A"), Material = WOOD })
	part("TableFront", W - 1.3, 1.3, 0.2, 0, -3.65, 3.02, { Color = hex("#E8EBEF") })
	part("TableStripe", W - 1.3, 0.1, 0.04, 0, -3.18, 3.14, { Color = RED })
	part("Floor", W, 0.06, 5, 0, floor + 0.04, 2.6, { Color = hex("#20252B") })
	local lights = {}
	for i = -1, 1 do
		local lamp = part("Lamp", 0.2, 0.2, 0.2, i * 7.4, 3.4, 9, { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 22, 1, hex("#FFF6EA")
		light.Parent = lamp
		lights[i + 2] = light
	end
	local spots = {}
	for i = 1, 4 do
		local x = ({ -8.6, -6.2, 6.2, 8.6 })[i]
		part("SpotBody", 0.6, 0.6, 0.7, x, 5.75, 0.9, { Color = hex("#14171B") })
		spots[i] = BoardKit.part(
			board,
			"SpotGlass",
			Vector3.new(0.1, 0.46, 0.46),
			CFrame.new(x, 5.75, 1.28) * FACING,
			{
				Shape = CYLINDER,
				Color = hex("#FFF1C2"),
				Material = NEON,
			}
		)
	end
	return {
		screen = screen,
		gui = gui,
		lights = lights,
		spots = spots,
		mood = function(share: number, time: number)
			local high = 0.1 + 2.3 * math.clamp(share, 0, 1)
			local y = 2.9 + high
			fill.Size = Vector3.new(0.5, high, 0.12)
			fill.CFrame = board.at * CFrame.new(-4.7, 2.9 + high / 2, 0.5)
			local wobble = CFrame.new(-4.7, y + 0.2, 0.62) * CFrame.Angles(0, 0, math.sin(time * 2) * 0.09)
			face.CFrame = board.at * wobble * FACING
			for i, eye in eyes do
				eye.CFrame = board.at * wobble * CFrame.new(if i == 1 then -0.2 else 0.2, 0.16, 0.08) * FACING
			end
			local curve = share * 1.6 - 0.5
			for i, lip in lips do
				local t = (i - 3) / 2
				lip.CFrame = board.at
					* wobble
					* CFrame.new(t * 0.27, -0.24 + curve * 0.14 * (t * t - 0.5), 0.09)
					* CFrame.Angles(0, 0, curve * t * 0.8)
			end
		end,
	}
end

-- People ----------------------------------------------------------------------------------

type Look = {
	name: string,
	skin: string,
	shirt: string,
	hair: string,
}
local LOOKS: { [string]: Look } = {
	numbers = { name = "NUMBERS", skin = "#EDBE96", shirt = "#27406E", hair = "#4A2F1C" },
	safety = { name = "SAFETY", skin = "#C98F65", shirt = "#FF8A1E", hair = "#2A1C14" },
	tech = { name = "TECHNIK", skin = "#F2CBA8", shirt = "#59626E", hair = "#6B3E1F" },
	sleepy = { name = "THINKING", skin = "#F4D3B8", shirt = "#6D4BA6", hair = "#E8EAED" },
	animals = { name = "ANIMALS", skin = "#E3AE84", shirt = "#2F8A57", hair = "#B4471F" },
}
export type Person = {
	who: string,
	x: number,
	mood: BoardKit.Spring, -- -1 .. 1
	stand: BoardKit.Spring,
	asleep: boolean,
	clap: number, -- speed, 0 = hands on the table
	surprise: number, -- seconds of big eyes
	look: Vector2,
	step: (delta: number, time: number, nod: number, still: boolean) -> (),
}
local R = 1.08 -- of a head
function Things.person(board: BoardKit.Board, who: string, x: number): Person
	local look = LOOKS[who]
	local skin, shirt, hair =
		{ Color = hex(look.skin) }, { Color = hex(look.shirt) }, { Color = hex(look.hair) }
	local lip = { Color = hex("#7A2B2B") }
	local body = BoardKit.prop(board, "Body_" .. who)
	local head = BoardKit.prop(board, "Head_" .. who)
	local function ball(
		p: BoardKit.Prop,
		id: string,
		size: number,
		px: number,
		py: number,
		pz: number,
		props: Props
	)
		local full = table.clone(props)
		full.Shape = BALL
		p.add(id, Vector3.new(size, size, size), CFrame.new(px, py, pz), full)
	end
	local function disc(
		p: BoardKit.Prop,
		id: string,
		wide: number,
		deep: number,
		px: number,
		py: number,
		pz: number,
		props: Props
	)
		local full = table.clone(props)
		full.Shape = CYLINDER
		p.add(id, Vector3.new(deep, wide, wide), CFrame.new(px, py, pz) * FACING, full)
	end
	local function block(
		p: BoardKit.Prop,
		id: string,
		w: number,
		h: number,
		d: number,
		at: CFrame,
		props: Props
	)
		p.add(id, Vector3.new(w, h, d), at, props)
	end
	-- the body; 0,0,0 = middle of the head
	body.add(
		"Shoulders",
		Vector3.new(2.1, 1.15, 1.15),
		CFrame.new(0, -1.72, -0.1),
		{ Shape = CYLINDER, Color = shirt.Color }
	)
	ball(body, "ShoulderL", 1.15, -1.05, -1.72, -0.1, shirt)
	ball(body, "ShoulderR", 1.15, 1.05, -1.72, -0.1, shirt)
	block(body, "Torso", 2.6, 2.2, 1.05, CFrame.new(0, -2.75, -0.1), shirt)
	body.add(
		"Neck",
		Vector3.new(0.6, 0.72, 0.72),
		CFrame.new(0, -1.08, -0.05) * UPRIGHT,
		{ Shape = CYLINDER, Color = skin.Color }
	)
	for side = -1, 1, 2 do
		body.add(
			"Arm" .. side,
			Vector3.new(1.25, 0.56, 0.56),
			CFrame.new(side * 1.2, -2.05, 0.4),
			{ Shape = CYLINDER, Color = shirt.Color }
		)
		ball(body, "Hand" .. side, 0.6, side * 0.8, -2, 1, skin)
	end
	-- the face
	ball(head, "Skull", R * 2, 0, 0, 0, skin)
	ball(head, "EarL", 0.46, -1.04, -0.02, 0, skin)
	ball(head, "EarR", 0.46, 1.04, -0.02, 0, skin)
	ball(head, "Nose", 0.3, 0, -0.12, 1.08, { Color = hex(look.skin):Lerp(hex("#D0604A"), 0.22) })
	for side = -1, 1, 2 do
		ball(head, "Eye" .. side, 0.58, side * 0.4, 0.16, 0.78, { Color = WHITE })
		ball(head, "Pupil" .. side, 0.28, side * 0.4, 0.16, 0.98, { Color = INK })
		ball(head, "Lid" .. side, 0.62, side * 0.4, 0.2, 0.7, { Color = hex(look.skin):Lerp(INK, 0.1) })
		block(head, "Lash" .. side, 0.46, 0.07, 0.07, CFrame.new(side * 0.4, 0.06, 0.6), { Color = INK })
		block(
			head,
			"Brow" .. side,
			0.52,
			0.12,
			0.14,
			CFrame.new(side * 0.4, 0.6, 0.98),
			{ Color = if who == "sleepy" then hex("#C5CAD1") else hair.Color }
		)
		ball(
			head,
			"Blush" .. side,
			0.4,
			side * 0.66,
			-0.26,
			0.62,
			{ Color = hex(look.skin):Lerp(hex("#FF5A5A"), 0.35) }
		)
	end
	disc(head, "Open", 0.52, 0.1, 0, -0.5, 0.92, { Color = hex("#5A1218") })
	disc(head, "Tongue", 0.3, 0.1, 0, -0.6, 0.94, { Color = hex("#FF7A98") })
	for i = 1, 7 do
		block(head, "Lip" .. i, 0.19, 0.1, 0.1, CFrame.new(0, -0.45, 1), lip)
	end
	-- what makes them different
	if who == "numbers" then
		ball(head, "Hair", 2.2, 0, 0.2, -0.24, hair)
		block(
			head,
			"Parting",
			1.3,
			0.3,
			0.5,
			CFrame.new(-0.24, 0.94, 0.52) * CFrame.Angles(0.3, 0, 0.16),
			hair
		)
		for side = -1, 1, 2 do
			disc(head, "Glass" .. side, 0.76, 0.1, side * 0.42, 0.15, 0.95, { Color = hex("#20242A") })
			disc(head, "GlassIn" .. side, 0.62, 0.1, side * 0.42, 0.15, 0.965, { Color = hex("#EEF4FA") })
		end
		block(head, "Bridge", 0.3, 0.08, 0.1, CFrame.new(0, 0.2, 1.08), { Color = hex("#20242A") })
		block(body, "Shirt", 0.8, 1.3, 0.1, CFrame.new(0, -1.95, 0.45), { Color = WHITE })
		block(body, "Tie", 0.26, 1.3, 0.1, CFrame.new(0, -1.95, 0.53), { Color = RED })
		block(body, "Calculator", 0.6, 0.12, 0.8, CFrame.new(1.65, -2.06, 1.1), { Color = INK })
		block(
			body,
			"Digits",
			0.46,
			0.13,
			0.2,
			CFrame.new(1.65, -2.05, 0.9),
			{ Color = hex("#9FE3B4"), Material = NEON }
		)
	elseif who == "safety" then
		ball(head, "HairSide", 2.14, 0, 0.04, -0.2, hair)
		ball(head, "Helmet", 2.36, 0, 0.44, -0.16, { Color = hex("#FFD21F") })
		head.add(
			"Brim",
			Vector3.new(0.12, 2.5, 2.5),
			CFrame.new(0, 0.62, 0.02) * CFrame.Angles(0.1, 0, 0) * UPRIGHT,
			{ Shape = CYLINDER, Color = hex("#F0B400") }
		)
		block(head, "Ridge", 0.3, 0.3, 1.9, CFrame.new(0, 1.5, -0.1), { Color = hex("#F0B400") })
		for side = -1, 1, 2 do
			block(
				body,
				"Stripe" .. side,
				0.26,
				1.5,
				0.1,
				CFrame.new(side * 0.72, -2.1, 0.46),
				{ Color = hex("#F4FF7A"), Material = NEON }
			)
		end
		block(body, "Zip", 0.08, 1.5, 0.1, CFrame.new(0, -2.1, 0.45), { Color = INK })
	elseif who == "tech" then
		ball(head, "Hair", 2.2, 0, 0.24, -0.22, hair)
		ball(head, "Bun", 0.8, 0, 1.2, -0.2, hair)
		ball(head, "Beard", 1.94, 0, -0.32, -0.08, hair)
		for side = -1, 1, 2 do
			head.add(
				"Phone" .. side,
				Vector3.new(0.3, 0.72, 0.72),
				CFrame.new(side * 1.14, 0, 0),
				{ Shape = CYLINDER, Color = INK }
			)
			disc(head, "PhoneRing" .. side, 0.1, 0.4, side * 1.22, 0, 0.32, { Color = RED })
		end
		block(
			head,
			"Mic",
			0.08,
			0.08,
			1.05,
			CFrame.new(-1.02, -0.42, 0.62) * CFrame.Angles(0.35, -0.42, 0),
			{ Color = INK }
		)
		ball(head, "MicTip", 0.2, -0.66, -0.62, 0.94, { Color = INK })
		block(
			body,
			"CollarL",
			0.6,
			0.2,
			0.2,
			CFrame.new(-0.3, -1.4, 0.42) * CFrame.Angles(0, 0, -0.5),
			{ Color = RED }
		)
		block(
			body,
			"CollarR",
			0.6,
			0.2,
			0.2,
			CFrame.new(0.3, -1.4, 0.42) * CFrame.Angles(0, 0, 0.5),
			{ Color = RED }
		)
		block(body, "Driver", 0.14, 0.14, 0.7, CFrame.new(1.6, -2.04, 1.1), { Color = RED })
		block(
			body,
			"DriverTip",
			0.06,
			0.06,
			0.5,
			CFrame.new(1.6, -2.04, 0.6),
			{ Color = hex("#C9CED6"), Material = METAL }
		)
	elseif who == "sleepy" then
		ball(head, "HairL", 0.8, -0.86, 0.26, -0.1, hair)
		ball(head, "HairR", 0.8, 0.86, 0.26, -0.1, hair)
		ball(head, "HairL2", 0.62, -0.92, -0.16, -0.16, hair)
		ball(head, "HairR2", 0.62, 0.92, -0.16, -0.16, hair)
		for i = 1, 4 do
			local px = (i - 2.5) * 0.26
			ball(
				head,
				"Moustache" .. i,
				0.34,
				px,
				-0.3 - math.abs(px) * 0.16,
				0.98 - math.abs(px) * 0.2,
				hair
			)
		end
		block(
			body,
			"Pillow",
			1.7,
			0.3,
			0.8,
			CFrame.new(0.2, -2.02, 0.9),
			{ Color = hex("#DCE9FF"), Material = FABRIC }
		)
	else
		for i = 0, 8 do
			local a = math.pi * (-0.16 + i / 8 * 1.32)
			ball(head, "Curl" .. i, 0.92, math.cos(a) * 1, math.sin(a) * 0.94 + 0.12, -0.12, hair)
		end
		for i = 1, 4 do
			ball(head, "Fringe" .. i, 0.6, (i - 2.5) * 0.42, 0.86, 0.5, hair)
		end
		ball(body, "Paw", 0.5, 0, -2, 0.34, { Color = WHITE })
		for i = -1, 1 do
			ball(body, "Toe" .. i, 0.24, i * 0.26, -1.64 - math.abs(i) * 0.07, 0.42, { Color = WHITE })
		end
		-- a cat on the table, nobody invited it
		ball(body, "Cat", 0.8, 1.75, -1.76, 0.9, { Color = hex("#3A3F47") })
		ball(body, "CatHead", 0.62, 1.75, -1.24, 1.05, { Color = hex("#3A3F47") })
		for side = -1, 1, 2 do
			block(
				body,
				"CatEar" .. side,
				0.2,
				0.2,
				0.1,
				CFrame.new(1.75 + side * 0.2, -0.95, 1.05) * CFrame.Angles(0, 0, 0.78),
				{ Color = hex("#3A3F47") }
			)
			ball(
				body,
				"CatEye" .. side,
				0.13,
				1.75 + side * 0.13,
				-1.2,
				1.33,
				{ Color = hex("#FFE14D"), Material = NEON }
			)
		end
	end
	-- the name plate
	local plate =
		BoardKit.part(board, "Name", Vector3.new(2.5, 0.62, 0.08), CFrame.new(x, -3.62, 3.2), { Color = INK })
	UIKit.label({
		Size = UDim2.fromScale(1, 1),
		Text = look.name,
		TextSize = 54,
		TextXAlignment = CENTER,
		bold = true,
		Parent = BoardKit.screen(plate, 250, 62),
	})
	local self = {
		who = who,
		x = x,
		mood = BoardKit.spring(0, 90, 11),
		stand = BoardKit.spring(0, 90, 10),
		asleep = false,
		clap = 0,
		surprise = 0,
		look = Vector2.zero,
	} :: any
	local phase = x * 0.7
	local shut = 0
	local ox = 0
	self.step = function(delta: number, time: number, nod: number, still: boolean)
		local m = BoardKit.step(self.mood, delta)
		local up = BoardKit.step(self.stand, delta)
		if still then
			nod = 0
		end
		self.surprise = math.max(self.surprise - delta, 0)
		local breath = if still then 0 else math.sin(time * 1.6 + phase) * 0.03
		local tilt = if self.asleep
			then 0.24
			else 0.05 * math.sin(time * 0.7 + phase) * (if still then 0 else 1)
		local hop = if self.clap > 0 and not still
			then math.abs(math.sin(time * self.clap * 0.5)) * 0.14
			else 0
		local base = Vector3.new(x, -0.78 + up * 1.05 + breath + hop, 1.5)
		body.pose(CFrame.new(base))
		-- hands
		for side = -1, 1, 2 do
			local elbow = Vector3.new(side * 1.3, -2.02, 0.35)
			local hand = Vector3.new(side * 0.72, -1.88, 1.05)
			if self.clap > 0 then
				local beat = if still then 0.3 else math.abs(math.sin(time * self.clap))
				hand = Vector3.new(side * (0.2 + 0.5 * beat), -1.5, 1.12)
				elbow = Vector3.new(side * 1.3, -2, 0.45)
			end
			body.move("Hand" .. side, CFrame.new(hand))
			body.move("Arm" .. side, CFrame.lookAt((elbow + hand) / 2, hand) * FACING)
		end
		-- head
		local down = if self.asleep then 0.3 else 0
		local drop = if self.asleep then -0.22 else 0
		head.pose(
			CFrame.new(base + Vector3.new(tilt * -0.6, drop - nod * 0.12, 0.06))
				* CFrame.Angles(down + nod * 0.13 - m * 0.05, 0, tilt)
		)
		local aim = self.look - Vector2.new(x, base.Y)
		aim = if aim.Magnitude > 0.1 then aim.Unit * 0.11 else Vector2.zero
		ox += (aim.X - ox) * math.min(delta * 9, 1)
		local blink = (time + phase * 1.7) % 4.1 < 0.11 and not still
		local wide = self.surprise > 0
		shut += ((if self.asleep then 1 elseif blink then 1 elseif wide then 0 elseif m < -0.35 then 0.55 else 0) - shut) * math.min(
			delta * 22,
			1
		)
		for side = -1, 1, 2 do
			head.move(
				"Pupil" .. side,
				CFrame.new(side * 0.4 + ox, 0.16 + aim.Y * 0.7, if shut > 0.8 then 0.6 else 1)
			)
			head.move("Lid" .. side, CFrame.new(side * 0.4, 0.42 - 0.24 * shut, 0.66 + 0.16 * shut))
			head.move("Lash" .. side, CFrame.new(side * 0.4, 0.04, if shut > 0.8 then 1.1 else 0.5))
			local lift = if wide then 0.2 else m * 0.09
			head.move(
				"Brow" .. side,
				CFrame.new(side * 0.42, 0.62 + lift, 1)
					* CFrame.Angles(0, 0, side * (if m < 0 then -m * 0.42 else -0.12))
			)
			head.move("Blush" .. side, CFrame.new(side * 0.66, -0.26, if m > 0.5 then 0.68 else 0.4))
		end
		-- mouth: a curve that follows the mood
		local mouthY = if who == "sleepy" then -0.6 else -0.5
		for i = 1, 7 do
			local t = (i - 4) / 3
			local px = t * (0.4 + 0.08 * math.abs(m))
			local py = mouthY + m * 0.26 * (t * t - 0.45)
			local out = math.sqrt(math.max(R * R - px * px - py * py, 0.1)) + 0.02
			if self.asleep then
				out = 0.4
			end
			head.move("Lip" .. i, CFrame.new(px, py, out) * CFrame.Angles(0, 0, math.atan(m * 1.15 * t)))
		end
		local open = self.asleep or m > 0.75 or wide
		local oy = mouthY - (if self.asleep then 0 else 0.02)
		head.move("Open", CFrame.new(0, oy, if open then 0.97 else 0.4) * FACING)
		head.move("Tongue", CFrame.new(0, oy - 0.1, if m > 0.75 and not self.asleep then 1 else 0.4) * FACING)
	end
	return self
end

-- A thought bubble. show(wish) fills it, state colours it.
export type Bubble = {
	mover: BoardKit.Mover,
	show: (want: string, bored: string?, star: boolean) -> (),
	answer: (mood: number) -> (),
	hide: () -> (),
	hop: () -> (),
}
function Things.bubble(board: BoardKit.Board, x: number, y: number): Bubble
	local p = BoardKit.prop(board, "Bubble")
	local w, h = 2.7, 1.85
	local edge = { Color = hex("#C4CCD6") }
	p.add("Rim", Vector3.new(w + 0.16, h - 0.5, 0.1), CFrame.new(0, 0, -0.06), edge)
	p.add("Rim2", Vector3.new(w - 0.5, h + 0.16, 0.1), CFrame.new(0, 0, -0.06), edge)
	p.add("Fill", Vector3.new(w, h - 0.6, 0.12), CFrame.new(), { Color = WHITE })
	p.add("Fill2", Vector3.new(w - 0.6, h, 0.12), CFrame.new(), { Color = WHITE })
	for sx = -1, 1, 2 do
		for sy = -1, 1, 2 do
			local at = CFrame.new(sx * (w / 2 - 0.33), sy * (h / 2 - 0.33), 0) * FACING
			p.add(
				`RimC{sx}{sy}`,
				Vector3.new(0.1, 0.84, 0.84),
				at * CFrame.new(0.06, 0, 0),
				{ Shape = CYLINDER, Color = edge.Color }
			)
			p.add(`FillC{sx}{sy}`, Vector3.new(0.12, 0.68, 0.68), at, { Shape = CYLINDER, Color = WHITE })
		end
	end
	p.add(
		"Puff1",
		Vector3.new(0.12, 0.42, 0.42),
		CFrame.new(-0.5, -h / 2 - 0.24, 0) * FACING,
		{ Shape = CYLINDER, Color = WHITE }
	)
	p.add(
		"Puff2",
		Vector3.new(0.12, 0.24, 0.24),
		CFrame.new(-0.32, -h / 2 - 0.5, 0) * FACING,
		{ Shape = CYLINDER, Color = WHITE }
	)
	local face = p.add("Face", Vector3.new(w, h, 0.02), CFrame.new(0, 0, 0.08), { Transparency = 1 })
	local gui = BoardKit.screen(face, 270, 185)
	local star = p.add(
		"Star",
		Vector3.new(0.12, 0.95, 0.95),
		CFrame.new(w / 2 - 0.1, h / 2 - 0.1, 0.1) * FACING,
		{ Shape = CYLINDER, Color = hex("#FFC83D") }
	)
	local starFace = p.add(
		"StarFace",
		Vector3.new(0.95, 0.95, 0.02),
		CFrame.new(w / 2 - 0.1, h / 2 - 0.1, 0.18),
		{ Transparency = 1 }
	)
	UIKit.label({
		Size = UDim2.fromScale(1, 1),
		Text = "x2",
		TextColor3 = INK,
		TextSize = 62,
		TextXAlignment = CENTER,
		heavy = true,
		Parent = BoardKit.screen(starFace, 95, 95),
	})
	local mover = BoardKit.mover(p, x, y, 1.9, 0.01)
	local function rim(color: Color3)
		for id, part in p.parts do
			if string.sub(id, 1, 3) == "Rim" then
				part.Color = color
			end
		end
	end
	return {
		mover = mover,
		show = function(want: string, bored: string?, double: boolean)
			gui:ClearAllChildren()
			rim(if double then hex("#FFC83D") else hex("#C4CCD6"))
			star.Transparency = if double then 0 else 1
			local starGui = starFace:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui
			starGui.Enabled = double
			if bored then
				Things.picture(gui, want, 14, 26, 134)
				Things.picture(gui, bored, 176, 70, 80)
				UIKit.box(gui, 216, 110, 106, 11, RED, { c = true, rot = 45, r = 5, z = 5 })
				UIKit.box(gui, 216, 110, 106, 11, RED, { c = true, rot = -45, r = 5, z = 5 })
			else
				Things.picture(gui, want, 62, 20, 146)
			end
			mover.go(x, y, 1.9, 0.92)
		end,
		answer = function(mood: number)
			rim(if mood > 0 then hex("#2FB878") elseif mood < 0 then RED else hex("#8A9099"))
			mover.go(x, y - 0.3, 1.9, 0.76) -- smaller, so that the slide can be seen
			mover.size.speed = if mood > 0 then 5 else -2
			mover.y.speed = if mood > 0 then 6 else -3
			mover.awake = true
		end,
		hide = function()
			mover.go(x, y - 1, 1.6, 0.01)
		end,
		hop = function()
			mover.y.speed = 3
			mover.awake = true
		end,
	}
end

-- The flip chart; paper = where the drawing goes.
Things.PAPER = Vector2.new(4.5, 4)
function Things.flipchart(board: BoardKit.Board): BoardKit.Mover
	local p = BoardKit.prop(board, "FlipChart")
	local w, h = Things.PAPER.X, Things.PAPER.Y
	local steel = { Color = hex("#A9B0BA"), Material = METAL }
	for side = -1, 1, 2 do
		p.add(
			"Leg" .. side,
			Vector3.new(0.18, 9.6, 0.18),
			CFrame.new(side * 1.9, -2.6, -0.3) * CFrame.Angles(0, 0, side * 0.05),
			steel
		)
	end
	p.add("Board", Vector3.new(w + 0.4, h + 0.4, 0.16), CFrame.new(0, 0, -0.1), { Color = hex("#5C636D") })
	p.add("Paper", Vector3.new(w, h, 0.06), CFrame.new(0, 0, 0.02), { Color = hex("#FDFCF7") })
	p.add("Clamp", Vector3.new(w + 0.5, 0.36, 0.34), CFrame.new(0, h / 2 + 0.1, 0.06), { Color = RED })
	p.add("Ledge", Vector3.new(w + 0.4, 0.14, 0.5), CFrame.new(0, -h / 2 - 0.2, 0.2), steel)
	return BoardKit.mover(p, 17, 3.9, 0.95)
end

return Things
