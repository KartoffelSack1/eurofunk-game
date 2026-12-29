--!strict
--[[
Clear the Line: tune the own wave onto the wave of a caller, like an old radio. Rules and texts: shared/tasks/ClearLineLogic.
The telephone lab stands on the Board of the station. Knobs turn with mouse, wheel or keys, Space locks.
For the robot: the folder Lab has the attributes Phase (ring, tune, clear, end), Call, Voice (number of the nearest one),
own knobs ("own_pitch"), goals ("goal1_pitch"), Fits; parts Knob_pitch, Knob_strength, Knob_echo, LockButton.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logic = require(Shared:WaitForChild("tasks"):WaitForChild("ClearLineLogic"))
local BoardKit = require(script.Parent:WaitForChild("BoardKit"))
local Bus = require(script.Parent.Parent:WaitForChild("Bus"))
local TaskCtx = require(script.Parent.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local TEXT = {
	first = "Turn the pitch until your yellow wave lies on the wave of the caller.",
	both = "Now both knobs. Pitch is how close the waves are, strength is how high.",
	drift = "This caller walks around. Stay on the wave until everything is said.",
	two = "Two voices on one line. Catch one after the other.",
	exam = "Tune in. Somebody has a problem.",
	listen = "There. Keep it.",
	lost = "Almost. Come back to the wave.",
	drop = "Dropout. Leave the knobs, the voice comes back.",
	locked = "Locked.",
	second = "One voice is clear. Now the other one.",
	good = {
		"Clear as a bell.",
		"Loud and clear.",
		"I hear you!",
		"No noise left.",
		"Sauber.",
		"Problem heard.",
	},
	hung = {
		"Click. You hung up. The caller tries again.",
		"Locked on pure noise. The caller starts again.",
		"Too early. That was the weather, not the caller.",
	},
	ring = "Line %d rings.",
	done = "All lines are clear.",
	big = "ALL LINES CLEAR",
	quiet = "Nobody is waiting. Enjoy it.",
	knob = { pitch = "PITCH", strength = "STRENGTH", echo = "ECHO" },
	lock = "LOCK",
	space = "SPACE",
	you = "YOU",
	caller = "CALLER",
	signal = "SIGNAL",
	name = "LINE LAB 3",
}
local function hex(text: string): Color3
	return Color3.fromHex(text)
end
local C = {
	face = hex("#7C8F88"),
	faceDark = hex("#5B6C67"),
	wood = hex("#8C5A33"),
	cream = hex("#EFE6D0"),
	creamDark = hex("#CFC3A6"),
	black = hex("#0A0D0E"),
	glass = hex("#04140F"),
	grid = hex("#1E5A48"),
	ink = hex("#1A1D21"),
	steel = hex("#B4BCC4"),
	red = hex("#E4003B"),
	amber = hex("#FFB02E"),
	green = hex("#3DF08C"),
	white = hex("#FFFFFF"),
	own = hex("#FFD53D"),
	muted = hex("#7C9A8E"),
}
local VOICES = { hex("#38DDF5"), hex("#FF7ABF") }
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local CYLINDER, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local FACING = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder that looks at the player
local PIECES = 92 -- of a wave
local SWEEP = math.rad(270) -- of a knob
local SCREEN = { x = -1.45, y = 2.0, w = 11.7, h = 4.5 }
local KNOB_Y = -3.42

type Wave = { bits: { BasePart }, color: Color3, high: BoardKit.Spring, jitter: { number } }
type KnobView = {
	id: string,
	x: number,
	prop: BoardKit.Prop,
	ring: BasePart,
	size: BoardKit.Spring,
	angle: number,
	on: boolean,
	cap: BasePart,
}

local function pick(ctx: TaskCtx.Ctx, list: { string }): string
	return list[ctx.random:NextInteger(1, #list)]
end

local function play(ctx: TaskCtx.Ctx)
	local info = Logic.levels[ctx.level]
	local gloves = ctx.tools.MSol == true
	local calm = ctx.reducedMotion
	local function rand(): number
		return ctx.random:NextNumber()
	end
	local function noise(): number -- only for the picture, so that the game stays the same for one seed
		return math.random()
	end
	local calls = Logic.deal(ctx.level, rand)
	local own = Logic.start()
	local board = BoardKit.open(ctx, 4.4, 2.6, 1.6)
	ctx.camera(BoardKit.view(board, 0.7, 3.7), 0.6)
	do
		local folder = Instance.new("Folder")
		folder.Name = "Lab"
		folder.Parent = board.folder
		board = table.clone(board)
		board.folder = folder
	end
	local lab = board.folder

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
	local function disc(
		name: string,
		wide: number,
		deep: number,
		x: number,
		y: number,
		z: number,
		color: Color3,
		props: { [string]: any }?
	): BasePart
		local all: { [string]: any } = { Color = color, Shape = CYLINDER }
		for key, value in props or {} do
			all[key] = value
		end
		return BoardKit.part(board, name, Vector3.new(deep, wide, wide), CFrame.new(x, y, z) * FACING, all)
	end
	-- words on a clear plate in front of something
	local function sign(
		words: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		size: number,
		color: Color3
	): TextLabel
		local plate = part("Sign", w, h, 0.02, x, y, z, { Transparency = 1 })
		return UIKit.label({
			Size = UDim2.fromScale(1, 1),
			Text = words,
			TextColor3 = color,
			TextSize = size,
			TextXAlignment = Enum.TextXAlignment.Center,
			heavy = true,
			Parent = BoardKit.screen(plate, math.round(w * 100), math.round(h * 100), 0.3),
		})
	end

	-- The cabinet -----------------------------------------------------------------------------
	part("Case", 15.2, 9.2, 1.3, 0, 0, -0.9, { Color = C.face })
	for side = -1, 1, 2 do
		part(
			"Cheek",
			0.42,
			9.5,
			1.9,
			side * 7.75,
			0,
			-0.75,
			{ Color = C.wood, Material = Enum.Material.Wood }
		)
		part("Strip", 0.08, 9.2, 0.1, side * 7.48, 0, -0.22, { Color = C.steel, Material = METAL })
	end
	part("Shelf", 15.2, 0.1, 0.24, 0, -2.4, -0.16, { Color = C.steel, Material = METAL })
	part("Panel", 15, 2.1, 0.1, 0, -3.47, -0.22, { Color = C.faceDark })
	for i = -1, 1, 2 do
		for k = -1, 1, 2 do
			disc("Screw", 0.2, 0.1, i * 7.2, k * 4.35, -0.2, C.steel, { Material = METAL })
		end
		local lamp = part("Lamp", 0.2, 0.2, 0.2, i * 5, 3.5, 8, { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 20, 1.35, hex("#FFF4E4")
		light.Parent = lamp
	end

	-- The screen ------------------------------------------------------------------------------
	part("Bezel", SCREEN.w + 0.5, SCREEN.h + 0.42, 0.3, SCREEN.x, SCREEN.y, -0.14, { Color = C.ink })
	local glass = part("Glass", SCREEN.w, SCREEN.h, 0.1, SCREEN.x, SCREEN.y, 0.02, { Color = C.glass })
	local pixels = Vector2.new(math.round(SCREEN.w * 80), math.round(SCREEN.h * 80))
	local gui = BoardKit.screen(glass, pixels.X, pixels.Y)
	UIKit.box(gui, 0, 0, pixels.X, pixels.Y, hex("#0A3A2B"), { to = C.glass, dir = 90, t = 0.2 })
	for i = 1, 11 do
		UIKit.box(
			gui,
			pixels.X * i / 12,
			0,
			if i == 6 then 3 else 1,
			pixels.Y,
			C.grid,
			{ t = if i == 6 then 0.2 else 0.5 }
		)
	end
	for i = 1, 5 do
		UIKit.box(
			gui,
			0,
			pixels.Y * i / 6,
			pixels.X,
			if i == 3 then 3 else 1,
			C.grid,
			{ t = if i == 3 then 0.2 else 0.5 }
		)
	end
	local static: { Frame } = {}
	for i = 1, 70 do
		static[i] = UIKit.box(gui, 0, 0, 6, 4, hex("#BFFFE4"), { t = 1, z = 3 })
	end
	local flash = UIKit.box(gui, 0, 0, pixels.X, pixels.Y, C.red, { t = 1, z = 5 })
	local function corner(words: string, x: number, color: Color3)
		UIKit.box(gui, x, pixels.Y - 26, 44, 8, color, { r = 4, z = 4 })
		UIKit.label({
			Position = UDim2.fromOffset(x + 54, pixels.Y - 42),
			Size = UDim2.fromOffset(200, 40),
			Text = words,
			TextColor3 = color,
			TextSize = 28,
			bold = true,
			ZIndex = 4,
			Parent = gui,
		})
	end
	corner(TEXT.you, 24, C.own)
	corner(TEXT.caller .. (if info.voices == 2 then " 1" else ""), 160, VOICES[1])
	if info.voices == 2 then
		corner(TEXT.caller .. " 2", 370, VOICES[2])
	end
	local big = UIKit.label({
		Position = UDim2.fromScale(0, 0.02),
		Size = UDim2.fromScale(1, 0.25),
		Text = "",
		TextColor3 = C.white,
		TextSize = 84,
		TextXAlignment = Enum.TextXAlignment.Center,
		heavy = true,
		ZIndex = 6,
		Parent = gui,
	})
	local glow = Instance.new("SurfaceLight")
	glow.Face, glow.Color, glow.Angle, glow.Range, glow.Brightness =
		Enum.NormalId.Back, VOICES[1], 130, 12, 0.7
	glow.Parent = glass

	local function newWave(name: string, color: Color3): Wave
		local wave: Wave = { bits = {}, color = color, high = BoardKit.spring(0, 90, 13), jitter = {} }
		for i = 1, PIECES do
			wave.bits[i] = part(
				name,
				0.2,
				0.1,
				0.05,
				SCREEN.x,
				SCREEN.y,
				0.2,
				{ Color = color, Material = NEON, CastShadow = false }
			)
			wave.jitter[i] = 0
		end
		wave.jitter[PIECES + 1] = 0
		return wave
	end
	local mine = newWave("WaveOwn", C.own)
	local theirs: { Wave } = {}
	for v = 1, info.voices do
		theirs[v] = newWave("WaveCaller" .. v, VOICES[v])
	end
	local function drawWave(
		wave: Wave,
		knobs: Logic.Knobs,
		time: number,
		rough: number,
		z: number,
		thick: number,
		color: Color3
	)
		local high = wave.high.value
		local hidden = math.abs(high) < 0.01
		local lastX, lastY = 0, 0
		for i = 1, PIECES + 1 do
			local share = (i - 1) / PIECES * 2 - 1
			local x = SCREEN.x + share * (SCREEN.w / 2 - 0.15)
			local edge = 1 - share ^ 8 * 0.5
			local y = Logic.wave(knobs, share, time) * high * edge + wave.jitter[i] * rough
			y = SCREEN.y + math.clamp(y * 1.62, -SCREEN.h / 2 + 0.1, SCREEN.h / 2 - 0.1)
			if i > 1 then
				local bit = wave.bits[i - 1]
				local dx, dy = x - lastX, y - lastY
				bit.Transparency = if hidden then 1 else 0
				bit.Size = Vector3.new(math.sqrt(dx * dx + dy * dy) + thick * 0.55, thick, 0.05)
				bit.CFrame = board.at
					* CFrame.new((x + lastX) / 2, (y + lastY) / 2, z)
					* CFrame.Angles(0, 0, math.atan2(dy, dx))
				if bit.Color ~= color then
					bit.Color = color
				end
			end
			lastX, lastY = x, y
		end
	end

	-- Right side: signal lamp, meter, one small lamp for each call ----------------------------
	local RIGHT = 6.02
	disc("Collar", 2, 0.3, RIGHT, 3.25, -0.12, C.ink)
	disc("Collar", 1.82, 0.36, RIGHT, 3.25, -0.1, C.steel, { Material = METAL })
	local dome =
		part("Dome", 1.5, 1.5, 1.5, RIGHT, 3.25, 0.1, { Color = C.red, Material = NEON, Shape = BALL })
	local domeLight = Instance.new("PointLight")
	domeLight.Range, domeLight.Brightness, domeLight.Color = 9, 1.6, C.red
	domeLight.Parent = dome
	part("MeterRim", 2.6, 1.72, 0.24, RIGHT, 1.12, -0.14, { Color = C.ink })
	local meter = part("Meter", 2.4, 1.52, 0.06, RIGHT, 1.12, 0, { Color = C.cream })
	do
		local face = BoardKit.screen(meter, 240, 152, 0.25)
		for i = 0, 12 do
			local a = math.rad(-52 + i * 104 / 12)
			local color = if i >= 10 then hex("#17A35C") elseif i >= 6 then hex("#D88A12") else C.red
			UIKit.box(
				face,
				120 + math.sin(a) * 106,
				150 - math.cos(a) * 118,
				if i % 3 == 0 then 8 else 5,
				if i % 3 == 0 then 24 else 15,
				color,
				{
					c = true,
					rot = math.deg(a),
				}
			)
		end
		UIKit.label({
			Position = UDim2.fromScale(0, 0.52),
			Size = UDim2.fromScale(1, 0.24),
			Text = TEXT.signal,
			TextColor3 = C.ink,
			TextSize = 24,
			TextXAlignment = Enum.TextXAlignment.Center,
			heavy = true,
			Parent = face,
		})
	end
	local needle = part("Needle", 0.05, 1.12, 0.04, RIGHT, 1.12, 0.12, { Color = C.ink })
	disc("Axle", 0.3, 0.14, RIGHT, 0.42, 0.1, C.ink)
	local needleAt = BoardKit.spring(0, 130, 10)
	local lamps: { BasePart } = {}
	for i = 1, info.calls do
		local x = RIGHT + (i - (info.calls + 1) / 2) * 0.5
		disc("LampRim", 0.44, 0.2, x, -0.1, -0.12, C.ink)
		lamps[i] = part(
			"CallLamp",
			0.32,
			0.32,
			0.32,
			x,
			-0.1,
			0,
			{ Color = C.amber:Lerp(C.black, 0.6), Material = NEON, Shape = BALL }
		)
	end

	-- The display -----------------------------------------------------------------------------
	part("DisplayRim", 14.9, 1.86, 0.24, 0, -1.4, -0.14, { Color = C.ink })
	local display = part("Display", 14.6, 1.62, 0.06, 0, -1.4, 0, { Color = C.black })
	local panel = BoardKit.screen(display, 1460, 162)
	local function row(y: number, h: number, size: number, color: Color3): TextLabel
		return UIKit.label({
			Position = UDim2.fromOffset(26, y),
			Size = UDim2.fromOffset(1408, h),
			Text = "",
			TextColor3 = color,
			TextSize = size,
			TextWrapped = false,
			bold = true,
			Parent = panel,
		})
	end
	local who = row(8, 40, 34, C.muted)
	local count = row(8, 38, 30, C.muted)
	count.TextXAlignment = Enum.TextXAlignment.Right
	local rows = if info.voices == 2
		then { row(48, 52, 46, VOICES[1]), row(100, 52, 46, VOICES[2]) }
		else { row(58, 84, 56, C.green) }

	-- The controls ----------------------------------------------------------------------------
	local knobs: { KnobView } = {}
	local byId: { [string]: KnobView } = {}
	for i, id in info.knobs do
		local x = if #info.knobs == 2 then (i - 1.5) * 4.1 - 0.5 else (i - 2) * 3.3 - 0.62
		disc("KnobPlate", 1.94, 0.12, x, KNOB_Y, -0.14, C.ink)
		local ring =
			disc("KnobRing", 2.02, 0.08, x, KNOB_Y, -0.17, C.own, { Material = NEON, Transparency = 1 })
		for k = 0, 10 do
			local a = (k / 10 - 0.5) * SWEEP
			BoardKit.part(
				board,
				"Tick",
				Vector3.new(0.06, if k % 5 == 0 then 0.24 else 0.15, 0.05),
				CFrame.new(x, KNOB_Y, -0.1) * CFrame.Angles(0, 0, -a) * CFrame.new(0, 1.08, 0),
				{ Color = C.cream }
			)
		end
		local prop = BoardKit.prop(board, "Knob_" .. id)
		prop.add(
			"Skirt",
			Vector3.new(0.3, 1.66, 1.66),
			CFrame.new(0, 0, 0.1) * FACING,
			{ Color = C.creamDark, Shape = CYLINDER }
		)
		prop.add(
			"Grip",
			Vector3.new(0.7, 1.36, 1.36),
			CFrame.new(0, 0, 0.45) * FACING,
			{ Color = C.cream, Shape = CYLINDER }
		)
		for k = 1, 14 do
			local turn = CFrame.Angles(0, 0, k / 14 * math.pi * 2)
			prop.add(
				"Rib",
				Vector3.new(0.16, 0.12, 0.62),
				turn * CFrame.new(0.68, 0, 0.44),
				{ Color = C.creamDark }
			)
		end
		local cap = prop.add(
			"Cap",
			Vector3.new(0.1, 1.02, 1.02),
			CFrame.new(0, 0, 0.82) * FACING,
			{ Color = C.steel, Shape = CYLINDER, Material = METAL }
		)
		prop.add(
			"Pointer",
			Vector3.new(0.15, 0.62, 0.12),
			CFrame.new(0, 0.42, 0.86),
			{ Color = C.red, Material = NEON }
		)
		sign(TEXT.knob[id], x + 1.72, KNOB_Y + 0.1, -0.12, 1.5, 0.4, 24, C.cream).TextXAlignment =
			Enum.TextXAlignment.Center
		sign(tostring(i), x + 1.72, KNOB_Y - 0.34, -0.12, 0.5, 0.4, 26, C.own)
		local view: KnobView = {
			id = id,
			x = x,
			prop = prop,
			ring = ring,
			size = BoardKit.spring(1, 300, 18),
			angle = 99,
			on = true,
			cap = cap,
		}
		knobs[i] = view
		byId[id] = view
	end
	local lockX = 6.15
	part("LockPlate", 2.3, 1.72, 0.12, lockX, KNOB_Y, -0.14, { Color = C.ink })
	local lockButton = part("LockButton", 1.9, 1.2, 0.5, lockX, KNOB_Y + 0.14, 0.16, { Color = C.red })
	local lockLight =
		part("LockLight", 1.96, 0.1, 0.3, lockX, KNOB_Y - 0.6, 0, { Color = C.red, Material = NEON })
	do
		local face = BoardKit.screen(lockButton, 190, 120, 0.2)
		for i, words in { TEXT.lock, TEXT.space } do
			UIKit.label({
				Position = UDim2.fromScale(0, if i == 1 then 0.12 else 0.58),
				Size = UDim2.fromScale(1, if i == 1 then 0.46 else 0.26),
				Text = words,
				TextSize = if i == 1 then 54 else 24,
				TextXAlignment = Enum.TextXAlignment.Center,
				heavy = true,
				Parent = face,
			})
		end
	end
	local lockPress = BoardKit.spring(0, 320, 18)

	-- the telephone on the left
	local PHONE = Vector3.new(-6.25, KNOB_Y + 0.02, 0)
	part("Cradle", 1.9, 1.7, 0.2, PHONE.X, PHONE.Y, -0.12, { Color = C.ink })
	for i = -1, 1, 2 do
		part("Hook", 0.5, 0.16, 0.5, PHONE.X, PHONE.Y + i * 0.3, 0.14, { Color = C.steel, Material = METAL })
	end
	local phone = BoardKit.prop(board, "Handset")
	phone.add("Handle", Vector3.new(0.5, 1.5, 0.4), CFrame.new(0, 0, 0.34), { Color = C.red })
	for i = -1, 1, 2 do
		phone.add(
			"Ear" .. i,
			Vector3.new(0.5, 0.82, 0.82),
			CFrame.new(0, i * 0.7, 0.12) * FACING,
			{ Color = C.red, Shape = CYLINDER }
		)
		phone.add(
			"Rim" .. i,
			Vector3.new(0.1, 0.66, 0.66),
			CFrame.new(0, i * 0.7, 0.4) * FACING,
			{ Color = UIKit.colors.redDark, Shape = CYLINDER }
		)
	end
	local lift = BoardKit.spring(0, 120, 12)
	local tilt = BoardKit.spring(0, 110, 9)
	local coil: { BasePart } = {}
	for i = 1, 26 do
		coil[i] = part("Coil", 0.17, 0.17, 0.17, PHONE.X, PHONE.Y, 0, { Color = C.red, Shape = BALL })
	end

	-- State -----------------------------------------------------------------------------------
	local phase = "ring"
	local phaseTime = 0
	local index = 0
	local call: Logic.Call
	local clock = 0
	local held: KnobView? = nil
	local hovered: KnobView? = nil
	local selected = knobs[1]
	local lastAngle = 0
	local keyWay, keyTime, keyCode = 0, 0, Enum.KeyCode.A
	local wasFit = false
	local quality = 0
	local noiseKick = 0
	local lastTick = 0
	local jitterTime, textTime = 0, 0
	local shown = table.clone(own) -- the wave on the screen follows the knobs softly
	local toDo, finished = info.calls * info.voices, 0
	local overLock = false
	local dropping = false
	local ended = 0

	local function setPhase(name: string)
		phase, phaseTime = name, 0
		lab:SetAttribute("Phase", name)
	end
	local function spark(x: number, y: number, how: any)
		local at = BoardKit.toStage(ctx, board, Vector3.new(x, y, 0.5))
		UIKit.burst(ctx.stage, at.X, at.Y, how)
	end
	local function active(knob: KnobView): boolean
		return call ~= nil and table.find(call.knobs, knob.id) ~= nil
	end
	local function turn(knob: KnobView, by: number)
		if phase == "end" or not active(knob) then
			return
		end
		local before = own[knob.id]
		own[knob.id] = math.clamp(before + by, 0, 1)
		lab:SetAttribute("own_" .. knob.id, own[knob.id])
		if math.abs(own[knob.id] - lastTick) > 0.045 then
			lastTick = own[knob.id]
			Bus.fire("Sound", "step")
		end
	end
	local function write(force: boolean?)
		if not call then
			return
		end
		for v, voice in call.voices do
			local q = if phase == "ring" then 0 else Logic.quality(Logic.goal(voice, clock), own, call.knobs)
			if voice.done then
				q = 1
			elseif dropping or noiseKick > 0 then
				q = 0
			end
			if force or not voice.done then
				rows[v].Text = Logic.display(voice, q, noise)
			end
		end
	end
	local function nextCall()
		index += 1
		call = calls[index]
		noiseKick, wasFit = 0, false
		who.Text = call.who
		count.Text = string.format("LINE %d / %d", index, info.calls)
		lab:SetAttribute("Call", index)
		for v, voice in call.voices do
			theirs[v].high.goal = 1
			lab:SetAttribute("heard" .. v, 0)
			for knob, value in voice.goal do
				lab:SetAttribute(`goal{v}_{knob}`, value)
			end
		end
		for _, knob in knobs do
			knob.on = active(knob)
		end
		if not selected.on then
			selected = knobs[1]
		end
		setPhase("ring")
		lift.goal = 0
		Bus.fire("Sound", "phone")
		ctx.status(string.format(TEXT.ring, index))
		ctx.after(0.75, function()
			setPhase("tune")
			lift.goal = 1
			mine.high.goal = 1
			Bus.fire("Sound", "click")
			if ctx.exam then
				ctx.status(TEXT.exam)
			elseif info.voices == 2 then
				ctx.status(TEXT.two)
			elseif info.drift then
				ctx.status(TEXT.drift)
			else
				ctx.status(if index == 1 then TEXT.first else TEXT.both)
			end
		end)
	end

	local function finale()
		setPhase("end")
		held = nil
		ended = clock
		ctx.status(TEXT.done)
		lift.goal = 0
		Bus.fire("Sound", "plug")
		ctx.after(0.35, function()
			Bus.fire("Sound", "promotion")
			big.Text = TEXT.big
			who.Text, count.Text = TEXT.name, ""
			rows[1].Text = TEXT.quiet
			rows[1].TextColor3 = C.green
			if rows[2] then
				rows[2].Text = ""
			end
			for side = -1, 1, 2 do
				spark(side * 6.5, -2, {
					count = 24,
					speed = 640,
					life = 1.2,
					size = 11,
					up = true,
					gravity = 700,
					colors = { C.green, C.own, VOICES[1], VOICES[2] },
				})
			end
		end)
		ctx.after(1.1, function()
			Bus.fire("Sound", "cheer")
		end)
		ctx.after(2.5, ctx.finish)
	end
	local function voiceDone(v: number)
		finished += 1
		ctx.progress(finished / toDo)
		ctx.good(if rand() < 0.6 then pick(ctx, TEXT.good) else nil)
		theirs[v].high.goal = 0
		lab:SetAttribute("heard" .. v, 1)
		theirs[v].high.speed = 9
		wasFit = false
		write(true)
		spark(
			SCREEN.x,
			SCREEN.y,
			{ count = 16, speed = 420, life = 0.6, size = 8, colors = { C.green, VOICES[v], C.white } }
		)
		if not Logic.solved(call) then
			ctx.status(TEXT.second)
			return
		end
		lamps[index].Color = C.green
		setPhase("clear")
		mine.high.goal = 0.25
		-- time to read the line
		ctx.after(if index == info.calls then 1.3 else 1.55, if index == info.calls then finale else nextCall)
	end
	local function current(): (number, Logic.Voice?)
		if phase ~= "tune" then
			return 0, nil
		end
		for v, voice in call.voices do
			if voice.locked and not voice.done then
				return v, voice
			end
		end
		local v = Logic.nearest(call, own, clock)
		return v, call.voices[v]
	end
	local function lock()
		local _, voice = current()
		lockPress.value = 1
		if not voice or voice.locked then
			return
		end
		if Logic.lock(voice, Logic.fits(Logic.goal(voice, clock), own, call.knobs, gloves)) then
			Bus.fire("Sound", "plug")
			ctx.status(TEXT.locked)
			spark(
				lockX,
				KNOB_Y,
				{ count = 10, speed = 260, life = 0.45, size = 7, colors = { C.green, C.white } }
			)
		else
			noiseKick = 0.9
			lift.speed, tilt.speed = -9, 14
			flash.BackgroundTransparency = 0.45
			UIKit.tween(flash, 0.6, { BackgroundTransparency = 1 })
			ctx.mistake(pick(ctx, TEXT.hung))
		end
	end

	-- Input -----------------------------------------------------------------------------------
	local function knobAt(): KnobView?
		local at = board.hit(0.5)
		for _, knob in knobs do
			if (at - Vector2.new(knob.x, KNOB_Y)).Magnitude < 1.15 then
				return knob
			end
		end
		return nil
	end
	local function mouseAngle(knob: KnobView): (number, number)
		local at = board.hit(0.5) - Vector2.new(knob.x, KNOB_Y)
		return math.atan2(at.X, at.Y), at.Magnitude
	end
	local function onLock(): boolean
		local at = board.hit(0.4)
		return math.abs(at.X - lockX) < 1.05 and math.abs(at.Y - KNOB_Y - 0.14) < 0.72
	end
	ctx.connect(UserInputService.InputBegan :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 and not held then
			local knob = knobAt()
			if knob and active(knob) then
				held, selected = knob, knob
				lastAngle = mouseAngle(knob)
				knob.size.goal = 1.08
				Bus.fire("Sound", "click")
			elseif onLock() then
				lock()
			end
		end
	end)
	local function letGo()
		if held then
			held.size.goal = 1
			held = nil
		end
	end
	ctx.connect(UserInputService.InputEnded :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			letGo()
		end
	end)
	ctx.connect(UserInputService.WindowFocusReleased :: any, letGo)
	ctx.connect(UserInputService.InputChanged :: any, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			local knob = held or hovered or selected
			selected = knob
			turn(knob, math.clamp(input.Position.Z, -3, 3) * 0.02)
		end
	end)
	for i, code in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three } do
		ctx.key(code, function()
			if knobs[i] and active(knobs[i]) then
				selected = knobs[i]
				selected.size.value = 1.1
				Bus.fire("Sound", "click")
			end
		end)
	end
	for _, code in { Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.D, Enum.KeyCode.Right } do
		ctx.key(code, function()
			keyWay = if code == Enum.KeyCode.A or code == Enum.KeyCode.Left then -1 else 1
			keyTime, keyCode = 0, code
			turn(selected, keyWay * 0.008)
		end)
	end
	ctx.key(Enum.KeyCode.Space, lock)

	-- One frame -------------------------------------------------------------------------------
	local function hands(delta: number)
		hovered = if held then held else knobAt()
		if hovered and not active(hovered) then
			hovered = nil
		end
		local before = overLock
		overLock = not held and onLock()
		if overLock and not before then
			Bus.fire("Sound", "step")
		end
		local knob = held
		if knob then
			local angle, far = mouseAngle(knob)
			local by = (angle - lastAngle + math.pi) % (math.pi * 2) - math.pi
			lastAngle = angle
			if far > 0.2 then
				turn(knob, by / SWEEP)
			end
		end
		if keyWay ~= 0 then
			if UserInputService:IsKeyDown(keyCode) then
				keyTime += delta
				turn(selected, keyWay * delta * math.min(0.08 + keyTime * 0.35, 0.4))
			else
				keyWay = 0
			end
		end
	end
	local function listen(delta: number)
		local v, voice = current()
		lab:SetAttribute("Voice", v)
		dropping = voice ~= nil and not voice.locked and Logic.dropout(ctx.level, clock)
		local target = 0
		if phase == "clear" or phase == "end" then
			target = 1
		elseif voice then
			local goal = Logic.goal(voice, clock)
			for knob, value in goal do
				lab:SetAttribute(`goal{v}_{knob}`, value)
			end
			local fits = Logic.fits(goal, own, call.knobs, gloves)
			lab:SetAttribute("Fits", fits)
			target = if voice.locked or fits then 1 else Logic.quality(goal, own, call.knobs) * 0.86
			if noiseKick > 0 then
				target, fits = 0, false
			elseif dropping then
				target = 0.12
			end
			local hearing = fits and not dropping
			if hearing and not wasFit then
				Bus.fire("Sound", "beep")
				ctx.status(TEXT.listen)
				theirs[v].high.speed = 3
			elseif wasFit and not hearing and not voice.locked then
				ctx.status(if dropping then TEXT.drop else TEXT.lost)
			end
			wasFit = hearing
			if Logic.listen(voice, hearing, delta) then
				Bus.fire("Sound", "click")
				write(true)
			end
			if voice.done then
				voiceDone(v)
			end
		end
		quality += (target - quality) * math.min(delta * 9, 1)
	end
	local function show(delta: number)
		-- knobs
		for _, knob in knobs do
			BoardKit.step(knob.size, delta)
			local angle = (own[knob.id] - 0.5) * SWEEP
			if math.abs(angle - knob.angle) > 1e-4 or math.abs(knob.size.value - 1) > 1e-3 then
				knob.angle = angle
				knob.prop.pose(CFrame.new(knob.x, KNOB_Y, 0) * CFrame.Angles(0, 0, -angle), knob.size.value)
			end
			local hot = knob == held or knob == hovered
			knob.ring.Transparency = if not knob.on
				then 1
				elseif hot then 0
				elseif knob == selected then 0.45
				else 1
			knob.cap.Color = if knob.on then C.steel else C.faceDark
			if knob ~= held then
				knob.size.goal = if hot then 1.04 else 1
			end
		end
		-- waves
		jitterTime -= delta
		if jitterTime <= 0 then
			jitterTime = 0.045
			for _, wave in theirs do
				for i = 1, PIECES + 1 do
					wave.jitter[i] = noise() * 2 - 1
				end
			end
			local dirt = 1 - quality
			for i, dot in static do
				dot.BackgroundTransparency = if i / #static < dirt * 1.1 then 0.25 + noise() * 0.6 else 1
				dot.Position = UDim2.fromOffset(noise() * pixels.X, noise() * pixels.Y)
				dot.Size = UDim2.fromOffset(4 + noise() * 26 * dirt, 4)
			end
		end
		for knob, value in own do
			shown[knob] += (value - shown[knob]) * math.min(delta * 20, 1)
		end
		BoardKit.step(mine.high, delta)
		local v, voice = current()
		local wave = shown
		local color = C.own
		if voice and wasFit or voice and voice.locked then
			-- it snaps onto the other one
			wave = Logic.goal(voice :: Logic.Voice, clock)
			color = C.green
		end
		if phase == "end" then
			local t = math.clamp((clock - ended) / 0.8, 0, 1)
			wave = { pitch = 0.2 + 0.25 * t, strength = 0.5, echo = 0 }
			color = C.green
			mine.high.goal = 0.8
		elseif phase == "clear" then
			color = C.green
		end
		drawWave(mine, wave, clock, 0, 0.26, if color == C.green then 0.15 else 0.11, color)
		for i, other in theirs do
			BoardKit.step(other.high, delta)
			local its = call.voices[i]
			local fit = i == v and color == C.green
			local rough = if its.done then 0 elseif i == v then (1 - quality) ^ 1.3 * 0.42 else 0.36
			local high = other.high.value
			if (dropping or noiseKick > 0) and not its.done then
				other.high.value = 0.05
				rough = 0.75
			elseif phase == "ring" then
				rough = 0.5
			end
			drawWave(
				other,
				Logic.goal(its, clock),
				clock,
				rough * math.min(math.abs(other.high.value) * 8, 1),
				0.16,
				if fit then 0.2 else 0.1,
				if fit then VOICES[i]:Lerp(C.green, 0.5) else VOICES[i]
			)
			other.high.value = high
		end
		-- lamp, meter, light
		local lampColor = if quality > 0.93
			then C.green
			elseif quality > 0.5 then C.red:Lerp(C.amber, math.clamp((quality - 0.5) / 0.3, 0, 1))
			else C.red:Lerp(C.black, 0.25)
		dome.Color = lampColor
		domeLight.Color = lampColor
		domeLight.Brightness = 1 + quality * 1.6
		glow.Color = if quality > 0.93 then C.green else VOICES[math.max(v, 1)]
		needleAt.goal =
			math.clamp(quality + (if calm then 0 else (noise() - 0.5) * 0.14 * (1 - quality)), 0, 1.02)
		BoardKit.step(needleAt, delta)
		local a = math.rad(52 - needleAt.value * 104)
		needle.CFrame = board.at
			* CFrame.new(RIGHT, 0.42, 0.12)
			* CFrame.Angles(0, 0, a)
			* CFrame.new(0, 0.58, 0)
		for i, lamp in lamps do
			if phase == "end" then
				lamp.Color = if (clock * 6 - i) % #lamps < 1 then C.white else C.green
			elseif i == index and phase ~= "clear" then
				lamp.Color = if clock * 2.4 % 1 < 0.6 then C.amber else C.amber:Lerp(C.black, 0.6)
			end
		end
		-- lock button
		BoardKit.step(lockPress, delta)
		local ready = wasFit or quality > 0.95
		lockLight.Color = if ready then C.green else C.red
		lockButton.Color = if overLock then C.red:Lerp(C.white, 0.18) else C.red
		lockButton.CFrame = board.at
			* CFrame.new(lockX, KNOB_Y + 0.14, 0.16 - math.clamp(lockPress.value, -0.2, 1) * 0.26)
		-- telephone: rings, floats while somebody talks
		BoardKit.step(lift, delta)
		BoardKit.step(tilt, delta)
		tilt.goal = lift.goal * 0.2
		local shake = if phase == "ring" and not calm then math.sin(clock * 55) * 0.09 else 0
		local talk = if wasFit and not calm then math.sin(clock * 21) * 0.03 else 0
		local at = CFrame.new(PHONE + Vector3.new(0, lift.value * 0.1 + talk, 0.24 + lift.value * 0.7))
			* CFrame.Angles(0, 0, shake + tilt.value)
		phone.pose(at)
		local from = (at * CFrame.new(0, -1.05, 0.1)).Position
		local to = PHONE + Vector3.new(1.15, -0.75, 0)
		for i, bit in coil do
			local t = (i - 1) / (#coil - 1)
			local sag = math.sin(t * math.pi) * 0.22
			local p = from:Lerp(to, t) + Vector3.new(math.sin(i * 2.2) * 0.07, -sag, math.cos(i * 2.2) * 0.07)
			bit.CFrame = board.at * CFrame.new(p)
		end
	end
	local function tick(delta: number)
		clock += delta
		phaseTime += delta
		noiseKick = math.max(noiseKick - delta, 0)
		if phase ~= "end" and ctx.alive() then
			hands(delta)
		end
		listen(delta)
		textTime -= delta
		if textTime <= 0 and (phase == "ring" or phase == "tune") then
			textTime = 0.09
			write()
		end
		show(delta)
	end

	for knob, value in own do
		lab:SetAttribute("own_" .. knob, value)
	end
	ctx.progress(0)
	nextCall()
	ctx.every(tick)
	-- the green wave runs on behind the result card
	local rest = RunService.RenderStepped:Connect(function(delta: number)
		if not ctx.alive() and phase == "end" then
			tick(delta)
		end
	end)
	ctx.cleanup(function()
		rest:Disconnect()
	end)
end

return { play = play } :: TaskCtx.Task
