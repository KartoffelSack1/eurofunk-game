--!strict
-- Run: lune run tests/tasks/PacketGate.luau
local Logic = require("../../src/shared/tasks/PacketGateLogic")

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
local SEEDS = 600

test("every round of every level is clear: one answer, one reason", function()
	for level, info in Logic.levels do
		local allRules, count = {}, 0
		for seed = 1, SEEDS do
			local round = Logic.deal(level, seeded(seed))
			local wanted = 0
			for _, n in info.counts do
				wanted += n
			end
			assert(#round.packets == wanted)
			local good, row, before = 0, 0, nil :: boolean?
			local broken = {}
			for i, packet in round.packets do
				assert(packet.id == i)
				local rules = Logic.rulesOf(round, packet)
				local list = Logic.broken(rules, packet.truth)
				assert(#list <= 1, "two reasons at once")
				local yes, no = Logic.judge(round, packet, true), Logic.judge(round, packet, false)
				assert(yes.right ~= no.right and yes.allowed == no.allowed)
				assert(yes.allowed == (#list == 0) and yes.rule == list[1])
				assert(#yes.reason > 5 and #yes.reason < 56, yes.reason)
				if list[1] then
					broken[packet.phase * 10 + list[1]] = true
				else
					good += 1
				end
				row = if before == yes.allowed then row + 1 else 1
				before = yes.allowed
				assert(row <= 6)
			end
			assert(good >= #round.packets * 0.3 and good <= #round.packets * 0.7, `{good} good ones`)
			for number, phase in round.phases do
				local fields = {}
				for i, rule in phase.rules do
					assert(not fields[rule.field], "two rules for one line")
					fields[rule.field] = true
					assert(broken[number * 10 + i], "a rule that never matters")
					assert(#rule.text <= 48, rule.text)
					if not allRules[rule.id] then
						allRules[rule.id] = true
						count += 1
					end
				end
			end
		end
		print(`     level {level}: {count} different rules`)
		assert(count > ({ 30, 90, 90 })[level])
	end
end)
test("level 1: the third rule joins, the first two stay; nobody lies", function()
	for seed = 1, SEEDS do
		local round = Logic.deal(1, seeded(seed))
		local a, b = round.phases[1].rules, round.phases[2].rules
		assert(#a == 2 and #b == 3 and a[1] == b[1] and a[2] == b[2])
		assert(Logic.judge(round, round.packets[1], true).allowed)
		assert(Logic.judge(round, round.packets[6], true).rule == 3)
		for _, packet in round.packets do
			assert(not packet.lie and not packet.tell)
		end
	end
end)
test("level 2: one rule stays in its place, two are new, and old habits hurt", function()
	local traps = 0
	for seed = 1, SEEDS do
		local round = Logic.deal(2, seeded(seed))
		local a, b = round.phases[1].rules, round.phases[2].rules
		local same = 0
		for i = 1, 3 do
			if a[i] == b[i] then
				same += 1
			else
				for _, rule in a do
					assert(rule.id ~= b[i].id)
				end
			end
		end
		assert(same == 1)
		for _, packet in round.packets do
			if packet.phase == 2 then
				local old, new = #Logic.broken(a, packet.truth) == 0, #Logic.broken(b, packet.truth) == 0
				if old ~= new then
					traps += 1
				end
			end
		end
	end
	assert(traps / SEEDS >= 4, "the change of rules does not matter")
end)
test("level 3: who lies shows it, and a look alone is not enough", function()
	local innocent, liars, brag = 0, 0, 0
	for seed = 1, SEEDS do
		local round = Logic.deal(3, seeded(seed))
		local odd, here = 0, 0
		for _, packet in round.packets do
			local same = true
			for key, value in packet.truth :: any do
				if (packet.label :: any)[key] ~= value then
					same = false
					assert(key == packet.field, "a lie in another line than the tell")
				end
			end
			assert(packet.lie == not same)
			assert(not packet.lie or packet.tell, "a liar without a tell")
			if packet.tell then
				odd += 1
				assert(packet.hello ~= "")
				local allowed = Logic.judge(round, packet, true).allowed
				if packet.lie then
					here += 1
					-- the lie always hides the answer
					local seems = #Logic.broken(Logic.rulesOf(round, packet), packet.label) == 0
					assert(seems ~= allowed)
					if allowed then
						brag += 1
					end
				elseif allowed then
					innocent += 1
				end
			end
		end
		assert(odd >= 4 and here >= 1, `{odd} odd, {here} liars`)
		liars += here
	end
	print(
		string.format(
			"     %.1f liars, %.1f innocent, %.2f bragging a round",
			liars / SEEDS,
			innocent / SEEDS,
			brag / SEEDS
		)
	)
	assert(innocent / SEEDS > 1.5 and liars / SEEDS > 2 and brag > 50)
end)
test("slow packets go to the back, but stay in their phase", function()
	local round = Logic.deal(2, seeded(5))
	local order = {}
	for i = 1, #round.packets do
		order[i] = i
	end
	assert(Logic.later(round, order))
	assert(order[1] == 2 and order[8] == 1 and order[9] == 9 and #order == 17)
	order = { 8, 9, 10 }
	assert(not Logic.later(round, order) and order[1] == 8)
	assert(not Logic.later(round, { 17 }))
end)
test("texts: enough names, no doubles, nothing too long", function()
	assert(#Logic.names >= 40)
	local seen = {}
	for _, list in
		{ Logic.names, Logic.banned, Logic.joy, Logic.protest, Logic.sad, Logic.sneaky, Logic.waits }
	do
		for _, text in list do
			assert(not seen[text], text)
			seen[text] = true
			assert(#text <= 33 and not string.find(text, utf8.char(0x2014)), text)
		end
	end
end)
print(`{passed} tests passed`)
