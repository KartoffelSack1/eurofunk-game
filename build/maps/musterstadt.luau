-- Musterstadt: a small invented control center. Run from the project folder: lune run build/maps/musterstadt.luau
-- Local meters: entrance door = (0,0,0), inside is -Z, street is +Z. World offset: 2000 studs on X.
local kit = require("../lib/kit")
local edesk = require("../lib/edesk")
local roblox = kit.roblox
local CFrame, Color3, Instance, Vector3, Enum = roblox.CFrame, roblox.Color3, roblox.Instance, roblox.Vector3, roblox.Enum
local hex = Color3.fromHex
local OX = 2000 / kit.S

local WALL, CARPET, ACCENT = hex("#ECEBE6"), hex("#3A3F45"), hex("#5B7083")
local TRIM, WOOD, STEEL, DARK = hex("#D3D2CC"), hex("#C9A67C"), hex("#A9AFB7"), hex("#2A2E34")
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
local glass = { transparency = 0.72, shadow = false }
local up = { 0, 0, 90 } -- cylinder standing up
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
span("FloorControl", -5, 5, -0.02, 0, -12, -4, CARPET, "Fabric")
span("FloorLobby", -5, 3.2, -0.02, 0, -4, 0, hex("#B9BCBF"), "SmoothPlastic")
span("FloorMeeting", 3.2, 9, -0.02, 0, -4, 0, hex("#55606B"), "Fabric")
around("FloorServer", 5, 9, -0.02, 0, -9.2, -4, hex("#B9BEC3"), "SmoothPlastic")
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
span("WindowSill", -5, -4.78, 0.78, 0.82, -9.4, -4.8, kit.colors.white)
-- glass meeting room front (x = 3.2) with an opening z -2.5 .. -1.5
window("z", -4, -2.5, 0, 2.5, 3.2, 0)
window("z", -1.5, 0, 0, 2.5, 3.2, 0)
span("Header", 3.14, 3.26, 2.5, H, -4, 0, WALL)
for _, r in { { -4, -2.5 }, { -1.5, 0 } } do -- frosted strip so nobody walks into the glass
	span("Frosted", 3.17, 3.23, 1.05, 1.3, r[1] + 0.06, r[2] - 0.06, ACCENT, nil, { transparency = 0.35, collide = false, shadow = false })
end

-- accents: skirting and a blue-grey band
group("Trim")
span("AccentWall", -5, 5, 0, H, -12, -11.96, ACCENT)
span("Skirting", -4.99, -4.96, 0, 0.1, -12, -4.1, DARK, nil, soft)
span("Skirting", 4.96, 4.99, 0, 0.1, -12, -5.7, DARK, nil, soft)
span("Band", 4.965, 4.995, 1.0, 1.12, -11.95, -8.72, ACCENT, nil, soft)
span("Band", -4.99, -4.965, 1.0, 1.12, -4.75, -4.1, ACCENT, nil, soft)
for i = 0, 5 do -- acoustic panels beside the video wall
	span("Acoustic", -4.85 + i * 0.36, -4.6 + i * 0.36, 0.5, 2.9, -11.96, -11.92, hex("#6E8396"), "Fabric", soft)
	span("Acoustic", 2.8 + i * 0.36, 3.05 + i * 0.36, 0.5, 2.9, -11.96, -11.92, hex("#6E8396"), "Fabric", soft)
end

-- ================= doors =================
group("Doors")
local function door(name, x, z, ry, w, h, leafColor, material, transparency)
	local m = kit.group(name, here)
	local c = cf(x, 0, z, ry)
	local function add(n, s, px, py, pz, col, mat, e)
		local p = { name = n, size = s, cf = c * kit.cf(px, py, pz), color = col, material = mat, parent = m }
		for k, v in e or {} do p[k] = v end
		return kit.part(p)
	end
	local leaf = add("Leaf", { w, h, 0.05 }, 0, h / 2, 0, leafColor, material, { transparency = transparency or 0 })
	add("FrameL", { 0.06, h + 0.06, 0.16 }, -w / 2 - 0.03, (h + 0.06) / 2, 0, DARK, "Metal")
	add("FrameR", { 0.06, h + 0.06, 0.16 }, w / 2 + 0.03, (h + 0.06) / 2, 0, DARK, "Metal")
	add("FrameT", { w + 0.12, 0.06, 0.16 }, 0, h + 0.03, 0, DARK, "Metal")
	m.PrimaryPart = leaf
	return m, leaf, add
end
local entry, _, _ = door("EntranceDoor", 0, 0.1, 0, 1.76, 2.26, kit.colors.glass, "Glass", 0.6)
entry:AddTag("Door")
local control = door("ControlRoomDoor", 0, -4.05, 0, 1.76, 2.26, kit.colors.glass, "Glass", 0.6)
control:AddTag("Door")
local function handles(leaf, c) -- both sides; children of the leaf, so they swing with it
	for _, k in { -1, 1 } do
		kit.part({ name = "Handle", size = { 0.13, 0.025, 0.03 }, cf = c * kit.cf(0.32, 1.05, k * 0.06), color = STEEL, material = "Metal", collide = false, shadow = false, parent = leaf })
	end
end
local GREY_DOOR = hex("#6E7883")
local server, serverLeaf = door("ServerDoor", 5.05, -5.1, 90, 0.88, 2.06, GREY_DOOR, "Metal")
server:AddTag("Door")
handles(serverLeaf, cf(5.05, 0, -5.1, 90))
for _, k in { -1, 1 } do
	local plate = kit.part({ name = "DoorSign", size = { 0.5, 0.15, 0.01 }, cf = cf(5.05 + k * 0.032, 1.6, -5.1, 90), color = kit.colors.white, collide = false, shadow = false, parent = serverLeaf })
	kit.text(plate, { text = "Serverraum", face = if k < 0 then "Front" else "Back", pps = 120, size = 0.75 })
end
local storage, storageLeaf = door("StorageDoor", 5.85, -9.15, 0, 0.88, 2.06, GREY_DOOR, "Metal")
storage:AddTag("LockedDoor")
storage:SetAttribute("Room", "Storage")
handles(storageLeaf, cf(5.85, 0, -9.15))
kit.text(kit.part({ name = "DoorSign", size = { 0.4, 0.15, 0.01 }, cf = cf(5.85, 1.6, -9.118), color = kit.colors.white, collide = false, shadow = false, parent = storageLeaf }), { text = "Lager", face = "Back", pps = 120, size = 0.75 })

-- ================= video wall =================
group("VideoWallFrame")
part("Back", { 5, 1.55, 0.1 }, 0, 1.95, -11.91, hex("#15181C"))
local vw = part("VideoWall", { 4.8, 1.35, 0.04 }, 0, 1.95, -11.845, hex("#101720"), nil, { shadow = false })
vw.Parent = root
do
	local E, u = edesk, edesk.screenColors
	local g = E.screen(vw, "Back", 60)
	local map = E.box(g, 0, 0, 0.62, 1, u.land)
	E.drawMap(map, { { 0.26, 0.4, u.red, "Birch Lane", s = 0.034 }, { 0.1, 0.8, hex("#2F8F4E"), "Old Oak", s = 0.034 }, { 0.46, 0.13, u.blue, "Mill Bridge", s = 0.034 },
		{ 0.6, 0.72, u.amber, "Town Hall", s = 0.034 } })
	E.box(g, 0.62, 0, 0.004, 1, u.bg)
	E.box(g, 0.624, 0, 0.376, 0.15, u.bar)
	E.txt(g, 0.64, 0.035, 0.24, 0.085, "Leitstelle Musterstadt")
	E.txt(g, 0.88, 0.04, 0.105, 0.075, "quiet day", u.dim, "Right")
	for i, r in { { u.red, "Fire alarm", "Birch Lane" }, { u.amber, "Cat in tree", "Old Oak" }, { u.blue, "Water leak", "Mill Bridge" }, { u.green, "Test case", "Town Hall" } } do
		local y = 0.19 + (i - 1) * 0.135
		E.box(g, 0.64, y, 0.345, 0.115, u.row, 0.12)
		E.box(g, 0.64, y, 0.008, 0.115, r[1])
		E.txt(g, 0.66, y + 0.02, 0.16, 0.075, r[2])
		E.txt(g, 0.82, y + 0.027, 0.155, 0.06, r[3], u.dim, "Right")
	end
	for i, r in { { "Fire", "3", u.red }, { "Rescue", "2", u.green }, { "Free", "6", u.blue } } do
		local x = 0.64 + (i - 1) * 0.118
		E.box(g, x, 0.76, 0.109, 0.2, u.row, 0.12)
		E.txt(g, x + 0.01, 0.785, 0.089, 0.1, r[2], r[3], "Center")
		E.txt(g, x + 0.01, 0.89, 0.089, 0.055, r[1], u.dim, "Center")
	end
end
for _, x in { -1.2, 0, 1.2 } do part("Seam", { 0.008, 1.35, 0.005 }, x, 1.95, -11.823, hex("#0A0C0F"), nil, soft) end
part("Seam", { 4.8, 0.008, 0.005 }, 0, 1.95, -11.823, hex("#0A0C0F"), nil, soft)
kit.text(part("WallClock", { 1.0, 0.24, 0.05 }, 0, 2.92, -11.93, hex("#15181C"), nil, soft), { text = "09 : 41", face = "Back", color = hex("#FF5A5A"), pps = 80, size = 0.9 })

-- ================= desks =================
local function chair(c, color)
	local function a(n, s, x, y, z, col, mat, e, rx) return at(n, s, c * kit.cf(x, y, z, 0, rx), col, mat, e) end
	a("Seat", { 0.5, 0.09, 0.48 }, 0, 0.48, 0, color, "Fabric")
	a("Backrest", { 0.46, 0.6, 0.07 }, 0, 0.88, 0.25, color, "Fabric", nil, 8)
	a("Headrest", { 0.28, 0.14, 0.06 }, 0, 1.27, 0.3, DARK, "Fabric")
	at("Stem", { 0.36, 0.07, 0.07 }, c * kit.cf(0, 0.27, 0, 0, 0, 90), STEEL, "Metal", { shape = "Cylinder" })
	a("BaseA", { 0.6, 0.05, 0.07 }, 0, 0.08, 0, DARK)
	a("BaseB", { 0.07, 0.05, 0.6 }, 0, 0.08, 0, DARK)
	for _, s in { -1, 1 } do a("Armrest", { 0.06, 0.04, 0.3 }, s * 0.28, 0.7, 0.02, DARK) end
end
local function oldDesk(name, c, items)
	local g = group(name)
	local function a(n, s, x, y, z, col, mat, e, ry, rx) return at(n, s, c * kit.cf(x, y, z, ry, rx), col, mat, e) end
	a("Top", { 2.0, 0.045, 0.9 }, 0, 0.735, 0, hex("#CBB593"), "Wood")
	a("Side", { 0.04, 0.71, 0.8 }, -0.94, 0.355, 0, hex("#B7BBC0"))
	a("Drawers", { 0.42, 0.62, 0.7 }, 0.74, 0.4, -0.02, hex("#B7BBC0"))
	for i = 0, 2 do a("DrawerLine", { 0.16, 0.02, 0.02 }, 0.74, 0.24 + i * 0.19, 0.34, DARK, nil, soft) end
	a("Modesty", { 1.9, 0.45, 0.03 }, 0, 0.5, -0.38, hex("#A5AAB0"))
	for i, s in { -1, 1 } do -- two thick older screens
		local m = c * kit.cf(s * 0.33, 1.05, -0.2, -s * 12)
		at("OldBezel", { 0.56, 0.42, 0.07 }, m, hex("#C9C7BE"))
		at("OldTube", { 0.4, 0.3, 0.12 }, m * kit.cf(0, 0, -0.09), hex("#B4B2A9"))
		at("OldFoot", { 0.24, 0.1, 0.18 }, m * kit.cf(0, -0.245, 0), hex("#B4B2A9"))
		local scr = at("OldScreen", { 0.49, 0.35, 0.01 }, m * kit.cf(0, 0, 0.036), hex("#101720"), nil, soft)
		edesk.pages[if i == 1 then items.page else 2](edesk.screen(scr, "Back", 130))
	end
	a("Keyboard", { 0.44, 0.025, 0.15 }, 0, 0.77, 0.18, hex("#C9C7BE"))
	a("Mouse", { 0.06, 0.03, 0.1 }, 0.34, 0.772, 0.2, hex("#C9C7BE"))
	at("Mug", { 0.1, 0.08, 0.08 }, c * kit.cf(-0.55, 0.807, 0.15, 0, 0, 90), items.mug, nil, { shape = "Cylinder" })
	at("Coffee", { 0.005, 0.065, 0.065 }, c * kit.cf(-0.55, 0.859, 0.15, 0, 0, 90), hex("#4A2C1A"), nil, { shape = "Cylinder", collide = false })
	a("Notebook", { 0.2, 0.02, 0.27 }, -0.8, 0.768, 0.2, items.book, nil, nil, 12)
	a("Pen", { 0.012, 0.012, 0.15 }, -0.79, 0.785, 0.2, DARK, nil, soft, 30)
	for i, col in { hex("#FFE36B"), hex("#FF9FB5"), hex("#A8E6A1") } do a("StickyNote", { 0.075, 0.075, 0.004 }, -0.52 + i * 0.09, 0.9, -0.137 + i * 0.018, col, nil, soft, 12) end
	-- headset
	a("HeadsetBand", { 0.18, 0.02, 0.03 }, 0.72, 0.93, 0.0, DARK, nil, soft)
	for _, s in { -1, 1 } do at("HeadsetCup", { 0.04, 0.09, 0.09 }, c * kit.cf(0.72 + s * 0.09, 0.87, 0), DARK, nil, { shape = "Cylinder", collide = false }) end
	a("HeadsetStand", { 0.03, 0.17, 0.03 }, 0.72, 0.84, 0, STEEL, "Metal", soft)
	return a, g
end
local lc, rc = cf(-3.35, 0, -9.0, -16), cf(3.35, 0, -9.0, 16)
local a = oldDesk("OldDeskLeft", lc, { page = 1, mug = RED, book = ACCENT })
a("PlantPot", { 0.13, 0.12, 0.13 }, 0.93, 0.815, -0.3, kit.colors.white)
for i = 0, 3 do a("PlantLeaf", { 0.05, 0.26, 0.05 }, 0.93, 0.97, -0.3, hex("#4C9A57"), nil, soft, i * 90, 22) end
a("LunchBox", { 0.22, 0.09, 0.15 }, -0.82, 0.8, -0.2, hex("#5FB8A8"))
chair(lc * kit.cf(0.1, 0, 0.85, 25), ACCENT)
a = oldDesk("OldDeskRight", rc, { page = 4, mug = hex("#3B6FB5"), book = hex("#D98B3A") })
a("Tissues", { 0.23, 0.08, 0.12 }, -0.82, 0.798, -0.2, hex("#8FC1E3"))
a("Tissue", { 0.06, 0.06, 0.02 }, -0.82, 0.86, -0.2, kit.colors.white, nil, soft, 20)
a("PaperTray", { 0.24, 0.1, 0.3 }, 0.8, 0.81, -0.27, DARK)
a("Paper", { 0.21, 0.02, 0.29 }, 0.8, 0.868, -0.26, kit.colors.white, nil, soft)
at("ToyDuck", { 0.09, 0.09, 0.09 }, rc * kit.cf(0.45, 0.8, 0.3), hex("#FFD23F"), nil, { shape = "Ball" })
at("ToyDuckHead", { 0.06, 0.06, 0.06 }, rc * kit.cf(0.45, 0.865, 0.325), hex("#FFD23F"), nil, { shape = "Ball" })
at("ToyDuckBill", { 0.025, 0.012, 0.03 }, rc * kit.cf(0.45, 0.86, 0.36), hex("#F08A24"), nil, soft)
chair(rc * kit.cf(-0.1, 0, 0.85, -20), ACCENT)

-- the empty middle place: the new desk, complete; the client hides and reveals the 7 models
local desk = edesk.build(cf(0, 0, -8.5), root, { name = "BuildDesk" })
for _, d in desk:GetDescendants() do
	if d.Name == "PortRadio" or d.Name == "PortPhone" then
		d:AddTag("Port")
		d:SetAttribute("Id", d.Name:sub(5))
	end
end
group("BuildPlace")
span("NewCarpet", -1.75, 1.75, 0, 0.012, -9.4, -7.1, hex("#454C54"), "Fabric", soft)
for _, s in { -1, 1 } do -- floor tape: "the desk goes here"
	span("Tape", s * 1.72 - 0.03, s * 1.72 + 0.03, 0.01, 0.018, -9.4, -7.1, AMBER, nil, soft)
	span("Tape", -1.75, 1.75, 0.01, 0.018, -8.25 + s * 1.12 - 0.03, -8.25 + s * 1.12 + 0.03, AMBER, nil, soft)
end
span("FloorSocket", -0.2, 0.2, 0.01, 0.022, -8.55, -8.25, STEEL, "Metal", soft)
chair(cf(1.2, 0, -5.9, 215), RED)

-- test phone on a small cabinet between the desks
group("TestPhoneTable")
span("Cabinet", 1.98, 2.42, 0, 0.7, -6.95, -6.5, WALL)
span("CabinetTop", 1.95, 2.45, 0.7, 0.735, -6.98, -6.47, WOOD, "Wood")
span("CabinetLine", 2.0, 2.4, 0.33, 0.345, -6.5, -6.49, STEEL, nil, soft)
local function phone(name, c, color)
	local m = kit.group(name, here)
	local function a2(n, s, x, y, z, col, mat, rx) return kit.part({ name = n, size = s, cf = c * kit.cf(x, y, z, 0, rx), color = col, material = mat, parent = m }) end
	local b = a2("Body", { 0.3, 0.06, 0.24 }, 0, 0.05, 0, color, nil, 14)
	a2("Handset", { 0.07, 0.055, 0.25 }, -0.11, 0.1, 0, DARK, nil, 14)
	local s = a2("Display", { 0.15, 0.01, 0.07 }, 0.05, 0.092, -0.065, hex("#BEE8D4"), nil, 14)
	edesk.txt(edesk.screen(s, "Top", 160, hex("#17392C")), 0.05, 0.2, 0.9, 0.6, "ready", hex("#7DF0B4"), "Center")
	local k = a2("Keys", { 0.15, 0.01, 0.11 }, 0.05, 0.072, 0.04, color, nil, 14)
	local g = edesk.screen(k, "Top", 120, color)
	for r = 0, 2 do for q = 0, 2 do edesk.box(g, 0.05 + q * 0.32, 0.06 + r * 0.32, 0.26, 0.25, kit.colors.white, 0.25) end end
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
local RACK, GEAR, FACE, YELLOW = hex("#24282E"), hex("#3A4149"), hex("#4A525C"), hex("#F2C230")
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
	local g = edesk.screen(span("VentTile", 7.22, 7.78, 0, 0.004, z + 0.02, z + 0.58, hex("#A3A9AF"), nil, soft), "Top", 40, hex("#A3A9AF"))
	for a1 = 0, 6 do for b1 = 0, 3 do edesk.box(g, 0.08 + b1 * 0.22, 0.07 + a1 * 0.13, 0.17, 0.05, hex("#4C5259"), 0.5) end end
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
local function gear(kind, z, y, h, seed) -- one unit; its face is drawn, so it costs one part
	local p = span(kind, RX + 0.09, RX1 - 0.1, y, y + h, z - 0.32, z + 0.32, GEAR, nil, { shadow = false })
	local g = edesk.screen(p, "Left", 70, FACE)
	local b, k = edesk.box, edesk.screenColors
	b(g, 0, 0, 1, 0.05, hex("#697380"))
	b(g, 0, 0.95, 1, 0.05, hex("#1B1F24"))
	if kind == "Server" then
		for i = 0, 5 do
			b(g, 0.04 + i * 0.115, 0.2, 0.1, 0.6, hex("#1D2126"))
			b(g, 0.05 + i * 0.115, 0.62, 0.02, 0.1, if (i + seed) % 5 == 0 then k.amber else k.green)
		end
		for i = 0, 3 do b(g, 0.76, 0.24 + i * 0.15, 0.13, 0.06, hex("#262B31")) end
		b(g, 0.92, 0.3, 0.035, 0.36, if seed % 4 == 1 then k.blue else k.green, 0.4)
	elseif kind == "Storage" then
		for r1 = 0, 1 do for i = 0, 7 do
			b(g, 0.03 + i * 0.118, 0.1 + r1 * 0.42, 0.107, 0.37, hex("#1D2126"))
			b(g, 0.045 + i * 0.118, 0.14 + r1 * 0.42, 0.018, 0.08, if (i * 3 + r1 + seed) % 7 == 0 then k.amber else k.blue)
		end end
	elseif kind == "Switch" then
		for r1 = 0, 1 do for i = 0, 11 do
			b(g, 0.13 + i * 0.07, 0.2 + r1 * 0.34, 0.055, 0.26, hex("#14171B"))
			b(g, 0.13 + i * 0.07, 0.13 + r1 * 0.68, 0.02, 0.06, if (i * 5 + r1 * 3 + seed) % 4 == 0 then k.amber else k.green)
		end end
		b(g, 0.03, 0.3, 0.05, 0.35, k.blue)
	elseif kind == "PatchPanel" then
		for i = 0, 11 do b(g, 0.06 + i * 0.075, 0.38, 0.055, 0.42, hex("#14171B")) b(g, 0.06 + i * 0.075, 0.14, 0.055, 0.14, kit.colors.white) end
	else -- Blank
		for i = 0, 11 do b(g, 0.1 + i * 0.068, 0.25, 0.04, 0.5, hex("#2E343B"), 0.4) end
	end
	return p
end
-- short loops from a patch panel down to the switch below it (closed racks)
local function loops(z, yTop, yBottom, colors)
	for i, c in colors do
		local lz = z - 0.27 + (i - 1) * 0.54 / (#colors - 1)
		span("PatchLoop", RX + 0.07, RX + 0.09, yBottom, yTop, lz - 0.009, lz + 0.009, c, nil, soft)
	end
end
local W2 = hex("#D7DBE0")
span("AccentWall", 8.97, 9, 0, H, -9.1, -4.1, ACCENT, nil, soft)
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
	-- bundle from the tray into the roof
	for k, c in { BLUE, W2, if open then RED else AMBER } do pole("RackDrop", 0.05, 0.5, 8.4, 2.35, z - 0.14 + k * 0.07, c, nil, soft) end
	-- door: glass in a metal frame, hinge at the -Z edge
	local hinge = cf(RX - 0.005, 0, z - 0.39, if open then -160 else 0)
	local function d(n, y0, y1, z0, z1, color, material, e)
		local p = { name = n, size = { 0.025, y1 - y0, z1 - z0 }, cf = hinge * kit.cf(-0.015, (y0 + y1) / 2, (z0 + z1) / 2), color = color, material = material, collide = false, shadow = false, parent = here }
		for key, v in e or {} do p[key] = v end
		return kit.part(p)
	end
	d("DoorGlass", 0.2, 1.96, 0.05, 0.73, hex("#8FB4C6"), "Glass", { transparency = 0.82 })
	d("DoorFrame", 0.14, 0.2, 0, 0.78, RACK, "Metal")
	d("DoorFrame", 1.96, 2.02, 0, 0.78, RACK, "Metal")
	d("DoorFrame", 0.2, 1.96, 0, 0.05, RACK, "Metal")
	d("DoorFrame", 0.2, 1.96, 0.73, 0.78, RACK, "Metal")
	d("DoorGrip", 0.98, 1.16, 0.74, 0.77, STEEL, "Metal", { size = { 0.06, 0.18, 0.025 } })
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
	local gm = edesk.screen(mid, "Left", 70, hex("#1B1F24"))
	for i = 0, 15 do edesk.box(gm, 0.03 + i * 0.06, 0.12, 0.03, 0.76, hex("#2B3138"), 0.4) end
	local gt, gl = edesk.screen(top, "Left", 130, FACE), edesk.screen(low, "Left", 130, FACE)
	for i, c in CABLES do
		local u = 0.02 + (i - 1) * 0.194
		edesk.box(gt, u, 0.06, 0.184, 0.34, kit.colors.white)
		edesk.txt(gt, u + 0.008, 0.08, 0.168, 0.3, c[3], hex("#1A1D21"), "Center")
		edesk.box(gt, u + 0.047, 0.48, 0.09, 0.42, hex("#0E1013"))
		edesk.box(gl, u + 0.047, 0.1, 0.09, 0.42, hex("#0E1013"))
		edesk.box(gl, u + 0.03, 0.68, 0.124, 0.18, c[2], 0.3)
		-- the cable: one long part with the id as name, its ends and plugs are children of it
		local pz = z - 0.32 + 0.64 * (u + 0.092)
		local x, t = PX - 0.085, 0.024
		local lean = (3 - i) * 0.012
		-- a slack cable: upper half (the main part) and lower half meet a little further out
		local tilt = math.deg(math.atan(0.05 / 0.18))
		local main = at("Cable_" .. c[1], { 0.192, t, t }, cf(x - 0.025, 1.575, pz + lean, 0, 0, 90 - tilt), c[2], nil, { shape = "Cylinder", collide = false, shadow = false })
		local function child(n, size, cx, cy, ry, rz, shape, color)
			kit.part({ name = n, size = size, cf = cf(cx, cy, pz + lean * (if shape then 1 else 0), ry, 0, rz), color = color or c[2], shape = shape, collide = false, shadow = false, parent = main })
		end
		child("CableHalf", { 0.192, t, t }, x - 0.025, 1.395, 0, 90 + tilt, "Cylinder")
		for _, e in { { 1.69, 1 }, { 1.28, -1 } } do
			child("CableBend", { 0.056, t, t }, x + 0.018, e[1] - e[2] * 0.011, 0, e[2] * 45, "Cylinder")
			child("CableEnd", { 0.05, t, t }, x + 0.05, e[1], 0, 0, "Cylinder")
			child("Plug", { 0.045, 0.045, 0.042 }, PX - 0.02, e[1], 0, 0, nil, kit.colors.white)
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
	local n = math.max(2, math.floor((a1 - a0) / 0.35))
	for i = 0, n do local q = a0 + 0.02 + (a1 - a0 - 0.04) * i / n; bar("TrayRung", q - 0.015, q + 0.015, c - 0.16, c + 0.16, y, y + 0.02, STEEL, "Metal") end
	for i, col in colors do
		local q = c - 0.13 + (i - 1) * 0.26 / (#colors - 1)
		bar("TrayCable", a0, a1, q - 0.024, q + 0.024, y + 0.02, y + 0.068, col)
	end
	for _, q in { a0 + 0.35, a1 - 0.35 } do for _, k in { -1, 1 } do bar("TrayHanger", q - 0.008, q + 0.008, c + k * 0.17 - 0.008, c + k * 0.17 + 0.008, y + 0.09, H, STEEL, "Metal") end end
end
tray("z", -9.05, -4.5, 8.4, TY, { BLUE, W2, AMBER, BLUE, GREEN })
tray("x", 5.1, 8.22, -7.6, TY, { RED, GREEN, BLUE, AMBER, hex("#B57BFF") })
for k, c in { AMBER, W2, DARK } do pole("UPSDrop", 0.045, 1.45, 8.4, 1.875, -4.72 + k * 0.065, c, nil, soft) end
-- through the wall, then along the control room wall to the video wall
for _, x in { 4.985, 5.115 } do
	span("WallSleeve", x - 0.015, x + 0.015, TY - 0.05, TY - 0.02, -7.83, -7.37, DARK, nil, soft)
	span("WallSleeve", x - 0.015, x + 0.015, TY + 0.13, TY + 0.16, -7.83, -7.37, DARK, nil, soft)
	for _, k in { -1, 1 } do span("WallSleeve", x - 0.015, x + 0.015, TY - 0.05, TY + 0.16, -7.6 + k * 0.215 - 0.015, -7.6 + k * 0.215 + 0.015, DARK, nil, soft) end
end
tray("x", 4.58, 5.0, -7.6, TY, { RED, GREEN, BLUE, AMBER, hex("#B57BFF") })
tray("z", -11.9, -7.42, 4.76, TY, { RED, GREEN, BLUE, AMBER, hex("#B57BFF") })

-- ---------- air conditioner, UPS, extinguisher ----------
span("Aircon", 6.3, 7.4, 0.06, 1.95, -4.68, -4.12, hex("#E6E8EA"))
span("AirconFoot", 6.34, 7.36, 0, 0.06, -4.64, -4.14, DARK)
do
	local g = edesk.screen(span("AirconFront", 6.33, 7.37, 0.1, 1.92, -4.695, -4.68, hex("#E6E8EA"), nil, soft), "Front", 45, hex("#EEF0F1"))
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
	local g = edesk.screen(span("UPSFront", 8.185, 8.2, 0.08, 1.12, -4.92, -4.23, hex("#30363D"), nil, soft), "Left", 80, hex("#3A4149"))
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

-- the locked storage behind it (only seen from above)
group("Storage")
span("StorageShelf", 6.6, 8.9, 0.9, 0.95, -11.9, -11.3, STEEL, "Metal")
span("StorageShelf", 6.6, 8.9, 1.8, 1.85, -11.9, -11.3, STEEL, "Metal")
for _, x in { 6.62, 8.88 } do span("StorageSide", x - 0.02, x + 0.02, 0, 1.95, -11.9, -11.3, STEEL, "Metal") end
for i, b in { { 7.0, 0 }, { 7.7, 0.95 }, { 8.4, 1.85 }, { 7.1, 1.85 }, { 8.3, 0 } } do span("Carton", b[1] - 0.28, b[1] + 0.28, b[2], b[2] + 0.42, -11.85, -11.38, if i % 2 == 0 then hex("#B98B54") else hex("#C79A63")) end

-- ================= lobby, kitchen, meeting room =================
group("Kitchen")
span("CounterBase", -4.95, -4.4, 0, 0.86, -3.9, -1.0, ACCENT)
span("CounterTop", -4.98, -4.36, 0.86, 0.9, -3.95, -0.95, WOOD, "Wood")
span("Kickboard", -4.4, -4.39, 0, 0.09, -3.9, -1.0, DARK, nil, soft)
for i = 0, 4 do
	span("CupboardLine", -4.402, -4.392, 0.1, 0.84, -3.33 + i * 0.58 - 0.006, -3.33 + i * 0.58 + 0.006, hex("#43566A"), nil, soft)
	span("CupboardGrip", -4.4, -4.375, 0.74, 0.76, -3.7 + i * 0.58, -3.55 + i * 0.58, STEEL, "Metal", soft)
end
span("WallCupboard", -4.98, -4.62, 1.55, 2.2, -3.9, -1.8, WALL)
for i = 1, 3 do span("CupboardLine", -4.62, -4.612, 1.57, 2.18, -3.9 + i * 0.525 - 0.006, -3.9 + i * 0.525 + 0.006, hex("#B5B4AE"), nil, soft) end
span("Sink", -4.85, -4.5, 0.895, 0.906, -1.75, -1.2, STEEL, "Metal", soft)
span("Tap", -4.88, -4.85, 0.9, 1.15, -1.5, -1.46, STEEL, "Metal")
span("TapArm", -4.88, -4.7, 1.13, 1.16, -1.5, -1.46, STEEL, "Metal")
span("CoffeeMachine", -4.88, -4.52, 0.9, 1.32, -3.2, -2.85, hex("#2B2F35"))
span("CoffeeTray", -4.52, -4.4, 0.9, 0.93, -3.17, -2.88, STEEL, "Metal")
span("CoffeeSpout", -4.52, -4.44, 1.1, 1.17, -3.08, -2.97, STEEL, "Metal")
span("CoffeeLight", -4.52, -4.51, 1.22, 1.25, -2.95, -2.91, GREEN, "Neon", soft)
for i, c in { RED, kit.colors.white, ACCENT } do pole("Mug", 0.08, 0.1, -4.6, 0.95, -2.7 + i * 0.13, c) end
span("Fridge", -4.95, -4.35, 0, 1.75, -0.92, -0.32, hex("#D9DCE0"), "Metal")
span("FridgeGrip", -4.35, -4.32, 0.9, 1.4, -0.86, -0.83, DARK, nil, soft)
pole("BistroTop", 0.8, 0.04, -2.9, 1.05, -2.2, kit.colors.white)
pole("BistroLeg", 0.07, 1.03, -2.9, 0.52, -2.2, STEEL, "Metal")
pole("BistroFoot", 0.45, 0.03, -2.9, 0.015, -2.2, STEEL, "Metal")
for _, s in { -1, 1 } do
	pole("StoolSeat", 0.36, 0.06, -2.9 + s * 0.15, 0.72, -2.2 + s * 0.72, RED)
	pole("StoolLeg", 0.05, 0.69, -2.9 + s * 0.15, 0.35, -2.2 + s * 0.72, STEEL, "Metal")
	pole("StoolFoot", 0.36, 0.03, -2.9 + s * 0.15, 0.015, -2.2 + s * 0.72, STEEL, "Metal")
end
pole("CakePlate", 0.24, 0.015, -2.95, 1.08, -2.25, ACCENT)
pole("Cake", 0.19, 0.08, -2.95, 1.125, -2.25, hex("#8A5A3A"))
pole("CakeIcing", 0.195, 0.02, -2.95, 1.17, -2.25, hex("#FFE3EA"))

group("Lobby")
span("Mat", -0.85, 0.85, 0, 0.012, -1.3, -0.15, hex("#50565E"), "Fabric", soft)
span("Bench", 2.35, 2.85, 0.38, 0.46, -3.6, -2.0 - 0.75, WOOD, "Wood")
span("BenchBox", 2.42, 2.8, 0, 0.38, -3.5, -2.85, DARK)
kit.text(span("LobbySign", 1.25, 3.0, 2.6, 2.85, -4.0, -3.98, ACCENT, nil, soft), { text = "Control room", face = "Back", color = kit.colors.white, pps = 70, size = 0.75 })
local function plant(x, z, h)
	pole("Pot", 0.42, 0.4, x, 0.2, z, hex("#E3E1DB"))
	pole("PotSoil", 0.36, 0.02, x, 0.405, z, hex("#4A382B"))
	for i = 0, 5 do at("Leaf", { 0.13, h, 0.03 }, cf(x, 0.4 + h * 0.42, z, i * 60) * kit.cf(0, 0, 0.12, 0, 20), if i % 2 == 0 then hex("#3F8F4F") else hex("#57A862"), nil, soft) end
end
plant(1.5, -0.5, 1.0)
plant(-4.5, -11.2, 1.2)
plant(4.5, -11.2, 1.2)

group("MeetingRoom")
span("Table", 4.9, 7.5, 0.71, 0.76, -2.55, -1.45, WOOD, "Wood")
for _, x in { 5.3, 7.1 } do span("TableLeg", x - 0.05, x + 0.05, 0, 0.71, -2.3, -1.7, DARK, "Metal") end
for _, x in { 5.55, 6.85 } do
	for _, s in { -1, 1 } do
		local z = -2 + s * 0.85
		span("ChairSeat", x - 0.23, x + 0.23, 0.42, 0.48, z - 0.22, z + 0.22, ACCENT, "Fabric")
		span("ChairBack", x - 0.23, x + 0.23, 0.6, 0.95, z + s * 0.2 - 0.025, z + s * 0.2 + 0.025, ACCENT, "Fabric")
		for _, k in { -1, 1 } do span("ChairLeg", x + k * 0.2 - 0.02, x + k * 0.2 + 0.02, 0, 0.92, z + s * 0.2 - 0.02, z + s * 0.2 + 0.02, STEEL, "Metal") end
		span("ChairFoot", x - 0.02, x + 0.02, 0, 0.42, z - s * 0.18 - 0.02, z - s * 0.18 + 0.02, STEEL, "Metal")
	end
end
span("Board", 5.1, 7.3, 1.0, 2.1, -4, -3.97, kit.colors.white)
do
	local b = span("BoardText", 5.15, 7.25, 1.05, 2.05, -3.97, -3.96, kit.colors.white, nil, soft)
	local g = edesk.screen(b, "Back", 60, kit.colors.white)
	edesk.txt(g, 0.05, 0.06, 0.9, 0.18, "New desk today!", RED)
	for i, t in { "1  Build the desk", "2  Radio + phone", "3  Test call", "4  Cake" } do edesk.txt(g, 0.08, 0.14 + i * 0.17, 0.85, 0.12, t, hex("#2C4A6B")) end
end
pole("Bottle", 0.07, 0.24, 6.2, 0.88, -2, hex("#8FD0E8"))
for _, x in { 6.0, 6.4 } do pole("Glass", 0.06, 0.1, x, 0.81, -1.9, hex("#CFEAF2"), "Glass", { transparency = 0.4 }) end

-- ================= ceiling and roof =================
local ceiling = group("Ceiling")
span("CeilingSlab", -5.2, 9.2, H, H + 0.3, -12.2, 0.2, hex("#F1F1EE"))
span("Roof", -5.1, 9.1, H + 0.3, H + 0.34, -12.1, 0.1, hex("#7F858C"), "Concrete")
span("Parapet", -5.35, 9.35, H + 0.05, H + 0.65, 0.05, 0.35, ACCENT)
span("Parapet", -5.35, 9.35, H + 0.05, H + 0.65, -12.35, -12.05, ACCENT)
span("Parapet", -5.35, -5.05, H + 0.05, H + 0.65, -12.05, 0.05, ACCENT)
span("Parapet", 9.05, 9.35, H + 0.05, H + 0.65, -12.05, 0.05, ACCENT)
local function lamp(x, z, w, d, bright, range)
	span("LampFrame", x - w / 2 - 0.04, x + w / 2 + 0.04, H - 0.03, H, z - d / 2 - 0.04, z + d / 2 + 0.04, STEEL, "Metal", soft)
	local l = span("Lamp", x - w / 2, x + w / 2, H - 0.05, H - 0.02, z - d / 2, z + d / 2, hex("#FFF9EC"), "Neon", soft)
	if bright then kit.light(l, { brightness = bright, range = range }) end
end
for _, x in { -3.3, 0, 3.3 } do
	lamp(x, -10.3, 1.5, 0.3, 0.8, 20)
	lamp(x, -7.4, 1.5, 0.3, 0.95, 22)
	lamp(x, -5.2, 1.5, 0.3)
end
lamp(-3.2, -2, 1.2, 0.3, 0.6, 18)
lamp(0.6, -2, 1.2, 0.3, 0.5, 18)
lamp(6.2, -2, 1.5, 0.3, 0.6, 18)
lamp(6.9, -7.9, 0.3, 1.3, 0.75, 16)
lamp(6.9, -5.7, 0.3, 1.3, 0.75, 16)
-- roof: cooling unit and a radio mast
span("CoolingUnit", 6, 7.6, H + 0.34, H + 1.2, -9.5, -8.3, hex("#C6CBD1"), "Metal")
span("CoolingGrille", 5.98, 6, H + 0.45, H + 1.1, -9.4, -8.4, DARK, nil, soft)
for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do span("MastLeg", 3 + s[1] * 0.25 - 0.035, 3 + s[1] * 0.25 + 0.035, H + 0.34, 9.5, -10 + s[2] * 0.25 - 0.035, -10 + s[2] * 0.25 + 0.035, STEEL, "Metal") end
for i = 0, 5 do span("MastRing", 2.72, 3.28, 4.2 + i, 4.26 + i, -10.28, -9.72, if i % 2 == 0 then RED else kit.colors.white, nil, soft) end
span("MastTip", 2.97, 3.03, 9.5, 11.2, -10.03, -9.97, kit.colors.white)
part("MastLight", { 0.16, 0.16, 0.16 }, 3, 11.25, -10, hex("#FF3B4E"), "Neon", { shape = "Ball" })
for i, y in { 7.2, 8.2 } do at("Dish", { 0.12, 0.7, 0.7 }, cf(3, y, -9.62, 90 + i * 25), kit.colors.white, nil, { shape = "Cylinder" }) end

-- ================= outside =================
group("Facade")
span("Plinth", -5.24, -0.99, 0, 0.35, 0.2, 0.24, hex("#8D9196"), "Concrete", soft)
span("Plinth", 0.99, 9.24, 0, 0.35, 0.2, 0.24, hex("#8D9196"), "Concrete", soft)
span("Portal", -1.35, -1.05, 0, 2.95, 0.2, 0.32, RED)
span("Portal", 1.05, 1.35, 0, 2.95, 0.2, 0.32, RED)
span("Canopy", -1.7, 1.7, 2.75, 2.9, 0.2, 1.7, DARK)
span("CanopyLight", -1.2, 1.2, 2.735, 2.75, 0.9, 1.05, hex("#FFF4DC"), "Neon", soft)
kit.text(span("EntranceSign", 1.55, 6.55, 2.62, 3.12, 0.2, 0.26, kit.colors.white, nil, soft), { text = "Leitstelle Musterstadt", face = "Back", color = DARK, pps = 50, size = 0.85 })
span("Doorbell", 1.42, 1.52, 1.2, 1.4, 0.2, 0.23, STEEL, "Metal", soft)
for _, x in { -4.4, 4 } do -- window ledges
	local w = if x < 0 then 2.2 else 4.2
	local y = if x < 0 then 1.15 else 0.8
	span("Ledge", x - 0.05, x + w + 0.05, y - 0.05, y, 0.2, 0.32, STEEL, "Metal", soft)
end

group("Ground")
around("Grass", -45, 50, -1, -0.03, -45, 11.5, hex("#6FA857"), "Grass")
span("GrassFar", -45, 50, -1, -0.03, 18.5, 45, hex("#6FA857"), "Grass")
span("Street", -45, 50, -1, -0.05, 12, 18, hex("#4B4F55"), "Asphalt")
span("Curb", -45, 50, -1, 0.0, 11.5, 12, hex("#A9ACAF"), "Concrete")
span("Curb", -45, 50, -1, 0.0, 18, 18.5, hex("#A9ACAF"), "Concrete")
for i = -7, 7 do span("RoadLine", i * 6, i * 6 + 2.5, -0.05, -0.04, 14.94, 15.06, kit.colors.white, nil, soft) end
span("Path", -1.5, 1.5, -0.3, -0.01, 0.2, 11.5, hex("#B8B5AE"), "Pavement")
span("PathSide", 1.5, 3.4, -0.3, -0.01, 4.2, 6.0, hex("#B8B5AE"), "Pavement")
span("Parking", 3.4, 10.6, -0.3, -0.015, 2.6, 11.5, hex("#5A5F66"), "Asphalt")
for _, x in { 3.6, 7.0, 10.4 } do span("ParkingLine", x - 0.05, x + 0.05, -0.015, -0.005, 3.0, 9.4, kit.colors.white, nil, soft) end
kit.text(span("ParkingText", 3.9, 6.7, -0.015, -0.006, 9.5, 10.2, hex("#5A5F66"), "Asphalt", soft), { text = "VISITOR", face = "Top", color = kit.colors.white, pps = 30 })
span("WheelStop", 4.4, 6.2, -0.01, 0.12, 2.9, 3.05, hex("#D9B23A"))
span("WheelStop", 7.8, 9.6, -0.01, 0.12, 2.9, 3.05, hex("#D9B23A"))
-- a parked small car (no brand)
local function car(x, z, color)
	span("CarBody", x - 0.88, x + 0.88, 0.3, 0.85, z - 2, z + 2, color)
	at("CarCabin", { 1.6, 0.6, 1.5 }, cf(x, 1.12, z + 0.5), DARK)
	at("CarScreen", { 1.6, 0.6, 0.7 }, cf(x, 1.12, z - 0.6), DARK, nil, { class = "WedgePart" })
	at("CarRear", { 1.6, 0.6, 0.45 }, cf(x, 1.12, z + 1.47, 180), DARK, nil, { class = "WedgePart" })
	span("CarRoof", x - 0.82, x + 0.82, 1.41, 1.47, z - 0.28, z + 1.28, color)
	for _, sx in { -1, 1 } do
		for _, sz in { -1.25, 1.25 } do at("Wheel", { 0.22, 0.62, 0.62 }, cf(x + sx * 0.8, 0.31, z + sz), hex("#17181A"), nil, { shape = "Cylinder" }) end
		span("CarLight", x + sx * 0.6 - 0.16, x + sx * 0.6 + 0.16, 0.6, 0.72, z - 2.02, z - 2, hex("#FFF8E6"), nil, soft)
		span("CarTail", x + sx * 0.6 - 0.16, x + sx * 0.6 + 0.16, 0.6, 0.72, z + 2, z + 2.02, hex("#D11F2C"), nil, soft)
	end
end
car(8.7, 5.4, hex("#3E8FA8"))

group("Garden")
local function tree(x, z, s, light)
	pole("Trunk", 0.3 * s, 2.2 * s, x, 1.05 * s, z, hex("#76543A"), "Wood")
	local g1, g2 = if light then hex("#7DB356") else hex("#4F8F48"), if light then hex("#92C466") else hex("#5FA255")
	for i, b in { { 0, 2.9, 0, 2.2 }, { 0.6, 2.4, 0.3, 1.5 }, { -0.6, 2.5, -0.3, 1.6 }, { 0.1, 3.6, -0.1, 1.5 } } do
		local d = b[4] * s
		part("Crown", { d, d, d }, x + b[1] * s, b[2] * s, z + b[3] * s, if i % 2 == 0 then g2 else g1, "Grass", { shape = "Ball" })
	end
end
for _, t in { { -9, 8, 1.1, true }, { -14, 6, 1.1 }, { -5.5, 9, 0.9 }, { 14, 3, 1.2, true }, { 14, 9.3, 1 }, { 13, -6, 1.4 }, { -19, 9, 1.2, true }, { -12, 21.5, 1.2 }, { 5, 21.5, 1, true }, { 21, 21, 1.3 } } do
	tree(t[1], t[2], t[3], t[4])
end
-- hedges along the front
span("Hedge", -4.9, -1.9, -0.03, 0.55, 0.55, 1.05, hex("#4F8F48"), "Grass")
span("Hedge", 1.9, 3.2, -0.03, 0.55, 0.55, 1.05, hex("#4F8F48"), "Grass")
span("Hedge", 11.2, 11.8, -0.03, 0.9, 0.5, 11, hex("#4F8F48"), "Grass")
for i = 0, 5 do part("Flower", { 0.16, 0.16, 0.16 }, -4.6 + i * 0.5, 0.58, 0.8, ({ RED, hex("#FFD23F"), kit.colors.white })[i % 3 + 1], nil, { shape = "Ball", collide = false }) end
-- street things
for _, x in { -8, 11 } do
	pole("LampPost", 0.1, 4.6, x, 2.3, 11.1, DARK, "Metal")
	span("LampArm", x - 0.04, x + 0.04, 4.5, 4.58, 11.1, 12.3, DARK, "Metal")
	span("LampHead", x - 0.12, x + 0.12, 4.42, 4.5, 11.9, 12.5, hex("#FFF4DC"), "Neon", soft)
end
span("GardenBench", -4.6, -2.9, 0.42, 0.48, 4.4, 4.85, WOOD, "Wood")
span("GardenBenchBack", -4.6, -2.9, 0.6, 0.9, 4.32, 4.37, WOOD, "Wood")
for _, x in { -4.4, -3.1 } do span("GardenBenchLeg", x - 0.04, x + 0.04, -0.03, 0.9, 4.37, 4.8, DARK, "Metal") end
pole("Flagpole", 0.08, 6.5, -2.6, 3.2, 7.2, STEEL, "Metal")
span("FlagStripe", -2.55, -1.15, 5.95, 6.35, 7.19, 7.21, ACCENT, "Fabric", soft)
span("FlagStripe", -2.55, -1.15, 5.55, 5.95, 7.19, 7.21, kit.colors.white, "Fabric", soft)
-- houses across the street and hills behind, only scenery
local function house(x, z, w, color, roofColor, ry)
	local c = cf(x, 0, z, ry)
	at("House", { w, 3.4, 5 }, c * kit.cf(0, 1.7, 0), color)
	at("HouseRoof", { w + 0.5, 2, 2.9 }, c * kit.cf(0, 4.4, -1.45), roofColor, nil, { class = "WedgePart" })
	at("HouseRoof", { w + 0.5, 2, 2.9 }, c * kit.cf(0, 4.4, 1.45, 180), roofColor, nil, { class = "WedgePart" })
	at("HouseDoor", { 1, 2.1, 0.06 }, c * kit.cf(0, 1.05, -2.51), hex("#6B4A33"), nil, soft)
	for _, s in { -1, 1 } do
		at("HouseWindowFrame", { 1.3, 1.3, 0.05 }, c * kit.cf(s * w * 0.3, 1.8, -2.51), kit.colors.white, nil, soft)
		at("HouseWindow", { 1.1, 1.1, 0.06 }, c * kit.cf(s * w * 0.3, 1.8, -2.52), hex("#5D7C90"), nil, soft)
	end
	at("Chimney", { 0.6, 1.4, 0.6 }, c * kit.cf(w * 0.28, 5, 0.9), hex("#A5644C"), "Brick")
end
house(-17, 26, 7, hex("#F0DDB5"), hex("#A34E3A"))
house(-4, 27, 8, hex("#E8EAE6"), hex("#7C4238"))
house(10, 26, 7, hex("#C9DDE3"), hex("#A34E3A"))
house(24, 27, 8, hex("#F1D3BE"), hex("#5C4A44"))
house(-30, 5, 7, hex("#E8EAE6"), hex("#A34E3A"), -90)
for _, b in { { -40, -42, 40 }, { -5, -52, 50 }, { 38, -46, 44 }, { -50, 10, 30 }, { 54, 5, 34 }, { -20, 58, 44 }, { 30, 60, 46 } } do
	part("Hill", { b[3], b[3], b[3] }, b[1], -b[3] * 0.32, b[2], hex("#7FAE78"), "Grass", { shape = "Ball", collide = false, shadow = false })
end

-- the Old Oak, far enough away that the whole tree shows in the control room window
local oak = group("OldOak")
local OAKX, OAKZ = -17.5, -7.2
pole("OakTrunk", 1.25, 2.4, OAKX, 1.15, OAKZ, hex("#6B4B33"), "Wood")
for i = 0, 4 do at("OakRoot", { 0.35, 0.4, 1.1 }, cf(OAKX, 0.08, OAKZ, i * 72) * kit.cf(0, 0, -0.75), hex("#6B4B33"), "Wood", { class = "WedgePart" }) end
for _, b in { 25, 200, 110 } do
	at("OakBranch", { 2.4, 0.42, 0.42 }, cf(OAKX, 1.9, OAKZ, b) * kit.cf(0.9, 0.5, 0, 0, 0, 38), hex("#6B4B33"), "Wood", { shape = "Cylinder" })
end
for i, b in { { 0, 3.9, 0, 3.6 }, { 0.5, 3.4, 2.1, 2.7 }, { -0.2, 3.5, -2.2, 2.8 }, { 1.7, 3.3, 0.3, 2.3 }, { -2, 3.7, 0, 2.9 }, { 0.2, 5.4, 0.4, 2.8 }, { 0.3, 4.7, -1.6, 2.4 }, { 0.2, 4.7, 1.8, 2.3 } } do
	part("OakCrown", { b[4], b[4], b[4] }, OAKX + b[1], b[2], OAKZ + b[3], ({ hex("#3F7D3C"), hex("#4C8C45"), hex("#5B9A4C") })[i % 3 + 1], "Grass", { shape = "Ball" })
end
span("OakBench", -15.6, -15.1, 0.4, 0.47, -8.1, -6.3, WOOD, "Wood")
for _, z in { -7.8, -6.6 } do span("OakBenchLeg", -15.5, -15.2, -0.03, 0.4, z - 0.05, z + 0.05, DARK, "Metal") end
kit.text(span("OakSign", -13.9, -13.86, 0.85, 1.25, -5.9, -4.9, hex("#5E452F"), "Wood"), { text = "Old Oak", face = "Right", color = kit.colors.white, pps = 60, size = 0.8 })
span("OakSignPost", -13.95, -13.9, -0.03, 1.2, -5.45, -5.35, DARK)

-- ================= invisible border =================
group("Border")
local clear = { transparency = 1, shadow = false }
local X0, X1, Z0, Z1 = -21, 16, -16, 19
for _, b in { { X0 - 0.5, X0, Z0, Z1 }, { X1, X1 + 0.5, Z0, Z1 }, { X0, X1, Z0 - 0.5, Z0 }, { X0, X1, Z1, Z1 + 0.5 } } do
	local w = span("BorderWall", b[1], b[2], -1, 14, b[3], b[4], kit.colors.white, nil, clear)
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
-- pivot the van to this one: on the ground, the van looks where the marker looks (to the building)
anchor("Waypoint", { Id = "VanMusterstadt" }, cf(5.3, 0, 6.4))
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
kit.save(root, "assets/maps/Musterstadt.rbxmx")
print("Musterstadt.rbxmx written, parts:", n)
