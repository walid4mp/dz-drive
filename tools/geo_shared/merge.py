# footprints of Oran: OpenStreetMap (Overture) first, then Google Open Buildings v3 where OSM has nothing; heights from Open Buildings 2.5D (2023)
import sys,os; sys.path.insert(0,os.getcwd())
from conv1 import *
import json,pickle,sys,shapely
from concurrent.futures import ProcessPoolExecutor
def rd(wkt): return shapely.from_wkt(wkt)
def grow(a):
    out=[]
    for cf,w in a:
        for p in polys(rd(w)):
            q=shapely.Polygon(P(np.asarray(p.exterior.coords)))
            if q.area<16: continue
            q=q.buffer(.45,join_style='mitre')     # closes the slits between terraced houses
            if q.is_valid and q.geom_type=='Polygon': out.append((shapely.to_wkb(q),cf))
    return out
def cut(job): # one square of the map: later polygons give way to the earlier ones
    osm,g=job; done=[shapely.from_wkb(w) for w in osm]; n0=len(done); T=shapely.STRtree(done) if done else None; out=[]; g=sorted(((shapely.from_wkb(w),c) for w,c in g),key=lambda t:-t[0].area); gp=[t[0] for t in g]; TG=shapely.STRtree(gp); cur=[None]*len(g)
    for i,(q,c) in enumerate(g):
        A=q.area; bad=False
        if T is not None:
            I=[done[k] for k in T.query(q,predicate='intersects')]
            if I:
                u=shapely.union_all(I); 
                if q.intersection(u).area>.35*A: continue
                q=q.difference(u.buffer(.05))
        J=[cur[k] for k in TG.query(q,predicate='intersects') if k<i and cur[k] is not None]
        if J: q=q.difference(shapely.union_all(J))
        if q.geom_type!='Polygon': q=max((x for x in getattr(q,'geoms',[]) if x.geom_type=='Polygon'),key=lambda x:x.area,default=None)
        if q is None or q.is_empty or q.area<16 or q.area<.35*A: continue
        q=q.buffer(-.25,join_style='mitre').buffer(.25,join_style='mitre')
        if q.geom_type!='Polygon': q=max(q.geoms,key=lambda x:x.area) if len(q.geoms) else None
        if q is None or q.area<16: continue
        cur[i]=q; out.append(shapely.to_wkb(q))
    return out
if __name__=='__main__':
    o=json.load(open('gob/poly.json')); pr=np.load('gob/pr.npy',mmap_mode='r'); a=[]
    for la,lo,ar,cf,w in o:
        x,z=P([lo,la]); i,j=int((x-X0)/2),int((z-Z0)/2)
        if 0<=i<pr.shape[1] and 0<=j<pr.shape[0] and (cf>=.68 or (cf>=.6 and pr[j,i]>110)): a.append((cf,w))
    print('google',len(o),'used',len(a))
    with ProcessPoolExecutor(4) as ex:
        G=[t for L in ex.map(grow,[a[i::16] for i in range(16)]) for t in L]
        R=pq.read_table('building.parquet',columns=['geometry']).to_pylist(); O=[]
        for r in R:
            for p in polys(shapely.from_wkb(r['geometry'])):
                q=shapely.Polygon(P(np.asarray(p.exterior.coords))); O.append(q if q.is_valid else q.buffer(0))
        S=1024.; cells=C.defaultdict(lambda:[[],[]])
        for w,cf in G: c=shapely.from_wkb(w).centroid; cells[int(c.x//S),int(c.y//S)][1].append((w,cf))
        for q in O:
            b=q.bounds
            for i in range(int((b[0]-60)//S),int((b[2]+60)//S)+1):
                for j in range(int((b[1]-60)//S),int((b[3]+60)//S)+1):
                    if (i,j) in cells: cells[i,j][0].append(shapely.to_wkb(q))
        N=[w for L in ex.map(cut,sorted(cells.values(),key=lambda c:-len(c[1])),chunksize=1) for w in L]
    pickle.dump(N,open('gob/new.pkl','wb')); print('osm',len(O),'added',len(N))
