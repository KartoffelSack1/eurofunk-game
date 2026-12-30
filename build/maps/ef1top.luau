-- EF1, top floor. Run in the project folder: lune run build/maps/ef1top.luau
-- Meters, origin = lift door, +X right, +Z into the floor (towards the window front and the sun), floor top y = 0.
-- S.save moves everything to x = 24000 studs. Plan:
--   z -8 .. 3.4   Lehrwerkstätte with exam room (x -26 .. -15), project room (-15 .. -5), lift lobby (-5 .. 5, from z 0),
--                 board room with the stage of The Big Pitch (5 .. 15.5), planetarium with World Routes (15.5 .. 26)
--   z  3.4 .. 6   corridor from x -26 to 26, a window at both ends
--   z  6 .. 22    Biastra (-26 .. -9, z to 16) with its balcony (z 16 .. 22) | management: closed offices, office manager,
--                 Sign It, the big door (-9 .. 9) | the big office (9 .. 26)
-- Mood: light oak, white, brand red, walnut and brass where it gets important, mountains in every window.
local kit = require("../lib/kit")
local F = require("../lib/furniture")
local Shell = require("../lib/shell")
local logo = require("../lib/logo")
local U = require("../lib/studio")
local R = require("../lib/controlroom")
local cf, K, C, B, Cyl = kit.cf, kit.colors, F.colors, F.box, F.cyl
local hex = kit.roblox.Color3.fromHex
local O = cf(0, 0, 0)
local FLAT = { collide = false, shadow = false }
local METAL = { collide = false, shadow = false, material = "Metal" }
local NEON = { collide = false, shadow = false, material = "Neon" }
local WOOD = { collide = false, shadow = false, material = "Wood" }
local CLOTH = { collide = false, shadow = false, material = "Fabric" }

local root = kit.group("EF1Top", nil)
local H, RH, OH = 3.2, 4.2, 5 -- ceilings: corridor, big rooms, the big office
local S = Shell.new(root, { h = H, wall = hex("#F6F3EC") })
local G = S.G
local IN, OUT = 0.12, 0.3
local WARM, DAY = Shell.WARM, Shell.DAY
local OAK, WALNUT, WALNUT2, BRASS, INK, CREAM = hex("#D9B98C"), hex("#7A4F31"), hex("#5E3B24"), hex("#D9B24A"), hex("#22262C"), hex("#FBF6EA")
local NIGHT, NIGHT2, PAPER = hex("#141C3C"), hex("#1E2A58"), hex("#F7F3E8")

------------------------------------------------------------------ floors
do
	S.slab(-26.3, -8.3, 26.3, 22.3, -0.08, 0.5, hex("#C9CCCF"), "Concrete", { name = "Foundation" })
	S.slab(-26, -0.1, 26, 6, 0, 0.1, hex("#EFEBE2"), "Marble", { name = "LobbyFloor" })
	S.slab(-26, -8, -15, 3.4, 0.002, 0.1, hex("#C9A878"), "WoodPlanks", { name = "ExamFloor" })
	S.slab(-15, -8, -5, 3.4, 0.002, 0.1, hex("#B9BDC2"), "Fabric", { name = "ProjectFloor" })
	S.slab(5, -8, 15.5, 3.4, 0.002, 0.1, hex("#7C1C31"), "Fabric", { name = "BoardRoomFloor" })
	S.slab(15.5, -8, 26, 3.4, 0.002, 0.1, hex("#1B2347"), "Fabric", { name = "PlanetFloor" })
	S.slab(-26, 6, -9, 16, 0, 0.1, hex("#E0BF90"), "WoodPlanks", { name = "BiastraFloor" })
	S.slab(-26, 16, -9, 22, -0.01, 0.1, hex("#B98A5C"), "WoodPlanks", { name = "BalconyFloor" })
	S.slab(-9, 6, 9, 22, 0, 0.1, hex("#D6B184"), "WoodPlanks", { name = "HallFloor" })
	S.slab(9, 6, 26, 22, 0, 0.1, hex("#8A5F3E"), "WoodPlanks", { name = "OfficeFloor" })
	S.tiles(-26, 3.4, 26, 6, 1.3, 1.3, { hex("#E6E1D5"), hex("#F5F2EB"), hex("#E9E3D6") }, 2, "Marble", 5)
	S.tiles(-5, 0, 5, 3.4, 1.25, 1.1, { hex("#E6E1D5"), hex("#F5F2EB") }, 4, "Marble", 2)
	S.tiles(-26, 6, -9, 16, 2.4, 0.5, { hex("#D6B281"), hex("#E8CBA0"), hex("#DBB888") }, 2, "WoodPlanks", 3)
	S.tiles(-9, 6, 9, 22, 2.4, 0.5, { hex("#CCA475"), hex("#DFBD92") }, 2, "WoodPlanks", 1)
	S.tiles(9, 6, 26, 22, 2.4, 0.5, { hex("#7D5435"), hex("#956947"), hex("#84593A") }, 2, "WoodPlanks", 4)
end

------------------------------------------------------------------ walls
do
	local out = { h = RH + IN, t = OUT }
	local function wall(x1, z1, x2, z2, o) S.wall(x1, z1, x2, z2, o or { h = RH + IN }) end
	-- north side
	wall(-5, 0, 5, 0, { h = H + IN })
	wall(-5, -8, -5, 3.4) wall(5, -8, 5, 3.4) wall(-15, -8, -15, 3.4) wall(15.5, -8, 15.5, 3.4)
	S.wall(-26, -8, -5, -8, { h = RH + IN, t = OUT, inn = 1, ops = { { at = -20.5, w = 7, kind = "window", sill = 1.0, top = 3.4, blind = 1 } } })
	S.wall(5, -8, 26, -8, out)
	S.wall(-26, -8, -26, 6, { h = RH + IN, t = OUT, inn = -1, ops = { { at = -2.3, w = 7, kind = "window", sill = 0.9, top = 3.4, blind = 1 }, { at = 4.7, w = 1.9, kind = "window", sill = 0.4, top = 2.8, blind = 0 } } })
	S.wall(26, -8, 26, 6, { h = RH + IN, t = OUT, inn = 1, ops = { { at = 4.7, w = 1.9, kind = "window", sill = 0.4, top = 2.8, blind = 0 } } })
	-- fronts to the corridor: open in the middle
	for _, q in { { -26, -21.6 }, { -18.2, -15 }, { -15, -11.8 }, { -8.2, -5 }, { 5, 8.6 }, { 12, 15.5 } } do S.glass(q[1], 3.4, q[2], 3.4, { frost = false, post = 1.6 }) end
	wall(15.5, 3.4, 26, 3.4, { h = RH + IN, color = NIGHT2, ops = { { at = 20.75, w = 3.7, kind = "gap", top = 2.7 } } })
	B(G.Walls, O, { 20.7, RH - H + 0.3, 0.16 }, { -15.5, (RH + H) / 2 + 0.03, 3.4 }, CREAM, { name = "Wall", shadow = false }) B(G.Walls, O, { 10.35, RH - H + 0.3, 0.16 }, { 10.25, (RH + H) / 2 + 0.03, 3.4 }, CREAM, { name = "Wall", shadow = false })
	-- corridor to the south side
	wall(-26, 6, -20.4, 6) S.glass(-14.6, 6, -9, 6, { frost = false, post = 1.6 })
	B(G.Walls, O, { 11.4, RH - H + 0.3, 0.16 }, { -14.7, (RH + H) / 2 + 0.03, 6 }, CREAM, { name = "Wall", shadow = false }) B(G.Walls, O, { 7, RH - H + 0.3, 0.16 }, { 0.5, (RH + H) / 2 + 0.03, 6 }, CREAM, { name = "Wall", shadow = false })
	wall(-9, 6, -3, 6) wall(4, 6, 9, 6)
	wall(9, 6, 26, 6, { h = OH + IN })
	wall(-9, 6, -9, 22)
	wall(9, 6, 9, 22, { h = OH + IN, ops = { { at = 15.5, w = 2.2, h = 2.9, kind = "door", id = "Board", double = true, access = "Department", side = 1, color = WALNUT, frame = BRASS, bar = true, readerX = -1.5 } } })
	-- closed offices behind frosted glass
	local ice = hex("#EAF4F7")
	S.glass(-3, 6, -3, 13, { h = RH, tint = ice, t = 0.22, post = 1.2, ops = { { at = 7.2, w = 1, id = "Meeting", locked = true, side = -1, tint = ice }, { at = 9.5, w = 1, id = "Meeting about meetings", locked = true, side = -1, tint = ice }, { at = 11.8, w = 1, id = "Quiet please, budget", locked = true, side = -1, tint = ice } } })
	S.glass(4, 6, 4, 11.5, { h = RH, tint = ice, t = 0.22, post = 1.2, ops = { { at = 7.4, w = 1, id = "Strategy", locked = true, side = 1, tint = ice }, { at = 9.9, w = 1, id = "Plan B", locked = true, side = 1, tint = ice } } })
	wall(-9, 13, -3, 13) wall(4, 11.5, 9, 11.5)
	-- south: glass and light
	S.glass(-9, 22, 9, 22, { h = RH, frost = false, post = 2, rails = { 0.9, 3.2 }, t = 0.9 })
	S.glass(9, 22, 26, 22, { h = OH, frost = false, post = 2.1, rails = { 0.5 }, t = 0.9 })
	S.wall(26, 6, 26, 12, { h = OH + IN, t = OUT }) S.glass(26, 12, 26, 22, { h = OH, frost = false, post = 2, rails = { 0.5 }, t = 0.9 })
	S.glass(-26, 6, -26, 16, { h = RH, frost = false, post = 2, rails = { 0.9, 3.2 }, t = 0.9 })
	S.glass(-26, 16, -20.4, 16, { h = RH, frost = false, post = 1.8, rails = { 3 }, t = 0.9 }) S.glass(-14.6, 16, -9, 16, { h = RH, frost = false, post = 1.8, rails = { 3 }, t = 0.9 })
	B(G.Walls, O, { 5.8, RH - 3, 0.04 }, { -17.5, (RH + 3) / 2, 16 }, K.glass, { name = "Glass", material = "Glass", t = 0.85, shadow = false }) B(G.Walls, O, { 5.9, 0.08, 0.12 }, { -17.5, 3, 16 }, K.dark, { shadow = false }) B(G.Walls, O, { 5.9, 0.14, 0.14 }, { -17.5, RH - 0.07, 16 }, K.dark, { shadow = false })
end

------------------------------------------------------------------ stations and anchors
S.station("SignIt", cf(-8.27, 0, 17.5, 90), { w = 6, h = 3.4, y = 2, view = 5.4, eye = 1.8, stand = 3.1 })
S.station("BigPitch", cf(10.25, 0, -7.2), { w = 6.4, h = 3.6, y = 2.05, view = 5.7, eye = 1.8, stand = 3.3 })
S.station("WorldRoutes", cf(20.75, 0, -7.2), { w = 6.4, h = 3.6, y = 2.05, view = 5.7, eye = 1.8, stand = 3.3 })
local GLOBE = { 16.6, 14.4 }
do
	kit.anchor("Spawn", { Id = "EF1Top" }, cf(0, 0.1, 2.2, 180), G.Anchors)
	S.way("Snack", -12.7, 10.7) S.interact("Snack", -12, 1.3, 10.7)
	for i, q in { { -21.3, 0.25, -4.4 }, { 22.5, 0.25, 6.3 }, { -25.7, 0.24, 17.4 }, { 14.1, 0.25, 1.1 } } do kit.anchor("LostSpot", { Id = "EF1Top" .. i }, cf(q[1], q[2], q[3]), G.Anchors, { 0.5, 0.5, 0.5 }) end -- places of lost things
	S.way("Lift", 0, 1.5) S.interact("Lift", 0.98, 1.25, 0.25)
	S.way("Board", 0.5, 10.7) S.interact("Talk:BoardLead", 0.5, 1.3, 11.7) S.npc("BoardLead", 0.5, 13.45, 0)
	S.npc("BoardMate1", -2.0, 14.2, 20) S.npc("BoardMate2", -10.15, 10.4, 90)
	S.way("ExamBoard", 6.3, 15.5) S.interact("Task:ExamBoard", 7.3, 1.3, 14.4)
	S.way("ExamFinal", -19.9, 0.2) S.interact("Task:ExamFinal", -19.9, 1.1, -0.9)
	S.way("Projects", -10, 0.1) S.interact("Projects", -10, 1.2, -1.2)
	S.way("Globe", GLOBE[1] - 3, GLOBE[2]) S.interact("Globe", GLOBE[1] - 2, 1.3, GLOBE[2])
	S.way("Handover", 12.3, 19.6) S.interact("Handover", 11.5, 1.3, 20.2)
	S.ambience("Lobby", -5, 0, 5, 6) S.ambience("Lobby", -26, 3.4, -5, 6) S.ambience("Lobby", 5, 3.4, 26, 6) S.ambience("Lobby", -26, 6, -9, 16, RH)
	S.ambience("Office", -26, -8, -5, 3.4, RH) S.ambience("Office", 5, -8, 26, 3.4, RH) S.ambience("Office", -9, 6, 9, 22, RH) S.ambience("Office", 9, 6, 26, 22, OH)
end

------------------------------------------------------------------ the globe: Ball gets land and lights from src/client/Globe.luau
do
	local g = kit.group("CompanyGlobe", G.Office)
	local at = cf(GLOBE[1], 0, GLOBE[2])
	Cyl(g, at, 3.2, 0.12, { 0, 0.06, 0 }, WALNUT2, { material = "Wood", shadow = true })
	Cyl(g, at, 2.9, 0.1, { 0, 0.17, 0 }, INK, FLAT) Cyl(g, at, 2.86, 0.03, { 0, 0.235, 0 }, K.red, NEON) Cyl(g, at, 2.7, 0.04, { 0, 0.24, 0 }, INK, FLAT)
	Cyl(g, at, 1.5, 0.3, { 0, 0.4, 0 }, WALNUT, { material = "Wood", shadow = true }) Cyl(g, at, 1.54, 0.03, { 0, 0.56, 0 }, BRASS, METAL) Cyl(g, at, 0.9, 0.2, { 0, 0.62, 0 }, INK, FLAT)
	local ball = kit.part({ name = "Ball", shape = "Ball", size = { 2.4, 2.4, 2.4 }, cf = at * cf(0, 1.8, 0), color = hex("#12305C"), parent = g })
	g.PrimaryPart = ball
	-- a player cannot stand on the base
	B(g, at, { 2.6, 1.2, 2.6 }, { 0, 0.6, 0 }, K.white, { t = 1, shadow = false }) B(g, at * cf(0, 0, 0, 45), { 2.6, 1.2, 2.6 }, { 0, 0.6, 0 }, K.white, { t = 1, shadow = false })
end

------------------------------------------------------------------ balcony: a rail nobody falls over
do
	local g = G.Balcony
	for _, q in { { -17.5, 21.9, 16.9, 0 }, { -25.9, 19, 5.8, 90 } } do
		local at = cf(q[1], 0, q[2], q[4])
		B(g, at, { q[3], 1.0, 0.03 }, { 0, 0.55, 0 }, K.glass, { name = "Glass", material = "Glass", t = 0.8, shadow = false })
		B(g, at, { q[3] + 0.1, 0.06, 0.12 }, { 0, 1.1, 0 }, OAK, { material = "Wood", shadow = true })
		B(g, at, { q[3], 2.4, 0.1 }, { 0, 2.3, 0 }, K.white, { t = 1, shadow = false, name = "RailGuard" })
		for i = 0, math.floor(q[3] / 1.9) do B(g, at, { 0.05, 1.1, 0.07 }, { -q[3] / 2 + 0.03 + i * (q[3] - 0.06) / math.floor(q[3] / 1.9), 0.55, 0 }, INK, { material = "Metal", shadow = false }) end
	end
end

------------------------------------------------------------------ ceilings and light
do
	local r = G.Ceiling
	local function roof(x1, z1, x2, z2, y, color, material) S.slab(x1, z1, x2, z2, y + 0.6, 0.6, color, material, { name = "Roof", parent = r, shadow = true }) end
	local white = hex("#FAF7F0")
	roof(-26.3, 3.4, 26.3, 6, H, white, "Plaster") roof(-5, -0.3, 5, 3.4, H, white, "Plaster")
	roof(-26.3, -8.3, -5, 3.4, RH, white, "Plaster") roof(5, -8.3, 15.5, 3.4, RH, hex("#2A2024"), "Plaster") roof(15.5, -8.3, 26.3, 3.4, RH, NIGHT, "SmoothPlastic")
	roof(-26.3, 6, -9, 17.4, RH, white, "Plaster") roof(-9, 6, 9, 22.3, RH, white, "Plaster") roof(9, 6, 26.3, 22.3, OH, white, "Plaster")
	B(r, O, { 17.2, 0.62, 0.08 }, { -17.7, RH + 0.3, 17.4 }, K.red, FLAT)
	-- corridor
	for x = -25.2, 25.4, 1.2 do if math.abs(x) > 5 then B(r, O, { 0.06, 0.12, 2.44 }, { x, H - 0.06, 4.7 }, OAK, WOOD) end end
	for _, x in { -20, -10, 10, 20 } do S.lamp(x, 4.7, 5, 0, 7, 1.25, DAY, { w = 0.08, frame = K.white, y = 2.98 }) end
	S.fill(-15, 1.9, 4.7, 10, 0.55) S.fill(15, 1.9, 4.7, 10, 0.55)
	-- management hall: long light lines that point to the window
	for _, x in { -1.2, 2.2 } do S.lamp(x, 9.4, 5.2, 90, 7, 1.0, DAY, { h = RH, y = 3.7, w = 0.08, frame = OAK }) end
	S.lamp(0.6, 18, 5, 0, 7, 1.0, DAY, { h = RH, y = 3.7, w = 0.08, frame = OAK })
	S.fill(0.5, 2.4, 9, 12, 1) S.fill(1, 2.4, 17.5, 13, 1.1)
end

------------------------------------------------------------------ small things of this floor
local function sign(at, g, w, h, text, bg, fg, o) o = o or {} return F.sign(at, g, { w = w, h = h, text = text, bg = bg or INK, color = fg or K.white, depth = o.depth or 0.03, glow = o.glow, size = o.size, t = o.t }) end
local function bell(g, at)
	Cyl(g, at, 0.13, 0.02, { 0, 0.01, 0 }, INK, FLAT) F.oval(g, at, { 0.12, 0.12, 0.12 }, { 0, 0.025, 0 }, BRASS, { material = "Metal" }) Cyl(g, at, 0.022, 0.03, { 0, 0.095, 0 }, C.steel, METAL)
end
-- picture in a frame, faces +Z. art = F.draw items
local function framed(g, at, w, h, frame, art, o)
	local m = kit.group("Frame", g)
	B(m, at, { w + 0.12, h + 0.12, 0.03 }, { 0, 0, 0.015 }, frame, { collide = false, shadow = false, material = (o and o.metal) and "Metal" or "Wood" })
	local p = B(m, at, { w, h, 0.012 }, { 0, 0, 0.032 }, PAPER, { collide = false, shadow = false, name = "Picture" })
	F.draw(p, "Back", art, o and o.glow)
	return p
end
-- loose sheets on top of each other
local function sheets(g, at, n, seed, thick)
	for i = 0, n - 1 do B(g, at, { 0.21, thick or 0.012, 0.297 }, { math.sin(i * 3 + seed) * 0.012, (i + 0.5) * (thick or 0.012), math.cos(i * 2 + seed) * 0.012 }, i % 4 == 3 and hex("#E9DFC6") or PAPER, { collide = false, shadow = i == n - 1, ry = math.sin(i * 5 + seed) * 7, name = "Paper" }) end
end
local function clock(g, at, d, hour, minute)
	Cyl(g, at * cf(0, 0, 0, 0, 90), d, 0.06, { 0, 0.03, 0 }, INK, FLAT) Cyl(g, at * cf(0, 0, 0, 0, 90), d * 0.9, 0.064, { 0, 0.033, 0 }, K.white, FLAT)
	for i = 0, 11 do B(g, at * cf(0, 0, 0.067, 0, 0, i * 30), { i % 3 == 0 and 0.022 or 0.01, d * 0.08, 0.004 }, { 0, d * 0.38, 0 }, INK, FLAT) end
	B(g, at * cf(0, 0, 0.07, 0, 0, -(hour * 30 + minute * 0.5)), { 0.03, d * 0.27, 0.006 }, { 0, d * 0.11, 0 }, INK, FLAT) B(g, at * cf(0, 0, 0.075, 0, 0, -minute * 6), { 0.02, d * 0.4, 0.006 }, { 0, d * 0.17, 0 }, K.red, FLAT) Cyl(g, at * cf(0, 0, 0, 0, 90), 0.05, 0.085, { 0, 0.043, 0 }, INK, FLAT)
end
-- flat tray with food: kind 1 Kaspressknoedel in soup, 2 Leberkaese, 3 salad, 4 cake
local function tray(g, at, kind, tone)
	B(g, at, { 0.44, 0.018, 0.33 }, { 0, 0.009, 0 }, tone or hex("#B8483C"), FLAT)
	Cyl(g, at, 0.22, 0.016, { -0.06, 0.026, 0 }, K.white, FLAT)
	if kind == 1 then Cyl(g, at, 0.18, 0.05, { -0.06, 0.055, 0 }, K.white, FLAT) Cyl(g, at, 0.16, 0.006, { -0.06, 0.08, 0 }, hex("#D9A441"), FLAT) F.oval(g, at, { 0.1, 0.05, 0.09 }, { -0.06, 0.09, 0 }, hex("#B97A35"))
	elseif kind == 2 then B(g, at, { 0.12, 0.03, 0.08 }, { -0.07, 0.05, 0 }, hex("#E7A79A"), FLAT) B(g, at, { 0.12, 0.01, 0.084 }, { -0.07, 0.068, 0 }, hex("#9A5A2C"), FLAT) F.ball(g, at, 0.035, { 0.01, 0.045, 0.05 }, C.yellow, FLAT)
	elseif kind == 3 then for i = 0, 3 do F.oval(g, at, { 0.09, 0.04, 0.07 }, { -0.09 + (i % 2) * 0.06, 0.05, -0.03 + i // 2 * 0.06 }, i % 2 == 0 and C.leaf2 or C.leaf) end
	else B(g, at, { 0.1, 0.07, 0.06 }, { -0.06, 0.07, 0 }, hex("#5B3420"), FLAT) B(g, at, { 0.1, 0.012, 0.062 }, { -0.06, 0.108, 0 }, K.white, FLAT) end
	Cyl(g, at, 0.065, 0.1, { 0.15, 0.068, -0.08 }, hex("#CFE8F0"), { collide = false, shadow = false, t = 0.35, material = "Glass" }) for i = 0, 1 do B(g, at, { 0.012, 0.004, 0.17 }, { 0.09 + i * 0.03, 0.02, 0.03 }, C.steel, METAL) end
end

------------------------------------------------------------------ lift lobby
do
	local g = G.Lobby
	U.slats(g, cf(0, 0, 0.078), 9.8, 0.05, 3.16, 0.14, 0.03)
	U.lift(cf(0, 0, 0.09), g, { floor = "T" })
	logo.full(cf(3.15, 2.05, 0.16), 0.6, g, { depth = 0.03 }) B(g, O, { 2.35, 0.95, 0.035 }, { 3.15, 2.05, 0.13 }, CREAM, FLAT)
	sign(cf(-3.1, 2.3, 0.13), g, 2.3, 0.62, "Top floor", K.red, K.white, { depth = 0.04, size = 0.8 }) sign(cf(-3.1, 1.83, 0.13), g, 2.3, 0.2, "From here it only goes further.", CREAM, INK, { depth = 0.04 })
	-- the timeline: five frames on a brass line
	local W = cf(-4.92, 0, 1.75, 90) -- local X = -z
	B(g, W, { 3.2, 2.5, 0.02 }, { 0, 1.55, 0.012 }, hex("#EDE6D8"), FLAT) B(g, W, { 3.2, 0.02, 0.05 }, { 0, 1.24, 0.03 }, BRASS, METAL) sign(W * cf(0, 2.62, 0.03), g, 1.9, 0.2, "How it started", hex("#EDE6D8"), INK, { depth = 0.02 })
	local radio = { { 0.24, 0.24, 0.52, 0.26, bg = hex("#8A5F3C"), corner = 0.12 }, { 0.29, 0.29, 0.22, 0.16, bg = hex("#D9C49A"), corner = 0.5 }, { 0.56, 0.29, 0.15, 0.05, bg = hex("#F3E3B0") }, { 0.57, 0.37, 0.06, 0.05, bg = INK, corner = 0.5 }, { 0.65, 0.37, 0.06, 0.05, bg = INK, corner = 0.5 }, { 0.68, 0.08, 0.02, 0.17, bg = INK } }
	local stamp = { { 0.24, 0.12, 0.52, 0.42, bg = K.white }, { 0.29, 0.17, 0.36, 0.03, bg = K.grey }, { 0.29, 0.23, 0.42, 0.03, bg = K.grey }, { 0.29, 0.29, 0.3, 0.03, bg = K.grey }, { 0.5, 0.38, 0.2, 0.12, bg = K.red, corner = 0.5 } }
	local eldis = { { 0.2, 0.14, 0.6, 0.32, bg = hex("#C9C2B0"), corner = 0.06 }, { 0.25, 0.18, 0.5, 0.24, bg = hex("#123A2C") }, { 0.29, 0.22, 0.3, 0.03, bg = hex("#5BE08C") }, { 0.29, 0.28, 0.4, 0.03, bg = hex("#5BE08C") }, { 0.29, 0.34, 0.2, 0.03, bg = hex("#5BE08C") }, { 0.4, 0.46, 0.2, 0.05, bg = hex("#A9A28F") }, { 0.18, 0.51, 0.64, 0.04, bg = hex("#C9C2B0") } }
	local house = { { 0.14, 0.26, 0.3, 0.28, bg = hex("#D9DEE4") }, { 0.44, 0.14, 0.4, 0.4, bg = K.red }, { 0.48, 0.19, 0.32, 0.06, bg = hex("#BFE3F0") }, { 0.48, 0.29, 0.32, 0.06, bg = hex("#BFE3F0") }, { 0.48, 0.39, 0.32, 0.06, bg = hex("#BFE3F0") }, { 0.18, 0.32, 0.22, 0.06, bg = hex("#8FB9C9") }, { 0.1, 0.54, 0.8, 0.02, bg = INK } }
	for i, q in { { "1969", "founded", radio }, { "1980", "GmbH", stamp }, { "1990", "ELDIS", eldis }, { "2017", "innovation centre", house }, { "2026", "you", {} } } do
		local art = { { 0, 0, 1, 1, bg = i == 5 and hex("#FFFDF7") or ({ hex("#F1E3C6"), hex("#E9EDE4"), hex("#DCE8EF"), hex("#EAF1F4") })[i] } }
		for _, a in q[3] do table.insert(art, a) end
		table.insert(art, { 0.08, 0.62, 0.84, 0.19, text = q[1], color = i == 5 and K.red or INK }) table.insert(art, { 0.06, 0.82, 0.88, 0.1, text = q[2], color = INK, bold = i == 5 })
		framed(g, W * cf(-1.28 + (i - 1) * 0.64, 1.75, 0.022), 0.46, 0.68, i == 5 and BRASS or WALNUT, art, { metal = i == 5 }) Cyl(g, W * cf(-1.28 + (i - 1) * 0.64, 1.24, 0.05, 0, 90), 0.07, 0.03, { 0, 0, 0 }, i == 5 and K.red or BRASS, i == 5 and NEON or METAL)
	end
	S.spot(-3.1, 0.6, -4.9, 1.75, 0.5, 4, 2, { y = 3.1, angle = 45 }) S.spot(-3.1, 2.3, -4.9, 1.75, 2.2, 4, 0.9, { y = 3.1, angle = 70 })
	-- the other side: directory and a bench
	local dir = B(g, cf(4.9, 1.65, 1.75, -90), { 1.9, 1.8, 0.05 }, { 0, 0, 0 }, INK, { collide = false, shadow = false, name = "Directory" })
	local items = { { 0, 0, 1, 1, bg = INK }, { 0, 0, 1, 0.02, bg = K.red }, { 0.07, 0.05, 0.86, 0.11, text = "EF1  Top floor", color = K.white, align = "Left" } }
	for i, r in { { ">", "Biastra and balcony", true }, { ">", "Lehrwerkstätte, exam room", true }, { ">", "Project room", true }, { "^", "Office manager. Ask first.", true }, { "<", "Board room, planetarium", true }, { "<", "The big office. Knock." } } do
		local y = 0.2 + (i - 1) * 0.128
		if r[3] then table.insert(items, { 0.05, y, 0.9, 0.115, bg = hex("#33302C"), corner = 0.12 }) end
		table.insert(items, { 0.08, y + 0.025, 0.1, 0.066, text = r[1], color = r[3] and BRASS or K.red }) table.insert(items, { 0.22, y + 0.026, 0.7, 0.062, text = r[2], color = K.white, align = "Left", bold = r[3] == true })
	end
	F.draw(dir, "Back", items)
	local Q = cf(4.55, 0, 1.75, -90)
	B(g, Q, { 2.3, 0.08, 0.46 }, { 0, 0.42, 0 }, OAK, { material = "Wood", shadow = true }) B(g, Q, { 2.2, 0.05, 0.42 }, { 0, 0.48, 0 }, K.red, CLOTH) for _, s in { -1, 1 } do B(g, Q, { 0.05, 0.38, 0.4 }, { s * 0.95, 0.19, 0 }, INK, { shadow = false }) end
	F.plant(cf(-2.2, 0, 0.6), g, { kind = "snake", h = 1.1, pot = K.white }) F.plant(cf(4.5, 0, 0.5), g, { kind = "monstera", h = 1.5, pot = K.white })
	-- ring lamp
	for i = 0, 15 do B(G.Ceiling, cf(0, 2.86, 1.9, i * 22.5), { 0.52, 0.06, 0.07 }, { 0, 0, 1.25 }, WARM, NEON) B(G.Ceiling, cf(0, 2.91, 1.9, i * 22.5), { 0.54, 0.05, 0.11 }, { 0, 0, 1.25 }, BRASS, METAL) end for i = 0, 3 do Cyl(G.Ceiling, cf(0, 0, 1.9, i * 90), 0.012, 0.3, { 0, 3.05, 1.25 }, INK, FLAT) end
	local l = B(G.Ceiling, O, { 2, 0.02, 2 }, { 0, 2.8, 2.2 }, DAY, { t = 1, collide = false, shadow = false, name = "LobbyLight" }) kit.beam(l, { range = 6.5, brightness = 1.6, angle = 160, color = hex("#FFF1DC") }) S.fill(0, 1.9, 3.6, 10, 0.9)
	U.exitSign(cf(1.75, 2.85, 0.15), g)
	-- brand red line from the lift to the lead
	B(g, O, { 0.12, 0.008, 8.6 }, { 0.5, 0.006, 5.6 }, K.red, FLAT)
end

------------------------------------------------------------------ corridor
do
	local g = G.Corridor
	-- signs hang under the corridor ceiling, in front of the openings
	local function hang(x, z, w, text, bg, fg) local a = cf(x, 2.78, z + (z < 5 and 0.12 or -0.12), z < 5 and 0 or 180) sign(a, g, w, 0.36, text, bg, fg, { depth = 0.05, glow = true }) for _, s in { -1, 1 } do B(g, a, { 0.02, 0.26, 0.02 }, { s * (w / 2 - 0.2), 0.3, 0 }, INK, FLAT) end end
	hang(-17.5, 6, 2.6, "Biastra", K.red, K.white) hang(-19.9, 3.4, 3, "Lehrwerkstätte", CREAM, INK) hang(-10, 3.4, 2.6, "Project room", CREAM, INK) hang(10.3, 3.4, 2.4, "Board room", hex("#7C1C31"), hex("#F6DFA6")) hang(20.75, 3.4, 2.8, "World Routes", NIGHT, hex("#CFE0FF")) hang(0.5, 6, 2.6, "Management", CREAM, INK)
	-- long wall of the big office: oak slats, prints, benches
	U.slats(g, cf(17.5, 0, 5.92, 180), 16.8, 0.05, 3.14, 0.24, 0.03)
	for i, q in { { "The best idea came at the coffee machine.", K.red }, { "Quality is when the customer comes back and the desk does not.", hex("#2C5C74") }, { "Plan. Build. Test. Test. Test. Jause.", hex("#E0A32E") } } do
		F.poster(cf(12 + (i - 1) * 5.4, 1.85, 5.86, 180), g, { w = 1.0, h = 1.4, title = q[1], bg = q[2], frame = K.white, art = i == 1 and { { 0.36, 0.6, 0.24, 0.22, bg = K.white, corner = 0.15 }, { 0.58, 0.64, 0.12, 0.12, bg = K.white, corner = 0.4 }, { 0.61, 0.67, 0.06, 0.06, bg = K.red, corner = 0.4 } } or i == 2 and { { 0.16, 0.7, 0.68, 0.035, bg = K.white }, { 0.24, 0.73, 0.04, 0.14, bg = K.white }, { 0.72, 0.73, 0.04, 0.14, bg = K.white }, { 0.24, 0.57, 0.24, 0.12, bg = hex("#BFE3F0") }, { 0.52, 0.57, 0.24, 0.12, bg = hex("#BFE3F0") } } or { { 0.2, 0.68, 0.6, 0.16, bg = hex("#F1DDB0"), corner = 0.5 }, { 0.22, 0.735, 0.56, 0.04, bg = hex("#E39A8C") } } })
	end
	for _, x in { 14.7, 20.1 } do B(g, O, { 1.8, 0.08, 0.42 }, { x, 0.44, 5.6 }, OAK, { material = "Wood", shadow = true }) for _, s in { -1, 1 } do B(g, O, { 0.05, 0.4, 0.38 }, { x + s * 0.75, 0.2, 5.6 }, INK, { shadow = false }) end end
	-- night wall of the planetarium with a few stars and routes
	for i = 0, 17 do local x = 15.9 + (i * 37 % 97) / 97 * 9.8 if x < 18.7 or x > 22.8 then F.ball(g, O, 0.03 + (i % 3) * 0.015, { x, 0.5 + (i * 53 % 89) / 89 * 2.4, 3.485 }, hex("#E9F1FF"), NEON) end end
	F.poster(cf(-23.2, 1.75, 5.9, 180), g, { w = 2.6, h = 1.7, title = "Jause at 9. Lunch at 11:30. The rest is work.", bg = C.yellow, color = INK, frame = K.white, art = { { 0.3, 0.6, 0.4, 0.13, bg = hex("#C98A4B"), corner = 0.5 }, { 0.28, 0.69, 0.44, 0.06, bg = hex("#E39A8C") }, { 0.3, 0.75, 0.4, 0.11, bg = hex("#D9A262"), corner = 0.4 } } })
	for _, s in { -1, 1 } do F.plant(cf(s * 25.4, 0, 5.4), g, { kind = "ficus", h = 2, pot = K.white }) end F.plant(cf(-3.6, 0, 5.6), g, { kind = "snake", h = 1.1, pot = K.red })
	F.extinguisher(cf(8.4, 0, 5.92, 180), g) F.recycling(cf(-8.3, 0, 5.6, 180), g)
	framed(g, cf(-6.0, 1.8, 5.92, 180), 1.7, 1.1, OAK, { { 0, 0, 1, 1, bg = hex("#BFDDEB") }, { 0.66, 0.1, 0.12, 0.18, bg = hex("#FFF0B5"), corner = 0.5 }, { 0.05, 0.5, 0.2, 0.5, bg = hex("#8FA9A4") }, { 0.2, 0.36, 0.2, 0.64, bg = hex("#7E9A95") }, { 0.4, 0.46, 0.22, 0.54, bg = hex("#8FA9A4") }, { 0.6, 0.56, 0.35, 0.44, bg = hex("#7E9A95") }, { 0, 0.74, 1, 0.26, bg = hex("#6D9C62") }, { 0.1, 0.8, 0.8, 0.13, text = "Same view, but as a picture.", color = K.white } })
end

------------------------------------------------------------------ management: closed offices, office manager, finance
do
	local g = G.Hall
	-- behind the frosted glass: only shadows
	for i, z in { 8.3, 10.6, 12.3 } do B(g, O, { 0.05, 1.2, 1.0 }, { -4.4, 1.3, z }, ({ hex("#8FA6B5"), hex("#C97C6A"), hex("#D9B46A") })[i], FLAT) B(g, O, { 0.05, 1.3, 0.05 }, { -4.4, 0.65, z }, INK, FLAT) end
	for i = 0, 2 do F.ball(g, O, 0.34, { -4.2, 1.45, 7.0 + i * 1.9 }, hex("#6B5648"), FLAT) B(g, O, { 0.4, 1.3, 0.5 }, { -4.2, 0.65, 7.0 + i * 1.9 }, ({ hex("#3F5870"), hex("#5E3B46"), hex("#40584A") })[i + 1], FLAT) end F.bookcase(cf(8.7, 0, 9, -90), g, { w = 2.4, h = 2 }) S.fill(-5.6, 2.4, 9.5, 7, 0.8) S.fill(6.4, 2.4, 9, 6, 0.7)
	local function plate(x, z, text, sub, side) -- plate on the glass next to the door
		local a = cf(x, 1.62, z, side)
		local p = B(g, a, { 0.86, 0.34, 0.03 }, { 0, 0, 0.05 }, K.white, { collide = false, shadow = false, name = "OfficeSign" })
		F.draw(p, "Back", { { 0, 0, 1, 1, bg = K.white }, { 0, 0, 0.03, 1, bg = K.red }, { 0.08, 0.1, 0.88, 0.48, text = text, align = "Left" }, { 0.08, 0.62, 0.88, 0.26, text = sub, align = "Left", bold = false, color = hex("#59616C") } })
	end
	plate(-3, 8.45, "Meeting", "until the next meeting", 90) plate(-3, 10.72, "Meeting about meetings", "please book a meeting", 90) plate(-3, 12.6, "Quiet please, budget", "it is sleeping", 90) plate(4, 8.65, "Strategy", "written in pencil", -90) plate(4, 10.9, "Plan B", "Plan A is on the balcony", -90)
	-- desk of the office manager: round corners in oak, red line, a very full calendar
	local D = cf(0.5, 0, 12.55, 180) -- front to the lift
	B(g, D, { 2.6, 0.82, 0.5 }, { 0, 0.41, 0.1 }, K.white, { shadow = true }) for _, s in { -1, 1 } do Cyl(g, D, 0.5, 0.82, { s * 1.3, 0.41, 0.1 }, K.white, { collide = true, shadow = true }) Cyl(g, D, 0.6, 0.05, { s * 1.3, 0.845, 0.1 }, WALNUT, WOOD) end B(g, D, { 2.6, 0.05, 0.6 }, { 0, 0.845, 0.1 }, WALNUT, WOOD)
	for i = -9, 9 do B(g, D, { 0.07, 0.62, 0.03 }, { i * 0.135, 0.42, 0.36 }, i % 3 == 0 and hex("#C79E70") or OAK, WOOD) end B(g, D, { 2.6, 0.025, 0.02 }, { 0, 0.09, 0.36 }, K.red, NEON) logo.mark(D * cf(0, 0.44, 0.39), 0.32, g, { depth = 0.02 })
	bell(g, D * cf(0.95, 0.87, 0.18)) F.plant(D * cf(-1.32, 0.87, 0.1), g, { kind = "small", h = 0.36, pot = K.red }) sheets(g, D * cf(0.62, 0.87, 0.05, 12), 9, 2, 0.02) R.mug(D * cf(-0.55, 0.87, 0.0), g, hex("#2F6B4F"))
	do local M = D * cf(-0.95, 0.87, -0.02, 180) B(g, M, { 0.2, 0.012, 0.16 }, { 0, 0.006, 0 }, C.steel, METAL) B(g, M, { 0.04, 0.2, 0.03 }, { 0, 0.1, 0 }, C.steel, METAL) F.monitor(M * cf(0, 0.02, 0.02), g, { style = 3, w = 0.5, h = 0.3, arm = true }) end
	-- back wall of her desk: calendar of the whole company as a free standing board
	local cal = B(g, cf(3.5, 1.5, 13.9, 200), { 1.6, 1.3, 0.05 }, { 0, 0, 0 }, K.white, { collide = false, shadow = true, name = "Calendar" })
	local cells = { { 0, 0, 1, 0.16, bg = K.red }, { 0.04, 0.03, 0.92, 0.1, text = "The calendar (it is always right)", color = K.white } }
	for r = 0, 4 do for c = 0, 6 do local k = (r * 7 + c * 3) % 5 table.insert(cells, { 0.03 + c * 0.136, 0.2 + r * 0.156, 0.124, 0.142, bg = c > 4 and hex("#E4E7EA") or hex("#F3F1EA") }) if c < 5 then table.insert(cells, { 0.04 + c * 0.136, 0.225 + r * 0.156, 0.104, 0.045, bg = ({ K.red, hex("#2C7FC0"), hex("#E0A32E"), hex("#2FA36B"), hex("#7A4FB0") })[k + 1], corner = 0.2 }) if k > 1 then table.insert(cells, { 0.04 + c * 0.136, 0.28 + r * 0.156, 0.07, 0.04, bg = hex("#8FA6B5"), corner = 0.2 }) end end end end
	F.draw(cal, "Back", cells) F.draw(cal, "Front", { { 0, 0, 1, 1, bg = hex("#F3F1EA") }, { 0, 0, 1, 0.05, bg = K.red }, { 0.08, 0.16, 0.84, 0.2, text = "The back of the calendar" }, { 0.08, 0.42, 0.84, 0.16, text = "Holidays are planned here.", bold = false }, { 0.08, 0.62, 0.84, 0.16, text = "Yours is not approved yet.", bold = false, color = K.red } }) for _, s in { -1, 1 } do B(g, cf(3.5, 0, 13.9, 200), { 0.05, 2.2, 0.05 }, { s * 0.83, 1.1, 0 }, INK, { shadow = false }) B(g, cf(3.5, 0, 13.9, 200), { 0.05, 0.04, 0.5 }, { s * 0.83, 0.02, 0 }, INK, FLAT) end B(g, cf(3.5, 0, 13.9, 200), { 1.6, 2.1, 0.06 }, { 0, 1.05, 0 }, K.white, { t = 1, shadow = false })
	-- finance: high table with calculator and an endless strip of paper
	local T = cf(-2.35, 0, 13.45) F.table(T, g, { round = true, w = 0.75, h = 1.08, top = K.white }) B(g, T, { 0.14, 0.03, 0.2 }, { 0.12, 1.1, 0 }, INK, { collide = false, shadow = false, ry = 200 }) B(g, T, { 0.1, 0.02, 0.05 }, { 0.12, 1.118, 0.05 }, hex("#BFF5D8"), FLAT)
	for i = 0, 3 do B(g, T, { 0.07, 0.006, 0.22 }, { 0.05 - i * 0.1, 1.088, -0.18 + (i % 2) * 0.05 }, PAPER, { collide = false, shadow = false, ry = 70 }) end B(g, T, { 0.07, 1.0, 0.006 }, { -0.37, 0.59, -0.09 }, PAPER, { collide = false, shadow = false, ry = 70 }) B(g, T, { 0.07, 0.006, 0.9 }, { -0.5, 0.012, 0.3 }, PAPER, { collide = false, shadow = false, ry = -20 })
	for i = 0, 5 do Cyl(g, T, 0.05, 0.012, { -0.15 + (i % 3) * 0.055, 1.088 + (i // 3) * 0.012, 0.18 }, BRASS, METAL) end
	-- waiting corner under the window
	F.sofa(cf(1.6, 0, 20.9, 180), g, { w = 2.4, color = hex("#4E6B5C") }) F.table(cf(1.6, 0, 19.6), g, { round = true, w = 0.9, h = 0.4, top = WALNUT }) F.armchair(cf(3.6, 0, 20.2, -115), g, { color = hex("#C2703D") }) F.plant(cf(7.4, 0, 21), g, { kind = "monstera", h = 1.9, pot = K.white }) sheets(g, cf(1.6, 0.4, 19.6), 3, 1)
	F.floorLamp(cf(4.3, 0, 21.2, 200), g, {})
	S.lamp(6.4, 17, 4, 90, 6, 0.9, WARM, { h = RH, y = 3.7, w = 0.08, frame = BRASS })
end

------------------------------------------------------------------ exam ExamBoard: the red carpet to the big door
do
	local g = G.BigDoor
	B(g, O, { 6.2, 0.02, 1.9 }, { 5.8, 0.011, 15.5 }, hex("#C8102E"), { collide = false, shadow = false, material = "Fabric", name = "RedCarpet" }) for _, s in { -1, 1 } do B(g, O, { 6.2, 0.024, 0.08 }, { 5.8, 0.012, 15.5 + s * 0.86 }, BRASS, FLAT) end
	-- portal of walnut and brass around the door, name above
	local W = cf(8.92, 0, 15.5, -90) -- local X = +z
	for _, s in { -1, 1 } do B(g, W, { 0.75, 3.9, 0.1 }, { s * 1.62, 1.95, 0.05 }, WALNUT, { collide = false, shadow = false, material = "Wood" }) for _, x in { 1.27, 1.97 } do B(g, W, { 0.04, 3.9, 0.12 }, { s * x, 1.95, 0.06 }, BRASS, METAL) end end
	B(g, W, { 4, 0.92, 0.1 }, { 0, 3.5, 0.055 }, WALNUT, WOOD) B(g, W, { 4, 0.04, 0.13 }, { 0, 3.06, 0.06 }, BRASS, METAL) sign(W * cf(0, 3.66, 0.12), g, 2.6, 0.36, "The big office", WALNUT, hex("#F6DFA6"), { depth = 0.02 }) sign(W * cf(0, 3.3, 0.12), g, 2.6, 0.17, "Please breathe first.", WALNUT, CREAM, { depth = 0.02 })
	-- side of the wall in oak
	U.slats(g, W * cf(-3, 0, 0), 1.9, 0.05, 4.1, 0.14, 0.03) U.slats(g, W * cf(4.2, 0, 0), 4.2, 0.05, 4.1, 0.14, 0.03)
	U.ropes(g, { { 3.6, 14.3 }, { 5.6, 14.3 } }) U.ropes(g, { { 3.6, 16.7 }, { 5.6, 16.7 }, { 7.6, 16.7 } })
	-- the small bell on its stand
	local P = cf(7.4, 0, 14.3) Cyl(g, P, 0.34, 0.03, { 0, 0.015, 0 }, BRASS, METAL) Cyl(g, P, 0.05, 0.96, { 0, 0.5, 0 }, BRASS, METAL) Cyl(g, P, 0.36, 0.04, { 0, 0.99, 0 }, WALNUT, { material = "Wood", shadow = true }) bell(g, P * cf(0, 1.01, 0)) sign(P * cf(-0.2, 0.82, 0, -90, -20), g, 0.34, 0.13, "Ring once", CREAM, INK, { depth = 0.01 }) B(g, P, { 0.16, 0.02, 0.02 }, { -0.1, 0.82, 0 }, BRASS, METAL)
	framed(g, W * cf(3.6, 1.8, 0.045), 0.8, 1.05, BRASS, { { 0, 0, 1, 1, bg = CREAM }, { 0.08, 0.06, 0.84, 0.14, text = "Before you knock" }, { 0.08, 0.26, 0.84, 0.13, text = "1. Badge visible", bold = false }, { 0.08, 0.42, 0.84, 0.13, text = "2. No crumbs", bold = false }, { 0.08, 0.58, 0.84, 0.13, text = "3. Smile, but not too much", bold = false }, { 0.08, 0.76, 0.84, 0.13, text = "4. It is a pull door", color = K.red } }, { metal = true })
	S.spot(6.6, 15.5, 8.9, 1.6, 15.5, 6, 2, { y = 3.95, ceiling = RH, angle = 70, shadows = true })
end

------------------------------------------------------------------ station Sign It: a desk that stands up like a picture
do
	local g = kit.group("SignItSet", G.Hall)
	local Q = cf(-8.92, 0, 17.5, 90) -- on the wall, local X = -z
	B(g, Q, { 8.8, RH - 0.02, 0.012 }, { 0, RH / 2, 0 }, hex("#2F4038"), FLAT)
	B(g, Q, { 7.1, 3.76, 0.03 }, { 0, 2.0, 0.015 }, WALNUT, { collide = false, shadow = false, material = "Wood" }) for i = 0, 5 do B(g, Q, { 7.0, 0.012, 0.032 }, { 0, 0.5 + i * 0.6, 0.016 }, WALNUT2, FLAT) end
	for _, s in { -1, 1 } do B(g, Q, { 7.2, 0.05, 0.04 }, { 0, 2 + s * 1.87, 0.02 }, BRASS, METAL) B(g, Q, { 0.05, 3.78, 0.04 }, { s * 3.575, 2, 0.02 }, BRASS, METAL) end
	-- leather pad with stitches, a coffee ring, blotter corners
	B(g, Q, { 4.6, 2.7, 0.036 }, { 0, 2, 0.018 }, hex("#24443A"), FLAT) for _, s in { -1, 1 } do B(g, Q, { 4.4, 0.015, 0.04 }, { 0, 2 + s * 1.25, 0.02 }, BRASS, FLAT) B(g, Q, { 0.015, 2.5, 0.04 }, { s * 2.2, 2, 0.02 }, BRASS, FLAT) end
	Cyl(g, Q * cf(2.85, 1.0, 0.02, 0, 90), 0.42, 0.034, { 0, 0, 0 }, WALNUT2, FLAT) Cyl(g, Q * cf(2.85, 1.0, 0.021, 0, 90), 0.36, 0.036, { 0, 0, 0 }, WALNUT, FLAT)
	-- left and right: brass lamp on a stand and a tower of paper
	for _, s in { -1, 1 } do
		local P = Q * cf(s * 3.98, 0, 1.15)
		B(g, P, { 0.62, 0.7, 0.62 }, { 0, 0.35, 0 }, WALNUT, { material = "Wood", shadow = true }) B(g, P, { 0.66, 0.04, 0.66 }, { 0, 0.72, 0 }, WALNUT2, WOOD) for i = 0, 1 do B(g, P, { 0.5, 0.26, 0.02 }, { 0, 0.2 + i * 0.3, 0.31 }, hex("#8A5B3A"), WOOD) F.ball(g, P, 0.04, { 0, 0.2 + i * 0.3, 0.33 }, BRASS, METAL) end
		sheets(g, P * cf(s * 0.1, 0.74, 0.12, s * 8), 16, s + 3, 0.034) sheets(g, P * cf(s * -0.12, 0.74, -0.16, s * -12), 9, s + 5, 0.034)
		Cyl(g, P, 0.36, 0.03, { s * 0.05, 1.3, -0.1 }, BRASS, { t = 1, collide = false, shadow = false })
		local L = P * cf(s * 0.02, 0, -0.42) Cyl(g, L, 0.3, 0.05, { 0, 0.025, 0 }, BRASS, METAL) Cyl(g, L, 0.045, 2.3, { 0, 1.2, 0 }, BRASS, METAL) F.ball(g, L, 0.1, { 0, 2.35, 0 }, BRASS, METAL)
		-- banker's lamp: green half shade, brass rim, warm light below
		F.oval(g, L, { 0.62, 0.36, 0.42 }, { 0, 2.42, 0.08 }, hex("#1F7A55"), { material = "Glass" }) B(g, L, { 0.6, 0.03, 0.4 }, { 0, 2.38, 0.08 }, BRASS, METAL) local bulb = B(g, L, { 0.5, 0.02, 0.3 }, { 0, 2.355, 0.08 }, hex("#FFE2AE"), NEON) kit.beam(bulb, { range = 5, brightness = 1.6, angle = 130, color = hex("#FFD79A") })
	end
	B(g, cf(-5.4, 0.006, 17.5), { 2.2, 0.012, 3.4 }, { 0, 0, 0 }, hex("#2F5A4A"), { collide = false, shadow = false, material = "Fabric" }) for _, s in { -1, 1 } do B(g, cf(-5.4, 0.008, 17.5), { 2.2, 0.012, 0.06 }, { 0, 0, s * 1.6 }, BRASS, FLAT) end
	S.spot(-5.2, 15.6, -8.9, 2, 16.6, 7, 1.7, { y = 3.95, ceiling = RH, angle = 75 }) S.spot(-5.2, 19.4, -8.9, 2, 18.4, 7, 1.7, { y = 3.95, ceiling = RH, angle = 75 })
	-- the shredder, always hungry
	local X = cf(-3.6, 0, 13.45) B(g, X, { 0.5, 0.62, 0.36 }, { 0, 0.31, 0 }, INK, { shadow = true }) B(g, X, { 0.52, 0.12, 0.38 }, { 0, 0.67, 0 }, hex("#3A4048"), FLAT) B(g, X, { 0.3, 0.008, 0.02 }, { 0, 0.734, 0 }, K.dark, FLAT) B(g, X, { 0.24, 0.16, 0.008 }, { 0.02, 0.8, 0 }, PAPER, FLAT) for i = 0, 6 do B(g, X, { 0.012, 0.2 + (i % 3) * 0.05, 0.006 }, { -0.14 + i * 0.045, 0.42, 0.184 }, PAPER, FLAT) end sign(X * cf(0, 0.2, 0.19), g, 0.36, 0.1, "Feed me", K.red, K.white, { depth = 0.01 })
end

------------------------------------------------------------------ Biastra: the canteen
local function guest(g, x, z, ry, look, color) -- chair of somebody who eats; src/client/Npc.luau seats a person on every OfficeDesk with a Screen
	local m = kit.group("OfficeDesk", g)
	local at = cf(x, 0, z, ry)
	local chair = F.chair(at, m, { color = color })
	chair.Name = "OfficeChair"
	B(m, at, { 0.1, 0.1, 0.1 }, { 0, 0.9, -look }, K.white, { t = 1, collide = false, shadow = false, name = "Screen" })
end
do
	local g = G.Biastra
	-- counter: white stone on oak, glass over the food. Local +Z = guests
	local Q = cf(-11.45, 0, 10.7, -90) -- local X = +z
	B(g, Q, { 5.6, 0.9, 0.62 }, { 0, 0.45, 0 }, hex("#F7F5F0"), { shadow = true }) B(g, Q, { 5.7, 0.05, 0.78 }, { 0, 0.92, 0.02 }, hex("#ECEAE4"), { material = "Marble", collide = false, shadow = false })
	for i = 0, 26 do B(g, Q, { 0.11, 0.74, 0.03 }, { -2.7 + i * 0.2077, 0.5, 0.32 }, i % 3 == 0 and hex("#C79E70") or OAK, WOOD) end B(g, Q, { 5.6, 0.03, 0.02 }, { 0, 0.09, 0.325 }, K.red, NEON)
	B(g, Q, { 5.6, 0.03, 0.26 }, { 0, 0.88, 0.5 }, C.steel, METAL) for i = 0, 2 do Cyl(g, Q * cf(0, 0.9, 0.42 + i * 0.08, 0, 0, 90), 0.02, 5.6, { 0, 0, 0 }, C.steel, METAL) end
	-- food wells
	for i, q in { { "Kaspressknödel", hex("#D9A441") }, { "Leberkäse", hex("#E39A8C") }, { "Salad", hex("#5BAA5F") } } do
		local P = Q * cf(-1.35 + (i - 1) * 1.35, 0.945, -0.06)
		B(g, P, { 1.2, 0.03, 0.5 }, { 0, 0.005, 0 }, C.steel, METAL) B(g, P, { 1.1, 0.012, 0.4 }, { 0, 0.022, 0 }, i == 1 and hex("#C98F35") or INK, FLAT)
		if i == 1 then for k = 0, 9 do F.oval(g, P, { 0.17, 0.08, 0.16 }, { -0.42 + (k % 5) * 0.21, 0.05, k < 5 and -0.1 or 0.1 }, k % 3 == 0 and hex("#A8672B") or hex("#BC7C38")) B(g, P, { 0.03, 0.008, 0.02 }, { -0.42 + (k % 5) * 0.21, 0.092, k < 5 and -0.1 or 0.1 }, C.leaf2, FLAT) end
		elseif i == 2 then B(g, P, { 0.8, 0.17, 0.26 }, { -0.1, 0.1, 0 }, q[2], FLAT) B(g, P, { 0.81, 0.03, 0.262 }, { -0.1, 0.2, 0 }, hex("#8F4F24"), FLAT) for k = 0, 2 do B(g, P, { 0.03, 0.17, 0.26 }, { 0.36 + k * 0.05, 0.1, 0 }, q[2], { collide = false, shadow = false, rz = -14 - k * 8 }) end for k = 0, 5 do B(g, P, { 0.012, 0.012, 0.262 }, { -0.44 + k * 0.13, 0.218, 0 }, hex("#6E3A1A"), FLAT) end
		else for k = 0, 16 do F.oval(g, P, { 0.2, 0.09, 0.15 }, { -0.44 + (k * 5 % 9) * 0.11, 0.06 + (k % 3) * 0.02, -0.12 + (k * 7 % 5) * 0.06 }, ({ C.leaf, C.leaf2, hex("#8CC46A") })[k % 3 + 1]) end for k = 0, 4 do F.ball(g, P, 0.06, { -0.4 + k * 0.2, 0.12, (k % 2) * 0.14 - 0.06 }, K.red, FLAT) end end
		sign(P * cf(0, 0.27, 0.36, 0, -8), g, 0.74, 0.13, i == 3 and "Salad (still full)" or q[1], K.white, INK, { depth = 0.012 }) for _, s in { -1, 1 } do B(g, P, { 0.015, 0.24, 0.015 }, { s * 0.3, 0.1, 0.35 }, C.steel, METAL) end
	end
	-- sneeze glass with warm lamps
	B(g, Q, { 4.3, 0.34, 0.015 }, { 0, 1.42, 0.24 }, K.glass, { material = "Glass", t = 0.72, collide = false, shadow = false }) B(g, Q, { 4.3, 0.02, 0.44 }, { 0, 1.6, 0.04 }, K.glass, { material = "Glass", t = 0.6, collide = false, shadow = false }) for i = 0, 3 do Cyl(g, Q, 0.03, 0.68, { -2.12 + i * 1.413, 1.27, -0.14 }, C.steel, METAL) end B(g, Q, { 4.3, 0.03, 0.05 }, { 0, 1.58, -0.14 }, hex("#FFDCA0"), NEON)
	-- trays, cutlery, till
	for i = 0, 11 do B(g, Q, { 0.46, 0.02, 0.34 }, { -2.5, 0.955 + i * 0.022, 0 }, i % 2 == 0 and K.red or hex("#C23A50"), { collide = false, shadow = false, ry = 90 + math.sin(i) * 2 }) end
	for i = 0, 2 do Cyl(g, Q, 0.1, 0.16, { 2.2 + i * 0.13, 1.03, -0.16 }, C.steel, METAL) for k = 0, 2 do B(g, Q, { 0.012, 0.12, 0.012 }, { 2.18 + i * 0.13 + k * 0.02, 1.15, -0.16 }, C.steel, METAL) end end B(g, Q, { 0.3, 0.03, 0.24 }, { 2.45, 0.96, 0.14 }, INK, FLAT) sign(Q * cf(2.45, 1.1, 0.12, 0, -18), g, 0.3, 0.22, "6,40 €", hex("#12241C"), hex("#8CF0B0"), { depth = 0.02, glow = true }) B(g, Q, { 0.04, 0.1, 0.03 }, { 2.45, 1.0, 0.1 }, INK, FLAT)
	-- kitchen wall behind: tiles, hood, shelves, pots
	local W = cf(-9.075, 0, 10.7, -90) -- faces the room, local X = +z
	B(g, W, { 7.6, 2.15, 0.02 }, { 0, 1.1, 0.01 }, hex("#FDFCF8"), FLAT) for i = 0, 18 do B(g, W, { 0.012, 2.1, 0.024 }, { -3.7 + i * 0.41, 1.1, 0.012 }, hex("#DAD7CE"), FLAT) end for i = 0, 9 do B(g, W, { 7.5, 0.012, 0.024 }, { 0, 0.2 + i * 0.21, 0.012 }, hex("#DAD7CE"), FLAT) end
	B(g, W, { 4.4, 0.9, 0.38 }, { -0.4, 0.45, 0.2 }, C.steel, { material = "Metal", shadow = false }) B(g, W, { 4.4, 0.03, 0.42 }, { -0.4, 0.915, 0.21 }, hex("#D3D8DD"), METAL) for i = 0, 5 do B(g, W, { 0.68, 0.7, 0.01 }, { -2.2 + i * 0.73, 0.45, 0.395 }, hex("#C6CBD1"), METAL) B(g, W, { 0.4, 0.02, 0.03 }, { -2.2 + i * 0.73, 0.74, 0.405 }, hex("#8A9099"), METAL) end
	for i, q in { { -1.9, 0.3, 0.24 }, { -1.45, 0.24, 0.32 }, { -0.3, 0.34, 0.2 } } do Cyl(g, W, q[2], q[3], { q[1], 0.93 + q[3] / 2, 0.2 }, C.steel, METAL) Cyl(g, W, q[2] + 0.02, 0.02, { q[1], 0.94 + q[3], 0.2 }, hex("#E3E7EB"), METAL) F.ball(g, W, 0.04, { q[1], 0.97 + q[3], 0.2 }, INK, FLAT) end
	B(g, W, { 2.6, 0.04, 0.26 }, { 1.0, 1.5, 0.13 }, OAK, WOOD) for i = 0, 5 do Cyl(g, W, 0.2, 0.02 + i % 3 * 0.03, { -0.1 + i * 0.25, 1.53 + (i % 3) * 0.015, 0.13 }, K.white, FLAT) end F.plant(W * cf(1.55, 1.52, 0.13), g, { kind = "small", h = 0.3 }) F.plant(W * cf(1.95, 1.52, 0.13), g, { kind = "small", h = 0.26, pot = K.red })
	-- menu of the week above it
	local menu = B(g, W * cf(0, 2.95, 0.05), { 5.6, 1.35, 0.06 }, { 0, 0, 0 }, INK, { collide = false, shadow = false, name = "Menu" })
	local art = { { 0, 0, 1, 1, bg = hex("#22282B") }, { 0.02, 0.06, 0.2, 0.2, text = "Biastra", color = K.white, align = "Left" }, { 0.02, 0.28, 0.17, 0.1, text = "Menu of the week", color = BRASS, align = "Left" }, { 0.02, 0.46, 0.17, 0.4, text = "All meetings end at 11:30.", color = hex("#C9D0D6"), align = "Left", bold = false } }
	for i, q in { { "Mon", "Kaspressknödel soup", "4,90" }, { "Tue", "Leberkäse with egg", "5,20" }, { "Wed", "Kasnocken, one pan each", "6,10" }, { "Thu", "Schnitzel. Come early.", "6,40" }, { "Fri", "Leberkäse, the rest of it", "3,90" }, { "All week", "Salad. Please, somebody.", "0,50" } } do
		local y = 0.06 + (i - 1) * 0.15
		table.insert(art, { 0.24, y, 0.11, 0.12, text = q[1], color = i == 6 and hex("#8CC46A") or K.red, align = "Left" }) table.insert(art, { 0.37, y, 0.47, 0.12, text = q[2], color = K.white, align = "Left", bold = false }) table.insert(art, { 0.86, y, 0.11, 0.12, text = q[3], color = BRASS, align = "Right" })
	end
	F.draw(menu, "Back", art, true) B(g, W, { 5.7, 0.04, 0.1 }, { 0, 3.65, 0.05 }, BRASS, METAL)
	-- coffee: the very expensive machine and the cheap beans
	local M = cf(-23.1, 0, 6.08)
	U.slats(g, M, 5.4, 0.05, 3.1, 0.14, 0.03) B(g, M, { 4.2, 0.9, 0.56 }, { 0, 0.45, 0.32 }, K.white, { shadow = true }) B(g, M, { 4.3, 0.05, 0.62 }, { 0, 0.92, 0.33 }, WALNUT, WOOD) for i = 0, 5 do B(g, M, { 0.66, 0.72, 0.01 }, { -1.75 + i * 0.7, 0.48, 0.605 }, hex("#F2EFE8"), FLAT) B(g, M, { 0.24, 0.015, 0.02 }, { -1.75 + i * 0.7, 0.8, 0.612 }, BRASS, METAL) end
	F.coffeeMachine(M * cf(-0.3, 0.945, 0.34), g) for i = 0, 2 do F.cheapBeans(M * cf(0.62 + i * 0.26, 0.945, 0.26, i * 9 - 8), g) end F.cheapBeans(M * cf(0.95, 0.945, 0.5, 20), g, { lying = true })
	for i = 0, 3 do F.mug(M * cf(-1.75 + (i % 4) * 0.13, 0.945 + i // 4 * 0.1, 0.24, i * 50), g, i % 3 == 0 and K.red or K.white) end sign(M * cf(-1.5, 1.72, 0.06), g, 1.5, 0.42, "Machine: 11.900 €", INK, BRASS, { depth = 0.02 }) sign(M * cf(1.0, 1.72, 0.06), g, 1.5, 0.42, "Beans: 2,49 €", C.yellow, INK, { depth = 0.02 }) sign(M * cf(0, 2.45, 0.06), g, 3.2, 0.36, "The normal coffee machine", K.red, K.white, { depth = 0.03 })
	F.mug(M * cf(1.7, 0.945, 0.4, 30), g, K.red)
	-- long tables with chairs and trays
	for t, x in { -23.6, -20.4, -14.5 } do
		B(g, cf(x, 0, 11.6), { 0.95, 0.06, 4.6 }, { 0, 0.72, 0 }, OAK, { material = "Wood", shadow = true }) B(g, cf(x, 0, 11.6), { 0.12, 0.12, 4 }, { 0, 0.62, 0 }, INK, FLAT)
		for _, z in { 9.8, 13.4 } do B(g, O, { 0.7, 0.05, 0.1 }, { x, 0.025, z }, INK, FLAT) for _, s in { -1, 1 } do B(g, cf(x + s * 0.2, 0.35, z), { 0.06, 0.74, 0.08 }, { 0, 0, 0 }, INK, { collide = false, shadow = false, rz = s * 22 }) end end
		for k = 0, 3 do for _, s in { -1, 1 } do
			local z, tone = 9.95 + k * 1.1, (k + t + s) % 3 == 0 and K.red or hex("#59646B")
			local eats = (t == 1 and k == 1 and s == 1) or (t == 1 and k == 2 and s == -1) or (t == 2 and k == 2 and s == -1) or (t == 3 and (k == 1 and s == -1 or k == 2 and s == 1))
			if eats then guest(g, x + s * 0.66, z, s * 90, 0.7, tone) tray(g, cf(x + s * 0.24, 0.75, z, s * 90), (t + k) % 2 + 1) elseif not (t == 3 and k == 0 or t == 1 and k == 3) then F.chair(cf(x + s * 0.72, 0, z, s * 90 + math.sin(k * 3 + t) * 9), g, { color = tone }) end
		end end
		for _, z in { 10.4, 12.8 } do Cyl(g, cf(x, 0, z), 0.09, 0.16, { 0, 0.83, 0 }, hex("#CFE8F0"), { collide = false, shadow = false, t = 0.3, material = "Glass" }) for i = 0, 2 do F.ball(g, cf(x, 0, z, i * 120), 0.07, { 0, 0.97 + i * 0.02, 0.04 }, i == 0 and K.red or C.yellow, FLAT) end end
		for _, z in { 10, 11.6, 13.2 } do F.pendant(cf(x, 2.35, z), g, { d = 0.46, color = z == 11.6 and K.red or hex("#F3EEE2"), cable = 1.6, light = z == 11.6 and { 5.5, 1.5 } or nil }) end
	end
	-- a tray return, plants between inside and outside
	local T = cf(-9.6, 0, 15.2, -90) B(g, T, { 1, 1.7, 0.5 }, { 0, 0.85, 0 }, C.steel, { material = "Metal", shadow = true }) for i = 0, 3 do B(g, T, { 0.86, 0.26, 0.02 }, { 0, 0.4 + i * 0.36, 0.25 }, INK, FLAT) if i < 3 then tray(g, T * cf(0, 0.29 + i * 0.36, 0.2), 4, K.red) end end sign(T * cf(0, 1.82, 0), g, 0.9, 0.18, "Trays come home here", K.red, K.white)
	F.plant(cf(-25.3, 0, 15.2), g, { kind = "palm", h = 2.6, pot = K.white }) F.plant(cf(-21, 0, 15.3), g, { kind = "monstera", h = 1.6, pot = K.red })
	S.lamp(-12.3, 10.7, 5, 90, 6, 1.1, WARM, { h = RH, y = 3.5, w = 0.09, frame = BRASS }) S.fill(-21, 2.4, 11, 11, 0.95) S.fill(-14, 2.4, 9.5, 11, 0.8)
end

------------------------------------------------------------------ balcony: umbrellas, telescope, the best seat
do
	local g = G.Balcony
	-- the glass doors stand open, folded to the sides
	for _, s in { -1, 1 } do for k = 0, 1 do local at = cf(-17.5 + s * (2.83 - k * 0.1), 0, 16.72 + 0.04, 90) B(g, at, { 1.4, 2.9, 0.03 }, { 0, 1.47, 0 }, K.glass, { name = "Glass", material = "Glass", t = 0.75, shadow = false }) for _, y in { 0.06, 2.9 } do B(g, at, { 1.4, 0.08, 0.05 }, { 0, y, 0 }, K.dark, FLAT) end for _, q in { -1, 1 } do B(g, at, { 0.06, 2.9, 0.05 }, { q * 0.7, 1.47, 0 }, K.dark, FLAT) end end end
	for z = 16.2, 21.8, 0.46 do B(g, O, { 16.9, 0.004, 0.014 }, { -17.5, -0.007, z }, hex("#7C5532"), FLAT) end
	local function umbrella(x, z, tone, open)
		local at = cf(x, 0, z)
		Cyl(g, at, 0.6, 0.08, { 0, 0.04, 0 }, hex("#8A9099"), { collide = true, shadow = false }) Cyl(g, at, 0.045, 2.6, { 0, 1.3, 0 }, OAK, WOOD)
		for i = 0, 7 do -- eight cloth fields and their hanging edge
			local a = at * cf(0, 2.62, 0, i * 45)
			local c = i % 2 == 0 and tone or K.white
			for _, q in { -1, 1 } do kit.part({ class = "WedgePart", name = "Cloth", size = { 0.02, 0.585, 1.47 }, cf = a * cf(0, 0, 0, 0, 17) * cf(q * 0.2925, 0, 0.735, 0, 0, q * -90), color = c, material = "Fabric", collide = false, parent = g }) end
			B(g, a, { 1.17, 0.15, 0.015 }, { 0, -0.5, 1.4 }, c, CLOTH)
		end
		F.ball(g, at, 0.09, { 0, 2.68, 0 }, BRASS, METAL)
	end
	for i, q in { { -22.6, 19.2, K.red }, { -12.6, 18.7, K.red }, { -17.4, 20.3, hex("#E0A32E") } } do
		umbrella(q[1], q[2], q[3])
		Cyl(g, cf(q[1], 0, q[2]), 1.15, 0.04, { 0, 0.72, 0 }, K.white, { collide = true, shadow = true }) for k = 0, 2 do local a = cf(q[1], 0, q[2], k * 120 + i * 30) F.chair(a * cf(0, 0, 0.98), g, { color = i == 3 and hex("#59646B") or K.red }) end
		Cyl(g, cf(q[1] + 0.3, 0, q[2]), 0.07, 0.13, { 0, 0.805, 0 }, hex("#F2B632"), { collide = false, shadow = false, t = 0.2, material = "Glass" }) F.leberkaessemmel(cf(q[1] - 0.3, 0.74, q[2] + 0.15, 30), g)
	end
	-- flower boxes in red and white along the rail
	for i, x in { -24.6, -20.6, -14.4, -10.4 } do B(g, O, { 1.7, 0.26, 0.24 }, { x, 0.92, 21.72 }, WALNUT, { collide = false, shadow = false, material = "Wood" }) for k = 0, 8 do F.oval(g, O, { 0.24, 0.22, 0.26 }, { x - 0.74 + k * 0.185, 1.08, 21.7 + (k % 2) * 0.05 }, k % 2 == 0 and C.leaf or C.leaf2) F.ball(g, O, 0.12, { x - 0.76 + k * 0.19, 1.19 + (k % 3) * 0.02, 21.66 + (k % 2) * 0.08 }, k % 3 == 2 and K.white or K.red, FLAT) end end
	-- telescope
	local T = cf(-15.4, 0, 21.1, 12) for i = 0, 2 do B(g, T * cf(0, 1.0, 0, i * 120) * cf(0, 0, 0, 0, -16), { 0.045, 1.08, 0.045 }, { 0, -0.52, 0 }, OAK, WOOD) end Cyl(g, T, 0.12, 0.1, { 0, 1.02, 0 }, INK, METAL)
	local pen = R.on(g, T * cf(0, 1.2, 0, 0, -10)) pen.rod("Tube", { 0, 0, -0.4 }, { 0, 0, 0.5 }, 0.13, K.white) pen.rod("Tube", { 0, 0, 0.5 }, { 0, 0, 0.62 }, 0.16, K.red) pen.rod("Tube", { 0, 0, 0.62 }, { 0, 0, 0.625 }, 0.13, hex("#7FB9CE"), "Glass") pen.rod("Tube", { 0, 0, -0.56 }, { 0, 0, -0.4 }, 0.07, INK) pen.rod("Ring", { 0, 0, -0.1 }, { 0, 0, -0.06 }, 0.15, BRASS, "Metal") pen.rod("Finder", { 0.03, 0.11, -0.25 }, { 0.03, 0.11, 0.1 }, 0.04, INK) sign(T * cf(0.0, 0.62, -0.27, 180), g, 0.5, 0.2, "Free. No coins, no emails.", CREAM, INK, { depth = 0.015 }) B(g, T, { 0.05, 0.05, 0.3 }, { 0, 0.62, -0.13 }, OAK, WOOD)
	-- "The view": a round bench on a small platform in the corner, brass plate
	local V = cf(-24.6, 0, 17.4, 0)
	B(g, V, { 2.3, 0.1, 1.5 }, { 0, 0.05, 0.2 }, OAK, { material = "Wood", shadow = true }) for _, s in { -1, 1 } do B(g, V, { 0.09, 0.62, 0.8 }, { s * 0.82, 0.42, 0.1 }, WALNUT, { material = "Wood", shadow = true }) B(g, V, { 0.14, 0.05, 0.86 }, { s * 0.82, 0.75, 0.1 }, OAK, WOOD) end
	for i = 0, 4 do B(g, V, { 1.56, 0.03, 0.11 }, { 0, 0.5, -0.18 + i * 0.13 }, OAK, { material = "Wood", collide = i == 2, shadow = false }) B(g, V * cf(0, 0.62 + i * 0.13, -0.3 - i * 0.035, 0, -14), { 1.56, 0.1, 0.03 }, { 0, 0, 0 }, OAK, { material = "Wood", collide = i == 1, shadow = false }) end
	for _, s in { -1, 1 } do B(g, V, { 0.68, 0.09, 0.56 }, { s * 0.37, 0.56, 0.1 }, K.red, CLOTH) end sign(V * cf(0, 1.2, -0.405, 0, -14), g, 0.62, 0.14, "The view", BRASS, INK, { depth = 0.02 }) B(g, V, { 0.06, 0.3, 0.02 }, { 0, 1.15, -0.44 }, OAK, { collide = false, shadow = false, material = "Wood", rx = -14 }) F.floorLamp(cf(-25.5, 0, 16.6, 20), g)
	 F.plant(cf(-10.6, 0, 16.9), g, { kind = "monstera", h = 1.3, pot = K.red })
	-- string of warm lamps under the open sky
	local rope = R.on(g, O) local pts = {} for i = 0, 8 do table.insert(pts, { -25.7 + i * 2.05, i % 2 == 0 and 3.1 or 2.72, 21.7 }) end rope.tube("LampRope", pts, 0.02, INK, "SmoothPlastic", 2) for i, p in pts do F.ball(g, O, 0.12, { p[1], p[2] - 0.07, p[3] }, hex("#FFE2AE"), NEON) if i % 2 == 1 then Cyl(g, O, 0.05, 2, { p[1], 2.1, p[3] }, INK, METAL) end end
end

------------------------------------------------------------------ Lehrwerkstätte and exam room
do
	local g = G.Exam
	-- workbenches with tools on the wall to the project room, one under the window
	for i, z in { -5.6, -2.0 } do U.workbench(cf(-15.5, 0, z, -90), g, 2.8) end
	U.workbench(cf(-22.6, 0, -7.35), g, 2.6, { peg = false }) U.workbench(cf(-18.6, 0, -7.35), g, 2.6, { peg = false })
	for i, x in { -22.6, -18.6 } do local V = cf(x + 0.8, 0.905, -7.1) B(g, V, { 0.16, 0.14, 0.2 }, { 0, 0.07, 0 }, hex("#2C5C93"), FLAT) for _, s in { -1, 1 } do B(g, V, { 0.2, 0.07, 0.04 }, { 0, 0.17, s * 0.045 }, C.steel, METAL) end Cyl(g, V * cf(0, 0.1, 0.18, 0, 90), 0.03, 0.2, { 0, 0, 0 }, C.steel, METAL) B(g, V, { 0.24, 0.02, 0.02 }, { 0, 0.1, 0.28 }, C.steel, METAL) end
	for i, x in { -23.2, -21.6, -18.2 } do F.barStool(cf(x, 0, -6.4), g, i == 2 and K.red or INK) end
	sign(cf(-15.09, 3.2, -3.4, -90), g, 3.4, 0.42, "Lehrwerkstätte", CREAM, INK, { depth = 0.02 }) sign(cf(-15.09, 2.8, -3.4, -90), g, 3.4, 0.2, "Measure twice, cut once, cry never.", CREAM, K.red, { depth = 0.02 })
	-- the exam table: green cloth, three empty chairs, water, name plates, a clock that is too loud
	local E = cf(-19.9, 0, -4.1)
	B(g, E, { 4.0, 0.05, 0.9 }, { 0, 0.75, 0 }, WALNUT, { material = "Wood", shadow = true }) B(g, E, { 4.02, 0.62, 0.02 }, { 0, 0.46, 0.45 }, hex("#1F5C46"), { material = "Fabric", shadow = true, collide = true }) B(g, E, { 4.02, 0.012, 0.92 }, { 0, 0.782, 0 }, hex("#24694F"), CLOTH) for i = 0, 12 do B(g, E, { 0.03, 0.6, 0.012 }, { -1.92 + i * 0.32, 0.46, 0.465 }, hex("#1A4D3B"), CLOTH) end for _, s in { -1, 1 } do B(g, E, { 0.06, 0.72, 0.8 }, { s * 1.9, 0.36, 0 }, WALNUT2, { material = "Wood", shadow = false }) end
	for i, q in { { "Strict", hex("#C9D6E2") }, { "Very strict", hex("#F1DDB0") }, { "Has a question", hex("#F3C1C9") } } do
		local P = E * cf(-1.3 + (i - 1) * 1.3, 0.79, 0)
		F.armchair(E * cf(-1.3 + (i - 1) * 1.3, 0, -0.95), g, { color = i == 2 and hex("#8C2437") or hex("#5C3A2A") })
		sign(P * cf(0, 0.06, 0.32, 0, -14), g, 0.5, 0.13, q[1], K.white, INK, { depth = 0.02 }) sheets(g, P * cf(-0.05, 0, 0.02, 180 + i * 6), 4 + i * 2, i) Cyl(g, P, 0.07, 0.13, { 0.3, 0.065, 0.05 }, hex("#CFE8F0"), { collide = false, shadow = false, t = 0.35, material = "Glass" }) B(g, P, { 0.012, 0.012, 0.15 }, { 0.12, 0.008, 0.05 }, K.red, { collide = false, shadow = false, ry = 15 })
	end
	bell(g, E * cf(0.66, 0.79, 0.2)) B(g, E, { 0.26, 0.2, 0.2 }, { -0.65, 0.89, 0.05 }, hex("#D9DEE4"), FLAT) sign(E * cf(-0.65, 0.89, 0.155), g, 0.24, 0.1, "Questions", K.white, K.red, { depth = 0.01 })
	-- the table for you: a pen on a chain
	local P = cf(-19.9, 0, -1.45) F.table(P, g, { w = 0.9, d = 0.6, h = 0.78, top = OAK }) sheets(g, P * cf(-0.08, 0.78, 0.02), 5, 2, 0.008) sign(P * cf(-0.08, 0.823, 0.02, 0, -90), g, 0.18, 0.26, "Exam", PAPER, INK, { depth = 0.004, size = 0.3 })
	local chain = {} for i = 0, 6 do table.insert(chain, { 0.36 - i * 0.03, 0.8 + (i == 0 and 0.02 or 0.005), -0.2 + math.sin(i * 1.1) * 0.05 + i * 0.045 }) end R.on(g, P).tube("Chain", chain, 0.012, BRASS, "Metal", 2) Cyl(g, P, 0.05, 0.03, { 0.36, 0.795, -0.2 }, BRASS, METAL) R.on(g, P).rod("Pen", { 0.17, 0.8, 0.06 }, { 0.13, 0.81, 0.22 }, 0.02, K.red) F.chair(P * cf(-0.75, 0, 0.55, 40), g, { color = K.red })
	-- the wall behind them does not smile either: window left and right, clock in the west
	clock(g, cf(-15.08, 3.45, 1.9, -90), 0.62, 10, 4) sign(cf(-15.09, 2.85, 1.9, -90), g, 1.2, 0.22, "Quiet. Thinking.", K.red, K.white, { depth = 0.02 })
	F.whiteboard(cf(-25.82, 1.75, 2.45, 90), g, 1.5, 1.2, { { 0.06, 0.08, 0.88, 0.16, text = "Four years in five words", align = "Left" }, { 0.06, 0.3, 0.8, 0.12, text = "Coffee", align = "Left", bold = false }, { 0.06, 0.44, 0.8, 0.12, text = "Cables", align = "Left", bold = false }, { 0.06, 0.58, 0.8, 0.12, text = "Panic", align = "Left", bold = false }, { 0.06, 0.72, 0.8, 0.12, text = "Coffee. Works!", align = "Left", bold = false, color = K.red } })
	-- practice cabinet and a shelf with work of past years
	U.rack(cf(-25.3, 0, -6.9, 60), g, 4) F.shelf(cf(-25.5, 0, 0.9, 90), g, { w = 1.8, h = 1.8, levels = 4 })
	B(g, O, { 4.8, 0.01, 6.4 }, { -19.9, 0.006, -2.5 }, hex("#A9B7AE"), CLOTH) B(g, O, { 0.9, 0.012, 0.06 }, { -19.9, 0.008, 0.45 }, K.red, FLAT)
	S.lamp(-19.9, -3.2, 4, 0, 7.5, 1.5, DAY, { h = RH, y = 3.2, w = 0.1, frame = OAK }) S.lamp(-23.6, -2.5, 4, 90, 6, 1, DAY, { h = RH, y = 3.6, w = 0.08, frame = INK }) S.lamp(-16.8, -3, 5, 90, 6, 1.1, DAY, { h = RH, y = 3.4, w = 0.08, frame = INK }) S.fill(-20, 2.4, 0.6, 12, 1.1) S.fill(-20.5, 2.6, -5.2, 10, 0.9)
end

------------------------------------------------------------------ project room: map of towns that do not exist
do
	local g = G.Projects
	local T = cf(-10, 0, -2.9)
	B(g, T, { 4.2, 0.1, 2.5 }, { 0, 0.84, 0 }, WALNUT, { material = "Wood", shadow = true }) B(g, T, { 3.6, 0.74, 1.9 }, { 0, 0.4, 0 }, INK, { shadow = false }) B(g, T, { 4.22, 0.02, 2.52 }, { 0, 0.8, 0 }, hex("#FFD9A0"), NEON) for _, s in { -1, 1 } do for i = 0, 4 do B(g, T, { 0.62, 0.5, 0.02 }, { -1.4 + i * 0.7, 0.42, s * 0.955 }, hex("#2E333A"), FLAT) B(g, T, { 0.18, 0.02, 0.03 }, { -1.4 + i * 0.7, 0.58, s * 0.965 }, BRASS, METAL) end end
	local map = B(g, T, { 4.0, 0.02, 2.3 }, { 0, 0.9, 0 }, hex("#CFE0B4"), { collide = false, shadow = false, name = "TownMap" })
	local towns = { { "Kabelsalatingen", 0.17, 0.3 }, { "Bad Funkloch", 0.42, 0.2 }, { "Wackelkontakthausen", 0.27, 0.74 }, { "Neustartshausen", 0.53, 0.55 }, { "Musterstadt", 0.76, 0.72 }, { "Gipfelfunk", 0.66, 0.18 }, { "Mondscheinbach", 0.88, 0.4 } }
	local art = { { 0, 0, 1, 1, bg = hex("#D6E5BC") }, { 0.3, 0.02, 0.24, 0.32, bg = hex("#C3D8A2"), corner = 0.4 }, { 0.02, 0.55, 0.4, 0.42, bg = hex("#C3D8A2"), corner = 0.3 }, { 0.62, 0.52, 0.34, 0.42, bg = hex("#C9DCAA"), corner = 0.3 }, { 0.0, 0.42, 0.3, 0.05, bg = hex("#9CCBE0") }, { 0.28, 0.42, 0.04, 0.2, bg = hex("#9CCBE0") }, { 0.28, 0.6, 0.36, 0.05, bg = hex("#9CCBE0") }, { 0.6, 0.6, 0.04, 0.4, bg = hex("#9CCBE0") }, { 0.03, 0.03, 0.2, 0.09, text = "Projects", color = K.red, align = "Left" } }
	for i = 1, #towns do -- roads: dots from town to town
		local a, b = towns[i], towns[i % #towns + 1]
		for k = 1, 11 do table.insert(art, { a[2] + (b[2] - a[2]) * k / 12 - 0.003, a[3] + (b[3] - a[3]) * k / 12 - 0.005, 0.006, 0.01, bg = K.white, corner = 0.5 }) end
	end
	for _, t in towns do table.insert(art, { t[2] - 0.085, t[3] + 0.085, 0.17, 0.062, text = t[1], color = INK }) end
	F.draw(map, "Top", art)
	for i, t in towns do
		local P = T * cf((t[2] - 0.5) * 4, 0.91, (t[3] - 0.5) * 2.3)
		if i == 6 or i == 7 then for k = 0, 2 do for _, s in { -1, 1 } do local h = 0.3 - k * 0.07 kit.part({ class = "WedgePart", name = "Peak", size = { 0.16, h, 0.16 }, cf = P * cf(-0.16 + k * 0.17 + s * 0.08, h / 2, -0.12, s * -90), color = k == 0 and hex("#E9EEF2") or hex("#8FA9A4"), collide = false, shadow = false, parent = g }) end end end
		for k = 0, 4 do local h = 0.06 + (k * 3 + i) % 4 * 0.025 local q = P * cf(-0.16 + k * 0.08, 0, 0.03 + (k % 2) * 0.09) B(g, q, { 0.06, h, 0.06 }, { 0, h / 2, 0 }, ({ K.white, hex("#F1DDB0"), hex("#E9E3D8") })[(k + i) % 3 + 1], FLAT) B(g, q, { 0.066, 0.02, 0.066 }, { 0, h + 0.01, 0 }, ({ K.red, hex("#8C6B5C"), hex("#B0644B") })[(k * 2 + i) % 3 + 1], FLAT) end
		Cyl(g, P, 0.012, 0.42, { 0.2, 0.21, 0 }, C.steel, METAL) F.ball(g, P, 0.075, { 0.2, 0.44, 0 }, i == 5 and K.green or K.red, NEON)
	end
	-- lamp over the table: a long frame of oak
	B(G.Ceiling, T, { 3.6, 0.08, 1.4 }, { 0, 3.25, 0 }, OAK, { collide = false, shadow = false, material = "Wood" }) local l = B(G.Ceiling, T, { 3.4, 0.03, 1.2 }, { 0, 3.2, 0 }, hex("#FFF4E0"), NEON) kit.beam(l, { range = 5.5, brightness = 2, angle = 130, color = hex("#FFF0D6") }) for _, s in { -1, 1 } do Cyl(G.Ceiling, T, 0.015, 0.95, { s * 1.5, 3.74, 0 }, INK, FLAT) end
	-- wall of sticky notes and strings
	local W = cf(-10, 0, -7.84)
	B(g, W, { 9.6, 3.0, 0.03 }, { 0, 1.95, 0.015 }, hex("#B98A5C"), { collide = false, shadow = false, material = "Fabric", name = "CorkWall" }) for _, s in { -1, 1 } do B(g, W, { 9.7, 0.05, 0.05 }, { 0, 1.95 + s * 1.5, 0.025 }, INK, FLAT) end
	sign(W * cf(0, 3.72, 0.015), g, 5.6, 0.32, "The plan. (Do not pull the red string.)", CREAM, INK, { depth = 0.02 })
	local notes = { "Call the mayor", "Cable: longer", "Why?", "Because.", "Ask Trudi", "Drill hole here", "Not here!", "Budget ???", "Cat allergy", "Second lift", "No signal", "Jause 9:00", "Test it", "Test again", "Who has the key?", "Bring cake", "Snow in May", "Paint: red", "Desk 80 cm", "81 cm.", "Do not blink", "Reboot", "Works!", "Why?" }
	local pins = {}
	for i, text in notes do
		local c, r = (i - 1) % 8, (i - 1) // 8
		local x, y = -4.0 + c * 1.14 + math.sin(i * 7) * 0.2, 2.98 - r * 0.92 + math.cos(i * 5) * 0.16
		local n = B(g, W * cf(x, y, 0.045, 0, 0, math.sin(i * 11) * 9), { 0.42, 0.42, 0.012 }, { 0, 0, 0 }, ({ hex("#FFE66B"), hex("#FFB3C1"), hex("#A8E0B4"), hex("#9ED3F0"), hex("#FFC98A") })[(i * 3) % 5 + 1], { collide = false, shadow = false, name = "Note" })
		F.draw(n, "Back", { { 0.08, 0.2, 0.84, 0.6, text = text } }, false, 30) F.ball(g, W, 0.05, { x, y + 0.17, 0.065 }, K.red, FLAT) pins[i] = { x, y + 0.17, 0.075 }
	end
	local pen = R.on(g, W) for _, q in { { 1, 10 }, { 10, 4 }, { 4, 13 }, { 13, 7 }, { 7, 23 }, { 23, 16 }, { 2, 19 }, { 19, 12 }, { 12, 6 } } do pen.rod("String", pins[q[1]], pins[q[2]], 0.012, K.red) end
	for i, q in { { -2.9, 1.0 }, { 2.4, 1.05 } } do framed(g, W * cf(q[1], q[2] + 0.02, 0.035, 0, 0, i * 3 - 4), 0.8, 0.5, K.white, { { 0, 0, 1, 1, bg = hex("#DCEBF5") }, { 0.1, 0.55, 0.8, 0.05, bg = hex("#2C5C93") }, { 0.16, 0.6, 0.04, 0.26, bg = hex("#2C5C93") }, { 0.8, 0.6, 0.04, 0.26, bg = hex("#2C5C93") }, { 0.24, 0.2, 0.22, 0.28, bg = hex("#2C5C93") }, { 0.54, 0.2, 0.22, 0.28, bg = hex("#2C5C93") } }) end
	-- rolls of plans, a ladder of helmets, a model of a desk
	local Q = cf(-14.55, 0, -4.6, 90) B(g, Q, { 2.6, 0.9, 0.5 }, { 0, 0.45, 0 }, K.white, { shadow = true }) B(g, Q, { 2.64, 0.04, 0.54 }, { 0, 0.91, 0 }, OAK, WOOD) for i = 0, 8 do R.on(g, Q).rod("Plan", { -1.15 + (i % 5) * 0.1, 0.975 + i // 5 * 0.08, -0.22 }, { -1.1 + (i % 5) * 0.1, 0.975 + i // 5 * 0.08, 0.26 }, 0.085, i % 3 == 0 and hex("#BFD9EA") or PAPER) end for i, c in { K.red, K.white, C.yellow } do U.helmet(Q * cf(-0.2 + i * 0.36, 0.93, 0), g, c) end
	F.plant(cf(-13.8, 0, 2.4), g, { kind = "monstera", h = 1.7, pot = K.white })
	F.officeDesk(cf(-5.65, 0, -3.4, -90), g, { w = 1.8, monitors = 2, style = 1, accent = K.red, chair = hex("#4A515C") })
	F.whiteboard(cf(-5.08, 1.75, 1.2, -90), g, 2.4, 1.3, { { 0.05, 0.07, 0.6, 0.14, text = "Next project", align = "Left", color = K.red }, { 0.05, 0.3, 0.5, 0.1, text = "1. Pick a town", align = "Left", bold = false }, { 0.05, 0.44, 0.5, 0.1, text = "2. Pack the van", align = "Left", bold = false }, { 0.05, 0.58, 0.5, 0.1, text = "3. Go back, tape measure", align = "Left", bold = false }, { 0.05, 0.72, 0.5, 0.1, text = "4. Done. Cake.", align = "Left", bold = false }, { 0.64, 0.3, 0.28, 0.44, bg = K.red, corner = 0.1 }, { 0.68, 0.36, 0.2, 0.14, bg = hex("#BFE3F0") }, { 0.67, 0.7, 0.07, 0.12, bg = INK, corner = 0.5 }, { 0.82, 0.7, 0.07, 0.12, bg = INK, corner = 0.5 } })
	for _, s in { -1, 1 } do S.spot(-10 + s * 2.6, -4.6, -10 + s * 2.4, 1.9, -7.8, 6, 1.8, { y = 3.95, ceiling = RH, angle = 80 }) end S.fill(-10, 2.5, 0, 11, 1.15)
end

------------------------------------------------------------------ station The Big Pitch: a stage in the board room
do
	local g = kit.group("BigPitchSet", G.BoardRoom)
	local W = cf(10.25, 0, -7.85)
	B(g, W, { 10.3, RH - 0.02, 0.02 }, { 0, RH / 2, 0.01 }, hex("#3A0F1C"), FLAT) B(g, W, { 7.0, 3.7, 0.03 }, { 0, 2.02, 0.02 }, hex("#1B1F26"), FLAT) for _, s in { -1, 1 } do B(g, W, { 7.1, 0.05, 0.04 }, { 0, 2.02 + s * 1.86, 0.025 }, BRASS, METAL) B(g, W, { 0.05, 3.76, 0.04 }, { s * 3.53, 2.02, 0.025 }, BRASS, METAL) end
	for _, q in { { 5.08, 90 }, { 15.42, -90 } } do local A = cf(q[1], 0, -2.25, q[2]) B(g, A, { 11.2, RH, 0.008 }, { 0, RH / 2, 0.004 }, hex("#6B1A2E"), FLAT) B(g, A, { 11.2, 0.95, 0.02 }, { 0, 0.48, 0.01 }, WALNUT, WOOD) B(g, A, { 11.2, 0.03, 0.04 }, { 0, 0.97, 0.02 }, BRASS, METAL) end
	-- low stage with a lit edge
	S.slab(5.1, -7.82, 15.4, -4.9, 0.08, 0.08, hex("#A8774A"), "WoodPlanks", { name = "StageFloor", parent = g }) B(g, O, { 10.3, 0.03, 0.03 }, { 10.25, 0.05, -4.885 }, hex("#FFD9A0"), NEON) for i = 0, 9 do B(g, O, { 10.3, 0.003, 0.012 }, { 10.25, 0.081, -7.6 + i * 0.29 }, hex("#8A5F3A"), FLAT) end
	-- curtains in folds, gathered with a golden band
	for _, s in { -1, 1 } do for i = 0, 7 do local x, z = s * (3.85 + i * 0.17), 0.32 + (i % 2) * 0.13 Cyl(g, W, 0.24, 4.0, { x, 2.1, z }, i % 2 == 0 and hex("#A3122F") or hex("#7E0E25"), { collide = false, shadow = false, material = "Fabric" }) end B(g, W, { 1.4, 0.07, 0.42 }, { s * 4.42, 1.35, 0.38 }, BRASS, CLOTH) for i = 0, 2 do F.ball(g, W, 0.1, { s * 3.75, 1.3 - i * 0.09, 0.55 }, BRASS, FLAT) end
		for i = 0, 7 do local x, z = s * (4.0 + i * 0.155), 1.5 + (i % 2) * 0.1 if i > 1 then Cyl(g, W, 0.2, 4.0, { x, 2.1, z }, i % 2 == 0 and hex("#8D1029") or hex("#6E0B1F"), { collide = false, shadow = false, material = "Fabric" }) end end
	end
	-- lectern and a tall plant at the sides, out of the picture
	local L = cf(14.2, 0.08, -5.5, -20) B(g, L, { 0.6, 1.05, 0.4 }, { 0, 0.52, 0 }, WALNUT, { material = "Wood", shadow = true }) B(g, L, { 0.7, 0.04, 0.5 }, { 0, 1.1, 0 }, WALNUT2, { collide = false, shadow = false, material = "Wood", rx = -14 }) logo.mark(L * cf(0, 0.62, 0.21), 0.3, g, { depth = 0.02 }) R.on(g, L).tube("Mic", { { 0.2, 1.1, -0.1 }, { 0.2, 1.35, -0.12 }, { 0.12, 1.48, -0.18 } }, 0.02, INK, "SmoothPlastic", 3) F.ball(g, L, 0.06, { 0.11, 1.5, -0.19 }, INK, FLAT)
	-- foot lights and rig in front of the stage
	U.truss(G.Ceiling, { 5.3, 3.85, -3.6 }, { 15.2, 3.85, -3.6 }, 0.22, hex("#3A4048")) for _, x in { 6, 14.5 } do Cyl(G.Ceiling, O, 0.03, 0.4, { x, 4.0, -3.6 }, INK, FLAT) Cyl(G.Ceiling, O, 0.03, 0.4, { x, 4.0, -3.49 }, INK, FLAT) end for i, x in { 6.4, 8.7, 11.8, 14.1 } do U.stageLight(x, 3.76, -3.6, { 10.25 + (x - 10.25) * 0.55, 1.6, -7.7 }, G.Ceiling, i % 2 == 0 and hex("#FFE3BD") or hex("#FFD0C0"), { angle = 60, range = 8, brightness = 2 }) end
	-- five empty seats of the board, water, a sign that says which slide is the last one
	for i = 0, 4 do F.armchair(cf(6.6 + i * 1.82 + (i > 2 and 0.0 or 0), 0, 0.6, 180), g, { color = i == 2 and hex("#8C2437") or hex("#3D444D") }) end
	F.table(cf(6.0, 0, -1.3), g, { w = 0.6, d = 0.5, h = 0.76, top = WALNUT }) F.bottle(cf(6, 0.76, -1.3), g, C.sky) sheets(g, cf(6.1, 0.76, -1.2), 5, 3) sign(cf(5.09, 1.9, -1.2, 90), g, 1.9, 0.9, "Twelve slides. Nobody has ever asked for a thirteenth.", hex("#5E1626"), hex("#F6DFA6"), { depth = 0.03 })
	F.plant(cf(14.9, 0, 2.7), g, { kind = "palm", h = 2.2, pot = BRASS }) U.slats(g, cf(15.42, 0, -0.8, -90), 6.6, 0.05, 4.1, 0.16, 0.03)
	S.lamp(10.25, 1.4, 5, 0, 6, 1.1, WARM, { h = RH, y = 3.4, w = 0.09, frame = BRASS }) S.fill(10.25, 2.6, -0.8, 11, 1.1)
end

------------------------------------------------------------------ station World Routes: planetarium
do
	local g = kit.group("WorldRoutesSet", G.Planetarium)
	local W = cf(20.75, 0, -7.85)
	B(g, W, { 10.3, RH, 0.015 }, { 0, RH / 2, 0.008 }, NIGHT, FLAT) for i = 0, 5 do B(g, W, { 10.3, 0.36, 0.017 + i * 0.001 }, { 0, 0.18 + i * 0.36, 0.009 }, NIGHT:Lerp(hex("#3A3F8C"), 0.55 - i * 0.09), FLAT) end
	for _, s in { -1, 1 } do local A = cf(s == 1 and 25.845 or 15.58, 0, -2.25, -s * 90) B(g, A, { 11.2, RH, 0.01 }, { 0, RH / 2, 0.005 }, NIGHT, FLAT) B(g, A, { 11.2, 0.9, 0.014 }, { 0, 0.45, 0.007 }, NIGHT2, FLAT) end B(g, cf(17.2, 0, 3.32, 180), { 3.2, RH - 0.02, 0.01 }, { 0, RH / 2, 0 }, NIGHT, FLAT) B(g, cf(24.3, 0, 3.32, 180), { 3.2, RH - 0.02, 0.01 }, { 0, RH / 2, 0 }, NIGHT, FLAT)
	-- stars: many small, some big, never in the same place twice
	local rnd = R.random(77)
	for i = 1, 76 do local d = ({ 0.018, 0.024, 0.032, 0.05 })[i % 11 == 0 and 4 or i % 3 + 1] F.ball(g, W, d, { rnd(-5.05, 5.05), rnd(0.35, 4.1), 0.03 }, i % 5 == 0 and hex("#FFE9C0") or hex("#E9F1FF"), NEON) end
	for i = 1, 56 do local s = i % 2 == 0 and 1 or -1 F.ball(g, O, rnd(0.02, 0.05), { s == 1 and 25.82 or 15.61, rnd(0.9, 4.1), rnd(-7.6, 3.1) }, i % 4 == 0 and hex("#FFE9C0") or hex("#E9F1FF"), NEON) end
	for i = 1, 44 do F.ball(G.Ceiling, O, rnd(0.02, 0.05), { rnd(15.8, 25.7), RH - 0.01, rnd(-7.6, 3.1) }, i % 4 == 0 and hex("#FFE9C0") or hex("#E9F1FF"), NEON) end
	-- milky way in soft flat clouds, a big moon in the corner
	for i = 0, 9 do local x = -4.4 + i * 0.95 F.oval(g, W * cf(x, 1.2 + i * 0.27 + math.sin(i * 2) * 0.15, 0.022, 0, 0, 16 + math.sin(i) * 10), { 1.9, 0.62 + (i % 3) * 0.18, 0.014 }, { 0, 0, 0 }, i % 2 == 0 and hex("#4C5BB8") or hex("#6A4FA8"), { t = 0.55 }) end
	Cyl(g, W * cf(-4.35, 3.35, 0.03, 0, 90), 0.95, 0.03, { 0, 0, 0 }, hex("#FFF3D0"), NEON) Cyl(g, W * cf(-4.12, 3.45, 0.034, 0, 90), 0.86, 0.03, { 0, 0, 0 }, NIGHT, FLAT)
	-- constellations of this company on the side walls: coffee mug, wrench
	local function stars(at, pts, lines) local pen = R.on(g, at) for _, p in pts do F.ball(g, at, 0.09, { p[1], p[2], 0.03 }, K.white, NEON) end for _, l in lines do pen.rod("Line", { pts[l[1]][1], pts[l[1]][2], 0.02 }, { pts[l[2]][1], pts[l[2]][2], 0.02 }, 0.012, hex("#7C93D9"), "Neon") end end
	stars(cf(15.6, 0, -2.6, 90), { { -0.6, 2.9 }, { 0.5, 2.95 }, { 0.4, 1.8 }, { -0.5, 1.75 }, { 1.0, 2.7 }, { 0.95, 2.1 } }, { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 }, { 2, 5 }, { 5, 6 }, { 6, 3 } }) sign(cf(15.6, 1.4, -2.6, 90), g, 1.6, 0.17, "The Great Coffee Mug", NIGHT, hex("#A9BCF2"), { depth = 0.01 })
	stars(cf(25.83, 0, -2.6, -90), { { -1.1, 1.8 }, { 0.3, 2.6 }, { 0.5, 3.1 }, { 1.0, 3.0 }, { 0.9, 2.5 }, { 0.6, 2.35 } }, { { 1, 2 }, { 2, 3 }, { 4, 5 }, { 5, 6 }, { 2, 6 } }) sign(cf(25.83, 1.4, -2.6, -90), g, 1.6, 0.17, "The Lost 10 mm Wrench", NIGHT, hex("#A9BCF2"), { depth = 0.01 })
	-- planets on wires at the sides
	for i, q in { { 16.5, 2.9, -5.6, 0.7, hex("#D98A4A") }, { 25.1, 3.0, -5.4, 0.56, hex("#5FA3D9") }, { 25.0, 1.7, -6.6, 0.34, hex("#C9543F") }, { 16.3, 1.6, -6.7, 0.42, hex("#E3C98A") } } do
		F.ball(g, O, q[4], { q[1], q[2], q[3] }, q[5], { collide = false, shadow = false }) Cyl(g, O, 0.008, RH - q[2], { q[1], (RH + q[2]) / 2, q[3] }, hex("#59669C"), FLAT)
		if i == 1 then Cyl(g, cf(q[1], q[2], q[3], 0, 14, 10), 1.25, 0.012, { 0, 0, 0 }, hex("#F1D9A8"), { collide = false, shadow = false, t = 0.25 }) Cyl(g, cf(q[1], q[2], q[3], 0, 14, 10), 0.98, 0.014, { 0, 0, 0 }, hex("#B98A5C"), { collide = false, shadow = false, t = 0.2 }) elseif i == 2 then for k = 0, 3 do F.oval(g, cf(q[1], q[2], q[3], k * 90 + 20), { 0.22, 0.2, 0.08 }, { 0, 0.05 * (k % 2), 0.25 }, C.leaf2) end end
	end
	-- glowing ring on the floor, round seats to look up
	for i = 0, 23 do local a = cf(20.75, 0, -1.4, i * 15) B(g, a, { 0.58, 0.012, 0.04 }, { 0, 0.008, 2.2 }, hex("#6F8BFF"), NEON) end
	F.pouf(cf(17.1, 0, 0.6), g, 0.8, 0.42, hex("#4153A8")) F.pouf(cf(17.4, 0, 1.8), g, 0.6, 0.38, hex("#E0A32E")) F.pouf(cf(24.4, 0, 0.8), g, 0.8, 0.42, hex("#4153A8")) F.pouf(cf(24.2, 0, 2.1), g, 0.6, 0.38, K.red) S.fill(20.75, 2.2, -5.4, 8, 0.9, hex("#8FA4FF")) S.fill(20.75, 2.4, 0.6, 8, 0.8, hex("#A9B8FF"))
end

------------------------------------------------------------------ the big office
do
	local g = G.Office
	-- carpet with the mark in front of the door, a round one around the globe
	B(g, O, { 3.1, 0.014, 3.6 }, { 11.0, 0.007, 15.5 }, hex("#E9E3D6"), CLOTH) B(g, O, { 2.9, 0.018, 3.4 }, { 11.0, 0.009, 15.5 }, hex("#2B3038"), CLOTH) logo.mark(cf(11.0, 0.012, 15.5, -90, -90), 1.8, g, { depth = 0.016 })
	Cyl(g, cf(GLOBE[1], 0, GLOBE[2]), 5.6, 0.012, { 0, 0.006, 0 }, hex("#23407A"), CLOTH) Cyl(g, cf(GLOBE[1], 0, GLOBE[2]), 5.2, 0.014, { 0, 0.007, 0 }, hex("#1C3363"), CLOTH) Cyl(g, cf(GLOBE[1], 0, GLOBE[2]), 3.9, 0.016, { 0, 0.008, 0 }, BRASS, CLOTH) Cyl(g, cf(GLOBE[1], 0, GLOBE[2]), 3.82, 0.018, { 0, 0.009, 0 }, hex("#1C3363"), CLOTH)
	-- ceiling: oak coffer with a light ring above the globe
	for i = 0, 23 do local a = cf(GLOBE[1], OH - 0.18, GLOBE[2], i * 15) B(G.Ceiling, a, { 0.62, 0.07, 0.09 }, { 0, 0, 2.3 }, hex("#FFF0D2"), NEON) B(G.Ceiling, a, { 0.68, 0.22, 0.06 }, { 0, 0.05, 2.39 }, OAK, WOOD) end
	for x = 9.7, 25.6, 0.9 do for _, q in { { 6.2, 11.6 }, { 17.2, 21.9 } } do B(G.Ceiling, O, { 0.07, 0.14, q[2] - q[1] }, { x, OH - 0.07, (q[1] + q[2]) / 2 }, OAK, WOOD) end end
	for i = 0, 3 do local a = i * 90 + 45 S.spot(GLOBE[1] + 3.3 * math.sin(math.rad(a)), GLOBE[2] + 3.3 * math.cos(math.rad(a)), GLOBE[1], 1.8, GLOBE[2], 7, 1.5, { y = 4.7, ceiling = OH, angle = 55, shadows = i == 0 }) end
	S.fill(12.5, 3, 18.5, 14, 1.15) S.fill(21, 3, 10, 14, 1.1) S.fill(21.5, 3, 19, 13, 0.9) S.fill(12, 3, 9.5, 12, 0.9)
	-- desk: a slab of walnut on brass, one line of red
	local D = cf(22.6, 0, 17.2, 90) -- the famous person sits at local +Z and looks at the globe
	B(g, D, { 3.4, 0.09, 1.25 }, { 0, 0.77, 0 }, WALNUT, { material = "Wood", shadow = true }) B(g, D, { 3.42, 0.015, 1.27 }, { 0, 0.72, 0 }, BRASS, METAL) B(g, D, { 3.0, 0.5, 0.04 }, { 0, 0.44, -0.4 }, WALNUT2, { material = "Wood", shadow = false }) for i = -8, 8 do B(g, D, { 0.09, 0.5, 0.03 }, { i * 0.175, 0.44, -0.43 }, WALNUT, WOOD) end B(g, D, { 3.0, 0.02, 0.05 }, { 0, 0.18, -0.42 }, K.red, NEON)
	for _, s in { -1, 1 } do B(g, D, { 0.6, 0.66, 0.95 }, { s * 1.25, 0.36, 0 }, WALNUT2, { material = "Wood", shadow = false }) for i = 0, 2 do B(g, D, { 0.52, 0.18, 0.02 }, { s * 1.25, 0.16 + i * 0.2, 0.48 }, WALNUT, WOOD) B(g, D, { 0.16, 0.02, 0.03 }, { s * 1.25, 0.18 + i * 0.2, 0.5 }, BRASS, METAL) end end
	B(g, D, { 0.95, 0.008, 0.55 }, { 0, 0.819, 0.22 }, hex("#24443A"), FLAT) sheets(g, D * cf(0.05, 0.823, 0.2), 3, 1, 0.006) R.on(g, D).rod("GoldPen", { 0.24, 0.845, 0.12 }, { 0.2, 0.845, 0.3 }, 0.02, BRASS, "Metal") F.laptop(D * cf(-0.72, 0.815, 0.12, 14), g) R.mug(D * cf(0.72, 0.815, 0.1), g, K.red) sheets(g, D * cf(1.25, 0.815, -0.1, 8), 12, 4, 0.02) F.plant(D * cf(-1.42, 0.815, -0.35), g, { kind = "small", h = 0.34, pot = K.white })
	sign(D * cf(0, 0.89, -0.45, 180, -12), g, 0.8, 0.15, "The boss: you?", BRASS, INK, { depth = 0.02 }) F.cheapBeans(D * cf(1.0, 0.815, -0.42, 170), g)
	do local L = D * cf(-1.05, 0.815, -0.32) Cyl(g, L, 0.2, 0.03, { 0, 0.015, 0 }, BRASS, METAL) Cyl(g, L, 0.025, 0.4, { 0, 0.22, 0 }, BRASS, METAL) F.oval(g, L, { 0.4, 0.18, 0.2 }, { 0, 0.44, 0.03 }, hex("#1F7A55"), { material = "Glass" }) B(g, L, { 0.36, 0.012, 0.16 }, { 0, 0.405, 0.03 }, hex("#FFE2AE"), NEON) end
	-- the famous chair: high, red leather, brass buttons, a small crown of oak
	local X = D * cf(0, 0, 1.25)
	for i = 0, 4 do B(g, X * cf(0, 0, 0, i * 72), { 0.07, 0.05, 0.42 }, { 0, 0.09, 0.2 }, BRASS, METAL) F.ball(g, X * cf(0, 0, 0, i * 72), 0.07, { 0, 0.035, 0.39 }, INK, FLAT) end Cyl(g, X, 0.09, 0.3, { 0, 0.25, 0 }, BRASS, METAL)
	local red, redL = hex("#A3122F"), hex("#B91D3C")
	B(g, X, { 0.78, 0.1, 0.72 }, { 0, 0.42, 0 }, WALNUT, { material = "Wood", shadow = true }) B(g, X, { 0.68, 0.14, 0.64 }, { 0, 0.52, -0.02 }, redL, { shadow = false }) B(g, X, { 0.68, 0.14, 0.14 }, { 0, 0.52, -0.32 }, redL, { collide = false, shadow = false, shape = "Cylinder" })
	local N = X * cf(0, 0.55, 0.32, 0, 8) B(g, N, { 0.84, 1.25, 0.1 }, { 0, 0.55, 0.05 }, WALNUT, { material = "Wood", shadow = true }) for c = -1, 1 do for r = 0, 3 do B(g, N, { 0.23, 0.26, 0.09 }, { c * 0.24, 0.16 + r * 0.275, -0.03 }, (c + r) % 2 == 0 and red or redL, FLAT) if r < 3 and c < 1 then F.ball(g, N, 0.035, { c * 0.24 + 0.12, 0.3 + r * 0.275, -0.08 }, BRASS, METAL) end end end
	Cyl(g, N * cf(0, 1.18, 0.05, 0, 90), 0.7, 0.09, { 0, 0, 0 }, WALNUT, { collide = false, shadow = false, material = "Wood" }) logo.mark(N * cf(0, 1.3, -0.01, 180), 0.24, g, { depth = 0.02 }) for _, s in { -1, 1 } do F.ball(g, N, 0.12, { s * 0.4, 1.23, 0.05 }, BRASS, METAL) B(g, X, { 0.1, 0.08, 0.6 }, { s * 0.42, 0.78, 0 }, red, FLAT) B(g, X, { 0.06, 0.3, 0.08 }, { s * 0.42, 0.6, -0.18 }, WALNUT, WOOD) B(g, X, { 0.06, 0.3, 0.08 }, { s * 0.42, 0.6, 0.22 }, WALNUT, WOOD) end
	for _, s in { -0.8, 0.8 } do F.armchair(D * cf(s, 0, -1.55, 0), g, { color = hex("#4E6B5C") }) end
	-- north wall: shelf with a toy from every department
	local W = cf(14.6, 0, 6.09) B(g, cf(17.5, 0, 6.085), { 16.6, OH - 0.02, 0.02 }, { 0, OH / 2, 0 }, hex("#EFE7D8"), FLAT) U.slats(g, cf(21.8, 0, 6.09), 7.8, 0.05, OH - 0.1, 0.24, 0.035)
	B(g, W, { 6.0, 3.0, 0.04 }, { 0, 1.5, 0.02 }, WALNUT2, WOOD) for _, x in { -3, -1.5, 0, 1.5, 3 } do B(g, W, { 0.06, 3.0, 0.42 }, { x, 1.5, 0.21 }, WALNUT, { material = "Wood", shadow = false }) end for _, y in { 0.06, 0.95, 1.7, 2.45, 3.0 } do B(g, W, { 6.06, 0.06, 0.42 }, { 0, y, 0.21 }, WALNUT, { material = "Wood", shadow = true }) if y > 1 then B(g, W, { 5.9, 0.012, 0.02 }, { 0, y - 0.04, 0.38 }, hex("#FFD9A0"), NEON) end end
	for i = 0, 3 do B(g, W, { 1.38, 0.8, 0.02 }, { -2.25 + i * 1.5, 0.5, 0.42 }, WALNUT, WOOD) F.ball(g, W, 0.05, { -1.7 + i * 1.5 - (i % 2) * 1.1, 0.55, 0.44 }, BRASS, METAL) end
	local function cell(c, r) return W * cf(-2.25 + c * 1.5, ({ 0.98, 1.73, 2.48 })[r + 1], 0.22) end
	local function label(c, r, text) sign(cell(c, r) * cf(0, 0.05, 0.19), g, 0.7, 0.09, text, BRASS, INK, { depth = 0.01 }) end
	do -- tiny eDESK
		local P = cell(0, 1) B(g, P, { 0.62, 0.03, 0.26 }, { 0, 0.26, 0 }, K.white, FLAT) for _, s in { -1, 1 } do B(g, P, { 0.05, 0.24, 0.14 }, { s * 0.24, 0.13, 0 }, C.steel, METAL) end B(g, P, { 0.5, 0.02, 0.02 }, { 0, 0.33, -0.06 }, INK, FLAT) B(g, P, { 0.03, 0.08, 0.03 }, { 0, 0.3, -0.06 }, INK, FLAT) for i = -1, 1 do B(g, P, { 0.17, 0.11, 0.012 }, { i * 0.18, 0.38, -0.05 }, INK, { collide = false, shadow = false, ry = -i * 16 }) B(g, P, { 0.155, 0.095, 0.014 }, { i * 0.18, 0.38, -0.047 }, ({ hex("#3BA0FF"), hex("#35B66B"), hex("#E0A32E") })[i + 2], { collide = false, shadow = false, ry = -i * 16 }) end B(g, P, { 0.62, 0.012, 0.012 }, { 0, 0.24, 0.13 }, K.red, NEON) label(0, 1, "Com-Sol: eDESK, small")
	end
	F.headset(cell(1, 1) * cf(0, 0, 0), g, K.red) label(1, 1, "First Level")
	do -- knot of cables
		local pen, pts = R.on(g, cell(2, 1) * cf(0, 0.23, 0)), {} for i = 0, 16 do local a = i / 16 * math.pi * 2 table.insert(pts, { math.sin(a) * 0.1 + math.sin(2 * a) * 0.13, math.cos(a) * 0.09 - math.cos(2 * a) * 0.13, -math.sin(3 * a) * 0.08 }) end pen.tube("Knot", pts, 0.05, hex("#F0832B"), "SmoothPlastic", 2) label(2, 1, "IT Core: do not untie")
	end
	do -- goblin, a hero of fantasy
		local P = cell(3, 1) local green = hex("#5FA83C") for _, s in { -1, 1 } do B(g, P, { 0.07, 0.12, 0.08 }, { s * 0.06, 0.06, 0 }, hex("#3A2516"), FLAT) F.oval(g, P, { 0.2, 0.07, 0.05 }, { s * 0.17, 0.4, 0 }, green, { rz = s * 22 }) F.ball(g, P, 0.035, { s * 0.045, 0.41, 0.095 }, C.yellow, FLAT) F.oval(g, P, { 0.07, 0.2, 0.07 }, { s * 0.14, 0.22, 0.02 }, green, { rz = s * 24 }) end F.oval(g, P, { 0.24, 0.24, 0.18 }, { 0, 0.21, 0 }, hex("#6B4A2B")) F.oval(g, P, { 0.24, 0.23, 0.2 }, { 0, 0.4, 0 }, green) B(g, P, { 0.24, 0.32, 0.02 }, { 0, 0.18, -0.09 }, K.red, CLOTH) Cyl(g, P, 0.16, 0.05, { 0, 0.52, 0 }, BRASS, METAL) for i = 0, 4 do B(g, P * cf(0, 0.56, 0, i * 72), { 0.03, 0.06, 0.012 }, { 0, 0, 0.074 }, BRASS, METAL) end Cyl(g, P, 0.025, 0.4, { 0.21, 0.24, 0.06 }, hex("#5CF2E3"), NEON) label(3, 1, "IT-Sol: the legend")
	end
	do local P = cell(0, 2) for r = 0, 1 do for c = 0, 2 do B(g, P, { 0.18, 0.13, 0.03 }, { -0.19 + c * 0.19, 0.17 + r * 0.14, 0 }, ({ K.red, hex("#E0A32E"), hex("#2C7FC0"), hex("#2FA36B"), hex("#7A4FB0"), K.white })[r * 3 + c + 1], NEON) end end B(g, P, { 0.3, 0.1, 0.1 }, { 0, 0.05, 0 }, INK, FLAT) label(0, 2, "M-Sol: big wall, small") end
	do local P = cell(1, 2) Cyl(g, P, 0.24, 0.05, { 0, 0.025, 0 }, WALNUT, WOOD) for i = 0, 2 do Cyl(g, P, 0.05 - i * 0.008, 0.1, { 0, 0.1 + i * 0.1, 0 }, i % 2 == 0 and BRASS or C.steel, METAL) end B(g, P, { 0.2, 0.05, 0.05 }, { 0, 0.4, 0 }, BRASS, METAL) label(1, 2, "Production: screw no. 1") end
	do local P = cell(2, 2) for i = 0, 3 do F.mug(P * cf(-0.24 + i * 0.16, 0, 0, i * 60), g, ({ K.red, K.white, hex("#2F6B4F"), C.yellow })[i + 1]) end label(2, 2, "Mugs that survived") end
	do local P = cell(3, 2) F.plant(P, g, { kind = "small", h = 0.4, pot = K.red }) label(3, 2, "The plant. It is real.") end
	for c = 0, 3 do F.folders(cell(c, 0) * cf(c % 2 * 0.1, 0, 0), g, 0.95, c + 3) end for i, x in { -2.2, 2.3 } do F.plant(W * cf(x, 3.03, 0.2), g, { kind = "small", h = 0.42, pot = K.white }) end
	-- corner to talk: sofas, low table, a real Leberkäse semmel under observation
	B(g, O, { 5, 0.012, 3.6 }, { 22.4, 0.006, 9.2 }, hex("#DED3BD"), CLOTH) F.sofa(cf(22.4, 0, 7.4), g, { w = 2.8, color = hex("#7B2435") }) F.armchair(cf(20.3, 0, 9.4, 80), g, { color = hex("#C2703D"), pillow = K.white }) F.armchair(cf(24.6, 0, 9.4, -80), g, { color = hex("#C2703D"), pillow = K.white }) F.table(cf(22.4, 0, 9.3), g, { w = 1.5, d = 0.8, h = 0.42, top = WALNUT }) F.leberkaessemmel(cf(22.7, 0.42, 9.3, 20), g) F.mug(cf(22, 0.42, 9.2), g, K.red) F.floorLamp(cf(24.9, 0, 7.2, -30), g, { light = true }) framed(g, cf(22.4, 2.5, 6.13), 2.4, 1.3, BRASS, { { 0, 0, 1, 1, bg = hex("#F3C98A") }, { 0.42, 0.12, 0.16, 0.3, bg = hex("#FFF0C0"), corner = 0.5 }, { 0, 0.45, 0.26, 0.55, bg = hex("#8A6C86") }, { 0.2, 0.32, 0.24, 0.68, bg = hex("#74597A") }, { 0.44, 0.5, 0.2, 0.5, bg = hex("#8A6C86") }, { 0.62, 0.38, 0.38, 0.62, bg = hex("#5E4A6C") }, { 0, 0.78, 1, 0.22, bg = hex("#3F3A52") }, { 0.3, 0.72, 0.03, 0.05, bg = hex("#FFE2A0") }, { 0.36, 0.74, 0.03, 0.05, bg = hex("#FFE2A0") }, { 0.44, 0.71, 0.03, 0.05, bg = hex("#FFE2A0") }, { 0.52, 0.74, 0.03, 0.05, bg = hex("#FFE2A0") } }, { metal = true })
	F.plant(cf(25.2, 0, 11.4), g, { kind = "ficus", h = 2.8, pot = K.white }) F.plant(cf(25.2, 0, 21.2), g, { kind = "palm", h = 2.8, pot = K.white }) F.plant(cf(9.8, 0, 13.0), g, { kind = "monstera", h = 1.8, pot = BRASS })
	-- west wall: the refund form, framed like a masterpiece. Handover table below it
	local V = cf(9.08, 0, 14, 90) -- local X = -z
	B(g, V, { 15.8, OH - 0.02, 0.008 }, { 0, OH / 2, 0.004 }, hex("#EFE7D8"), FLAT) local A = V * cf(-6.2, 0, 0) U.slats(g, A, 3.2, 0.05, 4.6, 0.16, 0.035)
	for _, s in { -1, 1 } do B(g, V, { 0.3, 3.2, 0.06 }, { -1.5 + s * 1.38, 1.6, 0.03 }, WALNUT, WOOD) end B(g, V, { 3.06, 0.3, 0.06 }, { -1.5, 3.3, 0.03 }, WALNUT, WOOD) B(g, V, { 3.1, 0.03, 0.08 }, { -1.5, 3.47, 0.04 }, BRASS, METAL)
	B(g, V, { 5.4, 2.5, 0.03 }, { 4.3, 2.35, 0.02 }, K.white, FLAT) for _, s in { -1, 1 } do B(g, V, { 5.46, 0.03, 0.05 }, { 4.3, 2.35 + s * 1.26, 0.025 }, BRASS, METAL) end logo.full(V * cf(4.3, 2.6, 0.045), 1.25, g, { depth = 0.03 }) sign(V * cf(4.3, 1.5, 0.04), g, 4.4, 0.2, "Somebody has to answer when it matters.", K.white, INK, { depth = 0.01 }) B(g, V, { 3.2, 0.5, 0.42 }, { 4.3, 0.45, 0.24 }, WALNUT, { material = "Wood", shadow = true }) B(g, V, { 3.26, 0.04, 0.46 }, { 4.3, 0.72, 0.24 }, BRASS, METAL) U.helmet(V * cf(3.3, 0.74, 0.24), g, K.red) F.folders(V * cf(5.1, 0.74, 0.22), g, 0.9, 2) R.mug(V * cf(4.2, 0.74, 0.3), g, K.white)
	framed(g, A * cf(0, 2.2, 0.045), 0.9, 1.2, BRASS, { { 0, 0, 1, 1, bg = PAPER }, { 0.08, 0.05, 0.84, 0.1, text = "Refund form 27b", align = "Left" }, { 0.08, 0.2, 0.6, 0.06, text = "Coffee beans, one bag", align = "Left", bold = false }, { 0.08, 0.28, 0.6, 0.06, text = "Amount: 2,49 €", align = "Left", bold = false }, { 0.08, 0.4, 0.84, 0.01, bg = K.grey }, { 0.08, 0.46, 0.84, 0.01, bg = K.grey }, { 0.08, 0.52, 0.5, 0.01, bg = K.grey }, { 0.08, 0.86, 0.5, 0.07, text = "Status: in progress since 2019", align = "Left", bold = false }, { 0.36, 0.6, 0.56, 0.2, bg = K.red, corner = 0.15 }, { 0.38, 0.63, 0.52, 0.14, text = "NOT YET", color = K.white } }, { metal = true })
	sign(A * cf(0, 1.4, 0.06), g, 0.9, 0.12, "Oil on form, artist unknown", BRASS, INK, { depth = 0.012 }) S.spot(11.3, 20.2, 9.1, 2.0, 20.2, 4.5, 2.2, { y = 4.6, ceiling = OH, angle = 45 })
	local T = cf(10.6, 0, 20.2) Cyl(g, T, 0.7, 0.05, { 0, 0.025, 0 }, WALNUT2, WOOD) Cyl(g, T, 0.12, 0.95, { 0, 0.5, 0 }, BRASS, { collide = true, shadow = false, material = "Metal" }) Cyl(g, T, 0.8, 0.06, { 0, 1.0, 0 }, WALNUT, { material = "Wood", shadow = true, collide = true }) Cyl(g, T, 0.6, 0.04, { 0, 1.05, 0 }, BRASS, METAL)
	-- apprentice cap on red velvet under glass
	Cyl(g, T, 0.5, 0.03, { 0, 1.08, 0 }, hex("#A3122F"), CLOTH) do local M = T * cf(-0.02, 1.095, 0, 65) F.oval(g, M, { 0.34, 0.34, 0.34 }, { 0, 0.06, -0.03 }, hex("#2C5C93")) Cyl(g, M, 0.345, 0.05, { 0, 0.04, -0.03 }, hex("#234A78"), CLOTH) F.oval(g, M, { 0.3, 0.035, 0.3 }, { 0, 0.035, 0.1 }, K.red, { rx = 8 }) F.ball(g, M, 0.04, { 0, 0.23, -0.03 }, K.red, FLAT) B(g, M, { 0.13, 0.09, 0.02 }, { 0, 0.12, 0.122 }, K.white, { collide = false, shadow = false, rx = -22 }) B(g, M, { 0.05, 0.05, 0.02 }, { 0, 0.12, 0.13 }, K.red, { collide = false, shadow = false, rx = -22 }) end
	Cyl(g, T, 0.52, 0.34, { 0, 1.24, 0 }, K.glass, { collide = false, shadow = false, material = "Glass", t = 0.78 }) kit.part({ name = "Dome", shape = "Ball", size = { 0.52, 0.52, 0.52 }, cf = T * cf(0, 1.41, 0), color = K.glass, material = "Glass", transparency = 0.78, collide = false, shadow = false, parent = g }) F.ball(g, T, 0.05, { 0, 1.69, 0 }, BRASS, METAL) sign(T * cf(0.36, 1.0, 0, 90), g, 0.44, 0.06, "Year one", BRASS, INK, { depth = 0.012 })
end

------------------------------------------------------------------ outside: the valley far below, hills on the other sides
do
	local g = require("../lib/outlook")(root, { base = -17, seed = 91 })
	for _, d in g:GetChildren() do -- far below and in the haze: lower and lighter than on the other floors
		if d.Name == "Mountain" or d.Name == "Snow" then
			local far = math.clamp((d.CFrame.Position.Magnitude / kit.S - 130) / 150, 0, 1)
			d.Color = d.Color:Lerp(d.Name == "Snow" and K.white or hex("#C6D9E8"), 0.25 + far * 0.4)
			d.CFrame = d.CFrame - kit.v(0, 6 + far * 26, 0)
		end
	end
	for i = 0, 4 do F.oval(g, O, { 90, 34 + i % 2 * 14, 40 }, { -90 + i * 46, -16, -120 - i % 2 * 16 }, i % 2 == 0 and hex("#86AE6C") or hex("#6F9C64"), { material = "Grass" }) end
	for i = 0, 3 do F.oval(g, O, { 44, 30 + i % 2 * 16, 80 }, { 150 + i % 2 * 24, -16, -70 + i * 48 }, i % 2 == 0 and hex("#7FA876") or hex("#8FA9A4"), { material = "Grass" }) end
end

S.save("assets/maps/EF1Top.rbxm", 24000)
