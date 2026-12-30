-- EF8, second floor. Run in the project folder: lune run build/maps/ef8top.luau
-- Meters, origin = lift door, +X right, +Z into the floor (towards the window front and the sun), floor top y = 0.
-- S.save moves everything to x = 26000 studs. No tasks here: people eat, look around and find things. Plan:
--   z -4 .. 3.4     meeting rooms Tesla | Curie (x -22 .. -5), lift lobby (x -5 .. 5), Lamarr | Turing (x 5 .. 22)
--   z  3.4 .. 6     corridor from x -22 (closed bridge to EF2) to 22 (window)
--   z  6 .. 22      Testbox Products (x -22 .. -12.2, z to 15), quiet corner behind it (z 15 .. 22) | Cafeteria (x -12.2 .. 22)
-- Mood: warm orange and yellow on raw concrete, birch wood, black steel.
local kit = require("../lib/kit")
local F = require("../lib/furniture")
local Shell = require("../lib/shell")
local logo = require("../lib/logo")
local U = require("../lib/studio")
local R = require("../lib/controlroom")
local E = require("../lib/extras")
local cf, K, C, B, Cyl = kit.cf, kit.colors, F.colors, F.box, F.cyl
local hex = kit.roblox.Color3.fromHex
local sign, hanging, guide = E.sign, E.hanging, E.guide
local O = cf(0, 0, 0)
local FLAT = { collide = false, shadow = false }
local METAL = { collide = false, shadow = false, material = "Metal" }
local NEON = { collide = false, shadow = false, material = "Neon" }
local WOOD = { collide = false, shadow = false, material = "Wood" }
local CLOTH = { collide = false, shadow = false, material = "Fabric" }
local GLASS = { collide = false, shadow = false, material = "Glass", t = 0.7 }

local root = kit.group("EF8Top", nil)
local H, RH = 3.2, 4.2 -- ceilings: corridor and meeting rooms, big rooms
local CONC = hex("#DDD8CE")
local S = Shell.new(root, { h = H, wall = hex("#F4EFE6") })
local G = S.G
local IN, OUT = 0.12, 0.3
local WARM, DAY = Shell.WARM, Shell.DAY
local ORANGE, YELLOW, INK, BIRCH = hex("#F0832B"), hex("#FFC531"), hex("#22262C"), hex("#E3C79C")
local DEEP, CREAM, BLACK = hex("#C75A1C"), hex("#FFF3DF"), hex("#15181C")
local PLUM, GLOW, ROSE, TEAL = hex("#4A2F73"), hex("#7CFF6B"), hex("#B3203F"), hex("#2C6E78")
local BX = -12.2 -- wall of the glass box

------------------------------------------------------------------ floors
do
	S.slab(-22.3, -4.3, 22.3, 22.3, -0.08, 0.5, hex("#8D9094"), "Concrete", { name = "Foundation" })
	S.slab(-22, 3.4, 22, 6, 0, 0.1, hex("#CFCABF"), "Concrete", { name = "CorridorFloor" })
	S.slab(-5, -0.1, 5, 3.4, 0, 0.1, hex("#CFCABF"), "Concrete", { name = "LobbyFloor" })
	S.slab(-22, -4, -13.5, 3.4, 0.002, 0.1, hex("#3D3550"), "Fabric", { name = "TeslaFloor" })
	S.slab(-13.5, -4, -5, 3.4, 0.002, 0.1, hex("#39423C"), "Fabric", { name = "CurieFloor" })
	S.slab(5, -4, 13.5, 3.4, 0.002, 0.1, hex("#7E2A3A"), "Fabric", { name = "LamarrFloor" })
	S.slab(13.5, -4, 22, 3.4, 0.002, 0.1, hex("#8A8F93"), "Fabric", { name = "TuringFloor" })
	S.slab(-22, 6, BX, 15, 0, 0.1, hex("#E7E8E6"), "SmoothPlastic", { name = "TestFloor" })
	S.slab(-22, 15, BX, 22, 0, 0.1, hex("#C9A877"), "WoodPlanks", { name = "QuietFloor" })
	S.slab(BX, 6, 22, 22, 0, 0.1, hex("#DDBE92"), "WoodPlanks", { name = "CafeteriaFloor" })
	S.slab(-29, 3.4, -22, 6, 0, 0.1, hex("#8D9094"), "Concrete", { name = "BridgeFloor" })
	S.tiles(-22, 3.4, 22, 6, 2, 1.3, { hex("#C5BFB3"), hex("#D7D2C7"), hex("#CBC5B8") }, 4, "Concrete", 5)
	S.tiles(-5, 0, 5, 3.4, 2, 1.1, { hex("#C5BFB3"), hex("#D7D2C7") }, 4, "Concrete", 2)
	S.tiles(BX, 6, 16.6, 22, 2.6, 0.8, { hex("#D2B184"), hex("#E6CAA1"), hex("#D8B88B") }, 2, "WoodPlanks", 3)
	-- in front of the counter: tiles, easy to clean
	S.slab(16.6, 6.1, 21.85, 21.85, 0.006, 0.02, hex("#D9CDB8"), "Concrete", { name = "KitchenFloor" })
	for i = 0, 5 do for k = 0, 17 do if (i + k) % 2 == 0 then B(G.Floor, O, { 0.86, 0.006, 0.86 }, { 17.05 + i * 0.87, 0.008, 6.6 + k * 0.87 }, ({ hex("#E9A45C"), hex("#EFC27A") })[k % 2 + 1], FLAT) end end end
	S.tiles(-22, 15, BX, 22, 2.4, 0.6, { hex("#BE9C6B"), hex("#D3B384") }, 3, "WoodPlanks", 1)
end

------------------------------------------------------------------ walls
do
	local function wall(x1, z1, x2, z2, o) if o.color == nil then o.color, o.material = CONC, "Concrete" end S.wall(x1, z1, x2, z2, o) end
	wall(-5, 0, 5, 0, { h = H + IN })
	wall(-5, -4, -5, 3.4, { h = H + IN }) wall(5, -4, 5, 3.4, { h = H + IN })
	S.wall(-13.5, -4, -13.5, 3.4, { h = H + IN }) S.wall(13.5, -4, 13.5, 3.4, { h = H + IN })
	for _, q in { { -22, -5, -17.75, -9.25 }, { 5, 22, 9.25, 17.75 } } do S.wall(q[1], -4, q[2], -4, { h = H + IN, t = OUT, inn = 1, ops = { { at = q[3], w = 4.6, kind = "window", blind = 2 }, { at = q[4], w = 4.6, kind = "window", blind = 2 } } }) end
	S.wall(-22, -4, -22, 3.4, { h = H + IN, t = OUT }) S.wall(22, -4, 22, 3.4, { h = H + IN, t = OUT })
	-- glass fronts of the four meeting rooms
	for _, q in { { -22, -13.5, "Tesla", -15.2, 1 }, { -13.5, -5, "Curie", -6.7, 1 }, { 5, 13.5, "Lamarr", 6.7, -1 }, { 13.5, 22, "Turing", 15.2, -1 } } do
		S.glass(q[1], 3.4, q[2], 3.4, { ops = { { at = q[4], w = 1.1, id = q[3], hinge = q[5], side = 1 } }, frost = false, post = 1.45 })
	end
	-- corridor ends: the closed bridge and a window
	S.glass(-22, 3.4, -22, 6, { ops = { { at = 4.7, w = 1.3, id = "Bridge to EF2", locked = true, side = -1 } }, post = 0.6 })
	S.glass(22, 3.4, 22, 6, { frost = false, post = 1.3 })
	-- glass box of the testers
	S.glass(-22, 6, BX, 6, { h = RH, frost = false, post = 1.6, rails = { 2.5 }, ops = { { at = -13.6, w = 1.1, id = "Testbox", hinge = 1, side = -1 } } })
	S.glass(BX, 6, BX, 15, { h = RH, frost = false, post = 1.8, rails = { 2.5 } }) S.glass(-22, 15, BX, 15, { h = RH, frost = true, post = 1.6, rails = { 2.5 } })
	-- cafeteria: glass, a wide opening opposite the lift, a wall for the coffee
	S.glass(BX, 6, -2.4, 6, { h = RH, frost = false, post = 1.6, rails = { 2.5, 3.2 } }) S.glass(2.4, 6, 6.2, 6, { h = RH, frost = false, post = 1.6, rails = { 2.5, 3.2 } })
	B(G.Walls, O, { 4.8, RH - 2.75 + 0.1, 0.16 }, { 0, (RH + 2.75) / 2, 6 }, YELLOW, { name = "Wall", shadow = false })
	for _, x in { -2.4, 2.4 } do B(G.Walls, O, { 0.2, RH, 0.24 }, { x, RH / 2, 6 }, YELLOW, { shadow = false, name = "Post" }) end
	wall(6.2, 6, 22, 6, { h = RH + IN })
	S.wall(-22, 6, -22, 22, { h = RH + IN, t = OUT, color = CONC, material = "Concrete" }) S.wall(22, 6, 22, 22, { h = RH + IN, t = OUT, color = CONC, material = "Concrete" })
	S.glass(-22, 22, 3.4, 22, { h = RH, frost = false, post = 2, rails = { 0.9, 3.2 } }) S.glass(3.4, 22, 22, 22, { h = RH, frost = false, post = 2, rails = { 0.9, 3.2 }, ops = { { at = 5.2, w = 1.5, id = "Terrace", locked = true, side = -1 } } })
end

------------------------------------------------------------------ anchors
do
	kit.anchor("Spawn", { Id = "EF8Top" }, cf(0, 0.1, 2.2, 180), G.Anchors)
	for i, q in { { 4.6, 0.25, 10.7 }, { -17.3, 0.25, -1.5 }, { 13, 0.25, -2.6 }, { -20.77, 0.25, 21.71 } } do kit.anchor("LostSpot", { Id = "EF8Top" .. i }, cf(q[1], q[2], q[3]), G.Anchors, { 0.5, 0.5, 0.5 }) end -- places of lost things
	S.way("Lift", 0, 1.5) S.interact("Lift", 0.98, 1.25, 0.25)
	S.way("Snack", 17.6, 15.6) S.interact("Snack", 18.5, 1.3, 15.6)
	S.way("Cook8", 17.6, 10.6) S.interact("Talk:Cook8", 18.5, 1.35, 10.6) S.npc("Cook8", 20.2, 10.6, 90)
	S.ambience("Lobby", -22, 0, 22, 6) S.ambience("Kitchen", BX, 6, 22, 22, RH) S.ambience("Lobby", -22, 15, BX, 22, RH) S.ambience("Office", -22, 6, BX, 15, RH)
end

------------------------------------------------------------------ ceilings and light
do
	local r = G.Ceiling
	local function roof(x1, z1, x2, z2, y, color, material) S.slab(x1, z1, x2, z2, y + 0.6, 0.6, color, material, { name = "Roof", parent = r, shadow = true }) end
	roof(-22.3, -4.3, 22.3, 5.92, H, hex("#F1ECE1"), "Plaster") roof(-22.3, 5.92, 22.3, 22.3, RH, hex("#D6D1C7"), "Concrete") roof(-29, 3.2, -22.3, 6.1, H, hex("#8D9094"), "Concrete")
	-- cafeteria: birch slats as a floating roof over the long tables, big soft discs
	for i = 0, 15 do B(r, O, { 0.06, 0.2, 7.4 }, { 7.6 + i * 0.52, 3.86, 12.6 }, i % 4 == 0 and ORANGE or BIRCH, WOOD) end for _, z in { 9.6, 15.6 } do B(r, O, { 8, 0.05, 0.06 }, { 11.5, 3.98, z }, INK, FLAT) for _, x in { 8, 15 } do Cyl(r, O, 0.014, 0.24, { x, 4.1, z }, INK, FLAT) end end
	for i, q in { { -7.6, 17.4, 2.6 }, { -4.6, 14.6, 1.7 }, { -8.4, 12, 2.1 }, { 1.4, 18.9, 1.9 } } do Cyl(r, O, q[3], 0.16, { q[1], 3.62, q[2] }, ({ YELLOW, ORANGE, DEEP, YELLOW })[i], FLAT) Cyl(r, O, q[3] - 0.24, 0.02, { q[1], 3.535, q[2] }, WARM, NEON) Cyl(r, O, 0.02, 0.5, { q[1], 3.95, q[2] }, INK, FLAT)
		local l = B(r, O, { 1, 0.02, 1 }, { q[1], 3.5, q[2] }, WARM, { t = 1, collide = false, shadow = false, name = "DiscLight" }) kit.beam(l, { range = 7, brightness = 1.4, angle = 160, color = WARM }) end
	for _, z in { 9.75, 18.2 } do B(r, O, { 34, 0.24, 0.3 }, { 4.9, RH - 0.12, z }, hex("#BFBAB0"), { material = "Concrete", collide = false, shadow = false }) end
	S.fill(-6, 2.2, 10, 12, 0.8) S.fill(3.4, 2.2, 13, 12, 0.8) S.fill(17.4, 2.3, 13, 11, 0.9) S.fill(11, 2.2, 19.5, 11, 0.6)
end

------------------------------------------------------------------ lift lobby
do
	local g = G.Lobby
	U.lift(cf(0, 0, 0.075), g, { floor = "2" })
	B(g, O, { 9.8, 3.18, 0.02 }, { 0, 1.59, 0.085 }, YELLOW, FLAT)
	-- a big pot with steam, drawn from thin plates
	B(g, O, { 1.7, 0.72, 0.024 }, { -3.1, 0.5, 0.107 }, DEEP, FLAT) B(g, O, { 1.86, 0.1, 0.028 }, { -3.1, 0.9, 0.109 }, ORANGE, FLAT) B(g, O, { 0.36, 0.1, 0.026 }, { -3.1, 0.99, 0.108 }, INK, FLAT) for _, q in { -1, 1 } do B(g, O, { 0.3, 0.1, 0.026 }, { -3.1 + q * 0.98, 0.68, 0.108 }, INK, FLAT) end B(g, O, { 0.9, 0.1, 0.03 }, { -3.1, 0.45, 0.11 }, YELLOW, FLAT)
	sign(cf(-3.1, 2.42, 0.11), g, 1.9, 0.9, "EF8", YELLOW, INK, { depth = 0.02, size = 0.95 }) sign(cf(-3.1, 1.74, 0.11), g, 2.6, 0.24, "Second floor: follow your nose", YELLOW, INK, { depth = 0.012 })
	B(g, O, { 2.1, 0.95, 0.03 }, { 3.1, 1.95, 0.105 }, CREAM, FLAT) logo.full(cf(3.1, 1.95, 0.135), 0.62, g, { depth = 0.03 })
	E.directory(g, cf(-4.9, 1.65, 1.75, 90), "EF8  Where is what?", { { "2", "Cafeteria  (straight on)", true }, { "2", "Testbox  (left, listen)", true }, { "2", "Quiet corner  (left, whisper)", true }, { "2", "Tesla, Curie, Lamarr, Turing", true }, { "1", "IT Core, Playground, gym" }, { "0", "Bikes and good intentions" } }, YELLOW)
	-- wardrobe for lunch: jackets and a hat rack with one very long scarf
	local Q = cf(4.9, 0, 1.75, -90)
	B(g, Q, { 2.4, 0.14, 0.04 }, { 0, 1.75, 0.02 }, BIRCH, WOOD) for i = 0, 5 do Cyl(g, Q * cf(-1 + i * 0.4, 1.72, 0.08, 0, 90), 0.03, 0.12, { 0, 0, 0 }, INK, FLAT) end
	F.jacket(Q * cf(-0.6, 1.72, 0.1), g, hex("#2C3E55")) F.jacket(Q * cf(0.2, 1.72, 0.1), g, DEEP)
	for i = 0, 6 do B(g, Q, { 0.16, 0.24, 0.05 }, { 1, 1.6 - i * 0.24, 0.1 }, i % 2 == 0 and ORANGE or CREAM, CLOTH) end for i = 0, 5 do B(g, Q, { 0.24, 0.04, 0.16 }, { 0.86 - i * 0.24, 0.02, 0.14 + math.sin(i * 1.1) * 0.06 }, i % 2 == 0 and ORANGE or CREAM, { collide = false, shadow = false, material = "Fabric", ry = math.cos(i * 1.1) * 18 }) end
	sign(Q * cf(0, 2.1, 0.01), g, 1.9, 0.2, "Whoever knits in meetings: please stop at some point", CREAM, INK, { depth = 0.02 })
	F.plant(cf(-4.5, 0, 0.55), g, { kind = "snake", h = 1.3, pot = ORANGE }) F.plant(cf(4.5, 0, 0.5), g, { kind = "snake", h = 1.2, pot = K.white })
	for i, q in { { -1.2, 1.7, 1.2, DEEP }, { 0.7, 2.3, 1.5, ORANGE }, { 1.7, 1.2, 0.7, K.white } } do Cyl(G.Ceiling, O, q[3], 0.1, { q[1], 3.02 - i * 0.05, q[2] }, q[4], FLAT) Cyl(G.Ceiling, O, q[3] - 0.12, 0.02, { q[1], 2.965 - i * 0.05, q[2] }, WARM, NEON) Cyl(G.Ceiling, O, 0.03, 0.3, { q[1], 3.1, q[2] }, INK, FLAT) end
	local l = B(G.Ceiling, O, { 2, 0.02, 2 }, { 0, 2.75, 2.2 }, DAY, { t = 1, collide = false, shadow = false, name = "LobbyLight" }) kit.beam(l, { range = 6.5, brightness = 1.6, angle = 160, color = hex("#FFF1DC") })
	S.fill(0, 1.9, 3.4, 10, 0.9)
	U.exitSign(cf(1.75, 2.85, 0.135), g)
	guide(g, { { 0.2, 1.2 }, { 0.2, 7.4 } }, ORANGE) guide(g, { { -0.05, 1.2 }, { -0.05, 4.6 }, { -13.6, 4.6 }, { -13.6, 5.8 } }, K.red)
	-- crumbs show the way to the cake
	for i = 0, 13 do B(g, cf(0.55 + math.sin(i * 1.9) * 0.12, 0.012, 1.6 + i * 0.42, i * 50), { 0.05 + i % 3 * 0.015, 0.02, 0.04 }, { 0, 0, 0 }, i % 2 == 0 and hex("#B97A35") or hex("#8A5426"), FLAT) end
end

------------------------------------------------------------------ corridor and bridge
do
	local g = G.Corridor
	for _, x in { -17, -9, 9.5, 17.5 } do S.lamp(x, 4.7, 4.6, 0, 7, 1.2, DAY, { w = 0.08, frame = ORANGE }) end
	for x = -20.8, 21, 2.6 do if math.abs(x) > 5 then B(G.Ceiling, O, { 0.05, 0.12, 2.48 }, { x, H - 0.06, 4.7 }, BIRCH, WOOD) end end
	S.fill(13, 1.9, 4.8, 9, 0.5) S.fill(-13, 1.9, 4.8, 9, 0.5)
	hanging(g, cf(-17.1, 2.72, 5.75, 180), 3.6, 0.38, "Testbox Products", K.red, K.white, 0.3)
	sign(cf(0, 2.96, 5.9, 180), g, 3.6, 0.36, "Cafeteria", YELLOW, INK, { glow = true, depth = 0.05 })
	for _, q in { { -17.75, "Tesla", PLUM, K.white }, { -9.25, "Curie", hex("#2F5B36"), GLOW }, { 9.25, "Lamarr", ROSE, hex("#F6DFA6") }, { 17.75, "Turing", hex("#3A4047"), K.white } } do hanging(g, cf(q[1], 2.72, 3.66), 1.9, 0.36, q[2], q[3], q[4], 0.3) end
	-- the wall beside the cafeteria: how lunch works, as a serious process chart
	B(g, O, { 15.6, 1.1, 0.02 }, { 14, 0.55, 5.915 }, YELLOW, FLAT)
	local p = B(g, cf(13.4, 1.95, 5.89, 180), { 5.4, 1.4, 0.04 }, { 0, 0, 0 }, CREAM, { collide = false, shadow = false, name = "LunchChart" })
	local art = { { 0, 0, 1, 1, bg = CREAM }, { 0.02, 0.04, 0.7, 0.13, text = "Lunch process, version 14 (final) (final 2)", align = "Left" } }
	for i, q in { { "Hungry?", ORANGE }, { "Meeting?", YELLOW }, { "Leave the meeting", K.red }, { "Queue", ORANGE }, { "Eat", hex("#5BAA5F") }, { "Coffee", hex("#8A5F3C") } } do
		local x = 0.03 + (i - 1) * 0.162
		table.insert(art, { x, 0.36, 0.13, 0.3, bg = q[2], corner = 0.2 }) table.insert(art, { x + 0.01, 0.42, 0.11, 0.18, text = q[1], color = (i == 2) and INK or K.white }) if i < 6 then table.insert(art, { x + 0.133, 0.45, 0.028, 0.12, text = ">" }) end
	end
	table.insert(art, { 0.03, 0.78, 0.9, 0.12, text = "Exceptions: none.   Owner: everybody.   Next review: 11:30.", align = "Left", bold = false }) F.draw(p, "Back", art)
	F.extinguisher(cf(20.6, 0, 5.92, 180), g) F.plant(cf(21.3, 0, 5.3), g, { kind = "palm", h = 2.3, pot = YELLOW }) F.plant(cf(-21.3, 0, 5.4), g, { kind = "snake", h = 1.3, pot = ORANGE })
	F.sofa(cf(9.2, 0, 5.4, 180), g, { w = 1.8, color = TEAL }) F.poster(cf(18.6, 1.95, 5.89, 180), g, { w = 0.95, h = 1.3, title = "The stairs are free.", sub = "The lift has a mirror.", bg = TEAL, art = { { 0.2, 0.66, 0.6, 0.05, bg = YELLOW }, { 0.35, 0.6, 0.45, 0.05, bg = YELLOW }, { 0.5, 0.54, 0.3, 0.05, bg = YELLOW } } })
	-- the bridge: a paper kite is stuck in it
	local b = G.Bridge
	for _, z in { 3.4, 6 } do B(b, O, { 7, 1.0, 0.08 }, { -25.5, 0.5, z }, hex("#E4DFD3"), { shadow = false }) B(b, O, { 7, 2.2, 0.03 }, { -25.5, 2.1, z }, K.glass, GLASS) B(b, O, { 6.6, 0.03, 0.03 }, { -25.5, 0.12, z + (z < 4 and 0.06 or -0.06) }, WARM, NEON) end
	for i = 0, 3 do for _, z in { 3.45, 5.95 } do B(b, O, { 0.07, 3.2, 0.1 }, { -23.4 - i * 1.5, 1.6, z }, K.dark, { shadow = false }) end end
	B(b, O, { 0.15, 3.2, 2.7 }, { -29, 1.6, 4.7 }, hex("#E9E5DC"), { shadow = false }) B(b, O, { 0.05, 2.2, 1.3 }, { -28.9, 1.1, 4.7 }, hex("#3B3E42"), FLAT)
	sign(cf(-28.88, 2.6, 4.7, 90), b, 1.1, 0.35, "EF2", hex("#2C5C93"), K.white, { glow = true }) sign(cf(-21.93, 2.78, 4.7, 90), g, 1.7, 0.3, "Bridge to EF2", INK, K.white, { depth = 0.05 })
	local t = B(b, cf(-22.7, 1.3, 4.7, 90), { 1.5, 0.42, 0.03 }, { 0, 0, 0 }, C.yellow, FLAT)
	F.draw(t, "Back", { { 0, 0, 1, 1, bg = C.yellow }, { 0.04, 0.12, 0.92, 0.46, text = "Bridge closed" }, { 0.04, 0.6, 0.92, 0.3, text = "The store counts it. Again.", bold = false } })
	for _, z in { 4.05, 5.35 } do Cyl(b, O, 0.05, 1.5, { -22.7, 0.75, z }, K.dark, FLAT) Cyl(b, O, 0.3, 0.03, { -22.7, 0.015, z }, K.dark, FLAT) end
	for i, q in { { -24.4, 5.3 }, { -25.5, 4.2 }, { -26.6, 5.2 } } do F.carton(cf(q[1], 0, q[2], i * 24), b, { 0.5, 0.4, 0.4 }, { text = "Part " .. i .. " of 3" }) end
end

------------------------------------------------------------------ meeting rooms
local function roomLamp(x, z, color, br) S.lamp(x, z, 2.6, 0, 6, br or 1.2, color or DAY, { w = 0.1, y = 2.55, frame = INK }) end
local function meetChair(g, x, z, ry, color) F.chair(cf(x, 0, z, ry), g, { color = color }) end

-- Tesla: the table charges everything, also the hair
do
	local g = kit.group("Tesla", G.Meeting)
	local T = cf(-17.75, 0, -0.5)
	B(g, O, { 0.02, 3.18, 7.2 }, { -13.59, 1.59, -0.3 }, PLUM, FLAT)
	F.table(T, g, { w = 3.2, d = 1.3, top = hex("#2C2738") }) for _, s in { -1, 1 } do for k = -1, 1 do meetChair(g, -17.75 + k * 1.0, -0.5 + s * 1.05, s == 1 and 0 or 180, k == 0 and YELLOW or hex("#6A53A0")) end end
	-- the coil on the table: copper, a big steel ring, lightning
	Cyl(g, T, 0.5, 0.06, { 0, 0.77, 0 }, INK, FLAT) Cyl(g, T, 0.2, 0.78, { 0, 1.18, 0 }, hex("#B86A35"), METAL) for i = 0, 12 do Cyl(g, T, 0.215, 0.016, { 0, 0.84 + i * 0.056, 0 }, hex("#E19A5E"), METAL) end
	for i = 0, 11 do F.ball(g, T * cf(0, 1.66, 0, i * 30), 0.2, { 0.26, 0, 0 }, hex("#C9CFD6"), METAL) end Cyl(g, T, 0.46, 0.08, { 0, 1.66, 0 }, hex("#AEB4BC"), METAL)
	local p = R.on(g, T)
	for i = 0, 5 do
		local a, y = i * 1.05 + 0.3, 1.7
		local last = { math.cos(a) * 0.36, y, math.sin(a) * 0.36 }
		for k = 1, 4 do local r = 0.36 + k * 0.2 local q = { math.cos(a + math.sin(i * 7 + k * 3) * 0.24) * r, y + math.sin(i * 3 + k * 2.1) * 0.16 + (i % 2 == 0 and k * 0.07 or -k * 0.03), math.sin(a + math.sin(i * 7 + k * 3) * 0.24) * r } p.rod("Bolt", last, q, 0.028 - k * 0.004, k % 2 == 0 and hex("#E9DCFF") or hex("#B08CFF"), "Neon") last = q end
	end
	local l = B(g, T, { 0.1, 0.1, 0.1 }, { 0, 1.95, 0 }, K.white, { t = 1, collide = false, shadow = false, name = "CoilLight" }) kit.light(l, { range = 5 * kit.S, brightness = 1.5, color = hex("#A583FF") })
	sign(cf(-13.62, 2.2, -0.5, -90), g, 3.4, 0.5, "Wireless charging. Please sit still.", PLUM, YELLOW, { depth = 0.02 }) sign(cf(-13.62, 1.8, -0.5, -90), g, 3.4, 0.24, "Hair goes back down after about 20 minutes.", PLUM, K.white, { depth = 0.02 })
	-- hairdresser corner: combs and a mirror
	B(g, cf(-13.62, 1.35, 2.2, -90), { 0.6, 0.9, 0.03 }, { 0, 0, 0 }, C.steel, METAL) B(g, cf(-13.63, 1.35, 2.2, -90), { 0.52, 0.82, 0.03 }, { 0, 0, 0 }, hex("#CFE0EA"), { collide = false, shadow = false, material = "Glass", t = 0.1 }) sign(cf(-13.64, 0.78, 2.2, -90), g, 0.6, 0.12, "Combs: take one", YELLOW, INK, { depth = 0.02 })
	F.whiteboard(cf(-21.83, 1.65, -0.5, 90), g, 2.6, 1.3, { { 0.05, 0.08, 0.6, 0.14, text = "Agenda", align = "Left", color = hex("#4A2F73") }, { 0.05, 0.3, 0.8, 0.1, text = "1. Who turned the coil on", align = "Left", bold = false }, { 0.05, 0.44, 0.8, 0.1, text = "2. Why is my phone at 340 %", align = "Left", bold = false }, { 0.05, 0.58, 0.8, 0.1, text = "3. Where is the cat", align = "Left", bold = false } })
	-- a lamp without a cable, it works anyway
	local L = cf(-20.6, 1.75, -2.9) F.ball(g, L, 0.24, { 0, 0, 0 }, hex("#FFF2C4"), NEON) Cyl(g, L, 0.12, 0.12, { 0, 0.16, 0 }, C.steel, METAL) sign(cf(-20.6, 2.72, -3.82), g, 0.9, 0.14, "No cable. Do not ask.", K.white, INK, { depth = 0.1 }) Cyl(g, L, 0.012, 1.3, { 0, 0.8, 0 }, hex("#D9D4CA"), { collide = false, shadow = false, t = 0.6 })
	roomLamp(-17.75, 1.4, hex("#EFE6FF"), 1.0)
end

-- Curie: everything glows a little
do
	local g = kit.group("Curie", G.Meeting)
	local T = cf(-9.25, 0, -0.5)
	B(g, O, { 0.02, 3.18, 7.2 }, { -5.09, 1.59, -0.3 }, hex("#26352B"), FLAT) B(g, O, { 0.02, 3.18, 7.2 }, { -13.41, 1.59, -0.3 }, hex("#26352B"), FLAT)
	B(g, T, { 3.2, 0.05, 1.3 }, { 0, 0.72, 0 }, hex("#B9FFAE"), { material = "Neon", shadow = false, t = 0.1 }) B(g, T, { 3.26, 0.04, 1.36 }, { 0, 0.675, 0 }, INK, FLAT) for _, s in { -1, 1 } do B(g, T, { 0.1, 0.66, 0.9 }, { s * 1.2, 0.33, 0 }, INK, { shadow = true }) end
	for _, s in { -1, 1 } do for k = -1, 1 do meetChair(g, -9.25 + k * 1.0, -0.5 + s * 1.05, s == 1 and 0 or 180, k == 0 and hex("#5BAA5F") or hex("#59646B")) end end
	for i, q in { { -1.1, 0.3 }, { 0.2, -0.35 }, { 1.0, 0.25 } } do F.mug(T * cf(q[1], 0.745, q[2], i * 80), g, K.white) Cyl(g, T, 0.066, 0.012, { q[1], 0.84, q[2] }, GLOW, NEON) end
	-- flask in the middle, pocket watch, lead aprons on the wall
	Cyl(g, T, 0.09, 0.2, { 0, 0.98, 0 }, hex("#DFFFE0"), { collide = false, shadow = false, material = "Glass", t = 0.5 }) F.ball(g, T, 0.26, { 0, 0.87, 0 }, hex("#DFFFE0"), { collide = false, shadow = false, material = "Glass", t = 0.5 }) F.ball(g, T, 0.19, { 0, 0.86, 0 }, GLOW, NEON)
	local W = cf(-5.12, 0, -0.5, -90)
	sign(W * cf(0, 2.45, 0), g, 3.4, 0.42, "We saved the lamps. The table is on.", hex("#26352B"), GLOW, { depth = 0.02, glow = true })
	for i = 0, 3 do B(g, W, { 0.5, 0.95, 0.07 }, { -1.35 + i * 0.9, 1.25, 0.06 }, ({ hex("#6F7C86"), hex("#7B8790") })[i % 2 + 1], CLOTH) for _, s in { -1, 1 } do B(g, W, { 0.08, 0.26, 0.05 }, { -1.35 + i * 0.9 + s * 0.15, 1.82, 0.06 }, hex("#59646B"), CLOTH) end B(g, W, { 0.42, 0.05, 0.08 }, { -1.35 + i * 0.9, 1.05, 0.065 }, INK, FLAT) end B(g, W, { 3.6, 0.06, 0.06 }, { 0, 1.96, 0.04 }, BIRCH, WOOD) sign(W * cf(0, 0.6, 0.02), g, 1.7, 0.16, "Meeting clothes, 11 kg", YELLOW, INK, { depth = 0.02 })
	-- the plant that got too much of it
	F.plant(cf(-12.6, 0, -3.2), g, { kind = "monstera", h = 2.7, pot = GLOW:Lerp(INK, 0.4) }) E.sprig(cf(-6, 0, -3.3), g, { h = 0.34, pot = K.white }) sign(cf(-12.6, 0.42, -2.55, 0, -14), g, 0.7, 0.2, "Was a cactus", K.white, INK, { depth = 0.015 }) B(g, cf(-12.6, 0.2, -2.6, 0, -14), { 0.02, 0.4, 0.02 }, { 0, 0, 0 }, BIRCH, WOOD)
	-- fish bowl? no: a geiger counter that goes click
	local V = cf(-13.38, 1.6, -0.5, 90) sign(V, g, 1.7, 1.05, "", CREAM, INK, { depth = 0.04 }) local s = B(g, V, { 1.6, 0.95, 0.05 }, { 0, 0, 0 }, CREAM, FLAT) F.draw(s, "Back", { { 0, 0, 1, 1, bg = CREAM }, { 0.06, 0.06, 0.88, 0.2, text = "Meeting energy" }, { 0.1, 0.36, 0.2, 0.34, bg = hex("#5BAA5F") }, { 0.3, 0.36, 0.2, 0.34, bg = hex("#9ACB73") }, { 0.5, 0.36, 0.2, 0.34, bg = YELLOW }, { 0.7, 0.36, 0.2, 0.34, bg = K.red }, { 0.24, 0.3, 0.02, 0.46, bg = INK }, { 0.08, 0.78, 0.4, 0.13, text = "normal", align = "Left", bold = false }, { 0.5, 0.78, 0.42, 0.13, text = "somebody has slides", align = "Right", bold = false } })
	local l = B(g, T, { 0.1, 0.1, 0.1 }, { 0, 1.2, 0 }, K.white, { t = 1, collide = false, shadow = false, name = "TableLight" }) kit.light(l, { range = 6.5 * kit.S, brightness = 1.7, color = hex("#A6FF9B") })
	S.fill(-9.25, 2.4, 1.6, 6, 0.35)
end

-- Lamarr: film star and inventor of jumping between frequencies
do
	local g = kit.group("Lamarr", G.Meeting)
	B(g, O, { 0.02, 3.18, 7.2 }, { 13.41, 1.59, -0.3 }, hex("#5A1526"), FLAT) B(g, O, { 0.02, 3.18, 7.2 }, { 5.09, 1.59, -0.3 }, hex("#5A1526"), FLAT)
	-- hopscotch in front of the table: hop to the next channel
	local seq = { { 0, 0 }, { 1, 0 }, { 2, -1 }, { 2, 1 }, { 3, 0 }, { 4, -1 }, { 4, 1 }, { 5, 0 } }
	for i, q in seq do local P = cf(7.0 + q[1] * 0.92, 0.012, 1.75 + q[2] * 0.44) local b = B(g, P, { 0.84, 0.016, 0.82 }, { 0, 0, 0 }, i % 2 == 0 and hex("#F6DFA6") or CREAM, FLAT) F.draw(b, "Top", { { 0.02, 0.02, 0.96, 0.96, bg = i % 2 == 0 and hex("#F6DFA6") or CREAM }, { 0.12, 0.14, 0.76, 0.5, text = "CH " .. ({ 3, 41, 7, 66, 12, 29, 78, 5 })[i], color = ROSE }, { 0.12, 0.68, 0.76, 0.2, text = "hop!", bold = false } }) end
	-- mirror with bulbs, dressing table
	local W = cf(5.12, 0, -1.2, 90)
	B(g, W, { 2.4, 1.3, 0.05 }, { 0, 1.72, 0.03 }, hex("#D9B45A"), METAL) B(g, W, { 2.1, 1.0, 0.03 }, { 0, 1.72, 0.055 }, hex("#CBDCE4"), { collide = false, shadow = false, material = "Glass", t = 0.1 })
	for i = 0, 5 do for _, y in { 1.14, 2.3 } do F.ball(g, W, 0.1, { -1.1 + i * 0.44, y, 0.09 }, hex("#FFE3A8"), NEON) end end for _, s in { -1, 1 } do for _, y in { 1.43, 1.72, 2.01 } do F.ball(g, W, 0.1, { s * 1.12, y, 0.09 }, hex("#FFE3A8"), NEON) end end
	B(g, W, { 2.4, 0.06, 0.5 }, { 0, 0.8, 0.27 }, hex("#F6EFE0"), { shadow = true }) for _, s in { -1, 1 } do B(g, W, { 0.5, 0.78, 0.44 }, { s * 0.92, 0.39, 0.26 }, hex("#F6EFE0"), { shadow = false }) for k = 0, 2 do F.ball(g, W, 0.04, { s * 0.92, 0.2 + k * 0.22, 0.5 }, hex("#D9B45A"), METAL) end end
	F.barStool(W * cf(0, 0, 0.85), g, ROSE) for i = 0, 4 do Cyl(g, W, 0.05, 0.1 + i % 3 * 0.04, { -0.4 + i * 0.16, 0.88 + i % 3 * 0.02, 0.24 }, ({ ROSE, hex("#D9B45A"), K.white })[i % 3 + 1], FLAT) end sign(W * cf(0, 2.62, 0.01), g, 2.6, 0.24, "Your slides look great. You too.", hex("#5A1526"), hex("#F6DFA6"), { depth = 0.02 })
	-- table with radios and folding director chairs
	local T = cf(10, 0, -1.4) F.table(T, g, { w = 3, d = 1.2, top = C.walnut })
	for k = -1, 1 do for _, s in { -1, 1 } do local X = T * cf(k * 0.98, 0, s * 1.0, s == 1 and 0 or 180) for _, q in { -1, 1 } do for _, r in { -1, 1 } do B(g, X, { 0.035, 0.62, 0.035 }, { q * 0.24, 0.27, 0 }, BIRCH, { collide = false, shadow = false, material = "Wood", rx = r * 38 }) end B(g, X, { 0.05, 0.03, 0.5 }, { q * 0.26, 0.66, 0.02 }, BIRCH, WOOD) B(g, X, { 0.04, 0.5, 0.04 }, { q * 0.26, 0.72, 0.22 }, BIRCH, WOOD) end B(g, X, { 0.5, 0.04, 0.42 }, { 0, 0.46, 0 }, INK, { material = "Fabric", shadow = true }) local b = B(g, X, { 0.54, 0.2, 0.03 }, { 0, 0.85, 0.24 }, INK, CLOTH) F.draw(b, "Back", { { 0.06, 0.2, 0.88, 0.6, text = ({ "DIRECTOR", "ALSO DIRECTOR", "STUNT DOUBLE" })[k + 2], color = K.white } }) end end
	for i, x in { -0.9, 0.1, 1.0 } do local X = T * cf(x, 0.74, 0, i * 8 - 16) B(g, X, { 0.42, 0.28, 0.2 }, { 0, 0.14, 0 }, ({ C.walnut, hex("#E9DFC6"), ROSE })[i], { collide = false, shadow = true }) B(g, X, { 0.2, 0.2, 0.01 }, { -0.08, 0.14, 0.102 }, hex("#D9B45A"), METAL) for k = 0, 1 do Cyl(g, X * cf(0.12, 0.09 + k * 0.1, 0.105, 0, 90), 0.06, 0.02, { 0, 0, 0 }, INK, FLAT) end B(g, X, { 0.012, 0.5, 0.012 }, { 0.17, 0.5, -0.05 }, C.steel, { collide = false, shadow = false, material = "Metal", rz = -18 + i * 12 }) end
	-- red curtain and the plan
	for i = 0, 9 do Cyl(g, O, 0.17, 2.7, { 12.6 + (i % 2) * 0.05, 1.4, -3.4 + i * 0.13 }, i % 2 == 0 and ROSE or hex("#8E1730"), CLOTH) end Cyl(g, cf(12.62, 2.78, -2.8, 90, 0, 90), 0.05, 1.5, { 0, 0, 0 }, hex("#D9B45A"), METAL)
	sign(cf(13.38, 2.2, 0.4, -90), g, 3.2, 0.44, "This meeting changes channel every 5 minutes.", hex("#5A1526"), hex("#F6DFA6"), { depth = 0.02 }) sign(cf(13.38, 1.8, 0.4, -90), g, 3.2, 0.24, "Nobody can listen in. Often nobody can follow either.", hex("#5A1526"), CREAM, { depth = 0.02 })
	roomLamp(9.6, 0.4, WARM, 1.3)
end

-- Turing: six at the table, one of them is human
do
	local g = kit.group("Turing", G.Meeting)
	local T = cf(17.75, 0, -0.7)
	F.table(T, g, { w = 3.6, d = 1.3, top = hex("#E9EBEC") })
	for i, q in { { -1.15, 1, ORANGE, "happy" }, { 0, 1, hex("#4FA3D1"), "bored" }, { 1.15, 1, YELLOW, "happy" }, { -1.15, -1, hex("#7D858E"), "sleep" }, { 1.15, -1, hex("#5BAA5F"), "happy" } } do
		local X = T * cf(q[1], 0, q[2] * 1.02, q[2] == 1 and 180 or 0) F.pouf(X, g, 0.5, 0.3, INK) E.robot(g, X * cf(0, 0.28, 0), { color = q[3], mood = q[4], tie = true, collide = false, arms = i ~= 4 and { { -0.16, 0.5, 0.42 }, { 0.16, 0.5, 0.42 } } or nil }) local L = T * cf(q[1], 0.75, q[2] * 0.36) B(g, L, { 0.12, 0.004, 0.2 }, { 0, 0, 0 }, K.white, FLAT)
	end
	F.officeChair(T * cf(0, 0, -1.1, 180), g, {}) local n = B(g, T, { 0.34, 0.13, 0.02 }, { 0, 0.81, -0.42 }, K.white, FLAT) F.draw(n, "Front", { { 0, 0, 1, 1, bg = K.white }, { 0.06, 0.14, 0.88, 0.72, text = "Human (probably)", color = K.red } }) F.mug(T * cf(0.42, 0.74, -0.4), g, K.red) for i = 0, 4 do Cyl(g, T, 0.07, 0.14, { ({ -1.4, -0.3, 1.4, -1.35, 0.85 })[i + 1], 0.81, i < 3 and 0.42 or -0.42 }, hex("#3A4047"), METAL) end
	local W = cf(21.83, 0, -0.5, -90)
	F.whiteboard(W * cf(0, 1.65, 0), g, 3, 1.4, { { 0.05, 0.06, 0.8, 0.14, text = "Are you human?", align = "Left", color = K.red }, { 0.05, 0.27, 0.6, 0.1, text = "yes", align = "Left", bold = false }, { 0.05, 0.4, 0.6, 0.1, text = "Yes, of course. Ha. Ha.", align = "Left", bold = false }, { 0.05, 0.53, 0.6, 0.1, text = "01111001 01100101 01110011", align = "Left", bold = false }, { 0.05, 0.66, 0.6, 0.1, text = "Is there cake?", align = "Left", bold = false, color = hex("#2FA36B") }, { 0.62, 0.64, 0.34, 0.13, text = "< that one", color = hex("#2FA36B") } })
	sign(cf(13.6, 2.3, -0.4, 90), g, 3.4, 0.44, "Meeting of six. One is human. Be kind.", hex("#3A4047"), K.white, { depth = 0.02 }) B(g, O, { 0.02, 1.1, 7.2 }, { 13.59, 0.55, -0.3 }, hex("#3A4047"), FLAT)
	-- charging corner: five sockets, five small mats
	for i = 0, 4 do local b = B(g, cf(13.61, 1.3, -2.4 + i * 0.7, 90), { 0.4, 0.4, 0.03 }, { 0, 0, 0 }, K.white, FLAT) F.draw(b, "Back", { { 0.1, 0.1, 0.8, 0.8, bg = hex("#E3E6E8"), corner = 0.5 }, { 0.3, 0.42, 0.14, 0.14, bg = INK, corner = 0.5 }, { 0.56, 0.42, 0.14, 0.14, bg = INK, corner = 0.5 } }) end sign(cf(13.6, 1.72, -1, 90), g, 2.2, 0.18, "Catering", YELLOW, INK, { depth = 0.02 })
	F.plant(cf(21.2, 0, -3.2), g, { kind = "ficus", h = 1.8, pot = K.white }) roomLamp(17.75, 0.2, DAY, 1.4)
end

S.fill(-17.75, 1.9, 0.6, 7, 0.5, hex("#E5D8FF")) S.fill(9.4, 1.9, 0.8, 7, 0.9, WARM) S.fill(17.6, 1.9, 0.9, 7, 0.9)

------------------------------------------------------------------ Testbox Products: break it before the customer does
do
	local g = G.Testbox
	local WHITE, GREY = hex("#F4F5F5"), hex("#B9BEC4")
	local function bench(at, w, d) B(g, at, { w, 0.06, d }, { 0, 0.8, 0 }, WHITE, { shadow = true }) B(g, at, { w - 0.1, 0.72, d - 0.14 }, { 0, 0.42, -0.02 }, GREY, { shadow = false }) B(g, at, { w, 0.05, 0.02 }, { 0, 0.72, d / 2 }, ORANGE, FLAT) for i = 0, math.floor(w / 0.7) - 1 do B(g, at, { 0.58, 0.5, 0.02 }, { -w / 2 + (i + 0.5) * w / math.floor(w / 0.7), 0.4, d / 2 - 0.09 }, hex("#CBD0D5"), FLAT) end end
	local function zone(x1, z1, x2, z2) guide(g, { { x1, z1 }, { x2, z1 }, { x2, z2 }, { x1, z2 }, { x1, z1 } }, YELLOW, 0.08) end
	local function counter(at, w, big, small) local p = B(g, at, { w, w * 0.44, 0.09 }, { 0, 0, 0 }, INK, FLAT) F.draw(p, "Back", { { 0, 0, 1, 1, bg = hex("#12161B") }, { 0.05, 0.1, 0.9, 0.46, text = big, color = hex("#FF9A3D") }, { 0.05, 0.62, 0.9, 0.26, text = small, color = K.white, bold = false } }, true) end
	-- back wall
	local W = cf(-21.84, 0, 10.5, 90) -- local X = -z
	B(g, W, { 8.8, 1.0, 0.02 }, { 0, 0.5, 0.01 }, ORANGE, FLAT) sign(W * cf(0, 3.45, 0.02), g, 6.4, 0.62, "Testbox Products", CONC, INK, { depth = 0.03 }) sign(W * cf(0, 2.95, 0.02), g, 6.4, 0.28, "We break it before you can.", CONC, DEEP, { depth = 0.03 })
	-- 1: button pressers, the first one loves his job
	bench(W * cf(2.2, 0, 0.62), 3.6, 0.8) zone(-21.7, 6.3, -19.6, 10.3)
	for i, x in { 3.1, 1.3 } do
		local P = W * cf(x, 0.83, 0.62)
		B(g, P, { 0.44, 0.1, 0.4 }, { 0, 0.05, 0.1 }, INK, FLAT) Cyl(g, P, 0.3, 0.05, { 0, 0.12, 0.1 }, YELLOW, FLAT) Cyl(g, P, 0.22, i == 1 and 0.1 or 0.03, { 0, 0.16, 0.1 }, i == 1 and K.red or hex("#C98A92"), i == 1 and NEON or FLAT)
		-- arm with a foam finger
		local p = R.on(g, P) Cyl(g, P, 0.24, 0.08, { 0, 0.04, -0.24 }, INK, FLAT) F.ball(g, P, 0.17, { 0, 0.14, -0.24 }, ORANGE, FLAT) p.rod("Arm", { 0, 0.14, -0.24 }, { 0, 0.86, -0.3 }, 0.09, WHITE) F.ball(g, P, 0.15, { 0, 0.86, -0.3 }, ORANGE, FLAT) p.rod("Arm", { 0, 0.86, -0.3 }, { 0, i == 1 and 0.72 or 0.8, 0.1 }, 0.08, WHITE) F.ball(g, P, 0.12, { 0, i == 1 and 0.72 or 0.8, 0.1 }, ORANGE, FLAT)
		B(g, P, { 0.24, 0.24, 0.12 }, { 0, i == 1 and 0.55 or 0.62, 0.1 }, YELLOW, { collide = false, shadow = true }) B(g, P, { 0.09, 0.24, 0.1 }, { 0, i == 1 and 0.33 or 0.4, 0.1 }, YELLOW, FLAT) F.ball(g, P, 0.095, { 0, i == 1 and 0.22 or 0.29, 0.1 }, YELLOW, FLAT)
		counter(W * cf(x, 2.1, 0.05), 1.35, i == 1 and "4 812 377" or "9 999 999", i == 1 and "presses. The button is fine." or "presses. The finger is new.")
	end
	-- 2: manual reader, asleep on page 2
	bench(W * cf(-2.4, 0, 0.62), 3.2, 0.8) E.robot(g, W * cf(-2.4, 0, 1.55, 180), { color = hex("#4FA3D1"), mood = "sleep" })
	do local P = W * cf(-2.4, 0.83, 0.75, 0) for _, s in { -1, 1 } do B(g, P, { 0.34, 0.03, 0.44 }, { s * 0.17, 0.03, 0 }, K.white, { collide = false, shadow = false, rz = s * 6 }) for k = 0, 5 do B(g, P, { 0.24, 0.006, 0.012 }, { s * 0.17, 0.05, -0.14 + k * 0.05 }, GREY, { collide = false, shadow = false, rz = s * 6 }) end end for i = 0, 5 do B(g, W, { 0.4, 0.09, 0.3 }, { -3.55 + math.sin(i) * 0.02, 0.88 + i * 0.09, 0.6 }, ({ K.red, hex("#2C5C93"), YELLOW })[i % 3 + 1], { collide = false, shadow = true, ry = math.sin(i * 3) * 8 }) end end counter(W * cf(-2.4, 2.1, 0.05), 1.35, "Page 2 of 418", "Test: does anybody read the manual?") sign(W * cf(-1.2, 1.35, 0.4), g, 0.7, 0.3, "zzz", CONC, hex("#4FA3D1"), { t = 1 })
	-- 3: drop tester: tower, claw with a phone, a hill of victims
	do
		local P = cf(-17.2, 0, 13.4, 180)
		zone(-18.7, 12, -15.7, 14.8) B(g, P, { 1.9, 0.14, 1.5 }, { 0, 0.07, 0 }, INK, { shadow = true }) E.tiger(g, P * cf(0, 0.07, 0.76), 1.9, 0.12, 9)
		for _, s in { -1, 1 } do B(g, P, { 0.09, 3.3, 0.09 }, { s * 0.85, 1.7, -0.5 }, ORANGE, { shadow = true }) for i = 0, 7 do B(g, P, { 0.014, 0.012, 0.1 }, { s * 0.85, 0.5 + i * 0.36, -0.49 }, K.white, FLAT) end end B(g, P, { 1.8, 0.12, 0.14 }, { 0, 3.35, -0.5 }, ORANGE, FLAT) B(g, P, { 1.7, 0.16, 0.2 }, { 0, 2.6, -0.44 }, INK, FLAT) B(g, P, { 0.1, 0.1, 0.5 }, { 0, 2.6, -0.2 }, C.steel, METAL) for _, s in { -1, 1 } do B(g, P, { 0.03, 0.28, 0.08 }, { s * 0.12, 2.42, 0.06 }, C.steel, { collide = false, shadow = false, material = "Metal", rz = s * -12 }) end
		local ph = B(g, P * cf(0, 2.18, 0.06, 0, 0, 14), { 0.17, 0.34, 0.03 }, { 0, 0, 0 }, BLACK, FLAT) F.draw(ph, "Back", { { 0.06, 0.04, 0.88, 0.92, bg = hex("#6FC3E8") }, { 0.2, 0.3, 0.6, 0.3, text = ":O", color = K.white } }, true)
		for i = 0, 17 do local a, r = i * 2.4, (i % 6) * 0.11 B(g, P * cf(math.cos(a) * r, 0.17 + (17 - i) * 0.013, math.sin(a) * r * 0.8, i * 47, math.sin(i) * 14, math.cos(i * 2) * 12), { 0.17, 0.02, 0.34 }, { 0, 0, 0 }, ({ INK, hex("#59646B"), K.white, ORANGE })[i % 4 + 1], FLAT) end
		counter(P * cf(0, 2.95, -0.42), 1.5, "10 000 falls", "Still full of holiday photos.") F.pouf(P * cf(1.5, 0, 0.3), g, 0.6, 0.4, YELLOW)
		-- a robot with score boards, like at a sports event
		E.robot(g, cf(-14.1, 0, 13.9, -140), { color = YELLOW, mood = "happy", arms = { { -0.42, 0.95, 0.12 }, { 0.42, 0.95, 0.12 } } }) for i, q in { { -0.42, "9.5" }, { 0.42, "8" } } do sign(cf(-14.1, 0, 13.9, -140) * cf(q[1], 1.14, 0.16), g, 0.34, 0.28, q[2], K.white, K.red, { depth = 0.02, size = 0.9 }) end
	end
	-- 4: storm test: a fan with goggles on duty, a plant that does not give up
	do
		local P = cf(-14.6, 0, 9.3, -90)
		zone(-18.6, 8.2, -13.5, 10.4)
		B(g, P, { 0.7, 0.08, 0.6 }, { 0, 0.04, 0 }, INK, { shadow = true }) Cyl(g, P, 0.09, 0.9, { 0, 0.5, 0 }, INK, FLAT) local W2 = P * cf(0, 1.25, 0.1, 0, 90) for i, d in { 1.24, 0.9, 0.5 } do Cyl(g, W2, d, 0.02, { 0, 0.13 + i * 0.006, 0 }, C.steel, { collide = false, shadow = false, material = "Metal", t = 0.72 }) end for i = 0, 15 do B(g, P * cf(0, 1.25, 0.24, 0, 0, i * 22.5), { 0.012, 0.62, 0.02 }, { 0, 0.31, 0 }, C.steel, METAL) B(g, P * cf(0, 1.25, 0.1, 0, 0, i * 22.5), { 0.26, 0.05, 0.3 }, { 0, 0.63, 0 }, ORANGE, FLAT) end for i = 0, 4 do B(g, P * cf(0, 1.25, 0.12, 0, 0, i * 72) * cf(0, 0.3, 0, 24), { 0.24, 0.52, 0.02 }, { 0, 0, 0 }, hex("#3B424B"), { collide = false, shadow = false, t = 0.25 }) end Cyl(g, W2, 0.16, 0.2, { 0, 0.06, 0 }, INK, FLAT)
		-- streaks of wind
		for i = 0, 8 do B(g, P, { 0.014, 0.014, 0.9 + i % 3 * 0.4 }, { math.sin(i * 2.1) * 0.5, 0.95 + (i * 5 % 9) * 0.08, 0.62 + (i % 3) * 0.12 }, K.white, { collide = false, shadow = false, t = 0.45 }) end
		-- palm that leans, tied to a rope, wearing a helmet
		local Q = cf(-17.7, 0, 9.3) local p = R.on(g, Q) Cyl(g, Q, 0.5, 0.44, { 0, 0.22, 0 }, K.red, { shadow = true }) Cyl(g, Q, 0.45, 0.02, { 0, 0.44, 0 }, C.soil, FLAT) p.tube("Stem", { { 0, 0.42, 0 }, { -0.06, 0.8, 0 }, { -0.26, 1.15, 0 }, { -0.6, 1.4, 0 } }, 0.07, hex("#8A6A48"), "Wood", 3)
		for i = 0, 8 do local X = Q * cf(-0.6, 1.4, 0) * cf(0, 0, 0, (i - 4) * 13, 0, (i % 3 - 1) * 9) for k = 0, 2 do B(g, X, { 0.42, 0.014, 0.17 - k * 0.045 }, { -0.16 - k * 0.32, 0.1 - k * k * 0.035, 0 }, ({ C.leaf, C.leaf2, hex("#2F6B3A") })[(i + k) % 3 + 1], { collide = false, shadow = k == 1, rz = -14 + k * 14 }) end end
		U.helmet(Q * cf(-0.56, 1.44, 0, 0, 0, 40), g, YELLOW) p.rod("Rope", { 0, 0.5, 0 }, { 0.9, 0.02, 0.5 }, 0.02, BIRCH) p.rod("Rope", { 0, 0.5, 0 }, { 0.9, 0.02, -0.5 }, 0.02, BIRCH)
		sign(cf(-17.7, 0.24, 9.58), g, 0.44, 0.16, "Bernd", K.white, INK, { depth = 0.02 }) counter(cf(-16.1, 0.62, 8.35, 180, 14), 1.1, "Day 41", "Wind 9. Bernd says no.") B(g, cf(-16.1, 0.3, 8.42), { 0.05, 0.6, 0.05 }, { 0, 0, 0 }, INK, FLAT)
	end
	-- 5: spill robot: coffee over keyboards
	do
		local P = cf(-18.8, 0, 6.6) bench(P * cf(0, 0, 0.1), 1.7, 0.8) local Q = P * cf(0, 0.83, 0.1) Cyl(g, Q, 0.7, 0.03, { 0, 0.015, 0 }, hex("#5A3A24"), FLAT) B(g, Q, { 0.5, 0.04, 0.18 }, { 0, 0.05, 0 }, WHITE, FLAT) for i = 0, 2 do for k = 0, 9 do B(g, Q, { 0.034, 0.016, 0.036 }, { -0.2 + k * 0.045, 0.076, -0.05 + i * 0.05 }, i == 1 and k % 3 == 0 and hex("#5A3A24") or GREY, FLAT) end end
		local A = Q * cf(0.12, 0.48, 0, 0, 0, 105) Cyl(g, A, 0.12, 0.13, { 0, 0, 0 }, K.red, FLAT) Cyl(g, Q, 0.03, 0.36, { 0.04, 0.26, 0 }, hex("#5A3A24"), FLAT) local p = R.on(g, Q) Cyl(g, Q, 0.2, 0.07, { 0.68, 0.035, 0 }, INK, FLAT) p.rod("Arm", { 0.68, 0.06, 0 }, { 0.62, 0.62, 0 }, 0.08, WHITE) F.ball(g, Q, 0.12, { 0.62, 0.62, 0 }, ORANGE, FLAT) p.rod("Arm", { 0.62, 0.62, 0 }, { 0.17, 0.5, 0 }, 0.07, WHITE)
	end
	E.robot(g, cf(-15.6, 0, 11.4, 160), { color = ORANGE, mood = "bored", arms = { { -0.28, 0.42, 0.24 }, { 0.2, 0.5, 0.3 } } }) B(g, cf(-15.6, 0, 11.4, 160), { 0.24, 0.32, 0.02 }, { 0.02, 0.56, 0.32 }, K.white, FLAT)
	for _, q in { { -19.6, 10.5 }, { -14.9, 10.5 } } do S.lamp(q[1], q[2], 5, 90, 8, 1.6, DAY, { h = RH, y = 3.5, w = 0.1, frame = ORANGE }) end S.fill(-17.1, 2.3, 10.5, 10, 0.8)
end

------------------------------------------------------------------ quiet corner: hammock, books, beds for phones
do
	local g = G.Quiet
	local W = cf(-21.84, 0, 18.5, 90) -- local X = -z
	B(g, W, { 6.9, RH, 0.02 }, { 0, RH / 2, 0 }, hex("#24424A"), FLAT) for i = 0, 22 do local a, b = (i * 37 % 66) / 10 - 3.2, 2.4 + (i * 23 % 17) / 10 F.ball(g, W, 0.04 + i % 3 * 0.02, { a, b, 0.02 }, hex("#FFE9B8"), NEON) end
	Cyl(g, W * cf(2.3, 3.2, 0.02, 0, 90), 0.9, 0.02, { 0, 0, 0 }, hex("#FFE9B8"), FLAT) Cyl(g, W * cf(2.08, 3.32, 0.03, 0, 90), 0.8, 0.02, { 0, 0, 0 }, hex("#24424A"), FLAT)
	F.bookcase(W * cf(1.9, 0, 0.2), g, { w = 1.8, h = 1.7, levels = 4 }) sign(W * cf(-1.0, 2.2, 0.03), g, 2.6, 0.34, "Quiet corner. Shhh.", hex("#24424A"), hex("#FFE9B8"), { depth = 0.02 })
	-- beds for phones: six small beds, two are taken
	sign(W * cf(-1.6, 1.62, 0.03), g, 1.9, 0.18, "Phones sleep here", CREAM, INK, { depth = 0.02 }) for r = 0, 1 do B(g, W, { 2.1, 0.04, 0.4 }, { -1.6, 0.62 + r * 0.46, 0.22 }, BIRCH, WOOD) for i = 0, 2 do local P = W * cf(-2.25 + i * 0.65, 0.64 + r * 0.46, 0.22) B(g, P, { 0.3, 0.07, 0.34 }, { 0, 0.05, 0 }, C.walnut, WOOD) B(g, P, { 0.3, 0.2, 0.03 }, { 0, 0.1, -0.17 }, C.walnut, WOOD) B(g, P, { 0.27, 0.04, 0.3 }, { 0, 0.1, 0.0 }, K.white, CLOTH) B(g, P, { 0.18, 0.04, 0.07 }, { 0, 0.135, -0.11 }, CREAM, CLOTH) if (i + r) % 2 == 0 then B(g, P, { 0.1, 0.02, 0.2 }, { 0, 0.15, -0.02 }, BLACK, FLAT) end B(g, P, { 0.28, 0.05, 0.19 }, { 0, 0.14, 0.07 }, ({ K.red, YELLOW, TEAL })[(i + r) % 3 + 1], CLOTH) end end for _, s in { -1, 1 } do B(g, W, { 0.05, 1.1, 0.4 }, { -1.6 + s * 1.05, 0.55, 0.22 }, BIRCH, WOOD) end
	-- hammock between two posts, a pair of shoes below
	do
		local P = cf(-16.6, 0, 19.2, 12)
		local p = R.on(g, P)
		for _, s in { -1, 1 } do B(g, P, { 0.12, 2.0, 0.12 }, { s * 1.95, 1.0, 0 }, C.walnut, { material = "Wood", shadow = true, rz = s * -7 }) B(g, P, { 0.14, 0.08, 1.3 }, { s * 1.86, 0.04, 0 }, C.walnut, { material = "Wood", shadow = false }) for k = -2, 2 do p.rod("Rope", { s * 2.0, 1.62, 0 }, { s * 1.3, 1.08, k * 0.2 }, 0.016, CREAM) end end B(g, P, { 3.8, 0.08, 0.12 }, { 0, 0.04, 0 }, C.walnut, WOOD)
		local function y(x) return 0.6 + 0.29 * (x / 1.3) ^ 2 * 1.65 end
		for i = 0, 12 do local x = -1.2 + i * 0.2 local slope = math.deg(math.atan(0.957 * x / 1.69 )) for k = -2, 2 do B(g, P * cf(x, y(x) + math.abs(k) ^ 2 * 0.045, k * 0.19, 0, -k * 14) * cf(0, 0, 0, 0, 0, slope), { 0.23, 0.03, 0.21 }, { 0, 0, 0 }, ({ ORANGE, CREAM, YELLOW, CREAM })[i % 4 + 1], { collide = k == 0, shadow = k == 0, material = "Fabric" }) end end
		B(g, P * cf(-0.85, 0.92, 0, 0, 0, -24), { 0.34, 0.12, 0.5 }, { 0, 0, 0 }, TEAL, CLOTH) for i, z in { 0.75, 0.95 } do B(g, P * cf(0.5, 0, z, i * 12), { 0.26, 0.08, 0.1 }, { 0, 0.05, 0 }, K.red, FLAT) B(g, P * cf(0.5, 0, z, i * 12), { 0.12, 0.09, 0.1 }, { 0.06, 0.1, 0 }, K.red, FLAT) B(g, P * cf(0.5, 0, z, i * 12), { 0.28, 0.02, 0.11 }, { 0, 0.012, 0 }, K.white, FLAT) end
		-- open book on the belly of nobody
		for _, s in { -1, 1 } do B(g, P * cf(0.35, 0.72, 0, 90), { 0.18, 0.015, 0.25 }, { s * 0.085, 0, 0 }, INK, { collide = false, shadow = false, rz = -s * 22 }) end
	end
	-- round rug, lamp, chair with a blanket, snore meter
	for i, d in { 5.4, 4.6, 3.2 } do Cyl(g, O, d, 0.014, { -16.6, 0.004 + i * 0.002, 19.1 }, ({ TEAL, CREAM, hex("#3C7C84") })[i], CLOTH) end
	F.armchair(cf(-20.4, 0, 21, 140), g, { color = ORANGE, stool = true }) F.floorLamp(cf(-21.3, 0, 21.4, 140), g, { light = true }) F.plant(cf(-12.95, 0, 15.8), g, { kind = "monstera", h = 1.8, pot = K.white }) F.pouf(cf(-13.3, 0, 21.1), g, 0.7, 0.42, YELLOW)
	local m = B(g, cf(-17.6, 1.75, 15.12), { 2.2, 0.62, 0.03 }, { 0, 0, 0 }, INK, FLAT) F.draw(m, "Back", { { 0, 0, 1, 1, bg = INK }, { 0.04, 0.12, 0.6, 0.3, text = "Snore meter", color = K.white, align = "Left" }, { 0.04, 0.58, 0.14, 0.26, bg = hex("#3BE07A") }, { 0.2, 0.58, 0.14, 0.26, bg = hex("#3BE07A") }, { 0.36, 0.58, 0.14, 0.26, bg = YELLOW }, { 0.52, 0.58, 0.14, 0.26, bg = hex("#3B424B") }, { 0.72, 0.2, 0.24, 0.6, text = "34 dB", color = YELLOW } }, true)
	S.fill(-17, 1.8, 18.5, 9, 0.6, hex("#FFE3BD")) F.pendant(cf(-19.4, 2.5, 17.6), g, { d = 0.7, color = CREAM, cable = 1.6, light = { 5.5, 1.4 } })
end

------------------------------------------------------------------ wall of plants between the quiet corner and the cafeteria
do
	local g = G.PlantWall
	local x, z0, z1 = BX, 15.1, 19.6
	for i = 0, 3 do B(g, O, { 0.5, 3.3, 0.07 }, { x, 1.65, z0 + i * 1.5 }, INK, { shadow = true }) end
	for r = 0, 4 do
		local y = 0.2 + r * 0.72
		B(g, O, { 0.46, 0.05, z1 - z0 }, { x, y, (z0 + z1) / 2 }, BIRCH, { material = "Wood", shadow = true }) if r < 4 then B(g, O, { 0.04, 0.5, z1 - z0 - 0.1 }, { x, y + 0.36, (z0 + z1) / 2 }, hex("#3A5A33"), { material = "Grass", shadow = false }) end
		for i = 0, 5 do
			local z = z0 + 0.42 + i * 0.735
			local k = (i * 3 + r * 5) % 7
			for _, s in { -1, 1 } do if r < 4 or s == 1 then E.sprig(cf(x + (r < 4 and s * 0.14 or 0), y + 0.025, z, s * 90), g, { kind = k % 3, h = 0.36 + k % 4 * 0.07, pot = ({ ORANGE, K.white, YELLOW, TEAL, K.red })[(k + r) % 5 + 1] }) end end
		end
	end
	sign(cf(x + 0.26, 1.27, 17.35, 90), g, 1.5, 0.14, "Please water. No, not with coffee.", YELLOW, INK, { depth = 0.02 })
end

------------------------------------------------------------------ cafeteria: counter and kitchen
do
	local g = G.Counter
	local Q = cf(19.1, 0, 13, -90) -- local X = +z, local +Z = guests (-x)
	B(g, Q, { 9.6, 0.9, 0.62 }, { 0, 0.45, 0 }, hex("#E9E2D3"), { shadow = true }) B(g, Q, { 9.7, 0.05, 0.8 }, { 0, 0.92, 0.02 }, hex("#D9D4C8"), { material = "Marble", collide = false, shadow = false })
	for i = 0, 31 do B(g, Q, { 0.24, 0.78, 0.03 }, { -4.65 + i * 0.3, 0.47, 0.32 }, ({ BIRCH, ORANGE, BIRCH, hex("#D4B283"), YELLOW, BIRCH })[i % 6 + 1], WOOD) end B(g, Q, { 9.6, 0.03, 0.02 }, { 0, 0.06, 0.33 }, WARM, NEON)
	B(g, Q, { 9.6, 0.03, 0.3 }, { 0, 0.86, 0.52 }, C.steel, METAL) for i = 0, 3 do Cyl(g, Q * cf(0, 0.885, 0.42 + i * 0.075, 0, 0, 90), 0.02, 9.6, { 0, 0, 0 }, C.steel, METAL) end
	-- trays at the start (z 8.4), three on the way
	for i = 0, 15 do B(g, Q, { 0.34, 0.02, 0.46 }, { -4.45, 0.955 + i * 0.021, -0.02 }, ({ ORANGE, YELLOW, DEEP })[i % 3 + 1], { collide = false, shadow = i == 15, ry = math.sin(i * 3) * 3 }) end
	E.tray(g, Q * cf(-0.5, 0.9, 0.53), 1, YELLOW) E.tray(g, Q * cf(4.2, 0.9, 0.53), 4, ORANGE)
	-- food wells: soup, Kasnocken in a very big pan, schnitzel, green things
	local function label(P, text) B(g, P, { 0.02, 0.2, 0.02 }, { 0, 0.1, 0.3 }, C.steel, METAL) sign(P * cf(0, 0.24, 0.31, 0, -10), g, 0.86, 0.14, text, CREAM, INK, { depth = 0.012 }) end
	do
		local P = Q * cf(-3.35, 0.945, -0.04) Cyl(g, P, 0.5, 0.34, { 0, 0.17, 0 }, C.steel, METAL) Cyl(g, P, 0.45, 0.01, { 0, 0.346, 0 }, hex("#D98F2E"), FLAT) for i = 0, 6 do F.ball(g, P, 0.05, { math.cos(i * 2.2) * 0.13, 0.35, math.sin(i * 2.2) * 0.13 }, i % 2 == 0 and hex("#EE7A24") or C.leaf2, FLAT) end R.on(g, P).rod("Ladle", { 0.1, 0.36, 0 }, { 0.32, 0.72, -0.06 }, 0.025, C.steel, "Metal") sign(P * cf(0, 0.17, 0.262), g, 0.4, 0.14, "Soup. Hot.", K.red, K.white, { depth = 0.01 })
		P = Q * cf(-1.75, 0.945, -0.04) Cyl(g, P, 0.62, 0.09, { 0, 0.045, 0 }, INK, METAL) Cyl(g, P, 0.57, 0.02, { 0, 0.088, 0 }, hex("#EFC65B"), FLAT) for i = 0, 22 do F.oval(g, P, { 0.08, 0.05, 0.06 }, { math.cos(i * 2.4) * math.sqrt(i) * 0.054, 0.11, math.sin(i * 2.4) * math.sqrt(i) * 0.054 }, ({ hex("#F6D77E"), hex("#E9B948"), hex("#B5712E") })[i % 3 + 1]) end B(g, P, { 0.5, 0.04, 0.05 }, { -0.5, 0.07, 0 }, INK, { collide = false, shadow = false, rz = -8 }) label(P * cf(0, 0, 0.02), "Kasnocken, one pan for all")
		P = Q * cf(0.55, 0.945, -0.05) B(g, P, { 1.2, 0.04, 0.5 }, { 0, 0.01, 0 }, C.steel, METAL) for i = 0, 8 do F.oval(g, P, { 0.27, 0.05, 0.19 }, { -0.44 + (i % 5) * 0.22, 0.05 + i // 5 * 0.04, (i % 2) * 0.16 - 0.08 }, i % 3 == 0 and hex("#C48A36") or hex("#D9A24A"), { ry = i * 40 }) end for i = 0, 2 do F.ball(g, P, 0.06, { -0.3 + i * 0.3, 0.1, 0.17 }, YELLOW, FLAT) end label(P, "Schnitzel (Wednesday)")
		P = Q * cf(1.95, 0.945, -0.05) B(g, P, { 1.1, 0.04, 0.5 }, { 0, 0.01, 0 }, C.steel, METAL) for i = 0, 15 do F.oval(g, P, { 0.2, 0.09, 0.15 }, { -0.42 + (i * 5 % 9) * 0.105, 0.06 + (i % 3) * 0.02, -0.12 + (i * 7 % 5) * 0.06 }, ({ C.leaf, C.leaf2, hex("#8CC46A") })[i % 3 + 1]) end for i = 0, 4 do F.ball(g, P, 0.055, { -0.36 + i * 0.18, 0.13, (i % 2) * 0.12 - 0.05 }, K.red, FLAT) end label(P, "Salad. It misses you.")
		-- glass case with cakes
		P = Q * cf(3.4, 0.945, -0.05) for r = 0, 1 do B(g, P, { 1.0, 0.02, 0.44 }, { 0, 0.02 + r * 0.32, 0 }, r == 0 and C.steel or K.glass, r == 0 and METAL or GLASS) end for r = 0, 1 do for i = 0, 2 do local X = P * cf(-0.32 + i * 0.32, 0.03 + r * 0.32, 0) local tone = ({ hex("#5B3420"), hex("#F1D9A8"), hex("#C2566A"), hex("#E8B13E"), hex("#7A4A2C"), K.white })[r * 3 + i + 1] Cyl(g, X, 0.25, 0.1, { 0, 0.055, 0 }, tone, FLAT) Cyl(g, X, 0.26, 0.025, { 0, 0.115, 0 }, i == 1 and hex("#C2566A") or K.white, FLAT) for k = 0, 3 do F.ball(g, X * cf(0, 0, 0, k * 90), 0.035, { 0.08, 0.135, 0 }, K.red, FLAT) end end end for _, s in { -1, 1 } do B(g, P, { 0.02, 0.66, 0.46 }, { s * 0.52, 0.33, 0 }, INK, FLAT) end B(g, P, { 1.06, 0.03, 0.48 }, { 0, 0.67, 0 }, INK, FLAT) B(g, P, { 1.0, 0.62, 0.012 }, { 0, 0.33, 0.23 }, K.glass, GLASS) B(g, P, { 0.96, 0.012, 0.03 }, { 0, 0.65, 0.18 }, WARM, NEON) sign(P * cf(0, 0.74, 0.2), g, 0.9, 0.12, "Calories count from Monday", CREAM, INK, { depth = 0.015 })
	end
	-- glass over the warm food, lamps in it, till at the end
	B(g, Q, { 4.7, 0.36, 0.015 }, { 0.15, 1.5, 0.22 }, K.glass, GLASS) B(g, Q, { 4.7, 0.02, 0.42 }, { 0.15, 1.69, 0.03 }, K.glass, GLASS) for i = 0, 4 do Cyl(g, Q, 0.03, 0.76, { -2.18 + i * 1.165, 1.31, -0.16 }, C.steel, METAL) end B(g, Q, { 4.7, 0.03, 0.06 }, { 0.15, 1.67, -0.16 }, hex("#FFDCA0"), NEON)
	B(g, Q, { 0.34, 0.03, 0.26 }, { 4.45, 0.96, -0.02 }, INK, FLAT) sign(Q * cf(4.45, 1.12, -0.04, 0, -18), g, 0.36, 0.26, "5,90 €", hex("#12241C"), hex("#8CF0B0"), { depth = 0.02, glow = true }) B(g, Q, { 0.05, 0.12, 0.03 }, { 4.45, 1.02, -0.07 }, INK, FLAT) E.bell(g, Q * cf(-2.6, 0.945, 0.2))
	for i, x in { -3.4, -1.75, 0.2, 1.9, 3.5 } do F.pendant(cf(18.85, 2.35, 13 + x), g, { d = 0.42, color = i % 2 == 0 and YELLOW or ORANGE, cable = 1.75, light = (i == 1 or i == 3 or i == 5) and { 4.5, 1.5 } or nil }) end
	-- kitchen wall: tiles, hood with steam, shelves
	local W = cf(21.84, 0, 13, -90) -- faces the room, local X = +z
	B(g, W, { 15.6, RH - 0.02, 0.02 }, { 0, RH / 2, 0 }, hex("#FBF6EA"), FLAT) for i = 0, 25 do B(g, W, { 0.012, 2.4, 0.026 }, { -5.1 + i * 0.41, 1.2, 0.002 }, hex("#E3D8C2"), FLAT) end for i = 0, 10 do B(g, W, { 10.4, 0.012, 0.026 }, { 0, 0.2 + i * 0.21, 0.002 }, hex("#E3D8C2"), FLAT) end
	for i = 0, 11 do B(g, W, { 0.39, 0.19, 0.03 }, { -5 + ((i * 11) % 25) * 0.41 + 0.1, 0.96 + (i * 5 % 6) * 0.21 + 0.055, 0.001 }, i % 2 == 0 and ORANGE or YELLOW, FLAT) end
	B(g, W, { 9.8, 0.9, 0.6 }, { 0, 0.45, 0.31 }, C.steel, { material = "Metal", shadow = false }) B(g, W, { 9.9, 0.04, 0.64 }, { 0, 0.92, 0.32 }, hex("#D3D8DD"), METAL) for i = 0, 11 do B(g, W, { 0.76, 0.72, 0.01 }, { -4.5 + i * 0.82, 0.46, 0.615 }, hex("#C6CBD1"), METAL) B(g, W, { 0.5, 0.02, 0.03 }, { -4.5 + i * 0.82, 0.76, 0.625 }, hex("#8A9099"), METAL) end
	for i, q in { { -1.6, 0.34, 0.3, ORANGE }, { -1.1, 0.26, 0.4 }, { -0.5, 0.42, 0.2 }, { 0.2, 0.3, 0.34, K.red } } do Cyl(g, W, q[2], q[3], { q[1], 0.95 + q[3] / 2, 0.32 }, q[4] or C.steel, METAL) Cyl(g, W, q[2] + 0.02, 0.02, { q[1], 0.96 + q[3], 0.32 }, hex("#E3E7EB"), METAL) F.ball(g, W, 0.045, { q[1], 0.99 + q[3], 0.32 }, INK, FLAT) for k = 0, 2 do F.ball(g, W, 0.14 + k * 0.07, { q[1] + math.sin(k * 2 + i) * 0.06, 1.05 + q[3] + k * 0.12, 0.32 }, K.white, { collide = false, shadow = false, t = 0.72 + k * 0.08 }) end end
	B(g, W, { 2.9, 0.42, 0.7 }, { -0.7, 2.25, 0.36 }, C.steel, METAL) B(g, W, { 2.9, 0.05, 0.72 }, { -0.7, 2.03, 0.36 }, ORANGE, FLAT) B(g, W, { 0.6, 0.36, 0.5 }, { -0.7, 2.62, 0.26 }, C.steel, METAL)
	for _, x in { 2.6, -3.5 } do for r = 0, 1 do B(g, W, { 2.4, 0.04, 0.28 }, { x, 1.5 + r * 0.42, 0.15 }, BIRCH, WOOD) for i = 0, 5 do local X = W * cf(x - 1 + i * 0.4, 1.52 + r * 0.42, 0.15) if (i + r) % 3 == 0 then for k = 0, 3 do Cyl(g, X, 0.24, 0.02, { 0, 0.012 + k * 0.024, 0 }, k % 2 == 0 and K.white or YELLOW, FLAT) end elseif (i + r) % 3 == 1 then Cyl(g, X, 0.13, 0.22, { 0, 0.11, 0 }, ({ K.red, hex("#D98F2E"), C.leaf2 })[(i + r) // 3 + 1], { collide = false, shadow = false, t = 0.1 }) Cyl(g, X, 0.135, 0.03, { 0, 0.235, 0 }, INK, FLAT) else E.sprig(X, g, { h = 0.26 }) end end end end
	-- menu of the week
	local menu = B(g, W * cf(-0.1, 3.36, 0.1), { 7.6, 1.24, 0.08 }, { 0, 0, 0 }, INK, { collide = false, shadow = false, name = "Menu" })
	local art = { { 0, 0, 1, 1, bg = hex("#22282B") }, { 0.02, 0.08, 0.19, 0.24, text = "Menu of the week", color = YELLOW, align = "Left" }, { 0.02, 0.42, 0.18, 0.44, text = "Seconds are free. Thirds need a good story.", color = hex("#C9D0D6"), align = "Left", bold = false } }
	for i, q in { { "Mon", "Soup. It is Monday for the soup too.", "3,20" }, { "Tue", "Kasnocken from the very big pan", "5,40" }, { "Wed", "Schnitzel. The queue starts at 10:40", "6,20" }, { "Thu", "Whatever Wednesday left over", "2,90" }, { "Fri", "Kaiserschmarrn. No meetings today", "5,90" } } do
		local y = 0.07 + (i - 1) * 0.175
		table.insert(art, { 0.24, y, 0.08, 0.14, text = q[1], color = ORANGE, align = "Left" }) table.insert(art, { 0.33, y, 0.53, 0.14, text = q[2], color = K.white, align = "Left", bold = false }) table.insert(art, { 0.88, y, 0.1, 0.14, text = q[3], color = YELLOW, align = "Right" })
	end
	F.draw(menu, "Back", art, true) B(g, W, { 7.7, 0.05, 0.12 }, { -0.1, 4.01, 0.1 }, ORANGE, FLAT)
	-- fridge at the far end, tray return with a small robot
	do local P = cf(21.45, 0, 20.4, -90) B(g, P, { 1.5, 2.1, 0.7 }, { 0, 1.05, 0 }, INK, { shadow = true }) for _, s in { -1, 1 } do B(g, P, { 0.7, 1.8, 0.02 }, { s * 0.36, 1.05, 0.36 }, hex("#D7EEF6"), { collide = false, shadow = false, material = "Neon", t = 0.15 }) for r = 0, 4 do for k = 0, 4 do Cyl(g, P, 0.07, 0.2, { s * 0.36 - 0.26 + k * 0.13, 0.32 + r * 0.34, 0.39 }, ({ ORANGE, K.red, C.leaf2, YELLOW, K.white })[(k + r * 2) % 5 + 1], FLAT) end B(g, P, { 0.68, 0.015, 0.06 }, { s * 0.36, 0.21 + r * 0.34, 0.39 }, C.steel, METAL) end end sign(P * cf(0, 2.0, 0.37), g, 1.4, 0.16, "Label your lunch. We mean you.", YELLOW, INK, { depth = 0.02 }) end
	do local P = cf(18.7, 0, 21.2, 180) B(g, P, { 1.1, 1.7, 0.6 }, { 0, 0.85, 0 }, C.steel, { material = "Metal", shadow = true }) for i = 0, 3 do B(g, P, { 0.94, 0.26, 0.02 }, { 0, 0.4 + i * 0.36, 0.3 }, INK, FLAT) if i < 3 then E.tray(g, P * cf(0, 0.29 + i * 0.36, 0.22), 5, ({ ORANGE, YELLOW, DEEP })[i + 1]) end end sign(P * cf(0, 1.8, 0), g, 1.0, 0.2, "Trays come home here", ORANGE, INK) E.robot(g, cf(17.3, 0, 21.0, 170), { color = YELLOW, mood = "busy", arms = { { -0.18, 0.6, 0.34 }, { 0.18, 0.6, 0.34 } } }) E.tray(g, cf(17.3, 0, 21.0, 170) * cf(0, 0.63, 0.4), 5, K.red) end
end

------------------------------------------------------------------ cafeteria: coffee, tables, sofas
do
	local g = G.Cafeteria
	-- coffee: a normal, very expensive machine and a bag of cheap beans
	local M = cf(11.2, 0, 6.08)
	U.slats(g, M, 7.4, 0.05, 3.3, 0.2, 0.03) B(g, M, { 5.4, 0.9, 0.56 }, { 0, 0.45, 0.32 }, K.white, { shadow = true }) B(g, M, { 5.5, 0.05, 0.62 }, { 0, 0.92, 0.33 }, C.walnut, WOOD) for i = 0, 7 do B(g, M, { 0.64, 0.72, 0.01 }, { -2.34 + i * 0.67, 0.48, 0.605 }, i % 3 == 1 and ORANGE or hex("#F2EFE8"), FLAT) B(g, M, { 0.24, 0.015, 0.02 }, { -2.34 + i * 0.67, 0.8, 0.612 }, INK, FLAT) end
	F.coffeeMachine(M * cf(-0.7, 0.945, 0.34), g) for _, s in { -1, 1 } do Cyl(g, M, 0.04, 0.5, { -0.7 + s * 0.62, 1.19, 0.62 }, hex("#D9B45A"), METAL) F.ball(g, M, 0.06, { -0.7 + s * 0.62, 1.46, 0.62 }, hex("#D9B45A"), METAL) end R.on(g, M).tube("Rope", { { -1.32, 1.4, 0.62 }, { -0.7, 1.2, 0.68 }, { -0.08, 1.4, 0.62 } }, 0.035, ROSE, "Fabric", 4)
	F.cheapBeans(M * cf(0.62, 0.945, 0.3, -8), g) F.cheapBeans(M * cf(0.92, 0.945, 0.26, 12), g) F.cheapBeans(M * cf(0.78, 0.945, 0.52, 25), g, { lying = true })
	sign(M * cf(-0.7, 2.06, 0.06), g, 1.9, 0.4, "Machine: 11.900 €", INK, YELLOW, { depth = 0.02 }) sign(M * cf(1.1, 2.06, 0.06), g, 1.5, 0.4, "Beans: 2,49 €", YELLOW, INK, { depth = 0.02 }) sign(M * cf(0, 2.75, 0.06), g, 4.4, 0.42, "Good things need balance", ORANGE, K.white, { depth = 0.03 })
	for i = 0, 11 do F.mug(M * cf(1.6 + (i % 4) * 0.13, 0.945 + i // 4 * 0.1, 0.26, i * 50), g, ({ ORANGE, K.white, YELLOW, K.red })[(i * 3) % 4 + 1]) end for i = 0, 2 do B(g, M, { 0.3, 0.02, 0.2 }, { -2.0 + i * 0.36, 0.955, 0.34 }, BIRCH, WOOD) Cyl(g, M, 0.12, 0.13, { -2.0 + i * 0.36, 1.03, 0.34 }, ({ hex("#E8D5A8"), K.white, hex("#8A5F3C") })[i + 1], FLAT) end sign(M * cf(-1.64, 1.26, 0.06), g, 0.9, 0.16, "Sugar, milk, courage", CREAM, INK, { depth = 0.012 })
	for _, x in { -1.9, 1.9 } do S.spot(11.2 + x, 7.8, 11.2 + x * 0.6, 1.3, 6.4, 5, 1.6, { y = 3.7, ceiling = RH, angle = 70 }) end
	-- long tables
	for t, x in { 9.3, 13.6 } do
		local len, z0 = 6.0, 12.6
		B(g, cf(x, 0, z0), { 0.95, 0.07, len }, { 0, 0.72, 0 }, C.oak, { material = "Wood", shadow = true }) B(g, cf(x, 0, z0), { 0.12, 0.12, len - 0.6 }, { 0, 0.62, 0 }, INK, FLAT)
		for _, z in { z0 - 2.2, z0 + 2.2 } do B(g, O, { 0.7, 0.05, 0.1 }, { x, 0.025, z }, INK, FLAT) for _, s in { -1, 1 } do B(g, cf(x + s * 0.2, 0.35, z), { 0.06, 0.74, 0.08 }, { 0, 0, 0 }, INK, { collide = false, shadow = false, rz = s * 22 }) end end
		for k = 0, 4 do for _, s in { -1, 1 } do
			local z, tone = z0 - 2.3 + k * 1.15, (k + t + s) % 3 == 0 and ORANGE or (k + s) % 2 == 0 and YELLOW or hex("#59646B")
			local eats = (t == 1 and (k == 1 or k == 3 and s == -1)) or (t == 2 and (k == 2 and s == 1 or k == 3 and s == -1))
			if eats then E.guest(g, cf(x + s * 0.66, 0, z, s * 90), tone) E.tray(g, cf(x + s * 0.24, 0.755, z, s * 90), (t + k + s) % 4 + 1, k % 2 == 0 and ORANGE or YELLOW) else F.chair(cf(x + s * 0.74, 0, z, s * 90 + math.sin(k * 3 + t) * 9), g, { color = tone }) end
		end end
		for _, z in { z0 - 1.7, z0 + 1.7 } do Cyl(g, cf(x, 0, z), 0.1, 0.17, { 0, 0.84, 0 }, ORANGE, FLAT) for i = 0, 4 do local a = i * 1.256 R.on(g, cf(x, 0, z)).rod("Stem", { 0, 0.9, 0 }, { math.cos(a) * 0.07, 1.06 + i * 0.015, math.sin(a) * 0.07 }, 0.012, C.leaf) F.ball(g, cf(x, 0, z), 0.07, { math.cos(a) * 0.07, 1.08 + i * 0.015, math.sin(a) * 0.07 }, i % 2 == 0 and YELLOW or K.white, FLAT) end end
		for _, z in { z0 - 2, z0, z0 + 2 } do F.pendant(cf(x, 2.3, z), g, { d = 0.5, color = z == z0 and CREAM or ORANGE, cable = 1.45, light = z == z0 and { 6, 1.6 } or nil }) end
	end
	sign(cf(9.3, 0.84, 15.35, 0, -12), g, 0.6, 0.16, "Talking about work: 1 €", CREAM, INK, { depth = 0.015 }) Cyl(g, O, 0.16, 0.2, { 9.02, 0.86, 15.2 }, hex("#CFE8F0"), GLASS) for i = 0, 7 do Cyl(g, cf(9.02 + math.sin(i * 2) * 0.03, 0.78 + i * 0.016, 15.2 + math.cos(i * 3) * 0.03), 0.05, 0.01, { 0, 0, 0 }, YELLOW, METAL) end
	-- small tables at the window
	for i, x in { 1.6, 8.6, 12, 15.2 } do
		local z = 19.9
		F.table(cf(x, 0, z), g, { round = true, w = 0.9, top = i % 2 == 0 and hex("#F6EFE0") or C.oak }) for k = 0, 1 do local a = k * 180 + 90 local X = cf(x, 0, z, a) * cf(0, 0, 0.72) if (i == 1 and k == 0) or (i == 3 and k == 1) then E.guest(g, cf(x, 0, z, a) * cf(0, 0, 0.66), TEAL) E.tray(g, cf(x, 0.745, z, a) * cf(0, 0, 0.2), i % 4 + 1) else F.chair(X, g, { color = ({ YELLOW, TEAL, ORANGE })[(i + k) % 3 + 1] }) end end
		E.sprig(cf(x, 0.745, z), g, { h = 0.24, pot = ORANGE })
	end
	-- a tree in the middle, a round bench around it
	do
		local P = cf(3.6, 0, 11.0) Cyl(g, P, 1.5, 0.5, { 0, 0.25, 0 }, K.white, { shadow = true }) Cyl(g, P, 1.42, 0.03, { 0, 0.5, 0 }, C.soil, FLAT) for i = 0, 11 do local X = P * cf(0, 0, 0, i * 30) * cf(0, 0, 1.08) B(g, X, { 0.6, 0.07, 0.5 }, { 0, 0.44, 0 }, i % 4 == 0 and ORANGE or BIRCH, { material = "Wood", shadow = true }) if i % 2 == 0 then B(g, X, { 0.06, 0.42, 0.34 }, { 0.26, 0.21, 0 }, INK, FLAT) end end
		local p = R.on(g, P) p.tube("Trunk", { { 0, 0.48, 0 }, { 0.1, 1.3, 0.05 }, { -0.02, 2.2, 0 } }, 0.2, hex("#6A4C36"), "Wood", 3) for i = 0, 3 do local a = i * 1.57 + 0.5 p.rod("Branch", { 0, 2.0, 0 }, { math.cos(a) * 0.8, 2.75, math.sin(a) * 0.8 }, 0.09, hex("#6A4C36"), "Wood") end
		for i = 0, 17 do local u = 1 - i / 17 * 1.5 local r0 = math.sqrt(math.max(0, 1 - u * u)) F.oval(g, P * cf(math.cos(i * 2.4) * r0 * 0.95, 2.95 + u * 0.5, math.sin(i * 2.4) * r0 * 0.95), { 0.95, 0.62, 0.95 }, { 0, 0, 0 }, ({ hex("#4B7A34"), hex("#5D9140"), hex("#74A84C"), hex("#8ABB5A") })[i % 4 + 1], { material = "LeafyGrass", shadow = i % 3 == 0 }) end for i = 0, 5 do F.ball(g, P, 0.13, { math.cos(i * 2.1) * 1.2, 2.72 + i % 3 * 0.12, math.sin(i * 2.1) * 1.2 }, i % 2 == 0 and ORANGE or YELLOW, FLAT) end
	end
	-- high table for people who are leaving in a minute, since an hour
	do local P = cf(-1.4, 0, 16.6, 90) B(g, P, { 2.8, 0.07, 0.7 }, { 0, 1.05, 0 }, C.walnut, { material = "Wood", shadow = true }) for _, q in { -1, 1 } do B(g, P, { 0.08, 1.02, 0.5 }, { q * 1.2, 0.51, 0 }, INK, { shadow = true }) end for i = 0, 2 do for _, q in { -1, 1 } do F.barStool(P * cf(-0.8 + i * 0.8, 0, q * 0.68), g, ({ ORANGE, YELLOW, TEAL })[(i + (q == 1 and 1 or 0)) % 3 + 1]) end end F.laptop(P * cf(0.6, 1.085, -0.08, 180), g) F.mug(P * cf(0.1, 1.085, 0.12, 40), g, ORANGE) F.mug(P * cf(-0.8, 1.085, -0.1, 140), g, K.white) sign(P * cf(-0.4, 1.17, 0.1, 0, -14), g, 0.7, 0.16, "Only one minute", CREAM, INK, { depth = 0.015 }) end
	-- table for short meetings: very low, very small chairs
	do local P = cf(3.9, 0, 15.6, 20) F.table(P, g, { w = 0.8, d = 0.55, h = 0.36, top = YELLOW }) for k = 0, 3 do local X = P * cf(0, 0, 0, k * 90) * cf(0, 0, k % 2 == 0 and 0.5 or 0.62) B(g, X, { 0.24, 0.03, 0.22 }, { 0, 0.22, 0 }, ({ K.red, ORANGE, TEAL, K.white })[k + 1], FLAT) B(g, X, { 0.24, 0.22, 0.03 }, { 0, 0.33, 0.1 }, ({ K.red, ORANGE, TEAL, K.white })[k + 1], FLAT) for _, a in { -1, 1 } do for _, b in { -1, 1 } do B(g, X, { 0.02, 0.21, 0.02 }, { a * 0.1, 0.105, b * 0.09 }, C.steel, METAL) end end end F.laptop(P * cf(0, 0.36, 0, 180), g) sign(P * cf(0, 0.62, -0.5), g, 0.9, 0.2, "Table for short meetings", INK, YELLOW, { depth = 0.02 }) for _, s in { -1, 1 } do B(g, P, { 0.02, 0.52, 0.02 }, { s * 0.4, 0.26, -0.5 }, INK, FLAT) end end
	-- museum of the last piece of cake
	do local P = cf(5.0, 0, 6.6) B(g, P, { 1.9, 1.0, 0.5 }, { 0, 0.5, 0 }, INK, { shadow = true }) B(g, P, { 1.94, 0.04, 0.54 }, { 0, 1.02, 0 }, hex("#D9B45A"), METAL) for _, s in { -1, 0, 1 } do local X = P * cf(s * 0.6, 1.04, 0) B(g, X, { 0.36, 0.07, 0.32 }, { 0, 0.035, 0 }, ROSE, CLOTH) if s == -1 then B(g, X, { 0.16, 0.1, 0.1 }, { 0, 0.12, 0 }, hex("#5B3420"), FLAT) B(g, X, { 0.16, 0.02, 0.1 }, { 0, 0.175, 0 }, K.white, FLAT) F.ball(g, X, 0.04, { 0, 0.2, 0 }, K.red, FLAT) elseif s == 0 then for i = 0, 6 do F.ball(g, X, 0.02, { math.sin(i * 4) * 0.08, 0.08, math.cos(i * 3) * 0.07 }, hex("#B97A35"), FLAT) end else F.leberkaessemmel(X * cf(0, 0.07, 0), g) end B(g, X, { 0.42, 0.4, 0.38 }, { 0, 0.21, 0 }, K.glass, { collide = false, shadow = false, material = "Glass", t = 0.8 }) sign(P * cf(s * 0.6, 0.8, 0.255), g, 0.54, 0.24, ({ "Last piece, since 2019. Nobody dared.", "Last piece, 2021. Somebody dared.", "Semmel, 11:58. Still warm." })[s + 2], CREAM, INK, { depth = 0.012 }) end sign(P * cf(0, 0.5, 0.255), g, 1.6, 0.18, "Museum of the last piece", INK, hex("#D9B45A"), { depth = 0.012 }) end
	-- sofa corner on a round rug, with a fire that needs no wood
	do
		local X, Z = -7.4, 17.3
		for i, d in { 6.6, 6, 4.4, 2.4 } do Cyl(g, O, d, 0.014, { X, 0.003 + i * 0.002, Z }, ({ DEEP, CREAM, ORANGE, YELLOW })[i], CLOTH) end
		F.sofa(cf(X - 2.7, 0, Z, 90), g, { w = 2.6, color = DEEP }) F.sofa(cf(X, 0, Z + 2.6, 180), g, { w = 2.4, color = TEAL }) F.armchair(cf(X + 2.6, 0, Z + 1.2, -110), g, { color = YELLOW, stool = true }) F.pouf(cf(X + 2.3, 0, Z - 1.4), g, 0.8, 0.42, K.white) F.pouf(cf(X + 1.2, 0, Z - 2.4), g, 0.65, 0.42, ORANGE)
		F.table(cf(X, 0, Z), g, { round = true, w = 1.3, h = 0.42, top = C.walnut }) Cyl(g, cf(X, 0, Z), 0.36, 0.05, { 0, 0.445, 0 }, INK, FLAT) for i = 0, 4 do Cyl(g, cf(X, 0, Z), 0.05, 0.1 + i % 3 * 0.05, { math.cos(i * 1.25) * 0.1, 0.52 + i % 3 * 0.025, math.sin(i * 1.25) * 0.1 }, CREAM, FLAT) F.oval(g, cf(X, 0, Z), { 0.03, 0.06, 0.03 }, { math.cos(i * 1.25) * 0.1, 0.61 + i % 3 * 0.05, math.sin(i * 1.25) * 0.1 }, hex("#FFB648"), { material = "Neon" }) end F.mug(cf(X + 0.45, 0.42, Z + 0.2, 60), g, YELLOW) for i = 0, 3 do B(g, cf(X - 0.42, 0.42, Z - 0.2, i * 9), { 0.22, 0.012, 0.3 }, { 0, 0.008 + i * 0.013, 0 }, ({ K.red, K.white, TEAL, YELLOW })[i + 1], FLAT) end
	end
	-- lunch bell and board games at the glass box
	do local P = cf(BX + 0.32, 0, 12.9, 90) B(g, P, { 2.6, 0.9, 0.4 }, { 0, 0.45, 0 }, BIRCH, { material = "Wood", shadow = true }) for i = 0, 2 do B(g, P, { 0.8, 0.34, 0.02 }, { -0.86 + i * 0.86, 0.66, 0.2 }, INK, FLAT) for k = 0, 4 do B(g, P, { 0.7 - k % 2 * 0.1, 0.05, 0.03 }, { -0.86 + i * 0.86, 0.52 + k * 0.055, 0.2 }, ({ K.red, YELLOW, TEAL, K.white, ORANGE })[(k + i * 2) % 5 + 1], FLAT) end end sign(P * cf(0, 1.02, 0.05, 0, -12), g, 1.4, 0.2, "Board games: all pieces but one", YELLOW, INK, { depth = 0.02 }) end
	-- kicker table
	do
		local P = cf(-5.4, 0, 9.4, 90) B(g, P, { 1.4, 0.3, 0.76 }, { 0, 0.74, 0 }, DEEP, { shadow = true }) B(g, P, { 1.28, 0.02, 0.64 }, { 0, 0.885, 0 }, hex("#3F8F4F"), FLAT) for _, s in { -1, 1 } do B(g, P, { 1.4, 0.1, 0.06 }, { 0, 0.93, s * 0.35 }, C.walnut, WOOD) B(g, P, { 0.06, 0.1, 0.76 }, { s * 0.67, 0.93, 0 }, C.walnut, WOOD) for _, q in { -1, 1 } do B(g, P, { 0.09, 0.62, 0.09 }, { s * 0.58, 0.31, q * 0.28 }, INK, { shadow = false }) end end
		for i = 0, 7 do local x = -0.52 + i * 0.149 Cyl(g, P * cf(x, 0.98, 0, 0, 90), 0.02, 1.2, { 0, 0, 0 }, C.steel, METAL) Cyl(g, P * cf(x, 0.98, (i % 2 == 0 and 1 or -1) * 0.62, 0, 90), 0.045, 0.14, { 0, 0, 0 }, INK, FLAT) for k = 1, ({ 1, 2, 3, 5, 5, 3, 2, 1 })[i + 1] do local n = ({ 1, 2, 3, 5, 5, 3, 2, 1 })[i + 1] B(g, P, { 0.03, 0.12, 0.035 }, { x, 0.955, (k - (n + 1) / 2) * 0.6 / math.max(n, 2) }, (i == 0 or i == 1 or i == 3 or i == 5) and K.red or YELLOW, FLAT) end end
		F.ball(g, P, 0.035, { 0.1, 0.91, 0.05 }, K.white, FLAT) sign(cf(BX + 0.12, 2.05, 9.4, 90), g, 2.6, 0.36, "Testbox 7 : 6 Kitchen", INK, YELLOW, { depth = 0.03 })
		F.pendant(cf(-5.4, 2.4, 9.4), g, { d = 0.6, color = K.red, cable = 1.7, light = { 5.5, 1.5 } })
	end
	F.plant(cf(-2.9, 0, 6.8), g, { kind = "palm", h = 2.6, pot = K.white }) F.plant(cf(2.9, 0, 6.8), g, { kind = "ficus", h = 2.2, pot = ORANGE }) F.plant(cf(-2.2, 0, 21.2), g, { kind = "monstera", h = 1.9, pot = YELLOW }) F.recycling(cf(15.5, 0, 6.45), g)
	-- colleague of the month: the coffee machine, twelve times
	local c = B(g, cf(17.9, 1.9, 6.1), { 1.9, 1.2, 0.04 }, { 0, 0, 0 }, CREAM, FLAT) local art = { { 0, 0, 1, 1, bg = CREAM }, { 0.04, 0.04, 0.92, 0.16, text = "Colleague of the month" } } for i = 0, 7 do local x, y = 0.05 + (i % 4) * 0.235, 0.25 + i // 4 * 0.37 table.insert(art, { x, y, 0.2, 0.33, bg = ({ ORANGE, YELLOW })[(i + i // 4) % 2 + 1] }) table.insert(art, { x + 0.055, y + 0.05, 0.09, 0.2, bg = INK, corner = 0.1 }) table.insert(art, { x + 0.07, y + 0.08, 0.06, 0.05, bg = hex("#6FC3E8") }) table.insert(art, { x + 0.08, y + 0.17, 0.04, 0.05, bg = K.white }) end F.draw(c, "Back", art)
end

------------------------------------------------------------------ terrace: closed, because of the pigeons
do
	local g = G.Terrace
	S.slab(-22, 22.15, 22, 26.5, -0.06, 0.4, hex("#B08D5E"), "WoodPlanks", { name = "TerraceFloor", parent = g }) for i = 0, 21 do B(g, O, { 0.02, 0.01, 4.3 }, { -21 + i * 2, -0.055, 24.3 }, hex("#8D6E46"), FLAT) end
	for i = 0, 22 do B(g, O, { 0.05, 1.05, 0.05 }, { -22 + i * 2, 0.45, 26.3 }, INK, FLAT) end B(g, O, { 44, 0.06, 0.08 }, { 0, 0.98, 26.3 }, C.walnut, WOOD) B(g, O, { 44, 0.8, 0.02 }, { 0, 0.5, 26.3 }, K.glass, GLASS)
	local function pigeon(at, tone)
		F.oval(g, at, { 0.16, 0.15, 0.27 }, { 0, 0.15, 0 }, tone or hex("#8E98A3")) F.ball(g, at, 0.1, { 0, 0.27, 0.11 }, hex("#5F6E7C"), FLAT) F.oval(g, at, { 0.1, 0.1, 0.09 }, { 0, 0.21, 0.09 }, hex("#5E8D7B")) B(g, at, { 0.02, 0.018, 0.05 }, { 0, 0.265, 0.175 }, YELLOW, FLAT) B(g, at, { 0.09, 0.02, 0.14 }, { 0, 0.15, -0.17 }, hex("#5F6E7C"), FLAT) for _, s in { -1, 1 } do B(g, at, { 0.012, 0.08, 0.012 }, { s * 0.035, 0.04, 0.01 }, ORANGE, FLAT) F.ball(g, at, 0.022, { s * 0.042, 0.28, 0.13 }, INK, FLAT) end
	end
	local T = cf(8, -0.06, 24.2) F.table(T, g, { w = 1.6, d = 0.8, top = C.oak }) for i, q in { { -0.5, 0.1, 170 }, { 0.1, -0.1, 200 }, { 0.55, 0.15, 150 } } do pigeon(T * cf(q[1], 0.74, q[2], q[3]), i == 2 and hex("#D9DDE1") or nil) end E.tray(g, T * cf(-0.1, 0.74, 0.25), 5, ORANGE) for _, s in { -1, 1 } do F.chair(T * cf(s * 1.15, 0, 0, s * 90), g, { color = YELLOW }) pigeon(T * cf(s * 1.15, 0.46, 0, 180 - s * 20)) end
	pigeon(cf(5.0, -0.06, 22.75, 180), hex("#D9DDE1")) pigeon(cf(5.9, -0.06, 23.1, 200)) pigeon(cf(2.6, 1.01, 26.3, 180)) pigeon(cf(3.1, 1.01, 26.3, 160)) pigeon(cf(-6.2, 1.01, 26.3, 190))
	for i, x in { -12, 1, 14.5 } do local P = cf(x, -0.06, 24.6) Cyl(g, P, 0.05, 2.5, { 0, 1.25, 0 }, C.walnut, WOOD) for k = 0, 4 do Cyl(g, P, 2.5 - k * 0.5, 0.09, { 0, 2.25 + k * 0.08, 0 }, ({ ORANGE, YELLOW, K.white })[(i + k) % 3 + 1], FLAT) end Cyl(g, P, 0.5, 0.08, { 0, 0.04, 0 }, INK, FLAT) end
	local n = B(G.Doors, cf(5.2, 1.55, 21.95, 180), { 1.1, 0.5, 0.05 }, { 0, 0, 0 }, YELLOW, { collide = false, shadow = false, name = "TerraceNote" }) F.draw(n, "Back", { { 0, 0, 1, 1, bg = YELLOW }, { 0.05, 0.08, 0.9, 0.4, text = "Terrace closed" }, { 0.05, 0.52, 0.9, 0.4, text = "Somebody fed the pigeon. The pigeon has friends.", bold = false } })
end

------------------------------------------------------------------ outside
do
	local g = require("../lib/outlook")(root, { base = -8.2, seed = 81 })
	for i, q in { { -12, 34, 1.8 } } do R.tree(cf(q[1], -8.2, q[2], i * 70), g, q[3], i % 2 == 0 and "light" or "oak", i * 5, 8) end
	for i = 0, 3 do F.oval(g, O, { 60, 16 + i % 2 * 7, 26 }, { -48 + i * 32, -8, -62 - i % 2 * 12 }, i % 2 == 0 and hex("#86AE6C") or hex("#6F9C64"), { material = "Grass" }) end
	for i = 0, 4 do R.pine(cf(-22 + i * 11 + i % 2 * 1.5, -8.2, -19 - (i * 5 % 4) * 4), g, 9 + (i * 3 % 4), i + 3) end
end

S.save("assets/maps/EF8Top.rbxm", 26000)
