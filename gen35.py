import re,numpy as np
from PIL import Image
s=open('build34.py').read()
s=s.replace("83f8e90f*.mp3","a9a3ad21*.mp3").replace("'mushahada.mp4'","'niqab.mp4'").replace("c/bg26.png","c/bg27.png")
s=s.replace("d=(i+2)%4","d=(3*i+2)%4").replace("d=(2*i+1)%3","d=(2*i)%3")
s=s.replace("overlay=x='-750+2000*min(1,max(0,(t-{a_:.3f})/0.45))':y=0:eof_action=pass","overlay=x='-350+1750*min(1,max(0,(t-{a_:.3f})/0.4))':y=0:eof_action=pass")
s=s.replace("c/streak.png","c/streak3.png")
S={}
S['comment_stack']='<path d="M16 24 H134 Q146 24 146 36 V92 Q146 104 134 104 H70 L40 134 V104 H28 Q16 104 16 92V36Q16 24 28 24Z" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><path d="M62 70 H170 Q184 70 184 84 V138 Q184 150 170 150 H160 V176 L130 150 H80 Q66 150 66 138V84Q66 70 80 70Z" fill="#7fd1c7" stroke="#fff" stroke-width="5" opacity=".95"/><path d="M90 98 H160 M90 118 H140" stroke="#1f4a50" stroke-width="6" stroke-linecap="round"/><path d="M36 50 H112 M36 68 H92" stroke="#2a2150" stroke-width="6" stroke-linecap="round"/>'
S['woman_niqab']='<path d="M100 18 C64 18 50 48 50 82 C50 110 40 128 28 190 H172 C160 128 150 110 150 82 C150 48 136 18 100 18Z" fill="#2a3a5c" stroke="#c9bfe0" stroke-width="5"/><path d="M72 62 Q100 48 128 62 V100 Q100 116 72 100Z" fill="#1a2238"/><path d="M60 150 Q100 170 140 150" fill="none" stroke="#c9bfe0" stroke-width="4" opacity=".6"/>'
S['dictionary']='<rect x="40" y="20" width="120" height="156" rx="10" fill="#8a5a2b" stroke="#fff" stroke-width="6"/><rect x="40" y="20" width="22" height="156" rx="6" fill="#6f4520"/><rect x="76" y="44" width="68" height="46" rx="6" fill="#f4e3b8"/><path d="M84 62 H136 M84 76 H120" stroke="#5a3b10" stroke-width="5" stroke-linecap="round"/><path d="M76 176 V190 H160 V176" fill="none" stroke="#fff" stroke-width="4"/><path d="M80 120 H140 M80 138 H128" stroke="#f4e3b8" stroke-width="5" stroke-linecap="round" opacity=".8"/>'
S['caravan']='<path d="M10 150 H190" stroke="#c9965a" stroke-width="6"/><g fill="#d8cbb8" stroke="#fff" stroke-width="3" stroke-linejoin="round"><path d="M22 150 V110 Q22 96 36 96 H70 Q80 88 84 70 Q90 56 98 62 Q92 76 96 92 V150 H88 V120 H66 V150 H58 V120 H32 V150Z"/><path d="M112 150 V120 Q112 108 124 108 H150 Q158 100 160 88 Q164 76 172 82 Q168 92 172 104 V150 H164 V126 H144 V150 H136 V126 H122 V150Z" opacity=".85"/></g><circle cx="152" cy="30" r="16" fill="#FFD21F" opacity=".9"/>'
S['veil_drop']='<path d="M100 18 C66 18 52 46 52 80 C52 108 42 126 30 190 H170 C158 126 148 108 148 80 C148 46 134 18 100 18Z" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><path d="M62 52 Q100 24 138 52 L148 92 Q100 126 52 92Z" fill="#8f82b8" stroke="#fff" stroke-width="4"/><path d="M178 30 V86 M164 72 L178 90 L192 72" fill="none" stroke="#FFD21F" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>'
S['fork_road']='<path d="M100 190 V120 Q100 100 80 84 L40 48 M100 120 Q100 100 120 84 L160 48" fill="none" stroke="#c9bfe0" stroke-width="16" stroke-linecap="round"/><path d="M100 190 V120" stroke="#FFD21F" stroke-width="5" stroke-dasharray="10 10"/><path d="M40 48 L66 50 M40 48 L42 74" fill="none" stroke="#7fd1c7" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/><path d="M160 48 L134 50 M160 48 L158 74" fill="none" stroke="#ff8a4a" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>'
S['cloth_fold']='<path d="M24 40 Q70 20 110 44 T180 36 V150 Q140 170 100 148 T24 160Z" fill="#c9bfe0" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><path d="M60 40 Q70 90 54 150 M110 44 Q122 96 104 150 M150 40 Q160 90 146 160" fill="none" stroke="#8f82b8" stroke-width="5"/>'
S['flower_plain']='<g fill="#ff9aa8" stroke="#fff" stroke-width="3"><circle cx="100" cy="52" r="26"/><circle cx="144" cy="84" r="26"/><circle cx="128" cy="134" r="26"/><circle cx="72" cy="134" r="26"/><circle cx="56" cy="84" r="26"/></g><circle cx="100" cy="98" r="22" fill="#FFD21F" stroke="#fff" stroke-width="3"/><path d="M100 126 V190" stroke="#5fbf7a" stroke-width="8" stroke-linecap="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0,1.81,[["بِسَبَبِ آخِرِ مَقْطَعٍ",0],["جَاءَتْنِي تَعْلِيقَاتٌ",1]],'comment_stack'),
(1.81,4.14,[["نَفْسُ تَغْطِيَةِ وَجْهِ الْمَرْأَةِ",0],["تَشَدُّدٌ وَغُلُوٌّ،",1]],'woman_niqab!'),
(4.3,5.67,[["النِّقَابُ هَذَا",0],["مِنْ قَامُوسِكَ",1]],'dictionary'),
(5.79,7.91,[["وَأَكِيدُ التَّعْلِيقُ الْمَشْهُورُ",0],["عِنْدَ بَعْضِ النِّسَاءِ",1]],'bubble_dots!'),
(8.06,8.82,[["عَادِي نَتَنَفَّسُ،",1]],None),
(9.12,10.29,[["أَوَّلًا مِنَ",0],["الْقُرْآنِ،",1]],'quran_rest'),
(10.29,11.89,[["اللَّهُ قَالَ:",1]],None),
(11.89,13.115,[["﴿يَا أَيُّهَا النَّبِيُّ",1],["قُلْ",0]],None),
(13.115,15.0,[["لِأَزْوَاجِكَ وَبَنَاتِكَ",0],["وَنِسَاءِ الْمُؤْمِنِينَ",1]],'veil_drop'),
(15.0,16.71,[["يُدْنِينَ عَلَيْهِنَّ",0],["مِنْ جَلَابِيبِهِنَّ",1]],'cloth_fold!'),
(16.89,18.98,[["ذَلِكَ أَدْنَى أَنْ يُعْرَفْنَ",0],["فَلَا يُؤْذَيْنَ﴾",1]],'shield_plain'),
(19.26,22.32,[["وَالنَّبِيُّ عَلَيْهِ الصَّلَاةُ وَالسَّلَامُ",0],["قَالَ عَنِ الْمَرْأَةِ الْمُحْرِمَةِ:",1]],'quote_marks'),
(22.45,25.26,[["وَلَا تَنْتَقِبِ الْمَرْأَةُ الْمُحْرِمَةُ",0],["وَلَا تَلْبَسِ الْقُفَّازَيْنِ،",1]],'scroll_seal!'),
(25.43,28.66,[["يَعْنِي هَذَا مَعْنَى أَنَّ الْمَرْأَةَ",0],["غَيْرَ الْمُحْرِمَةِ أَنَّهَا كَانَتْ تَلْبَسُ؟",1]],'qmark'),
(28.91,29.98,[["النِّقَابَ وَالْقُفَّازَ،",1]],'woman_niqab'),
(30.12,31.06,[["وَحَتَّى",0],["الْمُحْرِمَاتُ",1]],None),
(31.06,35.635,[["رَغْمَ أَنَّهُمْ كَانُوا مَا يَلْبَسُونَ نِقَابًا",0],["إِلَّا أَنَّهُمْ إِذَا كَانَ فِي رِجَالٍ",0],["كَانُوا يُغَطُّوا وُجُوهَهُمْ،",1]],'road_ahead'),
(35.8,38.25,[["قَالَتْ أُمُّ الْمُؤْمِنِينَ",0],["عَائِشَةُ رَضِيَ اللَّهُ عَنْهَا:",1]],'dictionary!'),
(38.45,42.855,[["كَانَ الرُّكْبَانُ يَمُرُّونَ بِنَا",0],["وَنَحْنُ مَعَ رَسُولِ اللَّهِ",0],["صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ مُحْرِمَاتٌ،",1]],'caravan!'),
(43.02,46.755,[["فَإِذَا حَاذَوْا بِنَا أَسْدَلَتْ إِحْدَانَا",0],["جِلْبَابَهَا مِنْ رَأْسِهَا عَلَى وَجْهِهَا،",1]],'veil_drop!'),
(46.99,50.19,[["وَنَعَمْ، فِي خِلَافٍ فِي أَنَّهُ",0],["هَلْ هُوَ وَاجِبٌ أَمْ مُسْتَحَبٌّ؟",1]],'fork_road'),
(50.36,54.34,[["بَسْ حَتَّى الْعُلَمَاءُ الَّذِينَ قَالُوا",0],["أَنَّهُ مُسْتَحَبٌّ قَالُوا أَنَّهُ فِي زَمَنِ الْفِتْنَةِ",1]],'book_stack!'),
(54.49,55.24,[["الْوَجْهُ يُغَطَّى،",1]],None),
(55.38,57.48,[["وَإِذَا كَانَتِ الْفَتَاةُ",0],["شَابَّةً وَجَمِيلَةً",1]],'flower_plain'),
(57.48,58.55,[["يُغَطَّى وَجْهُهَا،",1]],None),
(58.55,62.0,[["فَإِجْمَاعٌ بَيْنَ أَهْلِ الْعِلْمِ أَنَّ",0],["تَغْطِيَةَ الْوَجْهِ أَفْضَلُ مِنْ كَشْفِهِ،",1]],'stairs_up!'),
(62.135,64.665,[["فَمِنَ الْغَبَاءِ أَنْ يَأْتِيَ شَخْصٌ",0],["بَعْدَ كُلِّ هَذِهِ",1]],'bubble_check'),
(64.665,67.03,[["الْأَدِلَّةِ وَأَقْوَالِ أَهْلِ الْعِلْمِ",0],["وَيَقُولُ:",1]],'book_stack'),
(67.03,69.13,[["تَغْطِيَةُ وَجْهِ الْمَرْأَةِ",0],["تَشَدُّدٌ وَتَخَلُّفٌ.",1]],None),
(69.13,70.02,[],'woman_niqab'),
(70.02,70.95,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["﴿يَا أَيُّهَا النَّبِيُّ قُلْ لِأَزْوَاجِكَ وَبَنَاتِكَ وَنِسَاءِ الْمُؤْمِنِينَ يُدْنِينَ عَلَيْهِنَّ مِنْ جَلَابِيبِهِنَّ﴾",1],["الأحزاب: ٥٩  ·  ذِكْرَى",0]]
"""
n=P.count("\n(")
cyc=['tick','swish','pop','rustle','swish','rustle','pop','rustle','rustle','rustle','pop','rustle','rustle','tick','rustle','pop']
FXc=[cyc[i%len(cyc)] for i in range(n)]+['thud']
print('cards',n)
P+=f"FX={FXc!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,7.91,8.06,8.82,10.15,10.29,16.71,16.89,22.32,22.45,25.26,25.43,29.98,30.12,35.63,35.8,42.85,43.02,54.34,54.49,55.24,55.38,57.34,57.48,69.13,70.02,70.95]
    A=[0.31,7.61,8.02,8.95,10.11,10.41,16.14,16.33,20.64,20.85,23.54,23.67,27.37,27.47,32.58,32.87,38.61,38.81,48.39,48.5,49.27,49.49,51.16,51.38,61.19,62.93,63.47]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build35.py','w').write(s)
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W];t=yy/H
c0=np.array([8,12,40]);c1=np.array([20,34,84])
img=c0*(1-t[...,None])+c1*t[...,None]
g=np.exp(-(((xx-W*0.5)/(W*0.6))**2+((yy-H*0.92)/(H*0.2))**2))
img=img+g[...,None]*np.array([110,80,20])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg27.png')
yy2,xx2=np.mgrid[0:1920,0:260]
a=np.exp(-((xx2-130)/45.0)**2)*0.34
im=np.zeros((1920,260,4),np.uint8);im[...,0]=255;im[...,1]=240;im[...,2]=200;im[...,3]=(a*255).astype(np.uint8)
Image.fromarray(im,'RGBA').save('c/streak3.png')
