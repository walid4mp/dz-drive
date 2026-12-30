#!/bin/bash
# fails when any script has its own parse error, so test runs can be chained with &&
o=$(/home/user/dz-tools/chk.sh 8 | grep -v "depended\|type cascades"); [ -z "$o" ] && exit 0; echo "$o"; exit 1
