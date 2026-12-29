--!strict
--[[
Rules and drawing maths of the server rack puzzle. No Roblox services.
A strand runs from a slot at the floor to a slot of plugs above it. Two strands cross when their order at the
floor and at the plugs differs. The one on the higher layer lies on top and holds the other one down.
Layers are a strict order, so the highest strand is always free and every tangle can be solved.
]]
local Steps = require("./Steps")
local TripLogic = require("./TripLogic")

type Random = () -> number -- 0 <= n < 1
export type Strand = { id: string, floor: number, plug: number, layer: number }
export type Point = { x: number, y: number }
export type Layout = {
	left: number, -- the rack units lie between left and right, the side channels outside
	right: number,
	unit: number, -- height of a server or the switch
	servers: number,
	serverY: number,
	switchY: number,
	panelY: number,
	panelH: number,
	jackY: number, -- centre of the jacks
	barY: number, -- cable bar below the patch panel
	rackH: number,
	tagY: number,
	tagW: number,
	tagH: number,
	floorY: number,
}

local RackLogic = {}

RackLogic.POINTS = 17 -- every drawn cable has this many points, so one shape can turn into another
RackLogic.TOUCH = 48 -- smallest height that can be grabbed
local GUTTER = 28
local LANE = 8

-- Tangle -------------------------------------------------------------------------------------

function RackLogic.crosses(a: Strand, b: Strand): boolean
	return (a.floor - b.floor) * (a.plug - b.plug) < 0
end

-- Everything that still lies on top of a strand, highest first. `gone` = already pulled out.
function RackLogic.blockers(tangle: { Strand }, gone: { [string]: boolean }, id: string): { Strand }
	local result: { Strand } = {}
	for _, strand in tangle do
		if strand.id == id then
			for _, other in tangle do
				if not gone[other.id] and other.layer > strand.layer and RackLogic.crosses(strand, other) then
					table.insert(result, other)
				end
			end
		end
	end
	table.sort(result, function(a: Strand, b: Strand)
		return a.layer > b.layer
	end)
	return result
end

function RackLogic.free(tangle: { Strand }, gone: { [string]: boolean }): { string }
	local result: { string } = {}
	for _, strand in tangle do
		if not gone[strand.id] and #RackLogic.blockers(tangle, gone, strand.id) == 0 then
			table.insert(result, strand.id)
		end
	end
	return result
end

-- A new tangle. At least two cables (when there are enough) are held down at the start.
function RackLogic.deal(ids: { string }, random: Random): { Strand }
	local count = #ids
	local numbers: { number } = {}
	for i = 1, count do
		numbers[i] = i
	end
	local function build(floors: { number }, plugs: { number }, layers: { number }): { Strand }
		local tangle: { Strand } = {}
		for i, id in ids do
			tangle[i] = { id = id, floor = floors[i], plug = plugs[i], layer = layers[i] }
		end
		return tangle
	end
	for _ = 1, 20 do
		local tangle = build(
			TripLogic.shuffled(numbers, random),
			TripLogic.shuffled(numbers, random),
			TripLogic.shuffled(numbers, random)
		)
		if count - #RackLogic.free(tangle, {}) >= math.min(2, count - 1) then
			return tangle
		end
	end
	-- mirrored: every strand crosses every other one
	local mirrored: { number } = {}
	for i = 1, count do
		mirrored[i] = count + 1 - i
	end
	return build(mirrored, numbers, TripLogic.shuffled(numbers, random))
end

-- Which cable belongs to which column of the patch panel.
function RackLogic.ports(random: Random): { string }
	return TripLogic.shuffled(Steps.cables :: { any }, random)
end

-- Layout, in design pixels of the free field -------------------------------------------------

function RackLogic.layout(width: number, height: number): Layout
	local unit = math.clamp(math.floor(height * 0.07), 18, 30)
	local servers = math.clamp(math.floor((height - 220) / 70) + 1, 1, 4)
	local panelH = math.clamp(math.floor(height * 0.16), 54, 76)
	local serverY = 3
	local switchY = serverY + servers * (unit + 2)
	local panelY = switchY + unit + 2
	local barY = panelY + panelH
	local rackH = barY + LANE * 3 + 4
	local inner = width - GUTTER * 2
	return {
		left = GUTTER,
		right = width - GUTTER,
		unit = unit,
		servers = servers,
		serverY = serverY,
		switchY = switchY,
		panelY = panelY,
		panelH = panelH,
		jackY = panelY + 24 + (panelH - 26) / 2,
		barY = barY,
		rackH = rackH,
		tagY = rackH + 14,
		tagW = math.min(inner / #Steps.cables - 4, 132),
		tagH = 32,
		floorY = height,
	}
end

-- Centre of column `index` of `count`, between the side channels.
function RackLogic.column(layout: Layout, index: number, count: number): number
	return layout.left + (index - 0.5) / count * (layout.right - layout.left)
end

-- Cable shapes -------------------------------------------------------------------------------

-- Loose cable. All strands share one curve, so two of them meet once at most, exactly as in crosses().
function RackLogic.loose(fromX: number, fromY: number, toX: number, toY: number): { Point }
	local points: { Point } = {}
	for i = 1, RackLogic.POINTS do
		local t = (i - 1) / (RackLogic.POINTS - 1)
		local s = t * t * (3 - 2 * t)
		points[i] = { x = fromX + (toX - fromX) * s, y = fromY + (toY - fromY) * t }
	end
	return points
end

-- Patched cable from floor to jack: up in the side channel, along the bar, up into the jack.
-- The column next to a side takes the outer channel and the upper lane, so tidy cables never cross.
function RackLogic.tidy(layout: Layout, column: number, count: number): { Point }
	local toLeft = column <= math.ceil(count / 2)
	local lane = if toLeft then column else count + 1 - column
	local side = if toLeft then 1 else -1
	local channel = (if toLeft then 0 else layout.right + GUTTER) + side * (lane * LANE - 2)
	local y = layout.barY + lane * LANE - 2
	local x = RackLogic.column(layout, column, count)
	local radius = 10
	local points: { Point } = { { x = channel, y = layout.floorY } }
	for i = 0, 6 do
		local angle = i / 6 * math.pi / 2
		table.insert(points, {
			x = channel + side * radius * (1 - math.cos(angle)),
			y = y + radius * (1 - math.sin(angle)),
		})
	end
	for i = 0, 6 do
		local angle = i / 6 * math.pi / 2
		table.insert(points, {
			x = x - side * radius * (1 - math.sin(angle)),
			y = y - radius * (1 - math.cos(angle)),
		})
	end
	table.insert(points, { x = x, y = (y - radius + layout.jackY) / 2 })
	table.insert(points, { x = x, y = layout.jackY })
	return points
end

function RackLogic.blend(from: { Point }, to: { Point }, t: number): { Point }
	local points: { Point } = {}
	for i, a in from do
		local b = to[i]
		points[i] = { x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t }
	end
	return points
end

-- Motion of a plug that pops out: goes from 0 to 1, and the sideways wobble fades to 0.
function RackLogic.pop(t: number): (number, number)
	local p = math.clamp(t, 0, 1)
	return 1 - (1 - p) ^ 3, math.sin(p * math.pi * 6) * 9 * (1 - p)
end

return RackLogic
