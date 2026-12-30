--[[
What the game file looks like after the one-time import in Studio: the real Setup script runs on stand-ins for the
meshes (boxes with the right names, no shapes), the result goes to out/imported. Then the robots can play in it:
    lune run tests/sim/imported.luau
    PROJECT=out/imported/project.json lune run tests/sim/ground.luau        (or playthrough.luau pc, lift.luau ...)
]]
local fs, roblox, serde = require("@lune/fs"), require("@lune/roblox") :: any, require("@lune/serde")
local process = require("@lune/process")
local Sim = require("./runtime") :: any
Sim.withGround = true
local read = Sim.read
local dm = Sim.startServer()
Sim.run(1)
local server = dm.game
local folder = server:GetService("ServerStorage").StJohann
local rows = Sim.require(folder.Meshes1)
Sim.as(dm, function()
	local models: { [string]: any } = {}
	for i, e in rows do
		models[e.f] = models[e.f] or Sim.make("Model", dm, e.f, dm.workspace)
		local p = Sim.make("MeshPart", dm, e.n .. (if i % 2 == 0 then "_Node" else ""), models[e.f])
		p.Size = roblox.Vector3.new(e.s[1], e.s[2], e.s[3])
		p.CFrame = roblox.CFrame.new(500, 0, i) -- wherever the importer drops it
	end
	models.trees = Sim.make("Model", dm, "trees", dm.workspace)
	for _, kind in Sim.require(folder.TreeTypes) do
		for _, q in kind.parts do
			local p = Sim.make("MeshPart", dm, q.n, models.trees)
			p.Size = roblox.Vector3.new(1, 1, 1)
		end
	end
end)
local done = false
Sim.as(dm, function()
	Sim.require(folder.Setup).run()
	done = true
end)
Sim.run(5)
local town = dm.workspace:FindFirstChild("StJohann")
local outside = dm.workspace.Map.EF1:FindFirstChild("Outside")
print("finished", done, "simple outside gone", outside == nil, "problems", #Sim.errors, #Sim.warnings)
for _, text in Sim.errors do
	print("error", text)
end
for _, text in Sim.warnings do
	print("warning", text)
end

local count = 0
local function copy(o: any): any
	local class = o.ClassName
	local new = roblox.Instance.new(class)
	new.Name = o.Name
	if o:IsA("BasePart") then
		count += 1
		new.Size, new.CFrame, new.Anchored = read(o, "Size"), read(o, "CFrame"), read(o, "Anchored")
		-- a box is no stand-in for a railing or a street with its true shape
		new.CanCollide = read(o, "CanCollide") and (class ~= "MeshPart" or string.sub(o.Name, 1, 4) == "Car_")
		new.CanQuery, new.CanTouch, new.Transparency =
			read(o, "CanQuery"), read(o, "CanTouch"), read(o, "Transparency")
	end
	for _, kid in o:GetChildren() do
		if kid:IsA("BasePart") or kid:IsA("Model") or kid:IsA("Folder") then
			copy(kid).Parent = new
		end
	end
	return new
end
fs.writeDir("out/imported")
fs.writeFile("out/imported/StJohann.rbxm", roblox.serializeModel({ copy(town) }))
local ef1 = roblox.deserializeModel(fs.readFile("assets/maps/EF1.rbxm"))[1]
ef1.Outside:Destroy()
fs.writeFile("out/imported/EF1.rbxm", roblox.serializeModel({ ef1 }))
local project = serde.decode("json", fs.readFile("default.project.json"))
project.tree.Workspace.StJohann = { ["$path"] = "out/imported/StJohann.rbxm" }
project.tree.Workspace.Map.EF1["$path"] = "out/imported/EF1.rbxm"
fs.writeFile("out/imported/project.json", serde.encode("json", project))
print(count, "parts in the town")
process.exit(if done and outside == nil and #Sim.errors + #Sim.warnings == 0 then 0 else 1)
