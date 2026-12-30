--!strict
-- Where the lost things lie: map parts with the tag `LostSpot` and the attribute `Id` = `<Place>1` to 4.
-- An attribute `Where` ("the coffee machine") names the kind of place; without it the nearest waypoint does.
local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Departments = require(Shared:WaitForChild("Departments"))

local LostSpots = {}
local NEAR = 60 -- studs

local WORDS: { [string]: string } = {
	Lift = "the lift",
	Projects = "the project table",
	Globe = "the globe",
	Handover = "the old cap",
	FrontDesk = "the front desk",
	Coffee = "the coffee",
	Flurfunk = "the coffee",
	TimeClock = "the time clock",
	Van = "the van",
	Garage = "the garage",
	Snack = "the food",
	Storekeeper = "the storekeeper",
	Cook8 = "the cook",
}

local function nameOf(id: any): string?
	if type(id) ~= "string" then
		return nil
	end
	local job, dept = Departments.task(id), Departments.get(id)
	return WORDS[id] or (if job then `the station "{job.name}"` elseif dept then dept.name else nil)
end

function LostSpots.find(id: string): BasePart?
	for _, spot in CollectionService:GetTagged("LostSpot") do
		if spot:IsA("BasePart") and spot:GetAttribute("Id") == id and spot:IsDescendantOf(workspace) then
			return spot
		end
	end
	return nil
end

-- "the coffee machine", or nil when nothing with a name is near
function LostSpots.where(id: string): string?
	local spot = LostSpots.find(id)
	if spot == nil then
		return nil
	end
	local given = spot:GetAttribute("Where")
	if type(given) == "string" and given ~= "" then
		return given
	end
	local best: string? = nil
	local nearest = NEAR
	for _, tag in { "Waypoint", "Interact" } do
		for _, anchor in CollectionService:GetTagged(tag) do
			if anchor:IsA("BasePart") then
				local name = nameOf(anchor:GetAttribute("Id") or anchor:GetAttribute("Action"))
				local far = (anchor.Position - spot.Position).Magnitude
				if name and far < nearest then
					best, nearest = name, far
				end
			end
		end
	end
	return best
end

return LostSpots
