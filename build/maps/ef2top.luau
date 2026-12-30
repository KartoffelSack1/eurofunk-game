-- EF2, top floor. Run in the project folder: lune run build/maps/ef2top.luau
-- Meters, origin = lift door, +X right, +Z into the floor (towards the window front and the sun), floor top y = 0.
-- S.save moves everything to x = 16000 studs. Plan:
--   z -2.4 .. 3.4   meeting rooms left and right of the lift lobby (x -5 .. 5)
--   z  3.4 .. 6     corridor from x -19.5 to 21, bridge door at the right end
--   z  6 .. 22      IT Solutions (x -26 .. -8) | Piazza (x -8 .. 8) | M-Sol studio (x 8 .. 30)
local kit = require("../lib/kit")
local F = require("../lib/furniture")
local Shell = require("../lib/shell")
local Text = require("../../src/shared/Text")
local logo = require("../lib/logo")
local U = require("../lib/studio")
local R = require("../lib/controlroom")
local roblox = kit.roblox
local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local cf, K, C, B, Cyl = kit.cf, kit.colors, F.colors, F.box, F.cyl
local hex = Color3.fromHex
local O = cf(0, 0, 0)
local FLAT = { collide = false, shadow = false }
local METAL = { collide = false, shadow = false, material = "Metal" }
local NEON = { collide = false, shadow = false, material = "Neon" }
local posters = Text.signs.posters

local root = kit.group("EF2Top", nil)
local S = Shell.new(root, { h = 3.2, wall = hex("#F1EDE6") })
local G = S.G
local H, PH, SH, IH = 3.2, 5.0, 5.0, 4.4 -- ceilings: normal, Piazza, studio, IT
local IN = 0.12 -- outer walls reach this far into the roof, so no sun leaks in
local WARM, DAY, COLD = Shell.WARM, Shell.DAY, Shell.COLD
local BLACK, NIGHT = hex("#15171B"), hex("#1E2126")

------------------------------------------------------------------ floors
do
	S.slab(-26.3, -2.7, 30.3, 22.3, -0.08, 0.5, hex("#8D9094"), "Concrete", { name = "Foundation" })
	S.slab(-19.6, -0.1, 21.1, 6, 0, 0.1, hex("#D3CEC5"), "Marble", { name = "LobbyFloor" })
	S.slab(-10.5, -2.4, -5, 3.4, 0.002, 0.1, hex("#59616C"), "Fabric")
	S.slab(5, -2.4, 21, 3.4, 0.002, 0.1, hex("#59616C"), "Fabric")
	S.slab(-8, 6, 8, 22, 0, 0.1, hex("#C9A67C"), "WoodPlanks", { name = "PiazzaFloor" })
	S.slab(8, 6, 30, 22, 0, 0.1, hex("#32363D"), "SmoothPlastic", { name = "StudioFloor" })
	S.slab(-26, 6, -8, 22, 0, 0.1, hex("#788592"), "SmoothPlastic", { name = "ITFloor" })
	S.slab(21, 3.4, 28, 6, 0, 0.1, hex("#8D9094"), "Concrete", { name = "BridgeFloor" })
end

------------------------------------------------------------------ walls
local OUT = 0.3
do
	local dark = { color = NIGHT, skirting = hex("#0F1114") }
	-- lobby and rooms at the back
	S.wall(-10.5, -2.4, 21, -2.4, { h = H + IN, t = OUT, inn = 1, ops = {
		{ at = -7.75, w = 3.6, kind = "window" }, { at = 8, w = 4.4, kind = "window", sill = 0.6 }, { at = 13.5, w = 3.4, kind = "window" }, { at = 18.5, w = 3.4, kind = "window" } } })
	S.wall(-5, 0, 5, 0, { h = H + IN })
	S.wall(-5, -2.4, -5, 3.4) S.wall(5, -2.4, 5, 3.4)
	S.wall(-10.5, -2.4, -10.5, 3.4)
	S.wall(11, -2.4, 11, 3.33) S.wall(16, -2.4, 16, 3.33) S.wall(21, -2.4, 21, 3.4)
	-- glass fronts of the meeting rooms
	S.glass(-10.5, 3.4, -5, 3.4, { ops = { { at = -5.85, w = 1, id = "Marco Polo", locked = true, hinge = 1 } } })
	S.glass(5, 3.4, 11, 3.4, { ops = { { at = 6.2, w = 1.1, id = "Humboldt", hinge = -1 } } })
	S.glass(11, 3.4, 16, 3.4, { ops = { { at = 11.9, w = 1, id = "Nansen", locked = true } } })
	S.glass(16, 3.4, 21, 3.4, { ops = { { at = 16.9, w = 1, id = "Earhart", locked = true } } })
	-- corridor left: closed doors
	S.wall(-19.5, 3.4, -10.5, 3.4, { ops = {
		{ at = -12.2, w = 1, kind = "door", id = "Toilet", locked = true, sign = Text.signs.rooms.Toilet, color = hex("#5F7480") },
		{ at = -17.6, w = 1, kind = "door", id = "Stairs", locked = true, sign = Text.signs.rooms.Stairs, color = hex("#5F7480") } } })
	S.wall(-19.5, 3.4, -19.5, 6, { h = H + IN, t = OUT, inn = -1, ops = { { at = 4.7, w = 1.6, kind = "window", sill = 0.4, top = 2.7, blind = 2 } } })
	-- corridor right: bridge door
	S.glass(21, 3.4, 21, 6, { ops = { { at = 4.7, w = 1.3, id = "Bridge to EF1", locked = true, side = 1 } }, post = 0.6 })
	-- upper part between the low corridor and the high Piazza
	kit.part({ name = "Wall", size = { 16.2, PH - H + 0.2, 0.2 }, cf = cf(0, (PH + H) / 2 - 0.05, 6), color = hex("#F1EDE6"), parent = G.Walls })
	-- Piazza left: coffee wall, then glass to IT Solutions
	S.wall(-8, 6, -8, 11.6, { h = PH + IN, color = hex("#E9E2D6") })
	S.glass(-8, 11.6, -8, 22, { h = IH, ops = { { at = 13.2, w = 1.2, id = "ITSol", access = "Department", hinge = 1, side = -1 } } })
	kit.part({ name = "Wall", size = { 0.2, PH - IH + 0.2, 10.4 }, cf = cf(-8, (PH + IH) / 2 + 0.1, 16.8), color = hex("#E9E2D6"), parent = G.Walls })
	-- Piazza right: the studio
	S.wall(8, 6, 8, 22, { h = PH + IN, t = 0.2, color = NIGHT, skirting = hex("#0F1114"), ops = {
		{ at = 10.5, w = 2, h = 2.4, kind = "door", id = "MSol", access = "Department", double = true, bar = true, color = hex("#24272D"), side = 1, readerX = 1.52, readerOut = 0.055 } } })
	S.wall(8, 6, 30, 6, { h = SH + IN, color = hex("#F1EDE6") })
	S.wall(30, 6, 30, 22, { h = SH + IN, t = OUT, color = NIGHT, skirting = dark.skirting })
	S.wall(8, 22, 30, 22, { h = SH + IN, t = OUT, color = NIGHT, skirting = dark.skirting })
	-- demo control room and fire station corner
	S.wall(21, 15.6, 21, 22, { h = SH + IN, color = NIGHT, skirting = dark.skirting })
	S.wall(15.3, 17.4, 15.3, 22, { h = SH + IN, color = NIGHT, skirting = dark.skirting })
	-- window front of the Piazza
	S.glass(-8, 22, 8, 22, { h = PH, frost = false, post = 2, rails = { 1.0, 3.4 }, t = 0.9 })
	-- IT Solutions
	S.wall(-26, 6, -26, 22, { h = IH + IN, color = hex("#C3CED8"), t = OUT, inn = -1, ops = { { at = 11, w = 4, kind = "window" } } })
	S.wall(-26, 22, -8, 22, { h = IH + IN, color = hex("#C3CED8"), t = OUT, inn = -1, ops = { { at = -22.9, w = 3.4, kind = "window" } } })
	S.wall(-26, 6, -19.5, 6, { h = IH + IN, color = hex("#C3CED8") })
	S.glass(-19.5, 6, -8, 6, { h = IH, frost = false })
	S.glass(-19.5, 10.6, -9.6, 10.6, { h = IH, frost = false, ops = { { at = -10.6, w = 1.1, id = "ColdAisle", hinge = -1, side = 1 } } })
	S.wall(-19.5, 6, -19.5, 10.6, { h = IH + IN, color = hex("#C3CED8") }) S.wall(-9.6, 6, -9.6, 10.6, { h = IH + IN, color = hex("#C3CED8") })
end

------------------------------------------------------------------ ceilings
do
	local r = G.Ceiling
	local function roof(x1, z1, x2, z2, y, color, material) return S.slab(x1, z1, x2, z2, y + 0.6, 0.6, color, material, { name = "Roof", parent = r, shadow = true }) end
	roof(-19.8, -2.7, 21.2, 6.1, H, hex("#F4F1EB"), "Plaster")
	roof(21.2, 3.2, 28, 5.92, H, hex("#8D9094"))
	roof(-26.3, 6.1, -8, 22.3, IH, hex("#42515F"), "Plaster")
	roof(8, 5.9, 30.3, 22.3, SH, hex("#101215"))
	-- Piazza: roof around the big roof light
	local W = hex("#F4F1EB")
	roof(-8.1, 5.9, 8.1, 9, PH, W, "Plaster") roof(-8.1, 16.4, 8.1, 22.3, PH, W, "Plaster") roof(-8.1, 9, -4, 16.4, PH, W, "Plaster") roof(4, 9, 8.1, 16.4, PH, W, "Plaster")
end

------------------------------------------------------------------ stations and anchors
S.station("WallBuilder", cf(28.9, 0, 11, -90), { w = 7.6, h = 3.6, y = 2.1, view = 5.6, eye = 1.8, stand = 3.4 })
S.station("SignalSwitcher", cf(25.3, 0, 21.6, 180), { w = 6, h = 3.2, y = 2, view = 5.2, eye = 1.8, stand = 3 })
S.station("StationDisplay", cf(11.8, 0, 21.55, 180), { w = 4.4, h = 2.5, y = 2, view = 4.4, eye = 1.8, stand = 2.8 })
S.station("RackRoute", cf(-22.75, 0, 6.65), { w = 5, h = 3.2, y = 1.95, view = 5, eye = 1.8, stand = 3 })
S.station("ServerTetris", cf(-25.3, 0, 17.6, 90), { w = 6, h = 3.4, y = 2, view = 5.4, eye = 1.8, stand = 3.2 })
S.station("PacketGate", cf(-16, 0, 21.3, 180), { w = 6.4, h = 3.4, y = 2, view = 5.6, eye = 1.8, stand = 3.3 })
do
	kit.anchor("Spawn", { Id = "EF2Top" }, cf(0, 0.1, 2.2, 180), G.Anchors)
	for i, q in { { 8.3, 0.25, 14 }, { -9.2, 0.25, 8.5 }, { 16.3, 0.49, 20.93 }, { -17.95, 0.47, 11.3 } } do kit.anchor("LostSpot", { Id = "EF2Top" .. i }, cf(q[1], q[2], q[3]), G.Anchors, { 0.5, 0.5, 0.5 }) end -- places of lost things
	S.way("Lift", 0, 1.5) S.interact("Lift", 0.98, 1.25, 0.25)
	S.way("MSol", 11.4, 10.3) S.interact("Talk:MSolLead", 12.4, 1.3, 9.1) S.npc("MSolLead", 12.7, 8.7, 140)
	S.npc("MSolMate1", 17.4, 8.1, 20) S.npc("MSolMate2", 20.6, 13.6, 120)
	S.way("ExamMSol", 18.15, 16.6) S.interact("Task:ExamMSol", 18.15, 1.3, 17.2)
	S.way("ITSol", -10.6, 17.2) S.interact("Talk:ITSolLead", -10.1, 1.3, 18.2) S.npc("ITSolLead", -9.95, 18.9, 10)
	S.npc("ITSolMate1", -21.2, 12.7, -35) S.npc("ITSolMate2", -18.9, 16.2, -60)
	S.way("ExamITSol", -12.35, 12.6) S.interact("Task:ExamITSol", -12.35, 1.3, 11.9)
	S.ambience("Lobby", -19.5, 0, 21, 6) S.ambience("Lobby", -8, 6, 8, 22, PH) S.ambience("Kitchen", -8, 6, -4, 11.6, PH - 0.5)
	S.ambience("Office", 8, 6, 30, 22, SH) S.ambience("Office", -26, 6, -8, 22, IH) S.ambience("Office", 5, -2.4, 21, 3.4)
end

------------------------------------------------------------------ lift lobby
local slats = U.slats
local function exitSign(at) U.exitSign(at, G.Lobby) end
do
	local g = G.Lobby
	S.tiles(-19.5, 0, 21, 6, 1.35, 1.2, { hex("#DAD5CC"), hex("#C8C3BA"), hex("#D6D0C6") }, 2, "Marble", 2)
	S.joints(-19.5, 0, 21, 6, 1.35, hex("#A5A098"))
	U.lift(cf(0, 0, 0.075), g, { floor = "3" })
	for _, s in { -1, 1 } do slats(g, cf(s * 3.1, 0, 0.076), 3.7, 0.09, 3.19, 0.13) end
	-- big floor sign: number and red bar
	local plate = B(g, O, { 1.5, 1.5, 0.03 }, { -3.1, 1.85, 0.16 }, hex("#22262C"), FLAT)
	F.draw(plate, "Back", { { 0, 0, 1, 1, bg = hex("#22262C") }, { 0, 0, 0.045, 1, bg = K.red }, { 0.58, 0.16, 0.36, 0.2, text = "EF2", color = K.red, align = "Left" }, { 0.12, 0.7, 0.8, 0.12, text = "Top floor", color = K.white, align = "Left" }, { 0.12, 0.83, 0.8, 0.09, text = "closest to heaven and WiFi", color = K.grey, align = "Left", bold = false } })
	F.sign(cf(-3.42, 2.12, 0.2), g, { w = 0.7, h = 0.85, text = "3", bg = hex("#22262C"), color = K.white, size = 1, depth = 0.012 })
	-- directory of the building
	local dir = B(g, cf(-4.9, 1.65, 1.7, 90), { 1.7, 1.9, 0.05 }, { 0, 0, 0 }, hex("#22262C"), { collide = false, shadow = false, name = "Directory" })
	local items = { { 0, 0, 1, 1, bg = hex("#22262C") }, { 0, 0, 1, 0.015, bg = K.red }, { 0.07, 0.05, 0.86, 0.1, text = "EF2  Where is what?", color = K.white, align = "Left" } }
	for i, r in { { "3", "Multimedia Solutions  >", true }, { "3", "< IT Solutions", true }, { "3", "Piazza, coffee, view", true }, { "2", "Developers (please whisper)" }, { "1", "Service, Academy" }, { "0", "Logistics, bikes" }, { "-1", "Archive of lost USB sticks" } } do
		local y = 0.19 + (i - 1) * 0.112
		if r[3] then table.insert(items, { 0.05, y, 0.9, 0.1, bg = hex("#343A43"), corner = 0.12 }) end
		table.insert(items, { 0.08, y + 0.02, 0.1, 0.06, text = r[1], color = r[3] and K.red or K.grey }) table.insert(items, { 0.22, y + 0.022, 0.7, 0.056, text = r[2], color = r[3] and K.white or hex("#A9B0B8"), align = "Left", bold = r[3] == true })
	end
	F.draw(dir, "Back", items)
	-- benches, plants
	for _, b in { { 4.5, 1.6, -90 }, { -4.45, 1.7, 90 } } do
		if b[1] > 0 then
			local Q = cf(b[1], 0, b[2], b[3])
			B(g, Q, { 1.9, 0.09, 0.5 }, { 0, 0.42, 0 }, C.oak, { material = "Wood", shadow = true }) B(g, Q, { 1.8, 0.05, 0.44 }, { 0, 0.485, 0 }, hex("#5F7480"), { material = "Fabric", collide = false })
			for _, x in { -0.75, 0.75 } do B(g, Q, { 0.06, 0.38, 0.44 }, { x, 0.19, 0 }, K.dark, { shadow = false }) end
		end
	end
	F.plant(cf(4.5, 0, 0.5), g, { kind = "monstera", h = 1.5, pot = K.dark }) F.plant(cf(-4.5, 0, 0.45), g, { kind = "snake", h = 1.2, pot = hex("#C2703D") })
	F.poster(cf(4.9, 1.75, 1.6, -90), g, { w = 0.9, h = 1.2, title = posters[1], bg = hex("#2F3A4A"), art = { { 0.3, 0.6, 0.3, 0.2, bg = K.white, corner = 0.15 }, { 0.58, 0.64, 0.12, 0.1, bg = K.white, corner = 0.5 }, { 0.36, 0.53, 0.03, 0.05, bg = K.grey }, { 0.47, 0.51, 0.03, 0.07, bg = K.grey } } })
	F.recycling(cf(4.55, 0, 3.05, -90), g)
	-- ring light over the lobby
	for i = 0, 23 do local q = cf(0, 2.95, 2.3, i * 15) B(G.Ceiling, q, { 0.36, 0.045, 0.06 }, { 0, 0, 1.3 }, DAY, NEON) B(G.Ceiling, q, { 0.37, 0.05, 0.075 }, { 0, 0.035, 1.3 }, hex("#2B3037"), FLAT) end
	for i = 0, 3 do Cyl(G.Ceiling, cf(0, 3.08, 2.3, 45 + i * 90) * cf(0, 0, 1.3), 0.01, 0.24, { 0, 0, 0 }, K.dark, FLAT) end
	local ring = B(G.Ceiling, O, { 2, 0.02, 2 }, { 0, 2.98, 2.3 }, DAY, { t = 1, collide = false, shadow = false, name = "LobbyLight" })
	kit.beam(ring, { range = 6.5, brightness = 2, angle = 160, color = DAY })
	S.fill(-2.2, 1.9, 3.2, 8, 0.9) S.fill(2.6, 1.9, 3.4, 8, 0.8)
	-- two spots on the wood wall
	S.spot(-3.1, 1.3, -3.1, 1.7, 0.1, 4, 2, { y = 3.05, ceiling = H, angle = 70 }) S.spot(3.1, 1.3, 3.1, 1.6, 0.1, nil, nil, { y = 3.05, ceiling = H })
	logo.full(cf(3.1, 1.95, 0.135), 0.62, g, { depth = 0.03 })
	-- "follow the red line": lift -> studio door, a grey-blue line leads to IT Solutions
	local function line(x1, z1, x2, z2, color)
		local dx, dz = x2 - x1, z2 - z1
		B(g, cf((x1 + x2) / 2, 0.005, (z1 + z2) / 2, math.deg(math.atan2(-dz, dx))), { math.sqrt(dx * dx + dz * dz) + 0.08, 0.01, 0.08 }, { 0, 0, 0 }, color, { collide = false, shadow = false, name = "GuideLine" })
	end
	line(0.3, 1.2, 0.3, 7.2, K.red) line(0.3, 7.2, 3.6, 10.5, K.red) line(3.6, 10.5, 7.8, 10.5, K.red)
	line(-0.3, 1.2, -0.3, 7.6, hex("#3F86B8")) line(-0.3, 7.6, -5.9, 13.2, hex("#3F86B8")) line(-5.9, 13.2, -7.85, 13.2, hex("#3F86B8"))
	exitSign(cf(-19.3, 2.85, 5.6, 90)) exitSign(cf(1.75, 2.85, 0.135))
end

------------------------------------------------------------------ corridor: lamps, posters, bridge
do
	local g = G.Corridor
	for _, x in { -17, -12.2, -7.4 } do S.lamp(x, 4.7, 4.4, 0, 7, 1.4, DAY, { w = 0.07 }) end
	for _, x in { 7.6, 12.6, 17.6 } do S.lamp(x, 4.7, 4.4, 0, 7, 1.4, DAY, { w = 0.07 }) end
	for x = -18.6, 20.4, 1.35 do if math.abs(x) > 5 then B(G.Ceiling, O, { 0.012, 0.006, 2.5 }, { x, H - 0.002, 4.7 }, hex("#B9B6B0"), FLAT) end end
	local function art(bg, list) return { bg = bg, art = list } end
	-- left: between the closed doors
	F.poster(cf(-15.9, 1.7, 3.495), g, { w = 0.85, h = 1.15, title = posters[6], bg = hex("#3E6660"), art = { { 0.2, 0.62, 0.6, 0.02, bg = K.red }, { 0.2, 0.68, 0.6, 0.02, bg = C.yellow }, { 0.2, 0.74, 0.6, 0.02, bg = C.sky }, { 0.3, 0.59, 0.12, 0.08, bg = K.white } } })
	F.poster(cf(-14.6, 1.7, 3.495), g, { w = 0.85, h = 1.15, title = posters[7], bg = hex("#8A5F3C"), art = { { 0.36, 0.56, 0.28, 0.3, bg = hex("#22262C"), corner = 0.1 }, { 0.42, 0.62, 0.16, 0.06, bg = K.red } } })
	F.extinguisher(cf(-13.6, 0, 3.49), g)
	-- right: gallery on the studio wall
	local bright = { hex("#2F3A4A"), K.red:Lerp(K.dark, 0.1), hex("#3E6660"), hex("#5F7480"), hex("#8A5F3C") }
	for i, p in { posters[3], posters[4], posters[5], posters[8], Text.benefits and Text.benefits.posters and Text.benefits.posters[1] or posters[2] } do
		local x = 9.4 + (i - 1) * 2.5
		F.poster(cf(x, 1.7, 5.9, 180), g, { w = 0.95, h = 1.3, title = p, bg = bright[i], art = { { 0.3, 0.56, 0.4, 0.06, bg = K.white }, { 0.36, 0.62, 0.28, 0.2, bg = K.white }, { 0.3, 0.82, 0.06, 0.08, bg = K.grey }, { 0.64, 0.82, 0.06, 0.08, bg = K.grey } } })
		S.spot(x, 4.9, x, 1.7, 5.9, nil, nil, { y = 3.05, ceiling = H })
	end
	F.extinguisher(cf(20.2, 0, 5.92, 180), g)
	F.plant(cf(20.5, 0, 3.85), g, { kind = "snake", h = 1.1, pot = K.dark })
	F.plant(cf(-19.05, 0, 3.85), g, { kind = "palm", h = 2.2 })
	-- bridge to EF1, seen through the locked glass door: ribs, floor lights, the other end
	local b = G.Bridge
	for _, z in { 3.4, 6 } do
		B(b, O, { 7, 1.0, 0.08 }, { 24.6, 0.5, z }, hex("#D5D8DC"), { shadow = false }) B(b, O, { 7, 2.2, 0.03 }, { 24.6, 2.1, z }, K.glass, { material = "Glass", t = 0.7, shadow = false })
		B(b, O, { 6.6, 0.03, 0.03 }, { 24.6, 0.12, z + (z < 4 and 0.06 or -0.06) }, WARM, NEON) B(b, O, { 6.6, 0.04, 0.04 }, { 24.6, 1.02, z + (z < 4 and 0.08 or -0.08) }, C.oak, { material = "Wood", collide = false })
	end
	for i = 0, 5 do local x = 21.9 + i * 1.15 for _, z in { 3.45, 5.95 } do B(b, O, { 0.07, 3.2, 0.1 }, { x, 1.6, z }, K.dark, { shadow = false }) end B(b, O, { 0.07, 0.1, 2.5 }, { x, 3.14, 4.7 }, K.dark, FLAT) end
	B(b, O, { 0.15, 3.2, 2.7 }, { 28, 1.6, 4.7 }, hex("#E9E5DC"), { shadow = false }) B(b, O, { 0.05, 2.2, 1.3 }, { 27.9, 1.1, 4.7 }, hex("#3B3E42"), FLAT)
	F.sign(cf(27.88, 2.6, 4.7, -90), b, { w = 1.1, h = 0.35, text = "EF1", bg = K.red, color = K.white, glow = true })
	local tape = B(b, O, { 0.03, 0.42, 1.5 }, { 21.45, 1.3, 4.7 }, C.yellow, FLAT)
	F.draw(tape, "Left", { { 0, 0, 1, 1, bg = C.yellow }, { 0.04, 0.12, 0.92, 0.46, text = "Bridge closed" }, { 0.04, 0.6, 0.92, 0.3, text = "It is being tested for heavy lunches", bold = false } })
	for _, z in { 4.05, 5.35 } do Cyl(b, O, 0.05, 1.5, { 21.45, 0.75, z }, K.dark, FLAT) Cyl(b, O, 0.3, 0.03, { 21.45, 0.015, z }, K.dark, FLAT) end
end

------------------------------------------------------------------ meeting rooms
do
	-- name on the glass: big number plate next to the door
	local function plate(x, name, sub, z)
		F.sign(cf(x, 2.72, z or 3.43), G.Doors, { w = 1.5, h = 0.26, text = name, bg = hex("#22262C"), color = K.white, depth = 0.05 })
		F.sign(cf(x, 2.55, z or 3.43), G.Doors, { w = 1.5, h = 0.1, text = sub, bg = K.red, color = K.white, depth = 0.05 })
	end
	plate(9.2, "Humboldt", "measured everything, even lunch") plate(14.1, "Nansen", "always cool in here") plate(19.1, "Earhart", "takes off on time") plate(-8.6, "Marco Polo", "longest way to a meeting")
	local function globe(g, x, y, z)
		F.ball(g, O, 0.34, { x, y + 0.3, z }, hex("#4F93B8"), { collide = false }) for i, p in { { 0.09, 0.36, 0.1 }, { -0.08, 0.26, 0.12 }, { 0.12, 0.2, 0.05 }, { -0.1, 0.4, 0.06 }, { 0, 0.34, -0.14 } } do F.oval(g, O, { 0.12, 0.1, 0.12 }, { x + p[1], y + p[2], z + p[3] }, i % 2 == 0 and hex("#6FA45A") or hex("#C2A25E")) end
		Cyl(g, O, 0.2, 0.03, { x, y + 0.015, z }, C.walnut, FLAT) Cyl(g, O, 0.03, 0.14, { x, y + 0.08, z }, hex("#D9B24A"), { collide = false, material = "Metal" })
	end
	local function room(name, x1, x2, o)
		local g = kit.group("Room" .. name, G.Meeting)
		local mx, w = (x1 + x2) / 2, x2 - x1
		F.table(cf(mx, 0, 0.35), g, { w = w - 2.6, d = 1.15, h = 0.74 })
		local n = o.chairs or 2
		for i = 0, n - 1 do
			local x = mx + (i - (n - 1) / 2) * ((w - 2.9) / n)
			F.chair(cf(x, 0, 1.35 - (i % 2) * 0.08, i * 7 - 5), g, { color = o.color }) F.chair(cf(x, 0, -0.65, 180 + i * 5), g, { color = o.color })
		end
		U.screen(cf(x2 - 0.14, 1.6, 0.4, -90), g, 1.7, 0.96, o.screen)
		F.whiteboard(cf(x1 + 0.12, 1.55, 0.4, 90), g, 2.0, 1.1, o.board or {})
		F.pendant(cf(mx - 0.75, 2.15, 0.35), g, { d = 0.4, cable = 0.9, color = o.lamp or K.dark, light = { 4.5, 1.5 } }) F.pendant(cf(mx + 0.75, 2.15, 0.35), g, { d = 0.4, cable = 0.9, color = o.lamp or K.dark })
		F.mug(cf(mx + 0.4, 0.74, 0.6), g, K.red) B(g, O, { 0.3, 0.012, 0.21 }, { mx - 0.5, 0.75, 0.1 }, K.white, { collide = false, shadow = false, ry = 14 })
		return g
	end
	local h = room("Humboldt", 5, 11, { chairs = 3, color = K.red, screen = U.art.mountains(48, 3),
		board = { { 0.06, 0.1, 0.5, 0.14, text = "Agenda", align = "Left", color = K.red }, { 0.06, 0.28, 0.8, 0.09, text = "1. Why this meeting?", align = "Left", bold = false }, { 0.06, 0.4, 0.8, 0.09, text = "2. Next meeting", align = "Left", bold = false }, { 0.06, 0.52, 0.8, 0.09, text = "3. Leberkäse", align = "Left", bold = false }, { 0.6, 0.68, 0.3, 0.02, bg = C.sky }, { 0.7, 0.55, 0.02, 0.26, bg = C.sky } } })
	S.fill(8, 1.9, 1.6, 6, 0.5)
	F.bookcase(cf(10.2, 0, -2.05), h, { w = 1.2, h = 1.3, levels = 3 }) globe(h, 10.2, 1.32, -2.05)
	F.plant(cf(5.6, 0, -1.8), h, { kind = "ficus", h = 1.9 })
	room("Nansen", 11, 16, { color = hex("#5F7480"), screen = U.art.status("Nansen: booked", { { "Meeting about shorter meetings", K.red }, { "09:00 to 17:00", C.yellow }, { "Penguins: 0 (wrong pole)", K.green } }) })
	room("Earhart", 16, 21, { color = hex("#D8B36A"), lamp = K.red, screen = U.art.wave(C.yellow) })
	room("MarcoPolo", -10.5, -5, { color = hex("#3E6660"), lamp = hex("#C2703D"), screen = U.art.mountains(40, 6, true) })
	S.tiles(5.1, -2.3, 20.9, 3.3, 1.6, 0.8, { hex("#666E78"), hex("#4E555F"), hex("#6E6764") }, 3, "Fabric", 1)
	S.tiles(-10.4, -2.3, -5.1, 3.3, 1.6, 0.8, { hex("#5F7480"), hex("#4B5964") }, 3, "Fabric", 4)
end

------------------------------------------------------------------ Piazza
do
	local g = G.Piazza
	local c = G.Ceiling
	-- floor: planks in three tones
	S.tiles(-8, 6, 8, 22, 2.6, 0.55, { hex("#BE9A70"), hex("#D1AF86"), hex("#C4A077") }, 4, "WoodPlanks", 3)
	-- roof light: white curb, timber beams, glass
	local x1, x2, z1, z2 = -4, 4, 9, 16.4
	for _, x in { x1, x2 } do B(c, O, { 0.1, 1.0, z2 - z1 }, { x, PH + 0.35, (z1 + z2) / 2 }, K.white, { collide = false }) end
	for _, z in { z1, z2 } do B(c, O, { x2 - x1, 0.9, 0.1 }, { 0, PH + 0.35, z }, K.white, { collide = false }) end
	for i = 1, 5 do B(c, O, { 0.12, 0.42, z2 - z1 }, { x1 + i * (x2 - x1) / 6, PH + 0.3, (z1 + z2) / 2 }, hex("#C79E70"), { material = "Wood", collide = false, shadow = true }) end
	for i = 1, 3 do B(c, O, { x2 - x1, 0.08, 0.06 }, { 0, PH + 0.62, z1 + i * (z2 - z1) / 4 }, K.dark, { collide = false, shadow = true }) end
	B(c, O, { x2 - x1, 0.03, z2 - z1 }, { 0, PH + 0.72, (z1 + z2) / 2 }, K.glass, { material = "Glass", t = 0.9, collide = false, shadow = false, name = "SkylightGlass" })
	-- warm light line around the opening, wood ceiling along the window front
	for _, x in { x1 - 0.12, x2 + 0.12 } do B(c, O, { 0.05, 0.03, z2 - z1 + 0.3 }, { x, PH - 0.01, (z1 + z2) / 2 }, WARM, NEON) end
	for _, z in { z1 - 0.12, z2 + 0.12 } do B(c, O, { x2 - x1 + 0.2, 0.03, 0.05 }, { 0, PH - 0.01, z }, WARM, NEON) end
	B(c, O, { 15.6, 0.02, 5 }, { 0, PH - 0.012, 19.3 }, hex("#3A3029"), FLAT)
	for i = 0, 38 do B(c, O, { 0.2, 0.09, 5 }, { -7.6 + i * 0.4, PH - 0.06, 19.3 }, i % 3 == 0 and hex("#C79E70") or hex("#D2AC7D"), { material = "Wood", collide = false, shadow = false, name = "Slat" }) end
	-- columns with oak collars
	for _, x in { -4.6, 4.6 } do for _, z in { 16.9 } do
		Cyl(g, O, 0.42, PH, { x, PH / 2, z }, hex("#E7E3DB"), { material = "Concrete", shadow = true }) Cyl(g, O, 0.48, 0.9, { x, 0.46, z }, C.oak, { material = "Wood", collide = false, shadow = false }) Cyl(g, O, 0.5, 0.03, { x, 0.93, z }, K.red, FLAT)
	end end
	for _, p in { { 0, 7.4 }, { -6, 13 }, { 6.0, 13.4 } } do
		local l = B(c, O, { 2.4, 0.02, 0.5 }, { p[1], PH - 0.02, p[2] }, DAY, NEON) B(c, O, { 2.46, 0.03, 0.56 }, { p[1], PH - 0.012, p[2] }, hex("#2B3037"), FLAT)
		kit.beam(l, { range = 9, brightness = 1.1, angle = 165, color = DAY })
	end
	S.fill(-1, 2.6, 11, 11, 0.8) S.fill(0.6, 2.4, 18.6, 10, 0.7)

	-- olive tree under the roof light, in a round bench
	do
		local t = kit.group("PiazzaTree", g)
		local Q = cf(2.2, 0, 12.6)
		Cyl(t, Q, 2.5, 0.1, { 0, 0.05, 0 }, K.dark, { collide = false }) Cyl(t, Q, 2.6, 0.3, { 0, 0.25, 0 }, hex("#D2AC7D"), { material = "Wood" }) Cyl(t, Q, 2.7, 0.06, { 0, 0.43, 0 }, C.oak, { material = "Wood" })
		Cyl(t, Q, 1.62, 0.34, { 0, 0.6, 0 }, hex("#E7E3DB"), { material = "Concrete" }) Cyl(t, Q, 1.46, 0.36, { 0, 0.61, 0 }, C.soil, { material = "Ground", collide = false })
		for i = 0, 11 do local q = Q * cf(0, 0, 0, i * 30) B(t, q, { 0.62, 0.05, 0.36 }, { 0, 0.485, 1.08 }, i % 3 == 0 and K.red:Lerp(K.dark, 0.1) or (i % 3 == 1 and hex("#5F7480") or hex("#7C909B")), { material = "Fabric", collide = false, shadow = false }) end
		local pen = R.on(t, Q)
		local bark = hex("#6E5A45")
		pen.tube("Trunk", { { 0, 0.7, 0 }, { 0.1, 1.4, 0.05 }, { -0.02, 2.1, 0 }, { 0.08, 2.7, -0.05 } }, 0.2, bark, "Wood", 3, { shadow = true })
		local rnd = R.random(7)
		for i = 0, 6 do
			local a = i * 51
			local r, h = 0.85 + (i % 3) * 0.25, 2.9 + (i % 4) * 0.32
			local e = { math.cos(math.rad(a)) * r, h, math.sin(math.rad(a)) * r }
			pen.tube("Branch", { { 0.03, 2.0 + (i % 3) * 0.2, 0 }, { e[1] * 0.5, h - 0.45, e[3] * 0.5 }, e }, 0.07, bark, "Wood", 2)
			for k = 0, 7 do
				local s = 0.42 + rnd() * 0.3
				F.oval(t, Q, { s, s * 0.55, s }, { e[1] + rnd(-0.42, 0.42), h + rnd(-0.22, 0.34), e[3] + rnd(-0.42, 0.42) }, ({ hex("#6E9460"), hex("#86A873"), hex("#577C4E"), hex("#9DB989") })[k % 4 + 1], { ry = rnd(0, 180), rz = rnd(-25, 25), shadow = k % 2 == 0, material = "Grass", name = "Leaves" })
			end
		end
		for i = 0, 9 do F.oval(t, Q, { 0.34, 0.26, 0.34 }, { math.cos(i * 0.63) * 0.52, 0.86, math.sin(i * 0.63) * 0.52 }, i % 2 == 0 and C.leaf or C.leaf2, { material = "Grass" }) end
	end

	-- coffee corner on the left wall
	do
		local k = kit.group("CoffeeCorner", g)
		local Q = cf(-7.9, 0, 8.85, 90) -- on the wall, local X = -z
		B(k, Q, { 4.9, 1.6, 0.02 }, { 0, 1.75, 0.01 }, hex("#2F5B52"), { collide = false, shadow = false }) -- tiles
		for i = 1, 7 do B(k, Q, { 4.9, 0.008, 0.006 }, { 0, 0.95 + i * 0.2, 0.022 }, hex("#6E958B"), FLAT) end for i = 0, 24 do B(k, Q, { 0.008, 1.6, 0.005 }, { -2.4 + i * 0.2, 1.75, 0.022 }, hex("#6E958B"), FLAT) end
		B(k, Q, { 4.9, 0.84, 0.6 }, { 0, 0.5, 0.31 }, hex("#2A2E34"), { shadow = true }) B(k, Q, { 4.9, 0.08, 0.54 }, { 0, 0.04, 0.29 }, BLACK, FLAT) B(k, Q, { 5, 0.04, 0.66 }, { 0, 0.94, 0.33 }, hex("#EDE8DE"), { material = "Marble", shadow = true })
		for i = 0, 7 do B(k, Q, { 0.59, 0.78, 0.02 }, { -2.14 + i * 0.612, 0.5, 0.617 }, i % 4 == 2 and C.oak or hex("#363B42"), { collide = false, shadow = false, material = i % 4 == 2 and "Wood" or nil }) B(k, Q, { 0.3, 0.014, 0.03 }, { -2.14 + i * 0.612, 0.83, 0.635 }, C.steel, { collide = false, shadow = false, material = "Metal" }) end
		F.coffeeMachine(Q * cf(-0.9, 0.96, 0.34), k)
		F.cheapBeans(Q * cf(-0.32, 0.96, 0.25, 12), k) F.cheapBeans(Q * cf(-0.14, 0.96, 0.32, -14), k) F.cheapBeans(Q * cf(-0.24, 0.98, 0.5, 60), k, { lying = true })
		F.sign(Q * cf(-0.62, 2.08, 0.05), k, { w = 1.7, h = 0.24, text = "Machine: 9.499 €   Beans: 1,99 €", bg = hex("#22262C"), color = K.white, glow = true })
		-- sink, dish rack, plate with Leberkaessemmeln
		B(k, Q, { 0.5, 0.012, 0.4 }, { 1.0, 0.962, 0.34 }, hex("#8D949C"), { collide = false, shadow = false, material = "Metal" }) B(k, Q, { 0.42, 0.014, 0.32 }, { 1.0, 0.964, 0.34 }, hex("#565C64"), { collide = false, shadow = false, material = "Metal" })
		Cyl(k, Q, 0.03, 0.3, { 1.0, 1.11, 0.1 }, C.steel, { collide = false, material = "Metal" }) B(k, Q, { 0.026, 0.026, 0.2 }, { 1.0, 1.26, 0.19 }, C.steel, { collide = false, shadow = false, material = "Metal" })
		Cyl(k, Q, 0.34, 0.02, { 0.38, 0.97, 0.36 }, K.white, { collide = false, shadow = false }) for i = 0, 2 do F.leberkaessemmel(Q * cf(0.38, 0.98, 0.36, 20 + i * 120) * cf(0, 0, 0.095), k) end
		F.sign(Q * cf(0.38, 1.1, 0.14, 0, -10), k, { w = 0.34, h = 0.16, text = "For everybody. One each. Yes, you.", bg = K.white, size = 0.8 })
		-- shelves with mugs, plant, fruit bowl with one apple
		for _, y in { 1.72, 2.1 } do B(k, Q, { 1.7, 0.035, 0.26 }, { 1.45, y, 0.14 }, C.oak, { material = "Wood", collide = false, shadow = false }) B(k, Q, { 1.66, 0.012, 0.02 }, { 1.45, y - 0.024, 0.2 }, WARM, NEON) end
		for i = 0, 6 do F.mug(Q * cf(0.75 + i * 0.2, 1.738, 0.14, i * 40), k, ({ K.red, K.white, hex("#5F7480") })[i % 3 + 1]) end
		for i = 0, 4 do Cyl(k, Q, 0.07, 0.14, { 0.74 + i * 0.1, 2.19, 0.13 }, K.glass, { collide = false, shadow = false, material = "Glass", t = 0.4 }) end F.plant(Q * cf(1.8, 2.118, 0.14), k, { kind = "small", h = 0.3 })
		Cyl(k, Q, 0.28, 0.07, { 1.65, 1.0, 0.36 }, C.oak, { collide = false, shadow = false, material = "Wood" }) F.ball(k, Q, 0.08, { 1.66, 1.06, 0.37 }, hex("#C23B2E"), { collide = false }) F.sign(Q * cf(1.95, 1.025, 0.3, -12, -10), k, { w = 0.2, h = 0.14, text = "Fruit basket", bg = K.white })
		-- tall fridge
		B(k, Q, { 0.66, 2.0, 0.64 }, { -2.12, 1.0, 0.33 }, hex("#B9BEC5"), { material = "Metal", shadow = true }) B(k, Q, { 0.64, 0.008, 0.66 }, { -2.12, 0.72, 0.33 }, BLACK, FLAT) for _, y in { 0.5, 1.1 } do B(k, Q, { 0.03, 0.4, 0.03 }, { -1.86, y, 0.675 }, C.steel, { collide = false, shadow = false, material = "Metal" }) end
		F.sign(Q * cf(-2.18, 1.5, 0.655, 0, 0, 4), k, { w = 0.26, h = 0.18, text = "Label your lunch. The goblin does not ask.", bg = C.yellow, size = 0.85, depth = 0.006 })
		-- bar island with stools
		local I = cf(-5.3, 0, 8.9, 90)
		B(k, I, { 2.6, 1.02, 0.5 }, { 0, 0.51, 0 }, hex("#2A211B"), { shadow = true }) slats(k, I * cf(0, 0, 0.25), 2.6, 0.06, 1.0, 0.09) B(k, I, { 2.9, 0.05, 0.82 }, { 0, 1.06, 0.1 }, hex("#EDE8DE"), { material = "Marble", shadow = true })
		for i = -1, 1 do F.barStool(I * cf(i * 0.85, 0, 0.72), k, i == 0 and K.red or hex("#5F7480")) F.pendant(cf(-5.2, 2.2, 8.9 + i * 0.9), k, { d = 0.3, cable = 2.65, color = i == 0 and K.red or K.dark, light = i == 0 and { 5, 2 } or nil }) end
		F.mug(I * cf(0.5, 1.085, 0.2), k, K.white) F.mug(I * cf(-0.7, 1.085, 0.1), k, K.red) F.plant(I * cf(1.15, 1.085, 0), k, { kind = "small", h = 0.34 })
		B(k, I, { 0.3, 0.01, 0.21 }, { -0.2, 1.09, 0.2 }, K.white, { collide = false, shadow = false, ry = 12 })
		S.spot(-6.2, 8.1, -7.9, 1.3, 8.1, 5.5, 2.4, { y = 4.2, ceiling = PH, angle = 75 }) S.spot(-6.2, 9.9, -7.9, 1.5, 9.9, 5.5, 2, { y = 4.2, ceiling = PH, angle = 75 })
	end

	-- seating steps on the right, with cushions, a small stair and plants
	do
		local s = kit.group("SeatingSteps", g)
		local oak = { material = "Wood", shadow = true }
		for i = 0, 2 do
			local w = 2.7 - i * 0.9
			B(s, O, { w, 0.42, 6.6 }, { 7.9 - w / 2, 0.21 + i * 0.42, 17.6 }, hex("#B98A5A"), oak) B(s, O, { 0.92, 0.035, 6.62 }, { 7.9 - w + 0.45, 0.435 + i * 0.42, 17.6 }, C.oak, { material = "Wood", collide = false, shadow = false })
			B(s, O, { 0.012, 0.03, 6.5 }, { 7.9 - w - 0.008, 0.36 + i * 0.42, 17.6 }, WARM, NEON)
			for k = 0, 5 do if (k * 2 + i) % 5 ~= 1 then B(s, O, { 0.55, 0.07, 0.62 }, { 7.9 - w + 0.38, 0.485 + i * 0.42, 15.1 + k * 1.02 + i * 0.12 }, ({ K.red:Lerp(K.dark, 0.08), hex("#5F7480"), hex("#D8B36A"), hex("#3E6660") })[(k + i) % 4 + 1], { material = "Fabric", collide = false, shadow = false, ry = (k * 7 + i * 5) % 11 - 5 }) end end
		end
		for i = 0, 4 do B(s, O, { 0.45, 0.21, 0.9 }, { 5.0 + i * 0.45, 0.105 + i * 0.21, 14.75 }, hex("#E7E3DB"), { material = "Concrete", shadow = false }) if i > 0 then B(s, O, { 0.45, 0.21 * i, 0.9 }, { 5.0 + i * 0.45, 0.105 * i, 14.75 }, hex("#D5D1C8"), { material = "Concrete", shadow = false }) end end
		F.plant(cf(7.4, 1.275, 20.5), s, { kind = "ficus", h = 1.9 }) F.plant(cf(7.5, 1.28, 14.8), s, { kind = "monstera", h = 1.2, pot = K.dark })
		for i = 0, 4 do B(s, O, { 0.15, 0.03, 0.21 }, { 5.7, 0.48 + i * 0.03, 19.9 }, ({ K.red, K.white, C.sky, C.yellow, hex("#3E6660") })[i + 1], { collide = false, shadow = false, ry = i * 9 }) end
		-- wall behind: moss picture and a line
		F.mossWall(cf(7.88, 3.1, 17.6, -90), s, 3.8, 1.3)
		F.sign(cf(7.87, 4.15, 17.6, -90), s, { w = 4.6, h = 0.34, text = "56 kinds of seats. This is number 57.", bg = NIGHT, color = K.white, depth = 0.02 })
	end

	-- long oak table at the window
	do
		local t = kit.group("LongTable", g)
		local Q = cf(-1.7, 0, 18.7)
		B(t, Q, { 4.6, 0.07, 1.05 }, { 0, 0.72, 0 }, hex("#C08F5E"), { material = "Wood", shadow = true }) B(t, Q, { 4.6, 0.004, 0.02 }, { 0, 0.757, 0.18 }, hex("#8E6239"), FLAT) B(t, Q, { 4.6, 0.004, 0.02 }, { 0, 0.757, -0.2 }, hex("#8E6239"), FLAT)
		for _, x in { -1.8, 1.8 } do B(t, Q, { 0.07, 0.68, 0.8 }, { x, 0.34, 0 }, K.dark, { shadow = true }) B(t, Q, { 0.5, 0.03, 0.8 }, { x, 0.67, 0 }, K.dark, FLAT) end
		for i = 0, 3 do F.chair(Q * cf(-1.65 + i * 1.1, 0, 0.85, (i * 13) % 17 - 8), t, { color = ({ K.red, hex("#5F7480"), hex("#D8B36A"), hex("#3E6660") })[i + 1] }) F.chair(Q * cf(-1.65 + i * 1.1, 0, -0.85, 180 + (i * 11) % 15 - 7), t, { color = ({ hex("#5F7480"), hex("#3E6660"), K.red, hex("#D8B36A") })[i + 1] }) end
		F.mug(Q * cf(-0.9, 0.755, 0.2), t, K.red) F.mug(Q * cf(1.4, 0.755, -0.25), t, K.white) F.plant(Q * cf(0.1, 0.755, 0), t, { kind = "small", h = 0.36 })
		F.laptop(Q * cf(0.6, 0.755, 0.18, 180 + 180), t) F.leberkaessemmel(Q * cf(1.0, 0.76, 0.3, 30), t)
		B(t, Q, { 0.42, 0.006, 0.3 }, { -1.5, 0.758, -0.15 }, K.white, { collide = false, shadow = false, ry = 10 }) Cyl(t, Q, 0.26, 0.05, { -0.3, 0.78, -0.12 }, C.oak, { collide = false, shadow = false, material = "Wood" }) for i = 0, 3 do F.oval(t, Q, { 0.09, 0.07, 0.07 }, { -0.36 + i * 0.045, 0.82, -0.14 + (i % 2) * 0.05 }, hex("#C98F4E"), { ry = i * 50 }) end
		for i = 0, 3 do F.pendant(Q * cf(-1.65 + i * 1.1, 2.0, 0), t, { d = 0.36, cable = 2.75, color = i % 2 == 0 and hex("#C2703D") or K.dark, light = i == 1 and { 5.5, 2.2 } or nil }) end
	end
	-- lounge under the light
	F.sofa(cf(-3.3, 0, 15.6, 180), g, { w = 2.2, color = hex("#4F5863") }) F.armchair(cf(-4.6, 0, 13.4, 60), g, { color = K.red:Lerp(K.dark, 0.15), pillow = hex("#D8D2C4") }) F.armchair(cf(-2.0, 0, 13.0, -35), g, { color = hex("#3E6660"), pillow = hex("#D8B36A") })
	Cyl(g, O, 3.3, 0.014, { -3.3, 0.009, 14.2 }, hex("#D9D2C4"), { collide = false, material = "Fabric" }) Cyl(g, O, 3.1, 0.018, { -3.3, 0.01, 14.2 }, hex("#BFB6A4"), { collide = false, material = "Fabric" })
	F.table(cf(-3.3, 0, 14.2), g, { w = 0.9, h = 0.4, round = true }) F.mug(cf(-3.1, 0.4, 14.3), g, K.white) B(g, O, { 0.21, 0.015, 0.29 }, { -3.5, 0.41, 14.1 }, K.red, { ry = 25, collide = false })
	-- telescope at the window
	do
		local T = cf(4.0, 0, 20.9, 200)
		local pen = R.on(kit.group("Telescope", g), T)
		for i = 0, 2 do local a = math.rad(90 + i * 120) pen.rod("Leg", { 0, 1.15, 0 }, { math.cos(a) * 0.42, 0, math.sin(a) * 0.42 }, 0.035, C.oak, "Wood") end
		pen.rod("Tube", { 0, 1.18, 0.35 }, { 0, 1.42, -0.5 }, 0.12, K.white, "SmoothPlastic", { shadow = true }) pen.rod("Ring", { 0, 1.4, -0.42 }, { 0, 1.43, -0.53 }, 0.15, K.red, "SmoothPlastic") pen.rod("Eye", { 0, 1.18, 0.35 }, { 0, 1.15, 0.47 }, 0.05, K.dark, "Metal") pen.ball("Joint", 0.09, { 0, 1.17, 0 }, C.steel, "Metal")
		F.sign(cf(4.75, 1.1, 21.6, 180 + 8), g, { w = 0.6, h = 0.34, text = "Peaks: 56\nMobile reception: 1 bar", bg = hex("#22262C"), color = K.white }) Cyl(g, O, 0.04, 0.95, { 4.75, 0.475, 21.63 }, K.dark, FLAT) Cyl(g, O, 0.3, 0.02, { 4.75, 0.01, 21.63 }, K.dark, FLAT)
	end
	F.plant(cf(-7.35, 0, 21.3), g, { kind = "palm", h = 2.6 }) F.plant(cf(-6.6, 0, 21.45), g, { kind = "snake", h = 1.1, pot = K.dark }) F.plant(cf(-7.4, 0, 12.15), g, { kind = "monstera", h = 1.4, pot = hex("#C2703D") }) F.plant(cf(3.1, 0, 21.4), g, { kind = "snake", h = 1.0 })
	-- beam towards the lift: name of the place
	F.sign(cf(0, 4.1, 6.13), g, { w = 5.2, h = 0.7, text = "PIAZZA", bg = hex("#F1EDE6"), color = K.dark, depth = 0.04 }) B(g, O, { 5.2, 0.04, 0.06 }, { 0, 3.68, 6.13 }, K.red, FLAT)

	-- red portal of the studio
	do
		local p = kit.group("StudioPortal", g)
		local Q = cf(7.9, 0, 10.5, -90)
		-- dark field around the opening
		for _, s in { -1, 1 } do B(p, Q, { 1.69, 2.53, 0.03 }, { s * 1.955, 1.265, 0.015 }, hex("#101215"), FLAT) end B(p, Q, { 5.6, 2.07, 0.03 }, { 0, 3.565, 0.015 }, hex("#101215"), FLAT)
		for _, s in { -1, 1 } do B(p, Q, { 0.09, 3.3, 0.16 }, { s * 1.32, 1.65, 0.08 }, K.dark, { shadow = false }) B(p, Q, { 0.05, 3.24, 0.02 }, { s * 1.32, 1.64, 0.17 }, K.red, NEON) end
		B(p, Q, { 2.73, 0.09, 0.16 }, { 0, 3.3, 0.08 }, K.dark, { shadow = false }) B(p, Q, { 2.69, 0.05, 0.02 }, { 0, 3.3, 0.17 }, K.red, NEON)
		F.sign(Q * cf(0, 2.9, 0.05), p, { w = 2.4, h = 0.42, text = "STUDIO", bg = hex("#101215"), color = K.white, glow = true, depth = 0.03 })
		F.sign(Q * cf(0, 3.95, 0.05), p, { w = 5.2, h = 0.62, text = "Multimedia Solutions", bg = hex("#101215"), color = K.white, glow = true, depth = 0.03, size = 0.8 })
		U.screen(Q * cf(2.08, 1.62, 0.08), p, 0.8, 1.42, { { 0, 0, 1, 1, bg = hex("#0F1C2B") }, { 0, 0, 1, 0.1, bg = K.red }, { 0.08, 0.14, 0.84, 0.1, text = "ON AIR", color = K.red }, { 0.08, 0.27, 0.84, 0.2, text = "If it is big, flat and shines, it is ours.", color = K.white }, { 0.08, 0.55, 0.84, 0.06, text = "Today", color = K.grey, align = "Left" }, { 0.08, 0.62, 0.84, 0.06, text = "Build a wall", color = K.white, align = "Left", bold = false }, { 0.08, 0.69, 0.84, 0.06, text = "Switch pictures", color = K.white, align = "Left", bold = false }, { 0.08, 0.76, 0.84, 0.06, text = "Do not touch the glass", color = K.white, align = "Left", bold = false } })
		F.poster(Q * cf(-2.08, 1.62, 0.04), p, { w = 0.8, h = 1.1, title = "Sunglasses recommended.", bg = K.red, art = { { 0.18, 0.62, 0.28, 0.12, bg = K.dark, corner = 0.4 }, { 0.54, 0.62, 0.28, 0.12, bg = K.dark, corner = 0.4 }, { 0.42, 0.65, 0.16, 0.025, bg = K.dark } } })
	end
	-- IT Solutions sign over the glass door
	F.sign(cf(-7.88, 4.25, 13.6, 90), g, { w = 3.4, h = 0.6, text = "IT Solutions", bg = hex("#1F3340"), color = K.white, glow = true, depth = 0.04 }) B(g, O, { 0.05, 0.05, 3.4 }, { -7.87, 3.93, 13.6 }, hex("#4FB6FF"), NEON)
end

------------------------------------------------------------------ M-Sol studio
local RIG = 4.55 -- height of the rig tubes
do
	local g = G.Studio
	local c = G.Ceiling
	-- floor: big dark plates, red light lines lead to the wall
	S.tiles(8.2, 6.1, 29.8, 15.5, 2.4, 1.18, { hex("#3A3F47"), hex("#2C3037"), hex("#41474F") }, 4, "SmoothPlastic", 5)
	for _, z in { 9, 13 } do B(g, O, { 13.2, 0.012, 0.05 }, { 15.4, 0.004, z }, K.red, NEON) end
	-- acoustic panels: two rows of fabric panels with shadow gaps, red light line on top of the lower row
	local tones = { hex("#4A505A"), hex("#3A3F48"), hex("#545B66"), hex("#40464F") }
	local function acoustic(at, w, n, o)
		o = o or {}
		B(g, at, { w, SH - 0.1, 0.02 }, { 0, SH / 2, 0.01 }, BLACK, FLAT)
		local pw = w / n
		for i = 0, n - 1 do
			local x = -w / 2 + (i + 0.5) * pw
			B(g, at, { pw - 0.05, 2.5, 0.05 }, { x, 1.4, 0.04 + (i % 2) * 0.02 }, tones[(i * 3) % 4 + 1], { material = "Fabric", collide = false, shadow = false, name = "AcousticPanel" })
			B(g, at, { pw - 0.05, 1.95, 0.05 }, { x, 3.78, 0.04 + ((i + 1) % 2) * 0.02 }, tones[(i * 3 + 1) % 4 + 1], { material = "Fabric", collide = false, shadow = false, name = "AcousticPanel" })
		end
		if o.line ~= false then B(g, at, { w - 0.1, 0.035, 0.03 }, { 0, 2.725, 0.05 }, K.red, NEON) end
	end
	acoustic(cf(19, 0, 6.076), 21.9, 14)
	acoustic(cf(29.849, 0, 18.7, -90), 6.0, 4) -- control room right
	acoustic(cf(8.101, 0, 7.4, 90), 2.6, 2) acoustic(cf(8.101, 0, 14.4, 90), 5.6, 4)
	acoustic(cf(18.15, 0, 21.849, 180), 5.5, 1, { line = false })
	acoustic(cf(20.924, 0, 18.8, -90), 6.2, 4) acoustic(cf(15.376, 0, 19.7, 90), 4.4, 3)
	acoustic(cf(21.076, 0, 18.8, 90), 6.2, 4)

	-- ceiling: rig tubes, light gates across the way to the wall
	for _, z in { 8.4, 11, 13.6 } do B(c, O, { 21.4, 0.05, 0.05 }, { 19, RIG, z }, hex("#4A515B"), { shape = "Cylinder", collide = false, shadow = false, material = "Metal" }) end
	for x = 9.4, 29, 3.2 do B(c, O, { 15.4, 0.05, 0.05 }, { x, RIG + 0.05, 13.9 }, hex("#3B424B"), { shape = "Cylinder", ry = 90, collide = false, shadow = false, material = "Metal" }) for _, z in { 8.4, 13.6 } do Cyl(c, O, 0.025, SH - RIG, { x, (SH + RIG) / 2, z }, hex("#3B424B"), FLAT) end end
	B(c, O, { 21, 0.4, 0.4 }, { 19, 4.72, 15 }, hex("#2A2E34"), { shape = "Cylinder", collide = false, shadow = false, material = "Metal" }) for i = 0, 6 do B(c, O, { 0.05, 0.44, 0.44 }, { 9.5 + i * 3, 4.72, 15 }, hex("#3B424B"), { shape = "Cylinder", collide = false, shadow = false, material = "Metal" }) end
	for i = 0, 4 do
		local x, col = 10.2 + i * 2.6, i % 2 == 0 and K.red or hex("#FFF1E4")
		B(c, O, { 0.1, 0.1, 4.5 }, { x, 4.3, 11 }, BLACK, FLAT) B(c, O, { 0.05, 0.03, 4.4 }, { x, 4.245, 11 }, col, NEON)
		for _, s in { -1, 1 } do B(c, O, { 0.1, 0.9, 0.1 }, { x, 3.9, 11 + s * 2.2 }, BLACK, FLAT) B(c, O, { 0.05, 0.86, 0.03 }, { x, 3.9, 11 + s * 2.145 }, col, NEON) Cyl(c, O, 0.012, 0.65, { x, 4.67, 11 + s * 1.9 }, K.dark, FLAT) end
	end
	local red = B(c, O, { 0.05, 0.05, 0.05 }, { 11.5, 3.6, 11 }, K.red, { t = 1, collide = false, shadow = false, name = "Fill" }) kit.light(red, { range = 24, brightness = 0.9, color = hex("#FF3B5C") })
	S.fill(12.5, 2.4, 12, 10, 1.1, hex("#DDE6FF")) S.fill(18.5, 2.6, 11.2, 10, 1.1, hex("#DDE6FF")) S.fill(24.4, 2.6, 11, 9, 0.9, hex("#DDE6FF")) S.fill(18.15, 2.4, 16.2, 7, 0.8, hex("#FFE3D0"))
	for _, x in { 19, 22.2 } do S.spot(x, 9.2, x, 2.6, 6.1, 7, 1.6, { y = 4.35, ceiling = RIG, angle = 95, color = hex("#FFE9D6") }) end

	-- finished wall: evening in the mountains, right beside the door
	U.videoWall(cf(12.5, 2.05, 6.3), g, { w = 5.6, h = 3.15, cols = 4, rows = 4, items = U.art.mountains(64, 1) })
	B(g, O, { 5.9, 0.3, 0.5 }, { 12.5, 0.15, 6.4 }, hex("#1B1E23"), { shadow = true }) B(g, O, { 5.9, 0.02, 0.02 }, { 12.5, 0.3, 6.65 }, K.red, NEON)
	for _, s in { -1, 1 } do U.truss(g, { 12.5 + s * 3.05, 0, 6.32 }, { 12.5 + s * 3.05, 3.95, 6.32 }, 0.22, nil, { bay = 0.45 }) end
	U.truss(g, { 9.34, 3.84, 6.32 }, { 15.66, 3.84, 6.32 }, 0.22, nil, { bay = 0.55 })
	local shine = B(g, O, { 4, 2, 0.02 }, { 12.5, 2, 6.42 }, K.white, { t = 1, collide = false, shadow = false, name = "WallShine" })
	kit.beam(shine, { face = "Back", range = 7, brightness = 1.5, angle = 150, color = hex("#FF9C84") })
	F.sign(cf(12.5, 0.16, 6.655), g, { w = 1.8, h = 0.16, text = "16 panels. 0 fingerprints.", bg = hex("#1B1E23"), color = K.white, depth = 0.01 })

	-- workbenches with screens on test
	U.workbench(cf(17.6, 0, 6.6), g, 2.3) U.workbench(cf(20.2, 0, 6.6), g, 2.3, { peg = false })
	U.screen(cf(19.6, 1.72, 6.2), g, 1.15, 0.66, U.art.bars()) U.screen(cf(20.85, 1.72, 6.2), g, 1.15, 0.66, U.art.grid())
	U.screen(cf(20.2, 2.42, 6.2), g, 1.15, 0.6, U.art.wave())
	F.monitor(cf(20.0, 0.905, 6.45), g, { style = 2 }) B(g, O, { 0.42, 0.018, 0.14 }, { 20.0, 0.914, 6.78 }, BLACK, FLAT) F.mug(cf(20.5, 0.905, 6.75), g, K.red)
	local sp = cf(17.2, 0.93, 6.66, 0, -90) -- one panel lies open on the mat
	B(g, sp, { 0.62, 0.42, 0.05 }, { 0, 0, 0 }, hex("#2B3036"), FLAT) local inside = B(g, sp, { 0.56, 0.36, 0.006 }, { 0, 0, 0.026 }, hex("#1F6E3C"), FLAT)
	F.draw(inside, "Back", { { 0.05, 0.1, 0.3, 0.35, bg = hex("#14171B") }, { 0.45, 0.1, 0.12, 0.2, bg = hex("#14171B") }, { 0.62, 0.1, 0.3, 0.08, bg = hex("#C9B45A") }, { 0.62, 0.25, 0.3, 0.08, bg = hex("#C9B45A") }, { 0.05, 0.6, 0.85, 0.04, bg = hex("#C9B45A") }, { 0.05, 0.72, 0.6, 0.04, bg = hex("#C9B45A") } })
	U.led(g, O, { 0.02, 0.01, 0.02 }, { 17.35, 0.965, 6.6 }, hex("#3BE07A"), 1.4)
	S.lamp(18.9, 7.0, 4.6, 0, 6, 1.4, COLD, { h = SH, y = 3.1, w = 0.08 })
	F.barStool(cf(20.3, 0, 7.45), g, K.red)
	-- cases, cables
	U.flightCase(cf(9.0, 0, 13.9, 90), g, { w = 1.3, h = 0.75, d = 0.7, label = "WALL 1" }) U.flightCase(cf(9.0, 0.87, 13.85, 90), g, { w = 1.1, h = 0.45, d = 0.6, wheels = false, color = K.red:Lerp(K.dark, 0.35), label = "CABLES" })
	U.flightCase(cf(9.0, 0, 15.6, 90), g, { w = 1.2, h = 0.95, d = 0.7, label = "FRAGILE EGO" })
	U.flightCase(cf(23.1, 0, 6.75), g, { w = 1.2, h = 0.8, d = 0.7, label = "PIXELS" }) U.flightCase(cf(23.1, 0.92, 6.72), g, { w = 1.0, h = 0.4, d = 0.6, wheels = false, label = "MORE PIXELS" }) U.flightCase(cf(24.5, 0, 6.7, 4), g, { w = 1.0, h = 0.6, d = 0.6, label = "SPARE SCREWS", color = hex("#2F3A4A") })
	U.drum(cf(16.2, 0, 14.75, 90), g, 0.62, K.red:Lerp(K.dark, 0.2)) U.drum(cf(17, 0, 14.7, 90), g, 0.5, hex("#2F6E9E")) U.coil(cf(15.5, 0, 15.6), g, 0.5, BLACK, 4) U.coil(cf(16.1, 0, 15.9), g, 0.42, C.yellow, 3)
	U.coil(cf(9.0, 1.1, 15.6), g, 0.4, hex("#2F6E9E"), 3)
	U.panelCart(cf(20.0, 0, 14.6), g, 8)
	F.recycling(cf(8.55, 0, 7.6, 90), g) F.extinguisher(cf(8.13, 0, 12.35, 90), g)
	F.sign(cf(8.115, 3.6, 10.5, 90), g, { w = 2.6, h = 0.4, text = "Way out. The world is less bright there.", bg = BLACK, color = K.white, glow = true, depth = 0.02 })
	do local s = B(g, cf(8.12, 2.85, 10.5, 90), { 0.42, 0.2, 0.03 }, { 0, 0, 0 }, hex("#1E9E5A"), FLAT) F.draw(s, "Back", { { 0, 0, 1, 1, bg = hex("#1E9E5A") }, { 0.2, 0.15, 0.6, 0.7, text = "EXIT", color = K.white } }, true) end
end

------------------------------------------------------------------ station: Wall Builder
do
	local g = kit.group("WallBuilderSet", G.Studio)
	-- black field with washed red light, mounting rails, truss gate
	B(g, O, { 0.03, SH - 0.1, 9.4 }, { 29.83, SH / 2, 10.8 }, hex("#2A2D33"), FLAT)
	for i = 0, 7 do B(g, O, { 0.045, 4.04, 0.045 }, { 29.62, 2.02, 7.45 + i * 1.0143 }, hex("#7E858E"), METAL) end
	for i = 0, 4 do B(g, O, { 0.045, 0.045, 7.4 }, { 29.665, 0.3 + i * 0.9, 11 }, hex("#6A717A"), METAL) end
	for _, z in { 6.72, 15.28 } do
		U.truss(g, { 29.62, 0.03, z }, { 29.62, 4.62, z }, 0.3) B(g, O, { 0.6, 0.03, 0.55 }, { 29.52, 0.015, z }, hex("#3B424B"), METAL)
		B(g, O, { 0.03, 4.3, 0.03 }, { 29.44, 2.3, z }, K.red, NEON)
	end
	U.truss(g, { 29.62, 4.62, 6.5 }, { 29.62, 4.62, 15.5 }, 0.3, nil, { bay = 0.6 }) B(g, O, { 0.03, 0.03, 8.4 }, { 29.44, 4.44, 11 }, K.red, NEON)
	for _, z in { 8, 11, 14 } do B(g, O, { 0.04, 0.05, 0.4 }, { 29.78, 0.35, z }, K.red, NEON) end
	local wash = B(g, O, { 0.05, 0.05, 0.05 }, { 27.9, 0.9, 11 }, K.red, { t = 1, collide = false, shadow = false, name = "Fill" }) kit.light(wash, { range = 20, brightness = 0.7, color = hex("#FF2A50") })
	for i, z in { 7.6, 9.9, 12.1, 14.4 } do U.stageLight(25.4, RIG, z, { 28.9, 2.0, 11 + (z - 11) * 0.8 }, g, i % 3 == 1 and hex("#FFF3E2") or hex("#E6EEFF"), { range = 9, brightness = 3.4, angle = 68, shadows = i == 1 }) end
	-- floor: work zone with tape marks, protective mat
	B(g, O, { 2.7, 0.012, 8.4 }, { 28.25, 0.006, 11 }, hex("#3A3F46"), { material = "Fabric", collide = false, shadow = false })
	for i = 0, 13 do B(g, O, { 0.12, 0.014, 0.32 }, { 26.84, 0.008, 7.05 + i * 0.61 }, i % 2 == 0 and C.yellow or BLACK, FLAT) end
	U.toolTrolley(cf(26.1, 0, 14.75, -160), g)
	-- "no fingerprints" stand
	local Q = cf(27.6, 0, 15.05, -140)
	Cyl(g, Q, 0.34, 0.03, { 0, 0.015, 0 }, K.dark, FLAT) Cyl(g, Q, 0.035, 1.2, { 0, 0.6, -0.02 }, hex("#AEB4BC"), METAL)
	local sign = B(g, Q, { 0.62, 0.8, 0.02 }, { 0, 1.4, 0 }, K.white, { collide = false, shadow = false, rx = -8 })
	F.draw(sign, "Back", { { 0, 0, 1, 1, bg = K.white }, { 0, 0, 1, 0.1, bg = K.red }, { 0.3, 0.16, 0.4, 0.31, bg = K.red, corner = 0.5 }, { 0.35, 0.2, 0.3, 0.23, bg = K.white, corner = 0.5 }, { 0.42, 0.24, 0.05, 0.12, bg = K.dark, corner = 0.5 }, { 0.475, 0.22, 0.05, 0.14, bg = K.dark, corner = 0.5 }, { 0.53, 0.24, 0.05, 0.12, bg = K.dark, corner = 0.5 }, { 0.42, 0.31, 0.16, 0.09, bg = K.dark, corner = 0.4 }, { 0.08, 0.52, 0.84, 0.2, text = "Please no fingerprints" }, { 0.08, 0.75, 0.84, 0.16, text = "We know whose they are.", bold = false, color = K.grey } })
	-- step ladder
	local L = cf(28.9, 0, 6.35, -90)
	local pen = R.on(g, L)
	for _, s in { -1, 1 } do pen.rod("Rail", { s * 0.24, 0, 0.35 }, { s * 0.18, 1.75, 0 }, 0.05, hex("#C6CBD1"), "Metal") pen.rod("Rail", { s * 0.24, 0, -0.18 }, { s * 0.18, 1.75, 0 }, 0.035, hex("#C6CBD1"), "Metal") end
	for i = 1, 5 do pen.box("Step", { 0.42 - i * 0.02, 0.03, 0.1 }, { 0, i * 0.3, 0.35 - i * 0.06 }, hex("#9AA1A9"), "Metal") end pen.box("Top", { 0.36, 0.04, 0.2 }, { 0, 1.77, 0 }, K.red)
	B(g, L, { 0.5, 1.7, 0.5 }, { 0, 0.85, 0.08 }, K.white, { t = 1, shadow = false })
end

------------------------------------------------------------------ station: Signal Switcher, the small demo control room
do
	local g = kit.group("DemoControlRoom", G.Studio)
	S.slab(21.08, 15.6, 29.85, 21.85, 0.006, 0.05, hex("#3B4B5C"), "Fabric", { parent = g }) S.tiles(21.1, 15.7, 29.8, 21.8, 1.4, 0.7, { hex("#46586A"), hex("#33414F"), hex("#4C6075") }, 4, "Fabric", 2)
	-- front: glass with a wide opening and a portal
	local glassFront = { h = 2.9, frost = false, parent = g, tint = hex("#9DB8C8") }
	S.glass(21.05, 15.6, 23.3, 15.6, glassFront) S.glass(27.3, 15.6, 29.85, 15.6, glassFront)
	B(g, O, { 8.85, 0.36, 0.22 }, { 25.45, 3.05, 15.6 }, BLACK, { collide = false, shadow = false }) B(g, O, { 8.85, 0.03, 0.03 }, { 25.45, 2.86, 15.48 }, K.red, NEON)
	F.sign(cf(25.3, 3.06, 15.48, 180), g, { w = 3.2, h = 0.26, text = "Demo control room", bg = BLACK, color = K.white, glow = true, depth = 0.02 })
	-- the wall: 4 x 2 screens in standby, right behind the board
	B(g, O, { 8.7, SH - 0.1, 0.04 }, { 25.46, SH / 2, 21.83 }, hex("#333A44"), FLAT)
	local wall = cf(25.3, 2, 21.72, 180)
	local _, face = U.videoWall(wall, g, { w = 6.1, h = 3.3, cols = 4, rows = 2, items = { { 0, 0, 1, 1, bg = hex("#0D141D") } } })
	local idle = {}
	for i = 0, 3 do for k = 0, 1 do
		local x, y = i / 4, k / 2
		table.insert(idle, { x + 0.004, y + 0.007, 0.242, 0.486, bg = hex("#132030") }) table.insert(idle, { x + 0.015, y + 0.03, 0.06, 0.05, text = "OUT " .. (k * 4 + i + 1), color = hex("#5E7C95"), align = "Left" })
		table.insert(idle, { x + 0.085, y + 0.17, 0.08, 0.15, bg = hex("#1C3146"), corner = 0.5 }) table.insert(idle, { x + 0.05, y + 0.35, 0.15, 0.05, text = "no signal yet", color = hex("#5E7C95"), bold = false })
	end end
	face:FindFirstChild("Art"):Destroy() F.draw(face, "Back", idle, true)
	for _, y in { 0.2, 3.86 } do B(g, O, { 6.3, 0.03, 0.03 }, { 25.3, y, 21.78 }, hex("#4FB6FF"), NEON) end
	-- three clocks and status lights on both sides
	for i, n in { "LOCAL", "UTC" } do local x = 29.1 - (i - 1) * 7.55 local q = cf(x, 3.2, 21.78, 180) Cyl(g, q * cf(0, 0, 0, 0, 90), 0.5, 0.05, { 0, 0, 0 }, BLACK, FLAT) Cyl(g, q * cf(0, 0, 0.02, 0, 90), 0.46, 0.02, { 0, 0, 0 }, K.white, FLAT) B(g, q, { 0.02, 0.14, 0.01 }, { 0, 0.06, 0.04 }, K.dark, FLAT) B(g, q, { 0.13, 0.016, 0.01 }, { i == 1 and 0.05 or -0.05, 0, 0.04 }, K.dark, FLAT) F.sign(q * cf(0, -0.36, -0.01), g, { w = 0.4, h = 0.1, text = n, bg = hex("#333A44"), color = K.white, depth = 0.01 }) end
	-- two operator desks beside the view, colleagues look at the wall
	for i, d in { { 22.35, 18.0, 172 }, { 28.55, 18.0, -172 } } do
		F.officeDesk(cf(d[1], 0, d[2], d[3]), g, { w = 1.7, monitors = 2, style = i, accent = i == 1 and K.red or C.sky, mug = i == 1 and K.red or K.white, top = hex("#3A4048") })
	end
	-- equipment rack with the real sources
	U.rack(cf(29.3, 0, 16.4, -90), g, 21, { cables = true })
	F.plant(cf(21.6, 0, 21.2), g, { kind = "snake", h = 1.2, pot = K.dark })
	S.lamp(23.1, 18.6, 3.6, 90, 7, 2.2, COLD, { h = SH, y = 3.3, w = 0.07 }) S.lamp(27.5, 18.6, 3.6, 90, 7, 2.2, COLD, { h = SH, y = 3.3, w = 0.07 })
	S.fill(25.3, 2.0, 18.6, 8, 1.1, hex("#A9D2FF"))
end

------------------------------------------------------------------ station: Station Display, a fire station corner
do
	local g = kit.group("FireStation", G.Studio)
	local red = K.red:Lerp(K.dark, 0.12)
	S.slab(8.1, 17.3, 15.22, 21.85, 0.006, 0.05, hex("#8F9499"), "Concrete", { parent = g })
	for i = 0, 11 do B(g, O, { 0.3, 0.012, 0.12 }, { 8.4 + i * 0.6, 0.012, 17.38 }, i % 2 == 0 and C.yellow or BLACK, FLAT) end
	-- back wall: white tiles over a red band
	B(g, O, { 7.12, 3.3, 0.03 }, { 11.66, 1.65, 21.835 }, hex("#D9DCDE"), { material = "CeramicTiles", collide = false, shadow = false }) B(g, O, { 7.12, 0.9, 0.04 }, { 11.66, 0.45, 21.83 }, red, { material = "CeramicTiles", collide = false, shadow = false }) B(g, O, { 7.12, 0.05, 0.05 }, { 11.66, 0.92, 21.82 }, K.white, FLAT)
	B(g, O, { 7.12, SH - 3.35, 0.03 }, { 11.66, (SH + 3.3) / 2, 21.835 }, NIGHT, FLAT)
	-- the display: body behind the board, standby picture, siren
	local at = cf(11.8, 2, 21.66, 180)
	local _, face = U.videoWall(at, g, { w = 4.5, h = 2.6, cols = 1, rows = 1, items = { { 0, 0, 1, 1, bg = hex("#0E1620") }, { 0, 0, 1, 0.11, bg = hex("#1B2C3F") }, { 0.03, 0.02, 0.5, 0.07, text = "Station Musterstadt", color = hex("#8FA9BE"), align = "Left" }, { 0.2, 0.36, 0.6, 0.16, text = "All quiet", color = hex("#8FA9BE") }, { 0.2, 0.55, 0.6, 0.07, text = "Coffee: ready. Crew: also ready.", color = hex("#5E7C95"), bold = false } } })
	face.Name = "Screen"
	B(g, O, { 0.6, 0.12, 0.16 }, { 11.8, 3.5, 21.75 }, hex("#3B424B"), METAL) for _, s in { -1, 1 } do Cyl(g, O, 0.15, 0.17, { 11.8 + s * 0.2, 3.64, 21.72 }, s == 1 and hex("#3F8CFF") or K.red, NEON) end
	F.sign(cf(9.0, 2.9, 21.8, 180), g, { w = 1.0, h = 0.3, text = "Station 1", bg = red, color = K.white })
	-- alarm gong and hose on the wall
	Cyl(g, cf(14.75, 2.5, 21.78, 0, 90), 0.36, 0.06, { 0, 0, 0 }, red, FLAT) Cyl(g, cf(14.75, 2.5, 21.75, 0, 90), 0.1, 0.06, { 0, 0, 0 }, hex("#D3D8DD"), METAL)
	for r = 1, 3 do Cyl(g, cf(8.75, 1.75, 21.8 - r * 0.02, 0, 90), 0.62 - r * 0.13, 0.05, { 0, 0, 0 }, r % 2 == 1 and hex("#E3DCC8") or red, FLAT) end Cyl(g, cf(8.75, 1.75, 21.72, 0, 90), 0.1, 0.05, { 0, 0, 0 }, hex("#D9B24A"), METAL)
	-- lockers on the left, gate on the right
	U.lockers(cf(8.4, 0, 18.86, 90), g, 4, 0.6) -- ends before the right slip of the task
	U.gate(cf(15.2, 0, 19.75, -90), g, 3.2, 2.9, "GATE 1")
	-- bench, boots ready, cones
	B(g, O, { 0.36, 0.06, 2.2 }, { 9.35, 0.44, 19.6 }, C.oak, { material = "Wood", shadow = true }) for _, z in { 18.8, 20.4 } do B(g, O, { 0.3, 0.41, 0.06 }, { 9.35, 0.2, z }, K.dark, { shadow = false }) end
	U.helmet(cf(9.35, 0.47, 19.2, 60), g, hex("#E9E4CF")) U.boots(cf(9.95, 0, 20.5, 110), g)
	for _, p in { { 14.8, 17.75 }, { 14.55, 21.35 } } do B(g, cf(p[1], 0, p[2]), { 0.3, 0.03, 0.3 }, { 0, 0.015, 0 }, BLACK, FLAT) for i = 0, 4 do Cyl(g, cf(p[1], 0, p[2]), 0.23 - i * 0.04, 0.1, { 0, 0.08 + i * 0.1, 0 }, i % 2 == 0 and hex("#F26A1B") or K.white, FLAT) end end
	F.extinguisher(cf(8.105, 0, 21.5, 90), g)
	S.spot(10.2, 17.6, 11.2, 1.6, 21.6, 7, 2.6, { y = 4.3, ceiling = SH, angle = 70, color = DAY, big = 1.5 }) S.spot(13.4, 17.6, 12.6, 1.6, 21.6, nil, nil, { y = 4.3, ceiling = SH, color = DAY, big = 1.5 })
	S.lamp(9.6, 19.6, 3.2, 90, 5.5, 1.1, DAY, { h = SH, y = 3.4, w = 0.09 })
	S.fill(13.6, 2, 19.4, 5, 0.55)
	-- low front wall ends, so the corner reads as a room
	B(g, O, { 0.5, 3.3, 0.16 }, { 15.0, 1.65, 17.3 }, red, { shadow = true }) B(g, O, { 0.35, 3.3, 0.16 }, { 8.28, 1.65, 17.3 }, red, { shadow = true }) B(g, O, { 7.1, 0.35, 0.18 }, { 11.66, 3.4, 17.3 }, red, FLAT)
	F.sign(cf(11.66, 3.4, 17.2, 180), g, { w = 3, h = 0.27, text = "Fire station (mock-up)", bg = red, color = K.white, depth = 0.02 })
end

------------------------------------------------------------------ stage for the big opening
do
	local g = kit.group("OpeningStage", G.Studio)
	local velvet = hex("#8E0F2C")
	-- platform with light edge, steps are 0.24 m: a player walks up
	B(g, O, { 5.3, 0.24, 2.9 }, { 18.15, 0.12, 20.35 }, hex("#1B1E23"), { shadow = true }) B(g, O, { 5.3, 0.02, 2.9 }, { 18.15, 0.245, 20.35 }, hex("#30353C"), { material = "Fabric", collide = false, shadow = false }) B(g, O, { 5.2, 0.04, 0.02 }, { 18.15, 0.2, 18.89 }, hex("#FFE9C4"), NEON)
	-- red carpet
	B(g, O, { 1.7, 0.016, 4.0 }, { 18.15, 0.008, 16.9 }, K.red:Lerp(K.dark, 0.12), { material = "Fabric", collide = false, shadow = false }) B(g, O, { 1.7, 0.016, 2.4 }, { 18.15, 0.262, 20.05 }, K.red:Lerp(K.dark, 0.12), { material = "Fabric", collide = false, shadow = false }) B(g, O, { 1.7, 0.26, 0.02 }, { 18.15, 0.135, 18.885 }, K.red:Lerp(K.dark, 0.2), { material = "Fabric", collide = false, shadow = false })
	for _, s in { -1, 1 } do B(g, O, { 0.04, 0.018, 4.0 }, { 18.15 + s * 0.83, 0.009, 16.9 }, hex("#D9B24A"), FLAT) end
	-- curtain in deep folds, gold hem, pelmet
	for i = 0, 25 do B(g, O, { 0.24, 3.7, 0.24 }, { 15.62 + i * 0.2025, 2.1, 21.64 - (i % 2) * 0.05 }, velvet:Lerp(i % 2 == 0 and K.red or BLACK, i % 2 == 0 and 0.12 or 0.3), { ry = 45, material = "Fabric", collide = false, shadow = false, name = "Curtain" }) end
	B(g, O, { 5.3, 0.42, 0.36 }, { 18.15, 4.0, 21.55 }, velvet:Lerp(BLACK, 0.25), { material = "Fabric", collide = false, shadow = false }) B(g, O, { 5.3, 0.05, 0.38 }, { 18.15, 3.79, 21.55 }, hex("#D9B24A"), FLAT)
	F.sign(cf(18.15, 4.0, 21.36, 180), g, { w = 3.6, h = 0.32, text = "The big opening", bg = velvet:Lerp(BLACK, 0.25), color = hex("#FFE2A0"), glow = true, depth = 0.01 })
	-- the covered wall with a bow
	B(g, O, { 2.7, 2.06, 0.3 }, { 18.15, 1.29, 21.0 }, K.white:Lerp(K.grey, 0.15), { material = "Fabric", shadow = true })
	for i = 0, 12 do B(g, O, { 0.13, 2.06, 0.13 }, { 16.86 + i * 0.215, 1.29, 20.85 }, K.white:Lerp(K.grey, i % 2 == 0 and 0.08 or 0.28), { ry = 45, material = "Fabric", collide = false, shadow = false, name = "Cloth" }) end
	B(g, O, { 2.76, 0.16, 0.42 }, { 18.15, 1.5, 20.96 }, K.red, { material = "Fabric", collide = false, shadow = false }) B(g, O, { 0.16, 2.08, 0.42 }, { 18.15, 1.3, 20.955 }, K.red, { material = "Fabric", collide = false, shadow = false })
	for _, s in { -1, 1 } do F.oval(g, O, { 0.46, 0.26, 0.14 }, { 18.15 + s * 0.24, 1.6, 20.72 }, K.red, { rz = s * 24, material = "Fabric" }) B(g, O, { 0.12, 0.5, 0.03 }, { 18.15 + s * 0.13, 1.28, 20.7 }, K.red, { rz = s * 16, material = "Fabric", collide = false, shadow = false }) end F.ball(g, O, 0.16, { 18.15, 1.56, 20.7 }, K.red:Lerp(BLACK, 0.15), FLAT)
	-- scissors on a cushion, microphone
	local P = cf(16.55, 0.25, 19.6, 160)
	B(g, P, { 0.36, 0.95, 0.36 }, { 0, 0.475, 0 }, hex("#EDE8DE"), { material = "Marble", shadow = true }) F.oval(g, P, { 0.38, 0.12, 0.38 }, { 0, 0.99, 0 }, velvet, { material = "Fabric" }) for _, s in { -1, 1 } do B(g, P, { 0.02, 0.01, 0.24 }, { 0, 1.055, 0.03 }, hex("#E8B23A"), { ry = s * 11, collide = false, shadow = false, material = "Metal" }) Cyl(g, P, 0.06, 0.012, { s * 0.035, 1.055, -0.1 }, hex("#E8B23A"), METAL) end
	local M = cf(19.7, 0.25, 19.5) Cyl(g, M, 0.26, 0.025, { 0, 0.0125, 0 }, BLACK, FLAT) Cyl(g, M, 0.025, 1.35, { 0, 0.68, 0 }, BLACK, METAL) B(g, M, { 0.05, 0.05, 0.16 }, { 0, 1.38, -0.03 }, BLACK, { rx = -25, collide = false, shadow = false }) F.ball(g, M, 0.07, { 0, 1.42, -0.12 }, hex("#7E858E"), METAL)
	U.ropes(g, { { 17.1, 15.4 }, { 17.1, 17.0 }, { 17.1, 18.55 } }) U.ropes(g, { { 19.2, 15.4 }, { 19.2, 17.0 }, { 19.2, 18.55 } })
	-- balloons
	for i, b in { { 15.75, 2.4 }, { 15.98, 2.72 }, { 16.2, 2.35 }, { 20.1, 2.4 }, { 20.32, 2.75 }, { 20.52, 2.32 } } do F.oval(g, O, { 0.3, 0.37, 0.3 }, { b[1], b[2], 20.3 }, i % 3 == 1 and K.red or (i % 3 == 2 and K.white or hex("#E8B23A")), { shadow = false }) R.on(g, O).rod("String", { b[1], b[2] - 0.18, 20.3 }, { i <= 3 and 16.0 or 20.3, 0.25, 20.3 }, 0.008, K.white) end
	U.stageLight(16.4, RIG, 16.8, { 17.6, 1.4, 21 }, g, WARM, { range = 9, brightness = 5, angle = 70, shadows = true }) U.stageLight(19.9, RIG, 16.8, { 18.8, 1.4, 21 }, g, hex("#FFD9A6"), { range = 9, brightness = 4, angle = 70 }) U.stageLight(18.15, RIG, 16.8, { 18.15, 1.2, 20 }, g, hex("#FF5A78"))
	B(g, O, { 5.6, 0.05, 0.05 }, { 18.15, RIG + 0.05, 16.8 }, hex("#4A515B"), { shape = "Cylinder", collide = false, shadow = false, material = "Metal" })
	for _, x in { 16.4, 18.15, 19.9 } do B(g, O, { 0.1, 0.1, 0.1 }, { x, RIG, 16.8 }, hex("#4A515B"), METAL) end
end

------------------------------------------------------------------ IT Solutions: steel blue, cable trays, LEDs, one very warm corner
do
	local g = G.ITSolutions
	local blue, ice, navy, steel = hex("#4FB6FF"), hex("#BFE6FF"), hex("#1B2A38"), hex("#8D949C")
	local cables = { K.red, C.sky, C.yellow, hex("#3BE07A"), hex("#E9ECEF") }
	S.tiles(-26, 10.7, -8, 22, 1.8, 1.8, { hex("#808D9A"), hex("#6D7A87"), hex("#87939F") }, 4, "SmoothPlastic", 1)
	S.joints(-26, 10.7, -8, 22, 1.8, hex("#5E6A76"))
	local function glowLight(x, y, z, r, br, color) S.fill(x, y, z, r, br, color) end
	-- cable tray with bundles, hanging from the ceiling
	local function tray(x1, z1, x2, z2, y)
		local fr, len = Shell.frame(x1, z1, x2, z2)
		for i = 0, math.floor(len / 1.3) do B(g, fr, { 0.05, 0.025, 0.42 }, { 0.2 + i * 1.3, y, 0 }, steel, METAL) end for _, s in { -1, 1 } do B(g, fr, { len, 0.1, 0.02 }, { len / 2, y + 0.04, s * 0.21 }, steel, METAL) end
		for i, col in cables do B(g, fr, { len, 0.05, 0.05 }, { len / 2, y + 0.035, -0.21 + i * 0.07 }, col, { shape = "Cylinder", collide = false, shadow = false, name = "Bundle" }) end
		local n = math.max(1, math.floor(len / 2.6))
		for i = 0, n do Cyl(g, fr, 0.014, IH - y, { 0.3 + i * (len - 0.6) / n, (IH + y) / 2, -0.2 }, hex("#5B626B"), FLAT) end
	end
	-- cold aisle: perforated floor, racks look at the glass to the corridor
	do
		local a = kit.group("ColdAisle", g)
		for i = 0, 7 do
			local x = -18.9 + i * 1.2
			local p = B(a, O, { 1.17, 0.012, 0.57 }, { x, 0.006, 7.7 }, hex("#C3C8CE"), { collide = false, shadow = false, material = "Metal", name = "FloorGrid" })
			local it = {} for k = 0, 6 do table.insert(it, { 0.08, 0.08 + k * 0.125, 0.84, 0.06, bg = hex("#4A515B") }) end
			F.draw(p, "Top", it, false, 40)
		end
		for i = 0, 11 do U.rack(cf(-18.95 + i * 0.63, 0, 9.35, 180), a, i + 1, { cables = i % 2 == 0 }) end
		-- their backs, seen from the room through the glass
		for i = 0, 11 do
			local p = B(a, O, { 0.56, 1.92, 0.014 }, { -18.95 + i * 0.63, 1.03, 9.81 }, hex("#2A3038"), FLAT)
			F.draw(p, "Back", U.art.rackBack(i + 1), false, 60)
			if i % 2 == 0 then U.led(a, O, { 0.03, 0.03, 0.006 }, { -18.74 + i * 0.63, 1.9, 9.82 }, i % 4 == 0 and hex("#3BE07A") or blue, 0.6 + i * 0.15) end
		end
		local Q = cf(-10.95, 0, 9.35, 180)
		B(a, Q, { 0.95, 2.05, 0.9 }, { 0, 1.025, 0 }, hex("#C9CED4"), { shadow = true }) for k = 0, 9 do B(a, Q, { 0.8, 0.03, 0.02 }, { 0, 0.35 + k * 0.09, 0.455 }, hex("#5B626B"), FLAT) end
		local d = B(a, Q, { 0.34, 0.2, 0.012 }, { 0, 1.65, 0.455 }, BLACK, FLAT) F.draw(d, "Back", { { 0, 0, 1, 1, bg = hex("#0F1C2B") }, { 0.1, 0.1, 0.8, 0.5, text = "18.0 C", color = blue }, { 0.1, 0.65, 0.8, 0.25, text = "bring a jacket", color = K.white, bold = false } }, true)
		for _, y in { 2.85, 3.1 } do B(a, O, { 9.6, 0.12, 0.12 }, { -14.6, y, 10.2 }, y < 3 and hex("#3F86B8") or K.red:Lerp(K.dark, 0.1), { shape = "Cylinder", collide = false, shadow = false, material = "Metal" }) end
		-- cable tray over the racks with bundles
		B(a, O, { 9.4, 0.03, 0.4 }, { -14.6, 2.45, 9.4 }, steel, METAL) for _, z in { 9.21, 9.59 } do B(a, O, { 9.4, 0.09, 0.02 }, { -14.6, 2.49, z }, steel, METAL) end
		for i, col in cables do B(a, O, { 9.3, 0.04, 0.04 }, { -14.6, 2.485, 9.2 + i * 0.065 }, col, { shape = "Cylinder", collide = false, shadow = false }) end
		for i = 0, 4 do Cyl(a, O, 0.015, IH - 2.45, { -18.8 + i * 2.1, (IH + 2.45) / 2, 9.4 }, hex("#5B626B"), FLAT) end
		-- blue light lines and lamps in the aisle
		B(a, O, { 9.6, 0.03, 0.04 }, { -14.6, 0.05, 8.86 }, blue, NEON) B(a, O, { 9.6, 0.03, 0.04 }, { -14.6, 2.12, 8.87 }, blue, NEON) B(a, O, { 9.6, 0.03, 0.03 }, { -14.6, 2.12, 9.84 }, blue, NEON)
		S.lamp(-17, 7.5, 3.6, 0, 6, 1.1, COLD, { h = IH, w = 0.12 }) S.lamp(-12.4, 7.5, 3.6, 0, 6, 1.1, COLD, { h = IH, w = 0.12 })
		S.fill(-14.6, 1.6, 7.6, 7, 0.7, hex("#7CC4FF"))
		F.sign(cf(-14.6, 2.95, 6.06, 180), a, { w = 3.4, h = 0.34, text = "Cold aisle. The goblin counts the lights.", bg = hex("#1F3340"), color = K.white, glow = true, depth = 0.02 })
		F.sign(cf(-14.6, 2.95, 5.93, 180), a, { w = 3.4, h = 0.34, text = "Do not feed the servers", bg = hex("#1F3340"), color = K.white, glow = true, depth = 0.02 })
	end

	-- status screens over the aisle glass, workbench under them, two desks that watch them
	B(g, O, { 7.0, 0.06, 0.06 }, { -16.2, 3.42, 11.0 }, hex("#3B424B"), METAL) for _, x in { -19.4, -16.2, -13.0 } do Cyl(g, O, 0.03, IH - 3.4, { x, (IH + 3.4) / 2, 11.0 }, hex("#3B424B"), FLAT) end
	for i, items in {
		U.art.status("Servers", { { "R1 to R6: fine", K.green }, { "R7: talks to the goblin", C.yellow }, { "R8 to R12: fine", K.green } }), U.art.wave(hex("#3BE07A")),
		U.art.status("Tickets", { { "Printer is sad", K.red }, { "Mouse has no cheese", C.yellow }, { "Have you tried again?", K.green } }),
		U.art.status("Backup", { { "Yesterday: OK", K.green }, { "Today: OK", K.green }, { "Tomorrow: also OK", C.sky } }),
	} do U.screen(cf(-18.75 + (i - 1) * 1.7, 2.92, 11.05, 0, 8), g, 1.6, 0.92, items) end
	B(g, O, { 6.8, 0.025, 0.025 }, { -16.2, 2.4, 11.03 }, blue, NEON)
	for _, x in { -19.55, -12.85 } do B(g, O, { 0.03, 1.06, 0.03 }, { x, 2.9, 11.02 }, hex("#3B424B"), METAL) end
	U.workbench(cf(-16.8, 0, 11.22), g, 3.4, { peg = false })
	F.monitor(cf(-17.7, 0.905, 11.08), g, { style = 2 }) F.laptop(cf(-16.9, 0.905, 11.25, 8), g).Name = "BenchLaptop" F.mug(cf(-15.3, 0.905, 11.45), g, K.red)
	U.led(g, O, { 0.03, 0.02, 0.03 }, { -15.7, 0.93, 11.3 }, hex("#3BE07A"), 1.2) B(g, O, { 0.44, 0.045, 0.3 }, { -15.8, 0.93, 11.15 }, hex("#30363E"), FLAT) -- an open switch
	F.barStool(cf(-16.9, 0, 12.05), g, hex("#3F86B8"))
	for i, x in { -18.0, -16.2 } do F.officeDesk(cf(x, 0, 13.75), g, { w = 1.7, monitors = 2, style = i * 2, accent = i == 1 and blue or K.red, mug = i == 1 and K.red or K.white, plant = i == 2, top = hex("#3A4048") }) end
	F.plant(cf(-19.35, 0, 13.6), g, { kind = "ficus", h = 1.9 })

	-- ceiling: trays, dark baffles, light lines
	tray(-25.7, 12.6, -8.2, 12.6, 3.75) tray(-20.6, 12.8, -20.6, 21.7, 3.75)
	for i = 0, 6 do B(G.Ceiling, O, { 0.06, 0.24, 4.6 }, { -19 + i * 1.7, IH - 0.13, 16.0 }, i % 3 == 0 and hex("#3F86B8") or hex("#2F3E4C"), { material = "Fabric", collide = false, shadow = false, name = "Baffle" }) end
	S.lamp(-22.75, 9.6, 4.2, 0, 8, 1.6, DAY, { h = IH, w = 0.1 }) S.lamp(-22.6, 17.6, 5.6, 90, 9, 1.7, COLD, { h = IH, w = 0.1 }) S.lamp(-16, 18.2, 6.2, 0, 9, 1.6, DAY, { h = IH, w = 0.1 }) S.lamp(-14.2, 13.3, 6, 0, 9, 1.7, DAY, { h = IH, w = 0.1 })
	glowLight(-21, 2.0, 14.6, 12, 1.15, hex("#DDEBFF")) glowLight(-13.5, 2.0, 15.6, 12, 1.1, hex("#EEF3FF"))

	-- station Rack & Route: behind the open racks
	do
		local s = kit.group("RackRouteSet", g)
		B(s, O, { 6.2, IH - 0.1, 0.03 }, { -22.75, IH / 2, 6.09 }, navy, FLAT) for i = 0, 4 do B(s, O, { 0.05, IH - 0.1, 0.02 }, { -25.4 + i * 1.325, IH / 2, 6.115 }, hex("#2B3D4F"), FLAT) end
		for _, q in { -1, 1 } do -- light gate and two thick cable ducts around the board
			local x = -22.75 + q * 2.76
			B(s, O, { 0.24, 3.85, 0.3 }, { x, 1.93, 6.35 }, hex("#3B4550"), { shadow = false }) for k = 0, 7 do B(s, O, { 0.2, 0.02, 0.012 }, { x, 0.35 + k * 0.45, 6.505 }, hex("#22292F"), FLAT) end
			B(s, O, { 0.03, 3.7, 0.03 }, { x - q * 0.13, 1.9, 6.45 }, blue, NEON)
		end
		B(s, O, { 5.76, 0.2, 0.34 }, { -22.75, 3.83, 6.35 }, hex("#3B4550"), FLAT) B(s, O, { 5.3, 0.03, 0.03 }, { -22.75, 3.71, 6.5 }, blue, NEON)
		F.sign(cf(-22.75, 3.83, 6.53), s, { w = 3.0, h = 0.17, text = "Back side. This is where the truth is.", bg = hex("#3B4550"), color = K.white, glow = true, depth = 0.01 })
		B(s, O, { 5.3, 0.14, 0.42 }, { -22.75, 0.07, 6.35 }, hex("#2B3036"), { shadow = false })
		for i = 0, 2 do U.rackBack(cf(-25.37, 0, 8.9 + i * 0.64, 90), s, i + 1) U.rackBack(cf(-20.06, 0, 8.9 + i * 0.64, -90), s, i + 5) end
		-- drums, coils, trolley with label printer and zip ties
		U.drum(cf(-25.2, 0, 10.75, 20), s, 0.62, hex("#2F6E9E")) U.drum(cf(-20.35, 0, 10.35, 75), s, 0.5, K.red:Lerp(K.dark, 0.2)) U.coil(cf(-24.35, 0, 7.75), s, 0.42, C.yellow, 3) U.coil(cf(-21.1, 0, 7.6), s, 0.4, hex("#3BA565"), 3)
		local T = cf(-24.62, 0, 9.35, 78)
		for _, y in { 0.35, 0.82 } do B(s, T, { 0.62, 0.03, 0.4 }, { 0, y, 0 }, hex("#5B656F"), { collide = false, shadow = false, material = "Metal" }) end for _, x in { -0.29, 0.29 } do for _, z in { -0.18, 0.18 } do B(s, T, { 0.025, 0.9, 0.025 }, { x, 0.47, z }, steel, METAL) end end
		B(s, T, { 0.62, 0.9, 0.4 }, { 0, 0.45, 0 }, K.white, { t = 1, shadow = false })
		local pr = B(s, T, { 0.24, 0.15, 0.2 }, { -0.14, 0.91, 0 }, hex("#E9E5DC"), FLAT) F.draw(pr, "Back", { { 0.1, 0.12, 0.5, 0.35, bg = hex("#BFD8A8") }, { 0.14, 0.17, 0.42, 0.25, text = "PORT 7" }, { 0.7, 0.2, 0.18, 0.2, bg = K.red, corner = 0.5 }, { 0.1, 0.62, 0.8, 0.12, bg = BLACK } }) B(s, T, { 0.14, 0.004, 0.16 }, { -0.14, 0.87, 0.17 }, K.white, { collide = false, shadow = false, rx = 14 })
		for i = 0, 5 do B(s, T, { 0.008, 0.008, 0.26 }, { 0.1 + (i % 3) * 0.03, 0.842 + i * 0.004, -0.02 }, i % 3 == 0 and K.red or BLACK, { ry = i * 9 - 34, collide = false, shadow = false, name = "ZipTie" }) end
		Cyl(s, T, 0.12, 0.05, { 0.2, 0.86, 0.1 }, C.yellow, FLAT) U.coil(T * cf(0, 0.37, 0), s, 0.3, C.sky, 3)
		F.poster(cf(-19.6, 1.75, 10.12, -90), s, { w = 0.55, h = 0.75, title = "Label it", sub = "or guess forever", bg = hex("#1F4A66"), art = { { 0.2, 0.62, 0.6, 0.14, bg = K.white, corner = 0.1 }, { 0.26, 0.65, 0.48, 0.08, text = "???" } } })
		glowLight(-22.75, 2.4, 8.4, 6, 0.8, ice)
	end

	-- station Server Tetris: cold aisle with empty hosts
	do
		local s = kit.group("ServerTetrisSet", g)
		B(s, O, { 0.02, IH - 0.05, 8.5 }, { -25.835, IH / 2, 17.55 }, hex("#1F4A66"), FLAT)
		for i = 0, 5 do B(s, O, { 0.02, IH - 0.05, 0.04 }, { -25.82, IH / 2, 14.05 + i * 1.42 }, hex("#2C6388"), FLAT) end
		for i, z in { 13.45, 14.07, 21.42 } do U.rack(cf(-25.38, 0, z, 90), s, i + 12, { cables = false }) end
		-- light portal of the aisle
		for _, z in { 14.56, 20.95 } do B(s, O, { 0.08, 3.86, 0.08 }, { -24.95, 1.93, z }, hex("#2B3D4F"), { shadow = false, collide = false }) B(s, O, { 0.03, 3.8, 0.03 }, { -24.9, 1.92, z }, ice, NEON) end
		B(s, O, { 0.08, 0.08, 6.4 }, { -24.95, 3.88, 17.755 }, hex("#2B3D4F"), FLAT) B(s, O, { 0.03, 0.03, 6.4 }, { -24.9, 3.83, 17.755 }, ice, NEON)
		B(s, O, { 0.04, 0.03, 6.3 }, { -24.9, 0.02, 17.755 }, blue, NEON)
		for i = 0, 4 do
			local p = B(s, O, { 0.57, 0.012, 1.17 }, { -24.5, 0.006, 15.2 + i * 1.2 }, hex("#C3C8CE"), { collide = false, shadow = false, material = "Metal", name = "FloorGrid" })
			local it = {} for k = 0, 6 do table.insert(it, { 0.08, 0.08 + k * 0.125, 0.84, 0.06, bg = k % 2 == 0 and hex("#3C5D78") or hex("#4A515B") }) end F.draw(p, "Top", it, false, 40)
		end
		U.serverLift(cf(-23.9, 0, 21.3, 96), s)
		F.carton(cf(-24.35, 0, 13.6, 82), s, { 0.62, 0.42, 0.5 }) F.carton(cf(-24.38, 0.42, 13.62, 96), s, { 0.5, 0.34, 0.42 }) F.carton(cf(-23.65, 0, 13.35, 70), s, { 0.5, 0.36, 0.44 })
		F.carton(cf(-22.2, 0, 21.45, 8), s, { 0.7, 0.45, 0.5 }) F.carton(cf(-21.4, 0, 21.5, -6), s, { 0.6, 0.4, 0.5 }) F.carton(cf(-21.85, 0.45, 21.45, 14), s, { 0.5, 0.36, 0.4 })
		glowLight(-23.6, 1.8, 17.6, 7, 0.9, hex("#8CCBFF"))
	end

	-- station Packet Gate: the firewall, taken literally
	do
		local s = kit.group("PacketGateSet", g)
		local brick, brick2, stone = hex("#8E4438"), hex("#A3564A"), hex("#C9C2B6")
		B(s, O, { 9.2, IH - 0.02, 0.05 }, { -16, IH / 2, 21.835 }, brick, { material = "Brick", collide = false, shadow = false })
		for i = 0, 19 do B(s, O, { 0.36, 0.13, 0.02 }, { -20.3 + (i * 29 % 25) * 0.357 + (i % 2) * 0.17, 0.2 + (i * 11 % 26) * 0.16, 21.81 }, i % 3 == 0 and brick:Lerp(K.dark, 0.25) or brick2, { material = "Brick", collide = false, shadow = false, name = "BrickStone" }) end
		-- towers and merlons
		for _, q in { -1, 1 } do
			local x = -16 + q * 4.06
			-- glowing data tunnel: rings that get smaller
			for k = 0, 3 do
				Cyl(s, cf(x, 1.7, 21.79 - k * 0.006, 0, 90), 1.1 - k * 0.24, 0.012, { 0, 0, 0 }, ({ blue, hex("#3BE07A"), blue, ice })[k + 1], NEON)
				Cyl(s, cf(x, 1.7, 21.787 - k * 0.006, 0, 90), 1.03 - k * 0.24, 0.012, { 0, 0, 0 }, ({ hex("#0D1C2A"), hex("#0B1722"), hex("#081019"), hex("#05090E") })[k + 1], FLAT)
			end
			for k = 0, 13 do local a = k * 360 / 14 B(s, cf(x, 1.7, 21.74) * cf(0, 0, 0, 0, 0, a), { 0.27, 0.13, 0.14 }, { 0, 0.62, 0 }, k % 2 == 0 and stone or stone:Lerp(K.dark, 0.18), { material = "Slate", collide = false, shadow = false, name = "Arch" }) end
			for k = 0, 2 do U.led(s, O, { 0.14, 0.05, 0.05 }, { x - 0.2 + k * 0.2, 1.56 + (k % 2) * 0.22, 21.74 }, k == 1 and C.yellow or hex("#3BE07A"), 0.8 + k * 0.5) end
			F.sign(cf(x, 2.68, 21.77, 180), s, { w = 1.0, h = 0.24, text = q == 1 and "Internet" or "Our network", bg = hex("#2A1D18"), color = q == 1 and C.yellow or ice, glow = true, depth = 0.03 })
			-- barrier pole
			local P = cf(-16 + q * 3.55, 0, 20.35)
			B(s, P, { 0.24, 1.0, 0.24 }, { 0, 0.5, 0 }, hex("#30363E"), { shadow = true }) B(s, P, { 0.25, 0.1, 0.25 }, { 0, 0.86, 0 }, C.yellow, FLAT) U.led(s, P, { 0.08, 0.08, 0.08 }, { 0, 1.05, 0 }, q == 1 and K.red or hex("#3BE07A"), 1.1)
			for k = 0, 6 do B(s, P * cf(0, 0.92, -0.02, 0, 0, q * -72), { 0.24, 0.07, 0.05 }, { q * (0.16 + k * 0.24), 0, -0.13 }, k % 2 == 0 and K.red or K.white, FLAT) end
		end
		for i = 0, 11 do B(s, O, { 0.42, 0.34, 0.3 }, { -20.2 + i * 0.764, 4.17, 21.68 }, i % 2 == 0 and stone or stone:Lerp(K.dark, 0.1), { material = "Slate", collide = false, shadow = false, name = "Merlon" }) end
		B(s, O, { 9.2, 0.1, 0.34 }, { -16, 3.97, 21.66 }, stone, { material = "Slate", collide = false, shadow = false })
		B(s, O, { 9.0, 0.04, 0.03 }, { -16, 0.03, 21.72 }, hex("#FF8A2B"), NEON) B(s, O, { 9.0, 0.03, 0.03 }, { -16, 3.9, 21.62 }, hex("#FFC27A"), NEON)
		-- stamp desk of the gate keeper
		local D = cf(-12.35, 0, 19.2, 200)
		B(s, D, { 1.1, 0.06, 0.6 }, { 0, 0.98, 0 }, C.walnut, { material = "Wood", shadow = true }) B(s, D, { 1.0, 0.95, 0.5 }, { 0, 0.475, 0 }, hex("#5A2F28"), { material = "Wood", shadow = true })
		F.sign(D * cf(0, 0.6, 0.255), s, { w = 0.8, h = 0.24, text = "Papers, please. JSON is fine.", bg = hex("#2A1D18"), color = hex("#E8B23A"), depth = 0.01 })
		for i, col in { K.red, K.green } do Cyl(s, D, 0.09, 0.04, { -0.35 + i * 0.18, 1.03, 0.1 }, col, FLAT) Cyl(s, D, 0.035, 0.12, { -0.35 + i * 0.18, 1.1, 0.1 }, C.oak, FLAT) F.ball(s, D, 0.06, { -0.35 + i * 0.18, 1.17, 0.1 }, C.oak, FLAT) end
		for i = 0, 4 do B(s, D, { 0.21, 0.006, 0.15 }, { 0.28, 1.014 + i * 0.006, 0.05 }, i == 4 and hex("#FFF8E6") or K.white, { ry = i * 7 - 12, collide = false, shadow = false }) end
		F.mug(D * cf(0.45, 1.01, -0.15), s, K.red)
		-- rules on an easel
		local E = cf(-19.75, 0, 19.0, 145)
		local pen = R.on(s, E)
		for _, q in { -1, 1 } do pen.rod("Leg", { q * 0.38, 0, 0.12 }, { q * 0.12, 1.95, -0.06 }, 0.04, C.oak, "Wood") end pen.rod("Leg", { 0, 0, -0.4 }, { 0, 1.85, -0.08 }, 0.04, C.oak, "Wood")
		local r = B(s, E, { 0.86, 1.05, 0.03 }, { 0, 1.32, 0.06 }, hex("#22302A"), { collide = false, shadow = false, rx = -5 })
		F.draw(r, "Back", { { 0, 0, 1, 1, bg = hex("#8A6238") }, { 0.04, 0.03, 0.92, 0.94, bg = hex("#22302A") }, { 0.1, 0.06, 0.8, 0.13, text = "House rules", color = C.yellow }, { 0.1, 0.24, 0.8, 0.09, text = "1. Knock first", color = K.white, align = "Left", bold = false }, { 0.1, 0.37, 0.8, 0.09, text = "2. Say what you want", color = K.white, align = "Left", bold = false }, { 0.1, 0.5, 0.8, 0.09, text = "3. No free prizes", color = K.white, align = "Left", bold = false }, { 0.1, 0.63, 0.8, 0.09, text = "4. No princes", color = K.white, align = "Left", bold = false }, { 0.1, 0.8, 0.8, 0.09, text = "Default: no.", color = hex("#FF9C84"), align = "Left" } })
		glowLight(-16, 1.4, 20.2, 7, 0.9, hex("#FFB27A"))
	end

	-- the red lever of patch night (exam)
	do
		local s = kit.group("PatchNight", g)
		local P = cf(-12.35, 0, 11.05)
		local red = K.red:Lerp(K.dark, 0.1)
		B(s, P, { 1.0, 2.1, 0.42 }, { 0, 1.05, 0 }, red, { shadow = true }) B(s, P, { 1.06, 0.08, 0.48 }, { 0, 2.12, 0 }, hex("#22262C"), FLAT) B(s, P, { 1.06, 0.12, 0.48 }, { 0, 0.06, 0 }, hex("#22262C"), FLAT)
		for i = 0, 6 do B(s, P, { 0.1, 0.09, 0.012 }, { -0.42 + i * 0.14, 1.72, 0.216 }, i % 2 == 0 and C.yellow or BLACK, FLAT) B(s, P, { 0.1, 0.09, 0.012 }, { -0.42 + i * 0.14, 0.42, 0.216 }, i % 2 == 0 and C.yellow or BLACK, FLAT) end
		F.sign(P * cf(0, 1.92, 0.222), s, { w = 0.9, h = 0.2, text = "PATCH NIGHT", bg = red, color = K.white, glow = true, depth = 0.012 })
		F.sign(P * cf(0, 0.25, 0.222), s, { w = 0.86, h = 0.14, text = "Pull only with snacks.", bg = red, color = K.white, depth = 0.012 })
		B(s, P, { 0.86, 1.06, 0.03 }, { 0, 1.09, 0.215 }, hex("#30363E"), METAL) B(s, P, { 0.12, 0.8, 0.02 }, { 0, 1.09, 0.235 }, BLACK, FLAT)
		F.sign(P * cf(-0.27, 1.45, 0.24), s, { w = 0.28, h = 0.1, text = "later", bg = hex("#30363E"), color = hex("#3BE07A"), depth = 0.01 }) F.sign(P * cf(-0.27, 0.75, 0.24), s, { w = 0.28, h = 0.1, text = "NOW", bg = hex("#30363E"), color = C.yellow, depth = 0.01 })
		local pen = R.on(s, P)
		pen.cyl("Hub", 0.02, 0.02, { 0, 1.09, 0.24 }, steel, "Metal") for _, q in { -1, 1 } do pen.box("Cheek", { 0.04, 0.26, 0.14 }, { q * 0.09, 1.09, 0.3 }, steel, "Metal") end
		pen.rod("Lever", { 0, 1.09, 0.28 }, { 0, 1.5, 0.62 }, 0.05, hex("#D3D8DD"), "Metal") F.ball(s, P, 0.15, { 0, 1.55, 0.66 }, K.red, { collide = false, material = "Neon" })
		for i = 0, 3 do U.led(s, P, { 0.06, 0.06, 0.03 }, { 0.3, 0.8 + i * 0.19, 0.235 }, i == 3 and K.red or C.yellow, 0.5 + i * 0.3) end
		B(s, P, { 1.5, 0.01, 1.0 }, { 0, 0.006, 0.85 }, hex("#22262C"), FLAT) for i = 0, 4 do B(s, P, { 0.14, 0.012, 0.9 }, { -0.6 + i * 0.3, 0.008, 0.85 }, C.yellow, { ry = 25, collide = false, shadow = false }) end
		B(s, P, { 0.14, 0.1, 0.14 }, { 0.32, 2.21, 0 }, BLACK, FLAT) Cyl(s, P, 0.12, 0.14, { 0.32, 2.33, 0 }, C.yellow, NEON)
	end

	-- the corner of the goblin hero, seen from the Piazza
	do
		local h = kit.group("GoblinCorner", g)
		local wood, dark, gold, rune = hex("#6B4A2B"), hex("#3A2516"), hex("#E8B23A"), hex("#5CF2E3")
		Cyl(h, O, 3.1, 0.014, { -9.8, 0.007, 19.7 }, hex("#5B2434"), { material = "Fabric", collide = false, shadow = false }) Cyl(h, O, 2.8, 0.018, { -9.8, 0.009, 19.7 }, hex("#7A2C40"), { material = "Fabric", collide = false, shadow = false })
		-- rune plate: here he stands
		local N = cf(-9.95, 0, 18.9)
		Cyl(h, N, 1.12, 0.03, { 0, 0.018, 0 }, gold, METAL) Cyl(h, N, 1.04, 0.034, { 0, 0.018, 0 }, hex("#1E2B2A"), FLAT) Cyl(h, N, 0.86, 0.036, { 0, 0.018, 0 }, rune, NEON) Cyl(h, N, 0.8, 0.038, { 0, 0.018, 0 }, hex("#1E2B2A"), FLAT)
		for i = 0, 7 do B(h, N * cf(0, 0, 0, i * 45), { i % 2 == 0 and 0.05 or 0.14, 0.006, 0.05 }, { 0, 0.037, 0.475 }, rune, NEON) end
		U.throne(cf(-10.0, 0, 20.75, 150), h)
		local Q = cf(-8.5, 0, 18.05, -90) -- stand with the cape for Mondays
		local pen = R.on(h, Q)
		pen.cyl("Stand", 0.05, 1.9, { 0, 0.95, 0 }, wood, "Wood") pen.cyl("Foot", 0.42, 0.04, { 0, 0.02, 0 }, dark, "Wood") pen.rod("Hook", { -0.28, 1.8, 0 }, { 0.28, 1.8, 0 }, 0.035, gold, "Metal")
		for i = 0, 4 do pen.box("Cape", { 0.13, 1.25 - math.abs(i - 2) * 0.05, 0.05 }, { -0.24 + i * 0.12, 1.13, 0.07 + (i % 2) * 0.03 }, i % 2 == 0 and hex("#2F5F8A") or hex("#234A6E"), "Fabric", nil, { 0, 3, (i - 2) * -2.5 }) end pen.box("Collar", { 0.5, 0.1, 0.12 }, { 0, 1.76, 0.06 }, gold, "Metal")
		F.sign(Q * cf(0, 1.95, 0.03), h, { w = 0.5, h = 0.12, text = "Cape for Mondays", bg = dark, color = gold, depth = 0.02 })
		-- banners left and right of the sign, tapestry colours
		B(h, O, { 3.3, IH - 0.05, 0.03 }, { -9.75, IH / 2, 21.84 }, hex("#33231C"), { material = "WoodPlanks", collide = false, shadow = false })
		F.sign(cf(-9.7, 3.3, 21.8, 180), h, { w = 2.4, h = 0.42, text = "Home of the legend", bg = dark, color = gold, depth = 0.04 }) B(h, O, { 2.5, 0.03, 0.03 }, { -9.7, 3.06, 21.78 }, rune, NEON)
		for _, x in { -8.42, -10.98 } do
			B(h, O, { 0.6, 1.7, 0.02 }, { x, 2.0, 21.8 }, hex("#7A2C40"), { material = "Fabric", collide = false, shadow = false }) B(h, O, { 0.68, 0.05, 0.05 }, { x, 2.87, 21.79 }, gold, METAL) B(h, O, { 0.44, 0.44, 0.018 }, { x, 1.15, 21.8 }, hex("#7A2C40"), { rz = 45, material = "Fabric", collide = false, shadow = false })
			local m = B(h, O, { 0.44, 0.44, 0.01 }, { x, 2.1, 21.785 }, gold, FLAT) F.draw(m, "Front", { { 0, 0, 1, 1, bg = hex("#7A2C40") }, { 0.1, 0.1, 0.8, 0.8, bg = gold, corner = 0.5 }, { 0.18, 0.18, 0.64, 0.64, bg = hex("#7A2C40"), corner = 0.5 }, { 0.3, 0.32, 0.4, 0.1, bg = gold }, { 0.3, 0.46, 0.4, 0.1, bg = gold }, { 0.3, 0.6, 0.4, 0.1, bg = gold } })
		end
		-- treasure: broken disks, runes in a barrel
		B(h, O, { 0.7, 0.34, 0.44 }, { -11.35, 0.17, 20.35 }, wood, { material = "Wood", ry = -30, shadow = true }) B(h, O, { 0.72, 0.05, 0.46 }, { -11.35, 0.2, 20.35 }, gold, { material = "Metal", ry = -30, collide = false, shadow = false })
		for i = 0, 7 do B(h, O, { 0.15, 0.03, 0.1 }, { -11.55 + (i * 5 % 8) * 0.06, 0.36 + math.floor(i / 3) * 0.035, 20.25 + (i * 3 % 5) * 0.05 }, i % 2 == 0 and hex("#C9CED4") or gold, { ry = i * 47, collide = false, shadow = false, material = "Metal" }) end
		Cyl(h, O, 0.12, 0.1, { -8.5, 0.62, 20.9 }, rune, NEON) Cyl(h, O, 0.3, 0.55, { -8.5, 0.28, 20.9 }, dark, { material = "Wood", shadow = false })
		local glow = B(h, O, { 0.05, 0.05, 0.05 }, { -10.2, 2.1, 19.3 }, blue, { t = 1, collide = false, shadow = false, name = "Fill" }) kit.light(glow, { range = 13, brightness = 1.1, color = hex("#FFC98A") })
		-- showcase with trophies on the glass to the Piazza
		local V = cf(-8.42, 0, 16.55, -90)
		B(h, V, { 1.9, 0.8, 0.46 }, { 0, 0.4, 0 }, dark, { material = "Wood", shadow = true }) B(h, V, { 1.94, 0.05, 0.5 }, { 0, 0.82, 0 }, gold, METAL)
		for _, x in { -0.93, 0.93 } do B(h, V, { 0.04, 1.35, 0.44 }, { x, 1.52, 0 }, dark, { material = "Wood", collide = false, shadow = false }) end B(h, V, { 1.94, 0.06, 0.5 }, { 0, 2.21, 0 }, dark, { material = "Wood", collide = false, shadow = false }) B(h, V, { 1.8, 0.02, 0.4 }, { 0, 1.55, 0 }, K.glass, { material = "Glass", t = 0.5, collide = false, shadow = false }) B(h, V, { 1.8, 0.02, 0.03 }, { 0, 2.17, 0.15 }, WARM, NEON)
		B(h, V, { 1.86, 1.34, 0.02 }, { 0, 1.52, 0.22 }, K.glass, { material = "Glass", t = 0.88, collide = false, shadow = false }) B(h, V, { 1.9, 2.2, 0.46 }, { 0, 1.1, 0 }, K.white, { t = 1, shadow = false })
		for i, t in { { "Longest uptime", "4012 days" }, { "Fewest words", "Meeting record" }, { "Cable hero", "0 knots" }, { "Restart cup", "off and on" }, { "Saved USB sticks", "31 of 31" }, { "Best stare", "server gave up" } } do
			local x, y = -0.6 + ((i - 1) % 3) * 0.6, i <= 3 and 0.845 or 1.56
			local col = i % 3 == 1 and gold or (i % 3 == 2 and hex("#C9CED4") or hex("#C2703D"))
			local W = V * cf(x, y, -0.02)
			B(h, W, { 0.2, 0.05, 0.14 }, { 0, 0.025, 0 }, BLACK, FLAT)
			if i == 1 then -- a golden server
				B(h, W, { 0.2, 0.3, 0.13 }, { 0, 0.21, 0 }, gold, METAL) for k = 0, 3 do B(h, W, { 0.16, 0.02, 0.01 }, { 0, 0.11 + k * 0.065, 0.067 }, dark, FLAT) end F.ball(h, W, 0.07, { 0, 0.4, 0 }, rune, NEON)
			else
				Cyl(h, W, 0.04, 0.12, { 0, 0.11, 0 }, col, METAL) F.oval(h, W, { 0.19, 0.24, 0.19 }, { 0, 0.26, 0 }, col, { material = "Metal", shadow = false }) Cyl(h, W, 0.2, 0.03, { 0, 0.33, 0 }, col, METAL)
				for _, q in { -1, 1 } do B(h, W, { 0.02, 0.12, 0.03 }, { q * 0.125, 0.27, 0 }, col, METAL) end
			end
			F.sign(W * cf(0, 0.02, 0.17), h, { w = 0.42, h = 0.11, text = t[1] .. ": " .. t[2], bg = dark, color = gold, depth = 0.008 })
		end
		-- snack corner: small fridge, Jause board, stool
		local J = cf(-8.4, 0, 14.75, -90)
		B(h, J, { 0.55, 0.85, 0.5 }, { -0.36, 0.425, 0 }, hex("#22262C"), { shadow = true }) B(h, J, { 0.45, 0.62, 0.014 }, { -0.36, 0.45, 0.252 }, hex("#BFE9FF"), { material = "Glass", t = 0.35, collide = false, shadow = false }) B(h, J, { 0.42, 0.6, 0.006 }, { -0.36, 0.45, 0.248 }, hex("#DDF3FF"), NEON)
		for k = 0, 7 do Cyl(h, J, 0.06, 0.13, { -0.52 + (k % 4) * 0.107, 0.27 + math.floor(k / 4) * 0.28, 0.262 }, k % 3 == 0 and K.red or (k % 3 == 1 and hex("#3BA565") or C.yellow), FLAT) end
		B(h, J, { 1.3, 0.05, 0.56 }, { 0, 0.89, 0 }, wood, { material = "Wood", shadow = true }) B(h, J, { 0.05, 0.86, 0.5 }, { 0.6, 0.43, 0 }, wood, { material = "Wood", shadow = false })
		F.leberkaessemmel(J * cf(0.12, 0.915, 0.08, 30), h) F.leberkaessemmel(J * cf(0.32, 0.915, 0.02, -40), h) F.mug(J * cf(-0.38, 0.915, 0.08), h, hex("#3BA565")) F.cheapBeans(J * cf(-0.15, 0.915, -0.12, 14), h)
		F.sign(J * cf(0.35, 1.0, -0.16, 0, -10), h, { w = 0.4, h = 0.17, text = "Goblin snacks. He counts them.", bg = C.yellow, depth = 0.01 })
	end
	-- round table with the whole network as a small light model
	do
		local N = cf(-12.3, 0, 15.0)
		Cyl(g, N, 0.7, 0.8, { 0, 0.4, 0 }, navy, { shadow = true }) Cyl(g, N, 1.7, 0.07, { 0, 0.84, 0 }, hex("#2B3D4F"), { shadow = true }) Cyl(g, N, 1.62, 0.02, { 0, 0.88, 0 }, blue, NEON) Cyl(g, N, 1.54, 0.024, { 0, 0.881, 0 }, hex("#0D1C2A"), FLAT)
		local pen = R.on(g, N)
		local spots = { { 0, 1.55, 0 }, { 0.5, 1.2, 0.12 }, { -0.42, 1.25, 0.32 }, { -0.36, 1.2, -0.36 }, { 0.28, 1.25, -0.46 }, { 0.2, 1.1, 0.52 } }
		for i, p in spots do
			if i > 1 then pen.rod("NetLine", spots[1], p, 0.014, ice, "Neon") pen.rod("NetLine", p, { p[1], 0.89, p[3] }, 0.01, blue, "Neon") end
			U.led(g, N, i == 1 and { 0.17, 0.17, 0.17 } or { 0.09, 0.09, 0.09 }, p, i == 1 and hex("#5CF2E3") or ({ hex("#3BE07A"), C.yellow, hex("#3BE07A") })[i % 3 + 1], 0.4 + i * 0.2)
		end
		pen.rod("NetLine", { 0, 0.89, 0 }, spots[1], 0.02, hex("#5CF2E3"), "Neon")
		F.sign(N * cf(0, 0.5, 0.36, 0, -4), g, { w = 0.6, h = 0.2, text = "The network. Do not sneeze.", bg = navy, color = K.white, depth = 0.02 })
	end
	-- "follow the light": from the door to the stations
	for _, l in { { -14.8, 16.4, 11.6, 0.05 }, { -20.6, 14.6, 0.05, 3.65 }, { -9.0, 14.9, 0.05, 3.05 }, { -8.6, 13.4, 0.85, 0.05 } } do B(g, O, { l[3], 0.008, l[4] }, { l[1], 0.005, l[2] }, blue, NEON) end
	-- jokes on paper, small things
	F.poster(cf(-8.09, 1.75, 10.98, -90), g, { w = 0.62, h = 0.86, title = "It is always DNS", bg = hex("#1F4A66"), art = { { 0.2, 0.58, 0.6, 0.12, text = "Even when", color = K.white }, { 0.2, 0.72, 0.6, 0.12, text = "it is not.", color = C.yellow } } })
	F.poster(cf(-19.0, 1.62, 10.66), g, { w = 0.42, h = 0.62, title = "404", bg = K.red:Lerp(K.dark, 0.1), art = { { 0.14, 0.66, 0.72, 0.12, text = "Poster not found", color = K.white } } })
	F.poster(cf(-14.35, 1.62, 10.66), g, { w = 0.62, h = 0.86, title = "99.9 %", bg = hex("#24705A"), art = { { 0.12, 0.6, 0.76, 0.12, text = "The rest was", color = K.white }, { 0.12, 0.73, 0.76, 0.12, text = "the coffee machine", color = K.white } } })
	F.extinguisher(cf(-8.09, 0, 11.52, -90), g)
	-- bench under the left window: spare parts
	U.workbench(cf(-25.42, 0, 12.0, 90), g, 1.7, { peg = false }) F.mug(cf(-25.3, 0.905, 12.5), g, hex("#5F7480")) U.coil(cf(-25.45, 0.905, 11.6), g, 0.3, K.red, 3)
end

------------------------------------------------------------------ outlook, flat roof outside of the window: gravel, solar panels, a rail
do
	local g = require("../lib/outlook")(root, { base = -17, seed = 23 })
	B(g, O, { 58, 0.5, 5 }, { 2, -0.9, 25 }, hex("#C9C4B8"), { material = "Pebble", collide = false, shadow = false }) B(g, O, { 58, 0.45, 0.3 }, { 2, -0.5, 27.4 }, hex("#8D949C"), FLAT)
	for i = 0, 3 do B(g, O, { 2.1, 0.06, 1.2 }, { -5.4 + i * 2.6, -0.38, 25.4 }, hex("#27466B"), { rx = 18, collide = false, shadow = false, material = "Glass" }) B(g, O, { 2.14, 0.4, 0.06 }, { -5.4 + i * 2.6, -0.5, 24.85 }, hex("#8D949C"), FLAT) end
end

S.save("assets/maps/EF2Top.rbxm", 16000)
