import sys, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
"""Builds the online artwork: offline images + a "PESBUL ONLINE" badge.
Usage: python3 make_online_art.py offline online   (needs Pillow + Archivo Black font)"""
SRC, DST = sys.argv[1], sys.argv[2]; os.makedirs(DST, exist_ok=True)
FONT = "/usr/share/fonts/truetype/google-fonts/ofl/archivoblack/ArchivoBlack-Regular.ttf"
GREEN = (57, 255, 120); WHITE = (245, 245, 245)

def spaced(d, xy, text, font, fill, sp):
    x, y = xy
    for ch in text:
        d.text((x, y), ch, font=font, fill=fill, anchor="ls"); x += font.getlength(ch) + sp
def spaced_w(text, font, sp): return sum(font.getlength(c) for c in text) + sp * (len(text) - 1)

def badge(h, top="PESBUL", word="ONLINE"):
    """Dark pill, glowing green border, green dot, 'PESBUL' small + 'ONLINE' big."""
    f = ImageFont.truetype(FONT, int(h * 0.50)); fs = ImageFont.truetype(FONT, int(h * 0.22))
    sp, sps = h * 0.06, h * 0.05
    ww = spaced_w(word, f, sp); tw = spaced_w(top, fs, sps) if top else 0
    dot = h * 0.22; pad = h * 0.38
    w = int(pad + dot + h * 0.22 + max(ww, tw) + pad)
    g = int(h * 0.35)
    img = Image.new("RGBA", (w + 2 * g, h + 2 * g), (0, 0, 0, 0))
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0)); gd = ImageDraw.Draw(glow)
    gd.rounded_rectangle((g, g, g + w, g + h), h // 2, outline=GREEN + (255,), width=max(3, h // 10))
    glow = glow.filter(ImageFilter.GaussianBlur(h * 0.18))
    img.alpha_composite(glow); img.alpha_composite(glow)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((g, g, g + w, g + h), h // 2, fill=(8, 10, 9, 255), outline=GREEN + (255,), width=max(2, h // 18))
    cx, cy = g + pad + dot / 2, g + h / 2
    dg = Image.new("RGBA", img.size, (0, 0, 0, 0)); ImageDraw.Draw(dg).ellipse((cx - dot, cy - dot, cx + dot, cy + dot), fill=GREEN + (200,))
    img.alpha_composite(dg.filter(ImageFilter.GaussianBlur(dot * 0.6)))
    d.ellipse((cx - dot / 2, cy - dot / 2, cx + dot / 2, cy + dot / 2), fill=GREEN)
    tx = g + pad + dot + h * 0.22
    if top:
        spaced(d, (tx + 2, g + h * 0.36), top, fs, (200, 205, 200), sps)
        spaced(d, (tx, g + h * 0.84), word, f, WHITE, sp)
    else:
        spaced(d, (tx, g + h * 0.70), word, f, WHITE, sp)
    return img

def place(base, b, cx, cy):
    base = base.convert("RGBA"); base.alpha_composite(b, (int(cx - b.width / 2), int(cy - b.height / 2))); return base

P = lambda n: Image.open(os.path.join(SRC, n))
place(P("portrait.png"), badge(88), 300, 806).convert("RGB").save(f"{DST}/portrait.png")
place(P("wide.png"), badge(64), 920 - 150, 430 - 52).convert("RGB").save(f"{DST}/wide.png")
place(P("hero.png"), badge(120), 1920 - 300, 110).convert("RGB").save(f"{DST}/hero.png")
# logo: FL27 logo with the badge under it
lg = P("logo.png").convert("RGBA"); b = badge(80)
c = Image.new("RGBA", (max(lg.width, b.width), lg.height + b.height - 30), (0, 0, 0, 0))
c.alpha_composite(lg, ((c.width - lg.width) // 2, 0)); c.alpha_composite(b, ((c.width - b.width) // 2, lg.height - 30))
c.save(f"{DST}/logo.png")
# icon: big ONLINE strip at the bottom
ic = P("icon.png").convert("RGBA"); b = badge(118, top=None)
if b.width > 500: b = b.resize((500, int(b.height * 500 / b.width)), Image.LANCZOS)
ic.alpha_composite(b, ((512 - b.width) // 2, 512 - b.height + 18)); ic.save(f"{DST}/icon.png")
print("ok")
