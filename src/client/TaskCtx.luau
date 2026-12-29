--!strict
-- What TaskHost gives to a task module. Only types, so host and tasks can be written apart from each other.
export type Ctx = {
	id: string,
	level: number, -- 1..3
	random: Random, -- seeded by the server; use only this one
	exam: boolean, -- true inside an exam: no tutorial hints, a bit of stage fright in the texts
	tools: { [string]: boolean }, -- department id -> tool owned (MSol = Magnetic Gloves: snap from further away)
	reducedMotion: boolean,

	-- Drawing. stage is empty, transparent, 1240 x 600 in design pixels, centred under the header, already scaled.
	stage: Frame,
	station: Model?, -- the station in the map, nil in tests without a map
	board: BasePart?, -- its Board
	world: Folder, -- put 3D things here; the host destroys it
	camera: (at: CFrame?, seconds: number?) -> (), -- move the camera; nil = back to the station's View

	-- Telling the host. Every call is safe after the end (does nothing).
	status: (text: string) -> (), -- one line under the title
	progress: (share: number) -> (), -- 0..1
	good: (text: string?) -> (), -- something went right: sound with rising pitch, combo +1, small text
	mistake: (text: string?) -> (), -- counts one mistake, combo 0, red edge, shake
	finish: () -> (), -- all done; the task module may show its own final moment first

	-- Time and cleanup
	alive: () -> boolean, -- false once the round is over
	every: (fn: (delta: number) -> ()) -> (), -- each frame until the end
	after: (seconds: number, fn: () -> ()) -> (), -- not called after the end
	connect: (signal: RBXScriptSignal, fn: (...any) -> ()) -> (), -- disconnected at the end
	key: (code: Enum.KeyCode, fn: () -> ()) -> (), -- key pressed, until the end
	cleanup: (fn: () -> ()) -> (), -- runs when the picture goes away: after the result card, or at once on leave
}
export type Task = { play: (ctx: Ctx) -> () }
return {}
