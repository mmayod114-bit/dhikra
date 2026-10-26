exec(open('fxlib.py').read().split("save('whoosh_up'")[0])
r2=np.random.default_rng(63)
def nzz(d): return r2.standard_normal(int(SR*d))
def tone(f,d,r,drop=0.0):
    t=np.arange(n(d))/SR; return np.sin(2*np.pi*(f*(1-drop*t/d))*t)*np.exp(-t/r)
def tail(d,lo,hi,r): return bp(nzz(d),lo,hi)*np.exp(-np.arange(n(d))/SR/r)
P=0.5
# impact hits (sub + body + crack), 3 sizes
for k,(f,r,d) in enumerate([(70,0.22,0.9),(55,0.35,1.3),(90,0.15,0.7)]):
    x=tone(f,d,r,0.55)*1.0+0.5*tone(f*2.1,d,r*0.4,0.4)+0.35*hp(nzz(d),2500)*np.exp(-np.arange(n(d))/SR/0.03)+0.3*tail(d,120,900,r*1.3)
    save(f'hit{k+1}',x,P)
# boom with long tail (end sting)
d=2.6;x=tone(48,d,0.7,0.5)+0.5*tail(d,60,500,0.9)+0.25*hp(nzz(d),3000)*np.exp(-np.arange(n(d))/SR/0.05);save('sting',x,P)
# risers
for k,(d,f0,f1) in enumerate([(1.2,200,6000),(0.8,400,8000),(1.8,120,3000)]):
    x=sweep(d,f0,f1,0.6)*np.linspace(0.05,1,n(d))**2;x[-n(0.04):]*=0;save(f'riser{k+1}',x,0.35)
# reverse swell into hit
d=0.9;rv=(tail(d,200,6000,0.35)[::-1]);save('revswell',rv,0.35)
# fast whooshes
for k,(d,a,b) in enumerate([(0.28,600,5000),(0.35,3000,500),(0.22,1500,9000)]):
    save(f'zip{k+1}',sweep(d,a,b,0.7)*sin_env(d),0.4)
# glitch stutter: gated noise bursts
x=np.zeros(n(0.35))
for i,t0 in enumerate([0,0.04,0.08,0.15,0.17,0.26]):
    b=bp(nzz(0.03),800*(1+i%3),6000)*np.hanning(n(0.03));x[n(t0):n(t0)+n(0.03)]+=b
save('glitch',x,0.4)
x=np.zeros(n(0.4))
for t0 in np.arange(0,0.36,0.03):
    f=r2.integers(600,5000);b=np.sign(np.sin(2*np.pi*f*np.arange(n(0.012))/SR))*0.3*np.hanning(n(0.012));x[n(t0):n(t0)+len(b)]+=b
save('digi',x,0.3)
# air tick / shimmer (noise, non-musical)
save('airtick',hp(nzz(0.25),5000)*env(n(0.25),0.002,0.05),0.35)
save('shimmer',hp(nzz(0.9),4000)*env(n(0.9),0.05,0.3)*(1+0.5*np.sin(2*np.pi*14*np.arange(n(0.9))/SR)),0.3)
# camera click / snap
x=hp(nzz(0.06),1800)*env(n(0.06),0.001,0.012)+0.7*np.roll(hp(nzz(0.06),900)*env(n(0.06),0.001,0.02),n(0.025));save('snap',x,0.45)
# bass drop
d=1.0;save('bassdrop',tone(110,d,0.5,0.8)+0.3*tail(d,40,200,0.4),0.5)
# rumble
d=1.5;save('rumble',lp(nzz(d),180)*np.sin(np.pi*np.arange(n(d))/n(d)),0.45)
# cloth snap
save('clothsnap',(bp(nzz(0.25),300,3000)*env(n(0.25),0.003,0.06)),0.4)
# typing burst
x=np.zeros(n(0.7))
for t0 in np.cumsum(r2.uniform(0.03,0.07,10)):
    if t0<0.65:b=bp(nzz(0.02),1500,6000)*env(n(0.02),0.001,0.006);x[n(t0):n(t0)+len(b)]+=b
save('typeburst',x,0.3)
# swoosh+hit combo
x=place([(0,sweep(0.3,500,5000,0.7)*sin_env(0.3)*0.8),(0.28,tone(75,0.8,0.2,0.5)+0.4*np.pad(hp(nzz(0.3),2500)*env(n(0.3),0.001,0.03),(0,n(0.8)-n(0.3))))],1.1);save('whoosh_hit',x,P)
# heartbeat-like double thump (non-musical)
x=place([(0,tone(60,0.3,0.08,0.4)),(0.18,tone(55,0.3,0.1,0.4)*0.8)],0.6);save('thump2',x,0.45)
# water-drop style pluck replaced by wood knock (non-musical)
save('woodknock',bp(nzz(0.2),300,1500)*env(n(0.2),0.001,0.035)+0.5*tone(220,0.2,0.04),0.45)
# deep whoosh (slow)
d=1.0;save('deepwhoosh',sweep(d,80,1200,0.8)*sin_env(d),0.45)
print('done')
