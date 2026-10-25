import numpy as np, subprocess, json
from PIL import Image
from playwright.sync_api import sync_playwright
cards=[
(0,2.137,[["لَوْ بِتَشُوفْ كُلَّ هَذِهِ الْأَحْدَاثْ",0],["وَمَا بِتَتَأَثَّرْ",1]],60),
(2.667,3.467,[["فَرَاجِعْ",0],["إِيمَانَكَ",1]],100),
(3.467,6.407,[["نَبِيُّنَا عَلَيْهِ الصَّلَاةُ وَالسَّلَامْ",0],["قَالَ عَنْ وَصْفِ الْمُؤْمِنِينَ",1]],58),
(6.407,9.847,[["مَثَلُ الْمُؤْمِنِينَ فِي تَوَادِّهِمْ وَتَرَاحُمِهِمْ وَتَعَاطُفِهِمْ",0],["مَثَلُ الْجَسَدِ",1]],56),
(9.847,13.237,[["إِذَا اشْتَكَى مِنْهُ عُضْوٌ تَدَاعَى لَهُ سَائِرُ الْجَسَدِ",0],["بِالسَّهَرِ وَالْحُمَّى",1]],56),
(13.237,14.887,[["طَيِّبْ، شُو فِي بِئِيدِي",0],["أَسَوِّي؟",1]],80),
(14.887,16.637,[["أَمُرْ بِالْمَعْرُوفِ",1],["وَانْهَ عَنِ الْمُنْكَرِ",0]],80),
(16.637,19.107,[["شُو دَخْلِ الْأَمْرِ بِالْمَعْرُوفِ",0],["وَالنَّهْيِ عَنِ الْمُنْكَرِ؟",1]],64),
(19.107,20.037,[["سُؤَالٌ جَمِيلْ",1]],90),
(20.037,21.737,[["وَرَدَ فِي حَدِيثٍ",0],["أَنَّ نَبِيَّنَا قَالَ",1]],70),
(21.737,24.877,[["وَالَّذِي نَفْسِي بِيَدِهِ",0],["لَتَأْمُرُنَّ بِالْمَعْرُوفِ وَلَتَنْهَوُنَّ عَنِ الْمُنْكَرِ",1]],62),
(24.877,29.237,[["أَوْ لَيُوشِكَنَّ اللَّهُ أَنْ يَبْعَثَ عَلَيْكُمْ عَذَاباً مِنْهُ ثُمَّ تَدْعُونَهُ",0],["فَلَا يَسْتَجِيبُ لَكُمْ",1]],54),
(29.237,31.027,[["وَانْشُرْ عَنْهُمْ",0],["وَعَنْ بَاقِي الْمُسْلِمِينَ",1]],70),
(31.027,34.227,[["وَلَا تَنْسَى تَدْعِي مَعَهُمْ لِإِخْوَانِكَ فِي",0],["السُّودَانْ وَالْإِيجُورْ",1]],62),
(34.467,36.197,[["وَلِكُلِّ الْمُسْلِمِينَ",1]],84),
(36.197,38.0,[["وَاللَّهُ الْمُسْتَعَانْ",0]],92),
]
anch=[(0,.23),(2.137,2.15),(3.467,3.56),(7.197,7.19),(10.997,11.0),(19.467,19.45),(34.227,33.94),(34.467,34.62),(35.347,35.58),(36.197,36.83),(37.077,37.95)]
tx,ax=zip(*anch)
m=lambda t: float(np.interp(t,tx,ax))
tm=[]
for i,(s,e,l,z) in enumerate(cards):
    a=m(s); b=m(cards[i+1][0]) if i+1<len(cards) else 38.9
    tm.append((a,b))
tm[0]=(0.0,tm[0][1])
tm.append((38.9,43.0))
cards.append((0,0,[["اللَّهُمَّ انْصُرْ إِخْوَانَنَا الْمُسْتَضْعَفِينَ فِي كُلِّ مَكَانٍ",1],["﴿وَتَعَاوَنُوا عَلَى الْبِرِّ وَالتَّقْوَى﴾",0],["[المائدة: ٢]  ·  ذِكْرَى",0]],54))
H=lambda lines,z:"".join(f'<div style="font-size:{z*1.65 if j<2 else z*1.0}px;color:{"#FFD21F" if y else "#fff"};text-shadow:0 0 28px {"#FFB800" if y else "#3aa0ff"},0 0 6px rgba(0,0,0,.4)">{t}</div>' for j,(t,y) in enumerate(lines))
with sync_playwright() as p:
    b=p.chromium.launch();pg=b.new_page(viewport={'width':1080,'height':1920})
    for i,(s,e,l,z) in enumerate(cards):
        pg.set_content(f'<body style="margin:0;width:1080px;height:1920px;background:transparent;display:flex;align-items:center;justify-content:center;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center"><div style="width:980px;line-height:1.5">{H(l,z)}</div></body>')
        pg.screenshot(path=f'c/c{i}.png',omit_background=True)
    pg.set_content('<body style="margin:0;width:1080px;height:1920px;background:transparent;direction:rtl;font-family:FreeSerif"><div style="position:absolute;top:90px;width:100%;text-align:center;font-size:56px;color:rgba(255,255,255,.35);font-weight:bold">ذِكْرَى</div></body>')
    pg.screenshot(path='c/wm.png',omit_background=True)
    b.close()
# background gradient
W,Hh=1296,2304
y=np.linspace(0,1,Hh)[:,None]
top=np.array([8,22,70]);bot=np.array([30,110,230])
img=(top+(bot-top)*y[:,:,None]**1.2*np.ones((1,W,1))).astype(np.uint8)
yy,xx=np.mgrid[0:Hh,0:W];g=np.exp(-(((xx-W/2)/500)**2+((yy-Hh*.45)/600)**2))[:,:,None]
img=np.clip(img+g*np.array([25,45,70]),0,255).astype(np.uint8)
Image.fromarray(img).save('c/bg.png')
# ffmpeg
vo=__import__('glob').glob('/root/.claude/uploads/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/11f68e47*.mp3')[0]
T=43.0
ins=["-loop","1","-framerate","30","-t",str(T),"-i","c/bg.png"]
fc=["[0:v]crop=1080:1920:x='108+60*sin(t/3)':y='192+80*sin(t/4)'[bg]"]
for i,(a,bb) in enumerate(tm):
    d=bb-a
    ins+=["-loop","1","-framerate","30","-t",f"{d:.3f}","-i",f"c/c{i}.png"]
for i,(a,bb) in enumerate(tm):
    d=bb-a
    fc.append(f"[{i+1}:v]format=rgba,fade=t=in:st=0:d=0.18:alpha=1,fade=t=out:st={d-0.1:.3f}:d=0.1:alpha=1,setpts=PTS+{a:.3f}/TB[k{i}]")
n=len(tm);ins+=["-loop","1","-framerate","30","-t",str(T),"-i","c/wm.png"]
last="bg"
for i in range(n):
    fc.append(f"[{last}][k{i}]overlay=eof_action=pass[o{i}]");last=f"o{i}"
fc.append(f"[{last}][{n+1}:v]overlay[v]")
ins+=["-i",vo]
# whoosh
fc.append(f"[{n+2}:a]loudnorm=I=-14:TP=-1.5,apad=whole_dur={T}[va]")
ws=[f"anoisesrc=d=0.35:c=pink:a=0.5,highpass=f=400,lowpass=f=3500,afade=t=in:d=0.12,afade=t=out:st=0.15:d=0.2,volume=0.12[w{i}]" for i in range(0)]
fc2=";".join(fc)
cmd=["ffmpeg","-v","error","-y"]+ins+["-f","lavfi","-t","0.35","-i","anoisesrc=d=0.35:c=pink:a=0.5"]
wi=n+3
parts=[f"[{wi}:a]highpass=f=500,lowpass=f=3500,afade=t=in:d=0.12,afade=t=out:st=0.15:d=0.2,volume=0.1,asplit={n}"+"".join(f"[ws{i}]" for i in range(n))]
for i,(a,bb) in enumerate(tm):
    parts.append(f"[ws{i}]adelay={int(max(a-0.05,0)*1000)}:all=1[wd{i}]")
parts.append("[va]"+"".join(f"[wd{i}]" for i in range(n))+f"amix=inputs={n+1}:normalize=0,alimiter=limit=0.9[a]")
cmd+=["-filter_complex",fc2+";"+";".join(parts),"-map","[v]","-map","[a]","-c:v","libx264","-pix_fmt","yuv420p","-crf","20","-preset","fast","-c:a","aac","-b:a","160k","-t",str(T),"ahdath.mp4"]
r=subprocess.run(cmd,capture_output=True,text=True);print(r.stderr[-1500:])
print([(round(a,2),round(b,2)) for a,b in tm])
