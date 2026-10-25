import re,numpy as np
from PIL import Image
s=open('build33.py').read()
s=s.replace("111fc33c*.mp3","83f8e90f*.mp3").replace("'fawla.mp4'","'mushahada.mp4'").replace("c/bg25.png","c/bg26.png")
s=s.replace("d=(i+0)%4","d=(i+2)%4").replace("d=(i+0)%3","d=(2*i+1)%3")
s=s.replace("overlay=x=0:y='-450+2400*min(1,max(0,(t-{a_:.3f})/0.5))':eof_action=pass","overlay=x='-750+2000*min(1,max(0,(t-{a_:.3f})/0.45))':y=0:eof_action=pass")
s=s.replace("c/streak2.png","c/streak.png")
def person(x,y,sc,c):
    return f'<g transform="translate({x} {y}) scale({sc})"><circle cx="0" cy="-14" r="8" fill="{c}"/><path d="M-11 12 L-8 -2 Q0 -6 8 -2 L11 12Z" fill="{c}"/></g>'
def crowd(cols,rows,sc,x0,y0,dx,dy):
    cs=['#fff','#d8cbb8','#c9bfe0','#7fd1c7']
    return ''.join(person(x0+c*dx+(dx/2 if r%2 else 0),y0+r*dy,sc,cs[(r+c)%4]) for r in range(rows) for c in range(cols))
S={}
S['phone_post']='<rect x="52" y="14" width="96" height="172" rx="18" fill="#1a1230" stroke="#fff" stroke-width="6"/><rect x="62" y="30" width="76" height="46" rx="6" fill="#c9bfe0"/><path d="M70 50 H130 M70 62 H110" stroke="#2a2150" stroke-width="5" stroke-linecap="round"/><rect x="66" y="132" width="14" height="18" fill="#7fd1c7"/><rect x="88" y="142" width="14" height="8" fill="#7fd1c7"/><rect x="110" y="136" width="14" height="14" fill="#7fd1c7"/><path d="M64 152 H136" stroke="#fff" stroke-width="3"/><circle cx="100" cy="172" r="6" fill="#fff"/>'
S['counter_100']='<rect x="14" y="52" width="172" height="96" rx="20" fill="#3a6fd6" stroke="#fff" stroke-width="6"/><text x="100" y="124" font-size="72" font-weight="bold" fill="#fff" text-anchor="middle" font-family="DejaVu Sans,FreeSerif">100</text><path d="M40 168 H160" stroke="#c9bfe0" stroke-width="6" stroke-linecap="round"/>'
S['crowd_rows']='<g>'+crowd(5,5,0.8,26,40,36,34)+'</g>'
S['crowd_big']='<g>'+crowd(9,8,0.52,14,24,22,22)+'</g>'
S['clip_heart']='<rect x="20" y="40" width="160" height="116" rx="16" fill="#2a2150" stroke="#fff" stroke-width="6"/><path d="M84 70 L130 98 L84 126Z" fill="#fff"/><path d="M160 150 C140 134 138 116 150 114 C156 113 160 117 160 120 C160 117 164 113 170 114 C182 116 180 134 160 150Z" fill="#ff8a8a" stroke="#fff" stroke-width="3"/>'
S['bulb']='<path d="M100 20 C58 20 36 54 48 90 C54 108 70 116 72 134 H128 C130 116 146 108 152 90 C164 54 142 20 100 20Z" fill="#FFD21F" stroke="#fff" stroke-width="6"/><rect x="74" y="140" width="52" height="14" rx="5" fill="#c9bfe0"/><rect x="80" y="158" width="40" height="14" rx="5" fill="#c9bfe0"/><path d="M100 134 V92 M84 76 L100 92 L116 76" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/>'
S['globe_pile']='<circle cx="86" cy="92" r="62" fill="#3a8fd9" stroke="#fff" stroke-width="6"/><path d="M48 70 Q70 46 92 70 Q104 92 84 106 Q60 100 48 70Z M96 108 Q122 102 132 128 Q116 148 96 134Z" fill="#5fbf7a"/><g fill="#FFD21F" stroke="#fff" stroke-width="3"><ellipse cx="156" cy="170" rx="30" ry="9"/><ellipse cx="156" cy="156" rx="30" ry="9"/><ellipse cx="156" cy="142" rx="30" ry="9"/></g>'
S['paper_plane']='<path d="M16 96 L186 24 L142 172 L98 128Z" fill="#fff" stroke="#c9bfe0" stroke-width="5" stroke-linejoin="round"/><path d="M98 128 L186 24 L80 112Z" fill="#c9bfe0"/><path d="M98 128 L96 168 L120 144" fill="#8a9bb8" stroke="#c9bfe0" stroke-width="4" stroke-linejoin="round"/>'
S['hearts_float']='<path d="M100 120 C60 94 58 62 78 58 C90 56 98 64 100 70 C102 64 110 56 122 58 C142 62 140 94 100 120Z" fill="#ff8a8a" stroke="#fff" stroke-width="4"/><path d="M52 84 C34 72 33 56 42 54 C48 53 51 57 52 60 C53 57 56 53 62 54 C71 56 70 72 52 84Z" fill="#ffb0b0" opacity=".8"/><path d="M152 60 C134 48 133 32 142 30 C148 29 151 33 152 36 C153 33 156 29 162 30 C171 32 170 48 152 60Z" fill="#ffb0b0" opacity=".7"/><path d="M60 170 H140" stroke="#c9bfe0" stroke-width="6" stroke-linecap="round" opacity=".6"/>'
S['scroll_seal']='<path d="M40 40 H160 Q176 40 176 56 V150 Q176 168 160 168 H60 Q44 168 44 152 V60" fill="#f4e3b8" stroke="#fff" stroke-width="5"/><path d="M40 40 Q24 40 24 56 Q24 72 40 72 H44" fill="#d8b878" stroke="#fff" stroke-width="4"/><path d="M68 76 H152 M68 100 H152 M68 124 H120" stroke="#8a5a2b" stroke-width="6" stroke-linecap="round"/><circle cx="148" cy="148" r="18" fill="#b83a3a" stroke="#fff" stroke-width="4"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0,1.75,[["أَنْتَ زَعْلَانُ",0],["لِأَنَّ مَنْشُورَكَ الدِّينِيَّ",1]],'phone_post!'),
(1.75,3.38,[["مَا جَابَ إِلَّا",0],["مِئَةَ مُشَاهَدَةٍ،",1]],'counter_100'),
(3.5,5.8,[["وَلَكِنْ لَوْ كَانُوا أَمَامَكَ",0],["هَكَذَا يَكُونُ مَنْظَرُهُمْ،",1]],'crowd_rows!'),
(5.94,7.69,[["فَمَا بَالَكَ بِأَلْفٍ",0],["وَعَشَرَةِ آلَافٍ",1]],'crowd_big'),
(7.69,9.28,[["شَافُوا مَقَاطِعَكَ",0],["وَتَأَثَّرُوا فِيهَا،",1]],'clip_heart!'),
(9.41,11.16,[["وَلَوْ وَاحِدٌ فَقَطْ",0],["اِهْتَدَى بِسَبَبِكَ",1]],'bulb'),
(11.16,14.28,[["فَخَيْرٌ لَكَ مِنَ الدُّنْيَا وَمَا فِيهَا",1],["كَمَا دَلَّتْ عَلَيْهِ الْأَحَادِيثُ،",0]],'globe_pile!'),
(14.43,17.13,[["وَاللَّهُ عَزَّ وَجَلَّ يَقُولُ",0],["عَنِ الَّذِينَ يَنْشُرُونَ الدَّعْوَةَ:",1]],'quran_rest'),
(18.99,21.21,[["﴿وَمَنْ أَحْسَنُ قَوْلًا",1],["مِمَّنْ دَعَا إِلَى اللَّهِ",1]],None),
(21.21,23.51,[["وَعَمِلَ صَالِحًا",1],["وَقَالَ إِنَّنِي مِنَ الْمُسْلِمِينَ﴾",1]],None),
(23.77,27.24,[["فَيَا أَخِي اسْتَمِرَّ بِنَشْرِ الْخَيْرِ",0],["وَلَا تَلْتَفِتْ لِلْمُشَاهَدَاتِ وَالشُّهْرَةِ،",1]],'paper_plane!'),
(27.35,29.175,[["وَلَا يَكُنْ هَمُّكَ",0],["رِضَى النَّاسِ عَنْكَ،",1]],'hearts_float'),
(29.175,30.34,[["وَأَخْلِصِ الْعَمَلَ",0],["لِلَّهِ.",1]],'scroll_seal'),
(30.34,31.33,[],'sun_rise'),
(31.33,32.33,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["﴿وَمَنْ أَحْسَنُ قَوْلًا مِمَّنْ دَعَا إِلَى اللَّهِ وَعَمِلَ صَالِحًا وَقَالَ إِنَّنِي مِنَ الْمُسْلِمِينَ﴾",1],["فصلت: ٣٣  ·  ذِكْرَى",0]]
FX=['tick','pop','rustle','rustle','pop','pop','thud','rustle','swish','swish','swish','pop','rustle','rustle','thud','thud']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,3.38,3.5,5.8,5.94,17.13,18.99,23.51,23.77,27.24,27.35,30.34,31.33,32.33]
    A=[0.09,2.87,3.06,5.26,5.49,16.11,17.53,21.8,22.27,25.5,25.62,28.2,29.94,30.85]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build34.py','w').write(s)
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W];t=yy/H
c0=np.array([12,20,18]);c1=np.array([42,74,44])
img=c0*(1-t[...,None])+c1*t[...,None]
g=np.exp(-(((xx-W*0.5)/(W*0.55))**2+((yy-H*0.18)/(H*0.2))**2))
img=img+g[...,None]*np.array([60,70,20])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg26.png')
