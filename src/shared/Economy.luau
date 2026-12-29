--!strict
-- Every number about money, XP and stars.
local Economy = {}

Economy.MAX_LAPTOP = 10
Economy.MAX_DESKFIT_LEVEL = 3
Economy.DESKFIT_XP = 10
Economy.DESKFIT_MIN_SECONDS = 4
Economy.DESKFIT_MAX_MISTAKES = 20
Economy.JAUSE_COST = 15
Economy.TRIP_MONEY_PER_STAR = 100
Economy.TRIP_XP_PER_STAR = 30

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

-- A round of Leberkäsjause. Whoever has less pays what is there, so nobody gets stuck.
function Economy.jauseCost(money: number): number
	return math.min(money, Economy.JAUSE_COST)
end

return Economy
