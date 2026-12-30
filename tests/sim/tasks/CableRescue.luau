-- Follows the plan with the real mouse. Before that: power too early, a pull over the length, a bolted plug, the cat.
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
	local function desk(): any
		return folder:FindFirstChild("Desk" .. folder:GetAttribute("Stage"))
	end
	local function plug(id: number): any
		return desk():FindFirstChild("Plug" .. id)
	end
	local function pinAt(id: number): any
		return aim(read(desk():FindFirstChild("Pin" .. id), "Position"))
	end
	local function flashes(): number
		return #me:all("Task", function(o)
			return o.Name == "Flash"
		end)
	end
	local function drag(from: any, to: any, frames: number, half: string?)
		me:move({ sunk = false }, from)
		me:wait(0.1)
		local press = me:down(from)
		for i = 1, frames do
			me:move(press, from:Lerp(to, i / frames))
			Sim.frame()
			if half and i == math.floor(frames * 0.6) then
				shot(half)
			end
		end
		me:wait(0.12)
		me:up(press, to)
		me:wait(0.35)
	end
	local function ready()
		me:untilTrue("the desk is ready", 5, function()
			return folder:GetAttribute("Ready")
		end)
	end
	local stages = if api.level == 1 then 2 else 1
	for stage = 1, stages do
		me:untilTrue("desk " .. stage, 6, function()
			return folder:GetAttribute("Stage") == stage
		end)
		ready()
		me:wait(1)
		shot(if stage == 1 then "start" else "start2")
		check(folder:GetAttribute("Knots") > 0, "solved at the start")
		local plan = {}
		for step in string.gmatch(folder:GetAttribute("Plan"), "[^,]+") do
			local a, b = string.match(step, "(%d+)>(%d+)")
			table.insert(plan, { tonumber(a), tonumber(b) })
		end
		if stage == 1 then
			-- the power switch comes too early
			local spot = aim(read(folder:FindFirstChild("Power"), "Position"))
			me:up(me:down(spot), spot)
			me:wait(0.1)
			check(flashes() >= 1, "power too early is not a mistake")
			me:wait(1.4)
		end
		if folder:GetAttribute("Cat") == "nap" then
			shot("cat")
			local wool = folder:FindFirstChild("Wool"):FindFirstChild("Ball")
			local from = aim(read(wool, "Position"))
			drag(from, from + V2.new(60, 0), 8)
			me:wait(0.35)
			shot("jump")
			me:untilTrue("the cat to leave", 4, function()
				return folder:GetAttribute("Cat") == "away"
			end)
			me:wait(0.6)
			shot("chase")
		end
		if api.level == 2 then
			-- much too far: the short cable snaps out, the plug comes home
			local a, b, long = string.match(folder:GetAttribute("Short"), "(%d+)>(%d+)>([%d%.]+)")
			local one = plug(tonumber(a))
			local pin = one:GetAttribute("Pin")
			local middle =
				read(desk():FindFirstChild("Pin" .. plug(tonumber(b)):GetAttribute("Pin")), "Position")
			local far, target = 0, nil
			for _, kid in desk():GetChildren() do
				if string.match(kid.Name, "^Pin%d+$") then
					local d = (read(kid, "Position") - middle).Magnitude
					if d > far then
						far, target = d, kid
					end
				end
			end
			if far > tonumber(long) + 3.6 then
				local from, to = pinAt(pin), aim(read(target, "Position"))
				local press = me:down(from)
				for i = 1, 20 do
					me:move(press, from:Lerp(to, i / 20))
					Sim.frame()
				end
				me:wait(0.4)
				shot("pull")
				me:wait(0.6)
				check(flashes() >= 1, "pulling too far is not a mistake")
				check(one:GetAttribute("State") == "wall", "the cable does not snap out")
				me:up(press, to)
				check(one:GetAttribute("Pin") == pin, "the plug is not home")
				me:wait(1)
			end
		end
		for i, step in plan do
			local at = plug(step[1])
			if at:GetAttribute("Pin") ~= step[2] then
				local before = folder:GetAttribute("Moves")
				drag(pinAt(at:GetAttribute("Pin")), pinAt(step[2]), 22, if i == 2 then "drag" else nil)
				check(folder:GetAttribute("Moves") == before + 1, `move {i} does not count`)
				check(at:GetAttribute("Pin") == step[2], `plug {step[1]} does not reach pin {step[2]}`)
				me:wait(0.5)
			end
			if i == math.ceil(#plan / 2) then
				shot("half")
			end
		end
		me:wait(0.6)
		if api.level == 3 then
			local late = me:untilTrue("the late cable", 3, function()
				return folder:GetAttribute("Late")
			end)
			if late then
				shot("late")
				local a, b = string.match(late, "(%d+)>(%d+)")
				local at = plug(tonumber(a))
				if folder:GetAttribute("Knots") > 0 then
					drag(pinAt(at:GetAttribute("Pin")), pinAt(tonumber(b)), 20)
				end
			end
		end
		check(folder:GetAttribute("Knots") == 0, "still knots: " .. folder:GetAttribute("Knots"))
		me:wait(0.7)
		shot("ready")
		folder:SetAttribute("Ready", nil)
		me:key("Space")
	end
	me:wait(1.4)
	shot("wake")
	me:wait(1)
	shot("end")
end
