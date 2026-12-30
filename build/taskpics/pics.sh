#!/bin/bash
# Pictures of a running task: build/taskpics/pics.sh WorldRoutes:1 start,drag [1280x720] [folder in /tmp]
# The robot of tests/sim/tasks.luau plays, `shot(name)` in tests/sim/tasks/<Id>.luau takes the pictures.
export PATH=/home/user/tools/bin:$PATH
R=$(cd "$(dirname "$0")/../.." && pwd); W=/tmp/${4:-rr}; T=${1/:/-level-}
mkdir -p $W/out; cp -r $R/build/taskpics/* $W/; ln -sfn /home/user/tools/render/node_modules $W/render/node_modules
python3 -I - "$R" "$W" <<'P'
import sys
R,W=sys.argv[1:]
s=open(R+'/tests/sim/tasks.luau').read()
up='../..'+R
s=s.replace('require("./runtime")',f'require("{up}/tests/sim/runtime")').replace('require("./player")',f'require("{up}/tests/sim/player")').replace('require("../../src/',f'require("{up}/src/').replace('require("./tasks/"',f'require("{up}/tests/sim/tasks/"')
mark='local function scriptOf'
assert mark in s
s=s.replace(mark,'''local Export = require("./export")
api.shot = function(name)
	if process.env.SHOTS and (process.env.SHOTS == "all" or string.find("," .. process.env.SHOTS .. ",", "," .. name .. ",", 1, true)) then
		Export.save(client, "'''+W+'''/out/" .. string.gsub(Player.context, "[ :]", "-") .. "-" .. name)
	end
end
'''+mark,1)
open(W+'/play.luau','w').write(s)
P
cd $R; rm -f $W/out/$T*; SHOTS=$2 SIZE=${3:-1280x720} lune run $W/play.luau $1 | grep -v "^shot"
cd $W/out
for t in $T*.txt; do N=${t%.txt}; read c l f w h < $t
(FOV=$f WIDTH=$w HEIGHT=$h node ../render/shoot.mjs $N.json $N-3d.png $c $l >/dev/null; node ../shot.mjs $PWD/$N.html $PWD/$N.png $w $h; rm $N.json) &
while [ $(jobs -r | wc -l) -ge 4 ]; do sleep .2; done
done; wait
ls $PWD/$T*.png | grep -v 3d
