import re,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
s=open('build55.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("b6076f78*.mp3","9f548e75*.mp3");rep("'ghiba.mp4'","'aswira.mp4'");rep("c/bg47.png","c/bg48.png")
rep("('dust9','dust10','ring','vig7')","('dust11','dust12','ring','vig8')")
MINT,WH,MAG,IND,GOLD,LIL,STONE='#8CF5D2','#F4F0FF','#FF4FA3','#241565','#FFD36B','#B9A3F0','#D8CFC0'
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        if y: st='color:#8CF5D2;text-shadow:0 0 40px rgba(140,245,210,.55),0 6px 0 rgba(10,4,40,.7)'
        else: st='color:#F4F0FF;text-shadow:0 6px 0 rgba(10,4,40,.7)'
        t+=f'<div style="font-size:{sz}px;line-height:1.2;white-space:nowrap;{st}">{tt}</div>'
    if ik:
        pos='top:210px;height:860px'
    else:
        pos='top:0;height:1920px'
    txt=f'<div style="{vi}position:absolute;left:0;{pos};width:1080px;display:flex;flex-direction:column;justify-content:center;align-items:center">{t}</div>'
    ico=''
    if ik:
        ico=(f'<div style="{vt}position:absolute;left:90px;top:1130px;width:900px;height:560px;border-radius:70px;border:6px solid #8CF5D2;box-sizing:border-box;background:linear-gradient(160deg,rgba(255,79,163,.22),rgba(36,21,101,.55));box-shadow:0 18px 0 rgba(10,4,40,.45),0 0 70px rgba(255,79,163,.25)">'
             f'<svg viewBox="0 0 200 200" width="430" height="430" style="position:absolute;left:223px;top:60px">{ic[ik]}</svg></div>')
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("scale=w='trunc(1296*(1.02+0.08*t/{T})/2)*2':h='trunc(2304*(1.02+0.08*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2':y='(ih-1920)/2-40*t/{T}',hue=h='3-6*t/{T}'",
    "rotate=a='0.025*sin(t/4)':ow=iw:oh=ih:c=black,scale=w='trunc(1296*(1.14-0.05*t/{T})/2)*2':h='trunc(2304*(1.14-0.05*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2+70*sin(t/3)':y='(ih-1920)/2',hue=h='-12+22*t/{T}'")
rep("x='mod(t*12,1080)-1080':y='-mod(t*9,960)'","x='-mod(t*5,1080)':y='mod(t*13,960)-960'")
rep("x='0':y='mod(t*30,960)-960'","x='-mod(t*120,1080)':y='mod(t*8,960)-960'")
rep("x='150+70*sin(t/3)':y='360+90*cos(t/4)'","x='500-200*sin(t/5)':y='700+160*cos(t/3)'")
rep("d=(3*i+2)%5","d=(i+3)%5");rep("d=(2*i+1)%3","d=(i+2)%3")
rep("color=c=0x8a6a2a","color=c=0x5b1d7a")
s=s.replace("for k_ in range(1,len(tm),3)","for k_ in range(1,len(tm),3)").replace("enumerate(range(2,len(tm),2))","enumerate(range(1,len(tm),3))")
s=re.sub(r"        ang=\"\(X\+0\.5\*Y\)/1560\"\n.*?\n",lambda m:'''        ang="0"
        hh="abs(mod(sin(floor(X/135)*12.9898+floor(Y/128)*78.233)*43758.5453,1))"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lt("+hh+",1.001*(1-abs(1-2*min(1,T/0.7))))'"
''',s,count=1,flags=re.S)
rep("anoisesrc=color=brown:amplitude=0.5","anoisesrc=color=pink:amplitude=0.5")
rep("highpass=f=120,lowpass=f=900,tremolo=f=0.5:d=0.3,volume=0.12","highpass=f=250,lowpass=f=1600,tremolo=f=0.35:d=0.7,volume=0.05")
def person(x,y,sc,fill): return f'<g transform="translate({x} {y}) scale({sc})"><circle cx="0" cy="-30" r="15" fill="{fill}"/><path d="M-26 40 Q-26 -6 0 -6 Q26 -6 26 40Z" fill="{fill}"/></g>'
S={}
S['youth']=(f'<circle cx="100" cy="52" r="28" fill="{WH}"/><path d="M38 182 Q38 98 100 98 Q162 98 162 182Z" fill="{MINT}"/>'
 f'<path d="M76 102 Q100 134 124 102" fill="{IND}" opacity=".35"/><path d="M100 118 V160" stroke="{IND}" stroke-width="6" opacity=".35"/>')
S['heavy']=(f'<path d="M24 170 L44 98 L78 62 L124 50 L160 84 L178 170Z" fill="{LIL}"/><path d="M78 62 L124 50 L160 84 L120 96Z" fill="{WH}" opacity=".35"/><path d="M96 98 L108 130 L96 150 L112 170" stroke="{IND}" stroke-width="7" fill="none" stroke-linecap="round" opacity=".55"/><path d="M24 170 H178" stroke="{MAG}" stroke-width="10" stroke-linecap="round"/>')
S['edge']=(f'<rect x="8" y="120" width="92" height="72" rx="8" fill="{LIL}"/><path d="M100 120 L192 192 H100Z" fill="{MAG}" opacity=".55"/>'
 f'<circle cx="76" cy="64" r="16" fill="{WH}"/><path d="M56 120 Q56 82 76 82 Q96 82 96 120Z" fill="{MINT}"/><path d="M110 124 L146 152 M130 120 L166 148" stroke="{WH}" stroke-width="6" stroke-linecap="round" stroke-dasharray="4 12" opacity=".7"/>')
beads=''.join(f'<circle cx="{x}" cy="{112+30*math.sqrt(max(0,1-((x-100)/72)**2)):.1f}" r="12" fill="{MAG}"/>' for x in (46,73,100,127,154))
S['bracelet']=(f'<path d="M28 112 A72 30 0 0 1 172 112" stroke="{IND}" stroke-width="22" fill="none" opacity=".55"/>'
 f'<ellipse cx="100" cy="112" rx="72" ry="30" fill="none" stroke="{GOLD}" stroke-width="20"/><ellipse cx="100" cy="112" rx="72" ry="30" fill="none" stroke="{WH}" stroke-width="4" opacity=".55"/>'+beads)
S['chain']=''.join(f'<g transform="translate({100+78*math.cos(math.pi*(0.08+0.84*k/8)):.1f} {44+110*math.sin(math.pi*(0.08+0.84*k/8)):.1f}) rotate({math.degrees(math.pi*(0.08+0.84*k/8))-90:.0f})"><rect x="-17" y="-10" width="34" height="20" rx="10" fill="none" stroke="{GOLD if k%2==0 else WH}" stroke-width="7"/></g>' for k in range(9))+f'<circle cx="100" cy="172" r="14" fill="{MAG}"/>'
S['crowd']=person(36,122,0.9,WH)+person(80,100,0.95,MINT)+person(122,100,0.95,LIL)+person(164,122,0.9,WH)+f'<path d="M14 176 Q100 134 186 176" stroke="{MAG}" stroke-width="7" fill="none" stroke-linecap="round"/>'
S['woman']=(f'<path d="M100 22 C58 22 46 62 50 96 C54 124 44 150 40 182 H160 C156 150 146 124 150 96 C154 62 142 22 100 22Z" fill="{LIL}"/>'
 f'<ellipse cx="100" cy="84" rx="26" ry="34" fill="#F2E8FF"/><path d="M44 182 Q50 134 100 134 Q150 134 156 182Z" fill="{STONE}"/>')
S['dress']=(f'<path d="M78 24 H122 L132 78 L174 180 H26 L68 78Z" fill="{LIL}"/><path d="M68 78 H132" stroke="{IND}" stroke-width="9" opacity=".5"/>'
 f'<path d="M84 24 Q100 56 116 24" fill="none" stroke="{WH}" stroke-width="8" stroke-linecap="round"/>')
S['swap']=(f'<circle cx="46" cy="104" r="17" fill="{WH}"/><path d="M20 182 Q20 126 46 126 Q72 126 72 182Z" fill="{MINT}"/>'
 f'<path d="M154 78 C132 78 126 100 128 114 C130 126 126 138 124 150 H184 C182 138 178 126 180 114 C182 100 176 78 154 78Z" fill="{LIL}" transform="translate(0 -6)"/><path d="M128 190 Q134 160 154 160 Q174 160 180 190Z" fill="{STONE}" transform="translate(0 -6)"/>'
 f'<path d="M64 52 Q100 14 140 46" stroke="{GOLD}" stroke-width="10" fill="none" stroke-linecap="round"/><path d="M142 36 L146 58 L124 52Z" fill="{GOLD}"/>'
 f'<path d="M136 196 Q100 226 60 194" stroke="{MAG}" stroke-width="0" fill="none"/>')
S['flag']=f'<rect x="46" y="22" width="11" height="164" rx="5" fill="{WH}"/><path d="M57 28 H172 L142 66 L172 104 H57Z" fill="{MAG}"/><path d="M57 28 H172 L166 36 H57Z" fill="{WH}" opacity=".25"/>'
S['scroll']=(f'<rect x="40" y="38" width="120" height="124" rx="8" fill="{WH}"/><rect x="28" y="28" width="144" height="20" rx="10" fill="{GOLD}"/><rect x="28" y="152" width="144" height="20" rx="10" fill="{GOLD}"/>'
 +''.join(f'<rect x="58" y="{66+k*20}" width="{84 if k%2==0 else 62}" height="8" rx="4" fill="{IND}" opacity=".45"/>' for k in range(4)))
S['man']=(f'<circle cx="100" cy="50" r="27" fill="{WH}"/><path d="M48 184 L62 94 Q100 80 138 94 L152 184Z" fill="{WH}"/><path d="M62 94 Q100 80 138 94 L132 108 Q100 94 68 108Z" fill="{MINT}"/>'
 f'<path d="M100 98 V184" stroke="{IND}" stroke-width="5" opacity=".3"/>')
S['tie']=(f'<path d="M30 40 L100 84 L68 118Z" fill="{WH}"/><path d="M170 40 L100 84 L132 118Z" fill="{WH}"/><path d="M86 84 H114 L122 108 L100 184 L78 108Z" fill="{MAG}"/><path d="M86 84 H114 L110 102 H90Z" fill="#C93A83"/>')
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.000,1.385,[["سَلَامُ",0,190],["عَلَيْكُمْ",1,210]],None),
(1.550,2.820,[["فِي بَعْضِ",0,130],["الشَّبَابِ",1,200]],'youth'),
(2.820,4.120,[["قَدْ يَكُونُ",0,120],["وَاقِعًا فِي",0,120],["كَبِيرَةٍ",1,190]],'heavy'),
(4.120,5.850,[["مِنَ الْكَبَائِرِ",0,120],["وَهُوَ غَافِلٌ",1,160]],'edge'),
(6.050,7.310,[["الْمَوْضُوعُ عَنِ",0,110],["الْأَسَاوِرِ",1,170],["وَالسَّلَاسِلِ",1,130]],'bracelet',[('chain',850,1215,150,0.35,'pop')]),
(7.310,9.080,[["وَخُصُوصًا الْأَسَاوِرَ",0,92],["لِكَثْرَةِ وُجُودِهَا",0,100],["فِي مُجْتَمَعِنَا",1,130]],'crowd',[('bracelet',230,1215,130,0.3,'click')]),
(9.081,11.080,[["فَالْأَسَاوِرُ هِيَ",0,110],["بِالْأَصْلِ مِنْ",0,110],["زِينَةِ النِّسَاءِ",1,150]],'woman',[('bracelet',850,1215,150,0.3,'pop')]),
(11.150,12.020,[["وَلِبَاسِ",0,130],["النِّسَاءِ",1,190]],'dress'),
(12.020,13.550,[["وَتَشَبُّهُ الرِّجَالِ",0,108],["بِالنِّسَاءِ",1,150],["أَوِ الْعَكْسِ",0,110]],'swap'),
(13.550,14.920,[["كَبِيرَةٌ",1,200],["مِنَ الْكَبَائِرِ",0,120]],'flag'),
(15.150,16.600,[["وَالْحَدِيثُ الَّذِي",0,110],["فِي مَعْنَاهُ",1,150]],'scroll'),
(16.600,18.550,[["أَنَّ الرَّسُولَ",1,170],["عَلَيْهِ الصَّلَاةُ",0,100],["وَالسَّلَامُ",0,100]],None),
(18.550,20.900,[["«قَدْ لَعَنَ الرَّجُلَ",0,100,1],["الَّذِي يَلْبَسُ",0,100,1],["لِبَاسَ الْمَرْأَةِ»",1,130,1]],'man',[('bracelet',840,1215,140,0.4,'click')]),
(20.901,22.500,[["«وَالْمَرْأَةَ الَّتِي",0,100,1],["تَلْبَسُ لِبَاسَ",0,100,1],["الرَّجُلِ»",1,150,1]],'tie'),
(22.500,22.800,[["رَوَاهُ أَبُو دَاوُدَ",0,100,1],["(٤٠٩٨)",1,150,1]],None),
(22.800,23.400,[["فَانْتَبِهُوا",1,230]],None),
]
END=[["وَاللَّهُ",0,130],["الْمُسْتَعَانُ",1,170],["ذِكْرَى",0,90]]
FX=['swish','pop','click','drop','rustle','pop','thud','click','swish','drop','pop','rustle','thud','click','tick','thud','cascade']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
AN="AN=[(0.0,a0),(1.385,0.83),(1.55,1.16),(2.82,2.13),(4.12,3.33),(5.85,4.37),(6.05,4.52),(7.31,6.20),(9.08,8.53),(9.081,8.91),(11.08,11.43),(11.15,11.60),(12.02,12.17),(13.55,13.40),(14.92,14.37),(15.15,14.81),(16.60,16.20),(18.55,18.30),(20.90,20.78),(20.901,21.43),(22.50,22.35),(22.80,23.10),(23.40,24.0)]\nANS="
s=re.sub(r"AN=\[.*?\]\nANS=",lambda m_:AN,s,count=1,flags=re.S)
open('build56.py','w').write(s)
# background: indigo with magenta edge glow
H_,W_i=2304,1296
yy,xx=np.mgrid[0:H_,0:W_i];t=(yy/H_)[...,None]
img=np.array([30,17,88])*(1-t)+np.array([9,6,34])*t
g=np.exp(-(((xx-1330)/360.0)**2+((yy-900)/820.0)**2))
img=img+g[...,None]*np.array([95,14,72])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg48.png')
rng=np.random.default_rng(56)
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
dash=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(40,120))) for _ in range(34)]
def d1(d_,ox,oy):
    for x,y,L in dash: d_.line([(x+ox,y+oy),(x+ox+L,y+oy)],fill=(140,245,210,110),width=4)
bk=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(50,120))) for _ in range(8)]
def d2(d_,ox,oy):
    for x,y,r in bk: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(255,79,163,30))
mk('c/dust11.png',d1,0.6);mk('c/dust12.png',d2,24)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/620.0)**2+((yy2-960)/760.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.62)/0.8,0,1)
a[...,0]=4;a[...,1]=0;a[...,2]=24;a[...,3]=(125*vg).astype(np.uint8)
im=Image.fromarray(a,'RGBA');d=ImageDraw.Draw(im)
mc=(140,245,210,210)
for cx,cy,sx,sy in((46,46,1,1),(1033,46,-1,1),(46,1873,1,-1),(1033,1873,-1,-1)):
    d.line([(cx,cy),(cx+110*sx,cy)],fill=mc,width=6);d.line([(cx,cy),(cx,cy+110*sy)],fill=mc,width=6)
im.save('c/vig8.png')
print('ok')
