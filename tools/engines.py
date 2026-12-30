# synthesised engine loops: firing pulses -> circular filtering (seamless loops) + mechanical noise
import numpy as np,wave
O='/home/user/dz-drive-game/snd/'; SR=22050; rng=np.random.default_rng(5)
def save(n,x,pk=.9):
    x=x/np.abs(x).max()*pk; w=wave.open(O+n+'.wav','wb'); w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
def shape(N,peaks,lp,hp=35):
    f=np.fft.rfftfreq(N,1/SR); H=np.full(len(f),.05); 
    for fc,q,g in peaks: H=H+g/np.sqrt(1+(q*(f/fc-fc/np.maximum(f,1)))**2)
    ph=np.exp(-1j*np.cumsum(H/H.max())*.02); return H*ph/np.sqrt(1+(f/lp)**4)*(f/hp)**2/(1+(f/hp)**2)
def loop(rpm,fires,peaks,lp,noise=.12,knock=0.,drive=1.6,width=.0022,sec=.9,jit=.05,whine=0.):
    cyc=120/rpm; n=max(4,round(sec/cyc)); N=int(round(n*cyc*SR)); x=np.zeros(N); per=N/n; k=np.zeros(N); t=np.arange(int(SR*.02))/SR; w=width*(1 if rpm<2500 else (2500/rpm)**.6)
    pul=(t/w)*np.exp(1-t/w)-.55*(t/(w*2.6))*np.exp(1-t/(w*2.6)); cv=1+jit*rng.standard_normal(len(fires))
    for c in range(n):
        for i,(a,g) in enumerate(fires):
            p=int((c+a/720)*per+rng.normal(0,.0012)*per)%N; np.add.at(x,(p+np.arange(len(pul)))%N,pul*g*cv[i]*(1+rng.normal(0,jit)))
            if knock: m=int(SR*.006); np.add.at(k,(p+np.arange(m))%N,rng.standard_normal(m)*np.exp(-np.arange(m)/(SR*.0012))*(1+rng.normal(0,.3)))
    y=np.fft.irfft(np.fft.rfft(x)*shape(N,peaks,lp),N); y/=np.abs(y).max()
    nz=rng.standard_normal(N); env=np.abs(y); env=np.fft.irfft(np.fft.rfft(env)*np.exp(-(np.fft.rfftfreq(N,1/SR)/90)**2),N); nz=np.fft.irfft(np.fft.rfft(nz)*shape(N,[(900,1.2,1.),(2600,2,.6)],5200,300),N); nz/=np.abs(nz).max(); y=y+noise*nz*(.35+1.6*env)
    if knock: kk=np.fft.irfft(np.fft.rfft(k)*shape(N,[(1700,3,1.),(3300,4,.8)],6000,500),N); y+=knock*kk/np.abs(kk).max()
    if whine: q=round(N/SR*rpm/60*11); y+=whine*np.sin(2*np.pi*q*np.arange(N)/N)*(1+.2*nz)
    y=np.tanh(y*drive); return y/np.sqrt((y**2).mean())*.22
ev=lambda n,s=0.:[(720*i/n,1+s*(i%2)) for i in range(n)]
v8=[(0,1),(90,.75),(180,.55),(270,1.05),(360,.8),(450,1.1),(540,.6),(630,.9)]; v8=[(a+(7 if i%3==1 else -5),g) for i,(a,g) in enumerate(v8)]
E={ # fires, resonances (Hz,q,gain), lowpass, noise, knock, drive, pulse, (low,mid,high rpm), whine
 'i4':(ev(4,.10),[(95,2,1.2),(210,2.5,1.),(480,3,.5)],2300,.10,.05,1.3,.0024,(900,2400,5000),0),
 'turbo':(ev(4,.16),[(75,1.8,1.7),(160,2.2,1.2),(390,3,.7),(900,3,.35)],2900,.16,.02,2.1,.0027,(950,2600,5400),.05),
 'diesel':(ev(4,.12),[(70,2,1.4),(150,2.5,.9),(330,3,.5)],1900,.15,.42,1.4,.0028,(800,1900,3600),.03),
 'v6':(ev(6,.18),[(80,1.8,1.3),(185,2.2,1.2),(420,3,.6)],2500,.08,0,1.4,.0024,(800,2500,5400),0),
 'v8':(v8,[(62,1.6,1.9),(130,2,1.5),(300,2.5,.8),(740,3,.4)],3000,.12,0,2.4,.0030,(800,2400,5600),0),
 'v10':(ev(10,.12),[(110,1.8,1.),(290,2,1.2),(760,2.5,1.),(1500,3,.6)],5200,.10,0,2.3,.0016,(1100,3800,8000),0),
 'm4':(ev(4,.10),[(140,1.8,1.),(420,2,1.2),(1100,2.4,.9),(2200,3,.4)],5600,.13,.03,2.1,.0013,(1500,5000,11000),.03),
 'm2':([(0,1),(270,.9)],[(80,1.8,1.6),(190,2,1.3),(520,2.6,.6)],3200,.13,.05,2.2,.0026,(1200,3400,7000),0),
 'm1':([(0,1)],[(95,1.6,1.4),(260,2,1.4),(680,2.6,.9),(1500,3,.4)],4200,.18,.10,2.6,.0024,(1500,4000,8000),0),
 'sc':([(0,1)],[(130,2,1.2),(330,2.5,.8),(700,3,.4)],2300,.12,.06,1.4,.0022,(1700,4200,7500),.06)}
meta={}
for k,(f,p,lp,nz,kn,dr,w,rp,wh) in E.items():
    for i,r in enumerate(rp): save(f'e_{k}_{i}',loop(r,f,p,lp*(1+.25*i),nz*(1+.4*i),kn*(1-.25*i),dr,w,whine=wh*(.5+.5*i)),.85)
def lpn(N,lo,hi): return np.fft.irfft(np.fft.rfft(rng.standard_normal(N))*(lambda f:np.exp(-(f/hi)**2)*(1-np.exp(-(f/lo)**2)))(np.fft.rfftfreq(N,1/SR)),N)
def start(n,crank,low,dur=.75):
    N=int(SR*dur); t=np.arange(N)/SR; e=.55+.45*np.sin(2*np.pi*crank*t)**2; x=(.5*np.sin(2*np.pi*(430*t+18*np.sin(2*np.pi*crank*t)/crank))+.35*np.sin(2*np.pi*860*t)+lpn(N,300,2500)/.35)*e*.25; x*=np.minimum(1,t/.03)
    M=int(SR*.9); u=np.arange(M)/SR; base=np.tile(low,8); sp=np.cumsum(1.0+1.3*np.exp(-u/.28)); y=base[(sp.astype(int))%len(low)]*np.minimum(1,u/.06)*np.clip((.9-u)/.35,0,1)*1.5; o=np.zeros(N+M-int(SR*.1)); o[:N]+=x*np.clip((dur-t)/.08,0,1)*.6; o[N-int(SR*.1):]+=y*2.2; save(n,np.tanh(o),.8)
def rd(n): w=wave.open(O+n+'.wav'); return np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768.
start('start_car',7,rd('e_i4_0')); start('start_bike',11,rd('e_m2_0'),.45)
def pop(k):
    N=int(SR*.5); t=np.arange(N)/SR; x=np.zeros(N)
    for i in range(k): q=int(SR*rng.uniform(0,.26)) if i else 0; m=N-q; x[q:]+=(lpn(m,60,900)/.2*np.exp(-t[:m]/.018)+np.sin(2*np.pi*85*t[:m])*np.exp(-t[:m]/.03))*rng.uniform(.4,1)
    return np.tanh(x*1.3)
save('pop',pop(4),.8)
N=int(SR*.35);t=np.arange(N)/SR; save('bov',(lpn(N,1500,6000)/.4*np.exp(-((t-.05)/.10)**2)+.25*np.sin(2*np.pi*(2600*t-2200*t*t))*np.exp(-t/.09)),.6)
N=int(SR*.12);t=np.arange(N)/SR; save('shift',lpn(N,80,1200)/.3*np.exp(-t/.012)+np.sin(2*np.pi*140*t)*np.exp(-t/.02),.6)
# audit: dominant firing frequency, loop seam, level
for k,v in E.items():
    r=[]
    for i,rp in enumerate(v[7]):
        x=rd(f'e_{k}_{i}'); f=np.fft.rfftfreq(len(x),1/SR); S=np.abs(np.fft.rfft(x)); c=(f*S).sum()/S.sum(); r.append(f"{len(x)/SR:.2f}s f0={f[S.argmax()]:.0f} (fire {rp/120*len(v[0]):.0f}) cen={c:.0f} rms={np.sqrt((x**2).mean()):.2f} seam={abs(x[0]-x[-1])/np.abs(np.diff(x)).max():.2f}")
    print(k,' | '.join(r))
