#!/bin/bash
# copies the project into the git clone, without caches, raw data or secrets
rsync -a --delete --exclude .godot --exclude '*.keystore' --exclude '*password*' --exclude '.gdignore~' /home/user/dz-drive-game/ /home/user/dz-drive/game/
rsync -a --delete --exclude __pycache__ --exclude craw --exclude hraw --exclude '*.parquet' --exclude '*.npy' --exclude '*.pkl' --exclude dem --exclude dem8 --exclude '*_v3.gd' --exclude '*.keystore' --exclude '*password*' /home/user/dz-tools/ /home/user/dz-drive/tools/
