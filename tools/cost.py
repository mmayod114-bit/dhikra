#!/usr/bin/env python3
"""Minutes used this month by GitHub Actions in this repo (REST via gh). usage: python3 tools/cost.py"""
import subprocess,json,datetime as dt
R='mmayod114-bit/dhikra';m=dt.datetime.now(dt.timezone.utc).strftime('%Y-%m')
out=subprocess.run(['gh','api',f'repos/{R}/actions/runs?per_page=100&created=>={m}-01','--jq','.workflow_runs'],capture_output=True,text=True).stdout
runs=json.loads(out or '[]');tot={}
for r in runs:
    a=dt.datetime.fromisoformat(r['run_started_at'].replace('Z','+00:00'));b=dt.datetime.fromisoformat(r['updated_at'].replace('Z','+00:00'))
    tot[r['name']]=tot.get(r['name'],0)+max(1,round((b-a).total_seconds()/60))
for k,v in sorted(tot.items(),key=lambda x:-x[1]):print(f'{v:5d} min  {k}')
print('total',sum(tot.values()),'of 2000 free (private repo); rough, rounded up per run')
