import numpy as np,wave
from scipy.signal import find_peaks
w=wave.open('e2.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
f=160;n=len(x)//f;r=np.sqrt((x[:n*f].reshape(n,f)**2).mean(1))
e=20*np.log10(np.convolve(r,np.ones(3)/3,'same')+1)
p,pr=find_peaks(-e,prominence=6,width=(5,None),rel_height=.5)
D=[(i*.01,float(wd*.01)) for i,wd in zip(p,pr['widths'])]
T=[(4.48,4.75),(5.41,5.57),(8.30,8.49),(9.70,10.15),(13.25,13.61),(16.89,17.06),(19.53,19.78),(21.57,21.82),(27.46,27.79),(30.13,30.29),(30.93,31.25),(32.07,32.22),(33.27,33.56),(35.15,35.32),(36.46,36.87),(40.35,40.50)]
Tc=[(a+b)/2 for a,b in T]
# DP over table pauses, choose dip index or skip
INF=1e9
m=len(Tc);k=len(D)
import functools
@functools.lru_cache(None)
def best(i,j,po):
    # i: next table pause index, j: next dip index allowed, po: prev offset (rounded)
    if i==m: return (0,())
    res=(0.35+best(i+1,j,po)[0],((i,None),)+best(i+1,j,po)[1])
    for jj in range(j,k):
        off=D[jj][0]-Tc[i]
        c=abs(off-po)*1.0+ (0 if D[jj][1]>=0.08 else 0.1)
        if abs(off-po)>1.2: continue
        r_=best(i+1,jj+1,round(off,2))
        t=c+r_[0]
        if t<res[0]: res=(t,((i,jj),)+r_[1])
    return res
tot,asg=best(0,0,0.0)
print(tot)
for i,jj in asg:
    print(T[i], None if jj is None else (round(D[jj][0],2),round(D[jj][0]-Tc[i],2)))
