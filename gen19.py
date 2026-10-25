import re
s=open('build18.py').read()
s=s.replace("b50e25d5*.mp3","506dae94*.mp3").replace("bg11.png","bg12.png").replace("d=(i+3)%4","d=(i+1)%4").replace("d=(i+2)%3","d=i%3").replace("sutori.mp4","walidayn.mp4")
s=s.replace("#f2b6c6","#cfe3ff").replace("rgba(255,170,190,.7)","rgba(160,200,255,.7)")
def woman(x,y,sc,c1,c2): return f'<g transform="translate({x} {y}) scale({sc})"><path d="M-22 30 C-22 -2 22 -2 22 30 C22 46 30 58 38 76 L-38 76 C-30 58 -22 46 -22 30Z" fill="{c1}"/><path d="M-36 160 L-30 72 H30 L36 160Z" fill="{c2}"/></g>'
I={}
I['parents']='<circle cx="55" cy="62" r="20" fill="#fff"/><path d="M28 185 L36 92 H74 L82 185Z" fill="#fff"/>'+woman(135,22,.95,'#e9dcff','#cdbcf0')+'<path d="M92 10 H108 M92 60 H108 M95 10 C95 30 105 30 105 35 C105 40 95 40 95 60 M105 10 C105 30 95 30 95 35 C95 40 105 40 105 60" stroke="#FFD21F" stroke-width="5" fill="none" stroke-linecap="round" transform="translate(-4 0)"/>'
I['cloud_no']='<ellipse cx="85" cy="85" rx="55" ry="36" fill="#7f8aa6"/><ellipse cx="130" cy="95" rx="46" ry="32" fill="#6b7692"/><path d="M60 140 L52 170 M95 140 L87 170 M130 140 L122 170" stroke="#9fb3d9" stroke-width="7" stroke-linecap="round"/><path d="M25 25 L175 175" stroke="#ff4d4d" stroke-width="13" stroke-linecap="round"/>'
I['clock']='<circle cx="100" cy="100" r="76" fill="none" stroke="#fff" stroke-width="10"/><path d="M100 100 V52 M100 100 L134 118" stroke="#FFD21F" stroke-width="11" stroke-linecap="round"/><circle cx="100" cy="100" r="9" fill="#fff"/><path d="M100 30 V40 M100 160 V170 M30 100 H40 M160 100 H170" stroke="#fff" stroke-width="7" stroke-linecap="round"/>'
I['house_heart']='<path d="M25 100 L100 35 L175 100Z" fill="#FFD21F"/><rect x="45" y="100" width="110" height="80" fill="#fff"/><path d="M100 160 C65 135 70 112 85 112 C93 112 100 120 100 120 C100 120 107 112 115 112 C130 112 135 135 100 160Z" fill="#ff5c7a"/>'
I['sun_cloud']='<circle cx="120" cy="70" r="40" fill="#FFD21F"/><g stroke="#FFD21F" stroke-width="8" stroke-linecap="round"><path d="M120 12 V22 M170 40 L163 47 M180 80 H170 M78 40 L85 47"/></g><ellipse cx="80" cy="135" rx="55" ry="34" fill="#dfe8f5"/><ellipse cx="125" cy="145" rx="45" ry="30" fill="#cfdcf0"/>'
I['cal9']='<rect x="25" y="30" width="150" height="145" rx="16" fill="#fff"/><rect x="25" y="30" width="150" height="40" rx="16" fill="#FFD21F"/><rect x="60" y="14" width="10" height="28" rx="5" fill="#fff"/><rect x="130" y="14" width="10" height="28" rx="5" fill="#fff"/><text x="100" y="150" font-size="92" text-anchor="middle" fill="#1d3a6b" font-family="FreeSerif" font-weight="bold">٩</text>'
I['baby']='<circle cx="100" cy="55" r="26" fill="#f2d7b0"/><path d="M52 175 C40 110 70 82 100 82 C130 82 160 110 148 175Z" fill="#fff"/><path d="M62 125 H138" stroke="#cfe3ff" stroke-width="6" opacity=".7"/><path d="M100 160 C80 146 84 132 92 132 C97 132 100 137 100 137 C100 137 103 132 108 132 C116 132 120 146 100 160Z" fill="#ff5c7a"/>'
I['briefcase']='<path d="M70 62 V45 Q70 35 80 35 H120 Q130 35 130 45 V62" fill="none" stroke="#fff" stroke-width="9"/><rect x="25" y="62" width="150" height="105" rx="14" fill="#9a6a3a" stroke="#fff" stroke-width="5"/><path d="M25 108 H175" stroke="#fff" stroke-width="5"/><rect x="88" y="98" width="24" height="22" rx="4" fill="#FFD21F"/>'
I['house_light']='<path d="M20 100 L100 30 L180 100Z" fill="#7d8fb8"/><rect x="40" y="100" width="120" height="82" fill="#fff"/><rect x="82" y="118" width="36" height="64" fill="#FFD21F"/><circle cx="100" cy="125" r="62" fill="#FFD21F" opacity=".16"/>'
I['dots']='<circle cx="45" cy="100" r="20" fill="#fff"/><circle cx="100" cy="100" r="20" fill="#FFD21F"/><circle cx="155" cy="100" r="20" fill="#fff" opacity=".6"/>'
I['broken_heart']='<path d="M100 172 C20 112 30 42 75 42 C92 42 100 57 100 57 L88 90 L110 108 L96 135 L100 172Z" fill="#ff5c7a" stroke="#fff" stroke-width="5" stroke-linejoin="round" transform="translate(-8 0) rotate(-4 90 100)"/><path d="M100 57 C100 57 108 42 125 42 C170 42 180 112 100 172 L96 135 L110 108 L88 90Z" fill="#c43a5a" stroke="#fff" stroke-width="5" stroke-linejoin="round" transform="translate(8 0) rotate(4 110 100)"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in I.items())
P='''P=[
(0,2.01,[["أُمُّكَ وَأَبُوكَ مُو دَائِمَيْنِ",0],["لَكَ فِي هَذِهِ الْحَيَاةِ",1]],'parents'),
(2.04,3.38,[["وَمَا قَصْدِي",0],["أَنْ أُنَكِّدَ عَلَيْكَ",1]],'cloud_no'),
(3.41,4.86,[["قَصْدِي أَنَّكَ",0],["تَسْتَغِلَّ وَقْتَكَ",1]],'clock!'),
(4.86,5.91,[["فِي طَاعَتِهِمْ",0],["وَتُحْسِنَ لَهُمْ",1]],'house_heart'),
(6.09,7.26,[["حَتَّى لَوْ",0],["أَسَاءُوا إِلَيْكَ",1]],'sun_cloud!'),
(7.45,10.21,[["تَذْكَرْ أُمَّكَ حَمَلَتْكَ",0],["تِسْعَ شُهُورٍ فِي بَطْنِهَا",1]],'cal9'),
(10.21,12.25,[["وَتَحَمَّلَتِ الْأَلَمَ وَأَنْجَبَتْكَ",0],["وَاهْتَمَّتْ فِيكَ سِنِينَ",1]],'baby!'),
(12.48,14.37,[["وَوَالِدَكَ كَانَ يَشْتَغِلُ",0],["وَيَعْمَلُ كُلَّ يَوْمٍ",1]],'briefcase'),
(14.37,16.42,[["عَلَى شَانْ يُوَفِّرَ لَكُمْ",0],["حَيَاةً طَيِّبَةً",1]],'house_light'),
(16.59,17.45,[["وَبَعْدَ كُلِّ هَذَا",1]],'dots'),
(17.63,19.64,[["تَرُدُّ لَهُمْ هَذَا الْمَعْرُوفَ",0],["بِالْعُقُوقِ؟",1]],'broken_heart!'),
(20.74,21.8,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["بِرُّ الْوَالِدَيْنِ",1],["ذِكْرَى",0]]
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\n",lambda m_:P,s,count=1,flags=re.S)
s=s.replace("\ndef H",icons+"\ndef H",1) if False else s
# insert icons right before P=[
s=s.replace("P=[\n(0,2.01",icons+"P=[\n(0,2.01",1)
# new m
s=re.sub(r"\nm=lambda t: float\(t\)\n","""
def m(t):
    if t<=0.01: return 0.0
    if t<=7.3: v=t-0.03
    elif t<=19.7: v=7.57+(t-7.45)*1.1146
    else: v=22.38+(t-20.74)
    if t>=19.6: return v
    c=[(abs(d0+w0/2-v),d0+w0/2) for d0,w0 in DP_ if abs(d0+w0/2-v)<0.2 and w0>=0.07]
    return min(c)[1]+0.02 if c else v
print([round(m(c[0]),2) for c in P])
""",s,count=1)
open('build19.py','w').write(s)
from PIL import Image
import numpy as np
W,H=1296,2304
y,x=np.mgrid[0:H,0:W]
t=(y/H)[...,None]
a=np.array([11,37,69])[None,None]*(1-t)+np.array([82,36,70])[None,None]*t
g=np.exp(-(((x-W*0.65)/(W*0.5))**2+((y-H*0.3)/(H*0.25))**2))[...,None]
a=a+g*np.array([30,50,90])[None,None]*0.5
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg12.png')
