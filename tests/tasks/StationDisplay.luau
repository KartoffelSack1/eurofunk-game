--!strict
-- Run: lune run tests/tasks/StationDisplay.luau
local Logic = require("../../src/shared/tasks/StationDisplayLogic")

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
local SLOTS = { { 3, 3 }, { 4, 4, 4 }, { 6, 8 } }

test("800 seeds per level: solvable, no tile twice, crews need different things", function()
	for level = 1, 3 do
		for seed = 1, 800 do
			local waves = Logic.deal(level, seeded(seed))
			assert(#waves == #SLOTS[level])
			local told = {}
			for w, wave in waves do
				local slots, seen = 0, {}
				for id, tile in wave.tiles do
					assert(tile.id == id)
					local key = tile.kind .. tile.value
					assert(not seen[key], "tile twice: " .. key)
					seen[key] = tile
				end
				assert(#wave.tiles <= 12, "too many tiles")
				if wave.swap then
					local other = wave.alarms[3 - wave.swap.alarm]
					assert(wave.swap.from ~= wave.swap.to and other.gate ~= wave.swap.to)
					assert(wave.alarms[wave.swap.alarm].gate == wave.swap.from)
					assert(seen["gate" .. wave.swap.to], "no tile for the other gate")
				end
				for _ = 1, 2 do -- before and after the gate is blocked
					local gone: { [any]: boolean } = {}
					for _, alarm in wave.alarms do
						local placed = {}
						for _, kind in alarm.slots do
							local tile = seen[kind .. (alarm :: any)[kind]]
							assert(tile and not gone[tile], `{kind} is missing or needed twice`)
							gone[tile] = true
							placed[kind] = tile
						end
						local missing, wrong = Logic.check(alarm, placed)
						assert(#missing == 0 and #wrong == 0)
						assert(#(Logic.check(alarm, {})) == #alarm.slots)
					end
					Logic.block(wave)
				end
				for _, alarm in wave.alarms do
					slots += #alarm.slots
					assert(Logic.vehicle(alarm.vehicle).seats == alarm.people)
					assert(Logic.gear(alarm.gear).hint, "a joke is never right")
					assert(not told[alarm.story], "the same story twice")
					told[alarm.story] = true
				end
				assert(slots == SLOTS[level][w])
				assert(#wave.tiles > slots, "no wrong tiles")
				assert((level == 1) == (wave.seconds == nil), "level 1 has no clock")
			end
		end
	end
end)
test("wrong tiles are found and have words", function()
	local waves = Logic.deal(2, seeded(5))
	for _, wave in waves do
		local alarm = wave.alarms[1]
		for _, tile in wave.tiles do
			if tile.value ~= (alarm :: any)[tile.kind] then
				local _, wrong = Logic.check(alarm, { [tile.kind] = tile })
				assert(#wrong == 1 and wrong[1] == tile.kind)
				assert(#Logic.confusedText(alarm, tile.kind, tile) < 90)
			end
		end
	end
end)
test("texts: at least 20 stories, unique, short, every gear and every story comes", function()
	assert(#Logic.stories >= 20)
	local seen, gears = {}, {}
	for _, story in Logic.stories do
		assert(not seen[story.what])
		seen[story.what] = true
		gears[story.gear] = true
		assert(#story.what <= 66, story.what)
		assert(#story.thanks <= 60, story.thanks)
		assert(not string.find(story.what .. story.thanks, "—"))
	end
	for _, gear in Logic.gears do
		assert(gears[gear.id], gear.id .. " is never needed")
	end
	local told, count = {}, 0
	for seed = 1, 300 do
		for _, wave in Logic.deal(2, seeded(seed)) do
			if not told[wave.alarms[1].story] then
				told[wave.alarms[1].story] = true
				count += 1
			end
		end
	end
	assert(count == #Logic.stories)
	for _, language in Logic.languages do
		for _, kind in { "name", "title", "vehicle", "street", "gate", "arrow", "gear" } do
			assert(language[kind])
		end
	end
end)
print(`{passed} tests passed`)
