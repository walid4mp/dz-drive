# python3 -I site_apk.py <site> <apk> <version>: cuts the APK into parts that GitHub Pages can hold and writes the list the download page reads
import sys,os,json,hashlib
site,apk,v=sys.argv[1:4]; d=f'{site}/get/dz-drive/{v}'; os.makedirs(d,exist_ok=True); b=open(apk,'rb').read(); N=24_000_000; P=[]
for i in range(0,len(b),N):
    q=b[i:i+N]; n=f'p{i//N:02d}.bin'; open(f'{d}/{n}','wb').write(q); P.append([n,len(q),hashlib.sha256(q).hexdigest()])
json.dump({'version':v,'file':f'DZ-DRIVE-{v}.apk','size':len(b),'sha256':hashlib.sha256(b).hexdigest(),'parts':P},open(f'{site}/get/dz-drive/list.json','w'),indent=1)
