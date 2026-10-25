import re,numpy as np
from scipy.io import wavfile
from PIL import Image
sr=44100
def save(n,a,peak):
    a=a/np.max(np.abs(a))*peak; wavfile.write(f'fx/{n}.wav',sr,(a*32767).astype(np.int16))
rng=np.random.default_rng(3)
t=np.arange(int(sr*.12))/sr; save('pop',np.sin(2*np.pi*(700-2500*t)*t)*np.exp(-t*35),.14)
t=np.arange(int(sr*.3))/sr; save('drop',np.sin(2*np.pi*(1200-3000*t)*t)*np.exp(-t*16),.12)
t=np.arange(int(sr*.35))/sr; save('thud',np.sin(2*np.pi*70*t)*np.exp(-t*13),.2)
t=np.arange(int(sr*.05))/sr; nz=rng.standard_normal(len(t)); nz=np.convolve(nz,[1,-1],'same'); save('tick',nz*np.exp(-t*90),.12)
t=np.arange(int(sr*.6))/sr; nz=np.convolve(rng.standard_normal(len(t)),np.ones(3)/3,'same'); save('rustle',nz*(0.6+0.4*np.sin(2*np.pi*17*t))*np.sin(np.pi*t/.6)**2,.07)
t=np.arange(int(sr*1.6))/sr; nz=np.convolve(rng.standard_normal(len(t)),[1,-1],'same'); save('rain',nz*np.sin(np.pi*t/1.6)**1.5,.05)
# swish: filtered pink-ish sweep
t=np.arange(int(sr*.4))/sr; nz=np.cumsum(rng.standard_normal(len(t))); nz-=np.convolve(nz,np.ones(400)/400,'same'); save('swish',nz*np.sin(np.pi*t/.4)**2,.1)
# cascade of 8 pops with rising density
base=np.sin(2*np.pi*(700-2500*np.arange(int(sr*.1))/sr)*np.arange(int(sr*.1))/sr)*np.exp(-np.arange(int(sr*.1))/sr*38)
out=np.zeros(int(sr*1.0)); 
for k in range(8): 
    o=int(sr*(0.02+0.11*k)); out[o:o+len(base)]+=base*(0.5+0.06*k)
save('cascade',out,.12)
s=open('build20.py').read()
s=s.replace("hijab.mp4","ummah.mp4").replace("bg13.png","bg14.png").replace("bf37750f*.mp3","dc04fe63*.mp3").replace("d=(i+2)%4","d=(i+3)%4").replace("d=(i+1)%3","d=(i+2)%3")
def woman(x,y,sc,c1,c2): return f'<g transform="translate({x} {y}) scale({sc})"><path d="M-22 30 C-22 -2 22 -2 22 30 C22 46 30 58 38 76 L-38 76 C-30 58 -22 46 -22 30Z" fill="{c1}"/><path d="M-36 160 L-30 72 H30 L36 160Z" fill="{c2}"/></g>'
def man(x,y,sc,c): return f'<g transform="translate({x} {y}) scale({sc})" fill="{c}"><circle cx="0" cy="22" r="20"/><path d="M-30 150 L-22 56 H22 L30 150Z"/></g>'
I={}
I['bubble_dots']='<path d="M25 30 H175 Q190 30 190 45 V115 Q190 130 175 130 H100 L60 172 V130 H25 Q10 130 10 115 V45 Q10 30 25 30Z" fill="#fff"/><g fill="#FFD21F"><circle cx="65" cy="80" r="11"/><circle cx="100" cy="80" r="11"/><circle cx="135" cy="80" r="11"/></g>'
I['rain_gold']='<ellipse cx="85" cy="62" rx="55" ry="34" fill="#dfe8f5"/><ellipse cx="130" cy="72" rx="46" ry="30" fill="#cfdcf0"/><g stroke="#FFD21F" stroke-width="9" stroke-linecap="round"><path d="M60 118 L52 152 M95 120 L87 160 M130 118 L122 154 M160 122 L153 156"/></g><path d="M40 182 H170" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".6"/>'
I['ummah_row']=man(35,20,.62,'#fff')+woman(80,30,.5,'#d9d2c3','#b9ae98')+man(120,12,.7,'#e4dcf5')+woman(165,30,.5,'#d9d2c3','#b9ae98')+'<path d="M15 185 H185" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/>'
I['one_to_many']='<circle cx="100" cy="100" r="24" fill="#FFD21F"/><g stroke="#fff" stroke-width="5" opacity=".8"><path d="M100 100 L30 40 M100 100 L170 40 M100 100 L25 120 M100 100 L175 120 M100 100 L55 180 M100 100 L145 180"/></g><g fill="#fff"><circle cx="30" cy="40" r="13"/><circle cx="170" cy="40" r="13"/><circle cx="25" cy="120" r="13"/><circle cx="175" cy="120" r="13"/><circle cx="55" cy="180" r="13"/><circle cx="145" cy="180" r="13"/></g>'
I['gem']='<path d="M55 40 H145 L180 85 L100 180 L20 85Z" fill="#6fd3ff" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><path d="M20 85 H180 M55 40 L80 85 L100 180 L120 85 L145 40 M80 85 L100 40 L120 85" stroke="#fff" stroke-width="3.5" fill="none" opacity=".8"/>'
I['sprout2']='<path d="M100 185 V95" stroke="#fff" stroke-width="10" stroke-linecap="round"/><path d="M100 120 C58 120 38 88 44 56 C86 58 108 86 100 120Z" fill="#3fbf7f"/><path d="M100 98 C142 98 164 66 158 34 C116 36 94 64 100 98Z" fill="#7be0a7"/><path d="M45 188 H155" stroke="#8a5a2b" stroke-width="12" stroke-linecap="round"/>'
I['ten']='<circle cx="100" cy="100" r="82" fill="none" stroke="#FFD21F" stroke-width="10"/><text x="100" y="132" font-size="96" text-anchor="middle" fill="#fff" font-family="FreeSerif" font-weight="bold">١٠</text>'
I['gems10']='<g fill="#6fd3ff" stroke="#fff" stroke-width="3">'+''.join(f'<path transform="translate({30+i*34} {30+j*52}) scale(.26)" d="M55 40 H145 L180 85 L100 180 L20 85Z"/>' for j in range(3) for i in range(5) if j*5+i<10)+'</g><path d="M25 175 H175" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in I.items())
P='''P=[
(0.0,1.0,[["تَعْرِفْ أَنَّكَ",0],["لَوْ قُلْتَ:",1]],'bubble_dots'),
(1.25,1.9,[["«اللَّهُمَّ",1],["اغْفِرْ",0]],'rain_gold!'),
(1.9,2.9,[["لِلْمُسْلِمِينَ",0],["وَالْمُسْلِمَاتِ»",1]],'ummah_row'),
(2.94,4.0,[["كَانَ لَكَ",0],["بِكُلِّ مُسْلِمٍ",1]],'one_to_many!'),
(4.1,4.6,[["حَسَنَةٌ",1]],'gem'),
(4.78,5.4,[["وَالْحَسَنَةُ",1]],'sprout2'),
(5.4,5.9,[["بِعَشْرِ",1]],'ten'),
(6.2,7.91,[["أَمْثَالِهَا",1]],'gems10!'),
(9.21,10.4,[["وَاللَّهُ الْمُسْتَعَانُ",1]],None),
]
END=[["اللَّهُمَّ اغْفِرْ لَنَا وَلِلْمُؤْمِنِينَ",1],["ذِكْرَى",0]]
FX=['swish','rain','pop','tick','drop','rustle','tick','cascade','swish','thud']
'''
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
s=re.sub(r"def m\(t\):.*?return float\(np\.interp\(t,T,A\)\)\n","def m(t):\n    return float(t)\n",s,count=1,flags=re.S)
s=s.replace('''"-i",vo,"-f","lavfi","-t","0.35","-i","anoisesrc=d=0.35:c=pink:a=0.5"]''','''"-i",vo]
    for i_ in range(len(tm)): ins+=["-i",f"fx/{FX[i_]}.wav"]''')
s=re.sub(r"    fc\.append\(f\"\[\{L\+3\}:a\]highpass.*?\n    for i,\(a,bb\) in enumerate\(tm\): fc\.append\(f\"\[ws\{i\}\]adelay=",'    for i,(a,bb) in enumerate(tm): fc.append(f"[{L+3+i}:a]adelay=',s,flags=re.S)
s=s.replace("\\\"[ws{i}]adelay","XX")
open('build21.py','w').write(s)
y,x=np.mgrid[0:2304,0:1296]
d=(y/2304)[...,None]
a=np.array([12,10,58])[None,None]*(1-d)+np.array([42,42,142])[None,None]*d
g=np.exp(-(((x-1296*0.5)/(1296*0.6))**2+((y-2304*0.85)/(2304*0.25))**2))[...,None]
a=a+g*np.array([90,60,10])[None,None]*0.5
Image.fromarray(np.clip(a,0,255).astype('uint8')).save('c/bg14.png')
