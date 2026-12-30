import pickle,numpy as np,shapely,shapely.ops,collections as C,pyarrow.parquet as pq,sys
sys.path.insert(0,'.'); from conv1 import P
NP,E,nl=pickle.load(open('roads.pkl','rb')); L=[shapely.LineString(e[6]) for e in E]; T=shapely.STRtree(L)
fl={'is_bridge':[], 'is_tunnel':[]}; n=C.Counter()
for s in pq.read_table('segment.parquet').to_pylist():
    for q in s['road_flags'] or []:
        for f in q['values'] or []:
            n[f]+=1
            if f in fl:
                g=shapely.LineString(P(np.asarray(shapely.from_wkb(s['geometry']).coords))); b=q['between'] or [0,1]; fl[f].append(shapely.ops.substring(g,b[0],b[1],normalized=True))
print(n)
cr=[]
a,b=T.query(L,predicate='crosses')
for i,j in zip(a,b):
    if i<j and not set(E[i][:2])&set(E[j][:2]): cr.append((i,j))
print('crossing pairs',len(cr))
br=shapely.STRtree(fl['is_bridge']); tu=shapely.STRtree(fl['is_tunnel']); k=C.Counter(); ex=[]
for i,j in cr:
    for p in shapely.get_parts(shapely.intersection(L[i],L[j])):
        if p.geom_type!='Point': continue
        def on(tr,G,l): return any(G[q].intersection(l.buffer(.5)).length>2 for q in tr.query(p.buffer(12)))
        s=lambda t,G,e: on(t,G,shapely.intersection(L[e],p.buffer(6)))
        r=(s(br,fl['is_bridge'],i),s(br,fl['is_bridge'],j),s(tu,fl['is_tunnel'],i),s(tu,fl['is_tunnel'],j)); k[r]+=1; ex.append((round(p.x),round(p.y),E[i][2],E[j][2],r))
print(k); print(len(fl['is_bridge']),len(fl['is_tunnel']),sum(x.length for x in fl['is_bridge']),sum(x.length for x in fl['is_tunnel']),sorted([round(x.length) for x in fl['is_tunnel']])[-20:])
print(ex[:12])
