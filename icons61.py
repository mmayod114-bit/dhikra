BN,CU,AM,BO,TL,RD,GR='#2A1F2D','#C9772F','#FFB347','#F4E9D8','#3FB8AF','#D6453D','#8C7B6B'
S={}
S['bag']=f'<path d="M70 50 Q100 20 130 50 L120 66 H80Z" fill="{CU}"/><path d="M80 66 H120 C170 96 176 176 100 178 C24 176 30 96 80 66Z" fill="{AM}"/><rect x="72" y="62" width="56" height="12" rx="6" fill="{CU}"/><circle cx="100" cy="126" r="26" fill="{BO}"/>'
S['case']=f'<path d="M72 64 V50 Q72 38 84 38 H116 Q128 38 128 50 V64" fill="none" stroke="{BO}" stroke-width="12"/><rect x="24" y="64" width="152" height="108" rx="16" fill="{CU}"/><rect x="24" y="104" width="152" height="12" fill="{BN}" opacity=".4"/><rect x="88" y="98" width="24" height="26" rx="6" fill="{AM}"/>'
S['down']=f'<path d="M70 24 H130 V96 H170 L100 176 L30 96 H70Z" fill="{RD}"/><path d="M84 40 V92" stroke="{BO}" stroke-width="9" stroke-linecap="round" opacity=".6"/>'
S['thought']=f'<ellipse cx="100" cy="76" rx="76" ry="52" fill="{BO}"/><circle cx="52" cy="82" r="38" fill="{BO}"/><circle cx="150" cy="82" r="38" fill="{BO}"/><circle cx="62" cy="150" r="14" fill="{BO}"/><circle cx="38" cy="180" r="9" fill="{BO}"/>'
S['earth']=f'<circle cx="100" cy="100" r="80" fill="{TL}"/><path d="M52 66 Q70 40 98 52 Q92 78 70 88 Q48 90 52 66Z" fill="{BO}"/><path d="M112 98 Q146 86 152 120 Q140 152 116 150 Q104 124 112 98Z" fill="{BO}"/>'
S['sofa']=f'<rect x="34" y="62" width="132" height="64" rx="26" fill="{CU}"/><rect x="14" y="90" width="44" height="64" rx="18" fill="{AM}"/><rect x="142" y="90" width="44" height="64" rx="18" fill="{AM}"/><rect x="40" y="108" width="120" height="46" rx="12" fill="{AM}"/><rect x="44" y="154" width="14" height="22" rx="5" fill="{GR}"/><rect x="142" y="154" width="14" height="22" rx="5" fill="{GR}"/>'
S['bowl']=f'<path d="M100 20 C124 56 130 68 100 80 C70 68 76 56 100 20Z" fill="{TL}"/><path d="M14 130 Q40 106 66 130 T118 130 T170 130 T200 126 V190 H14Z" fill="{TL}"/><path d="M14 156 Q40 134 66 156 T118 156 T170 156 T200 152" fill="none" stroke="{BO}" stroke-width="7" opacity=".6"/>'
S['blaze']=f'<path d="M100 14 C150 70 176 100 160 140 C150 174 118 186 100 186 C70 186 36 168 40 126 C42 100 62 84 70 60 C84 78 90 84 94 94 C102 70 98 40 100 14Z" fill="{RD}"/><path d="M100 80 C128 112 140 128 130 152 C124 170 112 176 100 176 C82 176 66 164 70 144 C72 130 86 120 90 108 C96 114 98 120 100 80Z" fill="{AM}"/><path d="M100 128 C112 140 116 150 108 162 C104 168 96 168 92 162 C86 150 92 140 100 128Z" fill="{BO}"/>'
S['smoke']=f'<circle cx="64" cy="150" r="30" fill="{GR}" opacity=".95"/><circle cx="104" cy="120" r="34" fill="{GR}" opacity=".75"/><circle cx="136" cy="80" r="28" fill="{GR}" opacity=".55"/><circle cx="110" cy="46" r="20" fill="{GR}" opacity=".35"/><circle cx="148" cy="24" r="12" fill="{GR}" opacity=".2"/>'
S['ask']=f'<path d="M64 70 C64 36 136 34 136 76 C136 106 100 108 100 138" fill="none" stroke="{AM}" stroke-width="26" stroke-linecap="round"/><circle cx="100" cy="176" r="16" fill="{AM}"/>'
S['mat2']=f'<rect x="38" y="20" width="124" height="160" rx="18" fill="{TL}"/><rect x="50" y="32" width="100" height="136" rx="10" fill="none" stroke="{BO}" stroke-width="6"/><path d="M68 150 V90 A32 32 0 0 1 132 90 V150Z" fill="{BO}" opacity=".9"/><rect x="86" y="108" width="28" height="42" rx="6" fill="{TL}"/>'
if __name__=='__main__':
    from playwright.sync_api import sync_playwright
    h='<body style="margin:0;background:#2A1F2D;display:flex;flex-wrap:wrap;width:1200px">'+''.join(f'<svg viewBox="0 0 200 200" width="200" height="200">{v}</svg>' for v in S.values())+'</body>'
    with sync_playwright() as p:
        b=p.chromium.launch();pg=b.new_page(viewport={'width':1200,'height':400});pg.set_content(h);pg.screenshot(path='icons61_sheet.png');b.close()
    print(list(S))
