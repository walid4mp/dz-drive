# more engine voices: three-cylinder, straight six, flat six, boxer twin; mechanical camera/ball/smoke sounds
import numpy as np
exec(open('/home/user/dz-tools/engines.py').read().split('meta={}')[0]); rng=np.random.default_rng(11)
E={'i3':(ev(3,.14),[(88,1.8,1.5),(180,2.2,1.),(430,3,.6)],2400,.12,.07,1.5,.0027,(900,2400,5000),0),
 'i6':(ev(6,.06),[(90,1.7,1.4),(230,2,1.3),(560,2.6,.8),(1250,3,.4)],3900,.12,0,2.3,.0021,(850,2700,5800),.03),
 'f6':(ev(6,.24),[(105,1.7,1.2),(270,2,1.3),(690,2.4,1.),(1600,3,.5)],4900,.17,.04,2.2,.0018,(950,3200,6800),.02),
 'bx':([(0,1),(360,.92)],[(72,1.6,1.8),(165,2,1.2),(410,2.6,.5)],2700,.14,.10,2.,.0030,(1100,3300,6600),0)}
for k,(f,p,lp,nz,kn,dr,w,rp,wh) in E.items():
    for i,r in enumerate(rp):
        x=loop(r,f,p,lp*(1+.25*i),nz*(1+.4*i),kn*(1-.25*i),dr,w,whine=wh*(.5+.5*i)); save(f'e_{k}_{i}',x,.85); print(k,i,'%.2fs rms %.2f seam %.2f'%(len(x)/SR,np.sqrt((x**2).mean()),abs(x[0]-x[-1])/np.abs(np.diff(x)).max()))
def lpn(N,lo,hi): return np.fft.irfft(np.fft.rfft(rng.standard_normal(N))*(lambda f:np.exp(-(f/hi)**2)*(1-np.exp(-(f/lo)**2)))(np.fft.rfftfreq(N,1/SR)),N)
N=int(SR*1.6);t=np.arange(N)/SR; save('smoke',lpn(N,900,5200)*np.minimum(1,t/.05)*np.exp(-t/.7),.5)
N=int(SR*.22);t=np.arange(N)/SR; save('kick',np.sin(2*np.pi*(150*t-160*t*t))*np.exp(-t/.04)+lpn(N,200,2200)/.4*np.exp(-t/.012),.8)
N=int(SR*.5);t=np.arange(N)/SR; save('gas',lpn(N,250,1500)/.3*(.6+.4*np.sin(2*np.pi*9*t))*np.minimum(1,t/.08)*np.clip((.5-t)/.1,0,1),.4)
