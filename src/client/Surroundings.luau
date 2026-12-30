--!strict
-- Only what the player can see is in the Workspace of this client: the floor they are on, and the real town
-- (Workspace.StJohann) only on the ground floor of EF1. The other floors stand thousands of studs away and wait in
-- ReplicatedStorage; the server always keeps all of them. That saves a lot of frame rate.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Store = require(script.Parent.Store)
local Places = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Places"))

local FIRST = 6 -- seconds after the start: the other modules look for their parts on every floor first
local KEEP = 3 -- seconds that a floor stays after the player has left it, for the film and the lift doors
local NEAR = 900 -- studs; no floor is longer
local MUSTERSTADT_X = 14000

local Surroundings = {}

function Surroundings.start()
	local town = Workspace:FindFirstChild("StJohann")
	if town then
		Store.subscribe(function(state: any)
			local parent: Instance = if state.place == "EF1" then Workspace else ReplicatedStorage
			if town.Parent ~= parent then
				town.Parent = parent
			end
		end)
	end

	local map = Workspace:FindFirstChild("Map")
	if map == nil then
		return
	end
	local shelf = Instance.new("Folder")
	shelf.Name = "OtherFloors"
	shelf.Parent = ReplicatedStorage
	type Floor = { model: Instance, id: string, x: number, seen: number }
	local floors: { Floor } = {}
	local function add(id: string, x: number)
		local model = map:FindFirstChild(id)
		if model then
			table.insert(floors, { model = model, id = id, x = x, seen = os.clock() + FIRST })
		end
	end
	for _, place in Places.list do
		add(place.id, place.x)
	end
	add("Musterstadt", MUSTERSTADT_X)

	-- Two signs that a floor is needed: the state says so, or the character already stands there. A floor comes back
	-- at once and goes late, so nobody can fall through a floor that is not there yet.
	RunService.Heartbeat:Connect(function()
		local state, now = Store.get(), os.clock()
		local character = Players.LocalPlayer.Character
		local x = if character then character:GetPivot().Position.X else nil
		if state == nil or x == nil then
			return
		end
		for _, floor in floors do
			if state.place == floor.id or math.abs(x - floor.x) < NEAR then
				floor.seen = math.max(floor.seen, now)
				if floor.model.Parent ~= map then
					floor.model.Parent = map
				end
			elseif now - floor.seen > KEEP and floor.model.Parent == map then
				floor.model.Parent = shelf
				return -- one floor a frame, so that there is no hitch
			end
		end
	end)
end

return Surroundings
