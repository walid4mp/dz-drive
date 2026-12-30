# bridges that cross a valley: straight profile between the two ends, along the whole connected bridge
import numpy as np,collections as C
from scipy.sparse import coo_matrix
from scipy.sparse.linalg import spsolve
ST=6.
def solve(E,lines,hs,pad):
    """height of every sample of the flagged edges. returns {edge:(s,terrain,deck)}"""
    adj=C.defaultdict(list)
    for i,e in enumerate(E): adj[e[0]].append(i); adj[e[1]].append(i)
    free=C.defaultdict(list); L=[l.length for l in lines]; nfree={}
    for i,e in enumerate(E):
        for u,v in e[8]: free[i].append([u*L[i],v*L[i]])
    # widen by pad metres past the ends, through the junctions
    st=[]
    for i in list(free):
        for r in free[i]:
            if pad>r[0]+1: st.append((E[i][0],pad-r[0],i))
            if pad>L[i]-r[1]+1: st.append((E[i][1],pad-L[i]+r[1],i))
            r[0]=max(0,r[0]-pad); r[1]=min(L[i],r[1]+pad)
    seen={}
    while st:
        n,d,f=st.pop()
        if seen.get(n,-1)>=d: continue
        seen[n]=d
        for i in adj[n]:
            if i==f: continue
            a=0. if E[i][0]==n else L[i]; free[i].append([0,min(d,L[i])] if a==0 else [max(0,L[i]-d),L[i]])
            if d>L[i]: st.append((E[i][1] if a==0 else E[i][0],d-L[i],i))
    idx={}; X=[]; fr=[]; S={}
    def nd(n):
        if n not in idx: idx[n]=len(X); X.append(None); fr.append(True)
        return idx[n]
    W=[]
    for i in free:
        m=max(2,int(np.ceil(L[i]/ST))+1); s=np.linspace(0,L[i],m); p=np.array([lines[i].interpolate(x).coords[0] for x in s]); ii=[]
        for k in range(m):
            f=any(a-.01<=s[k]<=b+.01 for a,b in free[i])
            if k in(0,m-1): j=nd(E[i][0 if k==0 else 1])
            else: j=len(X); X.append(None); fr.append(True)
            X[j]=p[k]; fr[j]=fr[j] and f; ii.append(j)
        S[i]=(s,ii); W+=[(a,b,1/(s[1]-s[0])) for a,b in zip(ii,ii[1:])]
    for n,j in idx.items(): # a node whose other roads are all on the ground is a fixed end
        if any(i not in free for i in adj[n]): fr[j]=False
    X=np.array(X); h=hs(X); fr=np.array(fr); n=len(X); a,b,w=map(np.array,zip(*W)); a=a.astype(int); b=b.astype(int)
    M=coo_matrix((np.r_[-w,-w,w,w],(np.r_[a,b,a,b],np.r_[b,a,a,b])),(n,n)).tocsr(); F=np.where(fr)[0]; G=np.where(~fr)[0]; z=h.copy()
    A=M[F][:,F]; A=A+coo_matrix((np.full(len(F),1e-9),(range(len(F)),range(len(F)))),A.shape).tocsr(); z[F]=spsolve(A,-(M[F][:,G]@h[G])+1e-9*h[F])
    comp=list(range(n))
    def f(x):
        while comp[x]!=x: comp[x]=comp[comp[x]]; x=comp[x]
        return x
    for u,v in zip(a,b):
        if fr[u] or fr[v]:
            if fr[u] and fr[v]: comp[f(u)]=f(v)
    dip=C.defaultdict(float)
    for k in F: dip[f(k)]=max(dip[f(k)],z[k]-h[k])
    return {i:(s,h[ii],z[ii],np.array([dip[f(k)] if fr[k] else 0. for k in ii]),X[ii]) for i,(s,ii) in S.items()}
def hang(E,lines,hs,least=3.):
    o=C.defaultdict(list); R=solve(E,lines,hs,0)
    for i,(s,h,z,d,p) in R.items():
        for u,v in E[i][8]:
            a,b=u*lines[i].length,v*lines[i].length; k=(s>=a-.01)&(s<=b+.01)
            if (d[k]>least).any(): o[i].append((a,b))
    print('hanging edges',len(o),'metres %.0f'%sum(b-a for r in o.values() for a,b in r)); return dict(o)
