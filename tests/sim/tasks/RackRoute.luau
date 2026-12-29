-- Lays all cables with the mouse along the solution. On the way: a wrong port, a pulled cable, one drawn over another.
local roblox = require("@lune/roblox") :: any
local V2 = roblox.Vector2

return function(me: any, api: any)
	local Sim, read, client, check = api.Sim, api.read, api.client, api.check
	local shot = api.shot or function() end
	local world = api.ctx.world:FindFirstChild("Board")
	local function aim(part: any): any
		local camera, view = client.camera, client.viewport
		local p = read(camera, "CFrame"):PointToObjectSpace(read(part, "Position"))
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
	local racks = ({ 2, 2, 1 })[api.level]
	local slow = if api.level == 1 then 5 else 4 -- frames per cell
	for number = 1, racks do
		local rack: any = nil
		me:untilTrue("rack " .. number, 8, function()
			rack = world:FindFirstChild("Rack" .. number)
			return rack and rack:GetAttribute("Open")
		end)
		if not rack then
			return
		end
		me:wait(0.5)
		shot("start" .. number)
		local function cell(id: any): any
			return aim(rack:FindFirstChild("Cell" .. id))
		end
		for _, id in { 1, rack:GetChildren() and 5 } do
			local p = cell(id)
			check(p.X > 0 and p.X < client.viewport.X, "a cell is outside of the screen")
			check(p.Y + client.insets.top > client.viewport.Y * 0.12, "a cell is under the header")
		end
		local ways = {}
		local wire = 1
		while rack:FindFirstChild("Port" .. wire .. "a") do
			ways[wire] = string.split(rack:FindFirstChild("Port" .. wire .. "a"):GetAttribute("Way"), ",")
			wire += 1
		end
		local function drag(way: { any }, leave: boolean?): any
			local press = me:down(cell(way[1]))
			for i = 2, #way do
				local from, to = cell(way[i - 1]), cell(way[i])
				for step = 1, slow do
					me:move(press, from:Lerp(to, step / slow))
					Sim.frame()
				end
			end
			if not leave then
				me:wait(0.05)
				me:up(press, cell(way[#way]))
				me:wait(0.2)
			end
			return press
		end
		local function done(index: number): boolean
			return rack:FindFirstChild("Port" .. index .. "a"):GetAttribute("Done")
		end
		if number == 1 then
			-- into a wrong port: one mistake, nothing connected
			local wrong = false
			local size = #rack:GetChildren()
			check(size > 0, "empty rack")
			local cols = ({ 5, 7, 8 })[api.level]
			for a = 1, #ways do
				for b = 1, #ways do
					local x, y = tonumber(ways[a][1]) :: number, tonumber(ways[b][1]) :: number
					if
						a ~= b
						and not wrong
						and (
							math.abs(x - y) == cols
							or math.abs(x - y) == 1 and (x - 1) // cols == (y - 1) // cols
						)
					then
						wrong = true
						drag({ x, y })
						check(flashes() == 1, "a wrong port is not a mistake")
						shot("wrong")
						check(not done(a) and not done(b), "a wrong port connects")
						me:key("R")
						me:wait(0.3)
					end
				end
			end
		end
		for index, way in ways do
			if not api.alive() then
				return
			end
			if done(index) then
				continue
			end
			local moved = rack:GetAttribute("Moved")
			-- as far as the port is now; the goblin moves one
			local function now(): { any }
				local target = tonumber(rack:FindFirstChild("Port" .. index .. "b"):GetAttribute("Cell"))
				local list = {}
				for _, id in way do
					table.insert(list, id)
					if tonumber(id) == target then
						break
					end
				end
				return list
			end
			local mine = now()
			if index == 3 then
				local press = drag({ table.unpack(mine, 1, #mine - 1) }, true)
				me:wait(0.4)
				shot("drag" .. number)
				me:up(press, cell(mine[#mine - 1]))
				drag({ table.unpack(mine, #mine - 1, #mine) })
			else
				drag(mine)
			end
			check(done(index), `cable {index} is not connected`)
			if index == 2 and number == 1 then
				-- pull it out again, then put it back
				client.pointer = cell(mine[2])
				me:wait(0.1)
				me:key("R")
				me:wait(0.1)
				check(not done(index), "R does not pull the cable out")
				shot("pop")
				if api.level == 3 then
					me:wait(0.8) -- the goblin may come right now
				end
				me:untilTrue("the rack to take input", 4, function()
					return rack:GetAttribute("Open")
				end)
				drag(now())
				check(done(index), "the second try does not connect")
			end
			if api.level == 3 and not moved then
				me:wait(1.4)
				shot("goblin" .. index)
				me:untilTrue("the goblin is gone", 4, function()
					return rack:GetAttribute("Open")
				end)
				me:wait(0.6)
			end
			shot("cable" .. index)
		end
		if api.level == 3 then
			check(rack:GetAttribute("Moved"), "the port did not move")
			for index, way in ways do
				if not done(index) then
					local at = rack:FindFirstChild("Port" .. index .. "b"):GetAttribute("Cell")
					check(at == tonumber(way[#way]), "the port is somewhere else")
					local from = if index % 2 == 0 then 1 else #way - 2
					drag({ table.unpack(way, from) })
					check(done(index), "the moved cable does not connect")
				end
			end
		end
		me:wait(0.6)
		shot("full" .. number)
		me:wait(0.7)
		shot("nod" .. number)
		local door = world:FindFirstChild("DoorLeft"):FindFirstChild("Lights")
		me:wait(1.35)
		shot("door" .. number)
		me:untilTrue("the doors to close", 3, function()
			return math.abs(read(door, "CFrame").LookVector.X) < 0.05 or not api.alive()
		end)
		me:wait(0.55)
		shot("wave" .. number)
	end
end
