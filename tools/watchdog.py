#!/usr/bin/env python3
"""Runs on GitHub (cron). Retries failed web jobs with a lighter fps (max 3 attempts) and deletes web-* result branches older than 7 days.
Needs env GITHUB_TOKEN, GITHUB_REPOSITORY. No Claude involved."""
import os,json,urllib.request,urllib.error,datetime as dt
R=os.environ['GITHUB_REPOSITORY'];T=os.environ['GITHUB_TOKEN']
def api(path,method='GET',body=None):
    rq=urllib.request.Request('https://api.github.com/repos/'+R+path,method=method,data=json.dumps(body).encode() if body else None,headers={'Authorization':'Bearer '+T,'Accept':'application/vnd.github+json'})
    try:
        with urllib.request.urlopen(rq,timeout=30) as r:
            x=r.read();return json.loads(x) if x else {}
    except urllib.error.HTTPError as e:
        return {'_err':e.code}
now=dt.datetime.now(dt.timezone.utc)
def age(s):return (now-dt.datetime.fromisoformat(s.replace('Z','+00:00'))).total_seconds()
runs=api('/actions/workflows/web_job.yml/runs?per_page=50').get('workflow_runs',[])
by={}
for r in runs:
    n=r.get('name','')
    if n.startswith('web '):by.setdefault(n[4:],[]).append(r)   # newest first
FPS=['30','24','20']
for jid,rs in by.items():
    last=rs[0]
    if last['status']!='completed' or age(last['created_at'])>4*3600:continue
    failed=last['conclusion'] in('failure','cancelled','timed_out')
    if not failed:
        st=api('/contents/status.json?ref=web-'+jid)
        if st.get('_err'):continue
        import base64
        try:failed=json.loads(base64.b64decode(st['content']))['state']=='failed'
        except Exception:continue
    if not failed:continue
    if len(rs)>=3:print(jid,'gave up after',len(rs));continue
    fps=FPS[min(len(rs),2)];print(jid,'retry fps',fps)
    api('/actions/workflows/web_job.yml/dispatches','POST',{'ref':'main','inputs':{'id':jid,'fps':fps}})
# cleanup old result branches
for ref in api('/git/matching-refs/heads/web-') or []:
    sha=ref['object']['sha'];c=api('/commits/'+sha)
    d=(c.get('commit') or {}).get('committer',{}).get('date')
    if d and age(d)>7*86400:
        api('/git/'+ref['ref'],'DELETE');print('deleted',ref['ref'])
