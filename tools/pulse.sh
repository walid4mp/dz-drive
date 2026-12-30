#!/bin/bash
# pulse.sh RG "name:lon,lat;..." ... -> t_pulse, one process per group of places
i=0; for v in "${@:2}"; do i=$((i+1)); (V="$v" T=pulse PRE=pu_ RG=$1 AUTOTEST=1 ./run.sh tests.tscn 112 "--fixed-fps 60" 20 > /tmp/pu$i.txt 2>&1) & done; wait; cat $(seq -f /tmp/pu%g.txt $i) | cut -c1-250
