import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
s=open('build41.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("54ab48c2*.mp3","1c3b3c78*.mp3");rep("'jawwal.mp4'","'like.mp4'");rep("c/bg33.png","c/bg34.png")
# layout: icon on top in a circle, text below
rep("width:470px;height:470px;border-radius:100px;border:3px solid rgba(255,255,255,.38)","width:440px;height:440px;border-radius:50%;border:4px solid rgba(190,225,255,.5)")
rep("box-shadow:0 0 70px rgba(255,170,110,.28)","box-shadow:0 0 80px rgba(110,190,255,.30)")
rep("margin-top:90px","margin-bottom:80px")
rep("{430 if ik else 0}px","{250 if ik else 0}px")
rep("{txt+ico}","{ico+txt}")
rep('width="340" height="340" style="filter:drop-shadow(0 0 16px rgba(255,205,150,.65))"','width="300" height="300" style="filter:drop-shadow(0 0 18px rgba(150,215,255,.6))"')
# camera push-in, other grade
rep("(1.09-0.07*t/{T})/2)*2':h='trunc(2304*(1.09-0.07*t/{T})","(1.02+0.07*t/{T})/2)*2':h='trunc(2304*(1.02+0.07*t/{T})")
rep("hue=h='14-26*t/{T}'","hue=h='-20+34*t/{T}'")
rep("y='-960+mod(t*14,960)'","y='-mod(t*22,960)'");rep("y='-960+mod(t*38,960)'","y='-mod(t*60,960)'")
rep("d=(2*i+3)%5","d=(i+4)%5");rep("d=(i+2)%3","d=(2*i+1)%3")
# horizontal shutters
rep("c/curtL.png","c/shutT.png");rep("c/curtR.png","c/shutB.png")
rep("overlay=x='-540*{op}':y=0:","overlay=x=0:y='-960*{op}':")
rep("overlay=x='1080-540*(1-{op})':y=0:","overlay=x=0:y='1920-960*(1-{op})':")
rep("highpass=f=1400,lowpass=f=5200,tremolo=f=0.35:d=0.5,volume=0.03","highpass=f=500,lowpass=f=2200,tremolo=f=0.12:d=0.7,volume=0.035")
# icons: solid duotone
W_='fill="#eaf6ff"';Yl='fill="#FFD21F"';D='fill="#14233f"'
S={}
S['thumb']=f'<rect x="28" y="88" width="30" height="82" rx="8" {W_}/><path d="M68 90L96 30Q122 28 118 58L112 82H160Q180 82 175 104L163 154Q158 172 140 172H68Z" {Yl}/>'
S['chat_bubble']=f'<path d="M30 36H170Q184 36 184 50V120Q184 134 170 134H112L70 172V134H30Q16 134 16 120V50Q16 36 30 36Z" {W_}/><circle cx="62" cy="86" r="11" {Yl}/><circle cx="100" cy="86" r="11" {Yl}/><circle cx="138" cy="86" r="11" {Yl}/>'
S['tap_ring']=f'<circle cx="100" cy="100" r="82" fill="none" stroke="#eaf6ff" stroke-width="6" opacity=".45"/><circle cx="100" cy="100" r="54" fill="none" stroke="#eaf6ff" stroke-width="8" opacity=".8"/><circle cx="100" cy="100" r="24" {Yl}/>'
S['bars_up']=f'<rect x="22" y="124" width="30" height="50" rx="6" {W_}/><rect x="62" y="98" width="30" height="76" rx="6" {W_}/><rect x="102" y="66" width="30" height="108" rx="6" {W_}/><rect x="142" y="28" width="30" height="146" rx="6" {Yl}/>'
S['half_circle']=f'<path d="M100 20A80 80 0 0 0 100 180Z" {W_}/><path d="M100 20A80 80 0 0 1 100 180Z" {Yl}/><circle cx="100" cy="100" r="80" fill="none" stroke="#eaf6ff" stroke-width="5"/>'
S['clock']=f'<circle cx="100" cy="100" r="80" {W_}/><path d="M100 48V102L136 122" fill="none" stroke="#14233f" stroke-width="12" stroke-linecap="round"/><circle cx="100" cy="102" r="9" {Yl}/>'
S['gift']=f'<rect x="28" y="78" width="144" height="94" rx="10" {W_}/><rect x="20" y="56" width="160" height="34" rx="10" {W_}/><rect x="88" y="56" width="24" height="116" {Yl}/><path d="M100 56Q70 18 52 36Q42 56 100 56Q158 56 148 36Q130 18 100 56Z" {Yl}/>'
S['ripple']=f'<circle cx="100" cy="100" r="22" {Yl}/><path d="M56 100A44 44 0 0 1 100 56M144 100A44 44 0 0 1 100 144" fill="none" stroke="#eaf6ff" stroke-width="9" stroke-linecap="round"/><path d="M30 100A70 70 0 0 1 100 30M170 100A70 70 0 0 1 100 170" fill="none" stroke="#eaf6ff" stroke-width="8" stroke-linecap="round" opacity=".6"/>'
S['stack']=f'<rect x="40" y="132" width="120" height="36" rx="10" {W_} opacity=".6"/><rect x="40" y="90" width="120" height="36" rx="10" {W_} opacity=".85"/><rect x="40" y="48" width="120" height="36" rx="10" {Yl}/><path d="M100 14V40M88 26L100 12L112 26" fill="none" stroke="#eaf6ff" stroke-width="7" stroke-linecap="round"/>'
S['warn_circle']=f'<circle cx="100" cy="100" r="82" {Yl}/><rect x="91" y="48" width="18" height="62" rx="9" {D}/><circle cx="100" cy="138" r="11" {D}/>'
S['cloud']=f'<path d="M54 150Q18 150 22 118Q26 92 56 94Q60 56 100 56Q138 56 146 90Q184 88 180 124Q178 150 148 150Z" {W_}/><path d="M40 168H130M64 184H160" stroke="#FFD21F" stroke-width="8" stroke-linecap="round" opacity=".8"/>'
S['gate']=f'<path d="M30 180V92Q30 22 100 22Q170 22 170 92V180Z" {W_}/><path d="M64 180V98Q64 62 100 62Q136 62 136 98V180Z" {D}/><rect x="94" y="120" width="12" height="60" {Yl}/>'
S['bag']=f'<path d="M72 34Q100 12 128 34L120 54H80Z" {W_}/><path d="M80 54Q16 96 34 148Q44 184 100 184Q156 184 166 148Q184 96 120 54Z" {W_}/><rect x="72" y="104" width="56" height="40" rx="8" {Yl}/><path d="M100 112V136M90 122H110" stroke="#14233f" stroke-width="7" stroke-linecap="round"/>'
S['shield']=f'<path d="M100 18L172 44V102Q172 152 100 184Q28 152 28 102V44Z" {W_}/><path d="M66 100L92 126L138 76" fill="none" stroke="#FFD21F" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>'
S['pulse']=f'<circle cx="100" cy="100" r="86" fill="none" stroke="#eaf6ff" stroke-width="5" opacity=".4"/><circle cx="100" cy="100" r="60" fill="none" stroke="#eaf6ff" stroke-width="8" opacity=".75"/><circle cx="100" cy="100" r="32" {Yl}/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0.08,0.75,[["سَلَامٌ عَلَيْكُمْ",1]],'chat_bubble'),
(1.07,1.27,[["اَللَّايِك",1]],'thumb'),
(1.52,3.0,[["تَخَيَّلْ بِسَبَبِ لَايِكٍ",0],["مَقْطَعٌ يَطْلَعُ",1]],'tap_ring'),
(3.0,4.87,[["إِكْسَبْلُورٌ",1],["وَيُوصِلُ لِآلَافٍ مِنَ النَّاسِ",0]],'bars_up'),
(5.1,6.4,[["هَذَا الشَّيْءُ",0],["جَيِّدٌ وَمُخِيفٌ",1]],'half_circle'),
(6.4,7.13,[["بِنَفْسِ الْوَقْتِ",1]],'clock'),
(7.27,9.11,[["إِذَا سَوَّيْتَ لَايِكَ",0],["لِمَقْطَعٍ فِيهِ أَجْرٌ",1]],'gift'),
(9.11,10.6,[["وَيَكُونَ سَبَبًا فِي أَنَّهُ",0],["يَنْتَشِرُ",1]],'ripple'),
(10.6,12.55,[["فَتَخَيَّلْ كَمِّيَّةَ الْأَجْرِ",0],["الَّتِي رَحْ تَجِيكَ",1]],'stack'),
(12.79,13.97,[["لَكِنْ تَخَيَّلْ",0],["مَقْطَعٌ فِيهِ",1]],'warn_circle'),
(13.97,15.22,[["مُوسِيقَى أَوْ مُتَبَرِّجَةٌ",1]],None),
(15.22,17.38,[["وَسَوَّيْتَ لَايِكَ وَلَا",0],["اهْتَمَمْتَ لِأَثَرِ اللَّايِكِ",1]],'cloud'),
(17.58,18.63,[["فَتَأْتِي يَوْمَ الْقِيَامَةِ",1]],'gate'),
(18.63,20.69,[["وَتَشُوفُ أَنَّكَ شَايِلٌ",0],["ذُنُوبَ نَاسٍ ثَانِيِينَ",1]],'bag'),
(20.69,21.52,[["بِسَبَبِ لَايِكَ",1]],'thumb'),
(22.21,23.95,[["فَنَصِيحَةٌ",0],["لَا تَسْتَهِنْ بِاللَّايِكِ",1]],'shield'),
(23.95,25.29,[],'pulse'),
(25.29,26.24,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["لَا تَسْتَهِنْ بِاللَّايِكِ",1],["ذِكْرَى",0]]
FX=['pop','click','tick','swish','rustle','thud','pop','tick','drop','rustle','thud','pop','swish','thud','click','pop','tick','thud','pop']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0.08,0.75,1.07,7.13,7.27,12.55,12.79,17.38,17.58,21.52,22.21,23.95,25.29,26.24]
    A=[0.2,0.51,1.16,5.95,6.44,11.56,11.76,17.6,17.8,20.84,21.64,23.33,24.89,25.49]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build42.py','w').write(s)
H,Wd=2304,1296
yy,xx=np.mgrid[0:H,0:Wd];t=yy/H
img=np.array([34,70,104])*(1-t[...,None])+np.array([8,12,28])*t[...,None]
g=np.exp(-(((xx-Wd*0.85)/(Wd*0.45))**2+((yy-H*0.1)/(H*0.2))**2))
img=img+g[...,None]*np.array([200,150,80])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg34.png')
rng=np.random.default_rng(42)
def tile(name,n,rmin,rmax,alpha,blur):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d=ImageDraw.Draw(lay)
    for _ in range(n):
        x,y=rng.integers(0,1080),rng.integers(0,960);r=int(rng.integers(rmin,rmax))
        d.ellipse([x-r,y-r,x+r,y+r],fill=(200,230,255,alpha))
    lay=lay.filter(ImageFilter.GaussianBlur(blur));im=Image.new('RGBA',(1080,2880),(0,0,0,0))
    for k in range(3): im.paste(lay,(0,960*k))
    im.save(name)
tile('c/dust1.png',34,2,5,150,0.8);tile('c/dust2.png',6,40,90,26,14)
def shut(name,top):
    a=np.zeros((960,1080,4),np.uint8);ys=np.arange(960)
    edge=np.clip((960-ys)/110.0,0,1) if top else np.clip(ys/110.0,0,1)
    a[...,0]=10;a[...,1]=16;a[...,2]=34;a[...,3]=(0.7*edge*255).astype(np.uint8)[:,None]
    ln=slice(957,960) if top else slice(0,3)
    a[ln,:,0]=255;a[ln,:,1]=210;a[ln,:,2]=90;a[ln,:,3]=170
    Image.fromarray(a,'RGBA').save(name)
shut('c/shutT.png',True);shut('c/shutB.png',False)
