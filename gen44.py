import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
s=open('build43.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("e10f48d9*.mp3","9ff44b6c*.mp3");rep("'muadh.mp4'","'rizq.mp4'");rep("c/bg35.png","c/bg36.png")
rep("            for (xk,cx,cy,sz,dl,fxn) in (c[4] if len(c)>4 else []):\n","            for (xk,cx,cy,sz,dl,fxn) in (c[4] if len(c)>4 else []):\n                dl=min(dl,max(0.0,(tm[i][1]-tm[i][0])*0.3))\n")
# framed glass card layout
rep("    return f'<body style=\"margin:0;width:1080px","""    panel=f'<div style="{vi}position:absolute;left:90px;top:225px;width:900px;height:1060px;border-radius:80px;border:3px solid rgba(255,225,170,.32);background:linear-gradient(170deg,rgba(255,255,255,.10),rgba(255,255,255,.025));box-shadow:0 0 90px rgba(240,190,90,.14)"></div>' if ik else ''
    return f'<body style="margin:0;width:1080px""")
rep("{txt+ico}</body>'","{panel}{txt+ico}</body>'")
rep("radial-gradient(circle,rgba(255,170,120,.22),rgba(255,170,120,0) 68%)","radial-gradient(circle,rgba(255,215,120,.22),rgba(255,215,120,0) 68%)")
# camera
rep("(1.10-0.03*t/{T})/2)*2':h='trunc(2304*(1.10-0.03*t/{T})","(1.12-0.05*t/{T})/2)*2':h='trunc(2304*(1.12-0.05*t/{T})")
rep("x='(iw-1080)/2-110+220*t/{T}'","x='(iw-1080)/2+60*sin(t/3)'")
rep("y='(ih-1920)/2+70*sin(t/4)'","y='(ih-1920)/2-100+200*t/{T}'")
rep("hue=h='12-30*t/{T}'","hue=h='-15+25*t/{T}'")
rep("y='-mod(t*12,960)'","y='-960+mod(t*10,960)'");rep("y='-mod(t*34,960)'","y='-960+mod(t*26,960)'")
rep("d=(3*i+1)%5","d=(2*i+2)%5");rep("d=(i+1)%3","d=(2*i+2)%3")
# ink-wipe transition (one tall soft panel rising)
rep("""for k_ in range(1,len(tm),2): ins+=["-loop","1","-framerate","60","-t","0.8","-i","c/slantL.png","-loop","1","-framerate","60","-t","0.8","-i","c/slantR.png"]""","""for k_ in range(1,len(tm),2): ins+=["-loop","1","-framerate","60","-t","1.0","-i","c/inkwipe.png"]""")
rep("    nS=2*len(range(1,len(tm),2))","    nS=len(range(1,len(tm),2))")
s=re.sub(r"    for k_ in range\(1,len\(tm\),2\):\n        a_=max.*?last=f\"st\{k_\}\"\n",lambda m:'''    for k_ in range(1,len(tm),2):
        a_=max(tm[k_][0]-0.37,0.0); iL=base+(k_-1)//2
        fc.append(f"[{iL}:v]format=rgba,setpts=PTS+{a_:.3f}/TB[cl{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x=0:y='1920-5920*min(1,max(0,(t-{a_:.3f})/0.8))':eof_action=pass[st{k_}]");last=f"st{k_}"
''',s,count=1,flags=re.S)
rep("anoisesrc=color=brown","anoisesrc=color=pink")
rep("highpass=f=120,lowpass=f=700,tremolo=f=0.2:d=0.6,volume=0.06","highpass=f=1000,lowpass=f=4200,tremolo=f=0.25:d=0.5,volume=0.028")
# icons
W_='fill="#eaf6ff"';Yl='fill="#FFD21F"';D='fill="#10242a"'
S={}
S['thought']=f'<path d="M50 40H150Q184 40 184 80Q184 118 150 118H100Q92 142 62 150Q76 134 74 118H50Q16 118 16 80Q16 40 50 40Z" {W_}/><circle cx="46" cy="164" r="12" {W_}/><circle cx="22" cy="184" r="7" {W_}/><path d="M100 62V98M88 74Q100 62 112 74Q112 86 100 86Q88 86 88 98Q100 110 112 98" fill="none" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/>'
S['coin_stack']=f'<ellipse cx="100" cy="150" rx="58" ry="20" {W_}/><rect x="42" y="118" width="116" height="32" {W_}/><ellipse cx="100" cy="118" rx="58" ry="20" {Yl}/><rect x="42" y="84" width="116" height="34" {Yl} opacity=".85"/><ellipse cx="100" cy="84" rx="58" ry="20" {Yl}/><ellipse cx="100" cy="84" rx="36" ry="10" fill="none" stroke="#10242a" stroke-width="5"/>'
S['coin']=f'<circle cx="100" cy="100" r="80" {Yl}/><circle cx="100" cy="100" r="58" fill="none" stroke="#10242a" stroke-width="8"/><path d="M100 66V134" stroke="#10242a" stroke-width="12" stroke-linecap="round"/>'
S['book_open']=f'<path d="M100 54Q62 30 20 44V160Q62 146 100 170Z" {W_}/><path d="M100 54Q138 30 180 44V160Q138 146 100 170Z" {Yl}/><path d="M36 76Q62 68 86 82M36 100Q62 92 86 106" fill="none" stroke="#10242a" stroke-width="7" stroke-linecap="round"/>'
S['magnify']=f'<circle cx="86" cy="86" r="56" fill="none" stroke="#eaf6ff" stroke-width="16"/><path d="M128 128L174 174" stroke="#FFD21F" stroke-width="20" stroke-linecap="round"/><path d="M60 80Q70 62 90 60" fill="none" stroke="#eaf6ff" stroke-width="8" stroke-linecap="round" opacity=".7"/>'
S['pages']=f'<rect x="56" y="44" width="100" height="130" rx="10" {W_} opacity=".45"/><rect x="42" y="30" width="100" height="130" rx="10" {W_} opacity=".75"/><rect x="28" y="16" width="100" height="130" rx="10" {W_}/><path d="M46 52H110M46 76H110M46 100H88" stroke="#10242a" stroke-width="8" stroke-linecap="round"/><path d="M140 100Q170 100 176 140" fill="none" stroke="#FFD21F" stroke-width="10" stroke-linecap="round"/><path d="M176 140L164 134M176 140L178 126" fill="none" stroke="#FFD21F" stroke-width="10" stroke-linecap="round"/>'
S['palm']=f'<rect x="56" y="92" width="88" height="78" rx="26" {W_}/><rect x="56" y="30" width="19" height="76" rx="9.5" {W_}/><rect x="80" y="18" width="19" height="88" rx="9.5" {W_}/><rect x="104" y="22" width="19" height="84" rx="9.5" {W_}/><rect x="128" y="40" width="19" height="66" rx="9.5" {W_}/><path d="M60 128Q36 116 28 96Q44 92 60 108Z" {W_}/><circle cx="100" cy="132" r="14" {Yl}/>'
S['glasses']=f'<circle cx="58" cy="108" r="40" fill="none" stroke="#eaf6ff" stroke-width="12"/><circle cx="142" cy="108" r="40" fill="none" stroke="#eaf6ff" stroke-width="12"/><path d="M96 100Q100 90 104 100" fill="none" stroke="#FFD21F" stroke-width="10" stroke-linecap="round"/><path d="M18 100L8 70M182 100L192 70" stroke="#eaf6ff" stroke-width="10" stroke-linecap="round"/><path d="M38 96Q48 84 62 84" fill="none" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/>'
S['crescent']=f'<circle cx="100" cy="100" r="86" fill="none" stroke="#eaf6ff" stroke-width="6" opacity=".4"/><path d="M118 40A62 62 0 1 0 150 126A50 50 0 1 1 118 40Z" {Yl}/>'
S['house']=f'<path d="M24 98L100 30L176 98V170H24Z" {W_}/><rect x="80" y="112" width="40" height="58" rx="8" {Yl}/><path d="M14 104L100 26L186 104" fill="none" stroke="#eaf6ff" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>'
S['friends']=f'<circle cx="64" cy="64" r="26" {W_}/><path d="M18 168Q18 106 64 106Q110 106 110 168Z" {W_}/><circle cx="138" cy="74" r="22" {Yl}/><path d="M98 168Q98 116 138 116Q178 116 178 168Z" {Yl}/>'
S['bulb']=f'<path d="M100 18Q54 18 54 66Q54 92 74 112Q82 122 82 138H118Q118 122 126 112Q146 92 146 66Q146 18 100 18Z" {Yl}/><rect x="80" y="144" width="40" height="12" rx="6" {W_}/><rect x="86" y="162" width="28" height="12" rx="6" {W_}/><path d="M84 70Q86 50 104 46" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round" opacity=".8"/>'
S['pencil']=f'<path d="M132 26L174 68L70 172L22 180L30 132Z" {W_}/><path d="M132 26L174 68L156 86L114 44Z" {Yl}/><path d="M30 132L70 172L22 180Z" fill="#10242a"/>'
S['cloud_rain']=f'<path d="M54 110Q18 110 22 78Q26 52 56 54Q60 22 100 22Q138 22 146 52Q184 50 180 86Q178 110 148 110Z" {W_}/><path d="M64 128L52 164M104 128L92 164M144 128L132 164" stroke="#FFD21F" stroke-width="12" stroke-linecap="round"/>'
S['key']=f'<circle cx="62" cy="100" r="42" {Yl}/><circle cx="62" cy="100" r="16" {D}/><rect x="96" y="90" width="84" height="20" rx="8" {W_}/><rect x="148" y="108" width="14" height="30" rx="5" {W_}/><rect x="124" y="108" width="14" height="22" rx="5" {W_}/>'
S['level_up']=f'<circle cx="100" cy="100" r="82" {W_}/><path d="M100 150V58M66 90L100 56L134 90" fill="none" stroke="#10242a" stroke-width="18" stroke-linecap="round" stroke-linejoin="round"/><circle cx="100" cy="100" r="82" fill="none" stroke="#FFD21F" stroke-width="8"/>'
S['stairs']=f'<path d="M20 176V138H64V100H108V62H152V24H184V176Z" {W_}/><path d="M20 138H64V100H108V62H152V24" fill="none" stroke="#FFD21F" stroke-width="10" stroke-linejoin="round"/>'
S['sunrise']=f'<path d="M30 140A70 70 0 0 1 170 140Z" {Yl}/><path d="M16 150H184" stroke="#eaf6ff" stroke-width="10" stroke-linecap="round"/><path d="M100 24V46M44 52L58 66M156 52L142 66" stroke="#FFD21F" stroke-width="10" stroke-linecap="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
RW=1120
def rc(keys,dl=0.1):
    xs=[810,660,510,360,210];return [(k,xs[j],RW,120,dl+0.08*j,'pop' if j==len(keys)-1 else 'tick') for j,k in enumerate(keys)]
P_src="""P=[
(0,1.12,[["دَائِمًا كُنْتُ",0],["أُفَكِّرُ",1]],'thought',[('coin',830,760,150,0.45,'pop')]),
(1.12,2.165,[["أَنَّ الرِّزْقَ",0],["هُوَ الْفُلُوسُ",1]],'coin_stack',[('coin',270,780,130,0.3,'tick'),('coin',830,780,130,0.5,'tick')]),
(2.395,4.57,[["لِحَدِّ مَا فَتَحْتُ",0],["كِتَابَ أَسْمَاءِ الْجَمَالِ",1]],'book_open'),
(4.81,7.195,[["وَقَعَدْتُ أَقْرَأُ فِي مَعْنَى",0],["اسْمِ اللَّهِ الرَّزَّاقِ",1]],'magnify',[('book_open',250,780,140,0.35,'rustle')]),
(7.415,8.57,[["وَأَقْرَأُ وَأَقْرَأُ",1]],'pages'),
(8.76,11.85,[["وَيَبَيَّنَ لِي أَنَّ الْيَدَ الَّتِي فَتَحْتُ",0],["فِيهَا الْكِتَابَ رِزْقٌ",1]],'palm',[('book_open',820,800,150,0.4,'pop')]),
(12.01,14.23,[["الْعَيْنُ الَّتِي كُنْتُ بِأَقْرَأُ فِيهَا",0],["رِزْقٌ",1]],'glasses',[('pages',820,800,140,0.4,'rustle')]),
(14.41,15.34,[["الْإِسْلَامُ",0],["رِزْقٌ",1]],'crescent'),
(15.54,16.035,[["الْأَهْلُ",1]],'house',RC1),
(16.275,16.85,[["الصُّحْبَةُ",1]],'friends',RC2),
(17.06,17.585,[["الْإِيمَانُ",1]],'bulb',RC3),
(17.825,18.73,[["الْعِلْمُ رِزْقٌ",1]],'pencil',RC4),
(19.0,20.84,[["حَتَّى الْبَلَاءُ رِزْقٌ",0],["كَيْفَ؟",1]],'cloud_rain'),
(21.09,22.395,[["لِأَنَّهُ وَسِيلَةٌ",0],["عَلَى شَانِ",1]],'key'),
(22.395,23.235,[["يَزِيدُ إِيمَانَكَ",1]],'level_up',[('bulb',830,760,130,0.35,'pop')]),
(23.235,24.23,[["وَيَرْفَعُ دَرَجَاتِكَ",1]],'stairs',[('sunrise',830,760,160,0.5,'swish')]),
(25.86,26.83,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["كُلُّ مَا حَوْلَكَ",0],["رِزْقٌ فَاشْكُرْ",1],["ذِكْرَى",0]]
FX=['pop','click','rustle','swish','rustle','thud','pop','tick','drop','click','pop','tick','rustle','click','pop','swish','thud','pop']
"""
P_src=P_src.replace("RC1",repr(rc(['crescent']))).replace("RC2",repr(rc(['crescent','house']))).replace("RC3",repr(rc(['crescent','house','friends']))).replace("RC4",repr(rc(['crescent','house','friends','bulb'])))
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,2.165,2.395,7.195,7.415,8.57,8.76,11.85,12.01,15.34,15.54,16.035,16.275,17.585,17.825,18.73,19.0,20.84,21.09,22.395,23.235,24.23,25.86,26.83]
    A=[0.19,2.15,2.31,7.29,7.44,9.54,9.83,12.13,12.61,16.42,16.67,16.97,17.35,18.4,18.66,19.31,19.57,21.51,21.7,23.12,23.45,24.1,24.62,25.36]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build44.py','w').write(s)
H,Wd=2304,1296
yy,xx=np.mgrid[0:H,0:Wd];t=yy/H
img=np.array([14,34,62])*(1-t[...,None])+np.array([8,58,54])*t[...,None]
g=np.exp(-(((xx-Wd*0.5)/(Wd*0.5))**2+((yy-H*0.55)/(H*0.22))**2))
img=img+g[...,None]*np.array([150,115,30])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg36.png')
rng=np.random.default_rng(44)
def tile(name,n,rmin,rmax,alpha,blur):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d=ImageDraw.Draw(lay)
    for _ in range(n):
        x,y=rng.integers(0,1080),rng.integers(0,960);r=int(rng.integers(rmin,rmax))
        d.ellipse([x-r,y-r,x+r,y+r],fill=(255,222,130,alpha))
    lay=lay.filter(ImageFilter.GaussianBlur(blur));im=Image.new('RGBA',(1080,2880),(0,0,0,0))
    for k in range(3): im.paste(lay,(0,960*k))
    im.save(name)
tile('c/dust1.png',30,2,5,150,0.8);tile('c/dust2.png',5,34,80,22,12)
ys=np.arange(4000)[:,None]*np.ones((1,1080))
al=np.clip(ys/300.0,0,1)*np.clip((4000-ys)/300.0,0,1)*0.93
a=np.zeros((4000,1080,4),np.uint8);a[...,0]=8;a[...,1]=20;a[...,2]=26;a[...,3]=(al*255).astype(np.uint8)
a[0:5,:,0]=255;a[0:5,:,1]=214;a[0:5,:,2]=120;a[0:5,:,3]=200
Image.fromarray(a,'RGBA').save('c/inkwipe.png')
