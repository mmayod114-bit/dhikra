import re,numpy as np
from PIL import Image
s=open('build30.py').read()
s=s.replace("a8415581*.mp3","1666481e*.mp3").replace("'hijab_az2.mp4'","'waswas.mp4'").replace("c/bg22.png","c/bg23.png")
s=s.replace("d=(3*i+3)%4","d=(i+1)%4").replace("d=(2*i)%3","d=(i+1)%3")
s=s.replace("c/streak.png","c/streak2.png")
s=s.replace("overlay=x='-700+1900*min(1,max(0,(t-{a_:.3f})/0.45))':y=0:eof_action=pass","overlay=x=0:y='1950-2500*min(1,max(0,(t-{a_:.3f})/0.5))':eof_action=pass")
S={}
S['tangle']='<path d="M100 100 C100 70 130 70 130 100 C130 135 80 135 75 95 C70 55 140 45 150 100 C158 150 70 160 55 100 C42 45 150 25 165 100 C175 160 80 180 45 120" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"/><circle cx="100" cy="100" r="9" fill="#FFD21F"/>'
S['mat_repeat']='<rect x="58" y="62" width="84" height="120" rx="10" fill="#d8cbb8" stroke="#fff" stroke-width="4"/><path d="M76 168 V110 Q76 86 100 80 Q124 86 124 110 V168Z" fill="none" stroke="#8a5a2b" stroke-width="5"/><path d="M168 70 A70 70 0 0 0 100 12" fill="none" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/><path d="M100 12 L120 2 L120 26Z" fill="#FFD21F" transform="rotate(8 100 12)"/><path d="M32 130 A70 70 0 0 0 100 188" fill="none" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/><path d="M100 188 L80 198 L80 174Z" fill="#FFD21F" transform="rotate(8 100 188)"/>'
S['tap_clock']='<path d="M20 50 H80 Q100 50 100 70 V80" fill="none" stroke="#c9bfe0" stroke-width="14" stroke-linecap="round"/><rect x="8" y="38" width="22" height="26" rx="5" fill="#c9bfe0"/><path d="M100 96 Q88 118 100 126 Q112 118 100 96Z" fill="#6fc3ff"/><path d="M100 140 Q92 154 100 160 Q108 154 100 140Z" fill="#6fc3ff" opacity=".7"/><circle cx="150" cy="130" r="40" fill="#fff" stroke="#c9965a" stroke-width="7"/><path d="M150 130 V104 M150 130 L168 140" stroke="#2a2150" stroke-width="6" stroke-linecap="round"/>'
S['smoke_away']='<path d="M50 180 C20 150 80 130 55 100 C35 75 85 60 70 30" fill="none" stroke="#fff" stroke-width="12" stroke-linecap="round" opacity=".95"/><path d="M95 180 C65 150 125 130 100 100 C80 75 130 60 115 30" fill="none" stroke="#d8cbb8" stroke-width="10" stroke-linecap="round" opacity=".6"/><path d="M140 180 C115 155 165 135 150 108 C135 88 172 74 162 52" fill="none" stroke="#c9bfe0" stroke-width="8" stroke-linecap="round" opacity=".3"/>'
S['bubble_check']='<path d="M24 36 H176 Q188 36 188 48 V120 Q188 132 176 132 H100 L66 168 V132 H24 Q12 132 12 120 V48 Q12 36 24 36Z" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><path d="M58 84 L88 112 L146 56" fill="none" stroke="#2a2150" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/>'
S['ruler_rule']='<g transform="rotate(-25 100 100)"><rect x="14" y="70" width="172" height="60" rx="8" fill="#FFD21F" stroke="#fff" stroke-width="4"/><path d="M34 70 V96 M56 70 V88 M78 70 V96 M100 70 V88 M122 70 V96 M144 70 V88 M166 70 V96" stroke="#5a3b10" stroke-width="5"/></g><path d="M52 164 L78 190 L128 140" fill="none" stroke="#7fd1c7" stroke-width="10" stroke-linecap="round" stroke-linejoin="round" transform="translate(30 -10) scale(.8)"/>'
S['book_stack']='<rect x="26" y="128" width="148" height="34" rx="6" fill="#8a5a2b" stroke="#fff" stroke-width="4"/><rect x="40" y="92" width="130" height="34" rx="6" fill="#3a6fd6" stroke="#fff" stroke-width="4"/><rect x="20" y="56" width="140" height="34" rx="6" fill="#7fd1c7" stroke="#fff" stroke-width="4"/><path d="M40 145 H150 M54 109 H156 M34 73 H146" stroke="#fff" stroke-width="3" opacity=".6"/>'
S['heart_plain']='<path d="M100 172 C30 120 20 70 52 50 C76 36 96 52 100 66 C104 52 124 36 148 50 C180 70 170 120 100 172Z" fill="#ff8a8a" stroke="#fff" stroke-width="6"/>'
S['open_lock']='<rect x="40" y="96" width="120" height="88" rx="14" fill="#c9965a" stroke="#fff" stroke-width="5"/><path d="M62 96 V64 A38 38 0 0 1 130 44" fill="none" stroke="#fff" stroke-width="14" stroke-linecap="round"/><circle cx="100" cy="138" r="12" fill="#2a2150"/><path d="M100 146 V162" stroke="#2a2150" stroke-width="8" stroke-linecap="round"/>'
S['drop_one']='<path d="M100 20 C100 20 40 90 40 126 A60 60 0 0 0 160 126 C160 90 100 20 100 20Z" fill="#6fc3ff" stroke="#fff" stroke-width="6"/><path d="M70 130 A32 32 0 0 0 96 160" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round" opacity=".8"/>'
S['soap']='<rect x="30" y="120" width="110" height="56" rx="16" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><circle cx="62" cy="84" r="26" fill="#fff" opacity=".35" stroke="#fff" stroke-width="4"/><circle cx="118" cy="62" r="34" fill="#fff" opacity=".3" stroke="#fff" stroke-width="4"/><circle cx="158" cy="108" r="18" fill="#fff" opacity=".35" stroke="#fff" stroke-width="4"/>'
S['mat']='<rect x="46" y="22" width="108" height="156" rx="12" fill="#3a8f86" stroke="#fff" stroke-width="5"/><path d="M68 156 V92 Q68 62 100 52 Q132 62 132 92 V156Z" fill="none" stroke="#f4e3b8" stroke-width="6"/><path d="M58 34 H142 M58 166 H142" stroke="#f4e3b8" stroke-width="5" stroke-dasharray="6 6"/>'
S['check_circle']='<circle cx="100" cy="100" r="76" fill="#3a8f86" stroke="#fff" stroke-width="8"/><path d="M60 102 L90 132 L144 70" fill="none" stroke="#fff" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>'
S['whisper']='<path d="M24 36 H176 Q188 36 188 48 V116 Q188 128 176 128 H120 L150 170 L90 128 H24 Q12 128 12 116 V48 Q12 36 24 36Z" fill="#4a3a6a" stroke="#c9bfe0" stroke-width="5"/><path d="M36 66 Q56 50 76 66 T116 66 T156 66 M36 98 Q56 82 76 98 T116 98 T156 98" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".85"/>'
S['road_ahead']='<path d="M92 50 H108 L186 190 H14Z" fill="#4a5568" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><path d="M100 60 V84 M100 100 V132 M100 148 V190" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/><path d="M10 54 H190" stroke="#c9bfe0" stroke-width="4" opacity=".6"/>'
S['pencil_page']='<rect x="36" y="20" width="110" height="150" rx="10" fill="#fff" stroke="#c9965a" stroke-width="5"/><path d="M54 52 H128 M54 78 H128 M54 104 H100" stroke="#8a5a2b" stroke-width="6" stroke-linecap="round"/><g transform="rotate(35 140 140)"><rect x="128" y="86" width="22" height="86" rx="4" fill="#FFD21F" stroke="#fff" stroke-width="4"/><path d="M128 172 L139 194 L150 172Z" fill="#f4e3b8"/></g>'
S['sun_rise']='<path d="M20 150 A80 80 0 0 1 180 150Z" fill="#FFD21F" stroke="#fff" stroke-width="5"/><path d="M100 30 V8 M42 62 L26 46 M158 62 L174 46 M12 112 H-4 M188 112 H204" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/><rect x="0" y="150" width="200" height="40" fill="#3a5a78" opacity=".8"/>'
S['shield_plain']='<path d="M100 14 L170 40 V98 C170 144 136 172 100 188 C64 172 30 144 30 98 V40Z" fill="#3a6fd6" stroke="#fff" stroke-width="6"/><path d="M66 100 L92 128 L138 70" fill="none" stroke="#fff" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>'
S['bars_up']='<rect x="22" y="130" width="30" height="50" rx="6" fill="#7fd1c7" stroke="#fff" stroke-width="4"/><rect x="62" y="100" width="30" height="80" rx="6" fill="#6fc3ff" stroke="#fff" stroke-width="4"/><rect x="102" y="66" width="30" height="114" rx="6" fill="#c9bfe0" stroke="#fff" stroke-width="4"/><rect x="142" y="26" width="30" height="154" rx="6" fill="#FFD21F" stroke="#fff" stroke-width="4"/>'
S['door_open']='<rect x="40" y="20" width="120" height="164" rx="6" fill="#1a1230" stroke="#fff" stroke-width="6"/><path d="M40 20 L92 40 V166 L40 184Z" fill="#c9965a" stroke="#fff" stroke-width="5"/><circle cx="80" cy="104" r="5" fill="#fff"/><path d="M114 102 H168 M150 86 L168 102 L150 118" fill="none" stroke="#7fd1c7" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>'
S['capsule']='<g transform="rotate(-35 100 100)"><rect x="24" y="64" width="152" height="72" rx="36" fill="#fff" stroke="#c9bfe0" stroke-width="5"/><path d="M100 64 H140 A36 36 0 0 1 140 136 H100Z" fill="#ff8a4a"/><path d="M100 64 V136" stroke="#c9bfe0" stroke-width="5"/></g>'
S['calm_hills']='<circle cx="140" cy="62" r="30" fill="#f4e3b8" opacity=".25"/><path d="M122 38 A26 26 0 1 0 146 82 A20 20 0 1 1 122 38Z" fill="#f4e3b8"/><path d="M0 150 Q50 90 100 140 Q150 90 200 150 V200 H0Z" fill="#2f5a66"/><path d="M0 172 Q60 130 110 168 Q160 140 200 172 V200 H0Z" fill="#3a8f86"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0,1.0,[["إِذَا عِنْدَكَ",0],["وَسْوَاسٌ",1]],'tangle'),
(1.0,3.2,[["وَبِتُعِيدُ صَلَاتَكَ",0],["أَكْثَرَ مِنْ مَرَّةٍ",1]],'mat_repeat!'),
(3.2,5.1,[["وَلَا بِتَجْلِسُ تَتَوَضَّأُ",0],["بِالسَّاعَاتِ،",1]],'tap_clock'),
(5.1,7.19,[["فَبِإِذْنِ اللَّهِ يَذْهَبُ عَنْكَ",0],["هَذَا الْوَسْوَاسُ",1]],'smoke_away!'),
(7.19,9.89,[["إِذَا طَبَّقْتَ كَلَامَ",0],["الشَّيْخِ صَالِحٍ السُّحَيْمِيِّ.",1]],'bubble_check'),
(10.22,12.72,[["ثُمَّ عَلَيْهِ أَنْ يَعْمَلَ",0],["بِقَاعِدَةٍ مُهِمَّةٍ وَسَهْلَةٍ",1]],'ruler_rule!'),
(12.72,14.33,[["بِإِذْنِ اللَّهِ؛",0],["قَاعِدَةِ الْفُقَهَاءِ:",1]],'book_stack'),
(14.88,15.58,[["«لَا احْتِيَاطَ",1],["لِمُوَسْوِسٍ»،",1]],None),
(15.58,17.13,[["الْمَشْرُوعُ الَّذِي يُحِبُّهُ",0],["اللَّهُ مِنْكَ",1]],'heart_plain!'),
(17.13,18.91,[["هُوَ أَنْ لَا",0],["تَحْتَاطَ،",1]],'open_lock'),
(18.91,19.38,[["تَوَضَّأْ مَرَّةً،",1]],'drop_one!'),
(19.38,20.3,[["وَتَنَظَّفْ مَرَّةً،",1]],'soap'),
(20.3,20.83,[["وَصَلِّ مَرَّةً،",1]],'mat!'),
(20.83,21.65,[["وَلَا تُعِدْ،",1]],'check_circle'),
(21.65,23.51,[["مَهْمَا شَكَكْتَ",0],["وَمَهْمَا وَسْوَسَ لَكَ الشَّيْطَانُ",1]],'whisper!'),
(23.67,24.23,[["لَا تَلْتَفِتْ،",1]],'road_ahead'),
(24.23,28.19,[["لَوْ قَدَّرْنَا فِي حَقِيقَةِ الْحَالِ",0],["أَنَّ هُنَاكَ خَطَأً قَدْ حَصَلَ",1]],'pencil_page!'),
(28.32,29.47,[["أَنْتَ مَعْفُوٌّ عَنْكَ،",1]],'sun_rise'),
(29.83,31.25,[["جَرِّبْ أَنْ تَعْصِيَ",0],["الشَّيْطَانَ",1]],'shield_plain!'),
(31.25,32.93,[["مَرَّةً وَاثْنَتَيْنِ",0],["وَثَلَاثًا وَأَرْبَعًا",1]],'bars_up'),
(32.93,34.25,[["سَيَيْأَسُ مِنْكَ",0],["وَيَتْرُكُكَ،",1]],'door_open!'),
(34.41,35.58,[["وَهَذَا عِلَاجٌ",0],["مُجَرَّبٌ.",1]],'capsule'),
(35.58,36.47,[],'calm_hills'),
(36.47,37.39,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["«لَا احْتِيَاطَ لِمُوَسْوِسٍ»",1],["قَاعِدَةُ الْفُقَهَاءِ  ·  ذِكْرَى",0]]
FX=['rustle','swish','tick','rustle','pop','tick','rustle','thud','pop','click','drop','pop','rustle','pop','rustle','swish','tick','rustle','thud','tick','click','pop','rustle','thud']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,3.58,3.88,7.72,7.82,9.89,10.22,10.59,10.74,14.33,14.88,17.58,17.7,18.73,18.91,19.78,19.95,23.51,23.67,24.23,24.63,24.93,28.19,28.32,29.47,29.83,34.25,34.41,35.58,36.47,37.39]
    A=[0.07,3.47,3.77,7.63,8.09,9.89,10.0,10.56,10.66,14.56,14.67,17.72,17.97,18.73,18.85,20.1,20.24,23.6,23.72,25.7,26.29,26.45,29.97,30.08,31.45,31.79,36.57,36.85,38.0,38.92,39.85]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return \(min\(c\)\[1\]\+0\.02\) if c else v\n",lambda m_:newm,s,count=1,flags=re.S)
open('build31.py','w').write(s)
# bg23 steel blue-slate with cyan glow
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W]
t=yy/H
c0=np.array([10,24,40]);c1=np.array([44,84,110])
img=c0[None,None,:]*(1-t[...,None])+c1[None,None,:]*t[...,None]
g=np.exp(-(((xx-W*0.5)/(W*0.5))**2+((yy-H*0.62)/(H*0.28))**2))
img+=g[...,None]*np.array([20,48,56])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg23.png')
# horizontal streak
h=420;yy2,xx2=np.mgrid[0:h,0:1080]
a=np.exp(-((yy2-h/2)/70.0)**2)*0.26
im=np.zeros((h,1080,4),np.uint8);im[...,0]=255;im[...,1]=236;im[...,2]=190;im[...,3]=(a*255).astype(np.uint8)
Image.fromarray(im,'RGBA').save('c/streak2.png')
