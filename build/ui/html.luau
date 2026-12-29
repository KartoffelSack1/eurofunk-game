-- Turns the ScreenGuis of the simulated client into one HTML page, in the order Roblox draws them.
-- Drawn: position, colour, corners, strokes, gradients, rotation, text, ZIndex, clipping. Not drawn: images.
local Sim = require("../../tests/sim/runtime")
local read = Sim.read

local Html = {}
-- Roblox: TextSize is the height of the line. Titillium Web has lines of 1.521 em, so its letters are smaller
-- than the same number in CSS. TEXT=1 shows the pessimistic case instead.
Html.lineRatio = 1.521

local function num(n: number): string return string.format("%.2f", n) end
local function rgba(c: any, transparency: number): string
	return string.format("rgba(%d,%d,%d,%.3f)", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255), 1 - transparency)
end
local function kids(o: any, class: string): { any }
	local list = {}
	for _, kid in o._kids do
		if kid._class.name == class then table.insert(list, kid) end
	end
	return list
end
local function sample(points: { any }, t: number): any
	local last = points[1]
	for _, p in points do
		if p.Time >= t then
			if p.Time == last.Time then return p.Value end
			local k = (t - last.Time) / (p.Time - last.Time)
			if type(p.Value) == "number" then return last.Value + (p.Value - last.Value) * k end
			return last.Value:Lerp(p.Value, k)
		end
		last = p
	end
	return last.Value
end
local function paint(o: any, color: any, transparency: number): string
	local gradient = kids(o, "UIGradient")[1]
	if not gradient or not read(gradient, "Enabled") then return rgba(color, transparency) end
	local shades, clears = read(gradient, "Color").Keypoints, read(gradient, "Transparency").Keypoints
	local times: { [number]: boolean } = {}
	for _, p in shades do times[p.Time] = true end
	for _, p in clears do times[p.Time] = true end
	local order = {}
	for t in times do table.insert(order, t) end
	table.sort(order)
	local stops = {}
	for _, t in order do
		local c, a = sample(shades, t), sample(clears, t)
		local mixed = { R = c.R * color.R, G = c.G * color.G, B = c.B * color.B }
		table.insert(stops, `{rgba(mixed, 1 - (1 - a) * (1 - transparency))} {num(t * 100)}%`)
	end
	return `linear-gradient({read(gradient, "Rotation") + 90}deg,{table.concat(stops, ",")})`
end
local function escape(text: string): string
	return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), "\n", "<br>"))
end

local TEXT = { TextLabel = true, TextButton = true, TextBox = true }
local WEIGHTS: { [string]: number } = { Thin = 200, ExtraLight = 200, Light = 300, Regular = 400, Medium = 400, SemiBold = 600, Bold = 700, ExtraBold = 900, Heavy = 900 }

local function textCss(o: any, s: number): string
	local size = read(o, "TextSize") * s
	local ax, ay = read(o, "TextXAlignment").Name, read(o, "TextYAlignment").Name
	local pad = kids(o, "UIPadding")[1]
	local pl = if pad then read(pad, "PaddingLeft").Offset * s else 0
	local pr = if pad then read(pad, "PaddingRight").Offset * s else 0
	local text = read(o, "Text")
	local shown = read(o, "MaxVisibleGraphemes")
	local body = escape(text)
	if shown >= 0 then
		local cut = utf8.offset(text, shown + 1) or #text + 1
		body = escape(string.sub(text, 1, cut - 1)) .. `<span style="opacity:0">{escape(string.sub(text, cut))}</span>`
	end
	local weight = WEIGHTS[read(o, "FontFace").Weight.Name] or 400
	local css = {
		`color:{rgba(read(o, "TextColor3"), read(o, "TextTransparency"))}`,
		`font-weight:{weight}`,
		`text-align:{string.lower(ax)}`,
		`justify-content:{if ay == "Top" then "flex-start" elseif ay == "Bottom" then "flex-end" else "center"}`,
		`padding:0 {num(pr)}px 0 {num(pl)}px`,
		`line-height:{num(size * read(o, "LineHeight") * (if Html.lineRatio == 1 then 1.2 else 1))}px`,
		`font-size:{num(size / Html.lineRatio)}px`,
	}
	if not read(o, "TextWrapped") then table.insert(css, "white-space:nowrap") end
	local outline = nil
	for _, stroke in kids(o, "UIStroke") do
		if read(stroke, "ApplyStrokeMode").Name == "Contextual" then outline = stroke end
	end
	if outline then
		table.insert(css, `-webkit-text-stroke:{num(read(outline, "Thickness") * s * 2)}px {rgba(read(outline, "Color"), read(outline, "Transparency"))};paint-order:stroke fill`)
	elseif read(o, "TextStrokeTransparency") < 1 then
		table.insert(css, `text-shadow:0 0 2px {rgba(read(o, "TextStrokeColor3"), read(o, "TextStrokeTransparency"))}`)
	end
	local cut = read(o, "TextTruncate").Name ~= "None"
	local scaled = if read(o, "TextScaled") then " data-fit" else ""
	return `<div class="t"{scaled} style="{table.concat(css, ";")}"><span{if cut then ' style="overflow:hidden;text-overflow:ellipsis"' else ""}>{body}</span></div>`
end

local out: { string }
local function draw(o: any, parent: any, turned: boolean)
	local r = Sim.rectOf(o)
	local css = { `left:{num(r.x - parent.x)}px`, `top:{num(r.y - parent.y)}px`, `width:{num(math.max(r.w, 0))}px`, `height:{num(math.max(r.h, 0))}px` }
	local rotation = read(o, "Rotation")
	if rotation ~= 0 then table.insert(css, `transform:rotate({num(rotation)}deg)`) end
	local corner = kids(o, "UICorner")[1]
	if corner then
		local c = read(corner, "CornerRadius")
		table.insert(css, `border-radius:{num(math.min(c.Scale * math.min(r.w, r.h) + c.Offset * r.s, math.min(r.w, r.h) / 2))}px`)
	end
	local transparency = read(o, "BackgroundTransparency")
	if transparency < 1 and r.w > 0 and r.h > 0 then table.insert(css, "background:" .. paint(o, read(o, "BackgroundColor3"), transparency)) end
	local rings = {}
	local isText = TEXT[o._class.name]
	for _, stroke in kids(o, "UIStroke") do
		if read(stroke, "Enabled") and not (isText and read(stroke, "ApplyStrokeMode").Name == "Contextual") then
			table.insert(rings, `0 0 0 {num(read(stroke, "Thickness") * r.s)}px {rgba(read(stroke, "Color"), read(stroke, "Transparency"))}`)
		end
	end
	if #rings > 0 then table.insert(css, "box-shadow:" .. table.concat(rings, ",")) end
	local group = o._class.name == "CanvasGroup"
	if group then table.insert(css, `opacity:{num(1 - read(o, "GroupTransparency"))};overflow:hidden`) end
	table.insert(out, `<div class="g" style="{table.concat(css, ";")}">`)
	if isText and read(o, "Text") ~= "" then table.insert(out, textCss(o, r.s)) end
	turned = turned or rotation ~= 0
	-- Roblox clips to the rectangle, never to the round corners, and not at all when something is rotated
	local clips = (read(o, "ClipsDescendants") or o._class.name == "ScrollingFrame") and not turned
	if clips then table.insert(out, '<div class="c">') end
	local list = {}
	for i, kid in o._kids do
		if kid._class.chain.GuiObject and read(kid, "Visible") then table.insert(list, { kid = kid, z = read(kid, "ZIndex"), i = i }) end
	end
	table.sort(list, function(a, b) return if a.z == b.z then a.i < b.i else a.z < b.z end)
	for _, entry in list do draw(entry.kid, r, turned) end
	if clips then table.insert(out, "</div>") end
	table.insert(out, "</div>")
end

-- One page. `backdrop` = picture that stands in for the 3D world.
function Html.page(client: any, backdrop: string?, fonts: string, wall: any?): string
	out = {}
	local view, top = client.viewport, client.insets.top
	local faces = {}
	for _, weight in { 200, 300, 400, 600, 700, 900 } do
		table.insert(faces, `@font-face\{font-family:T;font-weight:{weight};src:url({fonts}/titillium-web-latin-{weight}-normal.woff2)}`)
	end
	table.insert(out, `<!doctype html><meta charset="utf-8"><style>{table.concat(faces)}body\{margin:0;overflow:hidden;background:#6d7f8f {if backdrop then `url({backdrop}) center/cover` else ""};width:{view.X}px;height:{view.Y}px;font-family:T,"Open Sans",sans-serif}.g,.c,.t\{position:absolute;box-sizing:border-box}.g\{isolation:isolate}.c\{inset:0;overflow:hidden}.t\{inset:0;display:flex;flex-direction:column}</style>`)
	local guis = {}
	for i, gui in client.playerGui._kids do
		if gui._class.name == "ScreenGui" and read(gui, "Enabled") then table.insert(guis, { gui = gui, order = read(gui, "DisplayOrder"), i = i }) end
	end
	-- the film of the test call hangs on a wall of the world; show it as a page of its own
	if wall then guis = { { gui = wall, order = 0, i = 0 } } end
	table.sort(guis, function(a, b) return if a.order == b.order then a.i < b.i else a.order < b.order end)
	for _, entry in guis do
		local r = Sim.rectOf(entry.gui)
		table.insert(out, `<div class="g" style="left:{r.x}px;top:{r.y + top}px;width:{r.w}px;height:{r.h}px{if wall then `;overflow:hidden;top:0;zoom:{view.X / r.w}` else ""}">`)
		local list = {}
		for i, kid in entry.gui._kids do
			if kid._class.chain.GuiObject and read(kid, "Visible") then table.insert(list, { kid = kid, z = read(kid, "ZIndex"), i = i }) end
		end
		table.sort(list, function(a, b) return if a.z == b.z then a.i < b.i else a.z < b.z end)
		for _, item in list do draw(item.kid, r, false) end
		table.insert(out, "</div>")
	end
	return table.concat(out, "\n")
end

-- Texts that would not fit even if Roblox drew the letters as large as CSS does.
function Html.tooLong(client: any): { string }
	local found = {}
	local function visit(o: any)
		if o._class.chain.GuiObject and not read(o, "Visible") then return end
		if TEXT[o._class.name] and read(o, "Text") ~= "" and not read(o, "TextScaled") and read(o, "TextTruncate").Name == "None" then
			local bounds, r = o.TextBounds, Sim.rectOf(o)
			if bounds.X > r.w + 1 or bounds.Y > r.h * 1.25 + 1 then
				table.insert(found, string.format("%s: needs %dx%d, has %dx%d", string.sub(read(o, "Text"), 1, 50), bounds.X / r.s, bounds.Y / r.s, r.w / r.s, r.h / r.s))
			end
		end
		for _, kid in o._kids do visit(kid) end
	end
	for _, gui in client.playerGui._kids do
		if gui._class.name == "ScreenGui" and read(gui, "Enabled") then visit(gui) end
	end
	return found
end

return Html
