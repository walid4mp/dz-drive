# Raises the upper road at every real grade-separated crossing of Constantine (bridge / tunnel flags of the map data).
# In: roads_flat.bin (flat network of conv1.py), segment.parquet. Out: alger/roads.bin with extra points, alger/deck.bin (height above the relief per point)
import struct,zlib,numpy as np,shapely,shapely.ops,collections as C,heapq,sys,pyarrow.parquet as pq
sys.path.insert(0,'.'); from conv1 import P
O='/home/user/dz-drive-game/constantine/'; X0,Z0,CH,NCX,NCZ=-10240.,-6144.,256.,77,87; H0=5.6; RUN=21.; STEP=8.
b=open('roads_flat.bin','rb').read(); n=struct.unpack('<i',b[:4])[0]; hd=struct.unpack('<9i',b[4:40]); raw=zlib.decompress(b[40:]); o=0; s=[]
for k in hd: s.append(raw[o:o+k]); o+=k
NP=np.frombuffer(s[0],'<f4').reshape(-1,2); EA=np.frombuffer(s[1],'<i4').reshape(-1,2); AT=np.frombuffer(s[2],'u1').reshape(-1,4); OF=np.frombuffer(s[4],'<i4'); PT=np.frombuffer(s[5],'<f4').reshape(-1,2).astype(float); NE=len(EA)
G=[PT[OF[i]:OF[i+1]] for i in range(NE)]; HW=AT[:,1]*.05; deg=np.bincount(EA.ravel(),minlength=len(NP)); jr=np.full(len(NP),2.); [np.maximum.at(jr,EA[:,k],HW) for k in(0,1)]
L=[shapely.LineString(g) for g in G]; LEN_=[l.length for l in L]; T=shapely.STRtree(L); fl={'is_bridge':[],'is_tunnel':[]}
for r in pq.read_table('segment.parquet',columns=['geometry','road_flags']).to_pylist():
    for q in r['road_flags'] or []:
        for f in q['values'] or []:
            if f in fl: u=q['between'] or [0,1]; fl[f].append(shapely.ops.substring(shapely.LineString(P(np.asarray(shapely.from_wkb(r['geometry']).coords))),u[0],u[1],normalized=True))
TR={k:shapely.STRtree(v) for k,v in fl.items()}
def on(k,e,p):
    l=shapely.intersection(L[e],p.buffer(6)); return any(fl[k][q].intersection(l.buffer(.5)).length>2 for q in TR[k].query(p.buffer(12)))
# bridges over the valleys: absolute heights
import pickle; from span import solve as vspan
HH=np.load('H.npy')
def terr(p): # the same triangles as the game
    fx=(p[:,0]-X0)/16; fz=(p[:,1]-Z0)/16; a=fx.astype(int); b=fz.astype(int); fx=fx-a; fz=fz-b; h0,h1,h2,h3=HH[b,a],HH[b,a+1],HH[b+1,a],HH[b+1,a+1]; return np.where(fx+fz<=1,h0+(h1-h0)*fx+(h2-h0)*fz,h3+(h2-h3)*(1-fx)+(h1-h3)*(1-fz))
_,E0,_,HG=pickle.load(open('roads.pkl','rb')); assert len(E0)==NE and all((E0[i][0],E0[i][1])==tuple(EA[i]) for i in range(0,NE,97))
E1=[list(e) for e in E0]
for i,e in enumerate(E1): e[8]=[(a/LEN0,b/LEN0) for LEN0 in [L[i].length] for a,b in HG.get(i,[])]
# streets on the rim of the gorge stand on a shelf: where the relief drops away under them the road keeps its line
from scipy.spatial import cKDTree
RV=cKDTree(np.load('river.npy')[:,:2]); shelf=0
for it in range(4):
    V0=vspan(E1,L,terr,22.) if it else {}; add=0
    for e in range(NE):
        if (AT[e][0]&15)>6 or LEN_[e]<3 or RV.query(G[e][len(G[e])//2])[0]>420: continue
        m=max(2,int(np.ceil(LEN_[e]/4))+1); q=np.linspace(0,LEN_[e],m); p=np.array([L[e].interpolate(x).coords[0] for x in q]); h=terr(p)
        if e in V0 and V0[e][3].max()>1: v=V0[e]; h=np.where(np.interp(q,v[0],(v[3]>1)*1.)>0,np.maximum(h,np.interp(q,v[0],v[2])),h)
        for k in np.where(abs(np.diff(h))/(q[1]-q[0])>.26)[0]: E1[e][8].append((max(0,q[k]-9)/LEN_[e],min(LEN_[e],q[k+1]+9)/LEN_[e])); add+=1
    print('shelf pass',it,'steep pieces',add)
    if not add: break
VS={}
for i,(s_,h,z,dp,p) in vspan(E1,L,terr,22.).items():
    if dp.max()>1: VS[i]=(s_,h,z,dp)
print('valley bridge edges',len(VS),'highest %.0f'%max((z-h).max() for _,h,z,_ in VS.values()),'lowest %.1f'%min((z-h).min() for _,h,z,_ in VS.values()))
for i in sorted(VS,key=lambda i:-(VS[i][2]-VS[i][1]).max())[:14]: print('  ',i,'len %.0f up %.0f'%(L[i].length,(VS[i][2]-VS[i][1]).max()),np.round(G[i][len(G[i])//2]),'cls',AT[i][0]&15,'grade %.2f'%abs(np.diff(VS[i][2])/np.diff(VS[i][0])).max())
def vup(e,s0): return np.interp(s0,VS[e][0],VS[e][2]-VS[e][1]) if e in VS else 0.
X=[]; un=0
for i,j in zip(*T.query(L,predicate='crosses')):
    if i>=j or set(EA[i])&set(EA[j]): continue
    for p in shapely.get_parts(shapely.intersection(L[i],L[j])):
        if p.geom_type!='Point': continue
        bi,bj,ti,tj=on('is_bridge',i,p),on('is_bridge',j,p),on('is_tunnel',i,p),on('is_tunnel',j,p); si=bi-ti; sj=bj-tj
        if abs(vup(i,L[i].project(p))-vup(j,L[j].project(p)))>4.6: continue # already apart
        if si==sj: un+=1; continue
        u,l=(i,j) if si>sj else (j,i); X.append((u,L[u].project(p),l,L[l].project(p),HW[l]))
print('crossings',len(X),'undecided',un)
# distance along the network from the crossing on the upper road
adj=C.defaultdict(list)
for e,(a,c) in enumerate(EA): adj[a].append((e,c)); adj[c].append((e,a))
LEN=np.array([l.length for l in L]); 
def spread(e,s0,h,flat): # samples of every edge: returns {edge: list of (s from, dist)} as node distances
    R=h*RUN+flat; D={}; hq=[]
    for nd,d in((EA[e][0],s0),(EA[e][1],LEN[e]-s0)):
        if d<R: heapq.heappush(hq,(d,nd))
    while hq:
        d,v=heapq.heappop(hq)
        if v in D and D[v]<=d: continue
        D[v]=d
        for f,w in adj[v]:
            if d+LEN[f]<R and w not in D: heapq.heappush(hq,(d+LEN[f],w))
    return D,R
lev=lambda e,k: min(jr[EA[e][k]]+3,LEN[e]*.4) if deg[EA[e][k]]>2 else 0. # level part at a junction
SM={} # samples per touched edge
def smp(e):
    if e not in SM:
        m=max(2,int(np.ceil(LEN[e]/STEP))+1); lv=np.array([lev(e,0),LEN[e]-lev(e,1)]); u=np.linspace(0,LEN[e],m); u=u[(abs(u[:,None]-lv).min(1)>3)|(u==0)|(u==LEN[e])]; SM[e]=np.unique(np.concatenate([u,lv]))
    return SM[e]
def rise(d,h,flat): t=np.clip(1-(d-flat)/(h*RUN),0,1); return h*t*t*(3-2*t)
hx=np.full(len(X),H0); F={}
def solve():
    F={}
    for q,(u,su,l,sl,hw) in enumerate(X):
        flat=hw+4; D,R=spread(u,su,hx[q],flat); ed={u}
        for v in D: ed|={f for f,_ in adj[v]}
        for e in ed:
            s_=smp(e); d=np.minimum(D.get(EA[e][0],1e9)+s_,D.get(EA[e][1],1e9)+LEN[e]-s_)
            if e==u: d=np.minimum(d,abs(s_-su))
            F[e]=np.maximum(F.get(e,0),rise(d,hx[q],flat))
    return F
for it in range(5):
    F=solve(); lo=np.array([np.interp(sl,SM[l],F[l]) if l in F else 0. for u,su,l,sl,hw in X]); up=np.array([np.interp(su,SM[u],F[u]) for u,su,l,sl,hw in X]); print('pass',it,'clearance min %.1f'%(up-lo).min(),'short',(up-lo<4.6).sum(),'max height %.1f'%max(f.max() for f in F.values())); nx=np.minimum(lo+H0,12.5)
    if (nx<=hx+.05).all(): break
    hx=np.maximum(hx,nx)
# junction discs are level: same height all over a junction
ND={}
for e,f in F.items():
    for k,v in((0,EA[e][0]),(-1,EA[e][1])): ND[v]=max(ND.get(v,0),f[k])
G_=.115
def prop():
    global ND
    hq=[(-h,v) for v,h in ND.items() if h>.03]; heapq.heapify(hq); ND={}
    while hq: # neighbours rise too when a street is too short for the ramp
        h,v=heapq.heappop(hq); h=-h
        if ND.get(v,-1)>=h: continue
        ND[v]=h
        for e,w in adj[v]:
            x=h-G_*max(LEN[e]-lev(e,0)-lev(e,1),.2*LEN[e])
            if x>.03 and x>ND.get(w,0): heapq.heappush(hq,(-x,w))
    for v,h in ND.items():
        for e,_ in adj[v]:
            k=0 if EA[e][0]==v else 1; q=smp(e); a=q if k==0 else LEN[e]-q; F[e]=np.maximum(F.get(e,0),h-G_*np.maximum(0,a-lev(e,k)))
    for e in F:
        for k in(0,1):
            a=SM[e] if k==0 else LEN[e]-SM[e]
            if deg[EA[e][k]]>2: F[e]=np.where(a<=lev(e,k)+.02,ND.get(EA[e][k],0.),F[e])
prop()
DL={}; hq=[] # distance along the network to the nearest place under a bridge
XL=C.defaultdict(list)
for u,su,l,sl,hw in X:
    XL[l].append(sl)
    for nd,d in((EA[l][0],sl),(EA[l][1],LEN[l]-sl)): heapq.heappush(hq,(d,nd))
while hq:
    d,v=heapq.heappop(hq)
    if v in DL or d>80: continue
    DL[v]=d
    for f,w in adj[v]: heapq.heappush(hq,(d+LEN[f],w))
def room(o,so): return .25+G_*max(0,min([abs(so-x) for x in XL.get(o,[])]+[DL.get(EA[o][0],1e9)+so,DL.get(EA[o][1],1e9)+LEN[o]-so])-8)
def close_pairs(): # a ramp that climbs inside the width of the road beside it: that road climbs with it
    rs=[]
    for e in F:
        if e in VS or (AT[e][0]&15)>6: continue
        for q in np.arange(0,LEN[e],3.): 
            f=np.interp(q,SM[e],F[e])
            if .3<f<4.4: rs.append((e,q,f))
    if not rs: return 0
    PQ=np.array([L[e].interpolate(q) for e,q,f in rs]); n=0; a,b=T.query(PQ,predicate='dwithin',distance=11.)
    for k,o in zip(a,b):
        e,q,f=rs[k]
        if o==e or o in VS or (AT[o][0]&15)>6: continue
        if PQ[k].distance(L[o])>HW[e]+HW[o]+.4: continue
        so=L[o].project(PQ[k]); fo=np.interp(so,SM[o],F[o]) if o in F else 0.
        h=min(f-.15,room(o,so))
        if .3<f-fo<1.9 and h>fo+.1: g=smp(o); F[o]=np.maximum(F.get(o,0),np.maximum(0,h-G_*np.maximum(0,abs(g-so)-6))); n+=1
    for e,f in F.items():
        for k,v in((0,EA[e][0]),(-1,EA[e][1])): ND[v]=max(ND.get(v,0),f[k])
    return n
for it in range(4):
    n_=close_pairs(); print('roads beside ramps',n_)
    if not n_: break
    prop()
lo=np.array([np.interp(sl,SM[l],F[l]) if l in F else 0. for u,su,l,sl,hw in X]); up=np.array([np.interp(su,SM[u],F[u]) for u,su,l,sl,hw in X]); print('final clearance min %.1f'%(up-lo).min(),'short',(up-lo<4.6).sum())
sl=[abs(np.diff(f)/np.maximum(np.diff(SM[e]),.5)).max() for e,f in F.items()]; wl=np.concatenate([np.diff(SM[e]) for e in F]); ss=np.concatenate([abs(np.diff(f))/np.diff(SM[e]) for e,f in F.items()]); print('metres steeper than 12%%: %.0f, than 20%%: %.0f'%(wl[ss>.12].sum(),wl[ss>.2].sum())); print('raised edges',len(F),'km %.1f'%(sum((np.diff(SM[e])*((f[1:]+f[:-1])>1)).sum() for e,f in F.items())/1000),'slope p95 %.2f max %.2f'%(np.percentile(sl,95),max(sl)))
# new polylines
pts=[];dk=[];hi=[];of=[0];PCS=C.defaultdict(list)
for e in range(NE):
    g=G[e]; d=np.zeros(len(g))
    ab=np.zeros(len(g))
    if e in F and F[e].max()>.03 or e in VS:
        gs=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(g,axis=0).T))]); fe=F[e] if e in F else np.zeros(2); se=SM[e] if e in F else np.array([0,LEN[e]]); a=np.unique(np.round(np.concatenate([gs,se]+([VS[e][0]] if e in VS else [])),2)); a=a[np.concatenate([[True],np.diff(a)>.3])]; a[-1]=gs[-1]; g=np.stack([np.interp(a,gs,g[:,0]),np.interp(a,gs,g[:,1])],-1); d=np.interp(a,se,fe)
        ab=np.zeros(len(g))
        if e in VS:
            v=VS[e]; on_=np.interp(a,v[0],(v[3]>1).astype(float))>0; k_=np.where(on_)[0]; on_[max(0,k_[0]-1):k_[-1]+2]=True; t_=terr(g); zz=np.maximum(np.interp(a,v[0],v[2]),t_+d); ab=np.where(on_,zz,0); d=np.where(on_,zz-t_,d)
    pts.append(g); dk.append(d); hi.append(ab); of.append(of[-1]+len(g)); c=np.floor(((g[1:]+g[:-1])/2-[X0,Z0])/CH).astype(int); st=0
    for k in range(1,len(c)+1):
        if k==len(c) or (c[k]!=c[st]).any(): PCS[c[st][1]*NCX+c[st][0]].append((e,st,k)); st=k
co=[0];pc=[]
for k in range(NCX*NCZ): pc+=PCS.get(k,[]); co.append(len(pc))
s[4]=np.array(of,'<i4').tobytes(); s[5]=np.concatenate(pts).astype('<f4').tobytes(); s[6]=np.array(co,'<i4').tobytes(); s[7]=np.array(pc,'<i4').tobytes(); raw=b''.join(s)
open(O+'roads.bin','wb').write(struct.pack('<i',len(raw))+struct.pack('<9i',*[len(x) for x in s])+zlib.compress(raw,9)); D=np.concatenate(dk).astype('<f4').tobytes(); open(O+'deck.bin','wb').write(struct.pack('<i',len(D))+zlib.compress(D,9))
assert len(np.concatenate(hi))==len(np.concatenate(dk)); D=np.concatenate(hi).astype('<f4').tobytes(); open(O+'high.bin','wb').write(struct.pack('<i',len(D))+zlib.compress(D,9))
# roads that would run into the solid part of a ramp
rs=[(shapely.LineString(pts[e][k:k+2]),(dk[e][k]+dk[e][k+1])/2,HW[e],e) for e in set(F)|set(VS) for k in range(len(pts[e])-1) if .8<(dk[e][k]+dk[e][k+1])/2<4.3]; R=shapely.STRtree([r[0] for r in rs]); bad=C.Counter()
for e in range(NE):
    m=max(2,int(LEN[e]/6)); q=shapely.line_interpolate_point(L[e],np.linspace(.02,.98,m),normalized=True); he=np.interp(np.linspace(.02,.98,m)*LEN[e],SM[e],F[e]) if e in F else np.zeros(m)
    a,bb=R.query(q,predicate='dwithin',distance=8)
    for i,k in zip(a,bb):
        if rs[k][3]!=e and rs[k][0].distance(q[i])<rs[k][2]+.6 and rs[k][1]-he[i]>.9: bad[e]+=1
print('edges into ramps',len(bad),sorted(bad.values())[-8:],[tuple(np.round(NP[EA[e][0]]).astype(int)) for e,_ in bad.most_common(5)]); X.sort(key=lambda x:-x[4]); print([tuple(np.round(np.asarray(L[x[0]].interpolate(x[1]).coords[0])).astype(int)) for x in X[:6]])
