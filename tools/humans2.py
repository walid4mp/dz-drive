# wardrobe: more CC0 MakeHuman garments, separate heads (4 faces each), accessories. Raw meshes for bake_humans.gd
import humans as H, sys, json, struct, numpy as np
from humans import *
FBX='/tmp/claude-0/s/467002195843/scratchpad/cmp/'
mj_=J('modifiers.json'); MD=un(rd('modifiers'),mj_['layout']); NM=[b['name'] for b in rig['bones']]; IX={n:i for i,n in enumerate(NM)}
def mod(p,n,w): i=np.cumsum(MD[n+':g'].astype(int))-1; p[i]+=MD[n+':d'].reshape(-1,3)*(w*mj_['quant'])
def both(p,g,n,s,w): [mod(p,f'{g}/{k}-{n}-{s}',w) for k in 'lr']
FACES={ # nose, chin, cheeks, lips, ears: small changes, the eyes and skull stay where they are so every hat and hair style fits
 1:[('nose/nose-scale-horiz-incr',.7),('nose/nose-volume-incr',.5),('chin/chin-width-incr',.8),('mouth/mouth-lowerlip-volume-incr',.6),('mouth/mouth-upperlip-volume-incr',.5)],
 2:[('nose/nose-hump-incr',.8),('nose/nose-scale-depth-incr',.5),('chin/chin-width-decr',.8),('chin/chin-prominent-incr',.6),('mouth/mouth-scale-horiz-decr',.4)],
 3:[('nose/nose-point-up',.6),('nose/nose-scale-vert-decr',.5),('chin/chin-prominent-decr',.5),('mouth/mouth-scale-horiz-incr',.6),('nose/nose-flaring-incr',.4)]}
PAIR={1:[('cheek','cheek-bones','decr',.6)],2:[('cheek','cheek-bones','incr',1.0),('ears','ear-wing','incr',.5)],3:[('cheek','cheek-bones','incr',.5),('ears','ear-scale','decr',.6)]}
class Fit:
    def __init__(s,tag,sex,race,mus,wei):
        s.tag=tag; s.cur=body(sex,race,mus,wei); s.g=s.cur[rig['cubes']['joint-ground']].mean(0)[1]; s.bs=B['source']; s.bt=B['indices'].reshape(-1,3).astype(int); s.buv=B['uv'].reshape(-1,2)*[1,-1]+[0,1]; s.tri=s.bs[s.bt]; s.bn=norms(s.cur,s.tri); s.dom=sj[np.arange(len(sj)),sw.argmax(1)]; s.del_={}; s.cl={}
        s.nk=s.jp('neck'); s.log=[]
    def jp(s,n): return s.cur[rig['cubes']['joint-'+n]].mean(0)
    def out(s,name,p,n,uv,j,w,t): write(f'{s.tag}_{name}',p,n,uv,j,w,t,s.g); s.log.append((name,len(t)))
    def rigid(s,name,P,t,wt,uv=None,flip=None):
        P=np.array(P,float);t=np.array(t,int); n=norms(P,t)
        if flip is not None and ((n*(P-flip)).sum(1).mean()<0): t=t[:,::-1]; n=-n
        W=wt(P) if callable(wt) else {wt:np.ones(len(P))}; j=np.zeros((len(P),4),int); w=np.zeros((len(P),4))
        for k,(b,x) in enumerate(W.items()): j[:,k]=IX[b]; w[:,k]=x
        s.out(name,P,n,P[:,[0,1]]/2 if uv is None else np.array(uv),j,w/w.sum(1,keepdims=True),t)
    def near(s,P): # nearest skin point: position and outward normal
        b=np.nonzero(~np.isin(s.dom,[i for i,n in enumerate(NM) if n.startswith(('hand','index','middle','ring','pinky','thumb','lowerarm','upperarm'))]))[0]; i=np.concatenate([((q[:,None]-s.cur[b][None])**2).sum(2).argmin(1) for q in np.array_split(P,max(1,len(P)//200))]); return s.cur[b][i],s.bn[b][i]
    def waist(s,p,n,j,w): # trousers and skirts lie close to the body at the top, so that every shirt covers them
        y0=s.jp('pelvis')[1]-1.15; k=p[:,1]>y0; b,m=s.near(p[k]); f=np.clip((p[k][:,1]-y0)/.45,0,1)[:,None]; d=((p[k]-b)*m).sum(1); q=p.copy(); q[k]=p[k]-m*(np.maximum(d-.05,0)[:,None])*f; return q
    def hem(s,p,n,j,w,gap=.23): # and the lower edge of a shirt or jacket stays clear of them
        y1=s.jp('pelvis')[1]+1.3; tor=np.isin(j[np.arange(len(j)),w.argmax(1)],[IX[x] for x in('pelvis','spine_01','spine_02','spine_03','thigh_l','thigh_r')]); k=(p[:,1]<y1)&tor; b,m=s.near(p[k]); f=np.clip((y1-p[k][:,1])/.7,0,1); d=((p[k]-b)*m).sum(1); q=p.copy(); q[k]=p[k]+m*(np.maximum(gap-d,0)*f)[:,None]; return q
    def garment(s,out,src,part=None,fn=None,infl=0.,drop=()):
        it=item(src); p,j,w=fit(it,s.cur); so=it['source']; tri=it['indices'].reshape(-1,3).astype(int); uv=it['uv'].reshape(-1,2); s3=so[tri]; c=comps(p,s3); tc=c[s3[:,0]]; keep=np.ones(len(tri),bool)
        for q in np.unique(tc):
            y=p[c==q][:,1]-s.g; k=(y.min(),y.max(),(tc==q).sum())
            if part=='low' and k[0]>=5 or part=='up' and k[0]<5 and k[1]<13 or any(d(k,p[c==q]) for d in drop): keep[tc==q]=0
        if part=='upcut': wy=s.jp('pelvis')[1]+.42; keep=(p[s3][:,:,1]>wy).all(1)
        tri=tri[keep];s3=s3[keep]; n=norms(p,s3)
        if infl: p=p+n*infl
        if fn: p=fn(p,n,j,w); n=norms(p,s3)
        s.del_[out]=it['delete']; s.cl[out]=(p,n,s3,j,w); s.out(out,p[so],n[so],np.stack([uv[:,0],1-uv[:,1]],1),j[so],w[so],tri); return p
    def patch(s,out,src,sel,off,uv=None): # copy of some faces of a garment or of the body, pushed outwards
        if src=='body': p,n,f,j,w=s.cur,s.bn,s.tri,sj,sw
        else: p,n,f,j,w=s.cl[src]
        m=sel(p[f].mean(1),n[f].mean(1),j[f[:,0]],p[f]); f=f[m]; q=f.ravel(); u,inv=np.unique(q,return_inverse=True); s.out(out,p[u]+n[u]*off,n[u],p[u][:,[0,1]]/2 if uv is None else uv(p[u]),j[u],w[u],inv.reshape(-1,3))
    def body(s):
        names=np.array(NM); headb=np.isin(names,['head','neck_01','eye_l','eye_r']); ht=headb[s.dom[s.tri]].all(1); nk=s.nk[1]; ht&=(s.cur[s.tri][:,:,1]>nk-.15).all(1)
        def hidden(hides,cov): 
            h=np.zeros(len(s.cur),bool)
            for x in hides: h[s.del_[x]]=1
            h[(s.cur[:,1]>nk-1.0)&(abs(s.cur[:,0])<.95)]=0; y=s.cur[s.tri].mean(1); js=sj[s.tri[:,0],0]; cv=np.array([n.startswith(cov) for n in NM]); return h[s.tri].any(1)|(cv[js]&((y[:,1]<nk-1.0)|((y[:,1]<nk-.35)&(abs(y[:,0])>.95))|((nm=='long')&(y[:,1]<nk-.55)&(abs(y[:,0])>.42))))
        leg=('thigh','calf','foot','ball','pelvis','spine')
        for nm,hd,cov in [('long',['hoodie','jeans','shoes'],leg+('upperarm','clavicle')),('short',['tee','jeans','shoes'],leg)]+([('dress',[],('pelvis','thigh')),('suit',['suit'],('pelvis','thigh'))] if s.tag=='f' else []):
            h=hidden(hd,cov)|ht
            if nm in('dress','suit'): 
                m=np.zeros(len(s.cur),bool); m[list(set(s.del_['summer'])&set(s.del_['even']))]=1; y=s.cur[s.tri].mean(1)[:,1]; h&=(y>s.g+6.4); h|=m[s.tri].all(1)&(nm=='dress')
                q=np.zeros(len(s.cur),bool); q[list(set.intersection(*[set(s.del_[x]) for x in('shoe_flat','shoe_black','shoe_run','shoes','shoe_brown')]))]=1; h|=q[s.tri].any(1)&(y<s.g+1.2)
            s.out('trunk_'+nm,s.cur[s.bs],s.bn[s.bs],s.buv,sj[s.bs],sw[s.bs],s.bt[~h])
        for k in range(4):
            c=s.cur.copy()
            for n,w in FACES.get(k,[]): mod(c,n,w)
            for g,n,d,w in PAIR.get(k,[]): both(c,g,n,d,w)
            n=norms(c,s.tri) if k else s.bn; s.out(f'head_{k}',c[s.bs],n[s.bs],s.buv,sj[s.bs],sw[s.bs],s.bt[ht])
            if k: d=np.abs(c-s.cur).max(1); print(s.tag,'face',k,'max move %.2f'%d.max(),'at the neck edge %.3f'%d[(abs(s.cur[:,1]-nk+.15)<.25)&headb[s.dom]].max())
def torus(C,U,V,r,nb=8,flat=None): # closed ring: centres C, frames U,V, radii r
    P=[];t=[]; N=len(C)
    for i in range(N):
        for b in range(nb): q=2*np.pi*b/nb; a=(np.cos(q),np.sin(q)) if flat is None else flat(q); P.append(C[i]+U[i]*r[i]*a[0]+V[i]*r[i]*a[1])
    for i in range(N):
        for b in range(nb): A=i*nb+b;Bq=i*nb+(b+1)%nb;C1=((i+1)%N)*nb+b;D=((i+1)%N)*nb+(b+1)%nb; t+=[[A,Bq,C1],[C1,Bq,D]]
    return np.array(P),np.array(t)
def boxy(c,h,e=.35,nu=16,nv=10): # rounded box as a superellipsoid
    P=[];t=[]; f=lambda x:np.sign(x)*abs(x)**e
    for v in range(nv+1):
        a=np.pi*(v/nv-.5)
        for u in range(nu): b=2*np.pi*u/nu; P.append([c[0]+h[0]*f(np.cos(a))*f(np.cos(b)),c[1]+h[1]*f(np.sin(a)),c[2]+h[2]*f(np.cos(a))*f(np.sin(b))])
    for v in range(nv):
        for u in range(nu): A=v*nu+u;Bq=v*nu+(u+1)%nu; t+=[[A,A+nu,Bq],[Bq,A+nu,Bq+nu]]
    return np.array(P),np.array(t)
def join(L):
    P=[];t=[];o=0
    for p,q in L: P.append(p);t.append(np.array(q)+o);o+=len(p)
    return np.concatenate(P),np.concatenate(t)
def orient(p,t,c): n=norms(p,t); return (p,t) if (n*(p-c)).sum()>0 else (p,t[:,::-1])
def accessories(s):
    cur=s.cur; hd=IX['head']; hv=np.unique(s.tri[s.dom[s.tri[:,0]]==hd]); Hd=cur[hv]; top=Hd[:,1].max(); ey=s.jp('l-eye')[1]; cz=Hd[Hd[:,1]>ey+.3][:,2]; zc=(cz.max()+cz.min())/2; hw=abs(Hd[Hd[:,1]>ey+.6][:,0]).max(); hl=(cz.max()-cz.min())/2; base=ey+.30; ht=top-base; C=np.array([0,base,zc])
    def dome(prof,NA=36,fold=None): # prof: (height above base, outward gap, scale)
        P=[];t=[]
        for h,gp,k in prof:
            for a in range(NA): q=2*np.pi*a/NA; P.append([np.sin(q)*(hw+gp)*k,base+h+(fold(q) if fold else 0),zc+np.cos(q)*(hl+gp)*k])
        for r in range(len(prof)-1):
            for a in range(NA): A=r*NA+a;Bq=r*NA+(a+1)%NA; t+=[[A,A+NA,Bq],[Bq,A+NA,Bq+NA]]
        return np.array(P),np.array(t)
    cap=lambda gp,h0,ex,n=9:[(h0+(ht+ex-h0)*np.sin(f),gp,max(.001,np.cos(f)**.62)) for f in np.linspace(0,np.pi/2,n)]
    p,t=join([orient(*dome([(-.28,.11,1),(-.30,.19,1),(-.10,.23,1),(.12,.22,1),(.14,.13,1)]),C),orient(*dome(cap(.12,.10,.24)),C)]); s.rigid('beanie',p,t,'head')
    p,t=join([orient(*dome([(.18,.06,1),(.20,.14,1.),(.60,.13,.97),(1.25,.10,.93),(1.36,.06,.90),(1.36,.0,.45),(1.36,.0,.001)]),C),orient(*boxy(np.array([0,base+1.44,zc]),np.array([.06,.09,.06]),1.,8,6),C)]); s.rigid('chechia',p,t,'head')
    L=[]
    for k,(h,g,r,tl) in enumerate([(.02,.18,.26,.16),(.28,.20,.27,-.18),(.55,.14,.27,.14),(.80,.0,.26,-.10)]):
        a=np.linspace(0,2*np.pi,40,endpoint=False); c=np.stack([np.sin(a)*(hw+g),base+h+tl*np.sin(a+k*1.3)+.10*np.cos(a),zc+np.cos(a)*(hl+g)],1); u=np.stack([np.sin(a),0*a,np.cos(a)],1); v=np.tile([0,1.,0],(40,1)); L.append(orient(*torus(c,u,v,r*(1+.10*np.sin(3*a+k))),C))
    L.append(orient(*dome(cap(.05,.6,.34)),C)); p,t=join(L); s.rigid('cheche',p,t,'head')
    edge=lambda q:-.72*(1-np.cos(q))/2-.02
    P=[];t=[];NA=36;NR=10
    for r in range(NR+1):
        f=r/NR
        for a in range(NA): q=2*np.pi*a/NA; lo=base+.15+edge(q)*1.15; an=f*np.pi/2; y=lo+(top+.36-lo)*np.sin(an); P.append([np.sin(q)*(hw+.34)*max(.001,np.cos(an)**.55),y,zc+np.cos(q)*(hl+.34)*max(.001,np.cos(an)**.55)])
    for r in range(NR):
        for a in range(NA): A=r*NA+a;Bq=r*NA+(a+1)%NA; t+=[[A,A+NA,Bq],[Bq,A+NA,Bq+NA]]
    L=[orient(np.array(P),np.array(t),C)]; P=[];t=[] # short peak
    for sd in(1,-1):
        o=len(P)
        for v in range(4):
            for u in range(13): th=(u/12-.5)*2.0; e=v/3; P.append([np.sin(th)*(hw+.34),base+.18-.10*e+.02*sd,zc+np.cos(th)*(hl+.33)+e*.55*np.cos(th*.8)])
        for v in range(3):
            for u in range(12): i=o+v*13+u;k=i+13; q=[[i,k,i+1],[k,k+1,i+1]]; t+=q if sd>0 else [x[::-1] for x in q]
    L.append((np.array(P),np.array(t))); p,t=join(L); s.rigid('openhelm',p,t,'head')
    # hats and glasses from OpenGameArt (CC0): fitted by their bounding boxes
    def oga(n,f,width,at,rot=None,keep=None):
        d=np.fromfile(FBX+f+'.tri','<f4').reshape(-1,6); p=d[:,:3].astype(float); 
        if rot is not None: p=p@np.array(rot,float).T
        key=np.round(p/np.ptp(p,axis=0).max()*4000).astype(int); _,i,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); p=p[i]; t=inv.reshape(-1,3); t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]; mn,mx=p.min(0),p.max(0); k=width/(mx[0]-mn[0]); p=(p-[(mn[0]+mx[0])/2,mn[1],(mn[2]+mx[2])/2])*k; p=p+at(np.ptp(p,axis=0)); n0=norms(p,t); s.rigid(n,p,t,'head',flip=p.mean(0)); print(s.tag,n,len(t),np.round(np.ptp(p,axis=0),2))
    oga('beret','h_beret_lowpoly',2*hw+.62,lambda z:np.array([.10,base+.26,zc-.10])); oga('hardhat','h_construction_hat',2*hw+.80,lambda z:np.array([0,base-.05,zc+.36])); oga('flatcap','h_flat',2*hw+.42,lambda z:np.array([0,base+.05,zc+.10])); oga('straw','h_straw_hat',2*hw+2.6,lambda z:np.array([0,base+.10,zc])); oga('tophat','h_top_hat',2*hw+1.95,lambda z:np.array([0,base+.02,zc+.10])); oga('phones','h_headphones',2*hw+.52,lambda z:np.array([0,ey-.75,zc-.10])); oga('aviator','h_g21',2*hw+.10,lambda z:np.array([0,ey-.32,zc+hl*1.02-z[2]/2+.16]))
    # gloves, face mask
    hand=np.array([n.startswith(('hand','index','middle','ring','pinky','thumb')) for n in NM]); s.patch('gloves','body',lambda c,n,j,P:hand[j[:,0]],.035)
    x0=Hd[abs(Hd[:,1]-(ey-.7))<.2]; fz=x0[:,2].max(); f=s.tri; c_=s.cur[f].mean(1); k=(s.dom[f[:,0]]==hd)&(c_[:,1]<ey-.10)&(c_[:,1]>ey-1.75)&(c_[:,2]>zc-.15)&(s.bn[f].mean(1)[:,2]>-.55); f=f[k]; u,iv=np.unique(f.ravel(),return_inverse=True); iv=iv.reshape(-1,3); P=s.cur[u].copy(); P0=P.copy(); E=np.concatenate([iv[:,[0,1]],iv[:,[1,2]],iv[:,[2,0]]])
    for _ in range(14): S=np.zeros_like(P);cn=np.zeros(len(P)); np.add.at(S,E[:,0],P[E[:,1]]);np.add.at(S,E[:,1],P[E[:,0]]);np.add.at(cn,E[:,0],1);np.add.at(cn,E[:,1],1); P=S/cn[:,None]; P[:,2]=np.where(P0[:,2]>zc+.6,np.maximum(P[:,2],P0[:,2]),P[:,2])
    n=norms(P,iv); s.rigid('facemask',P+n*.07,iv,'head',np.stack([(P0[:,2]-(zc+.05))/1.6+.1,(ey-.30-P0[:,1])/1.35+.1],1))
    # chain, scarf, watch, bags: laid over the shirt or hoodie
    cloth=np.concatenate([s.cl[k][0] for k in('tee','polo','shirt') if k in s.cl]); hood=s.cl['hoodie'][0]; torso=abs(hood[:,0])<1.9; HT=hood[torso]
    def zsup(P,x,y,sg,r=.22):
        m=(abs(P[:,0]-x)<r)&(abs(P[:,1]-y)<r); return (P[m][:,2]*sg).max()*sg if m.any() else None
    def neck(drop,rx,off,N=48):
        a=np.linspace(0,2*np.pi,N,endpoint=False); c=[]
        for q in a:
            f=(1+np.cos(q))/2; x=np.sin(q)*rx*(1-.25*f**3); y=s.nk[1]+.10-.35*f**.7-drop*f**3; z=zsup(np.concatenate([cloth,cur[abs(cur[:,0])<1.6]]),x,y,1 if np.cos(q)>-.1 else -1); c.append([x,y,(s.nk[2]+np.cos(q)*rx) if z is None else z+off*(1 if np.cos(q)>-.1 else -1)])
        c=np.array(c); k=np.ones(5)/5; c[:,2]=np.convolve(np.r_[c[-2:,2],c[:,2],c[:2,2]],k,'valid'); return c,a
    wt=lambda P:{'spine_03':np.ones(len(P))}
    c,a=neck(1.7,.95,.07); d=np.roll(c,-1,0)-np.roll(c,1,0);d/=np.linalg.norm(d,axis=1,keepdims=True); v=np.cross(d,[0,0,1.]);v/=np.linalg.norm(v,axis=1,keepdims=True);u=np.cross(v,d); p,t=torus(c,u,v,.045*(1+.35*np.cos(np.arange(48)*np.pi)),6); pen=boxy(c[0]+[0,-.16,.03],np.array([.13,.16,.04]),.6,10,6); p,t=join([orient(p,t,c.mean(0)*0+c.mean(0)),orient(*pen,c[0]+[0,-.16,.0])]); s.rigid('chain',p,t,wt)
    a=np.linspace(0,2*np.pi,36,endpoint=False); L=[]
    for k,(y,r,g) in enumerate([(-.10,.24,.95),(.22,.21,.86)]): cc=np.stack([np.sin(a)*g,s.nk[1]+y-.22*np.cos(a)*(1-k*.5),s.nk[2]+.05+np.cos(a)*g*.98],1); L.append(orient(*torus(cc,np.stack([np.sin(a),0*a,np.cos(a)],1),np.tile([0,1.,0],(36,1)),r*(1+.12*np.sin(5*a+k*2))),s.nk))
    for sd,ln in((.32,2.6),(-.18,1.9)): 
        ys=np.linspace(s.nk[1]-.35,s.nk[1]-.35-ln,9); P=[];t=[]
        for y in ys:
            z=zsup(HT,sd,y,1,.3) or 1.5
            for dx,dz in((-.30,.04),(-.28,.12),(0,.15),(.28,.12),(.30,.04)): P.append([sd+dx,y,z+dz])
        for i in range(8):
            for b in range(4): A=i*5+b; t+=[[A,A+5,A+1],[A+1,A+5,A+6]]
        L.append(orient(np.array(P),np.array(t),np.array([sd,ys[4],0])))
    p,t=join(L); s.rigid('scarf',p,t,wt)
    h=s.jp('l-hand'); e=s.jp('l-elbow'); ax=(h-e)/np.linalg.norm(h-e); cc=h-ax*.42; m=(abs((cur-cc)@ax)<.15)&(np.linalg.norm(cur-cc,axis=1)<.8); q=cur[m]-cc; q=q-np.outer(q@ax,ax); cc=cc+(q.max(0)+q.min(0))/2; q=cur[m]-cc; q=q-np.outer(q@ax,ax); up=np.array([.75,.66,0.]); up-=ax*(up@ax); up/=np.linalg.norm(up); sd=np.cross(ax,up); A=np.linspace(0,2*np.pi,28,endpoint=False); dr=np.outer(np.cos(A),up)+np.outer(np.sin(A),sd); rad=np.array([(q@k).max() for k in dr])+.035; c=cc+dr*rad[:,None]; sq=lambda b:(.030*np.sign(np.cos(b))*abs(np.cos(b))**.4,.115*np.sign(np.sin(b))*abs(np.sin(b))**.4); p,t=torus(c,dr,np.tile(ax,(28,1)),np.ones(28),8,sq); s.rigid('watch_s',*orient(p,t,cc),'lowerarm_l')
    r0=(q@up).max()+.04; P=[];t=[]
    for hh,r in((0,.19),(.09,.19),(.11,.165),(.095,.15),(.095,.001)):
        for k in range(20): b=2*np.pi*k/20; P.append(cc+up*(r0+hh)+ax*r*np.cos(b)+sd*r*np.sin(b))
    for i in range(4):
        for k in range(20): A_=i*20+k;B_=i*20+(k+1)%20; t+=[[A_,A_+20,B_],[B_,A_+20,B_+20]]
    s.rigid('watch_f',P,t,'lowerarm_l',flip=cc)
    zb=HT[(HT[:,1]>s.nk[1]-3.6)&(HT[:,1]<s.nk[1]-1.2)][:,2].min(); yc=s.nk[1]-2.35; L=[orient(*boxy(np.array([0,yc,zb-.62]),np.array([1.28,1.85,.60]),.42),np.array([0,yc,zb-.62])),orient(*boxy(np.array([0,yc-.62,zb-1.24]),np.array([.98,.85,.26]),.42),np.array([0,yc-.62,zb-1.2]))]; s.rigid('pack',*join(L),lambda P:{'spine_02':np.full(len(P),.4),'spine_03':np.full(len(P),.6)}); L=[]
    for sg in(1,-1):
        pts=[]; shy=lambda x,z:(lambda m:hood[m][:,1].max() if m.any() else s.nk[1])((abs(hood[:,0]-x)<.2)&(abs(hood[:,2]-z)<.3)&(abs(hood[:,0])<1.9))
        for z in np.linspace(zb+.1,1.0,6): pts.append([sg*1.0,shy(sg*1.0,z)+.07,z])
        for y in np.linspace(s.nk[1]-1.0,s.nk[1]-3.0,6): pts.append([sg*(1.02+.10*(s.nk[1]-1-y)),y,(zsup(HT,sg*1.05,y,1,.25) or 1.2)+.07])
        pts.append([sg*1.40,s.nk[1]-3.3,.2]); pts.append([sg*1.05,s.nk[1]-3.5,zb-.05]); pts=np.array(pts); P=[];t=[]; T=np.gradient(pts,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); cen=np.array([sg*1.0,s.nk[1]-1.9,.2])
        for i in range(len(pts)):
            nr=pts[i]-cen; nr-=T[i]*(nr@T[i]); nr/=np.linalg.norm(nr); w_=np.cross(T[i],nr)
            for a_,b_ in((-.19,0),(-.17,.05),(.17,.05),(.19,0)): P.append(pts[i]+w_*a_+nr*b_)
        for i in range(len(pts)-1):
            for b in range(3): A_=i*4+b; t+=[[A_,A_+4,A_+1],[A_+1,A_+4,A_+5]]
        L.append(orient(np.array(P),np.array(t),cen))
    s.rigid('straps',*join(L),wt)
    # cross-body bag: ribbon on the plane from the left shoulder to the right hip, pouch on the hip
    pa=np.array([.95,s.nk[1]-.1,0]); pb=np.array([-1.75,s.nk[1]-4.6,0]); ld=(pa-pb)/np.linalg.norm(pa-pb); nn=np.array([ld[1],-ld[0],0]); cc=(pa+pb)/2; m=abs((HT-cc)@nn)<.35; q=HT[m]-cc; A=np.linspace(0,2*np.pi,56,endpoint=False); dr=np.outer(np.cos(A),ld)+np.outer(np.sin(A),[0,0,1.]); rad=np.array([(q@k).max() for k in dr]); rad=np.minimum(rad,2.75)+.06; c=cc+dr*rad[:,None]; sq=lambda b:(.022*np.sign(np.cos(b))*abs(np.cos(b))**.5,.15*np.sign(np.sin(b))*abs(np.sin(b))**.5); p,t=torus(c,dr,np.tile(nn,(56,1)),np.ones(56),8,sq); bp=c[np.argmin(c[:,1]+0*c[:,2])]+np.array([-.10,-.25,.35]); s.rigid('cross',*join([orient(p,t,cc),orient(*boxy(bp,np.array([.30,.62,.85]),.4),bp)]),lambda P:{'spine_01':np.clip((s.nk[1]-1.5-P[:,1])/2.5,.02,1),'spine_03':1.02-np.clip((s.nk[1]-1.5-P[:,1])/2.5,.02,1)})
    # burnous: an open cloak from the shoulders to the calf, worn over the robe, with its hood down
    N=44; T=np.linspace(np.radians(24),np.radians(336),N); Y=[(s.nk[1]+.02,.82,.86),(s.nk[1]-.16,1.65,1.22),(s.nk[1]-.40,2.45,1.52),(s.nk[1]-.95,2.95,1.72),(s.nk[1]-2.4,3.05,1.80),(s.nk[1]-4.2,3.38,1.95),(s.nk[1]-6.5,3.42,2.05),(s.nk[1]-9.0,3.46,2.15),(s.g+1.6,3.52,2.28)]; P=[];t=[];uv=[]
    for i,(y,rx,rz) in enumerate(Y):
        fo=.13*(i/8)
        for k,a in enumerate(T): w_=1+fo*np.sin(a*13+i*.25)*.55; P.append([np.sin(a)*rx*w_,y-.12*(i>6)*np.cos(a*2),.35+np.cos(a)*rz*w_]); uv.append([k/3,y/2])
    for i in range(len(Y)-1):
        for k in range(N-1): A_=i*N+k; t+=[[A_,A_+N,A_+1],[A_+1,A_+N,A_+N+1]]
    def cw(P): 
        f=np.clip((s.nk[1]-1.0-P[:,1])/5.5,0,1); return {'spine_03':1-f+.001,'spine_01':f*.5,'pelvis':f*.5}
    s.rigid('cloak',P,t,cw,uv,flip=np.array([0,s.nk[1]-4,.35]))
def side(s,out,srcs): # white stripes down the outside of sleeves and legs: the texture draws them, u is the distance across
    mp={'upperarm_l':'l-shoulder','lowerarm_l':'l-elbow','hand_l':'l-hand','thigh_l':'l-upper-leg','calf_l':'l-knee','foot_l':'l-ankle'}
    bones=[('upperarm_l','lowerarm_l'),('lowerarm_l','hand_l'),('thigh_l','calf_l'),('calf_l','foot_l')]
    for src,nm in srcs:
        def field(c): # (across, outward, along) for the nearest bone
            best=np.full(len(c),1e9); o=np.zeros((len(c),2))
            for a,b in (bones[:2] if nm=='top' else bones[2:]):
                A,Bq=s.jp(mp[a]),s.jp(mp[b]); L=np.linalg.norm(Bq-A); d=(Bq-A)/L; ot=np.array([1.,.55,0]) if nm=='top' else np.array([1.,0,0]); ot-=d*(ot@d); ot/=np.linalg.norm(ot); fw=np.cross(d,ot); q=c*[1,1,1]; q=np.stack([abs(q[:,0]),q[:,1],q[:,2]],1)-A; al=q@d; r=q-np.outer(al,d); e=np.maximum(0,np.maximum(-al,al-L))+np.linalg.norm(r,axis=1)*.01; k=e<best; best[k]=e[k]; o[k]=np.stack([r@fw,r@ot],1)[k]
            return o
        s.patch(out+nm,src,lambda c,n,j,P:(lambda f:(f[:,1]>.08)&(abs(f[:,0])<.75))(field(c)),.022,lambda p:np.stack([field(p)[:,0]*.9+.5,p[:,1]*.3],1))
def male():
    s=Fit('m','male',{'caucasian':.8,'african':.1,'asian':.1},.66,.5); G=s.garment
    ref(s); G('shirt','male_casualsuit03','up',fn=s.hem); G('denimj','male_casualsuit01','upcut',infl=.05,fn=s.hem); G('suit','male_elegantsuit01'); G('jacket','male_casualsuit05','up',fn=s.hem); G('overall','male_worksuit01'); G('race','ours_space_suit',infl=.03); G('biker','matcreator_mc-skinsuit_2022',infl=.06)
    robes(s); G('trousers','toigo_wool_pants',infl=.05,fn=s.waist); G('cargo','cortu_cargo_pants',infl=.05,fn=s.waist); G('sarouel','toigo_harem_pants',infl=.04,fn=s.waist); side(s,'tr_',[('trousers','pants'),('sweater','top')])
    for n,k in(('shoe_run','shoes06'),('shoe_brown','shoes01'),('shoe_boot','shoes03'),('shoe_black','shoes04'),('shoe_ankle','toigo_ankle_boots_male')): G(n,k)
    for n,k in(('fedora','fedora01'),('bucket','aethelraed_unraed_cloche_hat'),('hair_d','short02'),('hair_e','short03'),('hair_g','short04'),('afro','afro01'),('messy','cortu_short_messy_hair'),('curly','culturalibre_hair_05'),('goatee','beard_goatee'),('beard','beard_short'),('fullbeard','rehmanpolanski_beard_viking'),('moust','rehmanpolanski_moustache_viking')): G(n,k)
    common(s); accessories(s); s.body(); print(s.log)
def ref(s): # shapes of the garments already in the game, only as a reference for what lies on top of them
    def sh(ext):
        wy=s.jp('pelvis')[1]+.55; ny=s.nk[1]
        def f(p,n,j,w): t=np.clip((ny-1.2-p[:,1])/(ny-1.2-wy),0,1)*(sw_t(j,w)>.5); p=p+n*(.03+.24*t)[:,None]; p[:,1]-=ext*t**1.5; return p
        return f
    for o,k,e in(('hoodie','toigo_fisherman_sweater',.55),('tee','toigo_basic_tucked_t-shirt',.95),('polo','namuhekam_male_polo_shirt',.15)): s.garment(o,k,fn=sh(e))
    p,n,f,j,w=s.cl['hoodie']; s.cl['sweater']=s.cl['hoodie']
    for o,k in(('jeans','male_casualsuit04' if s.tag=='m' else 'female_casualsuit01'),('shoes','shoes05')): it=item(k); s.del_[o]=it['delete']
    s.log.clear()
def robes(s):
    belt=[lambda k,p:k[2]<800 and k[1]<11 and k[0]>8.5]; s.garment('robe','mindfront_kimono',infl=.07,drop=[lambda k,p:k[1]<12]); s.garment('robe_cape','donitz_monk_robe',infl=.05,drop=belt); s.garment('hood_up','donitz_monk_robe_hood',infl=.03)
def common(s):
    for n,k in(('gl_way','spamrakuen_sagerfrogs_glasses_01'),('gl_slim','spamrakuen_sagerfrogs_glasses_02'),('gl_clear','spamrakuen_tbm_glasses_frames_01'),('gl_round','toigo_round_glasses_leopard'),('domino','culturalibre_hero_mask_3'),('catmask','culturalibre_hero_mask_4')): s.garment(n,k)
def female():
    s=Fit('f','female',{'caucasian':.85,'african':.05,'asian':.1},.5,.44); G=s.garment
    ref(s); G('shirt','male_casualsuit03','up',fn=s.hem); G('denimj','male_casualsuit01','upcut',infl=.05,fn=s.hem); G('jacket','male_casualsuit05','up',fn=s.hem); G('suit','female_elegantsuit01'); G('sport','female_sportsuit01','low',infl=.03); G('race','ours_space_suit',infl=.03); G('biker','matcreator_mc-skinsuit_2022',infl=.06)
    robes(s); G('caftan','mindfront_kimono',infl=.04); G('kabyle','toigo_dress_with_tiered_skirt',infl=.03); G('even','toigo_halter_dress_midi',infl=.03); G('summer','toigo_camisole_dress_with_full_skirt',infl=.03); G('trousers','toigo_wool_pants',infl=.05,fn=s.waist); G('cargo','cortu_cargo_pants',infl=.05,fn=s.waist); G('sarouel','toigo_harem_pants',infl=.04,fn=s.waist); side(s,'tr_',[('trousers','pants'),('sweater','top')])
    # gold trim of the caftan: front opening, hem of the sleeves, belt line; woven bands of the Kabyle dress
    hl_=s.jp('l-hand'); el=s.jp('l-elbow'); ax=(hl_-el)/np.linalg.norm(hl_-el)
    ARM=[i for i,n in enumerate(NM) if n.startswith(('upperarm','lowerarm','hand'))]; al=lambda p:(np.stack([abs(p[:,0]),p[:,1],p[:,2]],1)-el)@ax/np.linalg.norm(hl_-el)
    s.patch('caf_front','caftan',lambda c,n,j,P:(abs(c[:,0])<.8)&(c[:,2]>.6)&(n[:,2]>0)&(c[:,1]<s.nk[1]+.1),.02,lambda p:np.stack([p[:,0]*.62+.5,p[:,1]*.45],1))
    s.patch('caf_edge','caftan',lambda c,n,j,P:((al(c)>.35)&np.isin(j[:,0],ARM))|(c[:,1]<s.g+1.9),.02,lambda p:np.stack([np.where(p[:,1]>s.g+3,(al(p)-.70)*2.0+.5,(s.g+.95-p[:,1])*.62+.5),np.where(p[:,1]>s.g+3,p[:,2],np.arctan2(p[:,0],p[:,2])*1.9)*.45],1))
    s.garment('blouse','male_casualsuit03','up'); wb=s.jp('pelvis')[1]+1.35
    s.patch('blouse','blouse',lambda c,n,j,P:(P[:,:,1]>wb).all(1)|(abs(c[:,0])>1.9),.10); s.patch('kab_band','kabyle',lambda c,n,j,P:n[:,2]>-9,.02,lambda p:np.stack([np.round(24/np.pi)*np.arctan2(p[:,0],p[:,2]-.3)*.25,(p[:,1]-s.g)/1.55],1))
    for n,k in(('shoe_run','shoes06'),('shoe_brown','shoes01'),('shoe_boot','shoes03'),('shoe_black','shoes04'),('shoe_ankle','toigo_ankle_boots_female'),('shoe_flat','toigo_mj_cloth_shoes')): G(n,k)
    for n,k in(('fedora','fedora01'),('bucket','aethelraed_unraed_cloche_hat'),('hair_d','bob01'),('hair_e','bob02'),('hair_g','braid01'),('afro','afro01'),('bangs','cortu_straight_bangs'),('curly','toigo_curled_under_bob')): G(n,k)
    ey=s.jp('l-eye')[1]; it=item('long01'); p,j,w=fit(it,s.cur); so=it['source']; tri=it['indices'].reshape(-1,3).astype(int); k=(p[so[tri]][:,:,1]<ey+.95).all(1); u=it['uv'].reshape(-1,2); s.out('hair_c',p[so],norms(p,so[tri])[so],np.stack([u[:,0],1-u[:,1]],1),j[so],w[so],tri[k])
    common(s); accessories(s); s.body(); print(s.log)
if __name__=='__main__':
    from multiprocessing import Process
    P=[Process(target=f) for f in(male,female)]; [p.start() for p in P]; [p.join() for p in P]; print([p.exitcode for p in P])
