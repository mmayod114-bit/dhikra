import re,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
s=open('build49.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("d7777774*.mp3","0eabae87*.mp3");rep("'tawakkul.mp4'","'tamanni.mp4'");rep("c/bg41.png","c/bg42.png")
newH='''def H(l,ik,mode):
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
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("*(1.14-0.04*t/{T})/2)","*(1.05+0.20*pow(max(0,1-t/{T}),2))/2)",2)
rep("x='(iw-1080)/2+50*sin(t/2.2)'","x='(iw-1080)/2+30*sin(t/3)'")
rep("y='(ih-1920)/2+220-440*t/{T}'","y='(ih-1920)/2+40*cos(t/4)'")
rep("hue=h='-4+8*t/{T}'","hue=h='-2+4*t/{T}'")
rep("x='mod(t*18,1080)-1080':y='-mod(t*3,960)'","x='-mod(t*4,1080)':y='-mod(t*20,960)'")
rep("x='-mod(t*6,1080)':y='mod(t*70,960)-960'","x='mod(t*40,1080)-1080':y='-mod(t*4,960)'")
rep("d=(3*i+4)%5","d=(4*i+2)%5");rep("d=(2*i+2)%3","d=(i+1)%3")
rep('''for k_ in range(2,len(tm),3): ins+=["-f","lavfi","-t","0.8","-i","color=c=0x2b1055:s=1080x1920:r=60"]''','''for k_ in range(1,len(tm),3): ins+=["-f","lavfi","-t","0.8","-i","color=c=0x0f0c10:s=1080x1920:r=60"]''')
rep("nS=len(range(2,len(tm),3))","nS=len(range(1,len(tm),3))")
s=re.sub(r"    for j_,k_ in enumerate\(range\(2,len\(tm\),3\)\):\n.*?last=f\"st\{k_\}\"\n",lambda m:'''    for j_,k_ in enumerate(range(1,len(tm),3)):
        a_=max(tm[k_][0]-0.35,0.0); iA=base+j_
        op="(1-abs(1-2*min(1,T/0.7)))"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lt(abs(X-540)/540+abs(Y-960)/960,2.1*"+op+")'"
        fc.append(f"[{iA}:v]format=rgba,{ge},setpts=PTS+{a_:.3f}/TB[cl{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x=0:y=0:eof_action=pass[st{k_}]");last=f"st{k_}"
''',s,count=1,flags=re.S)
rep('"c/dawn.png"','"c/warm.png"')
rep("anoisesrc=color=pink:amplitude=0.5","anoisesrc=color=brown:amplitude=0.5")
rep("highpass=f=180,lowpass=f=900,tremolo=f=0.2:d=0.9,volume=0.07","volume='(pow(max(0,sin(6.9*t)),24)+0.6*pow(max(0,sin(6.9*(t-0.3))),24))':eval=frame,lowpass=f=150,volume=0.6")
# icons: sketch style
F='<defs><filter id="r" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs>'
AM='#FFB347'
def W(inner): return F+'<g filter="url(#r)" fill="none" stroke="#F6E9D2" stroke-width="9" stroke-linecap="round" stroke-linejoin="round">'+inner+'</g>'
S={}
S['hourglass']=W(f'<path d="M50 24H150M50 176H150"/><path d="M60 28C60 90 140 90 140 28"/><path d="M60 172C60 110 140 110 140 172"/><path d="M70 168C74 132 126 132 130 168Z" fill="{AM}" stroke="none"/>')
S['letter']=W(f'<rect x="24" y="50" width="152" height="104" rx="10"/><path d="M24 58L100 114L176 58"/><circle cx="100" cy="114" r="14" fill="{AM}" stroke="none"/>')
S['sitter']=W(f'<circle cx="84" cy="66" r="22"/><path d="M58 178C52 118 66 92 98 94C128 96 138 124 134 178"/><path d="M30 182H170"/><path d="M150 40L142 62M168 52L160 74" stroke="{AM}" stroke-width="7"/>')
S['noheart']=W(f'<circle cx="100" cy="100" r="82"/><path d="M100 140C70 118 66 90 84 84C92 82 100 90 100 94C100 90 108 82 116 84C134 90 130 118 100 140Z" fill="{AM}" fill-opacity=".4"/><path d="M44 44L156 156" stroke="{AM}" stroke-width="12"/>')
S['rainperson']=W(f'<path d="M52 82C26 82 22 46 50 42C54 18 96 10 112 36C140 26 164 54 146 80C150 84 144 82 136 82Z"/><path d="M62 98L54 120M98 98L90 122M134 98L126 120" stroke="{AM}" stroke-width="8"/><circle cx="100" cy="142" r="14"/><path d="M76 192Q76 160 100 160Q124 160 124 192"/>')
S['signpost']=W(f'<path d="M100 28V192"/><path d="M100 48H160L178 64L160 80H100Z" fill="{AM}" fill-opacity=".5"/><path d="M100 100H40L22 116L40 132H100Z" fill="{AM}" fill-opacity=".5"/>')
S['speech']=W(f'<path d="M24 40H176V130H96L58 168V130H24Z"/><circle cx="66" cy="86" r="8" fill="{AM}" stroke="none"/><circle cx="100" cy="86" r="8" fill="{AM}" stroke="none"/><circle cx="134" cy="86" r="8" fill="{AM}" stroke="none"/>')
S['tree']=W(f'<path d="M100 192V116"/><path d="M100 126C40 126 30 64 76 54C84 22 124 22 130 54C176 62 164 126 100 126Z" fill="{AM}" fill-opacity=".35"/><path d="M100 160L70 138M100 150L132 132"/><path d="M40 192H160"/>')
S['sun_s']=W(f'<circle cx="100" cy="100" r="34" fill="{AM}" fill-opacity=".7"/><path d="M100 26V44M100 156V174M26 100H44M156 100H174M48 48L60 60M140 140L152 152M152 48L140 60M60 140L48 152"/>')
S['door_light']=W(f'<path d="M56 190V70Q56 28 100 28Q144 28 144 70V190Z"/><path d="M72 190V82Q72 54 100 54Q128 54 128 82V190Z" fill="{AM}" fill-opacity=".55" stroke="none"/><path d="M20 190H180"/>')
S['heart_s']=W(f'<path d="M100 174C26 126 24 60 68 50C88 46 100 62 100 70C100 62 112 46 132 50C176 60 174 126 100 174Z" fill="{AM}" fill-opacity=".4"/>')
S['sprout_s']=W(f'<path d="M100 184V100"/><path d="M100 110C60 112 46 84 56 62C84 60 100 82 100 110Z" fill="{AM}" fill-opacity=".5"/><path d="M100 96C130 92 148 70 144 48C116 46 100 68 100 96Z" fill="{AM}" fill-opacity=".5"/><path d="M50 186H150"/>')
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.67,1.81,[["لَا",0,110],["تَتَمَنَّى الْمَوْتَ",1,150]],'hourglass'),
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
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0.67,6.315,6.605,9.195,9.345,11.66,11.97,14.305,14.545,16.715,17.65,18.605]
    A=[a0,5.36,5.56,7.96,8.21,10.48,10.73,13.01,13.19,15.22,16.70,17.43]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build50.py','w').write(s)
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_];t=(yy/H_)[...,None]
img=np.array([30,26,32])*(1-t)+np.array([10,9,13])*t
g=np.exp(-(((xx-648)/520.0)**2+((yy-1150)/620.0)**2))
img=img+g[...,None]*np.array([150,84,26])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg42.png')
rng=np.random.default_rng(50)
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
st1=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(60,170))) for _ in range(26)]
def d1(d_,ox,oy):
    for x,y,l in st1: d_.line([(x+ox,y+oy),(x+ox+l,y+oy)],fill=(255,225,190,70),width=2)
st2=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(50,110))) for _ in range(6)]
def d2(d_,ox,oy):
    for x,y,r in st2: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(255,170,70,22))
mk('c/dust1.png',d1,0.8);mk('c/dust2.png',d2,24)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/620.0)**2+((yy2-960)/760.0)**2)
a=np.zeros((1920,1080,4),np.uint8);gl=np.clip(1-r,0,1)
a[...,0]=255;a[...,1]=170;a[...,2]=70;a[...,3]=(120*gl).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/warm.png')
print('ok')
