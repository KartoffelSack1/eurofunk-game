--!strict
-- Run: lune run tests/trip.luau
local Game = require("../src/shared/Game")
local Steps = require("../src/shared/Steps")
local Text = require("../src/shared/Text")
local Logic = require("../src/shared/TripLogic")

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

test("shuffled keeps every card and leaves the list alone", function()
	for seed = 1, 50 do
		local cards = Logic.shuffled(Steps.partOrder, seeded(seed))
		assert(#cards == 7 and Steps.partOrder[1] == "Frame")
		for _, id in Steps.partOrder do
			assert(table.find(cards, id), id)
		end
	end
	assert(#Logic.shuffled({}, seeded(1)) == 0)
	assert(#Logic.shuffled({ 1, 2, 3 }, function()
		return 1
	end) == 3)
end)

test("every part has a hint and one of three mechanics", function()
	local kinds: { [string]: boolean } = {}
	local count = 0
	for _, id in Steps.partOrder do
		assert(Text.partHints[id], id)
		local kind = Logic.mechanics[id]
		assert(kind, id)
		if not kinds[kind] then
			kinds[kind] = true
			count += 1
		end
	end
	assert(count == 3)
end)

test("each mechanic takes 3 to 6 seconds when played well", function()
	local dt = 1 / 60
	local time, value = 0, 0
	while value < Logic.BOLTS do
		value = Logic.hold(value, true, dt)
		time += dt
	end
	assert(time >= 3 and time <= 6, `hold {time}`)
	time, value = 0, 0
	while value < 1 do
		value = Logic.slide(value, 1, dt)
		time += dt
	end
	assert(time >= 2.9 and time <= 6, `slide {time}`)
	time = Logic.HITS * Logic.BEAT_SECONDS
	assert(time >= 3 and time <= 6)
end)

test("letting go never loses a finished bolt", function()
	assert(Logic.hold(2.4, false, 100) == 2)
	assert(Logic.hold(2, false, 1) == 2)
	assert(Logic.hold(4, false, 1) == 4)
	assert(Logic.hold(3.9, true, 100) == 4)
end)

test("slide follows the finger both ways and stays on the rail", function()
	assert(Logic.slide(0.5, 0, 0.1) < 0.5)
	assert(Logic.slide(0, -5, 1) == 0)
	assert(Logic.slide(0.9, 9, 10) == 1)
	assert(Logic.slide(0.5, 0.5, 1) == 0.5)
end)

test("a tap counts near the beat and never before the first one", function()
	assert(Logic.tap(0.05, false) == nil)
	assert(Logic.tap(0.4, false) == nil)
	assert(Logic.tap(0.9, false) == 0)
	assert(Logic.tap(1.1, false) == 0)
	assert(Logic.tap(1.5, false) == nil)
	assert(Logic.tap(0.4, true) == 0)
end)

test("hit finds the nearest port and respects the slack", function()
	local rects = { A = { x = 0, y = 0, w = 10, h = 10 }, B = { x = 30, y = 0, w = 10, h = 10 } }
	assert(Logic.hit(rects, 5, 5, 8) == "A")
	assert(Logic.hit(rects, 25, 5, 8) == "B")
	assert(Logic.hit(rects, 100, 5, 8) == nil)
	assert(Logic.hit({}, 0, 0, 8) == nil)
end)

test("screenFace looks at the player", function()
	assert(Logic.screenFace(20, 10, 1, 0, 0, 5) == "Back")
	assert(Logic.screenFace(20, 10, 1, 0, 0, -5) == "Front")
	assert(Logic.screenFace(1, 10, 20, 5, 0, 0) == "Right")
	assert(Logic.screenFace(1, 10, 20, -5, 0, 0) == "Left")
	assert(Logic.screenFace(20, 1, 20, 0, 5, 0) == "Top")
end)

test("rescue ends with the cat down and everyone happy", function()
	local first, last = Logic.rescue(0), Logic.rescue(Logic.RESCUE_SECONDS)
	assert(first.truck == 0 and first.ladder == 0 and first.cat == 0 and not first.cheer)
	assert(last.truck == 1 and last.ladder == 1 and last.climb == 0 and last.cat == 1 and last.cheer)
	for step = 0, 90 do
		local now = Logic.rescue(step / 10)
		assert(now.climb >= 0 and now.climb <= 1)
		assert(now.cat == 0 or now.ladder == 1, "the cat waits for the ladder")
	end
end)

test("ride shows every line once, in order, and does not scroll with reduced motion", function()
	for _, reduced in { false, true } do
		local seen, positions = 0, {}
		for step = 0, 100 do
			local ride = Logic.ride(step / 100 * 8, 8, #Text.cutscene, reduced)
			assert(ride.caption == seen or ride.caption == seen + 1)
			seen = ride.caption
			assert(ride.progress >= 0 and ride.progress <= 1)
			positions[ride.progress] = true
		end
		assert(seen == #Text.cutscene)
		if reduced then
			local count = 0
			for _ in positions do
				count += 1
			end
			assert(count == seen)
		end
	end
	assert(Logic.ride(99, 8, 4, false).progress == 1)
end)

test("the real game rules can be played with these helpers, twice in a row", function()
	local state = Game.new()
	state.step = "LoadVan"
	state.chip, state.clockedIn = true, true
	local function act(action: any)
		local before = state
		state = Game.apply(state, action, 100)
		assert(state ~= before, action.type)
	end
	for _ = 1, 2 do
		act({ type = "AcceptTrip" })
		while true do
			local trip = assert(state.trip)
			local part = Logic.nextPart(trip.parts)
			if not part then
				break
			end
			act({ type = "PlacePart", part = part })
		end
		for _, cable in Steps.cables do
			assert(Steps.ofTrip(assert(state.trip)) == "WireRack")
			act({ type = "PatchCable", cable = cable, port = cable })
		end
		act({ type = "ConnectDevice", device = "Radio", port = "Coffee" })
		assert(assert(state.trip).mistakes == 1, "the coffee port is a mistake")
		act({ type = "ConnectDevice", device = "Radio", port = "Radio" })
		act({ type = "ConnectDevice", device = "Phone", port = "Phone" })
		assert(Logic.callStage(assert(state.trip)) == "Ringing")
		act({ type = "AnswerCall" })
		assert(Logic.callStage(assert(state.trip)) == "Place")
		act({ type = "LocateCall", place = "OldOak" })
		assert(Logic.callStage(assert(state.trip)) == "Unit")
		act({ type = "SendUnit", unit = "Fire" })
		assert(Logic.callStage(assert(state.trip)) == "Sent")
		act({ type = "ReturnHome" })
		if state.step == "ClockOut" then
			act({ type = "ClockOut" })
		end
		assert(state.step == "Done" and state.trip == nil and state.place == "EF1")
	end
end)

print(`{passed} tests passed`)
