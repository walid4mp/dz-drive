import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy.ndimage import gaussian_filter
exec(open('assets.py').read().split('# ---- ground')[0])
def norm(a): return (a-a.min())/(a.max()-a.min())
B=[(-2.2,35.1),(-1.4,35.35),(-0.9,35.75),(-0.3,35.85),(0.1,36.05),(1.0,36.5),(2.0,36.6),(3.0,36.83),(4.0,36.92),(5.1,36.72),(5.6,36.85),(6.3,37.05),(7.2,37.08),(7.8,36.98),(8.6,36.93),(8.4,36.45),(8.25,35.9),(8.3,35.2),(7.9,34.4),(7.5,34.0),(7.6,33.3),(8.3,32.5),(9.05,32.1),(9.3,31.1),(9.5,30.3),(9.85,29.5),(9.85,28.6),(9.75,27.4),(9.35,26.3),(9.95,25.3),(10.25,24.5),(11.55,24.2),(11.97,23.52),(7.5,20.9),(5.7,19.6),(4.3,19.15),(3.2,19.05),(3.2,19.8),(2.0,20.25),(1.7,20.8),(1.17,21.1),(-4.83,24.99),(-8.67,27.28),(-8.67,28.7),(-7.1,29.6),(-5.5,29.9),(-3.7,30.9),(-3.6,31.65),(-2.9,32.1),(-1.2,32.15),(-1.4,32.8),(-1.7,33.9),(-1.8,34.6)]
W,H=1240,1000; k=50.0; cx=.87
def P(lo,la): return ((lo+10.2)*k*cx+40,(37.9-la)*k+14)
yy,xx=np.mgrid[0:H,0:W]; la=37.9-(yy-14)/k; lo=(xx-40)/(k*cx)-10.2
m=Image.new("L",(W*2,H*2),0); ImageDraw.Draw(m).polygon([tuple(2*v for v in P(*p)) for p in B],fill=255); m=np.array(m.resize((W,H),Image.LANCZOS))/255.
n=norm(fbm(1240,1240,5,8,21))[:H]; n2=norm(fbm(1240,1240,3,6,33))[:H]
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
north=ss(34.0,35.6,la+(n-.5)*1.4); atlas=np.exp(-((la-(33.2+.28*lo))/.7)**2)*.8+ss(34.6,36.2,la)*.6; hog=np.exp(-(((lo-5.7)/1.7)**2+((la-23.2)/1.5)**2)); tas=np.exp(-(((lo-8.3)/1.9)**2+((la-25.4)/.9)**2))*.7
hgt=(atlas+hog*1.2+tas)*(.35+n*1.1)+n2*.25; gy,gx=np.gradient(gaussian_filter(hgt,1.4)); sh=np.clip(1+(-gx-gy)*16,.55,1.5)
dune=np.sin((xx*.35+yy*.9)*.16+n*16)*.5+.5; sand=tint(n2,(226,164,92),(244,202,136))*(0.93+.08*dune[...,None]); green=tint(n,(64,112,52),(134,158,82)); rk=tint(n,(140,96,64),(190,146,104))
c=sand; c=c*(1-north[...,None])+green*north[...,None]; r=np.clip(hog+tas,0,1)[...,None]*.85; c=c*(1-r)+rk*r; c=c*sh[...,None]
o=np.zeros((H,W,4)); d=12
for q in range(d,0,-1): mm=np.roll(np.roll(m,q,0),0,1); a=mm[...,None]; o[...,:3]=o[...,:3]*(1-a)+np.array((120,74,40))*(0.6+.4*(1-q/d))*a; o[...,3]=np.maximum(o[...,3],mm*255)
edge=np.clip(gaussian_filter(m,2)*2-1,0,1); c=c*(0.8+.2*edge[...,None])+0
o[...,:3]=o[...,:3]*(1-m[...,None])+c*m[...,None]; im=Image.fromarray(np.clip(o,0,255).astype('uint8'),"RGBA")
g=Image.new("RGBA",(W,H),(0,0,0,0)); dr=ImageDraw.Draw(g); C=[(-1.32,34.88),(-.64,35.7),(3.06,36.75),(6.61,36.36),(7.77,36.9)]; ro=[C,[(3.06,36.75),(3.2,34.6),(3.67,32.49),(2.9,30.5),(2.5,27.2),(5.53,22.79)],[(6.61,36.36),(5.7,34.85),(3.67,32.49)]]
for r_ in ro:
    for w_,cc in((7,(60,40,20,150)),(4,(255,226,130,255))): dr.line([P(*p) for p in r_],fill=cc,width=w_,joint="curve")
im.alpha_composite(g); im.save(T+"algeria.png"); print(P(3.06,36.75))
