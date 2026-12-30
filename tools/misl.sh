#!/bin/bash
# mis.sh "RG:mission ..." -> autopilot missions, 4 at a time
export AUTOTEST=1; for x in $1; do echo $x; done | xargs -P4 -I{} bash -c 'x={}; r=${x%%:*}; k=${x#*:}; MK=$k T=mission RG=$r PRE=m${r}_ /home/user/dz-tools/run.sh tests.tscn 108 "--fixed-fps 60" 30 > /tmp/m_$r$k.txt 2>&1'
for x in $1; do r=${x%%:*}; k=${x#*:}; echo "=== $x"; grep -v godot-cpu /tmp/m_$r$k.txt; done
