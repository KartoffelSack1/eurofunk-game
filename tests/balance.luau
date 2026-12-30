--[[ How long does the way to CEO and around the world take? A greedy player plays with the real rules of Game.luau.
    lune run tests/balance.luau [seconds per task, default 75] [share of rounds with 3 stars, default 0.6] [extras]
extras = the player also eats a Leberkässemmel whenever possible and finds a lost thing every third round.
Prints a table. Fails only when a step is far outside of what we want. ]]
local process = require("@lune/process")
local Company = require("../src/shared/Company")
local Departments = require("../src/shared/Departments")
local Economy = require("../src/shared/Economy")
local Game = require("../src/shared/Game")
local LostThings = require("../src/shared/LostThings")
local Projects = require("../src/shared/Projects")

local ROUND = tonumber(process.args[1]) or 75
local PERFECT = tonumber(process.args[2]) or 0.6
local EXTRAS = process.args[3] == "extras"
local WALK = 15 -- between two rounds
local now, seed = 1e6, 7
local start = now
local s: any = Game.restore({ version = 5, step = "Done", money = 300, xp = 100, laptop = 1 })
local function roll(): number
	seed = (seed * 16807) % 2147483647
	return seed / 2147483647
end
local function send(action: any): boolean
	local after = Game.apply(s, action, now)
	local ok = after ~= s
	s = after
	return ok
end
local lastBuy, worst, worstAt = now, 0, 0
local buys = 0
local function bought()
	if now - lastBuy > worst then
		worst, worstAt = now - lastBuy, now
	end
	lastBuy = now
	buys += 1
end
local rounds, tasksMoney = 0, 0
local seconds = ROUND
-- gain of one second of play, for the choice of the next thing to buy
local function speed(state: any): number
	local pay = 0
	for _, dept in Departments.list do
		if Departments.isOpen(state, dept.id) then
			for _, job in dept.tasks do
				pay = math.max(pay, Game.pays(state, job.pay, Departments.level(state, job.id), 3, nil))
			end
		end
	end
	return Game.income(state) + pay * 0.85 / (seconds + WALK)
end
local function shop()
	for _ = 1, 400 do
		local base = speed(s)
		local best, bestScore: any = nil, math.huge
		local function look(action: any, cost: number?)
			if cost == nil then
				return
			end
			local rich = table.clone(s)
			rich.money = 2 ^ 53
			local after = Game.apply(rich, action, now)
			local gain = speed(after) - base
			if after ~= rich and gain > 0 then
				local score = math.max(cost - s.money, 0) / base + cost / gain
				if score < bestScore then
					best, bestScore = { action = action, cost = cost }, score
				end
			end
		end
		look({ type = "BuyUpgrade", id = "Laptop" }, Game.upgradeCost(s, "Laptop"))
		for _, upgrade in Economy.upgrades do
			look({ type = "BuyUpgrade", id = upgrade.id }, Game.upgradeCost(s, upgrade.id))
		end
		local site, cost = Game.nextSite(s)
		if site then
			look({ type = "OpenSite", id = site.id }, cost)
		end
		if best == nil or best.cost > s.money or not send(best.action) then
			return
		end
		bought()
	end
end
local function wait(time: number)
	while time > 0 do
		local step = math.min(time, 5)
		now += step
		s = Game.earn(s, step, now)
		time -= step
		shop()
	end
end
local function play(id: string, level: number, parts: number)
	if not s.clockedIn then
		send({ type = "ClockIn" })
	end
	local home = (Departments.of(id) :: any).place
	if s.place ~= home then
		send({ type = "TravelTo", place = home })
		wait(12)
	end
	if EXTRAS then
		send({ type = "EatSnack", id = "Semmel" })
		for _, thing in if rounds % 3 == 0 then LostThings.list else {} do
			if send({ type = "PickLost", id = thing.id }) then
				break
			end
		end
	end
	if not send({ type = "StartTask", task = id, level = level }) then
		error(`cannot start {id} {level}: {Game.taskRefusal(s, id, level)}`)
	end
	wait(seconds * parts)
	local before = s.money
	local perfect = roll() < PERFECT
	if not send({ type = "FinishTask", task = id, mistakes = if perfect then 1 else parts * 3 }) then
		error("cannot finish " .. id)
	end
	tasksMoney += s.money - before
	rounds += 1
	shop()
	wait(WALK)
	if s.minutes >= Economy.EVENING then
		if s.place ~= "EF1" then
			send({ type = "TravelTo", place = "EF1" })
		end
		send({ type = "ClockOut" })
		wait(20)
	end
end
local rows: { { any } } = {}
local function mark(name: string)
	local levels = {}
	for _, upgrade in Economy.upgrades do
		table.insert(levels, `{string.sub(upgrade.id, 1, 4)}{s.upgrades[upgrade.id] or 0}`)
	end
	table.insert(rows, { name, (now - start) / 3600 })
	print(
		string.format(
			"%5.2f h  %-26s rounds %3d  income %10.0f €/s  bonus x%-6.1f laptop %2d %s",
			(now - start) / 3600,
			name,
			rounds,
			Game.income(s),
			Game.bonus(s),
			s.laptop,
			table.concat(levels, " ")
		)
	)
end

local function department(dept: any)
	if s.place ~= dept.place then
		if not s.clockedIn then
			send({ type = "ClockIn" })
		end
		send({ type = "TravelTo", place = dept.place })
	end
	wait(30)
	send({ type = "Talk", npc = dept.lead })
	-- first every task once, then the next levels, until the exam opens; two rounds more for fun
	local extra = 2
	for turn = 0, 20 do
		local job = dept.tasks[turn % 3 + 1]
		if Departments.examOpen(s, dept.id) then
			extra -= 1
			if extra < 0 then
				break
			end
		end
		play(job.id, Departments.level(s, job.id), 1)
	end
	play(dept.exam.id, 1, 3)
	assert(Departments.isPassed(s, dept.id), dept.id)
	mark(dept.name)
end
for i = 2, Departments.APPRENTICE do
	department(Departments.list[i])
end
for _, project in Projects.list do
	play(project.id, 1, #project.parts)
	if project.id == "ExamFinal" or Departments.rank(s) ~= project.tier then
		mark(Departments.ranks[Departments.rank(s) + 1])
	end
end
department(Departments.get("Board"))
local ceo = now
-- the CEO plays a task about every five minutes and looks at the globe in between
local board = (Departments.get("Board") :: any).tasks
local turn = 0
while s.sites < #Company.sites and now - start < 60 * 3600 do
	local sites = s.sites
	turn += 1
	local job = board[turn % 3 + 1]
	play(job.id, Departments.level(s, job.id), 1)
	wait(200)
	if s.sites > sites and s.sites % 3 == 0 then
		mark(`{s.sites} places`)
	end
	local points = Game.handover(s)
	-- worth it when the legacy at least doubles the factor, or the next place is far away
	if
		points >= Company.LEGACY_LEAST
		and points * Company.LEGACY_EACH >= (1 + s.legacy * Company.LEGACY_EACH)
		and now - ceo > 5400
	then
		if send({ type = "Handover" }) then
			ceo = now
			mark(`handover {s.handovers} (+{points})`)
		end
	end
end
mark("the end")
print(
	string.format(
		"longest wait between two purchases: %.0f min at %.2f h, %d purchases",
		worst / 60,
		(worstAt - start) / 3600,
		buys
	)
)
