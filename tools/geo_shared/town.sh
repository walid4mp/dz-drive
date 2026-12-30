#!/bin/bash
# town.sh <folder> : buildings, land cover, places and map tiles of one real city, from the data already fetched there
cd /home/user/dz-tools/$1 && python3 ../geo_shared/merge.py && python3 ../geo_shared/conv2.py | grep "^build\|hidden\|walls\|paved" && python3 tiles.py | tail -1
