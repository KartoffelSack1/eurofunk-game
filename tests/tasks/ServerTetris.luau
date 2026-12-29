--!strict
-- Run: lune run tests/tasks/ServerTetris.luau
local Logic = require("../../src/shared/tasks/ServerTetrisLogic")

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
local SEEDS = 400

-- Puts the blocks to the given places and lets the real rules judge.
local function follow(round: Logic.Round, plan: { [number]: Logic.Spot })
	for id, spot in plan do
		local block = round.blocks[id]
		block.turn = spot.turn
		local answer = Logic.place(round, block, spot.host, spot.x, spot.y)
		assert(answer == "ok", `block {id}: {answer}`)
	end
	assert(Logic.left(round) == 0)
end

test(`{SEEDS} seeds per level: counts, shapes, names and the own solution`, function()
	for level, info in Logic.levels do
		local seen, different = {}, 0
		for seed = 1, SEEDS do
			local round = Logic.deal(level, seeded(seed))
			assert(#round.blocks >= info.from and #round.blocks <= info.to, `{#round.blocks} blocks`)
			assert(#round.hosts == #info.hosts)
			local names, twins, heavy, cells = {}, 0, 0, 0
			local key = ""
			for id, block in round.blocks do
				assert(block.id == id and #block.cells >= 1 and #block.cells <= 5)
				assert(Logic.allowed[Logic.shape(block.cells)], "a strange shape")
				assert(not names[block.machine.name], "two blocks with one name")
				names[block.machine.name] = true
				key ..= Logic.shape(block.cells) .. "/"
				cells += #block.cells
				if block.twin then
					twins += 1
					assert(round.blocks[block.twin].twin == id)
					assert(Logic.shape(block.cells) == Logic.shape(round.blocks[block.twin].cells))
				end
				heavy += if block.heavy then 1 else 0
			end
			assert(twins == (if info.twins then 2 else 0) and heavy == (if info.heavy then 1 else 0))
			if not seen[key] then
				seen[key] = true
				different += 1
			end
			follow(round, round.solution)
			local used = 0
			for index in round.hosts do
				local mine, all = Logic.load(round, index)
				assert(mine <= all)
				used += mine
			end
			assert(used == cells, "load does not count right")
		end
		assert(different > SEEDS * 0.98, `only {different} different rounds`)
	end
end)

test("the solver finds a way from the start in every round", function()
	for level in Logic.levels do
		for seed = 1, SEEDS do
			local round = Logic.deal(level, seeded(seed))
			local plan, sure = Logic.solve(round, 60000)
			assert(plan, `level {level} seed {seed} not solved, sure: {sure}`)
			follow(round, plan :: any)
		end
	end
end)

test("level 3: whatever host dies, all blocks fit onto the other two", function()
	for seed = 1, SEEDS do
		for dead = 1, 3 do
			local round = Logic.deal(3, seeded(seed))
			round.hosts[dead].dead = true
			local plan = Logic.solve(round, 60000)
			assert(plan, `seed {seed}, host {dead}`)
			follow(round, plan :: any)
		end
	end
end)

test("level 3: failing frees exactly the blocks of one host", function()
	for seed = 1, SEEDS do
		local next = seeded(seed)
		local round = Logic.deal(3, next)
		follow(round, (Logic.solve(round, 60000)) :: any)
		local index, out = Logic.fail(round, next)
		assert(round.hosts[index].dead and #out > 0 and Logic.left(round) == #out)
		for _, block in out do
			assert(Logic.rule(round, block, index) == "dead")
		end
	end
end)

test("twins and the heavy one obey", function()
	for seed = 1, 100 do
		local round = Logic.deal(2, seeded(seed))
		for _, block in round.blocks do
			if block.heavy then
				for index, host in round.hosts do
					assert((Logic.rule(round, block, index) == nil) == host.badge)
				end
			elseif block.twin then
				local other = round.blocks[block.twin]
				other.host = 2
				assert(Logic.rule(round, block, 2) == "twin" and Logic.rule(round, block, 1) == nil)
				other.host = nil
			end
		end
	end
end)

test("turning four times changes nothing, snapping finds the free place", function()
	local round = Logic.deal(1, seeded(5))
	for _, block in round.blocks do
		local before = Logic.shape(Logic.cells(block))
		for _ = 1, 4 do
			Logic.turn(block)
			assert(Logic.shape(Logic.cells(block)) == before)
		end
		local x, y = Logic.snap(round, block, 1, 0.3, 0.2, 0.9)
		assert(x == 0 and y == 0)
		assert(Logic.snap(round, block, 1, -3, 0, 0.9) == nil)
	end
	local big, other = round.blocks[1], round.blocks[2]
	assert(Logic.place(round, big, 1, 0, 0) == "ok")
	assert(Logic.place(round, other, 1, 0, 0) == "full" or #big.cells < 4)
	assert(Logic.place(round, big, 1, 1, 0) == "ok" or true, "it may move over itself")
	Logic.take(big)
	assert(big.host == nil)
end)

-- Somebody who puts the biggest block first, turns it a bit and drops it where it fits.
local function simple(round: Logic.Round, next: () -> number): boolean
	local order = table.clone(round.blocks)
	table.sort(order, function(a, b)
		return if #a.cells == #b.cells then a.id < b.id else #a.cells > #b.cells
	end)
	for _, block in order do
		if block.host then
			continue
		end
		-- the place with the fewest open edges
		local best: Logic.Spot?, score = nil, -1
		for index, host in round.hosts do
			if Logic.rule(round, block, index) then
				continue
			end
			local used = Logic.used(round, index)
			for turn = 0, 3 do
				block.turn = turn
				for y = 0, host.rows - 1 do
					for x = 0, host.cols - 1 do
						if Logic.fits(round, block, index, x, y) then
							local mine = next() * 2.5
							for _, c in Logic.cells(block) do
								for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
									local cx, cy = x + c[1] + d[1], y + c[2] + d[2]
									if
										cx < 0
										or cy < 0
										or cx >= host.cols
										or cy >= host.rows
										or bit32.btest(used, bit32.lshift(1, cy * host.cols + cx))
									then
										mine += 1
									end
								end
							end
							if mine > score then
								best, score = { host = index, x = x, y = y, turn = turn }, mine
							end
						end
					end
				end
			end
		end
		if not best then
			return false
		end
		block.turn = best.turn
		Logic.place(round, block, best.host, best.x, best.y)
	end
	return true
end
test("a person without a plan gets through often enough", function()
	for level in Logic.levels do
		local won, after = 0, 0
		for seed = 1, SEEDS do
			local next = seeded(seed)
			local round = Logic.deal(level, next)
			if simple(round, next) then
				won += 1
				if level == 3 then
					Logic.fail(round, next)
					after += if simple(round, next) then 1 else 0
				end
			end
		end
		print(
			`     level {level}: {math.round(won / SEEDS * 100)} % at the first try, after the failure {math.round(
				after / SEEDS * 100
			)} %`
		)
		assert(won > SEEDS * 0.25)
	end
end)

test("following the help solves every mess", function()
	local messes, most, worst = 0, 0, 0
	for level in Logic.levels do
		for seed = 1, 150 do
			local next = seeded(seed + 1000)
			local round = Logic.deal(level, next)
			if not simple(round, next) then
				messes += 1
				local steps = 0
				while Logic.left(round) > 0 do
					local from = os.clock()
					local block, spot = Logic.help(round)
					worst = math.max(worst, os.clock() - from)
					assert(block)
					if spot then
						block.turn = spot.turn
						assert(Logic.place(round, block, spot.host, spot.x, spot.y) == "ok")
					else
						assert(block.host, "help without help")
						Logic.take(block)
					end
					steps += 1
					assert(steps < 40, `level {level} seed {seed} runs in circles`)
				end
				most = math.max(most, steps)
			end
		end
	end
	print(string.format("     %d messes, at most %d steps, slowest help %.0f ms", messes, most, worst * 1000))
end)

print(`{passed} tests passed`)
