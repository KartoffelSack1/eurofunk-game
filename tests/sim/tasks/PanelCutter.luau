-- Cuts every line with the real mouse. Before that: a click on nothing, a slip off the line and a burn (level 1).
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
	local free = { sunk = false }
	local function flashes(): number
		return #me:all("Task", function(o)
			return o.Name == "Flash"
		end)
	end
	me:wait(1)
	shot("start")
	if folder:GetAttribute("Phase") == "film" then
		local from = aim(read(folder:FindFirstChild("Film"), "Position"))
		me:move(free, from)
		me:wait(0.1)
		local press = me:down(from)
		for i = 1, 45 do
			me:move(press, from:Lerp(V2.new(client.viewport.X * 0.1, from.Y), i / 45))
			Sim.frame()
			if i == 24 then
				shot("film")
			end
		end
		me:up(press, V2.new(client.viewport.X * 0.1, from.Y))
		me:untilTrue("the film to come off", 2, function()
			return folder:GetAttribute("Phase") == "cut"
		end)
		me:wait(0.8)
	end
	local contours = {}
	for _, kid in folder:GetChildren() do
		if string.match(kid.Name, "^Contour%d+$") then
			table.insert(contours, kid)
		end
	end
	table.sort(contours, function(a, b)
		return tonumber(string.sub(a.Name, 8)) < tonumber(string.sub(b.Name, 8))
	end)
	local function segments(contour: any): { any }
		local list = {}
		for i = 1, 400 do
			local part = contour:FindFirstChild("S" .. i)
			if not part then
				break
			end
			list[i] = part
		end
		return list
	end
	local function where(contour: any, part: any): any
		local at = read(part, "Position")
		local dash = folder:FindFirstChild("Axis" .. contour:GetAttribute("Piece"))
		if dash then
			local axis = read(dash, "CFrame")
			local p = axis:PointToObjectSpace(at)
			at = axis:PointToWorldSpace(V3.new(-p.X, p.Y, p.Z))
		end
		return aim(at)
	end
	if api.level == 1 then
		local first = segments(contours[1])
		-- off the line, into the middle of the piece (all the way: an edge can point at the middle)
		local from = where(contours[1], first[2])
		local middle = V2.new(0, 0)
		for _, part in first do
			middle += where(contours[1], part) / #first
		end
		local away = (middle - from) / 20
		me:move(free, from)
		me:wait(0.5)
		local press = me:down(from)
		me:wait(0.15)
		for i = 1, 20 do
			me:move(press, from + away * i)
			Sim.frame()
		end
		me:wait(0.2)
		check(flashes() >= 1, "leaving the line is not a mistake")
		me:up(press, from)
		me:wait(1.3)
		-- standing still
		local other = where(contours[2], segments(contours[2])[5])
		me:move(free, other)
		me:wait(0.5)
		press = me:down(other)
		me:wait(0.9)
		shot("hot")
		check(flashes() == 0, "burns after less than a second")
		me:wait(1)
		check(flashes() >= 1, "standing still does not burn")
		me:up(press, other)
		me:wait(0.6)
	end
	for number, contour in contours do
		local list = segments(contour)
		local tries = 0
		local was = folder:GetAttribute("Left")
		while contour:GetAttribute("Open") > 0 and api.alive() and tries < 8 do
			tries += 1
			local from = 1
			for i, part in list do
				if
					not part:GetAttribute("Cut") and (list[(i - 2) % #list + 1]:GetAttribute("Cut") or i == 1)
				then
					from = i
					break
				end
			end
			me:move(free, where(contour, list[from]))
			me:wait(0.45)
			local press = me:down(where(contour, list[from]))
			local at = from + 0.0
			local limit = Sim.now + 40
			while contour:GetAttribute("Open") > 0 and Sim.now < limit and at < from + #list + 3 do
				local i = math.floor(at)
				local a = where(contour, list[(i - 1) % #list + 1])
				local b = where(contour, list[i % #list + 1])
				me:move(press, a:Lerp(b, at - i))
				Sim.frame()
				at += 1 / 60 * 1.75 / 0.28 -- below the limit of the thick plate
				if number == math.min(#contours, 3 + api.level) and at > from + #list * 0.55 then
					shot("cut")
					number = 0
				end
			end
			me:up(press, where(contour, list[1]))
			me:wait(0.2)
		end
		check(
			contour:GetAttribute("Open") == 0,
			`{contour.Name} is not cut, {contour:GetAttribute("Open")} cells left`
		)
		check(folder:GetAttribute("Left") < was, "nothing was cut")
		me:wait(0.3)
		if number == #contours - 1 then
			shot("fall")
		end
	end
	check(folder:GetAttribute("Phase") == "end", "all lines are cut, but it is not over")
	me:wait(1.9)
	shot("build")
	me:wait(1.35)
	shot("end")
end
