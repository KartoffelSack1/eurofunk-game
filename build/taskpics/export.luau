local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Sim = require("../../home/user/eurofunk-game/tests/sim/runtime")
local Html = require("../../home/user/eurofunk-game/build/ui/html")
local read = Sim.read
local E = {}
local function rgb(c) return { c.R, c.G, c.B } end
local function ud(u) return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset } end
local function kid(o, class) for _, k in o._kids do if k._class.name == class then return k end end return nil end
local function gui(o)
	local kids = {}
	for _, c in o._kids do
		if c._class.chain.GuiObject and read(c, "Visible") then
			local isText = c._class.name ~= "Frame"
			local corner, stroke, grad = kid(c, "UICorner"), kid(c, "UIStroke"), kid(c, "UIGradient")
			local a = read(c, "AnchorPoint")
			local g = nil
			if grad then
				local ks = read(grad, "Color").Keypoints
				local ts = read(grad, "Transparency").Keypoints
				local stops = {}
				for i = 0, 4 do
					local t = i / 4
					local function at(list) for j = 1, #list - 1 do if t <= list[j + 1].Time then local f = (t - list[j].Time) / (list[j + 1].Time - list[j].Time); return list[j].Value, list[j + 1].Value, f end end return list[#list].Value, list[#list].Value, 0 end
					local c1, c2, f = at(ks)
					local a1, a2, f2 = at(ts)
					table.insert(stops, { t = t, c = rgb(c1:Lerp(c2, f)), a = a1 + (a2 - a1) * f2 })
				end
				g = { turn = read(grad, "Rotation"), stops = stops }
			end
			local w = if isText then read(c, "FontFace").Weight.Name else "Regular"
			local scale = kid(c, "UIScale")
			local k = if scale then read(scale, "Scale") else 1
			local size = ud(read(c, "Size"))
			for i = 1, 4 do size[i] *= k end
			table.insert(kids, {
				pos = ud(read(c, "Position")), size = size, anchor = { a.X, a.Y }, z = read(c, "ZIndex"),
				bg = rgb(read(c, "BackgroundColor3")), bgT = math.clamp(read(c, "BackgroundTransparency"),0,1),
				corner = if corner then { read(corner, "CornerRadius").Scale, read(corner, "CornerRadius").Offset } else nil,
				stroke = if stroke then { c = rgb(read(stroke, "Color")), w = read(stroke, "Thickness"), t = read(stroke, "Transparency") } else nil,
				grad = g, rot = read(c, "Rotation"), clip = read(c, "ClipsDescendants"),
				text = if isText then read(c, "Text") else nil, textColor = if isText then rgb(read(c, "TextColor3")) else nil,
				textT = if isText then math.clamp(read(c, "TextTransparency"),0,1) else 0, textSize = if isText then read(c, "TextSize")*k else 0,
				scaled = isText and read(c, "TextScaled"), wrapped = isText and read(c, "TextWrapped"),
				weight = if w == "Bold" then 700 elseif w == "Heavy" then 900 elseif w == "SemiBold" then 600 else 400,
				xa = if isText then read(c, "TextXAlignment").Name else "", ya = if isText then read(c, "TextYAlignment").Name else "",
				kids = gui(c),
			})
		end
	end
	return kids
end
function E.save(client, file)
	fs.writeDir("/tmp/rr/out")
	local cam = read(client.camera, "CFrame")
	local parts, lights, tooFar = {}, {}, 0
	local function light(l, cf)
		if not read(l, "Enabled") or read(l, "Brightness") <= 0 then return end
		if (cf.Position - cam.Position).Magnitude > 60 then return end
		table.insert(lights, { class = l._class.name, pos = { cf.Position.X, cf.Position.Y, cf.Position.Z }, cf = { cf:GetComponents() },
			face = if l._class.name == "PointLight" then "Front" else read(l, "Face").Name, range = read(l, "Range"), brightness = read(l, "Brightness"),
			angle = if l._class.name == "PointLight" then 90 else read(l, "Angle"), color = rgb(read(l, "Color")) })
	end
	local function visit(o)
		if o._class.chain.BasePart then
			local cf, size = read(o, "CFrame"), read(o, "Size")
			if (cf.Position - cam.Position).Magnitude - size.Magnitude / 2 < 75 then
				local kind = o._class.name
				if kind == "WedgePart" then kind = "Wedge" elseif kind == "CornerWedgePart" then kind = "CornerWedge" elseif kind == "Part" then kind = read(o, "Shape").Name else kind = "Block" end
				local guis = {}
				for _, g in o._kids do
					if (g._class.name == "SurfaceGui" or g._class.name == "BillboardGui") and read(g, "Enabled") then
						local surface = g._class.name == "SurfaceGui"
						local cs = if surface then read(g, "CanvasSize") else nil
						local off = if surface then nil else read(g, "StudsOffset")
						table.insert(guis, { class = g._class.name, face = if surface then read(g, "Face").Name else "Front", canvas = if surface then { cs.X, cs.Y } else { 800, 600 },
							pps = if surface then read(g, "PixelsPerStud") else 50, sizing = if surface then read(g, "SizingMode").Name else "", size = if surface then nil else ud(read(g, "Size")),
							offset = if off then { off.X, off.Y, off.Z } else { 0, 0, 0 }, kids = gui(g) })
					elseif g._class.chain.Light then light(g, cf) 
					elseif g._class.name == "Attachment" then for _, l in g._kids do if l._class.chain.Light then light(l, cf * read(g, "CFrame")) end end end
				end
				local mesh = kid(o, "SpecialMesh")
				local ms
				if mesh then local mt = read(mesh, "MeshType").Name if mt == "Sphere" then kind = "Ellipsoid" elseif mt == "Cylinder" then kind = "Cylinder" end local s = read(mesh, "Scale") ms = { s.X, s.Y, s.Z } end
				table.insert(parts, { name = o._name, kind = kind, size = { size.X, size.Y, size.Z }, meshScale = ms, cf = { cf:GetComponents() }, color = rgb(read(o, "Color")),
					material = read(o, "Material").Name, transparency = math.max(read(o, "Transparency"), if o._props.LocalTransparencyModifier then o._props.LocalTransparencyModifier else 0), reflectance = read(o, "Reflectance"), castShadow = read(o, "CastShadow"), guis = guis })
			end
		end
		for _, k in o._kids do visit(k) end
	end
	visit(client.workspace)
	local at, look = cam.Position, cam.Position + cam.LookVector * 10
	fs.writeFile(file .. ".json", serde.encode("json", { parts = parts, lights = lights, lighting = { clock = 11.2, lat = 47, brightness = 3, ambient = { 0.27, 0.26, 0.26 }, outdoor = { 0.42, 0.44, 0.48 } } }))
	fs.writeFile(file .. ".html", Html.page(client, "file://" .. file .. "-3d.png", "/root/.cache/eurofunk-ui/package/files"))
	fs.writeFile(file .. ".txt", `{at.X},{at.Y},{at.Z} {look.X},{look.Y},{look.Z} {read(client.camera, "FieldOfView")} {client.viewport.X} {client.viewport.Y}`)
	print("shot", file, #parts, #lights)
end
return E
