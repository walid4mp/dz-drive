#!/usr/bin/env python3
# stickers.py: own drawings for the sticker sheet (4x4 cells of 256 px) -> tex/stickers.png
from PIL import Image,ImageDraw,ImageFont,ImageFilter
import math
G='/home/user/dz-drive-game/'; N=1024; out=Image.new('RGBA',(1024,1024),(0,0,0,0)); F=lambda s:ImageFont.truetype(G+'fonts/Cairo.ttf',s)
try: _=F(10); _.set_variation_by_axes([900])
except Exception: pass
def font(s):
    f=F(s)
    try: f.set_variation_by_axes([900])
    except Exception: pass
    return f
W=(255,255,255,255); K=(12,14,20,255); Y=(255,184,20,255); R=(214,24,32,255); GR=(10,122,62,255); B=(20,90,200,255); O=(240,110,20,255); S=(232,196,140,255)
def new(): im=Image.new('RGBA',(N,N),(0,0,0,0)); return im,ImageDraw.Draw(im)
def star(cx,cy,r,q=.40,n=5,a0=-90): return [(cx+(r if k%2==0 else r*q)*math.cos(math.radians(a0+180/n*k)),cy+(r if k%2==0 else r*q)*math.sin(math.radians(a0+180/n*k))) for k in range(2*n)]
def edge(im,w=22,c=W): # white cut line around the drawing, like a real vinyl sticker
    a=im.split()[3].filter(ImageFilter.MaxFilter(2*(w//2)+1)); o=Image.new('RGBA',im.size,c); o.putalpha(a); o.alpha_composite(im); return o
def text(d,t,s,y,c,st=None,sw=0):
    f=font(s); b=d.textbbox((0,0),t,font=f,stroke_width=sw); d.text((N/2-(b[0]+b[2])/2,y-(b[1]+b[3])/2),t,font=f,fill=c,stroke_width=sw,stroke_fill=st)
def crescent():
    im,d=new(); d.ellipse((90,90,934,934),fill=GR); d.ellipse((130,130,894,894),fill=W); d.ellipse((230,250,754,774),fill=R); d.ellipse((330,290,774,734),fill=W); d.polygon(star(610,512,130,a0=-180),fill=R); return im
def fennec():
    im,d=new(); d.polygon([(130,60),(430,420),(230,600)],fill=S); d.polygon([(894,60),(594,420),(794,600)],fill=S); d.polygon([(180,160),(380,420),(265,530)],fill=(196,120,90,255)); d.polygon([(844,160),(644,420),(759,530)],fill=(196,120,90,255))
    d.polygon([(250,470),(400,380),(624,380),(774,470),(740,680),(512,930),(284,680)],fill=S); d.polygon([(284,640),(470,680),(512,930)],fill=W); d.polygon([(740,640),(554,680),(512,930)],fill=W)
    for x in (390,634): d.ellipse((x-46,560,x+46,650),fill=K); d.ellipse((x-6,575,x+20,601),fill=W)
    d.polygon([(462,820),(562,820),(512,885)],fill=K); return edge(im)
def palm():
    im,d=new(); d.ellipse((160,120,864,824),fill=O); 
    for k in range(5): y=560+k*56; d.rectangle((100,y,924,y+10+k*4),fill=(0,0,0,0))
    d.polygon([(500,420),(540,420),(585,900),(470,900)],fill=K)
    for a in (-170,-140,-100,-75,-40,-8):
        p=[]; q=[]
        for t in range(11): u=t/10; x=520+math.cos(math.radians(a))*330*u; y=420+math.sin(math.radians(a))*250*u+230*u*u; w=46*math.sin(math.pi*min(1,u+.12)); p.append((x,y-w)); q.append((x,y+w))
        d.polygon(p+q[::-1],fill=K)
    d.ellipse((230,850,800,960),fill=K); return im
def mountains():
    im,d=new(); d.polygon([(40,820),(330,300),(470,540),(640,200),(984,820)],fill=B); d.polygon([(330,300),(250,444),(320,420),(370,470),(408,434)],fill=W); d.polygon([(640,200),(545,366),(620,350),(670,420),(745,390)],fill=W); d.rectangle((40,850,984,890),fill=Y); return edge(im,14)
def wave():
    im,d=new(); 
    for k,c in enumerate([B,(40,150,220,255),(120,205,240,255)]):
        p=[(x,430+k*140+80*math.sin(x/150+k)) for x in range(40,990,10)]; d.polygon(p+[(x,y+90) for x,y in p[::-1]],fill=c)
    d.ellipse((640,120,880,360),fill=Y); return edge(im,14)
def bolt(): im,d=new(); d.polygon([(600,40),(220,560),(470,560),(380,984),(810,420),(545,420)],fill=Y); return edge(im,26,K)
def flames():
    im,d=new()
    for s,c in ((1.0,R),(.74,O),(.46,Y)):
        p=[(60,512)]
        for x,y in ((300,300),(420,420),(620,180),(640,390),(960,250),(740,480),(984,512),(740,560),(940,760),(640,640),(600,850),(430,610),(290,730)): p.append((60+(x-60)*s,512+(y-512)*s))
        d.polygon(p,fill=c)
    return edge(im,12,K)
def zellige():
    im,d=new(); C=512
    for r,q,c in ((470,.76,GR),(420,.76,W),(380,.76,B),(250,.70,Y),(150,.6,R)): d.polygon(star(C,C,r,q,8),fill=c)
    d.ellipse((C-46,C-46,C+46,C+46),fill=W); return im
def dz(): im,d=new(); d.rounded_rectangle((60,260,964,764),110,fill=K); d.rounded_rectangle((90,290,934,734),86,outline=Y,width=18); text(d,'DZ',430,512,W); return im
def num(n,c):
    im,d=new(); d.ellipse((80,80,944,944),fill=K); d.ellipse((120,120,904,904),fill=W); text(d,n,540,512,c); return im
def chequer():
    im,d=new()
    for i in range(8):
        for j in range(4): x=60+i*113; y=290+j*113+18*math.sin(i*.9); d.rectangle((x,y,x+113,y+113),fill=K if (i+j)%2 else W)
    return im
def whsto():
    im,_=new(); l=Image.open(G+'tex/logo.png').convert('RGBA'); l=l.resize((940,int(940*l.height/l.width))); im.alpha_composite(l,(42,512-l.height//2)); return im
def wings():
    im,d=new(); 
    for s in (-1,1):
        for k in range(4): d.polygon([(512+s*70,440+k*52),(512+s*(460-k*70),300+k*86),(512+s*(420-k*70),370+k*86),(512+s*70,486+k*52)],fill=[R,O,Y,W][k])
    d.polygon(star(512,512,170),fill=Y); return edge(im,14,K)
L=[crescent(),fennec(),palm(),mountains(),wave(),bolt(),flames(),zellige(),dz(),num('31',R),num('16',B),num('25',GR),num('23',O),chequer(),whsto(),wings()]
for i,im in enumerate(L): out.alpha_composite(im.resize((236,236),Image.LANCZOS),(i%4*256+10,i//4*256+10))
out.save(G+'tex/stickers.png'); bg=Image.new('RGBA',out.size,(90,100,115,255)); bg.alpha_composite(out); bg.convert('RGB').resize((640,640)).save('/tmp/claude-0/s/467002195843/scratchpad/stk.jpg')
