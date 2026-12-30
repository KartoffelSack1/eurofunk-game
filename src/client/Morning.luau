--!strict
-- The surprise of the day: a small card after clocking in that closes by itself, and paper signs in the world.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bus = require(script.Parent:WaitForChild("Bus"))
local FullScreen = require(script.Parent:WaitForChild("FullScreen"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayEvents = require(Shared:WaitForChild("DayEvents"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = { today = "TODAY" }
local SECONDS = 7
local WIDTH, HEIGHT = 440, 126
local SIGN_NEAR = 34 -- studs, where a sign can be read
local FLOOR = 2500 -- studs, signs are made only for the floor of the player
local colors = UIKit.colors
local hex = Color3.fromHex
local box, text = UIKit.box, FullScreen.text

local Morning = {}

function Morning.start()
	-- The card -----------------------------------------------------------------------------------
	local gui = UIKit.screen("Morning", 15)
	gui.Enabled = false
	local holder = box(gui, 0, 0, 0, 0, colors.black, { t = 1, name = "Holder" })
	local waiting: DayEvents.Event? = nil
	local run = 0
	local offEscape: (() -> ())? = nil

	local function close()
		run += 1
		gui.Enabled = false
		holder:ClearAllChildren()
		local off = offEscape
		offEscape = nil
		if off then
			off()
		end
	end
	local function show(event: DayEvents.Event)
		close()
		run += 1
		local mine = run
		gui.Enabled = true
		local home = UDim2.fromOffset(24, 118) -- below the chip card
		local paint = hex(event.color)
		local card = UIKit.panel({
			Name = "Card",
			Position = home,
			Size = UDim2.fromOffset(WIDTH, HEIGHT),
			radius = 18,
			shade = 0.8,
			shadow = 16,
			stroke = paint,
			strokeAlpha = 0.35,
			Parent = holder,
		})
		local tile = box(card, 14, 14, 62, 62, paint, { r = 16, to = paint:Lerp(colors.black, 0.35) })
		FullScreen.icon(tile, event.icon, 31, 31, 32, colors.white, 2)
		text(
			card,
			90,
			10,
			320,
			32,
			event.title,
			if #event.title > 28 then 21 else 24,
			{ bold = true, name = "Title" }
		)
		text(card, 90, 38, 336, 44, event.joke, 18, { color = colors.muted, wrap = true, name = "Joke" })
		local strip = box(card, 14, 86, WIDTH - 28, 28, paint, { r = 9, t = 0.82 })
		text(strip, 10, 0, 70, 28, STRINGS.today, 16, { color = paint:Lerp(colors.white, 0.45), bold = true })
		text(strip, 72, 0, WIDTH - 110, 28, DayEvents.effect(event), 18, { bold = true, name = "Effect" })
		local rest = box(card, 14, HEIGHT - 6, WIDTH - 28, 3, paint, { r = 2 })
		offEscape = UIKit.onEscape(close)
		Bus.fire("Sound", "correct")
		if not UIKit.reducedMotion() then
			card.Position = home - UDim2.fromOffset(WIDTH + 60, 0)
			UIKit.tween(card, 0.45, { Position = home }, Enum.EasingStyle.Back)
			UIKit.tween(rest, SECONDS, { Size = UDim2.fromOffset(0, 3) }, Enum.EasingStyle.Linear)
		end
		task.delay(SECONDS, function()
			if run ~= mine then
				return
			end
			UIKit.tween(card, 0.3, { Position = home - UDim2.fromOffset(WIDTH + 60, 0) })
			task.wait(0.3)
			if run == mine then
				close()
			end
		end)
	end
	local function showWaiting()
		local event = waiting
		if event and not UIKit.isBusy() then
			waiting = nil
			show(event)
		end
	end
	Bus.on("UiBusy", function(on)
		if on then
			close() -- another screen: the phone still knows what today is
		else
			task.defer(showWaiting)
		end
	end)

	-- Paper signs --------------------------------------------------------------------------------
	local folder = Instance.new("Folder")
	folder.Name = "DaySigns"
	folder.Parent = workspace
	local function partOf(anchor: Instance): BasePart?
		if anchor:IsA("BasePart") then
			return anchor
		elseif anchor:IsA("Model") then
			local board = anchor:FindFirstChild("Board")
			if board and board:IsA("BasePart") then
				return board
			end
			return anchor.PrimaryPart or anchor:FindFirstChildWhichIsA("BasePart", true)
		end
		return nil
	end
	local function hang(anchor: Instance, tag: string, words: string, paint: Color3)
		local part = partOf(anchor)
		local character = Players.LocalPlayer.Character
		if part == nil or character == nil or not anchor:IsDescendantOf(workspace) then
			return
		elseif (part.Position - character:GetPivot().Position).Magnitude > FLOOR then
			return
		end
		local lines = string.split(words, "\n")
		local wide = 0
		for _, line in lines do
			wide = math.max(wide, #line)
		end
		local sign = Instance.new("BillboardGui")
		sign.Name = "DaySign"
		sign.Adornee = part
		sign.Size = UDim2.fromScale(wide * 0.2 + 0.4, #lines * 0.46 + 0.2) -- studs
		sign.StudsOffset = Vector3.new(0, 0, 1.4) -- towards the camera
		-- people stand on a marker on the floor, the sign hangs at the belly
		sign.StudsOffsetWorldSpace =
			Vector3.new(0, if tag == "NPC" then 2.6 elseif tag == "Interact" then 3 else 0.6, 0)
		sign.MaxDistance = SIGN_NEAR
		sign.AlwaysOnTop = false
		sign.LightInfluence = 0.6
		local paper = Instance.new("Frame")
		paper.Size = UDim2.fromScale(1, 1)
		paper.BackgroundColor3 = hex("#FFF1A8"):Lerp(paint, 0.18)
		paper.BorderSizePixel = 0
		paper.Parent = sign
		UIKit.label({
			Position = UDim2.fromScale(0.04, 0.06),
			Size = UDim2.fromScale(0.92, 0.88),
			Text = words,
			TextColor3 = colors.ink,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			bold = true,
			Parent = paper,
		})
		sign.Parent = folder
	end
	local hanging = ""
	local function signs(state: Types.State)
		local event = if state.clockedIn and state.trip == nil then DayEvents.today(state) else nil
		local key = if event then `{state.day} {state.place}` else ""
		if key == hanging then
			return
		end
		hanging = key
		folder:ClearAllChildren()
		if event == nil then
			return
		end
		task.delay(0.5, function() -- the teleport of the lift comes first
			if hanging ~= key then
				return
			end
			for _, sign in event.signs do
				for _, anchor in CollectionService:GetTagged(sign.tag) do
					local id = anchor:GetAttribute(if sign.tag == "Interact" then "Action" else "Id")
					if sign.id == nil or sign.id == id then
						hang(anchor, sign.tag, sign.text, hex(event.color))
					end
				end
			end
		end)
	end

	Store.subscribe(function(state, effects)
		signs(state)
		for _, effect in effects do
			if effect.type == "NewDay" then
				waiting = DayEvents.today(state)
				task.defer(showWaiting)
			end
		end
	end)
	Bus.on("OpenLift", function()
		local state = Store.get()
		local event = if state then DayEvents.today(state) else nil
		if event and event.id == "LiftMusic" then
			for _ = 1, 2 do
				Bus.fire("Sound", "liftsong")
				task.wait(1.1)
			end
		end
	end)
end

return Morning
