#!/usr/bin/env python3
"""Automatic spec for web jobs: usage autospec.py ID  (needs web_jobs/ID/audio.mp3 + text.txt).
Forced alignment (stable-ts) -> cards from the user's lines -> a proven look (design+icons) not used in the last 2 jobs -> render_jobs/ID.json"""
import json,sys,os,re,copy,random,glob
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));os.chdir(R)
ID=sys.argv[1];D=f'web_jobs/{ID}';DIAC=re.compile('[ً-ْٰـ]')
BAN={'n1','n2','n3','n2b','n3b','tick3','tick4','tick2','mosq','mic','ring1','sajda','whale','speech','qbubble','pinmemo','padx','noentry','dome3'}
LOOKS=['baz','dua2','fajr','ibtila','kursi','roblox','tarkus']
lines=[l.strip() for l in open(f'{D}/text.txt',encoding='utf8').read().splitlines() if l.strip()]
def clean(l):
    l=re.sub(r'^[\s*•·\-–—>]+','',l);l=re.sub(r'^\[[^\]]*\]\s*','',l)
    l=re.sub(r'\[\s*\d{1,2}:\d{2}[^\]]*\]','',l);l=l.replace('*',' ')
    return re.sub(r'\s+',' ',l).strip()
lines=[x for x in (clean(l) for l in lines) if x]
# word-per-line tables -> phrases (break at punctuation after >=3 words, max 6)
if len(lines)>25 and sum(len(l.split()) for l in lines)/len(lines)<3:
    ws=' '.join(lines).split();g=[];cur=[]
    for w in ws:
        cur.append(w)
        if len(cur)>=6 or (len(cur)>=3 and re.search(r'[،,.؟!:؛]$',w)): g.append(' '.join(cur));cur=[]
    if cur: g.append(' '.join(cur))
    lines=g
# 1) alignment
import stable_whisper
m=stable_whisper.load_model('medium',device='cpu')
res=m.align(f'{D}/audio.mp3',' '.join(lines),language='ar')
W=[(w.word.strip(),w.start,w.end) for s in res.segments for w in s.words if w.word.strip()]
toks=[len(l.split()) for l in lines]
if len(W)!=sum(toks):  # fall back: proportional mapping onto aligned words
    n=len(W);tot=sum(toks);cum=0;idx=[]
    for t in toks: idx.append((round(cum/tot*n),round((cum+t)/tot*n)));cum+=t
else:
    cum=0;idx=[]
    for t in toks: idx.append((cum,cum+t));cum+=t
# 2) cards: chunks of <=5 words per line, two display lines each
def sz(s):
    n=len(DIAC.sub('',s));return 190 if n<=8 else 160 if n<=12 else 130 if n<=16 else 110 if n<=22 else 95
FW=[]
for li,(a,b) in enumerate(idx):
    lt=lines[li].split();same=len(W)==sum(toks)
    for k in range(a,b):
        FW.append((lt[k-a] if same else W[k][0],W[k][1],W[k][2],k==b-1))
import director
def make_cards(groups):
    cards=[];gaps=[];pe=0.0
    for g in groups:
        ch=[FW[k] for k in g]
        h=-(-len(ch)//2);l1=' '.join(w[0] for w in ch[:h]);l2=' '.join(w[0] for w in ch[h:]) or l1
        if len(ch)==1: l1,l2=ch[0][0],''
        cards.append([ch[0][1],ch[-1][2],[[l1,0,sz(l1)]]+([[l2,1,sz(l2)]] if l2 else []),None]);gaps.append(ch[0][1]-pe);pe=ch[-1][2]
    for i in range(len(cards)-1): cards[i][1]=max(cards[i][0]+0.5,cards[i+1][0]-0.02)
    cards[0][0]=max(0.1,cards[0][0]-0.1);cards[-1][1]+=0.35
    return cards,gaps
cards,gaps=make_cards(director.pack(FW))
# 3) look: least recently used
LG='web_jobs/looks_log.json'
try: used=json.load(open(LG))
except Exception: used=[]
pool=[l for l in LOOKS if l not in used[-2:]] or LOOKS;look=random.choice(pool)
o={}
try:
    o=json.load(open(f'{D}/opts.json'));look=o['look'] if o.get('look') in LOOKS else look
except Exception: pass
T=json.load(open(f'render_jobs/{look}.json'))
g={};exec(open(T['icons'][0]).read(),g);keys=[k for k in g['S'] if not k.startswith('m_') and k not in BAN]
pool=o.get('icons') or ('lib' if (len(keys)<9 or random.random()<0.55) else 'look')   # small illustrated sets repeat too much -> use the 194-icon library
if pool=='lib':
    gl={};exec(open('engine/icons_lib.py').read(),gl);keys=list(gl['S'])
random.shuffle(keys);last=None
AI=None
if o.get('ai',True):
    try:
        import ai_director;AI=ai_director.plan(FW,keys,look)
    except Exception as e: print('ai_director error',str(e)[:100])
if AI: cards,gaps=make_cards(AI['groups']);print('AI director: ',len(cards),'cards')
else: print('AI director: off (deterministic pacing)')
for i,c in enumerate(cards):
    if i==len(cards)-1 and len(cards)>3: c[3]=None;continue
    recent=[x[3] for x in cards[max(0,i-4):i] if x[3]]
    import semantic
    txt=' '.join(t[0] for t in c[2])
    k=semantic.pick(txt,keys,recent) or next((q for q in keys[i%len(keys):]+keys[:i%len(keys)] if q not in recent),keys[i%len(keys)])
    c[3]=k;last=k
if AI and AI.get('icons'):
    for c,k in zip(cards[:-1],AI['icons'][:-1]):
        if k: c[3]=k
S=copy.deepcopy(T)
if pool=='lib': S['icons']=list(T['icons'])+['engine/icons_lib.py']
S.update(name=ID,audio=f'{D}/audio.mp3',out=f'{ID}.mp4',cards=cards,AN=[[cards[0][0],cards[0][0]],[cards[-1][1],cards[-1][1]]])
import director
if o.get('vary',True): S['design']=director.vary(S['design'],cards,gaps,o,seed=ID)
if AI and AI.get('wipe_at'): S['design']['wipe_at']=AI['wipe_at']
json.dump(S,open(f'render_jobs/{ID}.json','w'),ensure_ascii=False,indent=1)
json.dump((used+[look])[-8:],open(LG,'w'))
print('icons',pool,'trans',len(S['design'].get('wipe_at',[])),'look',look,'cards',len(cards),'dur',round(cards[-1][1],1))
