-- lune run build/check_ef1top.luau   checks EF1Top.rbxm against docs/CONTRACT.md
require("./lib/checkfloor")({
	name = "EF1Top", x = 24000, script = "build/maps/ef1top.luau", parts = 6500, lights = 60, walk = { -30, -11, 30, 26 },
	anchors = {
		Waypoint = { "Lift", "Board", "ExamBoard", "SignIt", "WorldRoutes", "BigPitch", "ExamFinal", "Projects", "Globe", "Handover", "Snack" },
		Interact = { "Lift", "Talk:BoardLead", "Task:SignIt", "Task:WorldRoutes", "Task:BigPitch", "Task:ExamBoard", "Task:ExamFinal", "Projects", "Globe", "Handover", "Snack" },
		Spawn = { "EF1Top" },
		NPC = { "BoardLead", "BoardMate1", "BoardMate2" },
		Ambience = { "Lobby", "Office" },
	},
	access = { Board = "Department" },
	-- board width, height, height of its middle, free space behind (meters)
	stations = { SignIt = { 6, 3.4, 2, 0.6 }, WorldRoutes = { 6.4, 3.6, 2.05, 0.6 }, BigPitch = { 6.4, 3.6, 2.05, 0.6 } },
})
