#!/usr/bin/env python3
# Recorded movement (CMU mocap BVH, Quaternius glTF) -> our skeleton. Writes human/moves.bin + moves.json
# usage: python3 -I moves.py <dir with cmu/ ual1/ ual2.glb> <game dir> [only,ids]
import sys,json,struct,os
import numpy as np
SRC,GAME=sys.argv[1],sys.argv[2]; ONLY=sys.argv[3].split(',') if len(sys.argv)>3 else None; FPS=20
# id: source, kind (loop/once), options: a,b range in seconds; lo,hi loop length; cut=(start,len) fixed
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'clips.py')).read())
def qm(a,b):
    w,x,y,z=np.moveaxis(a,-1,0); W,X,Y,Z=np.moveaxis(b,-1,0); return np.stack([w*W-x*X-y*Y-z*Z,w*X+x*W+y*Z-z*Y,w*Y-x*Z+y*W+z*X,w*Z+x*Y-y*X+z*W],-1)
def qc(a): return a*np.array([1,-1,-1,-1.])
def qr(q,v): q,v=np.broadcast_arrays(q,np.concatenate([np.zeros(v.shape[:-1]+(1,)),v],-1)); return qm(qm(q,v),qc(q))[...,1:]
def ax(a,ang): h=np.radians(ang)/2; o=np.zeros(h.shape+(4,)); o[...,0]=np.cos(h); o[...,1+a]=np.sin(h); return o
def arc(a,b): a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); q=np.r_[1+a@b,np.cross(a,b)]; return q/np.linalg.norm(q)
def nlerp(a,b,t):
    b=np.where((a*b).sum(-1,keepdims=True)<0,-b,b); q=a*(1-t)+b*t; return q/np.linalg.norm(q,axis=-1,keepdims=True)
YY=np.array([0,0,1.,0]) # half turn about y: the sources face +z, we face -z
def bvh(f):
    N=[];st=[];P=[];O=[];ch=[];L=open(f).read().split('\n');i=0
    while not L[i].startswith('MOTION'):
        w=L[i].split(); i+=1
        if not w: continue
        if w[0] in('ROOT','JOINT','End'): P.append(st[-1] if st else -1); N.append(w[1] if w[0]!='End' else N[st[-1]]+'_end'); ch.append([]); O.append(None); cur=len(N)-1
        elif w[0]=='{': st.append(cur)
        elif w[0]=='}': st.pop()
        elif w[0]=='OFFSET': O[cur]=[float(x) for x in w[1:]]
        elif w[0]=='CHANNELS': ch[cur]=w[2:]
    n=int(L[i+1].split()[1]); ft=float(L[i+2].split()[-1]); D=np.array([x.split() for x in L[i+3:i+3+n]],float); O=np.array(O)
    k=0; G=[];X=[]
    for j in range(len(N)):
        q=np.tile([1.,0,0,0],(n,1)); off=np.tile(O[j],(n,1))
        for c in ch[j]:
            if c.endswith('position'): off[:,'XYZ'.index(c[0])]+=D[:,k]
            else: q=qm(q,ax('XYZ'.index(c[0]),D[:,k]))
            k+=1
        if P[j]<0: G.append(q); X.append(off)
        else: G.append(qm(G[P[j]],q)); X.append(X[P[j]]+qr(G[P[j]],off))
    Z=[np.zeros(3)]*len(N)
    for j in range(len(N)): Z[j]=O[j]+(Z[P[j]] if P[j]>=0 else 0)
    m=dict(pelvis='Hips',spine_01='LowerBack',spine_02='Spine',spine_03='Spine1',neck_01='Neck1',head='Head')
    for s,S in(('l','Left'),('r','Right')): m.update({'clavicle_'+s:S+'Shoulder','upperarm_'+s:S+'Arm','lowerarm_'+s:S+'ForeArm','hand_'+s:S+'Hand','thigh_'+s:S+'UpLeg','calf_'+s:S+'Leg','foot_'+s:S+'Foot','ball_'+s:S+'ToeBase'})
    return 1/ft,{b:(G[N.index(a)],X[N.index(a)],Z[N.index(a)]) for b,a in m.items()}
GL={}
def gltf(f,clip):
    if f not in GL:
        b=open(f,'rb').read()
        if b[:4]==b'glTF': n=struct.unpack('<I',b[12:16])[0]; J=json.loads(b[20:20+n]); B=b[28+n:]
        else: J=json.loads(b); B=open(os.path.join(os.path.dirname(f),J['buffers'][0]['uri']),'rb').read()
        GL[f]=(J,B)
    J,B=GL[f]; N=J['nodes']
    def acc(i):
        a=J['accessors'][i]; v=J['bufferViews'][a['bufferView']]; c={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]; return np.frombuffer(B,'<f4',a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
    A=[a for a in J['animations'] if a['name'].split('|')[-1]==clip][0]; par={c:i for i,n in enumerate(N) for c in n.get('children',[])}
    T={}; end=0
    for c in A['channels']:
        s=A['samplers'][c['sampler']]; t=acc(s['input'])[:,0]; v=acc(s['output']); end=max(end,t[-1]); T[(c['target']['node'],c['target']['path'])]=(t,v)
    ts=np.arange(0,end+1e-4,1/60); G={};X={};G0={};X0={}
    def go(i):
        if i in G: return
        n=N[i]; r0=np.array(n.get('rotation',[0,0,0,1.])); t0=np.array(n.get('translation',[0,0,0.])); wx=lambda v:np.concatenate([v[...,3:],v[...,:3]],-1)
        r=np.tile(wx(r0),(len(ts),1)); p=np.tile(t0,(len(ts),1))
        if (i,'rotation') in T:
            t,v=T[(i,'rotation')]; k=np.clip(np.searchsorted(t,ts)-1,0,max(len(t)-2,0)); u=np.clip((ts-t[k])/np.maximum(t[np.minimum(k+1,len(t)-1)]-t[k],1e-6),0,1)[:,None]; r=nlerp(wx(v[k]),wx(v[np.minimum(k+1,len(t)-1)]),u)
        if (i,'translation') in T: t,v=T[(i,'translation')]; p=np.stack([np.interp(ts,t,v[:,a]) for a in range(3)],1)
        if i in par: q=par[i]; go(q); G[i]=qm(G[q],r); X[i]=X[q]+qr(G[q],p); G0[i]=qm(G0[q],wx(r0)); X0[i]=X0[q]+qr(G0[q],t0)
        else: G[i]=r; X[i]=p; G0[i]=wx(r0); X0[i]=t0
    ix={n.get('name'):i for i,n in enumerate(N)}; d='DEF-hips' in ix
    m=dict(pelvis='DEF-hips',spine_01='DEF-spine.001',spine_02='DEF-spine.002',spine_03='DEF-spine.003',neck_01='DEF-neck',head='DEF-head') if d else {k:{'head':'Head'}.get(k,k) for k in('pelvis','spine_01','spine_02','spine_03','neck_01','head')}
    for s in 'lr':
        for a,b in(('clavicle','shoulder'),('upperarm','upper_arm'),('lowerarm','forearm'),('hand','hand'),('thigh','thigh'),('calf','shin'),('foot','foot'),('ball','toe')): m[a+'_'+s]='DEF-%s.%s'%(b,s.upper()) if d else a+'_'+s
    o={}
    for b,a in m.items():
        i=ix.get(a,ix.get(a.lower())); go(i); o[b]=(qm(G[i],qc(G0[i])),X[i],X0[i])
    return 60.,o
JT=json.load(open(GAME+'/human/joints.json'))['m']; NM=[j[0] for j in JT]; HP=np.array([j[2:5] for j in JT]); PA=[j[1] for j in JT]
BN=['pelvis','spine_01','spine_02','spine_03','neck_01','head','clavicle_l','clavicle_r','upperarm_l','upperarm_r','lowerarm_l','lowerarm_r','hand_l','hand_r','thigh_l','thigh_r','calf_l','calf_r','foot_l','foot_r']
rp=lambda b:HP[NM.index(b)]
par={b:('pelvis' if b.startswith('thigh') or b=='spine_01' else {'spine_02':'spine_01','spine_03':'spine_02','neck_01':'spine_03','head':'neck_01','clavicle':'spine_03','upperarm':'clavicle','lowerarm':'upperarm','hand':'lowerarm','calf':'thigh','foot':'calf'}.get(b) or {'clavicle':'spine_03','upperarm':'clavicle_','lowerarm':'upperarm_','hand':'lowerarm_','calf':'thigh_','foot':'calf_'}[b[:-2]]) for b in BN if b!='pelvis'}
for b in par:
    if par[b].endswith('_'): par[b]+=b[-1]
def fk(L,p):
    G={'pelvis':L[:,0]};X={'pelvis':p}
    for i,b in enumerate(BN[1:],1): q=par[b]; G[b]=qm(G[q],L[:,i]); X[b]=X[q]+qr(G[q],rp(b)-rp(q))
    for s in 'lr': X['ball_'+s]=X['foot_'+s]+qr(G['foot_'+s],rp('ball_'+s)-rp('foot_'+s)); X['tip_'+s]=X['hand_'+s]+qr(G['hand_'+s],rp('middle_02_'+s)-rp('hand_'+s))
    return G,X
def target(src,o):
    fps,S=bvh(SRC+'/cmu/data/%s/%s.bvh'%(src.split('_')[0].zfill(3),src)) if '|' not in src else gltf(SRC+'/'+src.split('|')[0],src.split('|')[1])
    n=len(S['pelvis'][0]); st=fps/FPS; ix=np.minimum(np.round(np.arange(0,n,st)).astype(int),n-1)
    a,b=o.get('rng',(0,1e9)); ix=ix[(ix/fps>=a)&(ix/fps<=b)]
    chd=dict(upperarm='lowerarm',lowerarm='hand',thigh='calf',calf='foot'); W={}
    for bn in BN:
        g=qm(qm(YY[None],S[bn][0][ix]),qc(YY)[None]); k=bn[:-2]; z=lambda q:qr(YY,S[q][2]); A=np.array([1.,0,0,0])
        kk=bn if k in chd else ('lowerarm_'+bn[-1] if k=='hand' else None)
        if kk: c=chd[kk[:-2]]+kk[-2:]; A=arc(rp(c)-rp(kk),z(c)-z(kk))
        W[bn]=qm(g,A[None]); W[bn]/=np.linalg.norm(W[bn],axis=1,keepdims=True)
    L=np.stack([W[b] if b=='pelvis' else qm(qc(W[par[b]]),W[b]) for b in BN],1)
    z=lambda q:S[q][2]; leg=lambda f:np.linalg.norm(f('thigh_l')-f('calf_l'))+np.linalg.norm(f('calf_l')-f('foot_l')); p=qr(YY,S['pelvis'][1][ix])*(leg(rp)/leg(z))
    f=qr(W['pelvis'],np.array([0,0,-1.])); r=qr(W['pelvis'],np.array([1.,0,0])); return L,p
def yaw(L): f=qr(L[:,0],np.array([0,0,-1.])); return np.arctan2(-f[:,0],-f[:,2])
def turn(L,p,a): q=np.r_[np.cos(a/2),0,np.sin(a/2),0]; L=L.copy(); L[:,0]=qm(q[None],L[:,0]); return L,qr(q,p)
def make(id,o):
    L,p=target(o['src'],o); n=len(L); info=''
    _,X=fk(L,p); F=np.stack([X[b] for b in('pelvis','head','hand_l','hand_r','lowerarm_l','lowerarm_r','foot_l','foot_r','calf_l','calf_r')],1); V=np.gradient(F,axis=0)*FPS*0.12
    if 'cut' in o: s=int(o['cut'][0]*FPS); e=min(s+int(o['cut'][1]*FPS),n-1)
    elif o['k']=='loop' and '|' not in o['src']:
        lo,hi=[int(x*FPS) for x in(o.get('lo',6),o.get('hi',12))]; N=8; sp=np.linalg.norm(V,axis=2).mean(1); best=(9e9,)
        if o.get('free'): Fq=F-F[:,:1]*[1,0,1]
        else: Fq=F
        for s in range(N+6,n-lo-2):
            e=np.arange(s+lo,min(s+hi,n-1)); 
            if not len(e): continue
            c=np.linalg.norm(Fq[e]-Fq[s],axis=2).mean(1)+np.linalg.norm(V[e]-V[s],axis=2).mean(1); en=np.array([sp[s:k].mean() for k in e]); c=c-0.25*np.minimum(en,0.2)-0.004*(e-s)/FPS; k=c.argmin()
            if c[k]<best[0]: best=(c[k],s,e[k])
        _,s,e=best; info='fit %.3f'%best[0]
    else: s,e=0,n-1
    if o['k']=='loop' and '|' not in o['src']:
        N=min(10,s); a=np.linspace(0,1,N+1)[1:]; LL=L[s:e].copy(); P=p[s:e].copy(); d=p[e]-p[s]; d[1]=0; P-=np.linspace(0,1,e-s)[:,None]*d
        for i in range(N): k=len(LL)-N+i; LL[k]=nlerp(LL[k],L[s-N+i],a[i]); P[k]=P[k]*(1-a[i])+(p[s-N+i])*a[i]
        L,p=LL,P
    else: L,p=L[s:e+1].copy(),p[s:e+1].copy()
    y=yaw(L); a=np.arctan2(np.sin(y).mean(),np.cos(y).mean()) if o['k']=='loop' else y[0]; L,p=turn(L,p,-a)
    c=p.mean(0) if o['k']=='loop' else p[0]; p=p-c*[1,0,1]
    if o.get('still'): p=p*[0,1,0]
    G,X=fk(L,p); m=np.minimum.reduce([X['foot_l'][:,1]-rp('foot_l')[1],X['foot_r'][:,1]-rp('foot_r')[1],X['ball_l'][:,1]-rp('ball_l')[1],X['ball_r'][:,1]-rp('ball_r')[1]]); p[:,1]-=np.percentile(m,o.get('pc',15))
    if o.get('floor',1): _,X=fk(L,p); low=np.minimum.reduce([X[b][:,1]-h for b,h in(('foot_l',.075),('foot_r',.075),('ball_l',.02),('ball_r',.02),('tip_l',.02),('tip_r',.02),('head',.1),('calf_l',.06),('calf_r',.06))]); p[:,1]+=np.maximum(-low,0)
    for i in range(1,len(L)): L[i]*=np.where((L[i]*L[i-1]).sum(-1,keepdims=True)<0,-1,1)
    print(id,o['src'],'%.1f-%.1fs'%(s/FPS,e/FPS),'n',len(L),info,'travel %.2f'%np.abs(p[:,[0,2]]).max(),'y %.2f-%.2f'%(p[:,1].min(),p[:,1].max()))
    global SPD; SPD=0
    if id in('walk','jog','sprint'): # ground speed of the foot that carries the weight
        v=[]; _,X=fk(L,p)
        for q in 'lr': Y=X['ball_'+q]; d=np.diff(Y,axis=0)*FPS; m=Y[:,1].min(); v+=list(d[(Y[:-1,1]<m+.04)&(Y[1:,1]<m+.04),2])
        SPD=float(np.median(v)); print('   speed %.2f'%SPD)
    return L,p
B=b'';J={}; out=GAME+'/human/moves'
if ONLY: J=json.load(open(out+'.json')); B=open(out+'.bin','rb').read()
for id,o in CLIPS.items():
    if ONLY and id not in ONLY: continue
    L,p=make(id,o); d=np.concatenate([np.round((p-rp('pelvis'))*4000).clip(-32767,32767),np.round(L[...,[1,2,3,0]].reshape(len(L),-1)*32000)],1).astype('<i2').tobytes()
    J[id]={'o':len(B),'n':len(L),'l':int(o['k']=='loop')}
    if SPD: J[id]['v']=round(SPD,3)
    B+=d
if ONLY: # drop the replaced parts
    R=b''
    for k in list(J):
        if k not in CLIPS: del J[k]; continue
        q=J[k]; c=B[q['o']:q['o']+q['n']*166]; q['o']=len(R); R+=c
    B=R
json.dump({'b':BN,'fps':FPS,'c':J},open(out+'.json','w')); open(out+'.bin','wb').write(B); print(len(J),'clips',len(B)//1024,'KB')
