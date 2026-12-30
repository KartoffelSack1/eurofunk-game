--[[
Plays department tasks in the fake Roblox, without the walk through the story.
    lune run tests/sim/tasks.luau SignalSwitcher          levels 1 to 3 one after the other
    lune run tests/sim/tasks.luau SignalSwitcher:3        only level 3 (everything before is unlocked)
    lune run tests/sim/tasks.luau ExamMSol                the exam, with the scripts of its parts
    lune run tests/sim/tasks.luau Host                    the frame itself: leave, death, refusal, errors
A script tests/sim/tasks/<TaskId>.luau is `return function(me, api) ... end`: it plays ONE round with real mouse and
key input (me = tests/sim/player.luau: click, drag, down, move, up, key, button, all, wait, untilTrue) and
returns when the game is over. The runner clicks through briefing, 3-2-1 and result and prints stars and time.
api: level, exam, ctx (what the task got; ctx.stage is its picture), alive(), state(), check(value, text), Sim, read,
client. SIZE=1920x1080 changes the screen, TRACE=1 shows where errors come from. Exit code 1 = something found.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox") :: any

local Sim = require("./runtime")
local Player = require("./player")
local Departments = require("../../src/shared/Departments")
local Projects = require("../../src/shared/Projects") :: any
local Game = require("../../src/shared/Game") :: any
local read = Sim.read
local realClock = os.clock()

local wanted: { string } = {}
for _, name in process.args do
	table.insert(wanted, name)
end
if #wanted == 0 then
	print("Which task? For example: lune run tests/sim/tasks.luau SignalSwitcher")
	process.exit(1)
end
local size = string.split(process.env.SIZE or "1280x720", "x")

-- The save: story done, first department waiting, or the department of the wanted task.
local first = string.split(wanted[1], ":")
local function deptOf(name: string): any
	return Departments.of(name) or Departments.get("MSol")
end
local function saved(name: string, level: number?): any
	local state = Game.new()
	state.step, state.chip, state.clockedIn = "Done", true, true
	state.money, state.xp, state.laptop, state.minutes = 500, 400, 1, 540
	local home = deptOf(name)
	for _, dept in Departments.list do
		if dept.id == home.id then
			break
		end
		state.passed[dept.id] = if dept.id ~= "ComSol" then true else nil
		state.met[dept.id] = true
	end
	if home.id == Departments.EXTRA then
		-- the top floor: final exam and projects; the tasks of the Board need all projects before
		local tier = if Projects.get(name) then (Projects.get(name) :: any).tier else 3
		for _, project in Projects.list do
			state.projects[project.id] = if project.tier < tier then 3 else nil
		end
	end
	state.met[home.id] = true
	state.place = home.place
	if Departments.exam(name) or level then
		for _, job in home.tasks do
			state.tasks[job.id] = { level = level or 2, stars = if level then 1 else 2, plays = 1 }
		end
	end
	return state
end

local bus: any, store: any
Sim.onRequire.Bus = function(module)
	bus = module
end
Sim.onRequire.Store = function(module)
	store = module
end
-- remembers what each task got from the host
local current: any = nil
for _, dept in Departments.list do
	for _, job in dept.tasks do
		Sim.onRequire[job.id] = function(module)
			local play = module.play
			module.play = function(ctx)
				current = ctx
				play(ctx)
			end
		end
	end
end

Sim.startServer()
local PlayerData = Sim.require(Sim.server.game:GetService("ServerScriptService").Server.PlayerData)
PlayerData.load = function(player)
	local state = saved(first[1], tonumber(first[2]))
	PlayerData.set(player, state)
	return state
end
local client =
	Sim.join(4242, { viewport = roblox.Vector2.new(tonumber(size[1]), tonumber(size[2])), touch = false })
local me = Player.new(client)
me:untilTrue("client is ready", 30, function()
	local script = client.scripts and client.scripts:FindFirstChild("Client")
	return script and script:GetAttribute("Ready") and store.get()
end)
Sim.run(0.5)

local api: any = { Sim = Sim, read = read, client = client, level = 1, exam = false }
function api.state(): any
	return store.get()
end
function api.check(value: any, text: string)
	if not value then
		Player.bug(text)
	end
end
function api.phase(): string
	return me:gui("Task"):GetAttribute("Phase")
end
function api.alive(): boolean
	return current ~= nil and current.alive()
end
-- Runs code as the client, for example a Bus event or a store action
function api.as(fn: () -> ())
	Sim.as(client, fn)
	Sim.flush()
end
function api.open(id: string)
	api.as(function()
		bus.fire("OpenTask", id)
	end)
	Sim.run(0.5)
end
function api.push(state: any) -- replaces the state on the server and tells the client
	PlayerData.set(client.serverPlayer, state)
	Sim.server.game:GetService("ReplicatedStorage").Remotes.State:FireClient(client.serverPlayer, state, {})
	Sim.run(0.3)
end
api.saved, api.bus = saved, function()
	return bus
end
function api.waitPhase(name: string, seconds: number): boolean
	local was = api.phase()
	local ok = me:untilTrue(`phase {name}, it was {was}`, seconds, function()
		return api.phase() == name
	end) ~= false
	if not ok then
		print("   phase now: " .. api.phase())
	end
	return ok
end
-- after a screen is closed everything must be given back
function api.idle(label: string)
	Player.context = label
	Sim.run(1.2)
	api.check(api.phase() == "closed", "TaskHost is still open: " .. api.phase())
	api.check(not read(me:gui("Task"), "Enabled"), "the Task screen is still visible")
	api.check(client.controls.on, "controls are still off")
	api.check(read(client.camera, "CameraType").Name == "Custom", "camera is not given back")
	api.check(math.abs(read(client.camera, "FieldOfView") - 70) < 0.1, "field of view is not given back")
	api.check(read(me:gui("Hud"), "Enabled"), "HUD is hidden, somebody is still busy")
	api.check(api.state().task == nil, "the server still thinks that a task runs")
	api.check(client.workspace:FindFirstChild("TaskWorld") == nil, "the TaskWorld folder is left over")
	for _, gui in client.playerGui._kids do
		api.check(gui._class.name ~= "SurfaceGui", "a SurfaceGui is left over: " .. gui._name)
	end
end

local scripts: { [string]: any } = {}
local function scriptOf(id: string): any
	if scripts[id] == nil then
		local path = `tests/sim/tasks/{id}.luau`
		if fs.isFile(path) then
			scripts[id] = require("./tasks/" .. id) :: any
		else
			Player.bug("there is no robot " .. path)
			scripts[id] = false
		end
	end
	return scripts[id]
end
-- From the running countdown to the end of the game. False when it did not end.
function api.playRound(id: string, level: number, exam: boolean): boolean
	current = nil
	if not api.waitPhase("playing", 6) then
		return false
	end
	api.level, api.exam, api.ctx = level, exam, current
	local from = Sim.now
	local play = scriptOf(id)
	if not play or not current then
		return false
	end
	local ok, problem = xpcall(play, function(p)
		return tostring(p) .. "\n" .. debug.traceback()
	end, me, api)
	if not ok then
		Player.bug("the robot itself stopped: " .. tostring(problem))
		return false
	end
	if
		not me:untilTrue(id .. " to finish after the robot is done", 12, function()
			return not api.alive()
		end)
	then
		return false
	end
	print(string.format("   %s level %d: %.0f s of play", id, level, Sim.now - from))
	return true
end

local function result(): any
	if not api.waitPhase("result", 30) then
		return false
	end
	Sim.run(2.6)
	return true
end

local function playTask(id: string, from: number, to: number)
	Player.context = id
	api.open(id)
	for level = from, to do
		Player.context = `{id} level {level}`
		if api.phase() == "briefing" then
			me:click(me:button("Task", "Level" .. level), "level card " .. level)
			me:click(me:button("Task", "Start"), "Start")
		end
		if not api.playRound(id, level, false) or not result() then
			break
		end
		local now = api.state()
		local record = now.tasks[id]
		print(
			`   -> best {if record then record.stars else "?"} stars, money {now.money}, streak {now.streak}`
		)
		api.check(record and record.level >= math.min(level + 1, 3), "the next level did not open")
		if level < to then
			me:click(me:button("Task", "Next"), "Next level")
		else
			me:click(me:button("Task", "Back"), "Back")
		end
	end
	if api.phase() ~= "closed" then
		me:key("Q")
	end
	api.idle(id .. ": afterwards")
end

local function playExam(id: string)
	Player.context = id
	local exam = Departments.exam(id)
	api.open(id)
	me:click(me:button("Task", "Start"), "Start")
	for i, part in exam.parts do
		Player.context = `{id} part {i} {part}`
		if not api.waitPhase("part", 5) then
			break
		end
		Sim.run(0.5)
		me:click(me:button("Task", "Go"), "Go")
		if not api.playRound(part, exam.level or 2, true) then
			break
		end
	end
	if api.phase() ~= "playing" and result() then
		local now = api.state()
		local passed = if Projects.get(id) then now.projects[id] else now.passed[deptOf(id).id]
		api.check(passed, "the exam is not passed")
		me:click(me:button("Task", "Back"), "Continue")
		-- papers of the customer and the letter for a new rank
		local calm, limit = 0, Sim.now + 40
		while calm < 5 and Sim.now < limit do
			Sim.run(0.5)
			local screen = me:gui("Moments")
			local open = screen and read(screen, "Enabled")
			calm = if open then 0 else calm + 1
			if open then
				me:key("E")
			end
		end
	else
		me:key("Q")
		Sim.run(0.4)
		me:key("Q")
	end
	api.idle(id .. ": afterwards")
end

for i, name in wanted do
	local parts = string.split(name, ":")
	local id, level = parts[1], tonumber(parts[2])
	print(`=== {name}`)
	if i > 1 then
		api.push(saved(id, level))
	end
	if Departments.task(id) then
		playTask(id, level or 1, level or 3)
	elseif Departments.exam(id) then
		playExam(id)
	else
		Player.context = id
		local play = scriptOf(id)
		if play then
			play(me, api)
		end
	end
end

-- Report. What only comes from a floor that is not built yet does not count.
local IGNORED = { "no Spawn part with Id", "client module Lift is missing", "Npc: unknown marker" }
local function counts(item: any): boolean
	for _, text in IGNORED do
		if string.find(item.message, text, 1, true) then
			return false
		end
	end
	return true
end
local problems = #Player.bugs
for title, items in { ["script error"] = Sim.errors, warning = Sim.warnings } do
	for _, item in items do
		if counts(item) then
			problems += 1
			print(`{title} [{item.side}] {item.file}:{item.line} (x{item.count}) {item.message}`)
			if process.env.TRACE then
				print(item.trace)
			end
		end
	end
end
for _, text in Player.bugs do
	print("found: " .. text)
end
print(
	string.format(
		"%s: %d problems, %.0f s of play in %.1f s",
		table.concat(wanted, " "),
		problems,
		Sim.now,
		os.clock() - realClock
	)
)
process.exit(if problems > 0 then 1 else 0)
