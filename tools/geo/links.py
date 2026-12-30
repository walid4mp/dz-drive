import json,re,numpy as np
K=json.load(open('/home/user/dz-drive-game/dz/km.json')); R=json.load(open('realkm.json')); ix={n:i for i,n in enumerate(R['n'])}; p=[ix[x] for x in K['n']]; r=np.array(R['d'])[np.ix_(p,p)]; g=np.array(K['d'],float); g=np.maximum(g,g.T); g0=g.copy(); n=len(p); out=[]
for it in range(80):
    q=g/np.maximum(r,1); np.fill_diagonal(q,1); sc=(q-1.10)*(r<900); a,b=np.unravel_index(np.argmax(np.where(q>1.10,1/r,0)*(r<900)),q.shape)   # shortest wrong pair first
    if q[a,b]<=1.10: break
    out.append((R['id'][p[a]],R['id'][p[b]],round(g0[a,b]),round(r[a,b]))); g[a,b]=g[b,a]=r[a,b]; g=np.minimum(g,np.minimum(g[:,[a]]+r[a,b]+g[[b],:],g[:,[b]]+r[a,b]+g[[a],:]))
print(len(out),out); print('|'.join(o[0]+' '+o[1] for o in out))
