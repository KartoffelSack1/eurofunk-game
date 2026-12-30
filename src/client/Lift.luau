--!strict
-- The lift: a steel panel with the building directory. Bus "OpenLift" opens it, a number key or a click travels.
-- Doors close -> TravelTo -> the state has the new place -> the camera looks into the floor -> doors open.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Bus = require(script.Parent:WaitForChild("Bus"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Shop = require(Shared:WaitForChild("Shop"))

local STRINGS = {
	title = "Where to?",
	hint = "Press a number or click a floor.",
	leave = "Stay",
	here = "You are here",
	goal = "Your goal",
	goalHere = "Goal is here",
	plate = "Max. 8 people, or 1 server rack and 1 person who pushes.",
	already = "You are already here. That was the fastest ride of the day.",
	refused = "The lift changed its mind. Please try again.",
	slow = "No answer from the lift. Please try again.",
	broken = "The lift needs a break. Please try again.",
}
local WIDTH = 1000
local HEADER, FOOTER, GAP = 104, 56, 6
local ROOF = 46 -- the sign on the roof of a building
local ROW_MIN, ROW_MAX = 104, 148
-- the buildings stand side by side; each one has its colour
local BUILDINGS: { [string]: Color3 } =
	{ EF1 = Color3.fromHex("#E4003B"), EF2 = Color3.fromHex("#4F8FD0"), EF8 = Color3.fromHex("#F0832B") }
local RIDE = 0.8 -- seconds behind closed doors, at least
local DOOR = 0.4
local PATIENCE = 5 -- seconds without an answer
local REFUSED = 1.2 -- seconds after an answer that did not move the player
local ARRIVE = 1.5 -- seconds for the character to follow the state

local colors = UIKit.colors
local box = UIKit.box
local hex = Color3.fromHex
local INK = hex("#23282E")
local LED = hex("#FF3B5F")

local Lift = {}

-- Brushed steel: a gradient with several bands and fine scratches.
local function steel(parent: Instance, w: number, h: number, radius: number, z: number?): Frame
	local frame = box(parent, 0, 0, w, h, colors.white, { r = radius, z = z, clip = true })
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 78
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("#D9DDE2")),
		ColorSequenceKeypoint.new(0.22, hex("#B4BAC1")),
		ColorSequenceKeypoint.new(0.42, hex("#CDD2D7")),
		ColorSequenceKeypoint.new(0.7, hex("#9FA6AE")),
		ColorSequenceKeypoint.new(1, hex("#858C95")),
	})
	gradient.Parent = frame
	return frame
end

local function scratch(at: Frame, w: number, h: number, count: number)
	local random = Random.new(7)
	for i = 1, count do
		local wide = w * random:NextNumber(0.25, 0.7)
		box(
			at,
			random:NextNumber(12, w - wide - 12),
			12 + (h - 24) * (i - 0.5) / count,
			wide,
			1,
			if i % 2 == 0 then colors.white else colors.black,
			{ t = if i % 2 == 0 then 0.72 else 0.93 }
		)
	end
end

local function screw(parent: Instance, x: number, y: number, turn: number)
	local head = box(parent, x, y, 16, 16, hex("#EEF1F4"), { c = true, rr = 0.5, to = hex("#7E858E"), z = 3 })
	box(head, 8, 8, 11, 2, hex("#4A515A"), { c = true, rot = turn })
	box(head, 8, 8, 2, 11, hex("#4A515A"), { c = true, rot = turn })
end

type Display = { show: (text: string, direction: number, about: string) -> (), blink: (t: number) -> () }
-- Red numbers on black glass, with the arrow of the direction.
local function ledDisplay(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	still: boolean?
): Display
	local glass = box(parent, x, y, w, h, hex("#17080D"), {
		r = 14,
		to = hex("#0A0406"),
		stroke = hex("#5D646D"),
		sw = 2,
		z = 4,
		name = "Display",
	})
	local size = h * 0.72
	local arrow = box(glass, 0, 0, 72, h, colors.white, { t = 1 })
	local up = UIKit.icon("up", { color = LED, Parent = arrow })
	local down = UIKit.icon("down", { color = LED, Parent = arrow })
	for _, icon in { up, down } do
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromOffset(h * 0.36, h * 0.36)
	end
	local number = UIKit.label({
		Name = "Number",
		Position = UDim2.fromOffset(60, 0),
		Size = UDim2.fromOffset(size, h),
		TextColor3 = LED,
		TextSize = size,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		heavy = true,
		Parent = glass,
	})
	local label = UIKit.label({
		Name = "About",
		Position = UDim2.fromOffset(72 + size, 0),
		Size = UDim2.new(1, -size - 80, 1, 0),
		TextColor3 = hex("#FFB3C1"),
		TextSize = 20,
		bold = true,
		Parent = glass,
	})
	-- the glass shines a little
	box(glass, 3, 3, w - 6, h * 0.4, colors.white, { r = 12, fade = { 0.9, 1 }, z = 3 })
	local moving = 0
	return {
		show = function(text, direction, about)
			number.Text, label.Text = text, about
			moving = direction
			up.Visible, down.Visible = direction > 0, direction < 0
			up.Position, down.Position = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			-- without an arrow the number stands where the arrow was
			local left = if direction == 0 and still then 12 else 64
			number.Position = UDim2.fromOffset(left, 0)
			label.Position = UDim2.fromOffset(left + size + 12, 0)
		end,
		blink = function(t)
			-- the arrow runs through its window
			local at = 0.5 - moving * ((t * 2.2) % 1 - 0.5) * 0.7
			up.Position, down.Position = UDim2.fromScale(0.5, at), UDim2.fromScale(0.5, at)
		end,
	}
end

-- The way into the floor from where the lift lets people out.
local function spawnOf(place: string): BasePart?
	for _, anchor in CollectionService:GetTagged("Spawn") do
		if anchor:IsA("BasePart") and anchor:GetAttribute("Id") == place then
			return anchor
		end
	end
	return nil
end

local function lookInto(place: string)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if not camera or not root or not root:IsA("BasePart") then
		return
	end
	local spawnPart = spawnOf(place)
	local ahead = (if spawnPart then spawnPart.CFrame else root.CFrame).LookVector
	local eyes = root.Position + Vector3.new(0, 2.5, 0)
	camera.CameraType = Enum.CameraType.Custom
	camera.CFrame = CFrame.lookAt(eyes - ahead * 10 + Vector3.new(0, 2.5, 0), eyes + ahead * 6)
end

function Lift.start()
	local gui = UIKit.screen("Lift", 45)
	gui.Enabled = false
	local dim = UIKit.dim(gui)
	local isOpen, riding = false, false
	local run = 0
	local panel: Frame? = nil
	local floors: { Shop.Floor } = {}
	local rowOf: { [number]: TextButton } = {}
	local say: (text: string, bad: boolean) -> () = function() end
	local offEscape: (() -> ())? = nil
	local screenHeight = 662
	local choose: (number: number) -> ()

	-- Doors. They reach past the safe area, so nothing of the world is left at the edges.
	local cabin = box(gui, 0, 0, 0, 0, colors.black, { t = 1, z = 30, clip = true, name = "Doors" })
	cabin.Position = UDim2.fromOffset(-300, -300)
	cabin.Size = UDim2.new(1, 600, 1, 600)
	cabin.Active = true
	cabin.Visible = false
	local fade = box(cabin, 0, 0, 0, 0, hex("#15181C"), { t = 1, z = 1, name = "Fade" })
	fade.Size = UDim2.fromScale(1, 1)
	local leaves: { Frame } = {}
	for i, side in { -1, 1 } do
		local leaf = box(cabin, 0, 0, 0, 0, colors.white, { z = 2, name = "Leaf" .. i })
		leaf.Size = UDim2.new(0.5, 0, 1, 0)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 0
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, hex(if side < 0 then "#7C838C" else "#A9AFB7")),
			ColorSequenceKeypoint.new(0.3, hex("#C6CBD1")),
			ColorSequenceKeypoint.new(0.55, hex("#A4ABB3")),
			ColorSequenceKeypoint.new(0.8, hex("#D3D7DC")),
			ColorSequenceKeypoint.new(1, hex(if side < 0 then "#A9AFB7" else "#7C838C")),
		})
		gradient.Parent = leaf
		local random = Random.new(20 + i)
		for line = 1, 46 do
			local streak = box(leaf, 0, 0, 1, 0, if line % 2 == 0 then colors.white else colors.black, {
				t = if line % 2 == 0 then 0.72 else 0.94,
			})
			streak.Position = UDim2.fromScale(line / 47, random:NextNumber(0, 0.4))
			streak.Size = UDim2.new(0, 1, random:NextNumber(0.3, 0.6), 0)
		end
		-- the two red lines of the glass walls run across the doors
		for index, y in { 60, 84 } do
			local stripe = box(leaf, 0, 0, 0, 0, colors.red, { z = 2, to = colors.redDark })
			stripe.Position = UDim2.new(0, 0, 0.5, y)
			stripe.Size = UDim2.new(1, 0, 0, if index == 1 then 14 else 4)
		end
		local seam = box(leaf, 0, 0, 0, 0, colors.black, { z = 3, fade = { 0.35, 0.35 } })
		seam.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0)
		seam.Position = UDim2.fromScale(if side < 0 then 1 else 0, 0)
		seam.Size = UDim2.new(0, 3, 1, 0)
		local shade = box(leaf, 0, 0, 0, 0, colors.black, {
			z = 3,
			dir = 0,
			fade = if side < 0 then { 1, 0.78 } else { 0.78, 1 },
		})
		shade.AnchorPoint = seam.AnchorPoint
		shade.Position = seam.Position
		shade.Size = UDim2.new(0, 60, 1, 0)
		leaves[i] = leaf
	end
	-- light of the floors that pass by, seen through the gap
	local gap = box(cabin, 0, 0, 0, 0, hex("#0B0D10"), { z = 4, clip = true })
	gap.AnchorPoint = Vector2.new(0.5, 0)
	gap.Position = UDim2.fromScale(0.5, 0)
	gap.Size = UDim2.new(0, 6, 1, 0)
	local lights: { Frame } = {}
	for i = 1, 3 do
		local light = box(gap, 0, 0, 6, 0, hex("#FFF1CF"), { to = hex("#FFD98A") })
		light.Size = UDim2.new(1, 0, 0.12, 0)
		lights[i] = light
	end
	local sign = box(cabin, 0, 0, 340, 104, colors.white, { t = 1, z = 6, c = true })
	sign.Position = UDim2.new(0.5, 0, 0.5, -170)
	box(sign, -12, -12, 364, 128, hex("#E4E7EB"), { r = 22, to = hex("#7E858E"), z = 1 })
	box(sign, -9, -9, 358, 122, hex("#A9AFB7"), { r = 20, to = hex("#C6CBD1"), z = 2 })
	local travelDisplay = ledDisplay(sign, 0, 0, 340, 104)

	local function setDoors(closed: number) -- 0 = open, 1 = closed
		leaves[1].Position = UDim2.fromScale((closed - 1) / 2, 0)
		leaves[2].Position = UDim2.fromScale(1 - closed / 2, 0)
	end
	-- Waits until the doors are where they should be. False when the ride was cut off.
	local function moveDoors(close: boolean, mine: number): boolean
		local calm = UIKit.reducedMotion()
		cabin.Visible = true
		for _, leaf in leaves do
			leaf.Visible = not calm
		end
		if close then
			gap.Visible, sign.Visible = false, false
		elseif not calm then
			gap.Visible = false
		end
		if calm then
			-- a tween of its own: UIKit.tween would jump
			fade.Visible = true
			fade.BackgroundTransparency = if close then 1 else 0
			sign.Visible = false
			TweenService
				:Create(fade, TweenInfo.new(0.25), { BackgroundTransparency = if close then 0 else 1 })
				:Play()
			task.wait(0.27)
		else
			fade.Visible = false
			Bus.fire("Sound", "door")
			setDoors(if close then 0 else 1)
			local info = TweenInfo.new(
				DOOR,
				if close then Enum.EasingStyle.Quad else Enum.EasingStyle.Cubic,
				Enum.EasingDirection.InOut
			)
			if not close then
				-- the sign goes up with the wall above the door
				UIKit.tween(sign, DOOR * 0.8, { Position = UDim2.new(0.5, 0, 0, 140) })
			end
			for i, leaf in leaves do
				local x = if close then (i - 1) / 2 else (if i == 1 then -0.5 else 1)
				TweenService:Create(leaf, info, { Position = UDim2.fromScale(x, 0) }):Play()
			end
			task.wait(DOOR + 0.02)
		end
		if run ~= mine then
			return false
		end
		if close then
			setDoors(1)
			sign.Position = UDim2.new(0.5, 0, 0.5, -170)
			sign.Visible = true
			gap.Visible = not calm
		else
			cabin.Visible = false
		end
		return true
	end

	-- Panel --------------------------------------------------------------------------------------
	local function chipWidth(text: string): number
		return math.floor(#text * 7.9 + 42)
	end
	-- One floor of a building: key, floor and name, below that what is there or why it is closed
	local function drawFloor(holder: Frame, floor: Shop.Floor, y: number, wide: number, height: number)
		local accent = BUILDINGS[floor.place.building] or colors.grey
		local row = UIKit.button({
			Name = "Floor" .. floor.number,
			BackgroundColor3 = colors.card,
			BackgroundTransparency = if floor.open then 0 else 0.45,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(wide, height),
			kind = "ghost",
			radius = 10,
			Parent = holder,
		}, function()
			choose(floor.number)
		end)
		rowOf[floor.number] = row
		if floor.goal or floor.here then
			box(row, 2, 2, wide - 4, height - 4, colors.white, {
				t = 1,
				r = 9,
				z = 2,
				stroke = if floor.goal then colors.red else colors.white,
				sw = 2,
			})
		end
		-- the round key
		local rim = box(row, 38, 42, 52, 52, hex("#F2F4F6"), {
			c = true,
			rr = 0.5,
			to = hex("#747B84"),
			z = 2,
			name = "Rim",
		})
		local glow = if floor.goal
			then colors.red
			elseif floor.here then colors.white
			elseif floor.open then accent
			else hex("#3A414A")
		box(rim, 26, 26, 46, 46, glow, { c = true, rr = 0.5, name = "Glow" })
		local face = box(rim, 26, 26, 38, 38, hex("#D7DBE0"), {
			c = true,
			rr = 0.5,
			to = hex("#A3AAB2"),
			z = 2,
		})
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = tostring(floor.number),
			TextColor3 = INK,
			TextSize = 28,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center,
			heavy = true,
			Parent = face,
		})
		local function text(x: number, top: number, tall: number, size: number, words: string, color: Color3)
			return UIKit.label({
				Position = UDim2.fromOffset(x, top),
				Size = UDim2.fromOffset(wide - x - 10, tall),
				Text = words,
				TextColor3 = color,
				TextSize = size,
				TextYAlignment = Enum.TextYAlignment.Top,
				Parent = row,
			})
		end
		text(74, 10, 22, 18, floor.place.floor, if floor.open then colors.muted else colors.grey)
		local name = text(74, 30, 48, 21, floor.place.name, if floor.open then colors.white else colors.muted)
		name.FontFace = UIKit.fontBold
		name.LineHeight = 0.95

		local reason = floor.reason
		if reason then
			UIKit.icon("lock", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromOffset(wide - 12, 12),
				Size = UDim2.fromOffset(18, 18),
				color = colors.grey,
				Parent = row,
			})
			local why = text(14, height - 28, 24, 18, reason, colors.muted)
			why.TextWrapped = false
			why.TextTruncate = Enum.TextTruncate.AtEnd
			return
		end
		local status = if floor.goal and floor.here
			then STRINGS.goalHere
			elseif floor.goal then STRINGS.goal
			elseif floor.here then STRINGS.here
			else nil
		if status then
			local w = #status * 7 + (if floor.goal then 42 else 22)
			local pill = box(
				row,
				wide - 10 - w,
				9,
				w,
				23,
				if floor.goal then colors.red else colors.white,
				{ r = 11, z = 3, name = "Status" }
			)
			if floor.goal then
				UIKit.icon("pin", {
					Position = UDim2.fromOffset(9, 4),
					Size = UDim2.fromOffset(15, 15),
					Parent = pill,
				})
			end
			UIKit.label({
				Position = UDim2.fromOffset(if floor.goal then 27 else 0, 0),
				Size = UDim2.new(1, if floor.goal then -34 else 0, 1, 0),
				Text = status,
				TextColor3 = if floor.goal then colors.white else INK,
				TextSize = 17,
				TextWrapped = false,
				TextXAlignment = Enum.TextXAlignment.Center,
				bold = true,
				Parent = pill,
			})
		end
		if #floor.depts == 0 then
			local info = text(14, height - 28, 24, 18, floor.place.info, colors.muted)
			info.TextWrapped = false
			info.TextTruncate = Enum.TextTruncate.AtEnd
			return
		end
		-- the departments on this floor: a tick when the exam is done
		local left = 12
		for _, dept in floor.depts do
			local w = chipWidth(dept.name)
			if left + w > wide - 8 then
				break
			end
			local chip = box(row, left, height - 33, w, 24, colors.raised, { r = 12, z = 2 })
			local mark = if dept.passed then "check" elseif dept.current then "arrow" else "lock"
			UIKit.icon(mark, {
				Position = UDim2.fromOffset(9, 6),
				Size = UDim2.fromOffset(12, 12),
				color = if dept.passed
					then colors.green
					elseif dept.current then colors.white
					else colors.grey,
				Parent = chip,
			})
			UIKit.label({
				Position = UDim2.fromOffset(27, 0),
				Size = UDim2.new(1, -30, 1, 0),
				Text = dept.name,
				TextSize = 18,
				TextWrapped = false,
				Parent = chip,
			})
			left += w + 6
		end
	end

	local function drawPanel()
		if panel then
			panel:Destroy()
		end
		table.clear(rowOf)
		-- the houses in the order of the list, their floors from below
		local houses: { { name: string, floors: { Shop.Floor } } } = {}
		local count = 1
		for _, floor in floors do
			local house = houses[#houses]
			if house == nil or house.name ~= floor.place.building then
				house = { name = floor.place.building, floors = {} }
				table.insert(houses, house)
			end
			table.insert(house.floors, floor)
			count = math.max(count, #house.floors)
		end
		local free = screenHeight - 24 - HEADER - FOOTER - ROOF - 26
		local height = math.clamp(math.floor(free / count) - GAP, ROW_MIN, ROW_MAX)
		local listHeight = count * (height + GAP) + ROOF + 26
		local tall = HEADER + listHeight + FOOTER
		local root = UIKit.panel({
			Name = "Panel",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Active = true,
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(WIDTH, tall),
			ZIndex = 2,
			radius = 24,
			shadow = 40,
			Parent = gui,
		})
		panel = root
		steel(root, WIDTH, tall, 24, 1)
		box(
			root,
			2,
			2,
			WIDTH - 4,
			tall - 4,
			colors.white,
			{ t = 1, r = 22, stroke = colors.white, st = 0.55 }
		)
		scratch(box(root, 0, 0, WIDTH, tall, colors.white, { t = 1 }), WIDTH, tall, math.floor(tall / 9))
		for i, at in { { 20, 20 }, { WIDTH - 20, 20 }, { 20, tall - 20 }, { WIDTH - 20, tall - 20 } } do
			screw(root, at[1], at[2], i * 25)
		end
		local here: Shop.Floor? = nil
		for _, floor in floors do
			here = if floor.here then floor else here
		end
		ledDisplay(root, 40, 18, 220, 70, true).show(
			if here then tostring(here.number) else "-",
			0,
			if here then `{here.place.building}\n{here.place.floor}` else ""
		)
		UIKit.label({
			Position = UDim2.fromOffset(284, 18),
			Size = UDim2.fromOffset(400, 40),
			Text = STRINGS.title,
			TextColor3 = INK,
			TextSize = 36,
			TextWrapped = false,
			ZIndex = 3,
			bold = true,
			Parent = root,
		})
		UIKit.label({
			Position = UDim2.fromOffset(284, 56),
			Size = UDim2.fromOffset(400, 26),
			Text = STRINGS.hint,
			TextColor3 = INK,
			TextSize = 21,
			TextWrapped = false,
			ZIndex = 3,
			Parent = root,
		})
		local leave = UIKit.button({
			Name = "Leave",
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = colors.card,
			Position = UDim2.fromOffset(WIDTH - 40, 28),
			Size = UDim2.fromOffset(128, 48),
			Text = STRINGS.leave,
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 3,
			kind = "ghost",
			key = "Q",
			Parent = root,
		}, function()
			Lift.close()
		end)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 20)
		pad.Parent = leave
		local glass = box(root, 24, HEADER, WIDTH - 48, listHeight, hex("#0E1115"), {
			r = 18,
			z = 3,
			stroke = hex("#5D646D"),
			sw = 2,
			name = "Directory",
		})
		-- evening sky behind the houses, a street under them
		local inner = WIDTH - 48
		box(glass, 2, 2, inner - 4, listHeight - 4, hex("#1B2430"), { r = 16, to = hex("#0E1115") })
		local stars = Random.new(12)
		for _ = 1, 34 do
			local size = stars:NextInteger(1, 3)
			box(
				glass,
				stars:NextNumber(20, inner - 20),
				stars:NextNumber(10, listHeight * 0.5),
				size,
				size,
				colors.white,
				{ rr = 0.5, t = stars:NextNumber(0.3, 0.75) }
			)
		end
		box(glass, 16, listHeight - 14, inner - 32, 4, hex("#3A414A"), { r = 2 })
		local wide = (inner - 32 - (#houses - 1) * 14) / math.max(#houses, 1)
		for index, house in houses do
			local accent = BUILDINGS[house.name] or colors.grey
			local tallHouse = #house.floors * (height + GAP) - GAP
			local x, top = 16 + (index - 1) * (wide + 14), listHeight - 16 - tallHouse
			local holder =
				box(glass, x, top, wide, tallHouse, colors.white, { t = 1, z = 3, name = house.name })
			-- the highest floor on top
			for level, floor in house.floors do
				drawFloor(holder, floor, (#house.floors - level) * (height + GAP), wide, height)
			end
			-- roof with the name of the house
			box(glass, x, top - 9, wide, 5, accent, { r = 2, z = 3 })
			local shield = box(glass, x + 12, top - ROOF + 5, 72, 32, accent, { r = 7, z = 4 })
			box(glass, x + 24, top - 12, 4, 8, accent, { z = 3 })
			box(glass, x + 68, top - 12, 4, 8, accent, { z = 3 })
			UIKit.label({
				Size = UDim2.fromScale(1, 1),
				Text = house.name,
				TextColor3 = colors.white,
				TextSize = 24,
				TextWrapped = false,
				TextXAlignment = Enum.TextXAlignment.Center,
				heavy = true,
				Parent = shield,
			})
			-- an aerial with a red light, as on every house of a radio company
			box(glass, x + wide - 24, top - 34, 3, 26, hex("#7E858E"), { z = 3 })
			box(glass, x + wide - 22.5, top - 27, 18, 2, hex("#7E858E"), { c = true, z = 3 })
			box(glass, x + wide - 22.5, top - 35, 7, 7, LED, { c = true, rr = 0.5, z = 4 })
		end
		local plate = UIKit.label({
			Name = "Plate",
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 0, 1, -13),
			Size = UDim2.fromOffset(WIDTH - 120, 30),
			Text = STRINGS.plate,
			TextColor3 = INK,
			TextSize = 20,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 3,
			radius = 15,
			Parent = root,
		})
		say = function(text, bad)
			plate.Text = text
			plate.TextColor3 = if bad then colors.white else INK
			plate.BackgroundColor3 = colors.redDark
			plate.BackgroundTransparency = if bad then 0 else 1
			plate.FontFace = if bad then UIKit.fontBold else UIKit.font
		end
	end

	-- Open and close -----------------------------------------------------------------------------
	-- Gives everything back at once. Safe to call at any time.
	local function shut()
		run += 1
		isOpen, riding = false, false
		gui.Enabled = false
		cabin.Visible = false
		dim.Visible = true
		if panel then
			panel:Destroy()
			panel = nil
		end
		if offEscape then
			offEscape()
			offEscape = nil
		end
		UIKit.holdStill("Lift", false)
		UIKit.setBusy("Lift", false)
	end
	function Lift.close()
		if isOpen and not riding then
			shut()
		end
	end
	dim.Activated:Connect(function()
		Lift.close()
	end)

	local function open()
		local state = Store.get()
		if isOpen or state == nil or UIKit.isBusy() then
			return
		end
		isOpen = true
		run += 1
		floors = Shop.floors(state)
		UIKit.setBusy("Lift", true)
		UIKit.holdStill("Lift", true)
		offEscape = UIKit.onEscape(function()
			Lift.close()
		end)
		dim.Visible = true
		gui.Enabled = true
		drawPanel()
		local root = panel :: Frame
		root.Position = UDim2.new(0.5, 0, 0.5, if UIKit.reducedMotion() then 0 else 40)
		UIKit.tween(root, 0.3, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
		Bus.fire("Sound", "beep")
	end

	-- One ride. Returns nil when it worked, a message when the doors open here again.
	local function ride(from: number, to: Shop.Floor, mine: number): string?
		if not moveDoors(true, mine) then
			return nil
		end
		if panel then
			panel.Visible = false
		end
		dim.Visible = false
		local answeredAt: number? = nil
		local off = Store.subscribe(function(_, effects)
			for _, effect in effects do
				if effect.type == "Teleport" then
					return
				end
			end
			answeredAt = answeredAt or os.clock()
		end)
		task.wait() -- the subscription tells the old state first
		answeredAt = nil
		Store.send({ type = "TravelTo", place = to.place.id :: any })
		local began, problem = os.clock(), nil
		local steps = math.abs(to.number - from)
		local direction = if to.number >= from then 1 else -1
		local shown = -1
		while run == mine do
			local t = os.clock() - began
			local state = Store.get()
			local there = state ~= nil and state.place == to.place.id
			-- waits one floor before the goal until the answer is there
			local part = math.min(t / RIDE, if there then 1 else 0.99)
			local at = math.min(math.floor(part * (steps + 0.35)), if there then steps else steps - 1)
			if at ~= shown then
				shown = at
				local floor = floors[from + direction * at]
				travelDisplay.show(
					tostring(from + direction * at),
					direction,
					if floor then `{floor.place.building}\n{floor.place.floor}` else ""
				)
			end
			travelDisplay.blink(t)
			for i, light in lights do
				local y = ((t * 1.7 + i / #lights) % 1) * 1.3 - 0.15
				light.Position = UDim2.fromScale(0, if direction > 0 then y else 1 - y)
			end
			if there and t >= RIDE then
				break
			elseif not there and answeredAt and os.clock() - answeredAt > REFUSED then
				problem = STRINGS.refused
				break
			elseif not there and t > PATIENCE then
				problem = STRINGS.slow
				break
			end
			task.wait()
		end
		off()
		if run ~= mine then
			return nil
		end
		if problem == nil then
			travelDisplay.show(tostring(to.number), 0, `{to.place.building}\n{to.place.floor}`)
			-- the character follows a moment after the state
			local limit = os.clock() + ARRIVE
			while run == mine and os.clock() < limit do
				local character = Players.LocalPlayer.Character
				if character and math.abs(character:GetPivot().Position.X - to.place.x) < 900 then
					break
				end
				task.wait()
			end
			if run ~= mine then
				return nil
			end
			lookInto(to.place.id)
			Bus.fire("Sound", "beep")
		elseif panel then
			panel.Visible = true
			dim.Visible = true
		end
		moveDoors(false, mine)
		return problem
	end

	function choose(number: number)
		local to = floors[number]
		if not isOpen or riding or to == nil then
			return
		end
		local row = rowOf[number]
		if to.here or not to.open then
			Bus.fire("Sound", if to.here then "click" else "locked")
			UIKit.shake(row)
			say(if to.here then STRINGS.already else to.reason or "", not to.here)
			return
		end
		riding = true
		local mine = run
		local rim = row:FindFirstChild("Rim")
		local glow = rim and rim:FindFirstChild("Glow")
		if glow and glow:IsA("Frame") then
			glow.BackgroundColor3 = colors.yellow
		end
		local from = number
		for _, floor in floors do
			from = if floor.here then floor.number else from
		end
		task.spawn(function()
			local ok, result = pcall(ride, from, to, mine)
			if run ~= mine then
				return -- something else has closed the lift already
			end
			riding = false
			if ok and result == nil then
				shut()
				return
			end
			if not ok then
				warn("[eurofunk] lift: " .. tostring(result))
			end
			cabin.Visible = false
			dim.Visible = true
			local state = Store.get()
			floors = if state then Shop.floors(state) else floors
			drawPanel()
			say(if ok then result or "" else STRINGS.broken, true)
			Bus.fire("Sound", "wrong")
		end)
	end

	-- Input ----------------------------------------------------------------------------------------
	local keys: { [Enum.KeyCode]: number } = {}
	for i, name in { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" } do
		keys[(Enum.KeyCode :: any)[name]] = i
		keys[(Enum.KeyCode :: any)["Keypad" .. name]] = i
	end
	UserInputService.InputBegan:Connect(function(input, typed)
		local number = keys[input.KeyCode]
		if isOpen and not typed and number then
			choose(number)
		end
	end)
	UIKit.onLayout(gui, function(_, height)
		screenHeight = height
		if isOpen and not riding then
			drawPanel()
		end
	end)
	Bus.on("OpenLift", open)
	Bus.on("UiBusy", function()
		if isOpen and UIKit.othersBusy() then
			shut() -- a cutscene started
		end
	end)
	Players.LocalPlayer.CharacterRemoving:Connect(function()
		if isOpen then
			shut()
		end
	end)
end

function Lift.close() end

return Lift
