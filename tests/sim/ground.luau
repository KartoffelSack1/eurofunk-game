-- The voxel ground of the town: it must be there, stay out of EF1 and lie under the streets. Needs the town:
--     lune run tests/sim/imported.luau && PROJECT=out/imported/project.json lune run tests/sim/ground.luau
local process = require("@lune/process")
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
	if x >= -56 and x < 188 and z >= -52 and z < 36 and height > -2 then
		inside += 1
	end
end
check(cells > 1000000, `the ground is there: {cells} columns`)
check(inside == 0, `no ground in the rooms of EF1: {inside} columns`)
local function heightAt(x: number, z: number): number?
	return ground[`{x // 4 * 4},{z // 4 * 4}`]
end
-- the exact invisible floor of the place where the player walks: wedges whose +-X side is the top
local floors, covered, worst = 0, 0, 0
for _, part in Sim.server.workspace.StJohann.Zone:GetDescendants() do
	if part.Name == "Floor" then
		local cf = Sim.read(part, "CFrame")
		local h = heightAt(cf.X, cf.Z)
		if h then
			local top = cf.Y + Sim.read(part, "Size").X / 2
			floors += 1
			if h > top + 0.2 then
				covered += 1
				worst = math.max(worst, h - top)
			end
		end
	end
end
check(
	floors > 1000 and covered <= floors * 0.01,
	`{covered} of {floors} floor pieces are under the ground, worst {math.floor(worst * 10) / 10} studs`
)
check(#Sim.errors == 0 and #Sim.warnings == 0, "no errors")
process.exit(if failed > 0 then 1 else 0)
