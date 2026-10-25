import re,numpy as np
from scipy.io import wavfile
from PIL import Image
sr=44100
def save(n,a,peak):
    a=a/np.max(np.abs(a))*peak; wavfile.write(f'fx/{n}.wav',sr,(a*32767).astype(np.int16))
rng=np.random.default_rng(5)
def tickw(L=.03): 
    t=np.arange(int(sr*L))/sr; return np.convolve(rng.standard_normal(len(t)),[1,-1],'same')*np.exp(-t*110)
c=np.zeros(int(sr*.5)); 
for k in range(5): o=int(sr*(.02+.1*k)); tk=tickw(); c[o:o+len(tk)]+=tk
save('clocktick',c,.1)
c=np.zeros(int(sr*.2)); 
for o in (0.0,0.07): oo=int(sr*o); tk=tickw(.04); c[oo:oo+len(tk)]+=tk
save('click',c,.14)
t=np.arange(int(sr*.25))/sr; save('gavel',np.sin(2*np.pi*95*t)*np.exp(-t*22)+0.5*np.convolve(rng.standard_normal(len(t)),[1,-1],'same')*np.exp(-t*60),.2)
s=open('build21.py').read()
s=s.replace("ummah.mp4","yusr.mp4").replace("bg14.png","bg15.png").replace("dc04fe63*.mp3","7e572a97*.mp3").replace("d=(i+3)%4","d=(3*i+1)%4").replace("d=(i+2)%3","d=(2*i)%3")
S={}
S['forbid']='<circle cx="100" cy="100" r="80" fill="#d1243a" stroke="#fff" stroke-width="8"/><path d="M52 100 H148" stroke="#fff" stroke-width="22" stroke-linecap="round"/>'
S['feather']='<path d="M40 175 C30 100 80 30 165 22 C160 90 120 150 55 165Z" fill="#fff"/><path d="M40 175 L130 62" stroke="#c9bfe0" stroke-width="5" stroke-linecap="round"/><path d="M85 120 L105 125 M105 92 L128 100 M70 145 L88 152" stroke="#c9bfe0" stroke-width="4" stroke-linecap="round"/>'
S['dumbbell']='<path d="M60 100 H140" stroke="#fff" stroke-width="14" stroke-linecap="round"/><rect x="28" y="60" width="26" height="80" rx="8" fill="#FFD21F"/><rect x="146" y="60" width="26" height="80" rx="8" fill="#FFD21F"/><rect x="8" y="76" width="18" height="48" rx="6" fill="#fff"/><rect x="174" y="76" width="18" height="48" rx="6" fill="#fff"/>'
S['check_ok']='<circle cx="100" cy="100" r="80" fill="#2fae6e" stroke="#fff" stroke-width="7"/><path d="M58 102 L88 132 L144 70" stroke="#fff" stroke-width="16" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
S['thought']='<ellipse cx="100" cy="72" rx="78" ry="52" fill="#fff"/><circle cx="62" cy="136" r="12" fill="#fff"/><circle cx="42" cy="168" r="7" fill="#fff"/><path d="M62 70 Q80 48 100 70 T140 70" stroke="#8a6ab0" stroke-width="7" fill="none" stroke-linecap="round"/>'
S['thermo']='<rect x="82" y="20" width="36" height="110" rx="18" fill="#fff"/><circle cx="100" cy="148" r="34" fill="#fff"/><rect x="92" y="62" width="16" height="78" rx="8" fill="#ff5c5c"/><circle cx="100" cy="148" r="22" fill="#ff5c5c"/><path d="M128 40 H146 M128 66 H146 M128 92 H146" stroke="#FFD21F" stroke-width="6" stroke-linecap="round"/>'
S['key']='<circle cx="60" cy="100" r="38" fill="none" stroke="#FFD21F" stroke-width="16"/><path d="M98 100 H178 M150 100 V128 M170 100 V122" stroke="#FFD21F" stroke-width="14" stroke-linecap="round"/>'
S['leaf']='<path d="M30 170 C20 80 90 24 170 28 C174 110 118 168 42 168Z" fill="#3fbf7f"/><path d="M30 172 L120 80" stroke="#c9f0e0" stroke-width="6" stroke-linecap="round"/><path d="M80 120 L104 128 M102 90 L128 96" stroke="#c9f0e0" stroke-width="5" stroke-linecap="round"/>'
S['suitcase']='<path d="M72 52 V40 Q72 30 82 30 H118 Q128 30 128 40 V52" fill="none" stroke="#fff" stroke-width="9"/><rect x="28" y="52" width="144" height="104" rx="14" fill="#c9854a" stroke="#fff" stroke-width="5"/><path d="M28 98 H172" stroke="#fff" stroke-width="5"/><rect x="88" y="90" width="24" height="22" rx="4" fill="#FFD21F"/><circle cx="62" cy="168" r="9" fill="#fff"/><circle cx="138" cy="168" r="9" fill="#fff"/>'
S['two_clocks']='<circle cx="62" cy="100" r="46" fill="none" stroke="#fff" stroke-width="9"/><path d="M62 100 V68 M62 100 L82 112" stroke="#FFD21F" stroke-width="8" stroke-linecap="round"/><circle cx="142" cy="100" r="46" fill="none" stroke="#fff" stroke-width="9"/><path d="M142 100 V68 M142 100 L162 112" stroke="#FFD21F" stroke-width="8" stroke-linecap="round"/><path d="M96 100 H108" stroke="#fff" stroke-width="8" stroke-linecap="round"/>'
S['balloon']='<ellipse cx="100" cy="78" rx="48" ry="58" fill="#8ad6ff" stroke="#fff" stroke-width="5"/><path d="M92 134 L100 146 L108 134Z" fill="#8ad6ff"/><path d="M100 146 C90 160 110 172 100 190" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round"/><path d="M70 48 Q80 36 94 34" stroke="#fff" stroke-width="6" fill="none" stroke-linecap="round" opacity=".7"/>'
S['drop_x']='<path d="M100 20 C130 70 160 100 160 135 C160 170 130 185 100 185 C70 185 40 170 40 135 C40 100 70 70 100 20Z" fill="#7fc4ff" stroke="#fff" stroke-width="6"/><path d="M30 170 L172 30" stroke="#ff4d4d" stroke-width="14" stroke-linecap="round"/>'
S['mound']='<path d="M10 170 Q60 70 100 70 Q150 70 190 170Z" fill="#c9a06a" stroke="#fff" stroke-width="5"/><g fill="#a07a48"><circle cx="70" cy="140" r="7"/><circle cx="110" cy="120" r="6"/><circle cx="135" cy="150" r="8"/><circle cx="95" cy="155" r="5"/></g><path d="M20 182 H180" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".6"/>'
S['ruler']='<path d="M20 120 L150 40 L180 90 L50 170Z" fill="#FFD21F" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><path d="M52 118 L64 126 M76 104 L82 112 M98 90 L110 98 M122 76 L128 84" stroke="#8a5a2b" stroke-width="6" stroke-linecap="round"/><path d="M30 60 Q60 20 100 30" stroke="#ff7a7a" stroke-width="7" fill="none" stroke-linecap="round"/>'
S['lock_open']='<path d="M62 92 V64 A38 38 0 0 1 138 64" fill="none" stroke="#fff" stroke-width="14" stroke-linecap="round"/><rect x="40" y="92" width="120" height="86" rx="14" fill="#FFD21F" stroke="#fff" stroke-width="5"/><circle cx="100" cy="128" r="11" fill="#7a4a10"/><rect x="95" y="130" width="10" height="26" rx="4" fill="#7a4a10"/>'
S['pen_blot']='<path d="M150 18 L182 50 L90 142 L52 150 L60 112Z" fill="#fff"/><path d="M150 18 L182 50 L166 66 L134 34Z" fill="#FFD21F"/><circle cx="62" cy="168" r="20" fill="#2a2150"/><circle cx="92" cy="176" r="9" fill="#2a2150"/><circle cx="40" cy="150" r="7" fill="#2a2150"/>'
S['lectern']='<path d="M20 150 L100 118 L180 150 L100 178Z" fill="#8a5a2b"/><path d="M28 112 L100 84 L100 150 L28 128Z" fill="#fff"/><path d="M172 112 L100 84 L100 150 L172 128Z" fill="#f4e3b8"/><g stroke="#8a3a56" stroke-width="4"><path d="M44 112 L88 96 M44 124 L88 108 M156 112 L112 96 M156 124 L112 108"/></g><g stroke="#FFD21F" stroke-width="7" stroke-linecap="round"><path d="M100 70 V32 M72 74 L56 44 M128 74 L144 44"/></g>'
S['sound']='<path d="M30 78 H62 L100 46 V154 L62 122 H30Z" fill="#fff"/><g stroke="#FFD21F" stroke-width="9" stroke-linecap="round" fill="none"><path d="M124 76 Q146 100 124 124"/><path d="M144 56 Q184 100 144 144"/></g>'
S['zigzag']='<path d="M15 150 L55 60 L95 140 L135 50 L185 130" stroke="#ff7a7a" stroke-width="14" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="M15 176 H185" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity=".6"/>'
S['two_tags']='<path d="M20 40 H100 L125 70 L100 100 H20Z" fill="#2fae6e" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><circle cx="38" cy="70" r="7" fill="#fff"/><path d="M80 110 H160 L185 140 L160 170 H80Z" fill="#d1243a" stroke="#fff" stroke-width="5" stroke-linejoin="round" transform="translate(-10 0)"/><circle cx="168" cy="140" r="7" fill="#fff" transform="translate(-10 0)"/>'
S['gavel_i']='<g transform="rotate(-35 100 80)"><rect x="52" y="44" width="96" height="52" rx="12" fill="#c9854a" stroke="#fff" stroke-width="5"/><rect x="92" y="94" width="16" height="84" rx="6" fill="#8a5a2b" stroke="#fff" stroke-width="4"/></g><path d="M28 182 H172" stroke="#fff" stroke-width="10" stroke-linecap="round"/>'
S['ink_well']='<path d="M60 90 H140 L152 170 H48Z" fill="#2a2150" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><rect x="76" y="70" width="48" height="22" rx="6" fill="#fff"/><path d="M130 20 L172 8 L138 70 L120 62Z" fill="#FFD21F"/><path d="M60 120 H140" stroke="#8a6ab0" stroke-width="6" opacity=".6"/>'
S['fence']='<g fill="#c9a06a" stroke="#fff" stroke-width="4"><path d="M20 172 V80 L36 60 L52 80 V172Z M64 172 V80 L80 60 L96 80 V172Z M108 172 V80 L124 60 L140 80 V172Z M152 172 V80 L168 60 L184 80 V172Z"/></g><path d="M12 112 H188 M12 144 H188" stroke="#fff" stroke-width="7" stroke-linecap="round"/><path d="M100 60 V20 M100 36 C80 36 74 22 78 12 C92 14 100 24 100 36Z M100 28 C120 28 126 14 122 6 C108 8 100 18 100 28Z" fill="#3fbf7f" stroke="#3fbf7f" stroke-width="3"/>'
S['flames2']='<path d="M70 190 C30 150 40 100 76 60 C78 90 92 100 100 80 C110 56 100 30 114 10 C150 54 176 100 150 156 C140 176 116 188 100 190Z" fill="#ff5c2a"/><path d="M96 190 C70 170 76 140 96 118 C106 142 124 140 128 164 C128 178 116 188 96 190Z" fill="#ffb53c"/><path d="M20 120 Q60 100 36 70 M180 110 Q150 90 168 60" stroke="#ff9a8a" stroke-width="7" fill="none" stroke-linecap="round" opacity=".6"/>'
S['target']='<g fill="none" stroke="#fff"><circle cx="100" cy="100" r="76" stroke-width="10"/><circle cx="100" cy="100" r="50" stroke="#FFD21F" stroke-width="10"/><circle cx="100" cy="100" r="24" stroke-width="10"/></g><circle cx="100" cy="100" r="8" fill="#FFD21F"/><path d="M100 100 L170 30" stroke="#fff" stroke-width="6" stroke-linecap="round"/><path d="M150 28 L176 22 L170 48Z" fill="#fff"/>'
S['steps_up']='<path d="M15 180 V140 H55 V110 H95 V80 H135 V50 H185 V180Z" fill="#8a6ab0" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><path d="M30 130 L70 100 L110 70 L150 40" stroke="#FFD21F" stroke-width="8" fill="none" stroke-linecap="round" stroke-dasharray="2 14"/><path d="M168 18 L182 38 L156 36Z" fill="#FFD21F"/>'
S['barrier']='<rect x="18" y="64" width="164" height="42" rx="8" fill="#fff"/><g fill="#d1243a"><path d="M36 64 H66 L48 106 H18Z"/><path d="M92 64 H122 L104 106 H74Z"/><path d="M148 64 H178 L160 106 H130Z"/></g><path d="M44 106 V174 M156 106 V174" stroke="#fff" stroke-width="12" stroke-linecap="round"/>'
S['bubble_quote']='<path d="M25 30 H175 Q190 30 190 45 V115 Q190 130 175 130 H100 L60 172 V130 H25 Q10 130 10 115 V45 Q10 30 25 30Z" fill="#fff"/><rect x="42" y="64" width="116" height="14" rx="7" fill="#d1243a"/><path d="M42 98 H120" stroke="#8a6ab0" stroke-width="8" stroke-linecap="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P='''P=[
(0,2.13,[["الْبَعْضُ لَمَّا تَقُولُ لَهُ:",0],["«هَذَا حَرَامٌ»",1]],'forbid'),
(2.13,4.28,[["يَقُولُ لَكَ: يَا فَارِسْ",0],["تَرَى الدِّينُ يُسْرٌ",1]],'feather!'),
(4.38,5.35,[["لَا تَكُونُ",0],["مُتَشَدِّدْ",1]],'dumbbell'),
(5.58,8.11,[["نَعَمْ، الدِّينُ يُسْرٌ",1],["وَلَكِنْ لَيْسَ بِمَفْهُومِكَ أَنْتَ",0]],'thought'),
(8.23,9.79,[["لَمَّا تَكُونُ مَرِيضاً",0],["فِي رَمَضَانَ",1]],'thermo!'),
(9.79,11.41,[["وَاللَّهْ أَعْطَاكَ رُخْصَةً",0],["أَنَّكَ تُفْطِرْ",1]],'key'),
(11.41,12.35,[["هُنَا",0],["الدِّينُ يُسْرٌ",1]],'leaf'),
(12.43,13.43,[["لَمَّا تَكُونُ",0],["مُسَافِراً",1]],'suitcase'),
(13.43,14.65,[["وَتَقْدِرُ تَجْمَعَ",0],["الصَّلَوَاتِ",1]],'two_clocks!'),
(14.65,15.54,[["هُنَا",0],["الدِّينُ يُسْرٌ",1]],'balloon'),
(15.65,17.02,[["لَمَّا لَا يَكُونُ",0],["عِنْدَكَ مَاءً",1]],'drop_x'),
(17.02,18.96,[["وَاللَّهْ شَرَعَ لَكَ",0],["تَتَيَمَّمْ بِالتُّرَابِ",1]],'mound!'),
(18.96,19.92,[["هُنَا",0],["الدِّينُ يُسْرٌ",1]],'check_ok'),
(20.08,21.57,[["أَمَّا أَنَّكَ تَجْعَلْ",0],["مَعْنَى الدِّينِ يُسْرٌ",1]],'ruler'),
(21.57,23.33,[["أَنَّكَ تُحَلِّلْ",0],["مَا حَرَّمَ اللَّهُ",1]],'lock_open'),
(23.60,25.02,[["فَهَذَا افْتِرَاءٌ",1],["عَلَى اللَّهِ",0]],'pen_blot!'),
(25.17,26.43,[["اللَّهُ عَزَّ وَجَلَّ",0],["يَقُولُ:",1]],'lectern'),
(27.02,28.32,[["«وَلَا تَقُولُوا",0],["لِمَا تَصِفُ",1]],'sound'),
(28.32,30.56,[["أَلْسِنَتُكُمُ الْكَذِبَ",0],["هَذَا حَلَالٌ وَهَذَا حَرَامٌ",1]],'two_tags!'),
(30.56,31.95,[["لِتَفْتَرُوا عَلَى اللَّهِ",0],["الْكَذِبَ»",1]],'gavel_i'),
(32.14,33.92,[["وَالنَّبِيُّ عَلَيْهِ",0],["الصَّلَاةُ وَالسَّلَامُ قَالَ:",1]],'ink_well'),
(34.34,35.73,[["«حُفَّتِ الْجَنَّةُ",0],["بِالْمَكَارِهِ،",1]],'fence!'),
(35.91,37.36,[["وَحُفَّتِ النَّارُ",0],["بِالشَّهَوَاتِ»",1]],'flames2'),
(37.52,39.31,[["وَالْمَقْصُودُ بِالْمَكَارِهِ",0],["مُجَاهَدَةُ النَّفْسِ",1]],'target'),
(39.31,41.22,[["فِي الْعِبَادَاتِ",0],["وَالصَّبْرِ عَلَى مَشَاقِّهَا",1]],'steps_up'),
(41.22,42.34,[["وَاجْتِنَابِ",0],["الْمَنْهِيَاتِ",1]],'barrier!'),
(43.3,44.29,[["وَاللَّهْ الْمُسْتَعَانْ",1]],None),
]
END=[["﴿لِتَفْتَرُوا عَلَى اللَّهِ الْكَذِبَ﴾",1],["النحل: ١١٦  ·  ذِكْرَى",0]]
'''
FXm={'forbid':'thud','feather':'swish','dumbbell':'thud','thought':'pop','thermo':'tick','key':'click','leaf':'rustle','suitcase':'thud','two_clocks':'clocktick','balloon':'pop','drop_x':'drop','mound':'rustle','check_ok':'pop','ruler':'tick','lock_open':'click','pen_blot':'drop','lectern':'swish','sound':'pop','two_tags':'click','gavel_i':'gavel','ink_well':'drop','fence':'rustle','flames2':'swish','target':'tick','steps_up':'cascade','barrier':'thud'}
keys=re.findall(r"\],'([a-z_0-9]+)!?'\),",P)
keys+= [None]
FX=[FXm.get(k,'swish') if k else 'swish' for k in keys]+['thud']
P+=f"FX={FX!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
# anchors map
newm='''def m(t):
    T=[0,15.54,15.65,26.43,27.02,37.36,37.52,42.34,43.3,44.29]
    A=[0.28,14.47,14.62,24.29,25.0,34.18,34.29,40.42,41.6,42.9]
    v=float(np.interp(t,T,A))
    c=[(abs(d0+w0/2-v),d0+w0/2) for d0,w0 in DP_ if abs(d0+w0/2-v)<0.12 and w0>=0.1]
    return (min(c)[1]+0.02 if c else v) if t>0.01 and t<43 else v
'''
s=re.sub(r"def m\(t\):\n    return float\(t\)\n",lambda m_:newm,s,count=1)
open('build22.py','w').write(s)
y,x=np.mgrid[0:2304,0:1296]
d=(y/2304)[...,None]
a=np.array([4,20,28])[None,None]*(1-d)+np.array([2,10,16])[None,None]*d
g=np.exp(-(((x-1296*0.3)/(1296*0.55))**2+((y-2304*0.2)/(2304*0.22))**2))[...,None]
a=a+g*np.array([10,150,150])[None,None]*0.6
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg15.png')
