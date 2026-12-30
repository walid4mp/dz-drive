# truck and bus voices (own synthesis), air brakes, doors, coupling, tell-tale tick, reverse beeper, loading sounds
import numpy as np
exec(open('/home/user/dz-tools/engines.py').read().split('meta={}')[0]); rng=np.random.default_rng(23)
E={'truck':(ev(6,.08),[(48,1.6,1.7),(105,2,1.3),(240,2.6,.7),(700,3,.25)],1500,.20,.55,1.8,.0040,(560,1150,1900),.05),
 'bus':(ev(6,.05),[(55,1.6,1.6),(125,2.2,1.),(310,3,.45)],1250,.22,.30,1.4,.0042,(600,1300,2200),.07),
 'van':(ev(4,.10),[(66,1.9,1.4),(145,2.4,1.),(340,3,.5)],1800,.15,.36,1.4,.0030,(800,1900,3600),.03)}
for k,(f,p,lp,nz,kn,dr,w,rp,wh) in E.items():
    for i,r in enumerate(rp): x=loop(r,f,p,lp*(1+.25*i),nz*(1+.4*i),kn*(1-.25*i),dr,w,whine=wh*(.5+.5*i)); save(f'e_{k}_{i}',x,.85)
def lpn(N,lo,hi): return np.fft.irfft(np.fft.rfft(rng.standard_normal(N))*(lambda f:np.exp(-(f/hi)**2)*(1-np.exp(-(f/lo)**2)))(np.fft.rfftfreq(N,1/SR)),N)
T=lambda s:np.arange(int(SR*s))/SR
t=T(.75); save('air',lpn(len(t),1500,8000)*np.minimum(1,t/.006)*np.exp(-t/.16)+.25*lpn(len(t),200,900)*np.exp(-t/.05),.7)
t=T(1.15); save('busdoor',lpn(len(t),900,5200)*np.minimum(1,t/.03)*np.clip((1.0-t)/.25,0,1)*(.5+.5*np.exp(-t/.3))+np.roll(np.sin(2*np.pi*82*t)*np.exp(-t*22)*3*np.sign(lpn(len(t),50,300)).clip(.2),int(.93*SR)),.6)
t=T(.7); x=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*d) for f,a,d in[(140,1,14),(523,.5,18),(1130,.35,22),(2210,.2,30)]); save('couple',x+np.roll(x,int(.16*SR))*.7+lpn(len(t),300,3000)*np.exp(-t/.02),.85)
t=T(.05); save('tick',np.sin(2*np.pi*2100*t)*np.exp(-t/.004)+.4*lpn(len(t),1000,6000)*np.exp(-t/.003),.5)
t=T(.42); save('beep',np.sin(2*np.pi*1150*t)*np.minimum(1,np.minimum(t,.40-t).clip(0)/.01),.4)
t=T(.45); save('box',np.sin(2*np.pi*(120-110*t)*t)*np.exp(-t*20)+lpn(len(t),200,1800)*np.exp(-t/.035)*1.2,.7)
t=T(1.1); f1,f2=311.,392.; save('horn_truck',np.tanh(2.2*sum(np.sin(2*np.pi*f*h*t)/h for f in(f1*.72,f2*.72) for h in(1,2,3,4)))*np.minimum(1,t/.03)*np.clip((1.1-t)/.12,0,1),.8)
t=T(.6); save('buzz',np.sign(np.sin(2*np.pi*620*t))*.3+np.sin(2*np.pi*620*t),.35)
t=T(.9); save('ding',np.sin(2*np.pi*1318*t)*np.exp(-t*5)+.8*np.sin(2*np.pi*1046*(t-.22))*np.exp(-(t-.22).clip(0)*5)*(t>.22),.5)
