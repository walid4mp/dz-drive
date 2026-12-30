# how much of the river's middle line the relief covers
import json,numpy as np
R=np.array(json.load(open('/home/user/dz-drive-game/constantine/places.json'))['river']); H=np.load('H.npy')
def t(x,z):
    fx=(x+10240)/16; fz=(z+6144)/16; a=int(fx); b=int(fz); fx-=a; fz-=b; h0,h1,h2,h3=H[b,a],H[b,a+1],H[b+1,a],H[b+1,a+1]; return h0+(h1-h0)*fx+(h2-h0)*fz if fx+fz<=1 else h3+(h2-h3)*(1-fx)+(h1-h3)*(1-fz)
print('axis above water cap',sum(t(*(R[i][:2]*(1-u)+R[i+1][:2]*u))>R[i][2]+5 for i in range(len(R)-1) for u in(.25,.5,.75)),'of',3*len(R))
