--!strict
-- The company of the CEO. a) The globe in the big office (Model CompanyGlobe, Part Ball) shows the open places.
-- b) Bus "OpenGlobe": the company screen with a big globe, the income, the next place, the passport and the business
-- upgrades. The big globe stands on its own dark stage high above the map and exists only while the screen is open.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bus = require(script.Parent:WaitForChild("Bus"))
local FullScreen = require(script.Parent:WaitForChild("FullScreen"))
local GlobeKit = require(script.Parent:WaitForChild("GlobeKit"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Company = require(Shared:WaitForChild("Company"))
local Departments = require(Shared:WaitForChild("Departments"))
local Game = require(Shared:WaitForChild("Game"))
local Shop = require(Shared:WaitForChild("Shop"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = {
	title = "eurofunk worldwide",
	hint = "It started in St. Johann. It did not stop there.",
	leave = "Leave",
	income = "THE COMPANY EARNS",
	perSecond = "%s/s",
	business = "Business",
	businessHint = "Upgrades",
	many = "x%d",
	most = "Max",
	level = "Lv %d · %s",
	buyLevels = "+%d · %s",
	full = "MAX",
	next = "NEXT PLACE",
	number = "PLACE %d OF %d",
	open = "Open",
	later = "Not yet",
	laterHint = "Opens after %s.",
	all = "All income %s",
	buy = "Open it",
	price = "Price",
	ready = "You have the money. Go, go, go.",
	wait = "Affordable in %s",
	noIncome = "No income yet. Buy some business first.",
	forever = "Affordable in a very long time. Buy some business first.",
	passport = "PASSPORT",
	count = "%d / %d",
	opened = "%s is open!",
	openedCount = "Place %d of %d. All income %s.",
	moon = "We have the Moon.",
	moonHint = "The world was full. All 24 stamps, and nobody complained about the parking.",
	secret = "A small secret until it is your turn.",
	home = "St. Johann",
	browse = "Arrows: look around",
}
local HOME_LAT, HOME_LON = 47.35, 13.2
local STAGE = CFrame.new(24000, 1600, 0) * CFrame.Angles(0, math.pi, 0) -- the front looks to +Z
local RADIUS = 6
local FOV = 40
local FAR, NEAR = 27.5, 16 -- camera to the middle of the globe
local LEFT_W, RIGHT_W, TOP, PASSPORT_H = 360, 340, 88, 122
local AMOUNTS = { 1, 10, 1000 }
local BUSINESS = { "Contracts", "Teams", "DataCentre", "Academy" }
local PATIENCE = 1.5 -- seconds without an answer until the next message may go out
local OFFICE_NEAR = 130 -- studs, the office globe turns only while somebody can see it
local STAMPS = { "#E4003B", "#2F7FD0", "#17A06A", "#8A5BD6", "#D98512", "#1B9AAA" }

local colors = UIKit.colors
local box, text, icon = UIKit.box, FullScreen.text, FullScreen.icon
local hex = Color3.fromHex
local GOLD = hex("#FFC83D")
local PARTY = { colors.red, colors.yellow, colors.white, hex("#4AA8FF"), colors.green }

type State = Types.State
type Kit = GlobeKit.Globe
type Spot = { lat: number, lon: number, near: number } -- near = degrees to the next town

local Globe = {}

-- Towns that stand too close for pins move apart a little. The same result every time.
local function spread(least: number): { Spot }
	local spots: { Spot } = {}
	for i, site in Company.sites do
		spots[i] = { lat = site.lat, lon = site.lon, near = 180 }
	end
	table.insert(spots, { lat = HOME_LAT, lon = HOME_LON, near = 180 }) -- home never moves
	local function gap(a: Spot, b: Spot): (number, number, number)
		local flat = math.cos(math.rad((a.lat + b.lat) / 2))
		local x, y = (b.lon - a.lon) * flat, b.lat - a.lat
		return math.sqrt(x * x + y * y), x, y
	end
	for _ = 1, 60 do
		for i = 1, #spots do
			for j = i + 1, #spots do
				local a, b = spots[i], spots[j]
				local far, x, y = gap(a, b)
				if far < least then
					if far < 0.01 then
						x, y, far = 0.01, 0, 0.01
					end
					local push = (least - far) / far / (if j == #spots then 1 else 2)
					local flat = math.cos(math.rad(a.lat))
					a.lat -= y * push
					a.lon -= x * push / flat
					if j < #spots then
						b.lat += y * push
						b.lon += x * push / flat
					end
				end
			end
		end
	end
	for i, a in spots do
		for j, b in spots do
			if i ~= j then
				a.near = math.min(a.near, (gap(a, b)))
			end
		end
	end
	return spots
end
local SPOTS = spread(2.1)
local HOME = SPOTS[#SPOTS]

local function isMoon(index: number): boolean
	return Company.sites[index].id == "Mondfunk"
end

-- What stands on a globe: pins, lines and town lights for the first `count` places.
type Dress = {
	kit: Kit,
	set: (count: number, legacy: number, awake: boolean) -> (),
	add: (index: number) -> GlobeKit.Arc, -- the line of a new place, still short
	land: (index: number) -> Model?, -- its pin
}
local function dress(kit: Kit, lamps: number): Dress
	local pins: { [number]: Model } = {}
	local arcs: { [number]: GlobeKit.Arc } = {}
	local lights = kit.lights(lamps)
	local home: Model? = nil
	local lastHome, lastAwake = "", true
	local shown = -1

	local function pinSize(index: number): number
		return kit.radius * (if SPOTS[index].near < 4 then 0.02 else 0.036)
	end
	local function add(index: number): GlobeKit.Arc
		local spot = SPOTS[index]
		local old = arcs[index]
		if old then
			old.destroy()
		end
		local wide = kit.radius * (if spot.near < 4 then 0.006 else 0.01)
		local arc = if isMoon(index)
			then kit.moonArc(HOME.lat, HOME.lon, GOLD, wide * 1.4)
			else kit.arc(HOME.lat, HOME.lon, spot.lat, spot.lon, GOLD, wide)
		arcs[index] = arc
		return arc
	end
	local function land(index: number): Model?
		if isMoon(index) or pins[index] then
			return pins[index]
		end
		local spot = SPOTS[index]
		pins[index] = kit.pin(spot.lat, spot.lon, colors.red, pinSize(index))
		return pins[index]
	end
	-- towns light up around the open places
	local function glow(count: number, legacy: number)
		for _, light in lights do
			local best = 180
			for index = 0, count do
				local spot = if index == 0 then HOME else SPOTS[index]
				if index == 0 or not isMoon(index) then
					local dot = math.sin(math.rad(spot.lat)) * math.sin(math.rad(light.lat))
						+ math.cos(math.rad(spot.lat))
							* math.cos(math.rad(light.lat))
							* math.cos(math.rad(spot.lon - light.lon))
					best = math.min(best, math.deg(math.acos(math.clamp(dot, -1, 1))))
				end
			end
			local reach = if count >= #Company.sites
				then 180
				elseif count > 0 then 14 + count
				else math.min(legacy * 0.12, 26)
			light.part.Transparency = if best <= reach then 0 else 1
		end
	end
	return {
		kit = kit,
		add = add,
		land = land,
		set = function(count, legacy, awake)
			if awake ~= lastAwake then
				lastAwake = awake
				for _, tile in kit.land do
					local dark = tile.color:Lerp(hex("#39424E"), 0.82)
					tile.part.Color = if awake then tile.color else dark
				end
			end
			local key = `{awake} {legacy > 0}`
			if key ~= lastHome then
				lastHome = key
				if home then
					home:Destroy()
					home = nil
				end
				if awake then
					-- the warm glow of everybody who had the chair before
					home =
						kit.pin(HOME.lat, HOME.lon, GOLD, kit.radius * (if legacy > 0 then 0.028 else 0.022))
				end
			end
			local real = if awake then count else 0
			for index, pin in pins do
				if index > real then
					pin:Destroy()
					pins[index] = nil
				end
			end
			for index, arc in arcs do
				if index > real then
					arc.destroy()
					arcs[index] = nil
				end
			end
			for index = 1, real do
				land(index)
				if not arcs[index] then
					add(index)
				end
			end
			if isMoon(#Company.sites) and real >= #Company.sites - 1 then
				kit.moon()
			end
			if shown ~= real * 1e6 + legacy then
				shown = real * 1e6 + legacy
				glow(real, if awake then legacy else 0)
			end
		end,
	}
end

function Globe.duration(seconds: number): string
	if seconds < 60 then
		return `{math.ceil(seconds)} s`
	elseif seconds < 3600 then
		return `{math.ceil(seconds / 60)} min`
	end
	return `{math.floor(seconds / 3600)} h {math.floor(seconds % 3600 / 60)} min`
end

function Globe.start()
	-- The globe in the office -----------------------------------------------------------------------
	local ball: BasePart? = nil
	local office: Dress? = nil
	local page: FullScreen.Page
	local function dressOffice()
		local state = Store.get()
		if office and state then
			office.set(state.sites, state.legacy, Departments.rank(state) >= 4)
		end
	end
	task.spawn(function()
		local wanted_: Instance? = workspace:FindFirstChild("CompanyGlobe", true)
		while not wanted_ do
			task.wait(2)
			wanted_ = workspace:FindFirstChild("CompanyGlobe", true)
		end
		local model = wanted_ :: Instance
		local found = model:WaitForChild("Ball", 10)
		if not found or not found:IsA("BasePart") then
			return
		end
		ball = found
		local kit = GlobeKit.build(
			model,
			CFrame.new(found.Position) * CFrame.Angles(0, math.pi / 2, 0),
			found.Size.X / 2,
			{ detail = 0.5, sea_part = false }
		)
		office = dress(kit, 60)
		dressOffice()
		local lon = HOME.lon
		kit.spin(kit.look(18, lon))
		while found.Parent do
			local delta = task.wait(1 / 30)
			local camera = workspace.CurrentCamera
			local near = camera ~= nil and (camera.CFrame.Position - found.Position).Magnitude < OFFICE_NEAR
			if near and not UIKit.reducedMotion() then
				lon -= delta * 5
				kit.spin(kit.look(18, lon))
			end
		end
	end)

	-- The stage ----------------------------------------------------------------------------------------
	local stage: Folder? = nil
	local big: Dress? = nil
	local home: { at: CFrame, fov: number, kind: Enum.CameraType }? = nil
	local distance, wanted = FAR, FAR
	local shift = 0 -- to the side, when the moon is in the picture
	local offFrame: RBXScriptConnection? = nil
	local shown = 1 -- the place on the card
	local width, height = 1280, 662
	local playing = 0 -- number of the moment that runs, 0 = none
	local moments = 0
	local ring: Frame? = nil
	local tagLabel: TextLabel? = nil

	local function removeStage()
		if offFrame then
			offFrame:Disconnect()
			offFrame = nil
		end
		if stage then
			stage:Destroy()
			stage = nil
		end
		big = nil
		local camera, before = workspace.CurrentCamera, home
		home = nil
		if camera and before then
			local character = Players.LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				camera.CameraSubject = humanoid
			end
			camera.FieldOfView = before.fov
			camera.CFrame = before.at
			camera.CameraType = Enum.CameraType.Custom
		end
	end
	local function newStage()
		removeStage()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local fov = if camera.CameraType == Enum.CameraType.Scriptable then 70 else camera.FieldOfView
		home = { at = camera.CFrame, fov = fov, kind = camera.CameraType }
		local folder: Folder = Instance.new("Folder")
		folder.Name = "GlobeStage"
		stage = folder
		local function piece(size: Vector3, at: CFrame, color: Color3): BasePart
			local part = Instance.new("Part")
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.CastShadow = false
			part.Material = Enum.Material.Neon
			part.Color = color
			part.Size = size
			part.CFrame = at
			part.Parent = folder
			return part
		end
		-- night all around, and stars
		local night = hex("#070B14")
		piece(Vector3.new(420, 300, 2), STAGE * CFrame.new(0, 0, 70), night)
		for _, side in { -1, 1 } do
			piece(Vector3.new(2, 300, 160), STAGE * CFrame.new(side * 130, 0, 0), night)
			piece(Vector3.new(420, 2, 160), STAGE * CFrame.new(0, side * 90, 0), night)
		end
		local random = Random.new(3)
		for _ = 1, 90 do
			local size = random:NextNumber(0.12, 0.42)
			local at = CFrame.new(random:NextNumber(-84, 84), random:NextNumber(-44, 44), 66)
			local star = piece(Vector3.new(size, size, 0.1), STAGE * at, hex("#C8D8FF"))
			star.Transparency = random:NextNumber(0, 0.6)
		end
		local kit = GlobeKit.build(folder, STAGE, RADIUS)
		local lamp = piece(Vector3.new(0.1, 0.1, 0.1), STAGE * CFrame.new(5, 7, -13), night)
		lamp.Transparency = 1
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Shadows = 40, 1.1, false
		light.Parent = lamp
		big = dress(kit, 140)
		folder.Parent = workspace
		offFrame = RunService.RenderStepped:Connect(function(delta)
			local now = workspace.CurrentCamera
			if not now then
				return
			end
			distance += (wanted - distance) * (1 - math.exp(-delta * 4))
			-- the globe stands between the two panels and between bar and passport
			local free = 2
				* distance
				* math.tan(math.rad(FOV / 2))
				* UIKit.scaleOf(page.gui)
				/ now.ViewportSize.Y
			local x = ((width - RIGHT_W + LEFT_W) / 2 - width / 2 + shift) * free
			local y = (TOP + height - PASSPORT_H - 16 - height) / 2 * free
			now.CameraType = Enum.CameraType.Scriptable
			now.FieldOfView = FOV
			now.CFrame = STAGE
				* CFrame.new(0, y, -distance)
				* CFrame.Angles(0, math.pi, 0)
				* CFrame.new(-x, 0, 0)
			-- the ring around the town on the card
			local mark, words = ring, tagLabel
			local spot = SPOTS[shown]
			if mark and words and mark.Parent then
				local seen = not isMoon(shown) and kit.visible(spot.lat, spot.lon) and playing == 0
				mark.Visible = seen
				if seen then
					local point = now:WorldToViewportPoint(kit.at(spot.lat, spot.lon, RADIUS * 0.01))
					local corner = page.gui.AbsolutePosition
					local inset = game:GetService("GuiService"):GetGuiInset()
					local s = UIKit.scaleOf(page.gui)
					mark.Position = UDim2.fromOffset(
						(point.X - corner.X - inset.X) / s,
						(point.Y - corner.Y - inset.Y) / s
					)
					local wave = if UIKit.reducedMotion() then 0 else math.sin(os.clock() * 4) * 3
					mark.Size = UDim2.fromOffset(34 + wave, 34 + wave)
				end
			end
		end)
	end
	local function look(index: number, seconds: number)
		local dressed = big
		if not dressed then
			return
		end
		local moon = isMoon(index)
		local spot = if moon then HOME else SPOTS[index]
		wanted = if moon then FAR * 1.25 elseif spot.near < 4 then NEAR elseif spot.near < 9 then 20 else FAR
		shift = if moon then -70 else 0
		dressed.kit.turn(
			if spot.near < 9 then spot.lat + 1.5 else spot.lat * 0.92,
			spot.lon,
			if UIKit.reducedMotion() then 0 else seconds
		)
	end

	-- Buying -------------------------------------------------------------------------------------------
	local waiting = -10
	local amount = 1
	local refresh: () -> () = function() end
	local drawCard: () -> () = function() end
	local drawPassport: () -> () = function() end
	local drawCompany: () -> () = function() end
	local function send(action: Types.Action): boolean
		if os.clock() - waiting < PATIENCE then
			return false
		end
		waiting = os.clock()
		Store.send(action)
		return true
	end
	local function buySite()
		local state = Store.get()
		if not page.isOpen() or not state or playing > 0 then
			return
		end
		local site, cost = Game.nextSite(state)
		if not site or not cost then
			return
		end
		local _, index = Company.site(site.id)
		if shown ~= index then
			shown = index
			drawCard()
			drawPassport()
			look(index, 0.7)
			return
		end
		if state.money < cost then
			Bus.fire("Sound", "wrong")
			local card = page.holder:FindFirstChild("Site")
			if card then
				UIKit.shake(card :: GuiObject)
			end
			return
		end
		send({ type = "OpenSite", id = site.id })
	end
	local function browse(step: number)
		if playing > 0 then
			return
		end
		shown = (shown - 1 + step) % #Company.sites + 1
		Bus.fire("Sound", "click")
		drawCard()
		drawPassport()
		look(shown, 0.6)
	end

	-- Left: the company ----------------------------------------------------------------------------------
	local texts: { [string]: TextLabel } = {}
	local buttons: { [string]: TextButton } = {}
	local shownMoney = 0
	local function setText(name: string, words: string)
		local label = texts[name]
		if label and label.Text ~= words then
			label.Text = words
		end
	end
	local function panel(name: string, x: number, y: number, w: number, h: number): Frame
		local old = page.holder:FindFirstChild(name)
		if old then
			old:Destroy()
		end
		return UIKit.panel({
			Name = name,
			BackgroundTransparency = 0.08,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			radius = 18,
			shade = 0.84,
			stroke = colors.white,
			strokeAlpha = 0.86,
			ZIndex = 3,
			Parent = page.holder,
		})
	end
	local function bodyHeight(): number
		return height - TOP - PASSPORT_H - 26
	end

	function drawCompany()
		local state = Store.get()
		if not state then
			return
		end
		local tall = math.min(bodyHeight(), 520)
		local at = panel("Company", 16, TOP, LEFT_W, tall)
		text(at, 18, 10, 300, 22, STRINGS.income, 17, { bold = true, color = colors.grey })
		texts.income =
			text(at, 18, 30, LEFT_W - 30, 46, "", 40, { heavy = true, color = colors.green, name = "Income" })
		-- euros times factor times factor
		local parts = Shop.income(state, workspace:GetServerTimeNow())
		local wide = (LEFT_W - 28 - 4 * 6) / 5
		for i, part in parts do
			local x = 14 + (i - 1) * (wide + 6)
			local cell = box(at, x, 82, wide, 70, colors.ink, { r = 11, name = part.id })
			texts["icon" .. part.id] = nil :: any
			icon(cell, part.icon, wide / 2, 16, 18, if i == 1 then colors.green else colors.white)
			texts[part.id] = text(cell, 0, 27, wide, 22, "", 17, { bold = true, align = "center" })
			text(cell, 0, 47, wide, 18, part.name, 16, { color = colors.muted, align = "center" })
			if i > 1 then
				local times = box(at, x - 3, 117, 14, 14, colors.raised, { c = true, rr = 0.5, z = 3 })
				icon(times, "close", 7, 7, 7, colors.white)
			end
		end
		-- business
		text(at, 18, 162, 120, 30, STRINGS.business, 24, { bold = true })
		for i, count in AMOUNTS do
			local words = if i == #AMOUNTS then STRINGS.most else string.format(STRINGS.many, count)
			UIKit.button({
				Name = "Amount" .. i,
				Position = UDim2.fromOffset(LEFT_W - 14 - (#AMOUNTS + 1 - i) * 62 + 6, 162),
				Size = UDim2.fromOffset(56, 30),
				Text = words,
				TextSize = 18,
				radius = 9,
				kind = if amount == count then "primary" else "quiet",
				Parent = at,
			}, function()
				amount = count
				drawCompany()
				refresh()
			end)
		end
		local step = (tall - 200 - 10) / #BUSINESS
		local high = math.min(step - 6, 62)
		for i, id in BUSINESS do
			local item: Shop.Item? = nil
			for _, one in Shop.items(state) do
				item = if one.id == id then one else item
			end
			if not item then
				continue
			end
			local row = box(
				at,
				14,
				200 + (i - 1) * step,
				LEFT_W - 28,
				high,
				colors.cardSoft,
				{ r = 12, name = "Row" .. id }
			)
			local tile = box(row, 7, high / 2 - 18, 36, 36, colors.redDark, { r = 10 })
			icon(tile, item.icon, 18, 18, 20, colors.white)
			text(row, 52, high / 2 - 22, 176, 22, item.name, 18, { bold = true })
			texts["level" .. id] = text(row, 52, high / 2, 160, 20, "", 17, { color = colors.muted })
			buttons[id] = UIKit.button({
				Name = "Buy" .. id,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -7, 0.5, 0),
				Size = UDim2.fromOffset(116, 38),
				TextSize = 17,
				radius = 10,
				kind = "good",
				Parent = row,
			}, function()
				send({ type = "BuyUpgrade", id = id, count = amount } :: any)
			end)
			buttons[id]:SetAttribute("Last", "")
		end
	end

	-- Right: one place -------------------------------------------------------------------------------------
	function drawCard()
		local state = Store.get()
		if not state then
			return
		end
		local tall = math.min(bodyHeight(), 520)
		local at = panel("Site", width - 16 - RIGHT_W, TOP, RIGHT_W, tall)
		local site = Company.sites[shown]
		local open = shown <= state.sites
		local isNext = shown == state.sites + 1
		texts.wait, texts.price = nil :: any, nil :: any
		buttons.site = nil :: any
		local w = RIGHT_W
		local top = if isNext then STRINGS.next else string.format(STRINGS.number, shown, #Company.sites)
		text(
			at,
			20,
			12,
			220,
			22,
			top,
			17,
			{ bold = true, color = if isNext then colors.yellow else colors.grey }
		)
		local sign = box(at, w - 62, 14, 44, 44, if open then hex("#1C7D50") else colors.cardSoft, { r = 13 })
		icon(
			sign,
			if open then "check" elseif not isNext then "lock" elseif isMoon(shown) then "moon" else "pin",
			22,
			22,
			24,
			if open or isNext then colors.white else colors.grey
		)
		text(at, 20, 34, w - 90, 36, site.name, if #site.name > 17 then 25 else 29, { bold = true })
		local where = if site.town == site.country then site.country else `{site.town}, {site.country}`
		text(at, 20, 68, w - 40, 24, where, 19, { color = colors.muted })
		local joke = if open or isNext then site.joke else STRINGS.secret
		text(at, 20, 102, w - 40, 72, joke, 21, {
			wrap = true,
			color = if open or isNext then colors.white else colors.grey,
		})
		local y = 182
		for i, line in
			{
				{ "globe", string.format(STRINGS.all, Shop.times(Company.SITE_INCOME)) },
				{ "bolt", site.perkText },
			}
		do
			local row = box(at, 14, y + (i - 1) * 42, w - 28, 36, colors.ink, { r = 11 })
			icon(row, line[1], 20, 18, 18, if open then colors.green else colors.yellow)
			text(row, 40, 0, w - 74, 36, line[2], 19, { bold = true })
		end
		if open then
			FullScreen.stamp(at, w / 2, tall - 82, 170, 58, string.upper(STRINGS.open), hex("#3DD68C"), -7)
			return
		elseif not isNext then
			local before = Company.sites[state.sites + 1]
			text(at, 20, tall - 74, w - 40, 52, string.format(STRINGS.laterHint, before.name), 19, {
				color = colors.muted,
				wrap = true,
			})
			return
		end
		text(at, 20, tall - 142, 80, 34, STRINGS.price, 20, { color = colors.muted })
		texts.price = text(at, 90, tall - 146, w - 110, 40, "", 34, {
			heavy = true,
			color = colors.yellow,
			align = "right",
			name = "Price",
		})
		texts.wait = text(at, 20, tall - 108, w - 40, 24, "", 17, { color = colors.muted, name = "Wait" })
		buttons.site = UIKit.button({
			Name = "BuySite",
			Position = UDim2.fromOffset(14, tall - 74),
			Size = UDim2.fromOffset(w - 28, 60),
			Text = STRINGS.buy,
			TextSize = 26,
			radius = 14,
			key = "E",
			Parent = at,
		}, buySite)
	end

	-- Below: the passport ------------------------------------------------------------------------------------
	local slots: { Frame } = {}
	local function stampOf(slot: Frame, index: number, w: number, h: number): Frame
		local site = Company.sites[index]
		local color = if isMoon(index) then hex("#8A6A12") else hex(STAMPS[index % #STAMPS + 1])
		local turn = (index * 37) % 9 - 4
		local round = index % 3 == 0
		local mark = box(slot, w / 2, h / 2, w - 8, h - 8, color, {
			c = true,
			t = 0.88,
			r = if round then h / 2 else 6,
			rot = turn,
			stroke = color,
			sw = 2,
			name = "Stamp",
		})
		text(
			mark,
			0,
			0,
			w - 8,
			h - 8,
			site.town,
			16,
			{ bold = true, color = color, align = "center", cut = true }
		)
		return mark
	end
	function drawPassport()
		local state = Store.get()
		if not state then
			return
		end
		local at = panel("Passport", 16, height - PASSPORT_H - 14, width - 32, PASSPORT_H)
		at.BackgroundColor3 = hex("#5C0A20")
		text(at, 16, 14, 130, 24, STRINGS.passport, 20, { heavy = true, color = hex("#F2CF7A") })
		icon(at, "globe", 36, 62, 34, hex("#F2CF7A"))
		texts.count = text(at, 64, 44, 90, 36, "", 27, { heavy = true, name = "Count" })
		text(at, 16, 90, 150, 22, STRINGS.browse, 16, { color = hex("#D9A5B2") })
		table.clear(slots)
		local x0 = 176
		local wide = (width - 32 - x0 - 12) / 12
		for i in Company.sites do
			local high = (PASSPORT_H - 20) / 2
			local x = x0 + (i - 1) % 12 * wide
			local y = 10 + (i - 1) // 12 * high
			local open = i <= state.sites
			local slot = Instance.new("TextButton")
			slot.Name = "Slot" .. i
			slot.Text = ""
			slot.AutoButtonColor = false
			slot.BackgroundTransparency = 1
			slot.Position = UDim2.fromOffset(x, y)
			slot.Size = UDim2.fromOffset(wide, high)
			slot.Parent = at
			local sheet =
				box(slot, 2, 2, wide - 4, high - 4, if open then hex("#F4EEDF") else hex("#3F0717"), {
					r = 6,
					stroke = if i == shown then colors.yellow else hex("#7C2338"),
					sw = if i == shown then 3 else 1,
				})
			slots[i] = sheet
			if open then
				stampOf(sheet, i, wide - 4, high - 4)
			else
				local isNext = i == state.sites + 1
				text(sheet, 0, 0, wide - 4, high - 4, tostring(i), 20, {
					align = "center",
					bold = isNext,
					color = if isNext then colors.yellow else hex("#96485B"),
				})
			end
			slot.Activated:Connect(function()
				browse(i - shown)
			end)
		end
	end

	-- Numbers that change every second
	function refresh()
		local state = Store.get()
		if not state or not page.isOpen() then
			return
		end
		local parts, base = Shop.income(state, workspace:GetServerTimeNow())
		local income = Game.income(state, workspace:GetServerTimeNow())
		setText("income", string.format(STRINGS.perSecond, UIKit.moneyShort(income)))
		for i, part in parts do
			local words = if i == 1 then string.gsub(UIKit.moneyShort(base), " €", "") else part.text
			setText(part.id, words :: string)
			if texts[part.id] then
				texts[part.id].TextColor3 = if part.id == "Boost" and part.on
					then colors.yellow
					elseif part.on then colors.white
					else colors.grey
			end
		end
		setText("count", string.format(STRINGS.count, state.sites, #Company.sites))
		local wallet = texts.money
		if wallet then
			if shownMoney ~= state.money then
				UIKit.count(wallet, shownMoney, state.money, 0.5, UIKit.moneyShort)
			end
			shownMoney = state.money
		end
		for _, item in Shop.items(state) do
			local button = buttons[item.id]
			if not button or not button.Parent then
				continue
			end
			setText("level" .. item.id, string.format(STRINGS.level, item.level, item.now))
			local levels, sum = Game.bulk(state, item.id, amount)
			if levels == 0 and item.cost then
				levels, sum = 1, item.cost
			end
			local words = if item.cost
				then string.format(STRINGS.buyLevels, levels, UIKit.moneyShort(sum))
				else STRINGS.full
			local key = `{words} {item.canBuy}`
			if button:GetAttribute("Last") ~= key then
				button:SetAttribute("Last", key)
				button.Text = words
				UIKit.setEnabled(button, item.canBuy)
			end
		end
		local _, cost = Game.nextSite(state)
		local label: TextLabel? = texts.wait
		if cost and label then
			setText("price", UIKit.moneyShort(cost))
			local missing = cost - state.money
			local seconds = if income > 0 then missing / income else math.huge
			setText(
				"wait",
				if missing <= 0
					then STRINGS.ready
					elseif income <= 0 then STRINGS.noIncome
					elseif seconds > 100 * 3600 then STRINGS.forever
					else string.format(STRINGS.wait, Globe.duration(seconds))
			)
			label.TextColor3 = if missing <= 0 then colors.green else colors.muted
			local button = buttons.site
			if button then
				local kind = if missing <= 0 then "primary" else "quiet"
				if button:GetAttribute("Kind") ~= kind then
					button:SetAttribute("Kind", kind)
					UIKit.setEnabled(button, true)
				end
			end
		end
	end

	-- The moment of a new place --------------------------------------------------------------------------------
	local function celebrate(index: number)
		moments += 1
		local mine, run = moments, page.run()
		playing = mine
		local function on(): boolean
			return playing == mine and page.run() == run and big ~= nil
		end
		local dressed = big :: Dress
		local kit = dressed.kit
		local state = Store.get() :: State
		local moon = isMoon(index)
		local calm = UIKit.reducedMotion()
		dressed.set(index - 1, state.legacy, true)
		shown = index
		drawCard()
		local spot = SPOTS[index]
		local arc = dressed.add(index)
		arc.show(0)
		if moon then
			kit.moon()
		end
		look(index, if moon then 0.8 else 1.1)
		Bus.fire("Sound", "fly")
		local long = if calm then 0 elseif moon then 2.2 else 1.15
		local time = 0
		while on() and time < long do
			time += task.wait()
			local share = math.clamp(time / long, 0, 1)
			arc.show(share * share * (3 - 2 * share))
		end
		if not on() then
			return
		end
		arc.show(1)
		-- the pin comes down from above
		local pin = dressed.land(index)
		if pin and not calm then
			local rest = pin:GetPivot()
			local up = (rest.Position - kit.center).Unit
			local fall = 0
			while on() and fall < 0.22 do
				fall += task.wait()
				local left = 1 - math.clamp(fall / 0.22, 0, 1) ^ 2
				pin:PivotTo(rest + up * left * RADIUS * 0.35)
			end
			if pin.Parent then
				pin:PivotTo(rest)
			end
		end
		if not on() then
			return
		end
		Bus.fire("Sound", "plug")
		arc.pulse()
		dressed.set(index, state.legacy, true)
		local middle = (width - RIGHT_W + LEFT_W) / 2
		local deck = page.holder
		local camera = workspace.CurrentCamera
		local target = if moon
			then (kit.moon().PrimaryPart :: BasePart).Position
			else kit.at(spot.lat, spot.lon)
		local point = if camera then camera:WorldToViewportPoint(target) else Vector3.zero
		local inset = game:GetService("GuiService"):GetGuiInset()
		local s = UIKit.scaleOf(page.gui)
		local px = (point.X - page.gui.AbsolutePosition.X - inset.X) / s
		local py = (point.Y - page.gui.AbsolutePosition.Y - inset.Y) / s
		UIKit.burst(deck, px, py, { count = 26, colors = PARTY, speed = 260, life = 0.9, z = 8 })
		-- the stamp in the passport
		drawPassport()
		drawCompany()
		refresh()
		local slot = slots[index]
		local mark = slot and slot:FindFirstChild("Stamp")
		if mark and mark:IsA("Frame") then
			FullScreen.slam(mark, function()
				Bus.fire("Sound", "stamp")
			end)
		end
		local site = Company.sites[index]
		local banner = UIKit.panel({
			Name = "Opened",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(middle, if moon then height - PASSPORT_H - 142 else TOP + 14),
			Size = UDim2.fromOffset(if moon then 560 else 470, if moon then 112 else 84),
			radius = 20,
			shadow = 20,
			stroke = colors.yellow,
			ZIndex = 9,
			Parent = deck,
		})
		local wide = if moon then 560 else 470
		local title = if moon then STRINGS.moon else string.format(STRINGS.opened, site.name)
		text(
			banner,
			0,
			10,
			wide,
			if moon then 48 else 38,
			title,
			if moon then 42 else 31,
			{ heavy = true, align = "center" }
		)
		if moon then
			local words =
				text(banner, 24, 58, wide - 48, 48, STRINGS.moonHint, 19, { align = "center", wrap = true })
			words.TextColor3 = colors.yellow
		else
			local words =
				string.format(STRINGS.openedCount, index, #Company.sites, Shop.times(Company.SITE_INCOME))
			text(banner, 0, 48, wide, 26, words, 20, { align = "center", color = colors.yellow })
		end
		local pop = Instance.new("UIScale")
		pop.Scale = if calm then 1 else 0.6
		pop.Parent = banner
		UIKit.tween(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		Bus.fire("Sound", if moon then "promotion" else "done")
		local random = Random.new(index)
		for i = 1, if moon then 11 else 4 do
			task.wait(if moon then 0.36 else 0.28)
			if not on() then
				banner:Destroy()
				return
			end
			if i % 2 == 1 then
				Bus.fire("Sound", "rocket")
			end
			UIKit.burst(deck, middle + random:NextNumber(-230, 230), TOP + random:NextNumber(110, 250), {
				count = if moon then 34 else 22,
				colors = PARTY,
				speed = 300,
				life = 1.3,
				gravity = 260,
				z = 8,
			})
		end
		if moon then
			Bus.fire("Sound", "cheer")
		end
		task.wait(if moon then 1.6 else 0.5)
		banner:Destroy()
		if not on() then
			return
		end
		playing = 0
		local now = Store.get() :: State
		if now.sites < #Company.sites then
			shown = now.sites + 1
			look(shown, 1)
		end
		drawCard()
		drawPassport()
		refresh()
	end

	-- Open and close ---------------------------------------------------------------------------------------------
	local curtain: Frame? = nil
	page = FullScreen.new("Globe", 45, {
		draw = function(w, h)
			width, height = w, h
			local at = page.holder
			table.clear(texts)
			table.clear(buttons)
			local bar = UIKit.topBar(at, {
				title = STRINGS.title,
				hint = STRINGS.hint,
				leave = STRINGS.leave,
				name = "Leave",
				onLeave = function()
					page.close()
				end,
			}).bar
			local purse = box(bar, w - 32 - 164 - 226, 12, 214, 48, colors.ink, { r = 14 })
			icon(purse, "coin", 28, 24, 26, colors.yellow)
			texts.money = text(purse, 52, 0, 158, 48, "", 26, { bold = true, name = "Wallet" })
			local state = Store.get()
			shownMoney = if state then state.money else 0
			texts.money.Text = UIKit.moneyShort(shownMoney)
			local mark = box(at, 0, 0, 34, 34, colors.white, {
				c = true,
				t = 1,
				rr = 0.5,
				stroke = colors.white,
				sw = 3,
				name = "Ring",
			})
			ring = mark
			tagLabel = text(mark, 0, 0, 0, 0, "", 16)
			drawCompany()
			drawCard()
			drawPassport()
			refresh()
			local cover =
				box(at, -300, -300, w + 600, h + 600, hex("#070B14"), { t = 1, z = 30, name = "Curtain" })
			curtain = cover
		end,
		closed = function()
			playing = 0
			removeStage()
		end,
		key = function(key)
			if key == Enum.KeyCode.E or key == Enum.KeyCode.Return then
				buySite()
			elseif key == Enum.KeyCode.Right or key == Enum.KeyCode.D then
				browse(1)
			elseif key == Enum.KeyCode.Left or key == Enum.KeyCode.A then
				browse(-1)
			elseif key == Enum.KeyCode.Down or key == Enum.KeyCode.S then
				browse(12)
			elseif key == Enum.KeyCode.Up or key == Enum.KeyCode.W then
				browse(-12)
			end
		end,
	})
	page.dim.BackgroundTransparency = 1

	Bus.on("OpenGlobe", function()
		local state = Store.get()
		if not state or Departments.rank(state) < 4 then
			return
		end
		shown = math.min(state.sites + 1, #Company.sites)
		if not page.open() then
			return
		end
		local run = page.run()
		Bus.fire("Sound", "fly")
		-- first into the globe of the office, then out of it on the big stage
		local camera = workspace.CurrentCamera
		local near = ball
		local cover = curtain
		local before = if camera then { at = camera.CFrame, fov = camera.FieldOfView } else nil
		if camera and near and cover and not UIKit.reducedMotion() then
			local from = camera.CFrame.Position
			if (from - near.Position).Magnitude < 80 then
				camera.CameraType = Enum.CameraType.Scriptable
				local goal = CFrame.lookAt(
					near.Position + (from - near.Position).Unit * near.Size.X * 0.62,
					near.Position
				)
				UIKit.tween(camera, 0.42, { CFrame = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				UIKit.tween(
					cover,
					0.42,
					{ BackgroundTransparency = 0 },
					Enum.EasingStyle.Quint,
					Enum.EasingDirection.In
				)
				task.wait(0.44)
			end
		end
		if page.run() ~= run then
			-- closed in the middle of the flight
			if camera and before and home == nil then
				camera.CFrame, camera.FieldOfView = before.at, before.fov
				camera.CameraType = Enum.CameraType.Custom
			end
			return
		end
		newStage()
		if home and before then
			home.at, home.fov = before.at, before.fov
		end
		local dressed = big
		local fresh = Store.get() :: State
		if dressed then
			dressed.set(fresh.sites, fresh.legacy, true)
			dressed.kit.turn(20, HOME.lon - 70)
			distance = if UIKit.reducedMotion() then FAR else FAR * 1.9
			look(shown, 1.3)
		end
		if cover then
			UIKit.tween(cover, 0.4, { BackgroundTransparency = 1 })
		end
	end)

	Store.subscribe(function(state, effects)
		if not page.isOpen() then
			dressOffice()
			return
		end
		if Departments.rank(state) < 4 then
			page.close()
			return
		end
		for _, effect in effects do
			if effect.type == "SiteOpened" then
				waiting = -10
				local _, index = Company.site(effect.id)
				if big and index > 0 then
					task.spawn(celebrate, index)
				end
			elseif effect.type == "UpgradeBought" then
				waiting = -10
				local row = page.holder:FindFirstChild("Row" .. effect.id, true)
				if row and row:IsA("Frame") then
					row.BackgroundColor3 = colors.green
					UIKit.tween(row, 0.5, { BackgroundColor3 = colors.cardSoft })
					UIKit.burst(row, 26, row.Size.Y.Offset / 2, {
						count = 12,
						colors = { colors.green, colors.white },
						speed = 200,
					})
				end
			elseif effect.type == "NotEnough" then
				waiting = -10
			end
		end
		refresh()
		dressOffice()
	end)
end

return Globe
