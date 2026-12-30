--!strict
--[[
Rules of the Panel Cutter. Pure, tested by tests/tasks/PanelCutter.luau with simulated hands.
Units: studs on the board, y up. A piece has contours (holes first, the outline last), a contour is a ring of cells.
Logic.step gets the mouse and answers with events; the client only draws what stands in the round.
]]
type Point = { x: number, y: number, sharp: boolean? }
export type Cell = {
	x: number, -- on the straight, cold sheet
	y: number,
	nx: number, -- normal, to the outside for a path that runs against the clock
	ny: number,
	sharp: boolean, -- a real corner
	cut: boolean,
	off: number, -- how far beside the line the cut is
}
export type Contour =
	{ cells: { Cell }, open: number, hole: boolean, order: number, piece: number, id: number }
export type Piece = {
	id: number,
	kind: string,
	name: string,
	role: "side" | "top" | "gift",
	x: number, -- middle
	y: number,
	w: number,
	h: number,
	contours: { Contour },
	thick: boolean,
	mirror: boolean,
	done: boolean,
	phase: number,
}
export type Round = {
	level: number,
	pieces: { Piece },
	contours: { Contour },
	film: boolean, -- still on the sheet
	time: number,
	x: number, -- the laser head
	y: number,
	vx: number,
	vy: number,
	speed: number,
	beam: Contour?,
	at: number, -- cell under the beam
	ok: boolean, -- the last step did cut
	latch: boolean, -- wait until the button is up
	heat: number, -- 0..1, burns at 1
	rest: number, -- no new heat for this long after a burn
	mirror: Piece?, -- the head runs mirrored in the middle of this piece
	state: "idle" | "cut" | "fast" | "slow" | "wide",
	burns: { { piece: number, x: number, y: number } },
	gloves: boolean,
	cells: number,
	left: number,
}
export type Event = {
	what: "start" | "order" | "nothing" | "film" | "off" | "burn" | "contour" | "piece" | "done",
	contour: Contour?,
	piece: Piece?,
	x: number,
	y: number,
}
export type Rules = {
	gifts: number,
	curves: boolean,
	thick: boolean,
	film: boolean,
	bend: number, -- how far the warm sheet wanders
	mirror: boolean,
	burn: number, -- seconds of standing still
	off: number, -- distance that is a mistake
}

local Logic = {}

Logic.CELL = 0.14
Logic.LEFT, Logic.RIGHT, Logic.BOTTOM, Logic.TOP = -9, 7, -3.8, 5.1 -- the sheet
Logic.TOLERANCE = 0.42
Logic.START = 0.7
Logic.WEIGHT = 24 -- of the head: smaller = heavier
Logic.MM = 4.5 -- millimetres of a stud, as people compare them

Logic.levels = {
	{
		gifts = 1,
		curves = false,
		thick = false,
		film = false,
		bend = 0,
		mirror = false,
		burn = 1.5,
		off = 1.1,
	},
	{
		gifts = 2,
		curves = true,
		thick = true,
		film = false,
		bend = 0,
		mirror = false,
		burn = 1.25,
		off = 0.95,
	},
	{
		gifts = 2,
		curves = true,
		thick = false,
		film = true,
		bend = 0.26,
		mirror = true,
		burn = 1.25,
		off = 0.95,
	},
} :: { Rules }

-- Shapes --------------------------------------------------------------------------------------
-- A shape is a list of rings in a box of its own. A corner is { x, y, radius? }.

type Corner = { number }
type Shape = { name: string, w: number, h: number, rings: { { Corner } } } -- the last ring is the outline

local function ring(x: number, y: number, r: number, count: number?): { Corner }
	local n = count or 28
	local list = {}
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		list[i + 1] = { x + math.cos(a) * r, y + math.sin(a) * r, -1 } -- -1 = smooth, no corner
	end
	return list
end
local function bow(x: number, y: number, r1: number, r2: number, from: number, to: number): { Corner }
	local list = {}
	for i = 0, 10 do
		local a = math.rad(from + (to - from) * i / 10)
		table.insert(
			list,
			{ x + math.cos(a) * r2, y + math.sin(a) * r2, if i == 0 or i == 10 then 0 else -1 }
		)
	end
	for i = 10, 0, -1 do
		local a = math.rad(from + (to - from) * i / 10)
		table.insert(
			list,
			{ x + math.cos(a) * r1, y + math.sin(a) * r1, if i == 0 or i == 10 then 0 else -1 }
		)
	end
	return list
end
local function slab(x1: number, y1: number, x2: number, y2: number, r: number): { Corner }
	return { { x1, y1, r }, { x2, y1, r }, { x2, y2, r }, { x1, y2, r } }
end

local gifts: { [string]: Shape } = {
	-- straight lines
	Doorstop = {
		name = "Doorstop, server room",
		w = 5,
		h = 3,
		rings = { { { 0, 0 }, { 5, 0 }, { 5, 0.7 }, { 1.7, 3 }, { 0, 3 } } },
	},
	Arrow = {
		name = "Sign: coffee, that way",
		w = 5,
		h = 3.4,
		rings = { { { 0, 1 }, { 2.7, 1 }, { 2.7, 0 }, { 5, 1.7 }, { 2.7, 3.4 }, { 2.7, 2.4 }, { 0, 2.4 } } },
	},
	House = {
		name = "Birdhouse, front",
		w = 3.8,
		h = 4.4,
		rings = {
			{ { 0.5, 0 }, { 3.3, 0 }, { 3.3, 2.2 }, { 3.8, 2.2 }, { 1.9, 4.4 }, { 0, 2.2 }, { 0.5, 2.2 } },
		},
	},
	Star = {
		name = "Star for the tree",
		w = 4.4,
		h = 4.2,
		rings = {
			{
				{ 2.2, 4.2 },
				{ 1.55, 2.7 },
				{ 0, 2.6 },
				{ 1.2, 1.55 },
				{ 0.8, 0 },
				{ 2.2, 0.85 },
				{ 3.6, 0 },
				{ 3.2, 1.55 },
				{ 4.4, 2.6 },
				{ 2.85, 2.7 },
			},
		},
	},
	Tree = {
		name = "Fir tree, evergreen steel",
		w = 3.8,
		h = 4.6,
		rings = {
			{
				{ 1.5, 0 },
				{ 2.3, 0 },
				{ 2.3, 0.8 },
				{ 3.8, 0.8 },
				{ 2.8, 2.2 },
				{ 3.3, 2.2 },
				{ 1.9, 4.6 },
				{ 0.5, 2.2 },
				{ 1, 2.2 },
				{ 0, 0.8 },
				{ 1.5, 0.8 },
			},
		},
	},
	Crown = {
		name = "Crown, employee of the day",
		w = 4.6,
		h = 3.2,
		rings = { { { 0.4, 0 }, { 4.2, 0 }, { 4.6, 3 }, { 3.3, 1.7 }, { 2.3, 3.2 }, { 1.3, 1.7 }, { 0, 3 } } },
	},
	-- round corners and holes
	Opener = {
		name = "Bottle opener, boss's birthday",
		w = 2.8,
		h = 5,
		rings = {
			ring(1.4, 0.95, 0.42, 20),
			{ { 0.6, 2.95, 0.3 }, { 2.2, 2.95, 0.3 }, { 2.2, 4.2, 0.4 }, { 0.6, 4.2, 0.4 } },
			{
				{ 0.55, 0, 0.7 },
				{ 2.25, 0, 0.7 },
				{ 2.05, 2.1, 0.5 },
				{ 2.8, 2.6, 0.5 },
				{ 2.8, 5, 0.9 },
				{ 0, 5, 0.9 },
				{ 0, 2.6, 0.5 },
				{ 0.75, 2.1, 0.5 },
			},
		},
	},
	Leberkaes = {
		name = "Leberkäse board",
		w = 5,
		h = 3.4,
		rings = {
			slab(0.5, 1.15, 1.15, 2.25, 0.32),
			{
				{ 0, 0.6, 0.5 },
				{ 0.8, 0, 0.5 },
				{ 4.6, 0, 0.4 },
				{ 5, 1.8, 0.8 },
				{ 4.5, 3.2, 0.9 },
				{ 2.6, 3.4, 1 },
				{ 0.5, 3.2, 0.9 },
			},
		},
	},
	Sign = {
		name = "eurofunk sign, tiny",
		w = 5,
		h = 3.4,
		rings = {
			ring(1.3, 1.7, 0.44, 20),
			bow(1.3, 1.7, 1.15, 1.65, -42, 42),
			bow(1.3, 1.7, 2.35, 2.85, -36, 36),
			slab(0, 0, 5, 3.4, 0.7),
		},
	},
	Cat = {
		name = "Key ring, IT cat",
		w = 4,
		h = 3.9,
		rings = {
			ring(1.25, 1.75, 0.4, 20),
			ring(2.75, 1.75, 0.4, 20),
			{
				{ 0.9, 0, 0.9 },
				{ 3.1, 0, 0.9 },
				{ 4, 1.1, 0.8 },
				{ 3.9, 3.9, 0.15 },
				{ 2.8, 3, 0.4 },
				{ 1.2, 3, 0.4 },
				{ 0.1, 3.9, 0.15 },
				{ 0, 1.1, 0.8 },
			},
		},
	},
	Mug = {
		name = "Mug, does not hold coffee",
		w = 4.4,
		h = 3.8,
		rings = {
			slab(3.05, 1.15, 3.75, 2.65, 0.33),
			{
				{ 0.35, 0, 0.5 },
				{ 2.65, 0, 0.5 },
				{ 2.8, 0.55, 0.15 },
				{ 4.4, 0.6, 0.8 },
				{ 4.4, 3.2, 0.8 },
				{ 2.95, 3.25, 0.15 },
				{ 3, 3.8, 0.1 },
				{ 0, 3.8, 0.1 },
			},
		},
	},
	Gear = {
		name = "Gear, spare",
		w = 4.3,
		h = 4.3,
		rings = { ring(2.15, 2.15, 0.62, 24), {} },
	},
	Cloud = {
		name = "The cloud, on premises",
		w = 5,
		h = 3.2,
		rings = {
			ring(2.5, 1.5, 0.5, 22),
			{
				{ 0, 0, 0.75 },
				{ 5, 0, 0.8 },
				{ 5, 1.8, 0.8 },
				{ 3.9, 1.9, 0.3 },
				{ 3.7, 3.2, 1 },
				{ 1.6, 3.2, 1 },
				{ 1.4, 2, 0.3 },
				{ 0, 1.8, 0.8 },
			},
		},
	},
}
do
	local teeth = gifts.Gear.rings[2]
	for i = 0, 6 do
		for k, r in { 1.5, 2.15, 2.15, 1.5 } do
			local a = (i + ({ -0.32, -0.2, 0.2, 0.32 })[k]) / 7 * math.pi * 2
			table.insert(teeth, { 2.15 + math.cos(a) * r, 2.15 + math.sin(a) * r, 0.16 })
		end
	end
end
Logic.straight = { "Doorstop", "Arrow", "House", "Star", "Tree", "Crown" }
Logic.curved = { "Opener", "Leberkaes", "Sign", "Cat", "Mug", "Gear", "Cloud" }

-- Side panel and top of the desk come in every round, each time a little different. Box 1 x 1.
local function side(kind: number, w: number, h: number, round: boolean): Shape
	local r = if round then 0.5 else 0
	local rings: { { Corner } } = {}
	local name = "Desk side panel"
	if kind == 1 then -- C leg
		table.insert(rings, {
			{ 0, 0, r },
			{ w, 0, r },
			{ w, h * 0.13, r },
			{ w * 0.62, h * 0.19, r },
			{ w * 0.62, h * 0.85, r },
			{ w * 0.92, h * 0.9, r * 0.6 },
			{ w * 0.92, h, r * 0.6 },
			{ 0.05 * w, h, r },
			{ 0.05 * w, h * 0.9, r * 0.6 },
			{ w * 0.22, h * 0.85, r },
			{ w * 0.22, h * 0.19, r },
			{ 0, h * 0.13, r },
		})
	elseif kind == 2 then -- two feet
		table.insert(rings, {
			{ 0, 0, r * 0.6 },
			{ w * 0.3, 0, r * 0.6 },
			{ w * 0.36, h * 0.14, r },
			{ w * 0.64, h * 0.14, r },
			{ w * 0.7, 0, r * 0.6 },
			{ w, 0, r * 0.6 },
			{ w * 0.88, h, r },
			{ w * 0.12, h, r },
		})
	else -- a step for the drawer
		table.insert(rings, {
			{ 0, 0, r },
			{ w, 0, r },
			{ w, h * 0.42, r * 1.4 },
			{ w * 0.62, h * 0.56, r * 1.4 },
			{ w * 0.62, h, r },
			{ 0, h, r },
		})
	end
	if round then
		table.insert(rings, 1, ring(w * (if kind == 3 then 0.31 else 0.42), h * 0.62, 0.46, 22))
	end
	return { name = name, w = w, h = h, rings = rings }
end
local function top(kind: number, w: number, h: number, round: boolean): Shape
	local r = if round then h * 0.42 else 0
	local rings: { { Corner } } = {}
	if kind == 1 then
		local c = h * 0.36
		table.insert(
			rings,
			if round
				then slab(0, 0, w, h, r)
				else { { 0, 0 }, { w, 0 }, { w, h - c }, { w - c, h }, { c, h }, { 0, h - c } }
		)
	elseif kind == 2 then
		table.insert(rings, {
			{ 0, 0, r },
			{ w, 0, r },
			{ w, h, r },
			{ w * 0.6, h, r * 0.4 },
			{ w * 0.57, h * 0.6, r * 0.4 },
			{ w * 0.43, h * 0.6, r * 0.4 },
			{ w * 0.4, h, r * 0.4 },
			{ 0, h, r },
		})
	else
		table.insert(rings, { { 0, 0, r }, { w, 0, r }, { w * 0.95, h, r }, { w * 0.05, h, r } })
	end
	if round then
		table.insert(rings, 1, ring(w * 0.82, h * 0.42, 0.42, 20))
	end
	return { name = if kind == 2 then "Cable cover" else "Desk top", w = w, h = h, rings = rings }
end

-- Corners become a fine line; sharp ones are marked.
local function trace(corners: { Corner }): { Point }
	local out: { Point } = {}
	local n = #corners
	for i, c in corners do
		local r = c[3] or 0
		if r <= 0 then
			table.insert(out, { x = c[1], y = c[2], sharp = r == 0 })
			continue
		end
		local a, b = corners[(i - 2) % n + 1], corners[i % n + 1]
		local ax, ay, bx, by = a[1] - c[1], a[2] - c[2], b[1] - c[1], b[2] - c[2]
		local la, lb = math.sqrt(ax * ax + ay * ay), math.sqrt(bx * bx + by * by)
		local ra, rb = math.min(r, la * 0.49), math.min(r, lb * 0.49)
		local x1, y1, x2, y2 =
			c[1] + ax / la * ra, c[2] + ay / la * ra, c[1] + bx / lb * rb, c[2] + by / lb * rb
		for k = 0, 7 do
			local t = k / 7
			local p, q, s = (1 - t) ^ 2, 2 * t * (1 - t), t * t
			table.insert(out, {
				x = x1 * p + c[1] * q + x2 * s,
				y = y1 * p + c[2] * q + y2 * s,
				sharp = false,
			})
		end
	end
	return out
end
-- Cells with the same distance; sharp corners stay sharp.
local function cells(line: { Point }): { Cell }
	local n = #line
	local first = 1
	for i, p in line do
		if p.sharp then
			first = i
			break
		end
	end
	local points: { Point } = {}
	local run: { Point } = { line[first] }
	for k = 1, n do
		local p = line[(first + k - 1) % n + 1]
		table.insert(run, p)
		if p.sharp or k == n then
			local long = 0
			for i = 2, #run do
				long += math.sqrt((run[i].x - run[i - 1].x) ^ 2 + (run[i].y - run[i - 1].y) ^ 2)
			end
			local count = math.max(math.round(long / Logic.CELL), 1)
			local at, gone, i = 0, 0, 2
			for step = 0, count - 1 do
				local want = long * step / count
				while i <= #run do
					local a, b = run[i - 1], run[i]
					local d = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
					if gone + d >= want - 1e-9 then
						at = if d > 0 then (want - gone) / d else 0
						table.insert(points, {
							x = a.x + (b.x - a.x) * at,
							y = a.y + (b.y - a.y) * at,
							sharp = step == 0 and run[1].sharp == true,
						})
						break
					end
					gone += d
					i += 1
				end
			end
			run = { p }
		end
	end
	local result: { Cell } = {}
	local count = #points
	for i, p in points do
		local a, b = points[(i - 2) % count + 1], points[i % count + 1]
		local dx, dy = b.x - a.x, b.y - a.y
		local d = math.max(math.sqrt(dx * dx + dy * dy), 1e-6)
		result[i] =
			{ x = p.x, y = p.y, nx = dy / d, ny = -dx / d, sharp = p.sharp == true, cut = false, off = 0 }
	end
	return result
end

local function make(
	round: Round,
	shape: Shape,
	kind: string,
	role: any,
	x: number,
	y: number,
	k: number,
	flip: boolean
)
	local piece: Piece = {
		id = #round.pieces + 1,
		kind = kind,
		name = shape.name,
		role = role,
		x = x,
		y = y,
		w = shape.w * k,
		h = shape.h * k,
		contours = {},
		thick = false,
		mirror = false,
		done = false,
		phase = #round.pieces * 1.7,
	}
	for order, corners in shape.rings do
		local moved: { Corner } = {}
		for i, c in corners do
			local r = c[3] or 0
			local at = if flip then #corners + 1 - i else i -- mirrored, but still against the clock
			moved[at] = {
				x + (c[1] - shape.w / 2) * k * (if flip then -1 else 1),
				y + (c[2] - shape.h / 2) * k,
				if r > 0 then r * k else r,
			}
		end
		local contour: Contour = {
			cells = cells(trace(moved)),
			open = 0,
			hole = order < #shape.rings,
			order = order,
			piece = piece.id,
			id = #round.contours + 1,
		}
		contour.open = #contour.cells
		round.cells += contour.open
		table.insert(piece.contours, contour)
		table.insert(round.contours, contour)
	end
	table.insert(round.pieces, piece)
end

local function shuffled(list: { string }, random: () -> number): { string }
	local copy = table.clone(list)
	for i = #copy, 2, -1 do
		local j = 1 + math.floor(random() * i)
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

function Logic.build(level: number, random: () -> number, gloves: boolean?): Round
	local rules = Logic.levels[level]
	local round: Round = {
		level = level,
		pieces = {},
		contours = {},
		film = rules.film,
		time = 0,
		x = 0,
		y = 0,
		vx = 0,
		vy = 0,
		speed = 0,
		beam = nil,
		at = 1,
		ok = false,
		latch = false,
		heat = 0,
		rest = 0,
		mirror = nil,
		state = "idle",
		burns = {},
		gloves = gloves == true,
		cells = 0,
		left = 0,
	}
	local function between(a: number, b: number): number
		return a + (b - a) * random()
	end
	local sheetW = Logic.RIGHT - Logic.LEFT
	local middle = (Logic.RIGHT + Logic.LEFT) / 2
	local turned = if random() < 0.5 then -1 else 1 -- side panel on the left or on the right
	local high = random() < 0.5 -- the long piece at the top or at the bottom
	local sw, sh = between(3.4, 4.1), between(6.4, 7.4)
	local gap = 0.75
	local cy = (Logic.TOP + Logic.BOTTOM) / 2
	local sideKind, topKind = 1 + math.floor(random() * 3), 1 + math.floor(random() * 3)
	make(
		round,
		side(sideKind, sw, sh, rules.curves),
		"Side" .. sideKind,
		"side",
		middle + turned * (-sheetW / 2 + gap + sw / 2),
		cy,
		1,
		turned < 0
	)
	-- what is left beside the side panel
	local free = sheetW - sw - gap * 3
	local fx = middle + turned * (sheetW / 2 - gap - free / 2)
	local tw, th = between(0.88, 0.97) * free, between(1.5, 1.8)
	local ty = if high then Logic.TOP - gap - th / 2 else Logic.BOTTOM + gap + th / 2
	make(round, top(topKind, tw, th, rules.curves), "Top" .. topKind, "top", fx, ty, 1, random() < 0.5)
	local names = shuffled(if rules.curves then Logic.curved else Logic.straight, random)
	local tall = Logic.TOP - Logic.BOTTOM - gap * 3 - th
	local gy = if high then Logic.BOTTOM + gap + tall / 2 else Logic.TOP - gap - tall / 2
	local wide = (free - gap * (rules.gifts - 1)) / rules.gifts
	for i = 1, rules.gifts do
		local shape = gifts[names[i]]
		local k = math.min(wide / shape.w, tall / shape.h, if rules.gifts == 1 then 1.4 else 1.25)
		make(
			round,
			shape,
			names[i],
			"gift",
			fx + (i - (rules.gifts + 1) / 2) * (wide + gap),
			gy,
			k,
			names[i] == "Arrow" and random() < 0.5
		)
	end
	if rules.thick then
		round.pieces[3 + math.floor(random() * rules.gifts)].thick = true
	end
	if rules.mirror then
		round.pieces[3 + math.floor(random() * rules.gifts)].mirror = true
	end
	round.left = round.cells
	round.x, round.y = middle, cy
	return round
end

-- Cells from one drawn piece of a line to the next: every second one, but never across a corner.
function Logic.joints(contour: Contour): { { number } }
	local list = contour.cells
	local n = #list
	local result = {}
	local i = 1
	while i <= n do
		local after = i + 1
		if after < n and not list[after].sharp then
			after += 1
		end
		table.insert(result, { i, (after - 1) % n + 1 })
		i = after
	end
	return result
end

-- The filled shape as few boxes as possible: { x, y, w, h }, middle at x, y. Holes stay open.
function Logic.strips(rings: { { Point } }, step: number): { { number } }
	local low: number = math.huge
	local high: number = -math.huge
	for _, points in rings do
		for _, p in points do
			low = if p.y < low then p.y else low
			high = if p.y > high then p.y else high
		end
	end
	local rows = math.max(math.ceil((high - low) / step), 1)
	local tall = (high - low) / rows
	local result: { { number } } = {}
	local open: { { number } } = {} -- {x1, x2, from row}
	local function close(bar: { number }, row: number)
		local h = (row - bar[3]) * tall
		table.insert(result, { (bar[1] + bar[2]) / 2, low + bar[3] * tall + h / 2, bar[2] - bar[1], h })
	end
	for row = 0, rows do
		local hits: { number } = {}
		if row < rows then
			local y = low + (row + 0.5) * tall
			for _, points in rings do
				for i, a in points do
					local b = points[i % #points + 1]
					if (a.y > y) ~= (b.y > y) then
						table.insert(hits, a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x))
					end
				end
			end
			table.sort(hits)
		end
		local next_: { { number } } = {}
		for i = 1, #hits - 1, 2 do
			local x1, x2 = hits[i], hits[i + 1]
			local bar = { x1, x2, row }
			for k, old in open do
				if math.abs(old[1] - x1) < 0.02 and math.abs(old[2] - x2) < 0.02 then
					bar = old
					table.remove(open, k)
					break
				end
			end
			table.insert(next_, bar)
		end
		for _, bar in open do
			close(bar, row)
		end
		open = next_
	end
	return result
end

-- Where things are ------------------------------------------------------------------------------

-- The warm sheet bends: every piece wanders a little. Returns the shift and a small turn.
function Logic.sway(round: Round, piece: Piece): (number, number, number)
	local bend = Logic.levels[round.level].bend
	if bend == 0 or piece.mirror or round.film then
		return 0, 0, 0
	end
	local warm = math.clamp((1 - round.left / round.cells) * 3, 0.25, 1) * bend
	local t = round.time
	return warm * math.sin(t * 0.8 + piece.phase),
		warm * 0.8 * math.sin(t * 0.63 + piece.phase * 2.1),
		warm * 0.09 * math.sin(t * 0.5 + piece.phase)
end
-- from the sheet to where it is now, and back
function Logic.out(round: Round, piece: Piece, x: number, y: number): (number, number)
	local dx, dy, turn = Logic.sway(round, piece)
	local c, s = math.cos(turn), math.sin(turn)
	local lx, ly = x - piece.x, y - piece.y
	return piece.x + dx + lx * c - ly * s, piece.y + dy + lx * s + ly * c
end
local function into(round: Round, piece: Piece, x: number, y: number): (number, number)
	local dx, dy, turn = Logic.sway(round, piece)
	local c, s = math.cos(turn), math.sin(turn)
	local lx, ly = x - piece.x - dx, y - piece.y - dy
	return piece.x + lx * c + ly * s, piece.y - lx * s + ly * c
end

function Logic.limits(piece: Piece?): (number, number) -- too slow below, too fast above
	if piece and piece.thick then
		return 0.35, 2.3
	elseif piece and piece.mirror then
		return 0.3, 4.2
	end
	return 0.6, 4.2
end
function Logic.blocked(round: Round, contour: Contour): boolean
	if contour.hole then
		return false
	end
	for _, other in round.pieces[contour.piece].contours do
		if other.hole and other.open > 0 then
			return true
		end
	end
	return false
end
-- Average distance to the line, in millimetres.
function Logic.mm(piece: Piece): number
	local sum, count = 0, 0
	for _, contour in piece.contours do
		for _, cell in contour.cells do
			if cell.cut then
				sum += math.abs(cell.off)
				count += 1
			end
		end
	end
	return math.max(math.round(sum / math.max(count, 1) * Logic.MM * 10) / 10, 0.1)
end
function Logic.average(round: Round): number
	local sum, count = 0, 0
	for _, piece in round.pieces do
		if piece.done then
			sum += Logic.mm(piece)
			count += 1
		end
	end
	return if count > 0 then sum / count else 0
end
function Logic.verdict(mm: number): string
	if mm <= 0.3 then
		return "Swiss watchmakers want your number."
	elseif mm <= 0.65 then
		return "That fits without a hammer."
	elseif mm <= 1.1 then
		return "That fits with a small hammer."
	end
	return "That fits. The hammer is over there."
end

local function mark(round: Round, contour: Contour, index: number, off: number)
	local cell = contour.cells[index]
	if not cell.cut then
		cell.cut, cell.off = true, math.clamp(off, -0.3, 0.3)
		contour.open -= 1
		round.left -= 1
	end
end
-- gaps nobody can see are closed
local function mend(round: Round, contour: Contour)
	local list = contour.cells
	local n = #list
	for i = 1, n do
		if not list[i].cut then
			local before, after = list[(i - 2) % n + 1], list[i % n + 1]
			local further = list[(i + 1) % n + 1]
			if before.cut and (after.cut or further.cut) then
				mark(round, contour, i, before.off)
			end
		end
	end
end

-- One frame. x, y = the mouse on the sheet, down = the button is held.
function Logic.step(round: Round, delta: number, x: number, y: number, down: boolean): { Event }
	local events: { Event } = {}
	local rules = Logic.levels[round.level]
	local function tell(what: any, contour: Contour?)
		table.insert(events, {
			what = what,
			contour = contour,
			piece = if contour then round.pieces[contour.piece] else nil,
			x = round.x,
			y = round.y,
		})
	end
	round.time += delta
	round.rest = math.max(round.rest - delta, 0)

	-- maintenance mode: over this piece the head runs the other way round
	if not round.beam then
		round.mirror = nil
		for _, piece in round.pieces do
			if piece.mirror and not piece.done and not round.film then
				if
					math.abs(x - piece.x) < piece.w / 2 + 0.5
					and math.abs(y - piece.y) < piece.h / 2 + 0.5
				then
					round.mirror = piece
				end
			end
		end
	end
	local tx: number = if round.mirror then 2 * round.mirror.x - x else x
	tx = math.clamp(tx, Logic.LEFT - 0.6, Logic.RIGHT + 0.6)
	local ty: number = math.clamp(y, Logic.BOTTOM - 0.6, Logic.TOP + 0.6)
	-- the head has some weight
	local left = math.min(delta, 0.1)
	local fromX, fromY = round.x, round.y
	while left > 1e-6 do
		local d = math.min(left, 1 / 120)
		local w = Logic.WEIGHT
		round.vx += ((tx - round.x) * w * w - round.vx * 2 * w) * d
		round.vy += ((ty - round.y) * w * w - round.vy * 2 * w) * d
		round.x += round.vx * d
		round.y += round.vy * d
		left -= d
	end
	local moved = math.sqrt((round.x - fromX) ^ 2 + (round.y - fromY) ^ 2) / math.max(delta, 1 / 1000)
	round.speed += (moved - round.speed) * (1 - math.exp(-delta / 0.08))

	if not down then
		round.beam, round.latch, round.state = nil, false, "idle"
		round.heat = math.max(round.heat - delta * 3, 0)
		return events
	end
	if round.latch then
		round.state = "idle"
		return events
	end

	if not round.beam then
		if round.film then
			round.latch = true
			tell("film")
			return events
		end
		local best, contour, index = Logic.START + (if round.gloves then 0.5 else 0), nil, 1
		local refused: Contour? = nil
		for _, one in round.contours do
			if one.open == 0 then
				continue
			end
			local piece = round.pieces[one.piece]
			local lx, ly = into(round, piece, round.x, round.y)
			local blocked = Logic.blocked(round, one)
			for i, cell in one.cells do
				if not cell.cut then
					local d = math.sqrt((cell.x - lx) ^ 2 + (cell.y - ly) ^ 2)
					if d < best then
						if blocked then
							refused = one
						else
							best, contour, index = d, one, i
						end
					end
				end
			end
		end
		if not contour then
			round.latch = true
			if refused then
				tell("order", refused)
			else
				tell("nothing")
			end
			return events
		end
		round.beam, round.at, round.ok, round.heat = contour, index, false, 0
		tell("start", contour)
	end

	local contour = round.beam :: Contour
	local piece = round.pieces[contour.piece]
	local slow, fast = Logic.limits(piece)
	local ease = (if piece.mirror then 1.35 else 1) * (if round.gloves then 1.25 else 1)
	local lx, ly = into(round, piece, round.x, round.y)
	local n = #contour.cells
	local window = math.min(7, n // 4)
	local d, index = math.huge, round.at
	for k = -window, window do
		local i = (round.at + k - 1) % n + 1
		local cell = contour.cells[i]
		local mine = (cell.x - lx) ^ 2 + (cell.y - ly) ^ 2
		if mine < d then
			d, index = mine, i
		end
	end
	d = math.sqrt(d)
	local cell = contour.cells[index]
	local off = (lx - cell.x) * cell.nx + (ly - cell.y) * cell.ny
	if d > rules.off * ease then
		round.beam, round.latch, round.state = nil, true, "idle"
		tell("off", contour)
		return events
	end
	local good = d <= Logic.TOLERANCE * ease and round.speed <= fast
	if good then
		mark(round, contour, index, off)
		if round.ok and index ~= round.at then
			-- everything between the last step and now
			local forward = (index - round.at) % n
			local way = if forward <= n / 2 then 1 else -1
			local i = round.at
			while i ~= index do
				mark(round, contour, i, off)
				i = (i + way - 1) % n + 1
			end
		end
	end
	round.at, round.ok = index, good

	-- standing still burns
	if round.speed < slow and round.rest == 0 then
		round.heat += delta / (rules.burn * (if piece.mirror then 1.6 else 1))
	else
		round.heat = math.max(round.heat - delta * 2.5, 0)
	end
	round.state = if round.speed > fast
		then "fast"
		elseif not good then "wide"
		elseif round.speed < slow then "slow"
		else "cut"
	if round.heat >= 1 then
		round.heat, round.rest = 0, 1.6
		table.insert(round.burns, { piece = piece.id, x = lx, y = ly })
		tell("burn", contour)
	end

	if contour.open > 0 and contour.open < n / 2 then
		mend(round, contour)
	end
	if contour.open == 0 then
		round.beam, round.latch, round.state, round.heat = nil, true, "idle", 0
		tell("contour", contour)
		if not contour.hole then
			piece.done = true
			tell("piece", contour)
			if round.left == 0 then
				tell("done", contour)
			end
		end
	end
	return events
end

function Logic.peel(round: Round)
	round.film = false
end

return Logic
