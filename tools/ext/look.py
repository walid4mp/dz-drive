# quick orthographic pictures of the converted meshes (side, front, rear) with a 0.1 m ruler
import numpy as np,sys
from PIL import Image,ImageDraw
import embreex.rtcore_scene as rs,embreex.mesh_construction as mc
S='/tmp/claude-0/s/467002195843/scratchpad/soup/'; import json
ids=sys.argv[2:]; px=150; H=int(2*px); R=[]
for id in ids:
    z=np.load(S+id+'_out.npz'); sp=json.load(open(S+id+'.json')); V,F,VW,FW=z['V'],z['F'],z['VW'],z['FW']; VV=[V]; FF=[F]; n=len(V)
    for zz in(sp['zf'],sp['zr']):
        for s in(1,-1): w=VW.copy(); w[:,[0,2]]*=s; w[:,[3,5]]*=s; w[:,:3]+=[s*sp['tw'],sp['R'],zz]; VV.append(w); FF.append(FW+n); n+=len(w)
    V=np.concatenate(VV); F=np.concatenate(FF); T=V[F][:,:,:3]; sc=rs.EmbreeScene(); mc.TriangleMesh(sc,T.astype('f4')); fn=V[F][:,:,3:6].mean(1); fn/=np.linalg.norm(fn,axis=1,keepdims=True)+1e-9; row=[]
    try: at=np.asarray(Image.open('/home/user/dz-drive-game/tex/car_%s.png'%id).convert('RGBA'))/255.
    except Exception: at=None
    for d,u,W in(((1,0,0),(0,0,-1),5.6),((0,0,-1),(-1,0,0),2.4),((0,0,1),(1,0,0),2.4)):
        d=np.array(d,float); u=np.array(u,float); w=int(W*px); a=(np.arange(w)+.5)/px-W/2; b=1.95-(np.arange(H)+.5)/px; A,B=np.meshgrid(a,b); o=d*8+A.reshape(-1,1)*u+B.reshape(-1,1)*np.array([0,1.,0]); h=sc.run(o.astype('f4'),np.broadcast_to(-d,o.shape).astype('f4')); im=np.full((len(h),3),.62); k=h>=0; t=h[k]; v=V[F[t]]; s=v[:,0,12].astype(int); c=v[:,:,8:12].mean(1); q=c[:,:3].copy(); q[s==0]=np.array([.8,.1,.1])*c[s==0,:1]; q[s==1]=[.05,.12,.2]
        if at is not None:
            p=o[k]-d*((o[k]-v[:,0,:3])*fn[t]).sum(1,keepdims=True)*0; e0,e1=v[:,1,:3]-v[:,0,:3],v[:,2,:3]-v[:,0,:3]; nn=np.cross(e0,e1); dn=(nn*-d).sum(1); tt=((v[:,0,:3]-o[k])*nn).sum(1)/np.where(abs(dn)<1e-12,1e-12,dn); r=o[k]-d*tt[:,None]-v[:,0,:3]; n2=(nn*nn).sum(1)+1e-20; b1=(np.cross(r,e1)*nn).sum(1)/n2; b2=(np.cross(e0,r)*nn).sum(1)/n2; U=v[:,0,6:8]*(1-b1-b2)[:,None]+v[:,1,6:8]*b1[:,None]+v[:,2,6:8]*b2[:,None]; x=(s>=3)&(U[:,0]>=0); g=at[(U[x,1].clip(0,.9999)*at.shape[0]).astype(int),(U[x,0].clip(0,.9999)*at.shape[1]).astype(int)]; pm=((g[:,3]-.5)*2).clip(0,1)[:,None]; q[x]=g[:,:3]*(1-pm)+pm*np.array([.8,.1,.1])*g[:,:3]
        L=np.array([.4,.75,-.3])+d*.6; L/=np.linalg.norm(L); im[k]=np.sqrt(q.clip(0,1))*(.45+.55*abs(fn[t]@L))[:,None]; i=Image.fromarray((im.reshape(H,w,3).clip(0,1)*255).astype('u1')); D=ImageDraw.Draw(i)
        if W>3:
            for m in range(-27,28):
                x=(W/2-m/10)*px; D.line((x,H-(14 if m%5==0 else 7),x,H),fill=(0,0,0))
                if m%5==0: D.line((x,0,x,H),fill=(90,90,160)); D.text((x+2,H-14),'%.1f'%(m/10),fill='black')
        for m in range(0,20):
            y=(1.95-m/10)*px; D.line((0,y,10 if m%5==0 else 5,y),fill=(0,0,0))
        if W>3: D.text((14,4),id,fill='black')
        row.append(i)
    r=Image.new('RGB',(sum(i.width for i in row),H)); x=0
    for i in row: r.paste(i,(x,0)); x+=i.width
    R.append(r)
o=Image.new('RGB',(R[0].width,H*len(R)))
for i,r in enumerate(R): o.paste(r,(0,H*i))
o.save(sys.argv[1],quality=88)
