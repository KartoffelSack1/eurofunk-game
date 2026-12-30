--!strict
-- Run: lune run tests/tasks/BigPitch.luau
local Logic = require("../../src/shared/tasks/BigPitchLogic")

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
local SEEDS = 500

test("every step has one best slide, one for nobody and something in between", function()
	for level, info in Logic.levels do
		for seed = 1, SEEDS do
			local round = Logic.deal(level, seeded(seed))
			assert(#round.steps == info.steps and #round.people == info.people)
			for _, step in round.steps do
				assert(#step.slides == info.slides and #step.wishes == info.people)
				local top, liked = Logic.value(step.wishes, step.slides[step.best].icons)
				assert(liked >= 2 and top >= 2)
				local count = { best = 0, fine = 0, nobody = 0 }
				for i, slide in step.slides do
					local value = Logic.value(step.wishes, slide.icons)
					assert(i == step.best or value < top, "two best slides")
					count[Logic.judge(step, i)] += 1
				end
				assert(count.best == 1 and count.nobody >= 1 and count.fine >= 1)
			end
		end
	end
end)

test("level 2 has a question and wishes against each other, level 3 loses the projector", function()
	for seed = 1, SEEDS do
		local two, three = Logic.deal(2, seeded(seed)), Logic.deal(3, seeded(seed))
		local bored, questions, drawn = 0, 0, 0
		for i, step in two.steps do
			local stars = 0
			for _, wish in step.wishes do
				bored += if wish.bored then 1 else 0
				stars += if wish.star then 1 else 0
				assert(wish.bored ~= wish.want)
			end
			assert(stars == 1)
			questions += if step.question then 1 else 0
		end
		for i, step in three.steps do
			assert(step.draw == (i > 2))
			drawn += 1
		end
		assert(bored >= 2 and questions == 1 and drawn == 4)
	end
end)

test("the best slide is different from round to round", function()
	local seen, count = {}, 0
	for seed = 1, 100 do
		local key = Logic.deal(1, seeded(seed)).steps[1]
		local title = key.slides[key.best].title
		if not seen[title] then
			seen[title] = true
			count += 1
		end
	end
	assert(count > 20, tostring(count))
end)

test("sentences: words with room between them, phones never near a word", function()
	for level, info in Logic.levels do
		for _, icon in Logic.icons do
			for seed = 1, 60 do
				local text, marks, long = Logic.sentence(level, icon, seeded(seed))
				assert(#text > 10 and long < 7.5, `{icon} {long}`)
				local phones, words = 0, 0
				for i, mark in marks do
					assert(mark.time < long)
					phones += if mark.phone then 1 else 0
					words += if mark.phone then 0 else 1
					if i > 1 then
						local gap = mark.time - marks[i - 1].time
						assert(gap > info.window * 2, `{icon} {level}: {gap}`)
					end
				end
				assert(phones == info.phones and words >= 7 and words <= 11, `{icon}: {phones} {words}`)
			end
		end
	end
end)

-- A person who hears the beat and presses with some noise.
local function gauss(rand: () -> number): number
	return math.sqrt(-2 * math.log(math.max(rand(), 1e-9))) * math.cos(2 * math.pi * rand())
end
local function perform(
	level: number,
	rand: () -> number,
	noise: number,
	late: number,
	forget: number
): boolean
	local info = Logic.levels[level]
	local _, marks = Logic.sentence(level, Logic.icons[math.floor(rand() * 8) + 1], rand)
	local done: { [number]: boolean } = {}
	local hits, stumbles, words = 0, 0, 0
	for _, mark in marks do
		if not mark.phone then
			words += 1
			if rand() >= forget then
				local id = Logic.press(marks, done, mark.time + late + gauss(rand) * noise, info.window)
				if id and not marks[id].phone then
					done[id] = true
					hits += 1
				else
					stumbles += 1
				end
			end
		end
	end
	return Logic.passed(words, hits, stumbles)
end
local function share(level: number, noise: number, late: number, forget: number, need: number): number
	local good = 0
	for seed = 1, SEEDS do
		local rand = seeded(seed)
		local mistakes = 0
		for _ = 1, Logic.levels[level].steps do
			mistakes += if perform(level, rand, noise, late, forget) then 0 else 1
		end
		good += if mistakes <= need then 1 else 0
	end
	return good / SEEDS
end

test("60 ms of noise is three stars almost always, at least two stars every time", function()
	for level = 1, 3 do
		assert(share(level, 0.06, 0, 0, 4) == 1)
		assert(share(level, 0.06, 0, 0, 1) > 0.97, `level {level}: {share(level, 0.06, 0, 0, 1)}`)
	end
	assert(share(1, 0.06, 0.03, 0.1, 1) > 0.9) -- a bit late and sleepy
end)

test("nobody wins with a random hammer", function()
	for level, info in Logic.levels do
		for seed = 1, 100 do
			local rand = seeded(seed)
			local _, marks, long = Logic.sentence(level, "dog", rand)
			local done: { [number]: boolean } = {}
			local hits, stumbles, words = 0, 0, 0
			for _, mark in marks do
				words += if mark.phone then 0 else 1
			end
			for t = 0, long, 0.1 do
				local id = Logic.press(marks, done, t, info.window)
				if id then
					done[id] = true
				end
				if id and not marks[id].phone then
					hits += 1
				else
					stumbles += 1
				end
			end
			assert(not Logic.passed(words, hits, stumbles), `level {level}`)
		end
	end
end)

test("the result does not depend on the frame rate", function()
	-- presses carry their own time; looking for gone marks later changes nothing
	local _, marks = Logic.sentence(2, "chart", seeded(3))
	local done: { [number]: boolean } = {}
	for i, mark in marks do
		assert(Logic.press(marks, done, mark.time + 0.129, 0.13) == i)
		assert(Logic.press(marks, done, mark.time + 0.131, 0.13) == nil)
		done[i] = true
	end
end)

test("every shape can be drawn, also by a shaking hand", function()
	for _, icon in Logic.icons do
		local dots = Logic.dots(icon, 0.08)
		assert(#dots >= 15 and #dots < 75, `{icon} {#dots}`)
		for seed = 1, 20 do
			local rand = seeded(seed)
			local done = 1
			for _, dot in dots do
				assert(dot[1] >= 0 and dot[1] <= 1 and dot[2] >= 0 and dot[2] <= 1)
				done = Logic.trace(
					dots,
					done,
					dot[1] + (rand() - 0.5) * 0.08,
					dot[2] + (rand() - 0.5) * 0.08,
					0.075
				)
			end
			assert(done == #dots, `{icon} {done} of {#dots}`)
		end
	end
end)

test("questions fit the bubble", function()
	assert(#Logic.questions >= 8)
	for _, q in Logic.questions do
		assert(table.find(Logic.people, q.who) and #q.ask <= 30 and #q.good <= 32 and #q.silly <= 32)
	end
end)

print(`{passed} tests passed`)
