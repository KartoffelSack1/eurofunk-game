--!strict
-- Run: lune run tests/tasks/ClearLine.luau
local Logic = require("../../src/shared/tasks/ClearLineLogic")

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

test("texts: enough, short, simple characters, no doubles", function()
	assert(#Logic.lines >= 30 and #Logic.pairs >= 12)
	local seen = {}
	for _, list in { Logic.lines, Logic.pairs } do
		for _, line in list do
			assert(#line == if list == Logic.lines then 2 else 3)
			assert(#line[1] <= 24, line[1])
			for i = 2, #line do
				assert(#line[i] <= 60 and #string.split(line[i], " ") >= 3, line[i])
				assert(not string.find(line[i], "[^%w%p ]") and not seen[line[i]], line[i])
				seen[line[i]] = true
			end
		end
	end
end)
test("400 seeds per level: goals can be reached, are worth turning, stay on the knobs", function()
	for level, info in Logic.levels do
		for seed = 1, 400 do
			local calls = Logic.deal(level, seeded(seed))
			assert(#calls == info.calls)
			local own = Logic.start()
			local who = {}
			for n, call in calls do
				assert(not who[call.who], "the same caller twice")
				who[call.who] = true
				assert(#call.voices == info.voices)
				for _, voice in call.voices do
					assert(
						not Logic.fits(Logic.goal(voice, 0), own, call.knobs, true),
						"fits before the first turn"
					)
					for time = 0, 30, 0.5 do
						for _, knob in Logic.knobs do
							local at = Logic.goal(voice, time)[knob]
							assert(at >= 0.05 and at <= 0.95 or knob == "echo" and at == 0, `{knob} at {at}`)
							if not table.find(call.knobs, knob) then
								assert(voice.goal[knob] == own[knob], "a knob that is off is needed")
							end
						end
					end
					own = table.clone(voice.goal)
					assert(Logic.fits(voice.goal, own, call.knobs, false))
					assert(Logic.quality(voice.goal, own, call.knobs) == 1)
				end
				assert(n > 1 or level > 1 or #call.knobs == 1)
				if info.voices == 2 then
					local a, b = call.voices[1], call.voices[2]
					assert(not Logic.fits(a.goal, b.goal, call.knobs, true), "two voices at one place")
					assert(Logic.nearest(call, a.goal, 0) == 1 and Logic.nearest(call, b.goal, 0) == 2)
				end
			end
		end
	end
end)
test("listening, locking, and hanging up by mistake", function()
	local call = Logic.deal(1, seeded(3))[1]
	local voice = call.voices[1]
	assert(not Logic.listen(voice, false, 1) and voice.heard == 0)
	assert(Logic.listen(voice, true, 0.3) and voice.heard > 1)
	assert(not Logic.lock(voice, false) and voice.heard == 0 and not voice.locked)
	assert(Logic.lock(voice, true) and voice.locked)
	Logic.listen(voice, false, 5)
	assert(voice.done and Logic.solved(call))
	assert(Logic.display(voice, 0, seeded(1)) == table.concat(voice.words, " "))
end)
test("a drifting voice can be followed: slower than a relaxed hand", function()
	for seed = 1, 200 do
		for _, call in Logic.deal(2, seeded(seed)) do
			local voice = call.voices[1]
			assert(voice.drift)
			for time = 0, 15, 0.1 do
				local a, b = Logic.goal(voice, time), Logic.goal(voice, time + 0.1)
				for _, knob in Logic.knobs do
					assert(math.abs(a[knob] - b[knob]) < 0.0065)
				end
			end
		end
	end
end)
test(
	"quality falls when a knob goes away, the wave stays on the screen, the display is as long as the text",
	function()
		local rand = seeded(9)
		local voice = Logic.deal(3, rand)[1].voices[1]
		local last = 1
		for off = 0, 0.5, 0.05 do
			local own = table.clone(voice.goal)
			own.pitch += off
			local q = Logic.quality(voice.goal, own, Logic.knobs)
			assert(q <= last)
			last = q
		end
		assert(last < 0.4)
		for _ = 1, 3000 do
			local y =
				Logic.wave({ pitch = rand(), strength = rand(), echo = rand() }, rand() * 2 - 1, rand() * 9)
			assert(math.abs(y) <= 1.21, y)
		end
		assert(#Logic.display(voice, 0.5, rand) == #table.concat(voice.words, " "))
		assert(not Logic.dropout(1, 4.1) and Logic.dropout(3, 4.1) and not Logic.dropout(3, 1))
	end
)
print(`{passed} tests passed`)
