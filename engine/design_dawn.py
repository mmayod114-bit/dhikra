def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (110 if len(l)>1 else 170)
        st='color:#FFC857' if y else 'color:#FFF1E6'
        t+='<div class="ln" style="display:inline-block;font-size:%dpx;line-height:1.3;white-space:nowrap;text-shadow:0 6px 0 rgba(30,10,50,.55);%s">%s</div><br>'%(sz,st,tt)
    ty=250 if ik else 780
    bar='border-bottom:10px solid #FFC857;width:960px;padding:10px 0 26px;'
    txt='<div style="%sposition:absolute;left:0;top:%dpx;width:1080px;display:flex;justify-content:center"><div style="%s">%s</div></div>'%(vi,ty,bar,t)
    ico=''
    if ik:
        ico=('<div style="%sposition:absolute;left:190px;top:900px;width:700px;height:700px;transform:rotate(3deg)">'%vt+
             '<svg viewBox="0 0 200 200" width="700" height="700" style="filter:drop-shadow(0 20px 0 rgba(30,10,50,.45))">%s</svg></div>'%ic[ik])
    js="<script>document.querySelectorAll('.ln').forEach(function(e){var w=e.getBoundingClientRect().width;if(w>900){e.style.fontSize=(parseFloat(getComputedStyle(e).fontSize)*900/w)+'px';}});</script>"
    return '<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">'+txt+ico+js+'</body>'
