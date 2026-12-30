# Globe (`src/client/GlobeKit.luau`, land mask in `src/shared/GlobeMap.luau`)
    local globe = GlobeKit.build(parent, CFrame.lookAt(middle, viewer), 5.6)   -- the LookVector of the CFrame is the side that is shown
- Options (4th argument): `detail` (1 = about 700 parts, below 0.75 = about 290), `land` (one colour), `sea` (colour), `sea_part = false` when the map has a ball already (its radius = the radius you pass).
- `globe.turn(lat, lon, seconds?)` shows a place, `globe.turning()`, `globe.facing()` -> lat, lon. `globe.spin(cf)` = free rotation relative to the start; `globe.look(lat, lon)` gives the rotation that shows a place.
- `globe.at(lat, lon, height?)` -> world point, `globe.place(worldPoint)` -> lat, lon, `globe.visible(lat, lon)` = seen from the camera, not behind the globe.
- `globe.pin(lat, lon, color, size?)` -> Model (parts `Head`, `Plate`). Pins, lines and own parts in `globe.model` turn with the globe (`part.Parent = globe.model`, placed with the present rotation).
- `globe.arc(latA, lonA, latB, lonB, color, width?)`: `show(0..1)` lets it grow from A, `pulse(color?, back?, seconds?)` sends a spark, `color(color, transparency?)`, `width(w)`, `at(share)` world point, `place(latA, lonA, latB, lonB)` new ends, `destroy()`.
- Moon (site `Mondfunk`, its lat 90 is only a placeholder): `globe.moon()` -> Model, stands top right of the globe and does not turn. `globe.moonArc(lat, lon, color, width?)` = line from a town to it.
- `globe.lights(count?)` = small town lights on the land, `{part, lat, lon}`, invisible (Transparency 1) until you show them. `globe.land` = the tiles with `part, lat, lon, color` for day and night.
- `globe.destroy()` removes everything; destroying the parent is fine too.
- Turning is one `PivotTo`: turn while somebody looks, not all day. Lines are 8 to 26 parts each: up to about 30 lines.
- Give it a soft light from the front (PointLight about 2 radii before it), otherwise land looks dark.
- Pure helpers in GlobeMap: `land(lat, lon)`, `near(lat, lon, degrees)`, `angle(a, b, c, d)` in degrees, `between(...)`, `lights(count)`. Test: `tests/tasks/WorldRoutes.luau`.
