def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (110 if len(l)>1 else 170)
        st='color:#FFC145' if y else 'color:#FFF3D6'
        t+='<div class="ln" style="display:inline-block;font-size:%dpx;line-height:1.3;white-space:nowrap;%s">%s</div><br>'%(sz,st,tt)
    ty=1080 if ik else 700
    panel='background:rgba(4,34,38,.82);border-right:16px solid #FFC145;border-radius:30px;width:900px;padding:40px 30px;box-shadow:0 18px 0 rgba(0,0,0,.28);'
    txt='<div style="%sposition:absolute;left:0;top:%dpx;width:1080px;display:flex;justify-content:center"><div style="%s">%s</div></div>'%(vi,ty,panel,t)
    ico=''
    if ik:
        ico=('<div style="%sposition:absolute;left:190px;top:170px;width:700px;height:700px;transform:rotate(-2deg)">'%vt+
             '<svg viewBox="0 0 200 200" width="700" height="700" style="filter:drop-shadow(0 18px 0 rgba(0,0,0,.35))">%s</svg></div>'%ic[ik])
    js="<script>document.querySelectorAll('.ln').forEach(function(e){var w=e.getBoundingClientRect().width;if(w>820){e.style.fontSize=(parseFloat(getComputedStyle(e).fontSize)*820/w)+'px';}});</script>"
    return '<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">'+txt+ico+js+'</body>'
