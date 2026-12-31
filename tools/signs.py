# Plans the road signs of each world from the real road network (dump made by tests "t_dump").
# Every direction sign lists only places that the road it stands on really leads to (shortest path trees), with the road distance.
import json,math,heapq,sys,collections,multiprocessing as mp
G='/home/user/dz-drive-game/'
KM=json.load(open(G+'dz/km.json')); KI={n:i for i,n in enumerate(KM['n'])}
D0={'oran':[('السانية','ES SENIA',2280,5903),('بئر الجير','BIR EL DJIR',7402,-1839),('المرسى الكبير','MERS EL KÉBIR',-5347,-2710),('عين الترك','AIN TURCK',-9451,-4076),('مسرغين','MISSERGHIN',-7680,9465),('الكرمة','EL KERMA',6288,9389),('وسط المدينة','ORAN CENTRE',10,2),('المطار','AÉROPORT',3436,8441),('سيدي الشحمي','SIDI CHAHMI',11515,5027),('شطيبو',"CHTEIBO",6084,6812),('حي النجمة',"HAÏ NEDJMA",7114,6224),('العقيد لطفي',"AKID LOTFI",5388,-2274),('الياسمين',"EL YASMINE",7774,488),('حي الصباح',"ESSABAH",7150,854),('بلقايد',"BELGAÏD",10052,-5847),('كناستيل',"CANASTEL",8100,-4438),('مارافال',"MARAVAL",-307,3351),('الحمري',"EL HAMRI",1076,1731),('سيدي الهواري',"SIDI EL HOUARI",-371,-55)],
'algiers':[('وسط المدينة','ALGER CENTRE',0,0),('باب الوادي','BAB EL OUED',-473,-2120),('الشراقة','CHÉRAGA',-8787,641),('بوزريعة','BOUZARÉAH',-3703,-1954),('دالي إبراهيم','DÉLY BRAHIM',-6797,2340),('الدويرة','DOUERA',-10406,11460),('بابا حسن','BABA HASSEN',-7602,8654),('المطار','AÉROPORT',13276,8159)],
'constantine':[('وسط المدينة','CONSTANTINE CENTRE',-562,93),('علي منجلي','ALI MENDJELI',-3481,12326),('الخروب','EL KHROUB',7378,11609),('المطار','AÉROPORT',624,9038),('سيدي مبروك','SIDI MABROUK',1423,805),('بوصوف','BOUSSOUF',-3478,3482),('بكيرة','BEKIRA',-597,-3320)],'annaba':[('وسط المدينة','ANNABA CENTRE',-561,277),('البوني','EL BOUNI',-2252,5237),('سيدي عمار','SIDI AMAR',-4104,8943),('الحجار','EL HADJAR',-2635,10873),('المطار','AÉROPORT',3801,8854),('سرايدي','SERAÏDI',-8136,-1054),('سيدي سالم','SIDI SALEM',1211,4604),('سيدي عاشور','SIDI ACHOUR',-4602,2541),('الكورنيش','LA CORNICHE',-276,-3539),('الشط','ECHATT',9445,7955)],'guelma':[('وسط المدينة', 'GUELMA CENTRE', 72, -144), ('هيليوبوليس', 'HÉLIOPOLIS', 1047, -4638), ('بلخير', 'BELKHEIR', 4100, 67), ('الفجوج', 'EL FEDJOUDJ', -2614, -4460), ('بن جراح', 'BENDJARAH', -5766, 3761), ('بومهرة أحمد', 'BOUMAHRA AHMED', 7493, 399), ('مجاز عمار', 'MEDJEZ AMAR', -10555, 2053), ('هواري بومدين', 'HOUARI BOUMÉDIÈNE', -12847, 5381), ('حمام دباغ', 'HAMMAM DEBAGH', -14584, 411), ('الجامعة', 'UNIVERSITÉ', -985, 1465), ('المدينة الجديدة', 'NOUVELLE VILLE', 295, 2286)],'dz':[]}
HOME={'oran':'Oran','algiers':'Alger','constantine':'Constantine','annaba':'Annaba','guelma':'Guelma'}
# which wilayas lie behind each exit of a city map
OUT={'guelma':[['Annaba','Skikda'],['Souk Ahras'],['Constantine','Sétif']],'annaba':[['Skikda','Constantine','Alger'],['El Tarf'],['Guelma','Souk Ahras']],'oran':[['Sidi Bel Abbès','Alger','Chlef'],['Aïn Témouchent','Tlemcen'],['Mostaganem']],'algiers':[['Constantine','Annaba','Sétif','Bouira','Boumerdès'],['Blida','Oran','Chlef'],['Tipaza']],'constantine':[['Sétif','Alger','Mila'],['Skikda','Annaba'],['Guelma','Batna']]}
CENTRE={'guelma':[('قالمة', 'GUELMA', 0, 0, 2700), ('هيليوبوليس', 'HÉLIOPOLIS', 1047, -4638, 1000), ('بلخير', 'BELKHEIR', 4100, 67, 900), ('الفجوج', 'EL FEDJOUDJ', -2614, -4460, 800), ('بن جراح', 'BENDJARAH', -5766, 3761, 700), ('بومهرة أحمد', 'BOUMAHRA AHMED', 7493, 399, 900), ('مجاز عمار', 'MEDJEZ AMAR', -10555, 2053, 500), ('هواري بومدين', 'HOUARI BOUMÉDIÈNE', -12847, 5381, 700), ('حمام دباغ', 'HAMMAM DEBAGH', -14584, 411, 900)],'annaba':[('عنابة','ANNABA',-561,277,2600),('البوني','EL BOUNI',-2252,5237,1100),('سيدي عمار','SIDI AMAR',-4104,8943,900),('الحجار','EL HADJAR',-2635,10873,1000),('سرايدي','SERAÏDI',-8136,-1054,700),('سيدي سالم','SIDI SALEM',1211,4604,700),('سيدي عاشور','SIDI ACHOUR',-4602,2541,600),('الشط','ECHATT',9445,7955,700)],'oran':[('وهران','ORAN',0,0,5200),('السانية','ES SENIA',2280,5903,900),('بئر الجير','BIR EL DJIR',7402,-1839,900),('المرسى الكبير','MERS EL KÉBIR',-5347,-2710,700),('عين الترك','AIN TURCK',-9451,-4076,1200),('شطيبو',"CHTEIBO",6084,6812,650),('حي النجمة',"HAÏ NEDJMA",7114,6224,800),('العقيد لطفي',"AKID LOTFI",5388,-2274,700),('الياسمين',"EL YASMINE",7774,488,600),('حي الصباح',"ESSABAH",7150,854,450),('بلقايد',"BELGAÏD",10052,-5847,900),('كناستيل',"CANASTEL",8100,-4438,900),('مارافال',"MARAVAL",-307,3351,600),('الحمري',"EL HAMRI",1076,1731,450),('سيدي الهواري',"SIDI EL HOUARI",-371,-55,450),('سيدي الشحمي',"SIDI CHAHMI",11517,5026,700)],'algiers':[('الجزائر','ALGER',0,0,5200),('الشراقة','CHÉRAGA',-8787,641,1100),('بوزريعة','BOUZARÉAH',-3703,-1954,900),('الدويرة','DOUERA',-10406,11460,1000)],'constantine':[('قسنطينة','CONSTANTINE',0,0,4200),('علي منجلي','ALI MENDJELI',-3481,12326,1900),('الخروب','EL KHROUB',7378,11609,1300)]}
UP=lambda s:s.upper()
def plan(w):
    d=json.load(open(f'/tmp/dump_{w}.json')); dz=w=='dz'; N=d['n']; E=d['e']; n=len(N)//2; names=d['names']; S=[]
    P=[]; LEN=[]
    for e in E:
        p=[(e[8][i],e[8][i+1]) for i in range(0,len(e[8]),2)]; P.append(p); LEN.append(sum(math.dist(p[i],p[i+1]) for i in range(len(p)-1)))
    rank=(lambda c:{9:0,1:1,3:2}.get(c,5)) if dz else (lambda c:c)
    out=[[] for _ in range(n)]; inc=[[] for _ in range(n)]
    for i,e in enumerate(E):
        if e[2]==8: continue
        a,b=e[0],e[1]; out[a].append((b,i,1)); inc[b].append((a,i,1))
        if not e[3]: out[b].append((a,i,-1)); inc[a].append((b,i,-1))
    CE=40.0; grid=collections.defaultdict(list)
    for i,p in enumerate(P):
        for k in range(len(p)-1):
            L=math.dist(p[k],p[k+1]); m=max(1,int(L/20)); seen=set()
            for t in range(m+1):
                q=(p[k][0]+(p[k+1][0]-p[k][0])*t/m,p[k][1]+(p[k+1][1]-p[k][1])*t/m); c=(int(q[0]//CE),int(q[1]//CE))
                if c not in seen: seen.add(c); grid[c].append((i,k))
    def free(x,z,m=0.6): # not on any carriageway
        c=(int(x//CE),int(z//CE))
        for a in (-1,0,1):
            for b in (-1,0,1):
                for i,k in grid.get((c[0]+a,c[1]+b),()):
                    p,q=P[i][k],P[i][k+1]; dx,dz_=q[0]-p[0],q[1]-p[1]; L=dx*dx+dz_*dz_; t=0 if L==0 else max(0,min(1,((x-p[0])*dx+(z-p[1])*dz_)/L))
                    if math.hypot(p[0]+dx*t-x,p[1]+dz_*t-z)<E[i][4]*0.5+m: return False
        return True
    def along(i,dr,s): # point and direction s metres after entering edge i
        if len(P[i])<2: return (P[i][0],(1.0,0.0))
        p=P[i] if dr>0 else P[i][::-1]
        for k in range(len(p)-1):
            L=math.dist(p[k],p[k+1])
            if s<=L or k==len(p)-2:
                u=((p[k+1][0]-p[k][0])/max(L,1e-6),(p[k+1][1]-p[k][1])/max(L,1e-6)); s=min(s,L); return (p[k][0]+u[0]*s,p[k][1]+u[1]*s),u
            s-=L
    used=collections.defaultdict(list)
    def near(key,x,z,r): return any(math.hypot(a-x,b-z)<r for a,b in used[key])
    def put(t,i,dr,s,ex,key=None,gap=0,wide=0.0):
        if s<0 or s>LEN[i]: return False
        c,u=along(i,dr,s); r=(-u[1],u[0]); e=E[i]; o=e[4]*0.5+max(0.7,min(2.2,e[5]*0.5))+0.35+wide
        key2=(key,round(math.atan2(u[1],u[0])/1.2)) if key is not None else None
        if key2 and near(key2,c[0],c[1],gap): return False
        for o2 in (o,o+1.2,o+2.6):
            x,z=c[0]+r[0]*o2,c[1]+r[1]*o2
            if free(x,z,0.6+wide*0.8) and not near('pole',x,z,3.0+wide):
                S.append([t,round(x,1),round(z,1),round(math.atan2(-u[0],-u[1]),3),ex]); used['pole'].append((x,z)); 
                if key2: used[key2].append(c)
                return True
        return False
    pg=[] # nodes near a point
    def nearest(x,z,maxc=3):
        b=None;bd=1e18
        for v in range(n):
            if not out[v] or min(rank(E[i][2]) for _,i,_ in out[v])>maxc: continue
            q=(N[2*v]-x)**2+(N[2*v+1]-z)**2
            if q<bd: bd=q;b=v
        return b
    def tree(t): # shortest way from every node to t
        dist=[1e18]*n; real=[0.0]*n; nx=[-1]*n; dist[t]=0; h=[(0,t)]
        while h:
            q,v=heapq.heappop(h)
            if q>dist[v]: continue
            for a,i,_ in inc[v]:
                c=rank(E[i][2]); w_=LEN[i]*(1+0.12*min(c,5) if c<6 else 2.2); 
                if q+w_<dist[a]: dist[a]=q+w_; real[a]=real[v]+LEN[i]; nx[a]=i; heapq.heappush(h,(q+w_,a))
        return real,nx
    # ---- direction signs in the cities (the road world has its own)
    nd=0
    if not dz:
        T=[]
        for a,f,x,z in D0[w]: T.append((a,f,0.0)+tree(nearest(x,z))+(1,))
        for g,L in zip(d['gates'],OUT[w]):
            tr=tree(nearest(g[0],g[1],2))
            for q in L: T.append((KM['ar'][KI[q]],UP(q),float(KM['d'][KI[HOME[w]]][KI[q]]))+tr+(0,))
        cand=[]
        for i,e in enumerate(E):
            if e[2]>3 or LEN[i]<55: continue
            for dr in ((1,) if e[3] else (1,-1)):
                a=e[0] if dr>0 else e[1]; legs={v for v,j,_ in out[a] if E[j][2]<=4}|{v for v,j,_ in inc[a] if E[j][2]<=4}
                if len(legs)>=3: cand.append((e[2],-LEN[i],i,dr,a))
        cand.sort()
        for c,_,i,dr,a in cand:
            loc=[];far=[]
            for t in T:
                if t[4][a]==i and t[3][a]>700: (loc if t[5] else far).append((t[3][a]/1000.0 if t[5] else max(1.0,t[2]),t[0],t[1]))
            loc.sort();far.sort(); L=(loc[:2]+(far[-1:] if c==0 else far[:1])) if far else loc[:3]
            if len(far)>1 and len(L)<3: L.append(far[1])
            if len(L)<1 or (c>1 and len(L)<1): continue
            L.sort(reverse=True); k=min(46.0,LEN[i]*0.7)
            if put('dir',i,dr,k,[[a_,f_,round(km) if km>=1.5 else 1] for km,a_,f_ in L],'dir'+L[0][2],650 if c<=1 else 420,2.3): nd+=1
            if nd>=520: break
    # ---- limits, road numbers
    lim={9:120,1:100,3:80} if dz else {0:100,1:80,2:60,3:50}
    order=sorted(range(len(E)),key=lambda i:(rank(E[i][2]),-LEN[i]))
    for i in order:
        e=E[i]
        if e[2] not in lim or LEN[i]<70: continue
        for dr in ((1,) if e[3] else (1,-1)):
            for q in range(int(LEN[i]//2600)+1): put('lim',i,dr,min(24.0,LEN[i]*0.4)+q*2600,lim[e[2]],'lim%d'%lim[e[2]],1500 if not dz else 1100)
            nm=names[e[7]].split('|')[-1]
            import re
            m=re.search(r'\b(RN|CW|N)\s?(\d+)\b',nm) if nm else None
            if m and e[2] in (0,1,2,3,9): [put('rn',i,dr,min(34.0,LEN[i]*0.55)+q*3300,('RN ' if m.group(1)!='CW' else 'CW ')+m.group(2),'rn'+m.group(2),2200) for q in range(int(LEN[i]//3300)+1)]
            elif e[2] in (0,9) and 'Autoroute Est-Ouest' in nm: put('rn',i,dr,min(34.0,LEN[i]*0.55),'A 1','rnA1',2600)
    # ---- toll plazas on straight motorway, checkpoints on national roads, rest areas near fuel stations (road world only)
    if dz:
        def straight(i,s): _,u=along(i,1,s-70); _,v=along(i,1,s+70); return u[0]*v[0]+u[1]*v[1]>0.9992
        far=lambda x,z,L,r:all(math.hypot(x-a,z-b)>r for a,b in L)
        towns=[(q[0],q[1]) for q in KM['p']]; done=[]; cnt={'toll':0,'police':0}
        for t,cl,mx,sep in (('toll',9,5,7000),('police',1,14,6500)):
            for i in order:
                if E[i][2]!=cl or LEN[i]<3500 or cnt[t]>=mx: continue
                for f in (0.5,0.46,0.54,0.42,0.58,0.38,0.62,0.34,0.66,0.3,0.7):
                    s=LEN[i]*f; c,u=along(i,1,s)
                    if straight(i,s) and far(*c,towns,1400) and far(*c,done,sep) and far(*c,[(q[0],q[1]) for q in d['pumps']],300):
                        S.append([t,round(c[0],1),round(c[1],1),round(math.atan2(-u[0],-u[1]),4),E[i][4]]); done.append(c); cnt[t]+=1
                        for dr in (1,-1):
                            q=s if dr>0 else LEN[i]-s
                            for t2,ds,ex in (('tollw' if t=='toll' else 'policew',240,0),('lim',150,60),('lim',70,30)): put(t2,i,dr,q-ds,ex,None,0,0.3)
                        break
        RC=[]
        for q in d['pumps']:
            if not far(q[0],q[1],RC,4200) or not far(q[0],q[1],[(g[0],g[1]) for g in d['gates']],1500): continue
            c0=(int(q[0]//CE),int(q[1]//CE)); near_=any(E[i][2] in (9,1) for a in (-2,-1,0,1,2) for b in (-2,-1,0,1,2) for i,_ in grid.get((c0[0]+a,c0[1]+b),()))
            if near_: RC.append((q[0],q[1]))
        json.dump([[round(x),round(z),min(KM['n'],key=lambda n_:math.dist(KM['p'][KI[n_]],(x,z)))] for x,z in RC],open(G+'dz/rest.json','w'),ensure_ascii=False)
    # ---- bends, no overtaking before them on two-way roads
    for i in order:
        e=E[i]
        if e[2] not in ((9,1,3) if dz else (0,1,2,3)) or LEN[i]<160: continue
        p=P[i]; s=[0.0]
        for k in range(1,len(p)): s.append(s[-1]+math.dist(p[k-1],p[k]))
        W_=60.0 if not dz else 90.0; k=0
        for dr in ((1,) if e[3] else (1,-1)):
            t=W_
            last=-1e9
            while t<LEN[i]-W_:
                _,u=along(i,dr,t-W_*0.5+0.01); _,v=along(i,dr,t+W_*0.5); a=math.atan2(u[0]*v[1]-u[1]*v[0],u[0]*v[0]+u[1]*v[1])
                if abs(a)>0.75 and t-last>220:
                    last=t; ok=put('bendR' if a>0 else 'bendL',i,dr,t-W_*0.5-55,0,'bend',300 if not dz else 700)
                    if ok and not e[3] and e[2]!=9: put('nopass',i,dr,t-W_*0.5-85,0,'nopass',600)
                t+=15
    # ---- stop / give way where a small road meets a big one without signals
    for v in range(n):
        if d['sig'][v]: 
            for a,i,dr in inc[v]:
                if E[i][2]<=3 and E[i][2]!=9 and LEN[i]>75 and not dz: put('walk',i,dr,LEN[i]-46,0,'walk',260)
            continue
        L=[(rank(E[i][2]),a,i,dr) for a,i,dr in inc[v]]
        if len({x[1] for x in L}|{b for b,_,_ in out[v]})<3: continue
        big=min([x[0] for x in L]+[rank(E[i][2]) for _,i,_ in out[v]]); bw=max([E[i][4] for _,i,_ in out[v] if rank(E[i][2])==big] or [6])
        if big>2: continue
        for c,a,i,dr in L:
            if c-big>=2 and c!=8 and E[i][2] in (3,4,5,7,9) and LEN[i]>26: put('stop' if c>=4 else 'yield',i,dr,LEN[i]-bw*0.5-3.2,0,'stop',150 if c>=5 else 60)
    # ---- roundabouts: short one-way rings
    ring=set()
    for i,e in enumerate(E):
        if not e[3] or LEN[i]>70 or i in ring or e[2]==8: continue
        path=[i]; tot=LEN[i]; v=e[1]; ok=False
        for _ in range(16):
            b=None; _,u=along(path[-1],1,LEN[path[-1]]); best=9
            for w2,j,dr in out[v]:
                if not E[j][3] or dr<0 or LEN[j]>70: continue
                _,q=along(j,1,0.01); a=math.atan2(u[0]*q[1]-u[1]*q[0],u[0]*q[0]+u[1]*q[1])
                if a<0.5 and a<best and a>-2.2: best=a;b=j   # counter-clockwise ring: keeps turning left
            if b is None: break
            if b==i: ok=True;break
            path.append(b); tot+=LEN[b]; v=E[b][1]
            if tot>330: break
        if ok and 40<tot<330 and len(path)>=3: ring.update(path)
    rn_={E[i][0] for i in ring}
    for v in rn_:
        for a,i,dr in inc[v]:
            if i not in ring and E[i][2]<=5 and LEN[i]>50: put('ring',i,dr,LEN[i]-34,0,'ring',45)
    # ---- entry and exit of towns
    if dz: C=[(KM['ar'][k],UP(nm),KM['p'][k][0],KM['p'][k][1],1500 if nm in('Oran','Alger','Constantine','Annaba') else 700) for k,nm in enumerate(KM['n'])]
    else: C=CENTRE[w]
    for ar,fr,x,z,R in C:
        cnt=0
        for i in order:
            e=E[i]
            if rank(e[2])>(5 if dz else 3 if R>1000 else 4): continue
            p=P[i]; s=0.0
            for k in range(len(p)-1):
                L=math.dist(p[k],p[k+1]); a=math.hypot(p[k][0]-x,p[k][1]-z)-R; b=math.hypot(p[k+1][0]-x,p[k+1][1]-z)-R
                if a*b<0:
                    t=s+L*a/(a-b); inn=1 if a>0 else -1
                    for dr in ((1,) if e[3] else (1,-1)):
                        T_=t if dr>0 else LEN[i]-t
                        if put('in' if dr*inn>0 else 'out',i,dr,T_,[ar,fr],('in' if dr*inn>0 else 'out')+fr,120 if not dz else 160,1.2): cnt+=1
                s+=L
            if cnt>=26: break
    # ---- services: fuel, bus station, port/freight terminals, announced before them on the same road
    def upstream(x,z,t,ex,dist,maxr):
        b=None;bd=60.0
        for a in (-1,0,1):
            for c in (-1,0,1):
                for i,k in grid.get((int(x//CE)+a,int(z//CE)+c),()):
                    p,q=P[i][k],P[i][k+1]; dx,dz_=q[0]-p[0],q[1]-p[1]; L=dx*dx+dz_*dz_; tt=0 if L==0 else max(0,min(1,((x-p[0])*dx+(z-p[1])*dz_)/L)); q2=math.hypot(p[0]+dx*tt-x,p[1]+dz_*tt-z)
                    if q2<bd and rank(E[i][2])<=maxr: bd=q2; b=(i,sum(math.dist(P[i][m],P[i][m+1]) for m in range(k))+math.sqrt(L)*tt)
        if not b: return
        i,s=b
        for dr in ((1,) if E[i][3] else (1,-1)):
            left=dist; j,dd,pos=i,dr,(s if dr>0 else LEN[i]-s)
            for _ in range(30):
                if pos>=left: put(t,j,dd,pos-left,ex,t,120,0.4); break
                left-=pos; v=E[j][0] if dd>0 else E[j][1]; cand=[(rank(E[k][2]),k,q) for _a,k,q in inc[v] if k!=j]
                if not cand: break
                cand.sort(); _,j,dd=cand[0]; pos=LEN[j]
    for q in d['pumps']: upstream(q[0],q[1],'fuel',300,300 if not dz else 260,3 if not dz else 5)
    for q in d['sites']: upstream(q[4],q[5],'bus' if q[1]=='bus' else ('rest' if q[1]=='rest' else 'freight'),200,200,6)
    json.dump(S,open(G+{'algiers':'alger'}.get(w,w)+'/signs.json','w'),ensure_ascii=False,separators=(',',':'))
    return w,len(S),dict(collections.Counter(x[0] for x in S)),[x[4] for x in S if x[0]=='dir'][:12]
if __name__=='__main__':
    with mp.Pool(4) as p:
        for r in p.imap_unordered(plan,sys.argv[1:] or ['oran','algiers','constantine','annaba','guelma','dz']): print(*r,sep='\n  ')
