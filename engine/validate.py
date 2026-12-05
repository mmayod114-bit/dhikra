#!/usr/bin/env python3
"""Review a render spec BEFORE the expensive render: python engine/validate.py render_jobs/ID.json
Checks structure, timings, icons, and dry-runs every ffmpeg expression (cam/wipe/dust) on a 0.2s clip. Exit 1 on any error."""
import sys,json,os,subprocess,re
sp=json.load(open(sys.argv[1]));E=[];W=[]
for k in ('audio','cards','design','assets','icons'):
    if k not in sp:E.append('missing '+k)
if E:print('\n'.join(E));sys.exit(1)
if not os.path.exists(sp['audio']):E.append('audio file missing: '+sp['audio'])
C=sp['cards'];D=sp['design']
if not C:E.append('no cards')
g={}
ic={}
for _f in sp['icons']:
    try:
        g={};exec(open(_f).read(),g);ic.update(g.get('S',{}))
    except Exception as e:E.append('icons file: '+str(e))
prev=-1
for i,c in enumerate(C):
    a,b,tx,k=c[0],c[1],c[2],c[3]
    if not(b>a):E.append(f'card {i}: end<=start')
    if a<prev-0.05:E.append(f'card {i}: out of order')
    prev=a
    if b-a<0.3:W.append(f'card {i}: very short {b-a:.2f}s')
    if b-a>9:W.append(f'card {i}: very long {b-a:.1f}s')
    if not tx or any(not str(t[0]).strip() for t in tx):E.append(f'card {i}: empty text')
    if any(len(t[0])>40 for t in tx):W.append(f'card {i}: long line')
    if k and ic and k not in ic:E.append(f'card {i}: icon {k} not in set')
n=len(C)
for w in D.get('wipe_at',[]):
    if not(0<=w<=n):E.append(f'wipe index {w} out of range')
dur=C[-1][1]
if dur>150:E.append(f'video {dur:.0f}s too long for the runner (max 150s)')
# dry-run expressions
def ff(args,tag):
    r=subprocess.run(['ffmpeg','-v','error','-y']+args+['-frames:v','2','-f','null','-'],capture_output=True,text=True)
    if r.returncode:E.append(f'{tag}: '+r.stderr.strip().splitlines()[-1][:200] if r.stderr.strip() else f'{tag}: failed')
ff(['-f','lavfi','-i','color=c=black:s=1200x2200:r=10','-vf',D['cam']],'cam')
hh=D['wipe_hh'];ff(['-f','lavfi','-i','color=c=black:s=1080x1920:r=10','-vf',"format=rgba,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lt("+hh+",min(1,T/0.4))*gte("+hh+",max(0,(T-0.4)/0.4))'"],'wipe')
for k in('dust1_xy','dust2_xy','ring_xy'):
    ff(['-f','lavfi','-i','color=c=black:s=1080x1920:r=10','-f','lavfi','-i','color=c=red:s=200x200:r=10','-filter_complex','[0][1]overlay='+D[k]],k)
if re.fullmatch(r'0x[0-9A-Fa-f]{6}',D.get('wipe_color','')) is None:E.append('bad wipe_color')
for w in W:print('warn:',w)
print('FAIL:\n'+'\n'.join(E) if E else f'OK {n} cards, {dur:.0f}s, {len(D.get("wipe_at",[]))} wipes');sys.exit(1 if E else 0)
