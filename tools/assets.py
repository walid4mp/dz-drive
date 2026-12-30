import numpy as np, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter, features
from scipy.ndimage import gaussian_filter, zoom
from scipy.io import wavfile
R="/home/user/dz-drive-game/"; T=R+"tex/"; F=R+"fonts/Cairo.ttf"
rng=np.random.default_rng(7)
def font(sz,w=900):
    f=ImageFont.truetype(F,sz); f.set_variation_by_axes([0,w] if [a['name'] for a in f.get_variation_axes()][0]!=b'Weight' else [w,0]); return f
def fbm(h,w,base=4,octs=6,seed=0,wrap=True):
    r=np.random.default_rng(seed); o=np.zeros((h,w)); amp=1;tot=0
    for k in range(octs):
        n=base*2**k
        if n>min(h,w): break
        g=r.random((n,n*w//h)); o+=amp*zoom(np.pad(g,3,mode='wrap'),(h/n,w/(n*w//h)),order=3,mode='grid-wrap',grid_mode=True)[int(3*h/n):int(3*h/n)+h,int(3*h/n):int(3*h/n)+w]
        tot+=amp;amp*=.5
    return o/tot
def save(a,name): Image.fromarray(np.clip(a,0,255).astype('uint8')).save(T+name)
def tint(n,c1,c2): return np.array(c1)[None,None]*(1-n[...,None])+np.array(c2)[None,None]*n[...,None]
# ---- ground
def norm(a): return (a-a.min())/(a.max()-a.min())
g=norm(fbm(512,512,8,6,1)); save(tint(g,(66,88,38),(128,142,72))+rng.normal(0,9,(512,512,1)),"grass.png")
s=norm(fbm(512,512,4,6,2)); y=np.arange(512)[:,None]/512*2*np.pi; rip=np.sin(y*14+6*s)*7
save(tint(s,(214,158,96),(238,192,130))+rip[...,None]+rng.normal(0,4,(512,512,1)),"sand.png")
r=norm(fbm(512,512,4,7,3)); save(tint(np.abs(r-.5)*2,(112,98,84),(176,158,134))+rng.normal(0,6,(512,512,1)),"rock.png")
a=norm(fbm(512,512,4,6,4)); save(np.repeat((62+a*14+rng.normal(0,7,(512,512)))[...,None],3,2)*np.array([1,1,1.03]),"asphalt.png")
# pavers
im=Image.new("RGB",(512,512),(150,132,116)); d=ImageDraw.Draw(im)
for j in range(8):
    for i in range(9):
        x=i*64-(j%2)*32; c=rng.integers(-10,10); base=(196,170,148) if (i+j)%3 else (184,140,118)
        for ox in(0,): d.rectangle([x+2,j*64+2,x+61,j*64+61],fill=tuple(int(b+c) for b in base))
save(np.array(im).astype(float)+rng.normal(0,5,(512,512,1)),"paver.png")
# ---- facades: tile = 2 bays x 2 floors, 512px = 6.4 m
def facade(name,shut,rail,arch,wall=236,round_=False):
    S=1024; im=Image.new("RGB",(S,S),(wall,)*3); d=ImageDraw.Draw(im); H=S//2
    for f in range(2):
        d.rectangle([0,f*H+H-26,S,f*H+H],fill=(wall-22,)*3); d.rectangle([0,f*H+H-4,S,f*H+H],fill=(wall-80,)*3); d.rectangle([0,f*H+H-30,S,f*H+H-26],fill=(255,)*3)
        for b in range(2):
            cx=b*H+H//2; x0,x1=cx-68,cx+68; y0,y1=f*H+92,f*H+H-30
            if not rail: y1-=90
            d.rectangle([x0-16,y0-18,x1+16,y1],fill=(252,250,246)); d.rectangle([x0-26,y0-30,x1+26,y0-16],fill=(255,)*3); d.rectangle([x0-26,y0-16,x1+26,y0-10],fill=(wall-60,)*3)
            if arch: d.pieslice([x0-16,y0-90,x1+16,y0+74],180,360,fill=(252,250,246)); d.pieslice([x0,y0-70,x1,y0+70],180,360,fill=(52,66,82))
            d.rectangle([x0,y0,x1,y1],fill=(46,60,78))
            for k in range(y1-y0): 
                t=k/(y1-y0); d.line([x0,y0+k,x1,y0+k],fill=(int(52+70*(1-t)),int(70+84*(1-t)),int(92+92*(1-t))))
            d.polygon([(x0+20,y1),(x0+70,y0),(x0+100,y0),(x0+50,y1)],fill=(128,160,186))
            d.rectangle([cx-4,y0,cx+4,y1],fill=(240,)*3); d.rectangle([x0,y0+70,x1,y0+76],fill=(240,)*3)
            for sx in ((x0-78,x0-6),(x1+6,x1+78)):
                d.rectangle([sx[0]+5,y0+6,sx[1]+8,y1+4],fill=(wall-50,)*3); d.rectangle([sx[0],y0,sx[1],y1],fill=shut)
                for q in range(y0+10,y1-8,13): d.line([sx[0]+8,q,sx[1]-8,q],fill=tuple(int(c*.72) for c in shut),width=5)
            if not rail: d.rectangle([x0-30,y1,x1+30,y1+16],fill=(255,)*3); d.rectangle([x0-24,y1+16,x1+24,y1+24],fill=(wall-70,)*3)
            if name=="facade_c.png" and (b+f)%2: 
                d.rectangle([x1+84,y0+100,x1+150,y0+160],fill=(225,)*3); d.ellipse([x1+92,y0+106,x1+140,y0+154],fill=(120,)*3)
    n=fbm(S,S,4,6,len(name)+shut[0])
    a=np.array(im).astype(float)*(0.88+.2*norm(n))[...,None]; save(a,name)
facade("facade_a.png",(52,108,160),True,False); facade("facade_b.png",(70,122,92),False,True); facade("facade_c.png",(150,104,66),False,False)
# shop strip: 4 shops wide, 1024x512
im=Image.new("RGB",(2048,512),(222,214,202)); d=ImageDraw.Draw(im)
names=["مقهى القصبة","مخبزة وهران","صيدلية","مطعم البهجة"]; cols=[(150,38,44),(214,142,30),(20,130,72),(28,82,160)]
RQ=features.check("raqm"); print("raqm",RQ)
def ar(s):
    return s
kw=dict(direction="rtl",language="ar") if RQ else {}
for i in range(4):
    x=i*512; d.rectangle([x+16,150,x+496,490],fill=(34,42,52)); 
    for k in range(340): d.line([x+16,150+k,x+496,150+k],fill=(int(120-k*.2),int(112-k*.18),int(92-k*.14)))
    for q in range(5): d.rectangle([x+40+q*62,330,x+90+q*62,470],fill=tuple(int(c) for c in rng.integers(70,220,3)))
    d.rectangle([x+360,170,x+476,490],fill=(60,74,88)); d.rectangle([x+355,150,x+361,490],fill=(230,)*3); d.rectangle([x+16,310,x+356,316],fill=(230,)*3)
    d.rectangle([x+8,40,x+504,150],fill=cols[i]); d.rectangle([x+8,140,x+504,150],fill=(250,)*3)
    f=font(70,800); d.text((x+256,92),names[i],font=f,fill="white",anchor="mm",**kw)
    d.rectangle([x,0,x+12,512],fill=(200,190,176))
im.save(T+"shops.png")
# rough mud / casbah wall
def cube(name,wall,win):
    S=512; im=Image.new("RGB",(S,S),wall); d=ImageDraw.Draw(im)
    for (x,y,w,h) in ((90,120,60,84),(330,100,52,70),(210,300,84,212),(390,330,46,60),(60,350,44,44)):
        d.rectangle([x-6,y-6,x+w+6,y+h+6],fill=tuple(min(255,c+14) for c in wall)); d.rectangle([x,y,x+w,y+h],fill=win)
        d.pieslice([x,y-w//2,x+w,y+w//2],180,360,fill=win)
    save(np.array(im).astype(float)*(.86+.24*norm(fbm(S,S,4,6,9)))[...,None],name)
cube("cube.png",(238,234,226),(58,84,112))
# ---- plates
fl=font(92,800)
def flag(w,h):
    s=4;W,H=w*s,h*s; im=Image.new("RGB",(W,H),"white"); d=ImageDraw.Draw(im); d.rectangle([0,0,W//2,H],fill=(0,110,56))
    c=(W/2,H/2); r=H*.27; m=Image.new("L",(W,H),0); q=ImageDraw.Draw(m); q.ellipse([c[0]-r,c[1]-r,c[0]+r,c[1]+r],fill=255); r2=r*.8; o=r*.26
    q.ellipse([c[0]-r2+o,c[1]-r2,c[0]+r2+o,c[1]+r2],fill=0)
    R1=H*.15; cx=c[0]+r*.42; pts=[]
    for k in range(10):
        an=np.pi+k*np.pi/5; rr=R1 if k%2==0 else R1*.382; pts.append((cx+rr*np.cos(an),c[1]+rr*np.sin(an)))
    q.polygon(pts,fill=255); im.paste((210,16,52),mask=m); return im.resize((w,h),Image.LANCZOS)
flag(768,512).save(T+"flag.png")
for i,n in enumerate(["DZ-001","DZ-213","DZ-016","DZ-031","DZ-025","DZ-047","DZ-023","DZ-777"]):
    im=Image.new("RGB",(512,128),"white"); d=ImageDraw.Draw(im); d.rectangle([0,0,511,127],outline=(20,20,20),width=6); d.rectangle([6,6,64,121],fill=(0,110,56)); im.paste(flag(48,32),(11,48)); d.rectangle([447,6,505,121],fill=(200,24,48)); d.text((256,60),n,font=fl,fill=(15,15,18),anchor="mm"); im.save(T+f"plate{i}.png")
# ---- crown + WHSTO + hoodie + logo
def crown(d,x,y,w,c=(255,196,26)):
    h=w*.62; p=[(0,.25),(.25,.6),(.5,0),(.75,.6),(1,.25),(.9,1),(.1,1)]; d.polygon([(x+a*w,y+b*h) for a,b in p],fill=c)
    for a,b in((0,.22),(.5,-.03),(1,.22)): r=w*.06; d.ellipse([x+a*w-r,y+b*h-r,x+a*w+r,y+b*h+r],fill=c)
    d.rectangle([x+.1*w,y+h*1.08,x+.9*w,y+h*1.2],fill=c)
im=Image.new("RGBA",(512,512),(0,0,0,0)); d=ImageDraw.Draw(im); crown(d,156,70,200); d.text((256,350),"DZ",font=font(230),fill="white",anchor="mm"); im.save(T+"hoodie.png")
im=Image.new("RGBA",(512,300),(0,0,0,0)); d=ImageDraw.Draw(im); crown(d,176,24,160); d.text((256,208),"WHSTO",font=font(120),fill="white",anchor="mm",stroke_width=6,stroke_fill=(10,16,30)); im.save(T+"whsto.png")
def shear(im,k):
    w,h=im.size; return im.transform((int(w+h*k),h),Image.AFFINE,(1,k,-h*k,0,1,0),Image.BICUBIC)
def logo():
    W,H=1500,640; im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    r=np.random.default_rng(3)
    for k in range(46):
        y=70+k*8; x0=30+r.integers(0,120); x1=1130+r.integers(-60,80); d.line([x0,y+40,x1,y-10],fill=(12,16,26,255),width=11)
    f=flag(520,330).convert("RGBA"); m=Image.new("L",f.size,0); q=ImageDraw.Draw(m)
    for k in range(48): y=k*7; q.line([r.integers(0,30),y,470+r.integers(-80,45),y],fill=255,width=8)
    f.putalpha(m); f=f.rotate(4,expand=True,resample=Image.BICUBIC); im.alpha_composite(f,(985,40))
    def word(t,sz,c1,c2):
        ft=font(sz); b=ft.getbbox(t); w,h=b[2]-b[0]+60,b[3]-b[1]+60; mk=Image.new("L",(w,h),0); ImageDraw.Draw(mk).text((30-b[0],30-b[1]),t,font=ft,fill=255)
        st=Image.new("L",(w,h),0); ImageDraw.Draw(st).text((30-b[0],30-b[1]),t,font=ft,fill=255,stroke_width=14)
        yy=np.linspace(0,1,h)[:,None,None]; g=np.array(c1)*(1-yy)+np.array(c2)*yy; g=np.broadcast_to(g,(h,w,3)).astype('uint8')
        o=Image.new("RGBA",(w,h),(0,0,0,0)); o.paste((8,12,22,255),mask=st); o.paste(Image.fromarray(g.copy()),mask=mk); return shear(o,.22)
    a=word("DZ",330,(255,255,255),(176,186,200)); b=word("DRIVE",330,(255,214,60),(246,120,14))
    im.alpha_composite(a,(20,110)); im.alpha_composite(b,(20+a.width-70,110)); c=word("Algeria Open World",112,(255,226,70),(255,180,20)); im.alpha_composite(c,(250,410))
    im=im.rotate(3,resample=Image.BICUBIC); im=im.crop(im.getbbox()); im.save(T+"logo.png"); return im
lg=logo()
# ---- sky panoramas
def sky(name,zen,hor,gr,cl,sunc,sel=.33):
    W,H=2048,1024; v=np.linspace(np.pi/2,-np.pi/2,H)[:,None]; e=np.clip(np.sin(v),0,1)
    base=tint(np.broadcast_to(e**.55,(H,W)),hor,zen); n=norm(fbm(1024,2048,4,8,12)); n2=norm(fbm(1024,2048,3,5,5))
    c=np.clip((n*.7+n2*.45-.56)*3.4,0,1)*np.clip(e*7,0,1)*np.clip(1.25-e,0,1); sh=np.clip(gaussian_filter(np.roll(c,14,0),10)*.5,0,1)
    cc=np.array(cl)[None,None]*(1-.26*sh[...,None]); o=base*(1-c[...,None]*.92)+cc*c[...,None]*.92
    lon=np.linspace(-np.pi,np.pi,W)[None]; dd=np.arccos(np.clip(np.sin(v)*np.sin(sel)+np.cos(v)*np.cos(sel)*np.cos(lon-1.1),-1,1)); o+=np.array(sunc)*np.exp(-(dd/.28)**1.0)[...,None]
    o=np.where((v<0)[...,None],np.array(gr)[None,None]*1.0,o); Image.fromarray(np.clip(o,0,255).astype('uint8')).save(T+name,quality=92)
sky("sky_day.jpg",(38,104,196),(190,216,236),(150,160,160),(255,255,255),(110,90,50),.8)
sky("sky_gold.jpg",(52,112,190),(250,222,186),(176,140,104),(255,232,206),(170,100,30),.35)
# ---- icon
W=512; yy=np.linspace(0,1,W)[:,None,None]; ic=Image.fromarray((np.broadcast_to(np.array((22,78,170))*(1-yy)+np.array((8,18,44))*yy,(W,W,3))).astype('uint8')).convert("RGBA")
q=lg.resize((470,int(470*lg.height/lg.width)),Image.LANCZOS); ic.alpha_composite(q,(21,190)); d=ImageDraw.Draw(ic); crown(d,206,70,100); ic.convert("RGB").save(R+"icon.png")
ic.resize((192,192),Image.LANCZOS).save(R+"icon192.png")
fg=Image.new("RGBA",(432,432),(0,0,0,0)); q=lg.resize((272,int(272*lg.height/lg.width)),Image.LANCZOS); fg.alpha_composite(q,(80,170)); crown(ImageDraw.Draw(fg),181,100,70); fg.save(R+"icon_fg.png"); Image.new("RGB",(432,432),(16,48,110)).save(R+"icon_bg.png")
# ---- sounds
SR=22050
def wav(n,a): a=a/max(1e-6,np.abs(a).max())*.85; wavfile.write(R+"snd/"+n,SR,(a*32767).astype('int16'))
t=np.arange(SR)/SR; f0=60
e=sum(np.sin(2*np.pi*f0*k*t+rng.random()*6)*a for k,a in((.5,.6),(1,1),(1.5,.45),(2,.7),(3,.4),(4,.3),(5,.15),(6,.18),(8,.1))); e=np.tanh(e*.9)
nz=np.real(np.fft.ifft(np.fft.fft(rng.normal(0,1,SR))*(np.abs(np.fft.fftfreq(SR,1/SR))<900))); wav("engine.wav",e+nz*.25)
n=rng.normal(0,1,SR); fr=np.abs(np.fft.fftfreq(SR,1/SR)); sk=np.real(np.fft.ifft(np.fft.fft(n)*np.exp(-((fr-1150)/260)**2))); wav("skid.wav",sk)
t=np.arange(int(SR*.6))/SR; wav("horn.wav",(np.sign(np.sin(2*np.pi*415*t))+np.sign(np.sin(2*np.pi*523*t)))*np.minimum(1,np.minimum(t*60,(.6-t)*30)))
t=np.arange(int(SR*.07))/SR; wav("click.wav",np.sin(2*np.pi*900*t)*np.exp(-t*70))
t=np.arange(int(SR*.6))/SR; wav("coin.wav",np.sin(2*np.pi*988*t)*np.exp(-t*14)+np.where(t>.09,np.sin(2*np.pi*1319*t)*np.exp(-(t-.09)*8),0))
t=np.arange(int(SR*.35))/SR; wav("crash.wav",rng.normal(0,1,len(t))*np.exp(-t*16)+np.sin(2*np.pi*70*t)*np.exp(-t*12)*2)
# original music loop: hijaz-flavoured plucks, darbuka, bass
bpm=104; b=60/bpm; bars=16; L=int(SR*b*4*bars); M=np.zeros(L+SR*2)
def put(a,at,v=1): i=int(at*SR); M[i:i+len(a)]+=a*v
def pl(f,l=.7): 
    p=int(SR/f); buf=np.convolve(rng.uniform(-1,1,p),[.5,.5],'same'); o=np.zeros(int(SR*l)); 
    for i in range(len(o)): o[i]=buf[i%p]; buf[i%p]=.497*(buf[i%p]+buf[(i+1)%p])
    return o
hj=[0,1,4,5,7,8,10,12,13]; root=146.83; C={k:pl(root*2**(hj[k]/12)) for k in range(9)}
tt=np.arange(int(SR*.3))/SR; dum=np.sin(2*np.pi*(62*tt+18*(1-np.exp(-tt*30))/6))*np.exp(-tt*13); tk=np.arange(int(SR*.08))/SR; tak=rng.normal(0,1,len(tk))*np.exp(-tk*70)
phr=[[0,2,3,4,None,3,2,1],[0,None,4,5,4,3,2,None],[7,6,5,4,None,5,4,3],[2,3,2,1,0,None,0,None]]
for br in range(bars):
    t0=br*4*b
    for q,p in enumerate("d.t.d.tt" if br%2 else "dt.td.t."):
        if p=="d": put(dum,t0+q*b/2,1.1)
        if p=="t": put(tak,t0+q*b/2,.28)
    for q in range(8): put(tak[:500],t0+q*b/2+b/4,.09)
    bf=root/2*2**([0,0,5,1][(br//2)%4]/12); bt=np.arange(int(SR*b*1.8))/SR
    for q in(0,2): put(np.tanh(2*np.sin(2*np.pi*bf*bt))*np.exp(-bt*1.8),t0+q*b,.4)
    if br>=2:
        for q,k in enumerate(phr[(br+(br//8))%4]):
            if k is not None: put(C[k],t0+q*b/2,.62)
M[:SR*2]+=M[L:L+SR*2]; wav("music.wav",M[:L])
