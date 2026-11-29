#!/usr/bin/env python3
"""Logo « À suivre » (carton de fin d'enchaînement), dans un style à part des logos de mission. Trois variantes :
  tampon    : tampon encreur rouge de travers, encre irrégulière, cadre double (le « vu, à suivre » du secrétariat de mairie) ;
  etiquette : étiquette ovale de bouteille de cidre, liseré vert pomme, ruban « au prochain épisode » ;
  pancarte  : planche de bois peinte à la main en flèche, clouée, comme un panneau de ferme.
Usage : python3 tools/make_a_suivre.py <variante> <sortie.png> <dossier des polices>
Polices (Google Fonts, OFL / Apache) : AlfaSlabOne-Regular.ttf, Pacifico-Regular.ttf, PermanentMarker-Regular.ttf, SpecialElite-Regular.ttf."""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont


def font(d, name, size):
    return ImageFont.truetype(str(Path(d) / name), size)


def centered(draw, xy, txt, f, fill, **kw):
    draw.text(xy, txt, font=f, fill=fill, anchor="mm", **kw)


def tampon(fd):
    W, H = 1500, 720
    rnd = random.Random(3)
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle((40, 40, W - 40, H - 40), 46, outline=255, width=26)
    d.rounded_rectangle((86, 86, W - 86, H - 86), 30, outline=255, width=9)
    centered(d, (W / 2, H * 0.43), "À SUIVRE", font(fd, "AlfaSlabOne-Regular.ttf", 250), 255)
    centered(d, (W / 2, H * 0.76), "— AU PROCHAIN ÉPISODE —", font(fd, "AlfaSlabOne-Regular.ttf", 66), 255)
    # Encre irrégulière : grain, manques, bords qui bavent un peu.
    noise = Image.effect_noise((W, H), 90).filter(ImageFilter.GaussianBlur(1.6))
    holes = noise.point(lambda v: 0 if v < 40 else 255)
    m = ImageChops.multiply(m, holes)
    for _ in range(18):
        x, y, r = rnd.randint(0, W), rnd.randint(0, H), rnd.randint(4, 22)
        ImageDraw.Draw(m).ellipse((x - r, y - r, x + r, y + r), fill=0)
    m = m.filter(ImageFilter.GaussianBlur(0.8)).point(lambda v: 255 if v > 110 else 0)
    ink = Image.new("RGBA", (W, H), (196, 28, 40, 255))
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.paste(ink, (0, 0), m)
    return out.rotate(-7, resample=Image.BICUBIC, expand=True)


def etiquette(fd):
    W, H = 1500, 900
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy, rx, ry = W / 2, H / 2 - 40, 640, 330
    d.ellipse((cx - rx - 14, cy - ry - 14, cx + rx + 14, cy + ry + 14), fill=(40, 70, 30, 255))
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(108, 160, 70, 255))
    d.ellipse((cx - rx + 26, cy - ry + 26, cx + rx - 26, cy + ry - 26), fill=(248, 238, 210, 255))
    d.ellipse((cx - rx + 42, cy - ry + 42, cx + rx - 42, cy + ry - 42), outline=(170, 40, 35, 255), width=5)
    # Petite pomme en haut, avec sa feuille.
    d.ellipse((cx - 40, cy - ry + 58, cx + 40, cy - ry + 132), fill=(200, 40, 35, 255))
    d.line((cx, cy - ry + 62, cx + 6, cy - ry + 42), fill=(90, 60, 30, 255), width=7)
    d.ellipse((cx + 8, cy - ry + 38, cx + 44, cy - ry + 58), fill=(90, 150, 60, 255))
    centered(d, (cx, cy - 10), "À suivre", font(fd, "Pacifico-Regular.ttf", 230), (120, 30, 30, 255))
    centered(d, (cx, cy + 150), "CRU DE FROUCH · ÉPISODE SUIVANT", font(fd, "SpecialElite-Regular.ttf", 44), (60, 70, 40, 255))
    # Ruban en bas.
    rb = [(cx - 520, cy + ry - 40), (cx + 520, cy + ry - 40), (cx + 480, cy + ry + 60), (cx + 520, cy + ry + 160),
          (cx - 520, cy + ry + 160), (cx - 480, cy + ry + 60)]
    d.polygon([(x, y - 10) for x, y in rb], fill=(150, 30, 30, 255))
    d.rectangle((cx - 440, cy + ry - 40, cx + 440, cy + ry + 140), fill=(196, 44, 40, 255))
    centered(d, (cx, cy + ry + 50), "AU PROCHAIN ÉPISODE", font(fd, "AlfaSlabOne-Regular.ttf", 74), (252, 240, 214, 255))
    return img.crop(img.getbbox())


def pancarte(fd):
    W, H = 1600, 640
    rnd = random.Random(5)
    shape = [(30, 120), (1220, 120), (1220, 40), (1560, 320), (1220, 600), (1220, 520), (30, 520)]
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(shape, fill=255)
    wood = Image.new("RGBA", (W, H), (140, 88, 48, 255))
    dw = ImageDraw.Draw(wood)
    for i in range(3):                                           # trois planches
        y0 = 40 + i * 187
        dw.rectangle((0, y0, W, y0 + 4), fill=(80, 48, 26, 255))
        for _ in range(70):                                      # veinage
            y = y0 + rnd.randint(8, 180)
            x = rnd.randint(-200, W)
            dw.line((x, y, x + rnd.randint(150, 600), y + rnd.randint(-3, 3)), fill=(118, 72, 38, 255), width=rnd.randint(1, 3))
    wood = wood.filter(ImageFilter.GaussianBlur(0.6))
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    img.paste(wood, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.polygon(shape, outline=(60, 36, 18, 255), width=10)
    for x, y in [(90, 180), (90, 460), (1150, 180), (1150, 460)]:     # clous
        d.ellipse((x - 12, y - 12, x + 12, y + 12), fill=(70, 70, 75, 255))
        d.ellipse((x - 5, y - 7, x + 3, y + 1), fill=(170, 170, 175, 255))
    # Peinture blanche un peu sèche : texte, puis grattage.
    paint = Image.new("L", (W, H), 0)
    dp = ImageDraw.Draw(paint)
    dp.text((640, 300), "À SUIVRE", font=font(fd, "PermanentMarker-Regular.ttf", 230), fill=255, anchor="mm")
    dp.text((700, 470), "au prochain épisode !", font=font(fd, "PermanentMarker-Regular.ttf", 70), fill=255, anchor="mm")
    grain = Image.effect_noise((W, H), 70).point(lambda v: 0 if v < 55 else 255)
    paint = ImageChops.multiply(paint, grain)
    img.paste(Image.new("RGBA", (W, H), (250, 246, 232, 255)), (0, 0), paint)
    return img.rotate(4, resample=Image.BICUBIC, expand=True)


if __name__ == "__main__":
    kind, out, fd = sys.argv[1], sys.argv[2], sys.argv[3]
    im = {"tampon": tampon, "etiquette": etiquette, "pancarte": pancarte}[kind](fd)
    im = im.crop(im.getbbox())
    im.save(out)
    print(out, im.size)
