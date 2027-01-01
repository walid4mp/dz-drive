from carlib import *
import sys,json
SP={}; MAT['bars']=(2,(.03,.03,.033,.81)); MAT['dark']=(2,(.10,.10,.11,.75))
def car(id,**S):
    P=Part(); hl,W,H,R=S['L']/2,S['W']/2,S['H'],S['R']; zf,zr=S['zf'],S['zr']; top=curve(S['top']); bot=curve(S.get('bot',[(-hl,.20),(-hl+.5,.165),(0,.175),(hl-.6,.19),(hl,.25 if S.get('kit') else .30)])); nose=S.get('nose',.42); tail=S.get('tail',.26); drop=curve(S.get('drop',[(-hl,.085),(-hl+.8,.075),(0,.05),(hl-.3,.05),(hl,.05)])); fl=S.get('flare',.03); ha=S.get('haunch',.03)
    M=108; sq=S.get('sq',1.)
    ctrl=[(0,-hl),(.40*W,-hl+.018),(.70*W,-hl+.085),(.885*W,-hl+.25),(.955*W,-hl+.25+nose*.75),(.985*W,zf+.45),(W,-.1),(W,zr-.35),(.985*W,zr+.30),(.945*W,hl-.32),(.85*W,hl-.105),(.55*W,hl-.022),(0,hl)]
    if nose<.3: ctrl[3]=(.93*W,-hl+.21)
    if S.get('stub'): ctrl[8]=(.995*W,zr+.20); ctrl[9]=(.985*W,hl-.26); ctrl[10]=(.92*W,hl-.075)
    U=np.interp(np.linspace(0,1,M),np.linspace(0,1,13),np.arange(13)); lp=smooth_loop(ctrl,U); lp[0,0]=0;lp[-1,0]=0; lp[:,0]=np.maximum(lp[:,0],0)
    ds=np.r_[0,np.cumsum(np.linalg.norm(np.diff(lp,axis=0),axis=1))]; Sf=ds;Sr=ds[-1]-ds; tg=np.gradient(lp,axis=0);tg/=np.linalg.norm(tg,axis=1,keepdims=True); N=np.stack([tg[:,1],-tg[:,0]],1) # outward (x,z)
    side=curve(S.get('side',[(0,.085),(.07,.055),(.13,.020),(.24,.022),(.42,.006),(.60,.004),(.70,.012),(.775,.000),(.86,.016),(1,.062)]))
    front=curve(S.get('front',[(0,.11),(.06,.045),(.16,.005),(.32,.0),(.50,.022),(.64,.030),(.80,.060),(.92,.105),(1,.175)])); rear=curve(S.get('rear',[(0,.17),(.12,.09),(.22,.012),(.42,.0),(.50,.020),(.56,.045),(.72,.050),(.90,.035),(1,.075)]))
    z=lp[:,1]; ysh=top(z)-drop(z); yb=bot(z); NT=40;rows=[];part=[];tv=[]
    ts=np.linspace(0,1,NT); wf=np.clip(-N[:,1],0,1)**1.6; wr=np.clip(N[:,1],0,1)**1.6; ws=1-wf-wr
    scv=S.get('scal',.020); crs=S.get('crease',.013); win=1/(1+np.exp(-(z-(zf+R+.02))/.07))/(1+np.exp((z-(zr-R-.02))/.07)); tc=S.get('tc0',.70)+S.get('tc1',.07)*(z-zf)/(zr-zf); lng=1/(1+np.exp(-(z-(zf+.10))/.12))/(1+np.exp((z-(hl-.30))/.10))
    for t in ts:
        d=ws*side(t)+wf*front(t)+wr*rear(t); g=np.exp(-((z-zf)/.40)**2)*fl*np.sin(np.pi*min(1,t*.95+.05))**.7+np.exp(-((z-zr)/.46)**2)*(fl+ha*np.clip((t-.35)/.4,0,1)*(1-np.clip((t-.9)/.1,0,1)*.5))*np.sin(np.pi*min(1,t*.8+.1)); u=t-tc; rid=np.where(u<0,np.exp(u/.10),np.exp(-u/.045)); d=d+ws*(scv*np.exp(-((t-.44)/.15)**2)*win-crs*rid*lng*np.clip(ws,0,1)); x=lp[:,0]-N[:,0]*d+ws*g; zz=z-N[:,1]*d; x[0]=x[-1]=0
        rows.append(np.stack([x,yb+(ysh-yb)*t,zz],1)); part.append(0);tv.append(t)
    edge=rows[-1]; NR=16; rf=S.get('ridge',.012)
    for r in np.linspace(0,1,NR+1)[1:]**1.6:
        cz=np.clip(edge[:,2],-hl+.55,hl-.40); x=edge[:,0]*(1-r); zz=edge[:,2]+(cz-edge[:,2])*r**1.3; H0=top(zz); y=edge[:,1]+(H0-edge[:,1])*np.sqrt(np.clip(1-(1-r)**2.6,0,1)); q=(x/W-np.interp(zz,[-hl,-hl+1.5],[.30,.62])); y=y+S.get('crest',.02)*np.exp(-((x/W-.80)/.11)**2)*(np.exp(-((zz-zf)/.42)**2)+.8*np.exp(-((zz-zr)/.40)**2))*min(1,r*5)+S.get('dome',.014)*np.clip(1-(x/(.52*W))**2,0,1)*np.clip((zz+hl-.15)/.35,0,1)*(zz<S['cab'][0]+.25)*np.clip((S['cab'][0]+.25-zz)/.3,0,1); y=y+rf*np.exp(-(q/.05)**2)*np.clip((zz+hl-.1)/.3,0,1)*(zz<0) ; rows.append(np.stack([x,y,zz],1)); part.append(1);tv.append(1+r)
    def pl(col,y,sg):
        a=np.array([r[col] for r in rows[:NT]]); yy=np.linspace(y-.055,y+.055,5); z=np.interp(yy,a[:,1],a[:,2]*sg); return [round(float(y),3),round(float(sg*(z.max()+.012)),3)]
    S=dict(S,_lp=(lp,N),_z=lambda y,sg:pl(0 if sg<0 else -1,y,sg)[1]-sg*.012)
    pf=S.get('pfy',S['fy']-.235);pr=S.get('pry',S['ry']-.17)
    ws_=S['win']; d2=ws_[0][1][0]+.035; d3=S['zr']-S['R']*.45 if len(ws_)>2 else 9.
    if len(ws_)<3 and 'd3v' not in S: d2+=.10
    d3=S.get('d3v',d3)
    SP[id]=dict(L=S['L'],W=S['W'],H=S['H'],R=R,zf=zf,zr=zr,d1=round(zf+R+.13,3),d2=round(float(d2),3),d3=round(d3,3),pf=pl(0,pf,-1),pr=pl(-1,pr,1),hood=round(S['cab'][0],3),boot=round(S['cab'][3],3),belt=round(float(top(0.)),3),px=S.get('px',0.))
    G=np.array(rows); q=gridq(len(rows),M); n=normals(G,q,False)
    if n[(NT//2)*M+M//2,0]<0:q=q[:,::-1];n=-n
    V=np.zeros((len(rows)*M,K)); V[:,:3]=G.reshape(-1,3);V[:,3:6]=n;V[:,6]=np.tile(Sf,len(rows));V[:,7]=np.tile(Sr,len(rows));V[:,8]=np.repeat(tv,M);V[:,10]=np.clip(S.get('ao0',.45)+(1-S.get('ao0',.45))*(V[:,1]-.1)/.35,0,1); T=V[q]
    ar=np.linalg.norm(np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3]),axis=1);T=T[ar>1e-9]
    # drop hidden deck under the cabin
    za,zb,zc,zd=S['cab']; wb=S.get('wb',.90)*W; wt=S.get('wt',.70)*W; c=T[:,:,:3].mean(1); T=T[~((c[:,2]>za+.45)&(c[:,2]<zd-.45)&(c[:,0]<wb-.16)&(T[:,:,8].min(1)>1.02))]
    # wheel arches
    Ra=R+S.get('gap',.045); li=LinearNDInterpolator(V[:NT*M][:,[2,1]],V[:NT*M,0])
    for zw in(zf,zr):
        I,T=poly_cut(T,circ(zw,R+.005,Ra,44),2,1,lambda t:t[:,:,0].mean(1)>W*.5)
        a=np.linspace(-.35,np.pi+.35,46); py=R+.005+Ra*np.sin(a);pz=zw+Ra*np.cos(a); k=py>float(bot(zw))-.01; a,py,pz=a[k],py[k],pz[k]; px=li(pz,py); ok=~np.isnan(px); px=np.interp(np.arange(len(px)),np.arange(len(px))[ok],px[ok])
        lip=S.get('arch','paint'); o=np.stack([px+.004,py,pz],1)
        cc=np.array([0,R+.005,zw]); 
        def rg(dx,rr): return np.stack([px+dx,cc[1]+(py-cc[1])*rr,cc[2]+(pz-cc[2])*rr],1)
        P.grid(np.array([rg(-.07,.962),rg(.002,.975),rg(.008,.99),rg(.004,1.02),rg(-.012,1.035)])[::-1],lip if lip!='paint' else 'paint',way=(1,0,0))
        if lip!='paint': P.grid(np.array([rg(.010,.985),rg(.016,1.02),rg(.013,1.09),rg(-.02,1.13)])[::-1],lip,way=(1,0,0))
        P.grid(np.array([np.stack([np.minimum(px-.045,W-.02),cc[1]+Ra*.968*np.sin(a),cc[2]+Ra*.968*np.cos(a)],1),np.stack([np.full(len(a),W-.46),cc[1]+Ra*1.03*np.sin(a),cc[2]+Ra*1.03*np.cos(a)],1),np.stack([np.full(len(a),W-.46),np.full(len(a),cc[1]),np.full(len(a),cc[2])],1)]),'matte',both=True)
    fm=lambda t:(t[:,:,2].mean(1)<zf+.1)&(t[:,:,8].max(1)<1.25); rm=lambda t:(t[:,:,2].mean(1)>zr-.1)&(t[:,:,8].max(1)<1.25)
    def region(T,poly,mat,dep=0.,ca=6,mask=None,frame=None,sub=()):
        if frame: F,T=poly_cut(T,grow(poly,frame[0]),ca,1,mask); I,F=poly_cut(F,poly,ca,1); P.add(F,frame[1])
        else: I,T=poly_cut(T,poly,ca,1,mask)
        push=lambda Q:np.concatenate([Q[:,:,:3]-Q[:,:,3:6]*dep,Q[:,:,3:]],2)
        if dep and len(I): _,Wl=inset(I,dep); WB=Wl[:,::-1].copy(); WB[:,:,3:6]*=-1; wm='paint' if mat=='paint' else 'matte'; P.add(Wl,wm); P.add(WB,wm)
        for sp,sm in sub:
            J,I=poly_cut(I,sp,ca,1); P.add(push(J),sm)
        I=push(I)
        P.add(I,mat); return T
    for r in S['design'](S,hl,W): 
        kw=dict(r[2]) if len(r)>2 else {}; rr=kw.pop('r',.022); r=(rnd(r[0],rr) if rr and len(r[0])<12 else r[0],r[1]); rearq=kw.pop('rear',False); T=region(T,r[0],r[1],ca=7 if rearq else 6,mask=rm if rearq else fm,**kw)
    for v in S.get('vents',[]): T=region(T,rnd(v[0],.012),v[1],ca=2,mask=lambda t:(t[:,:,0].mean(1)>.6*W)&(t[:,:,8].max(1)<1.02),**(dict(v[2]) if len(v)>2 else {}))
    # lower cladding / sills
    I,T=cut(T,lambda t:(bot(t[:,:,2])+S.get('sill',.075))-t[:,:,1]); P.add(I,S.get('sillmat','satin'))
    P.add(T,'paint')
    # door handles
    for zh in S.get('handles',()):
        yh=float(top(zh))-S.get('hdrop',.155); x=float(li(zh,yh)); P.box((x+.012,yh,zh),(.012,.013,.085),S.get('handmat','paint'))
    # greenhouse -----------------------------------------------------
    roof=curve(S['roof']); k=np.arange(11); MM=101; U=np.linspace(0,10,MM); cr=S.get('scr',.20); br=S.get('bkr',.12)
    g0=[(0,za),(.42*wb,za+.03),(.76*wb,za+cr*.62),(.95*wb,za+cr*1.75),(wb,za+.75),(wb,(za+zd)/2),(wb*.995,zd-.62),(.96*wb,zd-br*2.4),(.80*wb,zd-br*.75),(.45*wb,zd-.015),(0,zd)]
    g1=[(0,zb),(.44*wt,zb+.015),(.80*wt,zb+.055),(.97*wt,zb+.20),(wt,zb+.42),(wt*1.005,(zb+zc)/2),(wt*.995,zc-.40),(.965*wt,zc-.17),(.82*wt,zc-.05),(.46*wt,zc-.008),(0,zc)]
    A=smooth_loop(g0,U);B=smooth_loop(g1,U); A[[0,-1],0]=0;B[[0,-1],0]=0; rows=[];tv=[]; y0=top(A[:,1])-S.get('sink',.055); y1=roof(B[:,1])-.045; sn=np.gradient(A,axis=0);sn/=np.linalg.norm(sn,axis=1,keepdims=True);nn=np.stack([sn[:,1],-sn[:,0]],1); bul=S.get('bulge',.028)
    for t in np.linspace(0,1,22):
        b=bul*np.sin(np.pi*t); xz=A+(B-A)*t+nn*b; xz[[0,-1],0]=0; rows.append(np.stack([xz[:,0],y0+(y1-y0)*t,xz[:,1]],1)); tv.append(t)
    e=rows[-1]
    for r in np.linspace(0,1,13)[1:]**1.7:
        cz=np.clip(e[:,2],zb+.35,zc-.35); x=e[:,0]*(1-r); zz=e[:,2]+(cz-e[:,2])*r**1.3; y=e[:,1]+(roof(zz)-e[:,1])*np.sqrt(1-(1-r)**2.6); rows.append(np.stack([x,y,zz],1)); tv.append(1+r)
    G=np.array(rows); q=gridq(len(rows),MM); n=normals(G,q,False); mid=10*MM+MM//2
    if n[mid,0]<0:q=q[:,::-1];n=-n
    V=np.zeros((len(rows)*MM,K)); V[:,:3]=G.reshape(-1,3);V[:,3:6]=n;V[:,6]=np.tile(U,len(rows));V[:,8]=np.repeat(tv,MM);V[:,9]=1;V[:,10]=1; V[:,7]=V[:,2]; T=V[q]; ar=np.linalg.norm(np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3]),axis=1);T=T[ar>1e-9]
    lo=S.get('lo',.13); hi=S.get('hi',.93)
    fs=lambda t:(t[:,:,3].mean(1)<.90)&(t[:,:,5].mean(1)<0); rs=lambda t:(t[:,:,3].mean(1)<.80)&(t[:,:,5].mean(1)>0); sd=lambda t:t[:,:,3].mean(1)>.45
    ws_=[(-.1,lo-.02),(S.get('ws0',.925)*wb,lo-.02+.06),(S.get('ws1',.915)*wt,hi+.01),(-.1,hi+.03)]; I,T=poly_cut(T,ws_,0,8,fs); P.add(I,'glass')
    bl=S.get('bl',[(-.1,lo+.02),(.80*wb,lo+.05),(.82*wt,.90),(-.1,.92)]); 
    if bl: F,T=poly_cut(T,grow(bl,.02),0,8,lambda t:(t[:,:,3].mean(1)<.88)&(t[:,:,5].mean(1)>0)&(t[:,:,2].mean(1)>zd+(zc-zd)*np.clip(t[:,:,8].mean(1),0,1)-.17)); I,F=poly_cut(F,bl,0,8); P.add(F,S.get('blframe','gloss')); P.add(I,'glass')
    for w in S['win']:
        F,T=poly_cut(T,grow([(a,b) for a,b in w],.016),2,8,sd); I,F=poly_cut(F,w,2,8); P.add(F,S.get('frame','gloss')); P.add(I,'glass')
    if S.get('roofmat'): I,T=cut(T,lambda t:t[:,:,8]-1.0); P.add(I,S['roofmat'])
    P.add(T,'paint')
    # mirrors: body, glass, arm, turn light
    zm=S.get('zm',za+.62); ym=float(top(zm))+.10; xm=wb+.10; P.loft([((xm+.01,ym,zm-.075),.02,.02,1.),((xm+.012,ym+.002,zm-.06),.075,.045,.8),((xm+.012,ym+.004,zm-.01),.105,.066,.75),((xm+.012,ym+.004,zm+.05),.112,.073,.7)],S.get('mirmat','paint'),18); P.loft([((xm+.012,ym+.004,zm+.05),.112,.073,.7),((xm+.012,ym+.004,zm+.052),.001,.001,1)],S.get('mirglass','glass'),18); P.tube([(wb-.05,ym-.07,zm),(xm-.02,ym-.035,zm)],.018,'gloss')
    P.add(np.zeros((0,3,K)),'gloss'); 
    # underbody
    P.box((0.0,.30,(zf+zr)/2),(W-.42,.10,hl-.62),'matte'); P.box((0,.26,0),(W-.14,.07,(zr-zf)/2-R-.10),'matte')
    S['extra'](P,S,hl,W,top,roof,li) if 'extra' in S else None
    P.mirror(); r=P.write('car_'+id); print(id,r,sum(r))
# ---------------------------------------------------------------- styling
def rect(a0,a1,y0,y1): return [(a0,y0),(a1,y0),(a1,y1),(a0,y1)]
def tips(P,x,y,z,r=.050,n=1,sq=1.,mat='dark'):
    for i in range(n): xx=x+i*(r*2.35); P.lathe([(0,r*.80),(.0,r),(.13,r*.97)][::-1],mat,(xx,y,z-.10),'z',18); P.lathe([(.02,.001),(.02,r*.82),(.13,r*.86)],'matte',(xx,y,z-.10),'z',18,both=True)
def badge(P,y,z,s,r=.045):
    P.lathe([(0,r),(.008,r*.96),(.010,.001)] if s>0 else [(0,.001),(0,r*.96),(.008,r)],'chrome',(0,y,z),'z',20,way=(0,0,-1) if s<0 else (0,0,1))
def rear_gt(S,hl,W):
    r=S['ry']; b=S.get('rb',.44); L=S.get('bar',1); o=[]
    if L: o.append(([(-.1,r-.012),(.44,r-.012),(.44,r+.014),(-.1,r+.014)],'gloss',dict(rear=True,r=0,dep=.006,sub=[(rect(-.1,.46,r-.002,r+.005),'tailb')])))
    o.append(([(.40,r-.064),(.86,r-.060),(1.10,r-.006),(1.17,r+.054),(.88,r+.050),(.40,r+.028)],'gloss',dict(rear=True,dep=.016,sub=[([(.42,r+.006),(.87,r+.026),(1.12,r+.034),(1.145,r+.046),(.87,r+.042),(.42,r+.020)],'tailb'),([(.42,r-.056),(.86,r-.052),(1.07,r-.006),(1.085,r+.010),(.86,r-.034),(.42,r-.038)],'tailb'),([(.43,r-.032),(.86,r-.028),(1.09,r+.016),(1.10,r+.026),(.86,r+.018),(.43,r-.002)],'tail')])))
    o.append(([(-.1,r-.255),(.29,r-.255),(.33,r-.120),(-.1,r-.120)],'paint',dict(rear=True,dep=.020,r=.03)))
    o.append(([(-.1,.17),(.70,.17),(1.02,.30),(1.06,b),(.90,b-.035),(.66,b-.075),(-.1,b-.075)],'satin',dict(rear=True,dep=.020,r=.05,sub=[(rnd([(.76,.30),(.98,.32),(1.00,b-.035),(.78,b-.075)],.02),'mesh'),(rnd([(-.1,.29),(.34,.29),(.34,b-.10),(-.1,b-.10)],.02),'mesh')])))
    return o
def lamp_gt(y,k=0.):
    return ([(.50,y-.030),(.70,y-.046),(.96,y+.000),(1.24,y+.098),(1.27,y+.126),(.98,y+.092),(.66,y+.040),(.50,y+.012)],'gloss',dict(dep=.018,r=.03,frame=(.006,'gloss'),sub=[(circ(.70,y-.003,.020,14),'head'),(circ(.70,y-.003,.031,18),'chrome'),(circ(.82,y+.018,.019,14),'head'),(circ(.82,y+.018,.030,18),'chrome'),([(.56,y+.010),(.67,y+.030),(.98,y+.080),(1.24,y+.114),(1.24,y+.120),(.98,y+.087),(.66,y+.036),(.56,y+.016)],'drl'),([(.95,y+.036),(1.12,y+.080),(1.12,y+.084),(.95,y+.041)],'amber')]))
def d_gt(S,hl,W): # Corniche: wide oval mouth low in the nose, swept lamps
    y=S['fy']; g=S.get('grille','slats')
    return [([(-.1,y-.255),(.40,y-.250),(.60,y-.185),(.62,y-.130),(.44,y-.070),(-.1,y-.055)],g,dict(dep=.050,r=.07,frame=(.013,S.get('gfr','gloss')))),lamp_gt(y),
     ([(.72,y-.335),(1.04,y-.315),(1.10,y-.135),(1.00,y-.125),(.80,y-.215)],'mesh',dict(dep=.045,r=.04,frame=(.009,'gloss'))),
     ([(-.1,y-.375),(.60,y-.375),(.64,y-.300),(.50,y-.290),(-.1,y-.292)],'mesh',dict(dep=.03,r=.03,frame=(.010,'gloss')))]+rear_gt(S,hl,W)
def d_lux(S,hl,W): # El Bahdja / Atlas: upright grille with vertical bars, chrome surround
    y=S['fy']; w=S.get('gw',.44)
    return [([(-.1,y-.190),(w-.02,y-.190),(w+.055,y-.120),(w-.01,y+.030),(-.1,y+.040)],'bars',dict(dep=.045,r=.05,frame=(.013,'chrome'))),
     ([(w+.10,y-.040),(.76,y-.050),(1.02,y-.004),(1.18,y+.070),(1.16,y+.098),(.92,y+.078),(w+.10,y+.036)],'gloss',dict(dep=.016,r=.03,frame=(.005,'gloss'),sub=[(circ(.66,y-.006,.019,14),'head'),(circ(.66,y-.006,.030,18),'chrome'),(circ(.78,y+.004,.019,14),'head'),(circ(.78,y+.004,.030,18),'chrome'),([(.58,y+.024),(.90,y+.060),(1.14,y+.084),(1.14,y+.091),(.90,y+.070),(.58,y+.032)],'drl'),([(1.00,y+.012),(1.13,y+.062),(1.13,y+.069),(1.00,y+.020)],'amber')])),
     ([(.60,y-.330),(1.02,y-.320),(1.08,y-.150),(.94,y-.165),(.66,y-.235)],'mesh',dict(dep=.040,r=.03,frame=(.010,'gloss'))),
     ([(-.1,y-.345),(.52,y-.345),(.48,y-.245),(-.1,y-.245)],'mesh',dict(dep=.035,r=.03,frame=(.008,'gloss')))]+rear_gt(S,hl,W)
def d_super(S,hl,W): # Fennec: split nose with huge corner intakes
    y=S['fy']
    return [([(.36,y-.300),(1.02,y-.290),(1.10,y-.100),(.86,y-.085),(.44,y-.190)],'mesh',dict(dep=.060,r=.04,frame=(.012,'gloss'))),([(-.1,y-.320),(.28,y-.320),(.34,y-.235),(-.1,y-.215)],'mesh',dict(dep=.05,r=.03,frame=(.010,'gloss'))),lamp_gt(y-.01)]+rear_gt(S,hl,W)
def d_golf(S,hl,W): # compact hatch: thin nose slot with light bar, big honeycomb bumper
    y=S['fy'];r=S['ry'];gt=S.get('sport_')
    L=[([(-.1,y-.028),(.47,y-.028),(.47,y+.018),(-.1,y+.018)],'gloss',dict(dep=.010,sub=[(rect(-.1,.48,y+.004,y+.011),'drl')]+([(rect(-.1,.48,y-.018,y-.010),S['line'])] if gt else [(rect(-.1,.48,y-.018,y-.012),'chrome')]))),
     ([(.47,y-.050),(.80,y-.052),(1.06,y+.010),(1.20,y+.075),(.98,y+.058),(.47,y+.022)],'gloss',dict(dep=.012,sub=[([(.49,y+.008),(.96,y+.044),(1.17,y+.066),(1.17,y+.074),(.96,y+.054),(.49,y+.017)],'drl'),(circ(.62,y-.018,.026,14),'head'),(circ(.74,y-.014,.026,14),'head'),([(.84,y-.030),(1.0,y+.006),(1.0,y+.018),(.84,y-.012)],'drl')])),
     ([(-.1,y-.345),(.70,y-.345),(.84,y-.27),(.72,y-.160),(-.1,y-.150)],'mesh',dict(dep=.040,frame=(.014,'gloss'))),
     ([(-.1,r-.035),(.30,r-.035),(.30,r-.030),(-.1,r-.030)],'gloss',dict(rear=True)),
     ([(.36,r-.080),(.92,r-.080),(1.10,r-.050),(1.13,r+.070),(.92,r+.055),(.36,r+.030)],'refl',dict(rear=True,dep=.008,sub=[([(.38,r+.004),(.92,r+.026),(1.10,r+.044),(1.10,r+.058),(.92,r+.042),(.38,r+.020)],'tailb'),([(.80,r-.066),(.92,r-.066),(1.07,r-.040),(1.075,r-.020),(.92,r-.044),(.80,r-.046)],'tailb'),([(.40,r-.066),(.70,r-.066),(.76,r-.030),(.40,r-.030)],'tail')])),
     ([(-.1,.20),(1.0,.20),(1.06,.40),(.86,.425),(.72,.475),(-.1,.475)],'satin',dict(rear=True,dep=.016,r=.03)),(rect(.80,1.02,.455,.472),'refl',dict(rear=True))]
    if gt: 
        for i,(a,b) in enumerate(((.70,-.225),(.755,-.225),(.7275,-.265),(.67,-.265),(.70,-.305))): pass
        L.insert(2,([(.80,y-.30),(.96,y-.29),(1.00,y-.20),(.90,y-.18)],'gloss',dict(dep=.02,sub=[(rect(.86,.93,y-.235,y-.225),'drl')])))
    return L
def d_suv(S,hl,W):
    y=S['fy'];r=S['ry']
    return [([(-.1,y-.14),(.46,y-.14),(.50,y-.09),(.46,y+.055),(-.1,y+.055)],'slats',dict(dep=.035,frame=(.016,'chrome'))),
     ([(.52,y-.045),(.80,y-.045),(1.00,y-.005),(1.02,y+.070),(.80,y+.055),(.52,y+.052)],'gloss',dict(dep=.014,sub=[([(.53,y+.036),(.80,y+.042),(1.0,y+.054),(1.0,y+.064),(.80,y+.052),(.53,y+.047)],'drl'),(circ(.62,y-.004,.030,14),'head'),(circ(.75,y-.002,.030,14),'head')])),
     ([(-.1,y-.40),(.66,y-.40),(.60,y-.25),(-.1,y-.25)],'mesh',dict(dep=.035,frame=(.03,'satin'))),(circ(.80,y-.30,.045,16),'drl',dict(dep=.02,frame=(.018,'gloss'))),
     ([(.66,r-.16),(.92,r-.16),(1.04,r-.12),(1.04,r+.12),(.90,r+.12),(.66,r+.10)],'refl',dict(rear=True,dep=.010,sub=[([(.86,r-.13),(.90,r-.13),(.90,r+.10),(.86,r+.10)],'tailb'),(rect(.68,.86,r+.055,r+.075),'tailb'),(rect(.68,.86,r-.12,r-.10),'tail')])),
     ([(-.1,.36),(.98,.36),(.98,.50),(-.1,.50)],'satin',dict(rear=True,dep=.006))]
def ex_common(lip=False,wing=0,tipn=1,tipx=.52,fin=True,strip=None):
    def f(P,S,hl,W,top,roof,li):
        if fin: z=S['cab'][2]-.22; y=float(roof(z)); P.grid([[(0,y-.01,z-.09),(0,y-.01,z+.08)],[(.012,y+.006,z-.06),(.016,y+.006,z+.08)],[(.004,y+.045,z+.045),(.004,y+.048,z+.08)],[(0,y+.05,z+.05),(0,y+.05,z+.08)]],'paint',both=True)
        tips(P,tipx,.285,hl-.075,.043,tipn)
        yb_=S['fy']+S.get('bdy',-.09); badge(P,yb_,S['_z'](yb_,-1)-.006,-1); yb_=S['ry']+S.get('rby',.055); badge(P,yb_,S['_z'](yb_,1)+.001,1,.034) if yb_<3 else None
        if lip: y=float(top(hl-.16)); xs=np.linspace(0,W*.80,14); c=lambda x:hl-.10-.16*(x/W)**3; P.grid([[(x,y-.02,c(x)-.17) for x in xs],[(x,y+.012,c(x)-.05) for x in xs],[(x,y+.036,c(x)+.022) for x in xs],[(x,y+.030,c(x)+.026) for x in xs],[(x,y-.02,c(x)) for x in xs]][::-1],lip,both=True)
        if wing:
            y=float(top(hl-.30)); xs=np.linspace(0,W*.88,16); 
            P.grid([[(x,y+wing+.018*(1-(x/W)**4),hl-.36) for x in xs],[(x,y+wing+.045,hl-.26) for x in xs],[(x,y+wing+.060,hl-.10) for x in xs],[(x,y+wing+.052,hl-.10) for x in xs],[(x,y+wing+.015,hl-.24) for x in xs],[(x,y+wing+.018*(1-(x/W)**4),hl-.36) for x in xs]][::-1],'gloss',both=True)
            P.box((W*.88,y+wing+.02,hl-.23),(.006,.045,.115),'gloss'); P.grid([[(W*.45,y-.05,hl-.36),(W*.45,y-.05,hl-.18)],[(W*.50,y+wing+.02,hl-.31),(W*.50,y+wing+.03,hl-.18)]],'gloss',both=True)
        # front splitter and side skirt blades
        if S.get('kit'):
            lp,N=S['_lp']; k=(lp[:,1]<S['zf']-S['R']-.10); a,n=lp[k],N[k]; rw=lambda o,y:np.stack([np.maximum(a[:,0]+n[:,0]*o,0),np.full(len(a),y),a[:,1]+n[:,1]*o],1); P.grid(np.array([rw(-.26,.172),rw(-.062,.172),rw(-.054,.181),rw(-.062,.192),rw(-.26,.215)]),'satin',both=True)
            k=(lp[:,1]>S['zf']+S['R']+.09)&(lp[:,1]<S['zr']-S['R']-.09); a,n=lp[k],N[k]; P.grid(np.array([rw(-.22,.158),rw(-.062,.158),rw(-.052,.168),rw(-.060,.184),rw(-.14,.225)]),'satin',both=True)
            for x in(.10,.27): P.box((x,.300,hl-.13),(.006,.055,.075),'matte')
        if strip: 
            for x in np.linspace(.05,.33,2): pass
    return f
def win3(S,b1,b2=None,qa=None,p=.035,lo=.13,hi=.90,a=.52,e=.40,slope=.10,ec=.26):
    """side windows in (z,t): between the A pillar and the C pillar"""
    za,zb,zc,zd=S; A0=za+a;A1=zb+.30;C0=zd-e;C1=zc-ec; at=lambda t,u,v:u+(v-u)*t; o=[]; sp=[b for b in(b1,b2) if b is not None]; L=(at(lo,A0,A1),at(hi,A0,A1))
    for b in sp: o.append([L_ for L_ in((L[0],lo),(b-p,lo),(b-p+slope*.25,hi),(L[1],hi))]); L=(b+p,b+p+slope*.25)
    o.append([(L[0],lo),(at(lo,C0,C1),lo+.02),(at(hi-.04,C0,C1),hi-.04),(at(hi-.04,C0,C1)-.10,hi),(L[1],hi)]); return o
C={}
vent=lambda z0,y0,y1,s=.10:[([(z0,y0),(z0+.05,y0),(z0+s+.05,y1),(z0+s-.02,y1)],'gloss',dict(dep=.022))]
gts=[(0,.10),(.07,.060),(.13,.026),(.24,.020),(.42,.012),(.58,.004),(.70,.000),(.80,.012),(.90,.036),(1,.090)]
c=(-.98,-.22,.62,1.98); C['corniche']=dict(L=4.62,W=1.96,H=1.31,R=.362,zf=-1.44,zr=1.36,fy=.655,ry=.80,rb=.575,top=[(-2.31,.600),(-2.05,.735),(-1.5,.835),(-1.0,.895),(-.3,.915),(.5,.930),(1.2,.965),(1.75,.955),(2.10,.930),(2.31,.965)],roof=[(-.5,1.16),(-.22,1.245),(.12,1.302),(.40,1.290),(.62,1.255),(1.0,1.16)],cab=c,win=win3(c,.62,None,e=.80,a=.44,hi=.88),wt=.645,wb=.835,haunch=.085,flare=.045,crest=.030,crease=.016,scal=.030,dome=.020,ridge=.016,side=gts,handles=[.40],design=d_gt,extra=ex_common(None,0,2,.60),kit=1,nose=.55,gap=.028,vents=vent(-.98,.42,.66),px=0,bdy=-.02,rby=.055,pfy=.335,pry=.615,frame='gloss')
c=(-1.12,-.40,.58,2.02); C['fennec']=dict(L=4.50,W=2.02,H=1.20,R=.365,zf=-1.38,zr=1.36,fy=.585,ry=.80,rb=.57,top=[(-2.25,.50),(-1.95,.66),(-1.4,.785),(-1.0,.830),(-.2,.86),(.6,.90),(1.35,.955),(1.9,.95),(2.12,.935),(2.25,.955)],roof=[(-.6,1.07),(-.40,1.13),(0,1.195),(.35,1.185),(.58,1.15),(1,1.07)],cab=c,win=win3(c,.44,None,e=.95,a=.50,hi=.88),wt=.62,wb=.83,haunch=.10,flare=.055,crest=.040,crease=.018,scal=.050,dome=.012,ridge=.02,side=gts,handles=[.24],design=d_super,extra=ex_common(None,.075,2,.46),kit=1,nose=.60,gap=.026,mirmat='gloss',vents=[([(.52,.40),(.80,.44),(.98,.80),(.86,.80)],'mesh',dict(dep=.05,frame=(.008,'gloss')))],bdy=-.05,pfy=.27,pry=.62)
c=(-1.04,-.24,.92,2.06); C['bahdja']=dict(L=4.94,W=1.91,H=1.43,R=.365,zf=-1.52,zr=1.47,fy=.68,ry=.83,rb=.53,top=[(-2.47,.705),(-2.2,.80),(-1.6,.895),(-1.05,.945),(-.3,.965),(.8,.980),(1.5,1.005),(2.0,.995),(2.30,.975),(2.47,.990)],roof=[(-.5,1.30),(-.24,1.365),(.2,1.425),(.6,1.415),(.92,1.375),(1.3,1.30)],cab=c,win=win3(c,.22,1.10,e=.60,a=.46,hi=.89),wt=.685,wb=.865,haunch=.050,flare=.030,crest=.022,crease=.014,scal=.022,dome=.018,side=gts,handles=[.0,.90],handmat='chrome',frame='chrome',design=d_lux,extra=ex_common(None,0,2,.58),nose=.42,gap=.030,kit=1,bdy=-.075,pfy=.44,pry=.64)
c=(-1.03,-.34,1.50,2.00); golf=dict(L=4.29,W=1.79,H=1.47,R=.330,zf=-1.29,zr=1.35,fy=.695,ry=.885,crest=.010,scal=.024,crease=.017,tc0=.74,gap=.030,top=[(-2.145,.735),(-1.95,.815),(-1.55,.900),(-1.0,.965),(-.3,.985),(.8,.995),(1.6,1.0),(2.145,.99)],roof=[(-.7,1.35),(-.42,1.405),(0,1.46),(.5,1.465),(1.0,1.445),(1.40,1.405),(1.7,1.38)],cab=c,win=win3(c,.12,None,e=.93,ec=.52,a=.58,hi=.90),d3v=1.17,wt=.705,wb=.895,haunch=.02,flare=.025,handles=[-.10,.74],design=d_golf,nose=.36,bkr=.08,bdy=-.004,rbz=.012,rby=.10,drop=[(-2.145,.075),(-1.4,.07),(0,.05),(2.145,.05)],bl=[(-.1,.30),(.655,.32),(.525,.86),(-.1,.88)],rear=[(0,.17),(.12,.09),(.22,.012),(.42,.0),(.50,.028),(.60,.040),(.80,.034),(1,.045)])
def ex_golf(tipn,tipx):
    g=ex_common(None,0,tipn,tipx)
    def f(P,S,hl,W,top,roof,li):
        g(P,S,hl,W,top,roof,li); zc=S['cab'][2]; y=float(roof(zc)); xs=np.linspace(0,.66*W*1.02,14); P.grid([[(x,y-.012-.03*(x/W)**3,zc-.10) for x in xs],[(x,y-.004-.04*(x/W)**3,zc+.06) for x in xs],[(x,y-.020-.04*(x/W)**3,zc+.20-.05*(x/W)**2) for x in xs],[(x,y-.035-.04*(x/W)**3,zc+.20-.05*(x/W)**2) for x in xs],[(x,y-.075-.04*(x/W)**3,zc+.06) for x in xs]][::-1],S.get('spmat','paint'),both=True); P.box((0,y-.034,zc+.195-.004),(.17,.005,.006),'tailb')
    return f
C['golf']=dict(golf,extra=ex_golf(1,.50)); C['golfgti']=dict(golf,extra=ex_golf(1,.50),sport_=1,line='red',kit=1,spmat='gloss',mirmat='gloss',R=.332); C['golfr']=dict(golf,extra=ex_golf(2,.42),sport_=1,line='blue',kit=1,spmat='gloss',mirmat='chrome',R=.335,flare=.032)
c=(-1.00,-.34,1.30,1.84); C['nour']=dict(golf,L=3.98,W=1.73,H=1.49,R=.305,zf=-1.20,zr=1.28,fy=.70,ry=.90,top=[(-1.99,.75),(-1.78,.83),(-1.4,.915),(-1.05,.965),(-.3,.98),(.8,1.0),(1.5,1.0),(1.99,.98)],roof=[(-.7,1.37),(-.40,1.425),(0,1.48),(.5,1.485),(1.0,1.455),(1.22,1.43),(1.6,1.39)],cab=c,win=win3(c,.08,.86,e=.40,a=.56),handles=[-.12,.66],design=lambda S,hl,W:d_suv(dict(S,fy=S['fy']-.02,ry=S['ry']-.02),hl,W),extra=ex_common(None,0,1,.48),drop=[(-1.99,.075),(0,.05),(1.99,.05)],bdy=-.06)
c=(-1.08,-.34,1.05,1.85); C['atlas']=dict(gw=.38,pfy=.45,pry=.68,rb=.50,crest=.012,gap=.034,L=4.54,W=1.80,H=1.46,R=.335,zf=-1.38,zr=1.33,fy=.69,ry=.86,top=[(-2.27,.74),(-2.0,.83),(-1.5,.91),(-1.08,.955),(-.3,.97),(.8,.99),(1.6,1.02),(2.0,1.02),(2.27,.97)],roof=[(-.5,1.36),(-.34,1.405),(.15,1.455),(.6,1.45),(1.05,1.40),(1.4,1.33)],cab=c,win=win3(c,.14,1.0,e=.46,a=.56),wt=.71,wb=.885,handles=[-.05,.80],design=d_lux,extra=ex_common(None,0,1,.52),frame='chrome',nose=.38)
def ex_taxi(P,S,hl,W,top,roof,li): ex_common(None,0,1,.52)(P,S,hl,W,top,roof,li); P.box((0,float(roof(.1))+.075,.1),(.24,.06,.075),'drl'); P.box((0,float(roof(.1))+.01,.1),(.28,.018,.09),'gloss'); P.box((W+.012,.62,.02),(.004,.05,.52),'gloss')
C['taxi']=dict(C['atlas'],extra=ex_taxi)
def ex_rally(P,S,hl,W,top,roof,li): ex_common(None,.10,2,.42,)(P,dict(S,bd=1),hl,W,top,roof,li); y=float(top(-1.4)); P.box((.0,y+.018,-1.40),(.22,.022,.13),'gloss'); 
C['wahrani']=dict(C['nour'],W=1.86,R=.33,flare=.05,haunch=.05,sport_=1,line='red',design=lambda S,hl,W:d_golf(dict(S,line='red',sport_=1,fy=.70,ry=.88),hl,W),kit=1,extra=ex_rally,mirmat='gloss',roofmat='gloss',bdy=-.004,fy=.70)
c=(-1.22,-.72,1.98,2.26); box_side=[(0,.07),(.10,.03),(.2,.02),(.45,.008),(.62,.0),(.72,.008),(.80,.0),(.9,.012),(1,.045)]
def ex_suv(P,S,hl,W,top,roof,li):
    ex_common(None,0,1,.60,fin=False)(P,S,hl,W,top,roof,li); r=lambda z:float(roof(z)); P.tube([(.60*W,r(-.5)-.01,-.55),(.62*W,r(-.3)+.045,-.42),(.62*W,r(1.4)+.05,1.5),(.60*W,r(1.7)-.01,1.68)],.016,'satin',8,24)
    for z in(-.25,.1,.45,.8,1.15): P.box((.31*W,r(z)+.075,z),(.32*W,.010,.022),'satin')
    P.tube([(.66*W,r(0)+.085,-.45),(.66*W,r(0)+.085,1.35)],.018,'satin'); P.lathe([(-.02,.001),(-.02,.30),(.06,.345),(.17,.345),(.20,.31),(.20,.001)],'satin',(0,1.0,hl+.05),'z',30); P.box((W+.012,.30,0.),(.035,.018,.80),'satin')
    P.box((0,.50,-hl-.03),(.52,.018,.03),'steel'); P.tube([(.36,.42,-hl-.02),(.36,.70,-hl-.045),(.0,.72,-hl-.05)],.022,'satin')
C['djurdjura']=dict(pfy=.60,L=4.72,W=1.95,H=1.87,R=.40,zf=-1.44,zr=1.42,fy=.93,ry=1.0,top=[(-2.36,1.02),(-2.1,1.09),(-1.6,1.14),(-1.2,1.17),(0,1.19),(1.4,1.20),(2.36,1.18)],bot=[(-2.36,.36),(-1.9,.30),(0,.31),(1.8,.32),(2.36,.40)],roof=[(-.9,1.77),(-.72,1.80),(-.2,1.855),(.8,1.87),(1.98,1.83),(2.3,1.8)],cab=c,win=win3(c,.02,.98,e=.40,a=.42,hi=.90),wt=.80,wb=.90,scr=.13,bkr=.05,nose=.22,handles=[-.14,.80],design=d_suv,extra=ex_suv,arch='satin',sill=.12,side=box_side,gap=.06,bl=[(-.1,.20),(.72,.22),(.76,.86),(-.1,.88)],hdrop=.17,rbz=-.02,bdy=-.04,rby=9,crest=.006,pry=.60)
c=(-1.18,-.62,.72,.98)
def ex_pick(P,S,hl,W,top,roof,li):
    ex_common(None,0,1,.60)(P,S,hl,W,top,roof,li); y=float(top(1.6)); P.box((0,y+.004,(1.10+hl)/2),(W-.17,.012,(hl-1.10)/2-.10),'matte'); P.box((W-.115,y+.012,(1.05+hl)/2),(.05,.018,(hl-1.05)/2-.04),'satin'); P.tube([(W*.70,y,1.18),(W*.66,y+.40,1.10),(0,y+.44,1.10)],.032,'satin',10,14); P.tube([(W*.68,y+.25,1.13),(W*.74,y+.02,1.85)],.026,'satin',10); P.box((0,.46,hl+.02),(W*.78,.05,.05),'satin'); P.box((W+.012,.33,-.15),(.035,.018,.72),'satin'); P.box((0,y+.46,1.09),(.42,.028,.03),'gloss'); P.box((0,y+.46,1.058),(.40,.018,.006),'drl')
C['sahra']=dict(C['djurdjura'],L=5.05,W=1.90,H=1.80,R=.39,zf=-1.56,zr=1.56,ry=.98,top=[(-2.52,.98),(-2.25,1.06),(-1.7,1.11),(-1.2,1.14),(0,1.15),(1.2,1.16),(2.52,1.15)],bot=[(-2.52,.36),(-2.0,.30),(0,.31),(1.9,.32),(2.52,.42)],roof=[(-.8,1.70),(-.62,1.74),(-.1,1.80),(.4,1.80),(.72,1.77),(1.,1.73)],cab=c,win=win3(c,-.02,None,e=.30,a=.42),wt=.79,wb=.90,handles=[-.18,.62],extra=ex_pick,bl=[(-.1,.16),(.66,.18),(.68,.84),(-.1,.86)],rbz=-.004,rby=-.10,fy=.90)
# ---------------------------------------------------------------- wheels (radius 1, width 1 along +x)
def wheel(name,style,rim='steel',tyre=.775,cal='red'):
    P=Part(); r=tyre; P.lathe([(-.5,r),(-.5,r+.03),(-.52,(r+1)/2),(-.49,.95),(-.42,.985),(-.30,1),(-.12,1),(-.11,.985),(-.07,.985),(-.06,1),(.06,1),(.07,.985),(.11,.985),(.12,1),(.30,1),(.42,.985),(.49,.95),(.52,(r+1)/2),(.5,r+.03),(.5,r)][::-1],'matte',seg=40); lip={'steel':'chrome'}.get(rim,rim)
    P.lathe([(.5,r+.005),(.52,r-.005),(.50,r-.035)],lip,seg=40,way=(1,0,0)); P.lathe([(.50,r-.035),(.36,r-.06),(-.45,r-.07)],lip,seg=40,inv=True); P.lathe([(.02,.001),(.02,.60)],'steel',seg=30,way=(1,0,0)); P.lathe([(-.1,.1),(-.1,r-.07)],'matte',seg=30,way=(1,0,0)); P.box((.05,.42,-.36),(.10,.20,.13),cal,R=[[1,0,0],[0,.74,.67],[0,-.67,.74]])
    n,wd,tw={'five':(5,.075,.0),'multi':(10,.030,.0),'twist':(9,.040,.30),'mesh':(20,.022,.20),'steelie':(6,.17,0),'ydouble':(7,.034,.0)}[style]
    ang=[2*np.pi*i/n for i in range(n)]
    if style=='multi': ang=[a+d for a in ang for d in(-.075,.075)]
    if style in('five','ydouble'): ang=[a+d for a in ang for d in((-.16,.16) if style=='five' else(-.13,.13))]
    for i,a in enumerate(ang):
        d=0
        if style in('five','ydouble'): d=(.16 if i%2 else -.16)*(.55 if style=='five' else .9)
        if style=='mesh': d=tw*(1 if i%2 else -1)*-1
        rows=[]
        for q in np.linspace(0,1,7):
            rad=.10+(r-.13)*q; aa=a+(tw*q if style=='twist' else(-d*(1-q) if style!='mesh' else d*(q-.5)*2)); x=.40+.08*q**2-.16*np.sin(np.pi*q)*(.7); w=wd*(1.25-.45*np.sin(np.pi*q)) ; u=np.array([0,np.cos(aa),np.sin(aa)]);v=np.array([0,-np.sin(aa),np.cos(aa)]); c=u*rad; X=np.array([1.,0,0]); rows.append([c-v*w+X*(x-.13),c-v*w+X*(x-.015),c-v*w*.72+X*x,c+v*w*.72+X*x,c+v*w+X*(x-.015),c+v*w+X*(x-.13)])
        P.grid(np.array(rows)[::-1],rim,way=(1,0,0))
    P.lathe([(.30,.17),(.40,.165),(.42,.14),(.42,.001)][::-1],rim,seg=20,way=(1,0,0)); P.lathe([(.42,.075),(.435,.07),(.435,.001)][::-1],'gloss',seg=16,way=(1,0,0))
    for i in range(5): a=2*np.pi*i/5+.3; P.lathe([(.41,.016),(.43,.014),(.43,.001)][::-1],'steel',(0,.115*np.cos(a),.115*np.sin(a)),seg=8,way=(1,0,0))
    # make every face point outward
    print(name,P.write('wh_'+name))
def job(k):
    if k in C: car(k,**C[k]); return dict(SP)
    MAT['gold']=(2,(.72,.48,.12,.75)); wheel(*dict(w0=('0','ydouble','dark'),w1=('1','multi','gloss'),w2=('2','mesh','gold'),w3=('3','twist','steel'),w4=('4','five','gloss'))[k]); return {}
if __name__=='__main__':
    from multiprocessing import Pool
    ids=sys.argv[1:] or list(C)+['w0','w1','w2','w3','w4']; old=json.load(open(OUT+'spec.json'))
    with Pool(3) as p: new={k:v for r in p.imap_unordered(job,ids) for k,v in r.items()}
    old.update(new); json.dump(old,open(OUT+'spec.json','w')); json.dump(old,open('/home/user/dz-drive-game/veh/spec.json','w'))
