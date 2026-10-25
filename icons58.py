NV,SIL,MINT,AQ,AMB,COR,LIL,DEEP='#06242B','#E6F3EF','#8FF0C4','#2FB3A6','#FFC27A','#FF7A6B','#9C8CFF','#0F5A56'
import math
S={}
S['moon']=(f'<mask id="mm"><rect width="200" height="200" fill="white"/><circle cx="138" cy="78" r="62" fill="black"/></mask><circle cx="96" cy="104" r="78" fill="{SIL}" mask="url(#mm)"/><ellipse cx="124" cy="164" rx="60" ry="15" fill="{AQ}"/><ellipse cx="152" cy="154" rx="30" ry="14" fill="{AQ}"/>')
S['clock']=(f'<circle cx="52" cy="46" r="22" fill="{MINT}"/><circle cx="148" cy="46" r="22" fill="{MINT}"/><circle cx="100" cy="108" r="64" fill="{SIL}" stroke="{AQ}" stroke-width="10"/>'
 f'<path d="M100 108 V66 M100 108 L128 124" stroke="{NV}" stroke-width="9" stroke-linecap="round"/><path d="M56 164 L44 184 M144 164 L156 184" stroke="{AQ}" stroke-width="9" stroke-linecap="round"/>'
 f'<path d="M14 66 Q6 86 14 106 M186 66 Q194 86 186 106" stroke="{AMB}" stroke-width="7" fill="none" stroke-linecap="round"/>')
S['bed']=(f'<rect x="16" y="70" width="16" height="110" rx="6" fill="{AQ}"/><rect x="16" y="130" width="168" height="26" rx="8" fill="{AQ}"/><rect x="24" y="154" width="12" height="26" fill="{DEEP}"/><rect x="164" y="154" width="12" height="26" fill="{DEEP}"/>'
 f'<rect x="34" y="108" width="150" height="26" rx="10" fill="{SIL}"/><rect x="40" y="88" width="52" height="26" rx="13" fill="{MINT}"/><path d="M98 110 H184 V134 H98Z" fill="{LIL}"/>'
)
S['key']=(f'<circle cx="100" cy="100" r="92" fill="{MINT}" opacity=".14"/><circle cx="64" cy="82" r="38" fill="none" stroke="{AMB}" stroke-width="18"/><rect x="92" y="76" width="92" height="16" rx="8" fill="{AMB}"/><rect x="148" y="92" width="14" height="30" rx="4" fill="{AMB}"/><rect x="168" y="92" width="14" height="22" rx="4" fill="{AMB}"/>')
S['hands']=(f'<path d="M26 82 C26 150 66 178 100 178 C134 178 174 150 174 82 L152 74 C152 120 132 144 100 144 C68 144 48 120 48 74Z" fill="{SIL}"/><circle cx="100" cy="66" r="30" fill="{AMB}"/>'
 f'<g stroke="{AMB}" stroke-width="8" stroke-linecap="round"><path d="M100 14 V24 M50 34 L57 41 M150 34 L143 41"/></g>')
S['book']=(f'<path d="M100 56 C76 40 44 40 24 48 V158 C44 150 76 150 100 166 C124 150 156 150 176 158 V48 C156 40 124 40 100 56Z" fill="{SIL}"/><path d="M100 56 V166" stroke="{AQ}" stroke-width="7"/>'
 f'<path d="M42 72 H84 M42 92 H84 M42 112 H84 M116 72 H158 M116 92 H158 M116 112 H158" stroke="{AQ}" stroke-width="6" stroke-linecap="round" opacity=".7"/><path d="M134 40 V84 L146 74 L158 84 V44Z" fill="{COR}"/>')
S['mountain']=(f'<path d="M6 178 L72 64 L104 120 L132 78 L194 178Z" fill="{AQ}"/><path d="M72 64 L52 100 L92 100Z" fill="{SIL}"/><path d="M132 78 L114 108 L150 108Z" fill="{SIL}"/><rect x="6" y="176" width="188" height="12" rx="6" fill="{DEEP}"/>')
bd=''.join(f'<circle cx="{100+56*math.cos(2*math.pi*k/12-1.5708):.1f}" cy="{80+56*math.sin(2*math.pi*k/12-1.5708):.1f}" r="13" fill="{MINT if k%2==0 else SIL}"/>' for k in range(12))
S['beads']=(bd+f'<path d="M100 150 V172" stroke="{AMB}" stroke-width="7"/><circle cx="100" cy="162" r="14" fill="{AMB}"/><path d="M88 174 H112 L108 196 H92Z" fill="{AMB}"/>')
S['heartm']=(f'<circle cx="100" cy="100" r="92" fill="none" stroke="{MINT}" stroke-width="5" opacity=".55" stroke-dasharray="10 12"/><path d="M100 172 C26 118 32 56 74 56 C90 56 100 70 100 70 C100 70 110 56 126 56 C168 56 174 118 100 172Z" fill="{COR}"/><path d="M62 82 Q66 70 78 70" stroke="{SIL}" stroke-width="7" fill="none" stroke-linecap="round"/>')
S['check']=(f'<circle cx="100" cy="100" r="92" fill="none" stroke="{MINT}" stroke-width="6" opacity=".6"/><circle cx="100" cy="100" r="74" fill="{AQ}"/><path d="M60 102 L90 132 L142 70" stroke="{SIL}" stroke-width="18" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
S['drops']=(f'<path d="M100 20 C100 20 56 76 56 112 A44 44 0 0 0 144 112 C144 76 100 20 100 20Z" fill="{AQ}"/><path d="M82 112 Q82 134 98 142" stroke="{SIL}" stroke-width="8" fill="none" stroke-linecap="round"/>'
 f'<path d="M40 118 C40 118 22 142 22 154 A18 18 0 0 0 58 154 C58 142 40 118 40 118Z" fill="{MINT}"/><path d="M162 108 C162 108 144 132 144 144 A18 18 0 0 0 180 144 C180 132 162 108 162 108Z" fill="{MINT}"/>')
S['dropx']=(f'<path d="M100 14 C100 14 52 76 52 120 A48 48 0 0 0 148 120 C148 76 100 14 100 14Z" fill="{MINT}"/><path d="M78 120 Q78 142 96 150" stroke="{SIL}" stroke-width="9" fill="none" stroke-linecap="round"/>')
S['rug']=(f'<rect x="44" y="22" width="112" height="156" rx="10" fill="{LIL}"/><path d="M68 166 V94 A32 40 0 0 1 132 94 V166Z" fill="{AQ}"/><circle cx="100" cy="112" r="14" fill="{AMB}"/>'
 f'<g stroke="{SIL}" stroke-width="5" stroke-linecap="round">'+''.join(f'<path d="M{x} 8 V22 M{x} 178 V192"/>' for x in range(54,156,18))+'</g>')
S['sunrise']=(f'<circle cx="100" cy="118" r="46" fill="{AMB}"/><g stroke="{AMB}" stroke-width="9" stroke-linecap="round"><path d="M100 36 V52 M44 60 L55 71 M156 60 L145 71 M22 112 H38 M162 112 H178"/></g><path d="M0 118 H200 V200 H0Z" fill="{DEEP}"/><path d="M0 140 C40 124 70 150 110 140 C150 130 170 146 200 138 V200 H0Z" fill="{AQ}"/>')
S['one']=(f'<circle cx="100" cy="100" r="84" fill="{AQ}"/><circle cx="100" cy="100" r="92" fill="none" stroke="{MINT}" stroke-width="5" opacity=".6"/><text x="100" y="146" font-size="130" text-anchor="middle" fill="{SIL}" font-family="FreeSerif" font-weight="bold">١</text>')
S['globe']=(f'<circle cx="100" cy="100" r="76" fill="{AQ}"/><path d="M60 70 C76 52 100 60 96 80 C92 98 70 96 66 112 C56 100 52 84 60 70Z" fill="{MINT}"/><path d="M118 94 C136 84 156 96 150 118 C146 138 126 144 116 132 C108 120 108 102 118 94Z" fill="{MINT}"/><ellipse cx="100" cy="100" rx="96" ry="26" fill="none" stroke="{AMB}" stroke-width="7" transform="rotate(-24 100 100)"/>')
S['mosque']=(f'<rect x="20" y="132" width="160" height="46" rx="4" fill="{SIL}"/><path d="M52 132 A48 52 0 0 1 148 132Z" fill="{AQ}"/><path d="M100 80 V62" stroke="{AMB}" stroke-width="7" stroke-linecap="round"/><path d="M110 46 A14 14 0 1 0 110 70 A11 11 0 1 1 110 46Z" fill="{AMB}"/><path d="M80 178 V152 A20 24 0 0 1 120 152 V178Z" fill="{DEEP}"/><rect x="26" y="150" width="14" height="28" rx="7" fill="{DEEP}"/><rect x="160" y="150" width="14" height="28" rx="7" fill="{DEEP}"/><rect x="4" y="176" width="192" height="12" rx="5" fill="{DEEP}"/>')
S['fortress']=(f'<path d="M16 178 V84 H44 V100 H64 V84 H84 V100 H116 V84 H136 V100 H156 V84 H184 V178Z" fill="{SIL}"/><path d="M78 178 V132 A22 26 0 0 1 122 132 V178Z" fill="{DEEP}"/><path d="M32 112 H62 M138 112 H168" stroke="{AQ}" stroke-width="8" stroke-linecap="round"/><rect x="4" y="176" width="192" height="12" rx="5" fill="{AQ}"/>')

if __name__=='__main__':
    from playwright.sync_api import sync_playwright
    h='<body style="margin:0;background:#0a3b38;display:flex;flex-wrap:wrap;width:1200px">'+''.join(f'<svg viewBox="0 0 200 200" width="200" height="200">{v}</svg>' for v in S.values())+'</body>'
    with sync_playwright() as p:
        b=p.chromium.launch();pg=b.new_page(viewport={'width':1200,'height':800});pg.set_content(h);pg.screenshot(path='icons58_sheet.png');b.close()
    print(list(S))
