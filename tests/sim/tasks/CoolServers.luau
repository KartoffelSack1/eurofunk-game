-- Cools all rooms with the mouse: turns by click and R, drags from the tray and across the room, follows the hint attributes.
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
	-- the task aims at the plane 1.05 in front of the board, the dots are at 0.24
	local function cell(x: number, y: number): any
		local dot = folder:FindFirstChild(`Dot{x}_{y}`)
		local toward = (read(client.camera, "CFrame").LookVector * V3.new(1, 0, 1)).Unit * -0.8
		return aim(read(dot, "Position") + toward)
	end
	local function where(model: any): any
		return aim(read(model:FindFirstChild("Base"), "Position"))
	end
	local function get(name: string): any
		return folder:GetAttribute(name)
	end
	me:wait(1)
	shot("start")
	local limit = Sim.now + 150
	local rooms, moves, dragged, clicked, last = 0, 0, 0, 0, 0
	local broke = false
	while api.alive() and Sim.now < limit do
		if get("Busy") then
			if get("Room") == ({ 3, 2, 2 })[api.level] and moves > 0 and rooms == get("Room") then
				me:wait(0.75)
				shot("breeze")
				me:wait(1.1)
				shot("snow")
				break
			end
			me:wait(0.1)
			continue
		end
		if rooms ~= get("Room") then
			rooms = get("Room")
			last = 0
			me:wait(1)
			shot("room" .. rooms)
		end
		local id = get("HintPiece")
		if id == 0 then
			if last ~= -1 then
				me:wait(0.7)
				shot("flow" .. rooms .. if broke then "b" else "")
				last = -1
			end
			me:wait(0.1)
			continue
		end
		if last == -1 and api.level == 3 then
			broke = not broke
			me:wait(0.5)
			shot("break" .. rooms)
		end
		last = id
		local piece = folder:FindFirstChild("Piece" .. id)
		local x, y = get("HintX"), get("HintY")
		local from = where(piece)
		if x == 0 then -- in the way: back to the tray
			me:drag(from, aim(read(folder:FindFirstChild("Tray"), "Position")), 0.3)
			check(piece:GetAttribute("X") == 0, "a piece does not go back to the tray")
		elseif piece:GetAttribute("X") ~= x or piece:GetAttribute("Y") ~= y then
			local press = me:down(from)
			local to = cell(x, y)
			for step = 1, 16 do
				me:move(press, from:Lerp(to, step / 16))
				Sim.frame()
			end
			if dragged == 1 then
				me:wait(0.35)
				shot("drag")
			end
			if dragged % 2 == 0 and piece:GetAttribute("Kind") ~= "panel" then
				local was = piece:GetAttribute("Turn")
				me:key("R")
				check(piece:GetAttribute("Turn") ~= was, "R does not turn a dragged piece")
			end
			me:up(press, to)
			dragged += 1
			check(
				piece:GetAttribute("X") == x and piece:GetAttribute("Y") == y,
				`piece {id} is not on its cell {x} {y}`
			)
		else
			local was = piece:GetAttribute("Turn")
			me:up(me:down(from), from)
			check(piece:GetAttribute("Turn") == (was + 3) % 4, "a click does not turn")
			clicked += 1
		end
		moves += 1
		me:wait(0.45)
	end
	check(moves > 3 and dragged > 0 and clicked > 0, "hardly anything happened")
	me:up(me:down(V2.new(300, 400)), V2.new(300, 400)) -- after the end nothing may move
	me:key("R")
end
