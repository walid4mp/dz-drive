# tidies the place names of Guelma, opens its gate in the road world, adds it to the search index of all cities
import json,math
G='/home/user/dz-drive-game/'
p=json.load(open(G+'guelma/places.json'))
FIX={'Salah Salah Salah':None,"cite 70 logements universitaire":['حي 70 مسكن جامعي','Cité 70 logements universitaires'],'Heliopolis':['هيليوبوليس','Héliopolis'],':':['عيادة الأنوار','Clinique El Anouar'],'Calama (Numidia':None,'Mechtat er':None,'Guelma':None,'Station Service RAHAL RELAIS20 Guelma.':['','Station-service Rahal'],'Station multi services aridj':['','Station-service Aridj'],"Cité Kahalerras Mohamed el arbi Cité Kahalerras":['','Cité Kahalerras Mohamed El Arbi'],'Center/مركز الحديقة':None,'The Garden':['مركز الحديقة','Centre The Garden'],'Tabibi medical center':['المجمع الطبي طبيبي','Centre médical Tabibi']}
o=[]
for q in p['p']:
    if q[2] in('hood','old','fuel','hosp','mall','uni','stadium'):
        if '309 logs' in q[1]: q[0],q[1]='حي 309 مسكن 19 جوان','Cité 309 logements 19 Juin'
        k=q[1]
        if k in FIX:
            if FIX[k] is None: continue
            q[0],q[1]=FIX[k]
        if q[2]=='old' and q[1]=='' : continue
    o.append(q)
print(len(p['p']),'->',len(o)); p['p']=o; json.dump(p,open(G+'guelma/places.json','w'),ensure_ascii=False,separators=(',',':'))
# ---- the road world: Guelma becomes a city with a gate on its own streets
exec(open('/tmp/claude-0/s/467002195843/scratchpad/gt.py').read().split("print({k")[0].replace("guelma/","dz/")) if False else None
import struct,zlib,numpy as np
b=open(G+'dz/roads.bin','rb').read(); n=struct.unpack('<9i',b[4:40]); raw=zlib.decompress(b[40:]); s=[]; a=0
for k in n: s.append(raw[a:a+k]); a+=k
N=np.frombuffer(s[0],'<f4').reshape(-1,2); E=np.frombuffer(s[1],'<i4').reshape(-1,2); A=np.frombuffer(s[2],'u1').reshape(-1,4)
d=json.load(open(G+'dz/places.json'))
def town(x,z,r=420): # crossings of small streets round a town: node -> number of streets
    c={}
    for i in np.where((A[:,0]&15)==5)[0]:
        for v in E[i]:
            if math.dist(N[v],(x,z))<r: c[int(v)]=c.get(int(v),0)+1
    return c
for q in d['p']:
    if q[2]=='gate' and q[5]==2: cx=[c for c in d['p'] if c[2]=='city' and c[5]==2][0]; print('Constantine gate is',round(math.dist(q[3:5],cx[3:5])),'m from the town point')
g=[q for q in d['p'] if q[1]=='Guelma' and q[2] in('town','city')][0]; g[2]='city'; g[5]=9; c=town(g[3],g[4]); v=min((k for k in c if c[k]>=3),key=lambda k:abs(math.dist(N[k],g[3:5])-130)); print('gate',N[v],c[v],round(math.dist(N[v],g[3:5])))
d['p']=[q for q in d['p'] if not(q[2]=='gate' and q[5]==9)]+[['قالمة','Guelma','gate',round(float(N[v][0])),round(float(N[v][1])),9]]; json.dump(d,open(G+'dz/places.json','w'),ensure_ascii=False,separators=(',',':'))
i=[q for q in json.load(open(G+'dz/index.json')) if q[0]!=9]; seen=set()
import re
t=open(G+'scripts/geo.gd',encoding='utf8').read(); GD=json.loads(re.search(r'const GD := (\[.*\])\n',t).group(1)); K=math.cos(math.radians(36.464))*111320
def add(a,f,k,x,z):
    if f in seen or not f: return
    seen.add(f); i.append([9,a,f,k,round(x),round(z)])
for a,f,lo,la in GD: add(a,f,'hood' if la>36.5 or lo<7.38 and 'Casc' not in f and 'Comp' not in f or lo>7.47 else 'viewpoint',(lo-7.4306)*K,(la-36.464)*-110950)
for q in o:
    if q[2] in('hood','stadium','hosp','uni','old'): add(q[0],q[1],q[2],q[3],q[4])
print('index',len(i),len(seen)); json.dump(i,open(G+'dz/index.json','w'),ensure_ascii=False,separators=(',',':'))
