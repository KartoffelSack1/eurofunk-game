--!strict
-- Run: lune run tests/tasks/WorldRoutes.luau
local Logic = require("../../src/shared/tasks/WorldRoutesLogic")
local GlobeMap = require("../../src/shared/GlobeMap")
local Company = require("../../src/shared/Company")

local passed = 0
local function test(name: string, body: () -> ())
	local from = os.clock()
	local ok, problem = pcall(body)
	if not ok then
		error(`FAIL {name}: {problem}`, 0)
	end
	passed += 1
	print(string.format("ok   %s (%.1f s)", name, os.clock() - from))
end
local function seeded(seed: number): () -> number
	local value = seed * 7919 % 2147483647
	return function()
		value = (value * 16807) % 2147483647
		return value / 2147483647
	end
end

test("globe: every place of the company stands on land or at the coast, the moon does not", function()
	for _, site in Company.sites do
		if site.id ~= "Mondfunk" then
			assert(GlobeMap.near(site.lat, site.lon, 1.7), site.id .. " swims")
		end
	end
	for level, pool in Logic.pools do
		for _, town in pool do
			assert(GlobeMap.near(town.lat, town.lon, 1.7), `{town.id} of level {level} swims`)
		end
	end
	for _, spot in
		{ { 0, -30 }, { 30, -45 }, { 0, -140 }, { -30, 80 }, { 45, -35 }, { 40, 12 }, { 43, 34.5 } }
	do
		assert(not GlobeMap.land(spot[1], spot[2]), `land in the sea at {spot[1]}, {spot[2]}`)
	end
	for _, spot in
		{ { 41, 15 }, { 65, -18 }, { 52.5, -1.5 }, { 36, 138 }, { -44, 171 }, { -85, 60 }, { 0, 20 } }
	do
		assert(GlobeMap.land(spot[1], spot[2]), `sea on the land at {spot[1]}, {spot[2]}`)
	end
end)
test("globe: few tiles, none too big to lie flat, directions and back", function()
	assert(#GlobeMap.tiles(1) <= 880 and #GlobeMap.tiles(1) > 400)
	assert(#GlobeMap.tiles(0.5) < 400)
	for _, tile in GlobeMap.tiles(1) do
		assert(tile.high <= 15 and tile.wide * math.cos(math.rad(tile.lat)) <= 15)
		assert(GlobeMap.land(tile.lat, tile.lon) or tile.wide > 1)
	end
	for lat = -80, 80, 20 do
		for lon = -170, 170, 20 do
			local a, b = GlobeMap.place(GlobeMap.direction(lat, lon))
			assert(math.abs(a - lat) < 1e-6 and math.abs(b - lon) < 1e-6)
		end
	end
	assert(math.abs(GlobeMap.angle(0, 0, 0, 90) - 90) < 1e-6)
end)

local function valid(round: any, index: number, lines: any)
	local stage = round.stages[index]
	local built = {}
	for _, line in lines do
		local why = Logic.check(round, stage, built, line.a, line.b, line.sat)
		assert(why == "ok", why)
		table.insert(built, line)
	end
end
test("300 seeds per level: always solvable with a margin of 15 percent", function()
	for level = 1, 3 do
		local seen, kinds = {}, 0
		local worst = math.huge
		for seed = 1, 300 do
			local round = Logic.deal(level, seeded(seed))
			assert(round.nodes[1].id == "Home")
			local names = {}
			for _, node in round.nodes do
				assert(not names[node.name])
				names[node.name] = true
				table.insert(names, node.id)
			end
			table.sort(names)
			local key = table.concat(names, " ")
			if not seen[key] then
				seen[key] = true
				kinds += 1
			end
			for i, stage in round.stages do
				local lines, km = Logic.solve(round, i)
				assert(lines, "no way")
				worst = math.min(worst, stage.budget / km)
				valid(round, i, lines)
				assert(#Logic.missing(round, i, lines) == 0)
				assert(#lines <= 14, "too much work")
			end
			if level == 3 then
				assert(round.stages[3].rename, "nobody changes the name")
			end
		end
		print(string.format("     level %d: %d different worlds, margin at least %.2f", level, kinds, worst))
		assert(worst >= 1.15 and kinds > 60)
	end
end)
test("storms: 200 seeds, they hurt, spare the towns, and a second way fits into the budget", function()
	local hurt, count, none, rebuilt = 0, 0, 0, 0
	for seed = 1, 200 do
		local rand = seeded(seed + 5000)
		local round = Logic.deal(3, rand)
		local lines: any = {}
		for i, stage in round.stages do
			if stage.storm then
				local storm, budget = Logic.brew(round, i, lines, rand)
				count += 1
				if not storm then
					none += 1
					continue
				end
				stage.budget = budget
				local avoid = Logic.avoids(round, storm)
				local before = #Logic.missing(round, i, lines, avoid)
				hurt += if before > #stage.towns then 1 else 0
				local used, sats = Logic.used(lines)
				local more, km = Logic.extend(round, i, lines, avoid, stage.sats - sats, 3000)
				if not more or used + km * 1.15 > budget then
					-- taking down is free, so a new network counts too
					rebuilt += 1
					lines, used = {}, 0
					more, km = Logic.solve(round, i, avoid)
				end
				assert(more and used + km * 1.15 <= budget, "too little cable")
				for _, line in more do
					local why = Logic.check(round, stage, lines, line.a, line.b, line.sat)
					assert(why == "ok", why)
					table.insert(lines, line)
				end
				assert(#Logic.missing(round, i, lines, avoid) == 0)
				for _, index in Logic.ordered(round, i) do
					for share = 0, 1, 0.05 do
						local lat, lon = Logic.stormAt(storm, share)
						assert(
							GlobeMap.angle(lat, lon, round.nodes[index].lat, round.nodes[index].lon)
									* Logic.KM
								> storm.radius
						)
					end
				end
			else
				lines = Logic.solve(round, i)
			end
		end
	end
	print(
		`     {hurt} of {count} storms take the only way of a town, {none} without storm, {rebuilt} need a new network`
	)
	assert(hurt > count * 0.75 and none < count * 0.04)
end)
test("lines: reasons, ports, ways that share no line", function()
	local round = Logic.deal(2, seeded(3))
	local stage = round.stages[2]
	assert(Logic.check(round, stage, {}, 2, 2, false) == "same")
	local l = function(a, b, sat)
		return { a = a, b = b, km = 100, sat = sat == true }
	end
	assert(Logic.check(round, stage, { l(2, 3) }, 3, 2, false) == "double")
	assert(Logic.check(round, stage, { l(1, 3), l(1, 4), l(1, 5) }, 1, 2, false) == "full")
	assert(Logic.check(round, stage, { l(7, 3, true), l(7, 4, true) }, 1, 2, true) == "nosat")
	assert(
		Logic.check(round, stage, { { a = 3, b = 4, km = stage.budget, sat = false } }, 1, 2, false)
			== "budget"
	)
	assert(Logic.ways({ l(2, 3) }, 2) == 0)
	assert(Logic.ways({ l(2, 3), l(3, 1) }, 2) == 1)
	assert(Logic.ways({ l(2, 3), l(3, 1), l(2, 1) }, 2) == 2)
	-- two ways that must be untangled: 2-3-4-1 is shortest, but 2-3-5-1 and 2-6-4-1 are the answer
	local net = { l(2, 3), l(3, 4), l(4, 1), l(3, 5), l(5, 7), l(7, 1), l(2, 6), l(6, 8), l(8, 4) }
	assert(Logic.ways(net, 2) == 2)
	-- both ways over the same last line do not count
	assert(Logic.ways({ l(2, 3), l(2, 4), l(3, 5), l(4, 5), l(5, 1) }, 2) == 1)
end)
print(`{passed} tests passed`)
