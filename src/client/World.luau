--!strict
-- Makes the map alive: prompts, doors with chip readers, the time clock, the growing desk, patched cables,
-- the laptop, ambience areas. Also starts the NPCs and Life. Fires Bus "DoorsReady" when paths may lead
-- through the doors, and again whenever the chip opens other doors than before.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local Departments = require(Shared:WaitForChild("Departments"))
local Game = require(Shared:WaitForChild("Game"))
local Projects = require(Shared:WaitForChild("Projects"))
local Steps = require(Shared:WaitForChild("Steps"))
local Text = require(Shared:WaitForChild("Text"))
local Types = require(Shared:WaitForChild("Types"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Life = require(script.Parent:WaitForChild("Life"))
local Npc = require(script.Parent:WaitForChild("Npc"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

local STRINGS = { chat = "Chat" }
local TICK = 0.2 -- seconds between checks for doors and ambience
local PROMPT_DISTANCE = 10
local CHAT_DISTANCE = 7
local DOOR_OPEN_AT, DOOR_CLOSE_AT = 9, 12 -- studs
local DOOR_PASSING, DOOR_REFUSE = 5.5, 7 -- studs: opens even from the side; a reader says no this close
local DOOR_SECONDS = 0.45
local READER_SECONDS = 1.4 -- how long the light shows the answer
local BEEP_PAUSE = 1.2 -- two leaves and two doors in a row beep only once
local READER_IDLE, READER_YES, READER_NO =
	Color3.fromHex("#3F6FA8"), Color3.fromHex("#3BE07A"), Color3.fromHex("#FF3B46")
local DOOR_ANGLE = math.rad(95)
local NOTE_SECONDS = 4
local NOTE_NEAR = 20 -- studs
local SCREEN_ON, SCREEN_OFF = Color3.fromHex("#7FC8FF"), Color3.fromHex("#0B0D10")
local GHOST = 0.12 -- how much of a missing part is visible

type State = Types.State
type PromptEntry = {
	prompt: ProximityPrompt,
	useful: (state: State) -> boolean,
	words: ((state: State) -> string)?, -- when the text depends on the state
}
type LeafMove = { part: BasePart, closed: CFrame, collide: boolean, hinge: CFrame }
type Door = {
	center: Vector3,
	facing: CFrame,
	leaves: { LeafMove },
	open: number,
	goal: number,
	side: number,
	access: any, -- attributes of the map, see docs/CONTRACT.md
	room: any,
	lights: { BasePart }, -- the readers; empty when the map has none
	passes: { PathfindingModifier },
	refused: boolean, -- the reader has already said no to this visit
	lightToken: number,
}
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

local function onTop(state: State): boolean
	return state.place == "EF1Top" and state.trip == nil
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
	TimeClock = function(state)
		return state.place == "EF1"
			and (state.step == "ClockIn" or state.step == "ClockOut" or state.step == "Done")
	end,
	Projects = onTop,
	Globe = onTop,
	Handover = onTop,
	Snack = function(state)
		return state.step == "Done" and state.trip == nil
	end,
}

-- Prompts that stand close to another one get their own key; with the same key only one would show.
local KEYS: { [string]: { Enum.KeyCode } } = {
	AcceptTrip = { Enum.KeyCode.T, Enum.KeyCode.DPadUp }, -- next to the workbench
	LockLaptop = { Enum.KeyCode.L, Enum.KeyCode.ButtonB },
}
local function isCeo(state: State): boolean
	return Departments.rank(state) >= 4
end
-- Prompts whose text depends on the state.
local WORDS: { [string]: (State) -> string } = {
	TimeClock = function(state)
		return if state.clockedIn then Text.prompts.ClockOut else Text.prompts.ClockIn
	end,
	Globe = function(state)
		return if isCeo(state) then Text.prompts.Globe else Text.prompts.GlobeLocked
	end,
	Handover = function(state)
		return if isCeo(state) then Text.prompts.Handover else Text.prompts.HandoverLocked
	end,
	["Task:ExamFinal"] = function(state)
		return if state.projects.ExamFinal then Text.prompts.ExamAgain else Text.prompts["Task:ExamFinal"]
	end,
}
local SIDE_KEYS = { Enum.KeyCode.F, Enum.KeyCode.ButtonY } -- small talk and locked doors

local useTimeClock: () -> ()
local forCeo: (anchor: Instance, event: string, note: string) -> ()

local RUN: { [string]: (anchor: Instance) -> () } = {
	Snack = function()
		Bus.fire("OpenSnack")
	end,
	Projects = function()
		Bus.fire("OpenProjects")
	end,
	Globe = function(anchor)
		forCeo(anchor, "OpenGlobe", "Globe")
	end,
	Handover = function(anchor)
		forCeo(anchor, "OpenHandover", "Handover")
	end,
	TimeClock = function()
		useTimeClock()
	end,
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
		if state and entry.words then
			entry.prompt.ActionText = entry.words(state)
		end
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

-- The anchors of the departments and lifts are all alike: "Lift", "Talk:<lead>" and "Task:<task or exam id>".
local function learnAction(action: string)
	if USEFUL[action] then
		return
	end
	local npc = string.match(action, "^Talk:(.+)$")
	local task_ = string.match(action, "^Task:(.+)$")
	if action == "Lift" then
		USEFUL.Lift = function(state)
			return state.step == "Done" and state.trip == nil
		end
		RUN.Lift = function()
			Bus.fire("OpenLift")
		end
	elseif npc and Text.roles[npc] then -- people without a department
		USEFUL[action] = function(state)
			return state.step == "Done" and state.trip == nil
		end
	elseif npc then
		for _, dept in Departments.list do
			if dept.lead == npc then
				USEFUL[action] = function(state)
					local now = Departments.current(state)
					return now ~= nil
						and now.id == dept.id
						and state.place == dept.place
						and not state.met[dept.id]
				end
			end
		end
	elseif task_ and Departments.of(task_) then
		local dept = Departments.of(task_) :: Departments.Department
		USEFUL[action] = function(state)
			if Projects.get(task_) then
				return state.place == dept.place and Departments.projectOpen(state, task_)
			end
			return state.place == dept.place
				and Departments.isOpen(state, dept.id)
				and state.met[dept.id] == true
		end
		RUN[action] = function()
			Bus.fire("OpenTask", task_)
		end
	end
end

local function actionText(action: string): string?
	local job = Departments.task(string.match(action, "^Task:(.+)$"))
	local exam = Departments.exam(string.match(action, "^Task:(.+)$"))
	if job then
		return job.name
	elseif exam then
		return "Exam: " .. exam.name
	end
	for _, dept in Departments.list do
		if action == "Talk:" .. dept.lead then
			return Text.prompts[action] or `Talk to the {dept.leadName}`
		end
	end
	return nil
end

local function addInteract(anchor: Instance)
	local action = anchor:GetAttribute("Action")
	if type(action) == "string" then
		learnAction(action)
	end
	local useful = if type(action) == "string" then USEFUL[action] else nil
	if type(action) ~= "string" or useful == nil then
		warn("[eurofunk] World: unknown Interact action", action, anchor:GetFullName())
		return
	end
	local key = anchor:GetAttribute("Prompt")
	local text = (if type(key) == "string" then Text.prompts[key] else nil)
		or Text.prompts[action]
		or actionText(action)
		or action
	local npc = string.match(action, "^Talk:(.+)$")
	local prompt = addPrompt(anchor, text, PROMPT_DISTANCE, useful, function()
		if npc then
			Bus.fire("Dialog", npc)
		else
			RUN[action](anchor)
		end
	end)
	prompts[anchor].words = WORDS[action]
	refreshPrompts()
	local keys = KEYS[action]
	if keys then
		prompt.KeyboardKeyCode, prompt.GamepadKeyCode = keys[1], keys[2]
	end
end

-- Small talk with every NPC, on another key so it never hides the prompt of the current step.
local function addChat(marker: Instance)
	local id = marker:GetAttribute("Id")
	if type(id) ~= "string" or Npc.roles[id] == nil then
		return -- nobody stands there yet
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

-- Notes above a thing: doors, the time clock and the laptop ------------------------------------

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

-- The things of the big office: before the last rank they only have something to say.
function forCeo(anchor, event, note)
	local state = Store.get()
	if state and isCeo(state) then
		Bus.fire(event)
	else
		showNote(anchor, (Text.topFloor :: any)[note] :: string)
		Bus.fire("Sound", "locked")
	end
end

local noteTurns: { [any]: number } = {}

-- The lines of a list take turns, so nobody reads the same joke twice in a row.
local function nextLine(list: { string }): string
	local turn = noteTurns[list] or 0
	noteTurns[list] = turn + 1
	return list[turn % #list + 1]
end

local function playerHead(): Instance?
	local character = Players.LocalPlayer.Character
	return if character then character:FindFirstChild("Head") else nil
end

local lastReason = 0

local function showLocked(owner: Instance)
	-- any reason except the one shown last
	local count = #Text.lockedDoors
	lastReason = (lastReason + math.random(1, math.max(count - 1, 1)) - 1) % count + 1
	showNote(owner, Text.lockedDoors[lastReason])
	Bus.fire("Sound", "locked")
end

local doorsReady = false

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

-- The middle of all leaves. Not the box of the model: a reader on the wall would move that aside.
local function middleOf(model: Instance): Vector3
	local sum, count = Vector3.zero, 0
	for _, leaf in model:GetDescendants() do
		if leaf.Name == "Leaf" and leaf:IsA("BasePart") then
			sum += leaf.Position
			count += 1
		end
	end
	return if count > 0 then sum / count else sum
end

-- What the map calls the room behind a door.
local function roomOf(model: Instance): any
	return model:GetAttribute("Room") or model:GetAttribute("Id")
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

-- The arrows only lead through doors that open for this player.
local function refreshPasses()
	local state = Store.get()
	local changed = false
	for _, door in doors do
		local answer = if state then Game.door(state, door.access, door.room, false) else "Open"
		local open = answer == "Open" or answer == "Chip"
		for _, pass in door.passes do
			if pass.PassThrough ~= open then
				pass.PassThrough = open
				changed = true
			end
		end
	end
	if changed and doorsReady then
		Bus.fire("DoorsReady")
	end
end

local function addDoor(model: Instance)
	local access = model:GetAttribute("Access")
	local center = middleOf(model)
	local passes: { PathfindingModifier } = {}
	local lights: { BasePart } = {}
	local leaves: { LeafMove } = {}
	local facing: CFrame? = nil
	for _, leaf in model:GetDescendants() do
		if leaf.Name == "ReaderLight" and leaf:IsA("BasePart") then
			leaf.Material = Enum.Material.Neon
			leaf.Color = READER_IDLE
			table.insert(lights, leaf)
		end
		if leaf.Name ~= "Leaf" or not leaf:IsA("BasePart") then
			continue
		end
		if access == "Entrance" or access == "Department" then
			leaf.CanCollide = true -- the map makes leaves passable, but here a no must be a no
		end
		local hinge = hingeOf(leaf, center)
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
				table.insert(passes, pass)
			end
		end
	end
	if facing == nil then
		warn("[eurofunk] World: door without a Leaf part:", model:GetFullName())
		return
	end
	doors[model] = {
		center = center,
		facing = facing,
		leaves = leaves,
		open = 0,
		goal = 0,
		side = 1,
		access = access,
		room = roomOf(model),
		lights = lights,
		passes = passes,
		refused = false,
		lightToken = 0,
	}
	refreshPasses()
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

local function showReader(door: Door, yes: boolean)
	door.lightToken += 1
	local token = door.lightToken
	for _, light in door.lights do
		light.Color = if yes then READER_YES else READER_NO
	end
	task.delay(READER_SECONDS, function()
		if token == door.lightToken then
			for _, light in door.lights do
				light.Color = READER_IDLE
			end
		end
	end)
end

-- Outside of a building is where its Spawn stands. Only matters for people without a chip.
local function isLeaving(door: Door, position: Vector3): boolean
	for _, spot in CollectionService:GetTagged("Spawn") do
		if spot:IsA("BasePart") and spot:GetAttribute("Id") == "EF1" then
			local look = door.facing.LookVector
			return (spot.Position - door.center):Dot(look) * (position - door.center):Dot(look) < 0
		end
	end
	return false
end

local lastBeep = -math.huge
local eveningTold = 0 -- the day on which the evening line was shown

-- True when the door may open for me. Beeps or buzzes on the way.
local function askReader(door: Door, me: Vector3, look: Vector3): boolean
	local state = Store.get()
	if state == nil then
		return false
	end
	local answer = Game.door(state, door.access, door.room, isLeaving(door, me))
	if answer == "Open" then
		return true
	end
	-- walking past a reader is not the same as walking up to it
	local to = (door.center - me) * Vector3.new(1, 0, 1)
	local facing = to.Magnitude < 0.1 or look:Dot(to.Unit) > 0.5
	if answer == "Chip" then
		if not facing and to.Magnitude > DOOR_PASSING then
			return false
		end
		showReader(door, true)
		if os.clock() - lastBeep > BEEP_PAUSE then
			Bus.fire("Sound", "beep")
		end
		lastBeep = os.clock()
		if door.access == "Inside" and eveningTold ~= state.day then
			eveningTold = state.day
			showNote(door.leaves[1].part, nextLine(Text.chip.evening))
		end
		return true
	end
	if not door.refused and facing and to.Magnitude < DOOR_REFUSE then
		door.refused = true
		showReader(door, false)
		if os.clock() - lastBeep > BEEP_PAUSE then
			Bus.fire("Sound", "buzz")
			showNote(
				door.leaves[1].part,
				nextLine(if answer == "NoChip" then Text.chip.missing else Text.chip.unknown)
			)
		end
		lastBeep = os.clock()
	end
	return false
end

-- others = where the other players are: their own reader has already let them in.
local function checkDoors(others: { Vector3 }, me: Vector3?, look: Vector3)
	for _, door in doors do
		local nearest, who = math.huge, nil :: Vector3?
		for _, position in others do
			local distance = (position - door.center).Magnitude
			if distance < nearest then
				nearest, who = distance, position
			end
		end
		if me then
			local distance = (me - door.center).Magnitude
			if distance > DOOR_CLOSE_AT then
				door.refused = false
			end
			-- an open door stays open for me; a closed one asks for the chip first
			if
				distance < nearest
				and (
					door.goal == 1
					or (distance < DOOR_OPEN_AT and nearest >= DOOR_OPEN_AT and askReader(door, me, look))
				)
			then
				nearest, who = distance, me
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

-- The time clock in the lobby -----------------------------------------------------------------

local function timeClockPart(): Instance?
	for _, anchor in CollectionService:GetTagged("Interact") do
		if anchor:GetAttribute("Action") == "TimeClock" then
			return anchor
		end
	end
	return nil
end

local function showAtTimeClock(line: string)
	local owner = timeClockPart() or playerHead()
	if owner then
		showNote(owner, line)
	end
end

useTimeClock = function()
	local state = Store.get()
	if state == nil then
		return
	elseif not state.clockedIn then
		Store.send({ type = "ClockIn" })
	elseif Game.canClockOut(state) then
		Store.send({ type = "ClockOut" })
	else
		Bus.fire("Sound", "buzz")
		showAtTimeClock(nextLine(Text.clock.tooEarly))
	end
end

local wasClockedIn: boolean? = nil

local function showTimeClock(state: State, effects: { Types.Effect })
	local before = wasClockedIn
	wasClockedIn = state.clockedIn
	if before == false and state.clockedIn then
		Bus.fire("Sound", "clock")
		showAtTimeClock(nextLine(Text.clock.clockIn))
	end
	for _, effect in effects do
		if effect.type == "DayDone" then
			Bus.fire("Sound", "clock")
			showAtTimeClock(
				nextLine(if Game.isEvening(state) then Text.clock.overtime else Text.clock.clockOut)
			)
		elseif effect.type == "ChipReceived" then
			local owner = playerHead()
			Bus.fire("Sound", "beep")
			if owner then
				showNote(owner, Text.chip.received)
			end
		end
	end
end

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
		showNote(owner, nextLine(Text.laptopLocked))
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

local function rootFrame(player: Player): CFrame?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.CFrame else nil
end

local function watch()
	while true do
		local others: { Vector3 } = {}
		for _, player in Players:GetPlayers() do
			local frame = rootFrame(player)
			if frame and player ~= Players.LocalPlayer then
				table.insert(others, frame.Position)
			end
		end
		local me = rootFrame(Players.LocalPlayer)
		checkDoors(others, me and me.Position, if me then me.LookVector else Vector3.zAxis)
		if me then
			checkAmbience(me.Position)
		end
		task.wait(TICK)
	end
end

local function setup()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	eachTagged("Door", addDoor) -- first: the arrows wait for it
	doorsReady = true
	Bus.fire("DoorsReady")
	eachTagged("Interact", addInteract)
	eachTagged("LockedDoor", addLockedDoor)
	if timeClockPart() == nil then
		warn("[eurofunk] World: the map has no TimeClock")
	end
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
		refreshPasses()
		showTimeClock(state, effects)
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
	for id, role in Text.roles do
		Npc.roles[id] = Npc.roles[id] or role
	end
	Npc.start()
	Life.start()
	task.spawn(setup)
end

return World
