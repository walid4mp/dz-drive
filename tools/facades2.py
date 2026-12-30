# district facades of the Oran expansion: layers 12..17 (own drawings, same helpers as facades.py)
src=open('/home/user/dz-tools/facades.py').read().split("t=T((238,226,204),1)")[0]; exec(src)
def brick(s,x0,y0,x1,y1): # hollow red bricks with grey joints
    s.R(x0,y0,x1,y1,(158,148,138)); k=0
    for y in range(int(y0),int(y1),26):
        for x in range(int(x0)-(34 if k%2 else 0),int(x1),68):
            v=s.r.uniform(.86,1.1); a,b=max(x,x0),min(x+64,x1)
            if b-a>4: s.R(a,y,b,min(y+22,y1),(186*v,98*v,68*v)); 
            for q in (7,14): 
                if b-a>4: s.d.line([a,y+q,b,y+q],fill=(int(166*v),int(84*v),int(58*v)),width=1)
        k+=1
def slab(s,y): s.R(0,y,S,y+30,(168,164,156)); s.sh((0,y+30,S,y+36),6,120)
t=T((180,110,82),51,.05)  # 12 self-built, bare brick inside a concrete frame
brick(t,0,0,S,S)
for i,j,x,y in cells():
    t.R(x,y,x+34,y+511,(172,168,160)); t.R(x+30,y,x+34,y+511,(140,136,130)) if i==0 else None
    if i==0: t.win(x+160,y+150,x+350,y+360,(222,222,218),bars=j==1); t.R(x+140,y+130,x+370,y+148,(176,172,164)); t.sill(x+150,x+360,y+366,(180,176,168))
    elif j==0:
        t.R(x+130,y+120,x+400,y+450,(196,190,178)); t.win(x+180,y+130,x+350,y+446,(120,74,40),mull=1); t.sh((x+80,y+452,x+450,y+480),10,150); t.R(x+70,y+446,x+460,y+476,(178,174,166)); t.rail(x+80,x+450,y+320,y+446,(44,48,54),20)
    else: t.R(x+170,y+160,x+340,y+350,(38,36,38)); t.R(x+150,y+140,x+360,y+158,(176,172,164)); [t.R(x+180,q,x+330,q+18,(150,144,134)) for q in range(y+260,y+340,26)]
slab(t,482); slab(t,994); t.dish(420,90); t.save(12)
t=T((236,214,178),57,.09)  # 13 self-built, plastered and painted
for i,j,x,y in cells():
    t.R(x,y+484,x+511,y+511,(214,150,96)); t.R(x,y+478,x+511,y+484,(246,238,222))
    if i==0:
        t.R(x+120,y+110,x+400,y+392,(248,240,224)); t.win(x+160,y+140,x+360,y+360,(236,236,232),bars=True); t.R(x+150,y+376,x+370,y+392,(214,150,96)); t.ac(x+410,y+210) if j else t.dish(x+60,y+120)
    else:
        t.R(x+36,y+60,x+476,y+478,(206,184,150)); t.d.pieslice([x+86,y+50,x+426,y+260],180,360,fill=(120,100,84)); t.R(x+86,y+154,x+426,y+470,(120,100,84)); t.win(x+170,y+160,x+342,y+470,(120,74,40),mull=1); t.sh((x+40,y+300,x+470,y+312),8,120)
        for q in range(x+44,x+470,30): t.R(q,y+330,q+14,y+470,(244,236,220)); 
        t.R(x+36,y+312,x+476,y+330,(248,242,228)); t.R(x+36,y+466,x+476,y+480,(248,242,228))
t.save(13)
t=T((238,238,236),61,.04)  # 14 new towers of the east: glazed balconies, coloured bands
for i,j,x,y in cells():
    c=(206,120,62) if (i+j)%2 else (70,96,122); t.R(x,y,x+60,y+511,c); t.sh((x+60,y+50,x+68,y+500),8,70)
    if i==0: t.win(x+130,y+110,x+440,y+400,(74,78,84),(60,96,122),2); t.sill(x+120,x+450,y+408,(214,214,212))
    else: t.R(x+60,y+50,x+511,y+470,(110,116,122)); t.win(x+90,y+90,x+490,y+440,(66,70,76),(52,84,108),2); t.R(x+60,y+320,x+511,y+470,(134,172,188)); t.d.line([x+60,y+320,x+511,y+320],fill=(240,240,240),width=10); [t.d.line([x+60+k*150,y+320,x+60+k*150,y+470],fill=(214,218,220),width=6) for k in range(4)]
    t.R(x+60,y+474,x+511,y+500,(250,250,248)); t.sh((x+60,y+500,x+511,y+504),6,120)
t.save(14)
t=T((248,246,240),67,.04)  # 15 coast villas: white walls, blue joinery, arches
for i,j,x,y in cells():
    if i==0:
        t.win(x+170,y+150,x+350,y+370,(46,112,170)); t.sill(x+160,x+360,y+380,(226,214,190))
        for a in(x+104,x+356): t.R(a,y+146,a+60,y+374,(46,112,170)); [t.d.line([a+6,q,a+54,q],fill=(30,84,136),width=4) for q in range(y+156,y+370,14)]
    else: 
        t.d.pieslice([x+90,y+60,x+420,y+330],180,360,fill=(150,160,168)); t.R(x+90,y+194,x+420,y+480,(150,160,168)); t.win(x+160,y+190,x+350,y+470,(46,112,170)); t.sh((x+60,y+330,x+450,y+338),8,110); t.R(x+60,y+326,x+450,y+342,(250,250,246)); [t.d.ellipse([q,y+344,q+22,y+470],fill=(250,250,246)) for q in range(x+66,x+440,36)]; t.R(x+60,y+464,x+450,y+480,(250,250,246))
    t.R(x,y+492,x+511,y+511,(224,206,176))
t.save(15)
t=T((222,206,180),71,.10)  # 16 ground floor: garage doors and house doors (no shop)
W=S//2
for row in range(2):
    for k in range(2):
        x=k*W; y=row*W; g=(row*2+k)
        c=[(70,104,74),(150,150,150),(104,60,40),(48,84,128)][g]
        if g in(0,1,3):
            t.sh((x+60,y+70,x+452,y+511),10,110); t.R(x+56,y+70,x+456,y+511,c)
            if g==1: [ (t.R(x+64,q,x+448,q+15,(168,172,176)),t.d.line([x+64,q+16,x+448,q+16],fill=(104,110,116),width=3)) for q in range(y+80,y+500,20)]
            else:
                for a in range(4): t.R(x+66+a*98,y+90,x+152+a*98,y+300,[v*1.18 for v in c]); t.R(x+66+a*98,y+320,x+152+a*98,y+500,[v*1.18 for v in c])
                t.d.line([x+256,y+72,x+256,y+511],fill=(20,24,26),width=6)
        else:
            t.R(x+70,y+90,x+230,y+511,(246,238,222)); t.R(x+86,y+106,x+214,y+511,c); t.R(x+100,y+130,x+200,y+270,[v*1.25 for v in c]); t.R(x+100,y+300,x+200,y+480,[v*1.25 for v in c]); t.win(x+300,y+160,x+440,y+330,(236,236,232),bars=True)
        t.R(x,y+470,x+(56 if g!=2 else 70),y+511,(150,140,128)); t.R(x+456,y+470,x+511,y+511,(150,140,128)); t.R(x,y,x+511,y+26,(178,174,166))
t.save(16)
t=T((176,172,164),75,.16)  # 17 roof terrace: grey screed, joints, stains
for q in range(140): x,y=t.r.randrange(S),t.r.randrange(S); v=t.r.randint(-26,20); r=t.r.randint(14,80); t.d.ellipse([x,y,x+r,y+r*.6],fill=(172+v,168+v,160+v))
t.im=t.im.filter(ImageFilter.GaussianBlur(7)); t.d=ImageDraw.Draw(t.im)
for q in range(0,S,256): t.d.line([0,q,S,q],fill=(150,146,138),width=4); t.d.line([q,0,q,S],fill=(150,146,138),width=4)
t.save(17)
p='/tmp/claude-0/s/467002195843/scratchpad/f2.jpg'; o=Image.new('RGB',(1536,1024)); [o.paste(Image.open(O%(12+i)).convert('RGB'),((i%3)*512,i//3*512)) for i in range(6)]; o.save(p)
