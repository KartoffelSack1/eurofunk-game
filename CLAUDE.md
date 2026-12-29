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
| `src/client/` | `init.client` starts modules. `Store` state from server, `Bus` events, `UIKit` UI parts, `Hud`, `Phone`, `Result`, `World` (prompts, doors), `Npc`, `Waypoints`, `Dialog`, `DeskFit`, `Trip` (sessions) with `Cutscene`, `BuildDesk`, `ServerRack`, `Devices`, `TestCall`, `Sound` |
| `build/maps/` | Scripts that generate the maps: `ef1`, `musterstadt`, `vans` |
| `build/lib/` | `kit` (parts in meters), `furniture`, `edesk`, `logo` |
| `tests/`, `tests/sim/` | Logic tests and a robot that plays the whole game in a fake Roblox |

Flow: client `Store.send(action)` -> server `Game.apply` -> new state plus effects -> client modules react.

## Fixed values
1 m = 3.571 studs. EF1 door = (0,0,0), Musterstadt = (2000,0,0) studs, floors at y = 0. Red #E4003B, grey #8A9099, near-black #1A1D21.

## Commands (from the repo root)
    export PATH=/home/user/tools/bin:$PATH      # rojo lune selene stylua luau-lsp, see /home/user/tools/README.md
    lune run build/maps/ef1.luau                # then build/check_ef1.luau
    lune run build/maps/musterstadt.luau        # then build/check_musterstadt.luau
    lune run build/maps/vans.luau
    for t in game departments text sound deskfit trip rack; do lune run tests/$t.luau & done; wait
    lune run tests/sim/playthrough.luau pc      # robot, about 130 s; run once at the end
    rojo build -o out/game.rbxlx
    /home/user/tools/render/render.sh out/game.rbxlx out/x.png camX,camY,camZ lookX,lookY,lookZ
