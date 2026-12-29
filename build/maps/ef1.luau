-- EF1 ground floor, first playable version. Run in the project folder: lune run build/maps/ef1.luau
-- Meters, origin = middle of the entrance door, +X right, +Z down on the plan (towards the street), floor top y = 0.
local fs = require("@lune/fs")
local kit = require("../lib/kit")
local F = require("../lib/furniture")
local Text = require("../../src/shared/Text")
local logo = if fs.isFile("build/lib/logo.luau") then require("../lib/logo") else nil
local edesk = if fs.isFile("build/lib/edesk.luau") then require("../lib/edesk") else nil
local roblox = kit.roblox
local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local cf, K, C, B, Cyl = kit.cf, kit.colors, F.colors, F.box, F.cyl
local hex = Color3.fromHex
local O = cf(0, 0, 0)
local rooms, posters = Text.signs.rooms, Text.signs.posters

-- Words that only exist as signs in this map
local T = {
	brand = "eurofunk", claim = "Creating safety by technology.", desk = rooms.FrontDesk, comsol = "Com-Sol",
	cup1 = "Salzburg Company\nof the Year 2017", cup2 = "Training Company\nof the Year 2017",
	flurfunk = "Flurfunk", flurfunkSub = "100% coverage, 0% encryption", up = "EF1 upstairs: coming soon", goblin = "IT-Sol field office",
	betr = "Betriebsärztin", s1 = "Schulung 1", s2 = "Schulung 2", s3 = "Schulung 3", wc = rooms.Toilet, stairs = rooms.Stairs,
	kitchen = rooms.CoffeeKitchen, showroom = "Showroom", garderobe = "Garderobe", garage = "Garage / " .. rooms.LoadingBay, lift = "Lift",
	price = "Machine: 9.499 €   Beans: 1,99 €", laptop = "Laptop offen?\nLeberkäsjause!", refund = "Refund forms (Berufsschule)", refundSub = "in review since 1969",
}

local root = kit.group("EF1", nil)
local G = {}
for _, n in { "Floor", "Walls", "Doors", "Ceiling", "Lobby", "Lounge", "Schulung1", "Stairs", "Kitchen", "Corridors", "Showroom", "Garderobe", "ComSol", "Garage", "Outside", "Anchors" } do
	G[n] = kit.group(n, root)
end
local H, WALL, INNER = 3.2, hex("#F1F2F4"), 0.15
local FLOORC = hex("#C9CCD0")
local function rgb(s) return hex(s) end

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
	slab(f, -12.6, -14.6, 50.6, 9.3, -0.08, 0.5, hex("#9A9DA1"), "Concrete", "Foundation")
	local function lob(x1, z1, x2, z2) slab(f, x1, z1, x2, z2, 0, 0.1, FLOORC) end
	local function lt(a, b, c) tri(f, a, b, c, 0, 0.1, FLOORC) end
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
	-- "follow the red line": entrance to Com-Sol
	local function line(x1, z1, x2, z2)
		local dx, dz = x2 - x1, z2 - z1
		B(f, cf((x1 + x2) / 2, 0.004, (z1 + z2) / 2, math.deg(math.atan2(-dz, dx))), { math.sqrt(dx * dx + dz * dz) + 0.08, 0.008, 0.08 }, { 0, 0, 0 }, K.red, { collide = false, shadow = false, name = "RedLine" })
	end
	line(2.1, -2.1, 4.75, 0.55) line(4.75, 0.55, 6.2, 2.0) line(6.2, 2.0, 24, 2.0) line(24, 2.0, 24, 2.75)
	line(2.1, -2.1, -0.4, -4.6)
end

------------------------------------------------------------------ doors
-- fr: frame CFrame in the middle of the opening on the floor, local X along the wall. o: w, id, glass, locked, hinge(-1/1), open (degrees)
local LEAF_ART = {
	{ 0.86, 0.47, 0.1, 0.012, bg = K.dark }, { 0.915, 0.45, 0.05, 0.1, bg = C.steel },
}
local function flip(items)
	local r = {}
	for i, it in items do r[i] = table.clone(it) r[i][1] = 1 - it[1] - it[3] end
	return r
end
local function leaf(m, fr, x, w, o)
	local hinge = o.hinge or -1
	local h = 2.2
	local p = B(m, fr, { w, h - 0.02, o.glass and 0.04 or 0.055 }, { x, h / 2, 0 }, o.glass and K.glass or (o.color or hex("#C9A272")),
		{ name = "Leaf", material = o.glass and "Glass" or (o.color and "SmoothPlastic" or "Wood"), t = o.glass and 0.55 or 0, collide = o.locked == true, shadow = false })
	p.PivotOffset = CFrame.new(hinge * w / 2 * kit.S, 0, 0)
	m.PrimaryPart = p
	local art = table.clone(LEAF_ART)
	if o.glass then art = { { 0, 0, 1, 0.018, bg = K.dark }, { 0, 0.975, 1, 0.025, bg = K.dark }, { 0, 0, 0.03, 1, bg = K.dark }, { 0.97, 0, 0.03, 1, bg = K.dark }, { 0.03, 0.5, 0.94, 0.02, bg = K.red }, { 0.88, 0.4, 0.03, 0.22, bg = C.steel } }
	elseif o.locked ~= true then table.insert(art, 1, { 0.12, 0.1, 0.16, 0.6, bg = hex("#BFD9E4") }) end
	-- Back face: local -X is on the left when you look at it from +Z; hinge -1 means handle on the right
	F.draw(p, "Back", hinge == -1 and art or flip(art))
	F.draw(p, "Front", hinge == -1 and flip(art) or art)
	return p
end
local function doorFrame(m, fr, w, color)
	for _, s in { -1, 1 } do B(m, fr, { 0.06, 2.26, INNER + 0.05 }, { s * (w / 2 + 0.03), 1.13, 0 }, color, { shadow = false }) end
	B(m, fr, { w, 0.06, INNER + 0.05 }, { 0, 2.23, 0 }, color, { shadow = false, collide = false })
end
local function door(fr, o)
	local m = kit.group((o.locked and "Locked_" or "Door_") .. o.id, G.Doors)
	doorFrame(m, fr, o.w, o.frame or hex("#7B828B"))
	local p = leaf(m, fr, 0, o.w - 0.02, o)
	if o.locked then
		p:AddTag("LockedDoor") p:SetAttribute("Room", o.id)
	else
		m:AddTag("Door") m:SetAttribute("Id", o.id) m:SetAttribute("OpenAngle", o.open or 90)
	end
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
		if y1 == 0 then B(g, fr, { b - a - 0.02, 0.09, t + 0.03 }, { (a + b) / 2, 0.045, 0 }, hex("#6E757E"), { name = "Skirting", collide = false }) end
	end
	local ext = t / 2 - 0.012
	local at = -ext
	for _, op in ops do
		local w = op.kind == "door" and op.w + 0.12 or op.w
		local a, b = op.pos - w / 2, op.pos + w / 2
		piece(at, a, 0, H)
		local mid = fr * cf(op.pos, 0, 0)
		if op.kind == "door" then
			piece(a, b, 2.26, H)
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
			for _, y in { s, top } do B(g, mid, { w, 0.06, t + 0.06 }, { 0, y, 0 }, K.dark, { shadow = false }) end
			local n = math.max(1, math.floor(w / 1.4 + 0.5))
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
	B(g, fr, { len, 0.05, 0.05 }, { len / 2, 1.05, 0 }, K.red, { collide = false, t = 0.15, shadow = false })
	local n = math.max(1, math.floor(len / 1.15 + 0.5))
	for i = 0, n do Cyl(g, fr, 0.08, H - 0.1, { i * len / n, H / 2, 0 }, K.dark, { shadow = false }) end
end

local OUT = 0.3
-- outer shell
wall(-11.8, -14, 1.2, -14, { t = OUT, ops = { { at = -2.2, w = 4.2, kind = "window" }, { at = -7.2, w = 1.6, kind = "window", sill = 1.6 } } })
wall(1.2, -11.6, 10.1, -11.6, { t = OUT, ops = { { at = 4.7, w = 5.6, kind = "window", sill = 0.45, top = 2.75 } } })
wall(10.1, -13, 20.4, -13, { t = OUT, ops = { { at = 15.2, w = 7, kind = "window" } } })
wall(20.4, -9.1, 30.4, -9.1, { t = OUT, ops = { { at = 25.4, w = 7, kind = "window" } } })
wall(20.4, -13, 20.4, -9.1, { t = OUT })
wall(30.4, -9.1, 30.4, -8, { t = OUT })
wall(30.4, -8, 50, -8, { t = OUT, ops = { { at = 42, w = 4.6, kind = "gap", top = 2.95 } } })
wall(50, -8, 50, 8.9, { t = OUT, ops = { { at = 0, w = 5.6, kind = "window", sill = 1.9, top = 2.8 } } })
wall(5.5, 8.9, 50, 8.9, { t = OUT, ops = { { at = 13, w = 2.8, kind = "window", sill = 1.7 }, { at = 19, w = 1.4, kind = "window" }, { at = 25.6, w = 4.2, kind = "window" }, { at = 31, w = 3.4, kind = "window" } } })
wall(5.5, 2.75, 5.5, 8.9, { t = OUT, ops = { { at = 5.95, w = 4.6, kind = "window", sill = 0.3, top = 2.8 } } })
wall(-11.8, -14, -9.5, -3.4, { t = OUT, ops = { { at = -6.4, w = 3.2, kind = "window", sill = 0.5, top = 2.7 } } })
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
	{ at = 9, w = 1.1, kind = "door", id = "Lift", locked = true, color = C.steel, sign = T.lift },
	{ at = 11.8, w = 1.2, kind = "door", id = "KitchenSouth", sign = T.kitchen, open = 90 },
	{ at = 14.4, w = 1.1, kind = "door", id = "WC", locked = true, sign = T.wc } } })
wall(5.5, 2.9, 34.6, 2.9, { ops = {
	{ at = 6.3, w = 1, kind = "window", sill = 0.4, top = 2.6 },
	{ at = 7.7, w = 1.2, kind = "door", id = "Showroom", glass = true, sign = T.showroom, side = -1, open = -90 },
	{ at = 13, w = 1.2, kind = "door", id = "Garderobe", sign = T.garderobe, side = -1, open = -90 },
	{ at = 19, w = 1.1, kind = "door", id = "Stiegenhaus", locked = true, sign = T.stairs, side = -1 },
	{ at = 24, w = 1.2, kind = "door", id = "ComSol", glass = true, sign = T.comsol, side = -1, hinge = 1, open = 90 },
	{ at = 27.4, w = 3.6, kind = "window", sill = 0.9, top = 2.4 } } })
wall(10.15, 2.9, 10.15, 8.9) wall(15.95, 2.9, 15.95, 8.9) wall(22.3, 2.9, 22.3, 8.9, { t = 0.6 })
wall(30.4, -8, 30.4, 1.1)
wall(34.5, -8, 34.5, 8.9, { t = 0.2, ops = { { at = 2, w = 1.25, kind = "door", id = "Garage", color = hex("#8D949D"), sign = rooms.LoadingBay, side = 1, signLeft = true, hinge = -1, open = 90 } } })

-- curved glass front and vestibule (V: local X along the outer door, +Z = outside)
glass(-9.5, -3.4, -7.1, -3.4) glass(-7.1, -3.4, -3.4, -5.4) glass(-3.4, -5.4, -1.06, -1.06) glass(1.06, 1.06, 5.5, 2.75)
local V = cf(0, 0, 0, -45)
do
	local g = G.Walls
	for _, s in { -1, 1 } do
		local side = V * cf(s * 1.5, 0, -1.1, 90)
		B(g, side, { 2.2, H - 0.1, 0.04 }, { 0, H / 2, 0 }, K.glass, { material = "Glass", t = 0.72, name = "Glass" })
		B(g, side, { 2.2, 0.1, 0.12 }, { 0, 0.05, 0 }, K.dark) B(g, side, { 2.2, 0.14, 0.12 }, { 0, H - 0.07, 0 }, K.dark)
		B(g, side, { 2.2, 0.05, 0.05 }, { 0, 1.05, 0 }, K.red, { collide = false, t = 0.15 })
	end
	for i, z in { 0, -2.2 } do
		local fr = V * cf(0, 0, z)
		for _, s in { -1, 1 } do
			B(g, fr, { 0.32, H - 0.1, 0.04 }, { s * 1.32, H / 2, 0 }, K.glass, { material = "Glass", t = 0.72 })
			B(g, fr, { 0.09, H, 0.14 }, { s * 1.5, H / 2, 0 }, K.dark) B(g, fr, { 0.06, 2.26, 0.12 }, { s * 1.14, 1.13, 0 }, K.dark)
			local m = kit.group("Door_" .. (i == 1 and "Entrance" or "Vestibule") .. (s == -1 and "L" or "R"), G.Doors)
			leaf(m, fr, s * 0.555, 1.1, { glass = true, hinge = s })
			m:AddTag("Door") m:SetAttribute("Id", (i == 1 and "Entrance" or "Vestibule") .. (s == -1 and "L" or "R")) m:SetAttribute("OpenAngle", s == -1 and 90 or -90)
		end
		B(g, fr, { 3, 0.1, 0.14 }, { 0, 2.27, 0 }, K.dark, { collide = false }) B(g, fr, { 3, 0.14, 0.14 }, { 0, H - 0.07, 0 }, K.dark)
		B(g, fr, { 2.9, 0.78, 0.04 }, { 0, 2.7, 0 }, K.glass, { material = "Glass", t = 0.6 })
	end
	F.sign(V * cf(0, 2.68, 0.09), G.Walls, { w = 2.2, h = 0.5, text = T.brand, bg = K.white, color = K.red, logo = true, glow = true, name = "EntranceSign" })
	local mat = B(G.Lobby, V, { 2.5, 0.012, 1.9 }, { 0, 0.006, -1.1 }, hex("#3A3E45"), { material = "Fabric", collide = false, name = "Mat" })
	F.draw(mat, "Top", { { 0.2, 0.35, 0.6, 0.3, text = "Servus!", color = K.white } })
end

------------------------------------------------------------------ ceiling + lamps
do
	local c = G.Ceiling
	local col = hex("#ECEDEF")
	local function roof(x1, z1, x2, z2) local p = slab(c, x1, z1, x2, z2, 3.4, 0.2, col, nil, "CeilingSlab") p.CastShadow = true end
	roof(-6.8, -14.15, 5.65, 4.6) roof(5.65, -13.15, 20.55, 9.05) roof(20.55, -9.25, 30.55, 9.05) roof(30.55, -8.15, 50.15, 9.05)
	for _, t3 in { { { -11.95, -14.15 }, { -6.8, -14.15 }, { -6.8, 4.6 } }, { { -11.95, -14.15 }, { -6.8, 4.6 }, { -7.88, 4.6 } } } do
		tri(c, t3[1], t3[2], t3[3], 3.4, 0.2, col, { shadow = true })
	end
	-- lamp strips; every one with r is also a real light (keep the total near 20)
	local function lamp(x, z, len, ry, r, br, color)
		local p = B(c, cf(x, H - 0.02, z, ry or 0), { len, 0.04, 0.12 }, { 0, 0, 0 }, color or hex("#FFFDF6"), { material = "Neon", collide = false, name = "Lamp" })
		B(c, cf(x, H - 0.012, z, ry or 0), { len + 0.08, 0.03, 0.2 }, { 0, 0, 0 }, C.steel, { collide = false })
		if r then kit.light(p, { range = r * kit.S, brightness = br or 0.8, color = color }) end
	end
	lamp(-0.4, -5.6, 2.8, 0, 6.5, 0.9) lamp(-7.6, -6.6, 2, 102, 6) lamp(3.6, -0.8, 2.6, -45, 6)
	lamp(3.2, -7.6, 2.4, 90, 6.5) lamp(6.4, -7.6, 2.4, 90, 6.5) lamp(-2.2, -10.7, 3, 0, 7)
	lamp(8, 2, 2) lamp(13, 2, 2.4, 0, 6.5) lamp(18, 2, 2.4) lamp(22.5, 2, 2.4, 0, 6.5) lamp(27, 2, 2.4) lamp(31.8, 2, 2.4, 0, 6.5)
	lamp(11, -6.4, 2, 0, 6) lamp(16.5, -6.4, 2, 0, 6) lamp(11.7, -2.2, 2.6, 90, 6, 1, hex("#FFE3BD"))
	lamp(7.8, 6, 2.6, 0, 6) lamp(13, 6, 2.6, 0, 6)
	lamp(25.4, 6.2, 2.8, 0, 6.5) lamp(28.6, 6.2, 2.8) lamp(31.8, 6.2, 2.8, 0, 6.5)
	lamp(38, -4.5, 3, 90, 8) lamp(38, 4.5, 3, 90, 8) lamp(46, -4.5, 3, 90, 8) lamp(46, 4.5, 3, 90, 8)
end

------------------------------------------------------------------ lobby
do
	local g = G.Lobby
	-- wooden slat wall with the big sign
	B(g, O, { 4.5, 2.95, 0.04 }, { -0.95, 1.6, -7.3 }, hex("#6B4A32"), { material = "Wood", collide = false })
	for i = 0, 27 do B(g, O, { 0.07, 2.95, 0.05 }, { -3.12 + i * 0.161, 1.6, -7.26 }, hex("#C49A6C"), { collide = false, material = "Wood" }) end
	F.sign(cf(-0.95, 2.35, -7.2), g, { w = 3.6, h = 0.9, text = T.brand, bg = K.white, color = K.red, logo = true, glow = true, size = 0.9, name = "LobbySign", depth = 0.06 })
	F.sign(cf(-0.95, 1.7, -7.2), g, { w = 3.0, h = 0.27, text = T.claim, bg = K.dark, color = K.white, glow = true, name = "Claim" })
	B(g, O, { 3.6, 0.03, 0.05 }, { -0.95, 1.875, -7.17 }, K.red, { material = "Neon", collide = false })
	-- front desk: lower staff side, high guest side, round left end
	local d = kit.group("FrontDesk", g)
	local D = cf(-0.4, 0, -5.8)
	B(d, D, { 2.6, 1.06, 0.14 }, { 0.2, 0.53, 0.33 }, K.white) B(d, D, { 2.6, 0.05, 0.4 }, { 0.2, 1.085, 0.27 }, C.oak, { material = "Wood", shadow = true })
	B(d, D, { 2.56, 0.045, 0.14 }, { 0.22, 0.86, 0.345 }, K.red, { material = "Neon", collide = false })
	B(d, D, { 2.6, 0.1, 0.12 }, { 0.2, 0.05, 0.35 }, K.dark, { collide = false })
	B(d, D, { 2.5, 0.05, 0.62 }, { 0.2, 0.74, -0.02 }, C.oak, { material = "Wood", shadow = true })
	B(d, D, { 0.06, 0.72, 0.6 }, { 1.45, 0.36, -0.02 }, K.white)
	Cyl(d, D, 0.86, 1.06, { -1.12, 0.53, 0 }, K.white) Cyl(d, D, 0.94, 0.05, { -1.12, 1.085, 0 }, C.oak, { material = "Wood" })
	Cyl(d, D, 0.87, 0.045, { -1.12, 0.86, 0 }, K.red, { material = "Neon", collide = false }) Cyl(d, D, 0.87, 0.1, { -1.12, 0.05, 0 }, K.dark, { collide = false })
	F.sign(D * cf(0.35, 0.5, 0.405), d, { w = 1.3, h = 0.34, text = T.desk, bg = K.white, color = K.dark, name = "DeskSign", depth = 0.01 })
	F.monitor(D * cf(0.75, 0.765, 0, 190), d, {}) F.monitor(D * cf(0.15, 0.765, 0, 172), d, {})
	B(d, D, { 0.42, 0.018, 0.14 }, { 0.45, 0.775, -0.2 }, C.black, { collide = false }) F.mug(D * cf(1.2, 0.765, -0.1), d, K.red)
	F.plant(D * cf(-1.12, 1.11, 0), d, { kind = "small", h = 0.42 })
	B(d, D, { 0.21, 0.02, 0.3 }, { 0.95, 1.12, 0.28 }, C.paper, { collide = false, ry = 14 }) F.ball(d, D, 0.09, { -0.35, 1.13, 0.28 }, C.yellow, { collide = false, material = "Metal" })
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
	-- seating nook
	local rug = Cyl(g, O, 3, 0.012, { -7.75, 0.006, -6.45 }, hex("#A7ADB5"), { collide = false, material = "Fabric" })
	rug.Name = "Rug"
	F.sofa(cf(-9.42, 0, -6.45, 102.2), g, { w = 2.3, color = hex("#4F5863") }) F.sofa(cf(-7.9, 0, -4.05, 180), g, { w = 1.5, color = K.red:Lerp(K.dark, 0.1), cushion = false })
	F.table(cf(-7.75, 0, -6.45), g, { w = 0.95, h = 0.42, round = true })
	F.mug(cf(-7.95, 0.42, -6.3), g, K.white) B(g, O, { 0.21, 0.015, 0.29 }, { -7.55, 0.43, -6.55 }, K.red, { ry = 25, collide = false }) B(g, O, { 0.21, 0.015, 0.29 }, { -7.6, 0.445, -6.5 }, K.white, { ry = -10, collide = false })
	F.plant(cf(-9.95, 0, -8.75), g, { kind = "palm", h = 2.1 }) F.plant(cf(-5.35, 0, -4.95), g, { h = 1.7, pot = K.dark })
	F.plant(cf(3.55, 0, 1.3), g, { kind = "snake", h = 1.2, pot = K.dark }) F.plant(cf(4.25, 0, 1.55), g, { kind = "snake", h = 0.95 })
	F.poster(cf(-9.6, 1.7, -9.3), g, { w = 0.9, h = 1.2, title = posters[4], bg = hex("#2F3A4A"), art = { { 0.3, 0.56, 0.4, 0.06, bg = K.red }, { 0.36, 0.62, 0.28, 0.2, bg = K.red }, { 0.3, 0.82, 0.06, 0.1, bg = K.white }, { 0.64, 0.82, 0.06, 0.1, bg = K.white } } })
	-- big information screen on the way to the corridor
	F.wallScreen(cf(7.7, 1.75, -0.2, -90), g, { w = 1.5, h = 0.95, name = "InfoScreen", art = { { 0, 0, 1, 1, bg = C.screen }, { 0, 0, 1, 0.14, bg = K.red }, { 0.04, 0.02, 0.92, 0.1, text = "Today at EF1", color = K.white },
		{ 0.05, 0.2, 0.9, 0.16, text = "Welcome, new Lehrling!", color = K.white, align = "Left" }, { 0.05, 0.4, 0.9, 0.13, text = "Lunch: Käsnocken at the Biastra", color = hex("#9FD8F5"), align = "Left", bold = false },
		{ 0.05, 0.56, 0.9, 0.13, text = "Coffee: 40 drinks, one kind of beans", color = hex("#9FD8F5"), align = "Left", bold = false }, { 0.05, 0.76, 0.9, 0.16, text = "Com-Sol: follow the red line >", color = C.yellow, align = "Left" } } })
	B(g, O, { 0.3, 0.9, 1.1 }, { 7.55, 0.45, -0.2 }, K.white) B(g, O, { 0.34, 0.04, 1.16 }, { 7.54, 0.92, -0.2 }, C.oak, { material = "Wood" })
	for i = 0, 3 do B(g, O, { 0.21, 0.02 + i * 0.012, 0.15 }, { 7.5, 0.955, -0.6 + i * 0.26 }, ({ K.red, K.white, K.grey, C.yellow })[i + 1], { collide = false }) end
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
	F.plant(cf(6.0, 0, -1.1), g, { h = 1.6 })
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
	B(beach, O, { 2.0, 0.05, 2.2 }, { 2.55, 0.025, -10.35 }, hex("#EBD7A3"), { material = "Sand", shadow = false })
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
	F.plant(cf(7.65, 0, -11.0), g, { kind = "palm", h = 2 }) F.plant(cf(7.75, 0, -4.05), g, { h = 1.7 }) F.plant(cf(1.65, 0, -7.0), g, { kind = "snake" })
	F.poster(cf(6.2, 1.75, -3.7, 180), g, { w = 0.9, h = 1.25, title = posters[1], bg = K.red, art = { { 0.3, 0.55, 0.3, 0.22, bg = K.white, corner = 0.15 }, { 0.58, 0.6, 0.13, 0.12, bg = K.white, corner = 0.3 }, { 0.33, 0.56, 0.24, 0.04, bg = C.soil } } })
	-- magazine rack
	for i = 0, 2 do B(g, O, { 0.9, 0.03, 0.22 }, { 3.0, 0.55 + i * 0.4, -3.95 }, C.oak, { rx = 20, collide = false, material = "Wood" }) end
end

------------------------------------------------------------------ Schulung 1
do
	local g = G.Schulung1
	F.wallScreen(cf(-5.58, 1.75, -10.65, 90), g, { w = 2.6, h = 1.45, name = "TrainingScreen", art = { { 0, 0, 1, 1, bg = hex("#F7F8FA") }, { 0, 0, 0.02, 1, bg = K.red }, { 0.08, 0.1, 0.84, 0.22, text = "Lehrling 101", color = K.dark, align = "Left" },
		{ 0.08, 0.38, 0.84, 0.12, text = "1. Say Servus.  2. Measure twice.", bold = false, align = "Left" }, { 0.08, 0.54, 0.84, 0.12, text = "3. Label every cable.  4. Mahlzeit!", bold = false, align = "Left" }, { 0.08, 0.8, 0.5, 0.08, text = "Slide 1 of 214", color = K.grey, align = "Left", bold = false } } })
	for r = 0, 2 do for s = 0, 3 do F.chair(cf(-2.8 + r * 1.25, 0, -12.6 + s * 1.25, 90), g, { color = (r + s) % 5 == 0 and K.red or hex("#4C545F") }) end end
	F.table(cf(-4.6, 0, -8.4, 90), g, { w = 1.0, d = 0.6, h = 0.95 }) F.mug(cf(-4.6, 0.95, -8.2), g, K.white) B(g, O, { 0.3, 0.02, 0.36 }, { -4.6, 0.96, -8.55 }, C.black, { collide = false })
	local wb = B(g, O, { 2.2, 1.2, 0.04 }, { -1.6, 1.6, -7.51 }, K.white, { collide = false, name = "Whiteboard" })
	F.draw(wb, "Front", { { 0, 0, 1, 1, bg = K.steel or C.steel }, { 0.015, 0.03, 0.97, 0.94, bg = K.white }, { 0.05, 0.08, 0.5, 0.2, text = "Radio? Phone? Both!", color = hex("#2E5FB0"), align = "Left" }, { 0.08, 0.4, 0.2, 0.25, bg = hex("#CFE3F7") }, { 0.4, 0.4, 0.2, 0.25, bg = hex("#FBD5DC") }, { 0.72, 0.4, 0.2, 0.25, bg = hex("#CFF0DC") },
		{ 0.28, 0.52, 0.12, 0.015, bg = K.dark }, { 0.6, 0.52, 0.12, 0.015, bg = K.dark }, { 0.05, 0.76, 0.6, 0.14, text = "do not wipe since 2019", color = K.red, align = "Left" } })
	F.plant(cf(-5.2, 0, -13.4), g, { h = 1.8 }) F.plant(cf(0.75, 0, -13.4), g, { kind = "snake" })
end

------------------------------------------------------------------ Kaffeeküche
do
	local g = G.Kitchen
	local L = cf(10.5, 0, -2.2, 90) -- local X = -z .. , front (+Z) looks to +x
	local W = 4.4
	B(g, L, { W, 0.82, 0.58 }, { 0, 0.49, 0 }, hex("#3B424C")) B(g, L, { W, 0.08, 0.5 }, { 0, 0.04, -0.03 }, K.dark, { collide = false }) B(g, L, { W + 0.02, 0.045, 0.64 }, { 0, 0.92, 0.02 }, C.oak, { material = "Wood", shadow = true })
	for i = 0, 6 do B(g, L, { 0.012, 0.74, 0.01 }, { -W / 2 + (i + 0.5) * W / 7 + 0.31, 0.5, 0.292 }, K.dark, { collide = false }) B(g, L, { 0.18, 0.015, 0.02 }, { -W / 2 + (i + 0.5) * W / 7, 0.83, 0.3 }, C.steel, { collide = false }) end
	B(g, L, { W, 0.55, 0.02 }, { 0, 1.22, -0.31 }, hex("#E7ECEF"), { collide = false, material = "CeramicTiles" })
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
	F.sign(L * cf(0, 2.08, -0.29), g, { w = 1.35, h = 0.17, text = T.price, bg = K.dark, color = K.white, name = "PriceSign", depth = 0.02 })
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
	F.table(cf(12.45, 0, -2.3), g, { w = 0.72, h = 1.08, round = true }) F.mug(cf(12.3, 1.08, -2.53), g, K.red) F.mug(cf(12.25, 1.08, -2.1), g, K.white)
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
	local function band(x1, x2, z, s) B(g, O, { x2 - x1, 0.05, 0.012 }, { (x1 + x2) / 2, 1.02, z + s * 0.081 }, K.red, { collide = false }) end
	band(15.4, 34.3, 1.1, 1) band(12.6, 13.6, 1.1, 1) band(9.0, 12.2, 2.9, -1) band(13.8, 18.2, 2.9, -1) band(19.8, 23.2, 2.9, -1) band(29.4, 34.3, 2.9, -1) band(15.4, 20.2, -7.4, 1) band(12.6, 20.2, -5.4, -1)
	F.sign(cf(31.8, 2.3, 1.19), g, { w = 1.9, h = 0.34, text = "< Lobby      " .. rooms.LoadingBay .. " >", bg = K.dark, color = K.white })
	local art = { { 0.2, 0.55, 0.6, 0.2, bg = K.white, corner = 0.2 }, { 0.28, 0.6, 0.12, 0.1, bg = K.dark }, { 0.45, 0.6, 0.12, 0.1, bg = K.dark }, { 0.62, 0.6, 0.12, 0.1, bg = K.green } }
	for i, p in { { 17.6, 3, "#2F3A4A" }, { 22.4, 6, "#24705A" }, { 27.4, 8, "#51466B" } } do
		F.poster(cf(p[1], 1.75, 1.19), g, { w = 0.95, h = 1.3, title = posters[p[2]], bg = rgb(p[3]), art = art })
		B(g, O, { 0.6, 0.03, 0.05 }, { p[1], 2.5, 1.22 }, hex("#FFF3D8"), { material = "Neon", collide = false })
	end
	F.poster(cf(17, 1.75, 2.81, 180), g, { w = 0.95, h = 1.3, title = posters[5], bg = K.red, art = { { 0.44, 0.55, 0.12, 0.2, bg = K.white, corner = 0.5 }, { 0.25, 0.6, 0.06, 0.1, bg = K.white }, { 0.69, 0.6, 0.06, 0.1, bg = K.white }, { 0.12, 0.55, 0.06, 0.2, bg = K.white }, { 0.82, 0.55, 0.06, 0.2, bg = K.white } } })
	F.poster(cf(31.8, 1.75, 2.81, 180), g, { w = 0.95, h = 1.3, title = posters[2], bg = hex("#2F5D7C") })
	F.poster(cf(17.8, 1.75, -7.31), g, { w = 0.95, h = 1.3, title = posters[8], bg = hex("#24705A"), art = { { 0.42, 0.5, 0.16, 0.24, text = ";", color = K.white } } })
	-- benefits: everything sounds like magic, only one box is ticked
	local ben = B(g, O, { 1.7, 1.55, 0.03 }, { 21.4, 1.87, 2.81 }, K.dark, { ry = 180, collide = false, name = "BenefitsPoster" })
	local list = { { 0.012, 0.013, 0.976, 0.974, bg = hex("#FFF6DC") }, { 0.012, 0.013, 0.976, 0.25, bg = K.red }, { 0.04, 0.03, 0.92, 0.13, text = "OUR LEGENDARY BENEFITS", color = K.white }, { 0.04, 0.165, 0.92, 0.075, text = "Songs will be written about them.", color = hex("#FFE9A8"), bold = false } }
	for i, line in { "Fruit basket: one apple, blessed by the board", "Parking space, sometimes with a view", "Free tap water, now even wetter", "Chairs. For sitting. Included!", "Free gym" } do
		local y, gym = 0.29 + (i - 1) * 0.118, i == 5
		if gym then y += 0.012 table.insert(list, { 0.03, y - 0.012, 0.94, 0.172, bg = hex("#CDEFD9"), corner = 0.1 }) end
		local bh = gym and 0.13 or 0.085
		local bw = bh * 1.55 / 1.7
		table.insert(list, { 0.06, y + 0.008, bw, bh, bg = K.dark }) table.insert(list, { 0.066, y + 0.015, bw - 0.012, bh - 0.014, bg = K.white })
		if gym then for k, t in { { 0, 0.5 }, { 1, 0.64 }, { 2, 0.76 }, { 3, 0.62 }, { 4, 0.46 }, { 5, 0.3 }, { 6, 0.14 } } do table.insert(list, { 0.066 + t[1] * 0.0145, y + t[2] * bh - 0.008, 0.021, 0.034, bg = K.green }) end end
		table.insert(list, { gym and 0.21 or 0.16, y, gym and 0.5 or 0.8, gym and 0.148 or 0.1, text = line, align = "Left", bold = gym })
	end
	F.draw(ben, "Back", list)
	B(g, O, { 1.2, 0.03, 0.05 }, { 21.4, 2.72, 2.78 }, hex("#FFF3D8"), { material = "Neon", collide = false })
	F.sign(cf(8.31, 2.3, -4.5, 90), g, { w = 1.2, h = 0.3, text = rooms.CoffeeKitchen .. " >", bg = K.dark, color = K.white, name = "KitchenArrow" })
	-- sockets (two small dots on a plate), one part each
	local function socket(x, z, ry) local p = B(g, cf(x, 0.32, z, ry), { 0.17, 0.09, 0.015 }, { 0, 0, 0 }, K.white, { collide = false, name = "Socket" }) F.draw(p, "Back", { { 0.08, 0.15, 0.36, 0.7, bg = C.steel, corner = 0.5 }, { 0.56, 0.15, 0.36, 0.7, bg = C.steel, corner = 0.5 } }) end
	socket(16.5, 1.185, 0) socket(21, 1.185, 0) socket(26, 1.185, 0) socket(16.6, 2.815, 180) socket(-5.0, -7.315, 0) socket(4.9, -3.685, 180) socket(12.4, -7.315, 0) socket(18.8, -5.485, 180) socket(34.39, 4.0, -90) socket(34.62, 7.6, 90) socket(12.915, -0.5, -90) socket(9.4, 2.985, 0) socket(11.4, 2.985, 0)
end

------------------------------------------------------------------ showroom
do
	local g = G.Showroom
	local X, Z = 7.8, 6.5
	B(g, O, { 3.7, 0.12, 2.4 }, { X, 0.06, Z }, hex("#2B2F36")) B(g, O, { 3.74, 0.03, 2.44 }, { X, 0.1, Z }, K.red, { material = "Neon", collide = false })
	local at = cf(X, 0.12, Z + 0.05, 180) -- operator side to the door
	if edesk then edesk.build(at, g, { name = "ShowDesk", status = "green" }) else kit.anchor("EdeskHook", { Id = "Showroom" }, at, g) end
	F.sign(cf(X, 2.55, 8.73, 180), g, { w = 3.2, h = 0.42, text = "One desk. All calls. Zero cable salad.", bg = K.dark, color = K.white, glow = true })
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
			B(m, R, { 0.13, 0.75, 0.42 }, { x, 1.22, 0 }, c, { ry = (i % 3 - 1) * 8, material = "Fabric", collide = false })
			B(m, R, { 0.1, 0.6, 0.1 }, { x, 1.22, 0.25 }, c:Lerp(K.dark, 0.12), { rx = -8, material = "Fabric", collide = false })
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
	local wb = B(g, cf(22.62, 1.45, 5.9, 90), { 2.4, 1.15, 0.03 }, { 0, 0, 0 }, K.white, { collide = false, name = "Whiteboard" })
	F.draw(wb, "Back", { { 0, 0, 1, 1, bg = C.steel }, { 0.012, 0.03, 0.976, 0.94, bg = K.white }, { 0.04, 0.06, 0.28, 0.12, text = "To do", color = K.dark }, { 0.36, 0.06, 0.28, 0.12, text = "Doing", color = K.dark }, { 0.68, 0.06, 0.28, 0.12, text = "Done", color = K.dark },
		{ 0.335, 0.08, 0.004, 0.84, bg = K.grey }, { 0.66, 0.08, 0.004, 0.84, bg = K.grey }, { 0.06, 0.24, 0.11, 0.2, bg = C.yellow }, { 0.19, 0.26, 0.11, 0.2, bg = C.sky }, { 0.07, 0.5, 0.11, 0.2, bg = hex("#F49AAB") }, { 0.2, 0.52, 0.11, 0.2, bg = C.yellow }, { 0.12, 0.74, 0.11, 0.2, bg = C.sky },
		{ 0.42, 0.26, 0.13, 0.22, bg = C.yellow }, { 0.5, 0.55, 0.11, 0.2, bg = hex("#F49AAB") }, { 0.74, 0.28, 0.16, 0.24, bg = hex("#A9E5BF") }, { 0.75, 0.3, 0.14, 0.18, text = "coffee" } })
	-- four desks, two and two face to face
	-- the desk nearest to the workbench side has your own laptop
	for i = 0, 3 do
		local x, z, ry = 26.3 + (i % 2) * 1.62, 6.42 + (i < 2 and 0.41 or -0.41), i < 2 and 0 or 180
		F.officeDesk(cf(x, 0, z, ry), g, { mug = ({ K.red, C.sky, C.yellow, K.white })[i + 1], plant = i == 1 or i == 2, laptop = i == 1, accent = ({ K.red, C.sky, K.green, C.yellow })[i + 1], chairTurn = ({ 14, -25, 8, 30 })[i + 1] })
	end
	B(g, O, { 3.2, 0.42, 0.04 }, { 27.11, 0.95, 6.42 }, hex("#8C95A1"), { material = "Fabric", name = "Divider" })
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
	F.sign(Q * cf(0, 1.86, -0.24), rf, { w = 1.3, h = 0.2, text = T.refund, bg = K.dark, color = K.white, name = "RefundSign", size = 0.8 })
	F.sign(Q * cf(0, 1.67, -0.24), rf, { w = 1.3, h = 0.18, text = T.refundSub, bg = C.yellow, color = K.dark, name = "RefundStatus", size = 0.8 })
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
	F.plant(cf(23.05, 0, 8.35), g, { h = 1.9 }) F.plant(cf(29.9, 0, 8.5), g, { kind = "snake" })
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
	F.sign(cf(42, 2.45, 8.73, 180), g, { w = 3.6, h = 0.7, text = T.brand, bg = K.white, color = K.red, logo = true, name = "GarageSign" })
	F.poster(cf(39.2, 1.7, 8.73, 180), g, { w = 0.9, h = 1.2, title = "Loading order: desk, tools, snacks.", sub = "Snacks first is also fine.", bg = hex("#2F3A4A") })
	for _, x in { 38, 46 } do B(g, O, { 0.08, 0.08, 16.4 }, { x + 1.4, 3.12, 0.4 }, C.steel, { collide = false }) end -- cable tray
end

------------------------------------------------------------------ outside (simple, another team replaces this folder)
do
	local g = G.Outside
	slab(g, -40, -40, 75, 40, -0.16, 0.6, hex("#6FA35A"), "Grass", "Grass")
	slab(g, -14, -3, 5.4, 12, -0.02, 0.4, hex("#B4B6B8"), "Pavement", "Forecourt")
	for i = 0, 3 do local x = -9.35 + i * 0.75 local z = (x + 9.5) / 2.7 * 12.4 - 3.4 if i > 0 then Cyl(g, O, 0.28, 3.2, { x, 1.6, z }, K.white) end end
	-- name pillar
	local P = cf(-5.4, -0.02, 6.6, -20)
	B(g, P, { 0.9, 2.6, 0.24 }, { 0, 1.3, 0 }, K.white) B(g, P, { 0.92, 0.12, 0.26 }, { 0, 0.06, 0 }, K.dark, { collide = false }) B(g, P, { 0.07, 2.6, 0.26 }, { -0.42, 1.3, 0 }, K.red, { collide = false })
	F.sign(P * cf(0.03, 1.95, 0.13), g, { w = 0.76, h = 0.26, text = T.brand, bg = K.white, color = K.red, logo = true, depth = 0.02, size = 0.95 }) F.sign(P * cf(0.03, 1.35, 0.13), g, { w = 0.7, h = 0.5, text = "EF1", bg = K.white, depth = 0.02 })
	-- bench, flags, planters
	local N = cf(3.4, -0.02, 4.6, 200)
	for i = 0, 2 do B(g, N, { 1.7, 0.05, 0.13 }, { 0, 0.45, -0.15 + i * 0.15 }, C.oak, { material = "Wood", shadow = true }) end for _, x in { -0.65, 0.65 } do B(g, N, { 0.07, 0.43, 0.42 }, { x, 0.21, 0 }, K.dark) end
	for i, x in { -10.6, -11.8 } do
		Cyl(g, O, 0.09, 6.5, { x, 3.25, 7.5 }, C.steel) B(g, O, { 0.95, 2.3, 0.03 }, { x + 0.53, 5.2, 7.5 }, i == 1 and K.red or K.white, { material = "Fabric", collide = false })
	end
	for _, p in { { -2.6, 1.2 }, { 2.6, 3.0 } } do B(g, O, { 0.6, 0.5, 0.6 }, { p[1], 0.23, p[2] }, K.dark) F.ball(g, O, 0.75, { p[1], 0.8, p[2] }, C.leaf, { material = "Grass", collide = false }) end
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
	way("FrontDesk", -0.4, -4.5) way("ComSol", 24, 4.5) way("ComSolBench", 32.7, 5.7) way("CoffeeKitchen", 11.55, -2.3) way("LoadingBay", 36, 5.6)
	local function interact(action, x, y, z) kit.anchor("Interact", { Action = action, Prompt = action }, cf(x, y, z), a) end
	interact("Talk:FrontDesk", -0.4, 1.45, -5.45) interact("Talk:ComSolLead", 23.7, 1.3, 5.75) interact("DeskFit", 33.7, 1.25, 5.75) interact("HearFlurfunk", 12.3, 1.35, -2.3) interact("AcceptTrip", 34.85, 1.5, 5.6) interact("LockLaptop", 28.28, 1.05, 6.9)
	local function npc(id, x, z, ry) kit.anchor("NPC", { Id = id }, cf(x, 0, z, ry), a) end -- looks to local -Z
	npc("FrontDesk", -0.4, -6.5, 180) npc("ComSolLead", 23.5, 6.1, -10) npc("Colleague1", 12.35, -3.2, 170) npc("Colleague2", 12.35, -1.4, 10) npc("GoblinHero", 36.35, -5.2, -135)
	kit.anchor("Spawn", { Id = "EF1" }, cf(-3.6, 0.1, 3.6, -45), a)
	local s = kit.part({ class = "SpawnLocation", name = "SpawnLocation", size = { 1.6, 0.03, 1.6 }, cf = cf(-3.6, 0, 3.6, -45), color = hex("#8F9398"), material = "Concrete", collide = false, shadow = false, parent = a })
	s.Neutral = true s.Duration = 0
	local function amb(id, x1, z1, x2, z2, y) kit.anchor("Ambience", { Id = id }, cf((x1 + x2) / 2, (y or 3.2) / 2, (z1 + z2) / 2), a, { x2 - x1, y or 3.2, z2 - z1 }) end
	amb("Lobby", -11, -11.6, 10, 2.9) amb("Office", 10.1, 1.1, 34.5, 8.9) amb("Office", 8.2, -7.4, 20.4, -5.4) amb("Kitchen", 10.1, -5.4, 13, 1.1) amb("Garage", 34.6, -8, 50, 8.9) amb("Outside", -15, 2.9, 5.4, 12.6, 6)
end

for _, d in root:GetDescendants() do if d:IsA("BasePart") and d.Transparency >= 0.99 then d.CanQuery = false end end
kit.save(root, "assets/maps/EF1.rbxmx")
local n = 0
for _, d in root:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
print("EF1 written, parts: " .. n)
