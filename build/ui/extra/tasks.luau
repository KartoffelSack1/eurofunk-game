-- The frame around the department tasks and the Signal Switcher, played for real against the pure Game reducer.
return function(api: any)
	local fs = require("@lune/fs")
	local Game = require("../../../src/shared/Game") :: any
	local me, Sim, client = api.me, api.Sim, api.client
	local now = 0
	local seedShift = 0
	local oldSend = api.store.send
	local function server(on: boolean)
		api.store.send = if on
			then function(action)
				now += 20
				local after, effects = Game.apply(api.state, action, now + seedShift)
				local changes = table.clone(after)
				changes.task = after.task or "nil"
				api.push(changes, effects)
			end
			else oldSend
	end
	local function phase(name: string)
		me:untilTrue("phase " .. name, 12, function()
			return me:gui("Task"):GetAttribute("Phase") == name
		end)
	end
	local function start(id: string, level: number?)
		api.fire("OpenTask", id)
		api.run(0.7)
		if level then
			me:click(me:button("Task", "Level" .. level), "level")
		end
		me:click(me:button("Task", "Start"), "Start")
		api.run(0.1)
	end
	local function leave()
		for _ = 1, 3 do
			if me:gui("Task"):GetAttribute("Phase") ~= "closed" then
				api.key("Q")
			end
		end
		api.run(1)
	end
	-- the wall is on a SurfaceGui in the studio, which a page cannot show: play in front of the backdrop
	local stations = client.tags.Station
	local function flat(on: boolean)
		client.tags.Station = if on then {} else stations
	end
	local solved: any
	local function answers(count: number, slow: number)
		solved = solved or (require("../../../tests/sim/tasks/SignalSwitcher") :: any)
		local round = 0
		-- plays until `count` wishes are done
		local alive = true
		solved(me, {
			Sim = Sim,
			read = api.read,
			client = client,
			level = api.level,
			check = function() end,
			alive = function()
				round += 1
				local now_ = me:gui("Task"):GetAttribute("Phase") == "playing"
				return alive and now_ and api.served() < count
			end,
		})
		api.run(slow)
	end
	api.served = function(): number -- lit lamps on the wall
		local wall = client.playerGui:FindFirstChild("Wall", true)
		local lit = 0
		for _, bit in if wall then wall:GetChildren() else {} do
			if
				bit._class.name == "Frame"
				and api.read(bit, "Size").Y.Offset == 6
				and api.read(bit, "BackgroundColor3").R > 0.9
			then
				lit += 1
			end
		end
		return lit
	end
	local function ready(changes: any?)
		local base = {
			step = "Done",
			chip = true,
			clockedIn = true,
			place = "EF2Top",
			met = { MSol = true },
			passed = {},
			tasks = {},
			task = "nil",
			trip = "nil",
			upgrades = {},
			laptop = 3,
			streak = 0,
			day = 4,
			minutes = 600,
			money = 250,
			xp = 420,
		}
		for key, value in changes or {} do
			base[key] = value
		end
		api.push(base)
	end

	api.group({ "task-briefing", "task-briefing-new", "task-refused", "task-count" }, function()
		server(true)
		flat(true)
		ready()
		api.fire("OpenTask", "SignalSwitcher")
		api.run(1)
		api.save("task-briefing-new")
		leave()
		ready({
			streak = 3,
			day = 1,
			tasks = { SignalSwitcher = { level = 2, stars = 2, plays = 3 } },
		})
		for day = 1, 3 do -- the day on which this task is the urgent one
			api.push({ day = day })
			if (require("../../../src/shared/Departments") :: any).rush(api.state) == "SignalSwitcher" then
				break
			end
		end
		api.fire("OpenTask", "SignalSwitcher")
		api.run(1)
		api.save("task-briefing")
		me:click(me:button("Task", "Start"), "Start")
		api.run(0.3)
		api.save("task-count")
		leave()
		ready({ clockedIn = false })
		api.fire("OpenTask", "SignalSwitcher")
		api.run(1)
		api.save("task-refused")
		leave()
		flat(false)
		server(false)
	end)

	for level = 1, 3 do
		local a, b, c = `switch-{level}`, `switch-{level}-late`, `switch-{level}-end`
		api.group({ a, b, c }, function()
			server(true)
			flat(true)
			api.level = level
			ready({ tasks = { SignalSwitcher = { level = level, stars = 1, plays = 3 } } })
			start("SignalSwitcher", level)
			phase("playing")
			if level > 1 then
				answers(if level == 2 then 8 else 9, 2)
			else
				api.run(1.4)
			end
			api.save(a)
			-- a source in the hand
			me:key("Three")
			local over = me:button("Task", "Screen2")
			if over then
				local at = me:centre(over)
				local press = { sunk = true, input = nil }
				me:move(press, at)
			end
			api.run(if level == 3 then 7 else 9)
			api.save(b)
			me:key("Three")
			answers(99, 2.2)
			api.save(c)
			phase("result")
			api.run(1)
			leave()
			flat(false)
			server(false)
		end)
	end

	-- In the studio: the page has a hole where the board is. Prints the camera for tools/render/render.sh (FOV=50).
	api.group({ "switch-studio", "switch-studio-brief" }, function()
		server(true)
		api.level = 2
		ready({ tasks = { SignalSwitcher = { level = 2, stars = 2, plays = 3 } } })
		api.fire("OpenTask", "SignalSwitcher")
		api.run(1.5)
		api.save("switch-studio-brief", "switch-room")
		me:click(me:button("Task", "Start"), "Start")
		phase("playing")
		answers(8, 2)
		local at = api.read(client.camera, "CFrame")
		print("camera", at.Position, "looks at", at.Position + at.LookVector * 10)
		api.save("switch-studio", "switch-room")
		local wall = client.playerGui:FindFirstChild("SignalSwitcherWall")
		local args = (require("@lune/process") :: any).args
		if wall then
			local page = (require("../html") :: any).page(client, nil, args[2], wall)
			fs.writeFile(`{args[1]}/switch-studio-wall.html`, page)
		end
		leave()
		server(false)
	end)

	api.group({ "task-mistake", "task-result", "task-result-2", "task-caught" }, function()
		server(true)
		flat(true)
		api.level = 1
		ready({ streak = 2, tasks = { WallBuilder = { level = 2, stars = 2, plays = 1 } } })
		start("SignalSwitcher", 1)
		phase("playing")
		answers(99, 0)
		phase("result")
		api.run(1.1)
		api.save("task-result-2")
		api.run(1.6)
		api.save("task-result")
		me:key("E")
		phase("playing")
		api.run(3)
		me:key("One")
		me:click(me:button("Task", "Screen1"), "1")
		api.run(0.15)
		api.save("task-caught")
		for i = 2, 5 do
			me:key(({ "One", "Two", "Three", "Four", "Five" })[i])
			me:click(me:button("Task", "Screen" .. (i % 4 + 1)), "x")
			api.run(0.12)
		end
		api.save("task-mistake")
		leave()
		flat(false)
		server(false)
	end)

	api.group({ "exam-story", "exam-part", "exam-passed", "exam-failed" }, function()
		server(true)
		flat(true)
		local tasks = {}
		for _, id in { "WallBuilder", "SignalSwitcher", "StationDisplay" } do
			tasks[id] = { level = 2, stars = 2, plays = 2 }
		end
		-- the games themselves are not the point here
		local folder = client.scripts.Client.tasks
		local old = {}
		local wrong = 0
		for id in tasks do
			local module = folder:FindFirstChild(id)
			if module then
				local task_ = Sim.require(module)
				old[id] = { task_, task_.play }
				task_.play = function(ctx)
					for _ = 1, if id == "WallBuilder" then wrong else wrong // 2 do
						ctx.mistake()
					end
					ctx.after(0.2, ctx.finish)
				end
			end
		end
		local function exam(name: string)
			ready({ tasks = tasks })
			start("ExamMSol")
			for i = 1, 3 do
				phase("part")
				api.run(0.5)
				if i == 2 then
					api.save("exam-part")
				end
				me:key("E")
				api.run(2.1)
			end
			phase("result")
			api.run(3.4)
			api.save(name)
			leave()
		end
		ready({ tasks = tasks })
		api.fire("OpenTask", "ExamMSol")
		api.run(1)
		api.save("exam-story")
		leave()
		exam("exam-passed")
		wrong = 7
		exam("exam-failed")
		for _, pair in old do
			pair[1].play = pair[2]
		end
		flat(false)
		server(false)
	end)
end
