import numpy as np, wave
SR=44100
ICON_FX={'bulb':'click','exam':'pen','garden':'bubble','flame':'crackle','hourglass':'sand','walker':'steps','door':'latch','road':'gust',
 'bracelet':'knock','chain':'rope','crowd':'cloth','woman':'cloth','dress':'cloth','swap':'whip','flag':'thud','scroll':'paper','man':'steps','tie':'cloth',
 'youth':'pop','heavy':'boom','edge':'gust','gossip':'typing','person':'pop','megaphone':'whoosh_up','megaphone_x':'stamp','bolt':'thunder','heart_gold':'heartbeat',
 'shield':'seal','majlis':'cloth','return':'whoosh_up','no_repeat':'stamp','bubble_sorry':'bubble','hands_up':'breath','hands':'breath','heart':'heartbeat',
 'sun':'gust','warn':'knock','cloud':'thunder','coins':'click','hour':'tick','lungs':'breath'}
ENTER={0:['slide','cloth','paper'],1:['drop','knock','thud'],2:['pop','bubble','click'],3:['cloth','paper','rope'],4:['whip','whoosh_down','slide']}
KEY=['seal','knock','click','stamp']
_cache={}
def load(n):
    if n not in _cache:
        w=wave.open(f'fx/{n}.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(np.float32)/32768
        _cache[n]=x
    return _cache[n]
def plan(cards,tm,T,var,dfun,tr_idx,trn,end_fx='cascade',icon_map=None):
    im=dict(ICON_FX);im.update(icon_map or {})
    H=[];rng=np.random.default_rng(1000+var)
    n=len(cards)
    for i,c in enumerate(cards):
        a,b=tm[i];ik=c[3];lines=c[2];dur=b-a
        last=(i==n-1)
        if last:
            H.append((max(a-0.05,0),end_fx,0.9));continue
        d=dfun(i)%5
        H.append((max(a-0.05,0),ENTER[d][(i+var)%3],0.9))
        if ik and dur>0.5:
            nm=im.get(ik.rstrip('!'))
            if nm: H.append((a+0.18,nm,0.8))
        for (xk,cx,cy,sz,dl,fxn) in (c[4] if len(c)>4 else []):
            H.append((a+min(dl,max(0,dur*0.3))+0.03,im.get(xk,fxn),0.6))
        if dur>0.9 and any(len(z)>1 and z[1] for z in lines):
            H.append((a+0.40,KEY[(i+var)%len(KEY)],0.5))
    for k in tr_idx:
        if k<n: H.append((max(tm[k][0]-0.40,0),trn,0.75))
    return H
def render(hits,T,out,seed=7):
    N=int((T+1.5)*SR)+SR;m=np.zeros(N,np.float32);rng=np.random.default_rng(seed)
    for (t,nm,g) in hits:
        x=load(nm);sp=1+rng.uniform(-0.07,0.07)
        idx=np.arange(0,len(x)-1,sp);y=np.interp(idx,np.arange(len(x)),x)
        s0=int(max(t,0)*SR);e=min(N,s0+len(y))
        if e>s0: m[s0:e]+=y[:e-s0]*g
    m=np.clip(m,-0.98,0.98);m=m[:int((T+0.5)*SR)]
    w=wave.open(out,'wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((m*32767).astype(np.int16).tobytes());w.close()
ICON_FX.update({'moon':'breath','clock':'clocktick','bed':'cloth','key':'latch','book':'paper','eye':'shutter','lamp':'crackle','crown':'gavel','mountain':'thud','beads':'rope','minaret':'gust','anchor':'splash','heartm':'heartbeat','check':'stamp','drops':'drop','dropx':'drop','rug':'cloth'})
ICON_FX.update({'sunrise':'gust','one':'click','globe':'whoosh_up','mosque':'cloth','fortress':'thud'})
ICON_FX.update({'fork':'gust','palm':'rustle','fire':'crackle','waves':'swish','stairs':'steps','turnback':'whip','sun':'breath','heartret':'heartbeat','stones':'thud','slip':'slide','eraser':'pen','ribbon':'seal','mercy':'rain'})
ICON_FX.update({'pair':'pop','heart':'heartbeat','gift':'paper','padlock':'latch','exchange':'whip','umbrella':'rain','house':'knock','ripple':'splash','target':'stamp','chest':'latch'})
ICON_FX.update({'loop':'swish','cup':'gavel'})
ICON_FX.update({'bag':'cloth','case':'knock','down':'whoosh_down','thought':'bubble','earth':'whoosh_up','sofa':'cloth','bowl':'splash','blaze':'crackle','smoke':'breath','ask':'click','mat2':'cloth'})
