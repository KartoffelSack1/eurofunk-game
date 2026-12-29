--!strict
--[[
Rules of Server Tetris: virtual machines (blocks of 1 to 5 cells) that have to fit into the slots of the hosts.
Pure module. x goes to the right and y goes down, both start at 0. A turn is a quarter to the right.
The dealer cuts the blocks out of full hosts, so there is always a solution (round.solution).
Level 3: all blocks fit onto two of the three equal hosts, so any one of them may fail.
]]
export type Cell = { number } -- x, y
export type Machine = { name: string, short: string, kind: string, line: string }
export type Spot = { host: number, x: number, y: number, turn: number }
export type Block = {
	id: number,
	cells: { Cell }, -- at turn 0
	turn: number, -- 0..3
	machine: Machine,
	twin: number?, -- block id; the two must be on different hosts
	heavy: boolean, -- only on the host with the badge
	host: number?, -- nil = waits on the belt
	x: number,
	y: number,
}
export type Host = {
	cols: number,
	rows: number,
	taken: number, -- bits of slots that are not for us
	badge: boolean,
	dead: boolean,
	name: string,
}
export type Round = { level: number, hosts: { Host }, blocks: { Block }, solution: { Spot } }
export type Level = {
	hosts: { { cols: number, rows: number, taken: { number }, badge: boolean? } }, -- taken: from, to
	from: number, -- blocks
	to: number,
	free: { number }, -- empty slots when everything is placed: from, to
	twins: boolean,
	heavy: boolean,
	failover: number?, -- seconds
}

local Logic = {}

Logic.levels = {
	{
		hosts = { { cols = 4, rows = 4, taken = { 0, 0 } }, { cols = 4, rows = 4, taken = { 0, 0 } } },
		from = 7,
		to = 8,
		free = { 2, 3 },
		twins = false,
		heavy = false,
	},
	{
		hosts = {
			{ cols = 4, rows = 4, taken = { 0, 2 } },
			{ cols = 5, rows = 4, taken = { 0, 1 }, badge = true },
			{ cols = 4, rows = 4, taken = { 0, 2 } },
		},
		from = 10,
		to = 12,
		free = { 4, 5 },
		twins = true,
		heavy = true,
	},
	{
		hosts = {
			{ cols = 5, rows = 4, taken = { 0, 0 } },
			{ cols = 5, rows = 4, taken = { 0, 0 } },
			{ cols = 5, rows = 4, taken = { 0, 0 } },
		},
		from = 8,
		to = 10,
		free = { 5, 6 },
		twins = false,
		heavy = false,
		failover = 50,
	},
} :: { Level }

Logic.hostNames = { "Strudel", "Knödel", "Brezn", "Radler", "Schnitzel", "Kipferl", "Topfen", "Gulasch" }

local function machine(name: string, short: string, kind: string, line: string): Machine
	return { name = name, short = short, kind = kind, line = line }
end
Logic.machines = {
	machine("Mail", "Mail", "office", "14 000 unread. None of them for you."),
	machine("Intranet from 2011", "Intranet", "office", "Best viewed in a browser that is gone."),
	machine("Calendar", "Calendar", "office", "It could have been a mail."),
	machine("Printer queue", "Printer", "office", "One page is stuck since Tuesday."),
	machine("Meeting rooms", "Meetings", "office", "Everything is booked. Every room is empty."),
	machine("Phone book", "Phones", "office", "Sorted by first name. Nobody knows why."),
	machine("Backup", "Backup", "data", "Please do not ask when it was tested."),
	machine("Backup of the backup", "Backup 2", "data", "Trust is good. This is better."),
	machine("Photos summer party", "Photos", "data", "4000 pictures of the same grill."),
	machine("Old archive", "Archive", "data", "It smells like paper. How?"),
	machine("Files on drive X", "Drive X", "data", "There is no other drive X. There is."),
	machine("Statistics", "Numbers", "data", "87 percent of them are made up."),
	machine("Test-DO-NOT-DELETE", "Test", "test", "Nobody knows what it does. Nobody dares."),
	machine("Test 2 final FINAL", "FINAL", "test", "Version 7 of the last version."),
	machine("New server (old)", "New (old)", "test", "Was new once. We all were."),
	machine("Only for five minutes", "5 minutes", "test", "Online since four years."),
	machine("Copy of copy of test", "Copy", "test", "The original is also a copy."),
	machine("Leberkaes order list", "Leberkaes", "food", "The most important system in the house."),
	machine("Coffee monitor", "Coffee", "food", "If this is down, everybody is down."),
	machine("Canteen menu", "Canteen", "food", "Friday is fish. Always was."),
	machine("Jause planner", "Jause", "food", "Uptime: 100 percent. Every day at nine."),
	machine("Fridge camera", "Fridge", "food", "Who took the yoghurt? We will know."),
	machine("Goblin private", "Goblin", "goblin", "Do not look inside. He can feel it."),
	machine("Goblin private 2", "Goblin 2", "goblin", "Private 1 was full."),
	machine("Nothing to see here", "Nothing", "goblin", "Uses 90 percent of the power."),
	machine("Goblin high scores", "Scores", "goblin", "Places 1 to 50 are the same goblin."),
	machine("Time server", "Time", "system", "Never late. Not even once."),
	machine("Monitoring", "Monitor", "system", "It watches. Who watches it?"),
	machine("Name server", "Names", "system", "It was the DNS. It is always the DNS."),
	machine("Lift music", "Lift", "system", "Two songs, twelve gigabytes."),
	machine("Update server", "Updates", "system", "Please restart. No, really."),
	machine("Office plants", "Plants", "system", "Sends a ticket when the ficus is thirsty."),
}
-- they come in pairs
Logic.twinPairs = {
	{ "Clock Tick", "Tick", "Clock Tock", "Tock", "system" },
	{ "Database Left", "Left", "Database Right", "Right", "data" },
	{ "Service Ping", "Ping", "Service Pong", "Pong", "system" },
	{ "Mail Hin", "Hin", "Mail Her", "Her", "office" },
	{ "Goblin A", "Goblin A", "Goblin B", "Goblin B", "goblin" },
}
Logic.heavyOnes = {
	machine("Map of everything", "Big map", "data", "Every road, every tree, every second cow."),
	machine("Excel sheet of doom", "Excel", "office", "One file. 900 tabs. It runs the company."),
	machine("Log files since 1993", "Log files", "data", "Somebody will read them one day."),
	machine("Cat video archive", "Cats", "test", "For test reasons. Many test reasons."),
}
local TWIN_LINE = "Twins never share a host. If one falls, the other works on."

-- Shapes -------------------------------------------------------------------------------------

function Logic.size(cells: { Cell }): (number, number)
	local w: number, h: number = 0, 0
	for _, c in cells do
		w, h = math.max(w, c[1] + 1), math.max(h, c[2] + 1)
	end
	return w :: number, h :: number
end
local function normal(cells: { Cell }): { Cell }
	local left: number, top: number = math.huge, math.huge
	for _, c in cells do
		left, top = math.min(left, c[1]), math.min(top, c[2])
	end
	local result = {}
	for i, c in cells do
		result[i] = { c[1] - (left :: number), c[2] - (top :: number) }
	end
	return result
end
-- The order of the cells stays the same.
function Logic.turned(cells: { Cell }, turns: number): { Cell }
	local now = cells
	for _ = 1, turns % 4 do
		local _, h = Logic.size(now)
		local new = {}
		for i, c in now do
			new[i] = { h - 1 - c[2], c[1] }
		end
		now = new
	end
	return now
end
function Logic.cells(block: Block): { Cell }
	return Logic.turned(block.cells, block.turn)
end
local function word(cells: { Cell }): string
	local list = {}
	for i, c in cells do
		list[i] = c[2] * 10 + c[1]
	end
	table.sort(list)
	return table.concat(list, ".")
end
-- The same word for all four turns.
function Logic.shape(cells: { Cell }): string
	local best = word(cells)
	for turn = 1, 3 do
		local other = word(Logic.turned(cells, turn))
		if other < best then
			best = other
		end
	end
	return best
end
-- Shapes that are fun to place. The strange ones with 5 cells stay at home.
local allowed: { [string]: boolean } = {}
for _, rows in
	{
		{ "#" },
		{ "##" },
		{ "###" },
		{ "##", "#." },
		{ "####" },
		{ "##", "##" },
		{ "###", ".#." },
		{ "###", "#.." },
		{ "###", "..#" },
		{ "##.", ".##" },
		{ ".##", "##." },
		{ "##", "##", "#." },
		{ "##", "##", ".#" },
		{ "####", "#..." },
		{ "####", "...#" },
		{ "###", "#..", "#.." },
		{ "####", ".#.." },
		{ "####", "..#." },
		{ "###", "#.#" },
	}
do
	local cells = {}
	for y, row in rows do
		for x = 1, #row do
			if string.sub(row, x, x) == "#" then
				table.insert(cells, { x - 1, y - 1 })
			end
		end
	end
	allowed[Logic.shape(cells)] = true
end
Logic.allowed = allowed

local function mask(host: Host, cells: { Cell }, x: number, y: number): number?
	local bits = 0
	for _, c in cells do
		local cx, cy = x + c[1], y + c[2]
		if cx < 0 or cy < 0 or cx >= host.cols or cy >= host.rows then
			return nil
		end
		bits = bit32.bor(bits, bit32.lshift(1, cy * host.cols + cx))
	end
	return bits
end

-- Playing ------------------------------------------------------------------------------------

function Logic.used(round: Round, index: number, except: Block?): number
	local host = round.hosts[index]
	local bits = host.taken
	for _, block in round.blocks do
		if block.host == index and block ~= except then
			bits = bit32.bor(bits, mask(host, Logic.cells(block), block.x, block.y) :: number)
		end
	end
	return bits
end
function Logic.fits(round: Round, block: Block, index: number, x: number, y: number): boolean
	local bits = mask(round.hosts[index], Logic.cells(block), x, y)
	return bits ~= nil and bit32.band(bits, Logic.used(round, index, block)) == 0
end
-- Why this block must not live on this host: "dead", "heavy", "twin" or nil.
function Logic.rule(round: Round, block: Block, index: number): string?
	local host = round.hosts[index]
	if host.dead then
		return "dead"
	elseif block.heavy and not host.badge then
		return "heavy"
	elseif block.twin and round.blocks[block.twin].host == index then
		return "twin"
	end
	return nil
end
-- The nearest place where the block fits. fx, fy = where its upper left corner is, in slots. Rules do not count here.
function Logic.snap(
	round: Round,
	block: Block,
	index: number,
	fx: number,
	fy: number,
	reach: number
): (number?, number?, number)
	local host = round.hosts[index]
	local w, h = Logic.size(Logic.cells(block))
	local bestX, bestY, best = nil, nil, reach
	for y = 0, host.rows - h do
		for x = 0, host.cols - w do
			local far = math.sqrt((x - fx) ^ 2 + (y - fy) ^ 2)
			if far < best and Logic.fits(round, block, index, x, y) then
				bestX, bestY, best = x, y, far
			end
		end
	end
	return bestX, bestY, best
end
-- "ok", "full" (no space), or the rule that forbids it.
function Logic.place(round: Round, block: Block, index: number, x: number, y: number): string
	if not Logic.fits(round, block, index, x, y) then
		return "full"
	end
	local rule = Logic.rule(round, block, index)
	if rule then
		return rule
	end
	block.host, block.x, block.y = index, x, y
	return "ok"
end
function Logic.take(block: Block)
	block.host = nil
end
function Logic.turn(block: Block)
	block.turn = (block.turn + 1) % 4
end
function Logic.left(round: Round): number
	local count = 0
	for _, block in round.blocks do
		if not block.host then
			count += 1
		end
	end
	return count
end
-- used and all slots of a host, without the ones that are not for us
function Logic.load(round: Round, index: number): (number, number)
	local host = round.hosts[index]
	local all = host.cols * host.rows
	local used = 0
	for bit = 0, host.cols * host.rows - 1 do
		if bit32.btest(host.taken, bit32.lshift(1, bit)) then
			all -= 1
		end
	end
	for _, block in round.blocks do
		if block.host == index then
			used += #block.cells
		end
	end
	return used, all
end
-- One host dies and its blocks are free again. Prefers a host with some work on it.
function Logic.fail(round: Round, next: () -> number): (number, { Block })
	local busy, any = {}, {}
	for index in round.hosts do
		local count = 0
		for _, block in round.blocks do
			if block.host == index then
				count += 1
			end
		end
		if count >= 1 then
			table.insert(any, index)
		end
		if count >= 2 then
			table.insert(busy, index)
		end
	end
	local list = if #busy > 0 then busy else any
	local index = list[math.min(math.floor(next() * #list) + 1, #list)]
	round.hosts[index].dead = true
	local out = {}
	for _, block in round.blocks do
		if block.host == index then
			block.host = nil
			table.insert(out, block)
		end
	end
	return index, out
end

-- Solver -------------------------------------------------------------------------------------

--[[
Places for all blocks that wait, while the placed ones stay. Goes slot by slot: a slot takes a block or stays empty,
and only so many may stay empty. Returns nil and true when it is impossible, nil and false when it gave up.
]]
function Logic.solve(round: Round, most: number, free: Block?): ({ [number]: Spot }?, boolean)
	local waiting: { Block } = {}
	local cellsLeft = 0
	for _, block in round.blocks do
		if not block.host or block == free then
			table.insert(waiting, block)
			cellsLeft += #block.cells
		end
	end
	table.sort(waiting, function(a: Block, b: Block)
		return if #a.cells == #b.cells then a.id < b.id else #a.cells > #b.cells
	end)
	local used: { number } = {}
	local open = 0
	for index, host in round.hosts do
		used[index] = Logic.used(round, index, free)
		if host.dead then
			used[index] = 2 ^ (host.cols * host.rows) - 1
		end
		for bit = 0, host.cols * host.rows - 1 do
			if not bit32.btest(used[index], bit32.lshift(1, bit)) then
				open += 1
			end
		end
	end
	-- all turns of each block, seen from its first cell
	local looks: { { { turn: number, cells: { Cell }, dx: number } } } = {}
	local shapes: { string } = {}
	for i, block in waiting do
		looks[i] = {}
		shapes[i] = Logic.shape(block.cells)
			.. (if block.heavy then "h" else "")
			.. (if block.twin then "t" .. block.id else "")
		local seen = {}
		for turn = 0, 3 do
			local cells = Logic.turned(block.cells, turn)
			if not seen[word(cells)] then
				seen[word(cells)] = true
				local dx: number = math.huge
				for _, c in cells do
					if c[2] == 0 then
						dx = math.min(dx, c[1])
					end
				end
				table.insert(looks[i], { turn = turn, cells = cells, dx = dx })
			end
		end
	end
	local freed: number? = if free then free.id else nil
	local result: { [number]: Spot } = {}
	local gone: { boolean } = {}
	local nodes = 0
	-- the host with the badge first: the heavy one has no other home
	local order = {}
	for index, host in round.hosts do
		table.insert(order, if host.badge then 1 else #order + 1, index)
	end
	local failed: { [string]: boolean } = {}
	local function go(step: number, holes: number, count: number, set: string): boolean
		if count == #waiting then
			return true
		end
		nodes += 1
		if nodes > most then
			return false
		end
		local index = order[step]
		if not index then
			return false
		end
		local host = round.hosts[index]
		local before = used[index]
		local bit = bit32.countrz(bit32.bnot(before))
		if bit >= host.cols * host.rows then
			if host.badge then
				for i, block in waiting do
					if block.heavy and not gone[i] then
						return false
					end
				end
			end
			return go(step + 1, holes, count, set)
		end
		local key = `{step}/{before}/{set}`
		if failed[key] then
			return false
		end
		local function mark(new: number): string
			local list = {}
			for i in waiting do
				if gone[i] or i == new then
					table.insert(list, i)
				end
			end
			return table.concat(list, ",")
		end
		local x, y = bit % host.cols, bit // host.cols
		local tried = {}
		for i, block in waiting do
			if gone[i] or tried[shapes[i]] then
				continue
			end
			tried[shapes[i]] = true
			if block.heavy and not host.badge then
				continue
			end
			if block.twin then
				local other = result[block.twin]
				local at = if other then other.host else round.blocks[block.twin].host
				local moves = freed == block.twin and not other
				if at == index and not moves then
					continue
				end
			end
			for _, look in looks[i] do
				local bits = mask(host, look.cells, x - look.dx, y)
				if bits and bit32.band(bits, before) == 0 then
					gone[i] = true
					used[index] = bit32.bor(before, bits)
					result[block.id] = { host = index, x = x - look.dx, y = y, turn = look.turn }
					if go(step, holes, count + 1, mark(i)) then
						return true
					end
					gone[i], result[block.id] = false, nil
					used[index] = before
				end
			end
		end
		if holes > 0 then
			used[index] = bit32.bor(before, bit32.lshift(1, bit))
			if go(step, holes - 1, count, set) then
				return true
			end
			used[index] = before
		end
		failed[key] = true
		return false
	end
	if open >= cellsLeft and go(1, open - cellsLeft, 0, "") then
		return result, true
	end
	return nil, nodes <= most
end

--[[
What to do next: a waiting block and its place, or a placed block that has to move first (no place then).
nil when nothing waits.
]]
function Logic.help(round: Round): (Block?, Spot?)
	local best: Block? = nil
	local plan = Logic.solve(round, 1500)
	for _, block in round.blocks do
		if not block.host and (not best or #block.cells > #best.cells) then
			best = block
		end
	end
	if not best or plan then
		return best, if best and plan then plan[best.id] else nil
	end
	local placed: { Block } = {}
	for _, block in round.blocks do
		if block.host then
			table.insert(placed, block)
		end
	end
	table.sort(placed, function(a: Block, b: Block)
		return if #a.cells == #b.cells then a.id < b.id else #a.cells < #b.cells
	end)
	for _, block in placed do
		if Logic.solve(round, 800, block) then
			return block, nil
		end
	end
	for i, one in placed do
		local host = one.host
		one.host = nil
		local found = false
		for k = i + 1, #placed do
			if Logic.solve(round, 300, placed[k]) then
				found = true
				break
			end
		end
		one.host = host
		if found then
			return one, nil
		end
	end
	return placed[#placed], nil
end

-- Dealing ------------------------------------------------------------------------------------

local function pick(next: () -> number, from: number, to: number): number
	return math.min(math.floor(next() * (to - from + 1)) + from, to)
end
local function shuffle<T>(next: () -> number, list: { T })
	for i = #list, 2, -1 do
		local k = pick(next, 1, i)
		list[i], list[k] = list[k], list[i]
	end
end
local SIZES = { 1, 2, 2, 3, 3, 3, 4, 4, 4, 4, 4, 5, 5 }
local TWINS = {
	{ { 0, 0 }, { 1, 0 }, { 0, 1 } },
	{ { 0, 0 }, { 1, 0 }, { 2, 0 } },
	{ { 0, 0 }, { 1, 0 }, { 2, 0 }, { 1, 1 } },
	{ { 0, 0 }, { 1, 0 }, { 2, 0 }, { 0, 1 } },
	{ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } },
}
local HEAVY = {
	{ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 }, { 0, 2 } },
	{ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, 2 } },
	{ { 0, 0 }, { 1, 0 }, { 2, 0 }, { 0, 1 }, { 2, 1 } },
}

type Piece = { host: number, x: number, y: number, cells: { Cell }, mark: string? }

local function try(info: Level, hosts: { Host }, next: () -> number): { Piece }?
	local pieces: { Piece } = {}
	local open: { { [number]: boolean } } = {}
	local pool: { { number } } = {}
	local use = {}
	for index in hosts do
		use[index] = index
	end
	if info.failover then
		-- the solution needs only two of the hosts
		table.remove(use, pick(next, 1, #use))
	end
	for _, index in use do
		local host = hosts[index]
		open[index] = {}
		for bit = 0, host.cols * host.rows - 1 do
			if not bit32.btest(host.taken, bit32.lshift(1, bit)) then
				open[index][bit] = true
				table.insert(pool, { index, bit })
			end
		end
	end
	local function set(index: number, cells: { Cell }, mark: string): boolean
		local host = hosts[index]
		local w, h = Logic.size(cells)
		for _ = 1, 12 do
			local x, y = pick(next, 0, host.cols - w), pick(next, 0, host.rows - h)
			local ok = true
			for _, c in cells do
				ok = ok and open[index][(y + c[2]) * host.cols + x + c[1]] == true
			end
			if ok then
				for _, c in cells do
					open[index][(y + c[2]) * host.cols + x + c[1]] = nil
				end
				table.insert(pieces, { host = index, x = x, y = y, cells = cells, mark = mark })
				return true
			end
		end
		return false
	end
	if info.heavy then
		for index, host in hosts do
			if host.badge then
				local cells = Logic.turned(HEAVY[pick(next, 1, #HEAVY)], pick(next, 0, 3))
				if not set(index, cells, "heavy") then
					return nil
				end
			end
		end
	end
	if info.twins then
		local cells = TWINS[pick(next, 1, #TWINS)]
		shuffle(next, use)
		for k = 1, 2 do
			if not set(use[k], Logic.turned(cells, pick(next, 0, 3)), "twin") then
				return nil
			end
		end
	end
	-- empty slots
	shuffle(next, pool)
	local most = pick(next, info.free[1], info.free[2])
	local holes = most // 2
	local empty = holes
	for _, spot in pool do
		if holes > 0 and open[spot[1]][spot[2]] then
			open[spot[1]][spot[2]] = nil
			holes -= 1
		end
	end
	-- cut the rest into blocks: always start where the fewest neighbours are left
	local ones = 0
	for _, index in use do
		local host, mine = hosts[index], open[index]
		local function around(bit: number): { number }
			local x, y = bit % host.cols, bit // host.cols
			local list = {}
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local nx, ny = x + d[1], y + d[2]
				if
					nx >= 0
					and ny >= 0
					and nx < host.cols
					and ny < host.rows
					and mine[ny * host.cols + nx]
				then
					table.insert(list, ny * host.cols + nx)
				end
			end
			return list
		end
		while true do
			local start, fewest = nil, 9
			for bit = 0, host.cols * host.rows - 1 do
				if mine[bit] and #around(bit) < fewest then
					start, fewest = bit, #around(bit)
				end
			end
			if not start then
				break
			end
			local want = SIZES[pick(next, 1, #SIZES)]
			local got = { start :: number }
			mine[start :: number] = nil
			while #got < want do
				local edge, seen = {}, {}
				for _, bit in got do
					for _, other in around(bit) do
						if not seen[other] then
							seen[other] = true
							table.insert(edge, other)
						end
					end
				end
				-- only into shapes that are fun to place
				shuffle(next, edge)
				local grown = false
				for _, new in edge do
					local cells = {}
					for i, bit in got do
						cells[i] = { bit % host.cols, bit // host.cols }
					end
					table.insert(cells, { new % host.cols, new // host.cols })
					if allowed[Logic.shape(normal(cells))] then
						mine[new] = nil
						table.insert(got, new)
						grown = true
						break
					end
				end
				if not grown then
					break
				end
			end
			local cells = {}
			local left: number, top: number = math.huge, math.huge
			for i, bit in got do
				cells[i] = { bit % host.cols, bit // host.cols }
				left, top = math.min(left, cells[i][1]), math.min(top, cells[i][2])
			end
			if #cells == 1 and (ones == 1 or empty < most) then
				empty += 1 -- lonely slots stay empty
				continue
			end
			local shape = normal(cells)
			ones += if #cells == 1 then 1 else 0
			table.insert(pieces, { host = index, x = left :: number, y = top :: number, cells = shape })
		end
	end
	if #pieces < info.from or #pieces > info.to or empty < info.free[1] or empty > info.free[2] then
		return nil
	end
	local same: { [string]: number } = {}
	for _, piece in pieces do
		local shape = Logic.shape(piece.cells)
		same[shape] = (same[shape] or 0) + 1
		if same[shape] > (if piece.mark == "twin" then 3 else 2) then
			return nil
		end
	end
	return pieces
end

function Logic.deal(level: number, next: () -> number): Round
	local info = Logic.levels[level]
	local hosts: { Host } = {}
	local names = table.clone(Logic.hostNames)
	shuffle(next, names)
	for index, plan in info.hosts do
		local taken = 0
		-- slots that are not for us sit in a corner or on the edge below, that looks tidy
		local many = pick(next, plan.taken[1], plan.taken[2])
		local left = next() < 0.5
		for k = 0, many - 1 do
			local x = if left then k else plan.cols - 1 - k
			taken = bit32.bor(taken, bit32.lshift(1, (plan.rows - 1) * plan.cols + x))
		end
		hosts[index] = {
			cols = plan.cols,
			rows = plan.rows,
			taken = taken,
			badge = plan.badge == true,
			dead = false,
			name = names[index],
		}
	end
	local pieces: { Piece }? = nil
	while not pieces do
		pieces = try(info, hosts, next)
	end
	local list = pieces :: { Piece }
	shuffle(next, list)

	local machines = table.clone(Logic.machines)
	shuffle(next, machines)
	local pair = Logic.twinPairs[pick(next, 1, #Logic.twinPairs)]
	local round: Round = { level = level, hosts = hosts, blocks = {}, solution = {} }
	local firstTwin: number? = nil
	local kinds: { [string]: number } = {}
	local function nextMachine(): Machine
		for i, one in machines do
			-- not more than three of one colour
			if (kinds[one.kind] or 0) < 3 then
				kinds[one.kind] = (kinds[one.kind] or 0) + 1
				return table.remove(machines, i) :: Machine
			end
		end
		return table.remove(machines) :: Machine
	end
	local twinCells: { Cell }? = nil
	for id, piece in list do
		local cells = piece.cells
		if piece.mark == "twin" then
			twinCells = twinCells or cells
			cells = twinCells :: { Cell } -- both twins count their turns alike
		end
		-- the solution counts from the shape of the block, so find the turn that gives this piece
		local solved = 0
		for turn = 0, 3 do
			if word(Logic.turned(cells, turn)) == word(piece.cells) then
				solved = turn
				break
			end
		end
		local who: Machine
		if piece.mark == "heavy" then
			who = Logic.heavyOnes[pick(next, 1, #Logic.heavyOnes)]
		elseif piece.mark == "twin" then
			local k = if firstTwin then 3 else 1
			who = machine(pair[k], pair[k + 1], pair[5], TWIN_LINE)
		else
			who = nextMachine()
		end
		local block: Block = {
			id = id,
			cells = cells,
			turn = pick(next, 0, 3),
			machine = who,
			twin = nil,
			heavy = piece.mark == "heavy",
			host = nil,
			x = 0,
			y = 0,
		}
		-- lying blocks look better on the belt
		local w, h = Logic.size(Logic.cells(block))
		if h > w then
			block.turn = (block.turn + 1) % 4
		end
		if piece.mark == "twin" then
			if firstTwin then
				block.twin = firstTwin
				round.blocks[firstTwin].twin = id
			else
				firstTwin = id
			end
		end
		round.blocks[id] = block
		round.solution[id] = { host = piece.host, x = piece.x, y = piece.y, turn = solved }
	end
	return round
end

return Logic
