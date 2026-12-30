#!/bin/bash
# looks.sh out.png W H  (LOOKS json, HEAD, BACK, COLS in env)
cd /home/user/dz-drive-game; OUT=$1 timeout 60 xvfb-run -a -s "-screen 0 $2x$3x24" /opt/godot/godot --path . --rendering-driver opengl3 --resolution $2x$3 wv.tscn 2>&1 | grep -A1 "SCRIPT ERROR" | head -8
