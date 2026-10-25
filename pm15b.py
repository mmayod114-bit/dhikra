import numpy as np,wave,re,json
from scipy.signal import find_peaks,butter,sosfilt
sr=16000
w=wave.open('e15.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
sos=butter(4,[200,3000],'band',fs=sr,output='sos');y=sosfilt(sos,x)
f=80;n=len(y)//f;env=np.convolve(np.sqrt((y[:n*f].reshape(n,f)**2).mean(1)),np.ones(8)/8,'same');db=20*np.log10(env+1)
p,_=find_peaks(db,prominence=3,distance=8);pt=p*0.005
e=db  # 5ms
fl=np.percentile(e,5);pk=e.max();v=e>fl+0.22*(pk-fl)
gaps=[];s=None
for i in range(len(v)):
    if not v[i] and s is None:s=i
    if v[i] and s is not None:
        if (i-s)*0.005>=0.11 and s>0:gaps.append((s*0.005,i*0.005))
        s=None
t=open('/root/.claude/uploads/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/ff95e88a-attachment.txt').read()
def sec(s):
    q=s.split(':');return sum(float(z)*60**i for i,z in enumerate(reversed(q)))
W=[(m.group(1),sec(m.group(2)),sec(m.group(3))) for m in re.finditer(r"\* (\S+) \(([\d:.]+) - ([\d:.]+)\)",t)]
syl=lambda wd:max(len(re.findall('[ًٌٍَُِ]',wd)),1)
cum=0;cs=[]
for wd,a,b in W:
    cum+=syl(wd);cs.append((a,b,cum))
ratio=((pt<97.5).sum())/cum
def pred(T):
    c=[c for a,b,c in cs if b<=T];c=c[-1] if c else 0
    return pt[min(int(c*ratio),len(pt)-1)]
tp=[(W[i][2],W[i+1][1]) for i in range(len(W)-1) if W[i+1][1]-W[i][2]>=0.15]
print('gaps',len(gaps))
pairs=[];last=-1
for b,a in tp:
    pr=pred(b)
    c=[(abs((g[0]+g[1])/2-pr),g) for g in gaps if abs((g[0]+g[1])/2-pr)<0.7 and g[0]>last]
    if c:
        d,g=min(c);pairs.append((b,a,g[0],g[1]));last=g[1]
        print(f"T {b:.2f}-{a:.2f}({a-b:.2f}) pred {pr:.2f} A {g[0]:.2f}-{g[1]:.2f}({g[1]-g[0]:.2f}) off {g[0]-b:+.2f}")
    else: print(f"T {b:.2f}-{a:.2f} pred {pr:.2f} none")
json.dump(pairs,open('pairs15.json','w'))
