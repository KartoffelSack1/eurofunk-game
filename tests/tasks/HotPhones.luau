--!strict
-- Run: lune run tests/tasks/HotPhones.luau
local Logic = require("../../src/shared/tasks/HotPhonesLogic")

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

-- words that give the desk away; a text must not have a word of another desk
local WORDS = {
	hardware = {
		"screen",
		"mouse",
		"keyboard",
		"printer",
		"headset",
		"monitor",
		"docking",
		"laptop lid",
		"charging",
		"webcam",
		"battery",
		"fan",
		"desk phone",
		"key E",
		"space bar",
	},
	network = { "wlan", "internet", "network", "vpn", "offline", "connection" },
	software = {
		"excel",
		"update",
		"font",
		"program",
		"browser",
		"window",
		"app ",
		"spell",
		"pdf",
		"table calc",
		"toolbar",
		"version",
	},
	accounts = { "password", "account", "user name", "login", "rights", "unlock", "folder" },
	lever = { "frozen" },
}
local function has(text: string, words: { string }): boolean
	for _, word in words do
		if string.find(string.lower(text), string.lower(word), 1, true) then
			return true
		end
	end
	return false
end

test("at least 60 texts, all different, short, and clear", function()
	local seen, count = {}, 0
	for desk, list in Logic.texts do
		for _, text in list do
			assert(not seen[text], "twice: " .. text)
			seen[text] = true
			count += 1
			assert(#text <= 62, "too long: " .. text)
			assert(has(text, WORDS[desk]), "no word of its desk: " .. text)
			assert(desk == "lever" or not has(text, WORDS.lever), "frozen things go to the lever: " .. text)
			for _, one in Logic.outages do
				assert(not has(text, { one.name }), "names a system that can break: " .. text)
			end
		end
	end
	assert(count >= 60, `only {count}`)
	for _, one in Logic.outages do
		assert(#one.texts == 8)
		for _, text in one.texts do
			assert(has(text, { one.name }) and #text <= 62, text)
		end
	end
	print(`     {count} texts and {#Logic.outages * 8} for broken systems`)
end)

test(`{SEEDS} seeds per level: no text twice, every desk has work`, function()
	for level, info in Logic.levels do
		for seed = 1, SEEDS do
			local s = Logic.deal(level, seeded(seed))
			assert(#s.queue == info.calls and #s.desks == info.desks + (if info.lever then 1 else 0))
			local texts, work, outage, vip = {}, {}, 0, 0
			for _, call in s.queue do
				assert(not texts[call.text], "twice: " .. call.text)
				texts[call.text] = true
				assert(table.find(s.desks, call.desk), "no desk for " .. call.text)
				work[call.desk] = (work[call.desk] or 0) + 1
				outage += if call.outage then 1 else 0
				vip += if call.vip then 1 else 0
			end
			for _, desk in s.desks do
				assert((work[desk] or 0) >= 1, `level {level} seed {seed}: nobody calls {desk}`)
			end
			assert(outage == info.outage and vip == (if info.outage > 0 then 1 else 0), `{outage} {vip}`)
		end
	end
end)

test("the next round does not repeat the last one", function()
	for seed = 1, 100 do
		local first = Logic.deal(1, seeded(seed))
		local said = {}
		for _, call in first.queue do
			said[call.text] = true
		end
		for _, call in Logic.deal(1, seeded(seed + 500), said).queue do
			assert(not said[call.text], "again: " .. call.text)
		end
	end
end)

-- Somebody who needs `speed` seconds for every call and always takes the angriest one.
local function person(level: number, seed: number, speed: number, sign: boolean): (number, number)
	local s = Logic.deal(level, seeded(seed))
	local time, mistakes, hand, left = 0, 0, nil :: Logic.Call?, 0
	while not Logic.over(s) do
		time += 0.05
		assert(time < 300, "never ends")
		for _, event in Logic.step(s, 0.05) do
			mistakes += if event.kind == "gone" then 1 else 0
		end
		if hand then
			left -= 0.05
			if left <= 0 then
				local call = hand :: Logic.Call
				local answer = Logic.give(s, Logic.lineOf(s, call) :: number, call.desk)
				assert(answer == "ok" or answer == "changed", answer)
				call.held = false
				hand = nil
			end
		else
			local down = 0
			for line = 1, Logic.levels[level].lines do
				local call = s.lines[line]
				if call then
					down += if call.outage then 1 else 0
					if
						not (s.sign and call.outage) and (not hand or call.mood < (hand :: Logic.Call).mood)
					then
						hand = call
					end
				end
			end
			if sign and down >= 2 and not s.sign then
				hand = nil
				assert(Logic.hang(s) == "ok")
			end
			if hand then
				(hand :: Logic.Call).held = true
				left = speed
			end
		end
	end
	return mistakes, time
end
test("a normal person gets every caller, the sign makes level 3 easy", function()
	for level = 1, 3 do
		for _, speed in { 2.5, 4, 5.5 } do
			local sum, worst, time = 0, 0, 0
			for seed = 1, 200 do
				local mistakes, needed = person(level, seed, speed, true)
				sum += mistakes
				worst = math.max(worst, mistakes)
				time += needed
			end
			print(
				string.format(
					"     level %d, %.1f s for a call: %.2f lost, worst %d, %.0f s",
					level,
					speed,
					sum / 200,
					worst,
					time / 200
				)
			)
			assert(speed > 4 or sum == 0, "too hard")
		end
	end
	local without = 0
	for seed = 1, 200 do
		without += person(3, seed, 5, false)
	end
	print(string.format("     level 3 without the sign, 5 s for a call: %.2f lost", without / 200))
end)

test("wrong desk, sign, VIP and music", function()
	local s = Logic.deal(3, seeded(3))
	assert(Logic.hang(s) == "early" and not s.sign)
	Logic.step(s, 1)
	local line, call = 0, nil :: Logic.Call?
	for k = 1, 3 do
		if s.lines[k] then
			line, call = k, s.lines[k]
		end
	end
	assert(call)
	local bad = if call.desk == "network" then "hardware" else "network"
	assert(Logic.give(s, line, bad) == "wrong" and s.lines[line] == call and call.wrong == 1)
	call.mood = 0.5
	assert(Logic.play(s) and call.mood > 0.75 and not Logic.play(s))
	local before = call.mood
	Logic.step(s, 1)
	assert(call.mood == before, "music does not calm")
	assert(Logic.give(s, line, call.desk) == "ok" and s.done == 1 and s.streak == 1)
	for _, one in s.queue do
		if one.vip then
			local first = one.desk
			local many = #(one.vip :: any)
			for _ = 1, many do
				assert(Logic.change(one))
			end
			assert(not Logic.change(one) and one.desk ~= first)
		end
	end
end)

test("the sign answers everybody who calls about the broken system", function()
	for seed = 1, 100 do
		local s = Logic.deal(3, seeded(seed))
		local known, hung = 0, false
		for _ = 1, 4000 do
			for _, event in Logic.step(s, 0.05) do
				if event.kind == "known" then
					known += 1
				elseif event.kind == "arrive" and event.call.outage and not hung then
					hung = true
					assert(Logic.hang(s) == "ok")
				end
			end
			for line = 1, 3 do
				local call = s.lines[line]
				if call and not call.outage then
					Logic.give(s, line, call.desk)
				end
			end
		end
		assert(Logic.over(s) and known == Logic.levels[3].outage, `seed {seed}: {known}`)
	end
end)

print(`{passed} tests passed`)
