--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Remotes = require(script.Remotes) -- first, so clients find the remotes at once
local PlayerData = require(script.PlayerData)
local Actions = require(script.Actions)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Game = require(Shared:WaitForChild("Game"))
local LostThings = require(Shared:WaitForChild("LostThings"))

-- EF1 is the normal SpawnLocation; only a player who is on a trip has to be moved.
local function placeCharacter(player: Player, character: Model)
	if character:WaitForChild("HumanoidRootPart", 10) == nil then
		return
	end
	RunService.Heartbeat:Wait() -- Roblox puts the character on the SpawnLocation first
	local state = PlayerData.get(player)
	if state and state.place ~= "EF1" and player.Character == character then
		Actions.teleport(player, state.place)
	end
end

local function onJoin(player: Player)
	player.CharacterAdded:Connect(function(character)
		placeCharacter(player, character)
	end)
	local state = PlayerData.load(player)
	if state == nil then
		return
	end
	local richer, effects = Game.welcomeBack(state, DateTime.now().UnixTimestampMillis / 1000)
	if richer ~= state then
		PlayerData.set(player, richer)
	end
	Remotes.State:FireClient(player, richer, effects)
	local character = player.Character
	if character then
		placeCharacter(player, character)
	end
end

-- The ground under the real town. Workspace.StJohann is there after the import in Studio (assets/surroundings/README.md);
-- without it the game has only the simple outside of EF1.
task.spawn(function()
	local setup = game:GetService("ServerStorage"):FindFirstChild("StJohann")
	if setup and workspace:FindFirstChild("StJohann") then
		local ok, problem = pcall(function()
			(require :: any)(setup:FindFirstChild("Setup")).terrain()
			-- no ground inside EF1 (studs, in steps of the 4-stud voxels). The wall to the street stands at z = 35.
			workspace.Terrain:FillBlock(CFrame.new(66, 20, -10), Vector3.new(252, 48, 92), Enum.Material.Air)
		end)
		if not ok then
			warn("[eurofunk] terrain: " .. tostring(problem))
		end
	end
end)

Remotes.Action.OnServerEvent:Connect(Actions.handle)
Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(function(player)
	PlayerData.release(player)
	Actions.forget(player)
end)
-- Once a second: passive income, and the walking speed that the coffee machine gives.
task.spawn(function()
	local last = os.clock()
	while true do
		task.wait(1)
		local seconds = os.clock() - last
		last += seconds
		for _, player in Players:GetPlayers() do
			local state = PlayerData.get(player)
			if state == nil then
				continue
			end
			local richer = Game.earn(state, seconds, DateTime.now().UnixTimestampMillis / 1000)
			if richer ~= state then
				PlayerData.set(player, richer)
				Remotes.State:FireClient(player, richer, {})
			end
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local speed = Game.walkSpeed(state)
			if humanoid and humanoid.WalkSpeed ~= speed and humanoid.WalkSpeed > 0 then
				humanoid.WalkSpeed = speed
			end
			-- everything found: a title on the name tag
			if humanoid and LostThings.hasGlove(state) then
				local name = `{player.DisplayName} ({LostThings.GLOVE})`
				if humanoid.DisplayName ~= name then
					humanoid.DisplayName = name
				end
			end
		end
	end
end)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end
