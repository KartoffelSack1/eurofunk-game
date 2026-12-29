-- Answers all calls with the mouse: one wrong desk first, the most angry caller first, hold music, the sign at level 3.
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
	local function calls(): { any }
		local list = {}
		for _, kid in folder:GetChildren() do
			if string.match(kid.Name, "^Call%d$") and kid:GetAttribute("State") == "waiting" then
				table.insert(list, kid)
			end
		end
		return list
	end
	local function centre(call: any): any
		return aim(read(call:FindFirstChild("Paper"), "Position"))
	end
	local function deskAt(name: string): any
		return aim(read(folder:FindFirstChild("Desk" .. name), "Position") + V3.new(0, 0, 0))
	end
	local function mistakes(): number
		return #me:all("Task", function(o)
			return o.Name == "Flash"
		end)
	end
	-- to the desk that is right at the end of the way: a VIP changes his mind while he is carried
	local function bring(call: any, wrong: string?, name: string?)
		local from = centre(call)
		local press = me:down(from)
		check(call:GetAttribute("State") == "held", "the card is not picked up")
		if call:GetAttribute("Vip") then
			for step = 1, 40 do
				me:move(press, from + V2.new(step, step))
				Sim.frame()
			end
			from += V2.new(40, 40)
			shot("vip")
		end
		local to = deskAt(wrong or call:GetAttribute("Desk"))
		for step = 1, 12 do
			me:move(press, from:Lerp(to, step / 12))
			Sim.frame()
		end
		me:wait(0.1)
		if name then
			shot(name)
		end
		me:up(press, to)
		me:wait(0.06)
	end
	me:wait(1.6)
	local first = calls()[1]
	check(first ~= nil, "nobody calls")
	if not first then
		return
	end
	shot("start")
	local right = first:GetAttribute("Desk")
	local other = right
	for _, name in { "hardware", "network", "software", "accounts" } do
		if name ~= right and folder:FindFirstChild("Desk" .. name) then
			other = name
		end
	end
	if not first:GetAttribute("Vip") then
		bring(first, other)
		check(mistakes() == 1, "a wrong desk is not a mistake")
		shot("wrong")
		me:wait(1)
		check(first:GetAttribute("State") == "waiting", "the caller does not come back")
	end
	if api.level > 1 then
		me:wait(6)
		shot("angry")
		me:key("M")
		me:wait(1.5)
		shot("music")
	end
	local done, guard, hung = 0, 0, false
	while api.alive() and guard < 200 do
		guard += 1
		local list = calls()
		local out = {}
		for _, call in list do
			if call:GetAttribute("Outage") then
				table.insert(out, call)
			end
		end
		if #out >= 2 and not hung then
			hung = true
			me:wait(0.8)
			shot("outage")
			local sign = folder:FindFirstChild("HangSign")
			local from = aim(read(sign:FindFirstChild("Plate"), "Position"))
			local to = aim(read(folder:FindFirstChild("Notice"), "Position"))
			local press = me:down(from)
			for step = 1, 20 do
				me:move(press, from:Lerp(to, step / 20))
				Sim.frame()
				if step == 16 then
					shot("sign")
				end
			end
			me:up(press, to)
			me:wait(0.7)
			shot("known")
			me:wait(0.3)
		elseif #list > #out then
			local call: any = nil
			for _, one in list do
				call = if call or one:GetAttribute("Outage") then call else one
			end
			done += 1
			me:wait(0.5)
			if call:GetAttribute("State") == "waiting" then
				bring(call, nil, if done == 5 then "drag" else nil)
				check(
					call:GetAttribute("State") == "gone" or call:GetAttribute("Vip"),
					"the right desk does not take: " .. call:GetAttribute("Text")
				)
			end
			if done == 6 then
				me:wait(0.3)
				shot("flow")
			end
		else
			me:wait(0.2)
			if folder:GetAttribute("Over") then
				me:wait(0.35)
				shot("party1")
				me:wait(1.5)
				shot("party2")
				break
			end
		end
	end
	check(guard < 200, "the round never ends")
	check(api.level < 3 or hung, "nothing broke at level 3")
end
