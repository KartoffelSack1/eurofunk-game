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
export type Place = "EF1" | "Musterstadt"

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
	settings: Settings,
}
-- type is one of the action names listed in docs/CONTRACT.md
export type Action = { type: string, [string]: any }
export type Effect = { type: string, [string]: any }
return {}
