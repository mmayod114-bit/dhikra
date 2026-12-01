import numpy as np, wave
SR=44100
ICON_FX={'bulb':'click','exam':'pen','garden':'bubble','flame':'crackle','hourglass':'sand','walker':'steps','door':'latch','road':'gust',
 'bracelet':'knock','chain':'rope','crowd':'cloth','woman':'cloth','dress':'cloth','swap':'whip','flag':'thud','scroll':'paper','man':'steps','tie':'cloth',
 'youth':'pop','heavy':'boom','edge':'gust','gossip':'typing','person':'pop','megaphone':'whoosh_up','megaphone_x':'stamp','bolt':'thunder','heart_gold':'heartbeat',
 'shield':'seal','majlis':'cloth','return':'whoosh_up','no_repeat':'stamp','bubble_sorry':'bubble','hands_up':'breath','hands':'breath','heart':'heartbeat',
 'sun':'gust','warn':'knock','cloud':'thunder','coins':'click','hour':'tick','lungs':'breath'}
ENTER={0:['slide','cloth','paper','zip1','cardflip','flutter'],1:['drop','knock','thud','hit3','rockdrop','woodknock'],2:['pop','bubble','click','mouse1','bubblepop','fsnap'],3:['cloth','paper','rope','tear','clothsnap','zipper'],4:['whip','whoosh_down','slide','zip2','zip3','slap']}
KEY=['seal','knock','click','stamp','keyclack','keyenter','switch','lockclick','coin','snap','clap','whack']
_cache={}
BOOST={'hit1':1.8,'hit2':2.0,'hit3':1.6,'sting':2.0,'bassdrop':1.8,'whack':1.5,'rockdrop':1.6,'whoosh_hit':1.7,'thump2':1.3,'boom':1.5,'thud':1.4,'stamp':1.4,'riser1':1.3,'riser2':1.3,'riser3':1.3,'keyclack':0.9,'keysoft':0.7,'tick':0.8,'airtick':0.8}
def load(n):
    if n not in _cache:
        w=wave.open(f'fx/{n}.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(np.float32)/32768
        x=x/(np.abs(x).max()+1e-9)*0.2*BOOST.get(n,1.0);_cache[n]=x
    return _cache[n]
def plan(cards,tm,T,var,dfun,tr_idx,trn,end_fx='hit2',icon_map=None):
    im=dict(ICON_FX);im.update(icon_map or {})
    H=[];rng=np.random.default_rng(1000+var)
    n=len(cards);clean=var>=10
    for i,c in enumerate(cards):
        a,b=tm[i];ik=c[3];lines=c[2];dur=b-a
        last=(i==n-1)
        if last:
            H.append((max(a-0.05,0),end_fx,0.9));continue
        d=dfun(i)%5
        H.append((max(a-0.05,0),ENTER[d][(i*2+var)%len(ENTER[d])],0.9))
        if ik and dur>0.5:
            nm=im.get(ik.rstrip('!'))
            if nm: H.append((a+0.18,nm,0.55 if clean else 0.8))
        for (xk,cx,cy,sz,dl,fxn) in ([] if clean else (c[4] if len(c)>4 else [])):
            H.append((a+min(dl,max(0,dur*0.3))+0.03,im.get(xk,fxn),0.6))
        if (not clean) and dur>0.9 and any(len(z)>1 and z[1] for z in lines):
            H.append((a+0.40,KEY[(i*5+var)%len(KEY)],0.6))
    for k in tr_idx:
        if k<n: tl=trn.split('|');H.append((max(tm[k][0]-0.40,0),tl[k%len(tl)],0.55 if clean else 0.85))
    return H
def render(hits,T,out,seed=7,gain=4.0):
    N=int((T+1.5)*SR)+SR;m=np.zeros(N,np.float32);rng=np.random.default_rng(seed)
    for (t,nm,g) in hits:
        x=load(nm);sp=1+rng.uniform(-0.14,0.14)
        idx=np.arange(0,len(x)-1,sp);y=np.interp(idx,np.arange(len(x)),x)
        s0=int(max(t,0)*SR);e=min(N,s0+len(y))
        if e>s0: m[s0:e]+=y[:e-s0]*g
    m=np.tanh(m*gain*0.9)/np.tanh(gain*0.9)*0.95;m=m[:int((T+0.5)*SR)]
    w=wave.open(out,'wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((m*32767).astype(np.int16).tobytes());w.close()
ICON_FX.update({'moon':'breath','clock':'clocktick','bed':'cloth','key':'latch','book':'paper','eye':'shutter','lamp':'crackle','crown':'gavel','mountain':'thud','beads':'rope','minaret':'gust','anchor':'splash','heartm':'heartbeat','check':'stamp','drops':'drop','dropx':'drop','rug':'cloth'})
ICON_FX.update({'sunrise':'gust','one':'click','globe':'whoosh_up','mosque':'cloth','fortress':'thud'})
ICON_FX.update({'fork':'gust','palm':'rustle','fire':'crackle','waves':'swish','stairs':'steps','turnback':'whip','sun':'breath','heartret':'heartbeat','stones':'thud','slip':'slide','eraser':'pen','ribbon':'seal','mercy':'rain'})
ICON_FX.update({'pair':'pop','heart':'heartbeat','gift':'paper','padlock':'latch','exchange':'whip','umbrella':'rain','house':'knock','ripple':'splash','target':'stamp','chest':'latch'})
ICON_FX.update({'loop':'swish','cup':'gavel'})
ICON_FX.update({'bag':'cloth','case':'knock','down':'whoosh_down','thought':'bubble','earth':'whoosh_up','sofa':'cloth','bowl':'splash','blaze':'crackle','smoke':'breath','ask':'click','mat2':'cloth'})
ICON_FX.update({'hb':'pop','dominoes':'knock','sprout':'rustle','wave':'whoosh_up','trio':'pop','bridge':'thud','roof':'knock','paperl':'paper','heart2':'heartbeat','fwd':'swish','feather':'rustle','gem':'click','rise':'whoosh_up','ledger':'paper','cal':'tick'})
ICON_FX.update({'hb':'bubblepop','dominoes':'ratchet','sprout':'flutter','wave':'zip1','trio':'clap','bridge':'rockdrop','roof':'woodknock','paperl':'tear','heart2':'thump2','fwd':'zip2','feather':'flutter','gem':'coin','rise':'riser2','ledger':'cardflip','cal':'keyenter','mouse':'mouse1','keys':'keyburst'})
import glob as _g,os as _o
def _kn(p,bad=('Preview','Bell','bell','Tone','powerUp','pepSound','footstep','phaserUp','Music','music','bong','confirmation')):
    r=[_o.path.basename(f)[:-4] for f in sorted(_g.glob(f'fx/kn_{p}*.wav'))]
    return [n for n in r if not any(b in n for b in bad)]
_IMP=_kn('impact-sounds');_INT=_kn('interface-sounds')+_kn('ui-audio');_CAS=[];_DIG=_kn('digital-audio')+_kn('rpg-audio')
ENTER[1]+=_IMP;ENTER[2]+=_INT;ENTER[3]+=_CAS;ENTER[0]+=_DIG[::2];ENTER[4]+=_DIG[1::2]+_IMP[::3]
KEY+=_INT[::2]+_CAS[::3]+_IMP[::4]
ICON_FX.update({'bulb2':'click','likeheart':'mouse1','film':'switch','sprout2':'flutter','cloud2':'rumble','tick2':'keyenter','plane':'zip2','medal':'coin','swap2':'zipper','warn2':'hit3','down2':'rockdrop'})
ICON_FX.update({'drop2':'drop','loop2':'swish','gate':'latch','book2':'cardflip','rug2':'clothsnap'})
ICON_FX.update({'bricks':'rockdrop','dome3':'clothsnap','door2':'lockclick','waves2':'splash2','qbubble':'bubblepop','sun2':'flutter'})
ICON_FX.update({'n1':'keyenter','n2':'keyenter','n3':'keyenter','quad':'zipper','skyup':'whoosh_up','hg3':'sand','whale':'splash2','deepw':'swish','speech':'bubblepop','tick3':'stamp','moonc':'breath','sajda':'clothsnap','pinmemo':'tear','heart3':'thump2','globe3':'ratchet'})

# 2026-10-27 no-music guard: drop synth/tonal/ringing Kenney effects (spaceTrash, laser, glass, blips, metal rings) from every pool
_BADK=('digital-audio','glass','Glass','minimize','maximize','select','error','back_','close_','question','open_','impactMetal','impactTin','impactPlate','impactMining','metalPot','metalClick','handleCoins','creak','confirmation','drop_')
def _ok(n): return not (n.startswith('kn_') and any(b in n for b in _BADK))
for _d in list(ENTER): ENTER[_d]=[n for n in ENTER[_d] if _ok(n)]
KEY[:]=[n for n in KEY if _ok(n)]
ICON_FX.update({'pad':'mouse1','padx':'whack','noentry':'stamp','blocks':'rockdrop','screen':'switch','warn3':'knock','pixel':'tear','bolt':'whoosh_hit','links':'ratchet','ring1':'coin','net':'zipper','flame2':'crackle','spk':'whoosh_up','frame':'cardflip','gear':'ratchet','focus':'lockclick','play3':'switch','hg4':'sand','swap':'zip2','cycle':'swish','qmark':'bubblepop'})
ICON_FX.update({'rock':'thud','gift2':'paper','road2':'steps','rain':'rain','heartw':'thump2','near':'whoosh_up','sprout3':'flutter','stairs2':'steps','book3':'cardflip'})
ICON_FX.update({'scrollp':'paper','barsup':'riser2','cloudw':'swish','beads':'ratchet','n2b':'keyenter','n3b':'keyenter','envl':'cardflip','book4':'cardflip','tick4':'stamp'})
ICON_FX.update({'sunr':'flutter','sprt':'flutter','mic':'whoosh_up','gvl':'woodknock','q':'bubblepop','rug':'clothsnap','flag':'cloth','mosq':'woodknock','scrl':'paper','cup':'coin','bk':'cardflip','links':'ratchet','hand':'slap','up':'whoosh_up','heart':'thump2','walnut':'woodknock','check':'stamp','links2':'ratchet'})
