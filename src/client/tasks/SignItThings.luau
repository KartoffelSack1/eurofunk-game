--!strict
-- The things on the desk of Sign It: sheets that bend, icons, tray, shredder, pen, cup, magnifier, paper planes.
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local Things = {}
local hex = Color3.fromHex
local WHITE, INK, RED = hex("#FFFFFF"), hex("#1A1D21"), hex("#E4003B")
local CENTER = Enum.TextXAlignment.Center
local WOOD, METAL, NEON, FABRIC, GLASS =
	Enum.Material.Wood, Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Fabric, Enum.Material.Glass
local CYLINDER, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local FACING = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder that looks at the player
Things.FACING = FACING

type Props = { [string]: any }
export type Item = { y: number, h: number, draw: (parent: Instance, y: number) -> () } -- one thing on a sheet
export type Extra = { part: BasePart, band: number, size: Vector3, at: CFrame }
export type Sheet = {
	model: Model,
	w: number,
	h: number,
	count: number,
	leaves: { { BasePart } }, -- 1 = front page
	extras: { Extra }, -- stickers and ink on the front page
	shadow: BasePart,
	x: BoardKit.Spring,
	y: BoardKit.Spring,
	z: BoardKit.Spring,
	size: BoardKit.Spring,
	roll: BoardKit.Spring, -- degrees
	pitch: BoardKit.Spring,
	yaw: BoardKit.Spring,
	bend: BoardKit.Spring, -- radians from edge to edge, the ends hang down
	lift: BoardKit.Spring, -- 0..1: the front page rolls up
	rest: number, -- how much the lower edge stands up
	grab: number, -- 0 top .. 1 bottom
	floor: number?, -- below this height the shredder has eaten it
	at: CFrame,
	moving: boolean,
	items: (leaf: number, list: { Item }) -> (),
	stick: (name: string, x: number, y: number, size: Vector3, turn: number, props: Props?) -> BasePart,
	unstick: (part: BasePart) -> (),
	step: (delta: number, instant: boolean) -> (),
	destroy: () -> (),
}

Things.PX = 100 -- canvas pixels per stud

-- Icons on a square of 100 units. No rotation: rotated frames are not cut at the edge of a band.
function Things.icon(parent: Instance, name: string, x: number, y: number, size: number, color: Color3?)
	local k = size / 100
	local ink = color or INK
	local paper = hex("#FFFDF5")
	local function b(
		px: number,
		py: number,
		w: number,
		h: number,
		c: Color3,
		r: number?,
		line: number?
	): Frame
		return UIKit.box(parent, x + px * k, y + py * k, w * k, h * k, c, {
			r = if r then r * k else nil,
			t = if line then 1 else 0,
			stroke = if line then c else nil,
			sw = if line then line * k else nil,
		})
	end
	if name == "stamp" then
		b(37, 6, 26, 28, ink, 13)
		b(43, 28, 14, 26, ink)
		b(20, 50, 60, 22, ink, 8)
		b(14, 80, 72, 12, RED, 4)
	elseif name == "coin" then
		b(8, 8, 84, 84, hex("#E0A21B"), 42)
		b(17, 17, 66, 66, hex("#FFD257"), 33)
		b(38, 30, 34, 8, hex("#8A5D00"), 4)
		b(38, 62, 34, 8, hex("#8A5D00"), 4)
		b(34, 32, 9, 36, hex("#8A5D00"), 4)
		b(27, 42, 32, 6, hex("#8A5D00"), 3)
		b(27, 52, 32, 6, hex("#8A5D00"), 3)
	elseif name == "calendar" then
		b(10, 16, 80, 74, ink, 10)
		b(16, 38, 68, 46, paper, 5)
		b(10, 16, 80, 18, RED, 8)
		b(27, 6, 9, 20, ink, 4)
		b(64, 6, 9, 20, ink, 4)
		for i = 0, 2 do
			b(25 + i * 19, 45, 12, 12, if i == 1 then RED else hex("#A9B0BA"), 3)
			b(25 + i * 19, 64, 12, 12, hex("#A9B0BA"), 3)
		end
	elseif name == "train" then
		b(18, 8, 64, 70, RED, 16)
		b(27, 20, 46, 24, hex("#CDE9FF"), 5)
		b(48, 20, 4, 24, RED)
		b(27, 56, 12, 10, hex("#FFE9A8"), 5)
		b(61, 56, 12, 10, hex("#FFE9A8"), 5)
		b(24, 78, 10, 9, ink, 3)
		b(66, 78, 10, 9, ink, 3)
		b(8, 87, 84, 6, ink, 3)
	elseif name == "box" then
		b(10, 26, 80, 62, hex("#B97F3E"), 5)
		b(10, 26, 80, 16, hex("#D9A15C"), 5)
		b(42, 26, 16, 34, hex("#F1D5A3"))
		b(62, 68, 20, 12, WHITE, 2)
	elseif name == "pink" then
		b(20, 6, 60, 86, hex("#F285AE"), 6)
		for i = 0, 3 do
			b(30, 22 + i * 16, if i == 3 then 24 else 40, 6, hex("#A8315F"), 3)
		end
	elseif name == "stain" then
		b(16, 16, 68, 68, hex("#8A5A2B"), 34, 10)
		b(74, 72, 14, 14, hex("#8A5A2B"), 7)
		b(8, 34, 9, 9, hex("#8A5A2B"), 5)
	elseif name == "urgent" then
		b(6, 12, 88, 76, RED, 12)
		b(42, 22, 16, 36, WHITE, 6)
		b(42, 64, 16, 16, WHITE, 8)
	elseif name == "copy" then
		b(10, 6, 54, 70, hex("#A9B0BA"), 6)
		b(32, 22, 58, 72, ink, 6)
		b(37, 27, 48, 62, paper, 4)
		for i = 0, 2 do
			b(44, 38 + i * 15, 34, 6, hex("#A9B0BA"), 3)
		end
	end
end

function Things.text(
	list: { Item },
	x: number,
	y: number,
	w: number,
	h: number,
	text: string,
	size: number,
	props: Props?
)
	table.insert(list, {
		y = y,
		h = h,
		draw = function(parent: Instance, top: number)
			local full: Props = {
				Position = UDim2.fromOffset(x, y - top),
				Size = UDim2.fromOffset(w, h),
				Text = text,
				TextSize = size,
				TextColor3 = INK,
				TextYAlignment = Enum.TextYAlignment.Center,
				Parent = parent,
			}
			for key, value in props or {} do
				full[key] = value
			end
			-- the label of UIKit is never smaller than 16, the small print has to be
			UIKit.label(full).TextSize = size
		end,
	})
end
function Things.box(list: { Item }, x: number, y: number, w: number, h: number, color: Color3, options: any?)
	table.insert(list, {
		y = y,
		h = h,
		draw = function(parent: Instance, top: number)
			UIKit.box(parent, x, y - top, w, h, color, options)
		end,
	})
end
function Things.picture(list: { Item }, name: string, x: number, y: number, size: number, color: Color3?)
	table.insert(list, {
		y = y,
		h = size,
		draw = function(parent: Instance, top: number)
			Things.icon(parent, name, x, y - top, size, color)
		end,
	})
end

-- A sheet of paper made of bands, so it can bend. Middle of the sheet = its position.
function Things.sheet(
	board: BoardKit.Board,
	name: string,
	w: number,
	h: number,
	count: number,
	color: Color3,
	pages: number
): Sheet
	local half: number = h / 2
	local model = Instance.new("Model")
	model.Name = name
	local high = h / count
	local leaves: { { BasePart } } = {}
	for page = pages, 1, -1 do
		local bands = {}
		for i = 1, count do
			local part = BoardKit.part(board, "Band" .. i, Vector3.new(w, high, 0.05), CFrame.new(), {
				Color = if page == 1 then color else color:Lerp(INK, 0.08),
			})
			part.Parent = model
			bands[i] = part
		end
		leaves[page] = bands
	end
	local shadow = BoardKit.part(board, "Shadow", Vector3.new(w, h, 0.02), CFrame.new(), {
		Color = Color3.new(0, 0, 0),
		Transparency = 0.75,
	})
	shadow.Parent = model
	model.Parent = board.folder
	local spring = BoardKit.spring
	local s = {
		model = model,
		w = w,
		h = h,
		count = count,
		leaves = leaves,
		extras = {},
		shadow = shadow,
		x = spring(0, 170, 21),
		y = spring(0, 170, 21),
		z = spring(0.3, 200, 22),
		size = spring(1, 220, 22),
		roll = spring(0, 130, 11),
		pitch = spring(0, 130, 13),
		yaw = spring(0, 110, 15),
		bend = spring(0, 190, 10),
		lift = spring(0, 120, 17),
		rest = 0.22,
		grab = 0.5,
		at = CFrame.new(),
		moving = true,
	} :: any
	s.items = function(leaf: number, list: { Item })
		for i, part in leaves[leaf] do
			local old = part:FindFirstChildOfClass("SurfaceGui")
			if old then
				old:Destroy()
			end
			local top, tall = (i - 1) * high * Things.PX, high * Things.PX
			local gui: SurfaceGui? = nil
			for _, item in list do
				if item.y < top + tall and item.y + item.h > top then
					gui = gui or BoardKit.screen(part, math.round(w * Things.PX), math.round(tall), 0.35)
					item.draw(gui :: SurfaceGui, top)
				end
			end
		end
	end
	-- x and y from the middle of the sheet
	s.stick = function(id: string, x: number, y: number, size: Vector3, turn: number, props: Props?): BasePart
		local band = math.clamp(math.floor((half - y) / high) + 1, 1, count)
		local part = BoardKit.part(board, id, size, CFrame.new(), props)
		part.Parent = model
		local middle = half - (band - 0.5) * high
		table.insert(s.extras, {
			part = part,
			band = band,
			size = size,
			at = CFrame.new(x, y - middle, 0.03 + size.Z / 2) * CFrame.Angles(0, 0, math.rad(turn)),
		})
		s.moving = true
		return part
	end
	s.unstick = function(part: BasePart)
		for i, extra in s.extras do
			if extra.part == part then
				table.remove(s.extras, i)
				break
			end
		end
		part:Destroy()
	end
	local places: { CFrame } = table.create(count, CFrame.new())
	local angles = table.create(count, 0)
	local shownSize = 1
	local function pose()
		local k = math.max(s.size.value, 0.02)
		local grown = math.abs(k - shownSize) > 1e-4
		shownSize = k
		local step = high * k
		local base = CFrame.new(s.x.value, s.y.value, s.z.value)
			* CFrame.Angles(math.rad(s.pitch.value), math.rad(s.yaw.value), 0)
			* CFrame.Angles(0, 0, -math.rad(s.roll.value))
		s.at = base
		local anchor = math.clamp(math.floor(s.grab * count) + 1, 1, count)
		for page = #leaves, 1, -1 do
			local lift = if page == 1 and #leaves > 1 then math.clamp(s.lift.value, 0, 1.1) else 0
			local fold = count * (1 - 0.62 * lift)
			for i = 1, count do
				local angle = s.bend.value * (i - anchor) / count
				if i > count * 0.6 then
					angle -= s.rest * ((i / count - 0.6) / 0.4) ^ 2
				end
				if lift > 0.01 and i > fold then
					angle -= math.min((i - fold) * 0.62, 2.95) * math.min(lift * 3, 1)
				end
				angles[i] = angle
			end
			local depth = if page == 1 then 0 else -0.07
			local function put(i: number, y: number, z: number)
				places[i] = CFrame.new(if page == 1 then 0 else 0.07 * k, y, z + depth)
					* CFrame.Angles(angles[i], 0, 0)
			end
			local y, z = (half - (anchor - 0.5) * high) * k, 0
			put(anchor, y, z)
			local ay, az = y, z
			for i = anchor + 1, count do
				ay -= (math.cos(angles[i - 1]) + math.cos(angles[i])) * step / 2
				az -= (math.sin(angles[i - 1]) + math.sin(angles[i])) * step / 2
				put(i, ay, az)
			end
			ay, az = y, z
			for i = anchor - 1, 1, -1 do
				ay += (math.cos(angles[i + 1]) + math.cos(angles[i])) * step / 2
				az += (math.sin(angles[i + 1]) + math.sin(angles[i])) * step / 2
				put(i, ay, az)
			end
			for i, part in leaves[page] do
				if grown then
					part.Size = Vector3.new(w * k, step + 0.012, 0.05)
				end
				local at = base * places[i]
				part.CFrame = board.at * at
				if s.floor then
					local eaten = at.Y < s.floor
					part.Transparency = if eaten then 1 else 0
					local gui = part:FindFirstChildOfClass("SurfaceGui")
					if gui then
						gui.Enabled = not eaten
					end
				end
			end
			if page == 1 then
				for _, extra in s.extras do
					local at = base * places[extra.band]
					local o = extra.at
					extra.part.CFrame = board.at * at * (o - o.Position + Vector3.new(o.X * k, o.Y * k, o.Z))
					if grown then
						extra.part.Size = Vector3.new(extra.size.X * k, extra.size.Y * k, extra.size.Z)
					end
					if s.floor and at.Y < s.floor then
						extra.part.CFrame = board.at * CFrame.new(at.X, at.Y, -3)
					end
				end
			end
		end
		local far = math.max(s.z.value, 0)
		shadow.Size = Vector3.new(w * k * (1 + far * 0.02), h * k * (1 + far * 0.02), 0.02)
		shadow.Transparency = if s.floor then 1 else 0.7 + math.min(far * 0.06, 0.2)
		shadow.CFrame = board.at
			* CFrame.new(
				s.x.value + 0.06 + far * 0.16,
				s.y.value - 0.08 - far * 0.2,
				math.max(s.z.value - 0.16 - far * 0.7, 0.07)
			)
			* CFrame.Angles(0, 0, -math.rad(s.roll.value))
	end
	local all = { s.x, s.y, s.z, s.size, s.roll, s.pitch, s.yaw, s.bend, s.lift }
	s.step = function(delta: number, instant: boolean)
		local busy = s.moving
		s.moving = false
		for _, one in all do
			if instant then
				BoardKit.set(one, one.goal)
			end
			if math.abs(one.goal - one.value) > 0.002 or math.abs(one.speed) > 0.01 then
				BoardKit.step(one, delta)
				busy = true
			end
		end
		if busy or instant then
			pose()
		end
	end
	s.destroy = function()
		model:Destroy()
	end
	return s
end

-- The desk --------------------------------------------------------------------------------

function Things.plate(
	board: BoardKit.Board,
	text: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	size: number,
	color: Color3?,
	ink: Color3?
): (BasePart, TextLabel)
	local part =
		BoardKit.part(board, "Plate", Vector3.new(w, h, 0.1), CFrame.new(x, y, z), { Color = color or INK })
	local gui = BoardKit.screen(part, math.round(w * 100), math.round(h * 100), 0)
	local label = UIKit.label({
		Size = UDim2.fromScale(1, 1),
		Text = text,
		TextColor3 = ink or WHITE,
		TextSize = size,
		TextXAlignment = CENTER,
		heavy = true,
		Parent = gui,
	})
	return part, label
end

function Things.desk(board: BoardKit.Board, random: Random): { beams: { BasePart }, lights: { PointLight } }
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
	local W, H = board.size.X, board.size.Y
	local rows = 7
	for i = 1, rows do
		local shade = 0.06 * random:NextNumber()
		part("Plank", W, H / rows - 0.02, 0.3, 0, H / 2 - (i - 0.5) * H / rows, -0.15, {
			Color = hex("#7F5A3C"):Lerp(hex("#4A3020"), shade * 4),
			Material = WOOD,
		})
	end
	part("Under", W - 0.1, H - 0.1, 0.2, 0, 0, -0.24, { Color = hex("#3A2213") })
	for _, side in { -1, 1 } do
		part(
			"Edge",
			0.2,
			H + 0.4,
			0.44,
			side * (W / 2 + 0.1),
			0,
			-0.1,
			{ Color = hex("#5B3820"), Material = WOOD }
		)
		part("Edge", W, 0.2, 0.44, 0, side * (H / 2 + 0.1), -0.1, { Color = hex("#5B3820"), Material = WOOD })
	end
	-- the writing pad
	part("Pad", 8.3, 9.1, 0.06, 0, -1.35, 0.03, { Color = hex("#23282F"), Material = FABRIC })
	for _, side in { -1, 1 } do
		part("Stitch", 0.05, 8.7, 0.02, side * 3.96, -1.35, 0.07, { Color = RED })
		part("Stitch", 7.9, 0.05, 0.02, 0, -1.35 + side * 4.36, 0.07, { Color = RED })
	end
	-- the sun through the window
	local beams = {}
	for i = 0, 1 do
		for j = 0, 1 do
			local beam = BoardKit.part(
				board,
				"Sun",
				Vector3.new(3.1, 3.4, 0.01),
				CFrame.new(-6.2 + i * 3.5 + j * 0.9, 1.2 + j * -3.8, 0.012) * CFrame.Angles(0, 0, 0.24),
				{ Color = hex("#FFE3AE"), Material = NEON, Transparency = 0.86 }
			)
			table.insert(beams, beam)
		end
	end
	local lights = {}
	for i = -1, 1 do
		local lamp = part("Lamp", 0.2, 0.2, 0.2, i * 7.5, 2.5, 7.5, { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 20, 0.9, hex("#FFF9F0")
		light.Parent = lamp
		lights[i + 2] = light
	end
	return { beams = beams, lights = lights }
end

-- A tray seen from above.
function Things.tray(
	board: BoardKit.Board,
	x: number,
	y: number,
	w: number,
	h: number,
	text: string
): { BasePart }
	local steel = { Color = hex("#59616C"), Material = METAL }
	BoardKit.part(
		board,
		"Tray",
		Vector3.new(w, h, 0.08),
		CFrame.new(x, y, 0.05),
		{ Color = hex("#343B44"), Material = METAL }
	)
	local rim = {}
	for _, side in { -1, 1 } do
		table.insert(
			rim,
			BoardKit.part(
				board,
				"Rim",
				Vector3.new(0.14, h, 0.5),
				CFrame.new(x + side * w / 2, y, 0.25),
				steel
			)
		)
		table.insert(
			rim,
			BoardKit.part(
				board,
				"Rim",
				Vector3.new(w, 0.14, 0.5),
				CFrame.new(x, y + side * h / 2, 0.25),
				steel
			)
		)
	end
	Things.plate(board, text, x, y - h / 2 + 0.1, 0.56, 1.7, 0.62, 58, hex("#E4003B"))
	return rim
end

-- Shreddy ---------------------------------------------------------------------------------

export type Shredder = {
	x: number,
	mouth: number, -- y of the slot
	look: Vector2, -- the eyes follow this
	open: BoardKit.Spring,
	joy: number, -- seconds of chewing left
	feed: (color: Color3) -> (),
	step: (delta: number, time: number, still: boolean) -> (),
	prop: BoardKit.Prop,
}
function Things.shredder(board: BoardKit.Board, x: number, y: number, random: Random): Shredder
	local p = BoardKit.prop(board, "Shredder")
	local body, dark = { Color = hex("#C3002F") }, { Color = hex("#7E0020") }
	local W = 4.9
	local function add(
		id: string,
		w: number,
		h: number,
		d: number,
		px: number,
		py: number,
		pz: number,
		props: Props?
	)
		return p.add(id, Vector3.new(w, h, d), CFrame.new(px, py, pz), props)
	end
	add("Shade", W + 0.5, 4.6, 0.02, 0.14, -0.3, 0.05, { Color = Color3.new(0, 0, 0), Transparency = 0.7 })
	-- upper jaw, behind the paper
	add("Jaw", W - 0.6, 1, 0.34, 0, 1.62, 0.2, body)
	add("Throat", W - 1, 0.75, 0.1, 0, 1.36, 0.4, { Color = hex("#24060D") })
	for i = -3, 3 do
		p.add(
			"ToothA" .. i,
			Vector3.new(0.05, 0.36, 0.36),
			CFrame.new(i * 0.52, 1.72, 0.44)
				* CFrame.Angles(0, math.pi / 2, 0)
				* CFrame.Angles(math.rad(135), 0, 0),
			{ Color = WHITE }
		)
	end
	-- the body, in front of the paper
	add("Body", W, 3.1, 1.3, 0, -0.55, 0.72, body)
	add("Lip", W + 0.12, 0.3, 1.4, 0, 0.92, 0.72, dark)
	add("Foot", W - 0.3, 0.22, 1.2, 0, -2.18, 0.66, dark)
	for i = -3, 3 do
		p.add(
			"ToothB" .. i,
			Vector3.new(0.05, 0.36, 0.36),
			CFrame.new(i * 0.52 + 0.26, 1.06, 1.3)
				* CFrame.Angles(0, math.pi / 2, 0)
				* CFrame.Angles(math.rad(45), 0, 0),
			{ Color = WHITE }
		)
	end
	for side = -1, 1, 2 do
		local ex = side * 2.05
		p.add(
			"Socket" .. side,
			Vector3.new(0.5, 1.36, 1.36),
			CFrame.new(ex, 1.7, 0.75) * FACING,
			{ Shape = CYLINDER, Color = hex("#C3002F") }
		)
		p.add(
			"Eye" .. side,
			Vector3.new(0.5, 1.1, 1.1),
			CFrame.new(ex, 1.7, 0.84) * FACING,
			{ Shape = CYLINDER, Color = WHITE }
		)
		p.add(
			"Pupil" .. side,
			Vector3.new(0.1, 0.46, 0.46),
			CFrame.new(ex, 1.7, 1.12) * FACING,
			{ Shape = CYLINDER, Color = INK }
		)
		p.add(
			"Glint" .. side,
			Vector3.new(0.12, 0.15, 0.15),
			CFrame.new(ex, 1.8, 1.13) * FACING,
			{ Shape = CYLINDER, Color = WHITE, Material = NEON }
		)
		add("Lid" .. side, 1.14, 0.5, 0.2, ex, 2.2, 1.16, dark)
		p.add(
			"Cheek" .. side,
			Vector3.new(0.06, 0.62, 0.62),
			CFrame.new(side * 1.98, 0.35, 1.36) * FACING,
			{ Shape = CYLINDER, Color = hex("#FF6C8F") }
		)
	end
	-- the belly
	add("Frame", 3.7, 1.75, 0.1, 0, -0.75, 1.36, { Color = hex("#2A2E34") })
	add("Belly", 3.4, 1.45, 0.04, 0, -0.75, 1.42, { Color = hex("#11151A") })
	p.pose(CFrame.new(x, y, 0))
	local self = {
		x = x,
		mouth = y + 0.9,
		look = Vector2.new(0, 0),
		open = BoardKit.spring(0, 260, 13),
		joy = 0,
		prop = p,
	} :: any
	local eaten = 0
	self.feed = function(color: Color3)
		self.joy = 1.5
		for i = 1, 13 do
			eaten += 1
			local layer = eaten // 13
			local long = 0.5 + random:NextNumber() * 0.5
			p.add(
				"Strip" .. eaten,
				Vector3.new(long, 0.085, 0.03),
				CFrame.new(
					(random:NextNumber() - 0.5) * 2.4,
					-1.36 + math.min(layer, 7) * 0.13 + random:NextNumber() * 0.24,
					1.47 + layer * 0.012
				) * CFrame.Angles(0, 0, (random:NextNumber() - 0.5) * 1.5),
				{ Color = if i % 4 == 0 then hex("#B9B4A6") else color:Lerp(INK, random:NextNumber() * 0.15) }
			)
		end
	end
	self.step = function(delta: number, time: number, still: boolean)
		local chew = 0
		if self.joy > 0 then
			self.joy -= delta
			chew = if still then 0 else math.sin(time * 34)
		end
		BoardKit.step(self.open, delta)
		local open = self.open.value
		for side = -1, 1, 2 do
			local ex = side * 2.05
			local to = self.look - Vector2.new(x + ex, y + 1.7)
			local far = math.min(to.Magnitude, 0.24)
			local aim = if to.Magnitude > 0.01 then to.Unit * far else Vector2.zero
			if self.joy > 0 then
				aim = Vector2.new(0, 0.16)
			end
			p.move("Pupil" .. side, CFrame.new(ex + aim.X, 1.7 + aim.Y, 1.12) * FACING)
			p.move("Glint" .. side, CFrame.new(ex + aim.X + 0.1, 1.82 + aim.Y, 1.13) * FACING)
			local blink = if (time + 0.4) % 4.3 < 0.12 and not still then 0.55 else 0
			local lid = if self.joy > 0 then 0.42 else blink - open * 0.16
			p.move(
				"Lid" .. side,
				CFrame.new(ex, 2.22 - lid, 1.16)
					* CFrame.Angles(0, 0, side * (if self.joy > 0 then 0.24 else -0.1))
			)
		end
		p.move("Jaw", CFrame.new(0, 1.62 + open * 0.24 + chew * 0.05, 0.2))
		p.pose(
			CFrame.new(x + chew * 0.05, y + (if chew ~= 0 then math.abs(math.sin(time * 17)) * 0.1 else 0), 0)
				* CFrame.Angles(0, 0, chew * 0.012)
		)
	end
	return self
end

-- Small things ----------------------------------------------------------------------------

-- The tip is the origin.
function Things.pen(board: BoardKit.Board): BoardKit.Prop
	local p = BoardKit.prop(board, "Pen")
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local function rod(id: string, long: number, wide: number, y: number, props: Props)
		props.Shape = CYLINDER
		p.add(id, Vector3.new(long, wide, wide), CFrame.new(0, y, 0) * up, props)
	end
	rod("Tip", 0.2, 0.08, 0.1, { Color = hex("#D7B25A"), Material = METAL })
	rod("Nose", 0.3, 0.19, 0.33, { Color = hex("#C9CED6"), Material = METAL })
	rod("Grip", 0.95, 0.3, 0.95, { Color = hex("#20242A") })
	rod("Ring", 0.12, 0.34, 1.48, { Color = RED })
	rod("Body", 1.35, 0.3, 2.2, { Color = hex("#20242A") })
	rod("Cap", 0.18, 0.24, 2.96, { Color = hex("#C9CED6"), Material = METAL })
	p.add(
		"Clip",
		Vector3.new(0.07, 0.95, 0.06),
		CFrame.new(0, 2.42, 0.2),
		{ Color = hex("#C9CED6"), Material = METAL }
	)
	return p
end
function Things.gild(p: BoardKit.Prop)
	for _, part in p.parts do
		part.Color = hex("#FFC83D")
		part.Material = METAL
		part.Reflectance = 0.25
	end
end

function Things.cup(board: BoardKit.Board): BoardKit.Prop
	local p = BoardKit.prop(board, "Cup")
	local function disc(id: string, wide: number, deep: number, z: number, props: Props)
		props.Shape = CYLINDER
		p.add(id, Vector3.new(deep, wide, wide), CFrame.new(0, 0, z) * FACING, props)
	end
	disc("Shade", 1.72, 0.02, 0.02, { Color = Color3.new(0, 0, 0), Transparency = 0.7 })
	p.move("Shade", CFrame.new(0.13, -0.17, 0.02) * FACING)
	disc("Wall", 1.6, 1, 0.52, { Color = hex("#F4F5F7") })
	disc("Band", 1.63, 0.2, 0.5, { Color = RED })
	disc("Rim", 1.38, 0.04, 1.02, { Color = hex("#CFD4DB") })
	disc("Coffee", 1.32, 0.05, 1.03, { Color = hex("#5A3416") })
	disc("Foam", 0.72, 0.05, 1.04, { Color = hex("#B98350") })
	disc("FoamIn", 0.42, 0.05, 1.05, { Color = hex("#E2BE92") })
	p.add(
		"HandleA",
		Vector3.new(0.62, 0.2, 0.3),
		CFrame.new(-0.95, 0.3, 0.5) * CFrame.Angles(0, 0, 0.3),
		{ Color = hex("#E3E6EA") }
	)
	p.add(
		"HandleB",
		Vector3.new(0.62, 0.2, 0.3),
		CFrame.new(-0.95, -0.3, 0.5) * CFrame.Angles(0, 0, -0.3),
		{ Color = hex("#E3E6EA") }
	)
	p.add("HandleC", Vector3.new(0.2, 0.56, 0.3), CFrame.new(-1.22, 0, 0.5), { Color = hex("#E3E6EA") })
	return p
end

-- A reading glass: a wide lens with a handle.
Things.LENS = Vector2.new(5, 1.35)
function Things.lens(board: BoardKit.Board): (BoardKit.Prop, TextLabel)
	local p = BoardKit.prop(board, "Lens")
	local w, h = Things.LENS.X, Things.LENS.Y
	local steel = { Color = hex("#D5DAE1"), Material = METAL }
	p.add(
		"Shade",
		Vector3.new(w + 0.2, h + 0.2, 0.02),
		CFrame.new(0.12, -0.14, -0.1),
		{ Color = Color3.new(0, 0, 0), Transparency = 0.75 }
	)
	local glass = p.add(
		"Glass",
		Vector3.new(w, h, 0.08),
		CFrame.new(),
		{ Color = hex("#EAF6FF"), Material = GLASS, Transparency = 0.12 }
	)
	for side = -1, 1, 2 do
		p.add(
			"RimX" .. side,
			Vector3.new(0.16, h + 0.32, 0.26),
			CFrame.new(side * (w / 2 + 0.08), 0, 0),
			steel
		)
		p.add("RimY" .. side, Vector3.new(w, 0.16, 0.26), CFrame.new(0, side * (h / 2 + 0.08), 0), steel)
	end
	p.add("Neck", Vector3.new(0.3, 0.2, 0.2), CFrame.new(w / 2 + 0.3, 0, 0), steel)
	p.add("Handle", Vector3.new(1.1, 0.36, 0.3), CFrame.new(w / 2 + 0.95, 0, 0), { Color = RED })
	local gui = BoardKit.screen(glass, math.round(w * 100), math.round(h * 100), 0)
	UIKit.box(gui, 0, 0, w * 100, h * 45, WHITE, { fade = { 0.35, 1 }, z = 3 })
	local label = UIKit.label({
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -28, 1, 0),
		Text = "",
		TextColor3 = INK,
		TextSize = 58,
		TextXAlignment = CENTER,
		bold = true,
		ZIndex = 4,
		Parent = gui,
	})
	return p, label
end

-- A paper plane, nose to +Y.
function Things.plane(board: BoardKit.Board, color: Color3): BoardKit.Prop
	local p = BoardKit.prop(board, "Plane")
	local long, wide = 2.1, 0.8
	for side = -1, 1, 2 do
		local wing = CFrame.Angles(0, side * 0.32, 0)
			* CFrame.fromMatrix(
				Vector3.new(side * wide / 2, 0, 0),
				Vector3.new(0, 0, side),
				Vector3.new(0, 1, 0),
				Vector3.new(-side, 0, 0)
			)
		p.add(
			"Wing" .. side,
			Vector3.new(0.05, long, wide),
			wing,
			{ Class = "WedgePart", Color = color:Lerp(INK, if side > 0 then 0.1 else 0) }
		)
	end
	p.add(
		"Keel",
		Vector3.new(0.05, long, 0.34),
		CFrame.fromMatrix(
			Vector3.new(0, 0, -0.17),
			Vector3.new(-1, 0, 0),
			Vector3.new(0, 1, 0),
			Vector3.new(0, 0, -1)
		),
		{
			Class = "WedgePart",
			Color = color:Lerp(INK, 0.22),
		}
	)
	return p
end

-- What stands behind the pad in level 1 and 2.
function Things.decor(board: BoardKit.Board)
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
	part("Sign", 4.6, 1.15, 0.4, -0.7, 4.5, 0.25, { Color = hex("#4A2C18"), Material = WOOD })
	Things.plate(board, "THE BIG OFFICE", -0.7, 4.5, 0.48, 4.3, 0.85, 62, hex("#D9B25C"), hex("#3A2408"))
	-- a cactus from above, it is called Bernd
	local function disc(
		id: string,
		x: number,
		y: number,
		z: number,
		wide: number,
		deep: number,
		color: string
	)
		BoardKit.part(
			board,
			id,
			Vector3.new(deep, wide, wide),
			CFrame.new(x, y, z) * FACING,
			{ Shape = CYLINDER, Color = hex(color) }
		)
	end
	disc("Pot", 3.4, 4.5, 0.4, 1.9, 0.8, "#C96F3B")
	disc("Soil", 3.4, 4.5, 0.8, 1.6, 0.06, "#4A3323")
	for i = 1, 8 do
		local a = i * math.pi / 4
		BoardKit.part(
			board,
			"Rib",
			Vector3.new(0.5, 0.5, 0.5),
			CFrame.new(3.4 + math.cos(a) * 0.36, 4.5 + math.sin(a) * 0.36, 1),
			{ Shape = BALL, Color = hex(if i % 2 == 0 then "#3F8F4E" else "#54A862") }
		)
	end
	BoardKit.part(
		board,
		"Rib",
		Vector3.new(0.8, 0.8, 0.8),
		CFrame.new(3.4, 4.5, 1.15),
		{ Shape = BALL, Color = hex("#5DB56C") }
	)
	for i = 1, 5 do
		local a = i * math.pi * 0.4
		BoardKit.part(
			board,
			"Petal",
			Vector3.new(0.24, 0.24, 0.24),
			CFrame.new(3.4 + math.cos(a) * 0.16, 4.5 + math.sin(a) * 0.16, 1.56),
			{ Shape = BALL, Color = hex("#FF6FA0") }
		)
	end
end

-- The auditor of level 3 on a video call: returns look(point, mood).
function Things.auditor(board: BoardKit.Board): (time: number, look: Vector2, angry: boolean) -> ()
	local x, y, w, h = 0, 4.45, 4.7, 2.45
	BoardKit.part(board, "Tablet", Vector3.new(w + 0.3, h + 0.3, 0.3), CFrame.new(x, y, 0.3), { Color = INK })
	local screen = BoardKit.part(
		board,
		"TabletScreen",
		Vector3.new(w, h, 0.04),
		CFrame.new(x, y, 0.47),
		{ Color = hex("#33404F") }
	)
	local gui = BoardKit.screen(screen, 470, 245)
	local b = UIKit.box
	b(gui, 0, 0, 470, 245, hex("#5F7A92"), { to = hex("#2F3F50") })
	b(gui, 340, 30, 100, 130, hex("#7B5B3E"), { r = 4 })
	for i = 0, 3 do
		b(
			gui,
			350 + i * 21,
			42,
			16,
			48,
			hex(({ "#C9CED6", "#E4003B", "#C9CED6", "#8A9099" })[i + 1]),
			{ r = 2 }
		)
		b(gui, 350 + i * 21, 100, 16, 48, hex("#A9B0BA"), { r = 2 })
	end
	b(gui, 135, 200, 200, 80, hex("#3B414A"), { r = 40 })
	b(gui, 218, 196, 34, 60, RED, { r = 6 })
	local head = b(gui, 235, 128, 148, 178, hex("#F0C7A4"), { c = true, r = 66 })
	b(head, 4, 6, 140, 34, hex("#9AA0A8"), { r = 17 })
	b(head, -8, 24, 20, 60, hex("#9AA0A8"), { r = 9 })
	b(head, 136, 24, 20, 60, hex("#9AA0A8"), { r = 9 })
	local pupils, brows = {}, {}
	for i, ex in { 38, 110 } do
		b(head, ex, 84, 62, 56, hex("#20242A"), { c = true, r = 20 })
		b(head, ex, 84, 52, 46, WHITE, { c = true, r = 16 })
		pupils[i] = b(head, ex, 84, 18, 20, INK, { c = true, r = 9 })
		brows[i] = b(head, ex, 46, 50, 9, hex("#7C828A"), { c = true, r = 4 })
	end
	b(head, 74, 80, 16, 7, hex("#20242A"), { c = true })
	b(head, 74, 112, 20, 26, hex("#E0AF88"), { c = true, r = 9 })
	local mouth = b(head, 74, 146, 46, 7, hex("#7A3B33"), { c = true, r = 3 })
	local tag = b(gui, 12, 12, 112, 36, RED, { r = 8 })
	UIKit.label({
		Size = UDim2.fromScale(1, 1),
		Text = "AUDIT",
		TextSize = 32,
		TextXAlignment = CENTER,
		heavy = true,
		Parent = tag,
	})
	return function(time: number, look: Vector2, angry: boolean)
		local to = look - Vector2.new(x, y)
		local aim = if to.Magnitude > 0.1 then to.Unit * math.min(to.Magnitude * 3, 14) else Vector2.zero
		local blink = time % 3.7 < 0.1
		for i, pupil in pupils do
			local ex = if i == 1 then 38 else 110
			pupil.Position = UDim2.fromOffset(ex + aim.X, 84 - aim.Y * 0.8)
			pupil.Size = UDim2.fromOffset(18, if blink then 3 else 20)
			local lift = if angry then 8 else math.sin(time * 0.9 + i) * 3
			brows[i].Position = UDim2.fromOffset(ex, 46 + lift)
			brows[i].Rotation = if angry then (if i == 1 then 16 else -16) else 0
		end
		mouth.Size = UDim2.fromOffset(if angry then 30 else 46, if angry then 12 else 7)
	end
end

return Things
