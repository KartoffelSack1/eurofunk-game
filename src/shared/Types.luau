--!strict
-- The one description of the game state and of every message. Change only together with docs/CONTRACT.md.
export type StepId =
	"MeetFrontDesk" | "GoComSol" | "DeskFit" | "BuyLaptop" | "HearFlurfunk"
	| "LoadVan" | "BuildDesk" | "ConnectDevices" | "TestCall" | "GoHome" | "Done"
export type PartId =
	"Frame" | "RackBody" | "Backbone" | "Top" | "Touchscreen" | "Monitors" | "LightBar"
export type DeviceId = "Radio" | "Phone"
export type UnitId = "Fire" | "Ambulance" | "Police"
export type Place = "EF1" | "Musterstadt"

export type Trip = {
	parts: { [string]: boolean }, -- PartId -> placed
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
	flurfunkHeard: number,
	trip: Trip?,
	settings: Settings,
}
-- type is one of the action names listed in docs/CONTRACT.md
export type Action = { type: string, [string]: any }
export type Effect = { type: string, [string]: any }
return {}
