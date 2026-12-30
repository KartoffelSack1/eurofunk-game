--[[
Saves the people of the game as they stand in one moment, so render.sh can take their picture.
    lune run tests/sim/npcs.luau out.rbxlx              all in a row
    lune run tests/sim/npcs.luau out.rbxlx map          at their places in EF1
    lune run tests/sim/npcs.luau out.rbxlx row 9 FrontDesk    after 9 s, FrontDesk is talking
IDS=ITSolLead,ITSolMate1 (environment): only these in the row; DONE=1: with a save that is in IT Solutions.
PLACE=EF8First (environment, with map): that floor instead of EF1, without the walk check.
Prints parts of the map that background colleagues touch.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox") :: any
local Sim = require("./runtime")
local read = Sim.read
local CF, V3 = roblox.CFrame, roblox.Vector3

local out, mode, seconds, talker =
	process.args[1], process.args[2] or "row", tonumber(process.args[3]) or 6, process.args[4]
Sim.startServer()
if process.env.DONE then
	local PlayerData = Sim.require(Sim.server.game:GetService("ServerScriptService").Server.PlayerData)
	local Game = require("../../src/shared/Game") :: any
	PlayerData.load = function(player)
		local state = Game.new()
		state.step, state.chip, state.clockedIn, state.laptop = "Done", true, true, 1
		state.passed.MSol, state.met.MSol = true, true
		PlayerData.set(player, state)
		return state
	end
end
local bus: any
Sim.onRequire.Npc = function(module)
	for _, id in string.split(process.env.IDS or "", ",") do
		module.roles[id] = module.roles[id] or id -- people of a department that is not written yet
	end
end
Sim.onRequire.Bus = function(module)
	bus = module
end
local client = Sim.join(1, { viewport = roblox.Vector2.new(1920, 1080), touch = false })
Sim.run(2)
-- only people near the camera move: visit each of them
client.camera._props.CameraType = Sim.E.CameraType.Scriptable
for _, model in client.workspace:FindFirstChild("Npcs")._kids do
	client.camera._props.CFrame = read(model:FindFirstChild("Root"), "CFrame")
	Sim.run(seconds / 6)
end
if talker then
	Sim.as(client, function()
		bus.fire("Dialog", talker)
	end)
	Sim.run(1.4)
end
for _, item in Sim.errors do
	print("ERROR", item.file, item.line, item.message)
end

local place = roblox.Instance.new("DataModel")
local world = place:GetService("Workspace")
local ORDER = {
	"FrontDesk",
	"ComSolLead",
	"Colleague1",
	"Colleague2",
	"Dispatcher",
	"GoblinHero",
	"Walk1",
	"Walk2",
	"Walk3",
	"Desk1",
	"Desk2",
	"Desk3",
	"ITCoreLead",
	"ITCoreMate1",
	"ITCoreMate2",
	"ProductionLead",
	"ProductionMate1",
	"ProductionMate2",
	"BoardLead",
	"BoardMate1",
	"BoardMate2",
	"Cook8",
	"Storekeeper",
}
if process.env.IDS then
	ORDER = string.split(process.env.IDS, ",")
end
local COPY = { "Size", "Color", "Material", "Shape", "Transparency", "Anchored", "CastShadow" }

local function copyGui(from: any, to: any)
	for _, kid in from._kids do
		local class = kid._class.name
		if
			class ~= "SurfaceGui"
			and class ~= "TextLabel"
			and class ~= "PointLight"
			and class ~= "SpecialMesh"
		then
			continue
		end
		local new = roblox.Instance.new(class)
		for _, key in
			{
				"Face",
				"SizingMode",
				"PixelsPerStud",
				"BackgroundTransparency",
				"Text",
				"TextScaled",
				"TextColor3",
				"TextXAlignment",
				"Color",
				"Range",
				"Brightness",
				"MeshType",
				"Scale",
			}
		do
			if kid._class.all[key] then
				local value = read(kid, key)
				if value ~= nil then
					pcall(function()
						new[key] = value
					end)
				end
			end
		end
		if class == "TextLabel" then
			new.Size = roblox.UDim2.fromScale(1, 1)
		end
		new.Parent = to
		copyGui(kid, new)
	end
end

local folder = client.workspace:FindFirstChild("Npcs")
for _, model in folder._kids do
	if mode == "row" and not table.find(ORDER, model._name) then
		continue
	end
	local slot = table.find(ORDER, model._name) or 1
	local frames = {}
	local root = model:FindFirstChild("Root")
	local start = read(root, "CFrame")
	if mode == "row" then
		local sits = string.sub(model._name, 1, 4) == "Desk"
		local column = (slot - 1) % 6
		start = CF.new(column * 3.6 - 9, start.Y, if slot > 6 then -7 else 0)
			* CF.Angles(0, if sits then 2.4 else math.rad(172 + column * 3), 0)
	end
	frames[root] = start
	local open = true
	while open do
		open = false
		for _, part in model._kids do
			if frames[part] or not part._class.chain.BasePart then
				continue
			end
			local hold = part:FindFirstChildOfClass("Weld") or part:FindFirstChildOfClass("Motor6D")
			local base = hold and read(hold, "Part0")
			if base and frames[base] then
				frames[part] = frames[base] * read(hold, "C0") * read(hold, "C1"):Inverse()
				open = true
			end
		end
	end
	local copy = roblox.Instance.new("Model")
	copy.Name = model._name
	local count = 0
	for part, frame in frames do
		count += 1
		local new = roblox.Instance.new("Part")
		new.Name = part._name
		for _, key in COPY do
			local value = read(part, key)
			if value ~= nil then
				pcall(function()
					new[key] = value
				end)
			end
		end
		new.Anchored = true
		new.CFrame = frame
		copyGui(part, new)
		new.Parent = copy
	end
	print(model._name, count, "parts")
	copy.Parent = world
	if
		#process.args > 4
		and process.args[5] == "touch"
		and mode == "map"
		and (string.sub(model._name, 1, 4) == "Walk")
	then
		print(model._name, start.Position)
	end
end
if mode == "row" then
	local floor = roblox.Instance.new("Part")
	floor.Anchored, floor.Size, floor.CFrame, floor.Color =
		true, V3.new(60, 1, 60), CF.new(0, -0.5, 0), roblox.Color3.fromHex("#C9CDD2")
	floor.Parent = world
	local wall = roblox.Instance.new("Part")
	wall.Anchored, wall.Size, wall.CFrame, wall.Color =
		true, V3.new(60, 14, 1), CF.new(0, 7, -14), roblox.Color3.fromHex("#E9EBEE")
	wall.Parent = world
else
	for _, item in roblox.deserializeModel(fs.readFile(`assets/maps/{process.env.PLACE or "EF1"}.rbxm`)) do
		item.Parent = world
	end
end
-- the ways of the walkers must be free
local Npc = client.workspace:FindFirstChild("Npcs")
local touched = {}
for _ = 1, if process.env.PLACE then 0 else 45 * 60 do
	client.camera._props.CFrame = CF.new(80, 5, 0)
	Sim.frame()
	if Sim.frames % 10 ~= 0 then
		continue
	end
	for _, id in { "Walk1", "Walk2", "Walk3" } do
		local at = read(Npc:FindFirstChild(id):FindFirstChild("Root"), "CFrame").Position
		for part in client.parts do
			if part._parent and part._parent._parent == Npc then
				continue
			end
			local s = read(part, "Size")
			local l = read(part, "CFrame"):PointToObjectSpace(V3.new(at.X, 2.9, at.Z))
			if
				read(part, "Transparency") < 1
				and math.abs(l.X) < s.X / 2 + 0.8
				and math.abs(l.Y) < s.Y / 2 + 1.8
				and math.abs(l.Z) < s.Z / 2 + 0.8
				and not touched[part]
			then
				touched[part] = true
				print("touches", id, part:GetFullName(), at)
			end
		end
	end
end
fs.writeFile(out, roblox.serializePlace(place, true))
