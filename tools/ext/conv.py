# stage B: soup -> craw/car_<id>.raw + craw/wh_<id>.raw (vertex: pos nrm uv rgba; surfaces 0 paint 1 glass 2 trim 3 lamp 4 textured) + atlas
import numpy as np,json,re,struct,sys,os
from PIL import Image
import embreex.rtcore_scene as rs,embreex.mesh_construction as mc,meshoptimizer as mo
from cars import C
S='/tmp/claude-0/s/467002195843/scratchpad/'; OUT='/home/user/dz-tools/craw/'; GAME='/home/user/dz-drive-game/'
import ctypes as ct
from meshoptimizer import simplifier as _s
_z,_f,_v=ct.c_size_t,ct.c_float,ct.c_void_p; _fn=_s.lib.meshopt_simplifyWithAttributes; _fn.argtypes=[_v,_v,_z,_v,_z,_z,_v,_z,_v,_z,_v,_z,_f,ct.c_uint,_v]; _fn.restype=_z
rng=np.random.default_rng(3)
def scene(T): s=rs.EmbreeScene(); mc.TriangleMesh(s,T.astype('f4')); return s
def fib(n,lo): i=np.arange(n)+.5; y=lo+(1-lo)*i/n; a=np.pi*(1+5**.5)*i; r=np.sqrt(1-y*y); return np.stack([r*np.cos(a),y,r*np.sin(a)],1)
def visible(T,n=90,res=700,lo=-.15):
    s=scene(T); c=(T.reshape(-1,3).max(0)+T.reshape(-1,3).min(0))/2; rad=np.linalg.norm(T.reshape(-1,3)-c,axis=1).max(); f=np.zeros(len(T),'i4'); b=f.copy(); fn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0])
    for d in fib(n,lo):
        u=np.cross(d,[0,1,0] if abs(d[1])<.95 else [1,0,0]); u/=np.linalg.norm(u); v=np.cross(u,d); g=(np.arange(res)+rng.random())/res*2-1; A,B=np.meshgrid(g,g); o=c+d*rad*1.5+rad*(A.reshape(-1,1)*u+B.reshape(-1,1)*v); h=s.run(o.astype('f4'),np.broadcast_to(-d,o.shape).astype('f4')); h=h[h>=0]; fr=fn[h]@d>0; f+=np.bincount(h[fr],minlength=len(T)); b+=np.bincount(h[~fr],minlength=len(T))
    return f,b
def weld(P,extra,tol=1e4):
    k=np.round(np.concatenate([P*tol,extra],1)).astype('i8'); k=np.ascontiguousarray(k).view([('',k.dtype)]*k.shape[1]).ravel(); _,i,inv=np.unique(k,return_index=True,return_inverse=True); return i,inv.ravel()
def grow(keep,P,rings):
    _,inv=weld(P,np.zeros((len(P),1)),2e3); t=inv.reshape(-1,3); k=keep.copy()
    for _ in range(rings): m=np.zeros(inv.max()+1,bool); m[t[k].ravel()]=True; k|=m[t].any(1)
    return k
def crease(V,F,deg=38):
    """new normals: smooth inside an angle, sharp beyond it"""
    T=V[F][:,:,:3]; fn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); ar=np.linalg.norm(fn,axis=1); ok=ar>1e-10; F,T,fn,ar=F[ok],T[ok],fn[ok],ar[ok]; u=fn/ar[:,None]; _,pi=weld(V[:,:3],np.zeros((len(V),1))); c=pi[F].ravel(); fa=np.repeat(np.arange(len(F)),3); od=np.argsort(c,kind='stable'); st=np.searchsorted(c[od],np.arange(c.max()+2)); N=np.zeros((len(c),3)); cs=np.cos(np.radians(deg))
    for v in range(len(st)-1):
        q=od[st[v]:st[v+1]]
        if len(q): f=fa[q]; w=(u[f]@u[f].T)>cs; N[q]=w@fn[f]
    N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; C=V[F.ravel()].copy(); C[:,3:6]=N; i,inv=weld(C[:,:3],np.concatenate([C[:,3:6]*60,C[:,6:8]*4000,C[:,8:12]*300,C[:,12:]],1)); return C[i],inv.reshape(-1,3)
def simpos(V,F,tri,err):
    idx=F.ravel().astype('u4'); pos=V[:,:3].astype('f4').copy(order='C'); out=np.zeros_like(idx); a=np.concatenate([V[:,8:12]*.5,V[:,12:13]*2],1).astype('f4')
    for q in range(6):
        n=_fn(out.ctypes.data,idx.ctypes.data,len(idx),pos.ctypes.data,len(pos),12,a.ctypes.data,20,np.full(5,.12,'f4').ctypes.data,5,None,tri*3,err*1.5**q,0,None)
        if n<=tri*3.2: break
    G=out[:n].reshape(-1,3).astype('i8'); u,inv=np.unique(G,return_inverse=True); return V[u],inv.reshape(-1,3)
NW=.5
def simp(V,F,tri,err):
    """V: pos nrm uv rgba surf"""
    if len(F)<=tri: return V,F
    for q in range(7):
        V,F=simp1(V,F,tri,err*1.6**q,0)
        if len(F)<=tri*1.08: break
    return V,F
def simp1(V,F,tri,err,opt):
    a=np.concatenate([V[:,3:6]*NW,V[:,6:8]*1.0,V[:,8:12]*.5,V[:,12:13]*2],1).astype('f4'); idx=F.ravel().astype('u4'); pos=V[:,:3].astype('f4').copy(order='C'); out=np.zeros_like(idx); e=np.zeros(1,'f4')
    n=mo.simplify_with_attributes(out,idx,pos,a,np.ones(a.shape[1],'f4')*.12,vertex_lock=np.zeros(len(pos),'u1'),target_index_count=tri*3,target_error=err,options=opt,result_error=e); F=out[:n].reshape(-1,3).astype('i8'); u,inv=np.unique(F,return_inverse=True); return V[u],inv.reshape(-1,3)
def raw(fn,V,F):
    with open(OUT+fn,'wb') as f:
        f.write(struct.pack('<I',5)); s=V[F[:,0],12].astype(int)
        for k in range(7):
            T=F[s==k]; u,inv=np.unique(T,return_inverse=True) if len(T) else (np.zeros(0,int),np.zeros(0,int)); f.write(struct.pack('<II',len(u),len(T))); f.write(V[u,:12].astype('<f4').tobytes()); f.write(inv.reshape(-1).astype('<i4').tobytes())
def ao(V,T,lo=0.0):
    G=np.array([[[-9,lo,-9],[-9,lo,9],[9,lo,9]],[[-9,lo,-9],[9,lo,9],[9,lo,-9]]]); s=scene(np.concatenate([T,G])); n=V[:,3:6]; p=V[:,:3]+n*.006; acc=np.zeros(len(V)); K=48; D=fib(K,0.02)
    t=np.where(abs(n[:,1:2])<.9,[[0,1,0]],[[1,0,0]]); u=np.cross(n,t); u/=np.linalg.norm(u,axis=1,keepdims=True)+1e-9; v=np.cross(u,n); w=0
    for d in D: q=u*d[0]+n*d[1]+v*d[2]; r=s.run(p.astype('f4'),q.astype('f4'),query='DISTANCE'); acc+=d[1]*np.clip(r/1.1,0,1); w+=d[1]
    return np.clip(acc/w,0,1)
def lin(c): return np.where(c<.04045,c/12.92,((c+.055)/1.055)**2.4)
def run(id):
    global NW; c=C[id]; NW=c.get('nw',.5); d=S+'soup/'+c.get('src',id)+'/'; z=np.load(d+'soup.npz'); M=json.load(open(d+'mats.json')); P,N,U,I=z['P'].astype('f8'),z['N'].astype('f8'),z['U'].astype('f8'),z['I']; names=[m['name'] for m in M]
    m_=lambda r:np.array([bool(r and re.search(r,n)) for n in names])
    if 'crop' in c: k=c['crop'](P.reshape(-1,3,3).mean(1)); kk=np.repeat(k,3); P,N,U,I=P[kk],N[kk],U[kk],I[k]
    # level, centre and scale by the four wheels
    ty=m_(c['tyre'])[I]; Q=P[np.repeat(ty,3)]; cen=(Q.max(0)+Q.min(0))/2; q=(Q-cen)[:,[0,2]]
    if c.get('pca',1): e=np.linalg.svd(q-q.mean(0),full_matrices=False)[2][0] if c.get('pca')==2 else np.array([0,1.]); 
    else: e=np.array([0,1.])
    ez=np.array([e[0],0,e[1]])*(1 if e[1]>0 else -1); ex=np.cross([0,1.,0],ez)
    for _ in range(4):
        a,b=(Q-cen)@ex,(Q-cen)@ez; W=[]
        for sz in (-1,1):
            for sx in (-1,1): w=Q[(a*sx>0)&(b*sz>0)]; l=w@np.stack([ex,np.cross(ez,ex),ez],1); W.append(np.stack([ex,np.cross(ez,ex),ez],1)@((l.max(0)+l.min(0))/2))
        W=np.array(W); cen=W.mean(0); ez=(W[2]+W[3]-W[0]-W[1]); ez/=np.linalg.norm(ez); x=(W[1]+W[3]-W[0]-W[2]); x-=ez*(x@ez); ex=x/np.linalg.norm(x)
    if c.get('flip'): ez,ex=-ez,-ex
    R3=np.stack([ex,np.cross(ez,ex),ez],1); P=(P-cen)@R3; N=N@R3; W=(W-cen)@R3; W=W[np.lexsort((W[:,0],W[:,2]>0))]
    Q=P[np.repeat(ty,3)]; rr=[np.ptp(Q[(Q[:,0]*w[0]>0)&(Q[:,2]*w[2]>0)][:,1])/2 for w in W]; R=float(np.mean(rr[2:])) if 'ground' not in c else float(W[2:,1].mean()-P[:,1].min()); drop=m_(c.get('drop'))[I]; wm=m_(c['wheel'])[I]
    bd=P[np.repeat(~drop&~wm,3)]; lo,hi=np.percentile(bd[:,2],[.02,99.98]); sc=c['L']/(hi-lo); off=np.array([0,-R,(lo+hi)/2]); P=(P-off)*sc; W=(W-off)*sc; R*=sc
    T=P.reshape(-1,3,3); cc=T.mean(1); near=np.zeros(len(T),bool)
    for w in W: near|=(np.linalg.norm(cc[:,1:]-w[1:],axis=1)<R*1.12)&(abs(cc[:,0]-w[0])<.24)
    wh=wm&near&~drop; body=~wh&~drop&~(wm if c.get('wonly',1) else wh)
    # classes
    col=np.ones((len(I)*3,4)); sf=np.full(len(I),2); uv=np.full((len(I)*3,2),-1.); pc=None
    AT=c.get('atlas',{}); aw,ah=c.get('asize',(1024,1024)); atl=Image.new('RGBA',(aw,ah),(20,20,20,128)); used={}
    for k,m in enumerate(M):
        t=I==k
        if not t.any(): continue
        t3=np.repeat(t,3); cl=next((v for r,v in c['cls'] if re.search(r,m['name'])),'auto'); cl=cl if isinstance(cl,tuple) else (cl,); base=np.array(m['col'])
        if m['tex'] and cl[0] not in('tex','lens'): im=np.asarray(Image.open(d+m['tex']).convert('RGB').resize((256,256)))/255.; u=U[t3]; base=lin(im[(255*(1-u[:,1]%1)).astype(int),(255*(u[:,0]%1)).astype(int)]).mean(0) if c.get('avg',1) else base
        if len(cl)>2: base=np.array(cl[2])
        if cl[0]=='paint': sf[t]=0; col[t3]=[1,1,0,1]
        elif cl[0]=='glass': sf[t]=1; col[t3]=[0,0,0,1]
        elif cl[0]=='auto' or cl[0]=='trim': a=cl[1] if len(cl)>1 else (.75 if m['m']>.5 and m['r']<.4 and base.max()>.08 else .5 if m['r']<.3 else .25 if m['r']<.62 else 0.); col[t3]=[*base,a]
        elif cl[0] in('head','drl','tail','tailb','amber','refl'): sf[t]=3; col[t3]=dict(head=(1,.98,.92,1),drl=(1,1,1,.75),tail=(.9,.02,.02,.25),tailb=(1,.03,.02,.5),amber=(1,.42,.03,0),refl=(.45,.01,.02,.1))[cl[0]]
        elif cl[0] in('tex','lens'):
            x0,y0,w,h=AT[cl[1]] if len(cl)>1 else next(v for r,v in AT.items() if re.search(r,m['name'])); src=Image.open(d+m['tex']).convert('RGBA'); key=(m['tex'],x0,y0); u=U[t3].reshape(-1,3,2); u=u-np.floor(u.min(1,keepdims=True)+1e-4); u=np.clip(u.reshape(-1,2),0,1)
            if key not in used:
                used[key]=1; a=np.asarray(src.resize((w,h),Image.LANCZOS)).astype('f4')/255.; o=np.concatenate([a[:,:,:3],np.full((h,w,1),.5)],2); pm=c.get('paint',{}).get(m['name'])
                if pm is not None: o=pm(a[:,:,:3],o)
                if 'force' in c and re.search('^Body',m['name']):
                    from PIL import ImageDraw
                    mk=Image.new('L',(w,h)); dr=ImageDraw.Draw(mk); uu=u.reshape(-1,3,2); ct=cc[t]
                    for q in np.nonzero(c['force'](ct))[0]: dr.polygon([(float(a_)*w,(1-float(b_))*h) for a_,b_ in uu[q]],fill=255,outline=255)
                    lm=a[:,:,:3].mean(2); k=(np.asarray(mk)>0)&(lm<.2); o[k,:3]=(np.clip(lm/.10,.45,1.2)/1.25)[k][:,None]; o[k,3]=1
                if c.get('cut') and re.search(c['cut'],m['name']): o[a[:,:,3]<c.get('cutat',.5)]=[1,1,1,1]
                atl.paste(Image.fromarray((o.clip(0,1)*255).round().astype('u1'),'RGBA'),(x0,y0))
            uv[t3]=np.stack([(x0+.5+u[:,0]*(w-1))/aw,(y0+.5+(1-u[:,1])*(h-1))/ah],1); sf[t]=4; col[t3]=[1,0,0,1]
            if cl[0]=='lens':
                im=np.asarray(src.resize((256,256)).convert('RGB'))/255.; g=u.reshape(-1,3,2).mean(1); q=im[(255*(1-g[:,1])).astype(int),(255*g[:,0]).astype(int)]; ct=cc[t]; red=(q[:,0]>1.7*q[:,1]+.05)&(q[:,1]<.25); org=(q[:,0]>1.25*q[:,1])&(q[:,2]<.6*q[:,0])&~red; code=np.where(org,0.,np.where(ct[:,2]<0,1.,np.where(red,.25,.1))); sf[t]=3; col[t3]=np.concatenate([np.ones((t.sum()*3,3)),np.repeat(code,3)[:,None]],1)
                if 'rear' in c: q=np.nonzero(np.repeat(t,3))[0][np.repeat(ct[:,2]>0,3)]; col[q]=[*c['rear'],.25]; uv[q]=-1
                if c.get('lensglass'): gl=np.zeros(len(t),bool); gl[t]=(ct[:,1]>c['lensglass']); sf[gl]=1; uv[np.repeat(gl,3)]=-1
    # covers over the lamps and glass that is not a window
    bl=c.get('belt0',.8); lg=(sf==1)&(cc[:,1]<bl)&body; body&=~lg
    if 'post' in c: c['post'](cc,sf,col,uv,body,I,names)
    def part(sel,tri,err,dirs,lo,res,ground,centre=None):
        k=np.repeat(sel,3); p,n,u,co=P[k],N[k],uv[k],col[k]; s=np.repeat(sf[sel],3).astype(float)
        if centre is not None: p=p-centre
        f,b=visible(p.reshape(-1,3,3),dirs,res,lo); fl=b>f*1.5; v=(f+b)>0; q=np.repeat(fl,3); n=np.where(q[:,None],-n,n); o=np.arange(len(p)).reshape(-1,3); o[fl]=o[fl][:,[0,2,1]]; tq=p[o]; gn=np.cross(tq[:,1]-tq[:,0],tq[:,2]-tq[:,0]); wrong=(gn*n[o].mean(1)).sum(1)<0; n=np.where(np.repeat(wrong,3)[:,None],-n,n); o=o[grow(v,p,c.get('rings',1))].ravel(); V=np.concatenate([p,n,u,co,s[:,None]],1)[o]; V[:,:3]=np.round(V[:,:3].astype('f8'),4)
        if c.get('pos'):
            i,inv=weld(V[:,:3],np.concatenate([V[:,8:12]*300,V[:,12:]],1),2.5e3); V,F=V[i],inv.reshape(-1,3); F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]; n0=len(F); V,F=simpos(V,F,tri*2,err*.5); f,b=visible(V[F][:,:,:3],dirs,res,lo); F=F[f+b>0]
            if centre is None: V,F=simpos(V,F,tri,err)
            else:
                g=np.unique(np.round(V[F[:,0],8:12]*300),axis=0,return_inverse=True)[1].ravel(); VV,FF,nq=[],[],0
                for k_ in range(g.max()+1): q=F[g==k_]; v_,f_=simpos(V,q,max(700,int(tri*len(q)/len(F))),err); VV.append(v_); FF.append(f_+nq); nq+=len(v_)
                V,F=np.concatenate(VV),np.concatenate(FF)
            V,F=crease(V,F); A=ao(V,V[F][:,:,:3],ground); tx=(V[:,12]==0); V[tx,8]=A[tx]; tr=V[:,12]==2; V[tr,8:11]*=(.45+.55*A[tr])[:,None]; return V,F,n0
        i,inv=weld(V[:,:3],np.concatenate([V[:,3:6]*50,V[:,6:8]*4000,V[:,8:12]*300,V[:,12:]],1)); V,F=V[i],inv.reshape(-1,3); F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]; n0=len(F)
        V,F=simp(V,F,tri*2,err*.5); f,b=visible(V[F][:,:,:3],dirs,res,lo); F=F[grow(f+b>0,V[F].reshape(-1,13)[:,:3],0)]; V,F=simp(V,F,tri,err); A=ao(V,V[F][:,:,:3],ground); tx=(V[:,12]==0)|(V[:,12]==4); V[tx,8]=A[tx]; tr=V[:,12]==2; V[tr,8:11]*=(.45+.55*A[tr])[:,None]; return V,F,n0
    tri=c.get('tri',26000); V,F,n0=part(body,tri,c.get('err',.012),84,-.12,c.get('res',700),0.)
    # closed belly, so nothing shows through from below
    hw=abs(W[:,0]).mean()-.12; y=c.get('belly',.18); z0,z1=-c['L']/2+.25,c['L']/2-.25; b=np.array([[-hw,y,z0],[hw,y,z0],[hw,y,z1],[-hw,y,z1]]); q=len(V); V=np.concatenate([V,np.concatenate([b,np.tile([0,-1,0,-1,-1,.012,.012,.013,0,2],(4,1))],1)]); F=np.concatenate([F,[[q,q+1,q+2],[q,q+2,q+3]]])
    if c.get('liner'):
        for w in W:
            sx=np.sign(w[0]); rl=R*1.13; an=np.linspace(-.25,np.pi+.25,15); xo,xi=w[0]+sx*.03,w[0]-sx*.24; q=len(V); K=[]
            for a_ in an: y_,z_=max(.12,w[1]+rl*np.sin(a_)),w[2]+rl*np.cos(a_); nn=[0,-np.sin(a_),-np.cos(a_)]; K+=[[xo,y_,z_,*nn],[xi,y_,z_,*nn],[xi,y_,z_,sx,0,0]]
            K.append([xi,w[1],w[2],sx,0,0]); K=np.array(K); ce=q+len(K)-1; V=np.concatenate([V,np.concatenate([K,np.tile([-1,-1,.010,.010,.011,0,2],(len(K),1))],1)]); G=[]
            for j in range(14): a0=q+j*3; G+=[[a0,a0+1,a0+3],[a0+3,a0+1,a0+4],[ce,a0+2,a0+5]]
            G=np.array(G); Tn=np.cross(V[G[:,1],:3]-V[G[:,0],:3],V[G[:,2],:3]-V[G[:,0],:3]); bad=(Tn*V[G[:,0],3:6]).sum(1)<0; G[bad]=G[bad][:,[0,2,1]]; F=np.concatenate([F,G])
    raw('car_%s.raw'%id,V,F)
    w=W[3] if c.get('wr',1) else W[1]; ws=wh&(np.linalg.norm(cc-w,axis=1)<R*1.5); VW,FW,w0=part(ws,c.get('wtri',3600),.02,60,-1.,500,-R,w); raw('wh_%s.raw'%id,VW,FW)
    if used: atl.save(GAME+'tex/car_%s.png'%id)
    bz=V[(V[:,1]>.35)&(V[:,1]<.72)]; top=V[:,1].max(); sp=dict(L=c['L'],W=round(float(2*np.percentile(abs(bz[:,0]),99.5)),3),H=round(float(top if 'H' not in c else c['H']),3),R=round(float(R),3),zf=round(float(W[:2,2].mean()),3),zr=round(float(W[2:,2].mean()),3),tw=round(float(abs(W[:,0]).mean()),3)); json.dump(sp,open(S+'soup/%s.json'%id,'w')); np.savez(S+'soup/%s_out.npz'%id,V=V,F=F,VW=VW,FW=FW)
    print(id,'body %d->%d wheel %d->%d'%(n0,len(F),w0,len(FW)),'surf',[int((V[F[:,0],12]==k).sum()) for k in range(7)],sp,flush=True)
if __name__=='__main__':
    for k in sys.argv[1:]:
        try: run(k)
        except Exception as e: import traceback; print(k,'FAIL'); traceback.print_exc()
