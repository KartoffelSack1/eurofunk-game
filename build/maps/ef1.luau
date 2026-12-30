-- EF1 ground floor, first playable version. Run in the project folder: lune run build/maps/ef1.luau
-- Meters, origin = middle of the entrance door, +X right, +Z down on the plan (towards the street), floor top y = 0.
local fs = require("@lune/fs")
local kit = require("../lib/kit")
local F = require("../lib/furniture")
local Text = require("../../src/shared/Text")
local logo = require("../lib/logo")
local U = require("../lib/studio")
local edesk = if fs.isFile("build/lib/edesk.luau") then require("../lib/edesk") else nil
local roblox = kit.roblox
local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local cf, K, C, B, Cyl = kit.cf, kit.colors, F.colors, F.box, F.cyl
local hex = Color3.fromHex
local O = cf(0, 0, 0)
local rooms, posters = Text.signs.rooms, Text.signs.posters

-- Words that only exist as signs in this map
local T = {
	desk = rooms.FrontDesk, comsol = "Com-Sol",
	cup1 = "Salzburg Company\nof the Year 2017", cup2 = "Training Company\nof the Year 2017",
	flurfunk = "Flurfunk", flurfunkSub = "100% coverage, 0% encryption", up = "EF1 upstairs: coming soon", goblin = "IT-Sol field office",
	betr = "Betriebsärztin", s1 = "Schulung 1", s2 = "Schulung 2", s3 = "Schulung 3", wc = rooms.Toilet, stairs = rooms.Stairs,
	kitchen = rooms.CoffeeKitchen, showroom = "Showroom", garderobe = "Garderobe", garage = "Garage / " .. rooms.LoadingBay,
	price = "Machine: 9.499 €   Beans: 1,99 €", laptop = "Laptop offen?\nLeberkäsjause!", refund = "Refund forms (Berufsschule)", refundSub = "in review since 1969",
}

local root = kit.group("EF1", nil)
local G = {}
for _, n in { "Floor", "Walls", "Doors", "Ceiling", "Lobby", "Lounge", "Schulung1", "Stairs", "Kitchen", "Corridors", "Showroom", "Garderobe", "ComSol", "Garage", "Outside", "Anchors" } do
	G[n] = kit.group(n, root)
end
local H, WALL, INNER = 3.2, hex("#F2EFE9"), 0.15
local FLOORC = hex("#CAC5BD")
local function rgb(s) return hex(s) end

-- The lobby and the corridors as shapes: rectangles { x1, z1, x2, z2 } and triangles
local LOBBY_RECTS = { { 1.2, -11.6, 8.2, -3.6 }, { 1.2, -3.6, 5.5, 1.1 }, { 5.5, -3.6, 10.1, 1.1 }, { -5.7, -7.4, 1.2, -5.4 }, { -1.06, -5.4, 1.2, -1.06 }, { -9.5, -9.4, -7.1, -3.4 }, { -7.1, -9.4, -5.7, -4.157 }, { 5.5, 1.1, 34.6, 2.9 }, { 8.2, -7.4, 20.4, -5.4 } }
local LOBBY_TRIS = { { { -10.83, -9.4 }, { -9.5, -9.4 }, { -9.5, -3.4 } }, { { -5.7, -5.4 }, { -3.4, -5.4 }, { -5.7, -4.157 } }, { { -7.1, -4.157 }, { -5.7, -4.157 }, { -7.1, -3.4 } }, { { -3.4, -5.4 }, { -1.06, -5.4 }, { -1.06, -1.06 } }, { { -1.06, -1.06 }, { 1.2, -1.06 }, { 1.2, 1.2 } }, { { 1.2, 1.1 }, { 5.5, 1.1 }, { 5.5, 2.7 } } }
-- Front part of the house (x < 5.65) up to the glass line: foundation and ceiling end here
local FRONT_RECTS = { { -9.55, -14.15, -7.1, -3.25 }, { -7.1, -14.15, 1.1, -5.3 }, { -1.15, -5.3, 1.1, -0.96 }, { 1.1, -14.15, 5.65, 1.24 } }
local FRONT_TRIS = { { { -12.0, -14.15 }, { -9.55, -14.15 }, { -9.55, -3.25 } }, { { -7.1, -5.3 }, { -3.4, -5.3 }, { -7.1, -3.25 } }, { { -3.4, -5.3 }, { -1.15, -5.3 }, { -1.15, -0.96 } }, { { -1.15, -0.96 }, { 1.1, -0.96 }, { 1.1, 1.24 } }, { { 1.1, 1.24 }, { 5.65, 1.24 }, { 5.65, 2.95 } } }
local function inLobby(x, z)
	for _, r in LOBBY_RECTS do if x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] then return true end end
	for _, t in LOBBY_TRIS do
		local pos, neg = false, false
		for i = 1, 3 do
			local a, b = t[i], t[i % 3 + 1]
			local d = (b[1] - a[1]) * (z - a[2]) - (b[2] - a[2]) * (x - a[1])
			if d > 0 then pos = true elseif d < 0 then neg = true end
		end
		if not (pos and neg) then return true end
	end
	return false
end
-- Pieces of a straight line that lie inside the lobby. axis "x" or "z", c = the other coordinate, ok = extra test
local function clipLobby(axis, c, from, to, ok)
	local runs, start = {}, nil
	local n = math.ceil((to - from) / 0.1)
	for i = 0, n do
		local t = from + i * 0.1
		local x, z = if axis == "x" then t else c, if axis == "x" then c else t
		local inside = i < n and inLobby(x, z) and (ok == nil or ok(x, z))
		if inside and not start then start = t elseif not inside and start then
			if t - start > 0.3 then table.insert(runs, { start, t }) end
			start = nil
		end
	end
	return runs
end

------------------------------------------------------------------ floors
-- Flat triangle made of wedge parts. pts in meters (x, z), top = y of the upper side
local function rightTri(parent, c, a, b, top, thick, color, o)
	local ax, az, bx, bz = a[1] - c[1], a[2] - c[2], b[1] - c[1], b[2] - c[2]
	local la, lb = math.sqrt(ax * ax + az * az), math.sqrt(bx * bx + bz * bz)
	if la < 0.02 or lb < 0.02 then return end
	local Y, Z = Vector3.new(ax / la, 0, az / la), Vector3.new(-bx / lb, 0, -bz / lb)
	local mid = kit.v((a[1] + b[1]) / 2, top - thick / 2, (a[2] + b[2]) / 2)
	local p = kit.part({ class = "WedgePart", name = "FloorTri", size = { thick, la, lb }, cf = CFrame.fromMatrix(mid, Y:Cross(Z), Y, Z),
		color = color, material = o and o.material, parent = parent, shadow = o and o.shadow or false })
	return p
end
local function tri(parent, a, b, c, top, thick, color, o)
	local function d2(p, q) return (p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 end
	-- c opposite of the longest side
	if d2(b, c) >= d2(a, b) and d2(b, c) >= d2(a, c) then a, c = c, a elseif d2(a, c) >= d2(a, b) and d2(a, c) >= d2(b, c) then b, c = c, b end
	local k = ((c[1] - a[1]) * (b[1] - a[1]) + (c[2] - a[2]) * (b[2] - a[2])) / d2(a, b)
	local f = { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k }
	rightTri(parent, f, a, c, top, thick, color, o)
	rightTri(parent, f, b, c, top, thick, color, o)
end
local function slab(parent, x1, z1, x2, z2, top, thick, color, material, name)
	return kit.part({ name = name or "Floor", size = { x2 - x1, thick, z2 - z1 }, cf = cf((x1 + x2) / 2, top - thick / 2, (z1 + z2) / 2), color = color,
		material = material, parent = parent, shadow = false })
end
do
	local f = G.Floor
	-- everything stands on one closed slab, so there is no gap to fall through
	-- the foundation ends just outside the walls; the forecourt belongs to the outside
	for _, r in FRONT_RECTS do slab(f, r[1], r[2], r[3], r[4], -0.08, 0.5, hex("#9A9DA1"), "Concrete", "Foundation") end
	for _, t in FRONT_TRIS do tri(f, t[1], t[2], t[3], -0.08, 0.5, hex("#9A9DA1"), { material = "Concrete" }) end
	slab(f, 5.8, -13.45, 50.45, 9.3, -0.08, 0.5, hex("#9A9DA1"), "Concrete", "Foundation")
	local function lob(x1, z1, x2, z2) slab(f, x1, z1, x2, z2, 0, 0.1, FLOORC, "Marble") end
	local function lt(a, b, c) tri(f, a, b, c, 0, 0.1, FLOORC, { material = "Marble" }) end
	lob(1.2, -11.6, 8.2, -3.6) lob(1.2, -3.6, 5.5, 1.1) lob(5.5, -3.6, 10.1, 1.1)
	lob(-5.7, -7.4, 1.2, -5.4) lob(-1.06, -5.4, 1.2, -1.06)
	lob(-9.5, -9.4, -7.1, -3.4) lob(-7.1, -9.4, -5.7, -4.157)
	lt({ -10.83, -9.4 }, { -9.5, -9.4 }, { -9.5, -3.4 }) lt({ -5.7, -5.4 }, { -3.4, -5.4 }, { -5.7, -4.157 })
	lt({ -7.1, -4.157 }, { -5.7, -4.157 }, { -7.1, -3.4 }) lt({ -3.4, -5.4 }, { -1.06, -5.4 }, { -1.06, -1.06 })
	lt({ -1.06, -1.06 }, { 1.2, -1.06 }, { 1.2, 1.2 }) lt({ 1.2, 1.1 }, { 5.5, 1.1 }, { 5.5, 2.7 })
	lob(5.5, 1.1, 34.6, 2.9) lob(8.2, -7.4, 20.4, -5.4)
	slab(f, -5.7, -13.9, 1.2, -7.4, 0, 0.1, hex("#59616C"), "Fabric")
	slab(f, -10.9, -13.9, -5.7, -9.4, 0, 0.1, hex("#B9C4C9"))
	slab(f, 10.1, -13, 20.4, -7.4, 0, 0.1, hex("#59616C"), "Fabric")
	slab(f, 20.4, -9.1, 30.4, 1.1, 0, 0.1, hex("#59616C"), "Fabric")
	slab(f, 10.1, -5.4, 13, 1.1, 0, 0.1, hex("#DDD5C8"), "CeramicTiles")
	slab(f, 13, -5.4, 15.9, 1.1, 0, 0.1, hex("#DDE3E6"), "CeramicTiles")
	slab(f, 5.5, 2.9, 10.15, 8.9, 0, 0.1, hex("#8E6A4B"), "WoodPlanks")
	slab(f, 10.15, 2.9, 22.3, 8.9, 0, 0.1, hex("#A9ADB3"))
	slab(f, 22.3, 2.9, 34.5, 8.9, 0, 0.1, hex("#565D68"), "Fabric")
	slab(f, 34.5, -8, 50, 8.9, 0, 0.1, hex("#A7ABAF"), "Concrete")
	-- lobby and corridor: large stone tiles, 1.2 m, with thin joints
	do
		local cell, tones = 1.2, { hex("#D2CEC6"), hex("#C2BEB6"), hex("#CFC9BF") }
		for ix = -10, 28 do for iz = -10, 2 do
			local x, z, k = ix * cell, iz * cell, (ix * 5 + iz * 11 + ix * iz) % 7
			if k < 3 and inLobby(x + 0.02, z + 0.02) and inLobby(x + cell - 0.02, z + 0.02) and inLobby(x + 0.02, z + cell - 0.02) and inLobby(x + cell - 0.02, z + cell - 0.02) and inLobby(x + cell / 2, z + cell / 2) then
				B(f, cf(x + cell / 2, 0.0005, z + cell / 2), { cell, 0.004, cell }, { 0, 0, 0 }, tones[k + 1], { collide = false, shadow = false, name = "Tile", material = "Marble" })
			end
		end end
		for ix = -9, 28 do for _, r in clipLobby("z", ix * cell, -11.6, 2.9) do B(f, O, { 0.012, 0.005, r[2] - r[1] }, { ix * cell, 0.0015, (r[1] + r[2]) / 2 }, hex("#8F8B84"), { collide = false, shadow = false, name = "Joint" }) end end
		for iz = -9, 2 do for _, r in clipLobby("x", iz * cell, -10.8, 34.6) do B(f, O, { r[2] - r[1], 0.005, 0.012 }, { (r[1] + r[2]) / 2, 0.0015, iz * cell }, hex("#8F8B84"), { collide = false, shadow = false, name = "Joint" }) end end
	end
	-- carpet planks: three tones over the base
	local function carpet(x1, z1, x2, z2, seed, cols)
		local nx, nz = math.floor((x2 - x1) / 1), math.floor((z2 - z1) / 0.5)
		local w, d = (x2 - x1) / nx, (z2 - z1) / nz
		for ix = 0, nx - 1 do for iz = 0, nz - 1 do
			local k = (ix * 7 + iz * 5 + ix * iz * 3 + seed) % 9
			if k < 4 then B(f, O, { w, 0.004, d }, { x1 + (ix + 0.5) * w, 0.0005, z1 + (iz + 0.5) * d }, cols[k % 3 + 1], { collide = false, shadow = false, material = "Fabric", name = "CarpetTile" }) end
		end end
	end
	carpet(22.6, 3, 34.4, 8.75, 1, { hex("#666E78"), hex("#4E555F"), hex("#6E6764") })
	carpet(-5.6, -13.85, 1.1, -7.5, 4, { hex("#5F7480"), hex("#4B5964"), hex("#748791") })
	-- "follow the red line": entrance to Com-Sol
	local function line(x1, z1, x2, z2)
		local dx, dz = x2 - x1, z2 - z1
		B(f, cf((x1 + x2) / 2, 0.004, (z1 + z2) / 2, math.deg(math.atan2(-dz, dx))), { math.sqrt(dx * dx + dz * dz) + 0.08, 0.01, 0.08 }, { 0, 0, 0 }, K.red, { collide = false, shadow = false, name = "RedLine" })
	end
	line(2.1, -2.1, 4.75, 0.55) line(4.75, 0.55, 6.2, 2.0) line(6.2, 2.0, 24, 2.0) line(24, 2.0, 24, 2.75)
	line(2.1, -2.1, -0.4, -4.6)
end

------------------------------------------------------------------ doors
-- fr: frame CFrame in the middle of the opening on the floor, local X along the wall. o: w, id, glass, locked, hinge(-1/1), open (degrees), access
-- Handles, glass and kick plates are children of the Leaf, so they move with it.
local HW = { collide = false, shadow = false, material = "Metal" }
local function leaf(m, fr, x, w, o)
	local hinge = o.hinge or -1
	local h = 2.2
	local wood = o.color == nil and not o.glass
	local p = B(m, fr, { w, h - 0.02, o.glass and 0.024 or 0.05 }, { x, h / 2, 0 }, o.glass and K.glass or (o.color or hex("#CFA97A")),
		{ name = "Leaf", material = o.glass and "Glass" or (wood and "Wood" or "SmoothPlastic"), t = o.glass and 0.7 or 0, collide = true, shadow = false }) -- the client opens it
	p.PivotOffset = CFrame.new(hinge * w / 2 * kit.S, 0, 0)
	m.PrimaryPart = p
	local hx = x - hinge * (w / 2 - (o.glass and 0.13 or 0.075))
	if o.glass then
		local fc = { collide = false, shadow = false }
		for _, s in { -1, 1 } do B(p, fr, { 0.05, h - 0.02, 0.05 }, { x + s * (w / 2 - 0.025), h / 2, 0 }, K.dark, fc) end
		B(p, fr, { w - 0.1, 0.12, 0.05 }, { x, 0.08, 0 }, K.dark, fc) B(p, fr, { w - 0.1, 0.06, 0.05 }, { x, h - 0.04, 0 }, K.dark, fc)
		for i = 0, 3 do B(p, fr, { w - 0.1, 0.045 - i * 0.004, 0.03 }, { x, 1.02 + i * 0.075, 0 }, K.white, { collide = false, shadow = false, t = 0.3 + i * 0.09, name = "Frost" }) end
		B(p, fr, { w - 0.1, 0.022, 0.032 }, { x, 0.965, 0 }, K.red, fc)
		for _, s in { -1, 1 } do
			Cyl(p, fr, 0.03, 0.9, { hx, 1.1, s * 0.075 }, C.steel, HW)
			for _, y in { 0.75, 1.45 } do B(p, fr, { 0.022, 0.022, 0.06 }, { hx, y, s * 0.04 }, C.steel, HW) end
		end
	else
		for _, s in { -1, 1 } do
			local z = s * 0.03
			B(p, fr, { 0.04, 0.2, 0.008 }, { hx, 1.03, z }, C.steel, HW)
			B(p, fr, { 0.05, 0.02, 0.02 }, { hx, 1.06, s * 0.055 }, C.steel, { collide = false, shadow = false, material = "Metal", ry = 90, shape = "Cylinder" })
			B(p, fr, { 0.14, 0.022, 0.018 }, { hx + hinge * 0.055, 1.06, s * 0.08 }, C.steel, { collide = false, shadow = false, material = "Metal", shape = "Cylinder" })
			B(p, fr, { 0.014, 0.022, 0.006 }, { hx, 0.985, s * 0.035 }, K.dark, HW)
			B(p, fr, { w - 0.04, 0.16, 0.006 }, { x, 0.11, s * 0.027 }, C.steel, HW) -- kick plate
			if o.locked ~= true then
				B(p, fr, { 0.2, 1.24, 0.008 }, { x - hinge * (w / 2 - 0.27), 1.42, s * 0.026 }, hex("#3B3E42"), { collide = false, shadow = false })
				B(p, fr, { 0.16, 1.2, 0.01 }, { x - hinge * (w / 2 - 0.27), 1.42, s * 0.027 }, hex("#CFE6EE"), { collide = false, shadow = false, material = "Glass", t = 0.1 })
			end
		end
	end
	return p
end
local function doorFrame(m, fr, w, color, hinge, depth)
	local d = (depth or INNER) + 0.03
	for _, s in { -1, 1 } do
		B(m, fr, { 0.06, 2.26, d }, { s * (w / 2 + 0.03), 1.13, 0 }, color, { shadow = false })
		for _, q in { -1, 1 } do B(m, fr, { 0.11, 2.33, 0.016 }, { s * (w / 2 + 0.055), 1.165, q * (d / 2 + 0.004) }, color, { shadow = false, collide = false }) end -- architrave
	end
	B(m, fr, { w, 0.06, d }, { 0, 2.23, 0 }, color, { shadow = false, collide = false })
	for _, q in { -1, 1 } do B(m, fr, { w + 0.22, 0.11, 0.016 }, { 0, 2.275, q * (d / 2 + 0.005) }, color, { shadow = false, collide = false }) end
	if hinge then for _, y in { 0.3, 1.1, 1.9 } do Cyl(m, fr, 0.022, 0.11, { hinge * (w / 2 - 0.004), y, 0.04 }, C.steel, HW) end end
end
-- Chip reader: small black box, light on top part. at = CFrame on the wall, faces local +Z
local function reader(m, at)
	local r = B(m, at, { 0.085, 0.14, 0.03 }, { 0, 0, 0.015 }, hex("#1D2025"), { name = "Reader", collide = false, shadow = false })
	F.draw(r, "Back", { { 0.2, 0.36, 0.6, 0.38, bg = hex("#30363E"), corner = 0.5 }, { 0.36, 0.45, 0.28, 0.18, bg = hex("#8A9099"), corner = 0.5 } })
	B(m, at, { 0.05, 0.014, 0.006 }, { 0, 0.047, 0.032 }, hex("#59616C"), { name = "ReaderLight", material = "Neon", collide = false, shadow = false })
end
local function door(fr, o)
	local m = kit.group((o.locked and "Locked_" or "Door_") .. o.id, G.Doors)
	doorFrame(m, fr, o.w, o.frame or hex("#3B3E42"), not o.glass and (o.hinge or -1) or nil)
	local p = leaf(m, fr, 0, o.w - 0.02, o)
	if o.locked then
		p:AddTag("LockedDoor") p:SetAttribute("Room", o.id)
	else
		m:AddTag("Door") m:SetAttribute("Id", o.id) m:SetAttribute("OpenAngle", o.open or 90)
	end
	m:SetAttribute("Access", o.access or (o.locked and "Department" or "Inside"))
	local s = o.side or 1
	reader(m, fr * cf(-(o.hinge or -1) * (o.w / 2 + 0.2), 1.12, s * (INNER / 2 + 0.008), s == 1 and 0 or 180))
	return m
end

------------------------------------------------------------------ walls
-- Wall from (x1,z1) to (x2,z2). ops: { at = world x (or z for walls along z), w, kind = "door" | "gap" | "window", ... }
-- side +1 = local +Z side: for walls drawn to +x that is world +z, for walls drawn to +z it is world -x.
local function wallFrame(x1, z1, x2, z2)
	local dx, dz = x2 - x1, z2 - z1
	return cf(x1, 0, z1, math.deg(math.atan2(-dz, dx))), math.sqrt(dx * dx + dz * dz), dx, dz
end
local function wall(x1, z1, x2, z2, o)
	o = o or {}
	local fr, len, dx, dz = wallFrame(x1, z1, x2, z2)
	local t, g, col = o.t or INNER, G.Walls, o.color or WALL
	local ops = o.ops or {}
	for _, op in ops do op.pos = if math.abs(dx) >= math.abs(dz) then (op.at - x1) / dx * len else (op.at - z1) / dz * len end
	table.sort(ops, function(a, b) return a.pos < b.pos end)
	local function piece(a, b, y1, y2)
		if b - a < 0.01 then return end
		B(g, fr, { b - a, y2 - y1, t }, { (a + b) / 2, (y1 + y2) / 2, 0 }, col, { name = "Wall", shadow = true })
		if y1 == 0 then B(g, fr, { b - a - 0.02, 0.09, t + 0.03 }, { (a + b) / 2, 0.045, 0 }, hex("#4B5159"), { name = "Skirting", collide = false }) end
	end
	local ext = t / 2 - 0.012
	local at = -ext
	for _, op in ops do
		local w = op.kind == "door" and op.w + 0.12 or op.w
		local a, b = op.pos - w / 2, op.pos + w / 2
		piece(at, a, 0, H)
		local mid = fr * cf(op.pos, 0, 0)
		if op.kind == "door" then
			piece(a - 0.02, b + 0.02, 2.26, H)
			door(mid, op)
			if op.sign then
				local s = op.side or 1
				local plate = mid * cf((op.signLeft and -1 or 1) * s * (op.w / 2 + 0.36), 1.55, s * (t / 2 + 0.015), s == 1 and 0 or 180)
				F.sign(plate, G.Doors, { w = 0.42, h = 0.2, text = op.sign, bg = K.white, name = "DoorSign", depth = 0.02 })
				B(G.Doors, plate, { 0.42, 0.025, 0.022 }, { 0, -0.115, 0 }, K.red, { collide = false })
			end
		elseif op.kind == "window" then
			local s, top = op.sill or 0.9, op.top or 2.6
			piece(a, b, 0, s) piece(a, b, top, H)
			B(g, mid, { w, top - s, 0.03 }, { 0, (s + top) / 2, 0 }, K.glass, { name = "Glass", material = "Glass", t = 0.65, shadow = false })
			if not o.inn then
				for i = 0, 4 do B(g, mid, { w, 0.05 - i * 0.004, 0.036 }, { 0, s + 0.12 + i * 0.085, 0 }, K.white, { t = 0.25 + i * 0.09, collide = false, shadow = false, name = "Frost" }) end
				B(g, mid, { w, 0.025, 0.04 }, { 0, s + 0.6, 0 }, K.red, { collide = false, shadow = false })
			end
			for _, y in { s, top } do B(g, mid, { w, 0.06, t + 0.06 }, { 0, y, 0 }, K.dark, { shadow = false }) end
			local n = math.max(1, math.floor(w / 1.4 + 0.5))
			if o.inn then -- outer wall: stone sill inside, blinds half way down
				B(g, mid, { w + 0.12, 0.035, 0.2 }, { 0, s + 0.02, o.inn * (t / 2 + 0.06) }, hex("#E9E5DC"), { shadow = false, collide = false, material = "Marble", name = "Sill" })
				B(g, mid, { w - 0.04, 0.07, 0.07 }, { 0, top - 0.06, o.inn * (t / 2 + 0.02) }, C.steel, { shadow = false, collide = false, material = "Metal" })
				local down = op.blind or 6
				for i = 1, down do B(g, mid, { w - 0.06, 0.004, 0.05 }, { 0, top - 0.09 - i * 0.055, o.inn * (t / 2 + 0.02) }, hex("#D9DBDD"), { rx = o.inn * 22, shadow = true, collide = false, name = "Blind" }) end
				for _, q in { -0.4, 0, 0.4 } do B(g, mid, { 0.006, down * 0.055 + 0.05, 0.006 }, { q * w, top - 0.09 - down * 0.0275, o.inn * (t / 2 + 0.046) }, hex("#B9BEC6"), { shadow = false, collide = false }) end
			end
			for i = 0, n do B(g, mid, { 0.05, top - s, t * 0.6 }, { -w / 2 + 0.025 + i * (w - 0.05) / n, (s + top) / 2, 0 }, K.dark, { shadow = false }) end
		else
			piece(a, b, op.top or 2.5, H)
		end
		at = b
	end
	piece(at, len + ext, 0, H)
end
-- Glass front with dark posts, a rail at the bottom and the top and a red dash line
local function glass(x1, z1, x2, z2, o)
	o = o or {}
	local fr, len = wallFrame(x1, z1, x2, z2)
	local g = o.parent or G.Walls
	B(g, fr, { len, H - 0.2, 0.04 }, { len / 2, H / 2, 0 }, K.glass, { name = "Glass", material = "Glass", t = 0.72, shadow = false })
	B(g, fr, { len, 0.1, 0.14 }, { len / 2, 0.05, 0 }, K.dark, { shadow = false })
	B(g, fr, { len, 0.14, 0.14 }, { len / 2, H - 0.07, 0 }, K.dark, { shadow = false })
	for i = 0, 3 do B(g, fr, { len, 0.045 - i * 0.004, 0.046 }, { len / 2, 1.02 + i * 0.075, 0 }, K.white, { collide = false, t = 0.3 + i * 0.1, shadow = false, name = "Frost" }) end
	B(g, fr, { len, 0.022, 0.05 }, { len / 2, 0.965, 0 }, K.red, { collide = false, shadow = false })
	B(g, fr, { len, 0.05, 0.09 }, { len / 2, 2.5, 0 }, K.dark, { shadow = false, collide = false })
	local n = math.max(1, math.floor(len / 1.15 + 0.5))
	for i = 0, n do B(g, fr, { 0.055, H - 0.1, 0.16 }, { i * len / n, H / 2, 0 }, K.dark, { shadow = true }) end
	B(g, fr, { len, 0.012, 0.26 }, { len / 2, 0.008, -0.2 }, hex("#33383F"), { collide = false, shadow = false, name = "FloorGrille" })
end

local OUT = 0.3
-- outer shell
wall(-11.8, -14, 1.2, -14, { t = OUT, inn = 1, ops = { { at = -2.2, w = 4.2, kind = "window" }, { at = -7.2, w = 1.6, kind = "window", sill = 1.6 } } })
wall(1.2, -11.6, 10.1, -11.6, { t = OUT, inn = 1, ops = { { at = 4.7, w = 5.6, kind = "window", sill = 0.45, top = 2.75, blind = 3 } } })
wall(10.1, -13, 20.4, -13, { t = OUT, inn = 1, ops = { { at = 15.2, w = 7, kind = "window" } } })
wall(20.4, -9.1, 30.4, -9.1, { t = OUT, inn = 1, ops = { { at = 25.4, w = 7, kind = "window" } } })
wall(20.4, -13, 20.4, -9.1, { t = OUT })
wall(30.4, -9.1, 30.4, -8, { t = OUT })
wall(30.4, -8, 50, -8, { t = OUT, ops = { { at = 42, w = 4.6, kind = "gap", top = 2.95 } } })
wall(50, -8, 50, 8.9, { t = OUT, inn = 1, ops = { { at = 0, w = 5.6, kind = "window", sill = 1.9, top = 2.8, blind = 1 } } })
wall(5.5, 8.9, 50, 8.9, { t = OUT, inn = -1, ops = { { at = 13, w = 2.8, kind = "window", sill = 1.7 }, { at = 19, w = 1.4, kind = "window" }, { at = 25.6, w = 4.2, kind = "window" }, { at = 31, w = 3.4, kind = "window" } } })
wall(5.5, 2.75, 5.5, 8.9, { t = OUT, inn = -1, ops = { { at = 5.95, w = 4.6, kind = "window", sill = 0.3, top = 2.8, blind = 2 } } })
wall(-11.8, -14, -9.5, -3.4, { t = OUT, inn = -1, ops = { { at = -6.4, w = 3.2, kind = "window", sill = 0.5, top = 2.7, blind = 2 } } })
-- inner walls
wall(-8.6, -14, -8.6, -9.4) wall(-5.7, -14, -5.7, -7.4) wall(1.2, -14, 1.2, -7.4, { ops = { { at = -8.7, w = 1.2, kind = "door", id = "Schulung1", sign = T.s1, side = -1, hinge = 1, open = 90 } } })
wall(-10.83, -9.4, -5.7, -9.4, { ops = { { at = -7.15, w = 1.1, kind = "door", id = "Betriebsärztin", locked = true, sign = T.betr } } })
wall(-5.7, -7.4, 1.2, -7.4)
wall(8.2, -11.6, 8.2, -7.4, { color = K.red:Lerp(K.dark, 0.12) }) wall(8.2, -5.4, 8.2, -3.6) wall(10.1, -13, 10.1, -7.4)
wall(8.2, -7.4, 20.4, -7.4, { ops = { { at = 14.6, w = 1.2, kind = "door", id = "Schulung2", locked = true, sign = T.s2 } } })
wall(8.2, -5.4, 20.4, -5.4, { ops = { { at = 11.8, w = 1.2, kind = "door", id = "KitchenNorth", sign = T.kitchen, side = -1, signLeft = true, open = 90 } } })
wall(20.4, -9.1, 20.4, 1.1, { ops = { { at = -6.4, w = 1.2, kind = "door", id = "Schulung3", locked = true, sign = T.s3 } } })
wall(5.5, -3.6, 10.1, -3.6) wall(10.1, -5.4, 10.1, 1.1) wall(13, -5.4, 13, 1.1) wall(15.9, -5.4, 15.9, 1.1)
wall(7.8, -1.5, 10.1, -1.5) wall(7.8, -1.5, 7.8, 1.1)
wall(7.8, 1.1, 34.6, 1.1, { ops = {
	{ at = 11.8, w = 1.2, kind = "door", id = "KitchenSouth", sign = T.kitchen, open = 90 },
	{ at = 14.4, w = 1.1, kind = "door", id = "WC", locked = true, sign = T.wc } } })
wall(5.5, 2.9, 34.6, 2.9, { ops = {
	{ at = 6.3, w = 1, kind = "window", sill = 0.4, top = 2.6 },
	{ at = 7.7, w = 1.2, kind = "door", id = "Showroom", glass = true, sign = T.showroom, side = -1, open = -90 },
	{ at = 13, w = 1.2, kind = "door", id = "Garderobe", sign = T.garderobe, side = -1, open = -90 },
	{ at = 19, w = 1.1, kind = "door", id = "Stiegenhaus", locked = true, sign = T.stairs, side = -1 },
	{ at = 24, w = 1.2, kind = "door", id = "ComSol", glass = true, access = "Department", sign = T.comsol, side = -1, hinge = 1, open = 90 },
	{ at = 27.4, w = 3.6, kind = "window", sill = 0.9, top = 2.4 } } })
wall(10.15, 2.9, 10.15, 8.9) wall(15.95, 2.9, 15.95, 8.9) wall(22.3, 3.12, 22.3, 8.7, { t = 0.6 })
wall(30.4, -8, 30.4, 1.1)
wall(34.5, -8, 34.5, 8.9, { t = 0.2, ops = { { at = 2, w = 1.25, kind = "door", id = "Garage", color = hex("#8D949D"), sign = rooms.LoadingBay, side = 1, signLeft = true, hinge = -1, open = 90 } } })
-- invisible stop in the garage opening: outside the ground is 3 m lower
B(G.Walls, O, { 4.7, 3, 0.2 }, { 42, 1.5, -8 }, K.white, { t = 1, shadow = false, name = "GarageStop" })

-- curved glass front and vestibule (V: local X along the outer door, +Z = outside)
glass(-9.5, -3.4, -7.1, -3.4) glass(-7.1, -3.4, -3.4, -5.4) glass(-3.4, -5.4, -1.06, -1.06) glass(1.06, 1.06, 5.5, 2.75)
local V = cf(0, 0, 0, -45)
do
	local g = G.Walls
	for _, s in { -1, 1 } do
		local side = V * cf(s * 1.5, 0, -1.1, 90)
		B(g, side, { 2.2, H - 0.1, 0.04 }, { 0, H / 2, 0 }, K.glass, { material = "Glass", t = 0.72, name = "Glass" })
		B(g, side, { 2.2, 0.1, 0.12 }, { 0, 0.05, 0 }, K.dark) B(g, side, { 2.2, 0.14, 0.12 }, { 0, H - 0.07, 0 }, K.dark)
		for i = 0, 3 do B(g, side, { 2.2, 0.045 - i * 0.004, 0.046 }, { 0, 1.02 + i * 0.075, 0 }, K.white, { collide = false, t = 0.3 + i * 0.1, shadow = false, name = "Frost" }) end
		B(g, side, { 2.2, 0.022, 0.05 }, { 0, 0.965, 0 }, K.red, { collide = false, shadow = false })
	end
	for i, z in { 0, -2.2 } do
		local fr = V * cf(0, 0, z)
		for _, s in { -1, 1 } do
			B(g, fr, { 0.32, H - 0.1, 0.04 }, { s * 1.32, H / 2, 0 }, K.glass, { material = "Glass", t = 0.72 })
			B(g, fr, { 0.09, H, 0.14 }, { s * 1.5, H / 2, 0 }, K.dark) B(g, fr, { 0.06, 2.26, 0.12 }, { s * 1.14, 1.13, 0 }, K.dark)
			local m = kit.group("Door_" .. (i == 1 and "Entrance" or "Vestibule") .. (s == -1 and "L" or "R"), G.Doors)
			leaf(m, fr, s * 0.555, 1.1, { glass = true, hinge = s })
			m:SetAttribute("Access", i == 1 and "Entrance" or "Inside")
			reader(m, V * cf(s * 1.5, 1.12, z + 0.075))
			m:AddTag("Door") m:SetAttribute("Id", (i == 1 and "Entrance" or "Vestibule") .. (s == -1 and "L" or "R")) m:SetAttribute("OpenAngle", s == -1 and 90 or -90)
		end
		B(g, fr, { 3, 0.1, 0.14 }, { 0, 2.27, 0 }, K.dark, { collide = false }) B(g, fr, { 3, 0.14, 0.14 }, { 0, H - 0.07, 0 }, K.dark)
		B(g, fr, { 2.9, 0.78, 0.04 }, { 0, 2.7, 0 }, K.glass, { material = "Glass", t = 0.6 })
	end
	B(G.Walls, V, { 2.5, 0.7, 0.03 }, { 0, 2.72, 0.09 }, K.white, { collide = false, shadow = false, name = "EntranceSign" })
	logo.full(V * cf(0, 2.72, 0.115), 0.58, G.Walls)
	local mat = B(G.Lobby, V, { 2.5, 0.012, 1.9 }, { 0, 0.006, -1.1 }, hex("#3A3E45"), { material = "Fabric", collide = false, name = "Mat" })
	F.draw(mat, "Top", { { 0.2, 0.35, 0.6, 0.3, text = "Servus!", color = K.white } })
end

------------------------------------------------------------------ ceiling + lamps
local WARM, DAY = hex("#FFEBD0"), hex("#FFF4E6")
-- openings in the roof: skylight in the lobby, pergola in front of the curved glass
local SKY = { { 1.7, -3.3, 5.0, 0.2 }, { -5.4, -3.2, -3.4, 0.6 } } -- the second one is outside
do
	local c = G.Ceiling
	local col = hex("#F4F2EE")
	local function roof(x1, z1, x2, z2, parent)
		local xs, zs = { x1, x2 }, { z1, z2 }
		local holes = {}
		for _, h in SKY do if h[1] > x1 and h[3] < x2 and h[2] > z1 and h[4] < z2 then table.insert(holes, h) table.insert(xs, h[1]) table.insert(xs, h[3]) table.insert(zs, h[2]) table.insert(zs, h[4]) end end
		table.sort(xs) table.sort(zs)
		for j = 1, #zs - 1 do
			local from
			for i = 1, #xs - 1 do
				local mx, mz, open = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2, false
				for _, h in holes do if mx > h[1] and mx < h[3] and mz > h[2] and mz < h[4] then open = true end end
				if not open and not from then from = xs[i] end
				if from and (open or i == #xs - 1) and zs[j + 1] - zs[j] > 0.01 then
					slab(parent or c, from, zs[j], open and xs[i] or xs[i + 1], zs[j + 1], 3.4, 0.2, col, "Plaster", "CeilingSlab").CastShadow = true
				end
				if open then from = nil end
			end
		end
	end
	for _, r in FRONT_RECTS do roof(r[1], r[2], r[3], r[4]) end roof(5.65, -13.15, 20.55, 9.05) roof(20.55, -9.25, 30.55, 9.05) roof(30.55, -8.15, 50.15, 9.05)
	for _, t in FRONT_TRIS do tri(c, t[1], t[2], t[3], 3.4, 0.2, col, { shadow = true }) end
	-- canopy over the forecourt: belongs to the simple outside and goes away with it
	local canopy = kit.group("Canopy", G.Outside)
	roof(-7.1, -3.25, -3.4, 4.6, canopy) roof(-3.4, -0.96, -1.15, 4.6, canopy) roof(-1.15, 1.24, 1.1, 4.6, canopy) roof(1.1, 2.95, 5.65, 4.6, canopy)
	for _, t in { { { -7.1, -3.25 }, { -3.4, -3.25 }, { -3.4, -5.3 } }, { { -3.4, -5.3 }, { -3.4, -0.96 }, { -1.15, -0.96 } }, { { -1.15, -0.96 }, { -1.15, 1.24 }, { 1.1, 1.24 } }, { { 1.1, 1.24 }, { 5.65, 2.95 }, { 1.1, 2.95 } }, { { -9.55, -3.25 }, { -7.1, -3.25 }, { -7.1, 4.6 } }, { { -9.55, -3.25 }, { -7.1, 4.6 }, { -7.88, 4.6 } } } do
		tri(canopy, t[1], t[2], t[3], 3.4, 0.2, col, { shadow = true })
	end
	-- skylight: curb, dark beams, glass
	for i, h in SKY do
		local c = if i == 1 then c else canopy
		local w, d, x, z = h[3] - h[1], h[4] - h[2], (h[1] + h[3]) / 2, (h[2] + h[4]) / 2
		for _, s in { -1, 1 } do
			B(c, O, { 0.08, 0.5, d + 0.16 }, { x + s * (w / 2 + 0.03), 3.4, z }, K.white, { collide = false }) B(c, O, { w, 0.5, 0.08 }, { x, 3.4, z + s * (d / 2 + 0.03) }, K.white, { collide = false })
		end
		for k = 1, 2 do B(c, O, { 0.05, 0.12, d }, { h[1] + k * w / 3, 3.55, z }, K.dark, { collide = false, shadow = true }) end
		B(c, O, { w, 0.12, 0.05 }, { x, 3.55, z }, K.dark, { collide = false, shadow = true })
		if i == 1 then B(c, O, { w, 0.03, d }, { x, 3.63, z }, K.glass, { material = "Glass", t = 0.85, collide = false, shadow = false, name = "SkylightGlass" }) end
	end
	-- Lamp: bright panel in a dark frame, light leaves only the lower face. r = range in meters, y = height of the lamp
	local function lamp(x, z, len, ry, r, br, color, o)
		o = o or {}
		local y, w = o.y or (H - 0.02), o.w or 0.1
		local at = cf(x, y, z, ry or 0)
		local p = B(c, at, { len, 0.03, w }, { 0, 0, 0 }, color or DAY, { material = "Neon", collide = false, shadow = false, name = "Lamp" })
		B(c, at, { len + 0.05, 0.05, w + 0.05 }, { 0, 0.018, 0 }, o.frame or hex("#2B3037"), { collide = false, shadow = false })
		if o.y then for _, s in { -1, 1 } do Cyl(c, at, 0.008, H - y, { s * (len / 2 - 0.2), (H - y) / 2, 0 }, K.dark, { collide = false, shadow = false }) end end
		if r then kit.beam(p, { range = r, brightness = br or 1, angle = o.angle or 160, color = color or DAY, shadows = o.shadows }) end
	end
	-- Soft light in the middle of a room: stands for the light that floor and walls throw back
	local function fill(x, y, z, r, br, color)
		local p = B(c, cf(x, y, z), { 0.05, 0.05, 0.05 }, { 0, 0, 0 }, K.white, { t = 1, collide = false, shadow = false, name = "Fill" })
		kit.light(p, { range = r * kit.S, brightness = br, color = color or hex("#FFF0DC") })
	end
	local function spot(x, z, tx, ty, tz, r, br, angle, shadows)
		local from = kit.v(x, 3.0, z)
		local at = CFrame.lookAt(from, kit.v(tx, ty, tz))
		kit.part({ name = "SpotHead", shape = "Cylinder", size = { 0.16, 0.09, 0.09 }, cf = at * CFrame.Angles(0, math.rad(90), 0), color = K.dark, collide = false, shadow = false, parent = c })
		local lens = kit.part({ name = "SpotLens", size = { 0.06, 0.06, 0.01 }, cf = at * CFrame.new(0, 0, -0.083 * kit.S), color = WARM, material = "Neon", collide = false, shadow = false, parent = c })
		Cyl(c, cf(x, 3.1, z), 0.02, 0.2, { 0, 0, 0 }, K.dark, { collide = false, shadow = false })
		if br then kit.beam(lens, { class = "SpotLight", face = "Front", angle = angle or 50, range = r, brightness = br, color = WARM, shadows = shadows }) end
	end
	-- lobby: acoustic fins; every fourth gap is a light line
	local function finZone(x, z)
		if z > 1.0 or x > 8.1 or (x > 5.4 and z > -3.7) then return false end
		for _, h in SKY do if x > h[1] - 0.12 and x < h[3] + 0.12 and z > h[2] - 0.15 and z < h[4] + 0.15 then return false end end
		return not (x - z > -0.3 and x - z < 3.4 and math.abs(x + z) < 2.4) -- keep the vestibule free
	end
	local felt = { hex("#C9BFAE"), hex("#B9AE9C"), hex("#D4CBBB") }
	for i = 0, 62 do
		local x = -10.4 + i * 0.3
		for _, r in clipLobby("z", x, -11.5, 1.1, finZone) do
			local a, b = r[1] + 0.05, r[2] - 0.05
			if b - a < 0.4 then continue end
			local mid = (a + b) / 2
			B(c, O, { 0.045, 0.24, b - a }, { x, 3.04, mid }, felt[i % 3 + 1], { material = "Plaster", collide = false, shadow = false, name = "Fin" })
			if i % 4 == 1 and b - a > 1 then B(c, O, { 0.05, 0.02, b - a - 0.3 }, { x + 0.15, 3.12, mid }, DAY, { material = "Neon", collide = false, shadow = false, name = "LightLine" }) end
		end
	end
	for _, p in { { -8.6, -6.6 }, { -6.2, -6.4 }, { -2.6, -6.2 }, { 0.6, -4.4 }, { 3.1, -5.2 }, { 3.0, -9.3 }, { 6.3, -9.3 }, { 6.6, -5.4 } } do
		local l = B(c, O, { 0.5, 0.02, 1.6 }, { p[1], 3.14, p[2] }, DAY, { t = 1, collide = false, shadow = false, name = "LobbyLight" })
		kit.beam(l, { range = 7.5, brightness = 0.95, angle = 165, color = DAY })
	end
	fill(-7.6, 1.7, -6.6, 6.5, 0.6) fill(-1.6, 1.9, -4.3, 7, 0.65) fill(3.9, 1.9, -3.8, 8, 0.65) fill(4.6, 1.7, -9.0, 7, 0.65)
	spot(-2.2, -5.2, -1.9, 2.1, -7.2, 5, 1.6, 60) spot(0.4, -5.2, 0.1, 2.1, -7.2, 5, 1.6, 60) spot(-4.45, -5.75, -4.45, 1.4, -7.1, 4, 1.8, 48)
	-- curved glass: narrow light line along the entrance side
	lamp(3.0, 0.72, 3.6, -21, 5, 0.7) lamp(6.6, -0.2, 1.8, 90, 5, 0.8)
	-- corridors: white metal panels, one light line runs through
	for x = 6.7, 34, 1.2 do B(c, O, { 0.012, 0.006, 1.7 }, { x, H - 0.002, 2 }, hex("#B9B6B0"), { collide = false, shadow = false }) end
	for x = 9.2, 20, 1.2 do B(c, O, { 0.012, 0.006, 1.85 }, { x, H - 0.002, -6.4 }, hex("#B9B6B0"), { collide = false, shadow = false }) end
	for _, z in { 1.24, 2.76 } do B(c, O, { z < 2 and 26.4 or 28.9, 0.03, 0.07 }, { z < 2 and 21.2 or 20, H - 0.014, z }, hex("#3B3E42"), { collide = false, shadow = false }) end
	for i = 0, 5 do lamp(8.0 + i * 4.75, 2, 4.7, 0, 6, 0.85, nil, { w = 0.07 }) end
	fill(12.5, 1.7, 2.0, 6.5, 0.42) fill(20, 1.7, 2.0, 6.5, 0.42) fill(29, 1.7, 2.0, 6.5, 0.42) fill(14, 1.7, -6.4, 7, 0.25)
	lamp(11.2, -6.4, 4, 0, 6, 0.8, nil, { w = 0.07 }) lamp(17, -6.4, 4, 0, 6, 0.8, nil, { w = 0.07 })
	-- kitchen: oak slats and warm pendants
	B(c, O, { 2.72, 0.02, 6.32 }, { 11.55, H - 0.012, -2.15 }, hex("#3A3029"), { collide = false, shadow = false })
	for i = 0, 17 do B(c, O, { 0.085, 0.07, 6.3 }, { 10.27 + i * 0.151, H - 0.055, -2.15 }, i % 2 == 0 and C.oak or hex("#CDA876"), { material = "Wood", collide = false, shadow = false }) end
	lamp(11.65, -3.9, 1.8, 90, 6, 0.8, WARM, { y = 3.07 }) lamp(11.65, -0.4, 1.8, 90, 6, 0.8, WARM, { y = 3.07 })
	F.pendant(cf(12.45, 2.12, -2.3), c, { d = 0.36, cable = 0.86, color = K.red, light = { 4, 1.1 } })
	fill(11.7, 1.7, -2.2, 6, 0.4, WARM)
	-- training room: grid ceiling with square panels
	for x = -5, 1, 1.2 do B(c, O, { 0.02, 0.008, 6.3 }, { x, H - 0.003, -10.7 }, hex("#BDBAB4"), { collide = false, shadow = false }) end
	for z = -13.2, -8, 1.2 do B(c, O, { 6.7, 0.008, 0.02 }, { -2.25, H - 0.003, z }, hex("#BDBAB4"), { collide = false, shadow = false }) end
	for _, p in { { -3.2, -12 }, { -0.8, -12 }, { -3.2, -9.6 }, { -0.8, -9.6 } } do lamp(p[1], p[2], 1.1, 0, p[1] < -2 and 7 or nil, 1, nil, { w = 1.1, frame = K.white }) end
	fill(-2.2, 1.8, -10.7, 7, 0.6)
	-- showroom: black ceiling, track lights on the desk
	B(c, O, { 4.35, 0.02, 5.7 }, { 7.82, H - 0.012, 5.9 }, hex("#1B1E23"), { collide = false, shadow = false })
	for _, x in { 6.6, 9.0 } do B(c, O, { 0.04, 0.03, 4.8 }, { x, 3.17, 5.8 }, hex("#3B3E42"), { collide = false, shadow = false }) end
	spot(6.6, 4.4, 7.3, 0.8, 6.4, 6, 2.2, 55, true) spot(9.0, 4.4, 8.3, 0.8, 6.4, 6, 2.2, 55) spot(6.6, 6.9, 7.2, 1.9, 8.75, 6, 1.6, 75) spot(9.0, 7.9, 8.2, 1, 6.5, 6, 1.4, 60) spot(9.0, 3.6, 9.55, 1.1, 4.4) spot(6.6, 6.0, 5.9, 0.6, 8.2)
	fill(7.8, 2.1, 4.1, 7, 0.75)
	-- wardrobe
	for x = 10.9, 15.5, 1.2 do B(c, O, { 0.012, 0.006, 5.7 }, { x, H - 0.002, 5.9 }, hex("#B9B6B0"), { collide = false, shadow = false }) end
	lamp(13, 4.6, 3.6, 0, 6, 0.9, nil, { w = 0.08 }) lamp(13, 7.2, 3.6, 0, 6, 0.9, nil, { w = 0.08 })
	-- Com-Sol: exposed concrete, white acoustic rafts, air duct, lamps over the desks
	B(c, O, { 11.75, 0.02, 5.72 }, { 28.5, H - 0.012, 5.88 }, hex("#C6C3BD"), { material = "Plaster", collide = false, shadow = false })
	for ix = 0, 3 do for _, z in { 4.05, 7.0 } do
		local x = 24.2 + ix * 2.85
		B(c, O, { 2.4, 0.05, 1.5 }, { x, 2.96, z }, hex("#F3F0EA"), { collide = false, shadow = false, material = "Plaster", name = "Raft" })
		for _, sx in { -1.05, 1.05 } do Cyl(c, O, 0.008, 0.22, { x + sx, 3.09, z }, K.dark, { collide = false, shadow = false }) end
		for k = -1, 1 do B(c, O, { 0.01, 0.052, 1.5 }, { x + k * 0.6, 2.959, z }, hex("#D6D2CA"), { collide = false, shadow = false }) end
	end end
	B(c, O, { 11.7, 0.26, 0.26 }, { 28.5, 3.03, 8.35 }, C.steel, { shape = "Cylinder", collide = false, shadow = false, material = "Metal" })
	for i = 0, 5 do B(c, O, { 0.04, 0.285, 0.285 }, { 23.4 + i * 2, 3.03, 8.35 }, hex("#9BA1A9"), { shape = "Cylinder", collide = false, shadow = false, material = "Metal" }) end
	for _, z in { 5.98, 6.86 } do lamp(27.1, z, 3.1, 0, 6, 1, nil, { y = 2.42, w = 0.07, shadows = z > 6.5 }) end
	lamp(24.2, 5.5, 2.6, 90, 6.5, 0.9, nil, { y = 2.72, w = 0.07 }) lamp(32.4, 5.9, 3.4, 90, 6.5, 1, nil, { y = 2.6, w = 0.07 }) lamp(29.9, 4.9, 1.2, 0, nil, nil, WARM, { y = 2.3, w = 0.07 })
	fill(24.6, 1.9, 4.6, 7.5, 0.75) fill(31.0, 1.9, 6.6, 7.5, 0.75)
	-- garage: steel beams, big air duct, bright work lamps
	for i = 0, 4 do
		local x = 36.2 + i * 3
		B(c, O, { 0.18, 0.03, 16.6 }, { x, 2.93, 0.45 }, hex("#59616C"), { collide = false }) B(c, O, { 0.05, 0.22, 16.6 }, { x, 3.05, 0.45 }, hex("#59616C"), { collide = false, shadow = false }) B(c, O, { 0.18, 0.03, 16.6 }, { x, 3.17, 0.45 }, hex("#59616C"), { collide = false, shadow = false })
	end
	B(c, O, { 15.2, 0.44, 0.44 }, { 42.2, 2.68, 7.6 }, C.steel, { shape = "Cylinder", collide = false, material = "Metal", shadow = true })
	for i = 0, 7 do B(c, O, { 0.05, 0.47, 0.47 }, { 35 + i * 2.05, 2.68, 7.6 }, hex("#9BA1A9"), { shape = "Cylinder", collide = false, shadow = false, material = "Metal" }) end
	for i = 0, 2 do B(c, O, { 0.5, 0.05, 0.3 }, { 37.5 + i * 4.6, 2.45, 7.6 }, hex("#3B3E42"), { collide = false, shadow = false }) end
	for i, p in { { 37.7, -4.6 }, { 37.7, 3.2 }, { 46.7, -4.6 }, { 46.7, 3.2 }, { 42.2, -0.6 }, { 42.2, 5.6 } } do lamp(p[1], p[2], 2.6, 90, 9, i == 5 and 0.9 or 1.45, hex("#F4F6FF"), { w = 0.22, y = 2.98 }) end
	fill(37.6, 1.6, 0, 10, 0.55, hex("#F1F2F6")) fill(46.8, 1.6, 0, 10, 0.55, hex("#F1F2F6"))
end

------------------------------------------------------------------ wall finishes
do
	local g = kit.group("Finishes", root)
	local flat = { collide = false, shadow = false }
	-- row of n panels on a dark backing. at = lower middle on the wall surface, faces +Z
	local function panels(at, w, y1, y2, n, color, material, holes)
		B(g, at, { w, y2 - y1, 0.006 }, { 0, (y1 + y2) / 2, 0.003 }, hex("#4B4A48"), flat)
		local pw = w / n
		for i = 0, n - 1 do
			local x = -w / 2 + (i + 0.5) * pw
			local cl = color:Lerp(i % 2 == 0 and K.white or K.dark, 0.05)
			B(g, at, { pw - 0.012, y2 - y1 - 0.01, 0.014 }, { x, (y1 + y2) / 2, 0.008 }, cl, { collide = false, shadow = false, material = material, name = "Panel" })
			if holes then for _, sx in { -1, 1 } do for _, hy in { 0.7, 2.5 } do B(g, at, { 0.004, 0.035, 0.035 }, { x + sx * (pw / 2 - 0.2), hy, 0.0145 }, hex("#6E6C69"), { shape = "Cylinder", ry = 90, collide = false, shadow = false }) end end end
		end
	end
	local function slats(at, w, y1, y2, step, depth)
		B(g, at, { w, y2 - y1, 0.01 }, { 0, (y1 + y2) / 2, 0.005 }, hex("#2A211B"), flat)
		local n = math.floor(w / step)
		for i = 0, n - 1 do B(g, at, { step * 0.56, y2 - y1, depth or 0.035 }, { -w / 2 + (i + 0.5) * w / n, (y1 + y2) / 2, (depth or 0.035) / 2 + 0.008 }, i % 3 == 0 and hex("#C79E70") or hex("#D2AC7D"), { material = "Wood", collide = false, shadow = false, name = "Slat" }) end
	end
	panels(cf(18.15, 0, 1.176), 4.4, 0.09, 3.19, 4, hex("#D2CFC9"), "Concrete", true)
	slats(cf(31.9, 0, 1.176), 4.4, 0.09, 3.19, 0.12)
	-- moss wall between the seats and the reception
	F.mossWall(cf(-5.777, 1.75, -8.4, -90), g, 1.6, 2.1)
	-- lounge: painted mountains behind the beach
	local mu = kit.group("Mural", g)
	local M = cf(1.279, 0, -10.75, 90) -- local X = -z
	B(mu, M, { 1.6, 1.95, 0.008 }, { 0, 1.75, 0.004 }, hex("#BFE0EC"), flat)
	for i, p in { { -0.42, 0.75, 0.95, "#9DBACB" }, { 0.3, 0.98, 1.2, "#7FA3B5" }, { -0.1, 0.9, 0.7, "#5D8794" }, { 0.45, 0.7, 0.5, "#3F6F5C" }, { -0.45, 0.7, 0.42, "#4D7F61" } } do
		for _, s in { -1, 1 } do
			kit.part({ class = "WedgePart", name = "Peak", size = { 0.004, p[3], p[2] / 2 }, cf = M * cf(p[1] + s * p[2] / 4, 0.78 + p[3] / 2, 0.007 + i * 0.003, s == 1 and -90 or 90), color = hex(p[4]):Lerp(K.dark, s == 1 and 0.08 or 0), collide = false, shadow = false, parent = mu })
		end
	end
	-- training room: acoustic panels
	for i = 0, 3 do B(g, O, { 0.05, 1.5, 0.8 }, { 1.09, 1.75, -13.3 + i * 0.95 }, ({ hex("#7F95A1"), hex("#B7C4CB"), K.red:Lerp(K.white, 0.25), hex("#5F7480") })[i + 1], { material = "Fabric", collide = false, shadow = false }) end
	-- kitchen: green half wall with an oak cap
	B(g, O, { 0.012, 1.08, 6.2 }, { 12.918, 0.63, -2.15 }, hex("#4E6B5C"), flat) B(g, O, { 0.05, 0.03, 6.2 }, { 12.9, 1.18, -2.15 }, C.oak, { material = "Wood", collide = false, shadow = false })
	-- garage: protective paint and bumper rails
	for _, w in { { 34.606, 0.3, 90, 7.2, -3.9 }, { 34.606, 0.3, 90, 5.7, 5.8 } } do B(g, cf(w[1], 0.62, w[5], 90), { w[4], 1.05, 0.01 }, { 0, 0, 0 }, hex("#8C939C"), flat) B(g, cf(w[1], 1.17, w[5], 90), { w[4], 0.05, 0.014 }, { 0, 0, 0 }, K.red, flat) end
	B(g, O, { 0.01, 1.05, 16.5 }, { 49.845, 0.62, 0.4 }, hex("#8C939C"), flat) B(g, O, { 0.014, 0.05, 16.5 }, { 49.843, 1.17, 0.4 }, K.red, flat)
	B(g, O, { 15.2, 1.05, 0.01 }, { 42.2, 0.62, 8.745 }, hex("#8C939C"), flat) B(g, O, { 15.2, 0.05, 0.014 }, { 42.2, 1.17, 8.743 }, K.red, flat)
	for _, w in { { 34.6, 39.55 }, { 44.45, 49.85 } } do B(g, O, { w[2] - w[1], 1.05, 0.01 }, { (w[1] + w[2]) / 2, 0.62, -7.845 }, hex("#8C939C"), flat) B(g, O, { w[2] - w[1], 0.05, 0.014 }, { (w[1] + w[2]) / 2, 1.17, -7.843 }, K.red, flat) end
	-- safety things
	F.extinguisher(cf(22.45, 0, 2.825, 180), g) F.extinguisher(cf(34.6, 0, 3.15, 90), g) F.extinguisher(cf(12.92, 0, -0.75, -90), g) F.extinguisher(cf(8.6, 0, -5.48, 180), g)
	F.recycling(cf(33.6, 0, 1.42), g) F.recycling(cf(10.85, 0, -7.1), g)
	-- green exit signs
	for _, e in { { 33.9, 2.7, 2, -90 }, { 4.9, 2.72, 0.35, 180 + 20 }, { 14.0, 2.85, -5.5, 180 } } do
		local s = B(g, cf(e[1], e[2], e[3], e[4]), { 0.42, 0.2, 0.03 }, { 0, 0, 0 }, hex("#1E9E5A"), flat)
		for _, face in { "Back", "Front" } do F.draw(s, face, { { 0, 0, 1, 1, bg = hex("#1E9E5A") }, { 0.08, 0.3, 0.3, 0.4, text = "<", color = K.white }, { 0.45, 0.15, 0.4, 0.7, bg = K.white }, { 0.52, 0.28, 0.1, 0.57, bg = hex("#1E9E5A") } }, true) end
	end
end

------------------------------------------------------------------ lobby
do
	local g = G.Lobby
	-- wooden slat wall with the big sign
	B(g, O, { 4.5, 2.95, 0.04 }, { -0.95, 1.6, -7.3 }, hex("#2A211B"), { collide = false })
	for i = 0, 39 do B(g, O, { 0.062, 2.95, 0.05 }, { -3.14 + i * 0.1125, 1.6, -7.255 }, ({ hex("#CDA474"), hex("#C2976A"), hex("#D4AE80") })[i * 5 % 3 + 1], { collide = false, material = "Wood", shadow = true }) end
	B(g, O, { 4.1, 1.36, 0.06 }, { -0.95, 2.2, -7.2 }, K.white, { collide = false, shadow = false, name = "LobbySign" })
	logo.full(cf(-0.95, 2.2, -7.155), 1.08, g, { depth = 0.04 })
	B(g, O, { 4.1, 0.03, 0.05 }, { -0.95, 1.5, -7.19 }, hex("#FFE9C4"), { material = "Neon", collide = false })
	-- front desk: lower staff side, high guest side, round left end
	local d = kit.group("FrontDesk", g)
	local D = cf(-0.4, 0, -5.8)
	local stone = { material = "Marble", shadow = true }
	B(d, D, { 2.6, 1.04, 0.12 }, { 0.2, 0.53, 0.32 }, hex("#2A211B")) B(d, D, { 2.68, 0.045, 0.42 }, { 0.24, 1.085, 0.26 }, hex("#F4F1EA"), stone)
	for i = 0, 35 do B(d, D, { 0.044, 0.72, 0.03 }, { -1.06 + i * 0.0722, 0.48, 0.393 }, i % 3 == 0 and hex("#C79E70") or hex("#D2AC7D"), { material = "Wood", collide = false, shadow = false }) end
	B(d, D, { 2.6, 0.16, 0.02 }, { 0.2, 0.975, 0.39 }, hex("#F4F1EA"), { collide = false, shadow = false })
	B(d, D, { 2.58, 0.022, 0.03 }, { 0.21, 0.87, 0.39 }, K.red, { material = "Neon", collide = false })
	B(d, D, { 2.6, 0.1, 0.12 }, { 0.2, 0.05, 0.3 }, K.dark, { collide = false })
	B(d, D, { 2.5, 0.04, 0.62 }, { 0.2, 0.74, -0.02 }, C.oak, { material = "Wood", shadow = true })
	B(d, D, { 0.07, 1.04, 0.8 }, { 1.54, 0.53, 0.05 }, hex("#F4F1EA"))
	Cyl(d, D, 0.82, 1.04, { -1.12, 0.53, 0 }, hex("#2A211B")) Cyl(d, D, 0.94, 0.045, { -1.12, 1.085, 0 }, hex("#F4F1EA"), stone) Cyl(d, D, 0.85, 0.16, { -1.12, 0.975, 0 }, hex("#F4F1EA"), { collide = false })
	for i = 0, 27 do B(d, D * cf(-1.12, 0, 0, -178 + i * 6.6), { 0.044, 0.72, 0.03 }, { 0, 0.48, 0.413 }, i % 3 == 0 and hex("#C79E70") or hex("#D2AC7D"), { material = "Wood", collide = false, shadow = false }) end
	Cyl(d, D, 0.85, 0.022, { -1.12, 0.87, 0 }, K.red, { material = "Neon", collide = false }) Cyl(d, D, 0.8, 0.1, { -1.12, 0.05, 0 }, K.dark, { collide = false })
	-- staff side: drawers, phone, printer, paper, things guests leave
	local dr = B(d, D, { 0.42, 0.56, 0.5 }, { 1.2, 0.36, -0.02 }, hex("#E3E5E8"), { collide = false }) F.draw(dr, "Front", { { 0.04, 0.04, 0.92, 0.28, bg = K.white }, { 0.04, 0.36, 0.92, 0.28, bg = K.white }, { 0.04, 0.68, 0.92, 0.28, bg = K.white } })
	F.headset(D * cf(-0.35, 0.76, -0.05, 200), d, K.red) F.bottle(D * cf(1.35, 0.76, -0.2), d, K.green)
	B(d, D, { 0.09, 0.014, 0.06 }, { 1.2, 1.118, 0.18 }, C.steel, { collide = false, material = "Metal" }) Cyl(d, D, 0.075, 0.035, { 1.2, 1.135, 0.18 }, hex("#D9B24A"), { collide = false, material = "Metal" }) F.ball(d, D, 0.016, { 1.2, 1.158, 0.18 }, C.steel, { collide = false })
	local vb = B(d, D, { 0.26, 0.02, 0.19 }, { -0.75, 1.118, 0.24 }, hex("#2F3A4A"), { collide = false, ry = 8 }) F.draw(vb, "Top", { { 0.03, 0.05, 0.455, 0.9, bg = K.white }, { 0.515, 0.05, 0.455, 0.9, bg = K.white }, { 0.06, 0.12, 0.34, 0.12, text = "Visitors", align = "Left" }, { 0.06, 0.32, 0.36, 0.02, bg = K.grey }, { 0.06, 0.44, 0.3, 0.02, bg = K.grey }, { 0.06, 0.56, 0.36, 0.02, bg = K.grey } })
	for i = 0, 3 do F.ball(d, D, 0.055, { -0.4 + (i % 2) * 0.05, 1.135 + math.floor(i / 2) * 0.02, 0.2 + (i % 3) * 0.045 }, ({ K.red, C.yellow, C.sky, K.red })[i + 1], { collide = false }) end
	F.sign(D * cf(0.35, 0.52, 0.425), d, { w = 1.05, h = 0.3, text = T.desk, bg = hex("#F4F1EA"), color = K.dark, name = "DeskSign", depth = 0.02 })
	F.monitor(D * cf(0.78, 0.765, 0.02, 190), d, { style = 3 }) F.monitor(D * cf(0.16, 0.765, 0.02, 172), d, { style = 4 })
	B(d, D, { 0.42, 0.018, 0.14 }, { 0.45, 0.775, -0.2 }, C.black, { collide = false }) F.mug(D * cf(1.2, 0.765, -0.1), d, K.red)
	F.plant(D * cf(-1.12, 1.11, 0), d, { kind = "small", h = 0.42 })
	B(d, D, { 0.21, 0.02, 0.3 }, { 0.95, 1.12, 0.28 }, C.paper, { collide = false, ry = 14 }) Cyl(d, D, 0.2, 0.02, { -0.38, 1.118, 0.22 }, K.white, { collide = false })
	local welcome = B(d, D, { 0.3, 0.2, 0.02 }, { 0.3, 1.21, 0.3 }, K.white, { collide = false, rx = -12 })
	F.draw(welcome, "Back", { { 0, 0, 1, 1, bg = K.white }, { 0.06, 0.1, 0.88, 0.45, text = "Servus!", color = K.red }, { 0.06, 0.55, 0.88, 0.35, text = "Visitors: please smile", bold = false } })
	F.officeChair(cf(-1.35, 0, -6.72, 200), d)
	-- trophy shelf
	local t = kit.group("Trophies", g)
	local S = cf(-4.45, 0, -7.12)
	B(t, S, { 1.9, 1.7, 0.03 }, { 0, 1.5, -0.17 }, hex("#2A2E35"), { collide = false })
	B(t, S, { 1.9, 0.05, 0.36 }, { 0, 1.0, 0 }, C.oak, { material = "Wood", shadow = true })
	B(t, S, { 1.9, 0.03, 0.03 }, { 0, 2.33, -0.13 }, hex("#FFE9B8"), { material = "Neon", collide = false })
	for i, s in { T.cup1, T.cup2 } do
		local c = S * cf(i == 1 and -0.46 or 0.46, 1.025, 0)
		local gold = i == 1 and hex("#E9B938") or hex("#E3C15F")
		local M = { material = "Metal", collide = false }
		B(t, c, { 0.3, 0.12, 0.24 }, { 0, 0.06, 0 }, K.dark, { collide = false })
		Cyl(t, c, 0.13, 0.03, { 0, 0.135, 0 }, gold, M) Cyl(t, c, 0.045, 0.14, { 0, 0.21, 0 }, gold, M)
		F.ball(t, c, 0.27, { 0, 0.4, 0 }, gold, M) Cyl(t, c, 0.28, 0.17, { 0, 0.5, 0 }, gold, M) Cyl(t, c, 0.31, 0.025, { 0, 0.59, 0 }, gold, M)
		for _, x in { -1, 1 } do B(t, c, { 0.025, 0.16, 0.03 }, { x * 0.21, 0.47, 0 }, gold, M) B(t, c, { 0.08, 0.025, 0.03 }, { x * 0.17, 0.55, 0 }, gold, M) B(t, c, { 0.08, 0.025, 0.03 }, { x * 0.17, 0.39, 0 }, gold, M) end
		F.sign(S * cf(i == 1 and -0.46 or 0.46, 1.95, -0.14), t, { w = 0.82, h = 0.34, text = s, bg = hex("#2A2E35"), color = hex("#FFE9B8"), size = 0.85, glow = true, depth = 0.015 })
		F.sign(c * cf(0, 0.06, 0.125), t, { w = 0.2, h = 0.07, text = "2017", bg = gold, color = K.dark, depth = 0.01 })
	end
	for _, x in { -0.97, 0.97 } do B(t, S, { 0.04, 1.74, 0.36 }, { x, 1.5, 0 }, C.oak, { material = "Wood", collide = false, shadow = false }) end
	B(t, S, { 1.98, 0.04, 0.36 }, { 0, 2.37, 0 }, C.oak, { material = "Wood", collide = false, shadow = false })
	B(t, S, { 1.9, 0.62, 0.34 }, { 0, 0.67, 0 }, hex("#E9E5DC"), { collide = true }) for _, x in { -0.32, 0.32 } do B(t, S, { 0.008, 0.6, 0.006 }, { x, 0.67, 0.171 }, K.dark, { collide = false }) end
	for i = 0, 2 do local fr = B(t, S, { 0.17, 0.22, 0.015 }, { ({ -0.1, 0.08, 0.86 })[i + 1], 1.14, 0.02 + i * 0.03 }, C.oak, { collide = false, rx = -8, shadow = false, material = "Wood" }) F.draw(fr, "Back", { { 0.1, 0.08, 0.8, 0.84, bg = K.white }, { 0.2, 0.2, 0.6, 0.1, bg = K.red }, { 0.2, 0.4, 0.6, 0.05, bg = K.grey }, { 0.2, 0.52, 0.6, 0.05, bg = K.grey }, { 0.4, 0.68, 0.2, 0.14, bg = C.yellow, corner = 0.5 } }) end
	-- time clock: free-standing terminal next to the red line, looks towards the entrance
	do
		local tc = kit.group("TimeClock", g)
		local Q = cf(5.0, 0, -1.35, -62)
		B(tc, Q, { 0.6, 0.03, 0.42 }, { 0, 0.015, 0 }, hex("#2B3037"), { collide = false }) B(tc, Q, { 0.5, 1.95, 0.12 }, { 0, 1.0, -0.03 }, hex("#23272D"), { shadow = true })
		B(tc, Q, { 0.5, 0.62, 0.02 }, { 0, 0.4, 0.04 }, C.oak, { material = "Wood", collide = false, shadow = false }) B(tc, Q, { 0.44, 0.012, 0.012 }, { 0, 0.725, 0.036 }, K.red, { material = "Neon", collide = false })
		for _, x in { -0.256, 0.256 } do B(tc, Q, { 0.012, 1.95, 0.13 }, { x, 1.0, -0.03 }, C.steel, { material = "Metal", collide = false, shadow = false }) end
		F.sign(Q * cf(0, 1.8, 0.035), tc, { w = 0.46, h = 0.14, text = "Zeiterfassung", bg = hex("#23272D"), color = K.white, glow = true, name = "TimeClockSign", depth = 0.012 })
		B(tc, Q, { 0.4, 0.52, 0.03 }, { 0, 1.4, 0.035 }, C.black, { collide = false, shadow = false })
		local scr = B(tc, Q, { 0.36, 0.48, 0.012 }, { 0, 1.4, 0.052 }, C.screen, { collide = false, shadow = false, name = "TimeClockScreen" })
		F.draw(scr, "Back", { { 0, 0, 1, 1, bg = hex("#0F1C2B") }, { 0, 0, 1, 0.13, bg = K.red }, { 0.06, 0.02, 0.88, 0.09, text = "eurofunk EF1", color = K.white }, { 0.08, 0.18, 0.84, 0.24, text = "08:00", color = K.white }, { 0.08, 0.45, 0.84, 0.08, text = "Hold your chip here", color = hex("#9FD8F5"), bold = false },
			{ 0.08, 0.6, 0.4, 0.2, bg = K.green, corner = 0.12 }, { 0.11, 0.64, 0.34, 0.12, text = "Kommt", color = K.white }, { 0.52, 0.6, 0.4, 0.2, bg = hex("#59616C"), corner = 0.12 }, { 0.55, 0.64, 0.34, 0.12, text = "Geht", color = K.white }, { 0.08, 0.87, 0.84, 0.07, text = "Mahlzeit is not a time code.", color = K.grey, bold = false } }, true)
		local pad = B(tc, Q, { 0.2, 0.2, 0.02 }, { 0, 0.97, 0.04 }, hex("#3B3E42"), { collide = false, shadow = false }) F.draw(pad, "Back", { { 0.16, 0.16, 0.68, 0.68, bg = hex("#59616C"), corner = 0.5 }, { 0.28, 0.28, 0.44, 0.44, bg = hex("#3B3E42"), corner = 0.5 }, { 0.4, 0.4, 0.2, 0.2, bg = K.white, corner = 0.5 } }, true)
		B(tc, Q, { 0.2, 0.012, 0.01 }, { 0, 1.09, 0.04 }, K.green, { material = "Neon", collide = false })
	end
	-- seating island with a plant in the middle
	do
		local si = kit.group("SeatingIsland", g)
		local Q = cf(4.35, 0, -2.95)
		Cyl(si, Q, 1.5, 0.07, { 0, 0.035, 0 }, K.dark, { collide = false }) Cyl(si, Q, 1.62, 0.26, { 0, 0.2, 0 }, hex("#5F7480"), { material = "Fabric" }) Cyl(si, Q, 1.58, 0.1, { 0, 0.38, 0 }, hex("#7C909B"), { material = "Fabric" })
		Cyl(si, Q, 1.63, 0.008, { 0, 0.325, 0 }, hex("#3F505A"), { collide = false })
		for i = 0, 5 do B(si, Q, { 0.01, 0.006, 0.5 }, { 0, 0.431, 0.53 }, hex("#5F7480"), { collide = false, shadow = false }) Q = Q * cf(0, 0, 0, 60) end
		F.plant(Q * cf(0, 0.14, 0), si, { kind = "monstera", h = 1.45, pot = hex("#C2703D") })
		F.pouf(cf(5.6, 0, -4.35), si, 0.46, 0.42, K.red:Lerp(K.dark, 0.1)) F.pouf(cf(2.2, 0, -4.55), si, 0.46, 0.42, hex("#D8B36A"))
	end
	-- seating nook
	local rug = Cyl(g, O, 3, 0.012, { -7.75, 0.008, -6.45 }, hex("#8D969E"), { collide = false, material = "Fabric" })
	rug.Name = "Rug"
	Cyl(g, O, 2.7, 0.014, { -7.75, 0.009, -6.45 }, hex("#B9BEC2"), { collide = false, material = "Fabric" }) Cyl(g, O, 2.62, 0.016, { -7.75, 0.01, -6.45 }, hex("#98A1A8"), { collide = false, material = "Fabric" })
	F.sofa(cf(-9.42, 0, -6.45, 102.2), g, { w = 2.3, color = hex("#4F5863") }) F.armchair(cf(-8.45, 0, -4.2, 170), g, { color = K.red:Lerp(K.dark, 0.15), pillow = hex("#D8D2C4") }) F.armchair(cf(-7.35, 0, -4.35, 200), g, { color = hex("#5F7480"), pillow = hex("#D8B36A") }) F.floorLamp(cf(-9.75, 0, -4.95, 80), g, { light = true })
	F.table(cf(-7.75, 0, -6.45), g, { w = 0.95, h = 0.42, round = true })
	F.mug(cf(-7.95, 0.42, -6.3), g, K.white) B(g, O, { 0.21, 0.015, 0.29 }, { -7.55, 0.43, -6.55 }, K.red, { ry = 25, collide = false }) B(g, O, { 0.21, 0.015, 0.29 }, { -7.6, 0.445, -6.5 }, K.white, { ry = -10, collide = false })
	F.plant(cf(-9.95, 0, -8.75), g, { kind = "palm", h = 2.1 }) F.plant(cf(-5.35, 0, -4.95), g, { kind = "monstera", h = 1.5, pot = K.dark })
	F.plant(cf(3.55, 0, 1.3), g, { kind = "snake", h = 1.2, pot = K.dark }) F.plant(cf(4.25, 0, 1.55), g, { kind = "snake", h = 0.95, pot = hex("#C2703D") })
	F.poster(cf(-9.6, 1.7, -9.3), g, { w = 0.9, h = 1.2, title = posters[4], bg = hex("#2F3A4A"), art = { { 0.3, 0.56, 0.4, 0.06, bg = K.red }, { 0.36, 0.62, 0.28, 0.2, bg = K.red }, { 0.3, 0.82, 0.06, 0.1, bg = K.white }, { 0.64, 0.82, 0.06, 0.1, bg = K.white } } })
	-- big information screen on the way to the corridor
	F.wallScreen(cf(7.7, 1.75, -0.2, -90), g, { w = 1.5, h = 0.95, name = "InfoScreen", art = { { 0, 0, 1, 1, bg = C.screen }, { 0, 0, 1, 0.14, bg = K.red }, { 0.04, 0.02, 0.92, 0.1, text = "Today at EF1", color = K.white },
		{ 0.05, 0.2, 0.9, 0.16, text = "Welcome, new Lehrling!", color = K.white, align = "Left" }, { 0.05, 0.4, 0.9, 0.13, text = "Lunch: Käsnocken at the Biastra", color = hex("#9FD8F5"), align = "Left", bold = false },
		{ 0.05, 0.56, 0.9, 0.13, text = "Coffee: 40 drinks, one kind of beans", color = hex("#9FD8F5"), align = "Left", bold = false }, { 0.05, 0.76, 0.9, 0.16, text = "Com-Sol: follow the red line >", color = C.yellow, align = "Left" } } })
	B(g, O, { 0.28, 0.9, 1.1 }, { 7.56, 0.45, -0.2 }, hex("#2A211B")) for i = 0, 14 do B(g, O, { 0.03, 0.8, 0.044 }, { 7.41, 0.47, -0.72 + i * 0.0745 }, i % 3 == 0 and hex("#C79E70") or hex("#D2AC7D"), { material = "Wood", collide = false, shadow = false }) end B(g, O, { 0.34, 0.04, 1.16 }, { 7.54, 0.92, -0.2 }, C.oak, { material = "Wood" })
	for i = 0, 3 do B(g, O, { 0.21, 0.02 + i * 0.012, 0.15 }, { 7.5, 0.955, -0.6 + i * 0.26 }, ({ K.red, K.white, K.grey, C.yellow })[i + 1], { collide = false }) end
end

------------------------------------------------------------------ lift, first thing in the corridor behind the lobby
do
	local g = kit.group("Lift", G.Lobby)
	U.lift(cf(9, 0, 1.176), g, { floor = "0" })
	-- directory beside the doors and a sign that hangs into the lobby
	local d = B(g, cf(9, 2.83, 1.285), { 2.2, 0.3, 0.02 }, { 0, 0, 0 }, hex("#22262C"), { collide = false, shadow = false })
	F.draw(d, "Back", { { 0, 0, 1, 1, bg = hex("#22262C") }, { 0.03, 0.1, 0.94, 0.42, text = "3  Multimedia Solutions, IT Solutions, Piazza", color = K.white, align = "Left" }, { 0.03, 0.54, 0.94, 0.36, text = "0  you are here, and the coffee is close", color = K.grey, align = "Left", bold = false } }, true)
	local s = B(g, cf(6.75, 2.72, 1.55, -90), { 0.9, 0.24, 0.05 }, { 0, 0, 0 }, hex("#22262C"), { collide = false, shadow = false, name = "LiftSign" })
	for _, face in { "Back", "Front" } do F.draw(s, face, { { 0, 0, 1, 1, bg = hex("#22262C") }, { 0, 0, 1, 0.08, bg = K.red }, { 0.08, 0.2, 0.84, 0.64, text = "^  Lift  EF2", color = K.white } }, true) end
	for _, z in { 1.2, 1.9 } do Cyl(g, O, 0.012, 0.38, { 6.75, 3.02, z }, K.dark, { collide = false, shadow = false }) end
end

------------------------------------------------------------------ stairs (a few steps, then a barrier)
do
	local g = G.Stairs
	for i = 1, 13 do
		B(g, O, { 0.3, 0.165 * i, 1.94 }, { 5.95 + (i - 1) * 0.3, 0.165 * i / 2, -2.54 }, hex("#D5D8DC"), { shadow = true })
		B(g, O, { 0.05, 0.02, 1.94 }, { 5.83 + (i - 1) * 0.3, 0.165 * i + 0.002, -2.54 }, K.red, { collide = false })
	end
	local ang = math.deg(math.atan2(0.165, 0.3))
	for _, z in { -1.62 } do
		for i = 0, 5 do B(g, O, { 0.04, 0.95, 0.04 }, { 6 + i * 0.6, 0.165 + i * 0.33 + 0.47, z }, C.steel, { collide = false }) end
		B(g, O, { 3.6, 0.06, 0.06 }, { 7.5, 0.165 + 0.825 + 0.95, z }, C.oak, { rz = ang, collide = false, material = "Wood" })
		B(g, O, { 3.5, 0.72, 0.02 }, { 7.5, 0.165 + 0.825 + 0.5, z }, K.glass, { rz = ang, material = "Glass", t = 0.7 })
	end
	B(g, O, { 3.4, 0.05, 0.05 }, { 7.5, 1.95, -3.48 }, C.oak, { rz = ang, collide = false, material = "Wood" })
	for i = 0, 1 do B(g, O, { 0.06, 1.05, 0.06 }, { 7.78, 0.99 + 0.5, i == 0 and -3.4 or -1.7 }, K.dark) end
	for i, y in { 1.35, 1.65, 1.95 } do B(g, O, { 0.04, 0.12, 1.7 }, { 7.78, y, -2.55 }, i % 2 == 1 and K.red or K.white, { collide = false }) end
	F.sign(cf(7.72, 2.3, -2.55, -90), g, { w = 1.7, h = 0.4, text = T.up, bg = C.yellow, color = K.dark, name = "UpSign" })
	B(g, O, { 0.1, 3.2, 2 }, { 7.85, 1.6, -2.55 }, K.white, { t = 1, shadow = false, name = "Barrier" })
	B(g, O, { 0.05, 1.05, 1.9 }, { 10.0, 2.67, -2.55 }, hex("#3A3F47"), { collide = false })
	F.plant(cf(6.15, 0, -1.0), g, { h = 1.7 })
end

------------------------------------------------------------------ lounge
do
	local g = G.Lounge
	B(g, O, { 3.4, 0.012, 2.6 }, { 5.9, 0.006, -9.6 }, hex("#D8DBDF"), { material = "Fabric", collide = false })
	F.sofa(cf(7.55, 0, -9.6, -90), g, { w = 2.4, color = hex("#38414D") }) F.sofa(cf(5.7, 0, -11.0), g, { w = 1.6, color = hex("#7A828D") })
	F.table(cf(5.95, 0, -9.5), g, { w = 1.1, d = 0.6, h = 0.4 }) F.mug(cf(5.7, 0.4, -9.4), g, K.red) F.mug(cf(6.25, 0.4, -9.6), g, K.white)
	B(g, O, { 0.28, 0.02, 0.2 }, { 5.95, 0.41, -9.55 }, C.sky, { ry = 20, collide = false })
	-- tiny beach
	local beach = kit.group("Beach", g)
	B(beach, O, { 2.0, 0.05, 2.2 }, { 2.55, 0.025, -10.35 }, hex("#EBD7A3"), { material = "Sand", shadow = false }) for i = 0, 8 do F.oval(beach, O, { 0.3 + (i % 3) * 0.12, 0.05, 0.24 + (i % 4) * 0.05 }, { 1.9 + (i * 5 % 9) * 0.16, 0.05, -11.2 + (i * 7 % 10) * 0.19 }, hex("#E4CE97"), { material = "Sand", ry = i * 40 }) end
	for _, x in { -1, 1 } do B(beach, O, { 0.08, 0.09, 2.3 }, { 2.55 + x * 1.03, 0.045, -10.35 }, C.oak, { material = "Wood" }) end
	for _, z in { -1, 1 } do B(beach, O, { 2.14, 0.09, 0.08 }, { 2.55, 0.045, -10.35 + z * 1.12 }, C.oak, { material = "Wood" }) end
	F.beachChair(cf(2.45, 0.05, -10.4, 25), beach)
	Cyl(beach, O, 0.05, 2.3, { 1.8, 1.2, -11.0 }, C.oak)
	for i = 0, 7 do B(beach, cf(1.85, 2.28, -10.85, i * 45), { 0.72, 0.025, 0.95 }, { 0, 0, 0.44 }, i % 2 == 0 and K.red or K.white, { rx = 20, collide = false, shadow = true }) end
	F.ball(beach, O, 0.3, { 3.25, 0.2, -9.65 }, C.yellow, { collide = false }) B(beach, O, { 0.12, 0.14, 0.12 }, { 3.2, 0.12, -10.9 }, C.sky, { collide = false })
	F.sign(cf(1.31, 1.75, -10.7, 90), beach, { w = 1.3, h = 0.5, text = "Pongau Beach", bg = C.sky, color = K.white })
	-- table football
	local tf = kit.group("TableFootball", g)
	local W = cf(4.2, 0, -5.4)
	B(tf, W, { 1.4, 0.3, 0.76 }, { 0, 0.74, 0 }, C.walnut, { material = "Wood" }) B(tf, W, { 1.24, 0.01, 0.6 }, { 0, 0.895, 0 }, K.green, { collide = false })
	F.draw(tf:GetChildren()[2], "Top", { { 0.495, 0, 0.01, 1, bg = K.white }, { 0, 0.3, 0.09, 0.4, bg = hex("#5BC985") }, { 0.91, 0.3, 0.09, 0.4, bg = hex("#5BC985") } })
	for _, x in { -0.62, 0.62 } do for _, z in { -0.3, 0.3 } do B(tf, W, { 0.08, 0.6, 0.08 }, { x, 0.3, z }, K.dark) end end
	for i = 0, 5 do
		local x = -0.5 + i * 0.2
		B(tf, W, { 0.02, 0.02, 1.15 }, { x, 0.98, i % 2 == 0 and 0.08 or -0.08 }, C.steel, { collide = false })
		for k = -1, 1 do B(tf, W, { 0.03, 0.12, 0.06 }, { x, 0.96, k * 0.18 }, i % 2 == 0 and K.red or C.sky, { collide = false }) end
	end
	F.sign(cf(8.1, 2.15, -9.5, -90), g, { w = 2.7, h = 0.5, text = "Lounge", bg = K.red:Lerp(K.dark, 0.12), color = K.white, depth = 0.01 })
	-- ME zone: one quiet armchair with a lamp, back to the crowd
	F.armchair(cf(4.45, 0, -7.75, 205), g, { color = hex("#3E6660"), stool = true, pillow = hex("#D8B36A") }) F.floorLamp(cf(5.2, 0, -7.55, 215), g, { light = true })
	Cyl(g, O, 0.38, 0.03, { 3.65, 0.5, -7.7 }, C.oak, { material = "Wood", collide = false }) Cyl(g, O, 0.03, 0.5, { 3.65, 0.25, -7.7 }, hex("#23272D"), { collide = false }) Cyl(g, O, 0.26, 0.02, { 3.65, 0.01, -7.7 }, hex("#23272D"), { collide = false }) F.mug(cf(3.6, 0.515, -7.65), g, C.sky)
	local me = B(g, O, { 0.34, 0.46, 0.02 }, { 3.2, 1.24, -7.55 }, K.white, { ry = 200, collide = false, shadow = false }) F.draw(me, "Back", { { 0, 0, 1, 1, bg = hex("#3E6660") }, { 0.08, 0.1, 0.84, 0.3, text = "ME zone", color = K.white }, { 0.08, 0.48, 0.84, 0.36, text = "Psst. Somebody is thinking.", color = K.white, bold = false } }) F.draw(me, "Front", { { 0, 0, 1, 1, bg = hex("#3E6660") }, { 0.08, 0.1, 0.84, 0.3, text = "ME zone", color = K.white }, { 0.08, 0.48, 0.84, 0.36, text = "Psst. Somebody is thinking.", color = K.white, bold = false } }) Cyl(g, O, 0.025, 1.02, { 3.2, 0.51, -7.55 }, hex("#23272D"), { collide = false }) Cyl(g, O, 0.28, 0.02, { 3.2, 0.01, -7.55 }, hex("#23272D"), { collide = false })
	F.pouf(cf(4.75, 0, -10.2), g, 0.5, 0.42, hex("#D8B36A")) F.pouf(cf(4.7, 0, -9.0), g, 0.42, 0.38, hex("#5F7480"))
	F.plant(cf(7.65, 0, -11.0), g, { kind = "palm", h = 2 }) F.plant(cf(7.75, 0, -4.05), g, { h = 1.7 }) F.plant(cf(1.65, 0, -6.95), g, { kind = "snake", pot = hex("#C2703D") })
	F.poster(cf(6.2, 1.75, -3.7, 180), g, { w = 0.9, h = 1.25, title = posters[1], bg = K.red, art = { { 0.3, 0.55, 0.3, 0.22, bg = K.white, corner = 0.15 }, { 0.58, 0.6, 0.13, 0.12, bg = K.white, corner = 0.3 }, { 0.33, 0.56, 0.24, 0.04, bg = C.soil } } })
	-- magazine rack
	for _, x in { 2.53, 3.47 } do B(g, O, { 0.04, 1.6, 0.26 }, { x, 0.8, -3.95 }, K.dark) end
	for i = 0, 2 do B(g, O, { 0.9, 0.03, 0.22 }, { 3.0, 0.55 + i * 0.4, -3.95 }, C.oak, { rx = 20, collide = false, material = "Wood" }) end
	for i = 0, 2 do for k = 0, 2 do local mg = B(g, cf(2.72 + k * 0.28, 0.72 + i * 0.4, -3.93, 0, -18), { 0.21, 0.28, 0.012 }, { 0, 0, 0 }, ({ K.red, hex("#2F5D7C"), hex("#D8B36A"), hex("#3E6660"), K.white })[(i * 3 + k * 2) % 5 + 1], { collide = false, shadow = false }) F.draw(mg, "Back", { { 0.08, 0.06, 0.84, 0.16, text = ({ "Funk", "Cable", "Alm" })[k + 1], color = (i * 3 + k * 2) % 5 == 4 and K.red or K.white }, { 0.14, 0.32, 0.72, 0.42, bg = K.white:Lerp(K.grey, 0.4) }, { 0.14, 0.82, 0.5, 0.04, bg = K.grey } }, false, 90) end end
end

------------------------------------------------------------------ Schulung 1
do
	local g = G.Schulung1
	F.wallScreen(cf(-5.58, 1.75, -10.65, 90), g, { w = 2.6, h = 1.45, name = "TrainingScreen", art = { { 0, 0, 1, 1, bg = hex("#F7F8FA") }, { 0, 0, 0.02, 1, bg = K.red }, { 0.08, 0.1, 0.84, 0.22, text = "Lehrling 101", color = K.dark, align = "Left" },
		{ 0.08, 0.38, 0.84, 0.12, text = "1. Say Servus.  2. Measure twice.", bold = false, align = "Left" }, { 0.08, 0.54, 0.84, 0.12, text = "3. Label every cable.  4. Mahlzeit!", bold = false, align = "Left" }, { 0.08, 0.8, 0.5, 0.08, text = "Slide 1 of 214", color = K.grey, align = "Left", bold = false } } })
	for r = 0, 2 do for s = 0, 3 do F.chair(cf(-2.8 + r * 1.25, 0, -12.6 + s * 1.25, 90), g, { color = (r + s) % 5 == 0 and K.red or hex("#4C545F") }) end end
	F.table(cf(-4.6, 0, -8.4, 90), g, { w = 1.0, d = 0.6, h = 0.95 }) F.mug(cf(-4.6, 0.95, -8.2), g, K.white) B(g, O, { 0.3, 0.02, 0.36 }, { -4.6, 0.96, -8.55 }, C.black, { collide = false })
	F.whiteboard(cf(-1.6, 1.6, -7.51, 180), g, 2.2, 1.2, { { 0, 0, 1, 1, bg = hex("#FAFBFB") }, { 0.05, 0.08, 0.5, 0.2, text = "Radio? Phone? Both!", color = hex("#2E5FB0"), align = "Left" }, { 0.08, 0.4, 0.2, 0.25, bg = hex("#CFE3F7") }, { 0.4, 0.4, 0.2, 0.25, bg = hex("#FBD5DC") }, { 0.72, 0.4, 0.2, 0.25, bg = hex("#CFF0DC") },
		{ 0.28, 0.52, 0.12, 0.015, bg = K.dark }, { 0.6, 0.52, 0.12, 0.015, bg = K.dark }, { 0.05, 0.76, 0.6, 0.14, text = "do not wipe since 2019", color = K.red, align = "Left" } })
	F.plant(cf(-5.2, 0, -13.4), g, { h = 1.8 }) F.plant(cf(0.75, 0, -13.4), g, { kind = "snake" })
end

------------------------------------------------------------------ Kaffeeküche
do
	local g = G.Kitchen
	local L = cf(10.5, 0, -2.2, 90) -- local X = -z .. , front (+Z) looks to +x
	local W = 4.4
	B(g, L, { W, 0.82, 0.56 }, { 0, 0.49, -0.01 }, hex("#20302A")) B(g, L, { W, 0.08, 0.5 }, { 0, 0.04, -0.03 }, K.dark, { collide = false }) B(g, L, { W + 0.02, 0.03, 0.64 }, { 0, 0.93, 0.02 }, hex("#F0ECE4"), { material = "Marble", shadow = true }) B(g, L, { W, 0.012, 0.6 }, { 0, 0.909, 0.02 }, K.dark, { collide = false, shadow = false })
	for i = 0, 6 do 
		local fx, fw = -W / 2 + (i + 0.5) * W / 7, W / 7 - 0.012
		if i % 3 == 1 then for k = 0, 2 do B(g, L, { fw, 0.25, 0.02 }, { fx, 0.225 + k * 0.265, 0.28 }, hex("#4E6B5C"), { collide = false, shadow = false }) B(g, L, { 0.22, 0.014, 0.022 }, { fx, 0.31 + k * 0.265, 0.3 }, hex("#D9B24A"), { collide = false, material = "Metal", shadow = false }) end
		else B(g, L, { fw, 0.78, 0.02 }, { fx, 0.49, 0.28 }, hex("#4E6B5C"), { collide = false, shadow = false }) B(g, L, { 0.014, 0.2, 0.022 }, { fx + (i % 2 == 0 and 0.24 or -0.24), 0.7, 0.3 }, hex("#D9B24A"), { collide = false, material = "Metal", shadow = false }) end
 end
	local splash = B(g, L, { W, 0.6, 0.02 }, { 0, 1.245, -0.31 }, hex("#B9B4AA"), { collide = false, shadow = false, name = "Tiles" })
	do -- handmade-looking tiles, every row shifted by half
		local tiles = {}
		for r = 0, 7 do for k = 0, 22 do table.insert(tiles, { (k + (r % 2) * 0.5 - 0.5) / 22 + 0.0012, r / 8 + 0.008, 1 / 22 - 0.0024, 1 / 8 - 0.016, bg = ({ hex("#F3EFE6"), hex("#E8E3D8"), hex("#F7F4ED"), hex("#DDE4DC") })[(k * 7 + r * 5 + k * r) % 4 + 1] }) end end
		F.draw(splash, "Back", tiles, false, 60).ClipsDescendants = true
	end
	B(g, L, { W, 0.02, 0.03 }, { 0, 1.555, -0.3 }, hex("#D9B24A"), { collide = false, material = "Metal", shadow = false })
	-- fruit, kettle, water jug, towel
	Cyl(g, L, 0.28, 0.07, { 1.35, 0.98, 0.02 }, C.walnut, { collide = false, material = "Wood" }) for i = 0, 5 do F.ball(g, L, 0.08, { 1.35 + math.cos(i * 1.2) * 0.07, 1.03 + (i == 5 and 0.05 or 0), 0.02 + math.sin(i * 1.2) * 0.07 }, ({ hex("#C8342B"), hex("#7FB03C"), hex("#E9A13B") })[i % 3 + 1], { collide = false }) end
	Cyl(g, L, 0.16, 0.2, { -1.95, 1.045, -0.12 }, C.steel, { collide = false, material = "Metal" }) Cyl(g, L, 0.05, 0.03, { -1.95, 1.16, -0.12 }, K.dark, { collide = false }) B(g, L, { 0.02, 0.16, 0.03 }, { -2.05, 1.06, -0.12 }, K.dark, { collide = false })
	B(g, L, { 0.3, 0.36, 0.015 }, { -0.9, 0.62, 0.305 }, hex("#F0ECE4"), { collide = false, material = "Fabric", shadow = false }) B(g, L, { 0.3, 0.04, 0.017 }, { -0.9, 0.5, 0.305 }, K.red, { collide = false, material = "Fabric", shadow = false })
	-- wall cabinet far from the door, open shelf near the door (nothing big hangs in front of your face)
	local cab = kit.group("WallCabinet", g)
	B(cab, L, { 1.2, 0.6, 0.3 }, { 1.55, 1.95, -0.165 }, hex("#D5D9DD"), { collide = false, shadow = true })
	for _, x in { 1.255, 1.845 } do
		B(cab, L, { 0.58, 0.58, 0.018 }, { x, 1.95, -0.005 }, K.white, { collide = false })
		B(cab, L, { 0.018, 0.16, 0.02 }, { x + (x < 1.5 and 0.24 or -0.24), 1.77, 0.012 }, C.steel, { collide = false, material = "Metal" })
	end
	B(cab, L, { 1.1, 0.012, 0.03 }, { 1.55, 1.644, -0.1 }, hex("#FFE9C4"), { material = "Neon", collide = false })
	B(g, L, { 1.2, 0.035, 0.2 }, { -1.45, 1.6, -0.22 }, C.oak, { material = "Wood", collide = false, shadow = true })
	for _, x in { -1.95, -0.95 } do B(g, L, { 0.03, 0.12, 0.16 }, { x, 1.525, -0.24 }, K.dark, { collide = false }) end
	for i = 0, 3 do F.mug(L * cf(-1.92 + i * 0.13, 1.618, -0.21, 30 + i * 40), g, ({ C.sky, K.white, K.red, K.grey })[i + 1]) end
	F.plant(L * cf(-1.02, 1.618, -0.22), g, { kind = "small", h = 0.26 })
	F.sign(L * cf(-1.45, 2.24, -0.29), g, { w = 1.5, h = 0.62, text = T.laptop, bg = C.yellow, color = K.dark, name = "LaptopSign", size = 0.86, depth = 0.03 })
	F.coffeeMachine(L * cf(0, 0.945, -0.02), g)
	F.sign(L * cf(0.14, 2.08, -0.29), g, { w = 1.3, h = 0.17, text = T.price, bg = K.dark, color = K.white, name = "PriceSign", depth = 0.02 })
	F.cheapBeans(L * cf(-0.38, 0.945, 0.03, 8), g) F.cheapBeans(L * cf(-0.6, 0.945, -0.03, -6), g) F.cheapBeans(L * cf(-0.82, 0.945, 0.02, 5), g)
	F.cheapBeans(L * cf(-0.5, 0.945, -0.17, 3), g) F.cheapBeans(L * cf(-1.08, 0.945, 0, 24), g, { lying = true })
	for i = 0, 4 do F.mug(L * cf(0.75 + i * 0.13, 0.945, -0.1 + (i % 2) * 0.13, i * 50), g, ({ K.red, K.white, C.sky, C.yellow, K.grey })[i + 1]) end
	B(g, L, { 0.5, 0.012, 0.36 }, { 1.85, 0.946, 0.03 }, C.steel, { material = "Metal", collide = false }) B(g, L, { 0.4, 0.013, 0.27 }, { 1.85, 0.95, 0.03 }, hex("#6E757D"), { collide = false })
	B(g, L, { 0.03, 0.28, 0.03 }, { 1.85, 1.08, -0.18 }, C.steel, { collide = false }) B(g, L, { 0.03, 0.03, 0.2 }, { 1.85, 1.22, -0.09 }, C.steel, { collide = false })
	F.sign(L * cf(-1.6, 1.3, -0.29), g, { w = 0.5, h = 0.3, text = "Your mug does not wash itself.", bg = C.yellow, size = 0.85, depth = 0.01 })
	-- fridge
	local fr = B(g, cf(10.52, 0, -4.8, 90), { 0.66, 1.9, 0.62 }, { 0, 0.95, 0 }, hex("#C9CED4"), { material = "Metal", name = "Fridge" })
	F.draw(fr, "Back", { { 0, 0.32, 1, 0.006, bg = K.dark }, { 0.86, 0.36, 0.035, 0.22, bg = K.dark }, { 0.86, 0.2, 0.035, 0.1, bg = K.dark }, { 0.14, 0.42, 0.42, 0.1, bg = C.yellow }, { 0.16, 0.43, 0.38, 0.08, text = "Not your yoghurt!" }, { 0.2, 0.12, 0.16, 0.05, bg = K.red }, { 0.45, 0.17, 0.12, 0.05, bg = C.sky } })
	-- bar table + sign
	F.table(cf(12.45, 0, -2.3), g, { w = 0.76, h = 1.08, round = true }) F.mug(cf(12.3, 1.08, -2.53), g, K.red) F.mug(cf(12.25, 1.08, -2.1), g, K.white)
	Cyl(g, O, 0.36, 0.018, { 12.5, 1.09, -2.3 }, K.white, { collide = false, name = "Plate" })
	for i = 0, 2 do F.leberkaessemmel(cf(12.5, 1.099, -2.3, 20 + i * 120) * cf(0, 0, 0.095), g) end
	F.sign(cf(12.9, 2.2, -2.3, -90), g, { w = 2.5, h = 0.55, text = T.flurfunk, bg = K.red, color = K.white, name = "FlurfunkSign", glow = true, depth = 0.05 })
	F.sign(cf(12.9, 1.8, -2.3, -90), g, { w = 2.5, h = 0.24, text = T.flurfunkSub, bg = K.dark, color = K.white, name = "FlurfunkSub", glow = true, depth = 0.05 })
	F.poster(cf(12.91, 1.65, 0.2, -90), g, { w = 0.7, h = 0.95, title = posters[7], bg = hex("#2F5D7C") }) F.poster(cf(12.91, 1.65, -4.5, -90), g, { w = 0.7, h = 0.95, title = "Developers: 0 € revenue. 100% coffee.", bg = hex("#51466B") })
	Cyl(g, O, 0.34, 0.6, { 12.7, 0.3, -5.05 }, C.steel, { material = "Metal" }) F.plant(cf(10.45, 0, 0.55), g, { kind = "snake", h = 1.1, pot = K.red })
	B(g, O, { 0.02, 0.3, 0.3 }, { 12.915, 2.62, -4.5 }, K.white, { shape = "Cylinder", collide = false }) B(g, O, { 0.02, 0.11, 0.02 }, { 12.9, 2.66, -4.5 }, K.dark, { collide = false }) B(g, O, { 0.02, 0.02, 0.09 }, { 12.9, 2.62, -4.46 }, K.dark, { collide = false })
end

------------------------------------------------------------------ corridors
do
	local g = G.Corridors
	-- thin red and grey line on the walls
	local function band(x1, x2, z, s) B(g, O, { x2 - x1, 0.05, 0.012 }, { (x1 + x2) / 2, 1.02, z + s * (z == 1.1 and 0.095 or 0.081) }, K.red, { collide = false }) end
	band(15.4, 29.6, 1.1, 1) band(12.6, 13.6, 1.1, 1) band(9.0, 12.2, 2.9, -1) band(13.8, 18.2, 2.9, -1) band(19.8, 23.2, 2.9, -1) band(29.4, 34.3, 2.9, -1) band(15.4, 20.2, -7.4, 1) band(12.6, 20.2, -5.4, -1)
	F.sign(cf(31.8, 2.3, 1.235), g, { w = 1.9, h = 0.34, text = "< Lobby      " .. rooms.LoadingBay .. " >", bg = K.dark, color = K.white })
	local art = { { 0.2, 0.55, 0.6, 0.2, bg = K.white, corner = 0.2 }, { 0.28, 0.6, 0.12, 0.1, bg = K.dark }, { 0.45, 0.6, 0.12, 0.1, bg = K.dark }, { 0.62, 0.6, 0.12, 0.1, bg = K.green } }
	for i, p in { { 17.6, 3, "#2F3A4A" }, { 22.4, 6, "#24705A" }, { 27.4, 8, "#51466B" } } do
		F.poster(cf(p[1], 1.75, 1.19), g, { w = 0.95, h = 1.3, title = posters[p[2]], bg = rgb(p[3]), art = art })
		B(g, O, { 0.6, 0.03, 0.05 }, { p[1], 2.5, 1.22 }, hex("#FFF3D8"), { material = "Neon", collide = false })
	end
	F.poster(cf(17, 1.75, 2.81, 180), g, { w = 0.95, h = 1.3, title = posters[5], bg = K.red, art = { { 0.44, 0.55, 0.12, 0.2, bg = K.white, corner = 0.5 }, { 0.25, 0.6, 0.06, 0.1, bg = K.white }, { 0.69, 0.6, 0.06, 0.1, bg = K.white }, { 0.12, 0.55, 0.06, 0.2, bg = K.white }, { 0.82, 0.55, 0.06, 0.2, bg = K.white } } })
	F.poster(cf(31.8, 1.75, 2.81, 180), g, { w = 0.95, h = 1.3, title = posters[2], bg = hex("#2F5D7C") })
	F.poster(cf(17.8, 1.75, -7.31), g, { w = 0.95, h = 1.3, title = posters[8], bg = hex("#24705A"), art = { { 0.42, 0.5, 0.16, 0.24, text = ";", color = K.white } } })
	-- benefits: everything sounds like magic, only one box is ticked
	local bp = Text.benefits.posters
	local ben = B(g, O, { 1.7, 1.55, 0.03 }, { 21.1, 1.87, 2.81 }, K.dark, { ry = 180, collide = false, name = "BenefitsPoster" })
	local list = { { 0.012, 0.013, 0.976, 0.974, bg = hex("#FFF6DC") }, { 0.012, 0.013, 0.976, 0.25, bg = K.red }, { 0.04, 0.03, 0.92, 0.13, text = "OUR LEGENDARY BENEFITS", color = K.white }, { 0.04, 0.165, 0.92, 0.075, text = "Songs will be written about them.", color = hex("#FFE9A8"), bold = false } }
	for i, line in { bp[1], bp[2], bp[3], bp[4], "Free gym" } do
		local y, gym = 0.29 + (i - 1) * 0.118, i == 5
		if gym then y += 0.012 table.insert(list, { 0.03, y - 0.012, 0.94, 0.172, bg = hex("#CDEFD9"), corner = 0.1 }) end
		local bh = gym and 0.13 or 0.085
		local bw = bh * 1.55 / 1.7
		table.insert(list, { 0.06, y + 0.008, bw, bh, bg = K.dark }) table.insert(list, { 0.066, y + 0.015, bw - 0.012, bh - 0.014, bg = K.white })
		if gym then for k, t in { { 0, 0.5 }, { 1, 0.64 }, { 2, 0.76 }, { 3, 0.62 }, { 4, 0.46 }, { 5, 0.3 }, { 6, 0.14 } } do table.insert(list, { 0.066 + t[1] * 0.0145, y + t[2] * bh - 0.008, 0.021, 0.034, bg = K.green }) end end
		table.insert(list, { gym and 0.21 or 0.16, y, gym and 0.5 or 0.8, gym and 0.148 or 0.1, text = line, align = "Left", bold = gym })
	end
	F.draw(ben, "Back", list)
	B(g, O, { 1.2, 0.03, 0.05 }, { 21.1, 2.72, 2.78 }, hex("#FFF3D8"), { material = "Neon", collide = false })
	F.sign(cf(8.31, 2.3, -4.5, 90), g, { w = 1.2, h = 0.3, text = rooms.CoffeeKitchen .. " >", bg = K.dark, color = K.white, name = "KitchenArrow" })
	-- a bench and plants, so the corridor is not only a tunnel
	F.plant(cf(20.1, 0, 1.4), g, { kind = "snake", h = 1.05, pot = K.dark })
	B(g, O, { 1.5, 0.07, 0.34 }, { 24.7, 0.44, 1.37 }, C.oak, { material = "Wood", shadow = true }) for _, x in { 24.15, 25.25 } do B(g, O, { 0.05, 0.41, 0.3 }, { x, 0.205, 1.37 }, hex("#23272D")) end B(g, O, { 0.7, 0.05, 0.32 }, { 24.4, 0.5, 1.37 }, K.red, { material = "Fabric", collide = false })
	-- department board
	local db = B(g, O, { 0.9, 1.5, 0.02 }, { 25.05, 1.72, 1.19 }, hex("#23272D"), { collide = false, shadow = false, name = "Directory" })
	F.draw(db, "Back", { { 0.08, 0.05, 0.84, 0.11, text = "Where am I?", color = K.white, align = "Left" }, { 0.08, 0.18, 0.84, 0.008, bg = K.red }, { 0.08, 0.22, 0.6, 0.08, text = T.comsol, color = K.white, align = "Left" }, { 0.74, 0.225, 0.18, 0.07, bg = K.red, corner = 0.2 }, { 0.76, 0.235, 0.14, 0.05, text = "here", color = K.white },
		{ 0.08, 0.34, 0.84, 0.075, text = "< " .. rooms.CoffeeKitchen, color = hex("#C9CED4"), align = "Left", bold = false }, { 0.08, 0.45, 0.84, 0.075, text = "< " .. T.showroom, color = hex("#C9CED4"), align = "Left", bold = false }, { 0.08, 0.56, 0.84, 0.075, text = rooms.LoadingBay .. " >", color = hex("#C9CED4"), align = "Left", bold = false }, { 0.08, 0.67, 0.84, 0.075, text = "< " .. rooms.Stairs, color = hex("#C9CED4"), align = "Left", bold = false }, { 0.08, 0.85, 0.84, 0.07, text = "Still lost? Follow the coffee.", color = C.yellow, align = "Left" } })
	-- sockets (two small dots on a plate), one part each
	local function socket(x, z, ry) local p = B(g, cf(x, 0.32, z, ry), { 0.17, 0.09, 0.015 }, { 0, 0, 0 }, K.white, { collide = false, name = "Socket" }) F.draw(p, "Back", { { 0.08, 0.15, 0.36, 0.7, bg = C.steel, corner = 0.5 }, { 0.56, 0.15, 0.36, 0.7, bg = C.steel, corner = 0.5 } }) end
	socket(16.5, 1.185, 0) socket(21, 1.185, 0) socket(26, 1.185, 0) socket(16.6, 2.815, 180) socket(-5.0, -7.315, 0) socket(7.0, -3.685, 180) socket(12.4, -7.315, 0) socket(18.8, -5.485, 180) socket(34.39, 4.0, -90) socket(34.62, 7.6, 90) socket(12.915, -0.5, -90) socket(9.4, 2.985, 0) socket(11.4, 2.985, 0)
end

------------------------------------------------------------------ showroom
do
	local g = G.Showroom
	local X, Z = 7.8, 6.5
	B(g, O, { 3.7, 0.12, 2.4 }, { X, 0.06, Z }, hex("#2B2F36")) B(g, O, { 3.74, 0.03, 2.44 }, { X, 0.1, Z }, K.red, { material = "Neon", collide = false })
	local at = cf(X, 0.12, Z + 0.05, 180) -- operator side to the door
	if edesk then edesk.build(at, g, { name = "ShowDesk", status = "green" }) else kit.anchor("EdeskHook", { Id = "Showroom" }, at, g) end
	F.sign(cf(X, 2.55, 8.73, 180), g, { w = 3.2, h = 0.42, text = "One desk. All calls. Zero cable salad.", bg = K.dark, color = K.white, glow = true })
	for i, s in { { 5.98, 4.0, "7 parts", "One Lehrling. One afternoon." }, { 9.75, 6.9, "Up and down", "Better for the back than coffee." } } do
		local q = kit.group("InfoStand", g)
		B(q, O, { 0.34, 1.02, 0.34 }, { s[1], 0.51, s[2] }, hex("#F2EFE9"), { shadow = true }) B(q, O, { 0.36, 0.02, 0.36 }, { s[1], 1.03, s[2] }, K.red, { collide = false, shadow = false })
		if i == 1 then for k = 0, 6 do B(q, O, { 0.05, 0.05 + (k % 3) * 0.02, 0.05 }, { s[1] - 0.1 + (k % 3) * 0.1, 1.08, s[2] - 0.1 + math.floor(k / 3) * 0.1 }, ({ K.dark, C.steel, K.red })[k % 3 + 1], { collide = false }) end
		else B(q, O, { 0.24, 0.02, 0.14 }, { s[1], 1.2, s[2] }, K.white, { collide = false }) B(q, O, { 0.03, 0.15, 0.03 }, { s[1], 1.11, s[2] }, C.steel, { collide = false }) end
		F.sign(cf(s[1], 0.7, s[2] + (i == 1 and -0.18 or -0.18), 180), q, { w = 0.3, h = 0.2, text = s[3] .. "\n" .. s[4], bg = hex("#F2EFE9"), color = K.dark, depth = 0.01, size = 0.9 })
	end
	B(g, O, { 0.03, 2.1, 3.6 }, { 10.06, 1.75, 6.5 }, hex("#23272D"), { collide = false, shadow = false }) for i = 0, 2 do B(g, O, { 0.02, 1.9, 1.1 }, { 10.04, 1.75, 5.35 + i * 1.15 }, ({ hex("#33475C"), K.red:Lerp(K.dark, 0.12), hex("#33475C") })[i + 1], { collide = false, shadow = false, material = "Fabric", name = "FactPanel" }) end
	for _, p in g:GetChildren() do if p.Name == "FactPanel" then local i = math.round((p.CFrame.Z / kit.S - 5.35) / 1.15) + 1 F.draw(p, "Left", { { 0.08, 0.05, 0.84, 0.5, text = ({ "7", "1", "0" })[i], color = K.white }, { 0.08, 0.56, 0.84, 0.01, bg = K.white }, { 0.08, 0.6, 0.84, 0.13, text = ({ "parts", "Lehrling", "cable salad" })[i], color = K.white }, { 0.08, 0.76, 0.84, 0.14, text = ({ "that is the whole desk", "builds it in one afternoon", "we counted twice" })[i], color = hex("#D5DCE4"), bold = false } }) end end
	F.plant(cf(9.7, 0, 8.35), g, { h = 1.8, pot = K.dark }) F.plant(cf(5.95, 0, 8.4), g, { kind = "snake" })
	local st = kit.group("Info", g)
	B(st, O, { 0.4, 0.03, 0.3 }, { 9.55, 0.015, 4.4 }, C.steel, { collide = false }) B(st, O, { 0.05, 1, 0.05 }, { 9.55, 0.5, 4.4 }, C.steel, { collide = false })
	F.sign(cf(9.55, 1.15, 4.4, -90, 0) * cf(0, 0, 0, 0, -25), st, { w = 0.6, h = 0.4, text = "eDESK\nGoes up. Goes down. Please touch.", bg = K.white, size = 0.85 })
end

------------------------------------------------------------------ garderobe
do
	local g = G.Garderobe
	local cols = { K.red, hex("#2F3A4A"), C.yellow, hex("#4E7C59"), K.grey, C.sky, hex("#8A5F3C") }
	for r, z in { 4.7, 6.7 } do
		local m = kit.group("CoatRack", g)
		local R = cf(11.6, 0, z)
		for _, x in { -0.95, 0.95 } do B(m, R, { 0.05, 1.75, 0.05 }, { x, 0.87, 0 }, C.steel) B(m, R, { 0.05, 0.04, 0.6 }, { x, 0.02, 0 }, C.steel, { collide = false }) end
		B(m, R, { 1.95, 0.05, 0.05 }, { 0, 1.72, 0 }, C.steel) B(m, R, { 1.95, 0.03, 0.4 }, { 0, 1.88, 0 }, C.oak, { collide = false, material = "Wood" })
		for i = 0, 5 do
			local x, c = -0.75 + i * 0.3, cols[(i * 2 + r * 3) % 7 + 1]
			F.jacket(R * cf(x, 1.66, 0, 90 + (i % 3 - 1) * 8) * cf(0, 0, -0.07), m, c, i == 2)
		end
		F.ball(m, R, 0.24, { -0.5, 2.0, 0 }, cols[r + 1], { collide = false }) B(m, R, { 0.3, 0.14, 0.24 }, { 0.4, 1.97, 0 }, cols[r + 3], { collide = false })
	end
	for i = 0, 5 do
		local l = B(g, cf(15.6, 0, 3.6 + i * 0.5, -90), { 0.48, 1.85, 0.5 }, { 0, 0.925, 0 }, i % 2 == 0 and hex("#D5D9DE") or hex("#C4C9D0"), { name = "Locker" })
		F.draw(l, "Back", { { 0.2, 0.08, 0.6, 0.012, bg = K.dark }, { 0.2, 0.11, 0.6, 0.012, bg = K.dark }, { 0.8, 0.45, 0.08, 0.08, bg = K.dark }, { 0.3, 0.2, 0.4, 0.05, bg = K.white } })
	end
	B(g, O, { 2.4, 0.06, 0.42 }, { 13.2, 0.45, 8.45 }, C.oak, { material = "Wood" }) for _, x in { 12.2, 14.2 } do B(g, O, { 0.06, 0.42, 0.36 }, { x, 0.21, 8.45 }, C.steel) end
	for i = 0, 3 do for k = 0, 1 do B(g, O, { 0.1, 0.09, 0.28 }, { 12.5 + i * 0.45 + k * 0.13, 0.045, 8.42 }, cols[i + 1], { collide = false }) end end
	local mir = B(g, O, { 0.03, 1.7, 0.7 }, { 10.25, 1.1, 8.0 }, hex("#DDEBF2"), { collide = false }) mir.Reflectance = 0.35
	Cyl(g, O, 0.26, 0.6, { 15.45, 0.3, 7.0 }, K.dark) for i = 0, 2 do B(g, O, { 0.03, 0.8, 0.03 }, { 15.42 + i * 0.05, 0.6, 7.0 }, cols[i + 1], { rz = i * 5 - 5, collide = false }) end
	F.sign(cf(12.0, 2.35, 8.73, 180), g, { w = 1.5, h = 0.3, text = "Hang up here. Not on Trudi.", bg = K.white })
end

------------------------------------------------------------------ Com-Sol
do
	local g = G.ComSol
	F.sign(cf(22.63, 2.45, 5.9, 90), g, { w = 2.6, h = 0.55, text = T.comsol, bg = K.red, color = K.white, glow = true, name = "ComSolSign", depth = 0.05 })
	F.whiteboard(cf(22.62, 1.45, 5.9, 90), g, 2.4, 1.15, { { 0.04, 0.05, 0.28, 0.11, text = "To do", color = K.dark }, { 0.36, 0.05, 0.28, 0.11, text = "Doing", color = K.dark }, { 0.68, 0.05, 0.28, 0.11, text = "Done", color = K.dark },
		{ 0.335, 0.06, 0.004, 0.88, bg = K.grey }, { 0.66, 0.06, 0.004, 0.88, bg = K.grey }, { 0.06, 0.24, 0.11, 0.2, bg = C.yellow }, { 0.19, 0.26, 0.11, 0.2, bg = C.sky }, { 0.07, 0.5, 0.11, 0.2, bg = hex("#F49AAB") }, { 0.2, 0.52, 0.11, 0.2, bg = C.yellow }, { 0.12, 0.74, 0.11, 0.2, bg = C.sky },
		{ 0.075, 0.27, 0.08, 0.12, text = "cables" }, { 0.205, 0.29, 0.08, 0.12, text = "more cables", bold = false }, { 0.085, 0.53, 0.08, 0.12, text = "CH 8?" }, { 0.215, 0.55, 0.08, 0.12, text = "label Trudi", bold = false },
		{ 0.42, 0.26, 0.13, 0.22, bg = C.yellow }, { 0.43, 0.29, 0.11, 0.15, text = "Musterstadt" }, { 0.5, 0.55, 0.11, 0.2, bg = hex("#F49AAB") }, { 0.74, 0.28, 0.16, 0.24, bg = hex("#A9E5BF") }, { 0.75, 0.3, 0.14, 0.18, text = "coffee" },
		{ 0.37, 0.8, 0.07, 0.1, bg = hex("#2E5FB0"), corner = 0.2 }, { 0.44, 0.845, 0.08, 0.012, bg = K.dark }, { 0.52, 0.8, 0.07, 0.1, bg = K.green, corner = 0.2 }, { 0.59, 0.72, 0.06, 0.09, text = "?!", color = K.red }, { 0.7, 0.62, 0.02, 0.26, bg = K.dark }, { 0.7, 0.87, 0.24, 0.015, bg = K.dark }, { 0.74, 0.8, 0.03, 0.07, bg = K.red }, { 0.79, 0.74, 0.03, 0.13, bg = K.red }, { 0.84, 0.66, 0.03, 0.21, bg = K.red }, { 0.89, 0.6, 0.03, 0.27, bg = K.red } })
	-- jackets, bookcase, WE zone
	B(g, O, { 0.025, 0.12, 1.1 }, { 22.612, 1.83, 7.95 }, C.oak, { material = "Wood", collide = false, shadow = false })
	for i = 0, 2 do F.jacket(cf(22.62, 1.85, 7.58 + i * 0.37, 90) * cf(0, 0, 0, i * 6 - 6), g, i == 1 and hex("#5F7480") or nil, i ~= 1) end
	F.bookcase(cf(28.5, 0, 8.53, 180), g, { w = 1.25, h = 2.05 })
	F.table(cf(29.95, 0, 4.85), g, { w = 0.8, h = 1.06, round = true }) for i = 0, 2 do F.barStool(cf(29.95, 0, 4.85, 100 + i * 80) * cf(0, 0, 0.68), g, ({ K.red, hex("#5F7480"), hex("#D8B36A") })[i + 1]) end
	F.mug(cf(29.8, 1.06, 4.75), g, K.white) F.bottle(cf(30.15, 1.06, 5.0), g, K.green) local pl = B(g, O, { 0.42, 0.004, 0.3 }, { 29.98, 1.063, 4.72 }, C.paper, { ry = 15, collide = false }) F.draw(pl, "Top", { { 0.08, 0.1, 0.5, 0.35, bg = hex("#CFE3F7") }, { 0.62, 0.1, 0.3, 0.35, bg = hex("#FBD5DC") }, { 0.08, 0.6, 0.84, 0.03, bg = K.dark }, { 0.08, 0.72, 0.6, 0.03, bg = K.dark } })
	local we = B(g, O, { 0.95, 0.24, 0.02 }, { 29.95, 2.17, 4.9 }, hex("#D8B36A"), { collide = false, shadow = false }) F.draw(we, "Front", { { 0.03, 0.1, 0.94, 0.8, text = "WE zone: talking allowed" } }) F.draw(we, "Back", { { 0.03, 0.1, 0.94, 0.8, text = "WE zone: talking allowed" } })
	-- four desks, two and two face to face
	-- the desk nearest to the workbench side has your own laptop
	for i = 0, 3 do
		local x, z, ry = 26.3 + (i % 2) * 1.62, 6.42 + (i < 2 and 0.41 or -0.41), i < 2 and 0 or 180
		F.officeDesk(cf(x, 0, z, ry), g, { mug = ({ K.red, C.sky, C.yellow, K.white })[i + 1], plant = i == 1 or i == 2, laptop = i == 1, style = i, bottle = ({ C.sky, K.green, K.red, C.yellow })[i + 1], chair = ({ hex("#33383F"), hex("#33383F"), hex("#4A5C66"), hex("#33383F") })[i + 1], accent = ({ K.red, C.sky, K.green, C.yellow })[i + 1], chairTurn = ({ 14, -25, 8, 30 })[i + 1] })
	end
	B(g, O, { 3.2, 0.44, 0.035 }, { 27.11, 0.94, 6.42 }, hex("#6F8591"), { material = "Fabric", name = "Divider" }) B(g, O, { 3.24, 0.02, 0.045 }, { 27.11, 1.165, 6.42 }, C.steel, { material = "Metal", collide = false, shadow = false })
	for i, n in { { 25.75, C.yellow }, { 25.88, hex("#F49AAB") }, { 27.75, C.sky }, { 28.3, C.yellow } } do for _, q in { -1, 1 } do B(g, O, { 0.08, 0.08, 0.002 }, { n[1], 1.06 + i % 2 * 0.03, 6.42 + q * 0.019 }, n[2], { rz = i * 5 - 12, collide = false, shadow = false }) end end
	B(g, O, { 0.26, 0.4, 0.5 }, { 25.2, 0.2, 7.0 }, K.dark, { collide = false }) -- pc on the floor
	-- refund corner: the tray has been full for a while
	local rf = kit.group("RefundCorner", g)
	local Q = cf(22.86, 0, 3.75, 90) -- local X = -z, front looks to +x
	local rc = B(rf, Q, { 0.95, 0.82, 0.42 }, { 0, 0.41, 0 }, hex("#C4C9D0"), { name = "FileCabinet" })
	F.draw(rc, "Back", { { 0.02, 0.03, 0.47, 0.3, bg = hex("#DDE0E4") }, { 0.51, 0.03, 0.47, 0.3, bg = hex("#DDE0E4") }, { 0.02, 0.35, 0.47, 0.3, bg = hex("#DDE0E4") }, { 0.51, 0.35, 0.47, 0.3, bg = hex("#DDE0E4") }, { 0.02, 0.67, 0.47, 0.3, bg = hex("#DDE0E4") }, { 0.51, 0.67, 0.47, 0.3, bg = hex("#DDE0E4") },
		{ 0.17, 0.09, 0.17, 0.03, bg = K.dark }, { 0.66, 0.09, 0.17, 0.03, bg = K.dark }, { 0.17, 0.41, 0.17, 0.03, bg = K.dark }, { 0.66, 0.41, 0.17, 0.03, bg = K.dark }, { 0.17, 0.73, 0.17, 0.03, bg = K.dark }, { 0.66, 0.73, 0.17, 0.03, bg = K.dark } })
	local tray = Q * cf(-0.1, 0.82, 0.01)
	B(rf, tray, { 0.36, 0.012, 0.3 }, { 0, 0.008, 0 }, K.dark, { collide = false })
	for _, x in { -0.18, 0.18 } do B(rf, tray, { 0.01, 0.09, 0.3 }, { x, 0.05, 0 }, K.dark, { collide = false }) end
	B(rf, tray, { 0.36, 0.09, 0.01 }, { 0, 0.05, -0.15 }, K.dark, { collide = false })
	local y = 0.014
	for i = 0, 13 do
		local th = 0.022 + (i * 5 % 3) * 0.008
		B(rf, tray, { 0.3, th, 0.215 }, { ((i * 7) % 5 - 2) * 0.006 * (1 + i / 7), y + th / 2, ((i * 3) % 5 - 2) * 0.006 }, ({ C.paper, hex("#EFE6CB"), hex("#F8F5EC") })[i % 3 + 1], { ry = ((i * 11) % 7 - 3) * (1 + i * 0.35), collide = false })
		y += th
	end
	local form = B(rf, tray, { 0.3, 0.004, 0.215 }, { 0.01, y + 0.003, 0 }, C.paper, { ry = 9, collide = false })
	F.draw(form, "Top", { { 0.06, 0.08, 0.6, 0.18, text = "Refund form", align = "Left" }, { 0.06, 0.34, 0.8, 0.04, bg = K.grey }, { 0.06, 0.46, 0.8, 0.04, bg = K.grey }, { 0.06, 0.58, 0.5, 0.04, bg = K.grey }, { 0.55, 0.66, 0.4, 0.22, text = "LATER", color = K.red } })
	for _, p in { { 0.3, 0.823, 0.05, 18 }, { 0.27, 0.829, -0.04, -31 }, { -0.36, 0.823, 0.1, 40 }, { 0.12, 0.004, 0.42, 25 }, { -0.25, 0.004, 0.36, -15 }, { 0.36, 0.004, 0.31, 70 } } do
		B(rf, Q, { 0.3, 0.005, 0.215 }, { p[1], p[2], p[3] }, C.paper, { ry = p[4], collide = false })
	end
	B(rf, Q, { 0.215, 0.3, 0.004 }, { 0.12, 0.68, 0.225 }, C.paper, { rx = -4, rz = 5, collide = false }) -- one is just falling
	F.sign(Q * cf(0, 1.86, -0.24), rf, { w = 1.3, h = 0.2, text = T.refund, bg = K.dark, color = K.white, name = "RefundSign", size = 0.62 })
	F.sign(Q * cf(0, 1.67, -0.24), rf, { w = 1.3, h = 0.18, text = T.refundSub, bg = C.yellow, color = K.dark, name = "RefundStatus", size = 0.62 })
	-- workbench along the right wall, user stands on the left (-x) side
	local b = kit.group("Workbench", g)
	local W = cf(33.98, 0, 5.9, -90) -- local X = +z, local +Z = -x
	B(b, W, { 3.2, 0.06, 0.8 }, { 0, 0.9, 0 }, C.oak, { material = "Wood", shadow = true })
	for _, x in { -1.5, 0, 1.5 } do B(b, W, { 0.07, 0.87, 0.7 }, { x, 0.435, 0 }, C.steel) end
	B(b, W, { 3.0, 0.04, 0.6 }, { 0, 0.3, -0.05 }, C.steel, { collide = false })
	F.carton(W * cf(-0.8, 0.32, 0, 5), b, { 0.45, 0.28, 0.4 }, { text = "radio" }) F.carton(W * cf(0.55, 0.32, 0, -4), b, { 0.5, 0.34, 0.4 }, { text = "cables" })
	local peg = B(b, W, { 3.2, 1.15, 0.03 }, { 0, 1.72, -0.36 }, hex("#454C56"), { collide = false, name = "Pegboard" })
	F.draw(peg, "Back", (function() local d = {} for i = 0, 15 do for j = 0, 5 do table.insert(d, { 0.03 + i * 0.062, 0.08 + j * 0.16, 0.006, 0.016, bg = hex("#2A2F36") }) end end return d end)())
	-- tools on the pegboard
	local function tool(x, y, len, c, rz) B(b, W, { 0.035, len * 0.5, 0.03 }, { x, y - len * 0.25, -0.32 }, c, { rz = rz, collide = false }) B(b, W, { 0.018, len * 0.5, 0.018 }, { x, y + len * 0.25, -0.32 }, C.steel, { rz = rz, collide = false }) end
	tool(-1.4, 1.95, 0.3, K.red) tool(-1.27, 1.93, 0.26, K.red) tool(-1.14, 1.91, 0.22, C.yellow) tool(-1.0, 1.95, 0.3, C.sky) tool(-0.86, 1.95, 0.3, K.dark)
	for i = 0, 3 do B(b, W, { 0.02, 0.2, 0.2 }, { 0.75 + i * 0.24, 2.0, -0.32 }, ({ K.red, C.sky, C.yellow, K.dark })[i + 1], { shape = "Cylinder", ry = 90, collide = false }) B(b, W, { 0.024, 0.1, 0.1 }, { 0.75 + i * 0.24, 2.0, -0.32 }, hex("#454C56"), { shape = "Cylinder", ry = 90, collide = false }) end
	F.sign(W * cf(0, 2.45, -0.33), b, { w = 1.8, h = 0.24, text = "Measure twice. Drill once.", bg = K.dark, color = K.white })
	B(b, W, { 2.9, 0.03, 0.05 }, { 0, 2.27, -0.26 }, hex("#FFF6E4"), { material = "Neon", collide = false })
	-- voice units: grey box, speaker holes, display, knob, talk button
	local function voice(x, z, ry, open)
		local m = kit.group("VoiceUnit", b)
		local u = W * cf(x, 0.93, z, ry)
		local body = B(m, u, { 0.42, 0.2, 0.24 }, { 0, 0.1, 0 }, hex("#30353D"), { rx = open and 0 or -14, collide = false })
		local a = { { 0.03, 0.06, 0.94, 0.88, bg = hex("#3C434D") }, { 0.42, 0.14, 0.34, 0.36, bg = hex("#0E3B2C") }, { 0.44, 0.18, 0.3, 0.26, text = "CH 8", color = hex("#7BF5B4") }, { 0.42, 0.62, 0.1, 0.22, bg = K.green, corner = 0.2 }, { 0.54, 0.62, 0.1, 0.22, bg = C.yellow, corner = 0.2 }, { 0.66, 0.62, 0.1, 0.22, bg = K.red, corner = 0.2 }, { 0.81, 0.3, 0.13, 0.4, bg = C.steel, corner = 0.5 } }
		for i = 0, 3 do table.insert(a, { 0.08, 0.18 + i * 0.18, 0.28, 0.07, bg = K.dark, corner = 0.5 }) end
		F.draw(body, "Back", a)
		if open then B(m, u, { 0.42, 0.015, 0.24 }, { 0, 0.24, -0.16 }, hex("#30353D"), { rx = 62, collide = false }) B(m, u, { 0.36, 0.01, 0.19 }, { 0, 0.202, 0 }, hex("#1F7A4D"), { collide = false }) for i = 0, 2 do B(m, u, { 0.05, 0.03, 0.05 }, { -0.1 + i * 0.1, 0.215, 0 }, K.dark, { collide = false }) end end
	end
	voice(-1.15, 0, 0) voice(-0.6, 0, 0) voice(0.15, 0.05, 0, true)
	B(b, W, { 0.9, 0.012, 0.5 }, { 0.15, 0.937, 0.05 }, hex("#2E7D6B"), { collide = false, name = "BenchMat" })
	B(b, W, { 0.26, 0.14, 0.18 }, { 0.9, 1.0, -0.12 }, C.sky:Lerp(K.dark, 0.4), { collide = false }) B(b, W, { 0.02, 0.02, 0.24 }, { 0.85, 0.95, 0.12 }, C.yellow, { ry = 30, collide = false })
	F.monitor(W * cf(1.3, 0.93, -0.1, -18), b, { accent = K.red }) F.mug(W * cf(-1.5, 0.93, 0.22), b, C.yellow)
	Cyl(b, W, 0.3, 0.05, { 0.15, 0.62, 0.85 }, C.black, { material = "Fabric" }) Cyl(b, W, 0.06, 0.6, { 0.15, 0.3, 0.85 }, C.steel) Cyl(b, W, 0.38, 0.03, { 0.15, 0.015, 0.85 }, C.steel, { collide = false })
	-- headset wall
	local hs = kit.group("HeadsetWall", g)
	local N = cf(31.6, 0, 3.0)
	B(hs, N, { 2.9, 1.5, 0.04 }, { 0, 1.65, 0 }, K.white, { collide = false }) B(hs, N, { 2.9, 0.05, 0.05 }, { 0, 2.42, 0.01 }, K.red, { material = "Neon", collide = false })
	F.sign(N * cf(0, 2.6, 0.02), hs, { w = 1.5, h = 0.24, text = "Headsets", bg = K.dark, color = K.white })
	for r = 0, 1 do for i = 0, 5 do
		local c = N * cf(-1.17 + i * 0.47, 2.05 - r * 0.68, 0.1)
		B(hs, c, { 0.04, 0.03, 0.12 }, { 0, 0.09, -0.02 }, C.steel, { collide = false })
		B(hs, c, { 0.2, 0.025, 0.04 }, { 0, 0.12, 0 }, K.dark, { collide = false })
		for _, s in { -1, 1 } do B(hs, c, { 0.022, 0.18, 0.04 }, { s * 0.105, 0.03, 0 }, K.dark, { collide = false, rz = s * 6 }) B(hs, c, { 0.05, 0.12, 0.12 }, { s * 0.1, -0.09, 0 }, (i + r) % 3 == 0 and K.red or hex("#3B414A"), { shape = "Cylinder", collide = false }) end
		B(hs, c, { 0.15, 0.014, 0.014 }, { -0.05, -0.18, 0.07 }, K.dark, { rz = -22, ry = 20, collide = false })
	end end
	-- antennas
	local an = kit.group("Antennas", g)
	for i, p in { { 33.9, 8.2, 2.7 }, { 33.4, 8.45, 2.2 }, { 32.95, 8.35, 1.7 } } do
		local A = cf(p[1], 0, p[2])
		Cyl(an, A, 0.32, 0.06, { 0, 0.03, 0 }, K.dark) Cyl(an, A, 0.05, p[3], { 0, p[3] / 2, 0 }, i == 2 and K.white or C.steel)
		if i ~= 2 then for k = 0, 4 do B(an, A, { 0.02, 0.02, 0.56 - k * 0.07 }, { 0, p[3] - 0.15 - k * 0.2, 0 }, C.steel, { ry = 45, collide = false }) end else Cyl(an, A, 0.11, 0.9, { 0, p[3] - 0.5, 0 }, K.white) end
	end
	-- radio test rack by the window
	local rk = kit.group("TestRack", g)
	local R = cf(30.9, 0, 8.4, 180)
	B(rk, R, { 0.62, 1.7, 0.5 }, { 0, 0.85, 0 }, hex("#2A2F36"))
	for i = 0, 5 do
		local u = B(rk, R, { 0.54, 0.18, 0.03 }, { 0, 0.28 + i * 0.25, 0.26 }, i % 2 == 0 and hex("#4B535E") or C.steel, { collide = false })
		F.draw(u, "Back", { { 0.05, 0.3, 0.06, 0.35, bg = K.green }, { 0.14, 0.3, 0.06, 0.35, bg = i == 3 and K.red or K.green }, { 0.26, 0.2, 0.4, 0.55, bg = C.screen }, { 0.75, 0.2, 0.18, 0.6, bg = K.dark, corner = 0.5 } }, true)
	end
	F.sign(R * cf(0, 1.85, 0.1), rk, { w = 0.62, h = 0.2, text = "Test. Test. 1, 2.", bg = C.yellow })
	F.plant(cf(25.6, 0, 8.4), g, { kind = "monstera", h = 1.5, pot = hex("#C2703D") }) F.plant(cf(29.75, 0, 8.45), g, { kind = "snake" }) F.plant(cf(25.45, 0, 3.35), g, { h = 1.75, pot = K.dark })
	F.poster(cf(25.35, 1.75, 2.99), g, { w = 0.62, h = 0.9, title = posters[6], bg = hex("#24705A") })
	B(g, O, { 1.0, 0.75, 0.42 }, { 24.4, 0.375, 8.45 }, hex("#D5D9DE"), { name = "Cabinet" }) B(g, O, { 0.5, 0.28, 0.4 }, { 24.2, 0.89, 8.45 }, hex("#E8EAED"), { collide = false }) B(g, O, { 0.36, 0.02, 0.3 }, { 24.2, 1.0, 8.2 }, C.paper, { collide = false }) F.mug(cf(24.7, 0.75, 8.4), g, K.red)
end

------------------------------------------------------------------ garage
do
	local g = G.Garage
	-- floor marks for the van
	for _, x in { -1.6, 1.6 } do B(g, O, { 0.1, 0.008, 7.4 }, { 42 + x, 0.004, -0.6 }, C.yellow, { collide = false }) end
	B(g, O, { 3.3, 0.008, 0.1 }, { 42, 0.004, 3.1 }, C.yellow, { collide = false })
	for i = 0, 11 do B(g, O, { 0.35, 0.008, 0.16 }, { 39.95 + i * 0.373, 0.005, -7.45 }, i % 2 == 0 and C.yellow or K.dark, { collide = false, ry = 35 }) end
	local floorSign = B(g, O, { 2.4, 0.008, 0.7 }, { 42, 0.004, 3.75 }, hex("#A7ABAF"), { collide = false }) F.draw(floorSign, "Top", { { 0, 0, 1, 1, text = rooms.LoadingBay:upper(), color = K.white } })
	-- roller door
	local rd = kit.group("RollerDoor", g)
	for i = 0, 11 do B(rd, O, { 4.6, 0.235, 0.06 }, { 42, 0.12 + i * 0.245, -8 }, i % 2 == 0 and hex("#C2C7CD") or hex("#B3B9C0"), { material = "Metal" }) end
	B(rd, O, { 4.7, 0.36, 0.4 }, { 42, 3.0, -7.65 }, C.steel, { collide = false }) for _, x in { -2.36, 2.36 } do B(rd, O, { 0.12, 2.95, 0.12 }, { 42 + x, 1.47, -7.82 }, C.yellow) end
	for i = 0, 2 do B(rd, O, { 0.7, 0.3, 0.02 }, { 40.6 + i * 1.4, 1.71, -7.965 }, K.glass, { collide = false, material = "Glass", t = 0.3 }) end
	-- under the ceiling: cable trays and a sprinkler pipe
	for _, x in { 39.7, 45.6 } do B(g, O, { 0.3, 0.015, 16.4 }, { x, 2.86, 0.4 }, C.steel, { collide = false, shadow = false }) for _, q in { -0.15, 0.15 } do B(g, O, { 0.012, 0.07, 16.4 }, { x + q, 2.89, 0.4 }, C.steel, { collide = false, shadow = false }) end for k = 0, 2 do B(g, O, { 0.05, 0.04, 16.3 }, { x - 0.08 + k * 0.08, 2.89, 0.4 }, ({ K.dark, C.sky, K.red })[k + 1], { collide = false, shadow = false }) end end
	Cyl(g, cf(43.4, 2.84, 0.4, 0, 90), 0.06, 16.4, { 0, 0, 0 }, K.red, { collide = false, shadow = false }) for i = 0, 4 do Cyl(g, O, 0.05, 0.1, { 43.4, 2.78, -6 + i * 3.2 }, C.steel, { collide = false, shadow = false }) end
	-- floor: joints, green walkway to the van, tyre marks
	for i = 1, 4 do B(g, O, { 0.015, 0.003, 16.6 }, { 34.6 + i * 3.05, 0.001, 0.4 }, hex("#77797C"), { collide = false, shadow = false }) end for i = 1, 4 do B(g, O, { 15.2, 0.003, 0.015 }, { 42.2, 0.001, -8 + i * 3.4 }, hex("#77797C"), { collide = false, shadow = false }) end
	B(g, O, { 1.1, 0.005, 9.6 }, { 36.2, 0.002, 2.9 }, hex("#4C8C68"), { collide = false, shadow = false, name = "Walkway" }) for _, x in { 35.62, 36.78 } do B(g, O, { 0.06, 0.006, 9.6 }, { x, 0.002, 2.9 }, K.white, { collide = false, shadow = false }) end
	for _, x in { 41.2, 42.8 } do for i = 0, 2 do B(g, O, { 0.2, 0.003, 1.7 }, { x + i * 0.02, 0.001, -6.4 + i * 1.5 }, hex("#6E7073"), { collide = false, shadow = false, t = 0.45 }) end end
	-- shelves
	F.shelf(cf(48.6, 0, 8.4, 180), g, { w = 2.2, d = 0.6, h = 2.5, fill = true }) F.shelf(cf(46.2, 0, 8.4, 180), g, { w = 2.2, d = 0.6, h = 2.5, fill = true }) F.shelf(cf(49.45, 0, 4.6, -90), g, { w = 2.4, d = 0.6, h = 2.2, fill = true })
	-- pallets
	for i, p in { { 47.2, 5.6 }, { 48.2, -5.6 } } do
		local P = cf(p[1], 0, p[2], i == 1 and 6 or -9)
		for k = -1, 1 do B(g, P, { 1.2, 0.09, 0.09 }, { 0, 0.05, k * 0.34 }, C.card, { material = "Wood" }) end B(g, P, { 1.2, 0.04, 0.8 }, { 0, 0.115, 0 }, C.oak, { material = "WoodPlanks" })
		F.carton(P * cf(-0.28, 0.135, 0), g, { 0.55, 0.5, 0.7 }, { text = "eDESK" }) F.carton(P * cf(0.3, 0.135, 0.02, 4), g, { 0.52, 0.42, 0.66 }, { text = "this way up" }) F.carton(P * cf(-0.24, 0.635, 0, -6), g, { 0.5, 0.36, 0.5 }, { text = "2 of 7" })
	end
	-- hand truck
	local ht = cf(45.2, 0, 8.3, 180)
	for _, x in { -0.2, 0.2 } do B(g, ht, { 0.04, 1.3, 0.04 }, { x, 0.7, 0 }, K.red, { rx = 8, collide = false }) B(g, ht, { 0.06, 0.22, 0.22 }, { x * 1.2, 0.11, -0.08 }, K.dark, { shape = "Cylinder", collide = false }) end
	for i = 0, 2 do B(g, ht, { 0.4, 0.04, 0.03 }, { 0, 0.4 + i * 0.4, 0 }, K.red, { collide = false }) end B(g, ht, { 0.42, 0.02, 0.24 }, { 0, 0.04, 0.12 }, C.steel, { collide = false })
	-- job board
	local jb = kit.group("JobBoard", g)
	local J = cf(34.62, 1.65, 5.6, 90)
	B(jb, J, { 2.3, 1.35, 0.05 }, { 0, 0, 0 }, C.oak, { collide = false, material = "Wood" })
	local cork = B(jb, J, { 2.16, 1.2, 0.02 }, { 0, 0, 0.03 }, hex("#C79C68"), { collide = false, name = "Board" })
	F.draw(cork, "Back", { { 0.05, 0.04, 0.9, 0.16, text = "Außendienst", color = K.white }, { 0.05, 0.25, 0.4, 0.68, bg = K.white }, { 0.05, 0.25, 0.4, 0.14, bg = K.red }, { 0.07, 0.265, 0.36, 0.11, text = "TODAY", color = K.white },
		{ 0.07, 0.42, 0.36, 0.14, text = "Musterstadt" }, { 0.07, 0.58, 0.36, 0.2, text = "Build 1 eDESK, plug it in, test call", bold = false }, { 0.07, 0.81, 0.36, 0.09, text = "bring: tools, snacks", color = K.grey, bold = false },
		{ 0.52, 0.27, 0.2, 0.3, bg = C.yellow }, { 0.53, 0.3, 0.18, 0.22, text = "Who has the 10 mm key?" }, { 0.75, 0.3, 0.2, 0.28, bg = C.sky }, { 0.76, 0.33, 0.18, 0.2, text = "Van radio: only Schlager" }, { 0.55, 0.64, 0.38, 0.27, bg = hex("#F6F1E4") }, { 0.57, 0.67, 0.34, 0.2, text = "Lost: one cable. Found: 400 cables.", bold = false } })
	F.sign(cf(34.62, 2.55, 5.6, 90), jb, { w = 2.3, h = 0.32, text = "Jobs", bg = K.red, color = K.white, glow = true })
	F.shelf(cf(43.9, 0, 8.4, 180), g, { w = 2.0, d = 0.6, h = 2.2, fill = true })
	-- wheel stops, cable drums, tool trolley, traffic cones, drain
	for _, x in { 41.2, 42.8 } do B(g, O, { 0.55, 0.12, 0.16 }, { x, 0.06, 2.85 }, K.dark, { collide = false }) B(g, O, { 0.12, 0.122, 0.162 }, { x - 0.15, 0.061, 2.85 }, C.yellow, { collide = false }) B(g, O, { 0.12, 0.122, 0.162 }, { x + 0.15, 0.061, 2.85 }, C.yellow, { collide = false }) end
	B(g, O, { 5.4, 0.006, 0.18 }, { 42, 0.003, -6.7 }, hex("#3B3E42"), { collide = false, shadow = false }) for i = 0, 26 do B(g, O, { 0.03, 0.008, 0.15 }, { 39.4 + i * 0.2, 0.004, -6.7 }, hex("#8C939C"), { collide = false, shadow = false }) end
	for i = 0, 1 do local q = cf(38.4 + i * 0.95, 0, -7.35, 20 + i * 30) for _, sx in { -0.22, 0.22 } do B(g, q, { 0.04, 0.66, 0.66 }, { sx, 0.33, 0 }, C.oak, { shape = "Cylinder", material = "Wood" }) end B(g, q, { 0.4, 0.5, 0.5 }, { 0, 0.33, 0 }, i == 0 and K.red or hex("#23272D"), { shape = "Cylinder", collide = false }) for k = -3, 3 do B(g, q, { 0.012, 0.505, 0.505 }, { k * 0.052, 0.33, 0 }, i == 0 and K.red:Lerp(K.dark, 0.35) or K.grey, { shape = "Cylinder", collide = false, shadow = false }) end end
	for _, p in { { 39.7, 3.6 }, { 44.3, 3.6 } } do B(g, O, { 0.34, 0.03, 0.34 }, { p[1], 0.015, p[2] }, K.dark, { collide = false }) for k = 0, 5 do Cyl(g, O, 0.25 - k * 0.036, 0.085, { p[1], 0.07 + k * 0.08, p[2] }, k % 2 == 1 and K.white or hex("#F0641E"), { collide = false }) end end
	do
		local q = cf(48.9, 0, 1.55, -80)
		local tr = B(g, q, { 0.7, 0.72, 0.42 }, { 0, 0.5, 0 }, K.red) F.draw(tr, "Back", (function() local d = {} for i = 0, 4 do table.insert(d, { 0.04, 0.04 + i * 0.19, 0.92, 0.16, bg = K.red:Lerp(K.white, 0.12) }) table.insert(d, { 0.2, 0.06 + i * 0.19, 0.6, 0.03, bg = C.steel }) end return d end)())
		B(g, q, { 0.74, 0.04, 0.46 }, { 0, 0.88, 0 }, K.dark, { collide = false }) for _, sx in { -0.28, 0.28 } do for _, sz in { -0.15, 0.15 } do B(g, q, { 0.05, 0.13, 0.13 }, { sx, 0.065, sz }, K.dark, { shape = "Cylinder", collide = false }) end end
		B(g, q, { 0.3, 0.05, 0.05 }, { -0.1, 0.93, 0.05 }, C.steel, { collide = false, material = "Metal", ry = 25 }) B(g, q, { 0.16, 0.12, 0.1 }, { 0.2, 0.96, -0.05 }, C.yellow, { collide = false })
	end
	-- IT-Sol field office: server rack with open door, folding table, cables
	local it = kit.group("FieldOffice", g)
	local R = cf(35.15, 0, -5.6, 90)
	for _, x in { -0.36, 0.36 } do B(it, R, { 0.05, 2.0, 0.8 }, { x, 1.0, 0 }, hex("#22262C")) end
	B(it, R, { 0.77, 0.05, 0.8 }, { 0, 2.0, 0 }, hex("#22262C")) B(it, R, { 0.72, 1.95, 0.04 }, { 0, 1.0, -0.38 }, hex("#15181C")) B(it, R, { 0.77, 0.08, 0.8 }, { 0, 0.04, 0 }, hex("#22262C"))
	for i = 0, 8 do
		local s = B(it, R, { 0.66, 0.14, 0.62 }, { 0, 0.2 + i * 0.195, i == 5 and 0.2 or 0.02 }, i % 3 == 1 and C.steel or hex("#3D444E"), { collide = false })
		local a = { { 0.03, 0.25, 0.03, 0.4, bg = K.green }, { 0.08, 0.25, 0.03, 0.4, bg = i == 5 and K.red or K.green } }
		for k = 0, 7 do table.insert(a, { 0.2 + k * 0.095, 0.25, 0.075, 0.5, bg = K.dark }) end
		F.draw(s, "Back", a, true)
	end
	for i = 0, 6 do B(it, R, { 0.018, 0.22 + (i % 3) * 0.2, 0.018 }, { -0.22 + i * 0.075, 0.55 + (i % 4) * 0.3, 0.37 }, ({ K.red, C.sky, C.yellow, K.green })[i % 4 + 1], { rz = (i % 3 - 1) * 14, collide = false }) end
	B(it, R, { 0.04, 1.95, 0.76 }, { 0.42, 1.0, 0.78 }, hex("#2B3037"), { ry = 12, collide = false }) -- open door
	F.sign(cf(34.64, 2.6, -4.9, 90), it, { w = 2.6, h = 0.42, text = T.goblin, bg = hex("#24705A"), color = K.white, glow = true, name = "GoblinSign" })
	F.table(cf(35.05, 0, -3.8, 90), it, { w = 1.3, d = 0.65, h = 0.62, top = hex("#D9C6A0") })
	F.monitor(cf(34.95, 0.62, -3.6, 80), it, { art = { { 0, 0, 1, 1, bg = hex("#07130C") }, { 0.05, 0.08, 0.7, 0.14, text = "> fix everything", color = hex("#69F29B"), align = "Left" }, { 0.05, 0.28, 0.5, 0.14, text = "ok", color = hex("#69F29B"), align = "Left" }, { 0.05, 0.48, 0.8, 0.14, text = "> eat biscuit", color = hex("#69F29B"), align = "Left" } } })
	B(it, O, { 0.14, 0.018, 0.4 }, { 35.2, 0.63, -3.6 }, C.black, { collide = false }) F.mug(cf(35.15, 0.62, -4.15), it, K.green)
	for i = 0, 2 do Cyl(it, O, 0.066, 0.15, { 34.85 + i * 0.08, 0.7, -4.3 + (i % 2) * 0.08 }, i == 1 and K.red or C.sky, { collide = false }) end
	Cyl(it, O, 0.36, 0.4, { 35.75, 0.2, -3.6 }, hex("#8A5F3C"), { material = "Wood" }) -- small stool
	for i = 0, 2 do Cyl(it, O, 0.42 - i * 0.02, 0.05, { 36.0 + i * 0.03, 0.03 + i * 0.05, -6.9 }, ({ K.red, C.sky, K.dark })[i + 1], { collide = false }) end
	F.poster(cf(34.63, 1.55, -2.55, 90), it, { w = 0.7, h = 0.9, title = "Did you turn it off and on?", sub = "Yes. No. Do it again.", bg = hex("#24705A") })
	F.carton(cf(35.1, 0, -7.35, 20), it, { 0.5, 0.36, 0.45 }, { text = "parts" }) F.carton(cf(35.12, 0.36, -7.35, 5), it, { 0.42, 0.3, 0.4 }, { text = "more parts" })
	-- tool wall and bench on the right
	B(g, O, { 0.7, 0.06, 2.6 }, { 49.45, 0.9, -1.2 }, C.oak, { material = "Wood" }) for _, z in { -2.4, 0 } do B(g, O, { 0.6, 0.87, 0.07 }, { 49.45, 0.435, z }, C.steel) end
	B(g, O, { 0.04, 0.8, 2.4 }, { 49.82, 1.42, -1.2 }, hex("#454C56"), { collide = false }) for i = 0, 7 do B(g, O, { 0.03, 0.2 + (i % 3) * 0.1, 0.05 }, { 49.78, 1.45, -2.2 + i * 0.28 }, ({ K.red, C.yellow, C.steel })[i % 3 + 1], { collide = false }) end
	B(g, O, { 0.3, 0.24, 0.5 }, { 49.4, 1.05, -0.6 }, K.red, { collide = false }) B(g, O, { 0.04, 0.03, 0.2 }, { 49.4, 1.19, -0.6 }, K.dark, { collide = false })
	for i = 0, 2 do Cyl(g, O, 0.66, 0.2, { 49.4, 0.1 + i * 0.21, -7.2 }, K.dark) Cyl(g, O, 0.36, 0.205, { 49.4, 0.1 + i * 0.21, -7.2 }, C.steel, { collide = false }) end
	B(g, O, { 3.6, 1.15, 0.03 }, { 42, 1.92, 8.73 }, K.white, { collide = false, shadow = false, name = "GarageSign" })
	logo.full(cf(42, 1.92, 8.7, 180), 0.95, g)
	F.poster(cf(39.2, 1.7, 8.73, 180), g, { w = 0.9, h = 1.2, title = "Loading order: desk, tools, snacks.", sub = "Snacks first is also fine.", bg = hex("#2F3A4A") })
end

------------------------------------------------------------------ outside (simple, another team replaces this folder)
do
	local g = G.Outside
	slab(g, -40, -40, 75, 40, -0.16, 0.6, hex("#6FA35A"), "Grass", "Grass")
	slab(g, -14, -3, 5.4, 12, -0.02, 0.4, hex("#B4B6B8"), "Pavement", "Forecourt")
	for i = 0, 3 do local x = -9.35 + i * 0.75 local z = (x + 9.5) / 2.7 * 12.4 - 3.4 if i > 0 then Cyl(g, O, 0.28, 3.2, { x, 1.6, z }, K.white) end end
	slab(g, -7.4, -5.6, -0.9, -3, -0.02, 0.06, hex("#B4B6B8"), "Pavement", "Forecourt")
	-- name pillar
	local P = cf(-5.4, -0.02, 6.6, -20)
	B(g, P, { 0.9, 2.6, 0.24 }, { 0, 1.3, 0 }, K.white) B(g, P, { 0.92, 0.12, 0.26 }, { 0, 0.06, 0 }, K.dark, { collide = false }) B(g, P, { 0.07, 2.6, 0.26 }, { -0.42, 1.3, 0 }, K.red, { collide = false })
	logo.mark(P * cf(0.03, 2.05, 0.13), 0.6, g)
	F.sign(P * cf(0.03, 1.35, 0.13), g, { w = 0.7, h = 0.5, text = "EF1", bg = K.white, depth = 0.02 })
	-- bench, flags, planters
	local N = cf(3.4, -0.02, 4.6, 200)
	for i = 0, 2 do B(g, N, { 1.7, 0.05, 0.13 }, { 0, 0.45, -0.15 + i * 0.15 }, C.oak, { material = "Wood", shadow = true }) end for _, x in { -0.65, 0.65 } do B(g, N, { 0.07, 0.43, 0.42 }, { x, 0.21, 0 }, K.dark) end
	for i, x in { -10.6, -11.8 } do
		Cyl(g, O, 0.09, 6.5, { x, 3.25, 7.5 }, C.steel) B(g, O, { 0.95, 2.3, 0.03 }, { x + 0.53, 5.2, 7.5 }, K.white, { collide = false, name = "Flag" })
		logo.mark(cf(x + 0.53, 5.75, 7.5), 0.66, g, { depth = 0.05 }) -- goes through the cloth, so it shows on both sides
	end
	for _, p in { { -2.6, 1.2 }, { 2.6, 3.0 } } do B(g, O, { 0.6, 0.5, 0.6 }, { p[1], 0.23, p[2] }, K.dark) B(g, O, { 0.64, 0.05, 0.64 }, { p[1], 0.46, p[2] }, hex("#59616C"), { collide = false }) for i = 0, 22 do F.oval(g, cf(p[1], 0.5, p[2], i * 137.5), { 0.3, 0.3, 0.34 }, { 0, 0.08 + (i % 6) * 0.1, 0.24 - math.abs((i % 6) - 2) * 0.045 }, ({ hex("#3F7A40"), hex("#4F8D48"), hex("#33663A") })[i % 3 + 1], { material = "LeafyGrass", rx = i * 20, shadow = i % 3 == 0 }) end end
	-- upper floors over the solid part of the house: white bands, dark window bands, roof edge
	local fc = kit.group("Facade", g)
	local function storey(x1, z1, x2, z2, y)
		local x, z, w, d = (x1 + x2) / 2, (z1 + z2) / 2, x2 - x1, z2 - z1
		B(fc, O, { w, 0.95, d }, { x, y + 0.475, z }, hex("#EFEDE8"), { material = "Plaster" }) B(fc, O, { w - 0.24, 1.75, d - 0.24 }, { x, y + 1.82, z }, hex("#5E7A8E"), { name = "WindowBand" }).Reflectance = 0.2
		B(fc, O, { w, 0.75, d }, { x, y + 3.07, z }, hex("#EFEDE8"), { material = "Plaster" }) B(fc, O, { w + 0.12, 0.1, d + 0.12 }, { x, y + 3.5, z }, hex("#3B3E42"), {})
		for _, s in { { "x", z2 - 0.09 }, { "x", z1 + 0.09 }, { "z", x1 + 0.09 }, { "z", x2 - 0.09 } } do
			local len = s[1] == "x" and w or d
			local n = math.floor(len / 1.5)
			for i = 0, n do local t = -len / 2 + 0.05 + i * (len - 0.1) / n B(fc, O, { 0.07, 1.75, 0.07 }, { s[1] == "x" and x + t or s[2], y + 1.82, s[1] == "x" and s[2] or z + t }, hex("#DADDE1"), { shadow = false }) end
		end
	end
	storey(5.75, -13.1, 30.5, 9.0, 3.42) storey(-6.7, -14.1, 5.7, -7.6, 3.42)
	B(fc, O, { 0.1, 0.34, 9 }, { -6.85, 3.45, 0.1 }, hex("#3B3E42"), { shadow = false }) B(fc, O, { 13.6, 0.34, 0.1 }, { -1.05, 3.3, 4.64 }, hex("#3B3E42"), { collide = false, shadow = false }) B(fc, O, { 12.3, 0.02, 0.06 }, { -1.2, 3.17, 4.5 }, hex("#FFE9C4"), { material = "Neon", collide = false, shadow = false })
	logo.full(cf(5.72, 6.5, 5.6, -90), 0.56, fc)
	for i = 0, 3 do for _, z in { 1.6, 3.6 } do Cyl(fc, O, 0.2, 0.02, { -5.6 + i * 2.2, 3.192, z }, hex("#FFE9C4"), { material = "Neon", collide = false, shadow = false }) end end
	-- clipped hedge in a long planter, bollard lamps along the way
	B(fc, O, { 3.4, 0.45, 0.6 }, { -11.6, 0.2, 2.2 }, hex("#4B4F54"), { shadow = true }) for i = 0, 8 do F.oval(fc, O, { 0.62, 0.62, 0.62 }, { -13.05 + i * 0.36, 0.62, 2.2 }, ({ hex("#3F7A40"), hex("#4F8D48"), hex("#33663A") })[i % 3 + 1], { material = "LeafyGrass", ry = i * 50, rx = i * 30, shadow = true }) end
	for i = 0, 3 do local x = -8.6 + i * 3.2 Cyl(fc, O, 0.12, 0.8, { x, 0.38, 9.6 }, hex("#3B3E42"), {}) Cyl(fc, O, 0.122, 0.07, { x, 0.7, 9.6 }, hex("#FFE9C4"), { material = "Neon", collide = false, shadow = false }) end
	-- lawn, trees, Alps in three layers
	local land = kit.group("Landscape", g)
	slab(land, -260, -260, 300, 260, -0.3, 0.6, hex("#7FA65E"), "Grass", "Meadow")
	local function tree(x, z, h, i)
		local q = cf(x, -0.15, z, i * 50)
		Cyl(land, q, 0.26, h * 0.5, { 0, h * 0.25, 0 }, hex("#6E5540"), { material = "Wood", collide = false })
		for k = 0, 11 do local a = k * 137.5 local rr = k == 0 and 0 or h * 0.16 F.oval(land, q, { h * (0.34 - k % 3 * 0.04), h * 0.27, h * 0.3 }, { math.cos(math.rad(a)) * rr, h * (0.48 + (k % 5) * 0.1), math.sin(math.rad(a)) * rr }, ({ hex("#4F7F3D"), hex("#5E9146"), hex("#426F38") })[(k + i) % 3 + 1], { material = "LeafyGrass", shadow = k < 5, ry = a, rz = 12 }) end
	end
	local function spruce(x, z, h, i)
		local q = cf(x, -0.15, z, i * 33)
		Cyl(land, q, 0.24, h * 0.3, { 0, h * 0.15, 0 }, hex("#5E4938"), { collide = false })
		for k = 0, 6 do local d = h * (0.42 - k * 0.052) Cyl(land, q, d, h * 0.07, { 0, h * (0.2 + k * 0.115), 0 }, hex("#2F5A3A"), { material = "LeafyGrass", collide = false, shadow = true }) Cyl(land, q, d * 0.72, h * 0.06, { 0, h * (0.26 + k * 0.115), 0 }, hex("#386844"), { material = "LeafyGrass", collide = false, shadow = false }) end
	end
	for i, p in { { -17, -8, 7 }, { -20, 4, 8 }, { -18, 15, 6.5 }, { 12, 19, 7 }, { 27.5, 21, 8 }, { 40, 20, 7 }, { 3, -21, 7 }, { 19, -20, 7.5 }, { 36, -20, 7 }, { 58, 2, 7 }, { -9, -23, 6.5 } } do tree(p[1], p[2], p[3], i) end
	for i, p in { { -23, -14, 9 }, { 7, 27, 10 }, { 21, 28, 11 }, { 34, 27, 9 }, { 11, -26, 10 }, { 28, -27, 11 }, { 60, 13, 9 }, { -27, 12, 10 } } do spruce(p[1], p[2], p[3], i) end
	for layer, L in { { 215, 40, 62, "#A9BDCE", 26 }, { 170, 24, 40, "#7F9AA9", 26 }, { 130, 9, 18, "#56775F", 30 } } do
		for i = 0, L[5] - 1 do
			local a = i * 360 / L[5] + layer * 5
			local k = (i * 7 + layer * 3) % 5 / 4
			local h, w = L[2] + (L[3] - L[2]) * k, 2 * math.pi * L[1] / L[5] * (0.95 + 0.25 * ((i * 3) % 4) / 3)
			local q = cf(18, 0, 0, a) * cf(0, 0, -L[1] + ((i * 5) % 7) * 1.5)
			for _, s in { -1, 1 } do
				local peak = q * cf((i % 3 - 1) * w * 0.12, 0, 0)
				kit.part({ class = "WedgePart", name = "Mountain", size = { 10, h, w * 0.72 }, cf = peak * cf(s * w * 0.36, h / 2 - 1, 0, s == 1 and -90 or 90), color = hex(L[4]):Lerp(K.dark, s == 1 and 0.1 or 0), material = layer == 3 and "Grass" or "Rock", collide = false, shadow = false, parent = land })
				if layer < 3 and k > 0.2 then local c = 0.3 kit.part({ class = "WedgePart", name = "Snow", size = { 12, h * c, w * 0.72 * c }, cf = peak * cf(s * w * 0.36 * c, h - 1 - h * c / 2 + 0.05, 0, s == 1 and -90 or 90), color = hex("#F2F6FA"):Lerp(hex("#A9BDCE"), s == 1 and 0.35 or 0.1), material = "Snow", collide = false, shadow = false, parent = land }) end
			end
		end
	end

	-- Jause corner in the sun
	do
		local J = cf(3.2, -0.02, 8.6, 15)
		F.table(J, g, { w = 0.9, h = 0.74, round = true }) F.chair(J * cf(-0.85, 0, 0.1, -90), g, { color = K.red }) F.chair(J * cf(0.8, 0, -0.3, 70), g, { color = hex("#5F7480") }) F.mug(J * cf(0.15, 0.74, 0.1), g, K.white)
		Cyl(g, J, 0.05, 2.5, { 0, 1.25, 0 }, C.oak, { material = "Wood" }) for i = 0, 7 do B(g, J * cf(0, 2.4, 0, i * 45), { 1.02, 0.02, 1.25 }, { 0, -0.2, 0.6 }, i % 2 == 0 and K.red or hex("#F2EFE9"), { rx = 18, collide = false, shadow = true, material = "Fabric" }) end
	end
	-- invisible border
	local function border(x1, z1, x2, z2)
		B(g, cf((x1 + x2) / 2, 5, (z1 + z2) / 2), { math.max(0.5, x2 - x1), 12, math.max(0.5, z2 - z1) }, { 0, 0, 0 }, K.white, { t = 1, shadow = false, name = "Border" })
	end
	border(-15, -14, -15, 12.6) border(-15, 12.6, 6.5, 12.6) border(6.2, 9, 6.2, 12.6) border(-15, -14, -11.8, -14)
end

------------------------------------------------------------------ anchors
do
	local a = G.Anchors
	local function way(id, x, z) kit.anchor("Waypoint", { Id = id }, cf(x, 0.15, z), a) end
	way("FrontDesk", -0.4, -4.5) way("TimeClock", 4.1, -0.9) way("ComSol", 24, 4.5) way("ComSolBench", 32.7, 5.7) way("CoffeeKitchen", 11.55, -2.3) way("LoadingBay", 36, 5.6) way("Lift", 9, 2.1)
	local function interact(action, x, y, z) kit.anchor("Interact", { Action = action, Prompt = action }, cf(x, y, z), a) end
	interact("Talk:FrontDesk", -0.4, 1.45, -5.45) interact("Talk:ComSolLead", 23.7, 1.3, 5.75) interact("TimeClock", 4.88, 1.35, -1.28) interact("DeskFit", 33.7, 1.25, 5.75) interact("HearFlurfunk", 12.3, 1.35, -2.3) interact("AcceptTrip", 34.85, 1.5, 5.6) interact("LockLaptop", 28.28, 1.05, 6.9) interact("Lift", 9.7, 1.25, 1.45)
	local function npc(id, x, z, ry) kit.anchor("NPC", { Id = id }, cf(x, 0, z, ry), a) end -- looks to local -Z
	npc("FrontDesk", -0.4, -6.5, 180) npc("ComSolLead", 23.5, 6.1, -10) npc("Colleague1", 12.35, -3.2, 170) npc("Colleague2", 12.35, -1.4, 10) npc("GoblinHero", 36.35, -5.2, -135)
	kit.anchor("Spawn", { Id = "EF1" }, cf(-3.6, 0.1, 3.6, -45), a)
	for i, q in { { 2.16, 0.32, -10.61 }, { 34.08, 1.05, 1.5 }, { 9.1, 0.37, 6.98 }, { -9.2, 0.25, -9.1 } } do kit.anchor("LostSpot", { Id = "EF1" .. i }, cf(q[1], q[2], q[3]), a, { 0.5, 0.5, 0.5 }) end -- places of lost things
	local s = kit.part({ class = "SpawnLocation", name = "SpawnLocation", size = { 1.6, 0.03, 1.6 }, cf = cf(-3.6, 0, 3.6, -45), color = hex("#B4B6B8"), material = "Pavement", collide = false, shadow = false, parent = a })
	s.Neutral = true s.Duration = 0
	local function amb(id, x1, z1, x2, z2, y) kit.anchor("Ambience", { Id = id }, cf((x1 + x2) / 2, (y or 3.2) / 2, (z1 + z2) / 2), a, { x2 - x1, y or 3.2, z2 - z1 }) end
	amb("Lobby", -11, -11.6, 10, 2.9) amb("Office", 10.1, 1.1, 34.5, 8.9) amb("Office", 8.2, -7.4, 20.4, -5.4) amb("Kitchen", 10.1, -5.4, 13, 1.1) amb("Garage", 34.6, -8, 50, 8.9) amb("Outside", -15, 2.9, 5.4, 12.6, 6)
end

for _, d in root:GetDescendants() do if d:IsA("BasePart") and d.Transparency >= 0.99 then d.CanQuery = false end end
kit.save(root, "assets/maps/EF1.rbxm")
local n = 0
for _, d in root:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
print("EF1 written, parts: " .. n)
