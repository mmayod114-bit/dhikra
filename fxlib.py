import numpy as np, wave
from scipy.signal import butter, sosfilt
SR=44100; rng=np.random.default_rng(7)
def nz(d): return rng.standard_normal(int(SR*d))
def bp(x,lo,hi): return sosfilt(butter(2,[lo,hi],'band',fs=SR,output='sos'),x)
def lp(x,f): return sosfilt(butter(2,f,'low',fs=SR,output='sos'),x)
def hp(x,f): return sosfilt(butter(2,f,'high',fs=SR,output='sos'),x)
def env(n,a,r): 
    t=np.arange(n)/SR; return np.minimum(t/a,1)*np.exp(-t/r)
def sweep(d,f0,f1,q=0.5):
    n=int(SR*d); x=nz(d); out=np.zeros(n); blk=512
    for i in range(0,n-blk,blk):
        f=f0*(f1/f0)**(i/n); out[i:i+blk]=bp(x[i:i+blk]*1.0,max(f*(1-q),40),min(f*(1+q),SR/2-100))
    return out
def thump(f,d,r,drop=0.5):
    t=np.arange(int(SR*d))/SR; return np.sin(2*np.pi*(f*(1-drop*t/d))*t)*np.exp(-t/r)
def place(parts,total):
    o=np.zeros(int(SR*total))
    for t0,x in parts:
        i=int(SR*t0); o[i:i+len(x)]+=x[:max(0,len(o)-i)]
    return o
def save(name,x,peak=0.17):
    x=x/(np.abs(x).max()+1e-9)*peak; n=len(x)
    x[:64]*=np.linspace(0,1,64); x[-int(SR*0.01):]*=np.linspace(1,0,int(SR*0.01))
    w=wave.open(f'fx/{name}.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype(np.int16).tobytes());w.close()
n=lambda d:int(SR*d)
sin_env=lambda d:np.sin(np.pi*np.arange(n(d))/n(d))
save('whoosh_up',sweep(0.55,250,3500)*sin_env(0.55))
save('whoosh_down',sweep(0.55,3500,250)*sin_env(0.55))
save('whip',hp(nz(0.2),1500)*env(n(0.2),0.004,0.04))
save('paper',place([(0,bp(nz(0.12),2500,7000)*env(n(0.12),0.003,0.03)),(0.11,bp(nz(0.15),1800,6500)*env(n(0.15),0.003,0.05))],0.3))
k=lambda:thump(190,0.12,0.03,0.3)*1+lp(nz(0.12),900)*env(n(0.12),0.002,0.015)
save('knock',place([(0,k()),(0.2,k()*0.9),(0.4,k()*0.8)],0.6))
st=lambda:lp(nz(0.16),500)*env(n(0.16),0.006,0.04)+thump(90,0.16,0.05)*0.6
save('steps',place([(i*0.34,st()*(0.9 if i%2 else 1)) for i in range(4)],1.5))
save('heartbeat',place([(0,thump(62,0.22,0.06)),(0.24,thump(55,0.22,0.07)*0.8),(0.95,thump(62,0.22,0.06)),(1.19,thump(55,0.22,0.07)*0.8)],1.5))
t_=np.arange(n(0.14))/SR
save('bubble',np.sin(2*np.pi*(350+2200*t_)*t_)*np.exp(-t_/0.04))
save('sand',hp(nz(0.9),2800)*np.minimum(np.arange(n(0.9))/n(0.9)*6,1)*(1-np.arange(n(0.9))/n(0.9)))
imp=np.zeros(n(0.9));idx=rng.integers(0,n(0.9),70);imp[idx]=rng.random(70)*np.exp(-idx/n(0.9)*2)
save('crackle',bp(np.convolve(imp,np.exp(-np.arange(200)/25.0),'same')+0.0*nz(0.9),800,6000))
save('gust',lp(nz(1.3),700)*np.sin(np.pi*np.arange(n(1.3))/n(1.3))**2)
save('thunder',lp(nz(1.6),160)*env(n(1.6),0.15,0.6)+thump(45,1.6,0.5,0.3)*0.6)
save('slide',sweep(0.28,600,2600,0.6)*sin_env(0.28))
save('cloth',lp(nz(0.35),1400)*sin_env(0.35)**2)
save('stamp',place([(0,thump(110,0.18,0.05,0.4)),(0.0,lp(nz(0.1),2500)*env(n(0.1),0.002,0.02)*0.5)],0.3))
c=lambda:hp(nz(0.04),2500)*env(n(0.04),0.001,0.008)
save('shutter',place([(0,c()),(0.09,c()*0.8)],0.2))
save('typing',place([(i*0.07+0.01*(i%3),c()*(0.6+0.4*((i*7)%5)/4)) for i in range(7)],0.6))
save('breath',bp(nz(0.8),500,2200)*np.sin(np.pi*np.arange(n(0.8))/n(0.8))**2)
save('boom',thump(48,0.8,0.25,0.4)+lp(nz(0.8),300)*env(n(0.8),0.003,0.18)*0.5)
save('pen',hp(nz(0.45),3000)*(0.5+0.5*np.sin(2*np.pi*9*np.arange(n(0.45))/SR))*sin_env(0.45))
save('splash',lp(nz(0.5),2400)*env(n(0.5),0.004,0.12))
save('rope',bp(nz(0.4),300,1400)*(0.6+0.4*np.sin(2*np.pi*18*np.arange(n(0.4))/SR))*sin_env(0.4))
save('seal',place([(0,thump(100,0.2,0.06,0.3)),(0.05,bp(nz(0.15),1500,5000)*env(n(0.15),0.003,0.04)*0.5)],0.3))
save('latch',place([(0,c()*1.0),(0.07,thump(140,0.1,0.02)*0.9)],0.25))
print('done')
