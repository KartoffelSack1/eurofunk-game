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
			l.Font = Enum.Font[it.bold == false and "Gotham" or "GothamBold"]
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
-- opts.kind: "ficus" (default), "snake", "palm", "small"; opts.h total height; opts.pot color
function F.plant(cf, parent, o)
	o = o or {}
	local m = kit.group("Plant", parent)
	local kind = o.kind or "ficus"
	local h = o.h or (kind == "small" and 0.32 or kind == "snake" and 1.1 or 1.8)
	local pd = kind == "small" and 0.14 or 0.42
	local ph = kind == "small" and 0.13 or 0.42
	Cyl(m, cf, pd, ph, { 0, ph / 2, 0 }, o.pot or K.white, { name = "Pot" })
	Cyl(m, cf, pd * 0.86, 0.02, { 0, ph + 0.005, 0 }, C.soil, { collide = false })
	if kind == "ficus" then
		Cyl(m, cf, 0.06, h * 0.5, { 0, ph + h * 0.22, 0 }, C.walnut, { collide = false })
		local s = h - ph
		for i, b in { { 0, 0.62, 0, 0.44 }, { 0.17, 0.42, 0.1, 0.34 }, { -0.18, 0.46, 0.06, 0.32 }, { 0.03, 0.4, -0.18, 0.33 }, { 0.04, 0.84, 0.03, 0.27 } } do
			F.ball(m, cf, b[4] * s * 0.95, { b[1] * s * 0.7, ph + b[2] * s, b[3] * s * 0.7 }, i % 2 == 0 and C.leaf2 or C.leaf, { collide = false, material = "Grass" })
		end
	elseif kind == "palm" then
		Cyl(m, cf, 0.08, h * 0.55, { 0, ph + h * 0.26, 0 }, C.walnut, { collide = false })
		for i = 0, 7 do
			local a = cf * kit.cf(0, h * 0.8, 0, i * 45)
			B(m, a, { 0.12, 0.015, 0.42 }, { 0, 0.09, 0.2 }, i % 2 == 0 and C.leaf or C.leaf2, { rx = -28, collide = false })
			B(m, a, { 0.09, 0.015, 0.36 }, { 0, 0.09, 0.52 }, i % 2 == 0 and C.leaf or C.leaf2, { rx = 32, collide = false })
		end
	else
		local n = kind == "small" and 4 or 8
		for i = 1, n do
			local len = (h - ph) * (0.7 + 0.3 * ((i * 7) % 5) / 4)
			local r = pd * 0.24
			B(m, cf * kit.cf(0, 0, 0, i * 360 / n), { pd * 0.17, len, 0.015 }, { 0, ph + len / 2, r }, i % 2 == 0 and C.leaf or C.leaf2, { rx = 9, collide = false })
		end
	end
	return m
end

------------------------------------------------------------------ seats
-- Office chair on wheels. The person looks towards local -Z (to the desk).
function F.officeChair(cf, parent, o)
	o = o or {}
	local m = kit.group("OfficeChair", parent)
	local c = o.color or C.black
	for i = 0, 2 do B(m, cf, { 0.6, 0.04, 0.05 }, { 0, 0.07, 0 }, C.steel, { ry = i * 60, collide = false }) end
	Cyl(m, cf, 0.06, 0.34, { 0, 0.25, 0 }, C.steel, { collide = false })
	B(m, cf, { 0.5, 0.09, 0.48 }, { 0, 0.46, 0 }, c, { material = "Fabric" })
	B(m, cf, { 0.46, 0.6, 0.07 }, { 0, 0.88, 0.24 }, c, { material = "Fabric", rx = 8 })
	B(m, cf, { 0.05, 0.03, 0.3 }, { -0.28, 0.68, 0.02 }, C.steel, { collide = false })
	B(m, cf, { 0.05, 0.03, 0.3 }, { 0.28, 0.68, 0.02 }, C.steel, { collide = false })
	return m
end
-- Simple stacking chair. The person looks towards local -Z.
function F.chair(cf, parent, o)
	o = o or {}
	local m = kit.group("Chair", parent)
	local c = o.color or K.grey
	B(m, cf, { 0.46, 0.04, 0.44 }, { 0, 0.45, 0 }, c, { shadow = true })
	B(m, cf, { 0.44, 0.34, 0.03 }, { 0, 0.72, 0.22 }, c, { rx = 8 })
	for _, x in { -0.21, 0.21 } do
		B(m, cf, { 0.025, 0.45, 0.025 }, { x, 0.22, -0.19 }, C.steel, { collide = false })
		B(m, cf, { 0.025, 0.62, 0.025 }, { x, 0.3, 0.2 }, C.steel, { collide = false })
		B(m, cf, { 0.025, 0.025, 0.42 }, { x, 0.013, 0 }, C.steel, { collide = false })
	end
	return m
end
-- Sofa, seat opens towards +Z. opts.w width
function F.sofa(cf, parent, o)
	o = o or {}
	local m = kit.group("Sofa", parent)
	local w, c = o.w or 1.8, o.color or C.fabric
	B(m, cf, { w, 0.24, 0.78 }, { 0, 0.2, 0 }, c, { material = "Fabric" })
	B(m, cf, { w, 0.5, 0.18 }, { 0, 0.55, -0.3 }, c, { material = "Fabric" })
	local n = math.max(1, math.floor(w / 0.75))
	local iw = w - 0.36
	for i = 1, n do
		B(m, cf, { iw / n - 0.02, 0.13, 0.56 }, { -iw / 2 + (i - 0.5) * iw / n, 0.385, 0.1 }, c:Lerp(K.white, 0.14), { material = "Fabric" })
	end
	for _, x in { -1, 1 } do B(m, cf, { 0.17, 0.5, 0.78 }, { x * (w / 2 - 0.085), 0.33, 0 }, c, { material = "Fabric" }) end
	B(m, cf, { w - 0.1, 0.08, 0.68 }, { 0, 0.04, 0 }, K.dark, { collide = false })
	if o.cushion ~= false then B(m, cf, { 0.36, 0.36, 0.1 }, { w / 2 - 0.42, 0.6, -0.12 }, K.red, { material = "Fabric", rx = -18, rz = 8, collide = false }) end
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
local function windowArt(accent)
	return { { 0, 0, 1, 1, bg = C.screen }, { 0, 0, 1, 0.08, bg = accent }, { 0.03, 0.13, 0.3, 0.8, bg = hex("#1D3A57") },
		{ 0.36, 0.13, 0.61, 0.46, bg = hex("#27557D") }, { 0.36, 0.64, 0.29, 0.29, bg = K.green }, { 0.68, 0.64, 0.29, 0.29, bg = accent },
		{ 0.05, 0.18, 0.22, 0.05, bg = K.white }, { 0.05, 0.28, 0.26, 0.05, bg = K.grey }, { 0.05, 0.38, 0.18, 0.05, bg = K.grey }, { 0.05, 0.48, 0.24, 0.05, bg = K.grey } }
end
F.screenArt = windowArt
-- Flat monitor on a foot, screen towards +Z; opts: w, h, art, accent
function F.monitor(cf, parent, o)
	o = o or {}
	local m = kit.group("Monitor", parent)
	local w, h = o.w or 0.55, o.h or 0.33
	B(m, cf, { 0.22, 0.015, 0.16 }, { 0, 0.008, 0 }, C.black, { collide = false })
	B(m, cf, { 0.04, 0.2, 0.03 }, { 0, 0.1, -0.03 }, C.black, { collide = false })
	local s = B(m, cf, { w, h, 0.03 }, { 0, 0.14 + h / 2, 0 }, C.black, { collide = false, name = "Screen" })
	local items = { { 0.02, 0.03, 0.96, 0.94, bg = C.screen } }
	for _, a in o.art or windowArt(o.accent or K.red) do
		local n = table.clone(a)
		n[1], n[2], n[3], n[4] = 0.02 + a[1] * 0.96, 0.03 + a[2] * 0.94, a[3] * 0.96, a[4] * 0.94
		table.insert(items, n)
	end
	F.draw(s, "Back", items, true)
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
-- Office desk with two monitors, keyboard, mouse, phone, mug, cables. Person sits at +Z.
-- opts: w, d, monitors (0..2), laptop (bool: one monitor and an open laptop), chair (bool), mug (color), plant (bool), accent
function F.officeDesk(cf, parent, o)
	o = o or {}
	local m = kit.group("OfficeDesk", parent)
	local w, d, h = o.w or 1.6, o.d or 0.8, 0.74
	B(m, cf, { w, 0.035, d }, { 0, h - 0.018, 0 }, o.top or K.white, { shadow = true })
	B(m, cf, { w, 0.036, 0.015 }, { 0, h - 0.018, d / 2 + 0.005 }, C.oak, { collide = false })
	for _, x in { -1, 1 } do
		B(m, cf, { 0.06, h - 0.07, 0.08 }, { x * (w / 2 - 0.12), h / 2, 0 }, C.steel)
		B(m, cf, { 0.07, 0.03, d - 0.1 }, { x * (w / 2 - 0.12), 0.015, 0 }, C.steel, { collide = false })
	end
	B(m, cf, { w - 0.36, 0.3, 0.02 }, { 0, h - 0.24, -d / 2 + 0.1 }, K.grey, { collide = false })
	B(m, cf, { 0.03, h - 0.1, 0.03 }, { w / 2 - 0.25, h / 2, -d / 2 + 0.06 }, C.black, { collide = false }) -- cable
	local n = if o.laptop then 1 else o.monitors or 2
	local kx = o.laptop and -0.27 or 0 -- a desk with a laptop has its keyboard on the left
	for i = 1, n do
		F.monitor(cf * kit.cf(kx + (i - (n + 1) / 2) * 0.59, h, -0.18, o.laptop and 8 or (i - (n + 1) / 2) * -14), m, { accent = o.accent })
	end
	local kb = B(m, cf, { 0.42, 0.018, 0.14 }, { kx, h + 0.01, 0.17 }, C.black, { collide = false })
	local keys = {}
	for r = 0, 3 do table.insert(keys, { 0.03, 0.08 + r * 0.22, 0.94, 0.16, bg = K.grey }) end
	F.draw(kb, "Top", keys)
	B(m, cf, { 0.06, 0.025, 0.1 }, { kx + 0.3, h + 0.013, 0.18 }, C.black, { collide = false })
	B(m, cf, { 0.17, 0.05, 0.19 }, { -w / 2 + 0.17, h + 0.025, -0.02 }, C.black, { collide = false, rx = 8 }) -- phone
	B(m, cf, { 0.05, 0.03, 0.2 }, { -w / 2 + 0.12, h + 0.07, -0.02 }, C.black, { collide = false, rx = 8 })
	if o.laptop then
		F.laptop(cf * kit.cf(0.36, h, 0.06, -10), m)
	else
		B(m, cf, { 0.21, 0.01, 0.29 }, { w / 2 - 0.3, h + 0.006, 0.2 }, C.paper, { collide = false, ry = 12 })
	end
	F.mug(cf * kit.cf(w / 2 - 0.12, h, -0.2, 40), m, o.mug or K.red)
	if o.plant then F.plant(cf * kit.cf(-w / 2 + 0.14, h, -0.24), m, { kind = "small" }) end
	if o.chair ~= false then F.officeChair(cf * kit.cf(0.05, 0, d / 2 + 0.22, o.chairTurn or 12), m) end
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
