--!strict
-- The app "Lost and Found" of the phone: a shelf with all 32 things, sorted by floor. A click on a found one tells
-- its joke again. Used by Phone.luau only.
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local FullScreen = require(script.Parent:WaitForChild("FullScreen"))
local LostArt = require(script.Parent:WaitForChild("LostArt"))
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local LostThings = require(Shared:WaitForChild("LostThings"))
local Places = require(Shared:WaitForChild("Places"))
local Types = require(Shared:WaitForChild("Types"))

local STRINGS = {
	found = "%d / %d",
	title = "things found",
	bonus = "All tasks pay +%d%%",
	noBonus = "A complete floor: tasks +2%",
	glove = "Finder's glove: you have it all",
	closed = "This floor is still closed for you.",
	thing = "%s: %s",
}
local colors = UIKit.colors
local hex = Color3.fromHex
local box, text = UIKit.box, FullScreen.text

type Page = { scroll: ScrollingFrame, refresh: () -> () }
local PhoneLost = {}

function PhoneLost.build(page: Page, width: number): (state: Types.State) -> ()
	local shown = ""
	local order = 0
	local function add(name: string, height: number, color: Color3, to: Color3?): Frame
		order += 1
		local row = box(page.scroll, 0, 0, width, height, color, { r = 18, to = to, name = name })
		row.LayoutOrder = order
		return row
	end

	return function(state: Types.State)
		local key = ""
		for _, thing in LostThings.list do
			key ..= if state.lost[thing.id] then "1" else "0"
		end
		for _, floor in LostThings.floors do
			key ..= if Places.isOpen(state, floor.place) then "1" else "0"
		end
		if key == shown then
			return
		end
		shown, order = key, 0
		for _, child in page.scroll:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local count, glove = LostThings.count(state), LostThings.hasGlove(state)

		local head = add("LostHead", 104, hex("#7A4FB8"), hex("#43296E"))
		text(
			head,
			16,
			8,
			170,
			50,
			string.format(STRINGS.found, count, LostThings.TOTAL),
			44,
			{ heavy = true }
		)
		text(head, width - 176, 22, 160, 28, STRINGS.title, 20, { color = hex("#DCCBF5"), align = "right" })
		box(head, 16, 60, width - 32, 8, colors.black, { r = 4, t = 0.6 })
		if count > 0 then
			box(head, 16, 60, (width - 32) * count / LostThings.TOTAL, 8, colors.yellow, { r = 4 })
		end
		local more = math.floor((LostThings.factor(state) - 1) * 100 + 0.5)
		text(
			head,
			16,
			72,
			width - 32,
			26,
			if glove
				then `{STRINGS.glove}, +{more}%`
				elseif more > 0 then string.format(STRINGS.bonus, more)
				else STRINGS.noBonus,
			18,
			{ bold = true }
		)

		local side = (width - 24 - 3 * 8) / 4
		for _, floor in LostThings.floors do
			local open = Places.isOpen(state, floor.place)
			local have = LostThings.onFloor(state, floor.place)
			local done = have >= LostThings.PER_FLOOR
			local shelf = add("Shelf" .. floor.place, side + 98, colors.raised)
			if glove or done then
				-- inside of the row, because the page cuts everything outside
				box(shelf, 2, 2, width - 4, side + 94, colors.yellow, {
					t = 1,
					r = 16,
					stroke = if glove then colors.yellow else colors.green,
					sw = 2,
				})
			end
			text(shelf, 14, 6, width - 80, 28, floor.name, 20, { bold = true })
			text(shelf, width - 74, 6, 60, 28, `{have}/{LostThings.PER_FLOOR}`, 20, {
				color = if done then colors.green else colors.muted,
				bold = true,
				align = "right",
			})
			local hint =
				text(shelf, 14, side + 46, width - 28, 46, if open then floor.hint else STRINGS.closed, 17, {
					color = colors.muted,
					wrap = true,
					name = "Hint",
				})
			for number = 1, LostThings.PER_FLOOR do
				local thing = LostThings.get(floor.place .. number) :: LostThings.Thing
				local mine = state.lost[thing.id] == true
				local tile = UIKit.button({
					Name = "Thing" .. thing.id,
					BackgroundColor3 = if mine then hex("#A98AD6") else colors.cardSoft,
					Position = UDim2.fromOffset(12 + (number - 1) * (side + 8), 36),
					Size = UDim2.fromOffset(side, side),
					kind = "ghost",
					radius = 12,
					Parent = shelf,
				}, function()
					if mine then
						hint.Text = string.format(STRINGS.thing, thing.name, thing.joke)
						hint.TextColor3 = colors.white
					end
				end)
				if mine then
					box(tile, 0, 0, side, side, hex("#C9B2EA"), { r = 12, to = hex("#8F6CC6") })
				end
				LostArt.picture(tile, thing, side / 2, side / 2, side * 0.76, mine, 3)
			end
		end
		page.refresh()
	end
end

return PhoneLost
