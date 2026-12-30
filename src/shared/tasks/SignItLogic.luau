--!strict
--[[
Sign It: the pure rules. A round is a list of papers and one or two notes with the rules of the day.
`truth` is what a paper really is, `rows` is what is printed on it; they differ only with a mean small print.
]]
export type Rand = () -> number
export type Kind = "stamp" | "cost" | "when" | "third" | "look" | "copy"
export type Truth = {
	stamp: boolean,
	cost: number,
	date: boolean,
	friday: boolean,
	travel: boolean, -- somebody travels
	train: boolean,
	pieces: number,
	pink: boolean,
	stain: boolean,
	urgent: boolean,
	copy: boolean,
}
export type Rule = {
	id: string,
	kind: Kind,
	text: string,
	why: string, -- said after a mistake
	icon: string,
	limit: number?,
}
export type Row = { kind: Kind, icon: string, text: string }
export type Paper = {
	id: number,
	title: string,
	joke: string,
	form: boolean, -- the famous refund form
	copyOf: number?,
	truth: Truth,
	rows: { Row }, -- cost, when, third
	stampShown: boolean, -- the stamp field is on the paper
	page2: Kind?, -- this row is on the second page
	small: string?, -- small print, to be read with the magnifier
	smallKind: Kind?, -- the row with the little star
	wind: boolean,
	breaks: string?, -- id of the rule that it breaks; nil = sign it
	note: number, -- which note counts
}
export type Round = { notes: { { Rule } }, papers: { Paper } }
export type Level = { rules: number, papers: number, change: number?, tricks: boolean }

local Logic = {}

Logic.levels = {
	{ rules = 2, papers = 7, tricks = false },
	{ rules = 3, papers = 8, change = 4, tricks = false },
	{ rules = 2, papers = 9, tricks = true },
} :: { Level }
Logic.SIGN_LENGTH = 4.2 -- studs of ink
Logic.SIGN_WIDTH = 1.3
Logic.FAST = 7 -- seconds for the bonus sparks

Logic.rules = {
	stamp = {
		id = "stamp",
		kind = "stamp",
		text = "Only with a stamp",
		why = "There is no stamp.",
		icon = "stamp",
	},
	cost500 = {
		id = "cost500",
		kind = "cost",
		text = "Nothing over 500 €",
		why = "That is over 500 €.",
		icon = "coin",
		limit = 500,
	},
	cost1000 = {
		id = "cost1000",
		kind = "cost",
		text = "Nothing over 1,000 €",
		why = "That is over 1,000 €.",
		icon = "coin",
		limit = 1000,
	},
	cost5000 = {
		id = "cost5000",
		kind = "cost",
		text = "Nothing over 5,000 €",
		why = "That is over 5,000 €.",
		icon = "coin",
		limit = 5000,
	},
	date = {
		id = "date",
		kind = "when",
		text = "Nothing without a date",
		why = "There is no date.",
		icon = "calendar",
	},
	friday = {
		id = "friday",
		kind = "when",
		text = "Nothing on a Friday",
		why = "It is on a Friday.",
		icon = "calendar",
	},
	train = {
		id = "train",
		kind = "third",
		text = "Travel only by train",
		why = "That is not a train.",
		icon = "train",
	},
	pieces = {
		id = "pieces",
		kind = "third",
		text = "Never more than 10 pieces",
		why = "That is more than 10.",
		icon = "box",
		limit = 10,
	},
	pink = { id = "pink", kind = "look", text = "No pink paper", why = "The paper is pink.", icon = "pink" },
	stain = {
		id = "stain",
		kind = "look",
		text = "No coffee stains",
		why = "Somebody parked a cup on it.",
		icon = "stain",
	},
	urgent = {
		id = "urgent",
		kind = "look",
		text = "Nothing that shouts URGENT",
		why = "It shouts URGENT.",
		icon = "urgent",
	},
	copy = {
		id = "copy",
		kind = "copy",
		text = "No copies of signed papers",
		why = "You signed this one before.",
		icon = "copy",
	},
} :: { [string]: Rule }
local ORDER = {
	"stamp",
	"cost500",
	"cost1000",
	"cost5000",
	"date",
	"friday",
	"train",
	"pieces",
	"pink",
	"stain",
	"urgent",
}

-- Things: { title, joke }. Trips: somebody has to get there.
Logic.things = {
	{ "Third ping-pong table", "The second one is lonely." },
	{ "400 kg of Spar coffee", "For the first week of May." },
	{ "A cable with a name", "He is called Günther." },
	{ "A free gym for the gym", "The gym wants to get fit too." },
	{ "A forklift for the office", "The laptop bags are so heavy." },
	{ "A second monitor for the plant", "It works from home on Mondays." },
	{ "A chair that turns left only", "The other one was too exciting." },
	{ "Curtains for the server rack", "It feels watched." },
	{ "A bell for good ideas", "Small bell. No hurry." },
	{ "A sofa for the stairs", "Halfway up is far enough." },
	{ "Sunglasses for the video wall team", "The new wall is really bright." },
	{ "Birthday cake for a server", "Ten years without a restart." },
	{ "Glass table, extra invisible", "The last one is still missing." },
	{ "Carpet for the car park", "The vans have cold feet." },
	{ "A door for the open office", "It is very open." },
	{ "Winter tyres for office chairs", "The corridor is icy. In the mood." },
	{ "A lamp that says no", "For the meeting room." },
	{ "Leberkäse subscription", "Weekly. Warm. Important." },
	{ "Printer paper for the paperless office", "Only for the signs." },
	{ "A trophy for the longest e-mail", "Two pages just hello." },
	{ "Rubber duck, senior level", "The junior duck needs a boss." },
	{ "Wi-Fi for the lift", "Four floors are long." },
	{ "Headphones for the coffee machine", "It hears too much." },
	{ "A fence around the last biscuit", "It is a legal question now." },
	{ "Slippers for the raised floor", "It creaks in the evening." },
	{ "Snow globe of the server room", "It snows at 19 degrees." },
	{ "Label maker for the label maker", "It has no label." },
	{ "An umbrella for the cloud", "You never know." },
	{ "Extra long ruler", "The old one was too short to measure." },
	{ "Cat door for the fire door", "The cat has written an e-mail." },
	{ "Whiteboard, already full", "Saves a lot of time." },
	{ "Silent keyboard with a loud Enter", "For big moments." },
} :: { { string } }
Logic.trips = {
	{ "A meeting about meetings", "The first meeting was not enough." },
	{ "Team day on a glacier", "Bring a jacket and a laptop." },
	{ "Training: how to end a call", "Part one of nine." },
	{ "Visit to the cable museum", "All of them. In every colour." },
	{ "Fair for very big screens", "We need a bigger bag." },
	{ "Trip to test one button", "It is a very good button." },
	{ "Conference of quiet people", "Nobody has confirmed." },
	{ "Course: talking to printers", "They only want to be asked nicely." },
	{ "Two days of Knödel research", "Department: canteen." },
	{ "Search for the lost adapter", "Last seen in Musterstadt." },
	{ "Yoga for project plans", "They must be more flexible." },
	{ "Visit to a nicer coffee machine", "Only looking." },
	{ "Seminar about shorter seminars", "Five days." },
	{ "Lunch with the time zone team", "It is breakfast. Or dinner." },
} :: { { string } }
Logic.formTitles = {
	"Refund form 27b",
	"Refund form for the refund form",
	"Refund form, part 4 of 3",
	"Refund form, director's cut",
	"Refund form, now with glitter",
	"Refund form: the musical",
	"Refund form, slightly folded",
	"Refund form, best before May",
	"Refund form, final final 2",
	"Refund form in a nicer font",
}
Logic.formJokes = {
	"Lehre office. Martin says hello.",
	"Lehre office. Still very hopeful.",
	"Lehre office. Third pen today.",
	"Lehre office. It has a fan club now.",
	"Lehre office. The form knows the way.",
	"Lehre office. Please see form 27c.",
}
local WEEK = { "Mon", "Tue", "Wed", "Thu" }
local MONTHS = { "March", "April", "May", "June", "Sept.", "Oct." }
local OTHER_WAYS = {
	"by helicopter",
	"by camel",
	"by pedal boat",
	"by plane",
	"by taxi",
	"by hot-air balloon",
	"by forklift",
	"by limousine",
}
local TRAINS = { "by train", "by night train", "by slow train", "by train, 2nd class" }
Logic.harmless = {
	"* Printed on real paper.",
	"* No llamas were harmed.",
	"* This line is only small.",
	"* You have very good eyes.",
	"* Best read with coffee.",
	"* Nothing to see here. Really.",
}
local MEAN = {
	stamp = "* The stamp is a potato print.",
	date = "* There is no date. We made it up.",
	friday = "* It is really on a Friday.",
	train = "* The train is a helicopter.",
	pieces = "* Plus 80 more pieces.",
}
-- the form is wrong in its own way
local FORM = {
	stamp = "on holiday",
	date = "when it is done",
	friday = "every Friday",
	train = "by office chair",
	pieces = "all of them",
}

function Logic.money(n: number): string
	local text = string.format("%d", math.floor(n + 0.5))
	return (string.gsub(string.gsub(string.reverse(text), "(%d%d%d)", "%1,"):reverse(), "^,", "")) .. " €"
end

local function int(rand: Rand, low: number, high: number): number
	return math.min(low + math.floor(rand() * (high - low + 1)), high)
end
local function pick<T>(rand: Rand, list: { T }): T
	return list[int(rand, 1, #list)]
end
local function shuffle<T>(rand: Rand, list: { T })
	for i = #list, 2, -1 do
		local j = int(rand, 1, i)
		list[i], list[j] = list[j], list[i]
	end
end

function Logic.broken(rule: Rule, t: Truth): boolean
	local id = rule.id
	if rule.kind == "cost" then
		return t.cost > (rule.limit or 0)
	elseif id == "stamp" then
		return not t.stamp
	elseif id == "date" then
		return not t.date
	elseif id == "friday" then
		return t.friday
	elseif id == "train" then
		return t.travel and not t.train
	elseif id == "pieces" then
		return not t.travel and t.pieces > (rule.limit or 0)
	elseif id == "pink" then
		return t.pink
	elseif id == "stain" then
		return t.stain
	elseif id == "urgent" then
		return t.urgent
	end
	return t.copy
end
-- The first broken rule, or nil when the paper is fine.
function Logic.judge(rules: { Rule }, truth: Truth): string?
	for _, rule in rules do
		if Logic.broken(rule, truth) then
			return rule.id
		end
	end
	return nil
end
function Logic.right(paper: Paper, choice: "sign" | "shred"): boolean
	return (paper.breaks == nil) == (choice == "sign")
end
function Logic.signed(length: number, width: number, gloves: boolean?): boolean
	local k = if gloves then 0.7 else 1
	return length >= Logic.SIGN_LENGTH * k and width >= Logic.SIGN_WIDTH * k
end

local function chooseRules(rand: Rand, count: number, used: { [string]: boolean }): { Rule }
	local ids = table.clone(ORDER)
	shuffle(rand, ids)
	local result = {}
	for _, id in ids do
		local rule = Logic.rules[id]
		if #result < count and not used[rule.kind] then
			used[rule.kind] = true
			table.insert(result, rule)
		end
	end
	return result
end
local function round2(n: number): number -- 1,234 -> 1,230, 87 -> 87
	local step = if n >= 10000 then 500 elseif n >= 1000 then 50 elseif n >= 100 then 10 else 1
	return math.max(math.floor(n / step + 0.5) * step, 1)
end

type Wish = {
	breaks: string?, -- rule id
	tempt: string?, -- breaks an old rule that does not count any more
	form: boolean?,
	copy: boolean?,
	page2: boolean?,
	small: string?, -- "mean" or "nice"
	wind: boolean?,
	note: number,
}
local function write(
	rand: Rand,
	id: number,
	rules: { Rule },
	wish: Wish,
	text: { string },
	trip: boolean
): Paper
	local bad = wish.breaks
	local by: { [string]: Rule } = {}
	for _, rule in rules do
		by[rule.kind] = rule
	end
	local function is(rule: string, chance: number): boolean -- is this thing wrong here?
		if bad == rule or wish.tempt == rule then
			return true
		end
		local kind = Logic.rules[rule].kind
		return by[kind] ~= Logic.rules[rule] and rand() < chance
	end
	local limit: number? = if by.cost then (by.cost :: Rule).limit else nil
	local wrong = Logic.rules[bad or "copy"]
	local cost
	if wrong.kind == "cost" then
		cost = round2((limit :: number) * (1.1 + rand() * rand() * 7))
	elseif limit then
		cost = round2(limit * (0.06 + rand() * 0.88))
	else
		local tempted = Logic.rules[wish.tempt or "copy"].limit
		cost =
			round2(if tempted and wish.tempt ~= "pieces" then tempted * 1.6 else 40 + rand() * rand() * 20000)
	end
	local look = by.look ~= nil or (Logic.rules[wish.tempt or "copy"].kind == "look")
	local truth: Truth = {
		stamp = not is("stamp", 0.25),
		cost = cost,
		date = not is("date", 0.15),
		friday = is("friday", 0.2),
		travel = trip,
		train = trip and not is("train", 0.6),
		pieces = 1,
		pink = look and is("pink", 0),
		stain = look and is("stain", 0),
		urgent = look and is("urgent", 0),
		copy = false,
	}
	if bad == "friday" or wish.tempt == "friday" then
		truth.date = true
	elseif not truth.date then
		truth.friday = false
	end
	truth.pieces = if is("pieces", 0.4) then int(rand, 12, 90) else int(rand, 1, 9)

	-- what is printed
	local shown = table.clone(truth)
	local small: string? = nil
	local smallKind: any = nil
	if wish.small == "mean" and bad then
		small, smallKind = MEAN[bad], wrong.kind
		if wrong.kind == "cost" then
			small = "* The real price is " .. Logic.money(cost) .. "."
			shown.cost = round2((limit :: number) * (0.1 + rand() * 0.6))
		elseif bad == "stamp" then
			shown.stamp = true
		elseif bad == "date" then
			shown.date = true
		elseif bad == "friday" then
			shown.friday = false
		elseif bad == "train" then
			shown.train = true
		elseif bad == "pieces" then
			truth.pieces = 80 + int(rand, 2, 9)
			shown.pieces = truth.pieces - 80
		end
	elseif wish.small then
		small = pick(rand, Logic.harmless)
	end
	local form = wish.form == true
	local when = if not shown.date
		then (if form then FORM.date else "no date")
		elseif shown.friday then (if form
			then FORM.friday
			else `Fri, {int(rand, 1, 28)} {pick(rand, MONTHS)}`)
		else `{pick(rand, WEEK)}, {int(rand, 1, 28)} {pick(rand, MONTHS)}`
	local rows: { Row } = {
		{ kind = "cost", icon = "coin", text = Logic.money(shown.cost) },
		{ kind = "when", icon = "calendar", text = when },
	}
	if trip then
		local way = if shown.train
			then pick(rand, TRAINS)
			elseif form then FORM.train
			else pick(rand, OTHER_WAYS)
		table.insert(rows :: { any }, { kind = "third", icon = "train", text = way })
	else
		local many = if form and shown.pieces > 10
			then FORM.pieces
			elseif shown.pieces == 1 then "1 piece"
			else shown.pieces .. " pieces"
		table.insert(rows :: { any }, { kind = "third", icon = "box", text = many })
	end
	-- never more than four facts: what no rule needs goes first
	local stampShown = true
	if look then
		if not by.third then
			table.remove(rows, 3)
		elseif not by.cost then
			table.remove(rows, 1)
		elseif not by.stamp then
			stampShown = false
		else
			table.remove(rows, 2)
		end
	end
	if smallKind == nil and small then
		smallKind = rows[int(rand, 1, #rows)].kind
	end
	local page2: any = nil
	if wish.page2 then
		local options: { any } = {}
		for _, row in rows do
			if by[row.kind] then
				table.insert(options, row.kind)
			end
		end
		page2 = if wrong.kind ~= "copy" and table.find(options, wrong.kind)
			then wrong.kind
			elseif #options > 0 then pick(rand, options)
			else rows[1].kind
	end
	return {
		id = id,
		title = text[1],
		joke = text[2],
		form = form,
		truth = truth,
		rows = rows,
		stampShown = stampShown,
		page2 = page2,
		small = small,
		smallKind = smallKind,
		wind = wish.wind == true,
		breaks = Logic.judge(rules, truth),
		note = wish.note,
	}
end

function Logic.deal(level: number, rand: Rand): Round
	local info = Logic.levels[level]
	local used: { [string]: boolean } = {}
	local notes: { { Rule } } = { chooseRules(rand, info.rules, used) }
	if info.tricks then
		table.insert(notes[1], Logic.rules.copy)
	end
	local gone: Rule? = nil
	if info.change then
		local second = table.clone(notes[1])
		local place = int(rand, 1, #second)
		gone = second[place]
		second[place] = chooseRules(rand, 1, used)[1] -- about something else than before
		notes[2] = second
	end

	-- the wishes, in order
	local wishes: { any } = {}
	local turn = 0
	local function bad(note: number, kinds: boolean?): string
		repeat
			turn += 1
			local rule = notes[note][(turn - 1) % #notes[note] + 1]
		until rule.kind ~= "copy" and not (kinds and rule.kind == "look")
		return notes[note][(turn - 1) % #notes[note] + 1].id
	end
	if info.tricks then
		wishes = {
			{ note = 1 } :: any,
			{ note = 1, wind = true },
			{ note = 1, small = "nice" },
			{ note = 1, page2 = true },
			{ note = 1, breaks = bad(1, true), small = "mean" },
			{ note = 1, breaks = bad(1), wind = true },
			{ note = 1, breaks = bad(1), form = true },
		}
		if rand() < 0.5 then
			(wishes[4] :: any).breaks = bad(1, true)
		end
		shuffle(rand, wishes)
	elseif info.change then
		local half = info.change :: number
		local first: { any } = {
			{ note = 1 },
			{ note = 1 },
			{ note = 1, breaks = bad(1) },
			{ note = 1, breaks = bad(1), page2 = true },
		}
		if rand() < 0.5 then
			first[4].breaks, first[4].page2 = nil, true
			first[2].breaks = bad(1)
		end
		shuffle(rand, first)
		turn = 0
		local fresh = ""
		for i, rule in notes[2] do
			if rule ~= notes[1][i] then
				fresh = rule.id
			end
		end
		local second: { any } = {
			{ note = 2, tempt = (gone :: Rule).id },
			{ note = 2, breaks = fresh },
			{ note = 2, page2 = true },
			{ note = 2, breaks = if rand() < 0.5 then fresh else bad(2), form = true },
		}
		shuffle(rand, second)
		for i = 1, half do
			wishes[i], wishes[half + i] = first[i], second[i]
		end
	else
		for i = 1, info.papers do
			wishes[i] = { note = 1, breaks = if i <= 3 then bad(1) else nil, form = i == 3 }
		end
		shuffle(rand, wishes)
		-- the first one is friendly, so that everybody can try the pen
		for i, wish in wishes do
			if wish.breaks == nil then
				table.remove(wishes, i)
				table.insert(wishes, 1, wish)
				break
			end
		end
	end

	local things, trips = table.clone(Logic.things), table.clone(Logic.trips)
	shuffle(rand, things)
	shuffle(rand, trips)
	local papers: { Paper } = {}
	for i, wish in wishes do
		local rules = notes[wish.note]
		local travels, counted = false, false
		for _, rule in rules do
			travels = travels or rule.id == "train"
			counted = counted or rule.id == "pieces"
		end
		local trip = rand() < (if travels then 0.65 elseif counted then 0.2 else 0.35)
		if wish.breaks == "train" or wish.tempt == "train" then
			trip = true
		elseif wish.breaks == "pieces" or wish.tempt == "pieces" then
			trip = false
		end
		local text = if wish.form
			then { pick(rand, Logic.formTitles), pick(rand, Logic.formJokes) }
			else table.remove(if trip then trips else things) :: { string }
		papers[i] = write(rand, i, rules, wish, text, trip)
	end
	if info.tricks then
		-- two copies of papers that were fine, each some time after its original
		for _ = 1, 2 do
			local fine: { number } = {}
			for i, paper in papers do
				local copied = false
				for _, other in papers do
					copied = copied or other.copyOf == paper.id
				end
				if paper.breaks == nil and not copied then
					table.insert(fine, i)
				end
			end
			local at = fine[int(rand, 1, math.min(#fine, 2))]
			local copy = table.clone(papers[at])
			copy.truth = table.clone(copy.truth)
			copy.truth.copy = true
			copy.copyOf, copy.breaks = papers[at].id, "copy"
			copy.id = #papers + 1
			copy.wind, copy.small, copy.smallKind, copy.page2 = false, nil, nil, nil
			table.insert(papers, int(rand, math.min(at + 2, #papers + 1), #papers + 1), copy)
		end
	end
	return { notes = notes, papers = papers }
end

-- What to say after a wrong decision.
function Logic.explain(paper: Paper): string
	local id = paper.breaks
	if not id then
		return "This one was fine. Every rule was happy."
	elseif paper.small and paper.smallKind == Logic.rules[id].kind then
		return "The small print! " .. string.sub(paper.small, 3)
	end
	return Logic.rules[id].why
end

return Logic
