-- lune run build/check_ef8top.luau   checks EF8Top.rbxm against docs/CONTRACT.md
require("./lib/checkfloor")({
	name = "EF8Top", x = 26000, script = "build/maps/ef8top.luau", parts = 5500, lights = 50, walk = { -31, -7, 31, 29 },
	anchors = {
		Waypoint = { "Lift", "Snack", "Cook8" },
		Interact = { "Lift", "Snack", "Talk:Cook8" },
		Spawn = { "EF8Top" },
		NPC = { "Cook8" },
		Ambience = { "Lobby", "Kitchen", "Office" },
	},
	access = { Tesla = "Inside", Curie = "Inside", Lamarr = "Inside", Turing = "Inside", Testbox = "Inside" },
	stations = {},
})
