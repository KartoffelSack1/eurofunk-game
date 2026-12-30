--!strict
-- Production: Mechanik cuts and bends, Fertigung builds the desks. Tasks and stories are invented.
return {
	id = "Production",
	name = "Production",
	place = "EF2Ground",
	lead = "ProductionLead",
	leadName = "Production lead",
	goal = "The production lead is in the big hall, ground floor of EF2. Follow the sound of metal.",
	tasks = {
		{
			id = "PanelCutter",
			name = "Panel Cutter",
			short = "Lead the laser along the line. Calm hand, clean edge.",
			how = {
				"Hold the mouse button and follow the line on the sheet.",
				"Too fast and it does not cut. Too slow and it burns.",
				"Lift it between the shapes.",
			},
			keys = { { "Mouse", "Hold and guide the laser" } },
			levels = { "Straight work", "Round corners", "The special order" },
			pay = 420,
			minutes = 45,
			minSeconds = 8,
			three = 1,
			two = 4,
		},
		{
			id = "FrameFit",
			name = "Frame Fit",
			short = "Build the frame of a desk that must never wobble.",
			how = {
				"Look at the drawing, take the right profile and put it in place.",
				"Tighten the bolts crosswise: after one comes the opposite one.",
				"Stop in the green. Tight is tight, too tight is broken.",
			},
			keys = { { "Mouse", "Drag a profile, hold on a bolt" } },
			levels = { "One desk", "Corner desk", "Drawing with coffee stain" },
			pay = 420,
			minutes = 45,
			minSeconds = 10,
			three = 1,
			two = 4,
		},
		{
			id = "LiftTest",
			name = "Lift Test",
			short = "Move the desk up and down without spilling the coffee.",
			how = {
				"The desk has two motors. Keep the top level.",
				"Bring it into the green light and hold it there. Let go early, motors stop softly.",
				"The cup on top is full. Of course it is.",
			},
			keys = { { "W S", "Left motor" }, { "Up Down", "Right motor" }, { "Mouse", "Pull the handles" } },
			levels = { "One cup", "Screens on top", "Somebody leans on it" },
			pay = 420,
			minutes = 45,
			minSeconds = 10,
			three = 1,
			two = 4,
		},
	},
	exam = {
		id = "ExamProduction",
		name = "The first own desk",
		story = {
			"Today a complete desk leaves the hall, and it is yours.",
			"Cut the panels, build the frame, test the lift.",
			"Your initials go on the inside, where nobody ever looks.",
		},
		parts = { "PanelCutter", "FrameFit", "LiftTest" },
		fail = 9,
		pay = 3000,
	},
	tool = {
		name = "Magnetic Screwdriver",
		info = "You work and learn twice as fast: double XP. All tasks pay +10%.",
	},
	dialog = {
		ProductionLead = {
			{
				"Griaß di! Safety shoes, ears, eyes. Good, now you may look around.",
				"Upstairs they draw desks. Down here they become heavy.",
				"Cut, screw, lift: three jobs, and a millimetre is a lot.",
				"With 5 stars you build your first own desk, from the sheet to the last screw.",
			},
			{ "Measure twice, cut once. Measure once, and you cut twice too." },
			{ "The best sound in the house is a screw that sits." },
		},
		ProductionMate1 = {
			{ "I can hear if a drill is sad." },
			{ "There is always one screw left over. We keep them. The jar is full." },
		},
		ProductionMate2 = {
			{ "Forklift licence, crane licence, Leberkäse licence. In this order." },
			{ "This desk goes to people who need it to work at three in the morning. So it works." },
		},
	},
	npcRoles = {
		ProductionLead = "Production lead",
		ProductionMate1 = "Mechanik",
		ProductionMate2 = "Fertigung",
	},
}
