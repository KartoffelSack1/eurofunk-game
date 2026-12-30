--!strict
-- The company of the CEO: places all over the world, the handover to the own apprentice, money while away.
-- Real places first (only the town, no address), then invented ones. Numbers come from economy-sim.py.
export type Perk = "Income" | "Tasks" | "Cost" | "Boost" | "Away"
export type Site = {
	id: string,
	town: string, -- on the globe
	name: string, -- of the branch
	country: string,
	lat: number,
	lon: number,
	perk: Perk,
	value: number, -- 0.05 = 5 percent
	perkText: string,
	joke: string,
	real: boolean,
}

local Company = {}

Company.SITE_COST = 1.5e6
Company.SITE_GROWTH = 2.15
Company.SITE_INCOME = 1.35 -- every place multiplies the income with this
Company.LEGACY_EACH = 0.05 -- income per legacy point
Company.LEGACY_LEAST = 20 -- points needed for a handover
Company.BOOST = 0.25 -- after a CEO task
Company.BOOST_SECONDS = 300
Company.TASK_SECONDS = 45 -- a CEO task pays at least this much income
Company.AWAY_SHARE = 0.25
Company.AWAY_HOURS = 8

local function site(
	id: string,
	town: string,
	name: string,
	country: string,
	lat: number,
	lon: number,
	perk: Perk,
	value: number,
	joke: string,
	real: boolean?
): Site
	local percent = `{math.floor(value * 100 + 0.5)}%`
	local text = {
		Income = `Income +{percent}`,
		Tasks = `Tasks pay +{percent}`,
		Cost = `Everything costs {percent} less`,
		Boost = `CEO boost +{percent}`,
		Away = `Income while away +{percent}`,
	}
	return {
		id = id,
		town = town,
		name = name,
		country = country,
		lat = lat,
		lon = lon,
		perk = perk,
		value = value,
		perkText = text[perk],
		joke = joke,
		real = real == true,
	}
end

-- stylua: ignore
local sites: { Site } = {
	site("Salzburg", "Salzburg", "eurofunk Salzburg", "Austria", 47.8, 13.04, "Tasks", 0.05, "Close enough to come home for the Leberkäse.", true),
	site("Linz", "Linz", "eurofunk Linz", "Austria", 48.31, 14.29, "Income", 0.05, "They have a tram and are proud of it.", true),
	site("Hagenberg", "Hagenberg", "eurofunk Hagenberg", "Austria", 48.37, 14.52, "Tasks", 0.05, "More students than houses. Most of them can code.", true),
	site("Klagenfurt", "Klagenfurt", "eurofunk Klagenfurt", "Austria", 46.62, 14.31, "Boost", 0.05, "Meetings from June to August only in the lake.", true),
	site("Vienna", "Vienna", "eurofunk Wien", "Austria", 48.21, 16.37, "Income", 0.05, "Every meeting starts with coffee and ends with complaining.", true),
	site("Ainring", "Ainring", "eurofunk Ainring", "Germany", 47.81, 12.94, "Cost", 0.03, "Abroad! You can see home from the window.", true),
	site("Pforzheim", "Pforzheim", "eurofunk Pforzheim", "Germany", 48.89, 8.7, "Tasks", 0.05, "The gold town. The cables are still copper.", true),
	site("Berlin", "Berlin", "eurofunk Berlin", "Germany", 52.52, 13.4, "Income", 0.05, "The office opened on time. The airport was jealous.", true),
	site("Switzerland", "Switzerland", "eurofunk Schweiz", "Switzerland", 47.38, 8.54, "Away", 0.1, "Everything runs exactly on time, even the breaks.", true),
	site("Maarsbergen", "Maarsbergen", "eurofunk Nederland", "Netherlands", 52.05, 5.4, "Cost", 0.03, "The highest point in the town is our server rack.", true),
	site("Muscat", "Muscat", "eurofunk Oman", "Oman", 23.59, 58.41, "Income", 0.1, "Cooling bill: yes.", true),
	site("Funkghetti", "Bologna", "Funkghetti", "Italy", 44.49, 11.34, "Boost", 0.05, "Cables only al dente. The coffee is finally as good as the machine."),
	site("Geysirfunk", "Reykjavik", "Geysirfunk", "Iceland", 64.15, -21.94, "Cost", 0.05, "Server cooling: open the window."),
	site("Fjordfunk", "Bergen", "Fjordfunk", "Norway", 60.39, 5.32, "Income", 0.05, "Five bars of signal, zero neighbours."),
	site("LochFunk", "Inverness", "Loch Funk", "Scotland", 57.48, -4.22, "Tasks", 0.05, "Something large answers the radio at night."),
	site("PastelDeFunk", "Lisbon", "Pastel de Funk", "Portugal", 38.72, -9.14, "Boost", 0.05, "Best Jause outside of the Pongau."),
	site("Ahornfunk", "Quebec", "Ahornfunk", "Canada", 46.81, -71.21, "Away", 0.1, "Error messages here start with sorry."),
	site("Sambafunk", "Rio de Janeiro", "Sambafunk", "Brazil", -22.91, -43.17, "Income", 0.1, "The status lights blink in rhythm."),
	site("Safarifunk", "Nairobi", "Safarifunk", "Kenya", -1.29, 36.82, "Tasks", 0.1, "An elephant stands on the cable. We wait."),
	site("Funkyo", "Tokyo", "Funkyo", "Japan", 35.68, 139.69, "Cost", 0.05, "The desk bows before it moves up."),
	site("Kaengufunk", "Sydney", "Kängufunk", "Australia", -33.87, 151.21, "Income", 0.1, "No, not the country with the kangaroos. Ah, wait. Yes."),
	site("Schaffunk", "Wellington", "Schaffunk", "New Zealand", -41.29, 174.78, "Away", 0.2, "Six sheep per employee. They passed the interview."),
	site("Pinguinfunk", "Antarctica", "Pinguinfunk", "Antarctica", -75.25, 0.07, "Boost", 0.1, "Dress code was already perfect."),
	site("Mondfunk", "The Moon", "Mondfunk", "Space", 90, 0, "Income", 0.5, "Radio delay 1.3 seconds. The view is worth it."),
}
Company.sites = sites

function Company.site(id: any): (Site?, number)
	for i, one in sites do
		if one.id == id then
			return one, i
		end
	end
	return nil, 0
end

-- The sum of one kind of perk over the first `count` places.
function Company.perk(count: number, kind: Perk): number
	local sum = 0
	for i = 1, math.min(count, #sites) do
		sum += if sites[i].perk == kind then sites[i].value else 0
	end
	return sum
end

-- Price of the next place when `count` are open, nil when the world is full.
function Company.siteCost(count: number): number?
	if count >= #sites then
		return nil
	end
	return math.floor(Company.SITE_COST * Company.SITE_GROWTH ^ count * (1 - Company.perk(count, "Cost")))
end

-- What places and legacy do to the income, as a factor.
function Company.factor(count: number, legacy: number): number
	return Company.SITE_INCOME ^ count
		* (1 + Company.perk(count, "Income"))
		* (1 + Company.LEGACY_EACH * legacy)
end

-- Legacy points for handing over a company that earned this much.
function Company.legacyFor(earned: number): number
	return if earned > 0 then math.floor(10 * (earned / 1e9) ^ 0.35) else 0
end

-- The other way round: how much a company has to earn for so many points.
function Company.earnedFor(points: number): number
	local earned = math.ceil((points / 10) ^ (1 / 0.35) * 1e9)
	while Company.legacyFor(earned) < points do
		earned += 1000
	end
	return earned
end

return Company
