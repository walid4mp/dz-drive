# Heavy vehicles: tractors, rigid trucks, buses and trailers. Own geometry, no maker badges.
import sys,json,numpy as np
from carlib import *
import carlib
MAT.update(liner=(2,(.36,.36,.38,0)),fabric=(2,(.085,.09,.11,0)),seatb=(2,(.05,.10,.26,0)),seatr=(2,(.26,.04,.05,0)),seatl=(2,(.33,.21,.12,.1)),tyre=(2,(.020,.020,.021,.1)),alu=(2,(.56,.57,.59,.7)),dalu=(2,(.24,.25,.27,.7)),wood=(2,(.30,.19,.10,0)),yellow=(2,(.90,.62,.03,.3)),orange=(2,(.85,.28,.02,.3)),greyp=(2,(.30,.31,.33,.3)),floorm=(2,(.13,.13,.14,0)),deck=(2,(.20,.14,.09,0)),tank=(2,(.70,.71,.73,.7)),whitep=(2,(.78,.79,.80,.3)),dash=(2,(.050,.050,.056,.1)),dash2=(2,(.17,.17,.18,.1)))
rect=lambda a,b,c,d:[(a,c),(b,c),(b,d),(a,d)]
def sec(w,f,b,rf,rb,bow=0.,nf=6,ns=10): # half section, front centre -> rear centre
    q=[(x,f) for x in np.linspace(0,w-rf,nf)]
    q+=[(w-rf+rf*np.sin(a),f+rf-rf*np.cos(a)) for a in np.linspace(0,np.pi/2,8)[1:]]
    q+=[(w,z) for z in np.linspace(f+rf,b-rb,ns)[1:-1]]
    q+=[(w-rb+rb*np.cos(a),b-rb+rb*np.sin(a)) for a in np.linspace(0,np.pi/2,7)]
    q+=[(x,b) for x in np.linspace(w-rb,0,4)[1:]]; q=np.array(q); q[:,1]+=bow*(q[:,0]/w)**2*np.clip(1-(q[:,1]-f)/1.2,0,1); return q
def shell(rows,cap=True):
    """rows: (y,w,f,b,rf,rb,bow) from the bottom to the roof edge -> triangles of a closed loop"""
    P=[]
    for y,w,f,b,rf,rb,bow in rows:
        h=sec(w,f,b,rf,rb,bow); L=np.concatenate([h,(h*[-1,1])[::-1][1:]]); P.append(np.stack([L[:,0],np.full(len(L),y),L[:,1]],1))
    if cap: l=P[-1].copy(); m=(l[:,2].min()+l[:,2].max())/2; k=l.copy(); k[:,0]*=.5; k[:,1]+=.012; e=l.copy(); e[:,0]=0; e[:,1]+=.018; P+=[k,e]
    P=np.array(P); R,C=P.shape[:2]; q=gridq(R,C); n=normals_loop(P,q); V=np.zeros((R*C,K)); V[:,:3]=P.reshape(-1,3); V[:,3:6]=n; V[:,10]=1; T=V[q]; ar=np.linalg.norm(np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3]),axis=1); T=T[ar>1e-9]
    f=np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3]); ref=np.array([0,P[:,:,1].mean(),P[:,:,2].mean()])
    if (f*(T[:,:,:3].mean(1)-ref)).sum()<0: T=T[:,::-1].copy(); T[:,:,3:6]*=-1
    return T
def normals_loop(P,Q):
    pts=P.reshape(-1,3); key=np.unique(np.round(pts*1e5).astype(np.int64),axis=0,return_inverse=True)[1].ravel(); n=np.zeros((key.max()+1,3)); t=pts[Q]; f=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])
    for k in range(3): np.add.at(n,key[Q[:,k]],f)
    n=n[key]; return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
def flat(T): # face normals for crisp panels
    T=T.copy(); f=np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3]); f/=np.maximum(np.linalg.norm(f,axis=1,keepdims=True),1e-9); s=np.sign((f*T[:,:,3:6].mean(1)).sum(1,keepdims=True)); T[:,:,3:6]=(f*s)[:,None,:]; return T
PL={'f':(0,1,lambda T:T[:,:,5].mean(1)<-.45),'b':(0,1,lambda T:T[:,:,5].mean(1)>.45),'r':(2,1,lambda T:T[:,:,3].mean(1)>.45),'l':(2,1,lambda T:T[:,:,3].mean(1)<-.45),'t':(0,2,lambda T:T[:,:,4].mean(1)>.6)}
class Body:
    def __init__(s,T): s.T=T; s.P=Part(); s.doors={}
    def take(s,poly,pl):
        ca,cb,m=PL[pl]; I,s.T=poly_cut(s.T,poly,ca,cb,m); return I
    def panel(s,poly,pl,mat,dep=.01,frame=None,sub=(),r=0.,to=None):
        """window, lamp or grille: a piece of the skin pushed in, with a frame and smaller pieces inside"""
        to=to or s.P
        if pl in 'fb' and min(p[0] for p in poly)>1e-6: s._panel([(-x,y) for x,y in poly],pl,mat,dep,frame,[([(-x,y) for x,y in q[0]],)+tuple(q[1:]) for q in sub],r,to)
        s._panel(poly,pl,mat,dep,frame,sub,r,to)
    def _panel(s,poly,pl,mat,dep,frame,sub,r,to):
        if r: poly=rnd2(poly,r)
        if frame:
            g=s.take(grow(poly,frame[0]),pl); ca,cb,m=PL[pl]; I,ring=poly_cut(g,poly,ca,cb,m); to.add(ring,frame[1])
        else: I=s.take(poly,pl)
        cut_in(I,pl,mat,dep,sub,to)
    def seam(s,poly,pl,w=.008):
        g=s.take(grow(poly,w),pl); ca,cb,m=PL[pl]; I,ring=poly_cut(g,poly,ca,cb,m); s.P.add(ring,'matte'); return I
    def line(s,a,b,pl,w=.005): # a dark joint between two panels
        a,b=np.array(a),np.array(b); n=np.array([-(b-a)[1],(b-a)[0]])/np.linalg.norm(b-a)*w; I=s.take([a-n,b-n,b+n,a+n],pl); s.P.add(I,'matte')
    def band(s,y0,y1,mat,z0=-99,z1=99,sides='rlfb'):
        for q in sides: s.P.add(s.take(rect(z0,z1,y0,y1) if q in 'rl' else rect(-9,9,y0,y1),q),mat)
    def lining(s,floor,mat='liner',d=.045,back=None):
        T=s.T; I,_=cut(T,lambda t:t[:,:,1]-floor); I=I[:,::-1].copy(); I[:,:,:3]-=I[:,:,3:6]*d; I[:,:,3:6]*=-1; return I
def cut_in(I,pl,mat,dep,sub,to):
    if len(I)==0: return
    J,W=inset(I,dep); to.add(W,'satin' if mat!='paint' else 'paint'); ca,cb,m=PL[pl]
    for q in sub: C,J=poly_cut(J,q[0],ca,cb,m); D=C.copy(); D[:,:,:3]+=D[:,:,3:6]*(q[2] if len(q)>2 else 0.); to.add(D,q[1])
    to.add(J,mat)
def rnd2(poly,r,n=4):
    P=np.asarray(poly,float); o=[]
    for i in range(len(P)):
        a,b,c=P[i-1],P[i],P[(i+1)%len(P)]; la,lc=np.linalg.norm(a-b),np.linalg.norm(c-b); ra,rc=min(r,la*.45),min(r,lc*.45); p=b+(a-b)/la*ra;q=b+(c-b)/lc*rc
        for t in np.linspace(0,1,n): o.append((1-t)**2*p+2*t*(1-t)*b+t*t*q)
    return [tuple(x) for x in o]
def M2(P,f): # add for both sides
    for s in(-1,1): f(s)
def seat(P,x,y,z,mat='fabric',w=.46,h=.70,arm=False,base=True,rec=.18):
    c,s=np.cos(rec),np.sin(rec); R=[[1,0,0],[0,c,-s],[0,s,c]]
    P.box((x,y+.03,z),(w/2,.065,.23),mat,bev=.3); P.box((x,y+.05+h*.45,z+.27+h*.45*s),(w/2,h*.47,.055),mat,R=R,bev=.3); P.box((x,y+.06+h*1.02,z+.30+h*.95*s),(w*.27,.085,.045),mat,R=R,bev=.3)
    if base: P.lite((x,y-.16,z+.02),(w*.30,.14,.18),'satin')
    if arm: P.box((x+w*.56,y+.22,z+.05),(.03,.03,.19),'satin')
def bseat(P,x,y,z,mat): # light passenger seat
    P.lite((x,y+.02,z),(.215,.05,.21),mat); c,s=np.cos(.16),np.sin(.16); R=[[1,0,0],[0,c,-s],[0,s,c]]; P.lite((x,y+.39,z+.27),(.215,.36,.045),mat,R=R); P.lite((x,y+.79,z+.335),(.13,.065,.04),'fabric',R=R); P.lite((x,y-.20,z+.02),(.03,.17,.14),'dalu')
def wheelm(name,style,dual,bus=False):
    """truck wheel, unit radius, x outwards, width in metres/R scaled by the game"""
    P=Part(); w=.30; o=[(-w,.60),(-w,.93),(-w*.86,.985),(-w*.5,1.0),(w*.5,1.0),(w*.86,.985),(w,.93),(w,.60)]
    offs=[0] if not dual else [0,-.68]
    for d in offs:
        P.lathe([(a+d,b) for a,b in o],'tyre',seg=28)
        for g in(-.16,0,.16): P.lathe([(d+g-.018,1.003),(d+g,1.004),(d+g+.018,1.003)],'matte',seg=28)
    m=['alu','dalu','whitep','chrome'][style]
    if not dual: # steer rim: dish bulging out
        P.lathe([(w*.98,.62),(w*.80,.585),(w*.55,.56),(w*.50,.50),(w*.78,.40),(w*.86,.30),(w*.86,.17)],m,seg=28,way=(1,0,0)); P.lathe([(w*.86,.18),(w*1.15,.17),(w*1.22,.12),(w*1.24,.001)],'satin' if style!=3 else 'chrome',seg=18,way=(1,0,0)); hx=w*.88; hr=.30
    else: # drive rim: deep dish
        P.lathe([(w*.98,.62),(w*.75,.585),(w*.2,.57),(-w*.55,.55),(-w*.70,.46),(-w*.66,.33)],m,seg=28,way=(1,0,0)); P.lathe([(-w*.66,.34),(w*.25,.30),(w*.45,.27),(w*.5,.20),(w*.52,.001)],'dalu',seg=18,way=(1,0,0)); hx=-w*.60; hr=.40
    for k in range(10): a=2*np.pi*k/10; P.tube([(hx-.02,hr*np.cos(a),hr*np.sin(a)),(hx+.06,hr*np.cos(a),hr*np.sin(a))],.028,'chrome' if style!=1 else 'steel',seg=6)
    if not dual and style in(0,3):
        for k in range(10): a=2*np.pi*(k+.5)/10; P.tube([(w*.60,.475*np.cos(a),.475*np.sin(a)),(w*.63,.475*np.cos(a),.475*np.sin(a))],.045,'matte',seg=8)
    P.write(name)
def arch(P,x,z,y,R,w,mat='matte',a0=-.15,a1=np.pi+.15): # half ring mudguard over a wheel at (z,y)
    a=np.linspace(a0,a1,15); g=[]
    for r in(R,R+.02): g.append([[(x-w,y+r*np.sin(t),z+r*np.cos(t)),(x+w,y+r*np.sin(t),z+r*np.cos(t))] for t in a])
    P.grid(g[1],mat,both=True); P.grid([[(x+w,y+R*np.sin(t),z+R*np.cos(t)),(x+w,y+(R-.05)*np.sin(t),z+(R-.05)*np.cos(t))] for t in a],mat,both=True)
def mirrors(P,x0,z,y,h=.62,dx=.20,mat='satin',low=True):
    m=[]
    for s in(-1,1):
        P.tube([(s*(x0-.02),y+h*.42,z),(s*(x0+dx*.7),y+h*.46,z-.05)],.022,mat); P.tube([(s*(x0-.02),y-h*.30,z),(s*(x0+dx*.7),y-h*.30,z-.05)],.022,mat)
        P.box((s*(x0+dx),y+.06,z-.04),(.115,h*.5,.065),mat,bev=.5); m.append([round(s*(x0+dx),3),round(y+.12,3),round(z+.030,3),.20,round(h*.60,3)])
        P.grid([[(s*(x0+dx)-.10,y+.12-h*.30,z+.028),(s*(x0+dx)+.10,y+.12-h*.30,z+.028)],[(s*(x0+dx)-.10,y+.12+h*.30,z+.028),(s*(x0+dx)+.10,y+.12+h*.30,z+.028)]],'chrome',way=(0,0,1))
        if low: P.grid([[(s*(x0+dx)-.09,y-.24,z+.028),(s*(x0+dx)+.09,y-.24,z+.028)],[(s*(x0+dx)-.09,y-.10,z+.028),(s*(x0+dx)+.09,y-.10,z+.028)]],'chrome',way=(0,0,1))
    return m
def wipers(P,y,z,xs=(-.75,.0)):
    for x in xs: P.tube([(x,y,z),(x+.60,y+.10,z+.004)],.012,'matte',seg=5); P.tube([(x+.10,y+.045,z-.012),(x+.78,y+.155,z-.006)],.009,'matte',seg=5)
rx=lambda a:np.array([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]])
def dashboard(P,w,y,z,xd,sc=1.): # wrap-around dash: shelf, driver hood, centre console. y: top, z: windscreen foot
    prof=[(z,y-.03),(z+.20,y),(z+.36,y+.015),(z+.44,y-.02),(z+.47,y-.12),(z+.40,y-.34),(z+.18,y-.62),(z+.10,y-.80)]
    xs=np.linspace(-w,w,29); g=[]
    for i,(pz,py) in enumerate(prof):
        r=[]
        for x in xs:
            hump=np.exp(-((x-xd)/.33)**6); bend=.13*np.clip((x-xd-.34)/.45,0,1)*np.clip((xd+1.35-x)/.3,0,1); r.append((x,py+.065*hump*(i in(2,3)),pz+(bend if 2<=i<=5 else 0)+(.02*hump if i==3 else 0)))
        g.append(r)
    P.box((xd,y+.10,z+.40),(.21,.085,.05),'dash2',R=rx(-.62),bev=.3); P.box((xd+.50,y+.10,z+.43),(.165,.100,.022),'dash2',R=np.array([[np.cos(.35),0,-np.sin(.35)],[0,1,0],[np.sin(.35),0,np.cos(.35)]])@rx(-.45),bev=.2)
    P.grid(g,'dash',way=(0,1,1)); P.box((xd+.62,y-.30,z+.50),(.17,.20,.05),'dash2',R=[[np.cos(.25),0,-np.sin(.25)],[0,1,0],[np.sin(.25),0,np.cos(.25)]],bev=.2)
    for i in range(3):
        for j in range(4): P.lite((xd+.50+j*.08,y-.40+i*.055,z+.565-j*.018),(.027,.017,.008),'satin')
    for k in(-.55,-.30,.28,.95,1.25):
        if abs(xd+k)<w-.1: P.lite((xd+k,y-.075,z+.475+(.10 if k>.5 else 0)),(.075,.030,.006),'matte')
def common(S): return S
SP={}
# ---------------------------------------------------------------- tractors and cab-over trucks
def cab(id,S):
    hl=S['L']/2; W=S.get('cw',S['W'])/2; H=S['H']; R=S['R']; zf=S['ax'][0][0]; zb=-hl+S['cl']; y0=S.get('y0',.34); fl=S['fl']; f=curve([(y,-hl+d) for y,d in S['f']]); top=S.get('rt',.34); rf=S.get('rf',.26); tw=S.get('tw',.04)
    ys=sorted(set(list(np.linspace(y0,H-top,24))+[H-top+top*np.sin(a) for a in np.linspace(0,np.pi/2,8)])); rows=[]
    for y in ys:
        q=max(0,(y-(H-top))/top); d=1-np.sqrt(max(0,1-q*q)); w=W-tw*np.clip((y-fl-.5)/(H-fl-.5),0,1)**1.5-(top*S.get('rs',.62))*d; zz=float(f(y))+top*S.get('rq',1.0)*d*0
        rows.append((y,w,zz,zb-top*.35*d,min(rf,w*.6),.10,S.get('bow',.07)))
    B=Body(shell(rows)); P=B.P; IN=Part(); wy=S['ws']; xw=W-S.get('wx',.10)
    # wheel arch and everything below the cab floor behind it
    a=np.linspace(np.pi*.98,np.pi*.02,16); r=R+.12; ar=[(zf+r*np.cos(t),R+r*np.sin(t)) for t in a]; ar=[(ar[0][0],.1)]+ar+[(zb+.3,S.get('skirt',R+.45)),(zb+.3,.1)]
    for s in 'rl': B.take(ar,s)
    B.take(rect(-2,2,.1,S.get('skirt',R+.45)),'b')
    # windscreen, side windows inside the doors
    ws=[(-xw+.05,wy[0]),(xw-.05,wy[0]),(xw,wy[0]+.10),(xw-.03,wy[1]),(-xw+.03,wy[1]),(-xw,wy[0]+.10)]; B.panel(ws,'f','glass',.012,(.030,'gloss'),r=.06)
    d0,d1=-hl+S['dz'][0],-hl+S['dz'][1]; dy0,dy1=S['dy']; dp=[(d0,dy0),(d1,dy0),(d1,dy1),(d0+S.get('dq',.10),dy1),(d0,dy1-.55)]
    v0=S['sw0']; wp=[(d0+.09,v0+S.get('drop0',.0)),(d0+.42,v0-S.get('drop1',.12)),(d1-.09,v0-S.get('drop1',.12)),(d1-.09,dy1-.09),(d0+S.get('dq',.10)+.07,dy1-.09)]
    if S.get('rw'): # small window behind the door
        for s in 'rl': B.panel(rect(d1+.14,zb-.18,v0+.12,dy1-.12),s,'glass',.008,(.02,'gloss'),r=.08)
    for s in 'lr':
        D=Body(B.seam(rnd2(dp,.05),s)); D.P=Part(); D.panel(wp,s,'glass',.010,(.022,'gloss'),r=.05); D.lin=D.lining(0,'liner',.05); sx=-1 if s=='l' else 1; x=sx*W
        e,wl=inset(D.T,.05); D.P.add(wl,'satin'); D.P.add(D.T,'paint'); D.P.box((x+sx*.012,dy0+.32 if S.get('hlow') else v0-.24,d1-.17),(.016,.020,.085),'satin',bev=.4); D.P.box((x-sx*.085,v0-.30,(d0+d1)/2+.05),(.030,.035,.24),'dash2',bev=.3); D.P.box((x-sx*.075,dy0+.22,(d0+d1)/2),(.028,.13,.32),'dash',bev=.3); D.P.add(D.lin,'liner'); D.hinge=(x,0,d0); B.doors['0' if s=='l' else '1']=D
    lin=B.lining(fl-.05); IN.add(lin,'liner')
    hz=float(f(H-top*.55-.18))+S.get('bow',.07)+.34
    if S['cl']>1.9: # lower corner in dark plastic with two steps, joint lines, side lamps, collar behind the door
        for s in 'lr':
            B.panel([(-hl+.27,.42),(zf-R-.20,.42),(zf-R-.12,1.06),(-hl+.27,1.06)],s,'satin',.03,(.012,'satin'),[(rect(-hl+.33,zf-R-.22,y,y+.035),'alu',.02) for y in(.50,.80)],r=.03)
            B.line((d1+.10,1.0),(d1+.10,H-top),s); B.line((-hl+.30,dy1+.06),(zb-.02,dy1+.06),s); B.panel(rect(d1+.16,zb-.10,1.10,1.62),s,'paint',.006,(.006,'matte'),r=.06); B.panel(rect(d1+.22,d1+.34,1.74,1.79),s,'amber',.004)
        B.line((-W+.12,wy[1]+.10),(W-.12,wy[1]+.10),'f'); B.line((-W+.10,1.80),(W-.10,1.80),'f'); B.line((-W+.10,.90),(W-.10,.90),'f')
        for x in(-.75,-.25,.25,.75): B.panel(rect(x-.05,x+.05,H-top-.10,H-top-.065),'f','drl',.004,(.008,'matte'))
        B.panel(rect(-.62,.62,wy[1]+.16,wy[1]+.42),'f','paint',.004,(.006,'matte'),r=.05)
    else: B.line((-W+.06,.60),(W-.06,.60),'f') 
    S['front'](B,S,hl,W) # maker-like face: grille, lamps, bumper
    P.add(B.T,'paint')
    # floor, engine tunnel, bunk, back wall shelf
    IN.lite((0,fl-.04,(-hl+.16+zb)/2),(W-.06,.04,(zb+hl-.16)/2),'floorm'); xd=-S.get('xd',.62); sh=S.get('sh',.52); zs=-hl+S.get('sz',1.32); IN.box((0,fl+.10,-hl+.95),(.30,.10,.55),'floorm',bev=.2)
    if S['cl']>1.9: IN.box((0,fl+.42,zb-.36),(W-.10,.42,.30),'dash2',bev=.1); IN.box((0,fl+.90,zb-.38),(W-.12,.075,.34),'seatb' if S.get('blue',1) else 'fabric',bev=.4); IN.box((0,H-.62,zb-.30),(W-.16,.05,.24),'dash2',bev=.3)
    seat(IN,xd,fl+sh,zs,'fabric',.52,.74,True); seat(IN,-xd,fl+sh,zs,'fabric',.52,.74,False)
    IN.box((xd,fl+.20,zs+.02),(.17,.12,.17),'satin',bev=.3); IN.box((-xd,fl+.20,zs+.02),(.17,.12,.17),'satin',bev=.3)
    dy=wy[0]-.03; zd=float(f(wy[0]))+.10; dashboard(IN,W-.10,dy,zd,xd); IN.box((0,H-top*.55-.18,hz),(W-.18,.11,.20),'dash2',bev=.2); M2(IN,lambda s:IN.box((s*.55,wy[1]+.035,float(f(wy[1]))+.16+S.get('bow',.07)*.4),(.32,.012,.085),'dash2',bev=.3))
    for k in range(3): IN.lite((xd-.12+k*.12,fl+.16,zd+.40-(.03 if k==2 else 0)),(.04,.075,.012),'steel',R=[[1,0,0],[0,.8,.6],[0,-.6,.8]])
    IN.tube([(xd,dy-.62,zd+.35),(xd,dy-.03,zd+.62)],.040,'dash'); IN.box((xd+.36,fl+.62,zs-.12),(.045,.07,.10),'dash2',bev=.3); IN.tube([(xd+.36,fl+.66,zs-.12),(xd+.36,fl+.83,zs-.16)],.012,'steel',seg=6); IN.box((xd+.36,fl+.87,zs-.165),(.026,.035,.026),'satin',bev=.5)
    mir=mirrors(P,W,-hl+S.get('mz',.34),S.get('my',wy[0]+.42),S.get('mh',.66),mat=S.get('mm','satin')); wipers(P,wy[0]+.015,float(f(wy[0]))-.012)
    if S.get('visor',1): # sun visor above the windscreen
        yv=wy[1]+.05; zz=float(f(yv)); g=[[(x,yv+.10,zz+.02+S.get('bow',.07)*(x/W)**2*1.0) for x in np.linspace(-xw,xw,15)],[(x,yv-.05,zz-.20+.30*abs(x/W)**3) for x in np.linspace(-xw,xw,15)],[(x,yv-.075,zz-.195+.30*abs(x/W)**3) for x in np.linspace(-xw,xw,15)]]; P.grid(g,S.get('vm','gloss'),both=True)
    spec=dict(L=S['L'],W=S['W'],H=H,R=R,zf=zf,zr=S['ax'][-1][0],heavy=1,ax=S['ax'],pf=[S.get('py',.62),round(-hl+S.get('pzf',-.012),3)],px=0.,floor=fl,seats=[[xd,round(fl+sh-.42,3),round(zs+.04,3)],[-xd,round(fl+sh-.42,3),round(zs+.04,3)]],sw=[xd,round(dy+.075,3),round(zd+.66,3),-.62,.225],gq=[[round(xd,3),round(dy+.146,3),round(zd+.437,3),.36,.15,-.62,0.],[round(xd+.488,3),round(dy+.112,3),round(zd+.456,3),.30,.17,-.45,-.35]],mir=mir,drs=[[round(D.hinge[0],3),round(D.hinge[2],3),-1 if k=='0' else 1,1.15] for k,D in sorted(B.doors.items())],cabz=round(zb,3),step=round(fl,3),
      belt=round(v0,3),d1=round(d0,3),d2=round(d1,3),d3=9.,hood=-9.,boot=9.)
    return B,P,IN,spec
def bumper_steps(P,S,hl,W): # three steps behind the bumper
    z=-hl+.46; 
    for i in range(2): M2(P,lambda s:P.box((s*(W-.10),.46+i*.34,z+.12),(.10,.018,.17),'alu',bev=.3))
def chassis(P,S,hl,W,zb,tanks=True,fifth=True):
    R=S['R']; y=R+.36; zr=[a[0] for a in S['ax'] if a[1]==0]; M2(P,lambda s:P.lite((s*.42,y,(zb-.9+hl-.05)/2),(.045,.13,(hl-.05-zb+.9)/2),'matte')); P.lite((0,y,hl-.10),(.42,.10,.05),'matte')
    P.box((0,R+.05,(S['ax'][0][0]+.75)),(.34,.32,.60),'dalu',bev=.2) # gearbox
    P.tube([(0,R+.08,S['ax'][0][0]+1.2),(0,R+.02,zr[0])],.06,'steel')
    for z in[a[0] for a in S['ax']]: P.tube([(-W+.30,R,z),(W-.30,R,z)],.075,'matte'); 
    for z in zr: P.lathe([(-.20,.02),(-.16,.17),(0,.21),(.16,.17),(.20,.02)],'matte',c=(0,R,z),seg=16)
    if tanks:
        a,b=S['ax'][0][0]+R+.24,zr[0]-R-.22; m=(a+b)/2; h=(b-a)/2
        P.box((-W+.31,.72,m),(.29,.29,h),S.get('tm','alu'),bev=.35); P.box((W-.31,.72,m+h*.40),(.29,.29,h*.56),S.get('tm','alu'),bev=.35); P.box((W-.31,.74,a+h*.36),(.27,.27,h*.30),'dalu',bev=.2)
        M2(P,lambda s:[P.box((s*(W-.31),.72,m+k*h*.55),(.300,.300,.025),'steel',bev=.35) for k in(-1,1)]); P.tube([(-W+.05,1.0,a+.25),(-W+.05,1.06,a+.25)],.05,'satin',seg=10)
        if S.get('skirts',1): M2(P,lambda s:P.box((s*(W-.012),.66,m),(.014,.30,h+.05),'paint',bev=.4))
    if fifth:
        zh=S['hitch']; P.lite((0,y+.17,zh),(.46,.03,.45),'matte'); P.lathe([(0,.001),(0,.44),(.045,.46),(.055,.44)],'steel',c=(0,y+.20,zh),axis='y',seg=24,way=(0,1,0)); P.lite((0,y+.262,zh+.32),(.05,.006,.16),'matte')
        for k,m in enumerate(('red','yellow','satin')): P.tube([(-.22+k*.22,1.62,zb+.03),(-.22+k*.22,1.35,zb+.22),(-.18+k*.18,1.20,zb+.42),(-.12+k*.12,1.28,zb+.62)],.016,m,seg=6,sub=9)
        P.lite((0,y+.15,zb+.35),(.55,.012,.30),'alu')
def rear_lights(P,W,z,y,sep=.36):
    M2(P,lambda s:(P.box((s*(W-sep),y,z),(.23,.075,.035),'satin',bev=.3),P.lite((s*(W-sep+.12),y,z+.036),(.09,.055,.004),'tail'),P.lite((s*(W-sep-.02),y,z+.036),(.042,.055,.004),'amber' ),P.lite((s*(W-sep-.13),y,z+.036),(.05,.055,.004),'tailb')))
def tractor(id,S):
    hl=S['L']/2; W=S['W']/2; B,P,IN,sp=cab(id,S); zb=sp['cabz']; chassis(P,S,hl,W,zb); bumper_steps(P,S,hl,W)
    arch_x=W-.16; M2(P,lambda s:arch(P,s*arch_x,S['ax'][0][0],S['R'],S['R']+.10,.15))
    for a in S['ax']:
        if a[1]==0: M2(P,lambda s:arch(P,s*(W-.31),a[0],S['R'],S['R']+.11,.30,'matte',.25,np.pi-.25))
    rear_lights(P,W,hl-.02,S['R']+.24)
    if S.get('defl',1): # roof deflector and side fins close the gap to the trailer
        M2(P,lambda s:P.grid([[(s*(W-.03),1.25,zb-.03),(s*(W-.03),S['H']-.35,zb-.03)],[(s*(W-.05),1.25,zb+.40),(s*(W-.07),S['H']-.42,zb+.34)]],'paint',both=True))
    if S.get('stack'): M2(P,lambda s:P.tube([(s*(W-.32),1.3,zb+.16),(s*(W-.32),S['H']-.1,zb+.16),(s*(W-.32),S['H']+.12,zb+.24)],.07,'chrome',seg=14))
    sp.update(hitch=S['hitch'],hy=round(S['R']+.60,3),pr=[round(S['R']+.42,3),round(hl-.04,3)],kind='tractor',exh=[W-.3,.5,zb+.3]); finish(id,B,P,IN,sp)
def finish(id,B,P,IN,sp):
    F=Part(); F.L=list(P.L)
    for k,D in B.doors.items(): F.L+=[q for q in D.P.L if q[1]!='liner']
    n=[F.write('car_'+id),P.write('op_'+id),IN.write('in_'+id)]
    for k,D in B.doors.items(): D.P.write('dr_%s_%s'%(id,k),D.hinge)
    SP[id]=json.loads(json.dumps(sp,default=float)); print(id,[sum(q) for q in n],len(B.doors),'doors')
# faces -----------------------------------------------------------------
def slat(x0,x1,y0,y1,n,m='satin',t=.016): return [(rect(-x1,x1,y0+(y1-y0)*(i+.5)/n-t,y0+(y1-y0)*(i+.5)/n+t),m,.018) for i in range(n)]
def lampset(c,drl): return [(c,'drl')]+drl
def f_actros(B,S,hl,W): # wide trapezoid grille with bright louvres, low swept lamps
    B.panel([(-.86,.96),(.86,.96),(1.00,1.72),(-1.00,1.72)],'f','mesh',.05,(.028,'chrome'),slat(0,.90,1.00,1.68,4,'alu',.022)+[(circ(0,1.36,.13,24),'gloss',.03),(circ(0,1.36,.085,24),'alu',.036)],r=.06)
    B.panel(rect(-.80,.80,.42,.80),'f','mesh',.05,(.02,'gloss'),r=.05); B.panel([(.76,.60),(1.12,.66),(1.16,.86),(1.02,.88),(.76,.78)],'f','gloss',.03,(.012,'satin'),[([(.78,.745),(1.0,.835),(1.13,.835),(1.13,.855),(.99,.855),(.78,.765)],'drl'),(circ(.86,.685,.045),'head'),(circ(1.0,.735,.045),'head'),(rect(1.08,1.14,.70,.80),'amber')],r=.02); B.panel(rect(.84,1.04,.42,.50),'f','gloss',.02,None,[(circ(.94,.46,.032),'head')],r=.02)
def f_fh(B,S,hl,W): # tall narrow grille with diagonal bar, vertical V lamps
    B.panel([(-.74,.92),(.74,.92),(.80,1.74),(-.80,1.74)],'f','mesh',.05,(.026,'satin'),[([(-.74,.96),(-.66,.96),(.76,1.70),(.68,1.70)],'chrome',.03),(circ(0,1.33,.115,24),'gloss',.032),(circ(0,1.33,.08,24),'steel',.038)]+slat(0,.70,.94,1.72,7,'gloss',.012),r=.05)
    B.panel(rect(-.78,.78,.42,.80),'f','mesh',.05,(.02,'satin'),slat(0,.74,.44,.78,2,'satin',.02),r=.05); B.panel([(.84,.62),(1.12,.70),(1.18,1.18),(1.10,1.20),(.98,.90),(.84,.84)],'f','gloss',.03,(.012,'satin'),[([(.86,.80),(1.0,.865),(1.12,1.15),(1.14,1.15),(1.03,.845),(.88,.775)],'drl'),(circ(.92,.70,.046),'head'),(circ(1.05,.755,.044),'head'),(rect(1.10,1.15,.86,1.02),'amber')],r=.02); B.panel(rect(.86,1.06,.42,.50),'f','gloss',.02,None,[(circ(.96,.46,.032),'head')],r=.02)
def f_scania(B,S,hl,W): # stacked wide slots, lamps with angry brow
    for i,(a,b,x) in enumerate(((1.56,1.72,1.02),(1.32,1.50,.98),(1.08,1.26,.94))): B.panel([(-x+.05,a),(x-.05,a),(x,b),(-x,b)],'f','mesh',.05,(.016,'gloss' if i else 'chrome'),r=.03)
    B.panel(rect(-.74,.74,.42,.92),'f','mesh',.05,(.02,'satin'),slat(0,.72,.44,.90,3,'satin',.02),r=.05); B.panel([(.80,.64),(1.10,.70),(1.18,.96),(.96,.94),(.80,.86)],'f','gloss',.03,(.012,'satin'),[([(.82,.845),(.97,.915),(1.15,.935),(1.15,.955),(.95,.935),(.82,.865)],'drl'),(circ(.89,.735,.050),'head'),(circ(1.03,.785,.046),'head'),(rect(1.09,1.15,.80,.90),'amber')],r=.02); B.panel(rect(.84,1.06,.42,.50),'f','gloss',.02,None,[(circ(.95,.46,.032),'head')],r=.02)
def f_tgx(B,S,hl,W): # dark mask with one bright arch
    B.panel([(-.98,.92),(.98,.92),(1.04,1.40),(.90,1.74),(-.90,1.74),(-1.04,1.40)],'f','gloss',.02,None,[([(-.88,.96),(.88,.96),(.94,1.38),(.82,1.58),(-.82,1.58),(-.94,1.38)],'mesh',-.02),(rect(-.90,.90,1.62,1.655),'chrome',.01)]+slat(0,.84,1.0,1.5,4,'satin',.014),r=.06)
    B.panel(rect(-.76,.76,.42,.80),'f','mesh',.05,(.02,'satin'),r=.05); B.panel([(.80,.60),(1.10,.64),(1.17,.84),(1.08,.88),(.80,.80)],'f','gloss',.03,(.012,'satin'),[([(.82,.625),(1.08,.665),(1.14,.83),(1.12,.835),(1.07,.685),(.82,.645)],'drl'),(circ(.89,.725,.046),'head'),(circ(1.01,.745,.044),'head'),(rect(.84,1.04,.80,.82),'amber')],r=.02); B.panel(rect(.86,1.06,.42,.50),'f','gloss',.02,None,[(circ(.96,.46,.032),'head')],r=.02)
def f_xf(B,S,hl,W): # full-width grille, chrome under the windscreen
    B.panel([(-.96,1.02),(.96,1.02),(1.00,1.70),(-1.00,1.70)],'f','mesh',.05,(.030,'satin'),[(rect(-.98,.98,1.60,1.67),'chrome',.03)]+slat(0,.94,1.04,1.56,5,'alu',.012),r=.10)
    B.panel(rect(-.84,.84,.42,.88),'f','mesh',.05,(.02,'gloss'),slat(0,.80,.44,.86,2,'gloss',.03),r=.06); B.panel([(.88,.60),(1.12,.64),(1.18,.92),(.88,.90)],'f','gloss',.03,(.012,'satin'),[([(.90,.86),(1.14,.885),(1.10,.665),(1.12,.665),(1.165,.905),(.90,.88)],'drl'),(circ(.955,.74,.046),'head'),(circ(1.06,.775,.036),'head'),(rect(.92,1.06,.625,.65),'amber')],r=.02)
def f_trt(B,S,hl,W): # sharp nose, body-colour with slim slots, C lamps
    B.panel([(-.64,1.00),(.64,1.00),(.92,1.70),(-.92,1.70)],'f','mesh',.05,(.020,'gloss'),[(rect(-.90,.90,1.44,1.50),'chrome',.03)]+slat(0,.72,1.04,1.40,3,'satin',.014),r=.05)
    B.panel(rect(-.70,.70,.42,.84),'f','mesh',.05,(.02,'satin'),r=.06); B.panel([(.80,.70),(1.10,.80),(1.18,1.16),(1.02,1.12),(.80,.92)],'f','gloss',.03,(.012,'satin'),[([(.82,.90),(1.03,1.09),(1.15,1.13),(1.09,.82),(1.075,.82),(1.12,1.10),(1.04,1.07),(.82,.875)],'drl'),(circ(.90,.82,.046),'head'),(circ(1.02,.90,.046),'head'),(rect(.86,.98,.735,.76),'amber')],r=.02); B.panel(rect(.80,1.00,.44,.52),'f','gloss',.02,None,[(circ(.90,.48,.032),'head')],r=.02)
def f_sway(B,S,hl,W): # big single hexagon grille
    B.panel([(-.80,.90),(.80,.90),(.98,1.28),(.90,1.70),(-.90,1.70),(-.98,1.28)],'f','mesh',.05,(.030,'gloss'),[(rect(-.92,.92,1.26,1.33),'chrome',.03)]+slat(0,.80,.94,1.22,3,'satin',.014)+slat(0,.84,1.38,1.66,3,'satin',.014),r=.05)
    B.panel(rect(-.78,.78,.42,.78),'f','mesh',.05,(.02,'satin'),r=.05); B.panel([(.88,.62),(1.12,.70),(1.18,1.04),(1.04,1.02),(.88,.80)],'f','gloss',.03,(.012,'satin'),[([(.90,.79),(1.05,.995),(1.16,1.015),(1.16,1.03),(1.03,1.015),(.89,.805)],'drl'),(circ(.95,.71,.044),'head'),(circ(1.06,.80,.048),'head'),(rect(1.10,1.14,.86,.97),'amber')],r=.02)
def f_small(B,S,hl,W): # light Japanese-style cab
    k=S.get('gk',0); B.panel([(-.62,.80),(.62,.80),(.70,.80+.24),(-.70,.80+.24)],'f','mesh',.03,(.018,'chrome' if k else 'satin'),slat(0,.60,.82,1.02,2,'alu' if k else 'satin',.012),r=.03); w=S['cw']/2
    B.panel(rect(-.55,.55,.38,.52),'f','mesh',.03,None,r=.03); B.panel([(w-.30,.62),(w-.10,.62),(w-.07,.94),(w-.30,.90)],'f','gloss',.02,(.010,'satin'),[(circ(w-.20,.80,.065),'head'),(rect(w-.27,w-.12,.65,.70),'amber'),(rect(w-.28,w-.10,.875,.89),'drl')],r=.03)
A2=lambda hl:[[-hl+1.40,1,0],[-hl+5.10,0,1]]
A3=lambda hl:[[-hl+1.40,1,0],[-hl+4.70,0,1],[-hl+6.05,0,1]]
def tr(L,H,front,ax=None,**k):
    hl=L/2; d=dict(L=L,W=2.50,H=H,R=.505,cl=2.32,fl=1.34,ws=(1.88,2.84),dz=(.26,1.46),dy=(1.14,2.98),sw0=2.02,f=[(.34,.06),(.8,.0),(1.8,.02),(2.9,.17),(3.4,.42),(4.1,.90)],front=front,ax=(ax or A2)(hl)); d['hitch']=round((d['ax'][-1][0]+(d['ax'][1][0]))/2-.35,3); d.update(k); return d
N={}
N['actros']=tr(6.00,3.86,f_actros,rt=.42,rf=.30,bow=.10,visor=0,mz=.30,drop1=.16)
N['fh']=tr(6.75,3.94,f_fh,ax=A3,rt=.30,rf=.24,bow=.08,f=[(.34,.08),(.8,.0),(1.8,.05),(2.9,.26),(3.4,.50),(4.1,.86)],drop1=.18,tm='alu')
N['scania']=tr(6.05,3.98,f_scania,rt=.26,rf=.20,bow=.05,rs=.45,f=[(.34,.04),(.8,.0),(1.8,.01),(2.9,.10),(3.4,.24),(4.1,.56)],vm='satin',drop1=.10,rw=0,stack=0)
N['tgx']=tr(5.95,3.80,f_tgx,rt=.36,rf=.26,bow=.09,drop1=.14,vm='gloss',f=[(.34,.06),(.8,.0),(1.8,.03),(2.9,.20),(3.4,.46),(4.1,.98)])
N['xf']=tr(6.10,3.90,f_xf,rt=.22,rf=.18,bow=.04,rs=.50,f=[(.34,.03),(.8,.0),(1.8,.0),(2.9,.08),(3.4,.18),(4.1,.42)],drop1=.08,blue=0)
N['trt']=tr(5.98,3.82,f_trt,rt=.30,rf=.30,bow=.14,tw=.12,f=[(.34,.10),(.8,.02),(1.8,.0),(2.9,.30),(3.4,.56),(4.1,1.0)],drop1=.20,mm='paint')
N['sway']=tr(6.02,3.84,f_sway,rt=.34,rf=.24,bow=.07,f=[(.34,.04),(.8,.0),(1.8,.02),(2.9,.15),(3.4,.36),(4.1,.76)],drop1=.12)
# ---------------------------------------------------------------- rigid trucks with a body
def boxbody(P,D,W,z0,z1,y0,y1,mat='paint',kind='box'):
    """cargo body open at the rear; D collects the two rear doors"""
    m=(z0+z1)/2; h=(z1-z0)/2; ym=(y0+y1)/2; t=.03; P.lite((0,y0,m),(W,.06,h),'dalu'); P.grid([[(-W+.04,y0+.062,z0),(W-.04,y0+.062,z0)],[(-W+.04,y0+.062,z1),(W-.04,y0+.062,z1)]],'deck',way=(0,1,0))
    if kind=='flat':
        P.lite((0,y0+.75,z0+.03),(W,.75,.03),mat); return
    M2(P,lambda s:P.lite((s*(W-t/2),ym,m),(t/2,(y1-y0)/2,h),mat)); P.lite((0,ym,z0+t),(W-t,(y1-y0)/2,t),mat); P.lite((0,y1-t/2,m),(W,t/2,h),mat)
    M2(P,lambda s:(P.lite((s*(W-t-.004),ym,m),(.004,(y1-y0)/2-.05,h-.04),'liner'),P.lite((s*(W+.006),y0+.05,m),(.008,.05,h),'alu'),P.lite((s*(W+.004),y1-.03,m),(.008,.035,h),'alu'),P.lite((s*(W-.03),ym,z1-.02),(.035,(y1-y0)/2,.03),'alu')))
    P.lite((0,y1-.04,z1-.02),(W,.045,.03),'alu'); P.lite((0,y1-t-.005,m),(W-.05,.004,h-.04),'liner'); P.lite((0,ym,z0+t*2+.004),(W-.05,(y1-y0)/2-.05,.004),'liner')
    for z in np.arange(z0+.6,z1-.3,.6): M2(P,lambda s:P.lite((s*(W+.002),ym,z),(.004,(y1-y0)/2-.10,.012),mat))
    for s in(-1,1):
        Q=Part(); Q.lite((s*W/2,ym+.01,z1+.015),(W/2-.012,(y1-y0)/2-.05,.020),mat); Q.lite((s*W/2,ym,z1-.008),(W/2-.05,(y1-y0)/2-.10,.004),'liner')
        for x in(.18,.62): Q.tube([(s*x,y0+.02,z1+.055),(s*x,y1-.05,z1+.055)],.016,'steel',seg=6); Q.lite((s*(x+.06),y0+.85,z1+.06),(.10,.018,.012),'steel')
        for y in np.linspace(y0+.35,y1-.35,4): Q.lite((s*(W-.03),y,z1+.03),(.05,.05,.025),'steel')
        D.append((Q,(s*W,0,z1)))
def rigid(id,S):
    hl=S['L']/2; W=S['W']/2; B,P,IN,sp=cab(id,S); zb=sp['cabz']; S['skirts']=0; chassis(P,S,hl,min(W,1.1),zb,True,False); D=[]; y0=S['deck']; z0=zb+.14; z1=hl-.06
    boxbody(P,D,W,z0,z1,y0,S['bh'],S.get('bm','whitep')); M2(P,lambda s:arch(P,s*(S['cw']/2-.12),S['ax'][0][0],S['R'],S['R']+.09,.12)); rear_lights(P,W,hl-.05,y0-.18); P.lite((0,.48,hl-.12),(W-.10,.06,.05),'satin'); M2(P,lambda s:P.lite((s*.6,.62,hl-.12),(.03,.16,.03),'satin'))
    a=S['ax'][0][0]+S['R']+.3; b=S['ax'][1][0]-S['R']-.3
    M2(P,lambda s:[P.lite((s*(W-.04),y,(a+b)/2),(.015,.05,(b-a)/2),'alu') for y in(.55,.80)])
    if S.get('fridge'): fridge(P,z0-.0,S['bh']-.55,W)
    sp.update(pr=[round(y0-.35,3),round(hl-.02,3)],kind='rigid',cargo=[round(-W+.08,3),round(W-.08,3),round(y0+.07,3),round(S['bh']-.08,3),round(z0+.10,3),round(z1-.08,3)],bdr=[[round(q[1][0],3),round(q[1][2],3)] for q in D],exh=[W-.3,.4,zb+.5])
    F=len(B.doors); shut=[q for d in D for q in d[0].L]; finish2(id,B,P,IN,sp,D)
def finish2(id,B,P,IN,sp,D):
    F=Part(); F.L=list(P.L)
    for k,d in B.doors.items(): F.L+=[q for q in d.P.L if q[1]!='liner']
    for q in D: F.L+=q[0].L
    n=[F.write('car_'+id),P.write('op_'+id),IN.write('in_'+id)]
    for k,d in B.doors.items(): d.P.write('dr_%s_%s'%(id,k),d.hinge)
    for i,q in enumerate(D): q[0].write('bd_%s_%d'%(id,i),q[1])
    SP[id]=json.loads(json.dumps(sp,default=float)); print(id,[sum(q) for q in n],len(B.doors),'doors',len(D),'cargo doors')
def fridge(P,z,y,W): P.box((0,y,z-.20),(W*.72,.42,.20),'whitep',bev=.25); P.lite((0,y-.05,z-.405),(W*.60,.26,.006),'mesh'); P.lite((0,y+.30,z-.405),(W*.60,.05,.006),'satin')
sm=lambda **k:dict(dict(rt=.16,rf=.16,bow=.05,cl=1.62,visor=0,defl=0,rs=.5,sh=.30,tw=.06,mm='satin',mh=.46,wx=.09,xd=.45,sz=1.06,dz=(.16,1.14),dq=.18,front=f_small),**k)
N['isuzu']=sm(L=6.60,W=2.10,cw=2.00,H=2.28,R=.385,fl=.80,ws=(1.26,2.02),dy=(.66,2.14),sw0=1.36,drop1=.10,f=[(.30,.04),(.7,.0),(1.2,.05),(2.05,.32),(2.4,.48)],ax=[[-2.20,1,0],[1.35,0,1]],deck=.92,bh=2.95,y0=.30,my=1.62,skirt=.86,py=.60)
N['hino']=sm(L=9.20,W=2.45,cw=2.35,H=2.72,R=.48,fl=1.06,ws=(1.52,2.40),dy=(.86,2.52),sw0=1.64,drop1=.12,cl=1.75,f=[(.32,.05),(.8,.0),(1.4,.03),(2.4,.26),(2.8,.44)],ax=[[-3.30,1,0],[2.05,0,1]],deck=1.12,bh=3.60,y0=.32,xd=.56,gk=1,my=1.98,mh=.56,skirt=1.05,sz=1.14)
# ---------------------------------------------------------------- buses
def bus(id,S):
    hl=S['L']/2; W=S['W']/2; H=S['H']; R=S['R']; fl=S['fl']; f=curve([(y,-hl+d) for y,d in S['f']]); rt=S.get('rt',.24); y0=.30; ys=sorted(set(list(np.linspace(y0,H-rt,20))+[H-rt+rt*np.sin(a) for a in np.linspace(0,np.pi/2,7)])); rows=[]
    for y in ys:
        q=max(0,(y-(H-rt))/rt); d=1-np.sqrt(max(0,1-q*q)); w=W-.05*np.clip((y-1.2)/(H-1.2),0,1)**1.5-rt*.8*d; rows.append((y,w,float(f(y)),hl-.10*np.clip((y-1.)/2.,0,1)-rt*.5*d,S.get('rf',.22),.16,S.get('bow',.08)))
    B=Body(shell(rows)); P=B.P; IN=Part()
    for a in S['ax']:
        t=np.linspace(np.pi,0,14); r=R+.11; q=[(a[0]+r*np.cos(k),R+r*np.sin(k)) for k in t]; q=[(q[0][0],.1)]+q+[(q[-1][0],.1)]
        for s in 'rl': B.take(q,s)
        M2(P,lambda s:arch(P,s*(W-.22),a[0],R,r-.01,.21))
    wy=S['ws']; xw=W-.10; B.panel([(-xw,wy[0]),(xw,wy[0]),(xw-.02,wy[1]),(-xw+.02,wy[1])],'f','glass',.012,(.030,'gloss'),r=.10); y2=S.get('sign',(wy[1]+.09,min(wy[1]+.36,H-.16))); B.panel(rect(-.85,.85,y2[0],y2[1]),'f','matte',.012,(.015,'gloss'),r=.04)
    if S.get('rearw',1): B.panel(rect(-W+.28,W-.28,S['win'][0]+.10,S['win'][1]-.04),'b','glass',.010,(.025,'gloss'),r=.10)
    # doors on the right side, driver's window on the left
    dz=S['doors']; dt=S.get('dtop',min(H-.42,fl+2.12))
    for i,(a,b) in enumerate(dz):
        n=S.get('leaf',2); zs=np.linspace(-hl+a,-hl+b,n+1)
        for j in range(n):
            z0,z1=zs[j],zs[j+1]; D=Body(B.seam(rect(z0+.004,z1-.004,S['dbot'],dt),'r',.006)); D.P=Part(); D.panel(rect(z0+.055,z1-.055,S['dbot']+.16,dt-.07),'r','glass',.008,(.015,'gloss'),r=.04); e,wl=inset(D.T,.035); D.P.add(wl,'satin'); D.P.add(D.T,'paint' if S.get('dpaint',1) else 'satin'); D.P.add(D.lining(0,d=.035),'liner'); D.P.tube([(W-.075,S['dbot']+.6,z0+.10),(W-.075,S['dbot']+1.3,z0+.10)],.014,'yellow',seg=6); D.hinge=(W,0,z0 if j==0 else z1); B.doors['%d%d'%(i,j)]=D
    a0,a1=S['win']; pil=S.get('pil',.10); wz=-hl+S.get('w0',.55); dr=[(-hl+a-.10,-hl+b+.10) for a,b in dz]
    def windows(side,z0,z1,n):
        e=np.linspace(z0,z1,n+1)
        for i in range(n):
            u,v=e[i]+pil/2,e[i+1]-pil/2; B.panel(rect(u,v,a0,a1),side,'glass',.008,(.016 if pil>.08 else pil/2,'gloss'),r=.05)
    B.panel([(-hl+.42,a0-.18),(-hl+1.45,a0-.18),(-hl+1.45,a1),(-hl+.58,a1)],'l','glass',.008,(.018,'gloss'),r=.05)
    pw=S.get('pw',1.45); windows('l',-hl+1.55,hl-.55,int(round((2*hl-2.10)/pw))); e=[-hl+.45]+[q for d in dr for q in d]+[hl-.55]
    for i in range(0,len(e),2):
        if e[i+1]-e[i]>.5: windows('r',e[i],e[i+1],max(1,int(round((e[i+1]-e[i])/pw))))
    IN.add(B.lining(fl+.02 if S.get('lowf') is None else S['dbot']+.05),'liner'); S['front'](B,S,hl,W); S.get('back',b_std)(B,S,hl,W)
    for a in dz: pass
    for y0_,y1_,m_ in S.get('bands',[(.30,.42,'satin')]): B.band(y0_,y1_,m_)
    for z in np.arange(-hl+1.9,hl-.6,1.35):
        for q in 'lr': B.line((z,.42),(z,a0-.22),q,.004)
    for q in 'lr': B.line((-hl+.3,a0-.20),(hl-.2,a0-.20),q,.004); [B.panel(rect(z-.05,z+.05,.62,.66),q,'amber',.004) for z in(-hl+2.0+.1*0,0.,hl-1.5)]
    P.add(B.T,'paint')
    if S.get('band'): M2(P,lambda s:P.lite((s*(W+.002),S['band'][0],0),(.003,S['band'][1],hl-.55),S['band'][2]))
    if S.get('ac',1): P.box((0,H+.07,S.get('acz',.6)),(W*.72,.10,1.5),'paint',bev=.35)
    P.lite((0,.36,0),(W-.10,.05,hl-.3),'matte')
    # inside: floor with steps at the doors, driver's place, seats, rails
    IN.lite((0,fl-.03,(-hl+1.75+hl-.15)/2),(W-.06,.03,(2*hl-1.90)/2),'floorm'); IN.lite((-.55 if S.get('lowf') is None else 0,fl-.03,-hl+1.02),(W-.62 if S.get('lowf') is None else W-.06,.03,.78),'floorm')
    for i,(a,b) in enumerate(dz):
        m=-hl+(a+b)/2; h=(b-a)/2; n=max(1,int(round((fl-S['dbot'])/.26)))
        if i>0 and fl-S['dbot']>.1: IN.lite((W-.30,fl-.32,m),(.25,.02,h-.04),'floorm')
        for k in range(n): IN.lite((W-.22-k*.20,S['dbot']+.02+k*(fl-S['dbot'])/n,m),(.14,.02,h-.05),'floorm'); IN.lite((W-.22-k*.20,S['dbot']+.038+k*(fl-S['dbot'])/n,m),(.14,.003,h-.06),'dalu')
        IN.tube([(W-.62,fl,-hl+b+.02),(W-.62,fl+1.05,-hl+b+.02),(W-.10,fl+1.05,-hl+b+.02)],.018,'yellow',seg=6)
    xd=-W+.62; zs=-hl+S.get('sz',1.22); dl=fl+S.get('dl',0.); 
    if S.get('dl'): IN.lite((-W+.60,dl-.03,-hl+1.0),(.55,.03,.80),'floorm')
    seat(IN,xd,dl+.50,zs,'fabric',.50,.72,True); zd=float(f(wy[0]))+.12; dy=max(wy[0]+.0,dl+.62); dashboard(IN,W-.14,dy,zd,xd); IN.tube([(xd,dy-.50,zd+.35),(xd,dy-.02,zd+.60)],.035,'dash'); IN.lite((-W+.60,dl+.55,zs+.62),(.50,.55,.015),'dash2'); IN.tube([(xd+.52,dl,zs+.62),(xd+.52,H-.25,zs+.62)],.020,'yellow',seg=8)
    IN.box((xd+.66,dl+.62,zd+.72),(.10,.12,.09),'dash2',bev=.2); IN.box((0,H-.26,float(f(H-.26))+.52+S.get('bow',.08)),(W-.18,.08,.26),'dash2',bev=.2)
    seats=[]; mat=S.get('seat','seatb'); z=-hl+S['s0']; pitch=S.get('pitch',.78); row=0
    while z<hl-.62:
        for x in S['cols']:
            side=1 if x>0 else -1; near=[d for d in dr if d[0]-.35<z<d[1]+.12] if x>0 else []
            if near: continue
            if S.get('lowf') is not None and any(abs(z-a[0])<.0 for a in S['ax']): continue
            bseat(IN,x,fl+.45,z,mat); seats.append([round(x,3),round(fl+.45-.43,3),round(z+.03,3)])
        z+=pitch
    stand=[]
    if S.get('lowf') is not None:
        M2(IN,lambda s:IN.tube([(s*.42,H-.42,-hl+2.0),(s*.42,H-.42,hl-.8)],.018,'yellow',seg=6))
        for z in np.arange(-hl+2.4,hl-1.2,1.6):
            for s in(-1,1): IN.tube([(s*.42,fl,z),(s*.42,H-.28,z)],.018,'yellow',seg=6)
            stand.append([-.18,round(fl,3),round(float(z)+.5,3)]); stand.append([.20,round(fl,3),round(float(z)+1.1,3)])
        for z in np.arange(-hl+2.4,hl-1.0,.55): M2(IN,lambda s:IN.lite((s*.42,H-.52,z),(.012,.07,.035),'satin'))
    else: M2(IN,lambda s:IN.box((s*(W-.32),H-.42,.4),(.24,.09,hl-1.6),'dash2',bev=.2))
    mir=mirrors(P,W-.03,-hl+S.get('mz',.10),S.get('my',wy[1]-.35),.50,dx=.24,mat='satin',low=False); wipers(P,wy[0]+.015,float(f(wy[0]))-.012,(-.85,.05))
    sp=dict(L=S['L'],W=S['W'],H=H,R=R,zf=S['ax'][0][0],zr=S['ax'][-1][0],heavy=1,ax=S['ax'],pf=[.52,round(-hl-.004,3)],pr=[.62,round(hl+.006,3)],px=0.,floor=round(fl,3),seats=[[round(xd,3),round(dl+.50-.42,3),round(zs+.04,3)]]+seats,stand=stand,sw=[round(xd,3),round(dy+.075,3),round(zd+.66,3),-.62,.225],gq=[[round(xd,3),round(dy+.146,3),round(zd+.437,3),.36,.15,-.62,0.],[round(xd+.488,3),round(dy+.112,3),round(zd+.456,3),.30,.17,-.45,-.35]],mir=mir,drs=[[round(D.hinge[0],3),round(D.hinge[2],3),(1 if k[1]=='0' else -1),1.45,int(k[0])] for k,D in sorted(B.doors.items())],dz=[[round(-hl+a,3),round(-hl+b,3),round(S['dbot'],3)] for a,b in dz],sgn=[round((y2[0]+y2[1])/2,3),round(float(f((y2[0]+y2[1])/2))-.004,3),1.6,round(y2[1]-y2[0]-.05,3)],kind='bus',belt=round(a0,3),d1=-hl+.3,d2=-hl+1.3,d3=9.,hood=-9.,boot=9.,exh=[-W+.4,.4,hl-.1],cabz=round(zs+.7,3),step=round(fl,3))
    finish(id,B,P,IN,sp); 
def b_std(B,S,hl,W):
    B.panel([(W-.30,.95),(W-.10,.95),(W-.10,1.62),(W-.30,1.62)],'b','gloss',.012,None,[(circ(W-.20,1.08,.055),'tailb'),(circ(W-.20,1.24,.055),'tail'),(circ(W-.20,1.40,.055),'amber'),(circ(W-.20,1.54,.040),'head')],r=.05); B.panel(rect(-.62,.62,.82,1.42),'b','mesh',.012,(.015,'satin'),slat(0,.60,.84,1.40,6,'satin',.012),r=.04)
def f_bus(k):
    def g(B,S,hl,W):
        w=W-.02
        if k==0: # city bus: round lamps in a dark bar
            B.panel([(W-.46,.62),(W-.12,.66),(W-.10,.92),(W-.46,.90)],'f','gloss',.02,(.012,'satin'),[(circ(W-.38,.77,.055),'head'),(circ(W-.24,.79,.055),'head'),(rect(W-.44,W-.14,.865,.88),'drl'),(rect(W-.155,W-.115,.70,.84),'amber')],r=.05); B.panel(rect(-.62,.62,.62,.84),'f','mesh',.02,(.015,'satin'),r=.05)
        elif k==1: # coach: long swept lamps, chrome bar
            B.panel([(W-.58,.70),(W-.12,.78),(W-.08,1.18),(W-.20,1.10),(W-.58,.88)],'f','gloss',.02,(.012,'satin'),[([(W-.56,.865),(W-.21,1.07),(W-.11,1.14),(W-.11,1.115),(W-.20,1.045),(W-.56,.845)],'drl'),(circ(W-.46,.785,.045),'head'),(circ(W-.32,.83,.048),'head'),(circ(W-.18,.90,.036),'amber')],r=.03); B.panel([(-.60,.50),(.60,.50),(.68,.80),(-.68,.80)],'f','mesh',.03,(.02,'chrome'),slat(0,.60,.52,.78,3,'satin',.012),r=.05); B.panel(rect(-.50,.50,1.02,1.06),'f','chrome',-.004)
        elif k==2: # high-deck tourer: thin lamps, dark chin
            B.panel([(W-.62,.84),(W-.10,.92),(W-.08,1.06),(W-.62,.95)],'f','gloss',.02,(.010,'satin'),[(rect(W-.60,W-.12,.92,.935),'drl'),(circ(W-.50,.885,.032),'head'),(circ(W-.38,.90,.032),'head'),(circ(W-.26,.92,.032),'head'),(circ(W-.15,.95,.028),'amber')],r=.02); B.panel([(-.80,.42),(.80,.42),(.92,.74),(-.92,.74)],'f','mesh',.03,(.02,'gloss'),slat(0,.78,.44,.72,3,'gloss',.02),r=.06)
        else: # small bus
            B.panel([(W-.36,.66),(W-.10,.68),(W-.08,.98),(W-.36,.94)],'f','gloss',.02,(.010,'chrome'),[(circ(W-.23,.82,.075),'head'),(rect(W-.33,W-.12,.69,.73),'amber')],r=.05); B.panel(rect(-.55,.55,.72,.92),'f','mesh',.02,(.015,'chrome'),slat(0,.54,.74,.90,2,'alu',.012),r=.04)
        B.panel(rect(W-.40,W-.20,.42,.50),'f','gloss',.02,None,[(circ(W-.30,.46,.03),'head')],r=.02)
    return g
bx=lambda L,a,b,d=1:[[-L/2+a,1,0],[-L/2+b,0,d]]
N['urbain']=dict(bands=[(.30,.44,'satin'),(1.02,1.12,'whitep')],L=12.00,W=2.52,H=3.05,R=.48,fl=.62,lowf=1,dbot=.34,ws=(1.14,2.52),win=(1.34,2.50),f=[(.3,.03),(1,.0),(2,.05),(2.6,.12),(3.1,.24)],ax=bx(12,2.72,8.62),doors=[(.42,1.62),(5.05,6.35),(9.75,10.95)],cols=[-1.00,-.56,1.00],s0=2.35,pitch=.86,front=f_bus(0),dl=.24,seat='seatb',pw=1.6,sz=1.24)
N['inter']=dict(bands=[(.30,.44,'satin'),(1.30,1.52,'whitep'),(1.56,1.62,'whitep')],L=12.10,W=2.52,H=3.42,R=.50,fl=1.12,dbot=.42,ws=(1.42,2.86),win=(1.92,2.86),f=[(.3,.04),(1,.0),(1.6,.05),(2.8,.34),(3.45,.62)],ax=bx(12.1,2.75,8.95),doors=[(.62,1.52),(6.25,7.05)],leaf=1,cols=[-1.00,-.55,.55,1.00],s0=2.30,front=f_bus(1),seat='seatb',bow=.12,rf=.28,sz=1.30,dl=-.14,dtop=2.72)
N['touriste']=dict(bands=[(.30,.44,'satin'),(1.62,1.70,'alu')],L=13.00,W=2.55,H=3.78,R=.52,fl=1.42,dbot=.42,ws=(1.50,3.18),win=(2.18,3.24),f=[(.3,.05),(1,.0),(1.6,.04),(3.0,.46),(3.8,.86)],ax=bx(13,2.85,8.75)+[[-6.5+10.05,0,0]],doors=[(.72,1.62),(7.0,7.8)],leaf=1,cols=[-1.02,-.57,.57,1.02],s0=2.55,front=f_bus(2),seat='seatr',bow=.14,rf=.30,sz=1.42,dl=-.36,pil=.05,dtop=2.70,acz=1.2)
N['minibus']=dict(bands=[(.30,.42,'satin'),(1.06,1.20,'whitep')],L=7.10,W=2.12,H=2.78,R=.39,fl=.86,dbot=.42,ws=(1.30,2.24),win=(1.52,2.24),f=[(.3,.03),(.9,.0),(1.4,.04),(2.3,.26),(2.8,.44)],ax=bx(7.1,1.45,5.05),doors=[(2.05,2.95)],leaf=1,cols=[-.80,-.36,.80],s0=2.15,front=f_bus(3),seat='fabric',sz=1.16,rt=.18,ac=0,pw=1.2,my=1.86,dtop=2.40)
N['vip']=dict(bands=[(.30,.44,'satin'),(1.70,1.74,'chrome'),(.92,.96,'chrome')],L=12.40,W=2.55,H=3.60,R=.51,fl=1.28,dbot=.42,ws=(1.46,3.02),win=(2.02,3.04),f=[(.3,.05),(1,.0),(1.6,.04),(2.9,.42),(3.6,.80)],ax=bx(12.4,2.80,8.60)+[[-6.2+9.85,0,0]],doors=[(.70,1.60)],leaf=1,cols=[-.98,-.50,.90],s0=2.60,pitch=1.02,front=f_bus(2),seat='seatl',bow=.14,rf=.30,sz=1.40,dl=-.24,pil=.05,dtop=2.70)
N['ramassage']=dict(bands=[(.30,.44,'satin'),(1.18,1.36,'whitep')],L=9.40,W=2.42,H=3.02,R=.46,fl=.98,dbot=.42,ws=(1.36,2.52),win=(1.62,2.48),f=[(.3,.03),(1,.0),(1.6,.04),(2.6,.24),(3.1,.42)],ax=bx(9.4,2.10,6.70),doors=[(.55,1.50),(4.55,5.40)],leaf=1,cols=[-.96,-.52,.52,.96],s0=2.10,pitch=.74,front=f_bus(1),seat='fabric',sz=1.26,ac=0,dtop=2.50)
# ---------------------------------------------------------------- trailers: the kingpin is the origin
TL={}
def running(P,ax,W,R=.50,y=1.0,z0=-1.3,z1=11.9,legs=True):
    M2(P,lambda s:P.lite((s*.46,y,(z0+z1)/2),(.05,.13,(z1-z0)/2),'matte'))
    for z in ax: P.tube([(-W+.3,R,z),(W-.3,R,z)],.07,'matte'); M2(P,lambda s:(arch(P,s*(W-.31),z,R,R+.10,.30,'matte',.35,np.pi-.35),P.lite((s*.46,R+.2,z),(.05,.25,.10),'matte')))
    if legs: M2(P,lambda s:(P.lite((s*.72,.70,1.55),(.06,.42,.06),'steel'),P.lite((s*.72,.27,1.55),(.13,.02,.13),'steel')))
    P.lathe([(0,.045),(-.12,.045)],'steel',c=(0,y+.13,0),axis='y',seg=12); rear_lights(P,W,z1+.02,y-.08); P.lite((0,.46,z1-.04),(W-.08,.06,.04),'satin'); M2(P,lambda s:P.lite((s*.7,.70,z1-.04),(.03,.22,.03),'satin'))
def side_guard(P,W,a,b): M2(P,lambda s:[P.lite((s*(W-.03),y,(a+b)/2),(.014,.055,(b-a)/2),'alu') for y in(.55,.82)])
def trailer(id,kind,**k):
    P=Part(); D=[]; W=1.275; z0,z1=-1.55,12.0; ax=k.get('ax',[6.25,7.56,8.87]); H=k.get('H',4.0); y=1.18; info=dict(L=z1-z0,z0=z0,z1=z1,W=2.55,H=H,R=.50,ax=ax,D=round(float(np.mean(ax)),2),kind=kind,deck=1.24,kg=k['kg'],cap=k['cap'],n=k['n'])
    c=[-W+.10,W-.10,1.26,H-.10,z0+.12,z1-.10]
    if kind=='box': running(P,ax,W); side_guard(P,W,2.0,5.4); boxbody(P,D,W,z0,z1,y,H,'paint')
    if kind=='reefer': running(P,ax,W); side_guard(P,W,2.0,5.4); boxbody(P,D,W,z0,z1,y,H,'whitep'); fridge(P,z0,3.05,W); P.lite((0,2.6,z0-.02),(W,1.2,.02),'whitep')
    if kind=='container':
        running(P,ax,W); side_guard(P,W,2.0,5.4)
        for z in(z0+.1,4.4,z1-.6): P.lite((0,1.17,z),(W,.045,.09),'matte')
        container(P,D,W-.055,z0+.02,z1-.10,1.22,1.22+2.59+.2)
    if kind=='cars':
        running(P,ax,W,z1=11.9); c=[-W,W,1.0,H,z0,z1]
        def deckp(z0,y0,z1,y1): # two runways with cross beams
            n=max(2,int((z1-z0)/.9)); M2(P,lambda s:(P.grid([[(s*(W-.75),y0,z0),(s*(W-.12),y0,z0)],[(s*(W-.75),y1,z1),(s*(W-.12),y1,z1)]],'dalu',both=True),P.grid([[(s*(W-.10),y0-.10,z0),(s*(W-.10),y0+.05,z0)],[(s*(W-.10),y1-.10,z1),(s*(W-.10),y1+.05,z1)]],'paint',both=True)))
            for i in range(n+1): t=i/n; P.lite((0,y0+(y1-y0)*t-.05,z0+(z1-z0)*t),(W-.10,.03,.04),'satin')
        deckp(z0,1.32,5.0,1.10); deckp(5.0,1.22,9.4,1.22); deckp(9.4,1.22,z1,.98); deckp(z0,2.98,4.6,2.80); deckp(4.6,2.80,z1-.2,2.92)
        for z in(z0+.15,2.0,4.8,7.7,z1-.35): M2(P,lambda s:(P.lite((s*(W-.05),2.15,z),(.05,.95,.07),'paint'),))
        M2(P,lambda s:[P.tube([(s*(W-.05),1.3,a),(s*(W-.05),2.85,b)],.035,'paint',seg=6) for a,b in((2.1,4.7),(4.9,7.6))])
        M2(P,lambda s:P.tube([(s*(W-.04),3.02,z0+.1),(s*(W-.04),3.45,z0+.1),(s*(W-.04),3.45,z1-.4),(s*(W-.04),3.02,z1-.4)],.018,'steel',seg=6))
        info['slots']=[[0,1.27,1.15,-.045],[0,1.23,6.75,0.],[0,1.10,10.55,-.09],[0,2.94,1.20,-.03],[0,2.82,6.0,.015],[0,2.92,10.2,.015]]
    if kind=='tanker':
        running(P,ax,W); r=1.02; yc=2.24; zz=[z0+.12,z0+.22,z0+.42]+list(np.linspace(z0+.75,z1-.95,9))+[z1-.60,z1-.42,z1-.32]; rr=[.55,.80,.95]+[1.]*9+[.95,.80,.55]
        P.loft([((0,yc,z),1.18*a,r*a,.82) for z,a in zip(zz,rr)],'tank',seg=36); P.grid([[(1.18*.55*np.sign(np.cos(t))*abs(np.cos(t))**.82*q,yc+r*.55*np.sign(np.sin(t))*abs(np.sin(t))**.82*q,z1-.32) for t in np.linspace(0,2*np.pi,25)] for q in(0.,1.)],'tank',way=(0,0,1)); P.grid([[(1.18*.55*np.sign(np.cos(t))*abs(np.cos(t))**.82*q,yc+r*.55*np.sign(np.sin(t))*abs(np.sin(t))**.82*q,z0+.12) for t in np.linspace(0,2*np.pi,25)] for q in(0.,1.)],'tank',way=(0,0,-1))
        for z in np.linspace(z0+1.2,z1-1.4,6): P.loft([((0,yc,z-.03),1.19,r+.012,.82),((0,yc,z+.03),1.19,r+.012,.82)],'steel',seg=36)
        M2(P,lambda s:(P.lite((s*(1.19),yc,(z0+z1)/2),(.004,.22,(z1-z0)/2-1.6),'paint'),P.tube([(s*.42,yc+r+.02,z0+.9),(s*.42,yc+r+.42,z0+.9),(s*.42,yc+r+.42,z1-1.2),(s*.42,yc+r+.02,z1-1.2)],.018,'steel',seg=6)))
        P.lite((0,yc+r+.02,(z0+z1)/2),(.36,.02,(z1-z0)/2-1.1),'dalu'); [P.lathe([(0,.24),(.10,.24),(.12,.20),(.13,.001)],'steel',c=(0,yc+r+.02,z),axis='y',seg=18,way=(0,1,0)) for z in(1.,4.2,7.6)]
        P.box((W-.30,.80,3.2),(.26,.24,.80),'alu',bev=.2); [P.tube([(.2,yc-r+.05,2.6+i*.4),(.2,.95,2.6+i*.4),(W-.15,.85,2.6+i*.4)],.06,'steel',seg=8) for i in range(3)]; M2(P,lambda s:[P.lite((s*.5,1.17,z),(.12,.10,.5),'matte') for z in(0.,7.5)])
        P.tube([(.62,.7,z1-.28),(.62,yc+r,z1-.40)],.016,'steel',seg=6); P.tube([(.92,.7,z1-.28),(.92,yc+r,z1-.40)],.016,'steel',seg=6); [P.tube([(.62,v,z1-.28-.12*(v-.7)/2.5),(.92,v,z1-.28-.12*(v-.7)/2.5)],.012,'steel',seg=5) for v in np.arange(.9,3.2,.3)]
        c=None
    if kind=='build': # flatbed with head board and low sides
        running(P,ax,W); side_guard(P,W,2.0,5.4); boxbody(P,D,W,z0,z1,y,H,'paint','flat'); M2(P,lambda s:[(P.lite((s*(W-.02),y+.36,z0+.15+(i+.5)*2.24),(.018,.30,1.08),'alu'),P.lite((s*(W-.01),y+.36,z0+.12+(i+1)*2.24),(.030,.33,.035),'satin')) for i in range(6)]); P.lite((0,y+.36,z1-.02),(W-.03,.30,.018),'alu'); info['H']=2.75; c[3]=2.7
    if kind=='timber':
        running(P,ax,W); P.lite((0,1.17,(z0+z1)/2),(.55,.05,(z1-z0)/2),'matte'); P.lite((0,2.05,z0+.04),(W,.90,.035),'dalu')
        for z in np.linspace(z0+1.0,z1-.6,6): P.lite((0,1.21,z),(W,.05,.09),'paint'); M2(P,lambda s:P.lite((s*(W-.05),2.15,z),(.045,.95,.06),'paint'))
        info['H']=3.1; c[2]=1.26; c[3]=3.0
    if kind=='low': # gooseneck low-loader
        ax=info['ax']; running(P,ax,W,z0=5.2,legs=False); P.lite((0,1.17,-.35),(W-.15,.09,1.15),'paint'); P.lite((0,.98,.95),(W-.20,.28,.22),'paint'); M2(P,lambda s:(P.lite((s*.46,1.02,-.3),(.05,.10,1.0),'matte'),P.lite((s*.72,.62,.95),(.06,.34,.06),'steel'),P.lite((s*.72,.27,.95),(.13,.02,.13),'steel')))
        P.lite((0,.66,3.15),(W,.09,2.05),'paint'); P.grid([[(-W+.05,.752,1.12),(W-.05,.752,1.12)],[(-W+.05,.752,5.2),(W-.05,.752,5.2)]],'deck',way=(0,1,0)); P.grid([[(-W+.05,.755,5.15),(W-.05,.755,5.15)],[(-W+.05,1.14,5.75),(W-.05,1.14,5.75)],[(-W+.05,1.14,z1),(W-.05,1.14,z1)]],'deck',way=(0,1,0)); P.lite((0,1.07,8.85),(W,.06,3.13),'paint')
        M2(P,lambda s:(P.lite((s*.70,1.95,z1-.12),(.30,.80,.05),'yellow',R=[[1,0,0],[0,.985,-.17],[0,.17,.985]]),[P.lite((s*(W+.03),.70,z),(.02,.05,.08),'yellow') for z in np.arange(1.5,5.,.9)])); P.box((0,1.42,-1.2),(.8,.14,.2),'dalu',bev=.3); info['H']=1.6; info['deck']=.76; c=[-W,W,.76,3.6,1.3,11.5]; info['beacon']=[0,1.6,z1-.2]
    info['cargo']=c; info['bdr']=[[round(q[1][0],3),round(q[1][2],3)] for q in D]; F=Part(); F.L=list(P.L); [F.L.extend(q[0].L) for q in D]; n=[P.write('tl_'+id),F.write('tc_'+id)]
    for i,q in enumerate(D): q[0].write('td_%s_%d'%(id,i),q[1])
    TL[id]=json.loads(json.dumps(info,default=float)); print('trailer',id,[sum(q) for q in n],len(D))
def container(P,D,W,z0,z1,y0,y1): # 40 ft sea container with corrugated walls
    n=int((z1-z0)/.14); zz=np.linspace(z0+.12,z1-.12,n*2); off=[.0,.0,.035,.035]
    for s in(-1,1): P.grid([[(s*(W-off[i%4]),y0+.12,z) for i,z in enumerate(zz)],[(s*(W-off[i%4]),y1-.10,z) for i,z in enumerate(zz)]],'paint',both=True); [P.lite((s*(W-.03),y,(z0+z1)/2),(.035,h,(z1-z0)/2),'paint') for y,h in((y0+.07,.07),(y1-.05,.05))]
    for s in(-1,1):
        for z in(z0+.06,z1-.06): P.lite((s*(W-.05),(y0+y1)/2,z),(.055,(y1-y0)/2,.06),'paint'); [P.lite((s*(W-.05),y,z),(.062,.05,.066),'steel') for y in(y0+.05,y1-.05)]
    xs=np.linspace(-W+.1,W-.1,36); P.grid([[(x,y0+.1,z0+.02+off[i%4]) for i,x in enumerate(xs)],[(x,y1-.08,z0+.02+off[i%4]) for i,x in enumerate(xs)]],'paint',both=True); P.lite((0,y1-.03,(z0+z1)/2),(W-.03,.015,(z1-z0)/2-.02),'paint'); P.lite((0,y0+.10,(z0+z1)/2),(W-.05,.03,(z1-z0)/2-.02),'deck'); P.lite((0,y1-.05,z1-.06),(W,.05,.06),'paint'); P.lite((0,y0+.05,z1-.06),(W,.05,.06),'paint')
    for s in(-1,1):
        Q=Part(); Q.lite((s*W/2,(y0+y1)/2,z1-.02),(W/2-.055,(y1-y0)/2-.11,.022),'paint')
        for x in(.22,.52): Q.tube([(s*x,y0+.06,z1+.03),(s*x,y1-.06,z1+.03)],.018,'steel',seg=6); Q.lite((s*(x+.08),y0+1.05,z1+.04),(.12,.02,.012),'steel')
        [Q.lite((s*W/2,y,z1+.006),(W/2-.12,.10,.008),'paint') for y in np.linspace(y0+.5,y1-.5,4)]; D.append((Q,(s*(W-.05),0,z1-.02)))
T={}
T['tbox']=dict(kind='box',kg=6800,cap=26000,n=['مقطورة مغلقة','Semi fourgon','Box trailer']); T['tcont']=dict(kind='container',kg=7600,cap=27000,n=['مقطورة حاوية','Porte-conteneur','Container trailer']); T['treefer']=dict(kind='reefer',kg=8400,cap=24000,n=['مقطورة مبردة','Semi frigorifique','Refrigerated trailer']); T['tcars']=dict(kind='cars',kg=9800,cap=15000,H=4.2,n=['ناقلة سيارات','Porte-voitures','Car carrier'])
T['ttank']=dict(kind='tanker',kg=6900,cap=28000,H=3.7,n=['صهريج','Citerne','Tanker']); T['tbuild']=dict(kind='build',kg=6400,cap=28000,n=['مقطورة مواد بناء','Plateau matériaux','Building materials flatbed']); T['ttimber']=dict(kind='timber',kg=6100,cap=28000,n=['مقطورة أخشاب','Grumier','Timber trailer']); T['tlow']=dict(kind='low',kg=11500,cap=36000,ax=[7.6,8.95,10.3],n=['مقطورة حمولات ثقيلة','Porte-engins','Low-loader'])
def job(k):
    SP.clear(); TL.clear()
    if k=='wheels':
        for s in range(4): wheelm('wt_%d'%s,s,False); wheelm('wd_%d'%s,s,True)
    elif k in T: trailer(k,**T[k])
    else: S=N[k]; (bus if 'win' in S else tractor if 'hitch' in S else rigid)(k,S)
    return dict(SP),dict(TL)
if __name__=='__main__':
    from multiprocessing import Pool
    ids=sys.argv[1:] or list(N)+list(T)+['wheels']; a={}; b={}
    with Pool(4) as p:
        for u,v in p.imap_unordered(job,ids,chunksize=1): a.update(u); b.update(v)
    G='/home/user/dz-drive-game/veh/'
    for f in(OUT+'spec.json',G+'spec.json'): d=json.load(open(f)); d.update(a); json.dump(d,open(f,'w'))
    import os; f=G+'trailers.json'; d=json.load(open(f)) if os.path.exists(f) else {}; d.update(b); json.dump(d,open(f,'w'),ensure_ascii=False)
