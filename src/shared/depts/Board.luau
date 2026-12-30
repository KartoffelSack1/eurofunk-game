--!strict
-- The top floor: the last step before CEO, and the work of the CEO afterwards. Tasks and stories are invented.
return {
	id = "Board",
	name = "Management",
	place = "EF1Top",
	lead = "BoardLead",
	leadName = "Office manager",
	goal = "The office manager on the top floor of EF1 knows everything. Go and say hello.",
	tasks = {
		{
			id = "SignIt",
			name = "Sign It",
			short = "A pile of paper, one good pen, no time.",
			how = {
				"Fits all rules on the yellow note? Sign on the line, then drag it to OUT.",
				"Breaks one rule? The shredder is hungry.",
				"Somewhere in the pile is a refund form. Martin would like to talk about it.",
			},
			keys = { { "Mouse", "Drag paper, hold to write" } },
			levels = { "Monday pile", "End of the quarter", "The auditor is watching" },
			pay = 1200,
			minutes = 45,
			minSeconds = 10,
			three = 1,
			two = 4,
		},
		{
			id = "WorldRoutes",
			name = "World Routes",
			short = "Connect control rooms around the whole planet.",
			how = {
				"Drag lines from town to town until everybody has a way home to St. Johann.",
				"Cable is short and every place holds 3 lines. Relays help, a satellite jumps an ocean.",
				"Click a line to take it back. Then press GO LIVE.",
			},
			keys = {
				{ "Mouse", "Drag a line, click it to undo" },
				{ "A D", "Turn it, or right mouse" },
				{ "Space", "Next line by satellite" },
			},
			levels = { "Europe", "Two oceans", "Storm season" },
			pay = 1200,
			minutes = 45,
			minSeconds = 8,
			three = 1,
			two = 4,
		},
		{
			id = "BigPitch",
			name = "The Big Pitch",
			short = "Twelve slides, five faces, one chance.",
			how = {
				"The bubbles show what they want to see. Pick the slide that most of them like.",
				"Then talk: press Space when a word is in the ring. Breathing is allowed.",
				"Never read the slide out loud.",
			},
			keys = { { "Mouse", "Pick a slide" }, { "Space", "On the beat (a click works too)" } },
			levels = { "Friendly round", "The money people", "The projector dies" },
			pay = 1200,
			minutes = 45,
			minSeconds = 10,
			three = 1,
			two = 4,
		},
	},
	exam = {
		id = "ExamBoard",
		name = "The big chair",
		story = {
			"The board is looking for a new CEO. The chair is already warm.",
			"Sign what is waiting, connect the world, and then convince them.",
			"Four years ago you were looking for the coffee machine.",
		},
		parts = { "SignIt", "WorldRoutes", "BigPitch" },
		fail = 9,
		pay = 60000,
	},
	tool = {
		name = "Golden Pen",
		info = "You are the CEO now: open places all over the world. All tasks pay +10%.",
	},
	dialog = {
		BoardLead = {
			{
				"There you are! I put you in the calendar three years ago.",
				"Everybody thinks the big office runs the company. The calendar runs the company.",
				"Papers, the world, and one good speech: that is the job up here.",
				"With 5 stars you may knock at the big door.",
			},
			{ "He is in a meeting. She is in a meeting. The meeting is in a meeting." },
			{ "The refund form? It is on the pile. It has always been on the pile." },
		},
		BoardMate1 = {
			{ "I count money. It counts back." },
			{ "The coffee machine is a good investment. The beans are a decision." },
		},
		BoardMate2 = {
			{ "From the balcony you see the whole valley. And who comes late." },
			{ "Today there is Kaspressknödel. All meetings end at 11:30." },
		},
	},
	npcRoles = {
		BoardLead = "Office manager",
		BoardMate1 = "Finance",
		BoardMate2 = "Biastra",
	},
}
