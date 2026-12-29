-- Judges all packets: keys, big buttons and dragging in turn, the lamp for everything that looks odd, one mistake
-- on purpose, one packet that waits too long at level 2.
local roblox = require("@lune/roblox") :: any
local V2, V3 = roblox.Vector2, roblox.Vector3

return function(me: any, api: any)
	local Sim, read, client, check = api.Sim, api.read, api.client, api.check
	local shot = api.shot or function() end
	local folder = api.ctx.world:FindFirstChild("Board")
	local function aim(at: any): any
		local camera, view = client.camera, client.viewport
		local p = read(camera, "CFrame"):PointToObjectSpace(at)
		local half = math.tan(math.rad(read(camera, "FieldOfView") / 2)) * -p.Z
		return V2.new(
			(p.X / half * view.Y / view.X + 1) / 2 * view.X,
			(1 - p.Y / half) / 2 * view.Y - client.insets.top
		)
	end
	local function phase(): string
		return folder:GetAttribute("Phase")
	end
	local function ready(): boolean
		return me:untilTrue("a packet at the gate", 6, function()
			return phase() ~= "wait"
		end) ~= false and phase() == "ready"
	end
	local function flash(): boolean
		return #me:all("Task", function(o)
			return o.Name == "Flash"
		end) > 0
	end
	local function onButton(name: string): any
		local model = folder:FindFirstChild(name)
		return aim(read(model:FindFirstChild(name), "Position"))
	end
	-- everything must be on the screen and below the header
	me:wait(1.2)
	for _, part in folder:GetDescendants() do
		if
			part.Name == "ButtonOut"
			or part.Name == "ButtonIn"
			or part.Name == "Paper"
			or part.Name == "Plank"
		then
			if part:IsA("BasePart") then
				local size = read(part, "Size")
				for _, corner in { V3.new(1, 1, 0), V3.new(-1, -1, 0) } do
					local p = aim(read(part, "CFrame") * (size * corner / 2))
					check(
						p.X > 0 and p.X < client.viewport.X and p.Y < client.viewport.Y - client.insets.top,
						part.Name .. " is outside of the screen"
					)
					check(p.Y > client.viewport.Y * 0.075, part.Name .. " is under the header")
				end
			end
		end
	end
	local slow, wrong = false, false
	local count = 0
	local limit = Sim.now + 200
	while api.alive() and Sim.now < limit do
		if not ready() then
			break
		end
		count += 1
		local id = folder:GetAttribute("Packet")
		local model = folder:FindFirstChild("Packet" .. id)
		local body = model:FindFirstChild("Body")
		local allowed, odd = model:GetAttribute("Allowed"), model:GetAttribute("Odd")
		local left = folder:GetAttribute("Left")
		if count == 1 then
			me:wait(0.5)
			shot("start")
			me:wait(1)
			shot("help")
		elseif count == 5 then
			me:wait(0.35)
			shot("gate")
		end
		if api.level == 2 and count == 4 and not slow then
			slow = true
			me:wait(9.4)
			check(phase() == "wait" or folder:GetAttribute("Packet") ~= id, "patience never ends")
			check(folder:GetAttribute("Left") == left, "a slow packet is lost")
			check(not flash(), "being slow counts as a mistake")
			continue
		end
		if odd then
			if count % 2 == 0 then
				client.keys.S = true
				me:wait(0.35)
				shot("lamp")
				me:wait(0.5)
				client.keys.S = nil
			else
				local press = me:down(aim(read(body, "Position")))
				me:wait(1)
				me:up(press, aim(read(body, "Position")))
			end
			check(folder:GetAttribute("Scanned") == true, "the lamp does not work")
			check(phase() == "ready", "the lamp decides")
			me:wait(0.3)
			shot("truth" .. id)
		end
		local choice = allowed
		local miss = not wrong and count == 7
		if miss then
			wrong = true
			choice = not allowed
		end
		if miss or count % 3 == 0 then
			me:key(if choice then "D" else "A")
		elseif count % 3 == 1 then
			local at = onButton(if choice then "ButtonIn" else "ButtonOut")
			me:up(me:down(at), at)
		else
			local from = aim(read(body, "Position"))
			local to = aim(
				read(body, "Position")
					+ read(client.camera, "CFrame").RightVector * (if choice then 3.2 else -3.2)
			)
			-- a short pull is not a decision
			me:drag(from, from:Lerp(to, 0.4), 0.15)
			check(folder:GetAttribute("Left") == left, "a short pull decides already")
			me:wait(0.1)
			me:drag(aim(read(body, "Position")), to, 0.25)
		end
		check(folder:GetAttribute("Left") == left - 1, `packet {id}: no decision by method {count % 3}`)
		me:wait(0.12)
		if miss then
			check(flash(), "a wrong decision is not a mistake")
			me:wait(0.45)
			shot("mistake")
		elseif count == 9 or count == 10 then
			me:wait(0.2)
			shot(if choice then "pass" else "fall")
		end
		me:wait(0.1)
		if left == ({ 8, 10, 0 })[api.level] then
			me:wait(1.1)
			shot("flip")
		end
	end
	check(phase() == "end", "not all packets came")
	me:wait(1.1)
	shot("wave")
	me:wait(1)
	shot("tiny")
	me:wait(1.05)
	shot("badge")
end
