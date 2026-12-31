#!/bin/bash
# netreal.sh: two games meet on the published server (A= B= TO=)
F=$(mktemp -u); (cd /home/user/dz-tools/relay; exec node bridge.js 443 $(python3 -I -c 'print("dz-drive-relay.onrender.com")')) > /tmp/bridge.log 2>&1 & B0=$!; sleep 0.5; export NETCODE=$F; /home/user/dz-tools/lan2.sh; kill $B0; rm -f "$F"
