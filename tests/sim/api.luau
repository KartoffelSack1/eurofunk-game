-- Reads the Roblox type definitions, so the mock knows every class, property, event and method.
local fs = require("@lune/fs")
local process = require("@lune/process")

local PATH = process.env.ROBLOX_TYPES or "/home/user/tools/types/globalTypes.d.luau"

export type Member = { kind: "p" | "e" | "f", type: string, deprecated: boolean }
export type Class = {
	name: string,
	parent: string?,
	own: { [string]: Member },
	all: { [string]: Member }?,
	chain: { [string]: boolean }?,
	methods: { [string]: any },
}

local classes: { [string]: Class } = {}
do
	local current: Class? = nil
	local deprecated = false
	for _, line in string.split(fs.readFile(PATH), "\n") do
		if current == nil then
			local name, rest = string.match(line, "^declare extern type ([%w_]+)(.*) with")
			if name then
				current =
					{ name = name, parent = string.match(rest, "extends ([%w_]+)"), own = {}, methods = {} }
				classes[name] = current :: Class
				deprecated = false
			end
			continue
		end
		if line == "end" then
			current = nil
			continue
		end
		if string.match(line, "^%s*@") then
			deprecated = deprecated or string.find(line, "deprecated", 1, true) ~= nil
			continue
		end
		local method = string.match(line, "^%s+function ([%w_]+)%(")
		local key, kind = string.match(line, "^%s+([%w_]+): (.+)$")
		if method then
			(current :: Class).own[method] = { kind = "f", type = "function", deprecated = deprecated }
		elseif key and kind then
			(current :: Class).own[key] = {
				kind = if string.sub(kind, 1, 15) == "RBXScriptSignal" then "e" else "p",
				type = kind,
				deprecated = deprecated,
			}
		end
		deprecated = false
	end
end

local Api = { classes = classes }

-- Class with all inherited members, or nil.
function Api.class(name: string): Class?
	local class = classes[name]
	if class == nil or class.all then
		return class
	end
	local all, chain = {}, { [name] = true }
	local parent = class.parent and Api.class(class.parent)
	if parent then
		for key, member in parent.all :: any do
			all[key] = member
		end
		for key in parent.chain :: any do
			chain[key] = true
		end
	end
	for key, member in class.own do
		all[key] = member
	end
	class.all, class.chain = all, chain
	return class
end

function Api.isA(name: string, base: string): boolean
	local class = Api.class(name)
	return class ~= nil and (class.chain :: any)[base] == true
end

return Api
