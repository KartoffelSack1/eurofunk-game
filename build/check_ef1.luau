-- lune run build/check_ef1.luau   checks EF1.rbxm (with the parked van) against docs/CONTRACT.md
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local S = 3.571
local fails, passed = {}, 0
local function ok(cond, what) if cond then passed += 1 else table.insert(fails, what) end end
local function load(path)
	local list = roblox.deserializeModel(fs.readFile(path))
	ok(#list == 1, path .. " must have one root")
	return list[1]
end
local root, vans = load("assets/maps/EF1.rbxm"), load("assets/maps/Vans.rbxm")
local all = root:GetDescendants()
local parts = {}
for _, d in all do if d:IsA("BasePart") then table.insert(parts, d) end end
ok(root.Name == "EF1", "root name")
ok(#parts <= 7000, "too many parts: " .. #parts)

------------------------------------------------------------------ anchors
local found = {}
for tag, spec in {
	Waypoint = { "Id", { "FrontDesk", "ComSol", "ComSolBench", "CoffeeKitchen", "LoadingBay", "TimeClock", "Lift" } },
	Interact = { "Action", { "Talk:FrontDesk", "Talk:ComSolLead", "DeskFit", "HearFlurfunk", "AcceptTrip", "LockLaptop", "TimeClock", "Lift" } },
	Spawn = { "Id", { "EF1" } },
	NPC = { "Id", { "FrontDesk", "ComSolLead", "Colleague1", "Colleague2", "GoblinHero" } },
	Ambience = { "Id", { "Lobby", "Office", "Kitchen", "Garage", "Outside" } },
} do
	local seen = {}
	for _, d in all do
		if d:HasTag(tag) then
			local id = d:GetAttribute(spec[1])
			seen[id] = (seen[id] or 0) + 1
			ok(table.find(spec[2], id) ~= nil, `unknown {tag} {id}`)
			ok(d.Transparency == 1 and not d.CanCollide and d.Anchored, `{tag} {id} must be invisible, anchored, non-colliding`)
			if tag == "Interact" then ok(type(d:GetAttribute("Prompt")) == "string", `{tag} {id} has no Prompt`) end
			if tag ~= "Ambience" then table.insert(found, { tag = tag, id = id, pos = d.CFrame.Position }) end
		end
	end
	for _, id in spec[2] do
		local n = seen[id] or 0
		ok(if tag == "Ambience" then n >= 1 else n == 1, `{tag} {id}: found {n}`)
	end
end
local spawnLocations, screens, clocks, lights, access_seen = 0, 0, 0, 0, {}
for _, d in all do
	if d.ClassName == "SpawnLocation" then spawnLocations += 1 end
	if d.Name == "LaptopScreen" and d:IsA("BasePart") then screens += 1 end
	if d.Name == "TimeClockScreen" and d:IsA("BasePart") and d.Parent.Name == "TimeClock" then clocks += 1 end
	if d:IsA("Light") then lights += 1 end
	if d:HasTag("Door") then
		ok(d:FindFirstChild("Leaf") ~= nil, d.Name .. " needs a Leaf")
		local access = d:GetAttribute("Access")
		ok(access == "Entrance" or access == "Department" or access == "Inside", d.Name .. " has no Access")
		ok(d:FindFirstChild("Reader") ~= nil and d:FindFirstChild("ReaderLight") ~= nil, d.Name .. " needs Reader and ReaderLight")
		access_seen[access or ""] = true
	end
	if d:HasTag("LockedDoor") then ok(type(d:GetAttribute("Room")) == "string" and d.CanCollide, "locked door " .. d:GetFullName()) end
end
for _, n in { "VanEF1", "VanMusterstadt" } do
	local v = vans:FindFirstChild(n)
	local base = v and v.PrimaryPart
	ok(base ~= nil, n .. " missing or without PrimaryPart")
	if base then ok(math.abs((base.CFrame * base.PivotOffset).Y) < 0.05, n .. " does not stand on the ground") end
end
ok(spawnLocations == 1, "SpawnLocation: " .. spawnLocations)
ok(screens == 1, "LaptopScreen: " .. screens)
ok(clocks == 1, "TimeClockScreen: " .. clocks)
ok(lights <= 64, "too many lights: " .. lights)
for _, a in { "Entrance", "Department", "Inside" } do ok(access_seen[a], "no door with Access " .. a) end
for _, d in parts do ok(d.Anchored, d:GetFullName() .. " is not anchored") end

------------------------------------------------------------------ walking: flood fill from the spawn, meters
local STEP, LOW, HIGH = 0.25, 0.3, 1.8
local BODY = 0.25 -- half a player: gaps narrower than 0.5 m count as closed
local X0, Z0, NX, NZ = -45, -45, 480, 360
local blocked = {}
local function addObstacle(p)
	if not p.CanCollide then return end
	local model = p.Parent
	if p.Name == "Leaf" and model and model:HasTag("Door") then return end -- working doors open; locked ones stay closed
	local c, half = p.CFrame, p.Size / 2
	local r, u, l = c.RightVector, c.UpVector, c.LookVector
	local function ext(k) return math.abs(r[k]) * half.X + math.abs(u[k]) * half.Y + math.abs(l[k]) * half.Z end
	local ex, ey, ez = ext("X"), ext("Y"), ext("Z")
	local y1, y2 = (c.Y - ey) / S, (c.Y + ey) / S
	if y2 <= LOW or y1 >= HIGH then return end
	-- heights to test: the overlap of the part with the body, every 0.2 m, both ends included
	local a, b = math.max(LOW, y1), math.min(HIGH, y2)
	local n = math.max(1, math.ceil((b - a) / 0.2))
	for ix = math.max(0, math.floor(((c.X - ex) / S - BODY - X0) / STEP)), math.min(NX, math.ceil(((c.X + ex) / S + BODY - X0) / STEP)) do
		for iz = math.max(0, math.floor(((c.Z - ez) / S - BODY - Z0) / STEP)), math.min(NZ, math.ceil(((c.Z + ez) / S + BODY - Z0) / STEP)) do
			local key = iz * 1000 + ix
			if not blocked[key] then
				for k = 0, n do
					local dx, dy, dz = (X0 + ix * STEP) * S - c.X, (a + (b - a) * k / n) * S - c.Y, (Z0 + iz * STEP) * S - c.Z
					local qx = math.max(0, math.abs(dx * r.X + dy * r.Y + dz * r.Z) - half.X)
					local qy = math.max(0, math.abs(dx * u.X + dy * u.Y + dz * u.Z) - half.Y)
					local qz = math.max(0, math.abs(dx * l.X + dy * l.Y + dz * l.Z) - half.Z)
					if qx * qx + qy * qy + qz * qz < (BODY * S) ^ 2 then blocked[key] = true break end
				end
			end
		end
	end
end
for _, p in parts do addObstacle(p) end
for _, p in vans:GetDescendants() do if p:IsA("BasePart") and p.CFrame.X < 1000 then addObstacle(p) end end

local function cell(pos) return math.round((pos.X / S - X0) / STEP), math.round((pos.Z / S - Z0) / STEP) end
local spawn
for _, f in found do if f.tag == "Spawn" then spawn = f end end
local reached, queue, count, escaped = {}, {}, 0, false
if spawn then
	local sx, sz = cell(spawn.pos)
	ok(not blocked[sz * 1000 + sx], "the spawn itself is blocked")
	reached[sz * 1000 + sx] = true
	queue[1] = { sx, sz }
end
local head = 1
while queue[head] do
	local q = queue[head]
	head += 1
	count += 1
	if q[1] <= 0 or q[2] <= 0 or q[1] >= NX or q[2] >= NZ then escaped = true continue end
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local x, z = q[1] + d[1], q[2] + d[2]
		local key = z * 1000 + x
		if not blocked[key] and not reached[key] then
			reached[key] = true
			table.insert(queue, { x, z })
		end
	end
end
ok(not escaped, "a player can walk out of the map")
-- How close can a player get? Waypoints must be walkable, prompts and NPCs in talking distance
for _, f in found do
	local limit = ({ Waypoint = 0.5, Interact = 1.5, NPC = 1.8, Spawn = 0.3 })[f.tag]
	local best = math.huge
	for _, q in queue do
		best = math.min(best, math.sqrt((X0 + q[1] * STEP - f.pos.X / S) ^ 2 + (Z0 + q[2] * STEP - f.pos.Z / S) ^ 2))
	end
	ok(best <= limit, string.format("%s %s: nearest walkable point %.2f m, limit %.1f m", f.tag, f.id, best, limit))
end

do -- places of lost things
	local cells = {}
	for _, q in queue do table.insert(cells, { (X0 + q[1] * STEP) * S, (Z0 + q[2] * STEP) * S }) end
	require("./lib/lostspots").check(ok, "EF1", all, parts, cells)
end

print(`EF1 {#parts} parts, {#found} anchors, {lights} lights, {math.round(count * STEP * STEP)} m2 walkable; {passed} checks passed, {#fails} failed`)
for _, f in fails do print("FAIL " .. f) end
if #fails > 0 then process.exit(1) end
