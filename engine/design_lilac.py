def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    n=sum(len(z[0]) for z in l);k=n%3
    bgc,c0,c1=(('#2D1457','#FFFFFF','#3DD6A3'),('#3DD6A3','#2D1457','#FFFFFF'),('#FFFFFF','#2D1457','#7B4DD8'))[k]
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (110 if len(l)>1 else 170)
        t+='<div class="ln" style="display:inline-block;font-size:%dpx;line-height:1.35;white-space:nowrap;color:%s">%s</div><br>'%(sz,c1 if y else c0,tt)
    top,hh=(0,980) if ik else (470,980)
    blk=('<div style="%sposition:absolute;left:-40px;top:%dpx;width:1160px;height:%dpx;background:%s;clip-path:polygon(0 0,100%% 0,100%% 100%%,0 91%%);filter:drop-shadow(0 18px 0 rgba(45,20,87,.25));display:flex;align-items:center;justify-content:center;box-sizing:border-box;padding-bottom:60px"><div style="width:900px;direction:rtl;text-align:center">%s</div></div>'%(vi,top,hh,bgc,t))
    ico=''
    if ik:
        ico=('<div style="%sposition:absolute;left:210px;top:1090px;width:660px;height:660px;transform:rotate(-4deg)">'%vt+
             '<svg viewBox="0 0 200 200" width="660" height="660" style="filter:drop-shadow(0 18px 0 rgba(45,20,87,.3))">%s</svg></div>'%ic[ik])
    js="<script>document.querySelectorAll('.ln').forEach(function(e){var w=e.getBoundingClientRect().width;if(w>860){e.style.fontSize=(parseFloat(getComputedStyle(e).fontSize)*860/w)+'px';}});</script>"
    return '<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:ltr;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">'+blk+ico+js+'</body>'
