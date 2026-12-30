--!strict
-- IT Core: the internal IT, for everybody in the house. Tasks and stories are invented.
return {
	id = "ITCore",
	name = "IT Core",
	place = "EF8First",
	lead = "ITCoreLead",
	leadName = "IT Core lead",
	goal = "The IT Core lead is on the first floor of EF8, behind the pile of laptops.",
	tasks = {
		{
			id = "LaptopPit",
			name = "Laptop Pit Stop",
			short = "Fix laptops like a pit crew.",
			how = {
				"A laptop rolls in, the slip says what is wrong.",
				"Pull old parts out: what works goes into the green box, what is dead into the red one.",
				"New part in, shape and label must fit. All done? Slap the OK sticker on it.",
			},
			keys = { { "Mouse", "Grab, drag, shake" }, { "F", "Flip the laptop" } },
			levels = { "Slow Tuesday", "New starters", "Everything at once" },
			pay = 280,
			minutes = 45,
			minSeconds = 10,
			three = 1,
			two = 4,
		},
		{
			id = "CoolServers",
			name = "Cool the Servers",
			short = "Lead the cold air to where it is hot.",
			how = {
				"Red racks are too hot, blue air is cold.",
				"Turn and place the air guides until every rack is happy.",
				"Hot air has to get out again.",
			},
			keys = { { "Mouse", "Drag a guide, click turns it" }, { "R", "Turn it" } },
			levels = { "Warm morning", "Summer", "The big fan is broken" },
			pay = 280,
			minutes = 45,
			minSeconds = 8,
			three = 1,
			two = 4,
		},
		{
			id = "CableRescue",
			name = "Cable Rescue",
			short = "Untangle what grew under the desk for ten years.",
			how = {
				"Drag the plugs around until no cable lies over another one.",
				"All green? Then switch the power on. Not earlier.",
				"Do not ask who did this. Everybody did.",
			},
			keys = { { "Mouse", "Drag a plug" }, { "Space", "Power on" } },
			levels = { "One desk", "Meeting room", "The nest" },
			pay = 280,
			minutes = 45,
			minSeconds = 6,
			three = 1,
			two = 4,
		},
	},
	exam = {
		id = "ExamITCore",
		name = "Monday, 8:00",
		story = {
			"Twelve people start today. Their laptops start tomorrow.",
			"The server room is warm and somebody tripped over a cable.",
			"It is one minute past eight.",
		},
		parts = { "LaptopPit", "CoolServers", "CableRescue" },
		fail = 9,
		pay = 2000,
	},
	tool = {
		name = "Label Maker",
		info = "Everything is in order: upgrades cost 10% less. All tasks pay +10%.",
	},
	dialog = {
		ITCoreLead = {
			{
				"Hallo! Careful, that pile is a system. Do not touch the pile.",
				"We are the IT for the people who do IT. They all know better, of course.",
				"Laptops, cold air and cables: do these three and nobody in the house stands still.",
				"With 5 stars you may open the shop on a Monday at eight.",
			},
			{ "Every ticket starts with 'just a small thing'." },
			{ "The password is not on a note under the keyboard. It is on a note on top." },
		},
		ITCoreMate1 = {
			{ "I labelled every cable. Then I labelled the label maker." },
			{ "New laptops smell like hope." },
		},
		ITCoreMate2 = {
			{ "The server room is the best place in August. And in July. And today." },
			{ "Free gym upstairs. I go there to look at the machines. They need no updates." },
		},
	},
	npcRoles = {
		ITCoreLead = "IT Core lead",
		ITCoreMate1 = "Laptop colleague",
		ITCoreMate2 = "Server room colleague",
	},
}
