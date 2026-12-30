--!strict
-- After the six departments: the final exam and the projects for customers. Same shape as an exam, plus who and when.
-- Customers and stories are invented. The rank follows from what is finished, see Departments.rank.
export type Project = {
	id: string,
	name: string,
	customer: string,
	story: { string },
	parts: { string }, -- task ids, one after the other
	level: number, -- of all parts
	fail: number,
	pay: number,
	tier: number, -- 0 final exam, 1 as technician, 2 as project lead
	hazard: string, -- the small print, one funny line
	icon: string,
}

local Projects = {}
Projects.FINAL = "ExamFinal"

local list: { Project } = {
	{
		id = "ExamFinal",
		name = "Lehrabschlussprüfung",
		customer = "Three people behind one table",
		story = {
			"Four years of Lehre in one morning.",
			"A bit of everything: screens, network, laptops and steel.",
			"Martin is there too. He says the refund form is a different topic.",
		},
		parts = { "WallBuilder", "RackRoute", "LaptopPit", "FrameFit" },
		level = 2,
		fail = 12,
		pay = 5000,
		tier = 0,
		hazard = "Pens are provided. One of them works.",
		icon = "certificate",
	},
	{
		id = "ProjectKabel",
		name = "New cables for the old fire station",
		customer = "Kabelsalatingen",
		story = {
			"The town is named after its server room.",
			"Untangle it, route it new, and leave a plan that somebody can read.",
		},
		parts = { "CableRescue", "RackRoute", "PacketGate" },
		level = 2,
		fail = 9,
		pay = 5000,
		tier = 1,
		hazard = "The cat belongs to the mayor.",
		icon = "cable",
	},
	{
		id = "ProjectFunkloch",
		name = "Radio for Bad Funkloch",
		customer = "Bad Funkloch",
		story = {
			"No signal since 1974. People come here for exactly that.",
			"The fire brigade does not. Give them sound, screens and a hotline.",
		},
		parts = { "StationDisplay", "HotPhones", "WallBuilder" },
		level = 2,
		fail = 9,
		pay = 5500,
		tier = 1,
		hazard = "Please call before you arrive. It will not work.",
		icon = "radio",
	},
	{
		id = "ProjectWackel",
		name = "Something is loose",
		customer = "Wackelkontakthausen",
		story = {
			"It works when somebody holds it. Somebody has been holding it since March.",
			"Find the fault from afar, then drive there and make it solid.",
		},
		parts = { "RemoteRescue", "FrameFit", "LiftTest" },
		level = 2,
		fail = 9,
		pay = 6000,
		tier = 1,
		hazard = "Do not touch the table. Do not look at the table.",
		icon = "bolt",
	},
	{
		id = "ProjectNeustart",
		name = "Have you tried it off and on?",
		customer = "Neustartshausen",
		story = {
			"They restart the whole control room twice a day. For safety.",
			"Move their services, cool the room, and hide the button.",
		},
		parts = { "ServerTetris", "CoolServers", "ClearLine" },
		level = 2,
		fail = 9,
		pay = 6500,
		tier = 1,
		hazard = "The big red button is only for decoration now.",
		icon = "power",
	},
	{
		id = "ProjectStadt",
		name = "Musterstadt, part two",
		customer = "Musterstadt",
		story = {
			"The first desk was so good that they want the whole floor.",
			"Panels, frames, a wall of screens and a network. You lead, you also carry.",
		},
		parts = { "PanelCutter", "FrameFit", "WallBuilder", "RackRoute" },
		level = 3,
		fail = 14,
		pay = 13000,
		tier = 2,
		hazard = "The Leitstellenleiter has bought a second coffee machine.",
		icon = "wall",
	},
	{
		id = "ProjectBerg",
		name = "A control room on the mountain",
		customer = "Gipfelfunk",
		story = {
			"2,400 metres, one cable car, lots of wind.",
			"Everything has to work at the first try. The next cabin comes tomorrow.",
		},
		parts = { "LiftTest", "SignalSwitcher", "CoolServers", "RemoteRescue" },
		level = 3,
		fail = 14,
		pay = 15000,
		tier = 2,
		hazard = "Cooling is easy. Coming down is not.",
		icon = "mountain",
	},
	{
		id = "ProjectNacht",
		name = "The night of the big switch",
		customer = "Mondscheinbach",
		story = {
			"Old system off at 2:00, new system on at 2:01.",
			"The whole team is awake. So is the whole coffee.",
		},
		parts = { "ServerTetris", "PacketGate", "HotPhones", "CableRescue" },
		level = 3,
		fail = 14,
		pay = 17000,
		tier = 2,
		hazard = "One minute is exactly 60 seconds. We checked.",
		icon = "moon",
	},
}
Projects.list = list

local byId: { [string]: Project } = {}
for _, project in list do
	byId[project.id] = project
end

function Projects.get(id: any): Project?
	return if type(id) == "string" then byId[id] else nil
end

return Projects
