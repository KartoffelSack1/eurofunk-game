--!strict
-- All player-visible text. Pure data, no Roblox globals.
-- Limits (checked in tests/text.luau, counted in characters): step title 28, step hint 70, dialog line 90.
local Types = require("./Types")

export type StepText = { title: string, hint: string }
export type Lines = { string }
export type NpcId =
	"FrontDesk"
	| "ComSolLead"
	| "Colleague1"
	| "Colleague2"
	| "GoblinHero"
	| "Dispatcher"
	| "Cook8"
	| "Storekeeper"
export type MapPlace = "OldOak" | "Bakery" | "Pond" | "TownHall"

-- Key = attribute `Prompt` of an Interact anchor, the same string as its `Action`.
local prompts: { [string]: string } = {
	["Talk:FrontDesk"] = "Say Servus",
	["Talk:ComSolLead"] = "Talk to the Com-Sol lead",
	DeskFit = "Fit a desk",
	HearFlurfunk = "Listen to the Flurfunk",
	AcceptTrip = "Start the Außendienst",
	BuildDesk = "Build the desk",
	Devices = "Connect the devices",
	TestPhone = "Answer the test call",
	ReturnHome = "Drive home",
	ServerRack = "Patch the server rack",
	LockLaptop = "Lock the laptop",
	TimeClock = "Use the time clock",
	ClockIn = "Clock in",
	ClockOut = "Clock out",
	Locked = "Try the door",
	Projects = "Open the project table",
	Globe = "Open the world map",
	GlobeLocked = "Look at the dark globe",
	Handover = "Hand over the company",
	HandoverLocked = "Look at the old cap",
	["Task:ExamFinal"] = "Take the final exam",
	ExamAgain = "Take the final exam again",
	Snack = "Get a snack",
	["Talk:Cook8"] = "Talk to the cook",
	["Talk:Storekeeper"] = "Ask the storekeeper",
}

local steps: { [Types.StepId]: StepText } = {
	MeetFrontDesk = { title = "First day, best shoes", hint = "Say Servus at the front desk." },
	ClockIn = {
		title = "One beep for the lawyers",
		hint = "Hold your chip to the time clock in the lobby and clock in.",
	},
	GoComSol = { title = "Find Com-Sol", hint = "Follow the marker and talk to the Com-Sol lead." },
	DeskFit = { title = "Make it fit", hint = "Fit a desk at the workbench. Take your time, measure twice." },
	BuyLaptop = { title = "A laptop of your own", hint = "Open your phone and buy the laptop upgrade." },
	HearFlurfunk = {
		title = "Important research",
		hint = "Go to the Kaffeeküche and listen to the Flurfunk.",
	},
	LoadVan = { title = "Außendienst!", hint = "Go to the loading bay and start the trip to Musterstadt." },
	BuildDesk = {
		title = "Build the desk",
		hint = "Place all 7 parts in the right order. Start with the frame.",
	},
	WireRack = {
		title = "Five cables, five ports",
		hint = "Go to the Serverraum and patch every cable into its own port.",
	},
	ConnectDevices = { title = "Plug it in", hint = "Connect the radio and the phone, each to its own port." },
	TestCall = {
		title = "The first call",
		hint = "Answer the test phone, find the place, send the right unit.",
	},
	GoHome = { title = "Feierabend", hint = "Go back to the van and drive home." },
	ClockOut = {
		title = "The most beautiful beep",
		hint = "Clock out at the time clock in the lobby. Slowly. Enjoy it.",
	},
	Done = { title = "A real Lehrling now", hint = "Clock in for a new day: desks, trips, or just coffee." },
}

-- Each NPC has a list of conversations. The first one is for the first meeting.
local dialog: { [NpcId]: { Lines } } = {
	FrontDesk = {
		{
			"Servus! You must be the new Lehrling. Welcome to eurofunk.",
			"We build the Leitstelle: the room where help begins.",
			"Here is your chip. Doors, time clock, everything. Lose it and you live in the lobby.",
			"Now clock in over there. Then go to Com-Sol. Follow the marker, not the coffee.",
		},
		{
			"Lost already? No problem, it is a tradition on day one.",
			"The marker shows the way. It is the only one here who never has a meeting.",
		},
	},
	ComSolLead = {
		{
			"Ah, the new Lehrling! Com-Sol makes sure that people can talk to each other.",
			"With radios and phones, I mean. In the office we are still working on it.",
			"Go to the workbench and fit your first desk. Slow and right beats fast and crooked.",
		},
		{
			"A desk here is not furniture. Somebody will help people from it, day and night.",
			"So we check every screw. And then somebody checks the checker.",
		},
	},
	Colleague1 = {
		{
			"I was in a meeting about shorter meetings.",
			"It ran over, so there is a second one tomorrow.",
		},
		{
			"We compared 56 kinds of seats for the Leitstelle.",
			"I sat on all of them. For science.",
			"Number 31 changed me as a person.",
		},
	},
	Colleague2 = {
		{
			"See the coffee machine? Very expensive. It gets a service more often than my car.",
			"And inside? The cheapest beans from Spar.",
			"It grinds them with great care. You can taste the care, and then the beans.",
		},
		{
			"Our developers are paid in semicolons.",
			"One of them moved to a language without semicolons.",
			"We do not talk about it. He is very happy and very poor.",
		},
	},
	GoblinHero = {
		{
			"You see a goblin. Good eyes. I am the legend of IT-Sol.",
			"A server once refused to start. I looked at it. It apologised.",
			"My secret? I read the manual. Tell nobody.",
		},
		{
			"In the old songs, a hero has a sword. I have a label printer.",
			"Label every cable, young Lehrling, and songs will come.",
		},
	},
	Dispatcher = {
		{
			"Welcome to Musterstadt! It is very flat here. You can see tomorrow's visitors today.",
			"Our old desk has retired. Please build the new one over there.",
			"Then patch the rack in the Serverraum next door. The cables are labelled, I checked.",
			"When everything is plugged in, we make a test call together.",
		},
		{
			"Listen first, then find the place, then send help. Always in that order.",
			"And stay calm. Calm is the best tool in this room.",
		},
	},
	Cook8 = {
		{
			"Mahlzeit! One snack at a time. A second one only makes you sleepy.",
			"The Leberkässemmel makes your work worth more. Nobody knows why. We do not ask.",
			"Eat before the hard tasks, not before the easy ones. That is my whole diploma.",
		},
		{
			"Somebody ordered the salad yesterday. We rang a small bell.",
			"The Kaspressknödel forgives one mistake. My mother forgives none.",
			"And the cake? It comes when it wants. Every fifth day, mostly.",
		},
		{
			"The soup of the day is the soup of yesterday, with more experience.",
			"Double XP hides in the Strudel. It is probably the raisins.",
			"You have some mustard there. No, there. Perfect, now it is gone.",
		},
	},
	-- The second line is replaced by a real hint while something is missing.
	Storekeeper = {
		{
			"Servus. Everything here has a place. Outside of this room, nothing has a place.",
			"People lose things in the whole house. Thirty-two things. I have a list.",
			"Bring them back and everybody works better. Me too, but slower.",
		},
		{
			"You need a screw? Which one? We have eleven thousand. They all have names.",
			"I hear small things jingle when it is quiet. Follow the glitter.",
			"And please close the drawer. Not that hard. Now it is open again.",
		},
		{
			"A shelf is a promise. I say that every inventory day. Nobody claps.",
			"If it turns and glitters, it is ours. If it runs away, it is not.",
			"The shelf for the finds is in your phone. Mine is full.",
		},
	},
}

-- Name tags of people without a department
local roles: { [string]: string } = {
	Cook8 = "Cook of EF8",
	Storekeeper = "Storekeeper",
}
local storekeeper: { [string]: string } = {
	near = "I heard something jingle: %s, close to %s.",
	floor = "I heard something jingle: %s. Look at the shelves and in the corners.",
	nothing = "You found all 32! My list is empty. I feel strange. Is this a holiday?",
}

-- Used instead of `dialog` when the step is Done.
local dialogDone: { [NpcId]: { Lines } } = {
	FrontDesk = {
		{
			"There you are! Musterstadt called. Only nice things, I checked twice.",
			"You may now walk past me with a coffee and look busy.",
		},
		{
			"Servus! Back from the flat country? Our mountains missed you.",
			"The van is ready when you are.",
		},
	},
	ComSolLead = {
		{
			"The desk stands, the phone rings, the cat is home. Good work.",
			"In Austria, 'not bad' is the highest praise. So: not bad.",
			"The workbench and the van are free if you want more.",
		},
		{
			"You came as a Lehrling and you came back with all the tools.",
			"That is rarer than you think. Ready for another round?",
		},
	},
}

-- Rumours. The first 6 are real gameplay tips and must stay true to docs/CONTRACT.md.
local flurfunk: { string } = {
	"They say Schnitzel the cat has a favourite tree in Musterstadt. The Old Oak. Always the Old Oak.",
	"Somebody put the backbone in before the rack. We still talk about it. Rack first, then backbone!",
	"The light bar goes on last. Like the star on a Christmas tree, only with a data sheet.",
	"Cat in a tree? Send the fire brigade. The police only asked the cat for its papers.",
	"A better laptop means more money for every desk you fit. The laptop told me itself.",
	"One small mistake on a trip and you can still get three stars. Two mistakes, and it is two stars.",
	"The cables in the Serverraum are labelled. Read the label, find the same port, done.",
	"The meeting about shorter meetings is now a series. Season two starts on Monday.",
	"The coffee machine can do 40 drinks. With the cheapest Spar beans, all of them taste like Tuesday.",
	"The coffee machine has a service contract. The beans have a Spar discount sticker.",
	"The developers got a bonus: two semicolons each, and a bracket at Christmas.",
	"A developer fixed one bug yesterday. The three new ones are called features.",
	"The goblin of IT-Sol touched a broken printer. It now prints things before you send them.",
	"IT-Sol wanted to build a statue of the goblin. He said no. Statues have no network port.",
	"56 kinds of seats, and in the Kaffeeküche everybody stands.",
	"We are on eurofunk-Straße. Number 8. Turn the 8 on its side and the Flurfunk never ends.",
	"Why is there an 8 but no 7? Nobody knows. Somebody innovated it away.",
	"Say 'innovate' three times in the lift and a project plan appears.",
	"The Lehrling before you found the good biscuits. He never told us where. A true professional.",
	"The Flurfunk is faster than our network. IT Core is looking into it.",
	"Außendienst rule number one: the tool you need is in the other van.",
	"Somebody said 'Leberkäse' very quietly in the Lager. Eleven people came.",
	"The Leberkässemmel is the only project here that is always finished before the deadline.",
	"An unlocked laptop was found at 9:02. At 9:15 there was Leberkäse for everybody. Good system.",
	"Some people lock the laptop even to stand up and stretch. They have paid for one Jause too many.",
	"Ask about our benefits and you get a brochure. Ask what people use and they show you a gym bag.",
	"The refund form for the Berufsschule has moved to a new pile. The old pile gave it a farewell party.",
	"In the evening every door wants to see your chip. By day they only pretend not to care.",
	"The goblin has no chip. He looks at the reader until it goes green.",
	"Somebody clocked in and went straight to the Jause. The time clock saw it. The time clock says nothing.",
}

local signs = {
	rooms = {
		FrontDesk = "Empfang",
		ComSol = "Com-Sol",
		ITSol = "IT-Sol",
		MSol = "M-Sol",
		ITCore = "IT Core",
		FirstLevel = "First Level Support",
		Mechanics = "Mechanik",
		Production = "Fertigung",
		CoffeeKitchen = "Kaffeeküche",
		Canteen = "Biastra",
		MeetingRoom = "Besprechungsraum",
		ServerRoom = "Serverraum",
		Storage = "Lager",
		LoadingBay = "Laderampe",
		Stairs = "Stiegenhaus",
		Toilet = "WC",
		ControlRoom = "Leitstelle Musterstadt",
	} :: { [string]: string },
	posters = {
		"innovate. (After coffee.)",
		"eurofunk-Straße 8. The 8 is standing up. So can you.",
		"Meeting about shorter meetings: today, 9:00 to 17:00",
		"56 kinds of seats. One of them is yours.",
		"Flurfunk: always on air, never on paper.",
		"Label your cables. The goblin sees everything.",
		"Premium machine. Spar beans. Please lower your expectations.",
		"Lost a semicolon? Please return it to the developers.",
	} :: { string },
}

local lockedDoors: { string } = {
	"Locked. Behind this door is another door. Also locked.",
	"Locked. The key is in the other jacket.",
	"Locked. The meeting about shorter meetings is still running.",
	"Locked. Seat number 57 is being tested in secret.",
	"Locked. The goblin is talking to a server. Please do not disturb.",
	"Locked. The good coffee is probably in here.",
	"Locked. Your badge says Lehrling. The door says maybe next year.",
	"Locked. A developer is counting semicolons and must not lose his place.",
	"Locked. The sign says pull. You pushed. It is still locked.",
	"Locked. The door is on its lunch break. Mahlzeit!",
}

-- The chip at the doors. Invented rules, not those of a real building.
local chip = {
	received = "Your chip! Small, grey, and from today the most important thing you own.",
	-- no chip yet
	missing = {
		"The door wants a chip. You have a nice smile. That is not a chip.",
		"No chip, no door. The front desk has one with your name on it.",
	} :: Lines,
	-- a department that is not yours
	unknown = {
		"Your chip does not know this door yet. Give them time.",
		"Your chip does not know this door yet. The door has heard about you, though.",
		"Your chip does not know this door yet. Wrong Abteilung, right attitude.",
		"Your chip does not know this door yet. It blinked red, but in a friendly way.",
	} :: Lines,
	evening = {
		"It is evening. From now on the inside doors want your chip too.",
		"After 17:00 every door asks who you are. A deep question for a door.",
		"Beep. In the evening the doors are strict and the corridors are quiet.",
	} :: Lines,
}

-- Shown at the time clock.
local clock = {
	clockIn = {
		"Beep. From this second on, even your yawning is working time.",
		"Clocked in. The first coffee is now officially a project.",
		"Good morning! The time clock is the only one here who is always awake.",
		"Clocked in at 8:00 sharp. The clock is impressed. It has seen things.",
	} :: Lines,
	clockOut = {
		"Beep. Feierabend! The nicest sound this building can make.",
		"Clocked out. Whatever breaks now belongs to tomorrow.",
		"Clocked out. Walk to the exit slowly, or somebody asks you one quick question.",
	} :: Lines,
	-- clocking out in the evening
	overtime = {
		"Overtime! You are paid in respect, and the respect is paid next month.",
		"Still here? The cleaning robot already thought you were furniture.",
		"Überstunden! The time clock wrote it down. In pencil.",
	} :: Lines,
	-- clocking out right after clocking in
	tooEarly = {
		"You came one beep ago. Do something first, even a coffee counts.",
		"The time clock laughs quietly. Try again after some work.",
	} :: Lines,
	signIn = "Hold your chip here",
	signOut = "Servus, until tomorrow",
}

local call = {
	caller = "Grandma Trudi",
	cat = "Schnitzel",
	-- Shown after AnswerCall. Together they lead to OldOak and Fire.
	lines = {
		"Hello? This is Trudi. My cat Schnitzel is stuck in a tree!",
		"It is the big Old Oak. He went up like a hero and now he is a leaf.",
		"He is fine, only very proud. Please bring somebody with a ladder!",
	} :: Lines,
	askPlace = "Where is Schnitzel? Find the place on the map.",
	askUnit = "Who has a long ladder? Send the right unit.",
	places = {
		OldOak = "Old Oak",
		Bakery = "Bakery",
		Pond = "Pond",
		TownHall = "Town Hall",
	} :: { [MapPlace]: string },
	wrongPlace = {
		Bakery = "No cat here, only pretzels. Trudi said something about a tree.",
		Pond = "Two ducks, no cat. Schnitzel does not like water.",
		TownHall = "The Town Hall has a form for cats, but no cat.",
	} :: { [MapPlace]: string },
	units = {
		Fire = "Fire brigade",
		Ambulance = "Ambulance",
		Police = "Police",
	} :: { [Types.UnitId]: string },
	wrongUnit = {
		Ambulance = "Schnitzel is not hurt, only stubborn. Who has a ladder?",
		Police = "Climbing a tree is not a crime. Who has a ladder?",
	} :: { [Types.UnitId]: string },
	success = {
		"The ladder is up, the cat is down. Schnitzel acts as if it was his plan.",
		"Trudi says thank you. There will be cake.",
	} :: Lines,
}

local cutscene: Lines = {
	"Goodbye, Alps. Be good.",
	"The mountains get smaller. The Lehrling gets hungry.",
	"Germany. Somebody has ironed the landscape.",
	"Musterstadt. The highest point is the kerb.",
}

local partHints: { [Types.PartId]: string } = {
	Frame = "The steel legs of the desk. Everything else stands on it.",
	RackBody = "The cabinet for the computers. It sits inside the frame.",
	Backbone = "The spine of the desk. It carries power and data to everything.",
	Top = "The table top. Strong enough for elbows and night shifts.",
	Touchscreen = "The control panel. One finger for radio and phone.",
	Monitors = "The big screens. Map, calls and units side by side.",
	LightBar = "The light on top. It shows from far away if the desk is busy.",
}

-- The five cables of the server rack. The name is also on the label of the cable.
local cables: { [Types.CableId]: { name: string, hint: string } } = {
	Uplink = { name = "Uplink", hint = "The way out into the world. Without it, we only talk to ourselves." },
	Desk = { name = "Desk", hint = "Goes to the new desk. It is waiting and tries not to look nervous." },
	Radio = { name = "Radio", hint = "Brings the Funk into eurofunk. The euro comes later." },
	Phone = { name = "Phone", hint = "For the calls. Trudi has the number and she will use it." },
	VideoWall = { name = "Video wall", hint = "The big picture. Please do not use it for football. Again." },
}

-- You left the laptop unlocked and pay a round of Leberkäsjause.
local jause: Lines = {
	"Laptop open, nobody there. House rule: you pay a round of Leberkäsjause!",
	"Somebody wrote 'Leberkäse for all, I pay' from your laptop. Everybody said yes at once.",
	"The whole floor thanks you. Sweet mustard or hot? That is the only open question.",
	"Expensive for you, a public holiday for everybody else. Mahlzeit!",
}

local laptopLocked: Lines = {
	"Locked. Somewhere a colleague puts the mustard back in the fridge.",
	"Laptop locked. IT-Sol is proud, the Leberkäse is a little sad.",
	"Locked. Your money stays in your pocket, and the Jause waits for the next victim.",
}

-- The refund form for Berufsschule costs. The joke is always the form, and it never gets approved.
local refundForm = {
	title = "Refund form: Berufsschule costs",
	contact = "Form: Martin, Lehrlingschef",
	statuses = {
		"In review since 1969.",
		"Almost approved. Please hand in the form for handing in the form.",
		"Page 2 is missing. The form has only one page.",
		"Returned: signed in blue. This week, blue is black.",
		"The form is on holiday. Its replacement is also a form.",
		"Lost and found again. It is now at the front of the wrong queue.",
	} :: Lines,
}

local benefits = {
	posters = {
		"Free parking! Kings had horses. You have space 14.",
		"Fruit basket! One apple. Legends say there was a banana.",
		"Flexible hours! Bend time itself, from 7:00 to 9:00.",
		"Free water! From the Alps, through a pipe, to YOU.",
		"Team events! Bowling so good, people cried. Mostly the pins.",
	} :: Lines,
	truth = "The only benefit everybody really uses: the free gym.",
}

-- Index = stars, 1 to 3.
local results: { [string]: { StepText } } = {
	DeskFit = {
		{ title = "It stands!", hint = "If you do not lean on it. Try again, everybody starts here." },
		{ title = "Solid work", hint = "One or two small gaps. We call them ventilation." },
		{ title = "Perfect fit", hint = "Not a single mistake. The spirit level is in love." },
	},
	Trip = {
		{ title = "Schnitzel is safe", hint = "The desk took the scenic route, but it works." },
		{ title = "Good trip", hint = "Musterstadt is happy and most screws were needed." },
		{ title = "Legendary Außendienst", hint = "Even the goblin nodded. He never nods." },
	},
}

-- Things in the big office that wait for the CEO.
local topFloor = {
	Globe = "This globe lights up for the CEO. Today it only shows where the dust is.",
	Handover = "Somebody wore this cap on the first day here. It waits for the next one.",
}

return {
	topFloor = topFloor,
	prompts = prompts,
	steps = steps,
	dialog = dialog,
	dialogDone = dialogDone,
	roles = roles,
	storekeeper = storekeeper,
	flurfunk = flurfunk,
	signs = signs,
	lockedDoors = lockedDoors,
	chip = chip,
	clock = clock,
	call = call,
	cutscene = cutscene,
	partHints = partHints,
	cables = cables,
	jause = jause,
	laptopLocked = laptopLocked,
	refundForm = refundForm,
	benefits = benefits,
	results = results,
}
