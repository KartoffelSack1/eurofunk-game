--!strict
--[[
A low-poly globe made of about 640 parts: sea, land tiles, pins, glowing lines, a small moon. How to: docs/GLOBE.md.
Data: shared/GlobeMap. All parts that turn sit in one model and are moved with one PivotTo.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GlobeMap = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GlobeMap"))

export type Options = { detail: number?, land: Color3?, sea: Color3?, sea_part: boolean? }
export type Arc = {
	show: (share: number) -> (), -- 0..1 of the way from A to B
	pulse: (color: Color3?, back: boolean?, seconds: number?) -> number, -- a spark along the line; returns its seconds
	color: (color: Color3, transparency: number?) -> (),
	width: (width: number) -> (),
	place: (latA: number, lonA: number, latB: number, lonB: number, reach: number?) -> (), -- other ends, same parts
	at: (share: number) -> Vector3, -- world
	parts: { BasePart },
	destroy: () -> (),
}
export type LandPart = { part: BasePart, lat: number, lon: number, color: Color3 }
export type Globe = {
	model: Model, -- everything that turns
	folder: Folder,
	radius: number,
	center: Vector3,
	land: { LandPart },
	sea: BasePart?,
	facing: () -> (number, number), -- lat, lon that look to the front now
	turning: () -> boolean,
	turn: (lat: number, lon: number, seconds: number?) -> (),
	spin: (cf: CFrame) -> (), -- rotation relative to `at`
	look: (lat: number, lon: number) -> CFrame, -- the rotation for spin that shows this place
	at: (lat: number, lon: number, height: number?) -> Vector3,
	place: (point: Vector3) -> (number, number), -- world point -> lat, lon
	visible: (lat: number, lon: number) -> boolean, -- from the camera
	pin: (lat: number, lon: number, color: Color3, size: number?) -> Model,
	arc: (
		latA: number,
		lonA: number,
		latB: number,
		lonB: number,
		color: Color3,
		width: number?
	) -> Arc,
	moon: () -> Model,
	moonArc: (lat: number, lon: number, color: Color3, width: number?) -> Arc,
	lights: (count: number?) -> { LandPart }, -- small night lights on the land, invisible until you show them
	destroy: () -> (),
}

local COLORS: { [string]: { Color3 } } = {
	green = { Color3.fromHex("#7FB069"), Color3.fromHex("#89B873"), Color3.fromHex("#75A661") },
	forest = { Color3.fromHex("#5E9A62"), Color3.fromHex("#68A46A"), Color3.fromHex("#55905B") },
	sand = { Color3.fromHex("#E3C284"), Color3.fromHex("#DAB777"), Color3.fromHex("#E9CB92") },
	tundra = { Color3.fromHex("#A9BDA2"), Color3.fromHex("#B5C7AD"), Color3.fromHex("#9FB49A") },
	ice = { Color3.fromHex("#EDF3F7"), Color3.fromHex("#E2EBF2"), Color3.fromHex("#F6F9FB") },
}
local SEA = Color3.fromHex("#2C6E9E")
local MOON = Color3.fromHex("#D9DADF")
local MOON_DARK = Color3.fromHex("#B4B7C0")
local LAND = 1.009 -- height of the land, radius = 1
local SPARKS = 6 -- per line

local GlobeKit = {}

local function dir(lat: number, lon: number): Vector3
	local x, y, z = GlobeMap.direction(lat, lon)
	return Vector3.new(x, y, z)
end
local function look(lat: number, lon: number): CFrame
	return CFrame.Angles(-math.rad(lat), 0, 0) * CFrame.Angles(0, -math.rad(lon), 0)
end
GlobeKit.look = look

local function newPart(name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.CastShadow = false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return part
end
local function newDisc(name: string, wide: number, high: number, color: Color3): Part
	local part = newPart(name, Vector3.new(high, wide, wide), color)
	part.Shape = Enum.PartType.Cylinder
	return part
end
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder with its axis up

-- `at`: the middle of the globe; its LookVector (front, -Z) is the side that turn() shows.
function GlobeKit.build(parent: Instance, at: CFrame, radius: number, options: Options?): Globe
	local opts: Options = options or {}
	local folder = Instance.new("Folder")
	folder.Name = "Globe"
	local model = Instance.new("Model")
	model.Name = "Turning"
	model.Parent = folder

	local frame = at -- with the rotation of the globe
	local lat, lon = 0, 0
	local alive = true
	local steps: { [any]: (number) -> () } = {} -- things that move right now
	local links: { [any]: () -> () } = {} -- lines to the moon have to follow the globe
	local job: { from: Vector2, to: Vector2, time: number, long: number }? = nil

	-- a part on the ground: Y = up, X = east
	local function ground(la: number, lo: number, height: number): CFrame
		local up = dir(la, lo)
		local b = math.rad(lo)
		local east = Vector3.new(-math.cos(b), 0, math.sin(b))
		return frame * CFrame.fromMatrix(up * height, east, up, east:Cross(up))
	end

	local hub: Part
	local sea: BasePart? = nil
	if opts.sea_part ~= false then
		hub = newPart("Sea", Vector3.new(2, 2, 2) * radius, opts.sea or SEA)
		hub.Shape = Enum.PartType.Ball
		sea = hub
	else
		hub = newPart("Hub", Vector3.new(0.1, 0.1, 0.1), SEA)
		hub.Transparency = 1
	end
	hub.CFrame = at
	hub.Parent = model
	model.PrimaryPart = hub

	-- Land ------------------------------------------------------------------------------------
	local land: { LandPart } = {}
	local function landColor(kind: string, index: number): Color3
		local color = COLORS[kind][index % 3 + 1]
		if opts.land then
			-- one colour for everything, only the shades stay
			local shade = (index % 3 - 1) * 0.05
			color = opts.land:Lerp(if shade > 0 then Color3.new(1, 1, 1) else Color3.new(), math.abs(shade))
			if kind == "ice" then
				color = color:Lerp(Color3.new(1, 1, 1), 0.55)
			end
		end
		return color
	end
	for i, tile in GlobeMap.tiles(opts.detail) do
		local index = i * 7 + (i // 3)
		-- neighbours are never exactly the same height: no flicker where they overlap
		local top = (LAND + (index % 5) * 0.0007) * radius
		local thick = 0.035 * radius
		local along = math.rad(tile.wide) * math.cos(math.rad(tile.lat))
		local size = Vector3.new(
			2 * top * math.tan(along / 2) * 1.012,
			thick,
			2 * top * math.tan(math.rad(tile.high) / 2) * 1.012
		)
		local part = newPart("Land", size, landColor(tile.kind, index))
		part.CFrame = ground(tile.lat, tile.lon, top - thick / 2)
		part.Parent = model
		table.insert(land, { part = part, lat = tile.lat, lon = tile.lon, color = part.Color })
	end
	-- the south pole: three flat discs, each a bit smaller and further out
	for i, degrees in { -GlobeMap.CAP - 80 + 10.4, 7, 3.4 } do
		local a = math.rad(degrees)
		local disc = newDisc("Ice", 2 * math.sin(a) * LAND * radius, 0.05 * radius, landColor("ice", i))
		disc.CFrame = ground(-90, 0, (math.cos(a) * LAND + 0.001) * radius - 0.025 * radius) * UPRIGHT
		disc.Parent = model
		table.insert(land, { part = disc, lat = -90, lon = 0, color = disc.Color })
	end

	-- Turning ---------------------------------------------------------------------------------
	local function apply(turned: CFrame)
		frame = at * turned
		model:PivotTo(frame)
		for _, follow in links do
			follow()
		end
	end
	local globe = {
		model = model,
		folder = folder,
		radius = radius,
		center = at.Position,
		land = land,
		sea = sea,
		look = look,
	} :: any
	function globe.facing(): (number, number)
		return lat, lon
	end
	function globe.turning(): boolean
		return job ~= nil
	end
	function globe.spin(cf: CFrame)
		job = nil
		local turned = cf.Rotation
		local front = turned:VectorToObjectSpace(Vector3.new(0, 0, -1)) :: Vector3
		lat, lon = GlobeMap.place(front.X, front.Y, front.Z)
		apply(turned)
	end
	local function face(la: number, lo: number)
		lat, lon = la, GlobeMap.wrap(lo)
		apply(look(lat, lon))
	end
	function globe.turn(la: number, lo: number, seconds: number?)
		if not seconds or seconds <= 0 then
			job = nil
			face(la, lo)
			return
		end
		local way = GlobeMap.wrap(lo - lon)
		job = { from = Vector2.new(lat, lon), to = Vector2.new(la, lon + way), time = 0, long = seconds }
	end
	function globe.at(la: number, lo: number, height: number?): Vector3
		return frame * (dir(la, lo) * (LAND * radius + (height or 0)))
	end
	function globe.place(point: Vector3): (number, number)
		local p = frame:PointToObjectSpace(point) :: Vector3
		return GlobeMap.place(p.X, p.Y, p.Z)
	end
	function globe.visible(la: number, lo: number): boolean
		local point = globe.at(la, lo)
		local eye = workspace.CurrentCamera.CFrame.Position
		return (point - at.Position).Unit:Dot((eye - point).Unit) > 0.06
	end

	-- Pins and lines --------------------------------------------------------------------------
	function globe.pin(la: number, lo: number, color: Color3, size: number?): Model
		local k = size or radius * 0.05
		local pin = Instance.new("Model")
		pin.Name = "Pin"
		local plate = newDisc("Plate", k * 1.5, k * 0.24, Color3.fromHex("#F4F7FA"))
		plate.CFrame = ground(la, lo, LAND * radius + k * 0.12) * UPRIGHT
		plate.Parent = pin
		local head = newDisc("Head", k * 1.05, k * 0.3, color)
		head.Material = Enum.Material.Neon
		head.CFrame = ground(la, lo, LAND * radius + k * 0.22) * UPRIGHT
		head.Parent = pin
		pin.PrimaryPart = head
		pin.Parent = model
		return pin
	end

	-- `curve(share)` in world space; `long` = length of the line in studs, only for the speed of sparks
	local function newArc(
		home: Instance,
		count: number,
		color: Color3,
		width: number,
		curve: (number) -> Vector3,
		long: number
	): Arc
		local arc = {} :: any
		local parts: { BasePart } = {}
		local key = {}
		local shown, wide, clear = 1, width, 0
		local sparks: { { part: Part, time: number, long: number, back: boolean } } = {}
		local free: { Part } = {}
		for i = 1, count do
			local part = newPart("Line", Vector3.new(0.1, wide, wide), color)
			part.Shape = Enum.PartType.Cylinder
			part.Material = Enum.Material.Neon
			part.Parent = home
			parts[i] = part
		end
		local function draw()
			local from = curve(0)
			for i, part in parts do
				local a, b = (i - 1) / count, i / count
				if a >= shown - 1e-4 then
					part.Transparency = 1
					continue
				end
				local to = curve(math.min(b, shown))
				local far = (to - from).Magnitude
				part.Transparency = clear
				part.Size = Vector3.new(far + wide * 0.3, wide, wide)
				if far > 1e-5 then
					part.CFrame = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0)
				end
				from = to
			end
		end
		draw()
		arc.parts, arc.at, arc.redraw = parts, curve, draw
		function arc.show(share: number)
			share = math.clamp(share, 0, 1)
			if share ~= shown then
				shown = share
				draw()
			end
		end
		function arc.color(new: Color3, transparency: number?)
			clear = transparency or clear
			for i, part in parts do
				part.Color = new
				if (i - 1) / count < shown - 1e-4 then
					part.Transparency = clear
				end
			end
			color = new
		end
		function arc.width(new: number)
			if math.abs(new - wide) > 1e-4 then
				for _, part in parts do
					part.Size = Vector3.new(part.Size.X + (new - wide) * 0.3, new, new)
				end
				wide = new
			end
		end
		function arc.pulse(new: Color3?, back: boolean?, seconds: number?): number
			local time = seconds or math.clamp(long / radius * 0.9, 0.35, 1.6)
			local part: Part
			local old = table.remove(free)
			if old then
				part = old
			elseif #sparks >= SPARKS then
				return time
			else
				part = newPart("Spark", Vector3.new(1, 1, 1), color)
				part.Shape = Enum.PartType.Ball
				part.Material = Enum.Material.Neon
			end
			part.Color = new or color:Lerp(Color3.new(1, 1, 1), 0.75)
			part.Size = Vector3.new(1, 1, 1) * wide * 2.6
			part.CFrame = CFrame.new(curve(if back then 1 else 0))
			part.Parent = home
			table.insert(sparks, { part = part, time = 0, long = time, back = back == true })
			steps[key] = function(delta: number)
				for i = #sparks, 1, -1 do
					local spark = sparks[i]
					spark.time += delta
					local share = spark.time / spark.long
					if share >= 1 then
						spark.part.Parent = nil
						table.insert(free, spark.part)
						table.remove(sparks, i)
					else
						spark.part.CFrame = CFrame.new(curve(if spark.back then 1 - share else share))
					end
				end
				if #sparks == 0 then
					steps[key] = nil
				end
			end
			return time
		end
		function arc.destroy()
			steps[key], links[key] = nil, nil
			for _, part in parts do
				part:Destroy()
			end
			for _, spark in sparks do
				spark.part:Destroy()
			end
			for _, part in free do
				part:Destroy()
			end
			table.clear(parts)
			table.clear(sparks)
		end
		arc.key = key
		return arc
	end

	function globe.arc(
		latA: number,
		lonA: number,
		latB: number,
		lonB: number,
		color: Color3,
		width: number?
	): Arc
		local angle, high, lift = 0, 0, 0
		local function aim(reach: number?)
			angle = math.rad(GlobeMap.angle(latA, lonA, latB, lonB))
			lift = (reach or 0) * radius
			high = radius * (0.004 + 0.13 * math.min(angle, 2.2) ^ 1.4)
		end
		aim()
		local wide = width or radius * 0.014
		local function curve(share: number): Vector3
			local x, y, z = GlobeMap.between(latA, lonA, latB, lonB, share)
			local bow = 4 * share * (1 - share)
			local up = LAND * radius + wide * 0.6 + high * bow + lift * bow ^ 0.5
			return frame * (Vector3.new(x, y, z) * up)
		end
		local count = math.clamp(math.ceil(math.deg(angle) / 3.5), 8, 26)
		local arc = newArc(model, count, color, wide, curve, angle * radius) :: any
		function arc.place(a: number, b: number, c: number, d: number, reach: number?)
			latA, lonA, latB, lonB = a, b, c, d
			aim(reach)
			arc.redraw()
		end
		return arc
	end

	-- The moon stands still next to the globe -------------------------------------------------
	local moon: Model? = nil
	local moonAt = at * Vector3.new(-1.32 * radius, 0.86 * radius, -0.1 * radius)
	local moonRadius = 0.24 * radius
	function globe.moon(): Model
		if moon then
			return moon
		end
		local made = Instance.new("Model")
		made.Name = "Moon"
		local ball = newPart("Ball", Vector3.new(2, 2, 2) * moonRadius, MOON)
		ball.Shape = Enum.PartType.Ball
		ball.CFrame = CFrame.new(moonAt) * at.Rotation
		ball.Parent = made
		made.PrimaryPart = ball
		for _, c in
			{
				{ 20, 15, 0.5 },
				{ -12, -22, 0.34 },
				{ -34, 14, 0.42 },
				{ 42, -28, 0.3 },
				{ 4, 48, 0.36 },
				{ 8, -60, 0.4 },
				{ 62, 40, 0.26 },
				{ -8, 10, 0.16 },
			}
		do
			local up = dir(c[1], c[2])
			local rim = newDisc(
				"Rim",
				c[3] * moonRadius * 1.25,
				0.1 * moonRadius,
				MOON:Lerp(Color3.new(1, 1, 1), 0.4)
			)
			local hole = newDisc("Crater", c[3] * moonRadius, 0.1 * moonRadius, MOON_DARK)
			local sink = math.cos(math.asin(c[3] * 0.62))
			local base = CFrame.new(moonAt) * at.Rotation * CFrame.lookAt(Vector3.zero, up)
			rim.CFrame = base
				* CFrame.new(0, 0, -(sink - 0.03) * moonRadius)
				* CFrame.Angles(0, math.pi / 2, 0)
			hole.CFrame = base
				* CFrame.new(0, 0, -(sink - 0.015) * moonRadius)
				* CFrame.Angles(0, math.pi / 2, 0)
			rim.Parent, hole.Parent = made, made
		end
		made.Parent = folder
		moon = made
		return made
	end
	function globe.moonArc(la: number, lo: number, color: Color3, width: number?): Arc
		globe.moon()
		local wide = width or radius * 0.014
		local function curve(share: number): Vector3
			local up = frame:VectorToWorldSpace(dir(la, lo)) :: Vector3
			local a = at.Position + up * (LAND * radius)
			local b = a + up * radius * 0.6
			local c = moonAt + (a - moonAt).Unit * moonRadius
			local s = 1 - share
			return a * (s * s) + b * (2 * s * share) + c * (share * share)
		end
		local arc = newArc(folder, 20, color, wide, curve, radius * 1.4) :: any
		arc.place = function(a: number, b: number)
			la, lo = a, b
			arc.redraw()
		end
		links[arc.key] = arc.redraw
		return arc
	end

	local lights: { LandPart }? = nil
	function globe.lights(count: number?): { LandPart }
		if lights then
			return lights
		end
		local list: { LandPart } = {}
		for i, spot in GlobeMap.lights(count or 140) do
			local size = radius * (0.011 + (i % 4) * 0.003)
			local part = newDisc(
				"Light",
				size,
				radius * 0.012,
				Color3.fromHex(if i % 3 == 0 then "#FFE2A6" else "#FFC45C")
			)
			part.Material = Enum.Material.Neon
			part.Transparency = 1
			part.CFrame = ground(spot.lat, spot.lon, LAND * radius + radius * 0.003) * UPRIGHT
			part.Parent = model
			table.insert(list, { part = part, lat = spot.lat, lon = spot.lon, color = part.Color })
		end
		lights = list
		return list
	end

	local beat = RunService.Heartbeat:Connect(function(delta: number)
		if job then
			local j = job
			j.time += delta
			local s = math.clamp(j.time / j.long, 0, 1)
			s = s * s * (3 - 2 * s)
			local now = j.from:Lerp(j.to, s)
			face(now.X, now.Y)
			if s >= 1 then
				job = nil
			end
		end
		for _, step in steps do
			step(delta)
		end
	end)
	function globe.destroy()
		if alive then
			alive = false
			beat:Disconnect()
			table.clear(steps)
			table.clear(links)
			folder:Destroy()
		end
	end
	folder.Destroying:Connect(function()
		alive = false
		beat:Disconnect()
	end)
	folder.Parent = parent
	return globe :: Globe
end

return GlobeKit
