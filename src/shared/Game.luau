--!strict
-- Pure game rules: state + action -> new state + effects. Never mutates, never errors on junk.
local Company = require("./Company")
local Departments = require("./Departments")
local DayEvents = require("./DayEvents")
local Economy = require("./Economy")
local LostThings = require("./LostThings")
local Places = require("./Places")
local Projects = require("./Projects")
local Snacks = require("./Snacks")
local Steps = require("./Steps")
local Types = require("./Types")

type State = Types.State
type Trip = Types.Trip
type StepId = Types.StepId
type Action = Types.Action
type Effect = Types.Effect
-- Gets its own shallow copy of the state. Returns false when the action is not allowed.
type Handler = (state: State, action: Action, now: number, effects: { Effect }) -> boolean

local Game = {}
Game.VERSION = 6

local CALL_PLACE = "OldOak"
local CALL_UNIT = "Fire"
local UNITS: { [string]: boolean } = { Fire = true, Ambulance = true, Police = true }
local DEVICES: { [string]: boolean } = { Radio = true, Phone = true }

function Game.new(): State
	return {
		version = Game.VERSION,
		money = 0,
		xp = 0,
		step = "MeetFrontDesk",
		place = "EF1",
		laptop = 0,
		deskFitLevel = 1,
		deskFitStars = 0,
		deskFitStartedAt = 0,
		deskFitPlaying = 0,
		chip = false,
		clockedIn = false,
		day = 1,
		minutes = Economy.DAY_START,
		flurfunkHeard = 0,
		laptopOpen = false,
		jausen = 0,
		trip = nil,
		met = {},
		passed = {},
		tasks = {},
		task = nil,
		streak = 0,
		dayEarned = 0,
		upgrades = {},
		projects = {},
		sites = 0,
		legacy = 0,
		handovers = 0,
		runEarned = 0,
		boostUntil = 0,
		savedAt = 0,
		incomeRest = 0,
		snack = nil,
		lost = {},
		settings = { music = 0.5, sfx = 0.8, reducedMotion = false },
	}
end

local MOST = 2 ^ 53 -- more money than this is no longer exact

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function isWhole(value: any, low: number, high: number): boolean
	return isFinite(value) and value % 1 == 0 and value >= low and value <= high
end

local function emit(effects: { Effect }, effect: Effect)
	table.insert(effects, effect)
end

local function goTo(state: State, step: StepId, effects: { Effect })
	-- Nothing left to buy: do not ask for it.
	if step == "BuyLaptop" and state.laptop >= 1 then
		step = Steps.next(step)
	end
	state.step = step
	emit(effects, { type = "StepChanged", step = step })
end

local function leave(state: State, step: StepId, effects: { Effect })
	if state.step == step then
		goTo(state, Steps.next(step), effects)
	end
end

local function reward(state: State, money: number, xp: number, reason: string, effects: { Effect })
	state.money = math.min(state.money + money, MOST)
	state.xp += xp
	if Departments.isPassed(state, "Board") then
		state.runEarned = math.min(state.runEarned + money, MOST)
	end
	emit(effects, { type = "Reward", money = money, xp = xp, reason = reason })
end

local function spend(state: State, minutes: number)
	state.minutes = math.min(state.minutes + minutes, Economy.DAY_END)
end

local function stopDeskFit(state: State)
	state.deskFitPlaying = 0
	state.deskFitStartedAt = 0
end

-- A private copy of the running trip, but only while it is at the given step.
local function editTrip(state: State, step: StepId): Trip?
	local trip = state.trip
	if trip == nil or state.place ~= "Musterstadt" or Steps.ofTrip(trip) ~= step then
		return nil
	end
	local copy = table.clone(trip)
	copy.parts = table.clone(trip.parts)
	copy.cables = table.clone(trip.cables)
	copy.devices = table.clone(trip.devices)
	state.trip = copy
	return copy
end

local function mistake(trip: Trip, what: string, effects: { Effect })
	trip.mistakes += 1
	emit(effects, { type = "Mistake", what = what })
end

-- Leaving the room with an unlocked laptop costs a round of Jause. Never blocks anything.
local function jause(state: State, effects: { Effect })
	if state.laptopOpen then
		local cost = Economy.jauseCost(state.money)
		state.money -= cost
		state.jausen += 1
		state.laptopOpen = false
		spend(state, Economy.JAUSE_MINUTES)
		emit(effects, { type = "Jause", cost = cost })
	end
end

local handlers: { [string]: Handler } = {}

function handlers.Talk(state, action, _now, effects)
	if state.step == "MeetFrontDesk" and action.npc == "FrontDesk" then
		state.chip = true
		emit(effects, { type = "ChipReceived" })
		leave(state, "MeetFrontDesk", effects)
		return true
	elseif state.step == "GoComSol" and action.npc == "ComSolLead" then
		leave(state, "GoComSol", effects)
		return true
	end
	local dept = Departments.current(state)
	if dept and dept.lead == action.npc and dept.place == state.place and not state.met[dept.id] then
		state.met = table.clone(state.met)
		state.met[dept.id] = true
		emit(effects, { type = "DepartmentMet", dept = dept.id })
		return true
	end
	return false
end

-- The first time it is a story step, later it starts another day in free play.
function handlers.ClockIn(state, _action, _now, effects)
	if state.clockedIn or not state.chip or state.place ~= "EF1" then
		return false
	end
	if state.step == "Done" then
		state.day += 1
	elseif state.step ~= "ClockIn" then
		return false
	end
	state.clockedIn = true
	state.minutes = Economy.DAY_START
	state.dayEarned = 0
	local event = DayEvents.today(state)
	if event then
		emit(effects, { type = "NewDay", day = state.day, event = event.id })
	end
	leave(state, "ClockIn", effects)
	return true
end

-- True when the terminal takes the chip for going home. In free play a day needs some work in it,
-- or clocking in and out all day would be the best paid job in the house.
function Game.canClockOut(state: State): boolean
	if not state.clockedIn or state.place ~= "EF1" then
		return false
	end
	return state.step == "ClockOut" or (state.step == "Done" and state.minutes > Economy.DAY_START)
end

-- What clocking out pays now. The Golden Headset of First Level Support doubles it.
function Game.dayBonus(state: State): number
	local share = Economy.DAY_BONUS + state.dayEarned * Economy.DAY_SHARE
	local bonus = math.floor(share * DayEvents.factor(state, "dayEnd"))
	return if Departments.isPassed(state, "FirstLevel") then bonus * 2 else bonus
end

function handlers.ClockOut(state, _action, _now, effects)
	if not Game.canClockOut(state) then
		return false
	end
	stopDeskFit(state)
	state.clockedIn = false
	local bonus = Game.dayBonus(state)
	state.money += bonus
	emit(effects, { type = "DayDone", day = state.day, money = bonus })
	leave(state, "ClockOut", effects)
	return true
end

function handlers.StartDeskFit(state, action, now)
	local here = Steps.index(state.step) or 0
	local first = Steps.index("DeskFit") or 0
	if here < first or state.place ~= "EF1" or not isWhole(action.level, 1, state.deskFitLevel) then
		return false
	end
	state.deskFitPlaying = action.level
	state.deskFitStartedAt = now
	state.laptopOpen = state.laptop >= 1
	return true
end

function handlers.FinishDeskFit(state, action, now, effects)
	local level = state.deskFitPlaying
	if
		level == 0
		or action.level ~= level
		or not isWhole(action.mistakes, 0, Economy.DESKFIT_MAX_MISTAKES)
		or now - state.deskFitStartedAt < Economy.DESKFIT_MIN_SECONDS
	then
		return false
	end
	stopDeskFit(state)
	local stars = Economy.deskFitStars(action.mistakes)
	state.deskFitStars = math.max(state.deskFitStars, stars)
	if level == state.deskFitLevel then
		state.deskFitLevel = math.min(level + 1, Economy.MAX_DESKFIT_LEVEL)
	end
	local pay = Economy.deskFitPay(level, state.laptop)
	if state.step == "DeskFit" and level == 1 then
		pay = Economy.FIRST_DESKFIT_PAY
	end
	reward(state, pay, Economy.DESKFIT_XP, "DeskFit", effects)
	spend(state, Economy.DESKFIT_MINUTES)
	emit(effects, { type = "Stars", stars = stars, what = "DeskFit" })
	leave(state, "DeskFit", effects)
	return true
end

function handlers.CancelDeskFit(state)
	if state.deskFitPlaying == 0 then
		return false
	end
	stopDeskFit(state)
	return true
end

-- The price of the next level now. nil at the top. The Label Maker of IT Core makes everything cheaper.
function Game.upgradeCost(state: State, id: string): number?
	local cost = if id == "Laptop"
		then Economy.laptopCost(state.laptop)
		else Economy.upgradeCost(id, state.upgrades[id] or 0)
	if cost == nil then
		return nil
	end
	local factor = (if Departments.isPassed(state, "ITCore") then 0.9 else 1)
		* (1 - Company.perk(state.sites, "Cost"))
	return if factor < 1 then math.ceil(cost * factor) else cost
end

-- How many levels the money is enough for, at most `count`, and their real price together.
function Game.bulk(state: State, id: string, count: number): (number, number)
	local after = table.clone(state)
	after.upgrades = table.clone(state.upgrades)
	local levels, sum = 0, 0
	while levels < count do
		local cost = Game.upgradeCost(after, id)
		if cost == nil or sum + cost > state.money then
			break
		end
		sum += cost
		levels += 1
		if id == "Laptop" then
			after.laptop += 1
		else
			after.upgrades[id] = (after.upgrades[id] or 0) + 1
		end
	end
	return levels, sum
end

-- Everything that can be bought except the laptop.
function Game.upgradeOpen(state: State, id: string): boolean
	local upgrade = Economy.upgrade(id)
	if upgrade == nil then
		return false
	end
	local passed = 0
	for _, dept in Departments.list do
		passed += if Departments.isPassed(state, dept.id) then 1 else 0
	end
	return passed >= upgrade.opensAt and Departments.rank(state) >= (upgrade.rank or 0)
end

local function buyOther(state: State, action: Action, count: number, effects: { Effect }): boolean
	if Economy.upgrade(action.id) == nil or not Game.upgradeOpen(state, action.id) then
		return false
	end
	local level = state.upgrades[action.id] or 0
	local cost = Game.upgradeCost(state, action.id)
	if cost == nil then
		return false
	end
	if state.money < cost then
		emit(effects, { type = "NotEnough", need = cost })
		return false
	end
	local levels, sum = Game.bulk(state, action.id, count)
	state.money -= sum
	state.upgrades = table.clone(state.upgrades)
	state.upgrades[action.id] = level + levels
	emit(effects, {
		type = "UpgradeBought",
		id = action.id,
		level = level + levels,
		count = if levels > 1 then levels else nil,
	})
	return true
end

-- count (optional): buys as many levels as the money is enough for, up to this many.
function handlers.BuyUpgrade(state, action, _now, effects)
	local count: number = if action.count == nil then 1 else action.count :: any
	if not isWhole(count, 1, Economy.MAX_BULK) then
		return false
	end
	if action.id ~= "Laptop" then
		return buyOther(state, action, count, effects)
	end
	local cost = Game.upgradeCost(state, "Laptop")
	if cost == nil then
		return false
	end
	if state.money < cost then
		emit(effects, { type = "NotEnough", need = cost })
		return false
	end
	local levels, sum = Game.bulk(state, "Laptop", count)
	state.money -= sum
	if state.laptop == 0 then
		state.laptopOpen = true
	end
	state.laptop += levels
	emit(effects, {
		type = "UpgradeBought",
		id = "Laptop",
		level = state.laptop,
		count = if levels > 1 then levels else nil,
	})
	leave(state, "BuyLaptop", effects)
	return true
end

function handlers.LockLaptop(state, _action, _now, effects)
	if not state.laptopOpen or state.place ~= "EF1" then
		return false
	end
	state.laptopOpen = false
	emit(effects, { type = "LaptopLocked" })
	return true
end

function handlers.HearFlurfunk(state, _action, _now, effects)
	if state.place ~= "EF1" then
		return false
	end
	jause(state, effects)
	state.flurfunkHeard += 1
	spend(state, Economy.FLURFUNK_MINUTES)
	emit(effects, { type = "Flurfunk", index = state.flurfunkHeard })
	leave(state, "HearFlurfunk", effects)
	return true
end

function handlers.AcceptTrip(state, _action, now, effects)
	if (state.step ~= "LoadVan" and state.step ~= "Done") or state.trip ~= nil or state.place ~= "EF1" then
		return false
	end
	stopDeskFit(state)
	jause(state, effects)
	state.trip = {
		parts = {},
		cables = {},
		devices = {},
		answered = false,
		located = false,
		dispatched = false,
		mistakes = 0,
		startedAt = now,
		stars = 0,
	}
	state.place = "Musterstadt"
	emit(effects, { type = "Teleport", to = "Musterstadt" })
	leave(state, "LoadVan", effects)
	return true
end

function handlers.PlacePart(state, action, _now, effects)
	local trip = editTrip(state, "BuildDesk")
	if trip == nil or table.find(Steps.partOrder, action.part) == nil or trip.parts[action.part] then
		return false
	end
	for _, part in Steps.partOrder do
		if not trip.parts[part] then
			if part ~= action.part then
				mistake(trip, "Part", effects)
				return true
			end
			break
		end
	end
	trip.parts[action.part] = true
	emit(effects, { type = "PartPlaced", part = action.part })
	if Steps.ofTrip(trip) ~= "BuildDesk" then
		leave(state, "BuildDesk", effects)
	end
	return true
end

function handlers.PatchCable(state, action, _now, effects)
	local trip = editTrip(state, "WireRack")
	if trip == nil or type(action.port) ~= "string" then
		return false
	end
	if table.find(Steps.cables, action.cable) == nil or trip.cables[action.cable] then
		return false
	end
	if action.port ~= action.cable then
		mistake(trip, "Cable", effects)
		return true
	end
	trip.cables[action.cable] = true
	emit(effects, { type = "CablePatched", cable = action.cable })
	if Steps.ofTrip(trip) ~= "WireRack" then
		leave(state, "WireRack", effects)
	end
	return true
end

function handlers.ConnectDevice(state, action, _now, effects)
	local trip = editTrip(state, "ConnectDevices")
	if trip == nil or type(action.device) ~= "string" or type(action.port) ~= "string" then
		return false
	end
	if not DEVICES[action.device] or trip.devices[action.device] then
		return false
	end
	if action.port ~= action.device then
		mistake(trip, "Port", effects)
		return true
	end
	trip.devices[action.device] = true
	emit(effects, { type = "DeviceConnected", device = action.device })
	if Steps.ofTrip(trip) ~= "ConnectDevices" then
		leave(state, "ConnectDevices", effects)
	end
	return true
end

function handlers.AnswerCall(state, _action, _now, effects)
	local trip = editTrip(state, "TestCall")
	if trip == nil or trip.answered then
		return false
	end
	trip.answered = true
	emit(effects, { type = "CallAnswered" })
	return true
end

function handlers.LocateCall(state, action, _now, effects)
	local trip = editTrip(state, "TestCall")
	if trip == nil or not trip.answered or trip.located or type(action.place) ~= "string" then
		return false
	end
	if action.place == CALL_PLACE then
		trip.located = true
	else
		mistake(trip, "Place", effects)
	end
	return true
end

function handlers.SendUnit(state, action, _now, effects)
	local trip = editTrip(state, "TestCall")
	if trip == nil or not trip.located or type(action.unit) ~= "string" or not UNITS[action.unit] then
		return false
	end
	if action.unit ~= CALL_UNIT then
		mistake(trip, "Unit", effects)
		return true
	end
	trip.dispatched = true
	trip.stars = Economy.tripStars(trip.mistakes)
	emit(effects, { type = "UnitSent" })
	local money, xp = Economy.tripPay(trip.stars)
	reward(state, money, xp, "Trip", effects)
	emit(effects, { type = "Stars", stars = trip.stars, what = "Trip" })
	leave(state, "TestCall", effects)
	return true
end

function handlers.ReturnHome(state, _action, _now, effects)
	if editTrip(state, "GoHome") == nil then
		return false
	end
	state.trip = nil
	state.place = "EF1"
	spend(state, Economy.TRIP_MINUTES)
	emit(effects, { type = "Teleport", to = "EF1" })
	leave(state, "GoHome", effects)
	return true
end

-- Department tasks ---------------------------------------------------------------------------

-- The small extras on top: surprise of the day, snack and lost things.
local function extras(state: State): number
	return DayEvents.factor(state, "pay") * Snacks.factor(state, "pay") * LostThings.factor(state)
end

-- What every task pays at the moment, as a factor. Also used by the screens.
function Game.bonus(state: State, taskId: string?): number
	local tools = 0
	for _ in Departments.tools(state) do
		tools += 1
	end
	return Economy.bonus({
		laptop = state.laptop,
		certificates = state.upgrades.Certificates or 0,
		tools = tools,
		streak = state.streak,
		sites = Company.perk(state.sites, "Tasks"),
		rush = taskId ~= nil and Departments.rush(state) == taskId,
	}) * extras(state)
end

-- Passive income, euros per second. now = unix time, only for the CEO boost.
function Game.income(state: State, now: number?): number
	local boost = if now and now < state.boostUntil
		then 1 + Company.BOOST + Company.perk(state.sites, "Boost")
		else 1
	return Economy.perSecond(state.upgrades) * Company.factor(state.sites, state.legacy) * boost
end

-- What one task pays now. The work of a CEO is worth at least some seconds of income.
function Game.pays(state: State, base: number, level: number, stars: number, taskId: string?): number
	-- some days like one level more than the others
	local day = if Departments.task(taskId) then DayEvents.factor(state, "level" .. level) else 1
	local pay = Economy.taskPay(base, level, stars, Game.bonus(state, taskId) * day)
	if Departments.rank(state) >= 4 then
		local least = Economy.taskPay(100, level, stars, 1) / 100
		pay =
			math.max(pay, math.floor(Game.income(state) * Company.TASK_SECONDS * least * extras(state) * day))
	end
	return pay
end

-- Why a task or exam cannot start right now, or nil when it can.
export type Refusal = "Busy" | "Locked" | "Elsewhere" | "ClockIn" | "MeetLead" | "Stars" | "Level"
function Game.taskRefusal(state: State, id: any, level: any): Refusal?
	local dept = Departments.of(id)
	local project = Projects.get(id)
	if
		dept == nil
		or not (if project then Departments.projectOpen(state, id) else Departments.isOpen(state, dept.id))
	then
		return "Locked"
	elseif state.trip or state.task then
		return "Busy"
	elseif state.place ~= dept.place then
		return "Elsewhere"
	elseif not state.clockedIn then
		return "ClockIn"
	elseif project then
		return nil
	elseif not state.met[dept.id] and dept.id ~= "ComSol" then
		return "MeetLead"
	elseif Departments.exam(id) then
		return if Departments.examOpen(state, dept.id) then nil else "Stars"
	elseif not isWhole(level, 1, Departments.level(state, id)) then
		return "Level"
	end
	return nil
end

function handlers.StartTask(state, action, now, effects)
	local refusal = Game.taskRefusal(state, action.task, action.level)
	if refusal then
		emit(effects, { type = "TaskRefused", task = action.task, why = refusal })
		return false
	end
	stopDeskFit(state)
	local exam = Departments.exam(action.task)
	local level = if exam then exam.level or 2 else action.level
	local seed = math.floor(now * 1000) % 2147483647
	state.task = { id = action.task, level = level, seed = seed, startedAt = now }
	emit(effects, { type = "TaskStarted", task = action.task, level = level, seed = seed })
	return true
end

function handlers.CancelTask(state)
	if state.task == nil then
		return false
	end
	state.task = nil
	return true
end

local function xpNow(state: State, xp: number): number
	return math.floor(xp * DayEvents.factor(state, "xp") * Snacks.factor(state, "xp"))
end

-- One finished task: the snack gets smaller.
local function digest(state: State, effects: { Effect })
	local eaten = state.snack
	local left, last = Snacks.after(eaten)
	state.snack = left
	if eaten and last then
		emit(effects, { type = "SnackDone", id = eaten.id })
	end
end

function handlers.FinishTask(state, action, now, effects)
	local running = state.task
	if
		running == nil
		or action.task ~= running.id
		or not isWhole(action.mistakes, 0, Economy.MAX_TASK_MISTAKES)
	then
		return false
	end
	local dept = Departments.of(running.id) :: Departments.Department
	local exam = Departments.exam(running.id)
	local job = Departments.task(running.id)
	local least = 0
	if exam then
		for _, id in exam.parts do
			least += (Departments.task(id) :: Departments.Task).minSeconds
		end
	elseif job then
		least = job.minSeconds
	end
	if now - running.startedAt < least then
		return false
	end
	state.task = nil
	-- The Backup Line of Com-Sol forgives the first mistake, a snack the next one. Never both the same.
	local caught = if Departments.tools(state).ComSol then 1 else 0
	local mistakes = math.max(action.mistakes - caught - Snacks.forgives(state), 0)

	if exam then
		spend(state, Economy.EXAM_MINUTES)
		if mistakes > exam.fail then
			state.streak = 0
			digest(state, effects)
			emit(effects, { type = "TaskFailed", task = exam.id, mistakes = mistakes, allowed = exam.fail })
			return true
		end
		local project = Projects.get(exam.id)
		local rank = Departments.rank(state)
		local first = if project
			then state.projects[exam.id] == nil
			else not Departments.isPassed(state, dept.id)
		local stars = Economy.taskStars(mistakes, exam.fail // 3, exam.fail * 2 // 3)
		local pay = Game.pays(state, exam.pay, 1, stars, nil)
		local xp = xpNow(state, if first then Economy.EXAM_XP else Economy.TASK_XP)
		digest(state, effects)
		state.dayEarned += pay
		reward(state, pay, xp, "Exam", effects)
		emit(effects, {
			type = "TaskDone",
			task = exam.id,
			level = exam.level or 2,
			stars = stars,
			mistakes = mistakes,
			money = pay,
			xp = xp,
			best = first,
			streak = state.streak,
			rush = false,
		})
		if project then
			state.projects = table.clone(state.projects)
			state.projects[exam.id] = math.max(state.projects[exam.id] or 0, stars)
			if first then
				emit(effects, { type = "ProjectDone", project = exam.id, stars = stars })
			end
		elseif first then
			state.passed = table.clone(state.passed)
			state.passed[dept.id] = true
			local after = Departments.current(state)
			emit(
				effects,
				{ type = "DepartmentPassed", dept = dept.id, next = if after then after.id else nil }
			)
		end
		local now_ = Departments.rank(state)
		if now_ > rank then
			emit(effects, { type = "Promoted", rank = now_, name = Departments.ranks[now_ + 1] })
		end
		return true
	end

	local task = job :: Departments.Task
	local stars = Economy.taskStars(mistakes, task.three, task.two)
	local rush = Departments.rush(state) == task.id
	local pay = Game.pays(state, task.pay, running.level, stars, task.id)
	local before = state.tasks[task.id]
	local record = if before then table.clone(before) else { level = 1, stars = 0, plays = 0 }
	local opened: number? = nil
	if running.level == record.level and record.level < Economy.MAX_TASK_LEVEL then
		record.level += 1
		opened = record.level
	end
	local best = stars > record.stars
	record.stars = math.max(record.stars, stars)
	record.plays += 1
	state.tasks = table.clone(state.tasks)
	state.tasks[task.id] = record
	local tools = Departments.tools(state)
	-- the Auto-Failover of IT-Sol saves half of the row
	state.streak = if stars == 3 then state.streak + 1 elseif tools.ITSol then state.streak // 2 else 0
	state.dayEarned += pay
	spend(state, task.minutes)
	-- the Magnetic Screwdriver of Production doubles the XP
	local xp = xpNow(state, Economy.TASK_XP * running.level * (if tools.Production then 2 else 1))
	digest(state, effects)
	reward(state, pay, xp, "Task", effects)
	if Departments.rank(state) >= 4 then
		state.boostUntil = now + Company.BOOST_SECONDS
		emit(effects, { type = "Boost", seconds = Company.BOOST_SECONDS })
	end
	emit(effects, {
		type = "TaskDone",
		task = task.id,
		level = running.level,
		stars = stars,
		mistakes = mistakes,
		money = pay,
		xp = xp,
		best = best,
		opened = opened,
		streak = state.streak,
		rush = rush,
	})
	return true
end

-- Snacks and lost things ---------------------------------------------------------------------

-- What the best open task pays now with 3 stars, without a snack. level = nil: the best level of the player.
local function bestTask(state: State, level: number?): number
	local plain = table.clone(state)
	plain.snack = nil
	local best = Economy.deskFitPay(1, state.laptop)
	for _, dept in Departments.list do
		if Departments.isOpen(state, dept.id) then
			for _, job in dept.tasks do
				local at = level or Departments.level(state, job.id)
				best = math.max(best, Game.pays(plain, job.pay, at, 3, nil))
			end
		end
	end
	return best
end

function Game.snackPrice(state: State, id: string): number
	local snack = Snacks.get(id)
	local share = if snack then snack.price * DayEvents.factor(state, "snack") else 0
	return math.max(math.floor(bestTask(state) * share), 1)
end

-- Why a snack cannot be eaten now, or nil. Money is not a reason here.
export type SnackRefusal = "Closed" | "Full" | "SoldOut" | "NoCake"
function Game.snackRefusal(state: State, id: any): SnackRefusal?
	local snack = Snacks.get(id)
	local event = DayEvents.today(state)
	if snack == nil or state.step ~= "Done" or state.trip or state.task then
		return "Closed"
	elseif state.snack then
		return "Full"
	elseif event and event.soldOut == snack.id then
		return "SoldOut"
	elseif snack.rare and state.day % Snacks.CAKE_DAYS ~= 0 and not (event and event.cake) then
		return "NoCake"
	end
	return nil
end

function handlers.EatSnack(state, action, _now, effects)
	local snack = Snacks.get(action.id)
	if snack == nil or Game.snackRefusal(state, snack.id) then
		return false
	end
	local price = Game.snackPrice(state, snack.id)
	if state.money < price then
		emit(effects, { type = "NotEnough", need = price })
		return false
	end
	state.money -= price
	state.snack = { id = snack.id, left = snack.tasks }
	emit(effects, { type = "SnackEaten", id = snack.id, left = snack.tasks, price = price })
	return true
end

-- Each find pays about as much as one good task of level 1.
function Game.lostPay(state: State): number
	return math.floor(bestTask(state, 1) * DayEvents.factor(state, "lost"))
end

function handlers.PickLost(state, action, _now, effects)
	local thing = LostThings.get(action.id)
	if
		thing == nil
		or state.lost[thing.id]
		or state.step ~= "Done"
		or state.trip
		or state.task
		or state.place ~= thing.place
	then
		return false
	end
	local pay = Game.lostPay(state)
	state.lost = table.clone(state.lost)
	state.lost[thing.id] = true
	reward(state, pay, Economy.TASK_XP, "Lost", effects)
	emit(effects, {
		type = "LostFound",
		id = thing.id,
		money = pay,
		count = LostThings.count(state),
		floor = LostThings.onFloor(state, thing.place) >= LostThings.PER_FLOOR,
		all = LostThings.hasGlove(state),
	})
	return true
end

-- Studs per second, with coffee from the shop, the snack and the day.
function Game.walkSpeed(state: State): number
	return Economy.walkSpeed(state.upgrades) * Snacks.factor(state, "walk") * DayEvents.factor(state, "walk")
end

-- The lift between the floors. Whoever leaves the laptop open pays the Jause here too.
function handlers.TravelTo(state, action, _now, effects)
	if state.trip or state.place == action.place or not Places.isOpen(state, action.place) then
		return false
	end
	stopDeskFit(state)
	state.task = nil
	if state.place == "EF1" then
		jause(state, effects)
	end
	state.place = action.place
	emit(effects, { type = "Teleport", to = action.place, lift = true })
	return true
end

-- Passive income. Called by the server only, never by a client. Returns the same state when nothing was paid.
-- now = unix time; it is kept only while there is income, for the money while away.
function Game.earn(state: State, seconds: number, now: number?): State
	local rate = Game.income(state, now)
	if rate <= 0 or not isFinite(seconds) or seconds <= 0 then
		return state
	end
	local copy = table.clone(state)
	local total = state.incomeRest + rate * seconds
	local paid = math.floor(total)
	copy.money = math.min(state.money + paid, MOST)
	copy.incomeRest = total - paid
	copy.savedAt = now or state.savedAt
	if Departments.isPassed(state, "Board") then
		copy.runEarned = math.min(state.runEarned + paid, MOST)
	end
	return copy
end

-- Once after joining: a part of the income for the time away. Called by the server only.
function Game.welcomeBack(state: State, now: number): (State, { Effect })
	local away = now - state.savedAt
	if state.savedAt <= 0 or not isFinite(away) or away < 60 then
		return state, {}
	end
	local share = Company.AWAY_SHARE + Company.perk(state.sites, "Away")
	local seconds = math.min(away, Company.AWAY_HOURS * 3600)
	local paid = math.floor(Game.income(state) * seconds * share)
	local copy = table.clone(state)
	copy.savedAt = now
	if paid <= 0 then
		return copy, {}
	end
	copy.money = math.min(state.money + paid, MOST)
	if Departments.isPassed(state, "Board") then
		copy.runEarned = math.min(state.runEarned + paid, MOST)
	end
	return copy, { { type = "WelcomeBack", money = paid, seconds = seconds, share = share } }
end

-- The company of the CEO ---------------------------------------------------------------------

-- The next place that can open, with its price. nil before CEO and when the world is full.
function Game.nextSite(state: State): (Company.Site?, number?)
	if Departments.rank(state) < 4 then
		return nil, nil
	end
	return Company.sites[state.sites + 1], Company.siteCost(state.sites)
end

function handlers.OpenSite(state, action, _now, effects)
	local site, cost = Game.nextSite(state)
	if site == nil or cost == nil or action.id ~= site.id then
		return false
	end
	if state.money < cost then
		emit(effects, { type = "NotEnough", need = cost })
		return false
	end
	state.money -= cost
	state.sites += 1
	emit(
		effects,
		{ type = "SiteOpened", id = site.id, count = state.sites, last = state.sites == #Company.sites }
	)
	return true
end

-- Legacy points that a handover would give now, and whether it is allowed.
function Game.handover(state: State): (number, boolean)
	local points = Company.legacyFor(state.runEarned)
	local free = state.trip == nil and state.task == nil
	return points, Departments.rank(state) >= 4 and points >= Company.LEGACY_LEAST and free
end

-- The own apprentice takes the company over: business and places start again, the legacy stays for ever.
-- Skills stay too: laptop, certificates, coffee, stars and tools.
function handlers.Handover(state, _action, _now, effects)
	local points, allowed = Game.handover(state)
	if not allowed then
		return false
	end
	state.legacy += points
	state.handovers += 1
	state.money, state.runEarned, state.incomeRest, state.sites, state.boostUntil = 0, 0, 0, 0, 0
	state.upgrades = table.clone(state.upgrades)
	for _, upgrade in Economy.upgrades do
		if upgrade.id == "Scripts" or upgrade.rank then
			state.upgrades[upgrade.id] = nil
		end
	end
	emit(effects, { type = "HandedOver", points = points, legacy = state.legacy, count = state.handovers })
	return true
end

function handlers.SetSetting(state, action)
	local settings = table.clone(state.settings)
	local value = action.value
	if action.key == "music" and isFinite(value) then
		settings.music = math.clamp(value, 0, 1)
	elseif action.key == "sfx" and isFinite(value) then
		settings.sfx = math.clamp(value, 0, 1)
	elseif action.key == "reducedMotion" and type(value) == "boolean" then
		settings.reducedMotion = value
	else
		return false
	end
	state.settings = settings
	return true
end

function Game.isEvening(state: State): boolean
	return state.minutes >= Economy.EVENING
end

-- What the reader at a door says. access = attribute `Access` of the door, room = its attribute `Id`,
-- leaving = the player stands inside and wants out.
--   Open     no chip needed
--   Chip     the reader beeps and the door opens
--   NoChip   the player has no chip yet
--   Unknown  the chip is fine, but not for this door
export type DoorAnswer = "Open" | "Chip" | "NoChip" | "Unknown"
local TEAM_DOORS: { [string]: boolean } = { ComSol = true, Garage = true } -- the garage is part of the job

function Game.door(state: State, access: any, room: any, leaving: boolean): DoorAnswer
	if access == "Entrance" then
		if state.chip then
			return "Chip"
		end
		return if leaving then "NoChip" else "Open" -- somebody has to let the new Lehrling in
	elseif access == "Department" then
		if not state.chip then
			return "NoChip"
		elseif state.place == "Musterstadt" then
			return "Chip" -- on a trip the customer has prepared everything
		elseif Departments.get(room) and room ~= "ComSol" then
			return if Departments.isOpen(state, room) then "Chip" else "Unknown"
		end
		local known = type(room) == "string"
			and TEAM_DOORS[room]
			and (Steps.index(state.step) or 0) >= (Steps.index("GoComSol") or 0)
		return if known then "Chip" else "Unknown"
	elseif access == "Inside" and Game.isEvening(state) then
		return if state.chip then "Chip" else "NoChip"
	end
	return "Open"
end

function Game.apply(state: State, action: Action, now: number): (State, { Effect })
	if type(action) ~= "table" or type(action.type) ~= "string" or not isFinite(now) then
		return state, {}
	end
	local handler = handlers[action.type]
	if handler == nil then
		return state, {}
	end
	local copy = table.clone(state)
	local effects: { Effect } = {}
	if handler(copy, action, now, effects) then
		return copy, effects
	end
	return state, effects -- empty, except NotEnough
end

-- Migration hook: migrations[n] turns raw saved data of version n into version n + 1.
-- When a State field changes: raise Game.VERSION and add an entry here.
local migrations: { [number]: (raw: { [string]: any }) -> { [string]: any } } = {}
Game.migrations = migrations

-- 1 -> 2: the server rack is new. A trip whose desk was already built counts it as wired,
-- so nobody is sent back or paid twice. The laptop fields start with their defaults.
migrations[1] = function(raw)
	local trip = raw.trip
	if type(trip) ~= "table" or type(trip.parts) ~= "table" then
		return raw
	end
	local cables = {}
	for _, part in Steps.partOrder do
		if trip.parts[part] ~= true then
			return raw
		end
	end
	for _, cable in Steps.cables do
		cables[cable] = true
	end
	raw.trip = table.clone(trip) -- the saved table itself stays as it is
	raw.trip.cables = cables
	return raw
end

-- 2 -> 3: the chip, the time clock and the game clock are new. Whoever is past the front desk has a chip
-- and is clocked in; Game.restore works that out from the step. Here only the time is guessed.
migrations[2] = function(raw)
	local step = if type(raw.step) == "string" then Steps.index(raw.step) else nil
	local minutes = Economy.DAY_START
	for _, done in
		{
			{ "DeskFit", Economy.DESKFIT_MINUTES },
			{ "HearFlurfunk", Economy.FLURFUNK_MINUTES },
			{ "GoHome", Economy.TRIP_MINUTES },
		} :: { { any } }
	do
		if step and step > (Steps.index(done[1]) or 0) then
			minutes += done[2]
		end
	end
	raw.minutes = minutes
	raw.day = 1
	raw.clockedIn = false -- only matters in Done: the old first day is over
	return raw
end

local function wholeOr(value: any, low: number, high: number, default: number): number
	return if isWhole(value, low, high) then value else default
end

local function restoreTrip(raw: any): Trip?
	if type(raw) ~= "table" then
		return nil
	end
	local rawParts = if type(raw.parts) == "table" then raw.parts else {}
	local rawCables = if type(raw.cables) == "table" then raw.cables else {}
	local rawDevices = if type(raw.devices) == "table" then raw.devices else {}
	local trip: Trip = {
		parts = {},
		cables = {},
		devices = {},
		answered = false,
		located = false,
		dispatched = false,
		mistakes = wholeOr(raw.mistakes, 0, 2 ^ 53, 0),
		startedAt = if isFinite(raw.startedAt) then raw.startedAt else 0,
		stars = 0,
	}
	for _, part in Steps.partOrder do
		if rawParts[part] ~= true then
			return trip
		end
		trip.parts[part] = true
	end
	for _, cable in Steps.cables do
		trip.cables[cable] = if rawCables[cable] == true then true else nil
	end
	if Steps.ofTrip(trip) == "WireRack" then
		return trip
	end
	for _, device in Steps.devices do
		trip.devices[device] = if rawDevices[device] == true then true else nil
	end
	if Steps.ofTrip(trip) == "TestCall" then
		trip.answered = raw.answered == true
		trip.located = trip.answered and raw.located == true
		trip.dispatched = trip.located and raw.dispatched == true
		if trip.dispatched then
			trip.stars = Economy.tripStars(trip.mistakes)
		end
	end
	return trip
end

-- Turns whatever was saved into a valid state. A Desk-Fit round never survives a rejoin; a trip does.
function Game.restore(saved: any): State
	local state = Game.new()
	if type(saved) ~= "table" then
		return state
	end
	local raw: { [string]: any } = table.clone(saved)
	local from = wholeOr(raw.version, 1, Game.VERSION, Game.VERSION)
	for version = from, Game.VERSION - 1 do
		local migrate = migrations[version]
		if migrate then
			raw = migrate(raw)
		end
	end

	-- version 4: departments. Everything new starts empty, so no migration is needed.
	for _, dept in Departments.list do
		if type(raw.met) == "table" and raw.met[dept.id] == true then
			state.met[dept.id] = true
		end
		if type(raw.passed) == "table" and raw.passed[dept.id] == true then
			state.passed[dept.id] = true
			state.met[dept.id] = true
		end
		for _, job in dept.tasks do
			local record = if type(raw.tasks) == "table" then raw.tasks[job.id] else nil
			if type(record) == "table" then
				state.tasks[job.id] = {
					level = wholeOr(record.level, 1, Economy.MAX_TASK_LEVEL, 1),
					stars = wholeOr(record.stars, 1, 3, 1),
					plays = wholeOr(record.plays, 1, 2 ^ 53, 1),
				}
			end
		end
	end
	for _, upgrade in Economy.upgrades do
		local level = if type(raw.upgrades) == "table" then raw.upgrades[upgrade.id] else nil
		if isWhole(level, 1, upgrade.max) then
			state.upgrades[upgrade.id] = level
		end
	end
	-- version 5: the career after the departments and the company. Starts empty too.
	for _, project in Projects.list do
		local stars = if type(raw.projects) == "table" then raw.projects[project.id] else nil
		if isWhole(stars, 1, 3) then
			state.projects[project.id] = stars
		end
	end
	-- version 6: snacks and lost things. Start empty too.
	local eaten: any = if type(raw.snack) == "table" then raw.snack else {}
	local snack = Snacks.get(eaten.id)
	if snack and isWhole(eaten.left, 1, snack.tasks) then
		state.snack = { id = snack.id, left = eaten.left }
	end
	for _, thing in LostThings.list do
		if type(raw.lost) == "table" and raw.lost[thing.id] == true then
			state.lost[thing.id] = true
		end
	end
	state.sites = wholeOr(raw.sites, 0, #Company.sites, 0)
	state.legacy = wholeOr(raw.legacy, 0, 2 ^ 53, 0)
	state.handovers = wholeOr(raw.handovers, 0, 2 ^ 53, 0)
	state.runEarned = wholeOr(raw.runEarned, 0, 2 ^ 53, 0)
	state.boostUntil = if isFinite(raw.boostUntil) then raw.boostUntil else 0
	state.savedAt = if isFinite(raw.savedAt) then raw.savedAt else 0
	state.streak = wholeOr(raw.streak, 0, 2 ^ 53, 0)
	state.dayEarned = wholeOr(raw.dayEarned, 0, 2 ^ 53, 0)

	state.money = wholeOr(raw.money, 0, 2 ^ 53, 0)
	state.xp = wholeOr(raw.xp, 0, 2 ^ 53, 0)
	state.laptop = wholeOr(raw.laptop, 0, Economy.MAX_LAPTOP, 0)
	state.deskFitLevel = wholeOr(raw.deskFitLevel, 1, Economy.MAX_DESKFIT_LEVEL, 1)
	state.deskFitStars = wholeOr(raw.deskFitStars, 0, 3, 0)
	state.flurfunkHeard = wholeOr(raw.flurfunkHeard, 0, 2 ^ 53, 0)
	state.laptopOpen = raw.laptopOpen == true and state.laptop >= 1
	state.jausen = wholeOr(raw.jausen, 0, 2 ^ 53, 0)
	if type(raw.settings) == "table" then
		for _, key in { "music", "sfx", "reducedMotion" } do
			state = Game.apply(state, { type = "SetSetting", key = key, value = raw.settings[key] }, 0)
		end
	end

	local index = if type(raw.step) == "string" then Steps.index(raw.step) else nil
	local step: StepId = if index then Steps.list[index].id else "MeetFrontDesk"
	local onTrip = (index or 0) > (Steps.index("LoadVan") or 0) and step ~= "ClockOut"
	local trip = if onTrip then restoreTrip(raw.trip) else nil
	if trip then
		state.trip = trip
		state.place = "Musterstadt"
		state.step = if step == "Done" then "Done" else Steps.ofTrip(trip)
	elseif onTrip and step ~= "Done" then
		state.step = "LoadVan" -- the trip was lost: start it again
	elseif step == "BuyLaptop" and state.laptop >= 1 then
		state.step = "HearFlurfunk"
	else
		state.step = step
	end

	-- the chip and the time clock follow from the step; only in free play both answers are possible
	local at = Steps.index(state.step) or 0
	state.chip = at > (Steps.index("MeetFrontDesk") or 0)
	if state.step == "Done" then
		state.clockedIn = raw.clockedIn == true
	else
		state.clockedIn = at > (Steps.index("ClockIn") or 0)
	end
	state.day = wholeOr(raw.day, 1, 2 ^ 53, 1)
	state.minutes = wholeOr(raw.minutes, Economy.DAY_START, Economy.DAY_END, Economy.DAY_START)
	return state
end

return Game
