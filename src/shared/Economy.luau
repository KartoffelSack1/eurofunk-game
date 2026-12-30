--!strict
-- Every number about money, XP and stars.
local Economy = {}

Economy.MAX_LAPTOP = 10
Economy.MAX_DESKFIT_LEVEL = 3
Economy.DESKFIT_XP = 10
Economy.DESKFIT_MIN_SECONDS = 4
Economy.DESKFIT_MAX_MISTAKES = 20
Economy.JAUSE_COST = 15
Economy.FIRST_DESKFIT_PAY = 15 -- the very first desk: enough for the laptop, and a bit for the first Jause
Economy.DAY_BONUS = 10 -- for clocking out after a day with work in it
Economy.TRIP_MONEY_PER_STAR = 100
Economy.TRIP_XP_PER_STAR = 30

-- The game clock, in minutes since midnight. It moves only when something is finished.
Economy.DAY_START = 8 * 60
Economy.EVENING = 17 * 60
Economy.DAY_END = 24 * 60 - 1 -- nobody works past midnight here
Economy.DESKFIT_MINUTES = 30
Economy.FLURFUNK_MINUTES = 15
Economy.JAUSE_MINUTES = 15
Economy.TRIP_MINUTES = 7 * 60

local DESKFIT_BASE = { 10, 20, 35 }

-- Rounded down, so money is always a whole number.
function Economy.deskFitPay(level: number, laptop: number): number
	return math.floor((DESKFIT_BASE[level] or 0) * (1 + 0.25 * laptop))
end

function Economy.deskFitStars(mistakes: number): number
	return if mistakes <= 0 then 3 elseif mistakes <= 2 then 2 else 1
end

-- Price of the next level when the player owns `level`. nil when there is no next level.
function Economy.laptopCost(level: number): number?
	if level >= Economy.MAX_LAPTOP then
		return nil
	end
	return math.floor(10 * 1.25 ^ level)
end

function Economy.tripStars(mistakes: number): number
	return if mistakes <= 1 then 3 elseif mistakes <= 4 then 2 else 1
end

function Economy.tripPay(stars: number): (number, number)
	return Economy.TRIP_MONEY_PER_STAR * stars, Economy.TRIP_XP_PER_STAR * stars
end

-- Department tasks ---------------------------------------------------------------------------

Economy.TASK_XP = 15
Economy.EXAM_XP = 100
Economy.MAX_BULK = 1000 -- levels of an upgrade in one message
Economy.MAX_TASK_MISTAKES = 50
Economy.MAX_TASK_LEVEL = 3
Economy.STREAK_STEP = 0.1 -- each perfect task in a row pays this much more
Economy.STREAK_MAX = 5
Economy.RUSH = 1.5 -- the urgent task of the day
Economy.EXAM_MINUTES = 90
Economy.DAY_SHARE = 0.1 -- of what the tasks of the day paid, on top of the day bonus

local LEVEL_PAY = { 1, 1.8, 3 }
local STAR_PAY = { 0.5, 0.75, 1 }

export type Upgrade = {
	id: string,
	name: string,
	info: string, -- what one level does
	joke: string,
	icon: string,
	cost: number,
	growth: number,
	max: number,
	each: number, -- effect of one level
	opensAt: number, -- passed departments needed
	rank: number?, -- of Departments.ranks, for the business part
}
-- The laptop is older than this list and keeps its own functions above.
Economy.upgrades = {
	{
		id = "Certificates",
		name = "Certificates",
		info = "All tasks pay +20%.",
		joke = "Paid by you. The refund is in review.",
		icon = "certificate",
		cost = 60,
		growth = 1.45,
		max = 25,
		each = 0.2,
		opensAt = 1,
	},
	{
		id = "Coffee",
		name = "Coffee machine",
		info = "You walk 5% faster.",
		joke = "Machine: very expensive. Beans: Spar.",
		icon = "cup",
		cost = 80,
		growth = 1.7,
		max = 8,
		each = 0.05,
		opensAt = 1,
	},
	{
		id = "Scripts",
		name = "Ticket scripts",
		info = "Earn 1 € every second, all by itself.",
		joke = "It works. Nobody knows why. Do not touch it.",
		icon = "code",
		cost = 400,
		growth = 1.17,
		max = 50,
		each = 1,
		opensAt = 1,
	},
	{
		id = "Contracts",
		name = "Service contracts",
		info = "Earn 8 € every second.",
		joke = "24 hours, 7 days, one very long number.",
		icon = "contract",
		cost = 5000,
		growth = 1.17,
		max = 150,
		each = 8,
		opensAt = 6,
		rank = 2,
	},
	{
		id = "Teams",
		name = "Control-room teams",
		info = "Earn 60 € every second.",
		joke = "They finish each other's cables.",
		icon = "team",
		cost = 40000,
		growth = 1.17,
		max = 140,
		each = 60,
		opensAt = 6,
		rank = 3,
	},
	{
		id = "DataCentre",
		name = "Data centre",
		info = "Earn 600 € every second.",
		joke = "Loud, cold and expensive. Like skiing.",
		icon = "server",
		cost = 250000,
		growth = 1.17,
		max = 130,
		each = 600,
		opensAt = 6,
		rank = 4,
	},
	{
		id = "Academy",
		name = "eurofunk Academy",
		info = "All income +25%.",
		joke = "The exam is easy. Finding the room is not.",
		icon = "academy",
		cost = 500000,
		growth = 3.2,
		max = 18,
		each = 0.25,
		opensAt = 6,
		rank = 4,
	},
} :: { Upgrade }

local upgradeById: { [string]: Upgrade } = {}
for _, upgrade in Economy.upgrades do
	upgradeById[upgrade.id] = upgrade
end

function Economy.upgrade(id: any): Upgrade?
	return if type(id) == "string" then upgradeById[id] else nil
end

function Economy.upgradeCost(id: string, level: number): number?
	local upgrade = upgradeById[id]
	if upgrade == nil or level >= upgrade.max then
		return nil
	end
	return math.floor(upgrade.cost * upgrade.growth ^ level)
end

function Economy.effect(id: string, levels: { [string]: number }): number
	local upgrade = upgradeById[id]
	return if upgrade then upgrade.each * (levels[id] or 0) else 0
end

-- mistakes that count -> stars
function Economy.taskStars(mistakes: number, three: number, two: number): number
	return if mistakes <= three then 3 elseif mistakes <= two then 2 else 1
end

export type Bonus = {
	laptop: number,
	certificates: number,
	tools: number,
	streak: number,
	sites: number?,
	rush: boolean,
}

function Economy.bonus(b: Bonus): number
	return (1 + 0.25 * b.laptop)
		* (1 + 0.2 * b.certificates)
		* (1 + 0.1 * b.tools)
		* (1 + Economy.STREAK_STEP * math.min(b.streak, Economy.STREAK_MAX))
		* (1 + (b.sites or 0))
		* (if b.rush then Economy.RUSH else 1)
end

function Economy.taskPay(base: number, level: number, stars: number, bonus: number): number
	return math.floor(base * (LEVEL_PAY[level] or 0) * (STAR_PAY[stars] or 0) * bonus)
end

Economy.generators = { "Scripts", "Contracts", "Teams", "DataCentre" }
-- Passive income, euros per second, before places and legacy. Screens use Game.income.
function Economy.perSecond(levels: { [string]: number }): number
	local sum = 0
	for _, id in Economy.generators do
		sum += Economy.effect(id, levels)
	end
	return sum * (1 + Economy.effect("Academy", levels))
end

function Economy.walkSpeed(levels: { [string]: number }): number
	return 16 * (1 + Economy.effect("Coffee", levels))
end

-- A round of Leberkäsjause. Whoever has less pays what is there, so nobody gets stuck.
function Economy.jauseCost(money: number): number
	return math.min(money, Economy.JAUSE_COST)
end

return Economy
