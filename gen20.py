import re
s=open('build19.py').read()
s=s.replace("506dae94*.mp3","bf37750f*.mp3").replace("bg12.png","bg13.png").replace("d=(i+1)%4","d=(i+2)%4").replace("d=i%3","d=(i+1)%3").replace("walidayn.mp4","hijab.mp4")
s=s.replace("#cfe3ff\"","#c9f0e0\"") if False else s
I={}
I['phone_photo']='<rect x="55" y="12" width="90" height="176" rx="16" fill="#241a3a" stroke="#fff" stroke-width="7"/><rect x="68" y="34" width="64" height="86" rx="8" fill="#5b4a7a"/><circle cx="100" cy="64" r="14" fill="#9a8fb8"/><path d="M76 118 Q100 80 124 118Z" fill="#9a8fb8"/><circle cx="100" cy="156" r="9" fill="none" stroke="#FFD21F" stroke-width="5"/>'
I['photos_share']='<rect x="22" y="60" width="86" height="100" rx="8" fill="#5b4a7a" stroke="#fff" stroke-width="5" transform="rotate(-8 65 110)"/><rect x="48" y="48" width="86" height="100" rx="8" fill="#7a68a0" stroke="#fff" stroke-width="5"/><circle cx="91" cy="82" r="12" fill="#c9bfe0"/><path d="M68 140 Q91 104 114 140Z" fill="#c9bfe0"/><path d="M130 100 H185" stroke="#FFD21F" stroke-width="11" stroke-linecap="round"/><path d="M172 80 L196 100 L172 120Z" fill="#FFD21F"/>'
I['black_book']='<rect x="42" y="20" width="116" height="160" rx="10" fill="#2a1f3a" stroke="#fff" stroke-width="6"/><rect x="42" y="20" width="22" height="160" rx="8" fill="#ff4d4d"/><path d="M82 60 H140 M82 85 H140 M82 110 H120" stroke="#9a8fb8" stroke-width="7" stroke-linecap="round"/>'
I['spread']='<g fill="none" stroke="#ff7a7a"><circle cx="100" cy="100" r="22" stroke-width="10"/><circle cx="100" cy="100" r="50" stroke-width="8" opacity=".75"/><circle cx="100" cy="100" r="78" stroke-width="6" opacity=".5"/></g><circle cx="100" cy="100" r="10" fill="#fff"/><g fill="#ff7a7a"><circle cx="30" cy="40" r="8"/><circle cx="170" cy="45" r="8"/><circle cx="165" cy="165" r="8"/><circle cx="35" cy="160" r="8"/></g>'
I['men_cloud']='<ellipse cx="100" cy="40" rx="75" ry="28" fill="#5b4a66"/><ellipse cx="70" cy="48" rx="45" ry="24" fill="#4a3a58"/><g fill="#fff"><circle cx="45" cy="105" r="14"/><path d="M30 185 L35 124 H55 L60 185Z"/><circle cx="100" cy="100" r="15"/><path d="M84 185 L89 120 H111 L116 185Z"/><circle cx="155" cy="105" r="14"/><path d="M140 185 L145 124 H165 L170 185Z"/></g><path d="M60 62 V82 M100 66 V80 M140 62 V82" stroke="#ff7a7a" stroke-width="6" stroke-linecap="round"/>'
I['quran_crescent']='<path d="M20 120 H95 V185 H20Z M105 120 H180 V185 H105Z" fill="#fff"/><path d="M34 142 H80 M34 160 H80 M120 142 H166 M120 160 H166" stroke="#2a6a5a" stroke-width="5"/><path d="M118 10 A40 40 0 1 0 140 78 A32 32 0 1 1 118 10Z" fill="#FFD21F" transform="translate(-14 4) scale(.9)"/>'
I['megaphone']='<path d="M30 80 H70 L140 40 V160 L70 120 H30Z" fill="#fff"/><rect x="40" y="120" width="26" height="46" rx="8" fill="#FFD21F"/><g stroke="#ff7a7a" stroke-width="9" stroke-linecap="round"><path d="M158 70 Q176 100 158 130 M172 52 Q202 100 172 148"/></g>'
I['mosque']='<path d="M30 185 V120 H170 V185Z" fill="#fff"/><path d="M50 120 A50 50 0 0 1 150 120Z" fill="#e4dcf5"/><rect x="95" y="52" width="10" height="14" fill="#FFD21F"/><path d="M96 40 A12 12 0 1 0 108 56 A9 9 0 1 1 96 40Z" fill="#FFD21F"/><rect x="14" y="70" width="18" height="115" fill="#fff"/><rect x="168" y="70" width="18" height="115" fill="#fff"/><path d="M14 70 L23 48 L32 70Z M168 70 L177 48 L186 70Z" fill="#FFD21F"/><path d="M82 185 V150 A18 18 0 0 1 118 150 V185Z" fill="#5b4a7a"/>'
I['flames']='<path d="M100 14 C128 62 168 86 160 138 C152 178 48 178 40 138 C32 98 76 80 100 14Z" fill="#ff5c2a"/><path d="M100 70 C122 104 138 118 132 146 C126 170 74 170 68 146 C62 120 88 108 100 70Z" fill="#ff9a3c"/><path d="M100 118 C110 134 116 140 112 152 C108 162 92 162 88 152 C84 140 94 134 100 118Z" fill="#FFD21F"/>'
I['globe_arc']='<circle cx="100" cy="95" r="62" fill="#3a8fd9" stroke="#fff" stroke-width="6"/><path d="M60 70 Q85 50 100 75 Q115 100 90 118 Q70 108 60 70Z M115 60 Q145 70 140 100 Q125 90 115 60Z" fill="#3fbf7f"/><path d="M12 178 H170" stroke="#FFD21F" stroke-width="9" stroke-linecap="round" stroke-dasharray="4 16"/><path d="M168 160 L196 178 L168 196Z" fill="#FFD21F"/>'
I['phone_veil']='<rect x="55" y="12" width="90" height="176" rx="16" fill="#241a3a" stroke="#fff" stroke-width="7"/><path d="M78 100 C78 66 122 66 122 100 C122 116 130 128 138 146 L62 146 C70 128 78 116 78 100Z" fill="#e4dcf5"/><circle cx="100" cy="170" r="8" fill="none" stroke="#FFD21F" stroke-width="5"/><text x="168" y="60" font-size="64" fill="#FFD21F" font-family="FreeSerif" font-weight="bold" text-anchor="middle">؟</text>'
I['stop8']='<path d="M70 15 H130 L185 70 V130 L130 185 H70 L15 130 V70Z" fill="#d1243a" stroke="#fff" stroke-width="7" stroke-linejoin="round"/><path d="M55 100 H145" stroke="#fff" stroke-width="18" stroke-linecap="round"/>'
I['veil_shield']='<path d="M100 14 L172 40 V100 C172 142 138 168 100 186 C62 168 28 142 28 100 V40Z" fill="#3a6a7a" stroke="#fff" stroke-width="6"/><path d="M100 30 C118 60 118 120 100 170 C82 120 82 60 100 30Z" fill="#c9bfe0" opacity=".85"/><path d="M60 70 C80 90 80 130 64 150 M140 70 C120 90 120 130 136 150" stroke="#e4dcf5" stroke-width="6" fill="none" stroke-linecap="round" opacity=".7"/>'
I['curtain']='<path d="M20 28 H180" stroke="#FFD21F" stroke-width="10" stroke-linecap="round"/><path d="M26 34 C46 80 46 140 24 182 H94 C80 130 80 80 94 34Z" fill="#8a6ab0"/><path d="M174 34 C154 80 154 140 176 182 H106 C120 130 120 80 106 34Z" fill="#7a5aa0"/><path d="M60 40 C66 90 62 140 58 180 M140 40 C134 90 138 140 142 180" stroke="#b79ae0" stroke-width="4" fill="none" opacity=".6"/>'
I['camera']='<path d="M70 52 L82 32 H118 L130 52Z" fill="#fff"/><rect x="22" y="52" width="156" height="110" rx="18" fill="#fff"/><circle cx="100" cy="108" r="38" fill="#241a3a"/><circle cx="100" cy="108" r="24" fill="#5b4a7a"/><circle cx="92" cy="100" r="7" fill="#c9bfe0"/><circle cx="152" cy="74" r="7" fill="#FFD21F"/>'
I['grid_x']='<g fill="#5b4a7a" stroke="#fff" stroke-width="4"><rect x="20" y="20" width="76" height="76" rx="8"/><rect x="104" y="20" width="76" height="76" rx="8"/><rect x="20" y="104" width="76" height="76" rx="8"/><rect x="104" y="104" width="76" height="76" rx="8"/></g><path d="M25 175 L175 25" stroke="#ff4d4d" stroke-width="14" stroke-linecap="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in I.items())
P='''P=[
(0,1.62,[["لَمَّا تَضَعِي",0],["صُورَةَ مُتَبَرِّجَةٍ",1]],'phone_photo'),
(1.62,3.11,[["أَوْ تَنْشُرِي",0],["صُورًا مُتَبَرِّجَاتٍ",1]],'photos_share!'),
(3.36,5.51,[["أَعْلَمِي أَنَّ فِعْلَكِ",0],["مِنْ كَبَائِرِ الذُّنُوبِ",1]],'black_book'),
(5.74,7.41,[["وَسَبَبٌ فِي",0],["انْتِشَارِ الْفَاحِشَةِ",1]],'spread!'),
(7.41,8.68,[["وَفِتْنَةِ شَبَابِ",0],["الْمُسْلِمِينَ",1]],'men_cloud'),
(8.89,10.05,[["وَاللَّهُ عَزَّ وَجَلَّ",0],["قَالَ:",1]],'quran_crescent'),
(10.51,12.19,[["«إِنَّ الَّذِينَ يُحِبُّونَ",0],["أَنْ تَشِيعَ",1]],'megaphone'),
(12.19,13.62,[["الْفَاحِشَةُ فِي",0],["الَّذِينَ آمَنُوا",1]],'mosque!'),
(13.62,14.65,[["لَهُمْ",0],["عَذَابٌ أَلِيمٌ",1]],'flames'),
(14.65,16.03,[["فِي الدُّنْيَا",0],["وَالْآخِرَةِ»",1]],'globe_arc'),
(16.35,18.52,[["طَيِّبْ عَادِي أَحُطُّ صُورَتِي",0],["وَأَنَا بِالْحِجَابِ؟",1]],'phone_veil'),
(18.73,19.0,[["لَا",1]],'stop8'),
(19.22,20.57,[["الْحِجَابُ",1],["الْغَرَضُ الْأَسَاسِيُّ",0]],'veil_shield'),
(20.57,22.5,[["مِنْهُ هُوَ أَنْ يَحْجُبَكَ",0],["عَنْ أَعْيُنِ النَّاسِ",1]],'curtain'),
(22.62,24.03,[["مَوُ أَنَّكِ تَتَصَوَّرِي",0],["وَتُنْزِلِي",1]],'camera'),
(24.03,25.54,[["هَذِهِ الصُّوَرَ",0],["أَمَامَ الرِّجَالِ",1]],'grid_x!'),
(26.54,27.5,[["وَاللَّهْ الْمُسْتَعَانْ",1]],None),
]
END=[["الْحَيَاءُ مِنَ الْإِيمَانِ",1],["ذِكْرَى",0]]
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,5.51,5.74,8.68,8.89,10.05,10.51,16.03,16.35,18.52,18.73,19.22,22.5,22.62,25.54,26.54,27.53]
    A=[0.08,5.5,5.58,7.81,7.95,9.04,9.98,15.77,15.91,18.05,18.40,18.70,22.04,22.10,24.02,25.17,26.68]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):.*?return min\(c\)\[1\]\+0\.02 if c else v\n",lambda m_:newm,s,count=1,flags=re.S)
open('build20.py','w').write(s)
from PIL import Image
import numpy as np
W,H=1296,2304
y,x=np.mgrid[0:H,0:W]
d=(y/H*0.8+x/W*0.2)[...,None]
a=np.array([29,16,51])[None,None]*(1-d)+np.array([8,52,52])[None,None]*d
g=np.exp(-(((x-W*0.4)/(W*0.5))**2+((y-H*0.28)/(H*0.25))**2))[...,None]
a=a+g*np.array([70,40,90])[None,None]*0.45
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg13.png')
