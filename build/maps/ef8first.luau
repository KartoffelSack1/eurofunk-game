-- EF8, first floor. Run in the project folder: lune run build/maps/ef8first.luau
-- Meters, origin = lift door, +X right, +Z into the floor (towards the window front and the sun), floor top y = 0.
-- S.save moves everything to x = 20000 studs. Plan:
--   z -8 .. 3.4     Development behind glass (x -22 .. -5), lift lobby (x -5 .. 5), Workout zone (x 5 .. 22)
--   z  3.4 .. 6     corridor from x -22 (bridge to EF2) to 22 (bridge to EF1)
--   z  6 .. 22      Playground (x -22 .. -4) | IT Core (x -4 .. 22) with its server room (x 10.4 .. 22, z 6 .. 13)
-- Mood: warm orange and yellow on raw concrete, birch wood, black steel.
local kit = require("../lib/kit")
local F = require("../lib/furniture")
local Shell = require("../lib/shell")
local Text = require("../../src/shared/Text")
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

local root = kit.group("EF8First", nil)
local H, RH = 3.2, 4.2 -- ceilings: corridor, big rooms
local CONC = hex("#DDD8CE")
local S = Shell.new(root, { h = H, wall = hex("#F4EFE6") })
local G = S.G
local IN, OUT = 0.12, 0.3
local WARM, DAY, COLD = Shell.WARM, Shell.DAY, Shell.COLD
local ORANGE, YELLOW, INK, BIRCH = hex("#F0832B"), hex("#FFC531"), hex("#22262C"), hex("#E3C79C")
local DEEP, CREAM, ICE, FROST = hex("#C75A1C"), hex("#FFF3DF"), hex("#5FC3EE"), hex("#DDEFF8")
local BLACK = hex("#15181C")

------------------------------------------------------------------ floors
do
	S.slab(-22.3, -8.3, 22.3, 22.3, -0.08, 0.5, hex("#8D9094"), "Concrete", { name = "Foundation" })
	S.slab(-22, -0.1, 22, 6, 0, 0.1, hex("#CFCABF"), "Concrete", { name = "LobbyFloor" })
	S.slab(-22, -6, -5, 3.4, 0.002, 0.1, hex("#8F8A84"), "Fabric", { name = "DevFloor" })
	S.slab(5, -8, 22, 3.4, 0.002, 0.1, hex("#34373C"), "SmoothPlastic", { name = "GymFloor" })
	S.slab(-22, 6, -4, 22, 0, 0.1, hex("#DDBE92"), "WoodPlanks", { name = "PlayFloor" })
	S.slab(-4, 6, 22, 22, 0, 0.1, hex("#A9A59D"), "Concrete", { name = "CoreFloor" })
	for _, s in { -1, 1 } do S.slab(s == 1 and 22 or -29, 3.4, s == 1 and 29 or -22, 6, 0, 0.1, hex("#8D9094"), "Concrete", { name = "BridgeFloor" }) end
	S.tiles(-22, 3.4, 22, 6, 2, 1.3, { hex("#C5BFB3"), hex("#D7D2C7"), hex("#CBC5B8") }, 4, "Concrete", 5)
	S.tiles(-5, 0, 5, 3.4, 2, 1.1, { hex("#C5BFB3"), hex("#D7D2C7") }, 4, "Concrete", 2)
	S.tiles(-22, 6, -4, 22, 2.6, 0.6, { hex("#D2B184"), hex("#E6CAA1"), hex("#D8B88B") }, 3, "WoodPlanks", 3)
	S.tiles(-4, 13, 22, 22, 2.6, 2.2, { hex("#A19D95"), hex("#B3AFA7") }, 4, "Concrete", 1)
	S.tiles(-21.9, -5.9, -5.1, 3.3, 1.4, 0.7, { hex("#9A958F"), hex("#85807A") }, 3, "Fabric", 1)
end

------------------------------------------------------------------ walls
do
	local conc = { color = CONC, material = "Concrete" }
	local function wall(x1, z1, x2, z2, o) for k, v in conc do if o[k] == nil then o[k] = v end end S.wall(x1, z1, x2, z2, o) end
	-- lobby, Development, gym
	wall(-5, 0, 5, 0, { h = H + IN })
	wall(-5, -6, -5, 3.4, { h = H + IN }) wall(5, -8, 5, 3.4, { h = RH + IN })
	S.wall(-22, -6, -5, -6, { h = H + IN, t = OUT, inn = 1, ops = { { at = -17.6, w = 6, kind = "window" }, { at = -9.4, w = 6, kind = "window" } } })
	S.wall(-22, -6, -22, 3.4, { h = H + IN, t = OUT })
	S.glass(-22, 3.4, -5, 3.4, { ops = { { at = -6.4, w = 1.1, id = "Development", locked = true, hinge = 1 } }, frost = false, post = 1.4 })
	wall(5, -8, 22, -8, { h = RH + IN, t = OUT, inn = 1, ops = { { at = 11, w = 7, kind = "window", sill = 0.5, top = 3.4, blind = 1 } } })
	wall(22, -8, 22, 3.4, { h = RH + IN, t = OUT })
	S.glass(5, 3.4, 11.6, 3.4, { frost = false, post = 1.6 }) S.glass(15.4, 3.4, 22, 3.4, { frost = false, post = 1.6 })
	B(G.Walls, O, { 17, RH - H + 0.3, 0.16 }, { 13.5, (RH + H) / 2 + 0.03, 3.4 }, ORANGE, { name = "Wall", shadow = false })
	-- corridor ends: closed bridges
	S.glass(-22, 3.4, -22, 6, { ops = { { at = 4.7, w = 1.3, id = "Bridge to EF2", locked = true, side = -1 } }, post = 0.6 })
	S.glass(22, 3.4, 22, 6, { ops = { { at = 4.7, w = 1.3, id = "Bridge to EF1", locked = true, side = 1 } }, post = 0.6 })
	-- corridor to the big rooms
	S.glass(-22, 6, -15.2, 6, { frost = false, post = 1.6 }) S.glass(-10.8, 6, -4, 6, { frost = false, post = 1.6 })
	B(G.Walls, O, { 18, RH - H + 0.3, 0.16 }, { -13, (RH + H) / 2 + 0.03, 6 }, YELLOW, { name = "Wall", shadow = false })
	wall(-4, 6, 22, 6, { h = RH + IN, ops = { { at = -2, w = 2, kind = "door", id = "ITCore", double = true, access = "Department", side = -1, color = ORANGE, readerX = 1.35 } } })
	wall(-4, 6, -4, 22, { h = RH + IN })
	S.wall(-22, 6, -22, 22, { h = RH + IN, t = OUT, color = CONC, material = "Concrete" })
	S.wall(22, 6, 22, 22, { h = RH + IN, t = OUT, color = CONC, material = "Concrete" })
	S.glass(-22, 22, -4, 22, { h = RH, frost = false, post = 2, rails = { 0.9, 3.2 }, t = 0.9 })
	S.glass(-4, 22, 22, 22, { h = RH, frost = false, post = 2, rails = { 0.9, 3.2 }, t = 0.9 })
	-- server room behind glass
	S.glass(10.4, 6.1, 10.4, 13, { h = RH, frost = false, post = 1.7, tint = hex("#CBEBFA"), rails = { 2.5 } })
	S.glass(10.4, 13, 22, 13, { h = RH, frost = false, post = 1.6, tint = hex("#CBEBFA"), rails = { 2.5 }, ops = { { at = 12.4, w = 1.1, id = "Server room", side = 1, hinge = -1 } } })
end

------------------------------------------------------------------ stations and anchors
S.station("CableRescue", cf(4, 0, 6.76), { w = 6, h = 3.4, y = 2, view = 5.4, eye = 1.8, stand = 3.1 })
S.station("CoolServers", cf(16.2, 0, 6.76), { w = 6.4, h = 3.6, y = 2.05, view = 5.7, eye = 1.8, stand = 3.3 })
S.station("LaptopPit", cf(21.14, 0, 17.5, -90), { w = 6, h = 3.4, y = 2, view = 5.4, eye = 1.8, stand = 3.1 })
do
	kit.anchor("Spawn", { Id = "EF8First" }, cf(0, 0.1, 2.2, 180), G.Anchors)
	for i, q in { { 5.3, 0.25, -7.7 }, { 2.1, 0.71, 20.9 }, { -21.7, 0.25, 18.4 }, { 12.8, 0.25, 21.7 } } do kit.anchor("LostSpot", { Id = "EF8First" .. i }, cf(q[1], q[2], q[3]), G.Anchors, { 0.5, 0.5, 0.5 }) end -- places of lost things
	S.way("Lift", 0, 1.5) S.interact("Lift", 0.98, 1.25, 0.25)
	S.way("ITCore", -0.9, 11.1) S.interact("Talk:ITCoreLead", -1.7, 1.3, 11.1) S.npc("ITCoreLead", -3.1, 11.1, -90)
	S.npc("ITCoreMate1", 6.4, 17.9, 160) S.npc("ITCoreMate2", 20.9, 11.5, 35)
	S.way("ExamITCore", -1.3, 17.6) S.interact("Task:ExamITCore", -2.1, 1.35, 17.6)
	S.ambience("Lobby", -22, 0, 22, 6) S.ambience("Lobby", -22, 6, -4, 22, RH) S.ambience("Lobby", 5, -8, 22, 3.4, RH) S.ambience("Office", -4, 6, 22, 22, RH)
end

------------------------------------------------------------------ ceilings and light
do
	local r = G.Ceiling
	local function roof(x1, z1, x2, z2, y, color, material) S.slab(x1, z1, x2, z2, y + 0.6, 0.6, color, material, { name = "Roof", parent = r, shadow = true }) end
	roof(-22.3, -6.3, 4.92, 5.92, H, hex("#F1ECE1"), "Plaster") roof(4.92, 3.4, 22.3, 5.92, H, hex("#F1ECE1"), "Plaster") roof(4.92, -8.3, 22.3, 3.4, RH, hex("#1E2125"), "SmoothPlastic")
	roof(-22.3, 5.92, -4, 22.3, RH, hex("#F3E3C4"), "Plaster") roof(-4, 5.92, 22.3, 22.3, RH, hex("#CFCAC0"), "Concrete")
	for _, s in { -1, 1 } do roof(s == 1 and 22.3 or -29, 3.2, s == 1 and 29 or -22.3, 6.1, H, hex("#8D9094"), "Concrete") end
	-- IT Core: concrete beams, black cable tray with orange cables, pendant tubes
	for _, z in { 9.75, 13.2, 21.6 } do B(r, O, { z < 13 and 14.4 or 26, 0.26, 0.3 }, { z < 13 and 3.2 or 9, RH - 0.13, z }, hex("#BFBAB0"), { material = "Concrete", collide = false, shadow = false }) end
	for _, x in { 0.9 } do for _, s in { -1, 1 } do B(r, O, { 0.03, 0.1, 12.2 }, { x + s * 0.2, 3.72, 15.9 }, INK, METAL) end for i = 0, 12 do B(r, O, { 0.4, 0.02, 0.05 }, { x, 3.69, 10 + i * 0.96 }, INK, METAL) end
		for i, col in { ORANGE, YELLOW, ORANGE, K.grey } do Cyl(r, cf(x - 0.15 + (i - 1) * 0.1, 3.73, 15.9, 0, 90), 0.05, 12.1, { 0, 0, 0 }, col, FLAT) end for _, z in { 10.5, 15.5, 20.5 } do for _, s in { -1, 1 } do Cyl(r, O, 0.012, 0.5, { x + s * 0.2, 3.95, z }, INK, FLAT) end end end
	for _, q in { { 4.2, 16.4, 4 }, { 4.2, 19.6, 4 }, { 10.4, 18, 4 } } do S.lamp(q[1], q[2], q[3], 0, 7.5, 1.5, DAY, { h = RH, y = 3.0, w = 0.09, frame = ORANGE }) end
	S.lamp(-1.6, 11.1, 3, 90, 6, 1.4, WARM, { h = RH, y = 2.9, w = 0.09, frame = ORANGE }) S.lamp(5.4, 11.2, 4, 0, 7, 1.2, DAY, { h = RH, y = 3.6, w = 0.09, frame = INK }) S.lamp(16, 20.4, 4, 0, 7, 1.2, DAY, { h = RH, y = 3.6, w = 0.09, frame = INK })
	S.fill(0, 2.2, 16.5, 12, 0.9) S.fill(6, 2.2, 10.5, 12, 0.7) S.fill(9.5, 2.2, 17.6, 12, 0.8) S.fill(17, 2.4, 17.5, 11, 0.8)
end

------------------------------------------------------------------ small things of this floor
local function sign(at, g, w, h, text, bg, fg, o) o = o or {} return F.sign(at, g, { w = w, h = h, text = text, bg = bg or INK, color = fg or K.white, depth = o.depth or 0.03, glow = o.glow, size = o.size, t = o.t }) end
-- closed laptops on top of each other, never quite straight
local LIDS = { hex("#3A3F46"), hex("#B4B9C0"), hex("#24272C"), hex("#8C939B"), hex("#D5D8DC") }
local function pile(g, at, n, seed)
	for i = 0, n - 1 do
		local k = i * 7 + (seed or 0)
		B(g, at, { 0.34, 0.022, 0.24 }, { math.sin(k) * 0.02, 0.013 + i * 0.026, math.cos(k * 1.7) * 0.016 }, LIDS[k % #LIDS + 1], { collide = false, shadow = i == n - 1, ry = math.sin(k * 2.3) * 9, name = "OldLaptop", material = k % 2 == 0 and "Metal" or nil })
		if k % 3 == 0 then B(g, at, { 0.05, 0.012, 0.004 }, { 0.05, 0.013 + i * 0.026, 0.122 }, YELLOW, FLAT) end
	end
end
-- steel shelf with labelled boxes. labels = rows of texts, bottom row first
local function labelShelf(g, at, w, h, rows, tones)
	local n = #rows
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do B(g, at, { 0.045, h, 0.045 }, { x * (w / 2 - 0.022), h / 2, 0.24 + z * 0.2 }, INK, { shadow = false, collide = false, material = "Metal" }) end end
	B(g, at, { w, h, 0.44 }, { 0, h / 2, 0.24 }, K.white, { t = 1, shadow = false })
	for i, row in rows do
		local y = 0.1 + (i - 1) * (h - 0.12) / n
		B(g, at, { w, 0.035, 0.46 }, { 0, y, 0.24 }, C.steel, { shadow = i == n, collide = false, material = "Metal" })
		local bw = (w - 0.12) / #row
		for k, text in row do
			if text ~= "" then
				local bh = math.min((h - 0.12) / n - 0.1, 0.34) - ((i + k) % 3) * 0.02
				local tone = tones[(i * 2 + k) % #tones + 1]
				local b = B(g, at, { bw - 0.05, bh, 0.36 }, { -w / 2 + 0.06 + (k - 0.5) * bw, y + 0.018 + bh / 2, 0.25 + (k % 2) * 0.015 }, tone, { collide = false, shadow = false, name = "LabelBox" })
				F.draw(b, "Back", { { 0.08, 0.3, 0.84, 0.46, bg = K.white, corner = 0.1 }, { 0.11, 0.35, 0.78, 0.36, text = text, color = INK }, { 0.4, 0.08, 0.2, 0.1, bg = INK, corner = 0.5 } })
			end
		end
	end
end
local function bell(g, at)
	Cyl(g, at, 0.13, 0.02, { 0, 0.01, 0 }, INK, FLAT) F.oval(g, at, { 0.12, 0.12, 0.12 }, { 0, 0.025, 0 }, hex("#E2B13C"), { material = "Metal" }) Cyl(g, at, 0.022, 0.03, { 0, 0.095, 0 }, C.steel, METAL)
end
local function tyre(g, at, d, w, rim) -- lying, axis up
	Cyl(g, at, d, w, { 0, w / 2, 0 }, hex("#1B1D20"), { collide = false, shadow = true }) Cyl(g, at, d * 0.96, w * 0.3, { 0, w / 2, 0 }, hex("#2B2E33"), FLAT) Cyl(g, at, d * 0.6, w + 0.012, { 0, w / 2, 0 }, rim or C.steel, METAL) Cyl(g, at, d * 0.2, w + 0.02, { 0, w / 2, 0 }, INK, FLAT)
	for i = 0, 4 do B(g, at * cf(0, w + 0.007, 0, i * 72), { d * 0.05, 0.008, d * 0.24 }, { 0, 0, d * 0.18 }, INK, FLAT) end
end
local function clock(g, at, d, hour, minute)
	Cyl(g, at * cf(0, 0, 0, 0, 90), d, 0.06, { 0, 0.03, 0 }, INK, { collide = false, shadow = false }) Cyl(g, at * cf(0, 0, 0, 0, 90), d * 0.9, 0.064, { 0, 0.033, 0 }, K.white, FLAT)
	for i = 0, 11 do B(g, at * cf(0, 0, 0.067, 0, 0, i * 30), { i % 3 == 0 and 0.022 or 0.01, d * 0.08, 0.004 }, { 0, d * 0.38, 0 }, INK, FLAT) end
	B(g, at * cf(0, 0, 0.07, 0, 0, -(hour * 30 + minute * 0.5)), { 0.03, d * 0.27, 0.006 }, { 0, d * 0.11, 0 }, INK, FLAT) B(g, at * cf(0, 0, 0.075, 0, 0, -minute * 6), { 0.02, d * 0.4, 0.006 }, { 0, d * 0.17, 0 }, K.red, FLAT) Cyl(g, at * cf(0, 0, 0, 0, 90), 0.05, 0.085, { 0, 0.043, 0 }, INK, FLAT)
end
local function guide(g, pts, color) -- line on the floor
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		B(g, cf((a[1] + b[1]) / 2, 0.005, (a[2] + b[2]) / 2, math.deg(math.atan2(-dz, dx))), { math.sqrt(dx * dx + dz * dz) + 0.1, 0.01, 0.1 }, { 0, 0, 0 }, color, { collide = false, shadow = false, name = "GuideLine" })
	end
end

------------------------------------------------------------------ lift lobby
do
	local g = G.Lobby
	U.lift(cf(0, 0, 0.075), g, { floor = "1" })
	B(g, O, { 9.8, 3.18, 0.02 }, { 0, 1.59, 0.085 }, ORANGE, FLAT)
	-- the building in orange and yellow, drawn from thin plates
	for i = 0, 5 do B(g, O, { 0.36, 0.5 + (i * 5 % 4) * 0.32, 0.03 + i * 0.004 }, { -4.6 + i * 0.4, (0.5 + (i * 5 % 4) * 0.32) / 2, 0.11 }, ({ YELLOW, DEEP, hex("#FFDA7A") })[i % 3 + 1], FLAT) end
	sign(cf(-3.1, 2.35, 0.11), g, 1.9, 0.95, "EF8", ORANGE, K.white, { depth = 0.02, size = 0.95 }) sign(cf(-3.0, 1.78, 0.11), g, 2.6, 0.24, "First floor: help yourself, then ask us", ORANGE, CREAM, { depth = 0.02 })
	logo.full(cf(3.1, 1.95, 0.135), 0.62, g, { depth = 0.03 })
	B(g, O, { 2.1, 0.95, 0.03 }, { 3.1, 1.95, 0.105 }, CREAM, FLAT)
	-- directory
	local dir = B(g, cf(-4.9, 1.65, 1.75, 90), { 1.8, 1.75, 0.05 }, { 0, 0, 0 }, INK, { collide = false, shadow = false, name = "Directory" })
	local items = { { 0, 0, 1, 1, bg = INK }, { 0, 0, 1, 0.02, bg = ORANGE }, { 0.07, 0.05, 0.86, 0.11, text = "EF8  Where is what?", color = K.white, align = "Left" } }
	for i, r in { { "1", "IT Core  (door left)", true }, { "1", "Playground  (left)", true }, { "1", "Workout zone  (right)", true }, { "1", "Developers. Psst." }, { "2", "More developers. Psst!" }, { "0", "Bikes and good intentions" } } do
		local y = 0.2 + (i - 1) * 0.128
		if r[3] then table.insert(items, { 0.05, y, 0.9, 0.115, bg = hex("#3B332C"), corner = 0.12 }) end
		table.insert(items, { 0.08, y + 0.025, 0.1, 0.066, text = r[1], color = r[3] and YELLOW or K.grey }) table.insert(items, { 0.22, y + 0.026, 0.7, 0.062, text = r[2], color = r[3] and K.white or hex("#A9B0B8"), align = "Left", bold = r[3] == true })
	end
	F.draw(dir, "Back", items)
	-- bench of birch cubes, poster, plants
	local Q = cf(4.55, 0, 1.75, -90)
	for i = 0, 3 do B(g, Q, { 0.56, 0.44, 0.5 }, { -0.87 + i * 0.58, 0.22, 0 }, BIRCH, { material = "Wood", shadow = true }) B(g, Q, { 0.54, 0.08, 0.48 }, { -0.87 + i * 0.58, 0.48, 0 }, ({ ORANGE, YELLOW, hex("#E9E3D8"), DEEP })[i + 1], CLOTH) end
	F.poster(cf(4.91, 1.8, 1.75, -90), g, { w = 0.95, h = 1.25, title = "It works on my floor.", bg = YELLOW, color = INK, art = { { 0.24, 0.52, 0.52, 0.28, bg = INK, corner = 0.08 }, { 0.27, 0.545, 0.46, 0.21, bg = ORANGE }, { 0.16, 0.8, 0.68, 0.035, bg = INK, corner = 0.5 }, { 0.44, 0.59, 0.12, 0.1, text = ":)", color = K.white } } })
	F.plant(cf(-4.5, 0, 0.55), g, { kind = "snake", h = 1.2, pot = YELLOW }) F.plant(cf(4.5, 0, 0.45), g, { kind = "monstera", h = 1.7, pot = hex("#D9D4CA") }) F.recycling(cf(-4.55, 0, 3.0, 90), g)
	-- boxes of light on the ceiling
	for i, q in { { -1.3, 1.5, 1.1 }, { 0.15, 2.4, 1.4 }, { 1.6, 1.4, 0.9 } } do B(G.Ceiling, O, { q[3], 0.1, q[3] }, { q[1], 3.05 - i * 0.04, q[2] }, ({ YELLOW, ORANGE, DEEP })[i], FLAT) B(G.Ceiling, O, { q[3] - 0.12, 0.02, q[3] - 0.12 }, { q[1], 2.995 - i * 0.04, q[2] }, WARM, NEON) Cyl(G.Ceiling, O, 0.03, 0.3, { q[1], 3.07, q[2] }, INK, FLAT) end
	local l = B(G.Ceiling, O, { 2, 0.02, 2 }, { 0, 2.8, 2.2 }, DAY, { t = 1, collide = false, shadow = false, name = "LobbyLight" }) kit.beam(l, { range = 6.5, brightness = 1.7, angle = 160, color = hex("#FFF1DC") })
	S.fill(0, 1.9, 3.4, 10, 0.9)
	guide(g, { { 0.2, 1.2 }, { 0.2, 4.6 }, { -2, 4.6 }, { -2, 5.85 } }, ORANGE) guide(g, { { -0.05, 1.2 }, { -0.05, 4.35 }, { -13, 4.35 }, { -13, 6.4 } }, YELLOW) guide(g, { { 0.45, 1.2 }, { 0.45, 4.35 }, { 13.5, 4.35 }, { 13.5, 3.2 } }, K.red)
	U.exitSign(cf(1.75, 2.85, 0.135), g)
end

------------------------------------------------------------------ corridor and bridges
do
	local g = G.Corridor
	for _, x in { -17, -9, 9.5, 17.5 } do S.lamp(x, 4.7, 4.6, 0, 7, 1.3, DAY, { w = 0.08, frame = ORANGE }) end
	for x = -20.8, 21, 2.6 do if math.abs(x) > 5 then B(G.Ceiling, O, { 0.05, 0.12, 2.48 }, { x, H - 0.06, 4.7 }, BIRCH, WOOD) end end
	S.fill(12, 1.9, 4.8, 9, 0.6) S.fill(-12, 1.9, 4.8, 9, 0.6)
	sign(cf(-2, 2.78, 5.9, 180), g, 2.6, 0.42, "IT Core", ORANGE, K.white, { glow = true, depth = 0.05 }) sign(cf(-13, 2.86, 5.9, 180), g, 3.4, 0.42, "Playground", YELLOW, INK, { glow = true, depth = 0.05 })
	sign(cf(13.5, 2.86, 3.5), g, 3.4, 0.42, "Workout zone", K.red, K.white, { glow = true, depth = 0.05 }) sign(cf(-13.5, 2.86, 3.5), g, 3, 0.4, "Development", INK, YELLOW, { depth = 0.05 })
	for _, x in { -15.2, -10.8 } do B(g, O, { 0.18, RH - 0.1, 0.2 }, { x, 2.05, 6 }, YELLOW, { shadow = false, name = "Post" }) end for _, x in { 11.6, 15.4 } do B(g, O, { 0.18, RH - 0.1, 0.2 }, { x, 2.05, 3.4 }, ORANGE, { shadow = false, name = "Post" }) end
	-- the sign everybody whispers about
	local w = B(g, cf(-9.9, 1.62, 3.46), { 1.9, 0.62, 0.02 }, { 0, 0, 0 }, CREAM, { collide = false, shadow = false, name = "WhisperSign" })
	F.draw(w, "Back", { { 0, 0, 1, 1, bg = CREAM }, { 0, 0, 0.02, 1, bg = ORANGE }, { 0.05, 0.12, 0.64, 0.36, text = "Developers.", align = "Left" }, { 0.05, 0.52, 0.64, 0.3, text = "Please whisper.", align = "Left", bold = false }, { 0.76, 0.14, 0.17, 0.72, bg = YELLOW, corner = 0.5 }, { 0.8, 0.36, 0.03, 0.09, bg = INK, corner = 0.5 }, { 0.86, 0.36, 0.03, 0.09, bg = INK, corner = 0.5 }, { 0.835, 0.46, 0.02, 0.34, bg = DEEP, corner = 0.5 }, { 0.81, 0.57, 0.07, 0.05, bg = INK, corner = 0.5 } })
	-- graphic wall of IT Core: a cable that draws a line through the whole corridor
	local p = R.on(g, O)
	B(g, O, { 21.7, 1.1, 0.02 }, { 10.9, 0.55, 5.915 }, ORANGE, FLAT)
	p.tube("WallCable", { { -0.4, 1.3, 5.9 }, { 2, 1.5, 5.9 }, { 4.4, 2.2, 5.9 }, { 6.2, 1.5, 5.9 }, { 8.6, 1.4, 5.9 }, { 10.4, 2.3, 5.9 }, { 12.6, 1.6, 5.9 }, { 15.8, 1.35, 5.9 }, { 18.6, 1.8, 5.9 } }, 0.05, INK, "SmoothPlastic", 4) B(g, O, { 0.3, 0.18, 0.08 }, { 18.75, 1.82, 5.88 }, INK, FLAT) for _, s in { -1, 1 } do B(g, O, { 0.12, 0.02, 0.02 }, { 18.95, 1.82 + s * 0.045, 5.88 }, C.steel, METAL) end
	for i, q in { { "There is no cloud. It is the room behind this wall.", INK }, { "Backups are like umbrellas.", DEEP }, { "Update now? Update later? Update on Friday at five!", hex("#2C5C74") } } do F.poster(cf(3 + (i - 1) * 5.6 + (i == 2 and -1 or 0), 1.95, 5.86, 180), g, { w = 0.95, h = 1.3, title = q[1], bg = q[2], art = { { 0.3, 0.58, 0.4, 0.2, bg = i == 1 and hex("#DCE8EF") or YELLOW, corner = 0.5 }, { 0.2, 0.67, 0.6, 0.12, bg = i == 1 and hex("#DCE8EF") or YELLOW, corner = 0.5 }, { 0.3, 0.86, 0.4, 0.025, bg = K.white } } }) end
	F.extinguisher(cf(20.4, 0, 5.92, 180), g) F.plant(cf(-21.3, 0, 5.4), g, { kind = "ficus", h = 1.9, pot = ORANGE }) F.plant(cf(21.3, 0, 5.4), g, { kind = "ficus", h = 1.9, pot = YELLOW })
	F.sofa(cf(8.2, 0, 5.35, 180), g, { w = 1.8, color = YELLOW })
	-- two closed bridges
	for _, s in { -1, 1 } do
		local b = G.Bridge
		for _, z in { 3.4, 6 } do B(b, O, { 7, 1.0, 0.08 }, { s * 25.5, 0.5, z }, hex("#E4DFD3"), { shadow = false }) B(b, O, { 7, 2.2, 0.03 }, { s * 25.5, 2.1, z }, K.glass, { material = "Glass", t = 0.7, shadow = false }) B(b, O, { 6.6, 0.03, 0.03 }, { s * 25.5, 0.12, z + (z < 4 and 0.06 or -0.06) }, WARM, NEON) end
		for i = 0, 3 do for _, z in { 3.45, 5.95 } do B(b, O, { 0.07, 3.2, 0.1 }, { s * (23.4 + i * 1.5), 1.6, z }, K.dark, { shadow = false }) end end
		B(b, O, { 0.15, 3.2, 2.7 }, { s * 29, 1.6, 4.7 }, hex("#E9E5DC"), { shadow = false }) B(b, O, { 0.05, 2.2, 1.3 }, { s * 28.9, 1.1, 4.7 }, hex("#3B3E42"), FLAT)
		sign(cf(s * 28.88, 2.6, 4.7, -s * 90), b, 1.1, 0.35, s == 1 and "EF1" or "EF2", s == 1 and K.red or hex("#2C5C93"), K.white, { glow = true }) sign(cf(s * 21.93, 2.78, 4.7, -s * 90), g, 1.7, 0.3, s == 1 and "Bridge to EF1" or "Bridge to EF2", INK, K.white, { depth = 0.05 })
		local t = B(b, cf(s * 22.7, 1.3, 4.7, -s * 90), { 1.5, 0.42, 0.03 }, { 0, 0, 0 }, C.yellow, FLAT)
		F.draw(t, "Back", { { 0, 0, 1, 1, bg = C.yellow }, { 0.04, 0.12, 0.92, 0.46, text = "Bridge closed" }, { 0.04, 0.6, 0.92, 0.3, text = s == 1 and "Somebody forgot the badge on the other side" or "Too much wind for loose cables", bold = false } })
		for _, z in { 4.05, 5.35 } do Cyl(b, O, 0.05, 1.5, { s * 22.7, 0.75, z }, K.dark, FLAT) Cyl(b, O, 0.3, 0.03, { s * 22.7, 0.015, z }, K.dark, FLAT) end
	end
end

------------------------------------------------------------------ Development: seen through the glass, quiet
do
	local g = G.Development
	for i = 0, 3 do
		local x = -19.6 + i * 3.9
		F.officeDesk(cf(x, 0, -0.2, 0), g, { w = 1.8, monitors = 2, style = i + 1, accent = i % 2 == 0 and ORANGE or YELLOW, mug = ({ ORANGE, K.white, YELLOW, K.red })[i + 1], chair = hex("#4A4744"), drawers = false, plant = i == 2, chairTurn = i * 7 - 8 })
		B(g, O, { 2.1, 0.55, 0.05 }, { x, 1.05, -0.66 }, i % 2 == 0 and ORANGE or hex("#E9E3D8"), CLOTH) for _, s in { -1, 1 } do B(g, O, { 0.04, 0.9, 0.05 }, { x + s, 0.45, -0.66 }, INK, FLAT) end
	end
	-- big code screens on the back wall between the windows, a duck for every problem
	local code = { { 0, 0, 1, 1, bg = hex("#14181E") }, { 0, 0, 1, 0.07, bg = hex("#232932") }, { 0.02, 0.012, 0.3, 0.046, text = "desk_lift.lua", color = YELLOW, align = "Left" } }
	for i = 0, 15 do
		local y, x = 0.1 + i * 0.054, 0.06 + ({ 0, 1, 2, 2, 1, 1, 2, 3, 3, 2, 1, 0, 0, 1, 1, 0 })[i + 1] * 0.045
		table.insert(code, { 0.015, y, 0.025, 0.032, text = tostring(i + 41), color = hex("#56606C"), bold = false })
		for k = 0, i % 3 + 1 do local w = 0.06 + ((i * 7 + k * 5) % 6) * 0.03 table.insert(code, { x, y + 0.006, w, 0.022, bg = ({ hex("#F0832B"), hex("#7CC6E0"), hex("#D9DEE4"), hex("#9ACB73"), YELLOW })[(i * 3 + k * 2) % 5 + 1], corner = 0.4 }) x += w + 0.014 end
	end
	for _, x in { -13.5 } do U.screen(cf(x, 1.85, -5.8), g, 1.5, 1.5, code) end
	F.whiteboard(cf(-5.12, 1.65, -1.2, -90), g, 2.6, 1.3, { { 0.05, 0.08, 0.5, 0.14, text = "Bugs", align = "Left", color = K.red }, { 0.05, 0.28, 0.44, 0.1, text = "99 little bugs in the code", align = "Left", bold = false }, { 0.05, 0.4, 0.44, 0.1, text = "take one down", align = "Left", bold = false }, { 0.05, 0.52, 0.44, 0.1, text = "127 little bugs in the code", align = "Left", bold = false }, { 0.58, 0.16, 0.16, 0.16, bg = YELLOW }, { 0.78, 0.2, 0.16, 0.16, bg = ORANGE }, { 0.6, 0.42, 0.16, 0.16, bg = hex("#9ACB73") }, { 0.78, 0.46, 0.16, 0.16, bg = YELLOW } })
	F.bookcase(cf(-21.75, 0, -3, 90), g, { w = 2, h = 1.8, levels = 4 }) F.plant(cf(-21.2, 0, 2.6), g, { kind = "monstera", h = 1.8, pot = ORANGE }) F.plant(cf(-13.6, 0, -5.2), g, { kind = "small", h = 0.5, pot = YELLOW }) F.pouf(cf(-17.6, 0, -4), g, 0.7, 0.45, ORANGE) F.pouf(cf(-16.6, 0, -4.4), g, 0.6, 0.4, YELLOW)
	do -- the duck
		local D = cf(-9.4, 0, -4.4, 20) Cyl(g, D, 0.7, 0.5, { 0, 0.25, 0 }, CREAM, { shadow = true }) F.oval(g, D, { 0.62, 0.44, 0.8 }, { 0, 0.7, 0 }, YELLOW) F.ball(g, D, 0.4, { 0, 1.02, 0.2 }, YELLOW, FLAT) F.oval(g, D, { 0.2, 0.08, 0.22 }, { 0, 0.98, 0.42 }, ORANGE) for _, s in { -1, 1 } do F.ball(g, D, 0.05, { s * 0.1, 1.09, 0.375 }, INK, FLAT) F.oval(g, D, { 0.14, 0.26, 0.46 }, { s * 0.3, 0.74, -0.06 }, hex("#F2B21E")) end F.oval(g, D, { 0.2, 0.2, 0.3 }, { 0, 0.86, -0.4 }, YELLOW, { rx = 40 })
		sign(D * cf(0, 0.27, 0.36), g, 0.6, 0.2, "Explain it to the duck", ORANGE, K.white)
	end
	for _, x in { -17.6, -9.4 } do S.lamp(x, -0.4, 5.4, 0, 7, 1.2, WARM, { w = 0.09, y = 2.6, frame = INK }) end S.fill(-13.5, 2, -2.6, 13, 0.7)
end

------------------------------------------------------------------ Playground
do
	local g = G.Playground
	-- wall colours: a big sun over the hills on the wall to IT Core
	local A = cf(-4.09, 0, 14, -90) -- local X = +z
	B(g, A, { 15.8, RH, 0.02 }, { 0, RH / 2, 0 }, CREAM, FLAT) B(g, A, { 15.8, 1.0, 0.03 }, { 0, 0.5, 0 }, YELLOW, FLAT)
	Cyl(g, A * cf(-0.2, 2.35, 0, 0, 90), 2.9, 0.03, { 0, 0, 0 }, YELLOW, FLAT) Cyl(g, A * cf(-0.2, 2.35, 0, 0, 90), 2.2, 0.036, { 0, 0, 0 }, ORANGE, FLAT) Cyl(g, A * cf(-0.2, 2.35, 0, 0, 90), 1.5, 0.042, { 0, 0, 0 }, DEEP, FLAT)
	sign(A * cf(4.6, 3.3, 0.03), g, 4.6, 0.8, "Playground", CREAM, DEEP, { depth = 0.012 }) sign(A * cf(4.6, 2.72, 0.03), g, 4.4, 0.24, "Rules: 1. Play fair. 2. Losers bring coffee.", CREAM, INK, { depth = 0.012 })
	-- table tennis
	do
		local Q = cf(-9.6, 0, 16.4, 90)
		B(g, Q, { 6.4, 0.012, 3.9 }, { 0, 0.006, 0 }, hex("#C8641F"), FLAT) for _, s in { -1, 1 } do B(g, Q, { 6.2, 0.014, 0.05 }, { 0, 0.007, s * 1.85 }, K.white, FLAT) B(g, Q, { 0.05, 0.014, 3.7 }, { s * 3.08, 0.007, 0 }, K.white, FLAT) end
		B(g, Q, { 2.74, 0.04, 1.525 }, { 0, 0.74, 0 }, hex("#1F6E8C"), { shadow = true }) B(g, Q, { 2.7, 0.06, 1.49 }, { 0, 0.69, 0 }, INK, FLAT)
		for _, s in { -1, 1 } do B(g, Q, { 2.74, 0.004, 0.025 }, { 0, 0.762, s * 0.75 }, K.white, FLAT) B(g, Q, { 0.025, 0.004, 1.525 }, { s * 1.357, 0.762, 0 }, K.white, FLAT) end B(g, Q, { 2.74, 0.004, 0.012 }, { 0, 0.762, 0 }, K.white, FLAT)
		B(g, Q, { 0.012, 0.14, 1.75 }, { 0, 0.835, 0 }, hex("#2B3038"), { collide = false, shadow = false, t = 0.45 }) B(g, Q, { 0.02, 0.02, 1.76 }, { 0, 0.91, 0 }, K.white, FLAT) for _, s in { -1, 1 } do B(g, Q, { 0.03, 0.2, 0.03 }, { 0, 0.83, s * 0.88 }, INK, FLAT) end
		for _, x in { -0.95, 0.95 } do for _, z in { -0.55, 0.55 } do B(g, Q, { 0.06, 0.68, 0.06 }, { x, 0.34, z }, C.steel, METAL) end B(g, Q, { 0.06, 0.06, 1.2 }, { x, 0.1, 0 }, INK, FLAT) end
		for i, q in { { -1.05, 0.35, 30, K.red }, { 0.9, -0.3, 200, INK } } do local P = Q * cf(q[1], 0.768, q[2], q[3]) Cyl(g, P, 0.16, 0.014, { 0, 0.007, 0 }, q[4], FLAT) B(g, P, { 0.03, 0.02, 0.12 }, { 0, 0.01, 0.12 }, C.oak, WOOD) end F.ball(g, Q, 0.04, { -0.7, 0.785, -0.2 }, ORANGE, FLAT) F.ball(g, Q, 0.04, { 1.9, 0.03, 1.2 }, K.white, FLAT)
		sign(A * cf(4.9, 1.95, 0.05), g, 1.5, 0.85, "Developers 11 : 9 IT Core", INK, YELLOW) sign(A * cf(4.9, 1.42, 0.05), g, 1.5, 0.16, "The net was in the way.", INK, K.white)
	end
	-- arcade cabinets against the wall
	for i, q in { { "GOBLIN RUN", ORANGE, 0.62 }, { "PACKET MAN", hex("#7A4FB0"), 2.0 } } do
		local Q = A * cf(-6.9 + (i - 1) * 1.25, 0, 0.42)
		for _, s in { -1, 1 } do B(g, Q, { 0.05, 1.05, 0.78 }, { s * 0.36, 0.525, 0 }, q[2], { shadow = true }) B(g, Q, { 0.05, 0.9, 0.5 }, { s * 0.36, 1.45, -0.13 }, q[2], { shadow = true, collide = false }) B(g, Q, { 0.054, 0.03, 0.78 }, { s * 0.36, 0.7, 0 }, YELLOW, NEON) end
		B(g, Q, { 0.68, 0.95, 0.68 }, { 0, 0.48, 0 }, BLACK, FLAT) B(g, Q, { 0.68, 0.06, 0.34 }, { 0, 0.98, 0.24 }, INK, { collide = false, shadow = false, rx = 12 }) B(g, Q, { 0.68, 0.95, 0.12 }, { 0, 1.42, -0.3 }, BLACK, FLAT)
		local s = B(g, Q, { 0.62, 0.56, 0.02 }, { 0, 1.34, -0.06 }, BLACK, { collide = false, shadow = false, rx = -14, name = "Screen" })
		local art = { { 0, 0, 1, 1, bg = hex("#0C1024") }, { 0.06, 0.03, 0.4, 0.09, text = "SCORE 0404", color = YELLOW, align = "Left" }, { 0.6, 0.03, 0.34, 0.09, text = "LIFE 1", color = K.red } }
		if i == 1 then for k = 0, 4 do table.insert(art, { 0.02 + k * 0.2, 0.86 - (k % 2) * 0.18, 0.17, 0.05, bg = hex("#5AA05A") }) table.insert(art, { 0.08 + k * 0.2, 0.75 - (k % 2) * 0.18, 0.05, 0.06, bg = YELLOW, corner = 0.5 }) end table.insert(art, { 0.4, 0.68, 0.1, 0.16, bg = hex("#6BB544"), corner = 0.3 }) table.insert(art, { 0.37, 0.66, 0.16, 0.05, bg = K.red })
		else for k = 0, 5 do for r = 0, 3 do if (k + r) % 3 > 0 then table.insert(art, { 0.08 + k * 0.15, 0.24 + r * 0.18, 0.03, 0.036, bg = YELLOW, corner = 0.5 }) end end end table.insert(art, { 0.2, 0.36, 0.14, 0.15, bg = YELLOW, corner = 0.5 }) table.insert(art, { 0.62, 0.54, 0.13, 0.15, bg = K.red, corner = 0.3 }) table.insert(art, { 0.4, 0.72, 0.13, 0.15, bg = ICE, corner = 0.3 }) end
		F.draw(s, "Back", art, true) local top = sign(Q * cf(0, 1.8, 0.02), g, 0.7, 0.22, q[1], q[2], YELLOW, { glow = true, depth = 0.3 })
		Cyl(g, Q, 0.02, 0.09, { -0.16, 1.05, 0.26 }, C.steel, METAL) F.ball(g, Q, 0.05, { -0.16, 1.1, 0.26 }, K.red, FLAT) for k = 0, 2 do Cyl(g, Q, 0.045, 0.03, { 0.04 + k * 0.09, 1.015, 0.27 - k * 0.02 }, ({ YELLOW, K.red, ICE })[k + 1], NEON) end B(g, Q, { 0.16, 0.1, 0.01 }, { 0, 0.55, 0.345 }, hex("#B9BEC6"), METAL)
		F.barStool(Q * cf(0, 0, 0.95), g, q[2])
	end
	-- climbing wall: birch panels at slightly different angles, holds in five colours
	do
		local W = cf(-21.85, 0, 12.8, 90) -- local X = -z
		local rnd = R.random(17)
		for i = 0, 3 do for r = 0, 1 do
			local tilt = ({ -4, 3, 0, -3, 5, -2, 4, 0 })[i * 2 + r + 1]
			B(g, W, { 2.02, 2.06, 0.08 }, { -3.03 + i * 2.02, 1.03 + r * 2.06, 0.09 }, ({ BIRCH, hex("#D9BA8C"), hex("#EBD3AD") })[(i + r) % 3 + 1], { material = "Wood", collide = r == 0, shadow = false, rx = tilt * 0.4 })
			if (i + r * 2) % 3 == 0 then B(g, W * cf(-3.03 + i * 2.02, 1.1 + r * 1.9, 0.13, 0, 0, 20 + i * 15), { 1.3, 1.1, 0.12 }, { 0, 0, 0 }, r == 0 and ORANGE or YELLOW, FLAT) end
		end end
		for i = 0, 53 do
			local x, y = -3.8 + (i % 9) * 0.95 + rnd(-0.25, 0.25), 0.4 + math.floor(i / 9) * 0.62 + rnd(-0.2, 0.2)
			local d = rnd(0.13, 0.26)
			F.oval(g, W, { d, d * rnd(0.6, 1), 0.17 }, { x, y, 0.19 }, ({ K.red, hex("#2FA36B"), hex("#2C7FC0"), hex("#7A4FB0"), INK })[(i * 7 + i // 9) % 5 + 1], { rz = rnd(-40, 40) })
		end
		B(g, W, { 8.3, 0.34, 1.9 }, { 0, 0.17, 1.15 }, hex("#2C5C74"), { material = "Fabric", shadow = true }) B(g, W, { 8.32, 0.06, 1.92 }, { 0, 0.2, 1.15 }, YELLOW, CLOTH)
		sign(W * cf(0, 4.0, 0.16), g, 3.4, 0.28, "Career ladder. Holds may turn.", INK, YELLOW, { depth = 0.04 }) S.spot(-18.4, 11, -21.8, 2, 11, 6, 2, { y = 3.9, ceiling = RH, angle = 80 }) S.spot(-18.4, 14.6, -21.8, 2, 14.6, 6, 2, { y = 3.9, ceiling = RH, angle = 80 })
	end
	-- swings in front of the windows
	do
		B(g, O, { 5.4, 0.2, 0.2 }, { -17, 3.95, 19.4 }, C.oak, { material = "Wood", shadow = true, collide = false }) for _, x in { -19.2, -14.8 } do B(g, O, { 0.1, 0.3, 0.24 }, { x, 4.05, 19.4 }, INK, FLAT) end
		for i, x in { -18.4, -15.6 } do
			local swing = i == 1 and 0.35 or -0.1
			local p = R.on(g, O)
			for _, s in { -1, 1 } do p.rod("Rope", { x + s * 0.3, 3.9, 19.4 }, { x + s * 0.28, 0.62 + math.abs(swing) * 0.1, 19.4 + swing }, 0.035, hex("#EDE3CC"), "Fabric") end
			B(g, cf(x, 0.6 + math.abs(swing) * 0.1, 19.4 + swing, 0, -swing * 18), { 0.72, 0.05, 0.3 }, { 0, 0, 0 }, i == 1 and ORANGE or YELLOW, { material = "Wood", collide = false, shadow = true })
		end
		B(g, O, { 5.6, 0.014, 2.6 }, { -17, 0.007, 19.4 }, hex("#7FAE6C"), { material = "Grass", collide = false, shadow = false }) sign(cf(-17, 3.62, 19.4, 180), g, 2.2, 0.22, "Swing meetings: max. 2 people", BIRCH, INK, { depth = 0.05 }) for _, s in { -1, 1 } do Cyl(g, O, 0.012, 0.2, { -17 + s, 3.8, 19.4 }, INK, FLAT) end
	end
	-- bean bags around a low table, a screen with a very slow race
	do
		Cyl(g, O, 5, 0.012, { -15.6, 0.006, 10.6 }, hex("#E9B469"), CLOTH) Cyl(g, O, 4.4, 0.016, { -15.6, 0.008, 10.6 }, hex("#F3CE93"), CLOTH) Cyl(g, O, 2.4, 0.02, { -15.6, 0.01, 10.6 }, ORANGE, CLOTH)
		for i, q in { { -17.2, 11.3, ORANGE, 70 }, { -16.4, 12.3, YELLOW, 20 }, { -14.7, 12.3, hex("#2C5C74"), -25 }, { -13.9, 11.2, DEEP, -75 } } do
			local Q = cf(q[1], 0, q[2], q[4]) F.oval(g, Q, { 1.0, 0.62, 1.05 }, { 0, 0.24, 0 }, q[3], { material = "Fabric", shadow = true }) F.oval(g, Q, { 0.9, 0.8, 0.5 }, { 0, 0.5, 0.3 }, q[3], { material = "Fabric", shadow = true, rx = -14 }) F.oval(g, Q, { 0.6, 0.12, 0.6 }, { 0, 0.5, -0.1 }, q[3]:Lerp(K.dark, 0.14), { material = "Fabric" })
			B(g, Q, { 0.8, 0.5, 0.8 }, { 0, 0.25, 0 }, K.white, { t = 1, shadow = false })
		end
		F.table(cf(-15.6, 0, 10.7), g, { w = 0.9, d = 0.9, h = 0.36, round = true }) F.mug(cf(-15.8, 0.36, 10.6), g, ORANGE) for i = 0, 6 do B(g, cf(-15.45, 0.38 + i * 0.03, 10.8, i * 17 % 7 - 3), { 0.24, 0.026, 0.08 }, { 0, 0, i % 2 * 0.02 }, BIRCH, WOOD) end
		local T = cf(-17.9, 0, 6.35) -- screen on the glass front
		for _, s in { -1, 1 } do B(g, T, { 0.06, 2.35, 0.06 }, { s * 0.7, 1.18, 0 }, INK, FLAT) B(g, T, { 0.08, 0.05, 0.7 }, { s * 0.7, 0.025, 0.1 }, INK, FLAT) end
		U.screen(T * cf(0, 1.7, 0.08), g, 2.0, 1.12, { { 0, 0, 1, 0.5, bg = hex("#7EC8E8") }, { 0, 0.42, 1, 0.6, bg = hex("#7FB35A") }, { 0.36, 0.42, 0.28, 0.6, bg = hex("#5B5F66") }, { 0.485, 0.5, 0.03, 0.1, bg = K.white }, { 0.485, 0.7, 0.03, 0.12, bg = K.white }, { 0.4, 0.66, 0.1, 0.16, bg = K.red, corner = 0.3 }, { 0.53, 0.56, 0.07, 0.11, bg = YELLOW, corner = 0.3 }, { 0.03, 0.05, 0.5, 0.12, text = "Office chair GP", color = K.white, align = "Left" }, { 0.7, 0.05, 0.27, 0.12, text = "Lap 2 / 300", color = INK } })
	end
	-- little stage of cubes with a hoop, snacks, plants
	do
		local Q = cf(-4.1, 0, 20.6, -90)
		B(g, Q, { 1.1, 0.8, 0.04 }, { 0, 2.85, 0.06 }, K.white, FLAT) B(g, Q, { 0.44, 0.34, 0.044 }, { 0, 2.75, 0.062 }, K.red, FLAT) B(g, Q, { 0.38, 0.28, 0.048 }, { 0, 2.75, 0.064 }, K.white, FLAT) B(g, Q, { 0.1, 0.05, 0.16 }, { 0, 2.55, 0.15 }, K.red, FLAT)
		for i = 0, 9 do B(g, Q * cf(0, 2.56, 0.44, i * 36), { 0.15, 0.025, 0.025 }, { 0, 0, 0.22 }, K.red, FLAT) B(g, Q * cf(0, 2.36, 0.44, i * 36), { 0.014, 0.38, 0.014 }, { 0, 0, 0.2 }, K.white, { collide = false, shadow = false, rx = 14 }) end
		F.ball(g, O, 0.25, { -5.3, 0.125, 20.9 }, ORANGE, FLAT) F.ball(g, O, 0.25, { -5.05, 0.125, 20.5 }, hex("#E07422"), FLAT)
		-- vending machine
		local V = A * cf(-3.6, 0, 0.42)
		B(g, V, { 0.95, 1.95, 0.75 }, { 0, 0.98, 0 }, DEEP, { shadow = true }) B(g, V, { 0.62, 1.2, 0.02 }, { -0.12, 1.25, 0.38 }, hex("#FFF0CF"), NEON)
		for r = 0, 3 do B(g, V, { 0.62, 0.02, 0.06 }, { -0.12, 0.72 + r * 0.28, 0.41 }, INK, FLAT) for k = 0, 4 do B(g, V, { 0.08, 0.15, 0.03 }, { -0.36 + k * 0.12, 0.81 + r * 0.28, 0.42 }, ({ K.red, YELLOW, hex("#2FA36B"), ORANGE, INK, ICE })[(r * 3 + k * 2) % 6 + 1], FLAT) end end
		B(g, V, { 0.16, 0.3, 0.02 }, { 0.34, 1.35, 0.38 }, INK, FLAT) U.led(g, V, { 0.08, 0.03, 0.02 }, { 0.34, 1.44, 0.392 }, hex("#3BE07A"), 1.1) B(g, V, { 0.6, 0.2, 0.02 }, { -0.12, 0.35, 0.38 }, INK, FLAT) sign(V * cf(-0.05, 0.55, 0.39), g, 0.7, 0.11, "Brain food, sort of", YELLOW, INK, { depth = 0.01 })
	end
	do -- ball pit
		local P, rnd = cf(-7.6, 0, 10.9), R.random(5)
		Cyl(g, P, 2.7, 0.3, { 0, 0.15, 0 }, hex("#2C5C74"), { shadow = false }) for i = 0, 11 do B(g, P * cf(0, 0, 0, i * 30), { 0.76, 0.55, 0.22 }, { 0, 0.275, 1.32 }, i % 2 == 0 and ORANGE or YELLOW, { material = "Fabric", shadow = true }) end
		for i = 0, 69 do local a, q = i * 2.4, math.sqrt(i / 70) * 1.12 F.ball(g, P, 0.24, { math.cos(a) * q, 0.36 + rnd(-0.04, 0.09), math.sin(a) * q }, ({ K.red, YELLOW, ORANGE, ICE, K.white, hex("#2FA36B") })[(i * 5 + i // 6) % 6 + 1], FLAT) end
		sign(P * cf(0, 0.28, 1.435), g, 0.7, 0.2, "Lost: 1 badge", INK, K.white, { depth = 0.02 })
	end
	F.plant(cf(-21.3, 0, 18.3), g, { kind = "palm", h = 2.5, pot = ORANGE }) F.plant(cf(-12.2, 0, 21.2), g, { kind = "monstera", h = 1.8, pot = YELLOW }) F.plant(cf(-21.2, 0, 7.2), g, { kind = "ficus", h = 2.1, pot = hex("#D9D4CA") }) F.plant(cf(-4.8, 0, 13), g, { kind = "snake", h = 1.1, pot = ORANGE })
	-- string of bulbs across the room and round lamps
	for i, q in { { -9.6, 16.4, 1.9, ORANGE }, { -15.6, 10.6, 2.2, YELLOW }, { -8.6, 9.6, 1.7, DEEP }, { -17, 17, 1.6, YELLOW } } do
		Cyl(G.Ceiling, O, q[3], 0.16, { q[1], 3.62, q[2] }, q[4], CLOTH) Cyl(G.Ceiling, O, q[3] - 0.12, 0.02, { q[1], 3.535, q[2] }, WARM, NEON) for k = 0, 1 do Cyl(G.Ceiling, O, 0.012, RH - 3.66, { q[1] - 0.4 + k * 0.8, (RH + 3.66) / 2, q[2] }, INK, FLAT) end
		local p = B(G.Ceiling, O, { 0.5, 0.02, 0.5 }, { q[1], 3.5, q[2] }, WARM, { t = 1, collide = false, shadow = false }) kit.beam(p, { range = 8, brightness = 1.6, angle = 165, color = hex("#FFF0D8") })
	end
	S.fill(-13, 2.1, 13.5, 14, 1.2, hex("#FFEBCB")) S.fill(-7.5, 2.1, 9, 10, 0.7, hex("#FFEBCB"))
end

------------------------------------------------------------------ Workout zone: the best room of the house
do
	local g = G.Gym
	local rubber, bar = hex("#1D1F23"), hex("#C4C9CF")
	-- floor: lanes, turf track, tiles under the racks
	for i = 0, 2 do B(g, O, { 16.8, 0.008, 0.06 }, { 13.5, 0.006, -1.95 + i * 1.6 }, i == 1 and K.white or ORANGE, FLAT) end
	B(g, O, { 11.6, 0.012, 1.45 }, { 16.1, 0.008, -1.15 }, hex("#5E9A4E"), { material = "Grass", collide = false, shadow = false }) for i = 0, 5 do B(g, O, { 0.05, 0.016, 1.45 }, { 11 + i * 2, 0.009, -1.15 }, K.white, FLAT) sign(cf(11.5 + i * 2, 0.012, -1.15, 0, -90), g, 0.5, 0.34, tostring(i * 2 + 2), hex("#5E9A4E"), K.white, { depth = 0.012, t = 1 }) end
	-- black hexagon ceiling lights
	local function hexagon(x, z, r, y)
		for i = 0, 5 do B(G.Ceiling, cf(x, y, z, i * 60), { r * 1.0, 0.05, 0.07 }, { 0, 0, r * 0.866 }, hex("#FFF8EC"), NEON) end
		for i = 0, 1 do Cyl(G.Ceiling, O, 0.012, RH - y, { x - r + i * 2 * r, (RH + y) / 2, z }, INK, FLAT) end
	end
	for i, q in { { 9.6, -5.2 }, { 11.4, -6.24 }, { 11.4, -4.16 }, { 13.2, -5.2 }, { 15, -4.16 }, { 15, -6.24 }, { 16.8, -5.2 }, { 18.6, -4.16 }, { 18.6, -6.24 } } do hexagon(q[1], q[2], 1.04, 3.86) end
	for _, q in { { 11.4, -5.2 }, { 17, -5.2 }, { 11, -0.6 }, { 17.5, -0.6 } } do local p = B(G.Ceiling, O, { 1.5, 0.02, 1.5 }, { q[1], 3.8, q[2] }, DAY, { t = 1, collide = false, shadow = false }) kit.beam(p, { range = 8.5, brightness = 2.1, angle = 165, color = hex("#FFF6E8") }) end
	for _, z in { 0.6 } do S.lamp(13.5, z, 12, 0, nil, nil, DAY, { h = RH, y = 3.7, w = 0.1 }) end
	S.fill(12, 2, -3, 13, 0.9) S.fill(18.5, 2, -3, 12, 0.8)
	-- east wall: mirrors with a light frame, dumbbells below
	local M = cf(21.84, 0, -2.4, -90) -- local X = +z
	B(g, M, { 10.6, 3.0, 0.02 }, { 0, 1.85, 0.0 }, INK, FLAT)
	for i = 0, 4 do local p = B(g, M, { 2.04, 2.84, 0.02 }, { -4.2 + i * 2.1, 1.85, 0.015 }, hex("#C9D6DE"), { collide = false, shadow = false, material = "Glass", name = "Mirror" }) p.Reflectance = 0.55 F.draw(p, "Back", { { 0.12, 0.05, 0.05, 0.8, bg = hex("#E3ECF1") }, { 0.21, 0.05, 0.02, 0.8, bg = hex("#E3ECF1") } }) end
	for _, y in { 0.35, 3.35 } do B(g, M, { 10.6, 0.04, 0.03 }, { 0, y, 0.02 }, WARM, NEON) end
	sign(M * cf(0, 3.68, 0.02), g, 5.4, 0.4, "You look like a finished ticket.", INK, YELLOW, { depth = 0.02 })
	do -- two tier rack
		local Q = M * cf(-2.2, 0, 0.55)
		for _, s in { -1, 0, 1 } do B(g, Q, { 0.07, 0.95, 0.5 }, { s * 1.75, 0.47, 0 }, INK, { shadow = true, collide = false }) end B(g, Q, { 3.6, 0.95, 0.5 }, { 0, 0.47, 0 }, K.white, { t = 1, shadow = false })
		for r = 0, 1 do B(g, Q, { 3.6, 0.05, 0.36 }, { 0, 0.4 + r * 0.46, 0.06 - r * 0.12 }, ORANGE, { collide = false, shadow = false, rx = 14 })
			for i = 0, 6 do
				local d = 0.13 + i * 0.011 + (1 - r) * 0.05
				local P = Q * cf(-1.5 + i * 0.5, 0.42 + r * 0.46 + d / 2, 0.06 - r * 0.12) for _, s in { -1, 1 } do Cyl(g, P * cf(0, 0, s * 0.11, 0, 90), d, 0.11, { 0, 0, 0 }, rubber, FLAT) end Cyl(g, P * cf(0, 0, 0, 0, 90), 0.035, 0.14, { 0, 0, 0 }, bar, METAL)
			end
		end
	end
	-- kettlebells: six black ones and THE red one
	do
		local function kettle(at, d, col)
			F.ball(g, at, d, { 0, d * 0.47, 0 }, col, FLAT) Cyl(g, at, d * 0.6, 0.02, { 0, 0.01, 0 }, col:Lerp(K.dark, 0.3), FLAT)
			for _, s in { -1, 1 } do B(g, at, { d * 0.16, d * 0.5, d * 0.16 }, { s * d * 0.32, d * 1.05, 0 }, col, { collide = false, shadow = false, rz = s * -10 }) end B(g, at, { d * 0.72, d * 0.16, d * 0.16 }, { 0, d * 1.3, 0 }, col, FLAT)
		end
		for i = 0, 4 do kettle(M * cf(0.35 + i * 0.36, 0, 0.5, i * 20), 0.2 + i * 0.014, hex("#2A2D32")) end
		local Q = M * cf(3.3, 0, 0.75)
		Cyl(g, Q, 0.9, 0.3, { 0, 0.15, 0 }, INK, { shadow = true }) Cyl(g, Q, 0.92, 0.04, { 0, 0.27, 0 }, WARM, NEON) kettle(Q * cf(0, 0.3, 0, 20), 0.46, K.red) F.oval(g, Q * cf(0, 0.3, 0, 20), { 0.22, 0.2, 0.02 }, { 0, 0.23, 0.225 }, K.white)
		sign(Q * cf(0, 0.15, 0.46), g, 0.6, 0.14, "24 kg of brand", K.red, K.white, { depth = 0.02 }) S.spot(19.4, 0.3, 21.0, 0.6, 0.9, 5, 3, { y = 3.9, ceiling = RH, angle = 32, big = 1.3 })
	end
	-- rowing machines look out of the window
	local function rower(at, col)
		B(g, at, { 0.09, 0.07, 1.6 }, { 0, 0.34, 0.35 }, bar, METAL) B(g, at, { 0.1, 0.3, 0.06 }, { 0, 0.17, 1.1 }, INK, FLAT) B(g, at, { 0.5, 0.05, 0.08 }, { 0, 0.03, 1.1 }, INK, FLAT) B(g, at, { 0.12, 0.36, 0.5 }, { 0, 0.2, -0.75 }, INK, FLAT) B(g, at, { 0.6, 0.05, 0.08 }, { 0, 0.03, -0.95 }, INK, FLAT)
		B(g, at, { 0.3, 0.07, 0.26 }, { 0, 0.42, 0.62 }, col, FLAT) Cyl(g, at * cf(0, 0.52, -0.82, 0, 0, 90), 0.62, 0.2, { 0, 0, 0 }, INK, { collide = false, shadow = true }) Cyl(g, at * cf(0, 0.52, -0.82, 0, 0, 90), 0.5, 0.21, { 0, 0, 0 }, hex("#4A5058"), METAL) Cyl(g, at * cf(0, 0.52, -0.82, 0, 0, 90), 0.16, 0.22, { 0, 0, 0 }, col, FLAT)
		for _, s in { -1, 1 } do B(g, at, { 0.13, 0.32, 0.04 }, { s * 0.15, 0.32, -0.38 }, col, { collide = false, shadow = false, rx = -38 }) end
		B(g, at, { 0.5, 0.035, 0.035 }, { 0, 0.62, -0.42 }, BIRCH, WOOD) B(g, at, { 0.02, 0.02, 0.2 }, { 0, 0.62, -0.5 }, bar, METAL) B(g, at, { 0.04, 0.6, 0.04 }, { 0, 0.98, -0.72 }, INK, { collide = false, shadow = false, rx = 14 })
		local s = B(g, at, { 0.26, 0.2, 0.03 }, { 0, 1.26, -0.62 }, INK, { collide = false, shadow = false, rx = -8 }) F.draw(s, "Back", { { 0.05, 0.05, 0.9, 0.9, bg = hex("#CFE3C4") }, { 0.1, 0.1, 0.8, 0.4, text = "2:04", color = INK }, { 0.1, 0.55, 0.8, 0.3, text = "to the Traunsee: 71 km", color = INK } }, true)
		B(g, at, { 0.5, 0.6, 2.1 }, { 0, 0.3, 0.05 }, K.white, { t = 1, shadow = false })
	end
	for i = 0, 2 do rower(cf(9.0 + i * 1.35, 0, -6.1), ({ ORANGE, K.red, YELLOW })[i + 1]) end
	-- treadmills beside them
	for i = 0, 1 do
		local Q = cf(13.25 + i * 1.2, 0, -6.3)
		B(g, Q, { 0.85, 0.18, 1.9 }, { 0, 0.09, 0.1 }, INK, { shadow = true }) B(g, Q, { 0.55, 0.012, 1.7 }, { 0, 0.186, 0.15 }, hex("#33373D"), FLAT) for _, s in { -1, 1 } do B(g, Q, { 0.05, 1.15, 0.08 }, { s * 0.38, 0.72, -0.72 }, bar, METAL) B(g, Q, { 0.05, 0.05, 0.75 }, { s * 0.38, 1.0, -0.4 }, INK, FLAT) B(g, Q, { 0.04, 0.03, 1.75 }, { s * 0.36, 0.2, 0.12 }, i == 0 and ORANGE or YELLOW, NEON) end
		local s = B(g, Q, { 0.86, 0.42, 0.06 }, { 0, 1.4, -0.72 }, INK, { collide = false, shadow = false, rx = -16 }) F.draw(s, "Back", { { 0.03, 0.06, 0.94, 0.88, bg = hex("#101820") }, { 0.06, 0.12, 0.4, 0.4, text = i == 0 and "8.4" or "0.3", color = ORANGE }, { 0.06, 0.55, 0.4, 0.25, text = i == 0 and "km/h" or "km/h (phone call)", color = K.white, bold = false }, { 0.55, 0.14, 0.38, 0.7, bg = hex("#7FB35A") }, { 0.55, 0.14, 0.38, 0.34, bg = hex("#8CCBE8") }, { 0.66, 0.24, 0.2, 0.3, bg = hex("#5F8A4C"), corner = 0.5 } }, true)
	end
	-- power racks with barbells and coloured plates
	for i = 0, 1 do
		local Q = cf(16.9 + i * 2.75, 0, -6.6)
		B(g, Q, { 2.5, 0.05, 2.2 }, { 0, 0.025, 0.35 }, hex("#24272C"), { collide = false, shadow = false }) B(g, Q, { 2.52, 0.03, 2.22 }, { 0, 0.02, 0.35 }, ORANGE, FLAT) B(g, Q, { 1.1, 0.012, 2.0 }, { 0, 0.055, 0.35 }, BIRCH, WOOD)
		for _, s in { -1, 1 } do for _, z in { -0.55, 0.6 } do B(g, Q, { 0.08, 2.5, 0.08 }, { s * 0.62, 1.25, z }, i == 0 and K.red or INK, { shadow = true }) end B(g, Q, { 0.08, 0.08, 1.2 }, { s * 0.62, 2.46, 0.02 }, INK, FLAT) B(g, Q, { 0.08, 0.08, 1.2 }, { s * 0.62, 0.5, 0.02 }, INK, FLAT) B(g, Q, { 0.05, 0.1, 0.16 }, { s * 0.62, 1.32, 0.7 }, bar, METAL)
			for k = 0, 5 do B(g, Q, { 0.082, 0.02, 0.02 }, { s * 0.62, 0.8 + k * 0.26, 0.6 }, k % 2 == 0 and K.white or YELLOW, FLAT) end end
		for _, z in { -0.55, 0.6 } do Cyl(g, Q * cf(0, 2.46, z, 0, 0, 90), 0.045, 1.24, { 0, 0, 0 }, bar, METAL) end
		local P = Q * cf(0, 1.42, 0.72, 0, 0, 90)
		Cyl(g, P, 0.035, 2.2, { 0, 0, 0 }, bar, METAL)
		for _, s in { -1, 1 } do for k, q in { { 0.45, K.red }, { 0.45, YELLOW }, { 0.36, hex("#2FA36B") } } do if k < 3 or i == 0 then Cyl(g, P, q[1], 0.06, { 0, s * (0.72 + k * 0.066), 0 }, q[2], { collide = false, shadow = k == 1 }) Cyl(g, P, q[1] * 0.4, 0.064, { 0, s * (0.72 + k * 0.066), 0 }, bar, METAL) end end end
		if i == 1 then local N = Q * cf(0, 0, 0.55) B(g, N, { 0.3, 0.1, 1.25 }, { 0, 0.45, 0.35 }, K.red:Lerp(K.dark, 0.1), { shadow = true, collide = false }) for _, z in { -0.1, 0.8 } do B(g, N, { 0.4, 0.4, 0.06 }, { 0, 0.2, z }, INK, FLAT) end end
	end
	B(g, O, { 6.4, 1.05, 0.02 }, { 18.3, 3.6, -7.84 }, INK, FLAT) sign(cf(18.3, 3.62, -7.82), g, 6.2, 0.62, "Nobody pays. Everybody sweats.", INK, K.white, { depth = 0.02 }) B(g, O, { 6.2, 0.05, 0.03 }, { 18.3, 3.2, -7.83 }, K.red, NEON)
	-- cable tower and boxing bag
	do
		local Q = cf(20.9, 0, 2.55, 180)
		for _, s in { -1, 1 } do B(g, Q, { 0.42, 2.3, 0.42 }, { s * 0.62, 1.15, 0 }, INK, { shadow = true }) for k = 0, 11 do B(g, Q, { 0.3, 0.05, 0.02 }, { s * 0.62, 0.35 + k * 0.075, 0.215 }, k == 5 and YELLOW or C.steel, METAL) end Cyl(g, Q, 0.014, 1.3, { s * 0.62, 1.7, 0.24 }, bar, METAL) B(g, Q, { 0.2, 0.03, 0.03 }, { s * 0.62, 1.05, 0.25 }, ORANGE, FLAT) end B(g, Q, { 1.66, 0.12, 0.3 }, { 0, 2.35, 0 }, K.red, { collide = false, shadow = false })
		local X = cf(17.6, 0, 1.7)
		Cyl(g, X, 0.4, 1.25, { 0, 1.35, 0 }, K.red, { shadow = true }) for _, y in { 0.95, 1.75 } do Cyl(g, X, 0.41, 0.05, { 0, y, 0 }, INK, FLAT) end Cyl(g, X, 0.04, 2.25, { 0, 3.08, 0 }, C.steel, METAL) sign(X * cf(0, 1.35, 0.2), g, 0.22, 0.4, "Printer 3", K.white, INK, { depth = 0.02 })
	end
	-- mats, balls, boxes
	for i, col in { ORANGE, hex("#2C5C74"), YELLOW } do B(g, cf(8.1 + i * 1.05, 0, 1.4, 0), { 0.75, 0.025, 1.9 }, { 0, 0.016, 0 }, col, CLOTH) end
	F.ball(g, O, 0.7, { 12.6, 0.35, 2.3 }, hex("#8FA6BF"), { collide = false, shadow = true }) F.ball(g, O, 0.55, { 6.2, 0.275, 2.7 }, ORANGE, { collide = false, shadow = true })
	for i, q in { { 0.76, K.white }, { 0.6, BIRCH }, { 0.45, BIRCH } } do B(g, cf(16 - (i - 1) * 0.95, 0, 2.75, i * 5), { 0.6, q[1], 0.6 }, { 0, q[1] / 2, 0 }, BIRCH, { material = "Wood", shadow = true }) sign(cf(16 - (i - 1) * 0.95, 0, 2.75, i * 5) * cf(0, q[1] / 2, -0.305, 180), g, 0.4, 0.2, tostring(math.floor(q[1] * 100)), BIRCH, INK, { depth = 0.012 }) end
	-- wardrobe corner behind slats
	do
		local L = cf(5.1, 0, -5.4, 90) -- local X = -z
		for i = 0, 5 do
			local x, col = -1.75 + i * 0.7, ({ ORANGE, YELLOW, hex("#E9E3D8") })[i % 3 + 1]
			B(g, L, { 0.68, 2.0, 0.5 }, { x, 1.05, 0.27 }, col:Lerp(K.dark, 0.35), { shadow = true })
			for r = 0, 1 do B(g, L, { 0.64, 0.95, 0.02 }, { x, 0.57 + r * 0.98, 0.53 }, r == 0 and col or col:Lerp(K.white, 0.25), FLAT) for k = 0, 2 do B(g, L, { 0.3, 0.014, 0.01 }, { x, 0.9 + r * 0.98 - k * 0.04, 0.543 }, INK, FLAT) end B(g, L, { 0.03, 0.12, 0.03 }, { x + 0.24, 0.55 + r * 0.98, 0.55 }, INK, FLAT) sign(L * cf(x - 0.18, 0.75 + r * 0.98, 0.545), g, 0.16, 0.1, tostring(i * 2 + r + 1), INK, K.white, { depth = 0.01 }) end
		end
		B(g, L, { 4.26, 0.05, 0.1 }, { 0, 0.03, 0.4 }, INK, FLAT) B(g, L, { 3.4, 0.07, 0.4 }, { 0, 0.45, 1.45 }, BIRCH, { material = "Wood", shadow = true }) for _, s in { -1, 1 } do B(g, L, { 0.06, 0.42, 0.36 }, { s * 1.4, 0.21, 1.45 }, INK, FLAT) end
		B(g, L, { 0.5, 0.09, 0.32 }, { -0.9, 0.53, 1.45 }, K.white, CLOTH) B(g, L, { 0.46, 0.05, 0.3 }, { -0.9, 0.6, 1.45 }, ORANGE, CLOTH) F.bottle(L * cf(0.6, 0.485, 1.4), g, K.red) for _, s in { 0, 1 } do B(g, L, { 0.11, 0.09, 0.28 }, { 0.2 + s * 0.15, 0.05, 1.42 }, K.red, FLAT) end
		sign(L * cf(0, 2.32, 0.04), g, 3, 0.32, "Wardrobe. Locker 7 sings.", INK, K.white, { depth = 0.12 })
		F.jacket(L * cf(2.35, 1.75, 0.02), g, hex("#363D47")) S.spot(7.6, -5.4, 5.6, 1.2, -5.4, 5, 1.6, { y = 3.9, ceiling = RH, angle = 90 })
	end
	-- THE poster, right where everybody comes in
	do
		local W = cf(5.09, 0, 0.6, 90)
		B(g, W, { 5.4, RH, 0.02 }, { 0, RH / 2, 0 }, ORANGE, FLAT)
		F.poster(W * cf(0, 2.05, 0.03), g, { w = 1.9, h = 2.5, title = "The one benefit that is true", bg = K.red, art = { { 0.14, 0.56, 0.06, 0.13, bg = K.white, corner = 0.3 }, { 0.21, 0.53, 0.07, 0.19, bg = K.white, corner = 0.3 }, { 0.28, 0.605, 0.44, 0.035, bg = K.white }, { 0.72, 0.53, 0.07, 0.19, bg = K.white, corner = 0.3 }, { 0.8, 0.56, 0.06, 0.13, bg = K.white, corner = 0.3 } }, sub = "Free gym. Really. Go in." })
		for _, s in { -1, 1 } do B(g, W, { 0.05, 2.6, 0.04 }, { s * 1.02, 2.05, 0.03 }, WARM, NEON) end S.spot(8, 0.6, 5.2, 2.1, 0.6, 5, 2.6, { y = 3.9, ceiling = RH, angle = 50, big = 1.3 })
		-- water and fruit
		local Q = W * cf(-1.95, 0, 0.3) B(g, Q, { 0.36, 1.0, 0.36 }, { 0, 0.5, 0 }, K.white, { shadow = true }) Cyl(g, Q, 0.28, 0.4, { 0, 1.2, 0 }, ICE, { material = "Glass", t = 0.35, collide = false, shadow = false }) for i, c in { ICE, K.red } do B(g, Q, { 0.05, 0.04, 0.05 }, { -0.14 + i * 0.09, 0.85, 0.19 }, c, FLAT) end
		F.plant(W * cf(2.0, 0, 0.45), g, { kind = "snake", h = 1.3, pot = YELLOW })
	end
end

------------------------------------------------------------------ IT Core: ticket counter, workshop, shelves
do
	local g = G.Core
	local W = cf(-3.91, 0, 14, 90) -- west wall, local X = -z (world z = 14 - x)
	B(g, W, { 15.8, 1.1, 0.02 }, { 0, 0.55, 0 }, ORANGE, FLAT)
	-- counter with the bell; the lead stands behind it
	do
		local Q = cf(-2.35, 0, 11.1, 90)
		B(g, Q, { 3.4, 0.98, 0.5 }, { 0, 0.49, 0 }, hex("#3A3632"), { shadow = true }) for i = 0, 16 do B(g, Q, { 0.13, 0.86, 0.05 }, { -1.6 + i * 0.2, 0.5, 0.27 }, i % 4 == 0 and ORANGE or BIRCH, WOOD) end B(g, Q, { 3.6, 0.06, 0.72 }, { 0, 1.01, 0.04 }, BIRCH, { material = "Wood", shadow = true }) B(g, Q, { 3.4, 0.03, 0.03 }, { 0, 0.05, 0.28 }, WARM, NEON)
		bell(g, Q * cf(0.35, 1.04, 0.2)) sign(Q * cf(0.72, 1.12, 0.2, 0, -12), g, 0.4, 0.17, "Ring once. We heard it.", YELLOW, INK, { depth = 0.015 })
		F.laptop(Q * cf(-0.35, 1.04, -0.05, 180), g) pile(g, Q * cf(-1.15, 1.04, 0.05), 14, 3) pile(g, Q * cf(-1.55, 1.04, -0.05, 20), 6, 8) F.mug(Q * cf(1.15, 1.04, -0.1), g, ORANGE)
		-- ticket machine
		local T = cf(-2.2, 0, 8.75, 60) Cyl(g, T, 0.06, 1.1, { 0, 0.55, 0 }, INK, METAL) Cyl(g, T, 0.4, 0.03, { 0, 0.015, 0 }, INK, FLAT) B(g, T, { 0.26, 0.32, 0.2 }, { 0, 1.2, 0 }, K.red, { collide = false, shadow = true }) B(g, T, { 0.09, 0.12, 0.004 }, { 0, 1.05, 0.13 }, K.white, FLAT) sign(T * cf(0, 1.25, 0.105), g, 0.2, 0.12, "Pull 812", K.white, INK, { depth = 0.01 })
	end
	local n = B(g, W, { 1.5, 0.62, 0.05 }, { 2.9, 3.2, 0.04 }, BLACK, FLAT)
	F.draw(n, "Back", { { 0, 0, 1, 1, bg = BLACK }, { 0.05, 0.1, 0.5, 0.3, text = "Now serving", color = K.white, align = "Left" }, { 0.05, 0.45, 0.5, 0.45, text = "0004", color = ORANGE, align = "Left" }, { 0.62, 0.12, 0.33, 0.24, text = "You have", color = K.grey }, { 0.62, 0.45, 0.33, 0.45, text = "0812", color = YELLOW } }, true)
	sign(W * cf(-0.4, 3.24, 0.04), g, 3.9, 0.6, "IT Core. Hallo?", ORANGE, K.white, { depth = 0.05, glow = true })
	labelShelf(g, W * cf(2.9, 0, 0.02), 2.9, 2.6, { { "Old chargers", "Older chargers", "Chargers ??", "Do not open" }, { "Mice", "Mice, shy", "Keys: E", "Keyboards" }, { "HDMI", "HDMI (long)", "VGA: hug it", "USB 1 to 9" }, { "Adapters", "Adapter for adapters", "Webcams", "Tape" } }, { BIRCH, C.card, ORANGE, hex("#DAD5CB"), YELLOW })
	labelShelf(g, W * cf(-1.0, 0, 0.02), 2.0, 2.6, { { "Bags", "Bags, nice" }, { "Docking", "Undocking" }, { "Headsets", "Left ears" }, { "Screws", "1 screw" } }, { hex("#DAD5CB"), ORANGE, C.card, YELLOW })
	labelShelf(g, W * cf(-6.7, 0, 0.02), 2.2, 2.6, { { "Printer 3", "RIP" }, { "Toner", "Toner, wild" }, { "Cables A-K", "Cables L-Z" }, { "Labels", "Labels for labels" } }, { YELLOW, C.card, BIRCH, ORANGE })
	F.whiteboard(cf(9.55, 1.75, 6.09), g, 1.1, 1.0, { { 0.07, 0.06, 0.86, 0.17, text = "Days without", align = "Left" }, { 0.07, 0.24, 0.86, 0.17, text = "a lost charger", align = "Left" }, { 0.3, 0.46, 0.4, 0.46, text = "0", color = K.red } })
	-- open workbenches: laptops in all states on blue mats
	for i, z in { 16.6, 19.8 } do
		local Q = cf(5.6, 0, z + 0.0, 0)
		B(g, Q, { 5.4, 0.06, 1.3 }, { 0, 0.9, 0 }, BIRCH, { material = "Wood", shadow = true }) B(g, Q, { 5.2, 0.12, 0.05 }, { 0, 0.81, 0.55 }, INK, FLAT) B(g, Q, { 5.2, 0.04, 1.1 }, { 0, 0.25, 0 }, C.steel, METAL)
		for _, x in { -2.6, 0, 2.6 } do for _, s in { -1, 1 } do B(g, Q, { 0.08, 0.88, 0.08 }, { x, 0.44, s * 0.56 }, INK, FLAT) end end B(g, Q, { 5.4, 0.85, 1.1 }, { 0, 0.45, 0 }, K.white, { t = 1, shadow = false })
		-- frame over the bench with sockets and tools
		for _, s in { -1, 1 } do B(g, Q, { 0.05, 1.1, 0.05 }, { s * 2.6, 1.45, 0 }, INK, METAL) end B(g, Q, { 5.3, 0.1, 0.12 }, { 0, 1.98, 0 }, ORANGE, METAL) for k = 0, 8 do B(g, Q, { 0.07, 0.07, 0.03 }, { -2.2 + k * 0.55, 1.98, 0.065 }, K.white, FLAT) end
		for k = 0, 3 do for _, s in { -1, 1 } do
			local x = -1.95 + k * 1.3
			B(g, Q, { 1.1, 0.012, 0.52 }, { x, 0.936, s * 0.34 }, hex("#2E77A8"), FLAT)
			local M = Q * cf(x - 0.12, 0.945, s * 0.34, (s == 1 and 0 or 180) + (k * 23 % 17) - 8)
			if (k + i + s) % 3 == 0 then -- open, inside out
				B(g, M, { 0.4, 0.02, 0.28 }, { 0, 0.01, 0 }, LIDS[k % 5 + 1], FLAT) B(g, M, { 0.36, 0.006, 0.13 }, { 0, 0.022, -0.06 }, hex("#1F6B45"), FLAT) B(g, M, { 0.2, 0.012, 0.08 }, { -0.05, 0.026, 0.08 }, INK, FLAT) Cyl(g, M, 0.07, 0.012, { 0.12, 0.028, -0.06 }, C.steel, METAL) B(g, M, { 0.06, 0.008, 0.06 }, { -0.08, 0.028, -0.06 }, YELLOW, METAL)
			elseif (k + s) % 4 ~= 0 then F.laptop(M, g) else pile(g, M, 5 + k, k + i) end
			B(g, Q, { 0.22, 0.05, 0.14 }, { x + 0.38, 0.965, s * 0.42 }, ({ YELLOW, ORANGE, K.red })[(k + i) % 3 + 1], FLAT) Cyl(g, Q * cf(x + 0.36, 0.96, s * 0.22, k * 40, 0, 90), 0.02, 0.2, { 0, 0, 0 }, k % 2 == 0 and K.red or INK, FLAT)
		end end
		-- screwdrivers and cables hang from the frame
		for k = 0, 9 do local x = -2.35 + k * 0.52 Cyl(g, Q, 0.03, 0.11, { x, 1.86, 0 }, ({ K.red, YELLOW, ORANGE, INK })[k % 4 + 1], FLAT) Cyl(g, Q, 0.012, 0.13, { x, 1.75, 0 }, C.steel, METAL) end
		for _, q in { { -2.2, 1.35 }, { 0.2, 1.35 }, { 2.2, 1.35 } } do F.barStool(Q * cf(q[1], 0, q[2] * (i == 1 and -0.85 or 0.85)), g, i == 1 and ORANGE or YELLOW) end
	end
	-- the pile. It is a system.
	do
		local Q = cf(1.2, 0, 13.4, 15) B(g, Q, { 1.2, 0.14, 0.8 }, { 0, 0.07, 0 }, C.oak, { material = "Wood", shadow = true }) for i, q in { { -0.38, 0.1, 40 }, { 0.02, -0.06, 54 }, { 0.41, 0.08, 31 }, { -0.2, 0.3, 12 }, { 0.22, 0.3, 17 } } do pile(g, Q * cf(q[1], 0.14, q[2], i * 9), math.floor(q[3] * 0.72), i * 5) end B(g, Q, { 1.2, 1.1, 0.8 }, { 0, 0.55, 0 }, K.white, { t = 1, shadow = false })
		sign(Q * cf(0, 0.42, 0.47, 0, -8), g, 0.72, 0.3, "This is a system. Do not touch.", K.white, K.red, { depth = 0.015 })
	end
	-- charging lockers with blinking lights, big printer, recycling corner at the windows
	do
		local Q = cf(9.55, 0, 12.7, 180) -- back to the server room corner
		B(g, Q, { 1.3, 1.9, 0.55 }, { 0, 0.95, 0 }, INK, { shadow = true }) for r = 0, 4 do for k = 0, 2 do B(g, Q, { 0.38, 0.3, 0.02 }, { -0.41 + k * 0.41, 0.3 + r * 0.34, 0.28 }, hex("#3B4048"), FLAT) B(g, Q, { 0.28, 0.02, 0.02 }, { -0.41 + k * 0.41, 0.22 + r * 0.34, 0.295 }, LIDS[(r + k) % 5 + 1], METAL) U.led(g, Q, { 0.03, 0.02, 0.01 }, { -0.28 + k * 0.41, 0.4 + r * 0.34, 0.294 }, (r * 3 + k) % 4 == 0 and ORANGE or hex("#3BE07A"), 0.5 + (r + k) % 4 * 0.4) end end
		sign(Q * cf(0, 2.02, 0.2), g, 1.3, 0.2, "Charging. Do not wake up.", ORANGE, K.white, { depth = 0.1 })
		local P = cf(-1.4, 0, 20.9, 160) B(g, P, { 1.0, 0.75, 0.7 }, { 0, 0.375, 0 }, hex("#D9DCE0"), { shadow = true }) B(g, P, { 1.0, 0.3, 0.7 }, { 0, 0.92, 0 }, hex("#3B4048"), { shadow = true }) B(g, P, { 0.6, 0.02, 0.3 }, { 0, 0.8, 0.45 }, K.white, FLAT) B(g, P, { 0.3, 0.04, 0.2 }, { 0.3, 1.1, 0.2 }, INK, { collide = false, shadow = false, rx = 25 }) for k = 0, 2 do B(g, P, { 0.9, 0.02, 0.02 }, { 0, 0.2 + k * 0.2, 0.355 }, K.grey, FLAT) end
		local slip = sign(P * cf(-0.2, 1.0, 0.36), g, 0.44, 0.22, "I print when I feel ready.", YELLOW, INK, { depth = 0.012 })
	end
	F.officeDesk(cf(9.6, 0, 8.9, -90), g, { w = 1.7, monitors = 2, style = 2, accent = ORANGE, mug = YELLOW, chair = hex("#5F5A55"), drawers = false })
	U.toolTrolley(cf(9.6, 0, 16.4, 100), g) F.plant(cf(-3.3, 0, 21.3), g, { kind = "monstera", h = 1.8, pot = YELLOW }) F.plant(cf(9.6, 0, 21.3), g, { kind = "ficus", h = 2.1, pot = ORANGE }) F.extinguisher(cf(-3.55, 0, 6.09), g) for i = 0, 2 do F.chair(cf(0.6 + i * 0.75, 0, 20.9, 180 + i * 6 - 6), g, { color = i == 1 and YELLOW or ORANGE }) end sign(cf(1.3, 0.62, 21.8, 180), g, 1.5, 0.2, "Waiting area. Row 1 of 808.", INK, K.white, { depth = 0.03 }) B(g, O, { 0.05, 0.6, 0.05 }, { 1.3, 0.3, 21.8 }, INK, FLAT)
	for i, q in { { 12.2, 20.9, 0.7 }, { 13.05, 21.1, 0.6 }, { 12.5, 20.8, 0.5, 0.62 }, { 13.9, 20.9, 0.75 } } do F.carton(cf(q[1], q[4] or 0, q[2], i * 13 - 20), g, { q[3], q[3] * 0.85, q[3] * 0.8 }, { text = ({ "New starters", "Mon 8:00", "Hope", "Batteries" })[i], color = i == 3 and ORANGE or nil }) end
	guide(g, { { -2, 6.2 }, { -2, 7.6 }, { -0.4, 9.2 }, { -0.4, 14.6 }, { 1.9, 14.6 }, { 14.5, 14.6 } }, ORANGE)
end

------------------------------------------------------------------ exam: the shop counter on a Monday at eight
do
	local g = kit.group("MondayShop", G.Core)
	local Q = cf(-3.9, 0, 17.6, 90)
	B(g, Q, { 3.4, 3.0, 0.03 }, { 0, 1.5, 0.02 }, hex("#2F2B28"), FLAT) B(g, Q, { 2.6, 1.35, 0.02 }, { 0, 1.75, 0.04 }, hex("#FFE0AE"), NEON)
	for _, s in { -1, 1 } do B(g, Q, { 0.3, 2.6, 0.75 }, { s * 1.5, 1.3, 0.38 }, ORANGE, { shadow = true }) B(g, Q, { 0.05, 1.5, 0.08 }, { s * 1.33, 1.75, 0.6 }, C.steel, METAL) end
	B(g, Q, { 2.7, 1.0, 0.6 }, { 0, 0.5, 0.4 }, hex("#3A3632"), { shadow = true }) for i = 0, 5 do B(g, Q, { 0.4, 0.8, 0.03 }, { -1.1 + i * 0.44, 0.5, 0.71 }, i % 2 == 0 and YELLOW or CREAM, FLAT) end B(g, Q, { 3.0, 0.07, 0.95 }, { 0, 1.03, 0.52 }, BIRCH, { material = "Wood", shadow = true })
	B(g, Q, { 3.3, 0.34, 0.8 }, { 0, 2.72, 0.4 }, INK, { shadow = true, collide = false }) for i = 0, 6 do B(g, Q, { 2.62, 0.085, 0.05 }, { 0, 2.5 - i * 0.093, 0.6 }, i % 2 == 0 and hex("#C9CED4") or hex("#AEB4BB"), METAL) end B(g, Q, { 2.62, 0.05, 0.09 }, { 0, 1.85, 0.6 }, K.red, FLAT)
	for i = 0, 7 do B(g, Q, { 0.41, 0.03, 0.66 }, { -1.45 + i * 0.415, 2.72, 1.05 }, i % 2 == 0 and ORANGE or CREAM, { rx = 24, collide = false, shadow = true }) end
	sign(Q * cf(0, 2.72, 0.81), g, 1.9, 0.26, "Opens Monday, 8:00", INK, YELLOW, { depth = 0.02, glow = true }) clock(g, Q * cf(0, 3.48, 0.02), 0.95, 8, 0)
	bell(g, Q * cf(0.55, 1.065, 0.72)) sign(Q * cf(-0.55, 1.17, 0.62, 0, -12), g, 0.66, 0.2, "12 new people. 1 bell.", K.white, K.red, { depth = 0.015 }) pile(g, Q * cf(-1.05, 1.065, 0.4), 9, 2) pile(g, Q * cf(1.05, 1.065, 0.35), 12, 6)
	B(g, Q, { 3.0, 0.012, 1.0 }, { 0, 0.007, 1.75 }, INK, CLOTH) B(g, Q, { 2.8, 0.014, 0.8 }, { 0, 0.008, 1.75 }, DEEP, CLOTH) for i = 0, 4 do B(g, Q, { 0.24, 0.016, 0.1 }, { -1 + i * 0.5, 0.009, 1.75 }, YELLOW, FLAT) end
	S.spot(-1.2, 17.6, -3.4, 1.4, 17.6, 6, 2.4, { y = 3.8, ceiling = RH, angle = 60, big = 1.3 })
end

------------------------------------------------------------------ station Cable Rescue: under a giant desk
do
	local g = kit.group("CableRescueSet", G.Core)
	local Q = cf(4, 0, 6.08)
	local felt, dust = hex("#77675C"), hex("#A39A90")
	B(g, Q, { 9.2, RH - 0.1, 0.02 }, { 0, 2.05, 0.01 }, felt, FLAT) B(g, Q, { 9.2, 0.55, 0.05 }, { 0, 0.28, 0.02 }, hex("#E7E0D3"), FLAT) B(g, Q, { 9.2, 0.05, 0.07 }, { 0, 0.56, 0.02 }, hex("#CFC6B6"), FLAT) B(g, Q, { 9.2, 0.012, 3.3 }, { 0, 0.007, 1.7 }, hex("#7E6B5C"), CLOTH) B(g, Q, { 9.0, 0.014, 3.1 }, { 0, 0.008, 1.7 }, hex("#8E7A69"), CLOTH)
	-- the desk, eight times too big
	B(g, Q, { 9.3, 0.24, 3.1 }, { 0, 3.98, 1.55 }, BIRCH, { material = "Wood", collide = false, shadow = true }) B(g, Q, { 9.34, 0.05, 3.14 }, { 0, 3.88, 1.55 }, hex("#B98F5E"), WOOD)
	for _, s in { -1, 1 } do B(g, Q, { 0.36, 3.86, 0.36 }, { s * 4.42, 1.93, 0.28 }, hex("#D5D9DD"), { material = "Metal", shadow = true }) Cyl(g, Q, 0.5, 0.1, { s * 4.42, 0.05, 0.28 }, INK, FLAT) end
	-- giant wall sockets left and right, behind the legs
	for _, s in { -1, 1 } do local P = Q * cf(s * 3.86, 2.55, 0.04) B(g, P, { 0.62, 0.62, 0.05 }, { 0, 0, 0 }, K.white, FLAT) Cyl(g, P * cf(0, 0, 0.03, 0, 90), 0.46, 0.02, { 0, 0, 0 }, hex("#D9DCDF"), FLAT) for _, x in { -0.09, 0.09 } do Cyl(g, P * cf(x, 0, 0.045, 0, 90), 0.06, 0.012, { 0, 0, 0 }, BLACK, FLAT) end end
	-- a power strip as big as a sofa on the left, plugs, one cable that gave up
	do
		local P = cf(-0.02, 0, 7.6, 74)
		B(g, P, { 1.9, 0.3, 0.46 }, { 0, 0.15, 0 }, K.white, { shadow = true }) for k = 0, 2 do Cyl(g, P, 0.34, 0.02, { -0.55 + k * 0.42, 0.305, 0 }, hex("#D5D9DD"), FLAT) for _, x in { -0.07, 0.07 } do Cyl(g, P, 0.05, 0.024, { -0.55 + k * 0.42, 0.307, x }, BLACK, FLAT) end end B(g, P, { 0.2, 0.06, 0.28 }, { 0.72, 0.32, 0 }, K.red, NEON)
		Cyl(g, P, 0.3, 0.3, { -0.13, 0.45, 0 }, INK, FLAT) R.on(g, P).tube("GiantCable", { { -0.13, 0.6, 0 }, { -0.13, 1.0, 0.02 }, { 0.3, 1.35, 0.05 }, { 0.8, 0.9, 0.12 }, { 1.25, 0.12, 0.3 } }, 0.12, ORANGE, "SmoothPlastic", 4)
	end
	-- the torch on the right: it is on
	do
		local P = cf(8.95, 0.3, 8.3, 128)
		Cyl(g, P * cf(0, 0, 0, 0, 0, 90), 0.36, 1.25, { 0, 0, 0 }, YELLOW, { shadow = true }) Cyl(g, P * cf(0.8, 0, 0, 0, 0, 90), 0.56, 0.36, { 0, 0, 0 }, INK, { collide = false, shadow = true }) Cyl(g, P * cf(0.985, 0, 0, 0, 0, 90), 0.48, 0.03, { 0, 0, 0 }, hex("#FFF3C9"), NEON) for k = 0, 3 do Cyl(g, P * cf(-0.45 + k * 0.1, 0, 0, 0, 0, 90), 0.38, 0.04, { 0, 0, 0 }, INK, FLAT) end B(g, P, { 0.22, 0.06, 0.12 }, { 0.3, 0.19, 0 }, K.red, FLAT) for _, s in { -1, 1 } do B(g, P, { 0.2, 0.3, 0.1 }, { -0.1, -0.15, s * 0.16 }, INK, FLAT) end
		S.spot(8.0, 9.5, 4.4, 2.0, 6.2, 8, 2.4, { y = 3.6, ceiling = RH, angle = 75, color = hex("#FFEFC2") })
	end
	-- dust bunnies with eyes, a lost coin, a pencil, crumbs
	for i, q in { { 8.0, 6.62, 0.5, -20 }, { 8.45, 7.15, 0.32, -40 }, { -0.1, 9.35, 0.42, 30 }, { 0.12, 6.6, 0.4, 25 } } do
		local P = cf(q[1], 0, q[2], q[4]) for k = 0, 6 do F.oval(g, P, { q[3] * 0.8, q[3] * 0.62, q[3] * 0.8 }, { math.sin(k * 2.2) * q[3] * 0.34, q[3] * (0.3 + (k % 3) * 0.12), math.cos(k * 1.9) * q[3] * 0.3 }, k % 2 == 0 and dust or hex("#8F867C"), { material = "Fabric" }) end
		for _, s in { -1, 1 } do F.ball(g, P, q[3] * 0.24, { s * q[3] * 0.18, q[3] * 0.62, q[3] * 0.55 }, K.white, FLAT) F.ball(g, P, q[3] * 0.12, { s * q[3] * 0.17, q[3] * 0.62, q[3] * 0.655 }, INK, FLAT) end
	end
	Cyl(g, cf(0.55, 0.05, 8.6, 0, 10), 0.5, 0.05, { 0, 0, 0 }, hex("#D9A53A"), METAL) sign(cf(0.55, 0.08, 8.6, 0, -80), g, 0.2, 0.24, "2", hex("#D9A53A"), DEEP, { depth = 0.01, t = 1 }) do local P = cf(7.6, 0.1, 9.35, 12) Cyl(g, P * cf(0, 0, 0, 0, 0, 90), 0.15, 1.5, { 0, 0, 0 }, YELLOW, FLAT) Cyl(g, P * cf(0.82, 0, 0, 0, 0, 90), 0.09, 0.16, { 0, 0, 0 }, BIRCH, WOOD) Cyl(g, P * cf(-0.82, 0, 0, 0, 0, 90), 0.155, 0.16, { 0, 0, 0 }, K.red, FLAT) end
end

------------------------------------------------------------------ server room with the station Cool the Servers
do
	local g = G.ServerRoom
	S.slab(10.46, 6.08, 21.86, 12.94, 0.012, 0.03, hex("#DCE6EC"), "SmoothPlastic") S.joints(10.46, 6.08, 21.86, 12.94, 0.6, hex("#8FA3B0")) for i = 0, 8 do local x, z = 11.36 + (i * 4 % 17) * 0.6, 9.38 + (i % 4) * 0.9 B(g, O, { 0.54, 0.012, 0.54 }, { x, 0.014, z }, hex("#9FB4C2"), METAL) for k = 0, 3 do B(g, O, { 0.46, 0.014, 0.05 }, { x, 0.016, z - 0.18 + k * 0.12 }, hex("#2E4350"), FLAT) end end
	-- backdrop: cold wall with white panels and hexagons of frost
	local Q = cf(16.2, 0, 6.08)
	B(g, Q, { 11.4, RH, 0.02 }, { 0, RH / 2, 0 }, hex("#1C4E6B"), FLAT) for i = 0, 5 do B(g, Q, { 1.02, 3.5, 0.02 }, { -2.8 + i * 1.12, 2.0, 0.012 }, i % 2 == 0 and hex("#23607F") or hex("#205873"), FLAT) end B(g, Q, { 7.2, 0.04, 0.03 }, { 0, 0.18, 0.02 }, ICE, NEON)
	-- pipes along the wall: cold comes, warm goes, never over the board
	for k, q in { { 4.09, ICE, 0.17 }, { 4.09, hex("#E2574B"), 0.17 } } do Cyl(g, Q * cf(0, q[1], -0.12 + k * 0.22, 0, 0, 90), q[3], 11.3, { 0, 0, 0 }, q[2], METAL) for i = 0, 5 do Cyl(g, Q * cf(-5 + i * 2, q[1], -0.12 + k * 0.22, 0, 0, 90), q[3] + 0.05, 0.08, { 0, 0, 0 }, C.steel, METAL) end end
	-- left: cooling machine with the big fan
	do
		local P = Q * cf(-4.47, 0, 0.5)
		B(g, P, { 1.7, 2.9, 0.9 }, { 0, 1.45, 0 }, hex("#E4ECF1"), { shadow = true }) B(g, P, { 1.74, 0.1, 0.94 }, { 0, 2.9, 0 }, hex("#2C5C74"), FLAT) B(g, P, { 1.6, 1.6, 0.02 }, { 0, 1.95, 0.45 }, hex("#12222C"), FLAT)
		local hub = P * cf(0, 1.95, 0.5)
		for i = 0, 11 do B(g, hub * cf(0, 0, 0, 0, 0, i * 30), { 0.4, 0.07, 0.12 }, { 0, 0.74, 0 }, hex("#2C5C74"), METAL) end for i = 0, 6 do B(g, hub * cf(0, 0, 0, 0, 0, i * 51.4), { 0.24, 0.62, 0.02 }, { 0.03, 0.38, 0 }, ICE, { collide = false, shadow = false, ry = 24, material = "Metal" }) end Cyl(g, hub * cf(0, 0, 0.03, 0, 90), 0.26, 0.08, { 0, 0, 0 }, K.white, FLAT) for i = 0, 3 do B(g, hub * cf(0, 0, 0.08, 0, 0, i * 45), { 1.5, 0.018, 0.018 }, { 0, 0, 0 }, C.steel, METAL) end
		local d = B(g, P, { 0.62, 0.3, 0.02 }, { -0.36, 0.72, 0.46 }, BLACK, FLAT) F.draw(d, "Back", { { 0, 0, 1, 1, bg = BLACK }, { 0.06, 0.1, 0.88, 0.8, text = "17.0 °C", color = ICE } }, true) for i, c in { hex("#3BE07A"), ICE, YELLOW } do U.led(g, P, { 0.06, 0.06, 0.02 }, { 0.2 + i * 0.14, 0.72, 0.46 }, c, 0.6 + i * 0.4) end for i = 0, 4 do B(g, P, { 1.5, 0.03, 0.02 }, { 0, 0.2 + i * 0.07, 0.46 }, hex("#9FB4C2"), FLAT) end
		for i, x in { -0.4, 0.4 } do Cyl(g, P, 0.17, 1.15, { x, 3.5, -0.62 + i * 0.22 }, i == 1 and ICE or hex("#E2574B"), METAL) end sign(P * cf(0, 2.76, 0.46), g, 1.3, 0.13, "Big fan (of you)", hex("#E4ECF1"), hex("#2C5C74"), { depth = 0.01 })
	end
	-- right: racks that enjoy the cold, icicles, a coat hook for visitors
	for i = 0, 1 do U.rack(Q * cf(3.96 + i * 0.64, 0, 0.62), g, 21 + i * 7) end B(g, Q, { 1.32, 0.12, 0.92 }, { 4.28, 2.08, 0.62 }, hex("#2C5C74"), FLAT) for i = 0, 8 do B(g, Q, { 0.03, 0.08 + (i * 5 % 4) * 0.05, 0.03 }, { 3.67 + i * 0.15, 2.0 - (i * 5 % 4) * 0.025, 1.1 }, hex("#CDEBF7"), { material = "Glass", t = 0.2, collide = false, shadow = false }) end sign(Q * cf(4.28, 2.27, 0.9), g, 1.2, 0.22, "Do not feed. Cool.", ICE, INK, { depth = 0.04 })
	for i = 0, 3 do U.rack(cf(21.3, 0, 8.3 + i * 0.64, -90), g, 40 + i * 5) end
	-- snowman made of cable drums, thermometer, warm hats
	do
		local P = cf(11.3, 0, 11.6, 150) for i, d in { 0.7, 0.5, 0.36 } do F.ball(g, P, d, { 0, ({ 0.32, 0.84, 1.2 })[i], 0 }, K.white, { collide = false, shadow = true }) end for _, s in { -1, 1 } do F.ball(g, P, 0.04, { s * 0.07, 1.25, 0.165 }, INK, FLAT) end Cyl(g, P * cf(0, 1.2, 0.24, 0, 90), 0.05, 0.16, { 0, 0, 0 }, ORANGE, FLAT) Cyl(g, P, 0.3, 0.2, { 0, 1.45, 0 }, INK, FLAT) Cyl(g, P, 0.46, 0.025, { 0, 1.36, 0 }, INK, FLAT) Cyl(g, P, 0.4, 0.08, { 0, 1.04, 0 }, ORANGE, CLOTH) sign(P * cf(0, 0.82, 0.25), g, 0.22, 0.09, "Admin", K.red, K.white, { depth = 0.02 }) B(g, P, { 0.6, 1.2, 0.6 }, { 0, 0.6, 0 }, K.white, { t = 1, shadow = false })
	end
	for i, x in { 13.4, 19 } do S.lamp(x, 11, 3, 0, 7.5, 1.7, COLD, { h = RH, y = 3.6, w = 0.12, frame = hex("#2C5C74") }) end S.fill(16.2, 2.2, 9.6, 10, 0.9, hex("#CFEAFF")) S.spot(16.2, 10.4, 16.2, 2, 6.2, 7, 1.6, { y = 3.9, ceiling = RH, angle = 85, color = hex("#D6EEFF") })
	sign(cf(16.6, 2.86, 13.1), g, 3.4, 0.36, "Server room: 17 °C, all year", hex("#2C5C74"), K.white, { depth = 0.05, glow = true })
	-- hats and scarves outside at the door
	for i = 0, 3 do local x = 14.0 + i * 0.32 B(g, O, { 0.03, 0.03, 0.1 }, { x, 1.72, 13.12 }, C.steel, METAL) B(g, O, { 0.12, 0.6, 0.06 }, { x, 1.42, 13.13 }, ({ ORANGE, K.red, YELLOW, ICE })[i + 1], CLOTH) B(g, O, { 0.13, 0.05, 0.065 }, { x, 1.2, 13.13 }, K.white, CLOTH) end B(g, O, { 1.3, 0.1, 0.04 }, { 14.48, 1.74, 13.08 }, BIRCH, WOOD)
end

------------------------------------------------------------------ station Laptop Pit Stop: garage for laptops
do
	local g = kit.group("LaptopPitSet", G.Core)
	local Q = cf(21.83, 0, 17.5, -90) -- on the wall, local X = +z
	B(g, Q, { 8.8, RH - 0.02, 0.02 }, { 0, RH / 2, 0 }, hex("#2B3038"), FLAT) B(g, Q, { 8.8, 0.95, 0.03 }, { 0, 0.5, 0 }, K.red, FLAT) B(g, Q, { 8.8, 0.05, 0.035 }, { 0, 1.0, 0 }, K.white, FLAT)
	-- tool wall: outlines and tools, flat, behind the board
	for i = 0, 6 do B(g, Q, { 6.6, 0.012, 0.024 }, { 0, 1.25 + i * 0.36, 0.005 }, hex("#3B424B"), FLAT) end for i = 0, 10 do B(g, Q, { 0.012, 2.3, 0.024 }, { -3.2 + i * 0.64, 2.35, 0.005 }, hex("#3B424B"), FLAT) end
	for i = 0, 6 do for _, s in { -1, 1 } do local x = s * (0.45 + i * 0.44) if i % 3 == 0 then B(g, Q, { 0.05, 0.62, 0.02 }, { x, 2.85, 0.02 }, C.steel, METAL) B(g, Q, { 0.13, 0.1, 0.02 }, { x, 3.16, 0.02 }, C.steel, METAL) elseif i % 3 == 1 then Cyl(g, Q, 0.05, 0.3, { x, 3.0, 0.03 }, ({ ORANGE, YELLOW, K.red })[i % 3 + 1], FLAT) Cyl(g, Q, 0.02, 0.36, { x, 2.7, 0.03 }, C.steel, METAL) else B(g, Q, { 0.05, 0.5, 0.02 }, { x, 2.8, 0.02 }, INK, FLAT) B(g, Q, { 0.24, 0.1, 0.025 }, { x, 3.05, 0.02 }, ORANGE, FLAT) end end end
	for i = 0, 11 do B(g, Q, { 0.44, 0.24, 0.02 }, { -2.75 + i * 0.5, 1.28, 0.02 }, ({ ORANGE, YELLOW, hex("#4FA3D1") })[i % 3 + 1], FLAT) B(g, Q, { 0.3, 0.07, 0.025 }, { -2.75 + i * 0.5, 1.34, 0.02 }, K.white, FLAT) end for i = 0, 4 do B(g, Q, { 0.7, 0.44, 0.02 }, { -2.2 + i * 1.1, 2.0, 0.02 }, LIDS[i + 1], FLAT) B(g, Q, { 0.62, 0.36, 0.025 }, { -2.2 + i * 1.1, 2.0, 0.02 }, ({ ORANGE, hex("#4FA3D1"), YELLOW, hex("#2FA36B"), K.red })[i + 1], FLAT) end
	-- chequered strip on the floor and yellow stop marks
	for i = 0, 21 do for r = 0, 1 do if (i + r) % 2 == 0 then B(g, Q, { 0.4, 0.012, 0.4 }, { -4.2 + i * 0.4, 0.008, 1.55 + r * 0.4 }, K.white, FLAT) end end end B(g, Q, { 8.8, 0.008, 0.82 }, { 0, 0.006, 1.75 }, BLACK, FLAT) for _, s in { -1, 1 } do B(g, Q, { 0.12, 0.012, 1.2 }, { s * 3.1, 0.008, 2.9 }, YELLOW, FLAT) B(g, Q, { 1.0, 0.012, 0.12 }, { s * 2.6, 0.008, 3.5 }, YELLOW, FLAT) end
	-- side: towers of tyres, start light, air gun, flags
	for _, s in { -1, 1 } do
		local P = Q * cf(s * 4.02, 0, 1.05)
		for k = 0, 3 do tyre(g, P * cf(math.sin(k * 2) * 0.03, k * 0.27, 0, k * 40), 0.72, 0.26, ({ ORANGE, C.steel, YELLOW })[k % 3 + 1]) end
		B(g, Q, { 0.14, 3.7, 0.14 }, { s * 3.98, 1.85, 0.3 }, C.steel, { material = "Metal", shadow = true })
		for k = 0, 4 do B(g, Q, { 0.62, 0.05, 0.02 }, { s * 3.98, 2.0 + k * 0.02, 0.39 }, INK, { t = 1, collide = false, shadow = false }) end
		if s == -1 then B(g, Q, { 0.42, 1.35, 0.2 }, { -3.98, 2.75, 0.42 }, BLACK, FLAT) for k = 0, 2 do Cyl(g, Q * cf(-3.98, 3.17 - k * 0.42, 0.53, 0, 90), 0.3, 0.03, { 0, 0, 0 }, ({ K.red, YELLOW, hex("#3BE07A") })[k + 1], k == 2 and NEON or FLAT) end
		else for r = 0, 5 do for c = 0, 7 do if (r + c) % 2 == 0 then B(g, Q * cf(3.7, 2.15, 0.42, 0, 0, -8), { 0.1, 0.1, 0.012 }, { c * 0.1, r * 0.1, 0 }, K.white, FLAT) end end end B(g, Q * cf(3.7, 2.15, 0.415, 0, 0, -8), { 0.82, 0.62, 0.01 }, { 0.35, 0.25, 0 }, BLACK, FLAT) sign(Q * cf(4.0, 1.72, 0.4), g, 0.72, 0.22, "Box, box, box!", YELLOW, INK, { depth = 0.02 }) B(g, Q, { 0.1, 0.05, 0.1 }, { 3.98, 1.72, 0.36 }, INK, FLAT) end
	end
	sign(Q * cf(0, 3.9, 0.04), g, 4.6, 0.36, "Laptop Pit Stop", K.red, K.white, { depth = 0.04 })
	-- pit crew cart between the benches and the lane
	do local P = cf(15.2, 0, 13.7, 180) for k = 0, 2 do tyre(g, P * cf(-0.8 + k * 0.05, k * 0.24, 0.1, k * 30), 0.6, 0.23, YELLOW) end local X = P * cf(0.35, 0, 0) for _, s in { -0.36, 0.36 } do B(g, X, { 0.08, 0.08, 0.4 }, { s, 0.04, 0 }, INK, FLAT) end B(g, X, { 0.9, 0.7, 0.45 }, { 0, 0.42, 0 }, ORANGE, { shadow = true }) for k = 0, 2 do B(g, X, { 0.84, 0.18, 0.02 }, { 0, 0.22 + k * 0.21, 0.23 }, k % 2 == 0 and CREAM or YELLOW, FLAT) end pile(g, X * cf(-0.15, 0.77, 0), 8, 4) end
	S.spot(17.6, 15.4, 21.6, 1.9, 16.2, 8, 2.2, { y = 3.9, ceiling = RH, angle = 80, color = hex("#FFF3E2") }) S.spot(17.6, 19.6, 21.6, 1.9, 18.8, 8, 2.2, { y = 3.9, ceiling = RH, angle = 80, color = hex("#FFF3E2") })
end

------------------------------------------------------------------ outside: valley, a few trees close to the house
do
	local g = require("../lib/outlook")(root, { base = -4.6, seed = 57 })
	for i, q in { { -18, 29, 1.6 }, { -6.5, 32, 1.8 }, { 3, 29.5, 1.4 }, { 17.5, 31, 1.7 } } do R.tree(cf(q[1], -4.6, q[2], i * 70), g, q[3], i % 2 == 0 and "light" or "oak", i * 5, 8) end
	B(g, O, { 70, 0.1, 4 }, { 0, -4.55, 38 }, hex("#B9B3A6"), FLAT)
	-- behind the house: hill with pines, seen from the gym and Development
	for i = 0, 3 do F.oval(g, O, { 60, 16 + i % 2 * 7, 26 }, { -48 + i * 32, -6, -66 - i % 2 * 12 }, i % 2 == 0 and hex("#86AE6C") or hex("#6F9C64"), { material = "Grass" }) end
	for i = 0, 8 do R.pine(cf(-26 + i * 6.4 + i % 2 * 1.5, -4.6, -21 - (i * 5 % 4) * 4), g, 6.5 + (i * 3 % 4), i + 3) end
end

S.save("assets/maps/EF8First.rbxm", 20000)
