# synthesised effects for 0.4.0 (own work)
import numpy as np, wave
R=22050; rs=np.random.RandomState(3); O='/home/user/dz-drive-game/snd/'
def w(n,x,p=.9):
    x=x/np.abs(x).max()*p
    with wave.open(O+n+'.wav','wb') as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((x*32767).astype('<i2').tobytes())
def lp(x,fc):
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X/(1+(f/fc)**4),len(x))
def bp(x,a,b): return lp(x,b)-lp(x,a)
T=lambda s:np.arange(int(R*s))/R
t=T(4.0); f=620+260*(0.5-0.5*np.cos(2*np.pi*t/4.0*2)); ph=2*np.pi*np.cumsum(f)/R; ph*=np.round(ph[-1]/(2*np.pi))*2*np.pi/ph[-1]; w('siren',np.tanh(1.6*np.sin(ph)+.35*np.sin(2*ph)),.7)
t=T(.42); n=rs.randn(len(t)); w('door',lp(n,900)*np.exp(-t*26)*3+np.sin(2*np.pi*78*t)*np.exp(-t*18)*.8+np.roll(bp(n,1200,4000)*np.exp(-t*60),int(.03*R))*2)
t=T(.30); w('chirp',np.sin(2*np.pi*1900*t)*((t<.08)|((t>.14)&(t<.23)))*np.minimum(1,(np.minimum(np.mod(t,.14),.09-np.minimum(np.mod(t,.14),.09)).clip(0)*300)),.6)
t=T(1.6); w('alarm',np.tanh(2*np.sin(2*np.pi*(700+500*(np.mod(t,.4)<.2))*t))*(1-np.exp(-(1.6-t)*30)),.6)
t=T(.35); n=rs.randn(len(t)); w('thud',np.sin(2*np.pi*(95-90*t)*t)*np.exp(-t*14)+lp(n,500)*np.exp(-t*30)*2)
t=T(4.0); n=rs.randn(len(t)); x=bp(n,700,7000)*.5
for _ in range(900):
    i=rs.randint(0,len(t)-400); d=np.arange(300)/R; x[i:i+300]+=np.sin(2*np.pi*rs.uniform(900,3500)*d)*np.exp(-d*260)*rs.uniform(.1,.7)
w('rain',x,.6)
X=np.fft.rfft(rs.randn(len(t))); f=np.fft.rfftfreq(len(t),1/R); w('wind',np.fft.irfft(X*np.exp(-((f-320)/330)**2),len(t))*(1+.35*np.sin(2*np.pi*t/4*3)),.6)
t=T(2.4); w('ring',(np.sin(2*np.pi*880*t)+np.sin(2*np.pi*1108*t))*((np.mod(t,1.2)<.18)|((np.mod(t,1.2)>.26)&(np.mod(t,1.2)<.44))),.4)
