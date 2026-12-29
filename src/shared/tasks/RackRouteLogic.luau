--!strict
--[[
Rules of Rack & Route: connect the two ports of every colour through a grid of cable ducts. Pure, no Roblox.
Cells are numbered row by row from the top left. A solution that fills every free duct is built first, the ports are
its ends, so each rack can be solved, also completely full. The game never needs the full one.
]]
export type Rand = () -> number -- 0 <= x < 1
export type Thing = {
	kind: "fan" | "power" | "old",
	col: number,
	row: number,
	w: number,
	h: number,
	cells: { number },
}
export type Wire = {
	a: number, -- port cells
	b: number,
	path: { number }, -- laid so far, starts at the port where the player began
	done: boolean,
	solution: { number },
}
export type Move = { wire: number, from: number, to: number, along: { number }, done: boolean }
export type Rack = {
	level: number,
	cols: number,
	rows: number,
	wires: { Wire },
	things: { Thing },
	blocked: { [number]: boolean },
	tunnel: { number }?, -- two cells: what goes in at one comes out at the other
	move: Move?, -- the port that the goblin moves
	flying: boolean, -- the dragged cable came out of the tunnel, the mouse is not there yet
}
export type Step = { moved: boolean, popped: { number }, wrong: number?, done: boolean, tunnel: boolean }
export type Level = { cols: number, rows: number, racks: number, colours: { number }, hard: { number } }

local Logic = {}

-- racks: how many per round. hard: wanted share of failures when every cable simply takes the shortest way
Logic.levels = {
	{ cols = 5, rows = 5, racks = 2, colours = { 4, 4 }, hard = { 0.35, 0.65 } },
	{ cols = 7, rows = 5, racks = 2, colours = { 5, 6 }, hard = { 0.6, 0.8 } },
	{ cols = 8, rows = 6, racks = 1, colours = { 6 }, hard = { 0.9 } },
} :: { Level }

local function pick(rand: Rand, count: number): number
	return math.min(math.floor(rand() * count) + 1, count)
end
function Logic.spot(rack: { cols: number }, cell: number): (number, number)
	return (cell - 1) % rack.cols + 1, (cell - 1) // rack.cols + 1
end
function Logic.cell(rack: { cols: number, rows: number }, col: number, row: number): number?
	if col < 1 or row < 1 or col > rack.cols or row > rack.rows then
		return nil
	end
	return (row - 1) * rack.cols + col
end
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
function Logic.near(rack: { cols: number, rows: number }, cell: number): { number }
	local col, row = Logic.spot(rack, cell)
	local list = {}
	for _, side in SIDES do
		local other = Logic.cell(rack, col + side[1], row + side[2])
		if other then
			table.insert(list, other)
		end
	end
	return list
end
function Logic.touches(rack: { cols: number, rows: number }, a: number, b: number): boolean
	return table.find(Logic.near(rack, a), b) ~= nil
end
local function distance(rack: { cols: number }, a: number, b: number): number
	local ac, ar = Logic.spot(rack, a)
	local bc, br = Logic.spot(rack, b)
	return math.abs(ac - bc) + math.abs(ar - br)
end

-- Building a rack ------------------------------------------------------------------------------

type Plan = { cols: number, rows: number, blocked: { [number]: boolean }, tunnel: { number }? }

local function other(plan: { tunnel: { number }? }, cell: number): number?
	local t = plan.tunnel
	return if t and t[1] == cell then t[2] elseif t and t[2] == cell then t[1] else nil
end

local function cut(list: { number }, from: number, to: number): { number }
	return if from > to then {} else table.move(list, from, to, 1, {})
end
local function flip(list: { number }): { number }
	local new = {}
	for i = #list, 1, -1 do
		table.insert(new, list[i])
	end
	return new
end
local function join(a: { number }, b: { number }): { number }
	return table.move(b, 1, #b, #a + 1, table.clone(a))
end

-- Covers all free cells with `count` paths: many tiny ones first, then they grow into each other.
local function cover(plan: Plan, count: number, rand: Rand): { { number } }?
	local paths: { { number } } = {}
	local free = 0
	for cell = 1, plan.cols * plan.rows do
		if not plan.blocked[cell] then
			free += 1
			local twin = other(plan, cell)
			if twin == nil then
				table.insert(paths, { cell })
			elseif twin > cell then
				table.insert(paths, { cell, twin })
			end
		end
	end
	local longest = math.ceil(free / count * 1.9)
	local function good(): boolean
		if #paths ~= count then
			return false
		end
		for _, path in paths do
			local a, b = path[1], path[#path]
			if
				#path < 3
				or #path > longest
				or other(plan, a)
				or other(plan, b)
				or distance(plan, a, b) < 2
			then
				return false
			end
		end
		return true
	end
	for turn = 1, 2600 do
		if #paths == count and turn % 4 == 0 and good() then
			return paths
		end
		local p = pick(rand, #paths)
		local path = paths[p]
		if rand() < 0.5 then
			path = flip(path)
		end
		local near = Logic.near(plan, path[#path])
		local to = near[pick(rand, #near)]
		if plan.blocked[to] then
			continue
		end
		local q, at = 0, 0
		for i, candidate in paths do
			local found = table.find(candidate, to)
			if found then
				q, at = i, found
				break
			end
		end
		local second = paths[q]
		if q == p then
			at = table.find(path, to) :: number
			if at < #path - 1 and other(plan, path[at]) ~= path[at + 1] then
				paths[p] = join(cut(path, 1, at), flip(cut(path, at + 1, #path)))
			end
			continue
		end
		if (at == 1 or at == #second) and #paths > count then
			if #path + #second <= longest then
				paths[p] = join(path, if at == 1 then second else flip(second))
				table.remove(paths, q)
			end
			continue
		end
		-- takes the cell and one side of the other path
		if rand() < 0.5 then
			second = flip(second)
			at = #second + 1 - at
		end
		if at > 1 and other(plan, second[at - 1]) ~= second[at] then
			paths[p] = join(path, cut(second, at, #second))
			paths[q] = cut(second, 1, at - 1)
		end
	end
	return nil
end

-- Shortest way through free cells, nil when there is none. `taken` = cells that cannot be used.
local function route(
	plan: Plan,
	from: number,
	to: number,
	taken: { [number]: any },
	most: number?
): { number }?
	local back: { [number]: number } = { [from] = from }
	local queue, head = { from }, 1
	local steps: { [number]: number } = { [from] = 0 }
	while head <= #queue do
		local cell = queue[head]
		head += 1
		if cell == to then
			local path = { cell }
			while cell ~= from do
				cell = back[cell]
				table.insert(path, 1, cell)
			end
			return path
		end
		if most and steps[cell] >= most then
			continue
		end
		local came = back[cell]
		local twin = other(plan, cell)
		-- whoever is in the tunnel has to come out on the other side
		local exits = if twin and came ~= twin then { twin } else Logic.near(plan, cell)
		for _, nextCell in exits do
			if
				back[nextCell] == nil
				and not plan.blocked[nextCell]
				and (nextCell == to or not taken[nextCell])
			then
				back[nextCell] = cell
				steps[nextCell] = steps[cell] + 1
				table.insert(queue, nextCell)
			end
		end
	end
	return nil
end
Logic.route = route

-- Share of tries that end in a dead end when each cable takes the shortest way.
local function hardness(plan: Plan, paths: { { number } }, rand: Rand): number
	local failed = 0
	for _ = 1, 8 do
		local taken: { [number]: boolean } = {}
		local order = {}
		for i, path in paths do
			taken[path[1]], taken[path[#path]] = true, true
			table.insert(order, pick(rand, #order + 1), i)
		end
		for _, i in order do
			local path = paths[i]
			local way = route(plan, path[1], path[#path], taken)
			if not way then
				failed += 1
				break
			end
			for _, cell in way do
				taken[cell] = true
			end
		end
	end
	return failed / 8
end
local function looseness(plan: Plan, paths: { { number } }): number -- cables that touch themselves look silly
	local sum = 0
	for _, path in paths do
		for i = 1, #path - 3 do
			for k = i + 3, #path do
				if Logic.touches(plan, path[i], path[k]) then
					sum += 1
				end
			end
		end
	end
	return sum
end

local function block(
	plan: Plan,
	things: { Thing },
	kind: any,
	col: number,
	row: number,
	w: number,
	h: number
): boolean
	local cells = {}
	for r = row, row + h - 1 do
		for c = col, col + w - 1 do
			local cell = Logic.cell(plan, c, r)
			if not cell or plan.blocked[cell] then
				return false
			end
			table.insert(cells, cell)
		end
	end
	for _, cell in cells do
		plan.blocked[cell] = true
	end
	table.insert(things, { kind = kind, col = col, row = row, w = w, h = h, cells = cells })
	return true
end
-- no free cell may be a dead end behind the machines
local function open(plan: Plan): boolean
	local free, first = 0, nil
	for cell = 1, plan.cols * plan.rows do
		if not plan.blocked[cell] then
			free += 1
			first = first or cell
			local ways = if other(plan, cell) then 1 else 0
			for _, near in Logic.near(plan, cell) do
				ways += if plan.blocked[near] then 0 else 1
			end
			if ways < 2 then
				return false
			end
		end
	end
	local seen, queue = { [first :: number] = true }, { first :: number }
	local count = 0
	while #queue > 0 do
		local cell = table.remove(queue) :: number
		count += 1
		local list = Logic.near(plan, cell)
		local twin = other(plan, cell)
		if twin then
			table.insert(list, twin)
		end
		for _, near in list do
			if not plan.blocked[near] and not seen[near] then
				seen[near] = true
				table.insert(queue, near)
			end
		end
	end
	return count == free
end

local function furnish(level: number, number: number, rand: Rand): (Plan, { Thing })
	local info = Logic.levels[level]
	while true do
		local plan: Plan = { cols = info.cols, rows = info.rows, blocked = {}, tunnel = nil }
		local things: { Thing } = {}
		if level == 2 then
			if number == 1 then
				-- one big fan, one power supply
				block(plan, things, "fan", 1 + pick(rand, 4), pick(rand, 4), 2, 2)
				block(plan, things, "power", pick(rand, 6), pick(rand, 5), 2, 1)
			else
				block(plan, things, "power", pick(rand, 6), pick(rand, 5), 2, 1)
				block(plan, things, "fan", pick(rand, 7), pick(rand, 5), 1, 1)
				block(plan, things, "fan", pick(rand, 7), pick(rand, 5), 1, 1)
			end
		elseif level == 3 then
			for i = 1, 2 do
				-- old cables: one hangs down from the top, one comes in from a side
				if i == 1 then
					block(plan, things, "old", 1 + pick(rand, 6), 1, 1, 2 + pick(rand, 2) - 1)
				else
					local w = 2 + pick(rand, 2) - 1
					block(plan, things, "old", if rand() < 0.5 then 1 else 9 - w, 2 + pick(rand, 3), w, 1)
				end
			end
			local a, b = pick(rand, 48), pick(rand, 48)
			if a > b then
				a, b = b, a
			end
			if plan.blocked[a] or plan.blocked[b] or distance(plan, a, b) < 5 then
				continue
			end
			plan.tunnel = { a, b }
		end
		local wanted = if level == 1 then 0 elseif level == 2 and number == 2 then 3 else 2
		if #things == wanted and open(plan) then
			return plan, things
		end
	end
end

-- The goblin moves a port along the last two cells of its cable, so the solution stays the same.
local function planMove(plan: Plan, paths: { { number } }, rand: Rand): Move?
	local first = pick(rand, #paths)
	for i = 0, #paths - 1 do
		local wire = (first + i - 1) % #paths + 1
		local path = paths[wire]
		local n = #path
		if n >= 6 then
			local from = path[n - 2]
			local clean = not (other(plan, from) or other(plan, path[n - 1]) or other(plan, path[n - 3]))
			if clean and distance(plan, path[1], from) >= 2 then
				return {
					wire = wire,
					from = from,
					to = path[n],
					along = { from, path[n - 1], path[n] },
					done = false,
				}
			end
		end
	end
	return nil
end

function Logic.deal(level: number, number: number, rand: Rand): Rack
	local info = Logic.levels[level]
	local best: Rack? = nil
	local bestScore = math.huge
	local tries = 0
	while best == nil or tries < 14 do
		tries += 1
		local plan, things = furnish(level, number, rand)
		local paths = cover(plan, info.colours[number], rand)
		if not paths then
			continue
		end
		local move = if level == 3 then planMove(plan, paths, rand) else nil
		if level == 3 and not move then
			continue
		end
		local score = math.abs(hardness(plan, paths, rand) - info.hard[number]) * 10
			+ looseness(plan, paths) * 0.5
		if score < bestScore then
			bestScore = score
			local wires: { Wire } = {}
			for i, path in paths do
				local last = if move and move.wire == i then move.from else path[#path]
				wires[i] = { a = path[1], b = last, path = {}, done = false, solution = path }
			end
			if move then
				plan.blocked[move.to] = true -- the empty place of the port, closed until it moves
			end
			best = {
				level = level,
				cols = plan.cols,
				rows = plan.rows,
				wires = wires,
				things = things,
				blocked = plan.blocked,
				tunnel = plan.tunnel,
				move = move,
				flying = false,
			}
		end
	end
	return best :: Rack
end

-- Playing --------------------------------------------------------------------------------------

function Logic.portAt(rack: Rack, cell: number): number?
	for i, wire in rack.wires do
		if wire.a == cell or wire.b == cell then
			return i
		end
	end
	return nil
end
function Logic.wireAt(rack: Rack, cell: number): number?
	for i, wire in rack.wires do
		if table.find(wire.path, cell) then
			return i
		end
	end
	return nil
end
function Logic.twin(rack: Rack, cell: number): number?
	return other(rack, cell)
end
local function shorten(rack: Rack, wire: Wire, length: number)
	-- nothing ends inside the tunnel
	if
		length >= 1
		and other(rack, wire.path[length])
		and other(rack, wire.path[length]) ~= wire.path[length - 1]
	then
		length -= 1
	end
	for i = #wire.path, length + 1, -1 do
		wire.path[i] = nil
	end
	wire.done = false
end
function Logic.pull(rack: Rack, index: number): boolean
	local wire = rack.wires[index]
	local was = #wire.path > 0
	wire.path, wire.done = {}, false
	return was
end
-- Takes a port or a cable into the hand. Returns the colour.
function Logic.grab(rack: Rack, cell: number): number?
	rack.flying = false
	local port = Logic.portAt(rack, cell)
	if port then
		local wire = rack.wires[port]
		wire.path, wire.done = { cell }, false
		return port
	end
	local index = Logic.wireAt(rack, cell)
	if index then
		local wire = rack.wires[index]
		shorten(rack, wire, table.find(wire.path, cell) :: number)
	end
	return index
end
function Logic.goal(rack: Rack, index: number): number -- the port where the dragged cable has to go
	local wire = rack.wires[index]
	return if wire.path[1] == wire.b then wire.a else wire.b
end

local function put(rack: Rack, index: number, cell: number, result: Step)
	local wire = rack.wires[index]
	local owner = Logic.wireAt(rack, cell)
	if owner and owner ~= index then
		Logic.pull(rack, owner)
		table.insert(result.popped, owner)
	end
	table.insert(wire.path, cell)
	result.moved = true
	local twin = other(rack, cell)
	if twin and wire.path[#wire.path - 1] ~= twin then
		put(rack, index, twin, result)
		rack.flying = true
		result.tunnel = true
	elseif cell == Logic.goal(rack, index) then
		wire.done = true
		result.done = true
	end
end

-- The mouse with cable `index` is now over `cell`. Call it for each cell on the way of the mouse.
function Logic.drag(rack: Rack, index: number, cell: number): Step
	local wire = rack.wires[index]
	local result: Step = { moved = false, popped = {}, wrong = nil, done = false, tunnel = false }
	local head = wire.path[#wire.path]
	if head == nil or cell == head then
		rack.flying = false
		return result
	end
	if rack.flying then
		-- on the way from one mouth to the other the mouse must not tear anything out
		if distance(rack, cell, head) > 1 or Logic.wireAt(rack, cell) or Logic.portAt(rack, cell) then
			return result
		end
		rack.flying = false
	end
	local own = table.find(wire.path, cell)
	if own then
		shorten(rack, wire, own)
		result.moved = true
		return result
	end
	if wire.done or rack.blocked[cell] then
		return result
	end
	local port = Logic.portAt(rack, cell)
	if port and port ~= index then
		if distance(rack, head, cell) <= 1 then
			result.wrong = port
		end
		return result
	end
	if distance(rack, head, cell) == 1 then
		put(rack, index, cell, result)
		return result
	end
	-- a quick mouse: go there around the corner, first through free ducts, then over other cables
	local taken: { [number]: any } = {}
	for i, w in rack.wires do
		taken[w.a], taken[w.b] = true, true
		for _, c in w.path do
			taken[c] = i
		end
	end
	if rack.tunnel then
		taken[rack.tunnel[1]], taken[rack.tunnel[2]] = true, true
	end
	local way = route(rack, head, cell, taken, 3)
	if not way and distance(rack, head, cell) == 2 then
		for c, who in taken do
			if type(who) == "number" and who ~= index then
				taken[c] = nil
			end
		end
		for _, w in rack.wires do
			taken[w.a], taken[w.b] = true, true
		end
		way = route(rack, head, cell, taken, 2)
	end
	for i = 2, if way then #way else 0 do
		put(rack, index, (way :: { number })[i], result)
	end
	return result
end

-- The cable is let go. "wrong" = plugged into a foreign port, "done", or "open". Gloves help over the last cell.
function Logic.release(rack: Rack, index: number, cell: number?, gloves: boolean): (string, Step?)
	local wire = rack.wires[index]
	local head = wire.path[#wire.path]
	rack.flying = false
	if wire.done then
		return "done", nil
	end
	local port = if cell then Logic.portAt(rack, cell) else nil
	if cell and head and port and port ~= index and Logic.touches(rack, head, cell) then
		return "wrong", nil
	end
	local goal = Logic.goal(rack, index)
	if gloves and head and #wire.path > 1 and Logic.touches(rack, head, goal) then
		return "done", Logic.drag(rack, index, goal)
	end
	if #wire.path <= 1 then
		wire.path = {}
	end
	return "open", nil
end

function Logic.count(rack: Rack): number
	local count = 0
	for _, wire in rack.wires do
		count += if wire.done then 1 else 0
	end
	return count
end
function Logic.finished(rack: Rack): boolean
	return Logic.count(rack) == #rack.wires and (rack.move == nil or rack.move.done)
end
function Logic.free(rack: Rack): number
	local count = 0
	for cell = 1, rack.cols * rack.rows do
		if not rack.blocked[cell] and not Logic.wireAt(rack, cell) then
			count += 1
		end
	end
	return count
end
-- The goblin changes the plan. The cable stays where it is and only misses the last bit.
function Logic.shift(rack: Rack): number?
	local move = rack.move
	if not move or move.done then
		return nil
	end
	move.done = true
	local wire = rack.wires[move.wire]
	rack.blocked[move.to] = nil
	wire.b = move.to
	if wire.path[1] == move.from then
		-- it began at the port that is gone: now it hangs on the other one
		wire.path = if wire.done then flip(wire.path) else {}
	end
	wire.done = false
	return move.wire
end

return Logic
