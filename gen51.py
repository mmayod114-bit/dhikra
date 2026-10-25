import re,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
s=open('build50.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("0eabae87*.mp3","99f1dc4c*.mp3");rep("'tamanni.mp4'","'maruf.mp4'");rep("c/bg42.png","c/bg43.png")
rep("('dust1','dust2','ring','vig')","('dust1','dust2','ring','vig3')")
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
            col='#FFC83D' if y else '#fff'; sh='0 0 40px rgba(255,200,61,.55),0 5px 0 rgba(0,0,0,.5)'
            t+=f'<div style="font-size:{sz}px;color:{col};text-shadow:{sh};line-height:1.15">{tt}</div>'
        else:
            mr=(j%3)*55
            if y:
                inner=f'<span style="display:inline-block;background:#0B1B3A;color:#FFC83D;padding:4px 40px 20px;border-radius:30px;transform:rotate(-2deg);box-shadow:0 12px 0 rgba(0,0,0,.20)">{tt}</span>'
            else:
                inner=f'<span style="color:#0B1B3A">{tt}</span>'
            t+=f'<div style="font-size:{sz}px;line-height:1.22;margin-right:{mr}px;white-space:nowrap">{inner}</div>'
    if calm:
        txt=f'<div style="{vi}position:absolute;left:0;top:0;width:1080px;height:1920px;display:flex;flex-direction:column;justify-content:center;align-items:center">{t}</div>'
    else:
        txt=f'<div style="{vi}position:absolute;right:90px;top:120px;width:920px;height:1010px;display:flex;flex-direction:column;justify-content:center;align-items:flex-start">{t}</div>'
    ico=''
    if ik:
        ico=f'<div style="{vt}position:absolute;left:290px;top:1270px;width:500px;height:500px"><svg viewBox="0 0 200 200" width="500" height="500">{ic[ik]}</svg></div>'
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:right">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
# camera: constant 1.10 scale with diagonal tracking
old=("scale=w='trunc(1296*(1.05+0.20*pow(max(0,1-t/{T}),2))/2)*2':h='trunc(2304*(1.05+0.20*pow(max(0,1-t/{T}),2))/2)*2':eval=frame,"
     "crop=1080:1920:x='(iw-1080)/2+30*sin(t/3)':y='(ih-1920)/2+40*cos(t/4)',hue=h='-2+4*t/{T}'")
new=("scale=w=1426:h=2534,crop=1080:1920:x='(iw-1080)/2-90+180*t/{T}':y='(ih-1920)/2+50-100*t/{T}',hue=h='-6+10*t/{T}'")
rep(old,new)
rep("x='-mod(t*4,1080)':y='-mod(t*20,960)'","x='-mod(t*10,1080)':y='mod(t*58,960)-960'")
rep("x='mod(t*40,1080)-1080':y='-mod(t*4,960)'","x='mod(t*6,1080)-1080':y='-mod(t*14,960)'")
rep("d=(4*i+2)%5","d=(i+2)%5");rep("d=(i+1)%3","d=(2*i+1)%3")
# transition: clock wipe (angular sweep) on even boundaries
rep('''for k_ in range(1,len(tm),3): ins+=["-f","lavfi","-t","0.8","-i","color=c=0x0f0c10:s=1080x1920:r=60"]''','''for k_ in range(2,len(tm),2): ins+=["-f","lavfi","-t","0.8","-i","color=c=0x0b1d3a:s=1080x1920:r=60"]''')
rep("nS=len(range(1,len(tm),3))","nS=len(range(2,len(tm),2))")
s=re.sub(r"    for j_,k_ in enumerate\(range\(1,len\(tm\),3\)\):\n.*?last=f\"st\{k_\}\"\n",lambda m:'''    for j_,k_ in enumerate(range(2,len(tm),2)):
        a_=max(tm[k_][0]-0.35,0.0); iA=base+j_
        pp_="min(1,T/0.7)"
        ang="mod(atan2(X-540,960-Y)+6.2831853,6.2831853)"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*if(lt("+pp_+",0.5),lt("+ang+",6.2831853*2*"+pp_+"),gt("+ang+",6.2831853*(2*"+pp_+"-1)))'"
        fc.append(f"[{iA}:v]format=rgba,{ge},setpts=PTS+{a_:.3f}/TB[cl{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x=0:y=0:eof_action=pass[st{k_}]");last=f"st{k_}"
''',s,count=1,flags=re.S)
rep('"c/warm.png"','"c/ink.png"')
rep("anoisesrc=color=brown:amplitude=0.5","anoisesrc=color=pink:amplitude=0.5")
rep("volume='(pow(max(0,sin(6.9*t)),24)+0.6*pow(max(0,sin(6.9*(t-0.3))),24))':eval=frame,lowpass=f=150,volume=0.6","highpass=f=900,lowpass=f=3200,tremolo=f=0.13:d=0.9,volume=0.05")
# icons: solid white/saffron/coral for the navy hill
W_,Y_,C_,N_='#FFF4DC','#FFC83D','#FF6B4A','#0B1B3A'
HEART='M100 170 C20 110 30 40 75 40 C92 40 100 55 100 55 C100 55 108 40 125 40 C170 40 180 110 100 170Z'
S={}
S['post_phone']=(f'<rect x="58" y="14" width="84" height="172" rx="16" fill="{W_}"/><rect x="66" y="30" width="68" height="132" rx="6" fill="{N_}"/>'
 f'<rect x="72" y="38" width="56" height="44" rx="4" fill="{Y_}"/><path d="M72 82 L92 58 L106 74 L116 62 L128 82Z" fill="{N_}" opacity=".5"/>'
 f'<rect x="72" y="92" width="56" height="7" rx="3" fill="{W_}"/><rect x="72" y="106" width="40" height="7" rx="3" fill="{W_}"/>'
 f'<g transform="translate(72 108)"><g transform="scale(.28)"><path d="{HEART}" fill="{C_}"/></g></g>')
S['clapper']=(f'<rect x="30" y="82" width="140" height="94" rx="10" fill="{W_}"/><g transform="rotate(-10 100 62)"><rect x="28" y="40" width="144" height="36" rx="8" fill="{N_}" stroke="{W_}" stroke-width="6"/>'
 f'<g stroke="{W_}" stroke-width="12"><path d="M54 40L72 76M92 40L110 76M130 40L148 76"/></g></g>'
 f'<rect x="46" y="100" width="108" height="8" rx="4" fill="{N_}"/><path d="M88 120 L88 162 L126 141Z" fill="{C_}"/>')
S['battery_low']=(f'<rect x="22" y="62" width="144" height="76" rx="14" fill="none" stroke="{W_}" stroke-width="10"/><rect x="170" y="86" width="14" height="28" rx="4" fill="{W_}"/><rect x="36" y="76" width="26" height="48" rx="6" fill="{C_}"/>')
def fig(x,fill,op):
    return f'<circle cx="{x}" cy="76" r="12" fill="{fill}" opacity="{op}"/><path d="M{x-20} 150 Q{x-20} 98 {x} 98 Q{x+20} 98 {x+20} 150Z" fill="{fill}" opacity="{op}"/>'
S['few_viewers']=fig(30,W_,.22)+fig(65,Y_,1)+fig(100,W_,.22)+fig(135,Y_,1)+fig(170,W_,.22)+f'<path d="M20 170H180" stroke="{W_}" stroke-width="6" stroke-linecap="round" opacity=".5"/>'
S['one_person']=(f'<circle cx="100" cy="100" r="60" fill="{Y_}" opacity=".25"/><circle cx="100" cy="100" r="86" fill="none" stroke="{Y_}" stroke-width="5" opacity=".45"/><circle cx="100" cy="100" r="68" fill="none" stroke="{Y_}" stroke-width="5" opacity=".7"/>'
 f'<circle cx="100" cy="76" r="26" fill="{W_}"/><path d="M52 160 Q52 108 100 108 Q148 108 148 160Z" fill="{W_}"/>')
S['heart_c']=f'<path d="{HEART}" fill="{C_}" stroke="{W_}" stroke-width="7" stroke-linejoin="round"/>'
S['medal']=(f'<path d="M62 120 L44 184 L72 168 L90 190 L100 130Z" fill="{C_}"/><path d="M138 120 L156 184 L128 168 L110 190 L100 130Z" fill="{C_}" opacity=".85"/>'
 f'<circle cx="100" cy="82" r="56" fill="{Y_}" stroke="{W_}" stroke-width="8"/><path d="M72 84 L92 104 L130 62" stroke="{N_}" stroke-width="14" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
S['sun_rise']=(f'<path d="M30 130 A70 70 0 0 1 170 130Z" fill="{Y_}"/><path d="M20 130H180" stroke="{W_}" stroke-width="8" stroke-linecap="round"/>'
 f'<g stroke="{Y_}" stroke-width="8" stroke-linecap="round"><path d="M100 28V46M38 56L50 68M162 56L150 68M16 104H34M166 104H184"/></g>')
S['book_open']=(f'<path d="M100 56 C70 40 40 44 24 52 V160 C40 152 70 148 100 164Z" fill="{W_}"/><path d="M100 56 C130 40 160 44 176 52 V160 C160 152 130 148 100 164Z" fill="{W_}" opacity=".92"/>'
 f'<path d="M100 56V164" stroke="{N_}" stroke-width="5"/><g stroke="{N_}" stroke-width="5" stroke-linecap="round" opacity=".55" fill="none"><path d="M42 78 Q68 72 86 80M42 98 Q68 92 86 100M42 118 Q68 112 86 120M114 80 Q132 72 158 78M114 100 Q132 92 158 98M114 120 Q132 112 158 118"/></g>'
 f'<path d="M120 50 V92 L130 84 L140 92 V52Z" fill="{C_}"/>')
S['scroll']=(f'<rect x="50" y="30" width="100" height="140" rx="10" fill="{W_}"/><rect x="40" y="22" width="120" height="22" rx="11" fill="{Y_}"/><rect x="40" y="156" width="120" height="22" rx="11" fill="{Y_}"/>'
 f'<g stroke="{N_}" stroke-width="6" stroke-linecap="round" opacity=".6"><path d="M66 66H134M66 86H134M66 106H134M66 126H108"/></g>')
S['uturn']=(f'<path d="M64 184 V92 A36 36 0 0 1 136 92 V132" fill="none" stroke="{W_}" stroke-width="26"/><path d="M64 184 V92 A36 36 0 0 1 136 92 V132" fill="none" stroke="{Y_}" stroke-width="4" stroke-dasharray="10 10"/>'
 f'<path d="M108 122 L136 162 L164 122Z" fill="{C_}"/>')
S['ripples']=(f'<circle cx="100" cy="100" r="88" fill="none" stroke="{Y_}" stroke-width="6" opacity=".45"/><circle cx="100" cy="100" r="64" fill="none" stroke="{W_}" stroke-width="7" opacity=".7"/><circle cx="100" cy="100" r="40" fill="none" stroke="{Y_}" stroke-width="8"/>'
 f'<path d="M100 74 C84 98 80 108 100 128 C120 108 116 98 100 74Z" fill="{C_}"/>')
S['sprout_sm']=(f'<path d="M56 178 Q100 148 144 178Z" fill="{W_}"/><path d="M100 166 V120" stroke="{Y_}" stroke-width="9" stroke-linecap="round"/>'
 f'<path d="M100 130 C78 132 70 114 76 102 C92 104 100 116 100 130Z" fill="{Y_}"/><path d="M100 122 C122 122 130 106 126 94 C110 96 100 108 100 122Z" fill="{W_}"/>')
S['sprout_big']=(f'<path d="M50 184 Q100 150 150 184Z" fill="{W_}"/><path d="M100 170 V40" stroke="{Y_}" stroke-width="10" stroke-linecap="round"/>'
 f'<path d="M100 146 C70 150 56 126 64 108 C86 108 100 124 100 146Z" fill="{Y_}"/><path d="M100 124 C130 126 146 104 140 86 C118 88 100 102 100 124Z" fill="{W_}"/>'
 f'<path d="M100 98 C76 98 66 80 72 66 C90 68 100 80 100 98Z" fill="{W_}" opacity=".9"/><path d="M100 70 C84 56 86 34 100 24 C114 34 116 56 100 70Z" fill="{Y_}"/>')
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.670,1.385,[["سَلَامُ",0,200],["عَلَيْكُمْ",1,230]],None),
(1.625,3.62,[["رِسَالَةٌ",1,170],["لِكُلِّ شَخْصٍ",0,120],["عِنْدَهُ حِسَابٌ دِينِيٌّ؛",0,100]],'post_phone'),
(3.88,5.34,[["أَعْرِفُ أَحْيَانًا",0,110],["تَتْعَبُ",1,200],["بِالْفيديوهات،",0,120]],'clapper',[('battery_low',800,1330,190,0.35,'tick')]),
(5.34,7.125,[["وَبِالنِّهَايَةِ",0,100],["عَدَدٌ قَلِيلٌ",1,170],["يُتَابِعُ الْمَقْطَعَ،",0,110]],'few_viewers'),
(7.315,8.535,[["لَكِنْ حُطَّ",0,130],["فِي بَالِكَ",1,160],["أَنَّهُ",0,100]],None),
(8.535,10.035,[["لَوْ بَسْ",0,110],["شَخْصٌ وَاحِدٌ",1,190],["اسْتَفَادَ،",0,130]],'one_person',[('heart_c',810,1340,170,0.5,'pop')]),
(10.035,11.235,[["فَأَنْتَ عَلَى",0,110],["خَيْرٍ عَظِيمٍ،",1,170]],'medal',[('sun_rise',270,1330,180,0.3,'rustle')]),
(11.455,12.805,[["وَكَمْ مِنْ نَاسٍ",0,110],["حَفِظُوا آيَةً",1,150]],'book_open'),
(12.805,14.505,[["أَوْ حَدِيثًا",0,130],["بِسَبَبِ مَنْشُورِ",1,130],["شَخْصٍ،",0,150]],'scroll',[('post_phone',810,1340,190,0.4,'click')]),
(14.505,15.715,[["بَلْ فِي نَاسٍ",0,120],["تَغَيَّرَتْ",1,200]],'uturn'),
(15.715,17.2,[["حَيَاتُهُمْ كُلُّهَا",0,120],["بِسَبَبِ مَنْشُورٍ",1,140]],'ripples',[('heart_c',250,1340,150,0.3,'pop'),('heart_c',830,1360,170,0.55,'pop')]),
(17.2,19.33,[["فَاذْكُرْ قَوْلَ",0,110],["النَّبِيِّ",1,230],["عَلَيْهِ الصَّلَاةُ وَالسَّلَامُ:",0,80]],None),
(19.53,21.415,[["«لَا تَحْقِرَنَّ",1,170,1],["مِنَ الْمَعْرُوفِ",0,160,1],["شَيْئًا»",1,260,1]],'sprout_sm'),
(21.415,22.58,[],'sprout_big'),
(22.58,23.51,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,190]],None),
]
END=[["«لَا تَحْقِرَنَّ مِنَ الْمَعْرُوفِ شَيْئًا»",1,76],["رَوَاهُ مُسْلِمٌ (٢٦٢٦)",0,60],["ذِكْرَى",0,56]]
FX=['swish','pop','click','drop','rustle','pop','thud','rustle','click','swish','drop','pop','gavel','cascade','pop','rustle']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0.67,1.385,1.625,3.62,3.88,7.125,7.315,11.235,11.455,14.505,17.2,17.2,19.33,19.53,21.415,22.58,23.51]
    A=[a0,0.72,0.92,2.57,2.82,5.93,6.12,9.60,9.85,12.50,14.74,15.31,17.25,17.58,18.95,20.00,20.95]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build51.py','w').write(s)
# background: saffron + navy hill
H_,W_i=2304,1296
yy,xx=np.mgrid[0:H_,0:W_i];t=(yy/H_)[...,None]
img=np.array([255,201,60])*(1-t)+np.array([240,140,16])*t
g=np.exp(-(((xx-420)/500.0)**2+((yy-700)/520.0)**2))
img=img+g[...,None]*np.array([40,40,40])
top=1400+260*((xx-648)/648.0)**2
mask=(yy>=top)
nav=np.array([16,38,78])*(1-(yy-1400)/1000.0)[...,None].clip(0,1)+np.array([7,18,42])*((yy-1400)/1000.0)[...,None].clip(0,1)
img=np.where(mask[...,None],nav,img)
edge=(np.abs(yy-top)<7)
img=np.where(edge[...,None],np.array([255,200,61]),img)
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg43.png')
rng=np.random.default_rng(51)
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
sq=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(9,22)),float(rng.uniform(0,90)),int(rng.integers(0,2))) for _ in range(40)]
def d1(d_,ox,oy):
    for x,y,r,an,k in sq:
        a_=math.radians(an);pts=[(x+ox+r*math.cos(a_+q*math.pi/2),y+oy+r*math.sin(a_+q*math.pi/2)) for q in range(4)]
        d_.polygon(pts,fill=(11,27,58,70) if k else (255,244,220,110))
st2=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(60,130))) for _ in range(7)]
def d2(d_,ox,oy):
    for x,y,r in st2: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(255,244,220,40))
mk('c/dust1.png',d1,0.6);mk('c/dust2.png',d2,26)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/620.0)**2+((yy2-960)/760.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.62)/0.8,0,1)
a[...,0]=70;a[...,1]=32;a[...,2]=0;a[...,3]=(85*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig3.png')
# dark contrast scene
yy3,xx3=np.mgrid[0:1920,0:1080];tt=(yy3/1920.0)[...,None]
im3=np.array([10,24,52])*(1-tt)+np.array([5,10,24])*tt
gl=np.exp(-(((xx3-540)/480.0)**2+((yy3-1500)/420.0)**2))
im3=im3+gl[...,None]*np.array([120,80,10])
Image.fromarray(np.clip(im3,0,255).astype(np.uint8)).convert('RGBA').save('c/ink.png')
print('ok')
