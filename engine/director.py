"""Pure-python 'director': picks transition placement/density and design variations from the card timings. No deps."""
import random
WIPE_COLORS=['0xFFB400','0x1FB5A0','0xE4572E','0x7B5CFF','0x2E86DE','0xD7385E','0x3DAA5C','0xF2F2F2','0xC77DFF','0x14304F']
WIPE_SHAPES=['(abs(X-540)/540)','(X+0.3*Y)/1656','hypot(X,1920-Y)/2210','(atan2(X-540,960-Y)+3.14159)/6.28318','(abs(X-540)/540+abs(Y-960)/960)/2','Y/1920','(1080-X)/1080','hypot(X-540,Y-960)/1100']
AMBS=['highpass=f=400,lowpass=f=2500,tremolo=f=0.17:d=0.8,volume=0.05','highpass=f=70,lowpass=f=350,tremolo=f=0.2:d=0.6,volume=0.06','highpass=f=300,lowpass=f=1400,tremolo=f=0.13:d=0.7,volume=0.07','highpass=f=200,lowpass=f=3000,tremolo=f=0.25:d=0.5,volume=0.05']
def cam(r):
    k=r.choice(['push','pull','pan','drift'])
    A=r.randint(40,90);S=round(r.uniform(0.0014,0.0028),4);F=round(r.uniform(0.2,0.5),2)
    if k=='push': return f"scale=w='trunc(1296*(1+{S}*max(t,0))/2)*2':h='trunc(2304*(1+{S}*max(t,0))/2)*2':eval=frame,crop=1080:1920:x='(iw-ow)/2+{A}*sin(max(t,0)*{F})':y='(ih-oh)/2'"
    if k=='pull': return f"scale=w='trunc(1296*(1.14-0.0016*min(max(t,0),60))/2)*2':h='trunc(2304*(1.14-0.0016*min(max(t,0),60))/2)*2':eval=frame,crop=1080:1920:x='(iw-ow)/2+{A}*sin(max(t,0)*{F})':y='(ih-oh)/2+{A//2}*cos(max(t,0)*{F})'"
    if k=='pan': return f"scale=w=1296:h=2304,crop=1080:1920:x='(iw-ow)/2+{A+10}*sin(max(t,0)*{F})':y='(ih-oh)/2'"
    return f"scale=w='trunc(1296*(1+{S}*max(t,0))/2)*2':h='trunc(2304*(1+{S}*max(t,0))/2)*2':eval=frame,crop=1080:1920:x='(iw-ow)/2+{A}*sin(max(t,0)*{F})':y='(ih-oh)/2+{A}*cos(max(t,0)*{F}*0.8)'"
def wipes(cards,gaps,mode='auto',r=None):
    """indices of cards that get a transition wipe before them. spacing adapts to pace and to the audio pauses."""
    n=len(cards);dur=cards[-1][1]-cards[0][0]
    if n<4: return []
    avg=dur/n
    sp={'few':7.0,'normal':4.5,'many':2.8}.get(mode) or (6.0 if avg<1.3 else 4.2 if avg<2.2 else 3.2)
    want=max(1,int(dur/sp));cand=sorted(range(2,n-1),key=lambda i:-gaps[i])  # biggest pauses first
    pick=[]
    for i in cand:
        if all(abs(cards[i][0]-cards[j][0])>=sp*0.8 for j in pick): pick.append(i)
        if len(pick)>=want: break
    return sorted(pick)
def vary(design,cards,gaps,opts=None,seed=None):
    o=opts or {};r=random.Random(seed);d=dict(design)
    d['wipe_at']=wipes(cards,gaps,o.get('trans','auto'),r)
    d['wipe_hh']=r.choice(WIPE_SHAPES)   # keep the look's own wipe colour (random colours clashed with the palette)
    d['cam']=cam(r);d['ambience']=r.choice(AMBS)
    d['text_a']=r.choice([1,2,3,4]);d['text_b']=r.randint(0,4);d['icon_a']=r.choice([1,2]);d['icon_b']=r.randint(0,2)
    return d

def pack(FW,tmin=1.5,tmax=3.6,wmax=7):
    """FW=[(word,start,end,line_end)] -> list of index groups. Natural phrasing: break at line ends / pauses / punctuation once a card is long enough."""
    import re
    G=[];cur=[]
    for i,(w,s,e,le) in enumerate(FW):
        cur.append(i)
        dur=e-FW[cur[0]][1];n=len(cur)
        nxt_gap=(FW[i+1][1]-e) if i+1<len(FW) else 9
        punct=bool(re.search(r'[،,.؟!:؛]$',w))
        brk=le or punct or nxt_gap>0.3
        if (dur>=tmin and brk) or n>=wmax or dur>=tmax or (n>=5 and dur>=1.1 and brk and (punct or nxt_gap>0.3)): G.append(cur);cur=[]
    if cur:
        if G and (FW[cur[-1]][2]-FW[cur[0]][1]<0.9 or len(cur)<2): G[-1]+=cur
        else: G.append(cur)
    return G
