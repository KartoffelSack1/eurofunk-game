-- Musterstadt: a small invented control center. Run from the project folder: lune run build/maps/musterstadt.luau
-- Local meters: entrance door = (0,0,0), inside is -Z, street is +Z. World offset: 14000 studs on X.
local kit = require("../lib/kit")
local edesk = require("../lib/edesk")
local F = require("../lib/furniture")
local R = require("../lib/controlroom")
local roblox = kit.roblox
local CFrame, Color3, Instance, Vector3, Enum = roblox.CFrame, roblox.Color3, roblox.Instance, roblox.Vector3, roblox.Enum
local hex = Color3.fromHex
local OX = 14000 / kit.S

local WALL, ACCENT = hex("#E3E4E3"), hex("#5B7083")
local WOOD, STEEL, DARK = hex("#A98258"), hex("#A9AFB7"), hex("#2A2E34")
local RED, BLUE, AMBER, GREEN = kit.colors.red, hex("#4AA8FF"), hex("#FFB43B"), hex("#3FD58A")

local root = kit.group("Musterstadt")
local frame = CFrame.new() -- moves a whole group (used for the device shelf)
local function cf(x, y, z, ry, rx, rz) return kit.cf(OX, 0, 0) * frame * kit.cf(x, y, z, ry, rx, rz) end
local here = nil -- current group
local function group(name, parent)
	here = kit.group(name, parent or root)
	return here
end
-- box with center position; at() variant takes a ready CFrame
local function at(name, size, c, color, material, extra)
	local p = { name = name, size = size, cf = c, color = color, material = material, parent = here }
	for k, v in extra or {} do p[k] = v end
	return kit.part(p)
end
local function part(name, size, x, y, z, color, material, extra) return at(name, size, cf(x, y, z), color, material, extra) end
-- box from min corner to max corner
local function span(name, x0, x1, y0, y1, z0, z1, color, material, extra)
	return part(name, { x1 - x0, y1 - y0, z1 - z0 }, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, color, material, extra)
end
local soft = { collide = false, shadow = false }
local glass = { transparency = 0.8, shadow = false }
local clear = { transparency = 1, shadow = false, collide = false }
local function pole(name, d, h, x, y, z, color, material, extra)
	local e = { shape = "Cylinder" }
	for k, v in extra or {} do e[k] = v end
	return at(name, { h, d, d }, cf(x, y, z, 0, 0, 90), color, material, e)
end

-- ================= building shell =================
local H = 3.2
group("Shell")
-- slab and grass leave a hole under the open floor tile of the server room
local PIT = { x0 = 6, x1 = 6.6, z0 = -7.7, z1 = -7.1 }
local function around(name, x0, x1, y0, y1, z0, z1, color, material)
	span(name, x0, x1, y0, y1, z0, PIT.z0, color, material)
	span(name, x0, x1, y0, y1, PIT.z1, z1, color, material)
	span(name, x0, PIT.x0, y0, y1, PIT.z0, PIT.z1, color, material)
	span(name, PIT.x1, x1, y0, y1, PIT.z0, PIT.z1, color, material)
end
around("Slab", -5.2, 9.2, -0.4, -0.02, -12.2, 0.2, hex("#8D9196"), "Concrete")
span("FloorControl", -5, 5, -0.02, 0, -12, -4, hex("#1B1F24"))
span("FloorLobby", -5, 3.2, -0.02, 0, -4, 0, hex("#6F6F6C"))
span("FloorMeeting", 3.2, 9, -0.02, 0, -4, 0, hex("#2B3138"))
around("FloorServer", 5, 9, -0.02, 0, -9.2, -4, hex("#8F989F"), "SmoothPlastic")
span("FloorStorage", 5, 9, -0.02, 0, -12, -9.2, hex("#8D9196"), "Concrete")
local function wall(x0, x1, z0, z1, y0, y1, color) return span("Wall", x0, x1, y0 or 0, y1 or H, z0, z1, color or WALL) end
wall(-5.2, 9.2, -12.2, -12) -- north
-- west: window to the oak in the control room (z -9.4 .. -4.8), kitchen window
wall(-5.2, -5, -12, -9.4)
wall(-5.2, -5, -9.4, -4.8, 0, 0.8)
wall(-5.2, -5, -9.4, -4.8, 2.5, H)
wall(-5.2, -5, -4.8, 0)
-- east
wall(9, 9.2, -12, -3.2)
wall(9, 9.2, -3.2, -0.8, 0, 0.8)
wall(9, 9.2, -3.2, -0.8, 2.5, H)
wall(9, 9.2, -0.8, 0)
-- south: door opening x -0.95 .. 0.95, kitchen window, meeting window
wall(-5.2, -4.4, 0, 0.2)
wall(-4.4, -2.2, 0, 0.2, 0, 1.15)
wall(-4.4, -2.2, 0, 0.2, 2.5, H)
wall(-2.2, -0.95, 0, 0.2)
wall(-0.95, 0.95, 0, 0.2, 2.35, H)
wall(0.95, 4, 0, 0.2)
wall(4, 8.2, 0, 0.2, 0, 0.8)
wall(4, 8.2, 0, 0.2, 2.5, H)
wall(8.2, 9.2, 0, 0.2)
-- control room to lobby: glass front with an open passage x -0.9 .. 0.9
wall(-5, -3.6, -4.1, -4)
wall(-3.6, -0.95, -4.1, -4, 2.5, H)
wall(-0.95, 0.95, -4.1, -4, 2.35, H)
wall(0.95, 3.2, -4.1, -4, 2.5, H)
wall(3.2, 9, -4.1, -4)
-- control room to server room: window z -8.7 .. -5.9, door z -5.6 .. -4.6
wall(5, 5.1, -12, -8.7)
wall(5, 5.1, -8.7, -5.9, 0, 0.9)
wall(5, 5.1, -8.7, -5.9, 2.4, H)
wall(5, 5.1, -5.9, -5.6)
wall(5, 5.1, -5.6, -4.6, 2.15, H)
wall(5, 5.1, -4.6, -4.1)
-- server room to the locked storage, door x 5.35 .. 6.35
wall(5.1, 5.35, -9.2, -9.1)
wall(5.35, 6.35, -9.2, -9.1, 2.15, H)
wall(6.35, 9, -9.2, -9.1)

group("Windows")
-- frames: a flat ring made of four bars around a pane. axis "x" = pane runs along X
local function window(axis, a0, a1, y0, y1, d, mullions)
	local t, w = 0.1, 0.06
	local function bar(name, b0, b1, c0, c1, th, color, material, extra)
		if axis == "x" then return span(name, b0, b1, c0, c1, d - th / 2, d + th / 2, color, material, extra) end
		return span(name, d - th / 2, d + th / 2, c0, c1, b0, b1, color, material, extra)
	end
	bar("Frame", a0, a1, y0, y0 + w, t, DARK, "Metal")
	bar("Frame", a0, a1, y1 - w, y1, t, DARK, "Metal")
	bar("Frame", a0, a0 + w, y0, y1, t, DARK, "Metal")
	bar("Frame", a1 - w, a1, y0, y1, t, DARK, "Metal")
	for i = 1, mullions or 0 do
		local m = a0 + (a1 - a0) * i / (mullions + 1)
		bar("Mullion", m - 0.025, m + 0.025, y0, y1, t, DARK, "Metal")
	end
	bar("Pane", a0 + w, a1 - w, y0 + w, y1 - w, 0.03, kit.colors.glass, "Glass", glass)
end
window("z", -9.4, -4.8, 0.8, 2.5, -5.1, 2)
window("z", -3.2, -0.8, 0.8, 2.5, 9.1, 1)
window("x", -4.4, -2.2, 1.15, 2.5, 0.1, 1)
window("x", 4, 8.2, 0.8, 2.5, 0.1, 2)
window("x", -3.6, -0.95, 0, 2.5, -4.05, 1)
window("x", 0.95, 3.2, 0, 2.5, -4.05, 1)
window("z", -8.7, -5.9, 0.9, 2.4, 5.05, 0)
span("WindowSill", -5, -4.76, 0.78, 0.81, -9.42, -4.78, hex("#A98258"), "Wood")
-- glass meeting room front (x = 3.2) with an opening z -2.5 .. -1.5
window("z", -4, -2.5, 0, 2.5, 3.2, 0)
window("z", -1.5, 0, 0, 2.5, 3.2, 0)
span("Header", 3.14, 3.26, 2.5, H, -4, 0, WALL)
for _, r in { { -4, -2.5 }, { -1.5, 0 } } do -- frosted strip so nobody walks into the glass
	span("Frosted", 3.17, 3.23, 1.05, 1.3, r[1] + 0.06, r[2] - 0.06, ACCENT, nil, { transparency = 0.35, collide = false, shadow = false })
end


-- ================= control room walls and floor =================
local NIGHT, SLATE, SLATE2 = hex("#3D4043"), hex("#606468"), hex("#6D7175")
local WARM, COLD = hex("#FFE0B5"), hex("#DCEBFF")
group("Trim")
do
	local g = here
	R.carpet(g, cf(0, 0, 0), -5, 5, -12, -4.1, 0.66, { hex("#4A4D50"), hex("#4F5256"), hex("#56595D"), hex("#4C4F53"), hex("#5D6267") }, 17)
	-- north: felt behind the video wall, oak slats beside it
	R.panels(cf(-3.12, 0, -12), g, 6.24, 2.92, { nx = 6, ny = 1, color = hex("#4A4D51") })
	R.slats(cf(-5, 0, -12), g, 1.88, 2.92)
	R.slats(cf(3.12, 0, -12), g, 1.88, 2.92, { seed = 21 })
	-- east: felt around the server window and the door
	R.panels(cf(5, 0, -12, -90), g, 3.3, 2.92, { nx = 5, tones = { SLATE, SLATE2, SLATE } })
	R.panels(cf(5, 0, -8.7, -90), g, 2.8, 0.9, { nx = 4, color = SLATE })
	R.panels(cf(5, 2.4, -8.7, -90), g, 2.8, 0.52, { nx = 4, color = SLATE })
	R.panels(cf(5, 0, -5.9, -90), g, 0.3, 2.92, { nx = 1, color = SLATE2 })
	R.panels(cf(5, 2.13, -5.6, -90), g, 1.0, 0.79, { nx = 1, color = SLATE })
	R.panels(cf(5, 0, -4.6, -90), g, 0.5, 2.92, { nx = 1, color = SLATE2 })
	-- west: slats in the corner, felt below and above the window
	R.slats(cf(-5, 0, -9.4, 90), g, 2.6, 2.92, { seed = 8 })
	R.panels(cf(-5, 0, -4.8, 90), g, 4.6, 0.78, { nx = 6, color = SLATE })
	R.panels(cf(-5, 2.5, -4.8, 90), g, 4.6, 0.42, { nx = 3, color = NIGHT })
	R.panels(cf(-5, 0, -4.1, 90), g, 0.7, 2.92, { nx = 1, color = SLATE2 })
	-- south: beside and above the glass front
	R.panels(cf(-3.6, 0, -4.1, 180), g, 1.4, 2.92, { nx = 2, color = SLATE })
	R.panels(cf(5, 0, -4.1, 180), g, 1.8, 2.92, { nx = 3, color = SLATE })
	R.panels(cf(3.2, 2.5, -4.1, 180), g, 6.8, 0.42, { nx = 6, color = NIGHT })
	-- skirting with a shadow gap
	span("Skirting", -4.96, 4.96, 0, 0.09, -11.96, -11.94, DARK, "Metal", soft)
	span("Skirting", -4.96, -4.94, 0, 0.09, -11.95, -4.12, DARK, "Metal", soft)
	span("Skirting", 4.94, 4.96, 0, 0.09, -11.95, -5.7, DARK, "Metal", soft)
	-- roller blind above the oak window
	span("BlindBox", -4.97, -4.87, 2.42, 2.52, -9.42, -4.78, DARK, "Metal", soft)
	span("Blind", -4.935, -4.93, 2.2, 2.42, -9.36, -4.84, hex("#59636E"), "Fabric", soft)
	span("BlindBar", -4.945, -4.92, 2.185, 2.205, -9.36, -4.84, STEEL, "Metal", soft)
	-- cable duct from the server room to the video wall
	local D = hex("#5A5E63")
	span("CableDuct", 4.84, 4.96, 2.6, 2.74, -11.94, -7.42, D, "Metal", soft)
	span("CableDuct", 2.9, 4.84, 2.6, 2.74, -11.94, -11.84, D, "Metal", soft)
	for i = 0, 4 do span("DuctClip", 4.835, 4.965, 2.595, 2.745, -11.4 + i * 0.95, -11.37 + i * 0.95, STEEL, "Metal", soft) end
	for _, x in { 3.3, 4.1 } do span("DuctClip", x, x + 0.03, 2.595, 2.745, -11.945, -11.835, STEEL, "Metal", soft) end
	-- raised floor: grilles below the window and the wall, floor boxes
	for _, z in { -8.9, -5.4 } do R.grille(cf(-4.72, 0, z, 90), g, 0.6, 0.24) end
	for _, x in { -2.4, -0.8, 0.8, 2.4 } do R.grille(cf(x, 0, -11.2), g, 0.9, 0.2) end
	for _, b in { { -1.9, -7.9 }, { 2.35, -7.7 }, { 0.4, -5.6 } } do R.floorBox(cf(b[1], 0, b[2]), g) end
	-- status box above the way out
	local s = span("StatusBox", -1.1, 1.1, 2.58, 2.8, -4.2, -4.13, hex("#0E1115"), nil, soft)
	local u = edesk.screenColors
	local f = edesk.screen(s, "Front", 90, hex("#0E1115"))
	edesk.box(f, 0.03, 0.3, 0.04, 0.4, u.green, 0.5)
	edesk.txt(f, 0.1, 0.24, 0.5, 0.52, "All systems ready", u.green)
	edesk.txt(f, 0.68, 0.24, 0.28, 0.52, "3 on duty", u.dim, "Right")
	R.clock(cf(4.96, 2.66, -6.45, -90), g, 0.42)
	R.whiteboard(cf(4.955, 1.52, -10.35, -90), g, 1.9, 1.1, function(b)
		local ink = hex("#23446B")
		edesk.txt(b, 0.04, 0.05, 0.5, 0.11, "This week", RED)
		for i, r in { { "Mon", "new desk!" }, { "Tue", "radio check" }, { "Wed", "training" }, { "Thu", "window cleaner" }, { "Fri", "cake" } } do
			local y = 0.2 + (i - 1) * 0.145
			edesk.txt(b, 0.04, y, 0.1, 0.09, r[1], ink)
			edesk.txt(b, 0.16, y, 0.34, 0.09, if i == 5 then "cake for all" else r[2], if i == 1 then RED else ink, nil, "Gotham")
			edesk.box(b, 0.04, y + 0.112, 0.46, 0.005, hex("#C9D2DB"))
		end
		edesk.box(b, 0.535, 0.06, 0.004, 0.86, hex("#C9D2DB"))
		edesk.txt(b, 0.57, 0.05, 0.38, 0.1, "New desk goes here", ink)
		for _, r in { { 0.6, 0.26, 0.34, 0.012 }, { 0.6, 0.72, 0.34, 0.012 }, { 0.6, 0.26, 0.006, 0.47 }, { 0.934, 0.26, 0.006, 0.47 } } do edesk.box(b, r[1], r[2], r[3], r[4], ink) end
		edesk.box(b, 0.67, 0.4, 0.2, 0.09, RED, 0.3)
		edesk.box(b, 0.75, 0.55, 0.045, 0.08, ink, 0.5)
		for i, c in { hex("#FFE36B"), hex("#FF9FB5"), hex("#A8E6A1"), hex("#FFE36B") } do edesk.box(b, 0.57 + (i - 1) * 0.1, 0.79, 0.075, 0.13, c, 0.04) end
	end)
end

-- ================= doors =================
-- o: double, access ("Entrance" | "Inside"), glass
group("Doors")
local function door(name, x, z, ry, w, h, leafColor, o)
	local m = kit.group(name, here)
	local c = cf(x, 0, z, ry)
	local function add(n, s, px, py, pz, col, mat, e, parent)
		local p = { name = n, size = s, cf = c * kit.cf(px, py, pz), color = col, material = mat, parent = parent or m, shadow = false }
		for k, v in e or {} do p[k] = v end
		return kit.part(p)
	end
	local leaves = {}
	for i, side in if o.double then { -1, 1 } else { 0 } do
		local lw = if o.double then w / 2 - 0.004 else w
		local lx = side * w / 4
		local leaf = add("Leaf", { lw, h, 0.045 }, lx, h / 2, 0, leafColor, if o.glass then "Glass" else "Metal", { transparency = if o.glass then 0.75 else 0 })
		leaves[i] = leaf
		-- children of the leaf swing with it
		for _, k in { -1, 1 } do
			if o.glass then
				add("LeafStile", { 0.05, h, 0.055 }, lx + k * (lw / 2 - 0.025), h / 2, 0, DARK, "Metal", soft, leaf)
				add("LeafRail", { lw - 0.1, if k < 0 then 0.12 else 0.06, 0.055 }, lx, if k < 0 then 0.06 else h - 0.03, 0, DARK, "Metal", soft, leaf)
				add("LeafDots", { lw - 0.1, 0.07, 0.004 }, lx, 1.42, k * 0.004, kit.colors.white, nil, { transparency = 0.35, collide = false }, leaf)
				local hx = if o.double then -side * (lw / 2 - 0.09) else lw / 2 - 0.09
				kit.part({ name = "PushBar", size = { 0.9, 0.03, 0.03 }, cf = c * kit.cf(lx + hx, 1.1, k * 0.075, 0, 0, 90), color = STEEL, material = "Metal", shape = "Cylinder", collide = false, shadow = false, parent = leaf })
				for _, y in { 0.75, 1.45 } do add("BarHolder", { 0.02, 0.02, 0.06 }, lx + hx, y, k * 0.045, STEEL, "Metal", soft, leaf) end
			else
				add("HandlePlate", { 0.045, 0.2, 0.01 }, 0.36, 1.05, k * 0.027, STEEL, "Metal", soft, leaf)
				add("Handle", { 0.13, 0.022, 0.022 }, 0.31, 1.08, k * 0.07, STEEL, "Metal", soft, leaf)
				add("HandleNeck", { 0.022, 0.022, 0.05 }, 0.365, 1.08, k * 0.045, STEEL, "Metal", soft, leaf)
				add("KickPlate", { w - 0.04, 0.22, 0.006 }, 0, 0.13, k * 0.024, STEEL, "Metal", soft, leaf)
				add("LeafWindow", { 0.16, 0.62, 0.006 }, 0.24, 1.6, k * 0.024, hex("#8FB4C6"), "Glass", soft, leaf)
			end
		end
	end
	add("FrameL", { 0.06, h + 0.06, 0.16 }, -w / 2 - 0.03, (h + 0.06) / 2, 0, DARK, "Metal")
	add("FrameR", { 0.06, h + 0.06, 0.16 }, w / 2 + 0.03, (h + 0.06) / 2, 0, DARK, "Metal")
	add("FrameT", { w + 0.12, 0.06, 0.16 }, 0, h + 0.03, 0, DARK, "Metal")
	m.PrimaryPart = leaves[1]
	if o.access then
		m:AddTag("Door")
		m:SetAttribute("Access", o.access)
		-- chip readers on both sides, next to the handle; ReaderLight is a child of its Reader
		for _, k in { -1, 1 } do
			local off = if k > 0 then o.outside or 0.1 else o.inside or 0.1
			local rx = w / 2 + (o.readerX or 0.2)
			local r = add("Reader", { 0.085, 0.14, 0.028 }, rx, 1.12, k * off, hex("#15181C"), nil, soft)
			add("ReaderFace", { 0.07, 0.085, 0.004 }, rx, 1.1, k * (off + 0.015), hex("#2B3138"), nil, soft)
			for i = 1, 3 do add("ReaderWave", { 0.012 + i * 0.012, 0.004, 0.003 }, rx, 1.085 + i * 0.011, k * (off + 0.018), kit.colors.white, nil, soft) end
			local lamp = add("ReaderLight", { 0.05, 0.012, 0.006 }, rx, 1.17, k * (off + 0.014), GREEN, "Neon", soft)
			lamp.Parent = r
		end
	end
	return m, leaves[1], add
end
door("EntranceDoor", 0, 0.1, 0, 1.76, 2.26, kit.colors.glass, { double = true, glass = true, access = "Entrance", readerX = 0.32, outside = 0.24, inside = 0.115 })
door("ControlRoomDoor", 0, -4.05, 0, 1.76, 2.26, kit.colors.glass, { double = true, glass = true, access = "Inside", readerX = 0.035, outside = 0.095, inside = 0.095 })
local GREY_DOOR = hex("#59636E")
local _, serverLeaf = door("ServerDoor", 5.05, -5.1, 90, 0.88, 2.06, GREY_DOOR, { access = "Inside", readerX = 0.17, outside = 0.075, inside = 0.105 })
for _, k in { -1, 1 } do
	local plate = kit.part({ name = "DoorSign", size = { 0.34, 0.13, 0.01 }, cf = cf(5.05 + k * 0.03, 1.72, -5.02, 90), color = kit.colors.white, collide = false, shadow = false, parent = serverLeaf })
	kit.text(plate, { text = "Serverraum", face = if k < 0 then "Front" else "Back", pps = 160, size = 0.62 })
end
local storage, storageLeaf = door("StorageDoor", 5.85, -9.15, 0, 0.88, 2.06, GREY_DOOR, {})
storage:AddTag("LockedDoor")
storage:SetAttribute("Room", "Storage")
kit.text(kit.part({ name = "DoorSign", size = { 0.3, 0.13, 0.01 }, cf = cf(5.77, 1.72, -9.12), color = kit.colors.white, collide = false, shadow = false, parent = storageLeaf }), { text = "Lager", face = "Back", pps = 160, size = 0.62 })

-- ================= video wall =================
group("VideoWallFrame")
local VW, VH, VY = 5.76, 1.62, 1.87
part("Back", { VW + 0.1, VH + 0.1, 0.07 }, 0, VY, -11.915, hex("#0B0D10"), "Metal")
span("WallGlow", -VW / 2, VW / 2, VY - VH / 2 - 0.075, VY - VH / 2 - 0.06, -11.95, -11.94, hex("#6FA8E8"), "Neon", soft)
span("WallGlow", -VW / 2, VW / 2, VY + VH / 2 + 0.06, VY + VH / 2 + 0.075, -11.95, -11.94, hex("#6FA8E8"), "Neon", soft)
local vw = part("VideoWall", { VW, VH, 0.03 }, 0, VY, -11.865, hex("#0D131A"), nil, { shadow = false })
vw.Parent = root
do
	for _, x in { -1.9, 0, 1.9 } do -- glow of the wall into the room, tilted to the floor
		R.spot(at("WallLight", { 0.05, 0.05, 0.05 }, cf(x, VY + 0.3, -11.8, 0, 32), nil, nil, clear), { face = "Back", range = 28, brightness = 0.8, angle = 120, color = hex("#8DBBF2") })
	end
	local E, u = edesk, edesk.screenColors
	local g = E.screen(vw, "Back", 95)
	local map = E.box(g, 0, 0, 0.6, 1, u.land)
	E.drawMap(map, { { 0.44, 0.38, u.red, "Birch Lane", s = 0.017 }, { 0.09, 0.38, u.amber, "Old Oak", s = 0.017 }, { 0.68, 0.51, u.blue, "Mill Bridge", s = 0.017 },
		{ 0.56, 0.8, u.green, "Station", s = 0.017 }, { 0.24, 0.58, hex("#FFFFFF"), "Fire 2", s = 0.012 }, { 0.79, 0.16, hex("#FFFFFF"), "Rescue 3", s = 0.012 }, { 0.9, 0.66, u.green, "Town Hall", s = 0.014 } },
		{ aspect = 0.6 * VW / VH, names = true, route = u.blue })
	E.box(map, 0.012, 0.03, 0.25, 0.1, u.bg, 0.15)
	E.box(map, 0.012, 0.03, 0.005, 0.1, RED)
	E.txt(map, 0.03, 0.052, 0.225, 0.058, "Leitstelle Musterstadt")
	-- middle column: running cases
	E.box(g, 0.603, 0, 0.397, 1, u.bg)
	E.box(g, 0.603, 0, 0.397, 0.085, u.bar)
	E.txt(g, 0.615, 0.022, 0.12, 0.042, "Running cases")
	E.txt(g, 0.89, 0.024, 0.1, 0.038, "quiet day", u.green, "Right")
	for i, r in { { u.red, "Fire alarm", "Birch Lane 4", "On site" }, { u.amber, "Cat in tree", "Old Oak", "Waiting" }, { u.blue, "Water leak", "Mill Bridge", "On site" }, { u.blue, "Door stuck", "Station Road 9", "On the way" }, { u.green, "Test case", "Town Hall", "Done" } } do
		local y = 0.105 + (i - 1) * 0.107
		E.box(g, 0.611, y, 0.24, 0.097, if i % 2 == 0 then u.row2 else u.row, 0.08)
		E.box(g, 0.611, y, 0.004, 0.097, r[1])
		E.txt(g, 0.623, y + 0.014, 0.13, 0.042, r[2])
		E.txt(g, 0.623, y + 0.06, 0.13, 0.027, r[3], u.dim, nil, "Gotham")
		E.txt(g, 0.76, y + 0.033, 0.082, 0.032, r[4], r[1], "Right")
	end
	-- right column: vehicles
	for i, v in { { "Fire 1", u.red }, { "Fire 2", u.blue }, { "Fire 3", u.green }, { "Ladder 1", u.green }, { "Rescue 1", u.green }, { "Rescue 2", u.red }, { "Rescue 3", u.blue }, { "Boat 1", u.green }, { "Van 1", u.green }, { "Van 2", u.amber } } do
		local y = 0.105 + (i - 1) * 0.0535
		E.box(g, 0.858, y, 0.136, 0.048, u.row2, 0.15)
		E.txt(g, 0.868, y + 0.01, 0.08, 0.028, v[1])
		E.box(g, 0.965, y + 0.011, 0.02, 0.026, v[2], 0.4)
	end
	-- bottom: numbers and calls per hour
	for i, r in { { "18", "calls today", u.text }, { "3", "on site", u.red }, { "6", "free units", u.green } } do
		local x = 0.611 + (i - 1) * 0.0645
		E.box(g, x, 0.655, 0.06, 0.325, u.row2, 0.1)
		E.txt(g, x + 0.004, 0.71, 0.052, 0.13, r[1], r[3], "Center")
		E.txt(g, x + 0.004, 0.885, 0.052, 0.027, r[2], u.dim, "Center", "Gotham")
	end
	E.box(g, 0.806, 0.655, 0.188, 0.325, u.row, 0.05)
	E.txt(g, 0.814, 0.668, 0.1, 0.028, "Calls per hour", u.dim)
	for i, v in { 0.05, 0.07, 0.04, 0.09, 0.14, 0.2, 0.22, 0.19, 0.15, 0.11, 0.13, 0.08 } do E.box(g, 0.815 + (i - 1) * 0.0145, 0.96 - v, 0.0105, v, if i == 7 then RED else u.blue, 0.1) end
end
for i = -1, 1 do part("Seam", { 0.005, VH, 0.004 }, i * VW / 4, VY, -11.849, hex("#050608"), nil, soft) end
part("Seam", { VW, 0.005, 0.004 }, 0, VY, -11.849, hex("#050608"), nil, soft)
-- low cabinet with the wall electronics
span("WallBase", -2.95, 2.95, 0.06, 0.52, -11.94, -11.5, hex("#1E2328"), nil)
span("WallBaseTop", -2.98, 2.98, 0.52, 0.55, -11.95, -11.47, hex("#8E6239"), "Wood", soft)
span("WallBaseFoot", -2.9, 2.9, 0, 0.06, -11.9, -11.56, hex("#0E1013"), nil, soft)
span("BaseGlow", -2.9, 2.9, 0.045, 0.055, -11.52, -11.51, WARM, "Neon", soft)
for i = 0, 5 do
	local x = -2.95 + i * 0.983
	span("WallBaseDoor", x + 0.01, x + 0.973, 0.08, 0.51, -11.5, -11.488, hex("#2B3138"), nil, soft)
	if i % 2 == 0 then for k = 0, 6 do span("BaseVent", x + 0.12, x + 0.86, 0.17 + k * 0.04, 0.185 + k * 0.04, -11.488, -11.484, hex("#0E1013"), nil, soft) end end
	span("BaseGrip", x + 0.4, x + 0.58, 0.485, 0.497, -11.488, -11.475, STEEL, "Metal", soft)
end
kit.text(part("DigitalClock", { 0.74, 0.17, 0.04 }, 0, 2.81, -11.93, hex("#0B0D10"), nil, soft), { text = "09:41", face = "Back", color = hex("#FF5A5A"), pps = 110, size = 0.92 })

-- ================= desks =================
local function oldDesk(name, c, items)
	local g = group(name)
	local p = R.on(g, c)
	local solid = { collide = true, shadow = true }
	local top = hex("#A98258")
	p.box("Top", { 1.9, 0.04, 0.9 }, { 0, 0.735, 0 }, top, "Wood", solid)
	for _, s in { -1, 1 } do
		p.rod("TopEdge", { -0.95, 0.735, s * 0.45 }, { 0.95, 0.735, s * 0.45 }, 0.04, hex("#8E6B45"))
		p.rod("TopEdge", { s * 0.95, 0.735, -0.45 }, { s * 0.95, 0.735, 0.45 }, 0.04, hex("#8E6B45"))
		p.box("Leg", { 0.06, 0.68, 0.06 }, { s * 0.86, 0.36, -0.36 }, hex("#23272C"), "Metal")
		p.box("Leg", { 0.06, 0.68, 0.06 }, { s * 0.86, 0.36, 0.36 }, hex("#23272C"), "Metal")
		p.box("LegFoot", { 0.07, 0.04, 0.86 }, { s * 0.86, 0.02, 0 }, hex("#23272C"), "Metal")
		p.box("LegHead", { 0.05, 0.05, 0.8 }, { s * 0.86, 0.69, 0 }, hex("#23272C"), "Metal")
	end
	p.box("Modesty", { 1.68, 0.4, 0.018 }, { 0, 0.48, -0.36 }, hex("#54585D"), "Metal", solid)
	p.box("Drawers", { 0.4, 0.56, 0.62 }, { 0.6, 0.36, 0.02 }, hex("#5F6469"), "Metal", solid)
	for i, d in { { 0.17, 0.18 }, { 0.36, 0.18 }, { 0.54, 0.16 } } do
		p.box("DrawerFront", { 0.38, d[2], 0.014 }, { 0.6, d[1], 0.336 }, hex("#787D82"), nil)
		p.box("DrawerGrip", { 0.14, 0.012, 0.018 }, { 0.6, d[1] + d[2] / 2 - 0.03, 0.348 }, STEEL, "Metal")
		if i == 3 then p.cyl("DrawerLock", 0.018, 0.01, { 0.75, d[1], 0.342 }, STEEL, "Metal") end
	end
	p.box("CableTray", { 1.4, 0.07, 0.14 }, { -0.05, 0.64, -0.26 }, hex("#23272C"), "Metal")
	p.tube("Cable", { { -0.4, 0.64, -0.3 }, { -0.42, 0.4, -0.34 }, { -0.36, 0.15, -0.31 }, { -0.3, 0.01, -0.28 } }, 0.02, hex("#121416"))
	p.tube("Cable", { { -0.32, 0.64, -0.3 }, { -0.36, 0.42, -0.36 }, { -0.33, 0.14, -0.33 }, { -0.24, 0.01, -0.27 } }, 0.014, hex("#5E6873"))
	for i, s in { -1, 1 } do -- two older, thicker screens
		local q = p.at(s * 0.31, 1.06, -0.2, -s * 12)
		q.box("OldBezel", { 0.56, 0.38, 0.04 }, { 0, 0, 0 }, hex("#2B2F34"), nil, { shadow = true })
		q.box("OldTube", { 0.42, 0.26, 0.06 }, { 0, 0, -0.045 }, hex("#23262A"))
		q.box("OldNeck", { 0.07, 0.22, 0.03 }, { 0, -0.2, -0.05 }, hex("#23262A"))
		q.cyl("OldFoot", 0.24, 0.014, { 0, -0.298, -0.02 }, hex("#23262A"))
		q.box("OldLed", { 0.012, 0.005, 0.004 }, { 0.24, -0.178, 0.021 }, GREEN, "Neon")
		local scr = q.box("OldScreen", { 0.52, 0.325, 0.006 }, { 0, 0.01, 0.019 }, hex("#101720"))
		edesk.pages[if i == 1 then items.page else 2](edesk.screen(scr, "Back", 330))
	end
	local kb = p.box("Keyboard", { 0.44, 0.018, 0.14 }, { 0, 0.765, 0.2 }, hex("#1D2024"))
	local kg = edesk.face(kb, "Top", 180, hex("#1D2024"))
	for r = 0, 4 do for k = 0, 14 do edesk.box(kg, 0.015 + k * 0.065, 0.06 + r * 0.185, 0.054, 0.15, hex("#3D434B"), 0.15) end end
	p.box("MousePad", { 0.2, 0.004, 0.2 }, { 0.36, 0.757, 0.2 }, hex("#23272C"), "Fabric")
	p.box("Mouse", { 0.055, 0.024, 0.06 }, { 0.36, 0.77, 0.2 }, hex("#1D2024"))
	for _, s in { -1, 1 } do p.cyl("Mouse", 0.055, 0.024, { 0.36, 0.77, 0.2 + s * 0.028 }, hex("#1D2024")) end
	R.mug(c * kit.cf(-0.42, 0.755, 0.12, 40), g, items.mug)
	R.notebook(c * kit.cf(-0.68, 0.755, 0.2, 14), g, items.book)
	R.headset(c * kit.cf(0.74, 0.755, 0.05, -20), g)
	R.deskLamp(c * kit.cf(-0.82, 0.755, -0.22, 25), g, 0.9)
	R.towerLight(c * kit.cf(0.86, 0.755, -0.34), g, 1)
	for i, col in { hex("#FFE36B"), hex("#FF9FB5"), hex("#A8E6A1") } do p.at(-0.31, 1.06, -0.2, 12).box("StickyNote", { 0.06, 0.06, 0.003 }, { -0.2 + i * 0.075, -0.182, 0.023 }, col, nil, nil, { 0, 0, i * 4 - 8 }) end
	return p, g
end
local lc, rc = cf(-3.35, 0, -9.0, -16), cf(3.35, 0, -9.0, 16)
do
	local p, g = oldDesk("OldDeskLeft", lc, { page = 1, mug = RED, book = hex("#2F4B66") })
	R.plant(lc * kit.cf(0.62, 0.755, -0.3), g, { kind = "small", pot = kit.colors.white })
	p.box("LunchBox", { 0.2, 0.08, 0.14 }, { -0.62, 0.796, -0.12 }, hex("#5FB8A8"), nil, nil, { 8 })
	p.box("LunchLid", { 0.21, 0.014, 0.15 }, { -0.62, 0.842, -0.12 }, hex("#E9EEF0"), nil, nil, { 8 })
	R.bin(lc * kit.cf(-0.62, 0, 0.12), g, hex("#3B424B"))
	R.chair(lc * kit.cf(0.05, 0, 0.8, 22), g)
end
do
	local p, g = oldDesk("OldDeskRight", rc, { page = 4, mug = hex("#3B6FB5"), book = hex("#B5722C") })
	p.box("PaperTray", { 0.24, 0.012, 0.31 }, { 0.62, 0.765, -0.25 }, hex("#23272C"))
	p.box("PaperTray", { 0.24, 0.012, 0.31 }, { 0.62, 0.835, -0.25 }, hex("#23272C"))
	for _, s in { -1, 1 } do p.box("PaperTray", { 0.008, 0.1, 0.31 }, { 0.62 + s * 0.118, 0.8, -0.25 }, hex("#23272C")) end
	p.box("Paper", { 0.21, 0.03, 0.29 }, { 0.62, 0.79, -0.24 }, hex("#F3F1EA"))
	p.box("Paper", { 0.21, 0.014, 0.29 }, { 0.62, 0.85, -0.24 }, hex("#F3F1EA"), nil, nil, { 3 })
	p.box("Tissues", { 0.23, 0.07, 0.12 }, { -0.6, 0.79, -0.14 }, hex("#6E9FC4"), nil, nil, { -10 })
	p.box("Tissue", { 0.07, 0.07, 0.012 }, { -0.6, 0.85, -0.14 }, kit.colors.white, nil, nil, { 10, 12 })
	-- the duck
	local d = p.at(0.5, 0.755, 0.3, 25)
	d.ball("ToyDuck", 0.075, { 0, 0.037, 0 }, hex("#FFD23F"))
	d.ball("ToyDuckTail", 0.045, { 0, 0.045, -0.035 }, hex("#FFD23F"))
	d.ball("ToyDuckHead", 0.052, { 0, 0.09, 0.018 }, hex("#FFD23F"))
	d.box("ToyDuckBill", { 0.022, 0.008, 0.024 }, { 0, 0.086, 0.05 }, hex("#F08A24"))
	for _, s in { -1, 1 } do d.ball("ToyDuckEye", 0.009, { s * 0.014, 0.1, 0.04 }, hex("#121416")) end
	R.bin(rc * kit.cf(-0.62, 0, 0.12), g, hex("#3B424B"))
	R.chair(rc * kit.cf(-0.05, 0, 0.8, -18), g)
end

-- the empty middle place: the new desk, complete; the client hides and reveals the 7 models
local desk = edesk.build(cf(0, 0, -8.5), root, { name = "BuildDesk" })
for _, d in desk:GetDescendants() do
	if d.Name == "PortRadio" or d.Name == "PortPhone" then
		d:AddTag("Port")
		d:SetAttribute("Id", d.Name:sub(5))
	end
end
group("BuildPlace")
for _, s in { -1, 1 } do -- floor tape: "the desk goes here"
	span("Tape", s * 1.8 - 0.025, s * 1.8 + 0.025, 0.004, 0.009, -9.4, -7.1, AMBER, nil, soft)
	span("Tape", -1.825, 1.825, 0.004, 0.009, -8.25 + s * 1.15 - 0.025, -8.25 + s * 1.15 + 0.025, AMBER, nil, soft)
	for i = 0, 8, 2 do span("TapeStripe", s * 1.8 - 0.025, s * 1.8 + 0.025, 0.009, 0.0105, -9.3 + i * 0.255, -9.21 + i * 0.255, DARK, nil, soft) end
	for i = 0, 13, 2 do span("TapeStripe", -1.7 + i * 0.255, -1.61 + i * 0.255, 0.009, 0.0105, -8.25 + s * 1.15 - 0.025, -8.25 + s * 1.15 + 0.025, DARK, nil, soft) end
end
R.floorBox(cf(-0.35, 0, -8.35), here)
R.floorBox(cf(0.35, 0, -8.35), here)
R.chair(cf(1.2, 0, -5.9, 215), here, { color = hex("#454E58"), trim = RED })

-- sideboard below the oak window
group("Sideboard")
span("BoardBody", -4.93, -4.5, 0.08, 0.6, -7.9, -5.7, hex("#4B545E"))
span("BoardTop", -4.95, -4.47, 0.6, 0.63, -7.92, -5.68, hex("#A98258"), "Wood", soft)
span("BoardFoot", -4.9, -4.55, 0, 0.08, -7.85, -5.75, hex("#121416"), nil, soft)
for i = 0, 3 do
	span("BoardDoor", -4.5, -4.488, 0.095, 0.59, -7.89 + i * 0.55, -7.355 + i * 0.55, hex("#6A6F75"), nil, soft)
	span("BoardGrip", -4.488, -4.472, 0.5, 0.55, -7.45 + i * 0.55 - (i % 2) * 0.35, -7.435 + i * 0.55 - (i % 2) * 0.35, STEEL, "Metal", soft)
end
do -- printer, folders, plant
	local p = R.on(here, cf(-4.7, 0.63, -7.45, 90))
	p.box("Printer", { 0.42, 0.18, 0.36 }, { 0, 0.09, 0 }, hex("#D7DADD"), nil, { shadow = true })
	p.box("PrinterTop", { 0.42, 0.05, 0.3 }, { 0, 0.2, -0.03 }, hex("#3B424B"))
	p.box("PrinterSlot", { 0.3, 0.03, 0.01 }, { 0, 0.12, 0.18 }, hex("#121416"))
	p.box("PrinterPaper", { 0.21, 0.004, 0.16 }, { 0, 0.11, 0.24 }, hex("#F3F1EA"), nil, nil, { 0, 8 })
	p.box("PrinterPanel", { 0.12, 0.012, 0.06 }, { 0.12, 0.23, 0.08 }, hex("#1B3A52"), "Neon")
	local q = R.on(here, cf(-4.72, 0.63, -6.6, 90))
	for i = 0, 6 do
		q.box("Folder", { 0.06, 0.3, 0.27 }, { -0.22 + i * 0.066, 0.15, 0 }, ({ hex("#30577A"), hex("#30577A"), RED, hex("#4B545E"), hex("#4B545E"), hex("#C99A3A"), hex("#30577A") })[i + 1], nil, nil, { 0, 0, if i == 6 then -8 else 0 })
		q.box("FolderLabel", { 0.04, 0.12, 0.003 }, { -0.22 + i * 0.066, 0.19, 0.137 }, hex("#F3F1EA"), nil, nil, { 0, 0, if i == 6 then -8 else 0 })
	end
	R.plant(cf(-4.72, 0.63, -5.95), here, { kind = "small", pot = hex("#C4573F"), h = 0.4, seed = 19 })
end
R.coatRack(cf(-4.3, 0, -4.14, 180), here, 1.2, { hex("#2B3138"), hex("#7A2E33"), false, hex("#30577A") })
R.bin(cf(-3.75, 0, -4.4), here, hex("#4B545E"), 0.42)
R.plant(cf(-4.45, 0, -11.35), here, { h = 1.75, seed = 5, pot = hex("#4B545E") })
R.plant(cf(4.45, 0, -11.35), here, { h = 1.6, seed = 31, pot = hex("#4B545E") })
R.plant(cf(4.6, 0, -6.05), here, { kind = "snake", h = 1.15, pot = hex("#C9CDD1") })

-- test phone on a small cabinet between the desks
group("TestPhoneTable")
span("Cabinet", 1.98, 2.42, 0.06, 0.7, -6.95, -6.5, hex("#3B444E"))
span("CabinetFoot", 2.02, 2.38, 0, 0.06, -6.9, -6.55, hex("#121416"), nil, soft)
span("CabinetTop", 1.95, 2.45, 0.7, 0.735, -6.98, -6.47, hex("#A98258"), "Wood")
for i = 0, 1 do
	span("CabinetFront", 1.99, 2.41, 0.075 + i * 0.315, 0.38 + i * 0.315, -6.5, -6.488, hex("#4B545E"), nil, soft)
	span("CabinetGrip", 2.12, 2.28, 0.335 + i * 0.315, 0.348 + i * 0.315, -6.488, -6.47, STEEL, "Metal", soft)
end
local function phone(name, c, color)
	local m = kit.group(name, here)
	local function a2(n, s, x, y, z, col, mat, rx, e)
		local p = { name = n, size = s, cf = c * kit.cf(x, y, z, 0, rx), color = col, material = mat, parent = m }
		for k, v in e or {} do p[k] = v end
		return kit.part(p)
	end
	local b = a2("Body", { 0.3, 0.035, 0.23 }, 0, 0.045, 0, color, nil, 14)
	a2("Foot", { 0.26, 0.05, 0.1 }, 0, 0.025, -0.05, DARK, nil, 0, soft)
	a2("Cradle", { 0.075, 0.02, 0.21 }, -0.105, 0.066, 0, DARK, nil, 14, soft)
	local r = R.on(m, c * kit.cf(-0.105, 0.094, 0, 0, 14))
	r.box("Handset", { 0.042, 0.022, 0.15 }, { 0, 0.012, 0 }, hex("#1D2024"))
	for _, k in { -1, 1 } do r.cyl("HandsetEnd", 0.058, 0.03, { 0, 0.002, k * 0.082 }, hex("#1D2024")) end
	r.tube("Cord", { { 0, -0.03, 0.1 }, { -0.03, -0.075, 0.15 }, { 0.05, -0.085, 0.16 }, { 0.09, -0.06, 0.12 } }, 0.007, hex("#1D2024"))
	local s = a2("Display", { 0.15, 0.008, 0.065 }, 0.055, 0.079, -0.068, hex("#0E1013"), nil, 14, soft)
	edesk.txt(edesk.screen(s, "Top", 220, hex("#12303F")), 0.05, 0.2, 0.9, 0.6, "ready", hex("#9FE3FF"), "Center")
	local k = a2("Keys", { 0.15, 0.006, 0.105 }, 0.055, 0.056, 0.038, color, nil, 14, soft)
	local g = edesk.face(k, "Top", 200, color)
	for r1 = 0, 3 do for q = 0, 2 do edesk.box(g, 0.05 + q * 0.32, 0.04 + r1 * 0.245, 0.26, 0.2, hex("#F1F3F5"), 0.25) end end
	a2("RingLed", { 0.05, 0.006, 0.008 }, 0.055, 0.092, -0.108, GREEN, "Neon", 14, soft)
	m.PrimaryPart = b
	return m
end
phone("TestPhone", cf(2.2, 0.735, -6.72), RED)

-- ================= device shelf =================
-- built against x = 4.955, then turned to the wall beside the server room door
local SHELF = kit.cf(3.95, 0, -4.115, -90) * kit.cf(-4.955, 0, 6.9)
frame = SHELF
group("DeviceShelf")
span("ShelfSide", 4.5, 4.95, 0, 1.75, -7.68, -7.64, WOOD, "Wood")
span("ShelfSide", 4.5, 4.95, 0, 1.75, -6.16, -6.12, WOOD, "Wood")
for _, y in { 0.1, 0.55, 1.0, 1.73 } do span("ShelfBoard", 4.5, 4.95, y, y + 0.035, -7.66, -6.14, WOOD, "Wood") end
span("ShelfBack", 4.93, 4.955, 0.1, 1.75, -7.66, -6.14, hex("#B08D62"), "Wood")
kit.text(span("ShelfSign", 4.48, 4.5, 1.77, 1.93, -7.3, -6.5, RED, nil, soft), { text = "New devices", face = "Left", color = kit.colors.white, pps = 100, size = 0.75 })
for i, b in { { -7.35, 0.42, hex("#C79A63") }, { -6.85, 0.36, hex("#B98B54") }, { -6.42, 0.3, hex("#C79A63") } } do
	span("Carton", 4.55, 4.9, 0.135, 0.135 + b[2] - 0.05, b[1] - 0.2, b[1] + 0.2, b[3])
	span("CartonTape", 4.545, 4.905, 0.135, 0.138 + b[2] - 0.05, b[1] - 0.025, b[1] + 0.025, hex("#E8D3A8"), nil, soft)
end
for i = 0, 2 do pole("CableRing", 0.26, 0.05, 4.7, 0.612 + i * 0.05, -7.3, ({ BLUE, AMBER, hex("#444A52") })[i + 1]) end
span("ToolBox", 4.56, 4.88, 0.585, 0.78, -6.75, -6.3, RED)
span("ToolBoxGrip", 4.69, 4.75, 0.78, 0.83, -6.65, -6.4, DARK)
-- the two devices, front to the room (-X)
local radio = kit.group("Radio", root)
do
	local c = cf(4.7, 1.035, -7.2, 90)
	local function r(n, s, x, y, z, col, mat, e)
		local p = { name = n, size = s, cf = c * kit.cf(x, y, z), color = col, material = mat, parent = radio }
		for k, v in e or {} do p[k] = v end
		return kit.part(p)
	end
	radio.PrimaryPart = r("Body", { 0.46, 0.2, 0.28 }, 0, 0.11, 0, hex("#30363D"))
	local d = r("Display", { 0.2, 0.09, 0.01 }, -0.08, 0.14, -0.143, hex("#0E2233"), nil, soft)
	edesk.txt(edesk.screen(d, "Front", 160, hex("#0E2233")), 0.05, 0.15, 0.9, 0.7, "Radio 1", BLUE, "Center")
	r("Knob", { 0.03, 0.07, 0.07 }, 0.12, 0.12, -0.15, STEEL, "Metal", { shape = "Cylinder" }).CFrame = c * kit.cf(0.13, 0.12, -0.15, 90)
	r("Stripe", { 0.46, 0.02, 0.01 }, 0, 0.045, -0.142, BLUE, nil, soft)
	r("Antenna", { 0.02, 0.42, 0.02 }, 0.19, 0.4, 0.08, DARK)
	r("Mic", { 0.09, 0.13, 0.05 }, -0.31, 0.075, -0.05, DARK)
	r("Plug", { 0.075, 0.035, 0.075 }, -0.31, 0.02, -0.15, BLUE)
end
local shelfPhone = phone("Phone", cf(4.7, 1.035, -6.5, -90), hex("#E9EBEE"))
shelfPhone.Parent = root
kit.part({ name = "Plug", size = { 0.075, 0.035, 0.075 }, cf = cf(4.58, 1.055, -6.28), color = AMBER, parent = shelfPhone })

frame = CFrame.new()

-- ================= server room (Serverraum) =================
-- x 5.1 .. 9, z -9.1 .. -4.1. Everything here is invented and generic.
group("ServerRoom")
local RACK, GEAR, YELLOW = hex("#24282E"), hex("#3A4149"), hex("#F2C230")
local CABLES = { -- id, color, text on the port
	{ "Uplink", hex("#E4003B"), "UPLINK" }, { "Desk", hex("#3FD58A"), "DESK" }, { "Radio", BLUE, "RADIO" },
	{ "Phone", AMBER, "PHONE" }, { "VideoWall", hex("#B57BFF"), "WALL" },
}
-- floor tiles: joints, and vent tiles in front of the racks
for x = 0, 5 do if 5.4 + x * 0.6 < 7.9 then span("Joint", 5.394 + x * 0.6, 5.406 + x * 0.6, 0, 0.003, -9.1, if x == 1 or x == 2 then PIT.z0 else -4.1, hex("#8A9097"), nil, soft) end end
for x = 1, 2 do span("Joint", 5.394 + x * 0.6, 5.406 + x * 0.6, 0, 0.003, PIT.z1, -4.1, hex("#8A9097"), nil, soft) end
for z = 0, 7 do
	local at0 = -8.9 + z * 0.6
	if at0 > PIT.z0 - 0.01 and at0 < PIT.z1 + 0.01 then
		span("Joint", 5.1, PIT.x0, 0, 0.003, at0 - 0.006, at0 + 0.006, hex("#8A9097"), nil, soft)
		span("Joint", PIT.x1, 9, 0, 0.003, at0 - 0.006, at0 + 0.006, hex("#8A9097"), nil, soft)
	else
		span("Joint", 5.1, 9, 0, 0.003, at0 - 0.006, at0 + 0.006, hex("#8A9097"), nil, soft)
	end
end
for _, z in { -8.9, -7.7, -6.5 } do
	local g = edesk.face(span("VentTile", 7.22, 7.78, 0, 0.006, z + 0.02, z + 0.58, hex("#A3A9AF"), "Metal", soft), "Top", 90, hex("#9AA1A8"))
	for a1 = 0, 15 do for b1 = 0, 3 do edesk.box(g, 0.06 + b1 * 0.225, 0.05 + a1 * 0.0575, 0.2, 0.03, hex("#20252A"), 0.5) end end
	for _, q in { { 0.02, 0.02 }, { 0.955, 0.02 }, { 0.02, 0.955 }, { 0.955, 0.955 } } do edesk.box(g, q[1], q[2], 0.025, 0.025, hex("#5C636A"), 0.5) end
end

-- the open floor tile: a shallow pit with cables, a rail around it, and a clear block so nobody falls in
span("PitFloor", PIT.x0 - 0.1, PIT.x1 + 0.1, -0.5, -0.4, PIT.z0 - 0.1, PIT.z1 + 0.1, hex("#6A6F75"), "Concrete")
for _, k in { 0, 1 } do -- concrete lining, so no soil shows
	local x, z = if k == 0 then PIT.x0 else PIT.x1 - 0.02, if k == 0 then PIT.z0 else PIT.z1 - 0.02
	span("PitWall", x, x + 0.02, -0.4, -0.001, PIT.z0, PIT.z1, hex("#7B8087"), "Concrete", soft)
	span("PitWall", PIT.x0, PIT.x1, -0.4, -0.001, z, z + 0.02, hex("#7B8087"), "Concrete", soft)
end
for i, c in { RED, BLUE, AMBER, GREEN, hex("#D7DBE0"), BLUE } do
	at("PitCable", { 0.6, 0.045, 0.045 }, cf(6.3, -0.25 + (i % 2) * 0.03, -7.66 + i * 0.075), c, nil, { shape = "Cylinder", collide = false, shadow = false })
end
at("PitCable", { 0.6, 0.06, 0.06 }, cf(6.45, -0.165, -7.4, 90), hex("#2A2E34"), nil, { shape = "Cylinder", collide = false, shadow = false })
for _, x in { PIT.x0 + 0.03, PIT.x1 - 0.03 } do for _, z in { PIT.z0 + 0.03, PIT.z1 - 0.03 } do pole("PitFoot", 0.05, 0.38, x, -0.21, z, STEEL, "Metal", soft) end end
span("PitEdge", PIT.x0 - 0.04, PIT.x1 + 0.04, 0, 0.012, PIT.z0 - 0.04, PIT.z0, YELLOW, nil, soft)
span("PitEdge", PIT.x0 - 0.04, PIT.x1 + 0.04, 0, 0.012, PIT.z1, PIT.z1 + 0.04, YELLOW, nil, soft)
span("PitEdge", PIT.x0 - 0.04, PIT.x0, 0, 0.012, PIT.z0, PIT.z1, YELLOW, nil, soft)
span("PitEdge", PIT.x1, PIT.x1 + 0.04, 0, 0.012, PIT.z0, PIT.z1, YELLOW, nil, soft)
local ax0, ax1, az0, az1 = PIT.x0 - 0.09, PIT.x1 + 0.09, PIT.z0 - 0.09, PIT.z1 + 0.09
for _, x in { ax0, ax1 } do for _, z in { az0, az1 } do
	pole("RailPost", 0.035, 0.72, x, 0.36, z, YELLOW, nil, soft)
	pole("RailFoot", 0.14, 0.02, x, 0.012, z, DARK, nil, soft)
end end
for i = 0, 4 do -- red and white barrier tape
	local w = (ax1 - ax0) / 5
	local c = if i % 2 == 0 then RED else kit.colors.white
	for _, z in { az0, az1 } do span("RailTape", ax0 + i * w, ax0 + (i + 1) * w, 0.6, 0.67, z - 0.005, z + 0.005, c, nil, soft) end
	for _, x in { ax0, ax1 } do span("RailTape", x - 0.005, x + 0.005, 0.6, 0.67, az0 + i * w, az0 + (i + 1) * w, c, nil, soft) end
end
span("PitBlock", ax0, ax1, 0, H, az0, az1, kit.colors.white, nil, { transparency = 1, shadow = false }).CanQuery = false
at("LiftedTile", { 0.04, 0.58, 0.58 }, cf(5.24, 0.29, -6.45, 0, 0, 11), hex("#B9BEC3"))
at("LiftedTileBack", { 0.012, 0.52, 0.52 }, cf(5.268, 0.285, -6.45, 0, 0, 11), STEEL, "Metal", soft)

-- ---------- racks: front looks to -X, depth x 7.9 .. 8.85, 0.8 m wide ----------
local RX, RX1, RW = 7.9, 8.85, 0.8
local function gear(kind, z, y, h, seed) -- one unit: body, painted face, steel ears, real lamps (LedBlink)
	local tone = if kind == "Server" or kind == "Storage" then hex("#2B3138") else hex("#363D45")
	local p = span(kind, RX + 0.09, RX1 - 0.1, y, y + h, z - 0.32, z + 0.32, tone, "Metal", { shadow = false })
	local g = edesk.face(p, "Left", 150, tone)
	local b, k, ink = edesk.box, edesk.screenColors, hex("#0E1114")
	-- a lamp at u, v (0..1 of the face); Rate = blinks per second, 0 = steady
	local n = 0
	local function led(u, v, color, rate, w)
		n += 1
		local d = here
		local l = span("LedBlink", RX + 0.084, RX + 0.091, 0, 1, 0, 1, color, "Neon", soft)
		l.Size = kit.v(0.007, 0.007, w or 0.009)
		l.CFrame = cf(RX + 0.0875, y + h * (1 - v), z - 0.32 + 0.64 * u)
		l:SetAttribute("Rate", rate)
		l.Parent = d
	end
	local function rate(i) return ({ 0, 1.5, 3, 0.8, 5, 2.2, 0, 4 })[(i * 3 + seed * 5) % 8 + 1] end
	b(g, 0, 0, 1, 0.04, hex("#59626C"))
	b(g, 0, 0.955, 1, 0.045, ink)
	if kind == "Server" then
		for r1 = 0, 1 do for i = 0, 4 do -- small drives with a grip
			local x, y1 = 0.035 + i * 0.118, 0.12 + r1 * 0.4
			b(g, x, y1, 0.11, 0.36, hex("#15191D"), 0.06)
			b(g, x + 0.008, y1 + 0.06, 0.012, 0.24, hex("#59626C"))
			for q = 0, 5 do b(g, x + 0.03 + q * 0.012, y1 + 0.09, 0.006, 0.18, hex("#2F363D")) end
		end end
		for i = 0, 13 do b(g, 0.64 + i * 0.0165, 0.16, 0.009, 0.62, ink, 0.5) end
		b(g, 0.885, 0.2, 0.075, 0.24, hex("#D7DBE0"), 0.1)
		edesk.txt(g, 0.89, 0.23, 0.065, 0.17, string.format("S%02d", seed), hex("#1D2024"), "Center")
		led(0.9, 0.62, GREEN, 0); led(0.922, 0.62, BLUE, rate(1)); led(0.944, 0.62, if seed % 5 == 0 then AMBER else GREEN, rate(2))
		for i = 0, 4 do if (i + seed) % 2 == 0 then led(0.13 + i * 0.118, 0.44, GREEN, rate(i + 3)) end end
	elseif kind == "Storage" then
		for r1 = 0, 2 do for i = 0, 3 do -- twelve big drives
			local x, y1 = 0.035 + i * 0.234, 0.07 + r1 * 0.296
			b(g, x, y1, 0.227, 0.275, hex("#171B1F"), 0.05)
			for q = 0, 13 do b(g, x + 0.05 + q * 0.0115, y1 + 0.05, 0.0055, 0.175, hex("#2F363D")) end
			b(g, x + 0.012, y1 + 0.05, 0.022, 0.175, hex("#59626C"), 0.2)
			led(x + 0.216, r1 * 0.296 + 0.12, if (i * 3 + r1 + seed) % 9 == 0 then AMBER else BLUE, rate(i + r1 * 4))
		end end
	elseif kind == "Switch" then
		b(g, 0.02, 0.18, 0.09, 0.64, hex("#1D2227"))
		edesk.txt(g, 0.027, 0.3, 0.076, 0.36, "24P", hex("#9FB2C6"), "Center")
		for r1 = 0, 1 do for i = 0, 11 do
			b(g, 0.13 + i * 0.069, 0.16 + r1 * 0.39, 0.058, 0.3, hex("#A9AFB7"), 0.06)
			b(g, 0.136 + i * 0.069, 0.2 + r1 * 0.39, 0.046, 0.22, ink)
			if (i + r1) % 2 == 0 then led(0.147 + i * 0.069, if r1 == 0 then 0.1 else 0.92, if (i * 5 + r1 * 3 + seed) % 6 == 0 then AMBER else GREEN, rate(i + r1)) end
		end end
	elseif kind == "PatchPanel" then
		for i = 0, 11 do
			b(g, 0.04 + i * 0.078, 0.1, 0.066, 0.24, hex("#E4E7EA"))
			edesk.txt(g, 0.044 + i * 0.078, 0.12, 0.058, 0.2, string.format("%02d", i + 1), hex("#1D2024"), "Center")
			b(g, 0.046 + i * 0.078, 0.42, 0.054, 0.46, hex("#7C848D"), 0.06)
			b(g, 0.051 + i * 0.078, 0.48, 0.044, 0.34, ink)
		end
	else -- Blank with vents
		for r1 = 0, 1 do for i = 0, 21 do b(g, 0.08 + i * 0.0385, 0.18 + r1 * 0.34, 0.022, 0.26, hex("#15191D"), 0.4) end end
	end
	for _, u in { 0.004, 0.982 } do b(g, u, 0.16, 0.013, 0.68, hex("#A9AFB7"), 0.4) end
	return p
end
-- short curved cables from a patch panel down to the switch below it (closed racks)
local function loops(z, yTop, yBottom, colors)
	for i, c in colors do
		local a, b = z - 0.27 + (i - 1) * 0.54 / (#colors - 1), z - 0.24 + (i - 1) * 0.5 / (#colors - 1)
		local p = R.on(here, cf(0, 0, 0))
		p.tube("PatchLoop", { { RX + 0.09, yTop, a }, { RX + 0.05, yTop - 0.015, a }, { RX + 0.042, (yTop + yBottom) / 2, (a + b) / 2 }, { RX + 0.05, yBottom + 0.015, b }, { RX + 0.09, yBottom, b } }, 0.011, c, nil, 1)
	end
end
local W2 = hex("#D7DBE0")
span("AccentWall", 8.97, 9, 0, H, -9.1, -4.1, hex("#8FA0AF"), nil, soft)
span("Skirting", 8.94, 8.97, 0, 0.1, -9.1, -4.1, DARK, nil, soft)
span("Skirting", 5.1, 9, 0, 0.1, -4.13, -4.1, DARK, nil, soft)
span("Skirting", 6.35, 9, 0, 0.1, -9.1, -9.07, DARK, nil, soft)
span("Skirting", 5.1, 5.13, 0, 0.1, -9.1, -5.65, DARK, nil, soft)
local LAYOUT = {
	{ { "PatchPanel", 1.84, 0.1 }, { "Switch", 1.68, 0.12 }, { "Blank", 1.55, 0.09 }, { "Server", 1.37, 0.15 }, { "Server", 1.2, 0.15 }, { "Server", 1.03, 0.15 }, { "Server", 0.86, 0.15 }, { "Storage", 0.54, 0.29 }, { "Storage", 0.22, 0.29 } },
	{ { "Switch", 1.82, 0.12 }, { "Server", 1.64, 0.15 }, { "Server", 1.47, 0.15 }, { "Storage", 1.15, 0.29 }, { "Storage", 0.83, 0.29 }, { "Blank", 0.7, 0.1 }, { "Server", 0.52, 0.15 }, { "Server", 0.35, 0.15 }, { "Blank", 0.2, 0.12 } },
	{ { "Blank", 1.84, 0.1 }, { "Server", 0.97, 0.15 }, { "Server", 0.8, 0.15 }, { "Storage", 0.48, 0.29 }, { "Blank", 0.2, 0.25 } },
	{ { "PatchPanel", 1.84, 0.1 }, { "Switch", 1.68, 0.12 }, { "PatchPanel", 1.5, 0.1 }, { "Switch", 1.34, 0.12 }, { "Blank", 1.2, 0.1 }, { "Server", 1.02, 0.15 }, { "Server", 0.85, 0.15 }, { "Server", 0.68, 0.15 }, { "Storage", 0.36, 0.29 }, { "Blank", 0.2, 0.13 } },
}
local serverRoom = here
for i, units in LAYOUT do
	local open = i == 3
	local z = -9.4 + i * RW
	here = kit.group(if open then "ServerRackModel" else "Rack" .. i, serverRoom)
	span("Plinth", RX + 0.03, RX1, 0, 0.12, z - 0.39, z + 0.39, hex("#15181C"))
	span("RackTop", RX, RX1, 2.02, 2.1, z - 0.395, z + 0.395, RACK, "Metal")
	span("RackFloor", RX, RX1, 0.12, 0.18, z - 0.395, z + 0.395, RACK, "Metal")
	span("RackBack", RX1 - 0.03, RX1, 0.18, 2.02, z - 0.395, z + 0.395, RACK, "Metal")
	for _, k in { -1, 1 } do
		span("RackSide", RX, RX1 - 0.03, 0.18, 2.02, z + k * 0.38 - 0.015, z + k * 0.38 + 0.015, RACK, "Metal")
		span("MountRail", RX + 0.07, RX + 0.1, 0.18, 2.02, z + k * 0.345 - 0.02, z + k * 0.345 + 0.02, STEEL, "Metal", soft)
	end
	for u, unit in units do gear(unit[1], z, unit[2], unit[3], u + i) end
	-- header plate and status light
	kit.text(span("RackPlate", RX - 0.012, RX, 2.03, 2.09, z - 0.1, z + 0.1, kit.colors.white, nil, soft), { text = "RACK " .. i, face = "Left", pps = 150, size = 0.95 })
	span("StatusLight", RX - 0.012, RX, 2.045, 2.075, z + 0.2, z + 0.34, if open then AMBER else GREEN, "Neon", soft)
	-- soft bundle from the tray into the roof
	do
		local p = R.on(here, cf(0, 0, 0))
		span("RackInlet", 8.24, 8.56, 2.1, 2.112, z - 0.15, z + 0.15, hex("#0E1114"), nil, soft)
		for k = 1, 7 do
			local c = ({ BLUE, W2, if open then RED else AMBER, BLUE, hex("#4B545E"), W2, GREEN, BLUE, hex("#B57BFF") })[k]
			local a, b = (k - 4) * 0.034, ((k * 4) % 7 - 3) * 0.028
			p.tube("RackDrop", { { 8.4 + b * 1.2, 2.6, z + 0.26 + a }, { 8.4 + b, 2.52, z + 0.12 + a }, { 8.4 + b, 2.34, z + a * 0.7 + 0.02 }, { 8.4 + b, 2.1, z + a * 0.6 } }, 0.027, c, nil, 2)
		end
		for _, y in { 2.2, 2.4 } do span("CableTie", 8.3, 8.5, y, y + 0.018, z - 0.1 + (y - 2.2) * 0.25, z + 0.12 + (y - 2.2) * 0.3, DARK, nil, soft) end
	end
	-- cold light line below the front
	span("RackGlow", RX - 0.004, RX + 0.004, 0.128, 0.14, z - 0.38, z + 0.38, hex("#8FC4FF"), "Neon", soft)
	-- door: fine perforated steel in a frame, hinge at the -Z edge
	local hinge = cf(RX - 0.005, 0, z - 0.39, if open then -160 else 0)
	local function d(n, y0, y1, z0, z1, color, material, e)
		local p = { name = n, size = { 0.025, y1 - y0, z1 - z0 }, cf = hinge * kit.cf(-0.015, (y0 + y1) / 2, (z0 + z1) / 2), color = color, material = material, collide = false, shadow = false, parent = here }
		for key, v in e or {} do p[key] = v end
		return kit.part(p)
	end
	do
		local mesh = d("DoorMesh", 0.2, 1.96, 0.05, 0.73, hex("#15181C"), "Metal", { transparency = 0.8 })
		for _, side in { "Left" } do
			local g = edesk.face(mesh, side, 120, false)
			for q = 0, 33 do edesk.box(g, q / 34, 0, 0.0065, 1, hex("#15181C")) end
			for q = 0, 87 do edesk.box(g, 0, q / 88, 1, 0.0026, hex("#15181C")) end
		end
		d("DoorBar", 0.2, 1.96, 0.375, 0.405, RACK, "Metal")
		d("DoorHinge", 0.3, 0.42, -0.012, 0.012, STEEL, "Metal")
		d("DoorHinge", 1.74, 1.86, -0.012, 0.012, STEEL, "Metal")
	end
	d("DoorFrame", 0.14, 0.2, 0, 0.78, RACK, "Metal")
	d("DoorFrame", 1.96, 2.02, 0, 0.78, RACK, "Metal")
	d("DoorFrame", 0.2, 1.96, 0, 0.05, RACK, "Metal")
	d("DoorFrame", 0.2, 1.96, 0.73, 0.78, RACK, "Metal")
	d("DoorGrip", 0.98, 1.16, 0.74, 0.77, STEEL, "Metal", { size = { 0.06, 0.18, 0.025 } })
	d("DoorLock", 1.05, 1.09, 0.742, 0.768, RED, nil, { size = { 0.066, 0.03, 0.02 } })
end
loops(-8.6, 1.88, 1.74, { BLUE, BLUE, W2, AMBER, W2, BLUE, GREEN, W2 })
loops(-6.2, 1.88, 1.74, { W2, AMBER, W2, BLUE, BLUE, W2, RED, BLUE })
loops(-6.2, 1.54, 1.4, { BLUE, W2, W2, GREEN, AMBER, W2, BLUE, BLUE })

-- the open rack: big patch panel on top, switch below, five patch cables between them
do
	local z = -7.0
	here = serverRoom:FindFirstChild("ServerRackModel")
	local PX = RX + 0.09
	local top = span("MainPatchPanel", PX, RX1 - 0.1, 1.64, 1.81, z - 0.32, z + 0.32, GEAR)
	local low = span("MainSwitch", PX, RX1 - 0.1, 1.16, 1.33, z - 0.32, z + 0.32, GEAR)
	local mid = span("CableGuide", PX + 0.03, RX1 - 0.1, 1.35, 1.62, z - 0.32, z + 0.32, hex("#1B1F24"))
	local gm = edesk.face(mid, "Left", 70, hex("#1B1F24"))
	for i = 0, 15 do edesk.box(gm, 0.03 + i * 0.06, 0.12, 0.03, 0.76, hex("#2B3138"), 0.4) end
	local gt, gl = edesk.face(top, "Left", 200, hex("#363D45")), edesk.face(low, "Left", 200, hex("#363D45"))
	for i, c in CABLES do
		local u = 0.02 + (i - 1) * 0.194
		edesk.box(gt, u, 0.06, 0.184, 0.34, kit.colors.white)
		edesk.txt(gt, u + 0.008, 0.08, 0.168, 0.3, c[3], hex("#1A1D21"), "Center")
		edesk.box(gt, u + 0.047, 0.48, 0.09, 0.42, hex("#0E1013"))
		edesk.box(gl, u + 0.047, 0.1, 0.09, 0.42, hex("#0E1013"))
		edesk.box(gl, u + 0.03, 0.68, 0.124, 0.18, c[2], 0.3)
		-- the cable: a slack curve. The middle piece has the id as name, everything else is a child of it
		local pz = z - 0.32 + 0.64 * (u + 0.092)
		local lean = (3 - i) * 0.02
		local main = at("Cable_" .. c[1], { 0.05, 0.022, 0.022 }, cf(PX - 0.13, 1.485, pz + lean, 0, 0, 90), c[2], nil, { shape = "Cylinder", collide = false, shadow = false })
		local p = R.on(main, cf(0, 0, 0))
		p.tube("CableCurve", { { PX - 0.03, 1.69, pz }, { PX - 0.085, 1.675, pz + lean * 0.2 }, { PX - 0.122, 1.59, pz + lean * 0.8 }, { PX - 0.13, 1.485, pz + lean }, { PX - 0.122, 1.38, pz + lean * 0.8 }, { PX - 0.085, 1.295, pz + lean * 0.2 }, { PX - 0.03, 1.28, pz } }, 0.022, c[2], nil, 3)
		for _, y in { 1.69, 1.28 } do
			p.box("Plug", { 0.045, 0.042, 0.042 }, { PX - 0.02, y, pz }, hex("#E4E7EA"))
			p.box("PlugBoot", { 0.03, 0.03, 0.03 }, { PX - 0.052, y, pz }, c[2])
			p.box("PlugClip", { 0.03, 0.008, 0.016 }, { PX - 0.024, y + 0.025, pz }, hex("#BFC5CB"))
		end
	end
	for k, c in { BLUE, W2, AMBER, GREEN } do -- vertical bundle at the side of the rack
		pole("SideBundle", 0.022, 1.1, RX + 0.035, 1.45, z + 0.315 + (k % 2) * 0.022, c, nil, soft)
	end
	for _, y in { 1.1, 1.5, 1.88 } do span("CableTie", RX + 0.018, RX + 0.052, y, y + 0.02, z + 0.3, z + 0.355, DARK, nil, soft) end
end
here = serverRoom

-- ---------- cable trays under the ceiling ----------
local TY = 2.56
local function tray(axis, a0, a1, c, y, colors)
	local function bar(n, b0, b1, c0, c1, y0, y1, color, material)
		if axis == "x" then return span(n, b0, b1, y0, y1, c0, c1, color, material, soft) end
		return span(n, c0, c1, y0, y1, b0, b1, color, material, soft)
	end
	bar("TrayRail", a0, a1, c - 0.18, c - 0.16, y, y + 0.09, STEEL, "Metal")
	bar("TrayRail", a0, a1, c + 0.16, c + 0.18, y, y + 0.09, STEEL, "Metal")
	local n = math.max(2, math.floor((a1 - a0) / 0.25))
	for i = 0, n do local q = a0 + 0.02 + (a1 - a0 - 0.04) * i / n; bar("TrayRung", q - 0.015, q + 0.015, c - 0.16, c + 0.16, y, y + 0.02, STEEL, "Metal") end
	for i, col in colors do
		local q = c - 0.13 + (i - 1) * 0.26 / (#colors - 1)
		bar("TrayCable", a0, a1, q - 0.014, q + 0.014, y + 0.02, y + 0.048 + (i % 3) * 0.008, col)
	end
	for _, q in { a0 + 0.35, a1 - 0.35 } do for _, k in { -1, 1 } do bar("TrayHanger", q - 0.008, q + 0.008, c + k * 0.17 - 0.008, c + k * 0.17 + 0.008, y + 0.09, H, STEEL, "Metal") end end
end
tray("z", -9.05, -4.5, 8.4, TY, { BLUE, W2, AMBER, BLUE, GREEN, W2, hex("#4B545E"), BLUE })
tray("x", 5.1, 8.22, -7.6, TY, { RED, GREEN, BLUE, AMBER, hex("#B57BFF") })
for k, c in { AMBER, W2, DARK } do pole("UPSDrop", 0.045, 1.45, 8.4, 1.875, -4.72 + k * 0.065, c, nil, soft) end
-- through the wall, then along the control room wall to the video wall
for _, x in { 4.985, 5.115 } do
	span("WallSleeve", x - 0.015, x + 0.015, TY - 0.05, TY - 0.02, -7.83, -7.37, DARK, nil, soft)
	span("WallSleeve", x - 0.015, x + 0.015, TY + 0.13, TY + 0.16, -7.83, -7.37, DARK, nil, soft)
	for _, k in { -1, 1 } do span("WallSleeve", x - 0.015, x + 0.015, TY - 0.05, TY + 0.16, -7.6 + k * 0.215 - 0.015, -7.6 + k * 0.215 + 0.015, DARK, nil, soft) end
end

-- ---------- air conditioner, UPS, extinguisher ----------
span("Aircon", 6.3, 7.4, 0.06, 1.95, -4.68, -4.12, hex("#E6E8EA"))
span("AirconFoot", 6.34, 7.36, 0, 0.06, -4.64, -4.14, DARK)
do
	local g = edesk.face(span("AirconFront", 6.33, 7.37, 0.1, 1.92, -4.695, -4.68, hex("#E6E8EA"), nil, soft), "Front", 45, hex("#EEF0F1"))
	edesk.box(g, 0.495, 0, 0.01, 1, hex("#B9BEC4"))
	for i = 0, 9 do edesk.box(g, 0.06, 0.04 + i * 0.024, 0.88, 0.011, hex("#6B737C")) end
	for i = 0, 13 do edesk.box(g, 0.06, 0.56 + i * 0.028, 0.88, 0.013, hex("#8A9199")) end
	edesk.box(g, 0.1, 0.33, 0.3, 0.12, hex("#17392C"), 0.08)
	edesk.txt(g, 0.12, 0.345, 0.26, 0.09, "21 °C", hex("#7DF0B4"), "Center")
	edesk.txt(g, 0.56, 0.35, 0.34, 0.07, "Klima", hex("#5A626B"), "Center")
end
for _, x in { 7.1, 7.22 } do pole("CoolPipe", 0.06, H - 1.95, x, (H + 1.95) / 2, -4.3, if x < 7.2 then hex("#D98B5A") else kit.colors.white, nil, soft) end
span("UPS", 8.2, 8.85, 0.05, 1.15, -4.95, -4.2, hex("#30363D"))
span("UPSFoot", 8.24, 8.81, 0, 0.05, -4.91, -4.24, hex("#15181C"))
do
	local g = edesk.face(span("UPSFront", 8.185, 8.2, 0.08, 1.12, -4.92, -4.23, hex("#30363D"), nil, soft), "Left", 80, hex("#3A4149"))
	edesk.box(g, 0.12, 0.07, 0.76, 0.24, hex("#10202C"), 0.08)
	edesk.txt(g, 0.16, 0.09, 0.4, 0.1, "USV", BLUE)
	edesk.txt(g, 0.16, 0.19, 0.4, 0.09, "100 %", GREEN)
	for i = 0, 3 do edesk.box(g, 0.6 + i * 0.062, 0.13, 0.045, 0.12, GREEN) end
	for i = 0, 8 do edesk.box(g, 0.12, 0.42 + i * 0.055, 0.76, 0.025, hex("#1D2126")) end
end
pole("Extinguisher", 0.15, 0.5, 5.75, 0.75, -4.22, RED)
pole("ExtinguisherNeck", 0.05, 0.1, 5.75, 1.05, -4.22, DARK, nil, soft)
span("ExtinguisherGrip", 5.72, 5.9, 1.08, 1.11, -4.24, -4.2, DARK, nil, soft)

-- ---------- tool trolley at the storage wall ----------
do
	local x0, x1, z0, z1 = 6.65, 7.35, -9.02, -8.58
	for _, x in { x0 + 0.07, x1 - 0.07 } do for _, z in { z0 + 0.06, z1 - 0.06 } do at("Castor", { 0.04, 0.1, 0.1 }, cf(x, 0.05, z), hex("#17181A"), nil, { shape = "Cylinder" }) end end
	span("Trolley", x0, x1, 0.1, 0.78, z0, z1, RED)
	span("TrolleyTop", x0 - 0.02, x1 + 0.02, 0.78, 0.81, z0 - 0.02, z1 + 0.02, DARK)
	for i, y in { 0.14, 0.32, 0.5, 0.64 } do
		local h = if i < 3 then 0.16 else 0.12
		span("Drawer", x0 + 0.03, x1 - 0.03, y, y + h, z1, z1 + 0.012, hex("#F0264F"), nil, soft)
		span("DrawerGrip", x0 + 0.12, x1 - 0.12, y + h - 0.035, y + h - 0.015, z1 + 0.012, z1 + 0.03, STEEL, "Metal", soft)
	end
	at("PushBar", { 0.4, 0.03, 0.03 }, cf(x1 + 0.07, 0.72, (z0 + z1) / 2, 90), STEEL, "Metal", { shape = "Cylinder", collide = false })
	at("Screwdriver", { 0.12, 0.03, 0.03 }, cf(6.8, 0.826, -8.72, 20), AMBER, nil, { shape = "Cylinder", collide = false })
	at("ScrewdriverTip", { 0.12, 0.012, 0.012 }, cf(6.8, 0.826, -8.72, 20) * kit.cf(0.12, 0, 0), STEEL, "Metal", { shape = "Cylinder", collide = false })
	span("Tester", 7.0, 7.1, 0.81, 0.85, -8.82, -8.65, YELLOW, nil, soft)
	edesk.txt(edesk.screen(span("TesterScreen", 7.015, 7.085, 0.85, 0.853, -8.81, -8.75, DARK, nil, soft), "Top", 200, hex("#17392C")), 0.05, 0.1, 0.9, 0.8, "OK", GREEN, "Center")
	for i, c in { BLUE, W2 } do pole("CableCoil", 0.2, 0.035, 7.23, 0.83 + (i - 1) * 0.036, -8.84, c, nil, soft); pole("CableCoilHole", 0.1, 0.002, 7.23, 0.849 + (i - 1) * 0.036, -8.84, DARK, nil, soft) end
end

-- ---------- wall shelf under the window with the label printer ----------
span("WorkShelf", 5.1, 5.48, 0.82, 0.86, -8.65, -7.35, WOOD, "Wood")
for _, z in { -8.5, -7.5 } do span("WorkShelfArm", 5.1, 5.42, 0.74, 0.82, z - 0.02, z + 0.02, DARK, "Metal", soft) end
span("LabelPrinter", 5.16, 5.4, 0.86, 1.02, -8.1, -7.84, hex("#E6E8EA"))
span("LabelPrinterLid", 5.17, 5.32, 1.02, 1.045, -8.09, -7.85, hex("#59616B"), nil, soft)
span("LabelPrinterSlot", 5.4, 5.405, 0.9, 0.925, -8.06, -7.88, DARK, nil, soft)
kit.text(span("Label", 5.4, 5.47, 0.905, 0.91, -8.05, -7.89, kit.colors.white, nil, soft), { text = "RACK 3", face = "Top", pps = 150 })
span("LabelPrinterLight", 5.4, 5.406, 0.97, 0.985, -7.9, -7.87, GREEN, "Neon", soft)
for i, c in { YELLOW, kit.colors.white } do at("LabelRoll", { 0.06, 0.1, 0.1 }, cf(5.28, 0.91, -7.74 + i * 0.09, 90), c, nil, { shape = "Cylinder", collide = false, shadow = false }) end
span("Clipboard", 5.2, 5.42, 0.86, 0.872, -8.55, -8.25, hex("#8A5A3A"), nil, soft)
span("ClipboardPaper", 5.215, 5.405, 0.872, 0.876, -8.52, -8.28, kit.colors.white, nil, soft)

-- ---------- hook with ear protection between door and window ----------
do
	local x, z = 5.17, -5.75
	kit.text(span("EarSign", 5.1, 5.112, 1.78, 1.96, z - 0.13, z + 0.13, hex("#2566B0"), nil, soft), { text = "LOUD! Ears on", face = "Right", color = kit.colors.white, pps = 150, size = 0.9 })
	span("HookPlate", 5.1, 5.115, 1.62, 1.72, z - 0.04, z + 0.04, STEEL, "Metal", soft)
	span("Hook", 5.115, 5.22, 1.655, 1.675, z - 0.012, z + 0.012, STEEL, "Metal", soft)
	span("EarBand", x - 0.015, x + 0.015, 1.675, 1.695, z - 0.07, z + 0.07, DARK, nil, soft)
	for _, k in { -1, 1 } do
		at("EarBand", { 0.03, 0.14, 0.018 }, cf(x, 1.62, z + k * 0.083, 0, -k * 12), DARK, nil, soft)
		at("EarCup", { 0.05, 0.12, 0.12 }, cf(x, 1.51, z + k * 0.085, 90), YELLOW, nil, { shape = "Cylinder", collide = false, shadow = false })
		at("EarPad", { 0.03, 0.1, 0.1 }, cf(x, 1.51, z + k * 0.05, 90), DARK, nil, { shape = "Cylinder", collide = false, shadow = false })
	end
end



group("Storage")
span("StorageShelf", 6.6, 8.9, 0.9, 0.95, -11.9, -11.3, STEEL, "Metal")
span("StorageShelf", 6.6, 8.9, 1.8, 1.85, -11.9, -11.3, STEEL, "Metal")
for _, x in { 6.62, 8.88 } do span("StorageSide", x - 0.02, x + 0.02, 0, 1.95, -11.9, -11.3, STEEL, "Metal") end
for i, b in { { 7.0, 0 }, { 7.7, 0.95 }, { 8.4, 1.85 }, { 7.1, 1.85 }, { 8.3, 0 } } do span("Carton", b[1] - 0.28, b[1] + 0.28, b[2], b[2] + 0.42, -11.85, -11.38, if i % 2 == 0 then hex("#B98B54") else hex("#C79A63")) end


-- ================= lobby, kitchen, meeting room =================
group("Lobby")
do
	local g = here
	local tile = { hex("#A9A8A4"), hex("#B0AFAB"), hex("#A4A3A0"), hex("#ADACA7") }
	local p, rnd = R.on(g, cf(0, 0, 0)), R.random(41)
	for i = 0, 9 do for j = 0, 4 do p.box("FloorTile", { 0.812, 0.006, 0.792 }, { -5 + 0.82 * (i + 0.5), 0.001, -4 + 0.8 * (j + 0.5) }, tile[math.floor(rnd() * 4) + 1], "Marble") end end
	span("Mat", -0.85, 0.85, 0, 0.012, -1.25, -0.15, hex("#2B2F34"), "Fabric", soft)
	for i = 0, 10 do span("MatLine", -0.82, 0.82, 0.012, 0.0145, -1.2 + i * 0.1, -1.185 + i * 0.1, hex("#4B5159"), nil, soft) end
	-- oak slats with the glowing name, bench below
	R.slats(cf(3.14, 0, 0, 180), g, 1.78, 3.1, { seed = 77 })
	span("NameBoard", 1.5, 3.0, 1.62, 2.12, -0.09, -0.06, hex("#23282E"), "Metal", soft)
	span("NameGlow", 1.48, 3.02, 1.6, 2.14, -0.058, -0.052, hex("#FFD9A0"), "Neon", soft)
	do
		local f = edesk.face(span("NameFace", 1.52, 2.98, 1.64, 2.1, -0.094, -0.09, hex("#23282E"), nil, soft), "Front", 110, hex("#23282E"))
		edesk.box(f, 0.05, 0.2, 0.018, 0.6, RED)
		edesk.txt(f, 0.1, 0.18, 0.86, 0.34, "Leitstelle", kit.colors.white)
		edesk.txt(f, 0.1, 0.52, 0.86, 0.32, "Musterstadt", hex("#C9D2DB"), nil, "Gotham")
	end
	span("Bench", 1.4, 2.95, 0.36, 0.42, -0.58, -0.08, hex("#A98258"), "Wood")
	for _, x in { 1.5, 2.8 } do span("BenchLeg", x, x + 0.05, 0, 0.36, -0.54, -0.12, DARK, "Metal", soft) end
	for i = 0, 2 do
		span("BenchPad", 1.42 + i * 0.51, 1.91 + i * 0.51, 0.42, 0.48, -0.57, -0.1, if i == 1 then hex("#8E2F3A") else hex("#4B5A68"), "Fabric", soft)
		p.rod("BenchPadEdge", { 1.44 + i * 0.51, 0.45, -0.57 }, { 1.89 + i * 0.51, 0.45, -0.57 }, 0.06, if i == 1 then hex("#8E2F3A") else hex("#4B5A68"), "Fabric")
	end
	R.plant(cf(2.75, 0, -3.55), g, { h = 1.8, seed = 12, pot = hex("#4B545E") })
	R.plant(cf(-1.75, 0, -0.45), g, { kind = "snake", h = 1.2, seed = 3 })
	-- sign on the glass front
	span("LobbySign", 1.15, 3.0, 2.6, 2.86, -4.0, -3.975, hex("#23282E"), "Metal", soft)
	kit.text(span("LobbySignFace", 1.2, 2.95, 2.63, 2.83, -3.975, -3.972, hex("#23282E"), nil, soft), { text = "Control room", face = "Back", color = kit.colors.white, pps = 110, size = 0.8 })
	-- leaflet stand
	span("Stand", -2.12, -2.08, 0, 1.5, -0.32, -0.28, STEEL, "Metal", soft)
	for i = 0, 2 do
		p.box("StandTray", { 0.34, 0.03, 0.09 }, { -2.1, 0.75 + i * 0.32, -0.4 }, STEEL, "Metal")
		for k = 0, 2 do p.box("Leaflet", { 0.095, 0.2, 0.012 }, { -2.21 + k * 0.11, 0.86 + i * 0.32, -0.4 }, ({ RED, hex("#2F6E9E"), hex("#E8B23A"), hex("#3F8A4A") })[(i + k) % 4 + 1], nil, nil, { 0, 12 }) end
	end
end

group("Kitchen")
do
	local g = here
	local p, rnd = R.on(g, cf(0, 0, 0)), R.random(23)
	local front, dark = hex("#3E5250"), hex("#1D2024")
	span("CounterBase", -4.95, -4.4, 0.09, 0.86, -3.93, -1.0, hex("#33413F"))
	span("Kickboard", -4.95, -4.45, 0, 0.09, -3.93, -1.0, dark, nil, soft)
	span("CounterTop", -4.98, -4.35, 0.86, 0.9, -3.96, -0.97, hex("#B08556"), "Wood")
	for i = 0, 4 do
		local z0 = -3.92 + i * 0.585
		if i == 2 then
			for k, y in { 0.1, 0.36, 0.62 } do
				span("CupboardDoor", -4.4, -4.385, y, y + 0.245, z0, z0 + 0.575, front, nil, soft)
				span("CupboardGrip", -4.385, -4.365, y + 0.2, y + 0.212, z0 + 0.2, z0 + 0.375, STEEL, "Metal", soft)
			end
		elseif i == 4 then -- dishwasher
			span("Dishwasher", -4.4, -4.38, 0.1, 0.85, z0, z0 + 0.575, hex("#9AA1A8"), "Metal", soft)
			span("DishwasherPanel", -4.38, -4.376, 0.76, 0.84, z0 + 0.02, z0 + 0.555, dark, nil, soft)
			span("DishwasherLed", -4.376, -4.374, 0.79, 0.8, z0 + 0.45, z0 + 0.5, GREEN, "Neon", soft)
			span("CupboardGrip", -4.38, -4.35, 0.7, 0.715, z0 + 0.06, z0 + 0.515, STEEL, "Metal", soft)
		else
			span("CupboardDoor", -4.4, -4.385, 0.1, 0.85, z0, z0 + 0.575, front, nil, soft)
			span("CupboardGrip", -4.385, -4.365, 0.8, 0.812, z0 + 0.2, z0 + 0.375, STEEL, "Metal", soft)
		end
	end
	-- glazed tiles
	local tones = { hex("#DDE3DF"), hex("#CFD8D3"), hex("#E6EAE7"), hex("#C2CEC8") }
	do
		local f = edesk.face(span("Tiles", -5, -4.984, 0.9, 1.56, -3.98, -0.97, hex("#AEB5B1"), nil, soft), "Right", 90, hex("#A9AFAB"))
		for r = 0, 6 do for c = 0, 15 do
			local x = (c - (r % 2) * 0.5) / 15
			edesk.box(f, math.max(x, 0), r / 7 + 0.006, math.min(1 / 15 - 0.0035, 1 / 15 - 0.0035 + math.min(x, 0), 1 - x), 1 / 7 - 0.012, tones[math.floor(rnd() * 4) + 1], 0.04)
		end end
	end
	-- wall cupboards with a light line below, open shelf
	span("WallCupboard", -4.98, -4.64, 1.56, 2.3, -3.96, -2.2, hex("#8E6239"), "Wood")
	for i = 0, 2 do
		span("WallCupboardDoor", -4.64, -4.622, 1.57, 2.29, -3.95 + i * 0.585, -3.375 + i * 0.585, hex("#B08556"), "Wood", soft)
	end
	local led = span("CounterLight", -4.72, -4.69, 1.548, 1.558, -3.9, -2.26, hex("#FFE7C2"), "Neon", soft)
	R.spot(led, { class = "SurfaceLight", range = 5, brightness = 1.2, angle = 130, color = WARM })
	span("OpenShelf", -4.98, -4.72, 1.56, 1.59, -2.12, -1.0, hex("#B08556"), "Wood", soft)
	span("OpenShelf", -4.98, -4.72, 1.96, 1.99, -2.12, -1.0, hex("#B08556"), "Wood", soft)
	for i = 0, 4 do R.mug(cf(-4.85, 1.59, -2.0 + i * 0.13, 90 + i * 9), g, ({ RED, kit.colors.white, hex("#4B5A68"), hex("#E8B23A"), kit.colors.white })[i + 1]) end
	for i = 0, 3 do
		p.cyl("Jar", 0.09, 0.15, { -4.85, 2.065, -1.98 + i * 0.13 }, ({ hex("#8A5A33"), hex("#C99A5B"), hex("#6B7F4A"), hex("#D9C9A3") })[i + 1])
		p.cyl("JarLid", 0.094, 0.02, { -4.85, 2.15, -1.98 + i * 0.13 }, dark)
	end
	for i = 0, 4 do p.cyl("Plate", 0.2, 0.01, { -4.85, 1.6 + i * 0.012, -1.2 }, kit.colors.white) end
	R.plant(cf(-4.85, 1.99, -1.2), g, { kind = "small", h = 0.34, seed = 13, pot = hex("#C4573F") })
	-- sink with a round tap
	span("Sink", -4.86, -4.47, 0.9, 0.904, -1.52, -1.02, STEEL, "Metal", soft)
	span("SinkBowl", -4.82, -4.51, 0.904, 0.907, -1.48, -1.18, hex("#5C636A"), "Metal", soft)
	p.tube("Tap", { { -4.88, 0.9, -1.33 }, { -4.88, 1.13, -1.33 }, { -4.8, 1.22, -1.33 }, { -4.71, 1.12, -1.33 } }, 0.024, STEEL, "Metal")
	p.rod("TapLever", { -4.88, 0.98, -1.33 }, { -4.86, 1.01, -1.24 }, 0.014, STEEL, "Metal")
	p.cyl("Soap", 0.055, 0.14, { -4.89, 0.97, -1.14 }, hex("#4FA08C"))
	F.coffeeMachine(cf(-4.7, 0.9, -3.45, 90), g)
	for i = 0, 2 do R.mug(cf(-4.62 - (i % 2) * 0.13, 0.9, -3.05 + i * 0.09, i * 70), g, ({ RED, kit.colors.white, hex("#4B5A68") })[i + 1]) end
	-- fruit bowl, bread board
	p.cyl("Bowl", 0.26, 0.06, { -4.66, 0.93, -2.45 }, hex("#2F4B66"))
	for i, f in { { 0, 0, "#D8344B" }, { 0.07, 0.03, "#8FBF3F" }, { -0.06, 0.05, "#F2A33A" }, { 0.01, -0.075, "#D8344B" }, { 0.0, 0.0, "#F2C230" } } do p.ball("Fruit", 0.085, { -4.66 + f[1], if i == 5 then 1.03 else 0.975, -2.45 + f[2] }, hex(f[3])) end
	-- fridge with notes
	span("Fridge", -4.95, -4.33, 0.03, 1.8, -0.93, -0.3, hex("#B9BEC3"), "Metal")
	span("FridgeGap", -4.328, -4.324, 1.18, 1.19, -0.93, -0.3, dark, nil, soft)
	for _, y in { { 0.62, 1.12 }, { 1.25, 1.6 } } do p.rod("FridgeGrip", { -4.29, y[1], -0.86 }, { -4.29, y[2], -0.86 }, 0.022, STEEL, "Metal") end
	for i, n in { { 1.55, -0.6, "#FFE36B" }, { 1.42, -0.5, "#A8E6A1" }, { 1.5, -0.42, "#F3F1EA" } } do
		p.box("FridgeNote", { 0.004, 0.11, 0.09 }, { -4.327, n[1], n[2] }, hex(n[3]), nil, nil, { 0, i * 5 - 10 })
		p.rod("Magnet", { -4.327, n[1] + 0.045, n[2] }, { -4.315, n[1] + 0.045, n[2] }, 0.022, RED)
	end
	-- bistro table, stools, cake, lamp
	p.cyl("BistroTop", 0.8, 0.032, { -2.9, 1.05, -2.2 }, hex("#B08556"), "Wood", { collide = true, shadow = true })
	p.cyl("BistroEdge", 0.815, 0.018, { -2.9, 1.048, -2.2 }, dark, "Metal")
	p.cyl("BistroLeg", 0.07, 1.03, { -2.9, 0.52, -2.2 }, dark, "Metal", { collide = true })
	p.cyl("BistroFoot", 0.46, 0.025, { -2.9, 0.014, -2.2 }, dark, "Metal")
	for i, a in { 20, 150, 265 } do
		local q = p.at(-2.9, 0, -2.2, a).at(0, 0, 0.72)
		q.cyl("StoolSeat", 0.36, 0.06, { 0, 0.72, 0 }, if i == 1 then RED else hex("#4B5A68"), "Leather", { collide = true, shadow = true })
		q.cyl("StoolRim", 0.365, 0.02, { 0, 0.69, 0 }, dark, "Metal")
		q.cyl("StoolLeg", 0.045, 0.68, { 0, 0.35, 0 }, STEEL, "Metal")
		q.cyl("StoolFoot", 0.38, 0.025, { 0, 0.014, 0 }, STEEL, "Metal")
		for k = 0, 7 do local b, c = k * math.pi / 4, (k + 1) * math.pi / 4 q.rod("StoolRing", { 0.15 * math.cos(b), 0.28, 0.15 * math.sin(b) }, { 0.15 * math.cos(c), 0.28, 0.15 * math.sin(c) }, 0.018, STEEL, "Metal") end
		for k = 0, 1 do q.rod("StoolSpoke", { -0.15 * (1 - k), 0.28, -0.15 * k }, { 0.15 * (1 - k), 0.28, 0.15 * k }, 0.012, STEEL, "Metal") end
	end
	local c = p.at(-2.95, 1.066, -2.25)
	c.cyl("CakePlate", 0.28, 0.012, { 0, 0.006, 0 }, kit.colors.white)
	c.cyl("Cake", 0.2, 0.034, { 0, 0.03, 0 }, hex("#6E4326"))
	c.cyl("CakeCream", 0.2, 0.012, { 0, 0.053, 0 }, hex("#F4E3C8"))
	c.cyl("Cake", 0.2, 0.03, { 0, 0.074, 0 }, hex("#6E4326"))
	c.cyl("CakeIcing", 0.206, 0.018, { 0, 0.097, 0 }, hex("#F6D6DE"))
	for i = 0, 7 do c.ball("CakeCherry", 0.024, { 0.076 * math.cos(i * 0.785), 0.113, 0.076 * math.sin(i * 0.785) }, hex("#C4203A")) end
	c.box("CakeSign", { 0.1, 0.05, 0.004 }, { 0, 0.15, 0 }, RED)
	c.rod("CakeStick", { 0, 0.1, 0 }, { 0, 0.14, 0 }, 0.006, hex("#B08556"))
	for i = 0, 2 do p.cyl("CakeDish", 0.15, 0.008, { -2.68, 1.071 + i * 0.009, -2.05 }, kit.colors.white) end
	R.mug(cf(-3.05, 1.066, -1.98, 200), g, hex("#4B5A68"))
	-- pendant lamp above the table
	p.rod("PendantCord", { -2.9, 2.2, -2.2 }, { -2.9, 3.2, -2.2 }, 0.01, dark)
	for i = 0, 5 do p.cyl("PendantShade", 0.12 + 0.3 * math.sin(i * 0.3), 0.032, { -2.9, 2.2 - i * 0.03, -2.2 }, hex("#B5722C"), "Metal") end
	local bulb = p.box("PendantBulb", { 0.1, 0.02, 0.1 }, { -2.9, 2.025, -2.2 }, hex("#FFE7C2"), "Neon")
	R.spot(bulb, { range = 12, brightness = 1.6, angle = 115, color = WARM })
end

group("MeetingRoom")
do
	local g = here
	local p = R.on(g, cf(0, 0, 0))
	R.carpet(g, cf(0, 0, 0), 3.26, 9, -4, 0, 0.66, { hex("#46525F"), hex("#4B5967"), hex("#414C58"), hex("#54616E") }, 29)
	local oakC, dark = hex("#A97B4E"), hex("#1D2024")
	p.box("Table", { 2.2, 0.04, 1.1 }, { 6.2, 0.74, -2 }, oakC, "Wood", { collide = true, shadow = true })
	for _, s in { -1, 1 } do
		p.cyl("TableEnd", 1.1, 0.04, { 6.2 + s * 1.1, 0.74, -2 }, oakC, "Wood", { collide = true, shadow = true })
		p.box("TableLeg", { 0.08, 0.7, 0.6 }, { 6.2 + s * 0.85, 0.36, -2 }, dark, "Metal", { collide = true })
		p.box("TableFoot", { 0.12, 0.03, 0.8 }, { 6.2 + s * 0.85, 0.015, -2 }, dark, "Metal")
	end
	p.box("TableHatch", { 0.4, 0.004, 0.12 }, { 6.2, 0.762, -2 }, dark, "Metal")
	-- shell chairs on a swivel base
	for i, s in { { 5.4, -1.02, 0 }, { 6.2, -1.0, 4 }, { 7.0, -1.03, -5 }, { 5.4, -2.98, 180 }, { 6.2, -3.0, 176 }, { 7.0, -2.97, 186 } } do
		local q = p.at(s[1], 0, s[2], s[3])
		local col = if i == 2 then hex("#8E2F3A") else hex("#5C6A78")
		for k = 0, 3 do q.at(0, 0, 0, 45 + k * 90).box("ChairFoot", { 0.035, 0.025, 0.28 }, { 0, 0.05, 0.15 }, STEEL, "Metal", nil, { 0, 7 }) end
		q.cyl("ChairStem", 0.045, 0.36, { 0, 0.24, 0 }, STEEL, "Metal")
		q.box("ChairSeat", { 0.42, 0.06, 0.4 }, { 0, 0.45, 0 }, col, "Fabric", { collide = true, shadow = true })
		q.rod("ChairSeatEdge", { -0.2, 0.45, -0.2 }, { 0.2, 0.45, -0.2 }, 0.06, col, "Fabric")
		for k, b in { { 0.56, 0.225, 12 }, { 0.68, 0.25, 10 }, { 0.8, 0.27, 8 } } do q.box("ChairBack", { 0.43 - k * 0.015, 0.125, 0.045 }, { 0, b[1], b[2] }, col, "Fabric", { shadow = true }, { 0, b[3] }) end
		for _, k in { -1, 1 } do
			q.box("ChairWing", { 0.045, 0.3, 0.13 }, { k * 0.215, 0.62, 0.19 }, col, "Fabric", nil, { k * 18, 8 })
			q.rod("ChairSide", { k * 0.21, 0.46, -0.18 }, { k * 0.215, 0.5, 0.2 }, 0.06, col, "Fabric")
		end
		q.rod("ChairTop", { -0.185, 0.865, 0.28 }, { 0.185, 0.865, 0.28 }, 0.05, col, "Fabric")
	end
	R.whiteboard(cf(6.2, 1.58, -4), g, 2.3, 1.15, function(b)
		edesk.txt(b, 0.05, 0.05, 0.6, 0.15, "New desk today!", RED)
		for i, t in { "1  Build the desk", "2  Radio + phone", "3  Test call", "4  Cake" } do
			edesk.box(b, 0.06, 0.14 + i * 0.165, 0.035, 0.07, hex("#C9D2DB"), 0.15)
			edesk.txt(b, 0.12, 0.12 + i * 0.165, 0.5, 0.11, t, hex("#23446B"), nil, "Gotham")
		end
		for i, h in { 0.12, 0.2, 0.3, 0.42 } do edesk.box(b, 0.66 + i * 0.06, 0.78 - h, 0.04, h, if i == 4 then RED else hex("#2F6E9E")) end
		edesk.box(b, 0.7, 0.785, 0.26, 0.01, hex("#23446B"))
		edesk.txt(b, 0.69, 0.82, 0.28, 0.08, "good mood", hex("#23446B"), "Center", "Gotham")
	end)
	R.panels(cf(3.35, 0.9, -4), g, 1.5, 1.6, { nx = 3, ny = 2, tones = { hex("#5C6A78"), hex("#7A4A4F"), hex("#7D8B98") } })
	R.panels(cf(7.6, 0.9, -4), g, 1.3, 1.6, { nx = 2, ny = 2, tones = { hex("#7D8B98"), hex("#5C6A78"), hex("#A98258") } })
	-- things on the table
	p.cyl("ConferencePhone", 0.2, 0.03, { 6.55, 0.775, -2.05 }, dark)
	p.cyl("ConferenceRing", 0.12, 0.034, { 6.55, 0.776, -2.05 }, hex("#3B424B"))
	p.cyl("ConferenceLed", 0.04, 0.037, { 6.55, 0.777, -2.05 }, GREEN, "Neon")
	p.cyl("Bottle", 0.075, 0.2, { 5.75, 0.86, -2.05 }, hex("#9CCBD9"), "Glass", { transparency = 0.35 })
	p.cyl("BottleNeck", 0.032, 0.08, { 5.75, 0.99, -2.05 }, hex("#9CCBD9"), "Glass", { transparency = 0.35 })
	p.cyl("BottleCap", 0.036, 0.02, { 5.75, 1.035, -2.05 }, RED)
	for i = 0, 2 do p.cyl("Glass", 0.06, 0.1, { 5.9 + i * 0.075, 0.81, -1.95 - (i % 2) * 0.08 }, hex("#CFEAF2"), "Glass", { transparency = 0.5 }) end
	R.notebook(cf(5.35, 0.76, -1.65, 12), g, hex("#2F4B66"))
	R.notebook(cf(6.9, 0.76, -2.35, 170), g, hex("#B5722C"))
	-- long lamp above the table
	for _, s in { -1, 1 } do p.rod("LampCord", { 6.2 + s * 0.8, 2.36, -2 }, { 6.2 + s * 0.8, 3.2, -2 }, 0.008, dark) end
	p.box("LongLamp", { 2.0, 0.06, 0.07 }, { 6.2, 2.35, -2 }, dark, "Metal")
	R.spot(p.box("LongLampGlow", { 1.96, 0.006, 0.05 }, { 6.2, 2.318, -2 }, hex("#FFEBCD"), "Neon"), { class = "SurfaceLight", range = 13, brightness = 1.4, angle = 130, color = WARM })
	-- low shelf at the east wall
	span("LowShelf", 8.6, 8.97, 0.05, 0.6, -3.3, -0.7, hex("#3B444E"))
	span("LowShelfTop", 8.58, 8.98, 0.6, 0.63, -3.32, -0.68, oakC, "Wood", soft)
	for i = 0, 3 do span("ShelfDoor", 8.588, 8.6, 0.06, 0.59, -3.29 + i * 0.65, -2.66 + i * 0.65, hex("#4B5A68"), nil, soft) end
	R.plant(cf(8.78, 0.63, -1.2), g, { kind = "small", h = 0.42, seed = 25 })
	R.plant(cf(8.5, 0, -0.45), g, { h = 1.7, seed = 44, pot = hex("#4B545E") })
	span("SouthSill", 3.95, 8.25, 0.78, 0.81, -0.16, 0, hex("#E9EBED"), nil, soft)
end

-- ================= ceiling and roof =================
group("Ceiling")
span("CeilingSlab", -5.2, 9.2, H, H + 0.3, -12.2, 0.2, hex("#E4E5E3"))
span("Roof", -5.1, 9.1, H + 0.3, H + 0.34, -12.1, 0.1, hex("#7F858C"), "Concrete")
local BAND = hex("#363E47")
span("Parapet", -5.35, 9.35, H + 0.02, H + 0.65, 0.05, 0.35, BAND)
span("Parapet", -5.35, 9.35, H + 0.02, H + 0.65, -12.35, -12.05, BAND)
span("Parapet", -5.35, -5.05, H + 0.02, H + 0.65, -12.05, 0.05, BAND)
span("Parapet", 9.05, 9.35, H + 0.02, H + 0.65, -12.05, 0.05, BAND)
span("ParapetCap", -5.4, 9.4, H + 0.65, H + 0.69, 0.02, 0.4, STEEL, "Metal", soft)
span("ParapetCap", -5.4, 9.4, H + 0.65, H + 0.69, -12.4, -12.02, STEEL, "Metal", soft)
span("ParapetCap", -5.4, -5.02, H + 0.65, H + 0.69, -12.05, 0.05, STEEL, "Metal", soft)
span("ParapetCap", 9.02, 9.4, H + 0.65, H + 0.69, -12.05, 0.05, STEEL, "Metal", soft)
do -- control room: dark ceiling, felt baffles, a soffit with a light line all around
	local g = here
	span("DarkCeiling", -5, 5, H - 0.012, H, -12, -4.1, hex("#20252A"), nil, soft)
	local w, y0 = 0.34, 2.92
	local X0, X1, Z0, Z1 = -5 + w, 5 - w, -12 + w, -4.1 - w
	span("Soffit", -5, 5, y0, H, -12, Z0, hex("#43474B"), nil, soft)
	span("Soffit", -5, 5, y0, H, Z1, -4.1, hex("#43474B"), nil, soft)
	span("Soffit", -5, X0, y0, H, Z0, Z1, hex("#43474B"), nil, soft)
	span("Soffit", X1, 5, y0, H, Z0, Z1, hex("#43474B"), nil, soft)
	local l, glow = 0.012, hex("#FFD9A3")
	span("LightLine", X0, X1, y0 + 0.02, y0 + 0.035, Z0, Z0 + l, glow, "Neon", soft)
	span("LightLine", X0, X1, y0 + 0.02, y0 + 0.035, Z1 - l, Z1, glow, "Neon", soft)
	span("LightLine", X0, X0 + l, y0 + 0.02, y0 + 0.035, Z0, Z1, glow, "Neon", soft)
	span("LightLine", X1 - l, X1, y0 + 0.02, y0 + 0.035, Z0, Z1, glow, "Neon", soft)
	local tones = { hex("#64686C"), hex("#74787C"), hex("#595D61") }
	for i = -10, 10 do
		for k, z in { -11.55, -8 } do
			local c = if i % 5 == 0 then hex("#A97B4E") else tones[(i + 10 + k) % 3 + 1]
			span("Baffle", i * 0.42 - 0.022, i * 0.42 + 0.022, 2.97, 3.16, z, z + 3.5, c, if c == hex("#A97B4E") then "Wood" else "Fabric", soft)
		end
	end
	local function spot(x, z, o) R.downlight(g, cf(x, H - 0.01, z), o) end
	-- light where people work, the rest stays dim
	for _, x in { -0.63, 0.63 } do spot(x, -8.3, { drop = 0.24, brightness = 2.6, range = 19, angle = 76, shadows = true }) end
	spot(-0.21, -6.9, { drop = 0.24, brightness = 1.8, range = 19, angle = 84 })
	for _, s in { -1, 1 } do
		spot(s * 3.15, -8.8, { drop = 0.24, brightness = 2.4, range = 19, angle = 74, shadows = true })
		spot(s * 3.57, -11.62, { drop = 0.3, brightness = 2.6, range = 17, angle = 62 })
		spot(s * 4.41, -11.62, { drop = 0.3, brightness = 2.6, range = 17, angle = 62 })
		spot(s * 2.31, -5.2, { drop = 0.24, brightness = 1.8, range = 19, angle = 86 })
	end
	spot(4.57, -10.35, { drop = 0.3, brightness = 2.2, range = 17, angle = 80 })
	spot(-4.6, -10.6, { drop = 0.3, brightness = 2.4, range = 17, angle = 66 })
	spot(-4.3, -4.55, { drop = 0.3, brightness = 2.2, range = 17, angle = 74 })
	spot(4.41, -5.6, { drop = 0.3, brightness = 1.8, range = 17, angle = 80 })
	spot(-4.41, -6.7, { drop = 0.3, brightness = 1.8, range = 17, angle = 84 })
	for _, x in { -1.89, 1.89 } do for _, z in { -10.2, -7.6 } do spot(x, z, { drop = 0.24 }) end end
end
-- flat lamp panel; the light only shines down, so there is no hot spot on the ceiling
local function lamp(x, z, w, d, bright, range, color)
	span("LampFrame", x - w / 2 - 0.02, x + w / 2 + 0.02, H - 0.025, H, z - d / 2 - 0.02, z + d / 2 + 0.02, hex("#8C939A"), "Metal", soft)
	local l = span("Lamp", x - w / 2, x + w / 2, H - 0.032, H - 0.02, z - d / 2, z + d / 2, color or hex("#FFF4E0"), "Neon", soft)
	if bright then R.spot(l, { class = "SurfaceLight", range = range, brightness = bright, angle = 140, color = color or hex("#FFEBD0") }) end
end
lamp(0, -2, 0.12, 3.2, 1.0, 14)
lamp(1.6, -2, 0.12, 3.2)
lamp(-1.6, -2, 0.12, 3.2)
for _, x in { 1.75, 2.25, 2.75 } do R.downlight(here, cf(x, H, -0.42), if x == 2.25 then { drop = 0.1, brightness = 1.6, range = 14, angle = 80 } else { drop = 0.1 }) end
for _, z in { -3.4, -1.6 } do R.downlight(here, cf(-4.1, H, z), { drop = 0.1, brightness = 1.0, range = 14, angle = 90 }) end
for _, x in { 3.9, 8.3 } do R.downlight(here, cf(x, H, -3.5), { drop = 0.1, brightness = 1.2, range = 14, angle = 80 }) end
-- server room: cold and bright
for _, z in { -7.9, -5.6 } do lamp(6.9, z, 0.3, 1.5, 1.25, 16, COLD) end
lamp(7.75, -6.6, 0.06, 4.6, nil, nil, COLD)
-- soft fill in the middle of each room, no visible source, so walls and ceilings are not grey
for _, f in { { -2.6, -2, 0.55, 20, "#FFF1DE" }, { 1.4, -2, 0.55, 20, "#FFF1DE" }, { 6.2, -2, 0.6, 20, "#FFF1DE" }, { 6.6, -6.7, 0.6, 20, "#D6E8FF" }, { -2.4, -7, 0.75, 24, "#FFEBD6" }, { 2.4, -7, 0.75, 24, "#FFEBD6" } } do
	kit.light(part("SoftFill", { 0.1, 0.1, 0.1 }, f[1], 1.75, f[2], nil, nil, clear), { brightness = f[3], range = f[4], color = hex(f[5]) })
end
-- roof: cooling unit and a radio mast
span("CoolingUnit", 6, 7.6, H + 0.34, H + 1.2, -9.5, -8.3, hex("#C6CBD1"), "Metal")
for i = 0, 8 do span("CoolingGrille", 5.98, 6, H + 0.45 + i * 0.075, H + 0.49 + i * 0.075, -9.4, -8.4, DARK, nil, soft) end
pole("CoolingFan", 0.8, 0.03, 6.8, H + 1.21, -8.9, DARK, "Metal", soft)
for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do pole("MastLeg", 0.06, 6, 3 + s[1] * 0.25, H + 3.3, -10 + s[2] * 0.25, STEEL, "Metal") end
do
	local p = R.on(here, cf(3, H + 0.34, -10))
	for i = 0, 5 do
		local y, k = i, if i % 2 == 0 then 1 else -1
		local col = if i % 2 == 0 then RED else kit.colors.white
		for _, s in { -1, 1 } do
			p.rod("MastBrace", { -0.25 * k, y, s * 0.25 }, { 0.25 * k, y + 1, s * 0.25 }, 0.03, col)
			p.rod("MastBrace", { s * 0.25, y, -0.25 * k }, { s * 0.25, y + 1, 0.25 * k }, 0.03, col)
			p.rod("MastBar", { -0.25, y + 1, s * 0.25 }, { 0.25, y + 1, s * 0.25 }, 0.035, col)
			p.rod("MastBar", { s * 0.25, y + 1, -0.25 }, { s * 0.25, y + 1, 0.25 }, 0.035, col)
		end
	end
	p.rod("MastTip", { 0, 5.9, 0 }, { 0, 7.6, 0 }, 0.06, kit.colors.white)
	p.ball("MastLight", 0.16, { 0, 7.66, 0 }, hex("#FF3B4E"), "Neon")
	for i, y in { 3.6, 4.6 } do
		local q = p.at(0, y, 0.38, i * 25 - 40)
		q.rod("Dish", { 0, 0, 0 }, { 0, 0, 0.1 }, 0.7, kit.colors.white)
		q.rod("DishFace", { 0, 0, 0.1 }, { 0, 0, 0.12 }, 0.6, hex("#C9CED4"))
		q.rod("DishArm", { 0, 0, 0.1 }, { 0, 0, 0.36 }, 0.03, STEEL, "Metal")
	end
	for i = 0, 2 do local q = p.at(0, 5.4, 0, i * 120) q.box("Antenna", { 0.14, 0.9, 0.07 }, { 0, 0, 0.42 }, hex("#E4E7EA")) q.rod("AntennaArm", { 0, 0, 0.15 }, { 0, 0, 0.4 }, 0.03, STEEL, "Metal") end
end

-- ================= outside =================
group("Facade")
do
	local g = here
	local p = R.on(g, cf(0, 0, 0))
	local pan = { material = "Plaster", tones = { hex("#E3E2DD"), hex("#DBDAD5"), hex("#E7E6E1") } }
	local function clad(c, w, h, nx, ny) local o = table.clone(pan); o.nx, o.ny = nx, ny; R.panels(c, g, w, h, o) end
	-- front (z = 0.2, looks to the street)
	clad(cf(-5.2, 0.35, 0.2), 0.76, 2.85, 1, 2)
	clad(cf(-4.44, 0.35, 0.2), 2.28, 0.76, 2, 1)
	clad(cf(-4.44, 2.54, 0.2), 2.28, 0.66, 2, 1)
	clad(cf(3.96, 0.35, 0.2), 4.28, 0.41, 3, 1)
	clad(cf(3.96, 2.54, 0.2), 4.28, 0.66, 3, 1)
	clad(cf(8.24, 0.35, 0.2), 0.96, 2.85, 1, 2)
	R.slats(cf(-2.14, 0.35, 0.2), g, 0.8, 2.85, { seed = 4, pitch = 0.09 })
	R.slats(cf(1.34, 0.35, 0.2), g, 2.6, 2.85, { seed = 6, pitch = 0.09 })
	-- west (x = -5.2) and east (x = 9.2)
	clad(cf(-5.2, 0.35, -9.44, -90) * kit.cf(-2.76, 0, 0), 2.76, 2.85, 2, 2)
	clad(cf(-5.2, 0.35, -9.4, -90), 4.6, 0.41, 3, 1)
	clad(cf(-5.2, 2.54, -9.4, -90), 4.6, 0.66, 3, 1)
	clad(cf(-5.2, 0.35, -4.76, -90), 4.96, 2.85, 4, 2)
	clad(cf(9.2, 0.35, 0.2, 90), 1.0, 2.85, 1, 2)
	clad(cf(9.2, 0.35, -3.24, 90), 8.96, 2.85, 7, 2)
	span("Plinth", -5.27, -0.99, 0, 0.35, 0.2, 0.25, hex("#6D7278"), "Concrete", soft)
	span("Plinth", 0.99, 9.27, 0, 0.35, 0.2, 0.25, hex("#6D7278"), "Concrete", soft)
	span("Plinth", -5.26, -5.2, 0, 0.35, -12.2, 0.25, hex("#6D7278"), "Concrete", soft)
	span("Plinth", 9.2, 9.26, 0, 0.35, -12.2, 0.25, hex("#6D7278"), "Concrete", soft)
	-- entrance: red portal, dark canopy with an oak underside
	span("Portal", -1.3, -1.04, 0, 2.95, 0.2, 0.3, RED)
	span("Portal", 1.04, 1.3, 0, 2.95, 0.2, 0.225, RED)
	span("Canopy", -1.75, 1.75, 2.8, 2.95, 0.2, 1.9, DARK, "Metal")
	span("CanopyEdge", -1.77, 1.77, 2.86, 2.89, 1.9, 1.915, RED, nil, soft)
	for i = 0, 10 do span("CanopyWood", -1.7 + i * 0.31, -1.4 + i * 0.31, 2.785, 2.8, 0.25, 1.86, if i % 2 == 0 then hex("#A97B4E") else hex("#B5875A"), "Wood", soft) end
	for _, x in { -0.8, 0.8 } do
		span("CanopyLight", x - 0.06, x + 0.06, 2.778, 2.786, 1.0, 1.12, hex("#FFF0D6"), "Neon", soft)
		R.spot(span("CanopyHeart", x - 0.02, x + 0.02, 2.76, 2.775, 1.04, 1.08, hex("#FFF0D6"), nil, clear), { range = 13, brightness = 1.4, angle = 80, color = WARM })
	end
	for _, x in { -1.6, 1.6 } do p.rod("CanopyRod", { x, 3.4, 0.36 }, { x, 2.95, 1.75 }, 0.03, STEEL, "Metal") end
	-- name on the dark band
	local sign = span("EntranceSign", 1.7, 7.1, H + 0.09, H + 0.58, 0.35, 0.356, BAND, nil, clear)
	local f = edesk.face(sign, "Back", 60, false)
	edesk.box(f, 0.0, 0.16, 0.012, 0.68, RED)
	edesk.txt(f, 0.03, 0.08, 0.96, 0.84, "Leitstelle Musterstadt", kit.colors.white)
	span("Doorbell", 1.5, 1.58, 1.15, 1.32, 0.24, 0.265, STEEL, "Metal", soft)
	span("DoorbellButton", 1.525, 1.555, 1.18, 1.21, 0.265, 0.272, hex("#BFE3F0"), "Neon", soft)
	-- up and down wall lamps
	for _, x in { -2.45, 3.75, 8.72 } do
		span("WallLamp", x - 0.05, x + 0.05, 1.95, 2.17, 0.24, 0.33, DARK, "Metal", soft)
		span("WallLampGlow", x - 0.04, x + 0.04, 2.168, 2.174, 0.25, 0.32, hex("#FFE0B0"), "Neon", soft)
		span("WallLampGlow", x - 0.04, x + 0.04, 1.946, 1.952, 0.25, 0.32, hex("#FFE0B0"), "Neon", soft)
	end
	for _, x in { -4.4, 4 } do -- window ledges
		local w = if x < 0 then 2.2 else 4.2
		local y = if x < 0 then 1.15 else 0.8
		span("Ledge", x - 0.05, x + w + 0.05, y - 0.05, y, 0.2, 0.34, STEEL, "Metal", soft)
	end
	for _, x in { -5.05, 9.05 } do -- rain pipes
		p.rod("RainPipe", { x, 0.05, 0.3 }, { x, H + 0.05, 0.3 }, 0.09, hex("#8C939A"), "Metal")
		for _, y in { 0.7, 2.4 } do p.cyl("PipeClip", 0.11, 0.04, { x, y, 0.3 }, DARK, "Metal") end
	end
	-- planters beside the way in
	for _, x in { -2.5, 1.9 } do
		span("Planter", x, x + 0.75, -0.02, 0.5, 0.55, 1.05, hex("#3B424B"), "Concrete")
		span("PlanterSoil", x + 0.05, x + 0.7, 0.5, 0.505, 0.6, 1.0, hex("#3A2B20"), nil, soft)
		R.hedge(g, cf(x, 0.45, 0.6), 0.1, 0.65, 0.02, 0.38, 0.5, 31 + math.floor(x))
	end
end

group("Ground")
local GRASS, KERB = hex("#5C9146"), hex("#A3A6A9")
around("Grass", -60, 60, -1, -0.03, -60, 10.3, GRASS, "Grass")
span("GrassFar", -60, 60, -1, -0.03, 19.9, 70, GRASS, "Grass")
span("Street", -60, 60, -1, -0.09, 12, 18, hex("#43474C"), "Asphalt")
span("Sidewalk", -60, 60, -1, -0.012, 10.3, 11.8, hex("#8F9194"), "Pavement")
span("Sidewalk", -60, 60, -1, -0.012, 18.2, 19.9, hex("#8F9194"), "Pavement")
span("Curb", -60, 60, -1, 0.0, 11.8, 12, KERB, "Concrete")
span("Curb", -60, 60, -1, 0.0, 18, 18.2, KERB, "Concrete")
for i = -9, 9 do span("RoadLine", i * 6, i * 6 + 2.5, -0.09, -0.083, 14.94, 15.06, hex("#D9DBDC"), nil, soft) end
for i = 0, 6 do span("Crossing", -1.9 + i * 0.6, -1.55 + i * 0.6, -0.09, -0.082, 12.2, 17.8, hex("#D9DBDC"), nil, soft) end
for _, x in { -13, 18 } do pole("Manhole", 0.65, 0.01, x, -0.086, 13.4, hex("#2B2E32"), "DiamondPlate", soft) end
do
	local p, rnd = R.on(here, cf(0, 0, 0)), R.random(61)
	local tones = { hex("#A6A29A"), hex("#AFABA3"), hex("#9E9A92"), hex("#B4B0A8") }
	span("PathBase", -1.55, 1.55, -0.3, -0.02, 0.2, 10.3, hex("#7C7972"), "Concrete")
	for j = 0, 13 do for i = 0, 3 do p.box("PathSlab", { 0.74, 0.02, 0.7 }, { -1.14 + i * 0.76, -0.014, 0.6 + j * 0.72 }, tones[math.floor(rnd() * 4) + 1], "Concrete") end end
	for _, s in { -1, 1 } do span("PathKerb", s * 1.58 - 0.04, s * 1.58 + 0.04, -0.2, 0.03, if s > 0 then 6.1 else 1.2, 10.3, KERB, "Concrete", soft) end
	span("PathSideBase", 1.55, 3.4, -0.3, -0.02, 4.2, 6.1, hex("#7C7972"), "Concrete")
	for i = 0, 1 do for j = 0, 2 do p.box("PathSlab", { 0.88, 0.02, 0.6 }, { 2.03 + i * 0.91, -0.014, 4.53 + j * 0.625 }, tones[math.floor(rnd() * 4) + 1], "Concrete") end end
	-- low lights along the path
	for i = 0, 3 do for _, s in { -1, 1 } do
		if s > 0 and i == 1 then continue end
		local x, z = s * 1.85, 2.1 + i * 2.4
		p.cyl("Bollard", 0.1, 0.6, { x, 0.27, z }, DARK, "Metal", { collide = true })
		p.cyl("BollardGlow", 0.092, 0.07, { x, 0.6, z }, hex("#FFE7C2"), "Neon")
		p.cyl("BollardCap", 0.115, 0.03, { x, 0.65, z }, DARK, "Metal")
	end end
end
span("Parking", 3.4, 10.6, -0.3, -0.015, 2.6, 11.8, hex("#4E5257"), "Asphalt")
for _, x in { 3.6, 7.0, 10.4 } do span("ParkingLine", x - 0.05, x + 0.05, -0.015, -0.005, 3.0, 9.4, hex("#E4E6E7"), nil, soft) end
for _, b in { { 3.36, 3.4, 2.56, 4.2 }, { 3.36, 3.4, 6.1, 10.3 }, { 10.6, 10.68, 2.56, 10.3 }, { 3.36, 10.68, 2.5, 2.6 } } do span("ParkingKerb", b[1], b[2] + 0.04, -0.2, 0.04, b[3], b[4], KERB, "Concrete", soft) end
kit.text(span("ParkingText", 3.9, 6.7, -0.015, -0.006, 9.5, 10.2, hex("#4E5257"), "Asphalt", soft), { text = "VISITOR", face = "Top", color = kit.colors.white, pps = 40 })
for _, x in { 4.4, 7.8 } do
	span("WheelStop", x, x + 1.8, -0.01, 0.11, 2.9, 3.05, hex("#3B3E42"), "Concrete")
	for i = 0, 3 do span("WheelStopMark", x + 0.1 + i * 0.45, x + 0.3 + i * 0.45, 0.108, 0.114, 2.9, 3.05, hex("#E3B73A"), nil, soft) end
end
R.car(cf(8.7, -0.015, 5.3), here, hex("#2F7F97"))
do -- charging post between the two places
	local p = R.on(here, cf(7.0, 0, 2.75))
	p.box("Charger", { 0.3, 1.35, 0.2 }, { 0, 0.68, 0 }, hex("#E4E7EA"), nil, { collide = true, shadow = true })
	p.box("ChargerCap", { 0.32, 0.05, 0.22 }, { 0, 1.37, 0 }, DARK)
	p.box("ChargerScreen", { 0.18, 0.12, 0.01 }, { 0, 1.18, 0.101 }, hex("#12303F"), "Neon")
	p.box("ChargerLight", { 0.3, 0.02, 0.01 }, { 0, 0.98, 0.101 }, GREEN, "Neon")
	p.tube("ChargerCable", { { 0.12, 0.85, 0.12 }, { 0.17, 0.4, 0.2 }, { 0.02, 0.22, 0.22 }, { -0.12, 0.45, 0.18 }, { -0.11, 0.8, 0.12 } }, 0.03, hex("#17181A"))
	p.box("ChargerPlug", { 0.06, 0.12, 0.08 }, { -0.11, 0.86, 0.13 }, DARK)
end

group("Garden")
do
	local g = here
	for i, t in { { -9, 7.6, 1.15, "light" }, { -14.5, 5, 1.3 }, { -5.6, 9, 0.95, "light" }, { 14, 2.6, 1.3 }, { 13.6, 8.8, 1.0, "light" }, { 13, -6, 1.5 }, { -9.5, -13.5, 1.2 }, { 5.5, 21.6, 1.1, "light" }, { -11, 21.8, 1.25 } } do
		R.tree(cf(t[1], 0, t[2], i * 47), g, t[3], t[4], i * 131 + 7, if i <= 5 then 14 else 8)
	end
	R.hedge(g, cf(0, 0, 0), 11.0, 11.7, 0.6, 10, 0.95, 71)
	R.hedge(g, cf(0, 0, 0), -5.0, -2.75, 0.5, 1.0, 0.55, 73)
	local p, rnd = R.on(g, cf(0, 0, 0)), R.random(97)
	-- flower bed in front of the kitchen window and beside the parking spot
	span("Bed", -5.0, -2.75, -0.03, 0.03, 1.0, 1.6, hex("#3A2B20"), "Ground", soft)
	for i = 1, 36 do
		local x, z, h = rnd(-4.95, -2.8), rnd(1.05, 1.55), rnd(0.12, 0.3)
		p.rod("FlowerStem", { x, 0, z }, { x + rnd(-0.03, 0.03), h, z }, 0.012, hex("#4A853E"))
		p.ball("Flower", rnd(0.05, 0.095), { x, h, z }, ({ RED, hex("#F2C230"), hex("#F3F1EA"), hex("#C76BA8") })[i % 4 + 1])
	end
	-- grass tufts and daisies
	for i = 1, 92 do
		local x, z = rnd(-20.5, 15.5), rnd(-15, 10)
		if (x > -6 and x < 11.8 and z < 1.8) or (x > -2.1 and x < 11.8) then continue end
		local q = p.at(x, -0.03, z, rnd(0, 180))
		if i % 4 == 0 then
			for k = 0, 2 do q.ball("Daisy", 0.055, { rnd(-0.25, 0.25), 0.07, rnd(-0.25, 0.25) }, if k == 0 then hex("#F2C230") else hex("#F3F1EA")) end
		else
			for k = 0, 1 do q.box("Tuft", { 0.05, rnd(0.12, 0.24), 0.012 }, { k * 0.05 - 0.05, 0.07, 0 }, R.greens.light[k + 1], "LeafyGrass", nil, { k * 40, rnd(-14, 14), k * 14 - 14 }) end
		end
	end
	-- street lamps
	for _, x in { -8, 11.5, 27, -26 } do
		pole("LampPost", 0.11, 4.7, x, 2.3, 11.1, DARK, "Metal")
		pole("LampPostBase", 0.2, 0.5, x, 0.24, 11.1, DARK, "Metal", soft)
		p.tube("LampArm", { { x, 4.6, 11.1 }, { x, 4.95, 11.35 }, { x, 5.0, 12.0 } }, 0.07, DARK, "Metal", 4)
		span("LampHead", x - 0.13, x + 0.13, 4.96, 5.04, 11.85, 12.6, DARK, "Metal", soft)
		span("LampGlass", x - 0.1, x + 0.1, 4.945, 4.96, 11.95, 12.55, hex("#FFE7C2"), "Neon", soft)
	end
	-- bench, bin, flag, bikes
	local b = p.at(-3.75, 0, 4.6)
	for i = 0, 3 do b.box("GardenBench", { 1.7, 0.035, 0.09 }, { 0, 0.45, -0.15 + i * 0.105 }, hex("#A97B4E"), "Wood", { collide = true, shadow = true }) end
	for i = 0, 2 do b.box("GardenBenchBack", { 1.7, 0.09, 0.03 }, { 0, 0.58 + i * 0.12, -0.23 - i * 0.025 }, hex("#A97B4E"), "Wood", { shadow = true }, { 0, -12 }) end
	for _, s in { -1, 1 } do
		b.tube("GardenBenchLeg", { { s * 0.7, -0.03, 0.2 }, { s * 0.7, 0.42, 0.18 }, { s * 0.7, 0.43, -0.18 }, { s * 0.7, 0.88, -0.31 } }, 0.05, DARK, "Metal", 3)
		b.rod("GardenBenchLeg", { s * 0.7, -0.03, -0.24 }, { s * 0.7, 0.43, -0.16 }, 0.05, DARK, "Metal")
	end
	R.bin(cf(-2.45, 0, 4.55), g, hex("#3B424B"), 0.75)
	pole("Flagpole", 0.08, 6.5, -2.6, 3.2, 7.2, STEEL, "Metal")
	p.ball("FlagTop", 0.13, { -2.6, 6.5, 7.2 }, hex("#D9B23A"), "Metal")
	for i = 0, 7 do -- a waving flag in narrow strips
		local x, z, a = -2.5 + i * 0.19, 7.2 + 0.07 * math.sin(i * 0.95), 24 * math.cos(i * 0.95)
		for k, c in { hex("#2F7F6B"), kit.colors.white, hex("#E8B23A") } do p.box("Flag", { 0.205, 0.3, 0.012 }, { x + 0.095, 6.2 - (k - 1) * 0.3 - i * 0.012, z }, c, "Fabric", nil, { -a }) end
	end
	for i = 0, 2 do p.tube("BikeStand", { { 2.55 + i * 0.7, 0, 1.0 }, { 2.55 + i * 0.7, 0.75, 1.0 }, { 2.55 + i * 0.7, 0.75, 1.7 }, { 2.55 + i * 0.7, 0, 1.7 } }, 0.045, STEEL, "Metal", 3) end
	R.bike(cf(3.4, 0, 1.55, 3), g, hex("#2F6E9E"))
	R.bike(cf(4.1, 0, 1.6, -4), g, hex("#B33A3A"))
end
-- houses across the street and behind the oak, only scenery
group("Town")
do
	local g = here
	local red, brown, grey = hex("#9A4B38"), hex("#6E4238"), hex("#54524F")
	for i, h in {
		{ -17, 26, 0, "#EADBB8", red, 7.5, 2.9 }, { -5, 27, 3, "#DEE0DB", brown, 8.5, 3.0 }, { 11.5, 26.5, -2, "#C6D6DA", red, 7.5, 2.9 }, { 24, 27, 2, "#E8CFBC", grey, 9, 3.1 }, { -29, 27, -3, "#D9E0CE", brown, 8, 2.9 }, 
		{ -31, 6, -90, "#DEE0DB", red, 8, 3 }, { -33, -6.5, -86, "#EADBB8", brown, 8.5, 2.9 }, { -32, -18, -95, "#C6D6DA", red, 7.5, 3 }, 
	} do
		R.house(cf(h[1], 0, h[2], h[3]), g, { wall = hex(h[4]), roofColor = h[5], w = h[6], h = h[7], roof = 1.9 + (i % 3) * 0.25, shutter = ({ hex("#5D7566"), hex("#7A4238"), hex("#4B5F78") })[i % 3 + 1] })
	end
	for _, f in { { -21, -13 }, { -9, -1.5 }, { 7.6, 15.5 }, { 19.5, 28.5 } } do R.fence(g, cf(0, 0, 20.3), f[1], f[2], 0.8) end
	-- church in the distance
	local p, rnd = R.on(g, cf(-41, 0, -13, -80)), R.random(303)
	p.box("Church", { 6, 5, 11 }, { 0, 2.5, 5 }, hex("#E6E2D8"), "Plaster", { shadow = true })
	for _, s in { -1, 1 } do p.box("ChurchRoof", { 11.4, 3.4, 3.3 }, { s * 1.65, 6.7, 5 }, brown, nil, { class = "WedgePart" }, { -s * 90 }) end
	p.box("ChurchTower", { 3, 11, 3 }, { 0, 5.5, -1.4 }, hex("#E6E2D8"), "Plaster", { shadow = true })
	for i = 0, 6 do p.box("ChurchSpire", { 3.3 - i * 0.46, 0.75, 3.3 - i * 0.46 }, { 0, 11.3 + i * 0.72, -1.4 }, hex("#4E5F58")) end
	p.box("ChurchWindow", { 0.8, 1.6, 0.05 }, { 0, 8.6, -2.92 }, hex("#2A3038"))
	-- hills with woods on top, paler with the distance
	for i, b in { { -58, -38, 40 }, { -20, -62, 56 }, { 40, -56, 50 }, { -74, 6, 46 }, { 72, 5, 44 }, { -30, 78, 50 }, { 34, 80, 56 }, { -62, 46, 40 }, { 68, 48, 40 } } do
		part("Hill", { b[3], b[3], b[3] }, b[1], -b[3] * 0.34, b[2], if i % 2 == 0 then hex("#7FA47F") else hex("#89AC83"), "Grass", { shape = "Ball", collide = false, shadow = false })
		local q = R.on(g, cf(b[1], -b[3] * 0.34, b[2]))
		for _ = 1, 7 do
			local a, u = rnd(0, math.pi * 2), rnd(0.02, 0.36)
			local r = b[3] / 2 * 0.99
			q.at(r * math.sin(u) * math.cos(a), r * math.cos(u), r * math.sin(u) * math.sin(a)).box("FarTree", { rnd(1.6, 3.2), rnd(2.4, 4.4), rnd(1.6, 3.2) }, { 0, 0.8, 0 }, ({ hex("#5A8264"), hex("#64906B"), hex("#527A5E") })[math.floor(rnd() * 3) + 1], "LeafyGrass", nil, { rnd(0, 90), 0, 0 })
		end
	end
	for i, t in { { -24, -21, 8 }, { -26.5, -12.5, 6.5 }, { -25, 0, 7 }, { -27, 12, 8 }, { -23.5, -25, 9 }, { -18, -23, 7.5 }, { -10, -24, 8.5 }, { -2, -22, 7 }, { 6, -24, 9 }, { 13, -22, 7.5 }, { 19, -19, 8 }, { 22, -13, 6.5 }, { 21, 0, 7 }, { 23, 13, 6 }, { -23, 16, 5.5 } } do
		R.pine(cf(t[1], 0, t[2]), g, t[3], i * 57 + 3)
	end
end

-- the Old Oak, far enough away that the whole tree shows in the control room window
group("OldOak")
local OAKX, OAKZ = -17.0, -7.2
local catSpot
do
	local g = here
	local p, rnd = R.on(g, cf(OAKX, 0, OAKZ)), R.random(555)
	local bark, bark2, solid = hex("#5E4430"), hex("#6D5039"), { collide = true, shadow = true }
	p.cyl("OakTrunk", 1.2, 1.3, { 0, 0.6, 0 }, bark, "Wood", solid)
	p.rod("OakTrunk", { 0, 1.1, 0 }, { 0.08, 2.5, -0.05 }, 1.02, bark, "Wood", solid)
	for i = 0, 7 do -- bark ribs that run into the roots
		local a = i * 0.785
		local x, z = math.cos(a), math.sin(a)
		p.tube("OakRoot", { { x * (1.15 + (i % 3) * 0.2), -0.08, z * (1.15 + (i % 3) * 0.2) }, { x * 0.72, 0.2, z * 0.72 }, { x * 0.54, 0.8, z * 0.54 }, { x * 0.44 + 0.05, 2.3, z * 0.44 } }, 0.24, if i % 2 == 0 then bark2 else bark, "Wood", 2)
	end
	p.rod("OakHole", { 0.5, 1.45, 0.24 }, { 0.6, 1.46, 0.27 }, 0.26, hex("#241A12"))
	local function limb(pts, d) -- thinner towards the tip
		for i = 1, #pts - 1 do
			p.rod("OakBranch", pts[i], pts[i + 1], d * (1 - (i - 1) / (#pts - 1) * 0.6), bark2, "Wood", { shadow = true })
			p.ball("OakBranch", d * (1 - (i - 1) / (#pts - 1) * 0.6), pts[i], bark2, "Wood")
		end
	end
	-- the bare branch towards the window: here the cat sits
	limb({ { 0.1, 2.2, 0.2 }, { 0.9, 2.55, 0.7 }, { 1.8, 2.66, 1.15 }, { 2.7, 2.7, 1.45 }, { 3.4, 2.86, 1.6 } }, 0.42)
	for _, t in { { { 2.7, 2.7, 1.45 }, { 3.0, 3.05, 1.75 } }, { { 1.8, 2.66, 1.15 }, { 2.0, 3.1, 0.95 } }, { { 3.0, 2.77, 1.52 }, { 3.35, 2.6, 1.3 } } } do p.rod("OakTwig", t[1], t[2], 0.07, bark2, "Wood") end
	catSpot = cf(OAKX + 2.25, 2.8, OAKZ + 1.3, -90) -- looks to the window (+X)
	limb({ { 0, 2.3, -0.2 }, { 0.5, 3.1, -1.1 }, { 0.8, 3.8, -2.1 }, { 0.9, 4.6, -2.8 } }, 0.44)
	limb({ { -0.1, 2.3, 0 }, { -1.0, 3.0, 0.3 }, { -1.9, 3.8, 0.5 } }, 0.44)
	limb({ { 0.05, 2.4, 0 }, { 0.1, 3.4, 0.2 }, { 0, 4.6, 0.3 }, { 0.1, 5.8, 0.2 } }, 0.55)
	limb({ { -0.1, 2.4, 0.2 }, { -0.4, 3.2, 1.2 }, { -0.3, 4.0, 2.2 } }, 0.4)
	R.crown(g, cf(OAKX, 0, OAKZ), { { 0, 5.5, 0, 3.6 }, { 0.4, 4.6, 2.5, 2.7 }, { 0.5, 4.7, -2.7, 2.9 }, { 1.7, 4.9, 0.1, 2.4 }, { -2.1, 4.6, 0.4, 3.0 }, { 0.2, 6.9, 0.5, 2.7 }, { 0.4, 6.2, -1.8, 2.5 }, { 0.1, 6.1, 2.0, 2.5 }, { 0.8, 3.9, -3.6, 1.7 } }, 17, 77, R.greens.oak)
	-- bench, sign
	for i = 0, 3 do p.box("OakBench", { 0.09, 0.035, 1.8 }, { 2.0 + i * 0.105, 0.44, -0.9 }, hex("#8E6239"), "Wood", { collide = true, shadow = true }) end
	for _, z in { -1.55, -0.25 } do p.box("OakBenchLeg", { 0.36, 0.45, 0.09 }, { 2.15, 0.2, z }, hex("#7C7F83"), "Concrete") end
	local s = p.at(3.6, 0, 2.3, 90)
	for _, x in { -0.45, 0.45 } do s.rod("OakSignPost", { x, -0.05, -0.06 }, { x, 1.4, -0.06 }, 0.08, bark, "Wood") end
	local board = s.box("OakSign", { 1.2, 0.5, 0.05 }, { 0, 1.1, 0 }, hex("#5E452F"), "Wood", { shadow = true })
	kit.text(board, { text = "Old Oak", face = "Back", color = hex("#F3E9D2"), pps = 80, size = 0.6 })
	s.box("OakSignRoof", { 1.4, 0.04, 0.26 }, { 0, 1.42, 0.0 }, bark2, "Wood")
end

-- ================= invisible border =================
group("Border")
local invisible = { transparency = 1, shadow = false }
local X0, X1, Z0, Z1 = -21, 16, -16, 19
for _, b in { { X0 - 0.5, X0, Z0, Z1 }, { X1, X1 + 0.5, Z0, Z1 }, { X0, X1, Z0 - 0.5, Z0 }, { X0, X1, Z1, Z1 + 0.5 } } do
	local w = span("BorderWall", b[1], b[2], -1, 14, b[3], b[4], kit.colors.white, nil, invisible)
	w.CanQuery = false
end

-- ================= anchors =================
local anchors = group("Anchors")
local function anchor(tag, attrs, c, size) return kit.anchor(tag, attrs, c, anchors, size) end
anchor("Waypoint", { Id = "BuildDesk" }, cf(0, 1.1, -7.6))
frame = SHELF
anchor("Waypoint", { Id = "DeviceShelf" }, cf(4.0, 1.1, -6.9))
anchor("Interact", { Action = "Devices", Prompt = "Devices" }, cf(4.4, 1.2, -6.9))
frame = CFrame.new()
anchor("Waypoint", { Id = "ServerRack" }, cf(7.3, 1.1, -7.0))
anchor("Interact", { Action = "ServerRack", Prompt = "ServerRack" }, cf(7.8, 1.3, -7.0))
anchor("Waypoint", { Id = "TestPhone" }, cf(2.2, 1.1, -6.05))
-- the player walks here: beside the "Drive home" prompt, outside the van
anchor("Waypoint", { Id = "VanMusterstadt" }, cf(3.2, 1.1, 5.4))
-- pivot the van to this one (vans.luau): on the ground, the van looks where the marker looks (to the building)
anchor("VanSpot", { Id = "Musterstadt" }, cf(5.3, 0, 6.4))
-- place for the cat on the branch, 2.8 m up, looks to the control room window
anchor("CatSpot", { Id = "OldOak" }, catSpot)
anchor("Interact", { Action = "BuildDesk", Prompt = "BuildDesk" }, cf(0, 1.0, -7.75))
anchor("Interact", { Action = "TestPhone", Prompt = "TestPhone" }, cf(2.2, 1.0, -6.7))
anchor("Interact", { Action = "ReturnHome", Prompt = "ReturnHome" }, cf(4.0, 1.2, 5.4))
anchor("Spawn", { Id = "Musterstadt" }, cf(0, 0.9, 5))
anchor("NPC", { Id = "Dispatcher" }, cf(-2.0, 0, -6.4, 190))
anchor("Ambience", { Id = "ControlRoom" }, cf(0, H / 2, -8), { 10, H, 7.9 })
anchor("Ambience", { Id = "ServerRoom" }, cf(7.05, H / 2, -6.6), { 3.9, H, 5 })
anchor("Ambience", { Id = "Kitchen" }, cf(-3.5, H / 2, -2), { 3, H, 3.9 })
anchor("Ambience", { Id = "Lobby" }, cf(3.5, H / 2, -2), { 11, H, 3.9 })
anchor("Ambience", { Id = "Outside" }, cf(-2.5, 7, 9.7), { 37, 15, 19 })

local n = 0
for _, d in root:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
kit.save(root, "assets/maps/Musterstadt.rbxm")
print("Musterstadt.rbxm written, parts:", n)

