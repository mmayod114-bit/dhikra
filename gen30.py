import re,numpy as np
from PIL import Image
s=open('build29.py').read()
s=s.replace("'hijab_az.mp4'","'hijab_az2.mp4'")
# motions: overshoot/bounce
s=s.replace("pre=f\"scale=w='trunc(iw*(0.72+0.28*(1-{E}))/2)*2':h='trunc(ih*(0.72+0.28*(1-{E}))/2)*2':eval=frame,\"","pre=f\"scale=w='trunc(iw*(0.72+0.28*(1-{E})+0.1*sin(3.14159*{U}))/2)*2':h='trunc(ih*(0.72+0.28*(1-{E})+0.1*sin(3.14159*{U}))/2)*2':eval=frame,\"")
s=s.replace("pre=f\"scale=w='trunc(iw*(0.5+0.5*(1-{E}))/2)*2':h='trunc(ih*(0.5+0.5*(1-{E}))/2)*2':eval=frame,\"","pre=f\"scale=w='trunc(iw*(0.5+0.5*(1-{E})+0.18*sin(3.14159*{U}))/2)*2':h='trunc(ih*(0.5+0.5*(1-{E})+0.18*sin(3.14159*{U}))/2)*2':eval=frame,\"")
s=s.replace("xy=f\"x='0':y='-320*{E}+10*sin(4*t)*{U}'\"","xy=f\"x='0':y='-320*{E}*cos(9*{U})+10*sin(4*t)*{U}'\"")
# streak transitions
s=s.replace("    last=\"bg\"\n","    base=L+3+len(tm)\n    for k_ in range(1,len(tm)): ins+=[\"-loop\",\"1\",\"-framerate\",\"60\",\"-t\",\"0.6\",\"-i\",\"c/streak.png\"]\n    last=\"bg\"\n",1)
s=s.replace("    fc.append(f\"[{last}][{L+1}:v]overlay[v]\")","    for k_ in range(1,len(tm)):\n        a_=tm[k_][0]\n        fc.append(f\"[{base+k_-1}:v]format=rgba,setpts=PTS+{a_:.3f}/TB[sk{k_}]\")\n        fc.append(f\"[{last}][sk{k_}]overlay=x='-700+1900*min(1,max(0,(t-{a_:.3f})/0.45))':y=0:eof_action=pass[st{k_}]\");last=f\"st{k_}\"\n    fc.append(f\"[{last}][{L+1}:v]overlay[v]\")",1)
S={}
S['students_gate']='<path d="M14 24 V186 M186 24 V186" stroke="#c9965a" stroke-width="12" stroke-linecap="round"/><path d="M14 52 H186 M14 120 H186" stroke="#c9965a" stroke-width="8"/><path d="M52 24 V186 M100 24 V186 M148 24 V186" stroke="#c9965a" stroke-width="6" opacity=".7"/><circle cx="62" cy="86" r="17" fill="#d8cbb8"/><path d="M36 188 L44 116 Q62 104 80 116 L88 188Z" fill="#d8cbb8"/><rect x="76" y="118" width="22" height="34" rx="7" fill="#ff8a4a" stroke="#fff" stroke-width="3"/><circle cx="140" cy="92" r="16" fill="#c9bfe0"/><path d="M116 188 L124 120 Q140 108 156 120 L164 188Z" fill="#c9bfe0"/><rect x="152" y="124" width="22" height="34" rx="7" fill="#3a6fd6" stroke="#fff" stroke-width="3"/>'
S['wind_book']='<path d="M70 124 Q100 104 130 124 V60 Q100 40 70 60Z" fill="#fff"/><path d="M130 124 Q160 104 190 124 V60 Q160 40 130 60Z" fill="#f4e3b8"/><path d="M80 78 H120 M80 94 H120 M80 110 H112 M140 78 H180 M140 94 H180" stroke="#8a5a2b" stroke-width="4"/><path d="M62 130 H198 L180 164 H80Z" fill="#8a5a2b" stroke="#c9965a" stroke-width="4" stroke-linejoin="round"/><path d="M82 164 V186 M178 164 V186" stroke="#8a5a2b" stroke-width="8" stroke-linecap="round"/><path d="M4 56 H44 Q58 56 58 44 M4 90 H54 M4 124 H40 Q54 124 54 138" stroke="#c9bfe0" stroke-width="8" fill="none" stroke-linecap="round"/>'
S['mosque_dawn']='<circle cx="100" cy="120" r="80" fill="#FFD21F" opacity=".14"/><path d="M40 176 V132 Q40 84 100 66 Q160 84 160 132 V176Z" fill="#fff"/><rect x="28" y="176" width="144" height="12" rx="5" fill="#c9bfe0"/><rect x="168" y="62" width="14" height="116" rx="4" fill="#fff"/><path d="M164 62 L175 40 L186 62Z" fill="#fff"/><path d="M100 66 V48" stroke="#FFD21F" stroke-width="6"/><path d="M92 36 A12 12 0 1 0 108 52 A9 9 0 1 1 92 36Z" fill="#FFD21F"/><path d="M74 176 V138 A26 26 0 0 1 126 138 V176Z" fill="#2a2150"/>'
S['protest']='<g fill="#d8cbb8"><circle cx="40" cy="96" r="14"/><path d="M20 184 L26 116 Q40 108 54 116 L60 184Z"/></g><g fill="#fff"><circle cx="100" cy="82" r="15"/><path d="M78 184 L84 108 Q100 100 116 108 L122 184Z"/></g><g fill="#c9bfe0"><circle cx="160" cy="96" r="14"/><path d="M140 184 L146 116 Q160 108 174 116 L180 184Z"/></g><path d="M40 70 V30 M100 56 V14 M160 70 V26" stroke="#8a5a2b" stroke-width="7" stroke-linecap="round"/><rect x="14" y="8" width="52" height="30" rx="4" fill="#fff" stroke="#c9965a" stroke-width="3"/><rect x="74" y="-2" width="52" height="30" rx="4" fill="#FFD21F" stroke="#c9965a" stroke-width="3"/><rect x="134" y="4" width="52" height="30" rx="4" fill="#fff" stroke="#c9965a" stroke-width="3"/>'
icons="".join(f"ic['{k}']={v!r}\n" for k,v in S.items())
P=re.search(r"P=\[\n.*?\n\]\nEND=.*?\n",s,flags=re.S).group(0)
P=P.replace("'school_gate'","'students_gate'").replace("'candle_wind!'","'wind_book!'").replace("'lighthouse'","'mosque_dawn'")
P=P.replace("(32.78,33.79,[[","(31.95,32.78,[],'protest'),\n(32.78,33.79,[[")
FXm={'students_gate':'thud','barrier':'click','kids_hijab':'pop','board_teacher':'tick','map_pin':'pop','board_blocked':'thud','scale_banner':'swish','rewind':'swish','scarf':'rustle','bubble_dots':'tick','eraser':'rustle','wall':'thud','quran_rest':'rustle','wind_book':'swish','wind_lines':'swish','circle_fill':'pop','mosque_dawn':'pop','paper_stamp':'gavel','hijab_trio':'rustle','pillar':'thud','protest':'rustle'}
keys=re.findall(r"\],(?:'([a-z_0-9]+)!?'|None)\),",P)+re.findall(r"\[\],'([a-z_]+)'\)",P)
# keep order: parse sequentially
rows=re.findall(r"^\(.*\),?$",P,flags=re.M)
FX=[]
for r in rows:
    mm=re.search(r",(?:'([a-z_0-9]+)!?'|None)\),?$",r)
    FX.append(FXm.get(mm.group(1),'swish') if mm and mm.group(1) else 'swish')
FX+=['thud']
P+=f"FX={FX!r}\n"
s=re.sub(r"P=\[\n.*?\n\]\nEND=.*?\nFX=.*?\n",lambda m_:icons+P,s,count=1,flags=re.S)
newm='''def m(t):
    T=[0,2.66,2.77,6.58,6.74,9.61,9.78,11.75,11.83,12.42,12.6,14.33,14.48,16.32,16.51,19.03,19.16,19.92,20.08,21.325,22.95,28.14,28.46,31.91,32.78,33.79]
    A=[0.07,2.37,2.85,6.09,6.35,9.53,9.69,11.74,11.94,13.15,13.32,14.3,14.42,16.31,17.1,19.47,19.79,20.57,20.72,21.84,22.86,28.33,28.66,32.78,35.7,36.71]
    v=float(np.interp(t,T,A))
    if t<=0.01 or any(abs(t-q)<0.02 for q in T): return v
    c=[(abs(d0-v),d0) for d0,w0 in DP_ if abs(d0-v)<0.15 and w0>=0.06]
    return (min(c)[1]+0.02) if c else v
'''
s=re.sub(r"def m\(t\):\n    T=.*?\n    return float\(np\.interp\(t,T,A\)\)\n",lambda m_:newm,s,count=1,flags=re.S)
open('build30.py','w').write(s)
# streak png
yy,xx=np.mgrid[0:1920,0:700]
band=np.exp(-(((xx-350)-0.28*(yy-960))/70.0)**2)*0.30
img=np.zeros((1920,700,4),dtype=np.uint8);img[...,:3]=255;img[...,3]=(band*255).astype(np.uint8)
Image.fromarray(img,'RGBA').save('c/streak.png')
