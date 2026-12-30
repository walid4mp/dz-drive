#!/bin/bash
# tpall.sh RG parts from to : instant travel to every place of a world, parts from..to at the same time
for i in $(seq $3 $4); do (N=$i/$2 AUTOTEST=1 T=tpall RG=$1 PRE=x$1$i /home/user/dz-tools/run.sh tests.tscn 112 "--fixed-fps 60" 60 > /tmp/b$1_$i.txt 2>&1) & done; wait; for i in $(seq $3 $4); do echo "== $1 part $i"; grep -v godot-cpu /tmp/b$1_$i.txt | cut -c1-200; done
