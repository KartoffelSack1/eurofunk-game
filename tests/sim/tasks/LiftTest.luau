-- Tests the desk with W S Up Down like a careful colleague; level 1 starts with the mouse on the handle for both motors.
local roblox = require("@lune/roblox") :: any
local V2 = roblox.Vector2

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
	local function get(name: string): any
		return folder:GetAttribute(name)
	end
	local function height(i: number): number
		return read(folder:FindFirstChild("Tag" .. i), "Position").Y
	end
	me:wait(0.8)
	shot("start")
	if api.level == 1 then
		-- the mouse: pull the middle handle up, then the left one
		for _, name in { "KnobBoth", "Knob1" } do
			local at = aim(read(folder:FindFirstChild(name):FindFirstChild("Face"), "Position"))
			local a, b = height(1), height(2)
			local press = me:down(at)
			me:move(press, at + V2.new(0, -60))
			me:wait(0.8)
			if name == "KnobBoth" then
				shot("mouse")
			end
			me:up(press, at + V2.new(0, -60))
			check(height(1) - a > 0.1, name .. " does not lift the left side")
			check((height(2) - b > 0.1) == (name == "KnobBoth"), name .. " and the right side")
			me:wait(0.5)
		end
	end
	local down: { [string]: boolean } = {}
	local function hold(name: string, on: boolean)
		if (down[name] or false) ~= on then
			down[name] = on
			me:key(name, if on then "Begin" else "End")
		end
	end
	local limit = Sim.now + 150
	local seen: { [string]: boolean } = {}
	local function once(name: string, now: any)
		if now and not seen[name] then
			seen[name] = true
			shot(name)
		end
	end
	local manFrom, drawFrom = 0, 0
	while api.alive() and not get("Done") and Sim.now < limit do
		local l, r = get("Want1"), get("Want2")
		if get("Index") == 2 and api.level == 2 and get("Held") > 0.8 and not seen.spill then
			-- on purpose: tilt until something happens, once
			hold("S", false)
			hold("Up", false)
			hold("W", true)
			hold("Down", true)
			me:wait(2.1)
			shot("spill")
			me:wait(0.5)
			shot("spill2")
			hold("W", false)
			hold("Down", false)
			me:wait(0.5)
			shot("spill3")
			seen.spill = true
			continue
		end
		hold("W", l > 0)
		hold("S", l < 0)
		hold("Up", r > 0)
		hold("Down", r < 0)
		Sim.frame()
		once("hold", get("Held") > 1 and get("Index") > 1)
		local man = folder:FindFirstChild("Colleague")
		if man then
			local x = client.camera and read(man:FindFirstChild("Belly"), "Position")
			local desk = read(folder:FindFirstChild("Desk"):FindFirstChild("Top"), "Position")
			manFrom = if (x - desk).Magnitude < 9.4 then manFrom + 1 else 0
			once("lean", manFrom > 70)
			local box = read(folder:FindFirstChild("Drawer"):FindFirstChild("Box"), "Position")
			drawFrom = if math.sqrt((box.X - desk.X) ^ 2 + (box.Z - desk.Z) ^ 2) > 4.2
				then drawFrom + 1
				else 0
			once("drawer", drawFrom > 30)
			local chair = read(folder:FindFirstChild("Chair"):FindFirstChild("Seat"), "Position")
			once("sit", (chair - desk).Magnitude < 9)
		end
	end
	for name in down do
		hold(name, false)
	end
	check(get("Done"), "the protocol is not complete")
	me:wait(0.6)
	shot("dance")
	me:key("W")
	me:wait(1.25)
	shot("tool")
	me:wait(0.45)
	shot("stamp")
end
