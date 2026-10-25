import re,numpy as np
from PIL import Image
s=open('build22.py').read()
s=s.replace("yusr.mp4","ilm.mp4").replace("bg15.png","bg16.png").replace("7e572a97*.mp3","4edd579f*.mp3").replace("d=(3*i+1)%4","d=(3*i+3)%4").replace("d=(2*i)%3","d=(2*i+1)%3")
S={}
S['cap']='<path d="M100 40 L190 80 L100 120 L10 80Z" fill="#fff"/><path d="M52 106 V140 Q100 172 148 140 V106 L100 128Z" fill="#c9bfe0"/><path d="M178 86 V140" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/><circle cx="178" cy="148" r="9" fill="#FFD21F"/>'
S['bubble_q']='<path d="M25 25 H175 Q190 25 190 40 V120 Q190 135 175 135 H100 L60 176 V135 H25 Q10 135 10 120 V40 Q10 25 25 25Z" fill="#fff"/><text x="100" y="112" font-size="96" text-anchor="middle" fill="#8a3a56" font-family="FreeSerif" font-weight="bold">؟</text>'
S['envelope_q']='<rect x="20" y="48" width="160" height="112" rx="12" fill="#fff"/><path d="M20 56 L100 112 L180 56" stroke="#c9bfe0" stroke-width="7" fill="none" stroke-linejoin="round"/><circle cx="160" cy="48" r="28" fill="#FFD21F"/><text x="160" y="62" font-size="40" text-anchor="middle" fill="#3b2a12" font-family="FreeSerif" font-weight="bold">؟</text>'
S['cup_low']='<path d="M45 40 H155 L140 175 H60Z" fill="none" stroke="#fff" stroke-width="9" stroke-linejoin="round"/><path d="M58 150 H142 L140 175 H60Z" fill="#7fc4ff"/><path d="M170 70 L186 54 M176 100 L196 100" stroke="#FFD21F" stroke-width="7" stroke-linecap="round" opacity=".0"/>'
S['speech_slash']='<path d="M25 30 H175 Q190 30 190 45 V115 Q190 130 175 130 H100 L60 172 V130 H25 Q10 130 10 115 V45 Q10 30 25 30Z" fill="#fff"/><path d="M30 170 L172 22" stroke="#ff4d4d" stroke-width="14" stroke-linecap="round"/>'
S['swap']='<path d="M30 70 H150" stroke="#fff" stroke-width="13" stroke-linecap="round"/><path d="M140 40 L180 70 L140 100Z" fill="#fff"/><path d="M170 130 H50" stroke="#FFD21F" stroke-width="13" stroke-linecap="round"/><path d="M60 100 L20 130 L60 160Z" fill="#FFD21F"/>'
S['bulb']='<path d="M100 18 C60 18 38 50 46 84 C52 106 70 112 72 134 H128 C130 112 148 106 154 84 C162 50 140 18 100 18Z" fill="#FFD21F"/><rect x="72" y="140" width="56" height="14" rx="6" fill="#fff"/><rect x="80" y="160" width="40" height="14" rx="6" fill="#fff"/><g stroke="#FFD21F" stroke-width="7" stroke-linecap="round"><path d="M100 2 V-8 M14 40 L6 34 M186 40 L194 34" opacity=".0"/></g>'
S['badge_check']='<path d="M100 14 L120 30 L146 28 L154 54 L178 66 L168 92 L178 118 L154 130 L146 156 L120 154 L100 170 L80 154 L54 156 L46 130 L22 118 L32 92 L22 66 L46 54 L54 28 L80 30Z" fill="#2fae6e" stroke="#fff" stroke-width="5" stroke-linejoin="round" transform="translate(0 8) scale(1)"/><path d="M68 98 L92 122 L136 74" stroke="#fff" stroke-width="14" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
S['mic']='<rect x="76" y="14" width="48" height="94" rx="24" fill="#fff"/><path d="M52 90 Q52 140 100 140 Q148 140 148 90" stroke="#FFD21F" stroke-width="10" fill="none" stroke-linecap="round"/><path d="M100 140 V176 M70 180 H130" stroke="#FFD21F" stroke-width="10" stroke-linecap="round"/><path d="M90 40 H110 M90 58 H110 M90 76 H110" stroke="#c9bfe0" stroke-width="5"/>'
S['candle']='<rect x="74" y="88" width="52" height="92" rx="8" fill="#f4e3b8"/><path d="M100 86 V70" stroke="#3b2a12" stroke-width="5" stroke-linecap="round"/><path d="M100 24 C118 46 124 56 120 68 C116 80 84 80 80 68 C76 56 90 46 100 24Z" fill="#ffb53c"/><path d="M100 48 C108 58 110 62 108 68 C106 74 94 74 92 68 C90 62 96 58 100 48Z" fill="#FFD21F"/><circle cx="100" cy="64" r="60" fill="#FFD21F" opacity=".12"/>'
S['book_chain']='<rect x="42" y="20" width="116" height="156" rx="10" fill="#2a2150" stroke="#fff" stroke-width="6"/><rect x="42" y="20" width="20" height="156" rx="8" fill="#8a6ab0"/><path d="M18 92 Q100 140 182 92" stroke="#c9c9d8" stroke-width="10" fill="none" stroke-dasharray="14 8" stroke-linecap="round"/><rect x="84" y="104" width="32" height="30" rx="6" fill="#FFD21F"/>'
S['flame_ring']='<circle cx="100" cy="110" r="58" fill="none" stroke="#ff5c2a" stroke-width="24"/><path d="M100 14 C112 34 118 40 114 54 C108 66 92 66 86 54 C82 42 94 34 100 14Z M44 56 C60 70 62 78 56 88 C48 94 38 88 38 78 C38 70 44 66 44 56Z M156 56 C146 70 140 78 146 88 C154 94 164 88 164 78 C164 70 158 66 156 56Z" fill="#ff9a3c"/>'
S['monitor']='<rect x="22" y="30" width="156" height="104" rx="12" fill="#fff"/><rect x="34" y="42" width="132" height="80" rx="6" fill="#4a3a28"/><circle cx="100" cy="72" r="14" fill="#c9bfe0"/><path d="M72 112 Q100 82 128 112Z" fill="#c9bfe0"/><path d="M70 170 H130 M100 134 V170" stroke="#fff" stroke-width="10" stroke-linecap="round"/>'
S['book_q']='<path d="M16 60 H96 V176 H16Z M104 60 H184 V176 H104Z" fill="#fff"/><path d="M30 90 H80 M30 110 H80 M30 130 H60" stroke="#8a3a56" stroke-width="5"/><text x="144" y="136" font-size="80" text-anchor="middle" fill="#FFD21F" font-family="FreeSerif" font-weight="bold">؟</text><path d="M60 30 Q100 6 140 30" stroke="#FFD21F" stroke-width="7" fill="none" stroke-linecap="round"/>'
S['person_book']='<circle cx="62" cy="52" r="22" fill="#fff"/><path d="M30 180 L38 90 H86 L94 180Z" fill="#fff"/><path d="M96 120 H182 V176 H96Z" fill="#f4e3b8" stroke="#FFD21F" stroke-width="5"/><path d="M139 120 V176" stroke="#8a5a2b" stroke-width="4"/><path d="M106 136 H132 M146 136 H172" stroke="#8a5a2b" stroke-width="5"/>'
S['dome']='<circle cx="100" cy="110" r="76" fill="#FFD21F" opacity=".14"/><path d="M40 160 A60 60 0 0 1 160 160Z" fill="#fff"/><rect x="30" y="160" width="140" height="22" rx="6" fill="#c9bfe0"/><rect x="96" y="40" width="8" height="30" fill="#FFD21F"/><path d="M92 26 A12 12 0 1 0 108 40 A9 9 0 1 1 92 26Z" fill="#FFD21F" transform="translate(0 -6)"/>'
S['figures_ask']='<circle cx="48" cy="68" r="16" fill="#fff"/><path d="M26 160 L34 90 H62 L70 160Z" fill="#fff"/><circle cx="152" cy="62" r="18" fill="#FFD21F"/><path d="M128 160 L136 88 H168 L176 160Z" fill="#FFD21F"/><path d="M78 40 H122 Q130 40 130 48 V64 Q130 72 122 72 H108 L96 84 V72 H78 Q70 72 70 64 V48 Q70 40 78 40Z" fill="#fff"/><text x="100" y="66" font-size="30" text-anchor="middle" fill="#8a3a56" font-family="FreeSerif" font-weight="bold">؟</text>'
S['bulb_off']='<path d="M100 18 C60 18 38 50 46 84 C52 106 70 112 72 134 H128 C130 112 148 106 154 84 C162 50 140 18 100 18Z" fill="#5b4a66" stroke="#fff" stroke-width="5"/><rect x="72" y="140" width="56" height="14" rx="6" fill="#fff"/><rect x="80" y="160" width="40" height="14" rx="6" fill="#fff"/><path d="M82 60 Q100 90 118 60" stroke="#9a8fb8" stroke-width="5" fill="none"/>'
S['parchment']='<path d="M40 30 H150 Q172 30 172 52 V150 Q172 172 150 172 H64 Q40 172 40 150 V66" fill="#f4e3b8" stroke="#fff" stroke-width="5"/><circle cx="46" cy="42" r="16" fill="#d9c28a"/><path d="M70 74 H150 M70 100 H150 M70 126 H120" stroke="#8a5a2b" stroke-width="7" stroke-linecap="round"/>'
S['tree']='<path d="M100 186 V100" stroke="#8a5a2b" stroke-width="16" stroke-linecap="round"/><circle cx="100" cy="66" r="48" fill="#3fbf7f"/><circle cx="62" cy="92" r="30" fill="#2fae6e"/><circle cx="140" cy="92" r="30" fill="#2fae6e"/><path d="M60 188 H140" stroke="#8a5a2b" stroke-width="10" stroke-linecap="round"/><path d="M100 150 L74 118 M100 140 L128 112" stroke="#8a5a2b" stroke-width="8" stroke-linecap="round"/>'
S['magnifier']='<circle cx="84" cy="84" r="54" fill="#7fc4ff" fill-opacity=".25" stroke="#fff" stroke-width="12"/><path d="M124 124 L182 182" stroke="#FFD21F" stroke-width="18" stroke-linecap="round"/><path d="M58 70 Q70 50 92 48" stroke="#fff" stroke-width="7" fill="none" stroke-linecap="round" opacity=".8"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P='''P=[
(0,0.94,[["تَعَلَّمْ أَنَّكَ",0],["تَقُول:",1]],'cap'),
(1.16,1.83,[["«لَا أَعْلَمْ»",1]],'bubble_q!'),
(1.99,3.10,[["إِذَا سُئِلْتَ",0],["بِمَسْأَلَةٍ",1]],'envelope_q'),
(3.10,4.53,[["وَمَا كَانَ عِنْدَكَ",0],["عِلْمٌ كَافٍ",1]],'cup_low'),
(4.53,5.65,[["لَيْسَ لِزَامًا",0],["أَنْ تَهْبِدَ",1]],'speech_slash'),
(5.82,7.07,[["وَفِي الْمُقَابِلِ",0],["إِذَا سُئِلْتَ",1]],'swap!'),
(7.07,8.65,[["بِمَسْأَلَةٍ أَنْتَ",0],["عِنْدَكَ عِلْمٌ فِيهَا",1]],'bulb'),
(8.65,9.58,[["وَمُتَأَكِّدٌ",0],["مِنْهَا",1]],'badge_check'),
(9.79,11.14,[["جَاوِبْ وَلَا",0],["تَكْتُمْ الْحَقَّ",1]],'mic!'),
(11.32,13.13,[["نَبِيُّنَا عَلَيْهِ",0],["الصَّلَاةُ وَالسَّلَامُ قَالَ:",1]],'candle'),
(13.38,14.955,[["«مَنْ كَتَمَ عِلْمًا",0],["أَلْجَمَهُ اللَّهُ",1]],'book_chain'),
(14.955,15.99,[["بِلِجَامٍ",0],["مِنْ نَارٍ»",1]],'flame_ring!'),
(16.23,17.15,[["وَعَزِيزِي",0],["الْمُشَاهِدُ",1]],'monitor'),
(17.15,18.96,[["لَمَّا تَسْأَلُ فِي",0],["مَسْأَلَةٍ شَرْعِيَّةٍ",1]],'book_q'),
(19.12,20.12,[["اِسْأَلْ",0],["أَهْلَ الْعِلْمِ",1]],'person_book'),
(20.28,21.49,[["اللَّهُ عَزَّ وَجَلَّ",0],["قَالَ:",1]],'dome'),
(21.91,23.005,[["«فَاسْأَلُوا",0],["أَهْلَ الذِّكْرِ",1]],'figures_ask!'),
(23.005,24.25,[["إِنْ كُنْتُمْ",0],["لَا تَعْلَمُونَ»",1]],'bulb_off'),
(24.52,25.61,[["وَابْنُ سِيرِينَ",0],["قَالَ:",1]],'parchment'),
(25.86,27.15,[["«إِنَّ هَذَا الْعِلْمَ",0],["دِينٌ،»",1]],'tree'),
(27.35,28.99,[["فَانْظُرُوا عَمَّنْ",0],["تَأْخُذُونَ دِينَكُمْ»",1]],'magnifier!'),
(29.95,30.95,[["وَاللَّهْ الْمُسْتَعَانْ",1]],None),
]
END=[["﴿فَاسْأَلُوا أَهْلَ الذِّكْرِ إِنْ كُنْتُمْ لَا تَعْلَمُونَ﴾",1],["النحل: ٤٣  ·  ذِكْرَى",0]]
'''
FXm={'cap':'swish','bubble_q':'pop','envelope_q':'rustle','cup_low':'drop','speech_slash':'click','swap':'swish','bulb':'click','badge_check':'pop','mic':'tick','candle':'rustle','book_chain':'thud','flame_ring':'swish','monitor':'click','book_q':'rustle','person_book':'tick','dome':'swish','figures_ask':'pop','bulb_off':'click','parchment':'rustle','tree':'rustle','magnifier':'tick'}
keys=re.findall(r"\],'([a-z_0-9]+)!?'\),",P)+[None]
FX=[FXm.get(k,'swish') if k else 'swish' for k in keys]+['thud']
P+=f"FX={FX!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,0.94,1.16,1.83,1.99,5.65,5.82,9.58,9.79,11.14,11.32,15.99,16.23,18.96,19.12,20.12,20.28,21.49,21.91,24.25,24.52,25.86,27.35,28.99,29.95,30.95]
    A=[0.08,1.08,1.62,2.18,2.43,5.7,5.89,9.3,9.57,10.75,10.99,14.51,14.71,18.26,18.38,19.27,19.47,21.16,21.55,23.34,23.62,24.35,24.95,26.7,26.91,27.6]
    v=float(np.interp(t,T,A))
    if t<=0.01 or t>=24.2: return v
    c=[(abs(d0+w0/2-v),d0+w0/2) for d0,w0 in DP_ if abs(d0+w0/2-v)<0.12 and w0>=0.1]
    return (min(c)[1]+0.02 if c else v)
'''
s=re.sub(r"def m\(t\):\n    T=.*?return \(min\(c\).*?\n",lambda m_:newm,s,count=1,flags=re.S)
open('build23.py','w').write(s)
y,x=np.mgrid[0:2304,0:1296]
d=(y/2304)[...,None]
a=np.array([26,31,12])[None,None]*(1-d)+np.array([59,42,18])[None,None]*d
g=np.exp(-(((x-1296*0.7)/(1296*0.5))**2+((y-2304*0.3)/(2304*0.25))**2))[...,None]
a=a+g*np.array([110,90,30])[None,None]*0.5
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg16.png')
