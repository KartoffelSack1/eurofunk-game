-- Checks the map of one department floor against docs/CONTRACT.md. Used by build/check_<floor>.luau.
-- spec: name, x (studs), script, parts, lights, anchors = { Waypoint = { ... }, ... }, access = { DoorId = "Department" },
--       stations = { TaskId = { w, h, y, behind } } in meters, walk = { x0, z0, x1, z1 } around the floor in meters
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local S = 3.571
local fails, passed = {}, 0
local function ok(cond, what) if cond then passed += 1 else table.insert(fails, what) end end
return function(spec)
local OX = spec.x -- studs: the floor stands here
local list = roblox.deserializeModel(fs.readFile(`assets/maps/{spec.name}.rbxm`))
ok(#list == 1, "the file must have one root")
local root = list[1]
local all = root:GetDescendants()
local parts, lights, shadowLights = {}, 0, 0
for _, d in all do
	if d:IsA("BasePart") then table.insert(parts, d) end
	if d:IsA("Light") then
		lights += 1
		if d.Shadows then shadowLights += 1 end
		ok(d.Range <= 60, d.Parent.Name .. " light range " .. d.Range)
	end
end
ok(root.Name == spec.name, "root name")
ok(#parts <= spec.parts, "too many parts: " .. #parts)
for _, p in parts do
	if math.max(p.Size.X, p.Size.Y, p.Size.Z) > 2048 then
		ok(false, p.Name .. " is longer than Roblox allows (2048 studs)")
	end
end
ok(lights <= spec.lights, "too many lights: " .. lights)
ok(shadowLights <= 6, "too many lights with shadows: " .. shadowLights)
for _, d in parts do
	ok(d.Anchored, d:GetFullName() .. " is not anchored")
	ok(math.abs(d.CFrame.X - OX) < 2500 and math.abs(d.CFrame.Z) < 2500, d:GetFullName() .. " is far away")
end
local fontUse = 0
for _, d in all do if d:IsA("TextLabel") and tostring(d.FontFace.Family) == "" then fontUse += 1 end end
ok(fontUse == 0, "labels without FontFace: " .. fontUse)
for _, file in { spec.script, "build/lib/studio.luau", "build/lib/shell.luau" } do
	ok(not fs.readFile(file):find("%.Font%s*="), file .. " sets Font, use FontFace")
end

------------------------------------------------------------------ anchors
local found = {}
for tag, want in spec.anchors do
	local key = if tag == "Interact" then "Action" else "Id"
	local seen = {}
	for _, d in all do
		if d:HasTag(tag) then
			local id = d:GetAttribute(key)
			seen[id] = (seen[id] or 0) + 1
			ok(table.find(want, id) ~= nil, `unknown {tag} {id}`)
			ok(d.Transparency == 1 and not d.CanCollide and d.Anchored, `{tag} {id} must be invisible, anchored, non-colliding`)
			if tag == "Interact" then ok(type(d:GetAttribute("Prompt")) == "string", `{tag} {id} has no Prompt`) end
			if tag ~= "Ambience" then table.insert(found, { tag = tag, id = id, pos = d.CFrame.Position }) end
		end
	end
	for _, id in want do
		local n = seen[id] or 0
		ok(if tag == "Ambience" then n >= 1 else n == 1, `{tag} {id}: found {n}`)
	end
end
for i, a in found do for j = i + 1, #found do
	local b = found[j]
	if a.tag == "Interact" and b.tag == "Interact" then
		local d = (a.pos - b.pos).Magnitude
		ok(d >= 12, string.format("prompts %s and %s are only %.1f studs apart", a.id, b.id, d))
	end
end end

------------------------------------------------------------------ doors
local ids = {}
for _, d in all do
	if d:HasTag("Door") then
		ok(d:FindFirstChild("Leaf") ~= nil, d.Name .. " needs a Leaf")
		local access = d:GetAttribute("Access")
		ok(access == "Department" or access == "Inside", d.Name .. " has no Access")
		ok(d:FindFirstChild("Reader") ~= nil and d:FindFirstChild("ReaderLight") ~= nil, d.Name .. " needs Reader and ReaderLight")
		ids[d:GetAttribute("Id")] = access
	end
	if d:HasTag("LockedDoor") then ok(type(d:GetAttribute("Room")) == "string" and d.CanCollide, "locked door " .. d:GetFullName()) end
	if d.Name == "LedBlink" then ok(type(d:GetAttribute("Rate")) == "number", "LedBlink without Rate") end
end
for id, access in spec.access do ok(ids[id] == access, `door {id}: {ids[id]}`) end

------------------------------------------------------------------ stations: View sees the whole Board, the play space is empty
local function rayHits(p, from, to) -- segment against the box of a part
	local a, b = p.CFrame:PointToObjectSpace(from), p.CFrame:PointToObjectSpace(to)
	local half, t0, t1 = p.Size / 2, 0, 1
	for _, k in { "X", "Y", "Z" } do
		local d = b[k] - a[k]
		if math.abs(d) < 1e-6 then
			if math.abs(a[k]) > half[k] then return false end
		else
			local u, v = (-half[k] - a[k]) / d, (half[k] - a[k]) / d
			t0, t1 = math.max(t0, math.min(u, v)), math.min(t1, math.max(u, v))
			if t0 > t1 then return false end
		end
	end
	return true
end
local stations, wanted = 0, 0
for _ in spec.stations do wanted += 1 end
for _, m in all do
	if not m:HasTag("Station") then continue end
	stations += 1
	local id = m:GetAttribute("Id")
	local view, board, size = m:FindFirstChild("View"), m:FindFirstChild("Board"), spec.stations[id]
	ok(view ~= nil and board ~= nil and size ~= nil, "station " .. tostring(id))
	if not (view and board and size) then continue end
	ok(math.abs(board.Size.X / S - size[1]) < 0.01 and math.abs(board.Size.Y / S - size[2]) < 0.01, id .. " board size")
	ok(math.abs(board.CFrame.Y / S - size[3]) < 0.01, id .. " board height")
	local eye, bf = view.CFrame.Position, board.CFrame
	ok(bf.LookVector:Dot((eye - bf.Position).Unit) > 0.98, id .. " Board does not face the View")
	-- everything on the board, with 5 % margin, inside the picture (FOV 50, 16:9)
	local V3 = roblox.Vector3
	local blockers = {}
	for gx = -1.05, 1.06, 0.15 do for gy = -1.0, 1.01, 0.2 do
		local at = bf * V3.new(gx * board.Size.X / 2, gy * board.Size.Y / 2, 0)
		local c = view.CFrame:PointToObjectSpace(at)
		ok(-c.Z > 0 and math.abs(c.Y / c.Z) < math.tan(math.rad(25)) and math.abs(c.X / c.Z) < math.tan(math.rad(25)) * 16 / 9, id .. " board is outside of the picture")
		local to = at + bf.LookVector * -(size[4] - 0.01) * S
		for _, p in parts do
			if p.Transparency < 0.98 and not blockers[p] and (p.CFrame.Position - at).Magnitude < 60 + p.Size.Magnitude and rayHits(p, eye, to) then blockers[p] = true end
		end
	end end
	for p in blockers do ok(false, `{id}: {p:GetFullName()} stands between View and Board at {string.format("%.1f %.1f %.1f", (p.CFrame.X - OX) / S, p.CFrame.Y / S, p.CFrame.Z / S)}`) end
end
ok(stations == wanted, "stations: " .. stations)

------------------------------------------------------------------ nothing floats: parts that touch, seen from the floor and the walls
do
	local CELL = 6
	local grid, boxes = {}, {}
	for i, p in parts do
		if p.Transparency > 0.98 or p:FindFirstAncestor("Outlook") or p:FindFirstAncestor("Plant") or p:FindFirstAncestor("Pendant") then continue end
		local c, h = p.CFrame, p.Size / 2
		local r, u, l = c.RightVector, c.UpVector, c.LookVector
		local e = {}
		for _, k in { "X", "Y", "Z" } do e[k] = math.abs(r[k]) * h.X + math.abs(u[k]) * h.Y + math.abs(l[k]) * h.Z + 0.06 end
		boxes[i] = { c.X - e.X, c.X + e.X, c.Y - e.Y, c.Y + e.Y, c.Z - e.Z, c.Z + e.Z }
		local b = boxes[i]
		if (b[2] - b[1]) * (b[6] - b[5]) > 3000 then continue end
		for x = math.floor(b[1] / CELL), math.floor(b[2] / CELL) do for z = math.floor(b[5] / CELL), math.floor(b[6] / CELL) do
			local key = x * 10000 + z
			grid[key] = grid[key] or {}
			table.insert(grid[key], i)
		end end
	end
	local done, queue = {}, {}
	for i, b in boxes do
		local p = parts[i]
		if p.Name == "Wall" or p.Name == "Roof" or p.Name == "Floor" or p.Name:find("Floor$") or p.Name == "Foundation" or p.Name == "Glass" or b[3] <= 0.05 * S then done[i] = true table.insert(queue, i) end
	end
	local head = 1
	while queue[head] do
		local i = queue[head]
		head += 1
		local a = boxes[i]
		for x = math.floor(a[1] / CELL), math.floor(a[2] / CELL) do for z = math.floor(a[5] / CELL), math.floor(a[6] / CELL) do
			for _, j in grid[x * 10000 + z] or {} do
				if done[j] then continue end
				local b = boxes[j]
				if a[1] <= b[2] and b[1] <= a[2] and a[3] <= b[4] and b[3] <= a[4] and a[5] <= b[6] and b[5] <= a[6] then done[j] = true table.insert(queue, j) end
			end
		end end
	end
	local groups = {}
	for i in boxes do
		if not done[i] then
			local p = parts[i]
			local name = p.Parent.Name .. "." .. p.Name
			groups[name] = groups[name] or string.format("%s floats at %.2f %.2f %.2f", name, (p.CFrame.X - OX) / S, p.CFrame.Y / S, p.CFrame.Z / S)
		end
	end
	for _, line in groups do ok(false, line) end
end

------------------------------------------------------------------ walking: flood fill from the spawn, meters
local STEP, LOW, HIGH = 0.25, 0.3, 1.8
local BODY = 0.25 -- half a player: gaps narrower than 0.5 m count as closed
local X0, Z0 = spec.walk[1], spec.walk[2]
local NX, NZ = (spec.walk[3] - X0) // STEP, (spec.walk[4] - Z0) // STEP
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
	for ix = math.max(0, math.floor(((c.X - OX - ex) / S - BODY - X0) / STEP)), math.min(NX, math.ceil(((c.X - OX + ex) / S + BODY - X0) / STEP)) do
		for iz = math.max(0, math.floor(((c.Z - ez) / S - BODY - Z0) / STEP)), math.min(NZ, math.ceil(((c.Z + ez) / S + BODY - Z0) / STEP)) do
			local key = iz * 1000 + ix
			if not blocked[key] then
				for k = 0, n do
					local dx, dy, dz = (X0 + ix * STEP) * S + OX - c.X, (a + (b - a) * k / n) * S - c.Y, (Z0 + iz * STEP) * S - c.Z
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

local function cell(pos) return math.round(((pos.X - OX) / S - X0) / STEP), math.round((pos.Z / S - Z0) / STEP) end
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
	local limit = ({ Waypoint = 0.5, Interact = 1.5, NPC = 1.8, Spawn = 0.3, StationSpot = 0.5 })[f.tag]
	local best = math.huge
	for _, q in queue do
		best = math.min(best, math.sqrt((X0 + q[1] * STEP - (f.pos.X - OX) / S) ^ 2 + (Z0 + q[2] * STEP - f.pos.Z / S) ^ 2))
	end
	ok(best <= limit, string.format("%s %s: nearest walkable point %.2f m, limit %.1f m", f.tag, f.id, best, limit))
end

do -- places of lost things
	local cells = {}
	for _, q in queue do table.insert(cells, { (X0 + q[1] * STEP) * S + OX, (Z0 + q[2] * STEP) * S }) end
	if spec.candidates then spec.candidates(all, parts, cells) end
	require("./lostspots").check(ok, spec.name, all, parts, cells)
end

print(`{spec.name} {#parts} parts, {#found} anchors, {lights} lights ({shadowLights} with shadows), {math.round(count * STEP * STEP)} m2 walkable; {passed} checks passed, {#fails} failed`)
for _, f in fails do print("FAIL " .. f) end
if #fails > 0 then process.exit(1) end
end
