--!strict
-- What the phone, the HUD and the lift show, as plain numbers and words. No Roblox in here.
local Company = require("./Company")
local Departments = require("./Departments")
local DayEvents = require("./DayEvents")
local Economy = require("./Economy")
local Game = require("./Game")
local LostThings = require("./LostThings")
local Places = require("./Places")
local Projects = require("./Projects")
local Snacks = require("./Snacks")
local Types = require("./Types")

type State = Types.State

local Shop = {}

-- Upgrades -----------------------------------------------------------------------------------

export type Item = {
	id: string,
	name: string,
	joke: string,
	icon: string,
	what: string, -- what the number below means
	level: number,
	max: number,
	now: string,
	next: string?, -- nil at the highest level
	cost: number?, -- nil at the highest level
	locked: string?, -- the reason
	canBuy: boolean,
}

local LAPTOP_JOKE = "Same laptop, more stickers. Somehow faster."
local WHAT: { [string]: string } = {
	Laptop = "Task and desk pay",
	Certificates = "Task pay",
	Coffee = "Walking speed",
	Scripts = "Income",
	Contracts = "Income",
	Teams = "Income",
	DataCentre = "Income",
	Academy = "All income",
}

local function percent(share: number): string
	return `+{math.floor(share * 100 + 0.5)}%`
end

-- The effect of an upgrade at one level, ready to show.
function Shop.value(id: string, level: number): string
	if id == "Laptop" then
		return percent(
			Economy.bonus({ laptop = level, certificates = 0, tools = 0, streak = 0, rush = false }) - 1
		)
	end
	local total = Economy.effect(id, { [id] = level })
	return if table.find(Economy.generators, id) then `{math.floor(total)} €/s` else percent(total)
end

local function item(state: State, id: string): Item
	local upgrade = Economy.upgrade(id)
	local laptop = upgrade == nil
	local level = if laptop then state.laptop else state.upgrades[id] or 0
	local cost = Game.upgradeCost(state, id)
	local locked: string? = nil
	if upgrade and not Game.upgradeOpen(state, id) then
		local dept = Departments.list[upgrade.opensAt]
		locked = if upgrade.rank and Departments.allPassed(state)
			then `Opens when you are {Departments.ranks[upgrade.rank + 1]}.`
			elseif upgrade.opensAt <= 1 then "Opens after your first Com-Sol day."
			elseif dept then `Opens after the exam in {dept.name}.`
			else "Not in stock yet."
	end
	return {
		id = id,
		name = if upgrade then upgrade.name else "Laptop",
		joke = if upgrade then upgrade.joke else LAPTOP_JOKE,
		icon = if upgrade then upgrade.icon else "laptop",
		what = WHAT[id] or "Bonus",
		level = level,
		max = if upgrade then upgrade.max else Economy.MAX_LAPTOP,
		now = Shop.value(id, level),
		next = if cost then Shop.value(id, level + 1) else nil,
		cost = cost,
		locked = locked,
		canBuy = locked == nil and cost ~= nil and state.money >= cost,
	}
end

function Shop.items(state: State): { Item }
	local list = { item(state, "Laptop") }
	for _, upgrade in Economy.upgrades do
		table.insert(list, item(state, upgrade.id))
	end
	return list
end

-- How many upgrades can be paid right now. Before the first laptop only the story decides.
function Shop.affordable(state: State): number
	local count = 0
	if state.laptop > 0 then
		for _, one in Shop.items(state) do
			count += if one.canBuy then 1 else 0
		end
	end
	return count
end

export type Factor = { id: string, name: string, icon: string, factor: number }
-- The factors that multiply to Game.bonus(state), in the order of the shop. The last four are often 1.
function Shop.factors(state: State): { Factor }
	local tools = 0
	for _ in Departments.tools(state) do
		tools += 1
	end
	local none = { laptop = 0, certificates = 0, tools = 0, streak = 0, rush = false }
	local function only(key: string, value: number): number
		local one: any = table.clone(none)
		one[key] = value
		return Economy.bonus(one)
	end
	return {
		{ id = "Laptop", name = "Laptop", icon = "laptop", factor = only("laptop", state.laptop) },
		{
			id = "Certificates",
			name = "Papers",
			icon = "certificate",
			factor = only("certificates", state.upgrades.Certificates or 0),
		},
		{ id = "Tools", name = "Tools", icon = "tool", factor = only("tools", tools) },
		{ id = "Streak", name = "Streak", icon = "flame", factor = only("streak", state.streak) },
		{ id = "Places", name = "Places", icon = "globe", factor = 1 + Company.perk(state.sites, "Tasks") },
		{ id = "Lost", name = "Finds", icon = "pin", factor = LostThings.factor(state) },
		{ id = "Snack", name = "Snack", icon = "cup", factor = Snacks.factor(state, "pay") },
		{ id = "Day", name = "Today", icon = "calendar", factor = DayEvents.factor(state, "pay") },
	}
end

-- 1.75 -> "x1.75", 2 -> "x2", 1346.2 -> "x1,346"
function Shop.times(factor: number): string
	if factor >= 100 then
		local whole = string.reverse(string.format("%d", math.floor(factor)))
		return "x" .. (string.gsub(string.reverse((string.gsub(whole, "(%d%d%d)", "%1,"))), "^,", ""))
	end
	local text = string.format("%.2f", factor)
	text = (string.gsub(string.gsub(text, "0+$", ""), "%.$", ""))
	return "x" .. text
end

-- Paid on top when clocking out now.
function Shop.dayBonus(state: State): number
	return Game.dayBonus(state)
end

function Shop.examWaiting(state: State): boolean
	local dept = Departments.current(state)
	return dept ~= nil and state.met[dept.id] == true and Departments.examOpen(state, dept.id)
end

-- The best that one round pays now, with 3 stars at this level.
function Shop.pays(state: State, taskId: string, level: number): number
	local job = Departments.task(taskId)
	return if job then Game.pays(state, job.pay, level, 3, taskId) else 0
end

-- Career -------------------------------------------------------------------------------------

export type Rung = {
	name: string,
	icon: string,
	done: boolean, -- a higher rank is reached
	here: boolean,
	have: number, -- of what this rank asks for
	need: number,
	what: string, -- "projects"
	hint: string, -- the way out of this rank, "2 of 4 projects"
}
local RANK_ICONS = { "chip", "tool", "folder", "team", "chair" }
-- The five ranks with what each of them asks for.
function Shop.ladder(state: State): { Rung }
	local rank = Departments.rank(state)
	local rungs: { Rung } = {}
	for i, name in Departments.ranks do
		local have, need, what = 0, 1, ""
		if i == 1 then
			need, what = Departments.APPRENTICE + 1, "exams"
			for index = 1, Departments.APPRENTICE do
				have += if Departments.isPassed(state, Departments.list[index].id) then 1 else 0
			end
			have += if state.projects[Projects.FINAL] then 1 else 0
		elseif i <= 3 then
			have, need = Departments.projects(state, i - 1)
			what = "projects"
		elseif i == 4 then
			have = math.min((Departments.stars(state, Departments.EXTRA)), Departments.EXAM_STARS)
			need, what = Departments.EXAM_STARS, "stars"
		else
			have, need, what = state.sites, #Company.sites, "places"
		end
		rungs[i] = {
			name = name,
			icon = RANK_ICONS[i],
			done = rank >= i,
			here = rank == i - 1,
			have = have,
			need = need,
			what = what,
			hint = if i == 4
					and have >= need
					and rank == 3
				then "Exam is open"
				else `{have} of {need} {what}`,
		}
	end
	return rungs
end

export type Folder = {
	project: Projects.Project,
	number: number,
	state: "new" | "done" | "locked",
	stars: number,
	pays: number, -- now, with 3 stars
	reason: string?, -- why it is locked
}
function Shop.folders(state: State): { Folder }
	local folders: { Folder } = {}
	for i, project in Projects.list do
		local open = Departments.projectOpen(state, project.id)
		local stars = state.projects[project.id] or 0
		folders[i] = {
			project = project,
			number = i,
			state = if not open then "locked" elseif stars > 0 then "done" else "new",
			stars = stars,
			pays = Game.pays(state, project.pay, 1, 3, nil),
			reason = if open
				then nil
				elseif project.tier == 0 then "First pass all six departments."
				else `Opens when you are {Departments.ranks[project.tier + 1]}.`,
		}
	end
	return folders
end

export type Part = { id: string, name: string, icon: string, text: string, on: boolean }
-- The income as a chain: the first part is euros per second, all others multiply it.
function Shop.income(state: State, now: number): ({ Part }, number)
	local base = 0
	for _, id in Economy.generators do
		base += Economy.effect(id, state.upgrades)
	end
	local academy = 1 + Economy.effect("Academy", state.upgrades)
	local places = Company.factor(state.sites, 0)
	local legacy = Company.factor(0, state.legacy)
	local total = Game.income(state, now)
	local plain = Game.income(state)
	local boost = if plain > 0 then total / plain else 1
	local function part(id: string, name: string, icon: string, factor: number): Part
		return { id = id, name = name, icon = icon, text = Shop.times(factor), on = factor > 1 }
	end
	return {
		{ id = "Business", name = "Business", icon = "contract", text = "", on = base > 0 },
		part("Academy", "Academy", "academy", academy),
		part("Places", "Places", "globe", places),
		part("Legacy", "Legacy", "cap", legacy),
		part("Boost", "Boost", "bolt", boost),
	},
		base
end

-- Lift ---------------------------------------------------------------------------------------

export type Floor = {
	number: number, -- the key on the panel, 1 = lowest
	place: Places.Place,
	depts: { { name: string, passed: boolean, current: boolean } },
	here: boolean,
	goal: boolean,
	open: boolean,
	reason: string?, -- why it is closed
}

-- The floor where the current goal is.
function Shop.goalPlace(state: State): string
	local dept = Departments.current(state)
	if dept and state.clockedIn then
		return dept.place
	elseif state.clockedIn and Departments.allPassed(state) then
		return "EF1Top"
	end
	return "EF1"
end

function Shop.floors(state: State): { Floor }
	local goal = Shop.goalPlace(state)
	local current = Departments.current(state)
	local floors: { Floor } = {}
	for number, place in Places.list do
		local depts = {}
		local before: Departments.Department? = nil
		local reason = "Not ready yet. The paint is wet."
		for index, dept in Departments.list do
			if dept.place == place.id then
				if #depts == 0 and index > 1 then
					before = Departments.list[index - 1]
				end
				table.insert(depts, {
					name = dept.name,
					passed = Departments.isPassed(state, dept.id),
					current = current ~= nil and current.id == dept.id,
				})
			end
		end
		if before then
			reason = if before.id == "ComSol"
				then "Opens after your first day."
				elseif current and current.id == before.id then `Opens after the exam in {before.name}.`
				else "Opens when you work there."
		end
		if #depts == 0 and place.id ~= "EF1Top" then
			reason = `Opens when you work in {place.building}.`
		end
		local open = Places.isOpen(state, place.id)
		floors[number] = {
			number = number,
			place = place,
			depts = depts,
			here = state.place == place.id,
			goal = goal == place.id,
			open = open,
			reason = if open then nil else reason,
		}
	end
	return floors
end

return Shop
