--!strict
-- The lost things of the floor: they turn and glitter at the `LostSpot` parts of the map. E picks one up, a small
-- card shows what it is. The shelf with all of them is in the phone (PhoneLost).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bus = require(script.Parent:WaitForChild("Bus"))
local FullScreen = require(script.Parent:WaitForChild("FullScreen"))
local LostArt = require(script.Parent:WaitForChild("LostArt"))
local LostSpots = require(script.Parent:WaitForChild("LostSpots"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LostThings = require(Shared:WaitForChild("LostThings"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = {
	pick = "Pick it up",
	found = "LOST AND FOUND",
	count = "%d / %d",
	floor = "Floor complete! All tasks pay +2%, for ever.",
	glove = "All 32 found! The Finder's glove is yours.",
	gloveHint = "+10% for all tasks, a golden shelf, and a title on your name tag.",
	go = "Nice",
}
local HEIGHT = 1.35 -- studs
local PICK_DISTANCE = 7
local TURN_NEAR, HEAR_NEAR = 90, 22 -- studs
local JINGLE_EVERY = 5 -- seconds
local colors = UIKit.colors
local hex = Color3.fromHex
local box, text = UIKit.box, FullScreen.text

type Item = { thing: LostThings.Thing, model: Model, at: Vector3, prompt: ProximityPrompt, phase: number }
local LostAndFound = {}

function LostAndFound.start()
	local items: { [string]: Item } = {}
	local folder = Instance.new("Folder")
	folder.Name = "LostThings"
	folder.Parent = workspace
	local busy = UIKit.isBusy()
	local asked = 0

	-- In the world -----------------------------------------------------------------------------
	local function add(thing: LostThings.Thing, spot: BasePart)
		local model = LostArt.model(thing, HEIGHT)
		local at = spot.Position -- the part is an invisible box around the thing
		local heart = model.PrimaryPart :: BasePart
		local glitter = Instance.new("ParticleEmitter")
		glitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		glitter.Color = ColorSequence.new(hex("#FFE9A8"))
		glitter.Rate = 5
		glitter.Lifetime = NumberRange.new(0.8, 1.4)
		glitter.Speed = NumberRange.new(0.4, 0.9)
		glitter.SpreadAngle = Vector2.new(180, 180)
		glitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.4, 0.16),
			NumberSequenceKeypoint.new(1, 0),
		})
		glitter.LightEmission = 0.8
		glitter.Parent = heart
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = hex("#FFE2A0"), 5, 0.7
		light.Shadows = false
		light.Parent = heart
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = STRINGS.pick
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = PICK_DISTANCE
		prompt.RequiresLineOfSight = false
		prompt.Enabled = not busy
		prompt.Triggered:Connect(function()
			if os.clock() - asked > 0.5 then
				asked = os.clock()
				Store.send({ type = "PickLost", id = thing.id })
			end
		end)
		prompt.Parent = heart
		model:PivotTo(CFrame.new(at))
		model.Parent = folder
		items[thing.id] =
			{ thing = thing, model = model, at = at, prompt = prompt, phase = thing.number * 1.7 }
	end
	-- Only what is missing on this floor, and only after the story.
	local function sync(state: Types.State)
		for id, item in items do
			if state.lost[id] or item.thing.place ~= state.place or state.trip then
				item.model:Destroy()
				items[id] = nil
			end
		end
		if state.step ~= "Done" or state.trip then
			return
		end
		for number = 1, LostThings.PER_FLOOR do
			local thing = LostThings.get(state.place .. number)
			if thing and not state.lost[thing.id] and not items[thing.id] then
				local spot = LostSpots.find(thing.id)
				if spot then
					add(thing, spot)
				end
			end
		end
	end
	CollectionService:GetInstanceAddedSignal("LostSpot"):Connect(function()
		task.defer(function()
			local state = Store.get()
			if state then
				sync(state)
			end
		end)
	end)
	RunService.RenderStepped:Connect(function()
		if next(items) == nil or UIKit.reducedMotion() then
			return
		end
		local eye = workspace.CurrentCamera.CFrame.Position
		local now = os.clock()
		for _, item in items do
			if (item.at - eye).Magnitude < TURN_NEAR then
				local up = math.sin(now * 1.6 + item.phase) * 0.09
				item.model:PivotTo(
					CFrame.new(item.at + Vector3.new(0, up, 0)) * CFrame.Angles(0, now * 0.9 + item.phase, 0)
				)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(JINGLE_EVERY)
			if not busy and next(items) ~= nil then
				local eye = workspace.CurrentCamera.CFrame.Position
				for _, item in items do
					if (item.at - eye).Magnitude < HEAR_NEAR then
						Bus.fire("Sound", "jingle")
						break
					end
				end
			end
		end
	end)
	Bus.on("UiBusy", function(on)
		busy = on == true
		for _, item in items do
			item.prompt.Enabled = not busy
		end
	end)

	-- The card ---------------------------------------------------------------------------------
	local page: FullScreen.Page
	local shown: any = nil
	local fresh = false
	local function draw(w: number, h: number)
		local thing = shown and LostThings.get(shown.id)
		local state = Store.get()
		if thing == nil or state == nil then
			return
		end
		local wide, tall = 520, if shown.all then 610 elseif shown.floor then 584 else 540
		local gold = shown.all
		local card = UIKit.panel({
			Name = "Card",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(w / 2, h / 2),
			Size = UDim2.fromOffset(wide, tall),
			radius = 26,
			shade = 0.8,
			shadow = 30,
			stroke = if gold then colors.yellow else colors.white,
			strokeAlpha = if gold then 0 else 0.85,
			Parent = page.holder,
		})
		local stage =
			box(card, 8, 8, wide - 16, 246, hex("#C9B2EA"), { r = 20, to = hex("#7F5CB8"), clip = true })
		for i = 1, 6 do
			box(stage, (wide - 16) / 2, 130, 700, 34, colors.white, { c = true, rot = i * 30, t = 0.86 })
		end
		box(stage, (wide - 16) / 2, 222, 190, 22, hex("#35205C"), { c = true, rr = 0.5, t = 0.72 })
		local picture = LostArt.picture(stage, thing, (wide - 16) / 2, 124, 176, true, 3)
		local tag = box(stage, 14, 14, 168, 30, colors.ink, { r = 15, z = 4 })
		text(tag, 0, 0, 168, 30, STRINGS.found, 16, { bold = true, align = "center" })
		local number = box(stage, wide - 16 - 14 - 96, 14, 96, 30, colors.ink, { r = 15, z = 4 })
		text(number, 0, 0, 96, 30, string.format(STRINGS.count, shown.count, LostThings.TOTAL), 18, {
			color = colors.yellow,
			bold = true,
			align = "center",
			name = "Count",
		})
		text(card, 24, 268, wide - 48, 38, thing.name, 30, { heavy = true, align = "center" })
		text(
			card,
			40,
			308,
			wide - 80,
			56,
			thing.joke,
			21,
			{ color = colors.muted, wrap = true, align = "center" }
		)

		-- four boxes: this floor
		local floor = LostThings.floor(thing.place) :: LostThings.Floor
		box(card, 24, 376, wide - 48, 60, colors.raised, { r = 14, t = 0.3 })
		for i = 1, LostThings.PER_FLOOR do
			local one = LostThings.get(thing.place .. i) :: LostThings.Thing
			local mine = state.lost[one.id] == true
			box(card, 40 + (i - 1) * 50, 385, 42, 42, if mine then hex("#A98AD6") else colors.cardSoft, {
				r = 10,
				stroke = if one.id == thing.id then colors.white else nil,
				sw = 2,
			})
			LostArt.picture(card, one, 61 + (i - 1) * 50, 406, 34, mine, 3)
		end
		text(card, 250, 376, 230, 32, floor.name, 18, { bold = true, align = "right" })
		text(card, 250, 402, 230, 26, "+" .. UIKit.money(shown.money), 20, {
			color = colors.green,
			bold = true,
			align = "right",
		})
		local y = 448
		if shown.floor then
			local strip = box(card, 24, y, wide - 48, if gold then 70 else 40, hex("#1C6B47"), { r = 12 })
			text(strip, 0, 0, wide - 48, 40, if gold then STRINGS.glove else STRINGS.floor, 19, {
				bold = true,
				align = "center",
			})
			if gold then
				text(
					strip,
					0,
					36,
					wide - 48,
					28,
					STRINGS.gloveHint,
					16,
					{ align = "center", color = hex("#CFF5E0") }
				)
			end
			y += if gold then 78 else 50
		end
		UIKit.button({
			Name = "Go",
			Position = UDim2.fromOffset(24, tall - 78),
			Size = UDim2.fromOffset(wide - 48, 56),
			Text = STRINGS.go,
			TextSize = 24,
			key = "E",
			radius = 14,
			Parent = card,
		}, function()
			page.close()
		end)
		if fresh then
			fresh = false
			Bus.fire("Sound", if gold then "promotion" elseif shown.floor then "cheer" else "done")
			if not UIKit.reducedMotion() then
				local home = card.Position
				card.Position = home + UDim2.fromOffset(0, 70)
				UIKit.tween(card, 0.35, { Position = home }, Enum.EasingStyle.Back)
				local pop = Instance.new("UIScale")
				pop.Scale = 0.3
				pop.Parent = picture
				UIKit.tween(pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			UIKit.burst(card, wide / 2, 130, {
				count = if gold then 80 elseif shown.floor then 45 else 18,
				colors = { colors.yellow, colors.white, if shown.floor then colors.green else hex("#FFD27A") },
				speed = if shown.floor then 620 else 380,
				life = 1.1,
				size = 9,
			})
		end
	end
	local opened = 0
	page = FullScreen.new("LostCard", 50, {
		draw = draw,
		key = function(key)
			-- the E that picked it up must not close the card
			if (key == Enum.KeyCode.E or key == Enum.KeyCode.Return) and os.clock() - opened > 0.35 then
				page.close()
			end
		end,
	})
	page.dim.BackgroundTransparency = 0.45

	Store.subscribe(function(state, effects)
		sync(state)
		for _, effect in effects do
			if effect.type == "LostFound" then
				shown, fresh, opened = effect, true, os.clock()
				page.open()
			end
		end
	end)
end

return LostAndFound
