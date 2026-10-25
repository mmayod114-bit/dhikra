import re,numpy as np
from PIL import Image
s=open('build37.py').read()
s=s.replace("6821491b*.mp3","1418a2d6*.mp3").replace("'rida.mp4'","'ilm.mp4'").replace("c/bg29.png","c/bg30.png")
s=s.replace("d=(2*i+3)%4","d=(3*i)%4").replace("d=(3*i+1)%3","d=(2*i+2)%3")
s=s.replace("overlay=x='-700+1900*min(1,max(0,(t-{a_:.3f})/0.4))':y='500-1500*min(1,max(0,(t-{a_:.3f})/0.4))'","overlay=x='-900+1900*min(1,max(0,(t-{a_:.3f})/0.4))':y='-500+1300*min(1,max(0,(t-{a_:.3f})/0.4))'").replace("c/streak4.png","c/streak5.png")
S={}
S['brain_stop']='<path d="M100 40 C70 20 30 40 38 80 C20 96 28 130 52 134 C56 160 90 168 100 150 C110 168 144 160 148 134 C172 130 180 96 162 80 C170 40 130 20 100 40Z" fill="#e8b4a0" stroke="#fff" stroke-width="5"/><path d="M100 44 V148 M66 70 Q82 86 66 104 M134 70 Q118 86 134 104" fill="none" stroke="#b9786a" stroke-width="5" stroke-linecap="round"/><path d="M146 150 L186 190 M186 150 L146 190" stroke="#ff5a5a" stroke-width="10" stroke-linecap="round" opacity="0"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0,1.07,[["إِيَّاكَ إِيَّاكَ إِيَّاكَ",1]],'stop'),
(1.07,3.44,[["أَنْ تَتَكَلَّمَ فِي شَرْعِ اللَّهِ",0],["بِدُونِ عِلْمٍ،",1]],'bubble_ban'),
(3.44,5.89,[["أَحْسَبُ أَنَّهُ حَلَالٌ",0],["وَأَتَوَقَّعُ أَنَّهُ عَادِي،",1]],'thought'),
(6.10,8.305,[["دِينُكَ يَا صَاحِبِي",0],["لَا يُؤْخَذُ بِالْإِحْسَاسِ",1]],'heart_plain'),
(8.305,10.37,[["وَلَا بِالتَّوَقُّعَاتِ",1],["وَلَا حَتَّى بِالْعَقْلِ،",1]],'brain_stop'),
(10.59,13.36,[["دِينُكَ يُؤْخَذُ مِنْ",0],["كِتَابِ اللَّهِ وَالْأَحَادِيثِ الصَّحِيحَةِ،",1]],'book_glow!'),
(13.56,15.34,[["فَإِذَا عَقْلُكَ مَا تَقَبَّلَ",0],["مَسْأَلَةً",1]],'big_q'),
(15.65,18.66,[["مُو مَعْنَاتُهُ أَنَّكَ تُقَدِّمُ",0],["عَقْلَكَ عَلَى الْقُرْآنِ وَالْأَحَادِيثِ.",1]],'balance'),
(18.66,19.57,[],'book_rays'),
(19.57,20.52,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["دِينُكَ يُؤْخَذُ مِنْ كِتَابِ اللَّهِ وَالْأَحَادِيثِ الصَّحِيحَةِ",1],["ذِكْرَى",0]]
FX=['thud','swish','tick','pop','drop','rustle','tick','click','swish','pop','thud']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,5.89,6.10,10.37,10.59,13.36,13.56,15.34,15.65,18.66,19.57,20.52]
    A=[0.12,5.95,6.36,10.23,10.44,12.68,13.16,14.43,15.09,17.3,18.8,20.2]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build38.py','w').write(s)
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W];t=yy/H
c0=np.array([52,36,22]);c1=np.array([18,16,14])
img=c0*(1-t[...,None])+c1*t[...,None]
g=np.exp(-(((xx-W*0.5)/(W*0.6))**2+((yy-H*0.95)/(H*0.2))**2))
img=img+g[...,None]*np.array([20,110,80])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg30.png')
b=np.zeros((2000,300,4),np.uint8);xx2=np.mgrid[0:2000,0:300][1]
a=np.exp(-((xx2-150)/50.0)**2)*0.34
b[...,0]=255;b[...,1]=235;b[...,2]=215;b[...,3]=(a*255).astype(np.uint8)
Image.fromarray(b,'RGBA').rotate(25,expand=True,resample=Image.BICUBIC).save('c/streak5.png')
