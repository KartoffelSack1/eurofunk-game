-- Two parked vans from one model. Run in the project folder: lune run build/maps/vans.luau
-- Run it again whenever Van.rbxm, EF1.rbxm or Musterstadt.rbxm changes; nothing about the van itself is assumed except its pivot.
local fs = require("@lune/fs")
local kit = require("../lib/kit")
local roblox = kit.roblox

local function load(path) return roblox.deserializeModel(fs.readFile(path))[1] end
local function parts(inst)
	local t = {}
	for _, d in inst:GetDescendants() do if d:IsA("BasePart") then table.insert(t, d) end end
	return t
end

local source = load("assets/maps/Van.rbxm")
assert(source.ClassName == "Model" and source.PrimaryPart, "Van.rbxm needs a Model with a PrimaryPart")

-- Musterstadt: the VanSpot anchor marks the parking spot and the direction (the waypoint is beside the van)
local spot
for _, d in load("assets/maps/Musterstadt.rbxm"):GetDescendants() do
	if d:HasTag("VanSpot") and d:GetAttribute("Id") == "Musterstadt" then spot = d.CFrame end
end
assert(spot, "anchor VanSpot Musterstadt not found")

local root = kit.group("Vans", nil, "Folder")
for _, p in {
	{ "EF1", kit.cf(42, 0, -0.6) }, -- between the yellow lines, nose to the roller door
	{ "Musterstadt", spot },
} do
	local van = source:Clone()
	van.Name = "Van" .. p[1]
	van:SetAttribute("Place", p[1])
	local base = van:FindFirstChild(source.PrimaryPart.Name)
	van.PrimaryPart = base
	local move = p[2] * (base.CFrame * base.PivotOffset):Inverse()
	for _, d in parts(van) do d.CFrame = move * d.CFrame end
	van.Parent = root
end
kit.save(root, "assets/maps/Vans.rbxm")
print("Vans written, parts: " .. #parts(root))
