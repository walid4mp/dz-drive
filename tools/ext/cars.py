import numpy as np
def tint(ref,lo=.25,sat=None):
    """texels of the body colour become a paint mask (alpha 1) with their shading kept in rgb"""
    ref=np.array(ref,float); u=ref/np.linalg.norm(ref)
    def f(a,o):
        m=a.max(2); s=(m-a.min(2))/(m+1e-3); d=(a@u)/(np.linalg.norm(a,axis=2)+1e-4); k=np.clip((d-.955)/.025,0,1)*np.clip((m-.015)/.03,0,1)*np.clip((s-.25)/.12,0,1); g=np.clip((a@u)/np.linalg.norm(ref),.0,1.25)/1.25
        o[:,:,:3]=o[:,:,:3]*(1-k[:,:,None])+g[:,:,None]*k[:,:,None]; o[:,:,3]=.5+.5*k; return o
    return f
def grey(v,w):
    def f(a,o):
        m=a.mean(2); k=np.clip(1-(abs(m-v)-w)/.01,0,1); o[:,:,3]=.5+.5*k; o[:,:,:3]=o[:,:,:3]*(1-k[:,:,None])+(np.clip(m/v,0,1.25)/1.25)[:,:,None]*k[:,:,None]; return o
    return f
A={'Body':(0,0,1024,640),'Optics':(0,640,512,384),'Whee':(512,640,384,384)}
def pk(src,L,ref,**k): return dict(dict(src='pk'+src,pca=2,L=L,tyre='Whee',wheel='Whee',tri=9000,wtri=900,atlas=A,cls=[('Glass','glass'),('Optics',('lens','Optics')),('Whee',('tex','Whee')),('Body',('tex','Body'))],paint=AnyP(ref)),**k)
class AnyP:
    def __init__(s,r): s.f=r if callable(r) else tint(r)
    def get(s,n,d=None): return s.f if n.startswith('Body') else None
C=dict(
 a5=dict(L=4.757,tyre='_Tires$',wheel='Tires|Rims|BrakeRotors',drop='Interior|HeadLightsGlass|BrakeLightsGlass|Reflectors_|_material$|^material$|UnderCarrier|BlueAmbient',cls=[('Ibis','paint'),('Windows$','glass'),('DRLs','drl'),('RedMain|Red1','tailb'),('DarkRed|Reflectors','tail'),('Rims1|Chrome','auto')],tri=36000,pos=1,liner=1,wtri=4200,res=900,rings=2),
 etron=dict(L=4.989,tyre='^rubber',wheel='^rubber|^Disk|^silver',drop='Interior|^int|Eevee|Alum|Plastic|SeatL|NumberPlate|CarBottom|Binnana|Carbon$|BrakeCal|Material\\.001|ColorHead|^Ground',cls=[('BodyMain','paint'),('Windows','glass'),('850','tailb'),('BrakeLights2','tail'),('LedLights','drl')],tri=36000,pos=1,liner=1,wtri=4200,res=900,rings=2),
 e46=dict(L=4.492,tyre='tire-low',wheel='tire-low|Alu_ext|Brake_Disc|Brake_Hub|Rough_0.003',wonly=0,drop='Leather|Momo|_int_|Int_|Gauge|Internals|Glass_-_Clear|Glass-clear|Calipers|005_2K|Rubber|glass-simple',cls=[('Car_Paint','paint'),('tinted','glass'),('Glass_-_Red|ext-red','tail'),('bulb','head')],tri=30000,rings=2,liner=1),
 e30=dict(L=4.36,tyre='_TIRE',wheel='_TIRE|_RIM|Brake_Disc',drop='Calip|Logo_|TAILLIGHT_REF',cls=[('PAINT','paint'),('WINDOWS','glass'),('LENS',('lens','L')),('EMBL',('tex','E')),('RIM',('tex','R')),('TIRE',('trim',0,(.018,.018,.019)))],atlas=dict(L=(0,0,512,512),E=(512,0,512,512),R=(0,512,512,512)),tri=28000,rings=2),
 c911=dict(src='p911',L=4.491,tyre='^rubber',wheel='^rubber|silver|plastic|Material|full_black|tex_shiny',wonly=0,drop='Carrera|license|^lights|^glass|Material',cls=[('^paint','paint'),('window','glass'),('tex_shiny',('lens','S')),('logo',('tex','G'))],cut='logo|tex_shiny',cutat=.04,atlas=dict(S=(0,0,512,512),G=(512,0,256,256)),asize=(1024,512),tri=30000,rings=2),
 golf2=dict(rear=(.62,.02,.02),L=3.985,tyre='^tire',wheel='tire|hoodcap',drop='seats|interior',cls=[('window','glass'),('lights',('lens','L')),('paint',('tex','P')),('plastic',('tex','B')),('metal',('tex','M')),('tire',('tex','T')),('hoodcap',('trim',.6,(.45,.46,.48)))],paint=dict(paint=tint((1,.5,0))),atlas=dict(P=(0,0,512,512),B=(512,0,512,512),L=(0,512,512,512),M=(512,512,256,256),T=(768,512,256,256)),tri=14000,wtri=900),
 gsedan=dict(src='sedan',L=4.85,tyre='tire-low',wheel='tire-low|005_2K$',drop='interior|suspension|Rubber|engine|car-bottom|Glass_-_Clear$|2K\\.001|Black_-_Rough',cls=[('Car_Paint','paint'),('Glass_ext','glass'),('Glass_-_Red','tail'),('Bumps','auto'),('2K$',('trim',.75,(.5,.51,.53))),('honeycomb',('trim',1.,(.02,.02,.022)))],tri=28000,rings=2,liner=1),
 concept=dict(L=4.10,tyre='Tire',wheel='Tire|Rim|Disc|Brake$',drop='Interior|Floor|Dashb|License|Hardware|Panel|Mechanical',cls=[('Paint 1','paint'),('^Glass','glass'),('Headlight','head'),('Brakelight','tailb'),('Signal','amber')],tri=32000,rings=2,belt0=.7),
 jdm99=dict(L=4.60,flip=1,tyre='RB1c',wheel='RB1c',drop='Interiors|Numberpl',cls=[('Bodymat','paint'),('Lights',('lens','L')),('BOTTOM',('tex','B')),('badges',('tex','G')),('RB1c',('tex','W'))],cut='badges',lensglass=.86,atlas=dict(L=(0,0,512,512),B=(512,0,512,512),G=(0,512,512,512),W=(512,512,512,512)),tri=20000,wtri=1600),
 kiri86=dict(L=4.30,pca=2,tyre='RB1c',wheel='RB1c',drop='Interior|Numberpl',cls=[('Bodymat','paint'),('Lights',('lens','L')),('BOTTOM',('tex','B')),('badges',('tex','G')),('RB1c',('tex','W'))],cut='badges',lensglass=.80,atlas=dict(L=(0,0,512,512),B=(512,0,512,512),G=(0,512,512,512),W=(512,512,512,512)),tri=18000,wtri=1600),
 v240=dict(L=4.785,crop=lambda p:p[:,0]>-120,tyre='^gray',wheel='^gray|^black',wonly=0,drop='number_plate|plate_letters|yellow',ground=1,cls=[('body','paint'),('^glass','glass'),('tail_l','tail'),('headl',('trim',.75,(.75,.77,.8)))],tri=22000,wtri=2600),
 pksedan=pk('sedan',4.45,(.52,.45,.13),flip=1),pkcoupe=pk('coupe',4.24,(0,.25,.95),flip=1),pkhatch=pk('hatchback',4.02,(1,.93,0)),pkcompact=pk('compact',3.45,(0,.8,.95),flip=1),pkwagon=pk('wagon',4.5,(.25,.44,.46),flip=1),pkvan=pk('minivan',4.72,(.45,.02,.02)),pksuv=pk('suv',4.75,grey(.13,.03),force=lambda c:(c[:,1]>.31)&~((abs(c[:,0])<.74)&(c[:,1]<.66)&(abs(c[:,2])<2.))&~((c[:,2]<-2.05)&(abs(c[:,0])<.62)&(c[:,1]>.5))&~((c[:,2]>2.0)&(abs(c[:,0])<.66)&(c[:,1]<1.17)&(c[:,1]>.8))),pkoff=pk('offroad',4.05,(.16,.22,.03),flip=1),pkpick=pk('pickup',5.25,(0,.4,.2)),pksport=pk('sport',4.25,(1,0,0),belt0=.5),
)
