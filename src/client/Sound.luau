--!strict
-- Plays the sounds from SoundMap. A missing or broken sound is only silent, it never stops the game.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local SoundMap = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SoundMap"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Store = require(script.Parent:WaitForChild("Store"))

local FADE_SECONDS = 1.5
local CUSTOM_LENGTH = 6 -- longest time a Creator Store effect may play
local DEFAULT_MUSIC = 0.5
local DEFAULT_SFX = 0.8

local Sound = {}

local started = false
local muted = false
local musicVolume = DEFAULT_MUSIC
local sfxVolume = DEFAULT_SFX
local streak = 0
local playing: { Sound } = {} -- oldest first

local function newGroup(name: string): SoundGroup
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Parent = SoundService
	return group
end

local sfxGroup = newGroup("Sfx")
local ambienceGroup = newGroup("Ambience")
local musicGroup = newGroup("Music")

local function applyVolumes()
	sfxGroup.Volume = if muted then 0 else sfxVolume
	ambienceGroup.Volume = if muted then 0 else sfxVolume
	musicGroup.Volume = if muted then 0 else musicVolume
end

local function newSound(id: string, group: SoundGroup): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.SoundGroup = group
	sound.Parent = group
	return sound
end

local function release(sound: Sound)
	local index = table.find(playing, sound)
	if index then
		table.remove(playing, index)
		sound:Destroy()
	end
end

local function playOne(id: string, speed: number, volume: number, length: number)
	if #playing >= SoundMap.MAX_PLAYING then
		release(playing[1])
	end
	local sound = newSound(id, sfxGroup)
	sound.PlaybackSpeed = speed
	sound.Volume = volume
	table.insert(playing, sound)
	sound.Ended:Once(function()
		release(sound)
	end)
	-- Also covers sounds that never load and so never fire Ended.
	task.delay(length, release, sound)
	sound:Play()
end

function Sound.play(key: string)
	local layers = SoundMap.keys[key]
	if not layers then
		return
	end
	streak = SoundMap.nextStreak(streak, key)
	if muted or sfxVolume <= 0 then
		return
	end
	local factor = if key == "correct" then SoundMap.comboSpeed(streak) else 1
	local custom = SoundMap.assetId(SoundMap.custom[key])
	if custom then
		playOne(custom, factor, 0.5, CUSTOM_LENGTH)
		return
	end
	for _, layer in layers do
		local file = SoundMap.files[layer.file]
		if layer.delay > 0 then
			task.delay(layer.delay, playOne, file.path, layer.speed * factor, layer.volume, layer.length)
		else
			playOne(file.path, layer.speed * factor, layer.volume, layer.length)
		end
	end
end

function Sound.setMuted(value: boolean)
	muted = value
	applyVolumes()
end

-- One looping sound that crossfades to the next one. An empty slot fades to silence.
local function newLoop(slots: { [string]: SoundMap.Slot }, group: SoundGroup): (string) -> ()
	local currentId: string? = nil
	local current: Sound? = nil
	return function(name: string)
		local slot = slots[name]
		local id = if slot then SoundMap.assetId(slot.id) else nil
		if id == currentId then
			return
		end
		currentId = id
		local info = TweenInfo.new(FADE_SECONDS)
		local old = current
		current = nil
		if old then
			TweenService:Create(old, info, { Volume = 0 }):Play()
			task.delay(FADE_SECONDS, old.Destroy, old)
		end
		if id then
			local sound = newSound(id, group)
			sound.Looped = true
			sound.Volume = 0
			sound:Play()
			TweenService:Create(sound, info, { Volume = slot.volume }):Play()
			current = sound
		end
	end
end

local setAmbience = newLoop(SoundMap.ambience, ambienceGroup)
local setMusic = newLoop(SoundMap.music, musicGroup)

local function preload()
	local ids: { [string]: boolean } = {}
	for key, layers in SoundMap.keys do
		local custom = SoundMap.assetId(SoundMap.custom[key])
		if custom then
			ids[custom] = true
			continue
		end
		for _, layer in layers do
			ids[SoundMap.files[layer.file].path] = true
		end
	end
	for id in ids do
		local sound = newSound(id, sfxGroup)
		pcall(function()
			ContentProvider:PreloadAsync({ sound })
		end)
		sound:Destroy()
	end
end

-- Hums live as long as somebody keeps asking for them, so a closed screen can never leave one behind.
local hums: { [string]: number } = {} -- key -> time of the last call
function Sound.hum(key: string)
	local hum = SoundMap.hums[key]
	if not hum then
		return
	end
	local running = hums[key] ~= nil
	hums[key] = os.clock()
	if running then
		return
	end
	task.spawn(function()
		while os.clock() - hums[key] < SoundMap.HUM_HOLD do
			if not muted and sfxVolume > 0 then
				local layer = hum.layer
				playOne(SoundMap.files[layer.file].path, layer.speed, layer.volume, layer.length)
			end
			task.wait(hum.every)
		end
		hums[key] = nil
	end)
end

-- The made-up music. Its notes do not count for MAX_PLAYING, so it never cuts off an effect.
local tunePlace: string? = nil
local function playTune()
	local random = Random.new()
	local step, place = 0, nil :: string?
	while true do
		local now = tunePlace
		if now ~= place then
			place, step = now, 0
		end
		if not now or muted or musicVolume <= 0 then
			task.wait(0.5)
			continue
		end
		local notes, beat = SoundMap.tuneNotes(now, step, function()
			return random:NextNumber()
		end)
		for _, note in notes do
			local sound = newSound(SoundMap.files[note.file].path, musicGroup)
			sound.PlaybackSpeed = note.speed
			sound.Volume = note.volume
			task.delay(note.length, sound.Destroy, sound)
			sound:Play()
		end
		step += 1
		task.wait(beat)
	end
end

local function onState(state: any)
	if type(state) ~= "table" then
		return
	end
	local settings = if type(state.settings) == "table" then state.settings else {}
	musicVolume = SoundMap.safeVolume(settings.music, DEFAULT_MUSIC)
	sfxVolume = SoundMap.safeVolume(settings.sfx, DEFAULT_SFX)
	applyVolumes()
	if type(state.place) == "string" then
		setMusic(state.place)
		local slot = SoundMap.music[state.place]
		tunePlace = if slot and SoundMap.assetId(slot.id) then nil else state.place
	end
end

function Sound.start()
	if started then
		return
	end
	started = true
	applyVolumes()
	Bus.on("Sound", Sound.play)
	Bus.on("Hum", Sound.hum)
	Bus.on("Ambience", setAmbience)
	Store.subscribe(onState)
	onState(Store.get())
	task.spawn(preload)
	task.spawn(playTune)
end

return Sound
