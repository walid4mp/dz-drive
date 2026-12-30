#!/bin/bash
# ids.sh test RG timeout "ids ids|ids ids" : same test on several vehicle groups in parallel
export AUTOTEST=1; echo "$4" | tr '|' '\n' | nl -w1 -s: | xargs -P4 -I{} bash -c 'x="{}"; n=${x%%:*}; T='$1' RG='$2' IDS=${x#*:} PRE='$1'_ /home/user/dz-tools/run.sh tests.tscn '$3' "--fixed-fps 60" 40 > /tmp/i_$n.txt 2>&1'
n=1; echo "$4" | tr '|' '\n' | while read l; do cat /tmp/i_$n.txt; n=$((n+1)); done
