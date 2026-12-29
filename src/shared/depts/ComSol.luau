--!strict
-- Communication Solutions. Its work is the story day (Desk Fit and the trip), so there are no extra tasks yet.
return {
	id = "ComSol",
	name = "Com-Sol",
	place = "EF1",
	lead = "ComSolLead",
	leadName = "Com-Sol lead",
	goal = "The Com-Sol lead is waiting for you.",
	tasks = {} :: { any },
	exam = nil :: any,
	tool = { name = "Backup Line", info = "Your first mistake in every task does not count." },
	dialog = {} :: { [string]: { { string } } },
	npcRoles = {} :: { [string]: string },
}
