--!strict
-- Packet Gate: the rules of the border control. Pure module, no Roblox. Everything here is invented nonsense.
-- A packet has a label (what it claims) and a truth. Only at level 3 they can differ, and then the packet always
-- shows a tell. Every decision is judged by the truth.
export type Face = {
	name: string,
	from: string,
	to: string,
	kind: string, -- id in Logic.kinds
	weight: number, -- kg
	stamp: string, -- green, blue, red, none
}
export type Rule = {
	id: string,
	field: string, -- name, from, to, kind, weight, stamp: the line of the label that decides
	text: string,
	ok: (Face) -> boolean,
	why: (Face) -> string, -- reason for a mistake, short
	fix: (Face, () -> number) -> (),
	spoil: (Face, () -> number) -> (),
}
export type Packet = {
	id: number,
	label: Face,
	truth: Face,
	tell: string?, -- moustache, stamp, fat, strip
	field: string?, -- the line that looks odd
	lie: boolean, -- the label is wrong
	phase: number,
	extra: number, -- 1..8: what it wears
	hello: string, -- what it says when the lamp shines on it
}
export type Phase = { rules: { Rule }, count: number }
export type Round = { level: number, phases: { Phase }, packets: { Packet } }

local Logic = {}

Logic.levels = {
	{ counts = { 5, 7 }, patience = nil :: number?, odd = 0 },
	{ counts = { 8, 9 }, patience = 9, odd = 0 },
	{ counts = { 14 }, patience = 12, odd = 7 },
}
Logic.SCAN_SECONDS = 0.65

Logic.kinds = {
	mail = { one = "Mail", many = "Mail", color = "#E9C46A" },
	cat = { one = "Cat video", many = "Cat videos", color = "#F4A261" },
	backup = { one = "Backup", many = "Backups", color = "#6C8EBF" },
	update = { one = "Update", many = "Updates", color = "#58B4AE" },
	print = { one = "Print job", many = "Print jobs", color = "#B8C0CC" },
	photo = { one = "Holiday photo", many = "Holiday photos", color = "#E58FB0" },
	invoice = { one = "Invoice", many = "Invoices", color = "#A3C46C" },
	list = { one = "Excel list", many = "Excel lists", color = "#6FBF73" },
	voice = { one = "Voicemail", many = "Voicemails", color = "#A78BDA" },
	meeting = { one = "Meeting invite", many = "Meeting invites", color = "#E07A5F" },
} :: { [string]: { one: string, many: string, color: string } }
Logic.kindIds = { "mail", "cat", "backup", "update", "print", "photo", "invoice", "list", "voice", "meeting" }
Logic.towns = {
	"Musterstadt",
	"Beispielhausen",
	"Kabelbach",
	"Obernetz",
	"Unternetz",
	"Serverdorf",
	"Datenfurt",
	"Modemsee",
	"Pingolding",
}
Logic.goals = {
	"The archive",
	"The printer",
	"The coffee machine",
	"Accounting",
	"The front desk",
	"Meeting room 3",
	"The lunch server",
	"The goblin",
}
Logic.stamps = { "green", "blue", "red" }
Logic.names = {
	"Final_v2.pdf",
	"Final_final.pdf",
	"Really_final.pdf",
	"Jause.docx",
	"Leberkas.jpg",
	"Kaffee.log",
	"Untitled(37).txt",
	"Mahlzeit.mp3",
	"Feierabend.ics",
	"Servus.eml",
	"Schnitzel.png",
	"Dackel.gif",
	"Passt_scho.txt",
	"Kabelsalat.csv",
	"Montag.log",
	"Freitag.ics",
	"Zettelwirtschaft.pdf",
	"Kuchen_heute.eml",
	"Kuchen_weg.eml",
	"New_folder(4).zip",
	"Old_folder.zip",
	"Stau_A1.gps",
	"Wetter.xml",
	"Turnschuh.jpg",
	"Bergziege.png",
	"Fahrtenbuch.xls",
	"Reisekosten.xls",
	"Protokoll_47.doc",
	"Protokoll_48.doc",
	"Wichtig!.eml",
	"Not_important.eml",
	"Gummistiefel.jpg",
	"Kugelschreiber.csv",
	"Handbook_p1.pdf",
	"Handbook_p900.pdf",
	"Parkplatz.map",
	"Betriebsausflug.mov",
	"Pudelmütze.jpg",
	"Kellerlicht.cfg",
	"Zwetschke.tif",
	"Brezn.zip",
	"Testtesttest.txt",
	"Asdf.txt",
	"Urlaubsantrag.pdf",
	"Kevin.pdf",
	"Gertrud.jpg",
	"Horst.txt",
}
Logic.banned = {
	"Kevin.exe",
	"Gertrud.zip",
	"Horst.bat",
	"Clicker.exe",
	"Free_pizza.exe",
	"Gratis_Urlaub.zip",
	"Not_a_trap.exe",
	"Rich_uncle.eml",
}
Logic.joy = {
	"Juhu!",
	"Finally. My feet.",
	"Danke, danke!",
	"So warm in here!",
	"Wheee!",
	"I knew you liked me.",
	"Is there coffee inside?",
	"Mum, I am in!",
	"Best border ever.",
	"Servus zusammen!",
	"Fibre! Real fibre!",
	"Which way to the rack?",
	"Hop hop hop!",
	"Five stars. Would enter again.",
}
Logic.protest = {
	"I will tell my router!",
	"But I have a reservation!",
	"Do you know who sent me?",
	"Fine. I go by post.",
	"I was here first!",
	"This is a hoooole!",
	"My lawyer is a PDF!",
	"I only wanted to waaarm uuup!",
	"One star. No, zero.",
	"Not again!",
	"I walked all the way!",
	"Unerhört!",
	"I come back as an attachment!",
	"Tell the printer I love it!",
	"You will miss meeee!",
	"I am only three bytes!",
}
Logic.sneaky = { "Hehehe.", "That was easy.", "Do not look behind me.", "Nobody saw that, right?" }
Logic.sad = { "But my papers are fine!", "What did I do?", "I followed every rule!", "I ironed my label!" }
Logic.waits =
	{ "I get a coffee. Back soon.", "After you.", "I forgot my umbrella.", "I queue again. I like it." }

local confess = {
	moustache = { "Okay, okay. It is me.", "The glue was cheap.", "Who told you?" },
	stamp = { "I drew it myself. With love.", "It is a potato stamp.", "Is up not down?" },
	fat = { "I had a big Jause.", "It is ... water?", "Heavy bones." },
	strip = { "The old label was ugly.", "It was like that when I left.", "Tape? What tape?" },
}
local honest = {
	moustache = { "It is REAL, thank you.", "Took me nine years.", "Ouch! It is mine!" },
	stamp = { "The stamp man was in a hurry.", "I was upside down. Not the stamp." },
	fat = { "It is only fluff.", "Bubble wrap. Lots of it.", "It is a winter coat." },
	strip = { "I fixed a typo.", "Just a plaster. I fell." },
}
local TELLS =
	{ name = "moustache", stamp = "stamp", weight = "fat", from = "strip", kind = "strip", to = "strip" }

type Rand = () -> number
local function index(rand: Rand, count: number): number
	return math.min(math.floor(rand() * count) + 1, count)
end
local function pick(rand: Rand, list: { any }): any
	return list[index(rand, #list)]
end
local function other(rand: Rand, list: { string }, not_: string): string
	local at = index(rand, #list - 1)
	return if list[at] == not_ then list[#list] else list[at]
end
local function whole(rand: Rand, from: number, to: number): number
	return math.min(from + math.floor(rand() * (to - from + 1)), to)
end
local function low(text: string): string
	return string.lower(string.sub(text, 1, 1)) .. string.sub(text, 2)
end
Logic.pick = pick

-- Rules --------------------------------------------------------------------------------------

local ALL_STAMPS = { "green", "blue", "red", "none" }
local function stampWhy(face: Face): string
	return if face.stamp == "none" then "No real stamp on it" else `Wrong stamp: {face.stamp}`
end
function Logic.onlyStamp(color: string): Rule
	return {
		id = "only" .. color,
		field = "stamp",
		text = `Only packets with a {color} stamp`,
		ok = function(f)
			return f.stamp == color
		end,
		why = stampWhy,
		fix = function(f)
			f.stamp = color
		end,
		spoil = function(f, rand)
			f.stamp = other(rand, ALL_STAMPS, color)
		end,
	}
end
function Logic.noStamp(color: string): Rule
	return {
		id = "no" .. color,
		field = "stamp",
		text = `No {color} stamps today`,
		ok = function(f)
			return f.stamp ~= color
		end,
		why = stampWhy,
		fix = function(f, rand)
			f.stamp = other(rand, ALL_STAMPS, color)
		end,
		spoil = function(f)
			f.stamp = color
		end,
	}
end
-- near: how close to the limit it may get
function Logic.maxWeight(limit: number, near: number): Rule
	return {
		id = "max" .. limit,
		field = "weight",
		text = `No parcels heavier than {limit} kg`,
		ok = function(f)
			return f.weight <= limit
		end,
		why = function(f)
			return `Too heavy: {f.weight} kg`
		end,
		fix = function(f, rand)
			f.weight = whole(rand, 1, math.max(limit - near, 1))
		end,
		spoil = function(f, rand)
			f.weight = whole(rand, limit + 1 + near, limit + 8)
		end,
	}
end
function Logic.minWeight(limit: number): Rule
	return {
		id = "min" .. limit,
		field = "weight",
		text = `Nothing lighter than {limit} kg`,
		ok = function(f)
			return f.weight >= limit
		end,
		why = function(f)
			return `Too light: {f.weight} kg`
		end,
		fix = function(f, rand)
			f.weight = whole(rand, limit, limit + 8)
		end,
		spoil = function(f, rand)
			f.weight = whole(rand, 1, limit - 1)
		end,
	}
end
function Logic.noName(name: string): Rule
	return {
		id = "name" .. name,
		field = "name",
		text = `Nobody called {name}`,
		ok = function(f)
			return f.name ~= name
		end,
		why = function()
			return `That was {name}`
		end,
		fix = function(f, rand)
			f.name = pick(rand, Logic.names)
		end,
		spoil = function(f)
			f.name = name
		end,
	}
end
function Logic.onlyFrom(kind: string, town: string): Rule
	local info = Logic.kinds[kind]
	return {
		id = `{kind}from{town}`,
		field = "from",
		text = `{info.many} only from {town}`,
		ok = function(f)
			return f.kind ~= kind or f.from == town
		end,
		why = function(f)
			return `{info.one} from {f.from}`
		end,
		fix = function(f, rand)
			-- the right kind comes often enough to matter
			if rand() < 0.4 then
				f.kind = kind
			end
			if f.kind == kind then
				f.from = town
			end
		end,
		spoil = function(f, rand)
			f.kind = kind
			f.from = other(rand, Logic.towns, town)
		end,
	}
end
function Logic.noTown(town: string): Rule
	return {
		id = "town" .. town,
		field = "from",
		text = `Nobody from {town} today`,
		ok = function(f)
			return f.from ~= town
		end,
		why = function()
			return `It came from {town}`
		end,
		fix = function(f, rand)
			f.from = other(rand, Logic.towns, town)
		end,
		spoil = function(f)
			f.from = town
		end,
	}
end
function Logic.noKind(kind: string): Rule
	local info = Logic.kinds[kind]
	return {
		id = "kind" .. kind,
		field = "kind",
		text = `No {low(info.many)} today`,
		ok = function(f)
			return f.kind ~= kind
		end,
		why = function()
			return `{info.one}. Not today.`
		end,
		fix = function(f, rand)
			f.kind = other(rand, Logic.kindIds, kind)
		end,
		spoil = function(f)
			f.kind = kind
		end,
	}
end
function Logic.noGoal(goal: string): Rule
	return {
		id = "goal" .. goal,
		field = "to",
		text = `Nothing for {low(goal)}`,
		ok = function(f)
			return f.to ~= goal
		end,
		why = function()
			return `It was for {low(goal)}`
		end,
		fix = function(f, rand)
			f.to = other(rand, Logic.goals, goal)
		end,
		spoil = function(f)
			f.to = goal
		end,
	}
end

local FIELDS = { "stamp", "weight", "name", "from", "kind", "to" }
local function newRule(field: string, level: number, rand: Rand): Rule
	local r = rand()
	if field == "stamp" then
		local color = pick(rand, Logic.stamps)
		return if level == 1 or r < 0.55 then Logic.onlyStamp(color) else Logic.noStamp(color)
	elseif field == "weight" then
		if level == 1 then
			return Logic.maxWeight(whole(rand, 3, 6), 1)
		end
		return if r < 0.65 then Logic.maxWeight(whole(rand, 3, 8), 0) else Logic.minWeight(whole(rand, 3, 5))
	elseif field == "name" then
		return Logic.noName(pick(rand, Logic.banned))
	elseif field == "from" then
		return if r < 0.65
			then Logic.onlyFrom(pick(rand, Logic.kindIds), pick(rand, Logic.towns))
			else Logic.noTown(pick(rand, Logic.towns))
	elseif field == "kind" then
		return Logic.noKind(pick(rand, Logic.kindIds))
	end
	return Logic.noGoal(pick(rand, Logic.goals))
end

-- The rules that a face breaks, by number.
function Logic.broken(rules: { Rule }, face: Face): { number }
	local list = {}
	for i, rule in rules do
		if not rule.ok(face) then
			table.insert(list, i)
		end
	end
	return list
end

local function anyFace(rand: Rand): Face
	return {
		name = pick(rand, Logic.names),
		from = pick(rand, Logic.towns),
		to = pick(rand, Logic.goals),
		kind = pick(rand, Logic.kindIds),
		weight = whole(rand, 1, 9),
		stamp = pick(rand, ALL_STAMPS),
	}
end
-- A face that breaks exactly the rule `bad` (nil: none). `trap` breaks an old rule as well, if that is possible.
local function newFace(
	rules: { Rule },
	bad: number?,
	rand: Rand,
	used: { [string]: boolean },
	trap: Rule?
): Face?
	for try = 1, 60 do
		local face = anyFace(rand)
		for _, rule in rules do
			rule.fix(face, rand)
		end
		if trap and try <= 20 then
			trap.spoil(face, rand)
		end
		if bad then
			rules[bad].spoil(face, rand)
		end
		local list = Logic.broken(rules, face)
		local right = if bad then #list == 1 and list[1] == bad else #list == 0
		if right and (try > 50 or not used[face.name] or (bad and rules[bad].field == "name")) then
			if trap and try <= 20 and trap.ok(face) then
				continue
			end
			used[face.name] = true
			return face
		end
	end
	return nil
end

-- Every rule can be broken alone, so there is never a doubt about the reason.
local function clear(rules: { Rule }, rand: Rand): boolean
	for bad = 1, #rules do
		if not newFace(rules, bad, rand, {}) then
			return false
		end
	end
	return newFace(rules, nil, rand, {}) ~= nil
end
local function drawRules(level: number, count: number, keep: { Rule }, avoid: { Rule }, rand: Rand): { Rule }
	while true do
		local rules = table.clone(keep)
		local taken: { [string]: boolean }, old: { [string]: boolean } = {}, {}
		for _, rule in rules do
			taken[rule.field] = true
		end
		for _, rule in avoid do
			old[rule.id] = true
		end
		while #rules < count do
			-- level 1 teaches with the lines that are easy to see
			local field = FIELDS[index(rand, if level == 1 and #rules < 2 then 3 else #FIELDS)]
			if not taken[field] then
				local rule = newRule(field, level, rand)
				if not old[rule.id] then
					taken[field] = true
					table.insert(rules, rule)
				end
			end
		end
		if clear(rules, rand) then
			return rules
		end
	end
end

-- Which rule each packet of a phase breaks (0 = none): about half are fine, every rule comes, no long rows.
local function answers(count: number, rules: number, rand: Rand): { number }
	local bad = math.max(rules, math.floor(count * 0.5 + rand() * 0.9))
	local list = {}
	for i = 1, count do
		list[i] = if i <= rules then i elseif i <= bad then index(rand, rules) else 0
	end
	while true do
		for i = count, 2, -1 do
			local j = index(rand, i)
			list[i], list[j] = list[j], list[i]
		end
		local row, longest = 0, 0
		for i = 1, count do
			local answer = list[i]
			row = if i > 1 and (answer == 0) == (list[i - 1] == 0) then row + 1 else 1
			longest = math.max(longest, row)
		end
		if longest <= 3 then
			return list
		end
	end
end

-- Round --------------------------------------------------------------------------------------

function Logic.deal(level: number, rand: Rand): Round
	local info = Logic.levels[level]
	local phases: { Phase } = {}
	if level == 1 then
		local first = drawRules(1, 2, {}, {}, rand)
		phases = {
			{ rules = first, count = info.counts[1] },
			{ rules = drawRules(1, 3, first, {}, rand), count = info.counts[2] },
		}
	elseif level == 2 then
		local first = drawRules(2, 3, {}, {}, rand)
		local stays = index(rand, 3)
		local second = drawRules(2, 3, { first[stays] }, first, rand)
		-- the rule that stays keeps its place on the board
		second[1], second[stays] = second[stays], second[1]
		phases = { { rules = first, count = info.counts[1] }, { rules = second, count = info.counts[2] } }
	else
		phases = { { rules = drawRules(3, 3, {}, {}, rand), count = info.counts[1] } }
	end

	local packets: { Packet } = {}
	local used: { [string]: boolean } = {}
	for number, phase in phases do
		local rules = phase.rules
		local list = answers(phase.count, #rules, rand)
		if level == 1 and number == 1 then
			list = { 0, 1, 2, 0, index(rand, 2) }
		elseif level == 1 then
			-- the new rule shows itself at once
			local at = table.find(list, 3) :: number
			list[1], list[at] = list[at], list[1]
		end
		-- level 2: some packets would have had the other answer an hour ago
		local gone: { Rule } = {}
		if level == 2 and number == 2 then
			for _, rule in phases[1].rules do
				if not table.find(rules, rule) then
					table.insert(gone, rule)
				end
			end
		end
		for _, answer in list do
			local bad = if answer > 0 then answer else nil
			local trap = if #gone > 0 and not bad and rand() < 0.7 then pick(rand, gone) else nil
			local face = newFace(rules, bad, rand, used, trap) or newFace(rules, bad, rand, {})
			assert(face, "a packet that fits the rules")
			table.insert(packets, {
				id = #packets + 1,
				label = table.clone(face),
				truth = face,
				tell = nil,
				field = nil,
				lie = false,
				phase = number,
				extra = index(rand, 8),
				hello = "",
			})
		end
	end
	if info.odd > 0 then
		Logic.disguise(phases[1].rules, packets, info.odd, rand)
	end
	return { level = level, phases = phases, packets = packets }
end

-- Level 3: `count` packets look odd. About half of them lie, and not every liar is a bad one.
function Logic.disguise(rules: { Rule }, packets: { Packet }, count: number, rand: Rand)
	local order = {}
	for i = 2, #packets do
		table.insert(order, i)
	end
	for i = #order, 2, -1 do
		local j = index(rand, i)
		order[i], order[j] = order[j], order[i]
	end
	-- early on there is one odd packet, so that the lamp is used soon
	local early = table.find(order, 2) :: number
	order[1], order[early] = order[early], order[1]
	local ruled = {}
	for _, rule in rules do
		table.insert(ruled, rule.field)
	end
	local bragging = false
	for n = 1, count do
		local packet = packets[order[n]]
		local broken = Logic.broken(rules, packet.truth)
		if #broken > 0 then
			-- the label claims that all is well
			local rule = rules[broken[1]]
			local label = table.clone(packet.truth)
			for _ = 1, 40 do
				if rule.field == "from" then
					label.from = pick(rand, Logic.towns) -- the kind stays, that one everybody can see
				elseif rule.field == "stamp" then
					label.stamp = pick(rand, Logic.stamps) -- never "none": there must be something to turn
				else
					rule.fix(label, rand)
				end
				if #Logic.broken(rules, label) == 0 then
					break
				end
			end
			if #Logic.broken(rules, label) > 0 then
				label = table.clone(packet.truth)
			end
			packet.label, packet.field = label, rule.field
			if string.sub(rule.id, 1, 4) == "only" and rule.field == "stamp" then
				packet.truth.stamp = "none" -- painted by hand
			end
		else
			local field = pick(rand, ruled) :: string
			packet.field = field
			-- now and then somebody makes himself worse than he is: 12 kg, all muscles
			if field == "weight" and not bragging and rand() < 0.7 then
				for _, rule in rules do
					if rule.field == "weight" then
						local label = table.clone(packet.truth)
						rule.spoil(label, rand)
						packet.label = label
						bragging = true
					end
				end
			end
		end
		packet.tell = (TELLS :: any)[packet.field :: string]
		local line = packet.field :: string
		packet.lie = (packet.label :: any)[line] ~= (packet.truth :: any)[line]
		if packet.tell == "stamp" and packet.label.stamp == "none" then
			-- nothing to turn upside down: this one is simply honest
			packet.tell, packet.field = nil, nil
		else
			local tell = packet.tell :: string
			packet.hello = pick(rand, if packet.lie then (confess :: any)[tell] else (honest :: any)[tell])
			if packet.lie and tell == "fat" and packet.label.weight > packet.truth.weight then
				packet.hello = "I only wanted to look strong."
			end
		end
	end
end

function Logic.rulesOf(round: Round, packet: Packet): { Rule }
	return round.phases[packet.phase].rules
end
export type Verdict = { right: boolean, allowed: boolean, rule: number?, reason: string }
function Logic.judge(round: Round, packet: Packet, letIn: boolean): Verdict
	local rules = Logic.rulesOf(round, packet)
	local rule = Logic.broken(rules, packet.truth)[1]
	local allowed = rule == nil
	local reason
	if rule then
		reason = rules[rule].why(packet.truth)
		if packet.lie then
			reason = (if packet.tell == "moustache" then "False moustache! " else "It lied. ") .. reason
		end
	elseif packet.lie then
		reason = `It was only bragging: {packet.truth.weight} kg`
	elseif packet.tell then
		reason = "It only looked odd. That one was fine"
	else
		reason = "That one was fine"
	end
	return { right = letIn == allowed, allowed = allowed, rule = rule, reason = reason }
end

-- A slow packet walks to the end of its phase. order = ids still to come, order[1] is at the gate.
function Logic.later(round: Round, order: { number }): boolean
	local first = order[1]
	local phase = round.packets[first].phase
	local last = 1
	while order[last + 1] and round.packets[order[last + 1]].phase == phase do
		last += 1
	end
	if last == 1 then
		return false
	end
	table.remove(order, 1)
	table.insert(order, last, first)
	return true
end

-- What a line of the label says.
function Logic.show(face: Face, field: string): string
	if field == "weight" then
		return `{face.weight} kg`
	elseif field == "kind" then
		return Logic.kinds[face.kind].one
	end
	return (face :: any)[field]
end

return Logic
