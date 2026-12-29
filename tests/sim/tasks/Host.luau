-- The frame around the tasks, played with a stand-in game: K = right, M = wrong, F = finish, X = error.
return function(me: any, api: any)
	local Sim, read, check, phase = api.Sim, api.read, api.check, api.phase
	local ID, client = "SignalSwitcher", api.client
	local Player = getmetatable(me).__index
	local ctx: any = nil
	local cleaned = 0
	local folder = client.scripts.Client.tasks
	local modules = {}
	local function standIn(name: string)
		local module = Sim.require(folder[name])
		modules[name] = module.play
		module.play = function(given)
			ctx = given
			given.status("Stand-in for the robot")
			given.key(Sim.E.KeyCode.K, function()
				given.good("Nice")
			end)
			given.key(Sim.E.KeyCode.M, function()
				given.mistake("Oops")
			end)
			given.key(Sim.E.KeyCode.F, given.finish)
			given.key(Sim.E.KeyCode.X, function()
				error("a mistake in the task module")
			end)
			given.cleanup(function()
				cleaned += 1
			end)
		end
	end
	for _, name in { "WallBuilder", ID, "StationDisplay" } do
		if folder:FindFirstChild(name) then
			standIn(name)
		else
			local fake = Sim.newInstance("ModuleScript", client)
			fake._name = name
			fake._data = folder[ID]._data -- its own copy of the module
			Sim.setParent(fake, folder)
			standIn(name)
		end
	end
	local function button(name: string)
		me:click(me:button("Task", name), name)
	end
	local function start()
		if phase() == "closed" then
			api.open(ID)
		end
		button("Start")
		api.waitPhase("playing", 4)
	end
	local function text(part: string): boolean
		return #me:all("Task", function(o)
			return o._class.name == "TextLabel" and string.find(read(o, "Text"), part, 1, true) ~= nil
		end) > 0
	end

	Player.context = "leave the briefing"
	api.open(ID)
	check(
		phase() == "briefing" and not client.controls.on,
		"the briefing does not open or the player can walk"
	)
	check(not me:gui("Hud") or not read(me:gui("Hud"), "Enabled"), "the HUD is still there")
	me:click(me:button("Task", "Level2"), "locked level")
	button("Back")
	api.idle("after the briefing")

	Player.context = "one round with mistakes"
	start()
	local from = Sim.now
	for _ = 1, 3 do
		me:key("K")
	end
	check(text("×3"), "no combo 3")
	me:key("M")
	check(text("Backup Line"), "the Backup Line does not show")
	me:key("M")
	me:key("M")
	Sim.run(math.max(0, 11 - (Sim.now - from)))
	me:key("F")
	check(not ctx.alive(), "alive after finish")
	ctx.good()
	ctx.mistake()
	ctx.finish()
	api.waitPhase("result", 3)
	Sim.run(3)
	check(api.state().tasks[ID].stars == 2, `3 mistakes, one caught: {api.state().tasks[ID].stars} stars`)
	check(text("Level 2 unlocked"), "the new level is not shown")

	Player.context = "again"
	from = Sim.now
	me:key("R")
	api.waitPhase("playing", 2)
	check(Sim.now - from < 1.1, `again takes {Sim.now - from} s`)
	check(cleaned == 1, "the first round is not cleaned up")
	Sim.run(1)
	me:key("F") -- faster than the server believes: the host sends it again
	api.waitPhase("result", 14)
	Sim.run(1)
	Player.context = "next level"
	me:key("E")
	api.waitPhase("playing", 2)
	check(ctx.level == 2, "next level is " .. ctx.level)
	me:key("Q")
	api.idle("after Q in a round")

	Player.context = "leave button"
	start()
	button("Leave")
	api.idle("after the leave button")

	Player.context = "leave during the countdown"
	api.open(ID)
	button("Start")
	Sim.run(0.5)
	me:key("Escape")
	api.idle("after Esc in the countdown")

	Player.context = "error in a task"
	start()
	me:key("X")
	Sim.run(0.5)
	check(phase() == "briefing" and text("hiccup"), "no friendly message after an error")
	for i = #Sim.warnings, 1, -1 do
		if string.find(Sim.warnings[i].message, "a mistake in the task module", 1, true) then
			table.remove(Sim.warnings, i)
		end
	end
	start()
	me:key("Q")
	api.idle("after an error and a new round")

	Player.context = "death in a round"
	start()
	Sim.as(Sim.server, function()
		read(client.serverPlayer, "Character"):FindFirstChild("Humanoid").Health = 0
	end)
	Sim.run(7)
	api.idle("after death")

	Player.context = "taken to another floor"
	start()
	local state = table.clone(api.state())
	state.place, state.task = "EF1", nil
	api.push(state)
	api.idle("after a teleport")
	Player.context = "refusals"
	for _, case in
		{
			{ "another floor", { place = "EF1" } },
			{ "clock in", { clockedIn = false } },
			{ "say hello", { met = {} } },
		} :: { { any } }
	do
		state = api.saved(ID)
		for key, value in case[2] do
			state[key] = value
		end
		api.push(state)
		api.open(ID)
		check(text(case[1]), "no line about: " .. case[1])
		button("Start")
		check(phase() == "briefing", "started although it is refused")
		me:key("Q")
		api.idle("after a refusal")
	end
	state = api.saved(ID)
	state.tasks = {}
	api.push(state)
	api.open("ExamMSol")
	check(text("5 stars"), "the exam does not say how many stars it needs")
	me:key("Q")
	api.idle("after the refused exam")

	Player.context = "lost round on the server"
	state = api.saved(ID)
	state.task = { id = ID, level = 1, seed = 1, startedAt = 0 }
	api.push(state)
	start()
	check(phase() == "playing", "an old round blocks the new one")
	me:key("Q")
	api.idle("after the old round")

	Player.context = "exam failed, then passed"
	api.push(api.saved("ExamMSol"))
	api.open("ExamMSol")
	local function exam(mistakes: number)
		for part = 1, 3 do
			api.waitPhase("part", 4)
			Sim.run(0.4)
			me:key("E")
			api.waitPhase("playing", 4)
			check(ctx.exam and ctx.level == 2, "the part is not an exam part")
			for _ = 1, mistakes do
				me:key("M")
			end
			Sim.run(12)
			me:key("F")
			if part == 1 then
				Sim.run(0.1)
			end
		end
		api.waitPhase("result", 4)
		Sim.run(3)
	end
	button("Start")
	exam(4)
	check(text("Almost"), "12 mistakes are not a failed exam")
	check(not api.state().passed.MSol, "the exam counts as passed")
	me:key("R")
	exam(1)
	check(text("Magnetic Gloves"), "the new tool is not shown")
	check(api.state().passed.MSol, "the exam is not passed")
	me:key("E")
	api.idle("after the exam")

	Player.context = "leave an exam"
	api.open("ExamMSol")
	button("Start")
	api.waitPhase("part", 3)
	Sim.run(1)
	me:key("Q")
	check(phase() == "part", "one Q is enough to give up the exam")
	Sim.run(0.4)
	me:key("Q")
	api.idle("after giving up")
	for name, play in modules do
		Sim.require(folder[name]).play = play
	end
end
