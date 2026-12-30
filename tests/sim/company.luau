--[[
The career after the six departments, in the fake Roblox with the real server: project table, promotion letter, globe,
business upgrades, handover, money while away.
    lune run tests/sim/company.luau        SIZE=1920x1080 changes the screen, CALM=1 = reduced motion
Exit code 1 when something was found. Prompts are used where the map has them, else the Bus event.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox") :: any

local Sim = require("./runtime")
local Player = require("./player")
local Game = require("../../src/shared/Game") :: any
local Company = require("../../src/shared/Company") :: any
local Departments = require("../../src/shared/Departments") :: any
local Projects = require("../../src/shared/Projects") :: any
local read = Sim.read

local size = string.split(process.env.SIZE or "1280x720", "x")
local calm = process.env.CALM ~= nil

-- A save of this rank: everything before it is finished.
local function career(rank: number, changes: { [string]: any }?): any
	local save = Game.new()
	save.step, save.chip, save.clockedIn, save.place = "Done", true, true, "EF1Top"
	save.money, save.xp, save.laptop, save.minutes = 30000, 4000, 10, 540
	save.settings = table.clone(save.settings)
	save.settings.reducedMotion = calm
	save.passed, save.met, save.projects = {}, {}, {}
	for _, dept in Departments.list do
		if dept.id ~= "Board" or rank >= 4 then
			save.passed[dept.id] = true
		end
		save.met[dept.id] = dept.id ~= "Board" or rank >= 3
	end
	for _, project in Projects.list do
		if project.tier < rank then
			save.projects[project.id] = 2
		end
	end
	for name, value in changes or {} do
		save[name] = value
	end
	assert(Departments.rank(save) == rank, "rank")
	return save
end

local bus: any, store: any, uikit: any
Sim.onRequire.Bus = function(module)
	bus = module
end
Sim.onRequire.Store = function(module)
	store = module
end
Sim.onRequire.UIKit = function(module)
	uikit = module
end
Sim.startServer()
local PlayerData = Sim.require(Sim.server.game:GetService("ServerScriptService").Server.PlayerData)
-- the player was away for two hours
local away = career(4, { upgrades = { Scripts = 50 }, sites = 1, money = 1000 })
PlayerData.load = function(player)
	away.savedAt = Sim.server.game:GetService("Workspace"):GetServerTimeNow() - 7200
	PlayerData.set(player, away)
	return away
end
local client =
	Sim.join(4242, { viewport = roblox.Vector2.new(tonumber(size[1]), tonumber(size[2])), touch = false })
local me = Player.new(client)
me:untilTrue("client is ready", 30, function()
	local script = client.scripts and client.scripts:FindFirstChild("Client")
	return script and script:GetAttribute("Ready")
end)

local found = 0
local function check(ok: any, text: string)
	print((if ok then "ok    " else "FAIL  ") .. text)
	found += if ok then 0 else 1
end
local function picture(_name: string) end -- build tools put a camera in here
local function state(): any
	return store.get()
end
local function fire(name: string, ...)
	local args = table.pack(...)
	Sim.as(client, function()
		bus.fire(name, table.unpack(args))
	end)
	Sim.flush()
end
local function set(save: any)
	PlayerData.set(client.serverPlayer, save)
	Sim.as(Sim.server, function()
		Sim.server.game
			:GetService("ReplicatedStorage").Remotes.State
			:FireClient(client.serverPlayer, save, {})
	end)
	Sim.run(0.5)
end
local function give(changes: { [string]: any })
	local new = table.clone(PlayerData.get(client.serverPlayer))
	for name, value in changes do
		new[name] = value
	end
	set(new)
end
local function shown(name: string): boolean
	return read(me:gui(name), "Enabled")
end
local function free(where: string)
	Sim.run(0.6)
	check(not uikit.isBusy(), "nothing is busy " .. where)
	check(shown("Hud"), "HUD is back " .. where)
	check(math.abs(read(client.camera, "FieldOfView") - 70) < 0.5, "field of view is back " .. where)
	check(client.workspace:FindFirstChild("GlobeStage") == nil, "no stage is left " .. where)
end
local function named(gui: string, name: string): any
	return me:gui(gui):FindFirstChild(name, true)
end
local function click(gui: string, name: string)
	local button = named(gui, name)
	if not button then
		check(false, `button {name} in {gui}`)
		return
	end
	me:click(button, name)
	Sim.run(0.3)
end

-- While you were away ------------------------------------------------------------------------------
me:untilTrue("the card about the time away", 6, function()
	return shown("Moments")
end)
Sim.run(3)
check(named("Moments", "Money") ~= nil, "it shows money")
check(state().money > 1000, "and the money is there")
picture("away")
me:key("Escape")
free("after the card")
print("time away: money is now", state().money)

-- Rank 0: the final exam ------------------------------------------------------------------------------
set(career(0))
if not (me:tagged("Interact", "Action", "Projects") and me:interact("Projects")) then
	fire("OpenProjects")
end
Sim.run(0.6)
check(shown("Projects"), "the project table opens")
check(
	named("Projects", "ExamFinal") ~= nil and named("Projects", "ProjectNacht") ~= nil,
	"all folders lie there"
)
me:key("P")
check(not shown("Phone"), "no phone over the table")
click("Projects", "ProjectKabel")
me:key("E")
Sim.run(0.5)
check(shown("Projects") and state().task == nil, "a locked project does not start")
me:key("Left")
me:key("E")
Sim.run(1)
check(not shown("Projects") and shown("Task"), "E starts the final exam in the task screen")
check(me:gui("Task"):GetAttribute("Phase") == "briefing", "first its briefing")
picture("exam-briefing")
me:key("Q")
free("after the briefing")
fire("OpenGlobe")
fire("OpenHandover")
Sim.run(0.5)
check(not shown("Globe") and not shown("Handover"), "globe and cap are for the CEO only")

-- Rank 1 and 2 -------------------------------------------------------------------------------------------
set(career(1))
fire("OpenProjects")
Sim.run(0.6)
click("Projects", "ProjectWackel")
click("Projects", "Start")
Sim.run(0.7)
check(shown("Task"), "a click starts a project")
picture("project-briefing")
click("Task", "Start")
Sim.run(0.6)
check(state().task ~= nil and state().task.id == "ProjectWackel", "the server runs the project")
me:key("Q")
me:key("Q")
Sim.run(1.2)
if shown("Task") then
	me:key("Q")
	Sim.run(1)
end
check(state().task == nil, "and stops it again")
free("after a project")
-- the last project of the rank, finished by the server
local almost = career(2)
almost.projects.ProjectNeustart = nil
almost.task = { id = "ProjectNeustart", level = 2, seed = 1, startedAt = 1 }
set(almost)
Sim.as(client, function()
	store.send({ type = "FinishTask", task = "ProjectNeustart", mistakes = 0 })
end)
Sim.run(3)
check(shown("Moments") and named("Moments", "Protocol") ~= nil, "the customer signs")
me:key("E")
Sim.run(1.6)
check(shown("Moments") and named("Moments", "Letter") ~= nil, "then the letter for the next rank")
Sim.run(3)
me:key("Q")
free("after the letter")
for rank = 2, 3 do
	set(career(rank))
	fire("OpenProjects")
	Sim.run(0.6)
	check(shown("Projects"), "table with rank " .. rank)
	click("Projects", "Leave")
	free("after the table with rank " .. rank)
end

-- Rank 4: the globe ------------------------------------------------------------------------------------------
set(career(4, { money = 2e7, upgrades = { Scripts = 20 } }))
Sim.run(1)
if not (me:tagged("Interact", "Action", "Globe") and me:interact("Globe")) then
	fire("OpenGlobe")
end
Sim.run(2.6)
check(shown("Globe"), "the globe opens")
check(client.workspace:FindFirstChild("GlobeStage") ~= nil, "on its stage")
picture("globe-first")
for i = 1, 3 do
	local money = state().money
	if i == 2 then
		click("Globe", "BuySite")
	else
		me:key("E")
	end
	Sim.run(1.6)
	check(state().sites == i, `place {i}: {Company.sites[i].town}`)
	check(state().money < money, "it costs money")
	if i == 1 then
		picture("globe-buy")
	end
	Sim.run(5)
end
click("Globe", "Amount2")
local before = state().money
click("Globe", "BuyContracts")
Sim.run(0.6)
check(state().upgrades.Contracts == 10, "x10 buys ten contracts")
check(state().money < before, "for their real price")
click("Globe", "Amount3")
click("Globe", "BuyTeams")
Sim.run(0.6)
check((state().upgrades.Teams or 0) > 1, `Max buys {state().upgrades.Teams} teams`)
me:key("Left")
me:key("Up")
Sim.run(1)
me:key("E") -- back to the next place first, nothing is bought from far away
Sim.run(1.2)
check(state().sites == 3 and shown("Globe"), "E looks at the next place first")
click("Globe", "Slot1")
Sim.run(1)
picture("globe-europe")
me:key("Escape")
free("after the globe")
-- closed in the middle of the first flight, and in the middle of a new place
fire("OpenGlobe")
Sim.run(0.15)
me:key("Q")
free("after half a flight")
give({ money = 1e9 })
fire("OpenGlobe")
Sim.run(2)
me:key("E")
Sim.run(0.8)
me:key("Q")
free("after half a celebration")
check(state().sites == 4, "the place is bought anyway")
-- the last one is the Moon
give({ money = 9e14, sites = 23 })
fire("OpenGlobe")
Sim.run(2.6)
picture("globe-moon-before")
me:key("E")
Sim.run(5.5)
check(state().sites == 24, "the Moon")
picture("globe-moon")
Sim.run(5)
me:key("E")
me:key("Right")
Sim.run(0.5)
me:key("Q")
free("after the Moon")
-- death in front of the globe
fire("OpenGlobe")
Sim.run(2)
Sim.as(Sim.server, function()
	read(client.serverPlayer, "Character"):FindFirstChild("Humanoid").Health = 0
end)
Sim.run(8)
free("after death")

-- Boost next to the money ------------------------------------------------------------------------------------
local function clock(): number
	return client.workspace:GetServerTimeNow()
end
give({ boostUntil = clock() + 200 })
Sim.run(1.2)
local boost = named("Hud", "Boost")
check(boost ~= nil and read(boost, "Visible"), "the boost clock runs")
picture("hud")
give({ boostUntil = 0 })
Sim.run(1.2)
check(boost ~= nil and not read(boost, "Visible"), "and goes away")

-- Phone --------------------------------------------------------------------------------------------------------
me:key("P")
Sim.run(0.6)
for _, tab in { "Tasks", "Upgrades", "Career" } do
	me:click(me:button("Phone", tab), tab)
	Sim.run(0.5)
	picture("phone-" .. tab)
	if tab == "Upgrades" then
		check(named("Phone", "CardAcademy") ~= nil, "the phone sells the academy")
	elseif tab == "Tasks" then
		check(named("Phone", "Company") ~= nil, "the phone knows the company")
	end
end
me:key("P")
free("after the phone")

-- Handover -------------------------------------------------------------------------------------------------------
give({ runEarned = 1e9 })
fire("OpenHandover")
Sim.run(0.6)
check(shown("Handover"), "the cap can be looked at early")
me:key("E")
Sim.run(2.5)
check(state().handovers == 0, "but it does not work")
me:key("Q")
free("after the early look")
give({ runEarned = 6e11, legacy = 0 })
fire("OpenHandover")
Sim.run(0.6)
local hold = named("Handover", "Hold")
local press = me:down(me:centre(hold))
Sim.run(1)
me:up(press, me:centre(hold))
Sim.run(1)
check(state().handovers == 0, "a short press is not enough")
press = me:down(me:centre(hold))
Sim.run(2.6)
me:up(press, me:centre(hold))
Sim.run(0.5)
check(state().handovers == 1 and state().legacy > 80, `handed over, legacy {state().legacy}`)
check(state().sites == 0 and state().money < 100, "the company starts again")
Sim.run(4)
picture("handover-scene")
me:key("E")
me:key("E")
Sim.run(0.5)
me:key("Escape")
Sim.run(0.8)
check(named("Handover", "DarkGlobe") ~= nil, "Esc in the scene goes to its end")
me:key("Escape")
free("after the handover")
fire("OpenGlobe")
Sim.run(2.6)
picture("globe-legacy")
me:key("Q")
free("at the end")

local function list(title: string, items: { any })
	print(`{title}: {#items}`)
	for _, item in items do
		print("  ", item.file, item.line, item.message)
	end
end
list("script errors", Sim.errors)
list("warnings", Sim.warnings)
print(`play findings: {#Player.bugs}`)
for _, text in Player.bugs do
	print("   " .. text)
end
print(if found == 0 then "company: all good" else `company: {found} checks failed`)
process.exit(if found + #Sim.errors + #Player.bugs > 0 then 1 else 0)
