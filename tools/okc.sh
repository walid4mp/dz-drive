#!/bin/bash
# compile check that fails the chain when a script does not compile
cd /home/user/dz-drive-game; o=$(/home/user/dz-tools/chk.sh 40); echo "$o"; ! echo "$o" | grep -q ERROR
