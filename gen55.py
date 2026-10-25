import re,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
s=open('build54.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("67c0cdfc*.mp3","b6076f78*.mp3");rep("'dua.mp4'","'ghiba.mp4'");rep("c/bg46.png","c/bg47.png")
rep("('dust7','dust8','ring','vig6')","('dust9','dust10','ring','vig7')")
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        if y: st='color:#F2C45A;text-shadow:0 0 36px rgba(242,196,90,.55),0 5px 0 rgba(0,0,0,.55)'
        else: st='color:#F5F1E6;text-shadow:0 5px 0 rgba(0,0,0,.55)'
        t+=f'<div style="font-size:{sz}px;line-height:1.22;white-space:nowrap;{st}">{tt}</div>'
    if ik:
        pos='top:880px;height:780px'
    else:
        pos='top:0;height:1920px'
    txt=f'<div style="{vi}position:absolute;left:0;{pos};width:1080px;display:flex;flex-direction:column;justify-content:center;align-items:center">{t}</div>'
    ico=''
    if ik:
        ico=(f'<div style="{vt}position:absolute;left:300px;top:320px;width:480px;height:480px;border-radius:50%;border:8px solid #D9A441;box-sizing:border-box;background:radial-gradient(circle,#2A3556 0%,#141B2E 75%);box-shadow:0 0 60px rgba(217,164,65,.35)">'
             f'<svg viewBox="0 0 200 200" width="340" height="340" style="position:absolute;left:62px;top:62px">{ic[ik]}</svg></div>')
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("scale=w='trunc(1296*(1.12-0.06*t/{T})/2)*2':h='trunc(2304*(1.12-0.06*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2':y='(ih-1920)/2',hue=h='-2+4*t/{T}'",
    "scale=w='trunc(1296*(1.02+0.08*t/{T})/2)*2':h='trunc(2304*(1.02+0.08*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2':y='(ih-1920)/2-40*t/{T}',hue=h='3-6*t/{T}'")
rep("x='mod(t*8,1080)-1080':y='-mod(t*2,960)'","x='mod(t*12,1080)-1080':y='-mod(t*9,960)'")
rep("x='-mod(t*14,1080)':y='-mod(t*22,960)'","x='0':y='mod(t*30,960)-960'")
rep("d=(4*i+1)%5","d=(3*i+2)%5");rep("d=(2*i+2)%3","d=(2*i+1)%3")
rep("color=c=0x1d2410","color=c=0x8a6a2a")
s=re.sub(r"        ang=\"abs\(Y-960\)\"\n.*?\n",lambda m:'''        ang="(X+0.5*Y)/1560"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*if(lt("+pp_+",0.5),lt("+ang+",2*"+pp_+"),gt("+ang+",2*"+pp_+"-1))'"
''',s,count=1,flags=re.S)
rep("anoisesrc=color=white:amplitude=0.5","anoisesrc=color=brown:amplitude=0.5")
rep("highpass=f=3000,lowpass=f=7000,tremolo=f=0.12:d=0.8,volume=0.03","highpass=f=120,lowpass=f=900,tremolo=f=0.5:d=0.3,volume=0.12")
G_,CR,CO,TE,NV='#F2C45A','#F5F1E6','#F0735A','#4FB3A9','#141B2E'
HEART='M100 170 C20 110 30 40 75 40 C92 40 100 55 100 55 C100 55 108 40 125 40 C170 40 180 110 100 170Z'
def person(x,y,sc,fill): return f'<g transform="translate({x} {y}) scale({sc})"><circle cx="0" cy="-30" r="15" fill="{fill}"/><path d="M-26 40 Q-26 -6 0 -6 Q26 -6 26 40Z" fill="{fill}"/></g>'
S={}
S['gossip']=(f'<path d="M22 40 H116 a10 10 0 0 1 10 10 V104 a10 10 0 0 1 -10 10 H64 L40 140 V114 H22 a10 10 0 0 1 -10 -10 V50 a10 10 0 0 1 10 -10Z" fill="{CR}"/>'
 f'<path d="M84 80 H178 a10 10 0 0 1 10 10 V138 a10 10 0 0 1 -10 10 H160 V174 L134 148 H84 a10 10 0 0 1 -10 -10 V90 a10 10 0 0 1 10 -10Z" fill="{G_}"/>'
 f'<circle cx="46" cy="76" r="7" fill="{NV}"/><circle cx="68" cy="76" r="7" fill="{NV}"/><circle cx="90" cy="76" r="7" fill="{NV}"/>')
S['return']=(f'<path d="M56 170 V92 A44 44 0 0 1 144 92 V120" fill="none" stroke="{CR}" stroke-width="22" stroke-linecap="round"/><path d="M116 112 L144 152 L172 112Z" fill="{G_}"/>'
 f'<g transform="translate(56 34) scale(.22)"><path d="{HEART}" fill="{CO}"/></g>')
S['shield']=(f'<path d="M100 18 L172 44 V100 C172 140 140 168 100 184 C60 168 28 140 28 100 V44Z" fill="{CR}"/><path d="M100 30 L160 52 V100 C160 132 134 156 100 170Z" fill="{G_}" opacity=".35"/>'
 f'<path d="M66 100 L92 126 L138 72" stroke="{NV}" stroke-width="16" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
S['no_repeat']=(f'<path d="M40 100 A60 60 0 0 1 148 64" stroke="{CR}" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M128 50L168 56L150 92Z" fill="{CR}"/>'
 f'<path d="M160 100 A60 60 0 0 1 52 136" stroke="{CR}" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M72 150L32 144L50 108Z" fill="{CR}"/>'
 f'<path d="M34 34L166 166" stroke="{CO}" stroke-width="16" stroke-linecap="round"/>')
S['bubble_sorry']=(f'<path d="M30 36 H170 a12 12 0 0 1 12 12 V122 a12 12 0 0 1 -12 12 H98 L62 172 V134 H30 a12 12 0 0 1 -12 -12 V48 a12 12 0 0 1 12 -12Z" fill="{CR}"/>'
 f'<g transform="translate(62 50) scale(.38)"><path d="{HEART}" fill="{CO}"/></g>')
S['person']=f'<circle cx="100" cy="100" r="86" fill="none" stroke="{G_}" stroke-width="6" opacity=".6"/>'+person(100,112,2.0,CR)
S['megaphone']=(f'<path d="M26 82 H66 L140 38 V162 L66 118 H26Z" fill="{CR}"/><rect x="40" y="118" width="26" height="44" rx="6" fill="{G_}"/>'
 f'<g stroke="{G_}" stroke-width="9" stroke-linecap="round" fill="none"><path d="M156 76 Q172 100 156 124"/><path d="M172 56 Q198 100 172 144"/></g>')
S['megaphone_x']=S['megaphone']+f'<path d="M30 30L170 170M170 30L30 170" stroke="{CO}" stroke-width="16" stroke-linecap="round"/>'
S['bolt']=(f'<path d="M116 14 L50 112 H96 L80 186 L156 80 H108Z" fill="{G_}" stroke="{CR}" stroke-width="5" stroke-linejoin="round"/>'
 f'<path d="M30 40 L42 54 M170 150 L158 138 M168 44 L154 56" stroke="{CO}" stroke-width="9" stroke-linecap="round"/>')
S['hands_up']=(f'<path d="M20 120 C20 160 60 184 100 184 C140 184 180 160 180 120 L156 112 C154 134 130 146 100 146 C70 146 46 134 44 112Z" fill="{CR}"/>'
 f'<path d="M64 108 C50 80 62 56 80 50 C84 74 78 90 86 108Z M136 108 C150 80 138 56 120 50 C116 74 122 90 114 108Z" fill="{CR}" opacity=".9"/>'
 f'<g transform="translate(100 30)"><path d="M0 -20 L5 -5 L20 0 L5 5 L0 20 L-5 5 L-20 0 L-5 -5Z" fill="{G_}"/></g>')
S['heart_gold']=f'<path d="{HEART}" fill="{G_}" stroke="{CR}" stroke-width="8" stroke-linejoin="round"/><path d="M62 76 C68 64 82 62 90 70" stroke="{CR}" stroke-width="7" fill="none" stroke-linecap="round" opacity=".8"/>'
S['majlis']=(person(40,118,0.95,CR)+person(78,98,0.95,G_)+person(122,98,0.95,CR)+person(160,118,0.95,G_)+
 f'<path d="M16 176 Q100 130 184 176" stroke="{G_}" stroke-width="7" fill="none" stroke-linecap="round" opacity=".7"/>')
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.000,0.820,[["سَلَامُ",0,200],["عَلَيْكُمْ",1,220]],None),
(0.820,2.400,[["مَاذَا تَفْعَلُ",0,120],["إِذَا اغْتَبْتَ",0,120],["شَخْصًا؟",1,200]],'gossip'),
(2.650,4.300,[["أَوَّلًا:",0,120],["تُوبِ إِلَى اللَّهِ",1,130],["عَزَّ وَجَلَّ،",0,110]],'return'),
(4.550,6.100,[["وَاعْزِمْ عَلَى",0,120],["أَلَّا تَعُودَ",1,180]],'shield'),
(6.100,7.450,[["فِي مِثْلِ هَذَا الذَّنْبِ",0,100],["مَرَّةً ثَانِيَةً.",1,150]],'no_repeat'),
(7.750,8.950,[["ثَانِيًا:",0,120],["اُطْلُبِ السَّمَاحَ",1,140]],'bubble_sorry'),
(8.950,10.300,[["مِنَ الشَّخْصِ",0,130],["الَّذِي اغْتَبْتَهُ،",1,140]],'person'),
(10.550,12.100,[["لَكِنْ إِذَا كَانَ",0,110],["إِخْبَارُكَ لِلشَّخْصِ",1,100]],'megaphone'),
(12.100,14.800,[["أَنَّكَ اغْتَبْتَهُ",0,100],["يُؤَدِّي إِلَى",0,100],["عَدَاوَةٍ بَيْنَكُمْ",1,120],["أَوْ فِتْنَةٍ،",1,130]],'bolt'),
(15.000,16.550,[["فَفِي هَذِهِ الْحَالَةِ",0,100],["لَا تُخْبِرْهُ.",1,170]],'megaphone_x'),
(16.800,18.550,[["وَالَّذِي عَلَيْكَ تَفْعَلُهُ",0,84],["أَنَّكَ تَدْعُو لَهُ",1,130]],'hands_up'),
(18.550,19.950,[["بِالْمَغْفِرَةِ",1,150],["وَتَذْكُرُهُ بِالْخَيْرِ",0,100]],'heart_gold',[('spark',820,380,130,0.3,'pop')]),
(19.950,21.800,[["بِنَفْسِ الْمَجَالِسِ",1,110],["الَّتِي اغْتَبْتَهُ فِيهَا.",0,100]],'majlis'),
(22.500,23.450,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,190]],None),
]
END=[["ذِكْرَى",1,120]]
FX=['swish','pop','click','drop','rustle','thud','pop','click','swish','drop','thud','rustle','pop','cascade','rustle']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
s=re.sub(r"AN=\[.*?\]\nANS=",lambda m_:"AN=[(0.0,a0),(0.82,0.95),(2.65,2.70),(7.75,6.96),(16.80,14.63),(22.50,19.76),(23.45,20.5)]\nANS=",s,count=1,flags=re.S)
open('build55.py','w').write(s)
# background
H_,W_i=2304,1296
yy,xx=np.mgrid[0:H_,0:W_i];t=(yy/H_)[...,None]
img=np.array([22,30,52])*(1-t)+np.array([8,11,22])*t
g=np.exp(-(((xx-648)/520.0)**2+((yy-1000)/700.0)**2))
img=img+g[...,None]*np.array([18,22,34])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg47.png')
rng=np.random.default_rng(55)
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
stars=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(4,10))) for _ in range(40)]
def d1(d_,ox,oy):
    for x,y,r in stars:
        d_.polygon([(x+ox,y+oy-r),(x+ox+r*0.3,y+oy-r*0.3),(x+ox+r,y+oy),(x+ox+r*0.3,y+oy+r*0.3),(x+ox,y+oy+r),(x+ox-r*0.3,y+oy+r*0.3),(x+ox-r,y+oy),(x+ox-r*0.3,y+oy-r*0.3)],fill=(245,241,230,170))
bk=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(40,110))) for _ in range(9)]
def d2(d_,ox,oy):
    for x,y,r in bk: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(217,164,65,34))
mk('c/dust9.png',d1,0.6);mk('c/dust10.png',d2,22)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/620.0)**2+((yy2-960)/760.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.62)/0.8,0,1)
a[...,0]=0;a[...,1]=2;a[...,2]=10;a[...,3]=(120*vg).astype(np.uint8)
im=Image.fromarray(a,'RGBA');d=ImageDraw.Draw(im)
gold=(217,164,65,255)
d.rectangle([36,36,1043,1883],outline=gold,width=5);d.rectangle([54,54,1025,1865],outline=(217,164,65,170),width=2)
for cx,cy in((36,36),(1043,36),(36,1883),(1043,1883)):
    d.polygon([(cx,cy-18),(cx+18,cy),(cx,cy+18),(cx-18,cy)],fill=gold)
im.save('c/vig7.png')
print('ok')
