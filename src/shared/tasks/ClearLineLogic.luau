--!strict
--[[
Rules and texts of Clear the Line: turn knobs until the own wave lies on the wave of the caller. Pure, no Roblox.
All knobs go from 0 to 1. A voice is heard word by word while the knobs fit, or quickly after a good lock.
]]
export type Rand = () -> number -- 0 <= x < 1
export type Knob = "pitch" | "strength" | "echo"
export type Knobs = { [string]: number }
export type Voice = {
	words: { string },
	goal: Knobs,
	drift: { knob: string, wide: number, seconds: number, phase: number }?,
	heard: number, -- words, with a fraction
	locked: boolean,
	done: boolean,
}
export type Call = { who: string, voices: { Voice }, knobs: { string } }
export type Level = { calls: number, knobs: { string }, voices: number, drift: boolean, dropouts: boolean }

local Logic = {}

Logic.levels = {
	{ calls = 4, knobs = { "pitch", "strength" }, voices = 1, drift = false, dropouts = false },
	{ calls = 5, knobs = { "pitch", "strength" }, voices = 1, drift = true, dropouts = false },
	{ calls = 3, knobs = { "pitch", "strength", "echo" }, voices = 2, drift = false, dropouts = true },
} :: { Level }
Logic.knobs = { "pitch", "strength", "echo" }

local NEAR: Knobs = { pitch = 0.04, strength = 0.07, echo = 0.09 } -- how exact it has to be
local FAR = 0.38 -- from here on there is only noise
local GLOVES = 1.5
local SPEED, FAST = 3.7, 13 -- words per second
local DROP_EVERY, DROP_LONG = 4.2, 0.75

-- who calls, and what is said once the line is clear
Logic.lines = {
	{ "Man with a printer", "My printer prints only when I say please." },
	{ "Woman with a printer", "The printer has feelings. I hurt them on Monday." },
	{ "Somebody in the dark", "The screen is black. Oh. It was off. Bye." },
	{ "Cat owner", "The cat is on the keyboard and she will not negotiate." },
	{ "Upside down caller", "Can you hear me? I hold the headset upside down." },
	{ "Very calm person", "It works again. I only wanted to say it works." },
	{ "Man with a mouse", "The mouse is empty. Where do I fill it up?" },
	{ "Password poet", "My password is wrong, but it is right in my heart." },
	{ "Fan of coffee", "There is coffee in the keyboard. It is faster now." },
	{ "Careful colleague", "I did not press anything. I pressed it only twice." },
	{ "Cable detective", "I found a cable. It goes into the wall and back out." },
	{ "Early bird", "I call early, in case something breaks later." },
	{ "Monday person", "Is the internet closed on Mondays?" },
	{ "Loud typist", "My keyboard is too loud. My colleagues sent me a card." },
	{ "Window expert", "You said open a window. Now it is cold here." },
	{ "Friend of buttons", "Which one is the Any key? I have only the others." },
	{ "Man in a meeting", "They say I am on mute. Since Tuesday." },
	{ "Restart believer", "I turned it off and on. Now I am relaxed too." },
	{ "Plant owner", "Can I water the server? It looks dry." },
	{ "Honest caller", "It is my fault. Please say it is the network." },
	{ "Second screen", "My second screen is jealous of the first one." },
	{ "Person with a robot", "The vacuum robot unplugged me. It did it on purpose." },
	{ "Lost in menus", "I am in the settings and I cannot find the way out." },
	{ "Number seven", "The seven key is stuck. My age is 4 now. I like it." },
	{ "Lunch caller", "Is the canteen also first level support? The soup is slow." },
	{ "Headset hero", "I hear two of you. One is nicer." },
	{ "Paper lover", "I printed the email so I can delete it." },
	{ "Updater", "My computer updates since breakfast. I had two breakfasts." },
	{ "Sticky note fan", "My password was on a note. The note is on holiday." },
	{ "Chair pilot", "My chair goes down when I send an email." },
	{ "Night shift", "The coffee machine asks for an update. We are scared." },
	{ "Somebody with a duck", "I explained it to my rubber duck. Now it works. Danke." },
	{ "Icon collector", "I have so many icons that I lost the desk." },
	{ "Speaker phone", "I am on speaker. Say hello to the whole office." },
	{ "Clock watcher", "The clock on my screen is right. I do not trust it." },
	{ "Brave caller", "I opened the ticket. How do I close it from inside?" },
} :: { { string } }
-- level 3: two voices on one line
Logic.pairs = {
	{ "Caller and parrot", "My computer says error all day.", "Error! Error! Krah!" },
	{ "Home office", "I am in a very important meeting.", "Papa, the pudding is on the laptop." },
	{ "Caller and a radio", "The screen flickers when I sing.", "And now the weather: cloudy with updates." },
	{ "Two colleagues", "I did not touch the plug.", "He touched the plug." },
	{ "Caller and cat", "There is a strange noise on the line.", "Mrrrau. Purr. Mrrrau." },
	{ "Husband and wife", "The internet is broken.", "He is holding the microwave remote." },
	{
		"Caller and robot voice",
		"I would like to talk to a person.",
		"For persons, please press the hash key.",
	},
	{ "Open office", "It is very quiet here, why?", "CAKE IN THE KITCHEN!" },
	{ "Two on one line", "Hello? Who is this?", "Hello? You called me!" },
	{ "Caller and navigation", "I have a small network problem.", "In two hundred meters, turn around." },
	{ "Trainer and trainee", "We never restart without a plan.", "I restarted it. What is the plan?" },
	{ "Caller and grandma", "She only wants to see photos.", "I am the administrator now, dear." },
	{ "Yoga at noon", "My laptop does not breathe.", "And slowly breathe out. And close the lid." },
	{ "Caller and echo", "Is there an echo on the line?", "Line. Line. Line. Sorry, that was me." },
} :: { { string } }

local function pick(rand: Rand, count: number): number
	return math.min(math.floor(rand() * count) + 1, count)
end

-- The place of a voice now; a drifting one moves slowly around its goal.
function Logic.goal(voice: Voice, time: number): Knobs
	local drift = voice.drift
	if not drift or voice.locked then
		return voice.goal
	end
	local now = table.clone(voice.goal)
	now[drift.knob] += drift.wide * math.sin(time / drift.seconds * math.pi * 2 + drift.phase)
	return now
end
function Logic.near(knob: string, gloves: boolean): number
	return NEAR[knob] * (if gloves then GLOVES else 1)
end
function Logic.fits(goal: Knobs, own: Knobs, knobs: { string }, gloves: boolean): boolean
	for _, knob in knobs do
		if math.abs(goal[knob] - own[knob]) > Logic.near(knob, gloves) then
			return false
		end
	end
	return true
end
-- 0 = only noise, 1 = on the spot. The worst knob counts most.
function Logic.quality(goal: Knobs, own: Knobs, knobs: { string }): number
	local worst, sum = 1, 0
	for _, knob in knobs do
		local off = math.max(math.abs(goal[knob] - own[knob]) - NEAR[knob], 0)
		local q = 1 - math.clamp(off / FAR, 0, 1)
		worst = math.min(worst, q)
		sum += q
	end
	return worst * 0.65 + sum / #knobs * 0.35
end
function Logic.dropout(level: number, time: number): boolean
	return Logic.levels[level].dropouts and time % DROP_EVERY > DROP_EVERY - DROP_LONG
end

-- Height of a wave, -1..1. x = -1..1 over the screen, 0 is the middle.
function Logic.wave(knobs: Knobs, x: number, time: number): number
	local turns = 1.4 + knobs.pitch * 3.6 -- waves on the screen
	local at = x * turns * math.pi + time * 5
	local echo = knobs.echo
	local shape = (math.sin(at) + echo * 0.75 * math.sin(at * 2 + 0.9)) / (1 + echo * 0.45)
	return shape * (0.2 + 0.8 * knobs.strength)
end

local function split(text: string): { string }
	return string.split(text, " ")
end
-- far enough from the last place, so that there is something to turn
local function place(rand: Rand, last: number, least: number): number
	local from, to = 0.1, 0.9
	while true do
		local at = from + rand() * (to - from)
		if math.abs(at - last) >= least then
			return at
		end
	end
end
function Logic.start(): Knobs
	return { pitch = 0.5, strength = 0.5, echo = 0 }
end
function Logic.deal(level: number, rand: Rand): { Call }
	local info = Logic.levels[level]
	local source = if info.voices == 2 then Logic.pairs else Logic.lines
	local used: { [number]: boolean } = {}
	local calls = {}
	local last = Logic.start()
	for n = 1, info.calls do
		local index = pick(rand, #source)
		while used[index] do
			index = pick(rand, #source)
		end
		used[index] = true
		local text = source[index]
		-- the very first call needs only one knob
		local knobs = if level == 1 and n == 1 then { "pitch" } else info.knobs
		local voices = {}
		for v = 1, info.voices do
			local goal = table.clone(last)
			for _, knob in knobs do
				goal[knob] = place(rand, last[knob], if knob == "echo" then 0.3 else 0.24)
			end
			local drift = nil
			if info.drift then
				local knob = info.knobs[(n + (if rand() < 0.5 then 1 else 0)) % #info.knobs + 1]
				goal[knob] = math.clamp(goal[knob], 0.2, 0.8)
				drift = { knob = knob, wide = 0.1, seconds = 11 + rand() * 3, phase = rand() * math.pi * 2 }
			end
			last = goal
			voices[v] = {
				words = split(text[v + 1]),
				goal = goal,
				drift = drift,
				heard = 0,
				locked = false,
				done = false,
			}
		end
		calls[n] = { who = text[1], voices = voices, knobs = knobs }
	end
	return calls
end

-- The voice that the player is closest to.
function Logic.nearest(call: Call, own: Knobs, time: number): number
	local best, found = -1, 0
	for i, voice in call.voices do
		if not voice.done then
			local q = Logic.quality(Logic.goal(voice, time), own, call.knobs)
			if q > best then
				best, found = q, i
			end
		end
	end
	return found
end
-- Listens for a moment. Returns true when a new word was heard.
function Logic.listen(voice: Voice, fits: boolean, delta: number): boolean
	if voice.done or not (fits or voice.locked) then
		return false
	end
	local before = math.floor(voice.heard)
	voice.heard = math.min(voice.heard + delta * (if voice.locked then FAST else SPEED), #voice.words)
	voice.done = voice.heard >= #voice.words
	return math.floor(voice.heard) > before
end
-- The Lock key. false = nobody is there, the caller is gone and has to begin again.
function Logic.lock(voice: Voice, fits: boolean): boolean
	if fits then
		voice.locked = true
		return true
	end
	voice.heard = 0
	return false
end
function Logic.solved(call: Call): boolean
	for _, voice in call.voices do
		if not voice.done then
			return false
		end
	end
	return true
end
-- What the display shows: heard words are clear, the rest is noise with a letter here and there.
local NOISE = { "~", "#", "/", "=", "%", "-", "*", ":" }
function Logic.display(voice: Voice, quality: number, rand: Rand): string
	local list = {}
	for i, word in voice.words do
		if i <= math.floor(voice.heard) then
			list[i] = word
		else
			local text = ""
			for k = 1, #word do
				text ..= if rand() < quality * quality * 0.45
					then string.sub(word, k, k)
					else NOISE[pick(rand, #NOISE)]
			end
			list[i] = text
		end
	end
	return table.concat(list, " ")
end

return Logic
