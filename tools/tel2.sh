#!/bin/bash
# tel2.sh: one copy of the game calls another through a server started here. Results: /tmp/l_two0.txt /tmp/l_two1.txt
D=/home/user/dz-tools; mkdir -p /tmp/dztel; find /tmp/dztel -type f -delete; cd $D/relay; PORT=18121 PHONE_SECRET=$(head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n") node server.js > /tmp/relay_two.log 2>&1 & R=$!
for i in 0 1; do ( DZ_RELAY=ws://127.0.0.1:18121 AUTOTEST=1 ID=$i T=tel2 RG=$((i+1)) HOME=/tmp/dzh_two$i $D/run.sh tests.tscn ${TO:-100} "" 40 > /tmp/l_two$i.txt 2>&1 ) & P="$P $!"; done; wait $P; kill $R
for i in 0 1; do echo "== $i"; grep -v "cpu-note" /tmp/l_two$i.txt; done
