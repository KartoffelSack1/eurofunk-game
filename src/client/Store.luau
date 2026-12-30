--!strict
-- Client copy of the server state. Read only: never change the table, send an action instead.
--   Store.get() -> State?                      nil only before the first state arrived
--   Store.subscribe(fn(state, effects)) -> off  fn also runs once right after subscribing, with the
--                                               current state and {} so a new screen can draw itself
--   Store.send({ type = "AcceptTrip" })
--   Store.early                               effects that came with the very first state, before any screen was there
--   Store.waitForState(seconds) -> State?
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))

type State = Types.State
type Effect = Types.Effect
type Listener = (state: State, effects: { Effect }) -> ()

local Store = {}
Store.early = {} :: { Effect }

local current: State? = nil
local listeners: { Listener } = {}
local actionRemote: RemoteEvent? = nil
local started = false

local function receive(state: any, effects: any)
	if type(state) ~= "table" then
		warn("[eurofunk] Store: the server sent something that is not a state")
		return
	end
	local first = current == nil
	current = state
	local list: { Effect } = if type(effects) == "table" then effects else {}
	if first then
		Store.early = list
	end
	for _, fn in table.clone(listeners) do
		task.spawn(fn, state, list)
	end
end

function Store.start()
	if started then
		return
	end
	started = true
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	actionRemote = remotes:WaitForChild("Action") :: RemoteEvent
	local stateRemote = remotes:WaitForChild("State") :: RemoteEvent
	-- Roblox keeps events that arrive before this line and delivers them now.
	stateRemote.OnClientEvent:Connect(receive)
end

function Store.get(): State?
	return current
end

function Store.subscribe(fn: Listener): () -> ()
	table.insert(listeners, fn)
	local active = true
	task.defer(function()
		local state = current
		if active and state then
			fn(state, {})
		end
	end)
	return function()
		active = false
		local index = table.find(listeners, fn)
		if index then
			table.remove(listeners, index)
		end
	end
end

function Store.send(action: Types.Action)
	local remote = actionRemote
	if remote then
		remote:FireServer(action)
	else
		warn("[eurofunk] Store: action sent before the connection was ready:", action.type)
	end
end

function Store.waitForState(seconds: number): State?
	local limit = os.clock() + seconds
	while current == nil and os.clock() < limit do
		task.wait()
	end
	return current
end

return Store
