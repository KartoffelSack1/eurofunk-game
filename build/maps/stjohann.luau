-- The real town around EF1 from normal parts, made from map data: assets/surroundings/lite.json (made by lite.py there).
-- Only to look at: no collision, no shadows far away. Goes to Workspace.StJohann.Lite; the ground is voxel terrain
-- (ServerStorage.StJohann.Setup.terrain() at server start). Licences: see assets/surroundings/README.md.
local fs, serde = require("@lune/fs"), require("@lune/serde")
local kit, logo = require("../lib/kit"), require("../lib/logo")
local roblox = kit.roblox
local cf, V3, CF = kit.cf, roblox.Vector3, roblox.CFrame
local hex = roblox.Color3.fromHex
local D = serde.decode("json", fs.readFile("assets/surroundings/lite.json"))
local S = kit.v(1, 0, 0).X -- studs in a meter
local root = kit.group("StJohann", nil, "Folder")
local lite = kit.group("Lite", root)
local groups = {}
for _, name in { "Campus", "Houses", "Trees", "Streets", "Water", "Mountains" } do groups[name] = kit.group(name, lite) end
local count = 0
local function add(group, name, size, at, color, o)
	o = o or {}
	count += 1
	local p = kit.part({ name = name, size = size, cf = at, color = color, material = o.material, class = o.class, shape = o.shape, transparency = o.t, collide = false, shadow = o.shadow == true, parent = groups[group] })
	p.CanQuery, p.CanTouch = false, false
	return p
end

-- A triangle in space as two wedges, `thick` meters thick, its top side on the points a, b, c (Vector3 in meters).
local function triangle(group, name, a, b, c, thick, color, o)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab)
	if right.Magnitude < 0.02 then return end
	right = right.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local sink = right * (right.Y > 0 and -thick / 2 or thick / 2)
	local function wedge(mid, r, u, k, depth)
		if depth < 0.05 or height < 0.05 then return end
		local m = (mid + sink) * S
		add(group, name, { thick, height, depth }, CF.fromMatrix(m, r, u, k), color, { class = "WedgePart", material = o.material, shadow = o.shadow })
	end
	wedge((a + b) / 2, right, up, back, math.abs(ab:Dot(back)))
	wedge((a + c) / 2, -right, up, -back, math.abs(ac:Dot(back)))
end

local SKY = hex("#A9C3D8")
-- farther away means bluer, like real air
local function air(color, meters) return color:Lerp(SKY, math.clamp((meters - 250) / 2600, 0, 0.62)) end

-- Houses: walls, two roof halves; close ones get windows, a base and a chimney.
local rnd = Random and Random.new(7)
for i, h in D.houses do
	local x, low, z, ry, w, d, tall, roof, wall, top, base, canopy = table.unpack(h)
	local far = math.sqrt(x * x + z * z)
	local q = cf(x, low, z, ry)
	local close = far < 170
	local walls, roofs = air(hex("#" .. wall), far), air(hex("#" .. top), far)
	if canopy == 1 then
		add("Houses", "Canopy", { w, 0.3, d }, q * cf(0, tall, 0), roofs, {})
		continue
	end
	add("Houses", "House", { w, tall, d }, q * cf(0, tall / 2, 0), walls, { material = close and "Plaster" or nil, shadow = close })
	if roof > 0 then
		local over = close and 0.8 or 0.4
		for _, s in { -1, 1 } do
			local depth = d / 2 + over
			local high = roof * depth / (d / 2)
			add("Houses", "Roof", { w + over * 1.6, high, depth }, q * cf(0, tall - (high - roof) + high / 2, s * depth / 2, s == 1 and 180 or 0), s == 1 and roofs or roofs:Lerp(kit.colors.dark, 0.08), { class = "WedgePart", material = close and "RoofShingles" or nil, shadow = close })
		end
		if close then add("Houses", "Chimney", { 0.8, 1.6, 0.8 }, q * cf(w * 0.22, tall + roof * 0.75, d * 0.12), hex("#8A7A70"), {}) end
	else
		add("Houses", "Roof", { w + 0.3, 0.35, d + 0.3 }, q * cf(0, tall + 0.1, 0), roofs, {})
	end
	if far < 270 then
		local glass = hex("#46586A")
		local storeys = math.clamp(math.floor((tall - base) / 2.7), 1, 5)
		local across = math.clamp(math.floor(w / (close and 3.2 or 4.5)), 2, 7)
		for level = 1, storeys do
			local y = base + (tall - base) * (level - 0.45) / storeys
			for k = 1, across do -- one box through the house shows on both sides
				add("Houses", "Window", { 1.15, 1.25, d + 0.12 }, q * cf((k - (across + 1) / 2) * w / across, y, 0), glass, {})
			end
			if close then add("Houses", "Window", { w + 0.12, 1.25, 1.15 }, q * cf(0, y, (level % 2 - 0.5) * d * 0.3), glass, {}) end
		end
		if close and storeys >= 2 and i % 3 == 0 then add("Houses", "Balcony", { w * 0.7, 0.9, 1.1 }, q * cf(0, base + (tall - base) / storeys + 0.35, d / 2 + 0.5), hex("#8A5A38"), { material = "Wood" }) end
	end
end

-- EF2 and EF8 with their neighbours: the real outlines, window bands between bright walls.
local LOOK = {
	[2831] = { walls = { "#D4481E", "#D4481E", "#F2E08A" }, trim = "#ECECE8" }, -- EF8, orange below and yellow on top
	[2835] = { walls = { "#5C6972", "#EDEDEB", "#EDEDEB" }, trim = "#7FB2B2" }, -- EF2
	[2832] = { walls = { "#EDEDEB", "#EDEDEB", "#E4003B" }, trim = "#EDEDEB" }, -- EF2, hall
}
for _, b in D.campus do
	local look = LOOK[b.id] or { walls = { "#D5D8DA" }, trim = "#EFF0F0" }
	for _, t in b.tris do
		local p = {}
		for i = 1, 3 do p[i] = V3.new(t[i][1], b.roof, t[i][2]) end
		triangle("Campus", "Core", p[1], p[2], p[3], b.roof - b.low, hex("#8B857C"), { shadow = true })
	end
	local storey = (b.roof - b.floor) / b.storeys
	local ring = b.ring
	for i = 1, #ring - 1 do
		local x1, z1, x2, z2 = ring[i][1], ring[i][2], ring[i + 1][1], ring[i + 1][2]
		local dx, dz = x2 - x1, z2 - z1
		local long = math.sqrt(dx * dx + dz * dz)
		if long < 0.5 then continue end
		local q = cf((x1 + x2) / 2, 0, (z1 + z2) / 2, -math.deg(math.atan2(dz, dx)))
		for level = 1, b.storeys do
			local y = b.floor + (level - 1) * storey
			local paint = hex(look.walls[math.min(level, #look.walls)])
			local bottom = level == 1 and b.low or y
			add("Campus", "Wall", { long + 0.3, y + 1 - bottom, 0.3 }, q * cf(0, (y + 1 + bottom) / 2, 0), paint, { shadow = true })
			add("Campus", "Glass", { long + 0.1, storey - 1.7, 0.2 }, q * cf(0, y + 1 + (storey - 1.7) / 2, 0), hex("#2B3B48"), {}).Reflectance = 0.15
			add("Campus", "Wall", { long + 0.3, 0.7, 0.3 }, q * cf(0, y + storey - 0.35, 0), paint, {})
			local posts = math.min(math.floor(long / 5), 14)
			for k = 0, posts do add("Campus", "Post", { 0.9, storey - 1.7, 0.32 }, q * cf(-long / 2 + long * (posts == 0 and 0.5 or k / posts), y + 1 + (storey - 1.7) / 2, 0), paint, {}) end
		end
		add("Campus", "Edge", { long + 0.5, 0.5, 0.5 }, q * cf(0, b.roof + 0.2, 0), hex(look.trim), {})
	end
end
-- the long east half of EF1: closed walls over and behind the garage of the game map
do
	local function block(x1, z1, x2, z2, y, storeys)
		local x, z, w, d = (x1 + x2) / 2, (z1 + z2) / 2, x2 - x1, z2 - z1
		for level = 0, storeys - 1 do
			local b = y + level * 3.5
			add("Campus", "Wall", { w, 0.95, d }, cf(x, b + 0.475, z), hex("#EFEDE8"), { material = "Plaster", shadow = true })
			add("Campus", "Glass", { w - 0.24, 1.75, d - 0.24 }, cf(x, b + 1.82, z), hex("#5E7A8E"), {}).Reflectance = 0.2
			add("Campus", "Wall", { w, 0.8, d }, cf(x, b + 3.1, z), hex("#EFEDE8"), { material = "Plaster", shadow = true })
		end
		add("Campus", "Edge", { w + 0.3, 0.3, d + 0.3 }, cf(x, y + storeys * 3.5 + 0.15, z), hex("#8B857C"), {})
	end
	block(30.6, -13, 52, 9.6, 3.45, 2) block(52.2, -12, 82, 10, -0.05, 3)
end

-- Trees: a trunk and two or three crowns close by, one crown further away.
local LEAF, NEEDLE = { "#4F8A45", "#5F9A4C", "#3F7A40", "#74A552" }, { "#2F5A3A", "#28503A", "#3A6644" }
for i, t in D.trees do
	local x, y, z, h, r, spruce = table.unpack(t)
	local far = math.sqrt(x * x + z * z)
	local close = far < 110
	r = math.min(r, h * (spruce == 1 and 0.2 or 0.42))
	local palette = spruce == 1 and NEEDLE or LEAF
	local color = air(hex(palette[i % #palette + 1]), far)
	local q = cf(x, y - 0.4, z, i * 47)
	if close or far < 200 then add("Trees", "Trunk", { h * 0.34, 0.4, 0.4 }, q * cf(0, h * 0.17, 0, 0, 0, 90), hex("#6E5540"), { shape = "Cylinder" }) end
	if spruce == 1 then
		-- two crossed wedge pairs would cost four parts: a stretched ball reads as a spruce from here
		local crown = add("Trees", "Crown", { r * 2, h * 0.95, r * 2 }, q * cf(0, h * 0.55, 0), color, { material = "LeafyGrass", shadow = close })
		local mesh = roblox.Instance.new("SpecialMesh")
		mesh.MeshType = roblox.Enum.MeshType.Sphere
		mesh.Parent = crown
	else
		local crowns = close and 3 or 1
		for k = 1, crowns do
			local a, off = k * 2.1 + i, crowns > 1 and r * 0.42 or 0
			local s = crowns > 1 and 1.45 or 2
			local crown = add("Trees", "Crown", { r * s, h * (crowns > 1 and 0.5 or 0.72), r * s }, q * cf(math.cos(a) * off, h * (crowns > 1 and 0.5 + k * 0.09 or 0.62), math.sin(a) * off), color:Lerp(hex("#FFFFFF"), (k - 1) * 0.05), { material = "LeafyGrass", shadow = close })
			local mesh = roblox.Instance.new("SpecialMesh")
			mesh.MeshType = roblox.Enum.MeshType.Sphere
			mesh.Parent = crown
		end
	end
end

-- Streets and the railway
for _, s in D.streets do
	local a, b, w, rail = V3.new(s[1], s[2], s[3]), V3.new(s[4], s[5], s[6]), s[7], s[8] == 1
	local long = (b - a).Magnitude
	if long < 0.3 then continue end
	local mid = (a + b) / 2 - V3.new(0, 0.2, 0)
	add("Streets", rail and "Railway" or "Street", { w, 0.4, long + w * 0.35 }, CF.lookAt(mid * S, (mid + b - a) * S), hex(rail and "#7A6E64" or "#5B5F64"), { material = "Asphalt" })
	if w >= 6 and not rail then add("Streets", "Line", { 0.15, 0.42, math.min(long * 0.5, 6) }, CF.lookAt(mid * S, (mid + b - a) * S), kit.colors.white, {}) end
end
for _, t in D.yard do
	triangle("Streets", "Yard", V3.new(t[1], t[2], t[3]), V3.new(t[4], t[5], t[6]), V3.new(t[7], t[8], t[9]), 0.5, hex("#5B5F64"), { material = "Asphalt" })
end
-- parked cars and lamps on the yard in front of EF2, seen from the door
do
	-- top of the yard at a point: the plane of the triangle that holds it
	local function top(x, z)
		for _, t in D.yard do
			local d = (t[6] - t[9]) * (t[1] - t[7]) + (t[7] - t[4]) * (t[3] - t[9])
			if math.abs(d) < 1e-6 then continue end
			local a = ((t[6] - t[9]) * (x - t[7]) + (t[7] - t[4]) * (z - t[9])) / d
			local b = ((t[9] - t[3]) * (x - t[7]) + (t[1] - t[7]) * (z - t[9])) / d
			if a >= -0.001 and b >= -0.001 and a + b <= 1.001 then return a * t[2] + b * t[5] + (1 - a - b) * t[8] end
		end
		return nil
	end
	local paints = { "#C9CDD1", "#2F4A6B", "#8E1F2B", "#EDEFF0", "#3A3F45", "#5E7F6B", "#C9CDD1", "#D8A531" }
	for i = 0, 8 do
		local x, z = 21.6, 36.5 + i * 2.8
		local y = top(x, z)
		if y == nil then continue end
		add("Streets", "Line", { 5, 0.03, 0.1 }, cf(x, y + 0.03, z - 1.4), kit.colors.white, {})
		if i % 4 == 2 then continue end -- a free place
		local q, paint = cf(x, y, z, i % 3 * 2 - 2), hex(paints[i % #paints + 1])
		add("Streets", "Car", { 4.3, 0.62, 1.78 }, q * cf(0, 0.6, 0), paint, { shadow = true })
		add("Streets", "CarGlass", { 2.3, 0.52, 1.6 }, q * cf(0.2, 1.15, 0), hex("#26313B"), {}).Reflectance = 0.15
		add("Streets", "Car", { 1.9, 0.08, 1.62 }, q * cf(0.2, 1.43, 0), paint, {})
		for _, w in { -1.35, 1.35 } do add("Streets", "Wheel", { 1.84, 0.64, 0.64 }, q * cf(w, 0.32, 0, 90), hex("#17191C"), { shape = "Cylinder" }) end
	end
	for _, p in { { -4, 30 }, { 9, 30 }, { 23, 27 }, { 12, 52 } } do
		local y = top(p[1], p[2])
		if y then
			add("Streets", "Lamp", { 5.5, 0.14, 0.14 }, cf(p[1], y + 2.75, p[2], 0, 0, 90), hex("#5B626A"), { shape = "Cylinder" })
			add("Streets", "Lamp", { 1.1, 0.1, 0.3 }, cf(p[1], y + 5.5, p[2]), hex("#5B626A"), {})
		end
	end
end
for _, t in D.water do
	triangle("Water", "Water", V3.new(t[1], t[2], t[3]), V3.new(t[4], t[5], t[6]), V3.new(t[7], t[8], t[9]), 0.6, hex("#7FC0C4"), { material = "Glass" })
end

-- Mountains: meadow, forest, rock and snow by the real height (St. Johann lies at about 570 m)
local function ground(real, steep, k)
	if real > 1000 then return hex("#F3F6FA"), "Snow" end
	if real > 700 then return hex(steep > 0.45 and "#8D9299" or "#B9BFC4"), "Slate" end
	if real > 60 or steep > 0.25 then return hex(k % 3 == 0 and "#4B7348" or "#426A44"), "Grass" end
	return hex("#86AD62"), "Grass"
end
local M = D.mountains
for i = 1, #M do
	local one, two = M[i], M[i % #M + 1]
	for k = 1, #one - 1 do
		local p = { one[k], two[k], two[k + 1], one[k + 1] }
		for half = 1, 2 do
			local t = half == 1 and { p[1], p[2], p[3] } or { p[1], p[3], p[4] }
			local v = {}
			for n = 1, 3 do v[n] = V3.new(t[n][1], t[n][2], t[n][3]) end
			local normal = (v[2] - v[1]):Cross(v[3] - v[1]).Unit
			local real = (t[1][4] + t[2][4] + t[3][4]) / 3
			local far = ((v[1] + v[2] + v[3]) / 3).Magnitude
			local color, material = ground(real, 1 - math.abs(normal.Y), i + k + half)
			triangle("Mountains", "Mountain", v[1], v[2], v[3], 6, air(color, far * 1.1), { material = material })
		end
	end
end
-- under everything, if the voxel ground is missing
add("Mountains", "Base", { 560, 1, 560 }, cf(0, -20, 0), hex("#7FA65E"), { material = "Grass" })

-- the name on EF2, seen from the door
logo.full(cf(48, 9.6, 33.6, 180), 1.6, groups.Campus)
for _, d in root:GetDescendants() do
	if d:IsA("BasePart") then d.CanCollide, d.CanQuery, d.CanTouch = false, false, false end
end
kit.save(root, "assets/maps/StJohann.rbxm")
for name, g in groups do
	local n = 0
	for _, d in g:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	print(name, n)
end
