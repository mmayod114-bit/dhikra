import numpy as np
from PIL import Image,ImageDraw,ImageFilter
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_].astype(float)
rg=np.random.default_rng(65)
t=np.clip(yy/H_,0,1)[...,None]
top=np.array([60,24,96.]);bot=np.array([240,110,120.])
img=top+(bot-top)*t
gl=np.exp(-(((xx-648)/600.0)**2+((yy-1750)/520.0)**2))
img=img*(1-0.55*gl[...,None])+np.array([255,200,120])*0.5*gl[...,None]
gl2=np.exp(-(((xx-1100)/420.0)**2+((yy-2000)/520.0)**2))
img=img*(1-0.4*gl2[...,None])+np.array([255,140,110])*0.3*gl2[...,None]
im=Image.fromarray(np.clip(img,0,255).astype(np.uint8)).convert('RGBA')
ov=Image.new('RGBA',im.size,(0,0,0,0));d=ImageDraw.Draw(ov)
for k in range(9):
    x0=int(rg.integers(-300,W_));w=int(rg.integers(60,180))
    d.polygon([(x0,0),(x0+w,0),(x0+w+520,H_),(x0+520,H_)],fill=(255,230,200,16))
im=Image.alpha_composite(im,ov.filter(ImageFilter.GaussianBlur(14))).convert('RGB')
a_=np.array(im).astype(float);a_+=rg.normal(0,2.5,a_.shape[:2])[...,None]
Image.fromarray(np.clip(a_,0,255).astype(np.uint8)).save('c/bg65.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    lay=lay.filter(ImageFilter.GaussianBlur(bl));im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
em=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(6,14))) for _ in range(22)]
def d1(d_,ox,oy):
    for x,y,r in em: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(255,225,190,150))
bl=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(90,200))) for _ in range(7)]
def d2(d_,ox,oy):
    for x,y,r in bl: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],fill=(255,180,140,40))
mk('c/dust51.png',d1,3.0);mk('c/dust52.png',d2,40)
rr=np.mgrid[0:1200,0:1200];r2=np.sqrt(((rr[1]-600)/600.0)**2+((rr[0]-600)/600.0)**2)
g=np.clip(1-r2,0,1)**2
a=np.zeros((1200,1200,4),np.uint8);a[...,0]=255;a[...,1]=193;a[...,2]=69;a[...,3]=(70*g).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/ring65.png')
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.6)/0.8,0,1);a[...,3]=(140*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig16.png')
print('assets dawn ok')
