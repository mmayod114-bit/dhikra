import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
s=open('build39.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:60],s.count(a))
    s=s.replace(a,b)
rep("789f2d2e*.mp3","7e9fa694*.mp3");rep("'fursa.mp4'","'sukut.mp4'");rep("c/bg31.png","c/bg32.png")
rep("d=(i+3)%4","d=(2*i+1)%4");rep("d=(3*i+2)%3","d=(i+1)%3")
# disc badge behind icons (new layout)
rep("{ic[ik]}</svg>' if ik else ''","<circle cx=\"100\" cy=\"100\" r=\"97\" fill=\"rgba(255,255,255,.07)\" stroke=\"rgba(255,255,255,.38)\" stroke-width=\"2.5\"/><g transform=\"translate(24,24) scale(.76)\">{ic[ik]}</g></svg>' if ik else ''")
# camera push-in + colour grade
rep("""fc=["[0:v]crop=1080:1920:x='108+60*sin(t/3)':y='192+80*sin(t/4)'[bg]"]""","""fc=[f"[0:v]scale=w='trunc(1296*(1+0.07*t/{T})/2)*2':h='trunc(2304*(1+0.07*t/{T})/2)*2':eval=frame,crop=1080:1920:x='(iw-1080)/2+50*sin(t/3)':y='(ih-1920)/2+70*sin(t/4)',hue=h='-10+22*t/{T}'[bg]"]""")
# longer exit fade
rep("fade=t=out:st={bb-a-0.1:.3f}:d=0.1:alpha=1","fade=t=out:st={bb-a-0.22:.3f}:d=0.22:alpha=1")
# stagger icon + exit motion
rep("""        U=f"min(1,max(0,(t-{a:.3f})/0.45))"; E=f"pow(1-{U},3)\"""","""        a_s=a+(0.09 if kd=='k' else 0.0)
        U=f"min(1,max(0,(t-{a_s:.3f})/0.45))"; E=f"pow(1-{U},3)\"""")
rep("""        if pre: fc[-L+j-0] if False else None""","""        EX=f"90*pow(max(0,(t-{bb-0.26:.3f})/0.26),2)"
        i0=xy.index("y='")+3; xy=xy[:i0]+"("+xy[i0:-1]+")-"+EX+"'\"""".replace('\\"',"'"))
# bloom ring transition (new scene change)
rep('"c/streak5.png"','"c/bloom.png"')
rep("""fc.append(f"[{base+k_-1}:v]format=rgba,setpts=PTS+{a_:.3f}/TB[sk{k_}]")""","""fc.append(f"[{base+k_-1}:v]format=rgba,scale=w='trunc(1300*(0.12+2.3*min(1,t/0.5))/2)*2':h='trunc(1300*(0.12+2.3*min(1,t/0.5))/2)*2':eval=frame,fade=t=out:st=0.22:d=0.3:alpha=1,setpts=PTS+{a_:.3f}/TB[sk{k_}]")""")
rep("""overlay=x='1300-2000*min(1,max(0,(t-{a_:.3f})/0.4))':y='900-1400*min(1,max(0,(t-{a_:.3f})/0.4))':eof_action=pass""","""overlay=x='(W-w)/2':y='(H-h)/2-80':eof_action=pass""")
# parallax dust + drifting ring + vignette inputs
rep("""    last="bg\"""","""    nS=len(tm)-1
    for nm in ('dust1','dust2','ring','vig'): ins+=["-loop","1","-framerate","60","-t",str(T),"-i",f"c/{nm}.png"]
    ins+=["-f","lavfi","-t",str(T),"-i","anoisesrc=color=brown:amplitude=0.5:sample_rate=44100"]
    I1,I2,I3,I4,IA=[base+nS+q for q in range(5)]
    fc.append(f"[{I3}:v]format=rgba[rg]");fc.append(f"[bg][rg]overlay=x='150+70*sin(t/3)':y='360+90*cos(t/4)':eof_action=pass[b1]")
    fc.append(f"[{I2}:v]format=rgba[d2]");fc.append(f"[b1][d2]overlay=x='25*sin(t/2)':y='-mod(t*17,960)':eof_action=pass[b2]")
    fc.append(f"[{I1}:v]format=rgba[d1]");fc.append(f"[b2][d1]overlay=x='-18*sin(t/3)':y='-mod(t*46,960)':eof_action=pass[b3]")
    last="b3\"""".replace('\\"','"'))
rep("""fc.append(f"[{last}][{L+1}:v]overlay[v]")""","""fc.append(f"[{last}][{I4}:v]overlay=x=0:y=0:eof_action=pass[vg]");fc.append(f"[vg][{L+1}:v]overlay[v]")""")
rep("""fc.append("[va]"+"".join(f"[wd{i}]" for i in range(N))+f"amix=inputs={N+1}:normalize=0,alimiter=limit=0.9[a]")""","""fc.append(f"[{IA}:a]lowpass=f=380,volume=0.045,afade=t=in:d=1.2,afade=t=out:st={T-1.8:.2f}:d=1.8[am]")
    fc.append("[va][am]"+"".join(f"[wd{i}]" for i in range(N))+f"amix=inputs={N+2}:normalize=0,alimiter=limit=0.9[a]")""")
P="""P=[
(0,1.37,[["قُلْ خَيْرًا",1],["أَوْ أَصْمِتْ.",0]],'bubble_heart'),
(1.37,4.5,[["لَا تَجْرَحِ النَّاسَ الَّذِينَ حَوْلَكَ",0],["بِحُجَّةِ أَنَّكَ صَرِيحٌ بِزِيَادَةٍ،",1]],'broken_heart'),
(4.66,5.89,[["وَتُخَرِّبُ يَوْمَهُمْ",0],["مِنْ بَابِ",1]],'sun_cloud'),
(5.89,7.13,[["أَنَا صَرِيحٌ،",1],["يَا صَرِيحُ أَنْتَ.",0]],'megaphone'),
(7.13,8.835,[["فَإِذَا أَكْلُ وَالِدَتِكَ",0],["مَا أَعْجَبَكَ،",1]],'house_heart'),
(9.02,10.28,[["قُلْ خَيْرًا",1],["أَوْ أَصْمِتْ.",0]],'bubble_heart'),
(10.46,12.63,[["إِذَا صَاحِبُكَ أَهْدَاكَ هَدِيَّةً",0],["وَمَا أَعْجَبَتْكَ،",1]],'gift_plain'),
(12.79,14.075,[["قُلْ خَيْرًا",1],["أَوْ أَصْمِتْ.",0]],'bubble_heart'),
(14.28,15.655,[["لَا تَكُنْ",0],["فَظًّا غَلِيظًا.",1]],'rock_big'),
(15.655,16.85,[["«مَنْ كَانَ يُؤْمِنُ بِاللَّهِ وَالْيَوْمِ الْآخِرِ",0],["فَلْيَقُلْ خَيْرًا أَوْ لِيَصْمُتْ»",1],["رَوَاهُ الْبُخَارِيُّ (٦٠١٨) وَمُسْلِمٌ (٤٧)",0]],None),
(16.85,18.06,[],'flower_plain'),
(18.06,19.01,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["قُلْ خَيْرًا أَوْ أَصْمِتْ",1],["ذِكْرَى",0]]
FX=['pop','swish','drop','tick','rustle','pop','rustle','pop','thud','click','swish','pop','thud']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,1.37,1.371,4.5,4.66,8.835,9.02,10.28,10.46,12.63,12.79,14.075,14.28,15.655,18.06,19.01]
    A=[0.06,0.74,1.28,3.66,3.84,8.38,8.78,9.69,10.01,11.82,12.15,13.04,13.68,14.64,18.0,18.78]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build40.py','w').write(s)
# assets
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W];t=yy/H
c0=np.array([14,52,60]);c1=np.array([34,30,52])
img=c0*(1-t[...,None])+c1*t[...,None]
g=np.exp(-(((xx-W*0.78)/(W*0.45))**2+((yy-H*0.3)/(H*0.25))**2))
img=img+g[...,None]*np.array([40,120,110])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg32.png')
rng=np.random.default_rng(40)
def dust(n,rmin,rmax,alpha,blur,name):
    im=Image.new('RGBA',(1080,2880),(0,0,0,0))
    for k in range(3):
        lay=Image.new('RGBA',(1080,960),(0,0,0,0));d=ImageDraw.Draw(lay)
        for _ in range(n):
            x,y=rng.integers(0,1080),rng.integers(0,960);r=int(rng.integers(rmin,rmax))
            d.ellipse([x-r,y-r,x+r,y+r],fill=(255,244,214,alpha))
        lay=lay.filter(ImageFilter.GaussianBlur(blur))
        im.paste(lay,(0,960*k))
    im.save(name)
dust(16,3,8,120,1.2,'c/dust1.png');dust(7,28,70,26,14,'c/dust2.png')
ring=Image.new('RGBA',(760,760),(0,0,0,0));ImageDraw.Draw(ring).ellipse([20,20,740,740],outline=(255,244,214,46),width=6)
ring.filter(ImageFilter.GaussianBlur(2)).save('c/ring.png')
bl=Image.new('RGBA',(1300,1300),(0,0,0,0));ImageDraw.Draw(bl).ellipse([40,40,1260,1260],outline=(255,240,205,150),width=26)
bl.filter(ImageFilter.GaussianBlur(10)).save('c/bloom.png')
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/540)**2+((yy2-960)/960)**2)
a=np.clip((r-0.55)/0.75,0,1)**1.6*0.55
v=np.zeros((1920,1080,4),np.uint8);v[...,3]=(a*255).astype(np.uint8)
Image.fromarray(v,'RGBA').save('c/vig.png')
