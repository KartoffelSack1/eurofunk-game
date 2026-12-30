--!strict
-- What phone, HUD and lift show. Run: lune run tests/shop.luau
local Departments = require("../src/shared/Departments")
local Economy = require("../src/shared/Economy")
local Game = require("../src/shared/Game")
local Places = require("../src/shared/Places")
local Projects = require("../src/shared/Projects")
local Shop = require("../src/shared/Shop")
local Types = require("../src/shared/Types")

local checks, failed = 0, 0
local function check(name: string, ok: boolean)
	checks += 1
	if not ok then
		failed += 1
		print("FAIL " .. name)
	end
end
local function with(changes: { [string]: any }): Types.State
	local state: any = table.clone(Game.new())
	for key, value in changes do
		state[key] = value
	end
	return state
end
local function find(state: Types.State, id: string): Shop.Item
	for _, item in Shop.items(state) do
		if item.id == id then
			return item
		end
	end
	error("no item " .. id)
end

-- what the cards promise is what the server does
local all: { [string]: boolean } = {}
for _, dept in Departments.list do
	all[dept.id] = true
end
local projects: { [string]: number } = {}
for _, project in Projects.list do
	projects[project.id] = 3
end
local start = with({
	step = "Done",
	chip = true,
	clockedIn = true,
	laptop = 1,
	money = 1e7,
	passed = all,
	projects = projects,
})
for _, item in Shop.items(start) do
	check(item.id .. " can be bought", item.canBuy and item.locked == nil)
	local after = Game.apply(start, { type = "BuyUpgrade", id = item.id }, 10)
	check(item.id .. " costs its price", after.money == start.money - (item.cost or 0))
	check(item.id .. " gives what the card says", find(after, item.id).now == item.next)
	check(item.id .. " texts", #item.joke > 0 and #item.joke <= 46 and #item.what <= 18)
	local exact = table.clone(start)
	exact.money = (item.cost or 0) - 1
	check(item.id .. " one euro short", not find(exact, item.id).canBuy)
end
check("laptop value", Shop.value("Laptop", 3) == "+75%")
check("script value", Shop.value("Scripts", 3) == "3 €/s")

local full: any = with({ step = "Done", laptop = Economy.MAX_LAPTOP, money = 1e9 })
full.upgrades = {}
for _, upgrade in Economy.upgrades do
	full.upgrades[upgrade.id] = upgrade.max
end
for _, item in Shop.items(full) do
	check(item.id .. " is full", item.cost == nil and item.next == nil and not item.canBuy)
end
check("nothing left to buy", Shop.affordable(full) == 0)

local story = with({ step = "HearFlurfunk", laptop = 1, money = 5000 })
check("closed during the story", find(story, "Scripts").locked ~= nil and not find(story, "Scripts").canBuy)
check("only the laptop counts", Shop.affordable(story) == 1)
check("no badge before the first laptop", Shop.affordable(with({ money = 5000 })) == 0)

-- the breakdown multiplies to the real bonus
for _, streak in { 0, 2, 9 } do
	local state = with({ step = "Done", laptop = 4, streak = streak, upgrades = { Certificates = 3 } })
	local product = 1
	for _, one in Shop.factors(state) do
		product *= one.factor
	end
	check("factors, streak " .. streak, math.abs(product - Game.bonus(state, nil)) < 1e-9)
end
check(
	"times",
	Shop.times(1.75) == "x1.75"
		and Shop.times(2) == "x2"
		and Shop.times(1.5) == "x1.5"
		and Shop.times(10) == "x10"
)

-- clocking out pays what the phone says
local evening =
	with({ step = "Done", chip = true, clockedIn = true, minutes = 900, dayEarned = 345, money = 0 })
local home = Game.apply(evening, { type = "ClockOut" }, 10)
check("day bonus", home.money == Shop.dayBonus(evening))

-- lift
local function goals(state: Types.State): (number, number)
	local goal, here = 0, 0
	for _, floor in Shop.floors(state) do
		goal += if floor.goal then 1 else 0
		here += if floor.here then 1 else 0
		check("open or a reason", floor.open == (floor.reason == nil))
		check("open like the server", floor.open == Places.isOpen(state, floor.place.id))
	end
	return goal, here
end
check("all floors", #Shop.floors(start) == #Places.list)
for _, state in { story, start, with({ step = "Done" }), full } do
	local goal, here = goals(state)
	check("one goal, one place", goal == 1 and here == 1)
end
check("goal of a new day", Shop.goalPlace(with({ step = "Done" })) == "EF1")
check("the big office at the end", Shop.goalPlace(start) == "EF1Top")
local lehrling = with({ step = "Done", chip = true, clockedIn = true, laptop = 1 })
check("goal at work", Shop.goalPlace(lehrling) == (Departments.current(lehrling) :: any).place)

-- career and company
local ladder = Shop.ladder(start)
check("the ladder ends at CEO", #ladder == 5 and ladder[5].here and ladder[4].done and not ladder[5].done)
check("a beginner stands at the bottom", Shop.ladder(Game.new())[1].here)
local beginner = table.clone(start)
beginner.projects, beginner.passed = {}, table.clone(all)
beginner.passed.Board = nil
for i, folder in Shop.folders(beginner) do
	check(
		"only the final exam is open",
		(folder.state == "new") == (i == 1) and (folder.reason == nil) == (i == 1)
	)
end
for _, folder in Shop.folders(start) do
	check("all projects are done", folder.state == "done" and folder.stars == 3)
end
local firm = table.clone(start)
firm.upgrades, firm.sites, firm.legacy, firm.boostUntil = { Scripts = 10, Teams = 2, Academy = 3 }, 5, 40, 100
local chain, base = Shop.income(firm, 50)
check("the income chain", base == 130 and #chain == 5 and chain[2].text == "x1.75" and chain[4].text == "x3")
check("the boost is in the chain", chain[5].on and not Shop.income(firm, 200)[5].on)
check(
	"long factors",
	Shop.times(1346.2) == "x1,346" and Shop.times(123456) == "x123,456" and Shop.times(1.5) == "x1.5"
)

print(`shop: {checks - failed} of {checks} checks passed`)
if failed > 0 then
	require("@lune/process").exit(1)
end
