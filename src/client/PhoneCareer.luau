--!strict
-- The Tasks app of the phone after the story day: today, and the way through the departments.
-- Used by Phone.luau only. Draws itself new only when something on it is different.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(script.Parent.UIKit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Departments = require(Shared:WaitForChild("Departments"))
local Economy = require(Shared:WaitForChild("Economy"))
local Places = require(Shared:WaitForChild("Places"))
local Shop = require(Shared:WaitForChild("Shop"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = {
	today = "Today",
	day = "Day %d",
	earned = "Earned",
	clockOut = "At clock-out",
	notIn = "Clock in first",
	streak = "%d perfect in a row: %s",
	place = "%s, %s",
	level = "Level %d, up to %s",
	urgent = "Urgent %s",
	exam = "Exam: %s",
	stars = "%d of %d stars",
	each = "Finish every task once",
	open = "Open! The %s is waiting.",
	meet = "Talk to the %s first.",
	next = "Next: %s",
	nextHint = "Opens after the exam.",
	later = "Next: another department",
	laterHint = "Your new desk is still in the lift.",
	all = "All exams passed",
	allHint = "Play for stars. More desks are on the way.",
}
local GAP = 8
local hex = Color3.fromHex
local colors = UIKit.colors
local box = UIKit.box

type Page = { scroll: ScrollingFrame, refresh: () -> () }

local PhoneCareer = {}

-- Everything that this page shows, as one text.
local function keyOf(state: Types.State): string
	local parts: { any } = { state.day, state.dayEarned, state.clockedIn, state.streak, state.laptop }
	table.insert(parts, state.upgrades.Certificates or 0)
	for _, dept in Departments.list do
		table.insert(parts, state.met[dept.id] == true)
		table.insert(parts, state.passed[dept.id] == true)
		for _, job in dept.tasks do
			local record = state.tasks[job.id]
			table.insert(parts, if record then record.level * 10 + record.stars else 0)
		end
	end
	for i, part in parts do
		parts[i] = tostring(part)
	end
	return table.concat(parts, " ")
end

local function label(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	text: string,
	more: any?
): TextLabel
	local props: any = {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = text,
		TextWrapped = false,
		Parent = parent,
	}
	for name, value in more or {} do
		props[name] = value
	end
	return UIKit.label(props)
end

local function right(more: any): any
	more.TextXAlignment = Enum.TextXAlignment.Right
	return more
end

local function stars(parent: Instance, edge: number, y: number, count: number)
	for i = 1, 3 do
		UIKit.icon("star", {
			Position = UDim2.fromOffset(edge - (4 - i) * 22, y),
			Size = UDim2.fromOffset(22, 22),
			color = if i <= count then colors.yellow else colors.line,
			Parent = parent,
		})
	end
end

function PhoneCareer.build(page: Page, width: number): (state: Types.State, visible: boolean) -> ()
	local rows: { Frame } = {}
	local order = 0
	local function add(name: string, height: number, color: Color3?): Frame
		order += 1
		local row = box(page.scroll, 0, 0, width, height, color or colors.raised, {
			r = 18,
			t = if color then 0 else 1,
			name = name,
		})
		row.LayoutOrder = 100 + order
		table.insert(rows, row)
		return row
	end
	-- the line through the career, with a round sign on it
	local function node(
		row: Frame,
		y: number,
		color: Color3,
		icon: string,
		paint: Color3,
		last: boolean,
		height: number
	)
		if not last then
			box(row, 25, y, 2, height - y + GAP + 24, colors.line, { z = 0 })
		end
		local sign = box(row, 26, y, 30, 30, color, {
			c = true,
			rr = 0.5,
			z = 2,
			stroke = colors.line,
			sw = 2,
		})
		UIKit.icon(icon, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(14, 14),
			color = paint,
			Parent = sign,
		})
	end

	local function drawToday(state: Types.State)
		local hot = state.streak >= 2
		local card = add("Today", if hot then 118 else 82, colors.raised)
		local third = (width - 32) / 3
		local columns: { { any } } = {
			{ STRINGS.today, string.format(STRINGS.day, state.day), colors.white },
			{ STRINGS.earned, UIKit.moneyShort(state.dayEarned), colors.yellow },
			if state.clockedIn
				then { STRINGS.clockOut, "+" .. UIKit.moneyShort(Shop.dayBonus(state)), colors.green }
				else { STRINGS.notIn, "-", colors.grey },
		}
		for i, column in columns do
			local x = 16 + (i - 1) * (third + 4)
			label(card, x, 10, third, 22, column[1], { TextColor3 = colors.muted, TextSize = 18 })
			label(card, x, 32, third, 36, column[2], { TextColor3 = column[3], TextSize = 27, bold = true })
			if i > 1 then
				box(card, x - 9, 14, 1, 52, colors.line, {})
			end
		end
		if hot then
			local strip = box(card, 8, 78, width - 16, 32, hex("#4A2A16"), { r = 12 })
			UIKit.icon("flame", {
				Position = UDim2.fromOffset(10, 7),
				Size = UDim2.fromOffset(18, 18),
				color = hex("#FF9A3D"),
				Parent = strip,
			})
			local factor = 1 + Economy.STREAK_STEP * math.min(state.streak, Economy.STREAK_MAX)
			label(
				strip,
				36,
				0,
				width - 60,
				32,
				string.format(STRINGS.streak, state.streak, Shop.times(factor)),
				{ TextSize = 19, bold = true }
			)
		end
	end

	local function drawPassed(state: Types.State, dept: Departments.Department)
		local row = add("Passed" .. dept.id, 58)
		node(row, 28, colors.green, "check", colors.ink, false, 58)
		label(row, 54, 4, width - 130, 28, dept.name, { TextSize = 22, bold = true })
		UIKit.icon("tool", {
			Position = UDim2.fromOffset(54, 34),
			Size = UDim2.fromOffset(15, 15),
			color = colors.green,
			Parent = row,
		})
		label(row, 76, 30, width - 100, 22, dept.tool.name, { TextColor3 = colors.muted, TextSize = 18 })
		local got, all = Departments.stars(state, dept.id)
		if all > 0 then
			label(row, width - 104, 14, 60, 28, `{got}/{all}`, right({ TextSize = 20, bold = true }))
			UIKit.icon("star", {
				Position = UDim2.fromOffset(width - 40, 16),
				Size = UDim2.fromOffset(24, 24),
				Parent = row,
			})
		end
	end

	local function drawCurrent(state: Types.State, dept: Departments.Department)
		local exam = dept.exam
		local met = state.met[dept.id] == true
		local top = 66
		local height = top + #dept.tasks * 64 + (if exam then 104 else 4)
		local card = add("Current", height, colors.raised)
		-- inside of the card, because the scrolling page cuts everything outside
		box(
			card,
			2,
			2,
			width - 4,
			height - 4,
			colors.red,
			{ t = 1, r = 16, stroke = colors.red, sw = 2, z = 0 }
		)
		node(card, 32, colors.red, "arrow", colors.white, true, height)
		label(card, 54, 6, width - 66, 30, dept.name, { TextSize = 24, bold = true })
		local place = Places.get(dept.place)
		label(
			card,
			54,
			34,
			width - 66,
			24,
			if not met
				then string.format(STRINGS.meet, dept.leadName)
				elseif place then string.format(STRINGS.place, place.building, place.floor)
				else dept.leadName,
			{ TextColor3 = if met then colors.muted else colors.yellow, TextSize = 19 }
		)
		local rush = Departments.rush(state)
		for i, job in dept.tasks do
			local record = state.tasks[job.id]
			local level = if record then record.level else 1
			local row =
				box(card, 8, top + (i - 1) * 64, width - 16, 58, colors.card, { r = 13, name = job.id })
			label(row, 14, 5, 200, 28, job.name, {
				TextSize = 21,
				TextColor3 = if met then colors.white else colors.muted,
				bold = true,
			})
			label(
				row,
				14,
				31,
				190,
				22,
				string.format(STRINGS.level, level, UIKit.moneyShort(Shop.pays(state, job.id, level))),
				{ TextColor3 = colors.muted, TextSize = 18 }
			)
			stars(row, width - 26, 6, if record then record.stars else 0)
			if rush == job.id then
				local tag =
					box(row, width - 16 - 10 - 104, 31, 104, 21, colors.yellow, { r = 10, name = "Urgent" })
				UIKit.icon("clock", {
					Position = UDim2.fromOffset(9, 4),
					Size = UDim2.fromOffset(13, 13),
					color = colors.ink,
					Parent = tag,
				})
				label(tag, 26, 0, 74, 21, string.format(STRINGS.urgent, Shop.times(Economy.RUSH)), {
					TextColor3 = colors.ink,
					TextSize = 17,
					bold = true,
				})
			end
		end
		if not exam then
			return
		end
		local open = met and Departments.examOpen(state, dept.id)
		local got, all = Departments.stars(state, dept.id)
		local need = math.min(Departments.EXAM_STARS, all)
		local y = top + #dept.tasks * 64
		local block = box(card, 8, y, width - 16, 96, if open then colors.redDark else colors.ink, {
			r = 13,
			name = "Exam",
			to = if open then hex("#7A0020") else nil,
		})
		label(block, 14, 6, 218, 28, string.format(STRINGS.exam, exam.name), {
			TextSize = 20,
			TextTruncate = Enum.TextTruncate.AtEnd,
			bold = true,
		})
		label(
			block,
			width - 106,
			6,
			78,
			28,
			UIKit.moneyShort(exam.pay),
			right({
				TextColor3 = colors.yellow,
				TextSize = 20,
				bold = true,
			})
		)
		-- one field for each star; the line shows how many the exam wants
		local step = (width - 16 - 28 + 4) / math.max(all, 1)
		for i = 1, all do
			box(
				block,
				14 + (i - 1) * step,
				44,
				step - 4,
				9,
				if i <= got then colors.yellow elseif i <= need then colors.line else colors.cardSoft,
				{ r = 4 }
			)
		end
		box(block, 14 + need * step - 3, 38, 2, 21, colors.white, { r = 1 })
		label(
			block,
			14,
			64,
			width - 44,
			24,
			if open
				then string.format(STRINGS.open, dept.leadName)
				elseif got >= need then STRINGS.each
				else string.format(STRINGS.stars, got, need),
			{ TextSize = 19, TextColor3 = if open then colors.white else colors.muted, bold = open }
		)
	end

	local function drawClosed(title: string, hint: string, last: boolean, icon: string)
		local row = add("Closed", 58)
		node(row, 28, colors.cardSoft, icon, colors.grey, last, 58)
		label(row, 54, 4, width - 60, 28, title, { TextColor3 = colors.muted, TextSize = 21, bold = true })
		label(row, 54, 30, width - 60, 22, hint, { TextColor3 = colors.grey, TextSize = 18 })
	end

	local drawn = ""
	return function(state, visible)
		if not visible then
			return
		end
		local key = keyOf(state)
		if key == drawn then
			return
		end
		drawn = key
		for _, row in rows do
			row:Destroy()
		end
		table.clear(rows)
		order = 0
		drawToday(state)
		local current = Departments.current(state)
		for _, dept in Departments.list do
			if Departments.isPassed(state, dept.id) then
				drawPassed(state, dept)
			elseif current and current.id == dept.id then
				drawCurrent(state, dept)
			else
				drawClosed(string.format(STRINGS.next, dept.name), STRINGS.nextHint, false, "lock")
			end
		end
		if current then
			drawClosed(STRINGS.later, STRINGS.laterHint, true, "lock")
		else
			drawClosed(STRINGS.all, STRINGS.allHint, true, "star")
		end
		page.refresh()
	end
end

return PhoneCareer
