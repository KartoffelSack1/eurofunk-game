--[[
A small Roblox runtime for lune: enough to run the real server and client scripts without Studio.
Server and client have their own DataModel, like in Roblox. Time is virtual: one frame() is 1/60 s.
Every property, event and method is checked against the type definitions (api.luau):
  - an unknown member or a value of the wrong type is an error, as in Roblox
  - a member that exists in Roblox but not here is an error that starts with [MOCK]: extend this file
]]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox") :: any
local serde = require("@lune/serde")
local Api = require("./api")

local V2, V3, CF, U2 = roblox.Vector2, roblox.Vector3, roblox.CFrame, roblox.UDim2
local realTypeof, realType = typeof, type

local Sim = {
	now = 0,
	frames = 0,
	errors = {} :: { any }, -- { file, line, message, trace, count, at }
	warnings = {} :: { any },
	deprecated = {} :: { [string]: number },
	deferred = false, -- SignalBehavior
	reverse = false, -- order in which handlers of one event run; Roblox does not promise any
	latency = 0.06,
	unknownKey = nil :: any,
	noPath = {} :: { [string]: number }, -- what PathfindingService could not reach
	studio = false,
	dataStoreAccess = true,
	dataStores = {} :: { [string]: { [string]: any } },
	onRequire = {} :: { [string]: (any) -> () },
	sources = {} :: { [string]: any },
}
local EPOCH = 1780000000

-- Random, the same in each run -------------------------------------------------------------------
local seed = 12345
function Sim.seed(n: number)
	seed = n
end
local function nextRandom(): number
	seed = (seed * 16807) % 2147483647
	return (seed - 1) / 2147483646
end

-- Problems ----------------------------------------------------------------------------------------
local cur: any = nil -- DataModel of the running script

local function clean(text: any): string
	local s = tostring(text)
	s = string.gsub(s, '%[string "([^"]+)"%]', "%1")
	s = string.gsub(s, "^<LuaError%(\n?", "")
	return (string.gsub(s, "\n?%[Stack Begin%].-%[Stack End%]\n?%)?>?", ""))
end
local function place(text: string): (string, number)
	for file, line in string.gmatch(text, "(src/[%w_%./]+):(%d+)") do
		return file, tonumber(line) :: number
	end
	return "?", 0
end
local function record(list: { any }, message: string, trace: string)
	message, trace = clean(message), clean(trace)
	local file, line = place(message)
	if file == "?" then
		file, line = place(trace)
	end
	for _, old in list do
		if old.message == message and old.file == file and old.line == line then
			old.count += 1
			return
		end
	end
	table.insert(list, {
		message = message,
		trace = trace,
		file = file,
		line = line,
		count = 1,
		at = Sim.now,
		side = if cur then cur.side else "?",
	})
end
function Sim.report(message: string) -- a finding of the mock itself
	record(Sim.errors, message, debug.traceback())
end
local function site(): string
	for level = 3, 12 do
		local source, line = debug.info(level, "sl")
		if source == nil then
			break
		end
		local file = string.match(clean(source), "src/[%w_%./]+")
		if file then
			return file .. ":" .. line
		end
	end
	return "sim"
end

-- Threads -----------------------------------------------------------------------------------------
type Timer = { at: number, seq: number, co: thread, args: any, dm: any, waited: number? }
local timers: { Timer } = {}
local deferredQueue: { any } = {}
local seq = 0
local threadDm: { [thread]: any } = setmetatable({}, { __mode = "k" }) :: any
local depth = 0 -- re-entrancy of events

local function resume(co: thread, dm: any, ...)
	if dm and dm.dead then
		return
	end
	local before = cur
	cur = dm
	local ok, problem = coroutine.resume(co, ...)
	cur = before
	if not ok then
		local keep = cur
		cur = dm
		record(Sim.errors, tostring(problem), debug.traceback(co))
		cur = keep
	end
end
local function toThread(f: any): thread
	if realType(f) == "thread" then
		return f
	end
	assert(
		realType(f) == "function",
		"invalid argument #1 (function or thread expected, got " .. realType(f) .. ")"
	)
	local co = coroutine.create(f)
	threadDm[co] = cur
	return co
end
local function schedule(at: number, co: thread, waited: number?, ...)
	seq += 1
	table.insert(
		timers,
		{ at = at, seq = seq, co = co, args = table.pack(...), dm = threadDm[co] or cur, waited = waited }
	)
end
local task_ = {}
function task_.spawn(f, ...)
	local co = toThread(f)
	resume(co, threadDm[co] or cur, ...)
	return co
end
function task_.defer(f, ...)
	local co = toThread(f)
	table.insert(deferredQueue, { co = co, args = table.pack(...), dm = threadDm[co] or cur })
	return co
end
function task_.delay(seconds, f, ...)
	assert(
		seconds == nil or (realType(seconds) == "number" and seconds == seconds),
		"task.delay: number expected"
	)
	local co = toThread(f)
	schedule(Sim.now + math.max(seconds or 0, 0), co, nil, ...)
	return co
end
function task_.wait(seconds)
	assert(
		seconds == nil or (realType(seconds) == "number" and seconds == seconds),
		"task.wait: number expected"
	)
	schedule(Sim.now + math.max(seconds or 0, 0), coroutine.running(), Sim.now)
	return coroutine.yield()
end
function task_.cancel(co)
	assert(realType(co) == "thread", "task.cancel: thread expected")
	local status = coroutine.status(co)
	if status == "running" or status == "normal" then
		error("cannot cancel thread", 2)
	end
	for i = #timers, 1, -1 do
		if timers[i].co == co then
			table.remove(timers, i)
		end
	end
	for i = #deferredQueue, 1, -1 do
		if deferredQueue[i].co == co then
			table.remove(deferredQueue, i)
		end
	end
	if status == "suspended" then
		coroutine.close(co)
	end
end
function task_.synchronize() end
function task_.desynchronize() end

local function flushDeferred()
	local rounds = 0
	while #deferredQueue > 0 do
		rounds += 1
		if rounds > 5000 then
			Sim.report("[SIM] task.defer never comes to an end")
			table.clear(deferredQueue)
			return
		end
		local item = table.remove(deferredQueue, 1)
		if item.conn and not item.conn.Connected and not item.always then
			continue
		end
		depth = item.depth or 0
		resume(item.co or coroutine.create(item.fn), item.dm, table.unpack(item.args, 1, item.args.n))
		depth = 0
	end
end
local function runTimers()
	local due: { Timer } = {}
	for i = #timers, 1, -1 do
		if timers[i].at <= Sim.now + 1e-9 then
			table.insert(due, table.remove(timers, i) :: Timer)
		end
	end
	table.sort(due, function(a, b)
		return if a.at == b.at then a.seq < b.seq else a.at < b.at
	end)
	for _, t in due do
		if coroutine.status(t.co) == "dead" then
			continue
		end -- cancelled by an earlier one
		if t.waited then
			resume(t.co, t.dm, Sim.now - t.waited)
		else
			resume(t.co, t.dm, table.unpack(t.args, 1, t.args.n))
		end
		flushDeferred()
	end
end

-- Enums: one table entry per item, so items can be table keys ----------------------------------------
local enums: { [string]: any } = {}
local enumKeys: { [any]: any } = {}
local function enumItem(kind: string, name: string): any
	local list = enums[kind]
	if not list then
		list = {}
		enums[kind] = list
	end
	local item = list[name]
	if item == nil then
		if kind == "KeyCode" and name == "Unknown" then -- lune leaves this one out
			item = Sim.unknownKey
		else
			item = roblox.Enum[kind][name]
		end
		list[name] = item
	end
	return item
end
local function enumKindOf(item: any): string
	return (string.gsub(tostring(item.EnumType), "^Enum%.", ""))
end
local function intern(item: any): any
	return enumItem(enumKindOf(item), item.Name)
end
local function enumTable(kind: string): any
	local ok = pcall(function()
		return roblox.Enum[kind]
	end)
	if not ok then
		error(kind .. ' is not a valid member of "Enum"', 3)
	end
	return setmetatable({}, {
		__index = function(_, name)
			if name == "GetEnumItems" then
				return function()
					local result = {}
					for i, item in roblox.Enum[kind]:GetEnumItems() do
						result[i] = intern(item)
					end
					return result
				end
			end
			local found, item = pcall(enumItem, kind, name)
			if not found then
				error(`{name} is not a valid member of "Enum.{kind}"`, 2)
			end
			return item
		end,
		__newindex = function()
			error("Enum is read only", 2)
		end,
		__tostring = function()
			return "Enum." .. kind
		end,
		__simtype = "Enum",
	})
end
local Enum_ = setmetatable({}, {
	__index = function(_, kind)
		enumKeys[kind] = enumKeys[kind] or enumTable(kind)
		return enumKeys[kind]
	end,
	__simtype = "Enums",
}) :: any
local E = Enum_

local function typeof_(value: any): string
	if realType(value) == "table" then
		local meta = getmetatable(value)
		local name = realType(meta) == "table" and rawget(meta, "__simtype")
		if name then
			return name
		end
	end
	return realTypeof(value)
end
local function type_(value: any): string
	local kind = realType(value)
	if kind == "table" then
		local meta = getmetatable(value)
		if realType(meta) == "table" and rawget(meta, "__simtype") then
			return "userdata"
		end
	elseif kind == "userdata" and realTypeof(value) == "Vector3" then
		return "vector"
	end
	return kind
end

-- A plain object with a fixed list of fields, for the small Roblox data types
local function strict(typeName: string, fields: { [string]: any }, writable: { [string]: string }?): any
	return setmetatable({}, {
		__simtype = typeName,
		__index = function(_, key)
			local value = fields[key]
			if value == nil and not (writable and writable[key]) then
				error(`{key} is not a valid member of {typeName}`, 2)
			end
			return value
		end,
		__newindex = function(_, key, value)
			local wanted = writable and writable[key]
			if not wanted then
				error(`{key} of {typeName} cannot be assigned to`, 2)
			end
			if typeof_(value) ~= wanted then
				error(`{typeName}.{key}: {wanted} expected, got {typeof_(value)}`, 2)
			end
			fields[key] = value
		end,
		__tostring = function()
			return typeName
		end,
	})
end

Sim.unknownKey = strict("EnumItem", { Name = "Unknown", Value = 0, EnumType = "Enum.KeyCode" })

-- Events ------------------------------------------------------------------------------------------
Sim.connections = {} :: { [any]: string } -- live connection -> where it was made
local Conn = { __simtype = "RBXScriptConnection" } :: any
Conn.__index = function(self, key)
	if key == "Connected" then
		return rawget(self, "_on")
	end
	if key == "Disconnect" then
		return Conn.Disconnect
	end
	error(`{key} is not a valid member of RBXScriptConnection`, 2)
end
Conn.__newindex = function(_, key)
	error(`{key} of RBXScriptConnection cannot be assigned to`, 2)
end
function Conn.Disconnect(self)
	if self._on then
		rawset(self, "_on", false)
		local i = table.find(self._signal.list, self)
		if i then
			table.remove(self._signal.list, i)
		end
		Sim.connections[self] = nil
	end
end
local Signal = { __simtype = "RBXScriptSignal" } :: any
local signalMethods = {} :: any
Signal.__index = function(_, key)
	return signalMethods[key] or error(`{key} is not a valid member of RBXScriptSignal`, 2)
end
local function newSignal(name: string): any
	return setmetatable({ list = {}, waiting = {}, queue = false, name = name }, Signal)
end
local function connect(signal: any, fn: any, once: boolean): any
	if realType(fn) ~= "function" then
		error(`Attempt to connect failed: Passed value is not a function ({signal.name})`, 3)
	end
	local conn =
		setmetatable({ _on = true, _fn = fn, _signal = signal, _dm = cur or false, _once = once }, Conn)
	table.insert(signal.list, conn)
	Sim.connections[conn] = site() .. " " .. signal.name
	local queue = signal.queue
	if queue and #queue > 0 then -- remote events wait for the first listener
		signal.queue = {}
		for _, args in queue do
			signal:_fire(table.unpack(args, 1, args.n))
		end
	end
	return conn
end
function signalMethods.Connect(self, fn)
	return connect(self, fn, false)
end
function signalMethods.Once(self, fn)
	return connect(self, fn, true)
end
function signalMethods.Wait(self)
	table.insert(self.waiting, { co = coroutine.running(), dm = cur })
	return coroutine.yield()
end
function signalMethods._fire(self, ...)
	if self.queue and #self.list == 0 and #self.waiting == 0 then
		table.insert(self.queue, table.pack(...))
		return
	end
	local limit = if Sim.deferred then 10 else 80
	if depth >= limit then
		Sim.report(`Maximum event re-entrancy depth exceeded for {self.name}`)
		return
	end
	local waiting = self.waiting
	if #waiting > 0 then
		self.waiting = {}
		for _, item in waiting do
			if Sim.deferred then
				table.insert(
					deferredQueue,
					{ co = item.co, args = table.pack(...), dm = item.dm, depth = depth + 1 }
				)
			else
				resume(item.co, item.dm, ...)
			end
		end
	end
	if #self.list == 0 then
		return
	end
	local list = table.clone(self.list)
	local from, to, step = 1, #list, 1
	if Sim.reverse then
		from, to, step = #list, 1, -1
	end
	for i = from, to, step do
		local conn = list[i]
		if not conn._on then
			continue
		end
		if conn._once then
			conn:Disconnect()
		end
		if Sim.deferred then
			table.insert(deferredQueue, {
				fn = conn._fn,
				conn = conn,
				always = conn._once,
				args = table.pack(...),
				dm = conn._dm,
				depth = depth + 1,
			})
		else
			depth += 1
			resume(coroutine.create(conn._fn), conn._dm, ...)
			depth -= 1
		end
	end
end

-- Instances ---------------------------------------------------------------------------------------
local NIL = {}
local Inst = { __simtype = "Instance" } :: any
local methods: { [string]: { [string]: any } } = {} -- class -> name -> function
local getters: { [string]: { [string]: (any) -> any } } = {}
local setters: { [string]: { [string]: (any, any) -> () } } = {}
local function group(store: any, class: string): any
	assert(Api.class(class), "no class " .. class)
	store[class] = store[class] or {}
	return store[class]
end
-- what lune does not know a default for
local FALLBACK: { [string]: any } = {
	["GetTextBoundsParams.Text"] = "",
	["GetTextBoundsParams.Size"] = 20,
	["GetTextBoundsParams.Width"] = 0,
	["GetTextBoundsParams.RichText"] = false,
	["BasePart.AssemblyLinearVelocity"] = V3.new(),
	["BasePart.AssemblyAngularVelocity"] = V3.new(),
	["Humanoid.Health"] = 100,
	["Humanoid.Sit"] = false,
	["Humanoid.FloorMaterial"] = NIL,
	["Humanoid.MoveDirection"] = V3.new(),
	["Humanoid.SeatPart"] = NIL,
	["Workspace.CurrentCamera"] = NIL,
	["Camera.ViewportSize"] = V2.new(1280, 720),
	["Player.Character"] = NIL,
	["Player.UserId"] = 0,
	["Player.DisplayName"] = "Player",
	["Player.RespawnLocation"] = NIL,
	["Players.LocalPlayer"] = NIL,
	["Players.RespawnTime"] = 5,
	["Players.CharacterAutoLoads"] = true,
	["Players.MaxPlayers"] = 12,
	["PlayerGui.ScreenOrientation"] = "ScreenOrientation.Sensor",
	["UserInputService.TouchEnabled"] = false,
	["UserInputService.KeyboardEnabled"] = true,
	["UserInputService.MouseEnabled"] = true,
	["UserInputService.GamepadEnabled"] = false,
	["UserInputService.MouseBehavior"] = "MouseBehavior.Default",
	["UserInputService.MouseIconEnabled"] = true,
	["GuiService.ReducedMotionEnabled"] = false,
	["GuiService.TouchControlsEnabled"] = true,
	["GuiService.MenuIsOpen"] = false,
	["GuiService.SelectedObject"] = NIL,
	["GuiService.PreferredTransparency"] = 1,
	["InputObject.Delta"] = V3.new(),
	["InputObject.KeyCode"] = "KeyCode.Unknown",
	["Sound.TimeLength"] = 1,
	["Sound.IsLoaded"] = true,
	["Sound.IsPlaying"] = false,
	["Sound.IsPaused"] = false,
	["Sound.TimePosition"] = 0,
	["Path.Status"] = "PathStatus.NoPath",
	["Tween.PlaybackState"] = "PlaybackState.Begin",
	["DataModel.PlaceId"] = 1,
	["DataModel.GameId"] = 1,
	["DataModel.JobId"] = "sim-job",
	["DataModel.PlaceVersion"] = 1,
	["DataModel.PrivateServerId"] = "",
	["DataModel.CreatorId"] = 1,
	["GuiButton.Style"] = "ButtonStyle.Custom",
	["GuiObject.GuiState"] = "GuiState.Idle",
}
local READ_ONLY = {}
for name in
	string.gmatch(
		"ClassName AbsoluteSize AbsolutePosition AbsoluteRotation AbsoluteCanvasSize AbsoluteWindowSize AbsoluteContentSize TextBounds TextFits TouchEnabled KeyboardEnabled MouseEnabled LocalPlayer ViewportSize IsPlaying IsLoaded TimeLength AssemblyMass Mass PlaybackState TweenInfo JobId PlaceId ReducedMotionEnabled ExtentsSize",
		"%S+"
	)
do
	READ_ONLY[name] = true
end
Sim.internal = false -- true while the mock itself writes a read-only property

local newInstance: (string, any, any) -> any

local function lookup(class: any, store: any, key: string): any
	local name: string? = class.name
	while name do
		local found = store[name] and store[name][key]
		if found ~= nil then
			return found
		end
		name = (Api.class(name) :: any).parent
	end
	return nil
end
local cacheMethods: { [any]: { [string]: any } } = {}
local function find(class: any, store: any, key: string): any
	local cache = cacheMethods[store]
	if not cache then
		cache = {}
		cacheMethods[store] = cache
	end
	local id = class.name .. "." .. key
	local hit = cache[id]
	if hit == nil then
		hit = lookup(class, store, key) or false
		cache[id] = hit
	end
	return hit
end

local defaults: { [string]: any } = {}
local prototypes: { [string]: any } = {}
local function fromLune(o: any, value: any): any
	local kind = realTypeof(value)
	if value == nil then
		return NIL
	end
	if kind == "EnumItem" then
		return intern(value)
	end
	if kind == "Instance" then -- a reference inside a map file
		local root = o
		while root._parent do
			root = root._parent
		end
		local function search(at: any): any
			if at._src == value then
				return at
			end
			for _, kid in at._kids do
				local hit = search(kid)
				if hit then
					return hit
				end
			end
			return nil
		end
		return search(o) or search(root) or NIL
	end
	return value
end
local function default(o: any, key: string): any
	local class = o._class
	if o._src then
		local ok, value = pcall(function()
			return o._src[key]
		end)
		if ok then
			return fromLune(o, value)
		end
	end
	local id = class.name .. "." .. key
	local known = defaults[id]
	if known ~= nil then
		return known
	end
	local name: string? = class.name
	while name do
		local fallback = FALLBACK[name .. "." .. key]
		if fallback ~= nil then
			if realType(fallback) == "string" then
				local kind, item = string.match(fallback, "^(%w+)%.(%w+)$")
				if kind then
					fallback = enumItem(kind, item)
				end
			end
			defaults[id] = fallback
			return fallback
		end
		name = (Api.class(name) :: any).parent
	end
	local proto = prototypes[class.name]
	if proto == nil then
		local ok, made = pcall(roblox.Instance.new, class.name)
		proto = if ok then made else false
		prototypes[class.name] = proto
	end
	if proto then
		local ok, value = pcall(function()
			return proto[key]
		end)
		if ok then
			local converted = fromLune(o, value)
			defaults[id] = converted
			return converted
		end
	end
	error(`[MOCK] no default value for {id}`, 0)
end

local function fullName(o: any): string
	local names = {}
	local at = o
	while at and at._parent do
		table.insert(names, 1, at._name)
		at = at._parent
	end
	if #names == 0 then
		return o._name
	end
	return table.concat(names, ".")
end

local function matches(kind: string, value: any): (boolean, any)
	local optional = string.sub(kind, -1) == "?"
	if optional then
		kind = string.gsub(kind, "^%(?(.-)%)?%?$", "%1")
	end
	if value == nil then
		local isClass = Api.classes[kind] ~= nil and Api.isA(kind, "Instance")
		return optional or isClass, nil
	end
	local got = typeof_(value)
	if kind == "number" then
		if got == "number" and value ~= value then
			Sim.report("[SIM] NaN written to a property")
		end
		return got == "number", value
	elseif kind == "boolean" then
		return got == "boolean", value
	elseif kind == "string" then
		if got == "number" then
			return true, tostring(value)
		end
		return got == "string", value
	end
	local enum = string.match(kind, "^Enum(%w+)$")
	if enum then
		if got == "EnumItem" then
			return enumKindOf(value) == enum, value
		end
		if got == "string" then
			local ok, item = pcall(enumItem, enum, value)
			return ok, if ok then item else nil
		end
		return false, nil
	end
	local class = Api.classes[kind]
	if class and Api.isA(kind, "Instance") then
		return got == "Instance" and Api.isA(value._class.name, kind), value
	elseif class and got ~= kind then
		return (kind == "Content" or kind == "ContentId") and got == "string", value
	elseif class then
		local x = if got == "UDim2"
			then value.X.Offset + value.Y.Offset + value.X.Scale + value.Y.Scale
			elseif got == "Vector3" or got == "CFrame" then value.X + value.Y + value.Z
			elseif got == "Vector2" then value.X + value.Y
			else 0
		if x ~= x then
			Sim.report("[SIM] NaN written to a property")
		end
	end
	return true, value -- types the definitions do not explain
end

local function fire(o: any, event: string, ...)
	local signal = o._events[event]
	if signal then
		signal:_fire(...)
	end
end
Sim.fire = fire
local function changed(o: any, key: string)
	local signal = o._changed[key]
	if signal then
		signal:_fire()
	end
	if o._events.Changed then
		fire(o, "Changed", key)
	end
end

local function read(o: any, key: string): any
	local value = o._props[key]
	if value == nil then
		local getter = find(o._class, getters, key)
		if getter then
			return getter(o)
		end
		value = default(o, key)
		o._props[key] = value
	end
	if value == NIL then
		return nil
	end
	return value
end

local GEOMETRY = { CFrame = true, Size = true, CanCollide = true, PassThrough = true }
local function write(o: any, key: string, value: any)
	local setter = find(o._class, setters, key)
	if setter then
		setter(o, value)
		return
	end
	local old = o._props[key]
	if old == nil then
		local ok, was = pcall(read, o, key)
		old = if ok then was else nil
	elseif old == NIL then
		old = nil
	end
	o._props[key] = if value == nil then NIL else value
	if GEOMETRY[key] then
		o._box = false
		if o._dm then
			o._dm.geometry += 1
		end
	end
	if old ~= value then
		changed(o, key)
	end
end
Sim.write = write

local setParent: (any, any) -> ()

Inst.__index = function(o, key)
	if key == "Parent" then
		return o._parent or nil
	end
	if key == "Name" then
		return o._name
	end
	if key == "ClassName" then
		return o._class.name
	end
	if realType(key) ~= "string" then
		error(`invalid argument #2 (string expected, got {typeof_(key)})`, 2)
	end
	local member = o._class.all[key]
	if member then
		if member.deprecated then
			local at = `{o._class.name}.{key} at {site()}`
			Sim.deprecated[at] = (Sim.deprecated[at] or 0) + 1
		end
		if member.kind == "f" then
			local method = find(o._class, methods, key)
			if not method then
				error(`[MOCK] {o._class.name}:{key}() is not implemented`, 2)
			end
			return method
		elseif member.kind == "e" then
			local signal = o._events[key]
			if not signal then
				signal = newSignal(o._class.name .. "." .. key)
				if key == "OnClientEvent" or key == "OnServerEvent" then
					signal.queue = {}
				end
				o._events[key] = signal
			end
			return signal
		end
		local ok, value = pcall(read, o, key)
		if not ok then
			error(clean(value), 2)
		end
		return value
	end
	for _, kid in o._kids do
		if kid._name == key then
			return kid
		end
	end
	error(`{key} is not a valid member of {o._class.name} "{fullName(o)}"`, 2)
end
Inst.__newindex = function(o, key, value)
	if key == "Parent" then
		if value ~= nil and typeof_(value) ~= "Instance" then
			error(`invalid argument #3 (Instance expected, got {typeof_(value)})`, 2)
		end
		local ok, problem = pcall(setParent, o, value)
		if not ok then
			error(clean(problem), 2)
		end
		return
	elseif key == "Name" then
		if realType(value) ~= "string" then
			error("Name: string expected", 2)
		end
		o._name = value
		changed(o, "Name")
		return
	end
	local member = o._class.all[key]
	if not member then
		error(`{tostring(key)} is not a valid member of {o._class.name} "{fullName(o)}"`, 2)
	elseif member.kind ~= "p" or (READ_ONLY[key] and not Sim.internal) then
		error(`Unable to assign property {key}. Property is read only`, 2)
	end
	if member.deprecated then
		local at = `{o._class.name}.{key} at {site()}`
		Sim.deprecated[at] = (Sim.deprecated[at] or 0) + 1
	end
	local ok, converted = matches(member.type, value)
	if not ok then
		error(
			`Unable to assign property {key} of {o._class.name}. {member.type} expected, got {typeof_(value)} ({tostring(
				value
			)})`,
			2
		)
	end
	write(o, key, converted)
end
Inst.__tostring = function(o)
	return o._name
end

function newInstance(class: string, dm: any, src: any): any
	local def = Api.class(class)
	if not def then
		error(`Unable to create an Instance of type "{class}"`, 0)
	end
	return setmetatable({
		_class = def,
		_dm = dm or false,
		_src = src or false,
		_name = class,
		_parent = false,
		_props = {},
		_kids = {},
		_events = {},
		_changed = {},
		_attributes = {},
		_tags = {},
		_dead = false,
		_live = false,
		_box = false,
		_data = false,
		_run = 0,
		_character = false,
		_onPivot = false,
		_onDied = false,
		_client = false,
		_kicked = false,
	}, Inst)
end
Sim.make = function(class: string, dm: any, name: string?, parent: any): any
	local o = newInstance(class, dm, nil)
	if name then
		o._name = name
	end
	if parent then
		setParent(o, parent)
	end
	return o
end

-- tags and parts are indexed while an instance is inside its game
local function enter(o: any, dm: any, live: boolean)
	o._live = live
	o._dm = dm
	for tag in o._tags do
		local list = dm.tags[tag]
		if not list then
			list = {}
			dm.tags[tag] = list
		end
		if live then
			table.insert(list, o)
			local signal = dm.tagAdded[tag]
			if signal then
				signal:_fire(o)
			end
		else
			local i = table.find(list, o)
			if i then
				table.remove(list, i)
			end
			local signal = dm.tagRemoved[tag]
			if signal then
				signal:_fire(o)
			end
		end
	end
	if o._class.chain.BasePart then
		dm.parts[o] = if live then true else nil
		dm.geometry += 1
	elseif o._class.name == "ProximityPrompt" then
		dm.prompts[o] = if live then true else nil
	end
	for _, kid in o._kids do
		enter(kid, dm, live)
	end
end
local function climb(o: any, event: string, inst: any)
	local at = o
	while at do
		if at._events[event] then
			at._events[event]:_fire(inst)
		end
		at = at._parent
	end
end
local function ancestry(o: any, child: any, parent: any)
	fire(o, "AncestryChanged", child, parent)
	for _, kid in table.clone(o._kids) do
		ancestry(kid, child, parent)
	end
end
function setParent(o: any, new: any)
	local old = o._parent
	new = new or false
	if old == new then
		return
	end
	if o._dead then
		error(
			`The Parent property of {o._name} is locked, current parent: NULL, new parent {if new
				then new._name
				else "NULL"}`,
			0
		)
	end
	local at = new
	while at do
		if at == o then
			error(`Attempt to set {o._name} as its own ancestor`, 0)
		end
		at = at._parent
	end
	if old then
		climb(old, "DescendantRemoving", o)
		table.remove(old._kids, table.find(old._kids, o))
		if old._events.ChildRemoved then
			fire(old, "ChildRemoved", o)
		end
	end
	o._parent = new
	if new then
		table.insert(new._kids, o)
	end
	local dm = if new then new._dm else o._dm
	local live = new and new._live or false
	if live ~= o._live then
		enter(o, dm, live)
	end
	if new then
		if new._events.ChildAdded then
			fire(new, "ChildAdded", o)
		end
		climb(new, "DescendantAdded", o)
	end
	changed(o, "Parent")
	ancestry(o, o, new or nil)
end
Sim.setParent = setParent

local function descendants(o: any): { any }
	local result = {}
	local function walk(at: any)
		for _, kid in at._kids do
			table.insert(result, kid)
			walk(kid)
		end
	end
	walk(o)
	return result
end
Sim.descendants = descendants

local function knownClass(name: any)
	if realType(name) ~= "string" or not Api.class(name) then
		Sim.report(`[SIM] "{tostring(name)}" is no Roblox class, so this check is never true`)
	end
end

do -- Instance
	local I = group(methods, "Instance")
	function I.IsA(o, name)
		knownClass(name)
		return o._class.chain[name] == true
	end
	Api.classes.Object.own.IsA = Api.classes.Object.own.IsA
		or { kind = "f", type = "function", deprecated = false }
	function I.GetFullName(o)
		return fullName(o)
	end
	function I.GetChildren(o)
		return table.clone(o._kids)
	end
	function I.GetDescendants(o)
		return descendants(o)
	end
	function I.FindFirstChild(o, name, deep)
		assert(realType(name) == "string", "Argument 1 missing or nil")
		for _, kid in o._kids do
			if kid._name == name then
				return kid
			end
		end
		if deep then
			for _, kid in o._kids do
				local hit = I.FindFirstChild(kid, name, true)
				if hit then
					return hit
				end
			end
		end
		return nil
	end
	I.FindFirstDescendant = function(o, name)
		return I.FindFirstChild(o, name, true)
	end
	function I.FindFirstChildOfClass(o, class)
		knownClass(class)
		for _, kid in o._kids do
			if kid._class.name == class then
				return kid
			end
		end
		return nil
	end
	function I.FindFirstChildWhichIsA(o, class, deep)
		knownClass(class)
		for _, kid in if deep then descendants(o) else o._kids do
			if kid._class.chain[class] then
				return kid
			end
		end
		return nil
	end
	local function ancestor(o, test)
		local at = o._parent
		while at do
			if test(at) then
				return at
			end
			at = at._parent
		end
		return nil
	end
	function I.FindFirstAncestor(o, name)
		return ancestor(o, function(a)
			return a._name == name
		end)
	end
	function I.FindFirstAncestorOfClass(o, class)
		knownClass(class)
		return ancestor(o, function(a)
			return a._class.name == class
		end)
	end
	function I.FindFirstAncestorWhichIsA(o, class)
		knownClass(class)
		return ancestor(o, function(a)
			return a._class.chain[class]
		end)
	end
	function I.IsDescendantOf(o, other)
		return ancestor(o, function(a)
			return a == other
		end) ~= nil
	end
	function I.IsAncestorOf(o, other)
		return ancestor(other, function(a)
			return a == o
		end) ~= nil
	end
	function I.WaitForChild(o, name, timeout)
		assert(realType(name) == "string", "Argument 1 missing or nil")
		local start, warned = Sim.now, false
		while true do
			local hit = I.FindFirstChild(o, name)
			if hit then
				return hit
			end
			if timeout and Sim.now - start >= timeout then
				return nil
			end
			if not timeout and not warned and Sim.now - start > 5 then
				warned = true
				record(
					Sim.warnings,
					`Infinite yield possible on '{fullName(o)}:WaitForChild("{name}")'`,
					debug.traceback()
				)
			end
			task_.wait()
		end
	end
	function I.GetPropertyChangedSignal(o, key)
		local member = o._class.all[key]
		if not member or member.kind ~= "p" then
			error(`{tostring(key)} is not a valid property name.`, 2)
		end
		local signal = o._changed[key]
		if not signal then
			signal = newSignal(o._class.name .. "." .. key .. " changed")
			o._changed[key] = signal
			if string.sub(key, 1, 8) == "Absolute" then
				table.insert(o._dm.layoutWatch, { inst = o, key = key, last = read(o, key), signal = signal })
			end
		end
		return signal
	end
	local ALLOWED = {
		string = 1,
		number = 1,
		boolean = 1,
		UDim = 1,
		UDim2 = 1,
		BrickColor = 1,
		Color3 = 1,
		Vector2 = 1,
		Vector3 = 1,
		CFrame = 1,
		NumberSequence = 1,
		ColorSequence = 1,
		NumberRange = 1,
		Rect = 1,
		Font = 1,
		EnumItem = 1,
	}
	function I.SetAttribute(o, name, value)
		assert(realType(name) == "string" and string.match(name, "^[%w_]+$"), "bad attribute name")
		if value ~= nil and not ALLOWED[typeof_(value)] then
			error(`{typeof_(value)} is not a supported attribute type`, 2)
		end
		if o._attributes[name] == value then
			return
		end
		o._attributes[name] = value
		fire(o, "AttributeChanged", name)
		local signal = o._changed["@" .. name]
		if signal then
			signal:_fire()
		end
	end
	function I.GetAttribute(o, name)
		assert(realType(name) == "string", "attribute name expected")
		return o._attributes[name]
	end
	function I.GetAttributes(o)
		return table.clone(o._attributes)
	end
	function I.GetAttributeChangedSignal(o, name)
		o._changed["@" .. name] = o._changed["@" .. name] or newSignal("attribute " .. name)
		return o._changed["@" .. name]
	end
	function I.HasTag(o, tag)
		return o._tags[tag] == true
	end
	function I.GetTags(o)
		local result = {}
		for tag in o._tags do
			table.insert(result, tag)
		end
		return result
	end
	function I.AddTag(o, tag)
		if o._tags[tag] then
			return
		end
		local live, dm = o._live, o._dm
		local others = o._tags
		o._tags = { [tag] = true }
		if live then
			dm.tags[tag] = dm.tags[tag] or {}
			table.insert(dm.tags[tag], o)
			if dm.tagAdded[tag] then
				dm.tagAdded[tag]:_fire(o)
			end
		end
		others[tag] = true
		o._tags = others
	end
	function I.RemoveTag(o, tag)
		if o._tags[tag] and o._live then
			local list = o._dm.tags[tag]
			table.remove(list, table.find(list, o))
			if o._dm.tagRemoved[tag] then
				o._dm.tagRemoved[tag]:_fire(o)
			end
		end
		o._tags[tag] = nil
	end
	local function drop(o)
		for _, store in { o._events, o._changed } do
			for _, signal in store do
				for _, conn in table.clone(signal.list) do
					conn:Disconnect()
				end
			end
		end
	end
	function I.Destroy(o)
		if o._dead then
			return
		end
		local signal = o._events.Destroying
		if signal then -- these handlers always still run
			local deferred = Sim.deferred
			Sim.deferred = false
			signal:_fire()
			Sim.deferred = deferred
		end
		setParent(o, nil)
		o._dead = true
		for _, kid in table.clone(o._kids) do
			I.Destroy(kid)
		end
		drop(o)
	end
	function I.ClearAllChildren(o)
		for _, kid in table.clone(o._kids) do
			I.Destroy(kid)
		end
	end
	function I.Clone(o)
		local pairsOf = {}
		local function copy(from)
			local new = newInstance(from._class.name, from._dm, from._src)
			new._name = from._name
			new._props = table.clone(from._props)
			new._attributes = table.clone(from._attributes)
			new._tags = table.clone(from._tags)
			new._data = from._data
			pairsOf[from] = new
			for _, kid in from._kids do
				setParent(copy(kid), new)
			end
			return new
		end
		local result = copy(o)
		for _, new in pairsOf do
			for key, value in new._props do
				if realType(value) == "table" and pairsOf[value] then
					new._props[key] = pairsOf[value]
				end
			end
		end
		return result
	end
end

-- Parts and models --------------------------------------------------------------------------------
local function moveCFrame(o: any, cf: any)
	write(o, "CFrame", cf)
end
local function boxOf(o: any): any -- numbers only, for fast tests
	local box = o._box
	if not box then
		local cf, size = read(o, "CFrame"), read(o, "Size")
		local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
		local hx, hy, hz = size.X / 2, size.Y / 2, size.Z / 2
		box = {
			x = x,
			y = y,
			z = z,
			a = a,
			b = b,
			c = c,
			d = d,
			e = e,
			f = f,
			g = g,
			h = h,
			i = i,
			hx = hx,
			hy = hy,
			hz = hz,
			ex = math.abs(a) * hx + math.abs(b) * hy + math.abs(c) * hz,
			ey = math.abs(d) * hx + math.abs(e) * hy + math.abs(f) * hz,
			ez = math.abs(g) * hx + math.abs(h) * hy + math.abs(i) * hz,
			collide = read(o, "CanCollide"),
			query = read(o, "CanQuery"),
		}
		o._box = box
	end
	return box
end
Sim.boxOf = boxOf
do
	local g, s = group(getters, "BasePart"), group(setters, "BasePart")
	g.Position = function(o)
		return read(o, "CFrame").Position
	end
	g.Rotation = function(o)
		local x, y, z = read(o, "CFrame"):ToEulerAnglesXYZ()
		return V3.new(math.deg(x), math.deg(y), math.deg(z))
	end
	g.Orientation = function(o)
		local x, y, z = read(o, "CFrame"):ToOrientation()
		return V3.new(math.deg(x), math.deg(y), math.deg(z))
	end
	g.AssemblyRootPart = function(o)
		return o
	end
	s.Position = function(o, p)
		moveCFrame(o, CF.new(p) * read(o, "CFrame").Rotation)
	end
	s.Orientation = function(o, r)
		moveCFrame(
			o,
			CF.new(read(o, "CFrame").Position)
				* CF.fromOrientation(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
		)
	end
	g.BrickColor = function(o)
		error("[MOCK] BrickColor")
	end

	local a, b = group(getters, "Attachment"), group(setters, "Attachment")
	local function base(o)
		local at = o._parent
		return if at and at._class.chain.BasePart
			then read(at, "CFrame")
			elseif at and at._class.name == "Attachment" then a.WorldCFrame(at)
			else CF.new()
	end
	a.Position = function(o)
		return read(o, "CFrame").Position
	end
	a.WorldCFrame = function(o)
		return base(o) * read(o, "CFrame")
	end
	a.WorldPosition = function(o)
		return a.WorldCFrame(o).Position
	end
	b.Position = function(o, p)
		write(o, "CFrame", CF.new(p) * read(o, "CFrame").Rotation)
	end
	b.WorldCFrame = function(o, c)
		write(o, "CFrame", base(o):Inverse() * c)
	end
	b.WorldPosition = function(o, p)
		if not o._parent then
			Sim.report("[SIM] Attachment.WorldPosition set without a parent")
		end
		b.Position(o, base(o):PointToObjectSpace(p))
	end

	local P = group(methods, "PVInstance")
	local function bounds(o): (any, any)
		local parts = {}
		for _, d in descendants(o) do
			if d._class.chain.BasePart then
				table.insert(parts, d)
			end
		end
		local primary = read(o, "PrimaryPart")
		if #parts == 0 then
			return CF.new(), V3.new()
		end
		local frame = if primary then read(primary, "CFrame").Rotation else CF.new()
		local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
		for _, part in parts do
			local cf, size = frame:Inverse() * read(part, "CFrame"), read(part, "Size")
			local x, y, z, m11, m12, m13, m21, m22, m23, m31, m32, m33 = cf:GetComponents()
			local e = {
				math.abs(m11) * size.X + math.abs(m12) * size.Y + math.abs(m13) * size.Z,
				math.abs(m21) * size.X + math.abs(m22) * size.Y + math.abs(m23) * size.Z,
				math.abs(m31) * size.X + math.abs(m32) * size.Y + math.abs(m33) * size.Z,
			}
			for i, v in { x, y, z } do
				lo[i], hi[i] = math.min(lo[i], v - e[i] / 2), math.max(hi[i], v + e[i] / 2)
			end
		end
		local size = V3.new(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3])
		return frame * CF.new((hi[1] + lo[1]) / 2, (hi[2] + lo[2]) / 2, (hi[3] + lo[3]) / 2), size
	end
	function P.GetPivot(o)
		if o._class.chain.BasePart then
			return read(o, "CFrame") * read(o, "PivotOffset")
		end
		local primary = read(o, "PrimaryPart")
		if primary then
			return P.GetPivot(primary)
		end
		local ok, pivot = pcall(function()
			return o._src and o._src.WorldPivot
		end)
		if o._props._pivot then
			return o._props._pivot
		end
		return if ok and pivot then pivot else (bounds(o))
	end
	function P.PivotTo(o, target)
		assert(typeof_(target) == "CFrame", "PivotTo: CFrame expected")
		local from = P.GetPivot(o)
		if o._class.chain.BasePart then
			moveCFrame(o, target * read(o, "PivotOffset"):Inverse())
			return
		end
		local back = from:Inverse()
		-- like Roblox: the offsets are remembered, so a model that turns for hours does not fall apart
		local known = o._props._offsets or setmetatable({}, { __mode = "k" })
		o._props._offsets = known
		for _, d in descendants(o) do
			if d._class.chain.BasePart then
				local now, old = read(d, "CFrame"), known[d]
				local offset = if old and old.at == now and old.from == from then old.offset else back * now
				local goal = target * offset
				moveCFrame(d, goal)
				known[d] = { offset = offset, at = read(d, "CFrame"), from = target }
			end
		end
		o._props._pivot = target
		if o._onPivot then
			o._onPivot(target)
		end
	end
	local M = group(methods, "Model")
	function M.GetBoundingBox(o)
		return bounds(o)
	end
	function M.GetExtentsSize(o)
		local _, size = bounds(o)
		return size
	end
	function M.MoveTo(o, p)
		P.PivotTo(o, CF.new(p) * P.GetPivot(o).Rotation)
	end
	local S = group(setters, "Model")
	S.PrimaryPart = function(o, part)
		if part and not methods.Instance.IsDescendantOf(part, o) then
			Sim.report("[SIM] PrimaryPart is outside of its model")
		end
		o._props.PrimaryPart = part or NIL
	end
end

-- Raycast: every part is a box (wedges too)
local function rayBox(
	box: any,
	ox: number,
	oy: number,
	oz: number,
	dx: number,
	dy: number,
	dz: number
): (number?, number, number)
	local px, py, pz = ox - box.x, oy - box.y, oz - box.z
	local lox, loy, loz =
		px * box.a + py * box.d + pz * box.g,
		px * box.b + py * box.e + pz * box.h,
		px * box.c + py * box.f + pz * box.i
	local ldx, ldy, ldz =
		dx * box.a + dy * box.d + dz * box.g,
		dx * box.b + dy * box.e + dz * box.h,
		dx * box.c + dy * box.f + dz * box.i
	local near, far, axis, side = -math.huge, math.huge, 1, 1
	for i = 1, 3 do
		local o = if i == 1 then lox elseif i == 2 then loy else loz
		local d = if i == 1 then ldx elseif i == 2 then ldy else ldz
		local h = if i == 1 then box.hx elseif i == 2 then box.hy else box.hz
		if math.abs(d) < 1e-9 then
			if math.abs(o) > h then
				return nil, 0, 0
			end
		else
			local t1, t2 = (-h - o) / d, (h - o) / d
			local s = -1
			if t1 > t2 then
				t1, t2, s = t2, t1, 1
			end
			if t1 > near then
				near, axis, side = t1, i, s
			end
			far = math.min(far, t2)
			if near > far then
				return nil, 0, 0
			end
		end
	end
	if near < 0 or near > 1 then
		return nil, 0, 0
	end -- a ray that starts inside a part does not see it
	return near, axis, side
end
local function raycast(dm: any, origin: any, direction: any, params: any): any
	local list, include, respect = {}, false, false
	if params then
		include = params.FilterType == E.RaycastFilterType.Include
		respect = params.RespectCanCollide == true
		for _, inst in params.FilterDescendantsInstances or {} do
			if typeof_(inst) ~= "Instance" then
				error("FilterDescendantsInstances: Instance expected", 0)
			end
			table.insert(list, inst)
		end
	end
	local filter = {}
	for _, inst in list do
		filter[inst] = true
	end
	local ox, oy, oz, dx, dy, dz = origin.X, origin.Y, origin.Z, direction.X, direction.Y, direction.Z
	local lx, hx = math.min(ox, ox + dx), math.max(ox, ox + dx)
	local ly, hy = math.min(oy, oy + dy), math.max(oy, oy + dy)
	local lz, hz = math.min(oz, oz + dz), math.max(oz, oz + dz)
	local best, hit, bestAxis, bestSide = math.huge, nil :: any, 1, 1
	for part in dm.parts do
		local box = part._box or boxOf(part)
		if
			box.x + box.ex < lx
			or box.x - box.ex > hx
			or box.z + box.ez < lz
			or box.z - box.ez > hz
			or box.y + box.ey < ly
			or box.y - box.ey > hy
		then
			continue
		end
		if respect and not box.collide or not respect and not read(part, "CanQuery") then
			continue
		end
		local t, axis, side = rayBox(box, ox, oy, oz, dx, dy, dz)
		if t and t < best then
			local inside, at = false, part
			while at do
				if filter[at] then
					inside = true
					break
				end
				at = at._parent
			end
			if inside == include then
				best, hit, bestAxis, bestSide = t, part, axis, side
			end
		end
	end
	if not hit then
		return nil
	end
	local cf = read(hit, "CFrame")
	local normal = (
		if bestAxis == 1 then cf.RightVector elseif bestAxis == 2 then cf.UpVector else -cf.LookVector
	) * bestSide
	return strict("RaycastResult", {
		Instance = hit,
		Position = origin + direction * best,
		Distance = direction.Magnitude * best,
		Normal = normal,
		Material = read(hit, "Material"),
	})
end
Sim.raycast = raycast
group(methods, "Workspace").GetServerTimeNow = function()
	return EPOCH + Sim.now
end
-- The voxel ground: only the shape of the data is checked, and the top of the ground is remembered.
Sim.ground = {} :: { [string]: number } -- "x,z" of a voxel -> height in studs
do
	local T = group(methods, "Terrain")
	function T.Clear(_)
		Sim.ground = {}
	end
	function T.SetMaterialColor(_, material, color)
		assert(
			typeof_(material) == "EnumItem" and typeof_(color) == "Color3",
			"SetMaterialColor: bad arguments"
		)
	end
	function T.WriteVoxels(_, region, resolution, materials, occupancy)
		assert(resolution == 4, "WriteVoxels: resolution must be 4")
		local size, low = region.Size, region.CFrame.Position - region.Size / 2
		for axis, value in { size.X, size.Y, size.Z, low.X, low.Y, low.Z } do
			assert(value % 4 == 0, "WriteVoxels: region is not aligned to the grid, axis " .. axis)
		end
		assert(size.X * size.Y * size.Z / 64 <= 4194304, "WriteVoxels: region is too big")
		assert(#materials == size.X / 4 and #occupancy == size.X / 4, "WriteVoxels: wrong size in x")
		for i, slab in occupancy do
			assert(#slab == size.Y / 4 and #materials[i] == size.Y / 4, "WriteVoxels: wrong size in y")
			for j, line in slab do
				assert(#line == size.Z / 4 and #materials[i][j] == size.Z / 4, "WriteVoxels: wrong size in z")
				for k, share in line do
					if share > 0 then
						Sim.ground[`{low.X + i * 4 - 4},{low.Z + k * 4 - 4}`] = low.Y + (j - 1 + share) * 4
					end
				end
			end
		end
	end
	function T.FillBlock(_, at, size, material)
		assert(typeof_(material) == "EnumItem", "FillBlock: material expected")
		assert(material == E.Material.Air, "[MOCK] FillBlock only knows Air")
		local low = at.Position - size / 2
		for x = low.X, low.X + size.X - 4, 4 do
			for z = low.Z, low.Z + size.Z - 4, 4 do
				local key = `{x},{z}`
				Sim.ground[key] = math.min(Sim.ground[key] or low.Y, low.Y)
			end
		end
	end
end
group(methods, "WorldRoot").Raycast = function(o, origin, direction, params)
	assert(typeof_(origin) == "Vector3" and typeof_(direction) == "Vector3", "Raycast: Vector3 expected")
	assert(params == nil or typeof_(params) == "RaycastParams", "Raycast: RaycastParams expected")
	return raycast(o._dm, origin, direction, params)
end

-- Paths: A* on a half-stud grid of the real map ---------------------------------------------------------
local CELL = 0.5
-- near: arriving this close is enough (nil = the free cell next to the goal)
function Sim.findPath(dm: any, from: any, to: any, radius: number, near: number?): { any }?
	local lx, hx = math.min(from.X, to.X) - 70, math.max(from.X, to.X) + 70
	local lz, hz = math.min(from.Z, to.Z) - 70, math.max(from.Z, to.Z) + 70
	radius -= CELL / 2 -- so that a gap of just the right width is not missed between two cells
	local w, h = math.ceil((hx - lx) / CELL), math.ceil((hz - lz) / CELL)
	local floorY = from.Y
	local key = `{math.floor(lx)},{math.floor(lz)},{w},{h},{math.floor(floorY)}`
	local cache = dm.pathGrid
	local blocked: { boolean }
	if cache and cache.key == key and cache.geometry == dm.geometry then
		blocked = cache.blocked
	else
		blocked = {}
		for part in dm.parts do
			local box = part._box or boxOf(part)
			if not box.collide or box.y + box.ey < floorY + 1.4 or box.y - box.ey > floorY + 4.8 then
				continue
			end
			if
				box.x + box.ex + radius < lx
				or box.x - box.ex - radius > hx
				or box.z + box.ez + radius < lz
				or box.z - box.ez - radius > hz
			then
				continue
			end
			if part._character then
				continue
			end
			local pass = methods.Instance.FindFirstChildOfClass(part, "PathfindingModifier")
			if pass and read(pass, "PassThrough") then
				continue
			end
			-- the turned rectangle, seen from above
			for ix = math.max(math.floor((box.x - box.ex - radius - lx) / CELL), 0), math.min(math.ceil((box.x + box.ex + radius - lx) / CELL), w - 1) do
				for iz = math.max(math.floor((box.z - box.ez - radius - lz) / CELL), 0), math.min(math.ceil((box.z + box.ez + radius - lz) / CELL), h - 1) do
					local px, pz = lx + (ix + 0.5) * CELL - box.x, lz + (iz + 0.5) * CELL - box.z
					local ax, az = math.abs(px * box.a + pz * box.g), math.abs(px * box.c + pz * box.i)
					local upright = math.abs(box.e) > 0.99
					local inX, inZ = if upright then box.hx else box.ex, if upright then box.hz else box.ez
					if not upright then
						ax, az = math.abs(px), math.abs(pz)
					end
					local ox, oz = math.max(ax - inX, 0), math.max(az - inZ, 0)
					if ox * ox + oz * oz < radius * radius then
						blocked[iz * w + ix + 1] = true
					end
				end
			end
		end
		dm.pathGrid = { key = key, geometry = dm.geometry, blocked = blocked }
	end
	local function cell(p: any): (number, number)
		return math.clamp(math.floor((p.X - lx) / CELL), 0, w - 1),
			math.clamp(math.floor((p.Z - lz) / CELL), 0, h - 1)
	end
	local function free(cx: number, cz: number): (number?, number) -- next free cell, up to 4 studs away
		local best, bx, bz = math.huge, nil :: number?, 0
		local reach = math.floor(4 / CELL)
		for ix = cx - reach, cx + reach do
			for iz = cz - reach, cz + reach do
				if ix >= 0 and iz >= 0 and ix < w and iz < h and not blocked[iz * w + ix + 1] then
					local d = (ix - cx) ^ 2 + (iz - cz) ^ 2
					if d < best then
						best, bx, bz = d, ix, iz
					end
				end
			end
		end
		return bx, bz
	end
	local sx, sz = free(cell(from))
	local gx, gz = free(cell(to))
	if not sx or not gx then
		return nil
	end
	local start, goal = sz * w + sx + 1, gz * w + gx + 1
	local tx, tz, reach2 =
		(to.X - lx) / CELL - 0.5, (to.Z - lz) / CELL - 0.5, if near then (near / CELL) ^ 2 else -1
	local cost, back, closed = { [start] = 0 }, {}, {}
	local heap: { { number } } = { { 0, start } }
	local function push(f: number, id: number)
		local i = #heap + 1
		heap[i] = { f, id }
		while i > 1 do
			local p = i // 2
			if heap[p][1] <= heap[i][1] then
				break
			end
			heap[p], heap[i] = heap[i], heap[p]
			i = p
		end
	end
	local function pop(): number
		local top = heap[1]
		local last = table.remove(heap) :: { number }
		if #heap > 0 then
			heap[1] = last
			local i = 1
			while true do
				local l, r, m = i * 2, i * 2 + 1, i
				if heap[l] and heap[l][1] < heap[m][1] then
					m = l
				end
				if heap[r] and heap[r][1] < heap[m][1] then
					m = r
				end
				if m == i then
					break
				end
				heap[m], heap[i] = heap[i], heap[m]
				i = m
			end
		end
		return top[2]
	end
	while #heap > 0 do
		local id = pop()
		if id == goal then
			break
		end
		if ((id - 1) % w - tx) ^ 2 + ((id - 1) // w - tz) ^ 2 <= reach2 then
			goal = id
			break
		end
		if closed[id] then
			continue
		end
		closed[id] = true
		local x, z = (id - 1) % w, (id - 1) // w
		for ddx = -1, 1 do
			for ddz = -1, 1 do
				local nx, nz = x + ddx, z + ddz
				if (ddx == 0 and ddz == 0) or nx < 0 or nz < 0 or nx >= w or nz >= h then
					continue
				end
				local nid = nz * w + nx + 1
				if blocked[nid] or closed[nid] or blocked[z * w + nx + 1] or blocked[nz * w + x + 1] then
					continue
				end
				local c = cost[id] + (if ddx ~= 0 and ddz ~= 0 then 1.4142 else 1)
				if c < (cost[nid] or math.huge) then
					cost[nid], back[nid] = c, id
					local ax, az = math.abs(nx - gx), math.abs(nz - gz)
					push(c + math.max(ax, az) + 0.4142 * math.min(ax, az), nid)
				end
			end
		end
	end
	if start ~= goal and not back[goal] then
		return nil
	end
	local points = {}
	local id: number? = goal
	while id do
		table.insert(
			points,
			1,
			V3.new(lx + ((id - 1) % w + 0.5) * CELL, floorY, lz + ((id - 1) // w + 0.5) * CELL)
		)
		id = back[id]
	end
	return points
end
do
	group(methods, "PathfindingService").CreatePath = function(o, options)
		local known = {
			AgentRadius = "number",
			AgentHeight = "number",
			AgentCanJump = "boolean",
			AgentCanClimb = "boolean",
			WaypointSpacing = "number",
			Costs = "table",
		}
		for key, value in options or {} do
			if known[key] ~= typeof_(value) then
				error(`CreatePath: bad option {key}`, 2)
			end
		end
		local path = newInstance("Path", o._dm)
		path._data = { radius = options and options.AgentRadius or 2, points = {} }
		return path
	end
	local P = group(methods, "Path")
	function P.ComputeAsync(o, from, to)
		assert(typeof_(from) == "Vector3" and typeof_(to) == "Vector3", "ComputeAsync: Vector3 expected")
		task_.wait(0.05)
		local points = Sim.findPath(o._dm, from, to, o._data.radius)
		o._props.Status = if points then E.PathStatus.Success else E.PathStatus.NoPath
		if not points then
			Sim.noPath[string.format(
				"(%.0f, %.1f, %.0f) -> (%.0f, %.1f, %.0f)",
				from.X,
				from.Y,
				from.Z,
				to.X,
				to.Y,
				to.Z
			)] =
				Sim.now
		end
		o._data.points = {}
		for i, p in points or {} do
			o._data.points[i] =
				strict("PathWaypoint", { Position = p, Action = E.PathWaypointAction.Walk, Label = "" })
		end
	end
	function P.GetWaypoints(o)
		return table.clone(o._data.points)
	end
	function P.Destroy(o) end
end

-- Screens ----------------------------------------------------------------------------------------
local function textSize(text: string, size: number, width: number): (number, number)
	local lines, widest = 0, 0
	local letter = size * 0.47 -- Titillium is narrow; an estimate only
	for _, line in string.split(text, "\n") do
		local used = 0
		lines += 1
		for _, word in string.split(line, " ") do
			local len = (utf8.len(word) or #word) * letter
			if used > 0 and used + letter + len > width then
				lines += 1
				widest = math.max(widest, used)
				used = len
			else
				used += (if used > 0 then letter else 0) + len
			end
		end
		widest = math.max(widest, used)
	end
	return widest, lines * size * 1.2
end
local function kidOf(o: any, class: string): any
	for _, kid in o._kids do
		if kid._class.name == class then
			return kid
		end
	end
	return nil
end
type Rect = { x: number, y: number, w: number, h: number, s: number }
local rectOf: (any) -> Rect
local UNSUPPORTED = {
	UIGridLayout = 1,
	UITableLayout = 1,
	UIPageLayout = 1,
	UIFlexItem = 1,
	UIAspectRatioConstraint = 1,
	UITextSizeConstraint = 1,
}

local function sizeOf(o: any, pw: number, ph: number, ps: number): (number, number, number)
	local own = kidOf(o, "UIScale")
	local k = if own then read(own, "Scale") else 1
	local size = read(o, "Size")
	local w, h = size.X.Scale * pw + size.X.Offset * ps, size.Y.Scale * ph + size.Y.Offset * ps
	local auto = read(o, "AutomaticSize").Name
	if auto ~= "None" then
		local mw, mh = 0, 0
		if o._class.all.Text then
			local size_ = read(o, "TextSize") * ps
			mw, mh = textSize(read(o, "Text"), size_, if string.find(auto, "X") then math.huge else w)
		end
		for _, kid in o._kids do
			if kid._class.chain.GuiObject and read(kid, "Visible") then
				local kw, kh = sizeOf(kid, w, h, ps)
				local at = read(kid, "Position")
				mw, mh = math.max(mw, kw + at.X.Offset * ps), math.max(mh, kh + at.Y.Offset * ps)
			end
		end
		if string.find(auto, "X") then
			w = math.max(w, mw)
		end
		if string.find(auto, "Y") then
			h = math.max(h, mh)
		end
	end
	local limit = kidOf(o, "UISizeConstraint")
	if limit then
		local lo, hi = read(limit, "MinSize"), read(limit, "MaxSize")
		w, h = math.max(math.min(w, hi.X * ps), lo.X * ps), math.max(math.min(h, hi.Y * ps), lo.Y * ps)
	end
	return w * k, h * k, k
end
local function sortedKids(o: any, list: any): { any }
	local result = {}
	for i, kid in o._kids do
		if kid._class.chain.GuiObject and read(kid, "Visible") then
			table.insert(result, { kid = kid, i = i })
		end
	end
	local byName = read(list, "SortOrder").Name == "Name"
	table.sort(result, function(a, b)
		local x, y =
			if byName then a.kid._name else read(a.kid, "LayoutOrder"),
			if byName then b.kid._name else read(b.kid, "LayoutOrder")
		return if x == y then a.i < b.i else x < y
	end)
	return result
end
-- the rectangle that children of o are placed in
local function contentOf(o: any): (Rect, number, number)
	local r = rectOf(o)
	local x, y, w, h = r.x, r.y, r.w, r.h
	local cx, cy = 0, 0
	if o._class.name == "ScrollingFrame" then
		local canvas, at = read(o, "CanvasSize"), read(o, "CanvasPosition")
		cx, cy = at.X, at.Y
		local ch = canvas.Y.Scale * h + canvas.Y.Offset * r.s
		if ch > h and read(o, "VerticalScrollBarInset").Name ~= "None" then
			w -= read(o, "ScrollBarThickness") * r.s
		end
		w = math.max(canvas.X.Scale * w + canvas.X.Offset * r.s, w)
		h = math.max(ch, h)
	end
	local pad = kidOf(o, "UIPadding")
	if pad then
		local function edge(name: string, full: number): number
			local d = read(pad, name)
			return d.Scale * full + d.Offset * r.s
		end
		local l, t = edge("PaddingLeft", w), edge("PaddingTop", h)
		x, y, w, h = x + l, y + t, w - l - edge("PaddingRight", w), h - t - edge("PaddingBottom", h)
	end
	return { x = x, y = y, w = w, h = h, s = r.s }, cx, cy
end
function rectOf(o: any): Rect
	local class = o._class
	if class.name == "ScreenGui" then
		local dm = o._dm
		local own = kidOf(o, "UIScale")
		local full = read(o, "ScreenInsets").Name
		local s = if own then read(own, "Scale") else 1
		local i = dm.insets
		if full == "None" or full == "DeviceSafeInsets" then
			return { x = 0, y = -i.top, w = dm.viewport.X, h = dm.viewport.Y, s = s }
		end
		return { x = i.left, y = 0, w = dm.viewport.X - i.left - i.right, h = dm.viewport.Y - i.top, s = s }
	elseif class.name == "BillboardGui" then
		local size = read(o, "Size")
		return { x = 0, y = 0, w = size.X.Offset, h = size.Y.Offset, s = 1 }
	elseif class.name == "SurfaceGui" then
		local canvas = read(o, "CanvasSize")
		if read(o, "SizingMode").Name == "PixelsPerStud" then
			local part = read(o, "Adornee") or o._parent
			local size = if part and part._class.chain.BasePart then read(part, "Size") else V3.new(1, 1, 1)
			local face, ppu = read(o, "Face").Name, read(o, "PixelsPerStud")
			local w = if face == "Left" or face == "Right" then size.Z else size.X
			local h = if face == "Top" or face == "Bottom" then size.Z else size.Y
			canvas = V2.new(w * ppu, h * ppu)
		end
		return { x = 0, y = 0, w = canvas.X, h = canvas.Y, s = 1 }
	elseif not class.chain.GuiObject then
		return { x = 0, y = 0, w = 0, h = 0, s = 1 }
	end
	local parent = o._parent
	if not parent then
		local w, h, k = sizeOf(o, 0, 0, 1)
		return { x = 0, y = 0, w = w, h = h, s = k }
	end
	for _, kid in parent._kids do
		if UNSUPPORTED[kid._class.name] then
			Sim.report("[MOCK] layout is not implemented: " .. kid._class.name)
		end
	end
	local area, cx, cy = contentOf(parent)
	local w, h, k = sizeOf(o, area.w, area.h, area.s)
	local list = kidOf(parent, "UIListLayout")
	if list and read(o, "Visible") then
		if read(list, "Wraps") then
			Sim.report("[MOCK] UIListLayout.Wraps is not implemented")
		end
		local vertical = read(list, "FillDirection").Name == "Vertical"
		local pad = read(list, "Padding")
		local gap = pad.Scale * (if vertical then area.h else area.w) + pad.Offset * area.s
		local total, before = -gap, 0
		for _, entry in sortedKids(parent, list) do
			local kw, kh = sizeOf(entry.kid, area.w, area.h, area.s)
			if entry.kid == o then
				before = total + gap
			end
			total += (if vertical then kh else kw) + gap
		end
		local ha, va = read(list, "HorizontalAlignment").Name, read(list, "VerticalAlignment").Name
		local usedW, usedH = if vertical then w else total, if vertical then total else h
		local x = if ha == "Center" then (area.w - usedW) / 2 elseif ha == "Right" then area.w - usedW else 0
		local y = if va == "Center" then (area.h - usedH) / 2 elseif va == "Bottom" then area.h - usedH else 0
		return {
			x = area.x - cx + x + (if vertical then 0 else before),
			y = area.y - cy + y + (if vertical then before else 0),
			w = w,
			h = h,
			s = area.s * k,
		}
	end
	local at, anchor = read(o, "Position"), read(o, "AnchorPoint")
	return {
		x = area.x - cx + at.X.Scale * area.w + at.X.Offset * area.s - anchor.X * w,
		y = area.y - cy + at.Y.Scale * area.h + at.Y.Offset * area.s - anchor.Y * h,
		w = w,
		h = h,
		s = area.s * k,
	}
end
Sim.rectOf = rectOf
do
	local g = group(getters, "GuiBase2d")
	g.AbsoluteSize = function(o)
		local r = rectOf(o)
		return V2.new(r.w, r.h)
	end
	g.AbsolutePosition = function(o)
		local r = rectOf(o)
		return V2.new(r.x, r.y)
	end
	g.AbsoluteRotation = function(o)
		return read(o, "Rotation")
	end
	local t = group(getters, "TextLabel")
	t.TextBounds = function(o)
		local r = rectOf(o)
		return V2.new(
			textSize(
				read(o, "Text"),
				read(o, "TextSize") * r.s,
				if read(o, "TextWrapped") then r.w else math.huge
			)
		)
	end
	t.TextFits = function(o)
		local b, r = t.TextBounds(o), rectOf(o)
		return b.X <= r.w and b.Y <= r.h
	end
	group(getters, "TextButton").TextBounds, group(getters, "TextButton").TextFits = t.TextBounds, t.TextFits
	local s = group(getters, "ScrollingFrame")
	s.AbsoluteCanvasSize = function(o)
		local r, c = rectOf(o), read(o, "CanvasSize")
		return V2.new(c.X.Scale * r.w + c.X.Offset * r.s, c.Y.Scale * r.h + c.Y.Offset * r.s)
	end
	s.AbsoluteWindowSize = g.AbsoluteSize
	group(getters, "UIListLayout").AbsoluteContentSize = function(o)
		local total, wide = 0, 0
		local area = contentOf(o._parent)
		for _, e in sortedKids(o._parent, o) do
			local w, h = sizeOf(e.kid, area.w, area.h, area.s)
			total += h + read(o, "Padding").Offset * area.s
			wide = math.max(wide, w)
		end
		return V2.new(wide, total)
	end
	group(methods, "TextService").GetTextBoundsAsync = function(_, params)
		task_.wait(0.02)
		if read(params, "Text") == "" then
			return V2.new(0, 0)
		end
		assert(typeof_(read(params, "Font")) == "Font", "GetTextBoundsAsync: Font missing")
		local width = read(params, "Width")
		return V2.new(
			textSize(read(params, "Text"), read(params, "Size"), if width > 0 then width else math.huge)
		)
	end
end
-- Everything under a screen point, topmost first. Rotation is ignored.
function Sim.hits(dm: any, x: number, y: number): { any }
	local result = {}
	local guis = {}
	for i, gui in dm.playerGui._kids do
		if gui._class.name == "ScreenGui" and read(gui, "Enabled") then
			table.insert(guis, { gui = gui, order = read(gui, "DisplayOrder"), i = i })
		end
	end
	table.sort(guis, function(a, b)
		return if a.order == b.order then a.i > b.i else a.order > b.order
	end)
	local function walk(o: any, list: { any })
		local kids = {}
		for i, kid in o._kids do
			if kid._class.chain.GuiObject and read(kid, "Visible") then
				table.insert(kids, { kid = kid, z = read(kid, "ZIndex"), i = i })
			end
		end
		table.sort(kids, function(a, b)
			return if a.z == b.z then a.i < b.i else a.z < b.z
		end)
		for _, entry in kids do
			local kid = entry.kid
			local r = rectOf(kid)
			local inside = x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h
			if inside then
				table.insert(list, kid)
			end
			if inside or not read(kid, "ClipsDescendants") then
				walk(kid, list)
			end
		end
	end
	for _, entry in guis do
		local list = {}
		walk(entry.gui, list)
		for i = #list, 1, -1 do
			table.insert(result, list[i])
		end
	end
	return result
end
function Sim.sinks(o: any): boolean
	return read(o, "Active") == true
end

-- Tweens ------------------------------------------------------------------------------------------
local PI = math.pi
local function outBounce(t: number): number
	if t < 1 / 2.75 then
		return 7.5625 * t * t
	end
	if t < 2 / 2.75 then
		t -= 1.5 / 2.75
		return 7.5625 * t * t + 0.75
	end
	if t < 2.5 / 2.75 then
		t -= 2.25 / 2.75
		return 7.5625 * t * t + 0.9375
	end
	t -= 2.625 / 2.75
	return 7.5625 * t * t + 0.984375
end
local EASE_IN: { [string]: (number) -> number } = {
	Linear = function(t)
		return t
	end,
	Sine = function(t)
		return 1 - math.cos(t * PI / 2)
	end,
	Quad = function(t)
		return t * t
	end,
	Cubic = function(t)
		return t ^ 3
	end,
	Quart = function(t)
		return t ^ 4
	end,
	Quint = function(t)
		return t ^ 5
	end,
	Exponential = function(t)
		return if t <= 0 then 0 else 2 ^ (10 * t - 10)
	end,
	Circular = function(t)
		return 1 - math.sqrt(1 - t * t)
	end,
	Back = function(t)
		return 2.70158 * t ^ 3 - 1.70158 * t * t
	end,
	Elastic = function(t)
		return if t <= 0
			then 0
			elseif t >= 1 then 1
			else -(2 ^ (10 * t - 10)) * math.sin((t * 10 - 10.75) * 2 * PI / 3)
	end,
	Bounce = function(t)
		return 1 - outBounce(1 - t)
	end,
}
local function ease(t: number, style: any, direction: any): number
	local f, way = EASE_IN[style.Name], direction.Name
	if way == "In" then
		return f(t)
	elseif way == "Out" then
		return 1 - f(1 - t)
	end
	return if t < 0.5 then f(2 * t) / 2 else 1 - f(2 - 2 * t) / 2
end
local TWEENABLE = {
	number = 1,
	boolean = 1,
	CFrame = 1,
	Rect = 1,
	Color3 = 1,
	UDim = 1,
	UDim2 = 1,
	Vector2 = 1,
	Vector3 = 1,
	Vector2int16 = 1,
	EnumItem = 1,
}
local function mix(a: any, b: any, t: number): any
	local kind = typeof_(a)
	if kind == "number" then
		return a + (b - a) * t
	end
	if kind == "UDim2" or kind == "Vector2" or kind == "Vector3" or kind == "CFrame" or kind == "Color3" then
		return a:Lerp(b, t)
	end
	return if t >= 0.5 then b else a
end
do
	local T = group(methods, "TweenService")
	function T.GetValue(_, alpha, style, direction)
		assert(
			realType(alpha) == "number" and typeof_(style) == "EnumItem" and typeof_(direction) == "EnumItem",
			"TweenService:GetValue: bad argument"
		)
		return ease(math.clamp(alpha, 0, 1), style, direction)
	end
	function T.Create(o, inst, info, goals)
		if typeof_(inst) ~= "Instance" then
			error("TweenService:Create: Instance expected, got " .. typeof_(inst), 2)
		end
		if typeof_(info) ~= "TweenInfo" then
			error("TweenService:Create: TweenInfo expected", 2)
		end
		if realType(goals) ~= "table" then
			error("TweenService:Create: goals expected", 2)
		end
		for key, goal in goals do
			local member = inst._class.all[key]
			if not member or member.kind ~= "p" then
				error(`TweenService:Create no property named '{key}' for object '{inst._name}'`, 2)
			end
			local now = read(inst, key)
			if typeof_(now) ~= typeof_(goal) or not TWEENABLE[typeof_(goal)] then
				error(
					`TweenService:Create property named '{key}' cannot be tweened due to type mismatch ({typeof_(
						now
					)} to {typeof_(goal)})`,
					2
				)
			end
			if goal ~= goal then
				Sim.report("[SIM] tween to NaN")
			end
		end
		local tween = newInstance("Tween", o._dm)
		tween._data = { inst = inst, info = info, goals = table.clone(goals), time = 0 }
		tween._props.Instance, tween._props.TweenInfo = inst, info
		return tween
	end
	local W = group(methods, "Tween")
	Api.classes.TweenBase.own.Completed = Api.classes.TweenBase.own.Completed
		or { kind = "e", type = "", deprecated = false }
	local function stop(o, state)
		local list = o._dm.tweens
		local i = table.find(list, o)
		if i then
			table.remove(list, i)
		end
		o._props.PlaybackState = state
		fire(o, "Completed", state)
	end
	function W.Play(o)
		local d = o._data
		if table.find(o._dm.tweens, o) then
			return
		end
		for _, other in table.clone(o._dm.tweens) do
			if other._data.inst == d.inst then
				for key in d.goals do
					if other._data.goals[key] ~= nil then
						stop(other, E.PlaybackState.Cancelled)
						break
					end
				end
			end
		end
		d.time, d.from = 0, {}
		for key in d.goals do
			d.from[key] = read(d.inst, key)
		end
		o._props.PlaybackState = E.PlaybackState.Playing
		table.insert(o._dm.tweens, o)
	end
	function W.Cancel(o)
		if table.find(o._dm.tweens, o) then
			stop(o, E.PlaybackState.Cancelled)
		end
	end
	function W.Pause(o)
		local i = table.find(o._dm.tweens, o)
		if i then
			table.remove(o._dm.tweens, i)
		end
		o._props.PlaybackState = E.PlaybackState.Paused
	end
	function Sim.stepTweens(dm: any, dt: number)
		for _, o in table.clone(dm.tweens) do
			local d = o._data
			if not table.find(dm.tweens, o) then
				continue
			end
			d.time += dt
			local info = d.info
			local whole = info.Time
			local t = d.time - info.DelayTime
			if t < 0 then
				continue
			end
			local round = if whole > 0 then t / whole else math.huge
			local rounds = (if info.RepeatCount < 0 then math.huge else info.RepeatCount + 1)
				* (if info.Reverses then 2 else 1)
			local done = round >= rounds
			local alpha = if done then (if info.Reverses then 0 else 1) else round % 1
			if not done and info.Reverses and math.floor(round) % 2 == 1 then
				alpha = 1 - alpha
			end
			local eased = if done then alpha else ease(alpha, info.EasingStyle, info.EasingDirection)
			for key, goal in d.goals do
				write(d.inst, key, if done and alpha == 1 then goal else mix(d.from[key], goal, eased))
			end
			if done then
				stop(o, E.PlaybackState.Completed)
			end
		end
	end
end

-- Remote events -----------------------------------------------------------------------------------
local network: { any } = {}
local function copyFor(value: any, dm: any, path: string): any
	local kind = typeof_(value)
	if kind == "table" then
		if getmetatable(value) then
			Sim.report("[SIM] a table with a metatable was sent over a remote: " .. path)
		end
		local result, numbers, strings = {}, 0, 0
		for key, item in value do
			if realType(key) == "number" then
				numbers += 1
			elseif realType(key) == "string" then
				strings += 1
			else
				Sim.report("[SIM] bad table key in a remote: " .. path)
			end
			result[key] = copyFor(item, dm, path .. "." .. tostring(key))
		end
		if numbers > 0 and strings > 0 then
			Sim.report("[SIM] mixed table in a remote loses data: " .. path)
		end
		if numbers ~= #value then
			Sim.report("[SIM] list with holes in a remote loses data: " .. path)
		end
		return result
	elseif kind == "function" or kind == "thread" or kind == "Instance" then
		Sim.report(`[SIM] {kind} sent over a remote: {path}`)
		return nil
	end
	return value
end
local function send(dm: any, remote: any, event: string, ...)
	local args = table.pack(...)
	for i = 1, args.n do
		args[i] = copyFor(args[i], dm, `{remote._name}[{i}]`)
	end
	table.insert(
		network,
		{ at = Sim.now + Sim.latency, dm = dm, path = fullName(remote), event = event, args = args }
	)
end
Sim.sent = {} :: { any }
do
	local R = group(methods, "RemoteEvent")
	function R.FireServer(o, ...)
		if o._dm.side ~= "client" then
			error("FireServer can only be called from the client", 2)
		end
		table.insert(Sim.sent, { at = Sim.now, action = (...) })
		local dm = o._dm
		local args = table.pack(...)
		for i = 1, args.n do
			args[i] = copyFor(args[i], dm, `{o._name}[{i}]`)
		end
		table.insert(network, {
			at = Sim.now + Sim.latency,
			dm = dm.server,
			path = fullName(o),
			event = "OnServerEvent",
			args = args,
			player = dm.serverPlayer,
		})
	end
	function R.FireClient(o, player, ...)
		if o._dm.side ~= "server" then
			error("FireClient can only be called from the server", 2)
		end
		if typeof_(player) ~= "Instance" or player._class.name ~= "Player" then
			error("FireClient: player argument must be a Player object", 2)
		end
		if player._client and not player._client.dead then
			send(player._client, o, "OnClientEvent", ...)
		end
	end
	function R.FireAllClients(o, ...)
		for _, player in o._dm.players do
			R.FireClient(o, player, ...)
		end
	end
end
local function deliver()
	local due = {}
	for i = 1, #network do
		if network[i].at <= Sim.now then
			table.insert(due, network[i])
		end
	end
	for _, item in due do
		if item.dm.dead then
			table.remove(network, table.find(network, item))
			continue
		end
		local at = item.dm.game
		for _, name in string.split(item.path, ".") do
			at = at and methods.Instance.FindFirstChild(at, name)
		end
		if not at then
			continue
		end -- not replicated yet
		table.remove(network, table.find(network, item))
		local signal = at[item.event]
		if item.player then
			if item.player._parent then
				signal:_fire(item.player, table.unpack(item.args, 1, item.args.n))
			end
		else
			signal:_fire(table.unpack(item.args, 1, item.args.n))
		end
		flushDeferred()
	end
end

-- DataStores ----------------------------------------------------------------------------------------
local function storable(value: any, path: string): any
	local kind = typeof_(value)
	if kind == "table" then
		local result, numbers, strings = {}, 0, 0
		for key, item in value do
			if realType(key) == "number" then
				numbers += 1
			else
				strings += 1
			end
			result[key] = storable(item, path .. "." .. tostring(key))
		end
		if numbers > 0 and (strings > 0 or numbers ~= #value) then
			error("104: Cannot store Array with mixed or missing keys: " .. path, 0)
		end
		return result
	elseif kind ~= "string" and kind ~= "number" and kind ~= "boolean" then
		error(`104: Cannot store {kind} in data store: {path}`, 0)
	elseif kind == "number" and (value ~= value or math.abs(value) == math.huge) then
		error("104: Cannot store NaN or inf: " .. path, 0)
	end
	return value
end
do
	local D = group(methods, "DataStoreService")
	function D.GetDataStore(o, name, scope, options)
		assert(realType(name) == "string", "GetDataStore: name expected")
		local store = newInstance("DataStore", o._dm)
		store._data = name .. "/" .. (scope or "global")
		Sim.dataStores[store._data] = Sim.dataStores[store._data] or {}
		return store
	end
	group(methods, "DataStoreOptions").SetExperimentalFeatures = function() end
	local G = group(methods, "GlobalDataStore")
	local function access(o)
		task_.wait(0.1)
		if not Sim.dataStoreAccess then
			error("403: Forbidden (Studio access to APIs is not allowed)", 0)
		end
		return Sim.dataStores[o._data]
	end
	local function info(entry)
		return {
			CreatedTime = entry.created,
			UpdatedTime = entry.updated,
			Version = tostring(entry.version),
			GetUserIds = function()
				return table.clone(entry.users)
			end,
			GetMetadata = function()
				return table.clone(entry.meta)
			end,
		}
	end
	local function put(store, key, value, users, meta)
		local stamp = math.floor((EPOCH + Sim.now) * 1000)
		local old = store[key]
		store[key] = {
			value = storable(value, key),
			created = if old then old.created else stamp,
			updated = stamp,
			version = (if old then old.version else 0) + 1,
			users = users or {},
			meta = meta or {},
		}
		return store[key]
	end
	function G.GetAsync(o, key)
		local entry = access(o)[key]
		if entry then
			return storable(entry.value, key), info(entry)
		end
		return nil
	end
	function G.SetAsync(o, key, value, users)
		return tostring(put(access(o), key, value, users).version)
	end
	function G.UpdateAsync(o, key, transform)
		local store = access(o)
		local entry = store[key]
		local value, users, meta
		local co = coroutine.create(function()
			value, users, meta = transform(
				if entry then storable(entry.value, key) else nil,
				if entry then info(entry) else nil
			)
		end)
		local ok, problem = coroutine.resume(co)
		if not ok then
			error(problem, 0)
		end
		if coroutine.status(co) ~= "dead" then
			error("UpdateAsync: Callbacks cannot yield", 0)
		end
		if value == nil then
			return nil
		end
		entry = put(store, key, value, users, meta)
		return storable(entry.value, key), info(entry)
	end
	function G.RemoveAsync(o, key)
		local store = access(o)
		local old = store[key]
		store[key] = nil
		return old and old.value
	end
	local subscriptions: { [string]: { any } } = {}
	local M = group(methods, "MessagingService")
	function M.SubscribeAsync(_, topic, fn)
		task_.wait(0.05)
		subscriptions[topic] = subscriptions[topic] or {}
		local entry = { fn = fn, dm = cur }
		table.insert(subscriptions[topic], entry)
		return {
			Connected = true,
			Disconnect = function()
				table.remove(subscriptions[topic], table.find(subscriptions[topic], entry))
			end,
		}
	end
	function M.PublishAsync(_, topic, message)
		task_.wait(0.05)
		for _, entry in subscriptions[topic] or {} do
			if not entry.dm.dead then
				task_.delay(0.1, entry.fn, { Data = message, Sent = EPOCH + Sim.now })
			end
		end
	end
	local H = group(methods, "HttpService")
	local guid = 0
	function H.GenerateGUID(_, braces)
		guid += 1
		local id = string.format("00000000-0000-4000-8000-%012d", guid)
		return if braces == false then id else "{" .. id .. "}"
	end
	function H.JSONEncode(_, value)
		return serde.encode("json", value)
	end
	function H.JSONDecode(_, text)
		return serde.decode("json", text)
	end
end

-- Services ----------------------------------------------------------------------------------------
do
	local D = group(methods, "DataModel")
	local function service(o, name)
		local dm = o._dm
		if name == "Workspace" then
			return dm.workspace
		end
		for _, kid in o._kids do
			if kid._class.name == name then
				return kid
			end
		end
		if realType(name) ~= "string" or not Api.class(name) then
			error(`'{tostring(name)}' is not a valid Service name`, 2)
		end
		return Sim.make(name, dm, nil, o)
	end
	D.GetService = service
	function D.FindService(o, name)
		return service(o, name)
	end
	function D.IsLoaded(o)
		return o._dm.loaded
	end
	function D.BindToClose(o, fn)
		table.insert(o._dm.closers, fn)
	end
	group(methods, "ServiceProvider").GetService = service

	-- Sun like in Roblox at mid-latitudes: simple fixed direction, the sign follows GeographicLatitude
	group(methods, "Lighting").GetSunDirection = function(o)
		return V3.new(0.3, 0.8, o.GeographicLatitude > 0 and -0.5 or 0.5)
	end
	local R = group(methods, "RunService")
	function R.IsStudio()
		return Sim.studio
	end
	function R.IsClient(o)
		return o._dm.side == "client"
	end
	function R.IsServer(o)
		return o._dm.side == "server"
	end
	function R.IsRunning()
		return true
	end
	function R.IsRunMode()
		return false
	end
	function R.BindToRenderStep(o, name, priority, fn)
		o._dm.renderSteps[name] = { priority = priority, fn = fn }
	end
	function R.UnbindFromRenderStep(o, name)
		if not o._dm.renderSteps[name] then
			error(
				`RunService:UnbindFromRenderStep removed different functions with same reference name {name}`,
				2
			)
		end
		o._dm.renderSteps[name] = nil
	end

	local C = group(methods, "CollectionService")
	function C.GetTagged(o, tag)
		assert(realType(tag) == "string", "GetTagged: string expected")
		return table.clone(o._dm.tags[tag] or {})
	end
	function C.HasTag(_, inst, tag)
		return inst._tags[tag] == true
	end
	function C.GetTags(_, inst)
		return methods.Instance.GetTags(inst)
	end
	function C.AddTag(_, inst, tag)
		methods.Instance.AddTag(inst, tag)
	end
	function C.RemoveTag(_, inst, tag)
		methods.Instance.RemoveTag(inst, tag)
	end
	function C.GetInstanceAddedSignal(o, tag)
		o._dm.tagAdded[tag] = o._dm.tagAdded[tag] or newSignal("added " .. tag)
		return o._dm.tagAdded[tag]
	end
	function C.GetInstanceRemovedSignal(o, tag)
		o._dm.tagRemoved[tag] = o._dm.tagRemoved[tag] or newSignal("removed " .. tag)
		return o._dm.tagRemoved[tag]
	end

	local P = group(methods, "Players")
	function P.GetPlayers(o)
		return table.clone(o._dm.players)
	end
	function P.GetPlayerByUserId(o, id)
		for _, player in o._dm.players do
			if read(player, "UserId") == id then
				return player
			end
		end
		return nil
	end
	function P.GetPlayerFromCharacter(o, model)
		for _, player in o._dm.players do
			if model and read(player, "Character") == model then
				return player
			end
		end
		return nil
	end
	group(methods, "Player").Kick = function(o, message)
		Sim.report("[SIM] player was kicked: " .. tostring(message))
		o._kicked = true
	end
	local H = group(methods, "Humanoid")
	function H.TakeDamage(o, amount)
		o.Health = read(o, "Health") - amount
	end
	group(setters, "Humanoid").Health = function(o, value)
		local old = read(o, "Health")
		value = math.clamp(value, 0, read(o, "MaxHealth"))
		o._props.Health = value
		if old ~= value then
			fire(o, "HealthChanged", value)
			changed(o, "Health")
		end
		if value <= 0 and old > 0 then
			fire(o, "Died")
			if o._onDied then
				o._onDied()
			end
		end
	end

	local U = group(methods, "UserInputService")
	function U.IsMouseButtonPressed(o, button)
		if typeof_(button) ~= "EnumItem" or enumKindOf(button) ~= "UserInputType" then
			error("IsMouseButtonPressed: Enum.UserInputType expected", 2)
		end
		return o._dm.buttons[button.Name] == true
	end
	function U.IsKeyDown(o, key)
		return o._dm.keys[key.Name] == true
	end
	function U.GetMouseLocation(o)
		return o._dm.pointer + V2.new(0, o._dm.insets.top)
	end
	function U.GetLastInputType(o)
		return if read(o, "TouchEnabled") then E.UserInputType.Touch else E.UserInputType.MouseMovement
	end
	function U.GetStringForKeyCode(_, key)
		return key.Name
	end
	-- X, Y in pixels of the whole window (with the top bar), Z = studs in front of the camera
	local C = group(methods, "Camera")
	function C.WorldToViewportPoint(o, point)
		local at = read(o, "CFrame"):PointToObjectSpace(point)
		local view, depth = read(o, "ViewportSize"), -at.Z
		local scale = view.Y / 2 / math.tan(math.rad(read(o, "FieldOfView")) / 2) / math.max(depth, 1e-3)
		local x, y = view.X / 2 + at.X * scale, view.Y / 2 - at.Y * scale
		return V3.new(x, y, depth), depth > 0 and x >= 0 and y >= 0 and x <= view.X and y <= view.Y
	end
	local G = group(methods, "GuiService")
	function G.GetGuiInset(o)
		return V2.new(0, o._dm.insets.top), V2.new(0, 0)
	end

	local A = group(methods, "ContextActionService")
	local function bind(o, name, fn, touch, ...)
		assert(
			realType(name) == "string" and realType(fn) == "function" and realType(touch) == "boolean",
			"BindAction: bad argument"
		)
		local keys = {}
		for _, key in { ... } do
			assert(typeof_(key) == "EnumItem", "BindAction: input type expected")
			keys[key.Name] = true
		end
		A.UnbindAction(o, name)
		table.insert(o._dm.actions, { name = name, fn = fn, keys = keys, dm = cur })
	end
	A.BindAction = bind
	function A.BindActionAtPriority(o, name, fn, touch, _priority, ...)
		bind(o, name, fn, touch, ...)
	end
	function A.UnbindAction(o, name)
		for i = #o._dm.actions, 1, -1 do
			if o._dm.actions[i].name == name then
				table.remove(o._dm.actions, i)
			end
		end
	end

	local S = group(methods, "Sound")
	local function stopSound(o)
		o._props.IsPlaying = false
	end
	function S.Play(o)
		o._props.IsPlaying = true
		if read(o, "SoundId") == "" then
			Sim.report("[SIM] Sound:Play without SoundId")
		end
		o._run += 1
		local run = o._run
		task_.delay(1 / math.max(read(o, "PlaybackSpeed"), 0.01), function()
			if o._run == run and read(o, "IsPlaying") and not read(o, "Looped") and not o._dead then
				stopSound(o)
				fire(o, "Ended", read(o, "SoundId"))
			end
		end)
	end
	S.Stop, S.Pause = stopSound, stopSound
	function S.Resume(o)
		o._props.IsPlaying = true
	end
	group(methods, "SoundService").PlayLocalSound = function(_, sound)
		S.Play(sound)
	end
	group(methods, "ContentProvider").PreloadAsync = function(_, list, callback)
		assert(realType(list) == "table", "PreloadAsync: list expected")
		task_.wait(0.05)
		for _, item in list do
			if callback then
				callback(tostring(item), E.AssetFetchStatus.Success)
			end
		end
	end
	local coreTries = 0
	group(methods, "StarterGui").SetCoreGuiEnabled = function(_, kind, on)
		assert(typeof_(kind) == "EnumItem" and realType(on) == "boolean", "SetCoreGuiEnabled: bad argument")
		coreTries += 1
		if coreTries == 1 then
			error("SetCoreGuiEnabled must be called after the CoreScripts are ready", 0)
		end
	end
	group(methods, "Debris").AddItem = function(_, inst, seconds)
		task_.delay(seconds or 10, function()
			methods.Instance.Destroy(inst)
		end)
	end
end

-- Globals of a script -------------------------------------------------------------------------------
local function newTweenInfo(time, style, direction, count, reverses, delay)
	local function check(value, kind, name)
		if value ~= nil and typeof_(value) ~= kind then
			error(`TweenInfo.new: {name} must be a {kind}`, 3)
		end
	end
	check(time, "number", "time")
	check(count, "number", "repeatCount")
	check(reverses, "boolean", "reverses")
	check(delay, "number", "delayTime")
	check(style, "EnumItem", "easingStyle")
	check(direction, "EnumItem", "easingDirection")
	return strict("TweenInfo", {
		Time = time or 1,
		EasingStyle = style or E.EasingStyle.Quad,
		EasingDirection = direction or E.EasingDirection.Out,
		RepeatCount = count or 0,
		Reverses = reverses or false,
		DelayTime = delay or 0,
	})
end
local function newRandom(start: number?)
	local state = if start
		then (math.floor(math.abs(start)) % 2147483646) + 1
		else math.floor(nextRandom() * 2147483645) + 1
	local function roll(): number
		state = (state * 16807) % 2147483647
		return (state - 1) / 2147483646
	end
	for _ = 1, 3 do
		roll()
	end
	return strict("Random", {
		NextNumber = function(_, lo, hi)
			return (lo or 0) + roll() * ((hi or 1) - (lo or 0))
		end,
		NextInteger = function(_, lo, hi)
			return math.min(lo + math.floor(roll() * (hi - lo + 1)), hi)
		end,
		Shuffle = function(_, list)
			for i = #list, 2, -1 do
				local j = math.floor(roll() * i) + 1
				list[i], list[j] = list[j], list[i]
			end
		end,
		Clone = function()
			return newRandom(state)
		end,
	})
end
local function stamp(ms: number)
	return strict("DateTime", { UnixTimestampMillis = ms, UnixTimestamp = ms // 1000 })
end
local function newRaycastParams()
	return strict("RaycastParams", {
		FilterType = E.RaycastFilterType.Exclude,
		FilterDescendantsInstances = {},
		RespectCanCollide = false,
		IgnoreWater = false,
		CollisionGroup = "Default",
	}, {
		FilterType = "EnumItem",
		FilterDescendantsInstances = "table",
		RespectCanCollide = "boolean",
		IgnoreWater = "boolean",
		CollisionGroup = "string",
	})
end

local requireModule: (any) -> any
local bytecode: { [string]: string } = {}

local function compile(file: string) -- lune's fs functions yield, so this must not run inside a game thread
	bytecode[file] = bytecode[file]
		or luau.compile(fs.readFile(file), { optimizationLevel = 1, debugLevel = 2 })
end

local function environment(script: any): any
	local dm = script._dm
	local env = {
		game = dm.game,
		workspace = dm.workspace,
		script = script,
		shared = dm.shared,
		_G = dm.global,
		task = task_,
		typeof = typeof_,
		type = type_,
		Enum = E,
		math = setmetatable({
			random = function(lo, hi)
				local r = nextRandom()
				if lo == nil then
					return r
				end
				if hi == nil then
					lo, hi = 1, lo
				end
				assert(hi >= lo, "invalid argument #2 to 'random' (interval is empty)")
				return math.min(math.floor(lo + r * (hi - lo + 1)), hi)
			end,
		}, { __index = math }),
		os = {
			clock = function()
				return 1000 + Sim.now
			end,
			time = function()
				return EPOCH + math.floor(Sim.now)
			end,
			date = os.date,
		},
		time = function()
			return Sim.now
		end,
		tick = function()
			return EPOCH + Sim.now
		end,
		string = string,
		table = table,
		coroutine = coroutine,
		utf8 = utf8,
		bit32 = bit32,
		buffer = buffer,
		debug = debug,
		assert = assert,
		error = error,
		pcall = pcall,
		xpcall = xpcall,
		select = select,
		next = next,
		pairs = pairs,
		ipairs = ipairs,
		tostring = tostring,
		tonumber = tonumber,
		unpack = unpack,
		rawget = rawget,
		rawset = rawset,
		rawequal = rawequal,
		rawlen = rawlen,
		setmetatable = setmetatable,
		newproxy = newproxy,
		getmetatable = function(value)
			if typeof_(value) == "Instance" then
				return "The metatable is locked"
			end
			return getmetatable(value)
		end,
		print = function(...)
			if Sim.verbose then
				print("  [print]", ...)
			end
		end,
		warn = function(...)
			local words = {}
			for i = 1, select("#", ...) do
				words[i] = clean(tostring((select(i, ...))))
			end
			record(Sim.warnings, table.concat(words, " "), debug.traceback())
		end,
		require = function(target)
			if realType(target) == "string" then
				local at = script._parent
				local path = target
				while true do
					if string.sub(path, 1, 2) == "./" then
						path = string.sub(path, 3)
					elseif string.sub(path, 1, 3) == "../" then
						path = string.sub(path, 4)
						at = at and at._parent
					else
						break
					end
				end
				for _, name in string.split(path, "/") do
					at = at and methods.Instance.FindFirstChild(at, name)
				end
				if not at then
					error(`require: cannot find "{target}" from {fullName(script)}`, 2)
				end
				target = at
			end
			return requireModule(target)
		end,
		Instance = {
			new = function(class, parent)
				if realType(class) ~= "string" then
					error("Instance.new: string expected", 2)
				end
				local def = Api.class(class)
				local ok = def and pcall(roblox.Instance.new, class)
				if not ok or not def or def.chain.GuiBase == nil and (class == "Instance") then
					error(`Unable to create an Instance of type "{class}"`, 2)
				end
				local o = newInstance(class, dm)
				if parent then
					setParent(o, parent)
				end
				return o
			end,
		},
		TweenInfo = { new = newTweenInfo },
		Random = { new = newRandom },
		RaycastParams = { new = newRaycastParams },
		DateTime = {
			now = function()
				return stamp(math.floor((EPOCH + Sim.now) * 1000))
			end,
			fromUnixTimestamp = function(s)
				return stamp(s * 1000)
			end,
			fromUnixTimestampMillis = stamp,
		},
	}
	for _, name in
		{
			"Vector2",
			"Vector3",
			"CFrame",
			"UDim",
			"UDim2",
			"Color3",
			"ColorSequence",
			"ColorSequenceKeypoint",
			"NumberSequence",
			"NumberSequenceKeypoint",
			"NumberRange",
			"Font",
			"Rect",
			"BrickColor",
			"Ray",
			"Region3",
			"PhysicalProperties",
			"Content",
			"Faces",
			"Axes",
		}
	do
		env[name] = roblox[name]
	end
	env.Vector3 = setmetatable({
		fromNormalId = function(face)
			local v = {
				Top = V3.new(0, 1, 0),
				Bottom = V3.new(0, -1, 0),
				Front = V3.new(0, 0, -1),
				Back = V3.new(0, 0, 1),
				Right = V3.new(1, 0, 0),
				Left = V3.new(-1, 0, 0),
			}
			return v[face.Name]
		end,
	}, { __index = roblox.Vector3 })
	return setmetatable(env, {
		__index = function(_, key)
			error(`unknown global '{key}'`, 2)
		end,
	})
end
local function run(script: any): any
	local file = script._data and script._data.file
	if not file then -- a script inside a model file
		if script._name == "Setup" and not Sim.withGround then
			return { terrain = function() end } -- pouring the ground takes 8 s; tests/sim/ground.luau does it for real
		end
		file = script._name
		bytecode[file] = bytecode[file]
			or luau.compile(read(script, "Source"), { optimizationLevel = 1, debugLevel = 2 })
	end
	return luau.load(
		bytecode[file],
		{ debugName = file, environment = environment(script), injectGlobals = false, codegenEnabled = true }
	)()
end
function requireModule(module: any): any
	if typeof_(module) ~= "Instance" or module._class.name ~= "ModuleScript" then
		error("Attempted to call require with invalid argument(s).", 3)
	end
	local cache = module._dm.modules
	local entry = cache[module]
	if entry == nil then
		entry = { state = "loading" }
		cache[module] = entry
		local ok, result = xpcall(run, function(problem)
			return { text = clean(problem), trace = debug.traceback() }
		end, module)
		if not ok then
			entry.state = "failed"
			record(Sim.errors, (result :: any).text, (result :: any).trace)
			error("Requested module experienced an error while loading (" .. module._name .. ")", 3)
		end
		if result == nil then
			entry.state = "failed"
			error("Module code did not return exactly one value (" .. module._name .. ")", 3)
		end
		entry.state, entry.value = "done", result
		local hook = Sim.onRequire[module._name]
		if hook and module._dm.side == "client" then
			hook(result)
		end
	elseif entry.state == "loading" then
		local start = Sim.now
		while entry.state == "loading" do
			if Sim.now - start > 3 then
				error("Requested module was required recursively (" .. module._name .. ")", 3)
			end
			task_.wait()
		end
	end
	if entry.state == "failed" then
		error("Requested module experienced an error while loading (" .. module._name .. ")", 3)
	end
	return entry.value
end
Sim.require = function(module: any): any
	local before = cur
	cur = module._dm
	local result = requireModule(module)
	cur = before
	return result
end

-- The place: default.project.json --------------------------------------------------------------------
local models: { [string]: any } = {}
local function fromFile(path: string, dm: any): any
	models[path] = models[path] or roblox.deserializeModel(fs.readFile(path))[1]
	local function convert(src: any): any
		local o = newInstance(src.ClassName, dm, src)
		o._name = src.Name
		o._attributes = src:GetAttributes()
		for _, tag in src:GetTags() do
			o._tags[tag] = true
		end
		for _, kid in src:GetChildren() do
			setParent(convert(kid), o)
		end
		return o
	end
	return convert(models[path])
end
local function fromFolder(path: string, dm: any): any
	local o: any = nil
	for _, init in
		{
			{ "init.server.luau", "Script" },
			{ "init.client.luau", "LocalScript" },
			{ "init.luau", "ModuleScript" },
		}
	do
		if fs.isFile(path .. "/" .. init[1]) then
			o = newInstance(init[2], dm)
			o._data = { file = path .. "/" .. init[1] }
			compile(o._data.file)
		end
	end
	o = o or newInstance("Folder", dm)
	for _, name in fs.readDir(path) do
		local full = path .. "/" .. name
		local kid: any = nil
		if fs.isDir(full) then
			kid = fromFolder(full, dm)
			kid._name = name
		elseif string.match(name, "%.luau$") and not string.match(name, "^init%.") then
			local base = string.gsub(name, "%.luau$", "")
			local class = if string.match(base, "%.server$")
				then "Script"
				elseif string.match(base, "%.client$") then "LocalScript"
				else "ModuleScript"
			kid = newInstance(class, dm)
			kid._name = string.gsub(string.gsub(base, "%.server$", ""), "%.client$", "")
			kid._data = { file = full }
			compile(full)
		end
		if kid then
			setParent(kid, o)
		end
	end
	return o
end

local function newDataModel(side: string): any
	local dm = {
		side = side,
		dead = false,
		loaded = false,
		tags = {},
		tagAdded = {},
		tagRemoved = {},
		parts = {},
		prompts = {},
		geometry = 0,
		pathGrid = nil,
		tweens = {},
		layoutWatch = {},
		modules = {},
		players = {},
		renderSteps = {},
		actions = {},
		closers = {},
		buttons = {},
		keys = {},
		shared = {},
		global = {},
		viewport = V2.new(1280, 720),
		insets = { top = 58, left = 0, right = 0 },
		pointer = V2.new(0, 0),
	} :: any
	dm.game = newInstance("DataModel", dm)
	dm.game._live = true
	dm.game._name = "Game"
	dm.workspace = Sim.make("Workspace", dm, "Workspace", dm.game)
	dm.workspace._props.CurrentCamera = NIL
	local function value(raw: any, now: any): any
		if realType(raw) == "table" and #raw == 3 and (now == nil or typeof_(now) == "Color3") then
			return roblox.Color3.new(raw[1], raw[2], raw[3])
		end
		return raw
	end
	local function build(node: any, into: any)
		for key, raw in node["$properties"] or {} do
			if key == "StreamingEnabled" then
				continue
			end
			local known, now = pcall(read, into, key)
			into[key] = value(raw, if known then now else nil)
		end
		for name, kid in node do
			if string.sub(name, 1, 1) == "$" then
				continue
			end
			local o: any
			if kid["$path"] then
				local path = kid["$path"]
				o = if fs.isDir(path) then fromFolder(path, dm) else fromFile(path, dm)
				o._name = name
				setParent(o, into)
			elseif into == dm.game then
				o = if name == "Workspace" then dm.workspace else dm.game:GetService(name)
				if side == "client" and name == "ServerScriptService" then
					continue
				end
			else
				o = Sim.make(kid["$className"] or name, dm, name, into)
			end
			build(kid, o)
		end
	end
	build(serde.decode("json", fs.readFile((require("@lune/process") :: any).env.PROJECT or "default.project.json")).tree, dm.game)
	if side == "server" then
		dm.workspace._props.Terrain = Sim.make("Terrain", dm, "Terrain", dm.workspace)
	end
	return dm
end

-- Server, players, characters --------------------------------------------------------------------------
Sim.server = nil :: any
Sim.clients = {} :: { any }

function Sim.startServer()
	local dm = newDataModel("server")
	dm.loaded = true
	Sim.server = dm
	cur = dm
	for _, script in descendants(dm.game:GetService("ServerScriptService")) do
		if script._class.name == "Script" then
			task_.spawn(run, script)
		end
	end
	cur = nil
	flushDeferred()
	return dm
end
function Sim.stopServer() -- BindToClose has 30 s
	local dm = Sim.server
	local open = 0
	for _, fn in dm.closers do
		open += 1
		local before = cur
		cur = dm
		task_.spawn(function()
			fn()
			open -= 1
		end)
		cur = before
	end
	local limit = Sim.now + 30
	while open > 0 and Sim.now < limit do
		Sim.frame()
	end
	if open > 0 then
		Sim.report("[SIM] BindToClose took longer than 30 s")
	end
	dm.dead = true
end

local function newCharacter(dm: any, name: string): any
	local model = newInstance("Model", dm)
	model._name = name
	local function part(partName: string, size: any, at: any): any
		local p = newInstance("Part", dm)
		p._name = partName
		p._props.Size, p._props.CFrame, p._character = size, at, true
		setParent(p, model)
		return p
	end
	local root = part("HumanoidRootPart", V3.new(2, 2, 1), CF.new(0, 0, 0))
	root._props.Transparency = 1
	local body, head =
		part("UpperTorso", V3.new(2, 1.6, 1), CF.new(0, 0.2, 0)),
		part("Head", V3.new(1.2, 1.2, 1.2), CF.new(0, 1.6, 0))
	for _, p in { root, body, head } do
		p._props.CanCollide = false
	end -- the walker of the mock does its own checks
	Sim.make("Attachment", dm, "RootAttachment", root)
	local humanoid = Sim.make("Humanoid", dm, "Humanoid", model)
	model._props.PrimaryPart = root
	return model, humanoid
end
local function moveLater(client: any, target: any)
	local clientModel = read(client.player, "Character")
	table.insert(client.moves, { at = Sim.now + Sim.latency, model = clientModel, target = target })
end

function Sim.spawnCharacter(client: any)
	local server, player = Sim.server, client.serverPlayer
	local at = CF.new(0, 5, 0)
	for _, d in descendants(server.workspace) do
		if d._class.name == "SpawnLocation" then
			at = read(d, "CFrame") * CF.new(0, read(d, "Size").Y / 2 + 3, 0)
		end
	end
	local model, humanoid = newCharacter(server, player._name)
	player._props.Character = model
	setParent(model, server.workspace)
	fire(player, "CharacterAdded", model)
	flushDeferred()
	model:PivotTo(at)
	model._onPivot = function(target)
		moveLater(client, target)
	end
	humanoid._onDied = function()
		if client.humanoid then
			client.humanoid.Health = 0
		end
		task_.delay(read(server.game:GetService("Players"), "RespawnTime"), function()
			if client.dead or player._parent == false then
				return
			end
			Sim.removeCharacter(client)
			Sim.spawnCharacter(client)
		end)
	end
	local copy, copyHumanoid = newCharacter(client, player._name)
	copy:PivotTo(at)
	client.humanoid = copyHumanoid
	client.player._props.Character = copy
	client.controls.moveTo = nil
	for _, gui in table.clone(client.playerGui._kids) do
		if gui._class.chain.LayerCollector and read(gui, "ResetOnSpawn") and client.spawned then
			gui:Destroy()
		end
	end
	client.spawned = true
	setParent(copy, client.workspace)
	fire(client.player, "CharacterAdded", copy)
	client.camera._props.CameraSubject = copyHumanoid
	flushDeferred()
end
function Sim.removeCharacter(client: any)
	for _, player in { client.serverPlayer, client.player } do
		local model = read(player, "Character")
		if model then
			fire(player, "CharacterRemoving", model)
			flushDeferred()
			model:Destroy()
			player._props.Character = NIL
		end
	end
end

local PLAYER_MODULE = "tests/sim/playermodule.luau"
compile(PLAYER_MODULE)
function Sim.join(userId: number, device: any): any
	local server = Sim.server
	local dm = newDataModel("client")
	dm.server = server
	dm.moves = {}
	dm.viewport = device.viewport
	dm.insets = device.insets or dm.insets
	local name = "Player" .. userId
	local serverPlayer = newInstance("Player", server)
	serverPlayer._name, serverPlayer._props.UserId, serverPlayer._client = name, userId, dm
	dm.serverPlayer = serverPlayer
	dm.player = Sim.make("Player", dm, name, dm.game:GetService("Players"))
	dm.player._props.UserId = userId
	dm.players = { dm.player }
	dm.game:GetService("Players")._props.LocalPlayer = dm.player
	dm.playerGui = Sim.make("PlayerGui", dm, "PlayerGui", dm.player)
	dm.camera = Sim.make("Camera", dm, "Camera", dm.workspace)
	dm.camera._props.ViewportSize = device.viewport
	dm.camera._props.CameraType = E.CameraType.Custom
	dm.workspace._props.CurrentCamera = dm.camera
	dm.controls = { on = true }
	dm.input = dm.game:GetService("UserInputService")
	local input = dm.input._props
	input.TouchEnabled, input.KeyboardEnabled, input.MouseEnabled =
		device.touch, not device.touch, not device.touch
	dm.touch = device.touch
	local chat = dm.game:GetService("TextChatService")
	Sim.make("ChatWindowConfiguration", dm, nil, chat)
	if device.touch then
		local touchGui = Sim.make("ScreenGui", dm, "TouchGui", dm.playerGui)
		touchGui._props.ResetOnSpawn = false
		local frame = Sim.make("Frame", dm, "TouchControlFrame", touchGui)
		frame._props.Size, frame._props.BackgroundTransparency = U2.fromScale(1, 1), 1
		local jump = Sim.make("ImageButton", dm, "JumpButton", frame)
		local small = math.min(device.viewport.X, device.viewport.Y) <= 500
		local size = if small then 70 else 120
		jump._props.Size = U2.fromOffset(size, size)
		jump._props.Position = U2.new(1, -(size * 1.5 - 10), 1, -size - 20)
	end
	table.insert(server.players, serverPlayer)
	setParent(serverPlayer, server.game:GetService("Players"))
	table.insert(Sim.clients, dm)
	cur = server
	fire(server.game:GetService("Players"), "PlayerAdded", serverPlayer)
	flushDeferred()
	Sim.spawnCharacter(dm)
	cur = dm
	-- the client starts a moment later
	task_.delay(0.3, function()
		local scripts = Sim.make("PlayerScripts", dm, "PlayerScripts", dm.player)
		local module = Sim.make("ModuleScript", dm, "PlayerModule", scripts)
		module._data = { file = PLAYER_MODULE }
		module._dm.global.__controls = dm.controls
		for _, kid in dm.game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"):GetChildren() do
			setParent(kid:Clone(), scripts)
		end
		dm.scripts = scripts
		for _, script in descendants(scripts) do
			if script._class.name == "LocalScript" then
				task_.spawn(run, script)
			end
		end
	end)
	task_.delay(0.6, function()
		dm.loaded = true
		fire(dm.game, "Loaded")
	end)
	cur = nil
	return dm
end
function Sim.leave(client: any)
	local server = Sim.server
	client.dead = true
	cur = server
	table.remove(server.players, table.find(server.players, client.serverPlayer))
	fire(server.game:GetService("Players"), "PlayerRemoving", client.serverPlayer)
	flushDeferred()
	local character = read(client.serverPlayer, "Character")
	if character then
		character:Destroy()
	end
	setParent(client.serverPlayer, nil)
	table.remove(Sim.clients, table.find(Sim.clients, client))
	for conn in Sim.connections do
		if conn._dm == client then
			Sim.connections[conn] = nil
		end
	end
	cur = nil
end

-- One frame -----------------------------------------------------------------------------------------
Sim.beforeFrame = nil :: (() -> ())?
local function replicate(client: any) -- things the server made at run time in ReplicatedStorage
	local target = client.game:GetService("ReplicatedStorage")
	for _, kid in Sim.server.game:GetService("ReplicatedStorage")._kids do
		if not methods.Instance.FindFirstChild(target, kid._name) and Sim.now >= client.joined + 0.1 then
			local function copy(from: any): any
				local new = newInstance(from._class.name, client)
				new._name = from._name
				for _, k in from._kids do
					setParent(copy(k), new)
				end
				return new
			end
			setParent(copy(kid), target)
		end
	end
end
local function shownPrompts(client: any)
	local character = read(client.player, "Character")
	local root = character and methods.Instance.FindFirstChild(character, "HumanoidRootPart")
	local best: { [string]: any } = {}
	if root and read(client.humanoid, "Health") > 0 then
		local here = read(root, "CFrame").Position
		for prompt in client.prompts do
			if not read(prompt, "Enabled") then
				continue
			end
			local parent = prompt._parent
			local at = if parent._class.chain.BasePart
				then read(parent, "CFrame").Position
				elseif parent._class.name == "Attachment" then parent.WorldPosition
				elseif parent._class.name == "Model" then parent:GetPivot().Position
				else nil
			if not at then
				continue
			end
			local away = (at - here).Magnitude
			local key = read(prompt, "KeyboardKeyCode").Name
			if away <= read(prompt, "MaxActivationDistance") and (not best[key] or away < best[key].away) then
				best[key] = { prompt = prompt, away = away }
			end
		end
	end
	client.shown = best
end
function Sim.frame()
	local dt = 1 / 60
	Sim.now += dt
	Sim.frames += 1
	if Sim.beforeFrame then
		Sim.beforeFrame()
	end
	flushDeferred()
	deliver()
	for _, client in table.clone(Sim.clients) do
		client.joined = client.joined or Sim.now
		replicate(client)
		for i = #client.moves, 1, -1 do
			local move = client.moves[i]
			if move.at <= Sim.now then
				table.remove(client.moves, i)
				if move.model and not move.model._dead then
					move.model:PivotTo(move.target)
				end
				client.controls.moveTo = nil
			end
		end
		cur = client
		if client.step then
			client.step(dt)
		end -- walking
		local camera = read(client.workspace, "CurrentCamera")
		local character = read(client.player, "Character")
		if camera and character and read(camera, "CameraType").Name == "Custom" then
			camera._props.CFrame =
				CF.lookAt(character:GetPivot().Position + V3.new(0, 6, 12), character:GetPivot().Position)
		end
		Sim.stepTweens(client, dt)
		local steps = {}
		for _, s in client.renderSteps do
			table.insert(steps, s)
		end
		table.sort(steps, function(a, b)
			return a.priority < b.priority
		end)
		for _, s in steps do
			task_.spawn(s.fn, dt)
		end
		local service = client.game:GetService("RunService")
		fire(service, "PreRender", dt)
		fire(service, "RenderStepped", dt)
		flushDeferred()
		for i = #client.layoutWatch, 1, -1 do
			local w = client.layoutWatch[i]
			if w.inst._dead then
				table.remove(client.layoutWatch, i)
				continue
			end
			local new = read(w.inst, w.key)
			if new ~= w.last then
				w.last = new
				w.signal:_fire()
			end
		end
		flushDeferred()
		if Sim.frames % 6 == 0 then
			shownPrompts(client)
		end
	end
	cur = nil
	runTimers()
	local all = table.clone(Sim.clients)
	if Sim.server and not Sim.server.dead then
		table.insert(all, 1, Sim.server)
	end
	for _, dm in all do
		local service = dm.game:GetService("RunService")
		cur = dm
		if dm.side == "server" then
			Sim.stepTweens(dm, dt)
		end
		fire(service, "Stepped", Sim.now, dt)
		fire(service, "PreSimulation", dt)
		fire(service, "PostSimulation", dt)
		fire(service, "Heartbeat", dt)
		flushDeferred()
	end
	cur = nil
end
function Sim.run(seconds: number)
	local limit = Sim.now + seconds
	while Sim.now < limit do
		Sim.frame()
	end
end
function Sim.as(dm: any, fn: () -> ())
	local before = cur
	cur = dm
	task_.spawn(fn)
	flushDeferred()
	cur = before
end

Sim.E = E
Sim.read = read
Sim.newInstance = newInstance
Sim.flush = flushDeferred
return Sim
