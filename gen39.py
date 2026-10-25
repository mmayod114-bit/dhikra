import re,numpy as np
from PIL import Image
s=open('build38.py').read()
s=s.replace("1418a2d6*.mp3","789f2d2e*.mp3").replace("'ilm.mp4'","'fursa.mp4'").replace("c/bg30.png","c/bg31.png")
s=s.replace("d=(3*i)%4","d=(i+3)%4").replace("d=(2*i+2)%3","d=(3*i+2)%3")
s=s.replace("overlay=x='-900+1900*min(1,max(0,(t-{a_:.3f})/0.4))':y='-500+1300*min(1,max(0,(t-{a_:.3f})/0.4))'","overlay=x='1300-2000*min(1,max(0,(t-{a_:.3f})/0.4))':y='900-1400*min(1,max(0,(t-{a_:.3f})/0.4))'")
P="""P=[
(0,1.88,[["الْمُشْكِلَةُ أَنَّكَ تُفَكِّرُ",0],["أَنَّهُ مَعَكَ وَقْتٌ،",1]],'hourglass'),
(2.04,3.115,[["تَلْعَبُ،",1],["تُؤَجِّلُ،",1]],'clock'),
(3.31,3.95,[["تَعْصِي،",1]],'barrier'),
(3.95,6.18,[["وَتَتَصَرَّفُ كَأَنَّكَ ضَامِنٌ",0],["أَنَّكَ تَعِيشُ لِلْغَدِ،",1]],'sun_rise'),
(6.41,7.96,[["الْفُرْصَةُ الَّتِي",0],["عِنْدَكَ الْيَوْمَ",1]],'gift_plain'),
(7.96,9.43,[["يُمْكِنْ بُكْرَةَ",0],["تُنْحَرَمُ مِنْهَا،",1]],'closed_door'),
(9.91,10.51,[["فَابْدَأْ.",1]],'stairs'),
(10.51,11.39,[],'summit'),
(11.39,12.335,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["فَابْدَأْ الْيَوْمَ",1],["ذِكْرَى",0]]
FX=['tick','swish','click','rustle','pop','drop','thud','swish','pop','thud']
"""
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,1.88,2.04,2.46,2.63,3.115,3.31,3.73,3.95,4.685,6.18,6.41,9.43,9.91,10.51,11.39,12.335]
    A=[0.06,2.15,2.25,2.65,3.01,3.52,3.96,4.3,4.58,5.17,6.67,6.88,9.96,10.63,11.2,13.6,14.17]
    return float(np.interp(t,T,A))
'''
s=re.sub(r"def m\(t\):\n.*?    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build39.py','w').write(s)
H,W=2304,1296
yy,xx=np.mgrid[0:H,0:W];t=yy/H
c0=np.array([18,20,58]);c1=np.array([52,30,34])
img=c0*(1-t[...,None])+c1*t[...,None]
g=np.exp(-(((xx-W*0.05)/(W*0.5))**2+((yy-H*0.5)/(H*0.3))**2))
img=img+g[...,None]*np.array([150,80,20])
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save('c/bg31.png')
