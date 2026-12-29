-- Town and mountains in front of a big window that looks to +Z (cheap, no shadows). Used by the maps of the floors.
-- outlook(root, { base = height of the valley in meters, seed }) -> group. No rail or roof: the map adds what stands close.
-- The sun stands behind the mountains, so the colours are lighter than they would be in the sun.
local kit = require("./kit")
local F = require("./furniture")
local R = require("./controlroom")
local cf, K, B, Cyl = kit.cf, kit.colors, F.box, F.cyl
local hex = kit.roblox.Color3.fromHex
local O = cf(0, 0, 0)

return function(root, o)
	local g = kit.group("Outlook", root)
	local far = { collide = false, shadow = false }
	local rnd = R.random(o.seed or 23)
	local BASE = o.base
	kit.part({ name = "Valley", size = { 620, 1, 480 }, cf = cf(-40, BASE - 0.5, 117), color = hex("#9DBB74"), material = "Grass", collide = false, shadow = false, parent = g })
	for i = 0, 8 do B(g, cf(-104 + i * 26, BASE + 0.06, 118 + math.sin(i * 0.9) * 8, math.sin(i) * 14), { 30, 0.1, 7 }, { 0, 0, 0 }, hex("#A9D3E2"), far) end
	for i = 0, 9 do B(g, cf(-115 + i * 25, BASE + 0.1, 128 + (i % 3) * 9, i * 23), { 26, 0.1, 11 + i % 4 * 3 }, { 0, 0, 0 }, ({ hex("#B4CE85"), hex("#D2CD84"), hex("#8FB46C") })[i % 3 + 1], { collide = false, shadow = false, material = "Grass" }) end
	-- houses: body with windows, two roof wedges
	local function house(x, z, ry, w, d, h, wall, roof)
		local q = cf(x, BASE, z, ry)
		local b = B(g, q, { w, h, d }, { 0, h / 2, 0 }, wall, far)
		local win = {}
		for row = 0, 2 do for k = 0, 4 do table.insert(win, { 0.07 + k * 0.186, 0.1 + row * 0.3, 0.1, 0.16, bg = hex("#5B6B79") }) end end
		F.draw(b, "Front", win, false, 5)
		for _, s in { -1, 1 } do kit.part({ class = "WedgePart", name = "RoofTop", size = { w + 1.2, d * 0.36, d / 2 + 0.7 }, cf = q * cf(0, h + d * 0.18 - 0.05, s * (d / 4 + 0.35), s == 1 and 180 or 0), color = roof:Lerp(K.white, s == 1 and 0 or 0.1), material = "Slate", collide = false, shadow = false, parent = g }) end
		return q
	end
	local walls = { hex("#FFF8EA"), hex("#F6E6C8"), hex("#FFFFFF"), hex("#EFDCC0"), hex("#F8ECD8") }
	local roofs = { hex("#B0644B"), hex("#8C6B5C"), hex("#C07458"), hex("#7D838B") }
	for i = 0, 26 do
		local row, k = i % 3, i // 3
		house(-84 + k * 20 + row * 6.5 + rnd(-2.5, 2.5), 62 + row * 17 + rnd(-3, 3), rnd(-24, 24), 10 + rnd(0, 4), 8 + rnd(0, 2.5), 7 + rnd(0, 2), walls[i % 5 + 1], roofs[i * 3 % 4 + 1])
	end
	-- church with an onion tower, as everywhere in the valley
	do
		local q = house(19, 74, 14, 20, 9, 9, hex("#FFFDF6"), hex("#7D838B"))
		B(g, q, { 4.6, 21, 4.6 }, { -12, 10.5, 0 }, hex("#FFFDF6"), far) for _, z in { -2.32 } do Cyl(g, q * cf(-12, 17.5, z, 0, 90), 2.6, 0.1, { 0, 0, 0 }, hex("#3B424B"), far) Cyl(g, q * cf(-12, 17.5, z - 0.06, 0, 90), 2.3, 0.1, { 0, 0, 0 }, hex("#F3E3B0"), far) end
		B(g, q, { 5.2, 0.5, 5.2 }, { -12, 21.2, 0 }, hex("#8FB5A4"), far) F.oval(g, q, { 5.4, 4.6, 5.4 }, { -12, 23.2, 0 }, hex("#7FB09C")) Cyl(g, q, 1.7, 2.2, { -12, 26, 0 }, hex("#FFFDF6"), far) F.oval(g, q, { 2.6, 2.4, 2.6 }, { -12, 27.8, 0 }, hex("#7FB09C")) Cyl(g, q, 0.35, 5, { -12, 30.5, 0 }, hex("#E8B23A"), far) F.ball(g, q, 0.9, { -12, 31, 0 }, hex("#E8B23A"), far)
	end
	for i = 0, 35 do local x, z, s = rnd(-112, 112), rnd(56, 112), rnd(2.4, 4) F.oval(g, O, { s, s * 2.5, s }, { x, BASE + s * 1.15, z }, ({ hex("#6D9C62"), hex("#7FAE6C"), hex("#5E8D60") })[i % 3 + 1], { material = "Grass" }) end
	-- mountains: ridges from uneven peaks with shoulders; forest, rock, snow
	local layers = { { 150, 20, 30, "#7DA277", 13, "Grass", 0 }, { 200, 44, 62, "#8FA9A4", 12, "Slate", 0.2 }, { 262, 78, 116, "#A9BCCB", 12, "Slate", 0.4 } }
	for l, L in layers do
		for i = 0, L[5] do
			local a = -118 + i * 184 / L[5] + rnd(-4, 4)
			local h, w = rnd(L[2], L[3]), 2 * math.pi * L[1] * 184 / 360 / L[5]
			local q = cf(0, BASE, 14, a) * cf(0, 0, L[1] + rnd(0, 14))
			local function peak(x, ph, pw, z, snow)
				local skew = rnd(0.35, 0.65)
				for _, s in { -1, 1 } do
					local half = pw * (s == 1 and skew or 1 - skew)
					local base = hex(L[4]):Lerp(hex("#4F6272"), s == 1 and 0.2 or rnd(0, 0.06))
					kit.part({ class = "WedgePart", name = "Mountain", size = { 9, ph, half }, cf = q * cf(x + s * half / 2, ph / 2 - 1, z, s == 1 and -90 or 90), color = base, material = L[6], collide = false, shadow = false, parent = g })
					if snow > 0 then kit.part({ class = "WedgePart", name = "Snow", size = { 10, ph * snow, half * snow }, cf = q * cf(x + s * half * snow / 2, ph - 1 - ph * snow / 2 + 0.06, z, s == 1 and -90 or 90), color = hex("#FFFFFF"):Lerp(hex("#BFD0DF"), s == 1 and 0.55 or 0.05), material = "Snow", collide = false, shadow = false, parent = g }) end
				end
			end
			peak(0, h, w * 1.55, 0, L[7])
			peak(w * rnd(0.32, 0.5), h * rnd(0.62, 0.8), w * 1.1, -6, l == 3 and L[7] * 0.7 or 0)
		end
	end
	return g
end
