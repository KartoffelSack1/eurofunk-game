-- EF2, first floor: store and test lab. Run in the project folder: lune run build/maps/ef2first.luau
-- Meters, origin = lift door, +X right, +Z into the floor (towards the windows and the sun), floor top y = 0.
-- S.save moves everything to x = 28000 studs. No tasks here: people look around and find things. Plan:
--   z -6 .. 3.4     packing corner (x -22 .. -5), lift lobby (x -5 .. 5), Kaffeekueche (x 5 .. 15), Store 3 (closed)
--   z  3.4 .. 6     corridor from x -22 (window) to 22 (closed bridge to EF8)
--   z  6 .. 22      Lager (x -22 .. 6, 5.2 m high) with high shelves | test lab (x 6 .. 22)
-- Mood: navy and yellow, concrete, steel shelves, cardboard everywhere.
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
local GLASS = { collide = false, shadow = false, material = "Glass", t = 0.72 }

local root = kit.group("EF2First", nil)
local H, HH, LH = 3.2, 5.2, 4.2 -- ceilings: lobby, Lager, test lab
local S = Shell.new(root, { h = H, wall = hex("#EEEFEF") })
local G = S.G
local IN, OUT = 0.12, 0.3
local WARM, DAY, COLD = Shell.WARM, Shell.DAY, Shell.COLD
local YELLOW, INK, NAVY, BLUE = hex("#F5C024"), hex("#22262C"), hex("#1D3148"), hex("#2C5C93")
local KRAFT, KRAFT2, KRAFT3, ORANGE = hex("#C99C66"), hex("#B98A55"), hex("#D9B380"), hex("#EE7A2B")
local CREAM, STEEL, PANEL, SNOW = hex("#F6F0E2"), hex("#A7ADB4"), hex("#DFE2E4"), hex("#F7FBFF")

------------------------------------------------------------------ floors
do
	S.slab(-22.3, -6.3, 22.3, 22.3, -0.08, 0.5, hex("#8D9094"), "Concrete", { name = "Foundation" })
	S.slab(-5, -0.1, 5, 3.4, 0, 0.1, hex("#A3A8AC"), "Concrete", { name = "LobbyFloor" })
	S.slab(-22, 3.4, 22, 6, 0, 0.1, hex("#A3A8AC"), "Concrete", { name = "CorridorFloor" })
	S.slab(-22, -6, -5, 3.4, 0.002, 0.1, hex("#8E949A"), "Concrete", { name = "PackingFloor" })
	S.slab(5, -4, 15, 3.4, 0.002, 0.1, hex("#CDA876"), "WoodPlanks", { name = "KitchenFloor" })
	S.slab(15, -4, 22, 3.4, 0, 0.1, hex("#8E949A"), "Concrete", { name = "StoreFloor" })
	S.slab(-22, 6, 6, 22, 0, 0.1, hex("#9BA1A6"), "Concrete", { name = "LagerFloor" })
	S.slab(6, 6, 22, 22, 0, 0.1, hex("#D5D9DB"), "SmoothPlastic", { name = "LabFloor" })
	S.slab(22, 3.4, 29, 6, 0, 0.1, hex("#8D9094"), "Concrete", { name = "BridgeFloor" })
	S.tiles(-22, 3.4, 22, 6, 2, 1.3, { hex("#989DA2"), hex("#AEB3B6") }, 4, "Concrete", 5) S.tiles(-22, 6, 6, 22, 4, 4, { hex("#92989D"), hex("#A3A9AD") }, 5, "Concrete", 4)
	S.joints(6, 6, 22, 22, 2, hex("#BCC2C6")) S.tiles(5, -4, 15, 3.4, 2, 0.6, { hex("#C29B68"), hex("#D7B583") }, 3, "WoodPlanks", 2)
end

------------------------------------------------------------------ walls
do
	local tin = { color = PANEL }
	local function wall(x1, z1, x2, z2, o) if o.color == nil then o.color = tin.color end S.wall(x1, z1, x2, z2, o) end
	wall(-5, 0, 5, 0, { h = H + IN }) wall(-5, -6, -5, 3.4, { h = H + IN }) wall(5, -4, 5, 3.4, { h = H + IN })
	wall(-22, -6, -5, -6, { h = H + IN, t = OUT, inn = 1, ops = { { at = -17.8, w = 5, kind = "window", sill = 1.3, blind = 1 }, { at = -9.2, w = 5, kind = "window", sill = 1.3, blind = 1 } } }) wall(-22, -6, -22, 3.4, { h = H + IN, t = OUT })
	wall(5, -4, 15, -4, { h = H + IN, t = OUT, inn = 1, ops = { { at = 11.9, w = 3.4, kind = "window", sill = 1.2, blind = 2 } } }) wall(15, -4, 15, 3.4, { h = H + IN }) wall(22, -4, 22, 3.4, { h = H + IN, t = OUT }) wall(15, -4, 22, -4, { h = H + IN, t = OUT })
	wall(15, 3.4, 22, 3.4, { h = H + IN, ops = { { at = 17.2, w = 1.2, kind = "door", id = "Store 3", locked = true, sign = "Store 3: even more screws", color = hex("#53606C"), side = 1 } } })
	-- corridor ends: a window and the closed bridge
	S.glass(-22, 3.4, -22, 6, { frost = false, post = 1.3 })
	S.glass(22, 3.4, 22, 6, { ops = { { at = 4.7, w = 1.3, id = "Bridge to EF8", locked = true, side = 1 } }, post = 0.6 })
	-- Lager: solid, with a wide opening opposite the lift
	wall(-22, 6, -2.4, 6, { h = HH + IN, color = NAVY }) wall(2.4, 6, 6, 6, { h = HH + IN, color = NAVY })
	B(G.Walls, O, { 4.8, HH - 2.9 + 0.1, 0.16 }, { 0, (HH + 2.9) / 2, 6 }, YELLOW, { name = "Wall", shadow = false })
	wall(6, 6, 6, 22, { h = HH + IN }) S.wall(-22, 6, -22, 22, { h = HH + IN, t = OUT, color = PANEL })
	S.wall(-22, 22, 6, 22, { h = HH + IN, t = OUT, color = PANEL, ops = { { at = -15.5, w = 9, kind = "window", sill = 3.1, top = 4.8 }, { at = -2, w = 10, kind = "window", sill = 3.1, top = 4.8 } } })
	-- lab: glass to the corridor and to the valley
	S.glass(6, 6, 22, 6, { h = LH, frost = false, post = 1.7, rails = { 2.5 }, ops = { { at = 14, w = 1.8, id = "TestLab", double = true, side = -1, readerX = 1.2 } } })
	S.glass(6, 22, 22, 22, { h = LH, frost = false, post = 2, rails = { 0.9, 3.2 } }) S.wall(22, 6, 22, 22, { h = LH + IN, t = OUT, color = PANEL })
	B(G.Walls, O, { 16.2, HH - LH + 0.1, 0.16 }, { 14, (HH + LH) / 2 + 0.05, 6 }, PANEL, { name = "Wall", shadow = false })
end

------------------------------------------------------------------ anchors
do
	kit.anchor("Spawn", { Id = "EF2First" }, cf(0, 0.1, 2.2, 180), G.Anchors)
	for i, q in { { -12.48, 1.1, 11.08 }, { 7.4, 0.25, 10.7 }, { -7.4, 0.25, -5.7 }, { -21.4, 0.25, 12.8 } } do kit.anchor("LostSpot", { Id = "EF2First" .. i }, cf(q[1], q[2], q[3]), G.Anchors, { 0.5, 0.5, 0.5 }) end -- places of lost things
	S.way("Lift", 0, 1.5) S.interact("Lift", 0.98, 1.25, 0.25)
	S.way("Storekeeper", 1.9, 9.4) S.interact("Talk:Storekeeper", 2.9, 1.35, 9.4) S.npc("Storekeeper", 4.3, 9.4, 90)
	S.way("Snack", 9.2, -1.9) S.interact("Snack", 9.2, 1.3, -2.8)
	S.ambience("Lobby", -22, 0, 22, 6) S.ambience("Office", -22, 6, 6, 22, HH) S.ambience("Office", 6, 6, 22, 22, LH) S.ambience("Kitchen", 5, -4, 15, 3.4) S.ambience("Office", -22, -6, -5, 3.4)
end

------------------------------------------------------------------ ceilings and light
do
	local r = G.Ceiling
	local function roof(x1, z1, x2, z2, y, color, material) S.slab(x1, z1, x2, z2, y + 0.5, 0.5, color, material, { name = "Roof", parent = r, shadow = true }) end
	roof(-22.3, -6.3, 22.3, 5.92, H, hex("#F1F2F2"), "Plaster") roof(-22.3, 5.92, 6.08, 22.3, HH, hex("#C9CED2"), "Metal") roof(6.08, 5.92, 22.3, 22.3, LH, hex("#EEF0F1"), "Plaster") roof(22.3, 3.2, 29, 6.1, H, hex("#8D9094"), "Concrete")
	for i = 0, 6 do B(r, O, { 0.2, 0.34, 16 }, { -20 + i * 4.1, HH - 0.17, 14 }, NAVY, METAL) end
	for i = 0, 5 do local x = ({ -19.2, -14.6, -10, -5.4, 0, 3.9 })[i + 1] S.lamp(x, 13.6, 9, 90, 9, 1.7, DAY, { h = HH, y = 4.75, w = 0.14, frame = INK }) end
	S.fill(0, 2.2, 10, 11, 0.8) S.fill(-7.6, 2.4, 14.5, 10, 0.6) S.fill(-17, 2.4, 13, 11, 0.7) S.fill(0.4, 2.4, 17, 10, 0.7)
	for _, q in { { 10.5, 14.8, 5 }, { 17.4, 14.8, 5 }, { 14, 9.2, 3 } } do S.lamp(q[1], q[2], q[3], 0, 8, 1.6, COLD, { h = LH, y = 3.6, w = 0.12, frame = INK }) end S.fill(14, 2.2, 12, 11, 0.8) S.fill(14, 2.4, 18.6, 11, 0.7)
end

------------------------------------------------------------------ small things of this floor
-- the storekeeper has counted everything and hung a tag on it
local function tag(at, g, text) B(g, at, { 0.3, 0.13, 0.012 }, { 0, 0, 0 }, YELLOW, FLAT) sign(at * cf(0.02, 0, 0.004), g, 0.25, 0.1, text, YELLOW, INK, { depth = 0.01, size = 0.9 }) end
local function tape(g, at, w) -- barrier tape with stripes
	B(g, at, { w, 0.09, 0.012 }, { 0, 0, 0 }, K.white, FLAT) for i = 0, math.floor(w / 0.4) - 1 do B(g, at, { 0.18, 0.09, 0.014 }, { -w / 2 + 0.2 + i * 0.4, 0, 0 }, K.red, FLAT) end
end
local function box(g, at, w, h, d, tone, text) -- carton with a label, one part
	local b = B(g, at, { w, h, d }, { 0, h / 2, 0 }, tone, { collide = false, shadow = false, name = "LabelBox" })
	local art = { { 0, 0, 1, 1, bg = tone }, { 0.44, 0, 0.12, 1, bg = tone:Lerp(K.white, 0.25) } }
	if text then table.insert(art, { 0.06, 0.24, 0.88, 0.56, bg = K.white, corner = 0.06 }) table.insert(art, { 0.1, 0.3, 0.8, 0.44, text = text, color = INK }) else table.insert(art, { 0.62, 0.62, 0.28, 0.26, bg = K.white }) table.insert(art, { 0.66, 0.68, 0.2, 0.05, bg = INK }) end
	F.draw(b, "Back", art)
	return b
end
local function pallet(g, at, w, d) for _, z in { -1, 0, 1 } do B(g, at, { w, 0.09, 0.1 }, { 0, 0.05, z * (d / 2 - 0.06) }, hex("#A97F4E"), WOOD) end for i = 0, 5 do B(g, at, { 0.14, 0.03, d }, { -w / 2 + 0.08 + i * (w - 0.16) / 5, 0.115, 0 }, hex("#C39A65"), WOOD) end end

------------------------------------------------------------------ lift lobby
do
	local g = G.Lobby
	U.lift(cf(0, 0, 0.075), g, { floor = "1" })
	B(g, O, { 9.8, 3.18, 0.02 }, { 0, 1.59, 0.085 }, NAVY, FLAT)
	-- a barcode over the whole wall; it reads "coffee"
	local x = -4.8 for i = 0, 25 do local w = 0.035 + (i * 7 % 5) * 0.03 if x + w < -1.5 then B(g, O, { w, 1.15, 0.02 }, { x + w / 2, 0.75, 0.1 }, YELLOW, FLAT) end x += w + 0.05 + (i * 3 % 4) * 0.025 end sign(cf(-3.1, 0.09, 0.105), g, 3.2, 0.12, "1   0 0 4 7 1 1   0 0 0 8 1 5", NAVY, YELLOW, { depth = 0.012 })
	sign(cf(-3.1, 2.35, 0.11), g, 1.9, 0.9, "EF2", NAVY, K.white, { depth = 0.02, size = 0.95 }) sign(cf(-3.1, 1.74, 0.11), g, 3.0, 0.24, "First floor: everything has a place", NAVY, YELLOW, { depth = 0.02 })
	B(g, O, { 2.1, 0.95, 0.03 }, { 3.1, 1.95, 0.105 }, CREAM, FLAT) logo.full(cf(3.1, 1.95, 0.135), 0.62, g, { depth = 0.03 })
	E.directory(g, cf(-4.9, 1.65, 1.75, 90), "EF2  Where is what?", { { "3", "Multimedia, IT Solutions" }, { "1", "Lager  (straight on)", true }, { "1", "Test lab  (right)", true }, { "1", "Packing corner  (left)", true }, { "1", "Kaffeeküche  (right, gossip)", true }, { "0", "Production, loud things" } }, YELLOW)
	-- counted by the storekeeper
	F.plant(cf(4.5, 0, 0.55), g, { kind = "snake", h = 1.25, pot = YELLOW }) tag(cf(4.5, 0.1, 0.8), g, "Plant, 1") tag(cf(1.34, 1.75, 0.13), g, "Lift, 1") tag(cf(4.9, 2.5, 2.8, -90), g, "Wall, 4") tag(cf(-4.9, 0.6, 2.7, 90), g, "Air, some") tag(cf(3.1, 1.36, 0.13), g, "Logo, 1")
	-- bench made of a pallet, poster
	local Q = cf(4.5, 0, 1.95, -90) pallet(g, Q, 1.9, 0.62) pallet(g, Q * cf(0, 0.14, 0), 1.9, 0.62) B(g, Q, { 1.86, 0.16, 0.6 }, { 0, 0.36, 0 }, BLUE, { material = "Fabric", shadow = true }) B(g, Q, { 0.5, 0.36, 0.14 }, { -0.5, 0.6, -0.2 }, YELLOW, { collide = false, shadow = false, material = "Fabric", rx = -14 })
	F.poster(cf(4.91, 1.85, 1.75, -90), g, { w = 0.95, h = 1.25, title = "If you can lift it, count it.", bg = YELLOW, color = INK, art = { { 0.22, 0.56, 0.24, 0.16, bg = KRAFT2 }, { 0.5, 0.52, 0.28, 0.2, bg = KRAFT }, { 0.3, 0.74, 0.4, 0.14, bg = KRAFT3 } } })
	-- lamp: a flat box with holes, like a grid shelf
	for i = -1, 1 do B(G.Ceiling, O, { 1.5, 0.1, 0.5 }, { i * 1.7, 3.0, 1.9 + (i % 2) * 0.5 }, i == 0 and YELLOW or INK, FLAT) B(G.Ceiling, O, { 1.38, 0.02, 0.38 }, { i * 1.7, 2.945, 1.9 + (i % 2) * 0.5 }, DAY, NEON) Cyl(G.Ceiling, O, 0.03, 0.2, { i * 1.7, 3.12, 1.9 + (i % 2) * 0.5 }, INK, FLAT) end
	local l = B(G.Ceiling, O, { 2, 0.02, 2 }, { 0, 2.8, 2.2 }, DAY, { t = 1, collide = false, shadow = false, name = "LobbyLight" }) kit.beam(l, { range = 6.5, brightness = 1.7, angle = 160, color = hex("#FFF6EA") }) S.fill(0, 1.9, 3.4, 10, 0.9)
	U.exitSign(cf(1.75, 2.85, 0.135), g)
	for _, s in { -1, 1 } do guide(g, { { s * 1.5, 1.2 }, { s * 1.5, 7.4 } }, YELLOW) end guide(g, { { 1.75, 1.2 }, { 1.75, 4.3 }, { 14, 4.3 }, { 14, 5.8 } }, BLUE)
end

------------------------------------------------------------------ corridor and bridge
do
	local g = G.Corridor
	for _, x in { -17, -9, 9.5, 17.5 } do S.lamp(x, 4.7, 4.6, 0, 7, 1.2, DAY, { w = 0.08, frame = INK }) end S.fill(12, 1.9, 4.8, 9, 0.6) S.fill(-12, 1.9, 4.8, 9, 0.6)
	for k, c in { YELLOW, STEEL, BLUE } do Cyl(G.Ceiling, cf(0, 3.08, 5.55 + k * 0.1, 0, 0, 90), 0.07, 43.6, { 0, 0, 0 }, c, METAL) end
	hanging(g, cf(0, 2.62, 5.5, 180), 2.6, 0.4, "Lager", YELLOW, INK, 0.38) hanging(g, cf(14, 2.78, 5.8, 180), 2.6, 0.36, "Test lab", BLUE, K.white, 0.22) hanging(g, cf(-13.5, 2.72, 3.5), 3.2, 0.36, "Packing corner", KRAFT, INK, 0.28) hanging(g, cf(10, 2.72, 3.5), 2.8, 0.36, "Kaffeeküche", K.red, K.white, 0.28)
	-- navy wall of the Lager: rules of the storekeeper, shelf of things that came back
	for i, q in { { "You take it, you write it down.", YELLOW, INK }, { "You bring it back, I bring back a smile.", KRAFT, INK }, { "The 10 mm key is not here. It was never here.", K.red, K.white } } do F.poster(cf(-5.2 - (i - 1) * 1.35, 1.85, 5.89, 180), g, { w = 1.05, h = 1.35, title = q[1], bg = q[2], color = q[3], art = { { 0.12, 0.58, 0.2, 0.2, text = "§ " .. i, color = q[3] }, { 0.12, 0.84, 0.5, 0.03, bg = q[3] } } }) end
	do local P = cf(-14.4, 0, 5.62, 180) F.shelf(P, g, { w = 3.6, d = 0.42, h = 2.0, levels = 5, post = YELLOW }) for r = 0, 3 do for i = 0, 5 do local t = ({ "Came back 2014", "Umbrella no. 9", "Borrowed by nobody", "One glove", "Other glove", "Half a stapler", "Key for ?", "Remote for ??", "Very nice box", "Do not throw away", "Throw away", "Cable (warm)", "Cable (cold)", "Lunch, 2016", "Lunch lid", "Tape, sticky", "Tape, tired", "A bell. Do not ring", "Santa hat", "Second santa hat", "Beard for santa hat", "Christmas tree top", "Easter", "Birthday, spare" })[r * 6 + i + 1] box(g, P * cf(-1.5 + i * 0.6, 0.14 + r * 0.45, 0.02), 0.52, 0.27 + (i * 5 + r) % 3 * 0.04, 0.36, ({ KRAFT, KRAFT2, KRAFT3 })[(i + r) % 3 + 1], t) end end sign(P * cf(0, 2.35, -0.285), g, 3.2, 0.3, "Things that came back", NAVY, YELLOW, { depth = 0.03 }) end
	F.extinguisher(cf(4.4, 0, 5.92, 180), g) tag(cf(4.4, 1.62, 5.9, 180), g, "Fire, 0") F.plant(cf(-21.3, 0, 5.3), g, { kind = "ficus", h = 1.9, pot = YELLOW }) F.plant(cf(21.3, 0, 5.4), g, { kind = "snake", h = 1.3, pot = NAVY }) F.poster(cf(19.8, 1.9, 3.5), g, { w = 1.1, h = 1.35, title = "Screws: 1 204 911", sub = "Screwdrivers: 1", bg = NAVY, color = YELLOW, art = { { 0.44, 0.5, 0.12, 0.24, bg = STEEL }, { 0.34, 0.47, 0.32, 0.06, bg = K.white, corner = 0.4 } } })
	-- the bridge: a pallet truck waits in front of it
	local b = G.Bridge
	for _, z in { 3.4, 6 } do B(b, O, { 7, 1.0, 0.08 }, { 25.5, 0.5, z }, hex("#D5D9DC"), { shadow = false }) B(b, O, { 7, 2.2, 0.03 }, { 25.5, 2.1, z }, K.glass, GLASS) B(b, O, { 6.6, 0.03, 0.03 }, { 25.5, 0.12, z + (z < 4 and 0.06 or -0.06) }, DAY, NEON) end
	for i = 0, 3 do for _, z in { 3.45, 5.95 } do B(b, O, { 0.07, 3.2, 0.1 }, { 23.4 + i * 1.5, 1.6, z }, K.dark, { shadow = false }) end end
	B(b, O, { 0.15, 3.2, 2.7 }, { 29, 1.6, 4.7 }, hex("#E9E5DC"), { shadow = false }) B(b, O, { 0.05, 2.2, 1.3 }, { 28.9, 1.1, 4.7 }, hex("#3B3E42"), FLAT) sign(cf(28.88, 2.6, 4.7, -90), b, 1.1, 0.35, "EF8", ORANGE, K.white, { glow = true }) sign(cf(21.93, 2.78, 4.7, -90), g, 1.7, 0.3, "Bridge to EF8", INK, K.white, { depth = 0.05 })
	local t = B(b, cf(22.7, 1.3, 4.7, -90), { 1.5, 0.42, 0.03 }, { 0, 0, 0 }, C.yellow, FLAT) F.draw(t, "Back", { { 0, 0, 1, 1, bg = C.yellow }, { 0.04, 0.12, 0.92, 0.46, text = "Bridge closed" }, { 0.04, 0.6, 0.92, 0.3, text = "Counting. Window 41 of 60.", bold = false } }) for _, z in { 4.05, 5.35 } do Cyl(b, O, 0.05, 1.5, { 22.7, 0.75, z }, K.dark, FLAT) Cyl(b, O, 0.3, 0.03, { 22.7, 0.015, z }, K.dark, FLAT) end
	for i = 0, 3 do tag(cf(23.8 + i * 1.5, 1.7, 5.96, 180), b, "Window, " .. 38 + i) end
end

------------------------------------------------------------------ Lager: high shelves to walk between
-- texts of the boxes, seen in this order from below on each side
local LABELS = {
	"Cables, straight", "Cables, not straight", "Cables, a knot", "Cables, art", "Screws M4", "Screws M5", "Screws (other)", "Screws, lonely", "Goblin food", "Goblin toys", "Goblin: do not open", "Goblin: I said no",
	"USB 1", "USB 2", "USB 3 (it was 2)", "The right way up", "Adapter", "Adapter for adapter", "Adapter for that", "Nothing fits", "Fuses", "Refuses", "Excuses", "Ideas, used", "Ideas, new (empty)", "Monday", "More Monday", "Friday (fragile)",
	"Manuals, unread", "Manuals, read once", "Manual for manuals", "Batteries, full", "Batteries, maybe", "Batteries, tired", "Left feet, desk", "Right feet, desk", "Middle feet??", "Desk legs", "Desk arms?", "Fax (sleeps)",
	"Silence, 1 box", "Noise, 2 boxes", "Beep, assorted", "Beep, long", "Wi-Fi, loose", "Wi-Fi, packed", "Pixels, dead", "Pixels, fine", "Spare walls", "Spare door", "Spare time", "Spare spares",
	"Heavy", "Very heavy", "Not heavy (lie)", "Feathers. Also heavy", "Top box", "Bottom box", "Box", "Box of boxes", "Bubble wrap", "Bubbles, loose", "Tape for tape", "Labels", "Label maker labels", "No label",
	"Mouse", "Mice", "Cheese", "Cat (left)", "Coffee, emergency", "Coffee, real emergency", "Coffee, Sunday", "Tea. Dusty.", "Biscuits: screws", "Screws: biscuits", "Secret (biscuits)", "Christmas 1", "Christmas 2", "Christmas, all year", "Snow, melted", "Sun cream, new",
}
do
	local g = G.Lager
	local n = 0
	local tones = { KRAFT, KRAFT2, KRAFT3, KRAFT, hex("#5E87AD"), KRAFT3, KRAFT2, hex("#D8DCDF"), KRAFT, YELLOW, KRAFT3 }
	-- Row of shelves along z. cx = middle, d = depth, sides = which sides show boxes (-1: to -x, 1: to +x)
	local function row(cx, z0, bays, d, sides, name)
		local L, top = 2.6, 4.1
		local len = bays * L
		B(g, O, { d, top, len }, { cx, top / 2, z0 + len / 2 }, K.white, { t = 1, shadow = false, name = "ShelfBody" })
		for i = 0, bays do for _, s in { -1, 1 } do B(g, O, { 0.09, top + 0.1, 0.09 }, { cx + s * (d / 2 - 0.045), top / 2 + 0.05, z0 + i * L }, BLUE, { material = "Metal", collide = false, shadow = true }) end for k = 0, 2 do B(g, cf(cx, 0.7 + k * 1.3, z0 + i * L), { d * 1.12, 0.04, 0.03 }, { 0, 0, 0 }, BLUE, { collide = false, shadow = false, material = "Metal", rz = k % 2 == 0 and 34 or -34 }) end end
		for lv = 0, 3 do
			local y = 0.16 + lv * 1.05
			for _, s in { -1, 1 } do B(g, O, { 0.05, 0.12, len }, { cx + s * (d / 2 - 0.03), y, z0 + len / 2 }, ORANGE, METAL) end B(g, O, { d - 0.08, 0.03, len }, { cx, y + 0.05, z0 + len / 2 }, STEEL, { collide = false, shadow = lv > 0, material = "Metal" })
			for _, s in sides do
				for b = 0, bays - 1 do
					local cols = (b + lv + (s == 1 and 1 or 0)) % 3 == 0 and 2 or 3
					for c = 0, cols - 1 do
						n += 1
						local w = (L - 0.3) / cols
						if (n * 7) % 11 ~= 0 then
							local h = ({ 0.62, 0.5, 0.74, 0.56 })[n % 4 + 1]
							local at = cf(cx + s * (d / 2 - (#sides == 2 and d / 4 or d / 2) + 0.0), y + 0.07, z0 + b * L + 0.15 + (c + 0.5) * w, s * 90)
							box(g, at, w - 0.09, h, #sides == 2 and d / 2 - 0.08 or d - 0.12, tones[n % #tones + 1], LABELS[(n - 1) % #LABELS + 1])
							if n % 6 == 0 and h < 0.6 and lv < 3 then B(g, at, { w * 0.5, 0.2, d * 0.3 }, { 0.05, h + 0.1, 0 }, KRAFT2, { collide = false, shadow = false, ry = 11 }) end
						end
					end
				end
			end
		end
		-- number of the aisle at both ends
		for _, q in { { z0 - 0.08, 180 }, { z0 + len + 0.08, 0 } } do sign(cf(cx, 3.2, q[1], q[2]), g, math.min(d, 0.95), 0.6, name, YELLOW, INK, { depth = 0.06, size = 0.85 }) E.tiger(g, cf(cx, 0.34, q[1], q[2]), d + 0.1, 0.2, 6) end
	end
	row(-3.0, 9.2, 4, 1.1, { -1, 1 }, "A") row(-7.6, 9.2, 4, 1.1, { -1, 1 }, "B") row(-12.2, 9.2, 4, 1.1, { -1, 1 }, "C") row(-16.8, 9.2, 3, 1.1, { -1, 1 }, "D")
	row(5.42, 13.2, 3, 0.8, { -1 }, "E")
	-- floor marks, big words
	for _, x in { -5.3, -9.9, -14.5 } do guide(g, { { x, 7.4 }, { x, 21.2 } }, hex("#C9CED2"), 0.06) end
	for i, q in { { 0, "Main road" }, { -5.3, "Aisle 1" }, { -9.9, "Aisle 2" }, { -14.5, "Aisle 3" } } do local p = B(g, cf(q[1], 0.004, 8.3, 180), { 1.7, 0.008, 0.42 }, { 0, 0, 0 }, hex("#9BA1A6"), FLAT) F.draw(p, "Top", { { 0, 0, 1, 1, bg = hex("#9BA1A6") }, { 0.02, 0.05, 0.96, 0.9, text = q[2], color = YELLOW } }) end
	sign(cf(-12, 4.55, 6.11), g, 9, 0.7, "Everything has a place. Most things know it.", NAVY, YELLOW, { depth = 0.04 })

	-- counter of the storekeeper: card index, bell, the big book, a stamp for everything
	do
		local Q = cf(3.55, 0, 9.4, -90) -- guests at -x, local X = +z
		B(g, Q, { 3.4, 1.0, 0.6 }, { 0, 0.5, 0 }, NAVY, { shadow = true }) B(g, Q, { 3.56, 0.07, 0.78 }, { 0, 1.03, 0.02 }, C.oak, { material = "Wood", collide = false, shadow = false }) for i = 0, 11 do B(g, Q, { 0.26, 0.84, 0.03 }, { -1.55 + i * 0.282, 0.5, 0.31 }, ({ KRAFT, KRAFT3, KRAFT2 })[i % 3 + 1], WOOD) end sign(Q * cf(0, 0.58, 0.335), g, 1.5, 0.36, "Ask first. Then touch.", YELLOW, INK, { depth = 0.02 })
		E.bell(g, Q * cf(-0.55, 1.065, 0.2)) sign(Q * cf(-0.55, 1.14, 0.0, 0, -12), g, 0.5, 0.16, "Ring once. I heard you in the lift.", CREAM, INK, { depth = 0.012 })
		for _, s in { -1, 1 } do B(g, Q * cf(0.35, 1.07, 0.06, 0), { 0.34, 0.05, 0.46 }, { s * 0.175, 0.03, 0 }, CREAM, { collide = false, shadow = false, rz = s * 4 }) for k = 0, 7 do B(g, Q * cf(0.35, 1.07, 0.06), { 0.27, 0.004, 0.008 }, { s * 0.175, 0.06, -0.17 + k * 0.05 }, STEEL, { collide = false, shadow = false, rz = s * 4 }) end end B(g, Q, { 0.74, 0.02, 0.5 }, { 0.35, 1.075, 0.06 }, hex("#6B2B2B"), FLAT)
		for i = 0, 3 do Cyl(g, Q, 0.06, 0.1, { 1.05 + i * 0.13, 1.12, 0.16 }, ({ K.red, BLUE, YELLOW, INK })[i + 1], FLAT) F.ball(g, Q, 0.06, { 1.05 + i * 0.13, 1.19, 0.16 }, C.walnut, FLAT) end sign(Q * cf(1.24, 1.13, -0.08, 0, -10), g, 0.62, 0.15, "Yes / No / Later / Ha!", CREAM, INK, { depth = 0.012 })
		F.mug(Q * cf(-1.3, 1.065, 0.1, 40), g, YELLOW) F.pendant(cf(3.4, 2.7, 9.4), g, { d = 0.6, color = YELLOW, cable = 2.35, light = { 5, 1.7 } })
		-- card index with 60 drawers behind him, a radio on it, coat, photo of the forklift
		local W = cf(5.9, 0, 9.3, -90) B(g, W, { 3.8, 2.0, 0.44 }, { 0, 1.0, 0.22 }, C.walnut, { material = "Wood", shadow = true }) for r = 0, 5 do for i = 0, 9 do B(g, W, { 0.34, 0.27, 0.03 }, { -1.67 + i * 0.371, 0.24 + r * 0.31, 0.45 + (r == 3 and i == 6 and 0.04 or 0) }, (i * 3 + r) % 4 == 0 and hex("#A5774C") or hex("#966A43"), WOOD) B(g, W, { 0.14, 0.05, 0.036 }, { -1.67 + i * 0.371, 0.28 + r * 0.31, 0.45 + (r == 3 and i == 6 and 0.04 or 0) }, CREAM, FLAT) end end
		B(g, W, { 0.6, 0.34, 0.24 }, { -1.2, 2.17, 0.24 }, K.red, { collide = false, shadow = true }) Cyl(g, W * cf(-1.36, 2.17, 0.37, 0, 90), 0.2, 0.02, { 0, 0, 0 }, CREAM, FLAT) B(g, W, { 0.2, 0.1, 0.01 }, { -1.02, 2.22, 0.365 }, hex("#FFE3A8"), NEON) Cyl(g, W, 0.01, 0.6, { -0.96, 2.6, 0.2 }, C.steel, METAL) sign(W * cf(0.9, 2.2, 0.3, 0, -8), g, 1.3, 0.36, "I know where it is.", CREAM, INK, { depth = 0.03 }) E.sprig(W * cf(-0.1, 2.0, 0.22), g, { h = 0.5, pot = YELLOW, kind = 2 }) sign(W * cf(0, 3.1, 0.03), g, 3.6, 0.5, "Ausgabe", PANEL, NAVY, { depth = 0.05 })
	end

	-- the forklift that nobody can explain
	do
		local Q = cf(0.9, 0, 18.7, 194) -- forks to local +Z = towards the entrance
		local body = ORANGE
		B(g, Q, { 1.15, 0.55, 1.7 }, { 0, 0.55, -0.35 }, body, { shadow = true }) B(g, Q, { 1.1, 0.5, 0.55 }, { 0, 0.98, -0.95 }, hex("#3D4650"), { shadow = true }) B(g, Q, { 0.55, 0.1, 0.5 }, { 0, 0.9, -0.35 }, INK, FLAT) B(g, Q, { 0.55, 0.55, 0.1 }, { 0, 1.2, -0.62 }, INK, FLAT)
		for _, s in { -1, 1 } do for _, z in { 0.28, -0.92 } do local d = z > 0 and 0.62 or 0.5 Cyl(g, Q * cf(s * 0.52, d / 2, z, 0, 0, 90), d, 0.24, { 0, 0, 0 }, hex("#1B1D20"), FLAT) Cyl(g, Q * cf(s * 0.52, d / 2, z, 0, 0, 90), d * 0.5, 0.26, { 0, 0, 0 }, YELLOW, FLAT) end
			B(g, Q, { 0.06, 1.2, 0.06 }, { s * 0.5, 1.55, 0.34 }, INK, { collide = false, shadow = false, rx = -8 }) B(g, Q, { 0.06, 1.2, 0.06 }, { s * 0.5, 1.6, -0.95 }, INK, FLAT) B(g, Q, { 0.1, 2.3, 0.12 }, { s * 0.36, 1.25, 0.62 }, hex("#3D4650"), { material = "Metal", collide = false, shadow = true }) B(g, Q, { 0.13, 0.05, 1.1 }, { s * 0.26, 0.24, 1.26 }, C.steel, METAL) B(g, Q, { 0.13, 0.55, 0.05 }, { s * 0.26, 0.5, 0.72 }, C.steel, METAL) end
		for i = 0, 3 do B(g, Q, { 1.06, 0.04, 0.08 }, { 0, 2.2, -0.85 + i * 0.36 }, INK, FLAT) end for _, y in { 0.7, 2.3 } do B(g, Q, { 0.82, 0.08, 0.1 }, { 0, y, 0.62 }, hex("#3D4650"), METAL) end Cyl(g, Q * cf(0, 1.25, 0.2, 0, -55), 0.34, 0.03, { 0, 0, 0 }, INK, FLAT) Cyl(g, Q, 0.05, 0.5, { 0, 1.0, 0.28 }, INK, FLAT)
		-- it has lived here so long that it got flowers, lights and a cobweb
		pallet(g, Q * cf(0, 0.27, 1.35), 0.9, 0.9) for i = 0, 3 do E.sprig(Q * cf(-0.24 + (i % 2) * 0.48, 0.41, 1.15 + i // 2 * 0.4), g, { h = 0.5 + i % 3 * 0.1, kind = i % 3, pot = ({ K.red, K.white, YELLOW, BLUE })[i + 1] }) end
		for i = 0, 13 do local t = i / 13 F.ball(g, Q, 0.06, { -0.52 + t * 1.04, 2.14 - math.sin(t * math.pi * 3 % math.pi) * 0.12, 0.3 }, ({ K.red, YELLOW, hex("#6FE39A"), hex("#7CC6FF") })[i % 4 + 1], NEON) end
		sign(Q * cf(0, 1.5, 0.7), g, 0.66, 0.3, "Here since ?", CREAM, INK, { depth = 0.015 }) sign(Q * cf(0.585, 0.58, -0.4, 90), g, 1.2, 0.26, "I like it here.", body, INK, { depth = 0.012 }) sign(Q * cf(-0.585, 0.58, -0.4, -90), g, 1.2, 0.26, "Please do not ask.", body, INK, { depth = 0.012 })
		for _, s in { -1, 1 } do local P = Q * cf(s * 0.95, 0, 2.1) Cyl(g, P, 0.05, 1.0, { 0, 0.5, 0 }, INK, FLAT) Cyl(g, P, 0.3, 0.03, { 0, 0.015, 0 }, INK, FLAT) end tape(g, Q * cf(0, 0.92, 2.1), 1.9)
		-- board with theories and red string
		local W = cf(-0.6, 1.9, 21.83, 180) B(g, W, { 4.4, 1.9, 0.05 }, { 0, 0, 0 }, hex("#B88B58"), { collide = false, shadow = false, material = "Fabric" }) for _, y in { -0.97, 0.97 } do B(g, W, { 4.5, 0.06, 0.08 }, { 0, y, 0 }, C.walnut, WOOD) end for _, x in { -2.22, 2.22 } do B(g, W, { 0.06, 1.98, 0.08 }, { x, 0, 0 }, C.walnut, WOOD) end
		sign(W * cf(0, 0.72, 0.04), g, 3.0, 0.32, "How did it get up here?", CREAM, K.red, { depth = 0.015 })
		local pins = {}
		for i, q in { { -1.6, 0.18, "1. With the lift. (Too big. We tried.)" }, { -0.5, -0.1, "2. Up the stairs. At night." }, { 0.62, 0.22, "3. It was here first. The house came later." }, { 1.65, -0.02, "4. Somebody ordered it by post." }, { -1.3, -0.6, "5. It is a very small forklift." }, { 0.9, -0.62, "6. Goblins." } } do sign(W * cf(q[1], q[2], 0.036, 0, 0, math.sin(i * 5) * 5), g, 0.86, 0.36, q[3], ({ CREAM, YELLOW, K.white })[i % 3 + 1], INK, { depth = 0.012 }) F.ball(g, W, 0.05, { q[1], q[2] + 0.17, 0.06 }, K.red, FLAT) pins[i] = { q[1], q[2] + 0.17, 0.07 } end local p = R.on(g, W) for _, q in { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 2, 5 }, { 5, 6 }, { 6, 4 } } do p.rod("String", pins[q[1]], pins[q[2]], 0.012, K.red) end
	end

	-- fort of the storekeeper's nephew, built on "bring your child to work" day. The password is still valid
	do
		local P = cf(3.4, 0, 14.6, -8)
		for i, q in { { -0.75, -0.7 }, { 0.75, -0.7 }, { -0.75, 0.7 }, { 0.75, 0.7 } } do for k = 0, 2 do box(g, P * cf(q[1], k * 0.52, q[2], math.sin(i * 3 + k * 2) * 7), 0.56, 0.5, 0.56, ({ KRAFT, KRAFT3, KRAFT2 })[(i + k) % 3 + 1]) end for k = 0, 1 do box(g, P * cf(q[1] + (k - 0.5) * 0.34, 1.56, q[2], 0), 0.18, 0.18, 0.5, KRAFT2) end end
		for _, s in { -1, 1 } do for k = 0, 1 do box(g, P * cf(s * 0.75, k * 0.52, 0), 0.4, 0.5, 0.8, KRAFT3) end end for k = 0, 1 do box(g, P * cf(0, k * 0.52, 0.72), 0.9, 0.5, 0.4, KRAFT, k == 1 and "Back wall" or nil) end box(g, P * cf(0, 1.04, -0.72), 0.95, 0.42, 0.4, KRAFT, nil) sign(P * cf(0, 1.25, -0.94, 180), g, 0.84, 0.3, "Fort Karton. Password?", CREAM, INK, { depth = 0.02 })
		B(g, P, { 2.1, 1.5, 2 }, { 0, 0.75, 0 }, K.white, { t = 1, shadow = false }) Cyl(g, P, 0.03, 1.2, { 0.75, 2.1, 0.7 }, C.oak, WOOD) for k = 0, 2 do B(g, P, { 0.16, 0.34 - k * 0.09, 0.015 }, { 0.85 + k * 0.16, 2.5, 0.7 }, K.red, { collide = false, shadow = false, rz = -4 * k }) end B(g, P, { 0.8, 0.02, 1.0 }, { 0, 0.02, -0.3 }, BLUE, CLOTH) F.ball(g, P, 0.2, { 0.1, 0.12, -0.75 }, YELLOW, FLAT)
	end

	-- ladder on rails in aisle 1, half way up somebody left his lunch
	do
		local x = -6.98 -- side of row B that looks to +x
		Cyl(g, cf(x + 0.06, 3.86, 14.4, 90, 0, 90), 0.05, 10.4, { 0, 0, 0 }, STEEL, METAL) for i = 0, 4 do B(g, O, { 0.1, 0.05, 0.05 }, { x + 0.01, 3.86, 9.25 + i * 2.6 }, INK, FLAT) end
		local L = cf(x + 0.44, 1.98, 15.6, 90, 0, 0) * cf(0, 0, 0, 0, -9.5) for _, s in { -1, 1 } do B(g, L, { 0.06, 4.0, 0.09 }, { s * 0.26, 0, 0 }, YELLOW, { material = "Wood", collide = false, shadow = true }) Cyl(g, L * cf(s * 0.3, -1.93, 0, 0, 0, 90), 0.14, 0.05, { 0, 0, 0 }, INK, FLAT) Cyl(g, L * cf(s * 0.26, 1.93, -0.02, 0, 0, 90), 0.12, 0.05, { 0, 0, 0 }, INK, FLAT) end for i = 0, 10 do B(g, L, { 0.5, 0.035, 0.1 }, { 0, -1.65 + i * 0.33, 0 }, C.oak, WOOD) end
		local P = L * cf(0, 0.36, 0.02, 0, 9.5) B(g, P, { 0.3, 0.2, 0.2 }, { 0, 0.1, 0 }, K.red, FLAT) B(g, P, { 0.12, 0.05, 0.03 }, { 0, 0.22, 0 }, INK, FLAT) F.leberkaessemmel(L * cf(0, 0.69, 0.02, 0, 9.5), g) sign(L * cf(0, -0.8, 0.06), g, 0.44, 0.2, "Max. 1 person, or 1 plan", CREAM, INK, { depth = 0.012 })
	end

	for i, q in { { 1.0, 21.0, "Pallet of nothing" }, { -18.9, 7.6, "Ask Karl" } } do local P = cf(q[1] + (i == 1 and 3.2 or 0), 0, q[2], i * 12) pallet(g, P, 1.2, 1.0) if i == 2 then for k = 0, 3 do box(g, P * cf((k % 2 - 0.5) * 0.56, 0.13 + k // 2 * 0.5, 0, k * 5), 0.54, 0.48, 0.8, ({ KRAFT, KRAFT3 })[(k + k // 2) % 2 + 1], k == 2 and q[3] or nil) end B(g, P, { 1.2, 1.1, 1 }, { 0, 0.55, 0 }, K.white, { t = 1, shadow = false }) else sign(P * cf(0, 0.2, -0.3, 180, 40), g, 0.8, 0.3, q[3], CREAM, INK, { depth = 0.02 }) end end
	-- box of boxes: each one a bit smaller. A pallet of nothing.
	do
		local P = cf(-18.6, 0, 18.9, 14) pallet(g, P, 1.3, 1.1) local y = 0.13 for i = 0, 6 do local s = 1.0 - i * 0.14 box(g, P * cf(0, y, 0, i * 11), s, s * 0.6, s * 0.9, ({ KRAFT, KRAFT3, KRAFT2 })[i % 3 + 1], i == 0 and "Box of boxes" or i == 6 and "?" or nil) y += s * 0.6 end B(g, P, { 1, 1.4, 0.9 }, { 0, 0.8, 0 }, K.white, { t = 1, shadow = false })
		-- pallet truck
		local T = cf(-10, 0, 7.2, 100) for _, s in { -1, 1 } do B(g, T, { 0.16, 0.06, 1.15 }, { s * 0.2, 0.1, 0.3 }, K.red, FLAT) Cyl(g, T * cf(s * 0.2, 0.05, 0.8, 0, 0, 90), 0.1, 0.12, { 0, 0, 0 }, INK, FLAT) end B(g, T, { 0.56, 0.36, 0.2 }, { 0, 0.26, -0.36 }, K.red, { shadow = true }) R.on(g, T).rod("Handle", { 0, 0.4, -0.4 }, { 0, 1.2, -0.75 }, 0.05, INK) B(g, T, { 0.36, 0.05, 0.05 }, { 0, 1.22, -0.76 }, INK, FLAT) pallet(g, T * cf(0, 0.13, 0.32), 0.9, 1.1) box(g, T * cf(0, 0.27, 0.32, 0), 0.8, 0.5, 0.9, KRAFT, "Nothing (light)")
	end

	-- secret corner behind the last shelf: armchair, lamp, chess against himself, and a door for somebody small
	do
		local P = cf(-20.3, 0, 13.6)
		Cyl(g, P, 2.7, 0.014, { 0, 0.008, 0 }, hex("#7A2E3A"), CLOTH) Cyl(g, P, 2.2, 0.016, { 0, 0.01, 0 }, hex("#D9B45A"), CLOTH) Cyl(g, P, 2.0, 0.018, { 0, 0.012, 0 }, hex("#7A2E3A"), CLOTH)
		F.armchair(P * cf(-0.7, 0, -0.55, 50), g, { color = hex("#3E6B4F") }) F.floorLamp(cf(-21.4, 0, 12.1, 50), g, { light = true }) F.table(P * cf(0.55, 0, 0.5), g, { round = true, w = 0.7, h = 0.5, top = C.walnut }) for i = 0, 15 do B(g, P * cf(0.55, 0.505, 0.5), { 0.09, 0.012, 0.09 }, { -0.135 + (i % 4) * 0.09, 0, -0.135 + i // 4 * 0.09 }, (i + i // 4) % 2 == 0 and CREAM or INK, FLAT) end for i = 0, 5 do Cyl(g, P * cf(0.55, 0.51, 0.5), 0.045, 0.09 + i % 3 * 0.03, { -0.135 + (i * 5 % 4) * 0.09, 0.05 + i % 3 * 0.015, -0.135 + (i * 3 % 4) * 0.09 }, i % 2 == 0 and CREAM or K.red, FLAT) end sign(cf(-21.84, 1.5, 14.6, 90), g, 1.5, 0.36, "Store 3 1/2. Not on the plan.", hex("#3A2A20"), hex("#D9B45A"), { depth = 0.03 })
		F.pouf(P * cf(1.0, 0, 1.5), g, 0.5, 0.36, hex("#D9B45A"))
		-- the goblin door: 60 cm high, a mat, a letter box, light under the door
		local D = cf(-21.84, 0, 16.4, 90) B(g, D, { 0.62, 0.78, 0.05 }, { 0, 0.39, 0.02 }, C.walnut, WOOD) B(g, D, { 0.5, 0.68, 0.03 }, { 0, 0.35, 0.05 }, hex("#3F8F4F"), WOOD) Cyl(g, D * cf(0, 0.69, 0.05, 0, 90), 0.5, 0.03, { 0, 0, 0 }, hex("#3F8F4F"), WOOD) F.ball(g, D, 0.05, { 0.17, 0.34, 0.08 }, hex("#D9B45A"), METAL) Cyl(g, D * cf(0, 0.62, 0.07, 0, 90), 0.15, 0.02, { 0, 0, 0 }, hex("#FFD98A"), NEON) B(g, D, { 0.46, 0.012, 0.03 }, { 0, 0.012, 0.075 }, hex("#FFD98A"), NEON) B(g, D, { 0.6, 0.012, 0.34 }, { 0, 0.006, 0.3 }, KRAFT2, CLOTH) local m = B(g, D, { 0.5, 0.014, 0.2 }, { 0, 0.007, 0.3 }, KRAFT2, FLAT) F.draw(m, "Top", { { 0.05, 0.1, 0.9, 0.8, text = "Wipe your boots", color = INK } }) sign(D * cf(0, 1.06, 0.03), g, 0.5, 0.14, "Staff only (small)", YELLOW, INK, { depth = 0.02 }) for i, s in { 0.42, 0.55 } do B(g, D, { 0.09, 0.09, 0.16 }, { s, 0.045, 0.14 }, hex("#6B4A2F"), FLAT) end
	end
	F.plant(cf(-21.3, 0, 7), g, { kind = "snake", h = 1.2, pot = YELLOW }) tag(cf(-21.3, 0.1, 7.27), g, "Plant, 2")
end

------------------------------------------------------------------ packing corner
do
	local g = G.Packing
	-- roller conveyor along the corridor side: parcels travel to nowhere
	local Q = cf(-14.3, 0, 1.2)
	for _, s in { -1, 1 } do B(g, Q, { 9.6, 0.14, 0.05 }, { 0, 0.72, s * 0.36 }, BLUE, METAL) end for i = 0, 47 do Cyl(g, Q * cf(-4.7 + i * 0.2, 0.75, 0, 90, 0, 90), 0.07, 0.68, { 0, 0, 0 }, STEEL, METAL) end for i = 0, 4 do for _, s in { -1, 1 } do B(g, Q, { 0.07, 0.68, 0.07 }, { -4.5 + i * 2.25, 0.34, s * 0.34 }, INK, { shadow = false }) end end B(g, Q, { 9.6, 0.8, 0.76 }, { 0, 0.4, 0 }, K.white, { t = 1, shadow = false })
	for i, q in { { -4.1, 0.6, 0.4, "This way up" }, { -2.8, 0.5, 0.62, "This way up too" }, { -1.4, 0.8, 0.3, "Flat (was not)" }, { 0.2, 0.46, 0.46, "Return to EF1" }, { 1.5, 0.6, 0.5, "Return to EF2" }, { 3.1, 0.7, 0.42, "Handle with cake" } } do box(g, Q * cf(q[1], 0.79, 0, math.sin(i * 4) * 9), q[2], q[3], 0.5, ({ KRAFT, KRAFT3, KRAFT2 })[i % 3 + 1], q[4]) end
	-- tunnel at the end: stamped here
	do local P = Q * cf(4.15, 0, 0) for _, s in { -1, 1 } do B(g, P, { 0.9, 1.0, 0.08 }, { 0, 1.2, s * 0.42 }, YELLOW, { shadow = true, collide = false }) end B(g, P, { 0.9, 0.12, 1.0 }, { 0, 1.74, 0 }, YELLOW, { shadow = true, collide = false }) for i = 0, 5 do B(g, P, { 0.02, 0.62, 0.13 }, { -0.44, 1.36, -0.36 + i * 0.145 }, INK, FLAT) end sign(P * cf(0, 1.45, 0.47), g, 0.76, 0.3, "Stamp-o-mat", INK, YELLOW, { depth = 0.02 }) Cyl(g, P, 0.1, 0.12, { 0, 1.85, 0 }, K.red, NEON) end
	-- packing tables with paper, tape, the giant roll
	for i, x in { -19.4, -15.6 } do
		local T = cf(x, 0, -3.6) B(g, T, { 2.4, 0.07, 1.0 }, { 0, 0.9, 0 }, C.oak, { material = "Wood", shadow = true }) for _, s in { -1, 1 } do B(g, T, { 0.08, 0.88, 0.8 }, { s * 1.1, 0.44, 0 }, BLUE, { shadow = false }) B(g, T, { 0.06, 1.1, 0.06 }, { s * 1.1, 1.45, -0.42 }, BLUE, METAL) end B(g, T, { 2.2, 0.04, 0.3 }, { 0, 1.98, -0.36 }, STEEL, METAL) Cyl(g, T * cf(0, 1.4, -0.4, 0, 0, 90), 0.26, 1.7, { 0, 0, 0 }, KRAFT3, FLAT) B(g, T, { 1.6, 0.42, 0.01 }, { 0, 1.15, -0.27 }, KRAFT3, { collide = false, shadow = false, rx = 6 }) for k = 0, 4 do box(g, T * cf(-0.9 + k * 0.44, 2.0, -0.36), 0.38, 0.24 + k % 3 * 0.06, 0.28, ({ KRAFT, KRAFT2 })[k % 2 + 1]) end
		if i == 1 then for _, q in { { -0.7, 0 }, { -0.52, 12 }, { 0.7, 40 } } do local X = T * cf(q[1], 0.935, 0.2, q[2]) Cyl(g, X * cf(0, 0.09, 0, 0, 0, 90), 0.17, 0.06, { 0, 0, 0 }, K.red, FLAT) Cyl(g, X * cf(0, 0.09, 0, 0, 0, 90), 0.08, 0.064, { 0, 0, 0 }, CREAM, FLAT) end box(g, T * cf(0.1, 0.935, 0.05, 8), 0.7, 0.34, 0.44, KRAFT, "Glass? No. Yes.") sign(T * cf(0, 1.86, -0.3), g, 1.5, 0.2, "Tape holds the company together", YELLOW, INK, { depth = 0.02 })
		else -- a present: somebody wrapped a whole laptop, its mouse and the table lamp one by one
			for k, q in { { -0.6, 0.6, 0.1, 0.4, K.red }, { 0.1, 0.14, 0.08, 0.2, YELLOW }, { 0.62, 0.3, 0.52, 0.3, BLUE } } do local X = T * cf(q[1], 0.935, 0.1, k * 9) B(g, X, { q[2], q[3], q[4] }, { 0, q[3] / 2, 0 }, q[5], { collide = false, shadow = true }) B(g, X, { q[2] + 0.01, q[3] + 0.01, 0.04 }, { 0, q[3] / 2, 0 }, CREAM, FLAT) B(g, X, { 0.04, q[3] + 0.01, q[4] + 0.01 }, { 0, q[3] / 2, 0 }, CREAM, FLAT) for _, s in { -1, 1 } do F.oval(g, X, { 0.14, 0.05, 0.07 }, { s * 0.06, q[3] + 0.03, 0 }, CREAM, { rz = s * 20 }) end end sign(T * cf(0, 1.86, -0.3), g, 1.5, 0.2, "Guess what is inside", YELLOW, INK, { depth = 0.02 }) end
	end
	do -- bubble wrap: the roll is higher than you
		local P = cf(-8.2, 0, -4.2, -18) Cyl(g, P * cf(0, 0.95, 0, 0, 0, 90), 1.7, 2.0, { 0, 0, 0 }, hex("#D5EAF2"), { collide = true, shadow = true, t = 0.15 }) Cyl(g, P * cf(0, 0.95, 0, 0, 0, 90), 0.3, 2.3, { 0, 0, 0 }, KRAFT2, FLAT) for i = 0, 53 do local a = (i // 9) * 20 - 20 F.oval(g, P * cf(-0.88 + (i % 9) * 0.22, 0.95, 0, 0, -a) * cf(0, 0, 0.85), { 0.15, 0.15, 0.06 }, { 0, 0, 0 }, K.white, { t = 0.3 }) end B(g, P, { 2.0, 0.02, 1.0 }, { 0, 0.02, 1.0 }, hex("#D5EAF2"), { collide = false, shadow = false, t = 0.3 }) for _, s in { -1, 1 } do B(g, P, { 0.1, 0.95, 0.5 }, { s * 1.12, 0.47, 0 }, INK, { shadow = true }) end
		local c = B(g, cf(-5.12, 1.9, -3.6, -90), { 2.2, 0.95, 0.05 }, { 0, 0, 0 }, INK, FLAT) F.draw(c, "Back", { { 0, 0, 1, 1, bg = INK }, { 0.05, 0.1, 0.6, 0.2, text = "Bubbles popped today", color = K.white, align = "Left" }, { 0.05, 0.36, 0.5, 0.42, text = "1 204", color = YELLOW, align = "Left" }, { 0.6, 0.1, 0.36, 0.2, text = "Parcels sent", color = K.white, align = "Right" }, { 0.6, 0.36, 0.36, 0.42, text = "3", color = K.red, align = "Right" } }, true)
	end
	do -- somebody tried it from the inside
		local P = cf(-6.9, 0, 1.0, -28) box(g, P, 0.9, 1.25, 0.8, KRAFT, "To: the sea") B(g, P, { 0.9, 1.25, 0.8 }, { 0, 0.625, 0 }, K.white, { t = 1, shadow = false }) for _, s in { -1, 1 } do B(g, P, { 0.13, 0.1, 0.3 }, { s * 0.16, 0.05, 0.48 }, K.red, FLAT) Cyl(g, P * cf(s * 0.13, 1.1, 0.405, 0, 90), 0.12, 0.02, { 0, 0, 0 }, INK, FLAT) F.ball(g, P, 0.05, { s * 0.13, 1.1, 0.41 }, K.white, FLAT) for q = 0, 1 do B(g, P, { 0.44, 0.02, 0.36 }, { s * 0.52, 1.32, -0.2 + q * 0.4 }, KRAFT3, { collide = false, shadow = false, rz = s * 28 }) end end
	end
	do -- scale
		local P = cf(-11.6, 0, -4.7) B(g, P, { 0.9, 0.12, 0.8 }, { 0, 0.06, 0 }, STEEL, { material = "Metal", shadow = true }) B(g, P, { 0.08, 1.4, 0.08 }, { 0, 0.7, -0.46 }, INK, FLAT) Cyl(g, P * cf(0, 1.6, -0.42, 0, 90), 0.8, 0.08, { 0, 0, 0 }, K.white, { collide = false, shadow = true }) local f = B(g, P, { 0.56, 0.56, 0.01 }, { 0, 1.6, -0.375 }, K.white, FLAT) F.draw(f, "Back", { { 0.32, 0.02, 0.36, 0.12, text = "Air" }, { 0.0, 0.34, 0.3, 0.12, text = "Ok" }, { 0.62, 0.34, 0.38, 0.12, text = "Heavy" }, { 0.16, 0.76, 0.68, 0.14, text = "Ask a friend", color = K.red }, { 0.48, 0.44, 0.04, 0.34, bg = K.red } }) box(g, P * cf(0, 0.12, 0.04, 6), 0.6, 0.5, 0.5, KRAFT2, "Feathers")
	end
	for i = 0, 4 do local P = cf(-21.2, 0, -5 + i * 1.05, 90) for k = 0, 2 + i % 2 do box(g, P * cf(0, k * 0.5, 0, math.sin(i * 3 + k) * 6), 0.72, 0.48, 0.62, ({ KRAFT, KRAFT3, KRAFT2 })[(i + k) % 3 + 1], (i + k) % 2 == 0 and ({ "EF1", "EF2", "EF8", "Home?", "Far away" })[i + 1] or nil) end B(g, P, { 0.8, 1.5, 0.66 }, { 0, 0.75, 0 }, K.white, { t = 1, shadow = false }) end
	local m = B(g, cf(-13.5, 1.98, -5.83), { 2.6, 1.5, 0.03 }, { 0, 0, 0 }, CREAM, FLAT) F.draw(m, "Back", { { 0, 0, 1, 1, bg = CREAM }, { 0.04, 0.04, 0.92, 0.16, text = "Where parcels go" }, { 0.1, 0.3, 0.16, 0.24, bg = KRAFT }, { 0.42, 0.26, 0.16, 0.12, text = "right", color = C.leaf }, { 0.72, 0.26, 0.2, 0.12, text = "92 %", color = C.leaf }, { 0.42, 0.44, 0.16, 0.12, text = "wrong", color = K.red }, { 0.72, 0.44, 0.2, 0.12, text = "7 %", color = K.red }, { 0.3, 0.64, 0.38, 0.12, text = "the other 3", color = BLUE }, { 0.72, 0.64, 0.2, 0.12, text = "1 %", color = BLUE }, { 0.04, 0.84, 0.92, 0.1, text = "(yes, it adds up)", bold = false } })
	for _, x in { -17.6, -9.6 } do S.lamp(x, -2.2, 4.4, 0, 7, 1.5, DAY, { w = 0.1, y = 2.75, frame = YELLOW }) end S.fill(-13.5, 2, -1.4, 11, 0.7)
	for _, x in { -21.9, -5.1 } do B(g, O, { 0.18, H - 0.02, 0.2 }, { x, 1.59, 3.4 }, YELLOW, { shadow = false, name = "Post" }) end guide(g, { { -21.8, 3.35 }, { -5.2, 3.35 } }, YELLOW)
end

------------------------------------------------------------------ Kaffeekueche with the gossip board
do
	local g = G.Kitchen
	local M = cf(9.2, 0, -3.84)
	B(g, M, { 5.4, 2.1, 0.02 }, { 0, 1.6, 0.012 }, hex("#F7F3EA"), FLAT) for i = 0, 12 do B(g, M, { 0.012, 0.6, 0.024 }, { -2.4 + i * 0.4, 1.25, 0.014 }, hex("#D6CFBF"), FLAT) end for i = 0, 2 do B(g, M, { 5.2, 0.012, 0.024 }, { 0, 1.05 + i * 0.2, 0.014 }, hex("#D6CFBF"), FLAT) end
	B(g, M, { 5.2, 0.9, 0.58 }, { 0, 0.45, 0.32 }, NAVY, { shadow = true }) B(g, M, { 5.3, 0.05, 0.64 }, { 0, 0.92, 0.33 }, C.oak, WOOD) for i = 0, 7 do B(g, M, { 0.62, 0.72, 0.01 }, { -2.27 + i * 0.65, 0.48, 0.615 }, i == 5 and YELLOW or hex("#27415E"), FLAT) B(g, M, { 0.24, 0.015, 0.02 }, { -2.27 + i * 0.65, 0.8, 0.622 }, C.steel, METAL) end
	F.coffeeMachine(M * cf(0.3, 0.945, 0.34), g) F.cheapBeans(M * cf(0.98, 0.945, 0.3, -8), g) F.cheapBeans(M * cf(1.2, 0.945, 0.42, 14), g) sign(M * cf(0.6, 2.02, 0.03), g, 2.4, 0.26, "Same machine. Same beans.", K.red, K.white, { depth = 0.02 })
	-- sink with one mug that belongs to nobody
	B(g, M, { 0.7, 0.02, 0.42 }, { -1.6, 0.95, 0.34 }, C.steel, METAL) B(g, M, { 0.56, 0.012, 0.3 }, { -1.6, 0.958, 0.34 }, INK, METAL) Cyl(g, M, 0.03, 0.34, { -1.6, 1.12, 0.1 }, C.steel, METAL) B(g, M, { 0.03, 0.03, 0.22 }, { -1.6, 1.28, 0.2 }, C.steel, METAL) F.mug(M * cf(-1.7, 0.965, 0.36, 20), g, hex("#8CC46A")) sign(M * cf(-1.6, 1.62, 0.03), g, 1.2, 0.3, "The mug says: it was not me.", CREAM, INK, { depth = 0.02 })
	-- snack basket with a price that depends on the day
	Cyl(g, M, 0.44, 0.14, { 2.05, 1.02, 0.34 }, KRAFT2, CLOTH) for i = 0, 7 do F.oval(g, M, { 0.13, 0.12, 0.13 }, { 2.05 + math.cos(i * 0.9) * 0.13, 1.12 + i % 2 * 0.04, 0.34 + math.sin(i * 0.9) * 0.13 }, ({ K.red, YELLOW, C.leaf2 })[i % 3 + 1]) end sign(M * cf(2.05, 1.5, 0.03), g, 0.95, 0.4, "Snacks. Counted: 8. Now: 7.", YELLOW, INK, { depth = 0.02 })
	-- fridge full of notes
	do local P = cf(5.52, 0, -2.3, 90) B(g, P, { 0.75, 1.9, 0.7 }, { 0, 0.95, 0 }, K.red, { shadow = true }) B(g, P, { 0.72, 0.015, 0.01 }, { 0, 1.3, 0.352 }, INK, FLAT) for _, y in { 1.05, 1.55 } do Cyl(g, P, 0.03, 0.3, { -0.28, y, 0.39 }, C.steel, METAL) end for i, t in { "Not yours", "Also not yours", "Mine, Karl", "Who is Karl?" } do sign(P * cf(0.12 + (i % 2) * 0.13 - 0.1, 1.72 - i * 0.24 - (i > 1 and 0.1 or 0), 0.355, 0, 0, math.sin(i * 4) * 7), g, 0.3, 0.17, t, ({ YELLOW, K.white, hex("#9AD0E8"), hex("#F2A6B5") })[i], INK, { depth = 0.01 }) end for i = 0, 2 do box(g, P * cf(-0.1, 1.9 + i * 0.16, 0, i * 8), 0.5, 0.16, 0.4, KRAFT3, i == 1 and "Cups, 144" or nil) end end
	-- Flurfunk board: the gossip of the floor, with an antenna and a light "on air"
	do
		local W = cf(14.9, 1.75, -0.4, -90) B(g, W, { 4.2, 1.9, 0.05 }, { 0, 0, 0 }, hex("#C49A66"), CLOTH) for _, y in { -0.97, 0.97 } do B(g, W, { 4.3, 0.06, 0.08 }, { 0, y, 0 }, INK, FLAT) end for _, x in { -2.12, 2.12 } do B(g, W, { 0.06, 1.98, 0.08 }, { x, 0, 0 }, INK, FLAT) end
		sign(W * cf(-0.3, 0.72, 0.04), g, 2.6, 0.34, "Flurfunk, morning edition", K.red, K.white, { depth = 0.015 }) sign(W * cf(1.62, 0.72, 0.04), g, 0.8, 0.26, "ON AIR", hex("#4A0A14"), hex("#FF6B7D"), { depth = 0.03, glow = true })
		for i, q in { { -1.6, 0.25, "The lift hums. It is a song from 1987." }, { -0.55, 0.3, "Somebody saw the 10 mm key. Nobody believes him." }, { 0.55, 0.2, "The cook in EF8 says seconds. She means thirds." }, { 1.6, 0.26, "Forklift moved 2 cm. Alone. At night." }, { -1.5, -0.32, "New CEO soon? He made good coffee once." }, { -0.4, -0.36, "Lost: 1 USB stick. Contents: holiday, 4 000 photos of a cow." }, { 0.7, -0.34, "The desk in the test lab won. 10 : 0." }, { 1.66, -0.3, "Fridge: Karl is real." }, { 0.2, -0.76, "Weather: yes." } } do sign(W * cf(q[1], q[2], 0.036, 0, 0, math.sin(i * 7) * 5), g, i == 9 and 0.7 or 0.95, i == 9 and 0.2 or 0.46, q[3], ({ CREAM, YELLOW, hex("#BFE3C8"), hex("#F2C1CB"), K.white })[i % 5 + 1], INK, { depth = 0.012 }) F.ball(g, W, 0.05, { q[1], q[2] + (i == 9 and 0.08 or 0.2), 0.06 }, i % 2 == 0 and BLUE or K.red, FLAT) end
		Cyl(g, W, 0.02, 0.42, { -1.95, 1.16, 0.02 }, C.steel, METAL) for i = 0, 2 do B(g, W, { 0.5 - i * 0.14, 0.02, 0.02 }, { -1.95, 1.12 + i * 0.1, 0.02 }, C.steel, METAL) end F.ball(g, W, 0.05, { -1.95, 1.38, 0.02 }, K.red, NEON)
	end
	-- round table with two people, stools, a high table near the board
	do
		local T = cf(8.2, 0, 0.9) F.table(T, g, { round = true, w = 1.1, top = C.oak }) E.guest(g, T * cf(0, 0, 0, 60) * cf(0, 0, 0.72), YELLOW) E.guest(g, T * cf(0, 0, 0, 200) * cf(0, 0, 0.72), K.red) F.chair(T * cf(0, 0, 0, 315) * cf(0, 0, 0.85), g, { color = BLUE }) F.mug(T * cf(0.25, 0.74, 0.12, 30), g, YELLOW) F.mug(T * cf(-0.2, 0.74, -0.24, 160), g, K.white) Cyl(g, T, 0.24, 0.02, { 0, 0.75, 0 }, K.white, FLAT) for i = 0, 4 do Cyl(g, T, 0.07, 0.02, { math.cos(i * 1.3) * 0.06, 0.77 + i * 0.008, math.sin(i * 1.3) * 0.06 }, hex("#B97A35"), FLAT) end
		F.pendant(cf(8.2, 2.05, 0.9), g, { d = 0.6, color = YELLOW, cable = 1.0, light = { 5, 1.7 } })
		local Q = cf(12.6, 0, 1.0) Cyl(g, Q, 0.75, 0.05, { 0, 1.05, 0 }, C.walnut, { material = "Wood", shadow = true }) Cyl(g, Q, 0.08, 1.02, { 0, 0.52, 0 }, INK, METAL) Cyl(g, Q, 0.5, 0.03, { 0, 0.015, 0 }, INK, FLAT) for i = 0, 2 do F.barStool(Q * cf(0, 0, 0, i * 120 + 30) * cf(0, 0, 0.72), g, ({ K.red, YELLOW, BLUE })[i + 1]) end F.mug(Q * cf(0.15, 1.075, 0, 60), g, BLUE)
	end
	F.plant(cf(14.4, 0, -3.3), g, { kind = "palm", h = 2.2, pot = YELLOW }) F.recycling(cf(5.35, 0, 1.4, 90), g) S.lamp(10, -1.8, 3.6, 0, 7, 1.4, WARM, { w = 0.1, y = 2.75, frame = INK }) S.fill(10.2, 1.9, 0, 9, 0.8) R.clock(cf(5.1, 2.35, 0.4, 90), g, 0.6) sign(cf(5.1, 1.9, 0.4, 90), g, 1.1, 0.16, "Break ends when it is empty", CREAM, INK, { depth = 0.02 })
	for _, x in { 5.1, 14.9 } do B(g, O, { 0.18, H - 0.02, 0.2 }, { x, 1.59, 3.4 }, K.red, { shadow = false, name = "Post" }) end
end

------------------------------------------------------------------ test lab: ten desks that go up and down for ever
do
	local g = G.Lab
	B(g, O, { 13.6, 0.12, 5.0 }, { 14, 0.06, 19.2 }, hex("#3B424B"), { shadow = true }) B(g, O, { 13.5, 0.02, 4.9 }, { 14, 0.125, 19.2 }, hex("#4A525C"), FLAT) E.tiger(g, cf(14, 0.06, 16.69, 180), 13.6, 0.12, 40)
	local loads = { "gnome", "bricks", "melon", "cactus", "cake", "books", "duck", "bricks", "mug", "gnome" }
	for i = 0, 9 do
		local col, back = i % 5, i // 5
		local h = 0.94 + 0.3 * math.sin(i * 1.25 + back * 0.6)
		local D = cf(8.8 + col * 2.6, 0.13, back == 0 and 17.9 or 20.4, 180)
		local top = ({ hex("#F2EFE9"), hex("#E8CDA2") })[(col + back) % 2 + 1]
		B(g, D, { 1.8, 0.05, 0.85 }, { 0, h, 0 }, top, { shadow = true }) for _, s in { -1, 1 } do B(g, D, { 0.13, 0.55, 0.13 }, { s * 0.66, 0.29, 0 }, hex("#C9CED3"), { shadow = false }) B(g, D, { 0.09, h - 0.5, 0.09 }, { s * 0.66, 0.5 + (h - 0.5) / 2, 0 }, C.steel, METAL) B(g, D, { 0.1, 0.04, 0.8 }, { s * 0.66, 0.02, 0 }, INK, FLAT) B(g, D, { 0.02, 0.12, 0.05 }, { s * 0.75, 0.6, 0 }, s == 1 and hex("#3BE07A") or K.red, NEON) end
		local c = B(g, D, { 0.74, 0.24, 0.03 }, { 0, h - 0.16, 0.42 }, INK, FLAT) F.draw(c, "Back", { { 0, 0, 1, 1, bg = hex("#12161B") }, { 0.04, 0.12, 0.24, 0.76, text = i % 2 == 0 and "UP" or "DOWN", color = i % 2 == 0 and hex("#3BE07A") or hex("#FF9A3D") }, { 0.32, 0.12, 0.64, 0.76, text = ({ "418 004", "417 996", "418 001", "12", "417 950", "418 020", "400 000", "417 777", "418 003", "418 418" })[i + 1], color = K.white } }, true)
		local P = D * cf(0, h + 0.025, 0) local kind = loads[i + 1]
		if kind == "gnome" then Cyl(g, P, 0.24, 0.26, { 0, 0.13, 0 }, BLUE, FLAT) F.ball(g, P, 0.22, { 0, 0.34, 0 }, hex("#E3B48C"), FLAT) F.oval(g, P, { 0.2, 0.24, 0.12 }, { 0, 0.27, 0.07 }, K.white) for k = 0, 3 do Cyl(g, P, 0.22 - k * 0.055, 0.09, { 0, 0.46 + k * 0.08, 0 }, K.red, FLAT) end
		elseif kind == "bricks" then for k = 0, 8 do B(g, P, { 0.24, 0.1, 0.12 }, { -0.25 + (k % 3) * 0.25 + (k // 3) * 0.06, 0.05 + k // 3 * 0.105, 0 }, k % 2 == 0 and hex("#B0553C") or hex("#C2694C"), { collide = false, shadow = k > 5 }) end
		elseif kind == "melon" then F.oval(g, P, { 0.42, 0.32, 0.32 }, { 0, 0.16, 0 }, hex("#3E7A3A")) for k = 0, 3 do F.oval(g, P * cf(0, 0.16, 0, 0, k * 45), { 0.425, 0.325, 0.05 }, { 0, 0, 0 }, hex("#8CC46A")) end
		elseif kind == "cactus" then Cyl(g, P, 0.26, 0.2, { 0, 0.1, 0 }, ORANGE, FLAT) F.oval(g, P, { 0.2, 0.5, 0.2 }, { 0, 0.42, 0 }, C.leaf) for _, s in { -1, 1 } do F.oval(g, P, { 0.18, 0.09, 0.09 }, { s * 0.13, 0.42 + s * 0.05, 0 }, C.leaf) F.oval(g, P, { 0.09, 0.2, 0.09 }, { s * 0.2, 0.5 + s * 0.05, 0 }, C.leaf) end F.ball(g, P, 0.09, { 0, 0.69, 0 }, hex("#F27FA5"), FLAT)
		elseif kind == "cake" then for k = 0, 2 do Cyl(g, P, 0.44 - k * 0.12, 0.12, { 0, 0.06 + k * 0.12, 0 }, ({ CREAM, hex("#F2A6B5"), CREAM })[k + 1], FLAT) end Cyl(g, P, 0.02, 0.12, { 0, 0.42, 0 }, YELLOW, NEON)
		elseif kind == "books" then for k = 0, 5 do B(g, P, { 0.34, 0.07, 0.26 }, { 0, 0.035 + k * 0.07, 0 }, ({ K.red, BLUE, YELLOW, INK, C.leaf, CREAM })[k + 1], { collide = false, shadow = false, ry = math.sin(k * 3) * 10 }) end
		elseif kind == "duck" then F.oval(g, P, { 0.32, 0.22, 0.4 }, { 0, 0.11, 0 }, YELLOW) F.ball(g, P, 0.2, { 0, 0.28, 0.1 }, YELLOW, FLAT) F.oval(g, P, { 0.1, 0.04, 0.11 }, { 0, 0.26, 0.21 }, ORANGE)
		else Cyl(g, P, 0.36, 0.42, { 0, 0.21, 0 }, K.red, FLAT) Cyl(g, P, 0.3, 0.02, { 0, 0.42, 0 }, hex("#4A2C18"), FLAT) end
	end
	B(g, O, { 13.6, 1.1, 0.02 }, { 14, 0.67, 21.7 }, K.white, { t = 1, shadow = false })
	do local P = cf(14, 3.42, 16.4, 180) B(g, P, { 7.4, 0.66, 0.08 }, { 0, 0, 0 }, INK, FLAT) for _, s in { -1, 1 } do Cyl(g, P, 0.03, 0.5, { s * 3.2, 0.55, 0 }, INK, FLAT) end local c = B(g, P, { 7.3, 0.58, 0.09 }, { 0, 0, 0 }, INK, FLAT) F.draw(c, "Back", { { 0, 0, 1, 1, bg = hex("#12161B") }, { 0.02, 0.1, 0.6, 0.48, text = "Long-term test: up, down, for ever", color = YELLOW, align = "Left" }, { 0.02, 0.64, 0.6, 0.28, text = "Day 1 604. The desks are fine. The cactus has seen the world.", color = K.white, align = "Left", bold = false }, { 0.66, 0.14, 0.32, 0.72, text = "4 180 169", color = hex("#FF9A3D") } }, true) end
	-- rail in front of it
	for i = 0, 5 do Cyl(g, O, 0.05, 1.0, { 7.4 + i * 2.64, 0.5, 16.2 }, YELLOW, METAL) end for _, y in { 0.55, 0.98 } do Cyl(g, cf(14, y, 16.2, 0, 0, 90), 0.045, 13.2, { 0, 0, 0 }, YELLOW, METAL) end B(g, O, { 13.2, 1.0, 0.06 }, { 14, 0.5, 16.2 }, K.white, { t = 1, shadow = false })

	-- sound-proof chamber: x 6.1 .. 10.4, z 8.6 .. 13; open door to +x
	do
		local x0, x1, z0, z1, h = 6.12, 10.5, 8.4, 13, 3.0
		local shell, foam, foam2 = hex("#2F3942"), hex("#5A6670"), hex("#6C7984")
		B(g, O, { x1 - x0, h, 0.3 }, { (x0 + x1) / 2, h / 2, z0 }, shell, { shadow = true }) B(g, O, { x1 - x0, h, 0.3 }, { (x0 + x1) / 2, h / 2, z1 }, shell, { shadow = true }) B(g, O, { x1 - x0 + 0.1, 0.2, z1 - z0 + 0.3 }, { (x0 + x1) / 2, h + 0.1, (z0 + z1) / 2 }, shell, { shadow = true })
		for _, q in { { z0, 9.7 }, { 11.0, z1 } } do B(g, O, { 0.3, h, q[2] - q[1] }, { x1, h / 2, (q[1] + q[2]) / 2 }, shell, { shadow = true }) end B(g, O, { 0.3, h - 2.2, 1.3 }, { x1, (h + 2.2) / 2, 10.35 }, shell, FLAT)
		-- wedges: small roofs, each tile turned against its neighbour
		local function tiles(at, w, hh) local nx, ny = math.floor(w / 0.56 + 0.5), math.floor(hh / 0.56 + 0.5) for i = 0, nx - 1 do for j = 0, ny - 1 do local T = at * cf(-w / 2 + (i + 0.5) * w / nx, (j + 0.5) * hh / ny, 0, 0, 0, (i + j) % 2 * 90) for k = -1, 1, 2 do B(g, T, { 0.19, 0.55, 0.19 }, { k * 0.14, 0, 0.04 }, (i + j) % 2 == 0 and foam or foam2, { collide = false, shadow = false, ry = 45, name = "Foam" }) end end end end
		tiles(cf(x0 + 0.02, 0.05, (z0 + z1) / 2, 90), z1 - z0 - 0.3, 2.9) tiles(cf((x0 + x1) / 2 - 0.05, 0.05, z0 + 0.15, 0), x1 - x0 - 0.3, 2.9) tiles(cf((x0 + x1) / 2 - 0.05, 0.05, z1 - 0.15, 180), x1 - x0 - 0.3, 2.9)
		B(g, O, { x1 - x0 - 0.3, 0.02, z1 - z0 - 0.3 }, { (x0 + x1) / 2, 0.012, (z0 + z1) / 2 }, hex("#3A444D"), CLOTH)
		-- the thick door stands open
		local D = cf(x1 + 0.2, 0, 11.05, 0) B(g, D * cf(0, 0, 0, -20), { 1.25, 2.16, 0.24 }, { 0.66, 1.1, 0.1 }, hex("#3F4B56"), { shadow = true }) B(g, D * cf(0, 0, 0, -20), { 0.08, 0.5, 0.1 }, { 1.1, 1.1, -0.08 }, YELLOW, METAL)
		F.officeChair(cf(8.1, 0, 10.9, -70), g, {}) R.on(g, cf(8.1, 0, 9.6)).rod("Mic", { 0, 0.02, 0 }, { 0, 1.3, 0 }, 0.03, INK) Cyl(g, cf(8.1, 1.38, 9.6), 0.09, 0.2, { 0, 0, 0 }, STEEL, METAL) for k = 0, 2 do local a = k * 2.1 R.on(g, cf(8.1, 0, 9.6)).rod("Leg", { 0, 0.25, 0 }, { math.cos(a) * 0.3, 0.02, math.sin(a) * 0.3 }, 0.025, INK) end
		sign(cf(x1 + 0.16, 2.6, 10.35, 90), g, 2.6, 0.4, "Silence. 0 dB.", YELLOW, INK, { depth = 0.03 }) sign(cf(x1 + 0.17, 1.75, 9.05, 90), g, 1.05, 0.5, "You will hear your own ideas. Do not worry.", CREAM, INK, { depth = 0.03 }) sign(cf(x1 + 0.17, 1.75, 12.2, 90), g, 1.4, 0.5, "Phone calls to the family: max. 10 min.", CREAM, INK, { depth = 0.03 })
		local l = B(g, cf(8.3, 2.97, 10.7), { 0.6, 0.06, 0.6 }, { 0, 0, 0 }, WARM, NEON) kit.beam(l, { range = 5, brightness = 1.8, angle = 150, color = WARM }) S.fill(8.4, 1.6, 11, 4.5, 1.2, WARM)
	end

	-- climate chamber: x 17.4 .. 21.8, z 8.4 .. 13.4, glass to -x
	do
		local x0, x1, z0, z1, h = 17.4, 21.84, 8.2, 13.4, 3.1
		local white, cz, cx = hex("#E9EEF1"), (z0 + z1) / 2, (x0 + x1) / 2
		B(g, O, { x1 - x0, h, 0.2 }, { cx, h / 2, z0 }, white, { shadow = true }) B(g, O, { x1 - x0, h, 0.2 }, { cx, h / 2, z1 }, white, { shadow = true }) B(g, O, { x1 - x0 + 0.2, 0.4, z1 - z0 + 0.2 }, { cx, h + 0.1, cz }, white, { shadow = true })
		local W = cf(x0, 0, cz, -90) -- faces -x, local X = +z
		B(g, W, { z1 - z0, 0.5, 0.2 }, { 0, 0.25, 0 }, white, { shadow = true }) B(g, W, { z1 - z0, 2.4, 0.05 }, { 0, 1.7, 0 }, hex("#CFE9F7"), { material = "Glass", t = 0.72, shadow = false }) for i = 0, 3 do B(g, W, { 0.1, 2.5, 0.18 }, { -2.5 + i * 1.667, 1.7, 0 }, white, FLAT) end
		-- snow on the inside of the glass: heaps in the corners, small flakes
		for i = 0, 2 do for k = 0, 6 do local x = -2.4 + i * 1.667 + k * 0.255 F.oval(g, W, { 0.4, 0.3 + math.abs(k - 3) * 0.17, 0.1 }, { x, 0.52, -0.08 }, SNOW, { material = "Snow" }) end for k = 0, 8 do F.oval(g, W, { 0.05 + k % 3 * 0.03, 0.05 + k % 3 * 0.03, 0.02 }, { -2.3 + i * 1.667 + (k * 7 % 9) * 0.17, 0.95 + (k * 5 % 9) * 0.2, -0.04 }, SNOW, { material = "Snow" }) end for _, s in { -1, 1 } do F.oval(g, W * cf(-1.667 + i * 1.667 + s * 0.72, 2.75, -0.07, 0, 0, s * 40), { 0.6, 0.3, 0.08 }, { 0, 0, 0 }, SNOW, { material = "Snow" }) end end
		B(g, O, { x1 - x0 - 0.2, 0.3, z1 - z0 - 0.2 }, { cx, 0.15, cz }, SNOW, { material = "Snow", shadow = false }) for i = 0, 8 do F.oval(g, O, { 1.4, 0.5, 1.2 }, { x0 + 0.7 + (i % 3) * 1.4, 0.24 + (i * 5 % 3) * 0.08, z0 + 0.9 + i // 3 * 1.7 }, SNOW, { material = "Snow" }) end B(g, O, { 0.02, 2.7, z1 - z0 - 0.2 }, { x1 - 0.05, 1.6, cz }, hex("#9CC7DF"), FLAT) for i, y in { 0.9, 1.4, 1.15 } do F.oval(g, O, { 0.05, y * 2, 2.6 }, { x1 - 0.08, 0.4, z0 + 0.9 + i * 0.95 }, hex("#DCEDF6"), { material = "Snow" }) end
		-- snowman at a frozen desk with a tablet
		local P = cf(20.7, 0.34, 10.9, -90) for i, d in { 0.85, 0.62, 0.44 } do F.ball(g, P, d, { 0, ({ 0.32, 0.92, 1.36 })[i], 0 }, SNOW, { collide = false, shadow = true, material = "Snow" }) end for _, s in { -1, 1 } do F.ball(g, P, 0.05, { s * 0.08, 1.42, 0.2 }, INK, FLAT) R.on(g, P).rod("Arm", { s * 0.25, 1.0, 0.05 }, { s * 0.42, 0.86, 0.5 }, 0.035, hex("#6B4A2F"), "Wood") end Cyl(g, P * cf(0, 1.36, 0.3, 0, 90), 0.06, 0.2, { 0, 0, 0 }, ORANGE, FLAT) Cyl(g, P, 0.4, 0.09, { 0, 1.17, 0 }, K.red, CLOTH) U.helmet(P * cf(0, 1.5, 0), g, YELLOW) sign(P * cf(0, 0.92, 0.32), g, 0.24, 0.1, "Visitor", K.white, K.red, { depth = 0.02 })
		local D = cf(19.4, 0.3, 10.9, -90) B(g, D, { 1.8, 0.05, 0.8 }, { 0, 0.7, 0 }, C.oak, { material = "Wood", shadow = true }) for _, s in { -1, 1 } do B(g, D, { 0.1, 0.68, 0.5 }, { s * 0.7, 0.34, 0 }, C.steel, METAL) end F.oval(g, D, { 1.7, 0.16, 0.7 }, { 0, 0.74, 0 }, SNOW, { material = "Snow" }) F.monitor(D * cf(0, 0.74, 0.1, 180), g, { w = 0.7, h = 0.4 }) for i = 0, 8 do B(g, D, { 0.03, 0.12 + (i * 5 % 4) * 0.06, 0.03 }, { -0.8 + i * 0.2, 0.66 - (i * 5 % 4) * 0.03, 0.4 }, hex("#CFE9F7"), { collide = false, shadow = false, t = 0.2 }) end
		sign(W * cf(0, 3.12, 0.12), g, 3.4, 0.34, "Climate chamber", BLUE, K.white, { depth = 0.04, glow = true })
		local t = B(g, W, { 0.8, 0.5, 0.05 }, { 2.05, 0.95, 0.12 }, INK, FLAT) F.draw(t, "Back", { { 0, 0, 1, 1, bg = hex("#12161B") }, { 0.06, 0.1, 0.88, 0.5, text = "-20 °C", color = hex("#7CD0FF") }, { 0.06, 0.66, 0.88, 0.24, text = "Desk: works. Guest: happy.", color = K.white, bold = false } }, true)
		local l = B(g, cf(cx, 3.0, cz), { 2.4, 0.04, 0.2 }, { 0, 0, 0 }, COLD, NEON) kit.beam(l, { range = 5.5, brightness = 1.8, angle = 160, color = hex("#DDF0FF") })
		-- waiting area: beach chair and a warm lamp
		F.beachChair(cf(15.4, 0, 14.6, -130), g) Cyl(g, cf(16.6, 0, 14.4), 0.05, 2.1, { 0, 1.05, 0 }, INK, METAL) Cyl(g, cf(16.6, 0, 14.4), 0.4, 0.04, { 0, 0.02, 0 }, INK, FLAT) Cyl(g, cf(16.3, 2.05, 14.45, 0, 0, 24), 0.7, 0.12, { 0, 0, 0 }, INK, FLAT) Cyl(g, cf(16.3, 1.98, 14.45, 0, 0, 24), 0.56, 0.03, { 0, 0, 0 }, hex("#FF9A4D"), NEON) sign(cf(16.6, 1.2, 14.45, 0), g, 0.8, 0.24, "Waiting area, +28 °C", YELLOW, INK, { depth = 0.02 })
	end
	-- shaker table with a dancing mug, desk of the tester
	do
		local P = cf(12.6, 0, 9.6, 0) B(g, P, { 1.3, 0.66, 0.9 }, { 0, 0.33, 0 }, INK, { shadow = true }) for _, x in { -0.45, 0.45 } do for _, z in { -0.3, 0.3 } do for k = 0, 2 do Cyl(g, P, 0.13, 0.022, { x, 0.69 + k * 0.045, z }, C.steel, METAL) end end end B(g, P, { 1.24, 0.06, 0.84 }, { 0, 0.85, 0 }, YELLOW, { collide = false, shadow = true, rz = 3 }) for i = 0, 2 do F.mug(P * cf(-0.3 + i * 0.3, 0.88 + (i * 5 % 3) * 0.03, (i % 2) * 0.2 - 0.1, i * 70, i * 8 - 6, i * 9 - 9), g, ({ K.red, K.white, BLUE })[i + 1]) for k = 0, 1 do F.ball(g, P, 0.035, { -0.26 + i * 0.3, 0.99 + (i * 5 % 3) * 0.03 + k * 0.05, (i % 2) * 0.2 - 0.08 + k * 0.03 }, hex("#4A2C18"), FLAT) end end sign(P * cf(0, 0.4, 0.46), g, 1.0, 0.3, "Does it survive the bus?", YELLOW, INK, { depth = 0.02 })
	end
	F.officeDesk(cf(15.2, 0, 11.6, 90), g, { w = 1.7, monitors = 2, style = 2, accent = YELLOW, mug = YELLOW, drawers = false, plant = true })
	F.plant(cf(21.2, 0, 14.6), g, { kind = "ficus", h = 1.8, pot = BLUE }) F.plant(cf(7, 0, 7), g, { kind = "monstera", h = 1.7, pot = YELLOW }) tag(cf(7, 0.1, 7.32), g, "Plant, 3") F.extinguisher(cf(21.85, 0, 7.2, -90), g)
	guide(g, { { 14, 6.4 }, { 14, 15.4 } }, BLUE)
end

------------------------------------------------------------------ outside
do
	local g = require("../lib/outlook")(root, { base = -8.4, seed = 44 })
	for i, q in { { 9, 33, 1.7 } } do R.tree(cf(q[1], -8.4, q[2], i * 70), g, q[3], "light", i * 5, 8) end
	for i = 0, 3 do F.oval(g, O, { 60, 16 + i % 2 * 7, 26 }, { -48 + i * 32, -8, -62 - i % 2 * 12 }, i % 2 == 0 and hex("#86AE6C") or hex("#6F9C64"), { material = "Grass" }) end for i = 0, 4 do R.pine(cf(-22 + i * 9, -8.4, -20 - (i * 5 % 4) * 4), g, 9 + (i * 3 % 4), i + 3) end
	F.oval(g, O, { 40, 16, 90 }, { -66, -8, 6 }, hex("#86AE6C"), { material = "Grass" })
end

S.save("assets/maps/EF2First.rbxm", 28000)
