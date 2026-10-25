import numpy as np, subprocess, json
from PIL import Image
from playwright.sync_api import sync_playwright
S="صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ"
# (table_start, table_end, lines[[text,yellow]...], size)
cards=[
(0,1.322,[["النَّبِيُّ "+S,0],["كَانَ يَقُولُ",1]],64),
(1.552,2.502,[[S,1]],92),
(2.502,3.962,[["أَوْ عَلَيْهِ الصَّلَاةُ وَالسَّلَامُ",0]],84),
(3.962,5.152,[["مَا فِي خِيَارٍ ",0],["ثَالِثٍ",1]],96),
(5.152,6.122,[["إِلَّا اللَّهُ",0],[S,1]],80),
(6.122,8.142,[["بَعْرِفْ أَنَّهَا بِتَطْلَعْ مَعَاكْ",0],["بِسَبَبِ السُّرْعَةْ ⏩",1]],74),
(8.142,10.152,[["حَتَّى ابْنُ عُثَيْمِينَ",1],["رَحْمَةُ اللَّهِ عَلَيْهِ",0]],80),
(10.152,12.782,[["قَبْلَ أَكْثَرَ مِنْ عِشْرِينَ سَنَةً",0],["نَبَّهَ عَلَى هَذَا الشَّيْءِ",1]],72),
(12.782,14.332,[["قَوْلُ النَّبِيِّ",0],["إِشْ؟",1]],96),
(14.332,15.782,[["قَوْلُ النَّبِيِّ إِذَا مَرَرْتَ بِقَبْرٍ",0]],72),
(15.782,17.472,[[S,1],[S,0]],80),
(17.472,18.522,[["هِيَ بَيْنِي وَبَيْنَ اللَّهِ",0],["يَخْزِيكَ الشَّيْطَانْ",1]],78),
(18.522,19.462,[["ذِكْرٌ لَكَ ",0],["أَجْرٌ ★",1]],110),
(19.462,20.8,[["وَاللَّهُ الْمُسْتَعَانْ",0]],92),
]
anch=[(0,.08),(1.322,1.42),(1.552,1.75),(6.012,5.96),(6.122,6.13),(11.472,11.2),(12.562,13.75),(12.782,14.12),(17.472,17.69),(19.162,22.9),(19.462,23.9),(20.352,25.0)]
tx,ax=zip(*anch)
m=lambda t: float(np.interp(t,tx,ax))
tm=[]
for i,(s,e,l,z) in enumerate(cards):
    a=m(s); b=m(cards[i+1][0]) if i+1<len(cards) else 25.2
    if i==13: b=25.2
    tm.append((a,b))
tm[0]=(0.0,tm[0][1])
tm.append((25.2,29.5))
cards.append((0,0,[["إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ۚ يَا أَيُّهَا الَّذِينَ آمَنُوا",0],["صَلُّوا عَلَيْهِ وَسَلِّمُوا تَسْلِيمًا",1],["﴿الأحزاب: ٥٦﴾  ·  ذِكْرَى",0]],54))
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
vo="/root/.claude/uploads/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/61a1b965-VID_20261012_215003_466_1_1________.mp3"
T=29.5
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
cmd+=["-filter_complex",fc2+";"+";".join(parts),"-map","[v]","-map","[a]","-c:v","libx264","-pix_fmt","yuv420p","-crf","20","-preset","fast","-c:a","aac","-b:a","160k","-t",str(T),"salat_kamila.mp4"]
r=subprocess.run(cmd,capture_output=True,text=True);print(r.stderr[-1500:])
print([(round(a,2),round(b,2)) for a,b in tm])
