--!strict
--[[
Rules of the Wall Builder. No Roblox services.
The wall is a grid of cells, counted from the top left, 1 to cols * rows. Each panel shows one cell of the picture.
A panel is right when it hangs in its own cell with turn 0. Broken panels show a cell that a good panel shows too;
they belong into the repair crate.
]]
local Pictures = require("./WallPictures")

type Rand = () -> number -- 0 <= n < 1
export type Level = {
	cols: number,
	rows: number,
	view: { x: number, y: number, w: number, h: number }, -- the part of the canvas that the wall shows
	panel: number, -- width of a panel in meters
	turns: boolean,
	broken: number,
	peek: number?, -- the preview goes to sleep after this many seconds
}
export type Panel = {
	id: number,
	cell: number,
	turn: number, -- quarter turns to the right, 0 = upright
	broken: string?, -- "stripe" or "cast"
	state: string, -- "tray", "wall", "crate"
}
export type Round = {
	level: number,
	picture: number, -- index in WallPictures.list
	shapes: { Pictures.Shape },
	panels: { Panel }, -- in the order of the trays
	taken: { [number]: number }, -- cell -> panel id
}

local Logic = {}

Logic.levels = {
	{
		cols = 2,
		rows = 2,
		view = { x = 0, y = 0, w = 480, h = 360 },
		panel = 1.68,
		turns = false,
		broken = 0,
	},
	{
		cols = 3,
		rows = 2,
		view = { x = 0, y = 20, w = 480, h = 320 },
		panel = 1.22,
		turns = true,
		broken = 0,
	},
	{
		cols = 4,
		rows = 3,
		view = { x = 0, y = 0, w = 480, h = 360 },
		panel = 0.9,
		turns = true,
		broken = 2,
		peek = 7,
	},
} :: { Level }
Logic.SNAP = 0.42 -- how far the middle of a panel may be from the middle of a cell, in panel sizes
Logic.SNAP_GLOVES = 0.85

local function pick(random: Rand, count: number): number
	return math.clamp(math.floor(random() * count) + 1, 1, count)
end
local function shuffle(list: { any }, random: Rand)
	for i = #list, 2, -1 do
		local j = pick(random, i)
		list[i], list[j] = list[j], list[i]
	end
end

-- `avoid` = picture that was on the wall last time
function Logic.deal(level: number, random: Rand, avoid: number?): Round
	local info = Logic.levels[level]
	local count = #Pictures.list
	local picture = pick(random, count)
	if picture == avoid then
		picture = picture % count + 1
	end
	local cells = {}
	for cell = 1, info.cols * info.rows do
		cells[cell] = cell
	end
	local panels: { Panel } = {}
	for _, cell in cells do
		table.insert(panels, { id = 0, cell = cell, turn = 0, state = "tray" })
	end
	shuffle(cells, random)
	for i = 1, info.broken do
		table.insert(panels, {
			id = 0,
			cell = cells[i],
			turn = 0,
			broken = if i % 2 == 1 then "stripe" else "cast",
			state = "tray",
		})
	end
	shuffle(panels, random)
	local upright = 0
	for id, panel in panels do
		panel.id = id
		if info.turns then
			panel.turn = pick(random, 4) - 1
			-- at most every third panel is upright by luck
			if panel.turn == 0 then
				upright += 1
				if upright > #panels // 3 then
					panel.turn = pick(random, 3)
				end
			end
		end
	end
	if not info.turns then
		-- not in reading order, or there would be nothing to think about
		local same = true
		for i, panel in panels do
			same = same and panel.cell == i
		end
		if same then
			panels[1], panels[#panels] = panels[#panels], panels[1]
			panels[1].id, panels[#panels].id = 1, #panels
		end
	end
	return {
		level = level,
		picture = picture,
		shapes = Pictures.list[picture].draw(random),
		panels = panels,
		taken = {},
	}
end

-- The rectangle of the canvas that a cell shows.
function Logic.piece(level: number, cell: number): (number, number, number, number)
	local info = Logic.levels[level]
	local w, h = info.view.w / info.cols, info.view.h / info.rows
	return info.view.x + ((cell - 1) % info.cols) * w, info.view.y + ((cell - 1) // info.cols) * h, w, h
end
-- Middle of a cell in panel sizes, from the middle of the wall, x to the right, y up.
function Logic.place(level: number, cell: number): (number, number)
	local info = Logic.levels[level]
	return (cell - 1) % info.cols + 0.5 - info.cols / 2, info.rows / 2 - 0.5 - (cell - 1) // info.cols
end
-- The free cell where a panel at x, y (panel sizes) would snap, or nil.
function Logic.snap(round: Round, x: number, y: number, gloves: boolean): number?
	local info = Logic.levels[round.level]
	local best, far = nil :: number?, if gloves then Logic.SNAP_GLOVES else Logic.SNAP
	for cell = 1, info.cols * info.rows do
		if not round.taken[cell] then
			local cx, cy = Logic.place(round.level, cell)
			local distance = math.sqrt((cx - x) ^ 2 + (cy - y) ^ 2)
			if distance < far then
				best, far = cell, distance
			end
		end
	end
	return best
end

function Logic.turn(panel: Panel)
	panel.turn = (panel.turn + 1) % 4
end
-- Hang a panel into a cell. "ok" locks it; every other answer is one mistake and the panel goes back.
function Logic.hang(round: Round, panel: Panel, cell: number): "ok" | "broken" | "place" | "turn"
	if panel.broken then
		return "broken"
	elseif panel.cell ~= cell or round.taken[cell] then
		return "place"
	elseif panel.turn ~= 0 then
		return "turn"
	end
	panel.state = "wall"
	round.taken[cell] = panel.id
	return "ok"
end
function Logic.repair(panel: Panel): boolean
	if not panel.broken then
		return false
	end
	panel.state = "crate"
	return true
end
function Logic.left(round: Round): number
	local count = 0
	for _, panel in round.panels do
		if panel.state == "tray" then
			count += 1
		end
	end
	return count
end

return Logic
