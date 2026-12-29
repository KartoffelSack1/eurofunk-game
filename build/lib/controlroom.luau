-- Furniture and scenery for the Musterstadt control center. All sizes in meters, local to a CFrame.
-- R.on(parent, cf) -> pen with box, cyl (standing), rod (any two points), tube (soft curve), ball, neon.
-- Every small part is shadowless and does not collide unless the caller says so.
local kit = require("./kit")
local edesk = require("./edesk")
local roblox = kit.roblox
local CFrame, Color3, Vector3, Enum = roblox.CFrame, roblox.Color3, roblox.Vector3, roblox.Enum
local hex = Color3.fromHex
local R = {}

local K = {
	black = hex("#16191D"), dark = hex("#24282E"), mid = hex("#3B424B"), steel = hex("#A9AFB7"), chrome = hex("#D3D8DD"), white = hex("#EEF0F2"),
	oak = hex("#B98A5A"), oakDark = hex("#8E6239"), felt = hex("#54585D"), red = kit.colors.red, warm = hex("#FFE0B5"), cold = hex("#DCEBFF"),
	leaf = hex("#3F8A4A"), leaf2 = hex("#5BA85A"), leaf3 = hex("#2F6E3C"), soil = hex("#3A2B20"), paper = hex("#F3F1EA"),
}
R.colors = K

-- small deterministic random numbers, so every build gives the same map
function R.random(seed)
	return function(a, b)
		seed = (seed * 16807) % 2147483647
		local v = seed / 2147483647
		return if a then a + (b - a) * v else v
	end
end

function R.on(parent, cf)
	local pen = { cf = cf, parent = parent }
	local function put(name, size, c, color, material, o, shape)
		local p = { name = name, size = size, cf = c, color = color, material = material, parent = parent, shape = shape, collide = false, shadow = false }
		for k, v in o or {} do p[k] = v end
		return kit.part(p)
	end
	-- rot = { ry, rx, rz }
	function pen.box(name, size, pos, color, material, o, rot)
		rot = rot or {}
		return put(name, size, cf * kit.cf(pos[1], pos[2], pos[3], rot[1], rot[2], rot[3]), color, material, o)
	end
	function pen.cyl(name, d, h, pos, color, material, o) return put(name, { h, d, d }, cf * kit.cf(pos[1], pos[2], pos[3], 0, 0, 90), color, material, o, "Cylinder") end
	function pen.ball(name, d, pos, color, material, o) return put(name, { d, d, d }, cf * kit.cf(pos[1], pos[2], pos[3]), color, material, o, "Ball") end
	function pen.rod(name, a, b, d, color, material, o)
		local p, q = (cf * kit.cf(a[1], a[2], a[3])).Position, (cf * kit.cf(b[1], b[2], b[3])).Position
		local right = (q - p).Unit
		local back = right:Cross(if math.abs(right.Y) > 0.9 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)).Unit
		return put(name, { (q - p).Magnitude / kit.S, d, d }, CFrame.fromMatrix((p + q) / 2, right, back:Cross(right), back), color, material, o, "Cylinder")
	end
	-- soft curve through the points (Catmull-Rom), n pieces for each gap
	function pen.tube(name, pts, d, color, material, n, o)
		n = n or 5
		local last = pts[1]
		for i = 1, #pts - 1 do
			local p0, p1, p2, p3 = pts[math.max(i - 1, 1)], pts[i], pts[i + 1], pts[math.min(i + 2, #pts)]
			for k = 1, n do
				local t = k / n
				local v = {}
				for q = 1, 3 do
					v[q] = 0.5 * (2 * p1[q] + (p2[q] - p0[q]) * t + (2 * p0[q] - 5 * p1[q] + 4 * p2[q] - p3[q]) * t * t + (3 * p1[q] - p0[q] - 3 * p2[q] + p3[q]) * t * t * t)
				end
				pen.rod(name, last, v, d, color, material, o)
				last = v
			end
		end
	end
	function pen.neon(name, size, pos, color, rot) return pen.box(name, size, pos, color, "Neon", nil, rot) end
	-- a pen at another place, same parent
	function pen.at(x, y, z, ry, rx, rz) return R.on(parent, cf * kit.cf(x, y, z, ry, rx, rz)) end
	return pen
end

-- a light that shines from a small lens; shine = "Bottom" by default
function R.spot(part, o)
	local l = kit.light(part, { class = o.class or "SpotLight", range = o.range or 16, brightness = o.brightness or 1, color = o.color or K.warm })
	l.Face = Enum.NormalId[o.face or "Bottom"]
	l.Angle = o.angle or 70
	if o.shadows then l.Shadows = true end
	return l
end

-- ceiling spot in a black tube. y = ceiling height, o.drop = length of the tube
function R.downlight(parent, cf, o)
	o = o or {}
	local p = R.on(parent, cf)
	local h = o.drop or 0.16
	p.cyl("SpotTube", 0.1, h, { 0, -h / 2, 0 }, o.body or K.black, "Metal")
	p.cyl("SpotRing", 0.108, 0.012, { 0, -h + 0.004, 0 }, K.mid, "Metal")
	local lens = p.cyl("SpotLens", 0.076, 0.006, { 0, -h - 0.002, 0 }, o.lens or hex("#FFEBCD"), "Neon")
	if o.brightness then
		-- the light sits in a tiny box, because a standing cylinder has its faces turned
		local heart = p.box("SpotHeart", { 0.05, 0.05, 0.05 }, { 0, -h - 0.02, 0 }, K.white, nil, { transparency = 1 }, { 0, o.tilt or 0, 0 })
		R.spot(heart, o)
	end
	return lens
end

-- ---------- 24-hour operator chair; the person looks towards local -Z ----------
function R.chair(cf, parent, o)
	o = o or {}
	local m = kit.group(o.name or "OperatorChair", parent)
	local p = R.on(m, cf)
	local seat, trim = o.color or hex("#565C63"), o.trim or K.red
	for i = 0, 4 do
		local a = p.at(0, 0, 0, i * 72 + 18)
		a.box("Leg", { 0.05, 0.028, 0.3 }, { 0, 0.095, 0.165 }, K.steel, "Metal", nil, { 0, 7 })
		a.cyl("CastorPin", 0.02, 0.03, { 0, 0.075, 0.3 }, K.black)
		for _, s in { -1, 1 } do a.rod("Castor", { s * 0.007, 0.032, 0.31 }, { s * 0.028, 0.032, 0.31 }, 0.062, K.black) end
	end
	p.cyl("Hub", 0.09, 0.07, { 0, 0.115, 0 }, K.steel, "Metal")
	p.cyl("GasCover", 0.056, 0.14, { 0, 0.21, 0 }, K.black)
	p.cyl("GasLift", 0.03, 0.12, { 0, 0.33, 0 }, K.chrome, "Metal")
	p.box("Mechanism", { 0.18, 0.05, 0.26 }, { 0, 0.395, 0.03 }, K.black, "Metal")
	p.rod("Lever", { 0.09, 0.395, -0.03 }, { 0.27, 0.39, -0.03 }, 0.014, K.black)
	-- seat: shell, cushion with round front, bolsters
	p.box("SeatShell", { 0.5, 0.03, 0.47 }, { 0, 0.43, 0 }, K.black)
	p.box("Seat", { 0.42, 0.075, 0.44 }, { 0, 0.482, 0.01 }, seat, "Leather", { collide = true, shadow = true })
	p.rod("SeatFront", { -0.21, 0.478, -0.21 }, { 0.21, 0.478, -0.21 }, 0.082, seat, "Leather")
	for _, s in { -1, 1 } do
		p.rod("SeatBolster", { s * 0.225, 0.487, -0.2 }, { s * 0.225, 0.487, 0.22 }, 0.092, seat, "Leather")
		p.ball("SeatCorner", 0.092, { s * 0.225, 0.487, -0.2 }, seat, "Leather")
		p.rod("Piping", { s * 0.18, 0.522, -0.2 }, { s * 0.18, 0.522, 0.22 }, 0.01, trim)
	end
	-- back: stacked pads follow the spine
	local prev = { 0.55, 0.235 }
	for i, q in { { 0.68, 0.222, 0.4, 0.075 }, { 0.8, 0.23, 0.42, 0.07 }, { 0.92, 0.248, 0.43, 0.066 }, { 1.04, 0.272, 0.42, 0.062 }, { 1.15, 0.3, 0.38, 0.058 } } do
		local dy, dz = q[1] - prev[1], q[2] - prev[2]
		local tilt = math.deg(math.atan(dz / dy))
		local len = math.sqrt(dy * dy + dz * dz)
		p.box("Back", { q[3] - 0.06, len - 0.008, q[4] }, { 0, (q[1] + prev[1]) / 2, (q[2] + prev[2]) / 2 }, seat, "Leather", { collide = i == 2, shadow = true }, { 0, tilt })
		p.box("BackShell", { q[3] - 0.04, len + 0.004, 0.02 }, { 0, (q[1] + prev[1]) / 2, (q[2] + prev[2]) / 2 + q[4] / 2 + 0.008 }, K.black, nil, nil, { 0, tilt })
		for _, s in { -1, 1 } do
			p.rod("BackBolster", { s * (q[3] / 2 - 0.01), prev[1], prev[2] - 0.012 }, { s * (q[3] / 2 - 0.01), q[1], q[2] - 0.012 }, 0.075, seat, "Leather")
		end
		prev = q
	end
	p.rod("BackTop", { -0.16, 1.155, 0.3 }, { 0.16, 1.155, 0.3 }, 0.062, seat, "Leather")
	p.box("BackBadge", { 0.1, 0.022, 0.004 }, { 0, 1.1, 0.33 }, trim, nil, nil, { 0, 14 })
	p.tube("Spine", { { 0, 0.4, 0.12 }, { 0, 0.42, 0.24 }, { 0, 0.5, 0.285 }, { 0, 0.72, 0.285 }, { 0, 0.98, 0.318 } }, 0.05, hex("#4A4E53"), "Metal", 2)
	for _, s in { -1, 1 } do p.rod("HeadPost", { s * 0.06, 1.12, 0.3 }, { s * 0.06, 1.27, 0.315 }, 0.014, K.chrome, "Metal") end
	p.box("Headrest", { 0.25, 0.12, 0.05 }, { 0, 1.31, 0.3 }, seat, "Leather", nil, { 0, 6 })
	for _, s in { -1, 1 } do p.rod("HeadRound", { s * 0.125, 1.252, 0.292 }, { s * 0.125, 1.368, 0.304 }, 0.056, seat, "Leather") end
	for _, y in { 1.252, 1.368 } do p.rod("HeadRound", { -0.125, y, if y > 1.3 then 0.304 else 0.292 }, { 0.125, y, if y > 1.3 then 0.304 else 0.292 }, 0.05, seat, "Leather") end
	for _, s in { -1, 1 } do
		p.tube("ArmFrame", { { s * 0.2, 0.42, 0.06 }, { s * 0.3, 0.44, 0.06 }, { s * 0.305, 0.68, 0.05 } }, 0.032, K.black, "Metal", 3)
		p.box("Armrest", { 0.085, 0.032, 0.2 }, { s * 0.3, 0.7, 0.01 }, K.black, "Leather")
		for _, z in { -0.09, 0.11 } do p.cyl("ArmrestEnd", 0.085, 0.032, { s * 0.3, 0.7, z }, K.black, "Leather") end
	end
	return m
end

-- ---------- desk objects ----------
function R.mug(cf, parent, color)
	local p = R.on(parent, cf)
	p.cyl("Mug", 0.08, 0.095, { 0, 0.0475, 0 }, color)
	p.cyl("Coffee", 0.068, 0.002, { 0, 0.0955, 0 }, hex("#3B2212"))
	p.tube("MugHandle", { { 0.036, 0.075, 0 }, { 0.066, 0.068, 0 }, { 0.066, 0.034, 0 }, { 0.036, 0.024, 0 } }, 0.011, color, nil, 1)
end
function R.notebook(cf, parent, color)
	local p = R.on(parent, cf)
	p.box("Notebook", { 0.17, 0.016, 0.24 }, { 0, 0.008, 0 }, color, "Leather")
	p.box("NotebookPages", { 0.162, 0.01, 0.236 }, { 0.006, 0.0085, 0.002 }, K.paper)
	p.box("NotebookBand", { 0.008, 0.018, 0.242 }, { 0.06, 0.0085, 0 }, K.black)
	p.rod("Pen", { 0.11, 0.006, -0.07 }, { 0.12, 0.006, 0.07 }, 0.01, K.black)
	p.rod("PenTip", { 0.12, 0.006, 0.07 }, { 0.121, 0.006, 0.083 }, 0.006, K.chrome, "Metal")
end
function R.headset(cf, parent)
	local p = R.on(parent, cf)
	p.cyl("StandFoot", 0.12, 0.012, { 0, 0.006, 0 }, K.black, "Metal")
	p.rod("StandPole", { 0, 0.01, 0 }, { 0, 0.25, 0 }, 0.014, K.steel, "Metal")
	p.box("StandHead", { 0.05, 0.02, 0.05 }, { 0, 0.255, 0 }, K.black)
	local arc = {}
	for i = 0, 8 do local a = math.rad(-8 + i * 24.5) table.insert(arc, { 0.082 * math.cos(a), 0.185 + 0.09 * math.sin(a), 0 }) end
	p.tube("HeadsetBand", arc, 0.016, K.dark, nil, 1)
	for _, s in { -1, 1 } do
		p.rod("HeadsetPad", { s * 0.062, 0.165, 0 }, { s * 0.08, 0.165, 0 }, 0.07, hex("#0E1013"), "Leather")
		p.rod("HeadsetCup", { s * 0.08, 0.165, 0 }, { s * 0.097, 0.165, 0 }, 0.062, K.mid)
	end
	p.tube("HeadsetMic", { { -0.09, 0.15, 0.01 }, { -0.088, 0.105, 0.05 }, { -0.05, 0.085, 0.085 } }, 0.007, K.black, nil, 3)
	p.ball("HeadsetMicTip", 0.02, { -0.05, 0.085, 0.085 }, K.black)
end
function R.deskLamp(cf, parent, brightness)
	local p = R.on(parent, cf)
	p.cyl("LampFoot", 0.16, 0.018, { 0, 0.009, 0 }, K.black, "Metal")
	p.rod("LampArm", { 0, 0.02, 0 }, { 0.03, 0.27, -0.08 }, 0.014, K.steel, "Metal")
	p.ball("LampJoint", 0.03, { 0.03, 0.27, -0.08 }, K.black)
	p.rod("LampArm", { 0.03, 0.27, -0.08 }, { -0.01, 0.4, 0.13 }, 0.014, K.steel, "Metal")
	p.box("LampHead", { 0.24, 0.016, 0.055 }, { -0.05, 0.4, 0.15 }, K.black, "Metal", nil, { -14 })
	local g = p.box("LampGlow", { 0.22, 0.004, 0.04 }, { -0.05, 0.39, 0.15 }, hex("#FFDFA8"), "Neon", nil, { -14 })
	if brightness then R.spot(g, { class = "SurfaceLight", range = 5, brightness = brightness, angle = 110 }) end
end
function R.towerLight(cf, parent, on)
	local p = R.on(parent, cf)
	p.cyl("TowerFoot", 0.07, 0.015, { 0, 0.0075, 0 }, K.black)
	p.cyl("TowerPole", 0.016, 0.2, { 0, 0.11, 0 }, K.steel, "Metal")
	for i, c in { { hex("#2FD07A"), hex("#1E4A33") }, { hex("#FFB43B"), hex("#54401D") }, { hex("#FF3B4E"), hex("#54202A") } } do
		p.cyl("TowerLight", 0.05, 0.05, { 0, 0.235 + (i - 1) * 0.054, 0 }, c[if i == on then 1 else 2], if i == on then "Neon" else "SmoothPlastic")
		p.cyl("TowerRing", 0.054, 0.005, { 0, 0.262 + (i - 1) * 0.054, 0 }, K.black)
	end
	p.cyl("TowerCap", 0.05, 0.012, { 0, 0.376, 0 }, K.black)
end

-- ---------- plants ----------
-- kind "bush" (big arching leaves), "snake" (tall blades) or "small"
function R.plant(cf, parent, o)
	o = o or {}
	local m = kit.group("Plant", parent)
	local p, rnd = R.on(m, cf), R.random(o.seed or 7)
	local small = o.kind == "small"
	local pd, ph = if small then 0.13 else 0.4, if small then 0.12 else 0.42
	p.cyl("Pot", pd, ph, { 0, ph / 2, 0 }, o.pot or hex("#D9DBDD"), nil, { collide = not small, shadow = not small })
	p.cyl("PotRim", pd * 1.05, ph * 0.08, { 0, ph * 0.96, 0 }, o.pot or hex("#D9DBDD"))
	p.cyl("Soil", pd * 0.9, 0.01, { 0, ph + 0.002, 0 }, K.soil)
	local h = (o.h or if small then 0.32 else 1.5) - ph
	local cols = { K.leaf, K.leaf2, K.leaf3 }
	if o.kind == "snake" then
		for i = 1, 14 do
			local l = h * rnd(0.6, 1)
			local a = p.at(0, ph, 0, i * 137)
			a.box("Leaf", { 0.075, l * 0.7, 0.012 }, { 0, l * 0.34, 0.06 }, cols[i % 3 + 1], nil, { shadow = i % 3 == 0 }, { 0, 6 })
			a.box("LeafTip", { 0.05, l * 0.36, 0.01 }, { 0, l * 0.82, 0.125 }, cols[(i + 1) % 3 + 1], nil, nil, { 0, 10 })
		end
	else
		for i = 1, if small then 7 else 15 do -- stem, then a leaf in three bent pieces
			local a = p.at(0, ph, 0, i * 137.5)
			local up, out = h * rnd(0.25, 0.86), h * rnd(0.12, 0.34)
			local s = if small then 0.24 else 1
			a.rod("Stem", { 0, 0, 0.02 * s }, { 0, up, out }, 0.012 * s + 0.003, K.leaf3)
			local w, l = 0.15 * s * rnd(0.8, 1.2), 0.17 * s * rnd(0.85, 1.2)
			local b, c = a.at(0, up, out, rnd(-25, 25), rnd(-32, -8)), cols[i % 3 + 1]
			b.box("Leaf", { w * 0.75, 0.008, l }, { 0, 0, l * 0.45 }, c, nil, { shadow = i % 2 == 0 and not small })
			local d = b.at(0, 0, l * 0.93, 0, 24)
			d.box("Leaf", { w, 0.008, l }, { 0, 0, l * 0.45 }, c, nil, { shadow = i % 2 == 0 and not small })
			local e = d.at(0, 0, l * 0.93, 0, 26)
			e.box("Leaf", { w * 0.6, 0.008, l * 0.7 }, { 0, 0, l * 0.3 }, c)
		end
	end
	return m
end

-- ---------- walls and floor ----------
-- wood slats in front of dark felt on a wall: local X along the wall, +Z into the room, origin = left bottom
function R.slats(cf, parent, w, h, o)
	o = o or {}
	local p, rnd = R.on(parent, cf), R.random(o.seed or 3)
	p.box("SlatFelt", { w, h, 0.012 }, { w / 2, h / 2, 0.006 }, o.felt or hex("#1B1F24"), "Fabric")
	local pitch = o.pitch or 0.075
	local n = math.floor(w / pitch)
	local tones = { hex("#B5875A"), hex("#A97B4E"), hex("#C09467"), hex("#9F7246") }
	for i = 1, n do
		p.box("Slat", { pitch * 0.56, h, 0.026 }, { (i - 0.5) * w / n, h / 2, 0.025 }, o.color or tones[math.floor(rnd() * 4) + 1], "Wood")
	end
end
-- felt panels with shadow gaps
function R.panels(cf, parent, w, h, o)
	o = o or {}
	local p = R.on(parent, cf)
	p.box("PanelGap", { w, h, 0.01 }, { w / 2, h / 2, 0.005 }, K.black)
	local nx, ny = o.nx or math.max(1, math.floor(w / 0.6 + 0.5)), o.ny or 1
	for i = 1, nx do for j = 1, ny do
		local c = o.color or K.felt
		if o.tones then c = o.tones[(i * 3 + j * 2) % #o.tones + 1] end
		p.box("Panel", { w / nx - 0.012, h / ny - 0.012, 0.022 }, { (i - 0.5) * w / nx, (j - 0.5) * h / ny, 0.018 }, c, o.material or "Fabric")
	end end
end
function R.carpet(parent, cf, x0, x1, z0, z1, size, tones, seed)
	local p, rnd = R.on(parent, cf), R.random(seed or 5)
	local nx, nz = math.floor((x1 - x0) / size + 0.5), math.floor((z1 - z0) / size + 0.5)
	local sx, sz = (x1 - x0) / nx, (z1 - z0) / nz
	for i = 1, nx do for j = 1, nz do
		p.box("CarpetTile", { sx - 0.004, 0.006, sz - 0.004 }, { x0 + (i - 0.5) * sx, 0.001, z0 + (j - 0.5) * sz }, tones[math.floor(rnd() * #tones) + 1], "Carpet")
	end end
end
-- floor box with sockets, flush with the floor
function R.floorBox(cf, parent)
	local p = R.on(parent, cf)
	p.box("FloorBox", { 0.26, 0.006, 0.26 }, { 0, 0.005, 0 }, K.steel, "Metal")
	p.box("FloorBoxLid", { 0.23, 0.006, 0.23 }, { 0, 0.006, 0 }, K.mid, "Metal")
	p.box("FloorBoxGrip", { 0.06, 0.004, 0.02 }, { 0, 0.0095, 0.08 }, K.black)
	p.box("FloorBoxBrush", { 0.1, 0.004, 0.02 }, { 0, 0.0095, -0.095 }, K.black)
end
function R.grille(cf, parent, w, d)
	local p = R.on(parent, cf)
	p.box("GrilleFrame", { w, 0.006, d }, { 0, 0.004, 0 }, K.steel, "Metal")
	local g = edesk.face(p.box("GrilleFace", { w - 0.03, 0.006, d - 0.03 }, { 0, 0.006, 0 }, K.mid, "Metal"), "Top", 70, false)
	for i = 0, 15 do for k = 0, 2 do edesk.box(g, 0.03 + k * 0.325, 0.03 + i * 0.06, 0.29, 0.034, K.black, 0.4) end end
end

-- ---------- wall things: origin on the wall, +Z into the room ----------
function R.clock(cf, parent, d)
	local p = R.on(parent, cf)
	p.rod("ClockRim", { 0, 0, 0 }, { 0, 0, 0.045 }, d, K.black, "Metal")
	p.rod("ClockFace", { 0, 0, 0.04 }, { 0, 0, 0.048 }, d * 0.92, K.white)
	for i = 0, 11 do p.at(0, 0, 0.049, 0, 0, i * 30).box("ClockMark", { if i % 3 == 0 then 0.014 else 0.006, d * 0.07, 0.003 }, { 0, d * 0.4, 0 }, K.black) end
	p.at(0, 0, 0.052, 0, 0, -290).box("ClockHand", { 0.014, d * 0.25, 0.003 }, { 0, d * 0.1, 0 }, K.black)
	p.at(0, 0, 0.055, 0, 0, -246).box("ClockHand", { 0.01, d * 0.38, 0.003 }, { 0, d * 0.16, 0 }, K.black)
	p.at(0, 0, 0.058, 0, 0, -120).box("ClockHand", { 0.004, d * 0.42, 0.003 }, { 0, d * 0.15, 0 }, K.red)
	p.rod("ClockHub", { 0, 0, 0.05 }, { 0, 0, 0.062 }, 0.02, K.red)
end
function R.whiteboard(cf, parent, w, h, draw)
	local p = R.on(parent, cf)
	p.box("BoardBack", { w, h, 0.02 }, { 0, 0, 0.012 }, K.steel, "Metal", { shadow = true })
	local face = p.box("BoardFace", { w - 0.04, h - 0.04, 0.006 }, { 0, 0, 0.022 }, hex("#F7F8F9"))
	for _, s in { -1, 1 } do for _, t in { -1, 1 } do p.box("BoardCorner", { 0.045, 0.045, 0.03 }, { s * (w / 2 - 0.02), t * (h / 2 - 0.02), 0.016 }, K.mid) end end
	p.box("BoardTray", { w * 0.6, 0.014, 0.07 }, { 0, -h / 2 - 0.005, 0.05 }, K.steel, "Metal")
	for i, c in { K.red, hex("#2566B0"), hex("#2F8F4E"), K.black } do p.rod("Marker", { -0.24 + i * 0.12, -h / 2 + 0.011, 0.05 }, { -0.13 + i * 0.12, -h / 2 + 0.011, 0.05 }, 0.016, c) end
	p.box("BoardSponge", { 0.11, 0.03, 0.045 }, { w * 0.24, -h / 2 + 0.018, 0.05 }, hex("#2B66A8"))
	draw(edesk.face(face, "Back", 110, hex("#F7F8F9")))
end
function R.coat(p, x, y, color, long)
	-- a jacket on a hook: shoulders, body folds, sleeves
	p.box("Hook", { 0.02, 0.05, 0.05 }, { x, y + 0.02, 0.03 }, K.chrome, "Metal")
	p.rod("CoatShoulder", { x - 0.17, y - 0.07, 0.075 }, { x, y - 0.02, 0.075 }, 0.085, color, "Fabric")
	p.rod("CoatShoulder", { x + 0.17, y - 0.07, 0.075 }, { x, y - 0.02, 0.075 }, 0.085, color, "Fabric")
	p.box("CoatBody", { 0.34, long, 0.09 }, { x, y - 0.06 - long / 2, 0.075 }, color, "Fabric", { shadow = true })
	p.box("CoatZip", { 0.012, long - 0.06, 0.004 }, { x, y - 0.09 - long / 2, 0.122 }, K.black)
	for _, s in { -1, 1 } do
		p.rod("CoatSleeve", { x + s * 0.19, y - 0.08, 0.075 }, { x + s * 0.215, y - 0.06 - long * 0.86, 0.085 }, 0.085, color, "Fabric")
		p.rod("CoatFold", { x + s * 0.09, y - 0.12, 0.12 }, { x + s * 0.11, y - 0.05 - long, 0.116 }, 0.03, color, "Fabric")
	end
	p.rod("CoatCollar", { x - 0.06, y - 0.03, 0.1 }, { x + 0.06, y - 0.03, 0.1 }, 0.05, color, "Fabric")
end
function R.coatRack(cf, parent, w, colors)
	local p = R.on(parent, cf)
	p.box("RackBoard", { w, 0.14, 0.025 }, { 0, 1.72, 0.013 }, K.oak, "Wood")
	p.box("HatShelf", { w, 0.025, 0.26 }, { 0, 1.95, 0.13 }, K.oak, "Wood")
	for _, s in { -1, 1 } do p.box("ShelfArm", { 0.02, 0.2, 0.2 }, { s * (w / 2 - 0.06), 1.86, 0.1 }, K.black, "Metal", nil) end
	local n = #colors
	for i, c in colors do
		local x = -w / 2 + (i - 0.5) * w / n
		if c then R.coat(p, x, 1.7, c, if i % 2 == 0 then 0.78 else 0.66) else p.box("Hook", { 0.02, 0.05, 0.05 }, { x, 1.72, 0.04 }, K.chrome, "Metal") end
	end
	p.cyl("Helmet", 0.26, 0.05, { -w * 0.2, 1.99, 0.13 }, hex("#F2C230"))
	p.ball("HelmetTop", 0.22, { -w * 0.2, 2.02, 0.13 }, hex("#F2C230"))
end
function R.bin(cf, parent, color, h)
	local p = R.on(parent, cf)
	h = h or 0.34
	p.cyl("Bin", 0.26, h, { 0, h / 2, 0 }, color or K.mid, "Metal", { shadow = true })
	p.cyl("BinRim", 0.272, 0.015, { 0, h - 0.004, 0 }, K.black, "Metal")
	p.cyl("BinHole", 0.24, 0.004, { 0, h + 0.004, 0 }, K.black)
	p.ball("BinPaper", 0.09, { 0.03, h - 0.01, 0.02 }, K.paper)
	p.ball("BinPaper", 0.075, { -0.05, h - 0.01, -0.03 }, K.paper)
end

-- ---------- trees: a dark core with many soft lumps, lighter towards the sun ----------
-- blobs = { {x, y, z, diameter}, ... }, n = lumps for each blob
function R.crown(parent, cf, blobs, n, seed, cols)
	local p, rnd = R.on(parent, cf), R.random(seed)
	for _, b in blobs do
		p.ball("CrownCore", b[4] * 0.9, { b[1], b[2], b[3] }, cols[1], "LeafyGrass", { shadow = true })
		for i = 1, n do -- spread evenly over the ball, without the underside
			local u = 1 - (i - 0.5) / n * 1.5
			local a = i * 2.4 + rnd(-0.25, 0.25)
			local r, q = b[4] * 0.42, math.sqrt(math.max(0, 1 - u * u))
			local tone = math.clamp(math.floor(2.6 + u * 1.9 + rnd(-0.5, 0.7)), 1, #cols)
			p.ball("CrownLump", b[4] * rnd(0.3, 0.46) * (12 / n) ^ 0.3, { b[1] + r * q * math.cos(a), b[2] + r * u, b[3] + r * q * math.sin(a) }, cols[tone], "LeafyGrass", { shadow = i % 3 == 0 })
		end
	end
end
R.greens = {
	oak = { hex("#2F5C2C"), hex("#3B7034"), hex("#4A853E"), hex("#5C9A49"), hex("#74AE57") },
	light = { hex("#4B7A34"), hex("#5D9140"), hex("#74A84C"), hex("#8ABB5A"), hex("#A3CC6E") },
	pine = { hex("#1F4430"), hex("#285338"), hex("#326342"), hex("#3E744D") },
}
function R.tree(cf, parent, s, kind, seed, o)
	local m = kit.group("Tree", parent)
	local p, rnd = R.on(m, cf), R.random(seed)
	local bark = if kind == "light" then hex("#CFCBC1") else hex("#6A4C36")
	local solid = { collide = true, shadow = true }
	p.rod("Trunk", { 0, -0.1, 0 }, { 0.04 * s, 1.3 * s, 0 }, 0.3 * s, bark, "Wood", solid)
	p.rod("Trunk", { 0.04 * s, 1.25 * s, 0 }, { -0.03 * s, 2.4 * s, 0.05 * s }, 0.27 * s, bark, "Wood", solid)
	for i = 0, 2 do local a = i * 2.09 + 0.4 p.rod("Root", { 0.05 * math.cos(a) * s, 0.24 * s, 0.05 * math.sin(a) * s }, { 0.34 * math.cos(a) * s, -0.06, 0.34 * math.sin(a) * s }, 0.12 * s, bark, "Wood") end
	for i = 0, 3 do
		local a = i * 1.6 + rnd(0, 1)
		p.rod("Branch", { 0, (1.5 + i * 0.15) * s, 0 }, { 0.8 * math.cos(a) * s, (2.4 + i * 0.12) * s, 0.8 * math.sin(a) * s }, 0.1 * s, bark, "Wood")
	end
	if kind == "light" then for i = 1, 11 do p.at(0.02 * s, (0.15 + i * 0.105) * s, 0, i * 137).box("BarkMark", { rnd(0.05, 0.13) * s, rnd(0.015, 0.035) * s, 0.02 }, { 0, 0, 0.147 * s }, hex("#3A3632")) end end
	local blobs = { { 0, 3.1, 0, 2.3 }, { rnd(0.6, 0.9), 2.65, rnd(-0.3, 0.5), 1.6 }, { rnd(-0.95, -0.6), 2.7, rnd(-0.5, 0.2), 1.7 }, { rnd(-0.2, 0.3), 2.75, rnd(0.6, 0.9), 1.5 }, { rnd(-0.2, 0.2), 3.95, rnd(-0.3, 0.1), 1.5 } }
	for _, b in blobs do for k = 1, 4 do b[k] *= s end end
	R.crown(m, cf, blobs, o or 14, seed + 9, R.greens[if kind == "light" then "light" else "oak"])
	return m
end
-- pine for the distance: stacked rings of turned blocks
function R.pine(cf, parent, h, seed)
	local p, rnd = R.on(parent, cf), R.random(seed)
	p.cyl("Trunk", h * 0.05, h * 0.3, { 0, h * 0.1, 0 }, hex("#54402F"), "Wood")
	for i = 0, 5 do
		local w = h * 0.42 * (1 - i / 6.4)
		for k = 0, 1 do p.box("Needles", { w, h * 0.12, w }, { 0, h * (0.22 + i * 0.125), 0 }, R.greens.pine[(i + k) % 4 + 1], "LeafyGrass", { shadow = k == 0 }, { k * 45 + rnd(-9, 9), rnd(-6, 6), rnd(-6, 6) }) end
	end
	p.box("Needles", { h * 0.05, h * 0.2, h * 0.05 }, { 0, h * 0.96, 0 }, R.greens.pine[4], "LeafyGrass")
end
-- box hedge made of leaf blocks
function R.hedge(parent, cf, x0, x1, z0, z1, h, seed)
	local p, rnd = R.on(parent, cf), R.random(seed)
	p.box("Hedge", { x1 - x0 - 0.08, h, z1 - z0 - 0.08 }, { (x0 + x1) / 2, h / 2 - 0.03, (z0 + z1) / 2 }, hex("#35642F"), "LeafyGrass", { collide = true, shadow = true })
	local n = math.floor(((x1 - x0) * (z1 - z0) + (x1 - x0 + z1 - z0) * h) * 5.5)
	for _ = 1, n do
		local x, y, z = rnd(x0, x1), rnd(0.05, h), rnd(z0, z1)
		local side = rnd()
		if side < 0.4 then y = h - 0.03 elseif side < 0.7 then z = if rnd() < 0.25 then z0 + 0.03 else z1 - 0.03 else x = if rnd() < 0.5 then x0 + 0.03 else x1 - 0.03 end
		p.box("HedgeLeaves", { rnd(0.26, 0.44), rnd(0.12, 0.2), rnd(0.26, 0.44) }, { x, y, z }, R.greens.oak[math.floor(rnd() * 3) + 2 + (if side < 0.4 then 1 else 0)], "LeafyGrass", nil, { rnd(0, 360), rnd(-30, 30), rnd(-30, 30) })
	end
end

-- ---------- street and houses ----------
function R.house(cf, parent, o)
	local m = kit.group("House", parent)
	local p = R.on(m, cf) -- front looks to local -Z
	local w, h, d = o.w or 7, o.h or 3, o.d or 6
	local roofH = o.roof or 2.2
	p.box("HouseBase", { w + 0.1, 0.4, d + 0.1 }, { 0, 0.1, 0 }, hex("#8B8D90"), "Concrete")
	p.box("HouseWall", { w, h, d }, { 0, h / 2, 0 }, o.wall, nil, { shadow = true })
	-- roof: two tilted plates with overhang, gable wedges below
	local run = d / 2 + 0.45
	local tilt = math.deg(math.atan(roofH / (d / 2)))
	local len = run / math.cos(math.rad(tilt))
	for _, s in { -1, 1 } do
		p.box("HouseGable", { w - 0.02, roofH, d / 2 }, { 0, h + roofH / 2, s * d / 4 }, o.wall, nil, { class = "WedgePart" }, { if s < 0 then 0 else 180 })
		p.box("HouseRoof", { w + 0.7, 0.13, len }, { 0, h + roofH - (run / 2) * math.tan(math.rad(tilt)) + 0.08, s * run / 2 }, o.roofColor, "ClayRoofTiles", { shadow = true }, { 0, s * tilt })
		for i = 1, 2 do -- tile rows
			local t = i / 3
			p.box("RoofRow", { w + 0.7, 0.03, 0.05 }, { 0, h + roofH - run * t * math.tan(math.rad(tilt)) + 0.165, s * run * t }, o.roofColor:Lerp(hex("#000000"), 0.25), nil, nil, { 0, s * tilt })
		end
		p.rod("Gutter", { -w / 2 - 0.35, h - 0.27, s * (run + 0.03) }, { w / 2 + 0.35, h - 0.27, s * (run + 0.03) }, 0.12, hex("#6D7378"), "Metal")
		p.rod("Drain", { s * (w / 2 - 0.1), 0, -d / 2 - 0.06 }, { s * (w / 2 - 0.1), h - 0.1, -d / 2 - 0.06 }, 0.07, hex("#6D7378"), "Metal")
	end
	p.rod("RoofRidge", { -w / 2 - 0.35, h + roofH + 0.12, 0 }, { w / 2 + 0.35, h + roofH + 0.12, 0 }, 0.16, o.roofColor)
	p.box("Chimney", { 0.55, 1.5, 0.55 }, { w * 0.27, h + roofH * 0.85, 0.9 }, hex("#97604A"), "Brick", { shadow = true })
	p.box("ChimneyTop", { 0.68, 0.1, 0.68 }, { w * 0.27, h + roofH * 0.85 + 0.78, 0.9 }, hex("#6D7378"))
	local z = -d / 2
	local function window(x, y, ww, wh)
		p.box("WindowFrame", { ww + 0.14, wh + 0.14, 0.06 }, { x, y, z - 0.02 }, K.white)
		p.box("WindowGlass", { ww, wh, 0.05 }, { x, y, z - 0.035 }, hex("#40566A"), nil)
		p.box("WindowBar", { 0.05, wh, 0.05 }, { x, y, z - 0.045 }, K.white)
		p.box("WindowBar", { ww, 0.04, 0.05 }, { x, y + wh * 0.18, z - 0.045 }, K.white)
		p.box("WindowSill", { ww + 0.26, 0.06, 0.16 }, { x, y - wh / 2 - 0.09, z - 0.07 }, hex("#B9BCBF"))
		for _, s in { -1, 1 } do p.box("Shutter", { ww * 0.4, wh + 0.1, 0.05 }, { x + s * (ww * 0.72 + 0.06), y, z - 0.03 }, o.shutter or hex("#5D7566")) end
	end
	window(-w * 0.31, 1.6, 0.95, 1.2)
	window(w * 0.31, 1.6, 0.95, 1.2)
	p.box("DoorFrame", { 1.14, 2.22, 0.06 }, { 0, 1.1, z - 0.02 }, K.white)
	p.box("HouseDoor", { 0.95, 2.1, 0.06 }, { 0, 1.05, z - 0.035 }, o.shutter or hex("#6B4A33"), "Wood")
	p.box("DoorWindow", { 0.4, 0.5, 0.03 }, { 0, 1.6, z - 0.06 }, hex("#40566A"))
	p.box("DoorStep", { 1.5, 0.14, 0.8 }, { 0, 0.05, z - 0.4 }, hex("#A9ACAF"), "Concrete")
	p.box("DoorRoof", { 1.7, 0.08, 0.95 }, { 0, 2.42, z - 0.42 }, o.roofColor, nil, { shadow = true }, { 0, -9 })
	for _, x in { -w * 0.31, w * 0.31 } do p.box("FlowerBox", { 1.0, 0.16, 0.16 }, { x, 0.99, z - 0.12 }, hex("#B8404F"), "LeafyGrass") end
	return m
end
function R.fence(parent, cf, x0, x1, h)
	local p = R.on(parent, cf)
	local n = math.floor((x1 - x0) / 0.3)
	for i = 0, n do p.box("Picket", { 0.09, h, 0.03 }, { x0 + i * (x1 - x0) / n, h / 2, 0 }, hex("#E7E4DC")) end
	for _, y in { 0.3, 0.75 } do p.box("FenceRail", { x1 - x0, 0.06, 0.04 }, { (x0 + x1) / 2, h * y, 0.03 }, hex("#D6D2C8")) end
end
-- a small car, no brand; front looks to local -Z
function R.car(cf, parent, color)
	local m = kit.group("SmallCar", parent)
	local p = R.on(m, cf)
	local glass, solid = hex("#1E2A33"), { collide = true, shadow = true }
	p.box("CarSill", { 1.66, 0.16, 3.7 }, { 0, 0.3, 0 }, K.black)
	p.box("CarBody", { 1.72, 0.4, 3.5 }, { 0, 0.56, 0 }, color, nil, solid)
	for _, z in { -1.75, 1.75 } do
		p.rod("CarBumper", { -0.72, 0.5, z }, { 0.72, 0.5, z }, 0.36, color)
		for _, s in { -1, 1 } do p.cyl("CarCorner", 0.36, 0.3, { s * 0.68, 0.53, z }, color) end
		p.rod("CarLip", { -0.7, 0.32, z * 1.04 }, { 0.7, 0.32, z * 1.04 }, 0.14, K.black)
	end
	p.box("CarHood", { 1.6, 0.14, 1.0 }, { 0, 0.78, -1.28 }, color, nil, { shadow = true }, { 0, -6 })
	p.box("CarBoot", { 1.64, 0.18, 0.7 }, { 0, 0.8, 1.45 }, color)
	-- cabin
	p.box("CarCabin", { 1.44, 0.5, 1.5 }, { 0, 1.05, 0.45 }, glass, "Glass", solid)
	p.box("CarScreen", { 1.44, 0.5, 0.75 }, { 0, 1.05, -0.67 }, glass, "Glass", { class = "WedgePart" })
	p.box("CarRear", { 1.44, 0.5, 0.42 }, { 0, 1.05, 1.41 }, glass, "Glass", { class = "WedgePart" }, { 180 })
	p.box("CarRoof", { 1.42, 0.06, 1.62 }, { 0, 1.32, 0.42 }, color, nil, { shadow = true })
	for _, s in { -1, 1 } do
		p.rod("RoofEdge", { s * 0.7, 1.31, -0.36 }, { s * 0.7, 1.31, 1.22 }, 0.075, color)
		p.rod("PillarA", { s * 0.72, 0.82, -1.03 }, { s * 0.71, 1.31, -0.33 }, 0.07, color)
		p.rod("PillarC", { s * 0.72, 0.82, 1.6 }, { s * 0.71, 1.31, 1.2 }, 0.1, color)
		p.box("PillarB", { 0.03, 0.5, 0.09 }, { s * 0.72, 1.06, 0.42 }, color)
		p.box("DoorLine", { 0.006, 0.4, 0.012 }, { s * 0.862, 0.6, 0.42 }, K.black)
		p.box("DoorLine", { 0.006, 0.4, 0.012 }, { s * 0.862, 0.6, -0.72 }, K.black)
		p.box("DoorGrip", { 0.02, 0.025, 0.16 }, { s * 0.868, 0.7, 0.24 }, K.chrome, "Metal")
		p.box("CarMirror", { 0.17, 0.12, 0.1 }, { s * 0.88, 0.9, -0.78 }, color)
		for _, z in { -1.15, 1.15 } do
			p.rod("WheelArch", { s * 0.6, 0.36, z }, { s * 0.872, 0.36, z }, 0.76, K.black)
			p.rod("Wheel", { s * 0.66, 0.31, z }, { s * 0.89, 0.31, z }, 0.62, hex("#121315"), nil, { shadow = true })
			p.rod("Rim", { s * 0.8, 0.31, z }, { s * 0.9, 0.31, z }, 0.42, hex("#AEB4BA"), "Metal")
			p.rod("RimHub", { s * 0.8, 0.31, z }, { s * 0.908, 0.31, z }, 0.11, K.black)
			for i = 0, 4 do local a = i * 1.257 p.rod("RimGap", { s * 0.85, 0.31 + 0.13 * math.cos(a), z + 0.13 * math.sin(a) }, { s * 0.904, 0.31 + 0.13 * math.cos(a), z + 0.13 * math.sin(a) }, 0.085, K.black) end
		end
		p.box("CarLight", { 0.36, 0.13, 0.06 }, { s * 0.56, 0.68, -1.88 }, hex("#F4F8FF"), "Glass")
		p.box("CarTail", { 0.3, 0.14, 0.05 }, { s * 0.6, 0.7, 1.9 }, hex("#C31F2C"))
	end
	p.box("CarGrille", { 0.7, 0.1, 0.04 }, { 0, 0.5, -1.93 }, K.black)
	p.box("CarPlate", { 0.5, 0.11, 0.02 }, { 0, 0.42, 1.94 }, K.white)
	p.box("CarPlate", { 0.5, 0.11, 0.02 }, { 0, 0.37, -1.945 }, K.white)
	return m
end
function R.bike(cf, parent, color)
	local p = R.on(parent, cf)
	for _, z in { -0.52, 0.52 } do
		local ring = {}
		for i = 0, 14 do local a = i / 14 * math.pi * 2 table.insert(ring, { 0, 0.34 + 0.32 * math.sin(a), z + 0.32 * math.cos(a) }) end
		p.tube("Tyre", ring, 0.035, K.black, nil, 1)
		for i = 0, 3 do local a = i * math.pi / 4 p.rod("Spoke", { 0, 0.34 + 0.31 * math.sin(a), z + 0.31 * math.cos(a) }, { 0, 0.34 - 0.31 * math.sin(a), z - 0.31 * math.cos(a) }, 0.006, K.chrome, "Metal") end
	end
	local a, b, c, d, e = { 0, 0.34, 0.52 }, { 0, 0.32, 0.08 }, { 0, 0.82, 0.22 }, { 0, 0.8, -0.34 }, { 0, 0.34, -0.52 }
	for _, l in { { a, b }, { a, c }, { b, c }, { b, d }, { c, d }, { d, e } } do p.rod("BikeFrame", l[1], l[2], 0.034, color) end
	p.rod("BikePost", c, { 0, 0.94, 0.25 }, 0.024, K.chrome, "Metal")
	p.box("BikeSaddle", { 0.13, 0.045, 0.25 }, { 0, 0.96, 0.25 }, K.black)
	p.rod("BikePost", d, { 0, 1.0, -0.31 }, 0.026, K.chrome, "Metal")
	p.rod("BikeBar", { -0.28, 1.0, -0.28 }, { 0.28, 1.0, -0.28 }, 0.026, K.black)
	p.rod("BikeGear", { -0.02, 0.32, 0.08 }, { 0.03, 0.32, 0.08 }, 0.17, K.steel, "Metal")
end
return R
