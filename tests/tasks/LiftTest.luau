--!strict
-- Run: lune run tests/tasks/LiftTest.luau
local Logic = require("../../src/shared/tasks/LiftTestLogic")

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
local function stars(mistakes: number): number
	return if mistakes <= 1 then 3 elseif mistakes <= 4 then 2 else 1
end
type Hands = (round: Logic.Round, time: number) -> (number, number)
local function play(level: number, seed: number, hands: Hands): (number, number, { [string]: number })
	local round = Logic.deal(level, seeded(seed))
	local time, mistakes = 0, 0
	local seen: { [string]: number } = {}
	while not round.done and time < 240 do
		local l, r = hands(round, time)
		for _, event in Logic.step(round, 1 / 60, l, r) do
			seen[event.what] = (seen[event.what] or 0) + 1
			if event.mistake then
				mistakes += 1
			end
		end
		time += 1 / 60
	end
	assert(round.done, `level {level} seed {seed} not finished after {time} s`)
	return mistakes, time, seen
end
-- sees everything late, holds keys too long or too short, sometimes takes the wrong key
local function clumsy(seed: number, late: number, wrong: number, gap: number?): Hands
	local roll = seeded(seed + 900)
	local past: { { number } } = {}
	local now, untilTime = { 0, 0 }, { 0, 0 }
	return function(round, time)
		local l, r = Logic.pilot(round, gap or 9)
		table.insert(past, { l, r })
		local old = past[math.max(#past - math.floor(late * 60), 1)]
		for i = 1, 2 do
			if time >= untilTime[i] then
				now[i] = old[i]
				if roll() < wrong then
					now[i] = -now[i]
				end
				untilTime[i] = time + 0.1 + roll() * 0.12
			end
		end
		return now[1], now[2]
	end
end
local function crowd(
	level: number,
	count: number,
	make: (seed: number) -> Hands
): (number, number, number, { number })
	local sum, time, worst = 0, 0, 0
	local spread = { 0, 0, 0 }
	for seed = 1, count do
		local mistakes, seconds = play(level, seed, make(seed))
		sum += mistakes
		time += seconds
		worst = math.max(worst, mistakes)
		spread[stars(mistakes)] += 1
	end
	return sum / count, time / count, worst, spread
end
local function report(
	name: string,
	level: number,
	mean: number,
	time: number,
	worst: number,
	spread: { number }
)
	print(
		string.format(
			"     %s, level %d: %.1f mistakes, worst %d, %.0f s, stars 1/2/3: %d/%d/%d",
			name,
			level,
			mean,
			worst,
			time,
			spread[1],
			spread[2],
			spread[3]
		)
	)
end

test("good hands finish 300 seeds of every level without a mistake", function()
	for level = 1, 3 do
		local mean, time, worst, spread = crowd(level, 300, function()
			return function(round)
				return Logic.pilot(round)
			end
		end)
		report("good hands", level, mean, time, worst, spread)
		assert(spread[3] == 300)
	end
end)
test("a clumsy player gets at least 2 stars at level 1", function()
	for level = 1, 3 do
		local mean, time, worst, spread = crowd(level, 300, function(seed)
			return clumsy(seed, 0.27, 0.06)
		end)
		report("clumsy", level, mean, time, worst, spread)
		if level == 1 then
			assert(spread[1] == 0)
		else
			assert(spread[1] < 60, "too hard for normal people")
		end
		mean, time, worst, spread = crowd(level, 300, function(seed)
			return clumsy(seed, 0.32, 0.08, 16)
		end)
		report("very clumsy", level, mean, time, worst, spread)
	end
end)
test("one handle at a time (mouse) is enough for 2 stars at level 1", function()
	local mean, time, worst, spread = crowd(1, 200, function()
		local busy, untilTime = 1, 0
		return function(round, now)
			local l, r = Logic.pilot(round, 8)
			if now > untilTime then
				untilTime = now + 0.6
				busy = if l == 0 then 2 elseif r == 0 then 1 else 3 - busy
			end
			return if busy == 1 then l else 0, if busy == 2 then r else 0
		end
	end)
	report("one hand", 1, mean, time, worst, spread)
	assert(spread[1] == 0)
end)
test("wild hands never break anything", function()
	for seed = 1, 60 do
		local level = seed % 3 + 1
		local round = Logic.deal(level, seeded(seed))
		local roll = seeded(seed + 77)
		local l, r, all = 0, 0, 0
		for _ = 1, 60 * 60 do
			if roll() < 0.03 then
				l, r = math.floor(roll() * 3) - 1, math.floor(roll() * 3) - 1
			end
			for _, event in Logic.step(round, 1 / 60, l, r) do
				all += if event.mistake then 1 else 0
			end
			for _, leg in round.legs do
				assert(leg.h >= Logic.MIN and leg.h <= Logic.MAX)
			end
			for _, item in round.items do
				assert(item.x == item.x and math.abs(item.x) < 130)
			end
		end
		assert(all <= 41, `{all} mistakes in a minute`)
	end
end)
test("the same input gives the same result, also with other frame rates", function()
	local a, b = Logic.deal(3, seeded(5)), Logic.deal(3, seeded(5))
	for i = 1, 600 do
		local l = if i % 200 < 100 then 1 else -1
		Logic.step(a, 1 / 30, l, 1)
		Logic.step(b, 1 / 60, l, 1)
		Logic.step(b, 1 / 60, l, 1)
	end
	assert(math.abs(a.legs[1].h - b.legs[1].h) < 0.2 and math.abs(a.tilt - b.tilt) < 0.002)
end)
test("tilting far spills, slides and slams", function()
	local _, _, seen = 0, 0, {} :: { [string]: number }
	local round = Logic.deal(2, seeded(3))
	for _ = 1, 60 * 9 do
		for _, event in Logic.step(round, 1 / 60, 1, -1) do
			seen[event.what] = (seen[event.what] or 0) + 1
		end
	end
	assert(seen.spill and seen.fall and seen.slam)
end)
test("level 3 has a lean, a drawer and a fast ride, for all seeds", function()
	for seed = 1, 500 do
		local round = Logic.deal(3, seeded(seed))
		local kinds: { [string]: number } = {}
		for i, target in round.targets do
			assert(target.h >= 70 and target.h <= 118)
			if i > 1 then
				assert(math.abs(target.h - round.targets[i - 1].h) >= 11)
			end
			local trouble = target.trouble
			if trouble then
				kinds[trouble.kind] = (kinds[trouble.kind] or 0) + 1
			end
		end
		assert(kinds.lean == 2 and kinds.drawer == 1 and kinds.sit == 1)
	end
end)
print(`{passed} tests passed`)
