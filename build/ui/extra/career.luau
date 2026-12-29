-- Lift, shop, career and the HUD after the story day.
return function(api: any)
	api.group({ "hud-income" }, function()
		api.career({ upgrades = { Scripts = 3 }, streak = 3 })
		api.run(12)
		api.save("hud-income", "ef1-comsol")
		api.push({ money = 700 }, {
			{ type = "Reward", money = 60, xp = 15 },
			{ type = "DepartmentPassed", dept = "MSol" },
		})
		api.run(1.2)
		api.save("hud-passed", "ef1-comsol")
		api.run(6)
		api.push(
			{ money = 734, streak = 0, clockedIn = false, upgrades = {} },
			{ { type = "DayDone", day = 5, money = 34 } }
		)
		api.run(1.2)
		api.save("hud-daydone", "ef1-comsol")
		api.run(6)
	end)
	local function app(tab: string)
		api.me:click(api.me:button("Phone", tab), tab)
		api.run(0.6)
	end
	api.group(
		{ "shop", "shop-end", "shop-first", "career", "career-exam", "career-new", "career-path" },
		function()
			api.push({ step = "BuyLaptop", clockedIn = true, chip = true, laptop = 0, money = 15 })
			api.key("P")
			app("Upgrades")
			api.save("shop-first", "ef1-comsol")
			api.key("P")
			api.career({
				upgrades = { Certificates = 2, Scripts = 3 },
				streak = 2,
				money = 140,
				dayEarned = 240,
			})
			api.key("P")
			app("Upgrades")
			api.save("shop", "ef1-comsol")
			api.me:reveal(api.me:button("Phone", "BuyScripts"))
			api.run(0.2)
			api.save("shop-end", "ef1-comsol")
			api.push(
				{ laptop = 10, money = 3250000, upgrades = { Certificates = 14, Scripts = 50, Coffee = 8 } },
				{
					{ type = "UpgradeBought", id = "Coffee", level = 8 },
				}
			)
			api.run(0.12)
			api.save("shop-rich", "ef1-comsol")
			api.career({ met = {}, clockedIn = false })
			app("Tasks")
			api.save("career-new", "ef1-comsol")
			local tasks = {
				WallBuilder = { level = 2, stars = 3, plays = 2 },
				SignalSwitcher = { level = 1, stars = 1, plays = 1 },
			}
			api.career({ tasks = tasks, streak = 3, dayEarned = 240, upgrades = { Certificates = 2 } })
			api.run(0.3)
			api.save("career", "ef1-comsol")
			tasks = table.clone(tasks)
			tasks.StationDisplay = { level = 2, stars = 2, plays = 1 }
			api.career({ tasks = tasks })
			api.run(0.3)
			api.me:reveal(api.me:gui("Phone"):FindFirstChild("Exam", true))
			api.save("career-exam", "ef1-comsol")
			app("Career")
			api.save("career-path", "ef1-comsol")
			api.key("P")
		end
	)
	-- the lift: two floors, then seven invented ones
	api.group({ "lift", "lift-locked", "lift-doors", "lift-ride", "lift-seven" }, function()
		api.career({ place = "EF1" })
		api.fire("OpenLift")
		api.run(1)
		api.save("lift", "ef1-lobby")
		api.me:key("Two")
		api.run(0.12)
		api.save("lift-doors", "ef1-lobby")
		api.run(0.7)
		api.save("lift-ride", "ef1-lobby")
		api.run(7)
		api.save("lift-refused", "ef1-lobby")
		api.me:key("Q")
		api.run(0.5)
		local places: any
		api.Sim.as(api.client, function()
			places = api.Sim.require(api.client.game:GetService("ReplicatedStorage").Shared.Places)
		end)
		for i, name in { "First Level Support", "IT Core", "Production", "Projects", "Management" } do
			table.insert(places.list, {
				id = "Fake" .. i,
				building = if i < 3 then "EF8" else "EF1",
				floor = "First floor",
				name = name,
				info = "Only here for the picture",
				x = 9000 * i,
			})
		end
		api.fire("OpenLift")
		api.run(0.6)
		api.me:key("Five")
		api.run(0.5)
		api.save("lift-seven", "ef1-lobby")
		api.me:key("Q")
		for _ = 1, 5 do
			table.remove(places.list)
		end
		api.run(0.5)
	end)
end
