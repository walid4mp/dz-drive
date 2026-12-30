#!/bin/bash
# bakeb.sh "name name …" -> bakes raw meshes in 4 batches
cd /home/user/dz-drive-game; echo $1 | tr ' ' '\n' | sed 's/^car_//' | awk '{a[NR%4]=a[NR%4]","$0} END{for(i in a) print substr(a[i],2)}' | xargs -P4 -I{} env CMP=1 ONLY={} timeout 200 /opt/godot/godot --headless -s scripts/bake_cars.gd 2>&1 | grep -E "SCRIPT|Parse"; du -sh veh
