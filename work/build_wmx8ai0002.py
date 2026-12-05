import numpy as np, subprocess, glob, wave, json, sys
SPEC=json.load(open(sys.argv[1]));DG=SPEC['design'];TA,TB,IA,IB=DG.get('text_a',3),DG.get('text_b',1),DG.get('icon_a',2),DG.get('icon_b',1)
from playwright.sync_api import sync_playwright
vo=SPEC['audio']
subprocess.run(['ffmpeg','-v','error','-y','-i',vo,'-ac','1','-ar','16000','e.wav'])
w=wave.open('e.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
f=160;n=len(x)//f;e=20*np.log10(np.sqrt((x[:n*f].reshape(n,f)**2).mean(1))+1);v=e>e.max()-26
ap=[];s=None
for i in range(n):
    if not v[i] and s is None:s=i
    if v[i] and s is not None:
        if i-s>=15 and s>0:ap.append((s/100,i/100))
        s=None
vi=np.where(v)[0];a0,a1=vi[0]/100,vi[-1]/100
tp=[(1.81,2.12),(8.24,8.51),(11.45,11.75),(13.68,14.65)]
anch=[(0,a0)];off=a0
for t0,t1 in tp:
    c=[p for p in ap if abs(p[0]-(t0+off))<0.5 and p[0]>anch[-1][1]]
    if c:
        p=min(c,key=lambda p:abs(p[0]-(t0+off)));anch+=[(t0,p[0]),(t1,p[1])];off=p[0]-t0
anch.append((15.58,a1));anch=sorted(set(anch));tx,ax=zip(*anch);print([(round(a,2),round(b,2)) for a,b in anch]);print(len(anch),'anchors',a0,a1,ap)
AN=[(x,{'a0':a0,'a1':a1}.get(v,v)) for x,v in SPEC['AN']]
ANS={a for a,b in AN}
def m(t):
    v=float(np.interp(t,[a for a,b in AN],[b for a,b in AN]))
    if t in ANS: return v
    c=[(abs(d0-v),d0) for d0,w0 in DP_ if abs(d0-v)<0.14]
    return min(c)[1] if c else v
ic={}
import os
FPS=os.environ.get("FPS","60")
import importlib.util as _iu
for _p in SPEC['icons']:
    _sp=_iu.spec_from_file_location('icm',_p);_m=_iu.module_from_spec(_sp);_sp.loader.exec_module(_m);ic.update(_m.S)
P=[(c[0],c[1],c[2],c[3],*([[tuple(e) for e in c[4]]] if len(c)>4 else [])) for c in SPEC['cards']]
END=SPEC['end']
FX=['pop']*(len(P)+2)

def _dips():
    from scipy.signal import find_peaks
    ee=20*np.log10(np.convolve(np.sqrt((x[:len(x)//160*160].reshape(-1,160)**2).mean(1)),np.ones(3)/3,'same')+1)
    p,pr=find_peaks(-ee,prominence=6,width=(5,None),rel_height=.5)
    return [(i*.01,wd*.01) for i,wd in zip(p,pr['widths']) if ee[i]<66]
DP_=_dips()
A=[(0,0.08),(4.99,4.94),(5.80,5.78),(8.30,8.34),(8.49,9.10)]
def m0(t):
    if t<=8.49: return float(np.interp(t,[a for a,b in A],[b for a,b in A]))
    return t+0.60+0.0095*(t-8.49)
print([round(m(c[0]),2) for c in P])
def m_old(t):
    v=m0(t)
    if t<=0.01 or t>=40.3 or 38.5<t<38.7: return v
    c=[(abs(d0+w0/2-v),d0+w0/2) for d0,w0 in DP_ if abs(d0+w0/2-v)<0.22]
    return min(c)[1]+0.02 if c else v
exec(open(SPEC['design_py']).read())
OFF={}
def crop_png(path):
    from PIL import Image
    im=Image.open(path).convert('RGBA');bb=im.getchannel('A').point(lambda v:255 if v>6 else 0).getbbox()
    if not bb: OFF[path]=(0,0,im.width,im.height);return
    x0,y0,x1,y1=max(bb[0]-6,0),max(bb[1]-6,0),min(bb[2]+6,im.width),min(bb[3]+6,im.height)
    im.crop((x0,y0,x1,y1)).save(path);OFF[path]=(x0,y0,x1-x0,y1-y0)
def fix_xy(xy,path):
    """re-express an overlay position that assumed a full 1080x1920 layer for the cropped layer"""
    ox,oy,bw,bh=OFF.get(path,(0,0,1080,1920))
    if (ox,oy,bw,bh)==(0,0,1080,1920): return xy
    if "(W-w)/2" in xy:
        xy=xy.replace("(W-w)/2",f"(W/2+({ox+bw/2}-W/2)*(w/{bw})-w/2)").replace("(H-h)/2",f"(H/2+({oy+bh/2}-H/2)*(h/{bh})-h/2)");return xy
    import re as _re
    mx=_re.match(r"x='(.*)':y='(.*)'$",xy)
    return f"x='{ox}+({mx.group(1)})':y='{oy}+({mx.group(2)})'" if mx else xy
def build(P,t0,t1,END,out):
    cards=[list(c) for c in P]
    tm=[]
    for i,c in enumerate(cards):
        a=max(m(c[0])-t0,0.0) if i else max(m(c[0])-0.45,0.0)
        b=(m(cards[i+1][0])-t0) if i+1<len(cards) else (t1-t0)
        if i+1<len(cards) and cards[i+1][0]-c[1]>0.4: b=m(c[1])-t0+0.25
        tm.append((a,b))
    D=t1-t0; T=D+0.5+3.5; tm[-1]=(tm[-1][0],D+0.3); tm.append((D+0.3,T))
    cards.append((0,0,END,None))
    layers=[];XL=[]
    with sync_playwright() as p:
        b_=p.chromium.launch();pg=b_.new_page(viewport={'width':1080,'height':1920})
        for i,c in enumerate(cards):
            pg.set_content(H(c[2],c[3],'text'));pg.screenshot(path=f'c/t{i}.png',omit_background=True);crop_png(f'c/t{i}.png')
            layers.append((f'c/t{i}.png',tm[i][0],tm[i][1],'t',i))
            if c[3]:
                pg.set_content(H(c[2],c[3],'icon'));pg.screenshot(path=f'c/k{i}.png',omit_background=True);crop_png(f'c/k{i}.png')
                layers.append((f'c/k{i}.png',tm[i][0],tm[i][1],'k',i))
            for (xk,cx,cy,sz,dl,fxn) in (c[4] if len(c)>4 else []):
                dl=min(dl,max(0.0,(tm[i][1]-tm[i][0])*0.3))
                pgx=b_.new_page(viewport={'width':sz,'height':sz})
                pgx.set_content(f'<body style="margin:0;width:{sz}px;height:{sz}px;background:transparent"><svg viewBox="0 0 200 200" width="{sz}" height="{sz}" style="filter:drop-shadow(8px 10px 0 rgba(0,0,0,.27))">{ic[xk]}</svg></body>');pgx.screenshot(path=f'c/x{len(XL)}.png',omit_background=True);pgx.close()
                XL.append((cx,cy,sz,fxn,tm[i][0]+dl));layers.append((f'c/x{len(XL)-1}.png',tm[i][0]+dl,tm[i][1],'x',len(XL)-1))
        b_.close()
    L=len(layers)
    pi_=[i for i,c in enumerate(cards) if any(len(z)>3 and z[3]==1 for z in c[2])]
    if pi_: pa=tm[pi_[0]][0]-0.2; pb=tm[pi_[-1]][1]+0.05
    ins=["-loop","1","-framerate",FPS,"-t",str(T),"-i",f"c/{SPEC['assets']['bg']}.png"]
    fc=[f"[0:v]{DG['cam']}[bg]"]
    for j,(png,a,bb,kd,i) in enumerate(layers): ins+=["-itsoffset",f"{a:.3f}","-loop","1","-framerate",FPS,"-t",f"{bb-a:.3f}","-i",png]
    for j,(png,a,bb,kd,i) in enumerate(layers): fc.append(f"[{j+1}:v]format=rgba,fade=t=in:st={a:.3f}:d=0.18:alpha=1,fade=t=out:st={bb-0.22:.3f}:d=0.22:alpha=1[k{j}]")
    ins+=["-loop","1","-framerate",FPS,"-t",str(T),"-i","c/wm.png","-ss",f"{t0:.3f}","-t",f"{D:.3f}","-i",vo]
    WIPES=list(DG["wipe_at"]) if "wipe_at" in DG else list(range(DG["wipe_start"],len(tm),DG["wipe_step"]))
    import fxmix;fxmix.render(fxmix.plan(cards,tm,T,12,lambda i:(i*TA+TB),list(WIPES),"switch|clothsnap|keyspace|zipper|tear|woodknock"),T,"fx_mix.wav");ins+=["-i","fx_mix.wav"]
    base=L+3+1
    for k_ in WIPES: ins+=["-f","lavfi","-t","0.8","-i","color=c="+DG["wipe_color"]+":s=1080x1920:r="+FPS]
    nS=len(WIPES)
    for nm in tuple(SPEC['assets'][k] for k in ('dust1','dust2','ring','vig')): ins+=["-loop","1","-framerate",FPS,"-t",str(T),"-i",f"c/{nm}.png"]
    ins+=["-f","lavfi","-t",str(T),"-i","anoisesrc=color=white:amplitude=0.5:sample_rate=44100"]
    for q_ in XL: ins+=["-i",f"fx/{q_[3]}.wav"]
    if pi_: ins+=["-loop","1","-framerate",FPS,"-t",f"{pb-pa:.3f}","-i","c/ink58.png"]
    I1,I2,I3,I4,IA=[base+nS+q for q in range(5)]
    fc.append(f"[{I3}:v]format=rgba[rg]");fc.append(f"[bg][rg]overlay={DG['ring_xy']}:eof_action=pass[b1]")
    fc.append(f"[{I2}:v]format=rgba[d2]");fc.append(f"[b1][d2]overlay={DG['dust2_xy']}:eof_action=pass[b2]")
    fc.append(f"[{I1}:v]format=rgba[d1]");fc.append(f"[b2][d1]overlay={DG['dust1_xy']}:eof_action=pass[b3]")
    last="b3"
    if pi_:
        IP=IA+1+len(XL)
        fc.append(f"[{IP}:v]format=rgba,fade=t=in:st=0:d=0.45:alpha=1,fade=t=out:st={pb-pa-0.35:.3f}:d=0.35:alpha=1,setpts=PTS+{pa:.3f}/TB[pp]")
        fc.append(f"[{last}][pp]overlay=x=0:y='160*pow(max(0,1-(t-{pa:.3f})/0.5),3)':eof_action=pass[b4]");last="b4"
    for j,(png,a,bb,kd,i) in enumerate(layers):
        a_s=a+(0.09 if kd=='k' else 0.0)
        U=f"min(1,max(0,(t-{a_s:.3f})/0.3))"; E=f"pow(1-{U},3)"
        pre=""
        if kd=='x':
            cx,cy,sz,fxn,_a=XL[i];xo=f"min(1,max(0,(t-{a:.3f})/0.4))";xe=f"pow(1-{xo},3)"
            fc.append(f"[k{j}]scale=w='trunc(iw*(0.25+0.75*(1-{xe})+0.2*sin(3.14159*{xo}))/2)*2':h='trunc(ih*(0.25+0.75*(1-{xe})+0.2*sin(3.14159*{xo}))/2)*2':eval=frame[s{j}]")
            fc.append(f"[{last}][s{j}]overlay=x='{cx}-w/2':y='{cy}-h/2+7*sin(4*t+{i})+90*pow(max(0,(t-{bb-0.26:.3f})/0.26),2)':eof_action=pass[o{j}]");last=f"o{j}"
            continue
        if kd=='t':
            d=(i*TA+TB)%5
            if d==0: xy=f"x='280*{E}':y='0'"
            elif d==1: xy=f"x='0':y='-220*{E}'"
            elif d==2:
                pre=f"scale=w='trunc(iw*(0.72+0.28*(1-{E})+0.1*sin(3.14159*{U}))/2)*2':h='trunc(ih*(0.72+0.28*(1-{E})+0.1*sin(3.14159*{U}))/2)*2':eval=frame,"
                xy="x='(W-w)/2':y='(H-h)/2'"
            elif d==4:
                pre=f"scale=w='trunc(iw*(1.28-0.28*(1-{E}))/2)*2':h='trunc(ih*(1.28-0.28*(1-{E}))/2)*2':eval=frame,"
                xy="x='(W-w)/2':y='(H-h)/2'"
            else: xy=f"x='-280*{E}':y='0'"
        else:
            d=(i*IA+IB)%3
            if d==0: xy=f"x='0':y='560*{E}*cos(9*{U})'"
            elif d==1: xy=f"x='{(-1 if i%2 else 1)*320}*{E}':y='10*sin(4*t)*{U}'"
            else:
                pre=f"scale=w='trunc(iw*(0.5+0.5*(1-{E})+0.18*sin(3.14159*{U}))/2)*2':h='trunc(ih*(0.5+0.5*(1-{E})+0.18*sin(3.14159*{U}))/2)*2':eval=frame,"
                xy="x='(W-w)/2':y='(H-h)/2+8*sin(4*t)'"
        xy=fix_xy(xy,png)
        EX=f"90*pow(max(0,(t-{bb-0.26:.3f})/0.26),2)"
        i0=xy.index("y='")+3; xy=xy[:i0]+"("+xy[i0:-1]+")+"+EX+"'"
        if pre:
            fc.append(f"[k{j}]{pre.rstrip(',')}[s{j}]");src=f"s{j}"
        else: src=f"k{j}"
        fc.append(f"[{last}][{src}]overlay={xy}:eof_action=pass[o{j}]");last=f"o{j}"
    for j_,k_ in enumerate(WIPES):
        a_=max(tm[k_][0]-0.35,0.0); iA=base+j_
        pp_="min(1,T/0.7)"
        ang="0"
        hh=DG["wipe_hh"]
        ge="geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lt("+hh+",min(1,T/0.4))*gte("+hh+",max(0,(T-0.4)/0.4))'"
        fc.append(f"[{iA}:v]format=rgba,{ge},setpts=PTS+{a_:.3f}/TB[cl{k_}]")
        fc.append(f"[{last}][cl{k_}]overlay=x=0:y=0:eof_action=pass[st{k_}]");last=f"st{k_}"
    fc.append(f"[{last}][{I4}:v]overlay=x=0:y=0:eof_action=pass[vg]");fc.append(f"[vg][{L+1}:v]overlay[v]")
    N=len(tm)
    fc.append(f"[{L+2}:a]loudnorm=I=-14:TP=-1.5,apad=whole_dur={T}[va0];[va0]asplit=2[va][vsc]")
    fc.append(f"[{L+3}:a][vsc]sidechaincompress=threshold=0.015:ratio=12:attack=4:release=300:makeup=1[wd0]")
    fc.append(f"[{IA}:a]{DG['ambience']},afade=t=in:d=1.2,afade=t=out:st={T-1.8:.2f}:d=1.8[am]")
    for q,(cx,cy,sz,fxn,xa) in enumerate(XL): fc.append(f"[{IA+1+q}:a]adelay={int(max(xa-0.03,0)*1000)}:all=1,volume=0.7[xd{q}]")
    fc.append("[va][am]"+"[wd0]"+"".join(f"[xd{q}]" for q in range(len(XL)))+f"amix=inputs={3+len(XL)}:normalize=0,alimiter=limit=0.9[a]")
    import os
    if os.environ.get('DRY'): print('DRY ok: inputs',len(ins),'filters',len(fc),'chars',len(';'.join(fc)));return
    ins=[y for k_,x_ in enumerate(ins) for y in (["-threads","1","-i"] if x_=="-i" else [x_])]  # 1 decoder thread per input: big RAM saving
    if os.environ.get('SMOKE'): out='smoke.mp4'; T=2.5
    r=subprocess.run(["ffmpeg","-v","error","-y"]+ins+["-filter_complex_threads","1","-filter_complex",";".join(fc),"-map","[v]","-map","[a]","-c:v","libx264","-pix_fmt","yuv420p","-crf","20" if FPS=="30" else "18","-r",FPS,"-preset","veryfast","-threads","2","-c:a","aac","-b:a","192k","-t",str(T),out],capture_output=True,text=True);print(out,r.stderr[-600:])
build(P,0.0,a1+0.3,END,SPEC['out'])
