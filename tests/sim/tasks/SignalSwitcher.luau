-- Reads the bubbles like a player: the text, the red screens on the small plan; then clicks source and screen.
local CFrame = (require("@lune/roblox") :: any).CFrame.new
local HINTS: { [string]: string } = {}
local Logic = require("../../../src/shared/tasks/SignalSwitcherLogic") :: any
for source, list in Logic.hints do
	for _, text in list do
		HINTS[text] = source
	end
end

return function(me: any, api: any)
	local read, Sim = api.read, api.Sim
	local spec = Logic.levels[api.level]
	local slips = 0

	local function wishes(): { any }
		local list = {}
		for _, paper in
			me:all("Task", function(o)
				return o._name == "Paper"
			end)
		do
			local plan, text = paper:FindFirstChild("Plan"), paper:FindFirstChild("Text")
			if plan and read(plan, "Visible") then
				local at = {}
				local i = 0
				for _, cell in plan:GetChildren() do
					if cell._class.name == "Frame" then
						i += 1
						if read(cell, "BackgroundColor3").R > 0.8 then
							table.insert(at, i)
						end
					end
				end
				table.insert(list, { text = read(text, "Text"), at = at, y = Sim.rectOf(paper).y })
			end
		end
		return list
	end
	local function sourceOf(text: string): string?
		if HINTS[text] then
			return HINTS[text]
		end
		for source, name in Logic.names do
			if string.find(text, name, 1, true) then
				return source
			end
		end
		return if string.find(text, "Schnitzel", 1, true)
			then "Oak"
			elseif string.find(text, "mountains", 1, true) then "Mountain"
			else nil
	end
	local function button(name: string): any
		return me:button("Task", name)
	end
	local function onAir(source: string): boolean
		local card = button("Source_" .. source)
		for _, dot in card:GetChildren() do
			if dot._class.name == "Frame" and read(dot, "Size").X.Offset == 9 then
				return read(dot, "BackgroundColor3").R > 0.8
			end
		end
		return false
	end
	local function cableOut(source: string): boolean
		return read(button("Source_" .. source):FindFirstChild("Out"), "Visible")
	end
	local function pick(source: string, byKey: boolean)
		if byKey then
			local NAMES = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
			me:key(NAMES[table.find(Logic.sources, source) :: number])
		else
			me:click(button("Source_" .. source), "source " .. source)
		end
	end

	-- in the studio the real board must lie exactly under the invisible buttons
	local board = api.ctx and api.ctx.board
	if board then
		Sim.run(1)
		local camera = api.client.camera
		local a = Sim.rectOf(button("Screen1"))
		local b = Sim.rectOf(button("Screen" .. spec.columns * spec.rows))
		local at, view = read(camera, "CFrame"), api.client.viewport
		local size, tan = read(board, "Size"), math.tan(math.rad(read(camera, "FieldOfView") / 2))
		local function onScreen(share: number, down: number): (number, number)
			local corner = read(board, "CFrame")
				* CFrame(-(share - 0.5) * size.X, (0.5 - down) * size.Y, -size.Z / 2)
			local p = at:PointToObjectSpace(corner.Position)
			return view.X / 2 + p.X / -p.Z / tan * view.Y / 2,
				view.Y / 2 - p.Y / -p.Z / tan * view.Y / 2 - api.client.insets.top
		end
		local x1, y1 = onScreen(6 / 750, 26 / 400)
		local x2, y2 = onScreen(744 / 750, 394 / 400)
		local off = math.max(
			math.abs(x1 - a.x),
			math.abs(y1 - a.y),
			math.abs(x2 - b.x - b.w),
			math.abs(y2 - b.y - b.h)
		)
		api.check(off < 2, string.format("the board is %.1f pixels away from its buttons", off))
		if off >= 2 then
			print(x1, a.x, y1, a.y, x2, b.x + b.w, y2, b.y + b.h)
		end
	end

	local served, most = 0, 0
	local limit = Sim.now + 200
	while api.alive() and Sim.now < limit do
		local list = wishes()
		most = math.max(most, #list)
		local wish = list[1]
		if not wish then
			Sim.run(0.1)
			continue
		end
		Sim.run(1.1) -- reading
		most = math.max(most, #wishes())
		if #wish.at == 2 and spec.columns * spec.rows > 2 then
			me:click(button("Screen" .. wish.at[1]), "first screen")
			Sim.run(0.2)
			me:click(button("Screen" .. wish.at[2]), "second screen")
		elseif #wish.at > 2 then
			pick(sourceOf(wish.text) or "", false)
			Sim.run(0.2)
			me:click(button("Screen2"), "whole wall")
			served += 1
			break
		else
			local source = sourceOf(wish.text)
			if not source then -- a black screen: anything that is not on the air
				for _, other in Logic.sources do
					if button("Source_" .. other) and not onAir(other) and not cableOut(other) then
						source = other
					end
				end
			end
			if served == 2 and slips == 0 then
				slips += 1 -- one wrong screen on purpose, the Backup Line catches it
				pick(source :: string, false)
				me:click(button("Screen" .. wish.at[1] % (spec.columns * spec.rows) + 1), "wrong screen")
				Sim.run(0.3)
			end
			if served == 4 then -- pull the card onto the screen
				me:drag(
					me:centre(button("Source_" .. source)),
					me:centre(button("Screen" .. wish.at[1])),
					0.4
				)
			else
				pick(source :: string, served % 2 == 1)
				Sim.run(0.2)
				me:click(button("Screen" .. wish.at[1]), "screen " .. wish.at[1])
			end
		end
		served += 1
		Sim.run(0.15)
		api.check(api.client.playerGui:FindFirstChild("InHand", true) == nil, "the picture stays in the hand")
	end
	api.check(served == spec.wishes + 1, `{served} wishes served, there should be {spec.wishes + 1}`)
	api.check(api.level == 1 or most >= 2, "never two wishes at once")
end
