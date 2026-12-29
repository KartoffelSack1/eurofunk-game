-- The control desk, used by the showroom and by Musterstadt.
-- edesk.build(cf, parent, opts?) -> Model with 7 child Models named like the PartIds.
-- Origin = floor centre, the operator sits at +Z and looks to -Z. About 3.03 x 1.43 m.
-- opts: name (default "EDesk"), height (desk top in m, 0.69 to 1.18, default 0.78),
--       status ("green" | "red"), screens (false = dark screens).
-- The Top model holds the parts PortRadio and PortPhone (untagged; the map may tag them).
local kit = require("./kit")
local roblox = kit.roblox
local Instance, CFrame, Vector3, Color3, UDim, UDim2, Enum =
	roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.UDim, roblox.UDim2, roblox.Enum

local edesk = {}
edesk.parts = { "Frame", "RackBody", "Backbone", "Top", "Touchscreen", "Monitors", "LightBar" }

local hex = Color3.fromHex
local C = {
	top = hex("#F4F5F7"), body = hex("#434951"), panel = hex("#59616B"), slat = hex("#23272C"), metal = hex("#A9AFB7"),
	edge = hex("#23262B"), red = kit.colors.red, green = hex("#3BE07F"), warn = hex("#FF3B4E"), black = hex("#0E1013"),
}
-- screen colors
local U = {
	bg = hex("#101720"), bar = hex("#1B2633"), row = hex("#182230"), text = hex("#E8EEF5"), dim = hex("#8FA1B5"),
	red = hex("#FF4D5E"), amber = hex("#FFB43B"), green = hex("#3FD58A"), blue = hex("#4AA8FF"),
	land = hex("#DDE6D5"), park = hex("#B4D6A0"), road = hex("#FFFFFF"), main = hex("#F6D27A"), water = hex("#9CCBEA"), house = hex("#C6CBD2"),
}
edesk.screenColors = U

-- ---------- small screen kit (everything in 0..1 of the parent) ----------
local function box(parent, x, y, w, h, color, corner)
	local f = Instance.new("Frame")
	f.Name = "Box"
	f.Position, f.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	f.BackgroundColor3, f.BorderSizePixel = color, 0
	if corner then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(corner, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end
local function txt(parent, x, y, w, h, text, color, align)
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.Position, l.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	l.BackgroundTransparency, l.Text, l.TextScaled, l.TextColor3 = 1, text, true, color or U.text
	l.Font = Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment[align or "Left"]
	l.Parent = parent
	return l
end
local function screen(part, face, pps, bg)
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face = "Screen", Enum.NormalId[face]
	g.SizingMode, g.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, pps
	g.LightInfluence = 0
	g.Parent = part
	return box(g, 0, 0, 1, 1, bg or U.bg)
end
edesk.box, edesk.txt, edesk.screen = box, txt, screen

-- A plain invented town map. pins = { {x, y, color, label?}, ... }
function edesk.drawMap(p, pins)
	box(p, 0, 0, 1, 1, U.land)
	box(p, 0.0, 0.62, 0.3, 0.38, U.park)
	box(p, 0.7, 0.06, 0.22, 0.26, U.park)
	-- a stepped river
	for i, r in { { 0.42, 0, 0.05, 0.24 }, { 0.42, 0.2, 0.22, 0.06 }, { 0.59, 0.2, 0.05, 0.36 }, { 0.59, 0.52, 0.41, 0.06 } } do
		box(p, r[1], r[2], r[3], r[4], U.water)
	end
	for _, r in { { 0.12, 0, 0.012, 1 }, { 0.32, 0, 0.012, 1 }, { 0.52, 0.3, 0.012, 0.7 }, { 0.82, 0.3, 0.012, 0.7 }, { 0, 0.16, 0.42, 0.02 },
		{ 0.32, 0.8, 0.68, 0.02 }, { 0.12, 0.58, 0.4, 0.02 } } do
		box(p, r[1], r[2], r[3], r[4], U.road)
	end
	box(p, 0, 0.38, 1, 0.045, U.main)
	box(p, 0.68, 0, 0.024, 1, U.main)
	for _, h in { { 0.16, 0.22 }, { 0.22, 0.22 }, { 0.16, 0.46 }, { 0.23, 0.46 }, { 0.36, 0.46 }, { 0.43, 0.46 }, { 0.36, 0.64 }, { 0.43, 0.64 }, { 0.36, 0.86 },
		{ 0.45, 0.86 }, { 0.56, 0.64 }, { 0.74, 0.64 }, { 0.74, 0.86 }, { 0.87, 0.64 }, { 0.87, 0.86 }, { 0.87, 0.44 }, { 0.03, 0.22 }, { 0.03, 0.46 } } do
		box(p, h[1], h[2], 0.042, 0.07, U.house, 0.12)
	end
	for _, pin in pins or {} do
		local s = pin.s or 0.05
		box(p, pin[1] - s * 0.65, pin[2] - s * 1.15, s * 1.3, s * 2.3, hex("#FFFFFF"), 0.5)
		box(p, pin[1] - s * 0.45, pin[2] - s * 0.8, s * 0.9, s * 1.6, pin[3], 0.5)
		if pin[4] then
			box(p, pin[1] + s * 0.8, pin[2] - 0.045, 0.2, 0.09, U.bg, 0.25)
			txt(p, pin[1] + s * 0.8 + 0.01, pin[2] - 0.035, 0.18, 0.07, pin[4], U.text, "Center")
		end
	end
end
local function header(p, title, right)
	box(p, 0, 0, 1, 0.12, U.bar)
	box(p, 0, 0, 0.015, 0.12, C.red)
	txt(p, 0.04, 0.025, 0.55, 0.07, title)
	if right then txt(p, 0.6, 0.03, 0.37, 0.06, right, U.dim, "Right") end
end
local pages = {}
pages[1] = function(p) -- list of cases
	header(p, "Einsatzliste", "4 open")
	for i, r in { { U.red, "Fire alarm", "Birch Lane" }, { U.amber, "Cat in tree", "Old Oak" }, { U.blue, "Water leak", "Mill Bridge" }, { U.green, "Test case", "Town Hall" },
		{ U.dim, "Closed", "Market Square" } } do
		local y = 0.15 + (i - 1) * 0.165
		box(p, 0.03, y, 0.94, 0.145, U.row, 0.1)
		box(p, 0.03, y, 0.025, 0.145, r[1])
		txt(p, 0.09, y + 0.03, 0.42, 0.085, r[2])
		txt(p, 0.53, y + 0.04, 0.4, 0.065, r[3], U.dim, "Right")
	end
end
pages[2] = function(p)
	edesk.drawMap(p, { { 0.26, 0.4, U.red }, { 0.52, 0.74, U.blue }, { 0.82, 0.4, U.green } })
	box(p, 0.02, 0.04, 0.3, 0.11, U.bg, 0.2)
	txt(p, 0.04, 0.06, 0.26, 0.07, "Musterstadt", nil, "Center")
end
pages[3] = function(p) -- case details
	header(p, "New call", "00:12")
	for i, r in { { "Where", "Old Oak, Park Road" }, { "What", "Cat in tree" }, { "Who", "Neighbour" } } do
		local y = 0.17 + (i - 1) * 0.16
		txt(p, 0.04, y + 0.03, 0.18, 0.07, r[1], U.dim)
		box(p, 0.24, y, 0.72, 0.13, U.row, 0.15)
		txt(p, 0.27, y + 0.025, 0.66, 0.08, r[2])
	end
	box(p, 0.04, 0.7, 0.44, 0.22, C.red, 0.2)
	txt(p, 0.06, 0.755, 0.4, 0.11, "Send unit", nil, "Center")
	box(p, 0.52, 0.7, 0.44, 0.22, U.bar, 0.2)
	txt(p, 0.54, 0.755, 0.4, 0.11, "Save", U.dim, "Center")
end
pages[4] = function(p) -- vehicles
	header(p, "Vehicles", "6 ready")
	for i = 1, 8 do
		local x, y = 0.03 + ((i - 1) % 2) * 0.48, 0.15 + ((i - 1) // 2) * 0.205
		local col = ({ U.green, U.green, U.red, U.green, U.green, U.amber, U.green, U.green })[i]
		box(p, x, y, 0.46, 0.18, U.row, 0.1)
		txt(p, x + 0.03, y + 0.045, 0.27, 0.09, ({ "Fire 1", "Fire 2", "Fire 3", "Ladder", "Rescue 1", "Rescue 2", "Van 1", "Van 2" })[i])
		box(p, x + 0.33, y + 0.045, 0.1, 0.09, col, 0.35)
	end
end
pages[5] = function(p) -- day overview
	header(p, "Today", "all good")
	for i, h in { 0.18, 0.3, 0.22, 0.42, 0.5, 0.36, 0.28, 0.2 } do
		box(p, 0.06 + (i - 1) * 0.113, 0.7 - h, 0.08, h, if i == 5 then C.red else U.blue, 0.08)
	end
	box(p, 0.04, 0.71, 0.92, 0.008, U.dim)
	for i, s in { "Radio", "Phone", "Data" } do
		local x = 0.04 + (i - 1) * 0.313
		box(p, x, 0.78, 0.293, 0.15, U.row, 0.2)
		box(p, x + 0.02, 0.825, 0.035, 0.06, U.green, 0.5)
		txt(p, x + 0.075, 0.815, 0.2, 0.08, s)
	end
end
edesk.pages = pages

-- ---------- geometry ----------
-- All rings share one centre in front of the desk (local x = 0, z = ZC).
local ZC, R_OUT, R_IN = 1.395, 1.978, 1.058

function edesk.build(cf, parent, opts)
	opts = opts or {}
	local H = math.clamp(opts.height or 0.78, 0.69, 1.18)
	local lit = opts.screens ~= false
	local root = kit.group(opts.name or "EDesk", parent)
	local M = {}
	for _, n in edesk.parts do M[n] = kit.group(n, root) end

	-- point on the ring: a = degrees to the right, r = radius, local +Z looks to the operator
	local function ring(a, r, y, rx)
		local t = math.rad(a)
		return cf * kit.cf(r * math.sin(t), y, ZC - r * math.cos(t), -a, rx)
	end
	local function chord(r, step) return 2 * r * math.tan(math.rad(step / 2)) end
	local function part(m, name, size, c, color, material, extra)
		local p = { name = name, size = size, cf = c, color = color, material = material, parent = M[m] }
		for k, v in extra or {} do p[k] = v end
		return kit.part(p)
	end
	local thin = { collide = false, shadow = false }

	-- 1 Frame: two lifting columns, feet, curved beam
	for _, a in { -34, 34 } do
		part("Frame", "Foot", { 0.12, 0.05, 0.82 }, ring(a, 1.42, 0.025), C.edge, "Metal")
		part("Frame", "ColumnLow", { 0.17, 0.42, 0.12 }, ring(a, 1.36, 0.26), C.metal, "Metal")
		part("Frame", "ColumnHigh", { 0.13, H - 0.08 - 0.4, 0.085 }, ring(a, 1.36, 0.4 + (H - 0.48) / 2), hex("#D5D9DE"), "Metal")
		part("Frame", "ColumnRing", { 0.185, 0.03, 0.135 }, ring(a, 1.36, 0.47), C.red, "SmoothPlastic", thin)
		part("Frame", "Bracket", { 0.1, 0.05, 0.72 }, ring(a, 1.5, H - 0.065), C.edge, "Metal")
	end
	for _, a in { -30, -10, 10, 30 } do
		part("Frame", "Beam", { chord(1.55, 20), 0.07, 0.07 }, ring(a, 1.52, H - 0.085), C.metal, "Metal")
	end

	-- 2 RackBody: curved body, louvres at the back, rack units at the operator side
	for i = 1, 6 do
		local a = -37.5 + (i - 1) * 15
		part("RackBody", "Body", { chord(1.85, 15), 0.5, 0.36 }, ring(a, 1.67, 0.34), C.body)
		part("RackBody", "Plinth", { chord(1.8, 15), 0.09, 0.28 }, ring(a, 1.66, 0.045), C.black)
		if i >= 2 and i <= 5 then
			for k = 1, 4 do -- louvres
				part("RackBody", "Louvre", { 0.4, 0.05, 0.025 }, ring(a, 1.858, 0.19 + (k - 1) * 0.1, 35), C.slat, "Metal", thin)
			end
		else
			part("RackBody", "SidePanel", { 0.42, 0.42, 0.015 }, ring(a, 1.853, 0.34), C.panel, nil, thin)
		end
	end
	for i, a in { -7.5, 7.5 } do
		for k = 1, 3 do
			local unit = part("RackBody", "RackUnit", { 0.36, 0.11, 0.02 }, ring(a, 1.482, 0.2 + (k - 1) * 0.135), if k == 2 then C.metal else C.panel, "Metal", thin)
			local g = screen(unit, "Back", 60, unit.Color)
			for d = 1, 4 do box(g, 0.05 + d * 0.06, 0.4, 0.035, 0.2, if d == 3 and i == 1 then U.amber else U.green, 0.5) end
			for d = 0, 6 do box(g, 0.5 + d * 0.06, 0.25, 0.025, 0.5, C.slat) end
		end
	end

	-- 3 Backbone: posts, rails, white back panels with the name
	for _, a in { -40, -14, 14, 40 } do
		part("Backbone", "Post", { 0.06, 0.76, 0.05 }, ring(a, 1.945, H + 0.27), C.metal, "Metal")
	end
	for i = 1, 5 do
		local a = -37 + (i - 1) * 18.5
		local w = chord(2.0, 18.5)
		part("Backbone", "Rail", { w, 0.05, 0.05 }, ring(a, 1.945, H + 0.42), C.edge, "Metal")
		local p = part("Backbone", "BackPanel", { w - 0.004, 0.46, 0.025 }, ring(a, 1.99, H + 0.4), C.top)
		part("Backbone", "RedLine", { w, 0.03, 0.03 }, ring(a, 1.99, H + 0.155), C.red, nil, thin)
		if i == 3 then kit.text(p, { text = "eurofunk", face = "Front", color = C.red, size = 0.34, pps = 120, logo = true }) end
	end

	-- 4 Top: curved white plate made of 8 slices (box + two wedges), dark front edge, two fold-away consoles
	local n, span, T = 8, 100, 0.035
	local step = span / n
	local half = math.rad(step / 2)
	for i = 1, n do
		local a = -span / 2 + step * (i - 0.5)
		local zi, zo = R_IN * math.cos(half), R_OUT * math.cos(half) -- ring depth of this slice
		local wi, wo = R_IN * math.sin(half), R_OUT * math.sin(half)
		local d = zo - zi
		part("Top", "Plate", { wi * 2 + 0.006, T, d }, ring(a, (zi + zo) / 2, H - T / 2), C.top)
		for _, s in { -1, 1 } do
			-- wedge: local Y points sideways, local Z to the back, so the wide end is at the outer edge
			local mid = ring(a, (zi + zo) / 2, H - T / 2) * kit.cf(s * (wi + (wo - wi) / 2), 0, 0)
			local turn = CFrame.fromMatrix(Vector3.new(0, 0, 0), Vector3.new(0, s, 0), Vector3.new(s, 0, 0), Vector3.new(0, 0, -1))
			part("Top", "PlateSide", { T, wo - wi + 0.004, d }, mid * turn, C.top, nil, { class = "WedgePart", shadow = false })
		end
		part("Top", "FrontEdge", { wi * 2 + 0.004, T + 0.012, 0.03 }, ring(a, zi, H - T / 2 - 0.004), C.edge)
	end
	for _, s in { -1, 1 } do
		local at = ring(s * 38, 1.42, H)
		part("Top", "Console", { 0.36, 0.02, 0.2 }, at * kit.cf(0, 0.008, 0), C.edge)
		part("Top", "ConsoleLid", { 0.36, 0.19, 0.016 }, at * kit.cf(0, 0.1, -0.125, 0, -22), C.metal, "Metal")
		for k = 1, 3 do
			local isPort = k ~= 2
			local name = if not isPort then "Socket" elseif s == 1 then (if k == 1 then "PortRadio" else "PortPhone") else "Socket"
			local col = if name == "PortRadio" then U.blue elseif name == "PortPhone" then U.amber else C.black
			part("Top", name, { 0.075, 0.035, 0.075 }, at * kit.cf(-0.11 + (k - 1) * 0.11, 0.03, 0.02), col, nil, thin)
		end
	end

	-- 5 Touchscreen: 45 degrees, on a small wedge housing, with keyboard and mouse
	local tc = ring(0, 1.42, H + 0.135, -45)
	part("Touchscreen", "Housing", { 0.4, 0.2, 0.2 }, ring(0, 1.52, H + 0.1), C.edge, nil, { class = "WedgePart" }).CFrame = ring(0, 1.51, H + 0.09) * kit.cf(0, 0, 0, 180)
	part("Touchscreen", "Bezel", { 0.58, 0.34, 0.025 }, tc, C.black)
	local ts = part("Touchscreen", "Screen", { 0.55, 0.31, 0.006 }, tc * kit.cf(0, 0, 0.014), U.bg, nil, thin)
	if lit then
		local g = screen(ts, "Back", 180)
		header(g, "Radio + Phone", "ready")
		for i, t in { "Call", "Radio 1", "Radio 2", "Gate", "Door", "Lights", "Alarm", "Help", "End" } do
			local x, y = 0.03 + ((i - 1) % 3) * 0.32, 0.16 + ((i - 1) // 3) * 0.275
			box(g, x, y, 0.3, 0.25, if i == 1 then hex("#1F9D5C") elseif i == 9 then C.red elseif i <= 3 then hex("#2A6FB0") else U.bar, 0.15)
			txt(g, x + 0.02, y + 0.07, 0.26, 0.11, t, nil, "Center")
		end
	end
	local kb = part("Touchscreen", "Keyboard", { 0.42, 0.018, 0.13 }, ring(0, 1.17, H + 0.01), C.edge)
	local kg = screen(kb, "Top", 90, C.edge)
	for r = 0, 3 do for k = 0, 12 do box(kg, 0.02 + k * 0.074, 0.06 + r * 0.23, 0.062, 0.19, hex("#4A5058"), 0.2) end end
	part("Touchscreen", "Mouse", { 0.06, 0.028, 0.1 }, ring(16, 1.18, H + 0.014), C.edge)

	-- 6 Monitors: five 27 inch screens in a shallow arc
	for i = 1, 5 do
		local a = -37 + (i - 1) * 18.5
		part("Monitors", "Arm", { 0.09, 0.09, 0.06 }, ring(a, 1.91, H + 0.42), C.edge, "Metal", thin)
		part("Monitors", "Bezel", { 0.606, 0.352, 0.03 }, ring(a, 1.872, H + 0.42), C.black)
		local s = part("Monitors", "Screen", { 0.59, 0.332, 0.006 }, ring(a, 1.855, H + 0.422), U.bg, nil, thin)
		if lit then pages[i](screen(s, "Back", 180)) end
	end

	-- 7 LightBar: slim bar above, white light, status light at both ends, two small speakers
	local y = H + 0.93
	for _, a in { -14, 14 } do
		part("LightBar", "Post", { 0.035, 0.36, 0.035 }, ring(a, 1.945, H + 0.77), C.metal, "Metal")
		part("LightBar", "Holder", { 0.035, 0.03, 0.2 }, ring(a, 1.86, y + 0.02), C.metal, "Metal")
	end
	local on = if opts.status == "red" then C.warn else C.green
	for i = 1, 3 do
		local a = -17 + (i - 1) * 17
		local w = chord(1.8, 17)
		part("LightBar", "Bar", { w, 0.05, 0.13 }, ring(a, 1.76, y), C.top)
		local strip = part("LightBar", "Lamp", { w - 0.03, 0.012, 0.07 }, ring(a, 1.76, y - 0.03), hex("#FFF6E4"), "Neon", thin)
		if i == 2 then kit.light(strip, { class = "SurfaceLight", range = 7, brightness = 0.8 }).Face = Enum.NormalId.Bottom end
		if i ~= 2 then
			local spk = part("LightBar", "Speaker", { 0.2, 0.075, 0.05 }, ring(a, 1.70, y - 0.055), C.edge)
			local g = screen(spk, "Back", 90, C.edge)
			for d = 0, 7 do box(g, 0.08 + d * 0.11, 0.2, 0.05, 0.6, C.black, 0.4) end
		end
	end
	for _, s in { -1, 1 } do
		part("LightBar", "StatusLight", { 0.13, 0.07, 0.14 }, ring(s * 27.7, 1.76, y), on, "Neon", thin)
		part("LightBar", "EndCap", { 0.02, 0.07, 0.14 }, ring(s * 30, 1.76, y), C.top, nil, thin)
	end
	return root
end

return edesk
