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
	api.group({ "dialog-itcorelead", "dialog-itcoremate1", "dialog-itcoremate2" }, function()
		for _, id in { "ITCoreLead", "ITCoreMate1", "ITCoreMate2" } do
			api.career({ met = if id == "ITCoreLead" then {} else { ITCore = true } })
			api.fire("Dialog", id)
			api.run(4)
			api.save("dialog-" .. string.lower(id), "ef1-comsol")
			for _ = 1, 12 do
				api.me:key("E")
			end
			api.run(0.5)
		end
	end)
	api.group({ "dialog-productionlead", "dialog-productionmate1", "dialog-productionmate2" }, function()
		for _, id in { "ProductionLead", "ProductionMate1", "ProductionMate2" } do
			api.career({ met = if id == "ProductionLead" then {} else { Production = true } })
			api.fire("Dialog", id)
			api.run(4)
			api.save("dialog-" .. string.lower(id), "ef1-comsol")
			for _ = 1, 12 do
				api.me:key("E")
			end
			api.run(0.5)
		end
	end)
	api.group({ "dialog-boardlead", "dialog-boardmate1", "dialog-boardmate2" }, function()
		for _, id in { "BoardLead", "BoardMate1", "BoardMate2" } do
			api.career({ met = if id == "BoardLead" then {} else { Board = true } })
			api.fire("Dialog", id)
			api.run(4)
			api.save("dialog-" .. string.lower(id), "ef1-comsol")
			for _ = 1, 12 do
				api.me:key("E")
			end
			api.run(0.5)
		end
	end)
	api.group({ "dialog-cook8", "dialog-storekeeper" }, function()
		for _, id in { "Cook8", "Storekeeper" } do
			api.career({})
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
