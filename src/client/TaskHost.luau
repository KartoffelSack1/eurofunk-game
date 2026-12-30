--!strict
--[[
Runs the department tasks and exams: briefing, 3-2-1, the frame around the game, result, exams.
Bus event OpenTask(id) opens one. The task modules in tasks/ only get a `Ctx` (TaskCtx.luau); everything that
touches the server, the camera, the controls or the busy state happens here, and `close` gives it all back.
The attribute Phase on the ScreenGui "Task" says what is shown (closed, briefing, part, countdown, playing,
saving, result); the robot in tests/sim reads it.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Departments = require(Shared:WaitForChild("Departments"))
local Projects = require(Shared:WaitForChild("Projects"))
local Economy = require(Shared:WaitForChild("Economy"))
local Game = require(Shared:WaitForChild("Game"))
local Snacks = require(Shared:WaitForChild("Snacks"))
local Types = require(Shared:WaitForChild("Types"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Cards = require(script.Parent:WaitForChild("TaskCards"))
local SnackArt = require(script.Parent:WaitForChild("SnackArt"))
local Store = require(script.Parent:WaitForChild("Store"))
local TaskCtx = require(script.Parent:WaitForChild("TaskCtx"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

type State = Types.State
type Effect = Types.Effect

local STRINGS = {
	leave = "Leave",
	level = "%s  ·  Level %d",
	part = "%s  ·  Exam, part %d of %d",
	partProject = "%s  ·  Project, part %d of %d",
	sureProject = "Press Q again to leave the project",
	paper = "A paper with your name on it",
	paperInfo = "And a new rank. The frame is included.",
	invoice = "One paid invoice",
	invoiceInfo = "The first time also counts for your next rank.",
	repeatInfo = "Again, because it was so nice. They pay every time.",
	ready = "Get ready ...",
	go = "Go!",
	again = "Once more!",
	saving = "Saving your result ...",
	caught = "Backup Line caught it",
	snackCaught = "Too much cheese: this mistake slides off",
	snack = "%s: %s",
	sure = "Press Q again to give up the exam",
	hiccup = "Small hiccup, that was not your fault. Please try again.",
	notReady = "This job is still being set up. Please come back later.",
	noAnswer = "The server does not answer. Please try again.",
	urgent = "Urgent today +%d%%",
	streak = "%d perfect in a row: +%d%%",
	combo = "combo",
	best = "New best",
	unlocked = "Level %d unlocked",
	failTitle = "Almost!",
	failHint = "Nobody saw anything. Take a breath and do it again.",
}
local REFUSALS: { [string]: string } = {
	Busy = "One job at a time. Finish the other one first.",
	Locked = "This department is not open for you yet.",
	Elsewhere = "This job is on another floor. Take the lift.",
	ClockIn = "First clock in at the time clock in the lobby.",
	MeetLead = "First say hello to the %s.",
	Stars = "The exam needs %d stars and every task played once. You have %d.",
	Level = "This level is still locked. Finish the one before it.",
}
local RESULTS = {
	{ title = "Done!", hint = "It works. Please do not look too closely." },
	{ title = "Well done!", hint = "Solid work. The team nods. That is a lot of praise here." },
	{ title = "Perfect!", hint = "Not one screw left over." },
}
local PROJECT_RESULTS = {
	{ title = "Delivered!", hint = "The customer says it works. Leave before somebody looks behind it." },
	{ title = "Well delivered!", hint = "The customer is happy and offers coffee. Not Spar." },
	{ title = "Perfect project!", hint = "The customer asks if you want to stay for ever." },
}
local FINAL_RESULT = { title = "Bestanden!", hint = "Three people nod at the same time. That never happens." }
local EXAM_RESULT = { title = "Still got it!", hint = "The exam is easier when nobody is nervous." }

local FOV = 50
local STAGE = Vector2.new(1240, 600)
local HEADER = 88 -- free height of the header, design pixels
local ANSWER_SECONDS = 4 -- before a result is sent again
local ANSWER_TRIES = 4
local EXAM_LEVEL = 2 -- unless the exam or project says something else

local colors = UIKit.colors
local CENTER = Enum.TextXAlignment.Center

type Header = {
	root: Frame,
	status: (text: string, color: Color3?) -> (),
	progress: (share: number) -> (),
	combo: (count: number) -> (),
	mistakes: (counted: number) -> (),
	caught: (bySnack: boolean) -> (),
}
type Round = {
	id: string,
	alive: boolean, -- the task may still act
	cuts: { () -> () }, -- at the end of the round
	cleanups: { () -> () }, -- when its picture goes away
	stage: Frame,
	world: Folder,
	mistakes: number,
}
type Session = {
	id: string,
	job: Departments.Task?,
	exam: Departments.Exam?,
	dept: Departments.Department,
	place: string,
	alive: boolean,
	run: number, -- every new phase gets a new number, so old timers know that they are late
	level: number,
	onServer: boolean, -- StartTask was sent and is not finished
	seed: number?,
	card: Cards.Card?,
	round: Round?,
	header: Header?,
	play: Frame,
	offs: { () -> () },
	home: { at: CFrame, fov: number }?,
	view: CFrame?,
	mistakes: number,
	shield: boolean, -- the Backup Line has not caught anything yet
	snack: number, -- mistakes that the snack still forgives, after the Backup Line
	caught: number, -- mistakes that do not count
	parts: { { name: string, mistakes: number } },
	outcome: { Effect },
	sureUntil: number,
}

local TaskHost = {}

local started = false
local gui: ScreenGui
local backdrop: TextButton
local session: Session? = nil
local cameraRun = 0

local function phase(name: string)
	gui:SetAttribute("Phase", name)
end

-- Camera -------------------------------------------------------------------------------------

local function freeCamera(fov: number)
	cameraRun += 1
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
	camera.FieldOfView = fov
	camera.CameraType = Enum.CameraType.Custom
end

local function returnCamera(home: { at: CFrame, fov: number }, instant: boolean)
	local camera = workspace.CurrentCamera
	if instant or not camera or UIKit.reducedMotion() then
		freeCamera(home.fov)
		return
	end
	cameraRun += 1
	local run = cameraRun
	UIKit.tween(camera, 0.45, { CFrame = home.at, FieldOfView = home.fov })
	task.delay(0.46, function()
		if cameraRun == run then
			freeCamera(home.fov)
		end
	end)
end

local function moveCamera(s: Session, to: CFrame, seconds: number)
	local camera = workspace.CurrentCamera
	if not camera or not s.alive then
		return
	end
	if not s.home then
		-- a glide back that is still running must not become the new home
		local fov = if camera.CameraType == Enum.CameraType.Scriptable then 70 else camera.FieldOfView
		s.home = { at = camera.CFrame, fov = fov }
	end
	cameraRun += 1
	camera.CameraType = Enum.CameraType.Scriptable
	local info = { CFrame = to, FieldOfView = FOV }
	if seconds <= 0 then
		camera.CFrame, camera.FieldOfView = to, FOV
	else
		UIKit.tween(camera, seconds, info, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end
end

local function findStation(id: string): Model?
	for _, station in CollectionService:GetTagged("Station") do
		if station:IsA("Model") and station:GetAttribute("Id") == id then
			return station
		end
	end
	return nil
end

-- Glides to the station of a task. Without one the dark backdrop closes instead.
local function goToStation(s: Session, id: string)
	local station = findStation(id)
	local view = station and station:FindFirstChild("View", true)
	if view and view:IsA("BasePart") then
		s.view = view.CFrame
		moveCamera(s, view.CFrame, 0.8)
		backdrop.Active = false
		UIKit.tween(backdrop, 0.3, { BackgroundTransparency = 1 })
	else
		s.view = nil
		backdrop.Active = true
		UIKit.tween(backdrop, 0.2, { BackgroundTransparency = 0 })
	end
	for _, bit in backdrop:GetChildren() do
		if bit:IsA("Frame") then
			bit.Visible = s.view == nil
		end
	end
end

-- The player stands between the camera and the station, so he is invisible meanwhile.
local function hideCharacter(s: Session)
	local character = Players.LocalPlayer.Character
	if not character then
		return
	end
	local function set(value: number)
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") or part:IsA("Decal") then
				(part :: any).LocalTransparencyModifier = value
			end
		end
	end
	local connection = RunService.RenderStepped:Connect(function()
		if s.view then
			set(1)
		end
	end)
	table.insert(s.offs, function()
		connection:Disconnect()
		set(0)
	end)
end

-- Rounds -------------------------------------------------------------------------------------

local function safely(list: { () -> () })
	for i = #list, 1, -1 do
		local fn = list[i]
		list[i] = nil
		local ok, problem = pcall(fn)
		if not ok then
			warn("[eurofunk] task cleanup:", problem)
		end
	end
end
-- The game stops, its picture stays for the moment.
local function stopRound(s: Session)
	local round = s.round
	if round and round.alive then
		round.alive = false
		safely(round.cuts)
	end
end
local function removeRound(s: Session)
	stopRound(s)
	local round = s.round
	s.round = nil
	if round then
		safely(round.cleanups)
		round.stage:Destroy()
		round.world:Destroy()
	end
	for _, bit in s.play:GetChildren() do
		bit:Destroy()
	end
	s.header = nil
end

local function closeCard(s: Session)
	if s.card then
		s.card.close()
		s.card = nil
	end
end

local function close(instant: boolean)
	local s = session
	if not s then
		return
	end
	session = nil
	s.alive = false
	s.run += 1
	if s.onServer then
		s.onServer = false
		Store.send({ type = "CancelTask" })
	end
	if s.home then
		returnCamera(s.home, instant)
	end
	closeCard(s)
	removeRound(s)
	safely(s.offs)
	s.play:Destroy()
	gui.Enabled = false
	phase("closed")
	UIKit.holdStill("Task", false)
	UIKit.setBusy("Task", false)
end

-- Header -------------------------------------------------------------------------------------

local function limits(s: Session): (number, number, number?)
	local exam, job = s.exam, s.job
	if exam then
		return exam.fail // 3, exam.fail * 2 // 3, exam.fail
	elseif job then
		return job.three, job.two, nil
	end
	return 0, 0, nil
end
-- A job for a customer, not the final exam.
local function isProject(id: string): boolean
	return Projects.get(id) ~= nil and id ~= Projects.FINAL
end
-- The level of all parts of an exam or project.
local function examLevel(s: Session): number
	return s.exam and s.exam.level or EXAM_LEVEL
end

local function counted(s: Session): number
	return s.mistakes - s.caught
end

local function newHeader(s: Session, name: string): Header
	local top = UIKit.topBar(s.play, {
		title = name,
		hint = STRINGS.ready,
		leave = STRINGS.leave,
		name = "Leave",
		onLeave = function()
			TaskHost.back()
		end,
	})
	local bar = top.bar
	top.title.Size = UDim2.new(1, -520, 0, 32)
	top.hint.Size = UDim2.new(1, -520, 0, 24)

	-- progress: a thin line inside the lower edge
	local _, fill = UIKit.bar({
		Position = UDim2.new(0, 24, 1, -5),
		Size = UDim2.new(1, -48, 0, 4),
		BackgroundColor3 = colors.raised,
		radius = 2,
		Parent = bar,
	}, 0)

	-- three stars; the small lights under them are the mistakes that the brightest star still forgives
	local area = UIKit.box(bar, 0, 0, 132, 72, colors.white, { t = 1, name = "Stars" })
	area.Position = UDim2.new(1, -300, 0, 0)
	local lit: { Frame } = {}
	for i = 1, 3 do
		Cards.star(area, 22 + (i - 1) * 44, 29, 40, false)
		lit[i] = Cards.star(area, 22 + (i - 1) * 44, 29, 40, true)
		lit[i].ZIndex = 2
	end
	local pips = UIKit.box(area, 0, 54, 132, 10, colors.white, { t = 1 })
	local three, two, fail = limits(s)
	local shownStars = 3
	local function showMistakes(n: number)
		local stars = Economy.taskStars(n, three, two)
		if fail and n > fail then
			stars = 0
		end
		for i = 1, 3 do
			if i > stars and i <= shownStars then
				local star = lit[i]
				local x, y = 22 + (i - 1) * 44, 29
				UIKit.burst(area, x, y, { count = 10, colors = { Cards.GOLD, colors.grey }, speed = 200 })
				UIKit.tween(star, 0.35, { Position = UDim2.fromOffset(x, y + 34), Rotation = 50 })
				for _, glyph in star:GetChildren() do
					if glyph:IsA("TextLabel") then
						UIKit.tween(glyph, 0.35, { TextTransparency = 1 })
					end
				end
			end
		end
		shownStars = math.min(shownStars, stars)
		for _, old in pips:GetChildren() do
			old:Destroy()
		end
		local from = if stars == 3 then 0 elseif stars == 2 then three + 1 else two + 1
		local limit = if stars == 3 then three elseif stars == 2 then two else fail or 0
		if stars == 0 or limit <= 0 then
			return
		end
		local total, left = limit - from, limit - n
		local x = 22 + (stars - 1) * 44 - (total - 1) * 6
		for i = 1, total do
			UIKit.box(pips, x + (i - 1) * 12, 5, 7, 7, if i <= left then Cards.GOLD else colors.raised, {
				c = true,
				rr = 0.5,
			})
		end
	end
	showMistakes(math.max(counted(s), 0))

	-- the Backup Line: a small shield that breaks with the first mistake
	local shield: Frame? = nil
	if s.shield then
		local at = UIKit.box(bar, 0, 0, 34, 40, colors.white, { t = 1, name = "BackupLine" })
		at.Position = UDim2.new(1, -350, 0, 14)
		UIKit.box(at, 17, 26, 21, 21, Color3.fromHex("#2A7BD6"), { c = true, r = 5, rot = 45 })
		UIKit.box(at, 2, 2, 30, 24, Color3.fromHex("#4AA8FF"), { r = 6, to = Color3.fromHex("#2A7BD6") })
		UIKit.icon("check", {
			Position = UDim2.fromOffset(8, 7),
			Size = UDim2.fromOffset(18, 18),
			ZIndex = 2,
			Parent = at,
		})
		shield = at
	end

	local combo = UIKit.box(bar, 0, 0, 120, 72, colors.white, { t = 1, name = "Combo" })
	combo.Position = UDim2.new(1, -484, 0, 0)
	combo.Visible = false
	local pulse = Instance.new("UIScale")
	pulse.Parent = combo
	local count = UIKit.label({
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.fromOffset(120, 38),
		TextColor3 = Cards.GOLD,
		TextSize = 38,
		TextWrapped = false,
		TextXAlignment = CENTER,
		heavy = true,
		Parent = combo,
	})
	UIKit.label({
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.fromOffset(120, 18),
		Text = STRINGS.combo,
		TextColor3 = colors.muted,
		TextSize = 16,
		TextXAlignment = CENTER,
		Parent = combo,
	})
	-- the Knödel waits behind the Backup Line
	local plate: Frame? = nil
	local eaten = Store.get()
	if s.snack > 0 and eaten and eaten.snack then
		local at = UIKit.box(bar, 0, 0, 40, 40, colors.white, { t = 1, name = "SnackShield" })
		at.Position = UDim2.new(1, if s.shield then -396 else -354, 0, 16)
		SnackArt.draw(at, eaten.snack.id, 20, 20, 40)
		plate = at
	end
	return {
		root = bar,
		status = top.say,
		progress = fill,
		mistakes = showMistakes,
		combo = function(n)
			combo.Visible = n >= 2
			count.Text = "×" .. n
			pulse.Scale = if UIKit.reducedMotion() then 1 else 1.35
			UIKit.tween(pulse, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end,
		caught = function(bySnack)
			local at = if bySnack then plate else shield
			if bySnack then
				plate = nil
			else
				shield = nil
			end
			if at then
				UIKit.burst(at, 17, 20, {
					count = 20,
					colors = { Color3.fromHex("#4AA8FF"), colors.white },
					speed = 280,
				})
				UIKit.tween(at, 0.5, { Position = at.Position + UDim2.fromOffset(0, 56), Rotation = -30 })
				task.delay(0.5, at.Destroy, at)
			end
		end,
	}
end

-- A short word under the header. One at a time.
local function flash(s: Session, text: string, color: Color3)
	local old = s.play:FindFirstChild("Flash")
	if old then
		old:Destroy()
	end
	local width = #text * 11 + 48
	local pill = UIKit.panel({
		Name = "Flash",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = colors.ink,
		Position = UDim2.new(0.5, 0, 0, 72),
		Size = UDim2.fromOffset(width, 40),
		ZIndex = 62,
		radius = 20,
		stroke = color,
		strokeAlpha = 0.3,
		Parent = s.play,
	})
	UIKit.label({
		Size = UDim2.fromScale(1, 1),
		Text = text,
		TextColor3 = color,
		TextSize = 22,
		TextWrapped = false,
		TextXAlignment = CENTER,
		bold = true,
		Parent = pill,
	})
	UIKit.tween(pill, 0.2, { Position = UDim2.new(0.5, 0, 0, 84) }, Enum.EasingStyle.Back)
	task.delay(1.1, function()
		pill:Destroy()
	end)
end

local function redEdge(s: Session)
	local edge = UIKit.box(s.play, 0, 0, 0, 0, colors.red, { t = 1, z = 55, name = "RedEdge" })
	edge.Position, edge.Size = UDim2.fromOffset(-20, -80), UDim2.new(1, 40, 1, 100)
	local sides = {
		{ UDim2.fromScale(0, 0), UDim2.new(1, 0, 0, 120), 90, 0.35, 1 },
		{ UDim2.new(0, 0, 1, -90), UDim2.new(1, 0, 0, 90), 90, 1, 0.35 },
		{ UDim2.fromScale(0, 0), UDim2.new(0, 90, 1, 0), 0, 0.35, 1 },
		{ UDim2.new(1, -90, 0, 0), UDim2.new(0, 90, 1, 0), 0, 1, 0.35 },
	} :: { { any } }
	for _, side in sides do
		local strip = UIKit.box(edge, 0, 0, 0, 0, colors.red, { dir = side[3], fade = { side[4], side[5] } })
		strip.Position, strip.Size = side[1], side[2]
		UIKit.tween(strip, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	end
	task.delay(0.5, edge.Destroy, edge)
end

-- 3-2-1 --------------------------------------------------------------------------------------

local function countdown(s: Session, words: { string }, each: number, done: () -> ())
	s.run += 1
	local run = s.run
	phase("countdown")
	local holder =
		UIKit.box(s.play, 0, 0, 0, 0, colors.white, { c = true, t = 1, z = 58, name = "Countdown" })
	holder.Position = UDim2.new(0.5, 0, 0.5, 30)
	for i, word in words do
		task.delay((i - 1) * each, function()
			if s.run ~= run or not s.alive then
				return
			end
			holder:ClearAllChildren()
			local last = i == #words
			local wide = if #word > 3 then 420 else 240
			UIKit.box(holder, 0, 0, wide, 240, colors.ink, {
				c = true,
				rr = 0.5,
				t = 0.1,
				stroke = colors.red,
				sw = 6,
			})
			local text = UIKit.label({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(600, 200),
				Text = word,
				TextSize = if #word > 3 then 84 elseif #word > 1 then 120 else 180,
				TextWrapped = false,
				TextXAlignment = CENTER,
				ZIndex = 3,
				heavy = true,
				Parent = holder,
			})
			local grow = Instance.new("UIScale")
			grow.Scale = if UIKit.reducedMotion() then 1 else 1.7
			grow.Parent = text
			UIKit.tween(grow, each * 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
			Bus.fire("Sound", if last then "done" else "click")
		end)
	end
	task.delay(#words * each, function()
		if s.run == run and s.alive then
			holder:Destroy()
			done()
		end
	end)
end
local function firstCount(): { string }
	return { "3", "2", "1" }
end

-- The game itself ----------------------------------------------------------------------------

local function backToBriefing(s: Session, line: string?)
	TaskHost.brief(s, line)
end

local function taskModule(id: string): TaskCtx.Task?
	local folder = script.Parent:FindFirstChild("tasks")
	local module = folder and folder:FindFirstChild(id)
	if not module then
		return nil
	end
	local ok, result = pcall(function()
		return (require :: any)(module)
	end)
	if not ok then
		warn(string.format("[eurofunk] task %s does not load: %s", id, tostring(result)))
		return nil
	end
	return result
end

local function hiccup(s: Session, problem: string)
	warn("[eurofunk] task:", problem)
	stopRound(s)
	if s.alive then
		backToBriefing(s, STRINGS.hiccup)
	end
end

local function newRound(s: Session, id: string): Round
	local place = UIKit.box(s.play, 0, HEADER, 0, 0, colors.white, { t = 1, z = 5, name = "Place" })
	place.Size = UDim2.new(1, 0, 1, -HEADER)
	local stage = UIKit.box(place, 0, 0, STAGE.X, STAGE.Y, colors.white, { t = 1, name = "Stage" })
	stage.AnchorPoint = Vector2.new(0.5, 0)
	stage.Position = UDim2.fromScale(0.5, 0)
	local scale = Instance.new("UIScale")
	scale.Parent = stage
	local function fit()
		local free = place.AbsoluteSize / UIKit.scaleOf(gui)
		if free.X > 1 and free.Y > 1 then
			scale.Scale = math.min((free.X - 16) / STAGE.X, (free.Y - 8) / STAGE.Y, 1.25)
		end
	end
	fit()
	local resized = place:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local world = Instance.new("Folder")
	world.Name = "TaskWorld"
	world.Parent = workspace
	return {
		id = id,
		alive = true,
		cuts = {},
		cleanups = {
			function()
				resized:Disconnect()
			end,
		},
		stage = stage,
		world = world,
		mistakes = 0,
	}
end

-- Plays one task until it says finish().
local function play(s: Session, id: string, level: number, seed: number, done: () -> ())
	s.run += 1
	phase("playing")
	local module = taskModule(id)
	if not module then
		backToBriefing(s, STRINGS.notReady)
		return
	end
	local header = (s.header :: any) :: Header
	local round = newRound(s, id)
	s.round = round
	header.status("")

	local function guard(fn: (...any) -> ()): (...any) -> ()
		return function(...)
			if not round.alive then
				return
			end
			local ok, problem = xpcall(function(...: any): any
				fn(...)
				return nil
			end, function(message)
				return tostring(message) .. "\n" .. debug.traceback()
			end, ...)
			if not ok and round.alive then
				hiccup(s, problem :: any)
			end
		end
	end
	local function connect(signal: RBXScriptSignal, fn: (...any) -> ())
		if round.alive then
			local connection = signal:Connect(guard(fn))
			table.insert(round.cuts, function()
				connection:Disconnect()
			end)
		end
	end

	local combo = 0
	local station = findStation(id)
	local board = station and station:FindFirstChild("Board", true)
	local state = Store.get()
	local ctx: TaskCtx.Ctx = {
		id = id,
		level = level,
		random = Random.new(seed),
		exam = s.exam ~= nil,
		tools = if state then Departments.tools(state) else {},
		reducedMotion = UIKit.reducedMotion(),
		stage = round.stage,
		station = station,
		board = if board and board:IsA("BasePart") then board else nil,
		world = round.world,
		camera = function(at, seconds)
			local to = at or s.view
			if round.alive and to then
				moveCamera(s, to, seconds or 0.7)
			end
		end,
		status = function(text)
			if round.alive then
				header.status(text)
			end
		end,
		progress = function(share)
			if round.alive then
				header.progress(share)
			end
		end,
		good = function(text)
			if not round.alive then
				return
			end
			combo += 1
			header.combo(combo)
			Bus.fire("Sound", "correct")
			if text then
				flash(s, text, colors.green)
			end
		end,
		mistake = function(text)
			if not round.alive then
				return
			end
			combo = 0
			header.combo(0)
			round.mistakes += 1
			s.mistakes += 1
			Bus.fire("Sound", "wrong")
			if s.shield then
				s.shield = false
				s.caught += 1
				header.caught(false)
				flash(s, STRINGS.caught, Color3.fromHex("#7CC4FF"))
				return
			elseif s.snack > 0 then
				s.snack -= 1
				s.caught += 1
				header.caught(true)
				flash(s, STRINGS.snackCaught, Color3.fromHex("#FFD27A"))
				return
			end
			header.mistakes(counted(s))
			redEdge(s)
			UIKit.shake(round.stage)
			if text then
				flash(s, text, Color3.fromHex("#FF7A98"))
			end
		end,
		finish = function()
			if round.alive then
				header.progress(1)
				stopRound(s)
				done()
			end
		end,
		alive = function()
			return round.alive
		end,
		every = function(fn)
			connect(RunService.RenderStepped :: any, fn :: any)
		end,
		after = function(seconds, fn)
			task.delay(seconds, guard(fn))
		end,
		connect = connect,
		key = function(code, fn)
			connect(UserInputService.InputBegan :: any, function(input: InputObject, typed: boolean)
				if input.KeyCode == code and not typed then
					fn()
				end
			end)
		end,
		cleanup = function(fn)
			if s.round == round then
				table.insert(round.cleanups, fn)
			else
				fn()
			end
		end,
	}
	guard(module.play :: any)(ctx)
end

-- From the first click to the last result ----------------------------------------------------

-- Runs fn as soon as the server has accepted the start.
local function whenStarted(s: Session, fn: (seed: number) -> ())
	local run = s.run
	task.spawn(function()
		local limit = os.clock() + 6
		while s.alive and s.run == run and s.seed == nil and os.clock() < limit do
			task.wait()
		end
		if not s.alive or s.run ~= run then
			return
		end
		local seed = s.seed
		if seed then
			fn(seed)
		else
			backToBriefing(s, STRINGS.noAnswer)
		end
	end)
end

local function sendStart(s: Session, level: number)
	s.level = level
	s.seed = nil
	s.mistakes = 0
	s.parts = {}
	s.outcome = {}
	local state = Store.get()
	s.shield = state ~= nil and Departments.tools(state).ComSol == true
	s.snack = if state then Snacks.forgives(state) else 0
	s.caught = 0
	s.onServer = true
	Store.send({ type = "StartTask", task = s.id, level = level })
end

local function saveResult(s: Session)
	s.run += 1
	local run = s.run
	phase("saving")
	local mistakes = math.min(s.mistakes, Economy.MAX_TASK_MISTAKES)
	task.spawn(function()
		for try = 1, ANSWER_TRIES do
			Store.send({ type = "FinishTask", task = s.id, mistakes = mistakes })
			local limit = os.clock() + ANSWER_SECONDS
			while s.alive and s.run == run and os.clock() < limit do
				task.wait()
			end
			if not s.alive or s.run ~= run then
				return
			end
			local header = s.header
			if try == 1 and header then
				header.status(STRINGS.saving)
			end
		end
		backToBriefing(s, STRINGS.noAnswer)
	end)
end

local function startJob(s: Session, level: number, quick: boolean)
	local job = s.job :: Departments.Task
	closeCard(s)
	removeRound(s)
	sendStart(s, level)
	s.header = newHeader(s, string.format(STRINGS.level, job.name, level))
	goToStation(s, s.id)
	countdown(s, if quick then { STRINGS.go } else firstCount(), if quick then 0.55 else 0.6, function()
		whenStarted(s, function(seed)
			play(s, s.id, level, seed, function()
				saveResult(s)
			end)
		end)
	end)
end

local function startExam(s: Session)
	local exam = s.exam :: Departments.Exam
	closeCard(s)
	removeRound(s)
	sendStart(s, examLevel(s))
	local function part(index: number)
		local id = exam.parts[index]
		local job = Departments.task(id)
		if not job then
			saveResult(s)
			return
		end
		s.run += 1
		phase("part")
		removeRound(s)
		goToStation(s, id)
		s.card = Cards.part(
			gui,
			{ index = index, count = #exam.parts, name = job.name, how = job.how, keys = job.keys or {} },
			6,
			function()
				closeCard(s)
				s.header = newHeader(
					s,
					string.format(
						if isProject(s.id) then STRINGS.partProject else STRINGS.part,
						job.name,
						index,
						#exam.parts
					)
				)
				countdown(s, firstCount(), 0.5, function()
					whenStarted(s, function(seed)
						local before = s.mistakes
						play(s, id, examLevel(s), seed + index * 7919, function()
							table.insert(s.parts, { name = job.name, mistakes = s.mistakes - before })
							if index == #exam.parts then
								saveResult(s)
							else
								Bus.fire("Sound", "done")
								local run = s.run
								task.delay(0.7, function()
									if s.alive and s.run == run then
										part(index + 1)
									end
								end)
							end
						end)
					end)
				end)
			end
		)
	end
	part(1)
end

local function percent(factor: number): number
	return math.floor((factor - 1) * 100 + 0.5)
end
local function snackText(state: Types.State): string?
	local snack = Snacks.current(state)
	return if snack and snack.pay then string.format(STRINGS.snack, snack.short, snack.tag) else nil
end
local function streakText(streak: number): string?
	if streak <= 0 then
		return nil
	end
	return string.format(
		STRINGS.streak,
		streak,
		math.floor(Economy.STREAK_STEP * math.min(streak, Economy.STREAK_MAX) * 100 + 0.5)
	)
end

local function refusalLine(s: Session, state: State, why: string?): string?
	if not why then
		return nil
	end
	local text = REFUSALS[why] or REFUSALS.Locked
	if why == "MeetLead" then
		return string.format(text, s.dept.leadName)
	elseif why == "Stars" then
		return string.format(text, Departments.EXAM_STARS, (Departments.stars(state, s.dept.id)))
	end
	return text
end

function TaskHost.brief(s: Session, line: string?)
	local state = Store.get()
	if not s.alive or not state then
		return
	end
	s.run += 1
	closeCard(s)
	removeRound(s)
	if s.onServer then
		s.onServer = false
		Store.send({ type = "CancelTask" })
	end
	-- a round that got lost on the way must not block the next one
	local fresh = table.clone(state)
	fresh.task = nil
	local exam, job = s.exam, s.job
	local level = if job then Departments.level(state, s.id) else examLevel(s)
	local refusal = refusalLine(s, state, Game.taskRefusal(fresh, s.id, level))
	goToStation(s, if exam and not findStation(s.id) then exam.parts[1] else s.id)
	local on = {
		back = function()
			close(false)
		end,
	}
	if exam then
		local parts = {}
		for _, id in exam.parts do
			local each = Departments.task(id) :: Departments.Task
			table.insert(parts, { name = each.name, level = each.levels[examLevel(s)] })
		end
		local project = Projects.get(s.id)
		local final = project ~= nil and project.id == Projects.FINAL
		local again = project ~= nil and state.projects[project.id] ~= nil
		s.card = Cards.exam(gui, {
			level = examLevel(s),
			project = if project then { icon = project.icon, final = final } else nil,
			department = if project then project.customer else s.dept.name,
			dept = s.dept.id,
			name = exam.name,
			story = exam.story,
			parts = parts,
			fail = exam.fail,
			pay = Game.pays(state, exam.pay, 1, 3, nil),
			tool = if not project then s.dept.tool.name elseif final then STRINGS.paper else STRINGS.invoice,
			info = if not project
				then s.dept.tool.info
				elseif again then STRINGS.repeatInfo
				elseif final then STRINGS.paperInfo
				else STRINGS.invoiceInfo,
			passed = Departments.isPassed(state, s.dept.id),
			refusal = refusal,
		}, {
			back = on.back,
			start = function()
				startExam(s)
			end,
		})
	elseif job then
		local record = state.tasks[s.id]
		local levels = {}
		for i, name in job.levels do
			levels[i] = {
				name = name,
				open = i <= level,
				done = record ~= nil and i < record.level,
				pay = Game.pays(state, job.pay, i, 3, s.id),
			}
		end
		s.card = Cards.briefing(gui, {
			department = s.dept.name,
			name = job.name,
			short = job.short,
			how = job.how,
			keys = job.keys or {},
			levels = levels,
			picked = level,
			stars = if record then record.stars else 0,
			urgent = if Departments.rush(state) == s.id
				then string.format(STRINGS.urgent, percent(Economy.RUSH))
				else nil,
			streak = streakText(state.streak),
			snack = snackText(state),
			refusal = refusal,
		}, {
			back = on.back,
			start = function(picked)
				startJob(s, picked, false)
			end,
		})
	end
	local card = s.card
	if line and card then
		card.line(line, true)
	end
	phase("briefing")
end

local function showResult(s: Session)
	local state = Store.get()
	if not state then
		return
	end
	s.run += 1
	s.onServer = false
	stopRound(s)
	closeCard(s)
	local done: Effect? = nil
	local failed: Effect? = nil
	local passed: Effect? = nil
	for _, effect in s.outcome do
		if effect.type == "TaskDone" then
			done = effect
		elseif effect.type == "TaskFailed" then
			failed = effect
		elseif effect.type == "DepartmentPassed" then
			passed = effect
		end
	end
	local again = function()
		if s.exam then
			startExam(s)
		else
			startJob(s, s.level, true)
		end
	end
	local back = function()
		close(false)
	end
	if failed then
		s.card = Cards.failed(gui, {
			title = STRINGS.failTitle,
			hint = STRINGS.failHint,
			mistakes = failed.mistakes,
			allowed = failed.allowed,
			parts = s.parts,
		}, { again = again, back = back })
	elseif done and passed then
		local next_ = Departments.get(passed.next)
		s.card = Cards.reward(gui, {
			department = s.dept.name,
			dept = s.dept.id,
			stars = done.stars,
			money = done.money,
			xp = done.xp,
			tool = s.dept.tool.name,
			info = s.dept.tool.info,
			next = if next_ then next_.name else nil,
			nextGoal = if next_ then next_.goal else nil,
		}, back)
	elseif done then
		local job = s.job
		local news: { Cards.News } = {}
		if done.opened then
			table.insert(news, {
				text = string.format(STRINGS.unlocked, done.opened),
				icon = "arrow",
				tone = "good",
			})
		end
		if done.best and job then
			table.insert(news, { text = STRINGS.best, icon = "check", tone = "good" })
		end
		if done.rush then
			table.insert(news, {
				text = string.format(STRINGS.urgent, percent(Economy.RUSH)),
				icon = "clock",
				tone = "gold",
			})
		end
		local streak = streakText(done.streak)
		if streak and done.streak >= 2 and #news < 3 then
			table.insert(news, { text = streak, icon = "career", tone = "plain" })
		end
		local have, all = Departments.stars(state, s.dept.id)
		local words = if isProject(s.id)
			then PROJECT_RESULTS[done.stars] or PROJECT_RESULTS[1]
			elseif s.id == Projects.FINAL then FINAL_RESULT
			elseif s.exam then EXAM_RESULT
			else RESULTS[done.stars] or RESULTS[1]
		local up = job and s.level < Departments.level(state, s.id)
		s.card = Cards.result(gui, {
			title = words.title,
			hint = words.hint,
			stars = done.stars,
			money = done.money,
			xp = done.xp,
			news = news,
			department = if job and s.dept.exam
				then {
					have = have,
					need = Departments.EXAM_STARS,
					all = all,
					passed = Departments.isPassed(state, s.dept.id),
				}
				else nil,
			next = if job and up then job.levels[s.level + 1] else nil,
			nextFirst = up == true and (done.stars >= 2 or done.opened ~= nil),
		}, {
			again = again,
			next = function()
				startJob(s, s.level + 1, true)
			end,
			back = back,
		})
	end
	phase("result")
end

-- Q, Esc and the leave button.
function TaskHost.back()
	local s = session
	if not s then
		return
	end
	local now = gui:GetAttribute("Phase")
	if s.exam and s.onServer and (now == "playing" or now == "countdown" or now == "part") then
		if os.clock() > s.sureUntil then
			s.sureUntil = os.clock() + 3
			local sure = if isProject(s.id) then STRINGS.sureProject else STRINGS.sure
			flash(s, sure, Cards.GOLD)
			if now == "part" and s.card then
				s.card.line(sure, true)
			end
			return
		end
	end
	close(false)
end

local function open(id: any)
	if session or UIKit.isBusy() then
		return
	end
	local state = Store.get()
	local job, exam, dept = Departments.task(id), Departments.exam(id), Departments.of(id)
	if not state or not dept or not (job or exam) or state.trip then
		return
	end
	local s: Session = {
		id = id,
		job = job,
		exam = exam,
		dept = dept,
		place = state.place,
		alive = true,
		run = 0,
		level = 0,
		onServer = state.task ~= nil,
		play = UIKit.box(gui, 0, 0, 0, 0, colors.white, { t = 1, z = 5, name = "Play" }),
		offs = {},
		mistakes = 0,
		shield = false,
		snack = 0,
		caught = 0,
		parts = {},
		outcome = {},
		sureUntil = 0,
	}
	s.play.Size = UDim2.fromScale(1, 1)
	session = s
	gui.Enabled = true
	UIKit.setBusy("Task", true)
	UIKit.holdStill("Task", true)
	table.insert(s.offs, UIKit.onEscape(TaskHost.back))
	hideCharacter(s)

	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local ends = { Players.LocalPlayer.CharacterRemoving :: any }
	if humanoid then
		table.insert(ends, humanoid.Died :: any)
	end
	for _, signal in ends do
		local connection = signal:Connect(function()
			close(true)
		end)
		table.insert(s.offs, function()
			connection:Disconnect()
		end)
	end
	local ok, problem = pcall(TaskHost.brief, s, nil)
	if not ok then
		warn("[eurofunk] TaskHost:", problem)
		close(true)
	end
end

local function onState(state: State, effects: { Effect })
	local s = session
	if not s then
		return
	end
	if state.place ~= s.place or state.trip then
		close(true)
		return
	end
	local finished = false
	for _, effect in effects do
		if effect.type == "TaskStarted" and effect.task == s.id and s.onServer then
			s.seed = effect.seed
		elseif effect.type == "TaskRefused" and effect.task == s.id then
			s.onServer = false
			if effect.why == "Busy" then
				Store.send({ type = "CancelTask" }) -- an old round that nobody is playing any more
			end
			backToBriefing(s, refusalLine(s, state, effect.why))
			return
		elseif (effect.type == "TaskDone" or effect.type == "TaskFailed") and effect.task == s.id then
			finished = true
			table.insert(s.outcome, effect)
		elseif effect.type == "DepartmentPassed" then
			table.insert(s.outcome, effect)
		end
	end
	if finished and gui:GetAttribute("Phase") == "saving" then
		local ok, problem = pcall(showResult, s)
		if not ok then
			warn("[eurofunk] TaskHost:", problem)
			close(true)
		end
	end
end

function TaskHost.start()
	if started then
		return
	end
	started = true
	gui = UIKit.screen("Task", 42)
	gui.Enabled = false
	phase("closed")

	-- behind games without a station: a quiet dark room with a faint grid
	backdrop = UIKit.dim(gui)
	backdrop.Name = "Backdrop"
	backdrop.BackgroundColor3 = colors.white -- the gradient below gives the colour
	backdrop.BackgroundTransparency = 0
	for i = 0, 12 do
		local line = UIKit.box(backdrop, 0, 0, 0, 0, colors.white, { t = 0.965 })
		line.Position, line.Size = UDim2.fromScale(i / 12, 0), UDim2.new(0, 1, 1, 0)
		local across = UIKit.box(backdrop, 0, 0, 0, 0, colors.white, { t = 0.965 })
		across.Position, across.Size = UDim2.fromScale(0, i / 12), UDim2.new(1, 0, 0, 1)
	end
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#131A22")),
		ColorSequenceKeypoint.new(0.45, Color3.fromHex("#24323F")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#0E1216")),
	})
	shade.Parent = backdrop

	Bus.on("OpenTask", open)
	Store.subscribe(onState)
end

return TaskHost
