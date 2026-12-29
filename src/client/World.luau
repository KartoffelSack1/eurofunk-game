--!strict
-- Makes the map alive: prompts, doors, the growing desk, patched cables, the laptop, ambience areas.
-- Also starts the NPCs.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local Steps = require(Shared:WaitForChild("Steps"))
local Text = require(Shared:WaitForChild("Text"))
local Types = require(Shared:WaitForChild("Types"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Npc = require(script.Parent:WaitForChild("Npc"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

local STRINGS = { chat = "Chat" }
local TICK = 0.2 -- seconds between checks for doors and ambience
local PROMPT_DISTANCE = 10
local CHAT_DISTANCE = 7
local DOOR_OPEN_AT, DOOR_CLOSE_AT = 9, 12 -- studs
local DOOR_SECONDS = 0.45
local DOOR_ANGLE = math.rad(95)
local NOTE_SECONDS = 4
local NOTE_NEAR = 20 -- studs
local SCREEN_ON, SCREEN_OFF = Color3.fromHex("#7FC8FF"), Color3.fromHex("#0B0D10")
local GHOST = 0.12 -- how much of a missing part is visible

type State = Types.State
type PromptEntry = { prompt: ProximityPrompt, useful: (state: State) -> boolean }
type LeafMove = { part: BasePart, closed: CFrame, collide: boolean, hinge: CFrame }
type Door =
	{ center: Vector3, facing: CFrame, leaves: { LeafMove }, open: number, goal: number, side: number }
type Look = { inst: Instance, property: string, shown: any }
type Piece = { looks: { Look }, mode: string }

local World = {}
local started = false
local busy = false
local prompts: { [Instance]: PromptEntry } = {}
local doors: { [Instance]: Door } = {}

-- Prompts ------------------------------------------------------------------------------------

local function tripAt(step: string): (State) -> boolean
	return function(state)
		return state.trip ~= nil and state.place == "Musterstadt" and Steps.ofTrip(state.trip) == step
	end
end

local function atStep(step: string): (State) -> boolean
	return function(state)
		return state.step == step
	end
end

local USEFUL: { [string]: (State) -> boolean } = {
	["Talk:FrontDesk"] = atStep("MeetFrontDesk"),
	["Talk:ComSolLead"] = atStep("GoComSol"),
	DeskFit = function(state)
		if state.place ~= "EF1" then
			return false
		end
		-- while buying the laptop another desk only helps when the money is short
		local short = state.step == "BuyLaptop" and state.money < (Economy.laptopCost(state.laptop) or 0)
		return state.step == "DeskFit" or state.step == "Done" or short
	end,
	HearFlurfunk = function(state)
		return state.place == "EF1" and (state.step == "HearFlurfunk" or state.step == "Done")
	end,
	AcceptTrip = function(state)
		return state.place == "EF1"
			and state.trip == nil
			and (state.step == "LoadVan" or state.step == "Done")
	end,
	BuildDesk = tripAt("BuildDesk"),
	ServerRack = tripAt("WireRack"),
	Devices = tripAt("ConnectDevices"),
	TestPhone = tripAt("TestCall"),
	ReturnHome = tripAt("GoHome"),
	LockLaptop = function(state)
		return state.place == "EF1" and state.laptopOpen == true
	end,
}

-- Prompts that stand close to another one get their own key; with the same key only one would show.
local KEYS: { [string]: { Enum.KeyCode } } = {
	AcceptTrip = { Enum.KeyCode.T, Enum.KeyCode.DPadUp }, -- next to the workbench
	LockLaptop = { Enum.KeyCode.L, Enum.KeyCode.ButtonB },
}
local SIDE_KEYS = { Enum.KeyCode.F, Enum.KeyCode.ButtonY } -- small talk and locked doors

local RUN: { [string]: () -> () } = {
	DeskFit = function()
		Bus.fire("OpenDeskFit")
	end,
	HearFlurfunk = function()
		Bus.fire("Dialog", "Flurfunk") -- Dialog sends the action after the last line
	end,
	-- Trip listens to these two: it sends the action itself while the screen is dark
	AcceptTrip = function()
		Bus.fire("Interact", "AcceptTrip")
	end,
	ReturnHome = function()
		Bus.fire("Interact", "ReturnHome")
	end,
	BuildDesk = function()
		Bus.fire("OpenBuildDesk")
	end,
	ServerRack = function()
		Bus.fire("OpenServerRack")
	end,
	Devices = function()
		Bus.fire("OpenDevices")
	end,
	TestPhone = function()
		Bus.fire("OpenTestPhone")
	end,
	LockLaptop = function()
		Bus.fire("Sound", "click")
		Store.send({ type = "LockLaptop" })
	end,
}

local function refreshPrompts()
	local state = Store.get()
	for _, entry in prompts do
		entry.prompt.Enabled = not busy and state ~= nil and entry.useful(state)
	end
end

local function addPrompt(
	owner: Instance,
	text: string,
	distance: number,
	useful: (State) -> boolean,
	run: () -> ()
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = text
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Triggered:Connect(function()
		run()
	end)
	prompt.Parent = owner
	prompts[owner] = { prompt = prompt, useful = useful }
	refreshPrompts()
	return prompt
end

local function addInteract(anchor: Instance)
	local action = anchor:GetAttribute("Action")
	local useful = if type(action) == "string" then USEFUL[action] else nil
	if type(action) ~= "string" or useful == nil then
		warn("[eurofunk] World: unknown Interact action", action, anchor:GetFullName())
		return
	end
	local key = anchor:GetAttribute("Prompt")
	local text = (if type(key) == "string" then Text.prompts[key] else nil) or Text.prompts[action] or action
	local npc = string.match(action, "^Talk:(.+)$")
	local prompt = addPrompt(anchor, text, PROMPT_DISTANCE, useful, function()
		if npc then
			Bus.fire("Dialog", npc)
		else
			RUN[action]()
		end
	end)
	local keys = KEYS[action]
	if keys then
		prompt.KeyboardKeyCode, prompt.GamepadKeyCode = keys[1], keys[2]
	end
end

-- Small talk with every NPC, on another key so it never hides the prompt of the current step.
local function addChat(marker: Instance)
	local id = marker:GetAttribute("Id")
	if type(id) ~= "string" then
		return
	end
	local storyTalk = USEFUL["Talk:" .. id]
	local prompt = addPrompt(marker, STRINGS.chat, CHAT_DISTANCE, function(state)
		return storyTalk == nil or not storyTalk(state)
	end, function()
		Bus.fire("Dialog", id)
	end)
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = SIDE_KEYS[1], SIDE_KEYS[2]
	prompt.ObjectText = Npc.roles[id] or ""
	if marker:IsA("BasePart") then
		local chest = Instance.new("Attachment") -- the marker lies on the floor
		chest.Name = "ChatPoint"
		chest.Parent = marker
		chest.WorldPosition = marker.Position + Vector3.new(0, 3, 0)
		prompt.Parent = chest
	end
end

-- Notes above a thing: locked doors and the locked laptop -------------------------------------------------------------------------------

local noteSign: BillboardGui? = nil
local noteLabel: TextLabel? = nil
local noteToken = 0

local function showNote(owner: Instance, text: string)
	local gui, label = noteSign, noteLabel
	if gui == nil or label == nil then
		local new = Instance.new("BillboardGui")
		new.Name = "WorldNote"
		new.Size = UDim2.fromOffset(280, 92)
		new.StudsOffset = Vector3.new(0, 3, 0)
		new.AlwaysOnTop = true
		new.ResetOnSpawn = false
		local panel = UIKit.panel({ Size = UDim2.fromScale(1, 1), padding = 10, Parent = new })
		local words = UIKit.label({
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = panel,
		})
		new.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		noteSign, noteLabel, gui, label = new, words, new, words
	end
	assert(label).Text = text
	assert(gui).Adornee = owner :: any
	assert(gui).Enabled = true
	noteToken += 1
	local token = noteToken
	task.delay(NOTE_SECONDS, function()
		if token == noteToken then
			assert(gui).Enabled = false
		end
	end)
end

local lastReason = 0

local function showLocked(owner: Instance)
	-- any reason except the one shown last
	local count = #Text.lockedDoors
	lastReason = (lastReason + math.random(1, math.max(count - 1, 1)) - 1) % count + 1
	showNote(owner, Text.lockedDoors[lastReason])
	Bus.fire("Sound", "locked")
end

local function addLockedDoor(tagged: Instance)
	local door = tagged
	if not door:IsA("BasePart") then
		door = tagged:FindFirstChild("Leaf", true)
			or tagged:FindFirstChildWhichIsA("BasePart", true)
			or tagged
	end
	local prompt = addPrompt(door, Text.prompts.Locked, PROMPT_DISTANCE - 2, function()
		return true
	end, function()
		showLocked(door)
	end)
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = SIDE_KEYS[1], SIDE_KEYS[2]
end

-- Working doors ------------------------------------------------------------------------------

local function boxOf(inst: Instance): (CFrame, Vector3)
	if inst:IsA("Model") then
		return inst:GetBoundingBox()
	elseif inst:IsA("BasePart") then
		return inst.CFrame, inst.Size
	end
	return CFrame.identity, Vector3.zero
end

-- The hinge is the pivot of the leaf when the map sets one, else the edge far from the door centre.
local function hingeOf(leaf: BasePart, center: Vector3): CFrame
	if leaf.PivotOffset.Position.Magnitude > 0.05 then
		return CFrame.new(leaf:GetPivot().Position)
	end
	local alongX = leaf.Size.X >= leaf.Size.Z
	local axis = if alongX then leaf.CFrame.RightVector else leaf.CFrame.LookVector
	local half = (if alongX then leaf.Size.X else leaf.Size.Z) / 2
	local side = if (leaf.Position - center):Dot(axis) > 0.1 then 1 else -1
	return CFrame.new(leaf.Position + axis * half * side)
end

local function addDoor(model: Instance)
	local box = boxOf(model)
	local leaves: { LeafMove } = {}
	local facing: CFrame? = nil
	for _, leaf in model:GetDescendants() do
		if leaf.Name ~= "Leaf" or not leaf:IsA("BasePart") then
			continue
		end
		local hinge = hingeOf(leaf, box.Position)
		if facing == nil then
			-- LookVector of `facing` goes through the doorway
			facing = if leaf.Size.X >= leaf.Size.Z
				then leaf.CFrame
				else leaf.CFrame * CFrame.Angles(0, math.pi / 2, 0)
		end
		local moving: { Instance } = leaf:GetDescendants() -- handles and glass
		table.insert(moving, leaf)
		for _, part in moving do
			if part:IsA("BasePart") then
				part.Anchored = true
				table.insert(
					leaves,
					{ part = part, closed = part.CFrame, collide = part.CanCollide, hinge = hinge }
				)
				local pass = Instance.new("PathfindingModifier")
				pass.PassThrough = true -- the floor arrows may lead through this door
				pass.Parent = part
			end
		end
	end
	if facing == nil then
		warn("[eurofunk] World: door without a Leaf part:", model:GetFullName())
		return
	end
	doors[model] = { center = box.Position, facing = facing, leaves = leaves, open = 0, goal = 0, side = 1 }
end

local function poseDoor(door: Door)
	local eased = TweenService:GetValue(door.open, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	for _, leaf in door.leaves do
		if door.open <= 0 then
			leaf.part.CFrame = leaf.closed
			leaf.part.CanCollide = leaf.collide
			continue
		end
		-- swing the free edge away from the person, whatever side the hinge is on
		local arm = door.facing:VectorToObjectSpace(leaf.hinge.Position - door.center).X
		local turn = DOOR_ANGLE * eased * door.side * (if arm < 0 then 1 else -1)
		leaf.part.CFrame = leaf.hinge * CFrame.Angles(0, turn, 0) * leaf.hinge:Inverse() * leaf.closed
		leaf.part.CanCollide = false -- an open door never pushes or traps anybody
	end
end

local doorMotion: RBXScriptConnection? = nil

local function moveDoors(delta: number)
	local moving = false
	local change = if UIKit.reducedMotion() then 1 else delta / DOOR_SECONDS
	for _, door in doors do
		if door.open ~= door.goal then
			door.open = if door.goal > door.open
				then math.min(door.open + change, door.goal)
				else math.max(door.open - change, door.goal)
			poseDoor(door)
			moving = moving or door.open ~= door.goal
		end
	end
	if not moving and doorMotion then
		doorMotion:Disconnect()
		doorMotion = nil
	end
end

local function checkDoors(people: { Vector3 }, me: Vector3?)
	for _, door in doors do
		local nearest, who = math.huge, nil :: Vector3?
		for _, position in people do
			local distance = (position - door.center).Magnitude
			if distance < nearest then
				nearest, who = distance, position
			end
		end
		local goal = door.goal
		if nearest < DOOR_OPEN_AT then
			goal = 1
		elseif nearest > DOOR_CLOSE_AT then
			goal = 0
		end
		if goal == door.goal then
			continue
		end
		door.goal = goal
		if goal == 1 and door.open == 0 and who then
			door.side = if (who - door.center):Dot(door.facing.LookVector) > 0 then -1 else 1
		end
		if goal == 1 and me and (me - door.center).Magnitude < 40 then
			Bus.fire("Sound", "door")
		end
		if doorMotion == nil then
			doorMotion = RunService.Heartbeat:Connect(moveDoors)
		end
	end
end

-- Ambience -----------------------------------------------------------------------------------

local lastAmbience = ""

local function checkAmbience(position: Vector3)
	local found, smallest = "Outside", math.huge
	for _, area in CollectionService:GetTagged("Ambience") do
		local id = area:GetAttribute("Id")
		if not area:IsA("BasePart") or type(id) ~= "string" then
			continue
		end
		local here = area.CFrame:PointToObjectSpace(position)
		local half = area.Size / 2
		local volume = area.Size.X * area.Size.Y * area.Size.Z
		if
			volume < smallest
			and math.abs(here.X) <= half.X
			and math.abs(here.Y) <= half.Y
			and math.abs(here.Z) <= half.Z
		then
			found, smallest = id, volume
		end
	end
	if found ~= lastAmbience then
		lastAmbience = found
		Bus.fire("Ambience", found)
	end
end

-- The desk and the devices in Musterstadt ----------------------------------------------------

local pieces: { [string]: Piece } = {}
local pieceModels: { [string]: Instance } = {}
local cables: { [string]: { Piece } } = {} -- CableId -> its parts in the server rack
local serverRack: Instance? = nil
local outline: Highlight? = nil

local function newPiece(model: Instance): Piece
	local looks: { Look } = {}
	local all = model:GetDescendants()
	table.insert(all, model)
	for _, inst in all do
		if inst:IsA("BasePart") then
			table.insert(looks, { inst = inst, property = "Transparency", shown = inst.Transparency })
			table.insert(looks, { inst = inst, property = "CanCollide", shown = inst.CanCollide })
			table.insert(looks, { inst = inst, property = "CastShadow", shown = inst.CastShadow })
		elseif inst:IsA("Decal") then
			table.insert(looks, { inst = inst, property = "Transparency", shown = inst.Transparency })
		elseif inst:IsA("SurfaceGui") or inst:IsA("Light") then
			table.insert(looks, { inst = inst, property = "Enabled", shown = (inst :: any).Enabled })
		end
	end
	return { looks = looks, mode = "" }
end

local function setPiece(piece: Piece, mode: string, animate: boolean)
	if piece.mode == mode then
		return
	end
	piece.mode = mode
	for _, look in piece.looks do
		local value = look.shown
		if mode ~= "shown" then
			local visible = if mode == "ghost" then GHOST else 0
			value = if look.property == "Transparency" then 1 - (1 - look.shown) * visible else false
		end
		if animate and look.property == "Transparency" then
			UIKit.tween(look.inst, 0.35, { Transparency = value })
		else
			(look.inst :: any)[look.property] = value
		end
	end
end

local function findPieces()
	local map = workspace:FindFirstChild("Map")
	local place = map and map:FindFirstChild("Musterstadt")
	if place == nil then
		warn("[eurofunk] World: Musterstadt is missing")
		return
	end
	for _, inst in place:GetDescendants() do
		if not inst:IsA("Model") then
			continue
		end
		if inst.Name == "BuildDesk" then
			for _, id in Steps.partOrder do
				local child = inst:FindFirstChild(id)
				if child then
					pieceModels[id] = child
				end
			end
		elseif inst.Name == "Radio" or inst.Name == "Phone" then
			pieceModels[inst.Name] = inst
		elseif inst.Name == "ServerRackModel" then
			serverRack = inst
			for _, id in Steps.cables do
				local found: { Piece } = {}
				for _, cable in inst:GetDescendants() do
					if cable.Name == "Cable_" .. id then
						table.insert(found, newPiece(cable))
					end
				end
				cables[id] = found
			end
		end
	end
	for id, model in pieceModels do
		pieces[id] = newPiece(model)
	end
	local new = Instance.new("Highlight")
	new.Name = "NextPart"
	new.OutlineColor = UIKit.colors.red
	new.FillColor = UIKit.colors.red
	new.FillTransparency = 0.85
	new.DepthMode = Enum.HighlightDepthMode.Occluded
	new.Enabled = false
	new.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	outline = new
end

local function showPieces(state: State)
	local trip = state.trip
	local now = if trip then Steps.ofTrip(trip) else nil
	local nextModel: Instance? = nil
	local function show(id: string, placed: boolean, step: string)
		local piece = pieces[id]
		if piece == nil then
			return
		end
		setPiece(piece, if placed then "shown" else "ghost", trip ~= nil and piece.mode ~= "")
		if now == step and not placed and nextModel == nil then
			nextModel = pieceModels[id]
		end
	end
	for _, id in Steps.partOrder do
		show(id, trip ~= nil and trip.parts[id] == true, "BuildDesk")
	end
	for _, id in Steps.devices do
		show(id, trip ~= nil and trip.devices[id] == true, "ConnectDevices")
	end
	local patched = trip and trip.cables
	for id, list in cables do
		local plugged = patched ~= nil and patched[id] == true
		for _, piece in list do
			setPiece(piece, if plugged then "shown" else "hidden", plugged and piece.mode ~= "")
		end
	end
	if (now :: string?) == "WireRack" then
		nextModel = serverRack
	end
	if outline then
		outline.Adornee = nextModel
		outline.Enabled = nextModel ~= nil
	end
end

-- The laptop on the Com-Sol desk --------------------------------------------------------------

type Screen = { part: BasePart, light: PointLight }
local screens: { Screen } = {}

local function findScreens()
	local map = workspace:FindFirstChild("Map")
	local place = map and map:FindFirstChild("EF1")
	if place == nil then
		warn("[eurofunk] World: EF1 is missing")
		return
	end
	for _, inst in place:GetDescendants() do
		if inst.Name == "LaptopScreen" and inst:IsA("BasePart") then
			local light = Instance.new("PointLight")
			light.Color = SCREEN_ON
			light.Range = 6
			light.Brightness = 1
			light.Shadows = false
			light.Enabled = false
			light.Parent = inst
			table.insert(screens, { part = inst, light = light })
		end
	end
	if #screens == 0 then
		warn("[eurofunk] World: LaptopScreen is missing in EF1")
	end
end

local function showLaptop(open: boolean)
	for _, screen in screens do
		screen.part.Material = if open then Enum.Material.Neon else Enum.Material.SmoothPlastic
		screen.part.Color = if open then SCREEN_ON else SCREEN_OFF
		screen.light.Enabled = open
		for _, child in screen.part:GetDescendants() do
			if child:IsA("SurfaceGui") then
				child.Enabled = open
			end
		end
	end
end

local timesLocked = 0

-- The laptop can also be locked from far away with the HUD: then the note is above the player.
local function showLaptopLocked()
	local character = Players.LocalPlayer.Character
	local owner: Instance? = if character then character:FindFirstChild("Head") else nil
	local screen = screens[1]
	if screen and character then
		if (character:GetPivot().Position - screen.part.Position).Magnitude < NOTE_NEAR then
			owner = screen.part
		end
	end
	if owner then
		timesLocked += 1
		showNote(owner, Text.laptopLocked[(timesLocked - 1) % #Text.laptopLocked + 1])
	end
end

-- Start --------------------------------------------------------------------------------------

local function eachTagged(tag: string, add: (Instance) -> ())
	local seen: { [Instance]: boolean } = {}
	local function once(inst: Instance)
		if not seen[inst] and inst:IsDescendantOf(workspace) then
			seen[inst] = true
			add(inst)
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
		task.defer(once, inst) -- its children arrive in the same frame
	end)
	for _, inst in CollectionService:GetTagged(tag) do
		once(inst)
	end
end

local function rootPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function watch()
	while true do
		local people: { Vector3 } = {}
		for _, player in Players:GetPlayers() do
			local position = rootPosition(player)
			if position then
				table.insert(people, position)
			end
		end
		local me = rootPosition(Players.LocalPlayer)
		checkDoors(people, me)
		if me then
			checkAmbience(me)
		end
		task.wait(TICK)
	end
end

local function setup()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	eachTagged("Interact", addInteract)
	eachTagged("LockedDoor", addLockedDoor)
	eachTagged("Door", addDoor)
	eachTagged("NPC", addChat)
	findPieces()
	findScreens()
	Bus.on("UiBusy", function(on)
		busy = on == true
		refreshPrompts()
	end)
	busy = UIKit.isBusy()
	Store.subscribe(function(state, effects)
		refreshPrompts()
		showPieces(state)
		showLaptop(state.laptopOpen == true)
		for _, effect in effects do
			if effect.type == "LaptopLocked" then
				showLaptopLocked()
			end
		end
	end)
	task.spawn(watch)
end

function World.start()
	if started then
		return
	end
	started = true
	Npc.start()
	task.spawn(setup)
end

return World
