# the compact five-cylinder sport saloon of the reference picture: own geometry from outside dimensions, no maker badges
import cars2,cars3
from cars3 import *
N=cars3.N; N.clear()
def f_rs3(S,hl,W):
    y=S['fy'];r=S['ry']; hx=lambda x,q,s:([(x-s,q),(x-s*.5,q-s*.8),(x+s*.5,q-s*.8),(x+s,q),(x+s*.5,q+s*.8),(x-s*.5,q+s*.8)])
    return [([(-.1,y-.285),(.34,y-.285),(.53,y-.150),(.44,y+.016),(-.1,y+.016)],'mesh',dict(dep=.045,r=.025,frame=(.020,'gloss'))),
     ([(.54,y-.060),(.84,y-.072),(1.06,y-.004),(1.20,y+.084),(.96,y+.064),(.54,y+.018)],'gloss',dict(dep=.014,frame=(.005,'gloss'),sub=[([(.57,y+.000),(.96,y+.044),(1.16,y+.070),(1.16,y+.080),(.96,y+.056),(.57,y+.011)],'drl')]+[(rect(.58+i*.060,.602+i*.060,y-.052+.003*i,y-.022+.005*i),'drl') for i in range(5)]+CR(.70,y-.020,.018)+CR(.84,y-.010,.018))),
     ([(.60,y-.345),(.98,y-.330),(1.10,y-.085),(.96,y-.095),(.72,y-.165)],'mesh',dict(dep=.055,r=.03,frame=(.014,'gloss'))),([(-.1,y-.372),(.54,y-.372),(.48,y-.322),(-.1,y-.322)],'gloss',dict(dep=.020))]+region_rear([
     # the recess of the number plate in the boot lid
     ([(-.1,r-.175),(.48,r-.175),(.56,r-.060),(.40,r-.012),(-.1,r-.012)],'paint',dict(dep=.014,r=.04)),
     # smoked lamps: a long point towards the plate, wide at the corner, with a bright blade below and five steps above
     ([(.40,r-.012),(.62,r-.062),(.92,r-.078),(1.08,r-.050),(1.15,r+.060),(.90,r+.050),(.62,r+.022)],'refl',dict(dep=.012,frame=(.004,'gloss'),sub=[([(.47,r-.014),(.63,r-.052),(.92,r-.067),(1.06,r-.040),(1.07,r-.022),(.92,r-.050),(.64,r-.035)],'tailb'),([(1.06,r-.034),(1.075,r-.030),(1.14,r+.052),(1.115,r+.052)],'tailb')]+[([(.62+i*.083,r-.024),(.672+i*.083,r-.026),(.690+i*.083,r+.018+.005*i),(.642+i*.083,r+.013+.005*i)],'tail') for i in range(5)])),
     # bumper: thin red strips at the corners, black band that widens into side inlets, paint around the tail pipes, grey blade between them
     ([(.58,.398),(.98,.408),(1.02,.434),(.58,.420)],'tail',dict(dep=.004,r=.004)),
     ([(-.1,.330),(.64,.330),(.82,.310),(.98,.268),(1.05,.300),(1.05,.394),(.58,.386),(-.1,.378)],'mesh',dict(dep=.022,r=.02,frame=(.006,'gloss'))),
     ([(-.1,.232),(.44,.232),(.44,.276),(-.1,.276)],'steel',dict(dep=.016,r=.012,frame=(.006,'gloss'))),
     ([(-.1,.10),(.98,.10),(1.02,.190),(-.1,.190)],'satin',dict(dep=.012,r=.02))])
def ex_rs3(P,S,hl,W,top,roof,li):
    g=ex_common(None,0,0,.56); g(P,dict(S,kit=0),hl,W,top,roof,li)
    for s in (1,): # wide oval tail pipes, chrome ring around a dark throat
        a=np.linspace(0,2*np.pi,29); x0,y0,z0=.555,.250,hl-.060; e=lambda rx,ry,z:[(x0+rx*np.cos(t),y0+ry*np.sin(t),z) for t in a]
        P.grid([e(.094,.052,z0-.06),e(.098,.056,z0+.045),e(.094,.052,z0+.058),e(.084,.042,z0+.054),e(.080,.038,z0+.0)],'chrome',both=True); P.grid([e(.081,.039,z0+.004),e(.001,.001,z0+.002)],'matte',both=True)
N['rs3']=sed(4.542,1.851,1.412,2.631,R=.345,fo=.90,hood=.90,belt=.955,deck=1.05,fy=.70,ry=.835,dash=.36,rake=.74,rq=.20,dq=.44,design=f_rs3,extra=ex_rs3,kit=1,nose=.44,tail=.30,flare=.060,haunch=.058,crest=.020,dome=.022,crease=.022,scal=.036,wt=.70,wb=.905,bot=[(-2.271,.20),(-1.77,.165),(0,.170),(1.67,.18),(2.271,.19)],bdy=9,pfy=.42,pry=.762,rby=9,mirmat='paint',mirglass='chrome',sill=.012,ao0=.86,rear=[(0,.040),(.05,.014),(.11,.0),(.30,.0),(.42,.010),(.50,.022),(.56,.040),(.72,.046),(.90,.030),(1,.070)],frame='gloss',vents=vent(-1.02,.50,.66,.06))
def j6(k): car(k,**N[k]); return dict(SP)
if __name__=='__main__':
    new=j6('rs3')
    for f in(OUT+'spec.json','/home/user/dz-drive-game/veh/spec.json'): d=json.load(open(f)); d.update({k:v for k,v in new.items() if k in N}); json.dump(d,open(f,'w'))
