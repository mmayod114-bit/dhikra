import re,numpy as np
from PIL import Image
s=open('build25.py').read()
s=s.replace("66ebed12*.mp3","c8f82ca8*.mp3").replace("bg18.png","bg19.png").replace("'mawt.mp4'","'taamuq.mp4'").replace("d=(i+1)%4","d=(2*i+1)%4").replace("d=(i+2)%3","d=i%3")
s=s.replace('"-framerate","30"','"-framerate","60"').replace('"-crf","20"','"-crf","18","-r","60"').replace('"-b:a","160k"','"-b:a","192k"')
S={}
S['bad_bubble']='<path d="M24 28 H176 Q190 28 190 42 V116 Q190 130 176 130 H100 L60 172 V130 H24 Q10 130 10 116 V42 Q10 28 24 28Z" fill="#fff"/><rect x="92" y="48" width="16" height="48" rx="7" fill="#d1243a"/><circle cx="100" cy="112" r="9" fill="#d1243a"/>'
S['waves']='<rect x="20" y="70" width="34" height="60" rx="8" fill="#fff"/><path d="M54 76 L96 40 V160 L54 124Z" fill="#fff"/><path d="M118 70 Q138 100 118 130 M138 52 Q172 100 138 148 M158 34 Q206 100 158 166" stroke="#FFD21F" stroke-width="9" fill="none" stroke-linecap="round"/>'
S['no_depth']='<rect x="40" y="30" width="120" height="28" rx="6" fill="#c9965a"/><rect x="40" y="62" width="120" height="28" rx="6" fill="#8a5a2b"/><rect x="40" y="94" width="120" height="28" rx="6" fill="#6b4a2b"/><path d="M100 20 V150 M72 124 L100 152 L128 124" stroke="#fff" stroke-width="13" fill="none" stroke-linecap="round" stroke-linejoin="round"/><circle cx="100" cy="100" r="88" fill="none" stroke="#ff4d4d" stroke-width="12"/><path d="M38 162 L162 38" stroke="#ff4d4d" stroke-width="12" stroke-linecap="round"/>'
S['verse_scroll']='<path d="M50 30 H160 Q172 30 172 42 V150 Q172 162 160 162 H70 Q50 162 50 142Z" fill="#f4e3b8" stroke="#fff" stroke-width="5"/><ellipse cx="50" cy="46" rx="14" ry="18" fill="#d9c28a"/><ellipse cx="50" cy="146" rx="14" ry="18" fill="#d9c28a"/><path d="M82 66 H150 M82 92 H150 M82 118 H122" stroke="#8a5a2b" stroke-width="7" stroke-linecap="round"/><path d="M130 160 L126 190 L140 180 L154 190 L150 160Z" fill="#FFD21F"/>'
S['oil_lamp']='<path d="M40 130 Q40 100 80 100 H150 Q172 100 184 84 Q180 124 150 142 Q130 156 100 156 Q40 156 40 130Z" fill="#d9a21f" stroke="#fff" stroke-width="5"/><path d="M60 156 H140 V172 H60Z" fill="#b5821a"/><path d="M60 100 Q60 86 76 86" stroke="#fff" stroke-width="6" fill="none"/><path d="M38 96 C30 78 36 66 46 56 C54 70 56 84 52 96Z" fill="#ff9a3c"/><circle cx="46" cy="76" r="48" fill="#FFD21F" opacity=".15"/>'
S['oil_lamp_off']='<path d="M40 130 Q40 100 80 100 H150 Q172 100 184 84 Q180 124 150 142 Q130 156 100 156 Q40 156 40 130Z" fill="#6a6478" stroke="#fff" stroke-width="5"/><path d="M60 156 H140 V172 H60Z" fill="#4a4558"/><path d="M60 100 Q60 86 76 86" stroke="#fff" stroke-width="6" fill="none"/><path d="M46 96 Q44 84 52 76" stroke="#9a93b8" stroke-width="5" fill="none" stroke-dasharray="4 6" stroke-linecap="round"/>'
S['pages_stack']='<rect x="46" y="50" width="108" height="126" rx="8" fill="#9a93b8"/><rect x="38" y="38" width="108" height="126" rx="8" fill="#c9bfe0"/><rect x="30" y="26" width="108" height="126" rx="8" fill="#fff"/><path d="M48 56 H120 M48 80 H120 M48 104 H120 M48 128 H96" stroke="#8a3a56" stroke-width="6" stroke-linecap="round"/><text x="164" y="60" font-size="56" fill="#FFD21F" font-family="FreeSerif" font-weight="bold" text-anchor="middle">؟</text>'
S['quill']='<path d="M170 20 C120 30 80 70 60 130 L76 142 C110 120 150 80 170 20Z" fill="#fff"/><path d="M60 130 L28 178" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/><path d="M90 108 L120 96 M80 128 L116 112" stroke="#c9bfe0" stroke-width="5"/><rect x="104" y="150" width="68" height="34" rx="8" fill="#2a2150" stroke="#fff" stroke-width="5"/><rect x="118" y="140" width="40" height="14" rx="4" fill="#4a3a8a"/>'
S['key_gold']='<circle cx="62" cy="100" r="40" fill="none" stroke="#FFD21F" stroke-width="18"/><path d="M100 100 H182" stroke="#FFD21F" stroke-width="18" stroke-linecap="round"/><path d="M150 100 V132 M174 100 V122" stroke="#FFD21F" stroke-width="16" stroke-linecap="round"/><circle cx="62" cy="100" r="62" fill="#FFD21F" opacity=".12"/>'
S['book_gem']='<path d="M16 76 Q58 56 100 76 V176 Q58 156 16 176Z" fill="#fff"/><path d="M100 76 Q142 56 184 76 V176 Q142 156 100 176Z" fill="#f4e3b8"/><path d="M32 100 H84 M32 120 H84 M116 100 H168" stroke="#8a5a2b" stroke-width="5"/><path d="M100 18 L130 40 L118 70 H82 L70 40Z" fill="#7fc4ff" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><path d="M70 40 H130 M100 18 L88 70 M100 18 L112 70" stroke="#fff" stroke-width="3" opacity=".8"/>'
S['gate_book']='<rect x="22" y="24" width="12" height="160" rx="5" fill="#8a5a2b"/><rect x="166" y="24" width="12" height="160" rx="5" fill="#8a5a2b"/><path d="M34 40 H166 M34 84 H166 M34 128 H166" stroke="#c9965a" stroke-width="10" stroke-linecap="round"/><path d="M62 24 V176 M100 24 V176 M138 24 V176" stroke="#c9965a" stroke-width="8"/><rect x="82" y="92" width="36" height="32" rx="8" fill="#FFD21F"/><path d="M90 92 V80 Q100 66 110 80 V92" stroke="#FFD21F" stroke-width="7" fill="none"/>'
S['balloon']='<path d="M100 20 C150 20 168 62 150 100 C140 120 118 130 100 134 C82 130 60 120 50 100 C32 62 50 20 100 20Z" fill="#ff8a4a"/><path d="M100 134 L92 148 H108Z" fill="#c4622a"/><path d="M100 148 Q86 166 100 178 Q114 190 100 200" stroke="#fff" stroke-width="5" fill="none"/><path d="M76 44 Q86 36 98 38" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".7" fill="none"/><path d="M166 40 L184 28 M172 70 L194 70 M162 98 L180 110" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/>'
S['tag_label']='<path d="M24 100 L88 36 H176 V164 H88Z" fill="#c9bfe0" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><circle cx="86" cy="100" r="12" fill="#2a2150"/><path d="M112 76 H156 M112 100 H156 M112 124 H146" stroke="#8a3a56" stroke-width="7" stroke-linecap="round"/><path d="M60 100 Q40 150 70 184" stroke="#fff" stroke-width="5" fill="none" stroke-dasharray="6 8" stroke-linecap="round"/>'
S['megaphone']='<path d="M30 80 H70 L150 34 V166 L70 120 H30Z" fill="#fff"/><rect x="40" y="120" width="30" height="46" rx="8" fill="#c9bfe0"/><path d="M166 70 Q190 100 166 130" stroke="#FFD21F" stroke-width="9" fill="none" stroke-linecap="round"/><path d="M178 48 Q214 100 178 152" stroke="#FFD21F" stroke-width="7" fill="none" stroke-linecap="round" opacity=".6"/>'
S['stairs']='<path d="M20 180 H180 V148 H146 V114 H112 V80 H78 V46 H44 V180Z" fill="#c9bfe0" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M28 120 L90 56 M70 52 L96 54 L94 80" stroke="#FFD21F" stroke-width="10" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
S['books_stack']='<rect x="24" y="144" width="152" height="32" rx="6" fill="#2f7d5a" stroke="#fff" stroke-width="5"/><rect x="38" y="108" width="128" height="34" rx="6" fill="#d1243a" stroke="#fff" stroke-width="5"/><rect x="30" y="72" width="136" height="34" rx="6" fill="#3a6fd6" stroke="#fff" stroke-width="5"/><rect x="50" y="38" width="108" height="32" rx="6" fill="#FFD21F" stroke="#fff" stroke-width="5"/><path d="M52 160 H148 M58 124 H140 M46 88 H140" stroke="#fff" stroke-width="4" opacity=".7"/>'
S['heart_sprout']='<path d="M100 176 C20 116 28 44 72 44 C90 44 100 60 100 60 C100 60 110 44 128 44 C172 44 180 116 100 176Z" fill="#e0526e" stroke="#fff" stroke-width="6"/><path d="M100 150 V104" stroke="#fff" stroke-width="7" stroke-linecap="round"/><path d="M100 118 C76 118 66 100 70 84 C90 86 102 98 100 118Z M100 112 C124 112 134 94 130 78 C110 80 98 92 100 112Z" fill="#3fbf7f"/>'
S['summit']='<path d="M10 176 L84 50 L112 100 L132 70 L190 176Z" fill="#8f87b0" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M84 50 L68 78 L84 72 L98 80Z" fill="#fff"/><path d="M30 164 Q64 130 96 112 Q130 96 148 70" stroke="#FFD21F" stroke-width="9" fill="none" stroke-linecap="round" stroke-dasharray="2 14"/><circle cx="150" cy="66" r="10" fill="#FFD21F"/>'
S['roots']='<path d="M100 20 V80" stroke="#8a5a2b" stroke-width="12" stroke-linecap="round"/><circle cx="100" cy="46" r="38" fill="#3fbf7f"/><circle cx="68" cy="62" r="24" fill="#2fae6e"/><circle cx="134" cy="62" r="24" fill="#2fae6e"/><path d="M10 84 H190" stroke="#fff" stroke-width="6" stroke-linecap="round"/><path d="M100 84 V150 M100 110 Q70 120 56 150 M100 120 Q130 128 148 156 M100 150 Q96 172 80 188 M100 150 Q108 174 124 190" stroke="#c9965a" stroke-width="9" fill="none" stroke-linecap="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P='''P=[
(0,1.37,[["وَاحِدٌ مِنْ أَقْبَحِ",0],["الْعِبَارَاتِ",1]],'bad_bubble'),
(1.37,2.50,[["الَّتِي أَغْلَبُنَا",0],["يَسْمَعُهَا:",1]],'waves!'),
(2.73,3.95,[["«لَا تَتَعَمَّقْ",1],["بِالدِّينِ»",1]],'no_depth'),
(4.22,6.28,[["طَيِّبْ، وَاللَّهُ عَزَّ وَجَلَّ",0],["لَمَّا قَالَ:",1]],'verse_scroll!'),
(6.495,7.96,[["«هَلْ يَسْتَوِي",0],["الَّذِينَ يَعْلَمُونَ",1]],'oil_lamp'),
(7.965,9.09,[["وَالَّذِينَ",0],["لَا يَعْلَمُونَ»",1]],'oil_lamp_off!'),
(9.28,10.41,[["وَغَيْرُهَا مِنَ",0],["الْآيَاتِ؟",1]],'pages_stack'),
(10.635,13.655,[["طَيِّبْ، وَكَلَامُ النَّبِيِّ",0],["عَلَيْهِ الصَّلَاةُ وَالسَّلَامُ",1],["الَّذِي قَالَ فِيهِ:",0]],'quill'),
(13.9,15.35,[["«مَنْ يُرِدِ اللَّهُ",0],["بِهِ خَيْرًا",1]],'key_gold!'),
(15.35,16.51,[["يُفَقِّهْهُ",1],["فِي الدِّينِ»",0]],'book_gem'),
(16.66,18.06,[["مَا بِدَهُمْ إِيَّاكَ",0],["تَعَلَّمْ دِينَكَ",1]],'gate_book!'),
(18.065,19.38,[["عَلَى شَانْ لَا",0],["تُخَرِّبْ جَوْهُمْ",1]],'balloon'),
(19.385,21.365,[["عَلَى شَانْ لَا تَصِيرَ",0],["مُتَشَدِّدًا بِنَظَرِهِمْ",1]],'tag_label!'),
(21.365,22.34,[["وَلَا تَصِيرَ",0],["تَنْصَحْ،",1]],'megaphone'),
(22.45,23.73,[["وَالْوَاحِدُ كُلَّ مَا",0],["تَعَمَّقَ",1]],'stairs!'),
(23.73,24.935,[["وَتَعَلَّمَ أَكْثَرَ",0],["بِدِينِهِ،",1]],'books_stack'),
(25.10,26.40,[["زَادَتْ حِكْمَتُهُ",0],["وَرَحْمَتُهُ",1]],'heart_sprout!'),
(26.405,27.28,[["وَارْتَفَعَتْ",0],["مَنْزِلَتُهُ",1]],'summit'),
(27.28,28.435,[["عِنْدَ اللَّهِ",0],["عَزَّ وَجَلَّ،",1]],None),
(28.61,29.58,[["فَاتَعَمَّقْ",1],["بِدِينِكَ.",0]],'roots'),
(30.33,31.33,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["﴿قُلْ هَلْ يَسْتَوِي الَّذِينَ يَعْلَمُونَ وَالَّذِينَ لَا يَعْلَمُونَ﴾",1],["الزمر: ٩  ·  ذِكْرَى",0]]
'''
FXm={'bad_bubble':'thud','waves':'swish','no_depth':'click','verse_scroll':'rustle','oil_lamp':'pop','oil_lamp_off':'click','pages_stack':'rustle','quill':'tick','key_gold':'click','book_gem':'pop','gate_book':'gavel','balloon':'pop','tag_label':'tick','megaphone':'swish','stairs':'tick','books_stack':'thud','heart_sprout':'pop','summit':'swish','roots':'drop'}
keys=re.findall(r"\],(?:'([a-z_0-9]+)!?'|None)\),",P)
FX=[FXm.get(k,'swish') if k else 'swish' for k in keys]+['thud']
P+=f"FX={FX!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,2.50,2.73,9.09,9.28,10.41,10.635,13.655,13.9,16.51,16.66,22.34,22.45,24.935,25.10,28.435,28.61,29.58,30.33,31.33]
    A=[0.09,1.79,2.43,7.6,7.92,8.82,9.37,11.51,11.83,14.0,14.05,19.02,19.31,21.36,21.79,24.52,24.89,25.73,27.34,27.71]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n    T=.*?\n    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build26.py','w').write(s)
y,x=np.mgrid[0:2304,0:1296]
d=(y/2304)[...,None]
a=np.array([22,34,48])[None,None]*(1-d)+np.array([58,28,40])[None,None]*d
g=np.exp(-(((x-1296*0.25)/(1296*0.5))**2+((y-2304*0.7)/(2304*0.2))**2))[...,None]
a=a+g*np.array([200,140,90])[None,None]*0.2
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg19.png')
