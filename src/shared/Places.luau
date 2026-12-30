--!strict
-- The floors a player can stand on, for the lift. Each one is its own map at its own x position (studs).
local Departments = require("./Departments")
local Types = require("./Types")

export type Place = { id: string, building: string, floor: string, name: string, info: string, x: number }

local Places = {}

local list: { Place } = {
	{
		id = "EF1",
		building = "EF1",
		floor = "Ground floor",
		name = "Lobby and Com-Sol",
		info = "Front desk, Com-Sol, garage",
		x = 0,
	},
	{
		id = "EF1First",
		building = "EF1",
		floor = "First floor",
		name = "First Level Support",
		info = "Service desk, HR, Surfer Lounge",
		x = 18000,
	},
	{
		id = "EF1Top",
		building = "EF1",
		floor = "Top floor",
		name = "Biastra and management",
		info = "Canteen with balcony, project room, big office",
		x = 24000,
	},
	{
		id = "EF2Ground",
		building = "EF2",
		floor = "Ground floor",
		name = "Production",
		info = "Production hall, Mechanik, Fertigung",
		x = 22000,
	},
	{
		id = "EF2First",
		building = "EF2",
		floor = "First floor",
		name = "Store and test lab",
		info = "High shelves, Kaffeeküche, desks on test",
		x = 28000,
	},
	{
		id = "EF2Top",
		building = "EF2",
		floor = "Top floor",
		name = "Multimedia and IT Solutions",
		info = "M-Sol studio, IT-Sol, Piazza",
		x = 16000,
	},
	{
		id = "EF8First",
		building = "EF8",
		floor = "First floor",
		name = "IT Core",
		info = "Internal IT, Playground, gym",
		x = 20000,
	},
	{
		id = "EF8Top",
		building = "EF8",
		floor = "Top floor",
		name = "Cafeteria",
		info = "Lunch, Testbox Products, quiet corner",
		x = 26000,
	},
}
Places.list = list

local byId: { [string]: Place } = {}
for _, place in list do
	byId[place.id] = place
end

function Places.get(id: any): Place?
	return if type(id) == "string" then byId[id] else nil
end

-- Floors to eat and to look around, nobody works there
local NO_DEPARTMENT: { [string]: boolean } = { EF2First = true, EF8Top = true }

-- A floor opens together with the first department on it, a floor without one with the first department of its building.
-- The ground floor of EF1 is always open.
function Places.isOpen(state: Types.State, id: any): boolean
	if id == "EF1" then
		return true
	end
	local place = Places.get(id)
	if place == nil then
		return false
	end
	if id == "EF1Top" then
		return Departments.allPassed(state)
	end
	for _, dept in Departments.list do
		local there = dept.place == id
		if NO_DEPARTMENT[place.id] then
			local other = byId[dept.place]
			there = other ~= nil and other.building == place.building
		end
		if there and Departments.isOpen(state, dept.id) then
			return true
		end
	end
	return false
end

return Places
