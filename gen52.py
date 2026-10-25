import re,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
s=open('build51.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("99f1dc4c*.mp3","433adb27*.mp3");rep("'maruf.mp4'","'khalq.mp4'");rep("c/bg43.png","c/bg44.png")
rep("('dust1','dust2','ring','vig3')","('dust3','dust4','ring','vig4')")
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
            col='#FFD27A' if y else '#FFF4E0'; sh='0 0 40px rgba(255,150,90,.5),0 5px 0 rgba(0,0,0,.5)'
            t+=f'<div style="font-size:{sz}px;color:{col};text-shadow:{sh};line-height:1.2;white-space:nowrap">{tt}</div>'
        else:
            off=0 if j==0 else (45 if j%2 else -45)
            if y:
                inner=f'<span style="display:inline-block;color:#FFD27A;border-bottom:16px solid #FF7A59;border-radius:10px;padding:0 22px 0;text-shadow:0 6px 0 rgba(0,0,0,.28)">{tt}</span>'
            else:
                inner=f'<span style="color:#FFF4E0;text-shadow:0 6px 0 rgba(0,0,0,.28)">{tt}</span>'
            t+=f'<div style="font-size:{sz}px;line-height:1.25;position:relative;left:{off}px;white-space:nowrap">{inner}</div>'
    if calm:
        txt=f'<div style="{vi}position:absolute;left:0;top:0;width:1080px;height:1920px;display:flex;flex-direction:column;justify-content:center;align-items:center">{t}</div>'
    else:
        txt=f'<div style="{vi}position:absolute;left:0;top:830px;width:1080px;height:960px;display:flex;flex-direction:column;justify-content:center;align-items:center">{t}</div>'
    ico=''
    if ik:
        ico=f'<div style="{vt}position:absolute;left:290px;top:180px;width:500px;height:500px"><svg viewBox="0 0 200 200" width="500" height="500">{ic[ik]}</svg></div>'
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
old="scale=w=1426:h=2534,crop=1080:1920:x='(iw-1080)/2-90+180*t/{T}':y='(ih-1920)/2+50-100*t/{T}',hue=h='-6+10*t/{T}'"
new="scale=w=1426:h=2534,crop=1080:1920:x='(iw-1080)/2+60*sin(t/2.5)':y='(ih-1920)/2-110+220*t/{T}',hue=h='4-8*t/{T}'"
rep(old,new)
rep("x='-mod(t*10,1080)':y='mod(t*58,960)-960'","x='mod(t*34,1080)-1080':y='mod(t*5,960)-960'")
rep("x='mod(t*6,1080)-1080':y='-mod(t*14,960)'","x='-mod(t*9,1080)':y='-mod(t*52,960)'")
rep("d=(i+2)%5","d=(3*i+1)%5");rep("d=(2*i+1)%3","d=(i+2)%3")
rep("color=c=0x0b1d3a","color=c=0x2a0a1a")
s=re.sub(r"        ang=\"mod\(atan2.*?\n.*?\n",lambda m:'''        ang="mod(X+0.4*Y,135)"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*if(lt("+pp_+",0.5),lt("+ang+",270*"+pp_+"),gt("+ang+",135*(2*"+pp_+"-1)))'"
''',s,count=1,flags=re.S)
rep("anoisesrc=color=pink:amplitude=0.5","anoisesrc=color=brown:amplitude=0.5")
rep("highpass=f=900,lowpass=f=3200,tremolo=f=0.13:d=0.9,volume=0.05","highpass=f=60,lowpass=f=380,tremolo=f=0.17:d=0.85,volume=0.30")
D_,C_,G_,W_='#0B3A44','#E8553A','#F2A93B','#FFF8E6'
HEART='M100 170 C20 110 30 40 75 40 C92 40 100 55 100 55 C100 55 108 40 125 40 C170 40 180 110 100 170Z'
BUB='M30 36 H170 a12 12 0 0 1 12 12 V122 a12 12 0 0 1 -12 12 H98 L62 172 V134 H30 a12 12 0 0 1 -12 -12 V48 a12 12 0 0 1 12 -12Z'
S={}
S['bulb']=(f'<circle cx="100" cy="84" r="52" fill="{G_}"/><rect x="78" y="126" width="44" height="22" rx="6" fill="{D_}"/><rect x="84" y="152" width="32" height="14" rx="6" fill="{D_}"/>'
 f'<path d="M86 100 L100 76 L114 100" stroke="{D_}" stroke-width="7" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
 f'<g stroke="{C_}" stroke-width="9" stroke-linecap="round"><path d="M100 8V22M36 34L46 44M164 34L154 44M16 86H30M170 86H184"/></g>')
S['bubble_ex']=f'<path d="{BUB}" fill="{D_}"/><rect x="92" y="56" width="16" height="44" rx="7" fill="{G_}"/><circle cx="100" cy="118" r="9" fill="{G_}"/>'
S['bubble_x']=f'<path d="{BUB}" fill="{D_}"/><path d="M72 62L128 108M128 62L72 108" stroke="{C_}" stroke-width="14" stroke-linecap="round"/>'
S['bubble_heart']=f'<path d="{BUB}" fill="{D_}"/><g transform="translate(66 52) scale(.34)"><path d="{HEART}" fill="{G_}"/></g>'
S['globe']=(f'<circle cx="100" cy="100" r="70" fill="{D_}"/><ellipse cx="100" cy="100" rx="30" ry="70" fill="none" stroke="{W_}" stroke-width="5"/>'
 f'<path d="M30 100H170M42 64H158M42 136H158" stroke="{W_}" stroke-width="5" fill="none"/><circle cx="100" cy="100" r="86" fill="none" stroke="{G_}" stroke-width="6" stroke-dasharray="4 12" stroke-linecap="round"/>')
S['self']=(f'<circle cx="100" cy="72" r="26" fill="{D_}"/><path d="M56 150 Q56 104 100 104 Q144 104 144 150Z" fill="{D_}"/>'
 f'<path d="M30 112 A74 74 0 1 1 100 176" fill="none" stroke="{C_}" stroke-width="11" stroke-linecap="round"/><path d="M82 160 L108 176 L84 194Z" fill="{C_}"/>')
S['door']=(f'<rect x="48" y="20" width="104" height="160" rx="8" fill="{D_}"/><rect x="60" y="32" width="80" height="136" rx="4" fill="{G_}" opacity=".3"/>'
 f'<circle cx="130" cy="104" r="9" fill="{G_}"/><path d="M30 190H170" stroke="{D_}" stroke-width="8" stroke-linecap="round"/><path d="M70 100H112" stroke="{C_}" stroke-width="10" stroke-linecap="round"/>')
S['ellipsis']=f'<circle cx="46" cy="100" r="20" fill="{D_}"/><circle cx="100" cy="100" r="20" fill="{D_}"/><circle cx="154" cy="100" r="20" fill="{C_}"/>'
S['broken_heart']=f'<path d="{HEART}" fill="{C_}" stroke="{D_}" stroke-width="6" stroke-linejoin="round"/><path d="M100 50L88 88L112 106L92 134L106 168" stroke="{W_}" stroke-width="9" fill="none" stroke-linejoin="round" stroke-linecap="round"/>'
S['storm']=(f'<ellipse cx="85" cy="85" rx="50" ry="35" fill="{D_}"/><ellipse cx="130" cy="95" rx="45" ry="32" fill="{D_}"/><ellipse cx="108" cy="72" rx="40" ry="30" fill="{D_}"/>'
 f'<path d="M105 110 L85 150 H105 L90 188 L132 134 H112Z" fill="{G_}" stroke="{W_}" stroke-width="3"/>')
S['advisor']=(f'<circle cx="135" cy="80" r="26" fill="{D_}"/><path d="M92 160 Q92 112 135 112 Q178 112 178 160Z" fill="{D_}"/>'
 f'<rect x="16" y="40" width="84" height="56" rx="14" fill="{G_}"/><path d="M70 96L84 120L92 96Z" fill="{G_}"/><circle cx="40" cy="68" r="6" fill="{D_}"/><circle cx="58" cy="68" r="6" fill="{D_}"/><circle cx="76" cy="68" r="6" fill="{D_}"/>')
S['repeat']=(f'<path d="M40 100 A60 60 0 0 1 148 64" stroke="{D_}" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M128 50L168 56L150 92Z" fill="{D_}"/>'
 f'<path d="M160 100 A60 60 0 0 1 52 136" stroke="{C_}" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M72 150L32 144L50 108Z" fill="{C_}"/>')
S['spark']=f'<path d="M100 14 L116 84 L186 100 L116 116 L100 186 L84 116 L14 100 L84 84Z" fill="{G_}" stroke="{W_}" stroke-width="4" stroke-linejoin="round"/>'
S['heart_c']=f'<path d="{HEART}" fill="{C_}" stroke="{W_}" stroke-width="7" stroke-linejoin="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.670,1.385,[["سَلَامُ",0,200],["عَلَيْكُمْ",1,230]],None),
(1.625,2.45,[["نَصِيحَةٌ؛",1,200],["انْتَبِهْ",0,150]],'bulb'),
(2.45,4.03,[["لَمَّا شَخْصٌ",0,120],["يَنْهَاكَ",0,130],["عَنْ بَاطِلٍ",1,170]],'bubble_ex',[('spark',850,280,150,0.3,'pop')]),
(4.03,5.48,[["لَا تَرُدَّ",1,190],["عَلَيْهِ بِهَذِهِ",0,120],["الْجُمَلِ:",0,140]],'bubble_x'),
(5.71,6.77,[["«دَعِ الْخَلْقَ",0,140],["لِلْخَالِقِ»",1,190]],'globe'),
(6.91,7.65,[["«عَلَيْكَ",0,150],["نَفْسِكَ»",1,200]],'self'),
(7.79,8.52,[["«مَالَكَدَخَلْ»",1,170]],'door'),
(8.71,9.35,[["إِلَى آخِرِهِ",1,150]],'ellipsis'),
(9.58,10.92,[["هَذِهِ الْجُمَلُ",0,130],["اللَّهُ عَزَّ وَجَلَّ",1,140]],'broken_heart'),
(10.92,12.38,[["يَكْرَهُهَا",0,160],["كُرْهًا شَدِيدًا،",1,170]],'storm',[('bubble_x',820,260,150,0.35,'click')]),
(12.61,14.58,[["فَفِي الْحَدِيثِ",0,140],["يَقُولُ",0,120],["صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ:",1,90]],None),
(14.85,16.35,[["«وَإِنَّ أَبْغَضَ",1,120,1],["الْكَلَامِ إِلَى اللَّهِ",0,100,1]],None),
(16.35,18.15,[["أَنْ يَقُولَ الرَّجُلُ",0,100,1],["لِلرَّجُلِ: اتَّقِ اللَّهَ،",1,100,1]],None),
(18.35,19.62,[["فَيَقُولُ:",0,110,1],["عَلَيْكَ بِنَفْسِكَ»",1,130,1]],None),
(19.91,20.95,[["فَلَمَّا حَدٌ",0,140],["يَنْصَحُكَ،",1,180]],'advisor'),
(21.18,22.41,[["عَوِّدْ لِسَانَكَ",1,140],["عَلَى كَلِمَةِ",0,130]],'repeat'),
(22.41,23.48,[["«جَزَاكَ اللَّهُ",1,150],["خَيْرًا»",1,200]],'bubble_heart',[('heart_c',820,300,170,0.4,'pop'),('heart_c',260,560,140,0.55,'pop')]),
(24.58,25.51,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,190]],None),
]
END=[["«جَزَاكَ اللَّهُ خَيْرًا»",1,84],["رَوَاهُ النَّسَائِيُّ فِي الْكُبْرَى (١٠٦٨٥)",0,50],["ذِكْرَى",0,56]]
FX=['swish','pop','click','thud','rustle','pop','click','drop','swish','thud','rustle','drop','rustle','pop','click','swish','cascade','pop','rustle']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
newm='''AN=[(0.67,a0),(1.385,0.65),(1.625,0.87),(5.48,4.39),(5.71,4.64),(9.35,8.00),(9.58,8.33),(12.38,10.75),(12.61,10.92),(14.58,12.65),(14.85,12.89),(19.62,17.10),(19.91,17.39),(23.48,20.13),(24.58,20.96),(25.51,21.55)]
ANS={a for a,b in AN}
def m(t):
    v=float(np.interp(t,[a for a,b in AN],[b for a,b in AN]))
    if t in ANS: return v
    c=[(abs(d0-v),d0) for d0,w0 in DP_ if abs(d0-v)<0.14]
    return min(c)[1] if c else v
'''
s=re.sub(r"def m\(t\):\n    T=\[.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build52.py','w').write(s)
# background
H_,W_i=2304,1296
yy,xx=np.mgrid[0:H_,0:W_i];t=(yy/H_)[...,None]
img=np.array([16,110,108])*(1-t)+np.array([5,36,46])*t
dd=np.sqrt(((xx-650)/1.0)**2+((yy-690)/1.0)**2)
disc=np.clip((345-dd)/6,0,1)[...,None]
img=img*(1-disc)+np.array([246,230,195])*disc
ring=(np.abs(dd-372)<4)[...,None]*0.7
img=img*(1-ring)+np.array([242,169,59])*ring
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg44.png')
rng=np.random.default_rng(52)
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
sq=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(8,18)),int(rng.integers(0,2))) for _ in range(42)]
def d1(d_,ox,oy):
    for x,y,r,k in sq:
        d_.polygon([(x+ox,y+oy-r),(x+ox+r*0.7,y+oy),(x+ox,y+oy+r),(x+ox-r*0.7,y+oy)],fill=(242,169,59,150) if k else (255,248,230,120))
st2=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(60,130))) for _ in range(7)]
def d2(d_,ox,oy):
    for x,y,r in st2: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(140,230,210,38))
mk('c/dust3.png',d1,0.6);mk('c/dust4.png',d2,26)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/620.0)**2+((yy2-960)/760.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.62)/0.8,0,1)
a[...,0]=0;a[...,1]=20;a[...,2]=26;a[...,3]=(120*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig4.png')
yy3,xx3=np.mgrid[0:1920,0:1080];tt=(yy3/1920.0)[...,None]
im3=np.array([40,10,26])*(1-tt)+np.array([14,4,12])*tt
gl=np.exp(-(((xx3-540)/480.0)**2+((yy3-960)/520.0)**2))
im3=im3+gl[...,None]*np.array([110,50,30])
Image.fromarray(np.clip(im3,0,255).astype(np.uint8)).convert('RGBA').save('c/ink.png')
print('ok')
