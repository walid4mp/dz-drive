#!/bin/bash
# glm.sh "views;…" ["views;…" …] : pictures of places in Guelma, one process per argument; then a sheet
i=0; for v in "$@"; do i=$((i+1)); mkdir -p /tmp/h$i; (HOME=/tmp/h$i AUTOTEST=1 T=glm RG=${RG:-9} V="$v" /home/user/dz-tools/run.sh tests.tscn 110 "--fixed-fps 60" 40 > /tmp/glm$i.txt 2>&1) & done; wait; cat /tmp/glm?.txt | sort | uniq; rm -f /tmp/glm?.txt
n=$(for v in "$@"; do echo "$v" | tr ';' '\n' | cut -d: -f1; done); /home/user/dz-tools/sh.sh glm.jpg ${C:-3} $n
