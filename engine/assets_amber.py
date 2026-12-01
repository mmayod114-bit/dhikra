import numpy as np,math
from PIL import Image,ImageDraw,ImageFilter
H_,W_=2304,1296
rg=np.random.default_rng(71)
im=Image.new('RGB',(W_,H_),(252,251,247));d=ImageDraw.Draw(im,'RGBA')
cx,cy=648,2092
for i in range(40):
    a=math.pi*(1.0+i/39.0)
    d.line([(cx+math.cos(a)*790,cy+math.sin(a)*790),(cx+math.cos(a)*1500,cy+math.sin(a)*1500)],fill=(255,205,90,70),width=14)
d.ellipse([cx-760,cy-760,cx+760,cy+760],fill=(255,180,0,255),outline=(22,24,29,255),width=12)
a_=np.array(im).astype(float)+rg.normal(0,2.2,(H_,W_))[...,None]
Image.fromarray(np.clip(a_,0,255).astype(np.uint8)).save('c/bg71.png')
def mk(nm,draw,bl):
    lay=Image.new('RGBA',(1080,960),(0,0,0,0));d_=ImageDraw.Draw(lay)
    for ox in(-1080,0,1080):
        for oy in(-960,0,960): draw(d_,ox,oy)
    if bl>0: lay=lay.filter(ImageFilter.GaussianBlur(bl))
    big=Image.new('RGBA',(3240,2880),(0,0,0,0))
    for a in range(3):
        for b in range(3): big.paste(lay,(1080*a,960*b))
    big.save(nm)
sc=[(int(rg.integers(0,1080)),int(rg.integers(0,960)),int(rg.integers(14,30)),int(rg.integers(0,60)),int(rg.integers(0,2))) for _ in range(26)]
def d1(d_,ox,oy):
    for x,y,w,an,c in sc:
        r=math.radians(an);h=w*0.55
        p=[(-w,-h),(w,-h),(w,h),(-w,h)]
        q=[(x+ox+px*math.cos(r)-py*math.sin(r),y+oy+px*math.sin(r)+py*math.cos(r)) for px,py in p]
        d_.polygon(q,fill=[(255,180,0,150),(22,24,29,70)][c])
sk=[(int(rg.integers(0,960)),int(rg.integers(0,700)),int(rg.integers(160,420))) for _ in range(7)]
def d2(d_,ox,oy):
    for y,x0,w in sk: d_.rounded_rectangle([ox+x0,oy+y,ox+x0+w,oy+y+10],radius=5,fill=(255,200,60,40))
mk('c/dust71.png',d1,0.4);mk('c/dust72.png',d2,6)
rr=np.mgrid[0:1200,0:1200];r2=np.sqrt(((rr[1]-600)/600.0)**2+((rr[0]-600)/600.0)**2)
g=np.clip(1-r2,0,1)**2
a=np.zeros((1200,1200,4),np.uint8);a[...,0]=255;a[...,1]=190;a[...,2]=40;a[...,3]=(70*g).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/ring71.png')
yy2,xx2=np.mgrid[0:1920,0:1080];r=np.sqrt(((xx2-540)/640.0)**2+((yy2-960)/780.0)**2)
a=np.zeros((1920,1080,4),np.uint8);vg=np.clip((r-0.8)/0.8,0,1);a[...,0]=22;a[...,1]=24;a[...,2]=29;a[...,3]=(40*vg).astype(np.uint8)
Image.fromarray(a,'RGBA').save('c/vig21.png')
print('assets amber ok')
