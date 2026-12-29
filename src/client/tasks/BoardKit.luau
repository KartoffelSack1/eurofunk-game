--!strict
--[[
Tools for the tasks that are played on a Board in the world (Wall Builder, Station Display). Not a task itself.
Board space: middle of the board = (0,0,0), x to the right and y up as the player sees it, z towards the player, in studs.
]]
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Pictures =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("tasks"):WaitForChild("WallPictures"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))

type Props = { [string]: any }
export type Board = {
	at: CFrame, -- board space -> world
	size: Vector2,
	floor: number, -- y of the floor
	folder: Folder,
	pointer: () -> (Vector3, Vector3), -- ray of the mouse in board space
	hit: (z: number) -> Vector2, -- the mouse on the plane at z
	eye: () -> Vector3,
}
export type Spring = { value: number, goal: number, speed: number, stiff: number, damp: number }
export type Prop = {
	model: Model,
	parts: { [string]: BasePart },
	add: (name: string, size: Vector3, offset: CFrame, props: Props?) -> BasePart,
	pose: (at: CFrame, scale: number?) -> (), -- board space
	move: (name: string, offset: CFrame) -> (), -- used by the next pose
	at: CFrame,
	scale: number,
}

local BoardKit = {}
BoardKit.S = 3.571 -- studs per meter
local S = BoardKit.S

function BoardKit.hex(text: string): Color3
	return Color3.fromHex(text)
end

function BoardKit.open(ctx: TaskCtx.Ctx, width: number, height: number, middle: number): Board
	local camera = workspace.CurrentCamera
	local board = ctx.board
	local at: CFrame
	local size: Vector2
	if board then
		at = board.CFrame * CFrame.Angles(0, math.pi, 0)
		size = Vector2.new(board.Size.X, board.Size.Y)
	else
		-- no map: a plain wall and floor in front of the camera
		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
		local eye = camera.CFrame.Position
		size = Vector2.new(width, height) * S
		local far = height * S / 0.72 / 2 / math.tan(math.rad(25))
		at = CFrame.lookAt(eye + flat * far, eye) * CFrame.Angles(0, math.pi, 0)
		ctx.camera(CFrame.lookAt(eye, eye + flat), 0)
	end
	local folder = Instance.new("Folder")
	folder.Name = "Board"
	folder.Parent = ctx.world
	local function pointer(): (Vector3, Vector3)
		local view, mouse = camera.ViewportSize, UserInputService:GetMouseLocation()
		local half = math.tan(math.rad(camera.FieldOfView / 2))
		local x = (mouse.X / view.X * 2 - 1) * half * view.X / view.Y
		local y = (1 - mouse.Y / view.Y * 2) * half
		local frame = camera.CFrame
		local from = at:PointToObjectSpace(frame.Position) :: Vector3
		local to =
			at:VectorToObjectSpace(frame:VectorToWorldSpace(Vector3.new(x, y, -1)) :: Vector3) :: Vector3
		return from, to
	end
	local result: Board = {
		at = at,
		size = size,
		floor = -middle * S,
		folder = folder,
		pointer = pointer,
		hit = function(z)
			local from, to = pointer()
			local k = if math.abs(to.Z) < 1e-4 then 0 else (z - from.Z) / to.Z
			return Vector2.new(from.X + to.X * k, from.Y + to.Y * k)
		end,
		eye = function()
			return at:PointToObjectSpace(camera.CFrame.Position) :: Vector3
		end,
	}
	if not board then
		local w, h = size.X * 2.4, size.Y * 2.4
		BoardKit.part(result, "Floor", Vector3.new(w, 0.4, 40), CFrame.new(0, result.floor - 0.2, 14), {
			Color = Color3.fromHex("#4B5058"),
			Material = Enum.Material.Concrete,
		})
		BoardKit.part(result, "Back", Vector3.new(w, h, 0.4), CFrame.new(0, h / 2 + result.floor, -2.6), {
			Color = Color3.fromHex("#2B3037"),
		})
	end
	return result
end

local function newPart(props: Props?): BasePart
	return (Instance :: any).new(if props and props.Class then props.Class else "Part")
end
local function dress(part: BasePart, props: Props?)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	for key, value in props or {} do
		if key ~= "Class" then
			(part :: any)[key] = value
		end
	end
end
function BoardKit.part(board: Board, name: string, size: Vector3, at: CFrame, props: Props?): BasePart
	local part = newPart(props)
	part.Name = name
	part.Size = size
	dress(part, props)
	part.CFrame = board.at * at
	part.Parent = board.folder
	return part
end

-- Camera place in front of the board; narrow windows (16:10) stand a little further back.
function BoardKit.view(board: Board, y: number, meters: number): CFrame
	local size = workspace.CurrentCamera.ViewportSize
	return board.at * CFrame.new(0, y, meters * S * math.max(1, 1.7 / (size.X / math.max(size.Y, 1))))
end

-- A point of board space in the design pixels of ctx.stage, for sparks and small signs.
function BoardKit.toStage(ctx: TaskCtx.Ctx, board: Board, point: Vector3): Vector2
	local camera = workspace.CurrentCamera
	local p = camera.CFrame:PointToObjectSpace(board.at * point)
	local view = camera.ViewportSize
	local half = math.tan(math.rad(camera.FieldOfView / 2)) * math.max(-p.Z, 0.1)
	local x = (p.X / half * view.Y / view.X + 1) / 2 * view.X
	local y = (1 - p.Y / half) / 2 * view.Y
	local inset = GuiService:GetGuiInset()
	local stage = ctx.stage
	local scale = math.max(stage.AbsoluteSize.X, 1) / 1240
	return (Vector2.new(x, y) - inset - stage.AbsolutePosition) / scale
end

-- Several parts that move and grow as one thing.
function BoardKit.prop(board: Board, name: string): Prop
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = board.folder
	local bits: { { part: BasePart, size: Vector3, offset: CFrame } } = {}
	local byName: { [string]: number } = {}
	local prop = { model = model, parts = {}, at = CFrame.new(), scale = 1 } :: any
	prop.add = function(id: string, size: Vector3, offset: CFrame, props: Props?): BasePart
		local part = newPart(props)
		part.Name = id
		part.Size = size
		dress(part, props)
		part.CFrame = board.at * prop.at * offset
		part.Parent = model
		table.insert(bits, { part = part, size = size, offset = offset })
		byName[id] = #bits
		prop.parts[id] = part
		return part
	end
	prop.move = function(id: string, offset: CFrame)
		bits[byName[id]].offset = offset
	end
	prop.pose = function(at: CFrame, scale: number?)
		local k = scale or 1
		local grown = math.abs(k - prop.scale) > 1e-4
		prop.at, prop.scale = at, k
		local world = board.at * at
		for _, bit in bits do
			if grown then
				bit.part.Size = bit.size * k
			end
			local o = bit.offset
			bit.part.CFrame = world * (o - o.Position + o.Position * k)
		end
	end
	return prop
end

-- A canvas on the side of a part that looks at the player.
function BoardKit.screen(part: BasePart, width: number, height: number, light: number?): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Screen"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(width, height)
	gui.LightInfluence = light or 0
	gui.ClipsDescendants = true
	gui.Active = false
	gui.Parent = part
	return gui
end

-- Motion -------------------------------------------------------------------------------------

function BoardKit.spring(value: number, stiff: number?, damp: number?): Spring
	return { value = value, goal = value, speed = 0, stiff = stiff or 260, damp = damp or 22 }
end
function BoardKit.step(s: Spring, delta: number): number
	local left = math.min(delta, 0.1)
	while left > 0 do
		local d = math.min(left, 1 / 120)
		s.speed += ((s.goal - s.value) * s.stiff - s.speed * s.damp) * d
		s.value += s.speed * d
		left -= d
	end
	return s.value
end
function BoardKit.set(s: Spring, value: number)
	s.value, s.goal, s.speed = value, value, 0
end

export type Mover = {
	prop: Prop,
	x: Spring,
	y: Spring,
	z: Spring,
	size: Spring,
	roll: Spring, -- degrees, to the right
	pitch: Spring,
	yaw: Spring,
	awake: boolean,
	go: (x: number, y: number, z: number, size: number?) -> (),
	jump: (x: number, y: number, z: number, size: number?) -> (),
	update: (delta: number, instant: boolean) -> (),
}
-- A prop on springs.
function BoardKit.mover(prop: Prop, x: number, y: number, z: number, size: number?): Mover
	local m = {
		prop = prop,
		x = BoardKit.spring(x, 300, 26),
		y = BoardKit.spring(y, 300, 26),
		z = BoardKit.spring(z, 260, 24),
		size = BoardKit.spring(size or 1, 260, 20),
		roll = BoardKit.spring(0, 240, 15),
		pitch = BoardKit.spring(0, 160, 16),
		yaw = BoardKit.spring(0, 160, 16),
		awake = true,
	} :: any
	local springs = { m.x, m.y, m.z, m.size, m.roll, m.pitch, m.yaw }
	m.go = function(tx: number, ty: number, tz: number, k: number?)
		m.x.goal, m.y.goal, m.z.goal, m.size.goal = tx, ty, tz, k or m.size.goal
		m.awake = true
	end
	m.jump = function(tx: number, ty: number, tz: number, k: number?)
		BoardKit.set(m.x, tx)
		BoardKit.set(m.y, ty)
		BoardKit.set(m.z, tz)
		BoardKit.set(m.size, k or m.size.goal)
		m.awake = true
	end
	m.update = function(delta: number, instant: boolean)
		if not m.awake then
			return
		end
		local moving = false
		for _, s in springs do
			if instant then
				BoardKit.set(s, s.goal)
			end
			BoardKit.step(s, delta)
			if math.abs(s.goal - s.value) > 0.002 or math.abs(s.speed) > 0.01 then
				moving = true
			else
				BoardKit.set(s, s.goal)
			end
		end
		prop.pose(
			CFrame.new(m.x.value, m.y.value, m.z.value)
				* CFrame.Angles(math.rad(m.pitch.value), math.rad(m.yaw.value), 0)
				* CFrame.Angles(0, 0, -math.rad(m.roll.value)),
			math.max(m.size.value, 0.01)
		)
		m.awake = moving
	end
	return m
end

-- Pictures -----------------------------------------------------------------------------------

local FONT = "rbxasset://fonts/families/TitilliumWeb.json"
local REGULAR, BOLD = Font.new(FONT, Enum.FontWeight.Regular), Font.new(FONT, Enum.FontWeight.Bold)

export type Moving = { frame: GuiObject, shape: Pictures.Shape }
-- Draws shapes of WallPictures. The rectangle x, y, w, h of their canvas fills `parent`, which is `pixels` wide.
-- Returns the shapes that can move, for BoardKit.animate.
function BoardKit.draw(
	parent: Instance,
	shapes: { Pictures.Shape },
	x: number,
	y: number,
	w: number,
	h: number,
	pixels: number
): { Moving }
	local moving = {}
	local unit = pixels / w
	for _, s in shapes do
		local frame: GuiObject
		local k = 1
		if s.text then
			local label = Instance.new("TextLabel")
			label.Text = s.text
			-- Roblox stops at 100 pixels, a scale does not
			local tall = (s.size or 16) * unit * 1.1
			k = math.max(tall / 90, 1)
			label.TextSize = tall / k
			label.FontFace = if s.bold then BOLD else REGULAR
			label.TextColor3 = Color3.fromHex(s.c)
			label.TextXAlignment = (Enum.TextXAlignment :: any)[s.align or "Center"]
			label.BackgroundTransparency = 1
			frame = label
			if k > 1 then
				local scale = Instance.new("UIScale")
				scale.Scale = k
				scale.Parent = label
			end
		else
			frame = Instance.new("Frame")
			frame.BackgroundTransparency = if s.line then 1 else s.t or 0
			frame.BackgroundColor3 = if s.to then Color3.new(1, 1, 1) else Color3.fromHex(s.c)
			if s.r and s.r > 0 then
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(math.min(s.r / math.min(s.w, s.h), 0.5), 0)
				corner.Parent = frame
			end
			if s.to then
				local gradient = Instance.new("UIGradient")
				gradient.Color = ColorSequence.new(Color3.fromHex(s.c), Color3.fromHex(s.to))
				gradient.Rotation = s.turn or 90
				gradient.Parent = frame
			end
			if s.line then
				local stroke = Instance.new("UIStroke")
				stroke.Color = Color3.fromHex(s.c)
				stroke.Thickness = s.line * unit
				stroke.Transparency = s.t or 0
				stroke.Parent = frame
			end
		end
		frame.BorderSizePixel = 0
		frame.Position = UDim2.fromScale((s.x - x) / w, (s.y - y) / h)
		frame.Size = UDim2.fromScale(s.w / w / k, s.h / h / k)
		frame.Parent = parent
		if s.anim then
			table.insert(moving, { frame = frame, shape = s })
		end
	end
	return moving
end
-- Moves the living parts of a picture. x, y, w, h as in draw.
function BoardKit.animate(moving: { Moving }, x: number, y: number, w: number, h: number, time: number)
	for _, m in moving do
		local s = m.shape
		local anim = s.anim :: Pictures.Anim
		local t = time * (anim.speed or 1) + (anim.phase or 0)
		if anim.how == "blink" then
			m.frame.Visible = t % 1 < 0.7
		elseif anim.how == "beat" then
			local k = 0.72 + 0.28 * math.sin(t * 2 * math.pi)
			m.frame.Position = UDim2.fromScale((s.x - x) / w, (s.y + s.h * (1 - k) - y) / h)
			m.frame.Size = UDim2.fromScale(s.w / w, s.h * k / h)
		else
			local k = if anim.how == "loop" then t % 1 else math.sin(t * 2 * math.pi)
			m.frame.Position =
				UDim2.fromScale((s.x + (anim.dx or 0) * k - x) / w, (s.y + (anim.dy or 0) * k - y) / h)
		end
	end
end

return BoardKit
