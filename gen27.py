import re,numpy as np
from PIL import Image
s=open('build26.py').read()
s=s.replace("c8f82ca8*.mp3","bd8ccd3c*.mp3").replace("bg19.png","bg20.png").replace("'taamuq.mp4'","'atila.mp4'").replace("d=(2*i+1)%4","d=(i+3)%4").replace("d=i%3","d=(2*i+1)%3")
S={}
S['house_window']='<path d="M22 100 L100 28 L178 100 V180 H22Z" fill="#f4e3b8" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M8 104 L100 20 L192 104" stroke="#c4622a" stroke-width="12" fill="none" stroke-linecap="round" stroke-linejoin="round"/><rect x="66" y="96" width="68" height="62" rx="6" fill="#3a2a22"/><circle cx="100" cy="116" r="14" fill="#d8cbb8"/><path d="M78 158 Q80 132 100 130 Q120 132 122 158Z" fill="#d8cbb8"/>'
S['sofa']='<rect x="26" y="86" width="148" height="62" rx="18" fill="#7a6aa8"/><rect x="14" y="100" width="34" height="62" rx="14" fill="#9a8ac8"/><rect x="152" y="100" width="34" height="62" rx="14" fill="#9a8ac8"/><rect x="44" y="72" width="112" height="40" rx="14" fill="#9a8ac8"/><path d="M40 162 V180 M160 162 V180" stroke="#fff" stroke-width="8" stroke-linecap="round"/><path d="M96 28 H150 V52 H96Z" fill="#FFD21F" opacity=".8"/>'
S['empty_wallet']='<rect x="20" y="52" width="150" height="110" rx="16" fill="#8a5a2b" stroke="#fff" stroke-width="6"/><path d="M20 78 H150" stroke="#c9965a" stroke-width="8"/><rect x="118" y="96" width="62" height="40" rx="12" fill="#c9965a" stroke="#fff" stroke-width="5"/><circle cx="142" cy="116" r="7" fill="#fff"/><circle cx="70" cy="30" r="14" fill="none" stroke="#FFD21F" stroke-width="6" stroke-dasharray="6 6"/>'
S['sprout_gear']='<path d="M100 186 V110" stroke="#fff" stroke-width="10" stroke-linecap="round"/><path d="M100 126 C60 126 40 96 46 64 C86 66 106 92 100 126Z M100 116 C136 116 156 88 150 58 C114 60 96 84 100 116Z" fill="#3fbf7f"/><circle cx="100" cy="38" r="22" fill="none" stroke="#FFD21F" stroke-width="12" stroke-dasharray="10 6"/><circle cx="100" cy="38" r="8" fill="#FFD21F"/>'
S['podium']='<rect x="68" y="80" width="64" height="100" fill="#FFD21F" stroke="#fff" stroke-width="5"/><rect x="14" y="116" width="54" height="64" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><rect x="132" y="130" width="54" height="50" fill="#d9a21f" stroke="#fff" stroke-width="5"/><circle cx="100" cy="46" r="22" fill="#FFD21F" stroke="#fff" stroke-width="5"/><path d="M90 66 L84 90 M110 66 L116 90" stroke="#e0526e" stroke-width="9" stroke-linecap="round"/><text x="100" y="164" font-size="52" text-anchor="middle" fill="#3b2a12" font-family="FreeSerif" font-weight="bold">١</text>'
S['house_heart']='<path d="M24 100 L100 30 L176 100 V178 H24Z" fill="#f4e3b8" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M10 104 L100 22 L190 104" stroke="#8a5a2b" stroke-width="12" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="M100 160 C64 134 70 104 88 104 C96 104 100 112 100 112 C100 112 104 104 112 104 C130 104 136 134 100 160Z" fill="#e0526e"/>'
S['mother_child']='<circle cx="72" cy="48" r="22" fill="#d8cbb8"/><path d="M34 182 L44 84 Q72 66 100 84 L110 182Z" fill="#d8cbb8"/><circle cx="144" cy="108" r="14" fill="#FFD21F"/><path d="M122 182 L130 128 H158 L166 182Z" fill="#FFD21F"/><path d="M104 120 Q116 128 126 134" stroke="#d8cbb8" stroke-width="10" stroke-linecap="round" fill="none"/>'
S['watering']='<path d="M30 70 H110 L124 150 H44Z" fill="#7fc4ff" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M110 90 L170 52 L180 66 L124 108" fill="#7fc4ff" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M40 70 Q70 30 110 70" stroke="#fff" stroke-width="7" fill="none"/><path d="M168 86 V104 M180 92 V112 M156 94 V110" stroke="#7fc4ff" stroke-width="6" stroke-linecap="round"/><path d="M168 186 V138" stroke="#fff" stroke-width="7" stroke-linecap="round"/><path d="M168 150 C148 150 140 136 144 120 C160 122 170 134 168 150Z" fill="#3fbf7f"/>'
S['shield_lock']='<path d="M100 12 L172 40 V102 Q172 152 100 188 Q28 152 28 102 V40Z" fill="#6a5acd" stroke="#fff" stroke-width="7"/><rect x="68" y="92" width="64" height="52" rx="10" fill="#FFD21F"/><path d="M80 92 V78 Q80 54 100 54 Q120 54 120 78 V92" stroke="#fff" stroke-width="10" fill="none"/><circle cx="100" cy="116" r="8" fill="#3b2a12"/>'
S['bubble_quotes']='<path d="M26 28 H174 Q188 28 188 42 V116 Q188 130 174 130 H102 L62 172 V130 H26 Q12 130 12 116 V42 Q12 28 26 28Z" fill="#fff"/><path d="M50 98 Q50 62 76 58 L78 72 Q64 76 66 88 H80 V108 H50Z M104 98 Q104 62 130 58 L132 72 Q118 76 120 88 H134 V108 H104Z" fill="#8a3a56"/>'
S['door_out']='<path d="M30 184 V24 H124 V184Z" fill="#6b4a2b" stroke="#fff" stroke-width="6"/><circle cx="104" cy="106" r="7" fill="#FFD21F"/><path d="M130 100 H186 M164 74 L190 100 L164 126" stroke="#FFD21F" stroke-width="12" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
S['group_mix']='<circle cx="38" cy="66" r="15" fill="#fff"/><path d="M16 160 L22 92 H54 L60 160Z" fill="#fff"/><circle cx="100" cy="56" r="15" fill="#d8cbb8"/><path d="M76 160 L84 84 Q100 76 116 84 L124 160Z" fill="#d8cbb8"/><circle cx="162" cy="66" r="15" fill="#7fc4ff"/><path d="M140 160 L146 92 H178 L184 160Z" fill="#7fc4ff"/><path d="M20 180 H180" stroke="#c9bfe0" stroke-width="6" stroke-linecap="round" stroke-dasharray="2 12"/>'
S['badge_card']='<rect x="34" y="40" width="132" height="130" rx="14" fill="#fff"/><rect x="74" y="26" width="52" height="24" rx="10" fill="#c9bfe0"/><circle cx="100" cy="92" r="20" fill="#9a93b8"/><path d="M64 148 Q64 118 100 118 Q136 118 136 148Z" fill="#9a93b8"/><rect x="58" y="150" width="84" height="12" rx="6" fill="#FFD21F"/>'
S['banknotes']='<rect x="20" y="104" width="120" height="66" rx="8" fill="#3fbf7f" stroke="#fff" stroke-width="5"/><rect x="40" y="76" width="120" height="66" rx="8" fill="#2fae6e" stroke="#fff" stroke-width="5"/><rect x="60" y="48" width="120" height="66" rx="8" fill="#5fd49a" stroke="#fff" stroke-width="5"/><circle cx="120" cy="81" r="20" fill="none" stroke="#fff" stroke-width="6"/><path d="M120 70 V92" stroke="#fff" stroke-width="6" stroke-linecap="round"/>'
S['cycle_swap']='<path d="M40 92 A60 60 0 0 1 150 64" stroke="#fff" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M168 36 L164 88 L120 66Z" fill="#fff"/><path d="M160 108 A60 60 0 0 1 50 136" stroke="#FFD21F" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M32 164 L36 112 L80 134Z" fill="#FFD21F"/>'
S['gear_pause']='<circle cx="100" cy="100" r="58" fill="none" stroke="#c9bfe0" stroke-width="30" stroke-dasharray="22 14"/><circle cx="100" cy="100" r="44" fill="#6a5a8a"/><rect x="82" y="78" width="14" height="44" rx="5" fill="#fff"/><rect x="106" y="78" width="14" height="44" rx="5" fill="#fff"/>'
S['compass']='<circle cx="100" cy="100" r="80" fill="#2a2150" stroke="#fff" stroke-width="8"/><path d="M100 36 L120 100 L100 164 L80 100Z" fill="#FFD21F"/><path d="M100 36 L120 100 H80Z" fill="#fff"/><circle cx="100" cy="100" r="9" fill="#3b2a12"/><path d="M100 14 V28 M100 172 V186 M14 100 H28 M172 100 H186" stroke="#fff" stroke-width="6" stroke-linecap="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P='''P=[
(0,1.37,[["عَلَّمُونَا أَنَّ",0],["الْمَرْأَةَ الْعَاطِلَةَ",1]],'house_window'),
(1.37,2.685,[["هِيَ الَّتِي جَالِسَةٌ",0],["بِالْبَيْتِ",1]],'sofa!'),
(2.685,3.79,[["وَمَا تُطَلِّعُ",0],["فُلُوسٌ،",1]],'empty_wallet'),
(3.95,5.02,[["وَزَرَعُوا",0],["بِعُقُولِنَا",1]],'sprout_gear'),
(5.02,6.94,[["أَنَّ الْمَرْأَةَ الَّتِي تُسَوِّي",0],["أَعْظَمَ دَوْرٍ لَهَا،",1]],'podium!'),
(7.13,8.435,[["وَالَّذِي هُوَ جُلُوسُهَا",0],["بِالْبَيْتِ",1]],'house_heart'),
(8.435,9.30,[["وَأَنَّهَا تَكُونُ",0],["أُمًّا",1]],'mother_child!'),
(9.52,10.375,[["وَتُرَبِّي",0],["وَتَعْتَنِي",1]],'watering'),
(10.375,11.23,[["وَتَحْفَظَ",0],["نَفْسَهَا،",1]],'shield_lock!'),
(11.36,12.635,[["هَذِهِ هِيَ",0],["مَرْأَةٌ عَاطِلَةٌ،",1]],'bubble_quotes'),
(12.79,14.795,[["أَمَّا الْمَرْأَةُ الَّتِي",0],["تَطْلَعُ بِلِبِسٍ سَيِّئٍ",1]],'door_out!'),
(14.795,16.425,[["وَتُخَالِطُ الرِّجَالَ",0],["وَتَخْضَعُ مَعَهُمْ،",1]],'group_mix'),
(16.59,17.84,[["يُسَمُّوهَا",0],["مَرْأَةً عَامِلَةً",1]],'badge_card!'),
(18.02,19.215,[["بَسْ عَلَى شَانِ",0],["الْفُلُوسِ،",1]],'banknotes'),
(19.46,21.35,[["فَالْمَرْأَةُ الْعَاطِلَةُ",0],["يَا عَزِيزِي الْمُشَاهِدُ",1]],'cycle_swap!'),
(21.49,22.705,[["هِيَ مَنْ عَطَّلَتْ",0],["دَوْرَهَا",1]],'gear_pause'),
(22.705,24.23,[["الْحَقِيقِيَّ فِي هَذِهِ",0],["الْحَيَاةِ.",1]],'compass!'),
(25.26,26.27,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["﴿فَذَكِّرْ إِنْ نَفَعَتِ الذِّكْرَىٰ﴾",1],["الأعلى: ٩  ·  ذِكْرَى",0]]
'''
FXm={'house_window':'click','sofa':'thud','empty_wallet':'drop','sprout_gear':'tick','podium':'pop','house_heart':'pop','mother_child':'rustle','watering':'drop','shield_lock':'click','bubble_quotes':'pop','door_out':'thud','group_mix':'rustle','badge_card':'tick','banknotes':'rustle','cycle_swap':'swish','gear_pause':'clocktick','compass':'tick'}
keys=re.findall(r"\],(?:'([a-z_0-9]+)!?'|None)\),",P)
FX=[FXm.get(k,'swish') if k else 'swish' for k in keys]+['thud']
P+=f"FX={FX!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,3.79,3.95,6.94,7.13,9.30,9.52,11.23,11.36,12.635,12.79,16.425,16.59,17.84,18.02,19.215,19.46,21.35,21.49,24.23,25.26,26.27]
    A=[0.28,3.54,4.0,6.56,6.8,8.79,8.95,10.64,10.94,11.76,12.05,15.26,15.37,16.63,16.93,17.99,18.39,19.99,20.27,22.45,24.2,24.74]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n    T=.*?\n    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build27.py','w').write(s)
y,x=np.mgrid[0:2304,0:1296]
d=(y/2304)[...,None]
a=np.array([43,29,20])[None,None]*(1-d)+np.array([15,32,56])[None,None]*d
g=np.exp(-(((x-1296*0.7)/(1296*0.5))**2+((y-2304*0.4)/(2304*0.22))**2))[...,None]
a=a+g*np.array([70,170,190])[None,None]*0.18
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg20.png')
