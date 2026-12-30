import numpy as np,struct
from scipy.interpolate import PchipInterpolator,CubicSpline,LinearNDInterpolator
OUT='/home/user/dz-tools/craw/'
PAINT,GLASS,TRIM,LIGHT=0,1,2,3
# trim colours: rgb + alpha code (0 matte, .25 satin, .5 gloss, .75 chrome, 1 honeycomb, .9 slats)
MAT=dict(paint=(0,(1,1,1,1)),glass=(1,(0,0,0,1)),matte=(2,(.022,.022,.025,0)),satin=(2,(.05,.05,.055,.25)),gloss=(2,(.008,.008,.01,.5)),chrome=(2,(.82,.84,.87,.75)),steel=(2,(.42,.43,.45,.75)),mesh=(2,(.02,.02,.022,1.)),slats=(2,(.03,.03,.033,.9)),red=(2,(.75,.02,.03,.5)),blue=(2,(.02,.12,.6,.5)),white=(2,(.9,.9,.9,.5)),leather=(2,(.035,.03,.028,.1)),
 head=(3,(1.,.98,.92,1.)),drl=(3,(1.,1.,1.,.75)),tail=(3,(1.,.02,.02,.25)),tailb=(3,(1.,.03,.02,.5)),amber=(3,(1.,.42,.03,0)),refl=(3,(.45,.01,.02,.1)))
K=11 # x y z nx ny nz S Sr t part ao
def cut(T,f):
    """split triangles by the plane f>=0 -> (inside, outside)"""
    if len(T)==0: return T,T
    d=f(T); d=np.where(abs(d)<1e-7,1e-7,d); p=d>0; c=p.sum(1); I=[T[c==3]];O=[T[c==0]]
    for cnt in(1,2):
        m=c==cnt
        if not m.any(): continue
        t=T[m];q=d[m]; lone=np.argmax(p[m] if cnt==1 else ~p[m],1); r=np.arange(len(t)); a,b,e=t[r,lone],t[r,(lone+1)%3],t[r,(lone+2)%3]; da,db,de=q[r,lone],q[r,(lone+1)%3],q[r,(lone+2)%3]
        u=a+(b-a)*(da/(da-db))[:,None]; v=a+(e-a)*(da/(da-de))[:,None]; one=np.stack([a,u,v],1); two=np.concatenate([np.stack([u,b,e],1),np.stack([u,e,v],1)])
        (I if cnt==1 else O).append(one); (O if cnt==1 else I).append(two)
    return np.concatenate(I),np.concatenate(O)
def ears(P):
    P=[tuple(p) for p in P]; o=[]; cr=lambda a,b,c:(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    while len(P)>3:
        for i in range(len(P)):
            a,b,c=P[i-1],P[i],P[(i+1)%len(P)]
            if cr(a,b,c)<=1e-12: continue
            if any(cr(a,b,q)>0 and cr(b,c,q)>0 and cr(c,a,q)>0 for q in P if q not in(a,b,c)): continue
            o.append([a,b,c]); P.pop(i); break
        else: break
    o.append(P); return o
def poly_cut(T,poly,ca,cb,mask=None):
    P=np.asarray(poly,float)
    if 0.5*np.sum(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1])<0:P=P[::-1]
    a,b=np.roll(P,1,0),np.roll(P,-1,0); cv=((P-a)[:,0]*(b-P)[:,1]-(P-a)[:,1]*(b-P)[:,0]).min()>-1e-9
    if cv: return poly_cut1(T,P,ca,cb,mask)
    I=[]
    for t in ears(P):
        i,T=poly_cut1(T,t,ca,cb,mask); I.append(i)
    return np.concatenate(I),T
def poly_cut1(T,poly,ca,cb,mask=None):
    """cut a convex polygon out of T in the attribute plane (ca,cb)"""
    P=np.asarray(poly,float); ar=0.5*np.sum(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1])
    if ar<0:P=P[::-1]
    rest=[]
    if mask is not None: m=mask(T); rest.append(T[~m]); T=T[m]
    lo,hi=P.min(0),P.max(0); a=T[:,:,ca];b=T[:,:,cb]; m=(a.max(1)>lo[0])&(a.min(1)<hi[0])&(b.max(1)>lo[1])&(b.min(1)<hi[1]); rest.append(T[~m]); T=T[m]
    for i in range(len(P)):
        p,q=P[i],P[(i+1)%len(P)]; n=np.array([-(q-p)[1],(q-p)[0]]); T,o=cut(T,lambda t:(t[:,:,ca]-p[0])*n[0]+(t[:,:,cb]-p[1])*n[1]); rest.append(o)
    if len(T): ar=np.linalg.norm(np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3]),axis=1); T=T[ar>1e-9]
    return T,np.concatenate(rest)
def grow(poly,w):
    P=np.asarray(poly,float); ar=np.sum(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1]); P=P if ar>0 else P[::-1]; o=[]
    for i in range(len(P)):
        a,b,c=P[i-1],P[i],P[(i+1)%len(P)]; n1=np.array([(b-a)[1],-(b-a)[0]]);n1/=np.linalg.norm(n1);n2=np.array([(c-b)[1],-(c-b)[0]]);n2/=np.linalg.norm(n2); m=(n1+n2)/max(.35,1+n1@n2); o.append(b+m*w)
    return np.array(o)
def rnd(poly,r=.02,n=4):
    P=np.asarray(poly,float); o=[]
    for i in range(len(P)):
        a,b,c=P[i-1],P[i],P[(i+1)%len(P)]; la,lc=np.linalg.norm(a-b),np.linalg.norm(c-b); ra,rc=min(r,la*.45),min(r,lc*.45); p=b+(a-b)/la*ra;q=b+(c-b)/lc*rc
        if b[0]<-.05: o.append(b); continue
        for t in np.linspace(0,1,n): o.append((1-t)**2*p+2*t*(1-t)*b+t*t*q)
    return [tuple(x) for x in o]
def circ(a,b,r,n=20,sy=1.): t=np.linspace(0,2*np.pi,n,endpoint=False); return np.stack([a+r*np.cos(t),b+r*sy*np.sin(t)],1)
def inset(T,d,walls=None):
    """push a patch in along its normals and return side walls"""
    I=T.copy(); I[:,:,:3]-=T[:,:,3:6]*d
    key=np.round(T[:,:,:3]*20000).astype(np.int64); e={}
    for a,b in((0,1),(1,2),(2,0)):
        for i in range(len(T)):
            k0,k1=tuple(key[i,a]),tuple(key[i,b]); k=(k0,k1) if k0<k1 else (k1,k0); e.setdefault(k,[]).append((i,a,b))
    W=[]
    for v in e.values():
        if len(v)==1:
            i,a,b=v[0]; p,q,r,s=T[i,a].copy(),T[i,b].copy(),I[i,a].copy(),I[i,b].copy()
            if abs(p[0])<1e-4 and abs(q[0])<1e-4: continue
            n=np.cross(r[:3]-p[:3],q[:3]-p[:3]); n/=max(1e-9,np.linalg.norm(n))
            for x in(p,q,r,s): x[3:6]=n
            W+=[[p,r,q],[q,r,s]]
    return I,np.array(W).reshape(-1,3,K)
def normals(P,Q,flip):
    """smooth normals of a grid with coincident points merged"""
    R,C=P.shape[:2]; pts=P.reshape(-1,3); key=np.unique(np.round(pts*1e5).astype(np.int64),axis=0,return_inverse=True)[1].ravel(); n=np.zeros((key.max()+1,3)); t=pts[Q]; f=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])
    for k in range(3): np.add.at(n,key[Q[:,k]],f)
    n=n[key]; n[abs(pts[:,0])<1e-5,0]=0; n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); return n
def gridq(R,C,flip=False):
    i=np.arange((R-1)*C).reshape(R-1,C)[:,:-1].ravel(); q=np.concatenate([np.stack([i,i+1,i+C],1),np.stack([i+C,i+1,i+C+1],1)]); return q[:,::-1] if flip else q
def curve(ctrl):
    a=np.array(ctrl,float); f=PchipInterpolator(a[:,0],a[:,1]); lo,hi=a[0,0],a[-1,0]; return lambda x:f(np.clip(x,lo,hi))
def smooth_loop(ctrl,U):
    a=np.array(ctrl,float); k=np.arange(len(a)); cs=CubicSpline(k,a,bc_type=((1,(max(1e-3,a[1,0]-a[0,0])*1.2,0.)),(1,(-(a[-2,0]-a[-1,0])*1.2,0.)))); return cs(U)
class Part:
    def __init__(s): s.L=[]
    def add(s,T,mat):
        if len(T): s.L.append((np.asarray(T,float),mat))
    def mirror(s):
        for T,m in list(s.L):
            M=T.copy(); M[:,:,0]*=-1; M[:,:,3]*=-1; s.L.append((M[:,::-1],m))
    # simple solids -------------------------------------------------
    def grid(s,P,mat,both=False,ref=None,way=None,inv=False):
        P=np.asarray(P,float); R,C=P.shape[:2]; q=gridq(R,C); n=normals(P,q,False); V=np.zeros((R*C,K)); V[:,:3]=P.reshape(-1,3); V[:,3:6]=n; V[:,10]=1; g,h=np.meshgrid(np.arange(C)/(C-1),np.arange(R)/(R-1)); V[:,6]=g.ravel();V[:,1+6]=h.ravel()
        T=V[q]; ar=np.linalg.norm(np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3]),axis=1); T=T[ar>1e-10]
        if (ref is not None or way is not None) and len(T):
            f=np.cross(T[:,1,:3]-T[:,0,:3],T[:,2,:3]-T[:,0,:3]); d=(f*(T[:,:,:3].mean(1)-ref)).sum() if ref is not None else (f@np.array(way,float)).sum()
            if (d<0)!=inv: T=T[:,::-1].copy(); T[:,:,3:6]*=-1
        s.add(T,mat)
        if both: B=T[:,::-1].copy(); B[:,:,3:6]*=-1; s.add(B,mat)
    def box(s,c,h,mat,R=None,bev=.12):
        # rounded box: superellipsoid style chamfer
        c=np.array(c,float);h=np.array(h,float); g=np.linspace(-1,1,5); b=min(h)*bev*2
        for ax in range(3):
            for sg in(-1,1):
                a1,a2=(ax+1)%3,(ax+2)%3; P=np.zeros((5,5,3))
                for i,u in enumerate((-1,-1,0,1,1)):
                    for j,v in enumerate((-1,-1,0,1,1)):
                        p=np.zeros(3); p[ax]=sg*h[ax]-(sg*b if i in(0,4) or j in(0,4) else 0); p[a1]=u*(h[a1]-(0 if i in(0,4) else b)); p[a2]=v*(h[a2]-(0 if j in(0,4) else b)); P[i,j]=p
                if R is not None:P=P@np.asarray(R).T
                P=P+c; s.grid(P,mat,ref=c)
    def lite(s,c,h,mat,R=None):
        c=np.array(c,float); 
        for ax in range(3):
            for sg in(-1,1):
                g=[]
                for u in(-1,1):
                    w=[]
                    for v in(-1,1): p=np.zeros(3);p[ax]=sg*h[ax];p[(ax+1)%3]=u*h[(ax+1)%3];p[(ax+2)%3]=v*h[(ax+2)%3]; w.append((np.asarray(R)@p if R is not None else p)+c)
                    g.append(w)
                s.grid(g,mat,ref=c)
    def tube(s,pts,r,mat,seg=8,sub=0,cap=True):
        p=np.array(pts,float)
        if sub: k=np.arange(len(p)); p=CubicSpline(k,p)(np.linspace(0,len(p)-1,sub))
        r=np.interp(np.linspace(0,1,len(p)),np.linspace(0,1,len(np.atleast_1d(r))),np.atleast_1d(r)) ; d=np.gradient(p,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); u=np.cross(d[0],[0,1,0] if abs(d[0][1])<.9 else [1,0,0]);u/=np.linalg.norm(u); rows=[]
        for i in range(len(p)):
            u=u-d[i]*(u@d[i]);u/=np.linalg.norm(u);w=np.cross(d[i],u); a=np.linspace(0,2*np.pi,seg+1); rows.append(p[i]+r[i]*(np.cos(a)[:,None]*u+np.sin(a)[:,None]*w))
        for j in range(len(p)-1): s.grid(np.array(rows[j:j+2]),mat,ref=(p[j]+p[j+1])/2) if len(p)<4 else None
        if len(p)>=4:
            n0=len(s.L); s.grid(np.array(rows),mat); T=s.L[n0][0]; f=np.cross(T[0,1,:3]-T[0,0,:3],T[0,2,:3]-T[0,0,:3])
            if f@(T[0,:,:3].mean(0)-(p[0]+p[1])/2)<0: T=T[:,::-1].copy();T[:,:,3:6]*=-1; s.L[n0]=(T,mat)
        if cap:
            for i in(0,-1): s.grid(np.array([np.repeat(p[i][None],seg+1,0),rows[i]]),mat,way=(-d[0] if i==0 else d[-1]))
    def lathe(s,prof,mat,c=(0,0,0),axis='x',seg=36,a0=0,a1=2*np.pi,inv=False,way=None,both=False):
        a=np.linspace(a0,a1,seg+1); P=[]
        for h,r in prof:
            q=np.stack([np.full(seg+1,h),r*np.cos(a),r*np.sin(a)],1)
            if axis=='y': q=q[:,[1,0,2]]*[1,1,-1]
            if axis=='z': q=q[:,[2,1,0]]*[1,1,-1]
            P.append(q+np.array(c))
        h=np.mean([a for a,b in prof]); m=np.array(c,float); m['xyz'.index(axis)]+=h
        s.grid(np.array(P),mat,ref=None if way is not None or both else m,way=way,inv=inv,both=both)
    def loft(s,rings,mat,seg=20):
        """rings: (centre xyz, rx, ry, exponent) sections across z"""
        a=np.linspace(0,2*np.pi,seg+1); P=[]
        for c,rx,ry,e in rings: co,si=np.cos(a),np.sin(a); P.append(np.stack([c[0]+rx*np.sign(co)*abs(co)**e,c[1]+ry*np.sign(si)*abs(si)**e,np.full(seg+1,c[2])],1))
        P=np.array(P); s.grid(P,mat,ref=P.reshape(-1,3).mean(0))
    def write(s,name,center=(0,0,0)):
        with open(OUT+name+'.raw','wb') as f:
            surf=[[],[],[],[]]
            for T,m in s.L: k,c=MAT[m]; col=np.broadcast_to(np.array(c),(len(T),3,4)).copy(); 
            for T,m in s.L:
                k,c=MAT[m]; col=np.broadcast_to(np.array(c),(len(T),3,4)).copy()
                if k==0: col[:,:,0]=T[:,:,10]; col[:,:,1]=T[:,:,9]
                n=T[:,:,3:6]; surf[k].append(np.concatenate([T[:,:,:3]-np.array(center),n,T[:,:,6:8],col],2))
            out=[]
            for q in surf:
                if not q: out.append((np.zeros((0,12)),np.zeros((0,3),int))); continue
                t=np.concatenate(q); fl=np.round(t.reshape(-1,12)*np.array([20000]*3+[60]*3+[2000]*2+[200]*4)).astype(np.int64); _,i,inv=np.unique(fl,axis=0,return_index=True,return_inverse=True); v=t.reshape(-1,12)[i]; idx=inv.reshape(-1,3); idx=idx[(idx[:,0]!=idx[:,1])&(idx[:,1]!=idx[:,2])&(idx[:,0]!=idx[:,2])]; out.append((v,idx))
            f.write(struct.pack('<I',4))
            for v,i in out: f.write(struct.pack('<II',len(v),len(i))); f.write(v.astype('<f4').tobytes()); f.write(i.astype('<i4').tobytes())
        return [len(i) for v,i in out]
