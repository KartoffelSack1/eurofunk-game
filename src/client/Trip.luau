--!strict
--[[
The Außendienst. Starts the drives and opens the job screens (BuildDesk, ServerRack, Devices, TestCall).
Each screen runs in a Session (type in TripLogic). A session gives back the camera, the controls and all
connections when it ends: leave button, job done, death, teleport, or an error in a screen.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Steps = require(Shared:WaitForChild("Steps"))
local TripLogic = require(Shared:WaitForChild("TripLogic"))
local Types = require(Shared:WaitForChild("Types"))
local BuildDesk = require(script.Parent:WaitForChild("BuildDesk"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local Cutscene = require(script.Parent:WaitForChild("Cutscene"))
local Devices = require(script.Parent:WaitForChild("Devices"))
local ServerRack = require(script.Parent:WaitForChild("ServerRack"))
local Store = require(script.Parent:WaitForChild("Store"))
local TestCall = require(script.Parent:WaitForChild("TestCall"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

type State = Types.State
type Session = TripLogic.Session

local TEXT = {
	noTrip = "The van leaves later. First finish your job here.",
	needDesk = "First the desk needs all 7 parts.",
	needRack = "First patch the five cables in the Serverraum.",
	needDevices = "First connect the radio and the phone.",
	needCall = "Not yet. The test call is still waiting for you.",
	done = "This is done already. Nice work.",
	failed = "Small hiccup. Please try again.",
	answerTimeout = 5,
}
-- Screen -> the trip step it belongs to
local JOBS: { [string]: { step: string, open: (Session) -> () } } = {
	BuildDesk = { step = "BuildDesk", open = BuildDesk.open },
	ServerRack = { step = "WireRack", open = ServerRack.open },
	Devices = { step = "ConnectDevices", open = Devices.open },
	TestPhone = { step = "TestCall", open = TestCall.open },
}
local EARLIER: { [string]: string } = {
	BuildDesk = TEXT.needDesk,
	WireRack = TEXT.needRack,
	ConnectDevices = TEXT.needDevices,
	TestCall = TEXT.needCall,
}

local Trip = {}

local started = false
local riding = false
local gui: ScreenGui
local toast: Frame? = nil
local endSession: ((instant: boolean) -> ())? = nil
local cameraRun = 0

local function say(text: string)
	if toast then
		toast:Destroy()
	end
	local box = UIKit.panel({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 16),
		Size = UDim2.fromOffset(400, 60),
		ZIndex = 20,
		stroke = UIKit.colors.line,
		Parent = gui,
	})
	UIKit.label({
		Size = UDim2.new(1, -24, 1, 0),
		Position = UDim2.fromOffset(12, 0),
		Text = text,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = box,
	})
	toast = box
	task.delay(3, function()
		if toast == box then
			toast = nil
		end
		box:Destroy()
	end)
end

-- Walking is off while a screen is open; this also hides the thumbstick. Returns the undo function.
local function freeze(): () -> ()
	local controls: any = nil
	pcall(function()
		local module = Players.LocalPlayer:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
		if module then
			controls = (require :: any)(module):GetControls()
			controls:Disable()
		end
	end)
	local touch = GuiService.TouchControlsEnabled
	GuiService.TouchControlsEnabled = false
	return function()
		GuiService.TouchControlsEnabled = touch
		if controls then
			pcall(controls.Enable, controls)
		end
	end
end

-- Camera -------------------------------------------------------------------------------------

local function freeCamera()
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
	camera.CameraType = Enum.CameraType.Custom
end

local function returnCamera(home: CFrame, instant: boolean)
	local camera = workspace.CurrentCamera
	if instant or not camera or UIKit.reducedMotion() then
		freeCamera()
		return
	end
	cameraRun += 1
	local run = cameraRun
	UIKit.tween(camera, 0.45, { CFrame = home })
	task.delay(0.46, function()
		if cameraRun == run then
			freeCamera()
		end
	end)
end

-- Sessions -----------------------------------------------------------------------------------

local function openSession(open: (Session) -> ())
	if endSession or riding then
		return
	end
	local alive = true
	local cleanups: { () -> () } = {}
	local cameraHome: CFrame? = nil
	local layouts: { (number, number) -> () } = {}
	local root = Instance.new("Frame")
	root.Name = "Session"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui

	local function finish(instant: boolean)
		if not alive then
			return
		end
		alive = false
		endSession = nil
		if cameraHome then
			returnCamera(cameraHome, instant)
		end
		for i = #cleanups, 1, -1 do
			local ok, problem = pcall(cleanups[i])
			if not ok then
				warn("[eurofunk] Trip cleanup:", problem)
			end
		end
		root:Destroy()
		Bus.fire("UiBusy", false)
	end
	endSession = finish

	local session = {} :: Session
	session.root = root
	function session.alive()
		return alive
	end
	function session.close()
		finish(false)
	end
	function session.add(cleanup)
		if alive then
			table.insert(cleanups, cleanup)
		else
			cleanup()
		end
	end
	function session.guard(fn)
		return function(...)
			if not alive then
				return
			end
			local ok, problem = xpcall(function(...: any): any
				fn(...)
				return nil
			end, debug.traceback, ...)
			if not ok then
				warn("[eurofunk] Trip screen:", problem)
				finish(true)
				say(TEXT.failed)
			end
		end
	end
	function session.after(seconds, fn)
		task.delay(seconds, session.guard(fn))
	end
	function session.frame(fn)
		local connection = RunService.RenderStepped:Connect(session.guard(fn))
		session.add(function()
			connection:Disconnect()
		end)
	end
	function session.layout(fn)
		local guarded = session.guard(fn)
		table.insert(layouts, guarded)
		local size = root.AbsoluteSize / UIKit.scaleOf(gui)
		guarded(size.X, size.Y)
	end
	function session.state(fn)
		session.add(Store.subscribe(session.guard(fn)))
	end
	function session.focus(view)
		local camera = workspace.CurrentCamera
		if not alive or not camera then
			return
		end
		cameraRun += 1
		if not cameraHome then
			cameraHome = camera.CFrame
		end
		camera.CameraType = Enum.CameraType.Scriptable
		UIKit.tween(camera, 0.7, { CFrame = view })
	end

	local resized = root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local size = root.AbsoluteSize / UIKit.scaleOf(gui)
		for _, fn in layouts do
			fn(size.X, size.Y)
		end
	end)
	session.add(function()
		resized:Disconnect()
	end)
	session.add(freeze())

	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local died = humanoid.Died:Connect(function()
			finish(true)
		end)
		session.add(function()
			died:Disconnect()
		end)
	end
	local removing = Players.LocalPlayer.CharacterRemoving:Connect(function()
		finish(true)
	end)
	session.add(function()
		removing:Disconnect()
	end)
	session.state(function(state)
		if state.place ~= "Musterstadt" then
			finish(true)
		end
	end)

	Bus.fire("UiBusy", true)
	session.guard(open)(session)
end

local function openJob(name: string)
	local job = JOBS[name]
	local state = Store.get()
	if not job or not state or endSession or riding then
		return
	end
	local trip = state.trip
	if not trip then
		return
	end
	local now = Steps.ofTrip(trip)
	if now == job.step then
		openSession(job.open)
	elseif (Steps.index(now) or 0) < (Steps.index(job.step) or 0) then
		say(EARLIER[now] or TEXT.done)
	else
		say(TEXT.done)
	end
end

-- Drives -------------------------------------------------------------------------------------

local function ride(kind: string, action: Types.Action?)
	if riding then
		return
	end
	riding = true
	if endSession then
		endSession(true)
	end
	local target = if kind == "out" then "Musterstadt" else "EF1"
	Bus.fire("UiBusy", true)
	local thaw = freeze()
	local ok, problem = pcall(Cutscene.play, kind, function()
		if action then
			Store.send(action)
		end
	end, function(): boolean
		local state = Store.get()
		return state ~= nil and state.place == target
	end, TEXT.answerTimeout)
	thaw()
	freeCamera()
	riding = false
	Bus.fire("UiBusy", false)
	if not ok then
		warn("[eurofunk] Cutscene:", problem)
		local state = Store.get()
		-- the drive itself must still happen when only the picture failed
		if action and state and state.place ~= target then
			Store.send(action)
		end
	end
end

local function acceptTrip()
	local state = Store.get()
	if not state or riding then
		return
	end
	if state.place == "EF1" and not state.trip and (state.step == "LoadVan" or state.step == "Done") then
		ride("out", { type = "AcceptTrip" })
	else
		say(TEXT.noTrip)
	end
end

local function returnHome()
	local state = Store.get()
	local trip = state and state.trip
	if not trip or riding then
		return
	end
	local now = Steps.ofTrip(trip)
	if now == "GoHome" then
		ride("home", { type = "ReturnHome" })
	else
		say(EARLIER[now] or TEXT.needCall)
	end
end

function Trip.start()
	if started then
		return
	end
	started = true
	gui = UIKit.screen("Trip", 40)

	Bus.on("Interact", function(action: string)
		if action == "AcceptTrip" then
			acceptTrip()
		elseif action == "ReturnHome" then
			returnHome()
		elseif JOBS[action] then
			openJob(action)
		end
	end)
	Bus.on("OpenBuildDesk", function()
		openJob("BuildDesk")
	end)
	Bus.on("OpenServerRack", function()
		openJob("ServerRack")
	end)
	Bus.on("OpenDevices", function()
		openJob("Devices")
	end)
	Bus.on("OpenTestPhone", function()
		openJob("TestPhone")
	end)
	Store.subscribe(function(state, effects)
		for _, effect in effects do
			-- somebody else sent the action: show the drive all the same
			if effect.type == "Teleport" and not effect.lift and not riding then
				ride(if effect.to == "Musterstadt" then "out" else "home", nil)
			end
		end
		if not state.trip then
			TestCall.clearWall()
		end
	end)
end

return Trip
