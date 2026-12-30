# panel vans
import cars3,cars2
from cars3 import *
N=cars3.N; N.clear()
def f_boxer(S,hl,W):
    y=S['fy'];r=S['ry']; return [([(-.1,y-.30),(.60,y-.30),(.70,y-.06),(-.1,y-.06)],'mesh',dict(dep=.035,r=.03,frame=(.014,'satin'),sub=[(rect(-.1,.62,y-.20,y-.165),'satin')])),([(.62,y-.04),(.92,y-.02),(1.0,y+.26),(.84,y+.24),(.64,y+.08)],'gloss',dict(dep=.014,sub=CR(.80,y+.06,.058)+CR(.90,y+.12,.040)+[([(.66,y+.075),(.84,y+.215),(.96,y+.23),(.96,y+.245),(.83,y+.232),(.65,y+.092)],'drl'),(rect(.70,.78,y-.015,y+.010),'amber')])),
     ([(-.1,y-.52),(.72,y-.52),(.68,y-.36),(-.1,y-.36)],'satin',dict(dep=.02))]+region_rear([([(W-.13,r-.24),(W-.02,r-.24),(W-.02,r+.24),(W-.13,r+.24)],'gloss',dict(dep=.008,sub=[(rect(W-.12,W-.03,r+.06,r+.22),'tailb'),(rect(W-.12,W-.03,r-.06,r+.05),'amber'),(rect(W-.12,W-.03,r-.22,r-.08),'tail')]))])
def f_crafter(S,hl,W):
    y=S['fy'];r=S['ry']; return [([(-.1,y-.08),(.62,y-.08),(.62,y+.06),(-.1,y+.06)],'mesh',dict(dep=.03,frame=(.012,'satin'),sub=[(rect(-.1,.60,y+.035,y+.050),'chrome'),(rect(-.1,.60,y-.045,y-.030),'chrome')])),([(.64,y-.09),(.94,y-.06),(1.0,y+.16),(.92,y+.17),(.64,y+.07)],'gloss',dict(dep=.014,sub=CR(.76,y-.01,.050)+CR(.88,y+.03,.046)+[([(.66,y+.05),(.92,y+.145),(.97,y+.145),(.94,y-.03),(.955,y-.03),(.985,y+.158),(.91,y+.160),(.66,y+.064)],'drl'),(rect(.68,.90,y-.080,y-.066),'amber')])),
     ([(-.1,y-.42),(.66,y-.42),(.72,y-.20),(-.1,y-.20)],'mesh',dict(dep=.03,frame=(.012,'satin'),sub=[(rect(-.1,.66,y-.325,y-.295),'satin')]))]+region_rear([([(W-.12,r-.28),(W-.02,r-.28),(W-.02,r+.22),(W-.12,r+.22)],'gloss',dict(dep=.008,sub=[(rect(W-.11,W-.03,r+.05,r+.20),'tailb'),(rect(W-.11,W-.03,r-.07,r+.04),'amber'),(rect(W-.11,W-.03,r-.26,r-.09),'tail')]))])
def ex_pv(P,S,hl,W,top,roof,li):
    ex_common(None,0,1,.55,fin=False)(P,S,hl,W,top,roof,li); P.box((W+.006,.66,.12),(.012,.045,1.02),'satin'); P.box((-W-.0,1.0,.0),(.001,.001,.001),'satin'); P.box((W-.010,1.40,1.10),(.012,.010,1.05),'gloss'); P.box((0,1.45,hl+.004),(.006,.85,.004),'gloss'); P.box((.60,.45,hl+.02),(.42,.05,.05),'satin')
def van(L,W,H,wb,fo,design,**k):
    d=hat(L,W,H,wb,R=.345,fo=fo,hood=1.18,belt=1.34,fy=.90,ry=1.32,dash=-.06,rake=.62,rq=.10,dq=.03,rdrop=.02,design=design,extra=ex_pv,nose=.30,tail=.08,wt=.86,wb=.93,bkr=.05,scr=.22,crease=.004,flare=.02,haunch=.0,bdy=-.05,pfy=.54,pry=.60,rby=9,bl=[(-.1,.18),(.70,.20),(.72,.84),(-.1,.86)]); c=d['cab']; d['win']=win3(c,c[1]+.62,None,e=.30,a=.60,ec=.18)[:1]; d['handles']=[c[1]+.45]; d.update(k); return d
N['boxer']=van(5.413,2.050,2.522,3.450,.95,f_boxer); N['crafter']=van(5.986,2.040,2.590,3.640,1.01,f_crafter)
def jb(k): car(k,**N[k]); return dict(SP)
if __name__=='__main__':
    from multiprocessing import Pool
    with Pool(2) as p: new={k:v for r in p.imap_unordered(jb,list(N)) for k,v in r.items()}
    for k in new:
        if k in N: new[k]['Hs']=1.86
    for f in(OUT+'spec.json','/home/user/dz-drive-game/veh/spec.json'): d=json.load(open(f)); d.update({k:v for k,v in new.items() if k in N}); json.dump(d,open(f,'w'))
