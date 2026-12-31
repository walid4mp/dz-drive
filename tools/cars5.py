# the three cars of the motorway film: a tall little hatchback, a small forward-cab pickup, a white crossover with a black roof (own designs)
import cars2,cars3
from cars3 import *
from cars2 import ex_van,ex_hilux,f_doblo
N=cars3.N; N.clear()
def f_maruta(S,hl,W):
    y=S['fy'];r=S['ry']; return [([(-.1,y-.030),(.40,y-.030),(.44,y+.030),(-.1,y+.030)],'mesh',dict(dep=.020,frame=(.010,'chrome'))),
     ([(.46,y-.085),(.72,y-.085),(.84,y+.0),(.84,y+.085),(.50,y+.070)],'steel',dict(dep=.012,frame=(.008,'gloss'),sub=[(circ(.62,y-.002,.060,20),'head'),(circ(.62,y-.002,.071,20),'chrome'),(rect(.74,.82,y-.02,y+.06),'amber')])),
     ([(-.1,y-.37),(.62,y-.37),(.66,y-.25),(-.1,y-.25)],'satin',dict(dep=.018,sub=[(rect(-.1,.40,y-.345,y-.275),'slats'),(circ(.55,y-.31,.034,14),'head')]))]+region_rear([
     ([(.58,r-.18),(.74,r-.18),(.76,r+.14),(.60,r+.14)],'refl',dict(dep=.008,sub=[(rect(.60,.74,r+.03,r+.12),'tailb'),(rect(.60,.74,r-.06,r+.02),'amber'),(rect(.60,.74,r-.16,r-.07),'tail')])),([(-.1,.27),(.80,.27),(.82,.40),(-.1,.40)],'satin',dict(dep=.004))])
def f_kamio(S,hl,W):
    y=S['fy'];r=S['ry']; return [([(-.1,y-.035),(.36,y-.035),(.40,y+.035),(-.1,y+.035)],'gloss',dict(dep=.012,frame=(.008,'chrome'))),
     ([(.42,y-.10),(.68,y-.10),(.80,y+.02),(.78,y+.14),(.46,y+.07)],'steel',dict(dep=.012,frame=(.007,'gloss'),sub=CR(.58,y-.008,.052)+[([(.68,y+.0),(.76,y+.03),(.75,y+.11),(.68,y+.085)],'amber')])),
     ([(-.1,y-.36),(.66,y-.36),(.70,y-.20),(-.1,y-.20)],'satin',dict(dep=.016,sub=[(rect(-.1,.44,y-.33,y-.23),'slats'),(circ(.58,y-.28,.036,14),'head')]))]+region_rear([
     ([(.60,r-.20),(.72,r-.20),(.72,r+.12),(.60,r+.12)],'refl',dict(dep=.006,sub=[(rect(.615,.705,r+.02,r+.10),'tailb'),(rect(.615,.705,r-.07,r+.01),'amber'),(rect(.615,.705,r-.18,r-.08),'tail')]))])
def f_livo(S,hl,W):
    y=S['fy'];r=S['ry']; return [([(-.1,y-.33),(.56,y-.33),(.70,y-.10),(.60,y-.045),(-.1,y-.045)],'mesh',dict(dep=.034,frame=(.012,'gloss'))),
     ([(-.1,y+.050),(.60,y+.052),(1.02,y+.088),(1.02,y+.110),(.60,y+.078),(-.1,y+.074)],'drl',dict(dep=.006,frame=(.008,'gloss'))),
     ([(.74,y-.17),(.96,y-.15),(1.02,y-.02),(.78,y-.04)],'gloss',dict(dep=.016,sub=CR(.85,y-.10,.040)+CR(.95,y-.08,.030))),
     ([(-.1,y-.47),(.80,y-.47),(.74,y-.39),(-.1,y-.39)],'steel',dict(dep=.006))]+region_rear([
     ([(-.1,r+.010),(.60,r+.010),(1.02,r-.030),(1.08,r+.060),(.90,r+.085),(-.1,r+.070)],'refl',dict(dep=.008,sub=[([(-.1,r+.030),(.62,r+.030),(1.02,r+.0),(1.04,r+.045),(.88,r+.062),(-.1,r+.050)],'tailb')])),
     ([(-.1,.28),(1.0,.28),(1.04,.48),(-.1,.48)],'satin',dict(dep=.012,r=.03))])
N['maruta']=hat(3.44,1.49,1.46,2.36,R=.272,fo=.62,hood=.94,belt=.975,fy=.72,ry=.84,dash=.10,rake=.52,rq=.28,dq=.10,rdrop=.030,design=f_maruta,stub=1,extra=ex_golf(1,.40),nose=.30,flare=.020,crease=.010,scal=.012,bdy=.0,pfy=.43,pry=.56,rby=9,wt=.80,wb=.90,scr=.16,bkr=.07)
_h=dict(cars2.C['sahra']); c=(-1.80,-1.16,-.08,.10); N['kamio']=dict(_h,L=4.10,W=1.56,H=1.80,R=.300,zf=-1.20,zr=1.32,fy=.78,ry=.76,top=[(-2.05,.84),(-1.95,.96),(-1.78,1.04),(-1.2,1.05),(0,1.04),(.4,1.02),(2.05,1.02)],bot=[(-2.05,.34),(-1.7,.27),(0,.30),(1.5,.32),(2.05,.44)],roof=[(-1.4,1.66),(-1.16,1.735),(-.75,1.798),(-.30,1.795),(-.08,1.77),(.2,1.70)],cab=c,win=win3(c,-.30,None,e=.24,a=.50)[:1],handles=[-.40],design=f_kamio,extra=ex_hilux,nose=.26,flare=.012,arch='paint',bdy=.0,pfy=.48,pry=.52,rby=9,wt=.80,wb=.92,scr=.14,bkr=.06,crest=.0,crease=.006,sill=.06,bl=[(-.1,.16),(.70,.18),(.72,.84),(-.1,.86)])
N['livo']=hat(4.55,1.855,1.665,2.70,R=.365,fo=.90,hood=1.06,belt=1.10,fy=.86,ry=1.00,dash=.22,rake=.72,rq=.40,dq=.10,rdrop=.045,design=f_livo,extra=ex_suvq,nose=.34,arch='satin',roofmat='gloss',mirmat='gloss',sill=.13,flare=.036,crease=.014,scal=.028,bdy=-.02,pfy=.56,pry=.72,rby=9,wt=.735,bot=[(-2.3,.33),(-1.8,.25),(0,.25),(1.7,.26),(2.3,.36)],bl=[(-.1,.20),(.68,.22),(.64,.86),(-.1,.88)])
def j5(k): car(k,**N[k]); return dict(SP)
if __name__=='__main__':
    from multiprocessing import Pool
    ids=sys.argv[1:] or list(N)
    with Pool(3) as p: new={k:v for r in p.imap_unordered(j5,ids,chunksize=1) for k,v in r.items()}
    for f in(OUT+'spec.json','/home/user/dz-drive-game/veh/spec.json'): d=json.load(open(f)); d.update({k:v for k,v in new.items() if k in N}); json.dump(d,open(f,'w'))
