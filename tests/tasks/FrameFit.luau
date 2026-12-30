--!strict
-- Run: lune run tests/tasks/FrameFit.luau
local Logic = require("../../src/shared/tasks/FrameFitLogic")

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
local function tighten(round: any, bolt: number): string
	assert(Logic.press(round, bolt) == "ok")
	local g = round.groups[round.group]
	while g.torque[bolt] < g.nm do
		assert(not Logic.turn(round, bolt, 1 / 60))
	end
	return Logic.release(round, bolt)
end

test("500 seeds per level: enough profiles, never stuck in any order, drawing is complete", function()
	for level, info in Logic.levels do
		local looks, different = {}, 0
		for seed = 1, 500 do
			local random = seeded(seed)
			local round = Logic.deal(level, random)
			assert(#round.places == ({ 6, 9, 9 })[level])
			assert(
				#round.profiles == #round.places + info.spare,
				`level {level} seed {seed}: spare ones are missing`
			)
			local key = ""
			for _, p in round.places do
				key ..= p.len .. " "
				assert(p.len % 10 == 0 and p.len >= 450 and p.len <= 1850, tostring(p.len))
			end
			if not looks[key] then
				looks[key] = true
				different += 1
			end
			-- what the coffee covers follows from the measures
			for _, p in round.places do
				if p.hidden then
					local known = false
					for _, m in round.measures do
						local rest, unknown = m.value - m.add, 0
						for _, id in m.parts do
							local other = round.places[id]
							if other.hidden then
								unknown += 1
							else
								rest -= other.len
							end
						end
						if unknown == 1 and rest == p.len then
							known = true
						end
					end
					assert(known, `level {level} seed {seed}: place {p.id} cannot be worked out`)
				end
			end
			local steps = 0
			while not round.done do
				steps += 1
				assert(steps < 60)
				if round.bolting then
					local g = round.groups[round.group]
					local answer = tighten(round, tonumber(string.sub(Logic.next(round), 6)) :: number)
					if answer == "slip" then
						assert(level == 3 and g.slipped and Logic.next(round) == "bolt:" .. g.slipped)
					end
				else
					local list = Logic.open(round)
					assert(#list > 0, "stuck")
					local id = list[math.floor(random() * #list) + 1]
					local place, fitting = round.places[id], nil
					for _, profile in round.profiles do
						if not profile.used then
							if profile.len == place.len and profile.ends == place.ends then
								fitting = profile
							else
								local answer, off = Logic.fit(round, id, profile)
								assert(
									answer == (if off > 0 then "long" elseif off < 0 then "short" else "ends")
								)
							end
						end
					end
					assert(fitting, "no profile left")
					assert(Logic.fit(round, id, fitting) == "ok")
				end
			end
			assert(round.group == #info.zones)
		end
		print(`     level {level}: {different} different desks in 500 seeds`)
		assert(different >= 60)
	end
end)
test("profiles touch each other and stay inside the desk", function()
	for level in Logic.levels do
		for seed = 1, 200 do
			local round = Logic.deal(level, seeded(seed))
			for _, p in round.places do
				local half = { x = 40, y = 40, z = 40 } :: any
				half[p.axis] = p.len / 2
				assert(p.at.y - half.y >= -0.01 and p.at.y + half.y <= round.height + 0.01)
				for _, id in p.needs do
					local other = round.places[id]
					local h2 = { x = 40, y = 40, z = 40 } :: any
					h2[other.axis] = other.len / 2
					for _, axis in { "x", "y", "z" } do
						local gap = math.abs((p.at :: any)[axis] - (other.at :: any)[axis])
							- half[axis]
							- h2[axis]
						assert(
							gap < 1,
							`level {level} seed {seed}: {p.name} does not touch {other.name}: {gap}`
						)
					end
				end
			end
		end
	end
end)
test("bolts: crosswise only, too tight breaks, too loose goes on", function()
	for first = 1, 4 do
		local round = Logic.deal(1, seeded(3))
		while not round.bolting do
			local words = string.split(Logic.next(round), ":")
			Logic.fit(round, tonumber(words[2]) :: number, round.profiles[tonumber(words[3]) :: number])
		end
		local g = round.groups[1]
		assert(Logic.press(round, first) == "ok")
		Logic.turn(round, first, 0.1)
		assert(Logic.release(round, first) == "under")
		assert(Logic.press(round, first % 4 + 1) == "other")
		assert(tighten(round, first) == "ok")
		assert(Logic.press(round, first) == "done")
		assert(Logic.press(round, first % 4 + 1) == "order")
		local across = Logic.opposite(first)
		assert(math.abs(across - first) == 2)
		assert(Logic.press(round, across) == "ok")
		local time = 0
		while not Logic.turn(round, across, 1 / 60) do
			time += 1 / 60
		end
		assert(time > 1 and time < 3, `breaks after {time} s`)
		assert(Logic.release(round, across) == "over" and g.torque[across] == 0)
		assert(tighten(round, across) == "ok")
		assert(tighten(round, first % 4 + 1) == "ok")
		assert(tighten(round, Logic.opposite(first % 4 + 1)) == "all")
	end
end)
test("the green zone is wide enough for a person", function()
	for level, info in Logic.levels do
		for _, zone in info.zones do
			local time, now = 0, 0
			while now < zone[1] + zone[2] do
				if now >= zone[1] - zone[2] then
					time += 1 / 240
				end
				now += (22 + now * 0.36) / 240
			end
			assert(time > 0.2, `level {level}: only {time} s`)
		end
	end
end)
print(`{passed} tests passed`)
