--!strict
--[[
Wall Builder: hang the panels of a video wall. Rules: shared/tasks/WallBuilderLogic, pictures: WallPictures.
Everything stands on the Board of the station. Panels wait on two carts, the mouse drags them to the frame.
For the robot: the models Panel1.. carry the attributes Cell, Turn, Broken, State; Slot1.. are the cells, Crate the repair box.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("WallBuilderLogic"))
local Pictures = require(Shared.tasks:WaitForChild("WallPictures"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = "Find the place of each panel.",
	startTurn = "Some panels stand on their head. R or right click turns them.",
	startBroken = "Two panels are broken. They go into the repair crate, not on the wall.",
	left = "%d panels to go.",
	last = "The last one. No pressure.",
	place = {
		"This piece belongs somewhere else.",
		"Looks like modern art. Try another place.",
		"Not here. The picture disagrees.",
	},
	turn = { "Right place, wrong way up.", "Good place. Now turn it.", "Almost. It stands on its head." },
	broken = "This panel is broken. Into the crate, please.",
	fine = "This one is fine. It is only shy.",
	crated = "Good eye!",
	good = {
		"Sits like a glove.",
		"Click!",
		"Straight as a spirit level.",
		"Beautiful.",
		"Not one fingerprint.",
	},
	peek = "PEEK",
	peekKey = "Press P",
	crate = "REPAIR",
	dark = "And now ...",
	awake = "%s. Three and a half meters of it.",
}
local COLORS = {
	body = Color3.fromHex("#15181C"),
	steel = Color3.fromHex("#9AA2AD"),
	steelDark = Color3.fromHex("#565E69"),
	mount = Color3.fromHex("#3C444F"),
	cart = Color3.fromHex("#4A525E"),
	rubber = Color3.fromHex("#1C1F24"),
	red = Color3.fromHex("#E4003B"),
	green = Color3.fromHex("#3DD68C"),
	white = Color3.fromHex("#FFFFFF"),
	crate = Color3.fromHex("#E0A030"),
	crateDark = Color3.fromHex("#B87A1C"),
	black = Color3.fromHex("#050607"),
}
local TESTS = {
	Color3.fromHex("#FF2A2A"),
	Color3.fromHex("#22E04B"),
	Color3.fromHex("#2A55FF"),
	Color3.fromHex("#FFFFFF"),
}
local S = BoardKit.S
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local THICK = 0.24 -- of a panel, studs
local BEZEL = 0.07
local TRAY_Z = 0.5
local DRAG_Z = 1.7
local MIDDLE_Y = -0.16 * S -- the header of the game hides the top of the board
local DIM = 0.45

type View = {
	panel: Logic.Panel,
	prop: BoardKit.Prop,
	home: Vector3,
	rest: number, -- size on the cart
	x: BoardKit.Spring,
	y: BoardKit.Spring,
	z: BoardKit.Spring,
	size: BoardKit.Spring,
	roll: BoardKit.Spring, -- quarter turns
	pitch: BoardKit.Spring,
	yaw: BoardKit.Spring,
	shade: Frame,
	test: Frame,
	gui: SurfaceGui,
	led: BasePart,
	glitch: { Frame },
	screw: number?, -- 0..1 while the screws turn in
	awake: boolean, -- moves, so it has to be posed
}

local lastPicture: number? = nil

local function pick(ctx: TaskCtx.Ctx, list: { string }): string
	return list[ctx.random:NextInteger(1, #list)]
end

local function play(ctx: TaskCtx.Ctx)
	local info = Logic.levels[ctx.level]
	local round = Logic.deal(ctx.level, function()
		return ctx.random:NextNumber()
	end, lastPicture)
	lastPicture = round.picture
	local picture = Pictures.list[round.picture]
	local gloves = ctx.tools.MSol == true
	local board = BoardKit.open(ctx, 7.6, 3.6, 2.1)
	ctx.camera(BoardKit.view(board, 0, 5.6), 0.6)

	local wide = info.panel * S
	local high = wide * (info.view.h / info.rows) / (info.view.w / info.cols)
	local wallW, wallH = wide * info.cols, high * info.rows
	local busy = false -- the final moment runs
	local clock = 0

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
	local steel = { Color = COLORS.steel, Material = METAL }
	local steelDark = { Color = COLORS.steelDark, Material = METAL }

	-- work light, goes down when the wall wakes up
	local lamps: { PointLight } = {}
	for i = -1, 1 do
		local lamp = part("Lamp", 0.2, 0.2, 0.2, i * 8, 1.5 * S, 7, { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 22, 1.1, Color3.fromHex("#FFF1E0")
		light.Parent = lamp
		lamps[i + 2] = light
	end

	-- The frame -------------------------------------------------------------------------------
	local ghost: { BasePart } = {}
	do
		local top = MIDDLE_Y + wallH / 2
		local tall = top - board.floor
		for i = 0, info.cols do
			local x = -wallW / 2 + i * wide
			local edge = i == 0 or i == info.cols
			part(
				"Post",
				if edge then 0.26 else 0.16,
				tall + 0.1,
				0.22,
				x,
				board.floor + tall / 2,
				-0.5,
				if edge then steel else steelDark
			)
			if edge then
				part("Foot", 0.34, 0.2, 3, x, board.floor + 0.1, 0.1, steelDark)
				part("Cap", 0.38, 0.12, 0.34, x, top + 0.14, -0.5, { Color = COLORS.red })
			end
		end
		for i = 0, info.rows do
			local y = top - i * high
			part("Rail", wallW + 0.2, 0.14, 0.16, 0, y, -0.34, steel)
		end
		part("Beam", wallW + 0.26, 0.2, 0.2, 0, board.floor + 0.55, -0.5, steelDark)
		for _, i in { -1, 1 } do
			part(
				"Border",
				0.1,
				wallH + 0.3,
				0.3,
				i * (wallW / 2 + 0.1),
				MIDDLE_Y,
				0.02,
				{ Color = COLORS.rubber, Material = METAL }
			)
			part(
				"Border",
				wallW + 0.3,
				0.1,
				0.3,
				0,
				MIDDLE_Y + i * (wallH / 2 + 0.1),
				0.02,
				{ Color = COLORS.rubber, Material = METAL }
			)
		end
		for cell = 1, info.cols * info.rows do
			local cx, cy = Logic.place(ctx.level, cell)
			local x, y = cx * wide, MIDDLE_Y + cy * high
			local slot =
				part("Slot" .. cell, wide - 0.16, high - 0.16, 0.06, x, y, -0.28, { Color = COLORS.mount })
			local gui = BoardKit.screen(slot, 400, math.round(400 * high / wide), 0.9)
			local h = 400 * high / wide
			for _, corner in { { 26, 26 }, { 374, 26 }, { 26, h - 26 }, { 374, h - 26 } } do
				UIKit.box(gui, corner[1], corner[2], 22, 22, COLORS.rubber, { c = true, rr = 0.5 })
				UIKit.box(gui, corner[1], corner[2], 10, 10, COLORS.steel, { c = true, rr = 0.5 })
			end
			UIKit.box(gui, 200, h / 2, 120, 64, COLORS.rubber, { c = true, r = 10 })
			UIKit.box(gui, 200, h / 2, 84, 12, COLORS.steelDark, { c = true, r = 4 })
			UIKit.box(gui, 160, h / 2 + 20, 10, 10, COLORS.red, { c = true, rr = 0.5 })
			slot:SetAttribute("Cell", cell)
		end
		for i = 1, 5 do
			ghost[i] = part(
				"Ghost",
				1,
				1,
				0.1,
				0,
				0,
				0.12,
				{ Color = COLORS.white, Material = NEON, Transparency = 1 }
			)
		end
	end
	local ghostCell: number? = nil
	local function showGhost(cell: number?)
		if cell == ghostCell then
			return
		end
		ghostCell = cell
		if cell then
			Bus.fire("Sound", "step")
			local cx, cy = Logic.place(ctx.level, cell)
			local x, y = cx * wide, MIDDLE_Y + cy * high
			local bars = {
				{ wide, 0.09, 0, high / 2 - 0.05 },
				{ wide, 0.09, 0, -high / 2 + 0.05 },
				{ 0.09, high, -wide / 2 + 0.05, 0 },
				{ 0.09, high, wide / 2 - 0.05, 0 },
				{ wide - 0.2, high - 0.2, 0, 0 },
			}
			for i, bar in bars do
				ghost[i].Size = Vector3.new(bar[1], bar[2], 0.05)
				ghost[i].CFrame = board.at * CFrame.new(x + bar[3], y + bar[4], if i == 5 then -0.1 else 0.12)
			end
		else
			for _, bit in ghost do
				bit.Transparency = 1
			end
		end
	end

	-- The carts -------------------------------------------------------------------------------
	local cols = if ctx.level == 1 then 1 else 2
	local rows = if ctx.level == 1 then 3 elseif ctx.level == 2 then 2 else 4
	local sideFrom = wallW / 2 + 0.45
	local sideTo = board.size.X / 2 - 0.05
	local cellW = (sideTo - sideFrom) / cols
	local shelfTop, shelfBottom = 1.42 * S, board.floor + 0.8
	local cellH = (shelfTop - shelfBottom) / rows
	local rest = math.min((cellW - 0.2) / wide, (cellH - 0.24) / high, 0.86)
	local spots: { Vector3 } = {} -- left cart row by row, then the right one; the lowest outer cells stay free
	for side = -1, 1, 2 do
		local middle = side * (sideFrom + sideTo) / 2
		local width = sideTo - sideFrom
		for i = -1, 1, 2 do
			part(
				"CartPost",
				0.16,
				shelfTop - board.floor - 0.5,
				0.16,
				middle + i * (width / 2 - 0.02),
				(shelfTop + board.floor) / 2 + 0.2,
				0.1,
				steel
			)
			for z = -1, 1, 2 do
				local x = middle + i * (width / 2 - 0.35)
				BoardKit.part(
					board,
					"Wheel",
					Vector3.new(0.2, 0.44, 0.44),
					CFrame.new(x, board.floor + 0.22, 0.4 + z * 0.7),
					{
						Shape = Enum.PartType.Cylinder,
						Color = COLORS.rubber,
					}
				)
			end
		end
		part(
			"CartBase",
			width,
			0.18,
			2,
			middle,
			board.floor + 0.52,
			0.4,
			{ Color = COLORS.cart, Material = METAL }
		)
		part("CartTop", width, 0.12, 0.2, middle, shelfTop + 0.02, 0.1, { Color = COLORS.red })
		for row = 1, rows do
			local y = shelfTop - row * cellH
			if row < rows then
				part(
					"Shelf",
					width - 0.1,
					0.1,
					0.62,
					middle,
					y + 0.02,
					0.3,
					{ Color = COLORS.cart, Material = METAL }
				)
				part("Lip", width - 0.1, 0.16, 0.06, middle, y + 0.08, 0.64, { Color = COLORS.rubber })
			end
			for col = 1, cols do
				local x = side * (sideFrom + (col - 0.5) * cellW)
				if not (row == rows and col == cols) then
					table.insert(spots, Vector3.new(x, y + 0.14 + high * rest / 2, TRAY_Z))
				end
			end
		end
	end
	local cornerX = sideFrom + (cols - 0.5) * cellW

	-- The preview -----------------------------------------------------------------------------
	local peekLeft = 0
	local previewShade: Frame
	local previewW = math.min(cellW - 0.2, (cellH - 0.3) * info.view.w / info.view.h)
	local previewH = previewW * info.view.h / info.view.w
	local previewSpot = Vector3.new(-cornerX, shelfBottom + 0.22 + previewH / 2, TRAY_Z)
	do
		local lean = CFrame.new(previewSpot) * CFrame.Angles(math.rad(-5), 0, 0)
		BoardKit.part(
			board,
			"PreviewBody",
			Vector3.new(previewW + 0.2, previewH + 0.2, 0.14),
			lean,
			{ Color = COLORS.white }
		)
		local screen = BoardKit.part(
			board,
			"Preview",
			Vector3.new(previewW, previewH, 0.05),
			lean * CFrame.new(0, 0, 0.09),
			{ Color = COLORS.black }
		)
		part(
			"PreviewFoot",
			previewW * 0.5,
			0.12,
			0.8,
			previewSpot.X,
			shelfBottom + 0.02,
			0.4,
			{ Color = COLORS.white }
		)
		local gui = BoardKit.screen(screen, 480, math.round(480 * previewH / previewW))
		local v = info.view
		BoardKit.draw(gui, round.shapes, v.x, v.y, v.w, v.h, 480)
		previewShade = UIKit.box(gui, 0, 0, 480, 480, COLORS.black, { t = 1, z = 5 })
		local sign = UIKit.label({
			Position = UDim2.fromScale(0, 0.2),
			Size = UDim2.fromScale(1, 0.35),
			Text = if info.peek then TEXT.peek else "",
			TextSize = 92,
			TextXAlignment = Enum.TextXAlignment.Center,
			heavy = true,
			Parent = previewShade,
		})
		sign.TextTransparency = 1
		local sub = UIKit.label({
			Position = UDim2.fromScale(0, 0.46),
			Size = UDim2.fromScale(1, 0.25),
			Text = if info.peek then TEXT.peekKey else "",
			TextColor3 = UIKit.colors.muted,
			TextSize = 64,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = previewShade,
		})
		sub.TextTransparency = 1
	end
	local previewOn = true
	local function preview(on: boolean)
		if on == previewOn then
			return
		end
		previewOn = on
		UIKit.tween(previewShade, 0.25, { BackgroundTransparency = if on then 1 else 0 })
		for _, label in previewShade:GetChildren() do
			UIKit.tween(label, 0.25, { TextTransparency = if on then 1 else 0 })
		end
	end
	local function peek()
		if not busy and info.peek and not previewOn then
			peekLeft = 3
			Bus.fire("Sound", "beep")
			preview(true)
		end
	end
	if info.peek then
		peekLeft = info.peek
	end

	-- The repair crate, or a toolbox where nothing is broken ----------------------------------
	local crateX = cornerX
	local crateW, crateH = cellW - 0.3, cellH * 0.62
	local crateCount: TextLabel? = nil
	local crateGlow: BasePart? = nil
	local crated = 0
	if info.broken > 0 then
		local floor = shelfBottom
		local front =
			part("Crate", crateW, crateH, 0.12, crateX, floor + crateH / 2, 1.5, { Color = COLORS.crate })
		part(
			"CrateBack",
			crateW,
			crateH * 1.1,
			0.1,
			crateX,
			floor + crateH * 0.55,
			0.3,
			{ Color = COLORS.crateDark }
		)
		part("CrateBase", crateW, 0.1, 1.2, crateX, floor + 0.05, 0.9, { Color = COLORS.crateDark })
		for i = -1, 1, 2 do
			part(
				"CrateSide",
				0.1,
				crateH,
				1.2,
				crateX + i * (crateW / 2 - 0.05),
				floor + crateH / 2,
				0.9,
				{ Color = COLORS.crateDark }
			)
			part(
				"CrateRib",
				0.24,
				crateH + 0.06,
				0.06,
				crateX + i * (crateW / 2 - 0.12),
				floor + crateH / 2,
				1.58,
				{ Color = COLORS.crateDark }
			)
		end
		crateGlow = part("CrateGlow", crateW + 0.1, 0.1, 0.16, crateX, floor + crateH + 0.02, 1.5, {
			Color = COLORS.white,
			Material = NEON,
			Transparency = 1,
		})
		local gui = BoardKit.screen(front, 400, math.round(400 * crateH / crateW), 0.6)
		UIKit.label({
			Position = UDim2.fromScale(0, 0.12),
			Size = UDim2.fromScale(1, 0.42),
			Text = TEXT.crate,
			TextColor3 = COLORS.body,
			TextSize = 84,
			TextXAlignment = Enum.TextXAlignment.Center,
			heavy = true,
			Parent = gui,
		})
		crateCount = UIKit.label({
			Position = UDim2.fromScale(0, 0.52),
			Size = UDim2.fromScale(1, 0.38),
			Text = "0 / " .. info.broken,
			TextColor3 = COLORS.body,
			TextSize = 70,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = gui,
		})
	else
		local y = shelfBottom
		part("Toolbox", 2, 0.8, 0.9, crateX, y + 0.4, 0.55, { Color = COLORS.red })
		part("ToolboxLid", 2.06, 0.2, 0.96, crateX, y + 0.9, 0.55, { Color = UIKit.colors.redDark })
		part("ToolboxGrip", 0.9, 0.1, 0.14, crateX, y + 1.2, 0.55, { Color = COLORS.rubber })
		for i = -1, 1, 2 do
			part("ToolboxGrip", 0.1, 0.26, 0.14, crateX + i * 0.4, y + 1.08, 0.55, { Color = COLORS.rubber })
			part("ToolboxLock", 0.2, 0.26, 0.06, crateX + i * 0.6, y + 0.78, 1.03, steel)
		end
	end

	-- The panels ------------------------------------------------------------------------------
	local views: { View } = {}
	for i, panel in round.panels do
		local prop = BoardKit.prop(board, "Panel" .. i)
		prop.add("Body", Vector3.new(wide - 0.03, high - 0.03, THICK), CFrame.new(), { Color = COLORS.body })
		prop.add("Backplate", Vector3.new(wide * 0.72, high * 0.6, 0.1), CFrame.new(0, 0, -0.16), steelDark)
		for k = -1, 1, 2 do
			prop.add(
				"Handle" .. k,
				Vector3.new(0.12, high * 0.34, 0.1),
				CFrame.new(k * wide * 0.24, 0, -0.36),
				{ Color = COLORS.red }
			)
			prop.add(
				"GripA" .. k,
				Vector3.new(0.12, 0.1, 0.18),
				CFrame.new(k * wide * 0.24, high * 0.15, -0.27),
				steel
			)
			prop.add(
				"GripB" .. k,
				Vector3.new(0.12, 0.1, 0.18),
				CFrame.new(k * wide * 0.24, -high * 0.15, -0.27),
				steel
			)
		end
		local screen = prop.add(
			"Screen",
			Vector3.new(wide - BEZEL * 2, high - BEZEL * 2, 0.04),
			CFrame.new(0, 0, THICK / 2 + 0.01),
			{ Color = COLORS.black }
		)
		local led = prop.add(
			"Led",
			Vector3.new(0.16, 0.04, 0.04),
			CFrame.new(wide / 2 - 0.3, -high / 2 + 0.035, THICK / 2),
			{
				Color = COLORS.red,
				Material = NEON,
			}
		)
		local pixels = 480
		local tall = math.round(pixels * (high - BEZEL * 2) / (wide - BEZEL * 2))
		local gui = BoardKit.screen(screen, pixels, tall)
		local x, y, w, h = Logic.piece(ctx.level, panel.cell)
		BoardKit.draw(gui, Pictures.cut(round.shapes, x, y, w, h), x, y, w, h, pixels)
		local glitch: { Frame } = {}
		if panel.broken == "stripe" then
			UIKit.box(gui, 150, 0, 58, tall, COLORS.black, { z = 3 })
			for k, c in { "#19F0FF", "#FF2BD6", "#4DFF3D", "#FFFFFF" } do
				glitch[k] = UIKit.box(gui, 128 + k * 22, 0, 6, tall, Color3.fromHex(c), { z = 4 })
			end
		elseif panel.broken == "cast" then
			UIKit.box(gui, 0, 0, pixels, tall, Color3.fromHex("#14FF3C"), { t = 0.42, z = 3 })
			for k = 1, 3 do
				glitch[k] =
					UIKit.box(gui, 0, tall * k / 4, pixels, 12, Color3.fromHex("#D6FFD0"), { t = 0.3, z = 4 })
			end
		end
		-- a soft light on the glass
		UIKit.box(gui, 0, 0, pixels, tall * 0.5, COLORS.white, { z = 6, dir = 90, fade = { 0.88, 1 } })
		local shade = UIKit.box(gui, 0, 0, pixels, tall, COLORS.black, { t = 1, z = 7 })
		local test = UIKit.box(gui, 0, 0, pixels, tall, COLORS.white, { t = 1, z = 8 })
		local spot = spots[i]
		-- 4 or 6 panels: two short rows look better than one full cart and one empty one
		if ctx.level < 3 then
			local half = #round.panels / 2
			spot = spots[if i <= half then i else i - half + cols * rows - 1]
		end
		local view: View = {
			panel = panel,
			prop = prop,
			home = spot,
			rest = rest,
			x = BoardKit.spring(spot.X, 300, 26),
			y = BoardKit.spring(spot.Y, 300, 26),
			z = BoardKit.spring(spot.Z, 260, 24),
			size = BoardKit.spring(rest, 260, 22),
			roll = BoardKit.spring(panel.turn, 320, 19),
			pitch = BoardKit.spring(-6, 160, 16),
			yaw = BoardKit.spring(if ctx.reducedMotion then 0 else 180, 90, 13),
			shade = shade,
			test = test,
			gui = gui,
			led = led,
			glitch = glitch,
			awake = true,
		}
		view.yaw.goal = if ctx.reducedMotion then 0 else 180
		views[i] = view
		prop.model:SetAttribute("Cell", panel.cell)
		prop.model:SetAttribute("Turn", panel.turn)
		prop.model:SetAttribute("Broken", panel.broken ~= nil)
		prop.model:SetAttribute("State", "tray")
		-- they turn their faces to the player one after the other
		ctx.after(0.1 + i * 0.05, function()
			view.yaw.goal = 0
			view.awake = true
		end)
	end

	local dragged: View? = nil
	local hovered: View? = nil
	local grab = Vector2.zero
	local lastX, lastY = 0, 0
	local overCrate = false

	local function goHome(view: View)
		view.x.goal, view.y.goal, view.z.goal = view.home.X, view.home.Y, view.home.Z
		view.size.goal = view.rest
		view.pitch.goal, view.yaw.goal = -6, 0
		view.awake = true
	end
	local function spark(x: number, y: number, how: any)
		local at = BoardKit.toStage(ctx, board, Vector3.new(x, y, 0.4))
		UIKit.burst(ctx.stage, at.X, at.Y, how)
	end
	local function blink(view: View)
		view.test.BackgroundColor3 = COLORS.red
		view.test.BackgroundTransparency = 0.25
		UIKit.tween(view.test, 0.55, { BackgroundTransparency = 1 })
	end

	local finale: () -> ()
	local function counted()
		local left = Logic.left(round)
		ctx.progress(1 - left / #round.panels)
		if left == 0 then
			busy = true
			ctx.after(1, finale)
		elseif left == 1 then
			ctx.status(TEXT.last)
		else
			ctx.status(string.format(TEXT.left, left))
		end
	end

	local function addScrews(view: View)
		for k, at in { { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 } } do
			local x, y = at[1] * (wide / 2 - 0.13), at[2] * (high / 2 - 0.13)
			local props = { Color = COLORS.steel, Material = METAL, Shape = Enum.PartType.Cylinder }
			view.prop.add("Screw" .. k, Vector3.new(0.1, 0.2, 0.2), CFrame.new(x, y, 0.6), props)
			view.prop.add(
				"Cut" .. k,
				Vector3.new(0.02, 0.16, 0.04),
				CFrame.new(x, y, 0.65),
				{ Color = COLORS.body }
			)
		end
		view.screw = 0
	end
	local function poseScrews(view: View)
		local t = view.screw or 1
		for k, at in { { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 } } do
			local mine = math.clamp(t * 1.6 - k * 0.15, 0, 1)
			local x, y = at[1] * (wide / 2 - 0.13), at[2] * (high / 2 - 0.13)
			local z = THICK / 2 + 0.05 + (1 - mine) * 0.7
			local turn = CFrame.Angles(0, 0, -mine * 4.25 * math.pi)
			view.prop.move("Screw" .. k, CFrame.new(x, y, z) * turn * CFrame.Angles(0, math.pi / 2, 0))
			view.prop.move("Cut" .. k, CFrame.new(x, y, z + 0.045) * turn)
		end
	end

	local function lock(view: View, cell: number)
		local cx, cy = Logic.place(ctx.level, cell)
		view.x.goal, view.y.goal, view.z.goal = cx * wide, MIDDLE_Y + cy * high, 0.1
		view.size.goal, view.pitch.goal, view.yaw.goal = 1, 0, 0
		view.awake = true
		view.prop.model:SetAttribute("State", "wall")
		ctx.good(if ctx.random:NextNumber() < 0.45 then pick(ctx, TEXT.good) else nil)
		counted()
		ctx.after(0.18, function()
			Bus.fire("Sound", "plug")
			spark(cx * wide, MIDDLE_Y + cy * high, { count = 12, speed = 240, life = 0.45, size = 6 })
			addScrews(view)
		end)
		for i, colour in TESTS do
			ctx.after(0.42 + i * 0.09, function()
				view.test.BackgroundColor3 = colour
				view.test.BackgroundTransparency = 0
			end)
		end
		ctx.after(0.9, function()
			view.led.Color = COLORS.green
			view.shade.BackgroundTransparency = 0
			UIKit.tween(view.test, 0.15, { BackgroundTransparency = 1 })
			UIKit.tween(view.shade, 0.45, { BackgroundTransparency = DIM })
		end)
	end

	local function intoCrate(view: View)
		if Logic.repair(view.panel) then
			crated += 1
			view.prop.model:SetAttribute("State", "crate")
			local k = math.min((crateW - 0.4) / wide, 0.8)
			view.size.goal = k
			view.x.goal = crateX
			view.y.goal = shelfBottom + high * k / 2 + 0.12
			view.z.goal = 0.55 + crated * 0.3
			view.pitch.goal, view.yaw.goal = -4, 0
			view.roll.goal += if crated == 1 then 0.03 else -0.04
			view.awake = true
			if crateCount then
				crateCount.Text = crated .. " / " .. info.broken
			end
			ctx.good(TEXT.crated)
			ctx.after(0.2, function()
				Bus.fire("Sound", "locked")
				view.shade.BackgroundTransparency = 0.5
			end)
			counted()
		else
			blink(view)
			goHome(view)
			ctx.mistake(TEXT.fine)
		end
	end

	local function find(): View?
		local best: View? = nil
		for _, view in views do
			if view.panel.state == "tray" and view ~= dragged then
				local at = board.hit(view.z.value + THICK / 2)
				local k = view.size.value / 2
				if
					math.abs(at.X - view.x.value) < wide * k + 0.04
					and math.abs(at.Y - view.y.value) < high * k + 0.04
				then
					if not best or view.z.value > best.z.value then
						best = view
					end
				end
			end
		end
		return best
	end
	local function onPreview(): boolean
		local at = board.hit(TRAY_Z)
		return math.abs(at.X - previewSpot.X) < previewW / 2 and math.abs(at.Y - previewSpot.Y) < previewH / 2
	end

	local function drop()
		local view = dragged
		if not view then
			return
		end
		dragged = nil
		local cell = ghostCell
		showGhost(nil)
		if overCrate then
			overCrate = false
			intoCrate(view)
			return
		elseif cell then
			local answer = Logic.hang(round, view.panel, cell)
			if answer == "ok" then
				lock(view, cell)
				return
			end
			blink(view)
			goHome(view)
			ctx.mistake(
				if answer == "broken"
					then TEXT.broken
					elseif answer == "turn" then pick(ctx, TEXT.turn)
					else pick(ctx, TEXT.place)
			)
			return
		end
		goHome(view)
		Bus.fire("Sound", "step")
	end
	local function turn()
		local view = dragged or hovered
		if busy or not view or view.panel.state ~= "tray" or not info.turns then
			return
		end
		Logic.turn(view.panel)
		view.roll.goal += 1
		view.awake = true
		view.prop.model:SetAttribute("Turn", view.panel.turn)
		Bus.fire("Sound", "click")
	end

	ctx.key(Enum.KeyCode.R, turn)
	ctx.key(Enum.KeyCode.P, peek)
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if busy then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			turn()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not dragged then
			local view = find()
			if view then
				dragged = view
				local at = board.hit(view.z.value + THICK / 2)
				grab = Vector2.new(view.x.value - at.X, view.y.value - at.Y) / view.size.value * 0.8
				lastX, lastY = at.X, at.Y
				view.awake = true
				Bus.fire("Sound", "click")
			elseif onPreview() then
				peek()
			end
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			drop()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		local view = dragged
		if view then
			dragged = nil
			overCrate = false
			showGhost(nil)
			goHome(view)
		end
	end)

	local function moveDragged(view: View, delta: number)
		local at = board.hit(0.1)
		local target = at + grab
		local cell = Logic.snap(round, target.X / wide, (target.Y - MIDDLE_Y) / high, gloves)
		overCrate = info.broken > 0
			and math.abs(at.X - crateX) < crateW * (if gloves then 0.75 else 0.6)
			and at.Y < shelfBottom + crateH * 1.5
			and at.Y > board.floor - 1
		if overCrate then
			cell = nil
			target = target:Lerp(Vector2.new(crateX, shelfBottom + crateH * 1.3), 0.5)
		end
		showGhost(cell)
		local z = DRAG_Z
		if cell then
			local cx, cy = Logic.place(ctx.level, cell)
			target = target:Lerp(Vector2.new(cx * wide, MIDDLE_Y + cy * high), if gloves then 0.65 else 0.35)
			z = 0.9
		end
		-- closer to the player, but it still covers the same spot of the wall
		local eye = board.eye()
		local k = (eye.Z - z) / (eye.Z - 0.1)
		view.x.goal = eye.X + (target.X - eye.X) * k
		view.y.goal = eye.Y + (target.Y - eye.Y) * k
		view.z.goal = z
		view.size.goal = if overCrate then 0.75 else 1
		-- tilt with the movement
		local vx, vy = (at.X - lastX) / math.max(delta, 1 / 240), (at.Y - lastY) / math.max(delta, 1 / 240)
		lastX, lastY = at.X, at.Y
		if ctx.reducedMotion then
			view.yaw.goal, view.pitch.goal = 0, 0
		else
			view.yaw.goal = math.clamp(vx * 1.1, -26, 26)
			view.pitch.goal = math.clamp(-vy * 1.1, -22, 22)
		end
	end

	ctx.every(function(delta: number)
		clock += delta
		if info.peek and not busy and previewOn then
			peekLeft -= delta
			if peekLeft <= 0 then
				preview(false)
			end
		end
		if not busy and not dragged then
			local now = find()
			if now ~= hovered then
				if hovered and hovered.panel.state == "tray" then
					goHome(hovered)
				end
				hovered = now
				if now then
					now.z.goal = now.home.Z + 0.55
					now.size.goal = now.rest * 1.07
					now.pitch.goal = 0
					now.awake = true
				end
			end
		end
		if dragged then
			moveDragged(dragged, delta)
		end
		if ghostCell then
			for i, bit in ghost do
				bit.Transparency = if i == 5 then 0.8 + 0.08 * math.sin(clock * 7) else 0.05
			end
		end
		if crateGlow then
			crateGlow.Transparency = if overCrate then 0 else 1
		end
		for _, view in views do
			for k, line in view.glitch do
				line.Visible = (clock * (1.3 + k * 0.7) + k) % 1 < 0.75
			end
			if view.screw and view.screw < 1 then
				view.screw = math.min((view.screw :: number) + delta / 0.45, 1)
				poseScrews(view)
				view.awake = true
			end
			if view.awake then
				local moving = false
				for _, s in { view.x, view.y, view.z, view.size, view.roll, view.pitch, view.yaw } do
					if ctx.reducedMotion then
						BoardKit.set(s, s.goal)
					end
					BoardKit.step(s, delta)
					if math.abs(s.goal - s.value) > 0.002 or math.abs(s.speed) > 0.01 then
						moving = true
					else
						BoardKit.set(s, s.goal)
					end
				end
				view.prop.pose(
					CFrame.new(view.x.value, view.y.value, view.z.value)
						* CFrame.Angles(math.rad(view.pitch.value), math.rad(view.yaw.value), 0)
						* CFrame.Angles(0, 0, -view.roll.value * math.pi / 2),
					view.size.value
				)
				view.awake = moving or view == dragged or view.yaw.goal ~= 0
			end
		end
	end)

	-- The wall wakes up -----------------------------------------------------------------------
	finale = function()
		ctx.status(TEXT.dark)
		Bus.fire("Sound", "locked")
		for _, label in previewShade:GetChildren() do
			label:Destroy()
		end
		preview(false)
		for _, light in lamps do
			UIKit.tween(light, 0.3, { Brightness = 0.12 })
		end
		for _, view in views do
			if view.panel.state == "wall" then
				UIKit.tween(view.shade, 0.2, { BackgroundTransparency = 0 })
				view.led.Color = COLORS.red
			end
		end
		local v = info.view
		local w, h = wallW - BEZEL * 2, wallH - BEZEL * 2
		local pixels = 960
		local tall = math.round(pixels * h / w)
		local live = part(
			"Live",
			w,
			h,
			0.04,
			0,
			MIDDLE_Y,
			0.1 + THICK / 2 + 0.16,
			{ Color = COLORS.black, Transparency = 1 }
		)
		local gui = BoardKit.screen(live, pixels, tall)
		gui.Enabled = false
		local moving = BoardKit.draw(gui, round.shapes, v.x, v.y, v.w, v.h, pixels)
		local covers: { { frame: Frame, white: Frame, at: number } } = {}
		local fw, fh = pixels / info.cols, tall / info.rows
		for cell = 1, info.cols * info.rows do
			local col, row = (cell - 1) % info.cols, (cell - 1) // info.cols
			covers[cell] = {
				frame = UIKit.box(gui, col * fw, row * fh, fw + 1, fh + 1, COLORS.black, { z = 10 }),
				white = UIKit.box(gui, col * fw, row * fh, fw + 1, fh + 1, COLORS.white, { z = 11, t = 1 }),
				at = (col + row * 0.8) * 0.07,
			}
		end
		local line = BEZEL * 2 * pixels / w
		for col = 1, info.cols - 1 do
			UIKit.box(gui, col * fw, tall / 2, line, tall, COLORS.body, { c = true, z = 12 })
		end
		for row = 1, info.rows - 1 do
			UIKit.box(gui, pixels / 2, row * fh, pixels, line, COLORS.body, { c = true, z = 12 })
		end

		local glow = Color3.fromHex(picture.glow)
		local bar = part(
			"Sweep",
			0.14,
			wallH + 0.5,
			0.14,
			-wallW / 2,
			MIDDLE_Y,
			0.8,
			{ Color = COLORS.red, Material = NEON, Transparency = 1 }
		)
		local barLight = Instance.new("PointLight")
		barLight.Color, barLight.Range, barLight.Brightness = COLORS.red, 14, 0
		barLight.Parent = bar
		local spill = Instance.new("SurfaceLight")
		spill.Face, spill.Color, spill.Angle, spill.Range, spill.Brightness =
			Enum.NormalId.Back, glow, 140, 24, 0
		spill.Parent = live
		local rug = part("Spill", wallW * 1.5, 0.05, 9, 0, board.floor + 0.05, 4.8, { Transparency = 1 })
		local rugGui = BoardKit.screen(rug, 600, 360)
		rugGui.Face = Enum.NormalId.Top
		local rays: { Frame } = {}
		for i = 0, 11 do
			rays[i + 1] = UIKit.box(
				rugGui,
				300,
				180,
				600 - i * 42,
				360,
				glow,
				{ c = true, t = 1, dir = 90, fade = { 0.55, 1 } }
			)
		end

		local time = 0
		local woke = false
		-- goes on behind the result card, until the host clears the world
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function(delta: number)
			time += delta
			local sweep = math.clamp((time - 0.3) / 0.75, 0, 1)
			if sweep > 0 and sweep < 1 then
				bar.Transparency, barLight.Brightness = 0, 5
				bar.CFrame = board.at * CFrame.new((sweep - 0.5) * (wallW + 0.6), MIDDLE_Y, 0.8)
			elseif sweep >= 1 and not woke then
				woke = true
				bar.Transparency, barLight.Brightness = 1, 0
				gui.Enabled = true
				for _, view in views do
					if view.panel.state == "wall" then
						view.led.Color = COLORS.green
						view.gui:Destroy() -- the big picture is in front now
						for k = 1, 4 do
							view.prop.parts["Screw" .. k].Transparency = 1
							view.prop.parts["Cut" .. k].Transparency = 1
						end
					end
				end
				Bus.fire("Sound", "promotion")
				ctx.status(string.format(TEXT.awake, picture.name))
				spark(-wallW / 2, MIDDLE_Y - wallH / 2, {
					count = 26,
					speed = 620,
					life = 1.3,
					size = 11,
					up = true,
					gravity = 700,
					colors = { glow, COLORS.white, COLORS.red },
				})
				spark(wallW / 2, MIDDLE_Y - wallH / 2, {
					count = 26,
					speed = 620,
					life = 1.3,
					size = 11,
					up = true,
					gravity = 700,
					colors = { glow, COLORS.white, COLORS.red },
				})
			end
			if woke then
				local t = time - 1.05
				for _, cover in covers do
					local mine = math.clamp((t - cover.at) / 0.16, 0, 1)
					cover.frame.BackgroundTransparency = mine
					cover.white.BackgroundTransparency = if mine <= 0
						then 1
						else math.clamp(0.15 + (t - cover.at) / 0.4, 0, 1)
				end
				local bright = math.clamp(t / 0.6, 0, 1)
				spill.Brightness = bright * (2.2 + 0.15 * math.sin(time * 1.7))
				for _, ray in rays do
					ray.BackgroundTransparency = 1 - bright * 0.17
				end
				BoardKit.animate(moving, v.x, v.y, v.w, v.h, time)
			end
		end)
		ctx.cleanup(function()
			connection:Disconnect()
		end)
		if not ctx.reducedMotion then
			ctx.after(1, function()
				ctx.camera(BoardKit.view(board, 0.06 * S, 5.15), 1.3)
			end)
		end
		ctx.after(1.7, function()
			Bus.fire("Sound", "cheer")
		end)
		ctx.after(2.9, ctx.finish)
	end

	ctx.progress(0)
	ctx.status(if info.broken > 0 then TEXT.startBroken elseif info.turns then TEXT.startTurn else TEXT.start)
end

return { play = play } :: TaskCtx.Task
