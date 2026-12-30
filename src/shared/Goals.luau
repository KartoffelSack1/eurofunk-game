--!strict
-- What the player should do next, in words, and where. Used by the HUD, the phone, the waypoints and the prompts.
local Company = require("./Company")
local Departments = require("./Departments")
local Game = require("./Game")
local Projects = require("./Projects")
local Steps = require("./Steps")
local Text = require("./Text")
local Types = require("./Types")

type State = Types.State
export type Goal = {
	id: string, -- changes exactly when the goal changes
	title: string,
	hint: string,
	waypoint: string?, -- Id of a Waypoint anchor
}

local Goals = {}

-- The task that needs stars most: never played first, then the fewest stars, then map order.
function Goals.nextTask(state: State, deptId: string): Departments.Task?
	local dept = Departments.get(deptId)
	local best: Departments.Task? = nil
	local fewest = 3
	for _, job in if dept then dept.tasks else {} do
		local record = state.tasks[job.id]
		local stars = if record then record.stars else -1
		if stars < fewest then
			best, fewest = job, stars
		end
	end
	return best
end

-- The next project of the current rank, best paid last.
function Goals.nextProject(state: State): Projects.Project?
	local rank = Departments.rank(state)
	for _, project in Projects.list do
		if project.tier == rank and state.projects[project.id] == nil then
			return project
		end
	end
	return nil
end

-- What comes after the six departments: final exam, projects, and the company of the CEO.
local function careerGoal(state: State): Goal
	local project = Goals.nextProject(state)
	local rank = Departments.rank(state)
	if project and rank == 0 then
		return {
			id = project.id,
			title = `Exam: {project.name}`,
			hint = "The big one, on the top floor of EF1. Breakfast is recommended.",
			waypoint = project.id,
		}
	elseif project then
		local done, all = Departments.projects(state, rank)
		return {
			id = project.id,
			title = `Project: {project.customer}`,
			hint = `Projects as {Departments.ranks[rank + 1]}: {done} of {all}. Pick one at the project table.`,
			waypoint = "Projects",
		}
	end
	local site = Game.nextSite(state)
	if site == nil then
		return {
			id = "WorldFull",
			title = "eurofunk is everywhere",
			hint = "Even on the moon. Hand over the company, or enjoy the balcony.",
			waypoint = "Globe",
		}
	end
	return {
		id = "Site" .. site.id,
		title = `Open {site.name}`,
		hint = `Place {state.sites + 1} of {#Company.sites}. Buy it at the globe in your office.`,
		waypoint = "Globe",
	}
end

function Goals.current(state: State): Goal
	local story: string = if state.step == "Done" and state.trip then Steps.ofTrip(state.trip) else state.step
	local dept = Departments.current(state)
	local career = dept == nil and story == "Done"
	if story ~= "Done" then
		local text = (Text.steps :: { [string]: any })[story] or { title = story, hint = "" }
		return { id = story, title = text.title, hint = text.hint, waypoint = Steps.waypointFor(state) }
	end

	local goal: Goal
	local where = "EF1"
	if not state.clockedIn then
		goal = {
			id = "NewDay",
			title = "Start a new day",
			hint = "Hold your chip to the time clock.",
			waypoint = "TimeClock",
		} :: Goal
	elseif career or dept == nil then
		where = "EF1Top"
		goal = careerGoal(state)
	else
		where = dept.place
		local stars, all = Departments.stars(state, dept.id)
		local exam = dept.exam
		if not state.met[dept.id] then
			goal = {
				id = "Meet" .. dept.id,
				title = `Go to {dept.name}`,
				hint = dept.goal,
				waypoint = dept.id,
			} :: Goal
		elseif exam and Departments.examOpen(state, dept.id) then
			goal = {
				id = exam.id,
				title = `Exam: {exam.name}`,
				hint = `The {dept.leadName} is waiting for you.`,
				waypoint = exam.id,
			} :: Goal
		else
			local job = Goals.nextTask(state, dept.id) or dept.tasks[1]
			local need = math.min(Departments.EXAM_STARS, all)
			goal = {
				id = `{job.id}{stars}`,
				title = job.name,
				hint = `Stars for the exam: {math.min(stars, need)} of {need}.`,
				waypoint = job.id,
			} :: Goal
		end
	end
	if state.place ~= where then
		goal.waypoint = "Lift"
		if where == "EF1" then
			goal.hint = "Take the lift down to EF1. " .. goal.hint
		else
			goal.hint = "Take the lift. " .. goal.hint
		end
	end
	return goal
end

return Goals
