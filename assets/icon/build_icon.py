"""Erzeugt die SVG-Quellen des App-Icons (MacroFlame: Flamme mit Gabel).

Aufruf: python build_icon.py
Danach die SVGs als 1024-px-PNG rendern (siehe README im selben Ordner) und
mit `dart run flutter_launcher_icons` in die App-Icons umwandeln.
"""

RED = '#E53935'
BG = '#FFF3E8'

# Flamme im 100×100-Raster: runder Fuß, nach links geneigte Spitze und eine
# kleine Zunge links oben. Die Kerbe endet oberhalb der Gabel.
FLAME = (
    'M55,3 '
    'C58,18 76,28 79,48 '
    'C82,72 69,95 50,95 '
    'C31,95 20,80 21,63 '
    'C22,51 27,42 33,34 '
    'C33,40 35,44 38,46 '
    'C36,30 44,16 55,3 Z'
)


def fork(color, cx=50.0, top=49.0, bottom=87.0):
    """Gabel als Aussparung: drei Zinken, gerundeter Steg, Stiel."""
    tine_w, gap = 4.2, 3.6
    head_w = 3 * tine_w + 2 * gap
    left = cx - head_w / 2
    tine_h = 14.0
    parts = []
    for i in range(3):
        x = left + i * (tine_w + gap)
        parts.append(
            f'<rect x="{x:.2f}" y="{top}" width="{tine_w}" height="{tine_h + 2}" '
            f'rx="{tine_w / 2}" fill="{color}"/>'
        )
    right = left + head_w
    neck_y = top + tine_h
    handle_w = 5.0
    hl, hr = cx - handle_w / 2, cx + handle_w / 2
    parts.append(
        f'<path d="M{left:.2f},{neck_y} H{right:.2f} V{neck_y + 3} '
        f'C{right:.2f},{neck_y + 8} {hr + 3:.2f},{neck_y + 10.5} {hr:.2f},{neck_y + 11} '
        f'V{bottom - handle_w / 2} A{handle_w / 2},{handle_w / 2} 0 0 1 {hl:.2f},{bottom - handle_w / 2} '
        f'V{neck_y + 11} C{hl - 3:.2f},{neck_y + 10.5} {left:.2f},{neck_y + 8} {left:.2f},{neck_y + 3} Z" '
        f'fill="{color}"/>'
    )
    return '\n    '.join(parts)


def svg(scale, offset, background):
    bg = f'<rect width="100" height="100" fill="{BG}"/>' if background else ''
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 100 100">
  <!-- MacroFlame: rote Flamme mit ausgesparter Gabel. Erzeugt von build_icon.py -->
  {bg}
  <g transform="translate({offset} {offset}) scale({scale})">
    <path d="{FLAME}" fill="{RED}"/>
    {fork(BG)}
  </g>
</svg>
'''


if __name__ == '__main__':
    # Vollständiges Icon (iOS, ältere Android-Versionen, Play Store).
    with open('icon.svg', 'w', encoding='utf-8') as f:
        f.write(svg(0.76, 12, background=True))
    # Adaptiver Vordergrund (Android 8+): Inhalt in der sicheren Zone,
    # transparent außen herum; die Hintergrundfarbe liefert Android.
    with open('icon_foreground.svg', 'w', encoding='utf-8') as f:
        f.write(svg(0.56, 22, background=False))
