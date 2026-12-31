#!/bin/bash
# tel5.sh: five copies of the game, each in another region, talk through a server started here. Results: /tmp/l_tel0..4.txt
D=/home/user/dz-tools; mkdir -p /tmp/dztel; find /tmp/dztel -type f -delete; cd $D/relay; PORT=18120 PER_IP=60 PHONE_SECRET=$(head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n") node server.js > /tmp/relay_tel.log 2>&1 & R=$!
RGS=(1 0 2 4 5); for i in 0 1 2 3 4; do ( DZ_RELAY=ws://127.0.0.1:18120 AUTOTEST=1 ID=$i T=tel5 RG=${RGS[$i]} HOME=/tmp/dzh_tel$i $D/run.sh tests.tscn ${TO:-200} "" 60 > /tmp/l_tel$i.txt 2>&1 ) & P="$P $!"; done; wait $P; kill $R
for i in 0 1 2 3 4; do echo "== $i"; grep -v "cpu-note" /tmp/l_tel$i.txt; done
