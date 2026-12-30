--!strict
--[[
The Big Pitch: the pure rules. A round is a list of steps: pick a slide (and draw it on the flip chart when the
projector is dead), then say a sentence in its rhythm. All times are in seconds after the first beat.
]]
export type Rand = () -> number
export type Wish = { want: string, bored: string?, star: boolean } -- the star counts double
export type Slide = { icons: { string }, title: string }
export type Mark = { time: number, word: string, phone: boolean }
export type Step = {
	wishes: { Wish }, -- one per person
	slides: { Slide },
	best: number,
	draw: boolean, -- no projector: draw it
	question: number?, -- a question from the audience comes after this step
	flip: boolean, -- the good answer is on the right
}
export type Round = { people: { string }, steps: { Step } }
export type Level = {
	people: number,
	slides: number,
	steps: number,
	beat: number,
	window: number,
	bored: number,
	question: number?, -- after this step
	dies: number?, -- the projector dies after this step
	phones: number,
}

local Logic = {}

Logic.levels = {
	{ people = 3, slides = 3, steps = 4, beat = 0.68, window = 0.14, bored = 0, phones = 0 },
	{ people = 5, slides = 4, steps = 4, beat = 0.58, window = 0.13, bored = 2, question = 2, phones = 0 },
	{ people = 5, slides = 4, steps = 4, beat = 0.56, window = 0.12, bored = 2, dies = 2, phones = 2 },
} :: { Level }
Logic.LEAD = 4 -- beats before the first word
Logic.SHARE = 0.6 -- so many words have to sit

Logic.icons = { "chart", "shield", "desk", "coffee", "mountain", "dog", "cable", "cake" }
local LIKES: { [string]: { string } } = {
	numbers = { "chart", "chart", "cake", "desk" },
	safety = { "shield", "shield", "cable", "mountain" },
	tech = { "desk", "cable", "cable", "coffee" },
	sleepy = { "coffee", "coffee", "cake", "mountain" },
	animals = { "dog", "dog", "mountain", "cake" },
}
Logic.people = { "numbers", "safety", "sleepy", "tech", "animals" }

local NOUN: { [string]: string } = {
	chart = "Profit",
	shield = "Safety",
	desk = "Control desk",
	coffee = "Coffee",
	mountain = "Mountain",
	dog = "Office dog",
	cable = "Cable",
	cake = "Cake",
}
local WITH: { [string]: string } = {
	chart = "that pays for itself",
	shield = "with a helmet",
	desk = "with eight screens",
	coffee = "with milk",
	mountain = "with a view",
	dog = "that barks back",
	cable = "with a plug",
	cake = "for everybody",
}

-- One word per beat, _ is a pause, a/b are two quick words.
Logic.sentences = {
	chart = { "This line goes up _ and/then it stays up", "Look at the/green bar _ it is very big" },
	shield = { "Safe is safe _ and/also double is double", "If one falls _ the/other one takes over" },
	desk = { "Eight big screens _ one/very calm chair", "Up and/down _ the desk can dance" },
	coffee = { "First the coffee _ and/then the whole world", "Hot and strong _ like/our new plan" },
	mountain = { "From up here _ you/can see next year", "Step by/step _ and then the view" },
	dog = { "He is good _ yes/he is good", "Sit and/stay _ that is our service" },
	cable = { "One end here _ the/other end there", "No plug no/fun _ that is physics" },
	cake = { "One big piece _ for/every single team", "We share the/cake _ but not the cherry" },
} :: { [string]: { string } }

Logic.questions = {
	{ who = "numbers", ask = "What does it cost?", good = "Less than not having it.", silly = "Yes." },
	{
		who = "safety",
		ask = "And if the power goes out?",
		good = "The second one takes over.",
		silly = "Then we whisper.",
	},
	{
		who = "tech",
		ask = "Can it be repaired?",
		good = "In ten minutes. We tried.",
		silly = "It must want to.",
	},
	{
		who = "animals",
		ask = "May the dog come too?",
		good = "He is already on the list.",
		silly = "Which dog?",
	},
	{
		who = "numbers",
		ask = "When is it finished?",
		good = "In March. Here is the plan.",
		silly = "When it is dark.",
	},
	{
		who = "safety",
		ask = "Who tested this?",
		good = "Twenty people, for two weeks.",
		silly = "My cousin. Briefly.",
	},
	{
		who = "tech",
		ask = "How many cables?",
		good = "All of them have a label.",
		silly = "I stopped at spaghetti.",
	},
	{ who = "animals", ask = "Is it quiet?", good = "Quieter than a cat.", silly = "WHAT?" },
	{
		who = "sleepy",
		ask = "Mh? Did I miss much?",
		good = "Only the good part. Again!",
		silly = "Good night.",
	},
	{
		who = "sleepy",
		ask = "Is there a break?",
		good = "In five minutes. With cake.",
		silly = "This is the break.",
	},
} :: { { who: string, ask: string, good: string, silly: string } }

-- One line each, 0..1, y down. They are drawn on the flip chart.
Logic.shapes = {
	chart = {
		{ 0.06, 0.06 },
		{ 0.06, 0.94 },
		{ 0.3, 0.62 },
		{ 0.46, 0.74 },
		{ 0.68, 0.36 },
		{ 0.8, 0.46 },
		{ 0.97, 0.08 },
	},
	shield = {
		{ 0.5, 0.04 },
		{ 0.9, 0.18 },
		{ 0.88, 0.56 },
		{ 0.5, 0.97 },
		{ 0.12, 0.56 },
		{ 0.1, 0.18 },
		{ 0.5, 0.04 },
	},
	desk = {
		{ 0.35, 0.95 },
		{ 0.65, 0.95 },
		{ 0.5, 0.95 },
		{ 0.5, 0.72 },
		{ 0.05, 0.72 },
		{ 0.05, 0.1 },
		{ 0.95, 0.1 },
		{ 0.95, 0.72 },
		{ 0.5, 0.72 },
	},
	coffee = {
		{ 0.1, 0.2 },
		{ 0.18, 0.92 },
		{ 0.62, 0.92 },
		{ 0.7, 0.2 },
		{ 0.1, 0.2 },
		{ 0.7, 0.2 },
		{ 0.95, 0.34 },
		{ 0.9, 0.6 },
		{ 0.66, 0.66 },
	},
	mountain = {
		{ 0.02, 0.92 },
		{ 0.32, 0.3 },
		{ 0.46, 0.55 },
		{ 0.68, 0.06 },
		{ 0.98, 0.92 },
		{ 0.02, 0.92 },
	},
	dog = {
		{ 0.05, 0.9 },
		{ 0.05, 0.42 },
		{ 0.2, 0.42 },
		{ 0.6, 0.42 },
		{ 0.62, 0.1 },
		{ 0.75, 0.18 },
		{ 0.97, 0.3 },
		{ 0.93, 0.44 },
		{ 0.76, 0.5 },
		{ 0.72, 0.9 },
	},
	cable = {
		{ 0.04, 0.75 },
		{ 0.2, 0.95 },
		{ 0.36, 0.7 },
		{ 0.36, 0.3 },
		{ 0.52, 0.06 },
		{ 0.68, 0.3 },
		{ 0.68, 0.6 },
		{ 0.8, 0.82 },
		{ 0.97, 0.7 },
	},
	cake = {
		{ 0.05, 0.4 },
		{ 0.05, 0.9 },
		{ 0.95, 0.9 },
		{ 0.95, 0.4 },
		{ 0.05, 0.4 },
		{ 0.5, 0.4 },
		{ 0.5, 0.06 },
	},
} :: { [string]: { { number } } }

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

-- What one person thinks of a slide: 1 likes it, -1 bored, 0 nothing. Liking is stronger.
function Logic.feels(wish: Wish, icons: { string }): number
	if table.find(icons, wish.want) then
		return 1
	end
	return if wish.bored and table.find(icons, wish.bored) then -1 else 0
end
-- value of a slide and how many like it
function Logic.value(wishes: { Wish }, icons: { string }): (number, number)
	local sum, liked = 0, 0
	for _, wish in wishes do
		local mood = Logic.feels(wish, icons)
		sum += mood * (if wish.star then 2 else 1)
		liked += if mood > 0 then 1 else 0
	end
	return sum, liked
end
-- "best", "fine" (somebody likes it) or "nobody" (a mistake)
function Logic.judge(step: Step, choice: number): "best" | "fine" | "nobody"
	local _, liked = Logic.value(step.wishes, step.slides[choice].icons)
	if liked == 0 then
		return "nobody"
	end
	return if choice == step.best then "best" else "fine"
end

local function pair(rand: Rand, a: string, b: string): Slide
	if rand() < 0.5 then
		a, b = b, a
	end
	return { icons = { a, b }, title = `{NOUN[a]} {WITH[b]}` }
end

local function makeStep(rand: Rand, info: Level, people: { string }, last: string): Step?
	local wishes: { Wish } = {}
	for i, who in people do
		wishes[i] = { want = pick(rand, LIKES[who]), star = false }
	end
	if info.bored > 0 then
		wishes[int(rand, 1, #wishes)].star = true
		local order = {}
		for i in people do
			order[i] = i
		end
		shuffle(rand, order)
		for n = 1, info.bored do
			local wish = wishes[order[n]]
			local other = wishes[order[n % #order + 1]].want
			if other ~= wish.want then
				wish.bored = other -- what one likes bores the other
			end
		end
	end
	-- all slides there could be
	type Option = { a: string, b: string, value: number, liked: number }
	local options: { Option } = {}
	local top = -math.huge
	for i, a in Logic.icons do
		for j = i + 1, #Logic.icons do
			local b = Logic.icons[j]
			local value, liked = Logic.value(wishes, { a, b })
			table.insert(options, { a = a, b = b, value = value, liked = liked })
			top = math.max(top, value)
		end
	end
	shuffle(rand, options)
	if top < 2 then
		return nil
	end
	local chosen: { Option } = {}
	local function take(fits: (o: Option) -> boolean): boolean
		for i, option in options do
			if fits(option) then
				table.insert(chosen, table.remove(options, i) :: Option)
				return true
			end
		end
		return false
	end
	local ok = take(function(o)
		return o.value == top and o.liked >= 2 and `{o.a} {o.b}` ~= last
	end) and take(function(o)
		return o.liked == 0
	end)
	if info.slides == 4 then
		-- a tempting one: it pleases two, but somebody falls asleep
		ok = ok and take(function(o)
			return o.liked >= 2 and o.value < top
		end)
	end
	ok = ok and take(function(o)
		return o.liked >= 1 and o.value < top
	end)
	if not ok then
		return nil
	end
	local slides: { Slide } = {}
	for i, option in chosen do
		slides[i] = pair(rand, option.a, option.b)
	end
	local good = slides[1]
	shuffle(rand, slides)
	return {
		wishes = wishes,
		slides = slides,
		best = table.find(slides, good) :: number,
		draw = false,
		flip = rand() < 0.5,
	}
end

function Logic.deal(level: number, rand: Rand): Round
	local info = Logic.levels[level]
	local people = table.clone(Logic.people)
	if info.people < #people then
		shuffle(rand, people)
		while #people > info.people do
			table.remove(people)
		end
	end
	local steps: { Step } = {}
	local last = ""
	while #steps < info.steps do
		local step = makeStep(rand, info, people, last)
		if step then
			local icons = table.clone(step.slides[step.best].icons)
			table.sort(icons)
			last = table.concat(icons, " ")
			step.draw = info.dies ~= nil and #steps >= info.dies
			if info.question == #steps + 1 then
				local fits: { any } = {}
				for i, question in Logic.questions do
					if table.find(people, question.who) then
						table.insert(fits, i)
					end
				end
				step.question = pick(rand, fits)
			end
			table.insert(steps, step)
		end
	end
	return { people = people, steps = steps }
end

-- The sentence for a picture: its text and the marks on the line.
function Logic.sentence(level: number, icon: string, rand: Rand): (string, { Mark }, number)
	local info = Logic.levels[level]
	local text = pick(rand, Logic.sentences[icon])
	local marks: { Mark } = {}
	local gaps: { any } = {}
	local at = 0
	local full = {}
	for token in string.gmatch(text, "%S+") do
		if token == "_" then
			table.insert(gaps, at) -- a phone loves a pause
			at += 1
		else
			local a, b = string.match(token, "^(.-)/(.+)$")
			local words = if a then { a, b :: string } else { token }
			for _, word in words do
				table.insert(full, word)
				table.insert(marks, { time = at * info.beat, word = word, phone = false })
				at += if a and level > 1 then 0.5 else 1
			end
		end
	end
	if info.phones > 0 then
		-- in the pause and between two normal words, never near a real one
		local free: { number } = {}
		for i = 2, #marks - 1 do
			if
				marks[i + 1].time - marks[i].time > info.beat * 0.9
				and marks[i + 1].time - marks[i].time < info.beat * 1.1
			then
				table.insert(free, marks[i].time + info.beat / 2)
			end
		end
		shuffle(rand, free)
		local times: { any } = { gaps[1] * info.beat }
		for i = 1, info.phones - 1 do
			table.insert(times, free[i])
		end
		for _, time in times do
			table.insert(marks, { time = time, word = "", phone = true })
		end
		table.sort(marks, function(p: Mark, q: Mark)
			return p.time < q.time
		end)
	end
	return table.concat(full, " "), marks, at * info.beat
end

-- A press at `time`: which mark, how far away (seconds). nil = nothing there. done = marks that are hit or gone.
function Logic.press(
	marks: { Mark },
	done: { [number]: boolean },
	time: number,
	window: number
): (number?, number)
	local best: number? = nil
	local far: number = math.huge
	for i, mark in marks do
		local off = math.abs(mark.time - time)
		if not done[i] and off <= window and off < far then
			-- a real word wins against a phone
			if not (best and mark.phone and not marks[best].phone) then
				best, far = i, off
			end
		end
	end
	return best, far
end
-- stumbles = presses into nothing or on a phone; one is forgiven
function Logic.passed(words: number, hits: number, stumbles: number): boolean
	return hits - math.max(stumbles - 1, 0) * 0.5 >= words * Logic.SHARE
end

-- The dots on the flip chart, evenly along the line; `step` in units of the shape.
function Logic.dots(icon: string, step: number): { { number } }
	local dots = { Logic.shapes[icon][1] }
	local shape = Logic.shapes[icon]
	for i = 2, #shape do
		local a, b = shape[i - 1], shape[i]
		local long = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		local count = math.max(math.floor(long / step + 0.5), 1)
		for n = 1, count do
			table.insert(dots, { a[1] + (b[1] - a[1]) * n / count, a[2] + (b[2] - a[2]) * n / count })
		end
	end
	return dots
end
-- The pen moved to x, y: how many dots are done now. It may be a bit careless and skip one.
function Logic.trace(dots: { { number } }, done: number, x: number, y: number, reach: number): number
	local moved = true
	while moved do
		moved = false
		for ahead = 1, 2 do
			local dot = dots[done + ahead]
			if dot and (dot[1] - x) ^ 2 + (dot[2] - y) ^ 2 <= reach * reach then
				done += ahead
				moved = true
				break
			end
		end
	end
	return done
end

return Logic
