import numpy as np, subprocess, glob, wave, re
from PIL import Image
from playwright.sync_api import sync_playwright
U='/root/.claude/uploads/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/'
vo=glob.glob(U+'58983e62*.mp3')[0]
dur=float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',vo]))
subprocess.run(['ffmpeg','-v','error','-y','-i',vo,'-ac','1','-ar','16000','d.wav'])
w=wave.open('d.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
f=160;n=len(x)//f;e=20*np.log10(np.sqrt((x[:n*f].reshape(n,f)**2).mean(1))+1);v=e>e.max()-26
ap=[];s=None
for i in range(n):
    if not v[i] and s is None:s=i
    if v[i] and s is not None:
        if i-s>=15 and s>0:ap.append((s/100,i/100))
        s=None
vi=np.where(v)[0];a0,a1=vi[0]/100,vi[-1]/100
# table pauses
tb=[(float(re.sub(r'.*\((\d+):(\d+(?:\.\d+)?) - (\d+):(\d+(?:\.\d+)?)\).*',lambda m:str(int(m[1])*60+float(m[2])),l)),float(re.sub(r'.*\((\d+):(\d+(?:\.\d+)?) - (\d+):(\d+(?:\.\d+)?)\).*',lambda m:str(int(m[3])*60+float(m[4])),l))) for l in open(U+'bc925160-attachment.txt',encoding='utf8') if l.strip().startswith('* ')]
tp=[(tb[i][1],tb[i+1][0]) for i in range(len(tb)-1) if tb[i+1][0]-tb[i][1]>=0.15]
anch=[(0,a0)];off=a0
for t0,t1 in tp:
    c=[p for p in ap if abs(p[0]-(t0+off))<0.5 and p[0]>anch[-1][1]]
    if c:
        p=min(c,key=lambda p:abs(p[0]-(t0+off)));anch+= [(t0,p[0]),(t1,p[1])];off=p[0]-t0
anch.append((tb[-1][1],a1));
anch=sorted(set(anch));tx,ax=zip(*anch);print(len(anch),'anchors, audio',a0,a1,dur)
m=lambda t: float(np.interp(t,tx,ax))
ic={
'cig':'<rect x="20" y="118" width="120" height="26" rx="4" fill="#fff"/><rect x="140" y="118" width="40" height="26" rx="4" fill="#ff9a3c"/><path d="M60 110 C40 80 80 70 60 40 M100 110 C80 80 120 70 100 40 M140 110 C120 80 160 70 140 40" stroke="#cfe3ff" stroke-width="6" fill="none" stroke-linecap="round"/>',
'lungs':'<path d="M100 40 V90" stroke="#fff" stroke-width="8"/><path d="M96 90 C60 70 30 110 38 160 C44 180 80 170 96 150Z M104 90 C140 70 170 110 162 160 C156 180 120 170 104 150Z" fill="#ff7a7a" stroke="#fff" stroke-width="5"/>',
'coins':'<circle cx="70" cy="120" r="40" fill="#FFD21F"/><circle cx="125" cy="95" r="40" fill="#FFB800"/><circle cx="125" cy="95" r="26" fill="none" stroke="#fff" stroke-width="5"/><path d="M30 30 L170 170" stroke="#ff4d4d" stroke-width="12" stroke-linecap="round"/>',
'coinsok':'<circle cx="70" cy="125" r="40" fill="#FFD21F"/><circle cx="125" cy="95" r="40" fill="#FFB800"/><circle cx="125" cy="95" r="26" fill="none" stroke="#fff" stroke-width="5"/><circle cx="70" cy="125" r="26" fill="none" stroke="#fff" stroke-width="5"/>',
'smell':'<path d="M30 60 q20 -20 40 0 t40 0 t40 0 M30 100 q20 -20 40 0 t40 0 t40 0 M30 140 q20 -20 40 0 t40 0 t40 0" stroke="#d9ffb0" stroke-width="9" fill="none" stroke-linecap="round"/>',
'warn':'<path d="M100 25 L180 165 H20Z" fill="#FFD21F" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><rect x="92" y="75" width="16" height="50" rx="6" fill="#0b2a6b"/><circle cx="100" cy="143" r="9" fill="#0b2a6b"/>',
'child':'<circle cx="100" cy="55" r="28" fill="#f2d7b0"/><path d="M62 175 L72 92 Q100 78 128 92 L138 175Z" fill="#e8d8b8"/>',
'q':'<text x="100" y="160" font-size="170" text-anchor="middle" fill="#FFD21F" font-family="FreeSerif" font-weight="bold">؟</text>',
'hands':'<path d="M30 80 C30 150 70 175 100 175 C130 175 170 150 170 80 L150 70 C150 120 130 140 100 140 C70 140 50 120 50 70Z" fill="#fff"/><path d="M100 20 l8 18 l-16 0z M70 35 l6 16 l-14 0z M130 35 l6 16 l-14 0z" fill="#FFD21F"/>',
'hour':'<path d="M50 25 H150 M50 175 H150 M60 25 C60 90 140 90 140 25 M60 175 C60 110 140 110 140 175" stroke="#fff" stroke-width="9" fill="none"/><path d="M80 160 H120 L100 130Z" fill="#FFD21F"/>',
'cloud':'<ellipse cx="85" cy="85" rx="50" ry="35" fill="#9fb3d9"/><ellipse cx="130" cy="95" rx="45" ry="32" fill="#8aa0cc"/><path d="M105 110 L85 150 H105 L90 185 L130 135 H110Z" fill="#FFD21F"/>',
'sun':'<circle cx="100" cy="100" r="38" fill="#FFD21F"/><g stroke="#FFD21F" stroke-width="9" stroke-linecap="round"><path d="M100 20V42M100 158V180M20 100H42M158 100H180M43 43L58 58M142 142L157 157M157 43L142 58M58 142L43 157"/></g>',
'heart':'<path d="M100 170 C20 110 30 40 75 40 C92 40 100 55 100 55 C100 55 108 40 125 40 C170 40 180 110 100 170Z" fill="#ff5c7a" stroke="#fff" stroke-width="5"/>',
'flower':'<g fill="#ffb3d1"><circle cx="100" cy="55" r="28"/><circle cx="145" cy="90" r="28"/><circle cx="128" cy="140" r="28"/><circle cx="72" cy="140" r="28"/><circle cx="55" cy="90" r="28"/></g><circle cx="100" cy="100" r="22" fill="#FFD21F"/>',
'shield':'<path d="M100 20 L170 45 V100 C170 140 135 165 100 182 C65 165 30 140 30 100 V45Z" fill="#3fbf7f" stroke="#fff" stroke-width="6"/><path d="M65 100 L92 128 L140 72" stroke="#fff" stroke-width="12" fill="none" stroke-linecap="round" stroke-linejoin="round"/>',
}
cards=[
(0,2.482,[["الدُّخَانْ فِي",0],["خَمْسِ مَعَاصِي",1]],'cig'),
(2.942,3.652,[["ضَرَرُ النَّفْسِ",1]],'lungs'),
(3.652,4.702,[["وَإِضَاعَةُ الْمَالِ",1]],'coins'),
(4.702,6.772,[["إِذَا الْمُسْلِمِينَ بِسَبَبِ",0],["الرَّائِحَةِ الْكَرِيهَةِ",1]],'smell'),
(6.772,8.062,[["الْمُجَاهَرَةُ",1],["بِالْمَعْصِيَةِ",0]],'warn'),
(8.062,9.472,[["وَإِسَاءَةٌ",0],["لِلْأَطْفَالْ",1]],'child'),
(9.472,10.822,[["طَيِّبْ، إِشْ الْحَلّْ؟",1]],'q'),
(10.822,13.312,[["أَوَّلًا: الدُّعَاءُ وَالْعَزْمُ",1],["عَلَى أَنَّكَ تَتْرُكُهُ",0]],'hands'),
(13.312,14.812,[["ثَانِيًا:",0],["أَنَّكَ تَصْبُرْ",1]],'hour'),
(14.812,18.062,[["طَبِيعِي جِدًّا رَحْ تَجِيكْ",0],["أَعْرَاضِ انْسِحَابٍ وَعَصَبِيَّةٍ زَائِدَةٍ",1]],'cloud'),
(18.062,20.652,[["لَكِنْ وَاللَّهْ كُلُّهَا",0],["فَتْرَةْ قَصِيرَةْ وَرَحْ تَرُوحْ",1]],'sun'),
(20.652,24.032,[["ثَالِثًا: فَكِّرْ كَيْفْ حَيَاتَكَ",0],["رَحْ تَكُونْ بَعِيدَةْ عَنْ هَذَا الْمَرَضْ",1]],'heart'),
(24.032,25.502,[["رِيحَتَكَ رَحْ تَكُونْ",0],["طَيِّبَةْ",1]],'flower'),
(25.502,26.702,[["تَتَجَنَّبُ",0],["الْأَمْرَاضَ",1]],'shield'),
(26.702,28.532,[["تُوَفِّرْ",0],["مَالَكَ",1]],'coinsok'),
(28.532,31.782,[["وَتُسَاعِدُ مُسْتَقْبَلًا أَنَّكَ تُرَبِّي وُلَادَكَ",0],["بَعِيدَةْ عَنْ هَذَا الْمَرَضْ",1]],'child'),
(31.782,34.0,[["وَاللَّهْ الْمُسْتَعَانْ",1]],None),
]
tm=[]
for i,c in enumerate(cards):
    a=0.0 if i==0 else m(c[0]); b=m(cards[i+1][0]) if i+1<len(cards) else a1+0.6
    if i+1<len(cards) and cards[i+1][0]-c[1]>0.4: b=m(c[1])+0.25
    tm.append((a,b))
T=a1+0.6+4.0; tm.append((a1+0.6,T))
cards.append((0,0,[["﴿وَلَا تُلْقُوا بِأَيْدِيكُمْ إِلَى التَّهْلُكَةِ﴾",1],["[البقرة: ١٩٥]  ·  ذِكْرَى",0]],None))
def H(l,ik):
    sz=[92,92,60,60]
    t="".join(f'<div style="font-size:{(76 if len(l)>1 else 96) if j<2 else 54}px;color:{"#FFD21F" if y else "#fff"};text-shadow:0 0 28px {"#FFB800" if y else "#3aa0ff"},0 0 6px rgba(0,0,0,.4)">{tt}</div>' for j,(tt,y) in enumerate(l))
    ico=f'<svg viewBox="0 0 200 200" width="420" height="420" style="filter:drop-shadow(0 0 30px rgba(120,190,255,.8));margin-bottom:30px">{ic[ik]}</svg>' if ik else ''
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;display:flex;flex-direction:column;align-items:center;justify-content:center;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{ico}<div style="width:980px;line-height:1.5">{t}</div></body>'
with sync_playwright() as p:
    b=p.chromium.launch();pg=b.new_page(viewport={'width':1080,'height':1920})
    for i,c in enumerate(cards):
        pg.set_content(H(c[2],c[3] if len(c)>3 else None));pg.screenshot(path=f'c/c{i}.png',omit_background=True)
    b.close()
N=len(tm)
ins=["-loop","1","-framerate","30","-t",str(T),"-i","c/bg.png"]
fc=["[0:v]crop=1080:1920:x='108+60*sin(t/3)':y='192+80*sin(t/4)'[bg]"]
for i,(a,bb) in enumerate(tm): ins+=["-loop","1","-framerate","30","-t",f"{bb-a:.3f}","-i",f"c/c{i}.png"]
for i,(a,bb) in enumerate(tm): fc.append(f"[{i+1}:v]format=rgba,fade=t=in:st=0:d=0.18:alpha=1,fade=t=out:st={bb-a-0.1:.3f}:d=0.1:alpha=1,setpts=PTS+{a:.3f}/TB[k{i}]")
ins+=["-loop","1","-framerate","30","-t",str(T),"-i","c/wm.png","-i",vo,"-f","lavfi","-t","0.35","-i","anoisesrc=d=0.35:c=pink:a=0.5"]
last="bg"
for i in range(N): fc.append(f"[{last}][k{i}]overlay=eof_action=pass[o{i}]");last=f"o{i}"
fc.append(f"[{last}][{N+1}:v]overlay[v]")
fc.append(f"[{N+2}:a]loudnorm=I=-14:TP=-1.5,apad=whole_dur={T}[va]")
fc.append(f"[{N+3}:a]highpass=f=500,lowpass=f=3500,afade=t=in:d=0.12,afade=t=out:st=0.15:d=0.2,volume=0.1,asplit={N}"+"".join(f"[ws{i}]" for i in range(N)))
for i,(a,bb) in enumerate(tm): fc.append(f"[ws{i}]adelay={int(max(a-0.05,0)*1000)}:all=1[wd{i}]")
fc.append("[va]"+"".join(f"[wd{i}]" for i in range(N))+f"amix=inputs={N+1}:normalize=0,alimiter=limit=0.9[a]")
r=subprocess.run(["ffmpeg","-v","error","-y"]+ins+["-filter_complex",";".join(fc),"-map","[v]","-map","[a]","-c:v","libx264","-pix_fmt","yuv420p","-crf","20","-preset","fast","-c:a","aac","-b:a","160k","-t",str(T),"dukhan.mp4"],capture_output=True,text=True);print(r.stderr[-800:])
