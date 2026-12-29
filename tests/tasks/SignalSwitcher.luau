--!strict
-- Run: lune run tests/tasks/SignalSwitcher.luau
local Logic = require("../../src/shared/tasks/SignalSwitcherLogic")
local MSol = require("../../src/shared/depts/MSol")

local passed = 0
local function test(name: string, body: () -> ())
	local ok, problem = pcall(body)
	if not ok then
		error(`FAIL {name}: {problem}`, 0)
	end
	passed += 1
	print(`ok   {name}`)
end
local function check(condition: any, message: string?)
	if not condition then
		error(message or "check failed", 2)
	end
end
local function seeded(seed: number): () -> number
	local value = seed * 7919 % 2147483647 + 1
	return function()
		value = value * 16807 % 2147483647
		return value / 2147483647
	end
end

-- What a player does about a wish.
local function answer(round: Logic.Round, wish: Logic.Wish): { Logic.Event }
	if wish.kind == "Swap" then
		return Logic.swap(round, wish.other :: number, wish.screen)
	elseif wish.kind == "Spare" then
		local spares = Logic.spares(round, false)
		check(#spares > 0, "no spare source for a black screen")
		return Logic.put(round, spares[#spares], wish.screen)
	end
	return Logic.put(round, wish.source :: string, math.max(wish.screen, 1))
end

local function pickOther(round: Logic.Round, wish: Logic.Wish): string?
	for _, source in round.sources do
		if source ~= wish.source and round.screens[math.max(wish.screen, 1)] ~= source then
			return source
		end
	end
	return nil
end

type Report = {
	mistakes: number,
	late: number,
	wrong: number,
	time: number,
	kinds: { [string]: number },
	most: number,
}
-- A person: `react` seconds for each wish, one after the other, always the oldest first.
local function play(level: number, seed: number, react: number, slips: number?): Report
	local round = Logic.new(level, seeded(seed))
	local luck = seeded(seed + 5000)
	local report: Report = { mistakes = 0, late = 0, wrong = 0, time = 0, kinds = {}, most = 0 }
	local busyWith: Logic.Wish? = nil
	local left = 0
	local function take(events: { Logic.Event })
		for _, event in events do
			if event.kind == "Late" then
				report.late += 1
			elseif event.kind == "Wrong" then
				report.wrong += 1
			elseif event.kind == "Wish" then
				local wish = event.wish :: Logic.Wish
				report.kinds[wish.kind] = (report.kinds[wish.kind] or 0) + 1
			end
		end
	end
	while not round.over do
		take(Logic.tick(round, 1 / 30))
		report.time += 1 / 30
		report.most = math.max(report.most, #round.wishes)
		check(report.time < 900, `level {level} seed {seed} never ends`)
		local seats: { [number]: boolean } = {}
		local screens: { [number]: boolean } = {}
		for _, wish in round.wishes do
			check(not seats[wish.seat], "two people on one seat")
			seats[wish.seat] = true
			for _, screen in { wish.screen, wish.other or -1 } do
				check(screen <= 0 or not screens[screen], "two wishes for one screen")
				screens[screen] = true
			end
			if wish.source then
				check(wish.source ~= round.broken, "wish for a broken source")
				check(
					wish.kind == "All" or round.screens[wish.screen] ~= wish.source,
					"the wish is already true"
				)
			end
		end
		if busyWith and not table.find(round.wishes, busyWith) then
			busyWith = nil
		end
		if not busyWith and round.wishes[1] then
			busyWith, left = round.wishes[1], react
		end
		if busyWith then
			left -= 1 / 30
			if left <= 0 then
				local wish = busyWith
				if luck() < (slips or 0) then
					local at = pickOther(round, wish)
					if at then
						take(Logic.put(round, at, math.max(wish.screen, 1)))
					end
					left = react
				else
					local events = answer(round, wish)
					check(events[1] and events[1].kind == "Right", "the right answer is not accepted")
					take(events)
					busyWith = nil
				end
			end
		end
	end
	report.mistakes = report.late + report.wrong
	return report
end
test("levels: screens, sources, spares", function()
	for level, spec in Logic.levels do
		check(spec.sources > spec.columns * spec.rows, "no spare sources")
		check(table.find(Logic.sources, spec.last) :: number <= spec.sources, "last source is missing")
		for seed = 1, 100 do
			local round = Logic.new(level, seeded(seed))
			local seen: { [string]: boolean } = {}
			for _, source in round.screens do
				check(not seen[source], "a picture is twice on the wall")
				seen[source] = true
			end
		end
	end
	for _, source in Logic.sources do
		check(Logic.names[source] and #Logic.hints[source] == 3, source)
	end
end)

test("a quick player makes no mistake, 300 rounds per level", function()
	for level = 1, 3 do
		local time, longest = 0, 0
		for seed = 1, 300 do
			local report = play(level, seed, 2.6)
			check(report.mistakes == 0, `level {level} seed {seed}: {report.mistakes} mistakes`)
			time += report.time
			longest = math.max(longest, report.time)
			if level == 3 then
				check((report.kinds.Swap or 0) >= 2, "too few swaps")
				check((report.kinds.Spare or 0) >= 2, "too few black screens")
			else
				check(not report.kinds.Swap and not report.kinds.Spare, "twist too early")
			end
			check(report.most <= ({ 1, 2, 3 })[level], "too many wishes at once")
		end
		print(string.format("     level %d: %.0f s on average, longest %.0f s", level, time / 300, longest))
		check(time / 300 > 30 and longest < 95, "a round should take 40 to 90 seconds")
	end
end)

test("a slow player still gets three stars on level 1 and at least two on level 2 and 3", function()
	local job: any = MSol.tasks[2]
	check(job.id == "SignalSwitcher")
	for seed = 1, 200 do
		check(play(1, seed, 12).mistakes == 0, "12 s per wish must be enough on level 1")
		check(play(2, seed, 5).mistakes <= job.two, "level 2 is too fast")
		check(play(3, seed, 4.5).mistakes <= job.two, "level 3 is too fast")
	end
end)

test("rounds full of wrong clicks and late wishes always end", function()
	for level = 1, 3 do
		for seed = 1, 100 do
			check(play(level, seed, 3, 0.4).wrong > 0)
			play(level, seed, 30) -- everything late
		end
	end
end)

test("late: one mistake, a colleague does it, the last wish waits", function()
	local round = Logic.new(3, seeded(4))
	local late = 0
	for _ = 1, 60 * 400 do
		for _, event in Logic.tick(round, 1 / 60) do
			late += if event.kind == "Late" then 1 else 0
		end
	end
	check(late == round.spec.wishes + 1, `{late} late wishes`)
	check(#round.wishes == 1 and round.wishes[1].kind == "All" and not round.over)
	check(not table.find(round.screens, ""), "a screen stays black")
	check(Logic.put(round, "Mountain", 2)[2].kind == "Over")
	check(Logic.progress(round) == 1)
end)

test("harmless clicks are no mistake", function()
	local round = Logic.new(1, seeded(9))
	check(Logic.put(round, round.sources[1], 1)[1].kind == "Nothing", "before the first wish")
	check(#Logic.put(round, "Nonsense", 1) == 0 and #Logic.put(round, "Map", 99) == 0)
	while #round.wishes == 0 do
		Logic.tick(round, 0.1)
	end
	local wish = round.wishes[1]
	check(Logic.put(round, round.screens[wish.screen], wish.screen)[1].why == "Same")
	wish.left = 1
	local at = wish.screen % 3 + 1
	check(Logic.put(round, wish.source :: string, at)[1].kind == "Wrong", "wrong screen")
	check(wish.left == 5, "no extra time after a mistake")
end)

print(`{passed} tests passed`)
