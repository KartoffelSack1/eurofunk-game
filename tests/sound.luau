--!strict
local SoundMap = require("../src/shared/SoundMap")

local checks = 0
local function check(ok: boolean, message: string)
	assert(ok, message)
	checks += 1
end

local contract =
	"click step door locked correct wrong done coin upgrade promotion phone plug van meow cheer beep buzz clock stamp fly rocket warm bite jingle liftsong swoosh paper shred"
local count = 0
for key in string.gmatch(contract, "%a+") do
	count += 1
	check(SoundMap.keys[key] ~= nil, "missing key " .. key)
end
local mapped = 0
for key, layers in SoundMap.keys do
	mapped += 1
	check(#layers >= 1 and #layers <= SoundMap.MAX_LAYERS, key .. " layer count")
	check(layers[1].delay == 0, key .. " must start at once")
	local total = 0
	for _, layer in layers do
		local file = SoundMap.files[layer.file]
		check(file ~= nil and file.confirmed, key .. " uses an unconfirmed file")
		check(string.match(file.path, "^rbxasset://sounds/[%w_]+%.%a%w%w$") ~= nil, key .. " path")
		check(layer.volume > 0 and layer.volume <= 0.7, key .. " volume")
		check(layer.speed >= 0.4 and layer.speed <= 4, key .. " speed")
		check(layer.delay >= 0 and layer.delay <= 0.5, key .. " delay")
		check(layer.length > 0 and layer.length <= 2, key .. " length")
		total += layer.volume
	end
	check(total <= 1.8, key .. " too loud in total")
end
check(mapped == count, "keys that are not in the contract")
for key in SoundMap.custom do
	check(SoundMap.keys[key] ~= nil, "custom sound for unknown key " .. key)
end

for name, hum in SoundMap.hums do
	check(SoundMap.files[hum.layer.file].confirmed and hum.layer.volume <= 0.2, name .. " hum is quiet")
	check(hum.every >= 0.05 and hum.every < SoundMap.HUM_HOLD, name .. " hum has no holes")
end
for _, place in { "EF1", "EF2Ground", "EF8Top", "Musterstadt", "Nowhere" } do
	local total, bars = 0, 0
	for step = 0, 16 * SoundMap.BAR - 1 do
		local notes, beat = SoundMap.tuneNotes(place, step, math.random)
		check(#notes <= 2 and beat > 0.2 and beat < 0.5, place .. " tune is calm")
		for _, note in notes do
			total += 1
			check(note.speed >= 0.25 and note.speed <= 4 and note.volume <= 0.3, place .. " note")
		end
		bars += if step % SoundMap.BAR == 0 and #notes > 0 then 1 else 0
	end
	check(bars == 16 and total < 100, place .. " tune is not too busy")
end
for place, tune in SoundMap.tuneOf do
	check(SoundMap.tunes[tune] ~= nil, place .. " has an unknown tune")
end

local function checkSlots(slots: { [string]: SoundMap.Slot }, names: { string })
	for _, name in names do
		check(slots[name] ~= nil, "missing slot " .. name)
	end
	for name, slot in slots do
		check(slot.id == "" or SoundMap.assetId(slot.id) ~= nil, name .. " has a bad id")
		check(slot.volume > 0 and slot.volume <= 0.5, name .. " volume")
	end
end
checkSlots(SoundMap.ambience, { "Lobby", "Office", "Kitchen", "Garage", "ControlRoom", "Outside" })
checkSlots(SoundMap.music, { "EF1", "Musterstadt" })

local streak = 0
for step = 0, 12 do
	streak = SoundMap.nextStreak(streak, "correct")
	local expected = 2 ^ (math.min(step, 8) / 12)
	check(math.abs(SoundMap.comboSpeed(streak) - expected) < 1e-9, "combo step " .. step)
end
check(SoundMap.nextStreak(streak, "click") == streak, "click keeps the streak")
check(SoundMap.nextStreak(streak, "wrong") == 0, "wrong resets the streak")
check(SoundMap.comboSpeed(0) == 1, "no streak is the normal note")

check(SoundMap.assetId(" 12 ") == "rbxassetid://12", "plain number")
check(SoundMap.assetId("rbxassetid://12") == "rbxassetid://12", "full id")
for _, bad in { "", "0", "abc", "rbxassetid://", "http://x/12" } do
	check(SoundMap.assetId(bad) == nil, "bad id accepted: " .. bad)
end
check(SoundMap.assetId(nil) == nil, "nil id")

check(SoundMap.safeVolume(2, 0.5) == 1 and SoundMap.safeVolume(-1, 0.5) == 0, "volume clamp")
check(SoundMap.safeVolume(0 / 0, 0.5) == 0.5 and SoundMap.safeVolume("x", 0.5) == 0.5, "volume fallback")

print(`sound: {count} keys, {checks} checks passed`)
