exec(open('fxlib2.py').read().split("# impact hits")[0])
r3=np.random.default_rng(99)
def z(d): return r3.standard_normal(int(SR*d))
def imp(x,at): 
    o=np.zeros(n(0.4)); o[n(at):n(at)+len(x)]+=x[:max(0,n(0.4)-n(at))]; return o
def clk(f,d=0.03,r=0.006,lo=None):
    return bp(z(d),f*0.6,f*1.6)*env(n(d),0.0005,r)
# mouse clicks: down + up
for k,f in enumerate([2200,3200]):
    x=imp(clk(f,0.025,0.005),0)+imp(0.6*clk(f*0.7,0.02,0.004),0.07)+imp(0.5*tone(180,0.05,0.01),0.0)[:n(0.4)]
    save(f'mouse{k+1}',x,0.5)
# keyboard: mechanical clack, soft key, space bar, enter
save('keyclack',imp(clk(3500,0.02,0.004),0)+imp(0.7*clk(1500,0.04,0.012),0.012)+0.5*imp(tone(140,0.06,0.015),0),0.5)
save('keysoft',imp(clk(1800,0.03,0.01),0)+0.4*imp(tone(120,0.05,0.012),0),0.4)
save('keyspace',imp(clk(900,0.06,0.02),0)+imp(0.6*clk(2500,0.02,0.005),0.004)+0.6*imp(tone(95,0.1,0.03),0),0.55)
save('keyenter',imp(clk(1200,0.06,0.02),0)+imp(clk(3200,0.02,0.004),0.03)+0.5*imp(tone(110,0.1,0.03),0.0),0.55)
# keyboard burst (rapid typing)
x=np.zeros(n(0.4));t=0
for i in range(9):
    f=r3.choice([1800,2600,3400]);b=clk(f,0.02,0.005)+0.4*tone(130,0.04,0.01)[:n(0.02)].tolist().__len__()*0
    x[n(t):n(t)+n(0.02)]+=clk(f,0.02,0.005);t+=r3.uniform(0.025,0.05)
    if t>0.36:break
save('keyburst',x,0.5)
# switch / toggle
save('switch',imp(clk(2800,0.015,0.003),0)+imp(0.8*clk(1800,0.02,0.004),0.05),0.5)
# zipper
d=0.4;t=np.arange(n(d))/SR;zz=hp(z(d),3000)*(0.5+0.5*np.sign(np.sin(2*np.pi*70*t)))*np.sin(np.pi*t/d);save('zipper',zz,0.35)
# paper tear
d=0.45;save('tear',bp(z(d),800,7000)*(0.4+0.6*np.abs(np.sin(2*np.pi*23*np.arange(n(d))/SR+np.cumsum(r3.standard_normal(n(d)))*0.002)))*np.sin(np.pi*np.arange(n(d))/n(d))**0.6,0.4)
# coin clink (metal ping, short)
t=np.arange(n(0.35))/SR;ping=sum(np.sin(2*np.pi*f*t)*np.exp(-t/0.06) for f in (3100,4700,6300))*0.3+hp(z(0.35),5000)*np.exp(-t/0.01);save('coin',ping,0.4)
# bubble pop
save('bubblepop',tone(900,0.08,0.015,-1.5)+0.4*hp(z(0.08),3000)*env(n(0.08),0.0005,0.01),0.45)
# slap / whack
save('slap',hp(z(0.15),700)*env(n(0.15),0.001,0.025)+0.8*tone(160,0.15,0.03,0.4),0.55)
save('whack',tone(130,0.25,0.06,0.5)+0.7*bp(z(0.25),400,3000)*env(n(0.25),0.001,0.02),0.55)
# finger snap
save('fsnap',bp(z(0.12),1800,5000)*env(n(0.12),0.0008,0.012)+0.4*tone(250,0.12,0.015),0.5)
# hand clap
x=np.zeros(n(0.3))
for t0 in (0,0.011,0.024):x[n(t0):n(t0)+n(0.12)]+=bp(z(0.12),900,3500)*env(n(0.12),0.0005,0.03)
save('clap',x,0.55)
# card flip / page flick
save('cardflip',bp(z(0.18),2000,9000)*np.hanning(n(0.18))**0.5*(1+np.sin(2*np.pi*55*np.arange(n(0.18))/SR)),0.4)
# marker scribble
d=0.5;save('scribble',bp(z(d),1500,6000)*(0.5+0.5*np.sin(2*np.pi*11*np.arange(n(d))/SR+1))*np.hanning(n(d)),0.35)
# lock/latch heavy
save('lockclick',imp(clk(1500,0.03,0.008),0)+imp(clk(2600,0.02,0.005),0.09)+0.6*imp(tone(100,0.1,0.03),0.09),0.55)
# cork / bottle pop
save('cork',tone(420,0.1,0.02,-0.8)+0.5*bp(z(0.1),600,2500)*env(n(0.1),0.0005,0.02),0.5)
# balloon rub squeak (non-musical)
t=np.arange(n(0.3))/SR;save('squeak',bp(z(0.3),1800,2600)*np.sin(np.pi*t/0.3)*(1+0.4*np.sin(2*np.pi*40*t)),0.3)
# ratchet
x=np.zeros(n(0.4))
for t0 in np.arange(0,0.38,0.035):x+=imp(clk(2200,0.012,0.003),t0)[:n(0.4)]
save('ratchet',x,0.45)
# stone drop thud+crack
save('rockdrop',tone(65,0.5,0.12,0.4)+0.6*bp(z(0.5),200,1500)*env(n(0.5),0.001,0.05),0.6)
# pour/splash short
save('splash2',bp(z(0.5),500,6000)*env(n(0.5),0.02,0.12),0.4)
# fan/flutter whoosh
save('flutter',bp(z(0.45),600,4000)*(0.5+0.5*np.sin(2*np.pi*22*np.arange(n(0.45))/SR))*np.hanning(n(0.45)),0.4)
print('ok3')
