--!strict
--[[
Rules of "Cool the Servers". Pure: no Roblox in here. `roll()` gives numbers from 0 to 1.
Grid: x from 1 (left) to COLS, y from 1 (floor) to ROWS. Directions 0 right, 1 up, 2 left, 3 down.
A stream enters a cell with a direction and leaves it through the pieces. Cold air loses its breath after `reach` cells,
a fan gives it back. A rack takes cold air only at its inlet, and its hot air always leaves at the top.
Rooms are built from a finished solution, so there always is one (tests/tasks/CoolServers.luau solves them again).
]]
export type Roll = () -> number
export type Kind = "curve" | "split" | "fan" | "panel"
export type Piece = { id: number, kind: Kind, turn: number, x: number?, y: number? }
export type Rack = {
	id: number,
	x: number,
	y: number, -- lower one of its two cells
	inlet: number, -- 0 or 1: which of the two cells takes the air
	side: number, -- 0 = opening on the right, 2 = on the left
	shy: boolean, -- wants only half the air
	temp: number, -- 0 frozen .. 1 too hot
	off: number, -- seconds until it comes back, 0 = running
	calm: number, -- seconds since it last overheated
	cold: number, -- air it gets now
	heat: number, -- foreign hot air that hits it
	stuck: boolean, -- its own hot air does not get out
}
export type Nozzle = { x: number, y: number, dir: number }
export type Cooler = { side: number, nozzles: { Nozzle } } -- side: the wall it hangs on
export type Blower = { x: number, y: number, dir: number, rack: number }
export type Step = {
	x: number,
	y: number,
	dir: number,
	out: number?, -- nil: ends here
	hot: boolean,
	amount: number,
	left: number, -- 0..1 breath
	far: number, -- cells since the source
}
export type Flow = { steps: { Step }, lost: number }
export type Spot = { kind: Kind, x: number, y: number, turn: number }
export type Room = {
	level: number,
	racks: { Rack },
	coolers: { Cooler }, -- the second one only starts when the first breaks
	active: number,
	open: { boolean }, -- ceiling per column: true = exhaust grille
	blower: Blower?,
	pieces: { Piece },
	solutions: { { Spot } }, -- one per cooler
	reach: number,
	hold: number, -- seconds all racks have been happy
	done: boolean,
	broken: boolean,
	clock: number,
	flow: Flow,
}
export type Event = { what: "off" | "on" | "happy" | "break" | "done", rack: number? }
type Plan = {
	racks: number,
	nozzles: number,
	shy: boolean,
	fan: boolean,
	extra: boolean, -- closed ceiling or something that blows hot air
	breaks: boolean,
	least: number,
	most: number, -- pieces of a solution
	ready: number, -- share of the pieces that already hang in the room
	spare: number,
}

local Logic = {}
Logic.COLS, Logic.ROWS = 11, 6
Logic.HOLD = 2
Logic.LOW, Logic.HIGH = 0.24, 0.62 -- the green
Logic.OFF_TIME = 3
Logic.KINDS = { "curve", "split", "fan", "panel" } :: { Kind }
local COLS, ROWS = Logic.COLS, Logic.ROWS
local DX, DY = { [0] = 1, 0, -1, 0 }, { [0] = 0, 1, 0, -1 }
Logic.DX, Logic.DY = DX, DY

local function plan(
	racks: number,
	nozzles: number,
	least: number,
	most: number,
	ready: number,
	more: { [string]: boolean }
): Plan
	return {
		racks = racks,
		nozzles = nozzles,
		least = least,
		most = most,
		ready = ready,
		shy = more.shy == true,
		fan = more.fan == true,
		extra = more.extra == true,
		breaks = more.breaks == true,
		spare = if more.spare then 1 else 0,
	}
end
Logic.levels = {
	{
		reach = 30,
		warm = 0, -- how fast a hot rack gets hotter; level 1 has all the time of the world
		rest = 0.86, -- where a rack without air ends
		start = 0.8,
		hint = 25, -- seconds until a quiet hint
		rooms = {
			plan(2, 2, 2, 3, 0.7, {}),
			plan(2, 2, 3, 5, 0.4, {}),
			plan(3, 3, 4, 7, 0.5, { spare = true }),
		},
	},
	{
		reach = 9,
		warm = 0.0032,
		rest = 1.1,
		start = 0.72,
		hint = 50,
		rooms = {
			plan(3, 2, 4, 8, 0.45, { shy = true, fan = true, spare = true }),
			plan(4, 3, 6, 12, 0.5, { shy = true, extra = true, spare = true }),
		},
	},
	{
		reach = 9,
		warm = 0.0042,
		rest = 1.1,
		start = 0.72,
		hint = 60,
		rooms = {
			plan(2, 2, 2, 5, 0.5, { breaks = true, spare = true }),
			plan(3, 2, 4, 8, 0.5, { shy = true, breaks = true, spare = true }),
		},
	},
}

local function key(x: number, y: number): number
	return (y - 1) * COLS + x
end
local function inside(x: number, y: number): boolean
	return x >= 1 and x <= COLS and y >= 1 and y <= ROWS
end

-- What a piece does with air that comes in with direction `dir`: the ways out, empty = blocked.
function Logic.through(kind: Kind, turn: number, dir: number): { number }
	local from = (dir + 2) % 4 -- the side of the cell it comes from
	if kind == "curve" then -- open sides: turn and turn + 1
		if from == turn then
			return { (turn + 1) % 4 }
		elseif from == (turn + 1) % 4 then
			return { turn }
		end
	elseif kind == "split" then -- stem at side `turn`, arms left and right of it
		if from == turn then
			return { (turn + 1) % 4, (turn + 3) % 4 }
		elseif from ~= (turn + 2) % 4 then
			return { turn }
		end
	elseif kind == "fan" then
		if dir == turn then
			return { dir }
		end
	end
	return {}
end

function Logic.pieceAt(room: Room, x: number, y: number): Piece?
	for _, piece in room.pieces do
		if piece.x == x and piece.y == y then
			return piece
		end
	end
	return nil
end
function Logic.rackAt(room: Room, x: number, y: number): Rack?
	for _, rack in room.racks do
		if rack.x == x and (rack.y == y or rack.y + 1 == y) then
			return rack
		end
	end
	return nil
end
function Logic.free(room: Room, x: number, y: number): boolean
	local b = room.blower
	return inside(x, y) and not Logic.rackAt(room, x, y) and not (b and b.x == x and b.y == y)
end

-- Follows all air and writes cold, heat and stuck into the racks.
function Logic.trace(room: Room): Flow
	local flow: Flow = { steps = {}, lost = 0 }
	local grid: { [number]: Piece } = {}
	for _, piece in room.pieces do
		if piece.x and piece.y then
			grid[key(piece.x, piece.y)] = piece
		end
	end
	local function follow(x: number, y: number, dir: number, amount: number, hot: boolean, from: Rack?)
		local seen: { [number]: boolean } = {}
		local todo =
			{ { x = x, y = y, dir = dir, amount = amount, left = if hot then 1000 else room.reach, far = 1 } }
		while #todo > 0 do
			local now = table.remove(todo) :: any
			local cx, cy, d = now.x, now.y, now.dir
			local id = key(cx, cy) * 4 + d
			if not inside(cx, cy) then
				if hot and not (cy > ROWS and room.open[cx]) and from then
					from.stuck = true
				elseif not hot then
					flow.lost += now.amount
				end
				continue
			end
			local rack = Logic.rackAt(room, cx, cy)
			if rack then
				if hot then
					rack.heat += now.amount
				elseif cy == rack.y + rack.inlet and (d + 2) % 4 == rack.side then
					rack.cold += now.amount
				else
					flow.lost += now.amount
				end
				continue
			end
			if seen[id] or not Logic.free(room, cx, cy) then
				if from then
					from.stuck = true
				end
				continue
			end
			seen[id] = true
			local piece = grid[key(cx, cy)]
			local outs = if piece then Logic.through(piece.kind, piece.turn, d) else { d }
			local left = now.left - 1
			if piece and piece.kind == "fan" and #outs > 0 then
				left = if hot then left else room.reach
			end
			local breath = if hot then 1 else left / room.reach
			if #outs == 0 or left <= 0 then
				table.insert(flow.steps, {
					x = cx,
					y = cy,
					dir = d,
					hot = hot,
					amount = now.amount,
					left = breath,
					far = now.far,
				})
				flow.lost += now.amount
				if from and #outs == 0 then
					from.stuck = true
				end
			end
			if left > 0 then
				for _, out in outs do
					local share = now.amount / #outs
					table.insert(flow.steps, {
						x = cx,
						y = cy,
						dir = d,
						out = out,
						hot = hot,
						amount = share,
						left = breath,
						far = now.far,
					})
					table.insert(todo, {
						x = cx + DX[out],
						y = cy + DY[out],
						dir = out,
						amount = share,
						left = left,
						far = now.far + 1,
					})
				end
			end
		end
	end
	for _, rack in room.racks do
		rack.cold, rack.heat, rack.stuck = 0, 0, false
	end
	for _, nozzle in room.coolers[room.active].nozzles do
		follow(nozzle.x, nozzle.y, nozzle.dir, 1, false)
	end
	for _, rack in room.racks do
		follow(rack.x, rack.y + 2, 1, 0.5, true, rack)
	end
	local b = room.blower
	if b then
		follow(b.x + DX[b.dir], b.y + DY[b.dir], b.dir, 1, true)
	end
	room.flow = flow
	return flow
end

-- Where the temperature of a rack goes with the air it gets now.
function Logic.target(room: Room, rack: Rack): number
	local c = rack.cold
	local rest = Logic.levels[room.level].rest
	local value
	if rack.shy then
		value = if c > 0.8 then 0 elseif c > 0.4 then 0.42 elseif c > 0.2 then 0.57 else rest
	else
		value = if c > 0.8 then 0.36 elseif c > 0.4 then 0.5 elseif c > 0.2 then 0.74 else rest
	end
	if rack.heat > 0 then
		value += 0.34
	end
	if rack.stuck then
		value += 0.34
	end
	return value
end
function Logic.green(rack: Rack): boolean
	return rack.off <= 0 and rack.temp >= Logic.LOW and rack.temp <= Logic.HIGH
end
-- gets the right air now, so it will be fine
function Logic.supplied(room: Room, rack: Rack): boolean
	local goal = Logic.target(room, rack)
	return goal >= Logic.LOW and goal <= Logic.HIGH
end
function Logic.happy(room: Room, rack: Rack): boolean
	return Logic.green(rack) and Logic.supplied(room, rack)
end

local WARM = 0.72 -- from here on it gets hotter only slowly
function Logic.step(room: Room, delta: number): { Event }
	local events: { Event } = {}
	if room.done then
		return events
	end
	local info = Logic.levels[room.level]
	room.clock += delta
	local all = true
	for _, rack in room.racks do
		local was = Logic.happy(room, rack)
		rack.calm += delta
		if rack.off > 0 then
			rack.off -= delta
			rack.temp = math.max(WARM, rack.temp - 0.12 * delta)
			if rack.off <= 0 then
				rack.off = 0
				table.insert(events, { what = "on", rack = rack.id } :: Event)
			end
		else
			local goal = Logic.target(room, rack)
			if goal < rack.temp then
				rack.temp = math.max(goal, rack.temp - math.max((rack.temp - goal) * 0.85, 0.03) * delta)
			elseif rack.temp < WARM then
				rack.temp = math.min(goal, rack.temp + 0.1 * delta)
			else
				-- stuck or foreign hot air is worse than no cold air, but there is time to see it
				local speed = info.warm + if rack.stuck or rack.heat > 0 then 0.0015 else 0
				rack.temp = math.min(goal, rack.temp + math.max(speed, 0.003) * delta)
			end
			if rack.temp >= 1 then
				rack.off, rack.calm = Logic.OFF_TIME, 0
				table.insert(events, { what = "off", rack = rack.id } :: Event)
				-- the emergency ventilation helps the others, so one bad minute is one mistake
				for _, other in room.racks do
					other.temp = math.min(other.temp, 0.85)
				end
			end
		end
		local now = Logic.happy(room, rack)
		if now and not was then
			table.insert(events, { what = "happy", rack = rack.id } :: Event)
		end
		all = all and now
	end
	room.hold = if all then room.hold + delta else 0
	if room.hold >= Logic.HOLD then
		if #room.coolers > room.active then
			room.active += 1
			room.broken = true
			room.hold = 0
			room.clock = 0
			Logic.trace(room)
			table.insert(events, { what = "break" } :: Event)
		else
			room.done = true
			table.insert(events, { what = "done" } :: Event)
		end
	end
	return events
end

-- Moves -----------------------------------------------------------------------------------------

function Logic.turn(room: Room, piece: Piece)
	piece.turn = (piece.turn + 3) % 4 -- clockwise
	Logic.trace(room)
end
-- Puts a piece on a cell. A piece that hangs there already takes the old place of the new one. False = no place.
function Logic.put(room: Room, piece: Piece, x: number, y: number): boolean
	if not Logic.free(room, x, y) then
		return false
	end
	local other = Logic.pieceAt(room, x, y)
	if other and other ~= piece then
		other.x, other.y = piece.x, piece.y
	end
	piece.x, piece.y = x, y
	Logic.trace(room)
	return true
end
function Logic.take(room: Room, piece: Piece)
	piece.x, piece.y = nil, nil
	Logic.trace(room)
end
-- The first thing of the solution that is not there yet, and the piece that could go there.
-- Only a piece: it is in the way and belongs into the tray.
function Logic.hint(room: Room): (Spot?, Piece?)
	local solution = room.solutions[room.active]
	local function right(piece: Piece): boolean
		for _, spot in solution do
			if spot.x == piece.x and spot.y == piece.y and spot.kind == piece.kind then
				return true
			end
		end
		return false
	end
	for _, spot in solution do
		local piece = Logic.pieceAt(room, spot.x, spot.y)
		if not piece or piece.kind ~= spot.kind then
			for wanted = 1, 2 do -- first from the tray
				for _, other in room.pieces do
					if other.kind == spot.kind and (wanted == 2 or not other.x) and not right(other) then
						return spot, other
					end
				end
			end
		elseif piece.turn ~= spot.turn then
			return spot, piece
		end
	end
	for _, piece in room.pieces do
		if piece.x and not right(piece) then
			return nil, piece
		end
	end
	return nil, nil
end

-- Building rooms --------------------------------------------------------------------------------

type Path = { { x: number, y: number, dir: number, out: number } }
type Work = {
	wall: { [number]: boolean }, -- racks
	hot: { [number]: boolean }, -- hot air rises here
	used: { [number]: number }, -- how many streams cross
	piece: { [number]: boolean },
	spots: { Spot },
}

-- The way with the fewest curves from a cell to `goal`. Curves only on cells nobody else uses.
local function route(
	roll: Roll,
	work: Work,
	x: number,
	y: number,
	dir: number,
	goal: (x: number, y: number, dir: number) -> boolean
): Path?
	local best: { [number]: number } = {}
	local from: { [number]: any } = {}
	local open = { { x = x, y = y, dir = dir, cost = 0, id = key(x, y) * 4 + dir } }
	local closed: { [number]: boolean } = {}
	while #open > 0 do
		local low = 1
		for i = 2, #open do
			if open[i].cost < open[low].cost then
				low = i
			end
		end
		local now = open[low]
		open[low] = open[#open]
		open[#open] = nil
		if closed[now.id] then
			continue
		end
		closed[now.id] = true
		if goal(now.x, now.y, now.dir) then
			local path: Path = {}
			local at = from[now.id]
			while at do
				table.insert(path, 1, { x = at.x, y = at.y, dir = at.dir, out = at.out })
				at = from[at.id]
			end
			return path
		end
		local cell = key(now.x, now.y)
		if not inside(now.x, now.y) or work.wall[cell] or work.piece[cell] then
			continue
		end
		for side = -1, 1 do
			if side ~= 0 and (work.used[cell] or work.hot[cell]) then
				continue
			end
			local out = (now.dir + side) % 4
			local nx, ny = now.x + DX[out], now.y + DY[out]
			local id = key(nx, ny) * 4 + out
			if not inside(nx, ny) then
				id = 1000 + nx * 40 + ny * 4 + out
			end
			local cost = now.cost + 1 + roll() * 0.6 + if side == 0 then 0 else 4 + roll() * 2
			if not closed[id] and cost < (best[id] or 1e9) then
				best[id] = cost
				from[id] = { x = now.x, y = now.y, dir = now.dir, out = out, id = now.id }
				table.insert(open, { x = nx, y = ny, dir = out, cost = cost, id = id })
			end
		end
	end
	return nil
end
local function curveTurn(dir: number, out: number): number
	local a, b = (dir + 2) % 4, out
	return if (a + 1) % 4 == b then a else b
end
local function lay(work: Work, path: Path)
	for _, step in path do
		local cell = key(step.x, step.y)
		work.used[cell] = (work.used[cell] or 0) + 1
		if step.dir ~= step.out then
			work.piece[cell] = true
			table.insert(
				work.spots,
				{ kind = "curve", x = step.x, y = step.y, turn = curveTurn(step.dir, step.out) } :: Spot
			)
		end
	end
end
-- Puts fans where the air runs out of breath. Returns the breath that is left, or nil.
local function breathe(work: Work, path: Path, left: number, reach: number): number?
	local i = 1
	local last = 0
	while i <= #path do
		left -= 1
		if left <= 0 then
			local place = nil
			for j = i, last + 1, -1 do
				local cell = key(path[j].x, path[j].y)
				if path[j].dir == path[j].out and work.used[cell] == 1 and not work.hot[cell] then
					place = j
					break
				end
			end
			if not place then
				return nil
			end
			local at = path[place]
			work.piece[key(at.x, at.y)] = true
			table.insert(work.spots, { kind = "fan", x = at.x, y = at.y, turn = at.dir } :: Spot)
			left, last, i = reach, place, place
		end
		i += 1
	end
	return left
end

local function int(roll: Roll, low: number, high: number): number
	return low + math.min(math.floor(roll() * (high - low + 1)), high - low)
end
local function shuffle<T>(roll: Roll, list: { T })
	for i = #list, 2, -1 do
		local j = int(roll, 1, i)
		list[i], list[j] = list[j], list[i]
	end
end

local function newCooler(roll: Roll, side: number, count: number, taken: { [number]: boolean }): Cooler?
	local nozzles: { Nozzle } = {}
	if side == 1 then
		local free = {}
		for x = 2, COLS - 1 do
			if not taken[x] then
				table.insert(free, x)
			end
		end
		shuffle(roll, free)
		for i = 1, count do
			if not free[i] then
				return nil
			end
			table.insert(nozzles, { x = free[i], y = ROWS, dir = 3 })
		end
	else
		local rows = { 1, 2, 3, 4, 5, 6 }
		shuffle(roll, rows)
		for i = 1, count do
			table.insert(nozzles, {
				x = if side == 2 then 1 else COLS,
				y = rows[i],
				dir = if side == 2 then 0 else 2,
			})
		end
	end
	return { side = side, nozzles = nozzles }
end

-- All pieces that lead the air of one cooler to the racks, or nil when this throw of the dice does not work.
local function solve(roll: Roll, racks: { Rack }, cooler: Cooler, open: { boolean }, reach: number): Work?
	local work: Work = { wall = {}, hot = {}, used = {}, piece = {}, spots = {} }
	for _, rack in racks do
		work.wall[key(rack.x, rack.y)] = true
		work.wall[key(rack.x, rack.y + 1)] = true
	end
	for _, rack in racks do
		if open[rack.x] then
			for y = rack.y + 2, ROWS do
				work.hot[key(rack.x, y)] = true
			end
		end
	end
	for _, rack in racks do
		if not open[rack.x] then
			local path = route(roll, work, rack.x, rack.y + 2, 1, function(x, y, dir)
				return y > ROWS and dir == 1 and open[x] == true
			end)
			if not path then
				return nil
			end
			lay(work, path)
			for _, step in path do
				work.hot[key(step.x, step.y)] = true
			end
		end
	end
	local function toRack(x: number, y: number, dir: number, rack: Rack): Path?
		return route(roll, work, x, y, dir, function(gx, gy, d)
			return gx == rack.x and gy == rack.y + rack.inlet and (d + 2) % 4 == rack.side
		end)
	end
	local order = table.clone(racks)
	shuffle(roll, order)
	-- racks that want half must hang on a splitter: they go first
	table.sort(order, function(a, b)
		if a.shy ~= b.shy then
			return a.shy
		end
		return false
	end)
	local pairsLeft = #racks - #cooler.nozzles
	local next = 1
	for _, nozzle in cooler.nozzles do
		local first = order[next]
		if pairsLeft > 0 then
			pairsLeft -= 1
			local second = order[next + 1]
			next += 2
			local found = false
			for _ = 1, 6 do
				local sx, sy = int(roll, 2, COLS - 1), int(roll, 1, ROWS)
				local cell = key(sx, sy)
				if work.wall[cell] or work.hot[cell] or work.used[cell] or work.piece[cell] then
					continue
				end
				local copy: Work = {
					wall = work.wall,
					hot = work.hot,
					used = table.clone(work.used),
					piece = table.clone(work.piece),
					spots = table.clone(work.spots),
				}
				local real = work
				work = copy
				local came = 0
				local stem = route(roll, work, nozzle.x, nozzle.y, nozzle.dir, function(x, y, dir)
					came = dir
					return x == sx and y == sy
				end)
				if stem then
					lay(work, stem)
					work.piece[cell], work.used[cell] = true, 1
					table.insert(
						work.spots,
						{ kind = "split", x = sx, y = sy, turn = (came + 2) % 4 } :: Spot
					)
					local side = if roll() < 0.5 then 1 else 3
					local breath = breathe(work, stem, reach, reach)
					local fine = breath ~= nil
					for i, rack in { first, second } do
						if not fine then
							break
						end
						local out = (came + (if i == 1 then side else 4 - side)) % 4
						local arm = toRack(sx + DX[out], sy + DY[out], out, rack)
						if arm then
							lay(work, arm)
							fine = breathe(work, arm, (breath :: number) - 1, reach) ~= nil
						else
							fine = false
						end
					end
					if fine then
						found = true
						break
					end
				end
				work = real
			end
			if not found then
				return nil
			end
		else
			next += 1
			local path = toRack(nozzle.x, nozzle.y, nozzle.dir, first)
			if not path then
				return nil
			end
			lay(work, path)
			if not breathe(work, path, reach, reach) then
				return nil
			end
		end
	end
	return work
end

local function count(spots: { Spot }, kind: Kind): number
	local n = 0
	for _, spot in spots do
		if spot.kind == kind then
			n += 1
		end
	end
	return n
end

-- True when the pieces lie as in the solution and every rack is fine with that.
local function works(room: Room, active: number): boolean
	local pieces: { Piece } = {}
	for i, spot in room.solutions[active] do
		pieces[i] = { id = i, kind = spot.kind, turn = spot.turn, x = spot.x, y = spot.y }
	end
	local real, was = room.pieces, room.active
	room.pieces, room.active = pieces, active
	Logic.trace(room)
	local fine = true
	for _, rack in room.racks do
		fine = fine and Logic.supplied(room, rack)
	end
	room.pieces, room.active = real, was
	Logic.trace(room)
	return fine
end

local function try(roll: Roll, level: number, how: Plan): Room?
	local info = Logic.levels[level]
	local sides = { 2, 0, 1 }
	shuffle(roll, sides)
	local first, second = sides[1], sides[2]
	-- racks: never above each other, always a free column between them
	local columns = {}
	local at = int(roll, 2, 3)
	for i = 1, how.racks do
		columns[i] = at
		at += int(roll, 2, if how.racks >= 4 then 3 else 5)
	end
	if columns[#columns] > COLS - 1 then
		return nil
	end
	local racks: { Rack } = {}
	local shy = if how.shy then int(roll, 1, how.racks) else 0
	for i, x in columns do
		racks[i] = {
			id = i,
			x = x,
			y = int(roll, 1, 3),
			inlet = int(roll, 0, 1),
			side = if roll() < 0.5 then 0 else 2,
			shy = i == shy,
			temp = info.start + roll() * 0.06,
			off = 0,
			calm = 99,
			cold = 0,
			heat = 0,
			stuck = false,
		}
	end
	local taken: { [number]: boolean } = {}
	for _, x in columns do
		taken[x] = true
	end
	local open: { boolean } = {}
	for x = 1, COLS do
		open[x] = true
	end
	local close = how.extra and roll() < 0.5
	if close then
		local rack = racks[int(roll, 1, #racks)]
		open[rack.x] = false
		open[rack.x + (if roll() < 0.5 then 1 else -1)] = false
		for _, other in racks do
			if other ~= rack and not open[other.x] then
				return nil
			end
		end
	end
	local coolers: { Cooler } = {}
	local solutions: { { Spot } } = {}
	local blower: Blower? = nil
	for i, side in if how.breaks then { first, second } else { first } do
		local cooler: Cooler? = nil
		local work: Work = nil :: any
		for _ = 1, 14 do -- the same racks, other nozzles
			local ceiling = table.clone(open)
			cooler = newCooler(roll, side, how.nozzles, taken)
			for _, nozzle in if cooler and side == 1 then cooler.nozzles else {} do
				ceiling[nozzle.x] = false
			end
			local found = if cooler then solve(roll, racks, cooler, ceiling, info.reach) else nil
			local enough = found ~= nil and #found.spots >= how.least and #found.spots <= how.most
			if found and enough and (not how.fan or count(found.spots, "fan") > 0) then
				work, open = found, ceiling
				break
			end
		end
		if not cooler or not work then
			return nil
		end
		coolers[i] = cooler
		if how.extra and not close then
			local places: { { x: number, y: number, dir: number, rack: number, place: number } } = {}
			for _, rack in racks do
				local dir = rack.side -- blows at the side without the inlet
				for far = 2, 4 do
					for y = rack.y, rack.y + 1 do
						local bx = rack.x - DX[dir] * far
						local cell = key(bx, y)
						local fine = bx >= 1 and bx <= COLS
						fine = fine and not (work.wall[cell] or work.used[cell] or work.hot[cell])
						for _, nozzle in cooler.nozzles do
							fine = fine and not (nozzle.x == bx and nozzle.y == y)
						end
						local place: number? = nil
						for step = 1, far - 1 do
							local x = bx + DX[dir] * step
							local c = key(x, y)
							fine = fine and not work.wall[c] and not work.piece[c]
							if not work.used[c] and not work.hot[c] then
								place = x
							end
						end
						if fine and place then
							table.insert(
								places,
								{ x = bx, y = y, dir = dir, rack = rack.id, place = place :: number }
							)
						end
					end
				end
			end
			if #places == 0 then
				return nil
			end
			local one = places[int(roll, 1, #places)]
			blower = { x = one.x, y = one.y, dir = one.dir, rack = one.rack }
			local place, y = one.place, one.y
			table.insert(work.spots, { kind = "panel", x = place, y = y, turn = 0 } :: Spot)
		end
		solutions[i] = work.spots
	end
	local room: Room = {
		level = level,
		racks = racks,
		coolers = coolers,
		active = 1,
		open = open,
		blower = blower,
		pieces = {},
		solutions = solutions,
		reach = info.reach,
		hold = 0,
		done = false,
		broken = false,
		clock = 0,
		flow = { steps = {}, lost = 0 },
	}
	for i in solutions do
		if not works(room, i) then
			return nil
		end
	end
	-- pieces: some hang in the room already, most of them turned the wrong way
	local ready = table.clone(solutions[1])
	shuffle(roll, ready)
	local hang = math.floor(#ready * how.ready + 0.5)
	local moved = false
	for _, kind in Logic.KINDS do
		local need = 0
		for _, spots in solutions do
			need = math.max(need, count(spots, kind))
		end
		if kind == "curve" then
			need += how.spare
		end
		for i, spot in ready do
			if spot.kind == kind and i <= hang then
				local wrong = kind ~= "panel" and (not moved or roll() < 0.75)
				moved = moved or wrong
				table.insert(room.pieces, {
					id = #room.pieces + 1,
					kind = kind,
					turn = if wrong then (spot.turn + int(roll, 1, 3)) % 4 else spot.turn,
					x = spot.x,
					y = spot.y,
				})
				need -= 1
			end
		end
		for _ = 1, need do
			table.insert(room.pieces, { id = #room.pieces + 1, kind = kind, turn = 0 })
		end
	end
	Logic.trace(room)
	local needy = 0
	for _, rack in room.racks do
		needy += if Logic.supplied(room, rack) then 0 else 1
	end
	return if needy >= 2 then room else nil -- otherwise there is hardly anything to do
end

function Logic.room(level: number, index: number, roll: Roll): Room
	local how = Logic.levels[level].rooms[index]
	for _ = 1, 4000 do
		local room = try(roll, level, how)
		if room then
			return room
		end
	end
	error(`no room for level {level}, room {index}`)
end

return Logic
