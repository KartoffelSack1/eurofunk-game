--!strict
-- Run: lune run tests/tasks/SignIt.luau
local Logic = require("../../src/shared/tasks/SignItLogic")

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
local SEEDS = 700
local function each(fn: (level: number, round: Logic.Round) -> ())
	for level in Logic.levels do
		for seed = 1, SEEDS do
			fn(level, Logic.deal(level, seeded(seed)))
		end
	end
end

test("at least 40 funny texts, all short enough for the paper", function()
	assert(#Logic.things + #Logic.trips >= 40)
	local seen = {}
	for _, list in { Logic.things, Logic.trips } do
		for _, text in list do
			assert(not seen[text[1]], text[1])
			seen[text[1]] = true
			assert(#text[1] <= 40 and #text[2] <= 40, text[1])
			assert(not string.find(text[1] .. text[2], "\226\128\148"), "em dash")
		end
	end
end)

test("the right number of papers and both answers in every round", function()
	each(function(level, round)
		assert(#round.papers == Logic.levels[level].papers)
		local good, bad, forms = 0, 0, 0
		for _, paper in round.papers do
			if paper.breaks then
				bad += 1
			else
				good += 1
			end
			if paper.form then
				forms += 1
				assert(paper.breaks, "the refund form is never fine")
			end
		end
		assert(good >= 3 and bad >= 3 and forms == 1, `{level}: {good} {bad} {forms}`)
	end)
end)

test("the answer follows from the truth, at most four facts, everything needed is printed", function()
	each(function(_, round)
		for _, paper in round.papers do
			local rules = round.notes[paper.note]
			assert(#rules == 2 or #rules == 3)
			assert(Logic.judge(rules, paper.truth) == paper.breaks)
			assert(Logic.right(paper, if paper.breaks then "shred" else "sign"))
			local broken = 0
			local facts = #paper.rows + (if paper.stampShown then 1 else 0)
			for _, rule in rules do
				if Logic.broken(rule, paper.truth) then
					broken += 1
				end
				local shown = rule.kind == "copy"
				if rule.kind == "look" then
					facts += 1
					shown = true
				elseif rule.kind == "stamp" then
					shown = paper.stampShown
				end
				for _, row in paper.rows do
					shown = shown or row.kind == rule.kind
				end
				assert(shown, `{rule.id} is not on the paper`)
			end
			assert(broken <= 1, "only one thing is wrong")
			assert(facts <= 4, "too many facts")
			if paper.page2 then
				local found = false
				for _, row in paper.rows do
					found = found or row.kind == paper.page2
				end
				assert(found)
			end
		end
	end)
end)

test("printed rows tell the truth, except above a mean small print", function()
	each(function(_, round)
		for _, paper in round.papers do
			for _, row in paper.rows do
				if row.kind == "cost" and not (paper.small and paper.breaks) then
					assert(row.text == Logic.money(paper.truth.cost))
				elseif row.kind == "when" and paper.breaks ~= "date" and paper.breaks ~= "friday" then
					assert((string.find(row.text, "Fri") ~= nil) == (paper.truth.friday and paper.truth.date))
				end
			end
			if paper.small and paper.breaks then
				assert(paper.smallKind == Logic.rules[paper.breaks].kind)
				assert(string.find(Logic.explain(paper), "small print"))
			end
		end
	end)
end)

test("level 2 changes exactly one rule and uses both the old and the new one", function()
	for seed = 1, SEEDS do
		local round = Logic.deal(2, seeded(seed))
		local changed, old, fresh = 0, nil :: any, ""
		for i, rule in round.notes[2] do
			if round.notes[1][i] ~= rule then
				changed += 1
				old, fresh = round.notes[1][i], rule.id
			end
		end
		assert(changed == 1 and old.id ~= fresh)
		local tempted, used, second = false, false, 0
		for i, paper in round.papers do
			assert(paper.note == (if i <= 4 then 1 else 2))
			second += if paper.page2 then 1 else 0
			if paper.note == 2 then
				used = used or paper.breaks == fresh
				tempted = tempted or (paper.breaks == nil and Logic.broken(old, paper.truth))
			end
		end
		assert(used and tempted and second == 2, `seed {seed} {old.id} -> {fresh}`)
	end
end)

test("level 3 has copies after their originals, small print and wind", function()
	for seed = 1, SEEDS do
		local round = Logic.deal(3, seeded(seed))
		local copies, mean, nice, wind = 0, 0, 0, 0
		local at: { [number]: number } = {}
		for i, paper in round.papers do
			at[paper.id] = i
			if paper.copyOf then
				copies += 1
				local original = at[paper.copyOf]
				assert(original and original < i - 0, "the copy comes first")
				assert(round.papers[original].breaks == nil and round.papers[original].title == paper.title)
			elseif paper.small then
				if paper.breaks then
					mean += 1
				else
					nice += 1
				end
			end
			wind += if paper.wind then 1 else 0
		end
		assert(copies == 2 and mean == 1 and nice == 1 and wind == 2, `{seed}: {copies} {mean} {nice} {wind}`)
	end
end)

test("the variety is big", function()
	local sets, count = {}, 0
	for seed = 1, SEEDS do
		local names = {}
		for _, rule in Logic.deal(2, seeded(seed)).notes[1] do
			table.insert(names, rule.id)
		end
		table.sort(names)
		local key = table.concat(names, " ")
		if not sets[key] then
			sets[key] = true
			count += 1
		end
	end
	assert(count > 60, tostring(count))
end)

test("a signature needs some ink, money looks right", function()
	assert(Logic.signed(5, 2) and not Logic.signed(5, 0.5) and not Logic.signed(2, 2))
	assert(Logic.signed(3.2, 1, true))
	assert(
		Logic.money(1234567) == "1,234,567 €"
			and Logic.money(500) == "500 €"
			and Logic.money(123456) == "123,456 €"
	)
end)

print(`{passed} tests passed`)
