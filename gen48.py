import re,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
s=open('build47.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("75b3cf62*.mp3","3ed94f66*.mp3");rep("'nima.mp4'","'muhasaba.mp4'");rep("c/bg39.png","c/bg40.png")
newH='''def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    inv=any(len(z)>3 and z[3]==2 for z in l)
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t="";gh=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        if tt.startswith('#'):
            gh=f'<div style="{vi}position:absolute;right:-40px;bottom:-150px;font-size:1050px;line-height:1;color:rgba(217,58,31,.15);font-weight:bold">{tt[1:]}</div>';continue
        sz=z[2] if len(z)>2 and z[2] else (100 if len(l)>1 else 160)
        if inv:
            col='#FFD21F' if y else '#fff'; sh='0 0 34px '+('#FF5A2A' if y else '#aaa')+',0 4px 0 rgba(0,0,0,.5)'
        else:
            col='#D93A1F' if y else '#17171C'; sh='0 3px 0 rgba(255,255,255,.55)'
        t+=f'<div style="font-size:{sz}px;color:{col};text-shadow:{sh};line-height:1.22">{tt}</div>'
    if ik:
        txt=f'<div style="{vi}position:absolute;left:50px;top:800px;width:980px;height:900px;display:flex;flex-direction:column;justify-content:center">{t}</div>'
        ico=f'<div style="{vt}position:absolute;left:250px;top:200px;width:580px;height:580px;transform:rotate(4deg)"><svg viewBox="0 0 200 200" width="580" height="580" style="filter:drop-shadow(14px 18px 0 rgba(0,0,0,.20))">{ic[ik]}</svg></div>'
    else:
        txt=f'<div style="{vi}position:absolute;left:50px;top:0;width:980px;height:1920px;display:flex;flex-direction:column;justify-content:center">{t}</div>';ico=''
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{gh}{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("(1.06+0.10*sin(3.14159*t/{T}))","1.12",2)
rep("x='(iw-1080)/2+60*sin(t/3)'","x='(iw-1080)/2-120+240*t/{T}'")
rep("y='(ih-1920)/2+170-340*t/{T}'","y='(ih-1920)/2+30*sin(t/2)'")
rep("hue=h='-6+12*t/{T}'","hue=h='-3+6*t/{T}'")
rep("x='-mod(t*14,1080)':y='mod(t*5,960)-960'","x='-mod(t*22,1080)':y='-mod(t*30,960)'")
rep("x='-mod(t*38,1080)':y='mod(t*9,960)-960'","x='-mod(t*60,1080)':y='-mod(t*80,960)'")
rep("d=(3*i+3)%5","d=(4*i+1)%5");rep("d=(2*i)%3","d=(2*i+1)%3")
# blinds transition
rep('''for k_ in range(1,len(tm),3): ins+=["-loop","1","-framerate","60","-t","0.8","-i","c/iris.png"]''','''for k_ in range(1,len(tm),2): ins+=["-f","lavfi","-t","0.8","-i","color=c=black:s=1080x1920:r=60"]''')
rep("nS=len(range(1,len(tm),3))","nS=len(range(1,len(tm),2))")
s=re.sub(r"    for j_,k_ in enumerate\(range\(1,len\(tm\),3\)\):\n.*?last=f\"st\{k_\}\"\n",lambda m:'''    for j_,k_ in enumerate(range(1,len(tm),2)):
        a_=max(tm[k_][0]-0.3,0.0); iA=base+j_
        wx="180*(1-abs(1-2*min(1,T/0.6)))"
        ge="geq=r='0':g='0':b='0':a='255*if(lt(mod(floor(X/180),2),1),lt(mod(X,180),"+wx+"),gt(mod(X,180),180-"+wx+"))'"
        fc.append(f"[{iA}:v]format=rgba,{ge},setpts=PTS+{a_:.3f}/TB[cl{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x=0:y=0:eof_action=pass[st{k_}]");last=f"st{k_}"
''',s,count=1,flags=re.S)
rep("any(len(z)>3 and z[3] for z in c[2])","any(len(z)>3 and z[3]==2 for z in c[2])")
rep('"c/paper.png"','"c/noir.png"')
rep("anoisesrc=color=pink:amplitude=0.5","anoisesrc=color=white:amplitude=0.5")
rep("highpass=f=500,lowpass=f=2600,tremolo=f=3.3:d=0.25,volume=0.05","volume='pow(max(0,1-mod(t,1)*35),4)':eval=frame,highpass=f=700,lowpass=f=3200,volume=0.2")
# icons
INK='#17171C';VE='#D93A1F';GO='#E0A100';ST='#24324A';GR='#B5A98F'
S={}
S['lone']=f'<circle cx="100" cy="100" r="92" fill="{VE}" opacity=".9"/><ellipse cx="124" cy="176" rx="64" ry="9" fill="#000" opacity=".25"/><circle cx="100" cy="62" r="23" fill="{INK}"/><path d="M62 176Q60 94 100 94Q140 94 138 176Z" fill="{INK}"/>'
S['rug']=f'<path d="M50 20H150V180H50Z" fill="{VE}"/><path d="M62 32H138V168H62Z" fill="none" stroke="{GO}" stroke-width="6"/><path d="M76 150V90Q100 44 124 90V150Z" fill="#F6EFE1"/><path d="M50 14V26M62 14V26M74 14V26M86 14V26M98 14V26M110 14V26M122 14V26M134 14V26M146 14V26" stroke="{GR}" stroke-width="4"/>'
S['book']=f'<rect x="46" y="26" width="112" height="148" rx="8" fill="{ST}"/><rect x="46" y="26" width="18" height="148" rx="6" fill="#16213A"/><rect x="82" y="60" width="58" height="10" rx="4" fill="{GO}"/><rect x="82" y="80" width="44" height="8" rx="4" fill="{GO}" opacity=".7"/><path d="M130 174V196L138 188L146 196V174Z" fill="{VE}"/><g fill="{GR}"><circle cx="70" cy="18" r="5"/><circle cx="96" cy="10" r="4"/><circle cx="124" cy="16" r="6"/><circle cx="150" cy="8" r="4"/><circle cx="52" cy="6" r="3"/></g><path d="M46 26Q100 10 158 26" stroke="{GR}" stroke-width="5" fill="none" stroke-dasharray="3 7"/>'
S['feet']=f'<g fill="{INK}"><path d="M52 30C74 26 84 54 80 84C78 100 66 108 56 106C46 104 40 86 40 66C40 46 44 32 52 30Z"/><ellipse cx="58" cy="132" rx="15" ry="19"/><g transform="translate(70 40)"><path d="M52 30C74 26 84 54 80 84C78 100 66 108 56 106C46 104 40 86 40 66C40 46 44 32 52 30Z"/><ellipse cx="58" cy="132" rx="15" ry="19"/></g></g>'
S['foot']=f'<g fill="{INK}"><path d="M70 20C100 14 114 56 108 96C104 120 88 132 74 130C60 128 52 104 52 76C52 46 58 22 70 20Z"/><ellipse cx="78" cy="162" rx="20" ry="24"/></g>'
S['speech']=f'<path d="M24 36H156Q176 36 176 56V116Q176 136 156 136H92L52 174V136H44Q24 136 24 116V56Q24 36 24 36Z" fill="{VE}"/><g fill="#fff"><circle cx="70" cy="86" r="9"/><circle cx="100" cy="86" r="9"/><circle cx="130" cy="86" r="9"/></g><g stroke="{INK}" stroke-width="9" fill="none" stroke-linecap="round"><path d="M170 150Q190 170 170 190"/></g>'
S['scales']=f'<path d="M100 28V168M64 176H136" stroke="{INK}" stroke-width="12" stroke-linecap="round"/><path d="M26 56H174" stroke="{GO}" stroke-width="12" stroke-linecap="round"/><circle cx="100" cy="28" r="12" fill="{GO}"/><path d="M34 60L14 122M34 60L62 122M166 60L138 122M166 60L186 122" stroke="{INK}" stroke-width="5"/><path d="M8 122A32 32 0 0 0 68 122Z" fill="{VE}"/><path d="M132 122A32 32 0 0 0 192 122Z" fill="{ST}"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0,1.27,[["رَحْ تَقِفُ",0,130],["أَمَامَ اللَّهِ",1,150]],None),
(1.27,1.91,[["وَحْدَكَ",1,330]],'lone'),
(1.91,3.53,[["#١",0],["وَيَسْأَلُكَ عَنْ",0,100],["تَرْكِكَ",1,190],["لِلصَّلَاةِ",1,190]],'rug'),
(3.74,4.985,[["#٢",0],["وَعَنْ هَجْرِكَ",0,110],["لِكِتَابِهِ",1,200]],'book'),
(5.185,6.055,[["#٣",0],["وَعَنْ كُلِّ",0,110],["فِعْلٍ",1,260]],'feet',[('foot',840,1560,170,0.2,'tick'),('foot',250,1640,150,0.45,'tick')]),
(6.055,7.555,[["#٤",0],["وَعَنْ كُلِّ",0,110],["كَلِمَةٍ",1,220],["قُلْتَهَا",0,110]],'speech'),
(7.785,8.58,[["فَحَاسِبْ",1,230],["نَفْسَكَ",1,230]],'scales'),
(8.58,9.585,[["قَبْلَ أَنْ",0,130,2],["تُحَاسَبَ",1,300,2]],None),
]
END=[["فَحَاسِبْ نَفْسَكَ",1,120],["قَبْلَ أَنْ تُحَاسَبَ",1,110],["ذِكْرَى",0,56]]
FX=['swish','thud','rustle','drop','tick','pop','click','gavel','pop']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,1.69,1.91,3.53,3.74,4.985,5.185,7.555,7.785,8.58,9.06,9.061,9.585]
    A=[0.02,1.5,1.72,3.15,3.34,4.45,4.62,6.70,7.05,7.95,8.62,8.9,9.3]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build48.py','w').write(s)
# assets
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_];tt=(yy/H_)[...,None]
img=np.array([248,241,227])*(1-tt)+np.array([232,220,196])*tt
g=np.exp(-(((xx-1150)/520.0)**2+((yy-2000)/520.0)**2))
img=img*(1-g[...,None]*0.55)+g[...,None]*0.55*np.array([226,110,80])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg40.png')
rng=np.random.default_rng(48)
def tile(name,n,w0,w1,alpha,blur,big=False):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0))
    for _ in range(n):
        x,y=int(rng.integers(0,1080)),int(rng.integers(0,960));w=int(rng.integers(w0,w1));h=max(2,w//4 if not big else w)
        fl=Image.new('RGBA',(w*2,w*2),(0,0,0,0));d_=ImageDraw.Draw(fl)
        if big: d_.ellipse([w//2,w//2,w//2+w,w//2+w],fill=(90,50,30,alpha))
        else: d_.rounded_rectangle([w//2,w-h//2,w//2+w,w+h//2],h//2,fill=(70,45,30,alpha))
        fl=fl.rotate(float(rng.integers(0,180)),resample=Image.BICUBIC)
        for ox in(-1080,0,1080):
            for oy in(-960,0,960): lay.alpha_composite(fl,(max(0,x+ox-w),max(0,y+oy-w))) if (x+ox-w>=0 and y+oy-w>=0 and x+ox+w<=1080 and y+oy+w<=960) else None
        lay.alpha_composite(fl.crop((0,0,min(w*2,1080-max(0,x-w)),min(w*2,960-max(0,y-w)))),(max(0,x-w),max(0,y-w))) if False else None
    lay=lay.filter(ImageFilter.GaussianBlur(blur));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(name)
tile('c/dust1.png',34,14,30,150,0.7);tile('c/dust2.png',5,120,220,22,22,True)
nr=np.zeros((1920,1080,4),np.uint8);y2,x2=np.mgrid[0:1920,0:1080]
gl=np.exp(-(((x2-540)/700.0)**2+((y2-1700)/600.0)**2))
nr[...,0]=(14+90*gl).astype(np.uint8);nr[...,1]=(12+18*gl).astype(np.uint8);nr[...,2]=(16+10*gl).astype(np.uint8);nr[...,3]=250
Image.fromarray(nr,'RGBA').save('c/noir.png')
print('ok')
