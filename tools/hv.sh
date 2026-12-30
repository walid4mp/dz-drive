#!/bin/bash
# hv.sh "ids" cols (env CAB, OPEN, EYE) -> a.png
cd /home/user/dz-drive-game; S=/tmp/claude-0/s/467002195843/scratchpad; rm -f $S/a.png; for i in ${1//,/ }; do rm -f $S/w_${i}_f.png $S/w_${i}_r.png; done; echo $1 | tr ',' '\n' | xargs -P4 -I{} env SET=hv IDS={} /home/user/dz-tools/run.sh v3.tscn 60 "--fixed-fps 60" 8
f=""; for i in ${1//,/ }; do f="$f $S/w_${i}_f.png"; [ -z "$EYE" ] && f="$f $S/w_${i}_r.png"; done; python3 /home/user/dz-tools/sheet.py $S/a.png ${2:-4} $f
