-- Signs and shreds all papers with the mouse. Level 1: forgets a signature and is wrong once, level 2: lifts pages,
-- level 3: reading glass and cup.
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
	local function state(): string
		return folder:GetAttribute("State")
	end
	local function thing(model: string, part: string): any
		local found = folder:FindFirstChild(model)
		return found and found:FindFirstChild(part)
	end
	-- a point of the paper; x from the middle, y from the top, 0..1
	local function onPaper(x: number, y: number): any
		local best = nil
		for _, model in folder:GetChildren() do
			if model.Name == "Paper" then
				best = model
			end
		end
		local low, high = nil, nil
		for _, part in best:GetChildren() do -- the front page comes last
			if part.Name == "Band1" then
				high = part
			elseif part.Name == "Band10" then
				low = part
			end
		end
		local a, b = read(high, "CFrame"), read(low, "CFrame")
		return aim((a * V3.new(x, 0, 0)):Lerp(b * V3.new(x, 0, 0), (y - 0.05) / 0.9))
	end
	local function spot(name: string): any
		if name == "OUT" then
			return aim(read(folder:FindFirstChild("Tray"), "Position"))
		end
		return aim(read(thing("Shredder", "Lip"), "Position") + V3.new(0, 0.6, 0))
	end
	local function scribble(size: number)
		local press = me:down(onPaper(-2.6, 0.82))
		for i = 1, 40 do
			me:move(press, onPaper(-2.6 + i / 40 * 2.8 * size, 0.82 + 0.06 * size * math.sin(i * 0.9)))
			Sim.frame()
		end
		return press
	end
	local signings = 0
	local function sign()
		signings += 1
		local press = scribble(1)
		if signings == 2 then
			shot("ink")
		end
		me:up(press, onPaper(0, 0.82))
		check(folder:GetAttribute("Signed"), "a long scribble is no signature")
		me:wait(0.3)
	end
	local function carry(to: string, name: string?)
		local from, goal = onPaper(-1, 0.4), spot(to)
		local press = me:down(from)
		for i = 1, 22 do
			me:move(press, from:Lerp(goal, i / 22))
			Sim.frame()
			if name and i == 9 then
				shot(name)
			end
		end
		me:wait(0.12)
		if name then
			shot(name .. "2")
		end
		me:up(press, goal)
	end
	me:wait(0.35)
	shot("fall")
	local count = ({ 7, 8, 9 })[api.level]
	for n = 1, count do
		if me:untilTrue("paper " .. n, 9, function()
			return state() == "home"
		end) == false then
			return
		end
		me:wait(0.5)
		local answer = folder:GetAttribute("Answer")
		if n == 1 then
			shot("first")
		end
		if n == count // 2 + 1 then
			shot("half")
		end
		if folder:GetAttribute("Wind") then
			if api.level == 3 and n > 1 then
				me:wait(1.6)
				shot("wind")
			end
			me:drag(aim(read(thing("Cup", "Foam"), "Position")), onPaper(-2.4, 0.1), 0.4)
			check(folder:GetAttribute("Pinned"), "the cup does not stay on the paper")
			me:wait(0.3)
			shot("cup")
		end
		if folder:GetAttribute("Page2") then
			local at = onPaper(3.1, 0.92)
			local press = me:down(at)
			me:wait(0.7)
			shot("page")
			me:up(press, at)
			me:wait(0.6)
		end
		if folder:GetAttribute("Small") and api.level == 3 then
			me:drag(aim(read(thing("Lens", "Glass"), "Position")), onPaper(-0.2, 0.94), 0.5)
			me:wait(0.4)
			shot("lens")
		end
		if n == 1 and api.level == 1 then
			local press = scribble(0.1)
			me:up(press, onPaper(-2.4, 0.82))
			check(not folder:GetAttribute("Signed"), "a dot is a signature")
			me:wait(0.2)
			carry("OUT")
			check(state() == "home", "an unsigned paper lands in OUT")
			me:wait(1)
		end
		if n == 3 and api.level < 3 then
			-- the wrong way
			if answer == "sign" then
				carry("SHRED")
			else
				sign()
				carry("OUT")
			end
			check(state() == "explain", "a wrong decision is not explained")
			me:wait(1)
			shot("wrong")
			local at = onPaper(0, 0.5)
			me:up(me:down(at), at)
			check(state() == "wait", "a click does not go on")
			me:wait(0.2)
		elseif answer == "sign" then
			sign()
			carry("OUT", if n == 2 then "carry" else nil)
			check(state() ~= "home", "the signed paper does not land in OUT")
		else
			carry("SHRED", if n == 4 then "feed" else nil)
			check(state() ~= "home", "the shredder does not eat")
			me:wait(0.42)
			shot("eat")
		end
	end
	me:wait(1.8)
	shot("end1")
	me:wait(0.6)
	shot("end2")
	me:wait(0.6)
	shot("end3")
end
