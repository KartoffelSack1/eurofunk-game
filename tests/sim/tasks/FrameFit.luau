-- Builds the frame with the mouse: a wrong profile, a wrong bolt and one broken bolt on purpose at level 2.
local roblox = require("@lune/roblox") :: any
local V2, V3, CF = roblox.Vector2, roblox.Vector3, roblox.CFrame

return function(me: any, api: any)
	local Sim, read, client, check = api.Sim, api.read, api.client, api.check
	local shot = api.shot or function() end
	local folder = api.ctx.world:FindFirstChild("Board")
	local function aim(at: any, name: string): any
		local camera, view = client.camera, client.viewport
		local p = read(camera, "CFrame"):PointToObjectSpace(at)
		local half = math.tan(math.rad(read(camera, "FieldOfView") / 2)) * -p.Z
		local x, y = (p.X / half * view.Y / view.X + 1) / 2 * view.X, (1 - p.Y / half) / 2 * view.Y
		check(
			x > 0 and x < view.X and y > view.Y * 0.16 and y < view.Y,
			`{name} is not on the free part of the screen ({x // 1}, {y // 1})`
		)
		return V2.new(x, y - client.insets.top)
	end
	local function body(id: any): any
		return folder:FindFirstChild("Profile" .. id):FindFirstChild("Body")
	end
	local function inRack(id: any): any
		local part = body(id)
		return aim(read(part, "Position"), "profile " .. id)
	end
	local function at(place: any): any
		return aim(read(folder:FindFirstChild("Ghost" .. place), "Position"), "place " .. place)
	end
	local function bolt(i: any): any
		return aim(
			read(folder:FindFirstChild("Bolt" .. i):FindFirstChild("Washer"), "Position"),
			"bolt " .. i
		)
	end
	local function mistakes(): number
		return #me:all("Task", function(o)
			return o.Name == "Flash"
		end)
	end
	local function now(): string
		return folder:GetAttribute("Next") or "busy"
	end
	me:wait(1)
	shot("start")
	local limit = Sim.now + 150
	local placed, bolted, group = 0, 0, 0
	local wrong, order, over = false, false, false
	while api.alive() and Sim.now < limit do
		local step = now()
		local words = string.split(step, ":")
		if words[1] == "busy" then
			Sim.frame()
			continue
		elseif words[1] == "done" then
			break
		end
		me:wait(0.2)
		if words[1] == "place" then
			if group == 1 and placed == 6 then
				me:wait(1) -- the camera goes back
			end
			if api.level == 2 and not wrong and placed == 3 then
				wrong = true
				-- the longest profile of the rack for a leg
				local best, long = nil, 0
				for _, kid in folder:GetChildren() do
					local id = string.match(kid.Name, "^Profile(%d+)$")
					if id and read(body(id), "Size").Y > long and read(body(id), "Position").X ~= 0 then
						best, long = id, read(body(id), "Size").Y
					end
				end
				me:drag(inRack(best), at(words[2]), 0.4)
				me:wait(0.2)
				check(mistakes() > 0, "a wrong profile is not a mistake")
				shot("wrong")
				me:wait(1.6)
				check(now() == step, "a wrong profile stays")
			end
			local from = inRack(words[3])
			me:up(me:down(V2.new(5, 300)), V2.new(5, 300))
			local press = me:down(from)
			me:up(press, from) -- first only a click: it must stay in the rack
			me:wait(0.5)
			check(now() == step, "a click alone builds something")
			if placed == 2 then
				shot("tape")
			end
			local to = at(words[2])
			press = me:down(from)
			for i = 1, 20 do
				me:move(press, from:Lerp(to, i / 20))
				Sim.frame()
				if placed == 4 and i == 12 then
					shot("drag")
				end
			end
			me:wait(0.12)
			if placed == 4 then
				shot("snap")
			end
			me:up(press, to)
			me:wait(0.05)
			placed += 1
			check(now() ~= step, `the right profile does not fit: {step}`)
			me:wait(0.25)
			if placed == 5 or placed == 8 then
				shot("built" .. placed)
			end
		elseif words[1] == "bolt" then
			if bolted % 4 == 0 and bolted // 4 == group then
				group += 1
				me:wait(1.3)
				shot("joint" .. group)
			end
			local i = words[2]
			if api.level == 2 and not order and bolted == 1 then
				order = true
				local other = bolt(tonumber(i) % 4 + 1)
				local press = me:down(other)
				me:wait(0.2)
				me:up(press, other)
				check(mistakes() > 0, "a wrong order is not a mistake")
				shot("order")
				me:wait(0.8)
			end
			local spot = bolt(i)
			local press = me:down(spot)
			local zone = folder:GetAttribute("Zone")
			local breaking = api.level == 2 and not over and bolted == 2
			local guard = Sim.now + 6
			while Sim.now < guard do
				Sim.frame()
				local torque = folder:GetAttribute("Torque")
				if breaking then
					if now() == step and torque == 0 and Sim.now > guard - 4.5 then
						break
					end
				elseif torque >= zone - 1 then
					break
				end
			end
			if bolted == 1 or bolted == 5 then
				shot("bolt" .. bolted)
			end
			me:up(press, spot)
			me:wait(0.1)
			if breaking then
				over = true
				check(mistakes() > 0, "an over-tightened bolt is not a mistake")
			else
				bolted += 1
				check(now() ~= step, "the bolt is not tight: " .. step)
			end
			me:wait(0.5)
			if bolted == 8 then
				shot("loose")
			end
		else
			check(false, "unknown step " .. step)
			break
		end
	end
	check(Sim.now < limit, "the round does not end")
	me:wait(0.75)
	shot("hammer")
	me:wait(0.45)
	shot("ring")
	me:wait(0.7)
	shot("top")
	me:wait(1.4)
	shot("end")
end
