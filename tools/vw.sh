#!/bin/bash
# vw.sh RG sheet.png cols "V" -> pictures of places (t_view), each half in its own process
cd /home/user/dz-tools; IMG=""; for x in ${4//;/ }; do IMG="$IMG $1view_${x%%:*}"; done; V="$4" timeout 115 ./par.sh "$1:view" 110 | grep -v cpu-note | tail -${5:-4}; ./sh.sh $2 $3 $IMG
