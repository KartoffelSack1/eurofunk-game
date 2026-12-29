--!strict
-- Run: lune run tests/rack.luau
local Logic = require("../src/shared/RackLogic")
local Steps = require("../src/shared/Steps")
local Text = require("../src/shared/Text")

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
	local value = seed
	return function()
		value = (value * 16807) % 2147483647
		return value / 2147483647
	end
end
local function solve(tangle: { Logic.Strand }, random: () -> number)
	local gone: { [string]: boolean } = {}
	for _ = 1, #tangle do
		local free = Logic.free(tangle, gone)
		assert(#free > 0, "stuck")
		gone[free[math.floor(random() * #free * 0.999) + 1]] = true
	end
	assert(#Logic.free(tangle, gone) == 0)
end

test("2000 tangles: solvable with any choice, and two cables held down", function()
	for seed = 1, 2000 do
		local random = seeded(seed)
		local tangle = Logic.deal(Steps.cables :: { any }, random)
		assert(#tangle == 5 and #Logic.free(tangle, {}) <= 3)
		solve(tangle, random)
	end
end)

test("a half finished rack and a stuck random still give a good tangle", function()
	for count = 0, 5 do
		local ids: { string } = {}
		for i = 1, count do
			ids[i] = Steps.cables[i]
		end
		for _, constant in { 0, 0.5, 0.999 } do
			local tangle = Logic.deal(ids, function()
				return constant
			end)
			assert(count - #Logic.free(tangle, {}) >= math.min(2, count - 1))
			solve(tangle, seeded(7))
		end
	end
end)

test("only a crossing cable on a higher layer blocks, until it is gone", function()
	local tangle = {
		{ id = "A", floor = 1, plug = 3, layer = 1 },
		{ id = "B", floor = 2, plug = 1, layer = 2 },
		{ id = "C", floor = 3, plug = 2, layer = 3 },
	}
	local over = Logic.blockers(tangle, {}, "A")
	assert(#over == 2 and over[1].id == "C" and over[2].id == "B")
	assert(#Logic.blockers(tangle, {}, "B") == 0, "B and C do not cross")
	assert(#Logic.blockers(tangle, { B = true, C = true }, "A") == 0)
	assert(#Logic.blockers(tangle, {}, "Nope") == 0)
end)

test("ports hold every cable once and change between openings", function()
	local orders: { [string]: boolean } = {}
	local different = 0
	for seed = 1, 50 do
		local ports = Logic.ports(seeded(seed * 7919))
		assert(#ports == 5)
		for _, id in Steps.cables do
			assert(table.find(ports, id :: string) and Text.cables[id], id)
		end
		local key = table.concat(ports, ",")
		if not orders[key] then
			orders[key] = true
			different += 1
		end
	end
	assert(different > 20)
end)

test("drawn strands cross exactly when the rule says so", function()
	for seed = 1, 200 do
		local tangle = Logic.deal(Steps.cables :: { any }, seeded(seed))
		for i, a in tangle do
			for j = i + 1, #tangle do
				local b = tangle[j]
				local pa = Logic.loose(a.floor, 0, a.plug, 9)
				local pb = Logic.loose(b.floor, 0, b.plug, 9)
				local flips, sign = 0, math.sign(pa[1].x - pb[1].x)
				for k = 2, Logic.POINTS do
					local now = math.sign(pa[k].x - pb[k].x)
					if now ~= 0 and now ~= sign then
						flips += 1
						sign = now
					end
				end
				assert(flips == (if Logic.crosses(a, b) then 1 else 0))
			end
		end
	end
end)

-- field sizes: 640x360 phone, common phones, 1080p
local SIZES = { { 620, 236 }, { 780, 270 }, { 856, 330 }, { 856, 538 } }

test("layout fits from 640x360 to 1080p", function()
	for _, size in SIZES do
		local l = Logic.layout(size[1], size[2])
		assert(l.switchY + l.unit <= l.panelY and l.panelY + l.panelH <= l.barY and l.barY < l.rackH)
		assert(l.jackY + 11 <= l.barY and l.jackY - 11 >= l.panelY + 22)
		assert(l.tagY - 10 >= l.rackH, "plugs start below the rack")
		assert(l.tagW >= 104, "room for icon and name")
		assert(l.floorY - (l.tagY + l.tagH) >= 50, `room to see the crossings {size[2]}`)
		assert(Logic.column(l, 1, 5) - l.tagW / 2 >= l.left)
		assert(Logic.column(l, 5, 5) + l.tagW / 2 <= l.right)
	end
end)

test("tidy cables end in their jack, stay in the rack and never touch", function()
	for _, size in SIZES do
		local l = Logic.layout(size[1], size[2])
		local lines = {}
		for column = 1, 5 do
			local points = Logic.tidy(l, column, 5)
			assert(#points == Logic.POINTS)
			assert(points[#points].x == Logic.column(l, column, 5) and points[#points].y == l.jackY)
			local dense = {}
			for i = 2, #points do
				local a, b = points[i - 1], points[i]
				assert(a.x >= 3 and a.x <= size[1] - 3)
				local steps = math.max(math.ceil(math.max(math.abs(a.x - b.x), math.abs(a.y - b.y)) / 3), 1)
				for k = 0, steps do
					local t = k / steps
					table.insert(dense, { x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t })
				end
			end
			for _, other in lines do
				for _, p in dense do
					for _, q in other do
						assert((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2 > 36, "cables touch")
					end
				end
			end
			table.insert(lines, dense)
		end
	end
end)

test("shapes blend and the pop ends at rest", function()
	local l = Logic.layout(620, 236)
	local a, b = Logic.loose(0, 0, 50, 50), Logic.tidy(l, 1, 5)
	assert(Logic.blend(a, b, 0)[3].x == a[3].x and math.abs(Logic.blend(a, b, 1)[3].x - b[3].x) < 1e-6)
	local p, wobble = Logic.pop(1)
	assert(p == 1 and wobble == 0)
	p, wobble = Logic.pop(0)
	assert(p == 0 and wobble == 0)
end)

print(`{passed} tests passed`)
