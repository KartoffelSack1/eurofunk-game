--!strict
-- The departments in the order of the apprenticeship, their tasks and exams. One file per department in depts/.
-- To open a department: write its file, build its place, then add it to `list` below.
local Projects = require("./Projects")
local Types = require("./Types")

type State = Types.State

export type Task = {
	id: string,
	name: string,
	short: string, -- one line for lists
	how: { string }, -- 2 or 3 short lines for the briefing card
	keys: { { string } }?, -- { { "Mouse", "Drag a panel" }, { "R", "Turn it" } }
	levels: { string }, -- names of level 1 to 3
	pay: number, -- money for level 1 with 3 stars, before all bonuses
	minutes: number, -- on the game clock
	minSeconds: number, -- faster than this is not possible for a person
	three: number, -- most mistakes for 3 stars
	two: number, -- most mistakes for 2 stars
}
export type Exam = {
	id: string, -- "Exam" .. department id
	name: string,
	story: { string }, -- 2 or 3 short lines
	parts: { string }, -- task ids played one after the other at level 2
	fail: number, -- more mistakes than this: try again
	pay: number,
	level: number?, -- of the parts, 2 when missing
}
export type Tool = { name: string, info: string }
export type Department = {
	id: string,
	name: string,
	place: string,
	lead: string, -- NPC id
	leadName: string, -- role only, never a person's name
	goal: string, -- hint while the lead is waiting
	tasks: { Task },
	exam: Exam?,
	tool: Tool, -- the reward for the exam
	dialog: { [string]: { { string } } }, -- NPC id -> conversations; the first one of the lead is the welcome
	npcRoles: { [string]: string }, -- NPC id -> role on the name tag
}

local Departments = {}

local list: { Department } = {
	(require("./depts/ComSol") :: any) :: Department,
	(require("./depts/MSol") :: any) :: Department,
	(require("./depts/ITSol") :: any) :: Department,
	(require("./depts/FirstLevel") :: any) :: Department,
	(require("./depts/ITCore") :: any) :: Department,
	(require("./depts/Production") :: any) :: Department,
	(require("./depts/Board") :: any) :: Department, -- opens with rank 3, everything before is the apprenticeship
}
Departments.list = list
Departments.EXAM_STARS = 5 -- of 9
Departments.APPRENTICE = #list - 1 -- so many departments belong to the apprenticeship
Departments.EXTRA = "Board" -- department that the final exam and the projects belong to
-- Rank 0 to 4. The way up: final exam, projects of tier 1, projects of tier 2, exam of the Board.
Departments.ranks = { "Apprentice", "Technician", "Project lead", "Head of department", "CEO" }

local byId: { [string]: Department } = {}
local taskById: { [string]: Task } = {}
local homeOf: { [string]: Department } = {} -- task or exam id -> department
local examById: { [string]: Exam } = {}
for _, dept in list do
	byId[dept.id] = dept
	for _, job in dept.tasks do
		taskById[job.id] = job
		homeOf[job.id] = dept
	end
	local exam = dept.exam
	if exam then
		examById[exam.id] = exam
		homeOf[exam.id] = dept
	end
end

for _, project in Projects.list do
	examById[project.id] = (project :: any) :: Exam
	homeOf[project.id] = byId[Departments.EXTRA]
end

function Departments.get(id: any): Department?
	return if type(id) == "string" then byId[id] else nil
end
function Departments.task(id: any): Task?
	return if type(id) == "string" then taskById[id] else nil
end
function Departments.exam(id: any): Exam?
	return if type(id) == "string" then examById[id] else nil
end
function Departments.of(taskId: any): Department?
	return if type(taskId) == "string" then homeOf[taskId] else nil
end

-- Com-Sol is the first day of the story, so it is finished when the story steps are.
function Departments.isPassed(state: State, id: string): boolean
	if id == "ComSol" then
		return state.step == "Done"
	end
	return state.passed[id] == true
end

-- All six departments of the apprenticeship are finished.
function Departments.allPassed(state: State): boolean
	for i = 1, Departments.APPRENTICE do
		if not Departments.isPassed(state, list[i].id) then
			return false
		end
	end
	return true
end

-- Finished and all projects of a tier: done, how many there are.
function Departments.projects(state: State, tier: number): (number, number)
	local done, all = 0, 0
	for _, project in Projects.list do
		if project.tier == tier then
			all += 1
			done += if state.projects[project.id] then 1 else 0
		end
	end
	return done, all
end

-- Index of Departments.ranks minus 1.
function Departments.rank(state: State): number
	if not Departments.allPassed(state) then
		return 0
	end
	for tier = 0, 2 do
		local done, all = Departments.projects(state, tier)
		if done < all then
			return tier
		end
	end
	return if Departments.isPassed(state, "Board") then 4 else 3
end

-- The final exam and the projects: open from their tier on, and they can be repeated.
function Departments.projectOpen(state: State, id: any): boolean
	local project = Projects.get(id)
	return project ~= nil and Departments.allPassed(state) and Departments.rank(state) >= project.tier
end

-- The department the player belongs to now. nil before the story day is over, between the last exam of the
-- apprenticeship and rank 3, and for the CEO.
function Departments.current(state: State): Department?
	if state.step ~= "Done" then
		return nil
	end
	for _, dept in list do
		if not Departments.isPassed(state, dept.id) then
			if dept.id == Departments.EXTRA and Departments.rank(state) < 3 then
				return nil
			end
			return dept
		end
	end
	return nil
end

-- Open = passed or the current one. Everything open can be played again at any time.
function Departments.isOpen(state: State, id: string): boolean
	local current = Departments.current(state)
	return byId[id] ~= nil and (Departments.isPassed(state, id) or (current ~= nil and current.id == id))
end

function Departments.stars(state: State, id: string): (number, number)
	local dept = byId[id]
	local sum = 0
	if dept then
		for _, job in dept.tasks do
			local record = state.tasks[job.id]
			sum += if record then record.stars else 0
		end
	end
	return sum, if dept then #dept.tasks * 3 else 0
end

-- Enough stars, and every task finished at least once.
function Departments.examOpen(state: State, id: string): boolean
	local dept = byId[id]
	if dept == nil or dept.exam == nil or not Departments.isOpen(state, id) then
		return false
	end
	for _, job in dept.tasks do
		if state.tasks[job.id] == nil then
			return false
		end
	end
	return Departments.stars(state, id) >= Departments.EXAM_STARS
end

function Departments.level(state: State, taskId: string): number
	local record = state.tasks[taskId]
	return if record then record.level else 1
end

-- The tools of all passed departments, department id -> true.
function Departments.tools(state: State): { [string]: boolean }
	local tools = {}
	for _, dept in list do
		if Departments.isPassed(state, dept.id) then
			tools[dept.id] = true
		end
	end
	return tools
end

-- One open task a day is urgent and pays more. The same for the whole day.
function Departments.rush(state: State): string?
	local ids: { string } = {}
	for _, dept in list do
		if Departments.isOpen(state, dept.id) and (state.met[dept.id] or dept.id == "ComSol") then
			for _, job in dept.tasks do
				table.insert(ids, job.id)
			end
		end
	end
	if #ids == 0 then
		return nil
	end
	return ids[(state.day * 7 + 3) % #ids + 1]
end

return Departments
