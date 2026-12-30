--!strict
-- Run: lune run tests/tasks/PanelCutter.luau
local Logic = require("../../src/shared/tasks/PanelCutterLogic")
local Production = require("../../src/shared/depts/Production") :: any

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
	local function roll(): number
		value = (value * 16807) % 2147483647
		return value / 2147483647
	end
	roll()
	return roll
end
local rule = { three = 1, two = 4 }
for _, job in Production.tasks do
	if job.id == "PanelCutter" then
		rule = job
	end
end

type Hand = { speed: number, shake: number, uneven: number, delay: number, pause: number }
type Report = { mistakes: number, seconds: number, mm: number, finished: boolean, off: number, burn: number }
-- A hand that wants to follow the line: it trembles, changes its speed and sees the sheet a moment too late.
local function play(level: number, seed: number, hand: Hand): Report
	local random = seeded(seed)
	local round = Logic.build(level, random)
	Logic.peel(round)
	local dt = 1 / 60
	local seconds, off, burn = 0, 0, 0
	local jx, jy, pace = 0, 0, 1
	local mx, my = round.x, round.y
	local seen: { { number } } = {} -- where the line was
	local done = false
	local function frame(x: number, y: number, down: boolean): boolean -- true = the beam went out
		seconds += dt
		local k = math.exp(-dt / 0.16)
		local kick = math.sqrt(1 - k * k) * hand.shake
		jx = jx * k + kick * (random() + random() + random() - 1.5) * 2
		jy = jy * k + kick * (random() + random() + random() - 1.5) * 2
		pace = math.clamp(pace + (random() - 0.5) * hand.uneven * 0.3 + (1 - pace) * 0.04, 0.3, 2)
		mx, my = x + jx, y + jy
		local out = false
		for _, event in Logic.step(round, dt, mx, my, down) do
			if event.what == "off" then
				off += 1
			elseif event.what == "burn" then
				burn += 1
			elseif event.what == "done" then
				done = true
			end
			if event.what ~= "start" and event.what ~= "burn" then
				out = true
			end
		end
		return out
	end
	local function hold(piece: Logic.Piece, x: number, y: number): (number, number)
		local wx, wy = Logic.out(round, piece, x, y)
		table.insert(seen, { wx - x, wy - y })
		local old = seen[math.max(#seen - math.floor(hand.delay / dt), 1)]
		local px, py = x + old[1], y + old[2]
		return if piece.mirror then 2 * piece.x - px else px, py
	end
	for _, contour in round.contours do
		local piece = round.pieces[contour.piece]
		local n = #contour.cells
		local tries = 0
		while contour.open > 0 and tries < 60 and seconds < 400 do
			tries += 1
			-- the start of an uncut part
			local from = 1
			for i, cell in contour.cells do
				if not cell.cut and (contour.open == n or contour.cells[(i - 2) % n + 1].cut) then
					from = i
					break
				end
			end
			seen = {}
			for _ = 1, math.floor(hand.pause / dt) do -- goes there
				frame(hold(piece, contour.cells[from].x, contour.cells[from].y))
			end
			for _ = 1, 20 do
				local x, y = hold(piece, contour.cells[from].x, contour.cells[from].y)
				frame(x, y, false)
			end
			local s = from - 1
			local lead = 0
			while contour.open > 0 and seconds < 400 do
				local i = math.floor(s)
				local a, b = contour.cells[i % n + 1], contour.cells[(i + 1) % n + 1]
				local t = s - i
				local x, y = hold(piece, a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
				if frame(x, y, true) then
					break
				end
				lead += dt
				if lead > 0.12 then
					s += hand.speed * (if piece.thick then 0.6 elseif piece.mirror then 0.7 else 1) * pace * dt / Logic.CELL
				end
				if s > from - 1 + n + 12 then
					break
				end
			end
		end
	end
	frame(mx, my, false)
	return {
		mistakes = off + burn,
		seconds = seconds,
		mm = Logic.average(round),
		finished = done,
		off = off,
		burn = burn,
	}
end
local steady: Hand = { speed = 2, shake = 0.07, uneven = 0.25, delay = 0.15, pause = 0.6 }
local shaky: Hand = { speed = 1.9, shake = 0.24, uneven = 0.6, delay = 0.25, pause = 0.8 }
local wild: Hand = { speed = 5.5, shake = 0.3, uneven = 0.8, delay = 0.25, pause = 0.4 }

test("500 seeds: every piece lies on the sheet, no two touch, holes lie inside", function()
	for level, rules in Logic.levels do
		local kinds, count = {}, 0
		for seed = 1, 500 do
			local round = Logic.build(level, seeded(seed))
			assert(#round.pieces == 2 + rules.gifts and round.left == round.cells)
			local key = ""
			for i, piece in round.pieces do
				key ..= piece.kind
				assert(#piece.contours == 1 or rules.curves, "a hole in level 1")
				for k, contour in piece.contours do
					assert(contour.hole == (k < #piece.contours) and #contour.cells >= 16)
					local list = contour.cells
					for c, cell in list do
						assert(
							cell.x > Logic.LEFT + 0.3 and cell.x < Logic.RIGHT - 0.3,
							piece.kind .. " leaves the sheet"
						)
						assert(
							cell.y > Logic.BOTTOM + 0.3 and cell.y < Logic.TOP - 0.3,
							piece.kind .. " leaves the sheet"
						)
						assert(math.abs(cell.x - piece.x) < piece.w / 2 + 0.01)
						assert(math.abs(cell.y - piece.y) < piece.h / 2 + 0.01)
						local after = list[c % #list + 1]
						local d = math.sqrt((after.x - cell.x) ^ 2 + (after.y - cell.y) ^ 2)
						assert(d < Logic.CELL * 1.7, `{piece.kind}: a gap of {d}`)
					end
				end
				for j = i + 1, #round.pieces do
					local other = round.pieces[j]
					local gx = math.abs(piece.x - other.x) - (piece.w + other.w) / 2
					local gy = math.abs(piece.y - other.y) - (piece.h + other.h) / 2
					assert(math.max(gx, gy) > 0.6, `{piece.kind} touches {other.kind}`)
				end
			end
			if not kinds[key] then
				kinds[key] = true
				count += 1
			end
		end
		assert(count > 40, "not enough variety: " .. count)
	end
end)

test("strips fill the shape and leave the holes open", function()
	for seed = 1, 60 do
		local round = Logic.build(2, seeded(seed))
		for _, piece in round.pieces do
			local rings, area = {}, 0
			for k, contour in piece.contours do
				rings[k] = contour.cells :: any
				local sum = 0
				for i, a in contour.cells do
					local b = contour.cells[i % #contour.cells + 1]
					sum += a.x * b.y - b.x * a.y
				end
				assert(sum > 0, piece.kind .. " runs with the clock")
				area += sum / 2 * (if contour.hole then -1 else 1)
			end
			local strips = Logic.strips(rings, 0.12)
			local filled = 0
			for _, bar in strips do
				filled += bar[3] * bar[4]
			end
			assert(math.abs(filled - area) < area * 0.02, `{piece.kind}: {filled} instead of {area}`)
			assert(#strips < 160, `{piece.kind}: {#strips} parts`)
		end
	end
end)

for _, case in
	{
		{ "a steady hand", steady, { rule.three, rule.three, rule.three } },
		{ "a shaky hand", shaky, { rule.two, 99, 99 } },
	}
do
	local name, hand, allowed = case[1] :: string, case[2] :: Hand, case[3] :: { number }
	test(name, function()
		for level = 1, 3 do
			local worst, seconds, mm, sum = 0, 0, 0, 0
			for seed = 1, 60 do
				local r = play(level, seed, hand)
				assert(r.finished, `level {level} seed {seed}: does not come to an end`)
				worst = math.max(worst, r.mistakes)
				sum += r.mistakes
				seconds += r.seconds / 60
				mm += r.mm / 60
				assert(r.mistakes <= allowed[level], `level {level} seed {seed}: {r.off} off, {r.burn} burns`)
			end
			print(
				string.format(
					"     level %d: %.0f s, %.2f mm, mistakes %.2f, worst %d",
					level,
					seconds,
					mm,
					sum / 60,
					worst
				)
			)
		end
	end)
end

test("too fast does not cut, but it is no mistake", function()
	local slow, quick = play(1, 3, steady), play(1, 3, wild)
	assert(quick.finished and quick.burn == 0)
	assert(slow.mm < quick.mm)
end)

test("standing still burns once, then there is time to go on", function()
	local round = Logic.build(1, seeded(4))
	local cell = round.contours[1].cells[10]
	local burns, first = 0, 0
	for i = 1, 60 * 4 do
		for _, event in Logic.step(round, 1 / 60, cell.x, cell.y, i > 30) do
			if event.what == "burn" then
				burns += 1
				first = if first == 0 then (i - 30) / 60 else first
			end
		end
	end
	assert(burns == 2 or burns == 1)
	assert(first > 1.2, "burns too early: " .. first)
end)

test("outline before its holes is refused, a click on nothing too, without a mistake", function()
	local round = Logic.build(2, seeded(9))
	local outline = round.pieces[1].contours[#round.pieces[1].contours]
	local cell = outline.cells[1]
	local said = {}
	for i = 1, 60 do
		for _, event in Logic.step(round, 1 / 60, cell.x, cell.y, i > 40) do
			said[event.what] = true
		end
	end
	assert(said.order and not said.start and outline.open == #outline.cells)
end)

test("the film has to go first", function()
	local round = Logic.build(3, seeded(2))
	local cell = round.contours[1].cells[1]
	local film = false
	for i = 1, 60 do
		for _, event in Logic.step(round, 1 / 60, cell.x, cell.y, i > 40) do
			film = film or event.what == "film"
		end
	end
	assert(film and round.left == round.cells)
end)

print(`{passed} tests passed`)
