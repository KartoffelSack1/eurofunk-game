-- lune run build/check_ef2top.luau   checks EF2Top.rbxm against docs/CONTRACT.md
require("./lib/checkfloor")({
	name = "EF2Top", x = 16000, script = "build/maps/ef2top.luau", parts = 7600, lights = 66, walk = { -30, -6, 35, 26.5 },
	anchors = {
		Waypoint = { "Lift", "MSol", "ITSol", "ExamMSol", "ExamITSol", "WallBuilder", "SignalSwitcher", "StationDisplay", "RackRoute", "ServerTetris", "PacketGate" },
		Interact = { "Lift", "Talk:MSolLead", "Task:WallBuilder", "Task:SignalSwitcher", "Task:StationDisplay", "Task:ExamMSol",
			"Talk:ITSolLead", "Task:RackRoute", "Task:ServerTetris", "Task:PacketGate", "Task:ExamITSol" },
		Spawn = { "EF2Top" },
		NPC = { "MSolLead", "MSolMate1", "MSolMate2", "ITSolLead", "ITSolMate1", "ITSolMate2" },
		Ambience = { "Lobby", "Office", "Kitchen" },
	},
	access = { MSol = "Department", ITSol = "Department" },
	-- board width, height, height of its middle, free space behind (meters)
	stations = {
		WallBuilder = { 7.6, 3.6, 2.1, 0.6 }, SignalSwitcher = { 6, 3.2, 2, 0.02 }, StationDisplay = { 4.4, 2.5, 2, 0.02 },
		RackRoute = { 5, 3.2, 1.95, 0.5 }, ServerTetris = { 6, 3.4, 2, 0.5 }, PacketGate = { 6.4, 3.4, 2, 0.5 },
	},
})
