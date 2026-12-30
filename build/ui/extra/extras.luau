-- Snacks, lost things and the surprise of the day.
return function(api: any)
	local Things: any
	api.Sim.as(api.client, function()
		Things = api.Sim.require(api.client.game:GetService("ReplicatedStorage").Shared.LostThings)
	end)
	local function finds(count: number): any
		local lost = {}
		for i = 1, count do
			lost[Things.list[i].id] = true
		end
		return lost
	end
	local function after(changes: any)
		local base = {
			laptopOpen = false,
			laptop = 4,
			money = 640,
			day = 8,
			streak = 2,
			lost = {},
			sites = 0,
			tasks = { WallBuilder = { level = 2, stars = 3, plays = 2 } },
		}
		for key, value in changes do
			base[key] = value
		end
		api.career(base)
	end
	api.group({ "snack", "snack-full", "snack-eat", "snack-half" }, function()
		after({ money = 95 })
		api.fire("OpenSnack")
		api.run(0.8)
		api.save("snack", "ef1-kitchen")
		api.push(
			{ snack = { id = "Semmel", left = 3 }, money = 560 },
			{ { type = "SnackEaten", id = "Semmel", left = 3, price = 80 } }
		)
		api.run(1.2)
		api.save("snack-eat", "ef1-kitchen")
		api.run(4)
		after({ snack = { id = "Knoedel", left = 1 }, day = 2 })
		api.fire("OpenSnack")
		api.run(0.8)
		api.save("snack-full", "ef1-kitchen")
		api.me:key("Q")
		api.run(0.5)
		api.push({ snack = false })
	end)
	api.group({ "extras-hud", "morning" }, function()
		after({ snack = { id = "Semmel", left = 2 }, day = 7, upgrades = { Scripts = 3 } })
		api.push({}, { { type = "NewDay", day = 7, event = "LiftMusic" } })
		api.run(1.5)
		api.save("morning", "ef1-lobby")
		api.run(8)
	end)
	api.group({ "lost-card", "lost-floor", "lost-all" }, function()
		for name, count in { ["lost-card"] = 7, ["lost-floor"] = 24, ["lost-all"] = 32 } do
			local thing = Things.list[count]
			after({ place = thing.place, lost = finds(count) })
			api.push({}, {
				{
					type = "LostFound",
					id = thing.id,
					money = 128,
					count = count,
					floor = count % 4 == 0,
					all = count == 32,
				},
			})
			api.run(1.6)
			api.save(name, "ef1-corridor")
			api.me:key("E")
			api.run(0.5)
		end
	end)
	api.group({ "extras-briefing", "extras-shield" }, function()
		after({ snack = { id = "Semmel", left = 2 }, place = "EF2Top" })
		api.fire("OpenTask", "SignalSwitcher")
		api.run(1)
		api.save("extras-briefing", "ef2top-studio")
		api.push({ snack = { id = "Knoedel", left = 1 } })
		api.me:key("E")
		api.run(0.2)
		api.push({}, { { type = "TaskStarted", task = "SignalSwitcher", level = 1, seed = 5 } })
		api.run(5.5)
		api.save("extras-shield", "ef2top-studio")
		api.me:key("Q")
		api.run(0.5)
		api.me:key("Q")
		api.run(0.5)
		api.push({ task = false })
	end)
	local function app(name: string)
		api.me:click(api.me:button("Phone", name), name)
		api.run(0.6)
	end
	api.group({ "extras-home", "extras-today", "extras-shop", "lost-page", "lost-end" }, function()
		local lost = finds(7)
		lost.EF2Top1, lost.EF2Top3 = true, true
		after({ lost = lost, day = 5, snack = { id = "Semmel", left = 2 } })
		api.key("P")
		api.run(0.6)
		api.save("extras-home", "ef1-lobby")
		app("Tasks")
		api.save("extras-today", "ef1-lobby")
		app("Upgrades")
		api.save("extras-shop", "ef1-lobby")
		app("Lost")
		api.me:click(api.me:button("Phone", "ThingEF12"), "a find")
		api.run(0.3)
		api.save("lost-page", "ef1-lobby")
		after({ lost = finds(32) })
		api.run(0.3)
		api.save("lost-end", "ef1-lobby")
		api.key("P")
		api.run(0.6)
	end)
	-- all 32 pictures and all snacks on one sheet
	api.group({ "lost-sheet" }, function()
		after({ lost = finds(32) })
		api.Sim.as(api.client, function()
			local scripts = api.client.scripts.Client
			local UIKit, Art = api.Sim.require(scripts.UIKit), api.Sim.require(scripts.LostArt)
			local gui = UIKit.screen("Sheet", 90)
			UIKit.box(gui, 0, 0, 1280, 720, UIKit.colors.raised, {})
			for i, thing in Things.list do
				local x, y = 80 + (i - 1) % 8 * 158, 84 + (i - 1) // 8 * 165
				UIKit.box(
					gui,
					x,
					y,
					148,
					155,
					Color3 and Color3.fromHex("#A98AD6") or UIKit.colors.yellow,
					{ c = true, r = 12 }
				)
				Art.picture(gui, thing, x, y, 128, true, 3)
			end
		end)
		api.run(0.2)
		api.save("lost-sheet")
		api.Sim.as(api.client, function()
			api.client.player.PlayerGui.Sheet:Destroy()
		end)
	end)
end
