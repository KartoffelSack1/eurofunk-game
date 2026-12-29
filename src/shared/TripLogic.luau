--!strict
-- Pure helpers for the trip screens (Cutscene, BuildDesk, Devices, TestCall). No Roblox services.
local Steps = require("./Steps")
local Types = require("./Types")

type Random = () -> number -- 0 <= n < 1
export type Mechanic = "Hold" | "Slide" | "Rhythm"
export type Rect = { x: number, y: number, w: number, h: number }
export type CallStage = "Ringing" | "Place" | "Unit" | "Sent"

-- What every trip screen gets from Trip.luau. It ends by itself on death, teleport or an error.
export type Session = {
	root: Frame, -- full free area, destroyed at the end
	alive: () -> boolean,
	close: () -> (),
	add: (cleanup: () -> ()) -> (),
	guard: (fn: (...any) -> ()) -> (...any) -> (), -- an error inside closes the screen
	after: (seconds: number, fn: () -> ()) -> (),
	frame: (fn: (dt: number) -> ()) -> (),
	layout: (fn: (width: number, height: number) -> ()) -> (),
	state: (fn: (state: Types.State, effects: { Types.Effect }) -> ()) -> (),
	focus: (view: CFrame) -> (),
}

local TripLogic = {}

function TripLogic.shuffled<T>(list: { T }, random: Random): { T }
	local copy = table.clone(list)
	for i = #copy, 2, -1 do
		local j = math.min(math.floor(random() * i) + 1, i)
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

-- Desk ---------------------------------------------------------------------------------------

function TripLogic.nextPart(parts: { [string]: boolean }): Types.PartId?
	for _, part in Steps.partOrder do
		if not parts[part] then
			return part
		end
	end
	return nil
end

TripLogic.mechanics = {
	Frame = "Hold",
	RackBody = "Slide",
	Backbone = "Hold",
	Top = "Slide",
	Touchscreen = "Hold",
	Monitors = "Rhythm",
	LightBar = "Rhythm",
} :: { [Types.PartId]: Mechanic }

-- Hold: four bolts, one after the other. Letting go only loses the turn of the current bolt slowly.
TripLogic.BOLTS = 4
TripLogic.BOLT_SECONDS = 0.85
function TripLogic.hold(progress: number, holding: boolean, dt: number): number
	if progress >= TripLogic.BOLTS then
		return TripLogic.BOLTS
	end
	if holding then
		return math.min(progress + dt / TripLogic.BOLT_SECONDS, TripLogic.BOLTS)
	end
	return math.max(progress - dt * 0.3, math.floor(progress))
end

-- Slide: the heavy part follows the finger, but not faster than it can. 0..1, done at 1.
TripLogic.SLIDE_SPEED = 0.33
function TripLogic.slide(position: number, target: number, dt: number): number
	local step = TripLogic.SLIDE_SPEED * dt
	local goal = math.clamp(target, 0, 1)
	local moved = position + math.clamp(goal - position, -step, step)
	return if moved >= 0.97 then 1 else math.max(moved, 0)
end

-- Rhythm: a ring closes once per beat. A tap counts near the end of the beat or just after it.
TripLogic.HITS = 4
TripLogic.BEAT_SECONDS = 1
function TripLogic.beat(elapsed: number): (number, number) -- number of the beat, phase 0..1
	local beats = elapsed / TripLogic.BEAT_SECONDS
	return math.floor(beats), beats % 1
end
-- The beat a tap belongs to, or nil when it was too early. `relaxed` = reduced motion.
function TripLogic.tap(elapsed: number, relaxed: boolean): number?
	local index, phase = TripLogic.beat(elapsed)
	if relaxed or phase >= 0.72 then
		return index
	end
	return if phase <= 0.16 and index > 0 then index - 1 else nil
end

-- Hit tests ----------------------------------------------------------------------------------

-- Nearest rectangle around a point, `slack` = how far outside still counts.
function TripLogic.hit(rects: { [string]: Rect }, x: number, y: number, slack: number): string?
	local best: string? = nil
	local bestDistance = slack
	for id, rect in rects do
		local dx = math.max(rect.x - x, 0, x - (rect.x + rect.w))
		local dy = math.max(rect.y - y, 0, y - (rect.y + rect.h))
		local distance = math.sqrt(dx * dx + dy * dy)
		if distance < bestDistance or (distance == bestDistance and best == nil) then
			best, bestDistance = id, distance
		end
	end
	return best
end

-- Call ---------------------------------------------------------------------------------------

function TripLogic.callStage(trip: Types.Trip): CallStage
	if trip.dispatched then
		return "Sent"
	elseif trip.located then
		return "Unit"
	end
	return if trip.answered then "Place" else "Ringing"
end

-- Which side of a wall panel looks at a point given in the panel's own space (Enum.NormalId name).
function TripLogic.screenFace(sx: number, sy: number, sz: number, x: number, y: number, z: number): string
	if sy < sx and sy < sz then
		return if y >= 0 then "Top" else "Bottom"
	elseif sx < sz then
		return if x >= 0 then "Right" else "Left"
	end
	return if z > 0 then "Back" else "Front"
end

-- The rescue on the video wall ---------------------------------------------------------------

export type Rescue = {
	truck: number, -- 0 = off screen, 1 = under the tree
	ladder: number, -- 0..1 raised
	climb: number, -- 0 = helper on the ground, 1 = at the cat
	cat: number, -- 0 = in the tree, 1 = with Trudi
	cheer: boolean,
}
TripLogic.RESCUE_SECONDS = 9

local function part(t: number, from: number, to: number): number
	local p = math.clamp((t - from) / (to - from), 0, 1)
	return p * p * (3 - 2 * p)
end

function TripLogic.rescue(t: number): Rescue
	return {
		truck = part(t, 0.2, 2.2),
		ladder = part(t, 2.3, 3.6),
		climb = part(t, 3.6, 4.6) - part(t, 4.9, 6),
		cat = part(t, 4.9, 6),
		cheer = t >= 6,
	}
end

-- Cutscene -----------------------------------------------------------------------------------

export type Ride = {
	progress: number, -- 0..1 along the drawn road
	caption: number, -- index of the line to show
}
TripLogic.RIDE_SECONDS = { out = 8, home = 4 } :: { [string]: number }

-- With reduced motion the road jumps from picture to picture and does not scroll.
function TripLogic.ride(t: number, seconds: number, captions: number, reduced: boolean): Ride
	local p = math.clamp(t / seconds, 0, 1)
	local caption = math.min(math.floor(p * captions) + 1, captions)
	if reduced then
		return { progress = (caption - 0.5) / captions, caption = caption }
	end
	return { progress = p, caption = caption }
end

return TripLogic
