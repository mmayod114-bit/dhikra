import numpy as np, subprocess, wave
from scipy.signal import find_peaks
vo=__import__('glob').glob('/root/.claude/uploads/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/c930b988*.mp3')[0]
subprocess.run(['ffmpeg','-v','error','-y','-i',vo,'-ac','1','-ar','16000','d.wav'])
w=wave.open('d.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
f=160;n=len(x)//f;e=20*np.log10(np.sqrt((x[:n*f].reshape(n,f)**2).mean(1))+1)
print('dur',n/100)
fl=np.percentile(e,5);pk=np.percentile(e,98)
for th in (0.4,0.22):
    v=e>fl+th*(pk-fl);print('th',th)
    s=None
    for i in range(n):
        if not v[i] and s is None:s=i
        if v[i] and s is not None:
            if i-s>=12:print(' gap %.2f-%.2f (%.2f)'%(s/100,i/100,(i-s)/100))
            s=None
    if s is not None:print(' tail from %.2f'%(s/100))
# end region
for k in range(1700,n,25):print(k/100,round(e[k:k+25].max()))
print('---dips')
from scipy.ndimage import uniform_filter1d
es=uniform_filter1d(e,5)
pk2,_=find_peaks(-es[0:1200],prominence=6,distance=8)
for p in pk2:print('%.2f %.0f'%((p+420)/100,es[p+420]))
