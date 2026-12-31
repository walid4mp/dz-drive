#!/bin/bash
# par.sh "RG:test RG:test ..." -> up to 4 at a time, each in its own process
export AUTOTEST=${AT-1}; i=0; for x in $1; do echo $x; done | xargs -P4 -I{} bash -c 'x={}; r=${x%%:*}; t=${x#*:}; T=$t RG=$r PRE=${r}${t}_ /home/user/dz-tools/run.sh tests.tscn '${2:-55}' "--fixed-fps 60" 300 > /tmp/t_$r$t.txt 2>&1'
for x in $1; do r=${x%%:*}; t=${x#*:}; echo "=== $x"; cat /tmp/t_$r$t.txt; done
