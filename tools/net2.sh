#!/bin/bash
# net2.sh: like lan2.sh, but both games meet through the relay server started here
F=$(mktemp -u); cd /home/user/dz-tools/relay; PORT=${RP:-18100} node server.js > /tmp/relay_${RP:-0}.log 2>&1 & R=$!; export DZ_RELAY=ws://127.0.0.1:${RP:-18100} NETCODE=$F; /home/user/dz-tools/lan2.sh; kill $R; rm -f "$F"
