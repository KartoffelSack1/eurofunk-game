-- Stands in for Roblox's PlayerModule. The walker of the simulation looks at `on`.
local state = (_G :: any).__controls
local controls = {}
function controls:Enable(on: boolean?)
	state.on = on ~= false
end
function controls:Disable()
	state.on = false
end
return {
	GetControls = function()
		return controls
	end,
}
