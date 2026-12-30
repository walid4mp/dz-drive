# river line for the game + a list of the valley bridges
import pickle,numpy as np,json,struct,zlib,shapely,pyarrow.parquet as pq
from conv1 import P
NP,E,nl,HG=pickle.load(open('roads.pkl','rb'))
def rd(f): b=open(f,'rb').read(); return np.frombuffer(zlib.decompress(b[4:]),'<f4')
O='/home/user/dz-drive-game/constantine/'; b=open(O+'roads.bin','rb').read(); hd=struct.unpack('<9i',b[4:40]); raw=zlib.decompress(b[40:]); o=np.cumsum((0,)+hd); OF=np.frombuffer(raw[o[4]:o[5]],'<i4'); PT=np.frombuffer(raw[o[5]:o[6]],'<f4').reshape(-1,2); hi=rd(O+'high.bin'); dk=rd(O+'deck.bin')
for i in sorted(HG,key=lambda i:PT[OF[i]][1]):
    q=np.arange(OF[i],OF[i+1]); l=shapely.LineString(E[i][6])
    for a,b_ in HG[i]:
        if dk[q].max()>12: h=hi[q]; print(i,'cls',E[i][2],'w',round(E[i][4],1),'L%.0f'%l.length,'br %.0f-%.0f'%(a,b_),np.round(l.interpolate(a).coords[0]),np.round(l.interpolate(b_).coords[0]),'off %.0f'%dk[q].max(),'alt',np.round(h[h>0][[0,-1]]) if (h>0).any() else '-')
r=np.load('river.npy'); j=json.load(open(O+'places.json')); s=np.asarray(r[::3]); j['river']=[[round(float(v),1) for v in p] for p in s]; json.dump(j,open(O+'places.json','w'),ensure_ascii=False,separators=(',',':')); c=r[(r[:,1]>-1300)&(r[:,1]<900)&(abs(r[:,0])<900)]; print(len(s),'gorge bed',np.round(c[::16]).tolist())
for t in pq.read_table('building.parquet').to_pylist():
    n=(t['names'] or {}).get('primary') or ''
    if n in('Monument aux morts','Mosquée Emir Abdelkader'): g=shapely.Polygon(P(np.asarray(shapely.from_wkb(t['geometry']).exterior.coords))); print(n,np.round(g.centroid.coords[0]),round(g.area),t['height'],np.round(np.array(g.minimum_rotated_rectangle.exterior.coords)).tolist())
