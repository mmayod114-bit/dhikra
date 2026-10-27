import numpy as np
from PIL import Image,ImageDraw,ImageFilter
H_,W_=2304,1296
yy,xx=np.mgrid[0:H_,0:W_].astype(float)
rg=np.random.default_rng(66)
t=np.clip(yy/H_,0,1)[...,None]
top=np.array([7,46,36.]);bot=np.array([34,132,98.])
img=top+(bot-top)*t
for cy,a in((1250,.10),(1650,.14),(2050,.12)):
    img=img+np.exp(-(((yy-cy)/110.0)**2))[...,None]*255*a*np.array([.7,1,.8])
gl=np.exp(-(((xx-300)/500.0)**2+((yy-700)/600.0)**2))
img=img*(1-0.3*gl[...,None])+np.array([140,230,180])*0.3*gl[...,None]
for k,(base,amp,col) in enumerate(((1500,90,(10,70,52)),(1750,110,(7,52,40)),(2000,80,(5,38,30)))):
    ph=rg.uniform(0,6.28);hill=base+amp*np.sin(xx/210.0+ph)+amp*0.5*np.sin(xx/87.0+ph*2)
    m=(yy>hill)[...,None];img=np.where(m,img*0.4+np.array(col)*0.6,img)
a_=img+rg.normal(0,2.2,img.shape[:2])[...,None]
Image.fromarray(np.clip(a_,0,255).astype(np.uint8)).save('c/bg66.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    if bl>0: lay=lay.filter(ImageFilter.GaussianBlur(bl))
    im=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): im.paste(lay,(1080*a,960*b))
    im.save(nm)
ln=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(70,190))) for _ in range(34)]
def d1(d_,ox,oy):
    for x,y,l in ln: d_.line([x+ox,y+oy,x+ox-6,y+oy+l],fill=(210,245,225,95),width=3)
sc=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(10,22)),float(rg.uniform(0,6.28))) for _ in range(20)]
def d2(d_,ox,oy):
    for x,y,r,an in sc:
        p=[(x+ox+r*np.cos(an+k*1.5708+.3),y+oy+r*0.7*np.sin(an+k*1.5708+.3)) for k in range(4)]
        d_.polygon(p,fill=(255,240,200,80))
mk('c/dust53.png',d1,0.6);mk('c/dust54.png',d2,1.2)
rr=np.mgrid[0:1200,0:1200];r2=np.sqrt(((rr[1]-600)/600.0)**2+((rr[0]-600)/600.0)**2)
g=np.clip(1-r2,0,1)**2
a=np.zeros((1200,1200,4),np.uint8);a[...,0]=150;a[...,1]=235;a[...,2]=190;a[...,3]=(80*g).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/ring66.png')
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1080*0+1920,1080,4),np.uint8);vg=np.clip((r-0.6)/0.8,0,1);a[...,3]=(130*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig17.png')
print('assets forest ok')
