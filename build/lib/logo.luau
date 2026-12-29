-- The eurofunk logo, flat and facing +Z. All sizes in meters, cf (kit.cf) is the centre.
-- logo.mark(cf, height, parent, opts?) -> Model: the red mark, built from parts.
-- logo.full(cf, height, parent, opts?) -> Model: mark + word + claim; height is the whole logo, width is height * logo.FULL_RATIO.
-- opts: dark (light text for dark backgrounds), segments (parts per corner), depth (thickness, default 0.02)
local kit = require("./kit")
local roblox = kit.roblox
local CFrame, Vector3, Color3, UDim2, Vector2, Enum, Instance, Font =
	roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.UDim2, roblox.Vector2, roblox.Enum, roblox.Instance, roblox.Font

local logo = {}

-- Mark shape, in shares of its height. (0,0) = bottom left, (1,1) = top right
local STROKE, RADIUS = 0.19, 0.39
local TOP_TIP = 0.88 -- x where the top bar ends at its upper edge
local RIGHT_TIP = 0.79 -- y where the right bar ends at its outer edge

-- Whole logo, in mark heights, measured from the photo. x from the left edge, y down from the top of the mark
local FULL_W, FULL_H = 7.30, 2.15
local WORD = { left = 1.09, width = 5.52, mid = 0.842 } -- mid = middle of the text line, tuned for Titillium Web
local CLAIM = { left = 1.81, width = 5.55, mid = 1.876 }
logo.FULL_RATIO = FULL_W / FULL_H

function logo.mark(cf, height, parent, opts)
	opts = opts or {}
	local model = kit.group("LogoMark", parent)
	model:SetAttribute("Logo", true)
	local depth = opts.depth or 0.02
	local n = opts.segments or (if height < 0.3 then 7 else 14)

	-- x, y = centre in shares; w, h = size in shares
	local function place(class, x, y, w, h, turn)
		local size = if class == "Part" then { w * height, h * height, depth } else { depth, w * height, h * height }
		return kit.part({
			name = "Red", class = class, size = size, parent = model, color = kit.colors.red, collide = false, shadow = false,
			cf = cf * CFrame.new((x - 0.5) * height * kit.S, (y - 0.5) * height * kit.S, 0) * turn,
		})
	end
	local function bar(x0, y0, x1, y1)
		return place("Part", (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0, CFrame.new())
	end

	bar(0, RADIUS, STROKE, 1 - RADIUS)
	bar(RADIUS, 0, 1 - RADIUS, STROKE)
	bar(RADIUS, 1 - STROKE, TOP_TIP - STROKE, 1)
	bar(1 - STROKE, RADIUS, 1, RIGHT_TIP - STROKE)

	-- Corners: the outer edges of neighbouring blocks meet exactly, the inner sides overlap, so there is no gap
	local step = math.pi / 2 / n
	local outer, inner = RADIUS * math.cos(step / 2), RADIUS - STROKE
	for _, c in { { RADIUS, 1 - RADIUS, 90 }, { RADIUS, RADIUS, 180 }, { 1 - RADIUS, RADIUS, 270 } } do
		for i = 1, n do
			local a = math.rad(c[3]) + (i - 0.5) * step
			local r = (outer + inner) / 2
			place("Part", c[1] + math.cos(a) * r, c[2] + math.sin(a) * r, outer - inner, 2 * RADIUS * math.sin(step / 2), CFrame.Angles(0, 0, a))
		end
	end

	-- Slanted ends (45 degrees), pointing to the upper right corner
	local X, Y, Z = Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1)
	local half = STROKE / 2
	place("WedgePart", TOP_TIP - half, 1 - half, STROKE, STROKE, CFrame.fromMatrix(Vector3.new(), Z, X, Y))
	place("WedgePart", 1 - half, RIGHT_TIP - half, STROKE, STROKE, CFrame.fromMatrix(Vector3.new(), -Z, Y, X))
	return model
end

function logo.full(cf, height, parent, opts)
	opts = opts or {}
	local model = kit.group("LogoFull", parent)
	model:SetAttribute("Logo", true)
	local unit = height / FULL_H -- height of the mark
	local depth = opts.depth or 0.02
	-- Shift from the centre: x to the right and y down, both in mark heights from the top left corner
	local function at(x, y)
		return cf * CFrame.new((x - FULL_W / 2) * unit * kit.S, (FULL_H / 2 - y) * unit * kit.S, 0)
	end
	logo.mark(at(0.5, 0.5), unit, model, opts)

	local plate = kit.part({
		name = "Word", size = { FULL_W * unit, FULL_H * unit, depth }, cf = cf, parent = model,
		transparency = 1, collide = false, shadow = false,
	})
	plate.CanQuery = false
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(FULL_W * 43, FULL_H * 43) -- keeps the word just under Roblox's limit of 100 px text
	gui.LightInfluence = 1
	-- The label is as wide as the word in the photo and too low for two lines, so TextScaled fits the width
	local function text(name, o, words, weight, lines)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(o.width / FULL_W, lines / FULL_H)
		l.Position = UDim2.fromScale(o.left / FULL_W, (o.mid - lines / 2) / FULL_H)
		l.Text = words
		l.TextScaled = true
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Center
		l.TextYAlignment = Enum.TextYAlignment.Center
		l.TextColor3 = if opts.dark then kit.colors.white else kit.colors.dark
		l.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight[weight])
		l.Parent = gui
	end
	text("Name", WORD, "eurofunk", "SemiBold", 2.4)
	text("Claim", CLAIM, "creating safety by technology", "Regular", 0.9)
	gui.Parent = plate
	return model
end

return logo
