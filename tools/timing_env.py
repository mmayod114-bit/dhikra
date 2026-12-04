# Usage: python3 timing_env.py VOICE.mp3
# Prints: duration, pauses with two thresholds (strict 0.4 / relaxed 0.22), envelope dips and the
# level per 0.25 s (to tell real silence ~30 dB from soft speech 45-60 dB). Then match pauses to the
# table pauses BY ORDER, DURATION and SYLLABLE COUNTS, and write T/A lists for np.interp (see README).
import numpy as np, subprocess, wave, sys
from scipy.ndimage import uniform_filter1d
from scipy.signal import find_peaks
vo=sys.argv[1]
subprocess.run(['ffmpeg','-v','error','-y','-i',vo,'-ac','1','-ar','16000','d.wav'])
w=wave.open('d.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
f=160;n=len(x)//f;e=20*np.log10(np.sqrt((x[:n*f].reshape(n,f)**2).mean(1))+1)
print('duration',n/100)
fl=np.percentile(e,5);pk=np.percentile(e,98)
for th in (0.4,0.22):
    v=e>fl+th*(pk-fl);print('threshold',th);s=None
    for i in range(n):
        if not v[i] and s is None:s=i
        if v[i] and s is not None:
            if i-s>=12:print('  gap %.2f-%.2f (%.2f)'%(s/100,i/100,(i-s)/100))
            s=None
    if s is not None:print('  tail from %.2f'%(s/100))
es=uniform_filter1d(e,5)
p,_=find_peaks(-es,prominence=6,distance=10)
print('dips (time, dB):',[(round(i/100,2),round(es[i])) for i in p if es[i]<62])
print('max dB per 0.25 s:',' | '.join('%.2f %d'%(k/100,e[k:k+25].max()) for k in range(0,n,25)))
