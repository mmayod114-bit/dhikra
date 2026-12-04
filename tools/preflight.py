#!/usr/bin/env python3
"""Check a web job folder before rendering: python tools/preflight.py web_jobs/<id>"""
import sys,os,json,subprocess
d=sys.argv[1];bad=[]
a=os.path.join(d,'audio.mp3');t=os.path.join(d,'text.txt')
if not os.path.exists(a):bad.append('no audio.mp3')
elif os.path.getsize(a)>8e6:bad.append('audio > 8MB')
else:
    r=subprocess.run(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',a],capture_output=True,text=True)
    try:
        du=float(r.stdout);print('audio',round(du,1),'s')
        if du>180:bad.append('audio > 180s (too long for the runner)')
    except:bad.append('audio unreadable')
if not os.path.exists(t):bad.append('no text.txt')
else:
    L=[l for l in open(t,encoding='utf8').read().splitlines() if l.strip()];print('lines',len(L))
    if not L:bad.append('empty text')
    for w in ('ﷺ',):
        if any(w in l for l in L):print('warn: glyph',w,'may break in fonts')
o=os.path.join(d,'opts.json')
if os.path.exists(o):
    try:json.load(open(o))
    except:bad.append('opts.json invalid')
print('FAIL: '+'; '.join(bad) if bad else 'OK');sys.exit(1 if bad else 0)
