--!strict
--[[
The pictures of the video wall as plain data: a list of upright shapes on a canvas of 480 x 360 units, y goes down.
No shape is ever turned, because Roblox does not clip turned frames and each panel shows only its piece.
Slopes are stacks of thin boxes (ridge, poly), ellipses are rows of discs (oval).
]]
export type Anim = {
	how: "swing" | "loop" | "blink" | "beat", -- swing: sine; loop: runs dx,dy and starts again; beat: height goes up and down
	dx: number?,
	dy: number?,
	speed: number?, -- rounds per second
	phase: number?,
}
export type Shape = {
	x: number, -- top left corner
	y: number,
	w: number,
	h: number,
	c: string, -- hex colour
	to: string?, -- second colour: gradient
	turn: number?, -- direction of the gradient, 90 = downwards (default)
	r: number?, -- corner radius in units
	t: number?, -- transparency
	line: number?, -- only an outline, this thick
	text: string?,
	size: number?, -- height of the letters' line
	align: string?, -- "Left", "Center" (default), "Right"
	bold: boolean?,
	anim: Anim?,
}
type List = { Shape }
type Rand = () -> number

local Pictures = {}
Pictures.WIDTH, Pictures.HEIGHT = 480, 360

local function add(list: List, shape: Shape): Shape
	table.insert(list, shape)
	return shape
end
local function box(
	list: List,
	x: number,
	y: number,
	w: number,
	h: number,
	c: string,
	r: number?,
	anim: Anim?
): Shape
	return add(list, { x = x, y = y, w = w, h = h, c = c, r = r, anim = anim })
end
local function fade(
	list: List,
	x: number,
	y: number,
	w: number,
	h: number,
	c: string,
	to: string,
	turn: number?
): Shape
	return add(list, { x = x, y = y, w = w, h = h, c = c, to = to, turn = turn })
end
local function disc(list: List, x: number, y: number, radius: number, c: string, anim: Anim?): Shape
	return box(list, x - radius, y - radius, radius * 2, radius * 2, c, radius, anim)
end
local function ring(
	list: List,
	x: number,
	y: number,
	radius: number,
	line: number,
	c: string,
	t: number?
): Shape
	return add(list, {
		x = x - radius,
		y = y - radius,
		w = radius * 2,
		h = radius * 2,
		c = c,
		r = radius,
		line = line,
		t = t,
	})
end
local function word(
	list: List,
	x: number,
	y: number,
	w: number,
	size: number,
	text: string,
	c: string,
	align: string?,
	bold: boolean?
): Shape
	return add(
		list,
		{ x = x, y = y, w = w, h = size, c = c, text = text, size = size, align = align, bold = bold }
	)
end
-- The largest discs that fit into an ellipse, side by side on its long axis: together they are the ellipse.
local function oval(list: List, cx: number, cy: number, rx: number, ry: number, c: string, anim: Anim?)
	local flat = rx >= ry
	local long, short = math.max(rx, ry), math.max(math.min(rx, ry), 0.1)
	local reach = long - short * short / long
	local function at(d: number)
		local r = if reach < 0.01 then short else short * math.sqrt(1 - d * d / (long * long - short * short))
		if flat then
			disc(list, cx + d, cy, r, c, anim)
			disc(list, cx - d, cy, r, c, anim)
		else
			disc(list, cx, cy + d, r, c, anim)
			disc(list, cx, cy - d, r, c, anim)
		end
		return r
	end
	disc(list, cx, cy, short, c, anim)
	local d = 0
	while d < reach do
		local r = short * math.sqrt(1 - d * d / (long * long - short * short))
		d = math.min(d + math.sqrt(math.max(r, 1) * 1.6), reach)
		at(d)
	end
end
-- Everything between a line of points and a base, in upright strips.
local function ridge(list: List, points: { { number } }, base: number, c: string, step: number?)
	local s = step or 1.5
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local x = a[1]
		while x < b[1] do
			local w = math.min(s, b[1] - x)
			local y = a[2] + (b[2] - a[2]) * ((x + w / 2 - a[1]) / (b[1] - a[1]))
			local last = list[#list]
			if
				last
				and last.c == c
				and math.abs(last.y - y) < 0.4
				and math.abs(last.x + last.w - x) < 0.01
			then
				last.w += w
			else
				box(list, x, y, w, base - y, c)
			end
			x += w
		end
	end
end
-- A polygon in flat strips.
local function poly(list: List, points: { { number } }, c: string, step: number?, anim: Anim?)
	local s: number = step or 1.5
	local top: number, bottom: number = points[1][2], points[1][2]
	for _, p in points do
		if p[2] < top then
			top = p[2]
		end
		if p[2] > bottom then
			bottom = p[2]
		end
	end
	local y: number = top
	while y < bottom do
		local h = math.min(s :: number, bottom - y)
		local middle = y + h / 2
		local cuts = {}
		for i, a in points do
			local b = points[i % #points + 1]
			if (a[2] <= middle) ~= (b[2] <= middle) then
				table.insert(cuts, a[1] + (b[1] - a[1]) * ((middle - a[2]) / (b[2] - a[2])))
			end
		end
		table.sort(cuts)
		for i = 1, #cuts - 1, 2 do
			if cuts[i + 1] - cuts[i] > 0.3 then
				box(list, cuts[i], y, cuts[i + 1] - cuts[i], h, c, nil, anim)
			end
		end
		y += h
	end
end
local function pine(list: List, x: number, foot: number, size: number, c: string)
	box(list, x - size * 0.05, foot - size * 0.15, size * 0.1, size * 0.15, "#3A2A22")
	poly(
		list,
		{ { x, foot - size }, { x + size * 0.2, foot - size * 0.55 }, { x - size * 0.2, foot - size * 0.55 } },
		c
	)
	poly(list, {
		{ x, foot - size * 0.75 },
		{ x + size * 0.29, foot - size * 0.1 },
		{ x - size * 0.29, foot - size * 0.1 },
	}, c)
end
local function cloud(list: List, x: number, y: number, size: number, c: string, anim: Anim?)
	box(list, x, y, size, size * 0.24, c, size * 0.12, anim)
	box(list, x + size * 0.18, y - size * 0.14, size * 0.34, size * 0.34, c, size * 0.17, anim)
	box(list, x + size * 0.44, y - size * 0.08, size * 0.28, size * 0.28, c, size * 0.14, anim)
end
local function sparkle(list: List, x: number, y: number, size: number, c: string, phase: number)
	local anim: Anim = { how = "blink", speed = 0.9, phase = phase }
	box(list, x - size, y - size * 0.14, size * 2, size * 0.28, c, size * 0.14, anim)
	box(list, x - size * 0.14, y - size, size * 0.28, size * 2, c, size * 0.14, anim)
	disc(list, x, y, size * 0.36, c, anim)
end

-- 1. The town of Musterstadt from above ---------------------------------------------------------
local function map(random: Rand): List
	local list: List = {}
	local night = random() < 0.4
	local land, block, park, water, road, edge, ink, card =
		"#EBE6D8", "#D5CBB8", "#B4DB9C", "#86C3EC", "#FFFFFF", "#C4BBA9", "#3A3F47", "#1A1D21"
	if night then
		land, block, park, water, road, edge, ink =
			"#28313D", "#3B4757", "#2D5A48", "#2E6FA3", "#74849A", "#1E2530", "#EEF2F7"
	end
	box(list, 0, 0, 480, 360, land)
	box(list, -10, 128, 118, 60, park, 14)
	box(list, 308, 222, 82, 66, park, 14)
	for _, p in
		{ { 20, 144 }, { 42, 166 }, { 78, 148 }, { 94, 170 }, { 324, 240 }, { 352, 262 }, { 374, 240 } }
	do
		disc(list, p[1], p[2], 8, if night then "#24493B" else "#8FC274")
		disc(list, p[1] - 2, p[2] - 2, 4, if night then "#39705B" else "#A5D48B")
	end
	poly(list, {
		{ 0, 232 },
		{ 60, 246 },
		{ 118, 292 },
		{ 140, 360 },
		{ 86, 360 },
		{ 74, 316 },
		{ 38, 282 },
		{ 0, 272 },
	}, water)
	for _, b in
		{
			{ 10, 66, 34, 24 },
			{ 52, 62, 26, 28 },
			{ 88, 70, 34, 20 },
			{ 162, 18, 40, 30 },
			{ 212, 12, 52, 24 },
			{ 214, 46, 46, 42 },
			{ 162, 60, 40, 28 },
			{ 304, 14, 28, 72 },
			{ 342, 18, 42, 22 },
			{ 344, 52, 40, 34 },
			{ 420, 14, 48, 28 },
			{ 420, 52, 22, 34 },
			{ 450, 52, 22, 34 },
			{ 304, 128, 40, 24 },
			{ 304, 160, 34, 28 },
			{ 352, 130, 34, 56 },
			{ 420, 128, 46, 20 },
			{ 420, 156, 20, 32 },
			{ 448, 156, 24, 32 },
			{ 160, 226, 46, 24 },
			{ 214, 222, 50, 36 },
			{ 160, 262, 34, 28 },
			{ 204, 268, 60, 20 },
			{ 164, 322, 30, 28 },
			{ 204, 320, 58, 30 },
			{ 304, 322, 36, 30 },
			{ 350, 320, 34, 32 },
			{ 420, 224, 48, 60 },
			{ 424, 322, 46, 28 },
			{ 16, 318, 40, 30 },
		}
	do
		box(list, b[1], b[2] + 3, b[3], b[4], edge, 3)
		box(list, b[1], b[2], b[3], b[4], block, 3)
	end
	-- market square with church, seen from above
	box(list, 160, 126, 102, 62, if night then "#4A4438" else "#F3DDB0", 6)
	box(list, 170, 138, 30, 16, if night then "#8E5648" else "#D98B6F", 2)
	box(list, 200, 134, 24, 24, if night then "#A3604F" else "#C46F55", 2)
	disc(list, 212, 146, 7, "#FFD36B")
	disc(list, 238, 168, 9, water)
	disc(list, 238, 168, 4, road)
	local across = { { 0, 100, 480 }, { 0, 198, 480 }, { 150, 298, 330 } }
	local down = { { 142, 0, 360 }, { 278, 0, 360 }, { 398, 0, 360 } }
	for _, r in across do
		box(list, r[1], r[2], r[3], 18, edge)
	end
	for _, r in down do
		box(list, r[1], r[2], 18, r[3], edge)
	end
	for _, r in across do
		box(list, r[1], r[2] + 2, r[3], 14, road)
	end
	for _, r in down do
		box(list, r[1] + 2, r[2], 14, r[3], road)
	end
	disc(list, 287, 207, 21, edge)
	disc(list, 287, 207, 19, road)
	disc(list, 287, 207, 9, park)
	for i = 0, 5 do -- bridge
		box(list, 24 + i * 12, 200, 2, 14, edge)
	end
	-- the way from the fire station to the cat
	local go = "#E4003B"
	for i = 0, 8 do
		box(list, 296 + i * 12, 105, 7, 5, go, 2, { how = "blink", speed = 1.2, phase = i / 9 })
	end
	for i = 0, 8 do
		box(list, 285, 118 + i * 9, 5, 5, go, 2, { how = "blink", speed = 1.2, phase = i / 9 })
	end
	for i = 0, 5 do
		box(list, 405, 120 + i * 12, 5, 7, go, 2, { how = "blink", speed = 1.2, phase = i / 6 })
	end
	local function name(x: number, y: number, w: number, text: string)
		word(list, x, y, w, 15, text, ink, "Center", true)
	end
	name(30, 99, 90, "Lindengasse")
	name(170, 298, 100, "Am Funkturm")
	name(306, 199, 86, "Seeblick")
	name(160, 171, 70, "Marktplatz")
	name(10, 336, 60, "Au")
	-- station and target
	box(list, 214, 40, 48, 40, "#A8002C", 4)
	box(list, 214, 36, 48, 40, go, 4)
	word(list, 214, 38, 48, 17, "FIRE", "#FFFFFF", "Center", true)
	for i = 0, 2 do
		box(list, 219 + i * 14, 58, 11, 16, "#FFFFFF", 2)
	end
	disc(list, 432, 172, 18, "#FFFFFF")
	disc(list, 432, 172, 15, go)
	word(list, 417, 160, 30, 24, "!", "#FFFFFF", "Center", true)
	-- vehicles
	local function car(
		x: number,
		y: number,
		flat: boolean,
		c: string,
		distance: number,
		speed: number,
		phase: number
	)
		local anim: Anim = {
			how = "swing",
			dx = if flat then distance else 0,
			dy = if flat then 0 else distance,
			speed = speed,
			phase = phase,
		}
		local w, h = if flat then 24 else 12, if flat then 12 else 24
		box(list, x - w / 2, y - h / 2, w, h, "#FFFFFF", 4, anim)
		box(list, x - w / 2 + 1.5, y - h / 2 + 1.5, w - 3, h - 3, c, 3, anim)
		if flat then
			box(list, x + 2, y - 3, 5, 6, "#CFE9FF", 1, anim)
		else
			box(list, x - 3, y + 2, 6, 5, "#CFE9FF", 1, anim)
		end
	end
	car(330, 109, true, go, 28, 0.12, 0)
	car(287, 160, false, go, 22, 0.1, 0.3)
	car(204, 207, true, "#2F6FDE", 40, 0.08, 0.6)
	car(151, 262, false, "#F0A51E", 30, 0.09, 0.1)
	car(356, 307, true, "#2F9E62", 34, 0.11, 0.5)
	car(407, 60, false, "#F0A51E", 30, 0.1, 0.8)
	box(list, 8, 8, 124, 46, card, 8)
	word(list, 18, 12, 110, 20, "MUSTERSTADT", "#FFFFFF", "Left", true)
	word(list, 18, 31, 90, 16, "6 vehicles", "#B6BEC8", "Left")
	disc(list, 116, 40, 5, "#3DD68C", { how = "blink", speed = 1 })
	return list
end

-- 2. Mountains above a lake ---------------------------------------------------------------------
local function mountains(random: Rand): List
	local list: List = {}
	local looks = {
		{ "#2A2B63", "#8C4B8E", "#F2795C", "#FFD98A", "#8B5A93", "#5C4079", "#FFE9D2", "#FFF1C9", "#24304A" },
		{ "#3C6FB5", "#7FB3E0", "#F7B7B0", "#FFE7C2", "#8F9CC9", "#5D6FA3", "#FFFFFF", "#FFF6D8", "#22424A" },
		{ "#0B1433", "#1B2C63", "#3D4E93", "#8C7FB8", "#39477F", "#26315F", "#C9D6FF", "#F3F6FF", "#0E1A2E" },
	}
	local k = looks[math.clamp(math.floor(random() * 3) + 1, 1, 3)]
	fade(list, 0, 0, 480, 80, k[1], k[2])
	fade(list, 0, 80, 480, 80, k[2], k[3])
	fade(list, 0, 160, 480, 80, k[3], k[4])
	for i, s in
		{ { 30, 30 }, { 62, 14 }, { 96, 42 }, { 20, 66 }, { 130, 22 }, { 76, 70 }, { 158, 8 }, { 48, 50 } }
	do
		box(list, s[1], s[2], 3, 3, "#FFFFFF", 1.5, { how = "blink", speed = 0.4, phase = i * 0.17 })
	end
	-- plane with its trail
	for i = 0, 11 do
		box(list, 254 + i * 9, 58 - i * 2.4, 9, 2.4, "#FFE3D3", 1).t = 0.75 - i * 0.05
	end
	box(list, 362, 28, 16, 4, "#FFFFFF", 2)
	box(list, 366, 23, 4, 14, "#FFFFFF", 2)
	for i, size in { 56, 46, 37 } do
		disc(list, 352, 150, size, k[8]).t = 0.88 - i * 0.05
	end
	disc(list, 352, 150, 28, k[8])
	cloud(list, 404, 74, 62, k[4], { how = "swing", dx = 9, speed = 0.05 })
	cloud(list, 176, 62, 54, k[3], { how = "swing", dx = 12, speed = 0.04, phase = 0.4 })
	cloud(list, 14, 116, 70, k[3], { how = "swing", dx = 8, speed = 0.05, phase = 0.7 })
	-- a balloon that looks for the best view
	local drift: Anim = { how = "swing", dx = 5, dy = 4, speed = 0.08 }
	disc(list, 278, 92, 21, "#E4003B", drift)
	oval(list, 278, 92, 9, 21, "#FFFFFF", drift)
	poly(list, { { 262, 106 }, { 294, 106 }, { 284, 120 }, { 272, 120 } }, "#A8002C", 1.5, drift)
	box(list, 273, 125, 10, 8, "#7A4B2B", 2, drift)
	ridge(list, {
		{ 0, 176 },
		{ 46, 128 },
		{ 74, 150 },
		{ 112, 96 },
		{ 150, 146 },
		{ 188, 120 },
		{ 236, 180 },
		{ 286, 150 },
		{ 330, 196 },
		{ 392, 128 },
		{ 436, 172 },
		{ 480, 142 },
	}, 252, k[5])
	poly(list, { { 112, 96 }, { 133, 124 }, { 122, 118 }, { 115, 130 }, { 104, 117 }, { 92, 126 } }, k[7])
	poly(list, { { 392, 128 }, { 410, 146 }, { 398, 143 }, { 390, 153 }, { 382, 142 }, { 373, 149 } }, k[7])
	poly(list, { { 46, 128 }, { 57, 137 }, { 48, 141 }, { 41, 137 }, { 33, 142 } }, k[7])
	ridge(list, {
		{ 0, 214 },
		{ 60, 188 },
		{ 108, 216 },
		{ 168, 164 },
		{ 214, 208 },
		{ 262, 190 },
		{ 318, 226 },
		{ 372, 206 },
		{ 424, 182 },
		{ 480, 220 },
	}, 252, k[6])
	poly(list, { { 168, 164 }, { 186, 182 }, { 174, 178 }, { 167, 190 }, { 158, 179 }, { 149, 182 } }, k[7])
	-- shore, village
	ridge(list, { { 0, 232 }, { 90, 240 }, { 200, 236 }, { 330, 246 }, { 480, 228 } }, 266, k[9])
	local lamp: Anim = { how = "blink", speed = 0.35, phase = 0.2 }
	box(list, 224, 206, 13, 36, "#F1E4D0")
	poly(list, { { 230.5, 178 }, { 235, 192 }, { 239, 206 }, { 222, 206 }, { 226, 192 } }, "#A83F3F")
	box(list, 228, 212, 5, 7, k[9], 2.5)
	for i, x in { 178, 200, 244, 268, 292 } do
		box(list, x, 226, 18, 16, if i % 2 == 0 then "#E9D3B4" else "#CFAE8C")
		poly(list, { { x - 3, 226 }, { x + 9, 215 }, { x + 21, 226 } }, "#7A3B33")
		box(list, x + 4, 231, 4, 5, "#FFD96B", 1, lamp)
		box(list, x + 11, 231, 4, 5, "#FFD96B", 1)
	end
	-- lake with the light of the sun
	fade(list, 0, 258, 480, 102, k[3], k[1])
	for i = 0, 9 do
		local w = 74 - i * 5 + (i % 3) * 9
		box(
			list,
			352 - w / 2,
			264 + i * 8.6,
			w,
			3.4,
			k[8],
			1.7,
			{ how = "swing", dx = 6, speed = 0.3, phase = i * 0.23 }
		).t = 0.15
			+ i * 0.05
	end
	for i, s in
		{
			{ 150, 276, 60 },
			{ 210, 292, 44 },
			{ 120, 304, 40 },
			{ 236, 322, 56 },
			{ 154, 334, 34 },
			{ 268, 344, 30 },
		}
	do
		box(list, s[1], s[2], s[3], 2.5, k[4], 1.2, { how = "swing", dx = 8, speed = 0.2, phase = i * 0.3 }).t =
			0.55
	end
	-- small boat
	poly(list, { { 214, 304 }, { 250, 304 }, { 243, 313 }, { 221, 313 } }, "#7A2E2A")
	box(list, 231, 276, 2, 28, "#F1E4D0")
	poly(list, { { 234, 278 }, { 249, 300 }, { 234, 300 } }, "#FFFFFF")
	-- trees in front
	for _, t in { { 14, 352, 104 }, { 50, 360, 92 }, { 84, 364, 70 }, { 112, 366, 52 } } do
		pine(list, t[1], t[2], t[3], k[9])
	end
	pine(list, 462, 364, 74, k[9])
	pine(list, 436, 366, 50, k[9])
	-- a bench with two mugs
	box(list, 384, 336, 38, 4, "#8A5A35", 1)
	box(list, 384, 326, 38, 3, "#8A5A35", 1)
	box(list, 388, 326, 3, 24, "#6E4528")
	box(list, 415, 326, 3, 24, "#6E4528")
	return list
end

-- 3. The dashboard of a control room ------------------------------------------------------------
local function dashboard(random: Rand): List
	local list: List = {}
	local looks = {
		{ "#E4003B", "#FFC83D", "#3DD68C" },
		{ "#2FA8FF", "#FF7A59", "#7BE0C3" },
		{ "#A97BFF", "#FFC83D", "#4FD1FF" },
	}
	local k = looks[math.clamp(math.floor(random() * 3) + 1, 1, 3)]
	local card, soft, grey = "#1D2530", "#2C3746", "#93A1B3"
	box(list, 0, 0, 480, 360, "#0D1218")
	box(list, 0, 0, 480, 34, "#161D26")
	box(list, 10, 9, 16, 16, k[1], 4)
	word(list, 34, 6, 130, 22, "CONTROL ROOM", "#FFFFFF", "Left", true)
	word(list, 392, 5, 78, 24, "10:42", "#FFFFFF", "Right", true)
	box(list, 250, 10, 60, 14, soft, 7)
	disc(list, 260, 17, 4, k[3], { how = "blink", speed = 1 })
	word(list, 268, 9, 40, 15, "all ok", grey, "Left")
	-- vehicles ready
	box(list, 10, 44, 104, 96, card, 8)
	word(list, 20, 49, 90, 16, "Vehicles", grey, "Left")
	word(list, 20, 64, 60, 50, tostring(12 + math.floor(random() * 30)), "#FFFFFF", "Left", true)
	for i = 0, 5 do
		box(list, 20 + i * 14, 120, 11, 11, if i < 4 then k[3] else soft, 3)
	end
	-- bars
	box(list, 124, 44, 156, 96, card, 8)
	word(list, 134, 49, 120, 16, "Calls today", grey, "Left")
	for i = 0, 10 do
		local h = 14 + 52 * (0.5 + 0.5 * math.sin(i * 1.1 + 0.6)) * (0.6 + 0.4 * random())
		box(
			list,
			134 + i * 12.6,
			132 - h,
			8.6,
			h,
			if i == 7 then k[1] else k[2],
			2,
			{ how = "beat", speed = 0.3, phase = i * 0.13 }
		)
	end
	-- round clock
	box(list, 290, 44, 82, 96, card, 8)
	ring(list, 331, 92, 33, 5, k[1])
	box(list, 329, 68, 4, 26, "#FFFFFF", 2)
	box(list, 331, 90, 20, 4, "#FFFFFF", 2)
	disc(list, 331, 92, 4, k[1])
	for _, p in { { 331, 65 }, { 331, 119 }, { 304, 92 }, { 358, 92 } } do
		disc(list, p[1], p[2], 1.8, grey)
	end
	-- weather
	box(list, 382, 44, 88, 96, "#2B5C8F", 8)
	disc(list, 412, 78, 15, "#FFD24A")
	cloud(list, 404, 88, 46, "#FFFFFF", { how = "swing", dx = 5, speed = 0.15 })
	word(list, 392, 110, 70, 26, "18°C", "#FFFFFF", "Left", true)
	-- list of jobs
	box(list, 10, 150, 150, 200, card, 8)
	word(list, 20, 155, 120, 18, "Open jobs", "#FFFFFF", "Left", true)
	for i, text in { "Cat on tree", "Cow on road", "Wet cellar", "Lost tractor", "Loud goose" } do
		local y = 150 + i * 32
		box(list, 18, y - 3, 134, 27, soft, 6)
		disc(list, 32, y + 10, 6, k[(i - 1) % 3 + 1], { how = "blink", speed = 0.5, phase = i * 0.2 })
		word(list, 46, y, 104, 20, text, "#E9EEF5", "Left")
	end
	-- curve
	box(list, 170, 150, 190, 104, card, 8)
	word(list, 180, 155, 110, 16, "Radio traffic", grey, "Left")
	for i = 0, 3 do
		box(list, 180, 180 + i * 20, 170, 1, soft)
	end
	local points = {}
	for i = 0, 10 do
		table.insert(points, { 180 + i * 17, 214 - 22 * math.sin(i * 0.9) - i * 1.5 + 8 * random() })
	end
	local from = #list
	ridge(list, points, 246, k[1], 1.5)
	for i = from + 1, #list do
		list[i].t = 0.72
	end
	for i, p in points do
		disc(list, p[1], p[2], 3.6, if i == #points then "#FFFFFF" else k[1])
	end
	-- the one number that matters
	box(list, 370, 150, 100, 104, card, 8)
	word(list, 380, 155, 80, 16, "Coffee", grey, "Left")
	box(list, 396, 188, 40, 48, "#FFFFFF", 6)
	ring(list, 437, 210, 9, 5, "#FFFFFF")
	box(list, 396, 188, 40, 48, "#FFFFFF", 6)
	box(list, 401, 194, 30, 37, "#6A4126", 4, { how = "beat", speed = 0.12 })
	-- floor plan
	box(list, 170, 264, 190, 86, card, 8)
	for i = 0, 3 do
		box(list, 182 + i * 42, 276 + (i % 2) * 6, 34, 10, "#4B5A6E", 5)
		disc(list, 199 + i * 42, 294 + (i % 2) * 6, 6, if i == 2 then k[2] else k[3])
	end
	for i = 0, 4 do
		box(list, 186 + i * 33, 322, 28, 18, "#3B4960", 2)
		box(list, 188 + i * 33, 324, 24, 14, if i == 1 then k[1] elseif i == 3 then k[2] else "#6D86A8", 1)
	end
	-- score
	box(list, 370, 264, 100, 86, k[1], 8)
	word(list, 370, 268, 100, 18, "Days without", "#FFFFFF")
	word(list, 370, 283, 100, 46, tostring(2 + math.floor(random() * 7)), "#FFFFFF", "Center", true)
	word(list, 370, 326, 100, 18, "spilled coffee", "#FFFFFF")
	return list
end

-- 4. The eurofunk logo --------------------------------------------------------------------------
local function logo(random: Rand): List
	local list: List = {}
	local light = random() < 0.4
	local paper, ink, line = "#14171B", "#FFFFFF", "#343B45"
	if light then
		paper, ink, line = "#F4F5F7", "#1A1D21", "#CDD2DA"
	end
	local red = "#E4003B"
	box(list, 0, 0, 480, 360, paper)
	local cx, cy = 178, 128
	for i = 0, 6 do
		ring(list, cx, cy, 112 + i * 34, if i % 2 == 0 then 3 else 7, line)
	end
	-- signals that travel outwards
	for i, s in
		{
			{ 58, 56, 9 },
			{ 18, 104, 6 },
			{ 74, 190, 7 },
			{ 28, 216, 11 },
			{ 372, 30, 12 },
			{ 420, 88, 7 },
			{ 336, 92, 6 },
			{ 438, 178, 14 },
			{ 376, 196, 8 },
			{ 300, 20, 5 },
			{ 24, 22, 5 },
			{ 456, 26, 6 },
		}
	do
		disc(
			list,
			s[1],
			s[2],
			s[3],
			if i % 3 == 0 then ink else red,
			{ how = "blink", speed = 0.6, phase = i * 0.21 }
		)
	end
	-- the mark, 190 high
	local s = 190
	local left, top = cx - s / 2, cy - s / 2
	box(list, left, top, s, s, red, s * 0.39)
	box(list, left + s * 0.19, top + s * 0.19, s * 0.62, s * 0.62, paper, s * 0.2)
	box(list, left + s * 0.69, top - 2, s * 0.31 + 2, s * 0.4, paper)
	box(list, left + s * 0.6, top + s * 0.19, s * 0.4, s * 0.12, paper)
	local function p(x: number, y: number): { number }
		return { left + s * x, top + s * (1 - y) }
	end
	poly(list, { p(0.5, 1), p(0.88, 1), p(0.69, 0.81), p(0.5, 0.81) }, red, 1.5)
	poly(list, { p(0.81, 0.5), p(0.81, 0.6), p(1, 0.79), p(1, 0.5) }, red, 1.5)
	word(list, 12, 224, 456, 96, "eurofunk", ink, "Center", true)
	box(list, 40, 314, 70, 3, red, 1.5)
	box(list, 414, 314, 24, 3, red, 1.5)
	word(list, 90, 322, 330, 28, "creating safety by technology", if light then "#5B636E" else "#B6BEC8")
	return list
end

-- 5. A very happy cat ---------------------------------------------------------------------------
local function cat(random: Rand): List
	local list: List = {}
	local coats = {
		{ "#F29A3A", "#C96A1B", "#FFE8CB", "#1F8A8C", "#176E72" },
		{ "#8D97A6", "#5E6777", "#F1F4F8", "#C94F6D", "#A83C58" },
		{ "#3B3F4A", "#23262E", "#F4F4F4", "#E8B33B", "#CC9626" },
	}
	local k = coats[math.clamp(math.floor(random() * 3) + 1, 1, 3)]
	box(list, 0, 0, 480, 360, k[4])
	for i = 0, 7 do
		box(list, i * 64 - 4, 0, 28, 360, k[5])
	end
	-- fish and wool, so that every corner has something
	local function fish(x: number, y: number, size: number, c: string, back: boolean?)
		local d = if back then -1 else 1
		oval(list, x, y, size, size * 0.5, c)
		poly(list, {
			{ x - d * size * 0.8, y },
			{ x - d * size * 1.6, y - size * 0.5 },
			{ x - d * size * 1.6, y + size * 0.5 },
		}, c)
		disc(list, x + d * size * 0.5, y - size * 0.1, size * 0.13, "#1A1D21")
	end
	fish(48, 42, 24, "#FFD36B")
	fish(436, 156, 20, "#FFFFFF", true)
	fish(38, 176, 18, "#FF9FB2")
	disc(list, 432, 48, 30, "#E4003B")
	ring(list, 432, 48, 20, 3, "#FF7A98")
	ring(list, 424, 44, 12, 3, "#FF7A98")
	box(list, 456, 66, 30, 4, "#E4003B", 2)
	-- body
	oval(list, 240, 384, 160, 100, k[1])
	oval(list, 240, 392, 86, 88, k[3])
	-- ears
	poly(list, { { 100, 150 }, { 112, 14 }, { 214, 84 } }, k[1])
	poly(list, { { 380, 150 }, { 368, 14 }, { 266, 84 } }, k[1])
	poly(list, { { 122, 110 }, { 126, 42 }, { 178, 78 } }, "#FF9FB2")
	poly(list, { { 358, 110 }, { 354, 42 }, { 302, 78 } }, "#FF9FB2")
	-- head
	oval(list, 240, 178, 152, 122, k[1])
	poly(list, { { 226, 60 }, { 254, 60 }, { 240, 116 } }, k[2])
	poly(list, { { 190, 68 }, { 212, 62 }, { 212, 104 } }, k[2])
	poly(list, { { 290, 68 }, { 268, 62 }, { 268, 104 } }, k[2])
	for i, y in { 158, 184, 210 } do
		local out = if i == 2 then 0 else 7
		poly(list, { { 90 + out, y - 6 }, { 126 + out, y }, { 90 + out, y + 6 } }, k[2])
		poly(list, { { 390 - out, y - 6 }, { 354 - out, y }, { 390 - out, y + 6 } }, k[2])
	end
	-- happy eyes: an oval with a second one over its lower half
	for _, x in { 172, 308 } do
		oval(list, x, 160, 34, 28, "#1A1D21")
		oval(list, x, 170, 26, 27, k[1])
		box(list, x - 34, 170, 68, 22, k[1])
	end
	oval(list, 128, 206, 22, 13, "#FF9FB2")
	oval(list, 352, 206, 22, 13, "#FF9FB2")
	-- mouth
	oval(list, 240, 226, 62, 52, "#7E1530")
	oval(list, 240, 256, 36, 20, "#FF7A98")
	oval(list, 207, 204, 42, 27, k[3])
	oval(list, 273, 204, 42, 27, k[3])
	box(list, 219, 228, 9, 13, "#FFFFFF", 3)
	box(list, 252, 228, 9, 13, "#FFFFFF", 3)
	oval(list, 240, 186, 16, 10, "#E8506E")
	disc(list, 235, 183, 3, "#FFC2CF")
	for i, y in { 196, 206, 216 } do
		local anim: Anim = { how = "swing", dy = 2, speed = 0.8, phase = i * 0.15 }
		box(list, 40, y + (i - 2) * 4, 132, 2.4, "#FFFFFF", 1.2, anim)
		box(list, 308, y + (i - 2) * 4, 132, 2.4, "#FFFFFF", 1.2, anim)
	end
	-- red bow tie
	poly(list, { { 236, 316 }, { 178, 288 }, { 178, 346 } }, "#E4003B")
	poly(list, { { 244, 316 }, { 302, 288 }, { 302, 346 } }, "#E4003B")
	box(list, 226, 302, 28, 28, "#A8002C", 8)
	-- paws up
	oval(list, 74, 318, 42, 38, k[1], { how = "swing", dy = 4, speed = 0.5 })
	oval(list, 406, 318, 42, 38, k[1], { how = "swing", dy = 4, speed = 0.5, phase = 0.5 })
	for side, x in { 74, 406 } do
		local anim: Anim = { how = "swing", dy = 4, speed = 0.5, phase = (side - 1) * 0.5 }
		oval(list, x, 330, 16, 12, "#FF9FB2", anim)
		for i = -1, 1 do
			disc(list, x + i * 17, 306 + math.abs(i) * 5, 6.5, "#FF9FB2", anim)
		end
	end
	sparkle(list, 20, 272, 13, "#FFFFFF", 0)
	sparkle(list, 462, 246, 11, "#FFFFFF", 0.4)
	sparkle(list, 240, 28, 14, "#FFFFFF", 0.7)
	return list
end

-- 6. Leberkässemmel in heroic light -------------------------------------------------------------
local function semmel(random: Rand): List
	local list: List = {}
	local looks = {
		{ "#7A1326", "#F2A33A", "#FFD36B" },
		{ "#17325C", "#3F7FC4", "#8FC6F2" },
		{ "#1E4A33", "#5FAE62", "#B9E08A" },
	}
	local k = looks[math.clamp(math.floor(random() * 3) + 1, 1, 3)]
	box(list, 0, 0, 480, 360, k[1])
	local cx, cy = 240, 210
	for i = 0, 15 do
		local a = (i + 0.2) / 16 * 2 * math.pi
		local b = a + math.pi / 16
		if math.sin(a + 0.1) < 0.42 then
			poly(list, {
				{ cx, cy },
				{ cx + math.cos(a) * 340, cy + math.sin(a) * 340 },
				{ cx + math.cos(b) * 340, cy + math.sin(b) * 340 },
			}, if i % 3 == 0 then k[3] else k[2], 3)
		end
	end
	-- table and plate
	fade(list, 0, 288, 480, 72, "#8A5A35", "#4E2F1B")
	box(list, 0, 288, 480, 4, "#B47C4C")
	for i, y in { 306, 326, 344 } do
		box(list, i * 40 - 30, y, 380, 1.6, "#5E3A22")
	end
	oval(list, 240, 310, 196, 26, "#3B2112")
	oval(list, 240, 302, 196, 26, "#FFFFFF")
	oval(list, 240, 299, 160, 18, "#DDE3EA")
	-- lower half of the roll
	box(list, 100, 246, 280, 54, "#C97B2E", 26)
	box(list, 100, 242, 280, 34, "#E9B46A", 14)
	-- the hero himself, two thick slices
	for i, y in { 214, 182 } do
		local shift = if i == 1 then 0 else 10
		box(list, 78 + shift, y, 322 - shift, 38, "#7A3F1D", 9)
		box(list, 84 + shift, y + 5, 310 - shift, 30, "#EE9C8E", 7)
		box(list, 84 + shift, y + 5, 310 - shift, 8, "#F8B8AB", 4)
		for d = 0, 9 do
			disc(list, 104 + d * 30 + shift, y + 18 + (d * 7) % 12, 2.2 + d % 3, "#D67C70")
		end
	end
	-- mustard
	box(list, 92, 170, 296, 16, "#F5C518", 8)
	for i, m in { { 112, 34 }, { 168, 22 }, { 226, 44 }, { 292, 26 }, { 350, 38 } } do
		box(
			list,
			m[1],
			174,
			16,
			m[2],
			"#F5C518",
			8,
			{ how = "swing", dy = 2.5, speed = 0.3, phase = i * 0.2 }
		)
		disc(list, m[1] + 6, 182, 2.4, "#FFF0A0")
	end
	-- upper half
	oval(list, 240, 142, 152, 74, "#B9661F")
	box(list, 88, 138, 304, 36, "#D98A35", 16)
	oval(list, 240, 138, 148, 70, "#E09A45")
	oval(list, 214, 112, 88, 32, "#EFB868")
	for i = -2, 2 do -- the star of a Kaisersemmel
		poly(
			list,
			{ { 240 + i * 6, 78 + math.abs(i) * 3 }, { 240 + i * 56 + 7, 150 }, { 240 + i * 56 - 7, 150 } },
			"#B9661F"
		)
	end
	oval(list, 176, 96, 22, 8, "#FFE2AE")
	-- steam
	for i, x in { 176, 240, 304 } do
		for n = 0, 3 do
			box(
				list,
				x + (n % 2) * 6,
				14 + n * 13,
				7,
				16,
				"#FFFFFF",
				3.5,
				{ how = "swing", dx = 5, speed = 0.4, phase = i * 0.3 + n * 0.15 }
			).t = 0.45
				+ n * 0.08
		end
	end
	-- medal and sign
	poly(list, { { 398, 20 }, { 422, 20 }, { 440, 62 }, { 424, 66 } }, "#E4003B")
	poly(list, { { 460, 20 }, { 436, 20 }, { 420, 62 }, { 436, 66 } }, "#FFFFFF")
	disc(list, 430, 80, 25, "#C98F1E")
	disc(list, 430, 80, 21, "#FFD34F")
	word(list, 410, 60, 40, 40, "1", "#A86F0C", "Center", true)
	box(list, 10, 12, 118, 54, "#1A1D21", 8)
	word(list, 10, 15, 118, 24, "LEBERKÄSE", "#FFD34F", "Center", true)
	word(list, 10, 38, 118, 22, "The legend", "#FFFFFF")
	box(list, 12, 262, 44, 78, "#F5C518", 9)
	box(list, 26, 240, 16, 26, "#E4003B", 5)
	box(list, 16, 288, 36, 30, "#FFFFFF", 4)
	word(list, 14, 292, 40, 20, "SENF", "#1A1D21", "Center", true)
	sparkle(list, 34, 130, 14, "#FFFFFF", 0.1)
	sparkle(list, 446, 172, 17, "#FFFFFF", 0.5)
	sparkle(list, 340, 60, 10, "#FFFFFF", 0.8)
	return list
end

-- 7. A cow that looks into the camera -----------------------------------------------------------
local function cow(random: Rand): List
	local list: List = {}
	local coats = { { "#8A4B2A", "#6B371D" }, { "#2B2B30", "#17171B" }, { "#C79A63", "#A2773F" } }
	local k = coats[math.clamp(math.floor(random() * 3) + 1, 1, 3)]
	fade(list, 0, 0, 480, 220, "#4FA3E3", "#CDEBFB")
	disc(list, 50, 46, 34, "#FFE27A").t = 0.5
	disc(list, 50, 46, 25, "#FFD23F")
	cloud(list, 350, 46, 96, "#FFFFFF", { how = "swing", dx = 14, speed = 0.05 })
	cloud(list, 106, 74, 52, "#FFFFFF", { how = "swing", dx = 10, speed = 0.06, phase = 0.5 })
	ridge(list, {
		{ 0, 168 },
		{ 52, 116 },
		{ 84, 142 },
		{ 130, 110 },
		{ 210, 180 },
		{ 300, 176 },
		{ 372, 104 },
		{ 410, 138 },
		{ 446, 112 },
		{ 480, 140 },
	}, 230, "#8FA4B8")
	poly(
		list,
		{ { 372, 104 }, { 392, 121 }, { 380, 119 }, { 372, 130 }, { 362, 118 }, { 354, 122 } },
		"#FFFFFF"
	)
	poly(list, { { 52, 116 }, { 68, 129 }, { 56, 131 }, { 47, 126 }, { 38, 130 } }, "#FFFFFF")
	ridge(list, { { 0, 214 }, { 100, 196 }, { 240, 218 }, { 380, 190 }, { 480, 206 } }, 360, "#7CC35A")
	ridge(list, { { 0, 272 }, { 130, 250 }, { 300, 276 }, { 480, 246 } }, 360, "#5DAA42")
	-- hut
	box(list, 408, 170, 46, 28, "#7A4B2B")
	poly(list, { { 398, 174 }, { 431, 148 }, { 464, 174 } }, "#4F2E1A")
	box(list, 416, 180, 10, 10, "#FFE08A", 1)
	box(list, 436, 178, 11, 20, "#4F2E1A", 1)
	for i, x in { 14, 44, 74 } do
		pine(list, x, 214 - i * 4, 44 - i * 5, "#2F7A3E")
	end
	-- body behind the head
	oval(list, 240, 356, 130, 92, "#FBF7F0")
	oval(list, 160, 340, 38, 50, k[1])
	oval(list, 326, 350, 34, 40, k[1])
	-- horns and ears
	for _, side in { -1, 1 } do
		local x = 240 + side * 84
		oval(list, x + side * 4, 72, 12, 32, "#F3E3C0")
		oval(list, x + side * 5, 48, 7, 14, "#8C7452")
		oval(list, x + side * 48, 122, 44, 22, k[1])
		oval(list, x + side * 48, 124, 28, 12, "#F6A9A9")
	end
	-- head
	oval(list, 240, 152, 98, 96, k[1])
	box(list, 214, 60, 52, 130, "#FBF7F0", 24)
	oval(list, 240, 62, 34, 20, k[2])
	for _, x in { 186, 294 } do
		oval(list, x, 138, 21, 25, "#FFFFFF")
		disc(list, x + 2, 143, 13, "#1A1D21")
		disc(list, x + 7, 137, 4.6, "#FFFFFF")
		box(list, x - 22, 108, 44, 8, k[2], 4)
	end
	oval(list, 240, 216, 92, 48, "#F6B3A8")
	oval(list, 206, 204, 13, 10, "#A8584F")
	oval(list, 274, 204, 13, 10, "#A8584F")
	oval(list, 240, 238, 42, 14, "#A8584F")
	oval(list, 240, 231, 46, 13, "#F6B3A8")
	-- a flower she is not sharing
	box(list, 272, 240, 66, 3.4, "#3C8A2E", 1.7, { how = "swing", dy = 3, speed = 0.7 })
	for i = 0, 5 do
		local a = i / 6 * 2 * math.pi
		disc(
			list,
			344 + math.cos(a) * 11,
			241 + math.sin(a) * 11,
			8,
			"#FFFFFF",
			{ how = "swing", dy = 3, speed = 0.7 }
		)
	end
	disc(list, 344, 241, 8, "#FFD23F", { how = "swing", dy = 3, speed = 0.7 })
	-- bell
	box(list, 168, 272, 144, 15, "#E4003B", 6)
	poly(list, { { 214, 286 }, { 266, 286 }, { 278, 334 }, { 202, 334 } }, "#E0A92B")
	box(list, 198, 330, 84, 10, "#B9831A", 5)
	box(list, 222, 292, 8, 34, "#FBE08C", 4)
	disc(list, 240, 345, 8, "#7A5310", { how = "swing", dx = 9, speed = 0.8 })
	-- meadow
	for i, f in
		{
			{ 24, 300, "#FFFFFF" },
			{ 62, 336, "#FF7FA6" },
			{ 96, 294, "#FFD23F" },
			{ 34, 262, "#FFD23F" },
			{ 108, 344, "#FFFFFF" },
			{ 394, 296, "#FF7FA6" },
			{ 446, 270, "#FFFFFF" },
			{ 420, 340, "#FFD23F" },
			{ 462, 318, "#FFFFFF" },
			{ 382, 344, "#FFFFFF" },
		}
	do
		local x, y, c = f[1] :: number, f[2] :: number, f[3] :: string
		local anim: Anim = { how = "swing", dx = 1.6, speed = 0.4, phase = i * 0.2 }
		box(list, x - 1, y, 2.4, 14, "#2F7A2B", nil, anim)
		for _, p in { { -5, 0 }, { 5, 0 }, { 0, -5 }, { 0, 5 } } do
			disc(list, x + p[1], y + p[2], 4.4, c, anim)
		end
		disc(list, x, y, 3.6, if c == "#FFD23F" then "#C9761B" else "#FFD23F", anim)
	end
	return list
end

Pictures.list = {
	{ id = "map", name = "Musterstadt from above", glow = "#DDE7F0", draw = map },
	{ id = "mountains", name = "Evening in the Pongau", glow = "#FF9E6B", draw = mountains },
	{ id = "dashboard", name = "Control room dashboard", glow = "#4F86C6", draw = dashboard },
	{ id = "logo", name = "Our logo", glow = "#E4003B", draw = logo },
	{ id = "cat", name = "A very happy cat", glow = "#FFB35C", draw = cat },
	{ id = "semmel", name = "Leberkässemmel, a portrait", glow = "#FFC24D", draw = semmel },
	{ id = "cow", name = "Cow of the month", glow = "#8FD0F5", draw = cow },
}

-- The shapes that touch a rectangle of the canvas.
function Pictures.cut(shapes: List, x: number, y: number, w: number, h: number): List
	local result = {}
	for _, s in shapes do
		local more = s.line or 0
		if s.x - more < x + w and s.x + s.w + more > x and s.y - more < y + h and s.y + s.h + more > y then
			table.insert(result, s)
		end
	end
	return result
end

local function rgb(hex: string): (number, number, number)
	return tonumber(string.sub(hex, 2, 3), 16) or 0,
		tonumber(string.sub(hex, 4, 5), 16) or 0,
		tonumber(string.sub(hex, 6, 7), 16) or 0
end
-- Colour at one point, 0..255 each. Letters count as a grey-ish mix. Used by the tests.
function Pictures.colour(shapes: List, x: number, y: number): (number, number, number)
	local r: number, g: number, b: number = 0, 0, 0
	for _, s in shapes do
		if s.line then
			local far = math.sqrt((x - s.x - s.w / 2) ^ 2 + (y - s.y - s.h / 2) ^ 2)
			if far < s.w / 2 or far > s.w / 2 + s.line then
				continue
			end
		elseif x < s.x or y < s.y or x >= s.x + s.w or y >= s.y + s.h then
			continue
		elseif s.r and not s.text then
			local cut = math.min(s.r, s.w / 2, s.h / 2)
			local dx = math.max(s.x + cut - x, x - (s.x + s.w - cut), 0)
			local dy = math.max(s.y + cut - y, y - (s.y + s.h - cut), 0)
			if dx * dx + dy * dy > cut * cut then
				continue
			end
		end
		local sr, sg, sb = rgb(s.c)
		if s.to then
			local er, eg, eb = rgb(s.to)
			local share = if s.turn == 0 then (x - s.x) / s.w else (y - s.y) / s.h
			sr, sg, sb = sr + (er - sr) * share, sg + (eg - sg) * share, sb + (eb - sb) * share
		end
		local solid = 1 - (s.t or 0)
		if s.text then
			solid = 0.35
		end
		r, g, b = r + (sr - r) * solid, g + (sg - g) * solid, b + (sb - b) * solid
	end
	return r, g, b
end

return Pictures
