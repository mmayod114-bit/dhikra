import re,numpy as np
from PIL import Image
s=open('build36.py').read()
s=s.replace("953e8b3a*.mp3","6821491b*.mp3").replace("'ghadab.mp4'","'rida.mp4'").replace("c/bg28.png","c/bg29.png")
s=s.replace("d=(3*i+1)%4","d=(2*i+3)%4").replace("d=(i+1)%3","d=(3*i+1)%3")
s=s.replace("overlay=x='1350-1750*min(1,max(0,(t-{a_:.3f})/0.35))':y=0","overlay=x='-700+1900*min(1,max(0,(t-{a_:.3f})/0.4))':y='500-1500*min(1,max(0,(t-{a_:.3f})/0.4))'").replace("c/streak3.png","c/streak4.png")
S={}
S['heart_crescent']='<path d="M100 178 C20 118 22 52 62 40 C84 34 98 50 100 64 C102 50 116 34 138 40 C178 52 180 118 100 178Z" fill="#c25b7a" stroke="#fff" stroke-width="6"/><path d="M112 70 A34 34 0 1 0 112 132 A26 26 0 1 1 112 70Z" fill="#FFD21F"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P="""P=[
(0,2.43,[["إِذَا عَرَفْتَ نَفْسَكَ مَا يَضُرُّكَ",0],["لِي انْقَالَ فِيكَ:",1]],'mirror'),
(2.58,3.65,[["قَالُوا عَنْكَ",0],["مُنَافِقٌ،",1]],'bad_bubble'),
(3.81,4.835,[["كَذَّابٌ،",1],["غَبِيٌّ،",1]],None),
(4.975,5.58,[["مُو مُهِمٌّ.",1]],'wind_lines'),
(5.77,8.41,[["بِالنِّهَايَةِ الْمُهِمُّ هِيَ مَكَانَتُكَ",0],["عِنْدَ اللَّهِ عَزَّ وَجَلَّ،",1]],'heart_crescent'),
(8.64,10.49,[["فَلَا تَحْرِصْ عَلَى",0],["رِضَى النَّاسِ عَنْكَ،",1]],'crowd_rows'),
(10.63,12.59,[["وَلَكِنْ احْرِصْ عَلَى",0],["رِضَى رَبِّ النَّاسِ.",1]],'crescent_dawn'),
(12.59,14.33,[],'path_light'),
(14.33,15.26,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["احْرِصْ عَلَى رِضَى رَبِّ النَّاسِ",1],["ذِكْرَى",0]]
FX=['tick','swish','drop','pop','rustle','swish','pop','click','thud','thud']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,2.43,2.58,3.65,3.81,4.28,4.42,4.835,4.975,5.58,5.77,8.41,8.64,10.49,10.63,12.59,14.33,15.26]
    A=[0.33,2.57,2.93,3.72,4.10,4.39,4.72,5.01,5.35,5.70,6.02,7.98,8.14,10.06,10.37,11.78,13.99,14.58]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build37.py','w').write(s)
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W];t=yy/H
c0=np.array([34,18,52]);c1=np.array([56,26,40])
img=c0*(1-t[...,None])+c1*t[...,None]
g=np.exp(-(((xx-W*0.5)/(W*0.5))**2+((yy-H*0.5)/(H*0.18))**2))
img=img+g[...,None]*np.array([30,100,120])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg29.png')
b=np.zeros((2000,300,4),np.uint8);xx2=np.mgrid[0:2000,0:300][1]
a=np.exp(-((xx2-150)/50.0)**2)*0.34
b[...,0]=255;b[...,1]=235;b[...,2]=215;b[...,3]=(a*255).astype(np.uint8)
Image.fromarray(b,'RGBA').rotate(-25,expand=True,resample=Image.BICUBIC).save('c/streak4.png')
