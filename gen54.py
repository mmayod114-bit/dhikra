import re,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
s=open('build53.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("3b43b006*.mp3","67c0cdfc*.mp3");rep("'rahma.mp4'","'dua.mp4'");rep("c/bg45.png","c/bg46.png")
rep("('dust5','dust6','ring','vig5')","('dust7','dust8','ring','vig6')")
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        col='#B4492A' if y else '#2B3318'
        bd='border-bottom:7px dotted #D9A441;padding-bottom:2px;' if y else ''
        t+=f'<div style="font-size:{sz}px;line-height:1.25;color:{col};white-space:nowrap;{bd}">{tt}</div>'
    if ik:
        arch='left:140px;top:300px;width:800px;height:1320px'; tx='left:140px;top:900px;width:800px;height:640px'
    else:
        arch='left:140px;top:560px;width:800px;height:800px'; tx='left:140px;top:560px;width:800px;height:800px'
    txt=(f'<div style="{vi}position:absolute;{arch};background:#F4EAD2;border-radius:400px 400px 48px 48px;border:10px solid #D9A441;box-sizing:border-box;box-shadow:inset 0 0 0 14px #F4EAD2,inset 0 0 0 18px #B4492A,0 20px 0 rgba(0,0,0,.30)"></div>'
         f'<div style="{vi}position:absolute;{tx};display:flex;flex-direction:column;justify-content:center;align-items:center">{t}</div>')
    ico=''
    if ik:
        ico=f'<div style="{vt}position:absolute;left:290px;top:390px;width:500px;height:500px"><svg viewBox="0 0 200 200" width="500" height="500">{ic[ik]}</svg></div>'
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("scale=w=1426:h=2534,crop=1080:1920:x='(iw-1080)/2-100+200*t/{T}':y='(ih-1920)/2+30*sin(t/3)',hue=h='-3+6*t/{T}'",
    "scale=w='trunc(1296*(1.12-0.06*t/{T})/2)*2':h='trunc(2304*(1.12-0.06*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2':y='(ih-1920)/2',hue=h='-2+4*t/{T}'")
rep("x='mod(t*20,1080)-1080':y='mod(t*12,960)-960'","x='mod(t*8,1080)-1080':y='-mod(t*2,960)'")
rep("x='-mod(t*3,1080)':y='-mod(t*26,960)'","x='-mod(t*14,1080)':y='-mod(t*22,960)'")
rep("d=(2*i+3)%5","d=(4*i+1)%5");rep("d=(i+1)%3","d=(2*i+2)%3")
rep("color=c=0x5a1f3c","color=c=0x1d2410")
s=re.sub(r"        ang=\"sqrt.*?\n.*?\n",lambda m:'''        ang="abs(Y-960)"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*if(lt("+pp_+",0.5),gt("+ang+",960*(1-2*"+pp_+")),lt("+ang+",960*(2-2*"+pp_+")))'"
''',s,count=1,flags=re.S)
rep("anoisesrc=color=blue:amplitude=0.5","anoisesrc=color=white:amplitude=0.5")
rep("highpass=f=700,lowpass=f=2600,tremolo=f=0.1:d=0.9,volume=0.05","highpass=f=3000,lowpass=f=7000,tremolo=f=0.12:d=0.8,volume=0.03")
O,T_,G,CR='#2B3318','#B4492A','#D9A441','#F4EAD2'
S={}
def pp(x,y,sc,col): return f'<g transform="translate({x} {y}) scale({sc})"><circle cx="0" cy="-30" r="15" fill="{col}"/><path d="M-26 40 Q-26 -6 0 -6 Q26 -6 26 40Z" fill="{col}"/></g>'
S['clock']=(f'<circle cx="100" cy="100" r="80" fill="{O}"/><circle cx="100" cy="100" r="68" fill="{CR}"/><path d="M100 100V52" stroke="{O}" stroke-width="9" stroke-linecap="round"/><path d="M100 100L134 118" stroke="{T_}" stroke-width="9" stroke-linecap="round"/>'
 f'<circle cx="100" cy="100" r="8" fill="{G}"/><path d="M100 36V46M164 100H154M100 164V154M36 100H46" stroke="{O}" stroke-width="6" stroke-linecap="round"/>')
S['bell']=(f'<path d="M100 26 C66 26 54 56 54 90 C54 122 40 134 32 148 H168 C160 134 146 122 146 90 C146 56 134 26 100 26Z" fill="{G}" stroke="{O}" stroke-width="8" stroke-linejoin="round"/>'
 f'<circle cx="100" cy="162" r="14" fill="{T_}"/><circle cx="100" cy="22" r="8" fill="{O}"/><path d="M40 70 Q30 90 40 110M160 70 Q170 90 160 110" stroke="{T_}" stroke-width="7" fill="none" stroke-linecap="round"/>')
S['family']=pp(52,122,1.2,O)+pp(148,122,1.2,T_)+pp(100,146,0.8,G)+f'<path d="M20 184H180" stroke="{O}" stroke-width="6" stroke-linecap="round" opacity=".5"/>'
S['mosque']=(f'<path d="M44 150 V104 A56 56 0 0 1 156 104 V150Z" fill="{O}"/><rect x="20" y="70" width="18" height="80" fill="{T_}"/><path d="M18 70 L29 46 L40 70Z" fill="{T_}"/><rect x="162" y="70" width="18" height="80" fill="{T_}"/><path d="M160 70 L171 46 L182 70Z" fill="{T_}"/>'
 f'<path d="M100 24 a14 14 0 1 0 10 24 a10 10 0 1 1 -10 -24Z" fill="{G}"/><path d="M84 150 V124 A16 16 0 0 1 116 124 V150Z" fill="{G}"/><path d="M14 150H186" stroke="{O}" stroke-width="8" stroke-linecap="round"/>')
S['gift']=(f'<rect x="34" y="84" width="132" height="86" rx="8" fill="{T_}"/><rect x="26" y="62" width="148" height="30" rx="8" fill="{O}"/><rect x="90" y="62" width="20" height="108" fill="{G}"/>'
 f'<path d="M100 62 C80 20 40 40 62 60 Z M100 62 C120 20 160 40 138 60Z" fill="{G}"/>')
S['crescent']=(f'<path d="M126 28 A76 76 0 1 0 126 172 A60 60 0 1 1 126 28Z" fill="{G}"/><path d="M150 70 L156 88 L174 88 L160 99 L165 116 L150 106 L135 116 L140 99 L126 88 L144 88Z" fill="{T_}"/>')
S['mountain']=(f'<path d="M10 170 L76 60 L110 112 L134 80 L190 170Z" fill="{O}"/><path d="M60 82 L76 60 L92 86 L76 78Z" fill="{CR}"/><path d="M76 60V22" stroke="{O}" stroke-width="6" stroke-linecap="round"/><path d="M76 22 L112 34 L76 46Z" fill="{T_}"/><path d="M10 170H190" stroke="{G}" stroke-width="8" stroke-linecap="round"/>')
S['sunrise']=(f'<path d="M40 112 A60 60 0 0 1 160 112Z" fill="{G}"/><g stroke="{G}" stroke-width="8" stroke-linecap="round"><path d="M100 22V40M42 44L54 56M158 44L146 56M18 100H34M166 100H182"/></g>'
 f'<path d="M84 112 L116 112 L170 190 L30 190Z" fill="{O}"/><path d="M100 124V136M100 148V162" stroke="{CR}" stroke-width="6" stroke-linecap="round"/>')
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.670,1.385,[["سَلَامُ",0,180],["عَلَيْكُمْ",1,200]],None),
(1.550,2.75,[["مَا رَحْ أُطَوِّلُ",0,100],["عَلَيْكَ،",1,180]],'clock'),
(2.88,4.12,[["بَسْ أَنَا جَاي",0,100],["أُذَكِّرُكَ",1,170]],'bell',[('spark',840,380,130,0.35,'pop')]),
(4.12,5.28,[["بِأَنَّكَ تَدْعِي",0,100],["لِأَهْلِكَ",1,180]],'family'),
(5.28,6.05,[["بِصَلَاتِكَ،",1,170]],'mosque'),
(6.05,7.12,[["وَلَا تَنْسَى",0,130],["فَضْلَهُمْ",1,180]],'gift',[('heart_c',820,430,140,0.4,'pop')]),
(7.12,8.35,[["مِنْ بَعْدِ",0,120],["اللَّهِ عَزَّ وَجَلَّ",1,100]],'crescent'),
(8.35,9.32,[["حَتَّى وَصَلْتَ",1,130]],'mountain'),
(9.32,10.38,[["لِمَا أَنْتَ عَلَيْهِ",0,90],["الْيَوْمَ،",1,170]],'sunrise',[('spark',250,440,120,0.3,'pop')]),
(10.55,11.08,[["وَبَسْ.",1,190]],None),
]
END=[["ذِكْرَى",1,120]]
FX=['swish','pop','click','drop','rustle','pop','thud','click','swish','pop','rustle']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
s=re.sub(r"AN=\[.*?\]\nANS=",lambda m_:"AN=[(0.67,a0),(4.82,4.34),(8.34,7.74),(8.35,8.47),(9.31,8.78),(9.32,9.25),(10.54,9.96),(10.55,10.22),(11.08,10.67)]\nANS=",s,count=1,flags=re.S)
open('build54.py','w').write(s)
# background: olive with lattice
H_,W_i=2304,1296
yy,xx=np.mgrid[0:H_,0:W_i];t=(yy/H_)[...,None]
img=np.array([86,98,46])*(1-t)+np.array([34,42,18])*t
pat=Image.new('L',(W_i,H_),0);d=ImageDraw.Draw(pat)
step=162
for cx in range(0,W_i+step,step):
    for cy in range(0,H_+step,step):
        for a in (0,45):
            r=62;pts=[(cx+r*math.cos(math.radians(a+90*q+45)),cy+r*math.sin(math.radians(a+90*q+45))) for q in range(4)]
            d.polygon(pts,outline=255)
        d.ellipse([cx-22,cy-22,cx+22,cy+22],outline=255)
pat=np.array(pat.filter(ImageFilter.GaussianBlur(0.8)))/255.0
img=img+pat[...,None]*np.array([16,20,10])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg46.png')
rng=np.random.default_rng(54)
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
dots=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(3,8)),int(rng.integers(0,2))) for _ in range(60)]
def d1(d_,ox,oy):
    for x,y,r,k in dots: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(217,164,65,200) if k else (244,234,210,150))
bl=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(80,150))) for _ in range(6)]
def d2(d_,ox,oy):
    for x,y,r in bl: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(10,16,4,60))
mk('c/dust7.png',d1,0.8);mk('c/dust8.png',d2,30)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/620.0)**2+((yy2-960)/760.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.62)/0.8,0,1)
a[...,0]=10;a[...,1]=14;a[...,2]=2;a[...,3]=(130*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig6.png')
print('ok')
