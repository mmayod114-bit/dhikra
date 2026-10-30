def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t=""
    for j,z in enumerate(l):
        tt,y=z[0],z[1]
        sz=z[2] if len(z)>2 and z[2] else (110 if len(l)>1 else 170)
        st='color:#FFD166' if y else 'color:#FFFFFF'
        if sz<=80: st='color:#9FD6E8'
        t+='<div class="ln" style="display:inline-block;font-size:%dpx;line-height:1.35;white-space:nowrap;%s">%s</div><br>'%(sz,st,tt)
    top,hh=(800,520) if ik else (700,520)
    band=('<div style="%sposition:absolute;left:-260px;top:%dpx;width:1600px;height:%dpx;background:#0B2A4A;border-top:14px solid #FF6B5A;border-bottom:14px solid #FF6B5A;display:flex;align-items:center;justify-content:center;transform:rotate(-8deg);box-sizing:border-box;box-shadow:0 26px 0 rgba(6,24,44,.35)"><div style="width:900px;direction:rtl;text-align:center">%s</div></div>'%(vi,top,hh,t))
    ico=''
    if ik:
        ico=('<div style="%sposition:absolute;left:250px;top:150px;width:580px;height:580px;transform:rotate(5deg)">'%vt+
             '<svg viewBox="0 0 200 200" width="580" height="580" style="filter:drop-shadow(0 20px 0 rgba(6,40,60,.4))">%s</svg></div>'%ic[ik])
    js="<script>document.querySelectorAll('.ln').forEach(function(e){var w=e.getBoundingClientRect().width;if(w>820){e.style.fontSize=(parseFloat(getComputedStyle(e).fontSize)*820/w)+'px';}});</script>"
    return '<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:ltr;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">'+band+ico+js+'</body>'
