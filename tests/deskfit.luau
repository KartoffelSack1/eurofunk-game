--!strict
-- Run: lune run tests/deskfit.luau
local Logic = require("../src/shared/DeskFitLogic")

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
local function near(a: number, b: number)
	check(math.abs(a - b) < 1e-6, `expected {b}, got {a}`)
end

-- Small repeatable generator, so every run sees the same rounds.
local function seeded(seed: number): () -> number
	local value = seed
	return function()
		value = (value * 16807) % 2147483647
		return value / 2147483647
	end
end
local function portOf(round: Logic.Round, id: string): Logic.Port
	for _, port in round.ports do
		if port.id == id then
			return port
		end
	end
	error(`no port {id}`)
end
local function plug(round: Logic.Round, id: string): Logic.DropResult
	local x, y = Logic.portPosition(round, portOf(round, id))
	return Logic.drop(round, id, x, y, false)
end
local function plugAll(round: Logic.Round)
	for _, part in round.parts do
		check(plug(round, part.id) == "Plugged", part.id)
	end
end
local function voiceRound(seed: number): Logic.Round
	local round = Logic.new(3, seeded(seed))
	plugAll(round)
	check(round.phase == "Voice")
	return round
end

test("levels have 3, 5 and 3 parts, each with one matching port", function()
	for level, count in { 3, 5, 3 } do
		for seed = 1, 200 do
			local round = Logic.new(level, seeded(seed))
			check(#round.parts == count and #round.ports == count)
			local shapes = {}
			for _, part in round.parts do
				check(portOf(round, part.id).shape == part.shape)
				check(not shapes[part.shape], "shape used twice")
				shapes[part.shape] = true
			end
		end
	end
end)

test("layout stays on the board, never overlaps, never matches the tray order", function()
	for level = 1, 3 do
		for seed = 1, 200 do
			local round = Logic.new(level, seeded(seed))
			local same = true
			for i, part in round.parts do
				check(part.homeX >= 90 and part.homeX <= Logic.BOARD_WIDTH - 90)
				local port = round.ports[i]
				check(port.baseX - Logic.PLATE_SWING > 100 and port.baseX + Logic.PLATE_SWING < 900)
				same = same and port.id == part.id
				if i > 1 then
					check(part.homeX - round.parts[i - 1].homeX >= 180)
					check(port.baseX - round.ports[i - 1].baseX >= 130)
				end
			end
			check(not same, "ports in tray order")
		end
	end
end)

test("random edge values and bad levels are safe", function()
	for _, value in { 0, 0.999999999, 1 } do
		local round = Logic.new(2, function()
			return value
		end)
		check(#round.ports == 5)
	end
	check(Logic.new(0, seeded(1)).level == 1)
	check(Logic.new(99, seeded(1)).level == 3)
	check(Logic.new(0 / 0, seeded(1)).level == 1)
end)

test("right port plugs, wrong port counts once, open space is free", function()
	local round = Logic.new(1, seeded(4))
	local a, b = round.parts[1].id, round.parts[2].id
	local wrong = portOf(round, b)
	check(Logic.drop(round, a, wrong.baseX, wrong.y, false) == "Wrong")
	check(round.mistakes == 1 and not round.parts[1].plugged)
	check(Logic.drop(round, a, 10, 470, true) == "Missed")
	check(plug(round, a) == "Plugged")
	check(plug(round, a) == "Missed", "already plugged")
	check(Logic.drop(round, "Toaster", wrong.baseX, wrong.y, false) == "Missed")
	check(round.mistakes == 1 and round.phase == "Plug")
end)

test("touch snaps from further away and a used port is not offered", function()
	local round = Logic.new(1, seeded(5))
	local id = round.parts[1].id
	local port = portOf(round, id)
	local y = port.y + Logic.SNAP_MOUSE + 10
	check(Logic.nearestPort(round, port.baseX, y, false) == nil)
	check(Logic.nearestPort(round, port.baseX, y, true) == port)
	plug(round, id)
	check(Logic.nearestPort(round, port.baseX, port.y, true) == nil)
end)

test("levels 1 and 2 are done when all parts are in", function()
	for level = 1, 2 do
		local round = Logic.new(level, seeded(6))
		plugAll(round)
		check(round.phase == "Done" and round.mistakes == 0 and not round.timedOut)
		local left = round.timeLeft
		check(#Logic.step(round, 100) == 0 and round.timeLeft == left)
	end
end)

test("only the plate of level 2 moves, and ports move with it", function()
	for level = 1, 3 do
		local round = Logic.new(level, seeded(7))
		local reached = 0
		for _ = 1, 600 do
			Logic.step(round, 1 / 60)
			reached = math.max(reached, math.abs(round.plateOffset))
			check(math.abs(round.plateOffset) <= Logic.PLATE_SWING)
		end
		check(if level == 2 then reached > 50 else reached == 0)
		plugAll(round)
	end
end)

test("time over ends gently with one more mistake, once", function()
	local round = Logic.new(1, seeded(8))
	plug(round, round.parts[1].id)
	check(#Logic.step(round, 44) == 0)
	near(round.timeLeft, 1)
	local events = Logic.step(round, 5)
	check(#events == 1 and events[1] == "TimeOver")
	check(round.timedOut and round.phase == "Done" and round.mistakes == 1)
	check(round.timeLeft == 0 and Logic.pluggedCount(round) == 1)
	check(#Logic.step(round, 5) == 0 and round.mistakes == 1)
	check(plug(round, round.parts[2].id) == "Missed")
end)

test("bad time steps change nothing", function()
	local round = Logic.new(2, seeded(9))
	for _, dt in { 0, -1, 0 / 0 } do
		Logic.step(round, dt)
	end
	check(round.timeLeft == Logic.ROUND_SECONDS and round.elapsed == 0)
end)

test("zone stays inside the slider and its speed is limited", function()
	local round = voiceRound(10)
	local travelled = 0
	for _ = 1, 2600 do
		local before = round.zone
		Logic.step(round, 1 / 60)
		local moved = math.abs(round.zone - before)
		travelled += moved
		check(moved <= Logic.ZONE_SPEED / 60 + 1e-9)
		check(round.zone - Logic.ZONE_HALF > 0 and round.zone + Logic.ZONE_HALF < 1)
	end
	check(travelled > 0.5, "zone hardly moved")
end)

test("a centred slider always survives one hold, with no second finger", function()
	for seed = 1, 200 do
		local round = voiceRound(seed)
		Logic.setVolume(round, round.zone)
		Logic.setTalking(round, true)
		local done = false
		for _ = 1, 125 do
			for _, event in Logic.step(round, 1 / 60) do
				check(event == "VoiceDone")
				done = true
			end
		end
		check(done and round.phase == "Done" and round.mistakes == 0 and not round.talking)
	end
end)

test("a noisy hold costs one mistake, a short slip or early release none", function()
	local round = voiceRound(11)
	Logic.setVolume(round, round.zone)
	Logic.setTalking(round, true)
	Logic.step(round, 1)
	Logic.setTalking(round, false)
	Logic.setTalking(round, true)
	check(round.talkTime == 0 and round.mistakes == 0)
	Logic.setVolume(round, 0)
	Logic.step(round, 0.2)
	check(round.mistakes == 0)
	Logic.setVolume(round, round.zone)
	Logic.step(round, 0.1)
	Logic.setVolume(round, 0)
	local noisy = 0
	for _ = 1, 120 do
		noisy += #Logic.step(round, 1 / 60)
	end
	check(noisy == 1 and round.mistakes == 1 and round.phase == "Voice")
end)

test("talking needs the voice phase, and volume is limited", function()
	local round = Logic.new(3, seeded(12))
	Logic.setTalking(round, true)
	check(not round.talking)
	Logic.setVolume(round, 7)
	check(round.volume == 1)
	Logic.setVolume(round, 0 / 0)
	check(round.volume == 1)
end)

print(`{passed} tests passed`)
