import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
s=open('build46.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("b3ebfd1c*.mp3","75b3cf62*.mp3");rep("'half.mp4'","'nima.mp4'");rep("c/bg38.png","c/bg39.png")
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    dk=any(len(z)>3 and z[3] for z in l)
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        if dk:
            col='#C2410C' if y else '#0F3D2E'; sh='0 2px 0 rgba(255,255,255,.8)'
        else:
            col='#FFD21F' if y else '#fff'; sh='0 0 30px '+('#FFB800' if y else '#cfe3ff')+',6px 8px 0 rgba(0,0,0,.28)'
        t+=f'<div style="font-size:{sz}px;color:{col};text-shadow:{sh};line-height:1.25">{tt}</div>'
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    if ik:
        txt=f'<div style="{vi}position:absolute;left:50px;top:250px;width:980px;height:900px;display:flex;flex-direction:column;justify-content:center">{t}</div>'
        if dk: pos,sz_='left:10px;bottom:120px',640
        else: pos,sz_='left:-70px;bottom:-60px',760
        ico=f'<div style="{vt}position:absolute;{pos};width:{sz_}px;height:{sz_}px;transform:rotate(-6deg)"><svg viewBox="0 0 200 200" width="{sz_}" height="{sz_}" style="filter:drop-shadow(16px 20px 0 rgba(0,0,0,.28))">{ic[ik]}</svg></div>'
    else:
        txt=f'<div style="{vi}position:absolute;left:50px;top:0;width:980px;height:1920px;display:flex;flex-direction:column;justify-content:center">{t}</div>';ico=''
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("drop-shadow(0 0 14px rgba(255,150,90,.6))","drop-shadow(8px 10px 0 rgba(0,0,0,.27))")
# camera
rep("rotate=a='0.03*sin(t/5)':ow=iw:oh=ih:c=black,scale=","scale=")
rep("(1.13-0.03*t/{T})","(1.06+0.10*sin(3.14159*t/{T}))",2)
rep("x='(iw-1080)/2+40*sin(t/2.5)'","x='(iw-1080)/2+60*sin(t/3)'")
rep("y='(ih-1920)/2+50*cos(t/3)'","y='(ih-1920)/2+170-340*t/{T}'")
rep("hue=h='-25+35*t/{T}'","hue=h='-6+12*t/{T}'")
rep("x='-mod(t*9,1080)':y='-mod(t*48,960)'","x='-mod(t*14,1080)':y='mod(t*5,960)-960'")
rep("x='-mod(t*20,1080)':y='-mod(t*95,960)'","x='-mod(t*38,1080)':y='mod(t*9,960)-960'")
rep("d=(2*i+1)%5","d=(3*i+3)%5");rep("d=(i+2)%3","d=(2*i)%3")
# iris transition
rep('''for k_ in range(1,len(tm),2): ins+=["-loop","1","-framerate","60","-t","0.7","-i","c/dip.png"]''','''for k_ in range(1,len(tm),3): ins+=["-loop","1","-framerate","60","-t","0.8","-i","c/iris.png"]''')
rep("nS=len(range(1,len(tm),2))","nS=len(range(1,len(tm),3))")
s=re.sub(r"    for j_,k_ in enumerate\(range\(1,len\(tm\),2\)\):\n.*?last=f\"st\{k_\}\"\n",lambda m:'''    for j_,k_ in enumerate(range(1,len(tm),3)):
        a_=max(tm[k_][0]-0.22,0.0); iA=base+j_
        sx="trunc(2600*(0.04+0.96*min(1,max(0,(t-%.3f)/0.3)))/2)*2"%a_
        fc.append(f"[{iA}:v]format=rgba,fade=t=out:st=0.32:d=0.3:alpha=1,setpts=PTS+{a_:.3f}/TB,scale=w='{sx}':h='{sx}':eval=frame[cl{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x='540-w/2':y='960-h/2':eof_action=pass[st{k_}]");last=f"st{k_}"
''',s,count=1,flags=re.S)
# paper light scene
rep("    L=len(layers)\n","""    L=len(layers)
    pi_=[i for i,c in enumerate(cards) if any(len(z)>3 and z[3] for z in c[2])]
    if pi_: pa=tm[pi_[0]][0]-0.2; pb=tm[pi_[-1]][1]+0.05
""")
rep("    for q_ in XL: ins+=[\"-i\",f\"fx/{q_[3]}.wav\"]\n","""    for q_ in XL: ins+=["-i",f"fx/{q_[3]}.wav"]
    if pi_: ins+=["-loop","1","-framerate","60","-t",f"{pb-pa:.3f}","-i","c/paper.png"]
""")
rep('    last="b3"\n','''    last="b3"
    if pi_:
        IP=IA+1+len(XL)
        fc.append(f"[{IP}:v]format=rgba,fade=t=in:st=0:d=0.45:alpha=1,fade=t=out:st={pb-pa-0.35:.3f}:d=0.35:alpha=1,setpts=PTS+{pa:.3f}/TB[pp]")
        fc.append(f"[{last}][pp]overlay=x=0:y='160*pow(max(0,1-(t-{pa:.3f})/0.5),3)':eof_action=pass[b4]");last="b4"
''')
rep("anoisesrc=color=brown:amplitude=0.5","anoisesrc=color=pink:amplitude=0.5")
rep("lowpass=f=260,tremolo=f=0.1:d=0.5,volume=0.11","highpass=f=500,lowpass=f=2600,tremolo=f=3.3:d=0.25,volume=0.05")
# icons: flat long-shadow style
CO='#FF5A5F';GO='#FFC83D';OR='#FF8A3D';MI='#3DDC97';SK='#5CC8FF';CR='#FFF1D0';DP='#4A3A78'
S={}
S['gift']=f'<rect x="30" y="86" width="140" height="94" rx="10" fill="{CO}"/><rect x="20" y="58" width="160" height="36" rx="10" fill="#FF8A8A"/><rect x="88" y="58" width="24" height="122" fill="{GO}"/><ellipse cx="70" cy="44" rx="30" ry="16" fill="{GO}" transform="rotate(-20 70 44)"/><ellipse cx="130" cy="44" rx="30" ry="16" fill="{GO}" transform="rotate(20 130 44)"/><circle cx="100" cy="52" r="12" fill="#E8A400"/>'
S['heartp']=f'<path d="M100 176C26 124 24 56 68 46C88 42 100 58 100 66C100 58 112 42 132 46C176 56 174 124 100 176Z" fill="{CO}"/><path d="M24 104H66L82 70L108 142L124 96H176" stroke="#fff" stroke-width="10" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
S['shirt']=f'<path d="M70 24L100 40L130 24L176 56L152 94L134 82V176H66V82L48 94L24 56Z" fill="{SK}"/><path d="M82 28L100 58L118 28Z" fill="#2F8FD8"/><path d="M100 58V176" stroke="#2F8FD8" stroke-width="6"/><circle cx="100" cy="86" r="4" fill="#fff"/><circle cx="100" cy="112" r="4" fill="#fff"/>'
S['cup']=f'<path d="M50 44H150L134 176H66Z" fill="#BFEAFF"/><path d="M58 96H142L134 176H66Z" fill="{SK}"/><rect x="66" y="56" width="14" height="60" rx="7" fill="#fff" opacity=".7"/><path d="M100 4C88 22 82 32 100 36C118 32 112 22 100 4Z" fill="{SK}"/>'
S['gem']='<path d="M50 40H150L186 84L100 176L14 84Z" fill="#2FC4CB"/><path d="M50 40H150L130 84H70Z" fill="#A8F5F7"/><path d="M14 84H70L100 176Z" fill="#5CE1E6"/><path d="M186 84H130L100 176Z" fill="#1E9AA3"/><path d="M70 84H130L100 176Z" fill="#43D3DA"/>'
S['smoke']=f'<path d="M60 170C16 150 36 108 78 118C58 86 110 54 132 88C172 68 192 122 152 142C162 174 104 192 60 170Z" fill="{DP}"/><path d="M96 60C84 44 108 36 98 16" stroke="{DP}" stroke-width="12" fill="none" stroke-linecap="round"/><circle cx="110" cy="116" r="10" fill="#6B58A8"/>'
S['ghost']=f'<rect x="30" y="86" width="140" height="94" rx="10" fill="none" stroke="{GO}" stroke-width="9" stroke-dasharray="14 12"/><rect x="20" y="58" width="160" height="36" rx="10" fill="none" stroke="{GO}" stroke-width="9" stroke-dasharray="14 12"/><path d="M100 58V180" stroke="{GO}" stroke-width="9" stroke-dasharray="14 12"/><circle cx="170" cy="34" r="6" fill="{GO}"/><circle cx="188" cy="60" r="4" fill="{GO}"/><circle cx="22" cy="36" r="5" fill="{GO}"/>'
S['shield2']=f'<path d="M100 16L172 42V100C172 144 138 170 100 186C62 170 28 144 28 100V42Z" fill="{MI}"/><path d="M100 16L172 42V100C172 144 138 170 100 186Z" fill="#2BB57C"/><path d="M64 100L92 128L138 72" stroke="#fff" stroke-width="15" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
S['dome2']=f'<path d="M36 124C36 72 68 46 100 38C132 46 164 72 164 124Z" fill="{GO}"/><rect x="24" y="124" width="152" height="50" rx="6" fill="{OR}"/><path d="M86 174V148Q100 130 114 148V174Z" fill="#7A3E00"/><path d="M104 2A15 15 0 1 0 104 32A11 11 0 1 1 104 2Z" fill="#fff"/>'
S['pen']=f'<g transform="rotate(35 100 100)"><rect x="82" y="14" width="36" height="110" rx="10" fill="{OR}"/><rect x="82" y="14" width="36" height="24" rx="10" fill="{CO}"/><path d="M82 124H118L100 172Z" fill="{GO}"/><path d="M92 150H108L100 172Z" fill="#3a2a00"/></g><path d="M20 182Q50 160 80 182T140 182" stroke="{SK}" stroke-width="9" fill="none" stroke-linecap="round"/>'
S['umbrella']=f'<path d="M16 100C16 50 58 22 100 22C142 22 184 50 184 100Z" fill="{CO}"/><path d="M58 100C58 60 80 30 100 22C120 30 142 60 142 100Z" fill="#FF9A9A"/><path d="M100 100V158Q100 182 78 176" stroke="#7A3E00" stroke-width="11" fill="none" stroke-linecap="round"/><circle cx="100" cy="18" r="8" fill="#7A3E00"/>'
S['sunset']=f'<path d="M44 130A56 56 0 0 1 156 130Z" fill="{OR}"/><g stroke="{GO}" stroke-width="10" stroke-linecap="round"><path d="M100 40V58M42 62L54 74M158 62L146 74M20 110H36M164 110H180"/></g><rect x="10" y="130" width="180" height="50" rx="8" fill="#B13A00"/><path d="M50 150H90M110 150H150M70 166H130" stroke="{OR}" stroke-width="7" stroke-linecap="round"/>'
S['cycle']=f'<path d="M36 96A64 64 0 0 1 144 52" stroke="{MI}" stroke-width="17" fill="none" stroke-linecap="round"/><path d="M130 22L172 56L124 76Z" fill="{MI}"/><path d="M164 104A64 64 0 0 1 56 148" stroke="{OR}" stroke-width="17" fill="none" stroke-linecap="round"/><path d="M70 178L28 144L76 124Z" fill="{OR}"/><path d="M100 128C64 104 66 74 86 70C94 68 100 76 100 80C100 76 106 68 114 70C134 74 136 104 100 128Z" fill="{CO}"/>'
S['bolt2']=f'<circle cx="100" cy="100" r="88" fill="{CO}"/><path d="M116 18L54 112H98L84 184L148 84H104Z" fill="{GO}"/>'
S['storm']=f'<path d="M50 118C20 118 16 76 50 72C52 40 100 28 118 58C150 44 182 76 160 112C176 124 164 118 150 118Z" fill="#5B6B8C"/><path d="M60 100C60 70 110 50 130 78" stroke="#7E8FB0" stroke-width="8" fill="none" stroke-linecap="round"/><g stroke="{SK}" stroke-width="10" stroke-linecap="round"><path d="M60 140L48 172M100 140L88 172M140 140L128 172"/></g>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0,1.76,[["لَا تَغْفُلْ",1,210],["عَنْ نِعَمِ اللَّهِ عَلَيْكَ",0,96]],'gift'),
(1.99,2.505,[["الصِّحَّةُ",1,300]],'heartp'),
(2.685,3.22,[["الْمَلْبَسُ",1,300]],'shirt',[('heartp',930,1350,150,0.12,'pop')]),
(3.41,3.955,[["الْمَشْرَبُ",1,300]],'cup',[('heartp',930,1350,150,0.0,'pop'),('shirt',930,1510,150,0.12,'pop')]),
(4.145,5.0,[["كُلُّ هَذِهِ",0,110],["النِّعَمِ",1,250]],'gem'),
(5.0,5.745,[["يَسْعَى",0,110],["الشَّيْطَانُ",1,230]],'smoke'),
(5.745,6.775,[["أَنْ يُنْسِيَكَ",0,120],["شُكْرَهَا",1,220]],'ghost'),
(7.135,8.21,[["فَاحْرِصْ",1,190],["دَائِمًا",0,150]],'shield2'),
(8.21,9.735,[["أَنَّكَ تَشْكُرُ",0,120],["اللَّهَ",1,250],["عَلَى هَذِهِ النِّعَمِ",0,90]],'dome2',[('heartp',930,1330,140,0.1,'pop'),('shirt',930,1480,140,0.25,'pop'),('cup',930,1630,140,0.4,'pop')]),
(9.915,10.825,[["وَكَانَ مِنْ",0,110],["دُعَاءِ",1,230]],'pen'),
(10.825,12.18,[["النَّبِيِّ",0,150],["عَلَيْهِ الصَّلَاةُ وَالسَّلَامُ",1,100]],None),
(12.33,13.565,[["اللَّهُمَّ إِنِّي",0,120,1],["أَعُوذُ بِكَ",1,200,1]],'umbrella'),
(13.565,14.63,[["مِنْ",0,100,1],["زَوَالِ نِعْمَتِكَ",1,130,1]],'sunset'),
(14.89,15.86,[["وَتَحَوُّلِ",0,130,1],["عَافِيَتِكَ",1,190,1]],'cycle'),
(16.14,17.155,[["وَفُجَاءَةِ",0,130,1],["نِقْمَتِكَ",1,200,1]],'bolt2'),
(17.435,18.315,[["وَجَمِيعِ",0,130,1],["سُخْطِكَ",1,210,1]],'storm'),
(18.315,19.9,[],'gift'),
(20.12,21.07,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,200]],None),
]
END=[["«اللَّهُمَّ إِنِّي أَعُوذُ بِكَ",1,78],["مِنْ زَوَالِ نِعْمَتِكَ وَتَحَوُّلِ عَافِيَتِكَ",1,64],["وَفُجَاءَةِ نِقْمَتِكَ وَجَمِيعِ سَخَطِكَ»",1,64],["رَوَاهُ مُسْلِمٌ (٢٧٣٩)",0,56],["ذِكْرَى",0,56]]
FX=['pop','cascade','click','drop','pop','rustle','tick','swish','pop','click','thud','swish','drop','click','thud','rustle','pop','thud','pop']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,1.76,1.99,2.505,2.685,3.22,3.41,3.955,4.145,6.775,7.135,9.735,9.915,12.18,12.33,14.63,14.89,15.86,16.14,17.155,17.435,18.315,20.12,21.07]
    A=[a0,1.39,1.78,2.31,2.58,3.16,3.42,4.01,4.22,6.55,6.86,9.15,9.30,11.19,11.38,13.52,13.82,14.92,15.13,16.18,16.44,17.19,19.30,20.02]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build47.py','w').write(s)
# assets
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_]
d=yy-(1100-0.30*xx)
u=np.clip(d/10.0+0.5,0,1)[...,None]
tt=(yy/H_)[...,None]
top=np.array([10,125,88])*(1-tt)+np.array([4,66,50])*tt
bot=np.array([20,52,140])*(1-tt)+np.array([6,18,60])*tt
img=top*(1-u)+bot*u
g=np.exp(-(((xx-900)/380.0)**2+((yy-560)/380.0)**2))
img=img+g[...,None]*np.array([150,110,20])
ln=np.exp(-(d/5.0)**2)[...,None]*np.array([200,160,50])
img=img+ln*0.6
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg39.png')
rng=np.random.default_rng(47)
import math
def hexa(d_,x,y,r,col):
    d_.polygon([(x+r*math.cos(math.pi/3*k),y+r*math.sin(math.pi/3*k)) for k in range(6)],fill=col)
def tile(name,n,r0,r1,alpha,blur):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for _ in range(n):
        x,y=int(rng.integers(0,1080)),int(rng.integers(0,960));r=int(rng.integers(r0,r1))
        col=(255,215,110,alpha) if rng.random()<.6 else (255,255,255,alpha)
        for ox in(-1080,0,1080):
            for oy in(-960,0,960): hexa(d_,x+ox,y+oy,r,col)
    lay=lay.filter(ImageFilter.GaussianBlur(blur));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(name)
tile('c/dust1.png',26,4,9,150,0.8);tile('c/dust2.png',4,40,80,26,10)
ir=Image.new('RGBA',(2600,2600),(0,0,0,0));ImageDraw.Draw(ir).ellipse([60,60,2540,2540],fill=(255,200,70,225));ir.filter(ImageFilter.GaussianBlur(24)).save('c/iris.png')
pp=Image.new('RGBA',(1080,1920),(0,0,0,0));sh=Image.new('RGBA',(1080,1920),(0,0,0,0))
ImageDraw.Draw(sh).rounded_rectangle([54,212,1034,1792],70,fill=(0,0,0,110));sh=sh.filter(ImageFilter.GaussianBlur(22));pp.alpha_composite(sh)
dd=ImageDraw.Draw(pp);dd.rounded_rectangle([40,200,1040,1780],70,fill=(255,244,222,255));dd.rounded_rectangle([64,224,1016,1756],54,outline=(224,170,60,255),width=5)
pp.save('c/paper.png')
print('ok')
