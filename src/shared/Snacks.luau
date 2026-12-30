--!strict
-- Things to eat. One at a time, each lasts for some tasks. Pure data and rules; the price is `Game.snackPrice`.
local Types = require("./Types")

export type Snack = {
	id: string,
	name: string,
	short: string, -- HUD
	what: string, -- the effect in words
	tag: string, -- the effect in one word, HUD
	joke: string,
	tasks: number, -- how many finished tasks it lasts
	price: number, -- share of what the best task pays now
	pay: number?, -- factors; missing = 1
	xp: number?,
	walk: number?,
	forgives: number?, -- mistakes in each task
	rare: boolean?,
}

local Snacks = {}
Snacks.CAKE_DAYS = 5 -- the cake is there every fifth day, and when an event brings it

Snacks.list = {
	{
		id = "Semmel",
		name = "Leberkässemmel",
		short = "Semmel",
		what = "Tasks pay +25%",
		tag = "+25%",
		joke = "The only project here that is always ready on time.",
		tasks = 3,
		price = 0.2,
		pay = 1.25,
	},
	{
		id = "Coffee",
		name = "Spar coffee",
		short = "Coffee",
		what = "You walk 20% faster",
		tag = "faster",
		joke = "The machine is premium. The beans are honest.",
		tasks = 3,
		price = 0.1,
		walk = 1.2,
	},
	{
		id = "Knoedel",
		name = "Kaspressknödel",
		short = "Knödel",
		what = "Forgives one mistake",
		tag = "1 mistake",
		joke = "So much cheese that mistakes just slide off.",
		tasks = 1,
		price = 0.15,
		forgives = 1,
	},
	{
		id = "Strudel",
		name = "Apfelstrudel",
		short = "Strudel",
		what = "Double XP",
		tag = "XP x2",
		joke = "Grandma knew: you learn faster with raisins.",
		tasks = 3,
		price = 0.12,
		xp = 2,
	},
	{
		id = "Salat",
		name = "Kantine-Salat",
		short = "Salat",
		what = "Nothing. All are proud.",
		tag = "proud",
		joke = "Eleven people saw you eat it. Eleven people nodded.",
		tasks = 1,
		price = 0.1,
	},
	{
		id = "Torte",
		name = "Betriebsausflug-Torte",
		short = "Torte",
		what = "A little of everything",
		tag = "all +",
		joke = "Survived the bus ride. Nobody else can say that.",
		tasks = 3,
		price = 0.2,
		pay = 1.15,
		xp = 1.5,
		walk = 1.1,
		forgives = 1,
		rare = true,
	},
} :: { Snack }

function Snacks.get(id: any): Snack?
	for _, snack in Snacks.list do
		if snack.id == id then
			return snack
		end
	end
	return nil
end

-- What the player has in the stomach now.
function Snacks.current(state: Types.State): Snack?
	return if state.snack then Snacks.get(state.snack.id) else nil
end

function Snacks.factor(state: Types.State, key: "pay" | "xp" | "walk"): number
	local snack = Snacks.current(state)
	return if snack then (snack :: any)[key] or 1 else 1
end

function Snacks.forgives(state: Types.State): number
	local snack = Snacks.current(state)
	return if snack then snack.forgives or 0 else 0
end

-- After each finished task: the rest, and whether that was the last bite.
function Snacks.after(eaten: Types.Snack?): (Types.Snack?, boolean)
	if eaten == nil then
		return nil, false
	elseif eaten.left <= 1 then
		return nil, true
	end
	return { id = eaten.id, left = eaten.left - 1 }, false
end

return Snacks
