#!/usr/bin/env python3
"""Disegna le tessiture delle piante (niente immagini di terzi). Da godot/: python3 materiali/vegetazione/atlante.py

  foglie.webp  1024², 4×4 caselle, stesso ordine di prima (gli UV del modello non cambiano): ulivo ×4 /
               vite, vite, fico, uva / mandorlo foglie, mandorlo fiori, melograno, geranio (foglia in basso, fiore in alto)
               / erba verde, erba secca, cicoria, lentisco
  basse.webp   1024×512, 4×2: ciuffo fine, ciuffo basso, ciuffo secco con spighe, erbe a foglia larga /
               foglia di pomodoro, foglia di zucchina, fiore di zucca, bianco pieno (per frutti e pali)

Colori da macchia mediterranea (oliva, grigio-argento, paglia), tante foglie piccole, ognuna col suo tono.
"""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
S = 512  # lato della casella nel disegno grande (si dimezza)
rg = np.random.default_rng(23)


def tono(c, v=0.10, caldo=0.0):
    """colore con chiarezza a caso (±v) e una punta di giallo a caso"""
    k = 1 + rg.uniform(-v, v)
    g = rg.uniform(0, caldo)
    return (int(np.clip(c[0] * k * (1 + g), 0, 255)), int(np.clip(c[1] * k * (1 + g * 0.5), 0, 255)), int(np.clip(c[2] * k * (1 - g), 0, 255)), 255)


def per(c, k):
    return tuple(int(np.clip(x * k, 0, 255)) for x in c[:3]) + (255,)


class Cella:
    def __init__(self, img, col, riga):
        self.o = np.array([col * S, riga * S], float)
        self.strato = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.strato)
        self.img = img

    def chiudi(self):
        self.img.alpha_composite(self.strato, (int(self.o[0]), int(self.o[1])))

    def poli(self, pts, c):
        self.d.polygon([(float(x), float(y)) for x, y in pts], fill=c)

    def ombra(self, pts, forza=0.42, sposta=(5, 9), sfoca=5):
        """scurisce quello che c'è già sotto la sagoma spostata: le foglie si staccano e la carta ha profondità"""
        P = np.array(pts, float) + sposta
        x0, y0 = np.floor(P.min(0) - 3 * sfoca).astype(int); x1, y1 = np.ceil(P.max(0) + 3 * sfoca).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, S), min(y1, S)
        if x1 <= x0 + 1 or y1 <= y0 + 1:
            return
        m = Image.new("L", (x1 - x0, y1 - y0), 0)
        ImageDraw.Draw(m).polygon([(float(x - x0), float(y - y0)) for x, y in P], fill=255)
        m = np.asarray(m.filter(ImageFilter.GaussianBlur(sfoca))).astype(float) / 255
        sotto = np.array(self.strato.crop((x0, y0, x1, y1))).astype(float)
        sotto[..., :3] *= (1 - forza * m)[..., None]
        self.strato.paste(Image.fromarray(np.clip(sotto, 0, 255).astype(np.uint8), "RGBA"), (x0, y0))
        self.d = ImageDraw.Draw(self.strato)

    def linea(self, pts, c, w):
        self.d.line([(float(x), float(y)) for x, y in pts], fill=c, width=max(1, int(w)), joint="curve")

    def disco(self, x, y, rx, ry, c):
        self.d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=c)

    def foglia(self, x, y, a, L, W, c, nervi=3, punta=0.35, ombra=0.3):
        """foglia allungata dalla base verso l'angolo a (0 = su): due metà di tono diverso, costola e venature"""
        t = np.linspace(0, 1, 18)
        w = W * np.sin(np.pi * t) ** 0.8 * (1 - punta * t)
        d = np.array([math.sin(a), -math.cos(a)]); p = np.array([math.cos(a), math.sin(a)])
        asse = np.array([x, y]) + np.outer(t * L, d) + np.outer(np.sin(np.pi * t) * L * rg.uniform(-0.07, 0.07), p)
        sx = asse + w[:, None] * p; dx = asse - w[:, None] * p
        if ombra:
            self.ombra(np.vstack([sx, dx[::-1]]), ombra, (3, 5), 3)
        self.poli(np.vstack([asse, sx[::-1]]), per(c, 1.08))
        self.poli(np.vstack([asse, dx[::-1]]), per(c, 0.86))
        self.linea(asse[:-2], per(c, 1.34), max(2, W * 0.14))
        for k in range(1, nervi + 1):
            i = 2 + k * 14 // (nervi + 1)
            for lato in (sx, dx):
                self.linea([asse[i - 2], asse[i] * 0.3 + lato[min(17, i + 1)] * 0.7], per(c, 1.18), 2)

    def lobata(self, x, y, R, a, c, lobi=(1.0, 0.86, 0.86, 0.6, 0.6), seno=0.48, nervo=1.3):
        """foglia di fico o di vite: lobi tondi con seni profondi, nervature dal picciolo, luce su un lato"""
        ang = [0.0, 1.12, -1.12, 2.2, -2.2]
        th = np.linspace(-math.pi, math.pi, 120, endpoint=False)
        r = np.full(th.shape, seno)
        for la, al in zip(lobi, ang):
            dd = np.angle(np.exp(1j * (th - al)))
            r = np.maximum(r, seno + (la - seno) * np.exp(-(dd / 0.40) ** 4))
        r *= 1 + 0.035 * np.sin(th * 23 + rg.uniform(0, 6))
        r = np.where(np.abs(th) > 2.85, r * 0.45, r)
        pts = np.stack([x + R * r * np.sin(th + a), y - R * r * np.cos(th + a)], 1)
        base = np.array([x, y])
        self.ombra(pts, 0.5, (R * 0.07, R * 0.13), 6)
        self.poli(pts + np.array([R * 0.03, R * 0.05]), per(c, 0.6))  # filo d'ombra: stacca le foglie fra loro
        self.poli(pts, c)
        meta = np.vstack([base, pts[th >= 0]])
        self.poli(meta, per(c, 0.9))
        for la, al in zip(lobi, ang):
            fine = base + R * la * 0.86 * np.array([math.sin(al + a), -math.cos(al + a)])
            self.linea([base, fine], per(c, nervo), R * 0.045)
            for q, s in ((0.4, 1), (0.62, -1)):
                m = base + (fine - base) * q
                v = al + a + s * 0.75
                self.linea([m, m + R * 0.2 * np.array([math.sin(v), -math.cos(v)])], per(c, 1 + (nervo - 1) * 0.6), 2)
        self.linea([base, base - R * 0.34 * np.array([math.sin(a), -math.cos(a)])], per(c, 1.15), R * 0.06)

    def rametto(self, x, y, H, col, L, W, coppie=7, rami=2, apertura=0.75, caldo=0.0, nervi=2, legno=(104, 92, 74, 255)):
        def ramo(px, py, a, h, n, liv):
            pts = [np.array([px, py])]
            for i in range(1, 11):
                v = a + 0.22 * math.sin(i * 0.7 + liv)
                pts.append(pts[-1] + np.array([math.sin(v), -math.cos(v)]) * h / 10)
            self.linea(pts, legno, 6 - 2 * liv)
            for i in range(n):
                q = pts[min(10, 2 + int(8 * i / max(1, n - 1)))]
                for s in (-1, 1):
                    k = (1 - 0.3 * i / n) * rg.uniform(0.75, 1.15)
                    self.foglia(q[0], q[1], a + s * (apertura + rg.normal(0, 0.18)), L * k, W * k, tono(col, 0.16, caldo), nervi)
            self.foglia(pts[-1][0], pts[-1][1], a + rg.normal(0, 0.15), L * 0.7, W * 0.7, tono((col[0] * 1.15, col[1] * 1.18, col[2]), 0.1), nervi)
            return pts
        pts = ramo(x, y, rg.normal(0, 0.12), H, coppie, 0)
        for k in range(rami):
            q = pts[2 + 3 * k % 8]
            ramo(q[0], q[1], (1 if k % 2 else -1) * rg.uniform(0.55, 0.9), H * 0.48, max(3, coppie // 2), 1)


def chioma_di_lobate(c, n, raggio, verdi, **kw):
    """n foglie lobate sparse in un tondo irregolare, coi piccioli verso il centro: da dietro a davanti, più chiare davanti"""
    for i in range(n):
        a = i * 2.39996 + rg.uniform(-0.3, 0.3)
        d = 195 * math.sqrt((i + 0.6) / n)
        x, y = 256 + d * math.cos(a) * 1.02, 262 + d * math.sin(a) * 0.95
        giro = math.atan2(x - 256, -(y - 300)) * 0.7 + rg.normal(0, 0.45)
        base = verdi[int(rg.integers(len(verdi)))]
        col = per(tono(base, 0.10, 0.05), 0.80 + 0.26 * i / n)
        c.linea([(256 + (x - 256) * 0.35, 262 + (y - 262) * 0.35), (x, y)], (112, 110, 70, 255), 5)
        c.lobata(x, y, raggio * rg.uniform(0.78, 1.15), giro, col, **kw)


def salva(big, nome, lato):
    im = big.resize(lato, Image.LANCZOS)
    a = np.asarray(im).astype(float) / 255
    rgb, al = a[..., :3], a[..., 3]
    # sotto la trasparenza metto il colore delle foglie vicine: le mipmap non schiariscono i bordi
    pre = Image.fromarray((rgb * al[..., None] * 255).astype(np.uint8))
    den8 = np.asarray(Image.fromarray((al * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))).astype(float) / 255
    stime = []
    for r in (6, 40):
        num = np.asarray(pre.filter(ImageFilter.GaussianBlur(r))).astype(float) / 255
        den = np.asarray(Image.fromarray((al * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(float) / 255
        stime.append(num / np.maximum(den[..., None], 1e-3))
    fondo = np.where((den8 > 0.03)[..., None], stime[0], stime[1])
    rgb = np.where(al[..., None] > 0.02, rgb, np.clip(fondo, 0, 1))
    caso = np.random.default_rng(9)
    for passo, forza in ((2, 0.07), (9, 0.09), (28, 0.08)):
        n = caso.random((im.height // passo + 2, im.width // passo + 2)).astype(np.float32)
        n = np.asarray(Image.fromarray(n, "F").resize((im.width, im.height), Image.BICUBIC))
        rgb = rgb * (1 + forza * 2 * (n - 0.5))[..., None]
    rgb = np.clip(rgb, 0, 1)
    Image.fromarray((np.dstack([rgb, al]) * 255).astype(np.uint8), "RGBA").save(os.path.join(QUI, nome), quality=86, method=6, exact=True)


def foglie():
    big = Image.new("RGBA", (4 * S, 4 * S), (0, 0, 0, 0))
    # riga 0: ulivo — foglie strette a lancia (lunghe 5 volte la larghezza), a coppie su rametti sottili:
    # verde oliva sopra, argento sotto; la quarta casella con le olive. Il picciolo del ramo è in basso al centro.
    for i in range(4):
        c = Cella(big, i, 0)
        for k in range(4 if i < 3 else 3):
            x = 256 + (k - 1.5) * (62 if i < 3 else 80) + rg.uniform(-18, 18)
            chiaro = k % 2 == 1
            col = (158, 170, 150) if chiaro else (84, 100, 74)
            c.rametto(x, 508, rg.uniform(290, 440), col, 84, 9.5, coppie=11, rami=3, apertura=0.62, caldo=0.04,
                      nervi=0, legno=(110, 102, 86, 255))
        if i == 3:
            for _ in range(18):
                x, y = rg.uniform(120, 390), rg.uniform(130, 420)
                c.disco(x, y, 8, 12, tono((66, 56, 50) if rg.random() < 0.6 else (112, 118, 52)))
                c.disco(x - 3, y - 5, 2.5, 3.5, (156, 150, 140, 255))
        c.chiudi()
    # riga 1: vite ×2, fico, uva — tante foglie piccole in due o tre verdi
    for i, verdi in enumerate([[(96, 112, 54), (118, 128, 62)], [(108, 118, 58), (132, 134, 68), (90, 106, 56)]]):
        c = Cella(big, i, 1)
        chioma_di_lobate(c, 17, 70, verdi, lobi=(1.0, 0.9, 0.9, 0.78, 0.78), seno=0.62, nervo=1.3)
        c.chiudi()
    c = Cella(big, 2, 1)  # fico: poche foglie grandi, profonde, con le nervature chiare
    chioma_di_lobate(c, 15, 92, [(76, 108, 46), (104, 132, 54), (88, 118, 52)], nervo=1.24, seno=0.56)
    c.chiudi()
    c = Cella(big, 3, 1)
    c.linea([(256, 20), (256, 130)], (112, 100, 62, 255), 8)
    for i in range(140):
        v = (i / 140) ** 0.9
        y = 90 + v * 385 + rg.uniform(-12, 12); w = (1 - v) * 140 + 22
        x = 256 + rg.uniform(-w, w); r = rg.uniform(17, 22)
        col = tono((74, 38, 66), 0.18)
        c.disco(x, y, r, r, per(col, 0.55))
        c.disco(x - 1, y - 2, r - 3, r - 3, col)
        c.disco(x - r * 0.3, y - r * 0.4, r * 0.2, r * 0.2, (156, 134, 158, 255))
    c.chiudi()
    # riga 2: mandorlo foglie (grigio-verdi, fitte), fiori, melograno (piccole e lucide), geranio
    c = Cella(big, 0, 2)
    for k in range(5):
        c.rametto(rg.uniform(150, 360), 505, rg.uniform(300, 440), (98, 108, 72), 84, 15, coppie=7, rami=3, apertura=0.8, caldo=0.08)
    c.chiudi()
    c = Cella(big, 1, 2)
    for k in range(5):
        pts = [np.array([rg.uniform(140, 370), 505.0])]
        for i in range(9):
            pts.append(pts[-1] + [rg.normal(0, 20), -rg.uniform(34, 48)])
        c.linea(pts, (84, 66, 58, 255), 6)
        for q in pts[1:]:
            for _ in range(2):
                x, y = q[0] + rg.normal(0, 30), q[1] + rg.normal(0, 24)
                col = tono((232, 214, 216), 0.07)
                for p in range(5):
                    a = p * 1.2566 + rg.normal(0, 0.1)
                    c.disco(x + 11 * math.cos(a), y + 11 * math.sin(a), 10, 10, col)
                c.disco(x, y, 5, 5, (190, 104, 124, 255))
    c.chiudi()
    c = Cella(big, 2, 2)
    for k in range(5):
        c.rametto(rg.uniform(150, 360), 505, rg.uniform(290, 430), (94, 114, 52), 52, 13, coppie=9, rami=3, apertura=0.95, caldo=0.14, nervi=0, legno=(128, 96, 70, 255))
    c.chiudi()
    geranio(Cella(big, 3, 2))
    # riga 3: erba verde e secca (le usano solo i vecchi materiali), cicoria, lentisco
    for i, cols in ((0, [(90, 102, 54), (112, 120, 62), (132, 128, 76)]), (1, [(158, 138, 90), (138, 118, 76), (176, 158, 108)])):
        c = Cella(big, i, 3)
        fili(c, cols, 80, 200, 470, 9, 60)
        c.chiudi()
    cicoria(Cella(big, 2, 3))
    c = Cella(big, 3, 3)
    for k in range(5):
        c.rametto(rg.uniform(150, 360), 505, rg.uniform(280, 420), (76, 92, 52), 40, 13, coppie=10, rami=3, apertura=1.1, nervi=0)
    c.chiudi()
    rametti(big, 1, 3)
    salva(big, "foglie.webp", (1024, 1024))


def rametti(big, col, riga):
    """la casella dell'erba secca (che non usa più nessuno) diventa un ventaglio di rametti nudi, grigio-bruni
    chiari: è la chioma d'inverno di mandorlo, melograno e fico. Ha il suo caso: le altre caselle non cambiano."""
    caso = np.random.default_rng(5)
    big.paste((0, 0, 0, 0), (col * S, riga * S, (col + 1) * S, (riga + 1) * S))
    c = Cella(big, col, riga)

    def ramo(x, y, a, lungo, largo, liv):
        punti = [(x, y)]
        for i in range(4):
            a += caso.normal(0, 0.2)
            x += math.sin(a) * lungo / 4
            y -= math.cos(a) * lungo / 4
            punti.append((x, y))
        k = 1 + caso.uniform(-0.12, 0.16)
        colore = (int(114 * k), int(101 * k), int(88 * k), 255)
        for i in range(4):
            c.linea(punti[i:i + 2], colore, largo * (1 - i * 0.14))
        if liv > 0:
            for i, lato in ((1, -1), (2, 1), (3, -1), (4, 1), (4, -0.2)):
                ramo(*punti[i], a + lato * caso.uniform(0.5, 1.0), lungo * caso.uniform(0.5, 0.7), largo * 0.62, liv - 1)

    for x, a, lungo in ((256, 0.0, 230), (250, -0.75, 190), (262, 0.75, 190)):
        ramo(x, 505, a, lungo, 17, 2)
    c.chiudi()


def geranio(c):
    # in basso: una foglia tonda smerlata con l'alone scuro (UV 0..1 × 0,5..1)
    th = np.linspace(0, 2 * math.pi, 140, endpoint=False)
    cx, cy = 256, 384
    r = (1 + 0.05 * np.abs(np.sin(th * 9))) * np.where(np.abs(np.angle(np.exp(1j * (th - math.pi)))) < 0.25, 0.3, 1.0)
    for k, col in ((236, (92, 112, 62)), (176, (70, 86, 50)), (132, (96, 116, 64))):
        c.poli(np.stack([cx + k * r * np.sin(th), cy - k * 0.52 * r * np.cos(th)], 1), col + (255,))
    for i in range(9):
        a = (i - 4) * 0.62
        fine = (cx + 210 * math.sin(a), cy - 105 * math.cos(a))
        c.linea([(cx, cy + 40), fine], (134, 148, 92, 255), 5)
    # in alto: un'ombrella di fiori a cinque petali, rossa (UV 0..1 × 0..0,5)
    for i in range(34):
        a = i * 2.39996
        d = math.sqrt((i + 0.5) / 34)
        x, y = 256 + 196 * d * math.cos(a), 128 + 88 * d * math.sin(a)
        col = tono((186, 34, 36), 0.2, 0.05)
        col = per(col, 0.75 + 0.4 * i / 34)
        g = rg.uniform(0, 1.25)
        for p in range(5):
            b = g + p * 1.2566
            c.disco(x + 19 * math.cos(b), y + 16 * math.sin(b), 19, 16, per(col, 1.0 + 0.16 * math.sin(b)))
        c.disco(x, y, 7, 6, per(col, 0.5))
        c.disco(x, y, 3, 3, (222, 176, 130, 255))
    c.chiudi()


def cicoria(c):
    # una rosetta di foglie lunghe e frastagliate, costole chiare
    for i, a in enumerate([-1.25, 1.2, -0.8, 0.85, -0.4, 0.45, 0.0, -0.15, 0.2]):
        L = 470 - abs(a) * 130 + rg.uniform(-20, 20)
        t = np.linspace(0, 1, 40)
        W = 66
        w = W * (np.sin(np.pi * t * 0.92) ** 0.6) * (0.35 + 0.65 * t) * (0.66 + 0.34 * np.abs(np.sin(t * 7.5 * math.pi + i)))
        d = np.array([math.sin(a), -math.cos(a)]); p = np.array([math.cos(a), math.sin(a)])
        asse = np.array([256, 508]) + np.outer(t * L, d) + np.outer(t * t * L * 0.16 * math.sin(a), p)
        col = tono((88, 112, 56), 0.14, 0.08)
        c.poli(np.vstack([asse, (asse + w[:, None] * p)[::-1]]), per(col, 1.08))
        c.poli(np.vstack([asse, (asse - w[:, None] * p)[::-1]]), per(col, 0.85))
        c.linea(asse[:-5], (180, 188, 140, 255) if i > 3 else per(col, 1.3), 8)
    c.chiudi()


def fili(c, cols, n, hmin, hmax, largo, sparso, curva=60):
    for k in range(n):
        x0 = 256 + rg.normal(0, sparso); h = rg.uniform(hmin, hmax); a = (x0 - 256) / 300 + rg.normal(0, 0.24); b = rg.normal(0, 0.6)
        t = np.linspace(0, 1, 12)
        xs = x0 + np.sin(a) * h * t + b * curva * t * t
        ys = 510 - np.cos(a) * h * t
        col = tono(cols[k % len(cols)], 0.14)
        for i in range(11):
            c.linea([(xs[i], ys[i]), (xs[i + 1], ys[i + 1])], per(col, 0.7 + 0.45 * t[i]), largo * (1 - t[i]) + 2)


def ovale(c, x, y, a, L, W, col, nervi=5, punta=0.3):
    c.foglia(x, y, a, L, W, col, nervi, punta, ombra=0.4)


def orto():
    """orto.webp 1024², 4×4: cavolo, carciofo, finocchio, cima di rapa / lattuga, foglia ovale, anguria, fava /
    pomodoro, zucchina, fiore di zucca, cicoria / ombrella bianca (da tingere), foglia di geranio, basilico, bianco"""
    big = Image.new("RGBA", (4 * S, 4 * S), (0, 0, 0, 0))

    def frastagliata(c, x, y, a, L, W, col, lobi, fondo, costa, ondula=0.0):
        t = np.linspace(0, 1, 60)
        w = W * (np.sin(np.pi * np.clip(t * 0.93 + 0.02, 0, 1)) ** 0.55) * (0.3 + 0.7 * np.clip(t * 2.4, 0, 1))
        w = w * (1 - fondo * np.abs(np.sin(t * lobi * math.pi)) ** 0.6) * (1 + ondula * np.sin(t * 40))
        d = np.array([math.sin(a), -math.cos(a)]); p = np.array([math.cos(a), math.sin(a)])
        asse = np.array([x, y]) + np.outer(t * L, d) + np.outer(t * t * L * 0.1 * math.sin(a), p)
        sx = asse + w[:, None] * p; dx = asse - w[:, None] * p
        c.ombra(np.vstack([sx, dx[::-1]]), 0.4, (6, 10), 6)
        c.poli(np.vstack([asse, sx[::-1]]), per(col, 1.08))
        c.poli(np.vstack([asse, dx[::-1]]), per(col, 0.86))
        c.linea(asse[:-6], costa, max(4, W * 0.14))
        for i in range(6, 54, 6):
            for lato in (sx, dx):
                c.linea([asse[i], asse[i + 3] * 0.35 + lato[i + 5] * 0.65], per(col, 1.3), 3)

    c = Cella(big, 0, 0)  # cavolo verza: foglia tonda, larga, con la costola bianca
    th = np.linspace(-math.pi, math.pi, 160, endpoint=False)
    r = (1 + 0.05 * np.sin(th * 11) + 0.035 * np.sin(th * 23 + 1)) * np.where(np.abs(th) > 2.8, 0.55, 1.0)
    pts = np.stack([256 + 228 * r * np.sin(th), 252 - 236 * r * np.cos(th)], 1)
    c.poli(pts, (96, 130, 92, 255))
    c.poli(np.stack([256 + 188 * r * np.sin(th), 248 - 196 * r * np.cos(th)], 1), (108, 142, 100, 255))
    c.linea([(256, 508), (256, 300), (252, 90)], (208, 220, 180, 255), 22)
    for k, (y, s) in enumerate([(420, -1), (400, 1), (330, -1), (300, 1), (230, -1), (200, 1), (140, -1), (130, 1)]):
        c.linea([(255, y), (256 + s * 90, y - 50), (256 + s * (170 - k * 6), y - 100)], (182, 202, 158, 255), 9 - k // 2)
    for _ in range(500):
        x, y = 256 + rg.normal(0, 90), 250 + rg.normal(0, 95)
        if c.strato.getpixel((int(np.clip(x, 0, 511)), int(np.clip(y, 0, 511))))[3] > 0:
            c.disco(x, y, rg.uniform(3, 8), rg.uniform(3, 7), tono((116, 150, 106), 0.12))
    c.chiudi()
    c = Cella(big, 1, 0)  # carciofo: foglia lunga, grigio-argento, a denti profondi
    for a, L in ((-0.5, 330), (0.45, 360), (0.0, 480)):
        frastagliata(c, 256, 510, a, L, 92, tono((124, 146, 116), 0.06), 4.5, 0.62, (176, 190, 160, 255))
    c.chiudi()
    c = Cella(big, 2, 0)  # finocchio: chioma a fili finissimi
    def filo(x, y, a, L, liv):
        x1, y1 = x + math.sin(a) * L, y - math.cos(a) * L
        c.linea([(x, y), (x1, y1)], tono((112, 146, 70), 0.14), 2 + liv)
        if liv > 0:
            for q in (0.35, 0.55, 0.75, 1.0):
                for s in (-1, 1):
                    filo(x + (x1 - x) * q, y + (y1 - y) * q, a + s * rg.uniform(0.3, 0.8) + rg.normal(0, 0.1), L * rg.uniform(0.34, 0.5), liv - 1)
    for a in (-0.55, -0.15, 0.2, 0.6):
        filo(256, 510, a, rg.uniform(300, 400), 2)
    c.chiudi()
    c = Cella(big, 3, 0)  # cima di rapa: foglie a lira, verde pieno
    for a, L in ((-0.65, 300), (0.6, 330), (-0.2, 420), (0.22, 440), (0.0, 480)):
        frastagliata(c, 256, 510, a, L, 74, tono((84, 128, 54), 0.1, 0.06), 2.5, 0.42, (160, 184, 110, 255))
    c.chiudi()
    c = Cella(big, 0, 1)  # lattuga: tenera e arricciata
    for a, L in ((-1.0, 250), (1.0, 260), (-0.55, 360), (0.55, 350), (-0.15, 440), (0.18, 450)):
        frastagliata(c, 256, 510, a, L, 118, tono((146, 176, 78), 0.1, 0.05), 3.0, 0.1, (196, 210, 150, 255), 0.12)
    c.chiudi()
    c = Cella(big, 1, 1)  # foglia ovale lucida: melanzana e peperone (il colore lo dà il vertice)
    c.linea([(256, 508), (256, 420)], (128, 140, 110, 255), 16)
    ovale(c, 256, 440, 0.0, 420, 150, (112, 138, 92, 255), 6)
    c.chiudi()
    c = Cella(big, 2, 1)  # anguria e melone: foglia a lobi profondi, grigio-verde
    c.linea([(256, 508), (256, 340)], (132, 144, 96, 255), 12)
    c.lobata(256, 330, 290, 0.0, (100, 130, 82, 255), lobi=(1.0, 0.82, 0.82, 0.66, 0.66), seno=0.3, nervo=1.5)
    c.chiudi()
    c = Cella(big, 3, 1)  # fava: foglioline a coppie lungo lo stelo
    c.linea([(256, 508), (250, 60)], (110, 140, 96, 255), 9)
    for i, y in enumerate((440, 350, 260, 170, 100)):
        for s in (-1, 1):
            c.foglia(252, y, s * rg.uniform(0.95, 1.2), 190 - i * 14, 52 - i * 3, tono((112, 144, 100), 0.1), 2, 0.2)
    c.foglia(250, 70, 0.0, 90, 30, (122, 156, 104, 255), 1)
    c.chiudi()
    # riga 2: pomodoro, zucchina, fiore di zucca (le stesse di basse.webp) e cicoria
    b = Image.open(os.path.join(QUI, "basse.webp")).convert("RGBA")
    for i in range(3):
        cella = b.crop((i * 256, 256, i * 256 + 256, 512)).resize((S, S), Image.LANCZOS)
        big.alpha_composite(cella, (i * S, 2 * S))
    cicoria(Cella(big, 3, 2))
    c = Cella(big, 0, 3)  # ombrella di geranio, bianca: il colore lo dà il vertice
    for i in range(30):
        a = i * 2.39996
        d = math.sqrt((i + 0.5) / 30)
        x, y = 256 + 182 * d * math.cos(a), 256 + 172 * d * math.sin(a)
        col = per((236, 232, 230), 0.82 + 0.22 * i / 30)
        g = rg.uniform(0, 1.25)
        petali = []
        for p in range(5):
            bb = g + p * 1.2566
            petali.append((x + 34 * math.cos(bb), y + 34 * math.sin(bb)))
        for px, py in petali:
            c.ombra([(px + 30 * math.cos(t), py + 30 * math.sin(t)) for t in np.linspace(0, 6.28, 12)], 0.18, (3, 5), 3)
            c.disco(px, py, 30, 29, per(col, 1.0 + 0.1 * rg.uniform(-1, 1)))
        c.disco(x, y, 11, 10, per(col, 0.62))
        c.disco(x, y, 5, 5, (232, 206, 120, 255))
    c.chiudi()
    c = Cella(big, 1, 3)  # foglia di geranio: tonda, smerlata, con l'anello scuro
    th = np.linspace(0, 2 * math.pi, 140, endpoint=False)
    r = (1 + 0.06 * np.abs(np.sin(th * 9))) * np.where(np.abs(np.angle(np.exp(1j * (th - math.pi)))) < 0.22, 0.25, 1.0)
    for k, col in ((240, (98, 128, 62)), (176, (70, 92, 48)), (132, (104, 132, 66))):
        c.poli(np.stack([256 + k * r * np.sin(th), 256 - k * r * np.cos(th)], 1), col + (255,))
    for i in range(9):
        a = (i - 4) * 0.62
        c.linea([(256, 456), (256 + 214 * math.sin(a), 256 - 214 * math.cos(a))], (140, 164, 100, 255), 5)
    c.chiudi()
    c = Cella(big, 2, 3)  # basilico: cuori di foglie lucide
    for i in range(34):
        a = i * 2.39996
        d = 150 * math.sqrt((i + 0.5) / 34)
        x, y = 256 + d * math.cos(a), 270 + d * math.sin(a)
        ovale(c, x, y, a + math.pi / 2 + rg.normal(0, 0.3), rg.uniform(96, 130), rg.uniform(40, 52), tono((84, 140, 46), 0.14, 0.06), 3, 0.3)
    c.chiudi()
    Cella.__init__(c, big, 3, 3); c.d.rectangle([0, 0, 511, 511], fill=(255, 255, 255, 255)); c.chiudi()
    salva(big, "orto.webp", (1024, 1024))


def ciuffo(c, cols, n, hmin, hmax, largo, sparso):
    """fili sottili a punta, ognuno con il suo piede (la base non è mai una riga dritta) e la sua piega"""
    for k in range(n):
        x0 = 256 + rg.normal(0, sparso); y0 = 510 - abs(rg.normal(0, 22)); h = rg.uniform(hmin, hmax)
        a = (x0 - 256) / 260 + rg.normal(0, 0.22); b = rg.normal(0, 90)
        t = np.linspace(0, 1, 12)
        xs = x0 + math.sin(a) * h * t + b * t * t
        ys = y0 - math.cos(a) * h * t + abs(b) * 0.5 * t * t
        col = tono(cols[k % len(cols)], 0.18)
        for i in range(11):
            c.linea([(xs[i], ys[i]), (xs[i + 1], ys[i + 1])], per(col, 0.85 + 0.35 * t[i]), largo * (1 - t[i]) + 1.5)


def basse():
    big = Image.new("RGBA", (4 * S, 2 * S), (0, 0, 0, 0))
    verdi = [(100, 110, 60), (122, 126, 70), (146, 140, 90), (90, 104, 62)]
    paglia = [(178, 156, 102), (158, 134, 86), (198, 178, 124), (132, 112, 72)]
    c = Cella(big, 0, 0); ciuffo(c, verdi, 110, 150, 480, 6, 80); c.chiudi()
    c = Cella(big, 1, 0); ciuffo(c, verdi, 170, 60, 300, 6, 110); c.chiudi()
    c = Cella(big, 2, 0)
    ciuffo(c, paglia, 80, 120, 390, 5, 80)
    for _ in range(14):
        x = 256 + rg.normal(0, 85); y = rg.uniform(40, 240); s = (x - 256) * 0.2 + rg.normal(0, 20)
        c.linea([(256 + rg.normal(0, 60), rg.uniform(440, 505)), (x - s * 0.4, (y + 470) / 2), (x + s, y)], (170, 148, 98, 255), 4)
        for j in range(6):
            c.disco(x + s + (j % 2 * 2 - 1) * 5 - j * s * 0.02, y + j * 11, 4, 9, tono((206, 184, 128), 0.12))
    c.chiudi()
    c = Cella(big, 3, 0)  # erbe a foglia larga, basse
    for i in range(46):
        a = rg.normal(0, 0.75); x = 256 + rg.normal(0, 80)
        c.foglia(x, 508 - rg.uniform(0, 60), a, rg.uniform(90, 200), rg.uniform(18, 32), tono((98, 114, 66), 0.2, 0.15), 2, 0.2)
    ciuffo(c, verdi, 60, 100, 280, 5, 100)
    c.chiudi()
    c = Cella(big, 0, 1)  # pomodoro: foglia composta, seghettata
    c.linea([(256, 505), (262, 300), (250, 60)], (122, 134, 76, 255), 10)
    for y, L in ((430, 180), (320, 210), (200, 170)):
        for s in (-1, 1):
            c.foglia(258, y, s * rg.uniform(0.9, 1.3), L, L * 0.27, tono((88, 114, 54), 0.14, 0.08), 3)
    for x, y in ((180, 390), (350, 270), (190, 190), (330, 420)):
        c.foglia(256, y + 30, math.atan2(x - 256, 60), 110, 34, tono((100, 124, 58), 0.14), 2)
    c.foglia(250, 110, 0.05, 110, 44, tono((106, 128, 60)), 2)
    c.chiudi()
    c = Cella(big, 1, 1)  # zucchina: foglia grande a lobi con macchie argentate
    c.linea([(256, 508), (256, 330)], (134, 146, 90, 255), 16)
    c.lobata(256, 318, 280, 0.0, (82, 108, 56, 255), lobi=(0.98, 0.96, 0.96, 0.82, 0.82), seno=0.68, nervo=1.55)
    for _ in range(70):
        x, y = 256 + rg.normal(0, 95), 250 + rg.normal(0, 85)
        if c.strato.getpixel((int(np.clip(x, 0, 511)), int(np.clip(y, 0, 511))))[3] > 0:
            c.disco(x, y, rg.uniform(4, 11), rg.uniform(3, 7), tono((136, 154, 108), 0.08))
    c.chiudi()
    c = Cella(big, 2, 1)  # fiore di zucca: stella gialla
    for k in range(5):
        a = k * 1.2566 - 0.3
        c.foglia(256, 256, a, 230, 78, tono((224, 162, 30), 0.08), 2, 0.25)
    c.disco(256, 256, 46, 46, (186, 112, 22, 255))
    c.chiudi()
    Cella.__init__(c, big, 3, 1); c.d.rectangle([0, 0, 511, 511], fill=(255, 255, 255, 255)); c.chiudi()
    salva(big, "basse.webp", (1024, 512))


def corteccia_ulivo(lato=512):
    """corteccia d'olivo: grigia e bruna, a placche allungate separate da solchi brevi e spezzati (niente righe
    continue, che da lontano paiono una zebra); si ripete senza cuciture. U gira attorno al tronco, V sale."""
    u, v = np.meshgrid(np.arange(lato) / lato, np.arange(lato) / lato)

    def onde(n, fx, fy, seme):
        r = np.random.default_rng(seme)
        s = np.zeros_like(u)
        for _ in range(n):
            a, b = int(r.integers(1, fx + 1)) * (1 if r.random() < 0.5 else -1), int(r.integers(0, fy + 1))
            s += np.sin(2 * math.pi * (a * u + b * v) + r.uniform(0, 6.3))
        return s / math.sqrt(n)

    def placche(nu, nv, seme):
        """rumore a celle che si ripete: distanza dal secondo centro meno dal primo (0 sul solco) e tono della cella"""
        r = np.random.default_rng(seme)
        cu = (u + onde(6, 3, 5, seme + 1) * 0.022 + onde(10, 9, 14, seme + 2) * 0.008) * nu
        cv = (v + onde(6, 4, 3, seme + 3) * 0.04) * nv
        f1, f2, tono = np.full_like(u, 9.0), np.full_like(u, 9.0), np.zeros_like(u)
        for j in range(nv):
            for i in range(nu):
                pu, pv, t = i + r.uniform(0.1, 0.9), j + r.uniform(0.1, 0.9), r.uniform(-1, 1)
                du = np.abs(np.mod(cu - pu + nu / 2, nu) - nu / 2)
                dv = np.abs(np.mod(cv - pv + nv / 2, nv) - nv / 2)
                d = np.sqrt(du * du + dv * dv)
                meglio = d < f1
                f2 = np.where(meglio, f1, np.minimum(f2, d))
                tono = np.where(meglio, t, tono)
                f1 = np.where(meglio, d, f1)
        return f2 - f1, tono

    grosse, tono = placche(12, 3, 11)
    fini, _ = placche(30, 9, 31)
    grana = onde(40, 60, 60, 5)
    solco = np.clip(grosse / 0.3, 0, 1) ** 0.6
    h = solco * 0.72 + np.clip(fini / 0.25, 0, 1) * 0.2 + onde(12, 14, 6, 7) * 0.05 + grana * 0.03
    h = (h - h.min()) / (h.max() - h.min())
    scuro, chiaro, muschio = np.array([78, 70, 58]), np.array([150, 144, 128]), np.array([110, 114, 90])
    col = scuro + (chiaro - scuro) * h[..., None]
    col *= 1 + (tono * 0.07 * solco)[..., None]
    m = np.clip(onde(7, 3, 4, 6) - 0.2, 0, 1)[..., None] * h[..., None]
    col = col * (1 - m * 0.6) + muschio * m * 0.6
    col *= 1 + (grana * 0.04)[..., None]
    Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).save(os.path.join(QUI, "corteccia_ulivo.webp"), quality=84, method=6)
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 5
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 5
    n = np.dstack([-dx, dy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(QUI, "corteccia_ulivo_n.webp"), quality=88, method=6)


foglie()
basse()
orto()
corteccia_ulivo()
print("foglie.webp, basse.webp, orto.webp e corteccia_ulivo scritte")
