--!strict
-- Lost things: 32 small objects, four on each floor. Pure data and rules, no Roblox in here.
-- The pictures are plain shapes in a field of 100 x 100. `LostArt` makes a 3D thing and a flat picture of them.
local Types = require("./Types")

export type Shape = {
	kind: "box" | "ball" | "disc",
	x: number, -- middle
	y: number,
	w: number,
	h: number,
	color: string,
	rot: number?,
	r: number?, -- round corners of the flat picture
	deep: number?, -- in 3D; every shape is a bit deeper than the one before, so it is seen from both sides
	words: string?,
}
export type Thing =
	{ id: string, place: string, number: number, name: string, joke: string, shapes: { Shape } }
export type Floor = { place: string, name: string, hint: string }

local LostThings = {}

LostThings.EACH = 0.02 -- a complete floor, for all tasks and for ever
LostThings.ALL = 0.1 -- the glove, on top
LostThings.GLOVE = "Finder's glove"
LostThings.PER_FLOOR = 4

LostThings.floors = {
	{ place = "EF1", name = "EF1, ground floor", hint = "Between the front desk, Com-Sol and the vans." },
	{
		place = "EF1First",
		name = "EF1, first floor",
		hint = "Where the headsets are, and where the surfers sit.",
	},
	{ place = "EF1Top", name = "EF1, top floor", hint = "Up where it smells of lunch and big plans." },
	{ place = "EF2Ground", name = "EF2, ground floor", hint = "Follow the noise of the machines." },
	{
		place = "EF2First",
		name = "EF2, first floor",
		hint = "The storekeeper knows. The storekeeper always knows.",
	},
	{ place = "EF2Top", name = "EF2, top floor", hint = "Among bright screens, and close to a goblin." },
	{ place = "EF8First", name = "EF8, first floor", hint = "Near the cool servers and the warm gym." },
	{ place = "EF8Top", name = "EF8, top floor", hint = "Follow your nose to the cafeteria." },
} :: { Floor }

type Options = { rot: number?, r: number?, deep: number?, words: string? }
local function shape(kind: any, x: number, y: number, w: number, h: number, color: string, o: Options?): Shape
	local more: Options = o or {}
	return {
		kind = kind,
		x = x,
		y = y,
		w = w,
		h = h,
		color = color,
		rot = more.rot,
		r = more.r,
		deep = more.deep,
		words = more.words,
	}
end
local function box(x: number, y: number, w: number, h: number, color: string, o: Options?): Shape
	return shape("box", x, y, w, h, color, o)
end
local function ball(x: number, y: number, w: number, h: number, color: string, o: Options?): Shape
	return shape("ball", x, y, w, h, color, o)
end
local function disc(x: number, y: number, size: number, color: string, o: Options?): Shape
	return shape("disc", x, y, size, size, color, o)
end

local RED, WHITE, INK, STEEL, GOLD = "#E4003B", "#F7F6F2", "#22272D", "#B9C0C8", "#F5B92E"
local WOOD, BLUE, GREEN, PAPER = "#C58B4E", "#3B8EDB", "#37B97A", "#FBF7EA"

-- Four per floor, in the order of `floors`. { name, joke, shapes }
local DATA: { { { any } } } = {
	{
		{
			"Visitor badge no. 1",
			"Visitor no. 1 never gave it back. He is probably still here.",
			{
				box(36, 20, 7, 42, RED, { rot = -28 }),
				box(64, 20, 7, 42, RED, { rot = 28 }),
				box(50, 62, 66, 56, WHITE, { r = 8 }),
				box(50, 41, 66, 14, RED, { r = 5 }),
				disc(34, 64, 20, BLUE),
				box(62, 60, 26, 6, INK),
				box(58, 71, 18, 5, STEEL),
			},
		},
		{
			"Ice scraper",
			"Last used in May. Welcome to the Alps.",
			{
				box(40, 60, 16, 64, BLUE, { rot = 35, r = 7 }),
				box(34, 69, 20, 30, INK, { rot = 35, r = 8 }),
				box(66, 25, 48, 22, "#BFE6FF", { rot = 35, r = 4 }),
				box(71, 17, 50, 6, WHITE, { rot = 35 }),
			},
		},
		{
			"Key without a lock",
			"It fits nothing. We tried every door. Twice.",
			{
				disc(28, 50, 46, GOLD),
				disc(28, 50, 20, "#7A5A12"),
				box(68, 50, 50, 11, GOLD, { r = 3 }),
				box(76, 60, 8, 14, GOLD),
				box(89, 62, 8, 18, GOLD),
			},
		},
		{
			"Test caller no. 1",
			"The most patient caller of Com-Sol. Only ever says quack.",
			{
				ball(48, 66, 76, 46, "#FFCF33"),
				ball(66, 34, 40, 40, "#FFCF33"),
				ball(88, 40, 22, 11, "#F08A24", { deep = 16 }),
				ball(72, 29, 8, 9, INK, { deep = 43 }),
				ball(38, 62, 34, 22, "#F2B200", { deep = 54 }),
			},
		},
	},
	{
		{
			"Half a refund form",
			"The other half is in review. Since 1969.",
			{
				box(46, 50, 62, 82, PAPER, { r = 3 }),
				box(40, 24, 36, 8, RED),
				box(44, 40, 44, 5, STEEL),
				box(44, 51, 44, 5, STEEL),
				box(38, 62, 32, 5, STEEL),
				box(76, 30, 12, 16, PAPER, { rot = 45 }),
				box(76, 52, 12, 16, PAPER, { rot = 45 }),
				box(76, 74, 12, 16, PAPER, { rot = 45 }),
				box(50, 77, 36, 14, "#4C74B8", { rot = -8, r = 3 }),
			},
		},
		{
			"Desk surfboard",
			"For the Surfer Lounge. The nearest wave is one country away.",
			{
				ball(50, 50, 34, 92, "#FFE3A3", { deep = 12 }),
				box(50, 50, 6, 78, RED, { r = 3, deep = 13 }),
				box(50, 36, 31, 7, BLUE, { deep = 13 }),
				box(50, 47, 32, 5, "#7CC4FF", { deep = 13 }),
				box(50, 86, 5, 18, INK, { deep = 26, r = 2 }),
			},
		},
		{
			"Stress ball",
			"It was a cube before Monday.",
			{
				ball(50, 52, 78, 70, "#FF8A3D"),
				ball(38, 42, 9, 11, INK, { deep = 74 }),
				ball(62, 42, 9, 11, INK, { deep = 74 }),
				box(50, 64, 26, 5, INK, { rot = 6, r = 2, deep = 72 }),
				ball(28, 74, 20, 14, "#E06A1E", { deep = 40 }),
			},
		},
		{
			"Left ear cushion",
			"Since then, somebody only hears half of the problems.",
			{
				disc(50, 50, 80, "#2C333B"),
				disc(50, 50, 62, "#49535F"),
				disc(50, 50, 34, "#171B20"),
				box(50, 50, 9, 18, RED, { r = 3 }),
			},
		},
	},
	{
		{
			"Golden paper clip",
			"It holds the company together. At least page 1 and 2.",
			{
				box(30, 50, 8, 62, GOLD, { r = 4, deep = 9 }),
				box(70, 52, 8, 70, GOLD, { r = 4, deep = 9 }),
				box(50, 16, 46, 8, GOLD, { r = 4, deep = 9 }),
				box(50, 86, 46, 8, GOLD, { r = 4, deep = 9 }),
				box(43, 54, 8, 44, "#FFD766", { r = 4, deep = 9 }),
				box(57, 50, 8, 42, "#FFD766", { r = 4, deep = 9 }),
				box(50, 31, 22, 8, "#FFD766", { r = 4, deep = 9 }),
				box(38, 76, 18, 8, "#FFD766", { r = 4, deep = 9 }),
			},
		},
		{
			"Tooth of the company comb",
			"The comb is shared. The guilt is not.",
			{
				box(50, 24, 60, 26, "#E8589A", { r = 6 }),
				box(50, 62, 14, 62, "#F57FB5", { r = 6 }),
				box(27, 42, 10, 14, "#E8589A", { rot = 14 }),
				box(73, 42, 10, 12, "#E8589A", { rot = -12 }),
			},
		},
		{
			"Wooden spoon",
			"The soup of the Biastra asks about it every day.",
			{
				box(38, 64, 9, 68, WOOD, { rot = 35, r = 4, deep = 9 }),
				ball(68, 24, 34, 44, WOOD, { rot = 35, deep = 13 }),
				ball(69, 23, 22, 30, "#93602C", { rot = 35, deep = 15 }),
			},
		},
		{
			"The king of a chess game",
			"The game began in 2009. It is still his move.",
			{
				box(50, 88, 56, 14, "#EDE3CF", { r = 5, deep = 56 }),
				box(50, 78, 42, 10, "#DCCFB4", { r = 4, deep = 42 }),
				box(50, 56, 24, 40, "#EDE3CF", { r = 6, deep = 24 }),
				box(50, 35, 38, 9, "#DCCFB4", { r = 4, deep = 38 }),
				box(50, 25, 28, 14, "#EDE3CF", { r = 5, deep = 28 }),
				box(50, 11, 6, 18, GOLD, { deep = 6 }),
				box(50, 9, 16, 5, GOLD, { deep = 7 }),
			},
		},
	},
	{
		{
			"One screw too many",
			"The desk stands without it. We do not ask questions.",
			{
				box(50, 20, 48, 18, STEEL, { r = 7, deep = 44 }),
				box(50, 18, 26, 6, INK, { deep = 46 }),
				box(50, 58, 18, 62, "#98A1AB", { deep = 18 }),
				box(50, 42, 26, 5, STEEL, { rot = 10, deep = 25 }),
				box(50, 54, 26, 5, STEEL, { rot = 10, deep = 25 }),
				box(50, 66, 26, 5, STEEL, { rot = 10, deep = 25 }),
				box(50, 78, 22, 5, STEEL, { rot = 10, deep = 21 }),
			},
		},
		{
			"Folding ruler",
			"It is 1.98 m long. That explains a lot.",
			{
				box(24, 52, 13, 76, "#FFD34D", { rot = 14, r = 4 }),
				box(50, 52, 13, 78, "#F2BE2C", { rot = -14, r = 4 }),
				box(76, 52, 13, 76, "#FFD34D", { rot = 14, r = 4 }),
				disc(37, 17, 9, INK),
				disc(63, 86, 9, INK),
				box(24, 52, 13, 4, INK, { rot = 14 }),
				box(50, 52, 13, 4, INK, { rot = -14 }),
				box(76, 52, 13, 4, INK, { rot = 14 }),
			},
		},
		{
			"Lunch box from last year",
			"Do not open it. It has made friends inside.",
			{
				box(50, 60, 80, 46, "#3FA7A0", { r = 8, deep = 46 }),
				box(50, 38, 84, 14, "#57C9C1", { r = 6, deep = 50 }),
				box(50, 24, 34, 6, INK, { r = 3, deep = 8 }),
				box(50, 46, 14, 14, WHITE, { r = 3, deep = 52 }),
				ball(72, 66, 16, 13, "#9BE05A", { deep = 50 }),
				ball(80, 73, 10, 9, "#9BE05A", { deep = 50 }),
			},
		},
		{
			"Helmet for a mouse",
			"Safety first. The mouse insisted.",
			{
				ball(50, 52, 72, 64, "#FFC531", { deep = 62 }),
				box(50, 72, 90, 12, "#E8A60E", { r = 6, deep = 74 }),
				box(50, 34, 12, 34, "#FFDC7A", { r = 5, deep = 66 }),
				ball(20, 30, 24, 24, "#F2A9B7", { deep = 10 }),
				ball(80, 30, 24, 24, "#F2A9B7", { deep = 10 }),
			},
		},
	},
	{
		{
			"Tape without a beginning",
			"Found the roll. Still looking for the start.",
			{
				disc(50, 50, 84, "#D9A35B", { deep = 28 }),
				disc(50, 50, 72, "#E8BC7C", { deep = 29 }),
				disc(50, 50, 44, "#8A5A24", { deep = 30 }),
				disc(50, 50, 36, INK, { deep = 31 }),
			},
		},
		{
			"A label for labels",
			"It says LABEL. It is right, but it does not help.",
			{
				box(52, 52, 84, 48, "#FFE27A", { r = 5, rot = -8 }),
				box(52, 52, 70, 30, WHITE, { r = 3, rot = -8, words = "LABEL" }),
				disc(17, 57, 9, INK),
			},
		},
		{
			"Battery, empty",
			"Or full. It has been on the maybe pile since spring.",
			{
				box(50, 14, 18, 10, STEEL, { r = 3, deep = 16 }),
				box(50, 56, 42, 76, INK, { r = 7, deep = 40 }),
				box(50, 34, 42, 24, "#D98B3A", { r = 5, deep = 41 }),
				box(50, 35, 16, 5, WHITE, { deep = 43 }),
				box(50, 35, 5, 16, WHITE, { deep = 43 }),
				box(50, 72, 26, 8, RED, { r = 2, deep = 43 }),
			},
		},
		{
			"Box with a box in it",
			"Inside is a smaller box. We stopped at number six.",
			{
				box(50, 62, 74, 56, "#C99A62", { r = 3, deep = 60 }),
				box(24, 30, 32, 8, "#B78548", { rot = -30, deep = 58 }),
				box(76, 30, 32, 8, "#B78548", { rot = 30, deep = 58 }),
				box(50, 32, 38, 22, "#E0B988", { r = 2, deep = 36 }),
				box(50, 62, 10, 56, "#EAD6B4", { deep = 61 }),
				box(70, 80, 14, 9, RED, { r = 2, deep = 62 }),
			},
		},
	},
	{
		{
			"The goblin's spare hat",
			"For special servers. Please do not wash the magic out.",
			{
				box(50, 80, 88, 12, "#2E7D4F", { r = 6, deep = 60 }),
				box(48, 62, 54, 26, "#37945D", { r = 6, deep = 44 }),
				box(52, 42, 38, 24, "#37945D", { rot = 8, r = 8, deep = 32 }),
				box(60, 23, 22, 24, "#37945D", { rot = 24, r = 8, deep = 20 }),
				box(48, 70, 56, 9, INK, { deep = 47 }),
				box(48, 70, 14, 13, GOLD, { r = 3, deep = 50 }),
			},
		},
		{
			"Remote control",
			"It controls nothing. Every button feels great.",
			{
				box(50, 50, 40, 90, "#2C333B", { r = 9 }),
				disc(50, 20, 12, RED),
				disc(40, 40, 10, STEEL),
				disc(60, 40, 10, STEEL),
				disc(40, 56, 10, STEEL),
				disc(60, 56, 10, STEEL),
				box(50, 76, 24, 10, BLUE, { r = 4 }),
			},
		},
		{
			"Adapter for an adapter",
			"One end fits. Nobody remembers which end.",
			{
				box(30, 50, 40, 44, INK, { r = 6, deep = 34 }),
				box(66, 50, 34, 28, "#59626E", { r = 5, deep = 26 }),
				box(90, 43, 16, 5, GOLD, { deep = 8 }),
				box(90, 57, 16, 5, GOLD, { deep = 8 }),
				box(6, 40, 10, 8, STEEL, { deep = 12 }),
				box(6, 60, 10, 8, STEEL, { deep = 12 }),
				box(30, 50, 22, 9, GREEN, { r = 3, deep = 36 }),
			},
		},
		{
			"A pixel",
			"It fell out of the video wall. It was green and very loved.",
			{
				box(50, 50, 68, 68, "#1C7F50", { r = 6, deep = 60 }),
				box(50, 50, 54, 54, "#43E58F", { r = 4, deep = 62 }),
				box(38, 38, 16, 16, "#CFFFE4", { r = 3, deep = 63 }),
			},
		},
	},
	{
		{
			"Left sock of the server room",
			"The right one still keeps a cable warm.",
			{
				box(44, 38, 32, 58, "#4AA8FF", { r = 6, deep = 22 }),
				box(56, 74, 56, 28, "#4AA8FF", { r = 13, deep = 22 }),
				box(44, 15, 36, 14, WHITE, { r = 5, deep = 25 }),
				box(44, 34, 32, 6, RED, { deep = 24 }),
				box(44, 46, 32, 6, RED, { deep = 24 }),
				ball(78, 74, 22, 27, WHITE, { deep = 24 }),
			},
		},
		{
			"USB stick",
			'The label says "do not open". So of course everybody did.',
			{
				box(50, 20, 26, 28, STEEL, { r = 2, deep = 12 }),
				box(44, 17, 6, 7, INK, { deep = 13 }),
				box(56, 17, 6, 7, INK, { deep = 13 }),
				box(50, 62, 44, 60, RED, { r = 8, deep = 20 }),
				box(50, 62, 36, 26, WHITE, { r = 2, deep = 21, words = "NO!" }),
			},
		},
		{
			"Dumbbell, 500 grams",
			"Belongs to somebody with very big plans.",
			{
				box(50, 50, 60, 10, STEEL, { r = 4, deep = 10 }),
				box(24, 50, 14, 52, INK, { r = 5, deep = 50 }),
				box(76, 50, 14, 52, INK, { r = 5, deep = 50 }),
				box(11, 50, 11, 36, RED, { r = 5, deep = 34 }),
				box(89, 50, 11, 36, RED, { r = 5, deep = 34 }),
			},
		},
		{
			"The Escape key",
			"Somebody pressed it and was never seen again.",
			{
				box(50, 58, 82, 66, "#AEB6BF", { r = 10, deep = 44 }),
				box(50, 48, 66, 54, WHITE, { r = 8, deep = 46, words = "Esc" }),
				box(50, 86, 82, 8, "#8A939D", { r = 4, deep = 45 }),
			},
		},
	},
	{
		{
			"The last fork",
			"There were forty. Then came the office move.",
			{
				box(50, 68, 9, 54, STEEL, { r = 4, deep = 7 }),
				box(50, 40, 32, 12, STEEL, { r = 5, deep = 8 }),
				box(37, 23, 6, 32, "#D8DDE2", { r = 3, deep = 7 }),
				box(50, 23, 6, 32, "#D8DDE2", { r = 3, deep = 7 }),
				box(63, 23, 6, 32, "#D8DDE2", { r = 3, deep = 7 }),
			},
		},
		{
			"Secret chocolate",
			"Half eaten. So the secret is half known.",
			{
				box(50, 36, 60, 48, "#6B3E22", { r = 4 }),
				box(35, 28, 24, 17, "#8A5533", { r = 3 }),
				box(65, 28, 24, 17, "#8A5533", { r = 3 }),
				box(35, 48, 24, 17, "#8A5533", { r = 3 }),
				box(50, 74, 68, 36, RED, { r = 4 }),
				box(50, 56, 68, 7, "#E6E9EC", { rot = 2 }),
				box(50, 76, 40, 9, GOLD, { r = 3 }),
			},
		},
		{
			"Sunglasses for the screen",
			"This was the dark mode of 1998.",
			{
				box(50, 38, 84, 8, INK, { r = 3, deep = 8 }),
				box(27, 52, 38, 32, "#20262D", { r = 12, deep = 9 }),
				box(73, 52, 38, 32, "#20262D", { r = 12, deep = 9 }),
				box(21, 47, 14, 6, "#6FA9D8", { rot = -30, r = 3, deep = 10 }),
				box(67, 47, 14, 6, "#6FA9D8", { rot = -30, r = 3, deep = 10 }),
			},
		},
		{
			"A lost semicolon",
			"A developer has been looking for it for weeks. He pays well.",
			{
				ball(50, 26, 28, 28, "#7CC4FF"),
				ball(50, 64, 28, 28, "#7CC4FF"),
				box(47, 80, 11, 26, "#7CC4FF", { rot = 28, r = 5, deep = 16 }),
			},
		},
	},
}

local list: { Thing } = {}
local byId: { [string]: Thing } = {}
for i, floor in LostThings.floors do
	for number, data in DATA[i] do
		local thing: Thing = {
			id = floor.place .. number,
			place = floor.place,
			number = number,
			name = data[1],
			joke = data[2],
			shapes = data[3],
		}
		table.insert(list, thing)
		byId[thing.id] = thing
	end
end
LostThings.list = list
LostThings.TOTAL = #list

function LostThings.get(id: any): Thing?
	return if type(id) == "string" then byId[id] else nil
end

function LostThings.floor(place: any): Floor?
	for _, floor in LostThings.floors do
		if floor.place == place then
			return floor
		end
	end
	return nil
end

function LostThings.onFloor(state: Types.State, place: string): number
	local count = 0
	for number = 1, LostThings.PER_FLOOR do
		count += if state.lost[place .. number] then 1 else 0
	end
	return count
end

function LostThings.count(state: Types.State): number
	local count = 0
	for _ in state.lost do
		count += 1
	end
	return count
end

function LostThings.hasGlove(state: Types.State): boolean
	return LostThings.count(state) >= LostThings.TOTAL
end

-- What all tasks pay more, for ever.
function LostThings.factor(state: Types.State): number
	local factor = 1
	for _, floor in LostThings.floors do
		if LostThings.onFloor(state, floor.place) >= LostThings.PER_FLOOR then
			factor += LostThings.EACH
		end
	end
	return factor + (if LostThings.hasGlove(state) then LostThings.ALL else 0)
end

return LostThings
