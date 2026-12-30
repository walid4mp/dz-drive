# Poly Haven (CC0) models: gltf 1k with textures into its own folder per model
import json,sys,os,urllib.request as U,concurrent.futures as C
def g(u): return U.urlopen(U.Request(u,headers={'User-Agent':'asset-fetch/1.0'}),timeout=60).read()
def one(n):
    try:
        j=json.loads(g('https://api.polyhaven.com/files/'+n)); q=j['gltf']['1k']['gltf']; d='/home/user/dz-tools/ph3d/'+n; os.makedirs(d,exist_ok=True); open(f'{d}/{n}.gltf','wb').write(g(q['url']))
        for k,v in q['include'].items():
            p=os.path.normpath(os.path.join(d,k)); assert p.startswith(d+'/'); os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(g(v['url']))
        s=json.load(open(f'{d}/{n}.gltf')); t=sum(s['accessors'][p['indices']]['count']//3 for m in s['meshes'] for p in m['primitives']); a=json.loads(g('https://api.polyhaven.com/info/'+n)); return n,t,len(s['meshes']),len(s['materials']),a.get('authors')
    except Exception as e: return n,repr(e)
with C.ThreadPoolExecutor(6) as x:
    for r in x.map(one,sys.argv[1:]): print(r)
