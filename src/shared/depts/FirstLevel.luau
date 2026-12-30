--!strict
-- First Level Support: the people who pick up the phone first. All callers and stories are invented.
return {
	id = "FirstLevel",
	name = "First Level Support",
	place = "EF1First",
	lead = "FirstLevelLead",
	leadName = "Support lead",
	goal = "The support lead waits on the first floor of EF1. Follow the ringing.",
	tasks = {
		{
			id = "HotPhones",
			name = "Hot Phones",
			short = "Bring every caller to the desk that can help.",
			how = {
				"Read what the caller says, then drag them to the right desk.",
				"The redder they are, the longer they wait. Red ones first.",
				"Something is frozen? The big lever turns it off and on again.",
			},
			keys = { { "Mouse", "Drag a caller" }, { "M", "Hold music, if there is any" } },
			levels = { "Quiet morning", "All lines busy", "Monday" },
			pay = 180,
			minutes = 45,
			minSeconds = 10,
			three = 1,
			two = 4,
		},
		{
			id = "ClearLine",
			name = "Clear the Line",
			short = "Tune the line until you can hear the caller.",
			how = {
				"The yellow wave is yours, the other one is the caller.",
				"Turn the knobs until both lie on top of each other.",
				"It fits? Stay there and listen, or lock it in.",
			},
			keys = {
				{ "Mouse", "Turn a knob, wheel for fine work" },
				{ "A D", "Turn it slowly" },
				{ "1-3", "Pick a knob" },
				{ "Space", "Lock" },
			},
			levels = { "Bad line", "Caller on the move", "Two voices" },
			pay = 180,
			minutes = 45,
			minSeconds = 8,
			three = 1,
			two = 4,
		},
		{
			id = "RemoteRescue",
			name = "Remote Rescue",
			short = "Run through the cables and wake up what sleeps.",
			how = {
				"You are the small light. Steer it to the red devices.",
				"Stay out of the way of the data traffic.",
				"At the device, press E at the right moment.",
			},
			keys = { { "W A S D", "Steer, or hold the mouse" }, { "E", "Repair" } },
			levels = { "One device", "Rush hour in the cable", "Weak connection" },
			pay = 180,
			minutes = 45,
			minSeconds = 8,
			three = 1,
			two = 4,
		},
	},
	exam = {
		id = "ExamFirstLevel",
		name = "Monday Morning",
		story = {
			"It is Monday, one minute past seven. Every phone rings.",
			"Sort the callers, clear the lines, save the devices.",
			"Somebody made coffee. You will not get to drink it.",
		},
		parts = { "HotPhones", "ClearLine", "RemoteRescue" },
		fail = 9,
		pay = 1300,
	},
	tool = {
		name = "Golden Headset",
		info = "The bonus for clocking out is twice as big. All tasks pay +10%.",
	},
	dialog = {
		FirstLevelLead = {
			{
				"Servus! You hear that ringing? That is our music.",
				"First Level means: first voice, first help, first coffee gone cold.",
				"Sort the callers, clear the bad lines, and rescue what is broken far away.",
				"With 5 stars you may take the red phone on a Monday morning.",
			},
			{ "Rule one: stay friendly. Rule two: ask if it is plugged in." },
			{ "Nobody calls to say that everything works. I would frame that call." },
		},
		FirstLevelMate1 = {
			{ "Turning it off and on again is not a joke. It is a method." },
			{ "I closed 40 tickets today. 39 were the same printer." },
		},
		FirstLevelMate2 = {
			{ "My tea has the right temperature exactly once a day. Then the phone rings." },
			{ "I have been here so long, I know the hold music by heart. Both notes." },
		},
	},
	npcRoles = {
		FirstLevelLead = "Support lead",
		FirstLevelMate1 = "Support colleague",
		FirstLevelMate2 = "Support veteran",
	},
}
