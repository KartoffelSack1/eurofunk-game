--!strict
-- The real town around EF1 (Workspace.StJohann) is big. It is only there while the player is on the ground floor.
-- The other floors stand far away and have their own view, so nobody misses it, and the frame rate is better.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Store = require(script.Parent.Store)

local Surroundings = {}

function Surroundings.start()
	local town = Workspace:FindFirstChild("StJohann")
	if town == nil then
		return -- the simple outside of the map is in use
	end
	local function show(state: any)
		local parent: Instance = if state.place == "EF1" then Workspace else ReplicatedStorage
		if town.Parent ~= parent then
			town.Parent = parent
		end
	end
	Store.subscribe(show)
end

return Surroundings
