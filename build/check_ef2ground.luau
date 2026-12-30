-- lune run build/check_ef2ground.luau   checks EF2Ground.rbxm against docs/CONTRACT.md
require("./lib/checkfloor")({
	name = "EF2Ground", x = 22000, script = "build/maps/ef2ground.luau", parts = 6500, lights = 60, walk = { -27, -4, 27, 33 },
	anchors = {
		Waypoint = { "Lift", "Production", "ExamProduction", "PanelCutter", "FrameFit", "LiftTest" },
		Interact = { "Lift", "Talk:ProductionLead", "Task:PanelCutter", "Task:FrameFit", "Task:LiftTest", "Task:ExamProduction" },
		Spawn = { "EF2Ground" },
		NPC = { "ProductionLead", "ProductionMate1", "ProductionMate2" },
		Ambience = { "Lobby", "Office" },
	},
	access = { Production = "Department" },
	-- board width, height, height of its middle, free space behind (meters)
	stations = { PanelCutter = { 6, 3.4, 2, 0.6 }, FrameFit = { 6.4, 3.6, 2.05, 0.6 }, LiftTest = { 6, 3.6, 2.05, 0.6 } },
})
