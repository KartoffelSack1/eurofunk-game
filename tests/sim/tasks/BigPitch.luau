-- Picks slides, draws on the flip chart and keeps the beat with 60 ms of noise. One slide for nobody on purpose.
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
	local function state(): string
		return folder:GetAttribute("State")
	end
	local function place(model: string, part: string): any
		return aim(read(folder:FindFirstChild(model):FindFirstChild(part), "Position"))
	end
	local noise = 77
	local function gauss(): number
		noise = noise * 16807 % 2147483647
		local a = noise / 2147483647
		noise = noise * 16807 % 2147483647
		return math.sqrt(-2 * math.log(a)) * math.cos(2 * math.pi * noise / 2147483647)
	end
	local function click(at: any)
		me:up(me:down(at), at)
	end
	-- presses when a mark is in the ring, like a person: it sees when the mark will be there
	local function beat(name: string)
		local ring = place("Lane", "Ring").X
		local plan: { [any]: { x: number, at: number, press: number?, off: number } } = {}
		local halfway = false
		local count, presses = 0, 0
		local limit = Sim.now + 25
		while state() == "beat" and Sim.now < limit and api.alive() do
			for _, model in folder:GetChildren() do
				if string.match(model.Name, "^Mark%d+$") and not model:GetAttribute("Phone") then
					local x = aim(read(model:FindFirstChild("Disc"), "Position")).X
					local seen = plan[model]
					if not seen then
						plan[model] = { x = x, at = Sim.now, off = gauss() * 0.06 }
						count += 1
					elseif
						not seen.press
						and x < client.viewport.X * 0.75
						and x < seen.x
						and seen.x < client.viewport.X
					then
						local speed = (seen.x - x) / (Sim.now - seen.at)
						seen.press = Sim.now + (x - ring) / speed + seen.off
					elseif not seen.press then
						seen.x, seen.at = x, Sim.now
					end
				end
			end
			for _, seen in plan do
				if seen.press and Sim.now >= seen.press then
					seen.press = math.huge
					presses += 1
					if presses % 3 == 0 then
						click(V2.new(640, 600))
					else
						me:key("Space", "Begin")
					end
					if presses == (if api.level == 3 then 2 else 4) and not halfway then
						halfway = true
						shot(name)
					end
				end
			end
			Sim.frame()
		end
		check(state() ~= "beat", "the rhythm does not end")
		check(presses >= 6, "too few marks: " .. presses)
	end
	me:wait(0.6)
	shot("start")
	local wrong = 0
	local limit = Sim.now + 170
	while api.alive() and Sim.now < limit do
		local now = state()
		local step = folder:GetAttribute("Step")
		if now == "pick" then
			me:wait(0.5)
			local bad = step == 3 and wrong == 0
			local id = folder:GetAttribute(if bad then "Nobody" else "Best")
			local at = place("Card" .. id, "Face")
			local press = me:down(V2.new(4, 400))
			me:move(press, at)
			me:up(press, at)
			me:wait(0.3)
			shot("pick" .. step)
			click(at)
			check(state() ~= "pick", "a click does not choose the slide")
			me:wait(1.1)
			shot("react" .. step)
			if bad then
				wrong = 1
				check(#me:all("Task", function(o)
					return o.Name == "Flash"
				end) == 1, "a slide for nobody says nothing")
			end
		elseif now == "draw" then
			me:wait(0.4)
			local i = 1
			while folder:FindFirstChild("Dot" .. i) do
				i += 1
			end
			local press = me:down(aim(read(folder:FindFirstChild("Dot1"), "Position")))
			for n = 2, i - 1 do
				local dot = folder:FindFirstChild("Dot" .. n)
				if not dot then
					break
				end
				local to = aim(read(dot, "Position")) + V2.new(gauss(), gauss()) * 2
				me:move(press, to)
				Sim.run(0.03)
				if n == i // 2 then
					shot("draw" .. step)
				end
			end
			me:up(press, V2.new(640, 300))
			check(state() ~= "draw", "the drawing is not finished")
		elseif now == "beat" then
			beat("beat" .. step)
			me:wait(0.5)
			shot("after" .. step)
		elseif now == "question" then
			me:wait(0.6)
			shot("question")
			click(place("Card" .. folder:GetAttribute("Good"), "Face"))
			check(state() ~= "question", "an answer is not taken")
		end
		if step == 4 and state() == "wait" and folder:FindFirstChild("Confetti") then
			break
		end
		if step == 2 and state() == "wait" and folder:FindFirstChild("Smoke") then
			me:wait(0.5)
			shot("dead")
		end
		me:wait(0.05)
	end
	me:wait(1.4)
	shot("end")
end
