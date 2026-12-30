-- The voxel ground of the town: it must be there, stay out of EF1 and lie under the streets.
local fs, roblox, process = require("@lune/fs"), require("@lune/roblox") :: any, require("@lune/process")
local Sim = require("./runtime") :: any
Sim.withGround = true
Sim.startServer()
Sim.run(6)
local failed = 0
local function check(ok: boolean, text: string)
	print((if ok then "ok    " else "FAIL  ") .. text)
	failed += if ok then 0 else 1
end
local cells, inside = 0, 0
local ground = Sim.ground
for key, height in ground do
	cells += 1
	local at = string.split(key, ",")
	local x, z = tonumber(at[1]) :: number, tonumber(at[2]) :: number
	if x >= -56 and x < 188 and z >= -52 and z < 44 and height > -2 then
		inside += 1
	end
end
check(cells > 1000000, `the ground is there: {cells} columns`)
check(inside == 0, `no ground in the rooms of EF1: {inside} columns`)
local function heightAt(x: number, z: number): number?
	return ground[`{x // 4 * 4},{z // 4 * 4}`]
end
local root = roblox.deserializeModel(fs.readFile("assets/maps/StJohann.rbxm"))[1]
for _, name in { "Streets", "Water", "Houses" } do
	local all, covered, worst, near = 0, 0, 0, 0
	for _, part in root.Lite:FindFirstChild(name):GetChildren() do
		if name == "Houses" and part.Name ~= "House" then
			continue
		end
		local at = part.CFrame.Position
		local h = heightAt(at.X, at.Z)
		if h then
			all += 1
			local top = at.Y + (if name == "Houses" then part.Size.Y / 2 - 7 else 0)
			if h > top + 0.7 then
				covered += 1
				near += if at.Magnitude < 650 then 1 else 0 -- what the player sees well
				worst = math.max(worst, h - top)
			end
		end
	end
	check(
		near <= 2 and covered < all * 0.08,
		`{name}: {covered} of {all} are under the ground, {near} of them close, worst {math.floor(worst * 10) / 10} studs`
	)
end
check(#Sim.errors == 0 and #Sim.warnings == 0, "no errors")
process.exit(if failed > 0 then 1 else 0)
