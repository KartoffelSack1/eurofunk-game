--!strict
-- The food, drawn in a field of 120 x 120, and the bites that somebody takes out of it.
-- Used by SnackBar, Hud and TaskHost.
local UIKit = require(script.Parent:WaitForChild("UIKit"))

local hex = Color3.fromHex
local box = UIKit.box
local PLATE = hex("#F4F1EA")

local BITES_TOTAL = 4
local SnackArt = {}

type Draw = (at: Frame) -> ()
local DRAW: { [string]: Draw } = {
	Semmel = function(at)
		box(at, 24, 62, 72, 26, hex("#C97B2D"), { r = 12, to = hex("#9E5A1C") }) -- lower half
		box(at, 18, 54, 84, 15, hex("#E8877A"), { r = 6, to = hex("#C9604F") }) -- the Leberkäse
		box(at, 18, 53, 84, 4, hex("#8A4A2A"), { r = 2 })
		for i, x in { 30, 52, 78 } do
			box(at, x, 60, 9, if i == 2 then 16 else 11, hex("#F5C330"), { r = 4 }) -- mustard
		end
		box(at, 22, 26, 76, 32, hex("#EDAE57"), { r = 17, to = hex("#C97B2D") })
		for i = -1, 1 do
			box(at, 60 + i * 20, 38, 4, 18, hex("#B8691F"), { c = true, r = 2, rot = i * 34 })
		end
		box(at, 34, 30, 28, 4, hex("#F9D59A"), { r = 2, t = 0.2 })
	end,
	Coffee = function(at)
		box(at, 60, 88, 78, 15, hex("#D5CFC2"), { c = true, rr = 0.5 })
		box(at, 78, 46, 26, 26, PLATE, { t = 1, r = 13, stroke = hex("#E4003B"), sw = 6 })
		box(at, 28, 34, 58, 54, hex("#F0153F"), { r = 13, to = hex("#A8002C") })
		box(at, 28, 30, 58, 14, hex("#FF5C7D"), { rr = 0.5 })
		box(at, 32, 32, 50, 10, hex("#4A2A17"), { rr = 0.5, name = "Coffee" })
		box(at, 40, 34, 22, 4, hex("#B98A5E"), { rr = 0.5, name = "Coffee" })
		for i = 0, 2 do
			box(at, 42 + i * 14, 8 + i % 2 * 5, 5, 18, hex("#C9BFB2"), { r = 3, t = 0.35, rot = 10 - i * 10 })
		end
	end,
	Knoedel = function(at)
		box(at, 60, 78, 92, 34, hex("#E3B23C"), { c = true, rr = 0.5, to = hex("#C08A22") }) -- soup
		box(at, 60, 58, 72, 56, hex("#C98A3A"), { c = true, r = 26, to = hex("#94581D") })
		for i, spot in { { 42, 48 }, { 60, 42 }, { 78, 52 }, { 50, 66 }, { 72, 68 } } do
			box(at, spot[1], spot[2], 12, 9, hex(if i % 2 == 0 then "#F7D873" else "#7A4413"), {
				c = true,
				rr = 0.5,
			})
		end
		for i, spot in { { 30, 82 }, { 62, 92 }, { 92, 82 }, { 56, 36 }, { 80, 40 } } do
			box(at, spot[1], spot[2], 9, 5, hex("#4FA84A"), { c = true, r = 2, rot = i * 40 }) -- chives
		end
	end,
	Strudel = function(at)
		box(at, 16, 42, 88, 42, hex("#E2A04A"), { r = 14, to = hex("#A9651F") })
		box(at, 20, 53, 80, 22, hex("#F6E2A8"), { r = 8 }) -- the filling
		for i = 0, 4 do
			box(at, 27 + i * 14, 57 + i % 2 * 6, 11, 9, hex("#E9C465"), { r = 3, rot = i * 25 })
		end
		for i = 0, 3 do
			box(at, 32 + i * 17, 66 - i % 2 * 9, 6, 6, hex("#5A3420"), { rr = 0.5 }) -- raisins
		end
		box(at, 22, 38, 76, 9, hex("#FFFFFF"), { r = 5, t = 0.05 }) -- sugar
		for i = 0, 7 do
			box(at, 26 + i * 9, 30 - i % 3 * 4, 3, 3, hex("#C9CFD6"), { rr = 0.5 })
		end
	end,
	Salat = function(at)
		for i, leaf in { { 34, 50, -24 }, { 60, 40, 6 }, { 86, 50, 26 }, { 46, 62, 12 }, { 76, 62, -14 } } do
			box(at, leaf[1], leaf[2], 42, 34, hex(if i % 2 == 0 then "#7BC950" else "#4FA03A"), {
				c = true,
				r = 15,
				rot = leaf[3],
			})
			box(at, leaf[1], leaf[2], 28, 3, hex("#C6EFA0"), { c = true, r = 2, rot = leaf[3] })
		end
		box(at, 30, 50, 20, 20, hex("#E4343B"), { rr = 0.5 }) -- one tomato
		box(at, 35, 54, 6, 5, hex("#FFB1B1"), { rr = 0.5 })
		box(at, 74, 48, 20, 20, hex("#CDE9A8"), { rr = 0.5, stroke = hex("#3F8F38"), sw = 2 })
		box(at, 18, 66, 84, 30, hex("#8FB9D6"), { r = 15, to = hex("#5F8DB0") }) -- bowl
	end,
	Torte = function(at)
		box(at, 22, 44, 76, 46, hex("#7A4526"), { r = 5, to = hex("#54301A") })
		box(at, 22, 56, 76, 6, hex("#F6E2C8"), {})
		box(at, 22, 72, 76, 6, hex("#F6E2C8"), {})
		box(at, 18, 36, 84, 14, hex("#FF8FA8"), { r = 6, to = hex("#E4003B") })
		for i = 0, 4 do
			box(at, 25 + i * 16, 44, 8, 10 + i % 2 * 6, hex("#F2486D"), { r = 4 }) -- icing runs down
		end
		box(at, 58, 14, 4, 24, hex("#FFFFFF"), { r = 1 })
		box(at, 62, 14, 22, 14, hex("#E4003B"), { r = 2 }) -- a small flag from the trip
		box(at, 32, 26, 13, 13, hex("#C4152F"), { rr = 0.5 })
	end,
}
-- The plate-coloured circles of each bite: x, y, size. All stay on the plate.
local BITES: { { { number } } } = {
	{ { 91, 46, 40 }, { 89, 74, 40 } },
	{ { 74, 38, 50 }, { 76, 60, 56 }, { 72, 80, 50 } },
	{ { 54, 44, 60 }, { 56, 76, 60 } },
}
SnackArt.BITES = BITES_TOTAL

export type Art = { frame: Frame, bite: (number: number) -> () }

-- x, y = middle. bite(1 to BITES) eats it piece by piece until the plate is empty.
function SnackArt.draw(parent: Instance, id: string, x: number, y: number, size: number, z: number?): Art
	local frame = box(parent, x, y, size, size, PLATE, { c = true, t = 1, name = "Snack", z = z })
	local field = box(frame, 0, 0, 120, 120, PLATE, { t = 1 })
	local scale = Instance.new("UIScale")
	scale.Scale = size / 120
	scale.Parent = field
	box(field, 60, 63, 118, 118, hex("#000000"), { c = true, rr = 0.5, t = 0.75 })
	box(field, 60, 60, 118, 118, hex("#D9D3C6"), { c = true, rr = 0.5 })
	box(field, 60, 60, 112, 112, PLATE, { c = true, rr = 0.5 })
	local food = box(field, 0, 0, 120, 120, PLATE, { t = 1, name = "Food" })
	local draw = DRAW[id]
	if draw then
		draw(food)
	end
	return {
		frame = frame,
		bite = function(number)
			if id == "Coffee" then -- a cup has no bites: the coffee gets less
				for _, part in food:GetChildren() do
					if part.Name == "Coffee" and part:IsA("Frame") then
						part.BackgroundTransparency = number / BITES_TOTAL
					end
				end
				return
			end
			local at = BITES[number]
			if number == BITES_TOTAL then
				food:ClearAllChildren()
				for i = 0, 5 do -- crumbs
					box(food, 34 + i * 11, 56 + i * 7 % 18, 4, 3, hex("#B9853F"), { r = 1, rot = i * 30 })
				end
				return
			end
			for _, one in at or {} do
				box(food, one[1], one[2], one[3], one[3], PLATE, { c = true, rr = 0.5 })
			end
		end,
	}
end

return SnackArt
