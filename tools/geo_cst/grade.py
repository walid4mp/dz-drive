# real slope of the surface along every road, as the game draws it. usage: grade.py <dir in game>
import sys,json,struct,zlib,numpy as np
O='/home/user/dz-drive-game/%s/'%sys.argv[1]; M=json.load(open(O+'meta.json')); H=np.frombuffer(zlib.decompress(open(O+'h.bin','rb').read()),'<u2').reshape(M['nz'],M['nx'])/M['hs']-50
def terr(p): fx=np.clip((p[:,0]-M['x0'])/16,0,M['nx']-1.001); fz=np.clip((p[:,1]-M['z0'])/16,0,M['nz']-1.001); a=fx.astype(int); b=fz.astype(int); fx=fx-a; fz=fz-b; h0,h1,h2,h3=H[b,a],H[b,a+1],H[b+1,a],H[b+1,a+1]; return np.where(fx+fz<=1,h0+(h1-h0)*fx+(h2-h0)*fz,h3+(h2-h3)*(1-fx)+(h1-h3)*(1-fz))
b=open(O+'roads.bin','rb').read(); hd=struct.unpack('<9i',b[4:40]); raw=zlib.decompress(b[40:]); o=np.cumsum((0,)+hd); AT=np.frombuffer(raw[o[2]:o[3]],'u1').reshape(-1,4); OF=np.frombuffer(raw[o[4]:o[5]],'<i4'); PT=np.frombuffer(raw[o[5]:o[6]],'<f4').reshape(-1,2).astype(float)
def rd(f): b=open(O+f,'rb').read(); return np.frombuffer(zlib.decompress(b[4:]),'<f4')
dk=rd('deck.bin')
try: hi=rd('high.bin')
except OSError: hi=np.zeros(len(dk))
tot=0; bad={}; T=np.zeros(4)
for e in range(len(OF)-1):
    if AT[e][0]&15 in(7,8): continue
    P=[];Y=[]; s0=0; S=[]
    for i in range(OF[e],OF[e+1]-1):
        l=np.hypot(*(PT[i+1]-PT[i])); m=max(1,int(np.ceil(l/8))); t=np.linspace(0,1,m+1); p=PT[i]+(PT[i+1]-PT[i])*t[:,None]; y=hi[i]+(hi[i+1]-hi[i])*t if hi[i]>0 and hi[i+1]>0 else terr(p)+dk[i]+(dk[i+1]-dk[i])*t; k=0 if i==OF[e] else 1; Y+=list(y[k:]); S+=list(s0+t[k:]*l); P+=list(p[k:]); s0+=l
    Y=np.array(Y);S=np.array(S); g=abs(np.diff(Y))/np.maximum(np.diff(S),4); w=np.diff(S); T+=[w.sum(),w[g>.2].sum(),w[g>.35].sum(),w[g>.6].sum()]; k=g.argmax() if len(g) else 0
    if len(g) and g[k]>.45: bad[e]=(g[k],AT[e][0]&15,np.round(P[k]).tolist())
print('km %.0f  >20%%: %.2f%%  >35%%: %.2f%%  >60%%: %.3f%% (%.0f m)'%(T[0]/1000,*(100*T[1:]/T[0]),T[3])); print(len(bad)); [print(e,'%.2f'%v[0],v[1:]) for e,v in sorted(bad.items(),key=lambda x:-x[1][0])[:22]]
