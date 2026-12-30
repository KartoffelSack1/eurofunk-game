-- lune run build/check_ef2first.luau   checks EF2First.rbxm against docs/CONTRACT.md
require("./lib/checkfloor")({
	name = "EF2First", x = 28000, script = "build/maps/ef2first.luau", parts = 5500, lights = 50, walk = { -31, -9, 31, 25 },
	anchors = {
		Waypoint = { "Lift", "Snack", "Storekeeper" },
		Interact = { "Lift", "Snack", "Talk:Storekeeper" },
		Spawn = { "EF2First" },
		NPC = { "Storekeeper" },
		Ambience = { "Lobby", "Kitchen", "Office" },
	},
	access = { TestLab = "Inside" },
	stations = {},
})
