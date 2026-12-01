def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (110 if len(l)>1 else 170)
        st='background:linear-gradient(transparent 52%%,#FFB400 52%%);padding:0 26px;' if y else ''
        t+='<div class="ln" style="display:inline-block;font-size:%dpx;line-height:1.5;white-space:nowrap;color:#16181D;%s">%s</div><br>'%(sz,st,tt)
    top,hh=(150,940) if ik else (260,900)
    blk=('<div style="%sposition:absolute;left:0;top:%dpx;width:1080px;height:%dpx;display:flex;align-items:center;justify-content:center"><div style="width:900px;direction:rtl;text-align:center">%s</div></div>'%(vi,top,hh,t))
    ico=''
    if ik:
        ico=('<div style="%sposition:absolute;left:290px;top:1270px;width:500px;height:500px">'%vt+
             '<svg viewBox="0 0 200 200" width="500" height="500">%s</svg></div>'%ic[ik])
    js="<script>document.querySelectorAll('.ln').forEach(function(e){var w=e.getBoundingClientRect().width;if(w>860){e.style.fontSize=(parseFloat(getComputedStyle(e).fontSize)*860/w)+'px';}});</script>"
    return '<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:ltr;font-family:DejaVu Sans,FreeSerif;font-weight:bold;text-align:center">'+blk+ico+js+'</body>'
