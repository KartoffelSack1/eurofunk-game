--!strict
-- Builds the people (and one goblin) from plain parts at the NPC markers. Nobody here is a real person:
-- the name tag shows only the role.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local UIKit = require(script.Parent:WaitForChild("UIKit"))

local Npc = {}

-- Also used as the title of the dialog box.
Npc.roles = {
	FrontDesk = "Front desk",
	ComSolLead = "Com-Sol lead",
	Colleague1 = "Colleague",
	Colleague2 = "Colleague",
	GoblinHero = "Legend of IT-Sol",
	Dispatcher = "Dispatcher",
} :: { [string]: string }

local JACKET_TEXT = "eurofunk"
local FACE_DISTANCE = 16 -- studs: turns to the player
local MOVE_DISTANCE = 90 -- studs: farther away nobody moves
local STEP = 1 / 30
local TURN_SPEED = 6

local hex = Color3.fromHex
local RED, DARK, STEEL = hex("#E4003B"), hex("#1A1D21"), hex("#A9AFB7")
local SOFTSHELL, ZIP = hex("#262B31"), hex("#4A515A")
local RUNE = hex("#5CF2E3")

type Look = {
	skin: Color3,
	hair: Color3?,
	hairStyle: string?, -- short | bun | long
	shirt: Color3,
	trousers: Color3,
	headset: boolean?,
	staff: boolean?, -- wears the work jacket
	goblin: boolean?,
	scale: number?,
}
local LOOKS: { [string]: Look } = {
	FrontDesk = {
		skin = hex("#8D5A3B"),
		hair = hex("#1F1613"),
		hairStyle = "bun",
		shirt = SOFTSHELL,
		trousers = DARK,
		staff = true,
	},
	ComSolLead = {
		skin = hex("#F1C9A5"),
		hair = hex("#8A8F96"),
		hairStyle = "short",
		shirt = SOFTSHELL,
		trousers = hex("#2F3B52"),
		headset = true,
		staff = true,
	},
	Colleague1 = {
		skin = hex("#D9A066"),
		hair = hex("#3A2418"),
		hairStyle = "long",
		shirt = SOFTSHELL,
		trousers = hex("#4A4F57"),
		staff = true,
	},
	Colleague2 = {
		skin = hex("#5C3A28"),
		hair = hex("#15110F"),
		hairStyle = "short",
		shirt = SOFTSHELL,
		trousers = hex("#2F3B52"),
		staff = true,
	},
	Dispatcher = {
		skin = hex("#F6D7BD"),
		hair = hex("#B5652A"),
		hairStyle = "bun",
		shirt = hex("#24507A"),
		trousers = DARK,
		headset = true,
	},
	GoblinHero = {
		skin = hex("#5FA83C"),
		shirt = hex("#6B4A2B"),
		trousers = hex("#3B3F33"),
		goblin = true,
		scale = 0.78,
	},
}

type Person = {
	root: Part,
	home: CFrame,
	yaw: number, -- turned away from the marker direction, radians
	torso: Motor6D,
	torsoAt: CFrame,
	head: Motor6D,
	headAt: CFrame,
	left: Motor6D,
	leftAt: CFrame,
	right: Motor6D,
	rightAt: CFrame,
	phase: number,
	goblin: boolean,
}

local folder: Folder
local people: { [Instance]: Person } = {}
local started = false

local function newPart(parent: Instance, name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Parent = parent
	return part
end

-- A part that is stuck to `base`; `at` is relative to the centre of the base.
local function stick(base: BasePart, name: string, size: Vector3, at: CFrame, color: Color3): Part
	local part = newPart(base.Parent :: Instance, name, size, color)
	local weld = Instance.new("Weld")
	weld.Part0 = base
	weld.Part1 = part
	weld.C0 = at
	weld.Parent = part
	return part
end

local function joint(base: BasePart, part: BasePart, at: CFrame, pivot: CFrame): Motor6D
	local motor = Instance.new("Motor6D")
	motor.Part0 = base
	motor.Part1 = part
	motor.C0 = at
	motor.C1 = pivot
	motor.Parent = part
	return motor
end

local function face(head: Part, k: number, goblin: boolean)
	local front = -head.Size.Z / 2
	local function dot(
		name: string,
		x: number,
		y: number,
		w: number,
		h: number,
		color: Color3,
		turn: number?
	): Part
		return stick(
			head,
			name,
			Vector3.new(w * k, h * k, 0.08 * k),
			CFrame.new(x * k, y * k, front - 0.02 * k) * CFrame.Angles(0, 0, turn or 0),
			color
		)
	end
	local eye = if goblin then 0.26 else 0.17
	for _, side in { -1, 1 } do
		if goblin then
			dot("EyeGlow", side * 0.3, 0.12, 0.34, 0.3, hex("#FFE27A"))
		end
		local pupil = dot("Eye", side * 0.3, 0.12, eye * 0.7, eye, DARK)
		pupil.Size += Vector3.new(0, 0, 0.04 * k)
		dot("Smile", side * 0.24, -0.27, 0.2, 0.08, DARK, side * 0.6)
		if goblin then
			dot("Brow", side * 0.3, 0.34, 0.4, 0.09, hex("#2F5C1E"), side * -0.15)
		end
	end
	dot("Smile", 0, -0.32, 0.34, 0.08, DARK)
end

local function hair(head: Part, k: number, color: Color3, style: string)
	local function lock(name: string, size: Vector3, at: Vector3)
		stick(head, name, size * k, CFrame.new(at * k), color)
	end
	lock("Hair", Vector3.new(1.32, 0.32, 1.32), Vector3.new(0, 0.62, 0.02))
	lock(
		"HairBack",
		Vector3.new(1.32, if style == "long" then 1.5 else 0.7, 0.24),
		Vector3.new(0, if style == "long" then 0 else 0.35, 0.6)
	)
	if style == "bun" then
		lock("Bun", Vector3.new(0.6, 0.6, 0.6), Vector3.new(0, 0.95, 0.4))
	end
end

local function headset(head: Part, k: number)
	stick(head, "Band", Vector3.new(1.5, 0.12, 0.22) * k, CFrame.new(0, 0.84 * k, 0), DARK)
	for _, side in { -1, 1 } do
		stick(
			head,
			"BandSide",
			Vector3.new(0.12, 0.8, 0.2) * k,
			CFrame.new(side * 0.72 * k, 0.45 * k, 0),
			DARK
		)
		stick(
			head,
			"EarCup",
			Vector3.new(0.2, 0.46, 0.46) * k,
			CFrame.new(side * 0.72 * k, 0.02 * k, 0),
			DARK
		)
	end
	stick(
		head,
		"Boom",
		Vector3.new(0.08, 0.08, 0.75) * k,
		CFrame.new(-0.7 * k, -0.24 * k, -0.42 * k) * CFrame.Angles(0, -0.25, 0),
		DARK
	)
	stick(
		head,
		"Microphone",
		Vector3.new(0.18, 0.14, 0.14) * k,
		CFrame.new(-0.56 * k, -0.24 * k, -0.8 * k),
		RED
	)
end

-- Dark softshell: a zip, and a small red ring with the white word on the chest.
local function jacket(torso: Part, k: number)
	stick(torso, "Zip", Vector3.new(0.07, 1.9, 0.04) * k, CFrame.new(0, 0, -0.51 * k), ZIP)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 150
	local ring = Instance.new("Frame")
	ring.Name = "Mark"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundTransparency = 1
	ring.Position = UDim2.fromScale(0.59, 0.27)
	ring.Size = UDim2.fromOffset(20, 20)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = RED
	stroke.Thickness = 6
	stroke.Parent = ring
	ring.Parent = gui
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.655, 0.265)
	label.Size = UDim2.fromScale(0.31, 0.14)
	label.FontFace = UIKit.fontBold
	label.TextScaled = true
	label.TextColor3 = UIKit.colors.white
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = JACKET_TEXT
	label.Parent = gui
	gui.Parent = torso
	torso:SetAttribute("Logo", true)
end

local function goblinGear(torso: Part, head: Part, rightArm: Part, k: number, skin: Color3)
	-- long ears that point up and out, a big nose, a chin that has seen things
	for _, side in { -1, 1 } do
		local ear = CFrame.new(side * 0.62 * k, 0.16 * k, 0.05 * k) * CFrame.Angles(0, 0, side * 0.35)
		stick(head, "Ear", Vector3.new(0.7, 0.46, 0.16) * k, ear * CFrame.new(side * 0.3 * k, 0, 0), skin)
		stick(
			head,
			"EarTip",
			Vector3.new(0.5, 0.24, 0.14) * k,
			ear * CFrame.new(side * 0.85 * k, 0.06 * k, 0),
			skin
		)
	end
	stick(head, "Nose", Vector3.new(0.28, 0.3, 0.42) * k, CFrame.new(0, -0.06 * k, -0.78 * k), hex("#4C8C2F"))
	stick(head, "Goggles", Vector3.new(1.34, 0.2, 1.34) * k, CFrame.new(0, 0.5 * k, 0), DARK)
	for _, side in { -1, 1 } do
		stick(
			head,
			"Lens",
			Vector3.new(0.36, 0.3, 0.12) * k,
			CFrame.new(side * 0.28 * k, 0.52 * k, -0.7 * k),
			RUNE
		)
	end
	-- a hero has a cape
	stick(
		torso,
		"Cape",
		Vector3.new(1.9, 2.9, 0.1) * k,
		CFrame.new(0, -0.5 * k, 0.72 * k) * CFrame.Angles(-0.14, 0, 0),
		RED
	)
	stick(torso, "CapeCollar", Vector3.new(1.9, 0.24, 1.2) * k, CFrame.new(0, 0.95 * k, 0.05 * k), RED)
	-- tool belt
	stick(torso, "Belt", Vector3.new(2.1, 0.34, 1.12) * k, CFrame.new(0, -0.85 * k, 0), hex("#3A2516"))
	stick(torso, "Buckle", Vector3.new(0.4, 0.4, 0.1) * k, CFrame.new(0, -0.85 * k, -0.6 * k), hex("#FFC83D"))
	for index, x in { -0.75, 0.5, 0.85 } do
		stick(
			torso,
			"Pouch",
			Vector3.new(0.3, 0.46, 0.24) * k,
			CFrame.new(x * k, -0.98 * k, -0.62 * k),
			hex("#7A5230")
		)
		stick(
			torso,
			"Tool",
			Vector3.new(0.1, 0.4, 0.1) * k,
			CFrame.new(x * k, -0.62 * k, -0.62 * k),
			if index == 2 then RED else STEEL
		)
	end
	-- the rune screwdriver, held up high
	local hand = CFrame.new(0, -1.05 * k, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	stick(rightArm, "Handle", Vector3.new(0.28, 0.75, 0.28) * k, hand * CFrame.new(0, 0.1 * k, 0), RED)
	local shaft =
		stick(rightArm, "RuneShaft", Vector3.new(0.14, 1.3, 0.14) * k, hand * CFrame.new(0, 1.1 * k, 0), RUNE)
	shaft.Material = Enum.Material.Neon
	for rune = 0, 2 do
		local ring = stick(
			rightArm,
			"Rune",
			Vector3.new(0.26, 0.06, 0.26) * k,
			hand * CFrame.new(0, (0.7 + rune * 0.38) * k, 0) * CFrame.Angles(0, math.pi / 4, 0),
			RUNE
		)
		ring.Material = Enum.Material.Neon
	end
	local glow = Instance.new("PointLight")
	glow.Color = RUNE
	glow.Range = 9
	glow.Brightness = 1.2
	glow.Shadows = false
	glow.Parent = shaft
end

local function nameTag(head: Part, role: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Role"
	gui.Size = UDim2.fromOffset(180, 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.9, 0)
	gui.MaxDistance = 45
	gui.LightInfluence = 0
	local pill = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 28),
		BackgroundTransparency = 0.15,
		radius = 14,
		Parent = gui,
	})
	UIKit.label({
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 28),
		TextSize = UIKit.sizes.small,
		TextWrapped = false,
		Text = "  " .. role .. "  ",
		bold = true,
		Parent = pill,
	})
	gui.Parent = head
end

-- The marker may float a little: put the feet on the floor below it.
local function floorBelow(marker: BasePart): CFrame
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder, marker }
	local hit = workspace:Raycast(marker.Position + Vector3.new(0, 1, 0), Vector3.new(0, -5, 0), params)
	local position = if hit then hit.Position else marker.Position
	local look = marker.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		look = Vector3.zAxis
	end
	return CFrame.lookAt(position, position + look)
end

local function build(marker: Instance)
	local id = marker:GetAttribute("Id")
	local look = if type(id) == "string" then LOOKS[id] else nil
	if type(id) ~= "string" or look == nil or not marker:IsA("BasePart") then
		warn("[eurofunk] Npc: unknown marker", id, marker:GetFullName())
		return
	end
	local k = look.scale or 1
	local goblin = look.goblin == true
	local model = Instance.new("Model")
	model.Name = id
	local home = floorBelow(marker)

	-- the root sits at the hips, only it is anchored
	local hips = 2.1 * k
	local root = newPart(model, "Root", Vector3.new(1.9, 0.4, 0.95) * k, look.trousers)
	root.Anchored = true
	home *= CFrame.new(0, hips, 0)
	root.CFrame = home
	for _, side in { -1, 1 } do
		stick(
			root,
			"Leg",
			Vector3.new(0.86, 1.75, 0.86) * k,
			CFrame.new(side * 0.5 * k, -1.0 * k, 0),
			look.trousers
		)
		stick(
			root,
			"Shoe",
			Vector3.new(0.9, 0.34, 1.2) * k,
			CFrame.new(side * 0.5 * k, -1.93 * k, -0.14 * k),
			if goblin then hex("#3A2516") else DARK
		)
	end

	local torso = newPart(model, "Torso", Vector3.new(2, 2, 1) * k, look.shirt)
	local torsoAt = CFrame.new(0, 0.2 * k, 0)
	local torsoJoint = joint(root, torso, torsoAt, CFrame.new(0, -1 * k, 0))
	local head =
		newPart(model, "Head", Vector3.new(1.25, 1.25, 1.2) * k * (if goblin then 1.2 else 1), look.skin)
	local headAt = CFrame.new(0, 1.05 * k, 0) * CFrame.Angles(if goblin then 0.1 else 0, 0, 0) -- chin up
	local headJoint = joint(torso, head, headAt, CFrame.new(0, -head.Size.Y / 2, 0))

	local function arm(side: number, at: CFrame): (Part, Motor6D)
		local limb = newPart(model, "Arm", Vector3.new(0.72, 1.9, 0.8) * k, look.skin)
		local long = look.staff == true -- the jacket ends at the wrist
		stick(
			limb,
			"Sleeve",
			Vector3.new(0.8, if long then 1.6 else 0.8, 0.88) * k,
			CFrame.new(0, (if long then 0.2 else 0.6) * k, 0),
			look.shirt
		)
		return limb, joint(torso, limb, at, CFrame.new(-side * 0.1 * k, 0.8 * k, 0))
	end
	local leftAt = CFrame.new(-1.3 * k, 0.8 * k, 0)
	local rightAt = CFrame.new(1.3 * k, 0.8 * k, 0)
	if goblin then
		leftAt *= CFrame.Angles(0.35, 0, -0.45) -- one arm proudly out
		rightAt *= CFrame.Angles(2.2, 0, 0.2) -- the other one raises the screwdriver
	end
	local _, leftJoint = arm(-1, leftAt)
	local rightArm, rightJoint = arm(1, rightAt)

	face(head, k * (if goblin then 1.2 else 1), goblin)
	if look.hair then
		hair(head, k, look.hair, look.hairStyle or "short")
	end
	if look.headset then
		headset(head, k)
	end
	if goblin then
		goblinGear(torso, head, rightArm, k, look.skin)
	else
		stick(
			torso,
			"Collar",
			Vector3.new(1, 0.2, 1.06) * k,
			CFrame.new(0, 0.95 * k, 0),
			if look.staff then ZIP else UIKit.colors.white
		)
		stick(torso, "Belt", Vector3.new(2.04, 0.2, 1.04) * k, CFrame.new(0, -0.95 * k, 0), DARK)
	end
	if look.staff then
		jacket(torso, k)
	end
	nameTag(head, Npc.roles[id] or id)

	-- an unseen block, so nobody walks through; it stays still while the body turns
	local blocker = newPart(model, "Blocker", Vector3.new(1.8, 5 * k, 1.4), DARK)
	blocker.Transparency = 1
	blocker.CastShadow = false
	blocker.Anchored = true
	blocker.CanCollide = true
	blocker.CFrame = home * CFrame.new(0, 0.4 * k, 0)

	model.PrimaryPart = root
	model.Parent = folder
	people[marker] = {
		root = root,
		home = home,
		yaw = 0,
		torso = torsoJoint,
		torsoAt = torsoAt,
		head = headJoint,
		headAt = headAt,
		left = leftJoint,
		leftAt = leftAt,
		right = rightJoint,
		rightAt = rightAt,
		phase = math.random() * 6,
		goblin = goblin,
	}
end

local function animate(person: Person, clock: number, delta: number, viewer: Vector3?, calm: boolean)
	local wanted = 0
	if viewer then
		local to = person.home:PointToObjectSpace(viewer)
		if Vector2.new(to.X, to.Z).Magnitude < FACE_DISTANCE then
			wanted = math.atan2(-to.X, -to.Z)
		end
	end
	-- the short way round
	local turn = (wanted - person.yaw + math.pi) % (2 * math.pi) - math.pi
	if math.abs(turn) > 0.002 then
		person.yaw += turn * (if calm then 1 else math.min(delta * TURN_SPEED, 1))
		person.root.CFrame = person.home * CFrame.Angles(0, person.yaw, 0)
	end
	if calm then
		return
	end
	local t = clock + person.phase
	local breath = math.sin(t * 1.8)
	person.torso.C0 = person.torsoAt * CFrame.new(0, breath * 0.03, 0)
	person.head.C0 = person.headAt * CFrame.Angles(breath * 0.02, math.sin(t * 0.5) * 0.12, 0)
	person.left.C0 = person.leftAt * CFrame.Angles(math.sin(t * 1.1) * 0.06, 0, -0.03 - breath * 0.015)
	local swing = if person.goblin then math.sin(t * 2.2) * 0.12 else math.sin(t * 1.1 + 2) * 0.06
	person.right.C0 = person.rightAt * CFrame.Angles(swing, 0, 0.03 + breath * 0.015)
end

function Npc.start()
	if started then
		return
	end
	started = true
	folder = Instance.new("Folder")
	folder.Name = "Npcs"
	folder.Parent = workspace

	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		local function add(marker: Instance)
			if people[marker] == nil and marker:IsDescendantOf(workspace) then
				build(marker)
			end
		end
		CollectionService:GetInstanceAddedSignal("NPC"):Connect(add)
		for _, marker in CollectionService:GetTagged("NPC") do
			add(marker)
		end
	end)

	local waited = 0
	RunService.Heartbeat:Connect(function(delta)
		waited += delta
		if waited < STEP then
			return
		end
		local passed = waited
		waited = 0
		local camera = workspace.CurrentCamera
		if camera == nil then
			return
		end
		local eye = camera.CFrame.Position
		local character = Players.LocalPlayer.Character
		local viewer = if character then character:GetPivot().Position else nil
		local calm = UIKit.reducedMotion()
		local clock = os.clock()
		for _, person in people do
			if (person.home.Position - eye).Magnitude < MOVE_DISTANCE then
				animate(person, clock, passed, viewer, calm)
			end
		end
	end)
end

return Npc
