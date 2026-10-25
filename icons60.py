IND,TERRA,OCH,CRM,CHAR,SAGE='#2F3FA3','#D2603A','#E3A72F','#F7EEDC','#2B2724','#7BA37A'
S={}
def person(x,c): return f'<circle cx="{x}" cy="70" r="26" fill="{c}"/><path d="M{x-44} 168 Q{x-44} 108 {x} 108 Q{x+44} 108 {x+44} 168Z" fill="{c}"/>'
S['pair']=person(66,IND)+person(134,TERRA)+f'<path d="M92 150 H108" stroke="{OCH}" stroke-width="9" stroke-linecap="round"/>'
S['heart']=(f'<path d="M100 176 C20 118 28 44 72 44 C90 44 100 60 100 60 C100 60 110 44 128 44 C172 44 180 118 100 176Z" fill="{TERRA}"/><path d="M56 78 Q60 62 76 62" stroke="{CRM}" stroke-width="9" fill="none" stroke-linecap="round"/>')
S['gift']=(f'<rect x="30" y="86" width="140" height="92" rx="10" fill="{OCH}"/><rect x="22" y="64" width="156" height="30" rx="8" fill="{TERRA}"/><rect x="88" y="64" width="24" height="114" fill="{IND}"/>'
 f'<path d="M100 64 C60 18 36 56 78 64Z" fill="{IND}"/><path d="M100 64 C140 18 164 56 122 64Z" fill="{IND}"/>')
S['padlock']=(f'<path d="M64 98 V64 A36 36 0 0 1 134 52" fill="none" stroke="{TERRA}" stroke-width="18" stroke-linecap="round"/><rect x="40" y="96" width="120" height="86" rx="16" fill="{IND}"/><circle cx="100" cy="138" r="14" fill="{CRM}"/>')
S['exchange']=(f'<path d="M24 116 C24 90 54 84 62 104 C70 84 100 90 100 116 C100 140 62 156 62 156 C62 156 24 140 24 116Z" fill="{TERRA}"/><path d="M100 84 C100 58 130 52 138 72 C146 52 176 58 176 84 C176 108 138 124 138 124 C138 124 100 108 100 84Z" fill="{OCH}"/>'
 f'<path d="M60 40 C90 10 140 14 160 36" fill="none" stroke="{IND}" stroke-width="9" stroke-linecap="round"/><path d="M152 18 L172 40 L144 46Z" fill="{IND}"/><path d="M140 176 C110 196 60 192 40 170" fill="none" stroke="{IND}" stroke-width="9" stroke-linecap="round"/><path d="M48 192 L28 168 L56 164Z" fill="{IND}"/>')
S['umbrella']=(f'<path d="M16 100 A84 84 0 0 1 184 100 Q166 88 150 100 Q134 88 117 100 Q100 88 83 100 Q66 88 50 100 Q34 88 16 100Z" fill="{IND}"/><path d="M100 100 V160 A16 16 0 0 1 68 160" fill="none" stroke="{TERRA}" stroke-width="12" stroke-linecap="round"/>'
 f'<g fill="{OCH}"><circle cx="40" cy="150" r="6"/><circle cx="160" cy="140" r="6"/><circle cx="140" cy="176" r="6"/></g>')
S['house']=(f'<rect x="38" y="90" width="124" height="88" rx="6" fill="{CRM}" stroke="{CHAR}" stroke-width="6"/><path d="M20 98 L100 28 L180 98Z" fill="{TERRA}"/><rect x="84" y="124" width="32" height="54" rx="8" fill="{IND}"/><rect x="48" y="108" width="24" height="24" rx="4" fill="{OCH}"/>')
S['loop']=(f'<path d="M156 70 A64 64 0 1 0 164 118" fill="none" stroke="{IND}" stroke-width="22" stroke-linecap="round"/><path d="M178 40 L170 96 L120 72Z" fill="{IND}"/><path d="M70 108 L100 76 L130 108Z" fill="{TERRA}"/>')
S['cup']=(f'<path d="M56 36 H144 V90 A44 44 0 0 1 56 90Z" fill="{OCH}"/><path d="M56 52 H30 Q30 100 62 108" fill="none" stroke="{OCH}" stroke-width="14"/><path d="M144 52 H170 Q170 100 138 108" fill="none" stroke="{OCH}" stroke-width="14"/><rect x="90" y="130" width="20" height="30" fill="{TERRA}"/><rect x="62" y="158" width="76" height="22" rx="8" fill="{IND}"/><path d="M76 56 V86" stroke="{CRM}" stroke-width="9" stroke-linecap="round"/>')
S['chest']=(f'<rect x="24" y="92" width="152" height="86" rx="10" fill="{OCH}"/><path d="M24 96 A76 62 0 0 1 176 96Z" fill="{TERRA}"/><rect x="52" y="64" width="16" height="114" fill="{IND}"/><rect x="132" y="64" width="16" height="114" fill="{IND}"/><circle cx="100" cy="116" r="14" fill="{CRM}"/>')
if __name__=='__main__':
    from playwright.sync_api import sync_playwright
    h='<body style="margin:0;background:#EFE3C8;display:flex;flex-wrap:wrap;width:1200px">'+''.join(f'<svg viewBox="0 0 200 200" width="200" height="200">{v}</svg>' for v in S.values())+'</body>'
    with sync_playwright() as p:
        b=p.chromium.launch();pg=b.new_page(viewport={'width':1200,'height':400});pg.set_content(h);pg.screenshot(path='icons60_sheet.png');b.close()
    print(list(S))
