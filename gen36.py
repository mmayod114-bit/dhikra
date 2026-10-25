import re,numpy as np
from PIL import Image
s=open('build35.py').read()
s=s.replace("a9a3ad21*.mp3","953e8b3a*.mp3").replace("'niqab.mp4'","'ghadab.mp4'").replace("c/bg27.png","c/bg28.png")
s=s.replace("d=(3*i+2)%4","d=(3*i+1)%4").replace("d=(2*i)%3","d=(i+1)%3")
s=s.replace("overlay=x='-350+1750*min(1,max(0,(t-{a_:.3f})/0.4))'","overlay=x='1350-1750*min(1,max(0,(t-{a_:.3f})/0.35))'")
S={}
S['man_calm']='<path d="M100 22 C70 22 58 46 58 74 C58 98 50 112 36 190 H164 C150 112 142 98 142 74 C142 46 130 22 100 22Z" fill="#2f5d62" stroke="#fff" stroke-width="5"/><path d="M70 60 Q100 42 130 60" fill="none" stroke="#7fd1c7" stroke-width="5" opacity=".8"/><path d="M20 120 Q40 108 60 120 T100 120 T140 120 T180 120" fill="none" stroke="#7fd1c7" stroke-width="5" stroke-linecap="round" opacity=".85"/>'
S['reins']='<path d="M30 40 Q60 100 100 120 Q140 100 170 40" fill="none" stroke="#e0a458" stroke-width="10" stroke-linecap="round"/><circle cx="100" cy="128" r="20" fill="none" stroke="#fff" stroke-width="8"/><rect x="82" y="148" width="36" height="40" rx="12" fill="#c9bfe0" stroke="#fff" stroke-width="5"/><path d="M90 150 V138 M100 150 V134 M110 150 V138" stroke="#fff" stroke-width="6" stroke-linecap="round"/>'
S['wrestlers']='<g stroke="#fff" stroke-width="5" stroke-linejoin="round"><circle cx="64" cy="48" r="16" fill="#e0a458"/><path d="M64 66 L84 112 L52 190 H88 L104 128" fill="none" stroke="#e0a458" stroke-width="14" stroke-linecap="round"/><circle cx="140" cy="48" r="16" fill="#7fd1c7"/><path d="M140 66 L120 112 L152 190 H116 L100 128" fill="none" stroke="#7fd1c7" stroke-width="14" stroke-linecap="round"/><path d="M70 96 L130 96" stroke="#FFD21F" stroke-width="10" stroke-linecap="round"/></g><path d="M60 22 L100 8 L140 22" fill="none" stroke="#FFD21F" stroke-width="4" opacity=".0"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0,2.94,[["مِنْ أَهَمِّ الصِّفَاتِ الَّتِي",0],["لَا بُدَّ أَنْ تَكُونَ فِيكَ كَرَجُلٍ",1]],'man_calm'),
(3.04,4.78,[["أَنَّكَ تُمْسِكُ نَفْسَكَ",0],["عِنْدَ الْغَضَبِ،",1]],'reins'),
(5.11,6.44,[["مُو كُلُّ مَعْصَبَةٍ",0],["سَبَّيتْ،",1]],'speech_slash'),
(6.57,8.73,[["مُو كُلُّ مَعْصَبَةٍ",0],["رَفَعْتَ صَوْتَكَ عَلَى أَهْلِكَ،",1]],'megaphone!'),
(8.92,11.45,[["مُو كُلُّ مَعْصَبَةٍ كَانَتْ",0],["كَلِمَةُ الطَّلَاقِ عَلَى لِسَانِكَ،",1]],'rope_cut'),
(11.75,12.5,[["نَبِيُّنَا قَالَ:",1]],'quote_marks'),
(13.11,14.46,[["﴿لَيْسَ الشَّدِيدُ",0],["بِالصُّرَعَةِ،",1]],'wrestlers'),
(14.59,17.15,[["إِنَّمَا الشَّدِيدُ الَّذِي",0],["يَمْلِكُ نَفْسَهُ عِنْدَ الْغَضَبِ﴾",1]],'flames2!'),
(17.15,18.17,[["رَوَاهُ الْبُخَارِيُّ (٦١١٤)",0],["وَمُسْلِمٌ (٢٦٠٩)",1]],'badge_check'),
(18.17,19.12,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["﴿لَيْسَ الشَّدِيدُ بِالصُّرَعَةِ، إِنَّمَا الشَّدِيدُ الَّذِي يَمْلِكُ نَفْسَهُ عِنْدَ الْغَضَبِ﴾",1],["مُتَّفَقٌ عَلَيْهِ  ·  ذِكْرَى",0]]
FX=['tick','swish','pop','drop','rustle','tick','thud','swish','click','pop','thud']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,2.94,3.04,4.78,5.11,6.44,6.57,8.73,8.92,11.45,11.75,12.435,13.11,17.15,18.17,19.12]
    A=[0.18,2.97,3.10,4.65,4.88,6.04,6.24,8.25,8.65,10.84,11.16,12.47,12.63,16.79,19.28,20.26]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build36.py','w').write(s)
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W];t=yy/H
c0=np.array([10,40,44]);c1=np.array([16,28,40])
img=c0*(1-t[...,None])+c1*t[...,None]
g=np.exp(-(((xx-W*0.5)/(W*0.55))**2+((yy-H*0.08)/(H*0.2))**2))
img=img+g[...,None]*np.array([150,90,40])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg28.png')
