--!strict
-- What the player should do next, in words, and where. Used by the HUD, the phone, the waypoints and the prompts.
local Departments = require("./Departments")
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

function Goals.current(state: State): Goal
	local story: string = if state.step == "Done" and state.trip then Steps.ofTrip(state.trip) else state.step
	local dept = Departments.current(state)
	if story ~= "Done" or dept == nil then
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
