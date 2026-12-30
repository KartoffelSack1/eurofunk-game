--!strict
-- One lost thing from the shapes of shared/LostThings: a flat picture for screens and a real thing for the world.
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local LostThings = require(Shared:WaitForChild("LostThings"))

local hex = Color3.fromHex
local box = UIKit.box
local SHADOW = hex("#0E1116")

local LostArt = {}

-- x, y = middle. Without `found` only the dark outline.
function LostArt.picture(
	parent: Instance,
	thing: LostThings.Thing,
	x: number,
	y: number,
	size: number,
	found: boolean,
	z: number?
): Frame
	local frame = box(parent, x, y, size, size, SHADOW, { c = true, t = 1, name = "Lost" .. thing.id, z = z })
	local field = box(frame, 0, 0, 100, 100, SHADOW, { t = 1 })
	local scale = Instance.new("UIScale")
	scale.Scale = size / 100
	scale.Parent = field
	for i, one in thing.shapes do
		local color = if found then hex(one.color) else SHADOW
		local part = box(field, one.x, one.y, one.w, one.h, color, {
			c = true,
			rot = one.rot,
			r = if one.kind == "box" then one.r or 1 else nil,
			rr = if one.kind == "box" then nil else 0.5,
			to = if found then color:Lerp(Color3.new(), 0.2) else nil,
			z = i,
		})
		if one.words and found then
			UIKit.label({
				Size = UDim2.fromScale(1, 1),
				Text = one.words,
				TextColor3 = hex("#22272D"),
				TextSize = math.min(one.h * 0.8, one.w * 0.36),
				TextWrapped = false,
				TextXAlignment = Enum.TextXAlignment.Center,
				bold = true,
				ZIndex = i + 1,
				Parent = part,
			})
		end
	end
	return frame
end

local function solid(one: LostThings.Shape, unit: number, deep: number): BasePart
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	part.Color = hex(one.color)
	if one.kind == "disc" then
		part.Shape = Enum.PartType.Cylinder -- its axis is X
		part.Size = Vector3.new(deep * unit, one.h * unit, one.w * unit)
	else
		part.Size = Vector3.new(one.w * unit, one.h * unit, deep * unit)
		if one.kind == "ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
	end
	return part
end

-- A model with its pivot in the middle, `height` studs big. The front looks to +Z, the back shows the same.
function LostArt.model(thing: LostThings.Thing, height: number): Model
	local model = Instance.new("Model")
	model.Name = "Lost" .. thing.id
	local unit = height / 100
	local heart = Instance.new("Part") -- never seen, holds the prompt and the glitter
	heart.Name = "Heart"
	heart.Anchored, heart.CanCollide, heart.CanQuery, heart.CanTouch = true, false, false, false
	heart.Transparency = 1
	heart.Size = Vector3.one * 0.4
	heart.Parent = model
	model.PrimaryPart = heart
	for i, one in thing.shapes do
		local usual = if one.kind == "ball" then math.min(one.w, one.h) + i else 14 + i * 2
		local deep = math.max(one.deep or usual, 4)
		local part = solid(one, unit, deep)
		local at = CFrame.new((one.x - 50) * unit, (50 - one.y) * unit, 0)
			* CFrame.Angles(0, 0, -math.rad(one.rot or 0))
		part.CFrame = if one.kind == "disc" then at * CFrame.Angles(0, math.pi / 2, 0) else at
		if one.words then
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local gui = Instance.new("SurfaceGui")
				gui.Face = face
				gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud = 120
				gui.Parent = part
				UIKit.label({
					Size = UDim2.fromScale(1, 1),
					Text = one.words,
					TextColor3 = hex("#22272D"),
					TextScaled = true,
					TextXAlignment = Enum.TextXAlignment.Center,
					bold = true,
					Parent = gui,
				})
			end
		end
		part.Parent = model
	end
	return model
end

return LostArt
