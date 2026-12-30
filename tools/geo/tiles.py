# map tiles: 512 px webp each covering 2048 m (4 m/px) + overview
from conv1 import *
import pickle,io
def draw():
    NP_,E,nl=pickle.load(open('roads.pkl','rb')); B=pickle.load(open('bld.pkl','rb')); g=np.load('cover.npy'); s=2.0
    LUT=np.array([[226,216,196],[222,214,202],[168,196,140],[214,216,170],[244,230,180],[180,208,146],[200,190,176],[208,206,200],[206,222,226],[150,200,130],[204,206,166],[122,178,214],  [196,182,164],[255,255,255],[255,226,140],[255,190,90],[160,150,140],[190,180,166]]+[[0,0,0]]*238,'u1')
    W,Hh=int((NX-1)*CELL/s),int((NZ-1)*CELL/s); im=Image.fromarray(g).resize((W,Hh),Image.NEAREST); d=ImageDraw.Draw(im); f=lambda q:[tuple(p) for p in (np.asarray(q)-[X0,Z0])/s]
    for c,st,h,co in B: d.polygon(f(co),fill=12)
    o=sorted(E,key=lambda e:-e[2]); wd=[22,20,18,15,13,8.5,6,5,5]
    for ps in(0,1):
        for e in o:
            c=e[2]; w=wd[c]+(4 if ps==0 else 0); col=16 if ps==0 else 15 if c<2 else 14 if c<4 else 13 if c!=7 else 17
            if c>=6 and ps==0: continue
            d.line(f(e[6]),fill=col,width=max(1,round(w/s)),joint='curve')
    return im,LUT
if __name__=='__main__':
    im,LUT=draw(); a=np.asarray(im); T=1024; bl=[]; ix=[]; pos=0; nx,nz=-(-a.shape[1]//T),-(-a.shape[0]//T)
    for j in range(nz):
        for i in range(nx):
            t=a[j*T:j*T+T,i*T:i*T+T]; 
            if (t==11).all() or t.size==0: ix+=[0,0]; continue
            full=np.full((T,T),11,'u1'); full[:t.shape[0],:t.shape[1]]=t; r=Image.fromarray(LUT[full]).resize((512,512),Image.BOX); b=io.BytesIO(); r.save(b,'webp',quality=72,method=4); b=b.getvalue(); ix+=[pos,len(b)]; bl.append(b); pos+=len(b)
    open(O+'tiles.bin','wb').write(struct.pack('<2i',nx,nz)+np.array(ix,'<i4').tobytes()+b''.join(bl)); 
    ov=Image.fromarray(a[::4,::4]); ov=Image.fromarray(LUT[np.asarray(ov)]).resize((2048,round(2048*a.shape[0]/a.shape[1])),Image.BOX); ov.save(O+'map.webp',quality=88); print(nx,nz,pos,ov.size); ov.crop((900,500,1700,1150)).save('/tmp/claude-0/s/467002195843/scratchpad/ov.png')
