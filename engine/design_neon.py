def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (120 if len(l)>1 else 190)
        st='color:#D7FF3A' if y else 'color:#FFFFFF'
        t+='<div class="ln" style="display:inline-block;font-size:%dpx;line-height:1.25;white-space:nowrap;%s">%s</div><br>'%(sz,st,tt)
    ty=230 if ik else 690
    band='background:linear-gradient(90deg,rgba(30,8,110,.9),rgba(150,16,120,.9));border-top:10px solid #D7FF3A;border-bottom:10px solid #D7FF3A;width:1320px;padding:34px 0;transform:rotate(-6deg);'
    txt='<div style="%sposition:absolute;left:-120px;top:%dpx;width:1320px;display:flex;justify-content:center"><div style="%s">%s</div></div>'%(vi,ty,band,t)
    ico=''
    if ik:
        ico=('<div style="%sposition:absolute;left:200px;top:1010px;width:680px;height:680px;transform:rotate(4deg)">'%vt+
             '<svg viewBox="0 0 200 200" width="680" height="680" style="filter:drop-shadow(0 20px 0 rgba(10,0,60,.5))">%s</svg></div>'%ic[ik])
    js="<script>document.querySelectorAll('.ln').forEach(function(e){var w=e.getBoundingClientRect().width;if(w>930){e.style.fontSize=(parseFloat(getComputedStyle(e).fontSize)*930/w)+'px';}});</script>"
    return '<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">'+txt+ico+js+'</body>'
