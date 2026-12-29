-- Small building kit for the lune map scripts. All sizes in METERS, converted to studs here.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3, UDim2, Enum =
	roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.UDim2, roblox.Enum

local kit = {}
kit.S = 3.571
kit.roblox = roblox
kit.colors = {
	red = Color3.fromHex("#E4003B"), grey = Color3.fromHex("#8A9099"), dark = Color3.fromHex("#1A1D21"),
	white = Color3.fromHex("#F5F6F8"), wood = Color3.fromHex("#C89B6A"), carpet = Color3.fromHex("#4A4F57"),
	glass = Color3.fromHex("#BFE3F0"), green = Color3.fromHex("#35B66B"),
}

function kit.v(x, y, z) return Vector3.new(x * kit.S, y * kit.S, z * kit.S) end
-- CFrame at a position in meters, rotated in degrees (Y first)
function kit.cf(x, y, z, ry, rx, rz)
	return CFrame.new(x * kit.S, y * kit.S, z * kit.S)
		* CFrame.Angles(0, math.rad(ry or 0), 0) * CFrame.Angles(math.rad(rx or 0), 0, math.rad(rz or 0))
end
function kit.group(name, parent, class)
	local g = Instance.new(class or "Model"); g.Name = name; if parent then g.Parent = parent end
	return g
end
-- p: name, size {x,y,z} m, cf (kit.cf) = center, color, material (string), transparency, collide, shape, class, parent
function kit.part(p)
	local part = Instance.new(p.class or "Part")
	part.Name = p.name or "Part"
	part.Size = kit.v(p.size[1], p.size[2], p.size[3])
	part.CFrame = p.cf
	part.Anchored = true
	part.Color = p.color or kit.colors.white
	part.Material = Enum.Material[p.material or "SmoothPlastic"]
	part.Transparency = p.transparency or 0
	part.CanCollide = p.collide ~= false
	part.CastShadow = p.shadow ~= false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if p.shape then part.Shape = Enum.PartType[p.shape] end
	part.Parent = p.parent
	return part
end
-- Text on one face of a part. o: text, face="Front", color, bold, size (0..1 height share), logo
function kit.text(part, o)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"; gui.Face = Enum.NormalId[o.face or "Front"]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud = o.pps or 50
	local l = Instance.new("TextLabel")
	l.Name = "Label"; l.Size = UDim2.fromScale(1, o.size or 1); l.Position = UDim2.fromScale(0, (1 - (o.size or 1)) / 2)
	l.BackgroundTransparency = 1; l.Text = o.text; l.TextScaled = true; l.TextWrapped = true
	l.TextColor3 = o.color or kit.colors.dark
	l.FontFace = kit.roblox.Font.fromEnum(Enum.Font[o.bold == false and "Gotham" or "GothamBold"])
	l.Parent = gui; gui.Parent = part
	if o.logo then part:SetAttribute("Logo", true) end
	return gui
end
-- Invisible anchor for the map contract. attrs = { Id = "FrontDesk" }
function kit.anchor(tag, attrs, cf, parent, size)
	local a = kit.part({ name = tag .. "_" .. tostring(attrs.Id or attrs.Action or attrs.Room or ""), size = size or { 0.3, 0.3, 0.3 },
		cf = cf, transparency = 1, collide = false, shadow = false, parent = parent })
	a.CanQuery = false
	a:AddTag(tag)
	for k, v in attrs do a:SetAttribute(k, v) end
	return a
end
function kit.light(part, o)
	local l = Instance.new(o.class or "PointLight")
	l.Range = o.range or 16; l.Brightness = o.brightness or 1; l.Color = o.color or Color3.fromHex("#FFF4E0"); l.Parent = part
	return l
end
-- Ball mesh stretched to the size of the part: leaves, pillows, stones. Same options as kit.part
function kit.ellipsoid(p)
	local part = kit.part(p)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere; mesh.Parent = part
	return part
end
-- Light that leaves one face of a part. o: range in METERS, brightness, angle, face, color, shadows, class ("SurfaceLight" | "SpotLight")
function kit.beam(part, o)
	local l = Instance.new(o.class or "SurfaceLight")
	l.Face = Enum.NormalId[o.face or "Bottom"]; l.Angle = o.angle or 150
	l.Range = (o.range or 8) * kit.S; l.Brightness = o.brightness or 1
	l.Color = o.color or Color3.fromHex("#FFF1DC"); l.Shadows = o.shadows == true; l.Parent = part
	return l
end
-- Writes one model file, e.g. kit.save(root, "assets/maps/EF1.rbxm")
function kit.save(root, path) fs.writeFile(path, roblox.serializeModel({ root }, path:sub(-6) == ".rbxmx")) end
return kit
