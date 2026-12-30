-- lune run build/check_ef1first.luau   checks EF1First.rbxm against docs/CONTRACT.md
require("./lib/checkfloor")({
	name = "EF1First", x = 18000, script = "build/maps/ef1first.luau", parts = 6500, lights = 60, walk = { -29, -6, 23, 23 },
	anchors = {
		Waypoint = { "Lift", "FirstLevel", "ExamFirstLevel", "HotPhones", "ClearLine", "RemoteRescue" },
		Interact = { "Lift", "Talk:FirstLevelLead", "Task:HotPhones", "Task:ClearLine", "Task:RemoteRescue", "Task:ExamFirstLevel" },
		Spawn = { "EF1First" },
		NPC = { "FirstLevelLead", "FirstLevelMate1", "FirstLevelMate2" },
		Ambience = { "Lobby", "Office" },
	},
	access = { FirstLevel = "Department", Lounge = "Inside", ["Low Tide"] = "Inside" },
	-- board width, height, height of its middle, free space behind (meters)
	stations = { HotPhones = { 7, 3.6, 2, 0.5 }, ClearLine = { 4.4, 2.6, 2, 0.5 }, RemoteRescue = { 5.6, 3.2, 1.95, 0.5 } },
})
