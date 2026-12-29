--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Remotes = require(script.Remotes) -- first, so clients find the remotes at once
local PlayerData = require(script.PlayerData)
local Actions = require(script.Actions)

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
	Remotes.State:FireClient(player, state, {})
	local character = player.Character
	if character then
		placeCharacter(player, character)
	end
end

Remotes.Action.OnServerEvent:Connect(Actions.handle)
Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(function(player)
	PlayerData.release(player)
	Actions.forget(player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end
