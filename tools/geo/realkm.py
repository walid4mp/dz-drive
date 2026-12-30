# real road distances between the 53 towns on the full open road data, compared with the simplified network of the game
import re,json,numpy as np,pyarrow.parquet as pq,shapely,shapely.ops,collections as C,pickle,os
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra,connected_components
src=open('conv3.py').read(); CT=re.search(r"CT='''(.*?)'''",src,re.S).group(1); L=re.search(r"L='''(.*?)'''",src,re.S).group(1).replace('\n','|').split('|')
ci=[l.split('|') for l in CT.split('\n')]
S=pq.read_table('dz_segment.parquet').to_pylist(); nid={};xy=[];I=[];J=[];W=[];D=[]; use=C.Counter(c['connector_id'] for s in S for c in s['connectors'])
R=6371008.8
def ln(q): a=np.radians(q); d=np.diff(a,axis=0); return (R*np.hypot(d[:,0]*np.cos((a[1:,1]+a[:-1,1])/2),d[:,1])).sum()
for s in S:
    g=shapely.from_wkb(s['geometry']); cs=sorted((c['at'],c['connector_id']) for c in s['connectors']); cs=[c for c in cs if use[c[1]]>1 or c[0] in(0,1)]; q=np.asarray(g.coords)[:,:2]
    for (t0,a),(t1,b) in zip(cs,cs[1:]):
        sub=g if (t0,t1)==(0,1) else shapely.ops.substring(g,t0,t1,normalized=True)
        if sub.geom_type!='LineString': continue
        c=np.asarray(sub.coords)[:,:2]
        for k,p in((a,c[0]),(b,c[-1])):
            if k not in nid: nid[k]=len(xy); xy.append(p)
        d=ln(c); I.append(nid[a]);J.append(nid[b]);D.append(d);W.append(d/{'motorway':110,'trunk':80,'primary':68,'secondary':52}[s['class']]+.01)
n=len(xy); XY=np.array(xy)*[89000,111000]; tr=shapely.STRtree(shapely.points(XY)); a,b=tr.query(shapely.points(XY),predicate='dwithin',distance=60.); m=a<b; dd=np.hypot(*(XY[a[m]]-XY[b[m]]).T); I=np.r_[I,a[m]];J=np.r_[J,b[m]];D=np.r_[D,dd];W=np.r_[W,dd/15+1]
o=np.lexsort((W,J,I)); I,J,D,W=I[o],J[o],D[o],W[o]; k=np.r_[True,(I[1:]!=I[:-1])|(J[1:]!=J[:-1])]; I,J,D,W=I[k],J[k],D[k],W[k]; m=I!=J; I,J,D,W=I[m],J[m],D[m],W[m]
G=coo_matrix((np.r_[W,W],(np.r_[I,J],np.r_[J,I])),(n,n)).tocsr(); key={}
for i,j,d,w in zip(I,J,D,W):
    for q in((i,j),(j,i)):
        if q not in key or w<key[q][0]: key[q]=(w,d)
nc,lab=connected_components(G,directed=False); ok=np.where(lab==np.bincount(lab).argmax())[0]; T=shapely.STRtree(shapely.points(XY[ok])); N=[ok[T.nearest(shapely.Point(float(c[3])*89000,float(c[4])*111000))] for c in ci]
K=len(ci); M=np.zeros((K,K)); d,pre=dijkstra(G,indices=N,return_predecessors=True)
for a in range(K):
    for b in range(K):
        x=N[b]; s=0
        while x!=N[a]: y=pre[a,x]; s+=key[y,x][1]; x=y
        M[a,b]=s/1000
json.dump({'n':[c[2] for c in ci],'id':[c[0] for c in ci],'d':np.round((M+M.T)/2,1).tolist()},open('realkm.json','w'),ensure_ascii=False)
