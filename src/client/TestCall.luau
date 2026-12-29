--!strict
--[[
The test call. TestCall.open(session), session comes from Trip.luau.
Answer the phone, find the place on the map, choose a unit. Then the rescue of Schnitzel plays on the
video wall. Its last picture stays there until TestCall.clearWall().
SendUnit goes out when the cat is safe, so the result screen does not cover the film.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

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
	ringHint = "Pick up. Somebody needs help with a cat.",
	placeHint = "Click the right place on the map.",
	unitHint = "Click the unit that can help.",
	live = "Call is live",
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
local colorsBlack = HEX("#050607")
local PLACES: { string } = { "OldOak", "Bakery", "Pond", "TownHall" }
local UNITS: { string } = { "Fire", "Ambulance", "Police" }
local RING_SECONDS = 2.6
local LINE_SECONDS = 1.5
local ANSWER_SECONDS = 5 -- how long a click waits for the server
local PAGE_W, PAGE_H = 1200, 536
local COLUMN = 328
local MAP_W = PAGE_W - COLUMN - 24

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
		local dark = C.tree:Lerp(C.ink, 0.25)
		UIKit.box(at, 4, 12, 32, 29, C.tree, { rr = 0.5, to = dark, z = 2 })
		UIKit.box(at, 28, 12, 32, 29, C.tree, { rr = 0.5, to = dark, z = 2 })
		UIKit.box(at, 14, -4, 36, 34, C.treeLight, { rr = 0.5, to = C.tree, z = 3 })
		UIKit.box(at, 20, 2, 12, 9, C.white, { rr = 0.5, t = 0.8, z = 4 })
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
	local low = body:Lerp(C.ink, 0.3)
	UIKit.box(at, 0, 8, 42, 20, body, { r = 3, to = low })
	UIKit.box(at, 38, 12, 20, 16, body, { r = 4, to = low })
	UIKit.box(at, 44, 9, 8, 4, HEX("#4AA8FF"), { r = 1, z = 2 })
	UIKit.box(at, 56, 21, 3, 4, C.sun, { r = 1, z = 2 })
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

-- Musterstadt at a glance: MAP_W x PAGE_H. The four places stand at SPOTS.
local SPOTS: { [string]: Vector2 } = {
	OldOak = Vector2.new(190, 128),
	Bakery = Vector2.new(640, 128),
	Pond = Vector2.new(190, 402),
	TownHall = Vector2.new(640, 402),
}
local function drawMap(parent: Instance): Frame
	local draw = UIKit.box
	local map =
		draw(parent, 0, 0, MAP_W, PAGE_H, HEX("#A6D37F"), { r = 24, to = HEX("#7DB865"), clip = true })
	-- fields in the distance
	for _, field in
		{
			{ 24, 20, 330, 214, "#8FC873" },
			{ 470, 20, 354, 214, "#B9D98A" },
			{ 24, 300, 330, 212, "#86C274" },
			{ 470, 300, 354, 212, "#9ACB79" },
		} :: { { any } }
	do
		draw(map, field[1], field[2], field[3], field[4], HEX(field[5]), { r = 22, z = 2 })
	end
	for i = 0, 8 do
		draw(map, 486, 36 + i * 21, 130, 9, HEX("#D9C65A"), { r = 4, t = 0.45, z = 2 })
	end
	-- the brook, from the hill into the pond
	for _, piece in { { 30, 300, 180, 58 }, { 110, 382, 150, 30 } } do
		draw(
			map,
			piece[1],
			piece[2],
			piece[3] + 8,
			34,
			HEX("#E9DDBD"),
			{ c = true, rr = 0.5, rot = piece[4], z = 3 }
		)
		draw(
			map,
			piece[1],
			piece[2],
			piece[3],
			22,
			HEX("#5CB6F2"),
			{ c = true, rr = 0.5, rot = piece[4], z = 4 }
		)
	end
	-- two streets and a roundabout
	local function street(x: number, y: number, w: number, h: number)
		draw(map, x, y, w, h, HEX("#F4EFE2"), { c = true, z = 5 })
		draw(
			map,
			x,
			y,
			if w > h then w else w - 10,
			if w > h then h - 10 else h,
			HEX("#7C8794"),
			{ c = true, z = 6 }
		)
	end
	street(412, PAGE_H / 2, 60, PAGE_H)
	street(MAP_W / 2, 268, MAP_W, 60)
	for i = 0, 20 do
		draw(map, 20 + i * 42, 268, 22, 4, C.white, { c = true, z = 7 })
		if i < 13 then
			draw(map, 412, 20 + i * 42, 4, 22, C.white, { c = true, z = 7 })
		end
	end
	draw(map, 412, 268, 132, 132, HEX("#F4EFE2"), { c = true, rr = 0.5, z = 7 })
	draw(map, 412, 268, 122, 122, HEX("#7C8794"), { c = true, rr = 0.5, z = 7 })
	draw(map, 412, 268, 56, 56, HEX("#F4EFE2"), { c = true, rr = 0.5, z = 8 })
	draw(map, 412, 268, 48, 48, HEX("#86C274"), { c = true, rr = 0.5, z = 8 })
	-- small houses and trees, only for the view
	local function house(x: number, y: number, paint: string)
		draw(map, x + 5, y + 21, 44, 14, colorsBlack, { c = true, rr = 0.5, t = 0.75, z = 8 })
		draw(
			map,
			x,
			y - 6,
			26,
			26,
			HEX(paint),
			{ c = true, rot = 45, r = 2, z = 9, to = HEX(paint):Lerp(C.ink, 0.35) }
		)
		draw(map, x, y + 8, 34, 24, C.wall, { c = true, r = 2, z = 10 })
		draw(map, x - 8, y + 7, 7, 8, C.glass, { c = true, r = 1, z = 11 })
		draw(map, x + 7, y + 10, 8, 16, C.trunk, { c = true, r = 1, z = 11 })
	end
	local function bush(x: number, y: number, size: number)
		draw(
			map,
			x + 4,
			y + size * 0.42,
			size,
			size * 0.4,
			colorsBlack,
			{ c = true, rr = 0.5, t = 0.78, z = 8 }
		)
		draw(map, x, y, size, size, C.treeLight, { c = true, rr = 0.5, to = C.tree, z = 9 })
	end
	for _, at in
		{
			{ 352, 48, "#C9573F" },
			{ 348, 196, "#4F7FB0" },
			{ 474, 48, "#D98B3D" },
			{ 800, 200, "#C9573F" },
			{ 786, 52, "#7A5BB5" },
			{ 474, 484, "#4F7FB0" },
			{ 350, 470, "#D98B3D" },
			{ 474, 346, "#C9573F" },
			{ 800, 486, "#4F7FB0" },
		} :: { { any } }
	do
		house(at[1], at[2], at[3])
	end
	for _, at in
		{
			{ 46, 48, 34 },
			{ 76, 74, 24 },
			{ 44, 210, 30 },
			{ 310, 60, 26 },
			{ 318, 160, 22 },
			{ 520, 200, 24 },
			{ 540, 60, 22 },
			{ 752, 222, 28 },
			{ 44, 482, 34 },
			{ 316, 340, 26 },
			{ 330, 500, 22 },
			{ 520, 400, 28 },
			{ 760, 336, 26 },
			{ 812, 370, 32 },
			{ 540, 500, 24 },
		}
	do
		bush(at[1], at[2], at[3])
	end
	return map
end

-- The control room behind it all: a dark wall of screens and a desk edge
local function drawRoom(at: Frame)
	local draw = UIKit.box
	draw(at, -1000, -400, 3200, 1500, HEX("#1A2636"), { to = HEX("#0E141C") })
	for column = 0, 5 do
		for line = 0, 1 do
			local x, y = -230 + column * 282, -40 + line * 164
			local wall = draw(
				at,
				x,
				y,
				270,
				152,
				HEX("#22354C"),
				{ r = 6, to = HEX("#16222F"), z = 2, stroke = HEX("#2F4359") }
			)
			if (column + line) % 2 == 0 then
				for i = 0, 4 do
					draw(wall, 18, 20 + i * 24, 90 + i * 53 % 120, 8, HEX("#5E86AE"), { r = 4, t = 0.55 })
				end
			else
				draw(wall, 135, 76, 8, 152, HEX("#3E5B7A"), { c = true, rot = 24, t = 0.4 })
				draw(wall, 135, 76, 262, 8, HEX("#3E5B7A"), { c = true, rot = -4, t = 0.4 })
				draw(
					wall,
					80 + column * 18,
					50,
					12,
					12,
					if line == 0 then C.truck else C.duck,
					{ c = true, rr = 0.5, t = 0.3 }
				)
			end
		end
	end
	UIKit.glow(at, 600, 200, 1100, HEX("#5FA0E0"), 0.35, 3)
	draw(at, -1000, 366, 3200, 900, HEX("#2B3440"), { to = HEX("#12171D"), z = 4 })
	draw(at, -1000, 364, 3200, 4, HEX("#6F8194"), { z = 5 })
end

-- The big desk phone, 420 x 260. Returns the handset, which jumps when it rings.
local function drawDeskPhone(parent: Instance): Frame
	local draw = UIKit.box
	local at = draw(parent, PAGE_W / 2 - 210, 72, 420, 260, C.white, { t = 1, z = 2 })
	draw(at, 210, 270, 430, 34, colorsBlack, { c = true, rr = 0.5, t = 0.5 })
	local case = draw(
		at,
		20,
		96,
		380,
		172,
		HEX("#3E4752"),
		{ r = 30, to = HEX("#1A1F25"), z = 2, stroke = HEX("#59636F") }
	)
	draw(case, 24, 4, 332, 3, C.white, { t = 0.7, r = 1 })
	local screen = draw(
		case,
		112,
		28,
		156,
		48,
		HEX("#0F2A20"),
		{ r = 10, to = HEX("#1A5A3F"), stroke = HEX("#5B6571"), sw = 2 }
	)
	UIKit.label({
		Size = UDim2.fromScale(1, 1),
		Text = Text.call.caller,
		TextColor3 = HEX("#6FF0AE"),
		TextSize = 24,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		bold = true,
		Parent = screen,
	})
	for i = 0, 11 do
		draw(case, 116 + i % 4 * 38, 88 + i // 4 * 24, 32, 18, HEX("#EEF1F4"), { r = 6, to = HEX("#AEB6C0") })
	end
	for i = 0, 2 do
		draw(
			case,
			290,
			32 + i * 34,
			60,
			22,
			if i == 0 then HEX("#3DD68C") else HEX("#59636F"),
			{ r = 7, to = if i == 0 then HEX("#1C8F5C") else HEX("#343C46") }
		)
	end
	for i = 0, 5 do
		draw(case, 30, 40 + i * 18, 58, 6, HEX("#0D1013"), { r = 3 })
	end
	local handset = draw(at, 210, 62, 420, 92, C.white, { c = true, t = 1, z = 3 })
	draw(handset, 20, 26, 380, 44, HEX("#59636F"), { r = 22, to = HEX("#2B3138"), z = 2 })
	draw(handset, 36, 30, 348, 5, C.white, { t = 0.75, r = 2, z = 3 })
	for _, x in { 0, 322 } do
		draw(handset, x, 18, 98, 74, HEX("#4B5460"), { r = 26, to = HEX("#1E242B") })
	end
	return handset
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
	UIKit.box(stage, -FILM_W, -80, FILM_W * 3, FILM_H, HEX("#6FB9E6"), { to = HEX("#DDF1F5"), z = 1 })
	UIKit.glow(stage, 1279, 73, 260, C.sun, 0.8, 1)
	for _, hill in { { 300, 900, 130 }, { 760, 760, 170 }, { 1180, 820, 120 } } do
		UIKit.box(
			stage,
			hill[1],
			GROUND + 20,
			hill[2],
			hill[3] * 2,
			HEX("#7FB86A"),
			{ c = true, rr = 0.5, to = C.landDark, z = 2 }
		)
	end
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
	UIKit.box(stage, 973, GROUND + 6, 190, 18, C.ink, { c = true, rr = 0.5, t = 0.75, z = 4 })
	UIKit.box(stage, 948, 130, 50, GROUND - 126, HEX("#8A6242"), { to = HEX("#54381F"), dir = 0, z = 5 })
	-- grass and flowers in front
	for i = 0, 27 do
		local x, y = i * 52 + i * 29 % 40, GROUND + 14 + i * 17 % 44
		UIKit.box(stage, x, y, 26, 7, HEX("#6FB255"), { rr = 0.5, z = 5 })
		if i % 2 == 0 then
			local petal = if i % 4 == 0 then C.white else C.pink
			UIKit.box(stage, x + 8, y - 8, 9, 9, petal, { rr = 0.5, z = 5 })
		end
	end
	round(box(stage, 838, 158, 130, 16, C.trunk, 5), 0.5)
	for _, leaf in { { 900, 24, 150 }, { 970, 50, 130 }, { 868, 6, 90 }, { 940, -40, 130 } } do
		UIKit.box(
			stage,
			leaf[1],
			leaf[2],
			leaf[3],
			leaf[3],
			HEX("#43995F"),
			{ rr = 0.5, to = HEX("#1F5E40"), z = 6 }
		)
	end
	for _, leaf in { { 930, 30, 60 }, { 1010, 70, 50 }, { 980, 0, 60 } } do
		UIKit.box(
			stage,
			leaf[1],
			leaf[2],
			leaf[3],
			leaf[3],
			HEX("#7CCB84"),
			{ rr = 0.5, fade = { 0.45, 1 }, z = 6 }
		)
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
	UIKit.box(truck, 0, 22, 224, 84, HEX("#F0324C"), { r = 8, to = HEX("#A31428") })
	UIKit.box(truck, 214, 14, 94, 92, HEX("#F0324C"), { r = 14, to = HEX("#A31428") })
	UIKit.box(truck, 6, 26, 212, 3, C.white, { t = 0.55, z = 2 })
	local blue = UIKit.box(truck, 256, 4, 34, 12, HEX("#4AA8FF"), { r = 5, z = 3 })
	local flash = UIKit.glow(truck, 273, 8, 120, HEX("#4AA8FF"), 0.9, 4)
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
			local lit = now.truck > 0 and now.truck < 1 and math.floor(t * 6) % 2 == 0
			flash.Visible = lit
			blue.BackgroundColor3 = if lit then C.white else HEX("#4AA8FF")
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
	-- everything before the film
	local panel = group(session.root, 0, 0, 1)
	panel.Name = "Call"
	panel.Size = UDim2.fromScale(1, 1)
	local room = group(panel, PAGE_W, PAGE_H, 0)
	room.Name = "Room"
	drawRoom(room)
	local top = UIKit.topBar(panel, {
		title = TEXT.title,
		hint = TEXT.ringHint,
		leave = TEXT.leave,
		onLeave = session.close,
	})
	session.add(UIKit.onEscape(session.close))
	local title = top.title
	local function page(): Frame
		local frame = group(panel, PAGE_W, PAGE_H, 2)
		frame.Name = "Page"
		frame.Visible = false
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
	local waves: { UIStroke } = {}
	local rings: { Frame } = {}
	for i = 1, 3 do
		rings[i] = UIKit.box(ringPage, PAGE_W / 2, 200, 0, 0, C.white, {
			c = true,
			t = 1,
			rr = 0.5,
			stroke = colors.green,
			sw = 5,
		})
		waves[i] = rings[i]:FindFirstChildOfClass("UIStroke") :: UIStroke
	end
	local phone = drawDeskPhone(ringPage)
	UIKit.label({
		Position = UDim2.fromOffset(0, 376),
		Size = UDim2.new(1, 0, 0, 40),
		Text = TEXT.ringing,
		TextSize = 32,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
		bold = true,
		Parent = ringPage,
	})
	local function answer()
		if stage == "Ringing" and waiting == 0 then
			send({ type = "AnswerCall" })
		end
	end
	UIKit.button({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 432),
		Size = UDim2.fromOffset(296, 64),
		Text = TEXT.answer,
		TextSize = 28,
		ZIndex = 3,
		kind = "good",
		key = "E",
		radius = 32,
		shade = 0.85,
		shadow = 16,
		Parent = ringPage,
	}, answer)
	local keys =
		UserInputService.InputBegan:Connect(session.guard(function(input: InputObject, typed: boolean)
			if input.KeyCode == Enum.KeyCode.E and not typed then
				answer()
			end
		end))
	session.add(function()
		keys:Disconnect()
	end)

	-- 2. and 3. Trudi on the left, the map or the units on the right
	local talkPage = page()
	local talk = UIKit.panel({
		Size = UDim2.new(0, COLUMN, 1, 0),
		radius = 24,
		shade = 0.8,
		shadow = 20,
		stroke = C.white,
		strokeAlpha = 0.85,
		Parent = talkPage,
	})
	local trudi, mouth = UIKit.portrait("Trudi", {
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.fromOffset(112, 112),
		Parent = talk,
	})
	trudi.Name = "Trudi"
	session.add(function()
		mouth(false)
	end)
	UIKit.label({
		Position = UDim2.fromOffset(144, 16),
		Size = UDim2.new(1, -152, 0, 32),
		Text = Text.call.caller,
		TextSize = 26,
		TextWrapped = false,
		bold = true,
		Parent = talk,
	})
	UIKit.box(talk, 150, 63, 10, 10, colors.green, { c = true, rr = 0.5 })
	UIKit.label({
		Position = UDim2.fromOffset(164, 50),
		Size = UDim2.new(1, -172, 0, 26),
		Text = TEXT.live,
		TextColor3 = colors.muted,
		TextSize = 20,
		TextWrapped = false,
		Parent = talk,
	})
	local voice: { Frame } = {}
	for i = 1, 20 do
		voice[i] = UIKit.box(talk, 144 + i * 8, 104, 4, 6, colors.green, { c = true, r = 2 })
	end
	local bubbles: { Frame } = {}
	for i, line in Text.call.lines do
		local bubble = UIKit.panel({
			BackgroundColor3 = colors.raised,
			Position = UDim2.fromOffset(16, 148 + (i - 1) * 124),
			Size = UDim2.new(1, -32, 0, 112),
			Visible = false,
			radius = 18,
			Parent = talk,
		})
		if i == 1 then
			UIKit.box(bubble, 34, 0, 20, 20, colors.raised, { c = true, rot = 45, r = 3, z = 0 })
		end
		UIKit.label({
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -28, 1, 0),
			Text = line,
			TextSize = 23,
			Parent = bubble,
		})
		bubbles[i] = bubble
	end
	local talkUntil = 0
	local function showLines(count: number)
		for i, bubble in bubbles do
			if i <= count and not bubble.Visible then
				bubble.Visible = true
				local home = bubble.Position
				bubble.Position = home + UDim2.fromOffset(0, 16)
				UIKit.tween(bubble, 0.25, { Position = home }, Enum.EasingStyle.Back)
			end
		end
		talkUntil = os.clock() + LINE_SECONDS
		mouth(true)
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

	local map = drawMap(talkPage)
	map.Position = UDim2.fromOffset(COLUMN + 24, 0)
	for i, id in PLACES do
		local spot = SPOTS[id]
		local place: TextButton
		place = UIKit.button({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(spot.X, spot.Y),
			Size = UDim2.fromOffset(240, 200),
			ZIndex = 10 + i,
			Parent = map,
		}, function()
			if stage ~= "Place" or waiting ~= 0 then
				return
			end
			send({ type = "LocateCall", place = id })
			if wrongPlace[id] then
				top.say(wrongPlace[id], colors.yellow)
				Bus.fire("Sound", "wrong")
				UIKit.shake(place)
			end
		end)
		local picture = group(place, 64, 56, 1)
		picture.AnchorPoint = Vector2.new(0.5, 1)
		picture.Position = UDim2.new(0.5, 0, 0, 146)
		local size = Instance.new("UIScale")
		size.Scale = 2.1
		size.Parent = picture
		UIKit.box(picture, 32, 55, 66, 12, colors.black, { c = true, rr = 0.5, t = 0.72, z = 0 })
		drawPlace[id](picture)
		local plate = UIKit.panel({
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = colors.card,
			Position = UDim2.new(0.5, 0, 0, 154),
			Size = UDim2.fromOffset(132, 36),
			ZIndex = 2,
			radius = 18,
			stroke = C.white,
			strokeAlpha = 0.6,
			shadow = 8,
			Parent = place,
		})
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = (Text.call.places :: { [string]: string })[id],
			TextSize = 24,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = plate,
		})
		place.MouseEnter:Connect(function()
			UIKit.tween(size, 0.15, { Scale = 2.35 }, Enum.EasingStyle.Back)
			UIKit.tween(plate, 0.15, { BackgroundColor3 = colors.red })
		end)
		place.MouseLeave:Connect(function()
			UIKit.tween(size, 0.15, { Scale = 2.1 })
			UIKit.tween(plate, 0.15, { BackgroundColor3 = colors.card })
		end)
	end

	local units = group(talkPage, MAP_W, PAGE_H, 1)
	units.Position = map.Position
	local startFilm: () -> ()
	for i, id in UNITS do
		local wide = (MAP_W - 48) / 3
		local unit: TextButton
		unit = UIKit.button({
			Position = UDim2.fromOffset((i - 1) * (wide + 24), 0),
			Size = UDim2.new(0, wide, 1, 0),
			kind = "ghost",
			radius = 24,
			shade = 0.8,
			shadow = 20,
			Parent = units,
		}, function()
			if stage ~= "Unit" or waiting ~= 0 or filming then
				return
			end
			if wrongUnit[id] then
				send({ type = "SendUnit", unit = id })
				top.say(wrongUnit[id], colors.yellow)
				Bus.fire("Sound", "wrong")
				UIKit.shake(unit)
			else
				startFilm()
			end
		end)
		-- the garage of the unit
		local garage = UIKit.box(
			unit,
			16,
			16,
			wide - 32,
			392,
			HEX("#8FA2B4"),
			{ r = 18, to = HEX("#55657A"), clip = true }
		)
		UIKit.box(garage, 24, 40, wide - 80, 262, HEX("#3A4653"), { r = 8, to = HEX("#212932") })
		for k = 0, 4 do
			UIKit.box(garage, 24, 52 + k * 13, wide - 80, 3, HEX("#6B7A8C"), { t = 0.4 })
		end
		UIKit.glow(garage, wide / 2 - 16, 210, 300, HEX("#FFE3B0"), 0.45, 2)
		UIKit.box(garage, 0, 300, wide - 32, 74, HEX("#5D6774"), { to = HEX("#454E59"), z = 3 })
		UIKit.box(garage, 0, 374, wide - 32, 18, HEX("#454E59"), { r = 14, z = 3 })
		UIKit.box(garage, 0, 300, wide - 32, 3, HEX("#FFD23F"), { z = 4 })
		UIKit.box(garage, wide / 2 - 16, 326, 210, 22, colors.black, { c = true, rr = 0.5, t = 0.55, z = 4 })
		local picture = group(garage, 60, 36, 5)
		picture.AnchorPoint = Vector2.new(0.5, 1)
		picture.Position = UDim2.fromOffset(wide / 2 - 16, 330)
		local size = Instance.new("UIScale")
		size.Scale = 3.4
		size.Parent = picture
		drawUnit(picture, id)
		UIKit.label({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -36),
			Size = UDim2.new(1, 0, 0, 48),
			Text = (Text.call.units :: { [string]: string })[id],
			TextSize = 32,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = unit,
		})
		unit.MouseEnter:Connect(function()
			UIKit.tween(picture, 0.2, { Position = UDim2.fromOffset(wide / 2 - 4, 330) })
			UIKit.tween(size, 0.2, { Scale = 3.6 }, Enum.EasingStyle.Back)
		end)
		unit.MouseLeave:Connect(function()
			UIKit.tween(picture, 0.2, { Position = UDim2.fromOffset(wide / 2 - 16, 330) })
			UIKit.tween(size, 0.2, { Scale = 3.4 })
		end)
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
			top.say(Text.call.success[1], colors.green)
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
			Position = UDim2.new(0.5, 0, 1, -32),
			Size = UDim2.fromOffset(720, 80),
			radius = 24,
			shadow = 24,
			stroke = C.white,
			strokeAlpha = 0.85,
			Parent = session.root,
		})
		local caption = UIKit.label({
			Position = UDim2.fromOffset(24, 0),
			Size = UDim2.new(1, -48, 1, 0),
			Text = TEXT.onTheWay,
			TextSize = 26,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = plate,
		})
		UIKit.button({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -24, 0, 24),
			Size = UDim2.fromOffset(152, 48),
			Text = TEXT.leave,
			TextSize = 20,
			kind = "ghost",
			key = "Q",
			shadow = 12,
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
		local x, y = math.round((width - PAGE_W) / 2), math.round(96 + math.max(height - 96 - PAGE_H, 0) / 2)
		for _, part in { room, ringPage, talkPage } do
			part.Position = UDim2.fromOffset(x, y)
		end
		if aim then
			aim()
		end
	end)

	local ring = 0
	session.frame(function(dt)
		local now = os.clock()
		if talkPage.Visible then
			local talking = now < talkUntil
			if not talking and talkUntil > 0 then
				talkUntil = 0
				mouth(false)
			end
			for i, bar in voice do
				local tall = if talking and not UIKit.reducedMotion()
					then 6 + 30 * math.abs(math.noise(i * 0.7, now * 6))
					else 5
				bar.Size = UDim2.fromOffset(4, tall)
			end
		end
		if stage ~= "Ringing" then
			return
		end
		if ring <= 0 then
			ring = RING_SECONDS
			Bus.fire("Sound", "phone")
		end
		ring -= dt
		local since = RING_SECONDS - ring
		local moves = not UIKit.reducedMotion()
		phone.Rotation = if since < 0.9 and moves then math.sin(since * 44) * 5 else 0
		for i, circle in rings do
			local t = if moves then math.clamp((since - i * 0.18) / 1.3, 0, 1) else i / 4
			local size = 300 + t * 420
			circle.Size = UDim2.fromOffset(size, size)
			waves[i].Transparency = 0.35 + t * 0.65
		end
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
		top.say(
			if now == "Place" then TEXT.placeHint elseif now == "Unit" then TEXT.unitHint else TEXT.ringHint
		)
		if now ~= "Ringing" then
			startLines(before == "Ringing")
		end
		if now == "Unit" and before == "Place" then
			top.say(TEXT.found, colors.green)
			UIKit.burst(talkPage, COLUMN + 24 + MAP_W / 2, PAGE_H / 2, {
				count = 30,
				colors = { colors.green, colors.yellow, C.white },
				speed = 560,
				size = 10,
			})
			Bus.fire("Sound", "correct")
		end
	end)
end

return TestCall
