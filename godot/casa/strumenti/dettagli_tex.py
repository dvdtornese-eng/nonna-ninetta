"""Disegna l'atlante dei dettagli di casa (materiali/interni/dettagli.webp): 16 caselle (768 × 768 in tutto).
Tutto è disegnato qui (opera nostra, nessuna immagine di terzi): legno, paglia, vimini, juta, terracotta, corteccia,
anelli del tronco, tappeto di stracci, zerbino di cocco, due quadretti, quadrante dell'orologio, maiolica, foglia, aglio.
Le caselle «di materia» sono chiare e quasi neutre: il colore lo dà il colore dei vertici. Da godot/:
    python3 -I casa/strumenti/dettagli_tex.py"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

L = 256
QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, "..", "..", "materiali", "interni", "dettagli.webp")
rng = np.random.default_rng(11)
random.seed(11)


def rumore(sx, sy, ottave=3, seme=0):
    """rumore di valore liscio e ripetibile, 0..1, con celle sx per sy sulla casella"""
    g = np.random.default_rng(seme + 100)
    tot = np.zeros((L, L))
    peso = 0.0
    for o in range(ottave):
        nx, ny = int(sx * 2 ** o) + 1, int(sy * 2 ** o) + 1
        img = Image.fromarray((g.random((ny, nx)) * 255).astype(np.uint8)).resize((L, L), Image.BICUBIC)
        k = 0.5 ** o
        tot += np.asarray(img, np.float64) / 255.0 * k
        peso += k
    return tot / peso


def grigio(v, tinta=(1.0, 1.0, 1.0)):
    v = np.clip(v, 0, 1)
    return Image.fromarray(np.stack([np.clip(v * t, 0, 1) for t in tinta], -1).__mul__(255).astype(np.uint8), "RGB")


y_, x_ = np.mgrid[0:L, 0:L] / L


def legno():
    deforma = rumore(3, 2, 3, 1) * 0.09
    venature = np.sin((x_ + deforma) * 2 * math.pi * 14) * 0.5 + 0.5
    v = 0.86 - 0.14 * venature ** 6 - 0.12 * (rumore(64, 3, 2, 2) - 0.5) + 0.12 * (rumore(4, 2, 2, 3) - 0.5)
    return grigio(v, (1.0, 0.98, 0.95))


def paglia():
    v = 0.82 + 0.42 * (rumore(70, 3, 2, 4) - 0.5) + 0.25 * (rumore(120, 8, 1, 5) - 0.5)
    return grigio(v, (1.0, 0.97, 0.9))


def vimini():
    im = np.zeros((L, L))
    passo_y, passo_x = 16, 26
    for j in range(L // passo_y + 1):
        for i in range(L // passo_x + 2):
            x0 = i * passo_x - (passo_x // 2 if j % 2 else 0)
            yy, xx = np.mgrid[0:passo_y, 0:passo_x]
            tondo = np.sin(yy / passo_y * math.pi) ** 0.6 * (0.55 + 0.45 * np.sin(xx / passo_x * math.pi) ** 0.5)
            for a in range(passo_y):
                for b in range(passo_x):
                    ry, rx = j * passo_y + a, (x0 + b) % L
                    if ry < L:
                        im[ry, rx] = tondo[a, b]
    v = 0.34 + 0.62 * im + 0.16 * (rumore(40, 40, 2, 6) - 0.5)
    return grigio(v, (1.0, 0.96, 0.9))


def juta():
    fili = (np.sin(x_ * 2 * math.pi * 52) * 0.5 + 0.5) * 0.5 + (np.sin(y_ * 2 * math.pi * 52) * 0.5 + 0.5) * 0.5
    v = 0.62 + 0.34 * fili + 0.3 * (rumore(60, 60, 2, 7) - 0.5) + 0.1 * (rumore(4, 4, 2, 8) - 0.5)
    return grigio(v, (1.0, 0.97, 0.91))


def terracotta():
    anelli = np.sin(y_ * 2 * math.pi * 17 + rumore(3, 3, 2, 9) * 3) * 0.5 + 0.5
    v = 0.86 - 0.05 * anelli + 0.2 * (rumore(5, 5, 3, 10) - 0.5) + 0.14 * (rumore(90, 90, 1, 11) - 0.5)
    return grigio(v)


def corteccia():
    d = rumore(4, 6, 3, 12) * 0.16
    solchi = np.abs(np.sin((x_ + d) * 2 * math.pi * 9))
    v = 0.4 + 0.55 * solchi ** 0.5 + 0.35 * (rumore(30, 12, 3, 13) - 0.5)
    return grigio(v, (1.0, 0.96, 0.9))


def anelli():
    r = np.hypot(x_ - 0.5 + (rumore(4, 4, 2, 14) - 0.5) * 0.06, y_ - 0.53 + (rumore(4, 4, 2, 15) - 0.5) * 0.06) * 2
    v = 0.9 - 0.2 * (np.sin(r * 2 * math.pi * 9) * 0.5 + 0.5) ** 3 - 0.12 * np.clip(1 - r * 3, 0, 1)
    v = np.where(r > 0.86, 0.36 + 0.2 * rumore(30, 30, 2, 16), v)
    # due spacchi
    a = np.arctan2(y_ - 0.53, x_ - 0.5)
    for ang in (0.7, -2.3):
        v = np.where((np.abs(a - ang) < 0.028 * (1.2 - r)) & (r > 0.1) & (r < 0.86), v * 0.45, v)
    return grigio(v, (1.0, 0.94, 0.82))


def tappeto():
    """pezzuole annodate: righe di colori spenti, con il filo ritorto che si vede"""
    colori = [(146, 58, 42), (196, 176, 138), (58, 72, 96), (176, 128, 56), (196, 176, 138), (96, 108, 62), (146, 58, 42),
              (70, 52, 40), (196, 176, 138), (58, 72, 96)]
    im = np.zeros((L, L, 3))
    y = 0
    i = 0
    while y < L:
        h = random.choice([8, 10, 14, 22, 30])
        im[y:y + h] = np.array(colori[i % len(colori)]) / 255.0
        y += h
        i += 1
    onda = (rumore(10, 4, 2, 17) - 0.5) * 6
    righe = np.zeros_like(im)
    for x in range(L):
        righe[:, x] = im[np.clip(np.arange(L) + onda[:, x].astype(int), 0, L - 1), x]
    ritorto = np.sin((x_ * 60 + y_ * 24) * 2 * math.pi) * 0.5 + 0.5
    k = 0.82 + 0.28 * ritorto * rumore(60, 60, 1, 18) + 0.35 * (rumore(50, 28, 2, 19) - 0.5)
    return Image.fromarray((np.clip(righe * k[..., None], 0, 1) * 255).astype(np.uint8), "RGB")


def zerbino():
    base = np.zeros((L, L, 3)) + np.array([148, 112, 68]) / 255.0
    bordo = (np.abs(x_ - 0.5) > 0.4) | (np.abs(y_ - 0.5) > 0.34)
    base[bordo] = np.array([92, 66, 40]) / 255.0
    rombi = (np.abs((x_ * 8) % 1 - 0.5) + np.abs((y_ * 8) % 1 - 0.5)) < 0.2
    base[rombi & ~bordo] = np.array([116, 80, 46]) / 255.0
    pelo = 0.72 + 0.55 * rumore(90, 90, 2, 20) + 0.25 * (rumore(8, 8, 2, 21) - 0.5)
    return Image.fromarray((np.clip(base * pelo[..., None], 0, 1) * 255).astype(np.uint8), "RGB")


def _pennellate(im, seme, forza=14):
    """dà la mano del pittore: macchie allungate e grana della tela"""
    a = np.asarray(im, np.float64)
    a += ((rumore(48, 20, 2, seme) - 0.5) * forza * 2.2)[..., None]
    a += ((rumore(128, 128, 1, seme + 1) - 0.5) * forza)[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")


def paesaggio():
    """il Salento di un quadretto: cielo, mare, masseria bianca, ulivi, terra rossa e papaveri"""
    S = 4
    n = L * S
    im = Image.new("RGB", (n, n))
    d = ImageDraw.Draw(im)
    for y in range(n):
        t = y / n
        d.line([(0, y), (n, y)], fill=(int(130 + 110 * t * 1.6), int(178 + 70 * t), 224))
    d.rectangle([0, n * 0.44, n, n * 0.56], fill=(38, 108, 140))
    d.rectangle([0, n * 0.44, n, n * 0.465], fill=(58, 136, 160))
    for _ in range(40):
        x, y = random.uniform(0, n), random.uniform(n * 0.47, n * 0.55)
        d.line([(x, y), (x + random.uniform(10, 60), y)], fill=(150, 200, 205), width=3)
    d.polygon([(0, n * 0.55), (n, n * 0.53), (n, n), (0, n)], fill=(152, 78, 44))
    d.polygon([(0, n * 0.6), (n * 0.6, n * 0.56), (n, n * 0.66), (n, n * 0.74), (0, n * 0.7)], fill=(182, 150, 82))
    # la masseria
    d.rectangle([n * 0.5, n * 0.36, n * 0.86, n * 0.63], fill=(242, 236, 222))
    d.rectangle([n * 0.64, n * 0.27, n * 0.8, n * 0.37], fill=(232, 224, 208))
    d.rectangle([n * 0.49, n * 0.355, n * 0.87, n * 0.375], fill=(176, 150, 110))
    d.rectangle([n * 0.585, n * 0.52, n * 0.66, n * 0.63], fill=(58, 90, 84))
    d.pieslice([n * 0.585, n * 0.485, n * 0.66, n * 0.56], 180, 360, fill=(58, 90, 84))
    for x in (0.53, 0.75):
        d.rectangle([n * x, n * 0.43, n * (x + 0.05), n * 0.49], fill=(58, 90, 84))
    # ulivi
    for cx, cy, r in ((0.17, 0.52, 0.15), (0.31, 0.63, 0.09), (0.92, 0.6, 0.1)):
        d.line([(n * cx, n * (cy + r * 1.3)), (n * (cx - 0.015), n * (cy + r * 0.5)), (n * (cx + 0.01), n * cy)], fill=(84, 62, 44), width=int(n * r * 0.22))
        for _ in range(170):
            a, q = random.uniform(0, 6.28), math.sqrt(random.random())
            x, y = n * (cx + math.cos(a) * q * r), n * (cy + math.sin(a) * q * r * 0.7)
            c = random.choice([(96, 116, 76), (124, 142, 100), (78, 96, 62), (158, 170, 132)])
            d.ellipse([x - 14, y - 9, x + 14, y + 9], fill=c)
    for _ in range(260):
        x, y = random.uniform(0, n), random.uniform(n * 0.72, n * 0.97)
        c = random.choice([(206, 52, 36), (206, 52, 36), (232, 196, 66), (104, 122, 62), (104, 122, 62)])
        r = random.uniform(3, 9) * (y / n)
        d.line([(x, y), (x + random.uniform(-4, 4), y + 22)], fill=(98, 108, 54), width=3)
        d.ellipse([x - r, y - r, x + r, y + r], fill=c)
    return _pennellate(im.resize((L, L), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.6)), 30)


def natura_morta():
    S = 4
    n = L * S
    im = Image.new("RGB", (n, n), (62, 46, 34))
    d = ImageDraw.Draw(im)
    d.rectangle([0, n * 0.68, n, n], fill=(128, 82, 48))
    d.rectangle([0, n * 0.68, n, n * 0.7], fill=(160, 108, 66))
    # la brocca
    d.polygon([(n * 0.24, n * 0.72), (n * 0.17, n * 0.55), (n * 0.2, n * 0.42), (n * 0.28, n * 0.34), (n * 0.27, n * 0.22),
               (n * 0.42, n * 0.22), (n * 0.41, n * 0.34), (n * 0.5, n * 0.42), (n * 0.52, n * 0.55), (n * 0.45, n * 0.72)], fill=(224, 214, 190))
    d.arc([n * 0.4, n * 0.3, n * 0.58, n * 0.52], 250, 80, fill=(224, 214, 190), width=int(n * 0.03))
    d.ellipse([n * 0.23, n * 0.45, n * 0.45, n * 0.6], outline=(52, 82, 140), width=int(n * 0.018))
    for cx, cy, r, c in ((0.6, 0.68, 0.1, (222, 128, 32)), (0.76, 0.7, 0.09, (232, 180, 48)), (0.68, 0.76, 0.095, (214, 112, 28)),
                         (0.34, 0.79, 0.055, (92, 44, 76)), (0.43, 0.8, 0.052, (104, 50, 84))):
        d.ellipse([n * (cx - r), n * (cy - r), n * (cx + r), n * (cy + r)], fill=c)
        d.ellipse([n * (cx - r * 0.55), n * (cy - r * 0.6), n * (cx - r * 0.05), n * (cy - r * 0.15)], fill=tuple(min(255, int(v * 1.35)) for v in c))
    d.polygon([(n * 0.62, n * 0.58), (n * 0.73, n * 0.5), (n * 0.8, n * 0.56), (n * 0.69, n * 0.62)], fill=(82, 108, 56))
    return _pennellate(im.resize((L, L), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.8)), 40)


def quadrante():
    S = 4
    n = L * S
    im = Image.new("RGB", (n, n), (236, 228, 206))
    d = ImageDraw.Draw(im)
    c = n / 2
    d.ellipse([c - n * 0.47, c - n * 0.47, c + n * 0.47, c + n * 0.47], outline=(92, 72, 44), width=int(n * 0.014))
    for i in range(60):
        a = i / 60 * 2 * math.pi
        r0 = 0.42 if i % 5 else 0.39
        d.line([(c + math.sin(a) * n * r0, c - math.cos(a) * n * r0), (c + math.sin(a) * n * 0.45, c - math.cos(a) * n * 0.45)],
               fill=(30, 24, 20), width=int(n * (0.012 if i % 5 == 0 else 0.005)))
    try:
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", int(n * 0.085))
    except OSError:
        f = ImageFont.load_default()
    romani = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
    for i, t in enumerate(romani):
        a = i / 12 * 2 * math.pi
        d.text((c + math.sin(a) * n * 0.31, c - math.cos(a) * n * 0.31), t, font=f, fill=(34, 26, 22), anchor="mm")
    a = np.asarray(im.resize((L, L), Image.LANCZOS), np.float64)
    a *= (0.94 + 0.12 * rumore(5, 5, 3, 50))[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")


def maiolica():
    S = 4
    n = L * S
    im = Image.new("RGB", (n, n), (240, 236, 224))
    d = ImageDraw.Draw(im)
    blu, ocra = (40, 70, 130), (196, 140, 40)
    for y in (0.3, 0.33, 0.7, 0.73):
        d.line([(0, n * y), (n, n * y)], fill=blu, width=int(n * 0.012))
    for i in range(6):
        cx, cy = n * (i + 0.5) / 6, n * 0.515
        for k in range(6):
            a = k / 6 * 2 * math.pi
            x, y = cx + math.cos(a) * n * 0.042, cy + math.sin(a) * n * 0.052
            d.ellipse([x - n * 0.026, y - n * 0.03, x + n * 0.026, y + n * 0.03], fill=blu)
        d.ellipse([cx - n * 0.022, cy - n * 0.026, cx + n * 0.022, cy + n * 0.026], fill=ocra)
    return _pennellate(im.resize((L, L), Image.LANCZOS), 60, 5)


def bianco():
    return grigio(0.97 + 0.06 * (rumore(30, 30, 2, 61) - 0.5))


def foglia():
    nervo = np.clip(1 - np.abs(x_ - 0.5) * 16, 0, 1)
    lati = (np.sin((np.abs(x_ - 0.5) * 1.6 + y_) * 2 * math.pi * 7) * 0.5 + 0.5) ** 8
    v = 0.76 + 0.22 * nervo + 0.08 * lati + 0.26 * (rumore(10, 14, 3, 62) - 0.5)
    return grigio(v)


def aglio():
    vene = np.abs(np.sin((x_ + rumore(4, 3, 2, 63) * 0.05) * 2 * math.pi * 14)) ** 0.25
    v = 0.7 + 0.28 * vene + 0.18 * (rumore(8, 8, 3, 64) - 0.5)
    return grigio(v, (1.0, 0.98, 0.96))


CASELLE = [legno, paglia, vimini, juta, terracotta, corteccia, anelli, tappeto, zerbino, paesaggio, quadrante, natura_morta,
           maiolica, bianco, foglia, aglio]
# le caselle di materia si schiariscono fino a questa luminosità media: il colore vero lo danno i vertici, e
# con caselle grigie gli oggetti venivano scuri (la legna sembrava carbone)
CHIARE = {legno: 0.92, paglia: 0.92, vimini: 0.86, juta: 0.9, terracotta: 0.93, corteccia: 0.88, anelli: 0.82, foglia: 0.9}


def schiarisci(im, media):
    a = np.asarray(im, np.float64) / 255.0
    return Image.fromarray((np.clip(a * (media / a.mean()), 0, 1) * 255).astype(np.uint8), "RGB")

if __name__ == "__main__":
    atlante = Image.new("RGB", (L * 4, L * 4))
    for i, f in enumerate(CASELLE):
        casella = f()
        if f in CHIARE:
            casella = schiarisci(casella, CHIARE[f])
        atlante.paste(casella, ((i % 4) * L, (i // 4) * L))
    atlante = atlante.resize((768, 768), Image.LANCZOS)  # pesa la metà in memoria e da telefono non si nota
    atlante.save(USCITA, "WEBP", quality=90, method=6)
    print(USCITA, os.path.getsize(USCITA) // 1024, "KB")
