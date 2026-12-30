#!/usr/bin/env python3
"""gob_fetch.py <city folder>: real footprints and heights of one city from Google Open Buildings (CC BY 4.0), public bucket.
 v3 polygons  -> gob/poly.json   [lat,lon,area,confidence,wkt]
 2.5D temporal, June 2023 -> gob/h.npy (height x4) and gob/pr.npy (presence x255), 2 m grid of the game world
The folder's conv1.py gives the projection and bounds."""
import sys,os,json,gzip,urllib.request,ssl,concurrent.futures as cf
os.chdir(sys.argv[1]); sys.path.insert(0,'.')
import conv1 as c, numpy as np, s2sphere as s2, rasterio
from rasterio.warp import reproject,Resampling,transform_bounds
from rasterio.transform import from_origin
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',CURL_CA_BUNDLE='/root/.ccr/ca-bundle.crt',GDAL_HTTP_PROXY=os.environ.get('HTTPS_PROXY',''))
ctx=ssl.create_default_context(cafile='/root/.ccr/ca-bundle.crt'); os.makedirs('gob/tif',exist_ok=True); open('gob/.gdignore','w').close()
LON0,LAT0=c.LON0,c.LAT0; W,Hh=int((c.NX-1)*c.CELL/2),int((c.NZ-1)*c.CELL/2); K,KZ=c.KX,abs(c.KZ); T=from_origin(LON0+c.X0/K,LAT0-c.Z0/KZ,2/K,2/KZ)
B=(LON0+c.X0/K,LAT0-(c.Z0+Hh*2)/KZ,LON0+(c.X0+W*2)/K,LAT0-c.Z0/KZ); print('bounds',[round(x,3) for x in B],'grid',W,Hh)
tok=lambda lv:sorted({s2.CellId.from_lat_lng(s2.LatLng.from_degrees(B[1]+(B[3]-B[1])*i/12,B[0]+(B[2]-B[0])*j/12)).parent(lv).to_token() for i in range(13) for j in range(13)})
G='https://storage.googleapis.com/'
if not os.path.exists('gob/poly.json'):
    o=[]
    for t in tok(4):
        u=G+'open-buildings-data/v3/polygons_s2_level_4_gzip/%s_buildings.csv.gz'%t; p='gob/%s.csv.gz'%t
        if not os.path.exists(p): open(p,'wb').write(urllib.request.urlopen(u,context=ctx).read())
        with gzip.open(p,'rt') as f:
            next(f)
            for l in f:
                a=l.split(',',4); la=float(a[0]); lo=float(a[1])
                if B[1]<la<B[3] and B[0]<lo<B[2]: o.append([la,lo,float(a[2]),float(a[3]),l.rstrip().split('"')[1]])
        os.remove(p)
    json.dump(o,open('gob/poly.json','w')); print('polygons',len(o))
L=[]
for p in tok(6) and sorted({t for lv in(7,) for t in tok(lv)}):
    t=''
    while 1:
        j=json.load(urllib.request.urlopen(G+'storage/v1/b/open-buildings-temporal-data/o?prefix=v1/geotiffs/%s_2023_06_30/&maxResults=1000%s'%(p,'&pageToken='+t if t else ''),context=ctx)); L+=[i['name'] for i in j.get('items',[]) if i['name'].endswith('tif')]; t=j.get('nextPageToken')
        if not t: break
def hit(n):
    with rasterio.open('/vsicurl/'+G+'open-buildings-temporal-data/'+n) as d: b=transform_bounds(d.crs,'EPSG:4326',*d.bounds); return n if b[0]<B[2] and b[2]>B[0] and b[1]<B[3] and b[3]>B[1] else None
with cf.ThreadPoolExecutor(24) as ex: H=[n for n in ex.map(hit,L) if n]
print('tiles',len(H),'of',len(L)); A={2:np.zeros((Hh,W),'u1'),3:np.zeros((Hh,W),'u1')}
def one(n): # fetched, folded into the grid and deleted again, so little disk and memory is used
    p='gob/tif/'+n.split('/')[-1]; open(p,'wb').write(urllib.request.urlopen(G+'open-buildings-temporal-data/'+n,context=ctx).read())
    with rasterio.open(p) as d:
        b=transform_bounds(d.crs,'EPSG:4326',*d.bounds); x0=max(0,int((b[0]-T.c)/T.a)); x1=min(W,int((b[2]-T.c)/T.a)+1); y0=max(0,int((b[3]-T.f)/T.e)); y1=min(Hh,int((b[1]-T.f)/T.e)+1)
        if x1>x0 and y1>y0:
            t=from_origin(T.c+x0*T.a,T.f+y0*T.e,T.a,-T.e); sh=(d.height//4,d.width//4)
            for k in(2,3):
                q=np.nan_to_num(d.read(k,out_shape=sh,resampling=Resampling.average)); q=(q*(4 if k==2 else 255)).clip(0,255).astype('u1'); o=np.zeros((y1-y0,x1-x0),'u1')
                reproject(q,o,src_transform=d.transform*d.transform.scale(4,4),src_crs=d.crs,dst_transform=t,dst_crs='EPSG:4326',resampling=Resampling.bilinear); v=A[k][y0:y1,x0:x1]; np.maximum(v,o,out=v)
    os.remove(p)
with cf.ThreadPoolExecutor(3) as ex: list(ex.map(one,H))
np.save('gob/h.npy',A[2]); np.save('gob/pr.npy',A[3]); print('height max',A[2].max()/4,'built',round(float((A[3]>90).mean()),4))
