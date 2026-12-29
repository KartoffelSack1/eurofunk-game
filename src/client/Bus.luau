--!strict
-- Client event bus. Event names are listed in docs/CONTRACT.md.
--   local off = Bus.on("OpenPhone", function() ... end)   -- off() stops listening
--   Bus.fire("Sound", "click")
-- Every handler runs in its own thread, so an error in one never stops the others.
local Bus = {}

type Handler = (...any) -> ()
local handlers: { [string]: { Handler } } = {}

function Bus.on(name: string, fn: Handler): () -> ()
	local list = handlers[name] or {}
	handlers[name] = list
	table.insert(list, fn)
	return function()
		local index = table.find(list, fn)
		if index then
			table.remove(list, index)
		end
	end
end

function Bus.fire(name: string, ...: any)
	local list = handlers[name]
	if not list then
		return
	end
	for _, fn in table.clone(list) do
		task.spawn(fn, ...)
	end
end

return Bus
