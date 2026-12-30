# Algeria highway network, real road shapes and relief, distances 1:10, heights 1:3.3
import pyarrow.parquet as pq,numpy as np,shapely,shapely.ops,json,math,collections as C,os,struct,zlib
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter,map_coordinates,gaussian_filter1d,distance_transform_edt
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
O='/home/user/dz-drive-game/dz/'; os.makedirs(O,exist_ok=True)
LON0,LAT0=2.6,33.2; SC=10.; KX=111320*math.cos(math.radians(34.5))/SC; KZ=-110950./SC; VS=.30
def P(a): a=np.asarray(a,float); return np.stack([(a[...,0]-LON0)*KX,(a[...,1]-LAT0)*KZ],-1)
CELL=64; CH=1024; X0,Z0=-46*1024.,-46*1024.; NCX,NCZ=106,168; NX=NCX*16+1; NZ=NCZ*16+1
CT='''oran|وهران|Oran|-.642|35.697|1|1
alger|الجزائر العاصمة|Alger|3.06|36.75|0|1
constantine|قسنطينة|Constantine|6.61|36.36|2|1
annaba|عنابة|Annaba|7.76|36.90|3|1
tlemcen|تلمسان|Tlemcen|-1.32|34.88|4|1
ghardaia|غرداية|Ghardaïa|3.67|32.49|5|1
tam|تمنراست|Tamanrasset|5.53|22.79|6|1
sba|سيدي بلعباس|Sidi Bel Abbès|-.63|35.19
aint|عين تموشنت|Aïn Témouchent|-1.14|35.30
masc|معسكر|Mascara|.14|35.40
most|مستغانم|Mostaganem|.09|35.93
reliz|غليزان|Relizane|.556|35.74
chlef|الشلف|Chlef|1.335|36.165
aind|عين الدفلى|Aïn Defla|1.97|36.26
tip|تيبازة|Tipaza|2.45|36.59
blida|البليدة|Blida|2.83|36.47
medea|المدية|Médéa|2.75|36.26
boum|بومرداس|Boumerdès|3.48|36.76
tizi|تيزي وزو|Tizi Ouzou|4.05|36.71
bouira|البويرة|Bouira|3.90|36.37
bej|بجاية|Béjaïa|5.07|36.75
jij|جيجل|Jijel|5.77|36.81
skik|سكيكدة|Skikda|6.91|36.87
bba|برج بوعريريج|Bordj Bou Arréridj|4.76|36.07
setif|سطيف|Sétif|5.41|36.19
mila|ميلة|Mila|6.26|36.45
guel|قالمة|Guelma|7.43|36.46
souk|سوق أهراس|Souk Ahras|7.95|36.28
tarf|الطارف|El Tarf|8.31|36.77
oeb|أم البواقي|Oum El Bouaghi|7.11|35.87
batna|باتنة|Batna|6.17|35.55
khen|خنشلة|Khenchela|7.14|35.43
teb|تبسة|Tébessa|8.12|35.40
bisk|بسكرة|Biskra|5.73|34.85
elo|الوادي|El Oued|6.86|33.36
tou|تقرت|Touggourt|6.06|33.10
mgh|المغير|El M'Ghair|5.92|33.95
odj|أولاد جلال|Ouled Djellal|5.06|34.42
ouar|ورقلة|Ouargla|5.33|31.95
msila|المسيلة|M'Sila|4.54|35.70
djel|الجلفة|Djelfa|3.25|34.67
lagh|الأغواط|Laghouat|2.87|33.80
tiar|تيارت|Tiaret|1.32|35.37
tiss|تيسمسيلت|Tissemsilt|1.81|35.61
saida|سعيدة|Saïda|.15|34.83
bay|البيض|El Bayadh|1.01|33.68
naama|النعامة|Naâma|-.31|33.27
bech|بشار|Béchar|-2.21|31.62
men|المنيعة|El Meniaa|2.88|30.58
ins|عين صالح|In Salah|2.47|27.20
tim|تيميمون|Timimoun|.23|29.26
adr|أدرار|Adrar|-.29|27.87
illi|إليزي|Illizi|8.47|26.50'''
L='''tlemcen sba|sba oran|oran reliz|reliz chlef|chlef aind|aind blida|blida alger|alger boum|boum bouira|bouira bba|bba setif|setif constantine|constantine annaba|annaba tarf|aint oran|aint tlemcen|oran most|most reliz|sba masc|masc reliz|masc saida|alger tip|tip chlef|boum tizi|tizi bej|bouira bej|bej jij|bej setif|jij skik|jij setif|constantine skik|skik annaba|constantine mila|mila setif|annaba guel|guel constantine|guel souk|souk teb|souk tarf|teb khen|khen batna|khen oeb|oeb constantine|oeb teb|batna constantine|batna setif|batna bisk|bisk mgh|mgh tou|mgh elo|elo tou|elo teb|tou ouar|ouar ghardaia|ghardaia lagh|lagh djel|djel medea|medea blida|djel msila|msila bba|msila batna|djel odj|odj bisk|djel tiar|tiar reliz|tiar tiss|tiss aind|tiar saida|saida bay|bay lagh|saida naama|naama bech|naama tlemcen|bay naama|ghardaia men|men ins|ins tam|men tim|tim adr|adr bech|ouar illi|tip blida|sba aint|tip medea|tizi bouira|masc most|aind medea|skik guel|annaba souk|sba saida|jij mila|guel oeb|mgh odj|chlef tiss|souk oeb|oeb batna|masc tiar|bouira msila|blida bouira|souk khen|bisk msila|guel batna|bej msila|batna odj|bba bisk|tiar bay|setif khen|bisk elo|mila tarf|elo odj|bba odj|setif odj|bouira tiss|khen mgh|lagh tiar|msila tiss|djel bay|teb bisk|khen elo|ouar men|ins adr|ghardaia odj|lagh saida|medea odj|ghardaia mgh|medea bisk|tou djel|tou lagh|odj tiss|bay bech|bisk tiar|naama tim|bay tim|tam illi'''
def write_roads(NPs,E,nl,sig):
    off=np.cumsum([0]+[len(e[6]) for e in E]); ch=C.defaultdict(list)
    for i,e in enumerate(E):
        q=e[6]; c=np.floor(((q[1:]+q[:-1])/2-[X0,Z0])/CH).astype(int); st=0
        for k in range(1,len(c)+1):
            if k==len(c) or (c[k]!=c[st]).any(): ch[c[st][1]*NCX+c[st][0]].append((i,st,k)); st=k
    co=[0]; pc=[]
    for k in range(NCX*NCZ): pc+=ch.get(k,[]); co.append(len(pc))
    B=[np.array(NPs,'<f4'),np.array([[e[0],e[1]] for e in E],'<i4'),np.array([[e[2]|e[3]<<4,round(e[4]*5) if e[2]==9 else round(e[4]*10),round(e[7]*10),1 if e[2]==9 else 0] for e in E],'u1'),np.array([e[5] for e in E],'<i4'),np.array(off,'<i4'),np.concatenate([e[6] for e in E]).astype('<f4'),np.array(co,'<i4'),np.array(pc,'<i4'),np.array(sig,'u1')]
    raw=b''.join(x.tobytes() for x in B); open(O+'roads.bin','wb').write(struct.pack('<i',len(raw))+struct.pack('<9i',*[x.nbytes for x in B])+zlib.compress(raw,9)); json.dump(nl,open(O+'names.json','w'),ensure_ascii=False,separators=(',',':'))
if __name__=='__main__':
    cities={}
    for l in CT.split('\n'): v=l.split('|'); cities[v[0]]=dict(ar=v[1],fr=v[2],ll=(float(v[3]),float(v[4])),reg=int(v[5]) if len(v)>5 else -1)
    S=pq.read_table('dz_segment.parquet').to_pylist(); nid={}; xy=[]; I=[];J=[];Wt=[];info={}
    use=C.Counter(c['connector_id'] for s in S for c in s['connectors'])
    for si,s in enumerate(S):
        g=shapely.from_wkb(s['geometry']); q=np.asarray(g.coords); cs=sorted((c['at'],c['connector_id']) for c in s['connectors']); cs=[c for c in cs if use[c[1]]>1 or c[0] in(0,1)]
        pl=None
        for (t0,a),(t1,b) in zip(cs,cs[1:]):
            sub=shapely.ops.substring(g,t0,t1,normalized=True)
            if sub.geom_type!='LineString': continue
            for k,pt in((a,sub.coords[0]),(b,sub.coords[-1])):
                if k not in nid: nid[k]=len(xy); xy.append(pt)
            u,v=nid[a],nid[b]; 
            if u==v: continue
            G=P(np.asarray(sub.coords)); d=np.hypot(*np.diff(G,axis=0).T).sum()*SC; I.append(u);J.append(v);Wt.append(d/{'motorway':130,'trunk':88,'primary':72,'secondary':48}[s['class']]+.01); info[u,v]=(si,G,d); info[v,u]=(si,G[::-1],d)
    # tiny gaps between classes: link node pairs closer than 40 m
    XY=P(xy); tr=shapely.STRtree(shapely.points(XY)); a,b=tr.query(shapely.points(XY),predicate='dwithin',distance=6.); m=a<b
    for u,v in zip(a[m],b[m]):
        if (u,v) not in info: d=np.hypot(*(XY[u]-XY[v]))*SC; I.append(u);J.append(v);Wt.append(d/15+1); info[u,v]=(-1,XY[[u,v]],d); info[v,u]=(-1,XY[[v,u]],d)
    n=len(xy); I,J,Wt=map(np.array,(I,J,Wt)); from scipy.sparse.csgraph import connected_components
    nc,lab=connected_components(coo_matrix((Wt,(I,J)),(n,n)),directed=False); big=np.bincount(lab).argmax(); ok=np.where(lab==big)[0]; print('nodes',n,'giant',len(ok)); tk=shapely.STRtree(shapely.points(XY[ok]))
    for c in cities.values(): c['p']=P(c['ll']); c['n']=ok[tk.nearest(shapely.Point(c['p']))]
    pos={(int(u),int(v)):k for k,(u,v) in enumerate(zip(I,J))}; NET=[] # list of (polyline game, motorway?, name)
    REAL={}
    for pr in L.split('|'):
        a,b=pr.split(); A,B_=cities[a],cities[b]; M=coo_matrix((np.concatenate([Wt,Wt]),(np.concatenate([I,J]),np.concatenate([J,I]))),(n,n)).tocsr(); d,pre=dijkstra(M,indices=A['n'],return_predecessors=True); 
        if not np.isfinite(d[B_['n']]): print('NO PATH',pr); continue
        p=[B_['n']]
        while p[-1]!=A['n']: p.append(pre[p[-1]])
        p=p[::-1]; pts=[];tag=[];real=0
        for u,v in zip(p,p[1:]):
            u,v=int(u),int(v); si,G,dd=info[u,v]; real+=dd; pts.append(G[:-1]); s=S[si] if si>=0 else None
            nm='|'
            if s:
                rf=[r['ref'] for r in s['routes'] or [] if r['ref'] and 'RN' in r['ref'] or r['ref'] and r['ref'].startswith('A')]
                if s['class']=='motorway': nm='الطريق السيار شرق-غرب|Autoroute Est-Ouest' if s['names'] and 'Est-Ouest' in s['names']['primary'] else 'الطريق السيار|Autoroute'
                elif rf: q=''.join(ch for ch in rf[0] if ch.isdigit()); nm='الطريق الوطني رقم %s|RN %s'%(q,q)
            tag+=[(s['class']=='motorway' if s else False,nm)]*(len(G)-1)
            for k in((u,v),(v,u)):
                if k in pos: Wt[pos[k]]*=.95
        pts=np.concatenate(pts+[XY[[B_['n']]]]); tag.append(tag[-1]); REAL[pr]=real/1000
        s=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(pts,axis=0).T))]); t=np.arange(0,s[-1],15.); q=np.stack([np.interp(t,s,pts[:,0]),np.interp(t,s,pts[:,1])],-1); q=gaussian_filter1d(q,3.2,axis=0,mode='nearest'); ti=np.searchsorted(s,t,side='right')-1; NET.append((q,[tag[k] for k in ti],a,b))
    print({k:round(v) for k,v in list(REAL.items())[:14]})
    # planarise: drop stretches that follow an already drawn road
    lines=[]; TOL=75.
    for q,tag,a,b in NET:
        if lines: 
            U=shapely.STRtree([l[0] for l in lines]); i,dist=U.query_nearest(shapely.points(q),return_distance=True,all_matches=False); near=np.zeros(len(q)); near[i[0]]=dist; new=near>TOL
        else: new=np.ones(len(q),bool)
        k=0
        while k<len(q):
            if not new[k]: k+=1; continue
            j=k
            while j<len(q) and new[j]: j+=1
            if j-k>=(28 if lines else 1):
                sg=[q[k:j]]
                for end,at in((0,k),(1,j-1)):
                    if (at>0 if end==0 else at<len(q)-1) and lines:
                        w=U.nearest(shapely.Point(q[at])); l=lines[w][0]; pp=l.interpolate(l.project(shapely.Point(q[at]))); 
                        if end==0: sg.insert(0,np.array([[pp.x,pp.y]]))
                        else: sg.append(np.array([[pp.x,pp.y]]))
                lines.append((shapely.LineString(np.concatenate(sg)),tag[k:j]))
            k=j
    print('lines',len(lines),'km game',sum(l[0].length for l in lines)/1000)
    # nodes: ends + projections, split
    cuts=C.defaultdict(set); T=shapely.STRtree([l[0] for l in lines])
    for i,(l,_) in enumerate(lines):
        cuts[i]|={0.,l.length}
        for e in(l.coords[0],l.coords[-1]):
            for w in T.query(shapely.Point(e),predicate='dwithin',distance=1.5):
                if w!=i: cuts[w].add(lines[w][0].project(shapely.Point(e)))
    NP=[]
    def node(p):
        for i,x in enumerate(NP):
            if abs(x[0]-p[0])<2.5 and abs(x[1]-p[1])<2.5: return i
        NP.append(np.array(p[:2],float)); return len(NP)-1
    E=[]; names=['']
    def nmi(s):
        if s=='|': s=''
        if s not in names: names.append(s)
        return names.index(s)
    for i,(l,tag) in enumerate(lines):
        c=sorted(cuts[i]); c=[c[0]]+[x for x,y in zip(c[1:],c) if x-y>3]
        for t0,t1 in zip(c,c[1:]):
            # split where the class changes
            ks=[(motor,g) for motor,g in tag]; k0,k1=int(t0/15),max(int(t0/15)+1,int(t1/15)); mt=np.array([x[0] for x in ks],float); mt=gaussian_filter1d(mt,12,mode='nearest')>.5; seg=[t0]
            for k in range(k0+1,min(k1,len(mt))):
                if mt[k]!=mt[k-1] and k*15-seg[-1]>200 and t1-k*15>200: seg.append(k*15.)
            seg.append(t1)
            for u0,u1 in zip(seg,seg[1:]):
                sub=shapely.ops.substring(l,u0,u1).simplify(.35).segmentize(200); q=np.asarray(sub.coords); a=node(q[0]); b=node(q[-1]); q[0]=NP[a]; q[-1]=NP[b]; h=min(int((u0+u1)/30),len(mt)-1); nm=C.Counter(g for _,g in tag[int(u0/15):int(u1/15)+1]).most_common(1); motor=bool(mt[h]); g=nm[0][0] if nm else '|'
                if motor and 'سيار' not in g: g='الطريق السيار|Autoroute'
                if a!=b: E.append([a,b,9 if motor else 1,0,26. if motor else 11.,nmi(g),q,0.])
    par=list(range(len(NP)))
    def f(a):
        while par[a]!=a: a=par[a]
        return a
    for e in E: par[f(e[0])]=f(e[1])
    print('nodes',len(NP),'edges',len(E),'components',len({f(e[0]) for e in E}),'autoroute km',sum(shapely.LineString(e[6]).length for e in E if e[2]==9)/1000)
    # ---- relief
    D={}
    for fn in os.listdir('dem8'): x,y=map(int,fn[:-4].split('_')); a=np.asarray(Image.open('dem8/'+fn).convert('RGB')).astype(float); D[x,y]=(a[...,0]*256+a[...,1]+a[...,2]/256-32768)
    xs=sorted({k[0] for k in D}); ys=sorted({k[1] for k in D}); DD=np.block([[D[x,y] for x in xs] for y in ys]); DD=np.where(DD>0,np.maximum(DD,3),DD)
    gx=np.arange(NX)*CELL+X0; gz=np.arange(NZ)*CELL+Z0; lon=gx/KX+LON0; lat=gz/KZ+LAT0; m=2**9*256; px=(lon+180)/360*m-xs[0]*256-.5; py=(1-np.arcsinh(np.tan(np.radians(lat)))/math.pi)/2*m-ys[0]*256-.5
    H=map_coordinates(DD,np.meshgrid(py,px,indexing='ij'),order=1,mode='nearest'); sea=(H<=0)&(lat[:,None]>34.5); lb_=__import__('scipy.ndimage',fromlist=['label']); lb,k=lb_.label(sea); big=np.bincount(lb.ravel())[1:].argmax()+1; sea=lb==big; H=np.maximum(H,0)*VS; H=gaussian_filter(H,1.0)
    dl=distance_transform_edt(~sea)*CELL; ds=distance_transform_edt(sea)*CELL; H=np.where(sea,-np.minimum(1.5+ds*.06,14),np.maximum(H,2+np.minimum(dl,400)*.01))
    # ---- towns
    B=[]; PL=[]; rg=np.random.default_rng(5); RL=[shapely.LineString(e[6]) for e in E]; BASE=len(E)
    def Hs(p): return map_coordinates(H,[[(p[1]-Z0)/CELL],[(p[0]-X0)/CELL]],order=1)[0]
    for key,c in cities.items():
        U=shapely.STRtree(RL[:BASE] if len(RL)>=BASE else RL); w=int(U.nearest(shapely.Point(c['p']))); l=RL[w]; at=l.project(shapely.Point(c['p'])); at=min(max(at,40),l.length-40); pp=l.interpolate(at); p0=np.array([pp.x,pp.y]); nb=6 if c['reg']>=0 else 5; sp=62.; R=nb*sp/2; best=None
        for q in range(24):
            for rad in(R*1.45+30,R*1.45+90,R*1.45+190):
                an=q*math.pi/12; ce=p0+rad*np.array([math.cos(an),math.sin(an)]); bx=shapely.Point(ce).buffer(R*1.45+10); hit=len([1 for z in U.query(bx) if RL[z].intersects(bx)]); hh=[Hs(ce+R*np.array(v)) for v in((-1,-1),(1,-1),(1,1),(-1,1),(0,0))]; sc=hit*500+(max(hh)-min(hh))+(9999 if min(hh)<1 else 0)+rad*.02
                if best is None or sc<best[0]: best=(sc,ce,an)
        _,ce,an=best; u=np.array([math.cos(an),math.sin(an)]); v=np.array([-u[1],u[0]]); idx={}
        # split highway edge at p0
        e=E[w]; s0=shapely.ops.substring(l,0,at); s1=shapely.ops.substring(l,at,l.length); k=len(NP); NP.append(p0); q0=np.asarray(s0.coords); q1=np.asarray(s1.coords); q0[-1]=p0; q1[0]=p0; oldb=e[1]; e[1]=k; e[6]=q0; E.append([k,oldb]+e[2:6]+[q1,0.]); RL[w]=shapely.LineString(q0); RL.append(shapely.LineString(q1)); BASE=len(E)
        for i in range(nb+1):
            for j in range(nb+1): idx[i,j]=len(NP); NP.append(ce+u*(i-nb/2)*sp+v*(j-nb/2)*sp)
        c['T']=(k,idx,nb,ce,u,v); c['p0']=p0; r=rg.random((40,4)); 
        for i in range(nb):
            for j in range(nb):
                o=ce+u*(i+.5-nb/2)*sp+v*(j+.5-nb/2)*sp; ctr=max(abs(i-nb/2+.5),abs(j-nb/2+.5)); 
                if i==nb//2 and j==nb//2: PL.append(['','','tree',round(o[0]),round(o[1])]); [PL.append(['','','tree',round((o+u*a+v*b)[0]),round((o+u*a+v*b)[1])]) for a in(-14,0,14) for b in(-14,0,14)]; continue
                for sx,sy,wx,wy in((-13,-12,20,18),(12,-13,22,17),(-12,13,21,17),(13,12,18,19)):
                    rr=rg.random(); n=(2+int(rr*4)) if ctr<2 else 1+int(rr*2.6); south=c['ll'][1]<33.6; st=6 if south else (1 if ctr<1.6 else 2 if rr>.75 and n>3 else 0); n=min(n,3) if south else n; ct=o+u*sx+v*sy
                    B.append((ct,st|(128 if rg.random()<.45 else 0),n*3.1+.7,[ct+u*wx/2*a+v*wy/2*b for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]))
        ct=ce+u*(.5+nb//2-nb/2)*sp+v*(1.5+nb//2-nb/2)*sp
    town=len(E)
    for c in cities.values():
        k,idx,nb,ce,u,v=c['T']; st=nmi('وسط المدينة|Centre-ville')
        for i in range(nb+1):
            for j in range(nb+1):
                for a,b in((1,0),(0,1)):
                    if (i+a,j+b) in idx: x,y=idx[i,j],idx[i+a,j+b]; E.append([x,y,5,0,7.,st,np.array([NP[x],NP[y]]),2.2])
        x=idx[0,nb//2]; E.append([k,x,3,0,9.,nmi('المدخل|Entrée de ville'),np.array([NP[k],NP[x]]),0.])
        rl=[c['ar'],c['fr'],'city' if c['reg']>=0 else 'town',round(c['p0'][0]),round(c['p0'][1]),c['reg']]; PL.append(rl); c['gate']=idx[nb//2,nb//2]
        if c['reg']>=0: PL.append([c['ar'],c['fr'],'gate',round(float(NP[idx[1,nb//2]][0])),round(float(NP[idx[1,nb//2]][1])),c['reg']])
    # ---- fuel stations and direction signs along the roads
    n=len(NP); ln=np.array([shapely.LineString(e[6]).length for e in E]); G=coo_matrix((np.concatenate([ln,ln]),(np.array([e[0] for e in E]+[e[1] for e in E]),np.array([e[1] for e in E]+[e[0] for e in E]))),(n,n)).tocsr(); ks=list(cities); DC=dijkstra(G,indices=[cities[k]['T'][0] for k in ks]); SG=[]; cnt=0
    for ei,e in enumerate(E[:town]):
        l=shapely.LineString(e[6]); at=350.
        while at<l.length-250:
            p=l.interpolate(at); p2=l.interpolate(at+4); d=np.array([p2.x-p.x,p2.y-p.y]); d/=np.hypot(*d); r=np.array([-d[1],d[0]])
            for sg,(na,nb_,rem) in((1,(e[0],e[1],l.length-at)),(-1,(e[1],e[0],at))):
                fw=[(DC[k,nb_]+rem,k) for k in range(len(ks)) if DC[k,nb_]+ln[ei]<=DC[k,na]+1]; fw=sorted(fw)[:2]
                if fw: q=np.array([p.x,p.y])+r*sg*(e[4]/2+2.6); dd=d*sg; SG.append([round(float(q[0]),1),round(float(q[1]),1),round(math.atan2(-dd[0],-dd[1]),3),[[int(k),int(round(x*SC/1000))] for x,k in fw]])
            cnt+=1
            if cnt%6==0:
                sg=1 if cnt%12==0 else -1; q=np.array([p.x,p.y])+r*sg*(e[4]/2+17); PL.append(['محطة خدمات','Aire de service','fuel',round(q[0]),round(q[1])]); 
            at+=900
    # ---- bake road heights
    num=np.zeros_like(H); den=np.zeros_like(H); near=np.full(H.shape,1e4)
    ends={}
    for rep in range(2):
        for e in E:
            l=shapely.LineString(e[6]); m_=max(3,int(l.length/20)+1); t=np.linspace(0,1,m_); q=shapely.get_coordinates(shapely.line_interpolate_point(l,t,normalized=True)); h=np.maximum(map_coordinates(H,[(q[:,1]-Z0)/CELL,(q[:,0]-X0)/CELL],order=1,mode='nearest'),2.2)
            for k,i in((0,0),(1,-1)):
                if e[k] in ends: h[i]=ends[e[k]]
                else: ends[e[k]]=h[i]
            a0,a1=h[0],h[-1]
            if len(h)>12: h2=gaussian_filter1d(h,8,mode='nearest'); w=np.clip(np.minimum(np.arange(len(h)),np.arange(len(h))[::-1])/14.,0,1); h=h2*w+np.interp(np.arange(len(h)),[0,len(h)-1],[a0,a1])*(1-w) if len(h)<40 else np.where(w<1,h2*w+(np.where(np.arange(len(h))<len(h)/2,a0,a1))*(1-w),h2)
            if rep==0: continue
            wt=e[4]
            for (x,z),y in zip(q,h):
                b=int(round((z-Z0)/CELL)); a=int(round((x-X0)/CELL)); i0,i1,j0,j1=max(b-2,0),min(b+3,NZ),max(a-2,0),min(a+3,NX); xx=np.arange(j0,j1)*CELL+X0-x; zz=np.arange(i0,i1)*CELL+Z0-z; r=np.hypot(xx[None],zz[:,None]); k=wt/(1+(r/30)**4); num[i0:i1,j0:j1]+=k*y; den[i0:i1,j0:j1]+=k; near[i0:i1,j0:j1]=np.minimum(near[i0:i1,j0:j1],r)
    k=1-np.clip((near-62)/75,0,1); H=np.where(k>0,H*(1-k)+num/np.maximum(den,1e-9)*k,H); sea&=near>64; print('H',H.min(),H.max()); u=np.clip((H+50)*25,0,65535).astype('<u2'); open(O+'h.bin','wb').write(zlib.compress(u.tobytes(),9))
    # ---- cover by latitude, height, slope
    gy,gx_=np.gradient(H,CELL); sl=np.hypot(gy,gx_); la=np.broadcast_to(lat[:,None],H.shape); nz=gaussian_filter(rg.standard_normal(H.shape),5); nz/=nz.std(); nz2=gaussian_filter(rg.standard_normal(H.shape),14); nz2/=nz2.std(); hr=H/VS
    la=la+nz2*.28+nz*.05; g=np.full(H.shape,0,'u1'); g[la+nz2*.25>35.6]=3; g[(la+nz2*.25>35.9)&(nz>.55)]=5; g[(la>35.2)&(hr>700)&(nz>.0)]=2; g[(la>36.2)&(nz>.2)&(hr>250)]=2; g[(la<35.6)&(la>34.3)&(nz>.4)]=10; g[la+nz2*.3<33.4]=4; g[(la<33.6)&(hr+nz2*150>1250)]=6; g[sl>.42]=6; g[(near<70)&(g==2)]=3
    lk,k=lb_.label((hr<-0)&~sea); g[sea]=11
    for b in B: g[int(round((b[0][1]-Z0)/CELL)),int(round((b[0][0]-X0)/CELL))]=1
    open(O+'cover.bin','wb').write(zlib.compress(g.tobytes(),9))
    ch=C.defaultdict(list)
    for c,st,h,co in B: k=np.floor((c-[X0,Z0])/CH).astype(int); ch[k[1]*NCX+k[0]].append((st,h,np.array(co),k))
    off=[0];parts=[];ps=0
    for i in range(NCX*NCZ):
        for st,h,co,k in ch.get(i,[]):
            q=np.round((co-[X0+(k[0]+.5)*CH,Z0+(k[1]+.5)*CH])*10).astype('<i2'); ar=np.sum(q[:,0]*1.*np.roll(q[:,1],-1)-np.roll(q[:,0],-1)*1.*q[:,1]); q=q[::-1] if ar<0 else q; b=struct.pack('<BBH',st,len(q),int(h*10))+q.tobytes(); parts.append(b); ps+=len(b)
        off.append(ps)
    raw=np.array(off,'<i4').tobytes()+b''.join(parts); open(O+'bld.bin','wb').write(struct.pack('<i',len(raw))+zlib.compress(raw,9)); write_roads(NP,E,names,[0]*len(NP))
    json.dump({'p':PL,'line':[],'sign':SG,'cn':[[cities[k]['ar'],cities[k]['fr']] for k in ks]},open(O+'places.json','w'),ensure_ascii=False,separators=(',',':'))
    json.dump(dict(x0=X0,z0=Z0,cell=CELL,nx=NX,nz=NZ,ncx=NCX,ncz=NCZ,hs=25,scale=SC),open(O+'meta.json','w'))
    # map tiles: 16 m/px, 512 px = 8192 m
    LUT=np.array([[232,220,192],[214,206,196],[160,190,132],[206,212,160],[240,220,166],[180,206,140],[200,184,164],[208,206,200],[206,222,226],[150,200,130],[208,208,170],[122,178,214],[196,182,164],[255,255,255],[255,226,140],[250,140,60],[120,90,70]]+[[0,0,0]]*239,'u1')
    s=8.; W,Hh=int((NX-1)*CELL/s),int((NZ-1)*CELL/s); im=Image.fromarray(g).resize((W,Hh),Image.NEAREST); d=ImageDraw.Draw(im); f2=lambda q:[tuple(p) for p in (np.asarray(q)-[X0,Z0])/s]
    for c,st,h,co in B: d.polygon(f2(co),fill=12)
    for p_ in(0,1):
        for e in sorted(E,key=lambda e:-e[2] if e[2]!=9 else 0): w={9:9,1:6,3:3}.get(e[2],2)+(3 if p_==0 else 0); d.line(f2(e[6]),fill=16 if p_==0 else {9:15,1:14}.get(e[2],13),width=w,joint='curve')
    import io; a=np.asarray(im); T=1024; nx,nz=-(-a.shape[1]//T),-(-a.shape[0]//T); ix=[];bl=[];ps=0
    for j in range(nz):
        for i in range(nx):
            t=a[j*T:j*T+T,i*T:i*T+T]; full=np.full((T,T),11,'u1'); full[:t.shape[0],:t.shape[1]]=t
            if (full==11).all(): ix+=[0,0]; continue
            b=io.BytesIO(); Image.fromarray(LUT[full]).resize((512,512),Image.BOX).save(b,'webp',quality=70); b=b.getvalue(); ix+=[ps,len(b)]; ps+=len(b); bl.append(b)
    open(O+'tiles.bin','wb').write(struct.pack('<2i',nx,nz)+np.array(ix,'<i4').tobytes()+b''.join(bl)); ov=Image.fromarray(LUT[a[::4,::4]]); ov=ov.resize((1292,2048),Image.BOX); ov.save(O+'map.webp',quality=88); ov.save('/tmp/claude-0/s/467002195843/scratchpad/dz.png'); print('signs',len(SG),'bld',len(B),{f:os.path.getsize(O+f) for f in os.listdir(O)})
