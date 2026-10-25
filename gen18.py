s=open('build17.py').read()
s=s.replace("d00bf14d*.mp3","b50e25d5*.mp3")
head=s.split("P=[")[0]
tail="def H"+s.split("def H",1)[1]
tail=tail.replace("bg10.png","bg11.png").replace("#ffd9a0","#f2b6c6").replace("rgba(255,190,130,.8)","rgba(255,170,190,.7)").replace("d=(i+2)%4","d=(i+3)%4").replace("d=(i+1)%3","d=(i+2)%3").replace("qudwa.mp4","sutori.mp4")
def foot(x,y,r,sc,c): return f'<g transform="translate({x} {y}) rotate({r}) scale({sc})" fill="{c}"><ellipse cx="0" cy="-8" rx="12" ry="20"/><ellipse cx="0" cy="22" rx="9" ry="9"/></g>'
I={}
I['story']='<rect x="58" y="14" width="84" height="172" rx="16" fill="none" stroke="#fff" stroke-width="7"/><circle cx="100" cy="78" r="30" fill="none" stroke="#FFD21F" stroke-width="9"/><circle cx="100" cy="78" r="19" fill="#8a3a56"/><path d="M74 150 H126" stroke="#FFD21F" stroke-width="8" stroke-linecap="round"/><path d="M74 150 H98" stroke="#fff" stroke-width="8" stroke-linecap="round"/>'
I['timer']='<circle cx="100" cy="105" r="72" fill="none" stroke="#fff" stroke-width="9"/><path d="M100 105 V62 M100 105 L130 122" stroke="#FFD21F" stroke-width="10" stroke-linecap="round"/><path d="M80 18 H120" stroke="#fff" stroke-width="10" stroke-linecap="round"/><path d="M28 105 A72 72 0 0 1 100 33" stroke="#ff7a7a" stroke-width="9" fill="none" stroke-linecap="round"/>'
I['eraser']='<g transform="rotate(-25 105 95)"><rect x="40" y="65" width="130" height="62" rx="12" fill="#f4b6c2"/><rect x="40" y="65" width="50" height="62" rx="12" fill="#fff"/></g><path d="M35 165 H165" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".5" stroke-dasharray="14 14"/>'
I['no']='<circle cx="100" cy="100" r="76" fill="none" stroke="#ff4d4d" stroke-width="16"/><path d="M46 154 L154 46" stroke="#ff4d4d" stroke-width="16" stroke-linecap="round"/>'
I['ripple']='<g fill="none" stroke="#FFD21F"><circle cx="100" cy="100" r="30" stroke-width="9"/><circle cx="100" cy="100" r="55" stroke-width="8" opacity=".75"/><circle cx="100" cy="100" r="80" stroke-width="7" opacity=".5"/><circle cx="100" cy="100" r="96" stroke-width="5" opacity=".3"/></g><circle cx="100" cy="100" r="12" fill="#fff"/>'
I['ledger']='<path d="M45 30 H145 Q165 30 165 50 V170 H65 Q45 170 45 150Z" fill="#f4e3b8"/><path d="M68 70 H142 M68 95 H142 M68 120 H112" stroke="#8a5a2b" stroke-width="7" stroke-linecap="round"/><path d="M150 100 L178 128 L120 170 L112 150Z" fill="#FFD21F"/>'
I['book_rays']='<path d="M20 100 H95 V170 H20Z M105 100 H180 V170 H105Z" fill="#fff"/><path d="M34 122 H80 M34 142 H80 M120 122 H166 M120 142 H166" stroke="#8a3a56" stroke-width="5"/><g stroke="#FFD21F" stroke-width="9" stroke-linecap="round"><path d="M100 78 V30 M70 84 L48 44 M130 84 L152 44 M45 96 L15 74 M155 96 L185 74"/></g>'
I['sprout_moon']='<path d="M140 18 A52 52 0 1 0 168 100 A42 42 0 1 1 140 18Z" fill="#FFD21F" transform="translate(-10 -4) scale(.8)"/><path d="M100 185 V120" stroke="#fff" stroke-width="9" stroke-linecap="round"/><path d="M100 140 C62 140 45 112 50 86 C86 88 104 110 100 140Z" fill="#3fbf7f"/><path d="M100 125 C135 125 152 98 148 72 C112 74 96 98 100 125Z" fill="#7be0a7"/><path d="M55 188 H145" stroke="#8a5a2b" stroke-width="10" stroke-linecap="round"/>'
I['pen_steps']=foot(60,160,-10,.8,'#fff')+foot(105,120,10,.8,'#fff')+foot(70,78,-10,.8,'#fff')+'<path d="M160 20 L186 46 L108 124 L80 130 L86 102Z" fill="#FFD21F"/>'
I['tv2']='<rect x="18" y="38" width="164" height="112" rx="14" fill="#2a1030" stroke="#fff" stroke-width="7"/><path d="M85 70 L130 94 L85 118Z" fill="#FFD21F"/><path d="M65 172 H135" stroke="#fff" stroke-width="9" stroke-linecap="round"/>'
I['phones']='<path d="M38 128 V100 A62 62 0 0 1 162 100 V128" fill="none" stroke="#fff" stroke-width="13" stroke-linecap="round"/><rect x="24" y="118" width="32" height="58" rx="12" fill="#FFD21F"/><rect x="144" y="118" width="32" height="58" rx="12" fill="#FFD21F"/>'
I['burden']='<circle cx="80" cy="108" r="17" fill="#fff"/><path d="M55 190 L62 128 H98 L105 190Z" fill="#fff"/><path d="M55 60 Q100 22 150 48 Q178 88 140 104 Q100 112 62 98Z" fill="#9a93b8" stroke="#fff" stroke-width="4"/>'
I['man_alert']='<circle cx="68" cy="58" r="22" fill="#fff"/><path d="M36 190 L46 95 H90 L100 190Z" fill="#fff"/><path d="M148 30 L184 98 H112Z" fill="#FFD21F" stroke="#fff" stroke-width="4" stroke-linejoin="round"/><rect x="144" y="52" width="8" height="24" rx="4" fill="#3a0f1f"/><circle cx="148" cy="86" r="4.5" fill="#3a0f1f"/>'
I['stones']='<ellipse cx="100" cy="150" rx="72" ry="30" fill="#7d7792" stroke="#fff" stroke-width="4"/><ellipse cx="100" cy="108" rx="54" ry="26" fill="#9a93b8" stroke="#fff" stroke-width="4"/><ellipse cx="100" cy="70" rx="36" ry="22" fill="#b6b0cf" stroke="#fff" stroke-width="4"/>'
I['frame_lines']='<rect x="25" y="25" width="150" height="150" rx="16" fill="none" stroke="#FFD21F" stroke-width="9"/><rect x="42" y="42" width="116" height="116" rx="8" fill="none" stroke="#fff" stroke-width="3"/><path d="M60 70 q10 -12 20 0 t20 0 t20 0 M60 100 q10 -12 20 0 t20 0 t20 0 M60 130 q10 -12 20 0 t20 0" stroke="#fff" stroke-width="6" fill="none" stroke-linecap="round"/>'
I['fork_path']='<path d="M100 192 V125 M100 125 L50 60 M100 125 L150 60" stroke="#fff" stroke-width="15" fill="none" stroke-linecap="round"/><circle cx="150" cy="38" r="22" fill="#FFD21F"/><circle cx="48" cy="40" r="22" fill="#5b4a66"/><path d="M38 30 L58 50 M58 30 L38 50" stroke="#ff7a7a" stroke-width="6" stroke-linecap="round"/>'
I['followers']='<circle cx="40" cy="70" r="13" fill="#FFD21F"/><path d="M26 140 L31 90 H49 L54 140Z" fill="#FFD21F"/><g fill="#fff" opacity=".8"><circle cx="85" cy="80" r="11"/><path d="M73 140 L77 98 H93 L97 140Z"/><circle cx="125" cy="88" r="10"/><path d="M115 140 L118 104 H132 L135 140Z"/><circle cx="160" cy="95" r="9"/><path d="M152 140 L154 110 H166 L168 140Z"/></g><path d="M20 168 H180" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/><path d="M168 154 L190 168 L168 182Z" fill="#FFD21F"/>'
I['balance']='<path d="M100 40 V165 M60 170 H140" stroke="#fff" stroke-width="9" stroke-linecap="round"/><path d="M30 70 H170" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/><path d="M30 70 L16 120 H44Z M170 70 L156 120 H184Z" fill="#fff" opacity=".9"/><circle cx="30" cy="105" r="9" fill="#9a93b8"/><circle cx="170" cy="105" r="9" fill="#9a93b8"/>'
I['bubbles']='<path d="M20 30 H125 Q140 30 140 45 V95 Q140 110 125 110 H70 L40 140 V110 H35 Q20 110 20 95Z" fill="#fff"/><path d="M80 80 H165 Q180 80 180 95 V140 Q180 155 165 155 H160 V180 L128 155 H95 Q80 155 80 140Z" fill="#FFD21F"/>'
I['share_nodes']='<path d="M50 100 L150 50 M50 100 L150 150" stroke="#fff" stroke-width="9"/><circle cx="50" cy="100" r="26" fill="#FFD21F"/><circle cx="150" cy="50" r="24" fill="#fff"/><circle cx="150" cy="150" r="24" fill="#fff"/>'
I['big_q']='<circle cx="100" cy="100" r="82" fill="none" stroke="#FFD21F" stroke-width="10"/><text x="100" y="140" font-size="120" text-anchor="middle" fill="#fff" font-family="FreeSerif" font-weight="bold">؟</text>'
I['wash']='<path d="M100 20 C130 70 160 100 160 135 C160 170 130 185 100 185 C70 185 40 170 40 135 C40 100 70 70 100 20Z" fill="#7fc4ff" stroke="#fff" stroke-width="6"/><path d="M72 128 L95 150 L132 106" stroke="#fff" stroke-width="13" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
I['speaker_off']='<path d="M30 78 H62 L100 46 V154 L62 122 H30Z" fill="#fff"/><path d="M128 70 Q152 100 128 130" stroke="#fff" stroke-width="9" fill="none" stroke-linecap="round" opacity=".5"/><path d="M30 170 L172 30" stroke="#ff4d4d" stroke-width="14" stroke-linecap="round"/>'
I['book_arrows']='<path d="M20 90 H95 V170 H20Z M105 90 H180 V170 H105Z" fill="#fff"/><path d="M34 112 H80 M34 132 H80 M120 112 H166 M120 132 H166" stroke="#8a3a56" stroke-width="5"/><g stroke="#FFD21F" stroke-width="10" stroke-linecap="round"><path d="M70 70 L30 30 M130 70 L170 30"/></g><path d="M18 50 L18 20 L48 20Z M182 50 L182 20 L152 20Z" fill="#FFD21F"/>'
I['crescent_dawn']='<circle cx="100" cy="120" r="70" fill="#FFD21F" opacity=".15"/><path d="M118 20 A56 56 0 1 0 150 110 A44 44 0 1 1 118 20Z" fill="#FFD21F" transform="translate(-8 0)"/><path d="M15 165 H185" stroke="#fff" stroke-width="8" stroke-linecap="round"/><path d="M45 185 H155" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity=".5"/>'
I['path_light']='<path d="M70 190 L92 62 H108 L130 190Z" fill="#4a3a58" stroke="#fff" stroke-width="5"/><path d="M100 175 V150 M100 130 V108 M100 90 V76" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/><circle cx="100" cy="38" r="26" fill="#FFD21F"/><circle cx="100" cy="38" r="44" fill="#FFD21F" opacity=".2"/>'
I['heart_glow']='<circle cx="100" cy="105" r="86" fill="#FFD21F" opacity=".16"/><path d="M100 172 C20 112 30 42 75 42 C92 42 100 57 100 57 C100 57 108 42 125 42 C170 42 180 112 100 172Z" fill="#ff5c7a" stroke="#fff" stroke-width="5"/><g stroke="#FFD21F" stroke-width="7" stroke-linecap="round"><path d="M100 20 V8 M38 38 L28 28 M162 38 L172 28"/></g>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in I.items())
P='''P=[
(0,2.32,[["لَا تَفْكَرْ لَمَّا تَنْزِلِ",0],["السُّتُورِي فِي مَعْصِيَةٍ",1]],'story'),
(2.32,3.51,[["وَانْتَهَتْ مُدَّةُ",0],["السُّتُورِي",1]],'timer'),
(3.51,4.48,[["أَنَّهُ انْتَهَى الذَّنْبِ؟",1]],'eraser!'),
(4.75,5.41,[["لَا وَاللَّهْ",1]],'no'),
(5.57,7.41,[["بَلْ آثَارُ هَذَا الذَّنْبِ",0],["مُسْتَمِرَّةٌ",1]],'ripple'),
(7.41,8.30,[["وَمَكْتُوبَةٌ",0],["عَلَيْكَ",1]],'ledger!'),
(8.49,9.70,[["اَللَّهُ عَزَّ وَجَلَّ",0],["يَقُولُ:",1]],'book_rays'),
(10.15,11.53,[["«إِنَّا نَحْنُ",0],["نُحْيِي الْمَوْتَى",1]],'sprout_moon!'),
(11.53,13.25,[["وَنَكْتُبُ مَا قَدَّمُوا",0],["وَآثَارَهُمْ»",1]],'pen_steps'),
(13.61,14.99,[["فَكُلُّ شَخْصٍ عَرَفَ",0],["الْمُسَلْسَلَ",1]],'tv2'),
(14.99,16.03,[["أَوِ الْأُغْنِيَّةَ",0],["بِسَبَبِكَ",1]],'phones!'),
(16.03,16.89,[["رَحْ تَأْخُذُ",0],["إِثْمَهُ",1]],'burden'),
(17.06,18.66,[["كُلُّ رَجُلٍ افْتُتِنَ",0],["بِتَبَرُّجِكَ",1]],'man_alert'),
(18.66,19.53,[["رَحْ تَأْخُذُ",0],["إِثْمَهُ",1]],'stones!'),
(19.78,21.57,[["اَلنَّبِيُّ عَلَيْهِ",0],["اَلصَّلَاةُ وَالسَّلَامُ قَالَ:",1]],'frame_lines'),
(21.82,23.09,[["«مَنْ دَعَا إِلَى",0],["ضَلَالَةٍ",1]],'fork_path'),
(23.09,25.37,[["كَانَ عَلَيْهِ مِنَ الْإِثْمِ",0],["مِثْلُ آثَامِ مَنْ تَبِعَهُ",1]],'followers!'),
(25.37,27.46,[["لَا يَنْقُصُ ذَلِكَ",0],["مِنْ آثَامِهِمْ شَيْئًا»",1]],'balance'),
(27.79,28.69,[["طَيِّبْ يَا فَارِسْ",1]],'bubbles'),
(28.69,30.13,[["أَنَا كُنْتُ أَنْشُرُ",0],["مُحَرَّمَاتٍ",1]],'share_nodes'),
(30.29,30.93,[["شُو أُسُوِي؟",1]],'big_q'),
(31.25,32.07,[["تُوبْ وَأَصْلِحْ",1]],'wash'),
(32.22,33.27,[["كُنْتَ أَنْشُرُ",0],["أَغَانِي؟",1]],'speaker_off'),
(33.56,35.15,[["ابْدَأْ أَنْشُرْ",0],["قُرْآنًا وَأَحَادِيثَ",1]],'book_arrows'),
(35.32,36.46,[["اَللَّهُ عَزَّ وَجَلَّ",0],["قَالَ:",1]],'crescent_dawn'),
(36.87,38.50,[["«فَمَنْ تَابَ مِنْ",0],["بَعْدِ ظُلْمِهِ",1]],'path_light'),
(38.62,40.30,[["وَأَصْلَحَ فَإِنَّ اللَّهَ",0],["يَتُوبُ عَلَيْهِ، إِنَّ اللَّهَ غَفُورٌ رَحِيمٌ»",1]],'heart_glow'),
(40.40,41.5,[["وَاللَّهْ الْمُسْتَعَانْ",1]],None),
]
END=[["التَّوْبَةُ تَمْحُو وَالْعَمَلُ يَبْقَى",1],["ذِكْرَى",0]]
'''
mdef='''
def _dips():
    from scipy.signal import find_peaks
    ee=20*np.log10(np.convolve(np.sqrt((x[:len(x)//160*160].reshape(-1,160)**2).mean(1)),np.ones(3)/3,'same')+1)
    p,pr=find_peaks(-ee,prominence=6,width=(5,None),rel_height=.5)
    return [(i*.01,wd*.01) for i,wd in zip(p,pr['widths']) if ee[i]<66]
DP_=_dips()
A=[(0,0.08),(4.99,4.94),(5.80,5.78),(8.30,8.34),(8.49,9.10)]
def m0(t):
    if t<=8.49: return float(np.interp(t,[a for a,b in A],[b for a,b in A]))
    return t+0.60+0.0095*(t-8.49)
def m(t):
    v=m0(t)
    if t<=0.01 or t>=40.3 or 38.5<t<38.7: return v
    c=[(abs(d0+w0/2-v),d0+w0/2) for d0,w0 in DP_ if abs(d0+w0/2-v)<0.22]
    return min(c)[1]+0.02 if c else v
print([round(m(c[0]),2) for c in P])
'''
open('build18.py','w').write(head+icons+P+mdef+tail)
