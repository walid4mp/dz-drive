import numpy as np,random,math
from PIL import Image,ImageDraw,ImageFont,ImageFilter,features
S=1024; O='/home/user/dz-drive-game/tex/fac_%d.png'; F='/home/user/dz-drive-game/fonts/Cairo.ttf'
def noise(sz,sc,seed):
    r=np.random.default_rng(seed); a=r.random((sc+1,sc+1)); a[-1]=a[0]; a[:,-1]=a[:,0]; return np.asarray(Image.fromarray((a*255).astype('u1')).resize((sz,sz),Image.BICUBIC)).astype(float)/255
def wall(c,seed,amp=.10):
    n=noise(S,8,seed)*.5+noise(S,40,seed+1)*.3+noise(S,200,seed+2)*.2; a=np.clip(np.array(c)[None,None]*(1-amp+2*amp*n[...,None]),0,255); return Image.fromarray(a.astype('u1'))
class T:
    def __init__(s,c,seed,amp=.1): s.im=wall(c,seed,amp); s.d=ImageDraw.Draw(s.im); s.m=Image.new('L',(S,S),0); s.dm=ImageDraw.Draw(s.m); s.r=random.Random(seed)
    def sh(s,box,b=14,a=110,dy=10): # soft shadow
        l=Image.new('L',(S,S),0); ImageDraw.Draw(l).rectangle([box[0],box[1]+dy,box[2]+6,box[3]+dy],fill=a); l=l.filter(ImageFilter.GaussianBlur(b)); s.im.paste(Image.new('RGB',(S,S),(20,18,24)),(0,0),l); s.d=ImageDraw.Draw(s.im)
    def R(s,x0,y0,x1,y1,c): s.d.rectangle([x0,y0,x1,y1],fill=tuple(int(v) for v in c))
    def win(s,x0,y0,x1,y1,frame=(236,236,232),glass=(46,62,78),mull=1,bars=False):
        s.R(x0-7,y0-7,x1+7,y1+7,[v*.72 for v in frame]); s.R(x0-5,y0-5,x1+5,y1+5,frame); 
        for y in range(int(y0),int(y1)+1): t=(y-y0)/(y1-y0); s.d.line([x0,y,x1,y],fill=tuple(int(g*(1.35-.6*t)) for g in glass))
        s.dm.rectangle([x0,y0,x1,y1],fill=255); s.d.line([x0,y0+3,x1,y0+3],fill=(18,22,28),width=8)
        s.d.polygon([(x0+(x1-x0)*.15,y1),(x0+(x1-x0)*.45,y1),(x0+(x1-x0)*.85,y0),(x0+(x1-x0)*.6,y0)],fill=tuple(int(g*1.5) for g in glass))
        for k in range(1,mull+1): x=x0+(x1-x0)*k/(mull+1); s.R(x-4,y0,x+4,y1,frame); s.dm.rectangle([x-4,y0,x+4,y1],fill=0)
        if bars:
            for x in np.arange(x0+12,x1,17): s.d.line([x,y0,x,y1],fill=(40,40,44),width=4)
            for y in(y0+(y1-y0)*.33,y0+(y1-y0)*.66): s.d.line([x0,y,x1,y],fill=(40,40,44),width=4)
    def save(s,i): a=np.dstack([np.asarray(s.im),255-np.asarray(s.m)//2]); Image.fromarray(a.astype('u1')).resize((512,512),Image.LANCZOS).save(O%i)
    def sill(s,x0,x1,y,c=(226,222,212)): s.sh((x0-10,y,x1+10,y+10),6,130); s.R(x0-12,y,x1+12,y+14,c)
    def rail(s,x0,x1,y0,y1,c=(30,32,36),st=16):
        s.d.line([x0,y0,x1,y0],fill=c,width=8); s.d.line([x0,y1,x1,y1],fill=c,width=5)
        for x in np.arange(x0,x1+1,st): s.d.line([x,y0,x,y1],fill=c,width=3)
    def ac(s,x,y): s.sh((x,y,x+86,y+58),6,120); s.R(x,y,x+86,y+58,(226,226,220)); s.d.ellipse([x+8,y+8,x+50,y+50],fill=(120,122,122)); s.d.ellipse([x+22,y+22,x+36,y+36],fill=(60,62,62))
    def dish(s,x,y): s.sh((x-26,y-20,x+26,y+26),5,120); s.d.ellipse([x-30,y-26,x+30,y+30],fill=(214,214,208)); s.d.ellipse([x-22,y-20,x+26,y+26],fill=(188,188,184)); s.d.line([x,y,x+26,y-20],fill=(70,70,70),width=4)
H=512
def cells(): return [(i,j,i*H,j*H) for j in range(2) for i in range(2)]
t=T((238,226,204),1); t.r.seed(1)   # 0 houses
for i,j,x,y in cells():
    if i==0: t.win(x+150,y+130,x+350,y+350,(240,240,238),bars=j==1); t.sill(x+150,x+350,y+362); t.sh((x+150,y+110,x+350,y+130),8,90); t.R(x+140,y+100,x+360,y+122,(214,204,186))
    else:
        t.win(x+170,y+110,x+360,y+430,(120,74,40),mull=1); t.sh((x+90,y+440,x+440,y+470),10,150); t.R(x+80,y+428,x+440,y+456,(222,214,198)); t.rail(x+90,x+430,y+300,y+430)
        if j==0: t.dish(x+60,y+80)
t.ac(360,60); t.save(0)
t=T((236,222,192),5,.13)   # 1 colonial
for i,j,x,y in cells():
    col=(38,92,138) if j==0 else (38,92,138); t.sh((x+130,y+80,x+382,y+450),10,60); t.R(x+126,y+66,x+386,y+92,(248,240,222)); t.R(x+140,y+92,x+372,y+452,(248,240,222)); t.win(x+170,y+110,x+342,y+446,(232,230,222),(40,52,64))
    for a,b in((x+92,x+166),(x+346,x+420)):
        t.R(a,y+108,b,y+446,col)
        for q in range(y+118,y+440,13): t.d.line([a+8,q,b-8,q],fill=(22,60,96),width=4)
    if (i+j)%2==0: t.sh((x+60,y+456,x+452,y+490),12,160); t.R(x+56,y+450,x+456,y+478,(240,230,208)); t.rail(x+64,x+448,y+330,y+450,(24,26,30),13); [t.d.arc([q,y+350,q+44,y+394],0,360,fill=(24,26,30),width=4) for q in range(x+72,x+420,52)]
    t.R(x,y+494,x+511,y+504,(246,238,220)); t.R(x,y+504,x+511,y+508,(190,176,150))
t.save(1)
t=T((226,214,196),9,.14)   # 2 housing blocks
for i,j,x,y in cells():
    t.R(x,y+482,x+511,y+500,(196,186,170))
    if i==0: t.win(x+120,y+140,x+380,y+350,(232,232,228),mull=2); t.sill(x+120,x+380,y+360); 
    else:
        t.R(x+40,y+70,x+470,y+480,(92,84,78)); t.win(x+120,y+110,x+380,y+470,(210,210,204),(38,46,54),2); t.sh((x+40,y+70,x+470,y+90),16,170,18); t.R(x+30,y+320,x+480,y+482,(206,118,84) if j==0 else (222,206,184)); t.R(x+30,y+314,x+480,y+328,(236,230,220))
        if j==1:
            for q in range(6): c=t.r.choice([(200,60,60),(240,240,240),(60,110,170),(230,190,70),(90,150,110)]); a=x+60+q*66; t.R(a,y+214,a+50,y+214+t.r.randint(60,100),c)
            t.d.line([x+40,y+212,x+470,y+212],fill=(230,230,230),width=3)
t.ac(20,380); t.dish(440,600); t.ac(10,900); t.save(2)
t=T((240,240,238),13,.05)  # 3 modern
for i,j,x,y in cells():
    t.R(x,y+60,x+511,y+470,(214,216,216) if i==0 else (96,104,112)); t.win(x+(30 if i==0 else 14),y+90,x+(480 if i==0 else 498),y+462,(56,60,66),(58,92,116),3); t.sh((x,y+462,x+511,y+480),14,150); t.R(x,y+470,x+511,y+511,(246,246,244))
    if i==1: t.R(x+6,y+330,x+505,y+470,(126,164,182)); t.d.line([x+6,y+330,x+505,y+330],fill=(236,238,238),width=9); [t.d.line([x+6+k*125,y+330,x+6+k*125,y+470],fill=(214,218,220),width=6) for k in range(5)]
t.save(3)
t=T((196,200,202),17,.10)  # 4 industrial
for x in range(0,S,32): t.d.rectangle([x,0,x+9,S],fill=(166,172,176)); t.d.rectangle([x+20,0,x+25,S],fill=(214,218,220))
t.R(0,500,S,520,(120,124,128)); 
for x in range(60,S,256): t.win(x,150,x+150,240,(130,134,138),(70,86,96),2)
t.save(4)
t=T((246,244,236),21,.05)  # 5 mosque
for i,j,x,y in cells():
    if j==1:
        t.R(x,y+490,x+511,y+511,(30,120,84)); t.sh((x+150,y+80,x+362,y+440),10,60); 
        for k,c in((0,(214,196,150)),(22,(30,110,90)),(34,(40,60,72))): t.d.pieslice([x+150+k,y+60+k,x+362-k,y+272-k],180,360,fill=c); t.R(x+150+k,y+164,x+362-k,y+440-k,c)
        t.dm.rectangle([x+184,y+164,x+328,y+400],fill=255); [t.d.line([x+184,q,x+328,q-72],fill=(210,196,156),width=5) for q in range(y+170,y+440,36)]; [t.d.line([x+184,q-72,x+328,q],fill=(210,196,156),width=5) for q in range(y+170,y+440,36)]
    else:
        t.R(x,y+200,x+511,y+290,(28,104,86)); [t.d.polygon([(x+q+32,y+206),(x+q+60,y+245),(x+q+32,y+284),(x+q+4,y+245)],fill=(226,206,150)) for q in range(0,512,64)]; t.R(x,y+192,x+511,y+200,(212,190,130)); t.R(x,y+290,x+511,y+298,(212,190,130))
t.save(5)
t=T((228,204,164),25,.20)  # 6 old town / ksar
for q in range(90): x,y=t.r.randrange(S),t.r.randrange(S); c=t.r.choice([(206,178,136),(240,222,190),(194,164,124)]); t.d.ellipse([x,y,x+t.r.randint(20,90),y+t.r.randint(10,40)],fill=c)
t.im=t.im.filter(ImageFilter.GaussianBlur(5)); t.d=ImageDraw.Draw(t.im)
for i,j,x,y in cells():
    if (i+j)%2==0: t.sh((x+190,y+150,x+320,y+350),8,90); t.d.pieslice([x+180,y+110,x+332,y+262],180,360,fill=(248,238,214)); t.R(x+180,y+186,x+332,y+360,(248,238,214)); t.win(x+204,y+186,x+308,y+344,(110,64,34),(34,34,38),1,True)
    else: t.R(x+200,y+190,x+300,y+300,(60,46,36)); t.R(x+212,y+204,x+288,y+290,(28,26,26))
t.save(6)
t=T((242,232,206),29,.07)  # 7 public
for i,j,x,y in cells(): t.R(x+30,y+90,x+481,y+410,(66,110,150)); t.win(x+60,y+120,x+451,y+380,(240,240,238),(52,74,92),3); t.sill(x+30,x+481,y+410); t.R(x,y+480,x+511,y+505,(196,120,70))
t.save(7)
def shop(i,items):
    t=T((222,214,200),40+i,.08); W=S//2
    for row in range(2):
        for k in range(2):
            ar,fr,bg,kind=items[row*2+k]; x=k*W; y=row*W
            t.R(x+16,y+96,x+W-16,y+W,(52,54,58))
            if kind=='shut':
                for q in range(y+110,y+W,16): t.R(x+30,q,x+W-30,q+12,(140,150,156)); t.d.line([x+30,q+13,x+W-30,q+13],fill=(90,98,104),width=3)
            else:
                t.win(x+34,y+124,x+300,y+440,(196,198,200),(120,104,74),1); t.win(x+330,y+124,x+W-34,y+W-6,(150,152,154),(96,86,66),0)
                for q in range(16): c=t.r.choice([(210,60,50),(240,200,80),(70,150,90),(240,240,236),(60,90,160),(220,130,60)]); a=x+44+(q%8)*32; b=y+300+(q//8)*66; t.R(a,b-t.r.randint(20,46),a+24,b,c)
            t.sh((x+8,y+10,x+W-8,y+100),10,140); t.R(x+8,y+8,x+W-8,y+100,bg); f=ImageFont.truetype(F,56); f.set_variation_by_axes([800]); f2=ImageFont.truetype(F,26); f2.set_variation_by_axes([700]); fc=(255,255,255) if sum(bg)<430 else (30,30,30)
            t.d.text((x+W/2,y+40),ar,font=f,fill=fc,anchor='mm'); t.d.text((x+W/2,y+82),fr,font=f2,fill=fc,anchor='mm')
    t.save(i)
print('raqm',features.check('raqm'))
shop(8,[('مخبزة','BOULANGERIE',(178,92,30),''),('صيدلية','PHARMACIE',(16,128,70),''),('مقهى الأحباب','CAFÉ DES AMIS',(110,52,28),''),('مواد غذائية','ALIMENTATION',(196,34,40),'')])
shop(9,[('حلاق','COIFFEUR',(36,60,130),''),('ملابس','PRÊT-À-PORTER',(30,30,34),''),('محل','LOCAL COMMERCIAL',(150,150,146),'shut'),('هواتف','TÉLÉPHONES',(240,190,30),'')])
shop(10,[('مطعم الضيافة','RESTAURANT',(150,24,30),''),('قطع غيار','PIÈCES AUTO',(24,72,140),''),('حلويات','PÂTISSERIE',(214,110,140),''),('محل','À LOUER',(170,166,158),'shut')])
t=T((186,170,156),60,.22); [t.d.line([0,y,S,y],fill=(160,146,134),width=4) for y in range(0,S,256)]; [t.d.line([x,0,x,S],fill=(160,146,134),width=4) for x in range(0,S,256)]; t.save(11)
p='/tmp/claude-0/s/467002195843/scratchpad/f.jpg'; o=Image.new('RGB',(2048,1536)); [o.paste(Image.open(O%i).convert('RGB'),((i%4)*512,i//4*512)) for i in range(12)]; o.resize((1366,1024)).save(p)
