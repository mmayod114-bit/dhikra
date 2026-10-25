import re,numpy as np
from PIL import Image
s=open('build23.py').read()
s=s.replace("4edd579f*.mp3","0e5f744d*.mp3").replace("bg16.png","bg17.png").replace("'ilm.mp4'","'rai.mp4'").replace("d=(3*i+3)%4","d=(3*i+2)%4").replace("d=(2*i+1)%3","d=(2*i+2)%3")
S={}
S['crook']='<path d="M128 188 V70 Q128 20 86 24 Q54 28 58 62" stroke="#FFD21F" stroke-width="14" fill="none" stroke-linecap="round"/><g fill="#fff"><circle cx="40" cy="150" r="22"/><circle cx="68" cy="140" r="24"/><circle cx="52" cy="168" r="20"/></g><rect x="30" y="176" width="8" height="14" rx="3" fill="#c9bfe0"/><rect x="62" y="172" width="8" height="18" rx="3" fill="#c9bfe0"/>'
S['family']='<circle cx="60" cy="48" r="18" fill="#fff"/><path d="M34 178 L42 74 H78 L86 178Z" fill="#fff"/><circle cx="118" cy="52" r="17" fill="#d8cbb8"/><path d="M92 178 L98 70 Q118 62 138 70 L146 178Z" fill="#d8cbb8"/><circle cx="162" cy="110" r="11" fill="#FFD21F"/><path d="M148 178 L154 126 H170 L176 178Z" fill="#FFD21F"/><circle cx="184" cy="132" r="9" fill="#7fc4ff"/><path d="M176 178 L180 146 H190 L194 178Z" fill="#7fc4ff"/>'
S['woman_door']='<path d="M110 185 V28 H180 V185Z" fill="#6b4a2b" stroke="#fff" stroke-width="6"/><circle cx="168" cy="110" r="6" fill="#FFD21F"/><circle cx="56" cy="62" r="22" fill="#d8cbb8"/><path d="M26 182 L34 84 Q56 70 78 84 L86 182Z" fill="#d8cbb8"/><path d="M88 120 H100" stroke="#FFD21F" stroke-width="8" stroke-linecap="round"/>'
S['gavel']='<g transform="rotate(-30 100 100)"><rect x="52" y="40" width="96" height="46" rx="10" fill="#c9965a" stroke="#fff" stroke-width="5"/><rect x="92" y="86" width="16" height="96" rx="7" fill="#8a5a2b"/></g><rect x="30" y="170" width="140" height="16" rx="6" fill="#fff"/>'
S['fajr']='<path d="M10 150 H190" stroke="#fff" stroke-width="7" stroke-linecap="round"/><path d="M40 150 A60 60 0 0 1 160 150Z" fill="#ffb53c"/><path d="M100 30 V50 M46 56 L58 70 M154 56 L142 70 M20 100 H38 M162 100 H180" stroke="#ffb53c" stroke-width="7" stroke-linecap="round"/><path d="M62 150 A38 38 0 0 1 138 150Z" fill="#2a2150"/><rect x="96" y="96" width="8" height="18" fill="#fff"/><path d="M60 178 H140" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".5"/>'
S['school_bag']='<path d="M70 52 Q70 22 100 22 Q130 22 130 52" stroke="#fff" stroke-width="10" fill="none" stroke-linecap="round"/><rect x="40" y="48" width="120" height="128" rx="24" fill="#ff8a4a" stroke="#fff" stroke-width="5"/><rect x="62" y="108" width="76" height="52" rx="12" fill="#c4622a"/><path d="M62 132 H138" stroke="#fff" stroke-width="5"/><rect x="92" y="126" width="16" height="12" rx="4" fill="#FFD21F"/><path d="M60 78 H140" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".8"/>'
S['ledger']='<rect x="40" y="22" width="120" height="158" rx="10" fill="#fff"/><rect x="40" y="22" width="18" height="158" rx="8" fill="#c9bfe0"/><path d="M76 58 H142 M76 88 H142 M76 118 H122" stroke="#8a3a56" stroke-width="7" stroke-linecap="round"/><path d="M130 22 V78 L142 66 L154 78 V22Z" fill="#FFD21F"/>'
S['cloud_light']='<ellipse cx="86" cy="52" rx="52" ry="32" fill="#e8edff"/><ellipse cx="128" cy="60" rx="44" ry="28" fill="#cfd8f5"/><path d="M70 90 L130 90 L160 186 L40 186Z" fill="#FFD21F" opacity=".35"/><path d="M85 90 L115 90 L130 186 L70 186Z" fill="#FFD21F" opacity=".4"/>'
S['shield_fire']='<path d="M100 14 L170 40 V100 Q170 150 100 188 Q30 150 30 100 V40Z" fill="#2f8fa0" stroke="#fff" stroke-width="7"/><path d="M100 60 C122 90 136 100 130 128 C124 150 76 150 70 128 C64 100 82 90 100 60Z" fill="#ff8a2a"/><path d="M100 98 C110 112 116 118 112 132 C108 142 92 142 88 132 C84 118 94 112 100 98Z" fill="#FFD21F"/>'
S['flame_pit']='<path d="M20 180 H180" stroke="#fff" stroke-width="8" stroke-linecap="round"/><path d="M100 20 C130 62 146 80 140 118 C134 156 66 156 60 118 C54 82 80 62 100 20Z" fill="#ff5c2a"/><path d="M50 70 C64 96 70 108 62 128 C56 142 34 140 32 124 C30 106 46 96 50 70Z" fill="#ff8a2a"/><path d="M152 76 C140 100 134 112 142 130 C150 142 168 138 170 122 C170 106 156 96 152 76Z" fill="#ff8a2a"/><path d="M100 90 C114 112 118 124 112 140 C106 152 94 152 88 140 C82 124 90 112 100 90Z" fill="#FFD21F"/>'
S['shield_family']='<path d="M100 12 L172 40 V102 Q172 152 100 188 Q28 152 28 102 V40Z" fill="#3b7f6a" stroke="#fff" stroke-width="7"/><circle cx="76" cy="84" r="12" fill="#fff"/><path d="M60 150 L66 100 H86 L92 150Z" fill="#fff"/><circle cx="116" cy="86" r="11" fill="#d8cbb8"/><path d="M100 150 L104 100 Q116 96 128 100 L132 150Z" fill="#d8cbb8"/><circle cx="144" cy="112" r="7" fill="#FFD21F"/><path d="M136 150 L139 124 H150 L153 150Z" fill="#FFD21F"/>'
S['rehal']='<path d="M60 186 L140 96 M140 186 L60 96" stroke="#8a5a2b" stroke-width="14" stroke-linecap="round"/><path d="M26 92 Q64 70 100 92 V30 Q64 8 26 30Z" fill="#fff"/><path d="M100 92 Q136 70 174 92 V30 Q136 8 100 30Z" fill="#f4e3b8"/><path d="M40 44 H88 M40 60 H88 M40 76 H80 M112 44 H160 M112 60 H160 M112 76 H150" stroke="#8a5a2b" stroke-width="4"/>'
S['umbrella']='<path d="M20 100 A80 80 0 0 1 180 100Z" fill="#3fbf7f" stroke="#fff" stroke-width="6"/><path d="M100 100 V160 Q100 182 80 176" stroke="#fff" stroke-width="9" fill="none" stroke-linecap="round"/><path d="M60 100 Q60 80 100 20 M140 100 Q140 80 100 20" stroke="#2a8f5f" stroke-width="5" fill="none"/><circle cx="52" cy="152" r="9" fill="#FFD21F"/><path d="M42 188 L46 164 H58 L62 188Z" fill="#FFD21F"/><circle cx="148" cy="150" r="10" fill="#fff"/><path d="M136 188 L140 162 H156 L160 188Z" fill="#fff"/>'
S['say_ok']='<path d="M20 28 H170 Q184 28 184 42 V118 Q184 132 170 132 H96 L56 174 V132 H20Z" fill="#fff"/><path d="M62 82 L90 110 L138 54" stroke="#2fae6e" stroke-width="16" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
S['stop']='<path d="M64 14 H136 L186 64 V136 L136 186 H64 L14 136 V64Z" fill="#d1243a" stroke="#fff" stroke-width="8" stroke-linejoin="round"/><rect x="44" y="86" width="112" height="28" rx="8" fill="#fff"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P='''P=[
(0,0.67,[["كُلُّكُمْ",0],["رَاعٍ",1]],'crook'),
(1.03,2.59,[["وَكُلُّكُمْ مَسْؤُولٌ",0],["عَنْ رَعِيَّتِهِ",1]],'family!'),
(2.77,4.83,[["لَمَّا تَسْمَحْ لِزَوْجَتِكَ",0],["تَطْلَعْ بِلَبِسٍ سَيِّئٍ",1]],'woman_door'),
(5.0,6.525,[["أَنْتَ مَسْؤُولٌ",0],["عَنْ هَذَا الْفِعْلِ",1]],'gavel!'),
(6.72,8.705,[["لَمَّا مَا تُقُومُوا أَوْلَادَكُمْ",0],["لِصَلَاةِ الْفَجْرِ",1]],'fajr'),
(8.705,9.91,[["وَلَكِنْ تُقُومُوهُمْ",0],["لِلْمَدْرَسَةِ",1]],'school_bag!'),
(10.05,11.835,[["أَنْتُمْ رَحْ تُتَحَاسَبُوا",0],["عَنْ هَذَا الْفِعْلِ",1]],'ledger'),
(11.97,13.165,[["اَللَّهُ لَمَّا أَمَرَكُمْ",0],["انْكُمْ",1]],'cloud_light!'),
(13.165,14.77,[["تَحْمُوا نَفْسَكُمْ",0],["مِنْ نَارِ جَهَنَّمَ",1]],'shield_fire'),
(14.99,16.89,[["بَرْضُو أَمَرَكُمْ أَنْكُمْ",0],["تَحْمُوا أَهَالِيكُمْ",1]],'shield_family!'),
(17.96,19.23,[["يَا أَيُّهَا الَّذِينَ",0],["آمَنُوا",1]],'rehal'),
(19.23,20.93,[["قُوا أَنْفُسَكُمْ",0],["وَأَهْلِيكُمْ نَارًا",1]],'flame_pit!'),
(21.16,22.42,[["وَحِمَايَتُهُمْ تَكُونُ",0],["بِأَنَّكُمْ",1]],'umbrella'),
(22.42,23.49,[["تَأْمُرُوهُمْ",0],["بِالْمَعْرُوفِ",1]],'say_ok!'),
(23.82,25.07,[["وَتَنْهَوْهُمْ",0],["عَنِ الْمُنْكَرِ",1]],'stop'),
(26.11,27.1,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["﴿يَا أَيُّهَا الَّذِينَ آمَنُوا قُوا أَنْفُسَكُمْ وَأَهْلِيكُمْ نَارًا﴾",1],["التحريم: ٦  ·  ذِكْرَى",0]]
'''
FXm={'crook':'rustle','family':'pop','woman_door':'click','gavel':'gavel','fajr':'swish','school_bag':'thud','ledger':'rustle','cloud_light':'swish','shield_fire':'thud','shield_family':'pop','rehal':'rustle','flame_pit':'swish','umbrella':'pop','say_ok':'tick','stop':'thud'}
keys=re.findall(r"\],'([a-z_0-9]+)!?'\),",P)+[None]
FX=[FXm.get(k,'swish') if k else 'swish' for k in keys]+['thud']
P+=f"FX={FX!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,0.67,1.03,2.59,2.77,4.83,5.0,6.525,6.72,9.91,10.05,11.835,11.97,14.77,14.99,16.89,17.96,20.93,21.16,23.49,23.82,25.07,26.11,27.1]
    A=[0.25,1.27,1.71,3.61,3.94,5.96,6.14,7.58,7.9,11.2,11.65,13.06,13.43,15.88,16.21,17.93,20.17,23.27,23.35,25.89,26.32,27.33,29.27,29.72]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n    T=.*?return \(min\(c\).*?\n",lambda m_:newm,s,count=1,flags=re.S)
open('build24.py','w').write(s)
y,x=np.mgrid[0:2304,0:1296]
d=(y/2304)[...,None]
a=np.array([48,30,40])[None,None]*(1-d)+np.array([14,52,58])[None,None]*d
g=np.exp(-(((x-1296*0.3)/(1296*0.5))**2+((y-2304*0.65)/(2304*0.22))**2))[...,None]
a=a+g*np.array([190,120,40])[None,None]*0.22
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg17.png')
