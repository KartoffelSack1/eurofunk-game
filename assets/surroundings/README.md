# St. Johann im Pongau and eurofunk for Roblox Studio (version 2)

**Nothing here was tested in Roblox Studio.** The files were only checked outside Studio (see "Checks"). Keep the place private.

Made for a gaming PC. Scale: 1 stud = 0.28 m. Same frame as the game map: 0, 0, 0 is the floor centre of the EF1 front door, X = along the street, Y = up, Z = towards the street.

## State

The game file has no town of its own since version 9: before the import there is only the simple outside of EF1. The blocky town of version 8 (`build/maps/stjohann.luau`, `lite.json`, `assets/maps/StJohann.rbxm`) is not used any more, the user did not like it.
Guide for the user: `/mnt/project-files/eurofunk-game/v9/`. Test without Studio: `lune run tests/sim/imported.luau` runs the real `Setup.run()` on stand-ins, then the robots play with `PROJECT=out/imported/project.json`.
After the import the user sends `StJohann.rbxm` (step 8): save it as `assets/surroundings/StJohannImported.rbxm`, put it into `default.project.json` as `Workspace.StJohann` and leave `Outside` out of `Workspace.Map.EF1`.

## Steps

1. Open the game file in Roblox Studio. Save it to Roblox once as a **private** place (File > Save to Roblox), so that meshes can be uploaded. (For a look at the outside alone: a new Baseplate place, delete `Baseplate` and `SpawnLocation`.)
2. Skip this step if ServerStorage already has a folder `StJohann`. Drag `StJohann.rbxmx` from your file manager into the 3D view. A folder `StJohann` appears. Move it into **ServerStorage**.
3. Click **File > Import** and choose these five files together: `campus.fbx`, `surroundings.fbx`, `town.fbx`, `mountains.fbx`, `trees.fbx`.
4. Check these settings for each file, then click **Import**:
   - Scale Unit: **Studs**
   - World Forward: **Front**, World Up: **Top**
   - Merge Meshes: **off**
   - Import Only As Model: **on**
   - Add to Workspace: **on**
   - Invert Negative Faces: **off**

   Wait until all five are done. The models may lie in a wrong place. That is fine, the script moves them.
5. Open the command bar (**Window > Script > Command Bar**, or the Script tab). Paste this line and press Enter:

   `require(game.ServerStorage.StJohann.Setup).run()`

   Studio may stand still for some minutes. In the **Output** window you see the steps and then `FINISHED`. In the game file the script also moves the simple outside of EF1 to ServerStorage > OldOutside.
6. Only in an empty place, the game keeps its own settings: click **Workspace** and look at the Properties: StreamingEnabled = on, StreamingMinRadius = 512, StreamingTargetRadius = 2048. Click **Lighting**: LightingStyle = Realistic. Old Studio versions show **Technology** instead: choose Future. Change by hand what is not set.
7. Set your graphics to a high level: File > Studio Settings > Rendering > Quality Level. In the game: Esc > Settings > Graphics.
8. Right-click Workspace > `StJohann` > **Save to File** and save it as `StJohann.rbxm`. With this file the game can be built again without a new import. The ground is not in it, `Setup.terrain()` makes it at server start.
9. Save. Press **Play**.

Is it right? Stand on the street and look at the glass front with the red band. The name on the white wall must be readable, not mirrored.

## If something is wrong

| Problem | What to do |
|---|---|
| "Missing" in Output | Import that file again, then run `require(game.ServerStorage.StJohann.Setup).meshes()` |
| "other proportions than expected" | World Forward or World Up was changed. Delete the model, import again |
| Everything is still missing | Ask for the GLB files (project files, `eurofunk-surroundings/roblox2/spare_glb`). The script understands both kinds |
| Drag of `StJohann.rbxmx` does not work | Right-click ServerStorage > Insert from File |
| Terrain is missing | Run `.terrain()` in the same way. Or: Terrain Editor > Import, `heightmap_16bit.png` + `colormap.png`, Position 0, 276, 0, Size 4096, 672, 4096 |
| Too slow | Delete `Trees` in Workspace > StJohann first. Then turn off CastShadow for `surroundings` |
| You walk through a wall inside the zone | Run `.zone()` again |

Every step can run again. It replaces the old result. Do not run it in the live game.

## What you get

| File | Size | Meshes | Triangles |
|---|---|---|---|
| `campus.fbx` eurofunk buildings, street, deck, glass bridge, cars | 8.8 MB | 239 | 362,159 |
| `surroundings.fbx` roads, river, houses up to 350 m | 5.6 MB | 82 | 176,967 |
| `town.fbx` houses, roads and ground up to 1147 m | 10.1 MB | 108 | 289,087 |
| `mountains.fbx` real mountains up to 16 km, pulled closer | 1.1 MB | 96 | 23,040 |
| `trees.fbx` tree templates | 0.4 MB | 39 | 8,676 |

- 3,903 trees (1,305 within 350 m, thinner beyond) = 4,342 parts, 499,152 triangles.
- Everything visible: about 1,350,405 triangles. Largest mesh: 17,974 triangles (limit 20,000), longest side 1,982 studs (limit 2,048).
- About 1,920 invisible parts: exact floor, walls round the walkable zone, stairs.
- Voxel ground: 4096 x 4096 studs. It lies 30 cm below roads, yards and water, so it does not poke through.
- Other files: `Setup.luau` and `modules/` (21 scripts, all inside `StJohann.rbxmx`), `palette.png` (colours, already inside the FBX files), `report.json` (all numbers), `preview_*.png` (pictures made in Blender from these files, **not** in Studio).

## For building the game

- `Workspace.StJohann.Zone.Zone.EF1_Door` is the door marker at 0, 0, 0. Its front points out of the house, 45 degrees between -X and +Z like the door of the game map. The attribute `FloorY` is the floor height.
- The way to the door is open. The door leaves, the inside and its walls come from the game map EF1. The first row of the curved glass is clear, so the lobby is visible.
- Changed against reality to fit the inside: the logo wall corner is 2.25 m further west, the red annex about 2 m larger to the south and west.
- Everything is solid only from outside. From inside you look through the house shell.
- Size: ground and town reach 4,096 studs to each side, mountains 9,000 studs. Other floors of the game must stand further away.
- Only the zone has collision: street, forecourt, deck, ramp. Cars have a simple box, street furniture is exact. Everything else has CanCollide off.
- The houses are empty. Windows are slightly see-through.

## Make it again

In the project folder: `./venv/bin/python scripts/export_meshes.py` (about 6 minutes). It reads `out/parts/*.blend`, `out/site.json` and `out/campus.json`. Then delete the old models in Studio and do steps 2 to 5 again.
Only the checks: `./venv/bin/python scripts/export_roblox.py --check`

## Checks

- Done: files read again, names, positions, directions, triangle counts, one material per mesh, faces (under 0.5 % of the area still points the wrong way), ground against roads, a walk test over the whole zone, all scripts with the Luau compiler and one run against stand-ins for the Roblox functions.
- Not done: everything that needs Studio: import, upload checks, look, light, speed, streaming, real collisions.

## Licences and credits

Show this text in the game (for example a credits screen):

> © OpenStreetMap contributors, Overture Maps Foundation (ODbL, openstreetmap.org/copyright)
> Datenquelle: basemap.at (CC BY 4.0)
> Datenquelle: BEV – Bundesamt für Eich- und Vermessungswesen, CC BY 4.0
> © offene Daten Österreichs – Digitales Geländemodell (DGM) Österreich (CC BY 3.0 AT)
> Produced using Copernicus data and information funded by the European Union - EU-DEM layers
> SRTM/GMTED2010 courtesy of the U.S. Geological Survey
> Contains modified Copernicus Sentinel data 2025

- Map data (buildings, roads, land use) is under the ODbL. Some buildings are Microsoft ML footprints, also ODbL. If you publish the game, you may have to offer the changed map data too (`modules/` and the mesh files are made from it).
- The height data was changed: scaled, resampled, lowered under roads, pulled closer for the mountains.
- The eurofunk name and logo belong to the company. Ask before you make the game public.
- This is not legal advice.

Made on 2026-12-30.
