--!strict
-- The picture sources of the Signal Switcher, drawn from frames, each one a little alive.
--   local frame, update = Pictures.draw(parent, "Radar", width, height)     update(seconds) moves it
-- Things are placed from the centre in units; 120 x 100 units are always visible, the background fills the rest.
-- Roblox does not clip rotated frames, so nothing rotated comes near the edge.
local UIKit = require(script.Parent.Parent:WaitForChild("UIKit"))

local Pictures = {}

local hex = Color3.fromHex
type Update = (time: number) -> ()
type Options = { [string]: any }
type Paint = {
	W: number,
	H: number,
	root: Frame,
	add: (x: number, y: number, w: number, h: number, color: Color3, options: Options?) -> Frame,
	into: (
		parent: Frame,
		x: number,
		y: number,
		w: number,
		h: number,
		color: Color3,
		options: Options?
	) -> Frame,
	move: (frame: Frame, x: number, y: number) -> (),
	size: (frame: Frame, w: number, h: number) -> (),
	text: (
		x: number,
		y: number,
		w: number,
		size: number,
		text: string,
		color: Color3,
		z: number?
	) -> TextLabel?,
}

local function painter(parent: Instance, w: number, h: number): Paint
	local u = math.min(w / 120, h / 100)
	local W, H = w / u, h / u
	local root = UIKit.box(parent, 0, 0, w, h, Color3.new(), { clip = true, name = "Picture" })
	local function scaled(options: Options?): Options
		local o: any = table.clone(options or {} :: Options)
		o.c = true
		o.r = if o.r then o.r * u else nil
		o.sw = if o.sw then math.max(o.sw * u, 1) else nil
		return o
	end
	return {
		W = W,
		H = H,
		root = root,
		add = function(x, y, bw, bh, color, options)
			return UIKit.box(
				root,
				(x + W / 2) * u,
				(y + H / 2) * u,
				bw * u,
				bh * u,
				color,
				scaled(options) :: any
			)
		end,
		into = function(frame, x, y, bw, bh, color, options)
			return UIKit.box(frame, x * u, y * u, bw * u, bh * u, color, scaled(options) :: any)
		end,
		move = function(frame, x, y)
			frame.Position = UDim2.fromOffset((x + W / 2) * u, (y + H / 2) * u)
		end,
		size = function(frame, bw, bh)
			frame.Size = UDim2.fromOffset(bw * u, bh * u)
		end,
		text = function(x, y, bw, size, text, color, z)
			if size * u < 11 then
				return nil -- too small to read, so it is left out
			end
			local label = Instance.new("TextLabel")
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.BackgroundTransparency = 1
			label.FontFace = UIKit.fontBold
			label.Position = UDim2.fromOffset((x + W / 2) * u, (y + H / 2) * u)
			label.Size = UDim2.fromOffset(bw * u, size * u)
			label.Text = text
			label.TextColor3 = color
			label.TextSize = size * u
			label.ZIndex = z or 1
			label.Parent = root
			return label
		end,
	}
end

-- A row of columns with the heights of `shape(share)`, from the lower edge: hills without rotated frames.
local function hills(p: Paint, step: number, z: number, color: Color3, shape: (x: number) -> number)
	local count = math.ceil(p.W / step)
	for i = 0, count - 1 do
		local x = -p.W / 2 + (i + 0.5) * step
		local tall = math.max(shape(x), 1)
		p.add(x, p.H / 2 - tall / 2 + 1.5, step + 1.4, tall + 3, color, { z = z })
	end
end
-- What a camera adds to its picture: corners and a small red light.
local function finder(p: Paint, light: boolean): Frame?
	local x, y, white = p.W / 2 - 6, p.H / 2 - 6, Color3.new(1, 1, 1)
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			p.add(sx * (x - 4), sy * y, 9, 1.6, white, { z = 20, t = 0.25 })
			p.add(sx * x, sy * (y - 4), 1.6, 9, white, { z = 20, t = 0.25 })
		end
	end
	return if light then p.add(x - 7, -y + 8, 6, 6, hex("#FF3B4E"), { rr = 0.5, z = 21 }) else nil
end

local DRAW: { [string]: (Paint) -> Update } = {}

function DRAW.Map(p: Paint): Update
	local W, H = p.W, p.H
	p.add(0, 0, W, H, hex("#E9E3D3"))
	p.add(-W / 4, -H / 4 - 4, W / 2, H / 2 - 8, hex("#CFE3B4"))
	p.add(W / 4 + 8, H / 4 + 10, W / 2 - 16, H / 2 - 20, hex("#BFDDA0"))
	-- a river in steps
	for i = -6, 6 do
		p.add(i * W / 11, H * 0.3 - 6 + math.sin(i * 0.8) * 9, W / 10, 13, hex("#7CC0EA"), { r = 3, z = 2 })
	end
	for i = 1, 14 do
		local x = ((i * 37) % 100 / 100 - 0.5) * W
		local y = ((i * 61) % 100 / 100 - 0.5) * H
		p.add(
			x,
			y,
			9 + i % 3 * 3,
			8 + i % 4 * 2,
			if i % 5 == 0 then hex("#D98E73") else hex("#C6B99F"),
			{ r = 1.5 }
		)
	end
	for _, y in { -H * 0.27, H * 0.06 } do
		p.add(0, y, W, 8, hex("#C9C2B2"), { z = 2 })
		p.add(0, y, W, 6, hex("#FFFFFF"), { z = 3 })
	end
	for _, x in { -W * 0.3, W * 0.1, W * 0.38 } do
		p.add(x, 0, 6, H, hex("#FFFFFF"), { z = 3 })
	end
	p.add(0, H * 0.06, W, 2, hex("#F5C24B"), { z = 4 })
	local car = p.add(0, 0, 7, 7, hex("#2A7BD6"), { rr = 0.5, z = 5, stroke = hex("#FFFFFF"), sw = 1.4 })
	local shade = p.add(W * 0.1, H * 0.06 + 1, 10, 4, hex("#3A3A3A"), { rr = 0.5, z = 5, t = 0.6 })
	local pin = p.add(0, 0, 24, 32, hex("#FFFFFF"), { t = 1, z = 6 })
	p.into(pin, 12, 20, 13, 13, hex("#E4003B"), { rot = 45, r = 2 })
	p.into(pin, 12, 12, 22, 22, hex("#E4003B"), { rr = 0.5, z = 2 })
	p.into(pin, 12, 12, 8, 8, hex("#FFFFFF"), { rr = 0.5, z = 3 })
	return function(time: number)
		local hop = math.abs(math.sin(time * 2.4)) * 7
		p.move(pin, W * 0.1, H * 0.06 - 16 - hop)
		p.size(shade, 12 - hop * 0.7, 4)
		p.move(car, (time * 14 % (W + 12)) - W / 2 - 6, -H * 0.27)
	end
end

function DRAW.Radar(p: Paint): Update
	local green = hex("#3DF08C")
	p.add(0, 0, p.W, p.H, hex("#06202B"), { to = hex("#03121B") })
	for i = -8, 8 do
		p.add(i * 14, 0, 0.7, p.H, green, { t = 0.88 })
		p.add(0, i * 14, p.W, 0.7, green, { t = 0.88 })
	end
	p.add(0, 0, 94, 94, hex("#0A3340"), { rr = 0.5, stroke = green, sw = 1.6 })
	for _, size in { 62, 31 } do
		p.add(0, 0, size, size, green, { rr = 0.5, t = 1, stroke = green, sw = 1, st = 0.5 })
	end
	p.add(0, 0, 94, 1, green, { t = 0.5 })
	p.add(0, 0, 1, 94, green, { t = 0.5 })
	local cloud = p.add(0, 0, 60, 50, green, { t = 1, z = 3 })
	for i, blob in
		{
			{ 14, 22, 24, "#2FA8FF" },
			{ 30, 14, 26, "#2FA8FF" },
			{ 42, 26, 24, "#2FA8FF" },
			{ 24, 24, 20, "#3DF08C" },
			{ 36, 21, 18, "#FFD23D" },
			{ 32, 23, 9, "#FF5A3D" },
		} :: { { any } }
	do
		p.into(cloud, blob[1], blob[2], blob[3], blob[3] * 0.8, hex(blob[4]), { rr = 0.5, t = 0.25, z = i })
	end
	local arms: { Frame } = {}
	for i = 1, 7 do
		local arm = p.add(0, 0, 90, 3.4, green, { t = 1, z = 4 })
		p.into(
			arm,
			67.5,
			1.7,
			45,
			if i == 1 then 1.8 else 3.6,
			green,
			{ t = if i == 1 then 0 else 0.45 + i * 0.07 }
		)
		arms[i] = arm
	end
	p.add(0, 0, 4, 4, hex("#FFFFFF"), { rr = 0.5, z = 5 })
	return function(time: number)
		for i, arm in arms do
			arm.Rotation = (time * 110 - (i - 1) * 4) % 360
		end
		p.move(cloud, -4 + math.sin(time * 0.35) * 12, -6 + math.cos(time * 0.3) * 6)
	end
end

function DRAW.Traffic(p: Paint): Update
	local W, H = p.W, p.H
	p.add(0, 0, W, H, hex("#A9BAC8"), { to = hex("#D5DDE3") })
	for i = 0, math.ceil(W / 18) do
		local tall = 18 + (i * 29) % 26
		local x = -W / 2 + 9 + i * 18
		p.add(x, -8 - tall / 2, 16, tall, if i % 2 == 0 then hex("#8796A3") else hex("#73828F"))
		p.add(x, -8 - tall + 7, 9, 3, hex("#F4E6A8"), { t = 0.2 })
	end
	local under = H / 2 + 8
	p.add(0, -8 + under / 2, W, under, hex("#4A4F56"))
	p.add(0, -7, W, 4, hex("#C9CED3"))
	p.add(0, H / 2 - 3, W, 8, hex("#7D8B5E"))
	local lanes = { 6, 23, 40 }
	for _, y in { 14.5, 31.5 } do
		for i = -8, 8 do
			p.add(i * 15, y, 8, 1.4, hex("#E9ECEF"))
		end
	end
	local paints = { "#E4003B", "#F2F4F6", "#FFC83D", "#2A7BD6", "#30363D", "#3DAE6E", "#F2F4F6" }
	local cars: { { frame: Frame, lane: number, speed: number, at: number } } = {}
	for i = 1, 7 do
		local lane = (i - 1) % 3 + 1
		local car = p.add(0, 0, 22, 11, hex("#FFFFFF"), { t = 1, z = 2 + lane })
		p.into(car, 11, 10, 22, 3, hex("#1D2126"), { rr = 0.5, t = 0.55 })
		p.into(car, 11, 6.5, 22, 6.5, hex(paints[i]), { r = 2 })
		p.into(car, 11, 3, 13, 5.5, hex(paints[i]), { r = 2 })
		p.into(car, 11, 3.2, 10, 3.4, hex("#1F2A35"), { r = 1 })
		p.into(car, 5, 10, 4.4, 4.4, hex("#15181C"), { rr = 0.5, z = 2 })
		p.into(car, 17, 10, 4.4, 4.4, hex("#15181C"), { rr = 0.5, z = 2 })
		cars[i] =
			{ frame = car, lane = lane, speed = if lane == 1 then -20 - i else 14 + i * 1.6, at = i * 41 }
	end
	local rec = finder(p, true) :: Frame
	return function(time: number)
		for _, car in cars do
			local x = (car.at + time * car.speed) % (W + 26) - W / 2 - 13
			p.move(car.frame, x, lanes[car.lane])
		end
		rec.Visible = time % 1.2 < 0.7
	end
end

function DRAW.Vehicles(p: Paint): Update
	local W, H = p.W, p.H
	p.add(0, 0, W, H, hex("#142434"), { to = hex("#0D1824") })
	p.add(0, -H / 2 + 9, W, 18, hex("#24598A"))
	p.add(-W / 2 + 26, -H / 2 + 9, 36, 5, hex("#FFFFFF"), { r = 2 })
	p.add(W / 2 - 14, -H / 2 + 9, 12, 5, hex("#9CC7EC"), { r = 2 })
	local rows = math.max(4, math.floor((H - 24) / 17))
	local tall = (H - 24) / rows
	local pills: { Frame } = {}
	local glow = p.add(0, 0, W - 6, tall - 2, hex("#3E78AD"), { r = 2, t = 0.55 })
	local paints = { hex("#E4003B"), hex("#F2F4F6"), hex("#E4003B"), hex("#2A7BD6"), hex("#F2F4F6") }
	for i = 1, rows do
		local y = -H / 2 + 21 + (i - 0.5) * tall
		p.add(0, y + tall / 2, W - 10, 0.8, hex("#3A5067"))
		-- a small truck
		local x = -W / 2 + 18
		p.add(x - 2, y - 0.5, 15, 7, paints[(i - 1) % 5 + 1], { r = 1.5, z = 2 })
		p.add(x + 8, y + 0.5, 6, 5, paints[(i - 1) % 5 + 1], { r = 1.5, z = 2 })
		for _, wheel in { -6, 6 } do
			p.add(x + wheel, y + 4, 3.6, 3.6, hex("#05080B"), { rr = 0.5, z = 3 })
		end
		p.add(-W / 2 + 50 + (i % 3) * 2, y - 2, 30 + (i % 3) * 4, 3.4, hex("#DCE6EF"), { r = 1.5, z = 2 })
		p.add(-W / 2 + 46, y + 3, 22, 2.4, hex("#6F8AA3"), { r = 1, z = 2 })
		pills[i] = p.add(W / 2 - 18, y, 24, 8, hex("#3DD68C"), { rr = 0.5, z = 2 })
	end
	local states = { hex("#3DD68C"), hex("#3DD68C"), hex("#FFC83D"), hex("#FF5468"), hex("#3DD68C") }
	return function(time: number)
		local at = math.floor(time / 1.4)
		p.move(glow, 0, -H / 2 + 21 + (at % rows + 0.5) * tall)
		for i, pill in pills do
			pill.BackgroundColor3 = states[(i * 2 + (at + i) // 3) % #states + 1]
		end
	end
end

function DRAW.News(p: Paint): Update
	local W, H = p.W, p.H
	p.add(0, 0, W, H, hex("#2D6CC4"), { to = hex("#0C2350") })
	for i = 1, 5 do
		p.add(-W / 2 + (i - 0.5) * W / 5, 0, 1, H, hex("#9CC7FF"), { t = 0.75 })
	end
	-- the picture beside the speaker: a small town
	p.add(30, -20, 46, 34, hex("#FFFFFF"), { r = 2 })
	p.add(30, -20, 43, 31, hex("#9AD4F5"), { r = 1.5 })
	p.add(30, -9, 43, 9, hex("#7DB35B"))
	for i, x in { 16, 27, 38, 46 } do
		p.add(x, -16 + i % 2 * 2, 8, 12, if i % 2 == 0 then hex("#E8D9B5") else hex("#D98E73"))
	end
	-- the speaker behind a desk; on a high screen the desk is higher
	local deskTop = 32
	p.add(0, (deskTop + H / 2) / 2, W, H / 2 - deskTop, hex("#16315F"), { z = 4, to = hex("#0C1B38") })
	p.add(0, deskTop, W, 3, hex("#7FB2F0"), { z = 4 })
	local body = p.add(0, 0, 50, 62, hex("#FFFFFF"), { t = 1, z = 3 })
	p.into(body, 25, 56, 44, 34, hex("#2B313A"), { r = 10 })
	p.into(body, 25, 46, 10, 14, hex("#FFFFFF"), { r = 2 })
	p.into(body, 25, 49, 4, 13, hex("#E4003B"), { r = 1.5, z = 2 })
	p.into(body, 25, 24, 24, 28, hex("#E9BC97"), { r = 10, z = 3 })
	p.into(body, 25, 13, 27, 12, hex("#5B3A24"), { r = 5, z = 4 })
	for _, x in { 20, 30 } do
		p.into(body, x, 24, 2.6, 3.4, hex("#241A14"), { rr = 0.5, z = 5 })
	end
	local mouth = p.into(body, 25, 32, 8, 3, hex("#8E3B3B"), { rr = 0.5, z = 5 })
	p.add(0, H / 2 - 15, W, 30, hex("#0A1730"), { z = 5 })
	p.add(0, H / 2 - 24, W, 16, hex("#E4003B"), { z = 6 })
	p.add(-W / 2 + 21, H / 2 - 24, 34, 12, hex("#FFFFFF"), { r = 1.5, z = 7 })
	if not p.text(-W / 2 + 21, H / 2 - 24, 36, 13, "NEWS", hex("#E4003B"), 8) then
		p.add(-W / 2 + 21, H / 2 - 24, 24, 4, hex("#E4003B"), { z = 8 })
	end
	p.add(20, H / 2 - 24, W - 66, 4.5, hex("#FFFFFF"), { r = 2, z = 7 })
	local tape: { Frame } = {}
	for i = 1, 8 do
		tape[i] = p.add(0, 0, 14 + i * 7 % 16, 4, hex("#C9DBF5"), { r = 2, z = 6 })
	end
	return function(time: number)
		p.move(body, -26, -8 + math.sin(time * 1.7) * 0.8)
		p.size(mouth, 7 + math.sin(time * 13) * 2.4, 2.4 + math.abs(math.sin(time * 9)) * 3)
		for i, bit in tape do
			local wide = 8 * 34
			p.move(bit, W / 2 + 20 - (time * 26 + i * 34) % math.max(wide, W + 40), H / 2 - 8)
		end
	end
end

function DRAW.Coffee(p: Paint): Update
	local W, H = p.W, p.H
	p.add(0, 0, W, H, hex("#C98F57"), { to = hex("#7A4A28") })
	for i = -6, 6 do
		p.add(i * 24, -H / 4, 22, H / 2 - 4, hex("#D9A36B"), { t = 0.6, r = 1 })
	end
	p.add(0, H / 2 - 12, W, 24, hex("#4B2B18"))
	p.add(0, H / 2 - 24, W, 3, hex("#6B4327"))
	-- the machine
	p.add(-35, -4, 38, 60, hex("#2B3036"), { r = 4, to = hex("#15181C") })
	p.add(-35, -26, 38, 10, hex("#AEB6C0"), { r = 3, to = hex("#6F7883") })
	p.add(-35, 21, 42, 8, hex("#15181C"), { r = 2 })
	local lamp = p.add(-46, -10, 5, 5, hex("#3DD68C"), { rr = 0.5, z = 2 })
	p.add(-32, -10, 14, 8, hex("#0B2B3A"), { r = 1.5 })
	p.add(-14, -2, 14, 7, hex("#AEB6C0"), { r = 2, z = 2 })
	local drop = p.add(0, 0, 3, 6, hex("#3A1D0D"), { rr = 0.5, z = 2 })
	p.add(-9, 9, 20, 18, hex("#DDE3EA"), { r = 3, z = 3, t = 0.35 })
	local fill = p.add(-9, 14, 17, 8, hex("#3A1D0D"), { r = 2, z = 4 })
	-- the cup
	p.add(42, 6, 20, 20, hex("#FFFFFF"), { rr = 0.5, t = 1, stroke = hex("#F5F7FA"), sw = 4, z = 3 })
	p.add(24, 7, 36, 34, hex("#FFFFFF"), { r = 5, to = hex("#C9D0D8"), z = 4 })
	p.add(24, -9, 36, 8, hex("#E9EDF1"), { rr = 0.5, z = 5 })
	p.add(24, -9, 30, 5, hex("#4A2612"), { rr = 0.5, z = 6 })
	p.add(24, 9, 12, 12, hex("#E4003B"), { r = 3, z = 5 })
	p.add(24, 9, 5, 5, hex("#FFFFFF"), { r = 1.4, z = 6 })
	local steam: { Frame } = {}
	for i = 1, 6 do
		steam[i] = p.add(0, 0, 8, 8, hex("#FFFFFF"), { rr = 0.5, z = 7 })
	end
	return function(time: number)
		for i, puff in steam do
			local life = (time * 0.42 + i / 6) % 1
			p.move(puff, 24 + (i % 3 - 1) * 9 + math.sin(time * 1.6 + i * 2) * 4, -12 - life * 30)
			p.size(puff, 5 + life * 9, 5 + life * 9)
			puff.BackgroundTransparency = 0.35 + life * 0.65
		end
		local fall = time * 1.3 % 1
		p.move(drop, -9, 2 + fall * 9)
		local level = 4 + (time * 1.2 % 10)
		p.size(fill, 17, level)
		p.move(fill, -9, 17 - level / 2)
		lamp.BackgroundColor3 = if time % 1 < 0.6 then hex("#3DD68C") else hex("#1C6B45")
	end
end

function DRAW.Oak(p: Paint): Update
	local W, H = p.W, p.H
	p.add(0, 0, W, H, hex("#7CC6F0"), { to = hex("#DDF3FF") })
	local cloud = p.add(0, 0, 40, 14, hex("#FFFFFF"), { t = 1 })
	p.into(cloud, 20, 9, 40, 9, hex("#FFFFFF"), { rr = 0.5 })
	p.into(cloud, 16, 6, 16, 12, hex("#FFFFFF"), { rr = 0.5 })
	p.add(0, H / 2 - 7, W, 16, hex("#7DB34F"), { to = hex("#5C8F38") })
	p.add(-8, 26, 13, 44, hex("#7A5230"), { r = 2, to = hex("#5C3B20") })
	p.add(14, 9, 44, 6, hex("#6B4527"), { r = 3, z = 3 })
	for i, blob in
		{
			{ -22, -14, 42, "#3E7D2F" },
			{ 8, -22, 46, "#3E7D2F" },
			{ -8, -30, 40, "#4F9A3B" },
			{ -28, -24, 28, "#4F9A3B" },
			{ 22, -28, 30, "#5CAC45" },
			{ -4, -12, 30, "#5CAC45" },
		} :: { { any } }
	do
		p.add(
			blob[1],
			blob[2],
			blob[3],
			blob[3] * 0.72,
			hex(blob[4]),
			{ rr = 0.5, z = if i > 3 then 2 else 1 }
		)
	end
	-- Schnitzel
	local cat, dark = hex("#F08A2C"), hex("#C9661A")
	local tail = p.add(8, 16, 5, 26, cat, { t = 1, z = 4 })
	p.into(tail, 2.5, 13, 5, 20, cat, { rr = 0.5 })
	p.into(tail, 2.5, 21, 5, 5, hex("#FFFFFF"), { rr = 0.5, z = 2 })
	p.add(17, 1, 25, 13, cat, { rr = 0.5, z = 5 })
	for _, x in { 12, 17, 22 } do
		p.add(x, -3, 2.4, 5, dark, { r = 1, z = 6 })
	end
	local head = p.add(0, 0, 20, 20, cat, { t = 1, z = 7 })
	for _, x in { 5, 15 } do
		p.into(head, x, 5, 7, 7, cat, { rot = 45, r = 1 })
	end
	p.into(head, 10, 11, 18, 15, cat, { rr = 0.45, z = 2 })
	p.into(head, 10, 14.5, 8, 6, hex("#FFF1DE"), { rr = 0.5, z = 3 })
	p.into(head, 10, 12.6, 2.4, 1.8, hex("#D9566B"), { rr = 0.5, z = 4 })
	local eyes = { p.into(head, 6, 9.5, 3, 4, hex("#16331F"), { rr = 0.5, z = 4 }) }
	table.insert(eyes, p.into(head, 14, 9.5, 3, 4, hex("#16331F"), { rr = 0.5, z = 4 }))
	local rec = finder(p, true) :: Frame
	return function(time: number)
		p.move(cloud, (time * 4 + 30) % (W + 50) - W / 2 - 25, -H / 2 + 14)
		tail.Rotation = math.sin(time * 2.6) * 16
		p.move(head, 31, -6 + math.sin(time * 1.3) * 0.8)
		local open = if time % 3.1 < 0.14 then 0.6 else 4
		for _, eye in eyes do
			p.size(eye, 3, open)
		end
		rec.Visible = time % 1.2 < 0.7
	end
end

function DRAW.Mountain(p: Paint): Update
	local W, H = p.W, p.H
	p.add(0, 0, W, H, hex("#4A3A8C"), { to = hex("#FFB26B") })
	p.add(0, H * 0.18, W, H * 0.3, hex("#FF7E6B"), { fade = { 1, 0.45 } })
	local halo = p.add(0, 0, 40, 40, hex("#FFE08A"), { rr = 0.5, t = 0.7 })
	local sun = p.add(0, 0, 24, 24, hex("#FFF3C9"), { rr = 0.5 })
	local step = W / math.clamp(math.floor(W / 4.5), 20, 44)
	local function far(x: number): number
		return 34 + math.abs((x + 20) % 58 - 29) * 0.75 + math.abs((x + 7) % 23 - 11) * 0.5
	end
	local function peak(x: number): number
		return math.max(
			66 - math.abs(x + 14) * 1.35,
			52 - math.abs(x - 34) * 1.2,
			40 - math.abs(x + 58) * 0.9
		) + math.abs((x * 1.7) % 9 - 4.5) * 0.7
	end
	hills(p, step, 2, hex("#8A5C93"), far)
	hills(p, step, 3, hex("#4B3A63"), peak)
	for i = 0, math.ceil(W / step) - 1 do
		local x = -W / 2 + (i + 0.5) * step
		local tall = peak(x)
		local snow = tall - 45 + (i % 3) * 2
		if snow > 1.5 then
			p.add(x, H / 2 - tall + snow / 2, step + 1.4, snow, hex("#FFF4EE"), { z = 4 })
		end
	end
	hills(p, step, 5, hex("#20283A"), function(x)
		return 15 + math.sin(x * 0.09) * 4 + (x * 3.3 % 7) * 0.5
	end)
	local birds: { Frame } = {}
	for i = 1, 3 do
		local bird = p.add(0, 0, 10, 5, hex("#2B2240"), { t = 1, z = 6 })
		p.into(bird, 3, 2.5, 5, 1.3, hex("#2B2240"), { rot = 24 })
		p.into(bird, 7, 2.5, 5, 1.3, hex("#2B2240"), { rot = -24 })
		birds[i] = bird
	end
	return function(time: number)
		local y = -H * 0.2 + math.cos(time * 0.4) * 5
		p.move(sun, 30, y)
		p.move(halo, 30, y)
		local wide = 40 + math.sin(time * 1.5) * 4
		p.size(halo, wide, wide)
		for i, bird in birds do
			local x = (time * 7 + i * 11) % (W - 24) - W / 2 + 12
			p.move(bird, x, -30 - i * 4 + math.sin(time * 2 + i) * 2)
		end
	end
end

function DRAW.River(p: Paint): Update
	local W, H = p.W, p.H
	p.add(0, 0, W, H, hex("#6F8796"), { to = hex("#A9BDC7") })
	local rain: { Frame } = {}
	for i = 1, 14 do
		rain[i] = p.add(0, 0, 0.9, 7, hex("#E5F1F8"), { t = 0.35 })
	end
	hills(p, W / 20, 1, hex("#54705F"), function(x)
		return 50 + math.sin(x * 0.06) * 6
	end)
	-- the bridge
	p.add(0, -4, W, 8, hex("#C9B79C"), { z = 3 })
	p.add(0, -9, W, 2, hex("#8E7B62"), { z = 3 })
	for x = -math.floor(W / 40) * 20, W / 2, 20 do
		p.add(x, -7, 2, 6, hex("#8E7B62"), { z = 3 })
	end
	for _, x in { -46, 6, 58, -98, 110 } do
		p.add(x, 26, 10, 60, hex("#A8967B"), { z = 2 })
	end
	local water = p.add(0, 0, W, H, hex("#2F7FB8"), { to = hex("#14456E"), z = 4 })
	local waves: { Frame } = {}
	for i = 1, math.ceil(W / 14) + 2 do
		waves[i] = p.add(0, 0, 13, 5, hex("#7CC4EE"), { rr = 0.5, z = 5 })
	end
	-- the gauge
	p.add(38, 14, 12, 68, hex("#FFFFFF"), { r = 1, z = 6 })
	for i = 0, 6 do
		p.add(
			if i % 2 == 0 then 38 else 36,
			-14 + i * 9,
			if i % 2 == 0 then 12 else 7,
			3,
			hex("#E4003B"),
			{ z = 7 }
		)
	end
	local mark = p.add(50, 0, 9, 5, hex("#FFC83D"), { r = 1, z = 8 })
	return function(time: number)
		local top = 17 + math.sin(time * 0.7) * 5
		p.move(water, 0, top + H / 2)
		for i, wave in waves do
			local x = (i * 14 + time * 9) % (W + 28) - W / 2 - 14
			p.move(wave, x, top + math.sin(time * 2 + i * 1.3) * 1.2)
		end
		p.move(mark, 50, top)
		for i, line in rain do
			local x = (i * 37) % 100 / 100 * W - W / 2
			p.move(line, x, (i * 23 + time * 90) % (H * 0.55) - H / 2)
		end
	end
end

function Pictures.draw(parent: Instance, id: string, w: number, h: number): (Frame, Update)
	local paint = painter(parent, w, h)
	local draw = DRAW[id] or DRAW.Map
	local update = draw(paint)
	update(#id * 1.7)
	return paint.root, update
end

return Pictures
