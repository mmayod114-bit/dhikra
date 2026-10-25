import numpy as np, subprocess, glob, wave
from playwright.sync_api import sync_playwright
vo=glob.glob('/root/.claude/uploads/0a32fc7b-51ff-5fdf-b7f0-3b25caeb2280/bf37750f*.mp3')[0]
subprocess.run(['ffmpeg','-v','error','-y','-i',vo,'-ac','1','-ar','16000','e.wav'])
w=wave.open('e.wav');x=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(float)
f=160;n=len(x)//f;e=20*np.log10(np.sqrt((x[:n*f].reshape(n,f)**2).mean(1))+1);v=e>e.max()-26
ap=[];s=None
for i in range(n):
    if not v[i] and s is None:s=i
    if v[i] and s is not None:
        if i-s>=15 and s>0:ap.append((s/100,i/100))
        s=None
vi=np.where(v)[0];a0,a1=vi[0]/100,vi[-1]/100
tp=[(1.81,2.12),(8.24,8.51),(11.45,11.75),(13.68,14.65)]
anch=[(0,a0)];off=a0
for t0,t1 in tp:
    c=[p for p in ap if abs(p[0]-(t0+off))<0.5 and p[0]>anch[-1][1]]
    if c:
        p=min(c,key=lambda p:abs(p[0]-(t0+off)));anch+=[(t0,p[0]),(t1,p[1])];off=p[0]-t0
anch.append((15.58,a1));anch=sorted(set(anch));tx,ax=zip(*anch);print([(round(a,2),round(b,2)) for a,b in anch]);print(len(anch),'anchors',a0,a1,ap)
def m(t):
    T=[0,5.51,5.74,8.68,8.89,10.05,10.51,16.03,16.35,18.52,18.73,19.22,22.5,22.62,25.54,26.54,27.53]
    A=[0.08,5.5,5.58,7.81,7.95,9.04,9.98,15.77,15.91,18.05,18.40,18.70,22.04,22.10,24.02,25.17,26.68]
    return float(np.interp(t,T,A))
ic={
'cig':'<rect x="20" y="118" width="120" height="26" rx="4" fill="#fff"/><rect x="140" y="118" width="40" height="26" rx="4" fill="#ff9a3c"/><path d="M60 110 C40 80 80 70 60 40 M100 110 C80 80 120 70 100 40 M140 110 C120 80 160 70 140 40" stroke="#cfe3ff" stroke-width="6" fill="none" stroke-linecap="round"/>',
'lungs':'<path d="M100 40 V90" stroke="#fff" stroke-width="8"/><path d="M96 90 C60 70 30 110 38 160 C44 180 80 170 96 150Z M104 90 C140 70 170 110 162 160 C156 180 120 170 104 150Z" fill="#ff7a7a" stroke="#fff" stroke-width="5"/>',
'coins':'<circle cx="70" cy="120" r="40" fill="#FFD21F"/><circle cx="125" cy="95" r="40" fill="#FFB800"/><circle cx="125" cy="95" r="26" fill="none" stroke="#fff" stroke-width="5"/><path d="M30 30 L170 170" stroke="#ff4d4d" stroke-width="12" stroke-linecap="round"/>',
'coinsok':'<circle cx="70" cy="125" r="40" fill="#FFD21F"/><circle cx="125" cy="95" r="40" fill="#FFB800"/><circle cx="125" cy="95" r="26" fill="none" stroke="#fff" stroke-width="5"/><circle cx="70" cy="125" r="26" fill="none" stroke="#fff" stroke-width="5"/>',
'smell':'<path d="M30 60 q20 -20 40 0 t40 0 t40 0 M30 100 q20 -20 40 0 t40 0 t40 0 M30 140 q20 -20 40 0 t40 0 t40 0" stroke="#d9ffb0" stroke-width="9" fill="none" stroke-linecap="round"/>',
'warn':'<path d="M100 25 L180 165 H20Z" fill="#FFD21F" stroke="#fff" stroke-width="6" stroke-linejoin="round"/><rect x="92" y="75" width="16" height="50" rx="6" fill="#0b2a6b"/><circle cx="100" cy="143" r="9" fill="#0b2a6b"/>',
'child':'<circle cx="100" cy="55" r="28" fill="#f2d7b0"/><path d="M62 175 L72 92 Q100 78 128 92 L138 175Z" fill="#e8d8b8"/>',
'q':'<text x="100" y="160" font-size="170" text-anchor="middle" fill="#FFD21F" font-family="FreeSerif" font-weight="bold">؟</text>',
'hands':'<path d="M30 80 C30 150 70 175 100 175 C130 175 170 150 170 80 L150 70 C150 120 130 140 100 140 C70 140 50 120 50 70Z" fill="#fff"/><path d="M100 20 l8 18 l-16 0z M70 35 l6 16 l-14 0z M130 35 l6 16 l-14 0z" fill="#FFD21F"/>',
'hour':'<path d="M50 25 H150 M50 175 H150 M60 25 C60 90 140 90 140 25 M60 175 C60 110 140 110 140 175" stroke="#fff" stroke-width="9" fill="none"/><path d="M80 160 H120 L100 130Z" fill="#FFD21F"/>',
'cloud':'<ellipse cx="85" cy="85" rx="50" ry="35" fill="#9fb3d9"/><ellipse cx="130" cy="95" rx="45" ry="32" fill="#8aa0cc"/><path d="M105 110 L85 150 H105 L90 185 L130 135 H110Z" fill="#FFD21F"/>',
'sun':'<circle cx="100" cy="100" r="38" fill="#FFD21F"/><g stroke="#FFD21F" stroke-width="9" stroke-linecap="round"><path d="M100 20V42M100 158V180M20 100H42M158 100H180M43 43L58 58M142 142L157 157M157 43L142 58M58 142L43 157"/></g>',
'heart':'<path d="M100 170 C20 110 30 40 75 40 C92 40 100 55 100 55 C100 55 108 40 125 40 C170 40 180 110 100 170Z" fill="#ff5c7a" stroke="#fff" stroke-width="5"/>',
'flower':'<g fill="#b9ae98"><circle cx="100" cy="55" r="28"/><circle cx="145" cy="90" r="28"/><circle cx="128" cy="140" r="28"/><circle cx="72" cy="140" r="28"/><circle cx="55" cy="90" r="28"/></g><circle cx="100" cy="100" r="22" fill="#FFD21F"/>',
'shield':'<path d="M100 20 L170 45 V100 C170 140 135 165 100 182 C65 165 30 140 30 100 V45Z" fill="#3fbf7f" stroke="#fff" stroke-width="6"/><path d="M65 100 L92 128 L140 72" stroke="#fff" stroke-width="12" fill="none" stroke-linecap="round" stroke-linejoin="round"/>',
}
ic['ring']='<circle cx="100" cy="110" r="52" fill="none" stroke="#FFD21F" stroke-width="22"/><path d="M80 52 L100 25 L120 52Z" fill="#fff"/>'
ic['ember']='<path d="M100 20 C130 70 160 90 150 135 C142 170 58 170 50 135 C42 100 80 90 100 20Z" fill="#ff8a2a"/><path d="M100 80 C115 105 125 115 120 138 C115 158 85 158 80 138 C76 118 92 112 100 80Z" fill="#FFD21F"/>'
ic['link']='<circle cx="75" cy="100" r="45" fill="none" stroke="#fff" stroke-width="14"/><circle cx="125" cy="100" r="45" fill="none" stroke="#FFD21F" stroke-width="14"/>'
ic['moon']='<path d="M130 30 A75 75 0 1 0 170 135 A60 60 0 1 1 130 30Z" fill="#FFD21F"/><g fill="#fff"><circle cx="60" cy="50" r="5"/><circle cx="165" cy="60" r="4"/><circle cx="30" cy="110" r="3"/></g>'
ic['book']='<path d="M20 50 H95 V160 H20Z M105 50 H180 V160 H105Z" fill="#fff" stroke="#FFD21F" stroke-width="6"/><path d="M35 80 H80 M35 100 H80 M35 120 H80 M120 80 H165 M120 100 H165 M120 120 H165" stroke="#2a63c4" stroke-width="5"/>'
ic['door']='<path d="M45 175 V30 H125 V175Z" fill="#8a5a2b" stroke="#fff" stroke-width="6"/><path d="M125 30 L170 50 V175 L125 175Z" fill="#FFD21F" opacity=".85"/><circle cx="105" cy="105" r="6" fill="#FFD21F"/>'
ic['lone']='<g fill="#8d86b3"><circle cx="28" cy="70" r="14"/><path d="M10 160 L16 90 H40 L46 160Z"/><circle cx="62" cy="70" r="14"/><path d="M44 160 L50 90 H74 L80 160Z"/><circle cx="96" cy="70" r="14"/><path d="M78 160 L84 90 H108 L114 160Z"/></g><circle cx="168" cy="62" r="18" fill="#FFD21F"/><path d="M148 170 L154 86 H182 L188 170Z" fill="#fff"/>'
ic['tv']='<rect x="20" y="40" width="160" height="105" rx="12" fill="#2a1f66" stroke="#fff" stroke-width="7"/><rect x="34" y="54" width="132" height="77" rx="6" fill="#ff7ab8" opacity=".75"/><path d="M70 165 H130" stroke="#fff" stroke-width="8" stroke-linecap="round"/>'
ic['crowd']='<g fill="#9a93b8"><circle cx="30" cy="70" r="15"/><path d="M12 160 L18 92 H42 L48 160Z"/><circle cx="78" cy="55" r="15"/><path d="M60 160 L66 77 H90 L96 160Z"/><circle cx="126" cy="70" r="15"/><path d="M108 160 L114 92 H138 L144 160Z"/><circle cx="172" cy="55" r="15"/><path d="M154 160 L160 77 H184 L190 160Z"/></g><path d="M20 30 L180 180 M180 30 L20 180" stroke="#ff5c5c" stroke-width="10" stroke-linecap="round" opacity=".85"/>'
ic['rich']='<circle cx="100" cy="100" r="85" fill="#FFD21F" opacity=".18"/><circle cx="100" cy="58" r="20" fill="#fff"/><path d="M70 172 L78 88 H122 L130 172Z" fill="#fff"/><g fill="#FFD21F"><circle cx="40" cy="150" r="14"/><circle cx="160" cy="150" r="14"/><circle cx="55" cy="45" r="8"/><circle cx="150" cy="40" r="8"/></g>'
ic['beam']='<path d="M100 8 L25 175 H175Z" fill="#FFD21F" opacity=".28"/><path d="M100 8 L60 175 H140Z" fill="#FFD21F" opacity=".35"/><circle cx="100" cy="112" r="17" fill="#fff"/><path d="M78 178 L84 135 H116 L122 178Z" fill="#fff"/>'
ic['lantern']='<path d="M100 10 V35" stroke="#fff" stroke-width="7"/><path d="M68 35 H132 L142 62 H58Z" fill="#8a5a2b"/><rect x="58" y="62" width="84" height="80" rx="14" fill="#FFD21F" opacity=".9"/><path d="M75 62 V142 M100 62 V142 M125 62 V142" stroke="#8a5a2b" stroke-width="5"/><path d="M58 142 H142 L132 165 H68Z" fill="#8a5a2b"/><circle cx="100" cy="100" r="60" fill="#FFD21F" opacity=".18"/>'
ic['gate']='<path d="M40 180 V80 A60 60 0 0 1 160 80 V180Z" fill="#FFD21F" opacity=".9"/><path d="M62 180 V85 A38 38 0 0 1 138 85 V180Z" fill="#fff"/><path d="M100 180 L80 100 L120 100Z" fill="#FFD21F" opacity=".5"/><path d="M10 185 H190" stroke="#fff" stroke-width="8" stroke-linecap="round"/>'
ic['globe']='<circle cx="100" cy="95" r="62" fill="#3a8fd9" stroke="#fff" stroke-width="6"/><path d="M60 70 Q85 50 100 75 Q115 100 90 118 Q70 108 60 70Z M115 60 Q145 70 140 100 Q125 90 115 60Z" fill="#3fbf7f"/><path d="M10 175 Q100 130 190 175" stroke="#FFD21F" stroke-width="9" fill="none" stroke-linecap="round"/><path d="M175 160 L192 176 L170 182Z" fill="#FFD21F"/>'
ic['scale']='<path d="M100 30 V165 M60 170 H140" stroke="#fff" stroke-width="9" stroke-linecap="round"/><path d="M35 62 H165" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/><path d="M35 62 L18 112 H52Z M165 62 L148 112 H182Z" fill="#fff" opacity=".9"/><circle cx="100" cy="30" r="10" fill="#FFD21F"/>'
ic['gift_move']='<g transform="translate(-30 20) scale(.62)"><rect x="50" y="86" width="100" height="78" rx="6" fill="#ff5c7a" stroke="#fff" stroke-width="5"/><rect x="42" y="64" width="116" height="26" rx="6" fill="#ff8aa0" stroke="#fff" stroke-width="5"/><rect x="93" y="64" width="14" height="100" fill="#FFD21F"/><path d="M100 64 C70 20 45 50 100 64 C155 50 130 20 100 64Z" fill="#FFD21F"/></g><path d="M70 40 Q110 5 150 40" stroke="#FFD21F" stroke-width="8" fill="none" stroke-linecap="round"/><path d="M142 26 L158 44 L134 46Z" fill="#FFD21F"/><circle cx="155" cy="70" r="16" fill="#fff"/><path d="M133 175 L140 92 H170 L177 175Z" fill="#fff"/>'
ic['gift_x']='<g opacity=".55" transform="translate(30 20) scale(.7)"><rect x="50" y="86" width="100" height="78" rx="6" fill="#ff5c7a" stroke="#fff" stroke-width="5"/><rect x="42" y="64" width="116" height="26" rx="6" fill="#ff8aa0" stroke="#fff" stroke-width="5"/><rect x="93" y="64" width="14" height="100" fill="#FFD21F"/><path d="M100 64 C70 20 45 50 100 64 C155 50 130 20 100 64Z" fill="#FFD21F"/></g><path d="M20 30 L180 180 M180 30 L20 180" stroke="#ff4d4d" stroke-width="13" stroke-linecap="round"/>'
ic['eye']='<path d="M12 100 Q100 22 188 100 Q100 178 12 100Z" fill="#fff" stroke="#d1243a" stroke-width="7"/><circle cx="100" cy="100" r="36" fill="#d1243a"/><circle cx="100" cy="100" r="16" fill="#1a0510"/><circle cx="88" cy="88" r="7" fill="#fff"/>'
ic['sparkle']='<path d="M100 15 L118 82 L185 100 L118 118 L100 185 L82 118 L15 100 L82 82Z" fill="#FFD21F"/><path d="M160 20 L166 40 L186 46 L166 52 L160 72 L154 52 L134 46 L154 40Z" fill="#fff"/>'
ic['two_gift']='<circle cx="45" cy="70" r="16" fill="#fff"/><path d="M23 175 L30 92 H60 L67 175Z" fill="#fff"/><circle cx="155" cy="70" r="16" fill="#d6c8ff"/><path d="M133 175 L140 92 H170 L177 175Z" fill="#d6c8ff"/><g transform="translate(60 10) scale(.38)"><rect x="50" y="86" width="100" height="78" rx="6" fill="#ff5c7a" stroke="#fff" stroke-width="5"/><rect x="42" y="64" width="116" height="26" rx="6" fill="#ff8aa0" stroke="#fff" stroke-width="5"/><rect x="93" y="64" width="14" height="100" fill="#FFD21F"/><path d="M100 64 C70 20 45 50 100 64 C155 50 130 20 100 64Z" fill="#FFD21F"/></g><path d="M130 30 l5 12 12 5 -12 5 -5 12 -5 -12 -12 -5 12 -5Z" fill="#FFD21F"/>'
ic['gift_ok']='<g transform="translate(-10 10) scale(.9)"><rect x="50" y="86" width="100" height="78" rx="6" fill="#ff5c7a" stroke="#fff" stroke-width="5"/><rect x="42" y="64" width="116" height="26" rx="6" fill="#ff8aa0" stroke="#fff" stroke-width="5"/><rect x="93" y="64" width="14" height="100" fill="#FFD21F"/><path d="M100 64 C70 20 45 50 100 64 C155 50 130 20 100 64Z" fill="#FFD21F"/></g><circle cx="150" cy="60" r="34" fill="#3fbf7f" stroke="#fff" stroke-width="6"/><path d="M134 60 L146 73 L168 46" stroke="#fff" stroke-width="10" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
ic['bubble']='<path d="M30 40 H170 Q185 40 185 55 V115 Q185 130 170 130 H100 L60 170 V130 H30 Q15 130 15 115 V55 Q15 40 30 40Z" fill="#fff"/><path d="M100 112 C60 85 70 55 90 55 C97 55 100 62 100 62 C100 62 103 55 110 55 C130 55 140 85 100 112Z" fill="#ff5c7a"/>'
ic['gift']='<rect x="50" y="86" width="100" height="78" rx="6" fill="#ff5c7a" stroke="#fff" stroke-width="5"/><rect x="42" y="64" width="116" height="26" rx="6" fill="#ff8aa0" stroke="#fff" stroke-width="5"/><rect x="93" y="64" width="14" height="100" fill="#FFD21F"/><path d="M100 64 C70 20 45 50 100 64 C155 50 130 20 100 64Z" fill="#FFD21F"/>'
ic['heartbeat']='<path d="M100 170 C20 110 30 40 75 40 C92 40 100 55 100 55 C100 55 108 40 125 40 C170 40 180 110 100 170Z" fill="#ff5c7a" stroke="#fff" stroke-width="5"/><path d="M10 105 H70 L85 70 L110 140 L125 105 H190" stroke="#fff" stroke-width="8" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
ic['heart_dark']='<path d="M100 170 C20 110 30 40 75 40 C92 40 100 55 100 55 C100 55 108 40 125 40 C170 40 180 110 100 170Z" fill="#5b4a55" stroke="#9a8a96" stroke-width="5"/><path d="M105 52 L88 95 L112 105 L92 150" stroke="#1a0b12" stroke-width="7" fill="none" stroke-linejoin="round"/>'
ic['body_heart']='<circle cx="100" cy="42" r="24" fill="#fff"/><path d="M55 178 L65 78 H135 L145 178Z" fill="#fff"/><path d="M100 150 C70 128 76 104 90 104 C96 104 100 110 100 110 C100 110 104 104 110 104 C124 104 130 128 100 150Z" fill="#ff5c7a"/><circle cx="100" cy="122" r="55" fill="#ff5c7a" opacity=".15"/>'
ic['microscope']='<path d="M85 20 L125 55 L100 90 L60 55Z" fill="#fff"/><path d="M110 82 C160 90 165 150 105 160" stroke="#FFD21F" stroke-width="12" fill="none" stroke-linecap="round"/><path d="M45 178 H165" stroke="#fff" stroke-width="12" stroke-linecap="round"/><rect x="70" y="120" width="50" height="10" fill="#fff"/>'
ic['book_light']='<path d="M20 90 H95 V170 H20Z M105 90 H180 V170 H105Z" fill="#fff" stroke="#FFD21F" stroke-width="6"/><path d="M100 85 L55 5 H145Z" fill="#FFD21F" opacity=".35"/><path d="M35 115 H80 M35 135 H80 M120 115 H165 M120 135 H165" stroke="#c46a2a" stroke-width="5"/>'
ic['heart_blind']='<path d="M100 170 C20 110 30 40 75 40 C92 40 100 55 100 55 C100 55 108 40 125 40 C170 40 180 110 100 170Z" fill="#ff5c7a" stroke="#fff" stroke-width="5"/><rect x="25" y="78" width="150" height="30" rx="8" fill="#1a0b12" transform="rotate(-8 100 93)"/>'
ic['mudgha']='<circle cx="100" cy="100" r="85" fill="#ffb27a" opacity=".18"/><path d="M100 60 C140 55 160 90 145 125 C130 160 80 165 62 130 C48 100 70 62 100 60Z" fill="#ff5c7a" stroke="#fff" stroke-width="5"/><path d="M100 80 C115 82 124 100 118 118" stroke="#fff" stroke-width="5" fill="none" opacity=".7"/>'
ic['anchor_heart']='<path d="M100 20 V150 M70 55 H130" stroke="#fff" stroke-width="10" stroke-linecap="round"/><path d="M40 120 C45 165 155 165 160 120 M40 120 L28 138 M160 120 L172 138" stroke="#fff" stroke-width="10" fill="none" stroke-linecap="round"/><circle cx="100" cy="20" r="13" fill="none" stroke="#fff" stroke-width="8"/><g transform="translate(70 62) scale(.3)"><path d="M100 170 C20 110 30 40 75 40 C92 40 100 55 100 55 C100 55 108 40 125 40 C170 40 180 110 100 170Z" fill="#ff5c7a"/></g>'

ic['cycle']='<path d="M45 85 A60 60 0 0 1 150 70" stroke="#fff" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M165 40 L160 90 L118 68Z" fill="#fff"/><path d="M155 115 A60 60 0 0 1 50 130" stroke="#FFD21F" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M35 160 L40 110 L82 132Z" fill="#FFD21F"/>'
ic['uturn']='<circle cx="45" cy="55" r="18" fill="#fff"/><path d="M28 175 L34 80 H56 L62 175Z" fill="#fff"/><path d="M105 175 V85 A35 35 0 0 1 175 85 V112" stroke="#FFD21F" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M152 108 L198 108 L175 145Z" fill="#FFD21F"/>'
ic['figure_no']='<circle cx="100" cy="52" r="20" fill="#fff"/><path d="M68 175 L76 78 H124 L132 175Z" fill="#fff"/><circle cx="100" cy="100" r="86" fill="none" stroke="#ff4d4d" stroke-width="12"/><path d="M40 40 L160 160" stroke="#ff4d4d" stroke-width="12" stroke-linecap="round"/>'
ic['thousand']='<circle cx="100" cy="100" r="82" fill="none" stroke="#FFD21F" stroke-width="10"/><text x="100" y="122" font-size="64" text-anchor="middle" fill="#fff" font-family="DejaVu Sans" font-weight="bold">1000</text>'
ic['rain']='<ellipse cx="85" cy="70" rx="52" ry="34" fill="#cfe3ff"/><ellipse cx="128" cy="78" rx="44" ry="30" fill="#b9d3f5"/><g stroke="#FFD21F" stroke-width="9" stroke-linecap="round"><path d="M60 125 L50 160 M95 125 L85 160 M130 125 L120 160 M165 120 L155 155"/></g>'
ic['sprout']='<path d="M100 180 V90" stroke="#fff" stroke-width="10" stroke-linecap="round"/><path d="M100 110 C60 110 40 80 45 50 C85 52 105 75 100 110Z" fill="#3fbf7f"/><path d="M100 90 C140 90 160 60 155 30 C115 32 95 55 100 90Z" fill="#7be0a7"/><path d="M50 180 H150" stroke="#8a5a2b" stroke-width="12" stroke-linecap="round"/>'
ic['road']='<path d="M70 185 L92 25 H108 L130 185Z" fill="#4a4a5a" stroke="#fff" stroke-width="5"/><path d="M100 170 V145 M100 125 V100 M100 80 V55" stroke="#FFD21F" stroke-width="8" stroke-linecap="round"/>'
ic['fog']='<path d="M70 185 L92 25 H108 L130 185Z" fill="#3a4258" stroke="#fff" stroke-width="5"/><path d="M100 170 V145 M100 125 V100" stroke="#FFD21F" stroke-width="8" stroke-linecap="round"/><g fill="#dfe8f5" opacity=".85"><ellipse cx="100" cy="60" rx="70" ry="22"/><ellipse cx="70" cy="95" rx="55" ry="18"/><ellipse cx="135" cy="118" rx="55" ry="18"/></g>'
ic['storm']='<ellipse cx="85" cy="70" rx="52" ry="34" fill="#7f8aa6"/><ellipse cx="130" cy="78" rx="46" ry="30" fill="#6b7692"/><path d="M110 105 L85 150 H108 L92 190 L135 135 H112Z" fill="#FFD21F"/>'
ic['hand_open']='<circle cx="100" cy="95" r="80" fill="#FFD21F" opacity=".18"/><path d="M40 120 C40 95 55 85 70 88 L72 55 C72 45 88 45 88 55 L88 80 L92 40 C92 30 108 30 108 40 L108 80 L116 48 C118 38 134 42 130 52 L124 90 L140 72 C148 64 160 74 152 84 L132 125 C125 150 105 168 80 165 C55 162 40 145 40 120Z" fill="#f4d9b8" stroke="#fff" stroke-width="4"/>'
ic['friend']='<circle cx="62" cy="55" r="19" fill="#fff"/><path d="M40 175 L48 82 H76 L84 175Z" fill="#fff"/><circle cx="138" cy="55" r="19" fill="#FFD21F"/><path d="M116 175 L124 82 H152 L160 175Z" fill="#FFD21F"/><path d="M84 120 L116 120" stroke="#fff" stroke-width="9" stroke-linecap="round"/>'
ic['sunrise']='<path d="M20 140 H180" stroke="#fff" stroke-width="8" stroke-linecap="round"/><path d="M45 140 A55 55 0 0 1 155 140Z" fill="#FFD21F"/><g stroke="#FFD21F" stroke-width="9" stroke-linecap="round"><path d="M100 50 V25 M45 70 L28 53 M155 70 L172 53 M20 110 H4 M180 110 H196"/></g><path d="M40 165 H160" stroke="#c9e88a" stroke-width="7" stroke-linecap="round" opacity=".7"/>'
ic['clipboard']='<rect x="40" y="30" width="120" height="150" rx="12" fill="#fff"/><rect x="72" y="18" width="56" height="26" rx="8" fill="#FFD21F"/><path d="M62 78 H138 M62 105 H138 M62 132 H110" stroke="#4a6a24" stroke-width="8" stroke-linecap="round"/>'
ic['chain_break']='<rect x="12" y="75" width="70" height="50" rx="25" fill="none" stroke="#fff" stroke-width="12"/><rect x="118" y="75" width="70" height="50" rx="25" fill="none" stroke="#FFD21F" stroke-width="12"/><path d="M92 60 L108 85 M92 140 L108 115" stroke="#ff4d4d" stroke-width="9" stroke-linecap="round"/>'
ic['dawn_house']='<path d="M20 160 H180" stroke="#fff" stroke-width="8" stroke-linecap="round"/><path d="M45 160 A55 55 0 0 1 155 160Z" fill="#FFD21F" opacity=".85"/><path d="M60 160 V105 L100 72 L140 105 V160Z" fill="#fff"/><rect x="88" y="120" width="24" height="40" fill="#4a6a24"/>'
ic['two_talk']='<circle cx="45" cy="90" r="17" fill="#fff"/><path d="M25 175 L32 112 H58 L65 175Z" fill="#fff"/><circle cx="155" cy="90" r="17" fill="#FFD21F"/><path d="M135 175 L142 112 H168 L175 175Z" fill="#FFD21F"/><path d="M70 30 H130 Q142 30 142 42 V62 Q142 74 130 74 H108 L92 92 V74 H70 Q58 74 58 62 V42 Q58 30 70 30Z" fill="#fff"/>'
ic['scroll']='<path d="M45 35 H150 Q170 35 170 55 V155 Q170 175 150 175 H60 Q40 175 40 155 V60" fill="#f4e3b8" stroke="#fff" stroke-width="5"/><circle cx="45" cy="45" r="14" fill="#d9c28a"/><path d="M68 80 H148 M68 108 H148 M68 136 H120" stroke="#8a5a2b" stroke-width="7" stroke-linecap="round"/>'
ic['mute_group']='<g fill="#a7b08e"><circle cx="45" cy="70" r="16"/><path d="M25 165 L32 92 H58 L65 165Z"/><circle cx="100" cy="60" r="16"/><path d="M80 165 L87 82 H113 L120 165Z"/><circle cx="155" cy="70" r="16"/><path d="M135 165 L142 92 H168 L175 165Z"/></g><path d="M85 30 H115" stroke="#fff" stroke-width="7" stroke-linecap="round"/>'
ic['door_closed']='<path d="M50 180 V35 H150 V180Z" fill="#6b4a2a" stroke="#fff" stroke-width="6"/><circle cx="130" cy="110" r="7" fill="#FFD21F"/><path d="M68 55 H132 V100 H68Z M68 112 H132 V160 H68Z" fill="none" stroke="#c9a06a" stroke-width="4"/>'
ic['lead']='<g fill="#fff" opacity=".6"><circle cx="40" cy="95" r="10"/><path d="M28 150 L33 108 H47 L52 150Z"/><circle cx="160" cy="95" r="10"/><path d="M148 150 L153 108 H167 L172 150Z"/><circle cx="70" cy="75" r="11"/><path d="M57 135 L62 88 H78 L83 135Z"/><circle cx="130" cy="75" r="11"/><path d="M117 135 L122 88 H138 L143 135Z"/></g><circle cx="100" cy="85" r="22" fill="#FFD21F"/><path d="M72 190 L80 112 H120 L128 190Z" fill="#FFD21F"/>'
ic['woman_guide']='<g transform="translate(55 18) scale(0.85)"><path d="M-22 30 C-22 -2 22 -2 22 30 C22 46 30 58 38 76 L-38 76 C-30 58 -22 46 -22 30Z" fill="#fff"/><path d="M-36 160 L-30 72 H30 L36 160Z" fill="#e0d4ff"/></g><path d="M105 100 H150" stroke="#FFD21F" stroke-width="12" stroke-linecap="round"/><path d="M146 80 L178 100 L146 120Z" fill="#FFD21F"/><g transform="translate(165 110) scale(0.34)"><path d="M-22 30 C-22 -2 22 -2 22 30 C22 46 30 58 38 76 L-38 76 C-30 58 -22 46 -22 30Z" fill="#d9d2c3"/><path d="M-36 160 L-30 72 H30 L36 160Z" fill="#b9ae98"/></g>'
ic['hijab_full']='<g transform="translate(95 10) scale(1.05)"><path d="M-22 30 C-22 -2 22 -2 22 30 C22 46 30 58 38 76 L-38 76 C-30 58 -22 46 -22 30Z" fill="#fff"/><path d="M-36 160 L-30 72 H30 L36 160Z" fill="#e6d9ff"/></g><circle cx="160" cy="55" r="28" fill="#3fbf7f" stroke="#fff" stroke-width="5"/><path d="M147 55 L157 66 L175 43" stroke="#fff" stroke-width="8" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
ic['girls_wear']='<g transform="translate(45 70) scale(0.5)"><path d="M-22 30 C-22 -2 22 -2 22 30 C22 46 30 58 38 76 L-38 76 C-30 58 -22 46 -22 30Z" fill="#d9d2c3"/><path d="M-36 160 L-30 72 H30 L36 160Z" fill="#b9ae98"/></g><g transform="translate(100 55) scale(0.6)"><path d="M-22 30 C-22 -2 22 -2 22 30 C22 46 30 58 38 76 L-38 76 C-30 58 -22 46 -22 30Z" fill="#d9d2c3"/><path d="M-36 160 L-30 72 H30 L36 160Z" fill="#b9ae98"/></g><g transform="translate(155 70) scale(0.5)"><path d="M-22 30 C-22 -2 22 -2 22 30 C22 46 30 58 38 76 L-38 76 C-30 58 -22 46 -22 30Z" fill="#d9d2c3"/><path d="M-36 160 L-30 72 H30 L36 160Z" fill="#b9ae98"/></g><path transform="translate(45 45) scale(0.6)" d="M0 22 C-40 -8 -34 -42 -12 -42 C-4 -42 0 -34 0 -34 C0 -34 4 -42 12 -42 C34 -42 40 -8 0 22Z" fill="#ff5c7a"/><path transform="translate(100 22) scale(0.7)" d="M0 22 C-40 -8 -34 -42 -12 -42 C-4 -42 0 -34 0 -34 C0 -34 4 -42 12 -42 C34 -42 40 -8 0 22Z" fill="#ff5c7a"/><path transform="translate(155 45) scale(0.6)" d="M0 22 C-40 -8 -34 -42 -12 -42 C-4 -42 0 -34 0 -34 C0 -34 4 -42 12 -42 C34 -42 40 -8 0 22Z" fill="#ff5c7a"/>'
ic['kids_watch']='<g transform="translate(45 95) scale(1.1)" fill="#ffd9a0"><circle cx="0" cy="0" r="14"/><path d="M-16 60 L-11 20 H11 L16 60Z"/></g><g transform="translate(100 80) scale(1.2)" fill="#ffc27a"><circle cx="0" cy="0" r="14"/><path d="M-16 60 L-11 20 H11 L16 60Z"/></g><g transform="translate(155 95) scale(1.1)" fill="#ffd9a0"><circle cx="0" cy="0" r="14"/><path d="M-16 60 L-11 20 H11 L16 60Z"/></g><path d="M100 8 L128 55 H72Z" transform="translate(0 -2)" fill="#FFD21F" stroke="#fff" stroke-width="4" stroke-linejoin="round"/><rect x="97" y="26" width="6" height="16" rx="3" fill="#2a1410"/><circle cx="100" cy="48" r="3.5" fill="#2a1410"/>'
ic['smoke_man']='<circle cx="55" cy="55" r="22" fill="#fff"/><path d="M25 190 L33 85 H77 L85 190Z" fill="#fff"/><path d="M80 118 L128 108" stroke="#fff" stroke-width="12" stroke-linecap="round"/><rect x="118" y="98" width="46" height="12" rx="3" transform="rotate(-10 118 104)" fill="#f1ece6"/><rect x="156" y="91" width="14" height="12" rx="3" transform="rotate(-10 156 97)" fill="#ff9a3c"/><path d="M172 86 C150 60 190 50 170 20 M186 90 C166 66 200 50 188 28" stroke="#cfe3ff" stroke-width="6" fill="none" stroke-linecap="round" opacity=".85"/><g transform="translate(130 150) scale(0.75)" fill="#ffc27a"><circle cx="0" cy="0" r="14"/><path d="M-16 60 L-11 20 H11 L16 60Z"/></g><g transform="translate(170 155) scale(0.65)" fill="#ffd9a0"><circle cx="0" cy="0" r="14"/><path d="M-16 60 L-11 20 H11 L16 60Z"/></g>'
ic['watch']='<circle cx="100" cy="108" r="16" fill="#FFD21F"/><path d="M80 175 L86 132 H114 L120 175Z" fill="#FFD21F"/><g fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".85"><path d="M55 108 A45 45 0 0 1 100 63 M145 108 A45 45 0 0 0 100 63" opacity=".0"/><circle cx="100" cy="108" r="52" stroke-dasharray="60 20"/><circle cx="100" cy="108" r="78" stroke-dasharray="90 30" opacity=".55"/></g>'
ic['footprints']='<g transform="translate(70 170) rotate(-12) scale(0.9)" fill="#fff"><ellipse cx="0" cy="-8" rx="12" ry="20"/><ellipse cx="0" cy="22" rx="9" ry="9"/></g><g transform="translate(115 128) rotate(10) scale(0.9)" fill="#fff"><ellipse cx="0" cy="-8" rx="12" ry="20"/><ellipse cx="0" cy="22" rx="9" ry="9"/></g><g transform="translate(75 86) rotate(-12) scale(0.9)" fill="#fff"><ellipse cx="0" cy="-8" rx="12" ry="20"/><ellipse cx="0" cy="22" rx="9" ry="9"/></g><g transform="translate(118 44) rotate(10) scale(0.9)" fill="#FFD21F"><ellipse cx="0" cy="-8" rx="12" ry="20"/><ellipse cx="0" cy="22" rx="9" ry="9"/></g>'
ic['story']='<rect x="58" y="14" width="84" height="172" rx="16" fill="none" stroke="#fff" stroke-width="7"/><circle cx="100" cy="78" r="30" fill="none" stroke="#FFD21F" stroke-width="9"/><circle cx="100" cy="78" r="19" fill="#8a3a56"/><path d="M74 150 H126" stroke="#FFD21F" stroke-width="8" stroke-linecap="round"/><path d="M74 150 H98" stroke="#fff" stroke-width="8" stroke-linecap="round"/>'
ic['timer']='<circle cx="100" cy="105" r="72" fill="none" stroke="#fff" stroke-width="9"/><path d="M100 105 V62 M100 105 L130 122" stroke="#FFD21F" stroke-width="10" stroke-linecap="round"/><path d="M80 18 H120" stroke="#fff" stroke-width="10" stroke-linecap="round"/><path d="M28 105 A72 72 0 0 1 100 33" stroke="#ff7a7a" stroke-width="9" fill="none" stroke-linecap="round"/>'
ic['eraser']='<g transform="rotate(-25 105 95)"><rect x="40" y="65" width="130" height="62" rx="12" fill="#f4b6c2"/><rect x="40" y="65" width="50" height="62" rx="12" fill="#fff"/></g><path d="M35 165 H165" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".5" stroke-dasharray="14 14"/>'
ic['no']='<circle cx="100" cy="100" r="76" fill="none" stroke="#ff4d4d" stroke-width="16"/><path d="M46 154 L154 46" stroke="#ff4d4d" stroke-width="16" stroke-linecap="round"/>'
ic['ripple']='<g fill="none" stroke="#FFD21F"><circle cx="100" cy="100" r="30" stroke-width="9"/><circle cx="100" cy="100" r="55" stroke-width="8" opacity=".75"/><circle cx="100" cy="100" r="80" stroke-width="7" opacity=".5"/><circle cx="100" cy="100" r="96" stroke-width="5" opacity=".3"/></g><circle cx="100" cy="100" r="12" fill="#fff"/>'
ic['ledger']='<path d="M45 30 H145 Q165 30 165 50 V170 H65 Q45 170 45 150Z" fill="#f4e3b8"/><path d="M68 70 H142 M68 95 H142 M68 120 H112" stroke="#8a5a2b" stroke-width="7" stroke-linecap="round"/><path d="M150 100 L178 128 L120 170 L112 150Z" fill="#FFD21F"/>'
ic['book_rays']='<path d="M20 100 H95 V170 H20Z M105 100 H180 V170 H105Z" fill="#fff"/><path d="M34 122 H80 M34 142 H80 M120 122 H166 M120 142 H166" stroke="#8a3a56" stroke-width="5"/><g stroke="#FFD21F" stroke-width="9" stroke-linecap="round"><path d="M100 78 V30 M70 84 L48 44 M130 84 L152 44 M45 96 L15 74 M155 96 L185 74"/></g>'
ic['sprout_moon']='<path d="M140 18 A52 52 0 1 0 168 100 A42 42 0 1 1 140 18Z" fill="#FFD21F" transform="translate(-10 -4) scale(.8)"/><path d="M100 185 V120" stroke="#fff" stroke-width="9" stroke-linecap="round"/><path d="M100 140 C62 140 45 112 50 86 C86 88 104 110 100 140Z" fill="#3fbf7f"/><path d="M100 125 C135 125 152 98 148 72 C112 74 96 98 100 125Z" fill="#7be0a7"/><path d="M55 188 H145" stroke="#8a5a2b" stroke-width="10" stroke-linecap="round"/>'
ic['pen_steps']='<g transform="translate(60 160) rotate(-10) scale(0.8)" fill="#fff"><ellipse cx="0" cy="-8" rx="12" ry="20"/><ellipse cx="0" cy="22" rx="9" ry="9"/></g><g transform="translate(105 120) rotate(10) scale(0.8)" fill="#fff"><ellipse cx="0" cy="-8" rx="12" ry="20"/><ellipse cx="0" cy="22" rx="9" ry="9"/></g><g transform="translate(70 78) rotate(-10) scale(0.8)" fill="#fff"><ellipse cx="0" cy="-8" rx="12" ry="20"/><ellipse cx="0" cy="22" rx="9" ry="9"/></g><path d="M160 20 L186 46 L108 124 L80 130 L86 102Z" fill="#FFD21F"/>'
ic['tv2']='<rect x="18" y="38" width="164" height="112" rx="14" fill="#2a1030" stroke="#fff" stroke-width="7"/><path d="M85 70 L130 94 L85 118Z" fill="#FFD21F"/><path d="M65 172 H135" stroke="#fff" stroke-width="9" stroke-linecap="round"/>'
ic['phones']='<path d="M38 128 V100 A62 62 0 0 1 162 100 V128" fill="none" stroke="#fff" stroke-width="13" stroke-linecap="round"/><rect x="24" y="118" width="32" height="58" rx="12" fill="#FFD21F"/><rect x="144" y="118" width="32" height="58" rx="12" fill="#FFD21F"/>'
ic['burden']='<circle cx="80" cy="108" r="17" fill="#fff"/><path d="M55 190 L62 128 H98 L105 190Z" fill="#fff"/><path d="M55 60 Q100 22 150 48 Q178 88 140 104 Q100 112 62 98Z" fill="#9a93b8" stroke="#fff" stroke-width="4"/>'
ic['man_alert']='<circle cx="68" cy="58" r="22" fill="#fff"/><path d="M36 190 L46 95 H90 L100 190Z" fill="#fff"/><path d="M148 30 L184 98 H112Z" fill="#FFD21F" stroke="#fff" stroke-width="4" stroke-linejoin="round"/><rect x="144" y="52" width="8" height="24" rx="4" fill="#3a0f1f"/><circle cx="148" cy="86" r="4.5" fill="#3a0f1f"/>'
ic['stones']='<ellipse cx="100" cy="150" rx="72" ry="30" fill="#7d7792" stroke="#fff" stroke-width="4"/><ellipse cx="100" cy="108" rx="54" ry="26" fill="#9a93b8" stroke="#fff" stroke-width="4"/><ellipse cx="100" cy="70" rx="36" ry="22" fill="#b6b0cf" stroke="#fff" stroke-width="4"/>'
ic['frame_lines']='<rect x="25" y="25" width="150" height="150" rx="16" fill="none" stroke="#FFD21F" stroke-width="9"/><rect x="42" y="42" width="116" height="116" rx="8" fill="none" stroke="#fff" stroke-width="3"/><path d="M60 70 q10 -12 20 0 t20 0 t20 0 M60 100 q10 -12 20 0 t20 0 t20 0 M60 130 q10 -12 20 0 t20 0" stroke="#fff" stroke-width="6" fill="none" stroke-linecap="round"/>'
ic['fork_path']='<path d="M100 192 V125 M100 125 L50 60 M100 125 L150 60" stroke="#fff" stroke-width="15" fill="none" stroke-linecap="round"/><circle cx="150" cy="38" r="22" fill="#FFD21F"/><circle cx="48" cy="40" r="22" fill="#5b4a66"/><path d="M38 30 L58 50 M58 30 L38 50" stroke="#ff7a7a" stroke-width="6" stroke-linecap="round"/>'
ic['followers']='<circle cx="40" cy="70" r="13" fill="#FFD21F"/><path d="M26 140 L31 90 H49 L54 140Z" fill="#FFD21F"/><g fill="#fff" opacity=".8"><circle cx="85" cy="80" r="11"/><path d="M73 140 L77 98 H93 L97 140Z"/><circle cx="125" cy="88" r="10"/><path d="M115 140 L118 104 H132 L135 140Z"/><circle cx="160" cy="95" r="9"/><path d="M152 140 L154 110 H166 L168 140Z"/></g><path d="M20 168 H180" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/><path d="M168 154 L190 168 L168 182Z" fill="#FFD21F"/>'
ic['balance']='<path d="M100 40 V165 M60 170 H140" stroke="#fff" stroke-width="9" stroke-linecap="round"/><path d="M30 70 H170" stroke="#FFD21F" stroke-width="9" stroke-linecap="round"/><path d="M30 70 L16 120 H44Z M170 70 L156 120 H184Z" fill="#fff" opacity=".9"/><circle cx="30" cy="105" r="9" fill="#9a93b8"/><circle cx="170" cy="105" r="9" fill="#9a93b8"/>'
ic['bubbles']='<path d="M20 30 H125 Q140 30 140 45 V95 Q140 110 125 110 H70 L40 140 V110 H35 Q20 110 20 95Z" fill="#fff"/><path d="M80 80 H165 Q180 80 180 95 V140 Q180 155 165 155 H160 V180 L128 155 H95 Q80 155 80 140Z" fill="#FFD21F"/>'
ic['share_nodes']='<path d="M50 100 L150 50 M50 100 L150 150" stroke="#fff" stroke-width="9"/><circle cx="50" cy="100" r="26" fill="#FFD21F"/><circle cx="150" cy="50" r="24" fill="#fff"/><circle cx="150" cy="150" r="24" fill="#fff"/>'
ic['big_q']='<circle cx="100" cy="100" r="82" fill="none" stroke="#FFD21F" stroke-width="10"/><text x="100" y="140" font-size="120" text-anchor="middle" fill="#fff" font-family="FreeSerif" font-weight="bold">؟</text>'
ic['wash']='<path d="M100 20 C130 70 160 100 160 135 C160 170 130 185 100 185 C70 185 40 170 40 135 C40 100 70 70 100 20Z" fill="#7fc4ff" stroke="#fff" stroke-width="6"/><path d="M72 128 L95 150 L132 106" stroke="#fff" stroke-width="13" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
ic['speaker_off']='<path d="M30 78 H62 L100 46 V154 L62 122 H30Z" fill="#fff"/><path d="M128 70 Q152 100 128 130" stroke="#fff" stroke-width="9" fill="none" stroke-linecap="round" opacity=".5"/><path d="M30 170 L172 30" stroke="#ff4d4d" stroke-width="14" stroke-linecap="round"/>'
ic['book_arrows']='<path d="M20 90 H95 V170 H20Z M105 90 H180 V170 H105Z" fill="#fff"/><path d="M34 112 H80 M34 132 H80 M120 112 H166 M120 132 H166" stroke="#8a3a56" stroke-width="5"/><g stroke="#FFD21F" stroke-width="10" stroke-linecap="round"><path d="M70 70 L30 30 M130 70 L170 30"/></g><path d="M18 50 L18 20 L48 20Z M182 50 L182 20 L152 20Z" fill="#FFD21F"/>'
ic['crescent_dawn']='<circle cx="100" cy="120" r="70" fill="#FFD21F" opacity=".15"/><path d="M118 20 A56 56 0 1 0 150 110 A44 44 0 1 1 118 20Z" fill="#FFD21F" transform="translate(-8 0)"/><path d="M15 165 H185" stroke="#fff" stroke-width="8" stroke-linecap="round"/><path d="M45 185 H155" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity=".5"/>'
ic['path_light']='<path d="M70 190 L92 62 H108 L130 190Z" fill="#4a3a58" stroke="#fff" stroke-width="5"/><path d="M100 175 V150 M100 130 V108 M100 90 V76" stroke="#FFD21F" stroke-width="7" stroke-linecap="round"/><circle cx="100" cy="38" r="26" fill="#FFD21F"/><circle cx="100" cy="38" r="44" fill="#FFD21F" opacity=".2"/>'
ic['heart_glow']='<circle cx="100" cy="105" r="86" fill="#FFD21F" opacity=".16"/><path d="M100 172 C20 112 30 42 75 42 C92 42 100 57 100 57 C100 57 108 42 125 42 C170 42 180 112 100 172Z" fill="#ff5c7a" stroke="#fff" stroke-width="5"/><g stroke="#FFD21F" stroke-width="7" stroke-linecap="round"><path d="M100 20 V8 M38 38 L28 28 M162 38 L172 28"/></g>'
ic['parents']='<circle cx="55" cy="62" r="20" fill="#fff"/><path d="M28 185 L36 92 H74 L82 185Z" fill="#fff"/><g transform="translate(135 22) scale(0.95)"><path d="M-22 30 C-22 -2 22 -2 22 30 C22 46 30 58 38 76 L-38 76 C-30 58 -22 46 -22 30Z" fill="#e9dcff"/><path d="M-36 160 L-30 72 H30 L36 160Z" fill="#cdbcf0"/></g><path d="M92 10 H108 M92 60 H108 M95 10 C95 30 105 30 105 35 C105 40 95 40 95 60 M105 10 C105 30 95 30 95 35 C95 40 105 40 105 60" stroke="#FFD21F" stroke-width="5" fill="none" stroke-linecap="round" transform="translate(-4 0)"/>'
ic['cloud_no']='<ellipse cx="85" cy="85" rx="55" ry="36" fill="#7f8aa6"/><ellipse cx="130" cy="95" rx="46" ry="32" fill="#6b7692"/><path d="M60 140 L52 170 M95 140 L87 170 M130 140 L122 170" stroke="#9fb3d9" stroke-width="7" stroke-linecap="round"/><path d="M25 25 L175 175" stroke="#ff4d4d" stroke-width="13" stroke-linecap="round"/>'
ic['clock']='<circle cx="100" cy="100" r="76" fill="none" stroke="#fff" stroke-width="10"/><path d="M100 100 V52 M100 100 L134 118" stroke="#FFD21F" stroke-width="11" stroke-linecap="round"/><circle cx="100" cy="100" r="9" fill="#fff"/><path d="M100 30 V40 M100 160 V170 M30 100 H40 M160 100 H170" stroke="#fff" stroke-width="7" stroke-linecap="round"/>'
ic['house_heart']='<path d="M25 100 L100 35 L175 100Z" fill="#FFD21F"/><rect x="45" y="100" width="110" height="80" fill="#fff"/><path d="M100 160 C65 135 70 112 85 112 C93 112 100 120 100 120 C100 120 107 112 115 112 C130 112 135 135 100 160Z" fill="#ff5c7a"/>'
ic['sun_cloud']='<circle cx="120" cy="70" r="40" fill="#FFD21F"/><g stroke="#FFD21F" stroke-width="8" stroke-linecap="round"><path d="M120 12 V22 M170 40 L163 47 M180 80 H170 M78 40 L85 47"/></g><ellipse cx="80" cy="135" rx="55" ry="34" fill="#dfe8f5"/><ellipse cx="125" cy="145" rx="45" ry="30" fill="#cfdcf0"/>'
ic['cal9']='<rect x="25" y="30" width="150" height="145" rx="16" fill="#fff"/><rect x="25" y="30" width="150" height="40" rx="16" fill="#FFD21F"/><rect x="60" y="14" width="10" height="28" rx="5" fill="#fff"/><rect x="130" y="14" width="10" height="28" rx="5" fill="#fff"/><text x="100" y="150" font-size="92" text-anchor="middle" fill="#1d3a6b" font-family="FreeSerif" font-weight="bold">٩</text>'
ic['baby']='<circle cx="100" cy="55" r="26" fill="#f2d7b0"/><path d="M52 175 C40 110 70 82 100 82 C130 82 160 110 148 175Z" fill="#fff"/><path d="M62 125 H138" stroke="#cfe3ff" stroke-width="6" opacity=".7"/><path d="M100 160 C80 146 84 132 92 132 C97 132 100 137 100 137 C100 137 103 132 108 132 C116 132 120 146 100 160Z" fill="#ff5c7a"/>'
ic['briefcase']='<path d="M70 62 V45 Q70 35 80 35 H120 Q130 35 130 45 V62" fill="none" stroke="#fff" stroke-width="9"/><rect x="25" y="62" width="150" height="105" rx="14" fill="#9a6a3a" stroke="#fff" stroke-width="5"/><path d="M25 108 H175" stroke="#fff" stroke-width="5"/><rect x="88" y="98" width="24" height="22" rx="4" fill="#FFD21F"/>'
ic['house_light']='<path d="M20 100 L100 30 L180 100Z" fill="#7d8fb8"/><rect x="40" y="100" width="120" height="82" fill="#fff"/><rect x="82" y="118" width="36" height="64" fill="#FFD21F"/><circle cx="100" cy="125" r="62" fill="#FFD21F" opacity=".16"/>'
ic['dots']='<circle cx="45" cy="100" r="20" fill="#fff"/><circle cx="100" cy="100" r="20" fill="#FFD21F"/><circle cx="155" cy="100" r="20" fill="#fff" opacity=".6"/>'
ic['broken_heart']='<path d="M100 172 C20 112 30 42 75 42 C92 42 100 57 100 57 L88 90 L110 108 L96 135 L100 172Z" fill="#ff5c7a" stroke="#fff" stroke-width="5" stroke-linejoin="round" transform="translate(-8 0) rotate(-4 90 100)"/><path d="M100 57 C100 57 108 42 125 42 C170 42 180 112 100 172 L96 135 L110 108 L88 90Z" fill="#c43a5a" stroke="#fff" stroke-width="5" stroke-linejoin="round" transform="translate(8 0) rotate(4 110 100)"/>'
ic['phone_photo']='<rect x="55" y="12" width="90" height="176" rx="16" fill="#241a3a" stroke="#fff" stroke-width="7"/><rect x="68" y="34" width="64" height="86" rx="8" fill="#5b4a7a"/><circle cx="100" cy="64" r="14" fill="#9a8fb8"/><path d="M76 118 Q100 80 124 118Z" fill="#9a8fb8"/><circle cx="100" cy="156" r="9" fill="none" stroke="#FFD21F" stroke-width="5"/>'
ic['photos_share']='<rect x="22" y="60" width="86" height="100" rx="8" fill="#5b4a7a" stroke="#fff" stroke-width="5" transform="rotate(-8 65 110)"/><rect x="48" y="48" width="86" height="100" rx="8" fill="#7a68a0" stroke="#fff" stroke-width="5"/><circle cx="91" cy="82" r="12" fill="#c9bfe0"/><path d="M68 140 Q91 104 114 140Z" fill="#c9bfe0"/><path d="M130 100 H185" stroke="#FFD21F" stroke-width="11" stroke-linecap="round"/><path d="M172 80 L196 100 L172 120Z" fill="#FFD21F"/>'
ic['black_book']='<rect x="42" y="20" width="116" height="160" rx="10" fill="#2a1f3a" stroke="#fff" stroke-width="6"/><rect x="42" y="20" width="22" height="160" rx="8" fill="#ff4d4d"/><path d="M82 60 H140 M82 85 H140 M82 110 H120" stroke="#9a8fb8" stroke-width="7" stroke-linecap="round"/>'
ic['spread']='<g fill="none" stroke="#ff7a7a"><circle cx="100" cy="100" r="22" stroke-width="10"/><circle cx="100" cy="100" r="50" stroke-width="8" opacity=".75"/><circle cx="100" cy="100" r="78" stroke-width="6" opacity=".5"/></g><circle cx="100" cy="100" r="10" fill="#fff"/><g fill="#ff7a7a"><circle cx="30" cy="40" r="8"/><circle cx="170" cy="45" r="8"/><circle cx="165" cy="165" r="8"/><circle cx="35" cy="160" r="8"/></g>'
ic['men_cloud']='<ellipse cx="100" cy="40" rx="75" ry="28" fill="#5b4a66"/><ellipse cx="70" cy="48" rx="45" ry="24" fill="#4a3a58"/><g fill="#fff"><circle cx="45" cy="105" r="14"/><path d="M30 185 L35 124 H55 L60 185Z"/><circle cx="100" cy="100" r="15"/><path d="M84 185 L89 120 H111 L116 185Z"/><circle cx="155" cy="105" r="14"/><path d="M140 185 L145 124 H165 L170 185Z"/></g><path d="M60 62 V82 M100 66 V80 M140 62 V82" stroke="#ff7a7a" stroke-width="6" stroke-linecap="round"/>'
ic['quran_crescent']='<path d="M20 120 H95 V185 H20Z M105 120 H180 V185 H105Z" fill="#fff"/><path d="M34 142 H80 M34 160 H80 M120 142 H166 M120 160 H166" stroke="#2a6a5a" stroke-width="5"/><path d="M118 10 A40 40 0 1 0 140 78 A32 32 0 1 1 118 10Z" fill="#FFD21F" transform="translate(-14 4) scale(.9)"/>'
ic['megaphone']='<path d="M30 80 H70 L140 40 V160 L70 120 H30Z" fill="#fff"/><rect x="40" y="120" width="26" height="46" rx="8" fill="#FFD21F"/><g stroke="#ff7a7a" stroke-width="9" stroke-linecap="round"><path d="M158 70 Q176 100 158 130 M172 52 Q202 100 172 148"/></g>'
ic['mosque']='<path d="M30 185 V120 H170 V185Z" fill="#fff"/><path d="M50 120 A50 50 0 0 1 150 120Z" fill="#e4dcf5"/><rect x="95" y="52" width="10" height="14" fill="#FFD21F"/><path d="M96 40 A12 12 0 1 0 108 56 A9 9 0 1 1 96 40Z" fill="#FFD21F"/><rect x="14" y="70" width="18" height="115" fill="#fff"/><rect x="168" y="70" width="18" height="115" fill="#fff"/><path d="M14 70 L23 48 L32 70Z M168 70 L177 48 L186 70Z" fill="#FFD21F"/><path d="M82 185 V150 A18 18 0 0 1 118 150 V185Z" fill="#5b4a7a"/>'
ic['flames']='<path d="M100 14 C128 62 168 86 160 138 C152 178 48 178 40 138 C32 98 76 80 100 14Z" fill="#ff5c2a"/><path d="M100 70 C122 104 138 118 132 146 C126 170 74 170 68 146 C62 120 88 108 100 70Z" fill="#ff9a3c"/><path d="M100 118 C110 134 116 140 112 152 C108 162 92 162 88 152 C84 140 94 134 100 118Z" fill="#FFD21F"/>'
ic['globe_arc']='<circle cx="100" cy="95" r="62" fill="#3a8fd9" stroke="#fff" stroke-width="6"/><path d="M60 70 Q85 50 100 75 Q115 100 90 118 Q70 108 60 70Z M115 60 Q145 70 140 100 Q125 90 115 60Z" fill="#3fbf7f"/><path d="M12 178 H170" stroke="#FFD21F" stroke-width="9" stroke-linecap="round" stroke-dasharray="4 16"/><path d="M168 160 L196 178 L168 196Z" fill="#FFD21F"/>'
ic['phone_veil']='<rect x="55" y="12" width="90" height="176" rx="16" fill="#241a3a" stroke="#fff" stroke-width="7"/><path d="M78 100 C78 66 122 66 122 100 C122 116 130 128 138 146 L62 146 C70 128 78 116 78 100Z" fill="#e4dcf5"/><circle cx="100" cy="170" r="8" fill="none" stroke="#FFD21F" stroke-width="5"/><text x="168" y="60" font-size="64" fill="#FFD21F" font-family="FreeSerif" font-weight="bold" text-anchor="middle">؟</text>'
ic['stop8']='<path d="M70 15 H130 L185 70 V130 L130 185 H70 L15 130 V70Z" fill="#d1243a" stroke="#fff" stroke-width="7" stroke-linejoin="round"/><path d="M55 100 H145" stroke="#fff" stroke-width="18" stroke-linecap="round"/>'
ic['veil_shield']='<path d="M100 14 L172 40 V100 C172 142 138 168 100 186 C62 168 28 142 28 100 V40Z" fill="#3a6a7a" stroke="#fff" stroke-width="6"/><path d="M100 30 C118 60 118 120 100 170 C82 120 82 60 100 30Z" fill="#c9bfe0" opacity=".85"/><path d="M60 70 C80 90 80 130 64 150 M140 70 C120 90 120 130 136 150" stroke="#e4dcf5" stroke-width="6" fill="none" stroke-linecap="round" opacity=".7"/>'
ic['curtain']='<path d="M20 28 H180" stroke="#FFD21F" stroke-width="10" stroke-linecap="round"/><path d="M26 34 C46 80 46 140 24 182 H94 C80 130 80 80 94 34Z" fill="#8a6ab0"/><path d="M174 34 C154 80 154 140 176 182 H106 C120 130 120 80 106 34Z" fill="#7a5aa0"/><path d="M60 40 C66 90 62 140 58 180 M140 40 C134 90 138 140 142 180" stroke="#b79ae0" stroke-width="4" fill="none" opacity=".6"/>'
ic['camera']='<path d="M70 52 L82 32 H118 L130 52Z" fill="#fff"/><rect x="22" y="52" width="156" height="110" rx="18" fill="#fff"/><circle cx="100" cy="108" r="38" fill="#241a3a"/><circle cx="100" cy="108" r="24" fill="#5b4a7a"/><circle cx="92" cy="100" r="7" fill="#c9bfe0"/><circle cx="152" cy="74" r="7" fill="#FFD21F"/>'
ic['grid_x']='<g fill="#5b4a7a" stroke="#fff" stroke-width="4"><rect x="20" y="20" width="76" height="76" rx="8"/><rect x="104" y="20" width="76" height="76" rx="8"/><rect x="20" y="104" width="76" height="76" rx="8"/><rect x="104" y="104" width="76" height="76" rx="8"/></g><path d="M25 175 L175 25" stroke="#ff4d4d" stroke-width="14" stroke-linecap="round"/>'
P=[
(0,1.62,[["لَمَّا تَضَعِي",0],["صُورَةَ مُتَبَرِّجَةٍ",1]],'phone_photo'),
(1.62,3.11,[["أَوْ تَنْشُرِي",0],["صُورًا مُتَبَرِّجَاتٍ",1]],'photos_share!'),
(3.36,5.51,[["أَعْلَمِي أَنَّ فِعْلَكِ",0],["مِنْ كَبَائِرِ الذُّنُوبِ",1]],'black_book'),
(5.74,7.41,[["وَسَبَبٌ فِي",0],["انْتِشَارِ الْفَاحِشَةِ",1]],'spread!'),
(7.41,8.68,[["وَفِتْنَةِ شَبَابِ",0],["الْمُسْلِمِينَ",1]],'men_cloud'),
(8.89,10.05,[["وَاللَّهُ عَزَّ وَجَلَّ",0],["قَالَ:",1]],'quran_crescent'),
(10.51,12.19,[["«إِنَّ الَّذِينَ يُحِبُّونَ",0],["أَنْ تَشِيعَ",1]],'megaphone'),
(12.19,13.62,[["الْفَاحِشَةُ فِي",0],["الَّذِينَ آمَنُوا",1]],'mosque!'),
(13.62,14.65,[["لَهُمْ",0],["عَذَابٌ أَلِيمٌ",1]],'flames'),
(14.65,16.03,[["فِي الدُّنْيَا",0],["وَالْآخِرَةِ»",1]],'globe_arc'),
(16.35,18.52,[["طَيِّبْ عَادِي أَحُطُّ صُورَتِي",0],["وَأَنَا بِالْحِجَابِ؟",1]],'phone_veil'),
(18.73,19.0,[["لَا",1]],'stop8'),
(19.22,20.57,[["الْحِجَابُ",1],["الْغَرَضُ الْأَسَاسِيُّ",0]],'veil_shield'),
(20.57,22.5,[["مِنْهُ هُوَ أَنْ يَحْجُبَكَ",0],["عَنْ أَعْيُنِ النَّاسِ",1]],'curtain'),
(22.62,24.03,[["مَوُ أَنَّكِ تَتَصَوَّرِي",0],["وَتُنْزِلِي",1]],'camera'),
(24.03,25.54,[["هَذِهِ الصُّوَرَ",0],["أَمَامَ الرِّجَالِ",1]],'grid_x!'),
(26.54,27.5,[["وَاللَّهْ الْمُسْتَعَانْ",1]],None),
]
END=[["الْحَيَاءُ مِنَ الْإِيمَانِ",1],["ذِكْرَى",0]]

def _dips():
    from scipy.signal import find_peaks
    ee=20*np.log10(np.convolve(np.sqrt((x[:len(x)//160*160].reshape(-1,160)**2).mean(1)),np.ones(3)/3,'same')+1)
    p,pr=find_peaks(-ee,prominence=6,width=(5,None),rel_height=.5)
    return [(i*.01,wd*.01) for i,wd in zip(p,pr['widths']) if ee[i]<66]
DP_=_dips()
A=[(0,0.08),(4.99,4.94),(5.80,5.78),(8.30,8.34),(8.49,9.10)]
def m0(t):
    if t<=8.49: return float(np.interp(t,[a for a,b in A],[b for a,b in A]))
    return t+0.60+0.0095*(t-8.49)
print([round(m(c[0]),2) for c in P])
def m_old(t):
    v=m0(t)
    if t<=0.01 or t>=40.3 or 38.5<t<38.7: return v
    c=[(abs(d0+w0/2-v),d0+w0/2) for d0,w0 in DP_ if abs(d0+w0/2-v)<0.22]
    return min(c)[1]+0.02 if c else v
def H(l,ik,mode):
    below=bool(ik) and ik.endswith('!'); ik=ik.rstrip('!') if ik else ik
    t="".join(f'<div style="font-size:{(76 if len(l)>1 else (150 if not ik else 96)) if j<2 else 54}px;color:{"#FFD21F" if y else "#fff"};text-shadow:0 0 28px {"#FFB800" if y else "#cfe3ff"},0 0 6px rgba(0,0,0,.4)">{tt}</div>' for j,(tt,y) in enumerate(l))
    vi='visibility:hidden;' if mode=='icon' else ''
    vt='visibility:hidden;' if mode=='text' else ''
    ico=f'<svg viewBox="0 0 200 200" width="420" height="420" style="{vt}filter:drop-shadow(0 0 30px rgba(160,200,255,.7));margin:30px 0">{ic[ik]}</svg>' if ik else ''
    txt=f'<div style="{vi}width:980px;line-height:1.5">{t}</div>'
    return f'<body style="margin:0;width:1080px;height:1920px;background:transparent;display:flex;flex-direction:column;align-items:center;justify-content:center;direction:rtl;font-family:FreeSerif,DejaVu Sans;font-weight:bold;text-align:center">{(txt+ico) if below else (ico+txt)}</body>'
def build(P,t0,t1,END,out):
    cards=[list(c) for c in P]
    tm=[]
    for i,c in enumerate(cards):
        a=max(m(c[0])-t0,0.0) if i else 0.0
        b=(m(cards[i+1][0])-t0) if i+1<len(cards) else (t1-t0)
        if i+1<len(cards) and cards[i+1][0]-c[1]>0.4: b=m(c[1])-t0+0.25
        tm.append((a,b))
    D=t1-t0; T=D+0.5+3.5; tm[-1]=(tm[-1][0],D+0.3); tm.append((D+0.3,T))
    cards.append((0,0,END,None))
    layers=[]  # (png, a, b, kind, idx)
    with sync_playwright() as p:
        b_=p.chromium.launch();pg=b_.new_page(viewport={'width':1080,'height':1920})
        for i,c in enumerate(cards):
            pg.set_content(H(c[2],c[3],'text'));pg.screenshot(path=f'c/t{i}.png',omit_background=True)
            layers.append((f'c/t{i}.png',tm[i][0],tm[i][1],'t',i))
            if c[3]:
                pg.set_content(H(c[2],c[3],'icon'));pg.screenshot(path=f'c/k{i}.png',omit_background=True)
                layers.append((f'c/k{i}.png',tm[i][0],tm[i][1],'k',i))
        b_.close()
    L=len(layers)
    ins=["-loop","1","-framerate","30","-t",str(T),"-i","c/bg13.png"]
    fc=["[0:v]crop=1080:1920:x='108+60*sin(t/3)':y='192+80*sin(t/4)'[bg]"]
    for j,(png,a,bb,kd,i) in enumerate(layers): ins+=["-loop","1","-framerate","30","-t",f"{bb-a:.3f}","-i",png]
    for j,(png,a,bb,kd,i) in enumerate(layers): fc.append(f"[{j+1}:v]format=rgba,fade=t=in:st=0:d=0.18:alpha=1,fade=t=out:st={bb-a-0.1:.3f}:d=0.1:alpha=1,setpts=PTS+{a:.3f}/TB[k{j}]")
    ins+=["-loop","1","-framerate","30","-t",str(T),"-i","c/wm.png","-ss",f"{t0:.3f}","-t",f"{D:.3f}","-i",vo,"-f","lavfi","-t","0.35","-i","anoisesrc=d=0.35:c=pink:a=0.5"]
    last="bg"
    for j,(png,a,bb,kd,i) in enumerate(layers):
        U=f"min(1,max(0,(t-{a:.3f})/0.45))"; E=f"pow(1-{U},3)"
        pre=""
        if kd=='t':
            d=(i+2)%4
            if d==0: xy=f"x='280*{E}':y='0'"
            elif d==1: xy=f"x='0':y='-220*{E}'"
            elif d==2:
                pre=f"scale=w='trunc(iw*(0.72+0.28*(1-{E}))/2)*2':h='trunc(ih*(0.72+0.28*(1-{E}))/2)*2':eval=frame,"
                xy="x='(W-w)/2':y='(H-h)/2'"
            else: xy=f"x='-280*{E}':y='0'"
        else:
            d=(i+1)%3
            if d==0: xy=f"x='0':y='-320*{E}+10*sin(4*t)*{U}'"
            elif d==1: xy=f"x='{(-1 if i%2 else 1)*320}*{E}':y='10*sin(4*t)*{U}'"
            else:
                pre=f"scale=w='trunc(iw*(0.5+0.5*(1-{E}))/2)*2':h='trunc(ih*(0.5+0.5*(1-{E}))/2)*2':eval=frame,"
                xy="x='(W-w)/2':y='(H-h)/2+8*sin(4*t)'"
        if pre: fc[-L+j-0] if False else None
        if pre:
            fc.append(f"[k{j}]{pre.rstrip(',')}[s{j}]");src=f"s{j}"
        else: src=f"k{j}"
        fc.append(f"[{last}][{src}]overlay={xy}:eof_action=pass[o{j}]");last=f"o{j}"
    fc.append(f"[{last}][{L+1}:v]overlay[v]")
    N=len(tm)
    fc.append(f"[{L+2}:a]loudnorm=I=-14:TP=-1.5,apad=whole_dur={T}[va]")
    fc.append(f"[{L+3}:a]highpass=f=500,lowpass=f=3500,afade=t=in:d=0.12,afade=t=out:st=0.15:d=0.2,volume=0.1,asplit={N}"+"".join(f"[ws{i}]" for i in range(N)))
    for i,(a,bb) in enumerate(tm): fc.append(f"[ws{i}]adelay={int(max(a-0.05,0)*1000)}:all=1[wd{i}]")
    fc.append("[va]"+"".join(f"[wd{i}]" for i in range(N))+f"amix=inputs={N+1}:normalize=0,alimiter=limit=0.9[a]")
    r=subprocess.run(["ffmpeg","-v","error","-y"]+ins+["-filter_complex",";".join(fc),"-map","[v]","-map","[a]","-c:v","libx264","-pix_fmt","yuv420p","-crf","20","-preset","fast","-c:a","aac","-b:a","160k","-t",str(T),out],capture_output=True,text=True);print(out,r.stderr[-600:])
build(P,0.0,a1+0.3,END,'hijab.mp4')
