import numpy as np
from PIL import Image,ImageDraw,ImageFilter
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_].astype(float)
t=np.clip((xx/W_*0.45+yy/H_*0.85),0,1)
c0=np.array([22,40,255.]);c1=np.array([120,30,230.]);c2=np.array([60,6,120.])
img=np.where(t[...,None]<0.5,c0+(c1-c0)*(t[...,None]/0.5),c1+(c2-c1)*((t[...,None]-0.5)/0.5))
gl=np.exp(-(((xx-648)/560.0)**2+((yy-2300)/460.0)**2))
img=img*(1-0.7*gl[...,None])+np.array([255,46,147])*0.7*gl[...,None]
im=Image.fromarray(np.clip(img,0,255).astype(np.uint8)).convert('RGBA')
ov=Image.new('RGBA',im.size,(0,0,0,0));d=ImageDraw.Draw(ov);rg=np.random.default_rng(63)
for k in range(26):
    y0=int(rg.integers(0,H_));x0=int(rg.integers(-200,W_-300));ln=int(rg.integers(300,900));th=int(rg.integers(4,22))
    col=[(32,227,255,40),(215,255,58,34),(255,255,255,24)][k%3]
    d.polygon([(x0,y0),(x0+ln,y0-int(ln*0.18)),(x0+ln,y0-int(ln*0.18)+th),(x0,y0+th)],fill=col)
im=Image.alpha_composite(im,ov.filter(ImageFilter.GaussianBlur(3))).convert('RGB')
a_=np.array(im).astype(float);a_+=rg.normal(0,3,a_.shape[:2])[...,None]
Image.fromarray(np.clip(a_,0,255).astype(np.uint8)).save('c/bg63.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
em=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(4,9))) for _ in range(30)]
def d1(d_,ox,oy):
    for x,y,r in em: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(215,255,58,190))
sl=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(160,420))) for _ in range(14)]
def d2(d_,ox,oy):
    for x,y,w in sl: d_.rounded_rectangle([x+ox,y+oy,x+ox+w,y+oy+4],radius=2,fill=(255,255,255,110))
mk('c/dust31.png',d1,1.5);mk('c/dust32.png',d2,1.0)
rr=np.mgrid[0:1200,0:1200];r2=np.sqrt(((rr[1]-600)/600.0)**2+((rr[0]-600)/600.0)**2)
g=np.clip(1-r2,0,1)**2
a=np.zeros((1200,1200,4),np.uint8);a[...,0]=255;a[...,1]=46;a[...,2]=147;a[...,3]=(120*g).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/ring63.png')
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.6)/0.8,0,1);a[...,3]=(120*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig14.png')
print('ok')
