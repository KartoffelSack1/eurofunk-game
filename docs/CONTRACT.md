# Build contract (first playable piece)

Private game, never publish. No employee names, no customer names, no photos, no secrets of the real building.
Scale: 1 m = 3.571 studs. Style: blocky, friendly, clean. Brand red #E4003B, grey #8A9099, near-black #1A1D21, white.
The word "eurofunk" is written as plain text for now (attribute `Logo=true` on every sign so a real logo can replace it).
Text language: simple English with German work words. ALL player-visible text lives in `src/shared/Text.luau`.
Luau `--!strict`. In `src/shared` only pure modules: no `game`, `Instance`, `task`, `os.clock`; string requires (`require("./Types")`). Client and server
code reach shared through `require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("X"))`.
Every agent edits ONLY its own files. No git commands.

## Data flow
Pure reducer `src/shared/Game.luau`:
- `Game.new(): State`
- `Game.apply(state: State, action: Action, now: number): (State, {Effect})` never mutates, never errors on junk input; an invalid action returns the same state and `{}`.
Server holds the state, applies client actions, fires effects. Client never decides money.
Remotes (created by the server in ReplicatedStorage.Remotes): `Action` RemoteEvent client->server (action), `State` RemoteEvent server->client (state, effects).
Client `Store.luau`: `Store.get(): State?`, `Store.subscribe(fn(state, effects)) -> unsubscribe`, `Store.send(action)`.

## Steps, in order, with waypoint
| step | leaves the step when | waypoint id |
|---|---|---|
| MeetFrontDesk | Talk{npc="FrontDesk"} | FrontDesk |
| ClockIn | ClockIn | TimeClock |
| GoComSol | Talk{npc="ComSolLead"} | ComSol |
| DeskFit | FinishDeskFit accepted once | ComSolBench |
| BuyLaptop | BuyUpgrade{id="Laptop"} level 1 | (phone, no waypoint) |
| HearFlurfunk | HearFlurfunk | CoffeeKitchen |
| LoadVan | AcceptTrip | LoadingBay |
| BuildDesk | all 7 PartIds placed in order Frame,RackBody,Backbone,Top,Touchscreen,Monitors,LightBar | BuildDesk |
| WireRack | all 5 CableIds (Uplink, Desk, Radio, Phone, VideoWall) patched, any order | ServerRack |
| ConnectDevices | Radio and Phone connected | DeviceShelf |
| TestCall | AnswerCall, LocateCall{place="OldOak"}, SendUnit{unit="Fire"} | TestPhone |
| GoHome | ReturnHome | VanMusterstadt |
| ClockOut | ClockOut | TimeClock |
| Done | stays; free play, DeskFit and trips repeatable | none |

## Actions
Talk{npc}; StartDeskFit{level}; FinishDeskFit{level, mistakes}; CancelDeskFit; BuyUpgrade{id}; HearFlurfunk; AcceptTrip;
PlacePart{part} (wrong order = +1 mistake, not placed); ConnectDevice{device, port} (port must equal device, else +1 mistake);
AnswerCall; LocateCall{place} (wrong = +1 mistake); SendUnit{unit} (wrong = +1 mistake); ReturnHome; SetSetting{key, value}.
Server checks: FinishDeskFit only after StartDeskFit and at least 4 s later; AcceptTrip from step LoadVan or Done.

## Effects
Reward{money, xp, reason}; StepChanged{step}; Teleport{to: Place}; Stars{stars, what="DeskFit"|"Trip"}; Mistake{what}; PartPlaced{part}; DeviceConnected{device}; CallAnswered; UnitSent; UpgradeBought{id, level}; NotEnough{need}; Flurfunk{index}.

## Economy (first piece)
DeskFit pays 10/20/35 for level 1/2/3 times (1 + 0.25*laptop), stars: 3 with 0 mistakes, 2 with 1-2, else 1. Laptop costs floor(10*1.25^level), max 10.
Trip pays 100 per star, XP 30 per star; DeskFit XP 10. Trip stars: 3 with at most 1 mistake, 2 with at most 4, else 1. Finishing the test call sets stars and pays.

## Map contract
Built by lune scripts in `build/maps/*.luau` with `build/lib/kit.luau` into `assets/maps/*.rbxm` (one Folder/Model per file). All parts Anchored.
EF1 door origin = (0,0,0), floor top at y=0. Musterstadt origin = (14000,0,0) (its entrance door), floor top y=0. +X right, +Z towards the viewer of the plan.
Anchors are invisible non-colliding Parts, tagged with CollectionService:
- tag `Waypoint`, attribute `Id` = waypoint ids above. EF1: FrontDesk, ComSol, ComSolBench, CoffeeKitchen, LoadingBay. Musterstadt: BuildDesk, ServerRack, DeviceShelf, TestPhone, VanMusterstadt.
- tag `Interact`, attributes `Action`, `Prompt` (key in Text.prompts), position where the prompt shows. Values: `Talk:FrontDesk`, `Talk:ComSolLead`, `DeskFit`, `HearFlurfunk`, `AcceptTrip`, `BuildDesk`, `Devices`, `TestPhone`, `ReturnHome`, `ServerRack` (Musterstadt technical room), `LockLaptop` (EF1, laptop on the Com-Sol desk).
- tag `Spawn`, attribute `Id` = `EF1` or `Musterstadt`; also a SpawnLocation at EF1 outside the door.
- tag `Ambience`, attribute `Id` = Lobby, Office, Kitchen, Garage, ControlRoom, Outside; a big invisible box covering the area.
- tag `NPC`, attributes `Id` (FrontDesk, ComSolLead, Colleague1, Colleague2, GoblinHero, Dispatcher), a floor marker facing where the NPC looks; NPC models are created by the client.
- Locked doors: tag `LockedDoor`, attribute `Room`. Working doors: tag `Door`, a Model with `Leaf` part that is opened by the client/server code.
Musterstadt contains Model `BuildDesk` with 7 child Models named exactly as PartId, complete and in final position; the client hides them and reveals each one when placed. Device models `Radio`, `Phone` and ports as parts tagged `Port`, attribute `Id` = Radio/Phone. The video wall main part is named `VideoWall`.
`assets/maps/Van.rbxm`: Model `Van`, PrimaryPart `Base`, pivot on the ground, facing -Z, side parts named `SideLeft`, `SideRight` with the lettering.

## Client modules (src/client), each returns { start = function() }
`init.client.luau` starts them in this order: Store, Sound, UIKit users (Hud, Phone, Result), Waypoints, World (doors, prompts, NPCs, ambience), Dialog, DeskFit, Trip.
Event bus `src/client/Bus.luau`: `Bus.on(name, fn)`, `Bus.fire(name, ...)`. Names: `Interact` (action string), `OpenPhone`, `Dialog` (npc id), `OpenDeskFit`, `OpenBuildDesk`, `OpenDevices`, `OpenServerRack`, `OpenTestPhone`, `Ambience` (area id), `Distance` (meters), `Sound` (sound key), `Ran` (first run with Shift, module `Run`), `UiBusy` (boolean; HUD hides while true).
`UIKit.luau` API: `UIKit.screen(name, order) -> ScreenGui`; `UIKit.panel(props)`, `UIKit.label(props)`, `UIKit.button(props, onClick)`, `UIKit.icon(...)`; `UIKit.tween(inst, seconds, goals)` (respects reducedMotion); `UIKit.colors`, `UIKit.sizes`. Text never under 16, buttons at least 56 high on touch, bottom corners stay free for thumbstick and jump. Drag must work with mouse AND touch.
Sound keys: click, step, door, locked, correct, wrong, done, coin, upgrade, promotion, phone, plug, van, meow, cheer.

## Text and files
Shared text: `src/shared/Text.luau` with tables `prompts` (key -> string), `steps` (StepId -> {title, hint}), `dialog` (npc id -> {lines}), `flurfunk` (list), `signs`, `call`.
UI modules keep their own few extra strings in one table at the top of their file.
Shared desk model: `build/lib/edesk.luau`, API `edesk.build(cf, parent, opts?) -> Model` with the 7 PartId child Models, origin = floor centre, operator side towards +Z.

## Second round (user feedback)
- **WireRack**: technical room (Serverraum) next to the control room. Action `PatchCable{cable, port}`; port must equal cable, else +1 mistake (`Mistake.what = "Cable"`). Effect `CablePatched{cable}`. Client module `src/client/ServerRack.luau`, opened by Bus `OpenServerRack`, same Session system as the other trip screens.
- **Unlocked laptop**: accepted StartDeskFit sets `laptopOpen = true` once the Laptop upgrade is owned; buying the first Laptop also sets it. Action `LockLaptop` sets it false (effect `LaptopLocked`). HearFlurfunk or AcceptTrip while it is open: effect `Jause{cost}`, cost = min(money, 15), money goes down, `jausen` +1, `laptopOpen` = false. Never blocks progress.
- **Coffee machine**: an expensive but normal office machine, nothing futuristic. The joke is the cheap Spar beans in it.
- **Leberkäse**: everybody loves it (Leberkässemmel on the kitchen table, in dialogs, Jause effect).
- **Benefits**: posters praise the benefits like magic; the only one people really use is the free gym.
- **Refund form**: invented Lehrlingschef "Martin" is mentioned only through the refund form for school costs that never gets approved (status: "in review since 1969"). The joke is the form, never the person. Say "Berufsschule", no school name.
- **Work jacket**: dark softshell with a small white and red eurofunk mark on the chest. Vans are silver with a small logo on the front door and a huge red mark on the rear side.
- Logo from parts: `build/lib/logo.luau`, API `logo.mark(cf, height, parent)` (flat mark facing +Z) and `logo.full(cf, height, parent)` (mark + word).

## Third round
- **PC only**: mouse and keyboard, layouts for 1280x720 up to 2560x1440. No touch code or phone layouts needed any more; the in-game smartphone stays as a menu.
- **Chip** (invented rules, not the real system): MeetFrontDesk gives `chip = true` (effect `ChipReceived`). New step **ClockIn** (after MeetFrontDesk, action `ClockIn`, waypoint and Interact `TimeClock` in the lobby, terminal model with part `TimeClockScreen`) -> GoComSol. After GoHome comes **ClockOut** (action `ClockOut`, same terminal, effect `DayDone{day, money}` where money = 10 bonus) -> Done. In Done the player can ClockIn again: day + 1, minutes = 480, and later ClockOut again for the bonus.
- `minutes`: starts 480 (08:00). DeskFit +30, Flurfunk +15, trip +420, Jause +15. Evening = minutes >= 1020 (17:00). ClockIn sets 480.
- Doors: tag `Door` gets attribute `Access` = `Entrance` | `Department` | `Inside`, and a part `Reader` (small box, light part `ReaderLight`). Entrance and Department doors always need the chip (beep, green light, opens; without chip red light, soft buzz and a friendly hint; the very first way in through the entrance is always open). Inside doors open freely by day and need the chip in the evening.
- Departments: the Com-Sol door opens on your chip from GoComSol on; other department doors say "Your chip does not know this door yet".
- First DeskFit pays 15 instead of 10 on level 1 (so 5 is left after the laptop and the first Jause costs something).
- Sound keys added: beep, buzz, clock. For the career: stamp, fly, rocket, warm. For tasks: swoosh, paper, shred. Going on while something happens: `Bus.fire("Hum", "laser" | "purr")` every frame, ends by itself. While a music slot is empty, `Sound` plays quiet made-up music (`SoundMap.tunes`).
- Extra anchors: `VanSpot` (Id Musterstadt, where the van stands), `CatSpot` (Id OldOak). `LedBlink` parts carry `Rate`. Bus event `DoorsReady`. The garage counts as a Department door. ClockOut needs some work done first.
- The van comes from the surroundings thread (Model ef_van: Root, Body, Branding, wheels). Maps are binary `.rbxm`; use `FontFace`, never `Font`, in map scripts.

## Departments (after the story day)
Data: `shared/Departments.luau` (order, stars, exam rules, tools, rush task) with one file per department in `shared/depts/`; floors in `shared/Places.luau`;
next goal in words and waypoint: `shared/Goals.luau` (HUD, phone and waypoints use only this).
- Flow in a department: clock in -> lift -> talk to the lead (`Talk{npc}`, effect `DepartmentMet{dept}`) -> three tasks, each 3 levels and 1 to 3 stars -> exam from 5 of 9 stars -> tool, next department. Everything open stays playable.
- Actions: `StartTask{task, level}` (task or exam id), `FinishTask{task, mistakes}`, `CancelTask`, `TravelTo{place}`, `BuyUpgrade{id, count?}` (ids in `Economy.upgrades`; `count` = up to so many levels, as far as the money goes, sum from `Game.bulk`; effect `UpgradeBought{id, level, count}`).
- Effects: `TaskStarted{task, level, seed}`, `TaskRefused{task, why}` (Busy, Locked, Elsewhere, ClockIn, MeetLead, Stars, Level), `TaskDone{task, level, stars, mistakes, money, xp, best, opened?, streak, rush}`, `TaskFailed{task, mistakes, allowed}` (exam only), `DepartmentPassed{dept, next?}`, `Teleport{to, lift = true}`. `Reward` comes with every TaskDone.
- State: `met`, `passed`, `tasks[id] = {level, stars, plays}`, `task` (running), `streak`, `dayEarned`, `upgrades`. `Game.bonus(state, taskId?)` = pay factor, `Game.taskRefusal(state, id, level)`, `Game.upgradeOpen(state, id)`, `Economy.perSecond(upgrades)`.

- `src/shared/Shop.luau` (pure, `tests/shop.luau`): shop cards, pay factors, clock-out bonus, lift directory. Phone (`PhoneShop`, `PhoneCareer`), HUD and `Lift` show only this. A new upgrade needs only a line in `Economy.upgrades` (and `WHAT` in Shop, a tile colour in PhoneShop).
- Lift: Bus `OpenLift`. Floor numbers = order in `Places.list`. The ride waits for `state.place`; an answer without it, or none in 5 s, opens the doors here again. Robot: `tests/sim/lift.luau`.

### Map of a department floor
One script `build/maps/<place>.luau` -> `assets/maps/<Place>.rbxm`, model name = place id, entrance (lift) at x = `Places` x in studs, floor top y = 0. Anchors:
`Spawn` Id = place (in front of the lift, looking into the floor); `Waypoint` Id = `Lift`, department ids, task ids, exam ids; `Interact` Action = `Lift`, `Talk:<lead id>`, `Task:<task or exam id>`;
`NPC` Id = lead id and `<Dept>Mate1`, `<Dept>Mate2`; `Ambience`; doors as in EF1 (`Access` Department with `Id` = department id, Inside, `LockedDoor`).
Each task has a **station**: a Model tagged `Station`, attribute `Id` = task id, with an invisible Part `View` (camera position and look direction, -Z forward, FOV 50) and, if the task is played in 3D, an invisible Part `Board` (the play surface, Front face to the camera; the task module builds its movable things there itself).

Built so far: `EF1First`, `EF2Top`, `EF8First`, `EF2Ground`, `EF1Top`, `EF8Top` (Cafeteria, Testbox, meeting rooms), `EF2First` (Lager, test lab, packing, Kaffeeküche) (`build/maps/<name>.luau`, check `build/check_<name>.luau`). They stand at x = 14000 to 28000 studs, because the real outside reaches 9000 studs around EF1. New floors take walls, doors, lamps, anchors and stations from `build/lib/shell.luau` and studio, server and fire station things from `build/lib/studio.luau`; `S.save(path, studs)` shifts the whole floor at the end.
Extra anchor: tag `StationSpot`, Id `ITSol1` to `ITSol3`, 7 x 5 m of free floor for the stations of the next department. An `NPC` whose Id ends with `Lead` and has no role yet is ignored until its department is in `Departments.list`.
People: `npcRoles` gives the name tag; a lead or mate without an own look in `Npc.luau` gets a spare one. Background people sit at every `OfficeDesk` of a floor (`DESKS`), walkers follow `WALKS`. No task module may need free space behind a board except WallBuilder (0.6 m).

### TaskHost and task modules
`src/client/TaskHost.luau` listens to Bus `OpenTask(id)`. It alone talks to the server and owns: briefing card (story, how to, keys, level choice, best stars, what it pays now with streak and rush), 3-2-1 start, frame around the game (title, progress, mistakes left for each star, status line, combo, leave), camera, freezing the player, result card (stars one after the other, money counting up, "Again", "Next level", "Back"), exams (parts one after the other at level 2, mistakes added up, short title card between them), cleanup on leave, death or error.
A task is `src/client/tasks/<TaskId>.luau` with pure rules in `src/shared/tasks/<TaskId>Logic.luau` (test `tests/tasks/<TaskId>.luau`), returns `{ play = function(ctx) end }`; `play` sets everything up and returns at once. `ctx` (type `TaskCtx.Ctx` in `src/client/TaskCtx.luau`):
see that file, it is the whole API. Rules for tasks: always solvable, all randomness from `ctx.random`, no waiting loops without `ctx.alive()`, no timers that punish slow reading at level 1, level 3 really different from level 1 (a new twist, not just more), 40 to 90 seconds a round, one satisfying final moment (the wall lights up).
`src/client/TaskCards.luau` only draws the cards (briefing, exam story, part title, result, reward, failed). `ctx.cleanup` runs when the picture goes away (after the result card), everything else stops at `finish`.
The ScreenGui `Task` has the attribute `Phase`: closed, briefing, part, countdown, playing, saving, result. Keys: E or Enter = red button, R = again, Q or Esc = back (twice in an exam).
Robot: `lune run tests/sim/tasks.luau <TaskId or ExamId or Host> [...]`; `tests/sim/tasks/<TaskId>.luau` plays the task through real mouse and key input in the fake Roblox.
`src/client/tasks/BoardKit.luau`: helpers for tasks played in 3D on the Board (dragging on a plane, sparks, springs). `shared/tasks/WallPictures.luau`: the pictures of the video wall.

## Career and company (after the six departments)
Data: `shared/Projects.luau` (final exam `ExamFinal`, projects of tier 1 and 2; they are exams with several parts), `shared/Company.luau` (places on the globe, legacy, numbers), `shared/depts/Board.luau` (department `Board` on the top floor of EF1). Rules in `Game.luau`, order in `Departments.rank`.
- Rank 0 Apprentice: six departments, then `ExamFinal`. Rank 1 Technician: 4 projects of tier 1. Rank 2 Project lead: 3 projects of tier 2. Rank 3 Head of department: department `Board` (3 tasks, 5 of 9 stars, `ExamBoard`). Rank 4 CEO.
- Exam and projects are started like tasks: Bus `OpenTask(id)`, only on the floor `EF1Top`. Projects can be repeated. `exam.level` = level of the parts (2 when missing).
- Business upgrades in `Economy.upgrades` have a `rank`: Contracts (2), Teams (3), DataCentre and Academy (4). `Game.income(state, now?)` = euros per second with everything, `Game.pays(state, base, level, stars, taskId?)` = pay of a task (a CEO gets at least 45 s of income). On the client now = `workspace:GetServerTimeNow()`.
- Actions: `OpenSite{id}` (only the next place, `Game.nextSite(state)` gives place and price), `Handover{}` (`Game.handover(state)` gives points and whether it is allowed).
- Effects: `ProjectDone{project, stars}`, `Promoted{rank, name}`, `SiteOpened{id, count, last}`, `HandedOver{points, legacy, count}`, `Boost{seconds}` (25% more income after a CEO task), `WelcomeBack{money, seconds, share}` with the first state after joining.
- Screens: `ProjectTable`, `Globe` (office globe and company screen on a stage at 24000, 1600, 0), `Handover`, `Moments` (letter, customer paper, money while away; they wait until no other screen is open). All are built with `FullScreen.new` (open, close, Q/Esc, keys, death) and `FullScreen.text/icon/stamp`; people are drawn by `Figure`. What they show comes from `Shop.ladder`, `Shop.folders`, `Shop.income`. Effects that come with the very first state stay in `Store.early`.
- Robot: `tests/sim/company.luau`; pictures: `build/ui/extra/company.luau`.
- State: `projects`, `sites` (count), `legacy`, `handovers`, `runEarned`, `boostUntil`, `savedAt`.
- Top floor `EF1Top`: x = 24000, script `build/maps/ef1top.luau`. Waypoints `Board`, `SignIt`, `WorldRoutes`, `BigPitch`, `ExamBoard`, `ExamFinal`, `Projects`, `Globe`, `Handover`, `Lift`. Interact: `Projects` (Bus `OpenProjects`), `Globe` (Bus `OpenGlobe`), `Handover` (Bus `OpenHandover`), `Task:ExamFinal`, `Task:ExamBoard` and the tasks. The globe is a Model `CompanyGlobe` in the big office with a Part `Ball` (its size and place are used by `src/client/Globe.luau`).

## Small extras: snacks, lost things, surprise of the day
Pure rules in `shared/Snacks.luau`, `shared/LostThings.luau`, `shared/DayEvents.luau`, tests `tests/extras.luau`, robot `tests/sim/extras.luau`, pictures `build/ui/extra/extras.luau`. All only in free play (step `Done`), never needed to win.
- State: `snack = {id, left}?`, `lost[id] = true`. The event is not saved, it follows from `state.day` (`DayEvents.today(state)`, from day 2, nil in the story).
- Actions: `EatSnack{id}` (`Game.snackPrice`, `Game.snackRefusal`: Closed, Full, SoldOut, NoCake), `PickLost{id}` (only on the floor of the thing, pays `Game.lostPay`).
- Effects: `SnackEaten{id, left, price}`, `SnackDone{id}`, `LostFound{id, money, count, floor, all}` (after a `Reward` with reason "Lost"), `NewDay{day, event}` with ClockIn from day 2.
- `Game.bonus` = shop factors x `DayEvents` pay x snack pay x `LostThings.factor`; events for one task level act in `Game.pays`. `Shop.factors` shows all of them. Walking: `Game.walkSpeed(state)`.
- Mistakes: the Backup Line catches the first one, `Snacks.forgives` the next. `TaskHost` shows both in the header.
- A snack gets smaller with every finished or failed task and exam. The cake is there every fifth day and with the event `Birthday`.
- Events: one line in `DayEvents.list`; the text of the effect is made from `factors`. `signs` hang paper signs at anchors (`Morning.luau`).
- Map: `Interact` Action `Snack` (Bus `OpenSnack`); invisible parts tagged `LostSpot`, `Id` = `<Place>1` to `4`, the thing floats in the middle. The part is a 0.5 m cube, its lower face lies on the floor or shelf. `build/lib/lostspots.luau` checks: in reach (7 studs), in sight, not in a closed room, 12 studs from prompts, not in front of a station. Optional attribute `Where` ("the coffee machine") for the hint of the storekeeper, else the nearest named waypoint within 60 studs. NPC ids `Cook8`, `Storekeeper` (roles in `Text.roles`).
- Client: `SnackBar`, `LostAndFound`, `Morning`, `PhoneLost`; helpers `SnackArt`, `LostArt` (one list of shapes gives the picture and the 3D thing), `LostSpots`. Sounds: `bite`, `jingle`, `liftsong`.
