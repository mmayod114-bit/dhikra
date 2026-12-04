#!/usr/bin/env python3
"""Reads mon.log + render.log in a result dir, prints the likely cause of a slow/failed render and rewrites status.json with a 'reason'."""
import sys,os,re,json
d=sys.argv[1];mon=os.path.join(d,'mon.log');lg=os.path.join(d,'render.log')
peak=0;tops=[]
if os.path.exists(mon):
    for l in open(mon,errors='ignore'):
        m=re.search(r'top=(\w+):(\d+)',l)
        if m:peak=max(peak,int(m.group(2))//1024);tops.append(m.group(1))
txt=open(lg,errors='ignore').read() if os.path.exists(lg) else ''
r=[]
if peak>6500:r.append(f'memory peak {peak} MB (near the 7 GB limit): too many layers; shorten the text or use fewer cards')
if 'GUARD:' in txt:r.append('first render stalled or failed; retried at 20 fps')
if 'FAIL:' in txt:r.append('validation failed: '+txt.split('FAIL:')[1].strip().splitlines()[0][:120])
if 'audio >' in txt:r.append('audio too long')
if 'Traceback' in txt:r.append('python error: '+[l for l in txt.splitlines() if l.strip()][-1][:160])
reason='; '.join(r) or 'unknown (see render.log)'
print('DIAGNOSE peak_mb=%d reason=%s'%(peak,reason))
sf=os.path.join(d,'status.json')
try:
    s=json.load(open(sf))
except Exception:s={}
if s.get('state')!='done':s['reason']=reason;json.dump(s,open(sf,'w'),ensure_ascii=False)
