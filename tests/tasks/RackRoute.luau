--!strict
-- Run: lune run tests/tasks/RackRoute.luau
local Logic = require("../../src/shared/tasks/RackRouteLogic")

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
local SEEDS = 200
local function each(fn: (Logic.Rack, number, number, number) -> ())
	for level, info in Logic.levels do
		for seed = 1, SEEDS do
			for number = 1, info.racks do
				fn(Logic.deal(level, number, seeded(seed * 10 + number)), level, number, seed)
			end
		end
	end
end
-- Lays a cable with the mouse, cell by cell along the solution.
local function lay(rack: Logic.Rack, index: number, last: number?)
	local wire = rack.wires[index]
	local way = wire.solution
	assert(Logic.grab(rack, way[1]) == index)
	for i = 2, last or #way do
		local step = Logic.drag(rack, index, way[i])
		assert(#step.popped == 0 and step.wrong == nil, "the solution is in the way of itself")
	end
end

test("every rack can be solved completely full, also after the goblin", function()
	each(function(rack, level, number)
		local info = Logic.levels[level]
		assert(#rack.wires == info.colours[number])
		assert((rack.move ~= nil) == (level == 3) and (rack.tunnel ~= nil) == (level == 3))
		local seen: { [number]: boolean } = {}
		local cells = 0
		for _, wire in rack.wires do
			assert(#wire.solution >= 3 and wire.a ~= wire.b)
			assert(not Logic.touches(rack, wire.a, wire.b), "ports side by side")
			for i, cell in wire.solution do
				assert(not seen[cell], "two cables in one duct")
				seen[cell] = true
				cells += 1
				local before = wire.solution[i - 1]
				assert(
					not before or Logic.touches(rack, before, cell) or Logic.twin(rack, before) == cell,
					"a gap"
				)
			end
		end
		for _, thing in rack.things do
			for _, cell in thing.cells do
				assert(rack.blocked[cell] and not seen[cell])
			end
		end
		local move = rack.move
		for i, wire in rack.wires do
			lay(rack, i, if move and move.wire == i then #wire.solution - 2 else nil)
			assert(wire.done, "the solution does not connect")
		end
		if move then
			assert(not Logic.finished(rack))
			assert(Logic.shift(rack) == move.wire and Logic.shift(rack) == nil)
			local wire = rack.wires[move.wire]
			assert(not wire.done and wire.b == move.to and #wire.path == #wire.solution - 2)
			assert(Logic.grab(rack, move.from) == move.wire)
			for _, cell in { move.along[2], move.to } do
				Logic.drag(rack, move.wire, cell)
			end
		end
		assert(Logic.finished(rack) and Logic.free(rack) == 0)
		assert(cells + #(function()
			local list = {}
			for cell in rack.blocked do
				table.insert(list, cell)
			end
			return list
		end)() == rack.cols * rack.rows)
	end)
end)

test("the racks are puzzles, and no two are the same", function()
	local seen, same = {}, 0
	local lengths = { 0, 0, 0 }
	each(function(rack, level)
		local key = level .. ":"
		for _, wire in rack.wires do
			key ..= wire.a .. "-" .. wire.b .. " "
		end
		same += if seen[key] then 1 else 0
		seen[key] = true
		-- naive: every cable straight to its port
		local taken: { [number]: any } = {}
		for _, wire in rack.wires do
			taken[wire.a], taken[wire.b] = true, true
		end
		for _, wire in rack.wires do
			local way = Logic.route(rack, wire.a, wire.b, taken)
			if not way then
				lengths[level] += 1
				break
			end
			for _, cell in way do
				taken[cell] = true
			end
		end
	end)
	print("   naive play fails in", lengths[1] / SEEDS / 2, lengths[2] / SEEDS / 2, lengths[3] / SEEDS)
	assert(same <= 2, same .. " racks came twice")
	assert(lengths[1] / SEEDS / 2 < 0.7 and lengths[2] / SEEDS / 2 > 0.5 and lengths[3] / SEEDS > 0.6)
end)

local function hand(cols: number, rows: number, ports: { { number } }): Logic.Rack
	local wires = {}
	for i, pair in ports do
		wires[i] = { a = pair[1], b = pair[2], path = {}, done = false, solution = {} }
	end
	return {
		level = 1,
		cols = cols,
		rows = rows,
		wires = wires,
		things = {},
		blocked = {},
		tunnel = nil,
		move = nil,
		flying = false,
	}
end
test("hand: back, over another cable, wrong port, gloves, quick mouse", function()
	-- 1 2 3 4 5 / 6 ..
	local rack = hand(5, 5, { { 1, 5 }, { 3, 23 }, { 21, 25 } })
	assert(Logic.grab(rack, 3) == 2)
	assert(Logic.drag(rack, 2, 8).moved and Logic.drag(rack, 2, 13).moved)
	assert(Logic.drag(rack, 2, 8).moved and #rack.wires[2].path == 2, "back does not shorten")
	Logic.drag(rack, 2, 13)
	assert(Logic.drag(rack, 2, 23).done, "a quick mouse loses the cable")
	assert(Logic.release(rack, 2, 23, false) == "done")
	assert(Logic.grab(rack, 1) == 1)
	Logic.drag(rack, 1, 2)
	local step = Logic.drag(rack, 1, 3)
	assert(not step.moved and step.wrong == 2, "goes through a foreign port")
	assert(Logic.release(rack, 1, 3, false) == "wrong")
	assert(Logic.release(rack, 1, 14, false) == "open" and #rack.wires[1].path == 2)
	assert(Logic.grab(rack, 2) == 1)
	Logic.drag(rack, 1, 7)
	step = Logic.drag(rack, 1, 8)
	assert(step.popped[1] == 2 and #rack.wires[2].path == 0 and not rack.wires[2].done, "no pop")
	Logic.drag(rack, 1, 9)
	Logic.drag(rack, 1, 10)
	assert(Logic.release(rack, 1, 10, false) == "open")
	assert(Logic.release(rack, 1, 10, true) == "done" and rack.wires[1].done)
	assert(Logic.grab(rack, 5) == 1 and #rack.wires[1].path == 1 and Logic.goal(rack, 1) == 1)
	assert(Logic.release(rack, 1, nil, true) == "open" and #rack.wires[1].path == 0, "a plug is left over")
end)
test("tunnel: in here, out there, and back", function()
	local rack = hand(5, 5, { { 1, 25 } })
	rack.tunnel = { 3, 21 }
	Logic.grab(rack, 1)
	Logic.drag(rack, 1, 2)
	local step = Logic.drag(rack, 1, 3)
	assert(step.tunnel and rack.wires[1].path[4] == 21)
	assert(
		not Logic.drag(rack, 1, 8).moved and not Logic.drag(rack, 1, 2).moved,
		"the mouse is still on its way"
	)
	Logic.drag(rack, 1, 22)
	assert(#rack.wires[1].path == 5)
	Logic.drag(rack, 1, 21)
	Logic.drag(rack, 1, 3)
	assert(#rack.wires[1].path == 2, "a cable ends inside the tunnel")
	assert(Logic.route(rack, 1, 21, {}) ~= nil)
end)
test("random pulling never breaks the rules", function()
	for seed = 1, 120 do
		local rand = seeded(seed)
		local level = seed % 3 + 1
		local rack = Logic.deal(level, 1, rand)
		local size = rack.cols * rack.rows
		for turn = 1, 60 do
			local index = Logic.grab(rack, math.floor(rand() * size) + 1)
			if turn == 30 then
				Logic.shift(rack)
			elseif index then
				local at = math.floor(rand() * size) + 1
				for _ = 1, 15 do
					local near = Logic.near(rack, at)
					at = near[math.floor(rand() * #near) + 1]
					if not rack.wires[index].done then
						Logic.drag(rack, index, at)
					end
				end
				Logic.release(rack, index, at, seed % 2 == 0)
			end
			local used = {}
			for i, wire in rack.wires do
				for k, cell in wire.path do
					assert(not used[cell] and not rack.blocked[cell], "two things in one duct")
					used[cell] = true
					local port = Logic.portAt(rack, cell)
					assert(port == nil or port == i, "through a foreign port")
					local before = wire.path[k - 1]
					assert(
						not before or Logic.touches(rack, before, cell) or Logic.twin(rack, before) == cell
					)
				end
				assert(not wire.done or (wire.path[1] == wire.a or wire.path[1] == wire.b))
				assert(
					#wire.path == 0
						or not rack.tunnel
						or wire.path[#wire.path] ~= rack.tunnel[1]
						or wire.path[#wire.path - 1] == rack.tunnel[2]
				)
			end
		end
	end
end)
print(`{passed} tests passed`)
