# eurofunk game: project guide (read this first)

Private Roblox game for coworkers. PC only: mouse and keyboard, big screens. Never publish, no public links.
No employee names or photos, no real customers, no real security details, no emergency numbers.

Save tokens: open only the files your part needs, search with grep, never read `assets/maps/*.rbxm` (generated, megabytes) or `src/vendor`.

## Map of the repo
| Path | What |
|---|---|
| `docs/CONTRACT.md` | All rules between parts: steps, actions, effects, anchors, module APIs. Change it when behaviour changes |
| `src/shared/` | Pure logic, testable without Roblox. `Types` state, `Game` reducer, `Economy`, `Steps`, `Text` (all texts), `DeskFitLogic`, `TripLogic`, `RackLogic`, `SoundMap` |
| `src/server/` | `init.server` start, `Actions` input checks, `PlayerData` saving (ProfileStore), `Remotes` |
| `src/shared/depts/`, `src/shared/tasks/`, `src/client/tasks/` | Departments after the story day: data and texts, pure task rules, task screens. Read section "Departments" of the contract and `src/client/TaskCtx.luau` |
| `src/client/` | `init.client` starts modules. `Store` state from server, `Bus` events, `UIKit` UI parts, `Hud`, `Phone`, `Result`, `World` (prompts, doors), `Npc`, `Waypoints`, `Run` (Shift), `Dialog`, `Lift`, `PhoneShop`, `PhoneCareer`, `PhoneLost`, `SnackBar`, `LostAndFound`, `Morning` (surprise of the day), `TaskHost` with `TaskCards`, `ProjectTable`, `Globe`, `Handover`, `Moments` (career, built with `FullScreen`), `DeskFit`, `Trip` (sessions) with `Cutscene`, `BuildDesk`, `ServerRack`, `Devices`, `TestCall`, `Sound` |
| `build/maps/` | Scripts that generate the maps: `ef1`, `ef1first`, `ef1top`, `ef2ground`, `ef2first`, `ef2top`, `ef8first`, `ef8top`, `musterstadt`, `vans` |
| `build/lib/` | `kit` (parts in meters), `furniture`, `edesk`, `logo`, `shell` (walls, doors, lamps, stations for new floors), `studio`, `extras` (signs, guests, trays, robots), `lostspots` (rules for `LostSpot`, used by the checks) |
| `assets/surroundings/` | The real outside: 5 FBX files that the user imports once in Studio, `StJohann.rbxmx` with the `Setup` script. Read its README. The ground is poured by `Setup.terrain()` at server start when `Workspace.StJohann` exists. `src/client/Surroundings.luau` keeps only the floor of the player (and the town on EF1) in the client Workspace. The blocky town (`stjohann.luau`, `lite.json`) is not used any more |
| `tests/`, `tests/sim/` | Logic tests and a robot that plays the whole game in a fake Roblox |

Flow: client `Store.send(action)` -> server `Game.apply` -> new state plus effects -> client modules react.

## Fixed values
1 m = 3.571 studs. EF1 door = (0,0,0), Musterstadt = (14000,0,0), EF2Top x 16000, EF1First 18000, EF8First 20000, EF2Ground 22000, EF1Top 24000, EF8Top 26000, EF2First 28000 studs, floors at y = 0. Red #E4003B, grey #8A9099, near-black #1A1D21.

## Commands (from the repo root)
    export PATH=/home/user/tools/bin:$PATH      # rojo lune selene stylua luau-lsp, see /home/user/tools/README.md
    lune run build/maps/ef1.luau                # then build/check_ef1.luau
    lune run build/maps/ef2top.luau             # then build/check_ef2top.luau
    lune run build/maps/ef1first.luau           # then build/check_ef1first.luau
    lune run build/maps/ef1top.luau             # then build/check_ef1top.luau
    lune run build/maps/ef8first.luau           # then build/check_ef8first.luau
    lune run build/maps/ef2ground.luau          # then build/check_ef2ground.luau
    lune run build/maps/ef8top.luau             # then build/check_ef8top.luau
    lune run build/maps/ef2first.luau           # then build/check_ef2first.luau
    lune run build/maps/musterstadt.luau        # then build/check_musterstadt.luau
    lune run build/maps/vans.luau
    lune run tests/sim/imported.luau            # game as after the import in Studio; then PROJECT=out/imported/project.json lune run tests/sim/ground.luau (or lift, extras, playthrough pc)
    for t in game departments text sound deskfit trip rack shop extras; do lune run tests/$t.luau & done; wait
    lune run tests/sim/playthrough.luau pc      # robot, about 6 min, run it in the background once at the end
    lune run tests/balance.luau                 # how long each step takes with the real numbers (target: CEO after 2 to 3 h, world full after 13 to 15 h)
    lune run tests/sim/tasks.luau WallBuilder:3 ExamMSol   # robot plays single tasks; tests/sim/lift.luau: lift and shop; tests/sim/company.luau: career, globe, handover; tests/sim/extras.luau: snacks, lost things, surprise of the day
    build/ui/shoot.sh task-briefing hud          # pictures of screens, extra shots in build/ui/extra
    rojo build -o out/game.rbxlx
    /home/user/tools/render/render.sh out/game.rbxlx out/x.png camX,camY,camZ lookX,lookY,lookZ
