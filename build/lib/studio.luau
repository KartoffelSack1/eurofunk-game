-- Things for the Multimedia studio, the server room, the fire station corner and the lift. All sizes in meters.
-- U.name(cf, parent, opts?) -> Model. cf = middle on the floor (or on the wall), the visible / user side is local +Z.
local kit = require("./kit")
local F = require("./furniture")
local R = require("./controlroom")
local edesk = require("./edesk")
local roblox = kit.roblox
local CFrame, Vector3, Vector2, Color3, Enum, Instance = roblox.CFrame, roblox.Vector3, roblox.Vector2, roblox.Color3, roblox.Enum, roblox.Instance
local cf, K, C, B, Cyl = kit.cf, kit.colors, F.colors, F.box, F.cyl
local hex = Color3.fromHex
local FLAT = { collide = false, shadow = false }
local METAL = { collide = false, shadow = false, material = "Metal" }
local NEON = { collide = false, shadow = false, material = "Neon" }

local U = {}
local ALU, DARK, BLACK, RUBBER = hex("#AEB4BC"), hex("#22262C"), hex("#101215"), hex("#17191C")
U.alu = ALU
local LEDS = { hex("#3BE07A"), hex("#3BE07A"), hex("#4FB6FF"), hex("#FFB02E"), hex("#3BE07A"), hex("#4FB6FF") }

function U.led(parent, at, size, pos, color, rate, o)
	local p = B(parent, at, size, pos, color, { collide = false, shadow = false, material = "Neon", name = "LedBlink", ry = o and o.ry })
	p:SetAttribute("Rate", rate or 1)
	return p
end

------------------------------------------------------------------ pictures for screens (items for F.draw)
local art = {}
U.art = art
-- Evening in the mountains: sky in strips, a sun, ridges made of thin columns, a lake. n = columns
function art.mountains(n, seed, night)
	n, seed = n or 60, seed or 1
	local items = {}
	local sky = if night then { hex("#0B1430"), hex("#16224A"), hex("#2B3A6E"), hex("#5A4F86") } else { hex("#1C2A5A"), hex("#7A3B78"), hex("#E8555A"), hex("#FFC46B") }
	for i = 0, 17 do
		local t = i / 17 * 3
		local a = math.min(2, math.floor(t))
		table.insert(items, { 0, i * 0.04, 1, 0.042, bg = sky[a + 1]:Lerp(sky[a + 2], t - a) })
	end
	table.insert(items, { 0.6, 0.36, 0.115, 0.205, bg = hex("#FFE2A0"), corner = 0.5 })
	table.insert(items, { 0.615, 0.387, 0.085, 0.151, bg = hex("#FFF6DA"), corner = 0.5 })
	local layers = { { 0.47, 0.17, "#8C5B8E" }, { 0.55, 0.15, "#5C3F74" }, { 0.63, 0.12, "#36295A" }, { 0.71, 0.07, "#1A1A38" } }
	for l, L in layers do
		for i = 0, n - 1 do
			local x = i / n * 6 + seed * 1.7 + l * 2.3
			local tri = math.abs((x * 0.9) % 2 - 1) * 0.65 + math.abs((x * 2.3 + 0.4) % 2 - 1) * 0.25 + math.abs((x * 6.1) % 2 - 1) * 0.1
			local top = L[1] - (tri - 0.45) * L[2] * 1.6
			table.insert(items, { i / n, top, 1 / n + 0.0015, 0.78 - top, bg = hex(L[3]) })
			if l == 1 and tri > 0.62 then table.insert(items, { i / n, top, 1 / n + 0.0015, (tri - 0.6) * 0.16, bg = hex("#F6D9DA") }) end
		end
	end
	for i = 0, 7 do table.insert(items, { 0, 0.77 + i * 0.029, 1, 0.031, bg = hex("#C75767"):Lerp(hex("#141A3A"), i / 6) }) end
	for i = 0, 6 do table.insert(items, { 0.6 + 0.012 * (i % 3), 0.785 + i * 0.028, 0.1 - i * 0.008, 0.007, bg = hex("#FFD890") }) end
	return items
end
function art.bars()
	local t = { { 0, 0, 1, 1, bg = hex("#0B0D10") } }
	for i, c in { "#EDEDED", "#E8D21E", "#1FC7D4", "#26B84A", "#C62BC0", "#E4003B", "#2A49D8" } do table.insert(t, { (i - 1) / 7, 0, 1 / 7 + 0.002, 0.68, bg = hex(c) }) end
	for i = 0, 9 do table.insert(t, { i / 10, 0.68, 0.1, 0.12, bg = Color3.new(i / 9, i / 9, i / 9) }) end
	table.insert(t, { 0.3, 0.84, 0.4, 0.11, text = "INPUT 1   OK", color = K.white })
	return t
end
function art.grid()
	local t = { { 0, 0, 1, 1, bg = hex("#20242B") } }
	for i = 1, 15 do table.insert(t, { i / 16, 0, 0.003, 1, bg = hex("#6F7782") }) end
	for i = 1, 8 do table.insert(t, { 0, i / 9, 1, 0.005, bg = hex("#6F7782") }) end
	table.insert(t, { 0.25, 0.06, 0.5, 0.88, bg = hex("#E9ECEF"), corner = 0.5 })
	table.insert(t, { 0.258, 0.074, 0.484, 0.852, bg = hex("#20242B"), corner = 0.5 })
	for i, c in { "#E4003B", "#26B84A", "#2A49D8" } do table.insert(t, { 0.29 + i * 0.075 - 0.02, 0.3, 0.06, 0.14, bg = hex(c) }) end
	table.insert(t, { 0.3, 0.5, 0.4, 0.13, text = "PANEL 07", color = K.white })
	table.insert(t, { 0.3, 0.65, 0.4, 0.08, text = "pixel error: 0", color = hex("#3BE07A"), bold = false })
	return t
end
function art.status(title, rows)
	local t = { { 0, 0, 1, 1, bg = hex("#0F1C2B") }, { 0, 0, 1, 0.13, bg = K.red }, { 0.03, 0.02, 0.94, 0.09, text = title, color = K.white, align = "Left" } }
	for i, r in rows do
		local y = 0.18 + (i - 1) * 0.8 / #rows
		table.insert(t, { 0.03, y, 0.94, 0.7 / #rows, bg = hex("#1B2C3F"), corner = 0.1 })
		table.insert(t, { 0.05, y + 0.12 / #rows, 0.03, 0.4 / #rows, bg = r[2], corner = 0.5 })
		table.insert(t, { 0.11, y + 0.08 / #rows, 0.84, 0.52 / #rows, text = r[1], color = K.white, align = "Left", bold = false })
	end
	return t
end
function art.wave(color)
	local t = { { 0, 0, 1, 1, bg = hex("#0A1016") } }
	for i = 0, 47 do local h = 0.08 + 0.62 * math.abs(math.sin(i * 0.55) * math.sin(i * 0.21 + 1)) table.insert(t, { 0.03 + i * 0.0196, 0.5 - h / 2, 0.011, h, bg = color or hex("#4FB6FF") }) end
	return t
end
-- back of a rack: fans, power plugs, ports
function art.rackBack(seed)
	local rnd = R.random(seed * 31 + 5)
	local t = { { 0, 0, 1, 1, bg = hex("#1B2026") } }
	local y = 0.02
	while y < 0.93 do
		local h = 0.045 + math.floor(rnd() * 3) * 0.02
		table.insert(t, { 0.04, y, 0.92, h - 0.008, bg = hex(rnd() > 0.5 and "#3A424C" or "#2E353D") })
		if rnd() > 0.45 then for i = 0, 3 do table.insert(t, { 0.08 + i * 0.16, y + h * 0.14, h * 2.4, h * 0.62, bg = hex("#0F1216"), corner = 0.5 }) end
		else for i = 0, 7 do table.insert(t, { 0.08 + i * 0.075, y + h * 0.2, 0.055, h * 0.45, bg = i % 3 == 0 and hex("#C9B45A") or hex("#0F1216") }) end end
		table.insert(t, { 0.78, y + h * 0.15, 0.14, h * 0.55, bg = hex("#101215"), corner = 0.2 })
		y += h
	end
	return t
end
-- the invented town as a full screen
function U.mapScreen(part, pins, o)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Art" gui.Face = Enum.NormalId.Back gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = math.clamp(620 / part.Size.X, 20, 200)
	local f = Instance.new("Frame")
	f.Size = roblox.UDim2.fromScale(1, 1) f.BackgroundColor3 = hex("#121C28") f.BorderSizePixel = 0 f.ClipsDescendants = true f.Parent = gui
	edesk.drawMap(f, pins or { { 0.31, 0.58, hex("#3BE07A"), "Station" }, { 0.56, 0.8, K.red, "Case" } }, o or { names = true, route = hex("#FFD23F") })
	gui.Parent = part
end

------------------------------------------------------------------ lift
-- cf = floor, on the wall, in the middle of the doors. opts.floor = short text of the floor, opts.back
function U.lift(at, parent, o)
	o = o or {}
	local m = kit.group("LiftFront", parent)
	local steel, bright = hex("#A3A9B0"), hex("#C2C7CD")
	-- stone portal
	for _, s in { -1, 1 } do B(m, at, { 0.42, 2.62, 0.1 }, { s * 0.96, 1.31, 0.05 }, hex("#2B2E33"), { material = "Slate", collide = true, shadow = true, name = "Portal" }) end
	B(m, at, { 2.34, 0.42, 0.1 }, { 0, 2.83, 0.05 }, hex("#2B2E33"), { material = "Slate", collide = false, shadow = true, name = "Portal" })
	B(m, at, { 1.5, 2.62, 0.02 }, { 0, 1.31, 0.01 }, BLACK, FLAT)
	-- steel frame, two brushed leaves with fine lines
	for _, s in { -1, 1 } do
		B(m, at, { 0.05, 2.36, 0.13 }, { s * 0.725, 1.18, 0.065 }, bright, METAL)
		B(m, at, { 0.69, 2.3, 0.035 }, { s * 0.349, 1.17, 0.03 }, steel, { material = "Metal", collide = true, shadow = false, name = "LiftLeaf" })
		for i = 0, 6 do B(m, at, { 0.004, 2.24, 0.004 }, { s * (0.06 + i * 0.096), 1.17, 0.049 }, i % 2 == 0 and hex("#8C939B") or hex("#D5D9DE"), METAL) end
		B(m, at, { 0.66, 0.2, 0.006 }, { s * 0.349, 0.14, 0.05 }, hex("#878D95"), METAL)
	end
	B(m, at, { 0.008, 2.3, 0.04 }, { 0, 1.17, 0.031 }, BLACK, FLAT)
	B(m, at, { 1.5, 0.28, 0.13 }, { 0, 2.48, 0.065 }, bright, METAL)
	B(m, at, { 1.44, 0.02, 0.14 }, { 0, 0.01, 0.13 }, hex("#777D85"), METAL)
	for i = 0, 2 do B(m, at, { 1.44, 0.004, 0.008 }, { 0, 0.021, 0.09 + i * 0.04 }, BLACK, FLAT) end
	B(m, at, { 2.4, 0.03, 0.02 }, { 0, 2.62, 0.11 }, K.red, NEON)
	-- floor display above the doors
	local d = B(m, at, { 0.62, 0.17, 0.02 }, { 0, 2.48, 0.14 }, BLACK, FLAT)
	F.draw(d, "Back", { { 0, 0, 1, 1, bg = BLACK }, { 0.06, 0.12, 0.2, 0.76, text = "^", color = K.red }, { 0.26, 0.08, 0.68, 0.84, text = o.floor or "3", color = hex("#FF5A4D") } }, true)
	-- call buttons
	local p = at * cf(0.98, 1.12, 0.1)
	B(m, p, { 0.13, 0.34, 0.014 }, { 0, 0, 0.007 }, bright, METAL)
	for i, y in { 0.06, -0.05 } do
		Cyl(m, p * cf(0, y, 0.016, 0, 90), 0.052, 0.012, { 0, 0, 0 }, i == 1 and K.red or hex("#FFE9C4"), NEON)
		Cyl(m, p * cf(0, y, 0.021, 0, 90), 0.04, 0.012, { 0, 0, 0 }, hex("#DADDE1"), METAL)
	end
	local tiny = B(m, p, { 0.09, 0.05, 0.004 }, { 0, 0.13, 0.015 }, BLACK, FLAT)
	F.draw(tiny, "Back", { { 0, 0, 1, 1, text = "LIFT", color = K.white } }, true)
	return m
end

------------------------------------------------------------------ rigging
-- Square truss between two points (meters), four tubes and a zigzag. s = side of the square
function U.truss(parent, a, b, s, color, o)
	o = o or {}
	local m = kit.group("Truss", parent)
	s = s or 0.29
	color = color or ALU
	local p, q = kit.v(a[1], a[2], a[3]), kit.v(b[1], b[2], b[3])
	local len = (q - p).Magnitude / kit.S
	local fr = CFrame.lookAt(p, q, if math.abs((q - p).Unit.Y) > 0.9 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0))
	local pen = R.on(m, fr)
	local h = s / 2 - 0.025
	for _, c in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do pen.rod("Tube", { c[1] * h, c[2] * h, 0 }, { c[1] * h, c[2] * h, -len }, 0.05, color, "Metal", { shadow = o.shadow }) end
	local n = math.max(1, math.floor(len / (o.bay or 0.5) + 0.5))
	for i = 0, n - 1 do
		local z0, z1 = -i * len / n, -(i + 1) * len / n
		local f = i % 2 == 0 and 1 or -1
		for _, w in { 1, -1 } do
			pen.rod("Brace", { w * h, -h * f, z0 }, { w * h, h * f, z1 }, 0.022, color, "Metal")
			pen.rod("Brace", { -h * f, w * h, z0 }, { h * f, w * h, z1 }, 0.022, color, "Metal")
		end
	end
	for _, z in { -0.006, -len + 0.006 } do pen.box("Plate", { s, s, 0.012 }, { 0, 0, z }, color, "Metal") end
	if o.collide then B(m, fr, { s, s, len }, { 0, 0, -len / 2 }, color, { t = 1, shadow = false }) end
	return m
end
-- Moving head under a truss. cf = clamp point, target = {x, y, z} in meters. light = kit.beam options or nil
function U.stageLight(x, y, z, target, parent, color, light)
	local m = kit.group("StageLight", parent)
	local at = cf(x, y, z)
	Cyl(m, at, 0.05, 0.12, { 0, -0.06, 0 }, ALU, METAL)
	B(m, at, { 0.26, 0.09, 0.2 }, { 0, -0.15, 0 }, BLACK, FLAT)
	local aim = CFrame.lookAt((at * cf(0, -0.4, 0)).Position, kit.v(target[1], target[2], target[3]))
	local turn = CFrame.lookAt(aim.Position, aim.Position + aim.LookVector * Vector3.new(1, 0, 1) + Vector3.new(0, 0, 0.001))
	for _, s in { -1, 1 } do B(m, turn, { 0.035, 0.26, 0.08 }, { s * 0.13, 0.08, 0 }, DARK, FLAT) end
	B(m, aim, { 0.2, 0.2, 0.24 }, { 0, 0, 0.02 }, BLACK, FLAT)
	kit.part({ name = "Head", shape = "Cylinder", size = { 0.12, 0.23, 0.23 }, cf = aim * CFrame.new(0, 0, -0.14 * kit.S) * CFrame.Angles(0, math.rad(90), 0), color = DARK, collide = false, shadow = false, parent = m })
	local lens = kit.part({ name = "Lens", shape = "Cylinder", size = { 0.02, 0.18, 0.18 }, cf = aim * CFrame.new(0, 0, -0.2 * kit.S) * CFrame.Angles(0, math.rad(90), 0), color = color or R.colors.warm, material = "Neon", collide = false, shadow = false, parent = m })
	if light then
		local heart = kit.part({ name = "Heart", size = { 0.05, 0.05, 0.05 }, cf = aim * CFrame.new(0, 0, -0.24 * kit.S), color = K.white, transparency = 1, collide = false, shadow = false, parent = m })
		kit.beam(heart, { class = "SpotLight", face = "Front", angle = light.angle or 45, range = light.range or 9, brightness = light.brightness or 2, color = color or R.colors.warm, shadows = light.shadows })
	end
	return lens
end

------------------------------------------------------------------ cases, cables, carts
-- Flight case on wheels. opts: w, h, d, color, label, open (no wheels: wheels = false)
function U.flightCase(at, parent, o)
	o = o or {}
	local m = kit.group("FlightCase", parent)
	local w, h, d, y0 = o.w or 1.2, o.h or 0.7, o.d or 0.6, o.wheels == false and 0 or 0.12
	local col = o.color or hex("#1D2025")
	B(m, at, { w, h, d }, { 0, y0 + h / 2, 0 }, col, { material = "SmoothPlastic", shadow = true })
	local e, soft = 0.03, METAL
	for _, y in { y0, y0 + h } do
		for _, z in { -1, 1 } do B(m, at, { w + 0.012, e, e }, { 0, y + (y == y0 and e / 2 or -e / 2), z * (d / 2 - e / 2 + 0.006) }, ALU, soft) end
		for _, x in { -1, 1 } do B(m, at, { e, e, d + 0.012 }, { x * (w / 2 - e / 2 + 0.006), y + (y == y0 and e / 2 or -e / 2), 0 }, ALU, soft) end
	end
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do B(m, at, { e, h, e }, { x * (w / 2 - e / 2 + 0.006), y0 + h / 2, z * (d / 2 - e / 2 + 0.006) }, ALU, soft) end end
	-- lid line, latches, sunk handle, ball corners in front
	local ly = y0 + h * 0.72
	B(m, at, { w + 0.014, 0.022, d + 0.014 }, { 0, ly, 0 }, ALU, soft)
	for _, x in { -0.32, 0.32 } do B(m, at, { 0.09, 0.09, 0.012 }, { x * w, ly, d / 2 + 0.01 }, hex("#D3D8DD"), soft) B(m, at, { 0.05, 0.03, 0.02 }, { x * w, ly, d / 2 + 0.014 }, hex("#7F868E"), soft) end
	B(m, at, { 0.17, 0.12, 0.012 }, { 0, y0 + h * 0.42, d / 2 + 0.004 }, hex("#878E97"), soft) B(m, at, { 0.12, 0.022, 0.03 }, { 0, y0 + h * 0.43, d / 2 + 0.012 }, RUBBER, FLAT)
	for _, x in { -1, 1 } do for _, y in { y0 + 0.02, y0 + h - 0.02 } do F.ball(m, at, 0.055, { x * (w / 2 - 0.004), y, d / 2 - 0.004 }, hex("#D3D8DD"), METAL) end end
	if y0 > 0 then for _, x in { -1, 1 } do for _, z in { -1, 1 } do
		B(m, at, { 0.05, 0.03, 0.05 }, { x * (w / 2 - 0.1), 0.11, z * (d / 2 - 0.09) }, ALU, soft)
		B(m, at, { 0.035, 0.1, 0.1 }, { x * (w / 2 - 0.1), 0.05, z * (d / 2 - 0.09) }, K.red:Lerp(K.dark, 0.25), { shape = "Cylinder", collide = false, shadow = false })
	end end end
	if o.label then
		local l = B(m, at, { math.min(0.4, w * 0.4), 0.13, 0.004 }, { -w * 0.24, y0 + h * 0.42, d / 2 + 0.002 }, K.white, FLAT)
		F.draw(l, "Back", { { 0, 0, 0.1, 1, bg = K.red }, { 0.14, 0.08, 0.82, 0.84, text = o.label } })
	end
	return m
end
-- Rolled-up cable, lying (or leaning with a turned cf). d = outer diameter
function U.coil(at, parent, d, color, rings)
	local m = kit.group("Coil", parent)
	d = d or 0.4
	for r = 1, rings or 3 do
		local n, rad = 10, d / 2 - 0.02 - (r % 2) * 0.012
		for i = 0, n - 1 do
			B(m, at * cf(0, 0.015 + (r - 1) * 0.024, 0, i * 360 / n), { 2 * rad * math.tan(math.pi / n) + 0.014, 0.026, 0.026 }, { 0, 0, rad }, (color or BLACK):Lerp(K.white, r % 2 == 0 and 0.08 or 0), { shape = "Cylinder", collide = false, shadow = false })
		end
	end
	B(m, at, { 0.07, 0.085, 0.05 }, { 0, 0.04, d / 2 - 0.02 }, K.red, FLAT)
	return m
end
-- Cable drum on a steel frame, axis along X
function U.drum(at, parent, d, color)
	local m = kit.group("CableDrum", parent)
	d = d or 0.5
	local h = d / 2 + 0.06
	for _, s in { -1, 1 } do
		B(m, at, { 0.025, d, d }, { s * 0.17, h, 0 }, hex("#2A2F36"), { shape = "Cylinder", collide = false, shadow = true })
		B(m, at, { 0.03, d * 0.4, d * 0.4 }, { s * 0.172, h, 0 }, K.red, { shape = "Cylinder", collide = false, shadow = false })
		for _, z in { -1, 1 } do R.on(m, at).rod("Leg", { s * 0.22, 0.015, z * d * 0.42 }, { s * 0.22, h, 0 }, 0.025, ALU, "Metal") end
		R.on(m, at).rod("Foot", { s * 0.22, 0.015, -d * 0.42 }, { s * 0.22, 0.015, d * 0.42 }, 0.03, ALU, "Metal")
	end
	for i = 0, 5 do B(m, at, { 0.05, d * 0.78, d * 0.78 }, { -0.135 + i * 0.054, h, 0 }, (color or BLACK):Lerp(K.white, i % 2 * 0.1), { shape = "Cylinder", collide = false, shadow = false }) end
	B(m, at, { 0.5, 0.03, 0.03 }, { 0, h, 0 }, ALU, { shape = "Cylinder", collide = false, shadow = false, material = "Metal" })
	return m
end
-- One LED panel of a video wall, seen from the front: dark face, corner marks
local function sparePanel(m, at, w, h, i)
	B(m, at, { 0.05, h, w }, { 0, h / 2, 0 }, hex("#2B3036"), FLAT)
	B(m, at, { 0.012, h - 0.02, w - 0.02 }, { 0.03, h / 2, 0 }, hex("#0C0E12"), { collide = false, shadow = false, material = "Glass" })
	B(m, at, { 0.054, 0.02, 0.12 }, { 0, h + 0.006, 0 }, i % 2 == 0 and K.red or ALU, FLAT)
end
-- Cart with spare panels standing in slots, long side = local X
function U.panelCart(at, parent, n)
	local m = kit.group("PanelCart", parent)
	n = n or 8
	local w = 0.3 + n * 0.12
	B(m, at, { w, 0.06, 0.9 }, { 0, 0.2, 0 }, K.red:Lerp(K.dark, 0.15), { shadow = true })
	B(m, at, { w - 0.06, 0.03, 0.84 }, { 0, 0.24, 0 }, hex("#3A3F46"), { material = "Fabric", collide = false, shadow = false })
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			B(m, at, { 0.05, 0.16, 0.16 }, { x * (w / 2 - 0.12), 0.08, z * 0.36 }, RUBBER, { shape = "Cylinder", collide = false, shadow = false })
			Cyl(m, at, 0.035, 0.95, { x * (w / 2 - 0.02), 0.7, z * 0.42 }, ALU, METAL)
		end
		B(m, at, { 0.035, 0.035, 0.87 }, { x * (w / 2 - 0.02), 1.17, 0 }, ALU, METAL)
	end
	for i = 0, n - 1 do if i ~= 5 then sparePanel(m, at * cf(-w / 2 + 0.22 + i * 0.12, 0.26, 0, 0, 0, -4), 0.8, 0.8, i) end end
	F.sign(at * cf(0, 0.2, 0.46), m, { w = 0.6, h = 0.05, text = "SPARE PANELS", bg = K.red, color = K.white, depth = 0.01 })
	B(m, at, { w, 0.75, 0.86 }, { 0, 0.6, 0 }, K.white, { t = 1, shadow = false })
	return m
end
-- Red tool trolley, drawers in front, tools on top
function U.toolTrolley(at, parent)
	local m = kit.group("ToolTrolley", parent)
	local red = K.red:Lerp(K.dark, 0.12)
	B(m, at, { 0.72, 0.72, 0.46 }, { 0, 0.52, 0 }, red, { shadow = true }) B(m, at, { 0.76, 0.04, 0.5 }, { 0, 0.9, 0 }, hex("#2A2F36"), FLAT)
	for i, h in { 0.1, 0.1, 0.14, 0.2 } do
		local y = 0.83 - ({ 0, 0.12, 0.24, 0.4 })[i] - h / 2
		B(m, at, { 0.66, h, 0.02 }, { 0, y, 0.235 }, red:Lerp(K.white, 0.08), FLAT) B(m, at, { 0.6, 0.016, 0.026 }, { 0, y + h / 2 - 0.02, 0.248 }, ALU, METAL)
	end
	for _, x in { -0.28, 0.28 } do for _, z in { -0.16, 0.16 } do B(m, at, { 0.05, 0.14, 0.14 }, { x, 0.07, z }, RUBBER, { shape = "Cylinder", collide = false, shadow = false }) end end
	R.on(m, at).rod("Handle", { 0.41, 0.84, -0.2 }, { 0.41, 0.84, 0.2 }, 0.03, ALU, "Metal")
	for _, z in { -0.2, 0.2 } do B(m, at, { 0.06, 0.02, 0.02 }, { 0.385, 0.84, z }, ALU, METAL) end
	-- cordless screwdriver, spirit level, screws
	B(m, at, { 0.05, 0.13, 0.05 }, { -0.2, 0.985, 0.05 }, hex("#2C6E9B"), FLAT) B(m, at, { 0.17, 0.055, 0.055 }, { -0.17, 1.07, 0.05 }, hex("#2C6E9B"), FLAT) B(m, at, { 0.09, 0.018, 0.018 }, { -0.045, 1.07, 0.05 }, ALU, METAL) B(m, at, { 0.08, 0.04, 0.07 }, { -0.2, 0.94, 0.05 }, DARK, FLAT)
	B(m, at, { 0.44, 0.05, 0.022 }, { 0.08, 0.945, -0.16 }, C.yellow, { collide = false, shadow = false, ry = 6 }) B(m, at, { 0.05, 0.026, 0.026 }, { 0.08, 0.95, -0.158 }, K.green, NEON)
	Cyl(m, at, 0.1, 0.04, { 0.2, 0.94, 0.08 }, hex("#DADDE1"), METAL) Cyl(m, at, 0.1, 0.03, { 0.29, 0.935, 0.02 }, hex("#D9B24A"), METAL)
	return m
end
-- Workbench with pegboard, tools and lamp. w meters wide, user at +Z. opts.peg (default true)
function U.workbench(at, parent, w, o)
	o = o or {}
	local m = kit.group("Workbench", parent)
	w = w or 2.4
	B(m, at, { w, 0.05, 0.8 }, { 0, 0.88, 0 }, hex("#B98A5A"), { material = "Wood", shadow = true }) B(m, at, { w, 0.05, 0.02 }, { 0, 0.88, 0.405 }, hex("#2A2F36"), FLAT)
	for _, x in { -1, 1 } do
		for _, z in { -0.34, 0.34 } do B(m, at, { 0.07, 0.86, 0.07 }, { x * (w / 2 - 0.06), 0.43, z }, DARK, { shadow = false }) end
		B(m, at, { 0.05, 0.05, 0.62 }, { x * (w / 2 - 0.06), 0.16, 0 }, DARK, FLAT)
	end
	B(m, at, { w - 0.12, 0.03, 0.6 }, { 0, 0.2, -0.04 }, hex("#3A3F46"), FLAT)
	B(m, at, { 0.5, 0.56, 0.6 }, { w / 2 - 0.36, 0.57, 0.02 }, hex("#3A3F46"), { shadow = false })
	for i = 0, 2 do B(m, at, { 0.46, 0.16, 0.012 }, { w / 2 - 0.36, 0.76 - i * 0.18, 0.326 }, hex("#4A515B"), FLAT) B(m, at, { 0.2, 0.014, 0.022 }, { w / 2 - 0.36, 0.79 - i * 0.18, 0.336 }, ALU, METAL) end
	-- antistatic mat, soldering station, screw boxes, half a panel
	B(m, at, { 0.9, 0.008, 0.52 }, { -w * 0.18, 0.909, 0.08 }, hex("#2E6E9E"), FLAT)
	B(m, at, { 0.16, 0.13, 0.14 }, { -w / 2 + 0.16, 0.97, -0.22 }, DARK, FLAT) local dsp = B(m, at, { 0.1, 0.045, 0.004 }, { -w / 2 + 0.16, 0.99, -0.149 }, BLACK, FLAT) F.draw(dsp, "Back", { { 0, 0, 1, 1, text = "350", color = hex("#FF8A3B") } }, true)
	for i = 0, 7 do B(m, at, { 0.1, 0.07, 0.13 }, { 0.1 + (i % 4) * 0.108, 0.942 + math.floor(i / 4) * 0.074, -0.28 }, ({ K.red, C.sky, C.yellow, K.green })[(i * 3) % 4 + 1]:Lerp(DARK, 0.15), FLAT) end
	if o.peg ~= false then
		B(m, at, { w, 0.95, 0.03 }, { 0, 1.62, -0.4 }, hex("#4A515B"), FLAT)
		B(m, at, { w, 0.03, 0.05 }, { 0, 2.1, -0.38 }, hex("#FFF3DE"), NEON)
		for i = 0, 6 do -- wrenches, small to big
			local x, h = -w / 2 + 0.16 + i * 0.09, 0.14 + i * 0.022
			B(m, at, { 0.022, h, 0.012 }, { x, 1.8 - h / 2, -0.375 }, ALU, METAL) B(m, at, { 0.045, 0.04, 0.014 }, { x, 1.8, -0.375 }, ALU, METAL)
		end
		for i = 0, 4 do local x = 0.0 + i * 0.075 Cyl(m, at, 0.028, 0.1, { x, 1.78, -0.37 }, i % 2 == 0 and K.red or C.yellow, FLAT) Cyl(m, at, 0.01, 0.13, { x, 1.67, -0.37 }, ALU, METAL) end
		U.coil(at * cf(w / 2 - 0.28, 1.72, -0.375, 0, 90), m, 0.3, K.red, 2) U.coil(at * cf(w / 2 - 0.28, 1.36, -0.375, 0, 90), m, 0.24, C.sky, 2)
		B(m, at, { 0.3, 0.05, 0.02 }, { -w / 2 + 0.3, 1.4, -0.375 }, C.yellow, FLAT) B(m, at, { 0.04, 0.16, 0.03 }, { -0.05, 1.4, -0.37 }, C.oak, { collide = false, shadow = false, material = "Wood" }) B(m, at, { 0.13, 0.045, 0.045 }, { -0.05, 1.49, -0.37 }, DARK, METAL)
	end
	return m
end
-- Rope stand line. pts = { {x, z}, ... } in meters
function U.ropes(parent, pts, color)
	local m = kit.group("Ropes", parent)
	local gold = hex("#D9B24A")
	local pen = R.on(m, cf(0, 0, 0))
	for i, p in pts do
		Cyl(m, cf(p[1], 0, p[2]), 0.32, 0.025, { 0, 0.0125, 0 }, gold, METAL) Cyl(m, cf(p[1], 0, p[2]), 0.045, 0.95, { 0, 0.49, 0 }, gold, METAL) F.ball(m, cf(p[1], 0, p[2]), 0.085, { 0, 0.99, 0 }, gold, METAL)
		B(m, cf(p[1], 0, p[2]), { 0.16, 0.95, 0.16 }, { 0, 0.48, 0 }, gold, { t = 1, shadow = false })
		local q = pts[i + 1]
		if q then
			local list = {}
			for k = 0, 4 do local t = k / 4 table.insert(list, { p[1] + (q[1] - p[1]) * t, 0.9 - 0.28 * math.sin(math.pi * t), p[2] + (q[2] - p[2]) * t }) end
			pen.tube("Rope", list, 0.045, color or K.red:Lerp(K.dark, 0.15), "Fabric", 2)
		end
	end
	return m
end

------------------------------------------------------------------ screens
-- Video wall made of panels. cf = middle, faces +Z. cols, rows, w, h of the whole; items = one picture across all panels
function U.videoWall(at, parent, o)
	local m = kit.group("FinishedWall", parent)
	B(m, at, { o.w + 0.06, o.h + 0.06, 0.1 }, { 0, 0, -0.06 }, hex("#0D0F12"), { collide = false, shadow = false, name = "Housing" })
	local s = B(m, at, { o.w, o.h, 0.012 }, { 0, 0, -0.004 }, BLACK, { collide = false, shadow = false, name = "VideoWall" })
	if o.items then F.draw(s, "Back", o.items, true) end
	if o.map then U.mapScreen(s, o.pins) end
	for i = 1, o.cols - 1 do B(m, at, { 0.007, o.h, 0.006 }, { -o.w / 2 + i * o.w / o.cols, 0, 0.004 }, BLACK, FLAT) end
	for i = 1, o.rows - 1 do B(m, at, { o.w, 0.007, 0.006 }, { 0, -o.h / 2 + i * o.h / o.rows, 0.004 }, BLACK, FLAT) end
	return m, s
end
-- Screen on a wall with bracket, name `Screen` (Life lets it shimmer)
function U.screen(at, parent, w, h, items)
	B(parent, at, { w + 0.03, h + 0.03, 0.05 }, { 0, 0, -0.03 }, BLACK, { collide = false, shadow = false, name = "ScreenBody" })
	local s = B(parent, at, { w, h, 0.008 }, { 0, 0, -0.002 }, BLACK, { collide = false, shadow = false, name = "Screen" })
	if items then F.draw(s, "Back", items, true) end
	return s
end

------------------------------------------------------------------ fire station
function U.helmet(at, parent, color)
	local m = kit.group("Helmet", parent)
	color = color or hex("#E9E4CF")
	F.oval(m, at, { 0.27, 0.25, 0.31 }, { 0, 0.09, 0 }, color) B(m, at, { 0.29, 0.02, 0.35 }, { 0, 0.055, 0.005 }, color:Lerp(DARK, 0.15), { shape = "Block", collide = false, shadow = false })
	F.oval(m, at, { 0.05, 0.05, 0.3 }, { 0, 0.205, -0.01 }, color:Lerp(DARK, 0.1)) B(m, at, { 0.2, 0.09, 0.02 }, { 0, 0.09, 0.15 }, hex("#D98A2B"), { collide = false, shadow = false, material = "Glass", t = 0.2, rx = -15 })
	B(m, at, { 0.075, 0.06, 0.02 }, { 0, 0.16, 0.13 }, K.red, { collide = false, shadow = false, rx = -25 })
	return m
end
function U.boots(at, parent)
	local m = kit.group("Boots", parent)
	for _, s in { -1, 1 } do
		Cyl(m, at, 0.125, 0.3, { s * 0.085, 0.17, -0.03 }, RUBBER, FLAT) F.oval(m, at, { 0.12, 0.12, 0.29 }, { s * 0.085, 0.06, 0.05 }, RUBBER) B(m, at, { 0.12, 0.025, 0.28 }, { s * 0.085, 0.0125, 0.04 }, C.yellow:Lerp(DARK, 0.2), FLAT)
		Cyl(m, at, 0.13, 0.03, { s * 0.085, 0.27, -0.03 }, C.yellow, FLAT)
	end
	return m
end
-- Turnout coat on a hook. cf = the hook, on the wall, faces +Z
function U.coat(at, parent, color)
	local m = kit.group("TurnoutCoat", parent)
	color = color or hex("#23304A")
	local fab = { collide = false, shadow = false, material = "Fabric" }
	B(m, at, { 0.03, 0.05, 0.09 }, { 0, 0, 0.045 }, ALU, METAL)
	F.oval(m, at, { 0.5, 0.2, 0.2 }, { 0, -0.12, 0.09 }, color, { material = "Fabric" }) B(m, at, { 0.42, 0.78, 0.14 }, { 0, -0.5, 0.09 }, color, fab)
	for _, s in { -1, 1 } do B(m, at, { 0.13, 0.66, 0.12 }, { s * 0.27, -0.45, 0.09 }, color:Lerp(BLACK, 0.12), { collide = false, shadow = false, material = "Fabric", rz = s * 6 }) B(m, at, { 0.138, 0.05, 0.128 }, { s * 0.29, -0.66, 0.09 }, hex("#D7E34A"), { collide = false, shadow = false, rz = s * 6 }) end
	for _, y in { -0.42, -0.76 } do B(m, at, { 0.426, 0.06, 0.146 }, { 0, y, 0.09 }, hex("#D7E34A"), FLAT) B(m, at, { 0.43, 0.022, 0.15 }, { 0, y, 0.09 }, hex("#E6E8EA"), FLAT) end
	B(m, at, { 0.02, 0.74, 0.15 }, { 0, -0.5, 0.09 }, BLACK, FLAT)
	return m
end
-- Row of red lockers: open upper part with coat, helmet and boots, name plate. w0 = width of one
function U.lockers(at, parent, n, w0)
	local m = kit.group("Lockers", parent)
	w0 = w0 or 0.6
	local red, w = K.red:Lerp(K.dark, 0.12), n * w0
	B(m, at, { w, 2.1, 0.02 }, { 0, 1.1, -0.25 }, red:Lerp(BLACK, 0.45), FLAT)
	B(m, at, { w + 0.04, 0.05, 0.54 }, { 0, 2.15, 0 }, red, FLAT) B(m, at, { w + 0.04, 0.1, 0.5 }, { 0, 0.05, 0 }, DARK, FLAT) B(m, at, { w, 0.02, 0.48 }, { 0, 1.72, 0 }, red, FLAT)
	for i = 0, n do B(m, at, { 0.025, 2.05, 0.52 }, { -w / 2 + i * w0, 1.1, 0 }, red, { collide = false, shadow = true }) end
	for i = 0, n - 1 do
		local x = -w / 2 + (i + 0.5) * w0
		if i % 3 == 1 then -- a closed door
			B(m, at, { w0 - 0.04, 1.58, 0.02 }, { x, 0.91, 0.25 }, red:Lerp(K.white, 0.06), FLAT) B(m, at, { 0.025, 0.13, 0.03 }, { x + w0 / 2 - 0.09, 1.0, 0.27 }, ALU, METAL)
			for k = 0, 3 do B(m, at, { w0 * 0.5, 0.012, 0.024 }, { x, 1.5 + k * 0.035, 0.251 }, BLACK, FLAT) end
		else
			U.coat(at * cf(x, 1.62, -0.24), m, i % 2 == 0 and hex("#23304A") or hex("#3A3A36")) U.boots(at * cf(x, 0.1, 0.02), m)
		end
		U.helmet(at * cf(x, 1.73, 0.02), m, ({ hex("#E9E4CF"), hex("#D9C23A"), K.red })[i % 3 + 1])
		F.sign(at * cf(x, 2.15, 0.275), m, { w = 0.3, h = 0.045, text = "SEAT " .. i + 1, bg = K.white, depth = 0.006 })
	end
	B(m, at, { w, 2.1, 0.5 }, { 0, 1.05, 0 }, red, { t = 1, shadow = false })
	return m
end
-- Sectional gate with small windows, closed. cf = floor on the wall, faces +Z
function U.gate(at, parent, w, h, text)
	local m = kit.group("StationGate", parent)
	local n = 6
	for i = 0, n - 1 do
		local y = (i + 0.5) * h / n
		B(m, at, { w, h / n - 0.012, 0.05 }, { 0, y, 0.03 }, i % 2 == 0 and hex("#D8DBDE") or hex("#CDD1D5"), FLAT)
		B(m, at, { w, 0.012, 0.054 }, { 0, y - h / n / 2, 0.028 }, hex("#7D838A"), FLAT)
		if i == 3 then for k = 0, 3 do
			local x = (k - 1.5) * w / 4.4
			B(m, at, { w / 5.6, h / n * 0.62, 0.02 }, { x, y, 0.052 }, DARK, FLAT) B(m, at, { w / 5.6 - 0.05, h / n * 0.62 - 0.05, 0.022 }, { x, y, 0.055 }, hex("#9FC4DA"), NEON)
		end end
	end
	for _, s in { -1, 1 } do B(m, at, { 0.12, h + 0.1, 0.12 }, { s * (w / 2 + 0.06), (h + 0.1) / 2, 0.06 }, hex("#5B626B"), METAL) for i = 0, 5 do B(m, at, { 0.122, 0.11, 0.122 }, { s * (w / 2 + 0.06), 0.1 + i * 0.22, 0.061 }, i % 2 == 0 and C.yellow or BLACK, FLAT) end end
	B(m, at, { w + 0.24, 0.24, 0.2 }, { 0, h + 0.12, 0.1 }, hex("#5B626B"), METAL)
	if text then F.sign(at * cf(0, h + 0.12, 0.205), m, { w = 0.9, h = 0.2, text = text, bg = K.red, color = K.white, depth = 0.01 }) end
	return m
end

------------------------------------------------------------------ servers
-- One rack 0.6 wide, 2.0 high, 0.9 deep, front +Z, full of blinking units
function U.rack(at, parent, seed, o)
	o = o or {}
	local m = kit.group("Rack", parent)
	local rnd = R.random(seed * 77 + 13)
	B(m, at, { 0.6, 2.05, 0.9 }, { 0, 1.025, 0 }, hex("#1A1D22"), { shadow = true })
	for _, s in { -1, 1 } do B(m, at, { 0.03, 1.96, 0.03 }, { s * 0.278, 1.03, 0.455 }, hex("#3B424B"), METAL) end
	local y = 0.1
	local k = 0
	while y < 1.9 do
		local h = ({ 0.09, 0.135, 0.09, 0.18 })[math.floor(rnd() * 4) + 1]
		h = math.min(h, 1.97 - y)
		k += 1
		local kind = k % 5
		local face = B(m, at, { 0.52, h - 0.012, 0.02 }, { 0, y + h / 2, 0.455 }, ({ hex("#30363E"), hex("#262A30"), hex("#3D444D"), hex("#23272D"), hex("#2B3440") })[kind + 1], FLAT)
		local items = {}
		if kind == 1 or kind == 3 then for i = 0, 11 do table.insert(items, { 0.04 + i * 0.062, 0.2, 0.048, 0.6, bg = hex("#0E1013") }) end
		else for i = 0, 5 do table.insert(items, { 0.04 + i * 0.12, 0.15, 0.105, 0.7, bg = hex("#4A525D") }) table.insert(items, { 0.05 + i * 0.12, 0.25, 0.03, 0.5, bg = hex("#15181C") }) end end
		F.draw(face, "Back", items)
		for i = 0, math.floor(rnd() * 2.4) do U.led(m, at, { 0.016, 0.016, 0.006 }, { 0.19 + (i % 4) * 0.03, y + h * 0.5, 0.467 }, LEDS[math.floor(rnd() * 6) + 1], 0.7 + math.floor(rnd() * 5) * 0.6) end
		y += h
	end
	if o.cables ~= false then
		local pen = R.on(m, at)
		local col = ({ K.red, C.sky, C.yellow, hex("#3BE07A") })[seed % 4 + 1]
		for i = 0, 1 do pen.tube("Patch", { { -0.2 + i * 0.05, 1.5 - i * 0.2, 0.465 }, { -0.255, 1.3 - i * 0.1, 0.5 }, { -0.22 + i * 0.04, 0.9 - i * 0.2, 0.465 } }, 0.012, col, "SmoothPlastic", 3) end
	end
	F.sign(at * cf(0, 2.01, 0.46), m, { w = 0.2, h = 0.05, text = "R" .. seed, bg = K.white, depth = 0.008 })
	return m
end
-- Open rack from behind, 0.6 x 2.1 x 0.9: posts, server backs, cable bundles. The open back is +Z
function U.rackBack(at, parent, seed)
	local m = kit.group("RackBack", parent)
	for _, x in { -1, 1 } do for _, z in { -0.42, 0.42 } do B(m, at, { 0.05, 2.1, 0.05 }, { x * 0.28, 1.05, z }, hex("#59636E"), METAL) end end
	for _, y in { 0.06, 2.1 } do B(m, at, { 0.6, 0.05, 0.9 }, { 0, y, 0 }, hex("#59636E"), METAL) end
	B(m, at, { 0.5, 1.95, 0.7 }, { 0, 1.06, -0.06 }, hex("#1B2026"), { shadow = true })
	local p = B(m, at, { 0.5, 1.95, 0.012 }, { 0, 1.06, 0.295 }, hex("#1B2026"), FLAT) F.draw(p, "Back", art.rackBack(seed), false, 70)
	local pen = R.on(m, at)
	for s = -1, 1, 2 do
		local col = ({ K.red, C.sky, C.yellow, hex("#3BE07A"), hex("#E9ECEF") })[(seed + s + 1) % 5 + 1]
		pen.tube("Bundle", { { s * 0.23, 2.1, 0.34 }, { s * 0.22, 1.1, 0.36 }, { s * 0.23, 0.1, 0.34 } }, 0.05, col, "SmoothPlastic", 2)
		for i = 0, 2 do local y = 0.42 + i * 0.52 + (seed % 3) * 0.06 pen.tube("Patch", { { s * 0.22, y + 0.12, 0.35 }, { s * 0.12, y + 0.02, 0.4 }, { s * 0.04, y, 0.305 } }, 0.018, col, "SmoothPlastic", 2) end
		for i = 0, 1 do B(m, at, { 0.07, 0.02, 0.07 }, { s * 0.225, 0.7 + i * 0.8, 0.35 }, BLACK, FLAT) end
	end
	for i = 0, 2 do U.led(m, at, { 0.025, 0.025, 0.01 }, { 0.16, 0.45 + i * 0.55 + (seed % 4) * 0.05, 0.306 }, LEDS[(seed + i) % 6 + 1], 0.6 + i * 0.4) end
	return m
end
-- Lifting trolley with a server on the fork, front +Z
function U.serverLift(at, parent)
	local m = kit.group("ServerLift", parent)
	local yellow = hex("#F2B632")
	for _, s in { -1, 1 } do
		B(m, at, { 0.06, 0.07, 0.8 }, { s * 0.26, 0.09, 0.1 }, yellow, METAL) B(m, at, { 0.05, 1.75, 0.07 }, { s * 0.2, 0.95, -0.24 }, yellow, METAL) B(m, at, { 0.05, 0.03, 0.6 }, { s * 0.16, 0.98, 0.08 }, BLACK, METAL)
		for _, z in { -0.24, 0.45 } do B(m, at, { 0.05, 0.1, 0.1 }, { s * 0.26, 0.05, z }, RUBBER, { shape = "Cylinder", collide = false, shadow = false }) end
	end
	B(m, at, { 0.46, 0.06, 0.07 }, { 0, 1.83, -0.24 }, yellow, METAL) B(m, at, { 0.46, 0.22, 0.12 }, { 0, 0.24, -0.26 }, DARK, FLAT) B(m, at, { 0.4, 0.05, 0.04 }, { 0, 1.2, -0.34 }, BLACK, METAL) Cyl(m, at, 0.012, 0.85, { 0, 1.4, -0.24 }, ALU, METAL)
	B(m, at, { 0.5, 0.17, 0.58 }, { 0, 1.085, 0.1 }, hex("#30363E"), { collide = false, shadow = true }) local f = B(m, at, { 0.5, 0.15, 0.012 }, { 0, 1.085, 0.395 }, hex("#3D444D"), FLAT)
	local it = {} for i = 0, 7 do table.insert(it, { 0.04 + i * 0.115, 0.15, 0.1, 0.7, bg = hex("#15181C") }) end F.draw(f, "Back", it) U.led(m, at, { 0.02, 0.02, 0.008 }, { 0.22, 1.12, 0.404 }, LEDS[3], 1.3)
	B(m, at, { 0.6, 1.9, 0.8 }, { 0, 0.95, 0.05 }, K.white, { t = 1, shadow = false })
	return m
end
-- The goblin's throne: two dead racks, a seat of servers, a crown of patch cables. Faces +Z
function U.throne(at, parent)
	local m = kit.group("GoblinThrone", parent)
	local gold, old = hex("#E8B23A"), hex("#4A4F45")
	-- podium of old servers
	for i = 0, 1 do for k = 0, 1 do B(m, at, { 0.92, 0.13, 1.5 - i * 0.35 }, { (k - 0.5) * 0.94, 0.07 + i * 0.135, 0.1 - i * 0.17 }, (k + i) % 2 == 0 and hex("#3B424B") or old, { shadow = true }) end end
	for i = 0, 5 do U.led(m, at, { 0.05, 0.02, 0.01 }, { -0.75 + i * 0.3, 0.07, 0.856 }, LEDS[i % 6 + 1], 0.4 + i * 0.13) end
	local Q = at * cf(0, 0.27, -0.2)
	B(m, Q, { 0.86, 0.34, 0.62 }, { 0, 0.17, 0 }, hex("#23272D"), { shadow = true })
	for i = 0, 2 do local u = B(m, Q, { 0.8, 0.09, 0.014 }, { 0, 0.07 + i * 0.105, 0.316 }, i == 1 and old or hex("#3B424B"), FLAT) local it = {} for q = 0, 9 do table.insert(it, { 0.03 + q * 0.07, 0.2, 0.055, 0.6, bg = hex("#111316") }) end F.draw(u, "Back", it) U.led(m, Q, { 0.03, 0.016, 0.006 }, { 0.33, 0.07 + i * 0.105, 0.326 }, LEDS[i + 1], 0.9 + i * 0.3) end
	F.oval(m, Q, { 0.78, 0.2, 0.6 }, { 0, 0.38, 0.02 }, K.red:Lerp(BLACK, 0.2), { material = "Fabric" })
	-- arms: towers with drives, gold caps
	for _, s in { -1, 1 } do
		B(m, Q, { 0.2, 0.68, 0.6 }, { s * 0.53, 0.34, 0 }, hex("#2B3036"), { shadow = true }) B(m, Q, { 0.24, 0.05, 0.66 }, { s * 0.53, 0.7, 0.01 }, gold, METAL)
		for i = 0, 3 do B(m, Q, { 0.15, 0.045, 0.012 }, { s * 0.53, 0.58 - i * 0.12, 0.304 }, old, FLAT) end
		F.ball(m, Q, 0.12, { s * 0.53, 0.77, 0.27 }, hex("#5CF2E3"), NEON)
		-- high back towers
		B(m, Q, { 0.18, 1.75, 0.22 }, { s * 0.49, 0.875, -0.36 }, hex("#23272D"), { shadow = true }) B(m, Q, { 0.22, 0.05, 0.26 }, { s * 0.49, 1.77, -0.36 }, gold, METAL)
		kit.part({ class = "WedgePart", name = "Spike", size = { 0.1, 0.34, 0.1 }, cf = Q * cf(s * 0.49, 1.96, -0.36, s * 90), color = gold, material = "Metal", collide = false, shadow = false, parent = m })
		for i = 0, 5 do U.led(m, Q, { 0.02, 0.02, 0.006 }, { s * 0.49, 0.95 + i * 0.13, -0.247 }, i % 2 == 0 and hex("#5CF2E3") or LEDS[i + 1], 0.5 + i * 0.2) end
	end
	B(m, Q, { 0.8, 1.45, 0.12 }, { 0, 1.0, -0.38 }, K.red:Lerp(BLACK, 0.3), { material = "Fabric", collide = false, shadow = true })
	for x = -1, 1 do for y = 0, 3 do F.ball(m, Q, 0.05, { x * 0.22 + (y % 2) * 0.1 - 0.05, 0.62 + y * 0.28, -0.32 }, gold, METAL) end end
	B(m, Q, { 0.86, 0.1, 0.16 }, { 0, 1.75, -0.38 }, gold, METAL)
	for i = -2, 2 do kit.part({ class = "WedgePart", name = "Spike", size = { 0.05, 0.3 - math.abs(i) * 0.06, 0.12 }, cf = Q * cf(i * 0.15, 1.95 - math.abs(i) * 0.03, -0.38, 90), color = gold, material = "Metal", collide = false, shadow = false, parent = m }) end
	U.coil(Q * cf(0, 1.5, -0.3, 0, 90), m, 0.34, hex("#5CF2E3"), 2)
	return m
end
------------------------------------------------------------------ wall slats, exit sign
function U.slats(g, at, w, y1, y2, step, depth, tones)
	B(g, at, { w, y2 - y1, 0.01 }, { 0, (y1 + y2) / 2, 0.005 }, tones and BLACK or hex("#2A211B"), FLAT)
	local n = math.floor(w / step)
	for i = 0, n - 1 do B(g, at, { step * 0.56, y2 - y1, depth or 0.035 }, { -w / 2 + (i + 0.5) * w / n, (y1 + y2) / 2, (depth or 0.035) / 2 + 0.008 }, tones and tones[i % #tones + 1] or (i % 3 == 0 and hex("#C79E70") or hex("#D2AC7D")), { material = tones and "Fabric" or "Wood", collide = false, shadow = false, name = "Slat" }) end
end
function U.exitSign(at, parent)
	local s = B(parent, at, { 0.42, 0.2, 0.03 }, { 0, 0, 0 }, hex("#1E9E5A"), FLAT)
	F.draw(s, "Back", { { 0, 0, 1, 1, bg = hex("#1E9E5A") }, { 0.08, 0.3, 0.3, 0.4, text = "<", color = K.white }, { 0.45, 0.15, 0.4, 0.7, bg = K.white }, { 0.52, 0.28, 0.1, 0.57, bg = hex("#1E9E5A") } }, true)
end
return U
