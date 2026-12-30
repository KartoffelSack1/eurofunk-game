--!strict
-- Every sound of the game as plain data. Pure module: no Roblox services in here.
-- To use your own audio, paste Creator Store ids into `custom`, `ambience` or `music` (see docs/SOUND.md).

export type File = { path: string, confirmed: boolean }
export type Layer = {
	file: string, -- name in SoundMap.files
	speed: number, -- PlaybackSpeed, also changes the pitch
	volume: number,
	delay: number, -- seconds after the first layer
	length: number, -- cut off after this many seconds
}
export type Slot = { id: string, volume: number }

local SoundMap = {}

SoundMap.MAX_LAYERS = 3
SoundMap.MAX_PLAYING = 16
SoundMap.MAX_COMBO = 8

-- confirmed = listed in the file manifest of client 0.751.0.7511605:
-- https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/rbxManifest.txt
-- Not confirmed = known from memory only and NOT in that manifest, so probably removed. Never used by a key.
local function shipped(name: string): File
	return { path = "rbxasset://sounds/" .. name, confirmed = true }
end
local function fromMemory(name: string): File
	return { path = "rbxasset://sounds/" .. name, confirmed = false }
end

SoundMap.files = {
	falling = shipped("action_falling.ogg"),
	footsteps = shipped("action_footsteps_plastic.mp3"),
	getUp = shipped("action_get_up.mp3"),
	jump = shipped("action_jump.mp3"),
	land = shipped("action_jump_land.mp3"),
	swim = shipped("action_swim.mp3"),
	explosion = shipped("impact_explosion_03.mp3"),
	water = shipped("impact_water.mp3"),
	oof = shipped("oof.ogg"),
	ouch = shipped("ouch.ogg"),
	pop = shipped("volume_slider.ogg"),
	oldPing = fromMemory("electronicpingshort.wav"),
	oldButton = fromMemory("button.wav"),
	oldClick = fromMemory("clickfast.wav"),
	oldSnap = fromMemory("snap.mp3"),
	oldBass = fromMemory("bass.wav"),
} :: { [string]: File }

function SoundMap.semitones(count: number): number
	return 2 ^ (count / 12)
end

-- A short note made from the volume slider pop; `note` is in semitones.
local function pop(note: number, volume: number, delay: number): Layer
	return { file = "pop", speed = SoundMap.semitones(note), volume = volume, delay = delay, length = 1 }
end
local function layer(file: string, speed: number, volume: number, delay: number, length: number): Layer
	return { file = file, speed = speed, volume = volume, delay = delay, length = length }
end

SoundMap.keys = {
	click = { pop(5, 0.35, 0) },
	step = { layer("footsteps", 1, 0.2, 0, 0.18) },
	door = { layer("getUp", 0.7, 0.35, 0, 0.8), layer("land", 0.65, 0.3, 0.25, 0.8) },
	locked = { layer("land", 1.5, 0.35, 0, 0.3), layer("land", 1.3, 0.35, 0.12, 0.3) },
	correct = { pop(0, 0.5, 0), pop(7, 0.35, 0.07) },
	wrong = { pop(-7, 0.45, 0), pop(-10, 0.45, 0.13) },
	done = { pop(0, 0.5, 0), pop(4, 0.5, 0.1), pop(7, 0.55, 0.2) },
	coin = { pop(12, 0.4, 0), pop(17, 0.4, 0.07) },
	upgrade = { layer("jump", 1.3, 0.25, 0, 0.6), pop(5, 0.45, 0.08), pop(12, 0.45, 0.18) },
	promotion = { pop(0, 0.55, 0), pop(7, 0.55, 0.15), pop(12, 0.65, 0.3) },
	phone = { pop(4, 0.4, 0), pop(0, 0.4, 0.2) }, -- soft two notes, never an alarm
	plug = { layer("land", 1.9, 0.4, 0, 0.3), pop(9, 0.3, 0.06) },
	van = { layer("falling", 0.45, 0.35, 0, 1.8), layer("land", 0.5, 0.35, 0.05, 0.8) },
	meow = { layer("ouch", 1.9, 0.3, 0, 0.8) },
	beep = { pop(16, 0.35, 0), pop(21, 0.35, 0.09) }, -- the reader likes you
	buzz = { pop(-14, 0.4, 0), pop(-15, 0.4, 0.09), pop(-14, 0.35, 0.18) }, -- soft no, not an alarm
	clock = { pop(16, 0.4, 0), layer("land", 1.7, 0.35, 0.12, 0.4), pop(9, 0.35, 0.3) }, -- beep, stamp, ding
	stamp = { layer("land", 0.8, 0.5, 0, 0.5), layer("footsteps", 0.7, 0.3, 0.02, 0.2) }, -- rubber on paper
	fly = { layer("falling", 1.5, 0.16, 0, 0.9), pop(9, 0.25, 0), pop(14, 0.25, 0.4) }, -- an arc over the globe
	rocket = { layer("falling", 0.7, 0.3, 0, 1.6), layer("explosion", 1.7, 0.12, 0.4, 0.9) }, -- fireworks, far away
	warm = { pop(-12, 0.4, 0), pop(-5, 0.35, 0.25), pop(0, 0.35, 0.5) }, -- slow and low, the handover
	bite = { layer("footsteps", 1.7, 0.4, 0, 0.12), layer("land", 2.2, 0.25, 0.03, 0.2) }, -- crunch
	jingle = { pop(16, 0.1, 0), pop(21, 0.08, 0.12), pop(24, 0.06, 0.24) }, -- a lost thing is near, very quiet
	liftsong = { pop(7, 0.25, 0), pop(11, 0.25, 0.25), pop(14, 0.25, 0.5) }, -- lift song no. 1
	swoosh = { layer("falling", 1.9, 0.22, 0, 0.35) }, -- something flies past, no landing
	paper = { layer("footsteps", 2.3, 0.22, 0, 0.12), layer("footsteps", 2.7, 0.16, 0.07, 0.1) }, -- a sheet moves
	shred = {
		layer("footsteps", 2, 0.4, 0, 0.2),
		layer("footsteps", 1.8, 0.4, 0.12, 0.2),
		layer("falling", 2.4, 0.2, 0, 0.6),
	},
	cheer = { pop(3, 0.45, 0), pop(8, 0.45, 0.06), pop(14, 0.45, 0.14) },
} :: { [string]: { Layer } }

-- Sounds that go on while something happens. The screen fires `Hum` with the key again and again
-- (every frame); the hum ends by itself HUM_HOLD seconds after the last time.
SoundMap.HUM_HOLD = 0.2
SoundMap.hums = {
	laser = { every = 0.09, layer = pop(-19, 0.12, 0) },
	purr = { every = 0.07, layer = layer("footsteps", 0.55, 0.12, 0, 0.07) },
} :: { [string]: { every: number, layer: Layer } }

-- Quiet music made from the pop, so there is music without any audio file. A tune is four chords; every bar
-- has a bass note and a few random notes of the chord. Used while the music slot of a place is empty.
export type Tune = { beat: number, chords: { { number } }, share: number }
SoundMap.BAR = 8 -- notes in a bar
SoundMap.tunes = {
	Office = {
		beat = 0.34,
		chords = { { 0, 4, 7 }, { -3, 0, 4 }, { -7, -3, 0 }, { -5, -1, 2 } },
		share = 0.4,
	},
	Cafe = { beat = 0.27, chords = { { 0, 4, 9 }, { 2, 5, 9 }, { -5, 2, 5 }, { 0, 4, 7 } }, share = 0.5 },
	Workshop = {
		beat = 0.3,
		chords = { { -3, 0, 4 }, { -3, 0, 7 }, { -5, -1, 2 }, { -7, -3, 0 } },
		share = 0.45,
	},
	Musterstadt = {
		beat = 0.24,
		chords = { { 0, 4, 7 }, { -5, 2, 7 }, { -3, 4, 7 }, { -7, 0, 5 } },
		share = 0.5,
	},
} :: { [string]: Tune }
SoundMap.tuneOf =
	{ EF2Ground = "Workshop", EF2First = "Workshop", EF8Top = "Cafe", Musterstadt = "Musterstadt" }

-- The notes at one step (0, 1, 2, ...) of the tune of a place. `random` gives 0..1. Every fourth line is only bass.
function SoundMap.tuneNotes(place: string, step: number, random: () -> number): ({ Layer }, number)
	local tune = SoundMap.tunes[(SoundMap.tuneOf :: any)[place] or "Office"]
	local bar, at = step // SoundMap.BAR, step % SoundMap.BAR
	local chord = tune.chords[bar % #tune.chords + 1]
	local notes = {}
	if at == 0 then
		table.insert(notes, pop(chord[1] - 12, 0.3, 0))
	elseif at == 4 then
		table.insert(notes, pop(chord[3] - 12, 0.18, 0))
	end
	local pause = bar % 16 >= 12
	if not pause and random() < (if at % 2 == 0 then tune.share else tune.share * 0.4) then
		local note = chord[math.min(math.floor(random() * #chord) + 1, #chord)]
		table.insert(notes, pop(note + (if random() < 0.25 then 12 else 0), 0.16, 0))
	end
	return notes, tune.beat
end

-- ===== PASTE CREATOR STORE IDS BELOW, for example click = "rbxassetid://<number>" =====

-- Optional: your own sound instead of the built-in mix for a key, e.g. meow, phone, cheer.
SoundMap.custom = {} :: { [string]: string }

-- Background noise per area. Silent while id is "".
SoundMap.ambience = {
	Lobby = { id = "", volume = 0.25 },
	Office = { id = "", volume = 0.25 },
	Kitchen = { id = "", volume = 0.25 },
	Garage = { id = "", volume = 0.25 },
	ControlRoom = { id = "", volume = 0.25 },
	Outside = { id = "", volume = 0.25 },
} :: { [string]: Slot }

-- Background music per place. Silent while id is "".
SoundMap.music = {
	EF1 = { id = "", volume = 0.3 },
	Musterstadt = { id = "", volume = 0.3 },
} :: { [string]: Slot }

-- ===== END OF THE PART TO EDIT =====

-- "123" and "rbxassetid://123" both work. Anything else counts as empty.
function SoundMap.assetId(text: string?): string?
	if type(text) ~= "string" then
		return nil
	end
	local digits = string.match(text, "^%s*(%d+)%s*$") or string.match(text, "^%s*rbxassetid://(%d+)%s*$")
	if not digits or tonumber(digits) == 0 then
		return nil
	end
	return "rbxassetid://" .. digits
end

-- Streak after playing `key`: `correct` adds one, `wrong` resets, everything else keeps it.
function SoundMap.nextStreak(streak: number, key: string): number
	if key == "correct" then
		return math.min(streak + 1, SoundMap.MAX_COMBO + 1)
	elseif key == "wrong" then
		return 0
	end
	return streak
end

-- Speed factor for `correct`: the first one is the normal note, then one semitone up each, at most 8.
function SoundMap.comboSpeed(streak: number): number
	return SoundMap.semitones(math.clamp(streak - 1, 0, SoundMap.MAX_COMBO))
end

-- Settings from the server can be missing or wrong; the result is always 0..1.
function SoundMap.safeVolume(value: any, fallback: number): number
	if type(value) ~= "number" or value ~= value then
		return fallback
	end
	return math.clamp(value, 0, 1)
end

return SoundMap
