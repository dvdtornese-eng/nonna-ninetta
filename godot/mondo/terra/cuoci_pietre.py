#!/usr/bin/env python3
"""La pietra dei muretti a secco, disegnata da zero (si ripete senza cuciture; un giro = 2 m di muro):

  materiali/muri/pietre.webp     colore 512 px: calcare chiaro, grigio e miele, buchi d'ombra con scaglie, pochi licheni
  materiali/muri/pietre-n.webp   512 px: normali in RGB (verso OpenGL), altezza delle pietre in A

Le pietre sono celle schiacciate a corsi irregolari, grandi e piccole, con gli angoli smussati (dove tre pietre
si toccano resta un buco, come nei muri a secco veri) e le facce di spacco: niente righe nere tutt'intorno, che
facevano il fango screpolato. Uso (da godot/): python3 mondo/terra/cuoci_pietre.py   (numpy e Pillow)
"""
import os
import numpy as np
from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
DEST = os.path.abspath(os.path.join(QUI, "../../materiali/muri"))
N = 768
SCHIACCIA = 1.6  # le pietre sono più larghe che alte
rg = np.random.default_rng(31)

FX = np.fft.fftfreq(N)
F = np.hypot(FX[None, :], FX[:, None])


def sfoca(v, sigma):
    """sfocatura gaussiana periodica (sigma in pixel)"""
    return np.real(np.fft.ifft2(np.fft.fft2(v) * np.exp(-2.0 * (np.pi * F * sigma) ** 2)))


def rumore(grana, seme):
    """rumore periodico fra -1 e 1 (grana = pixel di una macchia)"""
    r = np.random.default_rng(seme).normal(size=(N, N))
    filtro = np.exp(-(F * grana) ** 2 * 2.0)
    filtro[0, 0] = 0
    v = np.real(np.fft.ifft2(np.fft.fft2(r) * filtro))
    return v / (np.abs(v).max() + 1e-9)


def liscia(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def semi():
    """(x, y, peso): le pietre a corsi di altezza diversa, con qualche pietrone e qualche zeppa"""
    out = []
    y = 0.0
    alte = rg.uniform(0.65, 1.45, 8)
    alte /= alte.sum()
    for a in alte:
        x = rg.uniform(0, 1)
        larghe = rg.uniform(0.45, 1.7, int(rg.integers(5, 8)))
        larghe /= larghe.sum()
        for l in larghe:
            # le larghe pesano di più: diventano pietroni che mordono i corsi vicini
            peso = (l - 0.17) * 0.012 + rg.uniform(-0.0008, 0.0012)
            out.append(((x + l / 2) % 1, (y + a / 2 + rg.uniform(-0.025, 0.025)) % 1, peso))
            x += l
        y += a
    for _ in range(46):
        out.append((rg.uniform(), rg.uniform(), -0.0016))
    return out


def celle(S, gx, gy):
    """per ogni punto: la pietra, la distanza dal suo bordo e il centro"""
    tutti = [(x + i, y + j, w, k) for k, (x, y, w) in enumerate(S) for i in (-1, 0, 1) for j in (-1, 0, 1)]
    d1 = np.full((N, N), 1e9)
    ax = np.zeros((N, N))
    ay = np.zeros((N, N))
    chi = np.zeros((N, N), int)
    for x, y, w, k in tutti:
        d = (gx - x) ** 2 + ((gy - y) * SCHIACCIA) ** 2 - w
        m = d < d1
        d1[m] = d[m]
        ax[m] = x
        ay[m] = y
        chi[m] = k
    bordo = np.full((N, N), 1e9)
    for x, y, w, k in tutti:
        d = (gx - x) ** 2 + ((gy - y) * SCHIACCIA) ** 2 - w
        lun = np.hypot(x - ax, (y - ay) * SCHIACCIA)
        m = lun > 1e-6
        v = np.where(m, (d - d1) / (2 * np.where(m, lun, 1)), 1e9)
        bordo = np.minimum(bordo, v)
    return chi, bordo, ax, ay


def main():
    os.makedirs(DEST, exist_ok=True)
    gy, gx = np.mgrid[0:N, 0:N] / N
    # i bordi non sono righelli: una piega larga, una media e appena un filo di grana. Con le scheggiature
    # fini e marcate, al sole il muro pareva fatto di schegge piatte
    gx = gx + rumore(40, 1) * 0.022 + rumore(14, 18) * 0.006 + rumore(5, 2) * 0.0012
    gy = gy + rumore(40, 3) * 0.018 + rumore(14, 19) * 0.005 + rumore(5, 4) * 0.001
    S = semi()
    chi, bordo, ax, ay = celle(S, gx, gy)

    # la sagoma: fuga stretta e poi gli angoli smussati (la sfocatura li arrotonda e allarga gli incroci)
    fuga = 0.0050 + 0.0032 * np.clip(rumore(34, 5) * 0.9 + 0.5, 0, 1)
    secca = (bordo > fuga).astype(float)
    tonda = sfoca(secca, 6.0) + rumore(7, 6) * 0.035 + rumore(3, 7) * 0.012
    dentro = liscia(tonda, 0.50, 0.67)

    # l'altezza: un cuscino bombato, appena tagliato da due o tre facce di spacco, ogni pietra sporge a modo suo
    quanti = len(S)
    caso = rg.uniform(size=(quanti, 8))
    cuscino = np.clip((sfoca(dentro, 24.0) - 0.22) / 0.76, 0, 1) ** 0.55
    dx, dy = (gx - ax), (gy - ay)
    facce = np.full((N, N), 1e9)
    for k in range(3):
        ang = rg.uniform(0, 2 * np.pi, quanti)
        pend = rg.uniform(1.0, 4.0, quanti)
        quota = rg.uniform(0.95, 1.22, quanti)
        piano = quota[chi] - pend[chi] * (np.cos(ang[chi]) * dx + np.sin(ang[chi]) * dy)
        facce = np.minimum(facce, piano)
    alta = 0.72 + 0.28 * caso[chi, 0]
    h = alta * np.minimum(0.22 + 0.86 * cuscino, facce) + rumore(18, 8) * 0.07 + rumore(5, 9) * 0.03

    # in fondo ai buchi: ombra e scaglie infilate
    s2 = [(x, y, 0.0) for x, y in rg.uniform(size=(230, 2))]
    chi2, bordo2, _, _ = celle(s2, gx, gy)
    caso2 = rg.uniform(size=(len(s2), 2))
    scaglia = liscia(bordo2, 0.002, 0.006) * (caso2[chi2, 0] > 0.55)
    h_fuga = 0.16 + scaglia * (0.14 + 0.16 * caso2[chi2, 1])
    h = np.clip(h_fuga + (h - h_fuga) * dentro, 0, 1)

    # il colore: calcare del Salento, bianco sporco, crema, miele, grigio di pioggia
    toni = np.array([(208, 200, 180), (192, 186, 171), (214, 196, 158), (181, 174, 157),
                     (224, 217, 199), (170, 165, 150), (201, 180, 142)], float)
    quale = (caso[chi, 3] * len(toni)).astype(int)
    c = toni[quale] * (0.92 + 0.16 * caso[chi, 4])[..., None]
    c *= (1 + rumore(30, 10) * 0.12 + rumore(9, 11) * 0.09)[..., None]
    c *= (1 + np.clip(rumore(2.4, 12), -0.6, 0.6) * 0.14)[..., None]  # grana
    buchi = liscia(rumore(4.5, 13), 0.4, 0.7)
    c *= (1 - 0.22 * buchi)[..., None]
    # patina grigia delle piogge, a chiazze, più su certe pietre
    macchie = liscia(rumore(20, 20) + rumore(48, 21) * 0.6, 0.15, 0.75)
    c += (np.array((128, 125, 112), float) - c) * (macchie * (0.2 + 0.6 * caso[chi, 5]))[..., None]
    # lo spigolo in alto prende luce, quello in basso resta in ombra: il volume si legge anche di lontano
    su = np.clip(np.roll(dentro, 9, 0) - np.roll(dentro, -9, 0), -1, 1)  # >0 in basso alla pietra
    su = sfoca(su, 3.0)
    c *= (1.0 - 0.26 * np.clip(su, 0, 1) + 0.16 * np.clip(-su, 0, 1))[..., None]
    c *= (0.64 + 0.36 * cuscino)[..., None]
    # licheni: chiazze piccole e nette, bianche o giallo ocra
    lic = np.clip((rumore(10, 14) * 0.7 + rumore(3.5, 15) * 0.5 - 0.55) * 5, 0, 1)
    giallo = rumore(90, 16) > 0.22
    colore_lic = np.where(giallo[..., None], np.array((190, 158, 80), float), np.array((226, 224, 208), float))
    c += (colore_lic - c) * (lic * dentro * 0.7)[..., None]

    # i buchi: ombra calda (mai nera, mai una riga netta), scaglie di pietra chiara sul fondo
    fondo = np.array((92, 80, 61), float) * (1 + rumore(3, 17) * 0.3)[..., None]
    pietrina = np.array((158, 146, 122), float) * (0.85 + 0.3 * caso2[chi2, 1])[..., None]
    fondo = fondo + (pietrina - fondo) * (scaglia * 0.8)[..., None]
    # appena sotto una pietra il buco è più scuro (la pietra sopra fa ombra)
    ombra = sfoca(np.roll(dentro, 10, 0), 4.0)
    fondo *= (1.0 - 0.28 * ombra)[..., None]
    c = fondo + (c - fondo) * dentro[..., None]

    colore = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8), "RGB").resize((512, 512), Image.LANCZOS)
    colore.save(os.path.join(DEST, "pietre.webp"), quality=84, method=6)

    # normali: dalla pendenza dell'altezza (verso OpenGL: il verde punta in su nell'immagine)
    hs = np.asarray(Image.fromarray((h * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS), float) / 255
    forza = 6.5
    ddx = (np.roll(hs, -1, 1) - np.roll(hs, 1, 1)) * forza
    ddy = (np.roll(hs, -1, 0) - np.roll(hs, 1, 0)) * forza
    n = np.stack([-ddx, ddy, np.ones_like(ddx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    rgba = np.concatenate([(n * 0.5 + 0.5) * 255, (hs * 255)[..., None]], -1)
    Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(DEST, "pietre-n.webp"), quality=86, method=6, exact=True)
    for f in ("pietre.webp", "pietre-n.webp"):
        print(f, os.path.getsize(os.path.join(DEST, f)) // 1024, "KB")


if __name__ == "__main__":
    main()
