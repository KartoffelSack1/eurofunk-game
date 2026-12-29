--!strict
--[[
The test call. TestCall.open(session), session comes from Trip.luau.
Answer the phone, find the place on the map, choose a unit. Then the rescue of Schnitzel plays on the
video wall. Its last picture stays there until TestCall.clearWall().
SendUnit goes out when the cat is safe, so the result screen does not cover the film.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Text = require(Shared:WaitForChild("Text"))
local TripLogic = require(Shared:WaitForChild("TripLogic"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

type Session = TripLogic.Session

local TEXT = {
	title = "Test call",
	ringing = "The test phone is ringing. Quite politely.",
	answer = "Answer",
	leave = "Leave",
	found = "Found him! The Old Oak it is.",
	onTheWay = "The fire brigade is on the way. No hurry, he is only proud.",
	truck = "FEUERWEHR",
	cheer = "Hurra!",
}
local HEX = Color3.fromHex
local C = {
	sky = HEX("#A9DBF2"),
	cloud = HEX("#F5F8FB"),
	sun = HEX("#FFD98A"),
	land = HEX("#8CC56A"),
	landDark = HEX("#6DAA55"),
	path = HEX("#E9DDBD"),
	tree = HEX("#2F7D4F"),
	treeLight = HEX("#3F9561"),
	trunk = HEX("#6B4A2F"),
	water = HEX("#4AA8FF"),
	duck = HEX("#FFD23F"),
	beak = HEX("#F08A24"),
	wall = HEX("#F3E6CF"),
	roof = HEX("#B5523B"),
	stone = HEX("#D5DAE0"),
	stoneDark = HEX("#8A9099"),
	glass = HEX("#BFE3F0"),
	ink = HEX("#1A1D21"),
	white = HEX("#FFFFFF"),
	truck = HEX("#D7263D"),
	police = HEX("#1F5FBF"),
	skin = HEX("#F2C29B"),
	hair = HEX("#E3E6EA"),
	dress = HEX("#7A5BB5"),
	uniform = HEX("#2B3A55"),
	helmet = HEX("#FFD23F"),
	cat = HEX("#F0953F"),
	catDark = HEX("#C96F22"),
	catLight = HEX("#FFE3C2"),
	pink = HEX("#F27C8D"),
}
local PLACES: { string } = { "OldOak", "Bakery", "Pond", "TownHall" }
local UNITS: { string } = { "Fire", "Ambulance", "Police" }
local RING_SECONDS = 2.6
local LINE_SECONDS = 1.5
local ANSWER_SECONDS = 5 -- how long a click waits for the server
local COLUMN = 230

-- The wrong answers have a text in Text.call, the right one has none.
local wrongPlace = Text.call.wrongPlace :: { [string]: string }
local wrongUnit = Text.call.wrongUnit :: { [string]: string }

local TestCall = {}

-- Drawing ------------------------------------------------------------------------------------

local function box(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	z: number
): Frame
	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(w, h)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	frame.Parent = parent
	return frame
end
local function round(frame: Frame, scale: number): Frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(scale, 0)
	corner.Parent = frame
	return frame
end
local function group(parent: Instance, w: number, h: number, z: number): Frame
	local frame = box(parent, 0, 0, w, h, C.white, z)
	frame.BackgroundTransparency = 1
	return frame
end

-- Each place is a 64 x 56 picture.
local drawPlace: { [string]: (Frame) -> () } = {
	OldOak = function(at)
		box(at, 27, 30, 10, 26, C.trunk, 1)
		round(box(at, 6, 12, 30, 28, C.tree, 2), 0.5)
		round(box(at, 28, 12, 30, 28, C.tree, 2), 0.5)
		round(box(at, 16, 0, 32, 30, C.treeLight, 3), 0.5)
	end,
	Bakery = function(at)
		box(at, 15, 5, 34, 34, C.roof, 1).Rotation = 45
		box(at, 8, 22, 48, 34, C.wall, 2)
		for i = 0, 5 do
			box(at, 8 + i * 8, 24, 8, 9, if i % 2 == 0 then C.truck else C.white, 3)
		end
		box(at, 14, 37, 20, 12, C.glass, 3)
		round(box(at, 18, 42, 12, 7, C.cat, 4), 0.5) -- a loaf of bread
		box(at, 40, 37, 10, 19, C.trunk, 3)
	end,
	Pond = function(at)
		round(box(at, 0, 14, 64, 40, C.water, 1), 0.5)
		for _, spot in { { 14, 28 }, { 36, 20 } } do
			round(box(at, spot[1], spot[2] + 6, 18, 11, C.duck, 2), 0.5)
			round(box(at, spot[1] + 10, spot[2], 10, 10, C.duck, 3), 0.5)
			box(at, spot[1] + 19, spot[2] + 4, 5, 3, C.beak, 3)
			box(at, spot[1] + 15, spot[2] + 3, 2, 2, C.ink, 4)
		end
	end,
	TownHall = function(at)
		box(at, 25, 0, 14, 24, C.stone, 1)
		round(box(at, 27, 4, 10, 10, C.white, 2), 0.5)
		box(at, 31, 5, 2, 5, C.ink, 3)
		box(at, 4, 20, 56, 6, C.stoneDark, 2)
		box(at, 8, 26, 48, 26, C.stone, 1)
		for i = 0, 3 do
			box(at, 11 + i * 12, 26, 6, 26, C.white, 2)
		end
		box(at, 2, 51, 60, 5, C.stoneDark, 2)
	end,
}

-- A small car or truck, 60 x 36
local function drawUnit(at: Frame, id: string)
	local body = if id == "Fire" then C.truck elseif id == "Police" then C.police else C.white
	round(box(at, 0, 8, 42, 20, body, 1), 0.15)
	round(box(at, 38, 12, 20, 16, body, 1), 0.25)
	round(box(at, 46, 14, 9, 7, C.glass, 2), 0.2)
	if id == "Fire" then
		box(at, 2, 3, 38, 2, C.stone, 2)
		box(at, 2, 7, 38, 2, C.stone, 2)
		for i = 0, 5 do
			box(at, 4 + i * 6, 3, 2, 6, C.stone, 2)
		end
	elseif id == "Ambulance" then
		box(at, 17, 11, 5, 14, C.truck, 2)
		box(at, 12, 15, 15, 5, C.truck, 2)
	else
		box(at, 0, 17, 42, 5, C.white, 2)
	end
	for _, x in { 7, 40 } do
		round(box(at, x, 23, 12, 12, C.ink, 3), 0.5)
		round(box(at, x + 4, 27, 4, 4, C.stoneDark, 4), 0.5)
	end
end

-- Schnitzel, 70 x 74, looks at us
local function drawCat(parent: Instance, z: number): (Frame, Frame)
	local cat = group(parent, 70, 74, z)
	local tail = round(box(cat, 50, 26, 11, 42, C.catDark, 1), 0.5)
	tail.Rotation = 24
	round(box(cat, 13, 34, 44, 40, C.cat, 2), 0.45)
	round(box(cat, 23, 44, 24, 28, C.catLight, 3), 0.5)
	for _, x in { 17, 38 } do
		round(box(cat, x, 64, 15, 10, C.catLight, 4), 0.5)
	end
	for _, x in { 11, 41 } do
		local ear = round(box(cat, x, 2, 18, 18, C.cat, 5), 0.12)
		ear.Rotation = 45
		round(box(ear, 4, 4, 10, 10, C.pink, 1), 0.12)
	end
	round(box(cat, 6, 7, 58, 40, C.cat, 6), 0.46)
	for i, x in { 25, 33, 41 } do
		round(box(cat, x, 8, 4, if i == 2 then 12 else 9, C.catDark, 7), 0.5)
	end
	round(box(cat, 23, 29, 24, 15, C.catLight, 7), 0.5)
	for _, x in { 16, 43 } do
		round(box(cat, x, 19, 11, 13, C.ink, 8), 0.5)
		round(box(cat, x + 5, 21, 4, 4, C.white, 9), 0.5)
	end
	round(box(cat, 32, 30, 6, 4, C.pink, 8), 0.5)
	round(box(cat, 29, 36, 12, 2, C.catDark, 8), 0.5)
	for _, side in { -1, 1 } do
		for i = 0, 1 do
			local whisker = box(cat, 35 + side * 26 - 9, 32 + i * 6, 18, 1, C.ink, 8)
			whisker.Rotation = side * (i * 2 - 1) * 9
		end
	end
	return cat, tail
end

-- 44 x 92, the feet are at the bottom
local function drawPerson(parent: Instance, z: number, trudi: boolean): Frame
	local person = group(parent, 44, 92, z)
	local cloth = if trudi then C.dress else C.uniform
	for _, x in { 11, 24 } do
		box(person, x, 72, 9, 20, if trudi then C.skin else C.ink, 1)
	end
	round(box(person, 5, 34, 34, 44, cloth, 2), 0.25)
	if trudi then
		round(box(person, 13, -4, 18, 18, C.hair, 2), 0.5) -- the bun
		round(box(person, 6, 3, 32, 28, C.hair, 2), 0.5)
	else
		box(person, 5, 56, 34, 5, C.helmet, 3)
	end
	round(box(person, 9, 8, 26, 28, C.skin, 3), 0.5)
	for _, x in { 15, 26 } do
		round(box(person, x, 19, 4, 5, C.ink, 4), 0.5)
	end
	round(box(person, 17, 28, 11, 2, C.roof, 4), 0.5)
	if not trudi then
		round(box(person, 7, 2, 30, 14, C.helmet, 5), 0.4)
		box(person, 4, 13, 36, 4, C.helmet, 5)
	end
	return person
end

-- The film -----------------------------------------------------------------------------------

type Film = { update: (seconds: number) -> () }

local FILM_W, FILM_H = 1400, 400
local GROUND = 336
local LADDER = 210 -- one half of the ladder; the upper half slides out
local LADDER_FULL = 380
local LADDER_ANGLE = math.rad(17)
-- pictures for reduced motion instead of movement
local STILLS = { 0, 2.25, 3.6, 4.7, 6 }

local function drawFilm(stage: Frame): Film
	-- sky and ground are wider than the stage, the wall cuts them off
	box(stage, -FILM_W, -FILM_H, FILM_W * 3, FILM_H * 3, C.sky, 1)
	round(box(stage, 1240, 34, 78, 78, C.sun, 2), 0.5)
	for _, spot in { { 120, 60 }, { 560, 36 }, { 1080, 84 } } do
		round(box(stage, spot[1], spot[2], 130, 34, C.cloud, 2), 0.5)
		round(box(stage, spot[1] + 34, spot[2] - 20, 58, 48, C.cloud, 2), 0.5)
	end
	box(stage, -FILM_W, GROUND - 34, FILM_W * 3, FILM_H, C.landDark, 3)
	box(stage, -FILM_W, GROUND - 8, FILM_W * 3, FILM_H, C.land, 4)
	for _, x in { 60, 190, 1160, 1290 } do
		box(stage, x + 12, GROUND - 98, 56, 56, C.roof, 3).Rotation = 45
		box(stage, x + 6, GROUND - 72, 68, 60, C.wall, 3)
		box(stage, x + 18, GROUND - 56, 16, 16, C.glass, 3)
		box(stage, x + 46, GROUND - 56, 16, 16, C.glass, 3)
	end

	-- the Old Oak; Schnitzel sits on the left branch
	box(stage, 948, 130, 50, GROUND - 126, C.trunk, 5)
	round(box(stage, 838, 158, 130, 16, C.trunk, 5), 0.5)
	for _, leaf in { { 900, 24, 150 }, { 970, 50, 130 }, { 868, 6, 90 }, { 940, -40, 130 } } do
		round(box(stage, leaf[1], leaf[2], leaf[3], leaf[3], C.tree, 6), 0.5)
	end
	for _, leaf in { { 930, 30, 60 }, { 1010, 70, 50 }, { 980, 0, 60 } } do
		round(box(stage, leaf[1], leaf[2], leaf[3], leaf[3], C.treeLight, 6), 0.5)
	end

	local function ladderPart(z: number): Frame
		local part = group(stage, LADDER, 18, z)
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		box(part, 0, 0, LADDER, 4, C.stone, 1)
		box(part, 0, 14, LADDER, 4, C.stone, 1)
		for i = 0, 10 do
			box(part, 4 + i * 20, 0, 4, 18, C.stone, 1)
		end
		return part
	end
	local lower, upper = ladderPart(9), ladderPart(8)

	local truck = group(stage, 310, 130, 7)
	round(box(truck, 0, 22, 224, 84, C.truck, 1), 0.08)
	round(box(truck, 214, 14, 94, 92, C.truck, 1), 0.16)
	round(box(truck, 252, 26, 48, 34, C.glass, 2), 0.15)
	box(truck, 0, 80, 306, 10, C.white, 2)
	round(box(truck, 298, 66, 10, 14, C.sun, 3), 0.3)
	round(box(truck, 14, 10, 40, 16, C.stoneDark, 2), 0.3) -- foot of the ladder
	UIKit.label({
		Position = UDim2.fromOffset(10, 34),
		Size = UDim2.fromOffset(204, 40),
		Text = TEXT.truck,
		TextSize = 34,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
		bold = true,
		Parent = truck,
	})
	local wheels: { Frame } = {}
	for i, x in { 36, 222 } do
		local wheel = round(box(truck, x, 80, 50, 50, C.ink, 4), 0.5)
		round(box(wheel, 13, 13, 24, 24, C.stone, 1), 0.5)
		box(wheel, 23, 13, 4, 24, C.ink, 2)
		wheels[i] = wheel
	end

	local trudi = drawPerson(stage, 10, true)
	local friend = drawPerson(stage, 7, false)
	local helper = drawPerson(stage, 10, false)
	for _, person in { trudi, friend, helper } do
		person.AnchorPoint = Vector2.new(0.5, 1)
	end
	local cat, tail = drawCat(stage, 11)
	cat.AnchorPoint = Vector2.new(0.5, 1)

	local party = group(stage, FILM_W, FILM_H, 12)
	party.Visible = false
	UIKit.label({
		Position = UDim2.fromOffset(520, 30),
		Size = UDim2.fromOffset(300, 90),
		Text = TEXT.cheer,
		TextColor3 = C.truck,
		TextSize = 80,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
		bold = true,
		Parent = party,
	})
	local confetti: { Frame } = {}
	local paints = { C.truck, C.sun, C.police, C.pink, C.white, C.dress }
	for i = 1, 42 do
		confetti[i] = box(party, (i * 337) % FILM_W, 0, 10, 14, paints[i % #paints + 1], 1)
	end

	return {
		update = function(seconds)
			local t = seconds
			if UIKit.reducedMotion() then
				for _, still in STILLS do
					if still <= seconds then
						t = still
					end
				end
			end
			local now = TripLogic.rescue(t)
			local x = -340 + now.truck * 790
			truck.Position = UDim2.fromOffset(x, GROUND - 122)
			for _, wheel in wheels do
				wheel.Rotation = now.truck * 1810
			end

			local angle = LADDER_ANGLE * math.min(now.ladder * 2, 1)
			local out = (LADDER_FULL - LADDER) * math.max(now.ladder * 2 - 1, 0)
			local foot = Vector2.new(x + 34, GROUND - 116)
			local along = Vector2.new(math.cos(angle), -math.sin(angle))
			local low, high = foot + along * (LADDER / 2), foot + along * (LADDER / 2 + out)
			lower.Position = UDim2.fromOffset(low.X, low.Y)
			upper.Position = UDim2.fromOffset(high.X, high.Y)
			lower.Rotation, upper.Rotation = -math.deg(angle), -math.deg(angle)

			local jump = if now.cheer then math.abs(math.sin(t * 7)) * 16 else 0
			local step = foot + along * ((LADDER_FULL - 34) * now.climb)
			helper.Visible = now.ladder > 0 -- he sat in the truck before
			helper.Position = UDim2.fromOffset(step.X, step.Y - jump / 2)
			trudi.Position = UDim2.fromOffset(344, GROUND + 14 - jump)
			friend.Position = UDim2.fromOffset(800, GROUND + 8 - jump)

			-- down the ladder with the helper, then to Trudi
			local seat = Vector2.new(866, 162)
			local carried = step + Vector2.new(38, -14)
			local arms = Vector2.new(388, GROUND - 2 - jump)
			local at = seat:Lerp(carried, math.clamp(now.cat / 0.2, 0, 1))
			at = at:Lerp(arms, math.clamp((now.cat - 0.7) / 0.3, 0, 1))
			cat.Position = UDim2.fromOffset(at.X, at.Y)
			tail.Rotation = 24 + math.sin(t * 3) * 10

			party.Visible = now.cheer
			if now.cheer then
				for i, piece in confetti do
					local fall = (t * (70 + i % 5 * 18) + i * 53) % (FILM_H + 30) - 20
					piece.Position = UDim2.fromOffset((i * 337) % FILM_W + math.sin(t * 2 + i) * 12, fall)
					piece.Rotation = (i * 47 + t * 120) % 360
				end
			end
		end,
	}
end

-- Video wall ---------------------------------------------------------------------------------

local wallGui: SurfaceGui? = nil
local hidden: { SurfaceGui } = {} -- the normal picture of the wall

function TestCall.clearWall()
	if wallGui then
		wallGui:Destroy()
		wallGui = nil
	end
	for _, gui in hidden do
		gui.Enabled = true
	end
	table.clear(hidden)
end

local function findWall(): BasePart?
	local map = workspace:FindFirstChild("Map")
	local place = map and map:FindFirstChild("Musterstadt")
	local wall = place and place:FindFirstChild("VideoWall", true)
	return if wall and wall:IsA("BasePart") then wall else nil
end

-- The side of the wall that the player looks at, and its size in studs
local function wallSide(wall: BasePart): (Enum.NormalId, number, number)
	local character = Players.LocalPlayer.Character
	local camera = workspace.CurrentCamera
	local eye = if character
		then character:GetPivot().Position
		elseif camera then camera.CFrame.Position
		else wall.Position + Vector3.zAxis
	local at, size = wall.CFrame:PointToObjectSpace(eye), wall.Size
	local name = TripLogic.screenFace(size.X, size.Y, size.Z, at.X, at.Y, at.Z)
	local face = (Enum.NormalId :: any)[name] :: Enum.NormalId
	if name == "Left" or name == "Right" then
		return face, size.Z, size.Y
	elseif name == "Top" or name == "Bottom" then
		return face, size.X, size.Z
	end
	return face, size.X, size.Y
end

local function showFilm(wall: BasePart, face: Enum.NormalId, width: number, height: number): Film
	TestCall.clearWall()
	for _, child in wall:GetChildren() do
		if child:IsA("SurfaceGui") and child.Enabled then
			child.Enabled = false
			table.insert(hidden, child)
		end
	end
	local canvas = Vector2.new(math.round(FILM_H * width / height), FILM_H)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Rescue"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = canvas
	gui.ClipsDescendants = true
	gui.LightInfluence = 0
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	wallGui = gui
	local stage = group(gui, FILM_W, FILM_H, 1)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	local zoom = Instance.new("UIScale")
	zoom.Scale = math.min(canvas.X / FILM_W, 1)
	zoom.Parent = stage
	local film = drawFilm(stage)
	film.update(0)
	gui.Parent = wall
	return film
end

-- Camera straight in front of the wall, so far away that the whole wall is visible
local function wallView(wall: BasePart, face: Enum.NormalId, width: number, height: number): CFrame?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local tangent = math.tan(math.rad(camera.FieldOfView / 2))
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local distance = math.max(width / 2 / (tangent * aspect), height / 2 / tangent) * 1.08 + 0.5
	local normal = wall.CFrame:VectorToWorldSpace(Vector3.fromNormalId(face))
	return CFrame.lookAt(wall.Position + normal * distance, wall.Position)
end

-- Screen -------------------------------------------------------------------------------------

function TestCall.open(session: Session)
	local colors = UIKit.colors
	local stage: string? = nil
	local waiting = 0 -- number of the click that still waits for the server, 0 = none
	local clicks = 0
	local filming = false
	local linesStarted = false

	local dim = UIKit.dim(session.root.Parent :: ScreenGui)
	dim.Parent = session.root
	local panel = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Active = true,
		Parent = session.root,
	})
	local title = UIKit.label({
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -120, 0, 48),
		Text = TEXT.title,
		TextSize = 20,
		bold = true,
		Parent = panel,
	})
	UIKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(84, 48),
		Text = TEXT.leave,
		TextSize = 16,
		kind = "secondary",
		Parent = panel,
	}, session.close)
	local status = UIKit.label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -4),
		Size = UDim2.new(1, -32, 0, 40),
		TextColor3 = colors.muted,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = panel,
	})
	local function page(): Frame
		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.Position = UDim2.fromOffset(16, 62)
		frame.Size = UDim2.new(1, -32, 1, -108)
		frame.Visible = false
		frame.Parent = panel
		return frame
	end

	local function send(action: { type: string, [string]: any })
		clicks += 1
		local click = clicks
		waiting = click
		Store.send(action)
		session.after(ANSWER_SECONDS, function()
			if waiting == click then
				waiting = 0
			end
		end)
	end

	-- 1. the phone rings
	local ringPage = page()
	local phone = UIKit.icon("phone", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -52),
		Size = UDim2.fromOffset(56, 56),
		color = colors.green,
		Parent = ringPage,
	})
	UIKit.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 2),
		Size = UDim2.new(1, 0, 0, 28),
		Text = TEXT.ringing,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = ringPage,
	})
	UIKit.button({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 52),
		Size = UDim2.fromOffset(200, UIKit.sizes.touch),
		Text = TEXT.answer,
		Parent = ringPage,
	}, function()
		if stage == "Ringing" and waiting == 0 then
			send({ type = "AnswerCall" })
		end
	end)

	-- 2. and 3. Trudi on the left, the map or the units on the right
	local talkPage = page()
	local talk = UIKit.panel({
		BackgroundColor3 = colors.cardSoft,
		Size = UDim2.new(0, COLUMN, 1, 0),
		Parent = talkPage,
	})
	UIKit.label({
		Position = UDim2.fromOffset(10, 2),
		Size = UDim2.new(1, -20, 0, 22),
		Text = Text.call.caller,
		TextColor3 = colors.yellow,
		TextSize = 16,
		bold = true,
		Parent = talk,
	})
	local words = UIKit.label({
		Position = UDim2.fromOffset(10, 24),
		Size = UDim2.new(1, -14, 1, -26),
		LineHeight = 0.88,
		TextSize = 16,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = talk,
	})
	local function showLines(count: number)
		words.Text = table.concat(Text.call.lines, "\n", 1, count)
	end
	local function startLines(slowly: boolean)
		if linesStarted then
			return
		end
		linesStarted = true
		showLines(if slowly then 1 else #Text.call.lines)
		if slowly then
			for i = 2, #Text.call.lines do
				session.after((i - 1) * LINE_SECONDS, function()
					showLines(i)
				end)
			end
		end
	end

	local right = UDim2.fromOffset(COLUMN + 10, 0)
	local map = UIKit.panel({
		BackgroundColor3 = C.land,
		ClipsDescendants = true,
		Position = right,
		Size = UDim2.new(1, -COLUMN - 10, 1, 0),
		Parent = talkPage,
	})
	-- two paths that cross in the middle
	UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = C.path,
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0, 14, 1, 0),
		radius = 0,
		Parent = map,
	})
	UIKit.panel({
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.path,
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 14),
		radius = 0,
		Parent = map,
	})
	for i, id in PLACES do
		local place: TextButton
		place = UIKit.button({
			BackgroundTransparency = 1,
			Position = UDim2.fromScale((i - 1) % 2 * 0.5, math.floor((i - 1) / 2) * 0.5),
			Size = UDim2.fromScale(0.5, 0.5),
			ZIndex = 2,
			Parent = map,
		}, function()
			if stage ~= "Place" or waiting ~= 0 then
				return
			end
			send({ type = "LocateCall", place = id })
			if wrongPlace[id] then
				status.Text = wrongPlace[id]
				Bus.fire("Sound", "wrong")
				UIKit.shake(place)
			end
		end)
		local picture = group(place, 64, 56, 1)
		picture.AnchorPoint = Vector2.new(0.5, 0.5)
		picture.Position = UDim2.new(0.5, 0, 0.5, -13)
		drawPlace[id](picture)
		local plate = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = colors.card,
			Position = UDim2.new(0.5, 0, 0.5, 29),
			Size = UDim2.fromOffset(96, 22),
			ZIndex = 2,
			radius = 6,
			Parent = place,
		})
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = (Text.call.places :: { [string]: string })[id],
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = plate,
		})
	end

	local units = group(talkPage, 0, 0, 1)
	units.Position = right
	units.Size = map.Size
	local startFilm: () -> ()
	for i, id in UNITS do
		local unit: TextButton
		unit = UIKit.button({
			Position = UDim2.new(0, 0, (i - 1) / 3, 2),
			Size = UDim2.new(1, 0, 1 / 3, -4),
			kind = "secondary",
			Parent = units,
		}, function()
			if stage ~= "Unit" or waiting ~= 0 or filming then
				return
			end
			if wrongUnit[id] then
				send({ type = "SendUnit", unit = id })
				status.Text = wrongUnit[id]
				Bus.fire("Sound", "wrong")
				UIKit.shake(unit)
			else
				startFilm()
			end
		end)
		local picture = group(unit, 60, 36, 1)
		picture.AnchorPoint = Vector2.new(0, 0.5)
		picture.Position = UDim2.new(0, 16, 0.5, 0)
		drawUnit(picture, id)
		UIKit.label({
			Position = UDim2.fromOffset(94, 0),
			Size = UDim2.new(1, -100, 1, 0),
			Text = (Text.call.units :: { [string]: string })[id],
			bold = true,
			Parent = unit,
		})
	end

	-- 4. the rescue
	local aim: (() -> ())? = nil
	startFilm = session.guard(function()
		filming = true
		local action = { type = "SendUnit", unit = "Fire" }
		local wall = findWall()
		if not wall then
			-- no wall, no film: the call still ends well
			Store.send(action)
			title.Text = TEXT.title
			status.Text = Text.call.success[1]
			Bus.fire("Sound", "meow")
			session.after(2.5, session.close)
			return
		end
		local face, width, height = wallSide(wall)
		local film = showFilm(wall, face, width, height)
		panel.Visible = false
		dim.BackgroundTransparency = 1 -- still keeps clicks away from the world
		aim = function()
			local view = wallView(wall, face, width, height)
			if view then
				session.focus(view)
			end
		end
		aim()

		local plate = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -10),
			Size = UDim2.new(1, -24, 0, 56),
			Parent = session.root,
		})
		local limit = Instance.new("UISizeConstraint")
		limit.MaxSize = Vector2.new(600, 56)
		limit.Parent = plate
		local caption = UIKit.label({
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -24, 1, 0),
			Text = TEXT.onTheWay,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = plate,
		})
		UIKit.button({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 12),
			Size = UDim2.fromOffset(100, UIKit.sizes.touch),
			Text = TEXT.leave,
			kind = "ghost",
			Parent = session.root,
		}, session.close)

		local elapsed = 0
		local sent, greeted = false, false
		local function dispatch()
			if not sent then
				sent = true
				Store.send(action)
			end
		end
		session.add(function()
			dispatch() -- left early: the cat is rescued all the same
			film.update(TripLogic.RESCUE_SECONDS)
		end)
		session.frame(function(dt)
			elapsed += dt
			film.update(math.min(elapsed, TripLogic.RESCUE_SECONDS))
			local now = TripLogic.rescue(elapsed)
			if now.climb >= 0.99 and not greeted then
				greeted = true
				Bus.fire("Sound", "meow")
			end
			if now.cheer then
				if not sent then
					Bus.fire("Sound", "cheer")
					dispatch()
				end
				caption.Text = Text.call.success[if elapsed < 7.6 then 1 else 2]
			end
			if elapsed >= TripLogic.RESCUE_SECONDS then
				session.close()
			end
		end)
	end)

	session.layout(function(width, height)
		panel.Size = UDim2.fromOffset(math.min(width - 24, 760), math.min(height - 12, 400))
		if aim then
			aim()
		end
	end)

	local ring = 0
	session.frame(function(dt)
		if stage ~= "Ringing" then
			return
		end
		if ring <= 0 then
			ring = RING_SECONDS
			Bus.fire("Sound", "phone")
		end
		ring -= dt
		local since = RING_SECONDS - ring
		phone.Rotation = if since < 0.7 and not UIKit.reducedMotion() then math.sin(since * 40) * 9 else 0
	end)

	session.state(function(state, effects)
		if filming then
			return
		end
		local trip = state.trip
		if not trip then
			session.close()
			return
		end
		if #effects > 0 then
			waiting = 0
		end
		local now = TripLogic.callStage(trip)
		if now == stage then
			return
		end
		local before = stage
		stage = now
		waiting = 0
		if now == "Sent" then
			session.close()
			return
		end
		ringPage.Visible = now == "Ringing"
		talkPage.Visible = now ~= "Ringing"
		map.Visible = now == "Place"
		units.Visible = now == "Unit"
		title.Text = if now == "Place"
			then Text.call.askPlace
			elseif now == "Unit" then Text.call.askUnit
			else TEXT.title
		status.Text = ""
		if now ~= "Ringing" then
			startLines(before == "Ringing")
		end
		if now == "Unit" and before == "Place" then
			status.Text = TEXT.found
			Bus.fire("Sound", "correct")
		end
	end)
end

return TestCall
