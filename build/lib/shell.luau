-- Walls, floors, doors, lamps for the floors of a building (style of EF1). All sizes in meters.
-- local S = Shell.new(root, { h = 3.2, wall = Color3 })  -> S.G (groups by name, made on demand) and the functions below.
-- Every function works in the coordinates of the map, floor top y = 0. S.move(studs) shifts everything at the very end.
local kit = require("./kit")
local F = require("./furniture")
local roblox = kit.roblox
local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local cf, K, C, B, Cyl = kit.cf, kit.colors, F.colors, F.box, F.cyl
local hex = Color3.fromHex
local O = cf(0, 0, 0)
local FLAT = { collide = false, shadow = false }
local HW = { collide = false, shadow = false, material = "Metal" }

local Shell = {}
Shell.WARM, Shell.DAY, Shell.COLD = hex("#FFE3BD"), hex("#FFF6EA"), hex("#DCEBFF")

-- wall from a to b: local X along the wall. Returns the frame at the start and the length
function Shell.frame(x1, z1, x2, z2)
	local dx, dz = x2 - x1, z2 - z1
	return cf(x1, 0, z1, math.deg(math.atan2(-dz, dx))), math.sqrt(dx * dx + dz * dz), dx, dz
end

-- Chip reader: small black box, light on top part. at = CFrame on the wall, faces local +Z
function Shell.reader(m, at)
	local r = B(m, at, { 0.085, 0.14, 0.03 }, { 0, 0, 0.015 }, hex("#1D2025"), { name = "Reader", collide = false, shadow = false })
	F.draw(r, "Back", { { 0.2, 0.36, 0.6, 0.38, bg = hex("#30363E"), corner = 0.5 }, { 0.36, 0.45, 0.28, 0.18, bg = hex("#8A9099"), corner = 0.5 } })
	B(m, at, { 0.05, 0.014, 0.006 }, { 0, 0.047, 0.032 }, hex("#59616C"), { name = "ReaderLight", material = "Neon", collide = false, shadow = false })
end

function Shell.new(root, opts)
	opts = opts or {}
	local H = opts.h or 3.2
	local WALL = opts.wall or hex("#F2EFE9")
	local INNER = 0.15
	local S = { H = H, root = root }
	S.G = setmetatable({}, { __index = function(t, name)
		local g = kit.group(name, root)
		rawset(t, name, g)
		return g
	end })
	local G = S.G

	-------------------------------------------------------------- floors
	function S.slab(x1, z1, x2, z2, top, thick, color, material, o)
		o = o or {}
		return kit.part({ name = o.name or "Floor", size = { x2 - x1, thick, z2 - z1 }, cf = cf((x1 + x2) / 2, top - thick / 2, (z1 + z2) / 2), color = color,
			material = material, parent = o.parent or G.Floor, shadow = o.shadow == true, collide = o.collide })
	end
	-- some tiles in other tones over a base floor; share = how many of 9
	function S.tiles(x1, z1, x2, z2, w, d, tones, share, material, seed)
		local nx, nz = math.max(1, math.floor((x2 - x1) / w + 0.5)), math.max(1, math.floor((z2 - z1) / d + 0.5))
		w, d = (x2 - x1) / nx, (z2 - z1) / nz
		for ix = 0, nx - 1 do for iz = 0, nz - 1 do
			local k = (ix * 7 + iz * 5 + ix * iz * 3 + (seed or 0)) % 9
			if k < share then B(G.Floor, O, { w, 0.004, d }, { x1 + (ix + 0.5) * w, 0.0005, z1 + (iz + 0.5) * d }, tones[k % #tones + 1], { collide = false, shadow = false, material = material, name = "Tile" }) end
		end end
	end
	function S.joints(x1, z1, x2, z2, step, color)
		for x = x1 + step, x2 - 0.1, step do B(G.Floor, O, { 0.012, 0.005, z2 - z1 }, { x, 0.0015, (z1 + z2) / 2 }, color, { collide = false, shadow = false, name = "Joint" }) end
		for z = z1 + step, z2 - 0.1, step do B(G.Floor, O, { x2 - x1, 0.005, 0.012 }, { (x1 + x2) / 2, 0.0015, z }, color, { collide = false, shadow = false, name = "Joint" }) end
	end

	-------------------------------------------------------------- doors
	-- One leaf. Handles, glass and kick plates are children of the Leaf, so they move with it.
	local function leaf(m, fr, x, w, o)
		local hinge = o.leafHinge or o.hinge or -1
		local h = o.h or 2.2
		local wood = o.color == nil and not o.glass
		local p = B(m, fr, { w, h - 0.02, o.glass and 0.024 or 0.05 }, { x, h / 2, 0 }, o.glass and (o.tint or K.glass) or (o.color or hex("#CFA97A")),
			{ name = "Leaf", material = o.glass and "Glass" or (wood and "Wood" or "SmoothPlastic"), t = o.glass and 0.7 or 0, collide = true, shadow = false })
		p.PivotOffset = CFrame.new(hinge * w / 2 * kit.S, 0, 0)
		if not m.PrimaryPart then m.PrimaryPart = p end
		local hx = x - hinge * (w / 2 - (o.glass and 0.13 or 0.075))
		if o.glass then
			for _, s in { -1, 1 } do B(p, fr, { 0.05, h - 0.02, 0.05 }, { x + s * (w / 2 - 0.025), h / 2, 0 }, K.dark, FLAT) end
			B(p, fr, { w - 0.1, 0.12, 0.05 }, { x, 0.08, 0 }, K.dark, FLAT) B(p, fr, { w - 0.1, 0.06, 0.05 }, { x, h - 0.04, 0 }, K.dark, FLAT)
			for i = 0, 3 do B(p, fr, { w - 0.1, 0.045 - i * 0.004, 0.03 }, { x, 1.02 + i * 0.075, 0 }, K.white, { collide = false, shadow = false, t = 0.3 + i * 0.09, name = "Frost" }) end
			B(p, fr, { w - 0.1, 0.022, 0.032 }, { x, 0.965, 0 }, K.red, FLAT)
			for _, s in { -1, 1 } do
				Cyl(p, fr, 0.03, 0.9, { hx, 1.1, s * 0.075 }, C.steel, HW)
				for _, y in { 0.75, 1.45 } do B(p, fr, { 0.022, 0.022, 0.06 }, { hx, y, s * 0.04 }, C.steel, HW) end
			end
		else
			for _, s in { -1, 1 } do
				local z = s * 0.03
				if o.bar then -- long vertical bar with a red line: studio doors
					Cyl(p, fr, 0.032, 1.3, { hx, 1.15, s * 0.085 }, C.steel, HW)
					for _, y in { 0.62, 1.68 } do B(p, fr, { 0.022, 0.022, 0.07 }, { hx, y, s * 0.05 }, C.steel, HW) end
					B(p, fr, { 0.012, h - 0.3, 0.008 }, { x - hinge * (w / 2 - 0.28), h / 2, z }, K.red, { collide = false, shadow = false, material = "Neon" })
				else
					B(p, fr, { 0.04, 0.2, 0.008 }, { hx, 1.03, z }, C.steel, HW)
					B(p, fr, { 0.05, 0.02, 0.02 }, { hx, 1.06, s * 0.055 }, C.steel, { collide = false, shadow = false, material = "Metal", ry = 90, shape = "Cylinder" })
					B(p, fr, { 0.14, 0.022, 0.018 }, { hx + hinge * 0.055, 1.06, s * 0.08 }, C.steel, { collide = false, shadow = false, material = "Metal", shape = "Cylinder" })
				end
				B(p, fr, { w - 0.04, 0.16, 0.006 }, { x, 0.11, s * 0.027 }, C.steel, HW)
			end
		end
		return p
	end
	local function doorFrame(m, fr, w, h, color)
		local d = INNER + 0.03
		for _, s in { -1, 1 } do
			B(m, fr, { 0.06, h + 0.06, d }, { s * (w / 2 + 0.03), h / 2 + 0.03, 0 }, color, { shadow = false })
			for _, q in { -1, 1 } do B(m, fr, { 0.11, h + 0.13, 0.016 }, { s * (w / 2 + 0.055), h / 2 + 0.065, q * (d / 2 + 0.004) }, color, FLAT) end
		end
		B(m, fr, { w, 0.06, d }, { 0, h + 0.03, 0 }, color, FLAT)
		for _, q in { -1, 1 } do B(m, fr, { w + 0.22, 0.11, 0.016 }, { 0, h + 0.075, q * (d / 2 + 0.005) }, color, FLAT) end
	end
	-- fr: frame in the middle of the opening on the floor, local X along the wall.
	-- o: w, h, id, glass, locked, hinge (-1/1), double (two leaves), access, side (+1: reader on local +Z), readerX, bar, color
	function S.door(fr, o)
		local m = kit.group((o.locked and "Locked_" or "Door_") .. o.id, G.Doors)
		local h = o.h or 2.2
		doorFrame(m, fr, o.w, h, o.frame or hex("#3B3E42"))
		local leaves = {}
		if o.double then
			for _, s in { -1, 1 } do
				local q = table.clone(o)
				q.leafHinge = s
				table.insert(leaves, leaf(m, fr, s * o.w / 4, o.w / 2 - 0.012, q))
			end
		else
			leaves[1] = leaf(m, fr, 0, o.w - 0.02, o)
		end
		if o.locked then
			leaves[1]:AddTag("LockedDoor") leaves[1]:SetAttribute("Room", o.id)
		else
			m:AddTag("Door") m:SetAttribute("Id", o.id) m:SetAttribute("OpenAngle", o.open or 90)
		end
		m:SetAttribute("Access", o.access or (o.locked and "Department" or "Inside"))
		local s = o.side or 1
		Shell.reader(m, fr * cf(o.readerX or (-(o.hinge or -1) * (o.w / 2 + 0.2)), 1.12, s * (INNER / 2 + (o.readerOut or 0.008)), s == 1 and 0 or 180))
		return m
	end

	-------------------------------------------------------------- walls
	local function positions(ops, x1, z1, len, dx, dz)
		for _, op in ops do op.pos = if math.abs(dx) >= math.abs(dz) then (op.at - x1) / dx * len else (op.at - z1) / dz * len end
		table.sort(ops, function(a, b) return a.pos < b.pos end)
	end
	-- ops: { at = world x (or z for walls along z), w, kind = "door" | "gap" | "window", sill, top, sign, signLeft, ... door options }
	-- side +1 = local +Z side: for walls drawn to +x that is world +z, for walls drawn to +z it is world -x.
	-- o: t, h, color, material, skirting (color or false), inn (+1/-1: inner side of an outer wall)
	function S.wall(x1, z1, x2, z2, o)
		o = o or {}
		local fr, len, dx, dz = Shell.frame(x1, z1, x2, z2)
		local t, g, col, h = o.t or INNER, o.parent or G.Walls, o.color or WALL, o.h or H
		local ops = o.ops or {}
		positions(ops, x1, z1, len, dx, dz)
		local function piece(a, b, y1, y2)
			if b - a < 0.01 or y2 - y1 < 0.01 then return end
			B(g, fr, { b - a, y2 - y1, t }, { (a + b) / 2, (y1 + y2) / 2, 0 }, col, { name = "Wall", shadow = true, material = o.material })
			if y1 == 0 and o.skirting ~= false then B(g, fr, { b - a - 0.02, 0.09, t + 0.03 }, { (a + b) / 2, 0.045, 0 }, o.skirting or hex("#4B5159"), { name = "Skirting", collide = false }) end
		end
		local ext = t / 2 - 0.012
		local at = -ext
		for _, op in ops do
			local w = op.kind == "door" and op.w + 0.12 or op.w
			local a, b = op.pos - w / 2, op.pos + w / 2
			piece(at, a, 0, h)
			local mid = fr * cf(op.pos, 0, 0)
			if op.kind == "door" then
				piece(a - 0.02, b + 0.02, (op.h or 2.2) + 0.06, h)
				S.door(mid, op)
				if op.sign then
					local s = op.side or 1
					S.doorSign(mid * cf((op.signLeft and -1 or 1) * s * (op.w / 2 + 0.42), 1.55, s * (t / 2 + 0.015), s == 1 and 0 or 180), op.sign)
				end
			elseif op.kind == "window" then
				local s, top = op.sill or 0.9, op.top or 2.6
				piece(a, b, 0, s) piece(a, b, top, h)
				B(g, mid, { w, top - s, 0.03 }, { 0, (s + top) / 2, 0 }, K.glass, { name = "Glass", material = "Glass", t = 0.75, shadow = false })
				for _, y in { s, top } do B(g, mid, { w, 0.06, t + 0.06 }, { 0, y, 0 }, K.dark, { shadow = false }) end
				local n = math.max(1, math.floor(w / 1.4 + 0.5))
				if o.inn then
					B(g, mid, { w + 0.12, 0.035, 0.2 }, { 0, s + 0.02, o.inn * (t / 2 + 0.06) }, hex("#E9E5DC"), { shadow = false, collide = false, material = "Marble", name = "Sill" })
					B(g, mid, { w - 0.04, 0.07, 0.07 }, { 0, top - 0.06, o.inn * (t / 2 + 0.02) }, C.steel, HW)
					for i = 1, op.blind or 4 do B(g, mid, { w - 0.06, 0.004, 0.05 }, { 0, top - 0.09 - i * 0.055, o.inn * (t / 2 + 0.02) }, hex("#D9DBDD"), { rx = o.inn * 22, shadow = false, collide = false, name = "Blind" }) end
				end
				for i = 0, n do B(g, mid, { 0.05, top - s, t * 0.6 }, { -w / 2 + 0.025 + i * (w - 0.05) / n, (s + top) / 2, 0 }, K.dark, { shadow = false }) end
			else
				piece(a, b, op.top or 2.5, h)
			end
			at = b
		end
		piece(at, len + ext, 0, h)
	end
	function S.doorSign(plate, text)
		F.sign(plate, G.Doors, { w = 0.46, h = 0.2, text = text, bg = K.white, name = "DoorSign", depth = 0.02 })
		B(G.Doors, plate, { 0.46, 0.025, 0.022 }, { 0, -0.115, 0 }, K.red, { collide = false })
	end
	-- Glass front with dark posts. o: h, ops (doors), post (distance), tint, t (transparency), frost (false = clear), rails (heights of cross bars)
	function S.glass(x1, z1, x2, z2, o)
		o = o or {}
		local fr, len, dx, dz = Shell.frame(x1, z1, x2, z2)
		local g, h = o.parent or G.Walls, o.h or H
		local ops = o.ops or {}
		positions(ops, x1, z1, len, dx, dz)
		local function pane(a, b, y1)
			local w, m = b - a, (a + b) / 2
			if w < 0.05 then return end
			B(g, fr, { w, h - y1 - 0.1, 0.04 }, { m, (y1 + h) / 2, 0 }, o.tint or K.glass, { name = "Glass", material = "Glass", t = o.t or 0.78, shadow = false })
			if y1 == 0 then
				B(g, fr, { w, 0.1, 0.14 }, { m, 0.05, 0 }, K.dark, { shadow = false })
				if o.frost ~= false then
					for i = 0, 3 do B(g, fr, { w, 0.045 - i * 0.004, 0.046 }, { m, 1.02 + i * 0.075, 0 }, K.white, { collide = false, t = 0.3 + i * 0.1, shadow = false, name = "Frost" }) end
					B(g, fr, { w, 0.022, 0.05 }, { m, 0.965, 0 }, K.red, FLAT)
				end
			end
			for _, y in o.rails or { 2.5 } do if y > y1 then B(g, fr, { w, 0.05, 0.09 }, { m, y, 0 }, K.dark, FLAT) end end
			local n = math.max(1, math.floor(w / (o.post or 1.15) + 0.5))
			for i = 0, n do B(g, fr, { 0.055, h - y1 - 0.05, 0.16 }, { a + i * w / n, (y1 + h) / 2, 0 }, K.dark, { shadow = o.shadow ~= false }) end
		end
		local at = 0
		for _, op in ops do
			local a, b = op.pos - op.w / 2 - 0.06, op.pos + op.w / 2 + 0.06
			pane(at, a, 0) pane(a, b, (op.h or 2.2) + 0.1)
			op.glass = op.glass ~= false
			op.readerOut = op.readerOut or 0.02
			S.door(fr * cf(op.pos, 0, 0), op)
			-- the reader needs something solid behind it
			local rx = op.readerX or (-(op.hinge or -1) * (op.w / 2 + 0.2))
			B(g, fr, { 0.13, 0.3, 0.17 }, { op.pos + rx, 1.12, 0 }, K.dark, FLAT)
			at = b
		end
		pane(at, len, 0)
		B(g, fr, { len, 0.14, 0.14 }, { len / 2, h - 0.07, 0 }, K.dark, { shadow = false })
	end

	-------------------------------------------------------------- light
	-- Lamp: bright panel in a dark frame, the light leaves only the lower face. r = range in meters, o.y = height
	function S.lamp(x, z, len, ry, r, br, color, o)
		o = o or {}
		local c = o.parent or G.Ceiling
		local h = o.h or H
		local y, w = o.y or (h - 0.02), o.w or 0.1
		local at = cf(x, y, z, ry or 0)
		local p = B(c, at, { len, 0.03, w }, { 0, 0, 0 }, color or Shell.DAY, { material = "Neon", collide = false, shadow = false, name = "Lamp" })
		B(c, at, { len + 0.05, 0.05, w + 0.05 }, { 0, 0.018, 0 }, o.frame or hex("#2B3037"), FLAT)
		if o.y then for _, s in { -1, 1 } do Cyl(c, at, 0.008, h - y, { s * (len / 2 - 0.2), (h - y) / 2, 0 }, K.dark, FLAT) end end
		if r then kit.beam(p, { range = r, brightness = br or 1, angle = o.angle or 160, color = color or Shell.DAY, shadows = o.shadows }) end
		return p
	end
	-- Soft light in the middle of a room: the light that floor and walls throw back
	function S.fill(x, y, z, r, br, color)
		local p = B(G.Ceiling, cf(x, y, z), { 0.05, 0.05, 0.05 }, { 0, 0, 0 }, K.white, { t = 1, collide = false, shadow = false, name = "Fill" })
		kit.light(p, { range = r * kit.S, brightness = br, color = color or hex("#FFF0DC") })
	end
	-- Rail spot at height o.y, aimed at a target. r, br nil = only the fixture. o: y, ceiling (drop rod to this height), angle, shadows, color, big
	function S.spot(x, z, tx, ty, tz, r, br, o)
		o = o or {}
		local c = o.parent or G.Ceiling
		local y, k = o.y or (H - 0.2), o.big or 1
		local at = CFrame.lookAt(kit.v(x, y, z), kit.v(tx, ty, tz))
		kit.part({ name = "SpotHead", shape = "Cylinder", size = { 0.18 * k, 0.1 * k, 0.1 * k }, cf = at * CFrame.Angles(0, math.rad(90), 0), color = K.dark, material = "Metal", collide = false, shadow = false, parent = c })
		kit.part({ name = "SpotRing", shape = "Cylinder", size = { 0.02, 0.112 * k, 0.112 * k }, cf = at * CFrame.new(0, 0, -0.08 * k * kit.S) * CFrame.Angles(0, math.rad(90), 0), color = hex("#3B424B"), collide = false, shadow = false, parent = c })
		local lens = kit.part({ name = "SpotLens", size = { 0.06 * k, 0.06 * k, 0.01 }, cf = at * CFrame.new(0, 0, -0.092 * k * kit.S), color = o.color or Shell.WARM, material = "Neon", collide = false, shadow = false, parent = c })
		if o.ceiling then Cyl(c, cf(x, (y + o.ceiling) / 2 + 0.03, z), 0.022, o.ceiling - y - 0.02, { 0, 0, 0 }, K.dark, FLAT) end
		if br then kit.beam(lens, { class = "SpotLight", face = "Front", angle = o.angle or 50, range = r, brightness = br, color = o.color or Shell.WARM, shadows = o.shadows }) end
		return lens
	end

	-------------------------------------------------------------- anchors
	function S.way(id, x, z) kit.anchor("Waypoint", { Id = id }, cf(x, 0.15, z), G.Anchors) end
	function S.interact(action, x, y, z) kit.anchor("Interact", { Action = action, Prompt = action }, cf(x, y, z), G.Anchors) end
	function S.npc(id, x, z, ry) kit.anchor("NPC", { Id = id }, cf(x, 0, z, ry), G.Anchors) end -- looks to local -Z
	function S.ambience(id, x1, z1, x2, z2, y)
		kit.anchor("Ambience", { Id = id }, cf((x1 + x2) / 2, (y or H) / 2, (z1 + z2) / 2), G.Anchors, { x2 - x1, y or H, z2 - z1 })
	end
	-- Station of a task. at = floor below the middle of the board, faces the player with local +Z.
	-- o: w, h (board), y (its centre), view (distance), eye (height), stand (distance of the player from the board)
	function S.station(id, at, o)
		local m = kit.group("Station_" .. id, G.Stations)
		m:AddTag("Station") m:SetAttribute("Id", id)
		local none = { t = 1, collide = false, shadow = false }
		local board = B(m, at, { o.w, o.h, 0.1 }, { 0, o.y, 0 }, K.white, none)
		board.Name = "Board"
		board.CFrame = at * cf(0, o.y, 0, 180) -- Front face to the camera
		local view = B(m, at, { 0.3, 0.3, 0.3 }, { 0, 0, 0 }, K.white, none)
		view.Name = "View"
		view.CFrame = CFrame.lookAt((at * cf(0, o.eye, o.view)).Position, (at * cf(0, o.y, 0)).Position)
		m.PrimaryPart = board
		local s = at * cf(0, 0, o.stand)
		kit.anchor("Waypoint", { Id = id }, s * cf(0, 0.15, 0), G.Anchors)
		kit.anchor("Interact", { Action = "Task:" .. id, Prompt = "Task:" .. id }, s * cf(0, 1.3, -0.6), G.Anchors)
		return m
	end
	-- Shifts the whole map along x and writes it
	function S.save(path, studs)
		local n, lights = 0, 0
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
				if d.Transparency >= 0.99 then d.CanQuery = false end
				if studs then d.CFrame = d.CFrame + Vector3.new(studs, 0, 0) end
			elseif d:IsA("Light") then lights += 1 end
		end
		kit.save(root, path)
		print(`{root.Name} written, parts: {n}, lights: {lights}`)
	end
	return S
end

return Shell
