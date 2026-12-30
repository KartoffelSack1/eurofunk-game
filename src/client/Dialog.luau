--!strict
-- The talk box at the bottom centre, with a drawn portrait. Bus "Dialog" (id) opens it: an NPC id or "Flurfunk".
-- After the last line it sends Talk or HearFlurfunk.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Departments = require(Shared:WaitForChild("Departments"))
local Steps = require(Shared:WaitForChild("Steps"))
local Text = require(Shared:WaitForChild("Text"))
local Types = require(Shared:WaitForChild("Types"))
local LostThings = require(Shared:WaitForChild("LostThings"))
local Places = require(Shared:WaitForChild("Places"))
local Bus = require(script.Parent:WaitForChild("Bus"))
local LostSpots = require(script.Parent:WaitForChild("LostSpots"))
local Npc = require(script.Parent:WaitForChild("Npc"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

local STRINGS = {
	flurfunk = "Flurfunk",
	next = "Next",
	bye = "Servus!",
}
local LETTERS_PER_SECOND = 45
local WIDTH, HEIGHT = 840, 192
local PICTURE = 160
local MARGIN = 32
-- The first talk with a department lead is over when the lead is met; then the others take turns.
local function leadOf(id: string): Departments.Department?
	for _, dept in Departments.list do
		if dept.lead == id then
			return dept
		end
	end
	return nil
end

local function deptLines(id: string): { { string } }?
	for _, dept in Departments.list do
		if dept.dialog[id] then
			return dept.dialog[id]
		end
	end
	return nil
end

-- Department people have their role in the department file; the lead always has a name.
local function roleOf(id: string): string
	for _, dept in Departments.list do
		local role = dept.npcRoles[id] or (if dept.lead == id then dept.leadName else nil)
		if role then
			return role
		end
	end
	return Text.roles[id] or Npc.roles[id] or ""
end

local ACTION = "DialogNext"
local INTRO: { [string]: string } = { FrontDesk = "MeetFrontDesk", ComSolLead = "GoComSol" }

local STOREKEEPER = "Storekeeper"
local FORM_DESK = "FrontDesk" -- keeps the pile with the refund forms

type Lines = { string }

local Dialog = {}
local started = false
local visits: { [string]: number } = {}
local formAsked = 0

-- Asking about the refund form. A new status each time, never a refund.
local function refundLines(): Lines
	local form = Text.refundForm
	formAsked += 1
	return { form.title .. ".", form.statuses[(formAsked - 1) % #form.statuses + 1], form.contact }
end

-- The storekeeper knows where a missing thing lies: first on this floor, then on the others that are open.
local function storekeeperLine(state: Types.State): string
	local pick: LostThings.Thing? = nil
	local missing = 0
	for _, thing in LostThings.list do
		if not state.lost[thing.id] then
			missing += 1
			local open = thing.place == state.place or Places.isOpen(state, thing.place)
			if open and (pick == nil or (thing.place == state.place and pick.place ~= state.place)) then
				pick = thing
			end
		end
	end
	if missing == 0 then
		return Text.storekeeper.nothing
	end
	local thing = pick or LostThings.list[1]
	local floor = LostThings.floor(thing.place) :: LostThings.Floor
	local where = LostSpots.where(thing.id)
	return if where
		then string.format(Text.storekeeper.near, floor.name, where)
		else string.format(Text.storekeeper.floor, floor.name)
end

-- First meeting: the first conversation. After that the others take turns.
local function pickLines(id: string, state: Types.State): Lines?
	if id == "Flurfunk" then
		return { Text.flurfunk[state.flurfunkHeard % #Text.flurfunk + 1] }
	end
	local all = (Text.dialog :: { [string]: { Lines } })[id] or deptLines(id)
	if all == nil or #all == 0 then
		return nil
	end
	local intro = INTRO[id]
	if intro and (Steps.index(state.step) or 0) <= (Steps.index(intro) or 0) then
		return all[1]
	end
	local lead = leadOf(id)
	if lead and lead.id ~= "ComSol" then
		if not state.met[lead.id] or #all == 1 then
			return all[1]
		end
		intro = id
	end
	local done = (Text.dialogDone :: { [string]: { Lines } })[id]
	local choices: { Lines } = {}
	if state.step == "Done" and done and #done > 0 then
		choices = table.clone(done)
	else
		-- the first conversation of a story person was the welcome
		for index = if intro and #all > 1 then 2 else 1, #all do
			table.insert(choices, all[index])
		end
	end
	if id == FORM_DESK then
		table.insert(choices, refundLines())
	end
	local visit = visits[id] or 0
	visits[id] = visit + 1
	local lines = choices[visit % #choices + 1]
	if id == STOREKEEPER then
		lines = table.clone(lines)
		lines[2] = storekeeperLine(state)
	end
	return lines
end

function Dialog.start()
	if started then
		return
	end
	started = true

	local gui = UIKit.screen("Dialog", 20)
	gui.Enabled = false
	local lines: Lines = {}
	local current = ""
	local place = "" -- where the talk began
	local index = 0
	local typing = 0 -- token of the running typewriter, 0 = the line is complete
	local token = 0
	local advance: () -> ()

	local box = UIKit.button({
		Name = "Box",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 0.03,
		kind = "ghost",
		radius = 24,
		shade = 0.78,
		shadow = 24,
		Parent = gui,
	}, function()
		advance()
	end)
	local frame = UIKit.panel({
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.fromOffset(PICTURE, PICTURE),
		radius = 14,
		stroke = UIKit.colors.white,
		strokeAlpha = 0.7,
		Parent = box,
	})
	local name = UIKit.label({
		Name = "Role",
		Position = UDim2.fromOffset(PICTURE + 40, 16),
		Size = UDim2.new(1, -PICTURE - 200, 0, 32),
		TextSize = 26,
		TextWrapped = false,
		bold = true,
		Parent = box,
	})
	local text = UIKit.label({
		Name = "Line",
		Position = UDim2.fromOffset(PICTURE + 40, 56),
		Size = UDim2.new(1, -PICTURE - 72, 0, 84),
		TextSize = 26,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = box,
	})
	-- one dot for each line of the talk
	local dots =
		UIKit.box(box, PICTURE + 40, HEIGHT - 36, 200, 8, UIKit.colors.white, { t = 1, name = "Dots" })
	local nextText = UIKit.label({
		Name = "Hint",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -60, 1, -16),
		Size = UDim2.fromOffset(120, 28),
		TextSize = UIKit.type.body,
		TextColor3 = UIKit.colors.muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = STRINGS.next,
		Parent = box,
	})
	UIKit.keycap("E", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -20, 1, -16),
		Parent = box,
	})
	local mouth: ((boolean) -> ())? = nil
	local function talk(on: boolean)
		if mouth then
			mouth(on)
		end
	end
	local function drawDots()
		dots:ClearAllChildren()
		for i = 1, if #lines > 1 then #lines else 0 do
			UIKit.box(
				dots,
				(i - 1) * 16,
				0,
				8,
				8,
				if i == index then UIKit.colors.white else UIKit.colors.line,
				{ rr = 0.5 }
			)
		end
		nextText.Text = if index < #lines then STRINGS.next else STRINGS.bye
	end

	local home = UDim2.new(0.5, 0, 1, -MARGIN)
	UIKit.onLayout(gui, function(width)
		box.Size = UDim2.fromOffset(math.min(width - 2 * MARGIN, WIDTH), HEIGHT)
		box.Position = home
	end)

	local function typeLine(line: string)
		text.Text = line
		drawDots()
		if UIKit.reducedMotion() then
			text.MaxVisibleGraphemes = -1
			typing = 0
			return
		end
		token += 1
		local mine = token
		typing = mine
		text.MaxVisibleGraphemes = 0
		talk(true)
		task.spawn(function()
			local total = utf8.len(line) or #line
			local shown = 0
			while shown < total and typing == mine do
				shown += task.wait(1 / 30) * LETTERS_PER_SECOND
				if typing == mine then
					text.MaxVisibleGraphemes = math.floor(shown)
				end
			end
			if typing == mine then
				text.MaxVisibleGraphemes = -1
				typing = 0
				talk(false)
			end
		end)
	end

	local offEscape: (() -> ())? = nil
	-- told = false: the talk was cut off, so it does not count
	local function close(told: boolean)
		local id = current
		current = ""
		typing = 0
		gui.Enabled = false
		talk(false)
		mouth = nil
		frame:ClearAllChildren()
		dots:ClearAllChildren()
		ContextActionService:UnbindAction(ACTION)
		UIKit.holdStill("Dialog", false)
		if offEscape then
			offEscape()
			offEscape = nil
		end
		UIKit.setBusy("Dialog", false)
		if not told then
			return
		elseif id == "Flurfunk" then
			Store.send({ type = "HearFlurfunk" })
		else
			Store.send({ type = "Talk", npc = id })
		end
	end

	advance = function()
		if current == "" then
			return
		elseif typing ~= 0 then
			typing = 0
			text.MaxVisibleGraphemes = -1
			talk(false)
		elseif index < #lines then
			index += 1
			typeLine(lines[index])
		else
			close(true)
		end
	end
	Players.LocalPlayer.CharacterRemoving:Connect(function()
		if current ~= "" then
			close(false)
		end
	end)

	Store.subscribe(function(state)
		if current ~= "" and state.place ~= place then
			close(false) -- a teleport ends the talk
		end
	end)

	Bus.on("Dialog", function(id)
		local state = Store.get()
		if type(id) ~= "string" or current ~= "" or state == nil then
			return
		end
		local picked = pickLines(id, state)
		if picked == nil or #picked == 0 then
			return
		end
		current, lines, index, place = id, picked, 1, state.place
		name.Text = if id == "Flurfunk" then STRINGS.flurfunk else roleOf(id)
		local _, setTalking =
			UIKit.portrait(id, { Size = UDim2.fromOffset(PICTURE, PICTURE), Parent = frame })
		mouth = setTalking
		UIKit.setBusy("Dialog", true)
		UIKit.holdStill("Dialog", true)
		offEscape = UIKit.onEscape(function()
			close(false)
		end)
		gui.Enabled = true
		box.Position = home + UDim2.fromOffset(0, 40)
		UIKit.tween(box, 0.28, { Position = home }, Enum.EasingStyle.Back)
		typeLine(lines[1])
		ContextActionService:BindAction(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				Bus.fire("Sound", "click")
				advance()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.E, Enum.KeyCode.F, Enum.KeyCode.Return, Enum.KeyCode.ButtonA)
	end)
end

return Dialog
