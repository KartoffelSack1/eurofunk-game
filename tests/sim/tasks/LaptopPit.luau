-- Plays the pit stop with mouse and keys: follows the attributes Next<bay>, makes two mistakes on purpose at level 2.
local roblox = require("@lune/roblox") :: any
local V2, V3, CF = roblox.Vector2, roblox.Vector3, roblox.CFrame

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
	local function part(model: string, name: string): any
		for _, kid in folder:GetChildren() do
			if kid.Name == model then
				local found = kid:FindFirstChild(name)
				if found then
					return found
				end
			end
		end
		check(false, `no {model}.{name}`)
		return nil
	end
	local function on(model: string, name: string, offset: any?): any
		local it = part(model, name)
		if not it then
			return V2.new(5, 400)
		end
		local p = aim((read(it, "CFrame") * CF.new(offset or V3.zero)).Position)
		check(
			p.X > 0 and p.X < client.viewport.X and p.Y > client.viewport.Y * 0.1 and p.Y < client.viewport.Y,
			`{model}.{name} is outside of the screen ({p.X // 1}, {p.Y // 1})`
		)
		return p
	end
	local function mistakes(): number
		return #me:all("Task", function(o)
			return o.Name == "Flash"
		end)
	end
	local function nextOf(bay: number): string
		return folder:GetAttribute("Next" .. bay) or "none"
	end
	local bays = if api.level == 3 then 2 else 1
	local limit = Sim.now + 150
	me:untilTrue("the first laptop", 5, function()
		return nextOf(1) ~= "busy" and nextOf(1) ~= "none"
	end)
	me:wait(0.6)
	shot("start")
	local seen: { [string]: number } = {}
	local tried: { [string]: boolean } = {}
	local round = 0
	local wrongDone, earlyDone = false, false
	while api.alive() and Sim.now < limit and not folder:GetAttribute("Parade") do
		round += 1
		local bay, step = 1, "wait"
		for b = 1, bays do
			local now = nextOf(b)
			if now ~= "wait" and now ~= "busy" and now ~= "none" then
				bay, step = b, now
				if now == "answer" then
					break
				end
			end
		end
		if step == "wait" then
			Sim.frame()
			if nextOf(1) == "none" and (bays == 1 or nextOf(2) == "none") then
				break
			end
			continue
		end
		me:wait(0.25) -- a person has to look
		if nextOf(bay) ~= step then
			continue
		end
		local id = folder:GetAttribute("Rig" .. bay)
		local words = string.split(step, ":")
		local what = words[1]
		seen[what] = (seen[what] or 0) + 1
		local base, lid = "Base" .. id, "Lid" .. id
		if seen[what] == 1 then
			shot("before-" .. what)
		end
		if api.level == 2 and not earlyDone and what ~= "sticker" then
			earlyDone = true
			me:drag(on("OkRoll", "Disc"), on(base, "Body"), 0.4)
			check(mistakes() == 1, "a sticker on a broken laptop is not a mistake")
			shot("early")
			me:wait(0.6)
		end
		local lie = folder:GetAttribute("Lie" .. bay)
		local slip = if (what == "can" or (what == "take" and words[2] ~= "screen"))
				and (lie == "battery" or lie == "memory")
			then part("Old_" .. lie .. id, "Body")
			else nil
		if slip then
			-- the slip is wrong: the healthy part must come back without a mistake
			local before = mistakes()
			me:drag(on("Old_" .. lie .. id, "Body"), on("Box_reuse", "Front"), 0.35)
			me:wait(0.3)
			check(mistakes() == before, "a wrong slip costs a mistake")
			check(folder:GetAttribute("Lie" .. bay) == "", "the wrong slip was not noticed")
			shot("lie")
		end
		if what == "flip" then
			if seen.flip % 2 == 1 then
				me:up(me:down(on("Cart" .. id, "Flip" .. bay)), V2.new(5, 400))
			else
				local press = me:down(V2.new(5, 400))
				me:move(press, on("Cart" .. id, "Box"))
				me:up(press, on("Cart" .. id, "Box"))
				me:key("F")
			end
		elseif what == "take" then
			local old = on(`Old_{words[2]}{id}`, "Body")
			local press = me:down(old)
			me:wait(0.1)
			local box = nextOf(bay)
			check(string.sub(box, 1, 3) == "box", "the old part is not in the hand, but " .. box)
			local right = string.sub(box, 5)
			if api.level == 2 and not wrongDone then
				wrongDone = true
				local other = if right == "reuse" then "recycle" else "reuse"
				local to = on("Box_" .. other, "Front")
				for i = 1, 20 do
					me:move(press, old:Lerp(to, i / 20))
					Sim.frame()
				end
				me:up(press, to)
				me:wait(0.5)
				check(nextOf(bay) == step, "after the wrong box the part is not back")
				continue
			end
			local to = on("Box_" .. right, "Front")
			for i = 1, 20 do
				me:move(press, old:Lerp(to, i / 20))
				Sim.frame()
				if i == 12 and seen.take <= 2 then
					shot("drag-old" .. seen.take)
				end
			end
			me:up(press, to)
			me:wait(0.1)
			check(string.sub(nextOf(bay), 1, 4) == "part", "the box did not take the part: " .. nextOf(bay))
		elseif what == "part" then
			local name = `Shelf_{words[2]}{words[3]}`
			local other = ({ ["13"] = "15", ["15"] = "13", ["4"] = "5", ["5"] = "4" } :: any)[words[3]]
			local slot = on(if words[2] == "screen" then lid else base, "Slot_" .. words[2])
			if api.level > 1 and not tried[words[2]] then
				tried[words[2]] = true
				me:drag(on(`Shelf_{words[2]}{other}`, "Body"), slot, 0.35)
				check(nextOf(bay) == step, "a wrong part was accepted")
				me:wait(0.15)
				shot("misfit-" .. words[2])
				me:wait(1)
			end
			local from = on(name, "Body")
			local press = me:down(from)
			for i = 1, 22 do
				me:move(press, from:Lerp(slot, i / 22))
				Sim.frame()
				if i == 15 then
					shot("drag-new")
				end
			end
			me:up(press, slot)
			me:wait(0.15)
			check(nextOf(bay) ~= step, "the right part does not fit: " .. step)
		elseif what == "shake" then
			local middle = on(base, "Keys", V3.new(0, 0.3, 0))
			local press = me:down(middle)
			for i = 1, 200 do
				me:move(
					press,
					middle + V2.new(math.sin(i / 60 * 2 * math.pi * 2.2) * client.viewport.X * 0.08, 0)
				)
				Sim.frame()
				if i == 50 then
					shot("shake")
				end
				if nextOf(bay) ~= step then
					break
				end
			end
			me:up(press, middle)
			check(nextOf(bay) ~= step, "crumbs do not fall out")
		elseif what == "can" or what == "cloth" then
			local from = if what == "can" then on("Can", "Body") else on("Cloth", "Fold1")
			local target = if what == "can" then part(`Fan{id}`, "Hub") else part(lid, "Slot_screen")
			local press = me:down(from)
			local size = read(target, "Size")
			local rx, ry =
				if what == "can" then 0.8 else size.X * 0.42, if what == "can" then 0.8 else size.Y * 0.4
			for i = 1, 420 do
				local t = i / 60
				local off = if what == "can"
					then V3.new(math.cos(t * 7) * rx * (t % 1), math.sin(t * 7) * ry * (t % 1), 0)
					else V3.new(math.sin(t * 9) * rx, math.cos(t * 1.7) * ry, 0)
				local at = if what == "can" then CF.new(read(target, "Position")) else read(target, "CFrame")
				me:move(press, aim((at * CF.new(off)).Position))
				Sim.frame()
				if i == 34 then
					shot(what)
				end
				if nextOf(bay) ~= step then
					break
				end
			end
			me:up(press, from)
			check(nextOf(bay) ~= step, what .. " does not clean")
		elseif what == "peel" then
			local from = on("Peel" .. id, "Label")
			me:drag(from, from + V2.new(client.viewport.X * 0.22, 120), 0.35)
			me:wait(0.4)
			check(nextOf(bay) ~= step, "the sticker does not come off")
			shot("update")
		elseif what == "answer" then
			shot("ask")
			local at = on(lid, "Slot_screen")
			me:up(me:down(at), at)
			me:wait(0.1)
			check(nextOf(bay) ~= step, "the click on the question does nothing")
		elseif what == "sticker" then
			me:drag(on("OkRoll", "Disc"), on(if part(lid, "Body") then lid else base, "Body"), 0.35)
			me:wait(0.45)
			check(nextOf(bay) == "busy", "the OK sticker does not work: " .. nextOf(bay))
			shot("ok" .. seen.sticker)
			me:wait(0.5)
			shot("closed")
		else
			check(false, "unknown step " .. step)
			break
		end
		me:wait(0.05)
	end
	check(Sim.now < limit, "the round does not end")
	me:wait(1.1)
	shot("parade1")
	me:wait(1.4)
	shot("parade2")
end
