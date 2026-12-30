-- Project table, globe, handover and the big moments after the six departments.
return function(api: any)
	local Projects: any
	api.Sim.as(api.client, function()
		Projects = api.Sim.require(api.client.game:GetService("ReplicatedStorage").Shared.Projects)
	end)
	local DEPTS = { "MSol", "ITSol", "FirstLevel", "ITCore", "Production" }
	-- a player with this rank on the top floor
	local function rank(level: number, changes: { [string]: any }?)
		local passed, met, projects, tasks = {}, { Board = level >= 3 }, {}, {}
		for _, id in DEPTS do
			passed[id], met[id] = true, true
		end
		passed.Board = level >= 4 or nil
		for i, project in Projects.list do
			if project.tier < level then
				projects[project.id] = (i * 2) % 3 + 1
			end
		end
		local base: { [string]: any } = {
			place = "EF1Top",
			passed = passed,
			met = met,
			projects = projects,
			tasks = tasks,
			laptop = 10,
			money = 48200,
			xp = 4200,
			day = 31,
			laptopOpen = false,
			upgrades = { Certificates = 12, Scripts = 30, Coffee = 6 },
			sites = 0,
			legacy = 0,
			handovers = 0,
			runEarned = 0,
			boostUntil = 0,
			savedAt = 0,
			incomeRest = 0,
		}
		for name, value in changes or {} do
			base[name] = value
		end
		api.career(base)
	end
	local ALL = { "projects-0", "projects-1", "projects-2" }
	api.group(ALL, function()
		for level = 0, 2 do
			rank(level, if level == 1 then { projects = { ExamFinal = 2, ProjectKabel = 3, ProjectFunkloch = 1 } } else nil)
			api.fire("OpenProjects")
			api.run(0.6)
			api.save("projects-" .. level)
			api.me:key("Q")
			api.run(0.5)
		end
	end)
	local function moment(name: string, level: number, effect: any, seconds: number, changes: any)
		api.group({ name }, function()
			rank(level, changes)
			api.push({}, { effect })
			api.run(seconds)
			api.save(name, "ef1-lobby")
			api.me:key("E")
			api.run(0.8)
		end)
	end
	moment("moment-away", 4, { type = "WelcomeBack", money = 48213000, seconds = 28800, share = 0.35 }, 4)
	moment("moment-project", 1, { type = "ProjectDone", project = "ProjectWackel", stars = 2 }, 3.6, {
		projects = { ExamFinal = 2, ProjectKabel = 3, ProjectWackel = 2 },
	})
	local names = { "Technician", "Project lead", "Head of department", "CEO" }
	for i, name in names do
		moment("moment-rank" .. i, i, { type = "Promoted", rank = i, name = name }, 5)
	end
	moment("moment-swap", 4, { type = "Promoted", rank = 4, name = "CEO" }, 2)
	api.group({ "globe-0", "globe-7", "globe-buy", "globe-24" }, function()
		local rich = { Certificates = 25, Scripts = 50, Coffee = 8, Contracts = 60, Teams = 41, DataCentre = 12, Academy = 3 }
		rank(4, { money = 1200000, upgrades = { Scripts = 50, Contracts = 12, Teams = 4 } })
		api.fire("OpenGlobe")
		api.run(2.5)
		api.save("globe-0", "globe-stage")
		api.me:key("Q")
		api.run(0.6)
		rank(4, { money = 412000000, upgrades = rich, sites = 7, legacy = 33, boostUntil = 4e9 })
		api.fire("OpenGlobe")
		api.run(2.5)
		api.save("globe-7", "globe-stage")
		api.push({ sites = 8, money = 90000000 }, { { type = "SiteOpened", id = "Berlin", count = 8, last = false } })
		api.run(2.5)
		api.save("globe-buy", "globe-stage")
		api.run(4)
		api.me:key("Q")
		api.run(0.6)
		rank(4, { money = 3.4e15, upgrades = rich, sites = 24, legacy = 288 })
		api.fire("OpenGlobe")
		api.run(2.5)
		api.save("globe-24", "globe-stage")
		api.me:key("Q")
		api.run(0.6)
	end)
	api.group({ "handover", "handover-early", "handover-scene", "handover-end" }, function()
		local rich = { Certificates = 25, Scripts = 50, Coffee = 8, Contracts = 60, Teams = 41, DataCentre = 12, Academy = 3 }
		rank(4, { money = 1200000, upgrades = rich, sites = 3, runEarned = 2.4e9 })
		api.fire("OpenHandover")
		api.run(0.8)
		api.save("handover-early")
		api.me:key("Q")
		api.run(0.6)
		rank(4, { money = 7.3e10, upgrades = rich, sites = 14, runEarned = 5e11, legacy = 33 })
		api.fire("OpenHandover")
		api.run(0.8)
		api.save("handover")
		api.push(
			{ money = 0, sites = 0, runEarned = 0, legacy = 121, upgrades = { Certificates = 25 } },
			{ { type = "HandedOver", points = 88, legacy = 121, count = 2 } }
		)
		api.run(8.6)
		api.save("handover-scene")
		api.run(9)
		api.save("handover-end")
		api.me:key("E")
		api.run(0.6)
	end)
	-- phone and HUD of each rank
	api.group({ "career-0", "career-1", "career-3", "career-4", "business-2", "business-4", "hud-boost", "hud-head" }, function()
		local function tab(name: string)
			api.me:click(api.me:button("Phone", name), name)
			api.run(0.5)
		end
		rank(0, { upgrades = { Scripts = 12 } })
		api.key("P")
		tab("Tasks")
		for _, level in { 0, 1, 3, 4 } do
			rank(level, if level == 4 then { sites = 7, legacy = 33, runEarned = 2e9, money = 4.2e6 } else nil)
			api.run(0.4)
			api.save("career-" .. level, "ef1-comsol")
		end
		tab("Upgrades")
		for _, level in { 4, 2 } do
			rank(level, { money = 90000, upgrades = { Scripts = 50, Contracts = 14, Teams = 3 } })
			api.run(0.4)
			api.me:reveal(api.me:button("Phone", "BuyContracts"))
			api.run(0.2)
			api.save("business-" .. level, "ef1-comsol")
		end
		api.key("P")
		rank(3, { streak = 4, laptopOpen = true })
		api.run(1.5)
		api.save("hud-head", "ef1-comsol")
		local now = api.client.workspace:GetServerTimeNow()
		rank(4, { money = 7.375e14, upgrades = { Scripts = 50, DataCentre = 40 }, sites = 20, streak = 5, laptopOpen = true, boostUntil = now + 252 })
		api.run(1.5)
		api.save("hud-boost", "ef1-comsol")
	end)
end
