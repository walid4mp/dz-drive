# lists lines whose indented continuation follows a one-line block (GDScript refuses these)
import re,sys
for p in sys.argv[1:]:
    L=open(p).read().split('\n')
    for i in range(len(L)-1):
        a,b=L[i],L[i+1]
        if not b.strip() or not a.strip(): continue
        ia=len(a)-len(a.lstrip('\t')); ib=len(b)-len(b.lstrip('\t'))
        c=re.sub(r'\s+#[^"]*$','',a).rstrip()
        if ib>ia and not c.endswith((':','[','{','(',',')): print(f'{p}:{i+1}: {a.strip()[:110]} ... {a.strip()[-60:]}\n      -> {b.strip()[:80]}')
