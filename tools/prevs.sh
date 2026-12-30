#!/bin/bash
# prevs.sh RG : takes the pictures of the place cards of one world, 4 processes
for i in ${P:-0 1 2 3}; do (N=$i/4 AUTOTEST=1 T=prev RG=$1 PRE=p$i /home/user/dz-tools/run.sh tests.tscn 110 "--fixed-fps 60" 60 > /tmp/p$i.txt 2>&1) & done; wait; grep -h "ERROR\|FAIL" /tmp/p[0-3].txt; cd /home/user/dz-drive-game/prev; python3 - $1 <<'P'
from PIL import Image,ImageDraw
import glob,sys
F=sorted(glob.glob(sys.argv[1]+'_*.jpg')); o=Image.new('RGB',(6*300,((len(F)+5)//6)*215))
for i,f in enumerate(F): im=Image.open(f).resize((300,209)); ImageDraw.Draw(im).text((4,4),f,fill=(255,0,0)); o.paste(im,(i%6*300,i//6*215))
o.save('/tmp/claude-0/s/467002195843/scratchpad/pv%s.jpg'%sys.argv[1]); print(len(F))
P
