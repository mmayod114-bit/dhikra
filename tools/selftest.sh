#!/bin/bash
# Run BEFORE pushing any engine change:  tools/selftest.sh   (about 1 min, no quota)
set -e; cd "$(dirname "$0")/.."
python3 - <<'P'
import json,sys,random,subprocess
sys.path.insert(0,'engine');import director
sp=json.load(open('render_jobs/fajr.json'));C=sp['cards']
for sd in range(4):
    s=dict(sp);s['design']=director.vary(sp['design'],C,[random.random() for _ in C],{},seed=sd);s['name']='st%d'%sd;s['workdir']='/tmp/st%d'%sd
    json.dump(s,open('/tmp/st_spec%d.json'%sd,'w'),ensure_ascii=False)
    for c in (['engine/validate.py'],['engine/make.py','--dry']):
        a=[c[0],'/tmp/st_spec%d.json'%sd]+c[1:]
        r=subprocess.run(['python3']+a,capture_output=True,text=True)
        if r.returncode:print('FAIL seed',sd,a[0],(r.stdout+r.stderr)[-400:]);sys.exit(1)
print('dry+validate ok x4')
P
mkdir -p /tmp/st0 && python3 engine/make.py /tmp/st_spec0.json --smoke >/dev/null 2>&1 && ls /tmp/st0/smoke.mp4 >/dev/null && echo "smoke render ok"
