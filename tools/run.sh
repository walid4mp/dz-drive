#!/bin/bash
# run.sh scene timeout "args" lines -> filtered log; stops as soon as a parse error shows up
L=$(mktemp); cd /home/user/dz-drive-game
timeout ${2:-50} xvfb-run -a ${GODOT:-/opt/godot/godot} --path . --audio-driver Dummy $3 $1 >$L 2>&1 & P=$!
while kill -0 $P 2>/dev/null; do sleep 0.3; if grep -qE 'Parse Error|Compile Error|Failed to load script' $L || [ $(grep -c 'SCRIPT ERROR' $L) -gt 20 ]; then sleep 0.3; kill $P; break; fi; done
grep -vE '^$|ALSA|[vV]-?[sS]ync|OpenGL|Godot Engine|godot-cpu|^Terminated|ObjectDB|resources still|at: clear|at: cleanup' $L | awk '{c[$0]++; if(c[$0]==1) o[++n]=$0} END{for(i=1;i<=n;i++) print (c[o[i]]>1?c[o[i]]"x ":"") o[i]}' | head -${4:-40}; rm $L
