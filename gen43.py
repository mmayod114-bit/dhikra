import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
s=open('build42.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("1c3b3c78*.mp3","e10f48d9*.mp3");rep("'like.mp4'","'muadh.mp4'");rep("c/bg34.png","c/bg35.png")
# layout: text on top (fixed block), free icon below with warm glow, extras around
rep('width:440px;height:440px;border-radius:50%;border:4px solid rgba(190,225,255,.5);background:linear-gradient(160deg,rgba(255,255,255,.13),rgba(255,255,255,.02));box-shadow:0 0 80px rgba(110,190,255,.30)','width:420px;height:420px;border-radius:50%;background:radial-gradient(circle,rgba(255,170,120,.22),rgba(255,170,120,0) 68%)')
rep("margin-bottom:80px","margin-top:50px")
rep("{250 if ik else 0}px","{260 if ik else 0}px")
rep("{ico+txt}","{txt+ico}")
rep('width="300" height="300" style="filter:drop-shadow(0 0 18px rgba(150,215,255,.6))"','width="360" height="360" style="filter:drop-shadow(0 0 20px rgba(255,190,140,.55))"')
rep("""txt=f'<div style="{vi}width:980px;line-height:1.5">{t}</div>'""","""txt=f'<div style="{vi}width:980px;line-height:1.5;'+('height:330px;display:flex;flex-direction:column;justify-content:center' if ik else '')+f'">{t}</div>'""")
# camera: wide pan, slight pull-in
rep("(1.02+0.07*t/{T})/2)*2':h='trunc(2304*(1.02+0.07*t/{T})","(1.10-0.03*t/{T})/2)*2':h='trunc(2304*(1.10-0.03*t/{T})")
rep("x='(iw-1080)/2+50*sin(t/3)'","x='(iw-1080)/2-110+220*t/{T}'")
rep("hue=h='-20+34*t/{T}'","hue=h='12-30*t/{T}'")
rep("y='-mod(t*22,960)'","y='-mod(t*12,960)'");rep("y='-mod(t*60,960)'","y='-mod(t*34,960)'")
rep("d=(i+4)%5","d=(3*i+1)%5");rep("d=(2*i+1)%3","d=(i+1)%3")
# slanted split panels
rep("c/shutT.png","c/slantL.png");rep("c/shutB.png","c/slantR.png")
rep("overlay=x=0:y='-960*{op}':","overlay=x='-450-1100*{op}':y=0:")
rep("overlay=x=0:y='1920-960*(1-{op})':","overlay=x='400+1100*{op}':y=0:")
rep("anoisesrc=color=pink","anoisesrc=color=brown")
rep("highpass=f=500,lowpass=f=2200,tremolo=f=0.12:d=0.7,volume=0.035","highpass=f=120,lowpass=f=700,tremolo=f=0.2:d=0.6,volume=0.06")
# --- extra animated icons per card (multi-icon) ---
rep("layers=[]  # (png, a, b, kind, idx)","layers=[];XL=[]")
rep("                layers.append((f'c/k{i}.png',tm[i][0],tm[i][1],'k',i))\n","""                layers.append((f'c/k{i}.png',tm[i][0],tm[i][1],'k',i))
            for (xk,cx,cy,sz,dl,fxn) in (c[4] if len(c)>4 else []):
                pgx=b_.new_page(viewport={'width':sz,'height':sz})
                pgx.set_content(f'<body style="margin:0;width:{sz}px;height:{sz}px;background:transparent"><svg viewBox="0 0 200 200" width="{sz}" height="{sz}" style="filter:drop-shadow(0 0 14px rgba(255,190,140,.6))">{ic[xk]}</svg></body>');pgx.screenshot(path=f'c/x{len(XL)}.png',omit_background=True);pgx.close()
                XL.append((cx,cy,sz,fxn,tm[i][0]+dl));layers.append((f'c/x{len(XL)-1}.png',tm[i][0]+dl,tm[i][1],'x',len(XL)-1))
""")
rep("""        pre=""
        if kd=='t':""","""        pre=""
        if kd=='x':
            cx,cy,sz,fxn,_a=XL[i];xo=f"min(1,max(0,(t-{a:.3f})/0.4))";xe=f"pow(1-{xo},3)"
            fc.append(f"[k{j}]scale=w='trunc(iw*(0.25+0.75*(1-{xe})+0.2*sin(3.14159*{xo}))/2)*2':h='trunc(ih*(0.25+0.75*(1-{xe})+0.2*sin(3.14159*{xo}))/2)*2':eval=frame[s{j}]")
            fc.append(f"[{last}][s{j}]overlay=x='{cx}-w/2':y='{cy}-h/2+7*sin(4*t+{i})+90*pow(max(0,(t-{bb-0.26:.3f})/0.26),2)':eof_action=pass[o{j}]");last=f"o{j}"
            continue
        if kd=='t':""")
rep("""    ins+=["-f","lavfi","-t",str(T),"-i","anoisesrc=color=brown:amplitude=0.5:sample_rate=44100"]
""","""    ins+=["-f","lavfi","-t",str(T),"-i","anoisesrc=color=brown:amplitude=0.5:sample_rate=44100"]
    for q_ in XL: ins+=["-i",f"fx/{q_[3]}.wav"]
""")
rep("""    fc.append("[va][am]"+"".join(f"[wd{i}]" for i in range(N))+f"amix=inputs={N+2}:normalize=0,alimiter=limit=0.9[a]")""","""    for q,(cx,cy,sz,fxn,xa) in enumerate(XL): fc.append(f"[{IA+1+q}:a]adelay={int(max(xa-0.03,0)*1000)}:all=1,volume=0.7[xd{q}]")
    fc.append("[va][am]"+"".join(f"[wd{i}]" for i in range(N))+"".join(f"[xd{q}]" for q in range(len(XL)))+f"amix=inputs={N+2+len(XL)}:normalize=0,alimiter=limit=0.9[a]")""")
# icons
W_='fill="#eaf6ff"';Yl='fill="#FFD21F"';D='fill="#2a1d18"'
S={}
S['heart']=f'<path d="M100 176C26 124 24 56 68 46C88 42 100 58 100 66C100 58 112 42 132 46C176 56 174 124 100 176Z" {W_}/><path d="M60 70Q70 58 84 62" fill="none" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/>'
S['scroll']=f'<path d="M50 36H150Q164 36 164 50V150Q164 164 150 164H62Q50 164 50 150Z" {W_}/><path d="M72 76H142M72 100H142M72 124H112" stroke="#2a1d18" stroke-width="9" stroke-linecap="round"/><circle cx="50" cy="50" r="16" {Yl}/><circle cx="62" cy="152" r="16" {Yl}/>'
S['dome_moon']=f'<path d="M40 150V110Q40 56 100 56Q160 56 160 110V150Z" {W_}/><rect x="28" y="150" width="144" height="22" rx="6" {W_}/><path d="M100 22A22 22 0 1 0 116 58A17 17 0 1 1 100 22Z" {Yl}/><rect x="84" y="112" width="32" height="38" rx="16" {D}/>'
S['speech']=f'<path d="M26 40H174Q186 40 186 52V118Q186 130 174 130H106L66 168V130H26Q14 130 14 118V52Q14 40 26 40Z" {W_}/><path d="M50 72H150M50 98H120" stroke="#2a1d18" stroke-width="9" stroke-linecap="round"/>'
S['rings_link']=f'<circle cx="74" cy="100" r="46" fill="none" stroke="#eaf6ff" stroke-width="16"/><circle cx="126" cy="100" r="46" fill="none" stroke="#FFD21F" stroke-width="16"/>'
S['pin']=f'<path d="M64 24H136L124 68Q150 82 152 108H48Q50 82 76 68Z" {W_}/><rect x="94" y="108" width="12" height="62" rx="6" {Yl}/>'
S['mat']=f'<rect x="38" y="24" width="124" height="152" rx="14" {W_}/><path d="M64 150V94Q64 60 100 60Q136 60 136 94V150Z" fill="none" stroke="#2a1d18" stroke-width="8"/><rect x="38" y="156" width="124" height="20" rx="8" {Yl}/>'
S['clock_s']=f'<circle cx="100" cy="100" r="80" {Yl}/><path d="M100 48V102L134 120" fill="none" stroke="#2a1d18" stroke-width="13" stroke-linecap="round"/>'
S['quote']=f'<path d="M30 118Q30 62 76 56L80 74Q56 84 58 104H84V150H30Z" {W_}/><path d="M104 118Q104 62 150 56L154 74Q130 84 132 104H158V150H104Z" {Yl}/>'
S['beads']=''.join(f'<circle cx="{100+68*np.cos(a):.0f}" cy="{100+68*np.sin(a):.0f}" r="{13 if k else 18}" {Yl if k==0 else W_}/>' for k,a in enumerate(np.linspace(-1.5708,-1.5708+6.2832,11)[:-1]))
S['sprout']=f'<path d="M100 178V96" stroke="#eaf6ff" stroke-width="12" stroke-linecap="round"/><path d="M100 110Q50 110 40 56Q94 54 100 110Z" {W_}/><path d="M100 90Q146 92 160 36Q108 34 100 90Z" {Yl}/>'
S['badge']=f'<circle cx="100" cy="90" r="64" {W_}/><path d="M68 90L92 114L134 66" fill="none" stroke="#FFD21F" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/><path d="M64 140L50 188L84 170L100 190L116 170L150 188L136 140" {Yl} opacity=".9"/>'
S['book_s']=f'<path d="M44 26H148Q160 26 160 38V162Q160 174 148 174H44Z" {W_}/><rect x="44" y="26" width="26" height="148" {Yl}/><path d="M88 66H140M88 92H140" stroke="#2a1d18" stroke-width="9" stroke-linecap="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0.0,1.765,[["مَنْ أَحَبَّكَ",0],["أَوْصَاكَ بِالطَّاعَةِ",1]],'heart',[('scroll',800,760,190,0.55,'pop')]),
(2.135,3.585,[["النَّبِيُّ عَلَيْهِ الصَّلَاةُ وَالسَّلَامُ",1]],'dome_moon'),
(3.585,4.38,[["قَالَ لِمُعَاذٍ:",1]],'speech'),
(4.57,5.285,[["يَا مُعَاذُ",1]],None),
(5.475,6.66,[["وَاللَّهِ إِنِّي",0],["لَأُحِبُّكَ",1]],'rings_link',[('heart',240,720,120,0.25,'pop'),('heart',840,720,120,0.45,'pop'),('heart',540,640,100,0.65,'pop')]),
(6.9,7.87,[["أُوصِيكَ يَا مُعَاذُ",1]],'scroll'),
(7.87,8.475,[["لَا تَدَعَنَّ",1]],'pin'),
(8.475,9.73,[["فِي دُبُرِ كُلِّ",0],["صَلَاةٍ",1]],'mat',[('clock_s',830,700,170,0.35,'tick')]),
(9.73,10.37,[["أَنْ تَقُولَ:",1]],'quote'),
(10.55,12.015,[["اللَّهُمَّ أَعِنِّي",0],["عَلَى ذِكْرِكَ",1]],'beads'),
(12.015,12.445,[["وَشُكْرِكَ",1]],'sprout'),
(12.445,13.38,[["وَحُسْنِ عِبَادَتِكَ",1]],'badge',[('beads',250,720,140,0.2,'click'),('sprout',830,720,140,0.4,'click')]),
(13.5,15.0,[["رَوَاهُ أَبُو دَاوُدَ (١٥٢٢)",1],["وَالنَّسَائِيُّ، وَصَحَّحَهُ الأَلْبَانِيُّ",0]],'book_s'),
(15.11,16.035,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ",1],["وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ",1],["ذِكْرَى",0]]
FX=['pop','tick','click','thud','pop','swish','thud','rustle','click','tick','drop','pop','rustle','thud','pop']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,6.66,6.9,10.37,10.55,13.38,15.11,16.035]
    A=[0.07,6.83,7.13,10.41,10.71,13.78,15.94,16.7]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build43.py','w').write(s)
H,Wd=2304,1296
yy,xx=np.mgrid[0:H,0:Wd];t=yy/H
img=np.array([36,52,40])*(1-t[...,None])+np.array([12,14,14])*t[...,None]
g=np.exp(-(((xx-Wd*0.7)/(Wd*0.45))**2+((yy-H*0.68)/(H*0.2))**2))
img=img+g[...,None]*np.array([185,100,80])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg35.png')
rng=np.random.default_rng(43)
def tile(name,n,rmin,rmax,alpha,blur):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d=ImageDraw.Draw(lay)
    for _ in range(n):
        x,y=rng.integers(0,1080),rng.integers(0,960);r=int(rng.integers(rmin,rmax))
        d.ellipse([x-r,y-r*2,x+r,y+r*2],fill=(255,205,170,alpha))
    lay=lay.filter(ImageFilter.GaussianBlur(blur));im=Image.new('RGBA',(1080,2880),(0,0,0,0))
    for k in range(3): im.paste(lay,(0,960*k))
    im.save(name)
tile('c/dust1.png',26,2,4,140,0.9);tile('c/dust2.png',5,30,70,24,12)
def slant(name,left):
    a=np.zeros((1920,1500,4),np.uint8);ys=np.arange(1920)[:,None];xs=np.arange(1500)[None,:]
    edge=(1250-300*ys/1920.0) if left else (300-300*ys/1920.0)
    dist=(edge-xs) if left else (xs-edge)
    inside=dist>=0
    al=np.clip(dist/110.0,0,1)*0.72
    a[...,0]=14;a[...,1]=18;a[...,2]=16;a[...,3]=(al*inside*255).astype(np.uint8)
    line=inside&(dist<4)
    a[line,0]=255;a[line,1]=190;a[line,2]=120;a[line,3]=190
    Image.fromarray(a,'RGBA').save(name)
slant('c/slantL.png',True);slant('c/slantR.png',False)
