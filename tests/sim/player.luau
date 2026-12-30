--[[
A player for the simulation: walks, presses keys, clicks and drags like a person would.
A click only works when nothing lies on top of the target. Problems go to Player.bug().
]]
local roblox = require("@lune/roblox") :: any
local Sim = require("./runtime")
local E, read = Sim.E, Sim.read
local V2, V3, CF = roblox.Vector2, roblox.Vector3, roblox.CFrame

local Player = {}
Player.__index = Player
Player.bugs = {} :: { string }
Player.context = ""

function Player.bug(text: string)
	local line = (if Player.context ~= "" then Player.context .. ": " else "") .. text
	if not table.find(Player.bugs, line) then
		table.insert(Player.bugs, line)
	end
end

function Player.new(client: any): any
	return setmetatable({ c = client, floor = 0 }, Player)
end

function Player.wait(_self, seconds: number)
	Sim.run(seconds)
end
-- false when it did not happen in time
function Player.untilTrue(_self, what: string, seconds: number, test: () -> any): any
	local limit = Sim.now + seconds
	while true do
		local value = test()
		if value then
			return value
		end
		if Sim.now >= limit then
			Player.bug(`waited {seconds} s for: {what}`)
			return false
		end
		Sim.frame()
	end
end

-- Walking -----------------------------------------------------------------------------------------
function Player.character(self)
	return read(self.c.player, "Character")
end
function Player.root(self)
	local character = self:character()
	return character and character:FindFirstChild("HumanoidRootPart")
end
function Player.at(self)
	local root = self:root()
	return if root then read(root, "CFrame").Position else nil
end

local function doorBlocks(client: any, x: number, y: number, z: number): any
	for part in client.parts do
		local box = part._box or Sim.boxOf(part)
		if not box.collide or box.y + box.ey < y + 1.4 or box.y - box.ey > y + 4.8 then
			continue
		end
		if math.abs(x - box.x) > box.ex + 0.4 or math.abs(z - box.z) > box.ez + 0.4 then
			continue
		end
		if part:FindFirstChildOfClass("PathfindingModifier") then
			return part
		end
	end
	return nil
end

function Player.floorBelow(self, p: any): number?
	local hit = Sim.raycast(self.c, p + V3.new(0, 1, 0), V3.new(0, -14, 0), {
		FilterType = E.RaycastFilterType.Exclude,
		FilterDescendantsInstances = { self:character() },
		RespectCanCollide = true,
	})
	return if hit then hit.Position.Y else nil
end

-- Walks to a point with speed 16. True when it arrived.
function Player.walkTo(self, goal: any, near: number?, seconds: number?): boolean
	local client = self.c
	local start = self:at()
	if not start then
		Player.bug("no character to walk with")
		return false
	end
	local floorY = self:floorBelow(start) or start.Y - 3
	if not client.controls.on or not read(client.game:GetService("GuiService"), "TouchControlsEnabled") then
		Player.bug("walking is still switched off")
	end
	local points =
		Sim.findPath(client, V3.new(start.X, floorY, start.Z), V3.new(goal.X, floorY, goal.Z), 1, near or 2)
	if not points then
		Player.bug(
			string.format("no way from (%.0f, %.0f) to (%.0f, %.0f)", start.X, start.Z, goal.X, goal.Z)
		)
		return false
	end
	local index, stuck = 1, 0
	local arrived = false
	client.step = function(dt)
		local root = self:root()
		if not root then
			return
		end
		local at = read(root, "CFrame").Position
		if (V2.new(at.X, at.Z) - V2.new(goal.X, goal.Z)).Magnitude <= (near or 2) or index > #points then
			arrived = true
			return
		end
		local left = 16 * dt
		local x, z = at.X, at.Z
		while left > 0 and index <= #points do
			local p = points[index]
			local dx, dz = p.X - x, p.Z - z
			local d = math.sqrt(dx * dx + dz * dz)
			if d <= left then
				x, z, left = p.X, p.Z, left - d
				index += 1
			else
				x, z, left = x + dx / d * left, z + dz / d * left, 0
			end
		end
		local door = doorBlocks(client, x, floorY, z)
		if door then
			stuck += dt
			if stuck > 2 then
				Player.bug("door stays shut: " .. door:GetFullName())
				stuck = -1e9
			end
			if stuck >= 0 then
				return
			end
		end
		if Sim.frames % 6 == 0 then
			local floor = self:floorBelow(V3.new(x, at.Y - 2, z))
			if floor then
				floorY = floor
			else
				Player.bug(string.format("no floor under (%.0f, %.0f)", x, z))
			end
		end
		local target =
			CF.lookAt(V3.new(x, floorY + 3, z), V3.new(goal.X, floorY + 3, goal.Z) + V3.new(0.001, 0, 0))
		self:character():PivotTo(target)
		local server = read(client.serverPlayer, "Character")
		if server and #client.moves == 0 then
			local keep = server._onPivot
			server._onPivot = false
			server:PivotTo(target)
			server._onPivot = keep
		end
	end
	local limit = Sim.now + (seconds or 60)
	while not arrived and Sim.now < limit do
		Sim.frame()
	end
	client.step = nil
	if not arrived then
		Player.bug("did not arrive")
	end
	Sim.run(0.25)
	return arrived
end

function Player.tagged(self, tag: string, attribute: string, value: string): any
	for _, inst in self.c.tags[tag] or {} do
		if inst:GetAttribute(attribute) == value then
			return inst
		end
	end
	Player.bug(`map: no {tag} with {attribute}={value}`)
	return nil
end
function Player.goTo(self, tag: string, attribute: string, value: string, near: number?): boolean
	local anchor = self:tagged(tag, attribute, value)
	return anchor ~= nil and self:walkTo(anchor.Position, near)
end

-- Pointer -----------------------------------------------------------------------------------------
local function pointerInput(self, kind: string, p: any, state: string): any
	local o = Sim.newInstance("InputObject", self.c)
	o._props.UserInputType, o._props.UserInputState = E.UserInputType[kind], E.UserInputState[state]
	o._props.Position = V3.new(p.X, p.Y, 0)
	return o
end
local function fire(self, object: any, event: string, ...)
	Sim.fire(object, event, ...)
	Sim.flush()
end
local function hover(self, p: any)
	local client = self.c
	client.pointer = p
	local now = {}
	for _, o in Sim.hits(client, p.X, p.Y) do
		now[o] = true
	end
	for o in self.over or {} do
		if not now[o] and not o._dead then
			fire(self, o, "MouseLeave", p.X, p.Y)
		end
	end
	for o in now do
		if not (self.over or {})[o] then
			fire(self, o, "MouseEnter", p.X, p.Y)
		end
	end
	self.over = now
end
function Player.down(self, p: any): any
	local client = self.c
	hover(self, p)
	local kind = if client.touch then "Touch" else "MouseButton1"
	local input = pointerInput(self, kind, p, "Begin")
	client.buttons.MouseButton1 = not client.touch
	local sunk, button = false, nil
	for _, o in Sim.hits(client, p.X, p.Y) do
		fire(self, o, "InputBegan", input)
		if Sim.sinks(o) then
			sunk = true
			if o._class.chain.GuiButton then
				button = o
				fire(self, o, "MouseButton1Down", p.X, p.Y)
			end
			break
		end
	end
	fire(self, client.input, "InputBegan", input, sunk)
	return { input = input, button = button, sunk = sunk, start = p }
end
function Player.move(self, press: any, p: any)
	hover(self, p)
	local input = if self.c.touch then press.input else pointerInput(self, "MouseMovement", p, "Change")
	input._props.Position, input._props.UserInputState = V3.new(p.X, p.Y, 0), E.UserInputState.Change
	for _, o in Sim.hits(self.c, p.X, p.Y) do
		fire(self, o, "InputChanged", input)
		if Sim.sinks(o) then
			break
		end
	end
	fire(self, self.c.input, "InputChanged", input, press.sunk)
end
function Player.up(self, press: any, p: any)
	local client = self.c
	client.buttons.MouseButton1 = false
	local input = press.input
	input._props.Position, input._props.UserInputState = V3.new(p.X, p.Y, 0), E.UserInputState.End
	local top = nil
	for _, o in Sim.hits(client, p.X, p.Y) do
		fire(self, o, "InputEnded", input)
		if Sim.sinks(o) then
			top = o
			break
		end
	end
	fire(self, client.input, "InputEnded", input, press.sunk)
	local button = press.button
	if button and button == top and not button._dead then
		fire(self, button, "MouseButton1Up", p.X, p.Y)
		fire(self, button, "MouseButton1Click")
		fire(self, button, "Activated", input, 1)
	end
	if client.touch then
		for o in self.over or {} do
			if not o._dead then
				fire(self, o, "MouseLeave", p.X, p.Y)
			end
		end
		self.over = {}
	end
end

-- Screens -----------------------------------------------------------------------------------------
function Player.visible(_self, o: any): boolean
	local at = o
	while at do
		if at._class.chain.GuiObject and not read(at, "Visible") then
			return false
		end
		if at._class.name == "ScreenGui" then
			return read(at, "Enabled") and at._live
		end
		at = at._parent
	end
	return false
end
function Player.gui(self, name: string): any
	return self.c.playerGui:FindFirstChild(name)
end
-- All visible objects of a ScreenGui that pass the test
function Player.all(self, gui: string, test: (any) -> any): { any }
	local screen = self:gui(gui)
	local result = {}
	if screen and read(screen, "Enabled") then
		for _, o in Sim.descendants(screen) do
			if o._class.chain.GuiObject and test(o) and self:visible(o) then
				table.insert(result, o)
			end
		end
	end
	return result
end
-- A visible button by its name or by a text on it
function Player.button(self, gui: string, text: string): any
	return self:all(gui, function(o)
		if not o._class.chain.GuiButton then
			return false
		end
		if o._name == text or read(o, "Text") == text then
			return true
		end
		for _, d in Sim.descendants(o) do
			if d._class.name == "TextLabel" and read(d, "Text") == text then
				return true
			end
		end
		return false
	end)[1]
end
function Player.centre(_self, o: any): any
	local r = Sim.rectOf(o)
	return V2.new(r.x + r.w / 2, r.y + r.h / 2)
end
-- Scrolls until the object is inside its scrolling page
function Player.reveal(_self, o: any)
	local at = o._parent
	while at do
		if at._class.name == "ScrollingFrame" then
			local box, me = Sim.rectOf(at), Sim.rectOf(o)
			local by = if me.y < box.y
				then me.y - box.y
				elseif me.y + me.h > box.y + box.h then me.y + me.h - box.y - box.h
				else 0
			if by ~= 0 then
				local max = math.max(at.AbsoluteCanvasSize.Y, 0)
				if read(at, "AutomaticCanvasSize").Name ~= "None" then
					max = math.huge
				end
				local old = read(at, "CanvasPosition")
				at.CanvasPosition = V2.new(old.X, math.clamp(old.Y + by, 0, math.max(max - box.h, 0)))
			end
		end
		at = at._parent
	end
end
-- What takes a click at the middle of o? nil = o itself
function Player.cover(self, o: any): any
	local p = self:centre(o)
	for _, hit in Sim.hits(self.c, p.X, p.Y) do
		if hit == o then
			return nil
		end
		if Sim.sinks(hit) then
			return hit
		end
	end
	return "nothing (outside of the screen or clipped)"
end
function Player.click(self, o: any, name: string?): boolean
	local label = name or (if o then o:GetFullName() else "?")
	if not o then
		Player.bug("nothing to click: " .. label)
		return false
	end
	self:reveal(o)
	local p = self:centre(o)
	local client = self.c
	if
		p.X < 0
		or p.Y < -client.insets.top
		or p.X > client.viewport.X
		or p.Y > client.viewport.Y - client.insets.top
	then
		Player.bug(string.format("%s is outside of the screen (%.0f, %.0f)", label, p.X, p.Y))
		return false
	end
	local cover = self:cover(o)
	if cover then
		Player.bug(
			`{label} cannot be clicked, on top is {if type(cover) == "string"
				then cover
				else cover:GetFullName()}`
		)
		return false
	end
	local press = self:down(p)
	Sim.run(0.05)
	self:up(press, p)
	Sim.run(0.05)
	return true
end
function Player.drag(self, from: any, to: any, seconds: number?)
	local press = self:down(from)
	local steps = math.max(math.floor((seconds or 0.3) * 60), 2)
	for i = 1, steps do
		self:move(press, from:Lerp(to, i / steps))
		Sim.frame()
	end
	Sim.run(0.05)
	self:up(press, to)
	Sim.run(0.05)
end

-- Keys and prompts ----------------------------------------------------------------------------------
-- Presses a key and lets it go; with `only` = "Begin" or "End" just the one half.
function Player.key(self, name: string, only: string?)
	local client = self.c
	local input = Sim.newInstance("InputObject", client)
	input._props.UserInputType, input._props.KeyCode, input._props.Position =
		E.UserInputType.Keyboard, E.KeyCode[name], V3.new()
	for _, state in if only then { only } else { "Begin", "End" } do
		input._props.UserInputState = E.UserInputState[state]
		client.keys[name] = state == "Begin"
		local sunk = false
		for i = #client.actions, 1, -1 do
			local action = client.actions[i]
			if action and action.keys[name] then
				local result: any = nil
				Sim.as(client, function()
					result = action.fn(action.name, E.UserInputState[state], input)
				end)
				if result ~= E.ContextActionResult.Pass then
					sunk = true
					break
				end
			end
		end
		fire(self, client.input, if state == "Begin" then "InputBegan" else "InputEnded", input, sunk)
		Sim.run(0.05)
	end
end
-- Uses the prompt that Roblox would show; anchor = the tagged part (or its attachment)
function Player.trigger(self, anchor: any, why: string): boolean
	Sim.run(0.15)
	local wanted: any = nil
	for _, d in Sim.descendants(anchor) do
		if d._class.name == "ProximityPrompt" then
			wanted = d
		end
	end
	if not wanted then
		Player.bug(why .. ": there is no prompt")
		return false
	elseif not read(wanted, "Enabled") then
		Player.bug(why .. ": the prompt is switched off")
		return false
	end
	local key = read(wanted, "KeyboardKeyCode").Name
	local shown = self.c.shown[key]
	if not shown or shown.prompt ~= wanted then
		Player.bug(
			`{why}: prompt is not shown, key {key} belongs to {if shown
				then shown.prompt:GetFullName()
				else "nothing (too far away)"}`
		)
		return false
	end
	fire(self, wanted, "Triggered", self.c.player)
	Sim.run(0.1)
	return true
end
function Player.interact(self, action: string): boolean
	local anchor = self:tagged("Interact", "Action", action)
	if not anchor then
		return false
	end
	self:walkTo(anchor.Position, 3)
	return self:trigger(anchor, "Interact " .. action)
end

return Player
