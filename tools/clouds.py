# Cloud map of the sky dome (upper half, equirect 2048x512): R cover, G sunlight, B density. Coloured by shaders/sky2.gdshader. Own work, no source pictures.
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from PIL import Image
rng=np.random.default_rng(7); N=384; NY=40; SPAN=10.0; Y0,Y1=1.0,2.15
def noise(shape,cell):
    g=rng.random([max(2,s//c) for s,c in zip(shape,cell)]); co=np.meshgrid(*[np.arange(s)*g.shape[k]/s for k,s in enumerate(shape)],indexing='ij')
    return map_coordinates(g,co,order=3,mode='grid-wrap').astype(np.float32)
S=(NY,N,N)
base=noise((N,N),(38,38))*.55+noise((N,N),(20,20))*.45; base=(base-base.mean())/base.std()
det=noise(S,(16,24,24))*.40+noise(S,(8,12,12))*.32+noise(S,(4,6,6))*.28; det=(det-det.mean())/det.std()
y=np.linspace(0,1,NY)[:,None,None]
cov=np.clip((base-.52)*.72,0,1)[None]            # tall where the cover is strong
prof=np.clip(y*9,0,1)*np.clip((cov*1.5-y)*3.2,0,1)
D=np.clip(prof*1.0+det*.34-.26,0,1)*np.clip(cov*6,0,1); D=gaussian_filter(D,(.6,.8,.8),mode=('nearest','wrap','wrap'))
# sunlight: march towards the sun through the volume
sd=np.array([.62,.55,.0]); L=np.zeros(S,np.float32); dy=(Y1-Y0)/NY; dx=SPAN/N; k,i,j=np.meshgrid(np.arange(NY),np.arange(N),np.arange(N),indexing='ij')
for s in range(1,9):
    t=.055*s*1.15; L+=map_coordinates(D,[k+t*sd[1]/dy,i,j+t*sd[0]/dx],order=1,mode='grid-wrap')*(k+t*sd[1]/dy<NY)
lit=np.exp(-L*.42)*.72+.28*np.exp(-L*.08)
W,H=2048,512; az=(np.arange(W)+.5)/W*2*np.pi; el=(1-(np.arange(H)+.5)/H)**1.6*np.pi/2; A,E=np.meshgrid(az,el); ce,se=np.cos(E),np.maximum(np.sin(E),.02)
dxr,dzr=np.sin(A)*ce/se,-np.cos(A)*ce/se
T=np.ones((H,W),np.float32); C=np.zeros((H,W),np.float32); M=56
for m in range(M):
    h=Y0+(Y1-Y0)*(m+rng.random((H,W))*.9)/M; x=dxr*h; z=dzr*h
    d=map_coordinates(D,[np.clip((h-Y0)/(Y1-Y0)*(NY-1),0,NY-1),(z/SPAN%1)*N,(x/SPAN%1)*N],order=1,mode='grid-wrap'); l=map_coordinates(lit,[np.clip((h-Y0)/(Y1-Y0)*(NY-1),0,NY-1),(z/SPAN%1)*N,(x/SPAN%1)*N],order=1,mode='grid-wrap')
    st=np.minimum(1/se,5)*(Y1-Y0)/M; a=1-np.exp(-d*st*13.0); C+=T*a*l; T*=1-a
al=1-T; g=np.where(al>.003,C/np.maximum(al,.003),.8)
f=lambda q,s:gaussian_filter(q,s,mode=('nearest','wrap'))
al=f(al,1.3); g=f(C,1.3)/np.maximum(f(1-T,1.3),.01); al*=np.clip((np.degrees(E)-1.0)/9,0,1)**.8
im=np.stack([al,np.clip(g,0,1),np.clip(f(al,14),0,1)],-1); Image.fromarray((im*255).astype(np.uint8)).save('/home/user/dz-drive-game/tex/clouds.png',optimize=True)
b=np.array([.33,.56,.85]); hz=np.array([.70,.84,.94]); e=(E/(np.pi/2))[...,None]; sky=hz+(b-hz)*np.clip(e*2.2,0,1)**.7; c=np.array([.55,.62,.74])+(np.array([1,.97,.92])-np.array([.55,.62,.74]))*im[...,1:2]; o=sky+(c-sky)*im[...,:1]
Image.fromarray((np.clip(o,0,1)*255).astype(np.uint8)).save('/tmp/claude-0/s/467002195843/scratchpad/cl.jpg'); print(al.mean(),g.min(),g.max())
