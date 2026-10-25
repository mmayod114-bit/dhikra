import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
s=open('build40.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("7e9fa694*.mp3","54ab48c2*.mp3");rep("'sukut.mp4'","'jawwal.mp4'");rep("c/bg32.png","c/bg33.png")
# layout: text upper, icon lower in a rounded frame; line-art icons
s=re.sub(r"    ico=f'<svg viewBox=.*?' if ik else ''\n",lambda m:"""    ico=f'<div style="{vt}width:470px;height:470px;border-radius:100px;border:3px solid rgba(255,255,255,.38);background:linear-gradient(160deg,rgba(255,255,255,.13),rgba(255,255,255,.02));box-shadow:0 0 70px rgba(255,170,110,.28);display:flex;align-items:center;justify-content:center;margin-top:90px"><svg viewBox="0 0 200 200" width="340" height="340" style="filter:drop-shadow(0 0 16px rgba(255,205,150,.65))">{ic[ik]}</svg></div>' if ik else ''\n""",s,count=1,flags=re.S)
rep("justify-content:center;direction:rtl","justify-content:{'flex-start' if ik else 'center'};padding-top:{430 if ik else 0}px;box-sizing:border-box;direction:rtl")
rep("{(txt+ico) if below else (ico+txt)}","{txt+ico}")
# camera pull-back + grade
rep("(1+0.07*t/{T})/2)*2':h='trunc(2304*(1+0.07*t/{T})","(1.09-0.07*t/{T})/2)*2':h='trunc(2304*(1.09-0.07*t/{T})")
rep("hue=h='-10+22*t/{T}'","hue=h='14-26*t/{T}'")
# falling bubbles instead of rising dust
rep("y='-mod(t*17,960)'","y='-960+mod(t*14,960)'");rep("y='-mod(t*46,960)'","y='-960+mod(t*38,960)'")
# text variant 5 (zoom settle), icon offset, exit downward
rep("d=(2*i+1)%4","d=(2*i+3)%5")
rep("""            else: xy=f"x='-280*{E}':y='0'\"""","""            elif d==4:
                pre=f"scale=w='trunc(iw*(1.28-0.28*(1-{E}))/2)*2':h='trunc(ih*(1.28-0.28*(1-{E}))/2)*2':eval=frame,"
                xy="x='(W-w)/2':y='(H-h)/2'"
            else: xy=f"x='-280*{E}':y='0'\"""")
rep("d=(i+1)%3","d=(i+2)%3")
rep("""xy=xy[:i0]+"("+xy[i0:-1]+")-"+EX+"'\"""","""xy=xy[:i0]+"("+xy[i0:-1]+")+"+EX+"'\"""")
# curtain transition (two glass panels), odd boundaries only
rep("""    for k_ in range(1,len(tm)): ins+=["-loop","1","-framerate","60","-t","0.6","-i","c/bloom.png"]""","""    for k_ in range(1,len(tm),2): ins+=["-loop","1","-framerate","60","-t","0.8","-i","c/curtL.png","-loop","1","-framerate","60","-t","0.8","-i","c/curtR.png"]""")
rep("    nS=len(tm)-1","    nS=2*len(range(1,len(tm),2))")
s=re.sub(r"    for k_ in range\(1,len\(tm\)\):\n        a_=tm\[k_\]\[0\]\n.*?last=f\"st\{k_\}\"\n",lambda m:'''    for k_ in range(1,len(tm),2):
        a_=max(tm[k_][0]-0.3,0.0); iL=base+(k_-1); iR=iL+1
        op=f"abs(1-2*min(1,max(0,(t-{a_:.3f})/0.6)))"
        fc.append(f"[{iL}:v]format=rgba,setpts=PTS+{a_:.3f}/TB[cl{k_}]")
        fc.append(f"[{iR}:v]format=rgba,setpts=PTS+{a_:.3f}/TB[cr{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x='-540*{op}':y=0:eof_action=pass[sl{k_}]")
        fc.append(f"[sl{k_}][cr{k_}]overlay=x='1080-540*(1-{op})':y=0:eof_action=pass[st{k_}]");last=f"st{k_}"
''',s,count=1,flags=re.S)
# rain-like ambience
rep("anoisesrc=color=brown:amplitude=0.5","anoisesrc=color=pink:amplitude=0.5")
rep("lowpass=f=380,volume=0.045","highpass=f=1400,lowpass=f=5200,tremolo=f=0.35:d=0.5,volume=0.03")
# icons (monoline language)
G='<g fill="none" stroke="#eaf6ff" stroke-width="7" stroke-linecap="round" stroke-linejoin="round">'
Y='stroke="#FFD21F"'
S={}
S['phone_line']=G+'<rect x="60" y="20" width="80" height="160" rx="16"/><path d="M88 36H112M90 164H110"/><path d="M72 70L98 96L84 122L120 152" '+Y+'/></g>'
S['two_ways']=G+'<path d="M100 184V122"/><path d="M100 122Q100 88 58 56" stroke-dasharray="3 14" opacity=".7"/><path d="M100 122Q100 88 142 56"/><path d="M142 56L126 58M142 56L140 72" '+Y+'/></g>'
S['screen_play']=G+'<rect x="26" y="46" width="148" height="104" rx="14"/><path d="M100 150V172M66 174H134"/><path d="M86 80L86 118L122 99Z" fill="#FFD21F" stroke="#FFD21F"/></g>'
S['wave_bars']=G+'<path d="M44 84V116M72 62V138M100 40V160" '+Y+'/><path d="M128 62V138M156 84V116"/></g>'
S['spiral']=G+'<path d="M100 36A64 64 0 1 1 36 100"/><path d="M100 62A38 38 0 1 1 62 100"/><path d="M100 86A14 14 0 1 1 86 100" '+Y+'/></g>'
S['alert_tri']=G+'<path d="M100 26L176 160H24Z"/><path d="M100 78V118" '+Y+'/><circle cx="100" cy="140" r="4" fill="#FFD21F" stroke="#FFD21F"/></g>'
S['alarm_dawn']=G+'<circle cx="100" cy="112" r="56"/><path d="M100 112V80M100 112L122 124" '+Y+'/><path d="M50 58Q66 34 90 44M150 58Q134 34 110 44"/><path d="M62 162L50 180M138 162L150 180"/></g>'
S['phone_book']=G+'<rect x="52" y="18" width="96" height="164" rx="16"/><path d="M70 92Q85 80 100 92Q115 80 130 92V132Q115 120 100 132Q85 120 70 132Z"/><path d="M100 92V132" '+Y+'/><path d="M82 52H118"/></g>'
S['heart_line']=G+'<path d="M100 172C30 120 34 56 74 50C92 48 100 62 100 70C100 62 108 48 126 50C166 56 170 120 100 172Z" '+Y+'/></g>'
S['clip_frame']=G+'<rect x="54" y="22" width="92" height="156" rx="16"/><path d="M88 74L88 112L120 93Z" fill="#FFD21F" stroke="#FFD21F"/><path d="M70 150H130"/><path d="M70 150H100" '+Y+'/></g>'
S['scale_full']=G+'<path d="M100 28V170M64 172H136"/><path d="M36 54L164 70"/><path d="M36 54L20 108H52Z"/><path d="M164 70L148 124H180Z"/><circle cx="164" cy="112" r="5" fill="#FFD21F" stroke="#FFD21F"/></g>'
S['phone_glow']=G+'<rect x="62" y="64" width="76" height="120" rx="14"/><path d="M88 168H112"/><path d="M78 46L100 24L122 46" '+Y+'/><path d="M64 28Q100 -2 136 28" opacity=".6"/></g>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0,2.135,[["جَوَّالُكَ مُمْكِنْ يَكُونُ",0],["سَبَبًا فِي هَلَاكِكَ",1]],'phone_line'),
(2.325,3.11,[["أَوْ نَجَاتِكَ،",1]],'two_ways'),
(3.35,5.58,[["إِذَا بِتَسْتَخْدِمُهُ عَلَى شَانِ",0],["تَتابِعِ مُسَلْسَلَاتٍ",1]],'screen_play'),
(5.69,6.66,[["أَوْ تَسْمَعِ أَغَانِي",1]],'wave_bars'),
(6.77,8.2,[["أَوْ بِيلهيك عَنْ",0],["طَاعَةِ اللَّهِ",1]],'spiral'),
(8.43,9.1,[["فَانْتَبِهْ.",1]],'alert_tri'),
(9.32,12.445,[["لَكِنْ إِذَا بِتَسْتَخْدِمُهُ عَلَى شَانِ",0],["تُحط مُنَبِّهًا لِصَلَاةِ الْفَجْرِ",1]],'alarm_dawn'),
(12.565,15.34,[["أَوْ تُرَاجِعُ حِفْظَكَ وَتُسَمِّعُ",0],["لِنَفْسِكَ مِنْ كِتَابِ اللَّهِ:",1]],'phone_book'),
(16.4,17.335,[["﴿هَذَانِ خَصْمَانِ",1]],None),
(17.335,18.57,[["اخْتَصَمُوا فِي رَبِّهِمْ﴾",1],["الحج: ١٩",0]],None),
(19.34,20.67,[["أَوْ حَتَّى تَحُطُّ",0],["لَايِكَاتٍ",1]],'heart_line'),
(20.67,21.8,[["عَلَى مَقَاطِعَ دِينِيَّةٍ،",1]],'clip_frame'),
(21.94,24.03,[["فَكُلُّ هَذَا رَحْ يَكُونُ",0],["بِمِيزَانِ حَسَنَاتِكَ.",1]],'scale_full'),
(24.03,25.8,[],'phone_glow'),
(25.8,26.745,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["﴿هَذَانِ خَصْمَانِ اخْتَصَمُوا فِي رَبِّهِمْ﴾",1],["الحج: ١٩  ·  ذِكْرَى",0]]
FX=['click','pop','tick','swish','rustle','thud','pop','tick','drop','rustle','pop','swish','thud','pop','click','thud']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,2.135,2.325,3.11,3.35,8.2,8.43,8.97,9.32,12.445,12.565,15.34,16.4,18.57,19.34,21.8,21.94,24.03,25.8,26.745]
    A=[0.19,2.09,2.77,3.58,3.83,7.89,8.27,9.46,9.68,11.87,12.29,14.71,15.19,19.07,19.93,21.68,22.19,23.89,25.9,26.71]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build41.py','w').write(s)
# assets
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W];t=yy/H
c0=np.array([72,22,36]);c1=np.array([14,18,42])
img=c0*(1-t[...,None])+c1*t[...,None]
g=np.exp(-(((xx-W*0.18)/(W*0.5))**2+((yy-H*0.82)/(H*0.22))**2))
img=img+g[...,None]*np.array([190,90,40])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg33.png')
rng=np.random.default_rng(41)
def bubbles(n,rmin,rmax,alpha,blur,name):
    im=Image.new('RGBA',(1080,2880),(0,0,0,0))
    for k in range(3):
        lay=Image.new('RGBA',(1080,960),(0,0,0,0));d=ImageDraw.Draw(lay)
        for _ in range(n):
            x,y=rng.integers(0,1080),rng.integers(0,960);r=int(rng.integers(rmin,rmax))
            d.ellipse([x-r,y-r,x+r,y+r],outline=(255,225,190,alpha),width=3)
        im.paste(lay.filter(ImageFilter.GaussianBlur(blur)),(0,960*k))
    im.save(name)
bubbles(12,8,26,110,0.8,'c/dust1.png');bubbles(5,50,110,34,6,'c/dust2.png')
# note: periodic tiling needs identical tiles; regenerate with same layer
def tile(name,n,rmin,rmax,alpha,blur,w):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d=ImageDraw.Draw(lay)
    for _ in range(n):
        x,y=rng.integers(0,1080),rng.integers(0,960);r=int(rng.integers(rmin,rmax))
        d.ellipse([x-r,y-r,x+r,y+r],outline=(255,225,190,alpha),width=w)
    lay=lay.filter(ImageFilter.GaussianBlur(blur));im=Image.new('RGBA',(1080,2880),(0,0,0,0))
    for k in range(3): im.paste(lay,(0,960*k))
    im.save(name)
tile('c/dust1.png',12,8,26,110,0.8,3);tile('c/dust2.png',5,50,110,34,6,5)
# curtains
def curt(name,left):
    a=np.zeros((1920,540,4),np.uint8);xs=np.arange(540)
    edge=np.clip((540-xs)/90.0,0,1) if left else np.clip(xs/90.0,0,1)
    alpha=(0.62*edge*255).astype(np.uint8)
    a[...,0]=22;a[...,1]=10;a[...,2]=26;a[...,3]=alpha[None,:]
    ln=539 if left else 0
    a[:,ln-2 if left else 0:ln+1 if left else 3,0]=255;a[:,ln-2 if left else 0:ln+1 if left else 3,1]=200;a[:,ln-2 if left else 0:ln+1 if left else 3,2]=120;a[:,ln-2 if left else 0:ln+1 if left else 3,3]=140
    Image.fromarray(a,'RGBA').save(name)
curt('c/curtL.png',True);curt('c/curtR.png',False)
yy2,xx2=np.mgrid[0:1920,0:1080];a=np.clip((yy2-1200)/720.0,0,1)**1.5*0.5+np.clip((300-yy2)/300.0,0,1)*0.25
v=np.zeros((1920,1080,4),np.uint8);v[...,3]=(a*255).astype(np.uint8)
Image.fromarray(v,'RGBA').save('c/vig.png')
