-- EF2, ground floor: the production hall. Run in the project folder: lune run build/maps/ef2ground.luau
-- Meters, origin = lift door, +X right, +Z into the hall (towards the roller gate and the sun), floor top y = 0.
-- S.save moves everything to x = 22000 studs. Plan:
--   z  0 .. 5      lift lobby (x -5 .. 5): safety shoes, visitor coats
--   z  5 .. 29     the hall (x -24 .. 24, 6.5 m high): Mechanik x < 0, Fertigung x > 0, the podium in the middle, roller gate at the end
-- Mood: light grey concrete, steel, yellow floor marks, sun through the skylights, sparks in the corner.
local kit = require("../lib/kit")
local F = require("../lib/furniture")
local Shell = require("../lib/shell")
local Text = require("../../src/shared/Text")
local logo = require("../lib/logo")
local U = require("../lib/studio")
local R = require("../lib/controlroom")
local edesk = require("../lib/edesk")
local cf, K, C, B, Cyl = kit.cf, kit.colors, F.colors, F.box, F.cyl
local hex = kit.roblox.Color3.fromHex
local O = cf(0, 0, 0)
local FLAT = { collide = false, shadow = false }
local METAL = { collide = false, shadow = false, material = "Metal" }
local NEON = { collide = false, shadow = false, material = "Neon" }
local WOOD = { collide = false, shadow = false, material = "Wood" }
local CLOTH = { collide = false, shadow = false, material = "Fabric" }

local root = kit.group("EF2Ground", nil)
local H, HH = 3.2, 6.5 -- ceilings: lobby, hall
local PANEL = hex("#E3E5E6")
local S = Shell.new(root, { h = H, wall = hex("#EEEFEF") })
local G = S.G
local IN, OUT = 0.12, 0.3
local WARM, DAY, COLD = Shell.WARM, Shell.DAY, Shell.COLD
local YELLOW, INK, BLUE, STEEL = hex("#F5C024"), hex("#22262C"), hex("#2C5C93"), hex("#A7ADB4")
local ORANGE, DARKST, SHEET = hex("#EE7A2B"), hex("#4A5058"), hex("#C4CAD0")

------------------------------------------------------------------ floors
do
	S.slab(-24.3, -0.3, 24.3, 29.3, -0.08, 0.5, hex("#8D9094"), "Concrete", { name = "Foundation" })
	S.slab(-5, -0.1, 5, 5, 0, 0.1, hex("#8E949A"), "Concrete", { name = "LobbyFloor" })
	S.slab(-24, 5, 24, 29, 0, 0.1, hex("#B4B8BA"), "Concrete", { name = "HallFloor" })
	S.tiles(-24, 5, 24, 29, 4, 4, { hex("#ADB1B4"), hex("#BABEC0"), hex("#B0B4B6") }, 6, "Concrete", 4)
	S.joints(-24, 5, 24, 29, 4, hex("#8F9498"))
end

------------------------------------------------------------------ walls
do
	S.wall(-5, 0, 5, 0, { h = H + IN }) S.wall(-5, 0, -5, 4.95, { h = H + IN }) S.wall(5, 0, 5, 4.95, { h = H + IN })
	local steel = hex("#53606C")
	S.wall(-24, 5, 24, 5, { h = HH + IN, color = PANEL, ops = {
		{ at = 0, w = 2.4, h = 2.3, kind = "door", id = "Production", double = true, access = "Department", side = -1, color = hex("#3D4650"), readerX = 1.5 },
		{ at = -6.7, w = 1.2, kind = "door", id = "Store", locked = true, sign = "Store: screws", color = steel },
		{ at = -9.3, w = 1.2, kind = "door", id = "Store 2", locked = true, sign = "Store: more screws", color = steel } } })
	S.wall(-24, 5, -24, 29, { h = HH + IN, t = OUT, color = PANEL }) S.wall(24, 5, 24, 29, { h = HH + IN, t = OUT, color = PANEL })
	S.wall(-24, 29, 24, 29, { h = HH + IN, t = OUT, color = PANEL, ops = { { at = -15.5, w = 14, kind = "window", sill = 4.1, top = 5.9 }, { at = 15.5, w = 14, kind = "window", sill = 4.1, top = 5.9 } } })
end

------------------------------------------------------------------ stations and anchors
S.station("PanelCutter", cf(-23.12, 0, 14.6, 90), { w = 6, h = 3.4, y = 2, view = 5.4, eye = 1.8, stand = 3.2 })
S.station("FrameFit", cf(23.12, 0, 13, -90), { w = 6.4, h = 3.6, y = 2.05, view = 5.7, eye = 1.8, stand = 3.3 })
S.station("LiftTest", cf(10, 0, 5.8), { w = 6, h = 3.6, y = 2.05, view = 5.6, eye = 1.8, stand = 3.3 })
do
	kit.anchor("Spawn", { Id = "EF2Ground" }, cf(0, 0.1, 2.2, 180), G.Anchors)
	for i, q in { { -4.7, 0.25, 4.6 }, { 21.4, 0.25, 28.4 }, { 8.35, 0.76, 27.31 }, { -13.15, 0.69, 6.16 } } do kit.anchor("LostSpot", { Id = "EF2Ground" .. i }, cf(q[1], q[2], q[3]), G.Anchors, { 0.5, 0.5, 0.5 }) end -- places of lost things
	S.way("Lift", 0, 1.5) S.interact("Lift", 0.98, 1.25, 0.25)
	S.way("Production", 1.6, 8.6) S.interact("Talk:ProductionLead", 2.5, 1.3, 9.1) S.npc("ProductionLead", 3.0, 9.7, 30)
	S.npc("ProductionMate1", -9.6, 17.2, 200) S.npc("ProductionMate2", 9.6, 17.9, 170)
	S.way("ExamProduction", 0, 13.2) S.interact("Task:ExamProduction", 0, 1.35, 14.0)
	S.ambience("Lobby", -5, 0, 5, 5) S.ambience("Office", -24, 5, 24, 29, HH)
end

------------------------------------------------------------------ roof with skylights, steel frame, light
do
	local r = G.Ceiling
	local function roof(x1, z1, x2, z2, y, color, material) S.slab(x1, z1, x2, z2, y + 0.5, 0.5, color, material, { name = "Roof", parent = r, shadow = true }) end
	roof(-5.2, -0.3, 5.2, 4.92, H, hex("#F1F2F2"), "Plaster")
	local tin = hex("#D3D8DB")
	roof(-24.3, 4.92, 24.3, 10.2, HH, tin) roof(-24.3, 12.4, 24.3, 20.4, HH, tin) roof(-24.3, 22.6, 24.3, 29.3, HH, tin)
	for _, z in { 11.3, 21.5 } do -- two long skylights
		for _, s in { -1, 1 } do roof(s == 1 and 20 or -24.3, z - 1.1, s == 1 and 24.3 or -20, z + 1.1, HH, tin) end
		B(r, O, { 40, 0.06, 2.3 }, { 0, HH + 0.45, z }, hex("#CFE9F5"), { name = "Skylight", material = "Glass", t = 0.8, shadow = false, collide = false }) for i = 0, 16 do B(r, O, { 0.08, 0.12, 2.24 }, { -20 + i * 2.5, HH + 0.4, z }, K.white, { shadow = true, collide = false }) end
	end
	roof(0, 10.15, 15, 12.45, HH, tin) -- no sun on the test bench
	for i = 0, 11 do local z = ({ 6.2, 7.7, 9.2, 13.4, 14.9, 16.4, 17.9, 19.4, 23.6, 25.1, 26.6, 28.1 })[i + 1] B(r, O, { 47.7, 0.05, 0.12 }, { 0, HH - 0.02, z }, hex("#B4BBC0"), FLAT) end
	-- steel portals: columns at the walls, beams with a lattice
	for _, x in { -18, -6, 6, 18 } do
		B(r, O, { 0.3, 0.32, 23.7 }, { x, HH - 0.2, 17 }, hex("#5B6771"), { material = "Metal", collide = false, shadow = false }) B(r, O, { 0.42, 0.05, 23.7 }, { x, HH - 0.38, 17 }, hex("#6B7883"), METAL)
		if x ~= 6 then B(r, O, { 0.36, HH, 0.24 }, { x, HH / 2, 5.2 }, hex("#5B6771"), { material = "Metal", shadow = false }) end B(r, O, { 0.36, HH, 0.24 }, { x, HH / 2, 28.72 }, hex("#5B6771"), { material = "Metal", shadow = false }) for i = 0, 5 do if x ~= 6 then B(r, O, { 0.37, 0.12, 0.25 }, { x, 0.12 + i * 0.24, 5.2 }, i % 2 == 0 and YELLOW or INK, FLAT) end B(r, O, { 0.37, 0.12, 0.25 }, { x, 0.12 + i * 0.24, 28.72 }, i % 2 == 0 and YELLOW or INK, FLAT) end
	end
	-- big bell lamps
	for i, q in { { -18.5, 9 }, { -18.5, 17 }, { -18.5, 25 }, { -10, 9 }, { -10, 17 }, { -10, 25 }, { 0, 9 }, { 0, 25.2 }, { 10, 13.4 }, { 10, 18.5 }, { 10, 25 }, { 18.5, 9.5 }, { 18.5, 17.5 }, { 18.5, 25 } } do
		local at = cf(q[1], 5.45, q[2]) Cyl(r, at, 0.03, 0.95, { 0, 0.6, 0 }, INK, FLAT) Cyl(r, at, 0.3, 0.24, { 0, 0.2, 0 }, hex("#3D4650"), FLAT) Cyl(r, at, 0.8, 0.12, { 0, 0.03, 0 }, hex("#3D4650"), FLAT) local p = Cyl(r, at, 0.7, 0.02, { 0, -0.04, 0 }, DAY, NEON)
		local heart = B(r, at, { 0.6, 0.02, 0.6 }, { 0, -0.08, 0 }, DAY, { t = 1, collide = false, shadow = false }) kit.beam(heart, { range = 12, brightness = 2.0, angle = 150, color = hex("#FFF5E6"), shadows = false })
	end
	for _, q in { { -16, 11 }, { -16, 22 }, { -4, 16.5 }, { 7, 13 }, { 7, 23 }, { 18, 15 }, { 18, 24 }, { 0, 23 } } do S.fill(q[1], 3, q[2], 15, 0.75, hex("#FFF4E4")) end
end

------------------------------------------------------------------ small things of this floor
local function sign(at, g, w, h, text, bg, fg, o) o = o or {} return F.sign(at, g, { w = w, h = h, text = text, bg = bg or INK, color = fg or K.white, depth = o.depth or 0.03, glow = o.glow, size = o.size, t = o.t }) end
local function lane(g, x1, z1, x2, z2, color, w) -- mark on the floor
	local dx, dz = x2 - x1, z2 - z1
	B(g, cf((x1 + x2) / 2, 0.006, (z1 + z2) / 2, math.deg(math.atan2(-dz, dx))), { math.sqrt(dx * dx + dz * dz) + (w or 0.12), 0.012, w or 0.12 }, { 0, 0, 0 }, color or YELLOW, { collide = false, shadow = false, name = "FloorMark" })
end
local function zone(g, x1, z1, x2, z2, color) lane(g, x1, z1, x2, z1, color) lane(g, x2, z1, x2, z2, color) lane(g, x2, z2, x1, z2, color) lane(g, x1, z2, x1, z1, color) end
local function tiger(g, at, w, h, n) -- yellow and black stripes on a flat bar, along X
	local p = B(g, at, { w, h, 0.02 }, { 0, 0, 0 }, YELLOW, FLAT)
	local art = { { 0, 0, 1, 1, bg = YELLOW } } for i = 0, n - 1 do table.insert(art, { (i + 0.25) / n, 0, 0.5 / n, 1, bg = INK }) end F.draw(p, "Back", art)
	return p
end
local function crate(g, at, w, h, d, text) -- wooden crate
	B(g, at, { w, h, d }, { 0, h / 2 + 0.1, 0 }, hex("#CFA673"), { material = "WoodPlanks", shadow = true }) for _, x in { -1, 0, 1 } do B(g, at, { 0.12, 0.1, d }, { x * (w / 2 - 0.08), 0.05, 0 }, hex("#A87C4C"), WOOD) end
	for _, s in { -1, 1 } do B(g, at, { 0.12, h, d + 0.05 }, { s * (w / 2 - 0.06), h / 2 + 0.1, 0 }, hex("#B98C59"), WOOD) B(g, at, { w, 0.12, d + 0.05 }, { 0, h / 2 + 0.1 + s * (h / 2 - 0.06), 0 }, hex("#B98C59"), WOOD) end
	if text then for _, s in { 0, 180 } do sign(at * cf(0, h / 2 + 0.1, 0, s) * cf(0, 0, d / 2 + 0.03), g, w * 0.66, h * 0.3, text, hex("#CFA673"), INK, { depth = 0.012 }) end end
end
local function towerLight(g, at, on) for i, c in { hex("#2FD07A"), YELLOW, K.red } do Cyl(g, at, 0.08, 0.09, { 0, 0.05 + (i - 1) * 0.1, 0 }, i == on and c or c:Lerp(INK, 0.6), i == on and NEON or FLAT) end end

------------------------------------------------------------------ lift lobby: everybody gets shoes
do
	local g = G.Lobby
	U.lift(cf(0, 0, 0.075), g, { floor = "0" })
	B(g, O, { 9.8, 3.18, 0.02 }, { 0, 1.59, 0.085 }, hex("#2F3A45"), FLAT)
	sign(cf(-3.05, 2.3, 0.11), g, 2.2, 0.95, "EF2", hex("#2F3A45"), K.white, { depth = 0.02, size = 0.95 }) sign(cf(-3.05, 1.72, 0.11), g, 2.8, 0.26, "Ground floor: here it gets heavy", hex("#2F3A45"), YELLOW, { depth = 0.02 })
	B(g, O, { 2.1, 0.95, 0.03 }, { 3.1, 1.95, 0.105 }, K.white, FLAT) logo.full(cf(3.1, 1.95, 0.135), 0.62, g, { depth = 0.03 })
	-- shoe shelf: safety shoes in every size, left wall
	do
		local Q = cf(-4.92, 0, 2.6, 90)
		B(g, Q, { 3.6, 2.2, 0.03 }, { 0, 1.15, 0.02 }, hex("#D8BD94"), WOOD) for i = 0, 4 do B(g, Q, { 3.6, 0.04, 0.42 }, { 0, 0.12 + i * 0.4, 0.23 }, C.oak, WOOD) end for _, x in { -1.8, 0, 1.8 } do B(g, Q, { 0.05, 2.2, 0.42 }, { x, 1.1, 0.22 }, INK, FLAT) end B(g, Q, { 3.6, 2.2, 0.42 }, { 0, 1.1, 0.23 }, K.white, { t = 1, shadow = false })
		for r = 0, 3 do for k = 0, 5 do local x = -1.5 + k * 0.6 if (r * 5 + k * 3) % 7 ~= 0 then for _, s in { -1, 1 } do B(g, Q, { 0.1, 0.09, 0.27 }, { x + s * 0.07, 0.19 + r * 0.4, 0.26 }, k % 3 == 1 and hex("#7A5A3C") or hex("#33383F"), FLAT) B(g, Q, { 0.1, 0.12, 0.12 }, { x + s * 0.07, 0.28 + r * 0.4, 0.18 }, k % 3 == 1 and hex("#7A5A3C") or hex("#33383F"), FLAT) B(g, Q, { 0.105, 0.03, 0.1 }, { x + s * 0.07, 0.17 + r * 0.4, 0.37 }, r % 2 == 0 and YELLOW or K.red, FLAT) end end end sign(Q * cf(-0.9, 0.14 + r * 0.4, 0.45), g, 0.36, 0.07, ({ "36 - 40", "41 - 44", "45 - 47", "Bigfoot" })[r + 1], YELLOW, INK, { depth = 0.012 }) end
		for k = 0, 3 do U.helmet(Q * cf(-1.3 + k * 0.62, 1.76, 0.25), g, ({ YELLOW, K.white, YELLOW, ORANGE })[k + 1]) end sign(Q * cf(0, 2.5, 0.03), g, 3.2, 0.34, "Safety shoes. Fashion is upstairs.", YELLOW, INK, { depth = 0.05 })
	end
	-- visitor coats, right wall
	do
		local Q = cf(4.92, 0, 2.6, -90)
		B(g, Q, { 3.4, 0.14, 0.04 }, { 0, 1.85, 0.02 }, C.oak, WOOD) for k = 0, 5 do local x = -1.4 + k * 0.56 Cyl(g, Q * cf(x, 1.85, 0.08, 0, 90), 0.03, 0.1, { 0, 0, 0 }, C.steel, METAL) if k ~= 3 then B(g, Q, { 0.42, 0.95, 0.12 }, { x, 1.3, 0.1 }, K.white, CLOTH) for _, s in { -1, 1 } do B(g, Q, { 0.11, 0.72, 0.13 }, { x + s * 0.24, 1.38, 0.1 }, hex("#E4E7EA"), { collide = false, shadow = false, material = "Fabric", rz = s * 5 }) end B(g, Q, { 0.012, 0.9, 0.01 }, { x, 1.28, 0.165 }, hex("#B9BEC6"), FLAT) B(g, Q, { 0.1, 0.06, 0.01 }, { x + 0.11, 1.52, 0.165 }, K.red, FLAT) end end
		sign(Q * cf(0, 2.2, 0.03), g, 2.6, 0.26, "Visitor coats (one size, too big)", hex("#2F3A45"), K.white, { depth = 0.04 }) B(g, Q, { 2.6, 0.45, 0.42 }, { 0, 0.225, 0.26 }, C.oak, { material = "Wood", shadow = true }) for k = 0, 2 do B(g, Q, { 0.8, 0.07, 0.4 }, { -0.85 + k * 0.85, 0.485, 0.26 }, k == 1 and YELLOW or hex("#59636E"), CLOTH) end
	end
	-- ear plugs, rules, plants
	local W = cf(-3.1, 0, 4.92, 180)
	F.poster(W * cf(0, 1.75, 0.02), g, { w = 1.0, h = 1.35, title = "Ears. Eyes. Feet. You need them later.", bg = YELLOW, color = INK, art = { { 0.12, 0.62, 0.2, 0.15, bg = INK, corner = 0.5 }, { 0.4, 0.62, 0.2, 0.15, bg = K.white, corner = 0.5 }, { 0.46, 0.66, 0.08, 0.07, bg = INK, corner = 0.5 }, { 0.68, 0.66, 0.2, 0.11, bg = INK, corner = 0.3 } }, sub = "Thank you. The machines." })
	local dir = B(g, cf(3.1, 1.75, 4.9, 180), { 1.5, 1.35, 0.05 }, { 0, 0, 0 }, INK, { collide = false, shadow = false, name = "Directory" })
	local items = { { 0, 0, 1, 1, bg = INK }, { 0, 0, 1, 0.025, bg = YELLOW }, { 0.07, 0.06, 0.86, 0.13, text = "EF2  Where is what?", color = K.white, align = "Left" } }
	for i, r in { { "0", "Mechanik  <", true }, { "0", "Fertigung  >", true }, { "0", "Packing, gate", true }, { "3", "M-Sol, IT-Sol, Piazza" }, { "?", "The missing 10 mm key" } } do local y = 0.24 + (i - 1) * 0.145 if r[3] then table.insert(items, { 0.05, y, 0.9, 0.13, bg = hex("#343A43"), corner = 0.12 }) end table.insert(items, { 0.08, y + 0.03, 0.1, 0.075, text = r[1], color = r[3] and YELLOW or K.grey }) table.insert(items, { 0.22, y + 0.03, 0.7, 0.07, text = r[2], color = r[3] and K.white or hex("#A9B0B8"), align = "Left", bold = r[3] == true }) end
	F.draw(dir, "Back", items)
	F.plant(cf(4.45, 0, 0.5), g, { kind = "snake", h = 1.2, pot = YELLOW }) F.plant(cf(-4.45, 0, 0.45), g, { kind = "ficus", h = 1.7 })
	tiger(g, cf(0, 2.72, 4.9, 180), 2.6, 0.12, 12) sign(cf(0, 2.52, 4.9, 180), g, 2.4, 0.24, "Production", hex("#2F3A45"), K.white, { depth = 0.04, glow = true })
	for _, s in { -1, 1 } do lane(g, s * 0.75, 0.6, s * 0.75, 4.8) end sign(cf(0, 0.006, 3.4, 180, -90), g, 1.1, 0.5, "Shoes on?", hex("#8E949A"), YELLOW, { depth = 0.01, t = 1 })
	for _, x in { -2.6, 2.6 } do S.lamp(x, 2.5, 3.4, 90, 6, 1.6, DAY, { w = 0.12 }) end S.lamp(0, 2.5, 3.4, 90, nil, nil, DAY, { w = 0.12 }) S.fill(0, 1.9, 2.8, 9, 0.8)
	U.exitSign(cf(1.75, 2.85, 0.135), g)
end

------------------------------------------------------------------ hall: floor marks, walls, crane, gate, forklift
do
	local g = G.Hall
	for _, s in { -1, 1 } do lane(g, s * 3.4, 6.4, s * 3.4, 28.4) end -- the aisle around the podium
	zone(g, -22.6, 21.2, -13.6, 28.2) zone(g, -13.4, 15.2, -5, 21.6) zone(g, 4.6, 19.0, 22.6, 24.2) zone(g, 13.4, 25, 23, 28.4)
	for i = 0, 5 do lane(g, -1.6 + i * 0.64, 26.6, -1.6 + i * 0.64, 28.2, i % 2 == 0 and YELLOW or K.white, 0.22) end
	for k = 0, 3 do for _, s in { -1, 1 } do B(g, cf(s * 2.6, 0.006, 8 + k * 0.5 + 14.4 * (k // 2) * 0, s * 45), { 0.5, 0.012, 0.1 }, { 0, 0, 0 }, YELLOW, FLAT) end end
	-- blue band and big words on the walls
	for _, q in { { cf(-23.84, 0, 17, 90), 23.6 }, { cf(23.84, 0, 17, -90), 23.6 } } do B(g, q[1], { q[2], 0.5, 0.02 }, { 0, 4.85, 0 }, BLUE, FLAT) B(g, q[1], { q[2], 0.06, 0.025 }, { 0, 4.55, 0 }, K.red, FLAT) end
	sign(cf(-23.82, 5.6, 22.8, 90), g, 6, 0.85, "Mechanik", PANEL, BLUE, { depth = 0.02 }) sign(cf(23.82, 5.6, 21, -90), g, 6, 0.85, "Fertigung", PANEL, BLUE, { depth = 0.02 })
	B(g, O, { 47.6, 0.5, 0.02 }, { 0, 3.75, 28.835 }, BLUE, FLAT) sign(cf(-11.5, 5.75, 5.1), g, 9, 0.7, "A millimetre is a lot.", PANEL, hex("#4A5058"), { depth = 0.02 })
	-- crane: rails on brackets, bridge, trolley, hook
	do
		local yel = hex("#F0B71C")
		for _, z in { 6.05, 28.0 } do B(g, O, { 47, 0.26, 0.2 }, { 0, 5.0, z }, hex("#4A5058"), { material = "Metal", collide = false, shadow = false }) B(g, O, { 47, 0.06, 0.08 }, { 0, 5.16, z }, C.steel, METAL) for _, x in { -18, -6, 18 } do B(g, O, { 0.3, 0.2, 0.9 }, { x, 4.78, z < 10 and 5.6 or 28.4 }, hex("#5B6771"), METAL) end end
		for _, x in { -5.25, -4.55 } do B(g, O, { 0.2, 0.42, 22.3 }, { x, 5.42, 17 }, yel, { collide = false, shadow = true, material = "Metal" }) end for _, z in { 6.05, 28.0 } do B(g, O, { 1.6, 0.34, 0.34 }, { -4.9, 5.34, z }, INK, FLAT) end sign(cf(-4.44, 5.42, 15, 90), g, 2.6, 0.28, "Kran 1: 2 t. Kran 2: Thursday.", yel, INK, { depth = 0.02 })
		local T = cf(-4.9, 5.75, 18.6) B(g, T, { 1.1, 0.4, 0.9 }, { 0, 0, 0 }, hex("#3D4650"), { collide = false, shadow = true }) Cyl(g, T * cf(0, -0.32, 0, 90, 0, 90), 0.34, 0.8, { 0, 0, 0 }, C.steel, METAL) for _, s in { -1, 1 } do Cyl(g, T, 0.025, 2.0, { 0, -1.4, s * 0.12 }, INK, METAL) end
		local h = T * cf(0, -2.55, 0) B(g, h, { 0.3, 0.42, 0.36 }, { 0, 0, 0 }, yel, { collide = false, shadow = true }) B(g, h, { 0.07, 0.2, 0.07 }, { 0, -0.3, 0 }, C.steel, METAL) for i = 0, 6 do B(g, h * cf(0, -0.52, 0, 0, 0, i * 38 - 40), { 0.1, 0.06, 0.07 }, { 0, -0.13, 0 }, C.steel, METAL) end
		for _, s in { -1, 1 } do R.on(g, h).rod("Sling", { 0, -0.6, 0 }, { s * 0.9, -1.35, 0 }, 0.03, ORANGE, "Fabric") end B(g, h, { 2.0, 0.05, 1.1 }, { 0, -1.38, 0 }, SHEET, { material = "Metal", collide = false, shadow = true })
	end
	-- roller gate at the end of the aisle
	U.gate(cf(0, 0, 28.84, 180), g, 5, 4.6, "Gate 1") for _, s in { -1, 1 } do Cyl(g, O, 0.18, 1.0, { s * 2.95, 0.5, 28.2 }, YELLOW, { shadow = true }) for k = 0, 1 do Cyl(g, O, 0.185, 0.14, { s * 2.95, 0.4 + k * 0.35, 28.2 }, INK, FLAT) end end sign(cf(0, 5.3, 28.8, 180), g, 4.2, 0.55, "Good desks only. Also Fridays.", BLUE, K.white, { depth = 0.04 })
	for _, s in { -1, 1 } do Cyl(g, O, 0.16, 0.16, { s * 2.95, 4.95, 28.78 }, s == 1 and ORANGE or YELLOW, NEON) end
	-- forklift
	do
		local Q = cf(4.7, 0, 26.7, -145) -- forks to local +Z
		local body = hex("#E8862B")
		B(g, Q, { 1.15, 0.55, 1.7 }, { 0, 0.55, -0.35 }, body, { shadow = true }) B(g, Q, { 1.1, 0.5, 0.55 }, { 0, 0.98, -0.95 }, hex("#3D4650"), { shadow = true }) B(g, Q, { 0.55, 0.1, 0.5 }, { 0, 0.9, -0.35 }, INK, FLAT) B(g, Q, { 0.55, 0.55, 0.1 }, { 0, 1.2, -0.62 }, INK, FLAT)
		for _, s in { -1, 1 } do for _, z in { 0.28, -0.92 } do local d = z > 0 and 0.62 or 0.5 Cyl(g, Q * cf(s * 0.52, d / 2, z, 0, 0, 90), d, 0.24, { 0, 0, 0 }, hex("#1B1D20"), { collide = false, shadow = false }) Cyl(g, Q * cf(s * 0.52, d / 2, z, 0, 0, 90), d * 0.5, 0.26, { 0, 0, 0 }, YELLOW, FLAT) end
			B(g, Q, { 0.06, 1.2, 0.06 }, { s * 0.5, 1.55, 0.34 }, INK, { collide = false, shadow = false, rx = -8 }) B(g, Q, { 0.06, 1.2, 0.06 }, { s * 0.5, 1.6, -0.95 }, INK, FLAT) B(g, Q, { 0.1, 2.3, 0.12 }, { s * 0.36, 1.25, 0.62 }, hex("#3D4650"), { material = "Metal", collide = false, shadow = true }) B(g, Q, { 0.13, 0.05, 1.1 }, { s * 0.26, 0.24, 1.26 }, C.steel, METAL) B(g, Q, { 0.13, 0.55, 0.05 }, { s * 0.26, 0.5, 0.72 }, C.steel, METAL) end
		for i = 0, 3 do B(g, Q, { 1.06, 0.04, 0.08 }, { 0, 2.2, -0.85 + i * 0.36 }, INK, FLAT) end for _, y in { 0.7, 2.3 } do B(g, Q, { 0.82, 0.08, 0.1 }, { 0, y, 0.62 }, hex("#3D4650"), METAL) end Cyl(g, Q * cf(0, 1.25, 0.2, 0, -55), 0.34, 0.03, { 0, 0, 0 }, INK, FLAT) Cyl(g, Q, 0.05, 0.5, { 0, 1.0, 0.28 }, INK, FLAT) Cyl(g, Q, 0.1, 0.12, { 0.35, 2.27, -0.9 }, ORANGE, NEON)
		sign(Q * cf(0.58, 0.6, -0.4, 90), g, 1.0, 0.24, "Staplerfahrer only", body, INK, { depth = 0.012 })
		crate(g, Q * cf(0, 0.27, 1.45), 1.1, 0.7, 0.95, "Kabelsalatingen")
	end
	-- pipes and cable trays along the walls, posters, a hall clock
	for _, w in { cf(-23.8, 0, 17, 90), cf(23.8, 0, 17, -90) } do for k, c in { YELLOW, hex("#4F7FA6"), STEEL } do Cyl(g, w * cf(0, 6.0 + k * 0.13, 0.12, 0, 0, 90), 0.09, 23.4, { 0, 0, 0 }, c, METAL) end for i = 0, 7 do B(g, w, { 0.06, 0.5, 0.16 }, { -11 + i * 3.1, 6.28, 0.08 }, DARKST, METAL) end end
	F.poster(cf(-2.3, 1.85, 5.1), g, { w = 1.0, h = 1.35, title = "Wobble is not a feature.", bg = BLUE, art = { { 0.18, 0.6, 0.64, 0.05, bg = K.white, corner = 0.4 }, { 0.26, 0.65, 0.05, 0.16, bg = K.white }, { 0.69, 0.65, 0.05, 0.12, bg = K.white } } }) F.poster(cf(2.6, 1.85, 5.1), g, { w = 1.0, h = 1.35, title = "10 mm key: seen today? No.", bg = ORANGE, art = { { 0.24, 0.66, 0.5, 0.05, bg = INK, corner = 0.5 }, { 0.16, 0.6, 0.14, 0.17, bg = INK, corner = 0.5 }, { 0.12, 0.65, 0.1, 0.07, bg = ORANGE }, { 0.7, 0.6, 0.14, 0.17, bg = INK, corner = 0.5 }, { 0.74, 0.65, 0.06, 0.07, bg = ORANGE, corner = 0.5 } } })
	R.clock(cf(0, 3.35, 5.08), g, 1.0) sign(cf(0, 2.62, 5.1), g, 2.6, 0.24, "Out: wash hands. In: shoes on.", INK, K.white, { depth = 0.04 })
	for i, x in { -21.6, -19.6 } do U.panelCart(cf(x, 0, 7.4, 84), g, 5 + i) end
	F.extinguisher(cf(-4.4, 0, 5.1), g) F.recycling(cf(-23.4, 0, 20.4, 90), g)
end

------------------------------------------------------------------ podium in the middle: the first own desk under a cloth
do
	local g = kit.group("FirstDesk", G.Hall)
	local Q = cf(0, 0, 17, 180)
	for k = 0, 1 do Cyl(g, Q, 5.0 - k * 0.5, 0.14, { 0, 0.07 + k * 0.14, 0 }, k == 0 and hex("#3D4650") or hex("#E8EAEB"), { shadow = true }) end Cyl(g, Q, 4.54, 0.04, { 0, 0.21, 0 }, WARM, NEON) for i = 0, 23 do if i % 2 == 0 then B(g, Q * cf(0, 0.075, 0, i * 15), { 0.64, 0.142, 0.02 }, { 0, 0, 2.49 }, YELLOW, FLAT) end end
	-- cloth over a curved desk: panels around the ring, folds, a hint of three screens
	local cloth, dark = hex("#B8123A"), hex("#8E0C2C")
	local P = Q * cf(0, 0.28, 0)
	for i = -4, 4 do
		local a = P * cf(0, 0, 1.1, -i * 19)
		B(g, a, { 0.62, 0.05, 0.95 }, { 0, 0.92, -1.45 }, cloth, { material = "Fabric", collide = false, shadow = true, rx = 3 }) B(g, a, { 0.68, 0.92, 0.05 }, { 0, 0.47, -1.93 }, i % 2 == 0 and cloth or dark, { material = "Fabric", shadow = true, rx = -4 }) B(g, a, { 0.36, 0.86, 0.05 }, { 0, 0.46, -0.98 }, i % 2 == 0 and dark or cloth, { material = "Fabric", collide = false, shadow = false })
		Cyl(g, a, 0.12, 0.92, { 0.3, 0.47, -1.94 }, i % 2 == 0 and dark or cloth, CLOTH) F.oval(g, a, { 0.7, 0.16, 0.3 }, { 0, 0.93, -1.86 }, cloth, { material = "Fabric" })
		if math.abs(i) <= 2 then B(g, a, { 0.62, 0.62, 0.1 }, { 0, 1.24, -1.6 }, i % 2 == 0 and cloth or dark, { material = "Fabric", collide = false, shadow = true, rx = -6 }) F.oval(g, a, { 0.66, 0.2, 0.2 }, { 0, 1.55, -1.62 }, cloth, { material = "Fabric" }) end
	end
	B(g, Q, { 3.6, 0.9, 1.6 }, { 0, 0.7, -0.1 }, K.white, { t = 1, shadow = false })
	-- plate in front, ropes
	local D = cf(0, 0, 14.4, 180) Cyl(g, D, 0.4, 0.04, { 0, 0.02, 0 }, INK, FLAT) Cyl(g, D, 0.06, 0.95, { 0, 0.48, 0 }, C.steel, METAL) sign(D * cf(0, 1.02, 0.04, 0, -28), g, 0.78, 0.44, "Your first own desk. Not yet.", INK, YELLOW, { depth = 0.03 })
	U.ropes(g, { { -2.9, 14.6 }, { -1.3, 14.15 } }, K.red) U.ropes(g, { { 1.3, 14.15 }, { 2.9, 14.6 } }, K.red)
	S.spot(0, 12.6, 0, 1.0, 17, 10, 3.4, { y = 5.9, ceiling = HH, angle = 38, big = 2, shadows = true })
end

------------------------------------------------------------------ Mechanik: sheets, press brake, drill, welding corner
do
	local g = G.Mechanik
	-- sheet metal store: sheets stand like books, heavy ones lie below
	do
		local Q = cf(-14.6, 0, 6.1)
		for _, x in { -2.9, 0, 2.9 } do B(g, Q, { 0.14, 3.2, 1.5 }, { x, 1.6, 0 }, BLUE, { shadow = true, material = "Metal" }) end for _, y in { 0.12, 0.95, 3.15 } do B(g, Q, { 5.8, 0.1, 1.5 }, { 0, y, 0 }, BLUE:Lerp(INK, 0.3), METAL) end
		for i = 0, 25 do local x = -2.68 + i * 0.205 if math.abs(x) > 0.12 then local h = 1.5 + (i * 7 % 5) * 0.1 B(g, Q, { 0.03 + (i % 3) * 0.012, h, 1.3 }, { x, 1.0 + h / 2, 0.02 + (i * 3 % 4) * 0.05 }, ({ SHEET, hex("#AEB6BD"), hex("#D8DDE1"), hex("#8E979F"), hex("#C98B4B") })[(i * 3) % 5 + 1], { material = "Metal", collide = false, shadow = i % 4 == 0, rz = (i * 5 % 3 - 1) * 1.6 }) end end
		for i = 0, 5 do B(g, Q, { 2.6, 0.085, 1.35 }, { i % 2 == 0 and -1.45 or 1.45, 0.22 + i // 2 * 0.09, 0.03 * (i % 3) }, i % 3 == 0 and SHEET or hex("#9DA6AE"), METAL) end
		for i, t in { "1 mm", "1.5 mm", "2 mm", "3 mm", "Too thin" } do sign(Q * cf(-2.35 + (i - 1) * 1.17, 0.95, 0.77), g, 0.6, 0.15, t, i == 5 and K.red or YELLOW, i == 5 and K.white or INK, { depth = 0.02 }) end B(g, Q, { 5.9, 3.2, 1.5 }, { 0, 1.6, 0 }, K.white, { t = 1, shadow = false })
		sign(Q * cf(0, 3.42, 0.6), g, 3.2, 0.4, "Blech. Not the talking kind.", INK, K.white, { depth = 0.05 }) for _, s in { -1, 1 } do B(g, Q, { 0.05, 0.3, 0.05 }, { s * 1.4, 3.28, 0.57 }, INK, FLAT) end
	end
	-- press brake, 3.4 m wide, front to the entrance
	do
		local Q = cf(-9.2, 0, 19.4, 180)
		local col = hex("#2F7F86")
		for _, s in { -1, 1 } do B(g, Q, { 0.36, 2.7, 1.5 }, { s * 1.72, 1.35, 0 }, col, { shadow = true }) B(g, Q, { 0.4, 0.3, 1.54 }, { s * 1.72, 0.15, 0 }, INK, FLAT) B(g, Q, { 0.02, 1.0, 0.6 }, { s * 1.91, 1.6, 0.1 }, K.white, FLAT) Cyl(g, Q, 0.26, 0.6, { s * 1.2, 2.45, 0.35 }, C.steel, METAL) end
		B(g, Q, { 3.1, 0.75, 0.5 }, { 0, 0.42, 0.25 }, col:Lerp(INK, 0.15), { shadow = true }) B(g, Q, { 3.1, 0.8, 0.4 }, { 0, 1.85, 0.25 }, col, { shadow = true, collide = false }) B(g, Q, { 3.4, 0.4, 1.2 }, { 0, 2.75, 0 }, col:Lerp(INK, 0.15), { shadow = true, collide = false }) B(g, Q, { 3.0, 1.9, 0.06 }, { 0, 1.2, -0.4 }, hex("#3D4650"), FLAT)
		B(g, Q, { 3.0, 0.2, 0.05 }, { 0, 1.36, 0.3 }, C.steel, METAL) B(g, Q, { 3.0, 0.16, 0.1 }, { 0, 0.87, 0.3 }, C.steel, METAL) B(g, Q, { 3.4, 0.015, 0.012 }, { 0, 1.2, 0.36 }, K.red, NEON) -- light barrier
		for _, s in { -1, 1 } do B(g, Q, { 1.1, 0.02, 0.62 }, { 0, 1.02, 0.3 + s * 0.27 }, SHEET, { collide = false, shadow = false, material = "Metal", rx = s * 22 }) end tiger(g, Q * cf(0, 1.5, 0.46), 3.0, 0.08, 18)
		sign(Q * cf(-0.7, 2.0, 0.46), g, 1.3, 0.28, "Bends. Does not break.", col, K.white, { depth = 0.015 }) for i = 0, 3 do B(g, Q, { 0.28, 0.05, 0.02 }, { 0.6 + i * 0.32, 2.05, 0.455 }, ({ YELLOW, K.white, YELLOW, K.red })[i + 1], FLAT) end
		-- control arm and foot switch
		B(g, Q, { 0.06, 0.06, 0.8 }, { 1.75, 2.3, 1.05 }, INK, METAL) B(g, Q, { 0.05, 0.6, 0.05 }, { 1.75, 2.0, 1.42 }, INK, METAL) local s = B(g, Q, { 0.5, 0.38, 0.08 }, { 1.75, 1.6, 1.42 }, INK, FLAT) F.draw(s, "Back", { { 0.04, 0.05, 0.92, 0.9, bg = hex("#0F2430") }, { 0.1, 0.12, 0.8, 0.25, text = "90.0 °", color = YELLOW }, { 0.15, 0.75, 0.4, 0.06, bg = SHEET }, { 0.51, 0.45, 0.04, 0.36, bg = SHEET }, { 0.62, 0.5, 0.3, 0.2, text = "exactly", color = K.white } }, true)
		B(g, Q, { 0.3, 0.12, 0.3 }, { -0.4, 0.06, 1.1 }, YELLOW, FLAT) B(g, Q, { 0.16, 0.05, 0.2 }, { -0.4, 0.13, 1.1 }, K.red, FLAT) towerLight(g, Q * cf(-1.72, 2.7, 0.5), 1)
		-- bent parts on a pallet beside it
		local P = cf(-6.1, 0, 19.9, 12) for k = 0, 4 do B(g, P, { 0.14, 0.12, 1.1 }, { -0.5 + k * 0.25, 0.08, 0 }, hex("#B98C59"), WOOD) end for k = 0, 5 do B(g, P, { 0.9, 0.02, 0.8 }, { 0, 0.17 + k * 0.05, 0 }, k % 2 == 0 and SHEET or hex("#AEB6BD"), METAL) for _, e in { -1, 1 } do B(g, P, { 0.02, 0.16, 0.8 }, { e * (0.45 + k * 0.012), 0.24 + k * 0.05, 0 }, SHEET, METAL) end end
	end
	-- drill and grinder at the wall, workbench
	U.workbench(cf(-10.4, 0, 28.5, 180), g, 2.8)
	for i, x in { -12.6, -8.3 } do
		local Q = cf(x, 0, 28.2, 180)
		B(g, Q, { 0.6, 0.12, 0.7 }, { 0, 0.06, 0 }, INK, FLAT) Cyl(g, Q, 0.14, 2.0, { 0, 1.0, -0.18 }, C.steel, METAL) B(g, Q, { 0.46, 0.06, 0.5 }, { 0, 0.95, 0.08 }, hex("#5B6771"), { material = "Metal", shadow = true }) B(g, Q, { 0.36, 0.5, 0.7 }, { 0, 1.85, 0.02 }, i == 1 and BLUE or hex("#2F7F86"), { shadow = true, collide = false }) Cyl(g, Q, 0.08, 0.24, { 0, 1.5, 0.22 }, INK, METAL) Cyl(g, Q, 0.022, 0.24, { 0, 1.28, 0.22 }, C.steel, METAL) for k = 0, 2 do B(g, Q * cf(0.22, 1.72, 0.1, 0, k * 120), { 0.02, 0.3, 0.02 }, { 0, 0.15, 0 }, C.steel, METAL) F.ball(g, Q * cf(0.22, 1.72, 0.1, 0, k * 120), 0.05, { 0, 0.3, 0 }, INK, FLAT) end B(g, Q, { 0.7, 2.0, 0.7 }, { 0, 1, 0 }, K.white, { t = 1, shadow = false })
	end
	sign(cf(-10.4, 3.05, 28.82, 180), g, 3, 0.34, "Drill first. Talk later.", INK, YELLOW, { depth = 0.04 })
	-- welding corner: orange curtains, table, sparks
	do
		local cur = hex("#C4481C")
		for _, q in { { -13.7, 21.4, -13.7, 28.6 }, { -22.4, 21.4, -17.6, 21.4 } } do
			local fr, len = Shell.frame(q[1], q[2], q[3], q[4]) Cyl(g, fr * cf(len / 2, 2.5, 0, 0, 0, 90), 0.05, len, { 0, 0, 0 }, C.steel, METAL)
			for i = 0, math.ceil(len / 2.4) do B(g, fr, { 0.06, 2.5, 0.06 }, { math.min(i * 2.4, len), 1.25, 0 }, C.steel, METAL) end
			local n = math.floor(len / 0.3) for i = 0, n - 1 do B(g, fr, { 0.33, 2.2, 0.015 }, { (i + 0.5) * len / n, 1.36, (i % 2) * 0.05 - 0.025 }, i % 3 == 0 and cur:Lerp(INK, 0.15) or cur, { t = 0.3, collide = false, shadow = false, name = "Curtain" }) end B(g, fr, { len, 2.2, 0.1 }, { len / 2, 1.3, 0 }, K.white, { t = 1, shadow = false })
		end
		local Q = cf(-18.2, 0, 25.3)
		B(g, Q, { 2.4, 0.08, 1.2 }, { 0, 0.86, 0 }, hex("#5B6771"), { material = "Metal", shadow = true }) for _, x in { -1.1, 1.1 } do for _, z in { -0.5, 0.5 } do B(g, Q, { 0.1, 0.84, 0.1 }, { x, 0.42, z }, INK, FLAT) end end for i = 0, 6 do B(g, Q, { 0.03, 0.084, 1.1 }, { -0.95 + i * 0.32, 0.86, 0 }, hex("#3D4650"), FLAT) end
		-- the frame that is being welded
		for _, s in { -1, 1 } do B(g, Q, { 0.07, 0.9, 0.07 }, { s * 0.55, 1.35, 0 }, SHEET, METAL) B(g, Q, { 0.07, 0.07, 0.8 }, { s * 0.55, 0.94, 0 }, SHEET, METAL) end B(g, Q, { 1.17, 0.07, 0.07 }, { 0, 1.8, 0 }, SHEET, METAL)
		-- welder: a robot arm called Fritz
		local p = R.on(g, Q * cf(1.75, 0, 0.1)) Cyl(g, Q, 0.62, 0.4, { 1.75, 0.2, 0.1 }, INK, { shadow = true }) p.ball("Joint", 0.42, { 0, 0.6, 0 }, ORANGE, nil, { shadow = true }) p.rod("Arm", { 0, 0.6, 0 }, { 0.25, 1.75, 0 }, 0.24, ORANGE, nil, { shadow = true }) p.ball("Joint", 0.34, { 0.25, 1.75, 0 }, INK) p.rod("Arm", { 0.25, 1.75, 0 }, { -0.75, 2.2, 0 }, 0.18, ORANGE) p.ball("Joint", 0.24, { -0.75, 2.2, 0 }, INK) p.rod("Torch", { -0.75, 2.2, 0 }, { -1.14, 1.9, -0.06 }, 0.07, C.steel, "Metal") sign(Q * cf(1.75, 0.22, 0.42), g, 0.36, 0.16, "Fritz", K.white, INK, { depth = 0.02 })
		local s = F.ball(g, Q, 0.1, { 0.57, 1.86, 0.02 }, hex("#EAF6FF"), NEON) s.Name = "Spark" kit.light(s, { range = 26, brightness = 3, color = hex("#BFE2FF") })
		local rnd = R.random(8) for i = 0, 27 do local a, d = rnd(0, 6.28), rnd(0.1, 0.75) B(g, Q * cf(0.57, 1.86, 0.02, math.deg(a), 0, rnd(-60, 40)), { d, 0.012, 0.012 }, { d / 2, 0, 0 }, i % 3 == 0 and hex("#FFF1B8") or hex("#FFB13B"), { material = "Neon", collide = false, shadow = false, name = "Spark" }) end
		-- gas bottles, mask on a hook, sign
		for i = 0, 2 do Cyl(g, Q, 0.24, 1.45, { -3.9 + i * 0.3, 0.75, 2.9 }, ({ hex("#7A8A5A"), hex("#4F7FA6"), hex("#8C939B") })[i + 1], { shadow = true, collide = true }) F.ball(g, Q, 0.23, { -3.9 + i * 0.3, 1.47, 2.9 }, K.white, FLAT) Cyl(g, Q, 0.07, 0.14, { -3.9 + i * 0.3, 1.62, 2.9 }, hex("#C99A3C"), METAL) end B(g, Q, { 1.1, 0.06, 0.32 }, { -3.6, 0.95, 2.9 }, INK, FLAT)
		U.toolTrolley(cf(-21.8, 0, 23.6, 90), g) sign(cf(-23.82, 2.6, 25, 90), g, 2.8, 0.7, "Do not look at the light. It looks back.", K.red, K.white, { depth = 0.04 })
		for i, x in { -15.2, -14.6 } do local M = cf(x, 1.7, 28.88, 180) B(g, M, { 0.3, 0.4, 0.2 }, { 0, 0, 0.12 }, INK, FLAT) B(g, M, { 0.2, 0.09, 0.02 }, { 0, 0.05, 0.225 }, hex("#3E8F5F"), FLAT) end F.jacket(cf(-16.1, 1.9, 28.84, 180), g, hex("#7A5A3C"))
	end
	-- coils of steel on their stands, a pallet truck, a measuring table: what waits near the entrance
	for i, q in { { -9.4, 9.4 }, { -7.2, 9.9 } } do
		local Q = cf(q[1], 0, q[2], 65 + i * 12)
		for _, s in { -1, 1 } do B(g, Q, { 0.12, 0.3, 1.5 }, { s * 0.3, 0.15, 0 }, BLUE, FLAT) for _, d in { -0.45, 0.45 } do B(g, Q, { 0.12, 0.3, 0.3 }, { s * 0.3, 0.36, d }, YELLOW, { collide = false, shadow = false, rx = d > 0 and -30 or 30 }) end end
		local D = Q * cf(0, 0.92, 0, 0, 0, 90) for k, d in { 1.4, 1.28, 1.14, 1.0 } do Cyl(g, D, d, 0.82 + k * 0.012, { 0, 0, 0 }, k % 2 == 0 and SHEET or hex("#98A2AB"), { material = "Metal", collide = k == 1, shadow = k == 1 }) end Cyl(g, D, 0.5, 0.9, { 0, 0, 0 }, INK, FLAT) B(g, Q, { 0.84, 0.14, 1.42 }, { 0, 0.92, 0 }, K.white, { t = 1, collide = false }) Cyl(g, D, 1.41, 0.05, { 0, 0.2, 0 }, ORANGE, FLAT) sign(Q * cf(0.43, 1.42, 0, 90), g, 0.36, 0.18, i == 1 and "4.2 t" or "Do not roll", K.white, INK, { depth = 0.02 })
	end
	do
		local Q = cf(-5.9, 0, 12.6, 78) for _, s in { -1, 1 } do B(g, Q, { 0.17, 0.07, 1.2 }, { s * 0.2, 0.1, 0.5 }, K.red, FLAT) end B(g, Q, { 0.56, 0.4, 0.3 }, { 0, 0.3, -0.2 }, K.red, { shadow = true, collide = false }) R.on(g, Q).rod("Handle", { 0, 0.4, -0.3 }, { 0, 1.2, -0.75 }, 0.045, INK, "Metal") B(g, Q, { 0.36, 0.05, 0.05 }, { 0, 1.2, -0.75 }, INK, FLAT) for _, s in { -0.12, 0.12 } do Cyl(g, Q * cf(s, 0.09, -0.3, 0, 0, 90), 0.18, 0.08, { 0, 0, 0 }, INK, FLAT) end
		for k = 0, 2 do B(g, Q, { 0.8, 0.1, 0.12 }, { 0, 0.18, 0.15 + k * 0.42 }, hex("#B98C59"), WOOD) end F.carton(Q * cf(0, 0.23, 0.55, 5), g, { 0.72, 0.5, 0.8 }, { text = "Panels" }) F.carton(Q * cf(0.03, 0.73, 0.5, -8), g, { 0.5, 0.3, 0.5 }, { color = YELLOW, text = "Edges" })
		local T = cf(-14.6, 0, 11.6, 4) B(g, T, { 3.0, 0.22, 1.6 }, { 0, 0.82, 0 }, hex("#3A4148"), { material = "Granite", shadow = true }) for _, x in { -1.2, 1.2 } do B(g, T, { 0.3, 0.72, 1.2 }, { x, 0.36, 0 }, hex("#D9DEE2"), { shadow = true }) end B(g, T, { 1.5, 0.02, 0.9 }, { -0.5, 0.94, 0 }, SHEET, METAL) for i, q in { { -0.8, 0.2 }, { -0.1, -0.2 } } do Cyl(g, T, 0.24, 0.024, { q[1], 0.942, q[2] }, hex("#3A4148"), FLAT) end B(g, T, { 0.9, 0.015, 0.05 }, { 0.6, 0.94, 0.5 }, YELLOW, FLAT) B(g, T, { 0.08, 0.5, 0.12 }, { 1.1, 1.18, -0.3 }, C.steel, METAL) B(g, T, { 0.24, 0.12, 0.08 }, { 1.0, 1.3, -0.22 }, INK, FLAT) sign(T * cf(0, 0.55, 0.62), g, 2.0, 0.2, "Measure here. Argue there.", YELLOW, INK, { depth = 0.03 }) B(g, T, { 2.4, 0.1, 0.04 }, { 0, 0.6, 0.58 }, INK, FLAT)
	end
	-- the jar
	do
		local Q = cf(-4.35, 0, 23.4, 90)
		B(g, Q, { 0.7, 0.95, 0.7 }, { 0, 0.475, 0 }, INK, { shadow = true }) B(g, Q, { 0.8, 0.05, 0.8 }, { 0, 0.97, 0 }, C.oak, WOOD)
		Cyl(g, Q, 0.5, 0.75, { 0, 1.38, 0 }, K.glass, { material = "Glass", t = 0.72, collide = false, shadow = false }) Cyl(g, Q, 0.54, 0.08, { 0, 1.78, 0 }, YELLOW, METAL) Cyl(g, Q, 0.44, 0.5, { 0, 1.25, 0 }, hex("#8C939B"), METAL)
		local rnd = R.random(3) for i = 0, 44 do local a, y = i * 2.4, 1.03 + (i % 15) * 0.036 B(g, Q * cf(math.cos(a) * 0.21, y, math.sin(a) * 0.21, rnd(0, 180), rnd(-50, 50), rnd(-60, 60)), { 0.09, 0.02, 0.02 }, { 0, 0, 0 }, ({ C.steel, hex("#C99A3C"), hex("#6B7883") })[i % 3 + 1], METAL) end
		sign(Q * cf(0, 0.6, 0.36), g, 0.62, 0.34, "Screws that were left over", YELLOW, INK, { depth = 0.02 }) S.spot(-3.6, 23.2, -4.35, 1.4, 23.4, nil, nil, { y = 5.9, ceiling = HH })
	end
end

------------------------------------------------------------------ station Panel Cutter: inside the laser machine
do
	local g = kit.group("PanelCutterSet", G.Mechanik)
	local Q = cf(-23.85, 0, 14.6, 90) -- on the wall, local X = -z
	local white, glass = hex("#E9ECEE"), hex("#F08A2C")
	B(g, Q, { 8.6, 4.2, 0.03 }, { 0, 2.1, 0.015 }, hex("#22303A"), FLAT) for i = 0, 5 do B(g, Q, { 6.9, 0.012, 0.035 }, { 0, 0.6 + i * 0.58, 0.02 }, hex("#30424F"), FLAT) end for i = 0, 9 do B(g, Q, { 0.012, 3.4, 0.035 }, { -3.15 + i * 0.7, 2.05, 0.02 }, hex("#30424F"), FLAT) end
	for _, s in { -1, 1 } do B(g, Q, { 0.05, 3.5, 0.05 }, { s * 3.5, 2.05, 0.04 }, hex("#9FD8FF"), NEON) end
	-- machine body around the opening: side housings, protective glass, top beam
	for _, s in { -1, 1 } do
		B(g, Q, { 0.75, 4.1, 1.5 }, { s * 4.12, 2.05, 0.75 }, white, { shadow = true }) B(g, Q, { 0.77, 0.5, 1.52 }, { s * 4.12, 0.25, 0.75 }, BLUE, FLAT) B(g, Q, { 0.05, 2.3, 0.9 }, { s * 3.73, 2.2, 0.85 }, glass, { material = "Glass", t = 0.35, collide = false, shadow = false }) for k = 0, 5 do B(g, Q, { 0.5, 0.03, 0.02 }, { s * 4.12, 0.75 + k * 0.08, 1.51 }, hex("#8E979F"), FLAT) end
		B(g, Q, { 0.55, 1.5, 0.02 }, { s * 4.12, 2.5, 1.51 }, glass, { material = "Glass", t = 0.15, collide = false, shadow = false }) B(g, Q, { 0.6, 0.06, 0.03 }, { s * 4.12, 1.72, 1.51 }, INK, FLAT) towerLight(g, Q * cf(s * 4.12, 4.1, 1.1), s == 1 and 2 or 1)
	end
	sign(Q * cf(-4.12, 3.62, 1.515), g, 0.7, 0.3, "LASER", YELLOW, INK, { depth = 0.02 }) sign(Q * cf(4.12, 3.62, 1.515), g, 0.7, 0.3, "No eggs", YELLOW, INK, { depth = 0.02 }) B(g, Q, { 7.5, 0.3, 0.3 }, { 0, 4.15, 0.2 }, white, FLAT) B(g, Q, { 7.5, 0.05, 0.04 }, { 0, 4.05, 0.36 }, K.red, FLAT)
	-- console, cut sheets, floor marks
	do local P = Q * cf(4.75, 0, 2.6, -40) B(g, P, { 0.5, 1.0, 0.4 }, { 0, 0.5, 0 }, white, { shadow = true }) B(g, P, { 0.62, 0.05, 0.42 }, { 0, 1.02, 0.03 }, INK, { collide = false, shadow = false, rx = 12 }) B(g, P, { 0.08, 0.5, 0.04 }, { 0, 1.2, -0.08 }, INK, FLAT) U.screen(P * cf(0, 1.4, 0.0, 0, -8), g, 0.62, 0.42, { { 0, 0, 1, 1, bg = hex("#0F2430") }, { 0.06, 0.08, 0.88, 0.2, text = "Panel 7 of 7000", color = K.white }, { 0.2, 0.38, 0.6, 0.45, bg = hex("#2C5C93"), corner = 0.1 }, { 0.38, 0.5, 0.24, 0.2, bg = hex("#0F2430"), corner = 0.5 } }) for k = 0, 2 do Cyl(g, P, 0.06, 0.03, { -0.18 + k * 0.18, 1.06, 0.08 }, ({ hex("#3BE07A"), YELLOW, K.red })[k + 1], NEON) end end
	tiger(g, Q * cf(0, 0.012, 1.95, 0, -90), 7.4, 0.16, 40)
	do local P = cf(-20.6, 0, 9.3, 14) for k = 0, 4 do B(g, P, { 0.12, 0.1, 1.0 }, { -0.7 + k * 0.35, 0.05, 0 }, hex("#B98C59"), WOOD) end for k = 0, 6 do B(g, P, { 1.5, 0.03, 0.95 }, { math.sin(k) * 0.03, 0.12 + k * 0.034, 0 }, k % 2 == 0 and SHEET or hex("#A7B0B8"), METAL) end end
	S.spot(-19.6, 12.6, -23.6, 2.0, 13.6, 9, 2.0, { y = 5.6, ceiling = HH, angle = 70 }) S.spot(-19.6, 16.6, -23.6, 2.0, 15.6, 9, 2.0, { y = 5.6, ceiling = HH, angle = 70 })
end

------------------------------------------------------------------ station Lift Test: test bench with height scale
do
	local g = kit.group("LiftTestSet", G.Fertigung)
	local Q = cf(10, 0, 5.08)
	B(g, Q, { 8.8, 4.2, 0.02 }, { 0, 2.1, 0.01 }, hex("#5F7383"), FLAT) B(g, Q, { 6.6, 3.7, 0.02 }, { 0, 2.0, 0.018 }, hex("#73889A"), FLAT)
	for i = 0, 12 do local y = 0.4 + i * 0.27 B(g, Q, { 6.6, i % 4 == 0 and 0.022 or 0.01, 0.02 }, { 0, y, 0.022 }, i % 4 == 0 and hex("#DCE4EA") or hex("#93A6B5"), FLAT) end
	for _, s in { -1, 1 } do
		-- striped portal, scale board with numbers, buffer on top
		B(g, Q, { 0.34, 4.0, 0.4 }, { s * 4.18, 2.0, 0.6 }, YELLOW, { shadow = true }) for k = 0, 9 do B(g, Q, { 0.345, 0.2, 0.405 }, { s * 4.18, 0.2 + k * 0.4, 0.6 }, INK, FLAT) end B(g, Q, { 0.6, 0.06, 0.8 }, { s * 4.18, 0.03, 0.6 }, INK, FLAT)
		local b = B(g, Q, { 0.36, 3.5, 0.03 }, { s * 3.8, 2.05, 0.5 }, K.white, FLAT) local art = { { 0, 0, 1, 1, bg = K.white } } for k = 0, 34 do local big = k % 5 == 0 table.insert(art, { s == 1 and 0 or (big and 0.5 or 0.72), 0.012 + k * 0.0286, big and 0.5 or 0.28, big and 0.006 or 0.0035, bg = big and K.red or INK }) end F.draw(b, "Back", art)
		local L = Q * cf(s * 4.18, 4.0, 0.6) Cyl(g, L, 0.26, 0.05, { 0, 0.025, 0 }, INK, FLAT) Cyl(g, L, 0.2, 0.22, { 0, 0.16, 0 }, s == 1 and hex("#FF8A1E") or K.red, NEON) Cyl(g, L, 0.24, 0.03, { 0, 0.28, 0 }, INK, FLAT)
	end
	-- floor plate with stripes, cabinet, dented coffee cups
	B(g, Q, { 7.2, 0.012, 1.5 }, { 0, 0.007, 1.3 }, hex("#5B6771"), METAL) tiger(g, Q * cf(0, 0.012, 2.12, 0, -90), 7.4, 0.16, 40) tiger(g, Q * cf(0, 0.012, 0.5, 0, -90), 7.4, 0.12, 40)
	do local P = Q * cf(5.05, 0, 0.45) B(g, P, { 0.9, 1.9, 0.6 }, { 0, 0.95, 0 }, hex("#D9DEE2"), { shadow = true }) B(g, P, { 0.8, 1.0, 0.02 }, { 0, 0.6, 0.305 }, hex("#C4CAD0"), FLAT) U.screen(P * cf(0, 1.5, 0.32), g, 0.66, 0.4, { { 0, 0, 1, 1, bg = hex("#10201A") }, { 0.06, 0.1, 0.88, 0.3, text = "Lift 40 000", color = hex("#5CF29B") }, { 0.06, 0.5, 0.88, 0.3, text = "Cups lost: 3", color = YELLOW } }) for k = 0, 2 do Cyl(g, P * cf(-0.2 + k * 0.2, 1.18, 0.31, 0, 90), 0.09, 0.05, { 0, 0, 0 }, ({ hex("#3BE07A"), YELLOW, K.red })[k + 1], FLAT) end sign(P * cf(0, 2.02, 0.1), g, 0.9, 0.2, "Up. Down. Up.", INK, K.white, { depth = 0.05 }) end
	do local P = Q * cf(-4.95, 0, 0.4) for _, y in { 0.5, 1.0, 1.5 } do B(g, P, { 0.8, 0.04, 0.4 }, { 0, y, 0 }, C.oak, WOOD) for k = 0, 2 do F.mug(P * cf(-0.25 + k * 0.25, y + 0.02, 0, k * 50), g, ({ K.red, K.white, YELLOW })[(k + math.floor(y * 2)) % 3 + 1]) end end for _, s in { -1, 1 } do B(g, P, { 0.04, 1.6, 0.4 }, { s * 0.4, 0.8, 0 }, INK, FLAT) end sign(P * cf(0, 1.78, 0), g, 0.86, 0.24, "Test cups. Full.", YELLOW, INK, { depth = 0.04 }) B(g, P, { 0.05, 0.2, 0.05 }, { 0, 1.6, 0 }, INK, FLAT) end
	S.spot(8, 9.4, 9, 2.0, 5.2, 9, 2.0, { y = 5.6, ceiling = HH, angle = 75 }) S.spot(12, 9.4, 11, 2.0, 5.2, 9, 2.0, { y = 5.6, ceiling = HH, angle = 75 })
end

------------------------------------------------------------------ station Frame Fit: assembly bay with the profile rack
do
	local g = kit.group("FrameFitSet", G.Fertigung)
	local Q = cf(23.85, 0, 13, -90) -- on the wall, local X = +z
	B(g, Q, { 9, 4.3, 0.02 }, { 0, 2.15, 0.01 }, hex("#3E5568"), FLAT) B(g, Q, { 9, 0.7, 0.025 }, { 0, 0.35, 0.01 }, hex("#2F4254"), FLAT)
	-- cantilever rack: long profiles on arms, flat to the wall
	for i = 0, 4 do B(g, Q, { 0.08, 3.6, 0.03 }, { -3.2 + i * 1.6, 2.1, 0.025 }, hex("#24323F"), FLAT) end for i = 0, 7 do for k = 0, 1 do B(g, Q, { 6.8 - (i * 3 % 4) * 0.35, 0.055, 0.03 }, { ((i * 5) % 3 - 1) * 0.15, 0.62 + i * 0.44 + k * 0.075, 0.035 }, ({ hex("#6E8496"), hex("#5E7486") })[k + 1], METAL) end end
	for _, s in { -1, 1 } do
		-- upright bundles of profiles in a cradle, screw boxes, yellow posts
		local P = Q * cf(s * 4.15, 0, 0.75)
		B(g, P, { 0.85, 0.12, 0.9 }, { 0, 0.06, 0 }, INK, { shadow = true }) for _, y in { 0.9, 2.2 } do for _, z in { -0.42, 0.42 } do B(g, P, { 0.85, 0.08, 0.05 }, { 0, y, z }, YELLOW, METAL) end for _, x in { -0.4, 0.4 } do B(g, P, { 0.05, 0.08, 0.86 }, { x, y, 0 }, YELLOW, METAL) end end for _, x in { -0.4, 0.4 } do for _, z in { -0.42, 0.42 } do B(g, P, { 0.05, 2.3, 0.05 }, { x, 1.15, z }, YELLOW, METAL) end end
		for i = 0, 14 do local x, z = -0.28 + (i % 5) * 0.14, -0.26 + i // 5 * 0.24 local h = 2.7 + (i * 7 % 5) * 0.22 B(g, P, { 0.08, h, 0.08 }, { x, 0.12 + h / 2, z }, ({ SHEET, hex("#D8DDE1"), hex("#9DA6AE"), BLUE:Lerp(K.white, 0.25) })[(i * 3 + 1) % 4 + 1], { material = "Metal", collide = false, shadow = i % 5 == 0, rz = (i % 3 - 1) * 0.5 }) end B(g, P, { 0.85, 2.3, 0.86 }, { 0, 1.15, 0 }, K.white, { t = 1, shadow = false })
	end
	tiger(g, Q * cf(0, 0.012, 2.1, 0, -90), 7.4, 0.16, 40)
	-- drawing board with the coffee stain, bolt trolley
	do local P = Q * cf(5.35, 0, 1.4, -35) Cyl(g, P, 0.06, 1.2, { 0, 0.6, 0 }, INK, METAL) Cyl(g, P, 0.5, 0.04, { 0, 0.02, 0 }, INK, FLAT) local b = B(g, P, { 1.1, 0.8, 0.03 }, { 0, 1.45, 0.06 }, K.white, { collide = false, shadow = true, rx = -14 }) F.draw(b, "Back", { { 0, 0, 1, 1, bg = hex("#F3F7FA") }, { 0.03, 0.04, 0.94, 0.92, bg = hex("#E7EFF5") }, { 0.12, 0.3, 0.5, 0.03, bg = BLUE }, { 0.12, 0.3, 0.02, 0.4, bg = BLUE }, { 0.6, 0.3, 0.02, 0.4, bg = BLUE }, { 0.12, 0.68, 0.5, 0.03, bg = BLUE }, { 0.36, 0.33, 0.015, 0.36, bg = BLUE }, { 0.18, 0.12, 0.4, 0.1, text = "1600 mm", color = BLUE }, { 0.66, 0.4, 0.22, 0.3, bg = hex("#B98A5A"), corner = 0.5 }, { 0.69, 0.44, 0.16, 0.22, bg = hex("#E7EFF5"), corner = 0.5 }, { 0.6, 0.82, 0.36, 0.09, text = "Rev. C (coffee)", color = INK } }) end
	S.spot(20.5, 11, 23.6, 2.0, 12, 9, 2.0, { y = 5.6, ceiling = HH, angle = 75 }) S.spot(19.4, 15, 23.6, 2.0, 14, 9, 2.0, { y = 5.6, ceiling = HH, angle = 75 })
end

------------------------------------------------------------------ Fertigung: the line, a desk grows from left to right
do
	local g = G.Fertigung
	local z = 22.4
	-- floor rails and stage numbers
	for _, d in { -0.5, 0.5 } do B(g, O, { 17.6, 0.03, 0.08 }, { 13.6, 0.016, z + d }, hex("#5B6771"), METAL) end
	local stops = { { 7.0, "1", "Frame" }, { 11.4, "2", "Top" }, { 15.8, "3", "Cables, many" }, { 20.2, "4", "Looks finished" } }
	for i, q in stops do
		sign(cf(q[1], 0.008, 19.75, 180, -90), g, 0.9, 0.8, q[2], hex("#B4B8BA"), YELLOW, { depth = 0.012, t = 1 })
		-- tool gantry with balancers
		if i <= 3 then B(g, O, { 0.1, 2.9, 0.1 }, { q[1] + 2.2, 1.45, 23.9 }, YELLOW, { material = "Metal", shadow = true }) end
		sign(cf(q[1], 3.05, 23.8, 180), g, 2.0, 0.34, q[2] .. "  " .. q[3], BLUE, K.white, { depth = 0.05 })
		for _, s in { -0.8, 0.8 } do Cyl(g, cf(q[1] + s, 2.72, 23.2, 0, 90), 0.2, 0.08, { 0, 0, 0 }, YELLOW, FLAT) B(g, O, { 0.05, 0.05, 0.9 }, { q[1] + s, 2.86, 23.5 }, INK, METAL) Cyl(g, O, 0.014, 0.6, { q[1] + s, 2.35, 23.2 }, INK, FLAT) Cyl(g, O, 0.07, 0.26, { q[1] + s, 1.95, 23.2 }, s < 0 and K.red or ORANGE, FLAT) Cyl(g, O, 0.02, 0.12, { q[1] + s, 1.77, 23.2 }, C.steel, METAL) end
	end
	B(g, O, { 17.8, 0.1, 0.1 }, { 13.6, 2.88, 23.9 }, YELLOW, { material = "Metal", collide = false, shadow = true }) B(g, O, { 0.1, 2.9, 0.1 }, { 4.75, 1.45, 23.9 }, YELLOW, METAL) S.lamp(9.2, 23.3, 7.6, 0, nil, nil, DAY, { h = 3.0, y = 2.8, w = 0.12 }) S.lamp(18, 23.3, 7.6, 0, nil, nil, DAY, { h = 3.0, y = 2.8, w = 0.12 })
	-- simple frame of a curved desk: feet, two columns, beam pieces around the ring; top = curved plates
	local function frame(x, top)
		local Q = cf(x, 0, z + 0.4, 180)
		for i = -2, 2 do
			local a = Q * cf(0, 0, 1.395, -i * 24)
			B(g, a, { 0.66, 0.09, 0.09 }, { 0, 0.66, -1.62 }, hex("#59636E"), METAL) B(g, a, { 0.7, 0.06, 0.06 }, { 0, 0.18, -1.62 }, hex("#59636E"), METAL)
			if i ~= 0 then B(g, a, { 0.1, 0.62, 0.14 }, { 0, 0.33, -1.62 }, C.steel, { material = "Metal", shadow = true }) B(g, a, { 0.12, 0.05, 0.9 }, { 0, 0.03, -1.45 }, hex("#3D4650"), METAL) B(g, a, { 0.05, 0.05, 0.7 }, { 0, 0.68, -1.45 }, hex("#59636E"), METAL) end
			if top then B(g, a, { 0.78, 0.035, 0.92 }, { 0, 0.725, -1.5 }, i % 2 == 0 and hex("#E6E8EA") or hex("#DDE0E3"), { collide = false, shadow = true }) B(g, a, { 0.8, 0.045, 0.03 }, { 0, 0.725, -1.97 }, INK, FLAT) end
		end
		B(g, Q, { 3.0, 0.7, 1.0 }, { 0, 0.35, -0.2 }, K.white, { t = 1, shadow = false })
	end
	frame(7.0, false) frame(11.4, true)
	-- screws and a cable drum wait on the half finished ones
	for i = 0, 3 do B(g, cf(11.0 + i * 0.26, 0.77, 22.95, i * 8), { 0.2, 0.08, 0.14 }, { 0, 0, 0 }, ({ K.red, YELLOW, BLUE, YELLOW })[i + 1], FLAT) end
	edesk.build(cf(15.8, 0, z + 0.4, 180), g, { name = "LineDesk", screens = false, status = "red" }) edesk.build(cf(20.2, 0, z + 0.4, 180), g, { name = "DoneDesk", status = "green", height = 0.9 })
	U.drum(cf(13.6, 0, 20.4, 30), g, 0.7, ORANGE) U.toolTrolley(cf(5.3, 0, 20.4, 200), g)
	-- a cart with table tops between line and entrance
	U.panelCart(cf(6.2, 0, 16.4, 80), g, 7)
	-- high rack with pallets in the corner
	do
		local Q = cf(19.2, 0, 5.9)
		for _, x in { -3.4, 0, 3.4 } do for _, d in { -0.5, 0.5 } do B(g, Q, { 0.1, 4.4, 0.1 }, { x, 2.2, d }, BLUE, { material = "Metal", shadow = true }) end end for _, y in { 1.5, 2.95 } do for _, d in { -0.5, 0.5 } do B(g, Q, { 6.8, 0.12, 0.06 }, { 0, y, d }, ORANGE, METAL) end B(g, Q, { 6.7, 0.03, 1.0 }, { 0, y + 0.06, 0 }, C.steel, METAL) end
		for i, q in { { -2.55, 0, 1.4, 0.8, "Feet, left" }, { -0.9, 0, 1.3, 0.95, "Feet, also left" }, { 1.0, 0, 1.4, 0.7, "Motors" }, { 2.55, 0, 1.3, 0.9, "Handles" }, { -2.5, 1.58, 1.4, 0.8, "Musterstadt II" }, { -0.95, 1.58, 1.2, 0.6, "Lamps" }, { 1.7, 1.58, 2.2, 0.75, "Very long thing" }, { -1.7, 3.03, 2.0, 0.6, "Cloth, red" }, { 1.2, 3.03, 1.3, 0.8, "Do not lift" } } do crate(g, Q * cf(q[1], q[2], 0), q[3], q[4], 0.85, q[5]) end B(g, Q, { 6.9, 2.4, 1.1 }, { 0, 1.2, 0 }, K.white, { t = 1, shadow = false })
	end
end

------------------------------------------------------------------ packing, the desks of the planners
do
	local g = G.Packing
	crate(g, cf(21.2, 0, 27.4, -6), 2.4, 1.5, 1.6, "Musterstadt") crate(g, cf(18.4, 0, 27.6, 4), 1.8, 1.1, 1.3, "Kabelsalatingen") crate(g, cf(18.5, 1.2, 27.65, -5), 1.4, 0.7, 1.0, "Kaffeebach") crate(g, cf(16.4, 0, 27.8, 2), 1.2, 0.9, 1.0, "Hinterfunk") crate(g, cf(22.2, 1.6, 27.5, 10), 1.0, 0.6, 0.9, "Fragile-ish")
	do -- packing table with bubble wrap and tape
		local Q = cf(14.4, 0, 26.2, 90) B(g, Q, { 2.2, 0.06, 0.9 }, { 0, 0.9, 0 }, C.oak, { material = "Wood", shadow = true }) for _, x in { -1, 1 } do for _, d in { -0.38, 0.38 } do B(g, Q, { 0.07, 0.88, 0.07 }, { x, 0.44, d }, INK, FLAT) end B(g, Q, { 0.05, 0.6, 0.05 }, { x, 1.2, -0.36 }, INK, METAL) end Cyl(g, Q * cf(0, 1.45, -0.36, 0, 0, 90), 0.5, 1.9, { 0, 0, 0 }, hex("#DDEBF2"), { collide = false, shadow = true, t = 0.12 }) B(g, Q, { 1.5, 0.02, 0.6 }, { -0.1, 0.94, 0.1 }, hex("#DDEBF2"), FLAT) for k = 0, 2 do Cyl(g, Q, 0.13, 0.05, { 0.75, 0.955 + k * 0.05, 0.15 }, hex("#C98B4B"), FLAT) end F.carton(Q * cf(-0.4, 0.95, 0.12, 12), g, { 0.5, 0.3, 0.35 }, { text = "1 desk key" }) B(g, Q, { 2.2, 0.9, 0.9 }, { 0, 0.45, 0 }, K.white, { t = 1, shadow = false })
		sign(cf(18.6, 2.9, 28.82, 180), g, 4.4, 0.42, "Packing. Pop only your own bubbles.", INK, YELLOW, { depth = 0.04 })
	end
	for i = 0, 1 do F.officeDesk(cf(8.4 + i * 2.3, 0, 27.95, 180), g, { w = 1.7, monitors = 2, style = i + 2, accent = BLUE, mug = i == 0 and YELLOW or K.red, chair = hex("#59636E"), drawers = false }) end sign(cf(9.5, 2.5, 28.82, 180), g, 3.6, 0.36, "Planning: done yesterday, needed today", BLUE, K.white, { depth = 0.04 })
	F.poster(cf(12.7, 1.85, 28.83, 180), g, { w = 0.95, h = 1.3, title = "Hands are tools too. Keep both.", bg = K.red, art = { { 0.26, 0.58, 0.18, 0.2, bg = K.white, corner = 0.3 }, { 0.56, 0.58, 0.18, 0.2, bg = K.white, corner = 0.3 } } })
	F.plant(cf(6.9, 0, 28.2), g, { kind = "ficus", h = 1.9 })
end

------------------------------------------------------------------ outside, seen only as sky and a line of hills in the high windows
do
	local g = kit.group("Outlook", root)
	for i = 0, 3 do F.oval(g, O, { 70, 30 + i % 2 * 9, 30 }, { -66 + i * 44, 0, 90 + i % 2 * 14 }, i % 2 == 0 and hex("#86AE6C") or hex("#6F9C64"), { material = "Grass" }) end
end

S.save("assets/maps/EF2Ground.rbxm", 22000)
