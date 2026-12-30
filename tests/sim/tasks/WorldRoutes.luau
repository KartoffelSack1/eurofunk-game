-- Builds the solution of the solver with the mouse (turning with A and D), one line too long, one undo, GO LIVE too early.
-- IDLE=1: lets the storms come without a second way.
local roblox = require("@lune/roblox") :: any
local Logic = require("../../../src/shared/tasks/WorldRoutesLogic") :: any
local GlobeMap = require("../../../src/shared/GlobeMap") :: any
local process = require("@lune/process")
local V2 = roblox.Vector2

return function(me: any, api: any)
	local Sim, read, client, check = api.Sim, api.read, api.client, api.check
	local shot = api.shot or function() end
	local folder = api.ctx.world:FindFirstChild("Board"):FindFirstChild("Routes")
	local turning = folder:FindFirstChild("Globe"):FindFirstChild("Turning")
	local function aim(at: any): any
		local camera, view = client.camera, client.viewport
		local p = read(camera, "CFrame"):PointToObjectSpace(at)
		local half = math.tan(math.rad(read(camera, "FieldOfView") / 2)) * -p.Z
		return V2.new(
			(p.X / half * view.Y / view.X + 1) / 2 * view.X,
			(1 - p.Y / half) / 2 * view.Y - client.insets.top
		)
	end
	local nodes, pins = {}, {}
	for i = 1, 30 do
		local pin = turning:FindFirstChild("Node" .. i)
		if pin then
			pins[i] = pin
			nodes[i] = {
				id = pin:GetAttribute("Id"),
				kind = pin:GetAttribute("Kind"),
				lat = pin:GetAttribute("Lat"),
				lon = pin:GetAttribute("Lon"),
				name = "",
			}
		end
	end
	local level = api.level
	local info = Logic.levels[level]
	local function where(i: number): any
		return read(pins[i]:FindFirstChild("Head"), "Position")
	end
	local function facing(): (number, number)
		local center = read(turning.PrimaryPart, "CFrame")
		local d = center:PointToObjectSpace(read(client.camera, "CFrame").Position)
		return GlobeMap.place(d.X, d.Y, d.Z)
	end
	-- turns with the keys until the place is in the middle (both ends of a line: their middle)
	local function show(lat: number, lon: number)
		for _, axis in { "lon", "lat" } do
			local held = nil
			for _ = 1, 400 do
				local la, lo = facing()
				local gap = if axis == "lon" then GlobeMap.wrap(lon - lo) else math.clamp(lat, -70, 70) - la
				local want = nil
				if math.abs(gap) > 5 then
					want = if axis == "lon"
						then (if gap > 0 then "D" else "A")
						else (if gap > 0 then "W" else "S")
				end
				if want ~= held then
					if held then
						me:key(held, "End")
					end
					if want then
						me:key(want, "Begin")
					end
					held = want
				end
				if not want then
					break
				end
				Sim.frame()
			end
			if held then
				me:key(held, "End")
			end
		end
		me:wait(0.3)
	end
	local function built(): { any }
		local list = {}
		for a, b, kind in string.gmatch(folder:GetAttribute("Lines") or "", "(%d+)%-(%d+)%-(%a)") do
			local x, y = tonumber(a) :: number, tonumber(b) :: number
			table.insert(list, { a = x, b = y, km = Logic.km(nodes[x], nodes[y]), sat = kind == "s" })
		end
		return list
	end
	local function mistakes(): number
		return #me:all("Task", function(o)
			return o.Name == "Flash"
		end)
	end
	local function middle(a: number, b: number, share: number?): (number, number)
		return GlobeMap.place(
			GlobeMap.between(nodes[a].lat, nodes[a].lon, nodes[b].lat, nodes[b].lon, share or 0.5)
		)
	end
	local function seen(i: number): boolean -- on the front and below the header
		if aim(where(i)).Y < client.viewport.Y * 0.2 then
			return false
		end
		local p, eye = where(i), read(client.camera, "CFrame").Position
		return (p - read(turning.PrimaryPart, "Position")).Unit:Dot((eye - p).Unit) > 0.2
	end
	local function draw(a: number, b: number, sat: boolean, name: string?)
		show(middle(a, b))
		local wide = not (seen(a) and seen(b))
		if wide then
			show(middle(a, b, 0.2))
		end
		local used = #built()
		if sat then
			me:key("Space")
		end
		local press = me:down(aim(where(a)))
		if wide then
			-- too far for one look: turn while the button is down
			me:move(press, aim(where(a)) + V2.new(12, 0))
			show(middle(a, b, 0.8))
		end
		local from, to = press.start, aim(where(b))
		for i = 1, 16 do
			me:move(press, from:Lerp(aim(where(b)), i / 16))
			Sim.frame()
			if i == 12 and name then
				shot(name)
			end
		end
		for _ = 1, 90 do -- the globe may have turned
			local now = aim(where(b))
			me:move(press, now)
			Sim.frame()
			if (now - to).Magnitude < 0.5 then
				break
			end
			to = now
		end
		me:up(press, to)
		me:wait(0.15)
		return #built() == used + 1
	end
	local function missingLabels()
		-- names must not lie on each other
		local rects = {}
		for i = 1, #nodes do
			local label = me:all("Task", function(o)
				return o.Name == "Label" .. i
			end)[1]
			if label and me:visible(label) then
				local at, size = read(label, "AbsolutePosition"), read(label, "AbsoluteSize")
				table.insert(rects, { i, at.X, at.Y, size.X, size.Y })
			end
		end
		for i, a in rects do
			for j = i + 1, #rects do
				local b = rects[j]
				check(
					a[2] + a[4] <= b[2] + 1
						or b[2] + b[4] <= a[2] + 1
						or a[3] + a[5] <= b[3] + 1
						or b[3] + b[5] <= a[3] + 1,
					`names {a[1]} and {b[1]} lie on each other`
				)
			end
		end
	end
	me:wait(1.4)
	shot("start")
	missingLabels()

	local round = {
		level = level,
		nodes = nodes,
		stages = {},
		limit = info.limit,
		satLimit = info.satLimit,
		margin = info.margin,
	}
	local nextTown = 2
	for i, size in info.sizes do
		round.stages[i] = { towns = {}, two = {}, budget = 0, sats = info.sats[i], storm = false }
		for _ = 1, size do
			table.insert(round.stages[i].towns, nextTown)
			nextTown += 1
		end
	end
	do -- the right button turns the globe, the wheel comes closer
		local E = Sim.E
		local function event(kind: string, name: string, p: any, state: string)
			local o = Sim.newInstance("InputObject", client)
			o._props.UserInputType, o._props.UserInputState = E.UserInputType[kind], E.UserInputState[state]
			o._props.Position = roblox.Vector3.new(
				p.X,
				p.Y,
				if kind ~= "MouseWheel" then 0 elseif state == "End" then -1 else 1
			)
			Sim.fire(client.input, name, o, false)
			Sim.flush()
		end
		local _, before = facing()
		local p = V2.new(client.viewport.X / 2, client.viewport.Y * 0.6)
		client.pointer = p
		event("MouseButton2", "InputBegan", p, "Begin")
		for i = 1, 12 do
			client.pointer = p + V2.new(-i * 12, 0)
			Sim.frame()
		end
		event("MouseButton2", "InputEnded", client.pointer, "End")
		me:wait(0.4)
		local _, after = facing()
		check(GlobeMap.wrap(after - before) > 4, "the right button does not turn the globe")
		local far = read(client.camera, "CFrame").Position
		event("MouseWheel", "InputChanged", p, "Change")
		me:wait(0.4)
		check((read(client.camera, "CFrame").Position - far).Magnitude > 0.3, "the wheel does not zoom")
		event("MouseWheel", "InputChanged", p, "End")
		me:wait(0.4)
	end
	local tried = false
	for _ = 1, 8 do
		if not api.alive() then
			break
		end
		local stage = folder:GetAttribute("Stage")
		local now = round.stages[stage]
		now.budget, now.sats = folder:GetAttribute("Budget"), folder:GetAttribute("Sats")
		if level == 2 and stage == 2 then
			-- the order card says who wants two ways
			for _, index in now.towns do
				now.two[index] = true
				local lines = Logic.solve(round, 2)
				now.two[index] = nil
				if not lines then
					break
				end
			end
		end
		local storm, avoid = nil, nil
		local text = folder:GetAttribute("Storm")
		if text and text ~= "" then
			local v = string.split(text, " ")
			storm = {
				latA = tonumber(v[1]),
				lonA = tonumber(v[2]),
				latB = tonumber(v[3]),
				lonB = tonumber(v[4]),
				radius = tonumber(v[5]),
			}
			avoid = Logic.avoids(round, storm)
			me:wait(1.2)
			shot("storm" .. stage)
		end
		if storm and process.env.IDLE then
			-- does nothing: exactly one mistake, then the lines are back and the round goes on
			local most = 0
			me:untilTrue("the storm to pass", 90, function()
				most = math.max(most, mistakes())
				return folder:GetAttribute("Storm") == ""
			end)
			check(most == 1 or #Logic.missing(round, stage, built(), avoid) == 0, "no mistake for lost calls")
			storm, avoid = nil, nil
		end
		if not tried then
			tried = true
			me:key("Return")
			me:wait(0.1)
			check(mistakes() >= 1, "GO LIVE without lines is not a mistake")
			me:wait(1)
			local _, first = pcall(function()
				return Logic.solve(round, stage)
			end)
			local line = first[1]
			check(draw(line.a, line.b, line.sat), "no line after dragging")
			me:wait(0.5)
			-- take it back with a click on it
			local at = 0.5
			local la, lo = middle(line.a, line.b, at)
			show(la, lo)
			local up = nil
			for _, kid in turning:GetChildren() do
				if kid.Name == "Line" and read(kid, "Transparency") < 0.5 then
					up = up or {}
					table.insert(up, kid)
				end
			end
			check(up ~= nil, "no parts of a line")
			local part = up[#up // 2 + 1]
			local spot = aim(read(part, "Position"))
			me:up(me:down(spot), spot)
			me:wait(0.2)
			check(#built() == 0, "a click does not take the line back")
		end
		-- who wants two ways: the card shows it
		local function solve(): any
			local old = built()
			local _, sats = Logic.used(old)
			local used = Logic.used(old)
			for _, cost in { 3000, 100 } do
				for shift = 0, 8 do
					local more, km = Logic.extend(round, stage, old, avoid, now.sats - sats, cost, shift)
					if more and used + km <= now.budget then
						return more
					end
				end
			end
			return nil
		end
		if level == 2 and stage == 2 then
			local one = me:all("Task", function(o)
				return o._class.name == "TextLabel"
					and string.find(read(o, "Text"), "two different ways", 1, true) ~= nil
			end)[1]
			check(one, "nobody says who wants two ways")
			for _, index in now.towns do
				local row = me:all("Task", function(o)
					return o.Name == "Label" .. index
				end)[1]
				local label = row:FindFirstChildOfClass("TextLabel")
				if one and string.find(read(one, "Text"), read(label, "Text"), 1, true) then
					now.two[index] = true
				end
			end
		end
		local more = solve()
		if not more then
			-- take everything down and start again
			for _ = 1, 20 do
				local old = built()
				if #old == 0 then
					break
				end
				local line = old[1]
				show(middle(line.a, line.b))
				local best, gap = nil, math.huge
				local la, lo = middle(line.a, line.b)
				local center = read(turning.PrimaryPart, "CFrame")
				for _, kid in turning:GetChildren() do
					if kid.Name == "Line" and read(kid, "Transparency") < 0.9 then
						local p = center:PointToObjectSpace(read(kid, "Position"))
						local a, b = GlobeMap.place(p.X, p.Y, p.Z)
						local d = GlobeMap.angle(a, b, la, lo)
						if d < gap then
							best, gap = kid, d
						end
					end
				end
				local spot = aim(read(best, "Position"))
				me:up(me:down(spot), spot)
				me:wait(0.1)
			end
			check(#built() == 0, "not all lines can be taken back")
			more = Logic.solve(round, stage, avoid)
		end
		check(more, "the robot finds no way")
		for i, line in more or {} do
			if not draw(line.a, line.b, line.sat, if i == 2 then "drag" .. stage else nil) then
				shot("fail")
				check(
					false,
					`line {line.a}-{line.b} is not built ({line.km} km, sat {line.sat}, lines {folder:GetAttribute(
						"Lines"
					)})`
				)
			end
			missingLabels()
			if i == #more // 2 + 1 then
				me:wait(0.4)
				shot("half" .. stage)
			end
		end
		show(35, 10)
		shot("ready" .. stage)
		local before = stage
		me:key("Return")
		if storm then
			me:wait(2.6)
			shot("pass" .. stage)
		end
		me:untilTrue(`stage {stage} to end`, 14, function()
			return not api.alive() or folder:GetAttribute("Stage") ~= before or stage == #info.sizes
		end)
		if stage == #info.sizes then
			break
		end
		me:wait(0.6)
	end
	me:wait(if level == 3 then 3.6 else 0.6)
	for i = 1, 4 do
		me:wait(0.6)
		if api.alive() then
			shot("final" .. i)
		end
	end
end
