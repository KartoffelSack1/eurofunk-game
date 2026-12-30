--!strict
-- Hold Shift to run. The walking speed itself comes from Game.walkSpeed (snacks, coffee machine, day); the server
-- sets it once a second, this module sets it at once and adds the running.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Bus = require(script.Parent:WaitForChild("Bus"))
local Store = require(script.Parent:WaitForChild("Store"))
local Game = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"))

local FACTOR = 1.6
local LEARNED = 1.5 -- seconds of running until the hint goes away

local Run = {}

function Run.start()
	local ran, told = 0, false
	RunService.Heartbeat:Connect(function(delta: number)
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local state = Store.get()
		if not humanoid or not state or humanoid.WalkSpeed <= 0 then
			return
		end
		local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
			or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		local speed = Game.walkSpeed(state) * (if shift then FACTOR else 1)
		if math.abs(humanoid.WalkSpeed - speed) > 0.01 then
			humanoid.WalkSpeed = speed
		end
		if shift and not told and humanoid.MoveDirection.Magnitude > 0.1 then
			ran += delta
			if ran > LEARNED then
				told = true
				Bus.fire("Ran")
			end
		end
	end)
end

return Run
