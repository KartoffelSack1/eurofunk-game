--!strict
-- The story steps in order, and where the player has to go for each one.
local Types = require("./Types")

type StepId = Types.StepId
type State = Types.State
export type Step = { id: StepId, waypoint: string? }

local Steps = {}

local list: { Step } = {
	{ id = "MeetFrontDesk", waypoint = "FrontDesk" },
	{ id = "ClockIn", waypoint = "TimeClock" },
	{ id = "GoComSol", waypoint = "ComSol" },
	{ id = "DeskFit", waypoint = "ComSolBench" },
	{ id = "BuyLaptop" }, -- done on the phone
	{ id = "HearFlurfunk", waypoint = "CoffeeKitchen" },
	{ id = "LoadVan", waypoint = "LoadingBay" },
	{ id = "BuildDesk", waypoint = "BuildDesk" },
	{ id = "WireRack", waypoint = "ServerRack" },
	{ id = "ConnectDevices", waypoint = "DeviceShelf" },
	{ id = "TestCall", waypoint = "TestPhone" },
	{ id = "GoHome", waypoint = "VanMusterstadt" },
	{ id = "ClockOut", waypoint = "TimeClock" },
	{ id = "Done" },
}
Steps.list = list

local indexById: { [string]: number } = {}
for index, step in list do
	indexById[step.id] = index
end

-- Position in the story, or nil when the id is unknown.
function Steps.index(id: string): number?
	return indexById[id]
end

-- The step after this one. Done stays Done.
function Steps.next(id: StepId): StepId
	local index = indexById[id]
	if index == nil or index >= #list then
		return "Done"
	end
	return list[index + 1].id
end

function Steps.waypoint(id: string): string?
	local index = indexById[id]
	return if index then list[index].waypoint else nil
end

-- Which step a running trip is at.
function Steps.ofTrip(trip: Types.Trip): StepId
	for _, part in Steps.partOrder do
		if not trip.parts[part] then
			return "BuildDesk"
		end
	end
	for _, cable in Steps.cables do
		if not trip.cables[cable] then
			return "WireRack"
		end
	end
	for _, device in Steps.devices do
		if not trip.devices[device] then
			return "ConnectDevices"
		end
	end
	return if trip.dispatched then "GoHome" else "TestCall"
end

-- Like waypoint(), but also guides repeat trips, during which the step stays Done.
function Steps.waypointFor(state: State): string?
	local trip = state.trip
	if state.step == "Done" and trip then
		return Steps.waypoint(Steps.ofTrip(trip))
	end
	return Steps.waypoint(state.step)
end

local partOrder: { Types.PartId } =
	{ "Frame", "RackBody", "Backbone", "Top", "Touchscreen", "Monitors", "LightBar" }
Steps.partOrder = partOrder

local cables: { Types.CableId } = { "Uplink", "Desk", "Radio", "Phone", "VideoWall" }
Steps.cables = cables

local devices: { Types.DeviceId } = { "Radio", "Phone" }
Steps.devices = devices

return Steps
