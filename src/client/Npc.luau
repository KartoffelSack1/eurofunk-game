--!strict
-- Builds the people (and one goblin) from rounded parts at the NPC markers, plus a few background
-- colleagues on every floor. Nobody here is a real person: the name tag shows only the role.
-- Every body hangs on one anchored root; ten joints move it. All angles are radians:
-- arms and legs +X = forward, elbows +X = bend up, knees -X = bend back, head +X = look up, +Y = to its left.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Departments = require(Shared:WaitForChild("Departments"))
local Places = require(Shared:WaitForChild("Places"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

local Npc = {}

-- Also used as the title of the dialog box.
Npc.roles = {
	FrontDesk = "Front desk",
	ComSolLead = "Com-Sol lead",
	Colleague1 = "Colleague",
	Colleague2 = "Colleague",
	GoblinHero = "Legend of IT-Sol",
	Dispatcher = "Dispatcher",
	Cook8 = "Cook of EF8",
	Storekeeper = "Storekeeper",
} :: { [string]: string }

-- The leads bring their role along with their department, the two mates get the short name of the team.
for _, dept in Departments.list do
	for id, role in dept.npcRoles or {} do
		Npc.roles[id] = role
	end
	for number = 1, 2 do
		local id = dept.id .. "Mate" .. number
		Npc.roles[id] = Npc.roles[id] or `{(string.gsub(dept.leadName, " lead$", ""))} team`
	end
end

local JACKET_TEXT = "eurofunk"
local METRE = 3.571
local FACE_DISTANCE = 16 -- studs: looks at the player
local MOVE_DISTANCE = 90 -- studs: farther away nobody moves
local SMOOTH_DISTANCE = 45 -- studs: closer than this every frame counts
local FAR_STEP = 1 / 15
local HEAD_TURN, HEAD_NOD = 1.1, 0.45 -- how far a head can go without the body
local WALK_SPEED = 4 -- studs per second
local WALK_PAUSE = 3 -- seconds at the end of a way
local POLITE = 5 -- studs: a walker waits for the player
local HIPS = 2.75 -- height of the root when standing
local SEAT = 1.98 -- height of the root on an office chair

local hex = Color3.fromHex
local RED, DARK, STEEL, WHITE = hex("#E4003B"), hex("#1A1D21"), hex("#A9AFB7"), hex("#F4F5F7")
local SOFTSHELL, ZIP = hex("#363D47"), hex("#7D858F")
local RUNE, GOLD = hex("#5CF2E3"), hex("#E8B23A")
local LEATHER, LEATHER_DARK = hex("#6B4A2B"), hex("#3A2516")

local SIDES: { [string]: number } = { L = -1, R = 1 }

type Look = {
	skin: Color3,
	hair: Color3?,
	hairStyle: string?, -- short | bun | long | ponytail | curly | curls (long) | spiky | pixie | braid | bald
	beard: boolean?,
	glasses: boolean?,
	shirt: Color3,
	under: Color3?, -- shirt under the jacket
	trousers: Color3,
	headset: boolean?,
	staff: boolean?, -- wears the work jacket
	prop: string?, -- cup | can | tablet | tester | laptop | labeler | tape | calendar | calculator | ladle
	radio: boolean?,
	goblin: boolean?,
	crown: boolean?, -- the goblin on his own floor: crown, royal cape, rune stones around him
	hood: boolean?,
	vest: Color3?,
	tea: boolean?,
	scale: number?,
	neckset: boolean?, -- the headset hangs around the neck
	cap: Color3?,
	gloves: Color3?,
	scarf: Color3?,
	beanie: Color3?, -- warm hat with a bobble
	helmet: Color3?, -- safety helmet
	overall: Color3?, -- bib and straps over the shirt
	apron: Color3?,
	goggles: boolean?, -- safety glasses pushed up into the hair
	muffs: Color3?, -- ear defenders
	screwdriver: boolean?, -- behind the ear
	dress: boolean?, -- in the colour of the shirt, down to the knees
	chain: boolean?, -- glasses hang on a chain
	braces: Color3?,
	bow: Color3?, -- bow tie
	chef: boolean?, -- white hat and apron with the red mark
	kitchen: Color3?, -- cloth apron with a big pocket and a headscarf of the same colour
	rims: Color3?, -- big round glasses of this colour
	moustache: boolean?, -- without a beard
	pencil: boolean?, -- behind the ear
	keys: boolean?, -- a big ring of keys on the belt
}
local LOOKS: { [string]: Look } = {
	FrontDesk = {
		skin = hex("#9A6544"),
		hair = hex("#241915"),
		hairStyle = "bun",
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#23272E"),
		staff = true,
		prop = "tablet",
		scale = 0.97,
	},
	ComSolLead = {
		skin = hex("#EFC3A0"),
		hair = hex("#8C9097"),
		hairStyle = "short",
		beard = true,
		glasses = true,
		shirt = SOFTSHELL,
		under = hex("#C9D3DD"),
		trousers = hex("#34425C"),
		headset = true,
		staff = true,
		radio = true,
		scale = 1.03,
	},
	Colleague1 = {
		skin = hex("#E0AE80"),
		hair = hex("#5A3420"),
		hairStyle = "long",
		shirt = SOFTSHELL,
		under = RED,
		trousers = hex("#4A515C"),
		staff = true,
		prop = "cup",
		scale = 0.96,
	},
	Colleague2 = {
		skin = hex("#6B4632"),
		hair = hex("#17120F"),
		hairStyle = "curly",
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#34425C"),
		staff = true,
		prop = "cup",
		scale = 1.02,
	},
	Dispatcher = {
		skin = hex("#F4D3B8"),
		hair = hex("#B4612A"),
		hairStyle = "ponytail",
		shirt = hex("#2B5F92"),
		under = WHITE,
		trousers = DARK,
		headset = true,
		radio = true,
	},
	GoblinHero = {
		skin = hex("#6BB544"),
		hair = hex("#2B2230"),
		shirt = LEATHER,
		trousers = hex("#43463A"),
		goblin = true,
		scale = 0.8,
	},
	MSolLead = {
		skin = hex("#EDBE9B"),
		hair = hex("#9A9DA3"),
		hairStyle = "short",
		glasses = true,
		shirt = SOFTSHELL,
		under = hex("#2B2F36"),
		trousers = hex("#2B3038"),
		staff = true,
		prop = "tablet",
		scale = 1.04,
	},
	MSolMate1 = {
		skin = hex("#D9A277"),
		hair = hex("#2A1A14"),
		hairStyle = "curls",
		shirt = RED,
		under = WHITE,
		trousers = hex("#34425C"),
		neckset = true,
		scale = 0.96,
	},
	MSolMate2 = {
		skin = hex("#F0C6A4"),
		hair = hex("#7A4B28"),
		hairStyle = "bald", -- the ring that is left under the cap
		shirt = SOFTSHELL,
		under = hex("#C9D3DD"),
		trousers = hex("#3E4338"),
		staff = true,
		cap = hex("#23272E"),
		gloves = hex("#F2C230"),
		radio = true,
		scale = 1.01,
	},
	ITSolLead = {
		skin = hex("#6BB544"),
		hair = hex("#2B2230"),
		shirt = LEATHER,
		trousers = hex("#43463A"),
		goblin = true,
		crown = true,
		scale = 0.88,
	},
	ITSolMate1 = {
		skin = hex("#F2CDB0"),
		hair = hex("#E2BE72"),
		hairStyle = "bun",
		shirt = hex("#2C7A78"),
		under = WHITE,
		trousers = hex("#2B3038"),
		neckset = true,
		prop = "tester",
		scale = 0.96,
	},
	ITSolMate2 = {
		skin = hex("#5E3D2B"),
		hair = hex("#17120F"),
		hairStyle = "curly",
		shirt = hex("#2F6FB3"),
		under = WHITE,
		trousers = hex("#3C424B"),
		prop = "laptop",
		scale = 1.03,
	},
	FirstLevelLead = {
		skin = hex("#F0C9AC"),
		hair = hex("#B5402A"),
		hairStyle = "pixie",
		shirt = hex("#3F8F6B"),
		under = WHITE,
		trousers = hex("#2B3038"),
		headset = true,
		scale = 0.97,
	},
	FirstLevelMate1 = {
		skin = hex("#E2B189"),
		hair = hex("#4A2F1E"),
		hairStyle = "spiky",
		glasses = true,
		shirt = hex("#5A55A8"),
		trousers = hex("#34425C"),
		hood = true,
		prop = "can",
		scale = 1.01,
	},
	FirstLevelMate2 = {
		skin = hex("#EBC3A2"),
		hair = hex("#A5A8AD"),
		hairStyle = "short",
		beard = true,
		shirt = hex("#DDE3EA"),
		under = WHITE,
		trousers = hex("#3E4338"),
		vest = hex("#6B4F3A"),
		prop = "cup",
		tea = true,
		scale = 1,
	},
	ITCoreLead = {
		skin = hex("#E3B48C"),
		hair = hex("#17130F"),
		hairStyle = "bun",
		beard = true,
		shirt = hex("#EE7A24"),
		trousers = hex("#2B3038"),
		hood = true,
		screwdriver = true,
		scale = 1.03,
	},
	ITCoreMate1 = {
		skin = hex("#F2CDB0"),
		hair = hex("#EF6FA6"),
		hairStyle = "pixie",
		glasses = true,
		shirt = hex("#2F4B57"),
		under = hex("#FFC531"),
		trousers = hex("#4A515C"),
		prop = "labeler",
		scale = 0.95,
	},
	ITCoreMate2 = {
		skin = hex("#7A4E36"),
		hair = hex("#1A1412"),
		hairStyle = "bald",
		beard = true,
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#34425C"),
		staff = true,
		scarf = hex("#F0832B"),
		beanie = hex("#2C7FA8"),
		gloves = hex("#4A515C"),
		prop = "cup",
		tea = true,
		scale = 1.02,
	},
	ProductionLead = {
		skin = hex("#EBC09A"),
		hair = hex("#A5A8AD"),
		hairStyle = "braid",
		shirt = hex("#DDE3EA"),
		under = WHITE,
		trousers = hex("#22406B"),
		overall = hex("#22406B"),
		goggles = true,
		scale = 1.02,
	},
	ProductionMate1 = {
		skin = hex("#D9A277"),
		hair = hex("#6E3B20"),
		hairStyle = "short",
		beard = true,
		shirt = hex("#8C3B33"),
		under = hex("#2B2F36"),
		trousers = hex("#3E4338"),
		apron = hex("#7A5233"),
		muffs = hex("#F2C230"),
		gloves = hex("#C9A26B"),
		scale = 1.07,
	},
	ProductionMate2 = {
		skin = hex("#F0C6A4"),
		hair = hex("#7A4B28"),
		hairStyle = "ponytail",
		shirt = hex("#2F6FB3"),
		under = WHITE,
		trousers = hex("#3C424B"),
		helmet = hex("#F7C51E"),
		prop = "tape",
		scale = 0.97,
	},
	BoardLead = {
		skin = hex("#EFC9AC"),
		hair = hex("#CDD2D8"),
		hairStyle = "pixie",
		shirt = hex("#1F5C46"),
		trousers = hex("#3A3436"),
		dress = true,
		chain = true,
		prop = "calendar",
		scale = 0.97,
	},
	BoardMate1 = {
		skin = hex("#E3B48C"),
		hair = hex("#5A3420"),
		hairStyle = "short",
		glasses = true,
		shirt = hex("#EAF0F6"),
		under = WHITE,
		trousers = hex("#34425C"),
		braces = RED,
		bow = RED,
		prop = "calculator",
		scale = 1.02,
	},
	BoardMate2 = {
		skin = hex("#D9A277"),
		hair = hex("#2A1B15"),
		hairStyle = "bald",
		shirt = hex("#F1F2F4"),
		under = RED,
		trousers = hex("#59646B"),
		chef = true,
		prop = "ladle",
		scale = 1.06,
	},
	-- background colleagues, without a name tag
	Desk1 = {
		skin = hex("#F0C8A8"),
		hair = hex("#D8AE62"),
		hairStyle = "bun",
		shirt = hex("#5E7F73"),
		under = WHITE,
		trousers = hex("#2B3038"),
	},
	Desk2 = {
		skin = hex("#C98E63"),
		hair = hex("#1D1816"),
		hairStyle = "spiky",
		beard = true,
		shirt = SOFTSHELL,
		under = hex("#8FA6BF"),
		trousers = hex("#34425C"),
		staff = true,
		headset = true,
	},
	Desk3 = {
		skin = hex("#8A5A3C"),
		hair = hex("#20160F"),
		hairStyle = "ponytail",
		glasses = true,
		shirt = hex("#8C3B4A"),
		under = WHITE,
		trousers = hex("#3C424B"),
	},
	Walk1 = {
		skin = hex("#EBC09A"),
		hair = hex("#6E4A2C"),
		hairStyle = "short",
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#4A515C"),
		staff = true,
		prop = "cup",
		scale = 1.04,
	},
	Walk2 = {
		skin = hex("#F2D0B4"),
		hair = hex("#A23B22"),
		hairStyle = "long",
		shirt = SOFTSHELL,
		under = hex("#E9D9A8"),
		trousers = hex("#23272E"),
		staff = true,
		prop = "tablet",
		scale = 0.95,
	},
	Walk3 = {
		skin = hex("#D9A67C"),
		hair = hex("#55585E"),
		hairStyle = "bald",
		beard = true,
		shirt = SOFTSHELL,
		under = RED,
		trousers = hex("#3E4338"),
		staff = true,
		radio = true,
	},
	Desk4 = {
		skin = hex("#8F5F41"),
		hair = hex("#1A1412"),
		hairStyle = "bun",
		shirt = hex("#2E5E7E"),
		under = WHITE,
		trousers = hex("#2B3038"),
		headset = true,
	},
	Desk5 = {
		skin = hex("#F1CBAB"),
		hair = hex("#B4763A"),
		hairStyle = "short",
		beard = true,
		shirt = SOFTSHELL,
		under = RED,
		trousers = hex("#34425C"),
		staff = true,
		headset = true,
	},
	Desk6 = {
		skin = hex("#E3B48C"),
		hair = hex("#3A2A20"),
		hairStyle = "long",
		glasses = true,
		shirt = hex("#4F6B5C"),
		under = WHITE,
		trousers = hex("#3C424B"),
	},
	Walk4 = {
		skin = hex("#6E4934"),
		hair = hex("#17120F"),
		hairStyle = "ponytail",
		shirt = hex("#C9792F"),
		under = WHITE,
		trousers = hex("#2B3038"),
		prop = "cup",
		scale = 0.97,
	},
	Walk5 = {
		skin = hex("#EFC6A6"),
		hair = hex("#C9A25A"),
		hairStyle = "spiky",
		shirt = SOFTSHELL,
		under = hex("#8FA6BF"),
		trousers = hex("#4A515C"),
		staff = true,
		prop = "tablet",
		scale = 1.03,
	},
	Desk7 = {
		skin = hex("#7A4E36"),
		hair = hex("#1A1412"),
		hairStyle = "short",
		shirt = hex("#5B6E8C"),
		under = WHITE,
		trousers = hex("#2B3038"),
		headset = true,
		beard = true,
	},
	Desk8 = {
		skin = hex("#F2CFB2"),
		hair = hex("#8A4B2A"),
		hairStyle = "ponytail",
		shirt = hex("#E0A13C"),
		under = WHITE,
		trousers = hex("#2B3038"),
		headset = true,
	},
	Desk9 = {
		skin = hex("#C68B60"),
		hair = hex("#1D1816"),
		hairStyle = "short",
		shirt = hex("#3F7FA8"),
		under = WHITE,
		trousers = hex("#2B3038"),
		headset = true,
		glasses = true,
	},
	Desk10 = {
		skin = hex("#6A4532"),
		hair = hex("#17120F"),
		hairStyle = "bun",
		shirt = hex("#C4574A"),
		under = WHITE,
		trousers = hex("#2B3038"),
		headset = true,
	},
	Desk11 = {
		skin = hex("#EEC4A2"),
		hair = hex("#C9A25A"),
		hairStyle = "long",
		shirt = hex("#6E9B5A"),
		under = WHITE,
		trousers = hex("#2B3038"),
		headset = true,
		glasses = true,
	},
	Desk12 = {
		skin = hex("#E0AE84"),
		hair = hex("#5B5E64"),
		hairStyle = "bald",
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#2B3038"),
		headset = true,
		beard = true,
		staff = true,
	},
	Desk13 = {
		skin = hex("#F0C8A8"),
		hair = hex("#33241A"),
		hairStyle = "curls",
		shirt = hex("#8A6BB0"),
		under = WHITE,
		trousers = hex("#2B3038"),
		headset = true,
	},
	Desk21 = {
		skin = hex("#F0C8A8"),
		hair = hex("#8A4B2A"),
		hairStyle = "curly",
		glasses = true,
		shirt = hex("#4A515C"),
		trousers = hex("#2B3038"),
		hood = true,
		headset = true,
	},
	Desk22 = {
		skin = hex("#8F5F41"),
		hair = hex("#1A1412"),
		hairStyle = "long",
		shirt = hex("#D98A2B"),
		under = WHITE,
		trousers = hex("#34425C"),
	},
	Desk23 = {
		skin = hex("#E2B189"),
		hair = hex("#55585E"),
		hairStyle = "bald",
		beard = true,
		shirt = hex("#3F6F5E"),
		trousers = hex("#2B3038"),
		hood = true,
		headset = true,
	},
	Desk24 = {
		skin = hex("#F2CFB2"),
		hair = hex("#D8AE62"),
		hairStyle = "ponytail",
		glasses = true,
		shirt = hex("#6B5AA0"),
		under = WHITE,
		trousers = hex("#3C424B"),
		neckset = true,
	},
	Desk31 = {
		skin = hex("#C98E63"),
		hair = hex("#1D1816"),
		hairStyle = "short",
		beard = true,
		shirt = SOFTSHELL,
		under = hex("#8FA6BF"),
		trousers = hex("#34425C"),
		staff = true,
	},
	Desk32 = {
		skin = hex("#F1CBAB"),
		hair = hex("#8C9097"),
		hairStyle = "bun",
		glasses = true,
		shirt = hex("#2C5C93"),
		under = WHITE,
		trousers = hex("#2B3038"),
	},
	Desk41 = {
		skin = hex("#E3B48C"),
		hair = hex("#3A2A20"),
		hairStyle = "short",
		shirt = SOFTSHELL,
		under = RED,
		trousers = hex("#34425C"),
		staff = true,
	},
	Desk42 = {
		skin = hex("#F2CFB2"),
		hair = hex("#A23B22"),
		hairStyle = "ponytail",
		shirt = hex("#E0A32E"),
		under = WHITE,
		trousers = hex("#2B3038"),
	},
	Desk43 = {
		skin = hex("#6E4934"),
		hair = hex("#17120F"),
		hairStyle = "curly",
		glasses = true,
		shirt = hex("#2C7A78"),
		under = WHITE,
		trousers = hex("#3C424B"),
	},
	Desk44 = {
		skin = hex("#EBC09A"),
		hair = hex("#8C9097"),
		hairStyle = "bald",
		beard = true,
		shirt = hex("#DDE3EA"),
		trousers = hex("#22406B"),
		overall = hex("#22406B"),
	},
	Desk45 = {
		skin = hex("#C98E63"),
		hair = hex("#241915"),
		hairStyle = "long",
		shirt = hex("#8C3B4A"),
		under = WHITE,
		trousers = hex("#34425C"),
	},
	Desk46 = {
		skin = hex("#F1CBAB"),
		hair = hex("#D8AE62"),
		hairStyle = "spiky",
		shirt = hex("#4F6B5C"),
		trousers = hex("#3C424B"),
		hood = true,
		headset = true,
	},
	Desk51 = {
		skin = hex("#F0C8A8"),
		hair = hex("#5A3420"),
		hairStyle = "short",
		shirt = hex("#EE7A24"),
		under = WHITE,
		trousers = hex("#34425C"),
		hood = true,
	},
	Desk52 = {
		skin = hex("#8F5F41"),
		hair = hex("#17120F"),
		hairStyle = "curls",
		shirt = hex("#2C7A78"),
		under = WHITE,
		trousers = hex("#2B3038"),
	},
	Desk53 = {
		skin = hex("#E3B48C"),
		hair = hex("#8C9097"),
		hairStyle = "bald",
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#4A515C"),
		staff = true,
		glasses = true,
	},
	Desk54 = {
		skin = hex("#F6D7BD"),
		hair = hex("#D8AE62"),
		hairStyle = "braid",
		shirt = hex("#7A5BB5"),
		under = WHITE,
		trousers = hex("#34425C"),
	},
	Desk55 = {
		skin = hex("#C98E63"),
		hair = hex("#241915"),
		hairStyle = "spiky",
		shirt = hex("#FFC531"),
		under = WHITE,
		trousers = hex("#3C424B"),
		beard = true,
	},
	Desk56 = {
		skin = hex("#F2CFB2"),
		hair = hex("#A23B22"),
		hairStyle = "ponytail",
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#23272E"),
		staff = true,
	},
	Desk57 = {
		skin = hex("#6E4934"),
		hair = hex("#1A1412"),
		hairStyle = "short",
		shirt = hex("#8C3B4A"),
		under = WHITE,
		trousers = hex("#34425C"),
		glasses = true,
	},
	Desk61 = {
		skin = hex("#EBC09A"),
		hair = hex("#6A6D73"),
		hairStyle = "bun",
		shirt = hex("#2C5C93"),
		under = WHITE,
		trousers = hex("#3C424B"),
		glasses = true,
	},
	Desk62 = {
		skin = hex("#D9A277"),
		hair = hex("#2A1B15"),
		hairStyle = "short",
		shirt = hex("#E0A32E"),
		under = WHITE,
		trousers = hex("#34425C"),
		beard = true,
	},
	Desk63 = {
		skin = hex("#F1CBAB"),
		hair = hex("#4A2F1E"),
		hairStyle = "curly",
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#2B3038"),
		staff = true,
	},
	Walk15 = {
		skin = hex("#C98F63"),
		hair = hex("#2A1B15"),
		hairStyle = "pixie",
		shirt = hex("#F0832B"),
		under = WHITE,
		trousers = hex("#34425C"),
		prop = "tablet",
		scale = 0.96,
	},
	Walk16 = {
		skin = hex("#F2CDB0"),
		hair = hex("#B5652A"),
		hairStyle = "short",
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#2B3038"),
		staff = true,
		beard = true,
		prop = "cup",
		scale = 1.03,
	},
	Walk17 = {
		skin = hex("#E0AE80"),
		hair = hex("#3A2418"),
		hairStyle = "short",
		shirt = hex("#DDE3EA"),
		under = WHITE,
		trousers = hex("#22406B"),
		overall = hex("#22406B"),
		cap = hex("#F5C024"),
		prop = "labeler",
		scale = 1.01,
	},
	Walk18 = {
		skin = hex("#7A4E36"),
		hair = hex("#17120F"),
		hairStyle = "braid",
		shirt = hex("#F5C024"),
		under = WHITE,
		trousers = hex("#3C424B"),
		gloves = hex("#4A515C"),
		prop = "tape",
		scale = 0.97,
	},
	Cook8 = {
		skin = hex("#F2C9A8"),
		hair = hex("#8E3B22"),
		hairStyle = "curls",
		shirt = hex("#FFF3DF"),
		under = WHITE,
		trousers = hex("#34425C"),
		kitchen = hex("#F0832B"),
		rims = hex("#FFC531"),
		prop = "ladle",
		scale = 0.95,
	},
	Storekeeper = {
		skin = hex("#E6BC98"),
		hair = hex("#9AA0A7"),
		hairStyle = "bald",
		moustache = true,
		pencil = true,
		keys = true,
		shirt = hex("#DCE5EE"),
		under = WHITE,
		trousers = hex("#3E4338"),
		vest = hex("#3B5673"),
		bow = hex("#F5C024"),
		prop = "tablet",
		scale = 1,
	},
	Walk13 = {
		skin = hex("#F0C8A8"),
		hair = hex("#4A2F1E"),
		hairStyle = "bun",
		glasses = true,
		shirt = hex("#34425C"),
		trousers = hex("#3A3436"),
		dress = true,
		prop = "tablet",
		scale = 0.97,
	},
	Walk14 = {
		skin = hex("#8F5F41"),
		hair = hex("#1A1412"),
		hairStyle = "short",
		beard = true,
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#4A515C"),
		staff = true,
		prop = "cup",
		scale = 1.03,
	},
	Walk9 = {
		skin = hex("#E3B48C"),
		hair = hex("#3A2A20"),
		hairStyle = "short",
		shirt = hex("#FFC531"),
		under = WHITE,
		trousers = DARK,
		prop = "can",
		scale = 1.02,
	},
	Walk10 = {
		skin = hex("#6E4934"),
		hair = hex("#17120F"),
		hairStyle = "bun",
		shirt = hex("#2C7A78"),
		under = WHITE,
		trousers = hex("#34425C"),
		prop = "tablet",
		scale = 0.96,
	},
	Walk11 = {
		skin = hex("#EBC09A"),
		hair = hex("#6A6D73"),
		hairStyle = "short",
		shirt = hex("#DDE3EA"),
		trousers = hex("#22406B"),
		overall = hex("#22406B"),
		helmet = WHITE,
		prop = "tablet",
		scale = 1.03,
	},
	Walk12 = {
		skin = hex("#8A5A3C"),
		hair = hex("#20160F"),
		hairStyle = "short",
		shirt = hex("#EE7A2B"),
		under = WHITE,
		trousers = hex("#3C424B"),
		muffs = hex("#2FA36B"),
		helmet = hex("#F7C51E"),
		scale = 1,
	},
	Walk7 = {
		skin = hex("#F1CBAB"),
		hair = hex("#6E4A2C"),
		hairStyle = "ponytail",
		shirt = hex("#D9694A"),
		under = WHITE,
		trousers = hex("#2B3038"),
		prop = "tablet",
		scale = 0.97,
	},
	Walk8 = {
		skin = hex("#8F5F41"),
		hair = hex("#1A1412"),
		hairStyle = "short",
		shirt = SOFTSHELL,
		under = WHITE,
		trousers = hex("#2B3038"),
		staff = true,
		prop = "cup",
		scale = 1.03,
	},
	Walk6 = {
		skin = hex("#D8A47C"),
		hair = hex("#6A6D73"),
		hairStyle = "bun",
		glasses = true,
		shirt = SOFTSHELL,
		under = RED,
		trousers = hex("#23272E"),
		staff = true,
		radio = true,
		scale = 0.96,
	},
}

-- The first desk look of a floor; the next desks take the following numbers until one is missing.
local DESKS: { [string]: number } = {
	EF1 = 1,
	EF2Top = 4,
	EF1First = 8,
	EF8First = 21,
	EF2Ground = 31,
	EF1Top = 41,
	EF8Top = 51,
	EF2First = 61,
}

-- Things that are held and looked at in the same way
local SAME_HOLD: { [string]: string } = {
	can = "cup",
	labeler = "tester",
	tape = "tester",
	calculator = "tester",
	ladle = "cup",
	calendar = "laptop",
}

-- A lead or mate without an own look in the list gets one of these.
local SPARE_LOOKS = { "Walk5", "Desk2", "Walk6", "Walk1" }

-- Ways of the walkers in metres from the entrance or lift of the floor. They go to the end and back, no doors.
type Way = { id: string, place: string?, points: { Vector2 } }
local WALKS: { Way } = {
	{ id = "Walk7", place = "EF1First", points = { Vector2.new(-16.5, 4.7), Vector2.new(17.5, 4.7) } },
	{ id = "Walk8", place = "EF1First", points = { Vector2.new(-6.3, 12.35), Vector2.new(4.2, 12.35) } },
	{ id = "Walk4", place = "EF2Top", points = { Vector2.new(-17.5, 5.1), Vector2.new(19.5, 5.1) } },
	{ id = "Walk5", place = "EF2Top", points = { Vector2.new(4.15, 8), Vector2.new(4.05, 15.5) } },
	{ id = "Walk6", place = "EF2Top", points = { Vector2.new(13.5, 12.1), Vector2.new(21.8, 12.1) } },
	{ id = "Walk9", place = "EF8First", points = { Vector2.new(-19, 4.35), Vector2.new(19, 4.35) } },
	{ id = "Walk10", place = "EF8First", points = { Vector2.new(1.4, 14.95), Vector2.new(11.5, 14.95) } },
	{ id = "Walk11", place = "EF2Ground", points = { Vector2.new(3.8, 10.8), Vector2.new(3.8, 20.5) } },
	{ id = "Walk12", place = "EF2Ground", points = { Vector2.new(-15.8, 13.7), Vector2.new(-4.4, 13.7) } },
	{ id = "Walk13", place = "EF1Top", points = { Vector2.new(-22.5, 4.35), Vector2.new(23, 4.35) } },
	{ id = "Walk14", place = "EF1Top", points = { Vector2.new(-17.5, 7.4), Vector2.new(-17.5, 18) } },
	{ id = "Walk15", place = "EF8Top", points = { Vector2.new(-19.5, 4.3), Vector2.new(18, 4.3) } },
	{ id = "Walk16", place = "EF8Top", points = { Vector2.new(1, 7.6), Vector2.new(1, 18) } },
	{ id = "Walk17", place = "EF2First", points = { Vector2.new(-19, 4.3), Vector2.new(19.5, 4.3) } },
	{ id = "Walk18", place = "EF2First", points = { Vector2.new(-5.1, 7.8), Vector2.new(-5.1, 20.6) } },
	{ id = "Walk1", points = { Vector2.new(9, 2), Vector2.new(33, 2) } },
	{ id = "Walk2", points = { Vector2.new(19.4, -6.4), Vector2.new(9.4, -6.4) } },
	{ id = "Walk3", points = { Vector2.new(37.5, -4.2), Vector2.new(37.5, 1.5) } },
}

type Joint = { motor: Motor6D, base: CFrame, now: Vector3 }
type Pose = { [string]: Vector3 } -- joint name -> angles
type Walk = { points: { Vector3 }, goal: number, at: Vector3, rest: number }
type Person = {
	id: string,
	root: Part,
	home: CFrame,
	k: number,
	yaw: number, -- turned away from the marker direction
	joints: { [string]: Joint },
	eyes: { BasePart }, -- the lids: seen only while the eyes are shut
	smile: { BasePart },
	mouth: BasePart,
	mouthMesh: SpecialMesh,
	blinkAt: number,
	shut: boolean,
	talking: boolean,
	phase: number,
	mode: string, -- stand | desk | walk | hero
	prop: string?,
	walk: Walk?,
	glow: PointLight?,
	runes: { BasePart },
	waited: number,
}

local folder: Folder
local people: { [any]: Person } = {}
local started = false
local speaker: string? = nil -- whose dialog is open

-- Shapes --------------------------------------------------------------------------------------

local function newPart(parent: Instance, name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Parent = parent
	return part
end

local function weld(base: BasePart, part: Part, at: CFrame): Part
	local new = Instance.new("Weld")
	new.Part0 = base
	new.Part1 = part
	new.C0 = at
	new.Parent = part
	-- only the bigger shapes throw a shadow
	part.CastShadow = part.Size.X * part.Size.Y * part.Size.Z > 0.12
	return part
end

-- Every shape is stuck to `base`; `at` is relative to its centre.
local function box(base: BasePart, name: string, size: Vector3, at: CFrame, color: Color3): Part
	return weld(base, newPart(base.Parent :: Instance, name, size, color), at)
end

-- An egg of any proportions.
local function round(part: Part): SpecialMesh
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return mesh
end
local function egg(base: BasePart, name: string, size: Vector3, at: CFrame, color: Color3): Part
	local part = box(base, name, size, at, color)
	round(part)
	return part
end
local function ball(base: BasePart, name: string, width: number, at: CFrame, color: Color3): Part
	local part = box(base, name, Vector3.one * width, at, color)
	part.Shape = Enum.PartType.Ball
	return part
end

-- A cylinder that stands upright along the Y axis of `at`.
local function rod(
	base: BasePart,
	name: string,
	width: number,
	height: number,
	at: CFrame,
	color: Color3
): Part
	local part =
		box(base, name, Vector3.new(height, width, width), at * CFrame.Angles(0, 0, math.pi / 2), color)
	part.Shape = Enum.PartType.Cylinder
	return part
end
-- A thin cylinder from one point to another.
local function strap(base: BasePart, name: string, width: number, from: Vector3, to: Vector3, color: Color3)
	local along = CFrame.lookAt(from:Lerp(to, 0.5), to) * CFrame.Angles(math.pi / 2, 0, 0)
	return rod(base, name, width, (to - from).Magnitude, along, color)
end

local function at3(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end
local V = Vector3.new

-- Head ----------------------------------------------------------------------------------------

local HEAD = V(1.12, 1.24, 1.14)

-- z of the front of the head at a point of the face, for a head of the normal size
local function skinAt(x: number, y: number): number
	local rest = 1 - (x / (HEAD.X / 2)) ^ 2 - (y / (HEAD.Y / 2)) ^ 2
	return -HEAD.Z / 2 * math.sqrt(math.max(rest, 0))
end

type Face = { lids: { BasePart }, smile: { BasePart }, mouth: BasePart, mesh: SpecialMesh }

local function face(head: Part, k: number, look: Look): Face
	local goblin = look.goblin == true
	local lids: { BasePart }, smile: { BasePart } = {}, {}
	local brow = look.hair or look.skin:Lerp(DARK, 0.5)
	local function on(x: number, y: number, out: number, turn: number?): CFrame
		return at3(x * k, y * k, (skinAt(x, y) - out) * k) * CFrame.Angles(0, 0, turn or 0)
	end
	local grow = if goblin then 1.35 else 1
	for _, side in { -1, 1 } do
		local x, y = side * 0.215, 0.03
		egg(
			head,
			"EyeWhite",
			V(0.23, 0.27, 0.1) * k * grow,
			on(x, y, -0.02),
			if goblin then hex("#FFE98C") else WHITE
		)
		egg(
			head,
			"Iris",
			V(0.135, 0.16, 0.06) * k * grow,
			on(x * 0.96, y, 0.025),
			if goblin then hex("#C4541E") else hex("#4B3A2C")
		)
		egg(head, "Pupil", V(0.075, 0.095, 0.05) * k * grow, on(x * 0.96, y, 0.042), DARK)
		ball(head, "Sparkle", 0.036 * k * grow, on(x * 0.96 + 0.025, y + 0.04, 0.062), WHITE)
		local lid =
			egg(head, "Lid", V(0.255, 0.29, 0.13) * k * grow, on(x, y, 0.012), look.skin:Lerp(DARK, 0.06))
		lid.Transparency = 1
		lid.CastShadow = false
		local lash = egg(head, "Lash", V(0.24, 0.05, 0.05) * k * grow, on(x, y - 0.03, 0.075), DARK)
		lash.Transparency = 1
		table.insert(lids, lid)
		table.insert(lids, lash)
		egg(
			head,
			"LidLine",
			V(0.25, 0.055, 0.1) * k * grow,
			on(x, y + 0.13 * grow, 0.015, side * -0.12),
			look.skin:Lerp(DARK, 0.45)
		)
		local tilt = if goblin then side * 0.38 else side * -0.1
		egg(
			head,
			"Brow",
			V(0.27, if goblin then 0.11 else 0.075, 0.1) * k,
			on(side * 0.225, if goblin then 0.27 else 0.24, 0.015, tilt),
			brow
		)
		if not goblin then
			egg(head, "Ear", V(0.13, 0.28, 0.2) * k, at3(side * 0.55 * k, 0, 0.03 * k), look.skin)
			egg(
				head,
				"Cheek",
				V(0.19, 0.12, 0.05) * k,
				on(side * 0.33, -0.14, -0.005),
				look.skin:Lerp(RED, 0.16)
			)
		end
		table.insert(
			smile,
			egg(
				head,
				"Smile",
				V(0.13, 0.04, 0.05) * k,
				on(side * 0.115, -0.265, if look.beard then 0.075 else 0.012, side * 0.45),
				hex("#5A2A25")
			)
		)
	end
	if not goblin then
		egg(head, "Nose", V(0.15, 0.2, 0.18) * k, on(0, -0.09, 0.03), look.skin:Lerp(RED, 0.07))
	end
	local out = if look.beard then 0.075 else 0.012
	table.insert(smile, egg(head, "Smile", V(0.17, 0.04, 0.05) * k, on(0, -0.292, out), hex("#5A2A25")))
	local mouth = egg(head, "Mouth", V(0.2, 0.15, 0.06) * k, on(0, -0.29, out), hex("#4A1518"))
	mouth.Transparency = 1
	mouth.CastShadow = false
	return {
		lids = lids,
		smile = smile,
		mouth = mouth,
		mesh = mouth:FindFirstChildOfClass("SpecialMesh") :: SpecialMesh,
	}
end

local function hair(head: Part, k: number, color: Color3, style: string)
	local shade = color:Lerp(DARK, 0.22)
	local function lock(size: Vector3, at: CFrame, tone: Color3?)
		egg(head, "Hair", size * k, at3(at.X * k, at.Y * k, at.Z * k) * at.Rotation, tone or color)
	end
	local function turned(x: number, y: number, z: number, rx: number, ry: number, rz: number): CFrame
		return at3(x, y, z) * CFrame.Angles(rx, ry, rz)
	end
	if style == "bald" then
		-- a short ring around the back
		lock(V(1.15, 0.52, 1.17), at3(0, -0.02, 0.055), color)
		return
	end
	-- the cap and the back of the head
	lock(V(1.25, 0.86, 1.22), at3(0, 0.29, 0.13))
	lock(V(1.18, 0.95, 0.72), at3(0, 0.04, 0.3), shade)
	if style == "short" then
		for _, item in { { -0.3, 0.46, 0.35 }, { -0.02, 0.53, 0.2 }, { 0.26, 0.5, 0.05 } } do
			lock(V(0.46, 0.24, 0.42), turned(item[1], item[2], -0.3, 0.3, 0, item[3]))
		end
	elseif style == "spiky" then
		for row = 0, 2 do
			for column = -1, 1 do
				lock(
					V(0.26, 0.52, 0.26),
					turned(
						column * 0.27,
						0.66 - row * 0.05,
						-0.3 + row * 0.3,
						-0.5 + row * 0.35,
						0,
						column * -0.4
					)
				)
			end
		end
	elseif style == "curly" or style == "curls" then
		for ring = 0, 2 do
			local count = ({ 9, 8, 4 })[ring + 1]
			for index = 1, count do
				local turn = index / count * math.pi * 2 + ring * 0.4
				local wide = ({ 0.56, 0.42, 0.18 })[ring + 1]
				local z = math.cos(turn) * wide + 0.12
				local y = ({ 0.3, 0.55, 0.7 })[ring + 1]
				if z < -0.3 then
					y += 0.14 -- the forehead stays free
				end
				ball(
					head,
					"Hair",
					0.44 * k,
					at3(math.sin(turn) * wide * k, y * k, z * k),
					if index % 2 == 0 then color else shade
				)
			end
		end
		if style == "curls" then -- down to the shoulders, the face stays free
			for row = 0, 2 do
				for index = -4, 4 do
					local turn = index * 0.42 + (row % 2) * 0.18
					ball(
						head,
						"Hair",
						(0.42 - row * 0.03) * k,
						at3(
							math.sin(turn) * 0.62 * k,
							(0.08 - row * 0.27) * k,
							(math.cos(turn) * 0.5 + 0.14) * k
						),
						if (index + row) % 2 == 0 then color else shade
					)
				end
			end
		end
	else
		-- combed to one side
		lock(V(0.72, 0.3, 0.42), turned(-0.2, 0.47, -0.27, 0.35, 0, 0.38))
		lock(V(0.6, 0.27, 0.4), turned(0.27, 0.48, -0.25, 0.35, 0, -0.42))
	end
	if style == "pixie" then
		for _, side in { -1, 1 } do
			lock(V(0.2, 0.62, 0.42), turned(side * 0.55, 0.02, -0.12, 0.2, 0, side * 0.12))
		end
		lock(V(0.8, 0.26, 0.36), turned(0.16, 0.4, -0.42, 0.25, 0, -0.3), color:Lerp(WHITE, 0.08))
	elseif style == "bun" then
		ball(head, "Hair", 0.52 * k, at3(0, 0.72 * k, 0.45 * k), color)
		lock(V(0.36, 0.14, 0.36), turned(0, 0.56, 0.36, 0.6, 0, 0), RED)
	elseif style == "long" then
		for _, side in { -1, 1 } do
			lock(V(0.3, 1.25, 0.66), turned(side * 0.53, -0.12, 0.17, 0, 0, side * 0.07))
		end
		lock(V(1.2, 1.55, 0.56), at3(0, -0.2, 0.38), shade)
	elseif style == "ponytail" then
		lock(V(0.2, 0.2, 0.2), at3(0, 0.34, 0.78), RED)
		lock(V(0.36, 0.95, 0.32), turned(0, -0.08, 0.86, -0.18, 0, 0))
	elseif style == "braid" then -- thick, over the left shoulder
		for index = 0, 5 do
			local y, z = -0.32 - index * 0.2, if index < 2 then 0.34 - index * 0.32 else -0.36 - index * 0.02
			lock(
				V(0.36 - index * 0.025, 0.3, 0.34 - index * 0.02),
				turned(-0.52 + index * 0.02, y, z, 0, 0, if index % 2 == 0 then 0.4 else -0.4),
				if index % 2 == 0 then color else shade
			)
		end
		lock(V(0.24, 0.12, 0.24), at3(-0.41, -1.48, -0.47), RED)
		lock(V(0.2, 0.26, 0.2), at3(-0.4, -1.62, -0.47))
	end
end

local function beard(head: Part, k: number, color: Color3)
	egg(head, "Beard", V(0.98, 0.52, 0.86) * k, at3(0, -0.39 * k, -0.155 * k), color)
	for _, side in { -1, 1 } do
		egg(
			head,
			"Moustache",
			V(0.24, 0.09, 0.12) * k,
			at3(side * 0.1 * k, -0.2 * k, -0.56 * k) * CFrame.Angles(0, 0, side * -0.25),
			color
		)
	end
end

local function glasses(head: Part, k: number)
	for _, side in { -1, 1 } do
		local middle = at3(side * 0.225 * k, 0.03 * k, -0.62 * k) * CFrame.Angles(0, side * -0.12, 0)
		for _, edge in { -1, 1 } do
			box(head, "Rim", V(0.34, 0.035, 0.035) * k, middle * at3(0, edge * 0.15 * k, 0), DARK)
			box(head, "Rim", V(0.035, 0.32, 0.035) * k, middle * at3(edge * 0.16 * k, 0, 0), DARK)
		end
		box(
			head,
			"Temple",
			V(0.03, 0.035, 0.6) * k,
			at3(side * 0.5 * k, 0.08 * k, -0.3 * k) * CFrame.Angles(0, side * -0.18, 0),
			DARK
		)
	end
	box(head, "Rim", V(0.12, 0.035, 0.035) * k, at3(0, 0.07 * k, -0.64 * k), DARK)
end

local function headset(head: Part, k: number)
	-- a band of short pieces over the hair
	for index = -5, 5 do
		local turn = index * 0.23
		box(
			head,
			"Band",
			V(0.19, 0.06, 0.16) * k,
			CFrame.Angles(0, 0, -turn) * at3(0, 0.76 * k, 0.02 * k),
			DARK
		)
	end
	for _, side in { -1, 1 } do
		local cup = at3(side * 0.63 * k, 0.02 * k, 0.02 * k) * CFrame.Angles(0, 0, math.pi / 2)
		rod(head, "EarCup", 0.42 * k, 0.16 * k, cup, DARK)
		rod(head, "EarRing", 0.26 * k, 0.18 * k, cup, RED)
		box(
			head,
			"BandSide",
			V(0.06, 0.4, 0.14) * k,
			at3(side * 0.68 * k, 0.24 * k, 0.02 * k) * CFrame.Angles(0, 0, side * 0.1),
			DARK
		)
	end
	strap(head, "Boom", 0.045 * k, V(-0.66, -0.06, -0.05) * k, V(-0.3, -0.34, -0.62) * k, DARK)
	egg(head, "Microphone", V(0.16, 0.11, 0.11) * k, at3(-0.27 * k, -0.345 * k, -0.64 * k), DARK)
end

-- The same headset taken off: a half ring around the neck, the cups on the collar.
local function neckset(torso: Part, k: number)
	for index = -5, 5 do
		local turn = index * 0.3
		box(
			torso,
			"Band",
			V(0.17, 0.07, 0.09) * k,
			at3(0, 1.62 * k, 0)
				* CFrame.Angles(0.12, turn, 0)
				* at3(0, math.abs(index) * -0.012 * k, 0.44 * k),
			DARK
		)
	end
	for _, side in { -1, 1 } do
		local cup = at3(side * 0.33 * k, 1.47 * k, -0.4 * k)
			* CFrame.Angles(math.pi / 2 - 0.25, 0, side * 0.3)
		strap(
			torso,
			"BandSide",
			0.07 * k,
			V(side * 0.44, 1.56, 0.03) * k,
			V(side * 0.35, 1.5, -0.38) * k,
			DARK
		)
		rod(torso, "EarCup", 0.36 * k, 0.13 * k, cup, DARK)
		rod(torso, "EarRing", 0.22 * k, 0.15 * k, cup, STEEL)
	end
end

-- Baseball cap with a red front button line; it hides the top of the hair.
local function cap(head: Part, k: number, color: Color3)
	egg(head, "Cap", V(1.32, 0.86, 1.36) * k, at3(0, 0.42 * k, 0.08 * k), color)
	rod(head, "CapBand", 1.3 * k, 0.12 * k, at3(0, 0.36 * k, 0.08 * k), color:Lerp(DARK, 0.4))
	egg(
		head,
		"CapPeak",
		V(1.06, 0.13, 1.1) * k,
		at3(0, 0.33 * k, -0.74 * k) * CFrame.Angles(-0.14, 0, 0),
		color:Lerp(DARK, 0.2)
	)
	ball(head, "CapButton", 0.12 * k, at3(0, 0.85 * k, 0.08 * k), RED)
	box(head, "CapMark", V(0.24, 0.2, 0.03) * k, at3(0, 0.6 * k, -0.53 * k) * CFrame.Angles(0.5, 0, 0), RED)
end

-- Safety helmet: shell, brim, ridge
local function helmet(head: Part, k: number, color: Color3)
	egg(head, "Helmet", V(1.4, 1.02, 1.5) * k, at3(0, 0.42 * k, 0.08 * k), color)
	rod(head, "HelmetBand", 1.4 * k, 0.1 * k, at3(0, 0.36 * k, 0.08 * k), color:Lerp(DARK, 0.18))
	egg(
		head,
		"HelmetPeak",
		V(1.0, 0.1, 0.62) * k,
		at3(0, 0.35 * k, -0.7 * k) * CFrame.Angles(-0.12, 0, 0),
		color:Lerp(DARK, 0.1)
	)
	for _, x in { -0.2, 0, 0.2 } do
		egg(
			head,
			"HelmetRidge",
			V(0.1, 1.06, 1.46) * k,
			at3(x * k, 0.43 * k, 0.08 * k),
			color:Lerp(WHITE, 0.25)
		)
	end
	box(
		head,
		"HelmetMark",
		V(0.24, 0.18, 0.03) * k,
		at3(0, 0.6 * k, -0.63 * k) * CFrame.Angles(0.42, 0, 0),
		RED
	)
end

-- Knitted hat with a bobble
local function beanie(head: Part, k: number, color: Color3)
	egg(head, "Beanie", V(1.34, 1.06, 1.36) * k, at3(0, 0.42 * k, 0.08 * k), color).Material =
		Enum.Material.Fabric
	for index = 0, 13 do -- the folded edge
		local turn = index / 14 * math.pi * 2
		egg(
			head,
			"BeanieEdge",
			V(0.33, 0.3, 0.16) * k,
			at3(math.sin(turn) * 0.62 * k, 0.34 * k, (math.cos(turn) * 0.62 + 0.07) * k)
				* CFrame.Angles(0, turn, 0),
			if index % 2 == 0 then color:Lerp(WHITE, 0.55) else color:Lerp(WHITE, 0.35)
		)
	end
	ball(head, "Bobble", 0.42 * k, at3(0, 1.02 * k, 0.12 * k), WHITE).Material = Enum.Material.Fabric
end

-- Ear defenders: a wide band and two big cups
local function muffs(head: Part, k: number, color: Color3, over: boolean)
	for index = -5, 5 do
		local turn = index * 0.25
		local radius = if over then 0.96 else 0.77
		box(
			head,
			"Band",
			V(if over then 0.26 else 0.21, 0.07, 0.14) * k,
			CFrame.Angles(0, 0, -turn) * at3(0, radius * k, 0.04 * k),
			DARK
		)
	end
	for _, side in { -1, 1 } do
		local at = at3(side * 0.66 * k, 0.0, 0.03 * k)
		egg(head, "Muff", V(0.34, 0.6, 0.5) * k, at, color)
		egg(head, "MuffPad", V(0.2, 0.62, 0.52) * k, at * at3(side * -0.09 * k, 0, 0), DARK)
	end
end

-- Safety glasses, pushed up over the forehead
local function goggles(head: Part, k: number)
	for index = -2, 2 do
		local turn = index * 0.32
		local at = at3(math.sin(turn) * 0.68 * k, 0.45 * k, (-math.cos(turn) * 0.68 + 0.08) * k)
			* CFrame.Angles(0, -turn, 0)
			* CFrame.Angles(0.55, 0, 0)
		local lens = box(head, "GoggleLens", V(0.25, 0.22, 0.05) * k, at, hex("#9FD8EE"))
		lens.Transparency = 0.25
		lens.Material = Enum.Material.Glass
		box(head, "GoggleRim", V(0.26, 0.05, 0.08) * k, at * at3(0, 0.12 * k, 0), hex("#F2C230"))
		box(head, "GoggleRim", V(0.26, 0.04, 0.07) * k, at * at3(0, -0.12 * k, 0), DARK)
	end
	for _, side in { -1, 1 } do
		box(
			head,
			"GoggleArm",
			V(0.05, 0.08, 0.7) * k,
			at3(side * 0.61 * k, 0.33 * k, -0.08 * k) * CFrame.Angles(0.3, 0, 0),
			DARK
		)
	end
end

local function screwdriver(head: Part, k: number)
	local at = at3(0.63 * k, 0.17 * k, -0.02 * k) * CFrame.Angles(0.45 - math.pi / 2, 0, 0)
	rod(head, "DriverGrip", 0.13 * k, 0.5 * k, at * at3(0, 0.3 * k, 0), RED)
	rod(head, "DriverCap", 0.14 * k, 0.1 * k, at * at3(0, 0.42 * k, 0), GOLD)
	rod(head, "DriverBlade", 0.05 * k, 0.62 * k, at * at3(0, -0.24 * k, 0), STEEL)
end

-- Two round rings, bigger than the eyes behind them
local function bigGlasses(head: Part, k: number, color: Color3)
	for _, side in { -1, 1 } do
		local middle = at3(side * 0.25 * k, 0.02 * k, -0.63 * k) * CFrame.Angles(0, side * -0.12, 0)
		for index = 0, 11 do
			local turn = middle * CFrame.Angles(0, 0, index * math.pi / 6)
			box(head, "Rim", V(0.12, 0.05, 0.05) * k, turn * at3(0, 0.205 * k, 0), color)
		end
		box(
			head,
			"Temple",
			V(0.035, 0.045, 0.6) * k,
			at3(side * 0.53 * k, 0.08 * k, -0.32 * k) * CFrame.Angles(0, side * -0.16, 0),
			color
		)
	end
	box(head, "Rim", V(0.1, 0.045, 0.045) * k, at3(0, 0.07 * k, -0.66 * k), color)
end

-- Broad, combed to both sides and turned up at the ends
local function moustache(head: Part, k: number, color: Color3)
	for _, side in { -1, 1 } do
		for index, size in { V(0.28, 0.15, 0.14), V(0.22, 0.12, 0.12), V(0.13, 0.08, 0.09) } do
			local x, y = 0.02 + index * 0.1, -0.2 + ({ 0, -0.015, 0.05 })[index]
			egg(
				head,
				"Moustache",
				size * k,
				at3(side * x * k, y * k, (-0.62 + index * 0.02) * k)
					* CFrame.Angles(0, 0, side * ({ -0.3, -0.05, 0.7 })[index]),
				if index == 3 then color:Lerp(WHITE, 0.2) else color
			)
		end
	end
end

local function pencil(head: Part, k: number)
	local at = at3(0.61 * k, 0.17 * k, -0.12 * k) * CFrame.Angles(0.35 - math.pi / 2, 0, 0)
	rod(head, "Pencil", 0.085 * k, 0.72 * k, at, hex("#F5C024"))
	rod(head, "PencilRubber", 0.09 * k, 0.09 * k, at * at3(0, -0.4 * k, 0), hex("#E88CA0"))
	rod(head, "PencilWood", 0.065 * k, 0.1 * k, at * at3(0, 0.41 * k, 0), hex("#E9C9A0"))
	rod(head, "PencilTip", 0.03 * k, 0.08 * k, at * at3(0, 0.49 * k, 0), DARK)
end

-- Body ----------------------------------------------------------------------------------------

-- Rounded box: two upright cylinders with a block between them.
local function trunk(
	base: BasePart,
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material?
)
	local inner = size.X - size.Z
	local list = { box(base, name, V(inner, size.Y, size.Z), at, color) }
	for _, side in { -1, 1 } do
		table.insert(list, rod(base, name, size.Z, size.Y, at * at3(side * inner / 2, 0, 0), color))
	end
	for _, part in list do
		part.Material = material or Enum.Material.SmoothPlastic
	end
end

-- The mark on the chest: a red ring from two discs, and the word next to it.
local function chestMark(torso: Part, k: number, back: Color3)
	local spot = at3(-0.19 * k, 1.0 * k, -0.425 * k) * CFrame.Angles(math.pi / 2, 0, 0)
	rod(torso, "Mark", 0.15 * k, 0.03 * k, spot, RED)
	rod(torso, "MarkInside", 0.085 * k, 0.036 * k, spot, back)
	local plate = box(torso, "Word", V(0.42, 0.15, 0.01) * k, at3(-0.49 * k, 1.0 * k, -0.436 * k), back)
	plate.Transparency = 1
	plate.CastShadow = false
	plate:SetAttribute("Logo", true)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 300
	gui.LightInfluence = 1
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = UIKit.fontBold
	label.TextScaled = true
	label.TextColor3 = WHITE
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = JACKET_TEXT
	label.Parent = gui
	gui.Parent = plate
end

-- Words on the front of a flat part
local function writing(plate: BasePart, text: string, color: Color3?)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 200
	gui.LightInfluence = 1
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = UIKit.fontBold
	label.TextScaled = true
	label.TextColor3 = color or WHITE
	label.Text = text
	label.Parent = gui
	gui.Parent = plate
end

-- Softshell: high collar, zipper with a puller, pocket, seams.
local function jacket(torso: Part, k: number, color: Color3)
	local seam = color:Lerp(DARK, 0.45)
	box(torso, "Zip", V(0.045, 1.42, 0.03) * k, at3(0, 0.62 * k, -0.425 * k), ZIP)
	box(torso, "ZipPuller", V(0.05, 0.12, 0.03) * k, at3(0, 1.22 * k, -0.495 * k), STEEL)
	trunk(torso, "Hem", V(1.82, 0.13, 0.9) * k, at3(0, -0.02 * k, 0), seam, Enum.Material.Fabric)
	box(
		torso,
		"Pocket",
		V(0.3, 0.03, 0.03) * k,
		at3(0.42 * k, 0.98 * k, -0.425 * k) * CFrame.Angles(0, 0, -0.25),
		ZIP
	)
	for _, side in { -1, 1 } do
		box(
			torso,
			"Pocket",
			V(0.03, 0.36, 0.03) * k,
			at3(side * 0.5 * k, 0.36 * k, -0.425 * k) * CFrame.Angles(0, 0, side * 0.2),
			seam
		)
		-- the open collar, two halves around the neck
		box(
			torso,
			"Collar",
			V(0.09, 0.34, 0.56) * k,
			at3(side * 0.33 * k, 1.66 * k, -0.02 * k) * CFrame.Angles(0, side * 0.18, side * -0.16),
			color
		)
		box(
			torso,
			"Collar",
			V(0.27, 0.3, 0.08) * k,
			at3(side * 0.21 * k, 1.61 * k, -0.33 * k) * CFrame.Angles(0.12, side * -0.55, side * 0.18),
			color
		)
	end
	box(torso, "Collar", V(0.62, 0.36, 0.09) * k, at3(0, 1.67 * k, 0.27 * k), color)
end

-- Hoodie: hood in the neck, strings, front pocket.
local function hoodie(torso: Part, k: number, color: Color3)
	local shade = color:Lerp(DARK, 0.25)
	egg(torso, "Hood", V(1.16, 0.5, 0.92) * k, at3(0, 1.56 * k, 0.16 * k), shade)
	egg(torso, "Hood", V(0.96, 0.62, 0.5) * k, at3(0, 1.5 * k, 0.46 * k), color)
	trunk(torso, "Hem", V(1.82, 0.16, 0.9) * k, at3(0, -0.02 * k, 0), shade, Enum.Material.Fabric)
	box(torso, "HoodPocket", V(0.86, 0.4, 0.05) * k, at3(0, 0.3 * k, -0.42 * k), shade)
	for _, side in { -1, 1 } do
		strap(
			torso,
			"String",
			0.05 * k,
			V(side * 0.18, 1.48, -0.4) * k,
			V(side * 0.2, 1.05, -0.485) * k,
			WHITE
		)
	end
	local print = box(torso, "HoodPrint", V(0.62, 0.2, 0.02) * k, at3(0, 0.8 * k, -0.47 * k), color)
	print.Transparency = 1
	print.CastShadow = false
	writing(print, "try again")
end

local function waistcoat(torso: Part, k: number, color: Color3, shirt: Color3)
	egg(torso, "Vest", V(1.86, 0.94, 0.99) * k, at3(0, 1.13 * k, 0), color).Material = Enum.Material.Fabric
	trunk(torso, "Vest", V(1.8, 1.0, 0.89) * k, at3(0, 0.5 * k, 0), color, Enum.Material.Fabric)
	-- the open neck shows the shirt
	for step = 0, 2 do
		box(
			torso,
			"VestNeck",
			V(0.42 - step * 0.12, 0.13, 0.04) * k,
			at3(0, (1.42 - step * 0.12) * k, (-0.42 - step * 0.025) * k),
			shirt
		)
	end
	for index = 0, 3 do
		ball(torso, "Button", 0.075 * k, at3(0.12 * k, (0.12 + index * 0.24) * k, -0.455 * k), GOLD)
	end
	for _, side in { -1, 1 } do
		box(
			torso,
			"Pocket",
			V(0.34, 0.04, 0.03) * k,
			at3(side * 0.48 * k, 0.42 * k, -0.45 * k),
			color:Lerp(DARK, 0.4)
		)
	end
end

local function lanyard(torso: Part, k: number)
	local low = V(0.03, 0.6, -0.455) * k
	for _, side in { -1, 1 } do
		local top, chest = V(side * 0.2, 1.52, -0.38) * k, V(side * 0.12 + 0.02, 1.2, -0.49) * k
		strap(torso, "Lanyard", 0.04 * k, top, chest, RED)
		strap(torso, "Lanyard", 0.04 * k, chest, low, RED)
	end
	box(torso, "Chip", V(0.24, 0.33, 0.025) * k, at3(0.03 * k, 0.43 * k, -0.465 * k), WHITE)
	box(torso, "ChipLine", V(0.24, 0.07, 0.03) * k, at3(0.03 * k, 0.55 * k, -0.465 * k), RED)
	box(torso, "ChipText", V(0.14, 0.025, 0.03) * k, at3(0.03 * k, 0.38 * k, -0.465 * k), STEEL)
end

-- Bib with straps, pocket and pencil. The trousers have the same colour.
local function overall(torso: Part, k: number, color: Color3)
	local seam = color:Lerp(WHITE, 0.3)
	trunk(torso, "Bib", V(1.8, 0.62, 0.89) * k, at3(0, 0.22 * k, 0), color, Enum.Material.Fabric)
	box(torso, "Bib", V(1.06, 0.68, 0.08) * k, at3(0, 0.82 * k, -0.44 * k), color).Material =
		Enum.Material.Fabric
	box(
		torso,
		"BibPocket",
		V(0.56, 0.34, 0.05) * k,
		at3(-0.14 * k, 0.74 * k, -0.49 * k),
		color:Lerp(DARK, 0.25)
	)
	box(torso, "BibSeam", V(0.56, 0.025, 0.055) * k, at3(-0.14 * k, 0.9 * k, -0.492 * k), seam)
	box(torso, "Pencil", V(0.05, 0.3, 0.05) * k, at3(0.03 * k, 0.98 * k, -0.5 * k), hex("#F2C230"))
	box(torso, "RulerFold", V(0.08, 0.26, 0.04) * k, at3(-0.26 * k, 0.97 * k, -0.5 * k), hex("#E3C79C"))
	for _, side in { -1, 1 } do
		strap(
			torso,
			"Strap",
			0.17 * k,
			V(side * 0.42, 1.12, -0.46) * k,
			V(side * 0.46, 1.56, -0.22) * k,
			color
		)
		strap(torso, "Strap", 0.17 * k, V(side * 0.46, 1.56, -0.22) * k, V(side * 0.3, 1.2, 0.47) * k, color)
		ball(torso, "Buckle", 0.13 * k, at3(side * 0.42 * k, 1.1 * k, -0.49 * k), GOLD)
	end
end

local function apron(torso: Part, k: number, color: Color3)
	local dark = color:Lerp(DARK, 0.35)
	box(torso, "Apron", V(1.16, 1.2, 0.07) * k, at3(0, 0.62 * k, -0.46 * k), color).Material =
		Enum.Material.Leather
	trunk(torso, "ApronBelt", V(1.8, 0.13, 0.9) * k, at3(0, 0.12 * k, 0), dark)
	local low = box(
		torso,
		"Apron",
		V(1.4, 0.86, 0.06) * k,
		at3(0, -0.36 * k, -0.52 * k) * CFrame.Angles(0.1, 0, 0),
		color
	)
	low.Material = Enum.Material.Leather
	box(torso, "ApronPocket", V(0.8, 0.36, 0.05) * k, at3(0, -0.2 * k, -0.56 * k), dark)
	for index, x in { -0.24, 0, 0.22 } do
		rod(
			torso,
			"ApronTool",
			0.08 * k,
			0.36 * k,
			at3(x * k, 0.02 * k, -0.57 * k),
			if index == 2 then STEEL else RED
		)
	end
	for _, side in { -1, 1 } do
		strap(
			torso,
			"ApronStrap",
			0.09 * k,
			V(side * 0.5, 1.18, -0.44) * k,
			V(side * 0.3, 1.6, -0.2) * k,
			dark
		)
	end
end

-- Thick scarf: rings around the neck and one loose end
local function scarf(torso: Part, k: number, color: Color3)
	local light = color:Lerp(WHITE, 0.75)
	for ring = 0, 1 do
		for index = 0, 11 do
			local turn = index / 12 * math.pi * 2
			egg(
				torso,
				"Scarf",
				V(0.36, 0.3, 0.27) * k,
				at3(math.sin(turn) * 0.44 * k, (1.55 + ring * 0.17) * k, (math.cos(turn) * 0.42 - 0.04) * k)
					* CFrame.Angles(0, turn, 0.2),
				if (index + ring) % 3 == 0 then light else color
			).Material =
				Enum.Material.Fabric
		end
	end
	for index = 0, 3 do
		box(
			torso,
			"ScarfEnd",
			V(0.34, 0.25, 0.1) * k,
			at3(0.3 * k, (1.32 - index * 0.24) * k, -0.5 * k),
			if index % 2 == 0 then color else light
		).Material =
			Enum.Material.Fabric
	end
end

local function radio(torso: Part, k: number)
	box(torso, "Radio", V(0.12, 0.36, 0.22) * k, at3(0.95 * k, 0.06 * k, -0.05 * k), DARK)
	rod(torso, "Antenna", 0.04 * k, 0.32 * k, at3(0.95 * k, 0.36 * k, 0.02 * k), DARK)
	local led =
		box(torso, "RadioLight", V(0.13, 0.04, 0.04) * k, at3(0.95 * k, 0.18 * k, -0.12 * k), hex("#3BE07A"))
	led.Material = Enum.Material.Neon
end

-- In the hand of a bent arm "up" is -Z of the forearm.
local function cup(forearm: Part, k: number, tea: boolean)
	local hold = at3(-0.02 * k, -1.02 * k, -0.2 * k) * CFrame.Angles(-math.pi / 2, 0, 0)
	rod(forearm, "Cup", 0.34 * k, 0.4 * k, hold, WHITE)
	rod(forearm, "CupBand", 0.345 * k, 0.1 * k, hold, RED)
	rod(
		forearm,
		"Coffee",
		0.28 * k,
		0.02 * k,
		hold * at3(0, 0.196 * k, 0),
		if tea then hex("#B5702A") else hex("#4A2A18")
	)
	if tea then
		local tag = at3(-0.1 * k, 0.02 * k, -0.18 * k)
		box(forearm, "TeaString", V(0.015, 0.3, 0.015) * k, hold * tag * at3(0, 0.05 * k, 0), WHITE)
		box(forearm, "TeaTag", V(0.13, 0.13, 0.02) * k, hold * tag * at3(0, -0.12 * k, 0), hex("#F2C230"))
	end
	rod(
		forearm,
		"CupHandle",
		0.2 * k,
		0.05 * k,
		hold * at3(0.2 * k, 0, 0) * CFrame.Angles(math.pi / 2, 0, 0),
		WHITE
	)
end

local function can(forearm: Part, k: number)
	local hold = at3(-0.02 * k, -1.02 * k, -0.24 * k) * CFrame.Angles(-math.pi / 2, 0, 0)
	rod(forearm, "Can", 0.25 * k, 0.6 * k, hold, hex("#2FD08A"))
	rod(forearm, "CanTop", 0.21 * k, 0.64 * k, hold, STEEL)
	rod(forearm, "CanBand", 0.255 * k, 0.16 * k, hold, DARK)
	box(
		forearm,
		"Bolt",
		V(0.08, 0.24, 0.02) * k,
		hold * at3(0, 0, -0.13 * k) * CFrame.Angles(0, 0, -0.4),
		GOLD
	)
end

-- Cable tester with a short patch cable that ends in the second hand piece
local function tester(forearm: Part, k: number)
	local hold = at3(0.03 * k, -1.16 * k, -0.2 * k) * CFrame.Angles(-1.0, 0, 0)
	box(forearm, "Tester", V(0.38, 0.62, 0.16) * k, hold, hex("#F2B632"))
	box(forearm, "TesterGrip", V(0.42, 0.2, 0.18) * k, hold * at3(0, -0.24 * k, 0), DARK)
	local screen =
		box(forearm, "TesterScreen", V(0.28, 0.2, 0.17) * k, hold * at3(0, 0.16 * k, 0), hex("#BFF5D8"))
	screen.Material = Enum.Material.Neon
	for index = -1, 1 do
		local led = ball(
			forearm,
			"TesterLight",
			0.06 * k,
			hold * at3(index * 0.1 * k, -0.02 * k, -0.09 * k),
			if index == 1 then RED else hex("#3BE07A")
		)
		led.Material = Enum.Material.Neon
	end
	local before = (hold * at3(0, 0.32 * k, 0)).Position
	for index, point in { V(0.1, -1.7, -0.62), V(0.3, -1.9, -0.4), V(0.42, -1.7, -0.12), V(0.4, -1.35, 0.02) } do
		strap(
			forearm,
			"TesterCable",
			0.07 * k,
			before,
			point * k,
			if index == 4 then STEEL else hex("#3BA0FF")
		)
		before = point * k
	end
end

-- Label maker: yellow body, keys, a label comes out at the top
local function labeler(forearm: Part, k: number)
	local hold = at3(0.03 * k, -1.16 * k, -0.22 * k) * CFrame.Angles(-1.0, 0, 0)
	box(forearm, "Labeler", V(0.52, 0.7, 0.2) * k, hold, hex("#FFC531"))
	box(forearm, "LabelerSide", V(0.56, 0.26, 0.16) * k, hold * at3(0, -0.28 * k, 0), DARK)
	local screen =
		box(forearm, "LabelerScreen", V(0.38, 0.15, 0.21) * k, hold * at3(0, 0.2 * k, 0), hex("#CFE9D2"))
	screen.Material = Enum.Material.Neon
	for row = 0, 2 do
		for column = -1, 1 do
			box(
				forearm,
				"LabelerKey",
				V(0.09, 0.06, 0.22) * k,
				hold * at3(column * 0.13 * k, (0.04 - row * 0.1) * k, 0),
				if row == 2 and column == 1 then RED else hex("#3A424C")
			)
		end
	end
	local strip = box(forearm, "Label", V(0.2, 0.42, 0.02) * k, hold * at3(0.06 * k, 0.55 * k, 0), WHITE)
	writing(strip, "THIS")
end

-- Tape measure, half pulled out
local function tape(forearm: Part, k: number)
	local hold = at3(0.02 * k, -1.14 * k, -0.2 * k) * CFrame.Angles(-1.35, 0, 0)
	box(forearm, "Tape", V(0.24, 0.42, 0.42) * k, hold, hex("#F2B632"))
	rod(forearm, "TapeSide", 0.32 * k, 0.26 * k, hold * CFrame.Angles(0, 0, math.pi / 2), RED)
	box(forearm, "TapeBlade", V(0.15, 1.25, 0.02) * k, hold * at3(0, 0.8 * k, -0.17 * k), hex("#FFE27A"))
	for index = 0, 7 do
		box(
			forearm,
			"TapeLine",
			V(if index % 4 == 0 then 0.15 else 0.08, 0.015, 0.026) * k,
			hold * at3(0, (0.34 + index * 0.14) * k, -0.17 * k),
			if index % 4 == 0 then RED else DARK
		)
	end
	box(forearm, "TapeHook", V(0.17, 0.03, 0.12) * k, hold * at3(0, 1.43 * k, -0.14 * k), STEEL)
end

-- Closed laptop between arm and body
local function laptop(torso: Part, k: number)
	local hold = at3(-1.02 * k, 0.28 * k, -0.12 * k) * CFrame.Angles(0.12, 0, -0.1)
	box(torso, "Laptop", V(0.09, 0.78, 1.12) * k, hold, hex("#B9BEC5"))
	box(torso, "LaptopLine", V(0.1, 0.8, 0.02) * k, hold * at3(0, 0, -0.54 * k), DARK)
	box(torso, "LaptopSticker", V(0.1, 0.2, 0.2) * k, hold * at3(-0.005 * k, 0.1 * k, 0.1 * k), RED)
	box(
		torso,
		"LaptopSticker",
		V(0.1, 0.12, 0.26) * k,
		hold * at3(-0.005 * k, -0.18 * k, -0.2 * k),
		hex("#4FB6FF")
	)
end

local function tablet(forearm: Part, k: number)
	local hold = at3(0.22 * k, -1.12 * k, -0.2 * k) * CFrame.Angles(0.35, 0, 0)
	box(forearm, "Tablet", V(0.9, 0.62, 0.05) * k, hold, DARK)
	local screen =
		box(forearm, "TabletScreen", V(0.82, 0.54, 0.055) * k, hold * at3(0, 0, -0.002 * k), hex("#BFE3F7"))
	screen.Material = Enum.Material.Neon
	for row = 0, 2 do
		box(
			forearm,
			"TabletLine",
			V(0.5 - row * 0.1, 0.05, 0.06) * k,
			hold * at3((-0.08 - row * 0.05) * k, (0.14 - row * 0.14) * k, -0.003 * k),
			if row == 0 then RED else hex("#5B7C93")
		)
	end
end

-- A big calendar of the whole company under the left arm, with too many coloured tabs.
local function calendar(torso: Part, k: number)
	local hold = at3(-1.02 * k, 0.28 * k, -0.12 * k) * CFrame.Angles(0.12, 0, -0.1)
	box(torso, "Calendar", V(0.2, 0.92, 1.3) * k, hold, hex("#8C2437"))
	box(torso, "CalendarPages", V(0.15, 0.86, 1.32) * k, hold * at3(0.005 * k, 0.05 * k, 0), WHITE)
	box(torso, "CalendarLabel", V(0.21, 0.3, 0.62) * k, hold * at3(0, 0.12 * k, 0), WHITE)
	box(torso, "CalendarLine", V(0.22, 0.06, 0.44) * k, hold * at3(0, 0.17 * k, 0), DARK)
	for index, tone in { hex("#F5C542"), hex("#2FA36B"), hex("#4FB6FF"), RED } do
		box(
			torso,
			"CalendarTab",
			V(0.05, 0.12, 0.14) * k,
			hold * at3((index % 2) * 0.05 * k, 0.5 * k, (-0.62 + index * 0.24) * k),
			tone
		)
	end
end

local function calculator(forearm: Part, k: number)
	local hold = at3(0.03 * k, -1.16 * k, -0.2 * k) * CFrame.Angles(-1.0, 0, 0)
	box(forearm, "Calculator", V(0.42, 0.62, 0.1) * k, hold, hex("#2B3038"))
	local screen =
		box(forearm, "CalculatorScreen", V(0.34, 0.14, 0.11) * k, hold * at3(0, 0.2 * k, 0), hex("#BFF5D8"))
	screen.Material = Enum.Material.Neon
	for index = 0, 8 do
		box(
			forearm,
			"CalculatorKey",
			V(0.08, 0.07, 0.12) * k,
			hold * at3((index % 3 - 1) * 0.12 * k, (0.04 - index // 3 * 0.12) * k, 0),
			if index == 8 then RED else WHITE
		)
	end
end

local function ladle(forearm: Part, k: number)
	local hold = at3(0, -1.0 * k, -0.08 * k) * CFrame.Angles(-1.35, 0, 0)
	local metal = {
		rod(forearm, "LadleHandle", 0.08 * k, 1.1 * k, hold * at3(0, 0.4 * k, 0), STEEL),
		egg(forearm, "Ladle", V(0.42, 0.3, 0.42) * k, hold * at3(0, 0.98 * k, -0.14 * k), STEEL),
	}
	for _, part in metal do
		part.Material = Enum.Material.Metal
	end
	rod(forearm, "LadleGrip", 0.12 * k, 0.3 * k, hold * at3(0, -0.12 * k, 0), RED)
end

-- The skirt hangs on the hips, so it does not follow the legs: only for people who stand or walk slowly.
local function dress(root: Part, torso: Part, k: number, color: Color3)
	for step, size in { V(1.62, 0.5, 0.98), V(1.8, 0.5, 1.1), V(1.96, 0.5, 1.22), V(2.08, 0.4, 1.32) } do
		trunk(root, "Skirt", size * k, at3(0, (0.1 - (step - 1) * 0.42) * k, 0), color, Enum.Material.Fabric)
	end
	trunk(root, "Hem", V(2.1, 0.07, 1.34) * k, at3(0, -1.36 * k, 0), color:Lerp(DARK, 0.3))
	trunk(torso, "Sash", V(1.8, 0.2, 0.88) * k, at3(0, 0.12 * k, 0), color:Lerp(DARK, 0.35))
	for index = -3, 3 do -- a round collar
		ball(
			torso,
			"Collar",
			0.2 * k,
			at3(math.sin(index * 0.42) * 0.36 * k, 1.52 * k, -math.cos(index * 0.42) * 0.36 * k),
			WHITE
		)
	end
	box(torso, "Brooch", V(0.15, 0.15, 0.05) * k, at3(0.42 * k, 1.24 * k, -0.45 * k), RED)
	box(torso, "BroochHole", V(0.07, 0.07, 0.06) * k, at3(0.42 * k, 1.24 * k, -0.45 * k), WHITE)
end

local function glassesOnChain(torso: Part, k: number)
	for _, side in { -1, 1 } do
		local from, low = V(side * 0.32, 1.56, -0.3) * k, V(side * 0.2, 0.98, -0.5) * k
		strap(torso, "Chain", 0.035 * k, from, low, GOLD)
		rod(
			torso,
			"Lens",
			0.27 * k,
			0.03 * k,
			at3(side * 0.16 * k, 0.86 * k, -0.52 * k) * CFrame.Angles(math.pi / 2, 0, 0),
			GOLD
		)
		rod(
			torso,
			"Lens",
			0.2 * k,
			0.04 * k,
			at3(side * 0.16 * k, 0.86 * k, -0.52 * k) * CFrame.Angles(math.pi / 2, 0, 0),
			hex("#CFE8F0")
		)
	end
end

local function braces(torso: Part, k: number, color: Color3)
	for _, side in { -1, 1 } do
		box(torso, "Brace", V(0.13, 1.3, 0.05) * k, at3(side * 0.42 * k, 0.6 * k, -0.445 * k), color)
		strap(
			torso,
			"Brace",
			0.12 * k,
			V(side * 0.42, 1.24, -0.45) * k,
			V(side * 0.36, 1.58, -0.12) * k,
			color
		)
		box(torso, "Clip", V(0.16, 0.12, 0.07) * k, at3(side * 0.42 * k, 0.04 * k, -0.45 * k), GOLD)
		box(torso, "Brace", V(0.13, 1.5, 0.05) * k, at3(side * 0.3 * k, 0.75 * k, 0.45 * k), color)
	end
end

local function bowTie(torso: Part, k: number, color: Color3)
	for _, side in { -1, 1 } do
		egg(
			torso,
			"Bow",
			V(0.32, 0.22, 0.12) * k,
			at3(side * 0.16 * k, 1.47 * k, -0.47 * k) * CFrame.Angles(0, 0, side * 0.25),
			color
		)
	end
	ball(torso, "BowKnot", 0.13 * k, at3(0, 1.47 * k, -0.5 * k), color:Lerp(DARK, 0.3))
end

local function chefClothes(torso: Part, head: Part, k: number)
	local cream, fabric = hex("#FBFAF6"), Enum.Material.Fabric
	box(torso, "Apron", V(1.2, 1.1, 0.07) * k, at3(0, 0.62 * k, -0.47 * k), cream).Material = fabric
	box(torso, "Apron", V(1.5, 1.0, 0.06) * k, at3(0, -0.42 * k, -0.53 * k) * CFrame.Angles(0.1, 0, 0), cream).Material =
		fabric
	trunk(torso, "ApronBelt", V(1.82, 0.12, 0.92) * k, at3(0, 0.1 * k, 0), RED)
	box(torso, "Mark", V(0.44, 0.44, 0.04) * k, at3(0, 0.72 * k, -0.5 * k), RED)
	box(torso, "Mark", V(0.2, 0.2, 0.05) * k, at3(0, 0.72 * k, -0.505 * k), cream)
	box(torso, "Towel", V(0.34, 0.66, 0.06) * k, at3(0.52 * k, -0.24 * k, -0.6 * k), RED).Material = fabric
	for _, side in { -1, 1 } do
		strap(
			torso,
			"ApronStrap",
			0.09 * k,
			V(side * 0.5, 1.12, -0.46) * k,
			V(side * 0.3, 1.6, -0.2) * k,
			cream:Lerp(DARK, 0.1)
		)
	end
	-- the hat: a band and five clouds
	rod(head, "HatBand", 1.24 * k, 0.46 * k, at3(0, 0.68 * k, 0.08 * k), WHITE)
	for index = 0, 4 do
		local turn = index * math.pi * 0.4
		ball(
			head,
			"HatCloud",
			0.78 * k,
			at3(math.sin(turn) * 0.38 * k, 1.1 * k, (math.cos(turn) * 0.38 + 0.08) * k),
			if index % 2 == 0 then WHITE else hex("#E9EBEE")
		)
	end
	ball(head, "HatCloud", 0.86 * k, at3(0, 1.26 * k, 0.08 * k), WHITE)
	-- the biggest smile of the company
	egg(head, "Grin", V(0.44, 0.2, 0.1) * k, at3(0, -0.27 * k, -0.53 * k), hex("#5A2A25"))
	egg(head, "Teeth", V(0.36, 0.1, 0.1) * k, at3(0, -0.245 * k, -0.545 * k), WHITE)
end

-- Cloth apron with a wide pocket (a wooden spoon and a whisk look out of it) and a scarf in the hair
local function kitchenApron(torso: Part, head: Part, k: number, color: Color3)
	local fabric, soft = Enum.Material.Fabric, color:Lerp(WHITE, 0.25)
	box(torso, "Apron", V(1.18, 1.12, 0.07) * k, at3(0, 0.62 * k, -0.47 * k), color).Material = fabric
	box(
		torso,
		"Apron",
		V(1.5, 1.05, 0.06) * k,
		at3(0, -0.42 * k, -0.53 * k) * CFrame.Angles(0.1, 0, 0),
		color
	).Material =
		fabric
	box(
		torso,
		"ApronHem",
		V(1.5, 0.1, 0.07) * k,
		at3(0, -0.88 * k, -0.585 * k) * CFrame.Angles(0.1, 0, 0),
		WHITE
	)
	trunk(torso, "ApronBelt", V(1.82, 0.12, 0.92) * k, at3(0, 0.1 * k, 0), color:Lerp(DARK, 0.25))
	box(torso, "ApronPocket", V(0.95, 0.42, 0.05) * k, at3(0, -0.28 * k, -0.57 * k), soft)
	rod(torso, "Spoon", 0.07 * k, 0.42 * k, at3(-0.22 * k, 0.04 * k, -0.56 * k), hex("#C89B6A"))
	egg(torso, "Spoon", V(0.19, 0.25, 0.07) * k, at3(-0.22 * k, 0.3 * k, -0.56 * k), hex("#C89B6A"))
	rod(torso, "Whisk", 0.06 * k, 0.3 * k, at3(0.24 * k, 0 * k, -0.56 * k), RED)
	egg(torso, "Whisk", V(0.18, 0.3, 0.12) * k, at3(0.24 * k, 0.26 * k, -0.56 * k), STEEL)
	for _, side in { -1, 1 } do
		strap(
			torso,
			"ApronStrap",
			0.1 * k,
			V(side * 0.5, 1.13, -0.46) * k,
			V(side * 0.3, 1.6, -0.2) * k,
			color
		)
	end
	-- the scarf: a band over the hair with a knot on top
	for index = -4, 4 do
		local turn = index * 0.36
		egg(
			head,
			"HeadScarf",
			V(0.36, 0.22, 0.4) * k,
			at3(math.sin(turn) * 0.72 * k, (0.12 + math.cos(turn) * 0.62) * k, -0.2 * k)
				* CFrame.Angles(0, 0, -turn),
			if index % 2 == 0 then color else soft
		)
	end
	for _, side in { -1, 1 } do
		egg(
			head,
			"HeadScarf",
			V(0.34, 0.2, 0.18) * k,
			at3(side * 0.17 * k, 0.94 * k, -0.24 * k) * CFrame.Angles(0, 0, side * 0.6),
			color
		)
	end
end

-- For everything that has a lock
local function keyRing(torso: Part, k: number)
	local at = at3(-0.62 * k, -0.12 * k, -0.52 * k)
	for index = 0, 7 do
		local turn = at * CFrame.Angles(0, 0, index * math.pi / 4)
		box(torso, "KeyRing", V(0.13, 0.035, 0.035) * k, turn * at3(0, 0.15 * k, 0), STEEL)
	end
	for index = -2, 2 do
		local hang = at * at3(index * 0.045 * k, -0.15 * k, -0.02 * k) * CFrame.Angles(0, 0, index * 0.28)
		local tone = if index % 2 == 0 then GOLD else STEEL
		rod(torso, "Key", 0.045 * k, 0.32 * k, hang * at3(0, -0.15 * k, 0), tone)
		box(torso, "Key", V(0.1, 0.09, 0.03) * k, hang * at3(0.04 * k, -0.28 * k, 0), tone)
	end
end

local function nameTag(head: Part, role: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Role"
	gui.Size = UDim2.fromOffset(180, 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
	gui.MaxDistance = 45
	gui.LightInfluence = 0
	local pill = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 28),
		BackgroundTransparency = 0.15,
		radius = 14,
		Parent = gui,
	})
	UIKit.label({
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 28),
		TextSize = UIKit.sizes.small,
		TextWrapped = false,
		Text = "  " .. role .. "  ",
		bold = true,
		Parent = pill,
	})
	gui.Parent = head
end

-- The goblin ----------------------------------------------------------------------------------

local function goblinHead(head: Part, k: number, look: Look)
	local skin, dark = look.skin, look.skin:Lerp(DARK, 0.25)
	for _, side in { -1, 1 } do
		-- long ears, three pieces that get thinner
		local ear = at3(side * 0.5 * k, 0.1 * k, 0.05 * k) * CFrame.Angles(0, side * -0.25, side * 0.32)
		egg(head, "Ear", V(0.72, 0.42, 0.18) * k, ear * at3(side * 0.24 * k, 0, 0), skin)
		egg(head, "Ear", V(0.8, 0.27, 0.13) * k, ear * at3(side * 0.62 * k, 0.05 * k, 0), skin)
		egg(head, "Ear", V(0.5, 0.13, 0.09) * k, ear * at3(side * 0.98 * k, 0.1 * k, 0), skin)
		egg(
			head,
			"EarInside",
			V(0.62, 0.2, 0.1) * k,
			ear * at3(side * 0.34 * k, 0, -0.06 * k),
			hex("#C98A6A")
		)
		egg(head, "Cheek", V(0.36, 0.28, 0.26) * k, at3(side * 0.3 * k, -0.17 * k, -0.42 * k), skin)
		egg(head, "Tusk", V(0.08, 0.17, 0.08) * k, at3(side * 0.17 * k, -0.25 * k, -0.55 * k), WHITE)
	end
	rod(
		head,
		"EarRing",
		0.17 * k,
		0.05 * k,
		at3(1.12 * k, 0.24 * k, -0.02 * k) * CFrame.Angles(math.pi / 2, 0, 0),
		GOLD
	)
	egg(
		head,
		"Nose",
		V(0.26, 0.26, 0.52) * k,
		at3(0, -0.07 * k, -0.68 * k) * CFrame.Angles(-0.25, 0, 0),
		dark
	)
	egg(head, "Chin", V(0.46, 0.26, 0.34) * k, at3(0, -0.52 * k, -0.3 * k), skin)
	-- hair of a hero, blown back by a wind that is not there
	for index = 0, 5 do
		local tuft = at3(0, (0.56 - index * 0.055) * k, (-0.28 + index * 0.17) * k)
			* CFrame.Angles(0.75 + index * 0.13, 0, 0)
		egg(
			head,
			"Mane",
			V(0.3, 0.74 - index * 0.03, 0.26) * k,
			tuft * at3(0, 0.16 * k, 0),
			look.hair or DARK
		)
	end
	-- goggles on the forehead
	rod(
		head,
		"Goggles",
		1.12 * k,
		0.12 * k,
		at3(0, 0.36 * k, 0.03 * k) * CFrame.Angles(-0.12, 0, 0),
		LEATHER_DARK
	)
	for _, side in { -1, 1 } do
		local lens = at3(side * 0.22 * k, 0.41 * k, -0.5 * k) * CFrame.Angles(math.pi / 2 - 0.35, 0, 0)
		rod(head, "GogglesRim", 0.36 * k, 0.17 * k, lens, GOLD)
		local glass = rod(head, "Lens", 0.26 * k, 0.19 * k, lens, RUNE)
		glass.Material = Enum.Material.Neon
	end
end

local function goblinArmour(torso: Part, k: number)
	-- leather chest with a red scarf and golden studs
	egg(torso, "ChestPlate", V(1.5, 1.05, 0.55) * k, at3(0, 0.95 * k, -0.22 * k), LEATHER:Lerp(DARK, 0.15))
	strap(torso, "Strap", 0.13 * k, V(-0.72, 1.4, -0.36) * k, V(0.7, 0.3, -0.45) * k, LEATHER_DARK)
	rod(
		torso,
		"Emblem",
		0.42 * k,
		0.08 * k,
		at3(0, 0.98 * k, -0.52 * k) * CFrame.Angles(math.pi / 2, 0, 0),
		GOLD
	)
	rod(
		torso,
		"Emblem",
		0.3 * k,
		0.1 * k,
		at3(0, 0.98 * k, -0.52 * k) * CFrame.Angles(math.pi / 2, 0, 0),
		RED
	)
	rod(
		torso,
		"Emblem",
		0.15 * k,
		0.12 * k,
		at3(0, 0.98 * k, -0.52 * k) * CFrame.Angles(math.pi / 2, 0, 0),
		LEATHER_DARK
	)
	egg(torso, "Scarf", V(1.3, 0.4, 1.05) * k, at3(0, 1.5 * k, -0.02 * k), RED)
	egg(torso, "ScarfKnot", V(0.3, 0.24, 0.2) * k, at3(0.3 * k, 1.42 * k, -0.48 * k), RED:Lerp(DARK, 0.15))
	trunk(torso, "Belt", V(1.86, 0.28, 0.94) * k, at3(0, 0.05 * k, 0), LEATHER_DARK)
	box(torso, "Buckle", V(0.42, 0.36, 0.08) * k, at3(0, 0.05 * k, -0.48 * k), GOLD)
	box(torso, "Buckle", V(0.24, 0.18, 0.1) * k, at3(0, 0.05 * k, -0.48 * k), LEATHER_DARK)
	for index, x in { -0.68, -0.4, 0.42, 0.7 } do
		egg(torso, "Pouch", V(0.28, 0.38, 0.26) * k, at3(x * k, -0.08 * k, -0.46 * k), LEATHER)
		rod(
			torso,
			"Tool",
			0.07 * k,
			0.34 * k,
			at3(x * k, 0.2 * k, -0.5 * k),
			({ STEEL, RED, GOLD, STEEL })[index]
		)
	end
	for _, side in { -1, 1 } do
		-- shoulder plates with a golden edge
		egg(
			torso,
			"ShoulderEdge",
			V(0.94, 0.62, 1.0) * k,
			at3(side * 0.95 * k, 1.36 * k, 0) * CFrame.Angles(0, 0, side * -0.4),
			GOLD
		)
		egg(
			torso,
			"Shoulder",
			V(0.9, 0.66, 0.94) * k,
			at3(side * 0.95 * k, 1.42 * k, 0) * CFrame.Angles(0, 0, side * -0.4),
			hex("#7C848E")
		)
		egg(
			torso,
			"ShoulderSpike",
			V(0.2, 0.44, 0.2) * k,
			at3(side * 1.06 * k, 1.8 * k, 0) * CFrame.Angles(0, 0, side * -0.4),
			GOLD
		)
	end
end

local function cape(part: Part, k: number, royal: boolean)
	-- folds next to each other, wider towards the floor
	for index = -3, 3 do
		local tone = if index % 2 == 0 then RED else RED:Lerp(DARK, 0.22)
		egg(
			part,
			"Cape",
			V(0.46, 3.3 - math.abs(index) * 0.1, 0.2) * k,
			at3(index * 0.29 * k, -1.5 * k, (0.06 + math.abs(index % 2) * 0.05) * k)
				* CFrame.Angles(0, 0, index * 0.05),
			tone
		)
		if royal then
			-- golden hem, and a collar of light fur
			local hem = at3(index * 0.29 * k, -1.5 * k, (0.06 + math.abs(index % 2) * 0.05) * k)
				* CFrame.Angles(0, 0, index * 0.05)
			egg(part, "CapeHem", V(0.44, 0.24, 0.24) * k, hem * at3(0, -1.42 * k, 0), GOLD)
			egg(
				part,
				"Fur",
				V(0.44, 0.4, 0.4) * k,
				at3(index * 0.27 * k, (0.1 - math.abs(index) * 0.02) * k, (0.02 - math.abs(index) * 0.06) * k),
				if index % 2 == 0 then hex("#F3EEE2") else hex("#DDD5C4")
			)
		end
	end
end

-- Crown with rune gems; returns what glows.
local function crown(head: Part, k: number): { BasePart }
	local gems: { BasePart } = {}
	local at = at3(0, 0.66 * k, 0.1 * k) * CFrame.Angles(0.08, 0, 0.05)
	rod(head, "Crown", 1.02 * k, 0.2 * k, at, GOLD).Material = Enum.Material.Metal
	rod(head, "CrownEdge", 1.08 * k, 0.06 * k, at * at3(0, -0.09 * k, 0), hex("#B9861F"))
	rod(head, "CrownInside", 0.9 * k, 0.21 * k, at, hex("#7A1530"))
	for index = 0, 7 do
		local spot = at * CFrame.Angles(0, index * math.pi / 4, 0) * at3(0, 0, -0.47 * k)
		local high = if index % 2 == 0 then 0.42 else 0.28
		local spike = box(head, "CrownSpike", V(0.17, high, 0.06) * k, spot * at3(0, high / 2 * k, 0), GOLD)
		spike.Material = Enum.Material.Metal
		if index % 2 == 0 then
			local gem = ball(head, "CrownGem", 0.14 * k, spot * at3(0, (high + 0.05) * k, 0), RUNE)
			gem.Material, gem.CastShadow = Enum.Material.Neon, false
			table.insert(gems, gem)
		end
	end
	local stone = box(
		head,
		"CrownStone",
		V(0.2, 0.2, 0.08) * k,
		at * at3(0, 0.02 * k, -0.51 * k) * CFrame.Angles(0, 0, math.pi / 4),
		RED
	)
	stone.Material = Enum.Material.Neon
	return gems
end

-- Small rune stones that float around him on a turning joint.
local function halo(part: Part, k: number): { BasePart }
	part.Transparency = 1
	part.CastShadow = false
	local stones: { BasePart } = {}
	for index = 0, 4 do
		local spot = CFrame.Angles(0, index * math.pi * 0.4, 0)
			* at3(0, (0.5 + (index % 2) * 0.55) * k, -1.75 * k)
			* CFrame.Angles(0.4, 0.3, math.pi / 4)
		local stone = box(part, "RuneStone", V(0.2, 0.2, 0.09) * k, spot, RUNE)
		stone.Material, stone.CastShadow = Enum.Material.Neon, false
		table.insert(stones, stone)
	end
	return stones
end

-- Handle, neon blade and three rune rings; returns what glows.
local function runeScrewdriver(forearm: Part, k: number): ({ BasePart }, PointLight)
	local hand = at3(0, -1.08 * k, -0.06 * k) * CFrame.Angles(-0.3, 0, 0)
	rod(forearm, "Handle", 0.34 * k, 0.72 * k, hand * at3(0, 0.05 * k, 0), RED)
	for ring = -1, 1 do
		rod(forearm, "Grip", 0.37 * k, 0.06 * k, hand * at3(0, (0.05 + ring * 0.2) * k, 0), DARK)
	end
	ball(forearm, "Pommel", 0.36 * k, hand * at3(0, 0.46 * k, 0), GOLD)
	rod(forearm, "Guard", 0.5 * k, 0.12 * k, hand * at3(0, -0.38 * k, 0), GOLD)
	local glowing: { BasePart } = {}
	local shaft = rod(forearm, "RuneShaft", 0.15 * k, 1.6 * k, hand * at3(0, -1.2 * k, 0), RUNE)
	table.insert(glowing, shaft)
	table.insert(glowing, box(forearm, "Blade", V(0.32, 0.4, 0.08) * k, hand * at3(0, -2.12 * k, 0), RUNE))
	for rune = 0, 2 do
		local spot = hand * at3(0, -(0.72 + rune * 0.45) * k, 0)
		table.insert(glowing, rod(forearm, "Rune", 0.34 * k, 0.06 * k, spot, hex("#C9FFF8")))
	end
	for _, part in glowing do
		part.Material = Enum.Material.Neon
		part.CastShadow = false
	end
	local glow = Instance.new("PointLight")
	glow.Color = RUNE
	glow.Range = 7
	glow.Brightness = 1.4
	glow.Shadows = false
	glow.Parent = shaft
	return glowing, glow
end

-- Putting a person together ---------------------------------------------------------------------

local function build(id: string, look: Look, home: CFrame, mode: string): Person
	local k = look.scale or 1
	local goblin = look.goblin == true
	local model = Instance.new("Model")
	model.Name = id
	local fabric = Enum.Material.Fabric

	local root = newPart(model, "Root", V(1.5, 0.75, 0.86) * k, look.trousers)
	round(root)
	root.Material = fabric
	root.Anchored = true
	root.CFrame = home

	local joints: { [string]: Joint } = {}
	-- the part of a joint is a ball in the joint itself, everything else of the limb is stuck to it
	local function joint(name: string, base: BasePart, at: CFrame, width: number, color: Color3): Part
		local part = newPart(model, name, Vector3.one * width * k, color)
		part.Shape = Enum.PartType.Ball
		local motor = Instance.new("Motor6D")
		motor.Part0 = base
		motor.Part1 = part
		motor.C0 = at
		motor.Parent = part
		joints[name] = { motor = motor, base = at, now = Vector3.zero }
		return part
	end

	local torso = joint("Torso", root, at3(0, 0.2 * k, 0), 0.8, look.shirt)
	local cloth = if goblin then Enum.Material.Leather else fabric
	trunk(torso, "Body", V(1.76, 1.36, 0.84) * k, at3(0, 0.62 * k, 0), look.shirt, cloth)
	egg(torso, "Chest", V(1.98, 0.86, 0.93) * k, at3(0, 1.2 * k, 0), look.shirt).Material = cloth
	rod(torso, "Neck", 0.44 * k, 0.5 * k, at3(0, 1.72 * k, 0), look.skin)

	for name, side in SIDES do
		local sleeve = if goblin then look.skin else look.shirt
		local arm = joint("Arm" .. name, torso, at3(side * 0.88 * k, 1.2 * k, 0), 0.55, look.shirt)
		rod(arm, "Sleeve", 0.52 * k, 0.86 * k, at3(0, -0.45 * k, 0), sleeve).Material = if goblin
			then Enum.Material.SmoothPlastic
			else fabric
		local fore = joint("Fore" .. name, arm, at3(0, -0.9 * k, 0), 0.5, sleeve)
		local lower = rod(fore, "Sleeve", 0.45 * k, 0.72 * k, at3(0, -0.36 * k, 0), sleeve)
		lower.Material = if goblin then Enum.Material.SmoothPlastic else fabric
		rod(
			fore,
			"Cuff",
			0.49 * k,
			0.14 * k,
			at3(0, -0.74 * k, 0),
			if goblin then GOLD else look.shirt:Lerp(DARK, 0.4)
		)
		if goblin then
			rod(fore, "Gauntlet", 0.54 * k, 0.42 * k, at3(0, -0.5 * k, 0), LEATHER_DARK)
		end
		local hand = look.gloves or look.skin
		if look.gloves then
			rod(fore, "GloveCuff", 0.52 * k, 0.2 * k, at3(0, -0.78 * k, 0), look.gloves:Lerp(DARK, 0.25))
		end
		egg(fore, "Hand", V(0.36, 0.46, 0.42) * k, at3(0, -0.98 * k, 0), hand)
		egg(
			fore,
			"Thumb",
			V(0.15, 0.27, 0.16) * k,
			at3(side * -0.17 * k, -0.93 * k, -0.13 * k) * CFrame.Angles(0.4, 0, side * -0.3),
			hand
		)

		local shoe = if goblin then LEATHER_DARK else DARK
		local leg = joint("Leg" .. name, root, at3(side * 0.37 * k, -0.1 * k, 0), 0.72, look.trousers)
		rod(leg, "Trousers", 0.66 * k, 1.1 * k, at3(0, -0.57 * k, 0), look.trousers).Material = fabric
		local shin = joint("Shin" .. name, leg, at3(0, -1.15 * k, 0), 0.6, look.trousers)
		rod(shin, "Trousers", 0.55 * k, 1.02 * k, at3(0, -0.52 * k, 0), look.trousers).Material = fabric
		egg(shin, "Shoe", V(0.6, 0.52, 1.12) * k, at3(0, -1.26 * k, -0.17 * k), shoe)
		egg(shin, "Sole", V(0.62, 0.2, 1.16) * k, at3(0, -1.4 * k, -0.17 * k), if goblin then GOLD else WHITE)
		if goblin then
			rod(shin, "Boot", 0.66 * k, 0.62 * k, at3(0, -0.88 * k, 0), LEATHER_DARK)
			rod(shin, "BootEdge", 0.7 * k, 0.1 * k, at3(0, -0.58 * k, 0), GOLD)
		end
	end

	-- the head turns around the neck, so its joint sits below its middle
	local headScale = if goblin then 1.22 else 1
	local head = newPart(model, "Head", HEAD * k * headScale, look.skin)
	round(head)
	local neck = at3(0, 1.8 * k, 0)
	local motor = Instance.new("Motor6D")
	motor.Part0 = torso
	motor.Part1 = head
	motor.C0 = neck
	motor.C1 = at3(0, -0.5 * k * headScale, 0)
	motor.Parent = head
	joints.Head = { motor = motor, base = neck, now = Vector3.zero }

	local features = face(head, k * headScale, look)
	local runes: { BasePart } = {}
	local glow: PointLight? = nil
	if goblin then
		goblinHead(head, k * headScale, look)
		goblinArmour(torso, k)
		cape(joint("Cape", torso, at3(0, 1.45 * k, 0.5 * k), 0.3, RED), k, look.crown == true)
		runes, glow = runeScrewdriver(joints.ForeR.motor.Part1 :: Part, k)
		if look.crown then
			for _, gem in crown(head, k * headScale) do
				table.insert(runes, gem)
			end
			for _, stone in halo(joint("Halo", torso, at3(0, 0, 0), 0.2, RUNE), k) do
				table.insert(runes, stone)
			end
			if glow then
				glow.Range = 11
			end
		end
	else
		if look.hair then
			hair(head, k, look.hair, look.hairStyle or "short")
			if look.beard then
				beard(head, k, look.hair:Lerp(DARK, 0.1))
				if look.apron then -- the blacksmith has more of it
					egg(head, "Beard", V(0.86, 0.8, 0.56) * k, at3(0, -0.66 * k, -0.3 * k), look.hair)
				end
			end
		end
		rod(torso, "Shirt", 0.6 * k, 0.2 * k, at3(0, 1.56 * k, -0.02 * k), look.under or WHITE)
		if look.dress then
			dress(root, torso, k, look.shirt)
		elseif look.hood then
			hoodie(torso, k, look.shirt)
		elseif look.vest then
			waistcoat(torso, k, look.vest, look.shirt)
		elseif look.staff then
			jacket(torso, k, look.shirt)
			chestMark(torso, k, look.shirt)
		else
			-- a shirt with a collar and buttons
			for _, side in { -1, 1 } do
				box(
					torso,
					"Collar",
					V(0.3, 0.13, 0.1) * k,
					at3(side * 0.17 * k, 1.56 * k, -0.36 * k) * CFrame.Angles(0.5, side * -0.3, side * 0.5),
					look.under or WHITE
				)
			end
			for index = 0, 3 do
				ball(torso, "Button", 0.055 * k, at3(0, (0.2 + index * 0.24) * k, -0.425 * k), WHITE)
			end
			trunk(torso, "Belt", V(1.8, 0.16, 0.88) * k, at3(0, -0.04 * k, 0), DARK)
		end
		if look.overall then
			overall(torso, k, look.overall)
		elseif look.apron then
			apron(torso, k, look.apron)
		elseif look.chef then
			chefClothes(torso, head, k)
		elseif look.kitchen then
			kitchenApron(torso, head, k, look.kitchen)
		elseif not look.chain then
			lanyard(torso, k)
		end
		if look.chain then
			glassesOnChain(torso, k)
		end
		if look.braces then
			braces(torso, k, look.braces)
		end
		if look.bow then
			bowTie(torso, k, look.bow)
		end
		if look.scarf then
			scarf(torso, k, look.scarf)
		end
		if look.goggles then
			goggles(head, k)
		end
		if look.screwdriver then
			screwdriver(head, k)
		end
		if look.muffs then
			muffs(head, k, look.muffs, look.helmet ~= nil)
		end
		if look.helmet then
			helmet(head, k, look.helmet)
		elseif look.beanie then
			beanie(head, k, look.beanie)
		end
		if look.glasses then
			glasses(head, k)
		elseif look.rims then
			bigGlasses(head, k, look.rims)
		end
		if look.moustache and look.hair then
			moustache(head, k, look.hair)
		end
		if look.pencil then
			pencil(head, k)
		end
		if look.keys then
			keyRing(torso, k)
		end
		if look.headset then
			headset(head, k)
		elseif look.neckset then
			neckset(torso, k)
		end
		if look.cap then
			cap(head, k, look.cap)
		end
		if look.radio then
			radio(torso, k)
		end
		if look.prop == "cup" then
			cup(joints.ForeR.motor.Part1 :: Part, k, look.tea == true)
		elseif look.prop == "can" then
			can(joints.ForeR.motor.Part1 :: Part, k)
		elseif look.prop == "tester" then
			tester(joints.ForeR.motor.Part1 :: Part, k)
		elseif look.prop == "labeler" then
			labeler(joints.ForeR.motor.Part1 :: Part, k)
		elseif look.prop == "tape" then
			tape(joints.ForeR.motor.Part1 :: Part, k)
		elseif look.prop == "laptop" then
			laptop(torso, k)
		elseif look.prop == "calendar" then
			calendar(torso, k)
		elseif look.prop == "calculator" then
			calculator(joints.ForeR.motor.Part1 :: Part, k)
		elseif look.prop == "ladle" then
			ladle(joints.ForeR.motor.Part1 :: Part, k)
		elseif look.prop == "tablet" then
			tablet(joints.ForeL.motor.Part1 :: Part, k)
		end
	end
	if Npc.roles[id] then
		nameTag(head, Npc.roles[id])
	end

	if mode == "stand" or mode == "hero" then
		-- an unseen block, so nobody walks through; it stays still while the body turns
		local blocker = newPart(model, "Blocker", V(1.8, 5 * k, 1.4), DARK)
		blocker.Transparency = 1
		blocker.CastShadow = false
		blocker.Anchored = true
		blocker.CanCollide = true
		blocker.CFrame = home * at3(0, (2.5 - HIPS) * k, 0)
	end

	model.PrimaryPart = root
	model.Parent = folder
	return {
		id = id,
		root = root,
		home = home,
		k = k,
		yaw = 0,
		joints = joints,
		eyes = features.lids,
		smile = features.smile,
		mouth = features.mouth,
		mouthMesh = features.mesh,
		blinkAt = 0,
		shut = false,
		talking = false,
		phase = math.random() * 6,
		mode = mode,
		prop = SAME_HOLD[look.prop or ""] or look.prop,
		walk = nil,
		glow = glow,
		runes = runes,
		waited = 0,
	}
end

-- Movement ------------------------------------------------------------------------------------

local ZERO = Vector3.zero

local function standing(pose: Pose, person: Person, t: number)
	local shift = math.sin(t * 0.45)
	pose.Torso = V(0.01 * math.sin(t * 0.6), 0.03 * math.sin(t * 0.31), 0.014 * shift)
	pose.ArmL, pose.ForeL = V(0.05 + 0.03 * math.sin(t * 0.8), 0, -0.11), V(0.22, 0, 0)
	pose.ArmR, pose.ForeR = V(0.05 + 0.03 * math.sin(t * 0.8 + 1), 0, 0.11), V(0.22, 0, 0)
	pose.LegL, pose.LegR = V(0.02, 0.12, -0.05), V(0.02, -0.12, 0.05)
	pose.ShinL, pose.ShinR = V(-0.03, 0, 0), V(-0.03, 0, 0)
	if person.prop == "cup" then
		-- holds the cup, and now and then takes a sip
		local sip = math.clamp((math.sin(t * 0.42) - 0.86) / 0.08, 0, 1)
		pose.ArmR = V(0.3 + 1.2 * sip, 0.12 + 0.6 * sip, 0.12 - 0.08 * sip)
		pose.ForeR = V(1.32 + 0.5 * sip, 0, 0)
		pose.Head = V(0.16 * sip, 0, 0)
	elseif person.prop == "tablet" then
		pose.ArmL, pose.ForeL = V(0.38, 0, -0.1), V(1.35, 0, 0.35)
		-- a finger moves over the screen
		local tap = math.max(math.sin(t * 0.7), 0)
		pose.ArmR = V(0.42 * tap + 0.05, 0, 0.11 - 0.06 * tap)
		pose.ForeR = V(0.22 + 1.3 * tap + 0.06 * math.sin(t * 5) * tap, 0, -0.6 * tap)
		pose.Head = V(-0.16 * tap, 0.1 * tap, 0)
	elseif person.prop == "tester" then
		-- looks at the little screen, then up again
		local read = math.clamp(math.sin(t * 0.5) * 3, 0, 1)
		pose.ArmR, pose.ForeR = V(0.35 + 0.15 * read, 0, 0.06), V(1.2 + 0.1 * read, 0, -0.35)
		pose.ArmL, pose.ForeL =
			V(0.4 + 0.1 * read, 0, -0.04), V(1.0 + 0.06 * math.sin(t * 2.3) * read, 0, 0.45)
		pose.Head = V(-0.3 * read, -0.12 * read, 0)
	elseif person.prop == "laptop" then
		pose.ArmL, pose.ForeL = V(0.08, 0, -0.32), V(0.62, 0, 0.5)
	end
end

local function atDesk(pose: Pose, _person: Person, t: number)
	-- types in bursts, reads in between
	local busy = math.clamp(math.sin(t * 0.55) * 4 + 1.5, 0, 1)
	pose.Torso = V(-0.07 - 0.02 * math.sin(t * 0.35), 0, 0)
	for name, side in SIDES do
		local key = math.sin(t * 15 + side * 1.3) * math.sin(t * 6.1 + side) * busy
		pose["Arm" .. name] = V(0.66 + 0.02 * key, 0, side * 0.1)
		pose["Fore" .. name] = V(0.96 + 0.07 * key, 0, side * -0.28)
		pose["Leg" .. name] = V(1.3, 0, side * 0.08)
		pose["Shin" .. name] = V(-1.22, 0, 0)
	end
	pose.Head = V(-0.12 - 0.05 * busy, 0.26 * math.clamp(math.sin(t * 0.33) * 3, -1, 1), 0)
end

local function walking(pose: Pose, person: Person, t: number)
	local phase = t * WALK_SPEED * 1.45
	local swing = math.sin(phase)
	for name, side in SIDES do
		local leg = swing * side
		pose["Leg" .. name] = V(0.48 * leg, 0, 0)
		pose["Shin" .. name] = V(-0.12 - 0.62 * math.max(math.cos(phase) * side, 0), 0, 0)
		pose["Arm" .. name] = V(-0.4 * leg, 0, side * 0.1)
		pose["Fore" .. name] = V(0.4, 0, 0)
	end
	pose.Torso = V(-0.05, 0.07 * swing, 0)
	if person.prop == "cup" then
		pose.ArmR, pose.ForeR = V(0.3, 0, 0.1), V(1.3, 0, -0.2)
	elseif person.prop == "tablet" then
		pose.ArmL, pose.ForeL = V(0.38, 0, -0.1), V(1.35, 0, 0.35)
		pose.Head = V(-0.25, 0.1, 0)
	end
end

local function heroic(pose: Pose, _person: Person, t: number)
	local breath = math.sin(t * 1.5)
	pose.Torso = V(0.07 + 0.015 * breath, -0.08, 0)
	pose.Head = V(0.08, 0.06 * math.sin(t * 0.4), 0)
	-- left fist on the hip, right hand up with the screwdriver
	pose.ArmL, pose.ForeL = V(-0.35, 0, -0.85), V(0.5, 0, 1.55)
	pose.ArmR = V(1.75 + 0.05 * math.sin(t * 0.9), 0, 0.42)
	pose.ForeR = V(0.95 + 0.04 * breath, 0, 0)
	pose.LegL, pose.LegR = V(0.05, 0.3, -0.2), V(-0.02, -0.3, 0.2)
	pose.ShinL, pose.ShinR = V(-0.05, 0, 0.06), V(-0.05, 0, -0.06)
	pose.Cape = V(-0.13 - 0.05 * math.sin(t * 1.1), 0, 0.04 * math.sin(t * 0.7))
end

-- The goblin on his own floor: three poses of a legend, slowly one after the other.
local GLORY: { Pose } = {
	{ -- the screwdriver up in the light
		ArmL = V(-0.35, 0, -0.85),
		ForeL = V(0.5, 0, 1.55),
		ArmR = V(2.35, 0, 0.3),
		ForeR = V(0.45, 0, 0),
		Head = V(0.2, -0.1, 0),
		Torso = V(0.1, -0.08, 0),
	},
	{ -- shows a server where it stands
		ArmL = V(-0.35, 0, -0.85),
		ForeL = V(0.5, 0, 1.55),
		ArmR = V(1.45, 0.25, 0.25),
		ForeR = V(0.15, 0, 0),
		Head = V(0, 0.2, 0),
		Torso = V(0.02, 0.18, 0),
	},
	{ -- both hands low and wide, he listens to the fans
		ArmL = V(0.25, 0, -0.5),
		ForeL = V(0.75, 0, -0.2),
		ArmR = V(0.3, 0, 0.5),
		ForeR = V(0.95, 0, 0.3),
		Head = V(-0.08, -0.35, 0.12),
		Torso = V(0.04, -0.12, 0),
	},
}
local function glorious(pose: Pose, _person: Person, t: number)
	local turn = t / 7 % #GLORY
	local index = math.floor(turn)
	local share = math.clamp((turn - index - 0.78) / 0.22, 0, 1)
	share = share * share * (3 - 2 * share)
	local from, to = GLORY[index + 1], GLORY[(index + 1) % #GLORY + 1]
	for name, value in from do
		pose[name] = value:Lerp(to[name], share)
	end
	local breath = math.sin(t * 1.5)
	pose.Torso += V(0.015 * breath, 0.03 * math.sin(t * 0.37), 0.02 * math.sin(t * 0.5))
	pose.Head += V(0.02 * breath, 0.09 * math.sin(t * 0.43), 0)
	pose.ArmR += V(0.05 * math.sin(t * 0.9), 0, 0.03 * math.sin(t * 1.3))
	pose.ForeR += V(0.04 * breath, 0.1 * math.sin(t * 0.8), 0)
	pose.LegL, pose.LegR = V(0.05, 0.3, -0.2), V(-0.02, -0.3, 0.2)
	pose.ShinL, pose.ShinR = V(-0.05, 0, 0.06), V(-0.05, 0, -0.06)
	pose.Cape = V(-0.16 - 0.06 * math.sin(t * 1.1), 0, 0.05 * math.sin(t * 0.7))
	pose.Halo = V(0, t * 0.6, 0)
end

-- Hands that explain something, on top of the normal pose.
local function gesture(pose: Pose, person: Person, t: number)
	local beat = math.sin(t * 3.1) * 0.5 + math.sin(t * 1.7) * 0.5
	local lift = 0.5 + 0.5 * math.sin(t * 0.9)
	pose.Head = (pose.Head or ZERO)
		+ V(0.05 * math.sin(t * 4.2), 0.04 * math.sin(t * 1.3), 0.03 * math.sin(t * 2.1))
	if person.mode == "hero" then
		pose.ArmR += V(0.12 * beat, 0, 0)
		pose.ArmL, pose.ForeL = V(0.45 + 0.2 * beat, 0, -0.45), V(1.1 + 0.25 * beat, 0, -0.3)
		return
	end
	if person.prop ~= "tablet" then
		pose.ArmL = V(0.3 + 0.25 * lift + 0.12 * beat, 0, -0.2)
		pose.ForeL = V(1.15 + 0.3 * beat, 0, -0.25)
	end
	if person.prop ~= "cup" then
		pose.ArmR = V(0.3 + 0.25 * (1 - lift) - 0.12 * beat, 0, 0.2)
		pose.ForeR = V(1.15 - 0.3 * beat, 0, 0.25)
	end
end

local function setHidden(parts: { BasePart }, hidden: boolean)
	for _, part in parts do
		part.Transparency = if hidden then 1 else 0
	end
end

local function animateFace(person: Person, clock: number, calm: boolean)
	local shut = false
	if not calm then
		if clock > person.blinkAt + 0.13 then
			person.blinkAt = clock + 1.8 + math.random() * 3.6
		end
		shut = clock >= person.blinkAt
	end
	if shut ~= person.shut then
		person.shut = shut
		setHidden(person.eyes, not shut)
	end
	local talking = speaker == person.id and not calm
	if talking ~= person.talking then
		person.talking = talking
		setHidden(person.smile, talking)
		person.mouth.Transparency = if talking then 0 else 1
	end
	if talking then
		local open = math.abs(math.sin(clock * 11) * math.sin(clock * 4.3 + 1))
		person.mouthMesh.Scale = V(1.15 - 0.35 * open, 0.3 + 0.9 * open, 1)
	end
end

-- Moves a walker. Returns true while it is really walking.
local function stroll(person: Person, walk: Walk, delta: number, viewer: Vector3?): boolean
	local goal = walk.points[walk.goal]
	local to = goal - walk.at
	if to.Magnitude < 0.1 then
		walk.rest += delta
		if walk.rest > WALK_PAUSE then
			walk.rest = 0
			walk.goal = walk.goal % #walk.points + 1
		end
		return false
	end
	if viewer then
		local away = (viewer - walk.at) * Vector3.new(1, 0, 1)
		if away.Magnitude < POLITE and away:Dot(to.Unit) > -0.5 then
			return false -- after you
		end
	end
	walk.at += to.Unit * math.min(WALK_SPEED * delta, to.Magnitude)
	person.home = CFrame.lookAt(walk.at, walk.at + to.Unit)
	return true
end

local function shortest(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

local function animate(person: Person, clock: number, delta: number, viewer: Vector3?, calm: boolean)
	local t = if calm then 0 else clock + person.phase
	local pose: Pose = {}
	local moved = false
	if person.walk and not calm then
		local before = person.home
		moved = stroll(person, person.walk, delta, viewer)
		-- the body follows the way in a soft turn
		local turn = select(2, before:ToObjectSpace(person.home):ToOrientation())
		person.yaw = shortest(person.yaw - turn)
	end
	if moved then
		walking(pose, person, t)
	elseif person.mode == "desk" then
		atDesk(pose, person, t)
	elseif person.mode == "hero" then
		if person.joints.Halo then
			glorious(pose, person, t)
		else
			heroic(pose, person, t)
		end
	else
		standing(pose, person, t)
	end
	local talking = speaker == person.id
	if talking and not calm then
		gesture(pose, person, t)
	end

	-- the head follows the player; the body helps when the neck is at its end, or in a talk
	local wantedYaw, look = 0, ZERO
	local near = false
	if viewer and not moved then
		local to = person.home:PointToObjectSpace(viewer)
		local flat = Vector2.new(to.X, to.Z).Magnitude
		if flat < FACE_DISTANCE and flat > 0.5 then
			local side = math.atan2(-to.X, -to.Z)
			local up = math.atan2(to.Y + (2.2 - 2.4 * person.k), flat)
			if person.mode == "desk" then
				near = flat < 7 and math.abs(side) < 1.9
			else
				near = true
				local rest = shortest(side - person.yaw)
				wantedYaw = if talking or math.abs(rest) > HEAD_TURN * 0.8 then side else person.yaw
			end
			local turned = shortest(side - person.yaw)
			look = V(math.clamp(up, -HEAD_NOD, HEAD_NOD), math.clamp(turned, -HEAD_TURN, HEAD_TURN), 0)
		end
	end
	if near then
		local own = pose.Head or ZERO
		pose.Head = V(look.X + own.X * 0.6, look.Y, own.Z)
	end

	local soft = if calm then 1 else 1 - math.exp(-delta * 5)
	person.yaw = shortest(person.yaw + shortest(wantedYaw - person.yaw) * soft)
	local bob = 0
	if moved then
		bob = math.abs(math.cos(t * WALK_SPEED * 1.45)) * 0.07
	end
	person.root.CFrame = person.home * CFrame.Angles(0, person.yaw, 0) * CFrame.new(0, bob, 0)

	local quick = if calm then 1 else 1 - math.exp(-delta * (if moved then 14 else 9))
	local breath = if calm then 0 else math.sin(t * 1.7) * 0.022 * person.k
	for name, joint in person.joints do
		joint.now += ((pose[name] or ZERO) - joint.now) * quick
		local at = joint.base * CFrame.Angles(joint.now.X, joint.now.Y, joint.now.Z)
		if name == "Torso" then
			at += V(0, breath, 0)
		elseif name == "ArmL" or name == "ArmR" then
			at += V(0, breath * 0.8, 0) -- the shoulders rise a little more
		end
		joint.motor.C0 = at
	end
	animateFace(person, clock, calm)
	if person.glow then
		local pulse = if calm then 0.5 else 0.5 + 0.5 * math.sin(t * 2.4)
		person.glow.Brightness = 1 + 0.9 * pulse
		for index, rune in person.runes do
			local own = if calm then 0.5 else 0.5 + 0.5 * math.sin(t * 2.4 - index * 0.9)
			rune.Color = RUNE:Lerp(WHITE, 0.55 * own)
		end
	end
end

-- Placing -------------------------------------------------------------------------------------

-- The marker may float a little: put the feet on the floor below it.
local function floorBelow(position: Vector3, ignore: { Instance }): Vector3
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -5, 0), params)
	return if hit then hit.Position else position
end

local spare = 0

local function addMarker(marker: Instance)
	local id = marker:GetAttribute("Id")
	if
		type(id) == "string"
		and Npc.roles[id] == nil
		and (string.find(id, "Lead$") or string.find(id, "Mate%d$"))
	then
		return -- a department that is still being built: its place is on the map already
	end
	local look: Look? = if type(id) == "string" and Npc.roles[id] then LOOKS[id] else nil
	if look == nil and type(id) == "string" and Npc.roles[id] then
		look = LOOKS[SPARE_LOOKS[spare % #SPARE_LOOKS + 1]] :: Look
		spare += 1
	end
	if type(id) ~= "string" or look == nil or not marker:IsA("BasePart") then
		warn("[eurofunk] Npc: unknown marker", id, marker:GetFullName())
		return
	end
	local chosen = look :: Look
	local position = floorBelow(marker.Position, { folder, marker })
	local direction = marker.CFrame.LookVector * Vector3.new(1, 0, 1)
	if direction.Magnitude < 0.1 then
		direction = Vector3.zAxis
	end
	local home = CFrame.lookAt(position, position + direction) * at3(0, HIPS * (chosen.scale or 1), 0)
	people[marker] = build(id, chosen, home, if chosen.goblin then "hero" else "stand")
end

-- When the lift goes up to IT Solutions, the goblin lives there. In EF1 a cardboard figure takes over his job.
local function cardboard(home: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "GoblinHero"
	local root = newPart(model, "Root", V(1.7, 0.1, 1.1), hex("#C79A62"))
	root.Anchored = true
	root.CFrame = home
	local kraft, green, dark = hex("#D9B27C"), hex("#74BE4C"), hex("#4C8433")
	local THIN = 0.04
	-- one printed shape; outer shapes also get the cut edge behind them
	local function cut(w: number, h: number, x: number, y: number, turn: number, color: Color3, layer: number)
		egg(root, "Print", V(w, h, THIN), at3(x, y, -layer * 0.035) * CFrame.Angles(0, 0, turn), color)
		if layer <= 1 then
			egg(root, "Edge", V(w + 0.2, h + 0.2, THIN), at3(x, y, 0.05) * CFrame.Angles(0, 0, turn), WHITE)
			egg(root, "Back", V(w + 0.2, h + 0.2, THIN), at3(x, y, 0.085) * CFrame.Angles(0, 0, turn), kraft)
		end
	end
	cut(2.3, 3.5, 0, 1.75, 0, RED:Lerp(DARK, 0.25), 0)
	for _, side in { -1, 1 } do
		cut(0.6, 1.5, side * 0.4, 0.85, side * 0.1, hex("#43463A"), 1)
		cut(0.8, 0.42, side * 0.5, 0.28, 0, LEATHER_DARK, 1)
		cut(1.35, 0.44, side * 1.0, 3.72, side * 0.34, green, 0)
		cut(0.9, 0.2, side * 0.95, 3.7, side * 0.34, hex("#C98A6A"), 1.2)
	end
	cut(1.6, 1.75, 0, 2.0, 0, LEATHER, 2)
	box(root, "Print", V(1.44, 0.2, THIN), at3(0, 1.5, -0.12), LEATHER_DARK)
	box(root, "Print", V(0.34, 0.3, THIN), at3(0, 1.5, -0.14), GOLD)
	cut(0.42, 1.15, -1.0, 2.15, -0.75, green, 1) -- left hand on the hip
	cut(0.42, 1.3, 1.12, 3.0, 2.6, green, 1) -- right hand up, with the tool
	cut(0.36, 0.7, 1.42, 3.68, 0, RED, 1)
	cut(0.24, 1.5, 1.42, 4.6, 0, RUNE, 1)
	for _, side in { -1, 1 } do
		cut(0.9, 0.6, side * 0.78, 2.72, side * -0.35, hex("#8D959F"), 2.2)
	end
	cut(1.25, 0.42, 0, 2.86, 0, RED, 3)
	for index = -2, 2 do
		cut(0.36, 0.95, index * 0.2, 4.45 - math.abs(index) * 0.08, index * -0.28, hex("#2B2230"), 1)
	end
	cut(1.4, 1.5, 0, 3.6, 0, green, 3.2)
	box(root, "Print", V(1.3, 0.13, THIN), at3(0, 4.0, -0.15), LEATHER_DARK)
	for _, side in { -1, 1 } do
		cut(0.44, 0.44, side * 0.27, 4.02, 0, GOLD, 5)
		cut(0.3, 0.3, side * 0.27, 4.02, 0, RUNE, 6)
		cut(0.34, 0.26, side * 0.28, 3.62, side * -0.15, hex("#FFE98C"), 4.6)
		cut(0.13, 0.17, side * 0.25, 3.61, 0, DARK, 5.6)
	end
	cut(0.62, 0.2, 0, 3.13, 0, hex("#5A2430"), 4.6)
	for _, side in { -1, 1 } do
		cut(0.09, 0.2, side * 0.19, 3.19, 0, WHITE, 5.6)
	end
	cut(0.3, 0.4, 0, 3.38, 0, dark, 5.6)
	-- foot, strut, loudspeaker with a red button
	local strut = at3(0, 1.4, 0.4) * CFrame.Angles(0.24, 0, 0)
	box(root, "Strut", V(0.5, 2.7, 0.05), strut, kraft:Lerp(DARK, 0.12))
	local sign = box(root, "CardSign", V(1.9, 0.46, 0.08), at3(0, 0.28, -0.42), DARK)
	writing(sign, "The legend, life-size cardboard")
	local speaker_ = box(root, "SpeakerBox", V(0.5, 0.42, 0.34), at3(-1.24, 0.26, -0.3), hex("#30363E"))
	writing(speaker_, "press me")
	rod(root, "SpeakerButton", 0.24, 0.1, at3(-1.24, 0.5, -0.3), RED).Material = Enum.Material.Neon
	local blocker = newPart(model, "Blocker", V(1.8, 4.4, 0.8), DARK)
	blocker.Transparency, blocker.CastShadow = 1, false
	blocker.Anchored, blocker.CanCollide = true, true
	blocker.CFrame = home * at3(0, 2.2, 0.1)
	model.PrimaryPart = root
	model.Parent = folder
	return model
end

local moved = false
local function moveGoblin(state: any)
	if moved or not state or not Places.isOpen(state, "EF2Top") then
		return
	end
	for marker, person in people do
		if person.id == "GoblinHero" then
			moved = true
			people[marker] = nil
			local home = person.home;
			(person.root.Parent :: Instance):Destroy()
			cardboard(home * at3(0, -HIPS * person.k + 0.05, 0))
			return
		end
	end
end

-- Colleagues sit at the office desks of a floor, but never at the one with your laptop.
local function addDeskPeople(place: Instance, first: number)
	local number = first - 1
	for _, desk in place:GetDescendants() do
		if desk.Name ~= "OfficeDesk" or not desk:IsA("Model") or desk:FindFirstChild("Laptop", true) then
			continue
		end
		local chair, screen = desk:FindFirstChild("OfficeChair"), desk:FindFirstChild("Screen", true)
		local look = LOOKS["Desk" .. number + 1]
		if chair and chair:IsA("Model") and screen and look then
			number += 1
			local seat = chair:GetBoundingBox().Position
			-- the middle of all screens is where the desk looks to
			local sum, count = Vector3.zero, 0
			for _, inst in desk:GetDescendants() do
				if inst.Name == "Screen" and inst:IsA("BasePart") then
					sum += inst.Position
					count += 1
				end
			end
			local floor = floorBelow(Vector3.new(seat.X, 0.5, seat.Z), { folder, desk })
			local target = sum / count
			local from = Vector3.new(seat.X, floor.Y + SEAT, seat.Z)
			local home = CFrame.lookAt(from, Vector3.new(target.X, from.Y, target.Z)) * at3(0, 0, -0.1)
			people[desk] = build("Desk" .. number, look, home, "desk")
		end
	end
end

local function addWalkers()
	for _, row in WALKS do
		local look = LOOKS[row.id]
		local floor = Places.get(row.place or "EF1")
		local west = if floor then floor.x else 0
		local height = HIPS * (look.scale or 1)
		local points: { Vector3 } = {}
		for _, point in row.points do
			table.insert(points, Vector3.new(west + point.X * METRE, height, point.Y * METRE))
		end
		local home = CFrame.lookAt(points[1], points[2])
		local person = build(row.id, look, home, "walk")
		person.walk = { points = points, goal = 2, at = points[1], rest = 0 }
		people[row.id] = person
	end
end

function Npc.start()
	if started then
		return
	end
	started = true
	folder = Instance.new("Folder")
	folder.Name = "Npcs"
	folder.Parent = workspace

	Bus.on("Dialog", function(id)
		speaker = if id == "Flurfunk" then "Colleague2" elseif type(id) == "string" then id else nil
		task.wait(0.3)
		if not UIKit.isBusy() then
			speaker = nil -- the talk did not begin
		end
	end)
	Bus.on("UiBusy", function(on)
		if on ~= true then
			speaker = nil
		end
	end)

	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		local function add(marker: Instance)
			if people[marker] == nil and marker:IsDescendantOf(workspace) then
				addMarker(marker)
			end
		end
		CollectionService:GetInstanceAddedSignal("NPC"):Connect(add)
		for _, marker in CollectionService:GetTagged("NPC") do
			add(marker)
		end
		local map = workspace:FindFirstChild("Map")
		for id, first in DESKS do
			local place = map and map:FindFirstChild(id)
			if place then
				addDeskPeople(place, first)
			end
		end
		addWalkers()
		Store.subscribe(moveGoblin)
		moveGoblin(Store.get())
	end)

	RunService.Heartbeat:Connect(function(delta)
		local camera = workspace.CurrentCamera
		if camera == nil then
			return
		end
		local eye = camera.CFrame.Position
		local character = Players.LocalPlayer.Character
		local viewer = if character then character:GetPivot().Position else nil
		local calm = UIKit.reducedMotion()
		local clock = os.clock()
		for _, person in people do
			local away = (person.home.Position - eye).Magnitude
			person.waited += delta
			if away < SMOOTH_DISTANCE or (away < MOVE_DISTANCE and person.waited >= FAR_STEP) then
				animate(person, clock, math.min(person.waited, 0.2), viewer, calm)
				person.waited = 0
			end
		end
	end)
end

return Npc
