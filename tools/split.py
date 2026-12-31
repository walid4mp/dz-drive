#!/usr/bin/env python3
# split.py file.gd: "opener: body" followed by a deeper line -> body on its own line (GDScript does not allow the first form)
import sys
p=sys.argv[1]; L=open(p).read().split('\n'); out=[]; ind=lambda t: len(t)-len(t.lstrip('\t'))
def colon(t):
    dep=0; q=None
    for i,c in enumerate(t):
        if q: q=None if c==q else q
        elif c=='"': q=c
        elif c in '([{': dep+=1
        elif c in ')]}': dep-=1
        elif c=='#': return -1
        elif c==':' and dep==0 and t[i+1:i+2] in (' ',''): return i
    return -1
first=('func','static func','if','for','while','else','elif','"')
for k,t in enumerate(L):
    nx=next((x for x in L[k+1:] if x.strip()),'')
    if t.lstrip().startswith(first) and ind(nx)>ind(t):
        c=colon(t); b=t[c+1:].strip() if c>=0 else ''
        if c>=0 and b and not b.startswith('#') and t.count('(')==t.count(')'): out+=[t[:c+1],'\t'*(ind(t)+1)+b]; continue
    out.append(t)
open(p,'w').write('\n'.join(out))
