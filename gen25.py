import re,numpy as np
from PIL import Image
s=open('build24.py').read()
s=s.replace("0e5f744d*.mp3","66ebed12*.mp3").replace("bg17.png","bg18.png").replace("'rai.mp4'","'mawt.mp4'").replace("d=(3*i+2)%4","d=(i+1)%4").replace("d=(2*i+2)%3","d=(i+2)%3")
S={}
S['photo_frame']='<rect x="30" y="24" width="140" height="152" rx="10" fill="#4a4358" stroke="#FFD21F" stroke-width="9"/><rect x="48" y="42" width="104" height="116" rx="4" fill="#9a93b8"/><circle cx="100" cy="86" r="22" fill="#e8e4f4"/><path d="M60 158 Q60 112 100 112 Q140 112 140 158Z" fill="#e8e4f4"/><path d="M130 24 L170 64 V24Z" fill="#111"/>'
S['note_slash']='<ellipse cx="68" cy="150" rx="26" ry="20" fill="#fff"/><path d="M92 150 V44 L160 30 V120" stroke="#fff" stroke-width="12" fill="none" stroke-linecap="round"/><ellipse cx="138" cy="124" rx="26" ry="20" fill="#fff"/><path d="M26 176 L176 22" stroke="#ff4d4d" stroke-width="16" stroke-linecap="round"/>'
S['quote']='<circle cx="100" cy="100" r="82" fill="#FFD21F" opacity=".2"/><path d="M40 112 Q40 62 78 58 L80 76 Q60 80 62 100 H84 V146 H40Z M110 112 Q110 62 148 58 L150 76 Q130 80 132 100 H154 V146 H110Z" fill="#fff"/>'
S['hourglass_end']='<path d="M50 20 H150 M50 180 H150" stroke="#fff" stroke-width="12" stroke-linecap="round"/><path d="M60 24 H140 Q140 90 100 100 Q60 90 60 24Z" fill="#c9bfe0" opacity=".35" stroke="#fff" stroke-width="6"/><path d="M60 176 H140 Q140 118 100 100 Q60 118 60 176Z" fill="#FFD21F"/><path d="M100 96 V120" stroke="#FFD21F" stroke-width="5"/>'
S['rope_cut']='<path d="M10 100 Q40 80 70 100 L86 92" stroke="#d8b878" stroke-width="16" fill="none" stroke-linecap="round"/><path d="M190 100 Q160 120 130 100 L114 108" stroke="#d8b878" stroke-width="16" fill="none" stroke-linecap="round"/><path d="M88 78 L98 50 M112 150 L102 122 M98 100 L108 100" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/>'
S['well']='<path d="M40 186 V110 H160 V186Z" fill="#8a7f78" stroke="#fff" stroke-width="5"/><path d="M40 110 Q100 84 160 110" fill="#4a423e" stroke="#fff" stroke-width="5"/><path d="M50 110 V40 M150 110 V40 M44 40 H156" stroke="#8a5a2b" stroke-width="10" stroke-linecap="round"/><path d="M100 40 V72" stroke="#fff" stroke-width="5"/><path d="M88 72 H112 L108 94 H92Z" fill="#7fc4ff"/><path d="M60 140 Q80 130 100 140 T140 140" stroke="#7fc4ff" stroke-width="7" fill="none"/>'
S['book_glow']='<circle cx="100" cy="100" r="86" fill="#FFD21F" opacity=".16"/><path d="M20 70 Q60 52 100 70 V170 Q60 152 20 170Z" fill="#fff"/><path d="M100 70 Q140 52 180 70 V170 Q140 152 100 170Z" fill="#f4e3b8"/><path d="M36 94 H86 M36 114 H86 M36 134 H76 M114 94 H164 M114 114 H164" stroke="#8a5a2b" stroke-width="5"/><path d="M100 60 V16 M64 52 L50 24 M136 52 L150 24" stroke="#FFD21F" stroke-width="8" stroke-linecap="round"/>'
S['child_bubble']='<circle cx="60" cy="92" r="20" fill="#FFD21F"/><path d="M36 184 L44 118 H76 L84 184Z" fill="#FFD21F"/><path d="M96 30 H176 Q190 30 190 44 V84 Q190 98 176 98 H150 L128 118 V98 H96 Q82 98 82 84 V44 Q82 30 96 30Z" fill="#fff"/><circle cx="112" cy="64" r="7" fill="#c9bfe0"/><circle cx="136" cy="64" r="7" fill="#c9bfe0"/><circle cx="160" cy="64" r="7" fill="#c9bfe0"/>'
S['coins']='<ellipse cx="100" cy="150" rx="62" ry="20" fill="#d9a21f"/><rect x="38" y="120" width="124" height="30" fill="#FFD21F"/><ellipse cx="100" cy="120" rx="62" ry="20" fill="#ffe27a"/><ellipse cx="100" cy="92" rx="62" ry="20" fill="#d9a21f"/><rect x="38" y="62" width="124" height="30" fill="#FFD21F"/><ellipse cx="100" cy="62" rx="62" ry="20" fill="#ffe27a"/><path d="M100 50 V74" stroke="#8a5a2b" stroke-width="6" stroke-linecap="round"/>'
S['quran_gift']='<rect x="36" y="46" width="128" height="136" rx="10" fill="#2f7d5a" stroke="#fff" stroke-width="6"/><path d="M36 100 H164 M100 46 V182" stroke="#FFD21F" stroke-width="12"/><path d="M100 46 C60 4 40 40 100 46 C160 40 140 4 100 46Z" fill="#FFD21F"/>'
S['phone_note']='<rect x="52" y="14" width="96" height="172" rx="16" fill="#2a2a3a" stroke="#fff" stroke-width="7"/><ellipse cx="88" cy="132" rx="14" ry="11" fill="#FFD21F"/><path d="M100 132 V68 L128 62 V120" stroke="#FFD21F" stroke-width="8" fill="none" stroke-linecap="round"/><ellipse cx="116" cy="118" rx="14" ry="11" fill="#FFD21F"/><path d="M80 26 H120" stroke="#fff" stroke-width="5" stroke-linecap="round"/>'
S['phone_photo']='<rect x="40" y="14" width="96" height="172" rx="16" fill="#2a2a3a" stroke="#fff" stroke-width="7"/><rect x="54" y="40" width="68" height="76" rx="4" fill="#9a93b8"/><circle cx="88" cy="68" r="14" fill="#e8e4f4"/><path d="M60 116 Q60 88 88 88 Q116 88 116 116Z" fill="#e8e4f4"/><ellipse cx="160" cy="150" rx="16" ry="12" fill="#FFD21F"/><path d="M174 150 V96 L192 92" stroke="#FFD21F" stroke-width="8" fill="none" stroke-linecap="round"/>'
S['scale_q']='<path d="M100 30 V165 M60 170 H140" stroke="#fff" stroke-width="9" stroke-linecap="round"/><path d="M35 62 H165" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/><path d="M35 62 L18 112 H62Z M165 62 L148 112 H192Z" fill="none" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><text x="100" y="22" font-size="40" text-anchor="middle" fill="#FFD21F" font-family="FreeSerif" font-weight="bold">؟</text>'
S['check_shield']='<path d="M100 14 L172 40 V102 Q172 152 100 188 Q28 152 28 102 V40Z" fill="#2fae6e" stroke="#fff" stroke-width="7"/><path d="M64 100 L92 128 L140 68" stroke="#fff" stroke-width="16" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
S['spot_person']='<path d="M100 6 L50 186 H150Z" fill="#FFD21F" opacity=".25"/><circle cx="100" cy="82" r="20" fill="#fff"/><path d="M70 182 L78 110 H122 L130 182Z" fill="#fff"/><path d="M82 8 H118" stroke="#fff" stroke-width="8" stroke-linecap="round"/>'
S['heart_chain']='<path d="M70 120 C20 84 28 36 60 36 C74 36 70 52 70 52 C70 52 66 36 82 36 C112 36 120 84 70 120Z" fill="#e0526e" transform="translate(0 6)"/><path d="M130 30 H186 Q196 30 196 40 V74 Q196 84 186 84 H168 L152 100 V84 H130 Q120 84 120 74 V40 Q120 30 130 30Z" fill="#fff"/><path d="M134 50 H182 M134 66 H168" stroke="#8a3a56" stroke-width="5"/><path d="M20 160 H180" stroke="#c9bfe0" stroke-width="7" stroke-dasharray="4 14" stroke-linecap="round"/><circle cx="40" cy="160" r="10" fill="#FFD21F"/><circle cx="100" cy="160" r="10" fill="#fff"/><circle cx="160" cy="160" r="10" fill="#7fc4ff"/>'
S['carry_bag']='<circle cx="94" cy="46" r="18" fill="#fff"/><path d="M70 184 L78 74 H114 L122 184Z" fill="#fff"/><path d="M110 70 Q176 60 170 124 Q164 160 112 150Z" fill="#8a5a2b" stroke="#c9965a" stroke-width="5"/><path d="M138 70 Q146 58 156 70" stroke="#FFD21F" stroke-width="7" fill="none" stroke-linecap="round"/>'
S['two_bags']='<circle cx="52" cy="46" r="16" fill="#fff"/><path d="M32 150 L38 70 H66 L72 150Z" fill="#fff"/><path d="M60 78 Q98 76 94 126 Q88 150 62 144Z" fill="#8a5a2b" stroke="#c9965a" stroke-width="4"/><circle cx="148" cy="46" r="16" fill="#FFD21F"/><path d="M128 150 L134 70 H162 L168 150Z" fill="#FFD21F"/><path d="M156 78 Q194 76 190 126 Q184 150 158 144Z" fill="#6b4a2b" stroke="#c9965a" stroke-width="4"/><path d="M100 30 V176" stroke="#fff" stroke-width="6" stroke-dasharray="10 10" opacity=".7"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P='''P=[
(0,1.0,[["لَمَّا شَخْصٌ",0],["يَمُوتُ",1]],'photo_frame'),
(1.01,2.73,[["لَا تُنْزِلْ صُورَتَهُ",0],["مَعَ مُوسِيقَى",1]],'note_slash!'),
(2.77,3.58,[["نَبِيُّنَا",0],["قَالَ:",1]],'quote'),
(3.88,5.10,[["«إِذَا مَاتَ",0],["ابْنُ آدَمَ",1]],'hourglass_end!'),
(5.10,6.70,[["انْقَطَعَ عَمَلُهُ",0],["إِلَّا مِنْ ثَلَاثٍ:",1]],'rope_cut'),
(6.82,7.72,[["صَدَقَةٍ",0],["جَارِيَةٍ",1]],'well'),
(7.82,8.97,[["وَعِلْمٍ",0],["يُنْتَفَعُ بِهِ",1]],'book_glow!'),
(9.11,10.59,[["وَوَلَدٍ صَالِحٍ",0],["يَدْعُو لَهُ»",1]],'child_bubble'),
(10.74,11.95,[["بَدَلَ مَا",0],["تَتَصَدَّقُ عَنْهُ",1]],'coins!'),
(11.95,13.43,[["وَتَنْشُرُ قُرْآنًا",0],["وَتُهْدِيَ ثَوَابًا",1]],'quran_gift'),
(13.56,14.33,[["تُنْزِلُ",0],["أَغَانِي؟",1]],'phone_note'),
(14.88,17.58,[["طَيِّبْ، هَلْ لَوْ شَخْصٌ نَزّلَ",0],["أَغَانِيَ مَعَ صُوَرِ الْمَيِّتِ",1]],'phone_photo!'),
(17.70,18.73,[["هَلِ الْمَيِّتُ",0],["يَأْثَمُ؟",1]],'scale_q'),
(18.91,19.78,[["لَا،",0],["مَا يَأْثَمُ",1]],'check_shield'),
(19.95,21.28,[["اَلْإِثْمُ يَكُونُ",0],["عَلَى النَّاشِرِ",1]],'spot_person!'),
(21.28,23.51,[["وَيَكُونُ عَلَى كُلِّ شَخْصٍ",0],["تَفَاعَلَ مَعَ الْمَنْشُورِ",1]],'heart_chain'),
(23.67,24.63,[["لِأَنَّ اللَّهَ",0],["قَالَ:",1]],'parchment!'),
(26.43,27.05,[["وَلَا تَزِرُ",0],["وَازِرَةٌ",1]],'carry_bag'),
(27.79,28.58,[["وِزْرَ",0],["أُخْرَى",1]],'two_bags'),
(29.47,30.39,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["﴿وَلَا تَزِرُ وَازِرَةٌ وِزْرَ أُخْرَىٰ﴾",1],["الأنعام: ١٦٤  ·  ذِكْرَى",0]]
'''
FXm={'photo_frame':'thud','note_slash':'click','quote':'pop','hourglass_end':'clocktick','rope_cut':'click','well':'drop','book_glow':'rustle','child_bubble':'pop','coins':'tick','quran_gift':'rustle','phone_note':'click','phone_photo':'tick','scale_q':'swish','check_shield':'pop','spot_person':'swish','heart_chain':'pop','parchment':'rustle','carry_bag':'thud','two_bags':'gavel'}
keys=re.findall(r"\],'([a-z_0-9]+)!?'\),",P)+[None]
FX=[FXm.get(k,'swish') if k else 'swish' for k in keys]+['thud']
P+=f"FX={FX!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,1.0,1.01,2.73,2.77,6.70,6.82,7.72,7.82,8.97,9.11,10.59,10.74,13.43,13.56,14.33,14.88,17.58,17.70,18.73,18.91,19.78,19.95,23.51,23.67,24.63,26.43,27.05,27.79,28.58,29.47,30.39]
    A=[0.24,0.94,1.32,2.63,3.04,5.34,5.7,7.74,7.9,9.2,9.52,10.62,10.79,12.03,12.3,13.09,13.95,15.88,16.13,16.87,17.15,17.86,18.06,20.04,20.31,20.99,24.66,26.12,26.28,26.91,27.51,28.59]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n    T=.*?\n    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build25.py','w').write(s)
y,x=np.mgrid[0:2304,0:1296]
d=(y/2304)[...,None]
a=np.array([28,35,38])[None,None]*(1-d)+np.array([44,40,66])[None,None]*d
g=np.exp(-(((x-1296*0.75)/(1296*0.5))**2+((y-2304*0.3)/(2304*0.22))**2))[...,None]
a=a+g*np.array([143,127,192])[None,None]*0.2
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg18.png')
