import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
s=open('build44.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("9ff44b6c*.mp3","03601b57*.mp3");rep("'rizq.mp4'","'ibtila.mp4'");rep("c/bg36.png","c/bg37.png")
# layout: icon stage panel on top, text block below
rep("left:90px;top:225px;width:900px;height:1060px;border-radius:80px;border:3px solid rgba(255,225,170,.32);background:linear-gradient(170deg,rgba(255,255,255,.10),rgba(255,255,255,.025));box-shadow:0 0 90px rgba(240,190,90,.14)","left:90px;top:200px;width:900px;height:640px;border-radius:56px;border:3px solid rgba(120,230,240,.38);background:radial-gradient(circle at 50% 45%,rgba(110,225,240,.16),rgba(60,40,120,.10) 70%);box-shadow:0 0 90px rgba(100,220,240,.16)")
rep("{260 if ik else 0}px","{310 if ik else 0}px")
rep("{panel}{txt+ico}","{panel}{ico+txt}")
rep("height:330px;display:flex;flex-direction:column;justify-content:center","height:330px;margin-top:170px;display:flex;flex-direction:column;justify-content:center")
rep("margin-top:50px","margin-top:0px")
rep("radial-gradient(circle,rgba(255,215,120,.22),rgba(255,215,120,0) 68%)","radial-gradient(circle,rgba(110,225,240,.18),rgba(110,225,240,0) 68%)")
rep("rgba(255,190,140,.55)","rgba(120,230,240,.55)");rep("rgba(255,190,140,.6)","rgba(120,230,240,.6)")
# camera: constant scale, diagonal drift
rep("(1.12-0.05*t/{T})","(1.10+0.02*sin(t/4))",2)
rep("x='(iw-1080)/2+60*sin(t/3)'","x='(iw-1080)/2-90+180*t/{T}'")
rep("y='(ih-1920)/2-100+200*t/{T}'","y='(ih-1920)/2+110-220*t/{T}'")
rep("hue=h='-15+25*t/{T}'","hue=h='30-45*t/{T}'")
# diagonal dust
rep("x='25*sin(t/2)':y='-960+mod(t*10,960)'","x='-1080+mod(t*16,1080)':y='-960+mod(t*22,960)'")
rep("x='-18*sin(t/3)':y='-960+mod(t*26,960)'","x='-1080+mod(t*40,1080)':y='-960+mod(t*55,960)'")
rep("d=(2*i+2)%5","d=(4*i+3)%5");rep("d=(2*i+2)%3","d=i%3")
# interlocking bars transition on every third boundary
rep("""for k_ in range(1,len(tm),2): ins+=["-loop","1","-framerate","60","-t","1.0","-i","c/inkwipe.png"]""","""for k_ in range(2,len(tm),3): ins+=["-loop","1","-framerate","60","-t","0.8","-i","c/barA.png","-loop","1","-framerate","60","-t","0.8","-i","c/barB.png"]""")
rep("    nS=len(range(1,len(tm),2))","    nS=2*len(range(2,len(tm),3))")
s=re.sub(r"    for k_ in range\(1,len\(tm\),2\):\n        a_=max.*?last=f\"st\{k_\}\"\n",lambda m:'''    for j_,k_ in enumerate(range(2,len(tm),3)):
        a_=max(tm[k_][0]-0.3,0.0); iA=base+2*j_; iB=iA+1
        op=f"abs(1-2*min(1,max(0,(t-{a_:.3f})/0.6)))"
        fc.append(f"[{iA}:v]format=rgba,setpts=PTS+{a_:.3f}/TB[cl{k_}]")
        fc.append(f"[{iB}:v]format=rgba,setpts=PTS+{a_:.3f}/TB[cr{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x='-1080*{op}':y=0:eof_action=pass[sl{k_}]")
        fc.append(f"[sl{k_}][cr{k_}]overlay=x='1080*{op}':y=0:eof_action=pass[st{k_}]");last=f"st{k_}"
''',s,count=1,flags=re.S)
rep("anoisesrc=color=pink","anoisesrc=color=brown")
rep("highpass=f=1000,lowpass=f=4200,tremolo=f=0.25:d=0.5,volume=0.028","lowpass=f=500,tremolo=f=0.11:d=0.9,volume=0.07")
# icons: line + soft cyan fill
A='stroke="#e8f7ff" stroke-width="8" stroke-linecap="round" stroke-linejoin="round" fill="#6ee7f0" fill-fill="1"'
def G(inner,fill='fill="#6ee7f0" fill-opacity=".16"'): return f'<g stroke="#e8f7ff" stroke-width="8" stroke-linecap="round" stroke-linejoin="round" {fill}>{inner}</g>'
C='stroke="#6ee7f0"'
S={}
S['bed']=G(f'<path d="M20 160V60"/><path d="M20 118H180V160"/><path d="M180 118V96Q180 84 168 84H96V118"/><rect x="34" y="82" width="44" height="26" rx="13" {C}/><path d="M20 160H180" opacity=".6"/>')
S['fall_steps']=G(f'<path d="M20 40H70V80H110V120H150V160H184" fill="none"/><path d="M150 40V96M128 78L150 100L172 78" {C} fill="none"/>')
S['speech2']=G(f'<path d="M26 40H174Q186 40 186 52V118Q186 130 174 130H108L68 168V130H26Q14 130 14 118V52Q14 40 26 40Z"/><path d="M48 70H152M48 98H118" {C} fill="none"/>')
S['repeat']=G(f'<path d="M150 80A56 56 0 0 0 52 70" fill="none"/><path d="M52 120A56 56 0 0 0 148 130" fill="none" {C}/><path d="M156 52V84H124M44 148V116H76" fill="none"/>')
S['cup']=G(f'<path d="M46 76H146L136 152Q134 168 118 168H74Q58 168 56 152Z"/><path d="M146 92Q184 90 180 122Q176 146 140 142" fill="none"/><path d="M70 56Q96 26 122 56" fill="none" {C}/>')
S['umbrella']=G(f'<path d="M100 24Q28 30 22 104H178Q172 30 100 24Z"/><path d="M100 104V152Q100 174 78 172" fill="none" {C}/><path d="M62 104Q64 64 100 28M138 104Q136 64 100 28" fill="none" opacity=".6"/>')
S['drop']=G(f'<path d="M100 22Q58 84 58 120A42 42 0 0 0 142 120Q142 84 100 22Z"/><path d="M76 124Q78 144 96 150" fill="none" {C}/>')
S['podium']=G(f'<path d="M20 172V122H70V172M70 172V82H130V172M130 172V132H180V172"/><path d="M84 62H116" {C} fill="none"/>')
S['check_list']=G(f'<path d="M48 36H152V172H48Z"/><path d="M76 24H124V48H76Z" {C}/><path d="M72 100L92 120L132 78" fill="none" {C}/><path d="M72 148H128" fill="none"/>')
S['wall']=G(f'<rect x="20" y="40" width="160" height="130" rx="10"/><path d="M20 83H180M20 126H180M70 40V83M130 40V83M100 83V126M45 126V170M155 126V170" fill="none" {C}/>')
S['books']=G(f'<rect x="26" y="130" width="148" height="34" rx="8"/><rect x="40" y="92" width="130" height="34" rx="8"/><rect x="30" y="54" width="140" height="34" rx="8" {C}/><path d="M50 147H120" fill="none" opacity=".6"/>')
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src="""P=[
(0,1.07,[["لَمَّا تَشُوفُ مَرِيضًا",1]],'bed'),
(1.19,2.685,[["أَوْ شَخْصًا وَاقِعًا",0],["بِمَعْصِيَةٍ",1]],'fall_steps'),
(2.885,4.225,[["عَوِّدْ لِسَانَكَ",0],["أَنَّكَ تَقُولُ:",1]],'speech2',[('repeat',830,330,140,0.35,'tick')]),
(4.665,5.62,[["الْحَمْدُ لِلَّهِ",1]],'cup'),
(5.62,7.115,[["الَّذِي عَافَانِي",0],["مِمَّا ابْتَلَاكَ بِهِ",1]],'umbrella',[('drop',230,330,110,0.3,'drop'),('drop',850,300,100,0.5,'drop'),('drop',760,420,80,0.7,'tick')]),
(7.315,8.97,[["وَفَضَّلَنِي عَلَى كَثِيرٍ",0],["مِمَّنْ خَلَقَ",1]],'podium'),
(8.97,9.585,[["تَفْضِيلًا",1]],None),
(9.815,10.875,[["لِأَنَّكَ لَوْ قُلْتَهَا",1]],'check_list'),
(11.135,12.54,[["لَمْ يُصِبْكَ",0],["هَذَا الْبَلَاءُ",1]],'wall',[('drop',810,360,120,0.4,'drop')]),
(12.75,14.1,[["رَوَاهُ التِّرْمِذِيُّ (٣٤٣٢)",1],["وَابْنُ مَاجَهْ (٣٨٩٢)، وَصَحَّحَهُ الْأَلْبَانِيُّ",0]],'books'),
(14.33,15.28,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["الْحَمْدُ لِلَّهِ الَّذِي عَافَانِي",1],["مِمَّا ابْتَلَاكَ بِهِ",0],["ذِكْرَى",0]]
FX=['click','rustle','pop','drop','swish','thud','pop','tick','drop','rustle','thud','pop']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,1.07,1.19,2.685,2.885,9.585,9.815,10.875,11.135,12.54,14.33,15.28]
    A=[0.06,0.89,1.09,2.37,2.49,8.4,8.6,9.59,9.94,11.04,12.9,13.6]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build45.py','w').write(s)
H,Wd=2304,1296
yy,xx=np.mgrid[0:H,0:Wd];t=yy/H
img=np.array([34,16,64])*(1-t[...,None])+np.array([8,6,18])*t[...,None]
g=np.exp(-(((xx-0)/(Wd*0.35))**2+((yy-H*0.5)/(H*0.4))**2))
img=img+g[...,None]*np.array([20,110,125])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg37.png')
rng=np.random.default_rng(45)
def tile(name,n,kind,alpha,blur):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d=ImageDraw.Draw(lay)
    for _ in range(n):
        x,y=int(rng.integers(0,1080)),int(rng.integers(0,960))
        for ox in(-1080,0,1080):
            for oy in(-960,0,960):
                X,Y=x+ox,y+oy
                if kind=='dash': d.line([X,Y,X-14,Y+34],fill=(190,245,255,alpha),width=3)
                else:
                    r=int(rng.integers(34,80));d.ellipse([X-r,Y-r,X+r,Y+r],fill=(120,200,255,alpha))
    lay=lay.filter(ImageFilter.GaussianBlur(blur));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(name)
tile('c/dust1.png',22,'dash',150,0.7);tile('c/dust2.png',4,'soft',22,12)
def bars(name,odd):
    a=np.zeros((1920,1080,4),np.uint8)
    for k in range(6):
        if k%2==(1 if odd else 0):
            y0=k*320;a[y0:y0+320,:,0]=14;a[y0:y0+320,:,1]=10;a[y0:y0+320,:,2]=34;a[y0:y0+320,:,3]=240
            a[y0:y0+3,:,:3]=[110,225,240];a[y0:y0+3,:,3]=220
            a[y0+317:y0+320,:,:3]=[110,225,240];a[y0+317:y0+320,:,3]=220
    Image.fromarray(a,'RGBA').save(name)
bars('c/barA.png',False);bars('c/barB.png',True)
