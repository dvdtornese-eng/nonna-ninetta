#!/usr/bin/env python3
"""La pietra dei muretti a secco, disegnata da zero (si ripete senza cuciture; un giro = 2 m di muro):

  materiali/muri/pietre.webp     colore 512 px: calcare chiaro, grigio e miele, fughe di terra, pochi licheni
  materiali/muri/pietre-n.webp   512 px: normali in RGB (verso OpenGL), altezza delle pietre in A

Le pietre sono celle di Voronoi schiacciate (spigoli netti, come la pietra spaccata), a file irregolari, con le
«zeppe» piccole infilate nelle fughe. Uso (da godot/): python3 mondo/terra/cuoci_pietre.py   (numpy e Pillow)
"""
import os
import numpy as np
from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
DEST = os.path.abspath(os.path.join(QUI, "../../materiali/muri"))
N = 768
SCHIACCIA = 1.55  # le pietre sono più larghe che alte
rg = np.random.default_rng(17)


def rumore(n, grana, seme):
    """rumore periodico fra -1 e 1 (grana = pixel di una macchia)"""
    r = np.random.default_rng(seme).normal(size=(n, n))
    f = np.hypot(np.fft.fftfreq(n)[None, :], np.fft.fftfreq(n)[:, None])
    filtro = np.exp(-(f * grana) ** 2 * 2.0)
    filtro[0, 0] = 0
    v = np.real(np.fft.ifft2(np.fft.fft2(r) * filtro))
    return v / (np.abs(v).max() + 1e-9)


def semi():
    """(x, y, peso, tipo): le pietre grosse a file e le zeppe piccole"""
    out = []
    y, righe = 0.0, 0
    alte = rg.uniform(0.72, 1.3, 11)
    alte *= 1.0 / alte.sum()
    for a in alte:
        x0 = rg.uniform(0, 1)
        larghe = rg.uniform(0.6, 1.5, int(rg.integers(6, 9)))
        larghe *= 1.0 / larghe.sum()
        x = x0
        for l in larghe:
            out.append(((x + l / 2) % 1, (y + a / 2 + rg.uniform(-0.012, 0.012)) % 1, rg.uniform(-0.0004, 0.0009), 0))
            x += l
        y += a
        righe += 1
    for _ in range(70):
        out.append((rg.uniform(), rg.uniform(), -0.0011, 1))
    return out


def main():
    os.makedirs(DEST, exist_ok=True)
    gy, gx = np.mgrid[0:N, 0:N] / N
    # i bordi non sono righelli: una piega larga e una scheggiatura fine
    gx = gx + rumore(N, 40, 1) * 0.022 + rumore(N, 14, 18) * 0.009 + rumore(N, 6, 2) * 0.004
    gy = gy + rumore(N, 40, 3) * 0.018 + rumore(N, 14, 19) * 0.007 + rumore(N, 6, 4) * 0.0032
    S = semi()
    tutti = [(x + i, y + j, w, t, k) for k, (x, y, w, t) in enumerate(S) for i in (-1, 0, 1) for j in (-1, 0, 1)]

    d1 = np.full((N, N), 1e9)
    ax = np.zeros((N, N)); ay = np.zeros((N, N)); aw = np.zeros((N, N))
    chi = np.zeros((N, N), int)
    for x, y, w, t, k in tutti:
        d = (gx - x) ** 2 + ((gy - y) * SCHIACCIA) ** 2 - w
        m = d < d1
        d1[m] = d[m]; ax[m] = x; ay[m] = y; aw[m] = w; chi[m] = k
    # distanza dal bordo della propria pietra: la più vicina delle mediatrici
    bordo = np.full((N, N), 1e9)
    for x, y, w, t, k in tutti:
        d = (gx - x) ** 2 + ((gy - y) * SCHIACCIA) ** 2 - w
        lun = np.hypot(x - ax, (y - ay) * SCHIACCIA)
        m = lun > 1e-6
        v = np.where(m, (d - d1) / (2 * np.where(m, lun, 1)), 1e9)
        bordo = np.minimum(bordo, v)

    quanti = len(S)
    zeppa = np.array([s[3] for s in S])[chi]
    caso = rg.uniform(size=(quanti, 6))
    fuga = 0.0009 + 0.0038 * np.clip(rumore(N, 34, 5) * 0.8 + 0.45, 0, 1)    # fughe strette, ora chiuse ora più aperte
    dentro = np.clip((bordo - fuga) / 0.0034, 0, 1)        # 0 nella fuga, 1 sulla pietra (bordo netto, non seghettato)
    bombato = np.clip((bordo - fuga) / 0.030, 0, 1)
    bombato = 1 - (1 - bombato) ** 2

    # l'altezza: ogni pietra sporge a modo suo, inclinata, con qualche faccia di spacco
    alta = 0.62 + 0.3 * caso[chi, 0] - 0.1 * zeppa
    inclina = (caso[chi, 1] - 0.5) * (gx - ax) * 3.2 + (caso[chi, 2] - 0.5) * (gy - ay) * 4.5
    spacco = np.abs(rumore(N, 22, 6)) * 0.1 + rumore(N, 5, 7) * 0.03
    h = (alta + inclina) * (0.55 + 0.45 * bombato) + spacco
    h_fuga = 0.24 + 0.14 * np.clip(rumore(N, 6, 8), 0, 1)     # in fondo alle fughe ci sono scaglie e terra: non sono crepe profonde
    h = np.clip(h_fuga + (h - h_fuga) * dentro, 0, 1)

    # il colore: calcare bianco sporco, grigio di pioggia, miele
    toni = np.array([(196, 188, 168), (168, 164, 152), (206, 190, 152), (182, 176, 162), (214, 208, 192), (150, 146, 136)], float)
    quale = (caso[chi, 3] * len(toni)).astype(int)
    c = toni[quale] * (0.9 + 0.2 * caso[chi, 4])[..., None]
    c *= (1 + rumore(N, 26, 9) * 0.13 + rumore(N, 7, 10) * 0.08)[..., None]
    c *= (1 + np.clip(rumore(N, 2.2, 11), -0.6, 0.6) * 0.1)[..., None]     # grana
    buchi = np.clip((rumore(N, 4, 12) - 0.42) * 4, 0, 1)
    c *= (1 - 0.32 * buchi)[..., None]
    c *= (0.8 + 0.2 * np.clip((bordo - fuga) / 0.017, 0, 1))[..., None]  # lo spigolo sporco e in ombra
    macchie = np.clip(rumore(N, 16, 20) * 1.6 - 0.25, 0, 1) * 0.55 + np.clip(rumore(N, 46, 21) * 1.4 - 0.2, 0, 1) * 0.35
    c = c + (np.array((108, 104, 92), float) - c) * (macchie * (0.35 + 0.65 * caso[chi, 5]))[..., None]   # la patina grigia delle piogge
    # sotto ogni pietra l'ombra di quella sopra, in cima la luce: il muro ha volume anche da lontano
    giu = np.clip((gy - ay) / 0.055, -1, 1)
    c *= (1.0 - 0.17 * giu)[..., None]
    # licheni: chiazze piccole e nette, bianche o giallo ocra
    lic = np.clip((rumore(N, 9, 13) * 0.7 + rumore(N, 3, 14) * 0.5 - 0.6) * 6, 0, 1)
    giallo = rumore(N, 80, 15) > 0.25
    colore_lic = np.where(giallo[..., None], np.array((186, 152, 70), float), np.array((218, 216, 198), float))
    c = c + (colore_lic - c) * (lic * dentro * 0.75)[..., None]
    # nelle fughe ombra calda e, a tratti, scaglie chiare e terra (mai righe nere: sembrava fango screpolato)
    terra = np.array((112, 96, 72), float) + (np.array((178, 160, 126), float) - (112, 96, 72)) * np.clip(rumore(N, 20, 16) * 1.3 - 0.1, 0, 1)[..., None]
    terra *= (1 + rumore(N, 3, 17) * 0.25)[..., None]
    c = terra + (c - terra) * dentro[..., None]
    colore = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8), "RGB").resize((512, 512), Image.LANCZOS)
    colore.save(os.path.join(DEST, "pietre.webp"), quality=86, method=6)

    # normali: dalla pendenza dell'altezza (verso OpenGL: il verde punta in su nell'immagine)
    hs = np.asarray(Image.fromarray((h * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS), float) / 255
    forza = 4.6
    dx = (np.roll(hs, -1, 1) - np.roll(hs, 1, 1)) * forza
    dy = (np.roll(hs, -1, 0) - np.roll(hs, 1, 0)) * forza
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    rgba = np.concatenate([(n * 0.5 + 0.5) * 255, (hs * 255)[..., None]], -1)
    Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(DEST, "pietre-n.webp"), quality=88, method=6, exact=True)
    for f in ("pietre.webp", "pietre-n.webp"):
        print(f, os.path.getsize(os.path.join(DEST, f)) // 1024, "KB")


if __name__ == "__main__":
    main()
