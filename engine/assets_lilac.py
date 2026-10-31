import numpy as np
from PIL import Image,ImageDraw,ImageFilter
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_].astype(float)
rg=np.random.default_rng(69)
t=np.clip(yy/H_,0,1)[...,None]
img=np.array([205,184,240.])+(np.array([238,226,252.])-np.array([205,184,240.]))*t
g1=np.exp(-(((xx-200)/520.0)**2+((yy-1900)/520.0)**2))[...,None]
img=img*(1-0.55*g1)+np.array([150,110,230.])*0.55*g1
g2=np.exp(-(((xx-1150)/420.0)**2+((yy-1250)/380.0)**2))[...,None]
img=img*(1-0.5*g2)+np.array([120,235,200.])*0.5*g2
st=((xx+yy*0.6)%140<10)[...,None]
img=np.where(st,img*0.96+np.array([255,255,255.])*0.04,img)
a_=img+rg.normal(0,2.0,img.shape[:2])[...,None]
Image.fromarray(np.clip(a_,0,255).astype(np.uint8)).save('c/bg69.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    if bl>0: lay=lay.filter(ImageFilter.GaussianBlur(bl))
    im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
dm=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(10,26)),int(rg.integers(0,3))) for _ in range(24)]
cols=[(61,214,163,170),(255,255,255,170),(123,77,216,150)]
def d1(d_,ox,oy):
    for x,y,r,c in dm: d_.polygon([(x+ox,y+oy-r),(x+ox+r*0.7,y+oy),(x+ox,y+oy+r),(x+ox-r*0.7,y+oy)],fill=cols[c])
bm=[(int(rg.integers(0,1080)),int(rg.integers(60,160))) for _ in range(5)]
def d2(d_,ox,oy):
    for x,w in bm: d_.polygon([(x+ox,oy),(x+ox+w,oy),(x+ox+w-300,oy+960),(x+ox-300,oy+960)],fill=(255,255,255,22))
mk('c/dust59.png',d1,0.5);mk('c/dust60.png',d2,10)
rr=np.mgrid[0:1200,0:1200];r2=np.sqrt(((rr[1]-600)/600.0)**2+((rr[0]-600)/600.0)**2)
g=np.clip(1-r2,0,1)**2
a=np.zeros((1200,1200,4),np.uint8);a[...,0]=120;a[...,1]=235;a[...,2]=200;a[...,3]=(80*g).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/ring69.png')
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.7)/0.8,0,1);a[...,0]=45;a[...,1]=20;a[...,2]=87;a[...,3]=(70*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig20.png')
print('assets lilac ok')
