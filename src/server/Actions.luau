--!strict
-- Takes actions from clients: rate limit, type check, reducer, answer, teleport.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Game = require(Shared:WaitForChild("Game"))
local Types = require(Shared:WaitForChild("Types"))
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local BURST = 30
local PER_SECOND = 15
local MAX_TEXT = 64

-- Allowed fields of each action. Everything else a client sends is dropped.
local FIELDS: { [string]: { [string]: string } } = {
	Talk = { npc = "string" },
	ClockIn = {},
	ClockOut = {},
	StartDeskFit = { level = "number" },
	FinishDeskFit = { level = "number", mistakes = "number" },
	CancelDeskFit = {},
	BuyUpgrade = { id = "string", count = "number|nil" }, -- "nil" = may be missing
	LockLaptop = {},
	HearFlurfunk = {},
	AcceptTrip = {},
	PlacePart = { part = "string" },
	PatchCable = { cable = "string", port = "string" },
	ConnectDevice = { device = "string", port = "string" },
	AnswerCall = {},
	LocateCall = { place = "string" },
	SendUnit = { unit = "string" },
	ReturnHome = {},
	StartTask = { task = "string", level = "number" },
	FinishTask = { task = "string", mistakes = "number" },
	CancelTask = {},
	EatSnack = { id = "string" },
	PickLost = { id = "string" },
	OpenSite = { id = "string" },
	Handover = {},
	TravelTo = { place = "string" },
	SetSetting = { key = "string", value = "number|boolean" },
}

local Actions = {}
local buckets: { [Player]: { tokens: number, at: number } } = {}

local function allowed(player: Player): boolean
	local clock = os.clock()
	local bucket = buckets[player]
	if bucket == nil then
		bucket = { tokens = BURST, at = clock }
		buckets[player] = bucket
	end
	bucket.tokens = math.min(BURST, bucket.tokens + (clock - bucket.at) * PER_SECOND)
	bucket.at = clock
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- A clean copy with only known fields of the right type, or nil.
function Actions.clean(raw: any): Types.Action?
	if type(raw) ~= "table" or type(raw.type) ~= "string" then
		return nil
	end
	local fields = FIELDS[raw.type]
	if fields == nil then
		return nil
	end
	local action: Types.Action = { type = raw.type }
	for name, kinds in fields do
		local value = raw[name]
		local kind = type(value)
		if table.find(string.split(kinds, "|"), kind) == nil then
			return nil
		end
		if kind == "string" and #value > MAX_TEXT then
			return nil
		end
		if kind == "number" and (value ~= value or math.abs(value) == math.huge) then
			return nil
		end
		action[name] = value
	end
	return action
end

function Actions.teleport(player: Player, place: string)
	local character = player.Character
	if character == nil then
		return
	end
	for _, spawnPart in CollectionService:GetTagged("Spawn") do
		if spawnPart:IsA("BasePart") and spawnPart:GetAttribute("Id") == place then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Sit = false -- otherwise the seat would come along
			end
			character:PivotTo(spawnPart.CFrame + Vector3.new(0, 3, 0))
			local root = character.PrimaryPart
			if root then
				root.AssemblyLinearVelocity = Vector3.zero
			end
			return
		end
	end
	warn("[Actions] no Spawn part with Id " .. place)
end

function Actions.handle(player: Player, raw: any)
	local state = PlayerData.get(player)
	if state == nil or not allowed(player) then
		return
	end
	local action = Actions.clean(raw)
	if action == nil then
		return
	end
	local now = DateTime.now().UnixTimestampMillis / 1000
	local nextState, effects = Game.apply(state, action, now)
	if nextState ~= state then
		PlayerData.set(player, nextState)
	end
	-- Also answers a refused action, so the client can never wait forever.
	Remotes.State:FireClient(player, nextState, effects)
	for _, effect in effects do
		if effect.type == "Teleport" then
			Actions.teleport(player, effect.to)
		end
	end
end

function Actions.forget(player: Player)
	buckets[player] = nil
end

return Actions
