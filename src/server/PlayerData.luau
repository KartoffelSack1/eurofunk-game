--!strict
-- Holds the state of every player. Saves with ProfileStore; without it everything stays in memory.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Game = require(Shared:WaitForChild("Game"))
local Types = require(Shared:WaitForChild("Types"))

type State = Types.State

local STORE_NAME = "PlayerState"
-- On a live server another server may still hold the save; ProfileStore takes it over after 40 s.
local LOAD_SECONDS = if RunService:IsStudio() then 8 else 45

local PlayerData = {}
local states: { [Player]: State } = {}
local profiles: { [Player]: any } = {}
local memory: { [number]: State } = {} -- by UserId, for players without a profile

local store: any = nil
do
	local vendor = ServerScriptService:WaitForChild("Vendor", 5)
	local module: any = vendor and vendor:FindFirstChild("ProfileStore")
	local ok, result = pcall(function()
		return (require :: any)(module).New(STORE_NAME, {})
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] ProfileStore is not usable, progress is not saved: " .. tostring(result))
	end
end

-- Yields until the profile is there, or gives up and returns nil.
local function openProfile(player: Player): any
	if store == nil then
		return nil
	end
	local profile: any = nil
	local finished, gaveUp = false, false
	task.spawn(function()
		local ok, result = pcall(function()
			return store:StartSessionAsync(tostring(player.UserId), {
				Cancel = function()
					return gaveUp or player.Parent ~= Players
				end,
			})
		end)
		if ok and gaveUp and result then
			result:EndSession() -- too late, the player already plays from memory
		elseif ok then
			profile = result
		else
			warn("[PlayerData] load failed: " .. tostring(result))
		end
		finished = true
	end)
	local deadline = os.clock() + LOAD_SECONDS
	while not finished and os.clock() < deadline and player.Parent == Players do
		task.wait()
	end
	gaveUp = not finished
	return profile
end

-- Yields. Returns nil when the player left in the meantime.
function PlayerData.load(player: Player): State?
	local profile = openProfile(player)
	if player.Parent ~= Players then
		if profile then
			profile:EndSession()
		end
		return nil
	end
	if profile then
		if player.UserId > 0 then -- Studio test players have negative ids
			profile:AddUserId(player.UserId)
		end
		profile.OnSessionEnd:Connect(function()
			if profiles[player] == profile then
				-- Another server took the save over: playing on here would lose progress.
				profiles[player] = nil
				states[player] = nil
				player:Kick()
			end
		end)
		profiles[player] = profile
	end
	local state = Game.restore(if profile then profile.Data.state else memory[player.UserId])
	PlayerData.set(player, state)
	return state
end

function PlayerData.get(player: Player): State?
	return states[player]
end

function PlayerData.set(player: Player, state: State)
	states[player] = state
	local profile = profiles[player]
	if profile then
		profile.Data.state = state
	else
		memory[player.UserId] = state
	end
end

function PlayerData.release(player: Player)
	local profile = profiles[player]
	profiles[player] = nil
	states[player] = nil
	if profile then
		profile:EndSession()
	end
end

return PlayerData
