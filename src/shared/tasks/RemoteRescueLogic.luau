--!strict
-- Remote Rescue: a small light runs through the cables of a system map to broken devices. Pure module, no Roblox.
-- The map is a grid of nodes, 1 = one cell. x to the right, y up. Everything on it is invented.
export type Edge = {
	a: number,
	b: number,
	oneWay: boolean, -- only from a to b
	door: number?, -- closed until its switch was touched
}
export type Truck = { path: { number }, speed: number, phase: number } -- goes to the end and back
export type Device = { node: number, info: number, job: string } -- info = index in Logic.devices
export type Map = {
	level: number,
	cols: number,
	rows: number,
	nodes: { [number]: boolean }, -- the ones that exist
	edges: { Edge },
	next: { [number]: { { to: number, edge: number } } },
	start: number,
	devices: { Device },
	switches: { number }, -- node of the switch of door i
	relays: { number },
	trucks: { Truck },
	tether: number?, -- cells
	dark: boolean,
	speed: number, -- cells per second
}
export type Run = {
	open: { [number]: boolean },
	fixed: { [number]: boolean },
	relay: number, -- the last one, home after a crash
}
export type Light = { a: number, b: number?, edge: number?, t: number, v: number }

local Logic = {}

Logic.levels = {
	{ cols = 8, rows = 5, loops = 2, devices = 1, doors = 2, trucks = 0, ways = 0, speed = 2.9, keep = 0.35 },
	{ cols = 10, rows = 6, loops = 9, devices = 3, doors = 2, trucks = 4, ways = 2, speed = 3.3, keep = 0.3 },
	{
		cols = 11,
		rows = 6,
		loops = 8,
		devices = 3,
		doors = 1,
		trucks = 2,
		ways = 0,
		speed = 3.3,
		keep = 0.35,
	},
}
Logic.TETHER = 7
Logic.CRASH = 0.44 -- cells between the light and a truck
Logic.SAFE = 0.66 -- the solver keeps this distance

Logic.jobs = {
	restart = { need = { 2, 2, 3 } },
	plug = { need = { 1, 2, 2 } },
	wake = { need = { 1, 1, 1 } },
}
Logic.devices = {
	{ name = "Old printer", job = "restart", fault = "It prints only the letter Q." },
	{ name = "Weather mast", job = "plug", fault = "It says: 40 degrees and snow." },
	{ name = "Archive server", job = "wake", fault = "It sleeps since lunch." },
	{ name = "Coffee server", job = "restart", fault = "Only decaf. Priority one!" },
	{ name = "Big wall clock", job = "plug", fault = "It is always 9 o'clock." },
	{ name = "Lunch menu screen", job = "restart", fault = "It shows Schnitzel. For Monday!" },
	{ name = "Backup server", job = "wake", fault = "It snores in stereo." },
	{ name = "Gate controller", job = "plug", fault = "Open. Close. Open. Close." },
	{ name = "Phone box", job = "restart", fault = "It calls itself all day." },
	{ name = "Night server", job = "wake", fault = "It thinks it is still night." },
	{ name = "Test display", job = "plug", fault = "It is dark. Very modern." },
	{ name = "Label maker", job = "restart", fault = "Everything is now called Horst." },
	{ name = "Fish tank pump", job = "plug", fault = "The goldfish filed a ticket." },
	{ name = "Statistics server", job = "wake", fault = "It dreams of round numbers." },
	{ name = "Stamp machine", job = "restart", fault = "It stamps the table." },
}
Logic.places = {
	"Musterstadt",
	"Beispielhausen",
	"Kabelbach",
	"Obernetz",
	"Unternetz",
	"Serverdorf",
	"Datenfurt",
	"Modemsee",
	"Pingolding",
}
Logic.thanks = {
	"It works! You are a wizard!",
	"We touched nothing. Really. Danke!",
	"Danke! A cake is on its way.",
	"The boss smiled. First time since March.",
	"So fast! I did not even finish my Jause.",
	"Everything is green. Even the plant.",
	"Danke! We name the printer after you.",
	"You were here? I heard nothing!",
	"Perfect. Now we break something else.",
	"The whole office claps. All three of us.",
	"Merci, danke, grazie, servus!",
	"Finally coffee again. You saved lives.",
}
Logic.crashes = {
	"Data has right of way",
	"Bump! Wait for a gap",
	"That one had a delivery date",
	"Traffic! Use the side paths",
}

type Rand = () -> number
local function index(rand: Rand, count: number): number
	return math.min(math.floor(rand() * count) + 1, count)
end
local function pick(rand: Rand, list: { any }): any
	return list[index(rand, #list)]
end
local function shuffle(rand: Rand, list: { any })
	for i = #list, 2, -1 do
		local j = index(rand, i)
		list[i], list[j] = list[j], list[i]
	end
end
Logic.pick = pick

-- Geometry -----------------------------------------------------------------------------------

function Logic.place(map: Map, node: number): (number, number)
	return (node - 1) % map.cols + 1, (node - 1) // map.cols + 1
end
function Logic.far(map: Map, a: number, b: number): number
	local ax, ay = Logic.place(map, a)
	local bx, by = Logic.place(map, b)
	return math.abs(ax - bx) + math.abs(ay - by)
end
local function link(map: Map)
	map.next = {}
	for node in map.nodes do
		map.next[node] = {}
	end
	for i, edge in map.edges do
		table.insert(map.next[edge.a], { to = edge.b, edge = i })
		table.insert(map.next[edge.b], { to = edge.a, edge = i })
	end
end

function Logic.newRun(map: Map): Run
	return { open = {}, fixed = {}, relay = map.start }
end
-- May the light go through this edge from this side?
function Logic.passable(map: Map, run: Run, edge: number, from: number): boolean
	local e = map.edges[edge]
	if e.door and not run.open[e.door] then
		return false
	end
	return not e.oneWay or e.a == from
end
-- Length of the cable from `from` to every node, through open doors.
function Logic.lengths(map: Map, run: Run, from: number): { [number]: number }
	local far = { [from] = 0 }
	local queue, head = { from }, 1
	while queue[head] do
		local node = queue[head]
		head += 1
		for _, step in map.next[node] do
			local door = map.edges[step.edge].door
			if not far[step.to] and (not door or run.open[door]) then
				far[step.to] = far[node] + 1
				table.insert(queue, step.to)
			end
		end
	end
	return far
end
-- The light reaches a node. Tells what happens there and remembers it (a device only after its repair).
function Logic.touch(map: Map, run: Run, node: number): (string?, number?)
	local switch = table.find(map.switches, node)
	if switch and not run.open[switch] then
		run.open[switch] = true
		return "switch", switch
	end
	for i, device in map.devices do
		if device.node == node and not run.fixed[i] then
			return "device", i
		end
	end
	if run.relay ~= node and Logic.isRelay(map, run, node) then
		run.relay = node
		return "relay", node
	end
	return nil, nil
end
function Logic.isRelay(map: Map, run: Run, node: number): boolean
	if node == map.start or table.find(map.relays, node) then
		return true
	end
	for i, device in map.devices do
		if device.node == node and run.fixed[i] then
			return true
		end
	end
	return false
end
function Logic.done(map: Map, run: Run): boolean
	for i in map.devices do
		if not run.fixed[i] then
			return false
		end
	end
	return true
end

-- Traffic ------------------------------------------------------------------------------------

function Logic.truckAt(map: Map, truck: Truck, time: number): (number, number, number, number)
	local length = #truck.path - 1
	local s = (time * truck.speed + truck.phase) % (length * 2)
	local back = s > length
	if back then
		s = length * 2 - s
	end
	local i = math.min(math.floor(s), length - 1)
	local ax, ay = Logic.place(map, truck.path[i + 1])
	local bx, by = Logic.place(map, truck.path[i + 2])
	local k = s - i
	local way = if back then -1 else 1
	return ax + (bx - ax) * k, ay + (by - ay) * k, (bx - ax) * way, (by - ay) * way
end
function Logic.near(map: Map, x: number, y: number, time: number, reach: number): number?
	for i, truck in map.trucks do
		local tx, ty = Logic.truckAt(map, truck, time)
		if (tx - x) ^ 2 + (ty - y) ^ 2 < reach * reach then
			return i
		end
	end
	return nil
end

-- Steering -----------------------------------------------------------------------------------

function Logic.newLight(node: number): Light
	return { a = node, b = nil, edge = nil, t = 0, v = 0 }
end
function Logic.at(map: Map, light: Light): (number, number)
	local ax, ay = Logic.place(map, light.a)
	local b = light.b
	if not b then
		return ax, ay
	end
	local bx, by = Logic.place(map, b)
	return ax + (bx - ax) * light.t, ay + (by - ay) * light.t
end
-- The best way out of a node for a wish, nil when all of them point elsewhere.
local function choose(
	map: Map,
	run: Run,
	node: number,
	x: number,
	y: number,
	least: number
): (number?, number?)
	local ax, ay = Logic.place(map, node)
	local best, to, edge = least, nil :: number?, nil :: number?
	for _, step in map.next[node] do
		if Logic.passable(map, run, step.edge, node) then
			local bx, by = Logic.place(map, step.to)
			local dot = (bx - ax) * x + (by - ay) * y
			if dot > best then
				best, to, edge = dot, step.to, step.edge
			end
		end
	end
	return to, edge
end
-- Moves the light for `delta` seconds. x, y = wish, any length up to 1. Calls arrive(node) at each node; when that
-- returns true the light stops there.
function Logic.steer(
	map: Map,
	run: Run,
	light: Light,
	x: number,
	y: number,
	delta: number,
	speed: number,
	arrive: (number) -> boolean
)
	local size = math.sqrt(x * x + y * y)
	if size > 0.01 then
		x, y = x / size, y / size
	end
	local left = delta
	while left > 1e-6 do
		local d = math.min(left, 1 / 60)
		left -= d
		if size <= 0.01 then
			light.v = math.max(light.v - speed * 9 * d, 0)
		end
		if not light.b then
			local to, edge = choose(map, run, light.a, x, y, 0.3)
			if not to or size <= 0.01 then
				light.v = math.max(light.v - speed * 9 * d, 0)
				continue
			end
			light.b, light.edge, light.t = to, edge, 0
		end
		local b, edge = light.b :: number, light.edge :: number
		if size > 0.01 then
			local ax, ay = Logic.place(map, light.a)
			local bx, by = Logic.place(map, b)
			local along = (bx - ax) * x + (by - ay) * y
			local turn = false
			if along < -0.3 then
				turn = true
			elseif along < 0.3 then
				-- the wish goes to the side: run to the end that has a way there, the near one first
				local ahead = choose(map, run, b, x, y, 0.5) ~= nil
				local behind = choose(map, run, light.a, x, y, 0.5) ~= nil
				if behind and (not ahead or light.t < 0.5) then
					turn = true
				elseif not ahead then
					light.v = math.max(light.v - speed * 9 * d, 0)
					light.t = math.min(light.t + light.v * d, 0.999)
					continue
				end
			end
			if turn and not map.edges[edge].oneWay then
				light.a, light.b, light.t = b, light.a, 1 - light.t
				light.v *= 0.25
			end
			light.v = math.min(light.v + speed * 7 * d, speed)
		end
		light.t += light.v * d
		if light.t >= 1 then
			local node = light.b :: number
			local over = light.t - 1
			light.a, light.b, light.edge, light.t = node, nil, nil, 0
			if arrive(node) then
				light.v = 0
				return
			end
			local to, nextEdge = choose(map, run, node, x, y, 0.3)
			if to and size > 0.01 then
				light.b, light.edge, light.t = to, nextEdge, math.min(over, 0.5)
			end
		end
	end
end

-- Solver -------------------------------------------------------------------------------------

-- A safe way through the traffic to the first of `goals`: nodes one step after the other (the same node = wait).
function Logic.leg(
	map: Map,
	run: Run,
	from: number,
	time: number,
	goals: { [number]: boolean },
	safe: number?
): { number }?
	local step = 1.06 / map.speed
	local lengths = if map.tether then Logic.lengths(map, run, run.relay) else nil
	local before: { { [number]: number } } = {}
	local now: { [number]: boolean } = { [from] = true }
	for k = 1, 90 do
		local came: { [number]: number } = {}
		local at = time + (k - 1) * step
		local any = false
		for node in now do
			local x, y = Logic.place(map, node)
			local function try(to: number)
				if came[to] then
					return
				end
				local tx, ty = Logic.place(map, to)
				for i = 1, 5 do
					local f = i / 5
					if
						Logic.near(map, x + (tx - x) * f, y + (ty - y) * f, at + f * step, safe or Logic.SAFE)
					then
						return
					end
				end
				came[to] = node
				any = true
			end
			for _, way in map.next[node] do
				if
					Logic.passable(map, run, way.edge, node)
					and (not lengths or (lengths[way.to] or 99) <= (map.tether :: number))
				then
					try(way.to)
				end
			end
			if #map.trucks > 0 then
				try(node)
			end
		end
		if not any then
			return nil
		end
		before[k] = came
		local fresh = false
		for node in came do
			if goals[node] then
				local path = { node }
				for back = k, 2, -1 do
					table.insert(path, 1, before[back][path[1]])
				end
				return path
			end
			fresh = fresh or not now[node]
		end
		now = {}
		for node in came do
			now[node] = true
		end
		if not fresh and #map.trucks == 0 then
			local known = 0
			for _ in now do
				known += 1
			end
			if k > known + 2 then
				return nil
			end
		end
	end
	return nil
end
-- The next thing to do and the way there. On a short tether that can be a relay on the way.
function Logic.plan(map: Map, run: Run, from: number, time: number, safe: number?): { number }?
	local goals = {}
	for i, node in map.switches do
		if not run.open[i] then
			goals[node] = true
		end
	end
	for i, device in map.devices do
		if not run.fixed[i] then
			goals[device.node] = true
		end
	end
	local tether = map.tether
	if not tether then
		return Logic.leg(map, run, from, time, goals, safe)
	end
	-- from relay to relay until one of the goals is close enough
	local relays = table.clone(map.relays)
	table.insert(relays, map.start)
	for i, device in map.devices do
		if run.fixed[i] then
			table.insert(relays, device.node)
		end
	end
	local first: { [number]: number } = { [run.relay] = 0 }
	local queue, head = { run.relay }, 1
	while queue[head] do
		local relay = queue[head]
		head += 1
		local far = Logic.lengths(map, run, relay)
		local near, any = {}, false
		for node in goals do
			if (far[node] or 99) <= tether then
				near[node] = true
				any = true
			end
		end
		if any then
			return Logic.leg(
				map,
				run,
				from,
				time,
				if first[relay] == 0 then near else { [first[relay]] = true },
				safe
			)
		end
		for _, node in relays do
			if not first[node] and (far[node] or 99) <= tether then
				first[node] = if first[relay] == 0 then node else first[relay]
				table.insert(queue, node)
			end
		end
	end
	return nil
end
-- Plays the whole map with the solver. Returns the number of steps, nil when it gets stuck.
function Logic.solve(map: Map, time: number): number?
	local run = Logic.newRun(map)
	local node, steps = map.start, 0
	for _ = 1, 40 do
		if Logic.done(map, run) then
			return steps
		end
		local path = Logic.plan(map, run, node, time)
		if not path then
			return nil
		end
		steps += #path
		time += #path * 1.06 / map.speed
		for _, at in path do
			node = at
			local what, which = Logic.touch(map, run, at)
			if what == "device" then
				run.fixed[which :: number] = true
				run.relay = at
				time += 4
			end
		end
	end
	return nil
end
-- With one way streets: wherever the light can come, everything that is left can still be reached (no traffic here).
function Logic.noTrap(map: Map): boolean
	local doors = #map.switches
	local function key(node: number, mask: number): number
		return node * 16 + mask
	end
	local function walk(node: number, mask: number, visit: ((number, number) -> ())?): { [number]: boolean }
		local seen = { [key(node, mask)] = true }
		local nodes = { [node] = true }
		local queue = { { node, mask } }
		while #queue > 0 do
			local at = table.remove(queue) :: { number }
			if visit then
				visit(at[1], at[2])
			end
			for _, step in map.next[at[1]] do
				local e = map.edges[step.edge]
				local open = not e.door or bit32.btest(at[2], bit32.lshift(1, e.door - 1))
				if open and (not e.oneWay or e.a == at[1]) then
					local now = at[2]
					local switch = table.find(map.switches, step.to)
					if switch then
						now = bit32.bor(now, bit32.lshift(1, switch - 1))
					end
					if not seen[key(step.to, now)] then
						seen[key(step.to, now)] = true
						nodes[step.to] = true
						table.insert(queue, { step.to, now })
					end
				end
			end
		end
		return nodes
	end
	local good = true
	walk(map.start, 0, function(node, mask)
		if not good then
			return
		end
		local nodes = walk(node, mask)
		for _, device in map.devices do
			good = good and nodes[device.node] == true
		end
		for i = 1, doors do
			if not bit32.btest(mask, bit32.lshift(1, i - 1)) then
				good = good and nodes[map.switches[i]] == true
			end
		end
	end)
	return good
end

-- Building a map -----------------------------------------------------------------------------

local function grow(info: any, rand: Rand): Map
	local cols, rows = info.cols, info.rows
	local map: Map = {
		level = 0,
		cols = cols,
		rows = rows,
		nodes = {},
		edges = {},
		next = {},
		start = 0,
		devices = {},
		switches = {},
		relays = {},
		trucks = {},
		tether = nil,
		dark = false,
		speed = info.speed,
	}
	map.start = (index(rand, rows - 2)) * cols + 1
	-- a maze that covers the grid
	local have: { [number]: boolean } = {}
	local function near(node: number): { number }
		local x, y = Logic.place(map, node)
		local list = {}
		if x > 1 then
			table.insert(list, node - 1)
		end
		if x < cols then
			table.insert(list, node + 1)
		end
		if y > 1 then
			table.insert(list, node - cols)
		end
		if y < rows then
			table.insert(list, node + cols)
		end
		return list
	end
	local function join(a: number, b: number)
		have[math.min(a, b) * 1000 + math.max(a, b)] = true
		table.insert(map.edges, { a = a, b = b, oneWay = false, door = nil })
	end
	local stack = { map.start }
	map.nodes[map.start] = true
	while #stack > 0 do
		local node = stack[#stack]
		local free = {}
		for _, to in near(node) do
			if not map.nodes[to] then
				table.insert(free, to)
			end
		end
		if #free == 0 then
			table.remove(stack)
		else
			local to = pick(rand, free)
			map.nodes[to] = true
			join(node, to)
			-- now and then the maze goes on somewhere else, so it gets more branches
			table.insert(stack, if rand() < 0.75 then #stack + 1 else index(rand, #stack), to)
		end
	end
	for _ = 1, info.loops do
		for _ = 1, 30 do
			local a = index(rand, cols * rows)
			local b = pick(rand, near(a))
			if a ~= map.start and b ~= map.start and not have[math.min(a, b) * 1000 + math.max(a, b)] then
				join(a, b)
				break
			end
		end
	end
	link(map)
	return map
end
local function cut(map: Map, node: number)
	map.nodes[node] = nil
	for i = #map.edges, 1, -1 do
		if map.edges[i].a == node or map.edges[i].b == node then
			table.remove(map.edges, i)
		end
	end
	link(map)
end

local function try(level: number, rand: Rand): Map?
	local info = Logic.levels[level]
	local map = grow(info, rand)
	map.level = level
	local run = Logic.newRun(map)
	local special: { [number]: boolean } = { [map.start] = true }

	-- devices: far from the start and from each other, at the end of a cable if possible
	local spots = {}
	for node in map.nodes do
		local x = Logic.place(map, node)
		if x >= (if level == 1 then info.cols - 1 else math.floor(info.cols * 0.42)) then
			table.insert(spots, node)
		end
	end
	table.sort(spots)
	shuffle(rand, spots)
	table.sort(spots, function(a, b)
		local na, nb = math.min(#map.next[a], 3), math.min(#map.next[b], 3)
		return na < nb
	end)
	local infos = {}
	for i in Logic.devices do
		table.insert(infos, i)
	end
	shuffle(rand, infos)
	local jobs: { [string]: boolean } = {}
	for _, node in spots do
		if #map.devices == info.devices then
			break
		end
		local free = true
		for _, device in map.devices do
			free = free and Logic.far(map, device.node, node) >= 4
		end
		if free then
			for _, i in infos do
				local job = Logic.devices[i].job
				if not jobs[job] then
					jobs[job] = true
					table.insert(map.devices, { node = node, info = i, job = job })
					break
				end
			end
			special[node] = true
		end
	end
	if #map.devices < info.devices then
		return nil
	end

	-- thin out: most dead ends without a purpose go away
	for _ = 1, 12 do
		local ends = {}
		for node, ways in map.next do
			if #ways == 1 and not special[node] then
				table.insert(ends, node)
			end
		end
		table.sort(ends)
		for _, node in ends do
			if rand() > info.keep then
				cut(map, node)
			end
		end
	end

	-- doors on cables without a way around, their switches on the near side
	for number = 1, info.doors do
		local all = Logic.lengths(map, run, map.start)
		local total = 0
		for _ in all do
			total += 1
		end
		local choices: { { edge: number, reach: { [number]: number } } } = {}
		for i, edge in map.edges do
			if not edge.door and edge.a ~= map.start and edge.b ~= map.start then
				edge.door = number
				local reach = Logic.lengths(map, run, map.start)
				edge.door = nil
				local count = 0
				for _ in reach do
					count += 1
				end
				local hides = false
				for _, device in map.devices do
					hides = hides or reach[device.node] == nil
				end
				if hides and count >= 6 and count < total then
					table.insert(choices, { edge = i, reach = reach })
				end
			end
		end
		if #choices == 0 then
			return nil
		end
		local choice = choices[index(rand, #choices)]
		local edge = map.edges[choice.edge]
		local places: { { node: number, worth: number } } = {}
		for node, far in choice.reach do
			if not special[node] and far >= 3 and node ~= edge.a and node ~= edge.b then
				-- dead ends make the best places for a switch
				table.insert(
					places,
					{ node = node, worth = (if #map.next[node] == 1 then 10 else 0) + rand() * 4 }
				)
			end
		end
		if #places == 0 then
			return nil
		end
		table.sort(places, function(a: { node: number, worth: number }, b: { node: number, worth: number })
			return a.worth > b.worth
		end)
		edge.door = number
		map.switches[number] = places[1].node
		special[places[1].node] = true
	end

	-- one way streets on cables that have a way around
	for _ = 1, info.ways do
		local choices = {}
		for i, edge in map.edges do
			if not edge.door and not edge.oneWay and not special[edge.a] and not special[edge.b] then
				table.insert(choices, i)
			end
		end
		shuffle(rand, choices)
		local found = false
		for n = 1, math.min(#choices, 14) do
			local edge = map.edges[choices[n]]
			if rand() < 0.5 then
				edge.a, edge.b = edge.b, edge.a
			end
			edge.oneWay = true
			if Logic.noTrap(map) then
				found = true
				break
			end
			edge.oneWay = false
		end
		if not found then
			return nil
		end
	end
	link(map)

	-- relays along the ways to the devices
	if level > 1 then
		local gap = if level == 3 then 5 else 6
		run.open = { true, true, true }
		for _, device in map.devices do
			local far = Logic.lengths(map, run, device.node)
			local node, since = map.start, 0
			while node ~= device.node do
				local on = node
				for _, step in map.next[node] do
					if (far[step.to] or 99) < far[on] then
						on = step.to
					end
				end
				node = on
				since += 1
				if table.find(map.relays, node) then
					since = 0
				elseif since >= gap and not special[node] and far[node] >= 3 then
					table.insert(map.relays, node)
					special[node] = true
					since = 0
				end
			end
		end
		if #map.relays == 0 then
			return nil
		end
		run.open = {}
	end
	if level == 3 then
		map.tether, map.dark = Logic.TETHER, true
	end

	-- traffic never touches a place where the light may rest
	local busy: { [number]: boolean } = {}
	for _ = 1, info.trucks do
		local best: { number }? = nil
		for _ = 1, 25 do
			local nodes = {}
			for node in map.nodes do
				table.insert(nodes, node)
			end
			table.sort(nodes)
			local node = pick(rand, nodes)
			local path, on = {}, {}
			while #path < 5 and not special[node] and not busy[node] and not on[node] do
				on[node] = true
				table.insert(path, node)
				local ways = {}
				for _, step in map.next[node] do
					local e = map.edges[step.edge]
					if
						not on[step.to]
						and not special[step.to]
						and not busy[step.to]
						and not e.door
						and not e.oneWay
					then
						table.insert(ways, step.to)
					end
				end
				if #ways == 0 then
					break
				end
				node = pick(rand, ways)
			end
			if #path >= 3 and (not best or #path > #best) then
				best = path
			end
		end
		if best then
			for _, node in best do
				busy[node] = true
			end
			table.insert(map.trucks, {
				path = best,
				speed = 1 + rand() * 0.5,
				phase = rand() * 2 * (#best - 1),
			})
		end
	end
	if #map.trucks < info.trucks - 1 then
		return nil
	end

	-- long enough to be a round, and possible at any moment
	local steps = Logic.solve(map, 0)
	local least = ({ 21, 30, 30 })[level]
	local most = ({ 34, 80, 80 })[level]
	if not steps or steps < least or steps > most then
		return nil
	end
	for _, time in { 1.7, 4.1, 9.3 } do
		if #map.trucks > 0 and not Logic.solve(map, time) then
			return nil
		end
	end
	return map
end

function Logic.deal(level: number, rand: Rand): Map
	while true do
		local map = try(level, rand)
		if map then
			return map
		end
	end
end

-- Repairs ------------------------------------------------------------------------------------

-- restart: hold, the needle runs from 0 to 1, let go in the green
Logic.CHARGE = 1.25 -- seconds
function Logic.zone(rand: Rand): (number, number)
	local from = 0.45 + rand() * 0.27
	return from, from + 0.2
end
function Logic.needle(held: number): number
	return math.min(held / Logic.CHARGE, 1.05) ^ 1.25
end
-- plug: it swings, press while it is in front of the socket
function Logic.swing(time: number, level: number): number
	return math.sin(time * (2.1 + level * 0.35))
end
Logic.PLUG = 0.24
-- wake: every knock counts, but the server falls asleep again
Logic.KNOCK, Logic.DOZE = 0.17, 0.32
function Logic.wake(awake: number, delta: number): number
	return math.max(awake - Logic.DOZE * delta, 0)
end

return Logic
