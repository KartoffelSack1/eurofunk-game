--!strict
-- Run: lune run tests/tasks/WallBuilder.luau
local Logic = require("../../src/shared/tasks/WallBuilderLogic")
local Pictures = require("../../src/shared/tasks/WallPictures")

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

test("500 seeds per level: right number of panels, always solvable", function()
	for level, info in Logic.levels do
		local seen, count = {}, 0
		for seed = 1, 500 do
			local round = Logic.deal(level, seeded(seed))
			if not seen[round.picture] then
				seen[round.picture] = true
				count += 1
			end
			local cells = info.cols * info.rows
			assert(#round.panels == cells + info.broken)
			local good, broken, turned = {}, 0, 0
			for id, panel in round.panels do
				assert(panel.id == id)
				if panel.broken then
					broken += 1
				else
					assert(not good[panel.cell])
					good[panel.cell] = true
				end
				if panel.turn > 0 then
					turned += 1
				end
			end
			assert(broken == info.broken)
			assert(if info.turns then turned >= #round.panels / 2 else turned == 0)
			for _, panel in round.panels do
				if panel.broken then
					assert(Logic.hang(round, panel, panel.cell) == "broken")
					assert(Logic.repair(panel))
				else
					assert(not Logic.repair(panel))
					if panel.turn > 0 then
						assert(Logic.hang(round, panel, panel.cell) == "turn")
					end
					while panel.turn > 0 do
						Logic.turn(panel)
					end
					local wrong = panel.cell % cells + 1
					assert(Logic.hang(round, panel, wrong) == "place")
					local x, y = Logic.place(level, panel.cell)
					assert(Logic.snap(round, x + 0.3, y - 0.2, false) == panel.cell)
					assert(Logic.hang(round, panel, panel.cell) == "ok")
					assert(Logic.snap(round, x, y, false) ~= panel.cell)
				end
			end
			assert(Logic.left(round) == 0)
		end
		assert(count == #Pictures.list, "not every picture comes")
	end
end)
test("the gloves reach further, and never the same picture twice", function()
	local round = Logic.deal(3, seeded(1))
	assert(Logic.snap(round, -2.1, 1.4, false) == nil)
	assert(Logic.snap(round, -2.1, 1.4, true) == 1)
	for seed = 1, 200 do
		assert(Logic.deal(1, seeded(seed), 3).picture ~= 3)
	end
end)
test("pictures: upright shapes only, inside reason, colours valid", function()
	assert(#Pictures.list >= 5)
	for _, picture in Pictures.list do
		for _, value in { 0.05, 0.5, 0.95 } do
			local shapes = picture.draw(function()
				return value
			end)
			assert(#shapes < 1700, `{picture.id}: {#shapes} shapes`)
			for _, s in shapes do
				assert(s.w > 0 and s.h > 0, picture.id)
				assert(string.match(s.c, "^#%x%x%x%x%x%x$"), picture.id)
			end
		end
	end
end)
-- What a player could mix up: two pieces that look alike, or a piece that looks the same upside down.
test("every piece is different from all others in every turn", function()
	local N = 20
	for _, picture in Pictures.list do
		for _, value in { 0.05, 0.5, 0.95 } do
			local shapes = picture.draw(function()
				return value
			end)
			for level, info in Logic.levels do
				local looks = {}
				for cell = 1, info.cols * info.rows do
					local x, y, w, h = Logic.piece(level, cell)
					local cut = Pictures.cut(shapes, x, y, w, h)
					local grid = {}
					for row = 0, N - 1 do
						for col = 0, N - 1 do
							table.insert(
								grid,
								{ Pictures.colour(cut, x + (col + 0.5) / N * w, y + (row + 0.5) / N * h) }
							)
						end
					end
					looks[cell] = grid
				end
				for a, first in looks do
					for b, second in looks do
						for turn = 0, if info.turns then 3 else 0 do
							if a == b and turn == 0 then
								continue
							end
							local different = 0
							for row = 0, N - 1 do
								for col = 0, N - 1 do
									local r, c = row, col
									for _ = 1, turn do
										r, c = c, N - 1 - r
									end
									local p, q = first[row * N + col + 1], second[r * N + c + 1]
									if
										math.abs(p[1] - q[1])
											+ math.abs(p[2] - q[2])
											+ math.abs(p[3] - q[3])
										> 60
									then
										different += 1
									end
								end
							end
							assert(
								different / (N * N) > 0.08,
								`{picture.id} level {level}: cell {a} looks like cell {b} with turn {turn}: {different / N / N}`
							)
						end
					end
				end
			end
		end
	end
end)
print(`{passed} tests passed`)
