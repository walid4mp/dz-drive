# part 2: buildings, land cover, places
from conv1 import *
import pickle,hashlib,shapely.ops
from concurrent.futures import ProcessPoolExecutor
NP_,E,nl=pickle.load(open('roads.pkl','rb')); H=np.load('H.npy'); sea=np.load('sea.npy')
CEN=P([-0.6430,35.7000]); OLD=P([-0.6540,35.7060]); ROADS=[(shapely.LineString(e[6]),e[4],e[2]) for e in E]
EAST=[(P([-0.5898,35.7238]),1500),(P([-0.6084,35.7104]),900),(P([-0.6250,35.7113]),500),(P([-0.5879,35.7028]),1300),(P([-0.5634,35.6989]),1300),(P([-0.5382,35.7560]),1800),(P([-0.5675,35.7199]),1300)]
VIL=[(P([-0.5598,35.7433]),1500),(P([-0.6528,35.6731]),900),(P([-0.7539,35.7400]),2500),(P([-0.8104,35.7012]),2500),(P([-0.7992,35.7689]),2000)]
# districts with an architecture of their own: self-built Chteibo / Hai Nedjma, new towers of the east, white villas of the coast
CHT=[(P([-0.5735,35.6470]),1500),(P([-0.5830,35.6400]),1300)]; NEW=[(P([-0.5898,35.7238]),1300),(P([-0.5382,35.7560]),1900),(P([-0.5675,35.7199]),900),(P([-0.6084,35.7104]),500)]
SEA=[(P([-0.7539,35.7400]),2500),(P([-0.7992,35.7689]),2000),(P([-0.5598,35.7433]),1300),(P([-0.8800,35.7100]),2500)]
def inn(c,L): return any(np.hypot(*(c-q))<R for q,R in L)
def rnd(p,k=0): return int(hashlib.md5(b'%d,%d,%d'%(int(p[0]),int(p[1]),k)).hexdigest()[:8],16)/2**32
def one(a):
    wkb,cls,sub,fl,ht,nm=a; tr=TR; out=[]; goo=cls=='gob'
    for p in polys(shapely.from_wkb(wkb)):
        if not goo: p=shapely.Polygon(P(np.asarray(p.exterior.coords)))
        if not p.is_valid: p=p.buffer(0)
        if p.geom_type!='Polygon': p=max(p.geoms,key=lambda q:q.area)
        if p.area<14 or cls in('roof','shelter'): continue
        idx=tr.query(p,predicate='dwithin',distance=9); near=9
        for i in idx:
            l,w,c=ROADS[i]; dd=p.distance(l); near=min(near,dd-w/2+(3 if c>5 else 0))
            if dd<w/2+.25 and p.geom_type=='Polygon': 
                p=p.difference(l.buffer(w/2+.3)); 
                if p.geom_type!='Polygon': p=max(p.geoms,key=lambda q:q.area) if len(p.geoms) else shapely.Polygon()
        if p.is_empty or p.area<14: continue
        q=p.simplify(.6); 
        if q.geom_type!='Polygon' or q.is_empty: continue
        co=np.asarray(shapely.Polygon(q.exterior.coords).normalize().exterior.coords)[:-1]; 
        if len(co)>120: co=np.asarray(p.simplify(2).exterior.coords)[:-1]
        c=np.array([p.centroid.x,p.centroid.y]); A=p.area; r=rnd(c); r2=rnd(c,1); mr=p.minimum_rotated_rectangle; e=np.asarray(mr.exterior.coords); s1=np.hypot(*(e[1]-e[0])); s2=np.hypot(*(e[2]-e[1])); wd,ln=min(s1,s2),max(s1,s2); fill=A/max(1,wd*ln)
        dc=np.hypot(*(c-CEN)); do=np.hypot(*(c-OLD)); ea=any(np.hypot(*(c-q))<R for q,R in EAST); vi=any(np.hypot(*(c-q))<R for q,R in VIL); n=None; st=0
        if cls=='mosque' or sub=='religious' or 'مسجد' in nm or 'Mosqu' in nm: st=5; n=2.6
        elif sub in('education','medical','civic') : st=7; n={'medical':4,'civic':3}.get(sub,2.4)
        elif sub in('industrial','military') or cls in('warehouse','hangar','storage_tank','supermarket'): st=4; n=2.4
        elif cls=='stadium': st=9; n=4
        elif do<650 and A<900: st=6; n=2+int(r*3)
        elif dc<1700 and A>70: st=1; n=3+int(r*4)+(A>350)
        elif cls=='apartments' or (A>170 and 8<wd<19 and fill>.6 and ln>17) :
            st=3 if ea and r2<.6 else 2; n=5+(int(r*5)+3 if ea and wd>14 else 0) if dc>1700 else 6
        elif A>2200: st=4 if not ea else 3; n=2.6 if st==4 else 5
        elif A>420: st=3 if ea else 7 if r<.4 else 2; n=(3+int(r*4)) if ea else 2+int(r*3)
        elif vi: st=0; n=1+int(r*2.2)
        elif A<45: st=0; n=1
        else: st=0; n=[1,2,2,3,3,4][int(r*6)] if A>85 else 1+int(r*2.4)
        if inn(c,CHT) and st in(0,2,3) and A<700: # planned lots built by their owners: ground floor + 1..3, garage or shop below, often still bare brick
            st=10 if r2<.42 else 11; n=1 if A<38 else 1+int(r*2.2) if A<70 else 2+int(r*2.6)
        elif inn(c,NEW) and st in(2,3) and A>230: st=12
        elif inn(c,SEA) and st in(0,2) and A<420: st=13; n=max(2,min(n,3)) if A>60 else 1
        if goo and sea[min(NZ-1,int(round((c[1]-Z0)/CELL))),min(NX-1,int(round((c[0]-X0)/CELL)))]: continue   # ships and buoys
        if st!=5 and A>(420 if inn(c,CHT) else 60) and (len(SI.query(shapely.Point(c),predicate='within')) or QUAY(c)): st=4; n=2.4 if A<900 else 3
        for ki in [LK[i] for i in SC.query(shapely.Point(c),predicate='within')[:1]]:
            if st!=5: st=7; n=max(1,min(int(n),4)) if ki=='school' else 4
        if A>5000 and (np.hypot(*(c-P([-.6064,35.6203])))<200 or np.hypot(*(c-P([-.6108,35.6184])))<200): st=12; n=3   # the two passenger terminals
        eh=height(p); nr=max(1,round(eh/3.1)) if eh else None
        if nr and not fl and st not in(4,5,9): # measured height decides the floors, and tall or low ones change their kind
            n=nr
            if st in(0,6,11,10,13) and n>=6: st=3 if ea else 2
            elif st in(2,3,12) and n<=2 and A<300: st=0
            elif st==2 and n>=9 and ea: st=3
        if fl: n=fl
        h=n*3.1+(1.0 if st not in(0,6) else .5)
        if ht and ht>3: h=ht
        elif eh and not fl and st==4: h=min(max(eh,4.),24)
        shop=near<4.5 and st in(0,1,2,3,6,10,11,12) and n>=2 and r2<(.85 if st==1 else .45 if st in(0,6) else .62 if st in(10,11) else .5)
        out.append((c,st|(128 if shop else 0),h,co))
    return out
PA,PB=P([-.6515,35.7440]),P([-.6050,35.7062])
def QUAY(c): return PA[0]<c[0]<PB[0] and c[1]<PB[1] and c[1]>PA[1] and H[int((c[1]-Z0)/CELL),int((c[0]-X0)/CELL)]<13   # the port, below the cliff
def height(p): # 2023 height above ground (Open Buildings 2.5D), upper quarter inside the footprint
    x0,z0,x1,z1=p.bounds; i0,i1=int((x0+24576)/2),int((x1+24576)/2)+1; j0,j1=int((z0+14848)/2),int((z1+14848)/2)+1; a=HG[max(0,j0):j1,max(0,i0):i1]
    if a.size==0: return None
    X,Z=np.meshgrid(np.arange(max(0,i0),max(0,i0)+a.shape[1])*2-24575,np.arange(max(0,j0),max(0,j0)+a.shape[0])*2-14847); m=shapely.contains_xy(p,X,Z); v=a[m] if m.sum()>2 else a.ravel(); v=v[v>8]
    return float(np.percentile(v,75))/4 if len(v)>1 else None
def party(B): # walls that stand against a neighbour at least as high are never seen
    G=[shapely.Polygon(b[3]) for b in B]; T=shapely.STRtree(G); H=np.array([b[2] for b in B]); own=[];pts=[];eid=[]; ne=0
    for i,b in enumerate(B):
        co=b[3]; A=.5*np.sum(co[:,0]*np.roll(co[:,1],-1)-np.roll(co[:,0],-1)*co[:,1]); d=np.roll(co,-1,0)-co; L=np.hypot(d[:,0],d[:,1])+1e-9; nn=np.stack([d[:,1],-d[:,0]],1)/L[:,None]*(1 if A>0 else -1)
        for t in(.12,.5,.88): pts.append(co+d*t+nn*.45)
        k=np.arange(len(co))+ne; eid+=[k,k,k]; own.append(np.full(3*len(co),i)); ne+=len(co)
    pts=np.concatenate(pts); eid=np.concatenate(eid); own=np.concatenate(own); q=T.query(shapely.points(pts),predicate='intersects'); ok=(q[1]!=own[q[0]])&(H[q[1]]>=H[own[q[0]]]-.6); hit=np.zeros(len(pts),bool); hit[q[0][ok]]=True; c=np.bincount(eid,hit,ne)>=3; o=0; out=[]
    for b in B: out.append(c[o:o+len(b[3])]); o+=len(b[3])
    print('hidden walls %.2f'%c.mean()); return out
def init():
    global TR,SC,LK,HG,SI; HG=np.load('gob/h.npy',mmap_mode='r'); TR=shapely.STRtree([r[0] for r in ROADS]); a=[r for r in pq.read_table('land_use.parquet').to_pylist() if r['class'] in('school','hospital') and shapely.from_wkb(r['geometry']).geom_type=='Polygon']
    SI=shapely.STRtree([shapely.Polygon(P(np.asarray(q.exterior.coords))) for r in pq.read_table('land_use.parquet').to_pylist() if r['class'] in('industrial','port','harbour','railway','depot','military') for q in polys(shapely.from_wkb(r['geometry']))])
    SC=shapely.STRtree([shapely.Polygon(P(np.asarray(shapely.from_wkb(r['geometry']).exterior.coords))) for r in a]); LK=[r['class'] for r in a]
if __name__=='__main__':
    R=pq.read_table('building.parquet',columns=['geometry','class','subtype','num_floors','height','names']).to_pylist(); a=[(r['geometry'],r['class'],r['subtype'],r['num_floors'],r['height'],(r['names'] or {}).get('primary') or '') for r in R]+[(w,'gob','',None,None,'') for w in pickle.load(open('gob/new.pkl','rb'))]
    with ProcessPoolExecutor(4,initializer=init) as ex: B=[b for o in ex.map(one,a,chunksize=2000) for b in o]
    PW=party(B); B=[b+(w,) for b,w in zip(B,PW)]
    CH=256.; NCX,NCZ=148,110; ch=C.defaultdict(list)
    for c,st,h,co,pw in B:
        k=np.floor((c-[X0,Z0])/CH).astype(int)
        if 0<=k[0]<NCX and 0<=k[1]<NCZ and len(co)>2: ch[k[1]*NCX+k[0]].append((c,st,h,co,k,pw))
    off=[0]; body=b''; parts=[]; pos=0
    for i in range(NCX*NCZ):
        for c,st,h,co,k,pw in ch.get(i,[]):
            o=np.array([X0+(k[0]+.5)*CH,Z0+(k[1]+.5)*CH]); q=np.round((co-o)*10).clip(-32000,32000).astype('<i2')
            ar=np.sum(q[:,0]*1.*np.roll(q[:,1],-1)-np.roll(q[:,0],-1)*1.*q[:,1])
            if ar<0: q=q[::-1]; pw=np.roll(pw[::-1],-1)     # x right, z down: positive area
            q[:,0]=(q[:,0]&~1)|pw     # last bit of x: the wall after this corner is a party wall
            b=struct.pack('<BBH',st,len(q),int(h*10))+q.tobytes(); parts.append(b); pos+=len(b)
        off.append(pos)
    raw=np.array(off,'<i4').tobytes()+b''.join(parts); open(O+'bld.bin','wb').write(struct.pack('<i',len(raw))+zlib.compress(raw,9)); print('buildings',len(B),'max/chunk',max(map(len,ch.values())),'bytes',os.path.getsize(O+'bld.bin'),C.Counter(b[1]&127 for b in B)); pickle.dump([b[:4] for b in B],open('bld.pkl','wb'))
    # ---- land cover, 16 m : 0 dry ground 1 town 2 forest 3 farmland 4 sand 5 lawn 6 rock 7 concrete 8 salt lake 9 pitch 10 scrub
    im=Image.new('L',(NX,NZ),0); d=ImageDraw.Draw(im); cen=np.array([b[0] for b in B]); hst,_,_=np.histogram2d(cen[:,1],cen[:,0],bins=[np.arange(NZ+1)*CELL+Z0-8,np.arange(NX+1)*CELL+X0-8]); urb=gaussian_filter(hst,2.2)>.05
    G={}
    LU=[('land_use',{'farmland':3,'orchard':3,'meadow':3,'residential':1,'industrial':7,'works':7,'commercial':1,'retail':1,'park':5,'garden':5,'grass':5,'village_green':5,'cemetery':10,'plaza':7,'pedestrian':7}),('land',{'wood':2,'forest':2,'scrub':10,'beach':4,'sand':4,'bare_rock':6,'grassland':10}),('land_use',{'pitch':9,'track':9,'quarry':6})]
    for f,m in LU:
        for r in pq.read_table(f+'.parquet').to_pylist():
            if r['class'] in m:
                for p in polys(shapely.from_wkb(r['geometry'])): ring(d,p.exterior,m[r['class']]); 
    g=np.asarray(im).copy(); g[urb&(g==0)]=1; den=gaussian_filter(hst,1.6); g[(den>.30)&(g==1)]=12; print('paved',(g==12).mean()); im=Image.fromarray(g); d=ImageDraw.Draw(im)
    for r in pq.read_table('water.parquet').to_pylist():
        if r['subtype'] in('lake','pond'): [ring(d,p.exterior,8) for p in polys(shapely.from_wkb(r['geometry']))]
    aero=[]
    for r in pq.read_table('infrastructure.parquet').to_pylist():
        if r['class'] in('apron','taxiway','runway','pier','breakwater'):
            gg=shapely.from_wkb(r['geometry']); 
            for p in polys(gg): ring(d,p.exterior,7)
            aero.append([r['class'],gg])
    g=np.asarray(im).copy(); gy,gx=np.gradient(H,CELL); sl=np.hypot(gy,gx); g[(sl>.55)&(g!=4)&~sea]=6; dw=distance_transform_edt(~sea)*CELL; g[(dw<30)&(g==0)&(sl<.12)&~sea]=4; g[sea]=11
    open(O+'cover.bin','wb').write(zlib.compress(g.astype('u1').tobytes(),9)); np.save('cover.npy',g); print('cover',np.bincount(g.ravel())/g.size,os.path.getsize(O+'cover.bin'))
    # ---- places
    TY={'gas_station':'fuel','police_station':'police','hospital':'hosp','coffee_shop':'cafe','cafe':'cafe','restaurant':'food','fast_food_restaurant':'food','hotel':'hotel','muslim_place_of_worship':'mosque','shopping_mall':'mall','department_store':'mall','stadium_arena':'stadium','beach':'beach','park':'park','college_university':'uni','historic_site':'old','airport':'air','pharmacy_and_drug_store':'pharm','auto_dealer':'cars','automotive_service':'garage'}
    PL=[]; cnt=C.Counter()
    def add(n,t,p,c=1):
        p=P(p); 
        if not(X0+300<p[0]<X0+NX*CELL-300 and Z0<p[1]<Z0+NZ*CELL-300): return
        i=[int((p[1]-Z0)/CELL),int((p[0]-X0)/CELL)]
        ar=' '.join(w for w in n.split() if any('\u0600'<=x<='\u06ff' for x in w)); fr=' '.join(w for w in n.split() if not any(ord(x)>0x250 for x in w)).strip(' -/|()')
        ar,fr=[' '.join(w[:len(w)//2] if len(w)%2==0 and w[:len(w)//2]==w[len(w)//2:] else w) for w in(ar.split(),fr.split())]
        PL.append([ar,fr,t,round(p[0]),round(p[1])]); cnt[t]+=1
    I=pq.read_table('infrastructure.parquet').to_pylist()
    pn=pq.read_table('place.parquet'); print([x for x in set(pn['basic_category'].to_pylist()) if x and any(k in x for k in('fuel','gas','police','mosque','pharm','park','fire'))])
    for r in pn.to_pylist():
        t=TY.get(r['basic_category']); n=(r['names'] or {}).get('primary') or ''
        if t and r['confidence']>(.25 if t in('fuel','police') else .6) and n: add(n,t,np.asarray(shapely.from_wkb(r['geometry']).coords)[0])
    for r in pq.read_table('division.parquet').to_pylist():
        n=r['names']; 
        if r['subtype'] in('county','region','country'): continue
        c=dict(n['common'] or []); s=' '.join(dict.fromkeys([c.get('ar',''),c.get('fr',''),n['primary']] if c.get('ar') and c.get('fr') else [n['primary'],c.get('ar',''),c.get('fr','')])); add(s,'hood',np.asarray(shapely.from_wkb(r['geometry']).coords)[0])
    for r in I:
        if r['class'] in('parking','bus_stop','storage_tank','communication_tower','artwork','fountain','viewpoint','water_tower','power_tower'):
            c=shapely.from_wkb(r['geometry']).centroid; add((r['names'] or {}).get('primary') or '',r['class'],[c.x,c.y])
    for r in pq.read_table('land.parquet').to_pylist():
        if r['class']=='tree': add('','tree',np.asarray(shapely.from_wkb(r['geometry']).coords)[0])
        if r['class']=='tree_row':
            gg=shapely.from_wkb(r['geometry']); gg=gg.exterior if gg.geom_type=='Polygon' else gg; q=shapely.LineString(P(np.asarray(gg.coords))); 
            for k in range(int(q.length/9)+1): p=q.interpolate(k*9); PL.append(['','','tree',round(p.x),round(p.y)])
    lc=C.Counter()
    for r in pq.read_table('land_use.parquet').to_pylist():
        k={'school':'school','hospital':'hosp','clinic':'hosp','stadium':'stadium','university':'uni','college':'uni','park':'park','cemetery':'cem','kindergarten':'school'}.get(r['class']); n=r['names'] or {}
        if k and n.get('primary'):
            c=dict(n.get('common') or []); ar=c.get('ar',''); fr=c.get('fr',''); g=shapely.from_wkb(r['geometry']).centroid; pr=n['primary'].replace(';',' '); add(' '.join([ar,fr]) if ar and fr else pr if not ar else ar+' '+(' '.join(w for w in pr.split() if not any(ord(x)>0x250 for x in w))),k,[g.x,g.y]); lc[k]+=1
    for r in I:
        if r['class'] in('bus_station','railway_station','railway_halt','ferry_terminal','subway_station','tram_stop') or r['class']=='stop_position' and (r['names'] or {}).get('primary'):
            n=r['names'] or {}; c=dict(n.get('common') or []); g=shapely.from_wkb(r['geometry']).centroid; add((c.get('ar','')+' '+c.get('fr',n.get('primary') or '')).strip(),{'bus_station':'bus_stop','stop_position':'tram'}.get(r['class'],'train' if 'rail' in r['class'] else r['class']),[g.x,g.y]); lc[r['class']]+=1
    T2={'college_university':None,'place_of_learning':'school','education':'school','high_school':'school','elementary_school':'school','bank_credit_union':'bank','bank':'bank','convenience_store':'shop','grocery_store':'shop','supermarket':'shop','fashion_and_apparel_store':'shop','electronics_store':'shop','hardware_home_and_garden_store':'shop','bakery':'cafe','casual_eatery':'food','doctors_office':'hosp','sport_or_fitness_facility':'sport','stadium_arena':None,'museum':'viewpoint','government_office':'gov'}
    for r in pn.to_pylist():
        t=T2.get(r['basic_category']); n=(r['names'] or {}).get('primary') or ''
        if t and t!='shop' and r['confidence']>.6 and n: add(n,t,np.asarray(shapely.from_wkb(r['geometry']).coords)[0]); lc[t]+=1
    print('extra',lc); seen=set(); q=[]
    for p in PL: # the same thing named twice within 60 m counts once
        k=(p[2],p[3]//60,p[4]//60,p[1]) if p[1] or p[0] else None
        if k is None or k not in seen: q.append(p); seen.add(k)
    PL=q
    # walls of schools, hospitals, stadiums and cemeteries as mapped, open where a road passes; the gate looks at the nearest road
    WL=[]; tr=shapely.STRtree([r[0] for r in ROADS]); bt=shapely.STRtree([shapely.Polygon(b[3]) for b in B])
    for r in pq.read_table('land_use.parquet').to_pylist():
        if r['class'] not in('school','hospital','stadium','cemetery'): continue
        for p in polys(shapely.from_wkb(r['geometry'])):
            p=shapely.Polygon(P(np.asarray(p.exterior.coords))).simplify(1.2)
            if not p.is_valid or not 300<p.area<200000: continue
            ring_=p.exterior; bl=[]
            for i in tr.query(ring_,predicate='dwithin',distance=9): l,w,c=ROADS[i]; bl.append(l.buffer(w/2+1.4))
            near=tr.query_nearest(ring_,max_distance=60); ga=None; W=ring_
            if len(near): l=ROADS[near[0]][0]; ga=ring_.interpolate(ring_.project(shapely.ops.nearest_points(ring_,l)[0])); W=W.difference(ga.buffer(4.0))
            for b in bl: W=W.difference(b)
            for i in bt.query(ring_,predicate='intersects'): W=W.difference(bt.geometries[i].buffer(.3))
            n=r['names'] or {}; c=dict(n.get('common') or []); nm=[c.get('ar',''),c.get('fr') or n.get('primary') or '']
            if not nm[0]: nm[0]=' '.join(w for w in nm[1].split() if any('\u0600'<=x<='\u06ff' for x in w)); 
            nm[1]=' '.join(w for w in nm[1].replace(';',' ').split() if not any(ord(x)>0x250 for x in w))
            gd=0
            if ga is not None: s0=ring_.project(ga); a_,b_=ring_.interpolate(max(0,s0-1)),ring_.interpolate(s0+1); gd=float(np.arctan2(b_.y-a_.y,b_.x-a_.x))
            G_=[] if ga is None else [round(ga.x,1),round(ga.y,1),round(gd,3)]
            LN=[np.asarray(g.coords).round(1).tolist() for g in (W.geoms if hasattr(W,'geoms') else [W]) if g.length>1.5]
            WL.append([{'school':0,'hospital':1,'stadium':2,'cemetery':3}[r['class']],nm[0],nm[1],G_,LN])
    json.dump(WL,open(O+'walls.json','w'),ensure_ascii=False,separators=(',',':')); print('walls',len(WL),os.path.getsize(O+'walls.json'))
    ex=[]
    for c,gg in aero:
        for q in ([gg] if gg.geom_type=='LineString' else [gg.exterior] if gg.geom_type=='Polygon' else []): ex.append([c,[[round(float(v),1) for v in p] for p in P(np.asarray(q.coords))]])
    json.dump({'p':PL,'line':ex},open(O+'places.json','w'),ensure_ascii=False,separators=(',',':')); print(cnt,os.path.getsize(O+'places.json')); print([ (a,b) for a,b,t,x,z in PL if t=='hood'][:60]); print([p[:2]+p[3:] for p in PL if t=='fuel' or p[2] in('fuel','police','stadium')])
