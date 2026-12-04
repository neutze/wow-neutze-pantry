# Builds one 512x512 SVG per add-on, all on the shared Pantry frame.
import sys, os
OUT = sys.argv[1]
DEFS = '''
<radialGradient id="bg" cx="50%" cy="38%" r="70%"><stop offset="0" stop-color="#6b3a1c"/><stop offset="0.55" stop-color="#3a1e0e"/><stop offset="1" stop-color="#140904"/></radialGradient>
<linearGradient id="gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff2b0"/><stop offset="0.3" stop-color="#d9a73a"/><stop offset="0.6" stop-color="#8a5a14"/><stop offset="0.85" stop-color="#e8c060"/><stop offset="1" stop-color="#5a3608"/></linearGradient>
<linearGradient id="wood" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8b5a2b"/><stop offset="1" stop-color="#4a2a12"/></linearGradient>
<radialGradient id="crust" cx="45%" cy="30%" r="75%"><stop offset="0" stop-color="#ffd58a"/><stop offset="0.45" stop-color="#d8882f"/><stop offset="1" stop-color="#6e3510"/></radialGradient>
<radialGradient id="red" cx="40%" cy="35%" r="70%"><stop offset="0" stop-color="#ff9a9a"/><stop offset="0.35" stop-color="#e0202a"/><stop offset="1" stop-color="#4a0408"/></radialGradient>
<radialGradient id="green" cx="40%" cy="35%" r="70%"><stop offset="0" stop-color="#c8ffb0"/><stop offset="0.4" stop-color="#3fb52a"/><stop offset="1" stop-color="#0d3a08"/></radialGradient>
<radialGradient id="blue" cx="40%" cy="35%" r="70%"><stop offset="0" stop-color="#bfe6ff"/><stop offset="0.4" stop-color="#2f86d8"/><stop offset="1" stop-color="#0a2448"/></radialGradient>
<radialGradient id="purple" cx="40%" cy="35%" r="70%"><stop offset="0" stop-color="#f0c8ff"/><stop offset="0.4" stop-color="#9a3fd0"/><stop offset="1" stop-color="#2a0a40"/></radialGradient>
<linearGradient id="steel" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f2f6fa"/><stop offset="0.45" stop-color="#9aa8b4"/><stop offset="1" stop-color="#3a4650"/></linearGradient>
<radialGradient id="grey" cx="40%" cy="30%" r="75%"><stop offset="0" stop-color="#d8d2c8"/><stop offset="0.5" stop-color="#8a847a"/><stop offset="1" stop-color="#3a3630"/></radialGradient>
<radialGradient id="cream" cx="40%" cy="30%" r="75%"><stop offset="0" stop-color="#fffaf0"/><stop offset="0.6" stop-color="#efe0c0"/><stop offset="1" stop-color="#b89a68"/></radialGradient>
<radialGradient id="glow" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#ffd76a" stop-opacity="0.55"/><stop offset="1" stop-color="#ffd76a" stop-opacity="0"/></radialGradient>
<radialGradient id="glowhot" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#fff0a0" stop-opacity="0.95"/><stop offset="0.5" stop-color="#ffc83a" stop-opacity="0.5"/><stop offset="1" stop-color="#ffb000" stop-opacity="0"/></radialGradient>
<radialGradient id="vignette" cx="50%" cy="50%" r="72%"><stop offset="0.6" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.75"/></radialGradient>
<filter id="soft" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="6"/></filter>
<clipPath id="inner"><rect x="34" y="34" width="444" height="444" rx="10"/></clipPath>
'''
SPARK = '<path d="M{x} {y} l8 -26 l8 26 l26 8 l-26 8 l-8 26 l-8 -26 l-26 -8 z" fill="#fff3c0" opacity="0.9"/>'
SH = '<ellipse cx="256" cy="372" rx="{rx}" ry="16" fill="#000" opacity="0.45" filter="url(#soft)"/>'
O = 'stroke="#2a1206" stroke-width="7" stroke-linejoin="round"'

E = {}
# Glow: an action button with a golden glow ring around it
E['NeutzeGlow'] = SH.format(rx=150) + '''
<circle cx="256" cy="236" r="160" fill="url(#glowhot)"/>
<g stroke="#fff0a0" stroke-width="12" stroke-linecap="round" opacity="0.9">
<path d="M256 50 V86 M256 386 V422 M70 236 H106 M406 236 H442 M124 104 L150 130 M362 342 L388 368 M388 104 L362 130 M150 342 L124 368"/></g>
<rect x="156" y="136" width="200" height="200" rx="20" fill="url(#gold)" stroke="#2a1206" stroke-width="8"/>
<rect x="178" y="158" width="156" height="156" rx="10" fill="url(#blue)" stroke="#1a0e04" stroke-width="6"/>
<path d="M256 182 l16 46 l48 8 l-48 8 l-16 46 l-16 -46 l-48 -8 l48 -8 z" fill="#fff8d0"/>
'''
# Restock: a crate with a green arrow going in
E['NeutzeRestock'] = SH.format(rx=150) + f'''
<g {O}>
<rect x="128" y="216" width="256" height="156" rx="8" fill="url(#crust)"/>
<path d="M128 262 H384 M128 326 H384" fill="none"/>
<path d="M140 228 L372 360" fill="none" stroke-width="10"/>
</g>
<path d="M256 216 L176 136 H220 V74 H292 V136 H336 Z" fill="url(#green)" {O}/>
<path d="M232 88 V140" stroke="#e8ffd8" stroke-width="8" stroke-linecap="round" opacity="0.6"/>
''' + SPARK.format(x=380, y=130)
# Best Buys: stacked gold coins and a price tag
E['NeutzeBestBuys'] = SH.format(rx=160) + f'''
<g {O} fill="url(#gold)">
<ellipse cx="200" cy="350" rx="80" ry="24"/><rect x="120" y="310" width="160" height="40"/><ellipse cx="200" cy="310" rx="80" ry="24"/>
<rect x="120" y="270" width="160" height="40"/><ellipse cx="200" cy="270" rx="80" ry="24"/>
<rect x="120" y="230" width="160" height="40"/><ellipse cx="200" cy="230" rx="80" ry="24"/>
<ellipse cx="330" cy="350" rx="70" ry="22"/><rect x="260" y="314" width="140" height="36"/><ellipse cx="330" cy="314" rx="70" ry="22"/>
</g>
<path d="M300 92 H396 L428 128 L396 164 H300 Z" fill="url(#green)" {O}/>
<circle cx="320" cy="128" r="10" fill="#2a1206"/>
<path d="M346 112 l10 30 l24 -44" stroke="#f4ffe8" stroke-width="12" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
''' + SPARK.format(x=150, y=130)
# Self Buffs: a shield with a green up arrow
E['NeutzeSelfBuffs'] = SH.format(rx=130) + f'''
<path d="M256 86 L384 130 V230 C384 300 330 346 256 374 C182 346 128 300 128 230 V130 Z" fill="url(#gold)" {O}/>
<path d="M256 112 L360 148 V230 C360 288 316 326 256 350 C196 326 152 288 152 230 V148 Z" fill="#3a1e0e"/>
<path d="M256 140 L330 222 H288 V310 H224 V222 H182 Z" fill="url(#green)" {O}/>
''' + SPARK.format(x=380, y=330)
# Debuffs: an enemy skull with a red down arrow
E['NeutzeDebuffs'] = SH.format(rx=150) + f'''
<path d="M190 110 C120 110 104 170 112 220 C116 250 130 262 146 270 V312 H254 V270 C270 262 284 250 288 220 C296 170 260 110 190 110 Z" fill="url(#cream)" {O}/>
<ellipse cx="164" cy="210" rx="26" ry="30" fill="#2a1206"/><ellipse cx="226" cy="210" rx="26" ry="30" fill="#2a1206"/>
<path d="M195 240 l-12 26 h24 z" fill="#2a1206"/>
<path d="M172 286 V312 M200 286 V312 M228 286 V312" stroke="#2a1206" stroke-width="6"/>
<path d="M352 372 L270 286 H318 V150 H386 V286 H434 Z" fill="url(#red)" {O}/>
<path d="M336 166 V270" stroke="#ffd0d0" stroke-width="8" stroke-linecap="round" opacity="0.55"/>
'''
# Cooldowns: an hourglass with a clock sweep behind it
E['NeutzeCooldowns'] = SH.format(rx=140) + f'''
<circle cx="256" cy="228" r="150" fill="url(#cream)" {O}/>
<path d="M256 228 L256 78 A150 150 0 0 1 398 276 Z" fill="#2f86d8" opacity="0.55"/>
<g {O}><rect x="176" y="96" width="160" height="26" rx="8" fill="url(#gold)"/><rect x="176" y="334" width="160" height="26" rx="8" fill="url(#gold)"/>
<path d="M196 122 H316 C316 180 270 200 270 228 C270 256 316 276 316 334 H196 C196 276 242 256 242 228 C242 200 196 180 196 122 Z" fill="#cfe8f0" fill-opacity="0.85"/></g>
<path d="M214 150 H298 C290 182 260 196 256 222 C252 196 222 182 214 150 Z" fill="#e8b850"/>
<path d="M256 236 V300 M206 326 C220 296 292 296 306 326 Z" stroke="#e8b850" stroke-width="6" fill="#e8b850"/>
'''
# Repair: hammer over an anvil
E['NeutzeRepair'] = SH.format(rx=160) + f'''
<path d="M118 260 H394 C394 290 360 300 330 300 L310 330 H350 V366 H162 V330 H202 L182 300 C142 300 110 290 118 260 Z" fill="url(#steel)" {O}/>
<path d="M118 260 H394" stroke="#ffffff" stroke-width="5" opacity="0.6"/>
<g transform="rotate(-38 256 170)">
<rect x="244" y="130" width="26" height="170" rx="8" fill="url(#crust)" {O}/>
<rect x="190" y="84" width="134" height="58" rx="8" fill="url(#steel)" {O}/>
</g>
<path d="M330 236 l10 -22 M352 248 l22 -12 M300 230 l-4 -24" stroke="#ffe080" stroke-width="7" stroke-linecap="round"/>
''' + SPARK.format(x=380, y=110)
# Junk: a grey sack turning into a gold coin
E['NeutzeJunk'] = SH.format(rx=160) + f'''
<path d="M180 150 C130 190 100 250 110 310 C118 356 160 372 220 372 C280 372 322 356 330 310 C340 250 310 190 260 150 Z" fill="url(#grey)" {O}/>
<path d="M176 150 C190 132 250 132 264 150 L250 120 L270 92 L230 108 L220 84 L208 108 L170 92 L190 120 Z" fill="url(#grey)" {O}/>
<path d="M174 152 H266" stroke="#5a3608" stroke-width="12" stroke-linecap="round"/>
<path d="M170 240 l24 20 M240 290 l22 -12 M190 320 l14 -6" stroke="#4a4640" stroke-width="6" stroke-linecap="round"/>
<circle cx="350" cy="270" r="64" fill="url(#gold)" {O}/>
<circle cx="350" cy="270" r="44" fill="none" stroke="#8a5a14" stroke-width="6"/>
<path d="M310 160 l20 40 M352 150 v44 M392 162 l-18 40" stroke="#fff0a0" stroke-width="8" stroke-linecap="round"/>
'''
# Cursor Fix: a gold pointer inside a green "reset" circular arrow
E['NeutzeCursor'] = SH.format(rx=140) + f'''
<path d="M256 82 A150 150 0 1 1 116 184" fill="none" stroke="#1a0e04" stroke-width="40" stroke-linecap="round"/>
<path d="M256 82 A150 150 0 1 1 116 184" fill="none" stroke="url(#green)" stroke-width="26" stroke-linecap="round"/>
<path d="M86 150 L142 120 L148 196 Z" fill="url(#green)" {O}/>
<path d="M206 136 L206 330 L250 288 L282 356 L316 340 L284 274 L346 270 Z" fill="url(#gold)" {O}/>
<path d="M222 172 V290" stroke="#fff6c8" stroke-width="7" stroke-linecap="round" opacity="0.7"/>
'''
# MobInfo2 Fix: a tooltip with a red health bar under a magnifier
E['NeutzeMobInfo'] = SH.format(rx=160) + f'''
<rect x="92" y="96" width="300" height="200" rx="16" fill="#101826" stroke="url(#gold)" stroke-width="12"/>
<rect x="120" y="128" width="170" height="20" rx="8" fill="#ffd100"/>
<rect x="120" y="170" width="120" height="16" rx="6" fill="#d8d8d8"/>
<rect x="120" y="222" width="244" height="40" rx="10" fill="#2a0a0a" stroke="#000" stroke-width="5"/>
<rect x="124" y="226" width="170" height="32" rx="8" fill="url(#red)"/>
<circle cx="338" cy="300" r="62" fill="#cfe8f0" fill-opacity="0.35" stroke="#1a0e04" stroke-width="30"/>
<circle cx="338" cy="300" r="62" fill="none" stroke="url(#gold)" stroke-width="18"/>
<path d="M384 346 L430 392" stroke="#1a0e04" stroke-width="40" stroke-linecap="round"/>
<path d="M384 346 L430 392" stroke="url(#crust)" stroke-width="26" stroke-linecap="round"/>
<path d="M306 276 A40 40 0 0 1 330 262" stroke="#fff" stroke-width="8" fill="none" stroke-linecap="round" opacity="0.7"/>
'''
# Core: a gold cog with the Pantry flask in its middle (settings hub)
import math
teeth = []
for i in range(10):
    a = i*36
    teeth.append(f'<rect x="232" y="62" width="48" height="64" rx="8" transform="rotate({a} 256 226)"/>')
E['NeutzePantry'] = SH.format(rx=150) + f'''
<g fill="url(#gold)" {O}>{''.join(teeth)}<circle cx="256" cy="226" r="132"/></g>
<circle cx="256" cy="226" r="132" fill="url(#gold)"/>
<circle cx="256" cy="226" r="84" fill="#2a1606" stroke="#1a0e04" stroke-width="6"/>
<rect x="240" y="150" width="32" height="40" rx="6" fill="#9fb3c2" stroke="#1d2a33" stroke-width="5"/>
<rect x="234" y="140" width="44" height="18" rx="6" fill="#7a4a1e" stroke="#2a1606" stroke-width="4"/>
<circle cx="256" cy="240" r="56" fill="url(#red)" stroke="#1d0a0a" stroke-width="5"/>
<path d="M216 228 A48 48 0 0 1 246 192" stroke="#fff" stroke-width="7" fill="none" stroke-linecap="round" opacity="0.55"/>
''' + SPARK.format(x=110, y=120)

def page(body, shelf=True):
    s = ''
    if shelf:
        s = '<rect x="34" y="372" width="444" height="106" fill="url(#wood)"/><rect x="34" y="368" width="444" height="10" fill="#b07a40"/><path d="M34 410 H478 M34 446 H478" stroke="#2e1708" stroke-width="3" opacity="0.6"/>'
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
<defs>{DEFS}</defs>
<rect x="0" y="0" width="512" height="512" rx="22" fill="#1a0e04"/>
<rect x="8" y="8" width="496" height="496" rx="18" fill="url(#gold)"/>
<rect x="26" y="26" width="460" height="460" rx="12" fill="#2a1606"/>
<g clip-path="url(#inner)">
<rect x="34" y="34" width="444" height="444" fill="url(#bg)"/>
{s}
<circle cx="256" cy="250" r="190" fill="url(#glow)"/>
{body}
<rect x="34" y="34" width="444" height="444" fill="url(#vignette)"/>
</g>
<rect x="30" y="30" width="452" height="452" rx="12" fill="none" stroke="#000" stroke-width="6" opacity="0.7"/>
<rect x="12" y="12" width="488" height="488" rx="16" fill="none" stroke="#fff6c8" stroke-width="3" opacity="0.6"/>
</svg>'''

os.makedirs(OUT, exist_ok=True)
for k, v in E.items():
    open(os.path.join(OUT, k + '.svg'), 'w').write(page(v))
print(' '.join(E))
