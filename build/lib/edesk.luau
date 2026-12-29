-- The control desk, used by the showroom and by Musterstadt.
-- edesk.build(cf, parent, opts?) -> Model with 7 child Models named like the PartIds.
-- Origin = floor centre, the operator sits at +Z and looks to -Z. About 3.2 x 1.45 m.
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
	top = hex("#E9EBED"), body = hex("#4A515A"), panel = hex("#626B76"), slat = hex("#15181C"), metal = hex("#A9AFB7"), silver = hex("#C9CED4"),
	edge = hex("#1D2024"), red = kit.colors.red, green = hex("#3BE07F"), warn = hex("#FF3B4E"), black = hex("#0C0E11"),
}
-- screen colors (dark mode)
local U = {
	bg = hex("#0D131A"), bar = hex("#18222E"), row = hex("#141D27"), row2 = hex("#1A2531"), line = hex("#263443"), text = hex("#E8EEF5"), dim = hex("#8496A9"),
	red = hex("#FF4D5E"), amber = hex("#FFB43B"), green = hex("#3FD58A"), blue = hex("#4AA8FF"), violet = hex("#A98BFF"),
	land = hex("#18212B"), park = hex("#1B3A2D"), road = hex("#3B4959"), main = hex("#7D6A3C"), water = hex("#14405F"), house = hex("#2A3746"),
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
local function txt(parent, x, y, w, h, text, color, align, font)
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.Position, l.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	l.BackgroundTransparency, l.Text, l.TextScaled, l.TextColor3 = 1, text, true, color or U.text
	l.FontFace = kit.roblox.Font.fromEnum(Enum.Font[font or "GothamBold"])
	l.TextXAlignment = Enum.TextXAlignment[align or "Left"]
	l.Parent = parent
	return l
end
-- a glowing screen; bg = false keeps the part visible behind the drawing
local function screen(part, face, pps, bg)
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face = "Screen", Enum.NormalId[face]
	g.SizingMode, g.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, pps
	g.LightInfluence = 0
	g.Parent = part
	local f = box(g, 0, 0, 1, 1, bg or U.bg)
	if bg == false then f.BackgroundTransparency = 1 end
	return f
end
-- the same for printed or painted faces: lit by the room, does not glow
local function face(part, side, pps, bg)
	local f = screen(part, side, pps, bg)
	f.Parent.LightInfluence = 1
	return f
end
edesk.box, edesk.txt, edesk.screen, edesk.face = box, txt, screen, face

-- An invented town in dark mode. pins = { {x, y, color, label?, s = size?}, ... }
-- o: aspect (width / height of p), names (street names), route (color)
function edesk.drawMap(p, pins, o)
	o = o or {}
	local asp = o.aspect or 1.78
	box(p, 0, 0, 1, 1, U.land)
	local xs = { -0.02, 0.09, 0.2, 0.31, 0.44, 0.56, 0.68, 0.79, 0.9, 1.02 }
	local ys = { -0.04, 0.16, 0.38, 0.58, 0.8, 1.04 }
	local function river(x) return 0.27 + 0.07 * math.sin(x * 6.2 + 0.6) + math.max(0, x - 0.55) * 0.75 end
	local parks = { ["2/5"] = true, ["7/1"] = true, ["8/1"] = true, ["4/4"] = true }
	local seed = 11
	local function rnd() seed = (seed * 16807) % 2147483647; return seed / 2147483647 end
	local gx, gy = 0.008, 0.008 * asp
	for i = 1, #xs - 1 do for j = 1, #ys - 1 do
		local x0, x1, y0, y1 = xs[i] + gx, xs[i + 1] - gx, ys[j] + gy, ys[j + 1] - gy
		if parks[i .. "/" .. j] then
			box(p, x0, y0, x1 - x0, y1 - y0, U.park, 0.08)
			box(p, x0 + (x1 - x0) * 0.45, y0, 0.003, y1 - y0, hex("#2A5441"))
			box(p, x0, y0 + (y1 - y0) * 0.55, x1 - x0, 0.005, hex("#2A5441"))
		else
			local nx = 2 + math.floor(rnd() * 2)
			local w, h = (x1 - x0) / nx, (y1 - y0) / 2
			for a = 0, nx - 1 do for b = 0, 1 do
				local bw, bh = w * (0.55 + rnd() * 0.33), h * (0.5 + rnd() * 0.36)
				local bx, by = x0 + a * w, if b == 0 then y0 else y1 - bh
				local r0, r1 = river(bx) - 0.045, river(bx + bw) + 0.045
				if not (by + bh > math.min(r0, r1) and by < math.max(r0, r1)) and rnd() > 0.08 then
					box(p, bx, by, bw, bh, if rnd() > 0.8 then hex("#33435A") else U.house)
				end
			end end
		end
	end end
	local n = 56
	for i = 0, n - 1 do -- the river, in many small steps
		box(p, i / n, river((i + 0.5) / n) - 0.035, 1 / n + 0.001, 0.07, U.water)
	end
	for i = 2, #xs - 1 do if i ~= 6 then box(p, xs[i] - 0.0028, 0, 0.0056, 1, U.road) end end
	for j = 2, #ys - 1 do if j ~= 3 then box(p, 0, ys[j] - 0.0028 * asp, 1, 0.0056 * asp, U.road) end end
	box(p, 0, 0.38 - 0.0055 * asp, 1, 0.011 * asp, U.main)
	box(p, 0.56 - 0.0055, 0, 0.011, 1, U.main)
	if o.route then -- from the station to the case
		local rx, ry = 0.005, 0.005 * asp
		box(p, 0.31 - rx / 2, 0.58, rx, 0.22, o.route)
		box(p, 0.09, 0.58 - ry / 2, 0.2225, ry, o.route)
		box(p, 0.31 - rx / 2, 0.8 - ry / 2, 0.25, ry, o.route)
		box(p, 0.09 - rx / 2, 0.38, rx, 0.2 + ry / 2, o.route)
	end
	if o.names then
		for _, s in { { 0.61, 0.345, "Main Road" }, { 0.12, 0.545, "Park Road" }, { 0.7, 0.765, "Station Road" }, { 0.02, 0.126, "Mill Lane" }, { 0.21, 0.86, "City Park" } } do
			txt(p, s[1], s[2], 0.16, 0.026, s[3], U.dim, nil, "Gotham")
		end
	end
	for _, pin in pins or {} do
		local s = pin.s or 0.03
		local x, y = pin[1], pin[2]
		local halo = box(p, x - s, y - s * asp, s * 2, s * 2 * asp, pin[3], 0.5)
		halo.BackgroundTransparency = 0.72
		box(p, x - s * 0.55, y - s * 0.55 * asp, s * 1.1, s * 1.1 * asp, hex("#FFFFFF"), 0.5)
		box(p, x - s * 0.4, y - s * 0.4 * asp, s * 0.8, s * 0.8 * asp, pin[3], 0.5)
		if pin[4] then
			local w = #pin[4] * s * 0.36 + s * 0.8
			box(p, x + s * 1.2, y - s * 0.68 * asp, w, s * 1.36 * asp, U.bg, 0.22)
			txt(p, x + s * 1.5, y - s * 0.46 * asp, w - s * 0.6, s * 0.92 * asp, pin[4], U.text, "Center")
		end
	end
end

local function header(p, title, right, tabs)
	box(p, 0, 0, 1, 0.085, U.bar)
	box(p, 0, 0, 0.006, 0.085, C.red)
	txt(p, 0.022, 0.02, 0.3, 0.046, title)
	for i, t in tabs or {} do
		txt(p, 0.3 + (i - 1) * 0.13, 0.026, 0.12, 0.034, t, if i == 1 then U.text else U.dim, "Center")
		if i == 1 then box(p, 0.32, 0.079, 0.08, 0.006, U.blue) end
	end
	if right then
		box(p, 0.8, 0.033, 0.01, 0.018, U.green, 0.5)
		txt(p, 0.75, 0.024, 0.235, 0.038, right, U.dim, "Right")
	end
end
local function button(p, x, y, w, h, text, color, dark)
	box(p, x, y, w, h, color, 0.16)
	return txt(p, x + w * 0.06, y + h * 0.26, w * 0.88, h * 0.48, text, if dark then U.bg else U.text, "Center")
end
local pages = {}
pages[1] = function(p) -- list of cases
	header(p, "Incidents", "09:41", { "Open 6", "Closed", "Mine" })
	for i, t in { { 0.02, "PRIO" }, { 0.12, "TIME" }, { 0.24, "TYPE" }, { 0.5, "PLACE" }, { 0.8, "STATUS" } } do txt(p, t[1], 0.106, 0.15, 0.03, t[2], U.dim) end
	for i, r in {
		{ "1", U.red, "09:38", "Fire alarm", "Birch Lane 4", "On site", U.red }, { "2", U.amber, "09:36", "Cat in tree", "Old Oak", "Waiting", U.amber },
		{ "2", U.amber, "09:31", "Water leak", "Mill Bridge", "On site", U.red }, { "3", U.blue, "09:22", "Door stuck", "Station Rd 9", "On the way", U.blue },
		{ "3", U.blue, "09:10", "Branch on road", "Main Road", "On the way", U.blue }, { "4", U.dim, "08:55", "Test case", "Town Hall", "Done", U.green },
		{ "4", U.dim, "08:40", "Lost duck", "City Park", "Done", U.green },
	} do
		local y = 0.147 + (i - 1) * 0.108
		box(p, 0.012, y, 0.976, 0.1, if i == 2 then hex("#22364A") elseif i % 2 == 0 then U.row2 else U.row, 0.08)
		if i == 2 then box(p, 0.012, y, 0.005, 0.1, U.blue) end
		button(p, 0.028, y + 0.021, 0.036, 0.058, r[1], r[2], true)
		txt(p, 0.12, y + 0.029, 0.1, 0.042, r[3], U.dim)
		txt(p, 0.24, y + 0.027, 0.25, 0.046, r[4])
		txt(p, 0.5, y + 0.029, 0.28, 0.042, r[5], U.dim)
		box(p, 0.8, y + 0.037, 0.014, 0.026, r[7], 0.5)
		txt(p, 0.823, y + 0.031, 0.16, 0.038, r[6], r[7])
	end
	box(p, 0, 0.925, 1, 0.075, U.bar)
	txt(p, 0.022, 0.945, 0.5, 0.034, "7 cases today    average answer 4 s", U.dim)
	button(p, 0.83, 0.934, 0.155, 0.056, "+ New", hex("#1F6FB8"))
end
pages[2] = function(p)
	edesk.drawMap(p, { { 0.44, 0.38, U.red, "Birch Lane", s = 0.02 }, { 0.09, 0.38, U.amber, "Old Oak", s = 0.02 }, { 0.68, 0.51, U.blue, "Mill Bridge", s = 0.02 }, { 0.56, 0.8, U.green, "Station", s = 0.02 },
		{ 0.24, 0.58, hex("#FFFFFF"), "Fire 2", s = 0.014 } }, { names = true, route = U.blue })
	header(p, "Map", "09:41", { "Streets", "Units", "Traffic" })
	for i, t in { "+", "-" } do button(p, 0.945, 0.11 + (i - 1) * 0.085, 0.042, 0.075, t, U.bar) end
	box(p, 0.015, 0.87, 0.31, 0.105, U.bg, 0.12)
	for i, t in { { U.red, "Case" }, { U.green, "Station" }, { hex("#FFFFFF"), "Unit" } } do
		local x = 0.028 + (i - 1) * 0.098
		box(p, x, 0.91, 0.013, 0.024, t[1], 0.5)
		txt(p, x + 0.019, 0.904, 0.075, 0.036, t[2], U.dim)
	end
end
pages[3] = function(p) -- the running call
	header(p, "Call", "00:12", { "Case", "History" })
	box(p, 0.012, 0.1, 0.976, 0.13, hex("#14382A"), 0.1)
	box(p, 0.028, 0.125, 0.046, 0.08, U.green, 0.5)
	box(p, 0.042, 0.142, 0.018, 0.045, U.bg, 0.4)
	txt(p, 0.09, 0.12, 0.4, 0.05, "Neighbour, Park Road")
	txt(p, 0.09, 0.175, 0.4, 0.036, "Line 2, connected", U.green)
	for i = 0, 25 do -- voice
		local h = 0.012 + 0.07 * math.abs(math.sin(i * 1.7) * math.sin(i * 0.41 + 0.7))
		box(p, 0.52 + i * 0.0135, 0.165 - h / 2, 0.006, h, U.green)
	end
	txt(p, 0.88, 0.14, 0.095, 0.05, "00:12", nil, "Right")
	for i, r in { { "Where", "Old Oak, Park Road" }, { "What", "Cat in tree" }, { "Who", "Cat, 1x, orange" } } do
		local y = 0.255 + (i - 1) * 0.115
		txt(p, 0.02, y + 0.03, 0.09, 0.038, r[1], U.dim)
		box(p, 0.12, y, 0.44, 0.098, U.row2, 0.12)
		box(p, 0.12, y + 0.094, 0.44, 0.004, if i == 2 then U.blue else U.line)
		txt(p, 0.137, y + 0.025, 0.4, 0.048, r[2])
	end
	box(p, 0.58, 0.255, 0.408, 0.328, U.row, 0.05)
	txt(p, 0.6, 0.272, 0.3, 0.038, "Questions", U.dim)
	for i, t in { "Is anybody hurt?", "Can you see the cat?", "How high is it?", "Is the road free?" } do
		local y = 0.322 + (i - 1) * 0.063
		box(p, 0.6, y, 0.024, 0.043, if i < 4 then U.green else U.line, 0.2)
		txt(p, 0.637, y, 0.33, 0.043, t, if i < 4 then U.text else U.dim)
	end
	box(p, 0.012, 0.61, 0.976, 0.215, U.row, 0.05)
	txt(p, 0.028, 0.626, 0.4, 0.036, "Next free units", U.dim)
	for i, t in { { "Ladder 1", "3 min" }, { "Fire 2", "5 min" }, { "Rescue 1", "6 min" }, { "Van 1", "9 min" } } do
		local x = 0.028 + (i - 1) * 0.24
		box(p, x, 0.675, 0.225, 0.13, if i == 1 then hex("#1D4468") else U.row2, 0.12)
		box(p, x + 0.014, 0.7, 0.012, 0.022, U.green, 0.5)
		txt(p, x + 0.034, 0.69, 0.17, 0.045, t[1])
		txt(p, x + 0.034, 0.747, 0.17, 0.036, t[2], U.dim)
	end
	button(p, 0.012, 0.85, 0.48, 0.125, "Send Ladder 1", C.red)
	button(p, 0.508, 0.85, 0.232, 0.125, "Save", U.line)
	button(p, 0.756, 0.85, 0.232, 0.125, "Transfer", U.line)
end
pages[4] = function(p) -- vehicles
	header(p, "Vehicles", "09:41", { "All 12", "Fire", "Rescue" })
	local st = { { "Ready", U.green }, { "On the way", U.blue }, { "On site", U.red }, { "Pause", U.amber } }
	for i, v in { { "Fire 1", 3 }, { "Fire 2", 2 }, { "Fire 3", 1 }, { "Ladder 1", 1 }, { "Rescue 1", 1 }, { "Rescue 2", 3 }, { "Rescue 3", 2 }, { "Boat 1", 1 }, { "Van 1", 1 }, { "Van 2", 4 }, { "Drone 1", 1 }, { "Chief", 1 } } do
		local x, y = 0.012 + ((i - 1) % 3) * 0.3285, 0.1 + ((i - 1) // 3) * 0.205
		local s = st[v[2]]
		box(p, x, y, 0.319, 0.19, U.row2, 0.06)
		box(p, x, y, 0.007, 0.19, s[2])
		txt(p, x + 0.024, y + 0.03, 0.2, 0.056, v[1])
		txt(p, x + 0.024, y + 0.11, 0.2, 0.042, s[1], s[2])
		button(p, x + 0.245, y + 0.045, 0.055, 0.1, tostring(v[2]), s[2], true)
	end
	box(p, 0, 0.925, 1, 0.075, U.bar)
	for i, s in st do
		local x = 0.022 + (i - 1) * 0.2
		box(p, x, 0.95, 0.014, 0.026, s[2], 0.5)
		txt(p, x + 0.022, 0.945, 0.16, 0.034, s[1], U.dim)
	end
end
pages[5] = function(p) -- day overview
	header(p, "Today", "all good", { "Day", "Week" })
	for i, r in { { "18", "calls", U.text }, { "4 s", "to answer", U.green }, { "3", "on duty", U.blue }, { "0", "problems", U.green } } do
		local x = 0.012 + (i - 1) * 0.2465
		box(p, x, 0.1, 0.237, 0.19, U.row2, 0.08)
		txt(p, x + 0.02, 0.122, 0.2, 0.09, r[1], r[3])
		txt(p, x + 0.02, 0.228, 0.2, 0.036, r[2], U.dim)
	end
	box(p, 0.012, 0.31, 0.62, 0.45, U.row, 0.04)
	txt(p, 0.03, 0.327, 0.4, 0.036, "Calls per hour", U.dim)
	for i = 0, 3 do box(p, 0.03, 0.4 + i * 0.09, 0.585, 0.003, U.line) end
	for i, h in { 0.05, 0.07, 0.04, 0.09, 0.14, 0.2, 0.27, 0.22, 0.17, 0.12, 0.15, 0.1 } do
		box(p, 0.036 + (i - 1) * 0.0485, 0.7 - h, 0.032, h, if i == 7 then C.red else U.blue, 0.1)
		if i % 2 == 1 then txt(p, 0.032 + (i - 1) * 0.0485, 0.713, 0.04, 0.03, tostring(i + 2), U.dim, "Center") end
	end
	box(p, 0.645, 0.31, 0.343, 0.45, U.row, 0.05)
	txt(p, 0.665, 0.327, 0.3, 0.036, "Systems", U.dim)
	for i, s in { "Radio", "Phone", "Network", "Power", "Cooling" } do
		local y = 0.385 + (i - 1) * 0.072
		txt(p, 0.665, y, 0.18, 0.045, s)
		txt(p, 0.83, y + 0.003, 0.09, 0.04, "OK", U.green, "Right")
		box(p, 0.945, y + 0.01, 0.014, 0.025, U.green, 0.5)
	end
	box(p, 0.012, 0.78, 0.976, 0.2, U.row, 0.08)
	txt(p, 0.03, 0.8, 0.3, 0.036, "Weather", U.dim)
	for i, w in { { "Now", "19°", U.amber }, { "12:00", "23°", U.amber }, { "15:00", "24°", U.dim }, { "18:00", "20°", U.blue } } do
		local x = 0.03 + (i - 1) * 0.24
		box(p, x, 0.868, 0.034, 0.06, w[3], 0.5)
		txt(p, x + 0.046, 0.855, 0.08, 0.05, w[2])
		txt(p, x + 0.046, 0.913, 0.08, 0.034, w[1], U.dim)
	end
end
edesk.pages = pages

local function touchPage(g)
	header(g, "Radio + Phone", "ready", { "Main", "Phone book" })
	for i, t in { { "Fire", "Ch 1", U.red }, { "Rescue", "Ch 2", U.green }, { "City", "Ch 3", U.blue }, { "Team", "Ch 4", U.violet } } do
		local y = 0.105 + (i - 1) * 0.165
		box(g, 0.015, y, 0.33, 0.15, if i == 2 then hex("#173A2C") else U.row2, 0.1)
		box(g, 0.015, y, 0.009, 0.15, t[3])
		txt(g, 0.04, y + 0.025, 0.17, 0.055, t[1])
		txt(g, 0.04, y + 0.088, 0.17, 0.04, t[2], U.dim)
		for k = 0, 5 do box(g, 0.225 + k * 0.017, y + 0.098 - k * 0.011, 0.011, 0.02 + k * 0.011, if k < 5 - i % 3 then t[3] else U.line) end
	end
	for i, t in { "1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#" } do
		button(g, 0.36 + ((i - 1) % 3) * 0.098, 0.105 + ((i - 1) // 3) * 0.165, 0.09, 0.15, t, U.bar)
	end
	for i, t in { "Gate", "Door 1", "Lights", "Help" } do button(g, 0.665, 0.105 + (i - 1) * 0.165, 0.2, 0.15, t, if i == 4 then hex("#8A5A12") else hex("#1E4C78")) end
	box(g, 0.905, 0.105, 0.05, 0.645, U.row2, 0.3) -- volume
	box(g, 0.905, 0.39, 0.05, 0.36, U.blue, 0.3)
	box(g, 0.892, 0.37, 0.076, 0.045, U.text, 0.3)
	button(g, 0.015, 0.785, 0.47, 0.19, "Answer", hex("#1C9A58"))
	button(g, 0.5, 0.785, 0.485, 0.19, "End call", C.red)
end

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
	local rod = { shape = "Cylinder", collide = false, shadow = false }
	-- standing cylinder
	local function pin(m, name, d, h, c, color, material) return part(m, name, { h, d, d }, c * kit.cf(0, 0, 0, 0, 0, 90), color, material, rod) end
	-- curved bar: n pieces between the angles a0 and a1
	local function arc(m, name, a0, a1, n, r, y, hgt, dep, color, material, extra)
		local s = (a1 - a0) / n
		for i = 1, n do part(m, name, { chord(r + (if extra and extra.shape then 0 else dep / 2), s) + 0.001, hgt, dep }, ring(a0 + s * (i - 0.5), r, y), color, material, extra or thin) end
	end
	-- round bar between two world CFrames
	local function link(m, name, p0, p1, d, color, material)
		local a, b = p0.Position, p1.Position
		local right = (b - a).Unit
		local help = if math.abs(right.Y) > 0.9 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
		local back = right:Cross(help).Unit
		return part(m, name, { (b - a).Magnitude / kit.S, d, d }, CFrame.fromMatrix((a + b) / 2, right, back:Cross(right), back), color, material or "SmoothPlastic", rod)
	end
	local function curve(m, name, pts, d, color, material)
		for i = 1, #pts - 1 do link(m, name, pts[i], pts[i + 1], d, color, material) end
	end

	-- 1 Frame: two lifting columns in three stages, long feet, curved beams, cable chain
	for _, a in { -34, 34 } do
		local f = ring(a, 1.42, 0)
		part("Frame", "Foot", { 0.11, 0.035, 0.74 }, f * kit.cf(0, 0.038, 0), C.edge, "Metal")
		for _, k in { -1, 1 } do
			part("Frame", "FootEnd", { 0.035, 0.11, 0.11 }, f * kit.cf(0, 0.038, k * 0.37, 0, 0, 90), C.edge, "Metal", { shape = "Cylinder" })
			pin("Frame", "Leveller", 0.05, 0.02, f * kit.cf(0, 0.01, k * 0.34), C.metal, "Metal")
		end
		local c = ring(a, 1.36, 0)
		local stage = (H - 0.09 - 0.06) / 3
		part("Frame", "BasePlate", { 0.24, 0.012, 0.19 }, c * kit.cf(0, 0.062, 0), C.metal, "Metal", thin)
		for i, w in { 0.17, 0.146, 0.122 } do -- each stage slides into the one below
			local y0, y1 = 0.06, 0.06 + stage * i
			if i > 1 then y0 = 0.06 + stage * (i - 1) - 0.02 end
			local col = ({ hex("#8E959D"), hex("#B4BAC1"), hex("#D9DDE1") })[i]
			part("Frame", "Column", { w - 0.03, y1 - y0, w * 0.68 }, c * kit.cf(0, (y0 + y1) / 2, 0), col, "Metal")
			for _, k in { -1, 1 } do part("Frame", "ColumnRound", { y1 - y0, w * 0.68, w * 0.68 }, c * kit.cf(k * (w / 2 - w * 0.34), (y0 + y1) / 2, 0, 0, 0, 90), col, "Metal", { shape = "Cylinder", collide = false, shadow = false }) end
			if i < 3 then part("Frame", "ColumnRing", { w + 0.012, 0.014, w * 0.68 + 0.012 }, c * kit.cf(0, y1 - 0.007, 0), if i == 1 then C.red else C.edge, nil, thin) end
		end
		part("Frame", "Motor", { 0.2, 0.06, 0.13 }, c * kit.cf(0, H - 0.1, 0), C.edge, "Metal", thin)
		part("Frame", "Bracket", { 0.09, 0.04, 0.72 }, ring(a, 1.5, H - 0.06), C.edge, "Metal")
		for _, k in { -0.3, 0.32 } do pin("Frame", "Bolt", 0.02, 0.01, ring(a, 1.5 + k, H - 0.084), C.metal, "Metal") end
	end
	arc("Frame", "Beam", -38, 38, 12, 1.5, H - 0.095, 0.055, 0.055, C.metal, "Metal", { shadow = false, collide = false })
	arc("Frame", "Beam", -42, 42, 12, 1.8, H - 0.095, 0.045, 0.045, C.metal, "Metal", thin)
	for i = 0, 11 do -- energy chain, moves with the desk
		local t = i / 11
		part("Frame", "ChainLink", { 0.05, 0.045, 0.035 }, ring(-24 + 5 * math.sin(t * math.pi), 1.47, 0.06 + (H - 0.18) * t) * kit.cf(0, 0, 0, 0, 0, math.cos(t * math.pi) * 40), C.black, nil, thin)
	end

	-- 2 RackBody: curved body with rounded ends, louvres at the back, rack units at the operator side
	arc("RackBody", "Body", -42, 42, 14, 1.67, 0.34, 0.5, 0.34, C.body, nil, { shadow = true })
	arc("RackBody", "Plinth", -41, 41, 14, 1.66, 0.045, 0.09, 0.26, C.black, nil, thin)
	arc("RackBody", "BodyTop", -42, 42, 14, 1.67, 0.597, 0.014, 0.355, C.panel, "Metal", thin)
	arc("RackBody", "FootGlow", -40, 40, 14, 1.85, 0.085, 0.01, 0.02, hex("#FFD9A0"), "Neon", thin)
	for _, s in { -1, 1 } do
		part("RackBody", "BodyEnd", { 0.5, 0.34, 0.34 }, ring(s * 42, 1.67, 0.34) * kit.cf(0, 0, 0, 0, 0, 90), C.body, nil, { shape = "Cylinder" })
		part("RackBody", "PlinthEnd", { 0.09, 0.26, 0.26 }, ring(s * 41, 1.66, 0.045) * kit.cf(0, 0, 0, 0, 0, 90), C.black, nil, rod)
		part("RackBody", "BodyTop", { 0.014, 0.355, 0.355 }, ring(s * 42, 1.67, 0.597) * kit.cf(0, 0, 0, 0, 0, 90), C.panel, "Metal", rod)
	end
	for i = 0, 9 do -- louvre fields at the back
		local a = -36 + i * 8
		if i == 4 or i == 5 then
			part("RackBody", "ServiceDoor", { 0.25, 0.42, 0.012 }, ring(a, 1.845, 0.345), C.panel, nil, thin)
			pin("RackBody", "Lock", 0.024, 0.01, ring(a, 1.852, 0.345) * kit.cf(if i == 4 then 0.09 else -0.09, 0, 0, 0, 90), C.metal, "Metal")
		else
			part("RackBody", "LouvreBack", { 0.225, 0.42, 0.01 }, ring(a, 1.842, 0.345), C.slat, nil, thin)
			for k = 0, 7 do part("RackBody", "Louvre", { 0.222, 0.04, 0.007 }, ring(a, 1.856, 0.17 + k * 0.05, 38), C.panel, "Metal", thin) end
		end
	end
	for i, a in { -14, 0, 14 } do
		part("RackBody", "RackBay", { 0.385, 0.46, 0.012 }, ring(a, 1.494, 0.345), C.black, nil, thin)
		for k = 1, 4 do
			local c = ring(a, 1.482, 0.175 + (k - 1) * 0.113)
			local unit = part("RackBody", "RackUnit", { 0.35, 0.104, 0.02 }, c, if k % 2 == 0 then hex("#2B3037") else hex("#3C434B"), "Metal", thin)
			local g = face(unit, "Back", 130, false)
			if (k + i) % 3 == 0 then -- drives
				for d = 0, 7 do box(g, 0.05 + d * 0.095, 0.14, 0.085, 0.72, C.black, 0.08); box(g, 0.06 + d * 0.095, 0.7, 0.065, 0.05, C.metal) end
			elseif (k + i) % 3 == 1 then -- network ports
				for r = 0, 1 do for d = 0, 9 do box(g, 0.05 + d * 0.075, 0.16 + r * 0.38, 0.06, 0.3, C.black, 0.1) end end
			else -- vents
				for d = 0, 19 do box(g, 0.05 + d * 0.037, 0.2, 0.017, 0.6, C.black, 0.4) end
			end
			for d = 1, 3 do part("RackBody", "Led", { 0.008, 0.012, 0.006 }, c * kit.cf(0.105 + d * 0.018, 0.018, 0.0115), if d == 3 and k == 2 then U.amber else U.green, "Neon", thin) end
			for _, s in { -1, 1 } do part("RackBody", "RackEar", { 0.008, 0.06, 0.022 }, c * kit.cf(s * 0.164, 0, 0.016), C.metal, "Metal", thin) end
		end
	end

	-- 3 Backbone: posts, two round rails, curved white panels with a soft top edge and the name
	for _, a in { -41, -14, 14, 41 } do
		part("Backbone", "Post", { 0.05, 0.74, 0.04 }, ring(a, 1.945, H + 0.26), C.metal, "Metal")
		part("Backbone", "PostFoot", { 0.1, 0.02, 0.07 }, ring(a, 1.93, H + 0.012), C.edge, "Metal", thin)
	end
	for _, y in { 0.3, 0.5 } do arc("Backbone", "Rail", -45, 45, 15, 1.93, H + y, 0.032, 0.032, C.edge, "Metal", rod) end
	arc("Backbone", "BackPanel", -46, 46, 20, 1.99, H + 0.4, 0.46, 0.022, C.top, nil, { shadow = false })
	arc("Backbone", "PanelTop", -46, 46, 20, 1.99, H + 0.632, 0.03, 0.03, C.top, nil, rod)
	arc("Backbone", "RedLine", -46, 46, 20, 1.99, H + 0.158, 0.026, 0.028, C.red, nil, thin)
	arc("Backbone", "CableTray", -38, 38, 12, 1.9, H + 0.17, 0.05, 0.07, C.edge, "Metal", thin)
	for _, s in { -1, 1 } do
		pin("Backbone", "PanelEnd", 0.034, 0.5, ring(s * 46, 1.99, H + 0.395), C.top)
		-- felt wings keep the neighbour's voice out
		part("Backbone", "Wing", { 0.03, 0.44, 0.34 }, ring(s * 46.5, 1.82, H + 0.4), hex("#5C6A78"), "Fabric", { shadow = false })
		part("Backbone", "WingEdge", { 0.44, 0.036, 0.036 }, ring(s * 46.5, 1.65, H + 0.4) * kit.cf(0, 0, 0, 0, 0, 90), hex("#5C6A78"), "Fabric", rod)
	end
	local sign = part("Backbone", "NamePlate", { 0.62, 0.2, 0.006 }, ring(0, 2.004, H + 0.4), C.top, nil, { transparency = 1, collide = false, shadow = false })
	kit.text(sign, { text = "eurofunk", face = "Front", color = C.red, size = 0.8, pps = 160, logo = true })
	curve("Backbone", "Cable", { ring(-30, 1.92, H + 0.16), ring(-28, 1.94, H - 0.02), ring(-26, 1.92, H - 0.2), ring(-25, 1.86, 0.62) }, 0.018, C.black)
	curve("Backbone", "Cable", { ring(29, 1.92, H + 0.16), ring(27, 1.94, H - 0.02), ring(26, 1.92, H - 0.2), ring(25, 1.86, 0.62) }, 0.018, C.black)

	-- 4 Top: one curved plate from 24 slices (box + two wedges), round edges, round corners, two consoles
	local n, span, T = 24, 100, 0.032
	local step = span / n
	local half = math.rad(step / 2)
	for i = 1, n do
		local a = -span / 2 + step * (i - 0.5)
		local zi, zo = R_IN * math.cos(half), R_OUT * math.cos(half) -- ring depth of this slice
		local wi, wo = R_IN * math.sin(half), R_OUT * math.sin(half)
		local d = zo - zi
		part("Top", "Plate", { wi * 2 + 0.002, T, d }, ring(a, (zi + zo) / 2, H - T / 2), C.top, nil, { shadow = false })
		for _, s in { -1, 1 } do
			-- wedge: local Y points sideways, local Z to the back, so the wide end is at the outer edge
			local mid = ring(a, (zi + zo) / 2, H - T / 2) * kit.cf(s * (wi + (wo - wi) / 2), 0, 0)
			local turn = CFrame.fromMatrix(Vector3.new(0, 0, 0), Vector3.new(0, s, 0), Vector3.new(s, 0, 0), Vector3.new(0, 0, -1))
			part("Top", "PlateSide", { T, wo - wi + 0.001, d }, mid * turn, C.top, nil, { class = "WedgePart", shadow = false, collide = false })
		end
		part("Top", "FrontEdge", { wi * 2 + 0.003, T + 0.004, T + 0.004 }, ring(a, zi, H - T / 2), C.edge, nil, rod)
		part("Top", "BackEdge", { wo * 2 + 0.003, T, T }, ring(a, zo, H - T / 2), C.top, nil, rod)
	end
	arc("Top", "UnderPlate", -48, 48, 12, 1.52, H - T - 0.0085, 0.018, 0.8, C.top, nil, { collide = false, shadow = false })
	arc("Top", "DeskGlow", -30, 30, 10, 1.2, H - T - 0.022, 0.008, 0.014, hex("#FFE2B8"), "Neon", thin)
	for _, s in { -1, 1 } do -- soft ends with round corners
		local cr = 0.07
		local function put(name, size, r, x, extra, rz) return part("Top", name, size, ring(s * span / 2, r, H - T / 2) * kit.cf(s * x, 0, 0, 0, 0, rz), C.top, nil, extra) end
		put("EndPlate", { cr, T, R_OUT - R_IN - 2 * cr }, (R_IN + R_OUT) / 2, cr / 2, { shadow = false })
		for _, r in { R_IN + cr, R_OUT - cr } do put("EndCorner", { T, cr * 2, cr * 2 }, r, 0, { shape = "Cylinder", shadow = false }, 90) end
		part("Top", "EndEdge", { R_OUT - R_IN - 2 * cr, T, T }, ring(s * span / 2, (R_IN + R_OUT) / 2, H - T / 2) * kit.cf(s * cr, 0, 0, 90), C.top, nil, rod)
	end
	for _, s in { -1, 1 } do -- fold-away consoles: sunk tray, open lid on a hinge
		local at = ring(s * 38, 1.44, H)
		part("Top", "ConsoleFrame", { 0.4, 0.008, 0.25 }, at * kit.cf(0, 0.004, 0), C.metal, "Metal", thin)
		part("Top", "Console", { 0.37, 0.012, 0.22 }, at * kit.cf(0, 0.006, 0), C.edge, nil, thin)
		part("Top", "Hinge", { 0.36, 0.022, 0.022 }, at * kit.cf(0, 0.016, -0.12), C.metal, "Metal", rod)
		part("Top", "ConsoleLid", { 0.38, 0.2, 0.012 }, at * kit.cf(0, 0.112, -0.158, 0, -20), C.silver, "Metal")
		part("Top", "LidInside", { 0.36, 0.18, 0.004 }, at * kit.cf(0, 0.112, -0.158, 0, -20) * kit.cf(0, 0, 0.007), C.edge, "Fabric", thin)
		part("Top", "LidGrip", { 0.1, 0.012, 0.018 }, at * kit.cf(0, 0.112, -0.158, 0, -20) * kit.cf(0, 0.1, 0.002), C.red, nil, thin)
		for k = 1, 3 do
			local isPort = k ~= 2
			local name = if not isPort then "Socket" elseif s == 1 then (if k == 1 then "PortRadio" else "PortPhone") else "Socket"
			local col = if name == "PortRadio" then U.blue elseif name == "PortPhone" then U.amber else hex("#2C3238")
			part("Top", name, { 0.075, 0.03, 0.075 }, at * kit.cf(-0.11 + (k - 1) * 0.11, 0.027, 0.03), col, nil, thin)
			part("Top", "SocketHole", { 0.045, 0.004, 0.04 }, at * kit.cf(-0.11 + (k - 1) * 0.11, 0.043, 0.03), C.black, nil, thin)
			part("Top", "SocketLed", { 0.03, 0.006, 0.008 }, at * kit.cf(-0.11 + (k - 1) * 0.11, 0.015, 0.085), if isPort then col else U.green, "Neon", thin)
		end
	end
	do -- gooseneck microphone, left of the touchscreen
		local b = ring(-20, 1.45, H)
		pin("Top", "MicBase", 0.1, 0.022, b * kit.cf(0, 0.011, 0), C.edge)
		pin("Top", "MicButton", 0.034, 0.012, b * kit.cf(0, 0.026, 0.02), C.red)
		local pts = {}
		for i = 0, 9 do
			local t = i / 9
			table.insert(pts, b * kit.cf(0.05 * t, 0.02 + 0.3 * math.sin(t * 1.75), -0.02 + 0.2 * t * t))
		end
		curve("Top", "MicNeck", pts, 0.011, C.edge, "Metal")
		local tip = pts[10]
		link("Top", "MicHead", tip, tip * kit.cf(0.008, -0.015, 0.055), 0.03, C.black)
		link("Top", "MicRing", tip * kit.cf(0.0015, -0.003, 0.01), tip * kit.cf(0.0024, -0.0048, 0.016), 0.032, C.green, "Neon")
	end
	do -- handset in its cradle, right of the touchscreen
		local b = ring(22, 1.44, H)
		part("Top", "Cradle", { 0.1, 0.035, 0.23 }, b * kit.cf(0, 0.018, 0), C.edge, nil, thin)
		part("Top", "Handset", { 0.044, 0.026, 0.15 }, b * kit.cf(0, 0.068, 0), hex("#2A2F35"), nil, thin)
		for _, k in { -1, 1 } do
			pin("Top", "HandsetEnd", 0.062, 0.034, b * kit.cf(0, 0.056, k * 0.085), hex("#2A2F35"))
		end
		part("Top", "CradleLed", { 0.03, 0.004, 0.008 }, b * kit.cf(0, 0.037, 0.104), U.green, "Neon", thin)
		local pts = {}
		for i = 0, 26 do table.insert(pts, b * kit.cf(0.058 + 0.035 * math.sin(i * 0.12) + 0.007 * math.cos(i * 1.4), 0.011 + 0.007 * math.sin(i * 1.4), 0.09 - i * 0.0082)) end
		curve("Top", "HandsetCord", pts, 0.005, C.black)
	end
	do -- height buttons under the front edge
		local b = ring(27, 1.075, H - T - 0.014)
		part("Top", "HeightBox", { 0.13, 0.024, 0.05 }, b, C.edge, nil, thin)
		local g = screen(part("Top", "HeightPanel", { 0.12, 0.02, 0.003 }, b * kit.cf(0, 0, 0.026), C.black, nil, thin), "Back", 500, C.black)
		txt(g, 0.06, 0.1, 0.4, 0.8, string.format("%d cm", math.floor(H * 100 + 0.5)), U.green)
		box(g, 0.56, 0.2, 0.16, 0.6, C.panel, 0.2)
		box(g, 0.78, 0.2, 0.16, 0.6, C.panel, 0.2)
	end
	for _, a in { -28, 28 } do -- cable outlets
		pin("Top", "Outlet", 0.075, 0.006, ring(a, 1.86, H + 0.002), C.edge)
	end

	-- 5 Touchscreen: tilted, slim, on a low foot; keyboard and mouse in front
	local tc = ring(0, 1.45, H + 0.165, -48)
	part("Touchscreen", "Housing", { 0.44, 0.012, 0.22 }, ring(0, 1.5, H + 0.007), C.edge, "Metal", thin)
	for _, s in { -1, 1 } do link("Touchscreen", "Stand", ring(0, 1.56, H + 0.015) * kit.cf(s * 0.15, 0, 0), tc * kit.cf(s * 0.15, 0.03, -0.012), 0.024, C.metal, "Metal") end
	part("Touchscreen", "Shell", { 0.5, 0.26, 0.022 }, tc * kit.cf(0, 0, -0.012), C.edge, nil, { shadow = false })
	part("Touchscreen", "Bezel", { 0.6, 0.35, 0.012 }, tc, C.black)
	for _, s in { -1, 1 } do
		part("Touchscreen", "BezelEdge", { 0.35, 0.014, 0.014 }, tc * kit.cf(s * 0.3, 0, 0, 0, 0, 90), C.metal, "Metal", rod)
		part("Touchscreen", "BezelEdge", { 0.6, 0.014, 0.014 }, tc * kit.cf(0, s * 0.175, 0), C.metal, "Metal", rod)
	end
	local ts = part("Touchscreen", "Screen", { 0.576, 0.326, 0.004 }, tc * kit.cf(0, 0, 0.007), U.bg, nil, thin)
	if lit then touchPage(screen(ts, "Back", 420)) end
	local kc = ring(0, 1.185, H + 0.011) * kit.cf(0, 0, 0, 0, 3)
	local kb = part("Touchscreen", "Keyboard", { 0.44, 0.014, 0.135 }, kc, C.edge, nil, { shadow = false })
	part("Touchscreen", "KeyboardEdge", { 0.44, 0.014, 0.014 }, kc * kit.cf(0, 0, 0.0675), C.edge, nil, rod)
	local kg = face(kb, "Top", 260, C.edge)
	for r = 0, 4 do
		local x = 0.012
		for k = 0, 15 do
			if r == 4 and k > 4 and k < 10 then continue end
			box(kg, x + k * 0.0611, 0.05 + r * 0.185, 0.053, 0.155, if r == 0 and k == 0 then C.red elseif k == 12 and r > 0 then hex("#3A6EA5") else hex("#3D434B"), 0.18)
		end
		if r == 4 then box(kg, x + 5 * 0.0611, 0.79, 0.298, 0.155, hex("#3D434B"), 0.12) end
	end
	local mc = ring(15, 1.19, H)
	part("Touchscreen", "MousePad", { 0.2, 0.004, 0.2 }, mc * kit.cf(0, 0.002, 0), hex("#2B3037"), "Fabric", thin)
	part("Touchscreen", "Mouse", { 0.052, 0.024, 0.06 }, mc * kit.cf(0, 0.016, 0), C.edge, nil, thin)
	for _, k in { -1, 1 } do pin("Touchscreen", "Mouse", 0.052, 0.024, mc * kit.cf(0, 0.016, k * 0.028), C.edge) end
	part("Touchscreen", "MouseWheel", { 0.008, 0.018, 0.018 }, mc * kit.cf(0, 0.022, -0.03), C.red, nil, rod)

	-- 6 Monitors: five thin 27 inch screens on jointed arms
	for i = 1, 5 do
		local a = -37 + (i - 1) * 18.5
		local c = ring(a, 1.862, H + 0.425, -3)
		part("Monitors", "Clamp", { 0.07, 0.06, 0.05 }, ring(a, 1.93, H + 0.4), C.edge, "Metal", thin)
		link("Monitors", "Arm", ring(a, 1.925, H + 0.4) * kit.cf(0.025, 0, 0), ring(a, 1.89, H + 0.42) * kit.cf(-0.02, 0, 0), 0.03, C.metal, "Metal")
		part("Monitors", "Vesa", { 0.12, 0.12, 0.01 }, c * kit.cf(0, 0, -0.026), C.edge, "Metal", thin)
		part("Monitors", "Back", { 0.4, 0.22, 0.02 }, c * kit.cf(0, -0.02, -0.014), hex("#24282D"), nil, thin)
		part("Monitors", "Bezel", { 0.602, 0.35, 0.01 }, c, C.black, nil, { shadow = false })
		part("Monitors", "Chin", { 0.602, 0.008, 0.013 }, c * kit.cf(0, -0.177, 0.001), C.metal, "Metal", thin)
		part("Monitors", "PowerLed", { 0.012, 0.003, 0.003 }, c * kit.cf(0.27, -0.177, 0.008), if lit then U.green else U.amber, "Neon", thin)
		local s = part("Monitors", "Screen", { 0.592, 0.336, 0.003 }, c * kit.cf(0, 0.003, 0.0055), U.bg, nil, thin)
		if lit then
			pages[i](screen(s, "Back", 420))
			if i % 2 == 1 then
				local l = kit.light(s, { class = "SurfaceLight", range = 4, brightness = 0.5, color = hex("#8FBCE8") })
				l.Face, l.Angle = Enum.NormalId.Back, 110
			end
		end
	end

	-- 7 LightBar: slim curved bar with rounded edges, light below, speakers, status glow at the ends and on top
	local y = H + 0.95
	local on = if opts.status == "red" then C.warn else C.green
	for _, a in { -14, 14 } do
		link("LightBar", "Post", ring(a, 1.945, H + 0.6), ring(a, 1.945, y - 0.05), 0.034, C.metal, "Metal")
		link("LightBar", "Post", ring(a, 1.945, y - 0.05), ring(a, 1.91, y + 0.005), 0.034, C.metal, "Metal")
		link("LightBar", "Holder", ring(a, 1.915, y + 0.004), ring(a, 1.8, y + 0.012), 0.034, C.metal, "Metal")
		part("LightBar", "Collar", { 0.02, 0.05, 0.05 }, ring(a, 1.945, H + 0.65) * kit.cf(0, 0, 0, 0, 0, 90), C.red, nil, rod)
	end
	arc("LightBar", "Bar", -26, 26, 14, 1.76, y, 0.042, 0.11, C.top, nil, { shadow = false, collide = false })
	arc("LightBar", "BarFront", -26, 26, 14, 1.705, y, 0.042, 0.042, C.top, nil, rod)
	arc("LightBar", "BarBack", -26, 26, 14, 1.815, y, 0.042, 0.042, C.top, nil, rod)
	arc("LightBar", "Lamp", -25, 25, 12, 1.775, y - 0.023, 0.006, 0.055, hex("#FFF1DA"), "Neon", thin)
	arc("LightBar", "TopGlow", -26, 26, 14, 1.76, y + 0.023, 0.006, 0.014, on, "Neon", thin)
	local l = kit.light(part("LightBar", "LampHeart", { 0.9, 0.01, 0.05 }, ring(0, 1.74, y - 0.02), hex("#FFF1DA"), "Neon", thin), { class = "SurfaceLight", range = 7, brightness = 0.9, color = hex("#FFEBCF") })
	l.Face, l.Angle = Enum.NormalId.Bottom, 120
	for _, a in { -16, 16 } do
		local s = ring(a, 1.7, y - 0.052, 12)
		part("LightBar", "Speaker", { 0.24, 0.058, 0.05 }, s, C.edge, nil, thin)
		for _, k in { -1, 1 } do pin("LightBar", "SpeakerEnd", 0.05, 0.058, s * kit.cf(k * 0.12, 0, 0), C.edge) end
		local g = face(part("LightBar", "SpeakerGrille", { 0.22, 0.044, 0.003 }, s * kit.cf(0, 0, 0.026), hex("#7C848D"), "Metal", thin), "Back", 260, false)
		for r = 0, 5 do for d = 0, 27 do box(g, 0.012 + d * 0.0352, 0.06 + r * 0.155, 0.02, 0.1, C.black, 0.5) end end
	end
	for _, s in { -1, 1 } do
		part("LightBar", "StatusLight", { 0.1, 0.046, 0.115 }, ring(s * 27.7, 1.76, y), on, "Neon", thin)
		part("LightBar", "EndCap", { 0.016, 0.05, 0.155 }, ring(s * 29.5, 1.76, y), C.edge, nil, thin)
		part("LightBar", "Ring", { 0.008, 0.05, 0.155 }, ring(s * 26, 1.76, y), C.edge, nil, thin)
	end
	return root
end

return edesk
