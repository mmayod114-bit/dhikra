import numpy as np, subprocess, wave
from scipy.signal import find_peaks
from scipy.ndimage import uniform_filter1d
subprocess.run(['ffmpeg','-v','error','-y','-i','v61.mp3','-ac','1','-ar','16000','d61.wav'])
w=wave.open('d61.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
f=160;n=len(x)//f;e=20*np.log10(np.sqrt((x[:n*f].reshape(n,f)**2).mean(1))+1)
print('dur',n/100)
fl=np.percentile(e,5);pk=np.percentile(e,98)
for th in (0.4,0.22):
    v=e>fl+th*(pk-fl);print('th',th);s=None
    for i in range(n):
        if not v[i] and s is None:s=i
        if v[i] and s is not None:
            if i-s>=12:print(' gap %.2f-%.2f (%.2f)'%(s/100,i/100,(i-s)/100))
            s=None
    if s is not None:print(' tail from %.2f'%(s/100))
es=uniform_filter1d(e,3)
p,_=find_peaks(-es,prominence=5,distance=6)
print('dips',' '.join('%.2f'%(i/100) for i in p))
