--!strict
-- Pure rules of the Desk Fit minigame. The client draws a Round and forwards input; it decides nothing.
-- Coordinates are board units (BOARD_WIDTH x BOARD_HEIGHT). A part's position is the tip of its plug.
-- `random` returns a number in [0, 1), like Random:NextNumber().
local DeskFitLogic = {}

export type Phase = "Plug" | "Voice" | "Done"
export type Shape = "SquareTop" | "Round5" | "Round3" | "SquareBottom" | "Round2"
export type Part = {
	id: string,
	shape: Shape,
	homeX: number,
	homeY: number,
	plugged: boolean,
}
export type Port = { id: string, shape: Shape, baseX: number, y: number }
export type Round = {
	level: number,
	random: () -> number,
	phase: Phase,
	timeLeft: number,
	elapsed: number,
	mistakes: number,
	timedOut: boolean,
	parts: { Part },
	ports: { Port },
	plateOffset: number,
	volume: number,
	zone: number, -- centre of the green zone, 0..1
	zoneTarget: number,
	talking: boolean,
	talkTime: number, -- clean seconds in this hold
	noisyTime: number,
	noisyCounted: boolean,
}
export type DropResult = "Plugged" | "Wrong" | "Missed"
export type Event = "TimeOver" | "Noisy" | "VoiceDone"

DeskFitLogic.BOARD_WIDTH = 1000
DeskFitLogic.BOARD_HEIGHT = 480
DeskFitLogic.ROUND_SECONDS = 45
DeskFitLogic.MIN_SECONDS = 4.2 -- the server refuses results that come before 4 s
DeskFitLogic.TALK_SECONDS = 2
DeskFitLogic.ZONE_HALF = 0.14
DeskFitLogic.ZONE_SPEED = 0.05 -- slow enough that a centred slider stays clean for a whole hold
DeskFitLogic.NOISY_GRACE = 0.35
DeskFitLogic.SNAP_MOUSE = 55
DeskFitLogic.SNAP_TOUCH = 90
DeskFitLogic.PLATE_SWING = 55
DeskFitLogic.PLATE_PERIOD = 9

local PORT_Y = 185
local TRAY_Y = 345
local ZONE_MIN = 0.2
local ZONE_MAX = 0.8

local SHAPES: { [string]: Shape } = {
	Handset = "SquareTop",
	Headset = "Round5",
	Microphone = "Round3",
	Speaker = "SquareBottom",
	FootSwitch = "Round2",
}
local LEVEL_PARTS: { { string } } = {
	{ "Handset", "Headset", "Microphone" },
	{ "Handset", "Headset", "Microphone", "Speaker", "FootSwitch" },
	{ "Handset", "Headset", "Microphone" },
}

local function shuffled(list: { string }, random: () -> number): { string }
	local result = table.clone(list)
	for i = #result, 2, -1 do
		local j = math.clamp(math.floor(random() * i) + 1, 1, i)
		result[i], result[j] = result[j], result[i]
	end
	return result
end

local function spread(index: number, count: number, spacing: number): number
	return DeskFitLogic.BOARD_WIDTH / 2 + (index - (count + 1) / 2) * spacing
end

local function pickZone(random: () -> number): number
	return ZONE_MIN + (ZONE_MAX - ZONE_MIN) * math.clamp(random(), 0, 1)
end

function DeskFitLogic.new(level: number, random: () -> number): Round
	level = if level == level then math.clamp(math.floor(level), 1, #LEVEL_PARTS) else 1
	local ids = LEVEL_PARTS[level]
	local tray = shuffled(ids, random)
	local plate = shuffled(ids, random)
	if table.concat(tray, ",") == table.concat(plate, ",") then
		-- Straight up from every part would need no looking at all.
		table.insert(plate, table.remove(plate, 1) :: string)
	end

	local traySpacing = if #ids > 3 then 190 else 250
	local portSpacing = if #ids > 3 then 130 else 190
	local parts: { Part } = {}
	local ports: { Port } = {}
	for i, id in tray do
		table.insert(parts, {
			id = id,
			shape = SHAPES[id],
			homeX = spread(i, #ids, traySpacing),
			homeY = TRAY_Y,
			plugged = false,
		})
	end
	for i, id in plate do
		table.insert(ports, { id = id, shape = SHAPES[id], baseX = spread(i, #ids, portSpacing), y = PORT_Y })
	end

	return {
		level = level,
		random = random,
		phase = "Plug",
		timeLeft = DeskFitLogic.ROUND_SECONDS,
		elapsed = 0,
		mistakes = 0,
		timedOut = false,
		parts = parts,
		ports = ports,
		plateOffset = 0,
		volume = 0,
		zone = pickZone(random),
		zoneTarget = pickZone(random),
		talking = false,
		talkTime = 0,
		noisyTime = 0,
		noisyCounted = false,
	}
end

function DeskFitLogic.part(round: Round, id: string): Part?
	for _, part in round.parts do
		if part.id == id then
			return part
		end
	end
	return nil
end

function DeskFitLogic.portPosition(round: Round, port: Port): (number, number)
	return port.baseX + round.plateOffset, port.y
end

-- The free port a plug at x, y would snap to. A port that is in use is never offered.
function DeskFitLogic.nearestPort(round: Round, x: number, y: number, touch: boolean): Port?
	local best: Port? = nil
	local bestDistance = if touch then DeskFitLogic.SNAP_TOUCH else DeskFitLogic.SNAP_MOUSE
	for _, port in round.ports do
		local owner = DeskFitLogic.part(round, port.id)
		if owner and not owner.plugged then
			local px, py = DeskFitLogic.portPosition(round, port)
			local distance = math.sqrt((px - x) ^ 2 + (py - y) ^ 2)
			if distance <= bestDistance then
				best = port
				bestDistance = distance
			end
		end
	end
	return best
end

function DeskFitLogic.pluggedCount(round: Round): number
	local count = 0
	for _, part in round.parts do
		if part.plugged then
			count += 1
		end
	end
	return count
end

function DeskFitLogic.drop(round: Round, id: string, x: number, y: number, touch: boolean): DropResult
	local part = DeskFitLogic.part(round, id)
	if round.phase ~= "Plug" or not part or part.plugged then
		return "Missed"
	end
	local port = DeskFitLogic.nearestPort(round, x, y, touch)
	if not port then
		return "Missed"
	end
	if port.id ~= id then
		round.mistakes += 1
		return "Wrong"
	end
	part.plugged = true
	if DeskFitLogic.pluggedCount(round) == #round.parts then
		round.phase = if round.level == 3 then "Voice" else "Done"
	end
	return "Plugged"
end

function DeskFitLogic.setVolume(round: Round, volume: number)
	if volume == volume then
		round.volume = math.clamp(volume, 0, 1)
	end
end

function DeskFitLogic.setTalking(round: Round, talking: boolean)
	talking = talking and round.phase == "Voice"
	if talking ~= round.talking then
		round.talking = talking
		round.talkTime = 0
		round.noisyTime = 0
		round.noisyCounted = false
	end
end

function DeskFitLogic.isClean(round: Round): boolean
	return math.abs(round.volume - round.zone) <= DeskFitLogic.ZONE_HALF
end

local function moveZone(round: Round, dt: number)
	local gap = round.zoneTarget - round.zone
	local reach = DeskFitLogic.ZONE_SPEED * dt
	if math.abs(gap) <= reach then
		round.zone = round.zoneTarget
		round.zoneTarget = pickZone(round.random)
	else
		round.zone += math.sign(gap) * reach
	end
end

-- One hold can cost at most one mistake; letting go early costs nothing.
local function talk(round: Round, dt: number): Event?
	if DeskFitLogic.isClean(round) then
		round.noisyTime = 0
		round.talkTime += dt
		if round.talkTime >= DeskFitLogic.TALK_SECONDS then
			round.talkTime = DeskFitLogic.TALK_SECONDS
			round.talking = false
			round.phase = "Done"
			return "VoiceDone"
		end
		return nil
	end
	round.talkTime = 0
	round.noisyTime += dt
	if round.noisyTime >= DeskFitLogic.NOISY_GRACE and not round.noisyCounted then
		round.noisyCounted = true
		round.mistakes += 1
		return "Noisy"
	end
	return nil
end

function DeskFitLogic.step(round: Round, dt: number): { Event }
	local events: { Event } = {}
	if round.phase == "Done" or not (dt > 0) then
		return events
	end
	dt = math.min(dt, round.timeLeft)
	round.elapsed += dt
	round.timeLeft -= dt

	if round.level == 2 then
		local angle = round.elapsed / DeskFitLogic.PLATE_PERIOD * 2 * math.pi
		round.plateOffset = DeskFitLogic.PLATE_SWING * math.sin(angle)
	end
	if round.phase == "Voice" then
		moveZone(round, dt)
		if round.talking then
			local event = talk(round, dt)
			if event then
				table.insert(events, event)
			end
		end
	end
	if round.phase ~= "Done" and round.timeLeft <= 0 then
		round.timedOut = true
		round.mistakes += 1
		round.talking = false
		round.phase = "Done"
		table.insert(events, "TimeOver" :: Event)
	end
	return events
end

return DeskFitLogic
