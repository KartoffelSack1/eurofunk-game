--!strict
-- Run: lune run tests/tasks/CoolServers.luau   (N=300 for more seeds)
local process = require("@lune/process")
local Logic = require("../../src/shared/tasks/CoolServersLogic")

local N = tonumber(process.env.N) or 60
local passed = 0
local function test(name: string, body: () -> ())
	local ok, problem = pcall(body)
	if not ok then
		error(`FAIL {name}: {problem}`, 0)
	end
	passed += 1
	print(`ok   {name}`)
end
local function seeded(seed: number): () -> number
	local value = seed * 7919 % 2147483647
	return function()
		value = (value * 16807) % 2147483647
		return value / 2147483647
	end
end
-- plays with the hints of the room, only through the moves a player has; returns events by name
local function play(room: Logic.Room, pause: number): ({ [string]: number }, number)
	local seen: { [string]: number } = {}
	local time = 0
	local function run(seconds: number)
		for _ = 1, math.ceil(seconds * 30) do
			time += 1 / 30
			for _, event in Logic.step(room, 1 / 30) do
				seen[event.what] = (seen[event.what] or 0) + 1
			end
		end
	end
	for _ = 1, 80 do
		local spot, piece = Logic.hint(room)
		if room.done then
			break
		end
		if spot and piece then
			if piece.x ~= spot.x or piece.y ~= spot.y then
				assert(Logic.put(room, piece, spot.x, spot.y), "a solution cell is not free")
			else
				Logic.turn(room, piece)
			end
			run(pause)
		elseif piece then
			Logic.take(room, piece)
			run(pause)
		else
			run(1)
		end
	end
	return seen, time
end

test(
	"hundreds of seeds: every room is solvable with its own pieces, and never solved at the start",
	function()
		for level, info in Logic.levels do
			for index in info.rooms do
				local kinds: { [string]: number } = {}
				local moves, slowest, faces = 0, 0, {}
				for seed = 1, N do
					local from = os.clock()
					local room = Logic.room(level, index, seeded(seed * 10 + index))
					slowest = math.max(slowest, os.clock() - from)
					local all = true
					for _, rack in room.racks do
						all = all and Logic.supplied(room, rack)
						assert(rack.x >= 1 and rack.x <= Logic.COLS and rack.y + 1 <= Logic.ROWS)
						faces[rack.x * 10 + rack.y] = true
					end
					assert(not all)
					for _, piece in room.pieces do
						kinds[piece.kind] = (kinds[piece.kind] or 0) + 1
					end
					moves += #room.solutions[1]
					local seen = play(room, 1.2)
					assert(room.done, `level {level} room {index} seed {seed} is not solved`)
					assert(not seen.off, `level {level} room {index} seed {seed}: a rack went off`)
					assert((seen["break"] or 0) == #room.coolers - 1)
				end
				print(
					string.format(
						"     level %d room %d: %.1f pieces, curves %d, splitters %d, fans %d, panels %d, slowest %.0f ms",
						level,
						index,
						moves / N,
						kinds.curve or 0,
						kinds.split or 0,
						kinds.fan or 0,
						kinds.panel or 0,
						slowest * 1000
					)
				)
			end
		end
	end
)

-- A second solver that knows nothing about the solution: tries pieces along the streams.
local function search(room: Logic.Room, depth: number): boolean
	local budget = 60000
	local function good(): boolean
		for _, rack in room.racks do
			if not Logic.supplied(room, rack) then
				return false
			end
		end
		return true
	end
	for _, piece in room.pieces do
		piece.x, piece.y = nil, nil
	end
	local function go(left: number): boolean
		Logic.trace(room)
		if good() then
			return true
		end
		budget -= 1
		if left == 0 or budget < 0 then
			return false
		end
		local piece: Logic.Piece? = nil
		for _, other in room.pieces do
			if not other.x then
				piece = other
				break
			end
		end
		if not piece then
			return false
		end
		local cells = {}
		for _, step in room.flow.steps do
			if not step.hot and not Logic.pieceAt(room, step.x, step.y) then
				table.insert(cells, step)
			end
		end
		for _, step in cells do
			for turn = 0, 3 do
				if #Logic.through(piece.kind, turn, step.dir) > 0 then
					piece.x, piece.y, piece.turn = step.x, step.y, turn
					if go(left - 1) then
						return true
					end
				end
			end
		end
		piece.x, piece.y = nil, nil
		return false
	end
	return go(depth)
end
test("an independent search solves small rooms too", function()
	local solved = 0
	for seed = 1, 20 do
		if search(Logic.room(1, 1, seeded(seed)), 3) then
			solved += 1
		end
	end
	assert(solved == 20, `only {solved} of 20`)
end)

test("pieces lead the air as they look", function()
	assert(Logic.through("curve", 0, 2)[1] == 1 and Logic.through("curve", 0, 3)[1] == 0)
	assert(#Logic.through("curve", 0, 0) == 0)
	assert(#Logic.through("split", 2, 0) == 2 and #Logic.through("split", 2, 2) == 0)
	assert(#Logic.through("panel", 0, 0) == 0)
	assert(Logic.through("fan", 0, 0)[1] == 0 and #Logic.through("fan", 0, 2) == 0)
end)

test("any mess of pieces is safe, and a piece never gets lost", function()
	for seed = 1, 300 do
		local roll = seeded(seed + 5000)
		local level = seed % 3 + 1
		local room = Logic.room(level, 2, roll)
		for _ = 1, 40 do
			local piece = room.pieces[math.floor(roll() * #room.pieces) + 1]
			local how = roll()
			if how < 0.6 then
				Logic.put(room, piece, math.floor(roll() * 13), math.floor(roll() * 8))
			elseif how < 0.8 then
				Logic.turn(room, piece)
			else
				Logic.take(room, piece)
			end
			Logic.step(room, 0.2)
			local cells = {}
			for _, other in room.pieces do
				if other.x and other.y then
					local cell = other.y * 100 + other.x
					assert(not cells[cell] and Logic.free(room, other.x, other.y))
					cells[cell] = true
				end
			end
		end
	end
end)

test("doing nothing: level 1 never punishes, level 2 and 3 only after a long time and one by one", function()
	for level = 1, 3 do
		for seed = 1, 40 do
			local room = Logic.room(level, 2, seeded(seed))
			for _, piece in room.pieces do
				piece.x, piece.y = nil, nil
			end
			Logic.trace(room)
			local first, offs, time = nil, 0, 0
			while time < 90 do
				time += 0.1
				for _, event in Logic.step(room, 0.1) do
					if event.what == "off" then
						first = first or time
						offs += 1
					end
				end
			end
			if level == 1 then
				assert(offs == 0)
			elseif room.blower == nil and first then
				assert(first > 30, `off after {first} s`)
				assert(offs <= 6, `{offs} times off in 90 s`)
			end
		end
	end
end)
print(`{passed} tests passed`)
