-- Drags all blocks into the hosts by the known solution, breaks the twin rule once (level 2) and moves the
-- blocks of the dead host to the empty one (level 3).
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
	local function grip(block: any): any
		local cell = block:FindFirstChild("Cell1")
		return aim((read(cell, "CFrame") * roblox.CFrame.new(0, 0, read(cell, "Size").Z / 2)).Position)
	end
	-- the middle of a slot, on the plane where the blocks are held
	local function slot(host: number, x: number, y: number): any
		local grid = folder:FindFirstChild("Grid" .. host)
		local size = read(grid, "Size")
		local wide = size.X / grid:GetAttribute("Cols")
		return aim(
			(read(grid, "CFrame") * roblox.CFrame.new(
				-size.X / 2 + (x + 0.5) * wide,
				size.Y / 2 - (y + 0.5) * wide,
				0.4
			)).Position
		)
	end
	local function mistakes(): number
		local flash = me:all("Task", function(o)
			return o.Name == "Flash"
		end)
		return #flash
	end
	me:wait(1.7)
	shot("start")
	local blocks = {}
	for _, kid in folder:GetChildren() do
		if string.match(kid.Name, "^Block%d+$") then
			table.insert(blocks, kid)
		end
	end
	check(#blocks >= 7 and #blocks <= 12, "strange number of blocks: " .. #blocks)
	local function bring(block: any, host: number, name: string?)
		local press = me:down(grip(block))
		me:wait(0.05)
		local guard = 0
		while block:GetAttribute("Turn") ~= block:GetAttribute("SolTurn") and guard < 4 do
			me:key("R")
			guard += 1
			me:wait(0.05)
		end
		check(block:GetAttribute("Turn") == block:GetAttribute("SolTurn"), "R does not turn the block")
		local from = press.start
		local to = slot(host, block:GetAttribute("AimX"), block:GetAttribute("AimY"))
		for step = 1, 16 do
			me:move(press, from:Lerp(to, step / 16))
			Sim.frame()
		end
		me:wait(0.25)
		if name then
			shot(name)
		end
		me:up(press, to)
		me:wait(0.25)
	end
	local twin: any = nil
	for i, block in blocks do
		if block:GetAttribute("Rule") == "twin" then
			if twin then
				-- the wrong host first
				local home = block:GetAttribute("SolHost")
				local other = twin:GetAttribute("SolHost")
				local press = me:down(grip(block))
				local to = slot(other, 1.5, 1.5)
				local found = false
				for y = 0, 3 do
					for x = 0, 3 do
						if not found then
							me:move(press, slot(other, x, y))
							me:wait(0.05)
							for _, kid in folder:GetChildren() do
								if kid.Name == "Ghost" and read(kid, "Transparency") < 1 then
									found, to = true, slot(other, x, y)
								end
							end
						end
					end
				end
				if found then
					shot("rule")
				end
				me:up(press, to)
				me:wait(0.1)
				check(block:GetAttribute("State") == "belt", "a twin moved in with its twin")
				check(mistakes() == 1 or not found, "breaking a rule is not a mistake")
				me:wait(0.8)
				check(home ~= other, "the solution breaks the rule itself")
			end
			twin = block
		end
		bring(block, block:GetAttribute("SolHost"), if i == #blocks // 2 + 1 then "drag" else nil)
		check(block:GetAttribute("State") == "host", `block {i} does not stay in the host`)
		if i == 2 and api.level == 1 then
			-- out again and back
			me:drag(grip(block), aim(read(folder:FindFirstChild("Tag1"), "Position") + V3.new(0, 1, 0)), 0.3)
			me:wait(0.5)
			check(block:GetAttribute("State") == "belt", "a block does not come out of the host")
			bring(block, block:GetAttribute("SolHost"))
			check(block:GetAttribute("State") == "host", "a block does not go in again")
		end
	end
	if api.level == 3 then
		me:wait(1.3)
		shot("smoke")
		me:wait(1)
		shot("jump")
		me:wait(1.8)
		shot("lunch")
		local dead, used = 0, {}
		for host = 1, 3 do
			if folder:FindFirstChild("Grid" .. host):GetAttribute("Dead") then
				dead = host
			end
		end
		check(dead > 0, "no host died")
		for _, block in blocks do
			used[block:GetAttribute("SolHost")] = true
		end
		local empty = 0
		for host = 1, 3 do
			if not used[host] then
				empty = host
			end
		end
		check(dead ~= empty, "the empty host died")
		if api.late then
			me:wait(51)
			shot("late")
		end
		for i, block in blocks do
			if block:GetAttribute("SolHost") == dead then
				check(block:GetAttribute("State") == "belt", "a block sits in the dead host")
				bring(block, empty, if i > #blocks // 2 then "failover" else nil)
				check(block:GetAttribute("State") == "host", `block {i} does not move over`)
			end
		end
	end
	me:wait(0.9)
	shot("party1")
	me:wait(0.8)
	shot("party2")
	me:wait(0.7)
	shot("party3")
end
