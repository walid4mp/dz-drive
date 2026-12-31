# Leaf cards, palm fronds, smoke puffs, road cracks and unfinished brick fronts, all drawn by this script (own work)
import numpy as np, math
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
R=np.random.default_rng(5); OUT='/home/user/dz-drive-game/tex/'
def bleed(im): # colour under the transparent parts, so the far mip levels stay green
    a=np.asarray(im).astype(np.float32); al=a[...,3:]/255; c=a[...,:3]*al; w=al.copy(); o=a[...,:3].copy(); bc,bw=c,w
    for s in (2,6,18,50): bc=gaussian_filter(c,(s,s,0)); bw=gaussian_filter(w,(s,s,0)); m=(al<.02)&(bw>.002)&(o.sum(-1,keepdims=True)<1); o=np.where(m,bc/np.maximum(bw,1e-4),o)
    return Image.fromarray(np.concatenate([np.clip(o,0,255),a[...,3:]],-1).astype(np.uint8))
def leaf(d,x,y,a,l,w,c):
    ca,sa=math.cos(a),math.sin(a); p=[]
    for t,s in [(0,0),(.25,.8),(.55,1),(.8,.55),(1,0),(.8,-.55),(.55,-1),(.25,-.8)]: p.append((x+ca*l*t-sa*w*s,y+sa*l*t+ca*w*s))
    d.polygon(p,fill=c); d.line([p[0],p[4]],fill=tuple(int(v*.8) for v in c[:3])+(255,),width=2)
def cluster(n,rad,ll,lw,cols,twig=True):
    S=1024; im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im); c=S/2
    if twig:
        for k in range(16): a=R.random()*6.28; r=rad*S*.75*R.random()**.5; d.line([(c,c+S*.1),(c+math.cos(a)*r,c+math.sin(a)*r)],fill=(74,58,40,255),width=7)
    for k in range(n):
        a=R.random()*6.28; r=rad*S*R.random()**.62*(.86+.14*math.sin(a*5+1)+.10*math.sin(a*9)); x,y=c+math.cos(a)*r,c+math.sin(a)*r; up=(k/n)*.65+.35*(1-(y/S)); q=np.array(cols[R.integers(len(cols))])*(.62+.55*up)*R.uniform(.88,1.12); leaf(d,x,y,a+R.normal(0,.9),ll*S*R.uniform(.7,1.2),lw*S*R.uniform(.7,1.2),tuple(int(v) for v in np.clip(q,0,255))+(255,))
    return im.resize((512,512),Image.LANCZOS)
broad=cluster(620,.44,.085,.020,[(92,124,38),(108,140,46),(78,110,36),(126,148,58)])
olive=cluster(760,.44,.075,.010,[(112,124,70),(128,138,84),(94,108,58),(140,148,98)])
pine=Image.new('RGBA',(1024,1024),(0,0,0,0)); d=ImageDraw.Draw(pine)
for k in range(120):
    a=R.random()*6.28; r=430*R.random()**.6; x,y=512+math.cos(a)*r,512+math.sin(a)*r
    for q in range(34): b=R.random()*6.28; l=R.uniform(34,72); g=R.uniform(.6,1.15)*(.7+.45*k/120); d.line([(x,y),(x+math.cos(b)*l,y+math.sin(b)*l)],fill=(int(72*g),int(98*g),int(40*g),255),width=5)
pine=pine.resize((512,512),Image.LANCZOS)
grass=Image.new('RGBA',(1024,1024),(0,0,0,0)); d=ImageDraw.Draw(grass)
for k in range(420):
    x=R.normal(512,190); h=R.uniform(250,900)*math.exp(-((x-512)/420)**2); b=R.normal(0,120); g=R.uniform(.7,1.15); c=[(170,146,86),(150,140,70),(128,134,60)][R.integers(3)]; w=R.uniform(4,9); p=[(x-w,1024),(x+w,1024),(x+b*.5+w*.6,1024-h*.6),(x+b,1024-h),(x+b*.45-w*.6,1024-h*.6)]; d.polygon(p,fill=tuple(int(v*g) for v in c)+(255,))
grass=grass.resize((512,512),Image.LANCZOS)
at=Image.new('RGBA',(1024,1024),(0,0,0,0)); at.paste(broad,(0,0)); at.paste(olive,(512,0)); at.paste(pine,(0,512)); at.paste(grass,(512,512)); bleed(at).save(OUT+'leaves.png',optimize=True)
fr=Image.new('RGBA',(1024,2048),(0,0,0,0)); d=ImageDraw.Draw(fr) # frond: base at the bottom
for k in range(150):
    t=k/149; y=2000-1900*t; L=430*math.sin(math.pi*min(1,t*.83+.12))**.75
    for s in (-1,1): g=R.uniform(.78,1.14); up=L*.72; c=(int(96*g),int(122*g),int(46*g),255); x1=512+s*L*R.uniform(.92,1.04); y1=y-up*R.uniform(.85,1.1); mx,my=512+s*L*.55,y-up*.36; d.polygon([(512,y+7),(mx,my+9),(x1,y1),(mx,my-9),(512,y-7)],fill=c)
d.polygon([(500,2048),(524,2048),(515,120),(509,120)],fill=(150,140,84,255)); bleed(fr.resize((256,512),Image.LANCZOS)).save(OUT+'frond.png',optimize=True)
def fbm(n,cells,seed=0,pw=.5):
    r=np.random.default_rng(seed); o=np.zeros((n,n)); a=1
    for c in cells: g=r.random((c,c)); o+=a*np.asarray(Image.fromarray(np.pad(g,2,mode='wrap').astype(np.float32)).resize((int(n*(c+4)/c),)*2,Image.BICUBIC))[int(2*n/c):int(2*n/c)+n,int(2*n/c):int(2*n/c)+n]; a*=pw
    return (o-o.min())/(o.max()-o.min())
# smoke: four puffs, brighter on top
sm=np.zeros((512,512,4)); yy,xx=np.mgrid[0:256,0:256]/255*2-1
for q in range(4):
    n=fbm(256,[4,8,16,32],20+q,.6); r=np.hypot(xx,yy); al=np.clip((1.02-r)*1.9-(1-n)*1.05,0,1)**.9; n2=fbm(256,[5,10,20,40],40+q,.55); sh=np.clip(.80-yy*.20+(n2-.5)*.42,0,1); t=np.dstack([sh,sh,sh*1.01,al*np.clip((1-r)*5,0,1)]); sm[(q//2)*256:(q//2)*256+256,(q%2)*256:(q%2)*256+256]=t
Image.fromarray((np.clip(sm,0,1)*255).astype(np.uint8)).save(OUT+'smoke.png',optimize=True)
# road wear, 32 m x 32 m: R cracks, G patches and stains, B rubber dust
S=1024; cr=Image.new('L',(S*2,S*2),0); d=ImageDraw.Draw(cr)
def crack(x,y,a,n,w):
    for k in range(n):
        a+=R.normal(0,.34); nx,ny=x+math.cos(a)*22,y+math.sin(a)*22
        for ox in (-2*S,0,2*S):
            for oy in (-2*S,0,2*S): d.line([(x+ox,y+oy),(nx+ox,ny+oy)],fill=235,width=max(2,int(w*R.uniform(.6,1.4))))
        x,y=nx,ny
        if R.random()<.07 and w>3: crack(x,y,a+R.choice([-1,1])*R.uniform(.5,1.2),int(n*.35),w*.6)
for k in range(9): crack(R.uniform(0,2*S),R.uniform(0,2*S),R.choice([1.57,-1.57,0.2])+R.normal(0,.3),int(R.uniform(24,70)),R.uniform(4,8))
cr=np.asarray(cr.resize((S,S),Image.LANCZOS))/255.; pt=Image.new('L',(S,S),0); d=ImageDraw.Draw(pt)
for k in range(5): x,y=R.uniform(80,S-300),R.uniform(80,S-420); w,h=R.uniform(70,170),R.uniform(120,380); d.rectangle([x,y,x+w,y+h],fill=int(R.uniform(90,170)))
pt=gaussian_filter(np.asarray(pt)/255.,1.2)*.75+np.clip(fbm(S,[6,12,24,48],3)-.62,0,1)*1.2; du=fbm(S,[4,8,16,32,64,128],9,.62)
Image.fromarray((np.clip(np.dstack([cr,pt,du]),0,1)*255).astype(np.uint8)).save(OUT+'wear.png',optimize=True)
p=Image.new('RGB',(1064,1024),(96,140,190)); p.paste(at.resize((512,512)),(0,0),at.resize((512,512))); f=Image.open(OUT+'frond.png'); p.paste(f,(530,0),f); s=Image.open(OUT+'smoke.png').resize((256,256)); p.paste(s,(800,0),s); p.paste(Image.open(OUT+'wear.png').resize((512,512)),(0,512)); p.save('/tmp/claude-0/s/467002195843/scratchpad/nat.jpg')
