#!/bin/bash
# parse check, in parallel; each script reports only its own errors, cascades hidden when a real one exists
cd /home/user/dz-drive-game; [ -n "$IMP" ] && timeout 60 /opt/godot/godot --headless --import . >/tmp/imp.log 2>&1
one(){ f=$(basename $1); timeout 25 /opt/godot/godot --headless --check-only -s $1 2>&1 | awk -v f="$f" '/Parse Error|Compile Error/{e=$0;next} e&&/at:/{if(index($0,"/" f ":")) print $NF " " e; e=""}' | grep -vE 'Identifier "?(G|Net|Voice|Cloud|Phone)|Identifier not found: (G|Net|Voice|Cloud|Phone)'; }
export -f one; ls scripts/*.gd | xargs -P4 -I{} bash -c 'one {}' | sort -u > /tmp/chk.txt
grep -vE 'Could not (parse|resolve)|depended scripts|set type' /tmp/chk.txt | head -${1:-24}; echo "-- $(grep -c 'set type' /tmp/chk.txt) type cascades"; [ "$(grep -cvE 'Could not (parse|resolve)|depended scripts|set type' /tmp/chk.txt)" = 0 ] && grep "set type" /tmp/chk.txt | head -${1:-24}
