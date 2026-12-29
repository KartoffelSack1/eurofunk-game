--!strict
-- Creates the two remotes. Action: client -> server. State: server -> client (state, effects).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local action = Instance.new("RemoteEvent")
action.Name = "Action"
action.Parent = folder

local state = Instance.new("RemoteEvent")
state.Name = "State"
state.Parent = folder

folder.Parent = ReplicatedStorage -- last, so clients never see it half built

return { Action = action, State = state }
