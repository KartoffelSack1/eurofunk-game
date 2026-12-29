-- Steers the light with keys (and with the mouse at every third step), follows the solver, does all repairs, and makes
-- one mistake on purpose: waits in the traffic (level 2), pulls the line too far (level 3).
local roblox = require("@lune/roblox") :: any
local Logic = require("../../../src/shared/tasks/RemoteRescueLogic") :: any
local V2, V3 = roblox.Vector2, roblox.Vector3

return function(me: any, api: any)
	local Sim, read, client, check = api.Sim, api.read, api.client, api.check
	local shot = api.shot or function() end
	local folder = api.ctx.world:FindFirstChild("Board")
	local function get(name: string): any
		return folder:GetAttribute(name)
	end
	local function aim(at: any): any
		local camera, view = client.camera, client.viewport
		local p = read(camera, "CFrame"):PointToObjectSpace(at)
		local half = math.tan(math.rad(read(camera, "FieldOfView") / 2)) * -p.Z
		return V2.new(
			(p.X / half * view.Y / view.X + 1) / 2 * view.X,
			(1 - p.Y / half) / 2 * view.Y - client.insets.top
		)
	end
	-- the map as the solver knows it
	local map: any = {
		edges = {},
		nodes = {},
		next = {},
		devices = {},
		switches = {},
		relays = {},
		trucks = {},
		speed = Logic.levels[api.level].speed,
		tether = if api.level == 3 then Logic.TETHER else nil,
	}
	for i, line in string.split(get("Map"), "\n") do
		local n = string.split(line, " ")
		local v = {}
		for k, text in n do
			v[k] = tonumber(text) or 0
		end
		if i == 1 then
			map.cols, map.rows, map.start = v[1], v[2], v[3]
		elseif n[1] == "e" then
			table.insert(
				map.edges,
				{ a = v[2], b = v[3], oneWay = v[4] == 1, door = if v[5] > 0 then v[5] else nil }
			)
			map.nodes[v[2]], map.nodes[v[3]] = true, true
		elseif n[1] == "d" then
			table.insert(map.devices, { node = v[2] })
		elseif n[1] == "s" then
			table.insert(map.switches, v[2])
		elseif n[1] == "r" then
			table.insert(map.relays, v[2])
		else
			table.insert(map.trucks, { speed = v[2], phase = v[3], path = table.move(v, 4, #v, 1, {}) })
		end
	end
	for node in map.nodes do
		map.next[node] = {}
	end
	for i, e in map.edges do
		table.insert(map.next[e.a], { to = e.b, edge = i })
		table.insert(map.next[e.b], { to = e.a, edge = i })
	end
	local run = Logic.newRun(map)

	-- the map must be on the screen and below the header
	me:wait(1)
	local panel = folder:FindFirstChild("Panel")
	for _, corner in { V3.new(1, 0.96, 0), V3.new(-1, -1, 0) } do
		local p = aim(read(panel, "CFrame") * (read(panel, "Size") * corner / 2))
		check(p.X > 0 and p.X < client.viewport.X, "the map is wider than the screen")
		check(p.Y < client.viewport.Y - client.insets.top, "the map is cut at the bottom")
		check(p.Y > client.viewport.Y * 0.06, "the map is under the header")
	end
	shot("start")

	local press: any = nil
	local pressAt: any = nil
	local function stop()
		for _, key in { "W", "A", "S", "D" } do
			client.keys[key] = nil
		end
		if press then
			me:up(press, pressAt)
			press = nil
		end
	end
	local count = 0
	-- one step to a node next to the light, true when it is there
	local function go(node: number, seconds: number, mouse: boolean): boolean
		local from = get("Node")
		if node == from then
			stop()
			me:wait(1.06 / map.speed)
			return true
		end
		local ax, ay = Logic.place(map, from)
		local bx, by = Logic.place(map, node)
		if mouse then
			for _, key in { "W", "A", "S", "D" } do
				client.keys[key] = nil
			end
			local joints = read(folder:FindFirstChild("Light"), "CFrame")
			local right = read(client.camera, "CFrame")
			pressAt =
				aim(joints.Position + right.RightVector * (bx - ax) * 3 + right.UpVector * (by - ay) * 3)
			if press then
				me:move(press, pressAt)
			else
				press = me:down(pressAt)
			end
		else
			if press then
				me:up(press, pressAt)
				press = nil
			end
			client.keys.D, client.keys.A = bx > ax or nil, bx < ax or nil
			client.keys.W, client.keys.S = by > ay or nil, by < ay or nil
		end
		local limit = Sim.now + seconds
		while get("Node") == from and get("Phase") == "run" and Sim.now < limit do
			Sim.frame()
		end
		return get("Node") == node
	end
	local function flash(): boolean
		return #me:all("Task", function(o)
			return o.Name == "Flash"
		end) > 0
	end

	local function repair(index: number)
		stop()
		me:wait(0.5)
		shot("repair-" .. get("Job"))
		local limit = Sim.now + 25
		local missed = false
		while get("Phase") == "repair" and Sim.now < limit do
			if not get("Ready") then
				Sim.frame()
			elseif get("Job") == "restart" then
				client.keys.E = true
				local input = Sim.newInstance("InputObject", client)
				input._props.UserInputType, input._props.KeyCode =
					roblox.Enum.UserInputType.Keyboard, roblox.Enum.KeyCode.E
				input._props.Position = V3.new()
				input._props.UserInputState = roblox.Enum.UserInputState.Begin
				Sim.as(client, function()
					client.input.InputBegan:Fire(input, false)
				end)
				local until_ = if missed then get("From") + 0.06 else 0.1
				while get("Needle") < until_ and get("Ready") do
					Sim.frame()
				end
				if missed then
					shot("needle")
				end
				input._props.UserInputState = roblox.Enum.UserInputState.End
				client.keys.E = nil
				Sim.as(client, function()
					client.input.InputEnded:Fire(input, false)
				end)
				me:wait(0.1)
				if not missed then
					check(not flash() or index > 1, "the first miss is not free")
				end
				missed = true
			elseif get("Job") == "plug" then
				if math.abs(get("Swing") or 1) < 0.15 then
					me:key("E")
					me:wait(0.1)
				else
					Sim.frame()
				end
			else
				me:key("E")
				me:wait(0.03)
				if get("Awake") > 0.5 then
					shot("knock")
				end
			end
		end
		check(get("Phase") ~= "repair", "the repair does not end: " .. get("Job"))
		run.fixed[index] = true
		run.relay = map.devices[index].node
	end

	local wrong = api.level == 1
	local fixed = 0
	local limit = Sim.now + 200
	while api.alive() and Sim.now < limit and get("Phase") ~= "end" do
		if get("Phase") == "back" then
			me:wait(0.1)
			continue
		end
		local node = get("Node")
		-- one mistake on purpose
		if not wrong and fixed >= 1 then
			wrong = true
			local goals = {}
			if api.level == 2 then
				goals[map.trucks[1].path[2]] = true
			else
				local far = Logic.lengths(map, run, run.relay)
				for at, length in far do
					if length == map.tether then
						for _, step in map.next[at] do
							if far[step.to] == length + 1 then
								goals[at] = true
							end
						end
					end
				end
			end
			local path = Logic.leg(map, run, node, get("Clock"), goals, 0)
			if path then
				for _, to in path do
					if get("Phase") ~= "run" or not go(to, 1.5, false) then
						break
					end
					Logic.touch(map, run, to)
				end
				stop()
				if api.level == 3 and get("Phase") == "run" then
					local far = Logic.lengths(map, run, run.relay)
					local at = get("Node")
					for _, step in map.next[at] do
						if far[step.to] == map.tether + 1 then
							shot("stretched")
							go(step.to, 3, false)
							break
						end
					end
				end
				me:untilTrue("a crash", 14, function()
					return get("Phase") == "back"
				end)
				check(flash(), "a crash is not a mistake")
				me:wait(0.25)
				shot("crash")
				stop()
				me:untilTrue("the light is back at the relay", 3, function()
					return get("Phase") == "run"
				end)
				check(get("Node") == get("Relay"), "the light is not at its relay")
				check(get("Relay") == run.relay, `relay {get("Relay")}, the rules say {run.relay}`)
			else
				print("   (no way to a mistake here)")
			end
			continue
		end
		local path = Logic.plan(map, run, node, get("Clock")) or Logic.plan(map, run, node, get("Clock"), 0.5)
		if not path then
			check(false, "the solver finds no way from " .. node)
			break
		end
		count += 1
		if not go(path[1], 1.5, count % 3 == 0) and get("Phase") == "run" then
			check(false, `the light does not go from {node} to {path[1]}`)
			stop()
			me:wait(0.5)
		end
		local what, which = Logic.touch(map, run, get("Node"))
		if what == "switch" then
			stop()
			me:wait(0.35)
			shot("switch" .. which)
		elseif what == "device" then
			check(get("Phase") == "repair", "nothing happens at the device")
			repair(which)
			fixed += 1
		end
		if count == ({ 9, 24, 26 })[api.level] then
			shot("way")
		end
	end
	stop()
	check(get("Phase") == "end", "not everything is repaired")
	me:wait(0.55)
	shot("wave")
	me:wait(1.4)
	shot("thanks")
end
