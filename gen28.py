import re,numpy as np
from PIL import Image
s=open('build27.py').read()
s=s.replace("bd8ccd3c*.mp3","f7228431*.mp3").replace("bg20.png","bg21.png").replace("'atila.mp4'","'tabarruj.mp4'").replace("d=(i+3)%4","d=(3*i+2)%4").replace("d=(2*i+1)%3","d=(i+1)%3")
S={}
S['mirror']='<ellipse cx="100" cy="76" rx="52" ry="62" fill="#c9bfe0" stroke="#FFD21F" stroke-width="10"/><ellipse cx="100" cy="76" rx="40" ry="50" fill="#e8f1ff"/><path d="M76 52 Q84 40 100 38" stroke="#fff" stroke-width="7" fill="none" stroke-linecap="round" opacity=".9"/><rect x="90" y="138" width="20" height="46" rx="9" fill="#FFD21F"/>'
S['padlock_open']='<rect x="42" y="92" width="116" height="84" rx="16" fill="#FFD21F" stroke="#fff" stroke-width="6"/><path d="M66 92 V60 Q66 24 100 24 Q134 24 134 52" stroke="#fff" stroke-width="12" fill="none" stroke-linecap="round"/><circle cx="100" cy="128" r="12" fill="#3b2a12"/><path d="M100 128 V152" stroke="#3b2a12" stroke-width="8" stroke-linecap="round"/>'
S['arrow_sign']='<rect x="92" y="60" width="16" height="124" rx="6" fill="#8a5a2b"/><path d="M30 28 H140 L176 62 L140 96 H30Z" fill="#FFD21F" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M56 62 H132" stroke="#3b2a12" stroke-width="9" stroke-linecap="round"/><path d="M62 108 H110 L130 126 L110 144 H62Z" fill="#c9bfe0" stroke="#fff" stroke-width="5" stroke-linejoin="round" opacity=".0"/>'
S['bird']='<path d="M20 120 Q60 40 110 70 Q130 36 176 34 Q150 60 150 84 Q170 92 188 110 Q150 104 128 120 Q110 160 70 150 Q40 142 20 120Z" fill="#fff" stroke="#c9bfe0" stroke-width="5" stroke-linejoin="round"/><path d="M110 70 Q96 96 118 122" stroke="#c9bfe0" stroke-width="6" fill="none" stroke-linecap="round"/><path d="M180 38 L194 28" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/>'
S['prayer_rug']='<path d="M40 24 H160 V176 H40Z" fill="#2f7d5a" stroke="#FFD21F" stroke-width="8"/><path d="M62 46 H138 V158 H62Z" fill="none" stroke="#fff" stroke-width="5"/><path d="M76 158 V92 Q76 62 100 56 Q124 62 124 92 V158Z" fill="#3fbf7f" stroke="#fff" stroke-width="5"/><path d="M40 24 V10 M56 24 V10 M72 24 V10 M88 24 V10 M104 24 V10 M120 24 V10 M136 24 V10 M152 24 V10 M40 176 V192 M60 176 V192 M80 176 V192 M100 176 V192 M120 176 V192 M140 176 V192" stroke="#FFD21F" stroke-width="5" stroke-linecap="round"/>'
S['hijab_sil']='<circle cx="100" cy="52" r="30" fill="#d8cbb8"/><path d="M58 186 L66 82 Q100 56 134 82 L142 186Z" fill="#d8cbb8"/><path d="M70 74 Q100 44 130 74" stroke="#bfae94" stroke-width="7" fill="none" stroke-linecap="round"/><circle cx="100" cy="100" r="86" fill="#FFD21F" opacity=".1"/>'
S['man_down']='<circle cx="86" cy="62" r="22" fill="#fff"/><path d="M52 186 L60 96 Q86 84 112 96 L120 186Z" fill="#fff"/><path d="M150 40 V130 M126 108 L150 134 L174 108" stroke="#FFD21F" stroke-width="13" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
S['book_ribbon']='<path d="M18 62 Q60 42 100 62 V178 Q60 158 18 178Z" fill="#fff"/><path d="M100 62 Q140 42 182 62 V178 Q140 158 100 178Z" fill="#f4e3b8"/><path d="M34 90 H86 M34 112 H86 M34 134 H80 M114 90 H166 M114 112 H166" stroke="#8a5a2b" stroke-width="5"/><path d="M130 62 V12 L148 26 L166 12 V70" fill="#d1243a"/>'
S['pair']='<circle cx="62" cy="56" r="20" fill="#fff"/><path d="M34 184 L42 96 Q62 84 82 96 L90 184Z" fill="#fff"/><circle cx="142" cy="56" r="22" fill="#d8cbb8"/><path d="M110 184 L120 92 Q142 70 164 92 L174 184Z" fill="#d8cbb8"/><path d="M92 120 H108" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/>'
S['decree']='<rect x="34" y="20" width="132" height="160" rx="12" fill="#f4e3b8" stroke="#fff" stroke-width="6"/><path d="M58 56 H142 M58 82 H142 M58 108 H112" stroke="#8a5a2b" stroke-width="7" stroke-linecap="round"/><circle cx="136" cy="146" r="22" fill="#d1243a" stroke="#fff" stroke-width="4"/><path d="M136 130 V162 M120 146 H152" stroke="#fff" stroke-width="0" /><circle cx="136" cy="146" r="10" fill="none" stroke="#fff" stroke-width="4"/>'
S['two_paths']='<path d="M100 186 V110 Q100 90 78 70 L40 34 M100 110 Q100 90 122 70 L160 34" stroke="#fff" stroke-width="16" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="M26 54 L46 22 L66 54Z" fill="#FFD21F"/><path d="M134 54 L154 22 L174 54Z" fill="#7fc4ff"/>'
S['pennant']='<path d="M50 20 V186" stroke="#fff" stroke-width="11" stroke-linecap="round"/><path d="M56 28 H168 L140 62 L168 96 H56Z" fill="#3fbf7f" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><path d="M76 62 L96 80 L130 44" stroke="#fff" stroke-width="9" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
S['arch_path']='<path d="M40 180 V84 A60 60 0 0 1 160 84 V180Z" fill="#FFD21F" opacity=".9"/><path d="M62 180 V88 A38 38 0 0 1 138 88 V180Z" fill="#2a2150"/><path d="M100 180 L84 120 H116Z" fill="#fff" opacity=".85"/><path d="M26 184 H174" stroke="#fff" stroke-width="7" stroke-linecap="round"/>'
S['letter_seal']='<rect x="20" y="48" width="160" height="112" rx="12" fill="#f4e3b8" stroke="#fff" stroke-width="6"/><path d="M20 56 L100 112 L180 56" stroke="#c9965a" stroke-width="7" fill="none" stroke-linejoin="round"/><circle cx="100" cy="112" r="22" fill="#d1243a" stroke="#fff" stroke-width="4"/><circle cx="100" cy="112" r="10" fill="none" stroke="#fff" stroke-width="4"/>'
S['ok_wave']='<circle cx="84" cy="100" r="58" fill="#2fae6e" stroke="#fff" stroke-width="7"/><path d="M56 102 L78 124 L116 76" stroke="#fff" stroke-width="15" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="M158 70 Q176 100 158 130 M176 52 Q206 100 176 148" stroke="#FFD21F" stroke-width="9" fill="none" stroke-linecap="round"/>'
S['bubble_ban']='<path d="M24 28 H176 Q190 28 190 42 V116 Q190 130 176 130 H100 L60 172 V130 H24 Q10 130 10 116 V42 Q10 28 24 28Z" fill="#fff"/><circle cx="100" cy="78" r="44" fill="none" stroke="#d1243a" stroke-width="12"/><path d="M69 109 L131 47" stroke="#d1243a" stroke-width="12" stroke-linecap="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P='''P=[
(0,0.83,[["لَمَّا",0],["تَتَبَرَّجِي،",1]],'mirror'),
(1.03,2.57,[["هَذِهِ لَيْسَتْ",0],["حُرِّيَّةً شَخْصِيَّةً،",1]],'padlock_open!'),
(2.73,4.59,[["وَلَمَّا تَنْظُرِي إِلَى",0],["هَذِهِ الْمُتَبَرِّجَةِ،",1]],'arrow_sign'),
(4.79,6.07,[["لَيْسَتْ حُرِّيَّةً",0],["شَخْصِيَّةً.",1]],'bird!'),
(6.27,7.35,[["أَنْتُمْ عِبَادٌ",0],["لِلَّهِ،",1]],'prayer_rug'),
(7.51,8.73,[["وَاللَّهُ أَمَرَكِ",0],["بِالْحِجَابِ،",1]],'hijab_sil!'),
(8.92,10.055,[["وَأَمَرَكَ بِغَضِّ",0],["الْبَصَرِ،",1]],'man_down'),
(10.22,10.87,[["اَللَّهُ",0],["قَالَ:",1]],'book_ribbon!'),
(12.18,13.985,[["«وَمَا كَانَ لِمُؤْمِنٍ",0],["وَلَا مُؤْمِنَةٍ",1]],'pair'),
(13.985,15.71,[["إِذَا قَضَى اللَّهُ",0],["وَرَسُولُهُ أَمْرًا",1]],'decree!'),
(15.71,17.06,[["أَنْ يَكُونَ لَهُمُ",0],["الْخِيَرَةُ",1]],'two_paths'),
(17.06,17.77,[["مِنْ أَمْرِهِمْ»",1]],None),
(17.96,19.46,[["وَفِي النِّهَايَةِ",0],["أَنْتُمْ مُسْلِمِينَ،",1]],'pennant!'),
(19.68,21.49,[["مُسْلِمِينَ تَعْنِي",0],["مُسْتَسْلِمِينَ لِلَّهِ،",1]],'arch_path'),
(21.68,22.84,[["فَإِذَا أُمِرْتُمْ",0],["بِشَيْءٍ،",1]],'letter_seal!'),
(23.27,24.58,[["قُولُوا سَمِعْنَا",0],["وَأَطَعْنَا،",1]],'ok_wave'),
(24.71,25.92,[["لَا سَمِعْنَا",0],["وَعَصَيْنَا.",1]],'bubble_ban!'),
(26.78,27.75,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["﴿أَنْ يَكُونَ لَهُمُ الْخِيَرَةُ مِنْ أَمْرِهِمْ﴾",1],["الأحزاب: ٣٦  ·  ذِكْرَى",0]]
'''
FXm={'mirror':'click','padlock_open':'click','arrow_sign':'thud','bird':'swish','prayer_rug':'rustle','hijab_sil':'rustle','man_down':'thud','book_ribbon':'rustle','pair':'pop','decree':'gavel','two_paths':'swish','pennant':'swish','arch_path':'click','letter_seal':'rustle','ok_wave':'pop','bubble_ban':'tick'}
keys=re.findall(r"\],(?:'([a-z_0-9]+)!?'|None)\),",P)
FX=[FXm.get(k,'swish') if k else 'swish' for k in keys]+['thud']
P+=f"FX={FX!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,0.83,1.03,2.57,2.73,4.59,4.79,6.07,6.27,7.35,7.51,8.73,8.92,10.055,10.22,10.87,12.18,17.77,17.96,19.46,19.68,21.49,21.68,22.84,23.27,24.58,24.71,25.92,26.78,27.75]
    A=[0.19,0.85,1.05,2.18,2.88,4.49,4.8,5.72,6.15,6.96,7.43,8.52,8.81,9.87,10.18,10.82,12.22,18.38,18.96,19.87,20.01,21.35,21.51,22.21,22.6,24.47,24.6,25.72,26.12,27.6]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n    T=.*?\n    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build28.py','w').write(s)
y,x=np.mgrid[0:2304,0:1296]
d=(y/2304)[...,None]
a=np.array([59,46,28])[None,None]*(1-d)+np.array([20,39,42])[None,None]*d
g=np.exp(-(((x-1296*0.3)/(1296*0.5))**2+((y-2304*0.35)/(2304*0.22))**2))[...,None]
a=a+g*np.array([210,160,70])[None,None]*0.2
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg21.png')
