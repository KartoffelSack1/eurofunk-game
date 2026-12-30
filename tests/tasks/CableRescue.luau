--!strict
-- Run: lune run tests/tasks/CableRescue.luau
local Logic = require("../../src/shared/tasks/CableRescueLogic")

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
local function each(body: (level: number, stage: number, puzzle: Logic.Puzzle, random: () -> number) -> ())
	for level, rules in Logic.levels do
		for stage = 1, rules.puzzles do
			for seed = 1, SEEDS do
				local random = seeded(seed * 10 + stage)
				body(level, stage, Logic.build(level, stage, random), random)
			end
		end
	end
end
-- plays the plan, with the late plug in between
local function solve(p: Logic.Puzzle)
	for _, step in p.plan do
		if p.plugs[step[1]].pin ~= step[2] then
			assert(Logic.move(p, step[1], step[2]), "the plan has an illegal move")
		end
		if p.late and Logic.halfDone(p) then
			Logic.arrive(p)
		end
	end
	if p.late then
		Logic.arrive(p)
		local late = p.plugs[p.late]
		if late.pin ~= late.goal then
			assert(Logic.move(p, late.id, late.goal), "the late plug cannot go home")
		end
	end
end

test(`{SEEDS} seeds per puzzle: right size, never solved at the start, the plan solves it`, function()
	local moves, knots, n = { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }
	each(function(level, stage, p)
		local rules = Logic.levels[level]
		assert(#p.pins == rules.pins and #p.plugs == rules.plugs[stage] + (if rules.late then 1 else 0))
		assert(#p.cables >= rules.cables[stage])
		assert(#Logic.knots(p) == p.tangled and p.tangled >= rules.knots and not Logic.solved(p))
		assert((p.cat ~= nil) == rules.cat and (p.late ~= nil) == rules.late)
		local fixed, short = 0, 0
		for _, plug in p.plugs do
			fixed += if plug.fixed then 1 else 0
			assert(not plug.fixed or plug.pin == plug.goal, "a fixed plug has to be right already")
		end
		for _, cable in p.cables do
			short += if cable.length then 1 else 0
		end
		assert(fixed == rules.fixed and short == rules.short)
		p.cat = nil
		moves[level] += #p.plan
		knots[level] += p.tangled
		n[level] += 1
		solve(p)
		assert(Logic.solved(p), "the plan does not solve it")
	end)
	for level = 1, 3 do
		print(
			string.format(
				"     level %d: %.1f moves, %.1f knots",
				level,
				moves[level] / n[level],
				knots[level] / n[level]
			)
		)
	end
end)

test("after any legal nonsense it is still solvable: every move can be undone", function()
	each(function(_, _, p, random)
		p.cat = nil
		local history = {}
		for _ = 1, 25 do
			local id = 1 + math.floor(random() * #p.plugs)
			local pin = 1 + math.floor(random() * #p.pins)
			if not p.plugs[id].hidden then
				local was = p.plugs[id].pin
				if Logic.move(p, id, pin) then
					table.insert(history, 1, { id, was })
				end
			end
		end
		for _, step in history do
			assert(Logic.move(p, step[1], step[2]), "cannot be undone")
		end
		solve(p)
		assert(Logic.solved(p))
	end)
end)

test("two plugs never share a pin, fixed plugs and the cat stay", function()
	each(function(_, _, p, random)
		for _ = 1, 30 do
			local id, pin = 1 + math.floor(random() * #p.plugs), 1 + math.floor(random() * #p.pins)
			if p.plugs[id].hidden then
				continue
			end
			local held = Logic.held(p, id)
			local ok = Logic.move(p, id, pin)
			assert(not (held and ok))
			local seen = {}
			for _, plug in p.plugs do
				if not plug.hidden then
					assert(not seen[plug.pin])
					seen[plug.pin] = true
				end
			end
		end
	end)
end)

test("the crossing test sees what the eye sees", function()
	-- both hang the same way, so sampled curves must agree with the exact answer
	local random = seeded(5)
	for _ = 1, 3000 do
		local v = {}
		for i = 1, 8 do
			v[i] = random() * 10 - 5
		end
		local p: Logic.Puzzle = {
			pins = {
				{ x = v[1], y = v[2] },
				{ x = v[3], y = v[4] },
				{ x = v[5], y = v[6] },
				{ x = v[7], y = v[8] },
			},
			plugs = {},
			cables = {
				{ id = 1, a = 1, b = 2, fairy = false, color = 1 },
				{ id = 2, a = 3, b = 4, fairy = false, color = 1 },
			},
			plan = {},
			tangled = 0,
			moves = 0,
		}
		for i = 1, 4 do
			p.plugs[i] = { id = i, device = "", pin = i, goal = i, fixed = false, hidden = false }
		end
		for _, knot in Logic.knots(p) do
			if knot.b then
				local best = math.huge
				for i = 0, 200 do
					local x, y = Logic.curve(v[5], v[6], v[7], v[8], i / 200)
					best = math.min(best, math.sqrt((x - knot.x) ^ 2 + (y - knot.y) ^ 2))
				end
				assert(best < 0.06, "the knot is not on the second cable")
			end
		end
	end
end)

test("short cables hold back softly", function()
	each(function(_, _, p)
		for _, cable in p.cables do
			if cable.length then
				local ox, oy = Logic.at(p, cable.b)
				local x, y, over, which = Logic.reach(p, cable.a, ox + 40, oy)
				assert(over > Logic.PULL and which)
				assert(math.sqrt((x - ox) ^ 2 + (y - oy) ^ 2) < cable.length + 1.6)
				local ax, ay = Logic.at(p, cable.a)
				local _, _, calm = Logic.reach(p, cable.a, ax, ay)
				assert(calm <= 1e-6, "tight at the start")
			end
		end
	end)
end)

test("the late cable makes trouble nearly always", function()
	local trouble, n = 0, 0
	for seed = 1, SEEDS do
		local p = Logic.build(3, 1, seeded(seed))
		p.cat = nil
		for _, step in p.plan do
			if Logic.halfDone(p) then
				break
			end
			Logic.move(p, step[1], step[2])
		end
		local before = #Logic.knots(p)
		Logic.arrive(p)
		n += 1
		trouble += if #Logic.knots(p) > before then 1 else 0
	end
	assert(trouble / n > 0.95, `only {trouble} of {n}`)
end)

print(`{passed} tests passed`)
