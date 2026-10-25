import numpy as np,wave,re
w=wave.open('e15.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
f=160;n=len(x)//f;e=20*np.log10(np.sqrt((x[:n*f].reshape(n,f)**2).mean(1))+1)
fl=np.percentile(e,5);pk=e.max();v=(e>fl+0.4*(pk-fl)).astype(float)
t=open('/root/.claude/uploads/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/ff95e88a-attachment.txt').read()
def sec(s):
    p=s.split(':');return sum(float(q)*60**i for i,q in enumerate(reversed(p)))
W=[(sec(m.group(2)),sec(m.group(3))) for m in re.finditer(r"\* (\S+) \(([\d:.]+) - ([\d:.]+)\)",t)]
N=int(W[-1][1]*100)+10
tm=np.zeros(N)
for a,b in W: tm[int(a*100):int(b*100)]=1
# downsample 5 -> 50ms
def ds(a):
    k=len(a)//5*5;return a[:k].reshape(-1,5).mean(1)
A=ds(v);B=ds(tm)
# smooth slightly
A=np.convolve(A,[.25,.5,.25],'same');B=np.convolve(B,[.25,.5,.25],'same')
na,nb=len(A),len(B);band=120
INF=1e9;D=np.full((nb+1,na+1),INF);D[0,0]=0;bp=np.zeros((nb+1,na+1),dtype=np.int8)
sc=na/nb
for i in range(1,nb+1):
    c=int(i*sc)
    for j in range(max(1,c-band),min(na,c+band)+1):
        cost=abs(B[i-1]-A[j-1])
        opts=(D[i-1,j-1]+cost,D[i-1,j]+cost+0.35,D[i,j-1]+cost+0.35)
        k=int(np.argmin(opts));D[i,j]=opts[k];bp[i,j]=k
i,j=nb,na;path=[]
while i>0 and j>0:
    path.append((i-1,j-1));k=bp[i,j]
    if k==0:i-=1;j-=1
    elif k==1:i-=1
    else:j-=1
path=path[::-1]
import json
tt={};
for i,j in path: tt.setdefault(i,[]).append(j)
mp=[(i*0.05,np.mean(js)*0.05) for i,js in tt.items()]
json.dump(mp,open('map15.json','w'))
for T in [2.1,4.22,5.15,10.15,10.43,15.34,15.54,15.98,19.2,21.57,24.71,27.35,33.45,35.48,39.42,40.4,42.14,45.5,54.0,57.95,62.77,63.88,65.34,67.41,72.01,74.21,80.65,81.84,86.83,94.69,95.91,96.85,98.89,99.92,100.89]:
    i=int(T/0.05);print(T,round(mp[min(i,len(mp)-1)][1],2),round(mp[min(i,len(mp)-1)][1]-T,2))
