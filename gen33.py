import re,numpy as np
from PIL import Image
s=open('build32.py').read()
s=s.replace("39527d7a*.mp3","111fc33c*.mp3").replace("'shaykh.mp4'","'fawla.mp4'").replace("c/bg24.png","c/bg25.png")
s=s.replace("d=(i+3)%4","d=(i+0)%4").replace("d=(i+2)%3","d=(i+0)%3")
s=s.replace("overlay=x='1250-1950*min(1,max(0,(t-{a_:.3f})/0.45))':y=0:eof_action=pass","overlay=x=0:y='-450+2400*min(1,max(0,(t-{a_:.3f})/0.5))':eof_action=pass")
s=s.replace("c/streak.png","c/streak2.png")
BER='<path d="M100 178 C52 150 26 104 38 76 C50 50 84 56 100 66 C116 56 150 50 162 76 C174 104 148 150 100 178Z" fill="{c}" stroke="#fff" stroke-width="5" stroke-linejoin="round"/>'
SEEDS=lambda c:''.join(f'<ellipse cx="{x}" cy="{y}" rx="3.2" ry="5" fill="{c}"/>' for x,y in [(70,96),(100,92),(130,96),(60,122),(86,120),(114,120),(140,122),(78,148),(100,146),(122,148),(100,166)])
LEAF='<path d="M100 66 Q80 34 62 46 Q82 56 100 66Z M100 66 Q120 34 138 46 Q118 56 100 66Z M100 66 Q92 40 100 22 Q108 40 100 66Z" fill="#5fbf7a" stroke="#fff" stroke-width="3"/>'
S={}
S['signpost']='<rect x="92" y="20" width="16" height="168" rx="4" fill="#c9965a"/><path d="M104 36 H170 L186 54 L170 72 H104Z" fill="#FFD21F" stroke="#fff" stroke-width="4" stroke-linejoin="round"/><path d="M96 90 H30 L14 108 L30 126 H96Z" fill="#7fd1c7" stroke="#fff" stroke-width="4" stroke-linejoin="round"/>'
S['rolled_mat']='<rect x="26" y="70" width="148" height="64" rx="32" fill="#3a8f86" stroke="#fff" stroke-width="5"/><ellipse cx="46" cy="102" rx="22" ry="32" fill="#2a6f68" stroke="#fff" stroke-width="4"/><ellipse cx="46" cy="102" rx="8" ry="14" fill="#f4e3b8"/><path d="M80 78 V126 M110 78 V126 M140 78 V126" stroke="#f4e3b8" stroke-width="4" opacity=".6"/><path d="M60 152 Q100 172 150 152" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".5"/>'
S['bubble_heart']='<path d="M24 28 H176 Q188 28 188 40 V122 Q188 134 176 134 H112 L74 176 V134 H24 Q12 134 12 122 V40 Q12 28 24 28Z" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><path d="M100 118 C58 90 56 56 78 50 C90 48 98 56 100 62 C102 56 110 48 122 50 C144 56 142 90 100 118Z" fill="#ff8a8a" stroke="#fff" stroke-width="4"/>'
S['closed_door']='<rect x="46" y="14" width="108" height="172" rx="8" fill="#8a5a2b" stroke="#fff" stroke-width="6"/><rect x="62" y="34" width="76" height="52" rx="4" fill="#6f4520"/><rect x="62" y="102" width="76" height="68" rx="4" fill="#6f4520"/><circle cx="132" cy="100" r="8" fill="#FFD21F"/>'
S['bench']='<rect x="16" y="86" width="168" height="24" rx="8" fill="#c9965a" stroke="#fff" stroke-width="5"/><rect x="16" y="56" width="168" height="18" rx="8" fill="#d8b07a" stroke="#fff" stroke-width="5"/><path d="M40 110 V170 M160 110 V170 M40 60 V86 M160 60 V86" stroke="#fff" stroke-width="9" stroke-linecap="round"/>'
S['rock_big']='<path d="M20 170 L44 80 L84 40 L132 52 L172 100 L184 170Z" fill="#6b7a8f" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M84 40 L92 100 L44 80 M92 100 L132 52 M92 100 L120 170" fill="none" stroke="#fff" stroke-width="3" opacity=".5"/>'
S['two_strawberries']='<g transform="translate(-34 -4) scale(.78)">'+BER.format(c='#e0314b')+SEEDS('#ffe9a8')+LEAF+'</g><g transform="translate(78 14) scale(.78)">'+BER.format(c='#6b4a3a')+SEEDS('#b8a58a')+LEAF.replace('#5fbf7a','#8a8a4a')+'<circle cx="86" cy="110" r="14" fill="#3a2a22"/><circle cx="124" cy="142" r="10" fill="#3a2a22"/></g>'
S['stopwatch']='<circle cx="100" cy="112" r="68" fill="#fff" stroke="#c9bfe0" stroke-width="8"/><rect x="84" y="20" width="32" height="16" rx="4" fill="#c9bfe0"/><path d="M100 112 V68 M100 112 L128 128" stroke="#2a2150" stroke-width="8" stroke-linecap="round"/><path d="M100 56 A56 56 0 0 1 156 112" fill="none" stroke="#7fd1c7" stroke-width="8" stroke-linecap="round"/>'
S['hourglass']='<path d="M50 20 H150 M50 184 H150" stroke="#c9965a" stroke-width="12" stroke-linecap="round"/><path d="M58 24 H142 Q142 84 100 102 Q58 84 58 24Z M58 180 H142 Q142 120 100 102 Q58 120 58 180Z" fill="#fff" stroke="#fff" stroke-width="4" opacity=".3"/><path d="M70 40 H130 Q124 70 100 84 Q76 70 70 40Z" fill="#FFD21F"/><path d="M84 176 Q100 140 116 176Z" fill="#FFD21F"/><path d="M100 90 V150" stroke="#FFD21F" stroke-width="4"/>'
S['strawberry_bad']='<g transform="translate(0 0)">'+BER.format(c='#a8404a')+SEEDS('#ffe9a8')+LEAF.replace('#5fbf7a','#8a8a4a')+'<path d="M60 110 Q90 100 100 130 Q80 156 56 138Z" fill="#4a3228" opacity=".9"/><circle cx="132" cy="124" r="14" fill="#4a3228"/><circle cx="120" cy="156" r="9" fill="#4a3228"/></g>'
S['basket_fresh']='<path d="M30 92 H170 L152 176 H48Z" fill="#c9965a" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><path d="M52 104 L62 168 M84 104 L88 170 M116 104 L112 170 M148 104 L138 168 M40 126 H160 M44 150 H156" stroke="#8a5a2b" stroke-width="4" opacity=".7"/><g transform="translate(24 8) scale(.42)">'+BER.format(c='#e0314b')+SEEDS('#ffe9a8')+LEAF+'</g><g transform="translate(70 -4) scale(.42)">'+BER.format(c='#e0314b')+SEEDS('#ffe9a8')+LEAF+'</g><g transform="translate(110 14) scale(.42)">'+BER.format(c='#e0314b')+SEEDS('#ffe9a8')+LEAF+'</g>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0,0.73,[["اُتْرُكْ أَصْحَابَكَ،",1]],'signpost'),
(0.86,2.87,[["إِذَا عِنْدَكَ أَصْحَابٌ",0],["مَا يُصَلُّوا سَيِّئِينَ",1]],'rolled_mat!'),
(3.02,3.49,[["انْصَحْهُمْ،",1]],'bubble_heart'),
(3.66,4.88,[["وَإِذَا مَا اسْتَجَابُوا لَكَ",1]],'closed_door'),
(5.13,7.31,[["اتْرُكْهُمْ وَلَا تَسْتَمِرَّ",0],["بِمُجَالَسَتِهِمْ",1]],'bench!'),
(7.49,8.52,[["وَتَقُولَ:",0],["«أَنَا مَا أَتَأَثَّرُ»،",1]],'rock_big'),
(8.73,11.41,[["لَوْ وَضَعْتَ فَرَاوَلَةً صَالِحَةً",0],["مَعَ فَرَاوَلَةٍ فَاسِدَةٍ،",1]],'two_strawberries!'),
(11.59,13.78,[["فِي أَوَّلِ فَتْرَةٍ",0],["مَا رَحْ يَصِيرُ فِي تَغَيُّرٍ،",1]],'stopwatch'),
(13.98,15.35,[["وَلَكِنْ مَعَ",0],["مُرُورِ الزَّمَنِ",1]],'hourglass!'),
(15.7,17.15,[["رَحْ تَخْرَبُ",1],["هَذِهِ الْفَرَاوَلَةُ،",0]],'strawberry_bad'),
(17.34,18.25,[["وَكَذَلِكَ أَنْتَ.",1]],None),
(18.25,19.14,[],'basket_fresh'),
(19.14,20.08,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["وَكَذَلِكَ أَنْتَ",1],["ذِكْرَى",0]]
FX=['swish','pop','pop','click','thud','thud','pop','tick','tick','rustle','thud','rustle','thud','thud']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,0.73,0.86,3.49,3.66,17.15,17.34,18.25,19.14,20.08]
    A=[0.07,1.08,1.23,3.84,4.01,17.85,18.7,19.53,22.32,22.95]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build33.py','w').write(s)
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W];t=yy/H
c0=np.array([12,16,48]);c1=np.array([74,40,86])
img=c0*(1-t[...,None])+c1*t[...,None]
g=np.exp(-(((xx-W*0.5)/(W*0.6))**2+((yy-H*0.85)/(H*0.22))**2))
img=img+g[...,None]*np.array([90,36,40])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg25.png')
