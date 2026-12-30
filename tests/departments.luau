--!strict
-- Departments, tasks, exams, lift, upgrades and income. Run: lune run tests/departments.luau
local Departments = require("../src/shared/Departments")
local Economy = require("../src/shared/Economy")
local Game = require("../src/shared/Game")
local Goals = require("../src/shared/Goals")
local Places = require("../src/shared/Places")
local Types = require("../src/shared/Types")

local checks, failed = 0, 0
local function check(name: string, ok: boolean)
	checks += 1
	if not ok then
		failed += 1
		print("FAIL " .. name)
	end
end
local clock = 1000
local function apply(state: Types.State, action: any): (Types.State, { [string]: any })
	clock += 1
	local before = state
	local after, effects = Game.apply(state, action, clock)
	local byType: { [string]: any } = {}
	for _, effect in effects do
		byType[effect.type] = effect
	end
	check("no mutation", before == state)
	return after, byType
end

local base = table.clone(Game.new())
base.step, base.chip, base.money = "Done", true, 282
check("no department during the story", Departments.current(Game.new()) == nil)

local s = base :: Types.State
check("goal: new day", Goals.current(s).waypoint == "TimeClock")
s = apply(s, { type = "ClockIn" })

-- every department from the first meeting to the exam
for index, dept in Departments.list do
	if dept.id == "ComSol" then
		continue
	end
	local where = dept.id
	check(where .. " is current", (Departments.current(s) :: any).id == dept.id)
	check(where .. " place exists", Places.get(dept.place) ~= nil)
	local same, refused = apply(s, { type = "StartTask", task = dept.tasks[1].id, level = 1 })
	check(
		where .. " not from another floor",
		same == s and refused.TaskRefused.why == "Elsewhere" or s.place == dept.place
	)
	if s.place ~= dept.place then
		check(where .. " goal is the lift", Goals.current(s).waypoint == "Lift")
		local there, effects = apply(s, { type = "TravelTo", place = dept.place })
		check(
			where .. " lift",
			there.place == dept.place and effects.Teleport.to == dept.place and effects.Teleport.lift
		)
		s = there
	end
	same, refused = apply(s, { type = "StartTask", task = dept.tasks[1].id, level = 1 })
	check(where .. " lead first", same == s and refused.TaskRefused.why == "MeetLead")
	check(where .. " goal is the lead", Goals.current(s).waypoint == dept.id)
	local met, metEffects = apply(s, { type = "Talk", npc = dept.lead })
	check(where .. " met", met.met[dept.id] and metEffects.DepartmentMet ~= nil and not s.met[dept.id])
	s = met
	check(where .. " lead has a welcome", dept.dialog[dept.lead] ~= nil and #dept.dialog[dept.lead][1] > 0)
	local exam = dept.exam :: Departments.Exam
	same, refused = apply(s, { type = "StartTask", task = exam.id, level = 2 })
	check(where .. " exam needs stars", same == s and refused.TaskRefused.why == "Stars")
	check(where .. " three tasks", #dept.tasks == 3)
	for number, job in dept.tasks do
		check(job.id .. " goal", Goals.current(s).waypoint == dept.tasks[number].id)
		check(job.id .. " text", #job.levels == 3 and #job.how >= 2 and #job.how <= 3 and #job.name <= 24)
		for level = 1, 3 do
			local started, startEffects = apply(s, { type = "StartTask", task = job.id, level = level })
			check(`{job.id} level {level} starts`, started.task ~= nil and startEffects.TaskStarted.seed >= 0)
			check(
				"too fast",
				(apply(started, { type = "FinishTask", task = job.id, mistakes = 0 })) == started
			)
			check(
				"junk mistakes",
				(apply(started, { type = "FinishTask", task = job.id, mistakes = -1 })) == started
			)
			check(
				"other task",
				(apply(started, { type = "FinishTask", task = "Nope", mistakes = 0 })) == started
			)
			clock += 100
			local money = started.money
			local done, effects = apply(started, { type = "FinishTask", task = job.id, mistakes = 1 })
			check(
				`{job.id} level {level} pays`,
				done.money == money + effects.TaskDone.money and effects.TaskDone.money > 0
			)
			check("backup line: first mistake is free", effects.TaskDone.stars == 3)
			check("streak", done.streak == started.streak + 1)
			check("next level", Departments.level(done, job.id) == math.min(level + 1, 3))
			check("not running", done.task == nil)
			if level < 3 then
				check(
					"locked level",
					(apply(s, { type = "StartTask", task = job.id, level = level + 1 })).task == nil
				)
			end
			s = done
		end
	end
	check(where .. " exam open", Departments.examOpen(s, dept.id) and Goals.current(s).waypoint == exam.id)
	local running = apply(s, { type = "StartTask", task = exam.id, level = 1 })
	clock += 300
	local lost, lostEffects =
		apply(running, { type = "FinishTask", task = exam.id, mistakes = exam.fail + 2 })
	check(
		where .. " exam can fail",
		not lost.passed[dept.id] and lostEffects.TaskFailed ~= nil and lost.money == running.money
	)
	local won, wonEffects = apply(running, { type = "FinishTask", task = exam.id, mistakes = 0 })
	check(
		where .. " exam passed",
		won.passed[dept.id] and wonEffects.DepartmentPassed ~= nil and wonEffects.TaskDone.stars == 3
	)
	local after = Departments.list[index + 1]
	check(where .. " next", wonEffects.DepartmentPassed.next == (if after then after.id else nil))
	s = won
	check(where .. " tool", Departments.tools(s)[dept.id] == true)
	check(where .. " can be replayed", Game.taskRefusal(s, dept.tasks[1].id, 3) == nil)
end

-- save and load
local loaded = Game.restore(s)
check(
	"restore keeps departments",
	loaded.passed.MSol and loaded.tasks.WallBuilder.level == 3 and loaded.tasks.WallBuilder.stars == 3
)
check("restore on the ground floor", loaded.place == "EF1" and loaded.task == nil)
local junk = Game.restore({
	version = 4,
	step = "Done",
	tasks = { WallBuilder = { level = 99, stars = "x" }, Nope = {} },
	met = 3,
	passed = { X = true },
	upgrades = { Scripts = 1e9 },
})
check(
	"restore junk",
	junk.tasks.WallBuilder.level == 1
		and junk.tasks.Nope == nil
		and next(junk.passed) == nil
		and next(junk.upgrades) == nil
)

-- upgrades and income
for _, upgrade in Economy.upgrades do
	check(
		upgrade.id .. " not before its time",
		(apply(Game.new(), { type = "BuyUpgrade", id = upgrade.id })).money == 0
	)
	local rich = table.clone(s)
	rich.money = 1e15
	local levels = 0
	local last = 0
	while levels < 100 do
		local cost = Game.upgradeCost(rich :: any, upgrade.id)
		local bought = apply(rich, { type = "BuyUpgrade", id = upgrade.id })
		if cost == nil then
			check("max", bought == rich)
			break
		end
		check("cost grows", cost >= last)
		last = cost
		check("paid", rich.money - bought.money == cost)
		rich, levels = bought, levels + 1
	end
	check(upgrade.id .. " max", levels == upgrade.max)
end
local poor = table.clone(s)
poor.money = 1
local _, tooPoor = apply(poor, { type = "BuyUpgrade", id = "Scripts" })
check("not enough", tooPoor.NotEnough.need == Game.upgradeCost(poor :: any, "Scripts"))
check("no income without scripts", Game.earn(poor, 1) == poor)
poor.upgrades = { Scripts = 3 }
local now = poor :: Types.State
for _ = 1, 10 do
	now = Game.earn(now, 0.35)
end
check(
	"income adds up",
	now.money + now.incomeRest > 11.49 and now.money + now.incomeRest < 11.51 and now.money % 1 == 0
)

-- lift
check("closed floor", (apply(base :: any, { type = "TravelTo", place = "EF8First" })).place == "EF1")
check("customer is no floor", (apply(s, { type = "TravelTo", place = "Musterstadt" })) == s)
local open = table.clone(s)
open.place, open.laptop, open.laptopOpen, open.money = "EF1", 1, true, 100
local moved, liftEffects = apply(open :: any, { type = "TravelTo", place = "EF2Top" })
check("open laptop costs a round in the lift too", liftEffects.Jause ~= nil and moved.money == 85)
check(
	"doors",
	Game.door(s, "Department", "MSol", false) == "Chip"
		and Game.door(base :: any, "Department", "Nope", false) == "Unknown"
)
check("coffee", Economy.walkSpeed({ Coffee = 2 }) > 16)
check("rush is one open task", Departments.of(Departments.rush(s)) ~= nil)

-- junk never breaks anything
local random = Random and Random.new(1) or nil
local pool: { any } = {
	"WallBuilder",
	"ExamMSol",
	"MSol",
	"EF2Top",
	"MSolLead",
	"Scripts",
	0,
	1,
	2,
	3,
	-1,
	0.5,
	1e300,
	true,
	{},
}
local kinds = {
	"StartTask",
	"FinishTask",
	"CancelTask",
	"TravelTo",
	"Talk",
	"BuyUpgrade",
	"ClockIn",
	"ClockOut",
	"AcceptTrip",
	"StartDeskFit",
}
local function pick(list: { any }): any
	return list[if random then random:NextInteger(1, #list) else math.random(#list)]
end
local walk = s
for _ = 1, 20000 do
	clock += 20
	local action = {
		type = pick(kinds),
		task = pick(pool),
		level = pick(pool),
		mistakes = pick(pool),
		place = pick(pool),
		npc = pick(pool),
		id = pick(pool),
	}
	walk = Game.apply(walk, action, clock)
	if walk.money < 0 or walk.money % 1 ~= 0 then
		check("money stays whole", false)
		break
	end
	Goals.current(walk)
end
print(`departments: {checks - failed} of {checks} checks passed`)
if failed > 0 then
	require("@lune/process").exit(1)
end
