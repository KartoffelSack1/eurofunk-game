-- Small things that several floors share. All sizes in meters, visible / user side = local +Z.
-- E.name(g, at, ...): g = parent, at = CFrame.
local kit = require("./kit")
local F = require("./furniture")
local R = require("./controlroom")
local cf, K, C, B, Cyl = kit.cf, kit.colors, F.colors, F.box, F.cyl
local hex = kit.roblox.Color3.fromHex
local INK = hex("#22262C")
local FLAT = { collide = false, shadow = false }
local METAL = { collide = false, shadow = false, material = "Metal" }
local NEON = { collide = false, shadow = false, material = "Neon" }

local E = {}

function E.sign(at, g, w, h, text, bg, fg, o)
	o = o or {}
	return F.sign(at, g, { w = w, h = h, text = text, bg = bg or INK, color = fg or K.white, depth = o.depth or 0.03, glow = o.glow, size = o.size, t = o.t })
end
-- sign that hangs from the ceiling on two rods
function E.hanging(g, at, w, h, text, bg, fg, rod)
	E.sign(at, g, w, h, text, bg, fg, { depth = 0.06, glow = true })
	for _, s in { -1, 1 } do Cyl(g, at, 0.014, rod, { s * (w / 2 - 0.2), h / 2 + rod / 2, 0 }, K.dark, FLAT) end
end
-- line on the floor
function E.guide(g, pts, color, w)
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		B(g, cf((a[1] + b[1]) / 2, 0.005, (a[2] + b[2]) / 2, math.deg(math.atan2(-dz, dx))), { math.sqrt(dx * dx + dz * dz) + (w or 0.1), 0.01, w or 0.1 }, { 0, 0, 0 }, color, { collide = false, shadow = false, name = "GuideLine" })
	end
end
-- Black board with the floors of the building. rows = { { number, text, here? } }
function E.directory(g, at, title, rows, accent)
	local p = B(g, at, { 1.8, 1.75, 0.05 }, { 0, 0, 0 }, INK, { collide = false, shadow = false, name = "Directory" })
	local items = { { 0, 0, 1, 1, bg = INK }, { 0, 0, 1, 0.02, bg = accent }, { 0.07, 0.05, 0.86, 0.11, text = title, color = K.white, align = "Left" } }
	for i, r in rows do
		local y = 0.2 + (i - 1) * 0.128
		if r[3] then table.insert(items, { 0.05, y, 0.9, 0.115, bg = hex("#3A3D43"), corner = 0.12 }) end
		table.insert(items, { 0.08, y + 0.025, 0.1, 0.066, text = r[1], color = r[3] and accent or K.grey })
		table.insert(items, { 0.22, y + 0.026, 0.7, 0.062, text = r[2], color = r[3] and K.white or hex("#A9B0B8"), align = "Left", bold = r[3] == true })
	end
	F.draw(p, "Back", items)
	return p
end
-- Chair of somebody who eats or works: src/client/Npc.luau seats a person on every OfficeDesk with a Screen. look = meters to where he looks
function E.guest(g, at, color, look)
	local m = kit.group("OfficeDesk", g)
	local chair = F.chair(at, m, { color = color })
	chair.Name = "OfficeChair"
	B(m, at, { 0.1, 0.1, 0.1 }, { 0, 0.9, -(look or 0.7) }, K.white, { t = 1, collide = false, shadow = false, name = "Screen" })
end
-- Tray with food: 1 soup, 2 schnitzel, 3 salad, 4 cake, 5 only crumbs
function E.tray(g, at, kind, tone)
	B(g, at, { 0.44, 0.018, 0.33 }, { 0, 0.009, 0 }, tone or hex("#E08A3C"), FLAT) Cyl(g, at, 0.22, 0.016, { -0.06, 0.026, 0 }, K.white, FLAT)
	if kind == 1 then Cyl(g, at, 0.18, 0.05, { -0.06, 0.055, 0 }, K.white, FLAT) Cyl(g, at, 0.16, 0.006, { -0.06, 0.08, 0 }, hex("#D9A441"), FLAT) F.oval(g, at, { 0.09, 0.05, 0.08 }, { -0.06, 0.09, 0 }, hex("#B97A35"))
	elseif kind == 2 then F.oval(g, at, { 0.18, 0.035, 0.13 }, { -0.07, 0.045, 0 }, hex("#D29B45")) F.ball(g, at, 0.035, { 0.01, 0.055, 0.04 }, C.yellow, FLAT)
	elseif kind == 3 then for i = 0, 3 do F.oval(g, at, { 0.09, 0.04, 0.07 }, { -0.09 + (i % 2) * 0.06, 0.05, -0.03 + i // 2 * 0.06 }, i % 2 == 0 and C.leaf2 or C.leaf) end
	elseif kind == 4 then B(g, at, { 0.1, 0.07, 0.06 }, { -0.06, 0.07, 0 }, hex("#5B3420"), FLAT) B(g, at, { 0.1, 0.012, 0.062 }, { -0.06, 0.108, 0 }, K.white, FLAT)
	else for i = 0, 4 do F.ball(g, at, 0.014, { -0.1 + i * 0.02, 0.038, math.sin(i * 5) * 0.05 }, hex("#B97A35"), FLAT) end end
	Cyl(g, at, 0.065, 0.1, { 0.15, 0.068, -0.08 }, hex("#CFE8F0"), { collide = false, shadow = false, t = 0.35, material = "Glass" })
	for i = 0, 1 do B(g, at, { 0.012, 0.004, 0.17 }, { 0.09 + i * 0.03, 0.02, 0.03 }, C.steel, METAL) end
end
-- Small pot plant from few parts, for shelves full of them. o: h, pot, kind (0 bushy, 1 tall, 2 hanging)
function E.sprig(at, g, o)
	local h, kind = o.h or 0.3, o.kind or 0
	local pot = h * 0.38
	Cyl(g, at, pot * 1.05, pot, { 0, pot / 2, 0 }, o.pot or K.white, FLAT)
	for i = 0, 3 do
		local a, tone = i * 1.7 + kind, ({ hex("#3F8148"), hex("#6FA557"), hex("#2F6B3A"), hex("#548F4A") })[i + 1]
		if kind == 1 then F.oval(g, at, { h * 0.14, h * 0.9, h * 0.2 }, { math.cos(a) * h * 0.09, h * 0.72, math.sin(a) * h * 0.09 }, tone, { rz = math.cos(a) * -16, rx = math.sin(a) * 16, material = "Grass" })
		else F.oval(g, at, { h * 0.52, h * 0.44, h * 0.5 }, { math.cos(a) * h * 0.2, pot + h * (kind == 2 and i * 0.06 or 0.16 + i * 0.09), math.sin(a) * h * 0.2 }, tone, { material = "Grass" }) end
	end
	if kind == 2 then for _, z in { -1, 1 } do F.oval(g, at, { h * 0.2, h * 0.7, h * 0.12 }, { 0.06 * z, pot * 0.8, pot * 0.62 }, hex("#6FA557"), { material = "Grass" }) end end
end
function E.bell(g, at)
	Cyl(g, at, 0.13, 0.02, { 0, 0.01, 0 }, INK, FLAT) F.oval(g, at, { 0.12, 0.12, 0.12 }, { 0, 0.025, 0 }, hex("#E2B13C"), { material = "Metal" }) Cyl(g, at, 0.022, 0.03, { 0, 0.095, 0 }, C.steel, METAL)
end
-- Small friendly robot, 1.05 m, stands on wheels. o: color, mood ("happy" | "bored" | "sleep" | "busy"), arms = { { x, y, z }, { x, y, z } } where the hands are, tie
function E.robot(g, at, o)
	local m = kit.group("TestRobot", g)
	local c, dark = o.color or hex("#F0832B"), hex("#2B3037")
	local p = R.on(m, at)
	for _, s in { -1, 1 } do Cyl(m, at * cf(s * 0.17, 0.1, 0, 0, 0, 90), 0.2, 0.07, { 0, 0, 0 }, dark, FLAT) Cyl(m, at * cf(s * 0.21, 0.1, 0, 0, 0, 90), 0.09, 0.012, { 0, 0, 0 }, C.steel, METAL) end
	B(m, at, { 0.34, 0.1, 0.26 }, { 0, 0.16, 0 }, dark, FLAT) B(m, at, { 0.42, 0.4, 0.32 }, { 0, 0.42, 0 }, c, { shadow = true, collide = o.collide ~= false }) B(m, at, { 0.3, 0.22, 0.01 }, { 0, 0.44, 0.163 }, K.white, FLAT)
	for i = 0, 2 do Cyl(m, at * cf(-0.08 + i * 0.08, 0.48, 0.17, 0, 90), 0.04, 0.012, { 0, 0, 0 }, ({ K.red, hex("#FFC531"), hex("#3BE07A") })[i + 1], NEON) end B(m, at, { 0.2, 0.04, 0.014 }, { 0, 0.39, 0.165 }, dark, FLAT)
	Cyl(m, at, 0.1, 0.1, { 0, 0.66, 0 }, C.steel, METAL)
	local tilt = o.mood == "sleep" and 22 or o.mood == "bored" and 9 or 0
	local H = at * cf(0, 0.84, 0, o.look or 0, tilt, o.mood == "bored" and 8 or 0)
	B(m, H, { 0.44, 0.3, 0.3 }, { 0, 0, 0 }, c:Lerp(K.white, 0.14), { shadow = true, collide = false }) local s = B(m, H, { 0.36, 0.22, 0.012 }, { 0, 0, 0.152 }, hex("#10151B"), FLAT)
	local eye, art = hex("#7FE9FF"), nil
	if o.mood == "sleep" then art = { { 0.16, 0.45, 0.22, 0.07, bg = eye }, { 0.62, 0.45, 0.22, 0.07, bg = eye }, { 0.44, 0.66, 0.12, 0.14, bg = eye, corner = 0.5 } }
	elseif o.mood == "bored" then art = { { 0.16, 0.38, 0.2, 0.17, bg = eye }, { 0.64, 0.38, 0.2, 0.17, bg = eye }, { 0.36, 0.72, 0.28, 0.06, bg = eye } }
	else art = { { 0.17, 0.24, 0.17, 0.3, bg = eye, corner = 0.5 }, { 0.66, 0.24, 0.17, 0.3, bg = eye, corner = 0.5 }, { 0.32, 0.66, 0.36, 0.13, bg = eye, corner = 0.5 }, { 0.32, 0.62, 0.36, 0.09, bg = hex("#10151B") } } end
	table.insert(art, 1, { 0, 0, 1, 1, bg = hex("#10151B") }) F.draw(s, "Back", art, true)
	Cyl(m, H, 0.016, 0.14, { 0.1, 0.22, 0 }, C.steel, METAL) F.ball(m, H, 0.05, { 0.1, 0.3, 0 }, K.red, NEON) for _, q in { -1, 1 } do Cyl(m, H * cf(q * 0.23, 0, 0, 0, 0, 90), 0.12, 0.03, { 0, 0, 0 }, dark, FLAT) end
	for i, q in o.arms or {} do
		local s1 = i == 1 and -1 or 1
		local mid = { (s1 * 0.24 + q[1]) / 2 + s1 * 0.07, (0.55 + q[2]) / 2 - 0.05, q[3] / 2 }
		F.ball(m, at, 0.1, { s1 * 0.23, 0.55, 0 }, dark, FLAT) p.rod("Arm", { s1 * 0.23, 0.55, 0 }, mid, 0.055, C.steel, "Metal") F.ball(m, at, 0.075, mid, dark, FLAT) p.rod("Arm", mid, q, 0.05, C.steel, "Metal") F.ball(m, at, 0.09, q, c, FLAT)
	end
	if o.tie then B(m, at, { 0.07, 0.24, 0.014 }, { 0, 0.5, 0.172 }, K.red, FLAT) B(m, at, { 0.05, 0.05, 0.02 }, { 0, 0.63, 0.17 }, K.red:Lerp(K.dark, 0.2), FLAT) end
	return m
end
-- Yellow and black stripes on a flat bar along local X
function E.tiger(g, at, w, h, n)
	B(g, at, { w, h, 0.02 }, { 0, 0, 0 }, hex("#F5C024"), FLAT)
	for i = 0, n - 1 do B(g, at, { w / n * 0.5, h, 0.024 }, { -w / 2 + (i + 0.25) * w / n, 0, 0 }, INK, FLAT) end
end

return E
