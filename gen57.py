import re,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
s=open('build56.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("9f548e75*.mp3","c930b988*.mp3");rep("'aswira.mp4'","'ikhtibar.mp4'");rep("c/bg48.png","c/bg49.png")
rep("('dust11','dust12','ring','vig8')","('dust13','dust14','ring','vig9')")
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        if y: st='color:#FFC24B;text-shadow:0 0 34px rgba(255,194,75,.45),0 6px 0 rgba(30,8,44,.85)'
        else: st='color:#FFF1DC;text-shadow:0 6px 0 rgba(30,8,44,.85)'
        t+=f'<div style="font-size:{sz}px;line-height:1.2;white-space:nowrap;{st}">{tt}</div>'
    txt=f'<div style="{vi}position:absolute;left:0;top:1060px;height:700px;width:1080px;display:flex;flex-direction:column;justify-content:center;align-items:center">{t}</div>'
    ico=''
    if ik:
        ico=(f'<div style="{vt}position:absolute;left:250px;top:310px;width:580px;height:580px">'
             f'<svg viewBox="0 0 200 200" width="580" height="580" style="filter:drop-shadow(12px 16px 0 rgba(40,10,60,.35))">{ic[ik]}</svg></div>')
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("rotate=a='0.025*sin(t/4)':ow=iw:oh=ih:c=black,scale=w='trunc(1296*(1.14-0.05*t/{T})/2)*2':h='trunc(2304*(1.14-0.05*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2+70*sin(t/3)':y='(ih-1920)/2',hue=h='-12+22*t/{T}'",
    "scale=w='trunc(1296*1.18/2)*2':h='trunc(2304*1.18/2)*2',crop=1080:1920:x='(iw-1080)/2+40*sin(t/3)':y='(ih-1920)/2-60+120*t/{T}'")
rep("x='-mod(t*5,1080)':y='mod(t*13,960)-960'","x='mod(t*18,1080)-1080':y='-300'")
rep("x='-mod(t*120,1080)':y='mod(t*8,960)-960'","x='mod(t*10,1080)-1080':y='mod(t*24,960)-960'")
rep("x='500-200*sin(t/5)':y='700+160*cos(t/3)'","x='300+250*sin(t/6)':y='1200+90*cos(t/5)'")
rep("d=(i+3)%5","d=(3*i+4)%5");rep("d=(i+2)%3","d=(2*i)%3")
rep("color=c=0x5b1d7a","color=c=0x3a1450")
s=s.replace("range(1,len(tm),3)","range(1,len(tm),2)")
s=re.sub(r'        hh=".*?"\n        ge=".*?"\n',lambda m:'''        hh="(abs(X-540)/540+abs(Y-960)/960)"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lt("+hh+",2.05*(1-abs(1-2*min(1,T/0.7))))'"
''',s,count=1,flags=re.S)
rep("anoisesrc=color=pink:amplitude=0.5","anoisesrc=color=white:amplitude=0.5")
rep("highpass=f=250,lowpass=f=1600,tremolo=f=0.35:d=0.7,volume=0.05","highpass=f=4300,lowpass=f=5400,tremolo=f=11:d=0.97,volume=0.05")
PL,CRM,TEAL,CORAL,GOLD,ROSE='#3A1450','#FFF1DC','#2FC5B0','#FF5A5F','#FFC24B','#C9467A'
S={}
S['bulb']=(f'<circle cx="100" cy="82" r="50" fill="{GOLD}"/><path d="M82 118 H118 V136 H82Z" fill="{GOLD}"/><rect x="78" y="134" width="44" height="14" rx="6" fill="{CRM}"/><rect x="84" y="150" width="32" height="14" rx="6" fill="{CRM}"/>'
 f'<path d="M100 118 V92" stroke="{PL}" stroke-width="6" stroke-linecap="round"/><path d="M86 92 Q100 70 114 92" stroke="{PL}" stroke-width="6" fill="none" stroke-linecap="round"/>'
 f'<g stroke="{CRM}" stroke-width="8" stroke-linecap="round"><path d="M28 80 H42M158 80 H172M44 36 L54 46M156 36 L146 46"/></g>')
S['exam']=(f'<rect x="38" y="24" width="108" height="148" rx="12" fill="{CRM}"/>'+''.join(f'<circle cx="62" cy="{58+k*34}" r="9" fill="{TEAL}"/><rect x="82" y="{54+k*34}" width="{50 if k%2==0 else 40}" height="8" rx="4" fill="{PL}" opacity=".5"/>' for k in range(3))
 +f'<g transform="rotate(32 150 130)"><rect x="138" y="76" width="24" height="86" rx="4" fill="{GOLD}"/><path d="M138 162 L162 162 L150 188Z" fill="{CORAL}"/></g>')
S['garden']=(f'<ellipse cx="100" cy="176" rx="84" ry="14" fill="{TEAL}" opacity=".6"/><rect x="92" y="100" width="16" height="76" rx="6" fill="{PL}"/>'
 f'<circle cx="100" cy="70" r="46" fill="{TEAL}"/><circle cx="62" cy="100" r="32" fill="{TEAL}"/><circle cx="138" cy="100" r="32" fill="{TEAL}"/>'
 +''.join(f'<circle cx="{x}" cy="{y}" r="8" fill="{GOLD}"/>' for x,y in((84,62),(116,76),(66,104),(136,108),(100,40))))
S['flame']=(f'<path d="M100 14 C130 58 162 80 152 130 C146 164 122 186 100 186 C74 186 48 164 52 130 C56 100 80 90 80 60 C92 72 98 54 100 14Z" fill="{CORAL}"/>'
 f'<path d="M100 98 C118 124 130 140 120 162 C113 176 88 176 84 158 C80 138 98 128 100 98Z" fill="{GOLD}"/>')
S['hourglass']=(f'<rect x="40" y="18" width="120" height="14" rx="7" fill="{CRM}"/><rect x="40" y="168" width="120" height="14" rx="7" fill="{CRM}"/>'
 f'<path d="M58 32 H142 C142 88 112 96 112 100 C112 104 142 112 142 168 H58 C58 112 88 104 88 100 C88 96 58 88 58 32Z" fill="none" stroke="{CRM}" stroke-width="9" stroke-linejoin="round"/>'
 f'<path d="M70 38 H130 C128 66 108 82 100 90 C92 82 72 66 70 38Z" fill="{GOLD}"/><path d="M100 96 V150" stroke="{GOLD}" stroke-width="5"/><path d="M68 164 C80 140 120 140 132 164Z" fill="{GOLD}"/>')
S['walker']=(f'<circle cx="100" cy="42" r="20" fill="{CRM}"/><path d="M64 150 L70 70 Q100 56 130 70 L136 150Z" fill="{TEAL}"/><rect x="128" y="82" width="36" height="58" rx="9" fill="{CORAL}"/><path d="M130 84 L96 72" stroke="{PL}" stroke-width="6" stroke-linecap="round"/>'
 f'<rect x="76" y="148" width="20" height="38" rx="8" fill="{PL}"/><rect x="106" y="148" width="20" height="30" rx="8" fill="{PL}"/><path d="M14 192 H186" stroke="{CRM}" stroke-width="6" stroke-linecap="round" stroke-dasharray="4 14"/>')
S['door']=(f'<path d="M52 184 V92 A48 56 0 0 1 148 92 V184Z" fill="{CRM}"/><path d="M68 184 V94 A32 40 0 0 1 132 94 V184Z" fill="{GOLD}"/><path d="M100 54 V184" stroke="{PL}" stroke-width="5" opacity=".35"/><rect x="38" y="182" width="124" height="12" rx="6" fill="{PL}"/>'
 f'<g stroke="{GOLD}" stroke-width="8" stroke-linecap="round"><path d="M24 40 L40 54M176 40 L160 54M100 8 V26"/></g>')
S['road']=(f'<path d="M84 44 L116 44 L192 188 L8 188Z" fill="#6B2A63"/><path d="M84 44 L8 188 M116 44 L192 188" stroke="{CRM}" stroke-width="6"/>'
 f'<path d="M100 54 V70 M100 88 V112 M100 130 V164" stroke="{GOLD}" stroke-width="8" stroke-linecap="round"/>')
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.000,1.385,[["سَلَامُ",0,190],["عَلَيْكُمْ",1,210]],None),
(1.550,2.750,[["بَسْ حَابٍّ",0,130],["أُذَكِّرَكَ أَنَّكَ",1,150]],'bulb'),
(2.880,4.120,[["بِاخْتِبَارٍ",1,190],["وَنِهَايَةَ هَذَا",0,110],["الِاخْتِبَارِ",0,110]],'exam'),
(4.120,5.850,[["حَتَكُونَ",0,120],["إِمَّا نَعِيمًا",1,180]],'garden'),
(6.050,6.600,[["أَوْ عَذَابًا",1,190]],'flame'),
(6.600,7.310,[["فَالدُّنْيَا",0,150],["فَانِيَةٌ",1,200]],'hourglass'),
(7.310,8.620,[["وَمَا نَحْنُ إِلَّا",0,110],["عَابِرِينَ فِيهَا",1,150]],'walker'),
(8.621,9.550,[["فَحَافِظْ",0,150],["عَلَى آخِرَتِكَ",1,150]],'door'),
(9.560,10.000,[],'road'),
(10.000,10.600,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,200]],None),
]
END=[["ذِكْرَى",1,130]]
FX=['drop','pop','click','swish','rustle','thud','tick','pop','swish','drop','cascade']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
AN="AN=[(0.0,a0),(1.385,0.78),(1.55,0.9),(2.75,2.87),(2.88,3.01),(4.12,4.29),(5.85,5.73),(6.05,6.0),(6.6,6.57),(7.31,7.4),(8.62,9.04),(8.621,9.33),(9.55,10.74),(9.56,10.80),(10.0,11.64),(10.6,12.94)]\nANS="
s=re.sub(r"AN=\[.*?\]\nANS=",lambda m_:AN,s,count=1,flags=re.S)
open('build57.py','w').write(s)
H_,W_i=2304,1296
yy,xx=np.mgrid[0:H_,0:W_i].astype(float)
def L(y,stops):
    ys=[a for a,_ in stops]
    return np.stack([np.interp(y,ys,[c[k] for _,c in stops]) for k in range(3)],-1)
sky=L(yy,[(0,(62,22,98)),(560,(168,58,112)),(1000,(246,128,84)),(1190,(255,176,88)),(2304,(255,176,88))])
img=sky.copy()
sun=np.exp(-(((xx-648)**2+(yy-860)**2)/(250.0**2))**3)
sunc=np.array([255,226,150])
img=img*(1-sun[...,None])+sunc*sun[...,None]
hill=1190-70*np.exp(-((xx-648)/520.0)**2)
m=(yy>hill)
pl=L(yy,[(1100,(46,16,66)),(1700,(30,11,48)),(2304,(20,7,34))])
edge=np.clip((yy-hill)/18.0,0,1)[...,None]
img=np.where(m[...,None],img*(1-edge)+pl*edge,img)
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg49.png')
rng=np.random.default_rng(57)
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
cl=[(int(rng.integers(0,1080)),int(rng.integers(0,700)),int(rng.integers(160,320)),int(rng.integers(10,22))) for _ in range(9)]
def d1(d_,ox,oy):
    for x,y,w,h in cl: d_.ellipse([x+ox-w//2,y+oy-h,x+ox+w//2,y+oy+h],fill=(255,236,214,60))
pts=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(3,6))) for _ in range(46)]
def d2(d_,ox,oy):
    for x,y,r in pts: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(255,224,170,120))
mk('c/dust13.png',d2,0.7);mk('c/dust14.png',d1,9)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.66)/0.8,0,1)
a[...,0]=24;a[...,1]=4;a[...,2]=36;a[...,3]=(115*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig9.png')
print('ok')
