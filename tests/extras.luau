--!strict
-- Snacks, lost things and the surprise of the day. Run: lune run tests/extras.luau
local DayEvents = require("../src/shared/DayEvents")
local Departments = require("../src/shared/Departments")
local Economy = require("../src/shared/Economy")
local Game = require("../src/shared/Game")
local LostThings = require("../src/shared/LostThings")
local Shop = require("../src/shared/Shop")
local Snacks = require("../src/shared/Snacks")
local Types = require("../src/shared/Types")

local checks, failed = 0, 0
local function check(name: string, ok: boolean)
	checks += 1
	if not ok then
		failed += 1
		print("FAIL " .. name)
	end
end
local TASK = "WallBuilder" -- three stars up to `three` mistakes
local job = Departments.task(TASK) :: Departments.Task
-- the first day with this event, or a quiet day without a factor for the pay
local function dayOf(id: string): number
	for day = 2, 60 do
		if (DayEvents.ofDay(day) :: DayEvents.Event).id == id then
			return day
		end
	end
	error("no day with " .. id)
end
local QUIET = dayOf("NoMeeting")
local function player(changes: { [string]: any }?): Types.State
	local state: any = Game.new()
	state.step, state.chip, state.clockedIn, state.place = "Done", true, true, "EF2Top"
	state.money, state.laptop, state.day = 1000, 3, QUIET
	state.passed, state.met = { ComSol = true }, { MSol = true }
	state.tasks = { [TASK] = { level = 3, stars = 2, plays = 4 } }
	for key, value in changes or {} do
		state[key] = value
	end
	return state
end
local function find(effects: { Types.Effect }, kind: string): Types.Effect?
	for _, effect in effects do
		if effect.type == kind then
			return effect
		end
	end
	return nil
end
local function play(state: Types.State, mistakes: number, level: number?): (Types.State, Types.Effect, any)
	local running = Game.apply(state, { type = "StartTask", task = TASK, level = level or 1 }, 1000)
	assert(running.task, "the task did not start")
	local after, effects =
		Game.apply(running, { type = "FinishTask", task = TASK, mistakes = mistakes }, 2000)
	return after, find(effects, "TaskDone") :: Types.Effect, effects
end
local function eat(state: Types.State, id: string): Types.State
	local after = Game.apply(state, { type = "EatSnack", id = id }, 1000)
	assert(after.snack, "not eaten: " .. id)
	return after
end
local function near(a: number, b: number): boolean
	return math.abs(a - b) <= 1 + a * 1e-3
end

-- Snacks
local start = player()
local best = Game.pays(start, job.pay, 3, 3, nil)
for _, snack in Snacks.list do
	local price = Game.snackPrice(start, snack.id)
	check(snack.id .. " costs 10 to 20% of the best task", price >= best * 0.09 and price <= best * 0.21)
	check(snack.id .. " texts", #snack.joke <= 60 and utf8.len(snack.what) :: number <= 24)
	if not snack.rare then
		local full = eat(start, snack.id)
		check(snack.id .. " costs its price", full.money == start.money - price)
		check(snack.id .. " lasts", (full.snack :: any).left == snack.tasks)
		local rest = full
		for left = snack.tasks - 1, 0, -1 do
			check(snack.id .. " one at a time", Game.snackRefusal(rest, "Strudel") == "Full")
			local effects
			rest, _, effects = play(rest, 0)
			check(snack.id .. " gets smaller", (if rest.snack then rest.snack.left else 0) == left)
			check(snack.id .. " says when it is gone", (find(effects, "SnackDone") ~= nil) == (left == 0))
		end
	end
end
local plain, plainDone = play(start, 0)
local fed, fedDone = play(eat(start, "Semmel"), 0)
check("Semmel pays 25% more", near(fedDone.money, plainDone.money * 1.25))
check(
	"the price of a snack does not grow with a snack",
	Game.snackPrice(fed, "Semmel") == Game.snackPrice(plain, "Semmel")
)
local _, clever = play(eat(start, "Strudel"), 0)
check("Strudel doubles the XP", clever.xp == plainDone.xp * 2)
check("coffee", near(Game.walkSpeed(eat(start, "Coffee")) * 10, Economy.walkSpeed({}) * 12))
check("nothing from the salad", Game.bonus(eat(start, "Salat"), nil) == Game.bonus(start, nil))
-- the Backup Line catches the first mistake, the Knödel the second one
for made = 0, 4 do
	local _, without = play(start, made)
	local _, with = play(eat(start, "Knoedel"), made)
	check("Backup Line " .. made, without.mistakes == math.max(made - 1, 0))
	check("Backup Line and Knödel " .. made, with.mistakes == math.max(made - 2, 0))
end
local poor = player({ money = 0 })
local same, answer = Game.apply(poor, { type = "EatSnack", id = "Semmel" }, 1)
check("no money, no Semmel", same == poor and (answer[1] :: any).type == "NotEnough")
check("no snack in the story", Game.snackRefusal(player({ step = "GoComSol" }), "Semmel") == "Closed")
check("unknown snack", Game.apply(start, { type = "EatSnack", id = "Seat" }, 1) == start)
check("junk snack", Game.apply(start, { type = "EatSnack", id = {} }, 1) == start)
check("no cake today", Game.snackRefusal(player({ day = 13 }), "Torte") == "NoCake")
check("cake on day 5", Game.snackRefusal(player({ day = 5 }), "Torte") == nil)
check("cake on the birthday", Game.snackRefusal(player({ day = dayOf("Birthday") }), "Torte") == nil)
check("no coffee", Game.snackRefusal(player({ day = dayOf("NoCoffee") }), "Coffee") == "SoldOut")
-- worth it when you play well, a loss when you do not
local _, bad = play(start, 9)
check("a Semmel is lost on one star", Game.snackPrice(start, "Semmel") > bad.money * 0.25 * 3)
local _, top = play(start, 0, 3)
check("a Semmel pays at the best level", Game.snackPrice(start, "Semmel") * 2 < top.money * 0.25 * 3)
-- a CEO lives from the income, and the snack still counts
local all, projects = {}, {}
for _, dept in Departments.list do
	all[dept.id] = true
end
for _, id in { "ExamFinal" } do
	projects[id] = 3
end
for _, project in (require("../src/shared/Projects") :: any).list do
	projects[project.id] = 3
end
local ceo =
	player({ passed = all, projects = projects, upgrades = { Scripts = 50, Teams = 40, DataCentre = 20 } })
check("CEO", Departments.rank(ceo) == 4)
local ceoPay = Game.pays(ceo, 40, 2, 3, nil)
ceo.snack = { id = "Semmel", left = 1 }
check("the Semmel of a CEO", math.abs(Game.pays(ceo, 40, 2, 3, nil) / ceoPay - 1.25) < 0.01)

-- Lost things
check("32 things", LostThings.TOTAL == 32 and #LostThings.floors == 8)
local names: { [string]: boolean } = {}
for _, thing in LostThings.list do
	check(thing.id .. " is new", not names[thing.name])
	names[thing.name] = true
	check(thing.id .. " texts", #thing.name <= 28 and #thing.joke <= 62)
	check(thing.id .. " picture", #thing.shapes >= 3)
	for _, shape in thing.shapes do
		local color = string.match(shape.color, "^#%x%x%x%x%x%x$")
		check(thing.id .. " shape", color ~= nil and shape.w > 0 and shape.h > 0)
	end
end
for _, floor in LostThings.floors do
	check(floor.place .. " hint", #floor.hint <= 56)
end
local finder = player()
local money, floors = finder.money, 0
check("not on this floor", Game.apply(finder, { type = "PickLost", id = "EF11" }, 1) == finder)
check("unknown thing", Game.apply(finder, { type = "PickLost", id = "EF2Top5" }, 1) == finder)
check(
	"not during a task",
	Game.apply(player({ task = {} }), { type = "PickLost", id = "EF2Top1" }, 1).lost.EF2Top1 == nil
)
check(
	"not in the story",
	Game.apply(player({ step = "GoComSol" }), { type = "PickLost", id = "EF2Top1" }, 1).lost.EF2Top1 == nil
)
check(
	"a find pays one task of level 1",
	near(Game.lostPay(finder), Game.pays(finder, job.pay, 1, 3, nil))
		or Game.lostPay(finder) < Game.pays(finder, job.pay, 2, 3, nil)
)
for i, thing in LostThings.list do
	finder = table.clone(finder)
	finder.place = thing.place :: any
	local pay = Game.lostPay(finder)
	local after, effects = Game.apply(finder, { type = "PickLost", id = thing.id }, 1)
	local found = find(effects, "LostFound") :: any
	check(thing.id .. " found", found ~= nil and found.count == i and found.money == pay)
	check(thing.id .. " pays", after.money == money + pay)
	check(thing.id .. " only once", Game.apply(after, { type = "PickLost", id = thing.id }, 1) == after)
	floors += if found.floor then 1 else 0
	check("floor " .. i, found.floor == (i % 4 == 0) and found.all == (i == 32))
	local expect = 1 + floors * 0.02 + (if i == 32 then 0.1 else 0)
	check("factor " .. i, math.abs(LostThings.factor(after) - expect) < 1e-9)
	finder, money = after, after.money
end

-- Surprise of the day
check(
	"no surprise on day 1",
	DayEvents.ofDay(1) == nil and DayEvents.today(player({ step = "GoHome" })) == nil
)
for day = 2, 2000 do
	check("no repeat on day " .. day, DayEvents.ofDay(day) ~= DayEvents.ofDay(day + 1))
end
local seen, count = {}, 0
for day = 2, #DayEvents.list + 1 do
	local event = DayEvents.ofDay(day) :: DayEvents.Event
	count += if seen[event.id] then 0 else 1
	seen[event.id] = true
	local words = DayEvents.effect(event)
	check(event.id .. " has an effect", #words > 0 and #words <= 44)
	check(event.id .. " texts", utf8.len(event.title) :: number <= 34 and #event.joke <= 60)
	check(event.id .. " has a sign", #event.signs > 0)
end
check("every event comes", count == #DayEvents.list and count == 14)
local function on(id: string): Types.State
	return player({ day = dayOf(id) })
end
local function pay(state: Types.State, level: number): number
	local rush = Departments.rush(state) == TASK
	return Game.pays(state, 1000, level, 3, TASK) / (if rush then Economy.RUSH else 1)
end
local base = player({ day = dayOf("NoMeeting") })
check("network", near(pay(on("Network"), 1), pay(base, 1) * 1.1))
check("labels", near(pay(on("Labels"), 3), pay(base, 3) * 1.2) and near(pay(on("Labels"), 2), pay(base, 2)))
check(
	"updates",
	near(pay(on("Updates"), 1), pay(base, 1) * 1.25) and near(pay(on("Updates"), 3), pay(base, 3))
)
check("half price", near(Game.snackPrice(on("Leberkaese"), "Semmel"), Game.snackPrice(base, "Semmel") / 2))
check("broken machine", near(Game.walkSpeed(on("NoCoffee")) * 10, 144))
check("double XP", ((select(2, play(on("Fenstertag"), 0))) :: any).xp == plainDone.xp * 2)
check("double finds", near(Game.lostPay(on("Cleaning")), Game.lostPay(base) * 2))
check("clock-out", Game.dayBonus(base) == 2 * Economy.DAY_BONUS)
check("text", DayEvents.effect(DayEvents.ofDay(dayOf("NoCoffee")) :: any) == "Tasks pay +10%, walking -10%")
local home = player({ clockedIn = false, place = "EF1", day = 4 })
local morning, news = Game.apply(home, { type = "ClockIn" }, 1)
check(
	"the morning card",
	morning.day == 5 and (find(news, "NewDay") :: any).event == (DayEvents.ofDay(5) :: any).id
)

-- the phone shows factors that multiply to the real bonus, with everything together
for _, id in { "Network", "Labels", "NoCoffee" } do
	local rich = player({
		day = dayOf(id),
		snack = { id = "Semmel", left = 2 },
		lost = finder.lost,
		sites = 24,
		streak = 3,
	})
	local product = 1
	for _, one in Shop.factors(rich) do
		product *= one.factor
	end
	check("factors " .. id, math.abs(product - Game.bonus(rich, nil)) < 1e-9)
end

-- Saving
local kept =
	Game.restore(player({ snack = { id = "Semmel", left = 2 }, lost = { EF11 = true, EF8Top4 = true } }))
check("snack is saved", kept.snack ~= nil and kept.snack.id == "Semmel" and kept.snack.left == 2)
check("finds are saved", LostThings.count(kept) == 2 and kept.lost.EF8Top4)
local junk = Game.restore({
	version = 6,
	step = "Done",
	snack = { id = "Semmel", left = 99 },
	lost = { Sofa = true, EF12 = 1 },
})
check("junk is not", junk.snack == nil and LostThings.count(junk) == 0)
local old: any = player()
old.version, old.snack, old.lost = 5, nil, nil
local loaded = Game.restore(old)
check(
	"an old save",
	loaded.version == 6 and next(loaded.lost) == nil and loaded.snack == nil and loaded.money == 1000
)

print(`extras: {checks - failed} of {checks} checks passed`)
if failed > 0 then
	require("@lune/process").exit(1)
end
