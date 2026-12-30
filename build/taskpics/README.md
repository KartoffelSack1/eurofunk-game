Pictures of a running task (3D scene plus screen). Copy this folder to /tmp/rr, link /home/user/tools/render/node_modules into /tmp/rr/render, then
    SHOTS=start,drag SIZE=1920x1080 lune run /tmp/rr/play.luau RackRoute:3      # shot names: grep 'shot(' tests/sim/tasks/<Id>.luau
    cd /tmp/rr/out; read c l f w h < N.txt; FOV=$f WIDTH=$w HEIGHT=$h node ../render/shoot.mjs N.json N-3d.png $c $l; node ../shot.mjs $PWD/N.html $PWD/N.png $w $h
play.luau is tests/sim/tasks.luau plus `api.shot`.
