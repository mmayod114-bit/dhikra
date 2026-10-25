import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
import icons61
s=open('build60.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:80],s.count(a))
    s=s.replace(a,b)
D='/tmp/claude-0/-home-claude/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/scratchpad/'
rep(repr(D+'v60.mp3'),repr(D+'v61.mp3'))
rep("'muamala.mp4'","'salat.mp4'");rep("c/bg60.png","c/bg61.png")
rep("('dust19','dust20','ring','vig12')","('dust21','dust22','ring','vig13')")
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        st='color:#FF9A3C' if y else 'color:#F4E9D8'
        t+=f'<div style="font-size:{sz}px;line-height:1.22;white-space:nowrap;{st}">{tt}</div>'
    ty=1040 if ik else 610
    band='background:rgba(20,14,22,.82);border-top:8px solid #C9772F;border-bottom:8px solid #C9772F;width:1080px;padding:36px 0;'
    txt=f'<div style="{vi}position:absolute;left:0;top:{ty}px;height:700px;width:1080px;display:flex;flex-direction:column;justify-content:center;align-items:center"><div style="{band}">{t}</div></div>'
    ico=''
    if ik:
        ico=(f'<div style="{vt}position:absolute;left:150px;top:150px;width:700px;height:700px;transform:rotate(-3deg)">'
             f'<svg viewBox="0 0 200 200" width="700" height="700" style="filter:drop-shadow(0 22px 0 rgba(0,0,0,.35))">{ic[ik]}</svg></div>')
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("crop=1080:1920:x='108+108*sin(t/3)':y='192+60*sin(t/4+1)'","crop=1080:1920:x='216*t/{T}':y='384*(1-t/{T})'")
rep("x='-mod(t*24,1080)':y='-mod(t*18,960)'","x='-mod(t*30,1080)':y='-540+30*sin(t/3)'")
rep("x='-1080+40*sin(t/2)':y='-mod(t*45,960)'","x='-1080+60*sin(t/3)':y='-mod(t*70,960)'")
rep("x='600+200*cos(t/6)':y='1300+120*sin(t/5)'","x='-300+120*sin(t/5)':y='1100+160*cos(t/6)'")
rep("d=(4*i+1)%5","d=(2*i+3)%5");rep("d=(2*i+2)%3","d=(i+2)%3")
rep("xy=f\"x='-440*{E}*cos(9*{U})':y='10*sin(4*t)*{U}'\"","xy=f\"x='0':y='420*{E}*cos(7*{U})'\"")
rep("color=c=0x2f3fa3","color=c=0x7a2e1d")
rep("enumerate(range(1,len(tm),3))","enumerate(range(2,len(tm),3))")
rep('hh="(hypot(X,1920-Y)/2210)"','hh="((X+0.3*Y)/1656)"')
rep("highpass=f=200,lowpass=f=700,tremolo=f=0.15:d=0.5,volume=0.12","highpass=f=70,lowpass=f=350,tremolo=f=0.2:d=0.6,volume=0.16")
icons="".join(f"ic['{k}']={v!r}\n" for k,v in icons61.S.items())
P_src='''P=[
(0.300,1.250,[["لَوْ مَلَكْتَ",0,130],["كُلَّ الدُّنْيَا",1,170]],'bag'),
(1.640,3.070,[["وَكُنْتَ مَا",0,140],["بِتَصَلِّي",1,200]],'case'),
(3.070,4.020,[["فَـ... أَنْتَ",0,150],["خَسْرَان",1,220]],'down'),
(4.020,5.450,[["تَخَيَّلْ أَنَّ",0,130],["أَكْثَرَ",1,190]],'thought'),
(5.450,6.080,[["أَهْلِ",0,130],["الْأَرْضِ",1,170]],'earth'),
(6.080,7.350,[["نَعِيمًا مِنَ",0,130],["الْكُفَّارِ",1,190]],'sofa'),
(7.350,8.780,[["لَوْ غُمِسَ",0,130],["غَمْسَةً",1,190]],'bowl'),
(8.780,9.770,[["وَاحِدَةً فِي",0,120],["النَّارِ",1,210]],'blaze'),
(9.770,11.120,[["فَلَا يَتَذَكَّرُ",0,120],["النَّعِيمَ",1,190]],'smoke'),
(11.120,11.960,[["فَهَلْ",0,140],["تَرْكُكَ",1,190]],'ask'),
(11.960,13.360,[["لِلصَّلَاةِ",0,150],["مُسْتَاهَل؟",1,190]],'mat2'),
(14.600,15.450,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,200]],None),
]
END=[["ذِكْرَى",1,130]]
FX=['pop']*(len(P)+2)
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
AN="AN=[(0.0,a0),(0.3,a0),(1.64,1.64),(9.77,9.77),(14.60,14.60),(15.45,a1)]\nANS="
s=re.sub(r"AN=\[.*?\]\nANS=",lambda m_:AN,s,count=1,flags=re.S)
open('build61.py','w').write(s)
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_].astype(float)
def L(y,stops):
    ys=[a for a,_ in stops]
    return np.stack([np.interp(y,ys,[c[k] for _,c in stops]) for k in range(3)],-1)
img=L(yy,[(0,(24,16,30)),(1100,(48,26,38)),(1800,(92,40,30)),(2304,(150,64,32))])
gl=np.exp(-(((xx-648)/520.0)**2+((yy-2250)/420.0)**2))
img=img*(1-0.6*gl[...,None])+np.array([255,140,50])*0.6*gl[...,None]
im=Image.fromarray(np.clip(img,0,255).astype(np.uint8)).convert('RGBA')
ov=Image.new('RGBA',im.size,(0,0,0,0));d=ImageDraw.Draw(ov)
for k,(x0,w) in enumerate([(80,150),(330,110),(560,190),(850,130),(1060,160)]): d.rectangle([x0,0,x0+w,2304],fill=(255,255,255,10))
d.ellipse([-200,-200,500,500],fill=(201,119,47,22))
im=Image.alpha_composite(im,ov.filter(ImageFilter.GaussianBlur(6))).convert('RGB')
a_=np.array(im).astype(float);rg=np.random.default_rng(61);a_+=rg.normal(0,3,a_.shape[:2])[...,None]
Image.fromarray(np.clip(a_,0,255).astype(np.uint8)).save('c/bg61.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
em=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(3,8))) for _ in range(40)]
def d1(d_,ox,oy):
    for x,y,r in em: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(255,150,60,200))
sm=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(300,520)),int(rg.integers(30,60))) for _ in range(6)]
def d2(d_,ox,oy):
    for x,y,w,h in sm: d_.ellipse([x+ox-w//2,y+oy-h,x+ox+w//2,y+oy+h],fill=(150,130,140,60))
mk('c/dust21.png',d1,1.5);mk('c/dust22.png',d2,35)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.6)/0.8,0,1)
a[...,0]=0;a[...,1]=0;a[...,2]=0;a[...,3]=(150*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig13.png')
print('ok')
