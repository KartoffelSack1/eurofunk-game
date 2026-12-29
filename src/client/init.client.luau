--!strict
-- Starts the client modules in the order of docs/CONTRACT.md. One broken module never stops the others.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

local Store = require(script:WaitForChild("Store"))
local UIKit = require(script:WaitForChild("UIKit"))

local MODULES = { "Sound", "Hud", "Phone", "Result", "Waypoints", "World", "Dialog", "DeskFit", "Trip" }
local SLOW = 10 -- seconds before a module that is still starting is reported and passed over
local WAITING_TEXT = "Connecting to eurofunk ..."

local function startModule(name: string)
	local module = script:WaitForChild(name, 5)
	if not module then
		warn(string.format("[eurofunk] client module %s is missing", name))
		return
	end
	local finished = false
	task.spawn(function()
		local problem = ""
		local ok = xpcall(function()
			local loaded = (require :: any)(module)
			loaded.start()
		end, function(message)
			problem = tostring(message) .. "\n" .. debug.traceback()
		end)
		finished = true
		if not ok then
			warn(string.format("[eurofunk] client module %s failed: %s", name, problem))
		end
	end)
	local limit = os.clock() + SLOW
	while not finished and os.clock() < limit do
		task.wait()
	end
	if not finished then
		warn(string.format("[eurofunk] client module %s is still starting after %d s", name, SLOW))
	end
end

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

-- Roblox's own player list and chat would cover the level and money cards.
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
	local chat = TextChatService:WaitForChild("ChatWindowConfiguration", 10)
	if chat and chat:IsA("ChatWindowConfiguration") and not UIKit.isTouch() then
		chat.VerticalAlignment = Enum.VerticalAlignment.Bottom
	end
end)

task.spawn(Store.start)
if not Store.waitForState(3) then
	local gui = UIKit.screen("Connecting", 60)
	UIKit.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = UIKit.colors.card,
		BackgroundTransparency = 0,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 56),
		Text = WAITING_TEXT,
		TextXAlignment = Enum.TextXAlignment.Center,
		radius = 12,
		Parent = gui,
	})
	while not Store.waitForState(15) do
		warn("[eurofunk] still no state from the server. Is ServerScriptService.Server running?")
	end
	gui:Destroy()
end

for _, name in MODULES do
	startModule(name)
end
