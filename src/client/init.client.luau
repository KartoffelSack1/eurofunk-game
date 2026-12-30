--!strict
-- Starts the client modules in the order of docs/CONTRACT.md. One broken module never stops the others.
-- For tests: the attributes `Started` and `Failed` on this script list module names, `Ready` is set at the end.
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

local MODULES = {
	"Sound",
	"Hud",
	"Phone",
	"Result",
	"Waypoints",
	"Atmosphere",
	"Surroundings",
	"World",
	"Run",
	"Dialog",
	"DeskFit",
	"Trip",
	"TaskHost",
	"Lift",
	"ProjectTable",
	"Globe",
	"Handover",
	"Moments",
	"SnackBar",
	"LostAndFound",
	"Morning",
}
local HELPERS = {
	"Npc",
	"Cutscene",
	"BuildDesk",
	"ServerRack",
	"Devices",
	"TestCall",
	"TaskCards",
	"FullScreen",
	"Figure",
	"GlobeKit",
	"SnackArt",
	"LostArt",
	"LostSpots",
	"PhoneLost",
} -- used by the modules above
local SLOW = 10 -- seconds before a module that is still starting is reported and passed over
local WAITING_TEXT = "Connecting to eurofunk ..."

local function note(list: "Started" | "Failed", name: string)
	local before = script:GetAttribute(list)
	script:SetAttribute(
		list,
		if type(before) == "string" and before ~= "" then before .. "," .. name else name
	)
end

-- Runs fn in its own thread. False when it failed or is still busy after SLOW seconds; both are warned.
local function guarded(name: string, fn: () -> ()): boolean
	local finished, ok = false, false
	task.spawn(function()
		local problem = ""
		ok = xpcall(fn, function(message)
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
	return finished and ok
end

local function load(name: string): any
	local module = script:WaitForChild(name, 5)
	if not module then
		warn(string.format("[eurofunk] client module %s is missing", name))
		return nil
	end
	local loaded: any = nil
	guarded(name, function()
		loaded = (require :: any)(module)
	end)
	return loaded
end

local function startModule(name: string)
	local module = load(name)
	local ok = module ~= nil and guarded(name, function()
		module.start()
	end)
	note(if ok then "Started" else "Failed", name)
end

local Store = load("Store")
local UIKit = load("UIKit")
if not Store or not UIKit then
	note("Failed", if Store then "UIKit" else "Store")
	script:SetAttribute("Ready", true)
	warn("[eurofunk] the client cannot start without Store and UIKit")
	return
end
for _, name in HELPERS do
	if not script:FindFirstChild(name) then
		warn(string.format("[eurofunk] client module %s is missing", name))
	end
end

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
	if chat and chat:IsA("ChatWindowConfiguration") then
		chat.VerticalAlignment = Enum.VerticalAlignment.Bottom
	end
end)

task.spawn(Store.start)
if not Store.waitForState(3) then
	local gui = UIKit.screen("Connecting", 60)
	local card = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(440, 120),
		radius = 24,
		shade = 0.8,
		shadow = 24,
		stroke = UIKit.colors.white,
		strokeAlpha = 0.85,
		Parent = gui,
	})
	UIKit.label({
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 0, 40),
		Text = WAITING_TEXT,
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		Parent = card,
	})
	local track = UIKit.box(card, 40, 84, 360, 6, UIKit.colors.raised, { r = 3, clip = true })
	local runner = UIKit.box(track, -120, 0, 120, 6, UIKit.colors.red, { r = 3 })
	task.spawn(function()
		while gui.Parent do
			runner.Position = UDim2.fromOffset(-120 + os.clock() * 320 % 480, 0)
			task.wait()
		end
	end)
	while not Store.waitForState(15) do
		warn("[eurofunk] still no state from the server. Is ServerScriptService.Server running?")
	end
	gui:Destroy()
end

for _, name in MODULES do
	startModule(name)
end
script:SetAttribute("Ready", true)
