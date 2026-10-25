import re,numpy as np
from PIL import Image
s=open('build31.py').read()
s=s.replace("1666481e*.mp3","39527d7a*.mp3").replace("'waswas.mp4'","'shaykh.mp4'").replace("c/bg23.png","c/bg24.png")
s=s.replace("d=(i+1)%4","d=(i+3)%4").replace("d=(i+1)%3","d=(i+2)%3")
s=s.replace("c/streak2.png","c/streak.png")
s=s.replace("overlay=x=0:y='1950-2500*min(1,max(0,(t-{a_:.3f})/0.5))':eof_action=pass","overlay=x='1250-1950*min(1,max(0,(t-{a_:.3f})/0.45))':y=0:eof_action=pass")
S={}
S['man_back']='<circle cx="100" cy="52" r="26" fill="#d8cbb8"/><path d="M56 190 L64 96 Q100 76 136 96 L144 190Z" fill="#fff" stroke="#c9bfe0" stroke-width="4"/><path d="M100 84 V190" stroke="#c9bfe0" stroke-width="3"/><path d="M78 74 Q100 120 122 74" fill="none" stroke="#8a5a2b" stroke-width="9" stroke-linecap="round"/>'
S['mic_stand']='<rect x="76" y="20" width="48" height="84" rx="24" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><path d="M84 46 H116 M84 62 H116 M84 78 H116" stroke="#2a2150" stroke-width="4" opacity=".6"/><path d="M52 90 A48 48 0 0 0 148 90" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/><path d="M100 138 V178 M66 182 H134" stroke="#fff" stroke-width="9" stroke-linecap="round"/>'
S['weight_block']='<path d="M56 60 H144 L172 176 H28Z" fill="#6b7a8f" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><circle cx="100" cy="42" r="18" fill="none" stroke="#fff" stroke-width="9"/><rect x="62" y="104" width="76" height="26" rx="6" fill="#fff" opacity=".25"/>'
S['label_tag']='<path d="M20 60 Q20 40 40 40 H104 L184 100 L104 160 H40 Q20 160 20 140Z" fill="#FFD21F" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><circle cx="50" cy="100" r="11" fill="#2a2150"/><path d="M80 82 H128 M80 100 H140 M80 118 H118" stroke="#5a3b10" stroke-width="6" stroke-linecap="round"/>'
S['umbrella_sun']='<path d="M20 100 A80 80 0 0 1 180 100Z" fill="#ff8a4a" stroke="#fff" stroke-width="5"/><path d="M100 100 V176 Q100 192 118 188" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round"/><path d="M20 100 Q60 80 100 100 Q140 80 180 100" fill="none" stroke="#fff" stroke-width="4" opacity=".7"/><circle cx="168" cy="36" r="18" fill="#FFD21F"/>'
S['backpack']='<rect x="46" y="44" width="108" height="130" rx="30" fill="#3a6fd6" stroke="#fff" stroke-width="6"/><path d="M70 44 Q70 14 100 14 Q130 14 130 44" fill="none" stroke="#fff" stroke-width="9"/><rect x="66" y="108" width="68" height="46" rx="12" fill="#2a4a96" stroke="#fff" stroke-width="4"/><path d="M80 82 H120" stroke="#fff" stroke-width="7" stroke-linecap="round"/>'
S['chat_two']='<path d="M14 30 H116 Q126 30 126 40 V88 Q126 98 116 98 H70 L40 126 V98 H24 Q14 98 14 88V40Q14 30 24 30Z" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><path d="M84 104 H176 Q188 104 188 114 V152 Q188 162 176 162 H162 V184 L136 162 H84 Q72 162 72 152 V114 Q72 104 84 104Z" fill="#7fd1c7" stroke="#fff" stroke-width="5"/><path d="M34 54 H106 M34 72 H90" stroke="#2a2150" stroke-width="6" stroke-linecap="round"/>'
S['note_paper']='<path d="M30 26 H170 V150 L132 186 H30Z" fill="#FFD21F" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><path d="M132 186 V150 H170Z" fill="#d8a800"/><path d="M52 66 H146 M52 92 H146 M52 118 H112" stroke="#5a3b10" stroke-width="7" stroke-linecap="round"/>'
S['qmark']='<circle cx="100" cy="100" r="82" fill="#4a3a6a" stroke="#c9bfe0" stroke-width="6"/><path d="M68 78 Q68 44 100 44 Q134 44 134 76 Q134 98 108 110 Q100 116 100 130" fill="none" stroke="#fff" stroke-width="16" stroke-linecap="round"/><circle cx="100" cy="158" r="10" fill="#fff"/>'
S['crown_plain']='<path d="M26 150 L18 66 L66 104 L100 50 L134 104 L182 66 L174 150Z" fill="#FFD21F" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><rect x="26" y="150" width="148" height="24" rx="8" fill="#d8a800" stroke="#fff" stroke-width="5"/><circle cx="18" cy="62" r="9" fill="#fff"/><circle cx="100" cy="46" r="9" fill="#fff"/><circle cx="182" cy="62" r="9" fill="#fff"/>'
S['phone_screen']='<rect x="52" y="14" width="96" height="172" rx="18" fill="#1a1230" stroke="#fff" stroke-width="6"/><rect x="62" y="34" width="76" height="110" rx="6" fill="#3a6fd6"/><path d="M80 70 L116 90 L80 112Z" fill="#fff"/><circle cx="100" cy="166" r="8" fill="#fff"/>'
S['chart_up']='<path d="M24 24 V176 H176" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/><path d="M36 152 L74 112 L104 132 L168 52" fill="none" stroke="#7fd1c7" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/><path d="M168 52 L140 56 M168 52 L164 80" stroke="#7fd1c7" stroke-width="10" stroke-linecap="round"/>'
S['quote_marks']='<path d="M26 120 Q26 62 70 52 L74 70 Q50 78 52 100 H78 V150 H26Z" fill="#FFD21F" stroke="#fff" stroke-width="4"/><path d="M110 120 Q110 62 154 52 L158 70 Q134 78 136 100 H162 V150 H110Z" fill="#FFD21F" stroke="#fff" stroke-width="4"/>'
S['pillar_four']='<rect x="78" y="40" width="44" height="130" rx="6" fill="#d8cbb8" stroke="#fff" stroke-width="5"/><rect x="64" y="26" width="72" height="18" rx="5" fill="#c9965a"/><rect x="60" y="170" width="80" height="16" rx="5" fill="#c9965a"/><circle cx="30" cy="150" r="14" fill="#c9bfe0"/><circle cx="30" cy="100" r="14" fill="#c9bfe0"/><circle cx="170" cy="150" r="14" fill="#c9bfe0"/><circle cx="170" cy="100" r="14" fill="#c9bfe0"/>'
S['footprints']='<path d="M50 150 Q38 134 46 110 Q58 104 66 120 Q70 140 62 156Z" fill="#fff"/><path d="M104 108 Q92 92 100 68 Q112 62 120 78 Q124 98 116 114Z" fill="#fff" opacity=".8"/><path d="M152 66 Q142 52 148 34 Q158 30 164 42 Q166 56 160 70Z" fill="#fff" opacity=".6"/><circle cx="52" cy="102" r="5" fill="#fff"/><circle cx="108" cy="60" r="5" fill="#fff" opacity=".8"/>'
S['seedling']='<path d="M100 186 V104" stroke="#7fd1c7" stroke-width="10" stroke-linecap="round"/><path d="M100 120 Q52 124 40 70 Q92 66 100 120Z" fill="#5fbf7a" stroke="#fff" stroke-width="4"/><path d="M100 100 Q148 104 160 50 Q108 46 100 100Z" fill="#7fd1c7" stroke="#fff" stroke-width="4"/><path d="M40 186 H160 Q150 160 100 160 Q50 160 40 186Z" fill="#8a5a2b" stroke="#fff" stroke-width="4"/>'
S['podium']='<rect x="68" y="76" width="64" height="104" rx="4" fill="#FFD21F" stroke="#fff" stroke-width="5"/><rect x="8" y="112" width="60" height="68" rx="4" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><rect x="132" y="130" width="60" height="50" rx="4" fill="#d8cbb8" stroke="#fff" stroke-width="5"/><circle cx="100" cy="44" r="18" fill="#fff" opacity=".9"/>'
S['clipboard']='<rect x="40" y="26" width="120" height="156" rx="12" fill="#d8cbb8" stroke="#fff" stroke-width="5"/><rect x="72" y="14" width="56" height="26" rx="8" fill="#6b7a8f" stroke="#fff" stroke-width="4"/><path d="M62 78 H138 M62 104 H138 M62 130 H110" stroke="#5a3b10" stroke-width="7" stroke-linecap="round"/><path d="M62 154 H92" stroke="#7fd1c7" stroke-width="7" stroke-linecap="round"/>'
S['school_bldg']='<path d="M20 90 L100 40 L180 90Z" fill="#c9965a" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><rect x="28" y="90" width="144" height="86" fill="#d8cbb8" stroke="#fff" stroke-width="5"/><rect x="82" y="124" width="36" height="52" fill="#3a2a50"/><rect x="44" y="108" width="26" height="26" fill="#6fc3ff"/><rect x="130" y="108" width="26" height="26" fill="#6fc3ff"/><path d="M100 40 V16 H122 V28 H100" fill="#ff8a4a" stroke="#fff" stroke-width="3"/>'
S['chalkboard']='<rect x="20" y="30" width="160" height="110" rx="8" fill="#1f4a3c" stroke="#c9965a" stroke-width="9"/><path d="M42 62 H120 M42 88 H150 M42 114 H100" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity=".85"/><path d="M60 140 L48 186 M140 140 L152 186" stroke="#c9965a" stroke-width="8" stroke-linecap="round"/>'
S['gift_plain']='<rect x="30" y="86" width="140" height="92" rx="8" fill="#ff8a8a" stroke="#fff" stroke-width="5"/><rect x="22" y="62" width="156" height="30" rx="8" fill="#ffb0b0" stroke="#fff" stroke-width="5"/><rect x="88" y="62" width="24" height="116" fill="#FFD21F"/><path d="M100 62 Q60 20 76 48 Q84 62 100 62 Q116 62 124 48 Q140 20 100 62Z" fill="#FFD21F"/>'
S['stairs_up']='<path d="M16 180 H60 V144 H100 V108 H140 V72 H184 V180Z" fill="#c9bfe0" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><path d="M40 120 L92 68 M92 68 H64 M92 68 V96" fill="none" stroke="#FFD21F" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>'
S['balloon_big']='<path d="M100 14 C150 14 176 56 164 100 C154 134 126 150 108 152 L116 170 H84 L92 152 C74 150 46 134 36 100 C24 56 50 14 100 14Z" fill="#ff8a4a" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M70 48 Q54 70 62 94" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round" opacity=".7"/><path d="M100 170 Q88 184 104 196" fill="none" stroke="#fff" stroke-width="4"/>'
S['bad_apple']='<path d="M100 56 C60 30 20 66 34 118 C44 158 72 186 100 176 C128 186 156 158 166 118 C180 66 140 30 100 56Z" fill="#8a9a4a" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M100 56 Q98 34 116 20" fill="none" stroke="#8a5a2b" stroke-width="9" stroke-linecap="round"/><circle cx="76" cy="110" r="12" fill="#5a3b10"/><circle cx="124" cy="132" r="9" fill="#5a3b10"/><circle cx="108" cy="92" r="7" fill="#5a3b10"/>'
S['cracked_heart']='<path d="M100 172 C30 120 20 70 52 50 C76 36 96 52 100 66 C104 52 124 36 148 50 C180 70 170 120 100 172Z" fill="#6b4a5a" stroke="#fff" stroke-width="6"/><path d="M104 56 L88 90 L112 106 L94 140" fill="none" stroke="#fff" stroke-width="7" stroke-linejoin="round" stroke-linecap="round"/>'
S['circle_seated']='<g fill="#d8cbb8"><circle cx="100" cy="30" r="14"/><circle cx="160" cy="62" r="14"/><circle cx="160" cy="130" r="14"/><circle cx="100" cy="162" r="14"/><circle cx="40" cy="130" r="14"/><circle cx="40" cy="62" r="14"/></g><g fill="#c9bfe0" opacity=".85"><path d="M82 52 Q100 42 118 52 L112 70 H88Z"/><path d="M142 84 Q160 74 178 84 L172 102 H148Z"/><path d="M142 150 Q160 140 178 150 L172 168 H148Z"/><path d="M82 184 Q100 174 118 184 L112 196 H88Z"/><path d="M22 150 Q40 140 58 150 L52 168 H28Z"/><path d="M22 84 Q40 74 58 84 L52 102 H28Z"/></g><circle cx="100" cy="100" r="16" fill="#FFD21F"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0,2.1,[["مُو كُلُّ مَنْ طَوَّلَ لِحْيَةً",0],["أَصْبَحَ شَيْخًا،",1]],'man_back!'),
(2.26,5.15,[["مُو كُلُّ شَخْصٍ يَخْرُجُ",0],["وَيَتَكَلَّمُ بِالدِّينِ",0],["يُسَمَّى شَيْخًا،",1]],'mic_stand'),
(5.32,8.06,[["كَلِمَةُ الشَّيْخِ هَذِهِ ثَقِيلَةٌ",0],["لَهَا مَقَامُهَا وَلَهَا وَزْنُهَا،",1]],'weight_block!'),
(8.2,10.15,[["فَلَا تُطْلَقُ عَلَى كُلِّ",0],["مَنْ هَبَّ وَدَبَّ.",1]],'label_tag'),
(10.43,13.56,[["لِمَاذَا يُنَادَى شَابٌّ",0],["لَا يَتَجَاوَزُ الثَّامِنَ عَشَرَ",1]],'umbrella_sun!'),
(13.68,15.34,[["بِكَلِمَةِ شَيْخٍ",1],["فِي النَّادِي الصَّيْفِيِّ؟",0]],None),
(15.54,19.2,[["وَلِمَاذَا يُنَادَى مَنْ لَا يَتَجَاوَزُ",0],["الرَّابِعَ عَشَرَ بِكَلِمَةِ شَيْخٍ؟",1]],'backpack'),
(19.43,21.57,[["اعْتَدْنَا عَلَى ذَلِكَ",0],["يَا دُكْتُورَ عَبْدِ الرَّحْمَنِ،",1]],'chat_two!'),
(21.73,24.71,[["خَلَاصٌ نُشِئْنَا بِأَنَّهُ",0],["شَيْخُ فُلَانٍ، شَيْخُ فُلَانٍ،",1]],'label_tag!'),
(24.89,27.35,[["مُمْتَازٌ. شَيْخُ فُلَانٍ هَذَا",0],["أَرَدْنَا أَنْ نَنْصَحَهُ،",1]],'note_paper'),
(27.56,30.29,[["سَيَسْتَمِعُ لِلنَّصِيحَةِ",0],["صَارَ شَيْخًا، كَيْفَ سَيَنْتَصِحُ؟",1]],'qmark!'),
(30.43,33.45,[["أَنْتُمْ سَمَّيْتُمُوهُ شَيْخًا،",1],["هَذَا بَعْدَ قَلِيلٍ",0]],'crown_plain'),
(33.72,38.1,[["إِذَا تَصَدَّرَ عَلَى مَوْقَعٍ رَقْمِيٍّ",0],["وَلَا صَفْحَةٍ رَقْمِيَّةٍ",0],["وَلَا مَقْطَعٍ مُعَيَّنٍ",1]],'phone_screen!'),
(38.21,40.4,[["وَصَارَ عِنْدَهُ مُشَاهَدَةٌ",0],["الشَّيْخُ فُلَانٌ،",1]],'chart_up'),
(40.64,42.14,[["مَنْ سَيَسْتَطِيعُ",0],["أَنْ يَنْصَحَهُ؟",1]],None),
(42.34,45.5,[["لِمَنْ سَيَسْتَطِيعُ هُوَ أَنْ يُنْصِتَ",0],["وَأَنْ يَقْبَلَ نَصِيحَتَهُ؟",1]],'door_open!'),
(45.68,46.67,[["أَحَدُ الصَّالِحِينَ",1],["يَقُولُ:",0]],'quote_marks'),
(46.67,50.36,[["كَانَ إِذَا اجْتَمَعَ حَوْلَهُ أَرْبَعَةٌ",0],["وَهُوَ إِلَى سَارِيَةٍ فِي الْمَسْجِدِ",1]],'pillar_four!'),
(50.51,54.0,[["قَامَ عَنْهُمْ يَخْشَى عَلَى نَفْسِهِ",0],["مَا يُسَمَّى حُبَّ الرِّئَاسَةِ وَالشُّهْرَةِ،",1]],'footprints'),
(54.17,57.95,[["وَنَحْنُ نَزْرَعُ فِي بَعْضِ طُلَّابِنَا",0],["مِنَ الْمُتَطَوِّعِينَ وَالْمُنَسِّقِينَ",1]],'seedling!'),
(58.19,61.07,[["وَالْمُرَبِّينَ هَذَا الْحُبَّ",0],["لِلرِّئَاسَةِ وَالشُّهْرَةِ",1]],'podium'),
(61.07,64.14,[["دُونَ أَنْ نَقْصِدَ بِكُلِّ بَرَاءَةٍ",0],["نَصِيحَةً لِلْقَائِمِينَ",1]],'clipboard!'),
(64.14,67.64,[["عَلَى الْمَحَاضِنِ التَّرْبَوِيَّةِ",0],["وَالْمَرَاكِزِ،",1]],'school_bldg'),
(67.64,71.16,[["عَلِّمُوا الطُّلَّابَ أَنْ يُنَادُوا",0],["مُرَبِّيَهُمْ مَثَلًا بِكَلِمَةِ أُسْتَاذٍ،",1]],'chalkboard!'),
(71.16,72.22,[["كَلِمَةِ مُعَلِّمٍ،",1]],None),
(72.22,74.41,[["دَعُوا كَلِمَةَ شَيْخٍ",0],["إِلَى مَنْ يَسْتَحِقُّهَا،",1]],'gift_plain'),
(74.41,76.63,[["أَنَا أَقُولُ لِلطَّالِبِ",0],["لَا تُنَادِنِي شَيْخًا،",1]],'bubble_dots!'),
(76.63,80.65,[["الشَّيْخُ هَذَا أَرْقَى مَرْتَبَةً",0],["مِنْ مُعَلِّمِكَ عَبْدِ الرَّحْمَنِ ذَاكِرًا",0],["وَلَا مِنْ غَيْرِهِ،",1]],'stairs_up'),
(80.84,82.01,[["نَصِيحَةٌ حَقِيقِيَّةٌ،",1]],'heart_plain'),
(82.01,84.085,[["لَا تُرَبُّوا هَذِهِ الْأَنَا",1],["وَتُعَظِّمُوهَا",0]],'balloon_big!'),
(84.085,87.11,[["مِنْ خِلَالِ مُسَمَّيَاتٍ",0],["لِمُجَرَّدِ أَنَّكُمُ اعْتَدْتُمْ عَلَيْهَا،",1]],'label_tag'),
(87.11,90.0,[["رَأَيْنَا بَعْضَ مُنْتَجَاتِهَا السَّيِّئَةِ",0],["وَمَا زِلْنَا نَرَاهَا",1]],'bad_apple!'),
(90.0,91.575,[["فِي كَثِيرِينَ مِنَ",0],["الْمُتَصَدِّرِينَ",1]],None),
(91.575,93.22,[["الَّذِينَ تَمْلَؤُهُمْ",0],["أَمْرَاضُ الْقُلُوبِ",1]],'cracked_heart'),
(93.22,94.9,[["مِنَ الْكِبْرِ وَالْعُجْبِ",0],["وَالْغُرُورِ،",1]],None),
(94.9,96.1,[["اتَّقُوا اللَّهَ فِيهِمْ،",1]],'shield_plain'),
(96.1,97.07,[["ابْدَءُوا بِأَنَا،",1]],None),
(97.07,98.1,[["أَنَا مُشْ شَيْخٌ،",1]],None),
(98.1,98.89,[["السَّلَامُ عَلَيْكُمْ.",0]],None),
(98.89,99.92,[],'circle_seated'),
(99.92,100.89,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["اتَّقُوا اللَّهَ فِيهِمْ،  ابْدَءُوا بِأَنَا",1],["ذِكْرَى",0]]
"""
n=P.count("\n(")
FXc=['rustle','tick','thud','click','pop','swish','pop','tick','pop','rustle','tick','pop','click','swish','tick','rustle','pop','rustle','tick','rustle','tick','rustle','tick','rustle','pop','swish','pop','thud','rustle','pop','pop','swish','pop','swish','thud','rustle','swish','thud','pop','swish','tick','rustle','pop','swish','pop','swish']
print('cards',n)
FXc=(FXc*2)[:n+1]
P+=f"FX={FXc!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,2.10,2.26,4.22,4.38,5.15,5.32,10.15,10.43,15.34,15.54,19.2,19.43,21.57,21.73,24.71,24.89,27.35,27.56,33.45,33.72,35.48,35.8,39.42,39.63,40.4,40.64,42.14,42.34,45.5,45.68,54.0,54.17,62.77,63.24,65.34,65.81,72.01,72.22,80.65,80.84,81.84,82.01,86.83,87.11,94.69,94.9,98.89,99.92,100.89]
    A=[0.09,1.97,2.21,4.21,4.41,5.10,5.36,10.1,10.45,16.73,16.97,20.14,20.54,22.35,22.77,25.54,25.67,28.19,28.79,34.18,34.59,35.99,36.15,39.43,39.7,40.53,40.84,42.51,42.64,45.3,45.7,53.81,54.15,62.09,62.72,64.67,65.14,71.25,71.61,79.73,79.93,80.97,81.03,86.1,86.61,94.09,94.61,97.5,99.84,100.3]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build32.py','w').write(s)
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W];t=yy/H
c0=np.array([26,12,24]);c1=np.array([92,48,52])
img=c0*(1-t[...,None])+c1*t[...,None]
g=np.exp(-(((xx-W*0.5)/(W*0.55))**2+((yy-H*0.4)/(H*0.25))**2))
img=img+g[...,None]*np.array([50,28,16])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg24.png')
