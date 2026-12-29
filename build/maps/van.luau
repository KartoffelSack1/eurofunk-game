-- Generic white panel van, 5.9 x 2 x 2.5 m. Run from the project folder: lune run build/maps/van.luau
-- Faces -Z, pivot on the ground in the middle.
local kit = require("../lib/kit")
local CFrame, Color3, Enum = kit.roblox.CFrame, kit.roblox.Color3, kit.roblox.Enum
local hex = Color3.fromHex
local WHITE, RED, DARK, GLASS = hex("#F3F4F6"), kit.colors.red, hex("#25282D"), hex("#2C3A46")

local van = kit.group("Van")
local function part(name, size, x, y, z, color, material, extra)
	local p = { name = name, size = size, cf = kit.cf(x, y, z), color = color, material = material, parent = van }
	for k, v in extra or {} do p[k] = v end
	return kit.part(p)
end
local flat = { collide = false, shadow = false }

local base = part("Base", { 1.9, 0.1, 5.7 }, 0, 0.33, 0, DARK)
base.PivotOffset = kit.cf(0, -0.33, 0)
van.PrimaryPart = base

-- body: lower half, cargo box, sloped cab, short bonnet
part("LowerBody", { 1.96, 0.72, 4.85 }, 0, 0.72, 0.47, WHITE)
part("Nose", { 1.94, 0.6, 0.95 }, 0, 0.66, -2.4, WHITE)
part("Bonnet", { 1.94, 0.24, 0.95 }, 0, 1.08, -2.4, WHITE, nil, { class = "WedgePart" })
part("Cargo", { 1.96, 1.24, 3.95 }, 0, 1.7, 0.93, WHITE)
part("CargoRoof", { 1.8, 0.08, 3.85 }, 0, 2.35, 0.93, WHITE)
part("Cab", { 1.96, 1.12, 0.9 }, 0, 1.64, -1.49, WHITE, nil, { class = "WedgePart" })
part("CabBase", { 1.96, 0.12, 0.4 }, 0, 1.06, -1.98, WHITE)
-- windscreen on the slope and the side windows
local rise, run = 1.12, 0.9
local slope = math.deg(math.atan2(rise, run))
part("Windscreen", { 1.7, 0.02, 1.2 }, 0, 1.665, -1.515, GLASS, "Glass", flat).CFrame = kit.cf(0, 1.65, -1.5, 0, -slope)
part("SideGlass", { 1.98, 0.62, 0.5 }, 0, 1.55, -1.34, GLASS, nil, { class = "WedgePart", collide = false, shadow = false })
part("DoorGlass", { 1.98, 0.62, 0.42 }, 0, 1.55, -0.88, GLASS, nil, flat)
part("WindowPost", { 1.985, 0.62, 0.05 }, 0, 1.55, -1.1, WHITE, nil, flat)

-- bumpers, grille, lamps, plates
part("BumperFront", { 1.98, 0.26, 0.2 }, 0, 0.47, -2.87, DARK)
part("BumperRear", { 1.98, 0.2, 0.14 }, 0, 0.44, 2.9, DARK)
part("Grille", { 0.95, 0.16, 0.04 }, 0, 0.78, -2.88, DARK, nil, flat)
part("GrilleLine", { 0.95, 0.025, 0.05 }, 0, 0.78, -2.885, kit.colors.grey, nil, flat)
for _, s in { -1, 1 } do
	part("Headlight", { 0.36, 0.2, 0.05 }, s * 0.73, 0.8, -2.87, hex("#FFF8E6"), "Neon", flat)
	part("Indicator", { 0.36, 0.045, 0.05 }, s * 0.73, 0.675, -2.87, hex("#FF9A2E"), nil, flat)
	part("RearLight", { 0.14, 0.5, 0.05 }, s * 0.88, 1.05, 2.9, hex("#D11F2C"), nil, flat)
	part("RearIndicator", { 0.14, 0.12, 0.055 }, s * 0.88, 1.05, 2.9, hex("#FF9A2E"), nil, flat)
	part("MirrorArm", { 0.16, 0.05, 0.05 }, s * 1.02, 1.36, -1.52, DARK, nil, flat)
	part("Mirror", { 0.1, 0.28, 0.16 }, s * 1.13, 1.42, -1.52, DARK, nil, { collide = false })
	part("DoorHandle", { 0.03, 0.045, 0.18 }, s * 0.99, 1.12, -0.84, DARK, nil, flat)
	part("DoorLineFront", { 0.012, 0.8, 0.018 }, s * 0.982, 0.82, -1.68, hex("#B4B9C0"), nil, flat)
	part("DoorLineBack", { 0.012, 1.55, 0.018 }, s * 0.982, 1.2, -0.62, hex("#B4B9C0"), nil, flat)
	part("SlideRail", { 0.02, 0.03, 1.9 }, s * 0.985, 1.12, 1.9, hex("#B4B9C0"), nil, flat)
	part("Sill", { 0.04, 0.13, 2.25 }, s * 0.97, 0.36, 0, DARK, nil, flat)
	-- wheels
	for _, z in { -1.9, 1.85 } do
		part("WheelArch", { 0.05, 0.86, 0.86 }, s * 0.96, 0.42, z, hex("#1B1D20"), nil, { shape = "Cylinder", collide = false, shadow = false })
		part("Wheel", { 0.26, 0.7, 0.7 }, s * 0.88, 0.35, z, hex("#17181A"), "Rubber", { shape = "Cylinder" })
		part("Rim", { 0.27, 0.42, 0.42 }, s * 0.89, 0.35, z, hex("#B9BEC5"), "Metal", { shape = "Cylinder", collide = false })
		part("Hub", { 0.28, 0.14, 0.14 }, s * 0.89, 0.35, z, DARK, nil, { shape = "Cylinder", collide = false })
	end
	-- red stripe with a thin grey line and the lettering
	part("Stripe", { 0.012, 0.13, 3.5 }, s * 0.984, 0.97, 1.13, RED, nil, flat)
	part("StripeFront", { 0.012, 0.13, 0.98 }, s * 0.984, 0.97, -1.15, RED, nil, flat)
	part("StripeThin", { 0.012, 0.03, 4.52 }, s * 0.984, 0.865, 0.62, kit.colors.grey, nil, flat)
	local name = if s < 0 then "SideLeft" else "SideRight"
	local face = if s < 0 then "Left" else "Right"
	local side = part(name, { 0.012, 0.62, 3.1 }, s * 0.977, 1.88, 0.98, WHITE, nil, flat)
	kit.text(side, { text = "eurofunk", face = face, color = RED, size = 1, pps = 70, logo = true })
	local claim = part(name .. "Claim", { 0.012, 0.17, 2.6 }, s * 0.977, 1.46, 0.98, WHITE, nil, flat)
	kit.text(claim, { text = "Creating safety by technology.", face = face, color = hex("#5B626B"), bold = false, pps = 90 })
end
kit.text(part("PlateFront", { 0.52, 0.12, 0.02 }, 0, 0.5, -2.985, kit.colors.white, nil, flat), { text = "GAME 01", face = "Front", pps = 100 })
kit.text(part("PlateRear", { 0.52, 0.12, 0.02 }, 0, 0.62, 2.915, kit.colors.white, nil, flat), { text = "GAME 01", face = "Back", pps = 100 })

-- rear doors
part("RearGap", { 0.018, 1.75, 0.02 }, 0, 1.4, 2.905, hex("#9CA2AA"), nil, flat)
for _, s in { -1, 1 } do
	part("RearWindow", { 0.62, 0.42, 0.02 }, s * 0.42, 2.03, 2.908, GLASS, nil, flat)
	part("RearStripe", { 0.78, 0.13, 0.02 }, s * 0.405, 0.97, 2.904, RED, nil, flat)
end
part("RearHandle", { 0.16, 0.05, 0.04 }, 0.13, 1.14, 2.92, DARK, nil, flat)
-- each word stays on its own door side of the gap
kit.text(part("RearName", { 1.3, 0.3, 0.012 }, 0, 1.62, 2.922, WHITE, nil, flat), { text = "eurofunk", face = "Back", color = RED, pps = 90, logo = true })
kit.text(part("RearClaim", { 1.45, 0.1, 0.012 }, 0, 1.36, 2.922, WHITE, nil, flat), { text = "Creating safety by technology.", face = "Back", color = hex("#5B626B"), bold = false, pps = 110 })

-- roof rack with a ladder and two boxes (top at 2.5 m without the load)
for _, z in { -0.7, 0.5, 1.7, 2.6 } do part("RackBar", { 1.7, 0.04, 0.06 }, 0, 2.41, z, DARK, "Metal") end
for _, s in { -1, 1 } do
	part("RackRail", { 0.05, 0.05, 3.5 }, s * 0.86, 2.45, 0.95, DARK, "Metal")
	part("LadderRail", { 0.04, 0.07, 3.1 }, 0.5 + s * 0.18, 2.47, 0.95, kit.colors.grey, "Metal", { collide = false })
end
for i = 0, 7 do part("LadderStep", { 0.34, 0.03, 0.04 }, 0.5, 2.47, -0.4 + i * 0.385, kit.colors.grey, "Metal", flat) end
part("RoofBox", { 0.8, 0.26, 1.3 }, -0.3, 2.56, 1.1, hex("#3A4048"))
part("RoofBoxLid", { 0.83, 0.05, 1.33 }, -0.3, 2.71, 1.1, RED)

kit.save(van, "assets/maps/Van.rbxmx")
print("Van.rbxmx written")
