-- Turns the knobs with the mouse, one time with the wheel and one time with the keys; locks once too early on purpose.
local roblox = require("@lune/roblox") :: any
local V2, V3 = roblox.Vector2, roblox.Vector3

return function(me: any, api: any)
	local Sim, read, client, check = api.Sim, api.read, api.client, api.check
	local shot = api.shot or function() end
	local lab = api.ctx.world:FindFirstChild("Board"):FindFirstChild("Lab")
	local function aim(at: any): any
		local camera, view = client.camera, client.viewport
		local p = read(camera, "CFrame"):PointToObjectSpace(at)
		local half = math.tan(math.rad(read(camera, "FieldOfView") / 2)) * -p.Z
		return V2.new(
			(p.X / half * view.Y / view.X + 1) / 2 * view.X,
			(1 - p.Y / half) / 2 * view.Y - client.insets.top
		)
	end
	local function flashes(): number
		return #me:all("Task", function(o)
			return o.Name == "Flash"
		end)
	end
	local function number(name: string): number
		return lab:GetAttribute(name)
	end
	local function knob(id: string): any
		return read(lab:FindFirstChild("Knob_" .. id):FindFirstChild("Grip"), "Position")
	end
	-- where the hand is on the rim of a knob that stands at `value`
	local function rim(id: string, value: number): any
		local part = lab:FindFirstChild("Knob_" .. id):FindFirstChild("Grip")
		local right = read(client.camera, "CFrame").RightVector
		local a = (value - 0.5) * math.rad(270)
		return aim(read(part, "Position") + (right * math.sin(a) + V3.new(0, math.cos(a), 0)) * 0.6)
	end
	local function event(kind: string, z: number)
		local input = Sim.newInstance("InputObject", client)
		input._props.UserInputType = Sim.E.UserInputType[kind]
		input._props.UserInputState = Sim.E.UserInputState.Change
		input._props.Position = V3.new(0, 0, z)
		Sim.fire(client.input, "InputChanged", input, false)
		Sim.flush()
	end
	local function drag(id: string, goal: () -> number)
		local press = me:down(rim(id, number("own_" .. id)))
		for _ = 1, 90 do
			local now = number("own_" .. id)
			local off = goal() - now
			if math.abs(off) < 0.008 then
				break
			end
			me:move(press, rim(id, now + math.clamp(off, -0.02, 0.02)))
			Sim.frame()
		end
		me:up(press, rim(id, number("own_" .. id)))
	end
	local ids = if api.level == 3 then { "pitch", "strength", "echo" } else { "pitch", "strength" }
	local calls = ({ 4, 5, 3 })[api.level]
	me:wait(0.4)
	for n = 1, calls do
		me:untilTrue("call " .. n, 6, function()
			return lab:GetAttribute("Call") == n and lab:GetAttribute("Phase") == "tune"
		end)
		if not api.alive() then
			return
		end
		me:wait(0.4)
		shot("noise" .. n)
		if n == 2 then
			check(not lab:GetAttribute("Fits"), "fits before the first turn")
			me:key("Space")
			me:wait(0.1)
			check(flashes() == 1, "locking noise is not a mistake")
			shot("hung")
			me:wait(1)
		end
		for v = 1, if api.level == 3 then 2 else 1 do
			local function solved(): boolean
				return lab:GetAttribute("Call") ~= n or lab:GetAttribute("Phase") ~= "tune"
			end
			for turn = 1, 200 do
				if solved() or v == 1 and turn > 1 and api.level == 3 and number("heard1") == 1 then
					break
				end
				for k, id in ids do
					local function goal(): number
						return number(`goal{v}_{id}`)
					end
					local off = goal() - number("own_" .. id)
					if math.abs(off) < 0.02 then
						continue
					end
					if n == 3 and turn == 1 and k == 1 then
						-- wheel over the knob
						client.pointer = aim(knob(id))
						me:wait(0.05)
						for _ = 1, 60 do
							local left = goal() - number("own_" .. id)
							if math.abs(left) < 0.012 then
								break
							end
							event("MouseWheel", if left > 0 then 1 else -1)
							Sim.frame()
						end
						check(
							math.abs(goal() - number("own_" .. id)) < 0.03,
							"the wheel does not turn the knob"
						)
						client.pointer = V2.new(5, 300)
					elseif n == 1 and turn == 1 and k == 2 and api.level > 1 then
						-- keys
						me:key("Two")
						local key = if off > 0 then "D" else "A"
						local before = number("own_" .. id)
						for _ = 1, 4 do
							me:key(key)
						end
						check((number("own_" .. id) - before) * off > 0, "the keys do not turn the knob")
						drag(id, goal)
					else
						drag(id, goal)
					end
				end
				if turn == 1 then
					me:wait(0.45)
					shot("fit" .. n .. v)
					if n == 2 and not solved() and lab:GetAttribute("Fits") then
						me:key("Space")
					end
				end
				Sim.frame()
			end
		end
		check(lab:GetAttribute("Phase") ~= "tune" or lab:GetAttribute("Call") ~= n, `call {n} is not solved`)
		me:wait(0.3)
		shot("clear" .. n)
	end
	me:wait(2)
	shot("end")
end
