# bake2.sh ids  -> generate + bake the second vehicle set, 4 at a time
cd /home/user/dz-tools; python3 cars2.py $1 2>&1 | grep -vE "^$" | tail -20; cd /home/user/dz-drive-game
ids=${1:-symbol clio p208 p301 logan ibiza accent hilux cclass m3 rs6 rrsport f500 picanto doblo p911 wh_5 wh_6 wh_7}; echo $ids | tr ' ' '\n' | xargs -P4 -I{} env CMP=1 ONLY={} timeout 100 /opt/godot/godot --headless -s scripts/bake_cars.gd 2>&1 | grep -E "SCRIPT|Parse|ERROR"; ls -la veh | awk '{s+=$5} END{print s/1e6" MB"}'
