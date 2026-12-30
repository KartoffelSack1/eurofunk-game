--!strict
-- The project table on the top floor: a desk with one folder per project, the open folder at the right and the
-- rank ladder above it. Bus "OpenProjects" opens it, Start hands over to TaskHost (Bus "OpenTask").
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bus = require(script.Parent:WaitForChild("Bus"))
local FullScreen = require(script.Parent:WaitForChild("FullScreen"))
local Store = require(script.Parent:WaitForChild("Store"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Departments = require(Shared:WaitForChild("Departments"))
local Game = require(Shared:WaitForChild("Game"))
local Goals = require(Shared:WaitForChild("Goals"))
local Shop = require(Shared:WaitForChild("Shop"))

local STRINGS = {
	title = "Project table",
	hint = "Real customers. Well, real for us.",
	leave = "Leave",
	number = "No. %d",
	new = "NEW",
	done = "DONE",
	parts = "THE JOB",
	level = "Level",
	fail = "Mistakes",
	failMost = "max. %d",
	pays = "Pays",
	best = "Best",
	notYet = "none yet",
	start = "Start",
	again = "Do it again",
	exam = "Start the exam",
	clockIn = "Clock in first",
	elsewhere = "Go to the top floor first",
	busy = "One job at a time",
	small = "Small print: %s",
	locked = "Locked",
}
local LADDER_Y, LADDER_H = 90, 76
local BODY_Y = 178
local COLUMNS = 4
local LEFT_W, RIGHT_W = 776, 456

local colors = UIKit.colors
local box, text, icon = UIKit.box, FullScreen.text, FullScreen.icon
local hex = Color3.fromHex
local INK, SOFT = hex("#22272D"), hex("#5B646F")
local PAPER, PAPER_LOW = hex("#F3F1EC"), hex("#D9D5CC")
local TABS = { colors.red, hex("#2F7FD0"), hex("#7A5AD6") } -- by tier

local ProjectTable = {}

function ProjectTable.start()
	local page: FullScreen.Page
	local picked: string? = nil
	local lifts: { [string]: (up: boolean) -> () } = {}
	local drawDetail: () -> () = function() end
	local start: () -> () = function() end

	local function pick(id: string)
		if id == picked then
			return
		end
		local before = picked
		picked = id
		if before and lifts[before] then
			lifts[before](false)
		end
		lifts[id](true)
		Bus.fire("Sound", "click")
		drawDetail()
	end

	-- Desk ---------------------------------------------------------------------------------------
	local function drawDesk(at: Frame, w: number, h: number)
		local top =
			box(at, -300, -300, w + 600, h + 600, hex("#4A3527"), { to = hex("#241812"), name = "Desk" })
		local random = Random.new(11)
		for i = 0, 7 do
			local y = i * (h + 600) / 8
			local plank = box(top, 0, y, w + 600, (h + 600) / 8 - 2, colors.black, {
				t = 0.86 + random:NextNumber(0, 0.12),
			})
			for _ = 1, 5 do
				local long = random:NextNumber(200, 700)
				box(plank, random:NextNumber(0, w + 400), random:NextNumber(8, 90), long, 2, colors.black, {
					t = 0.84,
					r = 1,
				})
			end
		end
		-- somebody had a coffee here
		box(top, 300 + w - 90, 300 + h - 34, 120, 120, colors.black, {
			c = true,
			t = 1,
			rr = 0.5,
			stroke = hex("#7A5536"),
			sw = 6,
			st = 0.55,
		})
	end

	-- Ladder -------------------------------------------------------------------------------------
	local function drawLadder(at: Frame, w: number)
		local state = Store.get() :: any
		local panel = UIKit.panel({
			Name = "Ladder",
			BackgroundTransparency = 0.06,
			Position = UDim2.fromOffset(16, LADDER_Y),
			Size = UDim2.fromOffset(w - 32, LADDER_H),
			radius = 16,
			shadow = 10,
			Parent = at,
		})
		local rungs = Shop.ladder(state)
		local wide = (w - 32 - 32) / #rungs
		for i, rung in rungs do
			local x = 16 + (i - 1) * wide
			if i < #rungs then
				-- the way to the next rank fills up
				local from, long = x + 212, wide - 216
				box(panel, from, 36, long, 5, colors.line, { r = 2 })
				local share = if rung.done then 1 elseif rung.here then rung.have / rung.need else 0
				if share > 0 then
					box(
						panel,
						from,
						36,
						long * share,
						5,
						if rung.done then colors.green else colors.red,
						{ r = 2 }
					)
				end
			end
			local sign = box(
				panel,
				x + 26,
				38,
				46,
				46,
				if rung.here then colors.red elseif rung.done then hex("#1C7D50") else colors.cardSoft,
				{ c = true, rr = 0.5, stroke = if rung.here then colors.white else colors.line, sw = 2 }
			)
			icon(
				sign,
				if rung.done then "check" else rung.icon,
				23,
				23,
				22,
				if rung.here or rung.done then colors.white else colors.grey
			)
			local on = rung.here or rung.done
			text(panel, x + 58, 14, 156, 26, rung.name, if #rung.name > 14 then 18 else 21, {
				bold = true,
				color = if on then colors.white else colors.muted,
			})
			text(panel, x + 60, 39, 150, 22, if rung.done then STRINGS.done else rung.hint, 18, {
				color = if rung.done then colors.green elseif rung.here then colors.yellow else colors.grey,
				bold = rung.done,
			})
		end
	end

	-- Folders ------------------------------------------------------------------------------------
	local function drawFolder(at: Frame, folder: Shop.Folder, x: number, y: number, w: number, h: number)
		local project = folder.project
		local shut = folder.state == "locked"
		local button = Instance.new("TextButton")
		button.Name = project.id
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundTransparency = 1
		button.Position = UDim2.fromOffset(x, y)
		button.Size = UDim2.fromOffset(w, h)
		button.Parent = at
		box(button, 5, 24, w - 2, h - 20, colors.black, { t = 0.62, r = 12 }) -- shadow on the desk
		local body = box(button, 0, 0, w, h, colors.white, { t = 1, name = "Body" })
		local edge = box(body, 0, 27, w, h - 27, colors.white, { t = 1, r = 12, z = 6 })
		local ring = Instance.new("UIStroke")
		ring.Color, ring.Thickness, ring.Enabled = colors.yellow, 4, false
		ring.Parent = edge
		local tabColor = if shut then hex("#4B535E") else TABS[project.tier + 1]
		local tab = box(body, 14, 0, 74, 34, tabColor, { r = 9 })

		text(
			tab,
			0,
			0,
			74,
			25,
			string.format(STRINGS.number, folder.number),
			17,
			{ bold = true, align = "center" }
		)
		if not shut then
			-- a sheet looks out
			box(body, 94, 15, w - 104, 30, colors.white, { r = 4, to = hex("#DADDE1") })
			box(body, 102, 21, w - 124, 2, hex("#B8BEC6"))
		end
		local card = box(body, 0, 27, w, h - 27, if shut then hex("#39414B") else PAPER, {
			r = 12,
			to = if shut then hex("#262C34") else PAPER_LOW,
			z = 2,
		})
		box(card, 0, 12, 6, h - 44, tabColor, { r = 3 })
		local dark = if shut then colors.muted else INK
		local tile = box(card, 18, 14, 44, 44, if shut then colors.card else INK, { r = 12 })
		icon(
			tile,
			if shut then "lock" else project.icon,
			22,
			22,
			24,
			if shut then colors.grey else colors.white
		)
		local long = #project.customer > 20
		local size = if #project.customer > 15 then 18 else 21
		text(card, 18, 64, w - 28, if long then 44 else 26, project.customer, size, {
			bold = true,
			color = dark,
			wrap = true,
		})
		local under = if long then 108 else 90
		text(card, 18, under, w - 30, 44, project.name, 18, {
			color = if shut then colors.grey else SOFT,
			wrap = true,
			cut = true,
		})
		local foot = h - 27 - 34
		if shut then
			text(card, 72, 24, w - 80, 24, STRINGS.locked, 18, { color = colors.grey })
		elseif folder.state == "new" then
			local pill = box(card, w - 74, 20, 58, 26, colors.red, { r = 13 })
			text(pill, 0, 0, 58, 26, STRINGS.new, 18, { bold = true, align = "center" })
			text(
				card,
				18,
				foot,
				w - 30,
				26,
				UIKit.moneyShort(folder.pays),
				21,
				{ bold = true, color = hex("#17794D") }
			)
		else
			for i = 1, 3 do
				icon(
					card,
					"star",
					28 + (i - 1) * 25,
					foot + 13,
					26,
					if i <= folder.stars then hex("#E09A00") else hex("#C3BFB5")
				)
			end
			FullScreen.stamp(card, w - 50, 36, 80, 30, STRINGS.done, hex("#17794D"), -9)
		end
		local function lift(up: boolean)
			ring.Enabled = up
			UIKit.tween(
				body,
				0.18,
				{ Position = UDim2.fromOffset(0, if up then -8 else 0) },
				Enum.EasingStyle.Back
			)
		end
		lifts[project.id] = lift
		button.MouseEnter:Connect(function()
			if picked ~= project.id then
				UIKit.tween(body, 0.14, { Position = UDim2.fromOffset(0, -4) })
			end
		end)
		button.MouseLeave:Connect(function()
			if picked ~= project.id then
				UIKit.tween(body, 0.14, { Position = UDim2.fromOffset(0, 0) })
			end
		end)
		button.Activated:Connect(function()
			pick(project.id)
		end)
		if picked == project.id then
			body.Position = UDim2.fromOffset(0, -8)
			ring.Enabled = true
		end
	end

	-- The open folder ----------------------------------------------------------------------------
	local function detail(at: Frame, x: number, y: number, h: number)
		local old = at:FindFirstChild("Detail")
		if old then
			old:Destroy()
		end
		local state = Store.get()
		local folder: Shop.Folder? = nil
		for _, one in if state then Shop.folders(state) else {} do
			folder = if one.project.id == picked then one else folder
		end
		if not state or not folder then
			return
		end
		local project = folder.project
		local w = RIGHT_W
		local panel = UIKit.panel({
			Name = "Detail",
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			radius = 18,
			shade = 0.84,
			shadow = 20,
			stroke = colors.white,
			strokeAlpha = 0.88,
			Parent = at,
		})
		box(panel, 0, 22, 5, 46, TABS[project.tier + 1], { r = 2 })
		text(panel, 24, 12, w - 48, 26, project.customer, 20, { color = colors.muted, bold = true })
		text(panel, 24, 36, w - 40, 36, project.name, if #project.name > 31 then 25 else 28, { bold = true })
		local words = table.concat(project.story, " ")
		text(panel, 24, 76, w - 48, 98, words, 19, { color = colors.muted, wrap = true })

		local partsY = 180
		text(panel, 24, partsY, 200, 22, STRINGS.parts, 17, { color = colors.grey, bold = true })
		local cell = (w - 48 - 8) / 2
		for i, id in project.parts do
			local job = Departments.task(id) :: Departments.Task
			local one = box(
				panel,
				24 + (i - 1) % 2 * (cell + 8),
				partsY + 26 + (i - 1) // 2 * 52,
				cell,
				46,
				colors.cardSoft,
				{ r = 10, name = "Part" .. i }
			)
			local dot = box(one, 22, 23, 26, 26, colors.raised, { c = true, rr = 0.5 })
			text(dot, 0, 0, 26, 26, tostring(i), 18, { bold = true, align = "center" })
			text(one, 42, 3, cell - 46, 22, job.name, 19, { bold = true, cut = true })
			text(
				one,
				42,
				23,
				cell - 46,
				20,
				job.levels[project.level],
				17,
				{ color = colors.muted, cut = true }
			)
		end
		local tileY = partsY + 26 + 104 + 4
		local tiles = {
			{ STRINGS.level, tostring(project.level), colors.white },
			{ STRINGS.fail, string.format(STRINGS.failMost, project.fail), colors.white },
			{ STRINGS.pays, UIKit.moneyShort(folder.pays), colors.yellow },
			{ STRINGS.best, STRINGS.notYet, colors.grey },
		}
		local widths, tx = { 62, 98, 124, 100 }, 24
		for i, tile in tiles do
			local one = box(panel, tx, tileY, widths[i], 52, colors.ink, { r = 10 })
			text(one, 10, 4, widths[i] - 12, 20, tile[1] :: string, 17, { color = colors.grey })
			if i == 4 and folder.stars > 0 then
				for star = 1, 3 do
					icon(
						one,
						"star",
						20 + (star - 1) * 24,
						35,
						24,
						if star <= folder.stars then colors.yellow else colors.line
					)
				end
			else
				text(one, 10, 24, widths[i] - 12, 24, tile[2] :: string, if i == 4 then 18 else 20, {
					color = tile[3] :: Color3,
					bold = i < 4,
				})
			end
			tx += widths[i] + 8
		end
		text(panel, 24, h - 92, w - 48, 20, string.format(STRINGS.small, project.hazard), 16, {
			color = colors.grey,
			cut = true,
		})
		local fresh = table.clone(state)
		fresh.task = nil
		local why = Game.taskRefusal(fresh, project.id, project.level)
		local words_ = if folder.reason
			then folder.reason
			elseif why == "ClockIn" then STRINGS.clockIn
			elseif why == "Elsewhere" then STRINGS.elsewhere
			elseif why ~= nil then STRINGS.busy
			elseif folder.state == "done" then STRINGS.again
			elseif project.tier == 0 then STRINGS.exam
			else STRINGS.start
		local button = UIKit.button({
			Name = "Start",
			Position = UDim2.fromOffset(16, h - 66),
			Size = UDim2.fromOffset(w - 32, 52),
			Text = words_,
			TextSize = if why then 20 else 25,
			key = if why then nil else "E",
			radius = 14,
			Parent = panel,
		}, function()
			start()
		end)
		if why then
			UIKit.setEnabled(button, false)
		end
	end

	function start()
		local state, id = Store.get(), picked
		if not page.isOpen() or not state or not id then
			return
		end
		local fresh = table.clone(state)
		fresh.task = nil
		if Game.taskRefusal(fresh, id, 1) then
			Bus.fire("Sound", "locked")
			return
		end
		page.close()
		Bus.fire("OpenTask", id)
	end

	page = FullScreen.new("Projects", 45, {
		draw = function(w, h)
			local at = page.holder
			table.clear(lifts)
			drawDesk(at, w, h)
			UIKit.topBar(at, {
				title = STRINGS.title,
				hint = STRINGS.hint,
				leave = STRINGS.leave,
				name = "Leave",
				onLeave = function()
					page.close()
				end,
			})
			drawLadder(at, w)
			local state = Store.get()
			if not state then
				return
			end
			local folders = Shop.folders(state)
			local bodyH = h - BODY_Y - 14
			local wide = (LEFT_W - (COLUMNS - 1) * 14) / COLUMNS
			local tall = math.min((bodyH - 22) / 2 - 6, 250)
			local side = (w - 32 - LEFT_W - RIGHT_W) / 2
			for i, folder in folders do
				drawFolder(
					at,
					folder,
					16 + side / 2 + (i - 1) % COLUMNS * (wide + 14),
					BODY_Y + 14 + (i - 1) // COLUMNS * (tall + 14),
					wide,
					tall
				)
			end
			function drawDetail()
				detail(at, w - 16 - RIGHT_W - side / 2, BODY_Y, math.min(bodyH, 500))
			end
			drawDetail()
		end,
		key = function(key)
			local state = Store.get()
			local list = if state then Shop.folders(state) else {}
			local at = 0
			for i, folder in list do
				at = if folder.project.id == picked then i else at
			end
			local move = if key == Enum.KeyCode.Right or key == Enum.KeyCode.D
				then 1
				elseif key == Enum.KeyCode.Left or key == Enum.KeyCode.A then -1
				elseif key == Enum.KeyCode.Down or key == Enum.KeyCode.S then COLUMNS
				elseif key == Enum.KeyCode.Up or key == Enum.KeyCode.W then -COLUMNS
				else 0
			local folder = list[at + move]
			if move ~= 0 and folder then
				pick(folder.project.id)
			elseif key == Enum.KeyCode.E or key == Enum.KeyCode.Return then
				start()
			end
		end,
	})
	Bus.on("OpenProjects", function()
		local state = Store.get()
		if not state then
			return
		end
		local next_ = Goals.nextProject(state)
		picked = if next_ then next_.id else picked or Shop.folders(state)[1].project.id
		if page.open() then
			Bus.fire("Sound", "door")
		end
	end)
end

return ProjectTable
