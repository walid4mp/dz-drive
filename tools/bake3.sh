#!/bin/bash
# bake3.sh script.py "ids" -> generate + bake raw meshes, 4 at a time (raw names without car_)
cd /home/user/dz-tools; python3 $1 ${3:-} 2>&1 | grep -E "Error|error|line" | tail -20; cd /home/user/dz-drive-game
echo $2 | tr ' ' '\n' | xargs -P4 -I{} env CMP=1 ONLY={} timeout 100 /opt/godot/godot --headless -s scripts/bake_cars.gd 2>&1 | grep -E "SCRIPT|Parse"; ls -la veh | awk '{s+=$5} END{print s/1e6" MB"}'
