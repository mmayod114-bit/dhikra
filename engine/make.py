#!/usr/bin/env python3
"""Config-driven ذِكْرَى builder.  usage: python3 engine/make.py spec.json [--dry]
Workdir (spec['workdir']) needs c/ (wm.png) ; fx/ is filled from repo fx_all + sfx_cc0 automatically."""
import json,sys,os,shutil,glob,subprocess
E=os.path.dirname(os.path.abspath(__file__));R=os.path.dirname(E)
spec_p=os.path.abspath(sys.argv[1]);S=json.load(open(spec_p))
def _r(p): return p if os.path.isabs(p) or os.path.exists(p) else os.path.join(R,p)
S['audio']=os.path.abspath(_r(S['audio']));S['icons']=[os.path.abspath(_r(i)) for i in S['icons']]
wd=os.path.abspath(S.get('workdir') or os.getcwd())
os.makedirs(wd+'/c',exist_ok=True);os.makedirs(wd+'/fx',exist_ok=True);os.chdir(wd)
if not os.path.exists('c/wm.png'): shutil.copy(E+'/assets_wm.png','c/wm.png')
for f in glob.glob(R+'/fx_all/*.wav'):
    d='fx/'+os.path.basename(f)
    if not os.path.exists(d): shutil.copy(f,d)
for f in glob.glob(R+'/sfx_cc0/*.wav'):
    d='fx/kn_'+os.path.basename(f)
    if not os.path.exists(d): shutil.copy(f,d)
sys.path.insert(0,E)
if S.get('assets_py'): exec(open(os.path.join(E,S['assets_py'])).read())
S['design_py']=os.path.join(E,S['design_py'])
json.dump(S,open('spec_run.json','w'),ensure_ascii=False)
import sound_patch
t=open(E+'/template.py').read()
name=S['name'];open(f'build_{name}.py','w').write(sound_patch.patch(t,S['sound_var'],S['sound_trn']))
env=dict(os.environ);env['PYTHONPATH']=E
if '--dry' in sys.argv: env['DRY']='1'
if '--smoke' in sys.argv: env['SMOKE']='1'
rc=subprocess.call([sys.executable,f'build_{name}.py','spec_run.json'],env=env)
if rc==0 and '--dry' not in sys.argv and '--smoke' not in sys.argv and os.path.exists(S['out']):  # tame peaks: loud SFX push true peak above 0 dBTP
    subprocess.call(['ffmpeg','-v','error','-y','-i',S['out'],'-c:v','copy','-af','volume=-1.8dB,alimiter=limit=0.78:attack=2:release=40','-c:a','aac','-b:a','192k',S['out'][:-4]+'_f.mp4'])
sys.exit(rc)
