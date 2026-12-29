-- The department people in the talk box.
return function(api: any)
	api.group({ "dialog-msollead", "dialog-msolmate1", "dialog-msolmate2" }, function()
		for _, id in { "MSolLead", "MSolMate1", "MSolMate2" } do
			api.career({ met = if id == "MSolLead" then {} else { MSol = true } })
			api.fire("Dialog", id)
			api.run(4)
			api.save("dialog-" .. string.lower(id), "ef1-comsol")
			for _ = 1, 12 do
				api.me:key("E")
			end
			api.run(0.5)
		end
	end)
	api.group({ "dialog-itsollead", "dialog-itsolmate1", "dialog-itsolmate2" }, function()
		for _, id in { "ITSolLead", "ITSolMate1", "ITSolMate2" } do
			api.career({ met = if id == "ITSolLead" then {} else { ITSol = true } })
			api.fire("Dialog", id)
			api.run(4)
			api.save("dialog-" .. string.lower(id), "ef1-comsol")
			for _ = 1, 12 do
				api.me:key("E")
			end
			api.run(0.5)
		end
	end)
end
