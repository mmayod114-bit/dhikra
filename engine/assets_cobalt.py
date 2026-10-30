import numpy as np
from PIL import Image,ImageDraw,ImageFilter
H_,W_=2304,1296
rg=np.random.default_rng(67)
im=Image.new('RGB',(W_,H_),(244,240,230));d=ImageDraw.Draw(im)
d.polygon([(0,1560),(W_,1180),(W_,H_),(0,H_)],fill=(206,213,255))
d.polygon([(W_-520,0),(W_,0),(W_,420)],fill=(36,51,255))
d.polygon([(0,0),(260,0),(0,260)],fill=(16,24,40))
d.rectangle([0,1530,W_,1548],fill=(36,51,255))
a_=np.array(im).astype(float);a_+=rg.normal(0,3.2,a_.shape[:2])[...,None]
Image.fromarray(np.clip(a_,0,255).astype(np.uint8)).save('c/bg67.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    if bl>0: lay=lay.filter(ImageFilter.GaussianBlur(bl))
    im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
cl=[(int(rg.integers(0,1080)),int(rg.integers(0,960))) for _ in range(9)]
def d1(d_,ox,oy):
    for cx,cy in cl:
        for i in range(4):
            for j in range(4):
                r=2+(i+j)*1.3
                x=cx+ox+i*22;y=cy+oy+j*22
                d_.rectangle([x-r,y-r,x+r,y+r],fill=(36,51,255,70))
sh=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(24,56)),int(rg.integers(0,3))) for _ in range(12)]
def d2(d_,ox,oy):
    for x,y,r,k in sh:
        x+=ox;y+=oy
        if k==0: d_.polygon([(x,y-r),(x+r,y+r),(x-r,y+r)],outline=(36,51,255,110),width=5)
        elif k==1: d_.rectangle([x-r*.8,y-r*.8,x+r*.8,y+r*.8],outline=(16,24,40,90),width=5)
        else: d_.polygon([(x-r,y),(x,y-r),(x+r,y),(x,y+r)],outline=(36,51,255,110),width=5)
mk('c/dust55.png',d1,0.4);mk('c/dust56.png',d2,0.4)
rr=np.mgrid[0:1200,0:1200];r2=np.sqrt(((rr[1]-600)/600.0)**2+((rr[0]-600)/600.0)**2)
g=np.clip(1-r2,0,1)**2
a=np.zeros((1200,1200,4),np.uint8);a[...,0]=120;a[...,1]=140;a[...,2]=255;a[...,3]=(70*g).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/ring67.png')
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.7)/0.8,0,1);a[...,0]=16;a[...,1]=24;a[...,2]=40;a[...,3]=(60*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig18.png')
print('assets cobalt ok')
