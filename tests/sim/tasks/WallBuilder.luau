-- Hangs all panels with the mouse, turns them with R, brings broken ones to the crate and makes one mistake on purpose.
local roblox = require("@lune/roblox") :: any
local V2, V3 = roblox.Vector2, roblox.Vector3

return function(me: any, api: any)
	local Sim, read, client, check = api.Sim, api.read, api.client, api.check
	local shot = api.shot or function() end
	local folder = api.ctx.world:FindFirstChild("Board")
	-- where the mouse has to be for a point of the world
	local function aim(at: any): any
		local camera, view = client.camera, client.viewport
		local p = read(camera, "CFrame"):PointToObjectSpace(at)
		local half = math.tan(math.rad(read(camera, "FieldOfView") / 2)) * -p.Z
		return V2.new(
			(p.X / half * view.Y / view.X + 1) / 2 * view.X,
			(1 - p.Y / half) / 2 * view.Y - client.insets.top
		)
	end
	local function where(model: any): any
		return aim(read(model:FindFirstChild("Screen"), "Position"))
	end
	me:wait(1.6)
	shot("start")
	local panels = {}
	for _, kid in folder:GetChildren() do
		if string.match(kid.Name, "^Panel%d+$") then
			table.insert(panels, kid)
		end
	end
	check(#panels == ({ 4, 6, 14 })[api.level], "wrong number of panels")
	local function mistakes(): string
		return tostring(#me:all("Task", function(o)
			return o.Name == "Flash"
		end))
	end
	-- a wrong cell first: the panel must come back
	local first = panels[1]
	local home = read(first:FindFirstChild("Screen"), "Position")
	local other = first:GetAttribute("Cell") % 4 + 1
	me:drag(where(first), aim(read(folder:FindFirstChild("Slot" .. other), "Position")), 0.4)
	me:wait(0.12)
	check(mistakes() == "1", "a wrong place is not a mistake")
	shot("wrong")
	me:wait(1)
	check(first:GetAttribute("State") == "tray", "a wrong panel stays on the wall")
	check(
		(read(first:FindFirstChild("Screen"), "Position") - home).Magnitude < 0.7,
		"the panel does not come back"
	)
	for i, panel in panels do
		if not api.alive() then
			break
		end
		local broken = panel:GetAttribute("Broken")
		if not broken then
			me:up(me:down(V2.new(4, 400)), V2.new(4, 400)) -- away, so that nothing is lifted
			me:wait(0.1)
			local press = me:down(where(panel))
			me:move(press, where(panel))
			local guard = 0
			while panel:GetAttribute("Turn") ~= 0 and guard < 4 do
				me:key("R")
				guard += 1
			end
			check(panel:GetAttribute("Turn") == 0, "R does not turn the panel")
			local from = where(panel)
			local to = aim(read(folder:FindFirstChild("Slot" .. panel:GetAttribute("Cell")), "Position"))
			for step = 1, 18 do
				me:move(press, from:Lerp(to, step / 18))
				Sim.frame()
				if i == 3 and step == 13 then
					shot("drag")
				end
			end
			me:wait(0.1)
			if i == 2 then
				shot("snap")
			end
			me:up(press, to)
			check(panel:GetAttribute("State") == "wall", `panel {i} does not lock`)
		else
			me:drag(
				where(panel),
				aim(read(folder:FindFirstChild("Crate"), "Position") + V3.new(0, 0.5, 0)),
				0.35
			)
			check(panel:GetAttribute("State") == "crate", `broken panel {i} does not go into the crate`)
		end
		me:wait(0.25)
		if i == #panels // 2 then
			me:key("P")
			me:wait(0.6)
			shot("half")
		end
	end
	me:wait(0.95)
	shot("full")
	me:wait(0.75)
	shot("sweep")
	me:wait(0.62)
	shot("wake")
	me:wait(1)
	shot("awake")
end
