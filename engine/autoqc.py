#!/usr/bin/env python3
"""Automatic QC without looking at images (saves quota): layout overflow per card + frame sanity + loudness. usage: autoqc.py spec.json"""
import json,sys,os,subprocess,numpy as np
E=os.path.dirname(os.path.abspath(__file__));R=os.path.dirname(E)
S=json.load(open(sys.argv[1]));wd=os.path.abspath(S.get('workdir') or '.');out=[]
os.chdir(wd)
S2=json.load(open('spec_run.json')) if os.path.exists('spec_run.json') else S
ic={}
import importlib.util as iu
for p in S2['icons']:
    sp=iu.spec_from_file_location('m',p);m=iu.module_from_spec(sp);sp.loader.exec_module(m);ic.update(m.S)
exec(open(S2['design_py']).read())
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    b=p.chromium.launch();pg=b.new_page(viewport={'width':1080,'height':1920})
    for i,c in enumerate(S2['cards']):
        pg.set_content(H(c[2],c[3],'text'))
        r=pg.evaluate("Array.from(document.querySelectorAll('.ln')).map(e=>{const b=e.getBoundingClientRect();return [b.left,b.right,b.top,b.bottom]})")
        for l,rr,t,bt in r:
            if l<30 or rr>1050: out.append(f'card {i}: text overflows sides ({l:.0f},{rr:.0f})')
            if bt>1880 or t<60: out.append(f'card {i}: text out of vertical safe area')
    b.close()
vid=[f for f in os.listdir('.') if f.endswith('_f.mp4')]
if vid:
    v=vid[0];d=float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',v]))
    prev=None;diffs=[]
    for k in np.linspace(0.5,d-0.5,14):
        raw=subprocess.run(['ffmpeg','-v','error','-ss',str(k),'-i',v,'-frames:v','1','-vf','scale=54:96','-f','rawvideo','-pix_fmt','gray','-'],capture_output=True).stdout
        a=np.frombuffer(raw,np.uint8).astype(float)
        if len(a)==0: out.append(f'no frame at {k:.1f}');continue
        if a.std()<4: out.append(f'blank-looking frame at {k:.1f}s')
        if prev is not None: diffs.append(np.abs(a-prev).mean())
        prev=a
    if diffs and min(diffs)<0.5: out.append('two sampled frames nearly identical (possible freeze)')
    ln=subprocess.run(['ffmpeg','-nostats','-i',v,'-af','loudnorm=print_format=json','-f','null','-'],capture_output=True,text=True).stderr
    out.append('loudness: '+ln[ln.rfind('"input_i"'):ln.rfind('"input_i"')+60].replace('\n',' '))
open('qc_report.txt','w').write('\n'.join(out) or 'all clear')
print('\n'.join(out) or 'all clear')
