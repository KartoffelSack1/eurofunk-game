--!strict
--[[
Rules of Hot Phones: callers wait on lines, every call belongs to one desk. Pure module, time comes in through step().
Desks: hardware, network, software, accounts and the lever for everything that is frozen.
Level 3: a system breaks (calls with `outage`), the sign "We know about it" answers all of them; one VIP changes his mind.
]]
export type Call = {
	id: number,
	text: string,
	desk: string,
	outage: boolean,
	vip: { { text: string, desk: string } }?, -- what comes after "No, wait"
	mood: number, -- 1 = calm .. 0 = hangs up
	waited: number, -- seconds
	held: boolean, -- in the hand of the player
	wrong: number, -- times at a wrong desk
}
export type Event = { kind: string, line: number, call: Call } -- arrive, gone, known
export type Session = {
	level: number,
	desks: { string },
	system: string?, -- what breaks
	queue: { Call },
	lines: { Call? },
	next: number, -- the next call of the queue
	gap: number, -- seconds until it may come
	done: number,
	streak: number,
	sign: boolean,
	music: number, -- seconds it still plays
	rest: number, -- seconds until it may play again
}
export type Level = {
	desks: number, -- without the lever
	lever: boolean,
	calls: number,
	lines: number,
	patience: number?, -- seconds
	gap: number,
	pair: number, -- every so many calls two phones ring at once
	outage: number, -- calls about the broken system
}

local Logic = {}

Logic.levels = {
	{ desks = 3, lever = false, calls = 10, lines = 2, patience = nil, gap = 1.6, pair = 0, outage = 0 },
	{ desks = 4, lever = true, calls = 15, lines = 3, patience = 15, gap = 2.4, pair = 3, outage = 0 },
	{ desks = 4, lever = true, calls = 19, lines = 3, patience = 15, gap = 2.2, pair = 4, outage = 8 },
} :: { Level }
Logic.MUSIC, Logic.MUSIC_REST = 6, 20
Logic.FLOW = 5 -- calls in a row
Logic.OUTAGE_FROM = 6 -- the call with which it starts

-- What people say. Every line names the thing that belongs to its desk.
Logic.texts = {
	hardware = {
		"The screen is black. The wall behind it is fine.",
		"The mouse is dead. The computer one.",
		"There is coffee in my keyboard. A lot of coffee.",
		"The printer eats paper. It looks happy.",
		"My headset has only one ear. I have two.",
		"The key E is gone. H lp m , pl as .",
		"The monitor wobbles. I put a sandwich under it.",
		"The docking station smells warm.",
		"The laptop lid does not close. There was a pen.",
		"My chair rolled over the charging cable.",
		"The webcam shows only my forehead. It hangs loose.",
		"The battery is empty after one song.",
		"The mouse wheel turns, but only backwards.",
		"The fan of my computer sounds like a tractor.",
		"I dropped the desk phone into the soup.",
		"The space bar is stuck. ItlookslikethisI'mafraid.",
	},
	network = {
		"The WLAN ends exactly at my desk.",
		"No internet in the kitchen. The toaster is sad.",
		"The network cable is too short for my new desk.",
		"The WLAN has five bars and does nothing.",
		"The internet is slow. I watched a picture arrive.",
		"The VPN throws me out every time I sneeze.",
		"The whole room is offline. We talk to each other now.",
		"Is the internet full? It does not let me in.",
		"The network socket fell out of the wall.",
		"My connection breaks when the lift moves.",
		"The WLAN is only good in the bathroom.",
		"Somebody took the network cable to tie a parcel.",
		"The VPN connects me, but to where?",
		"No connection at the meeting table. Only at the plant.",
		"The guest WLAN is faster than ours. I am jealous.",
	},
	software = {
		"Excel says no. Just: no.",
		"The update wants an update.",
		"All my letters are now in a funny font.",
		"The program speaks Finnish since today.",
		"The browser has 214 tabs. Where is the first one?",
		"My window is so small that I lost it.",
		"The app asks me to rate it. During work.",
		"The spell checker corrects my name to 'Potato'.",
		"I need the drawing program. The free one draws only cats.",
		"Everything on the page is upside down in the PDF.",
		"The table calculates 2 + 2 = 22.",
		"The toolbar is gone. I only looked at it.",
		"A new version is installed. Where is the button?",
		"The program opens my file, but as poetry.",
		"Can you install a program that does my Mondays?",
	},
	accounts = {
		"I forgot my password. It was a good one.",
		"My account is locked. I only tried nine times.",
		"My new password must not be 'password'? Since when?",
		"I got married. My user name did not.",
		"The new colleague needs an account. He starts yesterday.",
		"The login does not believe that I am me.",
		"I may read the folder, but not write in it.",
		"My password expired. So did my patience.",
		"I wrote my password on a cake. It is gone.",
		"I have no rights for the project folder.",
		"The login asks for my first pet. I had a stone.",
		"My user name has a typo. I am 'Hnas' now.",
		"Please unlock me. I am locked out after lunch.",
		"I have two accounts. They do not like each other.",
		"The login wants a second factor. I have only one face.",
	},
	lever = {
		"The computer is frozen. I gave it a blanket.",
		"Everything is frozen. Even the mouse arrow.",
		"The picture is frozen since breakfast.",
		"The laptop is frozen. It was on for 214 days.",
		"My computer is frozen in the middle of a wor",
		"The coffee machine display is frozen. Hurry.",
		"The meeting room tablet is frozen. So is the meeting.",
		"It is frozen. No, I have never switched it off.",
		"The door display is frozen at 'Good morning'.",
		"The projector is frozen on slide one of ninety.",
		"The tablet is frozen. I pressed all the corners.",
		"Frozen. Completely frozen. And I did nothing.",
	},
} :: { [string]: { string } }

-- One of them breaks at level 3. Every text names it, the other texts never do.
Logic.outages = {
	{
		name = "Calendar",
		texts = {
			"The calendar is empty. Am I on holiday?",
			"The calendar does not open. Do I have a meeting?",
			"My calendar says it is no day at all.",
			"No calendar here. We all just stand around.",
			"The calendar is down. When is lunch?",
			"Did somebody delete the calendar?",
			"The calendar only shows a sad face.",
			"I miss my calendar. And three meetings.",
		},
	},
	{
		name = "Mail",
		texts = {
			"I get no mail. Does nobody like me?",
			"The mail does not work. I sent you a mail about it.",
			"No mail since nine. It is wonderful. Is it broken?",
			"The mail is down. Should I use a pigeon?",
			"My mail inbox is just white.",
			"The mail does not send. My joke gets cold.",
			"Is the mail broken or is it Sunday?",
			"The mail turns and turns and turns.",
		},
	},
	{
		name = "Canteen menu",
		texts = {
			"The canteen menu does not load. This is serious.",
			"No canteen menu today. People get nervous.",
			"The canteen menu is blank. Is it soup?",
			"The canteen menu is down. Tell me it is Schnitzel.",
			"I cannot see the canteen menu. I can smell it.",
			"The canteen menu shows an error. With salad?",
			"Where is the canteen menu? My whole team asks.",
			"The canteen menu is gone. Morale too.",
		},
	},
	{
		name = "Time sheet",
		texts = {
			"The time sheet is down. Do I still work here?",
			"The time sheet does not open. So I am at home?",
			"My time sheet says I started in 1970.",
			"No time sheet. Time does not exist any more.",
			"The time sheet is blank. I was here. Ask the plant.",
			"The time sheet shows an error since eight.",
			"Is the time sheet broken for everybody?",
			"The time sheet swallowed my Friday.",
		},
	},
	{
		name = "Intranet",
		texts = {
			"The intranet is down. How do I find the news?",
			"The intranet does not load. It is so quiet.",
			"No intranet here. Who has birthday today?",
			"The intranet shows only a small grey box.",
			"The intranet is gone. Did we move?",
			"I click on the intranet and nothing happens.",
			"The intranet says 'soon'. When is soon?",
			"Is the intranet on holiday?",
		},
	},
}
Logic.vips = {
	{
		{ text = "My screen is too small for my ideas.", desk = "hardware" },
		{ text = "No, wait. The screen is fine. It is my password.", desk = "accounts" },
		{ text = "No, wait! Password found. The WLAN is too slow.", desk = "network" },
	},
	{
		{ text = "The internet is too loud.", desk = "network" },
		{ text = "No, wait. The keyboard is loud. A new one, please.", desk = "hardware" },
		{ text = "No, wait! I like the keyboard. Excel is the problem.", desk = "software" },
	},
	{
		{ text = "I want a longer password than everybody else.", desk = "accounts" },
		{ text = "No, wait. I want the program with the pie charts.", desk = "software" },
	},
	{
		{ text = "My program needs more gold colour.", desk = "software" },
		{ text = "No, wait. The mouse needs more gold. The computer one.", desk = "hardware" },
	},
	{
		{ text = "I need WLAN in the sauna. Do not ask.", desk = "network" },
		{ text = "No, wait. First unlock my account. I tried 'Boss1'.", desk = "accounts" },
		{ text = "No, wait! I am in. Now the tablet is frozen.", desk = "lever" },
	},
}
Logic.desks = { "hardware", "network", "software", "accounts" }

local function pick(next: () -> number, from: number, to: number): number
	return math.min(math.floor(next() * (to - from + 1)) + from, to)
end
local function shuffle<T>(next: () -> number, list: { T })
	for i = #list, 2, -1 do
		local k = pick(next, 1, i)
		list[i], list[k] = list[k], list[i]
	end
end

-- avoid = texts of the last round, they come only when nothing else is left
function Logic.deal(level: number, next: () -> number, avoid: { [string]: boolean }?): Session
	local info = Logic.levels[level]
	local desks = table.clone(Logic.desks)
	while #desks > info.desks do
		table.remove(desks, pick(next, 1, #desks))
	end
	if info.lever then
		table.insert(desks, "lever")
	end
	local decks: { [string]: { string } } = {}
	for _, desk in desks do
		local deck = table.clone(Logic.texts[desk])
		shuffle(next, deck)
		if avoid then
			local fresh: { string }, old: { string } = {}, {}
			for _, text in deck do
				table.insert(if avoid[text] then old else fresh, text)
			end
			deck = table.move(fresh, 1, #fresh, #old + 1, old)
		end
		decks[desk] = deck -- taken from the end
	end
	local queue: { Call } = {}
	local function add(text: string, desk: string): Call
		local call: Call = {
			id = #queue + 1,
			text = text,
			desk = desk,
			outage = false,
			vip = nil,
			mood = 1,
			waited = 0,
			held = false,
			wrong = 0,
		}
		table.insert(queue, call)
		return call
	end
	local outage = if info.outage > 0 then Logic.outages[pick(next, 1, #Logic.outages)] else nil
	local outageTexts: { string } = if outage then table.clone(outage.texts) else {}
	shuffle(next, outageTexts)
	local vipAt = if info.outage > 0 then pick(next, 3, 4) else 0
	-- the desks come in rounds, so nobody sits around for long
	local bag: { string } = {}
	local last = ""
	local normal = 0
	for index = 1, info.calls do
		local since = index - Logic.OUTAGE_FROM
		-- two of three calls while the system is down
		if outage and since >= 0 and since % 4 ~= 2 and #outageTexts > 8 - info.outage then
			local call = add(table.remove(outageTexts) :: string, "software")
			call.outage = true
			continue
		end
		if index == vipAt then
			local story = Logic.vips[pick(next, 1, #Logic.vips)]
			local call = add(story[1].text, story[1].desk)
			call.vip = {}
			for k = 2, #story do
				table.insert(call.vip :: any, story[k])
			end
			continue
		end
		if #bag == 0 then
			bag = table.clone(desks)
			shuffle(next, bag)
			if bag[#bag] == last and #bag > 1 then
				bag[1], bag[#bag] = bag[#bag], bag[1]
			end
		end
		local desk = table.remove(bag) :: string
		last = desk
		normal += 1
		add(table.remove(decks[desk]) :: string, desk)
	end
	local lines: { Call? } = {}
	return {
		level = level,
		desks = desks,
		system = if outage then outage.name else nil,
		queue = queue,
		lines = lines,
		next = 1,
		gap = 0.4,
		done = 0,
		streak = 0,
		sign = false,
		music = 0,
		rest = 0,
	}
end

function Logic.over(s: Session): boolean
	return s.done >= #s.queue
end
function Logic.flow(s: Session): boolean
	return s.streak >= Logic.FLOW
end
function Logic.lineOf(s: Session, call: Call): number?
	for line = 1, Logic.levels[s.level].lines do
		if s.lines[line] == call then
			return line
		end
	end
	return nil
end
local function freeLine(s: Session): number?
	-- the one in the middle first
	local many = Logic.levels[s.level].lines
	for _, line in if many == 3 then { 2, 1, 3 } else { 1, 2 } do
		if not s.lines[line] then
			return line
		end
	end
	return nil
end
local function close(s: Session, line: number)
	s.lines[line] = nil
	s.done += 1
end

function Logic.step(s: Session, delta: number): { Event }
	local info = Logic.levels[s.level]
	local events: { Event } = {}
	s.music = math.max(s.music - delta, 0)
	s.rest = math.max(s.rest - delta, 0)
	for line = 1, info.lines do
		local call = s.lines[line]
		if not call or call.held then
			continue
		end
		call.waited += delta
		if s.sign and call.outage then
			-- reads the sign and hangs up happily
			if call.waited > 0.9 then
				close(s, line)
				s.streak += 1
				table.insert(events, { kind = "known", line = line, call = call })
			end
			continue
		end
		if info.patience and s.music <= 0 then
			call.mood -= delta / info.patience * (if Logic.flow(s) then 0.8 else 1) * (if call.outage
				then 1.5
				else 1)
			if call.mood <= 0 then
				close(s, line)
				s.streak = 0
				table.insert(events, { kind = "gone", line = line, call = call })
			end
		end
	end
	s.gap -= delta
	while s.gap <= 0 do
		local call = s.queue[s.next]
		local line = freeLine(s)
		if not call or not line then
			break
		end
		s.lines[line] = call
		s.next += 1
		local twice = info.pair > 0 and s.next % info.pair == 0
		s.gap = if twice then 0 elseif s.sign and call.outage then 0.7 else info.gap
		table.insert(events, { kind = "arrive", line = line, call = call })
		if not twice then
			break
		end
	end
	return events
end

-- "ok", "wrong", or "changed": the VIP has a new idea first.
function Logic.give(s: Session, line: number, desk: string): string
	local call = s.lines[line]
	if not call then
		return "none"
	end
	if Logic.change(call) then
		return "changed"
	end
	if call.desk ~= desk then
		call.wrong += 1
		call.mood = math.max(call.mood, 0.45)
		s.streak = 0
		return "wrong"
	end
	close(s, line)
	s.streak += 1
	return "ok"
end
-- The VIP says "No, wait". False when he has said everything.
function Logic.change(call: Call): boolean
	local vip = call.vip
	if not vip or #vip == 0 then
		return false
	end
	local new = table.remove(vip, 1) :: any
	call.text, call.desk = new.text, new.desk
	call.mood = math.max(call.mood, 0.6)
	return true
end
-- "ok": something is down and people have already called about it. "early": nobody has a common problem.
function Logic.hang(s: Session): string
	if s.sign then
		return "none"
	end
	for index = 1, s.next - 1 do
		if s.queue[index].outage then
			s.sign = true
			for line = 1, Logic.levels[s.level].lines do
				local call = s.lines[line]
				if call and call.outage then
					call.waited = 0.2 * line
				end
			end
			return "ok"
		end
	end
	s.streak = 0
	return "early"
end
-- Hold music calms everybody who waits.
function Logic.play(s: Session): boolean
	if s.rest > 0 then
		return false
	end
	s.music, s.rest = Logic.MUSIC, Logic.MUSIC_REST
	for line = 1, Logic.levels[s.level].lines do
		local call = s.lines[line]
		if call then
			call.mood = math.min(call.mood + 0.3, 1)
		end
	end
	return true
end

return Logic
