import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
import icons63
s=open('build61.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:80],s.count(a))
    s=s.replace(a,b)
D='/tmp/claude-0/-home-claude/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/scratchpad/'
rep(repr(D+'v61.mp3'),repr(D+'v63.mp3'))
rep("'salat.mp4'","'kalima2.mp4'");rep("c/bg61.png","c/bg63.png")
rep("('dust21','dust22','ring','vig13')","('dust31','dust32','ring63','vig14')")
newH=r'''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (120 if len(l)>1 else 190)
        st='color:#D7FF3A' if y else 'color:#FFFFFF'
        t+='<div class="ln" style="display:inline-block;font-size:%dpx;line-height:1.25;white-space:nowrap;%s">%s</div><br>'%(sz,st,tt)
    ty=230 if ik else 690
    band='background:linear-gradient(90deg,rgba(30,8,110,.9),rgba(150,16,120,.9));border-top:10px solid #D7FF3A;border-bottom:10px solid #D7FF3A;width:1320px;padding:34px 0;transform:rotate(-6deg);'
    txt='<div style="%sposition:absolute;left:-120px;top:%dpx;width:1320px;display:flex;justify-content:center"><div style="%s">%s</div></div>'%(vi,ty,band,t)
    ico=''
    if ik:
        ico=('<div style="%sposition:absolute;left:200px;top:1010px;width:680px;height:680px;transform:rotate(4deg)">'%vt+
             '<svg viewBox="0 0 200 200" width="680" height="680" style="filter:drop-shadow(0 20px 0 rgba(10,0,60,.5))">%s</svg></div>'%ic[ik])
    js="<script>document.querySelectorAll('.ln').forEach(function(e){var w=e.getBoundingClientRect().width;if(w>930){e.style.fontSize=(parseFloat(getComputedStyle(e).fontSize)*930/w)+'px';}});</script>"
    return '<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">'+txt+ico+js+'</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("scale=w='trunc(1296*1.0/2)*2':h='trunc(2304*1.0/2)*2':eval=frame,crop=1080:1920:x='216*t/{T}':y='384*(1-t/{T})'",
    "scale=w='trunc(1296*(1.0+0.05*pow(sin(t*2.3),2))/2)*2':h='trunc(2304*(1.0+0.05*pow(sin(t*2.3),2))/2)*2':eval=frame,crop=1080:1920:x='(iw-ow)/2+80*sin(t*0.9)':y='(ih-oh)/2'")
rep("x='-mod(t*30,1080)':y='-540+30*sin(t/3)'","x='-mod(t*520,1080)':y='-480'")
rep("x='-1080+60*sin(t/3)':y='-mod(t*70,960)'","x='-1080+80*sin(t*0.8)':y='-mod(t*170,960)'")
rep("x='-300+120*sin(t/5)':y='1100+160*cos(t/6)'","x='-60+90*sin(t*1.1)':y='900+80*cos(t*0.9)'")
rep("d=(2*i+3)%5","d=(3*i+1)%5");rep("d=(i+2)%3","d=(2*i+1)%3")
rep("xy=f\"x='0':y='420*{E}*cos(7*{U})'\"","xy=f\"x='0':y='560*{E}*cos(9*{U})'\"")
rep("U=f\"min(1,max(0,(t-{a_s:.3f})/0.45))\"","U=f\"min(1,max(0,(t-{a_s:.3f})/0.3))\"")
rep("a=max(m(c[0])-t0,0.0) if i else 0.0","a=max(m(c[0])-t0,0.0) if i else max(m(c[0])-0.45,0.0)")
rep("color=c=0x7a2e1d","color=c=0xd7ff3a")
rep("enumerate(range(2,len(tm),3))","enumerate(range(1,len(tm),2))")
rep('hh="((X+0.3*Y)/1656)"','hh="((X/1080+0.35*mod(floor(Y/192),2))/1.35)"')
rep("highpass=f=70,lowpass=f=350,tremolo=f=0.2:d=0.6,volume=0.16","highpass=f=400,lowpass=f=5000,tremolo=f=0.35:d=0.5,volume=0.07")
icons="".join(f"ic['{k}']={v!r}\n" for k,v in icons63.S.items())
P_src='''P=[
(0.96,2.15,[["كَلِمَةٌ",0,150],["طَيِّبَةٌ",1,190]],'hb',[('heart2',150,830,150,0.25,'pop'),('heart2',930,790,110,0.4,'pop')]),
(2.16,3.24,[["مُمْكِنْ تَكُونْ",0,120],["سَبَبْ",1,200]],'dominoes',[('fwd',900,820,150,0.3,'zip1')]),
(3.36,4.54,[["فِي تَغْيِيرِ",0,120],["حَيَاةِ غَيْرِكَ",1,150]],'sprout',[('rise',160,820,140,0.3,'flutter')]),
(4.58,5.90,[["كَيْفَ؟",1,230]],None),
(6.00,6.84,[["نَعَمْ،",1,230]],None),
(6.84,8.64,[["مِثْلَ مَا",0,130],["سَمِعْتَ",1,190]],'wave',[('wave',170,810,140,0.25,'zip3'),('wave',920,830,140,0.35,'zip2')]),
(8.72,9.60,[["كَمْ مِنْ",0,130],["أَشْخَاصٍ",1,180]],'trio',[('heart2',160,830,130,0.25,'pop'),('heart2',920,800,130,0.4,'pop')]),
(9.60,11.00,[["تَصَالَحُوا",1,160],["وَأَصْلَحُوا",0,140]],'bridge',[('fwd',920,820,140,0.3,'zip2')]),
(11.00,12.20,[["مَا بَيْنَهُمْ",0,150],["بِسَبَبِ",1,170]],None),
(12.22,13.26,[["كَلِمَةٍ طَيِّبَةٍ",1,170]],None),
(13.26,15.42,[["وَكَمْ مِنْ شَخْصٍ",0,120],["حَافَظَ عَلَى بَيْتِهِ",1,130]],'roof',[('heart2',160,820,130,0.3,'pop')]),
(15.64,17.50,[["بِسَبَبِ كَلِمَةٍ",0,130],["أَوْ نَصِيحَةٍ",1,150]],'paperl'),
(18.62,20.40,[["طَيِّبَةٍ",1,170],["مِنْ شَخْصٍ",0,140]],'feather'),
(20.46,21.50,[["يُرِيدُ لَهُ",0,140],["الْخَيْرَ",1,190]],'heart2',[('hb',160,820,150,0.2,'pop'),('hb',920,800,120,0.35,'pop')]),
(21.55,23.25,[["وَكَمْ وَكَمْ وَكَمْ",1,160]],None),
(23.26,24.70,[["إِلَى مَا",0,140],["آخِرِهِ",1,180]],'fwd'),
(24.76,27.34,[["فَلَا تَسْتَهِينْ بِالْكَلِمَةِ",0,110],["الطَّيِّبَةِ",1,170]],'hb'),
(27.42,28.60,[["فَقَدْ تَجِدْ لَهَا",0,120],["أَجْرًا",1,190]],'gem',[('gem',150,830,120,0.2,'coin'),('gem',930,800,130,0.35,'coin')]),
(28.60,30.36,[["عَظِيمًا",1,170],["يَتَزَايَدْ",0,150]],'rise',[('fwd',920,820,140,0.3,'zip1')]),
(30.36,31.00,[["فِي",0,130],["رَصِيدِكَ",1,170]],'ledger'),
(31.00,32.50,[["يَوْمَ",0,140],["الْقِيَامَةِ",1,170]],'cal',[('ledger',160,820,140,0.25,'cardflip')]),
(32.52,34.64,[["وَتَذَكَّرْ",0,150],["هَذِهِ الْكَلِمَةَ",1,140]],None),
(34.74,35.60,[["اتَّقِ اللَّهَ",1,200]],None),
]
END=[["ذِكْرَى",1,130]]
FX=['pop']*(len(P)+2)
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
AN="AN=[(0.0,a0),(0.96,0.96),(36.0,36.0),(36.3,a1)]\nANS="
s=re.sub(r"AN=\[.*?\]\nANS=",lambda m_:AN,s,count=1,flags=re.S)
open('build64.py','w').write(s)
# assets
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_].astype(float)
t=np.clip((xx/W_*0.45+yy/H_*0.85),0,1)
c0=np.array([22,40,255.]);c1=np.array([120,30,230.]);c2=np.array([60,6,120.])
img=np.where(t[...,None]<0.5,c0+(c1-c0)*(t[...,None]/0.5),c1+(c2-c1)*((t[...,None]-0.5)/0.5))
gl=np.exp(-(((xx-648)/560.0)**2+((yy-2300)/460.0)**2))
img=img*(1-0.7*gl[...,None])+np.array([255,46,147])*0.7*gl[...,None]
im=Image.fromarray(np.clip(img,0,255).astype(np.uint8)).convert('RGBA')
ov=Image.new('RGBA',im.size,(0,0,0,0));d=ImageDraw.Draw(ov);rg=np.random.default_rng(63)
for k in range(26):
    y0=int(rg.integers(0,H_));x0=int(rg.integers(-200,W_-300));ln=int(rg.integers(300,900));th=int(rg.integers(4,22))
    col=[(32,227,255,40),(215,255,58,34),(255,255,255,24)][k%3]
    d.polygon([(x0,y0),(x0+ln,y0-int(ln*0.18)),(x0+ln,y0-int(ln*0.18)+th),(x0,y0+th)],fill=col)
im=Image.alpha_composite(im,ov.filter(ImageFilter.GaussianBlur(3))).convert('RGB')
a_=np.array(im).astype(float);a_+=rg.normal(0,3,a_.shape[:2])[...,None]
Image.fromarray(np.clip(a_,0,255).astype(np.uint8)).save('c/bg63.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
em=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(4,9))) for _ in range(30)]
def d1(d_,ox,oy):
    for x,y,r in em: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(215,255,58,190))
sl=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(160,420))) for _ in range(14)]
def d2(d_,ox,oy):
    for x,y,w in sl: d_.rounded_rectangle([x+ox,y+oy,x+ox+w,y+oy+4],radius=2,fill=(255,255,255,110))
mk('c/dust31.png',d1,1.5);mk('c/dust32.png',d2,1.0)
rr=np.mgrid[0:1200,0:1200];r2=np.sqrt(((rr[1]-600)/600.0)**2+((rr[0]-600)/600.0)**2)
g=np.clip(1-r2,0,1)**2
a=np.zeros((1200,1200,4),np.uint8);a[...,0]=255;a[...,1]=46;a[...,2]=147;a[...,3]=(120*g).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/ring63.png')
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.6)/0.8,0,1);a[...,3]=(120*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig14.png')
print('ok')
