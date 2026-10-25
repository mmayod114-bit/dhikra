import re,numpy as np
from PIL import Image,ImageDraw,ImageFilter
s=open('build55.py').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:70],s.count(a))
    s=s.replace(a,b)
rep("('spark',820,380,130,0.3,'pop')","('shield',820,380,130,0.3,'pop')")
i=s.index("<g transform=\"translate(100 30)\"><path d=\"M0 -20 L5 -5")
j=s.index("</g>",i)+4
s=s[:i]+s[j:]
rep("'ghiba.mp4'","'ghiba_fix.mp4'")
open('build55b.py','w').write(s)
rng=np.random.default_rng(55)
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
st=[(int(rng.integers(0,1080)),int(rng.integers(0,960)),int(rng.integers(3,7))) for _ in range(40)]
def d1(d_,ox,oy):
    for x,y,r in st: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(245,241,230,150))
mk('c/dust9.png',d1,0.8)
print('ok')
