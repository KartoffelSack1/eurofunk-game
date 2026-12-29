--!strict
-- Shows the way: arrows on the floor along a real path and a bobbing marker above the target.
-- Bus "Distance" (whole metres, or nil without a target) fires when the number changes.
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Goals = require(Shared:WaitForChild("Goals"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

local STUDS_PER_METRE = 3.571
local TICK = 0.2
local ARROWS = 12
local SPACING = 4 -- studs between arrows
local OFF_ROUTE = 9 -- studs from the route before a new one is made
local RETRY = 1.5 -- shortest time between two path requests
local RETRY_FAILED = 4
local ARRIVED = 7
local TOO_FAR = 1000 -- the target is in the other town: a teleport is still on its way
local MARKER_HEIGHT = 7
local AGENT_RADIUS = 1 -- the narrowest working door is 3.86 studs wide
local DOORS_WAIT = 6 -- seconds to wait for World to open the doors for paths
-- a target close to furniture may have no free floor: then the floor around it is tried
local GOAL_OFFSETS = {
	Vector3.zero,
	Vector3.new(0, 0, 3),
	Vector3.new(0, 0, -3),
	Vector3.new(3, 0, 0),
	Vector3.new(-3, 0, 0),
}

type Arrow = { left: Part, right: Part }

local Waypoints = {}
local started = false

local folder: Folder
local arrows: { Arrow } = {}
local marker: BillboardGui
local beam: Beam
local beamEnd: Part

local target: BasePart? = nil
local route: { Vector3 } = {}
local routeFor: BasePart? = nil
local failed = false
local computing = false
local nextTry = 0
local busy = false
local doorsReady = false -- before that every closed door is a wall
local stale = false -- the doors changed: the shown route may be wrong
local lastMetres: number? = nil

local function bar(): Part
	local part = Instance.new("Part")
	part.Name = "Arrow"
	part.Size = Vector3.new(0.35, 0.06, 1.3)
	part.Color = UIKit.colors.red
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = folder
	return part
end

local function build()
	folder = Instance.new("Folder")
	folder.Name = "WaypointArrows"
	for _ = 1, ARROWS do
		table.insert(arrows, { left = bar(), right = bar() })
	end

	beamEnd = bar()
	beamEnd.Name = "BeamEnd"
	local finish = Instance.new("Attachment")
	finish.Parent = beamEnd
	beam = Instance.new("Beam")
	beam.Attachment1 = finish
	beam.Color = ColorSequence.new(UIKit.colors.red)
	beam.Transparency = NumberSequence.new(0.35)
	beam.Width0, beam.Width1 = 0.5, 0.5
	beam.FaceCamera = true
	beam.LightEmission = 0.6
	beam.Enabled = false
	beam.Parent = beamEnd
	folder.Parent = workspace

	marker = Instance.new("BillboardGui")
	marker.Name = "WaypointMarker"
	marker.Size = UDim2.fromOffset(44, 44)
	marker.AlwaysOnTop = true
	marker.LightInfluence = 0
	marker.ResetOnSpawn = false
	marker.Enabled = false
	UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(26, 26),
		Rotation = 45,
		BackgroundColor3 = UIKit.colors.red,
		stroke = UIKit.colors.white,
		radius = 5,
		Parent = marker,
	})
	marker.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function findTarget(id: string?): BasePart?
	if id == nil then
		return nil
	end
	-- several floors have a lift: take the nearest
	local character = Players.LocalPlayer.Character
	local here = if character then character:GetPivot().Position else Vector3.zero
	local best: BasePart?, bestStuds = nil, math.huge
	for _, anchor in CollectionService:GetTagged("Waypoint") do
		if anchor:IsA("BasePart") and anchor:GetAttribute("Id") == id then
			local studs = (anchor.Position - here).Magnitude
			if studs < bestStuds then
				best, bestStuds = anchor, studs
			end
		end
	end
	return best
end

local function hideArrow(arrow: Arrow)
	arrow.left.Transparency = 1
	arrow.right.Transparency = 1
end

-- Route point `first` and the ones after it get an arrow each.
local function drawArrows(first: number)
	for slot, arrow in arrows do
		local here, ahead = route[first + slot], route[first + slot + 1]
		if here == nil or ahead == nil or (ahead - here).Magnitude < 0.1 then
			hideArrow(arrow)
			continue
		end
		local frame = CFrame.lookAt(here + Vector3.new(0, 0.12, 0), ahead + Vector3.new(0, 0.12, 0))
		arrow.left.CFrame = frame * CFrame.new(-0.4, 0, 0) * CFrame.Angles(0, -math.pi / 4, 0)
		arrow.right.CFrame = frame * CFrame.new(0.4, 0, 0) * CFrame.Angles(0, math.pi / 4, 0)
		local fade = 0.15 + 0.7 * (slot - 1) / ARROWS
		arrow.left.Transparency = fade
		arrow.right.Transparency = fade
	end
end

local function hideArrows()
	for _, arrow in arrows do
		hideArrow(arrow)
	end
end

-- Evenly spaced points along the path.
local function resample(points: { PathWaypoint }): { Vector3 }
	local result: { Vector3 } = {}
	local rest = 0
	for index = 2, #points do
		local from, to = points[index - 1].Position, points[index].Position
		local length = (to - from).Magnitude
		local at = rest
		while at < length do
			table.insert(result, from:Lerp(to, at / length))
			at += SPACING
		end
		rest = at - length
	end
	if #points > 0 then
		table.insert(result, points[#points].Position)
	end
	return result
end

-- Paths start and end on the floor; anchors and characters float above it.
local function onFloor(point: Vector3): Vector3
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(point + Vector3.new(0, 0.5, 0), Vector3.new(0, -12, 0), params)
	return if hit then hit.Position + Vector3.new(0, 0.2, 0) else point
end

local function compute(from: Vector3, goal: BasePart)
	computing = true
	local path = PathfindingService:CreatePath({
		AgentRadius = AGENT_RADIUS,
		AgentHeight = 5,
		AgentCanJump = false,
	})
	local found = false
	for _, offset in GOAL_OFFSETS do
		local ok = pcall(function()
			path:ComputeAsync(onFloor(from), onFloor(goal.Position + offset))
		end)
		found = ok and path.Status == Enum.PathStatus.Success
		if found or goal ~= target then
			break
		end
	end
	computing = false
	if goal ~= target then
		nextTry = 0 -- the goal changed while we were searching
		return
	end
	routeFor = goal
	failed = not found
	route = if failed then {} else resample(path:GetWaypoints())
	nextTry = os.clock() + (if failed then RETRY_FAILED else RETRY)
end

-- Index of the route point next to the player, and how far away it is.
local function nearestPoint(position: Vector3): (number, number)
	local best, distance = 0, math.huge
	for index, point in route do
		local away = (point - position).Magnitude
		if away < distance then
			best, distance = index, away
		end
	end
	return best, distance
end

local function setDistance(metres: number?)
	if metres ~= lastMetres then
		lastMetres = metres
		Bus.fire("Distance", metres)
	end
end

local function hideAll()
	hideArrows()
	beam.Enabled = false
	marker.Enabled = false
end

local function update()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local goal = target
	if goal == nil or root == nil or not root:IsA("BasePart") then
		hideAll()
		setDistance(nil)
		return
	end
	local distance = (goal.Position - root.Position).Magnitude
	if distance > TOO_FAR then
		hideAll()
		setDistance(nil)
		return
	end
	setDistance(math.round(distance / STUDS_PER_METRE))
	marker.Adornee = goal
	marker.Enabled = not busy
	if distance < ARRIVED then
		hideArrows()
		beam.Enabled = false
		return
	end

	local index, away = 0, math.huge
	if routeFor == goal then
		index, away = nearestPoint(root.Position)
	end
	if doorsReady and (away > OFF_ROUTE or stale) and not computing and os.clock() >= nextTry then
		stale = false
		task.spawn(compute, root.Position, goal)
	end
	if index > 0 then
		drawArrows(index)
	else
		hideArrows()
	end
	-- no path: a straight line is better than nothing
	local straight = failed and routeFor == goal
	if straight then
		beamEnd.CFrame = CFrame.new(goal.Position)
		local start = root:FindFirstChild("RootAttachment") or root:FindFirstChildOfClass("Attachment")
		beam.Attachment0 = if start and start:IsA("Attachment") then start else nil
	end
	beam.Enabled = straight
end

function Waypoints.start()
	if started then
		return
	end
	started = true
	build()
	Bus.on("UiBusy", function(on)
		busy = on == true
	end)
	-- World says when the doors are set up, and again when the chip opens other ones
	Bus.on("DoorsReady", function()
		doorsReady = true
		stale = true
		nextTry = 0
	end)
	task.delay(DOORS_WAIT, function()
		doorsReady = true
	end)
	RunService.Heartbeat:Connect(function()
		if marker.Enabled then
			local bob = if UIKit.reducedMotion() then 0 else math.sin(os.clock() * 3) * 0.5
			marker.StudsOffsetWorldSpace = Vector3.new(0, MARKER_HEIGHT + bob, 0)
		end
	end)
	task.spawn(function()
		while true do
			local state = Store.get()
			local wanted = findTarget(if state then Goals.current(state).waypoint else nil)
			if wanted ~= target then
				target = wanted
				routeFor = nil
				route = {}
				failed = false
				nextTry = 0
			end
			update()
			task.wait(TICK)
		end
	end)
end

return Waypoints
