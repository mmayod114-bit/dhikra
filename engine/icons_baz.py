DP,VI,MN,WH,PK,LI='#2D1457','#7B4DD8','#3DD6A3','#FFFFFF','#FF8FB1','#CDB8F0'
S={}
S['scrollp']=f'<rect x="40" y="30" width="120" height="140" rx="10" fill="{WH}"/><rect x="28" y="22" width="144" height="22" rx="11" fill="{VI}"/><rect x="28" y="156" width="144" height="22" rx="11" fill="{VI}"/><path d="M62 70 H138 M62 92 H138 M62 114 H112" stroke="{DP}" stroke-width="9" stroke-linecap="round"/>'
S['barsup']=f'<rect x="24" y="124" width="30" height="52" rx="6" fill="{LI}"/><rect x="66" y="96" width="30" height="80" rx="6" fill="{VI}"/><rect x="108" y="66" width="30" height="110" rx="6" fill="{MN}"/><rect x="150" y="36" width="30" height="140" rx="6" fill="{DP}"/><path d="M20 90 L74 50 L112 70 L160 20" fill="none" stroke="{PK}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>'
S['cloudw']=f'<path d="M56 100 C28 100 24 64 52 58 C56 30 100 22 114 52 C142 42 170 64 158 92 C178 96 178 100 158 100Z" fill="{DP}"/><path d="M20 130 H110 C130 130 130 110 112 112 M40 156 H150 C172 156 172 134 150 138 M70 182 H120" fill="none" stroke="{MN}" stroke-width="11" stroke-linecap="round"/>'
def beads():
    import math
    o=''
    for i in range(12):
        a=i/12*6.2832;x=100+64*math.cos(a);y=84+56*math.sin(a)
        o+=f'<circle cx="{x:.1f}" cy="{y:.1f}" r="15" fill="{[VI,MN,DP][i%3]}"/>'
    return o+f'<path d="M100 144 V178" stroke="{DP}" stroke-width="10" stroke-linecap="round"/><path d="M100 180 L84 196 H116Z" fill="{PK}"/>'
S['beads']=beads()
S['n2b']=f'<circle cx="100" cy="100" r="82" fill="{VI}"/><text x="100" y="138" font-size="120" text-anchor="middle" font-family="DejaVu Sans" font-weight="bold" fill="{WH}">٢</text>'
S['n3b']=f'<circle cx="100" cy="100" r="82" fill="{MN}"/><text x="100" y="138" font-size="120" text-anchor="middle" font-family="DejaVu Sans" font-weight="bold" fill="{DP}">٣</text>'
S['envl']=f'<rect x="20" y="46" width="160" height="112" rx="14" fill="{WH}"/><path d="M20 58 L100 114 L180 58" fill="none" stroke="{VI}" stroke-width="10" stroke-linejoin="round"/><path d="M100 150 C62 124 60 98 78 92 C90 88 100 98 100 98 C100 98 110 88 122 92 C140 98 138 124 100 150Z" fill="{PK}" transform="translate(0,-6) scale(1)"/>'
S['book4']=f'<path d="M100 56 C72 36 36 40 18 50 V158 C36 148 72 144 100 164Z" fill="{WH}"/><path d="M100 56 C128 36 164 40 182 50 V158 C164 148 128 144 100 164Z" fill="{MN}"/><path d="M34 74 C56 70 78 74 90 82 M34 96 C56 92 78 96 90 104 M34 118 C56 114 78 118 90 126" fill="none" stroke="{VI}" stroke-width="7" stroke-linecap="round"/><path d="M166 74 C144 70 122 74 110 82 M166 96 C144 92 122 96 110 104 M166 118 C144 114 122 118 110 126" fill="none" stroke="{DP}" stroke-width="7" stroke-linecap="round"/>'
S['tick4']=f'<rect x="26" y="26" width="148" height="148" rx="36" fill="{MN}"/><path d="M58 104 L88 134 L144 70" fill="none" stroke="{DP}" stroke-width="20" stroke-linecap="round" stroke-linejoin="round"/>'
S['m_d4']=f'<path d="M100 14 L170 100 L100 186 L30 100Z" fill="{VI}"/>'
S['m_t4']=f'<path d="M100 24 L176 168 H24Z" fill="{MN}"/>'
S['m_s4']=f'<rect x="30" y="30" width="140" height="140" rx="22" fill="{PK}"/>'
