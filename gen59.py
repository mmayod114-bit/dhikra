import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
import icons59
s=open('build58.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:80],s.count(a))
    s=s.replace(a,b)
D='/tmp/claude-0/-home-claude/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/scratchpad/'
rep(repr(D+'v58.mp3'),repr(D+'v59.mp3'))
rep("'tahajjud.mp4'","'tareeqan.mp4'");rep("c/bg50.png","c/bg59.png")
rep("('dust15','dust16','ring','vig10')","('dust17','dust18','ring','vig11')")
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        if y: st='color:#E4572E'
        else: st='color:#14304F'
        t+=f'<div style="font-size:{sz}px;line-height:1.22;white-space:nowrap;{st}">{tt}</div>'
    ty=1000 if ik else 620
    pan='background:rgba(255,255,255,.88);border-radius:72px;padding:34px 64px;box-shadow:0 22px 0 rgba(20,48,79,.16);'
    txt=f'<div style="{vi}position:absolute;left:0;top:{ty}px;height:700px;width:1080px;display:flex;flex-direction:column;justify-content:center;align-items:center"><div style="{pan}">{t}</div></div>'
    ico=''
    if ik:
        ico=(f'<div style="{vt}position:absolute;left:250px;top:210px;width:600px;height:600px;transform:rotate(-5deg)">'
             f'<svg viewBox="0 0 200 200" width="600" height="600" style="filter:drop-shadow(14px 18px 0 rgba(20,48,79,.18))">{ic[ik]}</svg></div>')
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("scale=w='trunc(1296*(1.10+0.12*t/{T})/2)*2':h='trunc(2304*(1.10+0.12*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2+30*sin(t/4)':y='(ih-1920)/2+40*cos(t/5)'",
    "scale=w='trunc(1296*(1.24-0.12*t/{T})/2)*2':h='trunc(2304*(1.24-0.12*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2+50*sin(t/5)':y='(ih-1920)/2-80+160*t/{T}'")
rep("x='-mod(t*14,1080)':y='-640'","x='mod(t*16,1080)-1080':y='-300'")
rep("x='-1080+60*sin(t/2)':y='-mod(t*38,960)'","x='-mod(t*20,1080)':y='mod(t*30,960)-960'")
rep("x='150+330*cos(t/7)':y='820+140*sin(t/5)'","x='-200+160*sin(t/6)':y='20+90*cos(t/5)'")
rep("d=(2*i+1)%5","d=(3*i+2)%5");rep("d=(2*i+1)%3","d=(i+1)%3")
rep("xy=f\"x='0':y='320*{E}*cos(9*{U})+10*sin(4*t)*{U}'\"","xy=f\"x='0':y='-320*{E}*cos(9*{U})+10*sin(4*t)*{U}'\"")
rep("color=c=0x0a3b38","color=c=0x14304f")
rep("enumerate(range(1,len(tm),3))","enumerate(range(2,len(tm),3))")
s=re.sub(r'        hh=".*?"\n        ge=".*?"\n',lambda m:'''        hh="((atan2(X-540,960-Y)+PI)/(2*PI))"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lt("+hh+",min(1,T/0.4))*gte("+hh+",max(0,(T-0.4)/0.4))'"
''',s,count=1,flags=re.S)
rep("highpass=f=1800,lowpass=f=7500,tremolo=f=0.9:d=0.3,volume=0.04","highpass=f=900,lowpass=f=3200,tremolo=f=6:d=0.5,volume=0.05")
S=icons59.S
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.670,1.650,[["قُدَّامَكْ",0,150],["طَرِيقَانْ؛",1,200]],'fork'),
(1.650,2.350,[["إِمَّا",0,140],["الْجَنَّةُ",1,200]],'palm'),
(2.350,3.550,[["أَوْ",0,150],["النَّارُ",1,210]],'fire'),
(3.550,4.550,[["بِمَا أَنَّكْ",0,120],["تَسْمَعْنِي",1,180]],'waves'),
(4.550,5.950,[["فَلسَالَتَكْ",0,130],["عِنْدَكْ الْقُدْرَةُ",1,140]],'stairs'),
(5.950,8.200,[["لَوْ كُنْتَ مَاشِي",0,115],["بِطَرِيقٍ غَلَطْ،",1,150]],'turnback'),
(8.200,9.120,[["وَاللَّهُ",0,150],["عَزَّ وَجَلَّ",1,160]],'sun'),
(9.120,9.950,[["يَقْبَلُ",0,150],["تَوْبَتَكْ",1,200]],'heartret'),
(9.950,11.650,[["مَهْمَا فَعَلْتَ",0,130],["مِنْ مَعَاصِي،",1,170]],'stones'),
(11.650,12.450,[["مَهْمَا",0,150],["زَلَّيْتَ،",1,210]],'slip'),
(12.450,13.450,[["مَهْمَا",0,150],["أَخْطَأْتَ،",1,190]],'eraser'),
(13.450,15.250,[["بِالنِّهَايَةِ",0,140],["مِنْ أَسْمَاءِ",0,120],["اللَّهِ تَعَالَى",1,150]],'ribbon'),
(15.250,15.950,[["الْغَفُورُ،",1,220]],'mercy'),
(16.150,16.650,[["وَبَسْ.",1,230]],None),
(17.300,18.250,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,200]],None),
]
END=[["ذِكْرَى",1,130]]
FX=['pop']*(len(P)+2)
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
AN="AN=[(0.0,a0),(0.67,a0),(1.65,1.66),(2.35,2.72),(3.55,3.36),(4.55,4.48),(5.95,6.08),(8.20,7.87),(9.12,8.82),(9.95,9.50),(11.65,10.74),(12.45,11.42),(13.45,12.63),(15.25,14.67),(15.95,15.47),(16.15,15.79),(16.65,16.30),(17.30,17.23),(18.25,a1)]\nANS="
s=re.sub(r"AN=\[.*?\]\nANS=",lambda m_:AN,s,count=1,flags=re.S)
open('build59.py','w').write(s)
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_].astype(float)
def L(y,stops):
    ys=[a for a,_ in stops]
    return np.stack([np.interp(y,ys,[c[k] for _,c in stops]) for k in range(3)],-1)
img=L(yy,[(0,(86,156,224)),(900,(166,212,245)),(1500,(255,236,212)),(2000,(240,214,160)),(2304,(222,186,128))])
gl=np.exp(-(((xx-300)/330.0)**2+((yy-520)/330.0)**2))
img=img*(1-0.55*gl[...,None])+np.array([255,244,205])*0.55*gl[...,None]
dune=1980+60*np.sin(xx/210.0)+30*np.sin(xx/70.0+2)
img=np.where((yy>dune)[...,None],np.array([214,170,112]),img)
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg59.png')
rng=np.random.default_rng(59)
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
cl=[(int(rng.integers(0,1080)),int(rng.integers(0,900)),int(rng.integers(260,460)),int(rng.integers(28,52))) for _ in range(7)]
def d1(d_,ox,oy):
    for x,y,w,h in cl:
        d_.ellipse([x+ox-w//2,y+oy-h,x+ox+w//2,y+oy+h],fill=(255,255,255,170));d_.ellipse([x+ox-w//4,y+oy-int(h*1.7),x+ox+w//5,y+oy+h//2],fill=(255,255,255,170))
pts=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(3,6))) for _ in range(34)]
def d2(d_,ox,oy):
    for x,y,r in pts: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(255,232,170,170))
mk('c/dust17.png',d1,10);mk('c/dust18.png',d2,1.0)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.66)/0.8,0,1)
a[...,0]=255;a[...,1]=214;a[...,2]=170;a[...,3]=(80*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig11.png')
print('ok')
