-- EF1, first floor. Run in the project folder: lune run build/maps/ef1first.luau
-- Meters, origin = lift door, +X right, +Z into the floor (towards the window front and the sun), floor top y = 0.
-- S.save moves everything to x = 6000 studs. Plan:
--   z -2.4 .. 3.4   HR (x -12 .. -5), lift lobby (x -5 .. 5), meeting rooms Low Tide and High Tide (x 5 .. 16.5)
--   z  3.4 .. 6     corridor from x -20 (bridge to EF8) to 20
--   z  6 .. 19      Surfer Lounge (x -20 .. -8) | First Level Support (x -8 .. 20)
-- Mood: daylight, oak, sun yellow and sage green, the friendly opposite of the dark M-Sol studio.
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

local root = kit.group("EF1First", nil)
local H, RH = 3.2, 4.2 -- ceilings: corridor, big rooms
local S = Shell.new(root, { h = H, wall = hex("#F6F1E6") })
local G = S.G
local IN, OUT = 0.12, 0.3
local WARM, DAY = Shell.WARM, Shell.DAY
local SUN, SAGE, MINT, SKY, CREAM, INK = hex("#F2C14E"), hex("#7FA98B"), hex("#CFE0D0"), hex("#8EC5DE"), hex("#F6F1E6"), hex("#22262C")
local SAND, TEAL, CORAL = hex("#E3CF9F"), hex("#2F8F92"), hex("#EE7B5B")

------------------------------------------------------------------ floors
do
	S.slab(-20.3, -2.7, 20.3, 19.3, -0.08, 0.5, hex("#8D9094"), "Concrete", { name = "Foundation" })
	S.slab(-20, -0.1, 20, 6, 0, 0.1, hex("#D9D2C4"), "Marble", { name = "LobbyFloor" })
	S.slab(-12, -2.4, -5, 3.4, 0.002, 0.1, hex("#9FB39F"), "Fabric")
	S.slab(5, -2.4, 16.5, 3.4, 0.002, 0.1, hex("#7D9AA6"), "Fabric")
	S.slab(-8, 6, 20, 19, 0, 0.1, hex("#D8BD94"), "WoodPlanks", { name = "SupportFloor" })
	S.slab(-20, 6, -8, 19, 0, 0.1, SAND, "Fabric", { name = "LoungeFloor" })
	S.slab(-27, 3.4, -20, 6, 0, 0.1, hex("#8D9094"), "Concrete", { name = "BridgeFloor" })
	for _, q in { { -5, 0, 5, 3.4 }, { -20, 3.4, 20, 6 } } do S.tiles(q[1], q[2], q[3], q[4], 1.35, 1.2, { hex("#DFD9CD"), hex("#CFC8BA"), hex("#DBD4C6") }, 2, "Marble", 5) S.joints(q[1], q[2], q[3], q[4], 1.35, hex("#B0A998")) end
	S.tiles(-8, 6, 20, 19, 2.6, 0.6, { hex("#CDB086"), hex("#E0C7A0"), hex("#D3B78D") }, 4, "WoodPlanks", 3)
	S.tiles(-20, 6, -8, 19, 1.5, 1.2, { hex("#DCC692"), hex("#EAD9AE"), hex("#E0CB9A") }, 4, "Fabric", 2)
	S.tiles(-11.9, -2.3, -5.1, 3.3, 1.4, 0.7, { hex("#ADBFAB"), hex("#93A893") }, 3, "Fabric", 1)
	S.tiles(5.1, -2.3, 16.4, 3.3, 1.6, 0.8, { hex("#8AA6B1"), hex("#708D99") }, 3, "Fabric", 1)
end

------------------------------------------------------------------ walls
do
	-- the back: outer wall with windows, lift shaft
	S.wall(-12, -2.4, 16.5, -2.4, { h = H + IN, t = OUT, inn = 1, ops = { { at = -8.5, w = 4, kind = "window" }, { at = 8, w = 3.6, kind = "window" }, { at = 13.7, w = 3.6, kind = "window" } } })
	S.wall(-5, 0, 5, 0, { h = H + IN })
	S.wall(-5, -2.4, -5, 3.4) S.wall(5, -2.4, 5, 3.4) S.wall(-12, -2.4, -12, 3.4) S.wall(11, -2.4, 11, 3.33) S.wall(16.5, -2.4, 16.5, 3.4)
	S.glass(-12, 3.4, -5, 3.4, { ops = { { at = -5.9, w = 1, id = "HR", locked = true, hinge = 1 } } })
	S.glass(5, 3.4, 11, 3.4, { ops = { { at = 6.2, w = 1.1, id = "Low Tide", hinge = -1 } } })
	S.glass(11, 3.4, 16.5, 3.4, { ops = { { at = 11.9, w = 1, id = "High Tide", locked = true } } })
	S.wall(-20, 3.4, -12, 3.4, { ops = {
		{ at = -14.2, w = 1, kind = "door", id = "Storage", locked = true, sign = Text.signs.rooms.Storage, color = hex("#7E9A86") },
		{ at = -18.2, w = 1, kind = "door", id = "Stairs", locked = true, sign = Text.signs.rooms.Stairs, color = hex("#7E9A86") } } })
	S.wall(16.5, 3.4, 20, 3.4, { ops = { { at = 18.3, w = 1, kind = "door", id = "Toilet", locked = true, sign = Text.signs.rooms.Toilet, color = hex("#7E9A86") } } })
	S.wall(20, 3.4, 20, 6, { h = H + IN, t = OUT, inn = 1, ops = { { at = 4.7, w = 1.6, kind = "window", sill = 0.4, top = 2.7, blind = 2 } } })
	S.glass(-20, 3.4, -20, 6, { ops = { { at = 4.7, w = 1.3, id = "Bridge to EF8", locked = true, side = -1 } }, post = 0.6 })
	-- between corridor and the big rooms
	S.glass(-20, 6, -8, 6, { ops = { { at = -13, w = 2, id = "Lounge", double = true, access = "Inside", side = -1 } }, post = 1.3 })
	S.glass(-8, 6, -2.4, 6, { ops = { { at = -4.9, w = 2, id = "FirstLevel", double = true, access = "Department", side = -1 } }, post = 1.3, frost = false })
	S.wall(-2.4, 6, 20, 6, { h = RH + IN })
	kit.part({ name = "Wall", size = { 17.6, RH - H + 0.2, 0.15 }, cf = cf(-11.2, (RH + H) / 2, 6), color = hex("#F6F1E6"), parent = G.Walls })
	S.wall(-8, 6, -8, 19, { h = RH + IN })
	-- outer walls and the window front
	S.wall(-20, 6, -20, 19, { h = RH + IN, t = OUT, inn = -1, ops = { { at = 13.2, w = 5.2, kind = "window", sill = 0.5, top = 3.3, blind = 2 } } })
	S.wall(20, 6, 20, 19, { h = RH + IN, t = OUT })
	S.glass(-20, 19, -8, 19, { h = RH, frost = false, post = 2, rails = { 0.9, 3.2 }, t = 0.9 })
	S.glass(-8, 19, 20, 19, { h = RH, frost = false, post = 2, rails = { 0.9, 3.2 }, t = 0.9 })
end

------------------------------------------------------------------ ceilings
do
	local r = G.Ceiling
	local function roof(x1, z1, x2, z2, y, color, material) S.slab(x1, z1, x2, z2, y + 0.6, 0.6, color, material, { name = "Roof", parent = r, shadow = true }) end
	roof(-20.2, -2.7, 20.2, 5.92, H, hex("#F7F4EC"), "Plaster") roof(-27, 3.2, -20.2, 6.1, H, hex("#8D9094"))
	roof(-20.3, 5.92, -8, 19.3, RH, hex("#F3E9D2"), "Plaster") roof(-8, 5.92, 20.3, 19.3, RH, hex("#F7F4EC"), "Plaster")
	-- support: round acoustic clouds in friendly colours, wood fins along the windows
	for i, q in { { -5.2, 9.3, 1.9, SUN }, { -1.6, 12.2, 2.5, MINT }, { 4.6, 9.2, 2.0, MINT }, { 5.4, 13.0, 1.6, SUN }, { 9.4, 14.6, 2.4, SKY }, { 14.4, 15.4, 2.0, SUN }, { 12.4, 9.6, 1.5, SKY }, { 16.4, 10.2, 2.2, MINT } } do
		Cyl(r, O, q[3], 0.06, { q[1], RH - 0.42, q[2] }, q[4], CLOTH) Cyl(r, O, q[3] + 0.05, 0.02, { q[1], RH - 0.385, q[2] }, K.white, FLAT)
		for k = 0, 1 do Cyl(r, O, 0.01, 0.4, { q[1] - 0.5 + k, RH - 0.2, q[2] }, K.dark, FLAT) end
	end
	for i = 0, 34 do B(r, O, { 0.08, 0.22, 2.2 }, { -7.6 + i * 0.8, RH - 0.11, 17.75 }, i % 3 == 0 and hex("#C79E70") or hex("#D2AC7D"), WOOD) end
	for _, q in { { -4.4, 14.6, 3.6 }, { 1.2, 14.6, 3.6 }, { 10.6, 14.6, 3.6 } } do -- light rings over the desk islands
		for _, s in { -1, 1 } do S.lamp(q[1], q[2] + s * 0.45, q[3], 0, s == 1 and 6 or nil, 1.5, DAY, { h = RH, y = 2.75, w = 0.07, frame = hex("#C79E70") }) end
	end
	S.lamp(9.4, 10.2, 4, 0, 8, 1.3, DAY, { h = RH, w = 0.12 }) S.lamp(1.2, 9.2, 4, 0, 8, 1.3, DAY, { h = RH, w = 0.12 }) S.lamp(15.6, 12.6, 6, 90, 8, 1.4, DAY, { h = RH, w = 0.12 }) S.lamp(-5.2, 10.6, 3, 90, 8, 1.3, DAY, { h = RH, w = 0.12 })
	S.fill(-3, 2.2, 11.5, 13, 1.15) S.fill(6, 2.2, 15.5, 13, 1.1) S.fill(13, 2.2, 10.5, 13, 1.15) S.fill(17, 2.4, 15.5, 11, 0.9)
end

------------------------------------------------------------------ stations and anchors
S.station("HotPhones", cf(19.3, 0, 12.4, -90), { w = 7, h = 3.6, y = 2, view = 5.8, eye = 1.8, stand = 3.4 })
S.station("ClearLine", cf(1.2, 0, 6.65), { w = 4.4, h = 2.6, y = 2, view = 4.4, eye = 1.8, stand = 2.8 })
S.station("RemoteRescue", cf(9.2, 0, 6.65), { w = 5.6, h = 3.2, y = 1.95, view = 5, eye = 1.8, stand = 3 })
do
	kit.anchor("Spawn", { Id = "EF1First" }, cf(0, 0.1, 2.2, 180), G.Anchors)
	S.way("Lift", 0, 1.5) S.interact("Lift", 0.98, 1.25, 0.25)
	S.way("FirstLevel", -4.2, 8.4) S.interact("Talk:FirstLevelLead", -3.2, 1.3, 9.0) S.npc("FirstLevelLead", -2.9, 9.7, 30)
	S.npc("FirstLevelMate1", 13.2, 8.3, -150) S.npc("FirstLevelMate2", 5.4, 11.3, 160)
	S.way("ExamFirstLevel", 6.4, 13.6) S.interact("Task:ExamFirstLevel", 6.4, 1.35, 14.2)
	S.ambience("Lobby", -20, 0, 20, 6) S.ambience("Office", -8, 6, 20, 19, RH) S.ambience("Lobby", -20, 6, -8, 19, RH) S.ambience("Office", 5, -2.4, 11, 3.4)
end

------------------------------------------------------------------ small things of this floor
-- desk phone with receiver; faces +Z
local function phone(g, at, color, ringing)
	B(g, at, { 0.24, 0.07, 0.2 }, { 0, 0.035, 0 }, color, { collide = false, shadow = false, rx = 8 }) B(g, at, { 0.12, 0.012, 0.1 }, { 0.02, 0.078, 0.03 }, K.white, { collide = false, shadow = false, rx = 8 })
	B(g, at, { 0.26, 0.04, 0.06 }, { 0, 0.12, -0.05 }, color:Lerp(K.dark, 0.3), FLAT) for _, s in { -1, 1 } do B(g, at, { 0.06, 0.05, 0.08 }, { s * 0.1, 0.095, -0.05 }, color:Lerp(K.dark, 0.3), FLAT) end
	if ringing then U.led(g, at, { 0.03, 0.02, 0.03 }, { 0.08, 0.085, 0.08 }, K.red, 2.2) end
end
-- old telephone with a dial, brass and black
local function oldPhone(g, at, color)
	local brass = hex("#C99A3C")
	B(g, at, { 0.26, 0.05, 0.22 }, { 0, 0.025, 0 }, color, FLAT) B(g, at, { 0.18, 0.1, 0.15 }, { 0, 0.09, 0 }, color, FLAT) Cyl(g, at * cf(0, 0.1, 0.078, 0, 72), 0.13, 0.014, { 0, 0, 0 }, brass, METAL) Cyl(g, at * cf(0, 0.103, 0.087, 0, 72), 0.06, 0.012, { 0, 0, 0 }, K.white, FLAT)
	B(g, at, { 0.32, 0.035, 0.05 }, { 0, 0.2, 0 }, color, FLAT) for _, s in { -1, 1 } do Cyl(g, at, 0.07, 0.05, { s * 0.14, 0.18, 0 }, brass, METAL) B(g, at, { 0.02, 0.05, 0.03 }, { s * 0.05, 0.16, 0 }, brass, METAL) end
end
local function surfboard(g, at, h, col, stripe)
	F.oval(g, at, { 0.54, h, 0.07 }, { 0, h / 2, 0 }, col, { shadow = true }) F.oval(g, at, { 0.12, h * 0.96, 0.074 }, { 0, h / 2, 0 }, stripe) F.oval(g, at, { 0.4, h * 0.2, 0.076 }, { 0, h * 0.72, 0 }, stripe)
	F.oval(g, at, { 0.03, 0.24, 0.16 }, { 0, 0.32, -0.08 }, INK)
end
local function bubble(g, at, d, color, text, fg) -- speech bubble on a wall
	Cyl(g, at * cf(0, 0, 0, 0, 90), d, 0.03, { 0, 0, 0 }, color, FLAT) B(g, at, { d * 0.24, d * 0.24, 0.026 }, { -d * 0.32, -d * 0.36, 0 }, color, { collide = false, shadow = false, rz = 20 })
	if text then F.sign(at * cf(0, 0, 0.018), g, { w = d * 0.8, h = d * 0.36, text = text, bg = color, color = fg or K.white, depth = 0.008 }) end
end

------------------------------------------------------------------ lift lobby
do
	local g = G.Lobby
	U.lift(cf(0, 0, 0.075), g, { floor = "1" })
	for _, s in { -1, 1 } do U.slats(g, cf(s * 3.1, 0, 0.076), 3.7, 0.09, 3.19, 0.14) end
	local plate = B(g, O, { 1.5, 1.5, 0.03 }, { -3.1, 1.85, 0.16 }, SAGE, FLAT)
	F.draw(plate, "Back", { { 0, 0, 1, 1, bg = SAGE }, { 0, 0, 0.045, 1, bg = K.red }, { 0.58, 0.16, 0.36, 0.2, text = "EF1", color = SUN, align = "Left" }, { 0.12, 0.7, 0.8, 0.12, text = "First floor", color = K.white, align = "Left" }, { 0.12, 0.83, 0.8, 0.09, text = "help, HR and high waves", color = K.white, align = "Left", bold = false } })
	F.sign(cf(-3.42, 2.12, 0.2), g, { w = 0.7, h = 0.85, text = "1", bg = SAGE, color = K.white, size = 1, depth = 0.012 })
	logo.full(cf(3.1, 1.95, 0.135), 0.62, g, { depth = 0.03 })
	-- directory
	local dir = B(g, cf(-4.9, 1.65, 1.7, 90), { 1.7, 1.7, 0.05 }, { 0, 0, 0 }, INK, { collide = false, shadow = false, name = "Directory" })
	local items = { { 0, 0, 1, 1, bg = INK }, { 0, 0, 1, 0.015, bg = K.red }, { 0.07, 0.05, 0.86, 0.11, text = "EF1  Where is what?", color = K.white, align = "Left" } }
	for i, r in { { "1", "First Level Support  >", true }, { "1", "Surfer Lounge  <", true }, { "1", "HR (knock with a smile)", true }, { "0", "Front desk, Com-Sol" }, { "0", "Garage, coffee" }, { "-1", "The box of old chargers" } } do
		local y = 0.2 + (i - 1) * 0.128
		if r[3] then table.insert(items, { 0.05, y, 0.9, 0.115, bg = hex("#343A43"), corner = 0.12 }) end
		table.insert(items, { 0.08, y + 0.025, 0.1, 0.066, text = r[1], color = r[3] and SUN or K.grey }) table.insert(items, { 0.22, y + 0.026, 0.7, 0.062, text = r[2], color = r[3] and K.white or hex("#A9B0B8"), align = "Left", bold = r[3] == true })
	end
	F.draw(dir, "Back", items)
	-- bench with cushions, plants, bins
	local Q = cf(4.55, 0, 1.75, -90)
	B(g, Q, { 2.1, 0.42, 0.5 }, { 0, 0.21, 0 }, C.oak, { material = "Wood", shadow = true }) for i, col in { SUN, MINT, CORAL } do B(g, Q, { 0.64, 0.09, 0.46 }, { -0.7 + (i - 1) * 0.7, 0.465, 0 }, col, CLOTH) end
	F.poster(cf(4.9, 1.8, 1.75, -90), g, { w = 0.95, h = 1.25, title = "Smile. They can hear it.", bg = SUN, color = INK, art = { { 0.3, 0.52, 0.4, 0.3, bg = K.white, corner = 0.5 }, { 0.4, 0.6, 0.05, 0.06, bg = INK, corner = 0.5 }, { 0.55, 0.6, 0.05, 0.06, bg = INK, corner = 0.5 }, { 0.41, 0.72, 0.18, 0.03, bg = K.red, corner = 0.5 } } })
	F.plant(cf(-4.5, 0, 0.5), g, { kind = "monstera", h = 1.5, pot = K.white }) F.plant(cf(4.5, 0, 0.45), g, { kind = "palm", h = 2.2, pot = hex("#C2703D") }) F.recycling(cf(-4.55, 0, 3.0, 90), g)
	-- three big round lamps
	for i, q in { { -1.5, 1.7, 1.1 }, { 0.2, 2.6, 1.5 }, { 1.7, 1.5, 0.9 } } do
		Cyl(G.Ceiling, O, q[3], 0.1, { q[1], 2.95, q[2] }, hex("#C79E70"), WOOD) Cyl(G.Ceiling, O, q[3] - 0.1, 0.02, { q[1], 2.89, q[2] }, WARM, NEON) Cyl(G.Ceiling, O, 0.02, 0.22, { q[1], 3.1, q[2] }, K.dark, FLAT)
	end
	local l = B(G.Ceiling, O, { 2, 0.02, 2 }, { 0, 2.86, 2.2 }, DAY, { t = 1, collide = false, shadow = false, name = "LobbyLight" }) kit.beam(l, { range = 6.5, brightness = 1.8, angle = 160, color = hex("#FFF1DC") })
	S.fill(-2.2, 1.9, 3.2, 8, 0.8) S.fill(2.6, 1.9, 3.4, 8, 0.8)
	S.spot(-3.1, 1.3, -3.1, 1.7, 0.1, 4, 2, { y = 3.05, ceiling = H, angle = 70 }) S.spot(3.1, 1.3, 3.1, 1.6, 0.1, nil, nil, { y = 3.05, ceiling = H })
	-- floor lines: green to the support, sand to the lounge
	local function line(x1, z1, x2, z2, color)
		local dx, dz = x2 - x1, z2 - z1
		B(g, cf((x1 + x2) / 2, 0.005, (z1 + z2) / 2, math.deg(math.atan2(-dz, dx))), { math.sqrt(dx * dx + dz * dz) + 0.08, 0.01, 0.08 }, { 0, 0, 0 }, color, { collide = false, shadow = false, name = "GuideLine" })
	end
	line(0.2, 1.2, 0.2, 3.4, K.red) line(0.2, 3.4, -1.7, 5.3, K.red) line(-1.7, 5.3, -4.9, 5.3, K.red) line(-4.9, 5.3, -4.9, 5.85, K.red)
	line(-0.2, 1.2, -0.2, 3.2, TEAL) line(-0.2, 3.2, -1.7, 4.7, TEAL) line(-1.7, 4.7, -13, 4.7, TEAL) line(-13, 4.7, -13, 5.85, TEAL)
	U.exitSign(cf(1.75, 2.85, 0.135), g) U.exitSign(cf(-19.93, 2.85, 5.62, 90), g)
end

------------------------------------------------------------------ corridor and bridge
do
	local g = G.Corridor
	for _, x in { -16.5, -10.4, 9, 15 } do S.lamp(x, 4.7, 4.2, 0, 7, 1.3, DAY, { w = 0.07, frame = hex("#C79E70") }) end
	for x = -18.9, 19.5, 1.35 do if math.abs(x) > 5 then B(G.Ceiling, O, { 0.012, 0.006, 2.5 }, { x, H - 0.002, 4.7 }, hex("#CFCBC2"), FLAT) end end
	F.sign(cf(-4.9, 2.72, 5.9, 180), g, { w = 3.4, h = 0.36, text = "First Level Support", bg = SAGE, color = K.white, glow = true, depth = 0.05 }) F.sign(cf(-13, 2.72, 5.9, 180), g, { w = 3, h = 0.36, text = "Surfer Lounge", bg = TEAL, color = K.white, glow = true, depth = 0.05 })
	F.sign(cf(-9.2, 2.72, 3.5), g, { w = 2, h = 0.34, text = "HR", bg = CORAL, color = K.white, depth = 0.05 }) F.sign(cf(9.2, 2.72, 3.5), g, { w = 2, h = 0.34, text = "Low Tide", bg = TEAL, color = K.white, depth = 0.05 }) F.sign(cf(14.4, 2.72, 3.5), g, { w = 2, h = 0.34, text = "High Tide", bg = hex("#31667E"), color = K.white, depth = 0.05 })
	S.fill(9, 1.9, 4.9, 8, 0.6) S.fill(-12, 1.9, 4.9, 8, 0.6)
	-- gallery on the wall of the support room
	local posters = Text.signs.posters
	for i, p in { { "Your call is important. Your coffee too.", SAGE }, { posters[2], hex("#31667E") }, { "It was the cable. It is always the cable.", CORAL }, { posters[4], hex("#8A5F3C") }, { "Restarted today? Feel better?", TEAL } } do
		local x = 1.2 + (i - 1) * 3.8
		F.poster(cf(x, 1.7, 5.91, 180), g, { w = 0.95, h = 1.3, title = p[1], bg = p[2], art = { { 0.34, 0.56, 0.32, 0.24, bg = K.white, corner = 0.2 }, { 0.42, 0.62, 0.16, 0.12, bg = p[2], corner = 0.5 }, { 0.3, 0.84, 0.4, 0.03, bg = K.white } } })
	end
	F.poster(cf(-16.2, 1.7, 3.49), g, { w = 0.95, h = 1.3, title = "Bridge to EF8: soon-ish", bg = hex("#31667E"), art = { { 0.1, 0.66, 0.8, 0.04, bg = K.white }, { 0.2, 0.56, 0.03, 0.22, bg = K.white }, { 0.77, 0.56, 0.03, 0.22, bg = K.white } } })
	F.extinguisher(cf(-12.7, 0, 3.49), g) F.extinguisher(cf(17.2, 0, 3.49), g) F.plant(cf(19.4, 0, 5.5), g, { kind = "ficus", h = 1.9 }) F.plant(cf(-19.4, 0, 3.85), g, { kind = "snake", h = 1.1, pot = SUN })
	F.sofa(cf(5.0, 0, 5.4, 180), g, { w = 1.6, color = SAGE })
	-- closed bridge
	local b = G.Bridge
	for _, z in { 3.4, 6 } do
		B(b, O, { 7, 1.0, 0.08 }, { -23.6, 0.5, z }, hex("#E4DFD3"), { shadow = false }) B(b, O, { 7, 2.2, 0.03 }, { -23.6, 2.1, z }, K.glass, { material = "Glass", t = 0.7, shadow = false })
		B(b, O, { 6.6, 0.03, 0.03 }, { -23.6, 0.12, z + (z < 4 and 0.06 or -0.06) }, WARM, NEON)
	end
	for i = 0, 4 do for _, z in { 3.45, 5.95 } do B(b, O, { 0.07, 3.2, 0.1 }, { -21.2 - i * 1.3, 1.6, z }, K.dark, { shadow = false }) end end
	B(b, O, { 0.15, 3.2, 2.7 }, { -27, 1.6, 4.7 }, hex("#E9E5DC"), { shadow = false }) B(b, O, { 0.05, 2.2, 1.3 }, { -26.9, 1.1, 4.7 }, hex("#3B3E42"), FLAT) F.sign(cf(-26.88, 2.6, 4.7, 90), b, { w = 1.1, h = 0.35, text = "EF8", bg = K.red, color = K.white, glow = true })
	local tape = B(b, O, { 0.03, 0.42, 1.5 }, { -20.7, 1.3, 4.7 }, C.yellow, FLAT)
	F.draw(tape, "Right", { { 0, 0, 1, 1, bg = C.yellow }, { 0.04, 0.12, 0.92, 0.46, text = "Bridge closed" }, { 0.04, 0.6, 0.92, 0.3, text = "It is waiting for a restart", bold = false } })
	for _, z in { 4.05, 5.35 } do Cyl(b, O, 0.05, 1.5, { -20.7, 0.75, z }, K.dark, FLAT) Cyl(b, O, 0.3, 0.03, { -20.7, 0.015, z }, K.dark, FLAT) end
end

------------------------------------------------------------------ HR, seen through the glass
do
	local g = G.HR
	F.officeDesk(cf(-9.9, 0, 0.7, 180), g, { w = 1.8, monitors = 1, style = 2, accent = CORAL, mug = CORAL, plant = true, chair = SAGE }).Name = "HRDesk"
	F.chair(cf(-9.4, 0, 2.2, 8), g, { color = SUN }) F.armchair(cf(-6.4, 0, -1.4, -30), g, { color = CORAL }) F.pouf(cf(-7.6, 0, -0.6), g, 0.5, 0.42, SUN)
	F.bookcase(cf(-11.75, 0, 0.8, 90), g, { w = 1.8, h = 1.7, levels = 4 }) F.plant(cf(-11.4, 0, -1.8), g, { kind = "monstera", h = 1.7 }) F.floorLamp(cf(-5.5, 0, -2.0, -40), g, { light = true })
	-- the holy benefits
	B(g, O, { 0.03, 2.1, 1.5 }, { -5.1, 1.75, 0.8 }, hex("#C99A3C"), METAL)
	local holy = B(g, cf(-5.13, 1.75, 0.8, -90), { 1.4, 2.0, 0.03 }, { 0, 0, 0 }, hex("#FFF6DF"), { collide = false, shadow = false, name = "HolyBenefits" })
	local it = { { 0, 0, 1, 1, bg = hex("#FFF3D2") }, { 0.28, 0.02, 0.44, 0.31, bg = hex("#FFDF8A"), corner = 0.5 }, { 0.42, 0.13, 0.16, 0.13, bg = hex("#C23B2E"), corner = 0.5 }, { 0.495, 0.08, 0.02, 0.06, bg = hex("#5B3A20") }, { 0.06, 0.34, 0.88, 0.1, text = "The holy benefits", color = hex("#8A5A14") } }
	for i, line in { "Fruit basket: one apple, blessed", "Parking: first come, first parked", "Flexible hours: the clock bends", "Free water: from the tap itself", "The gym: people really go there" } do table.insert(it, { 0.08, 0.47 + (i - 1) * 0.095, 0.84, 0.062, text = line, color = INK, bold = false }) end
	F.draw(holy, "Back", it)
	for i = 0, 4 do B(g, cf(-5.1, 2.77, 0.8, -90) * cf(0, 0, 0, 0, 0, (i - 2) * 24), { 0.03, 0.26, 0.02 }, { 0, 0.12, 0 }, hex("#E8B23A"), NEON) end
	F.whiteboard(cf(-11.88, 1.65, 2.4, 90), g, 1.2, 0.9, { { 0.06, 0.08, 0.8, 0.16, text = "New people", align = "Left", color = K.red }, { 0.06, 0.32, 0.8, 0.13, text = "say hello", align = "Left", bold = false }, { 0.06, 0.5, 0.8, 0.13, text = "give chip", align = "Left", bold = false }, { 0.06, 0.68, 0.8, 0.13, text = "hide the good pens", align = "Left", bold = false } })
	S.lamp(-8.6, 0.6, 3.6, 0, 6, 1.4, DAY, { w = 0.1 }) S.fill(-8.4, 1.9, 1.2, 7, 0.7) S.spot(-6.3, 0.8, -5.2, 1.9, 0.8, 4, 2, { y = 3.05, ceiling = H, angle = 60 })
end

------------------------------------------------------------------ meeting rooms Low Tide (open) and High Tide
do
	local function room(name, x1, x2, color, chairs, screen, board)
		local g = kit.group("Room" .. name, G.Meeting)
		local mx = (x1 + x2) / 2
		F.table(cf(mx, 0, 0.35), g, { w = x2 - x1 - 2.6, d = 1.15, h = 0.74 })
		for i = 0, chairs - 1 do local x = mx + (i - (chairs - 1) / 2) * 1.05 F.chair(cf(x, 0, 1.35 - (i % 2) * 0.08, i * 7 - 5), g, { color = color }) F.chair(cf(x, 0, -0.65, 180 + i * 5), g, { color = color }) end
		U.screen(cf(x2 - 0.14, 1.6, 0.4, -90), g, 1.7, 0.96, screen) F.whiteboard(cf(x1 + 0.12, 1.55, 0.4, 90), g, 2.0, 1.1, board)
		for _, s in { -0.75, 0.75 } do F.pendant(cf(mx + s, 2.15, 0.35), g, { d = 0.44, cable = 0.9, color = color, light = { 4.5, 1.5 } }) end
		F.mug(cf(mx + 0.4, 0.74, 0.6), g, SUN) B(g, O, { 0.3, 0.012, 0.21 }, { mx - 0.5, 0.75, 0.1 }, K.white, { collide = false, shadow = false, ry = 14 })
		return g
	end
	local h = room("LowTide", 5, 11, TEAL, 3, U.art.mountains(48, 9), { { 0.06, 0.1, 0.7, 0.14, text = "Lessons learned", align = "Left", color = K.red }, { 0.06, 0.3, 0.8, 0.09, text = "1. Plug it in", align = "Left", bold = false }, { 0.06, 0.43, 0.8, 0.09, text = "2. Plug it in properly", align = "Left", bold = false }, { 0.06, 0.56, 0.8, 0.09, text = "3. Ask who unplugged it", align = "Left", bold = false }, { 0.06, 0.75, 0.84, 0.05, bg = SKY, corner = 0.5 }, { 0.2, 0.7, 0.14, 0.12, bg = SKY, corner = 0.5 }, { 0.5, 0.7, 0.14, 0.12, bg = SKY, corner = 0.5 } })
	S.fill(8, 1.9, 1.6, 6, 0.6) F.plant(cf(10.4, 0, -1.8), h, { kind = "palm", h = 2.2 })
	-- life ring on the wall
	for i = 0, 7 do B(h, cf(5.12, 2.45, 2.3, 90) * cf(0, 0, 0, 0, 0, i * 45), { 0.21, 0.1, 0.07 }, { 0, 0.21, 0 }, i % 2 == 0 and K.red or K.white, { collide = false, shadow = false, name = "LifeRing" }) end
	room("HighTide", 11, 16.5, hex("#31667E"), 3, U.art.status("High Tide: booked", { { "Meeting: who took the marker?", K.red }, { "Next: marker found, now what", C.yellow } }), {})
end

------------------------------------------------------------------ First Level Support
do
	local g = G.Support
	-- wall colours: sage field on the left, sun field on the right
	B(g, O, { 0.02, RH, 9.6 }, { -7.915, RH / 2, 12.2 }, MINT, FLAT)
	-- the big ticket board
	do
		local at = cf(-7.84, 2.05, 12.4, 90)
		B(g, at, { 4.9, 2.7, 0.05 }, { 0, 0, -0.03 }, hex("#C79E70"), WOOD)
		local art = { { 0, 0, 1, 1, bg = hex("#1D2B33") }, { 0, 0, 1, 0.12, bg = SAGE }, { 0.02, 0.02, 0.5, 0.08, text = "Tickets today", color = K.white, align = "Left" }, { 0.68, 0.02, 0.3, 0.08, text = "Mood: sunny", color = SUN } }
		local cols = {
			{ "New", K.red, { "Mouse walked off", "Screen is too honest", "Printer sings", "Lost: one Enter key" } },
			{ "On the phone", SUN, { "Is it plugged in?", "Which button?", "The other button" } },
			{ "Waiting", SKY, { "Restarting since 9", "User at the Jause" } },
			{ "Solved", hex("#3BC47A"), { "It was the cable", "It was Monday", "Turned it on", "Nobody knows why" } },
		}
		for c, col in cols do
			local x = 0.015 + (c - 1) * 0.246
			table.insert(art, { x, 0.15, 0.232, 0.075, bg = col[2], corner = 0.2 }) table.insert(art, { x + 0.01, 0.16, 0.21, 0.055, text = col[1], color = c == 2 and INK or K.white })
			for i, t in col[3] do
				local y = 0.25 + (i - 1) * 0.18
				table.insert(art, { x, y, 0.232, 0.16, bg = hex("#F6F1E6"), corner = 0.08 }) table.insert(art, { x, y, 0.012, 0.16, bg = col[2] }) table.insert(art, { x + 0.02, y + 0.015, 0.2, 0.06, text = t, color = INK, align = "Left" }) table.insert(art, { x + 0.02, y + 0.09, 0.12, 0.04, text = "#" .. 1000 + c * 97 + i * 13, color = K.grey, align = "Left", bold = false }) table.insert(art, { x + 0.195, y + 0.1, 0.025, 0.045, bg = i % 2 == 0 and CORAL or TEAL, corner = 0.5 })
			end
		end
		U.screen(at, g, 4.7, 2.5, art)
		F.sign(cf(-7.88, 3.72, 12.4, 90), g, { w = 4.2, h = 0.42, text = "Every ticket is a person.", bg = MINT, color = hex("#3E6B4B"), depth = 0.012 })
	end
	-- status traffic light
	do
		local T = cf(-7.72, 0, 9.05, 90)
		Cyl(g, T, 0.4, 0.04, { 0, 0.02, 0 }, INK, FLAT) Cyl(g, T, 0.07, 1.35, { 0, 0.68, 0 }, INK, METAL) B(g, T, { 0.42, 1.2, 0.26 }, { 0, 1.9, 0 }, INK, { shadow = true, collide = false })
		for i, col in { K.red, C.yellow, hex("#3BE07A") } do
			local at = T * cf(0, 2.28 - (i - 1) * 0.37, 0.14, 0, 90)
			Cyl(g, at, 0.29, 0.03, { 0, 0, 0 }, i == 3 and col or col:Lerp(INK, 0.72), i == 3 and NEON or FLAT) B(g, T, { 0.32, 0.03, 0.12 }, { 0, 2.44 - (i - 1) * 0.37, 0.18 }, INK, FLAT)
		end
		F.sign(T * cf(0, 1.12, 0.05), g, { w = 0.62, h = 0.24, text = "Green: all calm. Do not say it out loud.", bg = SUN, color = INK, depth = 0.02 })
	end
	-- desk islands: two and two, face to face, felt screen between them
	local tops = { SUN, TEAL, CORAL, SAGE }
	for i, x in { -4.4, 1.2, 10.6 } do
		local tone = ({ SAGE, SUN, SKY })[i]
		B(g, O, { 4.6, 0.012, 4.5 }, { x, 0.006, 14.6 }, ({ hex("#B9CDBB"), hex("#EBD9A8"), hex("#BCD5DF") })[i], CLOTH) B(g, O, { 4.3, 0.014, 4.2 }, { x, 0.007, 14.6 }, ({ hex("#A9C1AD"), hex("#E3CC90"), hex("#A8C7D4") })[i], CLOTH)
		B(g, O, { 3.5, 0.5, 0.04 }, { x, 1.02, 14.6 }, tone, CLOTH) for _, q in { -1.7, 0, 1.7 } do B(g, O, { 0.04, 0.6, 0.06 }, { x + q, 0.97, 14.6 }, C.oak, WOOD) end
		for k = 0, 3 do
			local q, front = k % 2 == 0 and -0.86 or 0.86, k < 2
			F.officeDesk(cf(x + q, 0, 14.6 + (front and 0.43 or -0.43), front and 0 or 180), g, { w = 1.66, monitors = 2, style = k + i, accent = tops[(k + i) % 4 + 1], mug = tops[(k * 3 + i) % 4 + 1], chair = k % 2 == 0 and hex("#5F7480") or SAGE, plant = k == 1, drawers = false, chairTurn = k * 9 - 12 })
		end
		F.sign(cf(x, 3.1, 14.6), g, { w = 1.7, h = 0.34, text = ({ "Island of Patience", "Island of Restarts", "Island of Lost Cables" })[i], bg = tone, color = i == 1 and K.white or INK, depth = 0.05 }) F.sign(cf(x, 3.1, 14.59, 180), g, { w = 1.7, h = 0.34, text = ({ "Island of Patience", "Island of Restarts", "Island of Lost Cables" })[i], bg = tone, color = i == 1 and K.white or INK, depth = 0.05 })
		for _, q in { -0.7, 0.7 } do Cyl(g, O, 0.01, RH - 3.25, { x + q, (RH + 3.25) / 2, 14.6 }, K.dark, FLAT) end
	end
	-- the most important poster of the house
	F.poster(cf(-7.9, 1.95, 7.55, 90), g, { w = 1.3, h = 1.9, title = "Have you tried turning it off and on again?", bg = K.red:Lerp(K.dark, 0.05), art = { { 0.32, 0.55, 0.36, 0.25, bg = K.white, corner = 0.5 }, { 0.38, 0.59, 0.24, 0.17, bg = K.red:Lerp(K.dark, 0.05), corner = 0.5 }, { 0.46, 0.52, 0.08, 0.15, bg = K.red:Lerp(K.dark, 0.05) }, { 0.48, 0.53, 0.04, 0.13, bg = K.white } }, sub = "Yes, also the coffee machine." })
	-- quiet phone boxes at the window
	for i, col in { SUN, TEAL, CORAL } do
		local Q = cf(12.7 + (i - 1) * 1.45, 0, 18.1, 180)
		B(g, Q, { 1.2, 0.08, 1.1 }, { 0, 0.04, 0 }, INK, FLAT) B(g, Q, { 1.24, 0.12, 1.14 }, { 0, 2.3, 0 }, col, { shadow = true, collide = false }) for _, s in { -1, 1 } do B(g, Q, { 0.08, 2.2, 1.1 }, { s * 0.57, 1.14, 0 }, col, { shadow = true }) B(g, Q, { 0.02, 2.1, 1.0 }, { s * 0.52, 1.14, 0 }, hex("#5B6770"), CLOTH) end
		B(g, Q, { 1.06, 2.16, 0.03 }, { 0, 1.16, -0.5 }, K.glass, { material = "Glass", t = 0.75, shadow = false }) B(g, Q, { 1.06, 2.14, 0.03 }, { 0, 1.15, 0.5 }, K.glass, { material = "Glass", t = 0.82, shadow = false }) Cyl(g, Q, 0.03, 0.5, { 0.4, 1.1, 0.54 }, C.steel, METAL)
		B(g, Q, { 1.02, 0.05, 0.36 }, { 0, 0.95, -0.3 }, C.oak, WOOD) phone(g, Q * cf(-0.2, 0.975, -0.28), INK, i == 2) Cyl(g, Q, 0.34, 0.5, { 0.05, 0.33, 0.12 }, col:Lerp(K.white, 0.3), CLOTH) B(g, Q, { 0.9, 0.02, 0.7 }, { 0, 2.235, 0 }, WARM, NEON)
		F.sign(Q * cf(0, 2.3, 0.58), g, { w = 0.9, h = 0.1, text = ({ "Quiet box", "Very quiet box", "Box for sighing" })[i], bg = col, color = i == 1 and INK or K.white, depth = 0.01 })
	end
	-- window line: low bench, cushions, plants
	B(g, O, { 13.6, 0.4, 0.5 }, { -0.9, 0.2, 18.6 }, C.oak, { material = "Wood", shadow = true })
	for i = 0, 6 do B(g, O, { 1.1, 0.09, 0.46 }, { -6.6 + i * 1.95, 0.445, 18.6 }, ({ SAGE, SUN, SKY, CORAL })[i % 4 + 1], CLOTH) end
	for i, x in { -5.65, 0.2, 4.1 } do F.plant(cf(x, 0.4, 18.62), g, { kind = i == 2 and "snake" or "small", h = i == 2 and 0.9 or 0.45, pot = K.white }) end
	F.plant(cf(6.9, 0, 18.3), g, { kind = "palm", h = 2.5, pot = hex("#C2703D") }) F.plant(cf(17.4, 0, 18.2), g, { kind = "ficus", h = 2.1 }) F.plant(cf(9.4, 0, 18.3), g, { kind = "ficus", h = 1.9, pot = SAGE }) F.plant(cf(-7.45, 0, 6.5), g, { kind = "snake", h = 1.1, pot = SUN })
	-- coffee: machine, and the shelf of lost mugs
	do
		local Q = cf(-7.9, 0, 16.4, 90)
		B(g, Q, { 2.6, 0.9, 0.55 }, { 0, 0.45, 0.29 }, CREAM, { shadow = true }) B(g, Q, { 2.66, 0.04, 0.6 }, { 0, 0.92, 0.3 }, C.oak, { material = "Wood", shadow = true }) for i = 0, 3 do B(g, Q, { 0.6, 0.76, 0.02 }, { -0.96 + i * 0.64, 0.46, 0.57 }, i % 2 == 0 and SAGE or MINT, FLAT) B(g, Q, { 0.2, 0.016, 0.03 }, { -0.96 + i * 0.64, 0.78, 0.585 }, C.steel, METAL) end
		F.coffeeMachine(Q * cf(-0.75, 0.94, 0.31), g) F.cheapBeans(Q * cf(-0.2, 0.94, 0.25, 10), g)
		for _, y in { 1.72, 2.06, 2.4 } do B(g, Q, { 1.5, 0.03, 0.2 }, { 0.5, y, 0.12 }, C.oak, WOOD) end
		for i = 0, 14 do F.mug(Q * cf(-0.08 + (i % 5) * 0.29, 1.735 + i // 5 * 0.34, 0.12, i * 50), g, ({ K.red, SUN, TEAL, K.white, CORAL, SAGE })[i * 5 % 6 + 1]) end
		F.sign(Q * cf(0.5, 2.62, 0.05), g, { w = 1.5, h = 0.2, text = "Mugs. Owners unknown.", bg = SUN, color = INK, depth = 0.02 }) for i = 0, 2 do F.mug(Q * cf(0.3 + i * 0.22, 0.94, 0.35 - i % 2 * 0.1, i * 70), g, ({ K.white, CORAL, TEAL })[i + 1]) end
	end
	F.recycling(cf(-7.55, 0, 18.0, 90), g) F.extinguisher(cf(19.3, 0, 6.09), g)
	F.whiteboard(cf(14.6, 1.75, 6.09), g, 1.9, 1.2, { { 0.05, 0.07, 0.8, 0.13, text = "Bingo of the week", align = "Left", color = K.red }, { 0.06, 0.27, 0.27, 0.18, bg = MINT }, { 0.365, 0.27, 0.27, 0.18, bg = MINT }, { 0.67, 0.27, 0.27, 0.18, bg = SUN }, { 0.06, 0.5, 0.27, 0.18, bg = SUN }, { 0.365, 0.5, 0.27, 0.18, bg = MINT }, { 0.67, 0.5, 0.27, 0.18, bg = MINT }, { 0.07, 0.31, 0.25, 0.1, text = "I did nothing", bold = false }, { 0.375, 0.31, 0.25, 0.1, text = "It was like that", bold = false }, { 0.68, 0.31, 0.25, 0.1, text = "Just quickly...", bold = false }, { 0.07, 0.54, 0.25, 0.1, text = "Caps Lock", bold = false }, { 0.375, 0.54, 0.25, 0.1, text = "No cable", bold = false }, { 0.68, 0.54, 0.25, 0.1, text = "Oh. It works.", bold = false }, { 0.05, 0.76, 0.9, 0.12, text = "Full row = cake", align = "Left" } })
end

------------------------------------------------------------------ exam: the red phone under a glass dome
do
	local g = kit.group("MondayMorning", G.Support)
	local Q = cf(6.4, 0, 14.9, 180)
	Cyl(g, Q, 2.4, 0.012, { 0, 0.006, 0 }, hex("#C8504A"), CLOTH) Cyl(g, Q, 2.1, 0.016, { 0, 0.008, 0 }, hex("#D9685C"), CLOTH)
	Cyl(g, Q, 0.8, 0.12, { 0, 0.07, 0 }, INK, { shadow = true, collide = false }) Cyl(g, Q, 0.6, 0.86, { 0, 0.52, 0 }, CREAM, { material = "Marble", shadow = true }) Cyl(g, Q, 0.78, 0.08, { 0, 0.98, 0 }, INK, { shadow = true, collide = false }) Cyl(g, Q, 0.8, 0.02, { 0, 1.0, 0 }, hex("#D9A53A"), METAL) Cyl(g, Q, 0.62, 0.05, { 0, 1.045, 0 }, hex("#7A1530"), CLOTH)
	B(g, Q, { 0.34, 0.13, 0.28 }, { 0, 1.13, 0 }, K.red, { collide = false, shadow = true, rx = 8 }) Cyl(g, Q * cf(0, 1.18, 0.09, 0, 24), 0.17, 0.02, { 0, 0, 0 }, K.white, FLAT) Cyl(g, Q * cf(0, 1.187, 0.093, 0, 24), 0.07, 0.022, { 0, 0, 0 }, K.red, FLAT)
	B(g, Q, { 0.42, 0.055, 0.08 }, { 0, 1.27, -0.05 }, K.red, FLAT) for _, s in { -1, 1 } do B(g, Q, { 0.1, 0.08, 0.12 }, { s * 0.17, 1.235, -0.05 }, K.red, FLAT) end U.led(g, Q, { 0.05, 0.03, 0.05 }, { 0, 1.22, -0.03 }, hex("#FFD9D9"), 3)
	F.oval(g, Q, { 0.72, 0.92, 0.72 }, { 0, 1.2, 0 }, K.glass, { material = "Glass", t = 0.78 }) F.ball(g, Q, 0.07, { 0, 1.69, 0 }, hex("#D9A53A"), METAL)
	F.sign(Q * cf(0, 0.62, 0.31), g, { w = 0.62, h = 0.3, text = "Monday Morning. Lift only when ready.", bg = INK, color = SUN, depth = 0.03 })
	S.spot(6.4, 13.2, 6.4, 1.1, 14.9, 6, 3, { y = 3.5, ceiling = RH, angle = 34, big = 1.4 })
end

------------------------------------------------------------------ station Hot Phones
do
	local g = kit.group("HotPhonesSet", G.Support)
	local at = cf(19.835, 0, 12.4, -90) -- on the wall, local X = +z, +Z into the room
	B(g, at, { 12.6, RH, 0.03 }, { 0, RH / 2, 0 }, SUN, FLAT) B(g, at, { 7.3, 3.8, 0.02 }, { 0, 2.0, 0.025 }, hex("#FBE7B4"), FLAT)
	bubble(g, at * cf(-4.5, 3.45, 0.03), 0.95, TEAL, "Hello?") bubble(g, at * cf(4.45, 3.5, 0.03), 1.05, CORAL, "One moment!") bubble(g, at * cf(5.55, 2.9, 0.03), 0.5, K.white) bubble(g, at * cf(-5.5, 2.9, 0.03), 0.6, K.white)
	F.sign(at * cf(0, 4.0, 0.05), g, { w = 4.6, h = 0.26, text = "It rings. That is the good part.", bg = SUN, color = INK, depth = 0.01 })
	for _, s in { -1, 1 } do -- shelves full of phones, a warning lamp on top
		local Q = at * cf(s * 4.55, 0, 0.32)
		for _, x in { -0.55, 0.55 } do B(g, Q, { 0.05, 2.35, 0.36 }, { x, 1.18, 0 }, C.oak, WOOD) end
		for k = 0, 4 do B(g, Q, { 1.1, 0.04, 0.36 }, { 0, 0.12 + k * 0.54, 0 }, C.oak, WOOD) end B(g, Q, { 1.15, 2.35, 0.36 }, { 0, 1.18, 0 }, K.white, { t = 1, shadow = false })
		for k = 0, 7 do phone(g, Q * cf(-0.27 + (k % 2) * 0.54, 0.14 + k // 2 * 0.54, 0.02, (k * 37 % 30) - 15), ({ K.red, TEAL, INK, CORAL, K.white, SAGE })[(k * 5 + s) % 6 + 1], k % 3 == 0) end
		Cyl(g, Q, 0.2, 0.05, { 0, 2.32, 0 }, INK, FLAT) Cyl(g, Q, 0.15, 0.2, { 0, 2.44, 0 }, s == 1 and K.red or C.yellow, NEON)
		F.sign(Q * cf(0, 2.56, 0) * cf(0, 0.06, 0.02), g, { w = 0.9, h = 0.16, text = s == 1 and "Phones that ring" or "Phones that rang", bg = INK, color = K.white, depth = 0.02 })
	end
	for i = 0, 11 do B(g, at, { 0.5, 0.012, 0.14 }, { -3.6 + i * 0.655, 0.008, 0.75 }, i % 2 == 0 and TEAL or CORAL, FLAT) end
	S.spot(16.4, 10.4, 19.6, 2, 11, 8, 2.2, { y = 3.9, ceiling = RH, angle = 80, color = hex("#FFF3E2") }) S.spot(16.4, 14.4, 19.6, 2, 13.8, 8, 2.2, { y = 3.9, ceiling = RH, angle = 80, color = hex("#FFF3E2") })
end

------------------------------------------------------------------ station Clear Line: telephone lab, old on the left, new on the right
do
	local g = kit.group("ClearLineSet", G.Support)
	local brass, wal = hex("#C99A3C"), C.walnut
	B(g, O, { 7.2, RH - 0.05, 0.02 }, { 1.2, RH / 2, 6.085 }, hex("#3E5B57"), FLAT) B(g, O, { 7.2, 0.9, 0.04 }, { 1.2, 0.5, 6.09 }, wal, WOOD) B(g, O, { 7.2, 0.04, 0.07 }, { 1.2, 0.96, 6.1 }, brass, METAL)
	F.sign(cf(1.2, 3.75, 6.12), g, { w = 3.6, h = 0.34, text = "Telephone lab, since the first Hello", bg = hex("#3E5B57"), color = hex("#F0D9A0"), depth = 0.012 })
	-- old switchboard with cords
	local Q = cf(-1.75, 0, 6.5, 18)
	B(g, Q, { 0.9, 0.95, 0.6 }, { 0, 0.475, 0 }, wal, { material = "Wood", shadow = true }) B(g, Q, { 0.9, 1.15, 0.3 }, { 0, 1.5, -0.14 }, wal, { material = "Wood", shadow = true }) B(g, Q, { 0.98, 0.07, 0.4 }, { 0, 2.1, -0.12 }, wal:Lerp(K.dark, 0.2), WOOD)
	local face = B(g, Q, { 0.78, 0.86, 0.02 }, { 0, 1.52, 0.02 }, hex("#2A211B"), FLAT)
	local it = { { 0, 0, 1, 1, bg = hex("#2A211B") } } for r = 0, 5 do for c = 0, 7 do table.insert(it, { 0.05 + c * 0.115, 0.05 + r * 0.155, 0.075, 0.075, bg = brass, corner = 0.5 }) table.insert(it, { 0.07 + c * 0.115, 0.068 + r * 0.155, 0.036, 0.036, bg = hex("#0E0C0A"), corner = 0.5 }) end end F.draw(face, "Back", it)
	local pen = R.on(g, Q)
	for i, c in { K.red, SUN, TEAL, K.red, SUN } do local x = -0.3 + i * 0.1 pen.tube("Cord", { { x, 0.97, 0.18 }, { x + 0.05, 1.12, 0.24 }, { x * 1.3 - 0.04, 1.3 + (i * 3 % 4) * 0.12, 0.05 } }, 0.02, c, "Fabric", 2) Cyl(g, Q, 0.04, 0.07, { x, 0.98, 0.18 }, brass, METAL) end
	for i = 0, 3 do U.led(g, Q, { 0.03, 0.03, 0.02 }, { -0.27 + i * 0.18, 2.02, 0.02 }, hex("#FFC86A"), 0.5 + i * 0.35) end
	oldPhone(g, Q * cf(0, 2.135, -0.1), INK)
	-- wall phones above the panel
	for i, x in { -1.35, 3.85 } do B(g, O, { 0.26, 0.42, 0.14 }, { x, 2.75, 6.17 }, i == 1 and wal or K.white, { collide = false, shadow = false, material = i == 1 and "Wood" or nil }) for _, s in { -1, 1 } do F.ball(g, O, 0.07, { x + s * 0.06, 2.88, 6.25 }, brass, METAL) end Cyl(g, cf(x, 2.7, 6.26, 0, 90), 0.09, 0.06, { 0, 0, 0 }, brass, METAL) Cyl(g, O, 0.05, 0.24, { x - 0.17, 2.72, 6.2 }, INK, FLAT) end
	-- new side: rack of oscilloscopes with green waves
	local N = cf(4.02, 0, 6.52, -14)
	B(g, N, { 0.78, 2.1, 0.55 }, { 0, 1.05, 0 }, hex("#D9DEE2"), { shadow = true }) B(g, N, { 0.82, 0.05, 0.6 }, { 0, 2.12, 0 }, TEAL, FLAT)
	for i = 0, 3 do
		local y = 1.8 - i * 0.43
		B(g, N, { 0.7, 0.38, 0.03 }, { 0, y, 0.28 }, hex("#4B5660"), FLAT) local s = B(g, N, { 0.4, 0.28, 0.012 }, { -0.12, y, 0.3 }, hex("#06140D"), { collide = false, shadow = false, name = "Screen" })
		local w = { { 0, 0, 1, 1, bg = hex("#06140D") } } for k = 1, 5 do table.insert(w, { k / 6, 0, 0.006, 1, bg = hex("#123A26") }) end table.insert(w, { 0, 0.5, 1, 0.01, bg = hex("#123A26") })
		for k = 0, 31 do table.insert(w, { k / 32, 0.47 - 0.32 * math.sin(k * (0.35 + i * 0.22)) * (i == 2 and math.cos(k * 0.2) or 1), 0.036, 0.07, bg = i == 3 and hex("#FFC86A") or hex("#5CF29B"), corner = 0.5 }) end
		F.draw(s, "Back", w, true, 160)
		for k = 0, 3 do Cyl(g, N * cf(0.17 + (k % 2) * 0.12, y + 0.07 - k // 2 * 0.14, 0.31, 0, 90), 0.07, 0.03, { 0, 0, 0 }, k == i % 4 and K.red or hex("#D9DEE2"), FLAT) end
	end
	-- telephone pole with a wire across the top
	for _, x in { -2.32, 4.7 } do B(g, O, { 0.12, 3.5, 0.12 }, { x, 1.75, 6.2 }, hex("#6E5A45"), { material = "Wood", collide = false, shadow = false }) B(g, O, { 0.62, 0.09, 0.09 }, { x, 3.4, 6.22 }, hex("#6E5A45"), WOOD) for _, s in { -1, 1 } do Cyl(g, O, 0.07, 0.11, { x + s * 0.24, 3.5, 6.22 }, hex("#9FD8C8"), { collide = false, shadow = false, material = "Glass", t = 0.2 }) end end
	for _, s in { -1, 1 } do R.on(g, O).tube("Wire", { { -2.32 + s * 0.24, 3.55, 6.22 }, { 1.2, 3.42, 6.2 }, { 4.7 + s * 0.24, 3.55, 6.22 } }, 0.014, INK, "SmoothPlastic", 4) end
	S.spot(1.2, 9.4, 1.2, 1.9, 6.4, 6, 2.2, { y = 3.95, ceiling = RH, angle = 80, color = hex("#FFF0D8") })
end

------------------------------------------------------------------ station Remote Rescue: map of the valley, remote desks left and right
do
	local g = kit.group("RemoteRescueSet", G.Support)
	local blue = hex("#4FA8D8")
	B(g, O, { 8.3, RH - 0.05, 0.02 }, { 9.45, RH / 2, 6.085 }, hex("#2C5C74"), FLAT)
	local map = B(g, O, { 5.9, 3.3, 0.03 }, { 9.2, 1.95, 6.11 }, hex("#121C28"), { collide = false, shadow = false, name = "Map" }) U.mapScreen(map)
	for _, y in { 0.27, 3.63 } do B(g, O, { 6.04, 0.06, 0.05 }, { 9.2, y, 6.12 }, C.oak, WOOD) end for _, x in { 6.21, 12.19 } do B(g, O, { 0.06, 3.36, 0.05 }, { x, 1.95, 6.12 }, C.oak, WOOD) end
	F.sign(cf(9.2, 3.9, 6.11), g, { w = 4.6, h = 0.32, text = "We fix it from here. Shoes optional.", bg = hex("#2C5C74"), color = K.white, depth = 0.012 })
	for _, s in { -1, 1 } do
		local Q = cf(9.2 + s * 3.42, 0, 6.75, s * -24)
		B(g, Q, { 0.95, 0.72, 0.55 }, { 0, 0.36, 0 }, CREAM, { shadow = true }) B(g, Q, { 1.05, 0.05, 0.72 }, { 0, 0.745, 0.05 }, C.oak, { material = "Wood", shadow = true }) B(g, Q, { 0.9, 0.04, 0.02 }, { 0, 0.62, 0.285 }, blue, NEON)
		F.monitor(Q * cf(0, 0.77, -0.12), g, { w = 0.72, h = 0.42, art = s == -1 and U.art.status("Remote", { { "Tablet 4: hello", K.green }, { "Beacon: blinks back", C.yellow } }) or U.art.grid() })
		U.screen(Q * cf(0, 1.62, -0.14, 0, 6), g, 0.8, 0.46, s == -1 and U.art.wave(hex("#5CF29B")) or U.art.status("Far away", { { "Router: found", K.green }, { "User: lost", K.red } })) Cyl(g, Q, 0.05, 0.6, { 0, 1.4, -0.24 }, C.steel, METAL)
		-- joystick and big buttons
		B(g, Q, { 0.24, 0.05, 0.2 }, { s * 0.3, 0.795, 0.25 }, INK, FLAT) Cyl(g, Q, 0.03, 0.14, { s * 0.3, 0.88, 0.25 }, C.steel, METAL) F.ball(g, Q, 0.07, { s * 0.3, 0.96, 0.25 }, K.red, FLAT)
		for k = 0, 2 do Cyl(g, Q, 0.07, 0.03, { s * -0.1 - k * s * 0.12, 0.785, 0.28 }, ({ hex("#3BE07A"), C.yellow, blue })[k + 1], NEON) end
	end
	-- small satellite dish, points out of the window
	local D = cf(13.35, 0, 7.0, 0)
	Cyl(g, D, 0.05, 1.9, { 0.25, 0.95, -0.7 }, C.steel, METAL) F.oval(g, D * cf(0.25, 2.15, -0.62, 30, -35), { 0.85, 0.85, 0.16 }, { 0, 0, 0 }, K.white, { shadow = false }) R.on(g, D * cf(0.25, 2.15, -0.62, 30, -35)).rod("Arm", { 0, -0.3, 0.05 }, { 0, 0, 0.42 }, 0.03, C.steel, "Metal") F.ball(g, D * cf(0.25, 2.15, -0.62, 30, -35), 0.09, { 0, 0, 0.42 }, K.red, FLAT)
	S.spot(9.2, 9.6, 9.2, 1.9, 6.4, 7, 2.0, { y = 3.95, ceiling = RH, angle = 80, color = hex("#F2F8FF") })
end

------------------------------------------------------------------ Surfer Lounge
do
	local g = G.Lounge
	-- painted sea on the wall to the support room
	local seaAt = cf(-8.09, 0, 12.4, -90)
	local sea = B(g, seaAt, { 12.6, RH, 0.02 }, { 0, RH / 2, 0 }, hex("#BFE3EE"), FLAT)
	local art = { { 0, 0, 1, 1, bg = hex("#CDEAF2") }, { 0, 0.32, 1, 0.12, bg = hex("#FBE3B5") }, { 0.4, 0.14, 0.12, 0.36, bg = hex("#FFD36B"), corner = 0.5 } }
	for l = 0, 3 do
		local col = ({ hex("#7CC6D6"), hex("#4AA9BD"), hex("#2F8F9F"), hex("#E8D5A4") })[l + 1]
		table.insert(art, { 0, 0.5 + l * 0.13, 1, 0.5, bg = col })
		for i = 0, 15 do table.insert(art, { i / 15 - 0.05 + l * 0.015, 0.465 + l * 0.13 + (i + l) % 2 * 0.012, 0.08, 0.09, bg = col, corner = 0.5 }) if l < 3 and i % 3 == l then table.insert(art, { i / 15 - 0.03, 0.55 + l * 0.13, 0.07, 0.008, bg = K.white, corner = 0.5 }) end end
	end
	F.draw(sea, "Back", art)
	F.sign(seaAt * cf(-3.3, 3.2, 0.04), g, { w = 3.6, h = 0.62, text = "Surfer Lounge", bg = CORAL, color = K.white, depth = 0.05 }) F.sign(seaAt * cf(-3.3, 2.76, 0.04), g, { w = 3.0, h = 0.2, text = "Nearest sea: 300 km. Attitude: here.", bg = K.white, color = TEAL, depth = 0.04 })
	-- boardwalk from the door
	for i = 0, 11 do B(g, O, { 1.9, 0.03, 0.34 }, { -13, 0.016, 6.35 + i * 0.4 }, i % 3 == 0 and hex("#B98A5A") or hex("#C99C6B"), WOOD) end
	-- surfboards on the wall and in the sand
	B(g, seaAt, { 3.4, 0.08, 0.3 }, { 1.0, 0.25, 0.2 }, C.oak, WOOD) B(g, seaAt, { 3.4, 0.05, 0.1 }, { 1.0, 1.55, 0.07 }, C.oak, WOOD)
	for i, s in { { CORAL, K.white }, { SUN, TEAL }, { K.white, K.red }, { TEAL, SUN } } do surfboard(g, seaAt * cf(-0.3 + (i - 1) * 0.86, 0.28, 0.22, 0, -4), 2.0 + (i % 2) * 0.2, s[1], s[2]) end
	-- little beach in the corner with palms and the hammock
	local bx, bz = -17.4, 16.3
	F.oval(g, O, { 5.0, 0.12, 4.6 }, { bx, 0.0, bz }, hex("#F0DDAE"), { material = "Sand" }) F.oval(g, O, { 3.4, 0.2, 2.6 }, { bx - 0.4, 0.0, bz + 0.5 }, hex("#F5E5BC"), { material = "Sand" })
	local function palm(x, z, h, lean, seed)
		local p, rnd = R.on(g, cf(x, 0, z)), R.random(seed)
		p.tube("PalmTrunk", { { 0, -0.05, 0 }, { lean * 0.25, h * 0.4, 0 }, { lean, h, 0 } }, 0.17, hex("#A0794F"), "Wood", 3, { shadow = true, collide = true })
		for i = 0, 7 do
			local a = i * 0.785 + rnd(-0.1, 0.1)
			local cx, cz, up = math.cos(a), math.sin(a), 0.24 + (i % 3) * 0.1
			p.tube("PalmLeaf", { { lean, h, 0 }, { lean + cx * 0.5, h + up, cz * 0.5 }, { lean + cx * 1.0, h + up * 0.4, cz * 1.0 }, { lean + cx * 1.3, h - 0.35, cz * 1.3 } }, 0.05, hex("#4C8A43"), "Grass", 1)
			for k = 0, 2 do local q = 0.45 + k * 0.34 p.box("PalmBlade", { 0.4, 0.02, 0.34 - k * 0.05 }, { lean + cx * q, h + up * (1 - k * 0.36) - 0.02 - k * 0.05, cz * q }, i % 2 == 0 and hex("#5FA352") or hex("#4C8A43"), "Grass", { shadow = k == 1 }, { math.deg(-a), 0, -k * 22 }) end
		end
		for i = 0, 2 do F.ball(g, cf(x + lean, h - 0.1, z), 0.17, { math.cos(i * 2.1) * 0.13, 0, math.sin(i * 2.1) * 0.13 }, hex("#6B4A2B"), FLAT) end
	end
	palm(-19.0, 15.2, 2.9, 0.25, 4) palm(-15.6, 17.8, 3.1, -0.2, 9)
	do -- hammock between the palms
		local a, b = { -18.85, 1.45, 15.35 }, { -15.7, 1.5, 17.78 }
		local p = R.on(g, O)
		local dx, dz = b[1] - a[1], b[3] - a[3]
		local turn = math.deg(math.atan2(-dz, dx))
		local function at(t) return a[1] + dx * t, 1.45 - 0.75 * math.sin(math.pi * t), a[3] + dz * t end
		for i = 0, 8 do
			local t = 0.2 + i * 0.075
			local x, y, z = at(t)
			B(g, cf(x, y, z, turn, 0, math.deg(math.atan2(-0.75 * math.pi * math.cos(math.pi * t), math.sqrt(dx * dx + dz * dz)))), { 0.31, 0.03, 0.86 - math.abs(i - 4) * 0.05 }, { 0, 0, 0 }, ({ K.red, K.white, SUN })[i % 3 + 1], { material = "Fabric", collide = false, shadow = true })
		end
		for _, e in { { a, 0.18 }, { b, 0.82 } } do local x, y, z = at(e[2]) for _, s in { -1, 0, 1 } do p.rod("Rope", { e[1][1], e[1][2], e[1][3] }, { x + s * dz * 0.09, y + 0.02, z - s * dx * 0.09 }, 0.018, hex("#EDE3CC"), "Fabric") end end
		F.oval(g, cf(-18.0, 1.0, 15.96, turn), { 0.4, 0.16, 0.5 }, { 0, 0, 0 }, TEAL, { material = "Fabric", rz = -28 })
	end
	F.beachChair(cf(-17.9, 0.04, 13.7, -140), g) F.beachChair(cf(-19.0, 0, 12.3, -160), g) F.ball(g, O, 0.34, { -16.6, 0.2, 14.9 }, C.yellow, FLAT) F.oval(g, O, { 0.35, 0.1, 0.35 }, { -16.6, 0.2, 14.9 }, K.red)
	B(g, cf(-18.2, 0.1, 17.6), { 0.2, 0.18, 0.2 }, { 0, 0.05, 0 }, TEAL, FLAT) F.sign(cf(-19.0, 1.0, 17.9, 130, 0, -4), g, { w = 0.9, h = 0.34, text = "No swimming. It is carpet.", bg = K.white, color = K.red, depth = 0.03 }) Cyl(g, O, 0.05, 1.0, { -19.02, 0.5, 17.92 }, C.oak, WOOD)
	-- beach bar with a palm roof and fairy lights
	do
		local Q = cf(-18.35, 0, 8.6, 90)
		B(g, Q, { 3.2, 1.0, 0.5 }, { 0, 0.5, 0.3 }, hex("#B98A5A"), { material = "Wood", shadow = true }) for i = 0, 21 do Cyl(g, Q, 0.12, 0.98, { -1.53 + i * 0.146, 0.5, 0.56 }, i % 3 == 0 and hex("#C9A25A") or hex("#DDBB74"), WOOD) end B(g, Q, { 3.5, 0.06, 0.8 }, { 0, 1.05, 0.4 }, hex("#8A5F3C"), { material = "Wood", shadow = true })
		for _, s in { -1, 1 } do for _, z in { -1.0, 0.72 } do Cyl(g, Q, 0.09, 2.5, { s * 1.66, 1.25, z }, hex("#C9A25A"), { material = "Wood", shadow = false, collide = z > 0 }) end end
		for k = 0, 2 do for _, s in { -1, 1 } do B(g, Q, { 4.0 - k * 0.3, 0.07, 0.72 }, { 0, 2.52 + k * 0.2, -0.14 + s * (1.02 - k * 0.36) }, ({ hex("#C9A65E"), hex("#D9BA74"), hex("#E6CB8B") })[k + 1], { rx = s * 32, material = "Grass", collide = false, shadow = true }) end end B(g, Q, { 3.4, 0.12, 0.2 }, { 0, 3.02, -0.14 }, hex("#B99550"), { material = "Grass", collide = false, shadow = false })
		F.sign(Q * cf(0, 2.18, 0.78), g, { w = 2.3, h = 0.34, text = "Bar zum Router", bg = TEAL, color = K.white, glow = true, depth = 0.05 })
		for i = 0, 10 do F.ball(g, Q, 0.07, { -1.6 + i * 0.32, 2.02 - 0.16 * math.sin(i / 10 * math.pi * 2 % math.pi), 0.8 }, ({ hex("#FFD36B"), hex("#FF9C84"), hex("#9FE3D8") })[i % 3 + 1], NEON) end
		R.on(g, Q).tube("LightString", { { -1.66, 2.06, 0.79 }, { -0.8, 1.87, 0.79 }, { 0, 2.03, 0.79 }, { 0.8, 1.87, 0.79 }, { 1.66, 2.06, 0.79 } }, 0.016, INK, "SmoothPlastic", 3)
		-- shelf, bottles, coconuts, juice
		B(g, Q, { 3.0, 1.5, 0.03 }, { 0, 1.35, -1.47 }, hex("#8A5F3C"), WOOD) for _, y in { 1.0, 1.5 } do B(g, Q, { 2.8, 0.04, 0.24 }, { 0, y, -1.35 }, C.oak, WOOD) end
		for i = 0, 11 do Cyl(g, Q, 0.08, 0.26, { -1.2 + (i % 6) * 0.48, 1.15 + i // 6 * 0.5, -1.35 }, ({ CORAL, SUN, TEAL, K.white, hex("#6E9B5A") })[i * 3 % 5 + 1], { collide = false, shadow = false, material = "Glass", t = 0.15 }) Cyl(g, Q, 0.035, 0.1, { -1.2 + (i % 6) * 0.48, 1.32 + i // 6 * 0.5, -1.35 }, INK, FLAT) end
		for i = 0, 2 do local x = -1.0 + i * 0.95 F.ball(g, Q, 0.17, { x, 1.16, 0.45 }, hex("#6B4A2B"), FLAT) Cyl(g, Q, 0.1, 0.02, { x, 1.235, 0.45 }, K.white, FLAT) Cyl(g, Q * cf(x + 0.03, 1.3, 0.45, 0, 0, -14), 0.014, 0.2, { 0, 0, 0 }, K.red, FLAT) F.barStool(Q * cf(x, 0, 1.2), g, ({ CORAL, SUN, TEAL })[i + 1]) end
		F.sign(Q * cf(1.3, 1.24, 0.35, -14, -12), g, { w = 0.42, h = 0.3, text = "Juice only. We have admin rights.", bg = INK, color = K.white, depth = 0.02 })
	end
	-- parasol, towels, sandcastle of old routers
	do
		local Q = cf(-14.9, 0, 11.4)
		Cyl(g, Q, 0.5, 0.1, { 0, 0.05, 0 }, K.white, FLAT) Cyl(g, Q, 0.05, 2.35, { 0, 1.2, 0 }, C.oak, { material = "Wood", shadow = false })
		for i = 0, 9 do B(g, cf(-14.9, 2.3, 11.4, i * 36), { 0.72, 0.025, 1.12 }, { 0, 0, 0.54 }, i % 2 == 0 and CORAL or K.white, { rx = 19, collide = false, shadow = true }) end F.ball(g, Q, 0.1, { 0, 2.42, 0 }, SUN, FLAT)
		for i, q in { { -14.2, 10.6, 24, TEAL }, { -15.8, 12.3, -30, SUN } } do local W = cf(q[1], 0, q[2], q[3]) B(g, W, { 0.8, 0.02, 1.75 }, { 0, 0.012, 0 }, q[4], CLOTH) for k = 0, 2 do B(g, W, { 0.8, 0.022, 0.12 }, { 0, 0.013, -0.7 + k * 0.7 }, K.white, CLOTH) end B(g, W, { 0.5, 0.1, 0.26 }, { 0, 0.07, -0.66 }, K.white, CLOTH) end
		local Z = cf(-13.7, 0, 12.6, 30)
		F.oval(g, Z, { 1.3, 0.16, 1.1 }, { 0, 0, 0 }, hex("#F0DDAE"), { material = "Sand" }) for _, q in { { -0.25, -0.2, 0.34 }, { 0.25, -0.2, 0.34 }, { -0.25, 0.22, 0.26 }, { 0.25, 0.22, 0.26 } } do Cyl(g, Z, 0.2, q[3], { q[1], q[3] / 2, q[2] }, hex("#E3C98F"), { material = "Sand", collide = false, shadow = false }) end
		B(g, Z, { 0.4, 0.2, 0.34 }, { 0, 0.1, 0 }, hex("#E3C98F"), { material = "Sand", collide = false, shadow = false }) B(g, Z, { 0.34, 0.05, 0.22 }, { 0, 0.225, 0 }, INK, FLAT) for _, s in { -1, 1 } do B(g, Z, { 0.014, 0.24, 0.014 }, { s * 0.13, 0.36, -0.08 }, INK, FLAT) end U.led(g, Z, { 0.02, 0.012, 0.01 }, { 0.08, 0.23, 0.113 }, hex("#3BE07A"), 1.4)
	end
	-- table football
	do
		local Q = cf(-11.2, 0, 14.6, 90)
		for _, x in { -0.62, 0.62 } do for _, z in { -0.32, 0.32 } do B(g, Q, { 0.1, 0.78, 0.1 }, { x, 0.39, z }, INK, FLAT) end end
		B(g, Q, { 1.5, 0.24, 0.84 }, { 0, 0.82, 0 }, hex("#8A5F3C"), { material = "Wood", shadow = true }) B(g, Q, { 1.36, 0.012, 0.7 }, { 0, 0.942, 0 }, hex("#3E9A5B"), FLAT) B(g, Q, { 0.014, 0.014, 0.7 }, { 0, 0.944, 0 }, K.white, FLAT) for _, s in { -1, 1 } do B(g, Q, { 1.5, 0.1, 0.06 }, { 0, 0.98, s * 0.39 }, hex("#A87448"), WOOD) B(g, Q, { 0.06, 0.1, 0.84 }, { s * 0.72, 0.98, 0 }, hex("#A87448"), WOOD) end
		for i = 0, 5 do
			local x, side = -0.55 + i * 0.22, i % 2 == 0 and 1 or -1
			B(g, Q, { 0.02, 0.02, 1.2 }, { x, 1.04, side * 0.12 }, C.steel, METAL) Cyl(g, Q * cf(x, 1.04, side * 0.77, 0, 90), 0.045, 0.14, { 0, 0, 0 }, INK, FLAT)
			for k = -1, 1 do B(g, Q, { 0.03, 0.12, 0.045 }, { x, 1.0, k * 0.2 }, i % 2 == 0 and K.red or SKY, FLAT) F.ball(g, Q, 0.045, { x, 1.08, k * 0.2 }, hex("#F0C8A8"), FLAT) end
		end
		F.ball(g, Q, 0.04, { 0.1, 0.965, 0.08 }, K.white, FLAT)
		F.sign(cf(-8.11, 1.75, 15.75, -90), g, { w = 1.3, h = 0.42, text = "Support 7 : 7 HR", bg = INK, color = SUN, depth = 0.03 })
	end
	-- cushions on the window side, plants, lamps
	F.sofa(cf(-11.4, 0, 18.2, 180), g, { w = 2.4, color = TEAL }) F.pouf(cf(-12.6, 0, 16.8), g, 0.62, 0.4, SUN) F.pouf(cf(-13.5, 0, 17.3), g, 0.55, 0.36, CORAL) F.table(cf(-11.3, 0, 16.9), g, { w = 0.8, d = 0.8, h = 0.42, round = true }) F.mug(cf(-11.2, 0.42, 16.8), g, CORAL)
	F.plant(cf(-8.7, 0, 18.3), g, { kind = "monstera", h = 1.8, pot = SUN }) F.plant(cf(-19.3, 0, 6.6), g, { kind = "monstera", h = 1.4, pot = CORAL }) F.plant(cf(-8.6, 0, 6.6), g, { kind = "snake", h = 1.2, pot = TEAL })
	for i, q in { { -13.2, 9.4 }, { -15.4, 12.6 }, { -11.2, 12.2 }, { -13.6, 15.2 } } do -- woven lamps
		for k = 0, 3 do Cyl(g, O, ({ 0.4, 0.78, 0.7, 0.42 })[k + 1], 0.07, { q[1], 3.2 - k * 0.09, q[2] }, k % 2 == 0 and hex("#D9B577") or hex("#C49A58"), CLOTH) end Cyl(g, O, 0.34, 0.012, { q[1], 2.89, q[2] }, WARM, NEON) Cyl(g, O, 0.014, RH - 3.2, { q[1], (RH + 3.2) / 2, q[2] }, INK, FLAT)
		local p = B(g, O, { 0.3, 0.02, 0.3 }, { q[1], 2.86, q[2] }, WARM, { t = 1, collide = false, shadow = false }) kit.beam(p, { range = 7, brightness = 1.4, angle = 160, color = WARM })
	end
	S.fill(-14, 2.0, 12.5, 13, 1.15, hex("#FFE9C8"))
	F.poster(cf(-19.84, 1.8, 17.7, 90), g, { w = 0.9, h = 1.2, title = "Surfing the web counts.", bg = TEAL, art = { { 0.1, 0.72, 0.8, 0.05, bg = K.white, corner = 0.5 }, { 0.42, 0.52, 0.16, 0.26, bg = SUN, corner = 0.5 } } })
end

------------------------------------------------------------------ outside: valley, a few trees close to the house
do
	local g = require("../lib/outlook")(root, { base = -4.6, seed = 41 })
	for i, q in { { -16, 27, 1.5 }, { -5.5, 30, 1.8 }, { 7, 27.5, 1.4 }, { 17.5, 29, 1.7 } } do R.tree(cf(q[1], -4.6, q[2], i * 70), g, q[3], i % 2 == 0 and "light" or "oak", i * 7, 8) end
	B(g, O, { 70, 0.1, 4 }, { 0, -4.55, 36 }, hex("#B9B3A6"), FLAT) B(g, O, { 44, 0.9, 0.6 }, { 0, -4.3, 33 }, hex("#7FAE6C"), { material = "Grass", collide = false, shadow = false })
end

-- behind the house: a hill with pines, seen from HR and the meeting rooms
do
	local g = root:FindFirstChild("Outlook")
	for i = 0, 3 do F.oval(g, O, { 60, 16 + i % 2 * 7, 26 }, { -48 + i * 32, -6, -62 - i % 2 * 12 }, i % 2 == 0 and hex("#86AE6C") or hex("#6F9C64"), { material = "Grass" }) end
	for i = 0, 8 do R.pine(cf(-26 + i * 6.4 + i % 2 * 1.5, -4.6, -17 - (i * 5 % 4) * 4), g, 6.5 + (i * 3 % 4), i + 3) end
end

S.save("assets/maps/EF1First.rbxm", 6000)
