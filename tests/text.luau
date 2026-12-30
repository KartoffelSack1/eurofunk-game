--!strict
-- Run from the project root: lune run tests/text.luau
local Text = require("../src/shared/Text")

local checks = 0
local failures: { string } = {}
local function check(ok: boolean, message: string)
	checks += 1
	if not ok then
		table.insert(failures, message)
	end
end

local function len(text: string): number
	return utf8.len(text) or math.huge
end

local function checkText(value: any, where: string, max: number)
	if type(value) ~= "string" then
		check(false, `{where}: missing text`)
		return
	end
	local n = len(value)
	check(n > 0 and n <= max, `{where}: {n} characters, allowed 1 to {max}`)
end

-- Every expected key has text, and there are no unknown keys.
local function checkKeys(map: { [string]: any }, keys: { string }, where: string)
	for _, key in keys do
		check(map[key] ~= nil, `{where}.{key} is missing`)
	end
	for key in map do
		check(table.find(keys, key) ~= nil, `{where}.{key} is not in the contract`)
	end
end

local function checkMap(map: any, keys: { string }, where: string, max: number)
	checkKeys(map, keys, where)
	for key, value in map do
		checkText(value, `{where}.{key}`, max)
	end
end

local function checkList(list: any, where: string, count: number, max: number)
	check(#list == count, `{where}: {#list} entries, expected {count}`)
	local seen = {}
	for index, value in list do
		checkText(value, `{where}[{index}]`, max)
		check(not seen[value], `{where}[{index}] is a duplicate`)
		seen[value] = true
	end
end

local STEPS = {
	"MeetFrontDesk",
	"ClockIn",
	"GoComSol",
	"DeskFit",
	"BuyLaptop",
	"HearFlurfunk",
	"LoadVan",
	"BuildDesk",
	"WireRack",
	"ConnectDevices",
	"TestCall",
	"GoHome",
	"ClockOut",
	"Done",
}
local PROMPTS = {
	"Talk:FrontDesk",
	"Talk:ComSolLead",
	"DeskFit",
	"HearFlurfunk",
	"AcceptTrip",
	"BuildDesk",
	"Devices",
	"TestPhone",
	"ReturnHome",
	"ServerRack",
	"LockLaptop",
	"TimeClock",
	"ClockIn",
	"ClockOut",
	"Locked",
	"Projects",
	"Globe",
	"GlobeLocked",
	"Handover",
	"HandoverLocked",
	"Task:ExamFinal",
	"ExamAgain",
	"Snack",
	"Talk:Cook8",
	"Talk:Storekeeper",
}
local NPCS = {
	"FrontDesk",
	"ComSolLead",
	"Colleague1",
	"Colleague2",
	"GoblinHero",
	"Dispatcher",
	"Cook8",
	"Storekeeper",
}
local PARTS = { "Frame", "RackBody", "Backbone", "Top", "Touchscreen", "Monitors", "LightBar" }
local CABLES = { "Uplink", "Desk", "Radio", "Phone", "VideoWall" }

checkMap(Text.prompts, PROMPTS, "prompts", 28)
checkMap(Text.topFloor, { "Globe", "Handover" }, "topFloor", 90)

checkKeys(Text.steps :: any, STEPS, "steps")
for id, step in Text.steps do
	checkText(step.title, `steps.{id}.title`, 28)
	checkText(step.hint, `steps.{id}.hint`, 70)
end

local function checkDialog(dialog: any, npcs: { string }, where: string)
	checkKeys(dialog, npcs, where)
	for npc, variants in dialog do
		check(#variants >= 1, `{where}.{npc} has no conversation`)
		for index, lines in variants do
			check(#lines >= 2 and #lines <= 4, `{where}.{npc}[{index}]: {#lines} lines, allowed 2 to 4`)
			for lineIndex, line in lines do
				checkText(line, `{where}.{npc}[{index}][{lineIndex}]`, 90)
			end
		end
	end
end
checkDialog(Text.dialog, NPCS, "dialog")
checkMap(Text.roles, { "Cook8", "Storekeeper" }, "roles", 24)
checkKeys(Text.storekeeper, { "near", "floor", "nothing" }, "storekeeper")
for key, line in Text.storekeeper do
	checkText(line, `storekeeper.{key}`, 90)
end
checkDialog(Text.dialogDone, { "FrontDesk", "ComSolLead" }, "dialogDone")

checkList(Text.flurfunk, "flurfunk", 30, 110)
checkList(Text.lockedDoors, "lockedDoors", 10, 90)
checkKeys(Text.chip :: any, { "received", "missing", "unknown", "evening" }, "chip")
checkText(Text.chip.received, "chip.received", 90)
checkList(Text.chip.missing, "chip.missing", 2, 90)
checkList(Text.chip.unknown, "chip.unknown", 4, 90)
for index, line in Text.chip.unknown do
	check(
		string.find(line, "Your chip does not know this door yet", 1, true) == 1,
		`chip.unknown[{index}] must start with the sentence from the contract`
	)
end
checkList(Text.chip.evening, "chip.evening", 3, 90)
checkKeys(Text.clock :: any, { "clockIn", "clockOut", "overtime", "tooEarly", "signIn", "signOut" }, "clock")
checkList(Text.clock.clockIn, "clock.clockIn", 4, 90)
checkList(Text.clock.clockOut, "clock.clockOut", 3, 90)
checkList(Text.clock.overtime, "clock.overtime", 3, 90)
checkList(Text.clock.tooEarly, "clock.tooEarly", 2, 90)
checkText(Text.clock.signIn, "clock.signIn", 28)
checkText(Text.clock.signOut, "clock.signOut", 28)
checkList(Text.cutscene, "cutscene", 4, 60)
checkMap(Text.partHints, PARTS, "partHints", 70)

checkKeys(Text.cables :: any, CABLES, "cables")
for id, cable in Text.cables do
	checkText(cable.name, `cables.{id}.name`, 20)
	checkText(cable.hint, `cables.{id}.hint`, 70)
end
checkList(Text.jause, "jause", 4, 90)
checkList(Text.laptopLocked, "laptopLocked", 3, 90)
checkText(Text.refundForm.title, "refundForm.title", 40)
checkText(Text.refundForm.contact, "refundForm.contact", 40)
checkList(Text.refundForm.statuses, "refundForm.statuses", 6, 70)
checkList(Text.benefits.posters, "benefits.posters", 5, 60)
checkText(Text.benefits.truth, "benefits.truth", 60)

for key, value in Text.signs.rooms do
	checkText(value, `signs.rooms.{key}`, 24)
end
checkList(Text.signs.posters, "signs.posters", 8, 60)

checkMap(Text.call.places, { "OldOak", "Bakery", "Pond", "TownHall" }, "call.places", 20)
checkMap(Text.call.wrongPlace, { "Bakery", "Pond", "TownHall" }, "call.wrongPlace", 90)
checkMap(Text.call.units, { "Fire", "Ambulance", "Police" }, "call.units", 20)
checkMap(Text.call.wrongUnit, { "Ambulance", "Police" }, "call.wrongUnit", 90)
checkList(Text.call.lines, "call.lines", 3, 90)
checkList(Text.call.success, "call.success", 2, 90)
for _, key in { "caller", "cat", "askPlace", "askUnit" } do
	checkText((Text.call :: any)[key], `call.{key}`, 70)
end

checkKeys(Text.results :: any, { "DeskFit", "Trip" }, "results")
for what, list in Text.results do
	check(#list == 3, `results.{what} needs one text for each of 1, 2, 3 stars`)
	for stars, result in list do
		checkText(result.title, `results.{what}[{stars}].title`, 28)
		checkText(result.hint, `results.{what}[{stars}].hint`, 70)
	end
end

-- Only ASCII and German letters: catches emojis, dashes and broken UTF-8 anywhere in the module.
local GERMAN = "ÄÖÜäöüß"
local function checkCharacters(value: any, where: string)
	if type(value) == "table" then
		for key, child in value do
			checkCharacters(child, `{where}.{key}`)
		end
	elseif type(value) == "string" then
		check(utf8.len(value) ~= nil, `{where}: broken UTF-8`)
		for char in string.gmatch(value, utf8.charpattern) do
			check(
				#char == 1 or string.find(GERMAN, char, 1, true) ~= nil,
				`{where}: character {char} not allowed`
			)
		end
	end
end
checkCharacters(Text, "Text")

if #failures > 0 then
	error(`text: {#failures} of {checks} checks failed\n` .. table.concat(failures, "\n"))
end
print(`text: {checks} checks passed`)
