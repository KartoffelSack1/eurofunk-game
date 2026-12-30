-- lune run build/check_ef8first.luau   checks EF8First.rbxm against docs/CONTRACT.md
require("./lib/checkfloor")({
	name = "EF8First", x = 20000, script = "build/maps/ef8first.luau", parts = 6500, lights = 60, walk = { -31, -11, 31, 26 },
	anchors = {
		Waypoint = { "Lift", "ITCore", "ExamITCore", "LaptopPit", "CoolServers", "CableRescue" },
		Interact = { "Lift", "Talk:ITCoreLead", "Task:LaptopPit", "Task:CoolServers", "Task:CableRescue", "Task:ExamITCore" },
		Spawn = { "EF8First" },
		NPC = { "ITCoreLead", "ITCoreMate1", "ITCoreMate2" },
		Ambience = { "Lobby", "Office" },
	},
	access = { ITCore = "Department", ["Server room"] = "Inside" },
	-- board width, height, height of its middle, free space behind (meters)
	stations = { LaptopPit = { 6, 3.4, 2, 0.6 }, CoolServers = { 6.4, 3.6, 2.05, 0.6 }, CableRescue = { 6, 3.4, 2, 0.6 } },
})
