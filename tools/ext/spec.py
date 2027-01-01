# measured panel lines of the imported cars (metres from the centre, front negative) -> veh/spec.json
import json,numpy as np,embreex.rtcore_scene as rs,embreex.mesh_construction as mc
S='/tmp/claude-0/s/467002195843/scratchpad/soup/'; G='/home/user/dz-drive-game/veh/spec.json'
T=dict( # d1 d2 d3 hood boot belt pf pr
 a5=(-.88,.19,1.0,-1.05,1.80,.98,(.45,-2.39),(.70,2.345)), etron=(-.93,.20,1.20,-1.08,1.85,.98,(.47,-2.50),(.60,2.44)), e46=(-.87,.50,9,-1.0,1.62,.92,(.42,-2.25),(.72,2.20)), e30=(-.80,.40,9,-.93,1.67,.85,(.42,-2.19),(.66,2.10)),
 c911=(-.75,.5,9,-.88,1.5,.88,(.33,-2.25),(.50,2.20)), golf2=(-.72,.43,9,-.85,1.85,.94,(.50,-2.00),(.90,1.90)), gsedan=(-1.05,.08,.93,-1.2,1.83,1.0,(.50,-2.42),(.55,2.40)), concept=(-.71,.85,9,-1.09,1.37,.89,(.33,-2.03),(.50,2.06)),
 jdm99=(-.73,.6,9,-.87,1.65,.92,(.37,-2.31),(.50,2.28)), kiri86=(-.77,.15,.83,-.9,1.6,.87,(.44,-2.14),(.68,2.13)), v240=(-.93,.18,.9,-.97,1.57,.96,(.42,-2.41),(.68,2.34)),
 pksedan=(-.87,.23,1.05,-.99,1.47,.93,(.43,-2.23),(.63,2.21)), pkcoupe=(-.6,.61,9,-.77,1.65,.82,(.40,-2.12),(.65,2.07)), pkhatch=(-.73,.27,1.13,-1.03,1.85,.94,(.37,-2.02),(.47,2.01)), pkcompact=(-.7,.32,1.18,-1.03,1.58,.92,(.45,-1.74),(.36,1.72)), pkwagon=(-.87,.23,1.08,-.99,2.1,.93,(.43,-2.26),(.50,2.26)), pkvan=(-1.13,-.19,.91,-1.53,2.2,1.19,(.50,-2.37),(.80,2.32)),
 pksuv=(-.95,.21,1.03,-1.1,2.2,1.2,(.62,-2.39),(.93,2.29)), pkoff=(-.47,.47,9,-.5,1.9,1.15,(.53,-2.03),(.53,1.87)), pkpick=(-1.2,-.07,.67,-1.4,2.25,1.16,(.60,-2.64),(.62,2.64)), pksport=(-.61,.35,9,-1.0,1.3,.75,(.24,-2.14),(.53,2.13)))
d=json.load(open(G))
for k,t in T.items():
    s=json.load(open(S+k+'.json')); s.update(d1=t[0],d2=t[1],d3=t[2],hood=t[3],boot=t[4],belt=t[5],pf=list(t[6]),pr=list(t[7]),px=0.0,own=1); import os
    if os.path.exists('/home/user/dz-drive-game/tex/car_%s.png'%k): s['tex']=1
    V=np.load(S+k+'_out.npz')['V']; F=np.load(S+k+'_out.npz')['F']; T=V[F][:,:,:3]
    for nm,sg in(('pf',-1),('pr',1)): # the plate sits on the outermost surface behind it
        y=s[nm][0]; g=rs.EmbreeScene(); mc.TriangleMesh(g,T.astype('f4')); A,B=np.meshgrid(np.linspace(-.25,.25,15),np.linspace(y-.055,y+.055,7)); o=np.stack([A.ravel(),B.ravel(),np.full(A.size,sg*4.)],1).astype('f4'); r=g.run(o,np.tile(np.array([0,0,-sg],'f4'),(A.size,1)),query='DISTANCE'); r=r[r<3.5]; s[nm]=[y,round(float(sg*(4-np.percentile(r,8)+.012)),3)] if len(r) else s[nm]
    d[k]=s
json.dump(d,open(G,'w')); print(len(d))
