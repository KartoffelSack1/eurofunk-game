--!strict
--[[
World Routes: lead lines over the globe until every ordered town has a way home. Rules: shared/tasks/WorldRoutesLogic.
The globe comes from GlobeKit, everything flat (order card, cable drum, names) lies on ctx.stage.
For the robot: the folder Board/Routes carries Stage, Budget, Sats, Lines, Storm; its pins Node1.. Id, Kind, Lat, Lon.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("WorldRoutesLogic"))
local GlobeMap = require(Shared:WaitForChild("GlobeMap"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local GlobeKit = require(script.Parent.Parent:WaitForChild("GlobeKit"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	start = "Drag a line from town to town. Everybody needs a way home to St. Johann.",
	startWorld = "Every ordered town needs a way home. Turn the globe with the right mouse button or A and D.",
	startStorm = "Connect everybody. The weather report is still friendly. Still.",
	undo = "Click a line to take it back. Trying is free, only standing around costs nerves.",
	more = "New orders. The old lines may stay, or not. Your cable, your rules.",
	two = "%s does not trust anybody: it wants two different ways home.",
	allSet = "Everybody has a way home. Press GO LIVE.",
	allSafe = "Everybody is safe, whatever the sky says. WE ARE READY lets it come.",
	waiting = "%d towns still wait for their way home.",
	waitingOne = "One town still waits for its way home.",
	orders = "ORDERS",
	orderOf = "%d of %d",
	home = "home",
	none = "no way",
	oneOfTwo = "1 of 2 ways",
	twoWays = "2 ways",
	second = "needs 2nd way",
	safe = "safe",
	lost = "no calls!",
	cable = "CABLE LEFT",
	longest = "Longest cable %s km",
	sats = "SATELLITES",
	satKey = "Space",
	satOn = "Next line goes by satellite.",
	satOff = "Back to honest cable.",
	satNone = "No satellite left. The others are looking at the moon.",
	live = "GO LIVE",
	ready = "WE ARE READY",
	extra = "+%s km",
	long = "%s km is too long: a cable ends after %s km. Use a relay.",
	longSat = "%s km. Too long for a cable, and no satellite left. Use a relay.",
	far = "%s km. Even the satellite cannot see that far.",
	full = "%s has no free port. Every place holds 3 lines.",
	budget = "Not enough cable: %s km are missing. Take a line back.",
	double = "These two are talking already.",
	noWay = {
		"%s still has no way home.",
		"Live? %s hears only the sea.",
		"%s is calling. Nobody picks up.",
	},
	noTwo = "%s wants two ways home that share no line.",
	noSafe = "%s has only one way, and the storm takes it.",
	lostCall = "The storm ate a call from %s. No second way.",
	connected = { "%s is on the line!", "Hello, %s!", "%s says Servus.", "%s: loud and clear." },
	stageDone = "Live! The phones ring.",
	storm = "Storm warning! It takes the yellow lines. Build second ways in time.",
	stormTitle = "STORM",
	stormIn = "arrives in %d s",
	stormNow = "passing now",
	stormSafe = "Everybody is safe",
	stormOne = "One town in danger",
	stormMany = "%d towns in danger",
	stormOver = "The storm is over. The repair boat was fast.",
	stormMissed = "The storm got lost on the way. Lucky us.",
	survived = "Not one call lost!",
	rename = "Breaking news: %s is now called %s. The cable does not care.",
	click = "click to take it back",
	final = "The whole world calls. All at once, of course.",
	free = { [0] = "no port free", [1] = "1 port free", [2] = "2 ports free", [3] = "3 ports free" },
	satellite = "satellite",
}
local function hex(text: string): Color3
	return Color3.fromHex(text)
end
local C = {
	home = hex("#E4003B"),
	wait = hex("#FFC83D"),
	good = hex("#3DD68C"),
	relay = hex("#9FC4E8"),
	line = hex("#38C6FF"),
	idle = hex("#4A7FA8"),
	sat = hex("#B79CFF"),
	bad = hex("#FF4D6D"),
	storm = hex("#FFB020"),
	pill = hex("#0B1220"),
	card = hex("#111A2B"),
	raised = hex("#1D2A42"),
	edge = hex("#36507A"),
	muted = hex("#A9B8D0"),
	white = Color3.new(1, 1, 1),
	night = hex("#3B4F80"),
	nightSea = hex("#081224"),
	cloud = hex("#8C97A8"),
	cloudDark = hex("#5C6678"),
}
local R = 4.8 -- of the globe, studs
local FOV = math.tan(math.rad(25))
local NEON = Enum.Material.Neon
local LEFT, RIGHT = 262, 978 -- free part of the stage between the cards

type NodeView = {
	index: number,
	node: Logic.Node,
	pin: Model,
	head: BasePart,
	plate: BasePart,
	headSize: Vector3,
	plateSize: Vector3,
	grow: BoardKit.Spring,
	ordered: boolean, -- visible for the player
	label: Frame,
	text: TextLabel,
	dot: Frame,
	arrow: Frame,
	width: number,
	slot: number,
	spot: Vector2,
	shown: boolean, -- on the front, inside of the free part
	world: Vector3,
	hot: boolean, -- arrow at the edge
}
type LineView = {
	line: Logic.Line,
	arc: GlobeKit.Arc,
	grow: number,
	hit: number?, -- where on its way the storm takes it
	cut: boolean,
	color: Color3,
	body: Model?, -- the satellite
}
type Storm = {
	data: Logic.Storm,
	avoid: (Logic.Line) -> boolean,
	phase: string, -- "coming", "passing"
	left: number,
	share: number,
	model: Model,
	puffs: { { part: BasePart, x: number, y: number, z: number, size: number } },
	marks: { { part: BasePart, share: number } },
	bolt: BasePart,
	judged: boolean,
	lost: { [number]: boolean },
}

local function thousands(n: number): string
	local text = tostring(math.floor(n + 0.5))
	local out = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1 ")))
	return (string.gsub(out, "^ ", ""))
end

local function play(ctx: TaskCtx.Ctx)
	local function rand(): number
		return ctx.random:NextNumber()
	end
	local round = Logic.deal(ctx.level, rand)
	local nodes = round.nodes
	local board = BoardKit.open(ctx, 6.4, 3.6, 2.05)
	local stage = ctx.stage
	local camera = workspace.CurrentCamera
	local folder = Instance.new("Folder")
	folder.Name = "Routes"
	folder.Parent = board.folder
	local calm = ctx.reducedMotion
	local clock = 0
	local over = false -- the final moment runs
	local stageIndex = 0
	local current: Logic.Stage = round.stages[1]
	local lines: { Logic.Line } = {}
	local views: { LineView } = {}
	local storm: Storm? = nil
	local snapReach = if ctx.tools.MSol then 62 else 42

	local function pick(list: { string }): string
		return list[ctx.random:NextInteger(1, #list)]
	end

	-- The place ---------------------------------------------------------------------------------
	local center = Vector3.new(0, -0.9, R + 0.5)
	if not ctx.board then
		for i = 1, 90 do
			local size = 0.05 + (i % 4) * 0.03
			BoardKit.part(
				board,
				"Star",
				Vector3.new(size, size, 0.05),
				CFrame.new((i * 7.13 % 1 - 0.5) * 40, (i * 3.77 % 1 - 0.4) * 20, -2.3),
				{ Color = if i % 5 == 0 then hex("#FFE9C0") else hex("#E9F1FF"), Material = NEON }
			)
		end
	end
	for _, spot in { { -9, 9, 25, 1.7 }, { 10, 5, 24, 1 } } do
		local lamp = BoardKit.part(
			board,
			"Lamp",
			Vector3.new(0.2, 0.2, 0.2),
			CFrame.new(spot[1], spot[2], spot[3]),
			{ Transparency = 1 }
		)
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 42, spot[4], hex("#FFF4E2")
		light.Shadows = false
		light.Parent = lamp
	end
	local globe = GlobeKit.build(
		folder,
		board.at * CFrame.new(center) * CFrame.Angles(0, math.pi, 0),
		R,
		{ sea = hex("#24598F") }
	)
	-- a thin glow behind the globe
	do
		local back = BoardKit.part(
			board,
			"Glow",
			Vector3.new(R * 3, R * 3, 0.05),
			CFrame.new(center.X, center.Y, center.Z - R * 0.35),
			{ Transparency = 1 }
		)
		local gui = BoardKit.screen(back, 600, 600)
		for i = 1, 7 do
			UIKit.box(
				gui,
				300,
				300,
				402 + i * 16,
				402 + i * 16,
				hex("#5AA8FF"),
				{ c = true, rr = 0.5, t = 0.93 }
			)
		end
	end

	-- Camera: `far` = distance from the middle of the globe -------------------------------------
	local NEAR, FAR = R + 2.9, R + 12
	local far = if ctx.level == 1 then R + 3.7 else R + 10.7
	local function moveCamera(seconds: number)
		-- the header hides the top: the middle of the free part is a bit lower
		local up = far * FOV * 0.12
		ctx.camera(board.at * CFrame.new(center.X, center.Y + up, center.Z + far), seconds)
	end
	moveCamera(0.7)
	local lat, lon = 30, 13 -- what looks at the player
	if ctx.level == 1 then
		lat, lon = 50, 6
	end
	local goalLat, goalLon = lat, lon
	local ride: { lat: number, lon: number }? = nil -- a slow turn by itself
	globe.spin(globe.look(lat, lon - (if calm then 0 else 60)))
	globe.turn(lat, lon, if calm then 0 else 0.9)
	local free = 0.95 -- the first turn
	local function turnTo(la: number, lo: number)
		ride = { lat = math.clamp(la, -72, 72), lon = lo }
	end

	-- Projection, once per frame ----------------------------------------------------------------
	local eye, eyeX, eyeY, eyeZ = Vector3.zero, Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
	local screen, shift, scale = Vector2.new(1280, 720), Vector2.zero, 1
	local function look()
		local cf = camera.CFrame
		eye, eyeX, eyeY, eyeZ = cf.Position, cf.RightVector, cf.UpVector, cf.LookVector
		screen = camera.ViewportSize
		scale = math.max(stage.AbsoluteSize.X, 1) / 1240
		shift = stage.AbsolutePosition + game:GetService("GuiService"):GetGuiInset()
	end
	local function project(p: Vector3): Vector2
		local d = p - eye
		local half = FOV * math.max(d:Dot(eyeZ), 0.05)
		return (
			Vector2.new(
				(d:Dot(eyeX) / half * screen.Y / screen.X + 1) / 2 * screen.X,
				(1 - d:Dot(eyeY) / half) / 2 * screen.Y
			) - shift
		) / scale
	end
	local function facing(p: Vector3): boolean
		local out = (p - globe.center).Unit
		return out:Dot((eye - p).Unit) > 0.08
	end
	local function mouse(): Vector2
		return (UserInputService:GetMouseLocation() - shift) / scale
	end
	-- the place under the mouse; next to the globe it is the nearest point of the edge
	local function under(): (number, number, boolean)
		local from, to = board.pointer()
		local dir = to.Unit
		local rel = from - center
		local along = -rel:Dot(dir)
		local closest = rel + dir * along
		local gap = closest.Magnitude
		local on = gap < R
		local point = if on then closest - dir * math.sqrt(R * R - gap * gap) else closest.Unit * R
		local la, lo = globe.place(board.at * (center + point))
		return la, lo, on
	end

	-- Cards ---------------------------------------------------------------------------------------
	local function card(x: number, y: number, w: number, h: number): Frame
		return UIKit.box(stage, x, y, w, h, C.card, { r = 14, t = 0.1, stroke = C.edge, st = 0.35, z = 5 })
	end
	local function write(
		parent: Instance,
		x: number,
		y: number,
		w: number,
		h: number,
		size: number,
		text: string,
		color: Color3?,
		align: string?,
		weight: string?
	): TextLabel
		return UIKit.label({
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			TextSize = size,
			Text = text,
			TextColor3 = color or C.white,
			TextXAlignment = (Enum.TextXAlignment :: any)[align or "Left"],
			TextWrapped = false,
			bold = weight == "bold",
			heavy = weight == "heavy",
			ZIndex = 6,
			Parent = parent,
		})
	end
	local orders = card(0, 14, 246, 60)
	orders.Name = "Orders"
	write(orders, 14, 8, 130, 26, 18, TEXT.orders, C.muted, "Left", "heavy")
	local orderCount = write(orders, 130, 8, 102, 26, 18, "", C.white, "Right", "bold")
	type Row = { button: TextButton, dot: Frame, name: TextLabel, state: TextLabel, index: number }
	local rows: { Row } = {}

	local drum = card(994, 14, 246, 296)
	drum.Name = "Drum"
	write(drum, 14, 8, 220, 24, 18, TEXT.cable, C.muted, "Left", "heavy")
	local kmText = write(drum, 14, 30, 220, 46, 40, "0 km", C.white, "Left", "heavy")
	local extraText = write(drum, 120, 8, 112, 24, 18, "", C.good, "Right", "bold")
	extraText.TextTransparency = 1
	local track = UIKit.box(drum, 14, 82, 218, 16, C.pill, { r = 8, z = 6 })
	local fill = UIKit.box(track, 0, 0, 218, 16, C.line, { r = 8, z = 7 })
	local want = UIKit.box(track, 0, 0, 0, 16, C.wait, { r = 8, z = 8 })
	write(drum, 14, 102, 220, 24, 17, string.format(TEXT.longest, thousands(round.limit)), C.muted)
	local chips: { Frame } = {}
	local satArmed = false
	local satButton: TextButton? = nil
	local refresh: () -> ()
	local function armSat()
		if over or round.satLimit == 0 then
			return
		end
		local _, sats = Logic.used(lines)
		if not satArmed and sats >= current.sats then
			Bus.fire("Sound", "buzz")
			ctx.status(TEXT.satNone)
			return
		end
		satArmed = not satArmed
		Bus.fire("Sound", if satArmed then "beep" else "click")
		ctx.status(if satArmed then TEXT.satOn else TEXT.satOff)
		refresh()
	end
	local liveY = 214
	if round.satLimit > 0 then
		local button = UIKit.button({
			Position = UDim2.fromOffset(10, 134),
			Size = UDim2.fromOffset(226, 66),
			kind = "ghost",
			BackgroundColor3 = C.raised,
			ZIndex = 6,
			Parent = drum,
		}, armSat)
		button.Name = "Satellite"
		satButton = button
		write(button, 10, 5, 130, 24, 17, TEXT.sats, C.muted, "Left", "heavy")
		write(button, 122, 5, 94, 24, 16, TEXT.satKey, C.muted, "Right")
		for i = 1, 3 do
			local chip = UIKit.box(button, 12 + (i - 1) * 52, 34, 44, 22, C.white, { t = 1, z = 7 })
			UIKit.box(chip, 0, 5, 14, 12, C.sat, { r = 2, z = 7 })
			UIKit.box(chip, 16, 2, 12, 18, C.white, { r = 3, z = 7 })
			UIKit.box(chip, 30, 5, 14, 12, C.sat, { r = 2, z = 7 })
			chips[i] = chip
		end
	else
		drum.Size = UDim2.fromOffset(246, 222)
		liveY = 140
	end
	local liveButton: TextButton
	local goLive: () -> ()
	liveButton = UIKit.button({
		Position = UDim2.fromOffset(10, liveY),
		Size = UDim2.fromOffset(226, 68),
		Text = TEXT.live,
		TextSize = 26,
		kind = "quiet",
		ZIndex = 6,
		Parent = drum,
	}, function()
		goLive()
	end)
	liveButton.Name = "Live"
	local liveGlow =
		UIKit.box(drum, 6, liveY - 4, 234, 76, C.good, { r = 16, t = 1, z = 5, stroke = C.good, sw = 3 })
	local liveStroke = liveGlow:FindFirstChildOfClass("UIStroke") :: UIStroke
	liveStroke.Transparency = 1

	local stormCard = card(0, 400, 246, 104)
	stormCard.Name = "StormCard"
	stormCard.Visible = false
	write(stormCard, 14, 8, 90, 26, 20, TEXT.stormTitle, C.storm, "Left", "heavy")
	local stormTime = write(stormCard, 90, 8, 142, 26, 18, "", C.white, "Right", "bold")
	local stormTrack = UIKit.box(stormCard, 14, 42, 218, 12, C.pill, { r = 6, z = 6 })
	local stormFill = UIKit.box(stormTrack, 0, 0, 218, 12, C.storm, { r = 6, z = 7 })
	local stormText = write(stormCard, 14, 64, 218, 28, 20, "", C.white, "Left", "bold")

	-- Towns ---------------------------------------------------------------------------------------
	local pinSize = if ctx.level == 1 then 0.125 else 0.27
	local nodeViews: { NodeView } = {}
	for i, one in nodes do
		local relay = one.kind == "relay"
		local k = pinSize * (if one.kind == "home" then 1.25 elseif relay then 0.72 else 1)
		local pin = globe.pin(
			one.lat,
			one.lon,
			if one.kind == "home" then C.home elseif relay then C.relay else C.wait,
			k
		)
		pin.Name = "Node" .. i
		pin:SetAttribute("Id", one.id)
		pin:SetAttribute("Kind", one.kind)
		pin:SetAttribute("Lat", one.lat)
		pin:SetAttribute("Lon", one.lon)
		local head = pin:FindFirstChild("Head") :: BasePart
		local plate = pin:FindFirstChild("Plate") :: BasePart
		if relay then
			plate.Color = hex("#33506E")
		end
		local size = if relay then 16 else 18
		local width = #one.name * (if relay then 7.6 else 8.8) + 32
		local label = UIKit.box(stage, 0, 0, width, 26, C.pill, {
			r = 13,
			t = if relay then 0.45 else 0.12,
			z = if relay then 2 else 3,
			name = "Label" .. i,
		})
		local dot = UIKit.box(label, 13, 13, 10, 10, C.wait, { c = true, rr = 0.5, z = 4 })
		local text = UIKit.label({
			Position = UDim2.fromOffset(23, 0),
			Size = UDim2.new(1, -26, 1, 0),
			Text = one.name,
			TextSize = size,
			TextColor3 = if relay then C.muted else C.white,
			TextWrapped = false,
			bold = not relay,
			ZIndex = 4,
			Parent = label,
		})
		-- the arrow for towns behind the globe
		local arrow = UIKit.box(stage, 0, 0, 22, 22, C.white, { c = true, t = 1, z = 3 })
		UIKit.box(arrow, 13, 7, 14, 4, C.wait, { c = true, r = 2, rot = 45, z = 3 })
		UIKit.box(arrow, 13, 15, 14, 4, C.wait, { c = true, r = 2, rot = -45, z = 3 })
		arrow.Visible = false
		label.Visible = false
		nodeViews[i] = {
			index = i,
			node = one,
			pin = pin,
			head = head,
			plate = plate,
			headSize = head.Size,
			plateSize = plate.Size,
			grow = BoardKit.spring(0.01, 220, 15),
			ordered = false,
			label = label,
			text = text,
			dot = dot,
			arrow = arrow,
			width = width,
			slot = 1,
			spot = Vector2.zero,
			shown = false,
			world = globe.at(one.lat, one.lon),
			hot = false,
		}
		head.Transparency, plate.Transparency = 1, 1
	end
	local function reveal(view: NodeView)
		if not view.ordered then
			view.ordered = true
			view.head.Transparency, view.plate.Transparency = 0, 0
			view.grow.goal = 1
		end
	end
	for _, view in nodeViews do
		if view.node.kind ~= "town" then
			reveal(view)
		end
	end
	local function name(index: number): string
		return nodes[index].name
	end

	-- What counts right now -----------------------------------------------------------------------
	local ways: { [number]: number } = {} -- ways home
	local safe: { [number]: boolean } = {} -- also without the lines of the storm
	local praised: { [number]: boolean } = {}
	local shownKm, targetKm = 0, 0
	local undoTold = false
	local allSet = false
	local waiting = 0

	local function town(index: number): (Color3, string)
		local need = Logic.wants(round, stageIndex, index)
		local s = storm
		if s and s.lost[index] then
			return C.bad, TEXT.lost
		elseif ways[index] < 1 then
			return C.wait, TEXT.none
		elseif s and not safe[index] then
			return C.storm, TEXT.second
		elseif ways[index] < need then
			return C.wait, TEXT.oneOfTwo
		end
		return C.good, if s then TEXT.safe elseif need == 2 then TEXT.twoWays else TEXT.home
	end
	local function lineColor(view: LineView): Color3
		if view.cut then
			return C.bad
		elseif view.line.sat then
			return C.sat
		elseif view.hit then
			return C.storm
		end
		-- lines that lead nowhere yet are darker
		local home = Logic.ways(lines, view.line.a) > 0 or view.line.a == 1
		return if home then C.line else C.idle
	end
	function refresh()
		local s = storm
		local all = true
		local danger = 0
		local list = Logic.ordered(round, stageIndex)
		local reached = 0
		for _, index in list do
			ways[index] = Logic.ways(lines, index)
			safe[index] = if s then Logic.ways(lines, index, s.avoid) > 0 else true
			local fine = ways[index] >= Logic.wants(round, stageIndex, index) and safe[index]
			all = all and fine
			danger += if fine then 0 else 1
			reached += if fine then 1 else 0
			if ways[index] > 0 and not praised[index] then
				praised[index] = true
				ctx.good(string.format(pick(TEXT.connected), name(index)))
			end
		end
		for i, row in rows do
			local color, text = town(row.index)
			row.dot.BackgroundColor3, row.state.Text, row.state.TextColor3 = color, text, color
			row.name.Text = name(row.index)
			rows[i] = row
		end
		orderCount.Text = string.format(TEXT.orderOf, reached, #list)
		for _, view in nodeViews do
			if view.node.kind == "town" and view.ordered then
				local color = town(view.index)
				view.dot.BackgroundColor3, view.head.Color = color, color
				for _, bit in view.arrow:GetChildren() do
					(bit :: Frame).BackgroundColor3 = color
				end
			elseif view.node.kind == "home" then
				view.dot.BackgroundColor3 = C.home
				for _, bit in view.arrow:GetChildren() do
					(bit :: Frame).BackgroundColor3 = C.home
				end
			else
				view.dot.BackgroundColor3 = C.relay
			end
		end
		local used, sats = Logic.used(lines)
		targetKm = current.budget - used
		for i, chip in chips do
			chip.Visible = i <= current.sats
			for _, bit in chip:GetChildren() do
				(bit :: Frame).BackgroundTransparency = if i <= current.sats - sats then 0 else 0.8
			end
		end
		if satArmed and sats >= current.sats then
			satArmed = false
		end
		if satButton then
			satButton.BackgroundColor3 = if satArmed then hex("#4B3A8C") else C.raised
		end
		for _, view in views do
			view.hit = if s and not over then Logic.stormHits(round, s.data, view.line) else nil
			view.color = lineColor(view)
			view.arc.color(view.color, if view.cut then 0.75 else 0)
		end
		if s then
			stormText.Text = if danger == 0
				then TEXT.stormSafe
				elseif danger == 1 then TEXT.stormOne
				else string.format(TEXT.stormMany, danger)
			stormText.TextColor3 = if danger == 0 then C.good else C.storm
		end
		if all and not allSet and stageIndex > 0 and not over then
			ctx.status(if s then TEXT.allSafe else TEXT.allSet)
			Bus.fire("Sound", "done")
		end
		allSet = all and #list > 0
		waiting = danger
		local ready = allSet and not (s and s.phase == "passing")
		liveButton.BackgroundColor3 = if ready then hex("#1C9A5F") else UIKit.colors.line
		liveButton.Text = if s then TEXT.ready else TEXT.live
		liveStroke.Transparency = if ready then 0.1 else 1
		ctx.progress((stageIndex - 1 + (if #list > 0 then reached / #list else 1) * 0.95) / #round.stages)
		-- for the robot
		local net = {}
		for _, line in lines do
			table.insert(net, `{line.a}-{line.b}-{if line.sat then "s" else "c"}`)
		end
		folder:SetAttribute("Lines", table.concat(net, " "))
		folder:SetAttribute("Stage", stageIndex)
		folder:SetAttribute("Budget", current.budget)
		folder:SetAttribute("Sats", current.sats)
		folder:SetAttribute(
			"Storm",
			if s
				then `{s.data.latA} {s.data.lonA} {s.data.latB} {s.data.lonB} {s.data.radius} {s.phase}`
				else ""
		)
	end

	-- Lines ---------------------------------------------------------------------------------------
	local lineWide = if ctx.level == 1 then 0.045 else 0.075
	local function satellite(): Model
		local model = Instance.new("Model")
		model.Name = "Satellite"
		local k = if ctx.level == 1 then 0.6 else 1
		local function bit(size: Vector3, at: CFrame, color: Color3, neon: boolean?): BasePart
			local p = Instance.new("Part")
			p.Size, p.CFrame, p.Color = size * k, at, color
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			p.Material = if neon then NEON else Enum.Material.SmoothPlastic
			p.Parent = model
			return p
		end
		model.PrimaryPart = bit(Vector3.new(0.22, 0.22, 0.26), CFrame.identity, hex("#F2F4F8"))
		for _, x in { -1, 1 } do
			bit(Vector3.new(0.42, 0.02, 0.24), CFrame.new(x * 0.36 * k, 0, 0), hex("#5B6BE0"))
			bit(Vector3.new(0.02, 0.03, 0.24), CFrame.new(x * 0.36 * k, 0, 0), hex("#C9D2FF"))
		end
		bit(Vector3.new(0.09, 0.09, 0.09), CFrame.new(0, 0.15 * k, 0), C.bad, true)
		return model
	end
	local function addLine(line: Logic.Line)
		table.insert(lines, line)
		local a, b = nodes[line.a], nodes[line.b]
		local arc = globe.arc(a.lat, a.lon, b.lat, b.lon, C.line, lineWide)
		local view: LineView = { line = line, arc = arc, grow = 0, cut = false, color = C.line }
		if line.sat then
			arc.place(a.lat, a.lon, b.lat, b.lon, 0.16)
			local body = satellite()
			local top = arc.at(0.5)
			body:PivotTo(CFrame.lookAt(top, top + (arc.at(0.55) - top), (top - globe.center).Unit))
			body.Parent = globe.model
			view.body = body
		end
		arc.show(0)
		table.insert(views, view)
		Bus.fire("Sound", "plug")
		refresh()
		if #lines == 1 and not undoTold then
			undoTold = true
			ctx.status(TEXT.undo)
		elseif waiting > 0 and storm then
			ctx.status(if waiting == 1 then TEXT.stormOne else string.format(TEXT.stormMany, waiting))
		elseif waiting > 0 then
			ctx.status(if waiting == 1 then TEXT.waitingOne else string.format(TEXT.waiting, waiting))
		end
	end
	local function removeLine(view: LineView)
		table.remove(lines, table.find(lines, view.line))
		table.remove(views, table.find(views, view))
		view.arc.destroy()
		if view.body then
			view.body:Destroy()
		end
		Bus.fire("Sound", "click")
		allSet = false
		refresh()
	end

	-- Calls travel home as sparks -----------------------------------------------------------------
	type Call = { path: { number }, at: number, wait: number }
	local calls: { Call } = {}
	local nextCall = 0.5
	local caller = 0
	local function hop(call: Call): boolean
		local a, b = call.path[call.at], call.path[call.at + 1]
		if not b then
			local home = nodeViews[a]
			home.grow.speed += 1.6
			return false
		end
		for _, view in views do
			local l = view.line
			if ((l.a == a and l.b == b) or (l.a == b and l.b == a)) and not view.cut and view.grow >= 1 then
				call.wait = view.arc.pulse(C.white, l.a == b)
				call.at += 1
				return true
			end
		end
		return false
	end
	local function callsStep(delta: number)
		nextCall -= delta
		if nextCall <= 0 and #views > 0 then
			nextCall = if over then 0.12 else 0.55
			local s = storm
			local callers = {}
			for _, index in Logic.ordered(round, stageIndex) do
				if (ways[index] or 0) > 0 then
					table.insert(callers, index)
				end
			end
			if #callers > 0 and #calls < 12 then
				local avoid = if s and s.phase == "passing" then s.avoid else nil
				caller += 1
				local index = callers[caller % #callers + 1]
				local count, path = Logic.ways(lines, index, avoid)
				if count > 0 then
					table.insert(calls, { path = path, at = 1, wait = 0 })
				end
			end
		end
		for i = #calls, 1, -1 do
			local call = calls[i]
			call.wait -= delta
			if call.wait <= 0 and not hop(call) then
				table.remove(calls, i)
			end
		end
	end

	-- Storm ---------------------------------------------------------------------------------------
	local LEAD = { [2] = 32, [3] = 45 }
	local lead = 32
	local PASS = 4.6
	local function onGround(la: number, lo: number, height: number, ahead: Vector3): CFrame
		local p = globe.at(la, lo, height)
		return CFrame.lookAt(p, p + ahead, (p - globe.center).Unit)
	end
	local function stormPart(parent: Instance, size: Vector3, color: Color3, neon: boolean?): Part
		local p = Instance.new("Part")
		p.Size, p.Color = size, color
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material = if neon then NEON else Enum.Material.SmoothPlastic
		p.Parent = parent
		return p
	end
	local function startStorm(data: Logic.Storm, again: boolean)
		lead = (LEAD[stageIndex] or 32) + (if again then 30 else 0)
		local model = Instance.new("Model")
		model.Name = "Storm"
		model.Parent = globe.model
		local puffs = {}
		local size = R * math.rad(data.radius / Logic.KM)
		for i = 0, 11 do
			local a = i * 2.4
			local out = (i / 11) ^ 0.6 * size * 0.85
			local big = size * (1.05 - i * 0.045)
			local puff =
				stormPart(model, Vector3.new(1, 0.75, 1) * big, if i % 3 == 0 then C.cloudDark else C.cloud)
			puff.Shape = Enum.PartType.Ball
			puff.Size = Vector3.new(1, 1, 1) * big
			puff.Material = Enum.Material.SmoothPlastic
			table.insert(puffs, {
				part = puff :: BasePart,
				x = math.cos(a) * out,
				y = (i % 4) * 0.09 * size,
				z = math.sin(a) * out,
				size = big,
			})
		end
		local bolt = stormPart(model, Vector3.new(0.07, 0.5, 0.07), hex("#FFF3A6"), true)
		-- arrows on the ground, all along the way
		local marks = {}
		local count = 13
		for i = 1, count do
			local share = i / count
			local la, lo = Logic.stormAt(data, share)
			local la2, lo2 = Logic.stormAt(data, share - 0.03)
			local ahead = globe.at(la, lo) - globe.at(la2, lo2)
			local at = onGround(la, lo, 0.06, ahead)
			local long = if i == count then size * 0.95 else size * 0.5
			for _, x in { -1, 1 } do
				local mark = stormPart(model, Vector3.new(0.07, 0.03, long), C.storm, true)
				mark.CFrame = at * CFrame.Angles(0, x * math.rad(38), 0) * CFrame.new(0, 0, long / 2)
				table.insert(marks, { part = mark :: BasePart, share = share })
			end
		end
		storm = {
			data = data,
			avoid = Logic.avoids(round, data),
			phase = "coming",
			left = lead,
			share = 0,
			model = model,
			puffs = puffs,
			marks = marks,
			bolt = bolt,
			judged = false,
			lost = {},
		}
		stormCard.Visible = true
		Bus.fire("Sound", "phone")
		ctx.status(TEXT.storm)
		local la, lo = Logic.stormAt(data, 0.45)
		turnTo(la, lo)
	end

	local nextStage: () -> ()
	local function endStorm(s: Storm)
		s.model:Destroy()
		storm = nil
		stormCard.Visible = false
		for _, view in views do
			if view.cut then
				view.cut = false
				view.grow = 0.35
			end
		end
		local lost = next(s.lost) ~= nil
		if lost then
			ctx.status(TEXT.stormOver)
		else
			ctx.good(TEXT.survived)
		end
		refresh()
		if #Logic.missing(round, stageIndex, lines) == 0 then
			nextStage()
		end
	end
	local function stormStep(s: Storm, delta: number)
		local wobble = 0
		if s.phase == "coming" then
			s.left -= delta
			stormTime.Text = string.format(TEXT.stormIn, math.max(math.ceil(s.left), 0))
			stormFill.Size = UDim2.new(math.clamp(s.left / lead, 0, 1), 0, 1, 0)
			wobble = math.sin(clock * 1.7) * 0.012
			if s.left <= 0 then
				s.phase = "passing"
				stormTime.Text = TEXT.stormNow
				Bus.fire("Sound", "swoosh")
				local la, lo = Logic.stormAt(s.data, 0.5)
				turnTo(la, lo)
				refresh()
			end
		else
			s.share += delta / PASS
			local changed = false
			for _, view in views do
				if view.hit and not view.cut and s.share >= view.hit then
					view.cut = true
					changed = true
					Bus.fire("Sound", "locked")
				end
			end
			if changed and not s.judged then
				s.judged = true
				local lost = {}
				for _, index in Logic.missing(round, stageIndex, lines, s.avoid) do
					s.lost[index] = true
					table.insert(lost, name(index))
				end
				if #lost > 0 then
					ctx.mistake(string.format(TEXT.lostCall, lost[1]))
				end
			end
			if changed then
				refresh()
			end
			if s.share >= 1.05 then
				endStorm(s)
				return
			end
		end
		local share = math.clamp(s.share + wobble, 0, 1)
		local la, lo = Logic.stormAt(s.data, share)
		local la2, lo2 = Logic.stormAt(s.data, share + 0.04)
		local grow = if s.phase == "coming"
			then math.min(1, (lead - s.left) * 2)
			else math.clamp((1.05 - s.share) * 8, 0.05, 1)
		local at = onGround(la, lo, 0.5, globe.at(la2, lo2) - globe.at(la, lo))
		local turned = at * CFrame.Angles(0, clock * 0.7, 0)
		for i, puff in s.puffs do
			local size = puff.size * grow * (1 + math.sin(clock * 2 + i) * 0.05)
			puff.part.Size = Vector3.new(size, size, size)
			puff.part.CFrame = turned * CFrame.new(puff.x * grow, puff.y, puff.z * grow)
		end
		local flash = (clock * 1.3 + math.sin(clock * 5) * 0.2) % 1 < 0.12
		s.bolt.Transparency = if flash then 0 else 1
		s.bolt.CFrame = turned * CFrame.new(0.2, -0.35, 0.1) * CFrame.Angles(0, 0, 0.35)
		for _, mark in s.marks do
			local near = (clock * 0.8 - mark.share * 2) % 1
			mark.part.Transparency = if mark.share < s.share + 0.03
				then 1
				else 0.1 + math.clamp(near, 0, 1) * 0.65
		end
	end

	-- Stages --------------------------------------------------------------------------------------
	local finale: () -> ()
	local function addRow(index: number)
		local y = 40 + #rows * 34
		local row = UIKit.button({
			Position = UDim2.fromOffset(6, y),
			Size = UDim2.fromOffset(234, 32),
			kind = "ghost",
			BackgroundTransparency = 1,
			radius = 8,
			ZIndex = 6,
			Parent = orders,
		}, function()
			turnTo(nodes[index].lat, nodes[index].lon)
		end)
		row.Name = "Row" .. index
		local dot = UIKit.box(row, 14, 16, 12, 12, C.wait, { c = true, rr = 0.5, z = 7 })
		local label = write(row, 28, 0, 118, 32, 18, name(index), C.white, "Left", "bold")
		label.TextTruncate = Enum.TextTruncate.AtEnd
		local state = write(row, 122, 0, 106, 32, 16, "", C.wait, "Right")
		table.insert(rows, { button = row, dot = dot, name = label, state = state, index = index })
		orders.Size = UDim2.fromOffset(246, 48 + #rows * 34)
		stormCard.Position = UDim2.fromOffset(0, 14 + 48 + #rows * 34 + 12)
	end
	function nextStage()
		if stageIndex == #round.stages then
			finale()
			return
		end
		stageIndex += 1
		local before = if stageIndex > 1 then current.budget else 0
		current = round.stages[stageIndex]
		if stageIndex > 1 then
			ctx.good(TEXT.stageDone)
		end
		local brewed: Logic.Storm? = nil
		local again = false
		if current.storm then
			-- fair for what stands on the globe now
			local kept = table.clone(lines)
			brewed, current.budget, again = Logic.brew(round, stageIndex, kept, rand)
			current.budget = math.max(current.budget, before)
			if stageIndex < #round.stages then
				local after = round.stages[stageIndex + 1]
				after.budget = math.max(after.budget, current.budget)
			end
		end
		local message = if stageIndex == 1
			then (if ctx.level == 1
				then TEXT.start
				elseif ctx.level == 2 then TEXT.startWorld
				else TEXT.startStorm)
			else TEXT.more
		for _, index in current.towns do
			reveal(nodeViews[index])
			addRow(index)
			if current.two[index] then
				message = string.format(TEXT.two, name(index))
			end
		end
		if stageIndex > 1 then
			extraText.Text = string.format(TEXT.extra, thousands(current.budget - before))
			extraText.TextTransparency = if current.budget > before then 0 else 1
			UIKit.tween(
				extraText,
				3,
				{ TextTransparency = 1 },
				Enum.EasingStyle.Quint,
				Enum.EasingDirection.In
			)
			local first = current.towns[1]
			if first and not brewed then
				turnTo(nodes[first].lat, nodes[first].lon)
			end
		end
		ctx.status(message)
		if brewed then
			startStorm(brewed, again)
		end
		local renamed = current.rename
		if renamed then
			ctx.after(5.5, function()
				if over then
					return
				end
				local one = nodes[renamed]
				local old = one.name
				one.name = one.rename or old
				local view = nodeViews[renamed]
				view.text.Text = one.name
				view.width = #one.name * 8.8 + 32
				view.label.Size = UDim2.fromOffset(view.width, 26)
				view.grow.speed += 9
				UIKit.burst(stage, view.spot.X, view.spot.Y, { count = 16, z = 6 })
				Bus.fire("Sound", "meow")
				ctx.status(string.format(TEXT.rename, old, one.name))
				refresh()
			end)
		end
		refresh()
		if current.storm and not brewed then
			ctx.status(TEXT.stormMissed)
			if #current.towns == 0 then
				ctx.after(1.6, nextStage)
			end
		end
	end

	local lastPress = -9
	function goLive()
		if over or stageIndex == 0 or clock - lastPress < 0.8 then
			return
		end
		lastPress = clock
		local s = storm
		if s and s.phase ~= "coming" then
			return
		end
		local missing = Logic.missing(round, stageIndex, lines)
		local text: string? = nil
		if #missing > 0 then
			local index = missing[1]
			text = string.format(if ways[index] > 0 then TEXT.noTwo else pick(TEXT.noWay), name(index))
		elseif s then
			missing = Logic.missing(round, stageIndex, lines, s.avoid)
			if #missing > 0 then
				text = string.format(TEXT.noSafe, name(missing[1]))
			end
		end
		if text then
			ctx.mistake(text)
			ctx.status(text)
			for _, index in missing do
				nodeViews[index].grow.speed += 12
			end
			local one = nodes[missing[1]]
			turnTo(one.lat, one.lon)
			return
		end
		Bus.fire("Sound", "upgrade")
		if s then
			s.left = math.min(s.left, 0.4)
		else
			nextStage()
		end
	end

	-- The final moment ------------------------------------------------------------------------------
	local night: { { part: BasePart, from: Color3, to: Color3, at: number } } = {}
	local finalTime = 0
	local lit: { { part: BasePart, at: number } } = {}
	local depth: { [LineView]: number } = {}
	local spun = false
	function finale()
		over = true
		storm = nil
		ctx.status(TEXT.final)
		Bus.fire("Sound", "promotion")
		local home = nodes[1]
		for _, tile in globe.land do
			local away = GlobeMap.angle(home.lat, home.lon, tile.lat, tile.lon) / 180
			table.insert(night, {
				part = tile.part,
				from = tile.color,
				to = C.night:Lerp(tile.color, 0.12),
				at = away * 1.1,
			})
		end
		if globe.sea then
			table.insert(night, { part = globe.sea, from = globe.sea.Color, to = C.nightSea, at = 0 })
		end
		for _, light in globe.lights(170) do
			local away = GlobeMap.angle(home.lat, home.lon, light.lat, light.lon) / 180
			table.insert(lit, { part = light.part, at = 0.3 + away * 1.5 })
		end
		-- lines wake up from home outwards
		local steps = { [1] = 0 }
		local queue = { 1 }
		local head = 1
		while head <= #queue do
			local at = queue[head]
			head += 1
			for _, view in views do
				local l = view.line
				local other = if l.a == at then l.b elseif l.b == at then l.a else nil
				if other then
					depth[view] = depth[view] or steps[at]
					if not steps[other] then
						steps[other] = steps[at] + 1
						table.insert(queue, other)
					end
				end
			end
		end
		for _, view in views do
			view.arc.color(C.idle)
		end
		for _, view in nodeViews do
			view.label.Visible, view.arrow.Visible = false, false
		end
		for _, frame in { orders, drum, stormCard } do
			frame.Visible = false
		end
		far = R + 11.2
		moveCamera(1.1)
		ride = nil
		globe.turn(28, home.lon, if calm then 0 else 0.7)
	end
	local function finalStep(delta: number)
		finalTime += delta
		for i = #night, 1, -1 do
			local one = night[i]
			local share = math.clamp((finalTime - one.at) / 0.5, 0, 1)
			if share > 0 then
				one.part.Color = one.from:Lerp(one.to, share)
			end
			if share >= 1 then
				night[i] = night[#night]
				night[#night] = nil
			end
		end
		for i = #lit, 1, -1 do
			if finalTime >= lit[i].at then
				lit[i].part.Transparency = 0
				lit[i] = lit[#lit]
				lit[#lit] = nil
			end
		end
		for view, step in depth do
			if finalTime > 0.35 + step * 0.22 then
				depth[view] = nil
				view.arc.color(if view.line.sat then C.sat else hex("#8FE6FF"))
				view.arc.width(lineWide * 1.5)
				view.arc.pulse(C.white)
			end
		end
		if finalTime > 0.8 and not spun then
			spun = true
			if not calm then
				local la, lo = globe.facing()
				globe.turn(la, lo + 179.9, 1.35)
				ctx.after(1.36, function()
					globe.turn(24, lo + 359.9, 1.35)
				end)
			end
			Bus.fire("Sound", "cheer")
		end
		if finalTime > 3.7 then
			local la, lo = globe.facing()
			if not calm then
				globe.turn(la, lo + 170, 40)
			end
			ctx.finish()
		end
	end

	-- Mouse and keys ------------------------------------------------------------------------------
	local press: { from: number?, spot: Vector2, last: Vector2, time: number, moved: boolean, line: LineView? }? =
		nil
	local turning: Vector2? = nil -- right button
	local hoverNode: number? = nil
	local hoverLine: LineView? = nil
	local snapped: number? = nil
	local preview = globe.arc(47, 13, 48, 14, C.line, lineWide * 1.1)
	preview.color(C.line, 1)
	local previewOn = false
	local tip =
		UIKit.box(stage, 0, 0, 120, 28, C.pill, { r = 14, t = 0.05, z = 8, stroke = C.white, st = 0.6 })
	tip.Name = "Tip"
	local tipText = write(tip, 0, 0, 120, 28, 18, "", C.white, "Center", "bold")
	tipText.Size = UDim2.fromScale(1, 1)
	tipText.ZIndex = 9
	local tipStroke = tip:FindFirstChildOfClass("UIStroke") :: UIStroke
	tip.Visible = false
	local ring = UIKit.box(
		stage,
		0,
		0,
		34,
		34,
		C.white,
		{ c = true, rr = 0.5, t = 1, stroke = C.white, sw = 3, z = 4 }
	)
	ring.Name = "Ring"
	local ringStroke = ring:FindFirstChildOfClass("UIStroke") :: UIStroke
	ring.Visible = false
	local ringGrow = BoardKit.spring(1, 300, 14)

	local function nearestNode(p: Vector2, reach: number, except: number?): number?
		local best, distance = nil, reach
		for _, view in nodeViews do
			if view.ordered and view.shown and view.index ~= except then
				local d = (view.spot - p).Magnitude
				if d < distance then
					best, distance = view.index, d
				end
			end
		end
		return best
	end
	local function nearestLine(p: Vector2): LineView?
		local best, distance = nil, 11
		for _, view in views do
			local before: Vector2? = nil
			for i = 0, 16 do
				local world = view.arc.at(i / 16)
				-- hidden by the globe?
				local d = world - eye
				local mid = globe.center - eye
				local along = math.clamp(mid:Dot(d.Unit), 0, d.Magnitude)
				if (mid - d.Unit * along).Magnitude < R * 0.985 and along < d.Magnitude - 0.05 then
					before = nil
					continue
				end
				local q = project(world)
				if before then
					local way = q - before
					local t = math.clamp((p - before):Dot(way) / math.max(way:Dot(way), 1e-3), 0, 1)
					local gap = (before + way * t - p).Magnitude
					if gap < distance then
						best, distance = view, gap
					end
				end
				before = q
			end
		end
		return best
	end
	local function onCard(p: Vector2): boolean
		for _, frame in { orders, drum, stormCard } do
			local at, size = frame.Position, frame.Size
			if
				frame.Visible
				and p.X >= at.X.Offset
				and p.X <= at.X.Offset + size.X.Offset
				and p.Y >= at.Y.Offset
				and p.Y <= at.Y.Offset + size.Y.Offset
			then
				return true
			end
		end
		return false
	end
	local function canBuild(): boolean
		local s = storm
		return not over and not (s and s.phase == "passing")
	end
	local function refuse(why: string, km: number, full: number?): string
		if why == "long" then
			return if round.satLimit > 0
				then string.format(TEXT.longSat, thousands(km))
				else string.format(TEXT.long, thousands(km), thousands(round.limit))
		elseif why == "nosat" then
			return TEXT.satNone
		elseif why == "far" then
			return string.format(TEXT.far, thousands(km))
		elseif why == "full" then
			return string.format(TEXT.full, name(full or 1))
		elseif why == "budget" then
			local used = Logic.used(lines)
			return string.format(TEXT.budget, thousands(used + km - current.budget))
		end
		return TEXT.double
	end
	local function release()
		local p = press
		if not p then
			return
		end
		press = nil
		local from = p.from
		if from and snapped and canBuild() then
			local to = snapped :: number
			local why, sat, km, full = Logic.check(round, current, lines, from, to, satArmed)
			if why == "ok" then
				satArmed = false
				addLine({ a = from, b = to, km = km, sat = sat })
			else
				Bus.fire("Sound", "buzz")
				ctx.status(refuse(why, km, full))
			end
		elseif not p.moved and p.line and table.find(views, p.line) and canBuild() then
			removeLine(p.line)
		end
		snapped = nil
	end
	ctx.connect(UserInputService.InputBegan, function(input: InputObject, typed: boolean)
		-- without a station the backdrop of the host lies behind the game and catches every click
		if over or (typed and ctx.board ~= nil) then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 then
			look()
			local p = mouse()
			if onCard(p) or p.Y < -8 then
				return
			end
			-- the names at the edge turn the globe
			for _, view in nodeViews do
				local at, size = view.label.Position, view.label.Size
				if
					view.hot
					and p.X >= at.X.Offset - 24
					and p.X <= at.X.Offset + size.X.Offset + 24
					and math.abs(p.Y - at.Y.Offset - 13) < 18
				then
					Bus.fire("Sound", "click")
					turnTo(view.node.lat, view.node.lon)
					return
				end
			end
			local index = nearestNode(p, 30)
			press = {
				from = index,
				spot = p,
				last = p,
				time = 0,
				moved = false,
				line = if index then nil else nearestLine(p),
			}
			ride = nil
			if index then
				Bus.fire("Sound", "click")
				ringGrow.speed += 6
			end
		elseif kind == Enum.UserInputType.MouseButton2 then
			look()
			turning = mouse()
			ride = nil
		end
	end)
	ctx.connect(UserInputService.InputEnded, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			release()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			turning = nil
		end
	end)
	ctx.connect(UserInputService.InputChanged, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseWheel and not over then
			far = math.clamp(far - input.Position.Z * 0.9, NEAR, FAR)
			moveCamera(0.15)
		end
	end)
	ctx.key(Enum.KeyCode.Space, armSat)
	ctx.key(Enum.KeyCode.Return, function()
		goLive()
	end)

	local function turnBy(p: Vector2, last: Vector2)
		-- so far that the ground stays under the mouse
		local pixels = 600 / (2 * (far - R * 0.9) * FOV) * R -- per radian
		goalLon -= math.deg((p.X - last.X) / pixels)
		goalLat = math.clamp(goalLat + math.deg((p.Y - last.Y) / pixels), -78, 78)
	end
	local KEYS = {
		{ Enum.KeyCode.A, Enum.KeyCode.Left, 0, -1 },
		{ Enum.KeyCode.D, Enum.KeyCode.Right, 0, 1 },
		{ Enum.KeyCode.W, Enum.KeyCode.Up, 1, 0 },
		{ Enum.KeyCode.S, Enum.KeyCode.Down, -1, 0 },
	}
	local function input(delta: number)
		local p = mouse()
		local speed = 78 * math.clamp((far - R) / 10, 0.3, 1) * delta
		for _, key in KEYS do
			if
				UserInputService:IsKeyDown(key[1] :: Enum.KeyCode)
				or UserInputService:IsKeyDown(key[2] :: Enum.KeyCode)
			then
				ride = nil
				goalLat = math.clamp(goalLat + (key[3] :: number) * speed, -78, 78)
				goalLon += (key[4] :: number) * speed
			end
		end
		local before = turning
		if before then
			turnBy(p, before)
			turning = p
		end
		local now = press
		if now then
			now.time += delta
			if (p - now.spot).Magnitude > 7 then
				now.moved = true
			end
			if not now.from then
				if now.moved then
					turnBy(p, now.last)
				end
			elseif now.moved and now.time > 0.35 and not snapped then
				-- a line that is pulled to the edge turns the globe
				local middle = project(globe.center)
				local out = p - middle
				local edge = math.min(600 * R / math.sqrt(far * far - R * R) / (2 * FOV), 290)
				if out.Magnitude > edge * 0.9 then
					local way = out.Unit * math.min((out.Magnitude / edge - 0.9) * 5, 1) * speed * 0.8
					goalLon += way.X
					goalLat = math.clamp(goalLat - way.Y, -78, 78)
				end
			end
			now.last = p
		end
		local to = ride
		if to then
			local way = GlobeMap.wrap(to.lon - goalLon)
			local k = if calm then 1 else 1 - math.exp(-delta * 5)
			goalLat += (to.lat - goalLat) * k
			goalLon += way * k
			if math.abs(way) < 0.3 and math.abs(to.lat - goalLat) < 0.3 then
				ride = nil
			end
		end
		local k = if calm then 1 else 1 - math.exp(-delta * 16)
		local dLat, dLon = goalLat - lat, goalLon - lon
		if math.abs(dLat) + math.abs(dLon) > 0.02 then
			lat += dLat * k
			lon += dLon * k
			globe.spin(globe.look(lat, lon))
		end
	end

	-- Names that never lie on each other ----------------------------------------------------------
	type Rect = { x: number, y: number, w: number, h: number }
	local function free4(list: { Rect }, x: number, y: number, w: number, h: number): boolean
		if x < 2 or y < 4 or x + w > 1238 or y + h > 596 then
			return false
		end
		for _, r in list do
			if x < r.x + r.w and x + w > r.x and y < r.y + r.h and y + h > r.y then
				return false
			end
		end
		return true
	end
	local pinPixels = 10
	local function slotAt(slot: number, p: Vector2, w: number): (number, number)
		local gap = pinPixels + 6 + (slot - 1) // 8 * 24
		local side = (slot - 1) % 8
		if side == 0 then
			return p.X + gap, p.Y - 13
		elseif side == 1 then
			return p.X - gap - w, p.Y - 13
		elseif side == 2 then
			return p.X - w / 2, p.Y - gap - 26
		elseif side == 3 then
			return p.X - w / 2, p.Y + gap
		elseif side == 4 then
			return p.X + gap * 0.6, p.Y - gap - 22
		elseif side == 5 then
			return p.X + gap * 0.6, p.Y + gap - 4
		elseif side == 6 then
			return p.X - gap * 0.6 - w, p.Y - gap - 22
		end
		return p.X - gap * 0.6 - w, p.Y + gap - 4
	end
	local order: { NodeView } = {}
	for _, kind in { "home", "town", "relay" } do
		for _, view in nodeViews do
			if view.node.kind == kind then
				table.insert(order, view)
			end
		end
	end
	local function names()
		local taken: { Rect } = {}
		for _, frame in { orders, drum, stormCard } do
			if frame.Visible then
				local at, size = frame.Position, frame.Size
				table.insert(
					taken,
					{ x = at.X.Offset, y = at.Y.Offset, w = size.X.Offset + 4, h = size.Y.Offset + 4 }
				)
			end
		end
		for _, view in order do
			if view.shown and view.ordered then
				table.insert(taken, { x = view.spot.X - 11, y = view.spot.Y - 11, w = 22, h = 22 })
			end
		end
		if tip.Visible then
			table.insert(taken, {
				x = tip.Position.X.Offset,
				y = tip.Position.Y.Offset,
				w = tip.Size.X.Offset,
				h = tip.Size.Y.Offset,
			})
		end
		local middle = project(globe.center)
		local edge = 600 * R / math.sqrt(far * far - R * R) / (2 * FOV)
		pinPixels = pinSize * 0.75 * 640 / (2 * FOV * (far - R))
		for _, view in order do
			local label, arrow = view.label, view.arrow
			label.Visible, arrow.Visible, view.hot = false, false, false
			if not view.ordered then
				continue
			end
			if view.shown then
				for try = 0, 24 do
					local slot = if try == 0 then view.slot else try
					local x, y = slotAt(slot, view.spot, view.width)
					if free4(taken, x, y, view.width, 26) then
						view.slot = slot
						label.Position = UDim2.fromOffset(math.round(x), math.round(y))
						label.Visible = true
						table.insert(taken, { x = x - 2, y = y - 1, w = view.width + 4, h = 28 })
						break
					end
				end
			elseif view.node.kind ~= "relay" then
				-- behind the globe: an arrow at its edge
				local out = view.world - globe.center
				local way = Vector2.new(out:Dot(eyeX), -out:Dot(eyeY))
				way = if way.Magnitude > 0.01 then way.Unit else Vector2.new(1, 0)
				local angle = math.atan2(way.Y, way.X)
				for try = 0, 40 do
					local turned = angle + (if try % 2 == 0 then 1 else -1) * (try + 1) // 2 * 0.07
					local dx, dy = math.cos(turned), math.sin(turned)
					local x, y = middle.X + dx * (edge + 20), middle.Y + dy * (edge + 20)
					-- near the globe only its middle is on the screen
					local shrink = 1
					if x > RIGHT - 24 or x < LEFT + 24 or y < 24 or y > 576 then
						local limitX = if dx > 0
							then (RIGHT - 24 - middle.X) / dx
							else (LEFT + 24 - middle.X) / dx
						local limitY = if dy > 0 then (576 - middle.Y) / dy else (24 - middle.Y) / dy
						shrink = math.min(math.abs(limitX), math.abs(limitY))
						x, y = middle.X + dx * shrink, middle.Y + dy * shrink
					end
					local lx = if dx >= 0 and x + 16 + view.width < 988 or x - 16 - view.width < 252
						then x + 16
						else x - 16 - view.width
					if free4(taken, x - 12, y - 12, 24, 24) and free4(taken, lx, y - 13, view.width, 26) then
						-- the arrow points away from the middle
						arrow.Position = UDim2.fromOffset(math.round(x), math.round(y))
						arrow.Rotation = math.deg(angle)
						label.Position = UDim2.fromOffset(math.round(lx), math.round(y - 13))
						arrow.Visible, label.Visible, view.hot = true, true, true
						table.insert(taken, { x = x - 13, y = y - 13, w = 26, h = 26 })
						table.insert(taken, { x = lx - 2, y = y - 14, w = view.width + 4, h = 28 })
						break
					end
				end
			end
		end
	end

	-- Feedback while pulling ----------------------------------------------------------------------
	local function say(at: Vector2, text: string, color: Color3)
		local w = #text * 9 + 26
		tip.Visible = true
		tipText.Text, tipText.TextColor3, tipStroke.Color = text, color, color
		tip.Size = UDim2.fromOffset(w, 28)
		tip.Position = UDim2.fromOffset(
			math.round(math.clamp(at.X - w / 2, LEFT, RIGHT - w)),
			math.round(math.clamp(at.Y + 30, 4, 568))
		)
	end
	local function feedback(delta: number)
		local p = mouse()
		tip.Visible, ring.Visible = false, false
		local wantKm = 0
		local now = press
		local wasLine, wasNode = hoverLine, hoverNode
		hoverLine, hoverNode = nil, nil
		local pulling = false
		if now and now.from and canBuild() then
			local from = nodes[now.from]
			local before = snapped
			snapped = nearestNode(p, snapReach, now.from)
			if snapped and snapped ~= before then
				Bus.fire("Sound", "step")
				BoardKit.set(ringGrow, 1.5)
				ringGrow.goal = 1
			end
			if now.moved then
				pulling = true
				local la, lo = under()
				local text, color
				local to = snapped
				local sat, km = false, 0
				if to then
					la, lo = nodes[to].lat, nodes[to].lon
					local why, bySat, far_ = Logic.check(round, current, lines, now.from, to, satArmed)
					sat, km = bySat, far_
					color = if why ~= "ok" then C.bad elseif sat then C.sat else C.good
					text = if why == "full"
						then TEXT.free[0]
						elseif sat and why == "ok" then `{thousands(km)} km, {TEXT.satellite}`
						else `{thousands(km)} km`
					local view = nodeViews[to]
					ring.Visible = true
					ring.Position = UDim2.fromOffset(view.spot.X, view.spot.Y)
					ringStroke.Color = color
				else
					km = Logic.km(from, { lat = la, lon = lo })
					local _, sats = Logic.used(lines)
					sat = satArmed or (km > round.limit and current.sats > sats)
					local used = Logic.used(lines)
					local bad = not sat and (km > round.limit or used + km > current.budget)
					color = if bad then C.bad elseif sat then C.sat else C.white
					text = if sat then `{thousands(km)} km, {TEXT.satellite}` else `{thousands(km)} km`
				end
				wantKm = if sat then 0 else km
				if km > 15 then
					preview.place(from.lat, from.lon, la, lo, if sat then 0.16 else 0)
					preview.color(color, 0.1)
					previewOn = true
				end
				say(p, text, color)
			end
		elseif not now and not turning and not over and not onCard(p) then
			hoverNode = nearestNode(p, 30)
			if hoverNode then
				local view = nodeViews[hoverNode]
				ring.Visible = true
				ring.Position = UDim2.fromOffset(view.spot.X, view.spot.Y)
				ringStroke.Color = C.white
				local left = Logic.PORTS - Logic.degree(lines, hoverNode)
				say(view.spot, TEXT.free[left] or "", if left > 0 then C.white else C.bad)
				if wasNode ~= hoverNode then
					BoardKit.set(ringGrow, 1.4)
					ringGrow.goal = 1
				end
			else
				hoverLine = nearestLine(p)
				if hoverLine and canBuild() then
					say(p, `{thousands(hoverLine.line.km)} km, {TEXT.click}`, C.white)
				end
			end
		end
		if wasLine ~= hoverLine then
			if wasLine and table.find(views, wasLine) then
				wasLine.arc.width(lineWide)
				wasLine.arc.color(wasLine.color)
			end
			if hoverLine then
				hoverLine.arc.width(lineWide * 1.9)
				hoverLine.arc.color(C.white)
				Bus.fire("Sound", "step")
			end
		end
		if not pulling and previewOn then
			preview.color(C.line, 1)
			previewOn = false
		end
		local size = 36 * BoardKit.step(ringGrow, delta)
		ring.Size = UDim2.fromOffset(size, size)
		-- the drum
		shownKm += (targetKm - shownKm) * (1 - math.exp(-delta * 10))
		kmText.Text = thousands(math.max(shownKm, 0)) .. " km"
		local share = math.clamp(shownKm / math.max(current.budget, 1), 0, 1)
		fill.Size = UDim2.new(share, 0, 1, 0)
		fill.BackgroundColor3 = if share < 0.12 then C.storm else C.line
		local part = math.clamp(wantKm / math.max(current.budget, 1), 0, share)
		want.Position = UDim2.new(share - part, 0, 0, 0)
		want.Size = UDim2.new(part, 0, 1, 0)
	end

	-- A ghost shows the first line ----------------------------------------------------------------
	local hint: GlobeKit.Arc? = nil
	local hintTo = 0
	if ctx.level == 1 and not ctx.exam then
		local best = math.huge
		for i = 2, #nodes do
			local km = Logic.km(nodes[1], nodes[i])
			if (nodes[i].kind == "relay" or table.find(round.stages[1].towns, i)) and km < best then
				best, hintTo = km, i
			end
		end
		local to = nodes[hintTo]
		hint = globe.arc(to.lat, to.lon, nodes[1].lat, nodes[1].lon, C.wait, lineWide * 0.8)
	end
	local hand = UIKit.box(
		stage,
		0,
		0,
		24,
		24,
		C.wait,
		{ c = true, rr = 0.5, t = 0.35, stroke = C.white, sw = 2, z = 7 }
	)
	hand.Visible = false
	local function hintStep()
		local arc = hint
		if not arc then
			return
		end
		if #lines > 0 or over then
			arc.destroy()
			hint = nil
			hand.Visible = false
			return
		end
		local t = clock % 2.4
		local share = math.clamp((t - 0.4) / 1.2, 0, 1)
		share = share * share * (3 - 2 * share)
		arc.show(share)
		arc.color(C.wait, if t > 2 then 0.2 + (t - 2) * 2 else 0.2)
		local p = project(arc.at(share))
		hand.Visible = press == nil
		hand.Position = UDim2.fromOffset(p.X, p.Y)
	end

	-- Every frame ---------------------------------------------------------------------------------
	ctx.every(function(delta: number)
		delta = math.min(delta, 0.1)
		clock += delta
		look()
		if over then
			finalStep(delta)
		else
			free -= delta
			if free <= 0 then
				input(delta)
			end
		end
		for _, view in nodeViews do
			if view.ordered then
				view.world = globe.at(view.node.lat, view.node.lon, 0.08)
				view.spot = project(view.world)
				local p = view.spot
				view.shown = facing(view.world) and p.Y > 8 and p.Y < 592 and p.X > LEFT and p.X < RIGHT
				local before = view.grow.value
				view.grow.goal = if hoverNode == view.index or snapped == view.index then 1.35 else 1
				local size = math.clamp(BoardKit.step(view.grow, delta), 0.05, 2)
				if math.abs(size - before) > 0.002 then
					view.head.Size =
						Vector3.new(view.headSize.X, view.headSize.Y * size, view.headSize.Z * size)
					view.plate.Size =
						Vector3.new(view.plateSize.X, view.plateSize.Y * size, view.plateSize.Z * size)
				end
			end
		end
		for _, view in views do
			if view.grow < 1 then
				view.grow = math.min(view.grow + delta * 3.4, 1)
				view.arc.show(if calm then 1 else view.grow)
				view.arc.color(view.color, 0)
			elseif view.hit and not view.cut and view ~= hoverLine then
				-- the storm wants this one
				local k = 0.5 + 0.5 * math.sin(clock * 7)
				view.arc.color(C.storm:Lerp(C.white, k * 0.5))
			end
		end
		if storm and not over then
			stormStep(storm :: Storm, delta)
		end
		callsStep(delta)
		if not over then
			feedback(delta)
			names()
			hintStep()
			if allSet and not (storm and storm.phase == "passing") then
				liveStroke.Transparency = 0.35 + 0.35 * math.sin(clock * 5)
			end
		else
			tip.Visible, ring.Visible, hand.Visible = false, false, false
			preview.color(C.line, 1)
		end
	end)
	ctx.cleanup(function()
		globe.destroy()
	end)
	look()
	nextStage()
end

return { play = play }
