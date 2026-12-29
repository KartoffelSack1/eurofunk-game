-- Builds every display with drags and clicks, sends one wrong display first, changes the language at level 3.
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
	local function spot(o: any): any
		return aim(read(o, "Position"))
	end
	local function list(pattern: string): { any }
		local found = {}
		for _, kid in folder:GetChildren() do
			if string.match(kid.Name, pattern) then
				table.insert(found, kid)
			end
		end
		return found
	end
	local function face(tile: any): any
		return spot(tile:FindFirstChild("Face"))
	end
	local function tileFor(kind: string, value: string?, notValue: string?): any
		for _, tile in list("^Tile%d+$") do
			if tile:GetAttribute("Kind") == kind and tile:GetAttribute("State") == "tray" then
				local own = tile:GetAttribute("Value")
				if own == value or (value == nil and own ~= notValue) then
					return tile
				end
			end
		end
		return nil
	end
	local function drag(tile: any, slot: any, name: string?)
		local from, to = face(tile), spot(slot)
		local press = me:down(from)
		for step = 1, 16 do
			me:move(press, from:Lerp(to, step / 16))
			Sim.frame()
			if step == 11 and name then
				shot(name)
			end
		end
		me:wait(0.08)
		me:up(press, to)
		me:wait(0.3)
		check(
			tile:GetAttribute("State") == "slot",
			"the tile " .. tile:GetAttribute("Value") .. " does not stay on the display"
		)
	end
	local function phase(): string
		return folder:GetAttribute("Phase")
	end
	local function flashes(): number
		return #me:all("Task", function(o)
			return o.Name == "Flash"
		end)
	end
	local function fill()
		local guard = 0
		while guard < 24 do
			guard += 1
			local todo = nil
			for _, slot in list("^Slot%d+$") do
				local there = false
				for _, tile in list("^Tile%d+$") do
					there = there
						or tile:GetAttribute("State") == "slot"
							and (read(tile:FindFirstChild("Face"), "Position") - read(slot, "Position")).Magnitude < 0.9
				end
				if not there then
					todo = slot
					break
				end
			end
			if not todo then
				return
			end
			local tile = tileFor(todo:GetAttribute("Kind"), todo:GetAttribute("Need"))
			if not check(tile, "no tile for " .. todo:GetAttribute("Kind")) and not tile then
				return
			end
			drag(tile, todo, if guard == 2 then "drag" else nil)
			me:wait(0.15)
		end
		check(false, "the display does not get full")
	end
	me:wait(1.6)
	shot("start")
	local waves = ({ 2, 3, 2 })[api.level]
	for wave = 1, waves do
		me:untilTrue("wave " .. wave, 8, function()
			return folder:GetAttribute("Wave") == wave and phase() == "build"
		end)
		me:wait(1)
		if wave == 1 then
			-- not complete: no mistake
			me:key("Space")
			me:wait(0.1)
			check(phase() == "build" and flashes() == 0, "an empty display is sent")
			-- a click puts a tile away, a second click takes it back
			local any = tileFor("street", nil, "")
			me:down(face(any))
			me:up(me:down(face(any)), face(any))
			me:wait(0.5)
			check(any:GetAttribute("State") == "slot", "a click does not place the tile")
			me:up(me:down(face(any)), face(any))
			me:wait(0.5)
			check(any:GetAttribute("State") == "tray", "a click does not take the tile back")
			if api.level == 3 then
				shot("language")
				local body = read(folder:FindFirstChild("Display"), "CFrame")
				local chip = aim((body * roblox.CFrame.new(5.47, 2.16, 0)).Position)
				for _ = 1, 2 do
					me:up(me:down(chip), chip)
					me:wait(0.2)
				end
			end
			-- everything right but the gate
			local gate, first = nil, nil
			for _, slot in list("^Slot%d+$") do
				if slot:GetAttribute("Kind") == "gate" and not gate then
					gate = slot
				end
				first = first or slot
			end
			if api.level < 3 then
				drag(tileFor("gate", nil, gate:GetAttribute("Need")), gate)
				fill()
				me:key("Space")
				me:wait(2.7)
				check(flashes() == 1, "a wrong gate is not a mistake")
				shot("wrong")
				me:untilTrue("the display is open again", 4, function()
					return phase() == "build"
				end)
				me:wait(0.8)
			end
		end
		if wave == 2 and api.level == 2 then
			me:wait(35) -- too slow on purpose
			check(#list("^Crew") > 0, "the crew does not come when the time is over")
			shot("late")
		end
		if api.level == 3 and wave == 2 then
			local seen = false
			for _, slot in list("^Slot%d+$") do
				drag(tileFor(slot:GetAttribute("Kind"), slot:GetAttribute("Need")), slot)
				me:wait(0.9)
				if folder:FindFirstChild("Pallet") and not seen then
					seen = true
					shot("blocked")
				end
				if #list("^Pallet$") > 0 and seen then
					break
				end
			end
			check(seen, "no gate gets blocked")
		end
		fill()
		shot("full" .. wave)
		local button = folder:FindFirstChild("SendButton"):FindFirstChild("Send")
		me:up(me:down(spot(button)), spot(button))
		me:wait(1.9)
		shot("look" .. wave)
		me:wait(0.95)
		shot("go" .. wave)
		me:wait(0.75)
		shot("drive" .. wave)
	end
	me:untilTrue("the final moment", 6, function()
		return phase() == "final"
	end)
	me:wait(1.6)
	shot("final")
end
