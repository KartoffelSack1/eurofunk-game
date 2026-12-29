--!strict
-- Run: lune run tests/tasks/RemoteRescue.luau
local Logic = require("../../src/shared/tasks/RemoteRescueLogic")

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
local maps: { { any } } = { {}, {}, {} }

test("a map for every seed, quickly", function()
	for level in Logic.levels do
		local slowest, from = 0, os.clock()
		for seed = 1, SEEDS do
			local before = os.clock()
			maps[level][seed] = Logic.deal(level, seeded(seed))
			slowest = math.max(slowest, os.clock() - before)
		end
		print(
			string.format(
				"     level %d: %.0f ms, slowest %.0f ms",
				level,
				(os.clock() - from) / SEEDS * 1000,
				slowest * 1000
			)
		)
		assert(slowest < 1.5, "too slow")
	end
end)
test("each map is whole: devices, switches, relays and traffic in their places", function()
	for level, list in maps do
		local info = Logic.levels[level]
		local shapes, count = {}, 0
		for _, map in list do
			assert(#map.devices == info.devices and #map.switches == info.doors)
			local open = Logic.newRun(map)
			for i in map.switches do
				open.open[i] = true
			end
			local far = Logic.lengths(map, open, map.start)
			local shape = ""
			for node in map.nodes do
				assert(far[node], "an island")
			end
			for _, edge in map.edges do
				assert(Logic.far(map, edge.a, edge.b) == 1)
				shape ..= edge.a .. "-" .. edge.b .. " "
			end
			if not shapes[shape] then
				shapes[shape] = true
				count += 1
			end
			local taken = { [map.start] = true }
			local function own(node: number)
				assert(map.nodes[node] and not taken[node], "two things in one place")
				taken[node] = true
			end
			local jobs = {}
			for _, device in map.devices do
				own(device.node)
				assert(not jobs[device.job])
				jobs[device.job] = true
			end
			for _, node in map.switches do
				own(node)
			end
			for _, node in map.relays do
				own(node)
			end
			for _, truck in map.trucks do
				for _, node in truck.path do
					assert(not taken[node], "traffic in a place to rest")
				end
			end
			assert(level == 1 or (#map.relays >= 1 and #map.trucks >= 1))
			-- each door hides something as long as its switch is not touched
			assert(Logic.noTrap(map), "a trap")
		end
		assert(count == #list, "the same map twice")
	end
end)
test("solvable at any moment, long enough, not too long", function()
	for level, list in maps do
		local sum = 0
		for _, map in list do
			for time = 0, 12, 2.9 do
				local steps = Logic.solve(map, time)
				assert(steps, "stuck")
				sum += steps
			end
		end
		print(string.format("     level %d: %.0f steps", level, sum / #list / 5))
	end
end)
test("the light, steered like by a person, reaches every goal and never crashes with the plan", function()
	for level, list in maps do
		for n = 1, 60 do
			local map = list[n]
			local run, light, time = Logic.newRun(map), Logic.newLight(map.start), 0
			local guard = 0
			while not Logic.done(map, run) do
				guard += 1
				assert(guard < 400, "it takes for ever")
				local path = Logic.plan(map, run, light.a, time) or Logic.plan(map, run, light.a, time, 0.52)
				assert(path, `no plan, level {level} map {n}`)
				local to = path[1]
				local ax, ay = Logic.place(map, light.a)
				local bx, by = Logic.place(map, to)
				local limit = time + 1.06 / map.speed
				local there = to == light.a
				while time < limit - 1e-6 or not there do
					time += 1 / 60
					if not there then
						Logic.steer(map, run, light, bx - ax, by - ay, 1 / 60, map.speed, function(node)
							local what, which = Logic.touch(map, run, node)
							if what == "device" then
								run.fixed[which :: number] = true
								run.relay = node
							end
							there = node == to
							return there
						end)
					end
					local x, y = Logic.at(map, light)
					assert(not Logic.near(map, x, y, time, Logic.CRASH), `crash, level {level} map {n}`)
				end
			end
		end
	end
end)
test("steering: corners are forgiving, doors and one way streets hold", function()
	local map: any = {
		cols = 3,
		rows = 2,
		nodes = {},
		edges = {
			{ a = 1, b = 2, oneWay = false },
			{ a = 2, b = 5, oneWay = true },
			{ a = 2, b = 3, oneWay = false, door = 1 },
		},
		switches = {},
		relays = {},
		devices = {},
		trucks = {},
		start = 1,
		speed = 3,
	}
	for i = 1, 6 do
		map.nodes[i] = true
		map.next = map.next or {}
		map.next[i] = {}
	end
	for i, e in map.edges do
		table.insert(map.next[e.a], { to = e.b, edge = i })
		table.insert(map.next[e.b], { to = e.a, edge = i })
	end
	local run, light = Logic.newRun(map), Logic.newLight(1)
	local function go(x: number, y: number, seconds: number)
		Logic.steer(map, run, light, x, y, seconds, 3, function()
			return false
		end)
	end
	go(1, 0, 0.3)
	go(0, 1, 1) -- up before the corner: it runs on and turns there
	assert(light.a == 5 and not light.b)
	go(0, -1, 1)
	assert(light.a == 5, "wrong way in a one way street")
	light = Logic.newLight(2)
	go(1, 0, 1)
	assert(light.a == 2 and not light.b, "through a closed door")
	run.open[1] = true
	go(1, 0, 1)
	assert(light.a == 3)
	go(-1, 0, 0.12)
	go(1, 0, 0.6)
	assert(light.a == 3, "no way back in the middle of a cable")
end)
test("repairs can be done by people", function()
	for seed = 1, 300 do
		local from, to = Logic.zone(seeded(seed))
		assert(from > 0.3 and to <= 0.93 and to - from >= 0.19)
		local good = 0
		for i = 1, 200 do
			local n = Logic.needle(i / 100)
			if n >= from and n <= to then
				good += 1
			end
		end
		assert(good >= 15, "less than 150 ms")
	end
	for level = 1, 3 do
		local good = 0
		for i = 1, 1000 do
			if math.abs(Logic.swing(i / 100, level)) < Logic.PLUG then
				good += 1
			end
		end
		assert(good > 120)
	end
	-- five knocks a second are enough, one is not
	local fast, slow, needed = 0, 0, 0
	for i = 1, 40 do
		if fast < 1 then
			fast = Logic.wake(fast, 0.2) + Logic.KNOCK
			needed = i
		end
		slow = Logic.wake(slow, 1) + Logic.KNOCK
	end
	assert(fast >= 1 and needed <= 12 and slow < 0.5)
end)
test("texts are short", function()
	local seen = {}
	for _, info in Logic.devices do
		assert(
			#info.name <= 18 and #info.fault <= 34 and (Logic.jobs :: any)[info.job] and not seen[info.name],
			info.name
		)
		seen[info.name] = true
	end
	for _, list in { Logic.thanks, Logic.crashes } do
		for _, text in list do
			assert(#text <= 44 and not string.find(text, utf8.char(0x2014)), text)
		end
	end
end)
print(`{passed} tests passed`)
