# more outfits from the official CC0 MakeHuman packs (mhclo + obj) -> hraw/*.raw and textures. usage: skins.py <dir of the packs>
import sys; SRC=sys.argv[1]; sys.argv=sys.argv[:1]
import humans2 as H2, humans as H, numpy as np, re, glob, os
from PIL import Image,ImageFile; ImageFile.LOAD_TRUNCATED_IMAGES=True
def mh(d):
    f=glob.glob(SRC+'/*/clothes/'+d+'/*.mhclo')[0]; o=glob.glob(os.path.dirname(f)+'/*.obj')[0]; sc={}; R=[];W=[];O=[]; de=[]; st=''
    for l in open(f,errors='ignore'):
        w=l.split()
        if not w or w[0]=='#': continue
        if w[0] in('x_scale','y_scale','z_scale'): sc[w[0][0]]=(int(w[1]),int(w[2]),float(w[3]))
        elif w[0]=='verts': st='v'
        elif w[0]=='delete_verts': st='d'
        elif st=='v' and re.match(r'^\d+$',w[0]):
            if len(w)==1: R.append([int(w[0])]*3); W.append([1,0,0]); O.append([0,0,0])
            else: R.append([int(x) for x in w[:3]]); W.append([float(x) for x in w[3:6]]); O.append([float(x) for x in w[6:9]] if len(w)>8 else [0,0,0])
        elif st=='d':
            t=l.replace('-',' - ').split(); k=0
            while k<len(t):
                if k+2<len(t) and t[k+1]=='-': de+=range(int(t[k]),int(t[k+2])+1); k+=3
                elif t[k].isdigit(): de.append(int(t[k])); k+=1
                else: break
        elif st: st=''
    vt=[];F=[];n=0
    for l in open(o,errors='ignore'):
        w=l.split()
        if not w: continue
        if w[0]=='v': n+=1
        elif w[0]=='vt': vt.append([float(w[1]),1-float(w[2])])
        elif w[0]=='f':
            q=[tuple(int(x or 1) for x in (a.split('/')+['1'])[:2]) for a in w[1:]]; F+=[(q[0],q[i],q[i+1]) for i in range(1,len(q)-1)]
    K={};src=[];uv=[];I=[]
    for t in F:
        for v,u in t:
            if (v,u) not in K: K[(v,u)]=len(src); src.append(v-1); uv.append(vt[u-1])
            I.append(K[(v,u)])
    assert n==len(R),(d,n,len(R)); uv=np.array(uv); uv[:,1]=1-uv[:,1]
    return dict(source=np.array(src),indices=np.array(I),uv=uv.ravel(),refs=np.array(R).ravel(),weights=np.array(W,float).ravel(),offsets=np.array(O,float).ravel(),delete=np.array(sorted(set(de)),int),info={'scale':sc})
IT={'tux':'toigo_suit_with_dinner_jacket','bow':'toigo_suit_with_jacket_and_bowtie','dbsuit':'toigo_male_double-breasted_suit','fsuit':'toigo_female_suit','hero':'culturalibre_hero_suit_1','jup':'matcreator_mc-scifi-armor_jupiter7'}
SEX={'tux':'m','bow':'m','dbsuit':'m','fsuit':'f'}
oi=H.item; C={}
def item(n):
    if n.startswith('mh:'): C.setdefault(n,mh(n[3:])); return C[n]
    return oi(n)
H.item=item; H2.item=item
T={'tux':('SuitDinnerJacket.png',1024),'bow':('SuitBowtie-diff2.png',1024),'dbsuit':('DB-suit.png',1024),'fsuit':('MHSuitsFem-diff.png',512),'hero':('hero_suit_1.png',512),'jup':(None,1024)}
if __name__=='__main__':
    for tag,a in(('m',('m','male',{'caucasian':.8,'african':.1,'asian':.1},.66,.5)),('f',('f','female',{'caucasian':.85,'african':.05,'asian':.1},.5,.44))):
        s=H2.Fit(*a)
        for k,d in IT.items():
            if SEX.get(k,tag)==tag: s.garment(k,'mh:'+d,infl={'hero':.03,'jup':.13}.get(k,.04)); print(tag,k,s.log[-1],'delete',len(s.del_[k]))
    for k,(f,z) in T.items():
        d=glob.glob(SRC+'/*/clothes/'+IT[k])[0]; f=f or [x for x in os.listdir(d) if re.search('color|diff',x,re.I) and x.endswith(('jpg','png'))][0]; i=Image.open(d+'/'+f); print(k,f,i.size,i.mode); i=i.convert('RGBA')
        if k=='tux': # the file of the pack is cut: the missing half is the plain cloth
            a=np.asarray(i).copy(); r=np.nonzero(a[:,:,3].max(1)>0)[0].max()-4; n=np.random.default_rng(1).normal(0,5,(len(a)-r,a.shape[1],1)); a[r:]=255; a[r:,:,:3]=(np.array([44,44,47])+n).clip(0,255); i=Image.fromarray(a)
        i=i.convert('RGB').resize((z,z),Image.LANCZOS)
        if k in('hero','jup'): g=np.asarray(i.convert('L')).astype(float); g=g/max(1,np.percentile(g,90))*200; i=Image.fromarray(g.clip(0,255).astype('u1')).convert('RGB') # grey: the colour is chosen in the game
        i.save(H.TEX+k+'.jpg',quality=88)
