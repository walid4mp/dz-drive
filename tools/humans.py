# CC0 MakeHuman assets (packed by ffunch/vrm-avatar-maker) -> raw skinned meshes for bake_humans.gd
import json,gzip,struct,os,numpy as np
from PIL import Image,ImageDraw,ImageFont
from scipy.spatial import cKDTree
A='/tmp/claude-0/s/467002195843/scratchpad/dl/a2/web/assets/'; OUT='/home/user/dz-tools/hraw/'; TEX='/home/user/dz-drive-game/human/'
T={'f':'<f4','I':'<u4','h':'<i2','H':'<u2'}
def rd(name,layout=None):
    b=bytearray(gzip.open(A+name+'.bin.gz').read()); return b
def un(b,L):
    o={}
    for k,v in L.items():
        off,cnt,kind=v[:3]; fl=v[3] if len(v)>3 else ''
        sz=4 if kind in 'fI' else 2; raw=np.frombuffer(bytes(b[off:off+cnt*sz]),np.uint8)
        if fl=='planes': raw=np.stack([raw[:cnt],raw[cnt:]],1).ravel()
        elif fl=='xyz': raw=np.stack([raw[:cnt],raw[cnt:]],1).reshape(3,-1,2).transpose(1,0,2).ravel()
        o[k]=np.frombuffer(raw.tobytes(),T[kind]).copy()
    return o
J=lambda n:json.load(open(A+n))
bi=J('base.json'); B=un(rd('base'),bi['layout']); rest=B['positions'].reshape(-1,3).astype(float)
mi=J('macros.json'); M=un(rd('macros'),mi['layout']); mm=mi['more'].get('file','macros-more.bin').replace('.bin',''); M.update(un(rd(mm),mi['more']['layout']))
rig=J('rig.json'); S=un(rd('skin'),rig['layout']); sj=S['joints'].reshape(-1,4); sw=S['weights'].reshape(-1,4)
def tgt(p,name,w):
    if name+':g' not in M: return
    i=np.cumsum(M[name+':g'].astype(int))-1; p[i]+=M[name+':d'].reshape(-1,3)*(w*mi['quant'])
def body(sex,race,muscle,weight):
    p=rest.copy()
    for r,w in race.items(): tgt(p,f'{r}-{sex}-young',w)
    mu=[('averagemuscle',1-2*abs(muscle-.5)),('maxmuscle' if muscle>.5 else 'minmuscle',2*abs(muscle-.5))]; we=[('averageweight',1-2*abs(weight-.5)),('maxweight' if weight>.5 else 'minweight',2*abs(weight-.5))]
    for a,x in mu:
        for b,y in we: tgt(p,f'universal-{sex}-young-{a}-{b}',x*y)
    return p
def item(n):
    i=J(f'items/{n}.json'); d=un(rd('items/'+n),i['layout']); d['info']=i; return d
def fit(it,cur):
    sc=it['info']['scale']; s=np.ones(3)
    for k,a in enumerate('xyz'):
        if sc.get(a): v0,v1,dd=sc[a]; s[k]=abs(cur[v0,k]-cur[v1,k])/dd
    R=it['refs'].reshape(-1,3); W=it['weights'].reshape(-1,3); p=(cur[R]*W[:,:,None]).sum(1)+it['offsets'].reshape(-1,3)*s
    # skin weights through the same references
    full=np.zeros((len(R),55))
    for k in range(3): 
        for q in range(4): np.add.at(full,(np.arange(len(R)),sj[R[:,k],q]),W[:,k]*sw[R[:,k],q])
    full=np.maximum(full,0); o=np.argsort(-full,1)[:,:4]; w=np.take_along_axis(full,o,1); w/=w.sum(1,keepdims=True); return p,o,w
def norms(p,tri):
    n=np.zeros_like(p); f=np.cross(p[tri[:,1]]-p[tri[:,0]],p[tri[:,2]]-p[tri[:,0]])
    for k in range(3): np.add.at(n,tri[:,k],f)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
def write(name,p,n,uv,j,w,tri,ground):
    # to metres, feet on y=0, facing -Z
    p=(p-[0,ground,0])/10*[-1,1,-1]; n=n*[-1,1,-1]; tri=tri[:,[0,2,1]] # godot winds clockwise
    used=np.unique(tri); mp=np.zeros(len(p),int); mp[used]=np.arange(len(used)); tri=mp[tri]; p,n,uv,j,w=[x[used] for x in(p,n,uv,j,w)]
    with open(OUT+name+'.raw','wb') as f:
        f.write(struct.pack('<II',len(p),len(tri)))
        for a,t in((p,'<f4'),(n,'<f4'),(uv,'<f4'),(j,'<i4'),(w,'<f4'),(tri,'<i4')): f.write(np.ascontiguousarray(a).astype(t).tobytes())
def comps(pv,tri):
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    e=np.concatenate([tri[:,[0,1]],tri[:,[1,2]]]); return connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(pv),)*2),directed=False)[1]
names=[b['name'] for b in rig['bones']]; trunk=np.array([n.startswith(('spine','pelvis','thigh','clav')) for n in names])
def sw_t(j,w): return (trunk[j]*w).sum(1)
joints={}
def go(tag,sex,race,mus,wei,items,bodies):
    cur=body(sex,race,mus,wei); cubes=rig['cubes']; ground=cur[cubes['joint-ground']].mean(0)[1]
    def jp(h):
        if 'cube' in h: return cur[cubes[h['cube']]].mean(0)
        if 'mean' in h: return cur[h['mean']].mean(0)
        return cur[h['vertex']]
    joints[tag]=[[b['name'],b['parent'],*(((jp(b['head'])-[0,ground,0])/10*[-1,1,-1]).round(5).tolist())] for b in rig['bones']]
    bs=B['source']; bt=B['indices'].reshape(-1,3).astype(int); buv=B['uv'].reshape(-1,2)*[1,-1]+[0,1]
    bn=norms(cur,bs[bt])
    hid={}
    fits={}
    for out,src,part in items:
        it=item(src); p,j,w=fit(it,cur); so=it['source']; tri=it['indices'].reshape(-1,3).astype(int); uv=it['uv'].reshape(-1,2)
        s3=so[tri]
        if part:
            c=comps(p,s3); cen=(p[:,1]-ground); tc=c[s3[:,0]]; keep=np.zeros(len(tri),bool)
            for q in np.unique(tc):
                y=cen[c==q]; low=y.min()<5.0
                if low==(part=='low'): keep|=tc==q
            print(tag,src,part,keep.sum(),'/',len(tri)); tri=tri[keep]; s3=s3[keep]
        n=norms(p,s3); wy=jp({'cube':'joint-pelvis'})[1]+0.55; ny=jp({'cube':'joint-neck'})[1]
        if out in('hoodie','tee','polo'):
            t=np.clip((ny-1.2-p[:,1])/(ny-1.2-wy),0,1)*(sw_t(j,w)>.5); ext={'hoodie':.55,'tee':.95,'polo':.15}[out]
            p=p+n*(0.03+0.24*t)[:,None]; p[:,1]-=ext*t**1.5
        if out=='jeans':
            t=np.clip((2.2-(p[:,1]-ground))/1.2,0,1); p=p+n*(0.09*t)[:,None]
            k=(p[s3][:,:,1]<wy+(0.22 if tag=="m" else 0.22)).all(1); tri=tri[k]; s3=s3[k]
        if out=='jacket': p=p+n*0.02
        if out=='skirt': p=p+n*(0.10+0.12*np.clip((p[:,1]-wy+1.2)/1.2,0,1))[:,None]
        n=norms(p,s3); hid[out]=it['delete']; fits[out]=(p,n,s3)
        write(f'{tag}_{out}',p[so],n[so],np.stack([uv[:,0],1-uv[:,1]],1),j[so],w[so],tri,ground)
        print(tag,out,len(tri))
        if out=='hoodie':
            # decals: crown + DZ on the back, small on the chest
            pm=p; f=s3; ce=pm[f].mean(1); fn=n[f].mean(1); sh=jp({'cube':'joint-l-shoulder'})[1]
            for nm,sg,cx,cy,hw in(('dback',-1,0,sh-1.75,1.35),('dchest',1,0.95,sh-1.25,0.5)):
                m=(fn[:,2]*sg>0.25)&(abs(ce[:,0]-cx)<hw*1.3)&(abs(ce[:,1]-cy)<hw*1.3); t=f[m]; q=t.ravel(); pp=pm[q]+n[q]*0.035; u=np.stack([.5+(pp[:,0]-cx)*sg/(2*hw),.5-(pp[:,1]-cy)/(2*hw)],1)
                write(f'{tag}_{nm}',pp,n[q],u,j[q],w[q],np.arange(len(q)).reshape(-1,3),ground)
    for nm,hides in bodies.items():
        h=np.zeros(len(cur),bool)
        for x in hides: h[hid[x]]=1
        nk0=jp({'cube':'joint-neck'})[1]; h[(cur[:,1]>nk0-1.0)&(abs(cur[:,0])<0.95)]=0
        tri=bt[~h[bs[bt]].any(1)]
        # drop leftover skin wholly covered: legs/torso regions by joint height
        y=cur[bs[tri]].mean(1); js=sj[bs[tri[:,0]],0]; names=[b['name'] for b in rig['bones']]; cov=np.array([ (n.startswith(('thigh','calf','foot','ball','pelvis','spine')) or (nm=='long' and n.startswith(('upperarm','clavicle')))) for n in names])
        nk=jp({'cube':'joint-neck'})[1]
        k=~(cov[js]&((y[:,1]<nk-1.0)|((y[:,1]<nk-0.35)&(abs(y[:,0])>0.95)))); tri=tri[k]
        write(f'{tag}_body_{nm}',cur[bs],bn[bs],buv,sj[bs],sw[bs],tri,ground); print(tag,'body',nm,len(tri))
    # hood lying on the back, and a baseball cap grown from the scalp
    nb=jp({'cube':'joint-neck'}); sp=[b['name'] for b in rig['bones']].index('spine_03'); ring=[]; NA,NB=36,10
    P=[];UV=[]
    for a in range(NA+1):
        t=2*np.pi*a/NA; back=(1-np.cos(t))/2 # t=0 front
        rx,rz=0.86,0.84; c=nb+np.array([np.sin(t)*rx,-0.20+0.02*back-0.55*(1-back),np.cos(t)*rz*(-1)*(-1)-0.10-0.18*back]); r=0.17+0.36*back**1.3; d=np.array([np.sin(t),0,np.cos(t)])
        for b in range(NB+1): q=2*np.pi*b/NB; P.append(c+d*r*np.cos(q)*(1+0.5*back)+np.array([0,1,0])*r*np.sin(q)*(1-0.15*back)-np.array([0,0.35*back*max(0,np.cos(q)),0])); UV.append([a/6,b/8])
    P=np.array(P); t=[]
    for a in range(NA):
        for b in range(NB): i=a*(NB+1)+b; k=i+NB+1; t+=[[i,i+1,k],[k,i+1,k+1]]
    t=np.array(t); n=norms(P,t)
    if (n*(P-np.repeat(P.reshape(NA+1,NB+1,3).mean(1),NB+1,0))).sum()<0: t=t[:,::-1]; n=-n
    if tag=='m' or True: write(f'{tag}_hood',P,n,np.array(UV),np.tile([sp,0,0,0],(len(P),1)),np.tile([1.,0,0,0],(len(P),1)),t,ground)
    hd=names.index('head'); heads=np.unique(bs[bt][(sj[bs[bt[:,0]],0]==hd)]); H=cur[heads]; top=H[:,1].max(); ey=jp({'cube':'joint-l-eye'}); 
    cz=H[H[:,1]>ey[1]+.3][:,2]; zc=(cz.max()+cz.min())/2; hw=abs(H[(H[:,1]>ey[1]+.6)][:,0]).max(); hl=(cz.max()-cz.min())/2; base=ey[1]+0.30; ht=top-base
    P=[];NA=40;NR=10
    for r in range(NR+1):
        f=r/NR*np.pi/2
        for a in range(NA+1): t0=2*np.pi*a/NA; P.append([np.sin(t0)*(hw+.13)*np.cos(f)**.62,base+(ht+.17)*np.sin(f)+0.10*np.cos(t0)*np.cos(f),zc+np.cos(t0)*(hl+.13)*np.cos(f)**.62])
    t=[]
    for r in range(NR):
        for a in range(NA): i=r*(NA+1)+a; k=i+NA+1; t+=[[i,i+1,k],[k,i+1,k+1]]
    nb0=len(P); NX,NY=14,6 # brim (double sided)
    for side in(1,-1):
        o=len(P)
        for v in range(NY+1):
            for u in range(NX+1):
                th=(u/NX-.5)*1.9; e=v/NY; R0=hl+.10; L=.80*np.cos(th*.80)**.6; x=np.sin(th)*(hw+.12); z=zc+np.cos(th)*(R0-.02)+e*L; P.append([x*(1-.10*e),base+.10*np.cos(th)+.03-.20*e-.30*(x/hw)**2*e*.9+side*.012,z])
        for v in range(NY):
            for u in range(NX): i=o+v*(NX+1)+u; k=i+NX+1; q=[[i,k,i+1],[k,k+1,i+1]]; t+=q if side>0 else [x[::-1] for x in q]
    P=np.array(P);t=np.array(t); n=norms(P,t); 
    if n[nb0//2:nb0,1].mean()<0: t[:NR*NA*2]=t[:NR*NA*2,::-1]
    if norms(P,t)[nb0+3,1]<0: t[NR*NA*2:]=t[NR*NA*2:,::-1]
    if tag=='m': pp,nn,ss=fits['hair_b']; it=item('short04'); p,j,w=fit(it,cur); so=it['source']; tri=it['indices'].reshape(-1,3).astype(int); k=(p[so[tri]][:,:,1]<base+.35).all(1); u=it['uv'].reshape(-1,2); write('m_hair_c',p[so],norms(p,so[tri])[so],np.stack([u[:,0],1-u[:,1]],1),j[so],w[so],tri[k],ground)
    n=norms(P,t); write(f'{tag}_cap',P,n,P[:,[0,2]],np.tile([hd,0,0,0],(len(P),1)),np.tile([1.,0,0,0],(len(P),1)),t,ground)
if __name__=='__main__':
  C=[('eyes','low-poly',None),('brow','eyebrow001',None),('hoodie','toigo_fisherman_sweater',None),('tee','toigo_basic_tucked_t-shirt',None),('polo','namuhekam_male_polo_shirt',None),('glasses','spamrakuen_sagerfrogs_glasses_03',None),('helmet','culturalibre_motorcycle_helmet',None),('shoes','shoes05',None)]
  go('m','male',{'caucasian':.8,'african':.1,'asian':.1},.66,.5,C+[('jeans','male_casualsuit04','low'),('jacket','male_casualsuit05',None),('hair_a','short01',None),('hair_b','short04',None)],{'long':['hoodie','jeans','shoes'],'short':['tee','jeans','shoes']})
  go('f','female',{'caucasian':.85,'african':.05,'asian':.1},.5,.44,C+[('jeans','female_casualsuit01','low'),('lash','eyelashes01',None),('skirt','toigo_long_full_skirt',None),('knit','toigo_fisherman_sweater',None),('hair_a','long01',None),('hair_b','ponytail01',None),('hijab','donitz_monk_robe_hood',None)],{'long':['hoodie','jeans','shoes'],'short':['tee','jeans','shoes']})
  json.dump(joints,open(OUT+'joints.json','w'))
  # ---------------- textures
  def tex(src,dst,size,grey=None,q=88):
      i=Image.open(A+'textures/'+src); a=i.getchannel('A') if 'A' in i.getbands() else None; r=np.asarray(i.convert('RGB')).astype(float)
      if grey:
          l=r@[.3,.59,.11]; m=l[np.asarray(a)>128].mean() if a else np.median(l); l=np.clip(l*(grey*255/m),0,255); l=l*.35+.65*grey*255 if dst=='skirt' else l; r=np.repeat(l[:,:,None],3,2)
      o=Image.fromarray(r.astype(np.uint8)); 
      if a: o.putalpha(a)
      o=o.resize((size,size),Image.LANCZOS)
      o.save(TEX+dst+('.png' if a else '.jpg'),**({} if a else {'quality':q})); print(dst,i.size)
  tex('skin_young_caucasian_male.jpg','skin_m',1024); tex('skin_young_caucasian_female.jpg','skin_f',1024); tex('low-poly.jpg','eye',256)
  im=Image.open(TEX+'skin_m.jpg').convert('RGB'); mk=Image.open(A+'masks/mask_beard.png'); print('mask',mk.size,mk.getbands()); mk=(mk.getchannel('A') if 'A' in mk.getbands() else mk.convert('L')).resize(im.size)
  rng=np.random.default_rng(1); nz=np.asarray(Image.fromarray((rng.random((512,512))*255).astype(np.uint8)).resize(im.size,Image.BICUBIC))/255.; m=np.asarray(mk)/255.*(0.72+0.28*nz); r=np.asarray(im)*(1-m[:,:,None]*.90)+np.array([26,19,15])*m[:,:,None]*.90; Image.fromarray(r.astype(np.uint8)).save(TEX+'skin_mb.jpg',quality=88)
  for s,d,z,g in(('eyebrow001.webp','brow',256,None),('eyelashes01.webp','lash',256,None),('toigo_fisherman_sweater.jpg','sweater',512,.80),('toigo_basic_tucked_t-shirt.jpg','tee',512,.88),('namuhekam_male_polo_shirt.jpg','polo',512,.85),('spamrakuen_sagerfrogs_glasses_03.webp','glasses',256,None),('culturalibre_motorcycle_helmet.jpg','helmet',512,.75),('shoes05.jpg','shoes',512,.80),('male_casualsuit04.jpg','jeans_m',1024,.62),('female_casualsuit01.jpg','jeans_f',1024,.62),('male_casualsuit05.jpg','jacket',1024,None),('short01.webp','hair_ma',512,.62),('short04.webp','hair_mb',512,.62),('long01.webp','hair_fa',512,.62),('ponytail01.webp','hair_fb',512,.62),('toigo_long_full_skirt.jpg','skirt',512,.75),('donitz_monk_robe_hood.jpg','hijab',512,.85)): tex(s,d,z,g)

