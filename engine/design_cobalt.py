def H(l,ik,mode):
    ik=ik.rstrip('!') if ik else ik
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    t="";n=0
    for j,z in enumerate(l):
        tt,y=z[0],z[1];n+=len(tt)
        sz=z[2] if len(z)>2 and z[2] else (110 if len(l)>1 else 170)
        st='color:#2433FF' if y else 'color:#101828'
        t+='<div class="ln" style="display:inline-block;font-size:%dpx;line-height:1.35;white-space:nowrap;%s">%s</div><br>'%(sz,st,tt)
    tilt=((n*7)%9-4)*0.8
    top,hh=(170,640) if ik else (520,820)
    card=('<div style="%sposition:absolute;left:80px;top:%dpx;width:920px;height:%dpx;background:#FFFFFF;border:9px solid #101828;border-radius:36px;box-shadow:22px 24px 0 #2433FF;display:flex;align-items:center;justify-content:center;transform:rotate(%.1fdeg);box-sizing:border-box;padding:0 30px"><div>%s</div></div>'%(vi,top,hh,tilt,t))
    ico=''
    if ik:
        ico=('<div style="%sposition:absolute;left:230px;top:930px;width:700px;height:700px;transform:rotate(%.1fdeg);background:#2433FF;border:9px solid #101828;border-radius:44px;box-shadow:-20px 22px 0 #101828;box-sizing:border-box">'%(vt,-tilt*1.3+3)+
             '<svg viewBox="0 0 200 200" width="682" height="682" style="margin:0">%s</svg></div>'%ic[ik])
    js="<script>document.querySelectorAll('.ln').forEach(function(e){var w=e.getBoundingClientRect().width;if(w>820){e.style.fontSize=(parseFloat(getComputedStyle(e).fontSize)*820/w)+'px';}});</script>"
    return '<body style="margin:0;width:1080px;height:1920px;background:transparent;position:relative;overflow:hidden;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">'+card+ico+js+'</body>'
