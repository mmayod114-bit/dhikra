import numpy as np, subprocess, glob, wave
from playwright.sync_api import sync_playwright
import os
vo=os.environ['VOICE']   # path to the voice mp3 (set by the caller)
subprocess.run(['ffmpeg','-v','error','-y','-i',vo,'-ac','1','-ar','16000','e.wav'])
w=wave.open('e.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
f=160;n=len(x)//f;e=20*np.log10(np.sqrt((x[:n*f].reshape(n,f)**2).mean(1))+1);v=e>e.max()-26
vi=np.where(v)[0];a0,a1=vi[0]/100,vi[-1]/100   # first/last voiced time (s)
print('voice',a0,a1)
def m(t):
    T=[0.67,6.315,6.605,9.195,9.345,11.66,11.97,14.305,14.545,16.715,17.65,18.605]
    A=[a0,5.36,5.56,7.96,8.21,10.48,10.73,13.01,13.19,15.22,16.70,17.43]
    return float(np.interp(t,T,A))
ic={}

ic['tree']='<path d="M100 186 V100" stroke="#8a5a2b" stroke-width="16" stroke-linecap="round"/><circle cx="100" cy="66" r="48" fill="#3fbf7f"/><circle cx="62" cy="92" r="30" fill="#2fae6e"/><circle cx="140" cy="92" r="30" fill="#2fae6e"/><path d="M60 188 H140" stroke="#8a5a2b" stroke-width="10" stroke-linecap="round"/><path d="M100 150 L74 118 M100 140 L128 112" stroke="#8a5a2b" stroke-width="8" stroke-linecap="round"/>'
ic['signpost']='<rect x="92" y="20" width="16" height="168" rx="4" fill="#c9965a"/><path d="M104 36 H170 L186 54 L170 72 H104Z" fill="#FFD21F" stroke="#fff" stroke-width="4" stroke-linejoin="round"/><path d="M96 90 H30 L14 108 L30 126 H96Z" fill="#7fd1c7" stroke="#fff" stroke-width="4" stroke-linejoin="round"/>'
ic['hourglass']='<path d="M50 20 H150 M50 184 H150" stroke="#c9965a" stroke-width="12" stroke-linecap="round"/><path d="M58 24 H142 Q142 84 100 102 Q58 84 58 24Z M58 180 H142 Q142 120 100 102 Q58 120 58 180Z" fill="#fff" stroke="#fff" stroke-width="4" opacity=".3"/><path d="M70 40 H130 Q124 70 100 84 Q76 70 70 40Z" fill="#FFD21F"/><path d="M84 176 Q100 140 116 176Z" fill="#FFD21F"/><path d="M100 90 V150" stroke="#FFD21F" stroke-width="4"/>'
ic['speech']='<path d="M26 40H174Q186 40 186 52V118Q186 130 174 130H106L66 168V130H26Q14 130 14 118V52Q14 40 26 40Z" fill="#eaf6ff"/><path d="M50 72H150M50 98H120" stroke="#2a1d18" stroke-width="9" stroke-linecap="round"/>'
ic['speech']='<path d="M24 36H156Q176 36 176 56V116Q176 136 156 136H92L52 174V136H44Q24 136 24 116V56Q24 36 24 36Z" fill="#D93A1F"/><g fill="#fff"><circle cx="70" cy="86" r="9"/><circle cx="100" cy="86" r="9"/><circle cx="130" cy="86" r="9"/></g><g stroke="#17171C" stroke-width="9" fill="none" stroke-linecap="round"><path d="M170 150Q190 170 170 190"/></g>'
ic['hourglass']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><path d="M50 24H150M50 176H150"/><path d="M60 28C60 90 140 90 140 28"/><path d="M60 172C60 110 140 110 140 172"/><path d="M70 168C74 132 126 132 130 168Z" fill="#FFB347" stroke="none"/></g>'
ic['letter']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><rect x="24" y="50" width="152" height="104" rx="10"/><path d="M24 58L100 114L176 58"/><circle cx="100" cy="114" r="14" fill="#FFB347" stroke="none"/></g>'
ic['sitter']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><circle cx="84" cy="66" r="22"/><path d="M58 178C52 118 66 92 98 94C128 96 138 124 134 178"/><path d="M30 182H170"/><path d="M150 40L142 62M168 52L160 74" stroke="#FFB347" stroke-width="7"/></g>'
ic['noheart']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><circle cx="100" cy="100" r="82"/><path d="M100 140C70 118 66 90 84 84C92 82 100 90 100 94C100 90 108 82 116 84C134 90 130 118 100 140Z" fill="#FFB347" fill-opacity=".4"/><path d="M44 44L156 156" stroke="#FFB347" stroke-width="12"/></g>'
ic['rainperson']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><path d="M52 82C26 82 22 46 50 42C54 18 96 10 112 36C140 26 164 54 146 80C150 84 144 82 136 82Z"/><path d="M62 98L54 120M98 98L90 122M134 98L126 120" stroke="#FFB347" stroke-width="8"/><circle cx="100" cy="142" r="14"/><path d="M76 192Q76 160 100 160Q124 160 124 192"/></g>'
ic['signpost']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><path d="M100 28V192"/><path d="M100 48H160L178 64L160 80H100Z" fill="#FFB347" fill-opacity=".5"/><path d="M100 100H40L22 116L40 132H100Z" fill="#FFB347" fill-opacity=".5"/></g>'
ic['speech']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><path d="M24 40H176V130H96L58 168V130H24Z"/><circle cx="66" cy="86" r="8" fill="#FFB347" stroke="none"/><circle cx="100" cy="86" r="8" fill="#FFB347" stroke="none"/><circle cx="134" cy="86" r="8" fill="#FFB347" stroke="none"/></g>'
ic['tree']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><path d="M100 192V116"/><path d="M100 126C40 126 30 64 76 54C84 22 124 22 130 54C176 62 164 126 100 126Z" fill="#FFB347" fill-opacity=".35"/><path d="M100 160L70 138M100 150L132 132"/><path d="M40 192H160"/></g>'
ic['sun_s']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><circle cx="100" cy="100" r="34" fill="#FFB347" fill-opacity=".7"/><path d="M100 26V44M100 156V174M26 100H44M156 100H174M48 48L60 60M140 140L152 152M152 48L140 60M60 140L48 152"/></g>'
ic['door_light']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><path d="M56 190V70Q56 28 100 28Q144 28 144 70V190Z"/><path d="M72 190V82Q72 54 100 54Q128 54 128 82V190Z" fill="#FFB347" fill-opacity=".55" stroke="none"/><path d="M20 190H180"/></g>'
ic['heart_s']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><path d="M100 174C26 126 24 60 68 50C88 46 100 62 100 70C100 62 112 46 132 50C176 60 174 126 100 174Z" fill="#FFB347" fill-opacity=".4"/></g>'
ic['sprout_s']='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"><path d="M100 184V100"/><path d="M100 110C60 112 46 84 56 62C84 60 100 82 100 110Z" fill="#FFB347" fill-opacity=".5"/><path d="M100 96C130 92 148 70 144 48C116 46 100 68 100 96Z" fill="#FFB347" fill-opacity=".5"/><path d="M50 186H150"/></g>'
P=[
(0.67,1.81,[["لَا",0,100],["تَتَمَنَّى الْمَوْتَ",1,112]],'hourglass'),
(2.13,3.54,[["النَّبِيُّ",1,190],["عَلَيْهِ الصَّلَاةُ وَالسَّلَامُ",0,80]],None),
(3.54,4.855,[["جَاءَ بِحَدِيثٍ",1,120],["يُخَاطِبُ",0,110]],'letter'),
(4.855,6.315,[["كُلَّ شَخْصٍ",0,100],["يَتَمَنَّى الْمَوْتَ",1,120],["وَقَالَ:",0,70]],'sitter'),
(6.605,8.15,[["«لَا يَتَمَنَّيَنَّ",1,120],["أَحَدُكُمُ الْمَوْتَ",0,110]],'noheart'),
(8.15,9.195,[["لِضُرٍّ",1,170],["نَزَلَ بِهِ،",0,100]],'rainperson'),
(9.345,10.42,[["فَإِنْ كَانَ",0,110],["لَا بُدَّ",1,170]],'signpost'),
(10.42,11.66,[["مُتَمَنِّيًا الْمَوْتَ",0,100],["فَلْيَقُلْ:",1,170]],'speech'),
(11.97,12.98,[["اللَّهُمَّ",0,120,1],["أَحْيِنِي",1,190,1]],'tree',[('sun_s',830,330,170,0.2,'pop')]),
(12.98,14.305,[["مَا كَانَتِ الْحَيَاةُ",0,100,1],["خَيْرًا لِي،",1,170,1]],'heart_s'),
(14.545,15.545,[["وَتَوَفَّنِي",1,170,1],["إِذَا",0,110,1]],'door_light'),
(15.545,16.715,[["كَانَتِ الْوَفَاةُ",0,100,1],["خَيْرًا لِي»",1,170,1]],'sprout_s'),
(16.715,17.65,[],'hourglass'),
(17.65,18.605,[["وَاللَّهُ",0,140],["الْمُسْتَعَانُ",1,170]],None),
]
END=[["«لَا يَتَمَنَّيَنَّ أَحَدُكُمُ الْمَوْتَ لِضُرٍّ أَصَابَهُ،",1,54,2],["فَإِنْ كَانَ لَا بُدَّ فَاعِلًا فَلْيَقُلْ:",0,54,2],["اللَّهُمَّ أَحْيِنِي مَا كَانَتِ الْحَيَاةُ خَيْرًا لِي،",1,54,2],["وَتَوَفَّنِي إِذَا كَانَتِ الْوَفَاةُ خَيْرًا لِي»",1,54,2],["رَوَاهُ الْبُخَارِيُّ (٥٦٧١)",0,52,2],["ذِكْرَى",0,52,2]]
FX=['pop','rustle','swish','drop','thud','drop','tick','click','pop','swish','rustle','pop','drop','click','pop']

def _dips():
    from scipy.signal import find_peaks
    ee=20*np.log10(np.convolve(np.sqrt((x[:len(x)//160*160].reshape(-1,160)**2).mean(1)),np.ones(3)/3,'same')+1)
    p,pr=find_peaks(-ee,prominence=6,width=(5,None),rel_height=.5)
    return [(i*.01,wd*.01) for i,wd in zip(p,pr['widths']) if ee[i]<66]
DP_=_dips()
A=[(0,0.08),(4.99,4.94),(5.80,5.78),(8.30,8.34),(8.49,9.10)]
def m0(t):
    if t<=8.49: return float(np.interp(t,[a for a,b in A],[b for a,b in A]))
    return t+0.60+0.0095*(t-8.49)
print([round(m(c[0]),2) for c in P])
def m_old(t):
    v=m0(t)
    if t<=0.01 or t>=40.3 or 38.5<t<38.7: return v
    c=[(abs(d0+w0/2-v),d0+w0/2) for d0,w0 in DP_ if abs(d0+w0/2-v)<0.22]
    return min(c)[1]+0.02 if c else v
def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    calm=any(len(z)>3 and z[3] in (1,2) for z in l)
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        if calm:
            col='#FFD36B' if y else '#fff'; sh='0 0 34px rgba(255,170,70,.65),0 4px 0 rgba(0,0,0,.45)'
        else:
            col='#7A1500' if y else '#1B1410'; sh='0 2px 0 rgba(255,235,200,.45)'
        t+=f'<div style="font-size:{sz}px;color:{col};text-shadow:{sh};line-height:1.2">{tt}</div>'
    if calm: inner=f'<div style="padding:20px 40px">{t}</div>'
    else: inner=f'<div style="width:1260px;padding:46px 120px;background:linear-gradient(100deg,#FFB347,#FF8F3A);box-shadow:0 22px 0 rgba(0,0,0,.30);transform:rotate(-5deg)">{t}</div>'
    if ik:
        txt=f'<div style="{vi}position:absolute;left:-90px;top:760px;width:1260px;height:1000px;display:flex;flex-direction:column;justify-content:center;align-items:center">{inner}</div>'
        ico=f'<div style="{vt}position:absolute;left:260px;top:170px;width:560px;height:560px"><svg viewBox="0 0 200 200" width="560" height="560" style="filter:drop-shadow(0 0 24px rgba(255,170,70,.35))">{ic[ik]}</svg></div>'
    else:
        txt=f'<div style="{vi}position:absolute;left:-90px;top:0;width:1260px;height:1920px;display:flex;flex-direction:column;justify-content:center;align-items:center">{inner}</div>';ico=''
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
def build(P,t0,t1,END,out):
    cards=[list(c) for c in P]
    tm=[]
    for i,c in enumerate(cards):
        a=max(m(c[0])-t0,0.0) if i else 0.0
        b=(m(cards[i+1][0])-t0) if i+1<len(cards) else (t1-t0)
        if i+1<len(cards) and cards[i+1][0]-c[1]>0.4: b=m(c[1])-t0+0.25
        tm.append((a,b))
    D=t1-t0; T=D+0.5+3.5; tm[-1]=(tm[-1][0],D+0.3); tm.append((D+0.3,T))
    cards.append((0,0,END,None))
    layers=[];XL=[]
    with sync_playwright() as p:
        b_=p.chromium.launch();pg=b_.new_page(viewport={'width':1080,'height':1920})
        for i,c in enumerate(cards):
            pg.set_content(H(c[2],c[3],'text'));pg.screenshot(path=f'c/t{i}.png',omit_background=True)
            layers.append((f'c/t{i}.png',tm[i][0],tm[i][1],'t',i))
            if c[3]:
                pg.set_content(H(c[2],c[3],'icon'));pg.screenshot(path=f'c/k{i}.png',omit_background=True)
                layers.append((f'c/k{i}.png',tm[i][0],tm[i][1],'k',i))
            for (xk,cx,cy,sz,dl,fxn) in (c[4] if len(c)>4 else []):
                dl=min(dl,max(0.0,(tm[i][1]-tm[i][0])*0.3))
                pgx=b_.new_page(viewport={'width':sz,'height':sz})
                pgx.set_content(f'<body style="margin:0;width:{sz}px;height:{sz}px;background:transparent"><svg viewBox="0 0 200 200" width="{sz}" height="{sz}" style="filter:drop-shadow(8px 10px 0 rgba(0,0,0,.27))">{ic[xk]}</svg></body>');pgx.screenshot(path=f'c/x{len(XL)}.png',omit_background=True);pgx.close()
                XL.append((cx,cy,sz,fxn,tm[i][0]+dl));layers.append((f'c/x{len(XL)-1}.png',tm[i][0]+dl,tm[i][1],'x',len(XL)-1))
        b_.close()
    L=len(layers)
    pi_=[i for i,c in enumerate(cards) if any(len(z)>3 and z[3]==1 for z in c[2])]
    if pi_: pa=tm[pi_[0]][0]-0.2; pb=tm[pi_[-1]][1]+0.05
    ins=["-loop","1","-framerate","60","-t",str(T),"-i","c/bg42.png"]
    fc=[f"[0:v]scale=w='trunc(1296*(1.05+0.20*pow(max(0,1-t/{T}),2))/2)*2':h='trunc(2304*(1.05+0.20*pow(max(0,1-t/{T}),2))/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2+30*sin(t/3)':y='(ih-1920)/2+40*cos(t/4)',hue=h='-2+4*t/{T}'[bg]"]
    for j,(png,a,bb,kd,i) in enumerate(layers): ins+=["-loop","1","-framerate","60","-t",f"{bb-a:.3f}","-i",png]
    for j,(png,a,bb,kd,i) in enumerate(layers): fc.append(f"[{j+1}:v]format=rgba,fade=t=in:st=0:d=0.18:alpha=1,fade=t=out:st={bb-a-0.22:.3f}:d=0.22:alpha=1,setpts=PTS+{a:.3f}/TB[k{j}]")
    ins+=["-loop","1","-framerate","60","-t",str(T),"-i","c/wm.png","-ss",f"{t0:.3f}","-t",f"{D:.3f}","-i",vo]
    for i_ in range(len(tm)): ins+=["-i",f"fx/{FX[i_]}.wav"]
    base=L+3+len(tm)
    for k_ in range(1,len(tm),3): ins+=["-f","lavfi","-t","0.8","-i","color=c=0x0f0c10:s=1080x1920:r=60"]
    nS=len(range(1,len(tm),3))
    for nm in ('dust1','dust2','ring','vig'): ins+=["-loop","1","-framerate","60","-t",str(T),"-i",f"c/{nm}.png"]
    ins+=["-f","lavfi","-t",str(T),"-i","anoisesrc=color=brown:amplitude=0.5:sample_rate=44100"]
    for q_ in XL: ins+=["-i",f"fx/{q_[3]}.wav"]
    if pi_: ins+=["-loop","1","-framerate","60","-t",f"{pb-pa:.3f}","-i","c/warm.png"]
    I1,I2,I3,I4,IA=[base+nS+q for q in range(5)]
    fc.append(f"[{I3}:v]format=rgba[rg]");fc.append(f"[bg][rg]overlay=x='150+70*sin(t/3)':y='360+90*cos(t/4)':eof_action=pass[b1]")
    fc.append(f"[{I2}:v]format=rgba[d2]");fc.append(f"[b1][d2]overlay=x='-mod(t*4,1080)':y='-mod(t*20,960)':eof_action=pass[b2]")
    fc.append(f"[{I1}:v]format=rgba[d1]");fc.append(f"[b2][d1]overlay=x='mod(t*40,1080)-1080':y='-mod(t*4,960)':eof_action=pass[b3]")
    last="b3"
    if pi_:
        IP=IA+1+len(XL)
        fc.append(f"[{IP}:v]format=rgba,fade=t=in:st=0:d=0.45:alpha=1,fade=t=out:st={pb-pa-0.35:.3f}:d=0.35:alpha=1,setpts=PTS+{pa:.3f}/TB[pp]")
        fc.append(f"[{last}][pp]overlay=x=0:y='160*pow(max(0,1-(t-{pa:.3f})/0.5),3)':eof_action=pass[b4]");last="b4"
    for j,(png,a,bb,kd,i) in enumerate(layers):
        a_s=a+(0.09 if kd=='k' else 0.0)
        U=f"min(1,max(0,(t-{a_s:.3f})/0.45))"; E=f"pow(1-{U},3)"
        pre=""
        if kd=='x':
            cx,cy,sz,fxn,_a=XL[i];xo=f"min(1,max(0,(t-{a:.3f})/0.4))";xe=f"pow(1-{xo},3)"
            fc.append(f"[k{j}]scale=w='trunc(iw*(0.25+0.75*(1-{xe})+0.2*sin(3.14159*{xo}))/2)*2':h='trunc(ih*(0.25+0.75*(1-{xe})+0.2*sin(3.14159*{xo}))/2)*2':eval=frame[s{j}]")
            fc.append(f"[{last}][s{j}]overlay=x='{cx}-w/2':y='{cy}-h/2+7*sin(4*t+{i})+90*pow(max(0,(t-{bb-0.26:.3f})/0.26),2)':eof_action=pass[o{j}]");last=f"o{j}"
            continue
        if kd=='t':
            d=(4*i+2)%5
            if d==0: xy=f"x='280*{E}':y='0'"
            elif d==1: xy=f"x='0':y='-220*{E}'"
            elif d==2:
                pre=f"scale=w='trunc(iw*(0.72+0.28*(1-{E})+0.1*sin(3.14159*{U}))/2)*2':h='trunc(ih*(0.72+0.28*(1-{E})+0.1*sin(3.14159*{U}))/2)*2':eval=frame,"
                xy="x='(W-w)/2':y='(H-h)/2'"
            elif d==4:
                pre=f"scale=w='trunc(iw*(1.28-0.28*(1-{E}))/2)*2':h='trunc(ih*(1.28-0.28*(1-{E}))/2)*2':eval=frame,"
                xy="x='(W-w)/2':y='(H-h)/2'"
            else: xy=f"x='-280*{E}':y='0'"
        else:
            d=(i+1)%3
            if d==0: xy=f"x='0':y='-320*{E}*cos(9*{U})+10*sin(4*t)*{U}'"
            elif d==1: xy=f"x='{(-1 if i%2 else 1)*320}*{E}':y='10*sin(4*t)*{U}'"
            else:
                pre=f"scale=w='trunc(iw*(0.5+0.5*(1-{E})+0.18*sin(3.14159*{U}))/2)*2':h='trunc(ih*(0.5+0.5*(1-{E})+0.18*sin(3.14159*{U}))/2)*2':eval=frame,"
                xy="x='(W-w)/2':y='(H-h)/2+8*sin(4*t)'"
        EX=f"90*pow(max(0,(t-{bb-0.26:.3f})/0.26),2)"
        i0=xy.index("y='")+3; xy=xy[:i0]+"("+xy[i0:-1]+")+"+EX+"'"
        if pre:
            fc.append(f"[k{j}]{pre.rstrip(',')}[s{j}]");src=f"s{j}"
        else: src=f"k{j}"
        fc.append(f"[{last}][{src}]overlay={xy}:eof_action=pass[o{j}]");last=f"o{j}"
    for j_,k_ in enumerate(range(1,len(tm),3)):
        a_=max(tm[k_][0]-0.35,0.0); iA=base+j_
        op="(1-abs(1-2*min(1,T/0.7)))"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lt(abs(X-540)/540+abs(Y-960)/960,2.1*"+op+")'"
        fc.append(f"[{iA}:v]format=rgba,{ge},setpts=PTS+{a_:.3f}/TB[cl{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x=0:y=0:eof_action=pass[st{k_}]");last=f"st{k_}"
    fc.append(f"[{last}][{I4}:v]overlay=x=0:y=0:eof_action=pass[vg]");fc.append(f"[vg][{L+1}:v]overlay[v]")
    N=len(tm)
    fc.append(f"[{L+2}:a]loudnorm=I=-14:TP=-1.5,apad=whole_dur={T}[va]")
    for i,(a,bb) in enumerate(tm): fc.append(f"[{L+3+i}:a]adelay={int(max(a-0.05,0)*1000)}:all=1[wd{i}]")
    fc.append(f"[{IA}:a]volume='(pow(max(0,sin(6.9*t)),24)+0.6*pow(max(0,sin(6.9*(t-0.3))),24))':eval=frame,lowpass=f=150,volume=0.6,afade=t=in:d=1.2,afade=t=out:st={T-1.8:.2f}:d=1.8[am]")
    for q,(cx,cy,sz,fxn,xa) in enumerate(XL): fc.append(f"[{IA+1+q}:a]adelay={int(max(xa-0.03,0)*1000)}:all=1,volume=0.7[xd{q}]")
    fc.append("[va][am]"+"".join(f"[wd{i}]" for i in range(N))+"".join(f"[xd{q}]" for q in range(len(XL)))+f"amix=inputs={N+2+len(XL)}:normalize=0,alimiter=limit=0.9[a]")
    r=subprocess.run(["ffmpeg","-v","error","-y"]+ins+["-filter_complex",";".join(fc),"-map","[v]","-map","[a]","-c:v","libx264","-pix_fmt","yuv420p","-crf","18","-r","60","-preset","fast","-c:a","aac","-b:a","192k","-t",str(T),out],capture_output=True,text=True);print(out,r.stderr[-600:])
build(P,0.0,a1+0.3,END,os.environ.get('OUT','out.mp4'))
