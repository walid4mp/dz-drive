# stick figure sheets: stick.py out.jpg src|id ... (src = whole source clip, id from moves.bin)
import sys,runpy,types
from PIL import Image,ImageDraw
out,ids=sys.argv[3],sys.argv[4].split(','); sys.argv=[sys.argv[0],sys.argv[1],sys.argv[2],'__none__']
import os,json; import numpy as np
code=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'moves.py')).read().split("B=b'';J={}")[0].replace("__file__","%r"%os.path.join(os.path.dirname(os.path.abspath(__file__)),'moves.py')); exec(code)
M=14; W,H=130,170; im=Image.new('RGB',(W*M,H*len(ids)),(18,24,40)); d=ImageDraw.Draw(im); J=json.load(open(GAME+'/human/moves.json')); B=open(GAME+'/human/moves.bin','rb').read()
for r,i in enumerate(ids):
    if i in J['c']: q=J['c'][i]; D=np.frombuffer(B,'<i2',q['n']*83,q['o']).reshape(-1,83).astype(float); p=D[:,:3]/4000+rp('pelvis'); L=D[:,3:].reshape(-1,20,4)[...,[3,0,1,2]]/32000
    else: L,p=target(i,{})
    n=len(L); _,X=fk(L,p); y=yaw(L)[0]
    for k in range(M):
        t=int(k*(n-1)/(M-1)); c=X['pelvis'][t]; f=lambda b:(W*k+W/2-((X[b][t]-c)[0]*np.cos(0.5)+(X[b][t]-c)[2]*np.sin(.5))*80,H*r+H-12-X[b][t][1]*80)
        for b in par: d.line([f(par[b]),f(b)],fill=(255,120,90) if b.endswith('_l') else (90,190,255) if b.endswith('_r') else (255,255,255),width=3)
        for s in 'lr': d.line([f('foot_'+s),f('ball_'+s)],fill=(255,220,80),width=3)
        a=f('head'); d.ellipse([a[0]-7,a[1]-14,a[0]+7,a[1]],outline='white'); d.text((W*k+3,H*r+2),'%s %.1f'%(i,t/FPS),fill='yellow')
im.save(out,quality=88)
