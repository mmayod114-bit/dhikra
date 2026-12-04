#!/usr/bin/env python3
"""Automatic spec for web jobs: usage autospec.py ID  (needs web_jobs/ID/audio.mp3 + text.txt).
Forced alignment (stable-ts) -> cards from the user's lines -> a proven look (design+icons) not used in the last 2 jobs -> render_jobs/ID.json"""
import json,sys,os,re,copy,random,glob
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));os.chdir(R)
ID=sys.argv[1];D=f'web_jobs/{ID}';DIAC=re.compile('[ً-ْٰـ]')
BAN={'n1','n2','n3','n2b','n3b','tick3','tick4','tick2','mosq','mic','ring1','sajda','whale','speech','qbubble','pinmemo','padx','noentry'}
LOOKS=['baz','dua2','fajr','ibtila','kursi','roblox','tarkus']
lines=[l.strip() for l in open(f'{D}/text.txt',encoding='utf8').read().splitlines() if l.strip()]
lines=[re.sub(r'^\[[^\]]*\]\s*','',l) for l in lines]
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
cards=[];gaps=[];pe=0.0
for li,(a,b) in enumerate(idx):
    lt=lines[li].split();same=len(W)==sum(toks)
    words=[(lt[k-a] if same else W[k][0],W[k][1],W[k][2]) for k in range(a,b)] if b>a else []
    if not words: continue
    k=max(1,-(-len(words)//5));size=-(-len(words)//k)
    for j in range(0,len(words),size):
        ch=words[j:j+size];h=-(-len(ch)//2);l1=' '.join(w[0] for w in ch[:h]);l2=' '.join(w[0] for w in ch[h:]) or l1
        if len(ch)==1: l1,l2=ch[0][0],''
        cards.append([ch[0][1],ch[-1][2],[[l1,0,sz(l1)]]+([[l2,1,sz(l2)]] if l2 else []),None]);gaps.append(ch[0][1]-pe);pe=ch[-1][2]
for i in range(len(cards)-1): cards[i][1]=max(cards[i][0]+0.5,cards[i+1][0]-0.02)
cards[0][0]=max(0.1,cards[0][0]-0.1);cards[-1][1]+=0.35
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
random.shuffle(keys);last=None
for i,c in enumerate(cards):
    if i==len(cards)-1 and len(cards)>3: c[3]=None;continue
    k=keys[i%len(keys)]
    if k==last: k=keys[(i+1)%len(keys)]
    c[3]=k;last=k
S=copy.deepcopy(T);S.update(name=ID,audio=f'{D}/audio.mp3',out=f'{ID}.mp4',cards=cards,AN=[[cards[0][0],cards[0][0]],[cards[-1][1],cards[-1][1]]])
import director
if o.get('vary',True): S['design']=director.vary(S['design'],cards,gaps,o,seed=ID)
json.dump(S,open(f'render_jobs/{ID}.json','w'),ensure_ascii=False,indent=1)
json.dump((used+[look])[-8:],open(LG,'w'))
print('trans',len(S['design'].get('wipe_at',[])),'look',look,'cards',len(cards),'dur',round(cards[-1][1],1))
