set -e; cd /home/user/dz-tools/geo_cst; python3 conv1.py > c1.log 2>&1; cp ../../dz-drive-game/constantine/roads.bin roads_flat.bin; python3 bridges.py > br.log 2>&1 & 
wait; cd /home/user/dz-tools/geo_cst; python3 conv2.py > c2.log 2>&1; (python3 lm.py > lm.log 2>&1 & python3 tiles.py > tiles.log 2>&1; wait)
