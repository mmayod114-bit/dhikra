import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
import icons58
s=open('build57.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:80],s.count(a))
    s=s.replace(a,b)
SP='/tmp/claude-0/-home-claude/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/scratchpad/v58.mp3'
rep("glob.glob('/root/.claude/uploads/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/c930b988*.mp3')[0]",repr(SP))
rep("'ikhtibar.mp4'","'tahajjud.mp4'");rep("c/bg49.png","c/bg50.png")
rep("('dust13','dust14','ring','vig9')","('dust15','dust16','ring','vig10')")
rep('"c/ink.png"','"c/ink58.png"')
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        if y: st='color:#8FF0C4;text-shadow:0 0 36px rgba(143,240,196,.40),0 6px 0 rgba(2,18,22,.9)'
        else: st='color:#E9F6F1;text-shadow:0 6px 0 rgba(2,18,22,.9)'
        t+=f'<div style="font-size:{sz}px;line-height:1.22;white-space:nowrap;{st}">{tt}</div>'
    ty=150 if ik else 560
    txt=f'<div style="{vi}position:absolute;left:0;top:{ty}px;height:700px;width:1080px;display:flex;flex-direction:column;justify-content:center;align-items:center">{t}</div>'
    ico=''
    if ik:
        ico=(f'<div style="{vt}position:absolute;left:220px;top:930px;width:640px;height:640px">'
             f'<svg viewBox="0 0 200 200" width="640" height="640" style="filter:drop-shadow(0 18px 24px rgba(0,0,0,.35))">{ic[ik]}</svg></div>')
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
# camera: slow zoom in with drift
rep("scale=w='trunc(1296*1.18/2)*2':h='trunc(2304*1.18/2)*2',crop=1080:1920:x='(iw-1080)/2+40*sin(t/3)':y='(ih-1920)/2-60+120*t/{T}'",
    "scale=w='trunc(1296*(1.10+0.12*t/{T})/2)*2':h='trunc(2304*(1.10+0.12*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2+30*sin(t/4)':y='(ih-1920)/2+40*cos(t/5)'")
# dust: fireflies rising, mist drifting left, glow ring
rep("x='mod(t*18,1080)-1080':y='-300'","x='-mod(t*14,1080)':y='-640'")
rep("x='mod(t*10,1080)-1080':y='mod(t*24,960)-960'","x='-1080+60*sin(t/2)':y='-mod(t*38,960)'")
rep("x='300+250*sin(t/6)':y='1200+90*cos(t/5)'","x='150+330*cos(t/7)':y='820+140*sin(t/5)'")
# text and icon motions
rep("d=(3*i+4)%5","d=(2*i+1)%5");rep("d=(2*i)%3","d=(2*i+1)%3")
rep("xy=f\"x='0':y='-320*{E}*cos(9*{U})+10*sin(4*t)*{U}'\"","xy=f\"x='0':y='320*{E}*cos(9*{U})+10*sin(4*t)*{U}'\"")
# transitions: staggered column curtain from the centre line, every 3rd boundary
rep("color=c=0x3a1450","color=c=0x0a3b38")
rep("enumerate(range(1,len(tm),2))","enumerate(range(1,len(tm),3))")
s=re.sub(r'        hh=".*?"\n        ge=".*?"\n',lambda m:'''        hh="(abs(Y-960)/960)"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lt("+hh+",1.5*(1-abs(1-2*min(1,T/0.7)))-0.1*mod(floor(X/108)*3,5))'"
''',s,count=1,flags=re.S)
# ambience: soft distant rain
rep("highpass=f=4300,lowpass=f=5400,tremolo=f=11:d=0.97,volume=0.05","highpass=f=1800,lowpass=f=7500,tremolo=f=0.9:d=0.3,volume=0.04")
S=icons58.S
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.670,1.950,[["أَحْيَانًا مُمْكِنْ",0,115],["تَقُومُ نُصَّ اللَّيْلِ",1,125]],'moon'),
(1.950,2.780,[["بِدُونِ",0,120],["أَيِّ سَبَبٍ",1,160]],'clock'),
(2.950,3.780,[["إِذَا صَارَتْ",0,130],["مَعَكَ",1,190]],'bed'),
(3.920,5.420,[["فَأَنْتَ قُدَّامَكَ",0,115],["فُرْصَةٌ عَظِيمَةٌ",1,140]],'key'),
(5.420,6.580,[["لِاسْتِجَابَةِ",0,130],["دُعَائِكَ",1,200]],'hands'),
(6.850,8.780,[["فَفِي الْحَدِيثِ",0,120],["يَقُولُ صَلَّى اللَّهُ",0,100],["عَلَيْهِ وَسَلَّمَ",1,100]],'book'),
(8.950,10.150,[["«مَنْ تَعَارَّ",1,150,1],["مِنَ اللَّيْلِ»",1,150,1]],'moon'),
(10.280,11.020,[["-أَيِ اسْتَيْقَظَ-",1,125,1]],'sunrise'),
(11.180,13.620,[["«فَقَالَ: لَا إِلَهَ",0,100,1],["إِلَّا اللَّهُ وَحْدَهُ",1,110,1],["لَا شَرِيكَ لَهُ",0,100,1]],'one'),
(13.620,14.720,[["لَهُ الْمُلْكُ",1,130,1],["وَلَهُ الْحَمْدُ",0,130,1]],'globe'),
(14.720,16.120,[["وَهُوَ عَلَى كُلِّ",0,110,1],["شَيْءٍ قَدِيرٌ",1,150,1]],'mountain'),
(16.250,17.550,[["الْحَمْدُ لِلَّهِ",1,130,1],["وَسُبْحَانَ اللَّهِ",0,130,1]],'beads'),
(17.550,19.050,[["وَلَا إِلَهَ إِلَّا اللَّهُ",0,105,1],["وَاللَّهُ أَكْبَرُ",1,150,1]],'mosque'),
(19.050,20.620,[["وَلَا حَوْلَ وَلَا قُوَّةَ",0,105,1],["إِلَّا بِاللَّهِ",1,150,1]],'fortress'),
(20.820,22.250,[["ثُمَّ قَالَ:",0,120,1],["اللَّهُمَّ اغْفِرْ لِي",1,130,1]],'heartm'),
(22.250,23.520,[["أَوْ دَعَا،",0,140,1],["اسْتُجِيبَ لَهُ",1,150,1]],'check'),
(23.680,24.720,[["فَإِنْ تَوَضَّأَ",0,125,1],["وَصَلَّى",1,160,1]],'drops',[('dropx',840,1010,150,0.25,'drop')]),
(24.720,25.680,[["قُبِلَتْ",1,190,1],["صَلَاتُهُ»",0,150,1]],'rug'),
(25.680,26.550,[["رَوَاهُ الْبُخَارِيُّ",0,120],["(١١٥٤)",1,150]],'book'),
(26.550,27.450,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,200]],None),
]
END=[["ذِكْرَى",1,130]]
FX=['pop']*(len(P)+2)
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
AN="AN=[(0.0,a0),(0.67,a0),(20.62,19.33),(20.82,19.48),(23.52,21.91),(23.68,22.11),(24.72,23.20),(25.68,23.92),(26.55,25.41),(27.45,a1)]\nANS="
s=re.sub(r"AN=\[.*?\]\nANS=",lambda m_:AN,s,count=1,flags=re.S)
open('build58.py','w').write(s)
# ---- assets
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_].astype(float)
def L(y,stops):
    ys=[a for a,_ in stops]
    return np.stack([np.interp(y,ys,[c[k] for _,c in stops]) for k in range(3)],-1)
img=L(yy,[(0,(4,20,30)),(700,(8,46,54)),(1500,(10,62,62)),(2000,(6,34,40)),(2304,(2,14,18))])
gl=np.exp(-(((xx-648)/380.0)**2+((yy-1330)/380.0)**2))
img=img*(1-0.45*gl[...,None])+np.array([70,190,165])*0.45*gl[...,None]
hill=2060+46*np.sin(xx/170.0)+34*np.sin(xx/61.0+1)
m=yy>hill;img=np.where(m[...,None],np.array([3,18,22]),img)
rng=np.random.default_rng(58)
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg50.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
pts=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(3,7))) for _ in range(38)]
def d1(d_,ox,oy):
    for x,y,r in pts: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(190,255,205,150))
ms=[(int(rng.integers(0,1080)),int(rng.integers(0,900)),int(rng.integers(300,520)),int(rng.integers(14,28))) for _ in range(8)]
def d2(d_,ox,oy):
    for x,y,w,h in ms: d_.ellipse([x+ox-w//2,y+oy-h,x+ox+w//2,y+oy+h],fill=(200,240,230,34))
mk('c/dust15.png',d1,1.2);mk('c/dust16.png',d2,14)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.66)/0.8,0,1)
a[...,0]=2;a[...,1]=14;a[...,2]=18;a[...,3]=(125*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig10.png')
ink=np.zeros((1920,1080,3))
base=L(yy2[:,0].astype(float),[(0,(2,12,18)),(900,(4,24,30)),(1920,(2,12,16))])[:,None,:]*np.ones((1,1080,1))
g2=np.exp(-(((xx2-540)/430.0)**2+((yy2-1250)/430.0)**2))
ink=base*(1-0.5*g2[...,None])+np.array([22,92,84])*0.5*g2[...,None]
o=np.dstack([np.clip(ink,0,255).astype(np.uint8),np.full((1920,1080),255,np.uint8)])
Image.fromarray(o,'RGBA').save('c/ink58.png')
print('ok')
