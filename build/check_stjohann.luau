-- The town must stay inside Roblox's limits, out of the rooms of EF1 and out of the player's way.
local fs, roblox = require("@lune/fs"), require("@lune/roblox")
local root = roblox.deserializeModel(fs.readFile("assets/maps/StJohann.rbxm"))[1]
local checks, failed, parts = 0, 0, 0
local function ok(good, text)
	checks += 1
	if not good then failed += 1 if failed <= 15 then print("FAIL", text) end end
end
local M = 3.571
for _, p in root:GetDescendants() do
	if not p:IsA("BasePart") then continue end
	parts += 1
	local s, at = p.Size, p.CFrame.Position
	ok(p.Anchored and not p.CanCollide, p.Name .. " is only to look at")
	ok(math.max(s.X, s.Y, s.Z) <= 2048 and math.min(s.X, s.Y, s.Z) >= 0.05, p.Name .. " size")
	ok(at.Magnitude < 11000, p.Name .. " is far from the other floors")
	-- corners and middle, for a room box a bit smaller than the house
	local inside = false
	-- a wedge has no top edge at its front
	for _, c in { { 0, 0, 0 }, { 1, 1, 1 }, { 1, 1, -1 }, { 1, -1, 1 }, { -1, 1, 1 }, { -1, -1, 1 }, { -1, 1, -1 }, { 1, -1, -1 }, { -1, -1, -1 } } do
		if p.ClassName == "WedgePart" and c[2] == 1 and c[3] == -1 then continue end
		local q = p.CFrame * roblox.Vector3.new(c[1] * s.X / 2, c[2] * s.Y / 2, c[3] * s.Z / 2)
		if q.X > -14.5 * M and q.X < 51.5 * M and q.Z > -14 * M and q.Z < 12.6 * M and q.Y > 0 and q.Y < 3.2 * M then inside = true end
	end
	ok(not inside, `{p.Name} stands in EF1 at {at}`)
end
ok(parts <= 12000, "too many parts")
print(`StJohann {parts} parts; {checks} checks passed, {failed} failed`)
