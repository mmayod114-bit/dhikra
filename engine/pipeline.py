#!/usr/bin/env python3
"""One-call helpers (save many turns).
 align  NAME audio.mp3 "spoken text"   -> pushes job, waits for Actions, writes render_jobs/NAME_draft.json (cards grouped by pauses, text WITHOUT tashkeel to fix)
 render NAME                            -> runs render.yml on GitHub, waits, fetches NAME_f.mp4 to work_out/ (re-encoded <30MB if needed)"""
import sys,os,json,subprocess,time,shutil
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));os.chdir(R);REPO='mmayod114-bit/dhikra'
def sh(c,**k): return subprocess.run(c,shell=True,capture_output=True,text=True,**k).stdout.strip()
def wait(pred,t=900):
    for _ in range(t//15):
        v=pred()
        if v: return v
        time.sleep(15)
def align(name,mp3,text):
    shutil.copy(mp3,f'align_jobs/{name}.mp3');open(f'align_jobs/{name}.txt','w').write(text)
    sh(f'git add -A && git commit -qm "align {name}" && git push -q')
    wait(lambda: sh(f'gh run list --repo {REPO} --workflow align --limit 1 --json status -q ".[0].status"')=='completed',20) 
    wait(lambda: (sh('git pull -q --rebase --autostash'),os.path.exists(f'align_out/{name}_free.json'))[1])
    w=json.load(open(f'align_out/{name}_free.json'));cards=[];cur=[]
    for x in w:
        if cur and (x['s']-cur[-1]['e']>0.35 or len(cur)>=4): cards.append(cur);cur=[]
        cur.append(x)
    if cur: cards.append(cur)
    out=[[c[0]['s'],c[-1]['e'],[[' '.join(y['w'] for y in c),1,150]],None] for c in cards]
    json.dump({'name':name,'cards_draft':out,'note':'add tashkeel, split lines, choose icons, AN anchors, design'},open(f'render_jobs/{name}_draft.json','w'),ensure_ascii=False,indent=1)
    print(len(out),'cards drafted ->',f'render_jobs/{name}_draft.json')
def render(name):
    sh(f'git add -A && git commit -qm "render {name}" ; git push -q')
    sh(f'gh workflow run render.yml --repo {REPO} --ref main -f spec=render_jobs/{name}.json');time.sleep(20)
    rid=sh(f'gh run list --repo {REPO} --workflow render --limit 1 --json databaseId -q ".[0].databaseId"')
    c=wait(lambda: sh(f'gh run view {rid} --repo {REPO} --json status,conclusion -q "select(.status==\\"completed\\")|.conclusion"'),1800)
    print('render',c);sh('git fetch origin renders');os.makedirs('work_out',exist_ok=True)
    f=f'work_out/{name}_f.mp4';open(f,'wb').write(subprocess.run(f'git show FETCH_HEAD:{name}_f.mp4',shell=True,capture_output=True).stdout)
    print(sh('git show FETCH_HEAD:qc_report.txt'))
    if os.path.getsize(f)>29*2**20: sh(f'ffmpeg -v error -y -i {f} -c:v libx264 -crf 24 -c:a copy work_out/{name}_s.mp4')
    print(f,os.path.getsize(f))
if __name__=='__main__':
    a=sys.argv[1:]
    {'align':lambda:align(a[1],a[2],a[3]),'render':lambda:render(a[1])}[a[0]]()
