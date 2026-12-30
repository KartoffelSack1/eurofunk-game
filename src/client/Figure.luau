--!strict
-- A generic person drawn from frames, front view, 140 x 300 design pixels, feet at the lower edge.
-- The player as an apprentice, on the name tag of each rank, and the new apprentice at the handover.
local UIKit = require(script.Parent:WaitForChild("UIKit"))

export type Look = {
	hat: ("cap" | "helmet")?,
	coat: string?, -- hex, the jacket
	shirt: string?, -- hex, makes the jacket open, with a tie
	hair: string?,
	skin: string?,
	shoes: string?,
	pack: boolean?, -- a backpack on the first day
}
export type Person = {
	frame: Frame,
	arm: Frame, -- the arm at the right side of the picture; Rotation 0 hangs down, -100 gives something away
	hand: Frame, -- in the arm, put things in here
	smile: (happy: boolean) -> (),
}

local Figure = {}
local colors = UIKit.colors
local box = UIKit.box
local hex = Color3.fromHex

-- The cap of the first day, like the one under the glass dome of the office, w x 0.62 w, its lower edge at the lower edge of the frame.
function Figure.cap(parent: Instance, x: number, y: number, w: number, z: number?): Frame
	local s = w / 100
	local at = box(parent, x, y, w, 62 * s, colors.white, { t = 1, z = z or 5, name = "Cap" })
	box(at, 45 * s, 3 * s, 12 * s, 7 * s, colors.redDark, { r = 4 * s })
	box(at, 12 * s, 6 * s, 76 * s, 52 * s, hex("#3B74B5"), { r = 34 * s, to = hex("#234A78"), z = 2 })
	box(at, 12 * s, 36 * s, 76 * s, 18 * s, hex("#234A78"), { r = 3 * s, z = 3 })
	for _, seam in { 34, 65 } do
		box(at, seam * s, 9 * s, 1.5 * s, 30 * s, hex("#1B3A60"), { z = 4, t = 0.3 })
	end
	box(at, 38 * s, 15 * s, 24 * s, 20 * s, colors.white, { r = 5 * s, z = 5 })
	box(at, 43 * s, 20 * s, 14 * s, 3.5 * s, colors.red, { r = 1, z = 6 })
	box(at, 43 * s, 26 * s, 9 * s, 3.5 * s, colors.red, { r = 1, z = 6 })
	-- the peak comes to the front
	box(at, 4 * s, 46 * s, 92 * s, 15 * s, hex("#D90038"), { r = 8 * s, to = hex("#8F0025"), z = 6 })
	return at
end

function Figure.new(parent: Instance, x: number, y: number, scale: number, look: Look): Person
	local frame = box(parent, x, y, 140, 300, colors.white, { t = 1, name = "Figure" })
	local size = Instance.new("UIScale")
	size.Scale = scale
	size.Parent = frame
	local skin = hex(look.skin or "#E9B892")
	local coat = hex(look.coat or "#2A2F37")
	local low = coat:Lerp(colors.black, 0.35)
	local hair = hex(look.hair or "#5A3B26")
	local shade = skin:Lerp(colors.black, 0.18)

	box(frame, 70, 295, 116, 14, colors.black, { c = true, rr = 0.5, t = 0.7, z = 0 })
	if look.pack then
		box(frame, 18, 92, 104, 86, hex("#2F6FB0"), { r = 22, to = hex("#1C4775"), z = 1 })
	end
	for _, side in { -1, 1 } do
		local lx = 70 + side * 18
		box(frame, lx - 14, 182, 28, 104, hex("#39465A"), { to = hex("#26303F"), r = 7, z = 2 })
		box(frame, lx - 17 + side * 2, 278, 34, 18, hex(look.shoes or "#F4F6F8"), { r = 8, z = 3 })
		box(frame, lx - 17 + side * 2, 289, 34, 7, colors.red, { r = 3, z = 4 })
	end
	local function armAt(side: number): (Frame, Frame)
		-- turns around the shoulder: the frame is twice as long as the arm
		local arm =
			box(frame, 70 + side * 47, 106, 24, 176, coat, { c = true, t = 1, z = if side > 0 then 9 else 2 })
		box(arm, 0, 80, 24, 70, coat, { r = 12, to = low })
		local hand = box(arm, 12, 154, 22, 22, skin, { c = true, rr = 0.5, z = 2 })
		return arm, hand
	end
	local other = armAt(-1)
	other.Rotation = 6
	local arm, hand = armAt(1)
	arm.Rotation = -6
	box(frame, 60, 80, 20, 20, shade, { r = 6, z = 3 })
	box(frame, 26, 92, 88, 104, coat, { r = 20, to = low, z = 4 })
	if look.shirt then
		box(frame, 57, 92, 26, 60, hex(look.shirt), { r = 6, z = 5 })
		box(frame, 65, 98, 10, 46, colors.red, { r = 4, to = colors.redDark, z = 6 })
		for _, side in { -1, 1 } do
			box(frame, 70 + side * 17, 122, 12, 66, coat, { c = true, rot = side * 12, r = 3, z = 6 })
		end
	else
		box(frame, 69, 98, 2, 96, low, { z = 5 })
		box(frame, 46, 90, 48, 12, low, { r = 6, z = 5 })
	end
	box(frame, 88, 116, 13, 11, colors.white, { r = 3, z = 7 })
	box(frame, 91, 119, 7, 2, colors.red, { z = 8 })
	box(frame, 91, 123, 5, 2, colors.red, { z = 8 })
	if look.pack then
		for _, side in { -1, 1 } do
			box(frame, 70 + side * 28 - 4, 92, 8, 60, hex("#235889"), { r = 4, z = 6 })
		end
	end

	for _, side in { -1, 1 } do
		box(frame, 70 + side * 30, 56, 12, 16, shade, { c = true, rr = 0.5, z = 5 })
	end
	box(frame, 40, 22, 60, 66, skin, { r = 27, to = skin:Lerp(colors.black, 0.08), z = 6 })
	for _, side in { -1, 1 } do
		box(frame, 70 + side * 12, 55, 6, 8, hex("#22272D"), { c = true, rr = 0.5, z = 7 })
		box(frame, 70 + side * 12, 45, 12, 3, hair, { c = true, r = 1, z = 7 })
		box(frame, 70 + side * 19, 67, 10, 6, hex("#E58B7B"), { c = true, rr = 0.5, t = 0.55, z = 7 })
	end
	local mouth = box(frame, 60, 69, 20, 9, hex("#7A2E2A"), { r = 5, z = 7 })
	local lip = box(frame, 58, 67, 24, 5, skin, { r = 1, z = 8 })
	if look.hat == "cap" then
		box(frame, 38, 40, 9, 16, hair, { r = 4, z = 7 })
		box(frame, 93, 40, 9, 16, hair, { r = 4, z = 7 })
		Figure.cap(frame, 32, -6, 76, 8)
	elseif look.hat == "helmet" then
		box(frame, 36, 6, 68, 40, hex("#FBFCFD"), { r = 28, to = hex("#C8CED5"), z = 8 })
		box(frame, 64, 3, 12, 36, hex("#E3E7EB"), { r = 5, z = 9 })
		box(frame, 28, 36, 84, 9, hex("#E9ECEF"), { r = 4, to = hex("#B4BBC3"), z = 9 })
	else
		box(frame, 38, 14, 64, 26, hair, { r = 13, z = 8 })
		box(frame, 36, 26, 10, 26, hair, { r = 5, z = 7 })
		box(frame, 94, 26, 10, 26, hair, { r = 5, z = 7 })
		box(frame, 50, 10, 40, 14, hair:Lerp(colors.white, 0.1), { r = 7, z = 8, rot = -5 })
	end
	return {
		frame = frame,
		arm = arm,
		hand = hand,
		smile = function(happy)
			lip.Visible = happy
			mouth.Size = if happy then UDim2.fromOffset(20, 9) else UDim2.fromOffset(9, 9)
			mouth.Position = if happy then UDim2.fromOffset(60, 69) else UDim2.fromOffset(65, 68)
		end,
	}
end

-- How the player looks with each rank, 0 to 4.
Figure.ranks = {
	{ hat = "cap", pack = true },
	{ coat = "#2A2F37" },
	{ hat = "helmet", coat = "#2A2F37" },
	{ coat = "#3A4352", shirt = "#F4F6F8" },
	{ hat = "cap", coat = "#1D2230", shirt = "#FFFFFF", shoes = "#22272D" },
} :: { Look }

return Figure
