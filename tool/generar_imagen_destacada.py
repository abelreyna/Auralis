"""Genera la imagen destacada de Google Play (1024x500) con la marca Auralis.

Uso (desde la raíz del proyecto):  python tool/generar_imagen_destacada.py

Fondo azul noche con brillo violeta, el ícono, el nombre, el lema y un
teléfono con las tarjetas de vidrio de la app. No usa logos de emisoras, portadas
de canciones ni la marca YouTube: son marcas y obras de terceros.

Requiere Pillow (pip install pillow) y las fuentes Segoe UI de Windows.
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 1024, 500
FONTS = os.path.join(os.environ.get('WINDIR', r'C:\Windows'), 'Fonts')

# Colores de lib/core/theme.dart.
NIGHT = (10, 14, 26)
DEEP = (5, 7, 13)
VIOLET = (27, 16, 51)
PURPLE = (139, 92, 246)
PINK = (236, 72, 153)
LIVE = (229, 36, 59)
GENRES = [
    ('Noticias', (255, 201, 60)),
    ('Cumbia', (255, 138, 61)),
    ('Salsa', (255, 77, 109)),
    ('Rock & Pop', (78, 168, 255)),
    ('Folklore', (185, 140, 255)),
    ('Urbano', (34, 211, 238)),
]


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(size, stops, horizontal=True):
    """Degradado lineal entre varios colores."""
    w, h = size
    img = Image.new('RGB', size)
    px = img.load()
    n = w if horizontal else h
    for i in range(n):
        t = i / max(1, n - 1)
        seg = min(int(t * (len(stops) - 1)), len(stops) - 2)
        local = t * (len(stops) - 1) - seg
        color = lerp(stops[seg], stops[seg + 1], local)
        for j in range(h if horizontal else w):
            if horizontal:
                px[i, j] = color
            else:
                px[j, i] = color
    return img


def glow(base, box, color, radius, alpha=150):
    """Mancha de luz difusa (el brillo de neón)."""
    layer = Image.new('RGBA', base.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse(box, fill=color + (alpha,))
    layer = layer.filter(ImageFilter.GaussianBlur(radius))
    base.alpha_composite(layer)


def rounded(base, box, radius, fill=None, outline=None, width=1):
    layer = Image.new('RGBA', base.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle(
        box, radius, fill=fill, outline=outline, width=width)
    base.alpha_composite(layer)


def neon_card(base, box, color, radius=18):
    """Tarjeta de vidrio con borde de neón del color del género."""
    x0, y0, x1, y1 = box
    halo = Image.new('RGBA', base.size, (0, 0, 0, 0))
    ImageDraw.Draw(halo).rounded_rectangle(
        (x0 - 2, y0 - 2, x1 + 2, y1 + 2), radius + 2, outline=color + (200,), width=6)
    base.alpha_composite(halo.filter(ImageFilter.GaussianBlur(7)))
    rounded(base, box, radius, fill=(255, 255, 255, 18), outline=color + (235,), width=2)


def main():
    # Fondo: violeta arriba a la derecha, azul noche y casi negro.
    bg = gradient((W, H), [NIGHT, NIGHT, VIOLET]).convert('RGBA')
    shade = gradient((W, H), [(0, 0, 0), DEEP], horizontal=False).convert('RGBA')
    shade.putalpha(90)
    bg.alpha_composite(shade)
    glow(bg, (-120, -60, 380, 440), PURPLE, 90, 110)
    glow(bg, (640, -80, 1100, 380), PINK, 110, 90)
    glow(bg, (560, 260, 1000, 640), PURPLE, 100, 90)

    # Ondas de «aura» que salen del teléfono.
    waves = Image.new('RGBA', bg.size, (0, 0, 0, 0))
    wd = ImageDraw.Draw(waves)
    for i, r in enumerate((260, 330, 400, 470)):
        cx, cy = 790, 250
        wd.ellipse((cx - r, cy - r, cx + r, cy + r),
                   outline=(196, 165, 255, 60 - i * 12), width=2)
    bg.alpha_composite(waves)

    # Ícono con brillo.
    icon = Image.open(os.path.join(ROOT, 'play_store', 'icon-512.png')).convert('RGBA')
    size = 128
    icon = icon.resize((size, size), Image.LANCZOS)
    mask = Image.new('L', (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), 30, fill=255)
    icon.putalpha(mask)
    ix, iy = 60, 58
    glow(bg, (ix - 10, iy - 10, ix + size + 10, iy + size + 10), PINK, 26, 120)
    bg.alpha_composite(icon, (ix, iy))

    d = ImageDraw.Draw(bg)
    title = font('segoeuib.ttf', 92)
    d.text((56, 196), 'Auralis', font=title, fill=(255, 255, 255))
    tagline = font('segoeui.ttf', 31)
    d.text((60, 312), 'Radios en vivo y tu música favorita,', font=tagline,
           fill=(236, 232, 252))
    d.text((60, 352), 'en todos tus teléfonos', font=tagline, fill=(236, 232, 252))

    # Chips.
    chip_font = font('seguisb.ttf', 21) if os.path.exists(
        os.path.join(FONTS, 'seguisb.ttf')) else font('segoeuib.ttf', 21)
    x, y = 60, 416
    for label in ('Radios en vivo', 'Música', 'Playlists', 'Tu cuenta'):
        w = d.textlength(label, font=chip_font) + 32
        rounded(bg, (x, y, x + w, y + 42), 21, fill=(255, 255, 255, 26),
                outline=(196, 165, 255, 150), width=2)
        d = ImageDraw.Draw(bg)
        d.text((x + 16, y + 7), label, font=chip_font, fill=(255, 255, 255))
        x += w + 12

    # Teléfono con la pantalla de Inicio (sin logos de terceros).
    px0, py0, px1, py1 = 640, 34, 940, 560
    glow(bg, (px0 - 20, py0 + 40, px1 + 20, py1), (0, 0, 0), 30, 160)
    rounded(bg, (px0, py0, px1, py1), 42, fill=(20, 22, 34, 255),
            outline=(70, 74, 96, 255), width=3)
    screen = (px0 + 12, py0 + 12, px1 - 12, py1)
    rounded(bg, screen, 32, fill=NIGHT + (255,))
    glow(bg, (px0 + 120, py0 - 20, px1 + 40, py0 + 200), VIOLET, 40, 200)
    d = ImageDraw.Draw(bg)

    # Selector «Radios | Música».
    sx0, sy = px0 + 60, py0 + 34
    rounded(bg, (sx0, sy, sx0 + 180, sy + 38), 19, fill=(255, 255, 255, 30),
            outline=(255, 255, 255, 40), width=1)
    rounded(bg, (sx0 + 4, sy + 4, sx0 + 92, sy + 34), 15, fill=(255, 255, 255, 46))
    d = ImageDraw.Draw(bg)
    small = font('segoeuib.ttf', 15)
    d.text((sx0 + 22, sy + 9), 'Radios', font=small, fill=(255, 255, 255))
    d.text((sx0 + 108, sy + 9), 'Música', font=font('segoeui.ttf', 15),
           fill=(180, 176, 200))

    d.text((px0 + 28, py0 + 92), 'Radios en Vivo', font=font('segoeuib.ttf', 22),
           fill=(255, 255, 255))

    # Cuadrícula de tarjetas de vidrio con el brillo de cada género.
    card_w, card_h, gap = 116, 118, 16
    cx0, cy0 = px0 + 28, py0 + 136
    label_font = font('segoeuib.ttf', 15)
    live_font = font('segoeuib.ttf', 11)
    for i, (genre, color) in enumerate(GENRES):
        col, row = i % 2, i // 2
        x0 = cx0 + col * (card_w + gap)
        y0 = cy0 + row * (card_h + gap)
        neon_card(bg, (x0, y0, x0 + card_w, y0 + card_h), color)
        d = ImageDraw.Draw(bg)
        # «● EN VIVO».
        d.ellipse((x0 + 50, y0 + 12, x0 + 57, y0 + 19), fill=LIVE)
        d.text((x0 + 61, y0 + 8), 'EN VIVO', font=live_font, fill=(255, 255, 255))
        # Ondas en lugar del logo.
        lx, ly = x0 + 14, y0 + 30
        rounded(bg, (lx, ly, lx + 46, ly + 46), 12, fill=color + (255,))
        d = ImageDraw.Draw(bg)
        for k, h in enumerate((14, 26, 18, 30, 12)):
            bx = lx + 8 + k * 7
            d.rounded_rectangle((bx, ly + 23 - h // 2, bx + 4, ly + 23 + h // 2), 2,
                                fill=(255, 255, 255))
        d.text((x0 + 14, y0 + 84), genre, font=label_font, fill=(255, 255, 255))

    out = os.path.join(ROOT, 'play_store', 'feature-graphic.png')
    bg.convert('RGB').save(out, optimize=True)
    print('ok', out)


if __name__ == '__main__':
    main()
