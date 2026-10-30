import numpy as np
from PIL import Image,ImageDraw,ImageFilter
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_].astype(float)
rg=np.random.default_rng(68)
t=np.clip(yy/1500.0,0,1)[...,None]
top=np.array([19,181,198.]);mid=np.array([150,228,214.])
img=top+(mid-top)*t
shore=1520+60*np.sin(xx/170.0)+30*np.sin(xx/61.0+1)
sand=np.array([243,219,169.])
sandg=sand+(np.array([226,190,130.])-sand)*np.clip((yy-1560)/700.0,0,1)[...,None]
foam=np.exp(-(((yy-shore)/22.0)**2))[...,None]
img=np.where((yy>shore)[...,None],sandg,img)
img=img*(1-foam*0.8)+np.array([255,255,255.])*foam*0.8
gl=np.exp(-(((xx-950)/420.0)**2+((yy-380)/380.0)**2))
img=img+gl[...,None]*np.array([90,90,60.])*0.35
a_=img+rg.normal(0,2.2,img.shape[:2])[...,None]
Image.fromarray(np.clip(a_,0,255).astype(np.uint8)).save('c/bg68.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    if bl>0: lay=lay.filter(ImageFilter.GaussianBlur(bl))
    im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
bu=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(8,34))) for _ in range(26)]
def d1(d_,ox,oy):
    for x,y,r in bu: d_.ellipse([x+ox-r,y+oy-r,x+ox+r,y+oy+r],outline=(255,255,255,150),width=4,fill=(255,255,255,26))
bl=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(90,220))) for _ in range(6)]
def d2(d_,ox,oy):
    for x,y,r in bl: d_.ellipse([x+ox-r,y+oy-r*0.5,x+ox+r,y+oy+r*0.5],fill=(255,255,255,26))
mk('c/dust57.png',d1,0.8);mk('c/dust58.png',d2,36)
rr=np.mgrid[0:1200,0:1200];r2=np.sqrt(((rr[1]-600)/600.0)**2+((rr[0]-600)/600.0)**2)
g=np.clip(1-r2,0,1)**2
a=np.zeros((1200,1200,4),np.uint8);a[...,0]=255;a[...,1]=240;a[...,2]=190;a[...,3]=(90*g).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/ring68.png')
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.7)/0.8,0,1);a[...,0]=4;a[...,1]=40;a[...,2]=60;a[...,3]=(90*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig19.png')
print('assets aqua ok')
