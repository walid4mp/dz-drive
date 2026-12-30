#!/bin/bash
# two copies of the game in real time on one machine; separate user data
export AUTOTEST=1; for w in ${A:-wka} ${B:-wkb}; do ( T=$w RG=${RG:-1} PRE= HOME=/tmp/dzh_$w /home/user/dz-tools/run.sh tests.tscn ${TO:-100} "" 40 > /tmp/l_$w.txt 2>&1 ) & done; wait; for w in ${A:-wka} ${B:-wkb}; do echo "=== $w"; grep -v godot-cpu /tmp/l_$w.txt; done
