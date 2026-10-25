import numpy as np,wave,re,json
w=wave.open('e15.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
f=160;n=len(x)//f;e=20*np.log10(np.sqrt((x[:n*f].reshape(n,f)**2).mean(1))+1)
fl=np.percentile(e,5);pk=e.max();v=(e>fl+0.22*(pk-fl))
gaps=[];s=None
for i in range(n):
    if not v[i] and s is None:s=i
    if v[i] and s is not None:
        if i-s>=12 and s>0:gaps.append((s/100,i/100))
        s=None
# merge gaps separated by <0.06 of voice
g2=[]
for g in gaps:
    if g2 and g[0]-g2[-1][1]<0.07:g2[-1]=(g2[-1][0],g[1])
    else:g2.append(g)
gaps=[g for g in g2 if g[1]<=95.0 or g[0]>=97.0]
cum=np.cumsum(v)/100.0
Sa=lambda tt: float(cum[min(int(tt*100),n-1)]-0)  # voiced time includes short dips
t=open('/root/.claude/uploads/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/ff95e88a-attachment.txt').read()
def sec(s):
    p=s.split(':');return sum(float(q)*60**i for i,q in enumerate(reversed(p)))
W=[(sec(m.group(2)),sec(m.group(3))) for m in re.finditer(r"\* (\S+) \(([\d:.]+) - ([\d:.]+)\)",t)]
cs=0;St=[];
tp=[]
for i,(a,b) in enumerate(W):
    cs+=b-a
    if i+1<len(W) and W[i+1][0]-b>=0.14: tp.append((b,W[i+1][0],cs))
ag=[(a,b,Sa(a)) for a,b in gaps if b-a>=0.12]
print(len(tp),len(ag))
tot_t=cs; r=Sa(94.2)/ [c for (_,_,c) in tp if _<=98.9][-1] if False else None
# r from tp at 98.89 
cs98=[c for (b,_,c) in tp if abs(b-98.89)<0.05][0]
r=Sa(94.5)/cs98;print('r',r)
# DP monotone matching
nt,na=len(tp),len(ag);INF=1e9
D=np.full((nt+1,na+1),INF);D[0,:]=0;B=np.zeros((nt+1,na+1),dtype=int)
SK=1.2
for i in range(1,nt+1):
    for j in range(0,na+1):
        # table pause i unmatched
        best=D[i-1,j]+SK;bk=0
        if j>0:
            d=abs(ag[j-1][2]-r*tp[i-1][2])
            c=D[i-1,j-1]+min(d,3)+ (0.0)
            if c<best:best=c;bk=1
            c2=D[i,j-1]+0.15  # audio gap unmatched
            if c2<best:best=c2;bk=2
        D[i,j]=best;B[i,j]=bk
i,j=nt,na;M=[]
while i>0 or j>0:
    if i==0:j-=1;continue
    k=B[i,j]
    if k==1:M.append((i-1,j-1));i-=1;j-=1
    elif k==0:i-=1
    else:j-=1
M=M[::-1]
out=[]
for ti,aj in M:
    b,a2,c=tp[ti];ga,gb,_=ag[aj]
    print(f"T {b:.2f}-{a2:.2f} ({a2-b:.2f})  A {ga:.2f}-{gb:.2f} ({gb-ga:.2f})  off {ga-b:+.2f} dS {ag[aj][2]-r*c:+.2f}")
    out.append((b,a2,ga,gb))
json.dump(out,open('pm15.json','w'))
