#!/bin/bash
# tel5real.sh: the test of tel5.sh through the published server (over the internet). Results: /tmp/l_tel0..4.txt
D=/home/user/dz-tools; mkdir -p /tmp/dztel; find /tmp/dztel -type f -delete; (cd $D/relay; exec node bridge.js 443 dz-drive-relay.onrender.com) > /tmp/bridge.log 2>&1 & R=$!; sleep 0.5
RGS=(1 0 2 4 5); for i in 0 1 2 3 4; do ( LOSS=20 DZ_RELAY=wss://dz-drive-relay.onrender.com AUTOTEST=1 ID=$i T=tel5 RG=${RGS[$i]} HOME=/tmp/dzh_tel$i $D/run.sh tests.tscn ${TO:-220} "" 60 > /tmp/l_tel$i.txt 2>&1 ) & P="$P $!"; done; wait $P; kill $R
for i in 0 1 2 3 4; do echo "== $i"; grep -v "cpu-note" /tmp/l_tel$i.txt; done
