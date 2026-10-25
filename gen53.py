import re,numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
s=open('build52.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("433adb27*.mp3","3b43b006*.mp3");rep("'khalq.mp4'","'rahma.mp4'");rep("c/bg44.png","c/bg45.png")
rep("('dust3','dust4','ring','vig4')","('dust5','dust6','ring','vig5')")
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
            col='#FFC1D0' if y else '#FFFFFF'; sh='0 0 40px rgba(255,160,190,.5),0 5px 0 rgba(0,0,0,.5)'
            t+=f'<div style="font-size:{sz}px;color:{col};text-shadow:{sh};line-height:1.2;white-space:nowrap">{tt}</div>'
        else:
            col='#C2325B' if y else '#3A1530'
            t+=f'<div style="font-size:{sz}px;line-height:1.22;color:{col};white-space:nowrap">{tt}</div>'
    if calm:
        txt=f'<div style="{vi}position:absolute;left:0;top:0;width:1080px;height:1920px;display:flex;flex-direction:column;justify-content:center;align-items:center">{t}</div>'
    else:
        pos='top:1000px;height:700px' if ik else 'top:0;height:1920px'
        txt=f'<div style="{vi}position:absolute;left:0;{pos};width:1080px;display:flex;flex-direction:column;justify-content:center;align-items:center"><div style="background:#FFF6EE;border-radius:64px;padding:46px 80px 56px;box-shadow:0 18px 0 rgba(90,30,60,.28);border:6px solid #F4B6C0;display:flex;flex-direction:column;align-items:center">{t}</div></div>'
    ico=''
    if ik:
        ico=f'<div style="{vt}position:absolute;left:270px;top:400px;width:540px;height:540px"><svg viewBox="0 0 200 200" width="540" height="540">{ic[ik]}</svg></div>'
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{txt}{ico}</body>'
'''
s=re.sub(r"def H\(l,ik,mode\):\n.*?\ndef build\(",lambda m_:newH+"def build(",s,count=1,flags=re.S)
rep("scale=w=1426:h=2534,crop=1080:1920:x='(iw-1080)/2+60*sin(t/2.5)':y='(ih-1920)/2-110+220*t/{T}',hue=h='4-8*t/{T}'",
    "scale=w=1426:h=2534,crop=1080:1920:x='(iw-1080)/2-100+200*t/{T}':y='(ih-1920)/2+30*sin(t/3)',hue=h='-3+6*t/{T}'")
rep("x='mod(t*34,1080)-1080':y='mod(t*5,960)-960'","x='mod(t*20,1080)-1080':y='mod(t*12,960)-960'")
rep("x='-mod(t*9,1080)':y='-mod(t*52,960)'","x='-mod(t*3,1080)':y='-mod(t*26,960)'")
rep("d=(3*i+1)%5","d=(2*i+3)%5");rep("d=(i+2)%3","d=(i+1)%3")
rep("color=c=0x2a0a1a","color=c=0x5a1f3c")
s=re.sub(r"        ang=\"mod\(X.*?\n.*?\n",lambda m:'''        ang="sqrt(pow(X-540,2)+pow(Y-960,2))"
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*if(lt("+pp_+",0.5),lt("+ang+",2200*"+pp_+"),gt("+ang+",1100*(2*"+pp_+"-1)))'"
''',s,count=1,flags=re.S)
rep("anoisesrc=color=brown:amplitude=0.5","anoisesrc=color=blue:amplitude=0.5")
rep("highpass=f=60,lowpass=f=380,tremolo=f=0.17:d=0.85,volume=0.30","highpass=f=700,lowpass=f=2600,tremolo=f=0.1:d=0.9,volume=0.05")
K_,R_,PL,CR,GD,RD='#3A1530','#E0506F','#3A1530','#FFF6EE','#F2B34B','#D63B5F'
HEART='M100 170 C20 110 30 40 75 40 C92 40 100 55 100 55 C100 55 108 40 125 40 C170 40 180 110 100 170Z'
S={}
S['heart_hands']=(f'<path d="{HEART}" fill="{RD}" transform="translate(16 -22) scale(.84)"/><path d="M14 112 C24 160 70 186 100 186 C130 186 176 160 186 112 C160 136 130 148 100 148 C70 148 40 136 14 112Z" fill="{PL}"/>'
 f'<path d="M30 100 C34 120 56 134 74 138" stroke="{CR}" stroke-width="5" fill="none" stroke-linecap="round" opacity=".6"/>')
S['earth']=(f'<circle cx="100" cy="100" r="80" fill="#3E8FB0"/><path d="M52 66 C70 50 96 56 98 74 C100 92 80 98 82 116 C84 134 60 130 52 112 C44 96 40 78 52 66Z" fill="#6CBF84"/>'
 f'<path d="M118 52 C142 48 160 70 150 92 C142 108 122 100 114 84 C108 72 108 58 118 52Z M122 126 C140 120 156 134 148 152 C140 166 120 160 116 146 C114 138 116 130 122 126Z" fill="#6CBF84"/>'
 f'<circle cx="100" cy="100" r="80" fill="none" stroke="{PL}" stroke-width="8"/><ellipse cx="78" cy="68" rx="22" ry="10" fill="{CR}" opacity=".35" transform="rotate(-30 78 68)"/>')
def person(x,fill): return f'<circle cx="{x}" cy="86" r="16" fill="{fill}"/><path d="M{x-24} 150 Q{x-24} 106 {x} 106 Q{x+24} 106 {x+24} 150Z" fill="{fill}"/>'
S['trio']=(person(34,PL)+
 f'<g transform="translate(54 0)"><circle cx="50" cy="112" r="26" fill="{GD}"/><path d="M28 98 L30 70 L48 90Z M72 98 L70 70 L52 90Z" fill="{GD}"/><circle cx="41" cy="108" r="4" fill="{PL}"/><circle cx="59" cy="108" r="4" fill="{PL}"/><path d="M46 122 Q50 128 54 122" stroke="{PL}" stroke-width="3" fill="none"/></g>'
 f'<g transform="translate(120 46) scale(.8)"><ellipse cx="28" cy="70" rx="26" ry="18" fill="{RD}"/><circle cx="48" cy="54" r="12" fill="{RD}"/><path d="M58 54 L72 58 L58 62Z" fill="{GD}"/><path d="M6 66 L-8 78 L8 78Z" fill="{RD}"/><circle cx="51" cy="52" r="2.6" fill="{CR}"/></g>'
 f'<path d="M20 170H180" stroke="{PL}" stroke-width="6" stroke-linecap="round" opacity=".5"/>')
S['rays']=(f'<circle cx="100" cy="100" r="46" fill="{GD}"/><g stroke="{GD}" stroke-width="10" stroke-linecap="round"><path d="M100 14V34M100 166V186M14 100H34M166 100H186M38 38L52 52M148 148L162 162M162 38L148 52M52 148L38 162"/></g>'
 f'<g transform="translate(70 66) scale(.3)"><path d="{HEART}" fill="{RD}"/></g>')
S['spark']=f'<path d="M100 14 L116 84 L186 100 L116 116 L100 186 L84 116 L14 100 L84 84Z" fill="{GD}" stroke="{CR}" stroke-width="4" stroke-linejoin="round"/>'
S['heart_c']=f'<path d="{HEART}" fill="{RD}" stroke="{CR}" stroke-width="7" stroke-linejoin="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P_src='''P=[
(0.670,1.385,[["سَلَامُ",0,200],["عَلَيْكُمْ",1,230]],None),
(1.625,2.535,[["إِسْعَى تَكُونُ",0,120],["رَحِيمًا",1,210]],'heart_hands',[('heart_c',860,470,150,0.35,'pop')]),
(2.535,3.62,[["مَعَ أَهْلِ",0,130],["الْأَرْضِ",1,200]],'earth',[('spark',230,500,140,0.3,'pop')]),
(3.88,4.79,[["إِنْسَانٌ،",0,140],["حَيَوَانٌ،",0,140],["طَيْرٌ،",1,170]],'trio'),
(4.79,5.78,[["أَيًّا يَكُنْ؛",1,170]],'rays',[('heart_c',840,520,140,0.4,'pop'),('heart_c',240,470,120,0.55,'pop')]),
(5.78,7.825,[["لِأَنَّ الرَّسُولَ",0,120],["عَلَيْهِ الصَّلَاةُ",0,100],["وَالسَّلَامُ قَالَ:",1,100]],None),
(7.825,8.535,[["«الرَّاحِمُونَ",1,140,1],["يَرْحَمُهُمُ الرَّحْمَنُ،",0,100,1]],None),
(8.535,9.585,[["اِرْحَمُوا مَنْ",0,110,1],["فِي الْأَرْضِ",1,140,1]],None),
(9.585,10.825,[["يَرْحَمْكُمْ مَنْ",0,110,1],["فِي السَّمَاءِ».",1,150,1]],None),
(12.58,13.51,[["وَاللَّهُ",0,150],["الْمُسْتَعَانُ",1,190]],None),
]
END=[["«الرَّاحِمُونَ يَرْحَمُهُمُ الرَّحْمَنُ»",1,64],["رَوَاهُ أَبُو دَاوُدَ (٤٩٤١) وَالتِّرْمِذِيُّ (١٩٢٤)",0,42],["ذِكْرَى",0,56]]
FX=['swish','pop','click','drop','rustle','pop','thud','rustle','gavel','pop','cascade']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P_src,s,count=1,flags=re.S)
s=re.sub(r"AN=\[.*?\]\nANS=",lambda m_:"AN=[(0.67,a0),(1.385,0.68),(1.625,0.87),(5.34,4.45),(8.535,7.74),(9.585,8.82),(10.825,9.80),(12.58,11.33),(13.51,11.97)]\nANS=",s,count=1,flags=re.S)
open('build53.py','w').write(s)
# background
H_,W_i=2304,1296
yy,xx=np.mgrid[0:H_,0:W_i];t=(yy/H_)[...,None]
img=np.array([255,222,200])*(1-t)+np.array([236,140,160])*t
g=np.exp(-(((xx-648)/330.0)**2+((yy-888)/330.0)**2))
img=img+g[...,None]*np.array([30,30,30])
for k,(base,amp,ph,colr) in enumerate([(1700,40,0,(205,100,135)),(1820,46,1.7,(150,60,110)),(1950,52,3.1,(90,32,76))]):
    wv=base+amp*np.sin(xx/130.0+ph)
    m_=(yy>=wv)[...,None]
    img=np.where(m_,np.array(colr),img)
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg45.png')
rng=np.random.default_rng(53)
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
rg=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(7,20))) for _ in range(34)]
def d1(d_,ox,oy):
    for x,y,r in rg: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],outline=(255,246,238,170),width=3)
bl=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(70,140))) for _ in range(6)]
def d2(d_,ox,oy):
    for x,y,r in bl: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(255,246,238,46))
mk('c/dust5.png',d1,0.6);mk('c/dust6.png',d2,28)
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/620.0)**2+((yy2-960)/760.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.62)/0.8,0,1)
a[...,0]=70;a[...,1]=10;a[...,2]=40;a[...,3]=(90*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig5.png')
yy3,xx3=np.mgrid[0:1920,0:1080];tt=(yy3/1920.0)[...,None]
im3=np.array([16,14,50])*(1-tt)+np.array([6,6,24])*tt
gl=np.exp(-(((xx3-540)/480.0)**2+((yy3-960)/520.0)**2))
im3=im3+gl[...,None]*np.array([90,40,90])
Image.fromarray(np.clip(im3,0,255).astype(np.uint8)).convert('RGBA').save('c/ink.png')
print('ok')
