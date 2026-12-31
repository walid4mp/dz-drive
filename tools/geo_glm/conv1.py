# Overture/OSM + terrarium DEM -> compact game data for Guelma (part 1: roads + terrain)
import shapely.ops,pyarrow.parquet as pq,numpy as np,shapely,struct,zlib,json,math,collections as C,sys
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter,distance_transform_edt,map_coordinates
O='/home/user/dz-drive-game/guelma/'; import os; os.makedirs(O,exist_ok=True)
LON0,LAT0=7.4306,36.4640; KX=111320*math.cos(math.radians(LAT0)); KZ=-110950.0
def P(a): a=np.asarray(a,float); return np.stack([(a[...,0]-LON0)*KX,(a[...,1]-LAT0)*KZ],-1)
X0,Z0=-17408.,-8448.; CELL=16; NCX,NCZ=101,57; NX=NCX*16+1; NZ=NCZ*16+1; HS=60; BASE=None   # BASE: metres taken off the real altitude
def ring(d,p,v): d.polygon([tuple(q) for q in (P(np.asarray(p.coords))-[X0,Z0])/CELL],fill=v)
def polys(g): return [g] if g.geom_type=='Polygon' else list(g.geoms) if g.geom_type in('MultiPolygon','GeometryCollection') else []
if __name__=='__main__':
    # ---- DEM
    T={}
    for f in os.listdir('dem'): x,y=map(int,f[:-4].split('_')); a=np.asarray(Image.open('dem/'+f).convert('RGB')).astype(float); T[x,y]=a[...,0]*256+a[...,1]+a[...,2]/256-32768
    xs=sorted({k[0] for k in T}); ys=sorted({k[1] for k in T}); D=np.block([[T[x,y] for x in xs] for y in ys])
    gx=np.arange(NX)*CELL+X0; gz=np.arange(NZ)*CELL+Z0; lon=gx/KX+LON0; lat=gz/KZ+LAT0; n=2**12
    px=(lon+180)/360*n*256-xs[0]*256-.5; py=(1-np.arcsinh(np.tan(np.radians(lat)))/math.pi)/2*n*256-ys[0]*256-.5
    from scipy.ndimage import median_filter,binary_dilation
    M_=median_filter(D,21); bad=binary_dilation(abs(D-M_)>110,iterations=6); from scipy.interpolate import griddata; print('false relief pixels',int(bad.sum()),np.argwhere(bad)[::max(1,int(bad.sum()/4))].tolist()[:5])   # pits in the free relief data
    if bad.any():
        rim=binary_dilation(bad,iterations=3)&~bad; D[bad]=griddata(np.argwhere(rim),D[rim],np.argwhere(bad),method='linear',fill_value=float(np.median(D[rim])))
    H=map_coordinates(D,np.meshgrid(py,px,indexing='ij'),order=1,mode='nearest')
    sea=np.zeros((NZ,NX),bool); print('altitude',H.min(),H.max())
    BASE=float(np.floor(H.min()))-60.; H=H-BASE   # everything stays well above the level 0 of the game
    s1=gaussian_filter(H,3.4); s2=gaussian_filter(H,.7); gy,gg=np.gradient(s1,CELL); sl=np.hypot(gy,gg); w=np.clip((sl-.05)/.12,0,1); RAW=H; H=s1*(1-w)+s2*w
    # ---- the gorge: the bed only falls downstream and the walls stand steep above it (the free relief data blurs a 60 m wide canyon)
    ls=[shapely.LineString(P(np.asarray(shapely.from_wkb(r['geometry']).coords))) for r in pq.read_table('water.parquet').to_pylist() if r['subtype']=='river' and any(k in ((r['names'] or {}).get('primary') or '') for k in('سيبوس','Seybouse','Bouhamdane')) and shapely.from_wkb(r['geometry']).geom_type=='LineString']
    rv=ls.pop(max(range(len(ls)),key=lambda k:ls[k].length)); rv=np.asarray(rv.coords); ls=[np.asarray(l.coords) for l in ls]
    while ls: # join the pieces end to end
        c=[(np.hypot(*(rv[-1]-l[0])),k,'e') for k,l in enumerate(ls)]+[(np.hypot(*(rv[0]-l[-1])),k,'s') for k,l in enumerate(ls)]; d_,k,m=min(c); print('  river gap %.0f'%d_)
        if d_>2500: break
        l=ls.pop(k); rv=np.concatenate([rv,l]) if m=='e' else np.concatenate([l,rv])
    rl=shapely.LineString(rv); q=np.asarray(rl.segmentize(8).coords); q=q[(q[:,0]>X0)&(q[:,0]<X0+NX*CELL-16)&(q[:,1]>Z0)&(q[:,1]<Z0+NZ*CELL-16)]
    from scipy.ndimage import minimum_filter
    mn=minimum_filter(RAW,5); bed=mn[np.round((q[:,1]-Z0)/CELL).astype(int),np.round((q[:,0]-X0)/CELL).astype(int)]
    if bed[:50].mean()<bed[-50:].mean(): q=q[::-1]; bed=bed[::-1]
    bed=np.minimum.accumulate(bed); bed=np.interp(np.arange(len(bed)),np.arange(0,len(bed),1),gaussian_filter(bed,12)); print('river',len(q)*8,'m, bed',bed[0]+BASE,bed[-1]+BASE)
    from scipy.spatial import cKDTree
    GX,GZ=np.meshgrid(gx,gz); dr,ir=cKDTree(q).query(np.stack([GX.ravel(),GZ.ravel()],-1),distance_upper_bound=140); ok=dr<140; CV_=np.full(GX.size,1e9); CV_[ok]=bed[ir[ok]]+np.maximum(0,dr[ok]-15)*.45+np.maximum(0,dr[ok]-60)*3; CV_=CV_.reshape(GX.shape); HP=np.minimum(H,CV_); print('carved deepest %.0f cells %d'%((H-HP).max(),(H-HP>3).sum())); H=HP
    q_r=q.copy()
    # ---- roads
    S=pq.read_table('segment.parquet').to_pylist(); A={r['id']:r for r in pq.read_table('seg2.parquet').to_pylist()}
    CL={'motorway':0,'trunk':1,'primary':2,'secondary':3,'tertiary':4,'residential':5,'unclassified':5,'living_street':5,'service':6,'track':7,'unknown':5,'pedestrian':8}
    W=[11.5,9.5,9,8,7.5,6.6,5,4.5,5]; W1=[11,9,8,7.5,6.5,5.6,4.6,4.5,5]
    use=C.Counter(); segs=[]
    for s in S:
        c=CL.get(s['class']); a=A.get(s['id'],{})
        if 'ملاح' in ((s['names'] or {}).get('primary') or ''): print('mellah',s['class'],s['names']['primary']); c=8
        if s['subtype']!='road' or c is None or a.get('subclass') in('parking_aisle','driveway') : continue
        one=0
        for r in a.get('access_restrictions') or []:
            w_=r['when'] or {}
            if r['access_type']=='denied' and not w_.get('mode') and not w_.get('vehicle') and not w_.get('during'):
                if w_.get('heading')=='backward': one=1
                elif w_.get('heading')=='forward': one=2
        g=shapely.from_wkb(s['geometry']); cs=sorted((k['at'],k['connector_id']) for k in s['connectors']); fl=[f for q in (s['road_flags'] or []) for f in (q['values'] or [])]
        nm=s['names'] and [s['names']['primary'],dict(s['names']['common'] or []) if s['names']['common'] else {}]
        br=[tuple(q['between'] or [0,1]) for q in (s['road_flags'] or []) if 'is_bridge' in (q['values'] or [])]
        segs.append((g,c,one,cs,nm,a.get('subclass')=='link',br)); 
        for _,k in cs: use[k]+=1
        use[cs[0][1]]+=1; use[cs[-1][1]]+=1
    nid={}; npos=[]; names=['']; nidx={'':0}; E=[]
    for g,c,one,cs,nm,link,tun in segs:
        co=P(np.asarray(g.coords)); 
        if one==2: co=co[::-1]; cs=[(1-t,k) for t,k in cs][::-1]; tun=[(1-v,1-u) for u,v in tun]; one=1
        ln=shapely.LineString(co); cut=[q for q in cs if use[q[1]]>1]
        key=''
        if nm:
            ar=nm[1].get('ar',''); pr=nm[0]
            isar=any('\u0600'<=ch<='\u06ff' for ch in pr); fr=nm[1].get('fr','' if isar else pr) or pr; ar,fr=[' '.join(x for x in v.split() if not any('\u2d30'<=ch<='\u2d7f' for ch in x)) for v in(ar,fr)]; ar=ar or (pr if isar else ''); key=ar+'|'+fr
        if key not in nidx: nidx[key]=len(names); names.append(key)
        for (t0,k0),(t1,k1) in zip(cut,cut[1:]):
            sub=shapely.ops.substring(ln,t0,t1,normalized=True) if hasattr(shapely,'ops') else None
            if sub is None or sub.length<.5 and k0!=k1: pass
            if sub is None or sub.geom_type!='LineString' or sub.length<.3: continue
            q=np.asarray(sub.simplify(.25).segmentize(90).coords)
            if (q[:,0]<X0+40).any() or (q[:,0]>X0+NX*CELL-60).any() or (q[:,1]>Z0+NZ*CELL-60).any() or (q[:,1]<Z0+40).any(): continue
            for k,pt in((k0,q[0]),(k1,q[-1])):
                if k not in nid: nid[k]=len(npos); npos.append(pt)
            q[0]=npos[nid[k0]]; q[-1]=npos[nid[k1]]
            w_=(W1 if one else W)[c]; E.append([nid[k0],nid[k1],c,one,w_*(.72 if link and c<3 else 1),nidx[key],q,[((max(u,t0)-t0)/(t1-t0),(min(v,t1)-t0)/(t1-t0)) for u,v in tun if min(v,t1)-max(u,t0)>1e-4]])
    # keep the main connected part
    par=list(range(len(npos)))
    def f(a):
        while par[a]!=a: par[a]=par[par[a]]; a=par[a]
        return a
    for e in E: par[f(e[0])]=f(e[1])
    sz=C.Counter(); 
    for e in E: sz[f(e[0])]+=1
    big=sz.most_common(1)[0][0]; 
    dg=C.Counter(k for e in E for k in e[:2] if f(e[0])==big); cand=[k for k in dg]; cp=np.array([npos[k] for k in cand])   # the footbridge joins the streets at both ends
    for e in [e for e in E if e[2]==8 and e[7] and f(e[0])!=big]:
        for k in(0,1):
            p=np.array(npos[e[k]]); o=np.array(npos[e[1-k]]); dd=np.hypot(*(cp-p).T)+1e4*(((cp-p)@(o-p))>0); t=int(dd.argmin()); print('footbridge end joined over %.0f m'%dd[t]); E.append([e[k],cand[t],8,0,3.2,0,np.array([p,npos[cand[t]]]),[]]); par[f(e[k])]=f(big)
        e[4]=3.2
    big=f(big); sz[big]=sum(f(e[0])==big for e in E); print('edges',len(E),'main part',sz[big],'next',sz.most_common(4)[1:]); E=[e for e in E if f(e[0])==big]
    # clearance to buildings -> narrower streets where the real houses are close
    BP=[]
    for r in pq.read_table('building.parquet',columns=['geometry']).to_pylist():
        for p in polys(shapely.from_wkb(r['geometry'])): BP.append(shapely.Polygon(P(np.asarray(p.exterior.coords))))
    tr=shapely.STRtree(BP); lines=[shapely.LineString(e[6]) for e in E]; smp=[]; own=[]
    for i,l in enumerate(lines):
        m=max(1,int(l.length/12)); 
        for k in range(m): smp.append(l.interpolate((k+.5)/m,normalized=True)); own.append(i)
    pi,bi=tr.query(smp,predicate='dwithin',distance=9); dd=shapely.distance(np.array(smp)[pi],np.array(BP)[bi]); md=np.full(len(smp),9.); np.minimum.at(md,pi,dd); cl=C.defaultdict(list)
    for o,v in zip(own,md): cl[o].append(v)
    nar=0
    for i,e in enumerate(E):
        c25=np.percentile(cl[i],25); w=min(e[4],max(4.4,2*(c25-.5))); nar+=w<e[4]-.1; e[4]=w; e.insert(7,max(0,min(3.0 if e[2]<5 else 2.2,c25-w/2-.15)) if e[2] in(1,2,3,4,5,8) else 0)
    print('narrowed',nar,'blocked samples',(md<1.5).mean())
    # ---- bake road profile in the height grid
    def hs(p): fx=(p[:,0]-X0)/CELL; fz=(p[:,1]-Z0)/CELL; return map_coordinates(H,[fz,fx],order=1,mode='nearest')
    from span import hang
    HG=hang(E,lines,hs)   # per edge: list of (s0,s1) metres that stay in the air
    from span import solve as vspan
    E1=[list(e) for e in E]
    for i,e in enumerate(E1): e[8]=[(a/lines[i].length,b/lines[i].length) for a,b in HG.get(i,[])]
    VZ={i:v for i,v in vspan(E1,lines,hs,130.).items() if v[3].max()>3}   # gentle approach on both sides of a valley bridge
    num=np.zeros_like(H); den=np.zeros_like(H); near=np.full(H.shape,1e3)
    nh=np.zeros(len(npos)); nh[:]=hs(np.array(npos))
    for ei,(e,l) in enumerate(zip(E,lines)):
        m=max(2,int(l.length/8)+1); t=np.linspace(0,1,m); q=np.array([x.coords[0] for x in shapely.line_interpolate_point(l,t,normalized=True)]); h=np.maximum(hs(q),1.6)
        for _ in range(8 if e[2]>3 else 24): h[1:-1]=(h[:-2]+2*h[1:-1]+h[2:])/4
        hw=e[4]/2; R=hw+22; wt=[6,5,4,3,2,1,.6,.5,.6][e[2]]; fx=np.zeros(m)
        if ei in VZ: v=VZ[ei]; h=np.where(np.interp(t*l.length,v[0],(v[3]>0)*1.)>.5,np.interp(t*l.length,v[0],v[2]),h); fx=np.interp(t*l.length,v[0],(v[3]>0)*1.)>.5
        ci=np.round((q-[X0,Z0])/CELL).astype(int)
        for (a,b),(x,z),y,sm,big_ in zip(ci,q,h,t*l.length,fx):
            if any(u-2<sm<v+2 for u,v in HG.get(ei,[])): continue
           
            i0,i1,j0,j1=max(b-2,0),min(b+3,NZ),max(a-2,0),min(a+3,NX); xx=np.arange(j0,j1)*CELL+X0-x; zz=np.arange(i0,i1)*CELL+Z0-z; r=np.hypot(xx[None],zz[:,None]); k=(60 if big_ else wt)/(1+(r/7)**4); num[i0:i1,j0:j1]+=k*y; den[i0:i1,j0:j1]+=k; near[i0:i1,j0:j1]=np.minimum(near[i0:i1,j0:j1],r-hw)
    rd=np.where(den>0,num/np.maximum(den,1e-9),H); k=1-np.clip((near-12)/16,0,1); H=np.where(sea&(near>10),H,H*(1-k)+rd*k); m=near<14; H=np.where(m,gaussian_filter(H,.7),H)
    H=np.where(near>7,np.minimum(H,CV_),H)
    for _ in range(3): # no rock teeth of the 16 m grid across the water
        for (x_,z_),y_ in zip(q_r,bed):
            a_,b_=int((x_-X0)/16),int((z_-Z0)/16)
            for v_ in(b_,b_+1):
                for u_ in(a_,a_+1):
                    if 0<=v_<H.shape[0] and 0<=u_<H.shape[1] and near[v_,u_]>12: H[v_,u_]=min(H[v_,u_],y_+4)
    np.save('H.npy',H); np.save('river.npy',np.c_[q_r,bed]); json.dump({'x0':X0,'z0':Z0,'cell':CELL,'nx':NX,'nz':NZ,'ncx':NCX,'ncz':NCZ,'hs':HS,'scale':1,'lon':LON0,'lat':LAT0,'dry':1,'base':BASE},open(O+'meta.json','w')); np.save('sea.npy',sea); assert (H+50).max()*HS<65535; u=np.clip((H+50)*HS,0,65535).astype('<u2'); open(O+'h.bin','wb').write(zlib.compress(u.tobytes(),9)); print('h',H.min(),H.max(),os.path.getsize(O+'h.bin'))
    # ---- write road graph (renumber nodes)
    rn={}; NP=[]
    for e in E:
        for k in(0,1):
            if e[k] not in rn: rn[e[k]]=len(NP); NP.append(npos[e[k]])
            e[k]=rn[e[k]]
    used=sorted({e[5] for e in E}); rm={u:i for i,u in enumerate(used)}
    if 0 not in rm: rm={0:0,**{u:i+1 for i,u in enumerate(used)}}
    nl=['']*len(rm)
    for u,i in rm.items(): nl[i]=names[u]
    sig=np.zeros(len(NP),'u1'); inf=[(r['class'],P(np.asarray(shapely.from_wkb(r['geometry']).centroid.coords))[0]) for r in pq.read_table('infrastructure.parquet').to_pylist()]
    tn=shapely.STRtree([shapely.Point(p) for p in NP]); deg=C.Counter(k for e in E for k in e[:2])
    for c,p in inf:
        if c=='traffic_signals':
            for i in tn.query(shapely.Point(p),predicate='dwithin',distance=35):
                if deg[i]>=3: sig[i]=1
    pts=np.concatenate([e[6] for e in E]); off=np.cumsum([0]+[len(e[6]) for e in E])
    ch=C.defaultdict(list)  # chunk -> pieces (edge,i0,i1)
    CH=256.
    for i,e in enumerate(E):
        q=e[6]; c=np.floor(((q[1:]+q[:-1])/2-[X0,Z0])/CH).astype(int); st=0
        for k in range(1,len(c)+1):
            if k==len(c) or (c[k]!=c[st]).any(): ch[c[st][1]*NCX+c[st][0]].append((i,st,k)); st=k
    co=[0]; pc=[]
    for k in range(NCX*NCZ): pc+=ch.get(k,[]); co.append(len(pc))
    B=[np.array(NP,'<f4'),np.array([[e[0],e[1]] for e in E],'<i4'),np.array([[e[2]|e[3]<<4,round(e[4]*10),round(e[7]*10),0] for e in E],'u1'),np.array([rm[e[5]] for e in E],'<i4'),np.array(off,'<i4'),pts.astype('<f4'),np.array(co,'<i4'),np.array(pc,'<i4'),sig]
    raw=b''.join(x.tobytes() for x in B); hd=struct.pack('<9i',*[x.nbytes for x in B]); z=zlib.compress(raw,9); open(O+'roads.bin','wb').write(struct.pack('<i',len(raw))+hd+z)
    json.dump(nl,open(O+'names.json','w'),ensure_ascii=False,separators=(',',':')); print('nodes',len(NP),'edges',len(E),'pts',len(pts),'names',len(nl),'signals',sig.sum(),'km',sum(l.length for l in lines)/1000,'bytes',len(z)); 
    import pickle; pickle.dump((NP,E,nl,HG),open('roads.pkl','wb'))
