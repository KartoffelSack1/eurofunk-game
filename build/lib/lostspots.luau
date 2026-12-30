-- Rules for the places of lost things (tag LostSpot). Used by checkfloor.luau and check_ef1.luau.
-- The spot is a box of 0.5 m, its lower face lies on the thing that carries it. Units: map meters without the shift in x.
local S = 3.571
local L = {}
L.REACH, L.APART = 7, 12 -- studs

-- plain numbers of a part: property access is slow
local function plain(p)
	local c, h = p.CFrame, p.Size / 2
	local r, u, l = c.RightVector, c.UpVector, c.LookVector
	return { p = p, x = c.X, y = c.Y, z = c.Z, rad = p.Size.Magnitude / 2, clear = p.Transparency >= 0.4, r.X, r.Y, r.Z, u.X, u.Y, u.Z, -l.X, -l.Y, -l.Z, h.X, h.Y, h.Z }
end
local function to(q, x, y, z)
	x -= q.x y -= q.y z -= q.z
	return x * q[1] + y * q[2] + z * q[3], x * q[4] + y * q[5] + z * q[6], x * q[7] + y * q[8] + z * q[9]
end
-- segment against the box of a part
local function hits(q, ax, ay, az, bx, by, bz)
	-- far from the segment? middle and half length are enough for most
	local mx, my, mz = (ax + bx) / 2 - q.x, (ay + by) / 2 - q.y, (az + bz) / 2 - q.z
	local long = math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2 + (az - bz) ^ 2) / 2 + q.rad
	if mx * mx + my * my + mz * mz > long * long then return false end
	local a1, a2, a3 = to(q, ax, ay, az)
	local b1, b2, b3 = to(q, bx, by, bz)
	local t0, t1 = 0, 1
	for k = 1, 3 do
		local a, b = if k == 1 then a1 elseif k == 2 then a2 else a3, if k == 1 then b1 elseif k == 2 then b2 else b3
		local d, half = b - a, q[9 + k]
		if math.abs(d) < 1e-6 then
			if math.abs(a) > half then return false end
		else
			local u, v = (-half - a) / d, (half - a) / d
			t0, t1 = math.max(t0, math.min(u, v)), math.min(t1, math.max(u, v))
			if t0 > t1 then return false end
		end
	end
	return true
end

-- world: { parts, prompts = { studs }, boards = Station models, cells = { { x, z } } studs, floor height is 0 }
function L.world(all, parts, cells)
	local w = { parts = {}, cells = cells, prompts = {}, stations = {} }
	for _, p in parts do if p.Transparency < 0.95 then table.insert(w.parts, plain(p)) end end
	for _, d in all do
		if d:HasTag("Interact") then table.insert(w.prompts, d.CFrame.Position) end
		if d:HasTag("Station") then table.insert(w.stations, d) end
	end
	return w
end
-- Returns nil when the place is good, else what is wrong. Second value: share of the places around from which it is hidden
function L.problem(w, at)
	for _, q in w.prompts do if (q - at).Magnitude < L.APART then return "close to a prompt" end end
	for _, m in w.stations do
		local board, view = m:FindFirstChild("Board"), m:FindFirstChild("View")
		if board and view then
			local q = board.CFrame:PointToObjectSpace(at)
			local far = (view.CFrame.Position - board.CFrame.Position).Magnitude
			if math.abs(q.X) < board.Size.X / 2 + 1 and q.Z < 1 and q.Z > -far - 1 then return "in front of a station" end
		end
	end
	local near, carried, X, Y, Z = {}, false, at.X, at.Y, at.Z
	for _, q in w.parts do
		local far = (q.x - X) ^ 2 + (q.y - Y) ^ 2 + (q.z - Z) ^ 2
		if far < (q.rad + 26) ^ 2 then
			table.insert(near, q)
			if far < (q.rad + 2) ^ 2 then
				local a, b, c = to(q, X, Y, Z)
				if q.rad > 0.18 and math.abs(a) < q[10] + 0.13 * S and math.abs(b) < q[11] + 0.13 * S and math.abs(c) < q[12] + 0.13 * S then return "stands inside of " .. q.p:GetFullName() end
				if not carried then
					a, b, c = to(q, X, Y - 0.27 * S, Z)
					carried = math.abs(a) <= q[10] and math.abs(b) <= q[11] + 0.05 and math.abs(c) <= q[12]
				end
			end
		end
	end
	if not carried then return "nothing carries it" end
	table.sort(near, function(a, b) return a.rad > b.rad end) -- walls and big things first
	local function free(x, y, z, solid)
		for _, q in near do if (solid or not q.clear) and hits(q, x, y, z, X, Y, Z) then return false end end
		return true
	end
	local reach, seen, tried = false, 0, 0
	for i, c in w.cells do
		local flat = math.sqrt((c[1] - X) ^ 2 + (c[2] - Z) ^ 2)
		if flat > 22 then continue end
		if not reach and math.sqrt(flat * flat + (Y - 3) ^ 2) <= L.REACH - 0.2 then reach = free(c[1], 3, c[2], true) or free(c[1], 5.6, c[2], true) end
		if i % 29 == 0 then
			tried += 1
			if free(c[1], 5.9, c[2]) then seen += 1 end
		end
	end
	if not reach then return "out of reach" end
	if seen == 0 then return "seen from nowhere" end
	return nil, 1 - seen / math.max(tried, 1)
end
-- Checks the four spots of a floor. ok = function(cond, text)
function L.check(ok, place, all, parts, cells)
	local w = L.world(all, parts, cells)
	local spots = {}
	for _, d in all do
		if d:HasTag("LostSpot") then
			local id = tostring(d:GetAttribute("Id"))
			ok(spots[id] == nil, "LostSpot twice: " .. id)
			spots[id] = d
			ok(d.Transparency == 1 and not d.CanCollide and d.Anchored and math.abs(d.Size.X / S - 0.5) < 0.01, `LostSpot {id} must be invisible, anchored, non-colliding, 0.5 m`)
			local bad = L.problem(w, d.CFrame.Position)
			ok(bad == nil, `LostSpot {id}: {bad}`)
			for other, e in spots do ok(e == d or (e.CFrame.Position - d.CFrame.Position).Magnitude >= L.APART, `LostSpots {id} and {other} are too close`) end
		end
	end
	local n = 0
	for id in spots do n += 1 ok(string.match(id, "^" .. place .. "[1-4]$") ~= nil, "unknown LostSpot " .. id) end
	ok(n == 4, "LostSpots: " .. n)
end
return L
