import re,numpy as np
from PIL import Image
s=open('build28.py').read()
s=s.replace("f7228431*.mp3","a8415581*.mp3").replace("bg21.png","bg22.png").replace("'tabarruj.mp4'","'hijab_az.mp4'").replace("d=(3*i+2)%4","d=(3*i+3)%4").replace("d=(i+1)%3","d=(2*i)%3")
S={}
S['school_gate']='<path d="M24 180 V84 L100 30 L176 84 V180Z" fill="#f4e3b8" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M100 30 V8 M100 8 H128 V22 H100" stroke="#FFD21F" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/><rect x="78" y="116" width="44" height="64" rx="6" fill="#6b4a2b"/><rect x="40" y="96" width="24" height="26" rx="4" fill="#7fc4ff"/><rect x="136" y="96" width="24" height="26" rx="4" fill="#7fc4ff"/>'
S['barrier']='<rect x="16" y="86" width="168" height="34" rx="8" fill="#fff"/><path d="M36 86 L58 120 M76 86 L98 120 M116 86 L138 120 M156 86 L178 120" stroke="#d1243a" stroke-width="12"/><rect x="26" y="86" width="14" height="96" rx="5" fill="#c9bfe0"/><rect x="160" y="86" width="14" height="96" rx="5" fill="#c9bfe0"/><circle cx="100" cy="50" r="16" fill="#d1243a"/>'
S['kids_hijab']='<circle cx="100" cy="46" r="24" fill="#d8cbb8"/><path d="M62 186 L72 82 Q100 66 128 82 L138 186Z" fill="#d8cbb8"/><circle cx="36" cy="106" r="14" fill="#FFD21F"/><path d="M18 186 L24 130 H50 L58 160" fill="#FFD21F"/><circle cx="164" cy="106" r="14" fill="#7fc4ff"/><path d="M182 186 L176 130 H150 L142 160" fill="#7fc4ff"/><path d="M52 140 L74 130 M148 140 L126 130" stroke="#fff" stroke-width="8" stroke-linecap="round"/>'
S['board_teacher']='<rect x="20" y="30" width="160" height="104" rx="10" fill="#2f5d4a" stroke="#c9965a" stroke-width="8"/><path d="M40 62 H100 M40 84 H120 M40 106 H90" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".8"/><circle cx="148" cy="66" r="14" fill="#d8cbb8"/><path d="M130 118 L134 84 Q148 78 162 84 L166 118Z" fill="#d8cbb8"/><path d="M30 134 V184 M170 134 V184" stroke="#c9965a" stroke-width="8" stroke-linecap="round"/>'
S['map_pin']='<path d="M100 188 C58 128 44 108 44 80 A56 56 0 0 1 156 80 C156 108 142 128 100 188Z" fill="#e0526e" stroke="#fff" stroke-width="7"/><circle cx="100" cy="80" r="20" fill="#fff"/><ellipse cx="100" cy="186" rx="40" ry="8" fill="#000" opacity=".25"/>'
S['board_blocked']='<rect x="22" y="24" width="156" height="104" rx="10" fill="#2f5d4a" stroke="#c9965a" stroke-width="8"/><path d="M44 58 H120 M44 82 H140 M44 106 H100" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".8"/><rect x="14" y="132" width="172" height="26" rx="8" fill="#fff"/><path d="M34 132 L52 158 M70 132 L88 158 M106 132 L124 158 M142 132 L160 158" stroke="#d1243a" stroke-width="10"/><path d="M40 158 V188 M160 158 V188" stroke="#c9bfe0" stroke-width="9" stroke-linecap="round"/>'
S['scale_banner']='<path d="M100 40 V160 M62 168 H138" stroke="#fff" stroke-width="9" stroke-linecap="round"/><path d="M34 62 H166" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/><path d="M34 62 L20 108 H58Z M166 62 L152 108 H190Z" fill="none" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><circle cx="100" cy="40" r="10" fill="#FFD21F"/><rect x="72" y="8" width="56" height="18" rx="4" fill="#9a93b8"/>'
S['rewind']='<path d="M110 40 L30 100 L110 160Z" fill="#c9bfe0" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M178 40 L98 100 L178 160Z" fill="#fff" stroke="#fff" stroke-width="6" stroke-linejoin="round"/>'
S['scarf']='<path d="M30 40 H170 V150 Q100 178 30 150Z" fill="#d8cbb8" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M30 70 Q100 96 170 70 M30 100 Q100 126 170 100 M30 128 Q100 152 170 128" stroke="#bfae94" stroke-width="6" fill="none"/><circle cx="100" cy="100" r="86" fill="#FFD21F" opacity=".1"/>'
S['bubble_dots']='<path d="M24 28 H176 Q190 28 190 42 V116 Q190 130 176 130 H100 L60 172 V130 H24 Q10 130 10 116 V42 Q10 28 24 28Z" fill="#c9bfe0"/><circle cx="60" cy="80" r="11" fill="#2a2150"/><circle cx="100" cy="80" r="11" fill="#2a2150"/><circle cx="140" cy="80" r="11" fill="#2a2150"/>'
S['eraser']='<path d="M30 130 L110 36 L174 90 L94 184 Z" fill="#e0526e" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M62 92 L126 146" stroke="#fff" stroke-width="6" opacity=".7"/><path d="M20 190 H120" stroke="#c9bfe0" stroke-width="8" stroke-linecap="round" stroke-dasharray="14 8"/>'
S['wall']='<rect x="14" y="30" width="172" height="140" rx="6" fill="#a8553a" stroke="#fff" stroke-width="5"/><path d="M14 76 H186 M14 122 H186 M64 30 V76 M124 30 V76 M34 76 V122 M94 76 V122 M154 76 V122 M64 122 V170 M124 122 V170" stroke="#fff" stroke-width="5" opacity=".75"/>'
S['quran_rest']='<path d="M24 124 Q64 102 100 124 V44 Q64 22 24 44Z" fill="#fff"/><path d="M100 124 Q136 102 176 124 V44 Q136 22 100 44Z" fill="#f4e3b8"/><path d="M38 66 H86 M38 82 H86 M38 98 H78 M114 66 H162 M114 82 H162 M114 98 H152" stroke="#8a5a2b" stroke-width="4"/><path d="M30 134 H170 L150 168 H50Z" fill="#8a5a2b" stroke="#c9965a" stroke-width="4" stroke-linejoin="round"/><path d="M56 168 V186 M144 168 V186 M44 186 H68 M132 186 H156" stroke="#8a5a2b" stroke-width="8" stroke-linecap="round"/>'
S['candle_wind']='<rect x="108" y="96" width="44" height="86" rx="8" fill="#f4e3b8"/><path d="M130 94 V80" stroke="#3b2a12" stroke-width="5" stroke-linecap="round"/><path d="M130 34 C146 56 150 66 146 76 C142 86 118 86 114 76 C110 66 120 56 130 34Z" fill="#ffb53c"/><path d="M14 70 Q50 56 90 74 M10 100 Q54 86 94 100 M18 130 Q56 118 90 126" stroke="#c9bfe0" stroke-width="8" fill="none" stroke-linecap="round"/>'
S['wind_lines']='<path d="M14 70 H110 Q140 70 140 46 Q140 26 118 26" stroke="#fff" stroke-width="11" fill="none" stroke-linecap="round"/><path d="M14 110 H150 Q184 110 184 82" stroke="#c9bfe0" stroke-width="11" fill="none" stroke-linecap="round"/><path d="M14 150 H96 Q124 150 124 172 Q124 190 104 190" stroke="#fff" stroke-width="11" fill="none" stroke-linecap="round"/>'
S['circle_fill']='<circle cx="100" cy="100" r="70" fill="none" stroke="#c9bfe0" stroke-width="18" stroke-dasharray="330 110" stroke-linecap="round" transform="rotate(-70 100 100)"/><path d="M100 100 m-70 0 a70 70 0 0 1 56 -68" stroke="#FFD21F" stroke-width="18" fill="none" stroke-linecap="round"/><circle cx="100" cy="100" r="40" fill="#FFD21F" opacity=".9"/>'
S['lighthouse']='<path d="M74 186 L84 70 H116 L126 186Z" fill="#fff" stroke="#c9bfe0" stroke-width="5" stroke-linejoin="round"/><path d="M80 110 H120 M78 148 H122" stroke="#d1243a" stroke-width="12"/><rect x="76" y="46" width="48" height="26" rx="6" fill="#FFD21F"/><path d="M82 46 H118 L100 22Z" fill="#8a5a2b"/><path d="M76 58 L8 38 V80Z M124 58 L192 38 V80Z" fill="#FFD21F" opacity=".35"/><path d="M40 186 H160" stroke="#fff" stroke-width="7" stroke-linecap="round"/>'
S['paper_stamp']='<rect x="40" y="22" width="120" height="160" rx="10" fill="#fff"/><path d="M60 54 H140 M60 78 H140 M60 102 H110" stroke="#9a93b8" stroke-width="7" stroke-linecap="round"/><circle cx="124" cy="138" r="30" fill="none" stroke="#d1243a" stroke-width="8"/><path d="M104 138 H144" stroke="#d1243a" stroke-width="8" stroke-linecap="round"/>'
S['hijab_trio']='<circle cx="46" cy="58" r="20" fill="#d8cbb8"/><path d="M18 180 L26 94 Q46 80 66 94 L74 180Z" fill="#d8cbb8"/><circle cx="100" cy="46" r="22" fill="#c9bfe0"/><path d="M68 184 L78 84 Q100 68 122 84 L132 184Z" fill="#c9bfe0"/><circle cx="154" cy="58" r="20" fill="#bfae94"/><path d="M126 180 L134 94 Q154 80 174 94 L182 180Z" fill="#bfae94"/>'
S['pillar']='<rect x="40" y="26" width="120" height="22" rx="6" fill="#fff"/><rect x="60" y="48" width="80" height="106" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><path d="M80 48 V154 M100 48 V154 M120 48 V154" stroke="#fff" stroke-width="4" opacity=".7"/><rect x="40" y="154" width="120" height="24" rx="6" fill="#fff"/><path d="M20 184 H180" stroke="#FFD21F" stroke-width="8" stroke-linecap="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P='''P=[
(0,1.07,[["هَذَا مَشْهَدٌ",0],["لِطَالِبَاتٍ",1]],'school_gate'),
(1.07,2.66,[["تَمَّ مَنْعُهُنَّ مِنْ",0],["دُخُولِ الْمَدْرَسَةِ،",1]],'barrier!'),
(2.77,4.28,[["وَهَذَا مَشْهَدٌ لِطُلَّابٍ",0],["يُعَانِقُونَ",1]],'kids_hijab'),
(4.28,6.58,[["مُعَلِّمَتَهُمُ الْمُحَجَّبَةَ",0],["الَّتِي طُرِدَتْ بِسَبَبِ حِجَابِهَا،",1]],'board_teacher!'),
(6.74,7.48,[["فِي",0],["أَذْرَبِيجَانَ",1]],'map_pin'),
(7.48,9.61,[["مُنِعَتِ الْمُحَجَّبَاتُ",0],["مِنَ الدِّرَاسَةِ وَالتَّدْرِيسِ،",1]],'board_blocked!'),
(9.78,11.75,[["وَمُنَظَّمَاتُ حُقُوقِ الْإِنْسَانِ",0],["وَحُقُوقِ الْمَرْأَةِ",1]],'scale_banner'),
(11.83,12.42,[["فَكَ",0],["عَادَتِهَا،",1]],'rewind!'),
(12.6,14.33,[["إِذَا تَعَلَّقَ الْأَمْرُ",0],["بِالْحِشْمَةِ وَالدِّينِ",1]],'scarf'),
(14.48,16.32,[["أَخَذَتْ وَضْعِيَّةَ",0],["«اعْمَلْ نَفْسَكَ مَيِّتٌ»،",1]],'bubble_dots!'),
(16.51,19.03,[["اَلْعِلْمَانِيَّةُ تُرِيدُ التَّخَلُّصَ",0],["مِنْ أَيِّ مَظْهَرٍ دِينِيٍّ،",1]],'eraser'),
(19.16,19.92,[["وَلَكِنْ",0],["هَيْهَاتَ،",1]],'wall!'),
(20.08,21.325,[["اَللَّهُ عَزَّ وَجَلَّ",0],["يَقُولُ:",1]],'quran_rest'),
(22.95,24.23,[["«يُرِيدُونَ أَنْ يُطْفِئُوا",0],["نُورَ اللَّهِ",1]],'candle_wind!'),
(24.23,25.495,[["بِأَفْوَاهِهِمْ",1],["وَيَأْبَى",0]],'wind_lines'),
(25.495,26.6,[["اللَّهُ إِلَّا أَنْ",0],["يُتِمَّ",1]],'circle_fill!'),
(26.6,28.14,[["نُورَهُ وَلَوْ كَرِهَ",0],["الْكَافِرُونَ»",1]],'lighthouse'),
(28.46,29.985,[["فَوَاللَّهِ مَا زَادَ هَذَا",0],["الْقَرَارُ",1]],'paper_stamp!'),
(29.985,30.865,[["الْمُسْلِمَاتِ",1],["إِلَّا",0]],'hijab_trio'),
(30.865,31.91,[["تَمَسُّكًا",0],["بِحِجَابِهِمْ.",1]],'pillar!'),
(32.78,33.79,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["﴿وَيَأْبَى اللَّهُ إِلَّا أَنْ يُتِمَّ نُورَهُ وَلَوْ كَرِهَ الْكَافِرُونَ﴾",1],["التوبة: ٣٢  ·  ذِكْرَى",0]]
'''
FXm={'school_gate':'thud','barrier':'click','kids_hijab':'pop','board_teacher':'tick','map_pin':'pop','board_blocked':'thud','scale_banner':'swish','rewind':'swish','scarf':'rustle','bubble_dots':'tick','eraser':'rustle','wall':'thud','quran_rest':'rustle','candle_wind':'swish','wind_lines':'swish','circle_fill':'pop','lighthouse':'click','paper_stamp':'gavel','hijab_trio':'rustle','pillar':'thud'}
keys=re.findall(r"\],(?:'([a-z_0-9]+)!?'|None)\),",P)
FX=[FXm.get(k,'swish') if k else 'swish' for k in keys]+['thud']
P+=f"FX={FX!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,2.66,2.77,6.58,6.74,9.61,9.78,12.42,12.6,14.33,14.48,16.32,16.51,19.03,19.16,19.92,20.08,21.325,22.95,28.14,28.46,31.91,32.78,33.79]
    A=[0.07,2.37,2.85,6.09,6.35,9.53,9.69,11.74,11.94,14.3,14.42,16.31,17.1,19.47,19.79,20.57,20.72,21.84,22.86,28.33,28.66,32.78,35.7,36.71]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n    T=.*?\n    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build29.py','w').write(s)
y,x=np.mgrid[0:2304,0:1296]
d=(y/2304)[...,None]
a=np.array([12,42,36])[None,None]*(1-d)+np.array([74,42,24])[None,None]*d
g=np.exp(-(((x-1296*0.5)/(1296*0.5))**2+((y-2304*0.5)/(2304*0.2))**2))[...,None]
a=a+g*np.array([220,150,60])[None,None]*0.18
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg22.png')
