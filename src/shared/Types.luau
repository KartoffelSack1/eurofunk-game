--!strict
-- The one description of the game state and of every message. Change only together with docs/CONTRACT.md.
export type StepId =
	"MeetFrontDesk"
	| "ClockIn"
	| "GoComSol"
	| "DeskFit"
	| "BuyLaptop"
	| "HearFlurfunk"
	| "LoadVan"
	| "BuildDesk"
	| "WireRack"
	| "ConnectDevices"
	| "TestCall"
	| "GoHome"
	| "ClockOut"
	| "Done"
export type PartId = "Frame" | "RackBody" | "Backbone" | "Top" | "Touchscreen" | "Monitors" | "LightBar"
export type CableId = "Uplink" | "Desk" | "Radio" | "Phone" | "VideoWall"
export type DeviceId = "Radio" | "Phone"
export type UnitId = "Fire" | "Ambulance" | "Police"
-- The floors of shared/Places.luau, and the customer
export type Place =
	"EF1"
	| "Musterstadt"
	| "EF2Top"
	| "EF1First"
	| "EF8First"
	| "EF2Ground"
	| "EF1Top"
	| "EF8Top"
	| "EF2First"
export type TaskRecord = {
	level: number, -- highest unlocked level 1..3
	stars: number, -- best result 1..3
	plays: number,
}
export type Running = { id: string, level: number, seed: number, startedAt: number }

export type Trip = {
	parts: { [string]: boolean }, -- PartId -> placed
	cables: { [string]: boolean }, -- CableId -> patched in the server rack
	devices: { [string]: boolean }, -- DeviceId -> connected
	answered: boolean,
	located: boolean,
	dispatched: boolean,
	mistakes: number,
	startedAt: number,
	stars: number, -- 0 until finished, then 1..3
}
export type Snack = { id: string, left: number } -- left = finished tasks that it still lasts
export type Settings = { music: number, sfx: number, reducedMotion: boolean }
export type State = {
	version: number,
	money: number,
	xp: number,
	step: StepId,
	place: Place,
	laptop: number, -- upgrade level
	deskFitLevel: number, -- highest unlocked level 1..3
	deskFitStars: number, -- best result
	deskFitStartedAt: number, -- 0 when no round is running
	deskFitPlaying: number, -- level being played, 0 when none
	chip: boolean, -- key card from the front desk
	clockedIn: boolean,
	day: number, -- starts at 1
	minutes: number, -- game clock, minutes since midnight, moves only through finished work
	flurfunkHeard: number,
	laptopOpen: boolean, -- true = left unlocked, costs a round of Leberkäsjause
	jausen: number, -- rounds paid so far
	trip: Trip?,
	met: { [string]: boolean }, -- department id -> has talked to the lead
	passed: { [string]: boolean }, -- department id -> exam passed
	tasks: { [string]: TaskRecord }, -- task id -> record, only after the first finished round
	task: Running?, -- the task or exam being played
	streak: number, -- finished tasks with 3 stars in a row
	dayEarned: number, -- from tasks since the last ClockIn
	upgrades: { [string]: number }, -- upgrade id -> level, without the laptop
	projects: { [string]: number }, -- final exam and projects: id -> best stars
	sites: number, -- open places of Company.sites, always the first ones
	legacy: number, -- points from handovers, stay for ever
	handovers: number,
	runEarned: number, -- everything earned as CEO since the last handover
	boostUntil: number, -- unix time, end of the CEO boost
	savedAt: number, -- unix time of the last income, for the money while away
	incomeRest: number, -- part of a euro that passive income has not paid yet
	snack: Snack?, -- eaten and still working, see Snacks.luau
	lost: { [string]: boolean }, -- found lost things, ids of LostThings.luau
	settings: Settings,
}
-- type is one of the action names listed in docs/CONTRACT.md
export type Action = { type: string, [string]: any }
export type Effect = { type: string, [string]: any }
return {}
