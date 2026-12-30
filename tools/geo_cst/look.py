import pyarrow.parquet as pq,shapely,shapely.ops,numpy as np,math,os,collections as C
from PIL import Image
T={}
for f in os.listdir('dem'): x,y=map(int,f[:-4].split('_')); a=np.asarray(Image.open('dem/'+f).convert('RGB')).astype(float); T[x,y]=a[...,0]*256+a[...,1]+a[...,2]/256-32768
xs=sorted({k[0] for k in T}); ys=sorted({k[1] for k in T}); D=np.block([[T[x,y] for x in xs] for y in ys]); print('dem',D.min(),D.max())
from scipy.ndimage import map_coordinates
def H(lo,la): n=4096; return map_coordinates(D,[[(1-np.arcsinh(np.tan(np.radians(la)))/math.pi)/2*n*256-ys[0]*256-.5],[(lo+180)/360*n*256-xs[0]*256-.5]],order=1)[0]
K=111320*math.cos(math.radians(36.36)); R=[]
for r in pq.read_table('segment.parquet').to_pylist():
    g=shapely.from_wkb(r['geometry']); 
    for q in r['road_flags'] or []:
        for f in q['values'] or []:
            if f in('is_bridge','is_tunnel'):
                u=q['between'] or [0,1]; s=shapely.ops.substring(g,u[0],u[1],normalized=True); c=np.array([s.interpolate(t,normalized=True).coords[0] for t in np.linspace(0,1,15)]); L=np.hypot(np.diff(c[:,0])*K,np.diff(c[:,1])*110950).sum(); h=H(c[:,0],c[:,1]); dep=(np.linspace(h[0],h[-1],15)-h).max()
                R.append((round(L),f[3:],r['class'],(r['names'] or {}).get('primary'),tuple(np.round(c[7],5)),round(h[0]),round(h[-1]),'depth %.0f'%dep))
print(C.Counter(r[1] for r in R)); [print(*r) for r in sorted(R,key=lambda r:-r[0])[:26]]; print('deepest'); [print(*r) for r in sorted(R,key=lambda r:-float(r[7][6:]))[:14]]
for f in('infrastructure','land_use','building','place','water','division'):
    for r in pq.read_table(f+'.parquet').to_pylist():
        n=(r['names'] or {}).get('primary') or ''; c=shapely.from_wkb(r['geometry']).centroid
        if any(k in n for k in('Sidi M','مسيد','مسيّد','Rached','راشد','Mellah','ملاح','القنطرة','Kantara','Perr','Diable','شيطان','Abdelkader','عبد القادر','Hamlaoui','حملاوي','Ahmed Bey','أحمد باي','Boudiaf','بوضياف','monument aux','Monument aux','نصب','Zenith','زينيت','Gare','محطة','Cirta','سيرتا','Casbah','قصبة','Trajan','téléph','تيليف','tramway','Brèche','نوفمبر')) or r.get('class') in('runway','bridge','aerialway','cable_car','gondola','monument') or (f=='division' and r['subtype'] in('locality','neighborhood','microhood')): print(f,r.get('class') or r.get('basic_category') or r.get('subtype'),n,round(c.x,5),round(c.y,5))
