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
end
