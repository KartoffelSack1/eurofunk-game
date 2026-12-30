--!strict
-- Run: lune run tests/tasks/LaptopPit.luau
local Logic = require("../../src/shared/tasks/LaptopPitLogic")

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

test("500 seeds per level: following the next grip always ends with the sticker", function()
	for level, info in Logic.levels do
		local looks, different = {}, 0
		for seed = 1, 500 do
			local list = Logic.deal(level, seeded(seed))
			assert(#list == #info.jobs)
			local shelf = Logic.shelf(level, list)
			local key, lies, updates = "", 0, 0
			for id, laptop in list do
				assert(#laptop.jobs == info.jobs[id] and #laptop.slip == #laptop.jobs)
				key ..= table.concat(laptop.jobs, ",") .. ";"
				local seen = {}
				for _, kind in laptop.jobs do
					assert(not seen[kind])
					seen[kind] = true
				end
				assert(not (seen.screen and seen.smudge))
				if laptop.wrong then
					lies += 1
					assert(id > 1 and seen[laptop.wrong.real] and not seen[laptop.wrong.says])
					assert(table.find(laptop.slip, laptop.wrong.says))
				end
				updates += if seen.update then 1 else 0
				local side, steps = "top", 0
				while true do
					steps += 1
					assert(steps < 60, `level {level} seed {seed} does not end`)
					local parts = string.split(Logic.next(laptop, side), ":")
					local what, a, b = parts[1], parts[2], parts[3]
					if what == "sticker" then
						break
					elseif what == "flip" then
						side = if side == "top" then "bottom" else "top"
					elseif what == "take" then
						assert(Logic.side[a] == side and Logic.take(laptop, a) == "ok")
						Logic.back(laptop, a)
						assert(Logic.take(laptop, a) == "ok")
						local held = laptop.slots[a]
						assert(not Logic.bin(laptop, a, if held.works then "recycle" else "reuse"))
						assert(Logic.take(laptop, a) == "ok")
					elseif what == "box" then
						for _, slot in laptop.slots do
							if slot.state == "hand" then
								assert(Logic.bin(laptop, slot.kind, a))
							end
						end
					elseif what == "part" then
						assert(table.find(shelf, a .. ":" .. b), "not in the shelf")
						assert(Logic.put(laptop, a, "x") == "wrong")
						assert(Logic.put(laptop, a, b) == "ok")
						assert(Logic.put(laptop, a, b) == "full")
					elseif what == "peel" then
						Logic.startUpdate(laptop, level)
					elseif what == "answer" then
						assert(Logic.answer(laptop))
					elseif what == "wait" then
						steps -= 1
						for _ = 1, 30 do
							Logic.stepUpdate(laptop, 1 / 60)
						end
					else
						local kind = ({ shake = "crumbs", can = "dust", cloth = "smudge" } :: any)[what]
						assert(kind, what)
						assert(Logic.clean(laptop, kind) and not Logic.clean(laptop, kind))
					end
				end
				assert(#Logic.missing(laptop) == 0)
			end
			assert(lies == info.lies, `level {level} seed {seed}: {lies} wrong slips`)
			assert(info.updates == 0 or updates == info.updates)
			if not looks[key] then
				looks[key] = true
				different += 1
			end
		end
		print(`     level {level}: {different} different job lists in 500 seeds`)
		assert(different > 90)
	end
end)
test("every round has at least one part to swap and one job for the hands", function()
	for level in Logic.levels do
		for seed = 1, 500 do
			local swap, hand = false, false
			for _, laptop in Logic.deal(level, seeded(seed)) do
				for _, kind in laptop.jobs do
					if Logic.swaps[kind] then
						swap = true
					else
						hand = true
					end
				end
			end
			assert(swap and hand)
		end
	end
end)
test("healthy parts stay, and nothing comes out during an update", function()
	for seed = 1, 200 do
		for _, laptop in Logic.deal(3, seeded(seed)) do
			for kind in laptop.slots do
				if not Logic.has(laptop, kind) then
					assert(Logic.take(laptop, kind) == "fine")
				end
			end
			if Logic.has(laptop, "update") then
				Logic.startUpdate(laptop, 3)
				for kind in laptop.slots do
					assert(Logic.take(laptop, kind) == "updating")
				end
				local events, time = {}, 0
				while not laptop.done.update do
					time += 1 / 60
					assert(time < 30)
					local event = Logic.stepUpdate(laptop, 1 / 60)
					if event then
						table.insert(events, event)
					end
					if event == "ask" then
						assert(Logic.stepUpdate(laptop, 5) == nil and Logic.answer(laptop))
					end
				end
				assert(table.concat(events, " ") == "jump ask done")
				assert(time > 9 and time < 16, tostring(time))
			end
		end
	end
end)
test("shaking counts real swings only", function()
	local s = Logic.swing()
	for i = 1, 300 do
		Logic.swung(s, math.sin(i) * 0.2)
	end
	assert(s.count == 0)
	for i = 1, 240 do
		Logic.swung(s, math.sin(i / 60 * 2 * math.pi * 2) * 1.2) -- 4 s, two times per second
	end
	assert(s.count >= 14 and s.count <= 16, tostring(s.count))
end)
test("texts: many names, short enough, no long dashes", function()
	assert(#Logic.names >= 25 and #Logic.owners >= 25)
	local seen = {}
	local function look(text: string, long: number)
		assert(#text <= long, text)
		assert(not string.find(text, "—") and not string.find(text, "–"), text)
		assert(not seen[text], text)
		seen[text] = true
	end
	for _, name in Logic.names do
		look(name, 20)
	end
	for _, owner in Logic.owners do
		look(owner, 30)
	end
	for _, kind in Logic.kinds do
		for _, text in Logic.quotes[kind] do
			look(text, 42)
		end
	end
end)
print(`{passed} tests passed`)
