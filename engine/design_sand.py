def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (110 if len(l)>1 else 170)
        st='color:#B3262F' if y else 'color:#2A2F36'
        if sz<70: st='color:#5B5B5B'
        t+='<div class="ln" style="display:inline-block;font-size:%dpx;line-height:1.3;white-space:nowrap;%s">%s</div><br>'%(sz,st,tt)
    ty=1180 if ik else 740
    card='background:#F6EEDD;border-radius:44px;width:900px;padding:44px 30px;box-shadow:0 22px 0 rgba(0,0,0,.35);border:6px solid #D9A441;'
    txt='<div style="%sposition:absolute;left:0;top:%dpx;width:1080px;display:flex;justify-content:center"><div style="%s">%s</div></div>'%(vi,ty,card,t)
    ico=''
    if ik:
        ico=('<div style="%sposition:absolute;left:220px;top:200px;width:640px;height:640px;transform:rotate(-3deg)">'%vt+
             '<svg viewBox="0 0 200 200" width="640" height="640" style="filter:drop-shadow(0 20px 0 rgba(0,0,0,.4))">%s</svg></div>'%ic[ik])
    js="<script>document.querySelectorAll('.ln').forEach(function(e){var w=e.getBoundingClientRect().width;if(w>820){e.style.fontSize=(parseFloat(getComputedStyle(e).fontSize)*820/w)+'px';}});</script>"
    return '<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">'+txt+ico+js+'</body>'
