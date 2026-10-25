import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
s=open('build45.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("03601b57*.mp3","b3ebfd1c*.mp3");rep("'ibtila.mp4'","'half.mp4'");rep("c/bg37.png","c/bg38.png")
# layout: big text on top, tilted sticker box with big icon below
rep("(76 if len(l)>1 else (150 if not ik else 96)) if j<2 else 54","(100 if len(l)>1 else (160 if not ik else 120)) if j<2 else 64")
rep("{panel}{ico+txt}","{txt+ico}")
rep("{310 if ik else 0}px","{190 if ik else 0}px")
rep("height:330px;margin-top:170px;display:flex","height:470px;display:flex")
rep("width:420px;height:420px;border-radius:50%;background:radial-gradient(circle,rgba(110,225,240,.18),rgba(110,225,240,0) 68%)","width:520px;height:520px;border-radius:120px;transform:rotate(-7deg);border:6px solid rgba(255,255,255,.55);background:linear-gradient(150deg,rgba(255,120,80,.30),rgba(255,190,60,.10));box-shadow:0 0 90px rgba(255,120,60,.30)")
rep('width="360" height="360"','width="400" height="400"')
rep("rgba(120,230,240,.55)","rgba(255,150,90,.6)");rep("rgba(120,230,240,.6)","rgba(255,150,90,.6)")
# camera: gentle roll + zoom-out
rep("[0:v]scale=w=","[0:v]rotate=a='0.03*sin(t/5)':ow=iw:oh=ih:c=black,scale=w=")
rep("(1.10+0.02*sin(t/4))","(1.13-0.03*t/{T})",2)
rep("x='(iw-1080)/2-90+180*t/{T}'","x='(iw-1080)/2+40*sin(t/2.5)'")
rep("y='(ih-1920)/2+110-220*t/{T}'","y='(ih-1920)/2+50*cos(t/3)'")
rep("hue=h='30-45*t/{T}'","hue=h='-25+35*t/{T}'")
rep("x='-1080+mod(t*16,1080)':y='-960+mod(t*22,960)'","x='-mod(t*9,1080)':y='-mod(t*48,960)'")
rep("x='-1080+mod(t*40,1080)':y='-960+mod(t*55,960)'","x='-mod(t*20,1080)':y='-mod(t*95,960)'")
rep("d=(4*i+3)%5","d=(2*i+1)%5");rep("d=i%3","d=(i+2)%3")
# ember dip transition
rep("""for k_ in range(2,len(tm),3): ins+=["-loop","1","-framerate","60","-t","0.8","-i","c/barA.png","-loop","1","-framerate","60","-t","0.8","-i","c/barB.png"]""","""for k_ in range(1,len(tm),2): ins+=["-loop","1","-framerate","60","-t","0.7","-i","c/dip.png"]""")
rep("    nS=2*len(range(2,len(tm),3))","    nS=len(range(1,len(tm),2))")
s=re.sub(r"    for j_,k_ in enumerate\(range\(2,len\(tm\),3\)\):\n.*?last=f\"st\{k_\}\"\n",lambda m:'''    for j_,k_ in enumerate(range(1,len(tm),2)):
        a_=max(tm[k_][0]-0.3,0.0); iA=base+j_
        fc.append(f"[{iA}:v]format=rgba,fade=t=in:st=0:d=0.3:alpha=1,fade=t=out:st=0.3:d=0.3:alpha=1,setpts=PTS+{a_:.3f}/TB[cl{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x=0:y=0:eof_action=pass[st{k_}]");last=f"st{k_}"
''',s,count=1,flags=re.S)
rep("lowpass=f=500,tremolo=f=0.11:d=0.9,volume=0.07","lowpass=f=260,tremolo=f=0.1:d=0.5,volume=0.11")
# icons: sticker style
def G(inner): return f'<g stroke="#fff" stroke-width="9" stroke-linecap="round" stroke-linejoin="round">{inner}</g>'
CO='#ff7a59';AM='#ffc23d';TE='#2ec4b6';SK='#5aa9ff'
S={}
S['envelope']=G(f'<rect x="20" y="48" width="160" height="108" rx="16" fill="{AM}"/><path d="M26 60L100 116L174 60" fill="none"/>')
S['calendar']=G(f'<rect x="28" y="40" width="144" height="136" rx="18" fill="#fff" stroke="#fff"/><rect x="28" y="40" width="144" height="40" rx="18" fill="{CO}"/><path d="M64 26V54M136 26V54" /><path d="M56 112H84M116 112H144M56 146H84" stroke="{SK}"/>')
S['oath_bubble']=G(f'<path d="M26 38H174Q188 38 188 52V120Q188 134 174 134H108L66 172V134H26Q12 134 12 120V52Q12 38 26 38Z" fill="{CO}"/><path d="M62 86H70M96 86H104M130 86H138" stroke="#fff"/>')
S['octagon']=G(f'<path d="M64 20H136L180 64V136L136 180H64L20 136V64Z" fill="#ff4a3a"/><path d="M100 60V112" stroke="#fff" stroke-width="13"/><circle cx="100" cy="142" r="8" fill="#fff"/>')
S['scroll']=G(f'<path d="M50 34H150Q164 34 164 48V152Q164 166 150 166H66Q50 166 50 150Z" fill="{AM}"/><path d="M76 74H138M76 100H138M76 126H112" stroke="#fff"/><circle cx="50" cy="48" r="14" fill="{CO}"/><circle cx="64" cy="152" r="14" fill="{CO}"/>')
S['link_broken']=G(f'<rect x="20" y="70" width="70" height="60" rx="30" fill="{TE}" transform="rotate(-18 55 100)"/><rect x="110" y="70" width="70" height="60" rx="30" fill="{CO}" transform="rotate(-18 145 100)"/><path d="M92 40L100 62M100 156L108 176" />')
S['folder']=G(f'<path d="M18 52Q18 40 30 40H78L96 62H170Q182 62 182 74V150Q182 162 170 162H30Q18 162 18 150Z" fill="{AM}"/><rect x="44" y="86" width="112" height="58" rx="8" fill="#fff" stroke="#fff"/><path d="M60 106H140M60 126H116" stroke="{SK}"/>')
S['clipboard']=G(f'<rect x="38" y="34" width="124" height="142" rx="16" fill="{SK}"/><rect x="72" y="20" width="56" height="30" rx="12" fill="{AM}"/><path d="M64 88H136M64 116H136M64 144H108" stroke="#fff"/>')
S['heart2']=G(f'<path d="M100 176C26 124 24 56 68 46C88 42 100 58 100 66C100 58 112 42 132 46C176 56 174 124 100 176Z" fill="{CO}"/>')
S['house2']=G(f'<path d="M24 100L100 32L176 100V172H24Z" fill="{TE}"/><rect x="82" y="116" width="36" height="56" rx="8" fill="{AM}"/><path d="M12 108L100 28L188 108" fill="none"/>')
S['megaphone']=G(f'<path d="M30 80H70L150 36V164L70 120H30Q18 120 18 108V92Q18 80 30 80Z" fill="{AM}"/><path d="M70 120L82 168H108L96 126" fill="{CO}"/>')
S['arcs']=G('<path d="M60 70Q90 100 60 130M100 50Q146 100 100 150M140 30Q202 100 140 170" fill="none"/>')
S['people']=G(f'<circle cx="100" cy="64" r="26" fill="{SK}"/><path d="M62 156Q62 100 100 100Q138 100 138 156Z" fill="{SK}"/><circle cx="40" cy="84" r="20" fill="{TE}"/><path d="M8 160Q8 116 40 116Q64 116 70 140V160Z" fill="{TE}"/><circle cx="160" cy="84" r="20" fill="{CO}"/><path d="M130 160V140Q136 116 160 116Q192 116 192 160Z" fill="{CO}"/>')
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src="""P=[
(0,0.70,[["سَلَامٌ عَلَيْكُمْ",1]],'envelope'),
(0.99,2.215,[["ظَهَرَ فِي آخِرِ فَتْرَةٍ",1]],'calendar'),
(2.215,4.165,[["ظَاهِرَةُ الْحَلْفَانِ",1],["بِغَيْرِ اللَّهِ عَزَّ وَجَلَّ",0]],'oath_bubble'),
(4.285,6.49,[["وَلَكِنْ الْغَائِبَ عَلَى الْأَغْلَبِيَّةِ",0],["أَنَّ هَذَا شِرْكٌ",1]],'octagon'),
(6.74,8.68,[["لِقَوْلِ النَّبِيِّ",0],["صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ:",1]],'scroll'),
(8.79,11.06,[["مَنْ حَلَفَ بِشَيْءٍ",0],["دُونَ اللَّهِ فَقَدْ أَشْرَكَ",1]],'link_broken'),
(11.23,13.33,[["وَغَيْرُهَا مِنَ الْأَحَادِيثِ",0],["فِي هَذَا الْبَابِ",1]],'folder'),
(13.62,15.655,[["وَمِنْ الْأَمْثِلَةِ عَنْ",0],["الْحَلْفَانِ بِغَيْرِ اللَّهِ",1]],'clipboard'),
(15.655,16.82,[["كَقَوْلِ",0],["وَحَيَاةِ أُمِّي",1]],'heart2'),
(16.82,17.585,[["وَحَيَاةِ أَبُويَ",1]],'house2',[('heart2',240,1330,120,0.1,'pop')]),
(17.585,18.065,[["وَالنَّبِيِّ",1]],None),
(18.065,18.57,[["وَالْكَعْبَةِ",1]],None),
(19.64,20.48,[["فَانْتَبِهُوا",0],["وَنَبِّهُوا",1]],'megaphone',[('arcs',830,820,180,0.2,'swish')]),
(20.48,21.49,[["النَّاسَ الَّذِينَ",0],["حَوْلَكُمْ",1]],'people'),
(22.25,25.4,[["وَبَسْ",0],["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["«مَنْ حَلَفَ بِغَيْرِ اللَّهِ فَقَدْ كَفَرَ أَوْ أَشْرَكَ»",1],["رَوَاهُ أَبُو دَاوُدَ (٣٢٥١) وَالتِّرْمِذِيُّ (١٥٣٥)",0],["ذِكْرَى",0]]
FX=['pop','tick','click','thud','rustle','drop','swish','click','pop','tick','thud','thud','swish','pop','thud','pop']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,0.70,0.99,6.49,6.74,11.06,11.23,13.33,13.62,18.57,19.64,21.49,22.25,22.92,24.46,25.4]
    A=[0.12,0.68,0.99,6.16,6.49,10.4,10.7,12.73,13.13,18.48,18.94,21.7,22.5,23.15,23.25,23.7]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build46.py','w').write(s)
H,Wd=2304,1296
yy,xx=np.mgrid[0:H,0:Wd];t=yy/H
img=np.array([48,14,18])*(1-t[...,None])+np.array([10,6,9])*t[...,None]
g=np.exp(-(((xx-Wd*0.5)/(Wd*0.55))**2+((yy-H*0.92)/(H*0.2))**2))
img=img+g[...,None]*np.array([190,70,25])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg38.png')
rng=np.random.default_rng(46)
def tile(name,n,r0,r1,alpha,blur):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d=ImageDraw.Draw(lay)
    for _ in range(n):
        x,y=int(rng.integers(0,1080)),int(rng.integers(0,960));r=int(rng.integers(r0,r1))
        for ox in(-1080,0,1080):
            for oy in(-960,0,960):
                d.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(255,150,60,alpha))
    lay=lay.filter(ImageFilter.GaussianBlur(blur));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(name)
tile('c/dust1.png',30,2,5,170,0.8);tile('c/dust2.png',4,30,70,24,12)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/540.0)**2+((yy2-960)/960.0)**2)
a=np.zeros((1920,1080,4),np.uint8);a[...,0]=(70-45*np.clip(r,0,1)).astype(np.uint8);a[...,1]=14;a[...,2]=12;a[...,3]=235
Image.fromarray(a,'RGBA').save('c/dip.png')
