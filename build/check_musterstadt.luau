-- lune run build/check_musterstadt.luau   checks Musterstadt.rbxmx and Van.rbxmx against docs/CONTRACT.md
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local fails, passed = {}, 0
local function ok(cond, what) if cond then passed += 1 else table.insert(fails, what) end end
local function load(path)
	local list = roblox.deserializeModel(fs.readFile(path))
	ok(#list == 1, path .. " must have one root")
	return list[1]
end
local function parts(inst)
	local t = {}
	for _, d in inst:GetDescendants() do if d:IsA("BasePart") then table.insert(t, d) end end
	return t
end
local function tagged(root, tag, key, id)
	local n, hit = 0, nil
	for _, d in root:GetDescendants() do
		if d:HasTag(tag) and (key == nil or d:GetAttribute(key) == id) then n, hit = n + 1, d end
	end
	return n, hit
end

local m = load("assets/maps/Musterstadt.rbxmx")
local count = #parts(m)
ok(m.Name == "Musterstadt", "root name")
ok(count < 1200, "Musterstadt parts " .. count)
for tag, spec in {
	Waypoint = { "Id", { "BuildDesk", "DeviceShelf", "TestPhone", "VanMusterstadt" } },
	Interact = { "Action", { "BuildDesk", "Devices", "TestPhone", "ReturnHome" } },
	Spawn = { "Id", { "Musterstadt" } }, NPC = { "Id", { "Dispatcher" } }, Port = { "Id", { "Radio", "Phone" } },
	Ambience = { "Id", { "ControlRoom", "Kitchen", "Outside", "Lobby" } }, LockedDoor = { "Room", { "Server room" } },
} do
	for _, id in spec[2] do
		local n, a = tagged(m, tag, spec[1], id)
		ok(n == 1, `{tag} {id}: found {n}`)
		if a and tag ~= "Port" and tag ~= "LockedDoor" then ok(a.Transparency == 1 and not a.CanCollide, `{tag} {id} must be invisible and non-colliding`) end
		if a and tag == "Interact" then ok(type(a:GetAttribute("Prompt")) == "string", `{tag} {id} has no Prompt`) end
	end
	local total = tagged(m, tag)
	ok(total == #spec[2], `{tag}: {total} tagged, expected {#spec[2]}`)
end
for _, d in m:GetDescendants() do
	if d:HasTag("Door") then ok(d:IsA("Model") and d:FindFirstChild("Leaf") ~= nil, d.Name .. " needs a Leaf") end
end
ok(tagged(m, "Door") >= 1, "no working door")
for _, n in { "BuildDesk", "Radio", "Phone", "VideoWall", "Ceiling", "TestPhone" } do ok(m:FindFirstChild(n, true) ~= nil, "missing " .. n) end
local desk = m:FindFirstChild("BuildDesk")
local ids = { "Frame", "RackBody", "Backbone", "Top", "Touchscreen", "Monitors", "LightBar" }
ok(#desk:GetChildren() == #ids, "BuildDesk must have exactly 7 children")
for _, id in ids do
	local c = desk:FindFirstChild(id)
	ok(c ~= nil and c.ClassName == "Model" and #parts(c) > 0, "BuildDesk." .. id)
end
local deskCount = #parts(desk)
ok(deskCount < 150, "desk parts " .. deskCount)

local v = load("assets/maps/Van.rbxmx")
ok(v.Name == "Van" and v.PrimaryPart ~= nil and v.PrimaryPart.Name == "Base", "Van.Base must be the PrimaryPart")
local pivot = v.PrimaryPart.CFrame * v.PrimaryPart.PivotOffset
ok(math.abs(pivot.Position.Y) < 0.01, "van pivot must be on the ground")
for _, n in { "SideLeft", "SideRight", "RearName" } do
	local s = v:FindFirstChild(n)
	ok(s ~= nil and s:GetAttribute("Logo") == true, n .. " with Logo")
end

local banned = { "112", "110", "144", "133", "122" }
for _, root in { m, v } do
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			ok(d.Anchored, d.Name .. " is not anchored")
			ok(d.Position.X == d.Position.X and d.Size.Magnitude < 2048, d.Name .. " has a bad size or position")
		elseif d:IsA("TextLabel") then
			for _, b in banned do ok(d.Text:find(b, 1, true) == nil, "emergency number in text: " .. d.Text) end
		end
	end
end
print(`Musterstadt {count} parts, desk {deskCount}, van {#parts(v)}; {passed} checks passed, {#fails} failed`)
for _, f in fails do print("FAIL " .. f) end
if #fails > 0 then process.exit(1) end
