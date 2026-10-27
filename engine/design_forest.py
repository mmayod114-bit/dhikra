def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (110 if len(l)>1 else 170)
        st='color:#C93E12' if y else 'color:#0B3326'
        t+='<div class="ln" style="display:inline-block;font-size:%dpx;line-height:1.35;white-space:nowrap;%s">%s</div><br>'%(sz,st,tt)
    top,hh=(0,900) if ik else (520,880)
    blk=('<div style="%sposition:absolute;left:-40px;top:%dpx;width:1160px;height:%dpx;background:#E6F4DC;border-bottom:16px solid #C93E12;display:flex;align-items:center;justify-content:center;padding:0 40px;box-sizing:border-box"><div>%s</div></div>'%(vi,top,hh,t))
    ico=''
    if ik:
        ico=('<div style="%sposition:absolute;left:190px;top:1030px;width:700px;height:700px;transform:rotate(-2deg)">'%vt+
             '<svg viewBox="0 0 200 200" width="700" height="700" style="filter:drop-shadow(0 18px 0 rgba(3,28,20,.5))">%s</svg></div>'%ic[ik])
    js="<script>document.querySelectorAll('.ln').forEach(function(e){var w=e.getBoundingClientRect().width;if(w>900){e.style.fontSize=(parseFloat(getComputedStyle(e).fontSize)*900/w)+'px';}});</script>"
    return '<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">'+blk+ico+js+'</body>'
