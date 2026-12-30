--!strict
--[[
Rules of Cable Rescue. Pure, tested by tests/tasks/CableRescue.luau. Units: studs on the board, y up.
A cable hangs in the curve y = line - SAG * (x - xa) * (xb - x). With the same SAG for all cables, y - SAG * x^2
turns every cable into a straight line, so "do two cables cross" is an exact test and matches the picture.
Always solvable: a puzzle is built untangled and then tangled with legal moves only. Every legal move can be undone.
]]
export type Pin = { x: number, y: number }
export type Plug = {
	id: number,
	device: string,
	pin: number,
	goal: number, -- a place in the untangled picture
	fixed: boolean, -- screwed to the wall
	hidden: boolean, -- comes later
	x: number?, -- held in the hand
	y: number?,
}
export type Cable = { id: number, a: number, b: number, length: number?, fairy: boolean, color: number }
export type Knot = { key: string, x: number, y: number, a: number, b: number?, plug: number? }
export type Puzzle = {
	pins: { Pin },
	plugs: { Plug },
	cables: { Cable },
	plan: { { number } }, -- {plug, pin}: one way to the solution
	tangled: number, -- knots at the start
	cat: number?, -- the cable she sits on
	late: number?, -- the plug that comes when half is done
	moves: number,
}
export type Rules = {
	puzzles: number,
	cols: number,
	rows: number,
	pins: number,
	plugs: { number },
	cables: { number },
	fixed: number,
	short: number,
	knots: number, -- at least this many at the start
	cat: boolean,
	late: boolean,
}

local Logic = {}

Logic.SAG = 0.026
Logic.LEFT, Logic.RIGHT, Logic.BOTTOM, Logic.TOP = -9.1, 6.0, -3.75, 4.05
Logic.TOUCH = 0.72 -- a cable this close to a foreign plug lies on it
Logic.SNAP, Logic.SNAP_GLOVES = 1.5, 2.3
Logic.PULL = 2.6 -- the hand is this far beyond a short cable ...
Logic.PATIENCE = 0.55 -- ... for this long: it snaps out

Logic.levels = {
	{
		puzzles = 2,
		cols = 4,
		rows = 3,
		pins = 10,
		plugs = { 4, 5 },
		cables = { 5, 7 },
		fixed = 0,
		short = 0,
		knots = 2,
		cat = false,
		late = false,
	},
	{
		puzzles = 1,
		cols = 5,
		rows = 4,
		pins = 15,
		plugs = { 8 },
		cables = { 11 },
		fixed = 2,
		short = 2,
		knots = 6,
		cat = false,
		late = false,
	},
	{
		puzzles = 1,
		cols = 5,
		rows = 4,
		pins = 16,
		plugs = { 8 },
		cables = { 11 },
		fixed = 1,
		short = 2,
		knots = 7,
		cat = true,
		late = true,
	},
} :: { Rules }

-- "Socket" is the one with the many holes: it goes to the plug with the most cables
Logic.devices = {
	"Charger",
	"Lamp",
	"Phone",
	"Mouse",
	"Router",
	"Fan",
	"Speaker",
	"Screen",
	"Mug",
	"Headset",
}

-- Curves --------------------------------------------------------------------------------------

function Logic.at(puzzle: Puzzle, id: number): (number, number)
	local plug = puzzle.plugs[id]
	if plug.x and plug.y then
		return plug.x, plug.y
	end
	local pin = puzzle.pins[plug.pin]
	return pin.x, pin.y
end
function Logic.curve(ax: number, ay: number, bx: number, by: number, t: number): (number, number)
	local x = ax + (bx - ax) * t
	return x, ay + (by - ay) * t - Logic.SAG * (bx - ax) ^ 2 * t * (1 - t)
end
local function bend(x: number, y: number): number
	return y - Logic.SAG * x * x
end
local function cross(
	ax: number,
	ay: number,
	bx: number,
	by: number,
	cx: number,
	cy: number,
	dx: number,
	dy: number
): number?
	local rx, ry, sx, sy = bx - ax, by - ay, dx - cx, dy - cy
	local down = rx * sy - ry * sx
	if math.abs(down) < 1e-9 then
		return nil
	end
	local t = ((cx - ax) * sy - (cy - ay) * sx) / down
	local u = ((cx - ax) * ry - (cy - ay) * rx) / down
	if t > 0 and t < 1 and u > 0 and u < 1 then
		return t
	end
	return nil
end
-- How close a hanging cable comes to a point, and where.
local function near(
	ax: number,
	ay: number,
	bx: number,
	by: number,
	px: number,
	py: number
): (number, number, number)
	local best, nx, ny = math.huge, 0, 0
	local x0, y0 = ax, ay
	for i = 1, 14 do
		local x1, y1 = Logic.curve(ax, ay, bx, by, i / 14)
		local dx, dy = x1 - x0, y1 - y0
		local long = dx * dx + dy * dy
		local t = if long < 1e-9 then 0 else math.clamp(((px - x0) * dx + (py - y0) * dy) / long, 0, 1)
		local x, y = x0 + dx * t, y0 + dy * t
		local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
		if d < best then
			best, nx, ny = d, x, y
		end
		x0, y0 = x1, y1
	end
	return best, nx, ny
end

-- All knots of the picture as it is now, also with a plug in the hand. only = just the knots of this cable.
function Logic.knots(puzzle: Puzzle, only: number?): { Knot }
	local list: { Knot } = {}
	local cables = puzzle.cables
	local x, y, on = {}, {}, {}
	for _, plug in puzzle.plugs do
		x[plug.id], y[plug.id] = Logic.at(puzzle, plug.id)
		on[plug.id] = not plug.hidden
	end
	for i, one in cables do
		local a, b = one.a, one.b
		if not (on[a] and on[b]) then
			continue
		end
		for j = i + 1, #cables do
			local two = cables[j]
			local c, d = two.a, two.b
			if only and only ~= one.id and only ~= two.id then
				continue
			end
			if a == c or a == d or b == c or b == d or not (on[c] and on[d]) then
				continue
			end
			local t = cross(
				x[a],
				bend(x[a], y[a]),
				x[b],
				bend(x[b], y[b]),
				x[c],
				bend(x[c], y[c]),
				x[d],
				bend(x[d], y[d])
			)
			if t then
				local kx, ky = Logic.curve(x[a], y[a], x[b], y[b], t)
				table.insert(list, { key = `c{one.id}-{two.id}`, x = kx, y = ky, a = one.id, b = two.id })
			end
		end
		for _, plug in puzzle.plugs do
			local id = plug.id
			if id ~= a and id ~= b and on[id] and (not only or only == one.id) then
				local d, kx, ky = near(x[a], y[a], x[b], y[b], x[id], y[id])
				if d < Logic.TOUCH then
					table.insert(list, { key = `p{one.id}-{id}`, x = kx, y = ky, a = one.id, plug = id })
				end
			end
		end
	end
	return list
end
-- Which cables have at least one knot.
function Logic.tangled(knots: { Knot }): { [number]: boolean }
	local result: { [number]: boolean } = {}
	for _, knot in knots do
		result[knot.a] = true
		if knot.b then
			result[knot.b] = true
		end
	end
	return result
end

-- Moves ---------------------------------------------------------------------------------------

local function gap(a: Pin, b: Pin): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end
function Logic.plugOn(puzzle: Puzzle, pin: number): Plug?
	for _, plug in puzzle.plugs do
		if plug.pin == pin and not plug.hidden then
			return plug
		end
	end
	return nil
end
-- The cat holds both ends of her cable.
function Logic.held(puzzle: Puzzle, id: number): "fixed" | "cat" | nil
	if puzzle.plugs[id].fixed then
		return "fixed"
	end
	local cable = puzzle.cat and puzzle.cables[puzzle.cat]
	if cable and (cable.a == id or cable.b == id) then
		return "cat"
	end
	return nil
end
-- nil = fine. A pin with a plug on it means that the two change places.
function Logic.refuse(puzzle: Puzzle, id: number, pin: number): "fixed" | "cat" | "short" | "same" | nil
	local plug = puzzle.plugs[id]
	if plug.pin == pin then
		return "same"
	end
	local other = Logic.plugOn(puzzle, pin)
	local why = Logic.held(puzzle, id) or (other and Logic.held(puzzle, other.id))
	if why then
		return why
	end
	for _, cable in puzzle.cables do
		if cable.length then
			local ends = { cable.a, cable.b }
			local pins = {}
			for i, one in ends do
				pins[i] = if one == id
					then pin
					elseif other and one == other.id then plug.pin
					else puzzle.plugs[one].pin
			end
			if gap(puzzle.pins[pins[1]], puzzle.pins[pins[2]]) > cable.length + 1e-6 then
				return "short"
			end
		end
	end
	return nil
end
local function put(puzzle: Puzzle, id: number, pin: number)
	local plug = puzzle.plugs[id]
	local other = Logic.plugOn(puzzle, pin)
	if other then
		other.pin = plug.pin
	end
	plug.pin = pin
end
-- Puts a plug on a pin. False and nothing happens when it is not allowed.
function Logic.move(puzzle: Puzzle, id: number, pin: number): boolean
	if Logic.refuse(puzzle, id, pin) then
		return false
	end
	put(puzzle, id, pin)
	puzzle.moves += 1
	return true
end
function Logic.pinAt(puzzle: Puzzle, x: number, y: number, gloves: boolean?): number?
	local best, found = if gloves then Logic.SNAP_GLOVES else Logic.SNAP, nil
	for i, pin in puzzle.pins do
		local d = math.sqrt((pin.x - x) ^ 2 + (pin.y - y) ^ 2)
		if d < best then
			best, found = d, i
		end
	end
	return found
end
-- Where a plug can really be while the hand is at x, y: short cables pull it back.
-- Also: how far the hand is beyond the worst cable, and which one.
function Logic.reach(puzzle: Puzzle, id: number, x: number, y: number): (number, number, number, number?)
	local over, which = 0, nil
	local px, py = x, y
	for _ = 1, 4 do
		for _, cable in puzzle.cables do
			local long = cable.length
			if long and (cable.a == id or cable.b == id) then
				local ox, oy = Logic.at(puzzle, if cable.a == id then cable.b else cable.a)
				local hand = math.sqrt((x - ox) ^ 2 + (y - oy) ^ 2) - long
				if hand > over then
					over, which = hand, cable.id
				end
				local d = math.sqrt((px - ox) ^ 2 + (py - oy) ^ 2)
				local most = long + 0.7 * (1 - math.exp(-math.max(hand, 0) / 2))
				if d > most then
					px, py = ox + (px - ox) * most / d, oy + (py - oy) * most / d
				end
			end
		end
	end
	return px, py, over, which
end

-- Somebody plugs in one more cable: the late plug takes the free pin that makes the most trouble.
function Logic.arrive(puzzle: Puzzle): number?
	local id = puzzle.late
	if not id or not puzzle.plugs[id].hidden then
		return nil
	end
	local plug = puzzle.plugs[id]
	local free = {}
	for i in puzzle.pins do
		if not Logic.plugOn(puzzle, i) then
			table.insert(free, i)
		end
	end
	plug.hidden = false
	local best, found = -1, free[1]
	for _, pin in free do
		plug.pin = pin
		local count = #Logic.knots(puzzle)
		if count > best then
			best, found = count, pin
		end
	end
	plug.pin = found
	return id
end
function Logic.halfDone(puzzle: Puzzle): boolean
	return puzzle.moves > 0 and #Logic.knots(puzzle) <= puzzle.tangled / 2
end
function Logic.solved(puzzle: Puzzle): boolean
	return #Logic.knots(puzzle) == 0
		and not puzzle.cat
		and not (puzzle.late and puzzle.plugs[puzzle.late].hidden)
end

-- Building ------------------------------------------------------------------------------------

local function shuffle(list: { any }, random: () -> number)
	for i = #list, 2, -1 do
		local j = 1 + math.floor(random() * i)
		list[i], list[j] = list[j], list[i]
	end
end

local function makePins(rules: Rules, random: () -> number): { Pin }
	local cells = {}
	for i = 1, rules.cols * rules.rows do
		cells[i] = i
	end
	shuffle(cells, random)
	local pins = {}
	local w = (Logic.RIGHT - Logic.LEFT) / (rules.cols - 1)
	local h = (Logic.TOP - Logic.BOTTOM) / (rules.rows - 1)
	for i = 1, rules.pins do
		local col, row = (cells[i] - 1) % rules.cols, (cells[i] - 1) // rules.cols
		-- every second column sits a little higher, so that cables find a way between
		local shift = if col % 2 == 0 then -0.22 else 0.22
		pins[i] = {
			x = Logic.LEFT + col * w + (random() - 0.5) * 0.7,
			y = Logic.BOTTOM + row * h + shift + (random() - 0.5) * 0.3,
		}
	end
	return pins
end

local function attempt(rules: Rules, stage: number, random: () -> number): Puzzle?
	local count = rules.plugs[stage]
	local total = count + (if rules.late then 1 else 0)
	local pins = makePins(rules, random)
	local puzzle: Puzzle =
		{ pins = pins, plugs = {}, cables = {}, plan = {}, tangled = 0, cat = nil, late = nil, moves = 0 }
	for id = 1, total do -- the pins are in random order already
		puzzle.plugs[id] = { id = id, device = "", pin = id, goal = id, fixed = false, hidden = false }
	end

	-- cables without a knot, short ones first (more or less)
	local pairs_: { { a: number, b: number, d: number } } = {}
	for a = 1, total do
		for b = a + 1, total do
			table.insert(pairs_, { a = a, b = b, d = gap(pins[a], pins[b]) * (0.6 + random() * 0.9) })
		end
	end
	table.sort(
		pairs_,
		function(one: { a: number, b: number, d: number }, two: { a: number, b: number, d: number }): boolean
			return one.d < two.d
		end
	)
	local degree, group = table.create(total, 0), {}
	for i = 1, total do
		group[i] = i
	end
	local wanted = rules.cables[stage]
	for round = 1, 2 do -- first everything gets connected, then the rest
		for _, pair in pairs_ do
			local a, b = pair.a, pair.b
			local late = rules.late and b == total
			local most = if late then 2 else 4
			local full = if late then degree[b] >= most else #puzzle.cables >= wanted
			if full and not (round == 1 and group[a] ~= group[b]) then
				continue
			end
			if
				pair.d < 0
				or degree[a] >= 5
				or degree[b] >= most + 1
				or (round == 1 and group[a] == group[b])
			then
				continue
			end
			local cable: Cable = { id = #puzzle.cables + 1, a = a, b = b, fairy = false, color = 0 }
			table.insert(puzzle.cables, cable)
			if #Logic.knots(puzzle, cable.id) > 0 then
				table.remove(puzzle.cables)
				continue
			end
			pair.d = -1
			degree[a] += 1
			degree[b] += 1
			local from, to = group[b], group[a]
			for i = 1, total do
				if group[i] == from then
					group[i] = to
				end
			end
		end
	end
	for i = 2, total do
		if group[i] ~= group[1] then
			return nil
		end
	end
	if #puzzle.cables < wanted then
		return nil
	end

	-- who is who
	local names = table.clone(Logic.devices)
	shuffle(names, random)
	local hub = 1
	for id = 1, count do
		if degree[id] > degree[hub] then
			hub = id
		end
	end
	for id = 1, total do
		puzzle.plugs[id].device = if id == hub then "Socket" else names[id]
	end
	local order = {}
	for id = 1, count do
		if id ~= hub then
			table.insert(order, id)
		end
	end
	shuffle(order, random)
	for i = 1, rules.fixed do
		puzzle.plugs[if i == 1 then hub else order[i]].fixed = true
	end
	local last = rules.late and total or 0
	if last > 0 then
		puzzle.late = last
		puzzle.plugs[last].hidden = true
	end
	local paint = {}
	for i = 1, #puzzle.cables do
		paint[i] = i
	end
	shuffle(paint, random)
	for i, cable in puzzle.cables do
		cable.color = paint[i]
	end
	-- fairy lights on the longest one that is there from the start
	local longest, far = nil, 0
	for _, cable in puzzle.cables do
		local d = gap(pins[cable.a], pins[cable.b])
		if d > far and cable.b ~= last then
			longest, far = cable, d
		end
	end
	if longest and (stage > 1 or rules.puzzles == 1) then
		longest.fairy = true
	end
	local short = 0
	for _, i in paint do
		local cable = puzzle.cables[i]
		if short < rules.short and cable ~= longest and cable.b ~= last then
			local movable = not (puzzle.plugs[cable.a].fixed and puzzle.plugs[cable.b].fixed)
			if movable then
				cable.length = math.max(gap(pins[cable.a], pins[cable.b]) + 1.2, 6.4)
				short += 1
			end
		end
	end
	if short < rules.short then
		return nil
	end

	-- tangle it, backwards from the solution
	local steps = {}
	for lap = 1, 3 do
		if lap > 1 and #Logic.knots(puzzle) >= rules.knots then
			break
		end
		shuffle(order, random)
		if rules.fixed == 0 and lap == 1 then
			table.insert(order, 1, hub)
		end
		for _, id in order do
			local plug = puzzle.plugs[id]
			if plug.fixed then
				continue
			end
			local best, found = #Logic.knots(puzzle) - (if lap == 1 then 2 else 0), nil
			for _ = 1, 5 do
				local pin = 1 + math.floor(random() * #pins)
				if not Logic.refuse(puzzle, id, pin) then
					local was = plug.pin
					put(puzzle, id, pin)
					local score = #Logic.knots(puzzle) + random() * 0.9
					put(puzzle, id, was)
					if score > best then
						best, found = score, pin
					end
				end
			end
			if found then
				table.insert(steps, 1, { id, plug.pin })
				put(puzzle, id, found)
			end
		end
	end
	puzzle.plan = steps
	local knots = Logic.knots(puzzle)
	puzzle.tangled = #knots
	if puzzle.tangled < rules.knots or #steps < 2 then
		return nil
	end
	-- not everything in one heap, every knot has to be readable
	local heap = 0
	for i, one in knots do
		for j = i + 1, #knots do
			if math.abs(one.x - knots[j].x) < 0.75 and math.abs(one.y - knots[j].y) < 0.75 then
				heap += 1
			end
		end
	end
	if heap > (if rules.knots > 6 then 3 elseif rules.knots > 2 then 2 else 0) then
		return nil
	end

	if rules.cat then
		-- a long cable with a knot, away from the plugs
		local tangled = Logic.tangled(Logic.knots(puzzle))
		local best, found = 0, nil
		for _, cable in puzzle.cables do
			local a, b = puzzle.plugs[cable.a], puzzle.plugs[cable.b]
			if b.id == last or a.fixed or b.fixed or not tangled[cable.id] or cable.length then
				continue
			end
			local ax, ay = Logic.at(puzzle, a.id)
			local bx, by = Logic.at(puzzle, b.id)
			if math.abs(ax - bx) < 5 or math.abs(ay - by) > math.abs(ax - bx) * 0.75 then
				continue
			end
			local x, y = Logic.curve(ax, ay, bx, by, 0.5)
			local free = math.huge
			for _, plug in puzzle.plugs do
				if not plug.hidden then
					local px, py = Logic.at(puzzle, plug.id)
					free = math.min(free, math.max(math.abs(px - x) / 2.2, math.abs(py - y - 0.7) / 1.5))
				end
			end
			if free >= 1 and y < 3 and free > best then
				best, found = free, cable.id
			end
		end
		if not found then
			return nil
		end
		puzzle.cat = found
	end
	return puzzle
end

function Logic.build(level: number, stage: number, random: () -> number): Puzzle
	local rules = Logic.levels[level]
	for _ = 1, 400 do
		local puzzle = attempt(rules, stage, random)
		if puzzle then
			return puzzle
		end
	end
	error("Cable Rescue: no puzzle found")
end

-- One line for people who compare.
function Logic.verdict(moves: number, plan: number): string
	if moves < plan then
		return `{moves} moves. The plan needed {plan}. Show-off.`
	elseif moves == plan then
		return `{moves} moves. Exactly like the plan. There was a plan?`
	end
	return `{moves} moves. The plan needed {plan}, but the plan had coffee.`
end

return Logic
