#!/bin/bash
# vv.sh "a,b,c" cols -> parallel renders, contact sheet a.png (front, rear per id)
cd /home/user/dz-drive-game; S=/tmp/claude-0/s/467002195843/scratchpad; rm -f $S/a.png; echo $1 | tr ',' '\n' | xargs -P4 -I{} env SET=cars SIDE=${SIDE} IDS={} WH=${WH:-1} /home/user/dz-tools/run.sh v3.tscn 60 "" 6
f=""; for i in ${1//,/ }; do f="$f $S/w_${i}_f.png $S/w_${i}_r.png"; [ -n "$SIDE" ] && f="${f% *} $S/w_${i}_s.png"; done; python3 /home/user/dz-tools/sheet.py $S/a.png ${2:-4} $f
