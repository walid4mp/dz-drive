# reflection panoramas for vehicle shaders: city street and studio
import numpy as np
from PIL import Image,ImageFilter,ImageDraw
W,H=1024,512; rng=np.random.default_rng(4); T='/home/user/dz-drive-game/tex/'
el=np.linspace(90,-90,H)[:,None]; az=np.arange(W)[None]/W
def mix(a,b,t): t=np.clip(t,0,1)[...,None]; return np.array(a)*(1-t)+np.array(b)*t
e=np.repeat(el,W,1); sky=mix((.80,.90,1.),(.10,.27,.66),(np.maximum(e,0)/75)**.62)
def noise(sx,sy,oct=4):
    o=np.zeros((H,W))
    for k in range(oct): g=rng.random((max(2,int(sy*2**k)),max(2,int(sx*2**k)))); g=np.concatenate([g,g[:,:1]],1); o+=np.asarray(Image.fromarray((g*255).astype(np.uint8)).resize((W,H),Image.BICUBIC))/255./2**k
    return o/o.max()
c=np.clip((noise(9,10)-.60)*4.5,0,1)*np.clip(e/14,0,1)*np.clip((62-e)/25,0,1); im=sky*(1-c[...,None])+c[...,None]*np.array([1.,1.,1.])*1.0
img=Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)); d=ImageDraw.Draw(img); y=lambda a:int((90-a)/180*H)
hill=6+4*np.sin(np.arange(W)/W*6*np.pi)+3*np.sin(np.arange(W)/W*14*np.pi+1); d.polygon([(0,y(0))]+[(i,y(hill[i])) for i in range(W)]+[(W,y(0))],fill=(88,112,120))
x=0
while x<W:
    w=int(rng.integers(22,60)); h=rng.uniform(9,24); b=int(rng.integers(150,235)); sh=rng.random()<.45; col=(b,int(b*.95),int(b*.86)) if not sh else (int(b*.46),int(b*.47),int(b*.52)); d.rectangle([x,y(h),x+w,y(0)],fill=col)
    for yy in range(y(h)+4,y(1),6):
        for xx in range(x+3,x+w-3,6): d.rectangle([xx,yy,xx+2,yy+3],fill=tuple(int(q*.45) for q in col))
    x+=w+int(rng.integers(0,14))
for i in range(46): x=int(rng.integers(0,W)); r=int(rng.integers(6,15)); g=int(rng.integers(30,62)); d.ellipse([x-r,y(5)-r,x+r,y(5)+r],fill=(g//2,g,g//3)); d.rectangle([x-1,y(5),x+1,y(0)],fill=(40,30,22))
a=np.asarray(img).astype(float)/255; g=np.clip(-e/90,0,1); road=mix((.19,.195,.21),(.022,.024,.028),(g/.22)**.7)
a=np.where((e<0)[...,None],road,a); img=Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)); img.filter(ImageFilter.GaussianBlur(.8)).save(T+'env_city.jpg',quality=92)
s=np.zeros((H,W,3))+np.array([.10,.13,.20]); s+=np.clip(1-abs(e)/20,0,1)[...,None]*np.array([.12,.17,.28])
A=np.repeat(az,H,0)
def soft(a0,w,e0,e1,c): 
    global s
    dx=np.abs((A-a0+.5)%1-.5); m=np.clip((w-dx)/.006,0,1)*np.clip((e-e0)/2,0,1)*np.clip((e1-e)/2,0,1); s=s*(1-m[...,None])+m[...,None]*np.array(c)
for k in range(6): soft(k/6+.04,.058,14,60,(1.,1.,1.))
for k in range(14): soft(k/14,.004,-4,22,(.25,.6,1.) if k%2 else (1.,.72,.2))
s=np.where((e>74)[...,None],np.array([.9,.95,1.]),s); s=np.where((e<-1)[...,None],mix((.20,.25,.36),(.05,.06,.08),-e/50),s)
Image.fromarray((np.clip(s,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)).save(T+'env_studio.jpg',quality=92)
