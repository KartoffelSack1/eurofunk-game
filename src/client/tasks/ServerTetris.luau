--!strict
--[[
Server Tetris: blocks (virtual machines) go from the belts into the slots of the hosts. Rules: shared/tasks/ServerTetrisLogic.
Everything stands on the Board: hosts in a rack above, two conveyor belts with name plates below.
For the robot: the models Block1.. carry Turn, State (belt, host), Rule and the known solution SolHost, SolTurn, AimX, AimY
(slot of the part Cell1); the parts Grid1.. are the slots of a host with the attribute Dead.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Logic =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("tasks"):WaitForChild("ServerTetrisLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = {
		"Drag the machines into the hosts. R turns them.",
		"Twins live on different hosts. The XL machine needs the XL host.",
		"Fit them all. And leave some room, you never know.",
	},
	left = "%d machines still wait.",
	last = "The last one. It always looks too big.",
	info = "%s: %s",
	twin = "Twins on one host? If it falls, both fall.",
	heavy = "Too heavy for this host. Look for the XL sign.",
	dead = "This host is on sick leave.",
	noTwin = "ITS TWIN LIVES HERE",
	noHeavy = "NOT STRONG ENOUGH",
	good = {
		"Click!",
		"Fits like Leberkaes in a Semmel.",
		"Runs already.",
		"Not a millimeter wasted.",
		"The fan says thank you.",
		"Tidy.",
	},
	help = "The goblin clears his throat. Look at the golden slots.",
	helpFirst = "Try this one. Take it to the golden slots.",
	helpTake = "The goblin points at %s. It could live somewhere else.",
	green = "running",
	running = "Everything runs. Time for a coffee.",
	smell = "Do you smell that?",
	failed = "%s is down! Move its machines before lunch is over.",
	late = "Lunch is over. They bring you cake and wait.",
	lunch = "LUNCH BREAK",
	lunchSub = "Nobody has noticed yet",
	lateSub = "They noticed. Take your time.",
	saved = "Nobody ever will",
	off = "SICK LEAVE",
	idle = "waiting for work",
	load = "%d of %d slots",
	uptime = "UPTIME",
	days = "%s days",
	done = "All machines up. Nobody will ever notice. That is the job.",
}
local C = {
	ink = Color3.fromHex("#14171B"),
	deep = Color3.fromHex("#0B0E12"),
	steel = Color3.fromHex("#9AA2AD"),
	steelDark = Color3.fromHex("#4A525D"),
	case = Color3.fromHex("#2A3038"),
	caseLight = Color3.fromHex("#3B434E"),
	rubber = Color3.fromHex("#1C1F24"),
	red = Color3.fromHex("#E4003B"),
	green = Color3.fromHex("#3DD68C"),
	gold = Color3.fromHex("#FFC53D"),
	orange = Color3.fromHex("#FF8A3D"),
	white = Color3.fromHex("#FFFFFF"),
	paper = Color3.fromHex("#F4F1E8"),
	slot = Color3.fromHex("#1B222B"),
	slotLine = Color3.fromHex("#2F7F9E"),
	glow = Color3.fromHex("#5FD4FF"),
	off = Color3.fromHex("#252A31"),
	black = Color3.fromHex("#050607"),
}
local KINDS: { [string]: { face: Color3, body: Color3 } } = {
	office = { face = Color3.fromHex("#3E8EF7"), body = Color3.fromHex("#1D56A8") },
	data = { face = Color3.fromHex("#17B5A6"), body = Color3.fromHex("#0C6E66") },
	test = { face = Color3.fromHex("#F2B51D"), body = Color3.fromHex("#A87708") },
	food = { face = Color3.fromHex("#F27A3A"), body = Color3.fromHex("#A5461A") },
	goblin = { face = Color3.fromHex("#5DB643"), body = Color3.fromHex("#356F25") },
	system = { face = Color3.fromHex("#9B6BE8"), body = Color3.fromHex("#5C3A9C") },
}
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local CENTER = Enum.TextXAlignment.Center
local CAMERA_Y = 0.9
local TOP = 5.85
local HEAD, FOOT, SIDE = 1.0, 0.3, 0.42 -- of a host, studs
local DEEP = 0.62 -- of a block
local HOST_Z = 0.5
local FRONT = 0.6 -- of the case; flat, so that it hides no slots
local DRAG_Z = 2.3
local BELTS = { { y = -3.16, z = 0.95 }, { y = -5.88, z = 1.95 } }
local BELT_HIGH = 2.16
local BELT_WIDE = 20.9

type HostView = {
	host: Logic.Host,
	x: number, -- middle
	left: number, -- of the slots
	top: number,
	grid: BasePart,
	shade: Frame,
	name: TextLabel,
	info: TextLabel,
	bar: Frame,
	screen: Frame,
	lamps: { BasePart },
	fans: { BoardKit.Prop },
	spin: number,
	speed: number,
	light: PointLight,
	share: BoardKit.Spring, -- load 0..1
	frames: { BasePart },
}
type View = {
	block: Logic.Block,
	move: BoardKit.Mover,
	home: Vector3,
	w: number, -- slots at turn 0
	h: number,
	label: TextLabel,
	icon: Frame,
	plates: { BasePart },
	leds: { BasePart },
	tag: Frame,
	tagText: TextLabel,
	placed: boolean, -- was in a host before (no second praise)
	boot: number?, -- seconds since it went in
	glow: BoardKit.Spring, -- 0..1 white light on the face
	colour: { face: Color3, body: Color3 },
}

local function icon(parent: Instance, kind: string, k: number): Frame
	local at = UIKit.box(parent, 0, 0, 100 * k, 100 * k, C.white, { t = 1, c = true, z = 3 })
	local function box(x: number, y: number, w: number, h: number, color: Color3, o: any?)
		if o and o.r then
			o.r *= k
		end
		return UIKit.box(at, x * k, y * k, w * k, h * k, color, o)
	end
	if kind == "office" then
		box(50, 50, 76, 52, C.white, { c = true, r = 6 })
		box(33, 44, 46, 5, C.steelDark, { c = true, rot = 34 })
		box(67, 44, 46, 5, C.steelDark, { c = true, rot = -34 })
	elseif kind == "data" then
		for i = 0, 2 do
			box(50, 28 + i * 22, 66, 18, C.white, { c = true, r = 8 })
			box(70, 28 + i * 22, 8, 8, C.green, { c = true, rr = 0.5 })
		end
	elseif kind == "test" then
		box(50, 24, 34, 7, C.white, { c = true, r = 3 })
		box(50, 40, 20, 30, C.white, { c = true })
		box(50, 68, 58, 34, C.white, { c = true, r = 14 })
		box(50, 73, 44, 18, C.red, { c = true, r = 8 })
		box(58, 52, 8, 8, C.red, { c = true, rr = 0.5 })
	elseif kind == "food" then
		box(72, 50, 30, 30, C.white, { c = true, rr = 0.5 })
		box(72, 50, 14, 14, C.orange, { c = true, rr = 0.5 })
		box(45, 54, 48, 46, C.white, { c = true, r = 8 })
		box(36, 22, 5, 14, C.white, { c = true, r = 2, rot = 12 })
		box(52, 22, 5, 14, C.white, { c = true, r = 2, rot = 12 })
	elseif kind == "goblin" then
		local skin, dark = Color3.fromHex("#C9F29B"), Color3.fromHex("#1F3B14")
		box(18, 42, 34, 14, skin, { c = true, r = 6, rot = 24 })
		box(82, 42, 34, 14, skin, { c = true, r = 6, rot = -24 })
		box(50, 52, 52, 50, skin, { c = true, rr = 0.45 })
		box(39, 48, 10, 12, dark, { c = true, rr = 0.5 })
		box(61, 48, 10, 12, dark, { c = true, rr = 0.5 })
		box(50, 66, 24, 5, dark, { c = true, r = 2 })
	elseif kind == "twin" then
		box(36, 50, 46, 46, C.gold, { c = true, rr = 0.5 })
		box(66, 50, 50, 50, C.ink, { c = true, rr = 0.5 })
		box(66, 50, 44, 44, C.gold, { c = true, rr = 0.5 })
		for _, x in { 28, 66 } do
			box(x - 6, 45, 6, 8, C.ink, { c = true, rr = 0.5 })
			box(x + 8, 45, 6, 8, C.ink, { c = true, rr = 0.5 })
			box(x + 1, 59, 14, 4, C.ink, { c = true, r = 2 })
		end
	elseif kind == "heavy" then
		box(50, 50, 84, 84, C.ink, { c = true, rr = 0.5 })
		box(50, 50, 76, 76, C.gold, { c = true, rr = 0.5 })
		UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = "XL",
			TextColor3 = C.ink,
			TextSize = 46 * k,
			TextXAlignment = CENTER,
			heavy = true,
			ZIndex = 3,
			Parent = at,
		})
	else
		for i, high in { 26, 52, 38, 66 } do
			box(8 + i * 17, 80, 12, high, C.white, { r = 3 }).AnchorPoint = Vector2.new(0, 1)
		end
		box(50, 84, 74, 5, C.white, { c = true, r = 2 })
	end
	return at
end

-- The longest row of slots: the name goes there. Returns its middle and length, and if it runs down.
local function longest(cells: { Logic.Cell }): (number, number, number, boolean)
	local has = {}
	for _, c in cells do
		has[c[1] .. "/" .. c[2]] = true
	end
	local bx, by, best, down = 0, 0, 0, false
	for _, c in cells do
		for _, way in { false, true } do
			local n = 0
			while has[(c[1] + (if way then 0 else n)) .. "/" .. (c[2] + (if way then n else 0))] do
				n += 1
			end
			if n > best or (n == best and down and not way) then
				best, down = n, way
				bx = c[1] + (if way then 0.5 else n / 2)
				by = c[2] + (if way then n / 2 else 0.5)
			end
		end
	end
	return bx, by, best, down
end

local function play(ctx: TaskCtx.Ctx)
	local info = Logic.levels[ctx.level]
	local round = Logic.deal(ctx.level, function()
		return ctx.random:NextNumber()
	end)
	local gloves = ctx.tools.MSol == true
	local calm = ctx.reducedMotion
	local board = BoardKit.open(ctx, 6, 3.4, 2)
	ctx.camera(BoardKit.view(board, CAMERA_Y, 5.45), 0.6)

	local slot = ({ 1.36, 1.3, 1.17 })[ctx.level]
	local busy = false -- nobody may touch anything
	local over = false
	local clock = 0
	local idle = if ctx.level == 1 and not ctx.exam then 17 else 0 -- seconds without a placed block, for the help
	local dead: number? = nil
	local lunch: number? = nil -- seconds left
	local late = false

	local function pick(list: { string }): string
		return list[ctx.random:NextInteger(1, #list)]
	end
	local function part(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		props: { [string]: any }?
	): BasePart
		return BoardKit.part(board, name, Vector3.new(w, h, d), CFrame.new(x, y, z), props)
	end
	local function disc(name: string, wide: number, deep: number, x: number, y: number, z: number, props: any)
		props.Shape = Enum.PartType.Cylinder
		return BoardKit.part(
			board,
			name,
			Vector3.new(deep, wide, wide),
			CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0),
			props
		)
	end
	local function spark(x: number, y: number, how: any)
		local at = BoardKit.toStage(ctx, board, Vector3.new(x, y, 1))
		UIKit.burst(ctx.stage, at.X, at.Y, how)
	end
	local steel = { Color = C.steel, Material = METAL }
	local steelDark = { Color = C.steelDark, Material = METAL }
	for i = -1, 1 do
		local lamp = part("Lamp", 0.2, 0.2, 0.2, i * 7, -1.6, 8, { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 18, 1.1, Color3.fromHex("#E8F2FF")
		light.Parent = lamp
	end

	-- The rack with the hosts --------------------------------------------------------------------
	local total = 0
	for _, host in round.hosts do
		total += host.cols * slot + SIDE * 2
	end
	local gap = if #round.hosts == 2 then 0.7 else 0.32
	total += gap * (#round.hosts - 1)
	local tallest = 4 * slot + HEAD + FOOT
	local rackBottom = TOP - tallest
	do
		local wide = BELT_WIDE + 0.3
		for _, x in { -wide / 2, wide / 2 } do
			part("Post", 0.3, TOP - board.floor + 0.35, 0.5, x, (TOP + 0.35 + board.floor) / 2, 0, steelDark)
		end
		part("Beam", wide + 0.3, 0.2, 0.5, 0, TOP + 0.25, 0, steelDark)
		part("Beam", wide + 0.3, 0.12, 0.5, 0, rackBottom - 0.1, 0, steelDark)
		part("BeamLine", wide + 0.3, 0.05, 0.05, 0, TOP + 0.25, 0.27, { Color = C.red, Material = NEON })
		-- the free part of the rack: patch panels with little lights
		local free = (wide - total) / 2 - 0.45
		if free > 0.8 then
			for side = -1, 1, 2 do
				local x = side * (total / 2 + 0.2 + free / 2)
				local rows = 7
				local high = tallest / rows
				for row = 1, rows do
					local y = TOP - (row - 0.5) * high
					local plate = part("Panel", free, high - 0.08, 0.3, x, y, 0.1, {
						Color = if row % 3 == 0 then C.caseLight else C.case,
						Material = METAL,
					})
					local gui =
						BoardKit.screen(plate, math.round(free * 100), math.round((high - 0.08) * 100), 0.4)
					local w, h = free * 100, (high - 0.08) * 100
					for _, sx in { 12, w - 12 } do
						UIKit.box(gui, sx, h / 2, 9, 9, C.steel, { c = true, rr = 0.5 })
					end
					if row % 3 == 0 then
						for k = 0, 8 do
							UIKit.box(
								gui,
								w * 0.14 + k * w * 0.085,
								h * 0.22,
								w * 0.05,
								h * 0.56,
								C.ink,
								{ r = 4 }
							)
						end
					else
						for k = 0, 5 do
							local px = w * 0.13 + k * w * 0.13
							UIKit.box(gui, px, h * 0.3, w * 0.09, h * 0.42, C.black, { r = 3 })
							UIKit.box(
								gui,
								px,
								h * 0.14,
								w * 0.03,
								h * 0.09,
								if (k * 7 + row * 5) % 4 == 0 then C.gold else C.green,
								{ r = 2 }
							)
						end
					end
				end
			end
		end
	end

	local hosts: { HostView } = {}
	local at = -total / 2
	for index, host in round.hosts do
		local wide = host.cols * slot + SIDE * 2
		local x = at + wide / 2
		at += wide + gap
		local gridW, gridH = host.cols * slot, host.rows * slot
		local gridTop = TOP - HEAD
		local bottom = gridTop - gridH - FOOT
		local metal = {
			Color = if host.badge then Color3.fromHex("#5A4A1E") else C.case,
			Material = METAL,
		}
		local frames: { BasePart } = {}
		local function frame(
			name: string,
			w: number,
			h: number,
			d: number,
			px: number,
			y: number,
			z: number
		): BasePart
			local bit = part(name, w, h, d, px, y, z, metal)
			table.insert(frames, bit)
			return bit
		end
		local grid = part("Grid" .. index, gridW, gridH, 0.1, x, gridTop - gridH / 2, 0.1, { Color = C.deep })
		grid:SetAttribute("Dead", false)
		grid:SetAttribute("Cols", host.cols)
		local gui = BoardKit.screen(grid, host.cols * 100, host.rows * 100)
		for bit = 0, host.cols * host.rows - 1 do
			local px, py = bit % host.cols * 100, bit // host.cols * 100
			if bit32.btest(host.taken, bit32.lshift(1, bit)) then
				UIKit.box(gui, px + 4, py + 4, 92, 92, C.steelDark, { r = 6 })
			else
				UIKit.box(gui, px + 4, py + 4, 92, 92, if host.badge then C.gold else C.slotLine, { r = 12 })
				UIKit.box(gui, px + 7, py + 7, 86, 86, C.slot, { r = 10 })
				UIKit.box(gui, px + 50, py + 82, 40, 5, C.black, { c = true, r = 2 })
				UIKit.box(gui, px + 50, py + 40, 34, 34, C.deep, { c = true, r = 6 })
				UIKit.box(gui, px + 50, py + 40, 20, 4, C.slotLine, { c = true, t = 0.3 })
				UIKit.box(gui, px + 50, py + 40, 4, 20, C.slotLine, { c = true, t = 0.3 })
			end
		end
		local shade = UIKit.box(gui, 0, 0, host.cols * 100, host.rows * 100, C.red, { t = 1, z = 5 })
		-- slots that are not for us: a metal cover with screws
		for bit = 0, host.cols * host.rows - 1 do
			if bit32.btest(host.taken, bit32.lshift(1, bit)) then
				local px = x - gridW / 2 + (bit % host.cols + 0.5) * slot
				local py = gridTop - (bit // host.cols + 0.5) * slot
				local cover = part("Cover", slot - 0.08, slot - 0.08, DEEP - 0.1, px, py, 0.42, steelDark)
				local face = BoardKit.screen(cover, 100, 100, 0.5)
				for _, p in { { 12, 12 }, { 88, 12 }, { 12, 88 }, { 88, 88 } } do
					UIKit.box(face, p[1], p[2], 12, 12, C.steel, { c = true, rr = 0.5 })
				end
				for k = 0, 5 do
					UIKit.box(face, 50, 24 + k * 10, 56, 4, C.ink, { c = true, r = 2 })
				end
			end
		end

		frame("Head", wide, HEAD, FRONT, x, TOP - HEAD / 2, FRONT / 2)
		frame("Foot", wide, FOOT, FRONT, x, bottom + FOOT / 2, FRONT / 2)
		for side = -1, 1, 2 do
			local sx = x + side * (gridW / 2 + SIDE / 2)
			frame("Side", SIDE, gridH, FRONT, sx, gridTop - gridH / 2, FRONT / 2)
			if side == 1 then
				part("Grip", 0.12, 1.5, 0.1, sx, gridTop - gridH / 2, FRONT + 0.22, steel)
				for k = -1, 1, 2 do
					part("Grip", 0.12, 0.12, 0.24, sx, gridTop - gridH / 2 + k * 0.7, FRONT + 0.1, steel)
				end
			end
		end
		part("Line", wide - 0.1, 0.05, 0.04, x, TOP - HEAD - 0.01, FRONT + 0.02, {
			Color = if host.badge then C.gold else C.red,
			Material = NEON,
		})
		local lamps = {}
		local count = 12
		for k = 1, count do
			local y = gridTop - gridH + (k - 0.5) * gridH / count
			lamps[k] = part(
				"Load",
				0.16,
				gridH / count - 0.1,
				0.05,
				x - gridW / 2 - SIDE / 2,
				y,
				FRONT + 0.02,
				{ Color = C.off }
			)
		end
		-- fans
		local fans = {}
		for k = 1, 2 do
			local fx = x + wide / 2 - 0.5 - (k - 1) * 0.86
			disc(
				"FanRing",
				0.8,
				0.06,
				fx,
				TOP - HEAD / 2,
				FRONT + 0.02,
				{ Color = C.steelDark, Material = METAL }
			)
			disc("FanHole", 0.7, 0.08, fx, TOP - HEAD / 2, FRONT + 0.02, { Color = C.black })
			local fan = BoardKit.prop(board, "Fan")
			for blade = 0, 3 do
				local turn = CFrame.Angles(0, 0, blade * math.pi / 2)
				fan.add(
					"Blade" .. blade,
					Vector3.new(0.17, 0.32, 0.03),
					turn * CFrame.new(0.03, 0.17, 0) * CFrame.Angles(0, 0.4, 0.25),
					steel
				)
			end
			fan.add(
				"Hub",
				Vector3.new(0.05, 0.16, 0.16),
				CFrame.new(0, 0, 0.02) * CFrame.Angles(0, math.pi / 2, 0),
				{
					Color = C.red,
					Shape = Enum.PartType.Cylinder,
				}
			)
			fan.pose(CFrame.new(fx, TOP - HEAD / 2, FRONT + 0.1))
			fans[k] = fan
		end
		-- the little screen
		local from = x - wide / 2 + (if host.badge then 1.15 else 0.16)
		local to = x + wide / 2 - 1.86
		local glass = part(
			"Screen",
			to - from,
			HEAD - 0.2,
			0.06,
			(from + to) / 2,
			TOP - HEAD / 2,
			FRONT + 0.02,
			{ Color = C.black }
		)
		local w, h = (to - from) * 100, (HEAD - 0.2) * 100
		local face = BoardKit.screen(glass, math.round(w), math.round(h))
		local screen = UIKit.box(face, 0, 0, w, h, Color3.fromHex("#0D1A22"), {})
		local name = UIKit.label({
			Position = UDim2.fromOffset(12, 2),
			Size = UDim2.new(1, -16, 0, 44),
			Text = host.name,
			TextSize = 42,
			heavy = true,
			TextWrapped = false,
			ZIndex = 2,
			Parent = screen,
		})
		local detail = UIKit.label({
			Position = UDim2.fromOffset(12, 2),
			Size = UDim2.new(1, -24, 0, 44),
			TextColor3 = C.glow,
			TextSize = 28,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
			Parent = screen,
		})
		UIKit.box(screen, 12, h - 28, w - 24, 16, C.off, { r = 6, z = 2 })
		local bar = UIKit.box(screen, 12, h - 28, 1, 16, C.green, { r = 6, z = 3 })
		if host.badge then
			disc(
				"Badge",
				0.94,
				0.14,
				x - wide / 2 + 0.6,
				TOP - HEAD / 2,
				FRONT + 0.06,
				{ Color = C.gold, Material = METAL }
			)
			local sign = part(
				"BadgeText",
				0.9,
				0.9,
				0.02,
				x - wide / 2 + 0.6,
				TOP - HEAD / 2,
				FRONT + 0.15,
				{ Transparency = 1 }
			)
			UIKit.label({
				Size = UDim2.fromScale(1, 1),
				Text = "XL",
				TextColor3 = C.ink,
				TextSize = 56,
				TextXAlignment = CENTER,
				heavy = true,
				Parent = BoardKit.screen(sign, 100, 100),
			})
		end
		local bulb = part("Glow", 0.1, 0.1, 0.1, x, gridTop - gridH / 2, 1.8, { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = C.glow, 8, 0.4
		light.Parent = bulb
		hosts[index] = {
			host = host,
			x = x,
			left = x - gridW / 2,
			top = gridTop,
			grid = grid,
			shade = shade,
			name = name,
			info = detail,
			bar = bar,
			screen = screen,
			lamps = lamps,
			fans = fans,
			spin = index * 0.7,
			speed = 1,
			light = light,
			share = BoardKit.spring(0, 90, 13),
			frames = frames,
		}
	end
	local function place(index: number, x: number, y: number, w: number, h: number): (number, number)
		local view = hosts[index]
		return view.left + (x + w / 2) * slot, view.top - (y + h / 2) * slot
	end
	local function showLoad(index: number)
		local view = hosts[index]
		local used, all = Logic.load(round, index)
		view.share.goal = if view.host.dead then 0 else used / all
		view.info.Text = if view.host.dead
			then TEXT.off
			elseif used == 0 then TEXT.idle
			else string.format(TEXT.load, used, all)
	end
	for index in hosts do
		showLoad(index)
	end

	-- The belts --------------------------------------------------------------------------------
	local rollers: { BoardKit.Prop } = {}
	local rolling = 1.4 -- seconds
	for _, belt in BELTS do
		part("Belt", BELT_WIDE, 0.14, 1.3, 0, belt.y - 0.07, belt.z, { Color = C.rubber })
		part("BeltBody", BELT_WIDE, 0.3, 1.1, 0, belt.y - 0.29, belt.z - 0.1, steelDark)
		part(
			"Rail",
			BELT_WIDE + 0.2,
			0.52,
			0.08,
			0,
			belt.y - 0.34,
			belt.z + 0.66,
			{ Color = C.caseLight, Material = METAL }
		)
		part("RailLine", BELT_WIDE + 0.2, 0.05, 0.1, 0, belt.y - 0.62, belt.z + 0.66, { Color = C.red })
		for side = -1, 1, 2 do
			part(
				"Leg",
				0.24,
				belt.y - board.floor - 0.3,
				0.24,
				side * 10.1,
				(belt.y + board.floor - 0.3) / 2,
				belt.z - 0.2,
				steelDark
			)
			local roller = BoardKit.prop(board, "Roller")
			roller.add("Wheel", Vector3.new(0.12, 0.42, 0.42), CFrame.Angles(0, math.pi / 2, 0), {
				Color = C.steel,
				Material = METAL,
				Shape = Enum.PartType.Cylinder,
			})
			roller.add("Mark", Vector3.new(0.08, 0.36, 0.02), CFrame.new(0, 0, 0.07), { Color = C.red })
			roller.pose(CFrame.new(side * 10.3, belt.y - 0.33, belt.z + 0.76))
			table.insert(rollers, roller)
		end
	end

	-- The blocks ------------------------------------------------------------------------------
	local views: { View } = {}
	local upper = math.ceil(#round.blocks / 2)
	local spotWide = (BELT_WIDE - 0.7) / upper
	local function restSize(view: View): number
		local w, h = Logic.size(Logic.cells(view.block))
		return math.min((spotWide - 0.3) / (w * slot), BELT_HIGH / (h * slot), 0.72)
	end
	local function layout(view: View)
		-- name and icon stay upright however the block lies
		local block = view.block
		local cells = Logic.cells(block)
		local w, h = Logic.size(cells)
		local lx, ly, long, down = longest(cells)
		-- the icon takes a slot without text, or the first one
		local free: Logic.Cell? = nil
		for _, c in cells do
			local off = if down then math.abs(c[1] + 0.5 - lx) > 0.4 else math.abs(c[2] + 0.5 - ly) > 0.4
			if off then
				free = c
			end
		end
		local ix, iy = lx, ly
		if free then
			ix, iy = free[1] + 0.5, free[2] + 0.5
		elseif long == 2 then
			-- small block: picture and name side by side
			if down then
				ix, lx = lx - 0.19, lx + 0.21
			else
				iy, ly = ly - 0.19, ly + 0.21
			end
		elseif long > 1 then
			local step = (long - 1) / 2
			if down then
				iy = ly - step
			else
				ix = lx - step
			end
			-- the text gets the rest
			if down then
				ly += 0.5
			else
				lx += 0.5
			end
			long -= 1
		else
			long = 0
		end
		-- from the turned picture back to the block as it was built
		local function back(x: number, y: number): UDim2
			local dx, dy = x - w / 2, y - h / 2
			for _ = 1, block.turn do
				dx, dy = dy, -dx
			end
			return UDim2.fromOffset((dx + view.w / 2) * 100, (dy + view.h / 2) * 100)
		end
		view.icon.Position, view.icon.Rotation = back(ix, iy), -90 * block.turn
		view.label.Visible = long > 0
		view.label.Position = back(lx, ly)
		view.label.Rotation = -90 * block.turn + (if down then -90 else 0)
		view.label.Size = UDim2.fromOffset(math.max(long, 1) * 100 - 8, 60)
		-- about half as wide as high
		local room = math.max(long, 1) * 100 - 14
		view.label.TextSize = math.clamp(math.floor(room / (#block.machine.short * 0.52)), 16, 52)
	end
	for i, block in round.blocks do
		local prop = BoardKit.prop(board, "Block" .. i)
		local w, h = Logic.size(block.cells)
		local colour = KINDS[block.machine.kind]
		local bodyColour = if block.twin
			then Color3.fromHex("#C98F12")
			elseif block.heavy then C.ink
			else colour.body
		local has = {}
		for _, c in block.cells do
			has[c[1] .. "/" .. c[2]] = true
		end
		local plates, leds = {}, {}
		for k, c in block.cells do
			local x, y = (c[1] + 0.5 - w / 2) * slot, -(c[2] + 0.5 - h / 2) * slot
			local big, small = slot - 0.07, slot - 0.25
			prop.add("Cell" .. k, Vector3.new(big, big, DEEP), CFrame.new(x, y, 0), { Color = bodyColour })
			local function plate(pw: number, ph: number, px: number, py: number)
				table.insert(
					plates,
					prop.add(
						"Plate" .. #plates,
						Vector3.new(pw, ph, 0.08),
						CFrame.new(px, py, DEEP / 2 + 0.03),
						{
							Color = colour.face,
						}
					)
				)
			end
			plate(small, small, x, y)
			local right, below = has[(c[1] + 1) .. "/" .. c[2]], has[c[1] .. "/" .. (c[2] + 1)]
			if right then
				prop.add(
					"JoinR" .. k,
					Vector3.new(0.1, big, DEEP),
					CFrame.new(x + slot / 2, y, 0),
					{ Color = bodyColour }
				)
				plate(0.28, small, x + slot / 2, y)
			end
			if below then
				prop.add(
					"JoinD" .. k,
					Vector3.new(big, 0.1, DEEP),
					CFrame.new(x, y - slot / 2, 0),
					{ Color = bodyColour }
				)
				plate(small, 0.28, x, y - slot / 2)
			end
			if right and below and has[(c[1] + 1) .. "/" .. (c[2] + 1)] then
				plate(0.28, 0.28, x + slot / 2, y - slot / 2)
			end
			leds[k] = prop.add(
				"Led" .. k,
				Vector3.new(0.12, 0.12, 0.04),
				CFrame.new(x + slot * 0.31, y + slot * 0.31, DEEP / 2 + 0.08),
				{ Color = C.off, Material = NEON }
			)
		end
		local face = prop.add(
			"Face",
			Vector3.new(w * slot, h * slot, 0.02),
			CFrame.new(0, 0, DEEP / 2 + 0.1),
			{ Transparency = 1 }
		)
		local gui = BoardKit.screen(face, w * 100, h * 100)
		for _, c in block.cells do
			-- a soft light from above and some vents
			local px, py = c[1] * 100, c[2] * 100
			for k = 0, 2 do
				UIKit.box(gui, px + 16, py + 80 - k * 7, 22, 3, C.black, { t = 0.65, r = 1 })
			end
		end
		local label = UIKit.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Text = block.machine.short,
			TextSize = 40,
			TextWrapped = false,
			TextXAlignment = CENTER,
			heavy = true,
			ZIndex = 4,
			Parent = gui,
		})
		local picture = icon(
			gui,
			if block.twin then "twin" elseif block.heavy then "heavy" else block.machine.kind,
			if #block.cells == 2 then 0.56 else 1
		)

		local belt = BELTS[if i <= upper then 1 else 2]
		local inRow = if i <= upper then i else i - upper
		local many = if i <= upper then upper else #round.blocks - upper
		local home = Vector3.new((inRow - (many + 1) / 2) * spotWide, belt.y, belt.z)
		-- the name plate on the belt
		local tagWide = math.min(spotWide - 0.16, 3.7)
		local plate =
			part("Tag" .. i, tagWide, 0.42, 0.05, home.X, belt.y - 0.33, belt.z + 0.74, { Color = C.paper })
		local tagGui = BoardKit.screen(plate, math.round(tagWide * 100), 42)
		local tag = UIKit.box(tagGui, 0, 0, tagWide * 100, 42, C.paper, {})
		UIKit.box(
			tag,
			0,
			0,
			10,
			42,
			if block.twin then C.gold elseif block.heavy then C.ink else colour.face,
			{ z = 2 }
		)
		local tagText = UIKit.label({
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -14, 1, 0),
			Text = block.machine.name,
			TextColor3 = C.ink,
			TextSize = math.clamp(math.floor((tagWide * 100 - 18) / (#block.machine.name * 0.47)), 18, 36),
			TextWrapped = false,
			TextXAlignment = CENTER,
			bold = true,
			ZIndex = 2,
			Parent = tag,
		})
		local view: View = {
			block = block,
			move = BoardKit.mover(prop, -BELT_WIDE / 2 + 0.3, belt.y + 1, belt.z, 0.05),
			home = home,
			w = w,
			h = h,
			label = label,
			icon = picture,
			plates = plates,
			leds = leds,
			tag = tag,
			tagText = tagText,
			placed = false,
			boot = nil,
			glow = BoardKit.spring(0, 120, 16),
			colour = colour,
		}
		BoardKit.set(view.move.roll, block.turn * 90)
		views[i] = view
		layout(view)
		local model = prop.model
		local spot = round.solution[i]
		local first = Logic.turned(block.cells, spot.turn)[1]
		model:SetAttribute("Turn", block.turn)
		model:SetAttribute("State", "belt")
		model:SetAttribute("Rule", if block.twin then "twin" elseif block.heavy then "heavy" else "")
		model:SetAttribute("SolHost", spot.host)
		model:SetAttribute("SolTurn", spot.turn)
		model:SetAttribute("AimX", spot.x + first[1])
		model:SetAttribute("AimY", spot.y + first[2])
	end

	-- Ghost -----------------------------------------------------------------------------------
	local function tiles(name: string, thick: number): { BasePart }
		local list = {}
		for i = 1, 5 do
			list[i] =
				part(name, slot - 0.12, slot - 0.12, thick, 0, 0, 0.2, { Material = NEON, Transparency = 1 })
		end
		return list
	end
	local ghost, golden = tiles("Ghost", 0.06), tiles("Help", 0.07)
	local function lay(
		list: { BasePart },
		block: Logic.Block?,
		turn: number,
		spot: { number }?,
		color: Color3
	)
		local cells = if block and spot then Logic.turned(block.cells, turn) else {}
		for i, tile in list do
			local c = cells[i]
			if c and spot then
				local x, y = place(spot[1], spot[2] + c[1], spot[3] + c[2], 1, 1)
				tile.CFrame = board.at * CFrame.new(x, y, 0.2)
				tile.Color = color
				tile.Transparency = 0.35
			else
				tile.Transparency = 1
			end
		end
	end

	local dragged: View? = nil
	local hovered: View? = nil
	local grab = Vector2.zero -- from the mouse to the middle of the block, in slots
	local lastX, lastY = 0, 0
	local target: { host: number, x: number, y: number, rule: string? }? = nil
	local helpBlock: View? = nil
	local helpSpot: Logic.Spot? = nil

	local function rest(view: View, lift: number?)
		local _, h = Logic.size(Logic.cells(view.block))
		local k = restSize(view)
		local home = view.home
		view.move.go(
			home.X,
			home.Y + h * slot * k / 2 + 0.02 + (lift or 0),
			home.Z + (lift or 0) * 2,
			k * (1 + (lift or 0) * 0.5)
		)
		view.move.pitch.goal, view.move.yaw.goal = 0, 0
	end
	local function plateOf(view: View, waiting: boolean)
		view.tag.BackgroundColor3 = if waiting then C.paper else C.steelDark
		view.tagText.TextColor3 = if waiting then C.ink else C.steel
	end
	local function clearHelp()
		helpBlock, helpSpot = nil, nil
		lay(golden, nil, 0, nil, C.gold)
	end
	local function help()
		local block, spot = Logic.help(round)
		if not block then
			return
		end
		helpBlock, helpSpot = views[block.id], spot
		if spot then
			lay(golden, block, spot.turn, { spot.host, spot.x, spot.y }, C.gold)
			ctx.status(if clock < 8 and ctx.level == 1 then TEXT.helpFirst else TEXT.help)
		else
			ctx.status(string.format(TEXT.helpTake, block.machine.name))
		end
		Bus.fire("Sound", "beep")
	end
	local function warnHosts(view: View?)
		for index, one in hosts do
			local rule = if view then Logic.rule(round, view.block, index) else nil
			if one.host.dead then
				continue
			end
			local on = rule ~= nil
			one.info.Visible = not on
			one.screen.BackgroundColor3 = if on then Color3.fromHex("#8C0A2A") else Color3.fromHex("#0D1A22")
			UIKit.tween(one.shade, 0.15, { BackgroundTransparency = if on then 0.55 else 1 })
			-- the sentence stands on the screen of the host, blocks would hide it on the slots
			one.name.Text = if rule == "twin"
				then TEXT.noTwin
				elseif rule == "heavy" then TEXT.noHeavy
				else one.host.name
		end
	end

	local allPlaced: () -> ()
	local function counted()
		local left = Logic.left(round)
		local share = 1 - left / #round.blocks
		if info.failover then
			share = if dead then 0.65 + 0.35 * share else share * 0.65
		end
		ctx.progress(share)
		if left == 0 then
			allPlaced()
		elseif left == 1 then
			ctx.status(TEXT.last)
		else
			ctx.status(string.format(TEXT.left, left))
		end
	end

	local function goBelt(view: View)
		local was = view.block.host
		Logic.take(view.block)
		view.boot = nil
		view.move.prop.model:SetAttribute("State", "belt")
		for _, led in view.leds do
			led.Color = C.off
		end
		if was then
			showLoad(was)
		end
		plateOf(view, true)
		rest(view)
	end
	local function goHost(view: View, index: number, x: number, y: number)
		local block = view.block
		local w, h = Logic.size(Logic.cells(block))
		local px, py = place(index, x, y, w, h)
		view.move.go(px, py, 0.18 + DEEP / 2, 1)
		view.move.pitch.goal, view.move.yaw.goal = 0, 0
		view.move.prop.model:SetAttribute("State", "host")
		view.boot = 0
		plateOf(view, false)
		showLoad(index)
		idle = 0
		if view.placed then
			Bus.fire("Sound", "click")
		else
			view.placed = true
			ctx.good(if ctx.random:NextNumber() < 0.4 then pick(TEXT.good) else nil)
		end
		counted()
		ctx.after(0.13, function()
			Bus.fire("Sound", "locked")
			Bus.fire("Sound", "plug")
			view.glow.value, view.glow.goal = 1, 0
			hosts[index].speed += 9
			spark(px, py, { count = 8 + #block.cells * 2, speed = 260, life = 0.45, size = 6 })
		end)
	end

	local function find(): View?
		local best: View?, front = nil, -math.huge
		for _, view in views do
			local m = view.move
			local k = m.size.value * slot
			local spot = board.hit(m.z.value + DEEP / 2 * m.size.value)
			local dx, dy = (spot.X - m.x.value) / k, -(spot.Y - m.y.value) / k
			local cells = Logic.cells(view.block)
			local w, h = Logic.size(cells)
			local inside = false
			for _, c in cells do
				if math.abs(dx + w / 2 - c[1] - 0.5) <= 0.5 and math.abs(dy + h / 2 - c[2] - 0.5) <= 0.5 then
					inside = true
				end
			end
			-- on the belt blocks are small, so the space around them counts too
			if not inside and not view.block.host then
				inside = math.abs(dx) < w / 2 + 0.12 and math.abs(dy) < h / 2 + 0.12
			end
			if inside and m.z.value > front then
				best, front = view, m.z.value
			end
		end
		return best
	end

	local function drop()
		local view = dragged
		if not view then
			return
		end
		dragged = nil
		local spot = target
		target = nil
		lay(ghost, nil, 0, nil, C.white)
		warnHosts(nil)
		if spot then
			local answer = Logic.place(round, view.block, spot.host, spot.x, spot.y)
			if answer == "ok" then
				if view == helpBlock then
					clearHelp()
				end
				goHost(view, spot.host, spot.x, spot.y)
				return
			end
			goBelt(view)
			view.move.yaw.speed = 500
			ctx.mistake(
				if answer == "twin" then TEXT.twin elseif answer == "heavy" then TEXT.heavy else TEXT.dead
			)
			return
		end
		goBelt(view)
		Bus.fire("Sound", "step")
	end
	local function turn()
		local view = dragged or hovered
		if busy or not view or view.block.host then
			return
		end
		Logic.turn(view.block)
		view.move.roll.goal += 90
		view.move.awake = true
		view.move.prop.model:SetAttribute("Turn", view.block.turn)
		layout(view)
		if view == dragged then
			-- the slot under the mouse stays under the mouse
			grab = Vector2.new(grab.Y, -grab.X)
		else
			rest(view, 0.12)
		end
		Bus.fire("Sound", "click")
	end
	local function hold(view: View)
		dragged, hovered = view, nil
		local m = view.move
		local spot = board.hit(m.z.value + DEEP / 2 * m.size.value)
		grab = Vector2.new(m.x.value - spot.X, m.y.value - spot.Y) / (m.size.value * slot)
		lastX, lastY = spot.X, spot.Y
		local was = view.block.host
		if was then
			Logic.take(view.block)
			showLoad(was)
			view.boot = nil
			for _, led in view.leds do
				led.Color = C.off
			end
			view.move.prop.model:SetAttribute("State", "belt")
			Bus.fire("Sound", "step")
		end
		if helpBlock and view ~= helpBlock or not helpSpot then
			clearHelp()
		end
		warnHosts(view)
		Bus.fire("Sound", "click")
		local who = view.block.machine
		ctx.status(string.format(TEXT.info, who.name, who.line))
	end

	ctx.key(Enum.KeyCode.R, turn)
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if busy then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			turn()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not dragged then
			local view = find()
			if view then
				hold(view)
			end
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			drop()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		target = nil
		drop()
	end)

	local function moveDragged(view: View, delta: number)
		local mouse = board.hit(HOST_Z)
		local block = view.block
		local w, h = Logic.size(Logic.cells(block))
		local middle = mouse + grab * slot
		local near = if gloves then 1.8 else 0.95
		target = nil
		local full = true
		for index, one in hosts do
			if one.host.dead then
				continue
			end
			local fx, fy = (middle.X - one.left) / slot - w / 2, (one.top - middle.Y) / slot - h / 2
			local x, y, far = Logic.snap(round, block, index, fx, fy, near)
			if x and y then
				near = far
				target = { host = index, x = x, y = y, rule = Logic.rule(round, block, index) }
				full = false
			end
		end
		local spot = target
		lay(
			ghost,
			block,
			block.turn,
			if spot then { spot.host, spot.x, spot.y } else nil,
			if spot and spot.rule then C.red else C.white
		)
		local z = if full then DRAG_Z else 1.5
		if spot and not spot.rule then
			local px, py = place(spot.host, spot.x, spot.y, w, h)
			middle = middle:Lerp(Vector2.new(px, py), if gloves then 0.6 else 0.35)
		end
		-- closer to the player, but it still covers the same slots
		local eye = board.eye()
		local k = (eye.Z - z) / (eye.Z - HOST_Z)
		local m = view.move
		m.go(eye.X + (middle.X - eye.X) * k, eye.Y + (middle.Y - eye.Y) * k, z, 1)
		if not calm then
			local vx, vy =
				(mouse.X - lastX) / math.max(delta, 1 / 240), (mouse.Y - lastY) / math.max(delta, 1 / 240)
			m.yaw.goal, m.pitch.goal = math.clamp(vx, -20, 20), math.clamp(-vy, -16, 16)
		end
		lastX, lastY = mouse.X, mouse.Y
	end

	-- Failover --------------------------------------------------------------------------------
	local smoke: { { part: BasePart, age: number, life: number, x: number, drift: number } } = {}
	local lunchText: TextLabel, lunchSub: TextLabel, lunchFill: Frame
	local sign: BoardKit.Mover? = nil
	local function puff(index: number)
		local one = hosts[index]
		local wide = one.host.cols * slot
		for k = 1, 16 do
			smoke[k] = {
				part = part("Smoke", 1, 1, 1, 0, -40, 0, {
					Shape = Enum.PartType.Ball,
					Color = Color3.fromHex(if k % 2 == 0 then "#8E959E" else "#6B727C"),
					Transparency = 1,
				}),
				age = -k * 0.09,
				life = 2,
				x = one.x + (k * 0.37 % 1 - 0.5) * wide * 0.8,
				drift = (k * 0.61 % 1 - 0.5) * 1.2,
			}
		end
	end
	local function hangSign(index: number)
		local one = hosts[index]
		local prop = BoardKit.prop(board, "LunchSign")
		prop.add("Board", Vector3.new(4.9, 3.1, 0.16), CFrame.new(), { Color = C.paper })
		prop.add("Edge", Vector3.new(5.1, 3.3, 0.1), CFrame.new(0, 0, -0.06), { Color = C.red })
		for side = -1, 1, 2 do
			prop.add(
				"Rope" .. side,
				Vector3.new(0.07, 1.1, 0.07),
				CFrame.new(side * 1.9, 2.1, 0),
				{ Color = C.steel }
			)
		end
		local face =
			prop.add("Face", Vector3.new(4.9, 3.1, 0.02), CFrame.new(0, 0, 0.1), { Transparency = 1 })
		local gui = BoardKit.screen(face, 490, 310)
		UIKit.label({
			Position = UDim2.fromOffset(0, 12),
			Size = UDim2.new(1, 0, 0, 56),
			Text = TEXT.lunch,
			TextColor3 = C.red,
			TextSize = 54,
			TextXAlignment = CENTER,
			heavy = true,
			Parent = gui,
		})
		-- a glass that gets empty
		UIKit.box(gui, 48, 86, 110, 136, C.steel, { r = 16 })
		UIKit.box(gui, 56, 92, 94, 122, C.white, { r = 12 })
		UIKit.box(gui, 150, 118, 40, 66, C.steel, { r = 16 })
		UIKit.box(gui, 150, 130, 27, 42, C.paper, { r = 10 })
		lunchFill = UIKit.box(gui, 60, 210, 86, 112, Color3.fromHex("#F2A83A"), { r = 8, z = 2 })
		lunchFill.AnchorPoint = Vector2.new(0, 1)
		lunchText = UIKit.label({
			Position = UDim2.fromOffset(200, 84),
			Size = UDim2.fromOffset(270, 130),
			TextColor3 = C.ink,
			TextSize = 100,
			TextXAlignment = CENTER,
			TextWrapped = false,
			heavy = true,
			Parent = gui,
		})
		lunchSub = UIKit.label({
			Position = UDim2.fromOffset(0, 240),
			Size = UDim2.new(1, 0, 0, 48),
			Text = TEXT.lunchSub,
			TextColor3 = C.steelDark,
			TextSize = 34,
			TextXAlignment = CENTER,
			bold = true,
			Parent = gui,
		})
		local y = one.top - one.host.rows * slot / 2 - 0.1
		local mover = BoardKit.mover(prop, one.x, y + 7, 2.3, 0.94)
		mover.go(one.x, y, 2.3, 0.94)
		mover.roll.speed = 90
		sign = mover
	end
	local function failover()
		busy = true
		for _, one in hosts do
			if one.share.goal > 0 then
				one.info.Text = TEXT.green
			end
		end
		ctx.status(TEXT.running)
		Bus.fire("Sound", "done")
		local index = 0
		local out: { Logic.Block } = {}
		ctx.after(1.1, function()
			index, out = Logic.fail(round, function()
				return ctx.random:NextNumber()
			end)
			dead = index
			ctx.status(TEXT.smell)
			puff(index)
			Bus.fire("Sound", "buzz")
		end)
		ctx.after(2, function()
			local one = hosts[index]
			one.grid:SetAttribute("Dead", true)
			for _, bit in one.frames do
				bit.Color = C.ink
			end
			one.screen.BackgroundColor3 = Color3.fromHex("#3A0A16")
			one.name.TextColor3 = C.steel
			one.info.TextColor3 = C.orange
			UIKit.tween(one.shade, 0.3, { BackgroundTransparency = 0.25 })
			one.shade.BackgroundColor3 = C.black
			showLoad(index)
			Bus.fire("Sound", "door")
			spark(
				one.x,
				one.top - 2,
				{ count = 24, speed = 420, life = 0.8, size = 9, colors = { C.orange, C.gold, C.steel } }
			)
			for i, block in out do
				local view = views[block.id]
				view.placed = false
				view.move.prop.model:SetAttribute("State", "belt")
				ctx.after(i * 0.12, function()
					goBelt(view)
					if not calm then
						view.move.y.speed, view.move.z.speed = 26, 34
						view.move.yaw.speed = if i % 2 == 0 then 700 else -700
					end
					Bus.fire("Sound", "step")
				end)
			end
			rolling = 1
			ctx.after(0.5, function()
				hangSign(index)
			end)
			ctx.after(0.2 + #out * 0.12, function()
				busy = false
				idle = 0
				lunch = info.failover
				ctx.status(string.format(TEXT.failed, one.host.name))
				ctx.progress(0.65)
			end)
		end)
	end

	-- The final moment ------------------------------------------------------------------------
	local confetti: { { label: TextLabel, x: number, y: number, vx: number, vy: number, spin: number } } = {}
	local uptime: TextLabel? = nil
	local uptimeSign: BoardKit.Mover? = nil
	local overAt = 0
	local function party()
		busy, over = true, true
		overAt = clock
		lunch = nil
		clearHelp()
		ctx.status(TEXT.done)
		if sign and not late then
			lunchSub.Text = TEXT.saved
		end
		Bus.fire("Sound", "promotion")
		local prop = BoardKit.prop(board, "Uptime")
		prop.add(
			"Edge",
			Vector3.new(13.4, 3.5, 0.2),
			CFrame.new(0, 0, -0.08),
			{ Color = C.green, Material = NEON }
		)
		prop.add("Board", Vector3.new(13.2, 3.3, 0.26), CFrame.new(), { Color = C.ink })
		local face =
			prop.add("Face", Vector3.new(13.2, 3.3, 0.02), CFrame.new(0, 0, 0.15), { Transparency = 1 })
		local gui = BoardKit.screen(face, 1320, 330)
		UIKit.label({
			Position = UDim2.fromOffset(0, 22),
			Size = UDim2.new(1, 0, 0, 80),
			Text = TEXT.uptime,
			TextColor3 = C.green,
			TextSize = 76,
			TextXAlignment = CENTER,
			heavy = true,
			Parent = gui,
		})
		local label = UIKit.label({
			Position = UDim2.fromOffset(0, 112),
			Size = UDim2.new(1, 0, 0, 190),
			Text = string.format(TEXT.days, "0"),
			TextSize = 100,
			TextXAlignment = CENTER,
			TextWrapped = false,
			heavy = true,
			Parent = gui,
		})
		local grow = Instance.new("UIScale")
		grow.Scale = 1.7
		grow.Parent = label
		label.AnchorPoint, label.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(660, 212)
		label.Size = UDim2.new(0.55, 0, 0, 110)
		uptime = label
		local mover = BoardKit.mover(prop, 0, -9.5, 3.4, 0.8)
		mover.go(0, -4.35, 3.4, 0.92)
		uptimeSign = mover
		if not calm then
			for i = 1, 70 do
				local side = if i % 2 == 0 then 1 else -1
				local label2 = UIKit.label({
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(-100, -100),
					Size = UDim2.fromOffset(40, 40),
					Text = if math.random() < 0.5 then "0" else "1",
					TextColor3 = ({ C.green, C.glow, C.gold, C.white, C.red })[i % 5 + 1],
					TextSize = 20 + math.random() * 22,
					TextXAlignment = CENTER,
					heavy = true,
					ZIndex = 20,
					Parent = ctx.stage,
				})
				confetti[i] = {
					label = label2,
					x = 620 + side * (640 + math.random() * 30),
					y = 520 + math.random() * 60,
					vx = -side * (200 + math.random() * 640),
					vy = -(520 + math.random() * 620),
					spin = (math.random() - 0.5) * 700,
				}
			end
		end
		ctx.after(1.35, function()
			Bus.fire("Sound", "cheer")
		end)
		ctx.after(2.7, ctx.finish)
	end
	allPlaced = function()
		if info.failover and not dead then
			failover()
		else
			busy = true
			ctx.after(0.55, party)
		end
	end

	-- Every frame. Goes on behind the result card, until the host of the game clears the world. ---
	local function hoverNow()
		local now = if busy or dragged then nil else find()
		if now ~= hovered then
			local old = hovered
			if old and old ~= dragged and not old.block.host then
				rest(old)
			end
			hovered = now
			if now and not now.block.host then
				rest(now, 0.12)
			end
		end
	end
	local function thousand(n: number): string
		return if n < 1000 then tostring(n) else string.format("%d %03d", n // 1000, n % 1000)
	end
	local function frame(delta: number)
		clock += delta
		for _, view in views do
			view.move.update(delta, calm)
			-- lights start one after the other
			local boot = view.boot
			if boot then
				view.boot = boot + delta
				for k, led in view.leds do
					local mine = boot - 0.2 - k * 0.12
					led.Color = if mine < 0
						then C.off
						elseif mine < 0.3 then C.gold
						elseif (clock * (1.1 + k * 0.23) + view.block.id * 0.37) % 1 < 0.12 then C.off
						else C.green
				end
			end
			-- glow of the face: snap, hover, help, party
			local glow = math.max(BoardKit.step(view.glow, delta), 0) * 0.75
			if view == hovered or view == dragged then
				glow = math.max(glow, 0.16)
			end
			if view == helpBlock and view ~= dragged then
				glow = math.max(glow, 0.3 + 0.25 * math.sin(clock * 7))
			end
			if over then
				local t = (clock - overAt - view.move.x.value * 0.012) * 2
				glow = math.max(glow, 0.65 * math.max(0, 1 - (t % 1) * 1.7))
			end
			local color = view.colour.face:Lerp(C.white, math.clamp(glow, 0, 1))
			if view.plates[1].Color ~= color then
				for _, plate in view.plates do
					plate.Color = color
				end
			end
		end
		for index, one in hosts do
			local share = BoardKit.step(one.share, delta)
			local isDead = dead == index and one.grid:GetAttribute("Dead") == true
			local w = one.screen.Size.X.Offset - 24
			one.bar.Size = UDim2.fromOffset(math.clamp(share, 0.01, 1) * w, 16)
			one.bar.BackgroundColor3 = if share > 0.93 then C.gold else C.green
			local beat = if over then math.max(0, 1 - ((clock - overAt) * 2 % 1) * 1.6) else 0
			for k, lamp in one.lamps do
				local on = k <= share * #one.lamps + 0.3 and share > 0.02
				lamp.Color = if not on
					then C.off
					else (if k > 10 then C.gold else C.green):Lerp(C.white, beat * 0.7)
				lamp.Material = if on then NEON else Enum.Material.SmoothPlastic
			end
			local wish = if isDead then 0 else 2 + share * 16
			one.speed += (wish - one.speed) * math.min(delta * 2, 1)
			one.spin -= one.speed * delta
			for k, fan in one.fans do
				fan.pose(
					CFrame.new(
						one.x + one.host.cols * slot / 2 + SIDE - 0.5 - (k - 1) * 0.86,
						TOP - HEAD / 2,
						FRONT + 0.1
					) * CFrame.Angles(0, 0, one.spin + k)
				)
			end
			if dead == index and not isDead then
				-- it coughs
				local flick = math.sin(clock * 47) > 0
				one.light.Color, one.light.Brightness = C.orange, if flick then 3 else 0.6
				one.screen.BackgroundColor3 = if flick then Color3.fromHex("#5A2A08") else C.black
			else
				one.light.Color = if isDead then C.orange else C.glow
				one.light.Brightness = if isDead then 0.25 else 0.3 + share * 0.5 + beat * 1.6
			end
		end
		if rolling > 0 then
			rolling -= delta
			for k, roller in rollers do
				local side = if k % 2 == 1 then -1 else 1
				local belt = BELTS[(k + 1) // 2]
				roller.pose(
					CFrame.new(side * 10.3, belt.y - 0.33, belt.z + 0.76) * CFrame.Angles(0, 0, -clock * 9)
				)
			end
		end
		local wave = 0.3 + 0.18 * math.sin(clock * 8)
		for _, tile in ghost do
			if tile.Transparency < 1 then
				tile.Transparency = wave
			end
		end
		for _, tile in golden do
			if tile.Transparency < 1 then
				tile.Transparency = wave + 0.05
			end
		end
		for k, one in smoke do
			one.age += delta
			local source = hosts[dead or 1]
			local t = one.age / one.life
			if one.age > 0 then
				if t >= 1 then
					-- after the first cloud only thin smoke, and none at the end
					one.age = if over or k > 4 and (lunch or late) then -1e6 else -k * 0.35
					one.part.Transparency = 1
				else
					local wide = 0.8 + t * 2
					one.part.Size = Vector3.new(wide, wide, wide)
					one.part.Transparency = 0.3 + t * 0.7
					one.part.CFrame = board.at
						* CFrame.new(one.x + one.drift * t, source.top - 2.5 + t * 5, 1.3 + t * 0.5)
				end
			end
		end
		if sign then
			sign.update(delta, calm)
		end
		if uptimeSign then
			uptimeSign.update(delta, calm)
		end
		if uptime then
			local t = math.clamp((clock - overAt - 0.2) / 1.5, 0, 1)
			local days = math.floor(9999 * t ^ 2.2 + 0.5)
			local text = string.format(TEXT.days, thousand(days))
			if uptime.Text ~= text then
				uptime.Text = text
			end
		end
		for _, bit in confetti do
			local t = clock - overAt
			bit.label.Position = UDim2.fromOffset(bit.x + bit.vx * t, bit.y + bit.vy * t + 420 * t * t)
			bit.label.Rotation = bit.spin * t
			bit.label.TextTransparency = math.clamp((t - 1.9) / 0.6, 0, 1)
		end
	end
	local connection = RunService.RenderStepped:Connect(frame)
	ctx.cleanup(function()
		connection:Disconnect()
	end)

	local shown = -1
	ctx.every(function(delta: number)
		hoverNow()
		if dragged then
			moveDragged(dragged, delta)
		elseif not busy then
			idle += delta
			if not helpBlock and idle > (if dead then 14 else 20) then
				idle = 0
				help()
			end
		end
		if lunch then
			lunch -= delta
			local left = math.max(math.ceil(lunch), 0)
			if left ~= shown and lunchText then
				shown = left
				lunchText.Text = string.format("0:%02d", left)
				lunchText.TextColor3 = if left <= 10 then C.red else C.ink
				lunchFill.Size = UDim2.fromOffset(86, math.max(112 * left / (info.failover or 1), 1))
				if left <= 5 and left > 0 then
					Bus.fire("Sound", "step")
				end
			end
			if lunch <= 0 then
				lunch = nil
				late = true
				lunchSub.Text = TEXT.lateSub
				ctx.mistake(TEXT.late)
			end
		end
	end)
	for i, view in views do
		ctx.after(0.05 + i * 0.07, function()
			if view ~= dragged and not view.block.host then
				rest(view)
			end
		end)
	end

	ctx.progress(0)
	ctx.status(TEXT.start[ctx.level])
end

return { play = play } :: TaskCtx.Task
