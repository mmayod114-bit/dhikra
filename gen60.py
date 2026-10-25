import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
import icons60
s=open('build59.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:80],s.count(a))
    s=s.replace(a,b)
D='/tmp/claude-0/-home-claude/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/scratchpad/'
rep(repr(D+'v59.mp3'),repr(D+'v60.mp3'))
rep("'tareeqan.mp4'","'muamala.mp4'");rep("c/bg59.png","c/bg60.png")
rep("('dust17','dust18','ring','vig11')","('dust19','dust20','ring','vig12')")
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        st='color:#FFC857' if y else 'color:#FFF4DC'
        t+=f'<div style="font-size:{sz}px;line-height:1.22;white-space:nowrap;{st}">{tt}</div>'
    ty=120 if ik else 610
    pan='background:rgba(47,63,163,.95);border-radius:30px;padding:44px 74px;box-shadow:0 20px 0 rgba(43,39,36,.25);outline:5px solid rgba(255,244,220,.55);outline-offset:-22px;'
    txt=f'<div style="{vi}position:absolute;left:0;top:{ty}px;height:700px;width:1080px;display:flex;flex-direction:column;justify-content:center;align-items:center"><div style="{pan}">{t}</div></div>'
    ico=''
    if ik:
        ico=(f'<div style="{vt}position:absolute;left:250px;top:960px;width:580px;height:580px;border-radius:290px;background:rgba(255,248,230,.92);box-shadow:0 18px 0 rgba(43,39,36,.2)"></div>'
             f'<div style="{vt}position:absolute;left:300px;top:1010px;width:480px;height:480px;transform:rotate(4deg)">'
             f'<svg viewBox="0 0 200 200" width="480" height="480">{ic[ik]}</svg></div>')
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("scale=w='trunc(1296*(1.24-0.12*t/{T})/2)*2':h='trunc(2304*(1.24-0.12*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2+50*sin(t/5)':y='(ih-1920)/2-80+160*t/{T}'",
    "scale=w='trunc(1296*1.0/2)*2':h='trunc(2304*1.0/2)*2':eval=frame,crop=1080:1920:x='108+108*sin(t/3)':y='192+60*sin(t/4+1)'")
rep("x='mod(t*16,1080)-1080':y='-300'","x='-mod(t*24,1080)':y='-mod(t*18,960)'")
rep("x='-mod(t*20,1080)':y='mod(t*30,960)-960'","x='-1080+40*sin(t/2)':y='-mod(t*45,960)'")
rep("x='-200+160*sin(t/6)':y='20+90*cos(t/5)'","x='600+200*cos(t/6)':y='1300+120*sin(t/5)'")
rep("d=(3*i+2)%5","d=(4*i+1)%5");rep("d=(i+1)%3","d=(2*i+2)%3")
rep("xy=f\"x='0':y='-320*{E}*cos(9*{U})+10*sin(4*t)*{U}'\"","xy=f\"x='-440*{E}*cos(9*{U})':y='10*sin(4*t)*{U}'\"")
rep("color=c=0x14304f","color=c=0x2f3fa3")
rep("enumerate(range(2,len(tm),3))","enumerate(range(1,len(tm),3))")
rep('hh="((atan2(X-540,960-Y)+PI)/(2*PI))"','hh="(hypot(X,1920-Y)/2210)"')
rep("highpass=f=900,lowpass=f=3200,tremolo=f=6:d=0.5,volume=0.05","highpass=f=200,lowpass=f=700,tremolo=f=0.15:d=0.5,volume=0.12")
S=icons60.S
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.150,1.060,[["عَامِلِ",0,130],["النَّاسَ",1,190]],'pair'),
(1.060,2.170,[["كَمَا",0,150],["تُحِبُّ",1,210]],'heart'),
(2.170,3.550,[["أَنْ يُعَامِلَكَ",0,120],["اللَّهُ",1,210]],'exchange'),
(3.550,4.910,[["إِذَا عَفَوْتَ،",0,130],["عَفَا عَنْكَ",1,170]],'gift'),
(5.500,6.530,[["وَإِذَا رَحِمْتَ،",0,120],["رُحِمْتَ",1,200]],'loop'),
(6.530,7.530,[["وَإِذَا سَتَرْتَ",0,120],["مُسْلِمًا،",1,190]],'umbrella'),
(7.530,8.580,[["سَتَرَكَ اللَّهُ",0,130],["عَزَّ وَجَلَّ",1,160]],'house'),
(9.040,9.800,[["بِالنِّهَايَةِ",1,170]],'cup'),
(9.800,10.370,[["أَنْتَ",0,140],["الْمُسْتَفِيدُ",1,170]],'chest'),
(10.850,12.430,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,200]],None),
]
END=[["ذِكْرَى",1,130]]
FX=['pop']*(len(P)+2)
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
AN="AN=[(0.0,a0),(0.15,a0),(5.50,5.50),(9.04,9.04),(10.85,10.85),(12.43,a1)]\nANS="
s=re.sub(r"AN=\[.*?\]\nANS=",lambda m_:AN,s,count=1,flags=re.S)
open('build60.py','w').write(s)
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_].astype(float)
def L(y,stops):
    ys=[a for a,_ in stops]
    return np.stack([np.interp(y,ys,[c[k] for _,c in stops]) for k in range(3)],-1)
img=L(yy,[(0,(248,238,216)),(900,(243,220,184)),(1600,(236,190,150)),(2304,(214,150,112))])
im=Image.fromarray(np.clip(img,0,255).astype(np.uint8)).convert('RGBA')
ov=Image.new('RGBA',im.size,(0,0,0,0));d=ImageDraw.Draw(ov)
d.ellipse([-300,1400,700,2400],fill=(47,63,163,40));d.ellipse([700,-200,1500,600],fill=(210,96,58,46))
d.rounded_rectangle([760,900,1400,1500],radius=300,fill=(227,167,47,40))
for k in range(0,2304,96): d.line([(0,k),(1296,k-300)],fill=(255,255,255,26),width=18)
im=Image.alpha_composite(im,ov.filter(ImageFilter.GaussianBlur(4))).convert('RGB')
a_=np.array(im).astype(float);rg=np.random.default_rng(60);a_+=rg.normal(0,3,a_.shape[:2])[...,None]
Image.fromarray(np.clip(a_,0,255).astype(np.uint8)).save('c/bg60.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
bu=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(10,34))) for _ in range(26)]
def d1(d_,ox,oy):
    for x,y,r in bu: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],outline=(255,250,235,190),width=4)
lp=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(220,420)),int(rg.integers(40,80))) for _ in range(6)]
def d2(d_,ox,oy):
    for x,y,w,h in lp: d_.ellipse([x+ox-w//2,y+oy-h,x+ox+w//2,y+oy+h],fill=(255,244,214,70))
mk('c/dust19.png',d1,1.0);mk('c/dust20.png',d2,40)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.66)/0.8,0,1)
a[...,0]=60;a[...,1]=40;a[...,2]=90;a[...,3]=(90*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig12.png')
print('ok')
