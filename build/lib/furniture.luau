-- Reusable furniture for all maps. Units are meters.
-- Every builder: F.name(cf, parent, opts?) -> Model. cf = middle of the item on the floor (or on the surface it stands on).
-- The user side / visible side is local +Z (same as edesk.luau). Turn with kit.cf(x, y, z, degreesY).
local kit = require("./kit")
local roblox = kit.roblox
local Instance, Color3, UDim2, UDim, Vector2, Enum =
	roblox.Instance, roblox.Color3, roblox.UDim2, roblox.UDim, roblox.Vector2, roblox.Enum

local F = {}
local K = kit.colors
local hex = Color3.fromHex
F.colors = {
	steel = hex("#B9BEC6"), black = hex("#24272C"), oak = hex("#D9B98C"), walnut = hex("#8A5F3C"), fabric = hex("#5D6570"),
	leaf = hex("#3F8F4F"), leaf2 = hex("#5BAA5F"), soil = hex("#4A3526"), card = hex("#C79A63"), screen = hex("#10243A"),
	paper = hex("#FFFFFF"), sky = hex("#7FC4E8"), yellow = hex("#F5C542"),
}
local C = F.colors

-- One box, placed relative to cf. o: material, t (transparency), collide, ry, rx, rz, shape, name, shadow
function F.box(parent, cf, size, pos, color, o)
	o = o or {}
	local s = { size[1], size[2], size[3] }
	table.sort(s)
	local shadow = o.shadow
	if shadow == nil then shadow = s[2] >= 0.3 and (o.t or 0) < 0.3 end
	return kit.part({ name = o.name, size = size, cf = cf * kit.cf(pos[1], pos[2], pos[3], o.ry, o.rx, o.rz), color = color,
		material = o.material, transparency = o.t, collide = o.collide, shadow = shadow, shape = o.shape, parent = parent })
end
local B = F.box
-- Standing cylinder: d = diameter, h = height, pos = centre
function F.cyl(parent, cf, d, h, pos, color, o)
	o = table.clone(o or {})
	o.shape = "Cylinder"
	o.rz = 90
	if o.shadow == nil then o.shadow = d >= 0.3 and h >= 0.2 end
	return B(parent, cf, { h, d, d }, pos, color, o)
end
local Cyl = F.cyl
function F.ball(parent, cf, d, pos, color, o)
	o = table.clone(o or {})
	o.shape = "Ball"
	if o.shadow == nil then o.shadow = d >= 0.3 end
	return B(parent, cf, { d, d, d }, pos, color, o)
end
-- Stretched ball, placed relative to cf: leaves, pillows
function F.oval(parent, cf, size, pos, color, o)
	o = o or {}
	return kit.ellipsoid({ name = o.name, size = size, cf = cf * kit.cf(pos[1], pos[2], pos[3], o.ry, o.rx, o.rz), color = color,
		material = o.material, transparency = o.t, collide = false, shadow = o.shadow == true, parent = parent })
end
local Oval = F.oval
-- Draws flat art on one face of a part; costs no extra parts and moves with the part.
-- items: { x, y, w, h (0..1), bg = color?, text?, color?, corner?, align?, bold? }
function F.draw(part, face, items, glow, pps)
	local idx = (face == "Left" or face == "Right") and part.Size.Z or part.Size.X
	local idy = (face == "Top" or face == "Bottom") and part.Size.Z or part.Size.Y
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Art"
	gui.Face = Enum.NormalId[face]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pps or math.clamp(620 / math.max(idx, idy), 20, 200)
	gui.LightInfluence = glow and 0 or 1
	for i, it in items do
		local l = Instance.new(it.text and "TextLabel" or "Frame")
		l.Position = UDim2.fromScale(it[1], it[2])
		l.Size = UDim2.fromScale(it[3], it[4])
		l.ZIndex = i
		l.BorderSizePixel = 0
		l.BackgroundTransparency = it.bg and 0 or 1
		if it.bg then l.BackgroundColor3 = it.bg end
		if it.text then
			l.Text = it.text
			l.TextScaled = true
			l.TextWrapped = true
			l.TextColor3 = it.color or K.dark
			l.FontFace = kit.roblox.Font.fromEnum(Enum.Font[it.bold == false and "Gotham" or "GothamBold"])
			if it.align then l.TextXAlignment = Enum.TextXAlignment[it.align] end
		end
		if it.corner then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(it.corner, 0)
			c.Parent = l
		end
		l.Parent = gui
	end
	gui.Parent = part
	return gui
end
-- Flat sign, text faces local +Z. cf = middle of the sign.
function F.sign(cf, parent, o)
	local p = B(parent, cf, { o.w, o.h, o.depth or 0.03 }, { 0, 0, 0 }, o.bg or K.white,
		{ name = o.name or "Sign", collide = false, shadow = false, material = o.material, t = o.t })
	local gui = kit.text(p, { text = o.text, face = "Back", color = o.color or K.dark, bold = o.bold, size = o.size or 0.72,
		pps = math.clamp(95 / (o.h * (o.size or 0.72) * kit.S), 8, 120), logo = o.logo })
	gui.LightInfluence = o.glow and 0 or 1
	return p
end
-- Poster: title, sub, colored picture area
function F.poster(cf, parent, o)
	local p = B(parent, cf, { o.w or 0.7, o.h or 1, 0.025 }, { 0, 0, 0 }, o.frame or K.dark, { name = "Poster", collide = false, shadow = false })
	local fg = o.color or K.white
	local items = { { 0.03, 0.02, 0.94, 0.96, bg = o.bg or K.red } }
	for _, a in o.art or {} do table.insert(items, a) end
	table.insert(items, { 0.09, 0.07, 0.82, 0.42, text = o.title, color = fg })
	if o.sub then table.insert(items, { 0.09, 0.78, 0.82, 0.16, text = o.sub, color = fg, bold = false }) end
	F.draw(p, "Back", items)
	return p
end

------------------------------------------------------------------ plants
-- opts.kind: "ficus" (default), "monstera", "snake", "palm", "small"; opts.h total height; opts.pot color
local GREENS = { hex("#2F6B3A"), hex("#3F8148"), hex("#548F4A"), hex("#6FA557"), hex("#2A5C40") }
function F.plant(cf, parent, o)
	o = o or {}
	local m = kit.group("Plant", parent)
	local kind = o.kind or "ficus"
	local h = o.h or (kind == "small" and 0.32 or kind == "snake" and 1.1 or 1.8)
	local small = kind == "small"
	local pd = small and 0.14 or 0.42
	local ph = small and 0.13 or 0.42
	local pot = o.pot or hex("#E9E6DF")
	-- pot with a shadow gap, a rim and earth
	Cyl(m, cf, pd * 0.92, ph * 0.94, { 0, ph * 0.5, 0 }, pot, { name = "Pot" })
	Cyl(m, cf, pd * 0.8, ph * 0.05, { 0, ph * 0.02, 0 }, K.dark, { collide = false })
	if not small then Cyl(m, cf, pd * 1.02, ph * 0.1, { 0, ph * 0.93, 0 }, pot:Lerp(K.white, 0.25), { name = "Pot" }) end
	Cyl(m, cf, pd * 0.86, 0.02, { 0, ph + 0.005, 0 }, C.soil, { collide = false, material = "Ground" })
	local s = h - ph
	local top = cf * kit.cf(0, ph, 0)
	-- leaf: starts at the stem, grows along local +Z; up = degrees above the horizon
	local function leaf(y, turn, out, len, w, up, c, roll)
		Oval(m, top * kit.cf(0, y, 0, turn) * kit.cf(0, 0, out, 0, -up), { w, 0.012, len }, { 0, 0, len / 2 }, c, { rz = roll })
	end
	if kind == "ficus" then
		for i = 0, 2 do Cyl(m, top * kit.cf(0, 0, 0, i * 120 + 20, 5), 0.028, s * 0.72, { 0, s * 0.36, 0.02 }, C.walnut, { collide = false, material = "Wood" }) end
		local n = math.clamp(math.floor(s * 30), 26, 46)
		for i = 0, n - 1 do
			local k = i / (n - 1)
			local r = 0.06 + 0.17 * math.sin(math.pi * (0.2 + 0.7 * k)) * (0.5 + (i * 7 % 5) / 8)
			leaf(s * (0.28 + 0.68 * k), i * 137.5, r, 0.27 - 0.09 * k, 0.13 - 0.03 * k, -18 + 62 * k + (i * 13 % 7) * 4, GREENS[(i * 3) % 5 + 1], (i % 3 - 1) * 18)
		end
	elseif kind == "monstera" then
		for i = 0, 11 do
			local k = i / 11
			local y, up = s * (0.4 + 0.5 * k), 58 - 6 * (i % 4) + 14 * k
			local st = top * kit.cf(0, 0, 0, i * 137.5) * kit.cf(0, 0, 0, 0, 90 - up)
			B(m, st, { 0.014, y, 0.014 }, { 0, y / 2, 0.03 }, GREENS[2], { collide = false, shadow = false })
			local tip = st * kit.cf(0, y, 0.03, 0, up - 90) * kit.cf(0, 0, 0, 0, 24)
			local w = 0.3 - 0.06 * k
			Oval(m, tip, { w, 0.012, w * 1.15 }, { 0, 0, w * 0.45 }, GREENS[i % 4 + 1])
			for _, q in { -1, 1 } do Oval(m, tip, { w * 0.62, 0.011, w * 0.6 }, { q * w * 0.28, 0.002, w * 0.12 }, GREENS[i % 4 + 1]) end
			B(m, tip, { 0.008, 0.015, w }, { 0, 0.001, w * 0.42 }, GREENS[4], { collide = false, shadow = false })
		end
	elseif kind == "palm" then
		for i = 0, 5 do Cyl(m, top, 0.085 - i * 0.006, s * 0.1 - 0.008, { 0, s * (0.05 + i * 0.1), 0 }, i % 2 == 0 and hex("#7A5B3C") or hex("#8B6A47"), { collide = false }) end
		for i = 0, 11 do
			local a = top * kit.cf(0, s * 0.6, 0, i * 137.5)
			local up, len = 68 - (i % 4) * 14, s * (0.24 + (i % 3) * 0.03)
			for k = 0, 2 do -- every frond is a drooping chain of three blades
				a = a * kit.cf(0, 0, 0, 0, k == 0 and -up or 32)
				Oval(m, a, { 0.11 - k * 0.022, 0.012, len }, { 0, 0, len * 0.45 }, GREENS[(i + k) % 4 + 1])
				a = a * kit.cf(0, 0, len * 0.86)
			end
		end
	elseif kind == "snake" then
		for i = 0, 11 do
			local len = s * (0.62 + 0.38 * ((i * 7) % 5) / 4)
			local a = top * kit.cf(0, 0, 0, i * 137.5, 5 + i % 3 * 3)
			local r = 0.03 + (i % 4) * 0.028
			Oval(m, a, { 0.075, len * 1.06, 0.014 }, { 0, len * 0.47, r }, hex("#A9B75A"))
			Oval(m, a, { 0.054, len * 1.03, 0.019 }, { 0, len * 0.47, r }, GREENS[i % 3 == 0 and 5 or 1])
		end
	else
		for i = 0, 10 do leaf(0.01 + (i % 3) * 0.02, i * 137.5, 0.01, s * (0.75 - i * 0.02), 0.045, 28 + i * 5, GREENS[i % 4 + 1]) end
	end
	return m
end
-- Living moss wall. cf = middle, faces +Z; w, h
function F.mossWall(cf, parent, w, h)
	local m = kit.group("MossWall", parent)
	B(m, cf, { w, h, 0.03 }, { 0, 0, 0.015 }, hex("#2E4A2B"), { collide = false, material = "Grass", shadow = false })
	local nx, ny = math.floor(w / 0.2), math.floor(h / 0.2)
	for i = 0, nx - 1 do for j = 0, ny - 1 do
		local k = (i * 7 + j * 13 + i * j * 3) % 11
		local d = 0.19 + k * 0.012
		Oval(m, cf, { d, d * 0.85, 0.09 + (k % 4) * 0.025 }, { (i + 0.5) / nx * w - w / 2 + ((k % 3) - 1) * 0.02, (j + 0.5) / ny * h - h / 2 + ((k % 4) - 1.5) * 0.02, 0.03 }, ({ hex("#4F7A35"), hex("#5F8C3E"), hex("#3E6632"), hex("#7A9C48"), hex("#35592F") })[k % 5 + 1], { material = "Grass", rz = k * 17 })
	end end
	for _, s in { -1, 1 } do
		B(m, cf, { 0.03, h + 0.06, 0.08 }, { s * (w / 2 + 0.015), 0, 0.04 }, C.walnut, { collide = false, material = "Wood", shadow = false })
		B(m, cf, { w, 0.03, 0.08 }, { 0, s * (h / 2 + 0.015), 0.04 }, C.walnut, { collide = false, material = "Wood", shadow = false })
	end
	return m
end

------------------------------------------------------------------ seats
-- Ergonomic office chair on wheels. The person looks towards local -Z (to the desk).
function F.officeChair(cf, parent, o)
	o = o or {}
	local m = kit.group("OfficeChair", parent)
	local c, frame = o.color or hex("#33383F"), hex("#1E2126")
	local soft = { collide = false, shadow = false }
	for i = 0, 4 do
		local a = cf * kit.cf(0, 0, 0, i * 72 + 18)
		B(m, a, { 0.045, 0.032, 0.3 }, { 0, 0.1, 0.16 }, C.steel, { collide = false, rx = 7, material = "Metal", shadow = true })
		B(m, a, { 0.05, 0.055, 0.055 }, { 0, 0.03, 0.29 }, frame, { shape = "Cylinder", collide = false, shadow = false })
	end
	Cyl(m, cf, 0.09, 0.09, { 0, 0.13, 0 }, C.steel, { collide = false, material = "Metal" })
	Cyl(m, cf, 0.05, 0.27, { 0, 0.28, 0 }, frame, { collide = false })
	B(m, cf, { 0.2, 0.05, 0.26 }, { 0, 0.405, 0.02 }, frame, { collide = false })
	-- seat: shell, cushion, round front edge
	B(m, cf, { 0.47, 0.025, 0.45 }, { 0, 0.435, 0 }, frame, { collide = false })
	B(m, cf, { 0.5, 0.065, 0.42 }, { 0, 0.475, 0.02 }, c, { material = "Fabric", shadow = true })
	B(m, cf, { 0.5, 0.064, 0.064 }, { 0, 0.4745, -0.19 }, c, { material = "Fabric", shape = "Cylinder", collide = false })
	-- back: frame with mesh, lumbar support, spine
	local b = cf * kit.cf(0, 0.55, 0.22, 0, 9)
	B(m, b, { 0.05, 0.42, 0.035 }, { 0, 0.02, 0.055 }, frame, { collide = false, rx = -6 })
	for _, s in { -1, 1 } do B(m, b, { 0.026, 0.54, 0.032 }, { s * 0.222, 0.33, 0 }, frame, soft) end
	B(m, b, { 0.47, 0.032, 0.032 }, { 0, 0.6, 0 }, frame, { shape = "Cylinder", collide = false }) B(m, b, { 0.47, 0.03, 0.03 }, { 0, 0.06, 0 }, frame, soft)
	B(m, b, { 0.42, 0.53, 0.012 }, { 0, 0.33, 0 }, c:Lerp(K.white, 0.12), { material = "Fabric", t = 0.12, shadow = true })
	B(m, b, { 0.36, 0.1, 0.03 }, { 0, 0.2, 0.02 }, frame, soft)
	for i = 0, 5 do B(m, b, { 0.42, 0.005, 0.016 }, { 0, 0.3 + i * 0.05, 0 }, frame, soft) end
	if o.head ~= false then B(m, b, { 0.03, 0.14, 0.02 }, { 0, 0.66, 0.02 }, frame, soft) B(m, b, { 0.28, 0.11, 0.05 }, { 0, 0.75, -0.005 }, c, { material = "Fabric", collide = false }) end
	for _, s in { -1, 1 } do
		B(m, cf, { 0.1, 0.02, 0.05 }, { s * 0.24, 0.43, 0.06 }, frame, soft)
		B(m, cf, { 0.028, 0.23, 0.05 }, { s * 0.285, 0.54, 0.06 }, frame, soft)
		B(m, cf, { 0.075, 0.028, 0.25 }, { s * 0.285, 0.67, 0.02 }, frame, { collide = false })
	end
	return m
end
-- Stacking chair with a round steel frame and an upholstered shell. The person looks towards local -Z.
function F.chair(cf, parent, o)
	o = o or {}
	local m = kit.group("Chair", parent)
	local c, metal = o.color or K.grey, { collide = false, shadow = false, material = "Metal" }
	B(m, cf, { 0.46, 0.03, 0.42 }, { 0, 0.44, 0 }, hex("#25292F"), { shadow = true })
	B(m, cf, { 0.44, 0.035, 0.4 }, { 0, 0.468, -0.005 }, c, { material = "Fabric", collide = false })
	B(m, cf, { 0.44, 0.035, 0.035 }, { 0, 0.467, -0.205 }, c, { material = "Fabric", shape = "Cylinder", collide = false })
	B(m, cf, { 0.45, 0.33, 0.022 }, { 0, 0.75, 0.232 }, hex("#25292F"), { rx = 9 })
	B(m, cf, { 0.43, 0.31, 0.026 }, { 0, 0.75, 0.215 }, c, { rx = 9, material = "Fabric", collide = false })
	for _, x in { -0.225, 0.225 } do
		Cyl(m, cf * kit.cf(x, 0, -0.2, 0, -4), 0.024, 0.45, { 0, 0.22, 0 }, C.steel, metal)
		Cyl(m, cf * kit.cf(x, 0, 0.24, 0, -2), 0.024, 0.66, { 0, 0.33, 0 }, C.steel, metal)
		B(m, cf, { 0.02, 0.02, 0.42 }, { x, 0.43, 0.01 }, C.steel, metal)
	end
	return m
end
local function legs(m, cf, w, d, h, color)
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do Cyl(m, cf * kit.cf(x * w, 0, z * d, 0, z * -7, x * 7), 0.034, h, { 0, h / 2, 0 }, color or C.oak, { collide = false, material = "Wood", shadow = false }) end end
end
local function pillow(m, cf, x, y, z, color, turn, size)
	size = size or 0.42
	for i, q in { { 1, 0.06 }, { 0.88, 0.1 }, { 0.7, 0.135 }, { 0.46, 0.155 } } do
		B(m, cf, { size * q[1], size * q[1], q[2] }, { x, y, z }, color:Lerp(K.dark, 0.09 - i * 0.02), { material = "Fabric", rx = -20, rz = turn, collide = false, shadow = i == 1 })
	end
end
-- Sofa, seat opens towards +Z. opts.w width
function F.sofa(cf, parent, o)
	o = o or {}
	local m = kit.group("Sofa", parent)
	local w, c = o.w or 1.8, o.color or C.fabric
	local light, fab = c:Lerp(K.white, 0.1), { material = "Fabric" }
	legs(m, cf, w / 2 - 0.12, 0.3, 0.14)
	B(m, cf, { w - 0.02, 0.14, 0.78 }, { 0, 0.2, 0 }, c:Lerp(K.dark, 0.12), { material = "Fabric" })
	B(m, cf, { w - 0.3, 0.46, 0.14 }, { 0, 0.48, -0.32 }, c, { material = "Fabric", rx = -6 })
	local n = math.max(1, math.floor(w / 0.75))
	local iw = w - 0.32
	for i = 1, n do
		local x, cw = -iw / 2 + (i - 0.5) * iw / n, iw / n - 0.014
		B(m, cf, { cw, 0.15, 0.56 }, { x, 0.35, 0.07 }, light, fab)
		B(m, cf, { cw, 0.15, 0.15 }, { x, 0.35, 0.35 }, light, { material = "Fabric", shape = "Cylinder", collide = false })
		B(m, cf, { cw + 0.002, 0.006, 0.58 }, { x, 0.35, 0.09 }, c:Lerp(K.dark, 0.3), { collide = false, shadow = false }) -- piping
		B(m, cf, { cw, 0.4, 0.13 }, { x, 0.6, -0.2 }, light, { material = "Fabric", rx = -13 })
		B(m, cf * kit.cf(x, 0.8, -0.247, 0, -13), { cw, 0.13, 0.13 }, { 0, 0, 0 }, light, { material = "Fabric", shape = "Cylinder", collide = false })
	end
	for _, x in { -1, 1 } do
		B(m, cf, { 0.15, 0.4, 0.8 }, { x * (w / 2 - 0.075), 0.35, 0 }, c, fab)
		B(m, cf, { 0.8, 0.15, 0.15 }, { x * (w / 2 - 0.075), 0.55, 0 }, c, { material = "Fabric", shape = "Cylinder", ry = 90, collide = false })
	end
	if o.cushion ~= false then
		pillow(m, cf, w / 2 - 0.38, 0.62, 0.02, K.red, 12)
		if w > 1.9 then pillow(m, cf, -w / 2 + 0.38, 0.6, 0.02, hex("#D8D2C4"), -10, 0.38) end
	end
	return m
end
-- High-back lounge chair for quiet corners, opens towards +Z; opts.color, opts.stool
function F.armchair(cf, parent, o)
	o = o or {}
	local m = kit.group("Armchair", parent)
	local c = o.color or hex("#C2703D")
	local light = c:Lerp(K.white, 0.12)
	legs(m, cf, 0.26, 0.24, 0.24)
	B(m, cf, { 0.7, 0.09, 0.66 }, { 0, 0.27, 0 }, c, { material = "Fabric" })
	B(m, cf, { 0.54, 0.13, 0.5 }, { 0, 0.38, 0.05 }, light, { material = "Fabric" })
	B(m, cf, { 0.54, 0.13, 0.13 }, { 0, 0.38, 0.3 }, light, { material = "Fabric", shape = "Cylinder", collide = false })
	B(m, cf, { 0.66, 0.82, 0.1 }, { 0, 0.72, -0.31 }, c, { material = "Fabric", rx = -10 })
	B(m, cf * kit.cf(0, 1.12, -0.38, 0, -10), { 0.66, 0.1, 0.1 }, { 0, 0, 0 }, c, { material = "Fabric", shape = "Cylinder", collide = false })
	B(m, cf, { 0.5, 0.66, 0.09 }, { 0, 0.74, -0.24 }, light, { material = "Fabric", rx = -10, collide = false })
	for _, s in { -1, 1 } do
		B(m, cf, { 0.09, 0.34, 0.62 }, { s * 0.34, 0.44, 0 }, c, { material = "Fabric", rz = s * -4 })
		B(m, cf, { 0.62, 0.09, 0.09 }, { s * 0.352, 0.61, 0 }, c, { material = "Fabric", shape = "Cylinder", ry = 90, collide = false })
		B(m, cf, { 0.08, 0.5, 0.24 }, { s * 0.33, 0.86, -0.25 }, c, { material = "Fabric", rx = -10, ry = s * -14, collide = false }) -- ears
	end
	if o.pillow then pillow(m, cf, 0.05, 0.6, -0.08, o.pillow, 8, 0.36) end
	if o.stool then
		local S = cf * kit.cf(0, 0, 0.85, 8)
		legs(m, S, 0.16, 0.13, 0.26)
		B(m, S, { 0.5, 0.15, 0.4 }, { 0, 0.33, 0 }, light, { material = "Fabric" })
	end
	return m
end
-- Round upholstered stool
function F.pouf(cf, parent, d, h, color)
	local m = kit.group("Pouf", parent)
	Cyl(m, cf, d * 0.86, 0.05, { 0, 0.025, 0 }, K.dark, { collide = false })
	Cyl(m, cf, d, h - 0.1, { 0, 0.05 + (h - 0.1) / 2, 0 }, color, { material = "Fabric" })
	Cyl(m, cf, d * 0.95, 0.05, { 0, h - 0.028, 0 }, color:Lerp(K.white, 0.12), { material = "Fabric" })
	Cyl(m, cf, d + 0.01, 0.008, { 0, h * 0.55, 0 }, color:Lerp(K.dark, 0.35), { collide = false })
	return m
end
-- Bar stool with foot ring
function F.barStool(cf, parent, color)
	local m = kit.group("BarStool", parent)
	Cyl(m, cf, 0.36, 0.05, { 0, 0.745, 0 }, color or K.dark, { material = "Fabric" })
	Cyl(m, cf, 0.34, 0.02, { 0, 0.712, 0 }, C.oak, { collide = false, material = "Wood" })
	for i = 0, 3 do Cyl(m, cf * kit.cf(0, 0, 0, i * 90 + 45) * kit.cf(0, 0, 0.19, 0, -8), 0.026, 0.72, { 0, 0.355, 0 }, hex("#23272D"), { collide = false }) end
	for i = 0, 3 do B(m, cf, { 0.24, 0.018, 0.018 }, { 0, 0.26, 0.16 }, hex("#23272D"), { collide = false, shadow = false }) cf = cf * kit.cf(0, 0, 0, 90) end
	return m
end
-- Arched floor lamp; the shade hangs towards +Z. opts.light (bool)
function F.floorLamp(cf, parent, o)
	o = o or {}
	local m = kit.group("FloorLamp", parent)
	local dark = hex("#23272D")
	Cyl(m, cf, 0.3, 0.03, { 0, 0.015, 0 }, dark, { collide = false }) Cyl(m, cf, 0.026, 1.5, { 0, 0.76, 0 }, dark, { collide = false })
	B(m, cf, { 0.022, 0.022, 0.42 }, { 0, 1.57, 0.17 }, dark, { rx = -25, collide = false })
	Cyl(m, cf, 0.3, 0.2, { 0, 1.5, 0.4 }, hex("#EFE3CC"), { collide = false, material = "Fabric", shadow = false })
	local bulb = Cyl(m, cf, 0.26, 0.012, { 0, 1.397, 0.4 }, hex("#FFE2B0"), { collide = false, material = "Neon", shadow = false })
	if o.light then kit.light(bulb, { range = 4 * kit.S, brightness = 0.6, color = hex("#FFD9A0") }) end
	return m
end
-- Wooden beach deck chair with striped cloth, opens towards +Z
function F.beachChair(cf, parent)
	local m = kit.group("BeachChair", parent)
	for i = 0, 7 do
		B(m, cf, { 0.075, 0.03, 1.25 }, { -0.263 + i * 0.075, 0.62, -0.08 }, i % 2 == 0 and K.red or K.white, { rx = 38, material = "Fabric", collide = false, shadow = true })
	end
	for _, x in { -0.33, 0.33 } do
		B(m, cf, { 0.045, 0.045, 1.42 }, { x, 0.6, -0.1 }, C.oak, { rx = 38, material = "Wood" })
		B(m, cf, { 0.045, 0.045, 1.05 }, { x, 0.36, -0.12 }, C.oak, { rx = -38, material = "Wood" })
	end
	B(m, cf, { 0.66, 0.05, 0.05 }, { 0, 0.24, 0.36 }, C.oak, { material = "Wood" })
	B(m, cf, { 0.66, 0.05, 0.05 }, { 0, 1.02, -0.65 }, C.oak, { material = "Wood" })
	return m
end

------------------------------------------------------------------ tables
-- opts: w, d, h, round, top (color)
function F.table(cf, parent, o)
	o = o or {}
	local m = kit.group("Table", parent)
	local w, d, h = o.w or 1.4, o.d or 0.8, o.h or 0.74
	local top = o.top or C.oak
	if o.round then
		Cyl(m, cf, w, 0.04, { 0, h - 0.02, 0 }, top, { material = "Wood", shadow = true })
		Cyl(m, cf, 0.07, h - 0.05, { 0, h / 2, 0 }, C.steel, { material = "Metal" })
		Cyl(m, cf, w * 0.62, 0.03, { 0, 0.015, 0 }, C.steel, { material = "Metal" })
	else
		B(m, cf, { w, 0.04, d }, { 0, h - 0.02, 0 }, top, { material = "Wood", shadow = true })
		for _, x in { -1, 1 } do for _, z in { -1, 1 } do
			B(m, cf, { 0.05, h - 0.04, 0.05 }, { x * (w / 2 - 0.06), (h - 0.04) / 2, z * (d / 2 - 0.06) }, C.steel)
		end end
	end
	return m
end
function F.mug(cf, parent, color)
	local m = kit.group("Mug", parent)
	Cyl(m, cf, 0.085, 0.1, { 0, 0.05, 0 }, color or K.white, { collide = false })
	Cyl(m, cf, 0.068, 0.004, { 0, 0.101, 0 }, C.soil, { collide = false })
	B(m, cf, { 0.035, 0.055, 0.015 }, { 0.055, 0.05, 0 }, color or K.white, { collide = false })
	return m
end
-- Four believable desktops. style: 1 map with units, 2 code, 3 mail and calendar, 4 numbers
local function windowArt(accent, style)
	style = style or 1
	local bar, panel, line = hex("#0E1620"), hex("#1B2836"), hex("#5B6B7C")
	local a = { { 0, 0, 1, 1, bg = hex("#16324A") } }
	local function put(x, y, w, h, bg, o) local it = { x, y, w, h, bg = bg } for k, v in o or {} do it[k] = v end table.insert(a, it) end
	if style == 1 then
		put(0, 0, 1, 0.07, bar) put(0.02, 0.012, 0.3, 0.05, nil, { text = "eOCS  Musterstadt", color = K.white, align = "Left" }) put(0.9, 0.018, 0.08, 0.035, accent, { corner = 0.3 })
		put(0, 0.07, 0.29, 0.86, panel)
		for i = 0, 5 do
			local y = 0.09 + i * 0.137
			put(0.01, y, 0.27, 0.125, hex("#26384A")) put(0.01, y, 0.012, 0.125, ({ K.red, C.yellow, K.green, K.green, C.sky, K.grey })[i + 1])
			put(0.035, y + 0.02, 0.15, 0.03, K.white) put(0.035, y + 0.07, 0.21 - (i % 3) * 0.04, 0.02, line)
		end
		put(0.29, 0.07, 0.71, 0.86, hex("#DDE3DA")) -- map
		put(0.36, 0.12, 0.17, 0.2, hex("#BFD8AE")) put(0.76, 0.56, 0.2, 0.3, hex("#BFD8AE")) put(0.29, 0.62, 0.3, 0.09, hex("#9CC8E4")) put(0.55, 0.62, 0.08, 0.31, hex("#9CC8E4"))
		for _, r in { { 0.29, 0.4, 0.71, 0.03 }, { 0.66, 0.07, 0.022, 0.86 }, { 0.42, 0.07, 0.012, 0.86 }, { 0.29, 0.8, 0.71, 0.018 }, { 0.84, 0.07, 0.012, 0.5 }, { 0.42, 0.22, 0.58, 0.014 } } do put(r[1], r[2], r[3], r[4], K.white) end
		for i, p in { { 0.5, 0.385 }, { 0.665, 0.25 }, { 0.8, 0.39 }, { 0.61, 0.79 } } do put(p[1], p[2], 0.036, 0.06, ({ K.red, K.green, hex("#2F6FD0"), C.yellow })[i], { corner = 0.5 }) end
		put(0.7, 0.45, 0.24, 0.17, panel, { corner = 0.06 }) put(0.715, 0.47, 0.16, 0.05, nil, { text = "Unit 3: on the way", color = K.white, align = "Left" }) put(0.715, 0.55, 0.2, 0.02, line)
	elseif style == 2 then
		put(0, 0, 1, 1, hex("#1C2128")) put(0, 0, 1, 0.06, bar) put(0, 0.06, 0.17, 0.87, hex("#161A20"))
		for i = 0, 10 do put(0.015 + (i % 3) * 0.015, 0.1 + i * 0.055, 0.09 + (i * 5 % 4) * 0.012, 0.018, i == 4 and K.white or line) end
		put(0.17, 0.06, 0.16, 0.055, hex("#1C2128")) put(0.185, 0.072, 0.12, 0.032, nil, { text = "radio.luau", color = K.white })
		local cols = { hex("#E06C8C"), hex("#7FC4E8"), hex("#A8D88A"), hex("#D9DEE5"), hex("#E8C06A") }
		for i = 0, 16 do
			local x, y, k = 0.215 + ({ 0, 1, 2, 2, 1, 1, 2, 3, 3, 2, 1, 0, 0, 1, 2, 1, 0 })[i + 1] * 0.022, 0.14 + i * 0.045, i * 7 % 5
			put(0.182, y, 0.012, 0.018, hex("#454D58"))
			if i ~= 12 then put(x, y, 0.05 + k * 0.008, 0.018, cols[k + 1]) put(x + 0.065 + k * 0.008, y, 0.08 + (i * 3 % 4) * 0.03, 0.018, cols[(k + 3) % 5 + 1]) if i % 3 == 0 then put(x + 0.27, y, 0.08, 0.018, hex("#6F7B88")) end end
		end
		put(0.72, 0.09, 0.26, 0.4, hex("#111519")) put(0.735, 0.11, 0.2, 0.05, nil, { text = "Tests: 41 of 42", color = K.green, align = "Left" })
		for i = 0, 4 do put(0.735, 0.19 + i * 0.05, 0.1 + (i * 3 % 4) * 0.03, 0.018, i == 3 and K.red or line) end
	elseif style == 3 then
		put(0.03, 0.05, 0.94, 0.84, hex("#F6F7F9")) put(0.03, 0.05, 0.94, 0.07, hex("#2B5C8A")) put(0.045, 0.06, 0.2, 0.05, nil, { text = "Inbox", color = K.white, align = "Left" })
		put(0.03, 0.12, 0.13, 0.77, hex("#E4E8ED"))
		for i = 0, 5 do put(0.045, 0.16 + i * 0.07, 0.085 - (i % 3) * 0.014, 0.02, i == 0 and hex("#2B5C8A") or K.grey) end
		for i = 0, 6 do
			local y = 0.125 + i * 0.109
			put(0.162, y, 0.3, 0.106, i == 1 and hex("#D3E5F6") or K.white) put(0.175, y + 0.02, 0.035, 0.058, ({ K.red, C.sky, K.green, C.yellow })[i % 4 + 1], { corner = 0.5 })
			put(0.22, y + 0.022, 0.12 + (i % 3) * 0.02, 0.022, K.dark) put(0.22, y + 0.06, 0.21, 0.016, hex("#A9B0B9"))
		end
		put(0.49, 0.15, 0.44, 0.075, nil, { text = "Who took the 10 mm key?", align = "Left" })
		for i = 0, 5 do put(0.49, 0.27 + i * 0.05, i == 5 and 0.2 or 0.42 - (i % 2) * 0.03, 0.02, hex("#9AA2AC")) end
		put(0.49, 0.62, 0.17, 0.2, hex("#CFE0EF")) put(0.68, 0.62, 0.17, 0.2, hex("#F3D3D9")) put(0.49, 0.84, 0.1, 0.035, hex("#2B5C8A"), { corner = 0.2 })
	else
		put(0, 0, 1, 1, hex("#EDF0F3")) put(0, 0, 1, 0.08, accent) put(0.02, 0.012, 0.4, 0.055, nil, { text = "Devices online", color = K.white, align = "Left" })
		for i, t in { "128", "4", "99 %" } do put(0.02 + (i - 1) * 0.325, 0.11, 0.31, 0.2, K.white, { corner = 0.06 }) put(0.04 + (i - 1) * 0.325, 0.12, 0.2, 0.13, nil, { text = t, align = "Left" }) put(0.04 + (i - 1) * 0.325, 0.265, 0.14, 0.018, K.grey) end
		put(0.02, 0.34, 0.6, 0.56, K.white, { corner = 0.03 })
		for i = 0, 11 do local h = 0.1 + ((i * 5) % 7) * 0.045 put(0.05 + i * 0.046, 0.86 - h, 0.03, h, i == 8 and accent or hex("#7FA9CC")) end
		put(0.64, 0.34, 0.34, 0.56, K.white, { corner = 0.03 })
		for i = 0, 6 do put(0.66, 0.385 + i * 0.07, 0.015, 0.027, i == 3 and K.red or K.green, { corner = 0.5 }) put(0.69, 0.39 + i * 0.07, 0.16 + (i % 3) * 0.03, 0.016, K.grey) end
	end
	put(0, 0.93, 1, 0.07, bar) put(0.012, 0.942, 0.028, 0.046, accent, { corner = 0.2 })
	for i = 0, 4 do put(0.055 + i * 0.038, 0.945, 0.024, 0.04, ({ C.yellow, C.sky, K.white, K.green, K.grey })[i + 1], { corner = 0.25 }) end
	put(0.91, 0.945, 0.08, 0.042, nil, { text = "08:42", color = K.white })
	return a
end
F.screenArt = windowArt
-- Flat monitor with a thin frame, screen towards +Z; opts: w, h, art, accent, style (1..4), arm (true: no foot, hangs on an arm)
function F.monitor(cf, parent, o)
	o = o or {}
	local m = kit.group("Monitor", parent)
	local w, h = o.w or 0.58, o.h or 0.335
	local y = 0.13 + h / 2
	if not o.arm then
		B(m, cf, { 0.22, 0.012, 0.17 }, { 0, 0.006, -0.02 }, C.steel, { collide = false, material = "Metal" })
		B(m, cf, { 0.05, 0.26, 0.018 }, { 0, 0.13, -0.045 }, C.steel, { collide = false, material = "Metal" })
	end
	B(m, cf, { 0.2, 0.16, 0.03 }, { 0, y, -0.03 }, hex("#30353C"), { collide = false, shadow = false })
	local s = B(m, cf, { w, h, 0.02 }, { 0, y, 0 }, C.black, { collide = false, name = "Screen" })
	B(m, cf, { w, 0.014, 0.022 }, { 0, y - h / 2 + 0.002, 0.001 }, hex("#3A4048"), { collide = false })
	local items = { { 0, 0, 1, 1, bg = C.black } }
	for _, a in o.art or windowArt(o.accent or K.red, o.style) do
		local n = table.clone(a)
		n[1], n[2], n[3], n[4] = 0.012 + a[1] * 0.976, 0.02 + a[2] * 0.93, a[3] * 0.976, a[4] * 0.93
		table.insert(items, n)
	end
	F.draw(s, "Back", items, true, 330)
	return m
end
-- Open laptop, unlocked. The lid is the part `LaptopScreen`, screen towards +Z.
function F.laptop(cf, parent)
	local m = kit.group("Laptop", parent)
	local base = B(m, cf, { 0.36, 0.018, 0.25 }, { 0, 0.01, 0 }, C.steel, { collide = false, material = "Metal", name = "LaptopBase" })
	local art = { { 0.35, 0.68, 0.3, 0.24, bg = hex("#9298A1"), corner = 0.08 } }
	for r = 0, 3 do for k = 0, 10 do table.insert(art, { 0.06 + k * 0.081, 0.1 + r * 0.13, 0.068, 0.1, bg = C.black }) end end
	F.draw(base, "Top", art)
	local lid = B(m, cf, { 0.36, 0.235, 0.012 }, { 0, 0.13, -0.15 }, C.black, { collide = false, rx = -14, name = "LaptopScreen" })
	F.draw(lid, "Back", { { 0.02, 0.03, 0.96, 0.92, bg = hex("#2D6E9E") }, { 0.02, 0.86, 0.96, 0.09, bg = K.dark }, { 0.05, 0.1, 0.07, 0.11, bg = C.yellow }, { 0.05, 0.27, 0.07, 0.11, bg = K.white }, { 0.05, 0.44, 0.07, 0.11, bg = K.red },
		{ 0.22, 0.12, 0.7, 0.62, bg = K.white }, { 0.22, 0.12, 0.7, 0.1, bg = K.red }, { 0.26, 0.27, 0.6, 0.15, text = "Inbox: 214", align = "Left" }, { 0.26, 0.46, 0.52, 0.045, bg = K.grey }, { 0.26, 0.54, 0.6, 0.045, bg = K.grey }, { 0.26, 0.62, 0.4, 0.045, bg = K.grey } }, true)
	return m
end
-- Things that lie around on desks ----------------------------------------------------------------
function F.bottle(cf, parent, color)
	local m = kit.group("Bottle", parent)
	Cyl(m, cf, 0.07, 0.17, { 0, 0.085, 0 }, color or C.sky, { collide = false, material = "Glass", t = 0.25 }) Cyl(m, cf, 0.045, 0.03, { 0, 0.184, 0 }, color or C.sky, { collide = false, material = "Glass", t = 0.25 })
	Cyl(m, cf, 0.05, 0.03, { 0, 0.21, 0 }, C.black, { collide = false }) Cyl(m, cf, 0.072, 0.05, { 0, 0.09, 0 }, K.white, { collide = false })
	return m
end
-- Headset on a small stand
function F.headset(cf, parent, color)
	local m = kit.group("Headset", parent)
	local dark = hex("#23272D")
	Cyl(m, cf, 0.11, 0.012, { 0, 0.006, 0 }, C.steel, { collide = false, material = "Metal" }) Cyl(m, cf, 0.014, 0.23, { 0, 0.12, 0 }, C.steel, { collide = false, material = "Metal" })
	for i = -2, 2 do B(m, cf * kit.cf(0, 0.17, 0, 0, 0, i * 36), { 0.056, 0.012, 0.024 }, { 0, 0.082, 0 }, dark, { collide = false }) end
	for _, s in { -1, 1 } do
		B(m, cf, { 0.026, 0.075, 0.075 }, { s * 0.082, 0.125, 0 }, dark, { shape = "Cylinder", collide = false })
		B(m, cf, { 0.012, 0.05, 0.05 }, { s * 0.098, 0.125, 0 }, color or K.red, { shape = "Cylinder", collide = false })
	end
	B(m, cf, { 0.008, 0.008, 0.1 }, { -0.085, 0.09, 0.06 }, dark, { collide = false, rx = 18 })
	return m
end
-- Row of ring binders, w meters long, standing on a board, spines towards +Z
function F.folders(cf, parent, w, seed)
	local m = kit.group("Folders", parent)
	local cols = { hex("#2F3A4A"), K.red, hex("#D9DCE0"), hex("#3E6D8E"), hex("#8A9099"), hex("#E0B64A") }
	local n = math.floor(w / 0.075)
	for i = 0, n - 1 do
		local k = (i * 7 + (seed or 0) * 5) % 13
		if k ~= 4 then
			local h = k % 5 == 0 and 0.25 or 0.3
			local p = B(m, cf, { 0.068, h, 0.24 }, { -w / 2 + 0.0375 + i * 0.075, h / 2, 0 }, cols[k % 6 + 1], { collide = false, shadow = false, rz = k == 5 and -7 or 0 })
			F.draw(p, "Back", { { 0.18, 0.12, 0.64, 0.36, bg = K.white }, { 0.28, 0.17, 0.44, 0.03, bg = K.grey }, { 0.28, 0.24, 0.44, 0.03, bg = K.grey }, { 0.3, 0.78, 0.4, 0.09, bg = K.dark, corner = 0.5 } }, false, 60)
		end
	end
	return m
end
-- Open office shelf with folders, boxes and small things; w, h, levels
function F.bookcase(cf, parent, o)
	o = o or {}
	local m = kit.group("Bookcase", parent)
	local w, h, n = o.w or 1.2, o.h or 1.9, o.levels or 5
	local body = o.color or K.white
	B(m, cf, { w, h, 0.015 }, { 0, h / 2, -0.16 }, C.oak, { material = "Wood" })
	for _, s in { -1, 1 } do B(m, cf, { 0.03, h, 0.34 }, { s * (w / 2 - 0.015), h / 2, 0 }, body, { shadow = true }) end
	local step = (h - 0.09) / (n - 1)
	for i = 0, n - 1 do
		local y = 0.06 + i * step
		B(m, cf, { w - 0.06, 0.03, 0.33 }, { 0, y, 0 }, body, { shadow = true })
		if i < n - 1 then
			local S = cf * kit.cf(0, y + 0.015, 0.02)
			if i == 1 then
				for k = 0, 2 do local bx = B(m, S, { 0.28, 0.2, 0.26 }, { -w / 2 + 0.2 + k * 0.31, 0.1, 0 }, ({ hex("#C9A77C"), hex("#6E757E"), hex("#C9A77C") })[k + 1], { collide = false }) F.draw(bx, "Back", { { 0.3, 0.2, 0.4, 0.22, bg = K.white }, { 0.38, 0.58, 0.24, 0.12, bg = K.dark, corner = 0.5 } }, false, 60) end
			elseif i == n - 2 then
				F.plant(S * kit.cf(-w / 2 + 0.16, 0, 0), m, { kind = "small", h = 0.3 }) F.folders(S * kit.cf(0.14, 0, 0), m, w - 0.42, i)
			else F.folders(S, m, w - 0.08, i + (o.seed or 0)) end
		end
	end
	return m
end
-- Height-adjustable desk: two monitors on arms, dock, headset, bottle, phone, cable tray. Person sits at +Z.
-- opts: w, d, monitors (0..2), laptop (bool: one monitor and an open laptop), chair (bool), mug (color), plant (bool), accent, style, up (extra height)
function F.officeDesk(cf, parent, o)
	o = o or {}
	local m = kit.group("OfficeDesk", parent)
	local w, d, h = o.w or 1.6, o.d or 0.8, 0.74 + (o.up or 0)
	local frame, soft, steel = hex("#DADDE1"), { collide = false, shadow = false }, { collide = false, material = "Metal", shadow = false }
	-- top: light board with an oak edge
	B(m, cf, { w, 0.022, d }, { 0, h - 0.011, 0 }, o.top or hex("#F2EFE9"), { shadow = true })
	B(m, cf, { w - 0.004, 0.012, d - 0.004 }, { 0, h - 0.028, 0 }, C.oak, { collide = false, material = "Wood" })
	-- lifting columns, feet, cross beam
	for _, x in { -1, 1 } do
		local X = x * (w / 2 - 0.2)
		B(m, cf, { 0.08, 0.36, 0.09 }, { X, 0.21, 0 }, frame) B(m, cf, { 0.06, h - 0.39, 0.07 }, { X, 0.39 + (h - 0.43) / 2, 0 }, C.steel, { material = "Metal", shadow = false })
		B(m, cf, { 0.08, 0.03, d - 0.08 }, { X, 0.02, 0 }, frame, { collide = false }) B(m, cf, { 0.05, 0.03, d - 0.14 }, { X, h - 0.05, 0 }, frame, soft)
	end
	B(m, cf, { w - 0.4, 0.05, 0.05 }, { 0, h - 0.06, 0 }, frame, soft)
	-- up/down panel
	local up = B(m, cf, { 0.13, 0.02, 0.04 }, { w / 2 - 0.2, h - 0.045, d / 2 - 0.03 }, C.black, soft)
	F.draw(up, "Back", { { 0.05, 0.15, 0.28, 0.7, text = "78", color = C.sky }, { 0.45, 0.25, 0.12, 0.5, bg = K.white }, { 0.65, 0.25, 0.12, 0.5, bg = K.white } }, true)
	-- cable tray and the cable chain down to the floor
	B(m, cf, { w - 0.5, 0.012, 0.13 }, { 0, h - 0.13, -d / 2 + 0.16 }, C.black, soft) for _, z in { 0.1, 0.225 } do B(m, cf, { w - 0.5, 0.05, 0.008 }, { 0, h - 0.11, -d / 2 + z }, C.black, soft) end
	B(m, cf, { 0.22, 0.04, 0.05 }, { 0.1, h - 0.1, -d / 2 + 0.16 }, K.white, soft)
	for i = 0, 7 do B(m, cf, { 0.045, 0.068, 0.03 }, { -0.2 + math.sin(i * 0.8) * 0.018, 0.04 + i * (h - 0.16) / 8, -d / 2 + 0.16 }, i % 2 == 0 and C.black or hex("#3A4048"), soft) end
	-- desk mat, keyboard with keys, mouse
	local n = if o.laptop then 1 else o.monitors or 2
	local kx = o.laptop and -0.27 or 0 -- a desk with a laptop has its keyboard on the left
	B(m, cf, { 0.78, 0.004, 0.32 }, { kx + 0.04, h + 0.002, 0.18 }, o.mat or hex("#3B4048"), { collide = false, material = "Fabric", shadow = false })
	local st = (o.style or 0)
	for i = 1, n do
		local side = i - (n + 1) / 2
		local M = cf * kit.cf(kx + side * 0.6, h, -0.16 + math.abs(side) * 0.06, o.laptop and 8 or side * -18)
		F.monitor(M * kit.cf(0, 0.03, 0), m, { accent = o.accent, style = (st + i - 1) % 4 + 1, arm = true })
		B(m, M, { 0.035, 0.035, 0.12 }, { 0, 0.325, -0.1 }, C.steel, steel)
		if n == 1 then Cyl(m, M, 0.035, 0.34, { 0, 0.17, -0.16 }, C.steel, steel) Cyl(m, M, 0.1, 0.012, { 0, 0.006, -0.16 }, C.steel, steel) end
	end
	if n == 2 then
		Cyl(m, cf, 0.04, 0.35, { 0, h + 0.175, -0.31 }, C.steel, steel) Cyl(m, cf, 0.11, 0.014, { 0, h + 0.007, -0.31 }, C.steel, steel)
		for _, s in { -1, 1 } do B(m, cf, { 0.32, 0.03, 0.03 }, { s * 0.15, h + 0.325, -0.29 }, C.steel, { collide = false, material = "Metal", ry = s * -8, shadow = false }) end
	end
	local kb = B(m, cf, { 0.43, 0.014, 0.135 }, { kx, h + 0.011, 0.2 }, hex("#23272D"), { collide = false, rx = 2 })
	local keys = {}
	for r = 0, 4 do for k = 0, 14 do if not (r == 4 and k > 3 and k < 10) then table.insert(keys, { 0.015 + k * 0.0648, 0.05 + r * 0.185, 0.054, 0.15, bg = (k == 0 and r == 0) and K.red or hex("#59616B"), corner = 0.15 }) end end end
	table.insert(keys, { 0.015 + 4 * 0.0648, 0.79, 0.38, 0.15, bg = hex("#59616B"), corner = 0.15 })
	F.draw(kb, "Top", keys)
	Oval(m, cf, { 0.062, 0.045, 0.105 }, { kx + 0.31, h + 0.012, 0.21 }, hex("#23272D"))
	-- phone with receiver, buttons and display
	local P = cf * kit.cf(-w / 2 + 0.2, h, -0.04, 18)
	local ph = B(m, P, { 0.2, 0.03, 0.2 }, { 0, 0.03, 0 }, hex("#2B3037"), { collide = false, rx = 14 })
	local pads = { { 0.36, 0.06, 0.58, 0.28, bg = hex("#A9D2C0") }, { 0.4, 0.1, 0.4, 0.1, text = "08:42", align = "Left" } }
	for r = 0, 3 do for k = 0, 2 do table.insert(pads, { 0.4 + k * 0.17, 0.42 + r * 0.14, 0.12, 0.1, bg = hex("#89919B"), corner = 0.2 }) end end
	F.draw(ph, "Top", pads)
	B(m, P, { 0.045, 0.028, 0.2 }, { -0.068, 0.066, 0 }, hex("#1D2025"), { collide = false, rx = 14 }) for _, z in { -0.08, 0.08 } do B(m, P, { 0.05, 0.035, 0.045 }, { -0.068, 0.055 - z * 0.24, z }, hex("#1D2025"), { collide = false, rx = 14 }) end
	-- docking station with two lights
	local dk = B(m, cf, { 0.2, 0.028, 0.08 }, { kx + (o.laptop and 0.33 or 0.02), h + 0.014, o.laptop and -0.27 or -0.2 }, hex("#4B525C"), { collide = false })
	F.draw(dk, "Back", { { 0.08, 0.3, 0.05, 0.4, bg = K.green }, { 0.2, 0.25, 0.1, 0.5, bg = K.dark }, { 0.35, 0.25, 0.1, 0.5, bg = K.dark }, { 0.55, 0.25, 0.3, 0.5, bg = K.dark } }, true)
	if o.laptop then
		F.laptop(cf * kit.cf(0.36, h, 0.06, -10), m)
		F.headset(cf * kit.cf(w / 2 - 0.3, h, -0.28, 20), m, o.accent)
	else
		F.headset(cf * kit.cf(-w / 2 + 0.42, h, -0.24, 25), m, o.accent)
		local pad = B(m, cf, { 0.15, 0.012, 0.21 }, { w / 2 - 0.24, h + 0.006, 0.2 }, C.paper, { collide = false, ry = 12 })
		F.draw(pad, "Top", { { 0, 0, 1, 0.08, bg = o.accent or K.red }, { 0.1, 0.16, 0.7, 0.1, text = "ToDo: everything", align = "Left" }, { 0.1, 0.34, 0.6, 0.02, bg = K.grey }, { 0.1, 0.46, 0.7, 0.02, bg = K.grey }, { 0.1, 0.58, 0.45, 0.02, bg = K.grey } })
		B(m, cf, { 0.009, 0.009, 0.14 }, { w / 2 - 0.13, h + 0.006, 0.22 }, hex("#2F5FA8"), { collide = false, ry = -20 })
	end
	F.mug(cf * kit.cf(w / 2 - 0.11, h, -0.05, 40), m, o.mug or K.red)
	F.bottle(cf * kit.cf(w / 2 - 0.13, h, -0.25), m, o.bottle or C.sky)
	if o.plant then F.plant(cf * kit.cf(-w / 2 + 0.12, h, -0.27), m, { kind = "small" }) end
	-- drawer unit under the desk, person stays free
	if o.drawers ~= false then
		local r = B(m, cf, { 0.36, 0.5, 0.5 }, { w / 2 - 0.46, 0.3, -0.06 }, hex("#E3E5E8"), { collide = false })
		F.draw(r, "Back", { { 0.03, 0.03, 0.94, 0.28, bg = K.white }, { 0.03, 0.34, 0.94, 0.28, bg = K.white }, { 0.03, 0.65, 0.94, 0.32, bg = K.white }, { 0.35, 0.08, 0.3, 0.025, bg = K.dark }, { 0.35, 0.39, 0.3, 0.025, bg = K.dark }, { 0.35, 0.7, 0.3, 0.025, bg = K.dark } })
	end
	if o.chair ~= false then F.officeChair(cf * kit.cf(0.05, 0, d / 2 + 0.22, o.chairTurn or 12), m, { color = o.chair }) end
	return m
end
-- Whiteboard with frame, tray and pens; faces +Z. art = F.draw items on the white area
function F.whiteboard(cf, parent, w, h, art)
	local m = kit.group("WhiteboardUnit", parent)
	local p = B(m, cf, { w, h, 0.02 }, { 0, 0, 0 }, hex("#FAFBFB"), { collide = false, name = "Whiteboard", shadow = false })
	for _, s in { -1, 1 } do B(m, cf, { 0.025, h + 0.05, 0.035 }, { s * (w / 2 + 0.012), 0, 0 }, C.steel, { collide = false, material = "Metal", shadow = false }) B(m, cf, { w, 0.025, 0.035 }, { 0, s * (h / 2 + 0.012), 0 }, C.steel, { collide = false, material = "Metal", shadow = false }) end
	B(m, cf, { w * 0.5, 0.012, 0.08 }, { 0, -h / 2 - 0.025, 0.05 }, C.steel, { collide = false, material = "Metal", shadow = false })
	for i, c in { K.red, hex("#2E5FB0"), K.dark, K.green } do B(m, cf, { 0.12, 0.018, 0.018 }, { -w * 0.2 + i * 0.15 - 0.15, -h / 2 - 0.01, 0.06 }, c, { shape = "Cylinder", collide = false, ry = i * 4 }) end
	B(m, cf, { 0.12, 0.04, 0.05 }, { w * 0.2, -h / 2, 0.055 }, hex("#39414C"), { collide = false })
	F.draw(p, "Back", art)
	return m
end
-- Work jacket on a hook; cf = the hook on the wall, faces +Z
function F.jacket(cf, parent, color, mark)
	local m = kit.group("Jacket", parent)
	local c = color or hex("#262B33")
	B(m, cf, { 0.03, 0.05, 0.02 }, { 0, 0, 0.01 }, C.steel, { collide = false }) B(m, cf, { 0.018, 0.018, 0.07 }, { 0, 0.01, 0.045 }, C.steel, { collide = false })
	local f = { material = "Fabric", collide = false, shadow = false }
	B(m, cf, { 0.38, 0.6, 0.11 }, { 0, -0.42, 0.075 }, c, { material = "Fabric", collide = false, shadow = true })
	Oval(m, cf, { 0.44, 0.2, 0.15 }, { 0, -0.13, 0.075 }, c, { material = "Fabric" })
	B(m, cf, { 0.17, 0.07, 0.1 }, { 0, -0.045, 0.08 }, c:Lerp(K.white, 0.08), f)
	for _, s in { -1, 1 } do
		B(m, cf, { 0.11, 0.56, 0.11 }, { s * 0.225, -0.42, 0.07 }, c:Lerp(K.dark, 0.15), { material = "Fabric", collide = false, shadow = false, rz = s * 6 })
		B(m, cf, { 0.112, 0.025, 0.112 }, { s * 0.25, -0.68, 0.07 }, K.red, { collide = false, shadow = false, rz = s * 6 })
		B(m, cf, { 0.1, 0.012, 0.006 }, { s * 0.1, -0.55, 0.132 }, c:Lerp(K.white, 0.2), f)
	end
	B(m, cf, { 0.012, 0.58, 0.006 }, { 0, -0.41, 0.132 }, C.steel, f)
	if mark ~= false then B(m, cf, { 0.05, 0.05, 0.006 }, { 0.09, -0.24, 0.133 }, K.white, f) B(m, cf, { 0.03, 0.03, 0.008 }, { 0.09, -0.24, 0.134 }, K.red, f) end
	return m
end
-- Fire extinguisher on the wall with its sign; cf on the floor at the wall, faces +Z
function F.extinguisher(cf, parent)
	local m = kit.group("FireExtinguisher", parent)
	local red, n = hex("#C8102E"), { collide = false, shadow = false }
	B(m, cf, { 0.08, 0.3, 0.02 }, { 0, 0.62, 0.01 }, C.steel, n)
	Cyl(m, cf, 0.15, 0.42, { 0, 0.55, 0.095 }, red, { collide = false, shadow = true }) Oval(m, cf, { 0.15, 0.1, 0.15 }, { 0, 0.76, 0.095 }, red) Cyl(m, cf, 0.152, 0.03, { 0, 0.345, 0.095 }, K.dark, n)
	Cyl(m, cf, 0.04, 0.07, { 0, 0.83, 0.095 }, C.steel, n) B(m, cf, { 0.03, 0.025, 0.13 }, { 0, 0.875, 0.12 }, K.dark, { collide = false, rx = -12 }) B(m, cf, { 0.02, 0.36, 0.02 }, { 0.085, 0.64, 0.12 }, K.dark, { collide = false, rz = 5 })
	local lab = B(m, cf, { 0.1, 0.14, 0.004 }, { 0, 0.57, 0.17 }, K.white, n) F.draw(lab, "Back", { { 0.08, 0.08, 0.84, 0.2, bg = red }, { 0.1, 0.36, 0.8, 0.06, bg = K.grey }, { 0.1, 0.5, 0.8, 0.06, bg = K.grey }, { 0.1, 0.64, 0.6, 0.06, bg = K.grey } })
	local s = B(m, cf, { 0.2, 0.2, 0.012 }, { 0, 1.75, 0.01 }, red, n)
	F.draw(s, "Back", { { 0.05, 0.05, 0.9, 0.9, bg = K.white }, { 0.08, 0.08, 0.84, 0.84, bg = red }, { 0.4, 0.32, 0.24, 0.52, bg = K.white, corner = 0.3 }, { 0.46, 0.2, 0.1, 0.14, bg = K.white }, { 0.3, 0.2, 0.28, 0.06, bg = K.white } })
	return m
end
-- Three bins with coloured lids, front +Z
function F.recycling(cf, parent)
	local m = kit.group("Recycling", parent)
	for i, b in { { "Papier", hex("#2F6FB5") }, { "Plastik", C.yellow }, { "Rest", hex("#5A616B") } } do
		local X = (i - 2) * 0.36
		local p = B(m, cf, { 0.34, 0.72, 0.38 }, { X, 0.37, 0 }, hex("#D4D8DC"), { shadow = true })
		B(m, cf, { 0.345, 0.07, 0.385 }, { X, 0.765, 0 }, b[2], { collide = false }) B(m, cf, { 0.2, 0.012, 0.13 }, { X, 0.802, 0.02 }, K.dark, { collide = false })
		F.draw(p, "Back", { { 0.2, 0.12, 0.6, 0.24, bg = b[2], corner = 0.1 }, { 0.24, 0.16, 0.52, 0.16, text = b[1], color = i == 2 and K.dark or K.white } })
	end
	return m
end
-- Hanging lamp. cf = the lamp itself, cable goes up `cable` meters. opts: d, color, light {range, brightness}
function F.pendant(cf, parent, o)
	o = o or {}
	local m = kit.group("Pendant", parent)
	local d, c = o.d or 0.34, o.color or hex("#23272D")
	Cyl(m, cf, 0.012, o.cable or 0.8, { 0, 0.16 + (o.cable or 0.8) / 2, 0 }, K.dark, { collide = false })
	Cyl(m, cf, 0.07, 0.07, { 0, 0.16, 0 }, c, { collide = false, shadow = false })
	for i, q in { 0.42, 0.62, 0.77, 0.88, 0.96, 1 } do Cyl(m, cf, d * q, 0.034, { 0, 0.15 - i * 0.03, 0 }, c, { collide = false, shadow = false }) end
	local under = Cyl(m, cf, d * 0.9, 0.012, { 0, -0.05, 0 }, hex("#FFDFA8"), { collide = false, material = "Neon", shadow = false })
	if o.light then kit.beam(under, { class = "SpotLight", face = "Left", angle = 110, range = o.light[1], brightness = o.light[2], color = hex("#FFD9A6"), shadows = o.shadows }) end
	return m
end
-- Wall screen, faces +Z, cf = middle
function F.wallScreen(cf, parent, o)
	local p = B(parent, cf, { o.w, o.h, 0.06 }, { 0, 0, 0 }, C.black, { name = o.name or "WallScreen", collide = false, shadow = false })
	F.draw(p, "Back", o.art or windowArt(K.red), true)
	return p
end

------------------------------------------------------------------ kitchen
-- Expensive automatic office coffee machine, black and stainless steel. Stands on a counter, 0.45 wide, 0.8 high,
-- 0.5 deep, front = +Z. The milk container stands on its right side (another 0.16 m).
function F.coffeeMachine(cf, parent)
	local m = kit.group("CoffeeMachine", parent)
	local black, dark, metal = hex("#1C1E22"), hex("#2A2D32"), { material = "Metal", collide = false }
	-- body: base, back column, head that hangs over the drip tray, steel cheeks
	for _, x in { -0.18, 0.18 } do B(m, cf, { 0.05, 0.02, 0.42 }, { x, 0.01, 0 }, K.dark, { collide = false }) end
	B(m, cf, { 0.45, 0.06, 0.5 }, { 0, 0.05, 0 }, black)
	B(m, cf, { 0.426, 0.3, 0.27 }, { 0, 0.23, -0.115 }, dark)
	B(m, cf, { 0.426, 0.24, 0.46 }, { 0, 0.49, -0.02 }, black, { shadow = true })
	for _, x in { -1, 1 } do
		B(m, cf, { 0.012, 0.53, 0.27 }, { x * 0.219, 0.345, -0.115 }, C.steel, metal)
		B(m, cf, { 0.012, 0.24, 0.19 }, { x * 0.219, 0.49, 0.115 }, C.steel, metal)
	end
	B(m, cf, { 0.4, 0.27, 0.01 }, { 0, 0.225, 0.023 }, C.steel, metal) -- steel splash plate behind the cups
	-- drip tray with a grille
	B(m, cf, { 0.4, 0.03, 0.215 }, { 0, 0.095, 0.135 }, C.steel, metal)
	local grille = B(m, cf, { 0.36, 0.006, 0.18 }, { 0, 0.112, 0.135 }, hex("#8D939B"), { collide = false })
	local slots = {}
	for i = 0, 11 do table.insert(slots, { 0.03 + i * 0.08, 0.08, 0.045, 0.84, bg = K.dark, corner = 0.5 }) end
	F.draw(grille, "Top", slots)
	-- touch display with coffee pictures
	local s = B(m, cf, { 0.32, 0.2, 0.012 }, { 0, 0.495, 0.214 }, K.dark, { collide = false, name = "Display" })
	local art = { { 0.015, 0.02, 0.97, 0.96, bg = hex("#12161C") }, { 0.04, 0.04, 0.7, 0.11, text = "Please choose", color = K.white, align = "Left" }, { 0.8, 0.045, 0.16, 0.1, text = "09:00", color = K.grey, bold = false } }
	for i, d in { { "Espresso", 0.35, "#4A2A18" }, { "Verlängerter", 0.7, "#5A3420" }, { "Cappuccino", 0.8, "#C99B6B" }, { "Latte", 1, "#E3C9A4" }, { "Cocoa", 0.8, "#7A4A2E" }, { "Hot water", 0.75, "#A9D8EC" } } do
		local x, y = 0.035 + ((i - 1) % 3) * 0.315, 0.18 + math.floor((i - 1) / 3) * 0.405
		local h = 0.18 * d[2]
		table.insert(art, { x, y, 0.3, 0.385, bg = hex("#2A313B"), corner = 0.08 })
		table.insert(art, { x + 0.175, y + 0.245 - h * 0.8, 0.05, h * 0.6, bg = K.white, corner = 0.4 })
		table.insert(art, { x + 0.09, y + 0.255 - h, 0.11, h, bg = K.white, corner = 0.12 })
		table.insert(art, { x + 0.1, y + 0.265 - h, 0.09, h * 0.62, bg = hex(d[3]), corner = 0.1 })
		table.insert(art, { x + 0.01, y + 0.27, 0.28, 0.1, text = d[1], color = K.white, bold = false })
	end
	F.draw(s, "Back", art, true, 420)
	-- outlet with two nozzles and one cup under it
	B(m, cf, { 0.12, 0.09, 0.09 }, { 0, 0.335, 0.115 }, dark, { collide = false })
	B(m, cf, { 0.122, 0.014, 0.092 }, { 0, 0.345, 0.115 }, C.steel, metal)
	for _, x in { -0.025, 0.025 } do Cyl(m, cf, 0.018, 0.04, { x, 0.275, 0.125 }, C.steel, metal) end
	Cyl(m, cf, 0.014, 0.12, { 0.155, 0.31, 0.12 }, C.steel, metal) -- hot water
	F.mug(cf * kit.cf(0, 0.115, 0.125, -35), m, K.white)
	-- cup warmer: steel deck with a rail and cups upside down
	B(m, cf, { 0.45, 0.014, 0.47 }, { 0, 0.617, -0.015 }, C.steel, metal)
	B(m, cf, { 0.42, 0.01, 0.01 }, { 0, 0.66, 0.205 }, C.steel, metal)
	for _, x in { -0.205, 0.205 } do
		B(m, cf, { 0.01, 0.01, 0.17 }, { x, 0.66, 0.125 }, C.steel, metal)
		B(m, cf, { 0.01, 0.045, 0.01 }, { x, 0.64, 0.205 }, C.steel, metal)
	end
	for i = 0, 3 do Cyl(m, cf, 0.075, 0.06, { -0.142 + i * 0.095, 0.655, 0.125 }, K.white, { collide = false }) Cyl(m, cf, 0.045, 0.008, { -0.142 + i * 0.095, 0.688, 0.125 }, hex("#D9DCE0"), { collide = false }) end
	-- two bean hoppers
	for _, x in { -0.107, 0.107 } do
		B(m, cf, { 0.17, 0.09, 0.18 }, { x, 0.669, -0.135 }, hex("#3B2417"), { collide = false, material = "Pebble" })
		B(m, cf, { 0.195, 0.15, 0.21 }, { x, 0.699, -0.135 }, hex("#8C9AA5"), { collide = false, material = "Glass", t = 0.62, shadow = false })
		B(m, cf, { 0.203, 0.026, 0.218 }, { x, 0.787, -0.135 }, black, { collide = false })
		B(m, cf, { 0.06, 0.008, 0.02 }, { x, 0.797, -0.05 }, C.steel, metal)
	end
	-- milk container with a hose to the outlet
	local M = cf * kit.cf(0.32, 0, 0.04)
	local can = B(m, M, { 0.14, 0.24, 0.2 }, { 0, 0.12, 0 }, C.steel, metal)
	F.draw(can, "Back", { { 0.15, 0.3, 0.7, 0.26, bg = K.white, corner = 0.15 }, { 0.2, 0.33, 0.6, 0.2, text = "Milk" } })
	B(m, M, { 0.146, 0.03, 0.206 }, { 0, 0.253, 0 }, black, { collide = false })
	B(m, M, { 0.012, 0.09, 0.012 }, { 0, 0.305, 0.03 }, black, { collide = false })
	B(m, M, { 0.2, 0.012, 0.012 }, { -0.1, 0.345, 0.03 }, black, { collide = false })
	return m
end
-- Plain cheap bag of beans with a yellow price sticker. opts.lying puts it on its back, opts.color
function F.cheapBeans(cf, parent, o)
	o = o or {}
	local m = kit.group("CheapBeans", parent)
	local c = o.color or hex("#EDE8DC")
	if o.lying then cf = cf * kit.cf(0, 0.055, 0.14, 0, -90) end
	local b = B(m, cf, { 0.18, 0.24, 0.11 }, { 0, 0.12, 0 }, c, { collide = false })
	for _, s in { 0, 180 } do -- sloped shoulders
		kit.part({ class = "WedgePart", name = "BagTop", size = { 0.18, 0.05, 0.055 }, cf = cf * kit.cf(0, 0.265, s == 0 and -0.0275 or 0.0275, s), color = c, collide = false, shadow = false, parent = m })
	end
	B(m, cf, { 0.18, 0.035, 0.022 }, { 0, 0.295, 0 }, c:Lerp(K.dark, 0.12), { collide = false })
	B(m, cf, { 0.12, 0.012, 0.028 }, { 0, 0.3, 0 }, K.dark, { collide = false }) -- clip
	F.draw(b, "Back", { { 0.08, 0.07, 0.84, 0.32, text = "Spar" }, { 0.1, 0.4, 0.8, 0.13, text = "coffee beans", bold = false }, { 0.36, 0.6, 0.6, 0.33, bg = C.yellow, corner = 0.15 }, { 0.4, 0.63, 0.52, 0.27, text = "1,99 €", color = K.red } }, false, 300)
	return m
end
-- Leberkässemmel: roll, thick slice of Leberkäse with a crust, mustard
function F.leberkaessemmel(cf, parent)
	local m = kit.group("Leberkaessemmel", parent)
	local roll, top = hex("#D69A4E"), hex("#C98638")
	Cyl(m, cf, 0.125, 0.03, { 0, 0.015, 0 }, roll, { collide = false })
	B(m, cf, { 0.14, 0.032, 0.1 }, { 0, 0.046, 0 }, hex("#E79C8C"), { collide = false })
	B(m, cf, { 0.142, 0.033, 0.014 }, { 0, 0.046, 0.05 }, hex("#8A4B22"), { collide = false })
	B(m, cf, { 0.1, 0.007, 0.085 }, { 0.005, 0.065, 0.006 }, C.yellow, { collide = false })
	Cyl(m, cf, 0.125, 0.022, { 0, 0.079, 0 }, roll, { collide = false })
	Cyl(m, cf, 0.1, 0.016, { 0, 0.098, 0 }, top, { collide = false })
	for _, r in { 0, 90 } do B(m, cf, { 0.09, 0.004, 0.008 }, { 0, 0.107, 0 }, hex("#EFCB8E"), { collide = false, ry = r }) end
	return m
end

------------------------------------------------------------------ storage
function F.carton(cf, parent, size, o)
	o = o or {}
	local m = kit.group("Carton", parent)
	local b = B(m, cf, size, { 0, size[2] / 2, 0 }, o.color or C.card)
	local art = { { 0, 0.42, 1, 0.12, bg = hex("#E3C592") }, { 0.08, 0.62, 0.36, 0.26, bg = K.white } }
	if o.text then table.insert(art, { 0.5, 0.62, 0.45, 0.26, text = o.text }) end
	F.draw(b, "Back", art)
	return m
end
-- Heavy storage shelf with boxes; opts: w, d, h, levels, fill (bool)
function F.shelf(cf, parent, o)
	o = o or {}
	local m = kit.group("Shelf", parent)
	local w, d, h, n = o.w or 1.8, o.d or 0.5, o.h or 2, o.levels or 4
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do B(m, cf, { 0.05, h, 0.05 }, { x * (w / 2 - 0.025), h / 2, z * (d / 2 - 0.025) }, o.post or hex("#2F5FA8")) end end
	for i = 1, n do
		local y = 0.12 + (i - 1) * (h - 0.2) / math.max(1, n - 1)
		B(m, cf, { w, 0.04, d }, { 0, y, 0 }, o.board or C.steel, { shadow = true })
		if o.fill and i < n then
			local x, k = -w / 2 + 0.1, i * 3
			while x < w / 2 - 0.35 do
				k += 1
				local bw = 0.28 + (k * 5 % 4) * 0.07
				local bh = 0.2 + (k * 3 % 5) * 0.045
				if x + bw > w / 2 - 0.06 then break end
				if k % 5 ~= 0 then
					F.carton(cf * kit.cf(x + bw / 2, y + 0.02, 0, (k % 3 - 1) * 3), m, { bw, bh, d * 0.75 }, { color = (k % 4 == 0) and K.grey or nil })
				end
				x += bw + 0.05
			end
		end
	end
	return m
end
return F
