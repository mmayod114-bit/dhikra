IN,CB,LB,IV,WH='#101828','#2433FF','#9DA9FF','#F4F0E6','#FFFFFF'
S={}
S['pad']=f'<path d="M34 76 H166 C180 76 188 90 184 108 L172 156 C168 170 150 174 142 160 L128 138 H72 L58 160 C50 174 32 170 28 156 L16 108 C12 90 20 76 34 76Z" fill="{IV}"/><path d="M52 98 L72 112 L52 126Z" fill="{CB}"/><rect x="126" y="96" width="18" height="18" rx="3" fill="{CB}"/><path d="M148 118 L162 98 L168 124Z" fill="{LB}"/>'
S['padx']=S['pad']+f'<path d="M24 176 L176 52" stroke="{IN}" stroke-width="22" stroke-linecap="round"/><path d="M24 176 L176 52" stroke="{WH}" stroke-width="8" stroke-linecap="round"/>'
S['noentry']=f'<circle cx="100" cy="100" r="76" fill="none" stroke="{IV}" stroke-width="22"/><path d="M46 154 L154 46" stroke="{IV}" stroke-width="22" stroke-linecap="round"/>'
S['blocks']=f'<rect x="24" y="120" width="68" height="60" rx="8" fill="{IV}"/><rect x="104" y="120" width="68" height="60" rx="8" fill="{LB}"/><rect x="62" y="56" width="68" height="60" rx="8" fill="{WH}"/><path d="M100 20 L140 50 H60Z" fill="{IV}"/>'
S['screen']=f'<rect x="20" y="30" width="160" height="112" rx="12" fill="{IV}"/><rect x="34" y="44" width="132" height="84" rx="6" fill="{IN}"/><path d="M52 64 H100 M52 86 H148 M52 108 H120" stroke="{LB}" stroke-width="9" stroke-linecap="round"/><rect x="84" y="142" width="32" height="22" fill="{IV}"/><rect x="58" y="162" width="84" height="12" rx="6" fill="{IV}"/>'
S['warn3']=f'<path d="M100 22 L182 170 H18Z" fill="{IV}" stroke="{IV}" stroke-width="10" stroke-linejoin="round"/><rect x="90" y="70" width="20" height="54" rx="10" fill="{CB}"/><circle cx="100" cy="146" r="12" fill="{CB}"/>'
def px():
    o=''
    cols=[IV,LB,WH,IN,CB]
    for i in range(5):
        for j in range(5):
            o+=f'<rect x="{26+i*30}" y="{26+j*30}" width="28" height="28" fill="{cols[(i*3+j*2)%5]}"/>'
    return o
S['pixel']=px()
S['bolt']=f'<path d="M116 16 L44 112 H92 L76 184 L156 80 H108Z" fill="{IV}"/>'
S['links']=f'<rect x="20" y="64" width="96" height="60" rx="30" fill="none" stroke="{IV}" stroke-width="16"/><rect x="84" y="82" width="96" height="60" rx="30" fill="none" stroke="{LB}" stroke-width="16"/>'
S['ring1']=f'<circle cx="100" cy="124" r="52" fill="none" stroke="{IV}" stroke-width="22"/><path d="M100 22 L128 52 L100 82 L72 52Z" fill="{LB}"/>'
S['net']=f'<path d="M100 50 L40 140 M100 50 L160 140 M40 140 H160" stroke="{LB}" stroke-width="10"/><rect x="76" y="26" width="48" height="48" rx="8" fill="{IV}"/><rect x="16" y="116" width="48" height="48" rx="8" fill="{IV}"/><rect x="136" y="116" width="48" height="48" rx="8" fill="{IV}"/>'
S['flame2']=f'<path d="M100 18 C110 56 156 78 156 128 C156 164 130 184 100 184 C70 184 44 164 44 128 C44 100 62 86 70 66 C78 82 86 86 90 86 C92 62 94 40 100 18Z" fill="{IV}"/><path d="M100 98 C108 118 128 126 128 148 C128 164 116 172 100 172 C84 172 72 164 72 148 C72 130 92 122 100 98Z" fill="{LB}"/>'
S['spk']=f'<path d="M28 78 H64 L108 40 V160 L64 122 H28Z" fill="{IV}"/><path d="M128 72 C144 90 144 110 128 128 M148 52 C176 80 176 120 148 148" fill="none" stroke="{LB}" stroke-width="12" stroke-linecap="round"/>'
S['frame']=f'<rect x="20" y="30" width="160" height="140" rx="10" fill="{IV}"/><rect x="38" y="48" width="124" height="104" fill="{CB}"/><path d="M38 152 L82 94 L112 128 L130 108 L162 152Z" fill="{LB}"/>'
S['gear']=f'<path d="M100 20 L120 28 L128 48 L150 52 L164 70 L156 90 L164 110 L150 128 L128 132 L120 152 L100 160 L80 152 L72 132 L50 128 L36 110 L44 90 L36 70 L50 52 L72 48 L80 28Z" fill="{IV}" transform="translate(0,10)"/><path d="M100 74 L124 88 V116 L100 130 L76 116 V88Z" fill="{CB}" transform="translate(0,10)"/>'
S['focus']=f'<path d="M24 70 V28 H66 M134 28 H176 V70 M176 130 V172 H134 M66 172 H24 V130" fill="none" stroke="{IV}" stroke-width="18" stroke-linecap="square"/><rect x="76" y="76" width="48" height="48" rx="6" fill="{LB}"/>'
S['play3']=f'<rect x="22" y="38" width="156" height="124" rx="26" fill="{IV}"/><path d="M82 66 L132 100 L82 134Z" fill="{CB}"/>'
S['hg4']=f'<rect x="40" y="20" width="120" height="14" rx="7" fill="{IV}"/><rect x="40" y="166" width="120" height="14" rx="7" fill="{IV}"/><path d="M54 36 H146 C146 72 112 88 108 100 C112 112 146 128 146 164 H54 C54 128 88 112 92 100 C88 88 54 72 54 36Z" fill="{LB}"/><path d="M70 150 H130 C126 130 108 124 100 116 C92 124 74 130 70 150Z" fill="{IV}"/>'
S['swap']=f'<path d="M30 70 H150 M118 38 L158 70 L118 102" fill="none" stroke="{IV}" stroke-width="18" stroke-linecap="round" stroke-linejoin="round"/><path d="M170 130 H50 M82 98 L42 130 L82 162" fill="none" stroke="{LB}" stroke-width="18" stroke-linecap="round" stroke-linejoin="round"/>'
S['cycle']=f'<path d="M46 80 A58 58 0 0 1 148 62" fill="none" stroke="{IV}" stroke-width="20" stroke-linecap="round"/><path d="M160 30 L156 86 L106 68Z" fill="{IV}"/><path d="M154 120 A58 58 0 0 1 52 138" fill="none" stroke="{LB}" stroke-width="20" stroke-linecap="round"/><path d="M40 170 L44 114 L94 132Z" fill="{LB}"/>'
S['qmark']=f'<path d="M64 76 C64 44 100 34 124 48 C148 62 142 92 118 108 C106 116 100 124 100 138" fill="none" stroke="{IV}" stroke-width="24" stroke-linecap="round"/><circle cx="100" cy="170" r="14" fill="{LB}"/>'
for k in ('m_sq','m_tri2','m_dia2','m_bar'): pass
S['m_sq']=f'<rect x="30" y="30" width="140" height="140" rx="16" fill="{IV}"/>'
S['m_tri2']=f'<path d="M100 24 L176 168 H24Z" fill="{LB}"/>'
S['m_dia2']=f'<path d="M100 14 L176 100 L100 186 L24 100Z" fill="{IV}"/>'
S['m_bar']=f'<rect x="20" y="70" width="160" height="60" rx="30" fill="{LB}"/>'
