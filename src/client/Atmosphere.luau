--!strict
-- Sun and mood: keeps the sun on the glass front of EF1 and turns the light golden when the working day gets late.
-- The static values (Lighting, Atmosphere, Bloom, ...) live in default.project.json.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

local MORNING, EVENING = 480, 1020 -- game minutes, 08:00 and 17:00
local SUN_MORNING, SUN_EVENING = 11.2, 16.9 -- ClockTime; the morning starts late so that the sun reaches the lobby
local SECONDS = 3

local Atmosphere = {}
local started = false
local shown = -1

local function show(state: Types.State)
	local share = math.clamp((state.minutes - MORNING) / (EVENING - MORNING), 0, 1)
	if share == shown then
		return
	end
	shown = share
	UIKit.tween(Lighting, SECONDS, {
		ClockTime = SUN_MORNING + (SUN_EVENING - SUN_MORNING) * share,
		ColorShift_Top = Color3.new(0.09 + 0.12 * share, 0.06 + 0.03 * share, 0.02),
	})
end

function Atmosphere.start()
	if started then
		return
	end
	started = true
	-- The glass front looks to +Z. The sun has to stand on that side, whatever sign the latitude needs for it.
	if Lighting:GetSunDirection().Z < 0 then
		Lighting.GeographicLatitude = -Lighting.GeographicLatitude
	end
	Store.subscribe(show)
end

return Atmosphere
