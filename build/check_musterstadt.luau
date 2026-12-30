-- lune run build/check_musterstadt.luau   checks Musterstadt.rbxm and Van.rbxm against docs/CONTRACT.md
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

local m = load("assets/maps/Musterstadt.rbxm")
local count = #parts(m)
ok(m.Name == "Musterstadt", "root name")
ok(count <= 7000, "Musterstadt parts " .. count)
for tag, spec in {
	Waypoint = { "Id", { "BuildDesk", "ServerRack", "DeviceShelf", "TestPhone", "VanMusterstadt" } },
	Interact = { "Action", { "BuildDesk", "ServerRack", "Devices", "TestPhone", "ReturnHome" } },
	Spawn = { "Id", { "Musterstadt" } }, NPC = { "Id", { "Dispatcher" } }, Port = { "Id", { "Radio", "Phone" } },
	Ambience = { "Id", { "ControlRoom", "ServerRoom", "Kitchen", "Outside", "Lobby" } }, LockedDoor = { "Room", { "Storage" } },
	VanSpot = { "Id", { "Musterstadt" } }, CatSpot = { "Id", { "OldOak" } },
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
	if d:HasTag("Door") then
		ok(d:IsA("Model") and d:FindFirstChild("Leaf") ~= nil, d.Name .. " needs a Leaf")
		ok(d:GetAttribute("Access") == (if d.Name == "EntranceDoor" then "Entrance" else "Inside"), d.Name .. " has a wrong Access")
		local reader = d:FindFirstChild("Reader")
		ok(reader ~= nil and reader:FindFirstChild("ReaderLight") ~= nil, d.Name .. " needs a Reader with ReaderLight")
	end
end
local lights, blinks = 0, 0
for _, d in m:GetDescendants() do
	if d:IsA("Light") then lights += 1 end
	if d.Name == "LedBlink" then
		blinks += 1
		ok(type(d:GetAttribute("Rate")) == "number", "LedBlink without Rate")
	end
end
ok(lights <= 60, "lights " .. lights)
ok(blinks > 0, "no LedBlink parts")
ok(tagged(m, "Door") == 3, "expected 3 working doors: entrance, control room, server room")
for _, n in { "BuildDesk", "Radio", "Phone", "VideoWall", "Ceiling", "TestPhone" } do ok(m:FindFirstChild(n, true) ~= nil, "missing " .. n) end
local desk = m:FindFirstChild("BuildDesk")
local ids = { "Frame", "RackBody", "Backbone", "Top", "Touchscreen", "Monitors", "LightBar" }
ok(#desk:GetChildren() == #ids, "BuildDesk must have exactly 7 children")
for _, id in ids do
	local c = desk:FindFirstChild(id)
	ok(c ~= nil and c.ClassName == "Model" and #parts(c) > 0, "BuildDesk." .. id)
end
local deskCount = #parts(desk)
ok(deskCount < 850, "desk parts " .. deskCount)

local rack = m:FindFirstChild("ServerRackModel", true)
ok(rack ~= nil and rack.ClassName == "Model", "ServerRackModel must be a Model")
for _, id in { "Uplink", "Desk", "Radio", "Phone", "VideoWall" } do
	local found = {}
	for _, d in if rack then rack:GetDescendants() else {} do if d.Name == "Cable_" .. id then table.insert(found, d) end end
	ok(#found == 1 and found[1]:IsA("BasePart") and found[1].Transparency < 0.1, `Cable_{id}: found {#found}, expected 1 visible part`)
end

-- Reachability: 2D grid, 0.25 m cells. A cell is blocked when a collidable part comes within REACH of its
-- centre between 0.3 and 1.8 m. Leaves of working doors do not count; every other door does.
local S, CELL, REACH = 3.571, 0.25, 0.2
local X0, X1, Z0, Z1 = -21, 16, -16, 19 -- the invisible border of the map
local NX, NZ = math.floor((X1 - X0) / CELL), math.floor((Z1 - Z0) / CELL)
local HEIGHTS = { 0.5, 0.775, 1.05, 1.325, 1.6 } -- each covers +-REACH
local function toCell(p) return math.floor((p.X - 14000) / S / CELL - X0 / CELL), math.floor(p.Z / S / CELL - Z0 / CELL) end
-- the parked van blocks the way too (run build/maps/vans.luau first)
local van = load("assets/maps/Vans.rbxm"):FindFirstChild("VanMusterstadt")
ok(van ~= nil, "Vans.rbxm has no VanMusterstadt")
local solids = parts(m)
for _, d in if van then parts(van) else {} do table.insert(solids, d) end
local function flood(openDoors)
	local blocked, r = {}, REACH * S
	for _, d in solids do
		local leaf = d.Name == "Leaf" and d.Parent:HasTag("Door")
		if not d.CanCollide or (leaf and openDoors) then continue end
		local c, h = d.CFrame, d.Size / 2
		local ex = math.abs(c.RightVector.X) * h.X + math.abs(c.UpVector.X) * h.Y + math.abs(c.LookVector.X) * h.Z + r * 1.8
		local ey = math.abs(c.RightVector.Y) * h.X + math.abs(c.UpVector.Y) * h.Y + math.abs(c.LookVector.Y) * h.Z
		local ez = math.abs(c.RightVector.Z) * h.X + math.abs(c.UpVector.Z) * h.Y + math.abs(c.LookVector.Z) * h.Z + r * 1.8
		local p = c.Position
		if p.Y + ey < 0.3 * S or p.Y - ey > 1.8 * S then continue end
		local ball, inv = d:IsA("Part") and d.Shape.Name == "Ball", c:Inverse()
		local i0, j0 = toCell(p - roblox.Vector3.new(ex, 0, ez))
		local i1, j1 = toCell(p + roblox.Vector3.new(ex, 0, ez))
		for i = math.max(i0, 0), math.min(i1, NX - 1) do
			for j = math.max(j0, 0), math.min(j1, NZ - 1) do
				local key = i * NZ + j
				if blocked[key] then continue end
				for _, y in HEIGHTS do
					local q = inv * roblox.Vector3.new(14000 + (X0 + (i + 0.5) * CELL) * S, y * S, (Z0 + (j + 0.5) * CELL) * S)
					if (ball and q.Magnitude <= h.X + r) or (not ball and math.abs(q.X) <= h.X + r and math.abs(q.Y) <= h.Y + r and math.abs(q.Z) <= h.Z + r) then
						blocked[key] = true
						break
					end
				end
			end
		end
	end
	local _, spawn = tagged(m, "Spawn", "Id", "Musterstadt")
	local si, sj = toCell(spawn.CFrame.Position)
	ok(not blocked[si * NZ + sj], "Spawn stands inside something")
	local seen, queue, head = { [si * NZ + sj] = true }, { { si, sj } }, 1
	while queue[head] do
		local i, j = queue[head][1], queue[head][2]
		head += 1
		for _, n in { { i + 1, j }, { i - 1, j }, { i, j + 1 }, { i, j - 1 } } do
			local key = n[1] * NZ + n[2]
			if n[1] >= 0 and n[1] < NX and n[2] >= 0 and n[2] < NZ and not blocked[key] and not seen[key] then
				seen[key] = true
				table.insert(queue, n)
			end
		end
	end
	return seen, #queue
end
local function reached(seen, a) local i, j = toCell(a.CFrame.Position); return seen[i * NZ + j] == true end
local seen, cells = flood(true)
local good, total = {}, 0
for _, d in m:GetDescendants() do
	if d:HasTag("Waypoint") then
		total += 1
		local r = reached(seen, d)
		ok(r, `waypoint {d:GetAttribute("Id")} cannot be reached from Spawn`)
		if r then table.insert(good, d:GetAttribute("Id")) end
	end
end
print(`reachable from Spawn ({cells} cells): {#good}/{total}  {table.concat(good, ", ")}`)
-- counter-test: with the door leaves in place nothing inside may be reachable, else the grid has leaks
local shut = flood(false)
for _, id in { "BuildDesk", "ServerRack", "DeviceShelf", "TestPhone" } do
	local _, a = tagged(m, "Waypoint", "Id", id)
	ok(a ~= nil and not reached(shut, a), `counter-test: {id} is reachable through closed doors`)
end
-- the open floor tile must not be walkable
local pit = m:FindFirstChild("PitFloor", true)
ok(pit ~= nil and not reached(seen, pit), "the open floor tile can be walked into")

local v = load("assets/maps/Van.rbxm")
ok(v.PrimaryPart ~= nil, "Van needs a PrimaryPart")
local pivot = v.PrimaryPart.CFrame * v.PrimaryPart.PivotOffset
ok(math.abs(pivot.Position.Y) < 0.01, "van pivot must be on the ground")
ok(v:FindFirstChild("Branding") ~= nil, "Van has no Branding")

local banned = { "112", "110", "144", "133", "122" }
for _, root in { m, v } do
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			ok(d.Anchored, d.Name .. " is not anchored")
			local at = d.CFrame.Position
			ok(at.X == at.X and at.Y == at.Y and at.Z == at.Z and d.Size.Magnitude < 2048, d.Name .. " has a bad size or position")
		elseif d:IsA("TextLabel") then
			for _, b in banned do ok(d.Text:find(b, 1, true) == nil, "emergency number in text: " .. d.Text) end
		end
	end
end
print(`Musterstadt {count} parts, desk {deskCount}, lights {lights}, blinking LEDs {blinks}, van {#parts(v)}; {passed} checks passed, {#fails} failed`)
for _, f in fails do print("FAIL " .. f) end
if #fails > 0 then process.exit(1) end
