--!strict
--[[
Rules of World Routes. No Roblox services.
Nodes are towns and relays, node 1 is home. Lines are cables (cost kilometres of the budget, have a longest length) or
satellites (few, cost nothing, storms do not reach them). Every node holds 3 lines. A stage is done when every ordered
town has as many different ways home as it wants (ways that share no line), without the lines that a storm takes.
]]
local GlobeMap = require("../GlobeMap")
local Company = require("../Company")

type Rand = () -> number -- 0 <= n < 1
export type Node = {
	id: string,
	name: string,
	lat: number,
	lon: number,
	kind: string, -- "home", "town", "relay"
	rename: string?, -- the town council has ideas
}
export type Stage = {
	towns: { number }, -- new in this stage
	two: { [number]: boolean }, -- towns that want two ways
	budget: number, -- km for everything up to here
	sats: number, -- satellites for everything up to here
	storm: boolean,
	rename: number?, -- this town gets a new name when the stage starts
}
export type Round = {
	level: number,
	nodes: { Node },
	stages: { Stage },
	limit: number, -- longest cable, km
	satLimit: number,
	margin: number, -- budget / best known solution
}
export type Line = { a: number, b: number, km: number, sat: boolean }
export type Lines = { Line }
export type Storm = { latA: number, lonA: number, latB: number, lonB: number, radius: number }
type Avoid = (Line) -> boolean

local Logic = {}

Logic.PORTS = 3
Logic.KM = 111.2 -- per degree
Logic.STORM_RADIUS = 700
Logic.levels = {
	{ limit = 1400, satLimit = 0, sats = { 0, 0 }, sizes = { 3, 2 }, relays = 3, margin = 1.5, apart = 4.4 },
	{
		limit = 6000,
		satLimit = 13000,
		sats = { 1, 2 },
		sizes = { 4, 4 },
		relays = 4,
		margin = 1.28,
		apart = 9,
	},
	{
		limit = 6000,
		satLimit = 13000,
		sats = { 1, 2, 2 },
		sizes = { 4, 0, 1 },
		relays = 5,
		margin = 1.3,
		apart = 9,
	},
}

local function node(id: string, name: string, lat: number, lon: number, kind: string, rename: string?): Node
	return { id = id, name = name, lat = lat, lon = lon, kind = kind, rename = rename }
end
Logic.home = node("Home", "St. Johann", 47.35, 13.2, "home")

-- Places of the company, and what the town councils think about new names
local RENAMES: { [string]: string } = {
	Geysirfunk = "Smoky Bay",
	PastelDeFunk = "Not Madrid",
	Ahornfunk = "Sorry City",
	Sambafunk = "Rio, encore",
	Safarifunk = "Elephant Stop",
	Funkyo = "Kyo-to",
	Kaengufunk = "Not Austria",
	Schaffunk = "Rubber Boot",
	Pinguinfunk = "Penguin City",
	Muscat = "Sunny Side",
}
local function sites(ids: { string }): { Node }
	local list = {}
	for _, id in ids do
		local site = Company.site(id)
		if site then
			table.insert(list, node(id, site.town, site.lat, site.lon, "town", RENAMES[id]))
		end
	end
	return list
end
-- stylua: ignore
local EUROPE = sites({ "Berlin", "Maarsbergen", "Geysirfunk", "Fjordfunk", "LochFunk", "PastelDeFunk" })
for _, extra in
	{
		node("Gyros", "Athens", 37.98, 23.73, "town"),
		node("Sauna", "Helsinki", 60.17, 24.94, "town"),
		node("Cannoli", "Palermo", 38.12, 13.36, "town"),
		node("Paella", "Valencia", 39.47, -0.38, "town"),
	}
do
	table.insert(EUROPE, extra)
end
-- stylua: ignore
local WORLD = sites({ "Geysirfunk", "PastelDeFunk", "Ahornfunk", "Sambafunk", "Safarifunk", "Funkyo", "Kaengufunk", "Schaffunk", "Pinguinfunk", "Muscat" })
for _, extra in
	{
		node("Aloha", "Honolulu", 21.31, -157.86, "town", "Aloha 2"),
		node("Braai", "Cape Town", -33.92, 18.42, "town", "Town Cape"),
		node("Moose", "Anchorage", 61.22, -149.9, "town", "Moose Stop"),
	}
do
	table.insert(WORLD, extra)
end
local EUROPE_RELAYS = {
	node("Lighthouse", "Lighthouse", 45.6, -1.3, "relay"),
	node("Sheep", "Sheep Rock", 62, -6.8, "relay"),
	node("Goat", "Goat Hill", 43.2, 20.3, "relay"),
	node("Ferry", "Lost Ferry", 56.8, 19.2, "relay"),
	node("Olive", "Olive Barn", 41, 1.2, "relay"),
	node("Potato", "Potato Farm", 52.6, 22, "relay"),
}
local WORLD_RELAYS = {
	node("Coconut", "Coconut 12", 14.6, -61, "relay"),
	node("Bert", "Buoy Bert", -8, -14.4, "relay"),
	node("Tea", "Tea House", 28, 92, "relay"),
	node("Croc", "Croc Creek", -12.5, 131, "relay"),
	node("Surf", "Surf Shack", 36.5, -121.5, "relay"),
	node("Yurt", "Yurt 7", 48, 68, "relay"),
	node("Cabbage", "Cabbage Isle", -49, 70, "relay"),
}
Logic.pools = { EUROPE, WORLD, WORLD }
Logic.relayPools = { EUROPE_RELAYS, WORLD_RELAYS, WORLD_RELAYS }

-- Lines --------------------------------------------------------------------------------------

function Logic.km(a: { lat: number, lon: number }, b: { lat: number, lon: number }): number
	return math.floor(GlobeMap.angle(a.lat, a.lon, b.lat, b.lon) * Logic.KM + 0.5)
end
function Logic.used(lines: Lines): (number, number)
	local km, sats = 0, 0
	for _, line in lines do
		if line.sat then
			sats += 1
		else
			km += line.km
		end
	end
	return km, sats
end
function Logic.degree(lines: Lines, index: number): number
	local count = 0
	for _, line in lines do
		if line.a == index or line.b == index then
			count += 1
		end
	end
	return count
end
function Logic.find(lines: Lines, a: number, b: number): Line?
	for _, line in lines do
		if (line.a == a and line.b == b) or (line.a == b and line.b == a) then
			return line
		end
	end
	return nil
end

--[[ May this line be built? "ok" or why not: "same", "double", "full" (then the node), "long", "budget", "nosat", "far".
`wantSat` = the player asked for a satellite. A line that is too long for a cable takes a satellite by itself. ]]
function Logic.check(
	round: Round,
	stage: Stage,
	lines: Lines,
	a: number,
	b: number,
	wantSat: boolean
): (string, boolean, number, number?)
	local km = Logic.km(round.nodes[a], round.nodes[b])
	local used, sats = Logic.used(lines)
	local left = stage.sats - sats
	local sat = wantSat or (km > round.limit and left > 0)
	if a == b then
		return "same", sat, km, nil
	elseif Logic.find(lines, a, b) then
		return "double", sat, km, nil
	end
	for _, index in { a, b } do
		if Logic.degree(lines, index) >= Logic.PORTS then
			return "full", sat, km, index
		end
	end
	if sat then
		return if left <= 0 then "nosat" elseif km > round.satLimit then "far" else "ok", true, km, nil
	elseif km > round.limit then
		return "long", false, km, nil
	elseif used + km > stage.budget then
		return "budget", false, km, nil
	end
	return "ok", false, km, nil
end

-- How many ways home that share no line (0, 1 or 2), and the shortest way as a list of nodes.
function Logic.ways(lines: Lines, from: number, avoid: Avoid?): (number, { number })
	local flow: { [Line]: number } = {} -- 1 = used from a to b
	local first: { number } = {}
	local count = 0
	while count < 2 do
		local back: { [number]: { node: number, line: Line } } = {}
		local queue, seen = { from }, { [from] = true }
		local head = 1
		while head <= #queue and not seen[1] do
			local at = queue[head]
			head += 1
			for _, line in lines do
				if (line.a == at or line.b == at) and not (avoid and avoid(line)) then
					local way = if line.a == at then 1 else -1
					local other = if line.a == at then line.b else line.a
					if not seen[other] and (flow[line] or 0) ~= way then
						seen[other] = true
						back[other] = { node = at, line = line }
						table.insert(queue, other)
					end
				end
			end
		end
		if not seen[1] or from == 1 then
			break
		end
		count += 1
		local at = 1
		local path = { 1 }
		while at ~= from do
			local step = back[at]
			local way = if step.line.a == step.node then 1 else -1
			flow[step.line] = (flow[step.line] or 0) + way
			at = step.node
			table.insert(path, 1, at)
		end
		if count == 1 then
			first = path
		end
	end
	return count, first
end

function Logic.ordered(round: Round, stage: number): { number }
	local list = {}
	for i = 1, stage do
		for _, index in round.stages[i].towns do
			table.insert(list, index)
		end
	end
	return list
end
function Logic.wants(round: Round, stage: number, index: number): number
	for i = 1, stage do
		if round.stages[i].two[index] then
			return 2
		end
	end
	return 1
end
-- The ordered towns that do not have what they want.
function Logic.missing(round: Round, stage: number, lines: Lines, avoid: Avoid?): { number }
	local list = {}
	for _, index in Logic.ordered(round, stage) do
		-- in a storm one way is enough
		local need = if avoid then 1 else Logic.wants(round, stage, index)
		if Logic.ways(lines, index, avoid) < need then
			table.insert(list, index)
		end
	end
	return list
end

-- Solver -------------------------------------------------------------------------------------

-- The cheapest way from a town to home when old lines are free. Returns the new lines, nil = no way.
local function cheapest(
	round: Round,
	allowed: { boolean },
	lines: Lines,
	from: number,
	avoid: Avoid?,
	sats: number,
	satCost: number
): Lines?
	local count = #round.nodes
	local free = table.create(count, 0)
	local pair: { [number]: Line } = {}
	for i = 1, count do
		free[i] = if allowed[i] then Logic.PORTS - Logic.degree(lines, i) else 0
	end
	for _, line in lines do
		pair[line.a * 100 + line.b], pair[line.b * 100 + line.a] = line, line
	end
	-- state = node * 2 + (1 when a new line leads here)
	local cost: { [number]: number } = { [from * 2] = 0 }
	local back: { [number]: { state: number, line: Line? } } = {}
	local done: { [number]: boolean } = {}
	while true do
		local at, best = nil, math.huge
		for state, value in cost do
			if not done[state] and (value < best or (value == best and state < (at or math.huge))) then
				at, best = state, value
			end
		end
		if not at then
			return nil
		end
		done[at] = true
		local here, fresh = at // 2, at % 2
		if here == 1 then
			local result = {}
			local state = at
			while back[state] do
				local step = back[state]
				if step.line then
					table.insert(result, step.line)
				end
				state = step.state
			end
			local _, used = Logic.used(result)
			if used > sats then
				return if sats > 0 then cheapest(round, allowed, lines, from, avoid, 0, satCost) else nil
			end
			return result
		end
		for other = 1, count do
			if other == here or not allowed[other] then
				continue
			end
			local old = pair[here * 100 + other]
			local state, price, line = other * 2, 0, nil :: Line?
			if old then
				if avoid and avoid(old) then
					continue
				end
			else
				if free[here] < 1 + fresh or free[other] < 1 then
					continue
				end
				local km = Logic.km(round.nodes[here], round.nodes[other])
				local made: Line = { a = here, b = other, km = km, sat = false }
				local cable = km <= round.limit and not (avoid and avoid(made))
				if sats > 0 and km <= round.satLimit and (not cable or satCost < km) then
					made.sat, price = true, satCost
				elseif cable then
					price = km
				else
					continue
				end
				state, line = other * 2 + 1, made
			end
			local sum = best + price
			if not done[state] and sum < (cost[state] or math.huge) then
				cost[state] = sum
				back[state] = { state = at, line = line }
			end
		end
	end
end

--[[ Adds lines until all ordered towns of the stage have their ways. Old lines stay. nil = not found.
Returns only the new lines and their km. ]]
function Logic.extend(
	round: Round,
	stage: number,
	lines: Lines,
	avoid: Avoid?,
	sats: number,
	satCost: number,
	shift: number?
): (Lines?, number)
	local allowed = table.create(#round.nodes, false)
	allowed[1] = true
	for i, one in round.nodes do
		if one.kind == "relay" then
			allowed[i] = true
		end
	end
	local todo = Logic.ordered(round, stage)
	for _, index in todo do
		allowed[index] = true
	end
	local all, new = table.clone(lines), {}
	local left = sats
	local function add(more: Lines)
		for _, line in more do
			table.insert(all, line)
			table.insert(new, line)
			left -= if line.sat then 1 else 0
		end
	end
	local turn = shift or 0
	while #todo > 0 do
		-- the nearest town first; `shift` takes another one from time to time, to try other trees
		local best, bestKm, bestAt = nil :: Lines?, math.huge, 0
		if turn % 3 ~= 0 then
			bestAt = turn % #todo + 1
			best = cheapest(round, allowed, all, todo[bestAt], avoid, left, satCost)
		else
			for i, index in todo do
				local way = cheapest(round, allowed, all, index, avoid, left, satCost)
				if way then
					local km, used = Logic.used(way)
					km += used * satCost
					if km < bestKm then
						best, bestKm, bestAt = way, km, i
					end
				end
			end
		end
		turn = turn * 7 // 5
		if not best then
			return nil, 0
		end
		add(best)
		table.remove(todo, bestAt)
	end
	if not avoid then
		for _, index in Logic.ordered(round, stage) do
			if Logic.wants(round, stage, index) == 2 and Logic.ways(all, index) < 2 then
				local _, path = Logic.ways(all, index)
				local taken: { [Line]: boolean } = {}
				for i = 1, #path - 1 do
					local line = Logic.find(all, path[i], path[i + 1])
					if line then
						taken[line] = true
					end
				end
				local way = cheapest(round, allowed, all, index, function(line)
					return taken[line] == true
				end, left, satCost)
				if not way then
					return nil, 0
				end
				add(way)
				if Logic.ways(all, index) < 2 then
					return nil, 0
				end
			end
		end
	end
	for i = 1, #round.nodes do
		if Logic.degree(all, i) > Logic.PORTS then
			return nil, 0
		end
	end
	return new, (Logic.used(new))
end

-- The best network that we find from nothing (or from `base`).
function Logic.solve(round: Round, stage: number, avoid: Avoid?, base: Lines?): (Lines?, number)
	local best, bestKm = nil :: Lines?, math.huge
	local old = base or {}
	local _, usedSats = Logic.used(old)
	local sats = round.stages[stage].sats - usedSats
	for shift = 0, 14 do
		for _, satCost in if sats > 0 then { 100, 2500, 4500 } else { 0 } do
			local new, km = Logic.extend(round, stage, old, avoid, sats, satCost, shift)
			if new and km < bestKm then
				best, bestKm = new, km
			end
		end
	end
	return best, bestKm
end

-- Storms -------------------------------------------------------------------------------------

function Logic.stormAt(storm: Storm, share: number): (number, number)
	return GlobeMap.place(GlobeMap.between(storm.latA, storm.lonA, storm.latB, storm.lonB, share))
end
type Dots = { { x: number, y: number, z: number } }
local function dots(latA: number, lonA: number, latB: number, lonB: number, count: number): Dots
	local list: Dots = {}
	for i = 0, count do
		local x, y, z = GlobeMap.between(latA, lonA, latB, lonB, i / count)
		list[i + 1] = { x = x, y = y, z = z }
	end
	return list
end
-- When the storm touches the line first, as a share of its way; nil = never. Satellites fly above the weather.
function Logic.stormHits(round: Round, storm: Storm, line: Line): number?
	if line.sat then
		return nil
	end
	local a, b = round.nodes[line.a], round.nodes[line.b]
	local steps = math.max(math.ceil(line.km / 300), 3)
	local cable = dots(a.lat, a.lon, b.lat, b.lon, steps)
	local least = math.cos(math.rad(storm.radius / Logic.KM))
	local long = GlobeMap.angle(storm.latA, storm.lonA, storm.latB, storm.lonB) * Logic.KM
	local count = math.ceil(long / 300)
	for i, p in dots(storm.latA, storm.lonA, storm.latB, storm.lonB, count) do
		for _, q in cable do
			if p.x * q.x + p.y * q.y + p.z * q.z > least then
				return (i - 1) / count
			end
		end
	end
	return nil
end
function Logic.avoids(round: Round, storm: Storm): Avoid
	local known: { [number]: boolean } = {}
	return function(line)
		if line.sat then
			return false
		end
		local key = math.min(line.a, line.b) * 100 + math.max(line.a, line.b)
		local hit = known[key]
		if hit == nil then
			hit = Logic.stormHits(round, storm, line) ~= nil
			known[key] = hit
		end
		return hit
	end
end

--[[ A storm that hurts: it takes at least one line that a town needs, stays away from the towns, and a second way can be
built. Returns the storm, the budget (km) that is fair for it, and true when old lines have to go for that (then the
player needs more time). ]]
function Logic.brew(round: Round, stage: number, lines: Lines, rand: Rand): (Storm?, number, boolean)
	local info = round.stages[stage]
	local used, sats = Logic.used(lines)
	local weak, weakBudget, weakAgain = nil :: Storm?, info.budget, false
	local cables: Lines = {}
	for _, line in lines do
		if not line.sat then
			table.insert(cables, line)
		end
	end
	if #cables == 0 then
		return nil, info.budget, false
	end
	local towns = Logic.ordered(round, stage)
	table.insert(towns, 1)
	local tried = 0
	for try = 1, 900 do
		-- when nothing fits, smaller storms are allowed
		local size = Logic.STORM_RADIUS * (if try <= 300 then 1 elseif try <= 600 then 0.8 else 0.6)
		local line = cables[math.floor(rand() * #cables) + 1]
		local a, b = round.nodes[line.a], round.nodes[line.b]
		local x, y, z = GlobeMap.between(a.lat, a.lon, b.lat, b.lon, 0.3 + rand() * 0.4)
		-- a random direction through this point
		local ux, uy, uz = rand() - 0.5, rand() - 0.5, rand() - 0.5
		local dot = ux * x + uy * y + uz * z
		ux, uy, uz = ux - dot * x, uy - dot * y, uz - dot * z
		local far = math.sqrt(ux * ux + uy * uy + uz * uz)
		if far < 0.05 then
			continue
		end
		local function along(degrees: number): (number, number)
			local c, s = math.cos(math.rad(degrees)), math.sin(math.rad(degrees)) / far
			return GlobeMap.place(x * c + ux * s, y * c + uy * s, z * c + uz * s)
		end
		local latA, lonA = along(-(17 + rand() * 13))
		local latB, lonB = along(15 + rand() * 13)
		local storm: Storm = { latA = latA, lonA = lonA, latB = latB, lonB = lonB, radius = size }
		local ok = math.abs(latA) < 78 and math.abs(latB) < 78
		if ok then
			local path = dots(latA, lonA, latB, lonB, 24)
			local least = math.cos(math.rad((storm.radius + 260) / Logic.KM))
			for _, index in towns do
				local px, py, pz = GlobeMap.direction(round.nodes[index].lat, round.nodes[index].lon)
				for _, p in path do
					if p.x * px + p.y * py + p.z * pz > least then
						ok = false
						break
					end
				end
			end
		end
		if not ok then
			continue
		end
		local avoid = Logic.avoids(round, storm)
		local lost = 0
		for _, index in Logic.ordered(round, stage) do
			if Logic.ways(lines, index) > 0 and Logic.ways(lines, index, avoid) == 0 then
				lost += 1
			end
		end
		if lost == 0 and weak then
			continue
		end
		tried += 1
		if tried > 84 then
			break
		end
		local more, km = Logic.extend(round, stage, lines, avoid, info.sats - sats, 3000)
		local need = used + km * round.margin
		local again = false
		if (not more or #more > 4) and tried > 70 then
			again = true
			-- then something old has to go: taking down is free
			more, km = Logic.solve(round, stage, avoid)
			need = km * round.margin
		end
		if not more then
			continue
		end
		local fair = math.max(info.budget, math.ceil(need / 100) * 100)
		if fair > info.budget * 1.8 then
			continue
		end
		if lost > 0 then
			return storm, fair, again
		end
		weak, weakBudget, weakAgain = storm, fair, again
	end
	return weak, weakBudget, weakAgain
end

-- Dealing ------------------------------------------------------------------------------------

local function shuffle<T>(list: { T }, rand: Rand): { T }
	local result = table.clone(list)
	for i = #result, 2, -1 do
		local j = math.floor(rand() * i) + 1
		result[i], result[j] = result[j], result[i]
	end
	return result
end

local function try(level: number, rand: Rand): Round?
	local info = Logic.levels[level]
	local nodes: { Node } = { Logic.home }
	local function fits(one: Node, apart: number): boolean
		for _, other in nodes do
			if GlobeMap.angle(one.lat, one.lon, other.lat, other.lon) < apart then
				return false
			end
		end
		return true
	end
	local total = 0
	for _, size in info.sizes do
		total += size
	end
	for _, one in shuffle(Logic.pools[level], rand) do
		if #nodes <= total and fits(one, info.apart) then
			table.insert(nodes, table.clone(one))
		end
	end
	if #nodes <= total then
		return nil
	end
	-- the first order starts near home, so that nobody has to search
	local towns = {}
	for i = 2, #nodes do
		table.insert(towns, nodes[i])
	end
	local first = info.sizes[1]
	table.sort(towns, function(a, b)
		return Logic.km(a, nodes[1]) < Logic.km(b, nodes[1])
	end)
	if level > 1 then
		-- but not only the nearest ones
		local j = first + 1 + math.floor(rand() * (total - first))
		towns[first], towns[j] = towns[j], towns[first]
	end
	for i, one in towns do
		nodes[i + 1] = one
	end
	local relays = 0
	for _, one in shuffle(Logic.relayPools[level], rand) do
		if relays < info.relays and fits(one, info.apart * 0.8) then
			relays += 1
			table.insert(nodes, table.clone(one))
		end
	end
	local round: Round = {
		level = level,
		nodes = nodes,
		stages = {},
		limit = info.limit,
		satLimit = info.satLimit,
		margin = info.margin,
	}
	local nextTown = 2
	for i, size in info.sizes do
		local stage: Stage = {
			towns = {},
			two = {},
			budget = 0,
			sats = info.sats[i],
			storm = level == 3 and i > 1,
		}
		for _ = 1, size do
			table.insert(stage.towns, nextTown)
			nextTown += 1
		end
		if level == 2 and i == 2 then
			stage.two[stage.towns[math.floor(rand() * size) + 1]] = true
		end
		if level == 3 and i == 3 then
			local names: { number } = {}
			for index = 2, first + 1 do
				if nodes[index].rename then
					table.insert(names, index)
				end
			end
			stage.rename = names[math.floor(rand() * #names) + 1]
		end
		round.stages[i] = stage
	end
	local before = 0
	for i, stage in round.stages do
		local lines, km = Logic.solve(round, i)
		if not lines then
			return nil
		end
		stage.budget = math.max(math.ceil(km * info.margin / 100) * 100, before)
		before = stage.budget
	end
	return round
end

function Logic.deal(level: number, rand: Rand): Round
	for _ = 1, 200 do
		local round = try(level, rand)
		if round then
			return round
		end
	end
	error("World Routes: no round found")
end

return Logic
