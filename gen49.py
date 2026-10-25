import re,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
s=open('build48.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("3ed94f66*.mp3","d7777774*.mp3");rep("'muhasaba.mp4'","'tawakkul.mp4'");rep("c/bg40.png","c/bg41.png")
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    lt=any(len(z)>3 and z[3]==1 for z in l)
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        if lt:
            col='#D6402A' if y else '#2B0F55'; sh='0 3px 0 rgba(255,255,255,.55)'
        else:
            col='#FFD36B' if y else '#fff'; sh='0 0 32px rgba(255,160,90,.55),0 4px 0 rgba(30,5,60,.45)'
        t+=f'<div style="font-size:{sz}px;color:{col};text-shadow:{sh};line-height:1.2">{tt}</div>'
    if ik:
        txt=f'<div style="{vi}position:absolute;left:400px;top:330px;width:660px;height:1260px;display:flex;flex-direction:column;justify-content:center">{t}</div>'
        ico=f'<div style="{vt}position:absolute;left:-50px;top:710px;width:500px;height:500px"><svg viewBox="0 0 200 200" width="500" height="500" style="filter:drop-shadow(0 0 26px rgba(255,170,100,.5))">{ic[ik]}</svg></div>'
    else:
        txt=f'<div style="{vi}position:absolute;left:50px;top:0;width:980px;height:1920px;display:flex;flex-direction:column;justify-content:center">{t}</div>';ico=''
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("*1.12/2)","*(1.14-0.04*t/{T})/2)",2)
rep("x='(iw-1080)/2-120+240*t/{T}'","x='(iw-1080)/2+50*sin(t/2.2)'")
rep("y='(ih-1920)/2+30*sin(t/2)'","y='(ih-1920)/2+220-440*t/{T}'")
rep("hue=h='-3+6*t/{T}'","hue=h='-4+8*t/{T}'")
rep("x='-mod(t*22,1080)':y='-mod(t*30,960)'","x='mod(t*18,1080)-1080':y='-mod(t*3,960)'")
rep("x='-mod(t*60,1080)':y='-mod(t*80,960)'","x='-mod(t*6,1080)':y='mod(t*70,960)-960'")
rep("d=(4*i+1)%5","d=(3*i+4)%5");rep("d=(2*i+1)%3","d=(2*i+2)%3")
rep('''for k_ in range(1,len(tm),2): ins+=["-f","lavfi","-t","0.8","-i","color=c=black:s=1080x1920:r=60"]''','''for k_ in range(2,len(tm),3): ins+=["-f","lavfi","-t","0.8","-i","color=c=0x2b1055:s=1080x1920:r=60"]''')
rep("nS=len(range(1,len(tm),2))","nS=len(range(2,len(tm),3))")
s=re.sub(r"    for j_,k_ in enumerate\(range\(1,len\(tm\),2\)\):\n.*?last=f\"st\{k_\}\"\n",lambda m:'''    for j_,k_ in enumerate(range(2,len(tm),3)):
        a_=max(tm[k_][0]-0.35,0.0); iA=base+j_
        op="(1-abs(1-2*min(1,T/0.7)))"
        q="clip(%s*1.9-0.9*(floor(X/135)+floor(Y/135))/21,0,1)"%op
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lt(abs(mod(X,135)-67.5),68*"+q+")*lt(abs(mod(Y,135)-67.5),68*"+q+")'"
        fc.append(f"[{iA}:v]format=rgba,{ge},setpts=PTS+{a_:.3f}/TB[cl{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x=0:y=0:eof_action=pass[st{k_}]");last=f"st{k_}"
''',s,count=1,flags=re.S)
rep("z[3]==2 for z in c[2]","z[3]==1 for z in c[2]");rep('"c/noir.png"','"c/dawn.png"')
rep("anoisesrc=color=white:amplitude=0.5","anoisesrc=color=pink:amplitude=0.5")
rep("volume='pow(max(0,1-mod(t,1)*35),4)':eval=frame,highpass=f=700,lowpass=f=3200,volume=0.2","highpass=f=180,lowpass=f=900,tremolo=f=0.2:d=0.9,volume=0.07")
# icons: gradient glass style
def G(i,c1,c2): return f'<linearGradient id="{i}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></linearGradient>'
S={}
S['scatter']=('<defs>'+G('a','#FFE2C4','#FF8F70')+G('b','#E4D2FF','#9B7BFF')+'</defs>'
 '<rect x="20" y="30" width="50" height="62" rx="10" fill="url(#a)" transform="rotate(-18 45 61)"/><rect x="118" y="20" width="46" height="56" rx="10" fill="url(#b)" transform="rotate(22 141 48)"/>'
 '<rect x="70" y="100" width="54" height="66" rx="10" fill="url(#a)" transform="rotate(9 97 133)"/><rect x="150" y="104" width="34" height="42" rx="8" fill="url(#b)" transform="rotate(-25 167 125)"/><rect x="14" y="120" width="36" height="44" rx="8" fill="url(#b)" transform="rotate(30 32 142)"/>'
 '<g stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".6"><path d="M96 20L112 8M176 84L192 76M30 186L46 176"/></g>')
S['tangle']=('<defs>'+G('a','#FFD9B8','#FF7A6B')+'</defs><path d="M30 130C14 62 124 18 154 70C184 122 58 176 48 104C42 62 132 54 142 104C150 142 96 150 100 112" stroke="url(#a)" stroke-width="13" fill="none" stroke-linecap="round" stroke-linejoin="round"/><circle cx="100" cy="112" r="9" fill="#fff"/>')
S['weight']=('<defs>'+G('a','#FF9C8A','#C23A5B')+'</defs><path d="M68 76Q68 26 100 26Q132 26 132 76" stroke="#E4D2FF" stroke-width="16" fill="none" stroke-linecap="round"/><circle cx="100" cy="124" r="62" fill="url(#a)"/><path d="M62 108A44 44 0 0 1 98 80" stroke="#fff" stroke-width="9" fill="none" stroke-linecap="round" opacity=".7"/><rect x="72" y="122" width="56" height="12" rx="6" fill="#fff" opacity=".35"/>')
S['hourglass2']=('<defs>'+G('a','#FFF0C8','#FFB84A')+'</defs><path d="M52 24H148M52 176H148" stroke="#E4D2FF" stroke-width="12" stroke-linecap="round"/><path d="M60 30C60 86 140 86 140 30Z" fill="url(#a)" opacity=".55"/><path d="M60 170C60 114 140 114 140 170Z" fill="url(#a)"/><path d="M100 90V120" stroke="#FFB84A" stroke-width="5"/>')
S['key']=('<defs>'+G('a','#FFF0B0','#F2A81D')+'</defs><circle cx="58" cy="100" r="40" fill="none" stroke="url(#a)" stroke-width="22"/><rect x="92" y="90" width="92" height="22" rx="10" fill="url(#a)"/><rect x="146" y="108" width="16" height="30" rx="6" fill="url(#a)"/><rect x="170" y="108" width="14" height="22" rx="6" fill="url(#a)"/><circle cx="46" cy="86" r="7" fill="#fff" opacity=".7"/>')
S['thought']=('<defs>'+G('a','#F3E6FF','#A98BFF')+'</defs><circle cx="60" cy="96" r="38" fill="url(#a)"/><circle cx="100" cy="66" r="44" fill="url(#a)"/><circle cx="146" cy="92" r="40" fill="url(#a)"/><rect x="50" y="90" width="110" height="46" rx="20" fill="url(#a)"/><path d="M104 56C128 56 128 92 104 92C86 92 86 70 100 70" stroke="#6A4BD6" stroke-width="8" fill="none" stroke-linecap="round"/><circle cx="52" cy="160" r="12" fill="url(#a)"/><circle cx="34" cy="184" r="7" fill="url(#a)"/>')
S['cloud_dark']=('<defs>'+G('a','#9C8CC8','#4B3A86')+'</defs><path d="M52 124C16 124 12 76 50 72C54 38 106 26 126 60C160 44 190 80 166 118C170 126 160 124 150 124Z" fill="url(#a)"/><g stroke="#C9B8FF" stroke-width="9" stroke-linecap="round"><path d="M62 146L54 176M102 146L94 180M142 146L134 176"/></g>')
S['path_horizon']=('<defs>'+G('a','#FFE08A','#FF9A3C')+G('b','#6E43C2','#3A1C7A')+'</defs><circle cx="100" cy="112" r="56" fill="url(#a)"/><rect x="0" y="112" width="200" height="88" fill="#FFF0D4"/><path d="M66 196L134 196L110 112L90 112Z" fill="url(#b)"/><path d="M100 188V170M100 156V142M100 130V120" stroke="#FFE08A" stroke-width="5" stroke-linecap="round"/><g stroke="#FF9A3C" stroke-width="8" stroke-linecap="round"><path d="M100 30V16M44 52L34 42M156 52L166 42"/></g>')
S['bulb']=('<defs>'+G('a','#FFF6B8','#FFC933')+'</defs><circle cx="100" cy="82" r="54" fill="url(#a)"/><path d="M76 124H124V148Q124 160 112 160H88Q76 160 76 148Z" fill="#E4D2FF"/><rect x="82" y="164" width="36" height="14" rx="7" fill="#C2A9FF"/><path d="M78 74A28 28 0 0 1 100 54" stroke="#fff" stroke-width="8" fill="none" stroke-linecap="round" opacity=".8"/>')
S['flag']=('<defs>'+G('a','#FFB3A6','#E0485A')+'</defs><g opacity=".6"><rect x="58" y="22" width="12" height="160" rx="6" fill="#E4D2FF"/><path d="M70 28L170 62L70 100Z" fill="url(#a)"/></g><circle cx="100" cy="100" r="86" fill="none" stroke="#fff" stroke-width="5" stroke-dasharray="10 12" opacity=".55"/>')
S['stairs']=('<defs>'+G('a','#C8FFE8','#2FBF93')+'</defs><path d="M16 182V150H58V118H100V86H142V54H184V182Z" fill="url(#a)"/><path d="M36 128L84 80L120 80M120 80L112 66M120 80L106 92" stroke="#fff" stroke-width="9" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
S['sapling']=('<defs>'+G('a','#CFFFE6','#2FBF93')+G('b','#C79A74','#7A4B2E')+'</defs><ellipse cx="100" cy="172" rx="72" ry="18" fill="url(#b)"/><path d="M100 172V92" stroke="#2FBF93" stroke-width="10" stroke-linecap="round"/><ellipse cx="66" cy="84" rx="38" ry="19" fill="url(#a)" transform="rotate(-28 66 84)"/><ellipse cx="136" cy="64" rx="40" ry="20" fill="url(#a)" transform="rotate(30 136 64)"/>')
S['sun2']=('<defs>'+G('a','#FFF0A8','#FF9A3C')+'</defs><circle cx="100" cy="100" r="40" fill="url(#a)"/><g stroke="#FFC25A" stroke-width="10" stroke-linecap="round"><path d="M100 24V42M100 158V176M24 100H42M158 100H176M46 46L58 58M142 142L154 154M154 46L142 58M58 142L46 154"/></g>')
S['crescent']=('<defs>'+G('a','#FFF3C4','#FFC24A')+'</defs><path d="M128 18A84 84 0 1 0 128 182A66 66 0 1 1 128 18Z" fill="url(#a)"/>')
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0,0.6,[["بعرف أَنَّكَ",0,130]],None),
(0.6,1.07,[["مُشْتَتٌ",1,190]],'scatter'),
(1.07,1.59,[["ضَايِعٌ",1,190]],'tangle'),
(1.59,2.855,[["وَشَايِلِ",0,110],["الْهَمَّ",1,150],["الْمُسْتَقْبَلَ",0,100]],'weight',[('hourglass2',350,700,150,0.25,'tick')]),
(3.075,4.03,[["لَكِنَّ الْحَلَّ",0,110],["مُو",1,200]],'key'),
(4.03,5.03,[["بِالتَّفْكِيرِ",0,120],["الزَّايِدِ",1,180]],'thought'),
(5.03,5.995,[["وَالْهَمِّ",0,130],["وَالْغَمِّ",1,170]],'cloud_dark'),
(6.405,8.38,[["الْحَلُّ هُوَ أَنَّكَ",0,100,1],["تَتَوَكَّلُ",1,170,1],["عَلَى اللَّهِ",1,130,1]],'path_horizon'),
(8.83,9.91,[["وَتَذَكَّرْ أَنَّكَ",0,100],["لَسْتَ",1,190]],'bulb'),
(9.91,10.985,[["مُطَالَبًا",1,150],["بِالنَّتِيجَةِ",0,110]],'flag'),
(11.335,12.445,[["أَنْتَ مُطَالَبٌ",0,110],["بِالسَّعْيِ",1,170]],'stairs'),
(12.595,14.73,[["أَمَّا النَّتِيجَةُ",0,100],["فَهِيَ لِلَّهِ",1,130],["عَزَّ وَجَلَّ",1,110]],'sapling',[('sun2',250,560,170,0.2,'pop')]),
(14.73,16.48,[],'crescent'),
(16.48,17.41,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,190]],None),
]
END=[["أَنْتَ مُطَالَبٌ بِالسَّعْيِ",1,80],["أَمَّا النَّتِيجَةُ فَهِيَ لِلَّهِ عَزَّ وَجَلَّ",1,66],["ذِكْرَى",0,56]]
FX=['swish','pop','tick','thud','click','drop','rustle','pop','swish','click','drop','tick','pop','rustle','pop']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,2.855,3.075,5.995,6.405,8.38,8.83,10.985,11.335,14.73,16.48,17.41]
    A=[a0,2.98,3.20,6.43,6.60,8.75,9.30,11.35,11.67,14.78,16.05,17.0]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build49.py','w').write(s)
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_];t=(yy/H_)[...,None]
top=np.array([34,12,88]);mid=np.array([112,40,124]);bot=np.array([250,120,76])
img=np.where(t<0.6,top*(1-t/0.6)+mid*(t/0.6),mid*(1-(t-0.6)/0.4)+bot*((t-0.6)/0.4))
g=np.exp(-(((xx-648)/560.0)**2+((yy-2200)/360.0)**2))
img=img+g[...,None]*np.array([140,80,20])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg41.png')
rng=np.random.default_rng(49)
def tile(name,draw):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    return lay
st1=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(16,40))) for _ in range(46)]
def d1(d_,ox,oy):
    for x,y,l in st1: d_.line([(x+ox,y+oy),(x+ox,y+oy+l)],fill=(255,225,200,120),width=3)
st2=[(int(rng.integers(0,1080)),int(rng.integers(0,960))) for _ in range(5)]
def d2(d_,ox,oy):
    for x,y in st2: d_.polygon([(x+ox,y+oy),(x+ox+90,y+oy),(x+ox+420,y+oy+960),(x+ox+330,y+oy+960)],fill=(255,200,150,26))
for nm,fn,bl in (('c/dust1.png',d1,0.6),('c/dust2.png',d2,26)):
    lay=tile(nm,fn).filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/700.0)**2+((yy2-900)/1100.0)**2)
a=np.zeros((1920,1080,4),np.uint8)
a[...,0]=(255-20*np.clip(r,0,1)).astype(np.uint8);a[...,1]=(246-60*np.clip(r,0,1)).astype(np.uint8);a[...,2]=(220-110*np.clip(r,0,1)).astype(np.uint8);a[...,3]=250
Image.fromarray(a,'RGBA').save('c/dawn.png')
print('ok')
