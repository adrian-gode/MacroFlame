"""Erzeugt die Grafiken für den Play-Store-Eintrag aus dem App-Icon.

Aufruf (im Ordner assets/store): python build_store_graphics.py
Benötigt Pillow und ../icon/icon.png (siehe assets/icon/README.md).
"""

from PIL import Image, ImageDraw, ImageFont

BG = (0xFF, 0xF3, 0xE8)
RED = (0xE5, 0x39, 0x35)
DARK = (0x3A, 0x2A, 0x26)
MUTED = (0x7A, 0x5E, 0x56)

W, H = 1024, 500
MARGIN = 60  # Google blendet am Rand manchmal Elemente ein.

icon = Image.open('../icon/icon.png').convert('RGB')

# App-Symbol für den Store: 512 × 512, ohne Transparenz.
icon.resize((512, 512), Image.LANCZOS).save('icon-512.png', optimize=True)


def font(names, size):
    for name in names:
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


# Feature-Grafik: 1024 × 500, ohne Transparenz.
feature = Image.new('RGB', (W, H), BG)
draw = ImageDraw.Draw(feature)

flame_size = 340
feature.paste(
    icon.resize((flame_size, flame_size), Image.LANCZOS),
    (MARGIN - 20, (H - flame_size) // 2),
)

x = MARGIN - 20 + flame_size + 10
max_width = W - MARGIN - x
lines = [
    ('MacroFlame', ['segoeuib.ttf', 'arialbd.ttf'], 84, DARK),
    ('Kalorien & Makros tracken', ['segoeui.ttf', 'arial.ttf'], 34, MUTED),
    ('schnell · ohne Werbung · lokal', ['segoeui.ttf', 'arial.ttf'], 34, MUTED),
]

# Schrift verkleinern, bis jede Zeile in die verfügbare Breite passt.
fonts = []
for text, names, size, _ in lines:
    while True:
        f = font(names, size)
        if draw.textlength(text, font=f) <= max_width or size <= 20:
            break
        size -= 2
    fonts.append(f)

gaps = [38, 8]
heights = [
    draw.textbbox((0, 0), text, font=f)[3]
    for (text, *_), f in zip(lines, fonts)
]
total = sum(heights) + sum(gaps)
y = (H - total) // 2
for i, ((text, _, _, color), f) in enumerate(zip(lines, fonts)):
    draw.text((x, y), text, font=f, fill=color)
    y += heights[i]
    if i == 0:
        # Kurzer roter Akzent zwischen Name und Untertitel.
        draw.rounded_rectangle((x + 4, y + 16, x + 94, y + 22), radius=3, fill=RED)
    if i < len(gaps):
        y += gaps[i]

feature.save('feature-graphic.png', optimize=True)
print('icon-512.png und feature-graphic.png erstellt')
