--!strict
--[[
Remote Rescue: the remote session is a small light that runs through the cables of a big system map to broken devices.
Rules, maps and texts: shared/tasks/RemoteRescueLogic. Everything is built on the Board of the station.
For the robot: the folder has the attributes Phase (run, back, repair, end), Node, Moving, Clock, Relay, Map (the map as
text), Job, Needle, From, To, Swing, Awake during a repair.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("RemoteRescueLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = "Steer the light to the red device: W A S D, or hold the mouse where you want to go.",
	start2 = "Three devices need you. Wait for gaps in the traffic.",
	start3 = "Weak connection: the line is only so long. Every relay gives you a new one.",
	door = "Door %s is closed. Its switch is a round button somewhere else.",
	open = { "Door %s is open.", "Click. Door %s gives up.", "Sesame! Door %s is open." },
	relay = "New relay, full line.",
	stretched = "The line is stretched! Turn back or find a relay.",
	lost = "Connection lost. The line was too long.",
	left = "%s works again. Still broken: %d.",
	repair = {
		restart = "Hold E and let go in the green.",
		plug = "Press E when the plug is in front of the socket.",
		wake = "Knock with E, quickly. It is a deep sleeper.",
	},
	miss = {
		restart = { "Too early.", "Too long. It got scared." },
		plug = { "Missed the socket.", "That was the wall." },
	},
	free = " Again, no harm done.",
	good = { "One more time.", "Nice. And again.", "Good hands. Once more." },
	fixed = { "Fixed!", "It lives!", "Up and running!" },
	final = "The whole map wakes up ...",
}
local hex = Color3.fromHex
local COLORS = {
	panel = hex("#0C1626"),
	grid = hex("#14233A"),
	frame = hex("#2A3442"),
	tube = hex("#26394F"),
	core = hex("#456A8A"),
	lit = hex("#38CFFF"),
	green = hex("#3DD68C"),
	yellow = hex("#FFC83D"),
	red = hex("#E4003B"),
	hot = hex("#FF3B4E"),
	white = hex("#FFFFFF"),
	ink = hex("#1A1D21"),
	soft = hex("#9FB3C8"),
	orange = hex("#FF8A3D"),
	steel = hex("#98A1AD"),
	night = hex("#1C2D45"),
	black = hex("#06090F"),
}
local DOORS = {
	{ letter = "A", color = hex("#FFC83D") },
	{ letter = "B", color = hex("#B98CFF") },
	{ letter = "C", color = hex("#FF9FC2") },
}
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local CENTER = Enum.TextXAlignment.Center
local TRAIL = 16
local LIGHT_Z = 0.62

type Props = { [string]: any }
type EdgeView = {
	edge: Logic.Edge,
	tube: BasePart,
	core: BasePart,
	seen: boolean,
	lit: boolean,
	color: Color3,
	arrows: { Frame },
	arrowGui: SurfaceGui?,
}
type NodeView = { base: BasePart, core: BasePart, seen: boolean, lit: boolean, x: number, y: number }
type DeviceView = {
	prop: BoardKit.Prop,
	name: string,
	face: Face,
	alert: BasePart,
	light: PointLight,
	x: number,
	y: number,
	size: BoardKit.Spring,
	body: BasePart,
	smoke: { BasePart },
	fixed: boolean,
}
type Face = { mood: (string) -> (), look: (number, number) -> (), root: Frame }
type House = {
	parts: { BasePart },
	colors: { Color3 },
	windows: { BasePart },
	x: number,
	y: number,
	on: boolean,
	seen: boolean,
}

local box = UIKit.box
local function label(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3,
	props: Props?
): TextLabel
	local all: Props = {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = text,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = false,
		TextXAlignment = CENTER,
		TextYAlignment = Enum.TextYAlignment.Center,
		bold = true,
	}
	for key, value in props or {} do
		all[key] = value
	end
	all.Parent = parent
	return UIKit.label(all)
end

-- A face of 100 x 100 units: sad, happy, sleep, oh
local function newFace(parent: Instance, x: number, y: number, size: number, z: number): Face
	local k = size / 100
	local root = box(parent, x, y, size, size, COLORS.white, { t = 1, z = z, name = "Face" })
	local moods: { [string]: Frame } = {}
	local pupils: { Frame } = {}
	local open = box(root, 0, 0, size, size, COLORS.white, { t = 1, z = z })
	for i, side in { -1, 1 } do
		local eye = box(
			open,
			(50 + side * 21) * k,
			36 * k,
			29 * k,
			32 * k,
			COLORS.white,
			{ c = true, rr = 0.5, z = z }
		)
		pupils[i] = box(eye, 14.5 * k, 17 * k, 14 * k, 16 * k, COLORS.ink, { c = true, rr = 0.5, z = z + 1 })
	end
	local function mood(name: string, make: (Frame) -> ())
		local m = box(root, 0, 0, size, size, COLORS.white, { t = 1, z = z, name = name })
		m.Visible = false
		moods[name] = m
		make(m)
	end
	mood("sad", function(m)
		box(m, 50 * k, 78 * k, 32 * k, 7 * k, COLORS.white, { c = true, r = 3 * k, z = z })
		box(m, 35 * k, 82 * k, 14 * k, 7 * k, COLORS.white, { c = true, r = 3 * k, z = z, rot = -45 })
		box(m, 65 * k, 82 * k, 14 * k, 7 * k, COLORS.white, { c = true, r = 3 * k, z = z, rot = 45 })
	end)
	mood("happy", function(m)
		box(m, 50 * k, 76 * k, 46 * k, 26 * k, COLORS.white, { c = true, r = 13 * k, z = z })
		box(m, 50 * k, 82 * k, 24 * k, 10 * k, COLORS.red, { c = true, r = 5 * k, z = z + 1 })
	end)
	mood("oh", function(m)
		box(m, 50 * k, 77 * k, 20 * k, 24 * k, COLORS.white, { c = true, rr = 0.5, z = z })
	end)
	mood("sleep", function(m)
		for _, side in { -1, 1 } do
			box(m, (50 + side * 21) * k, 40 * k, 28 * k, 6 * k, COLORS.white, { c = true, r = 3 * k, z = z })
		end
		box(m, 50 * k, 77 * k, 14 * k, 14 * k, COLORS.white, { c = true, rr = 0.5, z = z })
	end)
	return {
		root = root,
		mood = function(name)
			open.Visible = name ~= "sleep"
			for key, m in moods do
				m.Visible = key == name
			end
		end,
		look = function(lx, ly)
			for _, pupil in pupils do
				pupil.Position = UDim2.fromOffset((14.5 + lx * 6) * k, (17 + ly * 6) * k)
			end
		end,
	}
end

local function play(ctx: TaskCtx.Ctx)
	local function rand(): number
		return ctx.random:NextNumber()
	end
	local map = Logic.deal(ctx.level, rand)
	local run = Logic.newRun(map)
	local light = Logic.newLight(map.start)
	local still = ctx.reducedMotion
	local board = BoardKit.open(ctx, 5.6, 3.2, 1.95)
	local folder = board.folder
	ctx.camera(BoardKit.view(board, 0.72, 5), 0.6)

	local function part(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		props: Props?
	): BasePart
		return BoardKit.part(board, name, Vector3.new(w, h, d), CFrame.new(x, y, z), props)
	end
	local function disc(
		name: string,
		wide: number,
		deep: number,
		x: number,
		y: number,
		z: number,
		props: Props
	)
		props.Shape = Enum.PartType.Cylinder
		return BoardKit.part(
			board,
			name,
			Vector3.new(deep, wide, wide),
			CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0),
			props
		)
	end
	local function ball(name: string, size: number, x: number, y: number, z: number, props: Props): BasePart
		props.Shape = Enum.PartType.Ball
		return part(name, size, size, size, x, y, z, props)
	end
	local function lamp(parent: Instance, color: Color3, range: number, bright: number): PointLight
		local glow = Instance.new("PointLight")
		glow.Range, glow.Brightness, glow.Color, glow.Shadows = range, bright, color, false
		glow.Parent = parent
		return glow
	end
	local function spark(x: number, y: number, how: any)
		local at = BoardKit.toStage(ctx, board, Vector3.new(x, y, LIGHT_Z))
		UIKit.burst(ctx.stage, at.X, at.Y, how)
	end
	local function pick(list: { string }): string
		return Logic.pick(rand, list)
	end

	-- Cells to studs. Level 3 has its signal bar below the map.
	local bottom = if map.tether then -4.15 else -4.45
	local stepX = 16.6 / (map.cols - 1)
	local stepY = (4.55 - bottom) / (map.rows - 1)
	local function studs(x: number, y: number): (number, number)
		return -8.2 + (x - 1) * stepX, bottom + (y - 1) * stepY
	end
	local function where(node: number): (number, number)
		return studs(Logic.place(map, node))
	end

	-- The map ---------------------------------------------------------------------------------
	part("Panel", 20, 11.4, 0.2, 0, 0, -0.35, { Color = COLORS.panel })
	for i = -9, 9 do
		part("Grid", 0.04, 11, 0.04, i * 1.05, 0, -0.24, { Color = COLORS.grid })
	end
	for i = -5, 5 do
		part("Grid", 19.6, 0.04, 0.04, 0, i * 1.05, -0.24, { Color = COLORS.grid })
	end
	for _, side in { -1, 1 } do
		part("Frame", 0.26, 11.7, 0.6, side * 10.05, 0, -0.1, { Color = COLORS.frame, Material = METAL })
		part("Frame", 20.3, 0.26, 0.6, 0, side * 5.75, -0.1, { Color = COLORS.frame, Material = METAL })
	end
	local room = part("RoomLamp", 0.2, 0.2, 0.2, 0, 1, 9, { Transparency = 1 })
	lamp(room, hex("#DCEBFF"), 26, if map.dark then 0.45 else 0.95)

	local nodes: { [number]: NodeView } = {}
	local edges: { EdgeView } = {}
	for i, edge in map.edges do
		local ax, ay = where(edge.a)
		local bx, by = where(edge.b)
		local flat = math.abs(ax - bx) > 0.01
		local x, y = (ax + bx) / 2, (ay + by) / 2
		local long = if flat then math.abs(ax - bx) else math.abs(ay - by)
		local view: EdgeView = {
			edge = edge,
			tube = part("Tube", if flat then long else 0.6, if flat then 0.6 else long, 0.22, x, y, -0.05, {
				Color = COLORS.tube,
			}),
			core = part("Core", if flat then long else 0.17, if flat then 0.17 else long, 0.08, x, y, 0.09, {
				Color = COLORS.core,
			}),
			seen = true,
			lit = false,
			color = COLORS.core,
			arrows = {},
			arrowGui = nil,
		}
		if edge.oneWay then
			local turn = math.atan2(by - ay, bx - ax)
			local plate = BoardKit.part(
				board,
				"OneWay",
				Vector3.new(1.3, 0.62, 0.05),
				CFrame.new(x, y, 0.17) * CFrame.Angles(0, 0, turn),
				{ Color = hex("#1D5FD0") }
			)
			local gui = BoardKit.screen(plate, 130, 62)
			for k = 1, 3 do
				local arrow = box(gui, 25 + (k - 1) * 40, 31, 40, 50, COLORS.white, { c = true, t = 1 })
				box(arrow, 21, 17, 26, 9, COLORS.white, { c = true, rot = 45, r = 3 })
				box(arrow, 21, 33, 26, 9, COLORS.white, { c = true, rot = -45, r = 3 })
				view.arrows[k] = arrow
			end
			view.arrowGui = gui
		end
		edges[i] = view
	end
	for node in map.nodes do
		local x, y = where(node)
		nodes[node] = {
			base = disc("Joint", 0.72, 0.24, x, y, -0.05, { Color = COLORS.tube }),
			core = disc("Dot", 0.3, 0.1, x, y, 0.1, { Color = COLORS.core }),
			seen = true,
			lit = false,
			x = x,
			y = y,
		}
	end

	-- a sleepy little world between the cables; it wakes up where the light comes by
	local houses: { House } = {}
	local walls = { hex("#F2D5A0"), hex("#E8A598"), hex("#A9CFE0"), hex("#CFE0A9"), hex("#E9E4DA") }
	for col = 1, map.cols - 1 do
		for row = 1, map.rows - 1 do
			local r = rand()
			if r < 0.62 then
				local x, y = studs(col + 0.5, row + 0.5)
				local house: House =
					{ parts = {}, colors = {}, windows = {}, x = x, y = y, on = false, seen = true }
				local function add(p: BasePart, color: Color3)
					p.Color = COLORS.night
					table.insert(house.parts, p)
					table.insert(house.colors, color)
				end
				if r < 0.42 then
					local w = 0.52 + rand() * 0.16
					add(part("House", w, 0.44, 0.24, x, y - 0.14, -0.1, {}), Logic.pick(rand, walls))
					add(
						BoardKit.part(
							board,
							"Roof",
							Vector3.new(w * 0.72, w * 0.72, 0.2),
							CFrame.new(x, y + 0.08, -0.13) * CFrame.Angles(0, 0, math.pi / 4),
							{}
						),
						hex("#B5523F")
					)
					for k = -1, 1, 2 do
						table.insert(
							house.windows,
							part(
								"Window",
								0.12,
								0.14,
								0.04,
								x + k * w * 0.23,
								y - 0.14,
								0.04,
								{ Color = COLORS.panel }
							)
						)
					end
				else
					add(part("Trunk", 0.09, 0.3, 0.09, x, y - 0.22, -0.1, {}), hex("#7A5A3C"))
					add(ball("Tree", 0.5, x, y + 0.08, -0.08, {}), hex("#4F9A5B"))
				end
				table.insert(houses, house)
			end
		end
	end

	-- eurofunk, where every rescue starts
	do
		local x, y = where(map.start)
		local plate = part("Hub", 1.5, 1.2, 0.42, x - 0.62, y, 0.06, { Color = COLORS.red })
		local gui = BoardKit.screen(plate, 150, 120)
		label(gui, "euro", 0, 12, 128, 48, 48, COLORS.white)
		label(gui, "funk", 0, 56, 128, 48, 48, COLORS.white)
		lamp(plate, COLORS.red, 5, 0.8)
	end

	-- relays
	local relays: { [number]: { ring: BasePart, top: BasePart } } = {}
	for _, node in map.relays do
		local x, y = where(node)
		disc("RelayBase", 1.1, 0.3, x, y, 0, { Color = hex("#1A2A3F") })
		local ring = disc("RelayRing", 0.9, 0.34, x, y, 0.02, { Color = COLORS.soft, Material = NEON })
		disc("RelayIn", 0.68, 0.36, x, y, 0.03, { Color = hex("#1A2A3F") })
		part("RelayMast", 0.09, 0.62, 0.09, x, y + 0.42, 0.26, { Color = COLORS.steel, Material = METAL })
		relays[node] = {
			ring = ring,
			top = ball("RelayTop", 0.24, x, y + 0.78, 0.26, { Color = COLORS.soft, Material = NEON }),
		}
	end

	-- switches and doors
	local switches: { { cap: BasePart, glow: BasePart, text: TextLabel, x: number, y: number } } = {}
	for i, node in map.switches do
		local x, y = where(node)
		local look = DOORS[i]
		local glow = disc("SwitchGlow", 1.12, 0.26, x, y, 0, { Color = look.color, Material = NEON })
		disc("SwitchRim", 0.98, 0.3, x, y, 0, { Color = COLORS.ink })
		local cap = disc("SwitchCap", 0.78, 0.4, x, y, 0.05, { Color = look.color })
		local sign = part("SwitchSign", 0.8, 0.8, 0.02, x, y, 0.28, { Transparency = 1 })
		switches[i] = {
			cap = cap,
			glow = glow,
			text = label(BoardKit.screen(sign, 80, 80), look.letter, 0, 0, 80, 80, 66, COLORS.ink),
			x = x,
			y = y,
		}
	end
	local doors: { { prop: BoardKit.Prop, open: BoardKit.Spring, at: CFrame, edge: number, signs: { SurfaceGui } } } =
		{}
	for i, edge in map.edges do
		if edge.door then
			local look = DOORS[edge.door :: number]
			local ax, ay = where(edge.a)
			local bx, by = where(edge.b)
			local turn = if math.abs(ax - bx) > 0.01 then 0 else math.pi / 2
			local prop = BoardKit.prop(board, "Door" .. edge.door :: number)
			local signs = {}
			for k, side in { -1, 1 } do
				local leaf =
					prop.add("Leaf" .. k, Vector3.new(0.5, 0.52, 0.5), CFrame.new(0, side * 0.27, 0), {
						Color = look.color,
					})
				prop.add(
					"Bolt" .. k,
					Vector3.new(0.6, 0.12, 0.56),
					CFrame.new(0, side * 0.5, 0),
					{ Color = COLORS.ink }
				)
				if k == 2 then
					leaf.Name = "LeafTop"
				end
			end
			local plate = prop.add("Letter", Vector3.new(0.56, 0.56, 0.04), CFrame.new(0, 0, 0.28), {
				Color = COLORS.ink,
			})
			plate.CFrame *= CFrame.new()
			local gui = BoardKit.screen(plate, 56, 56)
			label(gui, look.letter, 0, 0, 56, 56, 50, look.color)
			signs[1] = gui
			doors[edge.door :: number] = {
				prop = prop,
				open = BoardKit.spring(0, 130, 14),
				at = CFrame.new((ax + bx) / 2, (ay + by) / 2, 0.12) * CFrame.Angles(0, 0, turn),
				edge = i,
				signs = signs,
			}
		end
	end

	-- devices
	local devices: { DeviceView } = {}
	for i, device in map.devices do
		local info = Logic.devices[device.info]
		local x, y = where(device.node)
		local prop = BoardKit.prop(board, "Device" .. i)
		prop.add("Back", Vector3.new(1.62, 1.5, 0.5), CFrame.new(0, 0, 0.1), { Color = COLORS.ink })
		local body =
			prop.add("Body", Vector3.new(1.42, 1.3, 0.56), CFrame.new(0, 0, 0.12), { Color = hex("#8C2B3E") })
		local kind = device.info % 4
		if kind == 0 then -- a cup on top
			prop.add("Cup", Vector3.new(0.42, 0.4, 0.4), CFrame.new(0.3, 0.92, 0.1), { Color = COLORS.white })
			prop.add(
				"Handle",
				Vector3.new(0.16, 0.2, 0.14),
				CFrame.new(0.58, 0.92, 0.1),
				{ Color = COLORS.white }
			)
		elseif kind == 1 then -- paper
			prop.add("Paper", Vector3.new(0.84, 0.5, 0.05), CFrame.new(0, 0.92, 0), { Color = COLORS.white })
			prop.add("Line", Vector3.new(0.5, 0.06, 0.06), CFrame.new(0, 0.98, 0), { Color = COLORS.soft })
		elseif kind == 2 then -- antennas
			for k, side in { -1, 1 } do
				prop.add(
					"Rod" .. k,
					Vector3.new(0.07, 0.6, 0.07),
					CFrame.new(side * 0.3, 0.98, 0) * CFrame.Angles(0, 0, side * -0.4),
					{ Color = COLORS.steel }
				)
			end
		else -- feet and a handle
			prop.add("Grip", Vector3.new(0.8, 0.12, 0.2), CFrame.new(0, 0.94, 0), { Color = COLORS.steel })
			prop.add(
				"GripA",
				Vector3.new(0.1, 0.24, 0.2),
				CFrame.new(-0.36, 0.84, 0),
				{ Color = COLORS.steel }
			)
			prop.add(
				"GripB",
				Vector3.new(0.1, 0.24, 0.2),
				CFrame.new(0.36, 0.84, 0),
				{ Color = COLORS.steel }
			)
		end
		prop.pose(CFrame.new(x, y, 0), 1)
		local gui = BoardKit.screen(body, 142, 130)
		local face = newFace(gui, 11, 5, 120, 2)
		face.mood(if device.job == "wake" then "sleep" else "sad")
		local wide = #info.name * 0.2 + 0.5
		local _, row = Logic.place(map, device.node)
		local down = row > 1
		local px = math.clamp(x, -9.8 + wide / 2, 9.8 - wide / 2)
		local tag = part(
			"NameTag",
			wide,
			0.5,
			0.06,
			px,
			y + (if down then -1.04 else 1.42),
			0.42,
			{ Color = COLORS.white }
		)
		label(BoardKit.screen(tag, wide * 100, 50), info.name, 0, 0, wide * 100, 50, 42, COLORS.ink)
		local alert =
			disc("Alert", 0.6, 0.12, x + 0.82, y + 0.74, 0.5, { Color = COLORS.hot, Material = NEON })
		local sign = part("AlertSign", 0.6, 0.6, 0.02, x + 0.82, y + 0.74, 0.58, { Transparency = 1 })
		label(BoardKit.screen(sign, 60, 60), "!", 0, 0, 60, 60, 56, COLORS.white, { heavy = true })
		sign.Parent = alert
		local smoke = {}
		if device.job ~= "wake" then
			for k = 1, 3 do
				smoke[k] = ball("Smoke", 0.3, x, y, 0.3, { Color = COLORS.soft, Transparency = 0.6 })
			end
		end
		devices[i] = {
			prop = prop,
			name = info.name,
			face = face,
			alert = alert,
			light = lamp(body, COLORS.hot, 6, 1.3),
			x = x,
			y = y,
			size = BoardKit.spring(1, 260, 12),
			body = body,
			smoke = smoke,
			fixed = false,
		}
	end

	-- traffic: small parcels in a hurry
	local trucks: { { prop: BoardKit.Prop, face: Frame, hit: number } } = {}
	for i in map.trucks do
		local prop = BoardKit.prop(board, "Truck" .. i)
		local body = prop.add("Body", Vector3.new(0.84, 0.72, 0.5), CFrame.new(0, 0, 0), {
			Color = if i % 2 == 0 then COLORS.orange else hex("#FF6B5E"),
		})
		prop.add("Band", Vector3.new(0.88, 0.12, 0.54), CFrame.new(0, -0.22, 0), { Color = COLORS.ink })
		prop.add("GlowRim", Vector3.new(0.96, 0.84, 0.2), CFrame.new(0, 0, -0.1), {
			Color = COLORS.orange,
			Material = NEON,
			Transparency = 0.35,
		})
		local gui = BoardKit.screen(body, 84, 72)
		local face = box(gui, 42, 28, 60, 40, COLORS.white, { c = true, t = 1 })
		for _, side in { -1, 1 } do
			local eye = box(face, 30 + side * 14, 20, 23, 25, COLORS.white, { c = true, rr = 0.5, z = 2 })
			box(eye, 13, 14, 11, 12, COLORS.ink, { c = true, rr = 0.5, z = 3 })
			box(face, 30 + side * 14, 5, 25, 7, COLORS.ink, { c = true, rot = side * -16, z = 4 })
		end
		trucks[i] = { prop = prop, face = face, hit = 0 }
	end

	-- signal bar
	local bars: { BasePart } = {}
	if map.tether then
		local sign = part("SignalSign", 2.2, 0.5, 0.1, -8.5, -5.2, 0, { Color = COLORS.ink })
		label(BoardKit.screen(sign, 220, 50), "LINE", 0, 0, 220, 50, 40, COLORS.white)
		for i = 1, 20 do
			bars[i] = part(
				"Signal",
				0.72,
				0.34,
				0.14,
				-7 + i * 0.8,
				-5.2,
				0,
				{ Color = COLORS.green, Material = NEON }
			)
		end
	end

	-- The light -------------------------------------------------------------------------------
	local hx, hy = where(map.start)
	local px, py = hx, hy -- drawn place, runs a little behind and so rounds the corners
	local core = ball("Light", 0.62, hx, hy, LIGHT_Z, { Color = COLORS.white, Material = NEON })
	local shell =
		ball("Shell", 0.95, hx, hy, LIGHT_Z, { Color = COLORS.lit, Material = NEON, Transparency = 0.55 })
	local halo =
		disc("Halo", 1.8, 0.04, hx, hy, 0.24, { Color = COLORS.lit, Material = NEON, Transparency = 0.82 })
	local glow = lamp(core, COLORS.lit, if map.dark then 11 else 9, 2.4)
	local eyesPart = part("Eyes", 0.62, 0.62, 0.02, hx, hy, LIGHT_Z + 0.5, { Transparency = 1 })
	local eyesGui = BoardKit.screen(eyesPart, 62, 62)
	local eyes = box(eyesGui, 31, 31, 40, 30, COLORS.white, { c = true, t = 1 })
	for _, side in { -1, 1 } do
		box(eyes, 20 + side * 9, 15, 10, 17, COLORS.ink, { c = true, rr = 0.5 })
	end
	local trail: { { part: BasePart, x: number, y: number } } = {}
	for i = 1, TRAIL do
		trail[i] = {
			part = ball("Trail", 0.5 * (1 - i / (TRAIL + 2)), hx, hy, 0.4, {
				Color = COLORS.lit,
				Material = NEON,
				Transparency = 0.25 + 0.7 * i / TRAIL,
			}),
			x = hx,
			y = hy,
		}
	end

	-- What can be seen, what is lit ------------------------------------------------------------
	local clock, traffic = 0, 0
	local phase = "run"
	local over = false
	local safeUntil = 0 -- after a crash nobody hits the light for a moment
	local lengths = Logic.lengths(map, run, run.relay)
	local tetherEdges: { [number]: boolean } = {}
	local stretch, tooLong = 0, 0
	local warned = 0

	local function setPhase(name: string)
		phase = name
		folder:SetAttribute("Phase", name)
	end
	local function paint(view: EdgeView, color: Color3, bright: boolean)
		if view.color ~= color then
			view.color = color
			view.core.Color = color
			view.core.Material = if bright then NEON else Enum.Material.SmoothPlastic
		end
	end
	local function showEdge(i: number, on: boolean)
		local view = edges[i]
		if view.seen == on then
			return
		end
		view.seen = on
		local t = if on then 0 else 1
		UIKit.tween(view.tube, 0.35, { Transparency = t })
		UIKit.tween(view.core, 0.35, { Transparency = t })
		if view.arrowGui then
			view.arrowGui.Enabled = on
		end
		local door = view.edge.door
		if door then
			for _, p in doors[door].prop.parts do
				p.Transparency = t
			end
			doors[door].signs[1].Enabled = on
		end
	end
	local function showNode(node: number, on: boolean)
		local view = nodes[node]
		if view.seen == on then
			return
		end
		view.seen = on
		local t = if on then 0 else 1
		UIKit.tween(view.base, 0.35, { Transparency = t })
		UIKit.tween(view.core, 0.35, { Transparency = t })
		local switch = table.find(map.switches, node)
		if switch then
			local item = switches[switch]
			item.cap.Transparency, item.glow.Transparency = t, t
			item.text.Visible = on
			for _, rim in folder:GetChildren() do
				if rim.Name == "SwitchRim" and rim:IsA("BasePart") then
					local at = board.at:PointToObjectSpace(rim.Position) :: Vector3
					if math.abs(at.X - item.x) + math.abs(at.Y - item.y) < 0.1 then
						rim.Transparency = t
					end
				end
			end
		end
		for _, step in map.next[node] do
			if not on or nodes[step.to].seen then
				showEdge(step.edge, on)
			end
		end
	end
	local function wake(house: House)
		if house.on then
			return
		end
		house.on = true
		for i, p in house.parts do
			UIKit.tween(p, 0.4, { Color = house.colors[i], Transparency = 0 })
		end
		for _, window in house.windows do
			window.Color, window.Material, window.Transparency = COLORS.yellow, NEON, 0
		end
	end
	local function lookAround(reach: number)
		for _, house in houses do
			if
				not house.on
				and math.abs(house.x - px) < stepX * 0.75
				and math.abs(house.y - py) < stepY * 0.75
			then
				wake(house)
			end
		end
		if not map.dark then
			return
		end
		local cx, cy = Logic.at(map, light)
		for node, view in nodes do
			if not view.seen then
				local x, y = Logic.place(map, node)
				if (x - cx) ^ 2 + (y - cy) ^ 2 < reach * reach then
					showNode(node, true)
				end
			end
		end
	end
	if map.dark then
		for node in nodes do
			showNode(node, false)
		end
		for _, house in houses do
			for _, list in { house.parts, house.windows } do
				for _, p in list do
					p.Transparency = 1
				end
			end
		end
		for _, node in map.relays do
			showNode(node, true)
		end
		lookAround(2.3)
	end

	-- The line from the last relay to the light, level 3
	local function drawTether()
		if not map.tether then
			return
		end
		local now: { [number]: boolean } = {}
		if light.edge then
			now[light.edge :: number] = true
		end
		local node = light.a
		if light.b and (lengths[light.b :: number] or 99) < (lengths[light.a] or 99) then
			node = light.b :: number
		end
		local guard = 0
		while node ~= run.relay and guard < 40 do
			guard += 1
			local on, by = nil :: number?, nil :: number?
			for _, step in map.next[node] do
				local e = map.edges[step.edge]
				if (not e.door or run.open[e.door]) and (lengths[step.to] or 99) < (lengths[node] or 99) then
					on, by = step.to, step.edge
				end
			end
			if not on or not by then
				break
			end
			now[by :: number] = true
			node = on
		end
		for i in tetherEdges do
			if not now[i] then
				local view = edges[i]
				paint(view, if view.lit then COLORS.lit else COLORS.core, view.lit)
			end
		end
		tetherEdges = now
	end
	local function markRelay()
		for node, view in relays do
			local color = if node == run.relay then COLORS.green else COLORS.soft
			view.ring.Color, view.top.Color = color, color
		end
		lengths = Logic.lengths(map, run, run.relay)
		folder:SetAttribute("Relay", run.relay)
		drawTether()
	end
	markRelay()

	local steps, total = 0, #map.switches + 2 * #map.devices
	local function advance(n: number)
		steps += n
		ctx.progress(steps / total)
	end

	local openRepair: (number) -> ()

	local function back(reason: string)
		setPhase("back")
		ctx.mistake(reason .. ".")
		ctx.status(reason .. ". Back to the last relay.")
		spark(px, py, {
			count = 22,
			speed = 460,
			life = 0.7,
			size = 8,
			colors = { COLORS.lit, COLORS.white, COLORS.hot },
		})
		glow.Color = COLORS.hot
		local fx, fy = px, py
		local tx, ty = where(run.relay)
		light = Logic.newLight(run.relay)
		tooLong, stretch = 0, 0
		local t = 0
		local fly: RBXScriptConnection
		fly = RunService.RenderStepped:Connect(function(delta: number)
			t += delta / 0.65
			local k = math.clamp(t - 0.15, 0, 1)
			local e = k * k * (3 - 2 * k)
			px, py = fx + (tx - fx) * e, fy + (ty - fy) * e + math.sin(e * math.pi) * 0.7
			if k >= 1 or over then
				fly:Disconnect()
				px, py = tx, ty
				glow.Color = COLORS.lit
				safeUntil = clock + 1.2
				folder:SetAttribute("Node", run.relay)
				Bus.fire("Sound", "plug")
				drawTether()
				if phase == "back" then
					setPhase("run")
				end
			end
		end)
		ctx.cleanup(function()
			fly:Disconnect()
		end)
	end

	local function arrive(node: number): boolean
		folder:SetAttribute("Node", node)
		local view = nodes[node]
		if not view.lit then
			view.lit = true
			view.core.Color, view.core.Material = COLORS.lit, NEON
			Bus.fire("Sound", "click")
		end
		local what, which = Logic.touch(map, run, node)
		if what == "switch" then
			local i = which :: number
			local item = switches[i]
			ctx.good()
			advance(1)
			Bus.fire("Sound", "locked")
			ctx.status(string.format(pick(TEXT.open), DOORS[i].letter))
			item.glow.Color = COLORS.green
			item.cap.Color = COLORS.green
			item.cap.CFrame *= CFrame.new(-0.12, 0, 0)
			spark(
				item.x,
				item.y,
				{ count = 16, speed = 380, life = 0.6, colors = { DOORS[i].color, COLORS.white } }
			)
			doors[i].open.goal = 1
			Bus.fire("Sound", "door")
			local e = map.edges[doors[i].edge]
			if map.dark then
				showNode(e.a, true)
				showNode(e.b, true)
			end
			-- a spark flies from the switch to its door, so that everybody knows which one
			local ax, ay = where(e.a)
			local bx, by = where(e.b)
			local tx, ty = (ax + bx) / 2, (ay + by) / 2
			local flyer = ball("Flyer", 0.4, item.x, item.y, 1, { Color = DOORS[i].color, Material = NEON })
			UIKit.tween(flyer, 0.55, { CFrame = board.at * CFrame.new(tx, ty, 1) }, Enum.EasingStyle.Sine)
			ctx.after(0.55, function()
				flyer:Destroy()
				spark(
					tx,
					ty,
					{ count = 18, speed = 420, life = 0.6, colors = { DOORS[i].color, COLORS.green } }
				)
				Bus.fire("Sound", "beep")
			end)
			markRelay()
			return true
		elseif what == "device" then
			openRepair(which :: number)
			return true
		elseif what == "relay" then
			Bus.fire("Sound", "beep")
			markRelay()
			if relays[node] then
				spark(
					view.x,
					view.y,
					{ count = 14, speed = 360, life = 0.6, colors = { COLORS.green, COLORS.white } }
				)
			end
			if map.tether then
				ctx.status(TEXT.relay)
			end
			lookAround(3)
		else
			-- in front of a closed door: tell what it wants
			for _, step in map.next[node] do
				local door = map.edges[step.edge].door
				if door and not run.open[door] then
					ctx.status(string.format(TEXT.door, DOORS[door].letter))
				end
			end
		end
		return false
	end

	-- Repair ----------------------------------------------------------------------------------
	type Repair = {
		index: number,
		job: string,
		view: DeviceView,
		card: BoardKit.Mover,
		face: Face,
		t: number,
		done: number,
		need: number,
		misses: number,
		held: number?,
		fixed: boolean?, -- done, the card is flying back
		from: number,
		to: number,
		awake: number,
		pause: number,
		lamps: { Frame },
		say: TextLabel,
		needle: Frame?,
		zone: Frame?,
		plug: Frame?,
		fill: Frame?,
		snore: { TextLabel },
		screen: Frame,
	}
	local repair: Repair? = nil
	local finale: (number) -> ()

	local function newZone(r: Repair)
		r.from, r.to = Logic.zone(rand)
		if r.zone then
			r.zone.Position = UDim2.fromOffset(r.from * 560, 0)
		end
		folder:SetAttribute("From", r.from)
		folder:SetAttribute("To", r.to)
	end
	openRepair = function(index: number)
		setPhase("repair")
		local view = devices[index]
		local info = Logic.devices[map.devices[index].info]
		Bus.fire("Sound", "phone")
		local prop = BoardKit.prop(board, "RepairCard")
		local plate = prop.add("Plate", Vector3.new(10.4, 6, 0.24), CFrame.new(), { Color = COLORS.ink })
		prop.add(
			"Edge",
			Vector3.new(10.7, 6.3, 0.16),
			CFrame.new(0, 0, -0.08),
			{ Color = COLORS.lit, Material = NEON }
		)
		local gui = BoardKit.screen(plate, 1040, 600)
		local root = box(gui, 0, 0, 1040, 600, hex("#1C2632"), { to = hex("#121922"), name = "Root" })
		local screen = box(root, 34, 126, 300, 330, hex("#8C2B3E"), { r = 34, z = 2, name = "ScreenBox" })
		local face = newFace(screen, 40, 50, 220, 3)
		label(
			root,
			info.name,
			34,
			14,
			700,
			60,
			58,
			COLORS.white,
			{ TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }
		)
		label(root, info.fault, 34, 68, 800, 44, 40, COLORS.soft, {
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 3,
			bold = false,
		})
		local job = info.job
		local r: Repair = {
			index = index,
			job = job,
			view = view,
			card = BoardKit.mover(prop, view.x, view.y, 1, 0.05),
			face = face,
			t = 0,
			done = 0,
			need = (Logic.jobs :: any)[job].need[ctx.level],
			misses = 0,
			held = nil,
			from = 0,
			to = 0,
			awake = 0,
			pause = 0.3,
			lamps = {},
			say = label(root, (TEXT.repair :: any)[job], 34, 478, 972, 96, 54, COLORS.yellow, { ZIndex = 3 }),
			needle = nil,
			zone = nil,
			plug = nil,
			fill = nil,
			snore = {},
			screen = screen,
		}
		for i = 1, if job == "wake" then 0 else r.need do
			r.lamps[i] = box(
				root,
				1010 - (r.need - i) * 56 - 20,
				62,
				40,
				40,
				COLORS.frame,
				{ c = true, rr = 0.5, z = 3 }
			)
		end
		if job == "restart" then
			local track = box(root, 390, 236, 600, 110, COLORS.black, { r = 26, z = 2 })
			local inner = box(track, 20, 20, 560, 70, hex("#2C3A4B"), { r = 12, z = 3 })
			r.zone = box(inner, 0, 0, 112, 70, COLORS.green, { r = 10, z = 4 })
			r.needle = box(inner, 0, 35, 14, 112, COLORS.white, { c = true, r = 7, z = 6 })
			newZone(r)
		elseif job == "plug" then
			local area = box(root, 390, 126, 600, 330, COLORS.black, { r = 26, z = 2, clip = true })
			local socket = box(area, 300, 78, 150, 110, hex("#E8ECF1"), { c = true, r = 22, z = 3 })
			for _, side in { -1, 1 } do
				box(socket, 75 + side * 28, 72, 20, 44, COLORS.ink, { c = true, r = 8, z = 4 })
			end
			local plug = box(area, 300, 236, 130, 190, COLORS.white, { c = true, t = 1, z = 5 })
			for _, side in { -1, 1 } do
				box(plug, 65 + side * 28, 26, 16, 52, COLORS.steel, { c = true, r = 4, z = 5 })
			end
			box(plug, 65, 84, 120, 76, COLORS.red, { c = true, r = 18, z = 6 })
			box(plug, 65, 160, 26, 90, hex("#A8002C"), { c = true, r = 8, z = 5 })
			r.plug = plug
		else
			face.mood("sleep")
			local track = box(root, 390, 300, 600, 90, COLORS.black, { r = 26, z = 2 })
			r.fill = box(track, 14, 14, 10, 62, COLORS.yellow, { r = 14, z = 3, to = COLORS.green, dir = 0 })
			for i = 1, 3 do
				r.snore[i] = label(root, "Z", 330, 100, 100, 100, 60 + i * 22, COLORS.lit, { ZIndex = 5 })
			end
		end
		if job ~= "wake" then
			face.mood("sad")
		end
		r.card.go(0, 0.35, 2.2, 1)
		folder:SetAttribute("Job", job)
		ctx.status(if job == "wake" then info.fault else (TEXT.repair :: any)[job])
		repair = r
	end

	local function fixedNow(r: Repair)
		r.pause = 99
		r.face.mood("happy")
		r.screen.BackgroundColor3 = hex("#1E9E62")
		r.say.Text = pick(TEXT.fixed)
		r.say.TextColor3 = COLORS.green
		r.card.size.speed = 3
		run.fixed[r.index] = true
		run.relay = map.devices[r.index].node
		markRelay()
		r.fixed = true
		advance(2)
		local view = r.view
		view.fixed = true
		view.face.mood("happy")
		view.body.Color = hex("#1E9E62")
		view.light.Color = COLORS.green
		view.alert.Transparency = 1
		(view.alert:FindFirstChild("AlertSign") :: BasePart):Destroy()
		for _, puff in view.smoke do
			puff.Transparency = 1
		end
		local open = 0
		for i in map.devices do
			if not run.fixed[i] then
				open += 1
			end
		end
		ctx.good(if open > 0 then view.name .. " is back!" else nil)
		spark(0, 0.6, {
			count = 26,
			speed = 560,
			life = 0.9,
			size = 9,
			up = true,
			colors = { COLORS.green, COLORS.white, COLORS.yellow },
		})
		ctx.after(0.75, function()
			r.card.go(view.x, view.y, 0.6, 0.03)
			view.size.speed = 7
			Bus.fire("Sound", "upgrade")
			ctx.after(0.3, function()
				repair = nil
				r.card.prop.model:Destroy()
				if open > 0 then
					ctx.status(string.format(TEXT.left, view.name, open))
					safeUntil = clock + 0.8
					setPhase("run")
				else
					finale(map.devices[r.index].node)
				end
			end)
		end)
	end
	local function hit(r: Repair)
		r.done += 1
		r.lamps[r.done].BackgroundColor3 = COLORS.green
		r.card.size.speed = 1.6
		if r.done >= r.need then
			fixedNow(r)
			return
		end
		Bus.fire("Sound", "correct")
		r.say.Text = pick(TEXT.good)
		r.pause = 0.45
		if r.job == "restart" then
			newZone(r)
		end
	end
	local function miss(r: Repair, text: string)
		r.misses += 1
		r.pause = 0.55
		r.card.roll.speed = 90
		if r.misses == 1 then
			-- the first one is free: nobody knows a new machine
			Bus.fire("Sound", "buzz")
			r.say.Text = text .. TEXT.free
		else
			ctx.mistake(text)
			r.say.Text = (TEXT.repair :: any)[r.job]
		end
	end
	local function press()
		local r = repair
		if not r or r.pause > 0 or r.fixed or over then
			return
		end
		if r.job == "restart" then
			r.held = 0
			r.face.mood("oh")
			Bus.fire("Sound", "click")
		elseif r.job == "plug" then
			if math.abs(Logic.swing(r.t, ctx.level)) < Logic.PLUG then
				Bus.fire("Sound", "plug")
				if r.plug then
					r.plug.Position = UDim2.fromOffset(300, 170)
				end
				hit(r)
			else
				if r.plug then
					r.plug.Position = UDim2.fromOffset(r.plug.Position.X.Offset, 200)
				end
				miss(r, pick(TEXT.miss.plug))
			end
		else
			r.awake += Logic.KNOCK
			r.card.size.speed = -1.4
			r.card.roll.speed = (rand() - 0.5) * 50
			Bus.fire("Sound", "locked")
			r.face.mood(if r.awake > 0.6 then "oh" else "sleep")
			if r.awake >= 1 then
				r.awake = 1
				fixedNow(r)
			end
		end
	end
	local function release()
		local r = repair
		if not r or not r.held then
			return
		end
		local needle = Logic.needle(r.held)
		r.held = nil
		if r.pause > 0 or r.fixed then
			return
		end
		r.face.mood("sad")
		if needle >= r.from and needle <= r.to then
			hit(r)
		else
			miss(r, TEXT.miss.restart[if needle < r.from then 1 else 2])
		end
	end

	-- Input -----------------------------------------------------------------------------------
	local newest = "" -- the axis of the key that was pressed last decides at corners
	local mouse = false
	local AXES = { W = "y", S = "y", Up = "y", Down = "y", A = "x", D = "x", Left = "x", Right = "x" }
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			mouse = true
			press()
		elseif input.KeyCode == Enum.KeyCode.E then
			press()
		else
			newest = AXES[input.KeyCode.Name] or newest
		end
	end)
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			mouse = false
			release()
		elseif input.KeyCode == Enum.KeyCode.E then
			release()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, function()
		mouse = false
		release()
	end)
	local function down(a: Enum.KeyCode, b: Enum.KeyCode): number
		return if UserInputService:IsKeyDown(a) or UserInputService:IsKeyDown(b) then 1 else 0
	end
	local function wish(): (number, number)
		local x = down(Enum.KeyCode.D, Enum.KeyCode.Right) - down(Enum.KeyCode.A, Enum.KeyCode.Left)
		local y = down(Enum.KeyCode.W, Enum.KeyCode.Up) - down(Enum.KeyCode.S, Enum.KeyCode.Down)
		if x ~= 0 and y ~= 0 then
			if newest == "x" then
				y *= 0.6
			else
				x *= 0.6
			end
		end
		if x == 0 and y == 0 and mouse then
			local at = board.hit(LIGHT_Z)
			local cx, cy = Logic.at(map, light)
			local lx, ly = studs(cx, cy)
			local dx, dy = at.X - lx, at.Y - ly
			if dx * dx + dy * dy > 0.16 then
				return dx, dy
			end
		end
		return x, y
	end

	-- Every frame -----------------------------------------------------------------------------
	local lookX, lookY = 1, 0
	local shown = 0
	local final: { t: number, far: { [number]: number } }? = nil

	local connection = RunService.RenderStepped:Connect(function(delta: number)
		delta = math.min(delta, 0.1)
		clock += delta
		if not over and not ctx.alive() then
			over = true
		end
		-- the world waits while a device is repaired
		if phase ~= "repair" then
			traffic += delta
		end
		folder:SetAttribute("Clock", traffic)

		if phase == "run" and not over then
			local x, y = wish()
			local speed = map.speed
			if map.tether then
				local a = lengths[light.a] or 0
				local length = if light.b
					then math.min(a + light.t, (lengths[light.b :: number] or 99) + 1 - light.t)
					else a
				stretch = length / map.tether
				if length > map.tether + 0.02 then
					speed *= 0.4
					tooLong += delta
					if tooLong > 1.1 or length > map.tether + 0.6 then
						back(TEXT.lost:sub(1, -2))
						return
					end
				else
					tooLong = 0
				end
				if stretch > 0.85 and clock > warned then
					warned = clock + 0.55
					Bus.fire("Sound", "step")
					if stretch > 0.99 then
						ctx.status(TEXT.stretched)
					end
				end
			end
			local before = light.edge
			Logic.steer(map, run, light, x, y, delta, speed, arrive)
			local edge = light.edge
			folder:SetAttribute("Moving", light.b ~= nil)
			if edge and not edges[edge].lit and light.t > 0.5 then
				edges[edge].lit = true
				paint(edges[edge], COLORS.lit, true)
			end
			if edge ~= before then
				drawTether()
			end
			local cx, cy = Logic.at(map, light)
			local goalX, goalY = studs(cx, cy)
			local k = 1 - math.exp(-delta * 24)
			px += (goalX - px) * k
			py += (goalY - py) * k
			if light.v > 0.4 then
				local dx, dy = goalX - px, goalY - py
				local d = math.sqrt(dx * dx + dy * dy)
				if d > 0.02 then
					lookX += (dx / d - lookX) * math.min(delta * 12, 1)
					lookY += (dy / d - lookY) * math.min(delta * 12, 1)
				end
			end
			if phase == "run" and clock > safeUntil then
				local truck = Logic.near(map, cx, cy, traffic, Logic.CRASH)
				if truck then
					trucks[truck].hit = 1
					back(pick(Logic.crashes))
				end
			end
			lookAround(1.75)
		end

		-- light and trail
		local beat = if still then 0 else math.sin(clock * 6) * 0.04
		local blink = clock < safeUntil and clock * 8 % 1 < 0.5
		local fast = math.min(light.v / map.speed, 1)
		core.CFrame = board.at * CFrame.new(px, py, LIGHT_Z)
		shell.Size = Vector3.one * (0.95 + beat + fast * 0.08)
		shell.CFrame = core.CFrame
		shell.Transparency = if blink then 0.85 else 0.55
		halo.CFrame = board.at * CFrame.new(px, py, 0.24) * CFrame.Angles(0, math.pi / 2, 0)
		halo.Size = Vector3.new(0.04, 1.8 + beat * 4, 1.8 + beat * 4)
		eyesPart.CFrame = board.at * CFrame.new(px + lookX * 0.1, py + lookY * 0.1, LIGHT_Z + 0.5)
		eyes.Size = UDim2.fromOffset(40, if clock % 3.1 < 0.1 then 4 else 30)
		local lx, ly = px, py
		for _, bit in trail do
			local dx, dy = lx - bit.x, ly - bit.y
			local d = math.sqrt(dx * dx + dy * dy)
			if d > 0.17 then
				bit.x += dx * (1 - 0.17 / d)
				bit.y += dy * (1 - 0.17 / d)
			else
				bit.x += dx * math.min(delta * 5, 1)
				bit.y += dy * math.min(delta * 5, 1)
			end
			bit.part.CFrame = board.at * CFrame.new(bit.x, bit.y, 0.4)
			lx, ly = bit.x, bit.y
		end

		-- traffic
		for i, truck in map.trucks do
			local view = trucks[i]
			local x, y, dx, dy = Logic.truckAt(map, truck, traffic)
			local tx, ty = studs(x, y)
			view.hit = math.max(view.hit - delta * 2, 0)
			local hop = if still then 0 else math.abs(math.sin(clock * 9 + i)) * 0.05
			view.prop.pose(
				CFrame.new(tx, ty + hop, 0.42) * CFrame.Angles(0, 0, math.sin(clock * 9 + i) * 0.05),
				1 + view.hit * 0.35
			)
			view.face.Position = UDim2.fromOffset(42 + dx * 9, 28 - dy * 7)
		end

		-- things that live on the map
		for i, view in devices do
			BoardKit.step(view.size, delta)
			local shake = if view.fixed
					or map.devices[i].job == "wake"
					or still
				then 0
				else math.sin(clock * 31 + i) * 0.03 * (if clock * 0.7 % 1 < 0.4 then 1 else 0)
			local breath = if map.devices[i].job == "wake" and not view.fixed
				then math.sin(clock * 2.2) * 0.04
				else 0
			view.prop.pose(
				CFrame.new(view.x + shake, view.y, 0) * CFrame.Angles(0, 0, shake * 1.4),
				math.max(view.size.value + breath, 0.1)
			)
			if not view.fixed then
				local on = clock * 1.6 % 1 < 0.6
				view.alert.Color = if on then COLORS.hot else hex("#7A1F2B")
				view.light.Brightness = if on then 1.8 else 0.7
				local at = view.prop.at.Position
				local d = Vector2.new(px - at.X, py - at.Y)
				if d.Magnitude > 0.1 then
					view.face.look(d.Unit.X, -d.Unit.Y)
				end
				for k, puff in view.smoke do
					local t = (clock * 0.45 + k / 3) % 1
					local size = 0.16 + t * 0.4
					puff.Size = Vector3.one * size
					puff.CFrame = board.at
						* CFrame.new(view.x - 0.45 + math.sin(t * 5 + k) * 0.16, view.y + 0.75 + t * 0.9, 0.3)
					puff.Transparency = 0.45 + t * 0.55
				end
			end
		end
		for _, view in edges do
			if view.arrowGui then
				for k, arrow in view.arrows do
					local shine = (clock * 1.6 - k / 3) % 1
					for _, bar in arrow:GetChildren() do
						if bar:IsA("Frame") then
							bar.BackgroundTransparency = 0.7 * shine
						end
					end
				end
			end
		end
		for _, door in doors do
			BoardKit.step(door.open, delta)
			local k = math.max(door.open.value, 0)
			for n, side in { -1, 1 } do
				door.prop.move("Leaf" .. n, CFrame.new(0, side * (0.27 + k * 0.42), -k * 0.16))
				door.prop.move("Bolt" .. n, CFrame.new(0, side * (0.5 + k * 0.42), -k * 0.16))
			end
			door.prop.move(
				"Letter",
				CFrame.new(0, 0, 0.28) * CFrame.Angles(0, 0, -door.at.Rotation:ToEulerAnglesXYZ() * 0)
			)
			door.prop.pose(door.at)
			if k > 0.3 and door.signs[1].Enabled then
				door.signs[1].Enabled = false
				door.prop.parts.Letter.Transparency = 1
			end
		end
		for node, view in relays do
			local k = if node == run.relay then 0.5 + 0.5 * math.sin(clock * 5) else 0
			view.top.Size = Vector3.one * (0.24 + k * 0.12)
		end
		for i, item in switches do
			if not run.open[i] and nodes[map.switches[i]].seen then
				item.glow.Transparency = 0.15 + 0.5 * (0.5 + 0.5 * math.sin(clock * 4))
			end
		end
		if map.tether then
			local want = if phase == "back" or final then 0 else math.min(stretch, 1.05)
			shown += (want - shown) * math.min(delta * 12, 1)
			local color = if shown > 0.85
				then COLORS.hot
				elseif shown > 0.6 then COLORS.yellow
				else COLORS.green
			local flicker = shown > 0.95 and clock * 6 % 1 < 0.5
			for i, bar in bars do
				local on = i <= math.ceil((1 - math.min(shown, 1)) * 20 - 0.05) and not flicker
				bar.Color = if on then color else hex("#22303F")
				bar.Material = if on then NEON else Enum.Material.SmoothPlastic
			end
			if not final then
				for i in tetherEdges do
					paint(edges[i], color, true)
				end
			end
		end

		-- the repair card
		local r = repair
		if r then
			r.pause = math.max(r.pause - delta, 0)
			if r.pause == 0 then
				r.t += delta
			end
			r.card.update(delta, still)
			if r.needle then
				if r.held and r.pause == 0 then
					r.held = (r.held :: number) + delta
					if Logic.needle(r.held :: number) >= 1 then
						release()
					end
				end
				local value = if r.held then Logic.needle(r.held :: number) else 0
				r.needle.Position = UDim2.fromOffset(math.min(value, 1) * 560, 35)
				folder:SetAttribute("Needle", value)
			elseif r.plug and r.pause == 0 then
				local swing = Logic.swing(r.t, ctx.level)
				r.plug.Position = UDim2.fromOffset(300 + swing * 215, 236)
				r.plug.Rotation = swing * 14
				folder:SetAttribute("Swing", swing)
			elseif r.fill then
				if r.awake < 1 then
					r.awake = Logic.wake(r.awake, delta)
				end
				r.fill.Size = UDim2.fromOffset(math.max(r.awake, 0.03) * 572, 62)
				folder:SetAttribute("Awake", r.awake)
				for i, z in r.snore do
					local t = (clock * 0.55 + i / 3) % 1
					z.Position = UDim2.fromOffset(280 + t * 130 + math.sin(t * 6) * 20, 150 - t * 130)
					z.TextTransparency = if r.awake >= 1 then 1 else 0.2 + t * 0.8
				end
			end
			folder:SetAttribute("Ready", r.pause == 0 and not r.fixed)
		end

		-- the whole map wakes up, from the last device outwards
		local f = final
		if f then
			f.t += delta
			local reach = f.t * 9
			for i, view in edges do
				local far = math.min(f.far[view.edge.a] or 99, f.far[view.edge.b] or 99)
				if reach > far and view.color ~= COLORS.green then
					showEdge(i, true)
					paint(view, COLORS.green, true)
				end
			end
			for node, view in nodes do
				if reach > (f.far[node] or 99) and view.core.Color ~= COLORS.white then
					showNode(node, true)
					view.core.Color, view.core.Material = COLORS.white, NEON
				end
			end
			for _, house in houses do
				if not house.on then
					local dx, dy = (house.x - px) / stepX, (house.y - py) / stepY
					if math.sqrt(dx * dx + dy * dy) < reach then
						wake(house)
					end
				end
			end
		end
	end)
	ctx.cleanup(function()
		connection:Disconnect()
	end)

	-- Thank you -------------------------------------------------------------------------------
	finale = function(node: number)
		setPhase("end")
		ctx.status(TEXT.final)
		final = { t = 0, far = Logic.lengths(map, run, node) }
		for i = 0, 5 do
			ctx.after(i * 0.16, function()
				Bus.fire("Sound", "correct")
			end)
		end
		for i, view in devices do
			ctx.after(0.25 + i * 0.15, function()
				view.size.speed = 6
			end)
		end
		ctx.after(0.95, function()
			local prop = BoardKit.prop(board, "Thanks")
			local plate = prop.add("Plate", Vector3.new(11, 3.5, 0.2), CFrame.new(), { Color = COLORS.white })
			prop.add(
				"Edge",
				Vector3.new(11.3, 3.8, 0.12),
				CFrame.new(0, 0, -0.07),
				{ Color = COLORS.green, Material = NEON }
			)
			local gui = BoardKit.screen(plate, 1100, 350)
			local root = box(gui, 0, 0, 1100, 350, COLORS.white, { to = hex("#E3EAF2") })
			local badge = box(root, 28, 50, 250, 250, hex("#1E9E62"), { r = 44, z = 2 })
			newFace(badge, 25, 25, 200, 3).mood("happy")
			label(root, pick(Logic.thanks), 306, 40, 770, 190, 66, COLORS.ink, {
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 3,
			})
			label(root, "Greetings from " .. pick(Logic.places), 306, 240, 770, 64, 46, hex("#5B6673"), {
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 3,
				bold = false,
			})
			local card = BoardKit.mover(prop, px, py, 1, 0.05)
			card.go(0, 0.3, 2.2, 1)
			card.roll.speed = 160
			local cardRun = RunService.RenderStepped:Connect(function(delta: number)
				card.update(delta, still)
			end)
			ctx.cleanup(function()
				cardRun:Disconnect()
			end)
			Bus.fire("Sound", "promotion")
			for _, side in { -1, 1 } do
				spark(side * 6, -2, {
					count = 24,
					speed = 640,
					life = 1.2,
					size = 10,
					up = true,
					gravity = 700,
					colors = { COLORS.green, COLORS.yellow, COLORS.white, COLORS.lit },
				})
			end
		end)
		ctx.after(1.5, function()
			Bus.fire("Sound", "cheer")
		end)
		ctx.after(2.9, ctx.finish)
	end

	-- the map as text, for the robot
	do
		local text = { `{map.cols} {map.rows} {map.start}` }
		for _, e in map.edges do
			table.insert(text, `e {e.a} {e.b} {if e.oneWay then 1 else 0} {e.door or 0}`)
		end
		for _, device in map.devices do
			table.insert(text, `d {device.node}`)
		end
		for _, node in map.switches do
			table.insert(text, `s {node}`)
		end
		for _, node in map.relays do
			table.insert(text, `r {node}`)
		end
		for _, truck in map.trucks do
			table.insert(text, `t {truck.speed} {truck.phase} {table.concat(truck.path, " ")}`)
		end
		folder:SetAttribute("Map", table.concat(text, "\n"))
	end
	folder:SetAttribute("Node", map.start)
	setPhase("run")
	ctx.progress(0)
	ctx.status(if ctx.level == 1 then TEXT.start elseif ctx.level == 2 then TEXT.start2 else TEXT.start3)
end

return { play = play } :: TaskCtx.Task
