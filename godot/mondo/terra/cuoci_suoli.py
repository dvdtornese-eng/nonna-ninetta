#!/usr/bin/env python3
"""I quattro suoli del gioco Godot, disegnati da zero (nessuna immagine di terzi): terra rossa zollosa con poche
pietre, prato secco, chianche di calcare a corsi irregolari con fughe sottili, sterrato. Si ripetono senza cuciture.

  modelli/tex/suolo-0.webp … suolo-3.webp    colore (RGB) + altezza (A), 512 px
  modelli/tex/suolo-l0.webp … suolo-l3.webp  lo stesso a 256 px (qualità leggera)
  modelli/tex/suolo-n01.webp, suolo-n23.webp normali di due suoli per immagine (RG = primo, BA = secondo)

Nasce da app-sorgenti/nonna-ninetta-3d/tessiture.py (che resta per il gioco three.js), senza scipy.
Uso (da godot/): python3 mondo/terra/cuoci_suoli.py [anteprima.png]   (numpy e Pillow)
"""
import os
import sys
import numpy as np
from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
DEST = os.path.abspath(os.path.join(QUI, "../../modelli/tex"))
N = 512
R = np.random.default_rng
FX = np.fft.fftfreq(N) * N
F = np.hypot(*np.meshgrid(FX, FX))


def fbm(seed, beta=2.0, fmin=1.0):
    """rumore frattale periodico (spettro 1/f^beta), media 0 e deviazione 1"""
    w = R(seed).standard_normal((N, N))
    f = F.copy()
    f[0, 0] = 1
    a = np.real(np.fft.ifft2(np.fft.fft2(w) * np.where(f < fmin, 0, f ** (-beta / 2))))
    return (a - a.mean()) / a.std()


def sfoca(v, sigma):
    return np.real(np.fft.ifft2(np.fft.fft2(v) * np.exp(-2.0 * (np.pi * F / N * sigma) ** 2)))


def voronoi(seed, celle):
    """celle di Voronoi periodiche: distanza al punto più vicino, al secondo, e indice della cella"""
    rg = R(seed)
    px = rg.random((celle, celle))
    pz = rg.random((celle, celle))
    u = (np.arange(N) + 0.5) / N * celle
    U, V = np.meshgrid(u, u)
    cu, cv = np.floor(U).astype(int), np.floor(V).astype(int)
    d1 = np.full((N, N), 1e9)
    d2 = np.full((N, N), 1e9)
    idc = np.zeros((N, N), int)
    for dz in range(-2, 3):
        for dx in range(-2, 3):
            i, k = (cu + dx) % celle, (cv + dz) % celle
            d = np.hypot(cu + dx + px[k, i] - U, cv + dz + pz[k, i] - V)
            m = d < d1
            d2 = np.where(m, d1, np.minimum(d2, d))
            idc = np.where(m, k * celle + i, idc)
            d1 = np.where(m, d, d1)
    return d1, d2, idc


def sl(x, a, b):
    return np.clip((x - a) / (b - a), 0, 1)


def pietre(seed, celle, quota, warp=None):
    """sassi spigolosi: alcune celle di Voronoi diventano pietre, a cupola dal bordo; e il tono di ognuna"""
    d1, d2, idc = voronoi(seed, celle)
    rg = R(seed + 100)
    scelta = rg.random(celle * celle) < quota
    tono = rg.uniform(-1, 1, celle * celle)
    m = scelta[idc]
    h = np.where(m, sl(d2 - d1, 0.05, 0.45) ** 0.6, 0.0)
    return h, np.where(m, tono[idc], 0.0)


def colore(base, *strati):
    c = np.broadcast_to(np.array(base, float), (N, N, 3)).copy()
    for col, w in strati:
        c = c * (1 - w[..., None]) + np.array(col, float) * w[..., None]
    return c


def mescola(c, colore_sopra, w):
    return c * (1 - w[..., None]) + colore_sopra * w[..., None]


def normali(h, forza):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * forza
    dz = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * forza
    n = np.stack([-dx, dz, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n


def terra_rossa():
    """la terra del Salento appena zappata: zolle di più misure, pochi sassi piccoli impolverati di rosso"""
    n1, n2, n3 = fbm(1, 2.2), fbm(2, 1.6, 4), fbm(3, 1.0, 30)
    d1, d2, idz = voronoi(4, 14)
    e1, e2, _ = voronoi(8, 36)
    zolle = sl(d2 - d1, 0.0, 0.5) * sl(1.0 - d1, 0.1, 0.9)
    grumi = sl(e2 - e1, 0.0, 0.4) * sl(n2, -1.0, 1.0)
    p1, t1 = pietre(5, 24, 0.035)
    p2, t2 = pietre(6, 70, 0.05)
    pie = np.maximum(p1, p2 * 0.7)
    tp = np.where(p1 >= p2 * 0.7, t1, t2)
    h = 0.42 * zolle + 0.22 * grumi + 0.10 * n2 + 0.022 * n3 + 0.5 * pie
    c = colore((0.43, 0.205, 0.12),
               ((0.36, 0.16, 0.095), sl(n1, 0.2, 1.6) * 0.8), ((0.52, 0.28, 0.165), sl(-n1, 0.3, 1.8) * 0.7),
               ((0.28, 0.12, 0.075), (1 - sl(zolle + grumi * 0.5, 0.0, 0.55)) * 0.55),
               ((0.56, 0.33, 0.2), sl(zolle * 0.7 + n3 * 0.12, 0.45, 0.95) * 0.5),
               ((0.58, 0.36, 0.23), sl(n3, 1.3, 2.8) * 0.5))
    pc = np.array([0.66, 0.54, 0.41])[None, None, :] * (1 + 0.1 * tp[..., None]) * (0.85 + 0.15 * sl(n3, -2, 2)[..., None])
    pc = mescola(pc, np.array([0.48, 0.25, 0.16]), sl(n2, -0.2, 1.6) * 0.7)  # impolverati
    c = mescola(c, pc, sl(pie, 0.05, 0.35))
    return c, h, normali(sfoca(h, 0.8), 7)


def prato():
    """prato secco: tanti fili d'erba verdi e color paglia su terra scura, a chiazze"""
    n1, n2, n3 = fbm(11, 2.0), fbm(12, 1.2, 8), fbm(13, 0.8, 40)
    rg = R(14)
    erba = np.zeros((N, N))
    ec = np.zeros((N, N))
    dens = sl(n1, -1.0, 0.6)
    for _ in range(17000):
        cx, cz = rg.random(2) * N
        if rg.random() > 0.3 + 0.7 * dens[int(cz) % N, int(cx) % N]:
            continue
        lun = rg.uniform(3, 11)
        a = rg.uniform(0, np.pi * 2)
        k = rg.random()
        for t in np.linspace(0, 1, 6):
            x = int(cx + np.cos(a) * lun * t) % N
            z = int(cz + np.sin(a) * lun * t) % N
            v = 1 - t * 0.6
            if v > erba[z, x]:
                erba[z, x] = v
                ec[z, x] = k
    erba = np.maximum.reduce([erba, np.roll(erba, 1, 0), np.roll(erba, 1, 1)])
    erba = np.clip(erba * 1.2, 0, 1)
    pie, _ = pietre(15, 46, 0.008)
    h = 0.10 * n2 + 0.7 * erba + 0.4 * pie + 0.04 * n3
    verdi = erba * (ec < 0.5)
    paglia = erba * (ec >= 0.5)
    c = colore((0.30, 0.235, 0.14), ((0.25, 0.19, 0.11), sl(n2, 0, 1.5)),
               ((0.34, 0.43, 0.15), verdi), ((0.64, 0.56, 0.32), paglia),
               ((0.27, 0.38, 0.11), sl(n1, 0.6, 1.8) * 0.7 * erba), ((0.55, 0.49, 0.37), sl(pie, 0.1, 0.4)))
    c *= (0.9 + 0.1 * sl(n3, -2, 2)[..., None])
    return c, h, normali(h, 5)


def chianche():
    """chianche dell'aia: lastre di calcare a corsi di altezza diversa, larghezze molto varie, spigoli smussati e
    fughe strette di terra chiara; qualche lastra spaccata. Un giro = 4 m."""
    rg = R(41)
    n1, n2, n3 = fbm(22, 2.2, 2), fbm(23, 1.0, 20), fbm(24, 0.6, 60)
    wx, wz = fbm(25, 2.3, 3) * 2.6 + fbm(28, 1.0, 16) * 0.8, fbm(26, 2.3, 3) * 2.6 + fbm(29, 1.0, 16) * 0.8
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    U, V = (xx + wx) % N, (yy + wz) % N
    alte = rg.uniform(0.6, 1.4, 7)
    fil = np.concatenate([[0], np.cumsum(alte / alte.sum() * N)])
    fil[-1] = N
    riga = np.clip(np.searchsorted(fil, V, side="right") - 1, 0, len(alte) - 1)
    idl = np.zeros((N, N), int)
    dbor = np.zeros((N, N))
    lx = np.zeros((N, N))
    lz = np.zeros((N, N))
    for i in range(len(alte)):
        z0, z1 = fil[i], fil[i + 1]
        larghe = []
        while sum(larghe) < N:
            larghe.append(rg.uniform(48, 92) if rg.random() < 0.3 else rg.uniform(90, 185))
        larghe = np.array(larghe) / sum(larghe) * N
        x0 = rg.uniform(0, N)
        xs = x0 + np.concatenate([[0], np.cumsum(larghe)])
        m = riga == i
        Ur = (U - x0) % N + x0
        j = np.clip(np.searchsorted(xs, Ur, side="right") - 1, 0, len(larghe) - 1)
        a, b = np.take(xs, j), np.take(xs, j + 1)
        dx = np.minimum(Ur - a, b - Ur)
        dz = np.minimum(V - z0, z1 - V)
        r = 9.0
        ex, ez = np.maximum(r - dx, 0), np.maximum(r - dz, 0)
        d = np.minimum(np.minimum(dx, dz), r - np.hypot(ex, ez))
        dbor = np.where(m, d, dbor)
        idl = np.where(m, i * 100 + j, idl)
        lx = np.where(m, (Ur - (a + b) * 0.5) / N, lx)
        lz = np.where(m, (V - (z0 + z1) * 0.5) / N, lz)
    ids, inv = np.unique(idl, return_inverse=True)
    inv = inv.reshape(N, N)
    caso = rg.uniform(size=(len(ids), 6))
    tono = caso[inv, 0] * 2 - 1
    usura = caso[inv, 1] ** 3
    # ogni lastra pende un filo di suo: la luce radente le distingue senza righe nere
    pende = (caso[inv, 2] - 0.5) * lx * 1.1 + (caso[inv, 3] - 0.5) * lz * 1.6
    lastra = sl(dbor, 0.8, 4.0)
    giunto = 1 - sl(dbor, 0.3, 1.9)
    # crepe: in qualche lastra un taglio di sbieco
    ang = caso[inv, 4] * np.pi
    crepa = 1 - sl(np.abs(lx * np.cos(ang) + lz * np.sin(ang) + fbm(30, 2.0, 6) * 0.006), 0.0008, 0.0032)
    crepa *= (caso[inv, 5] > 0.8) * lastra
    h = 0.55 * lastra ** 0.5 + pende * lastra + 0.04 * n2 * lastra + 0.006 * n3 - 0.09 * sl(n1, 1.0, 2.2) * lastra - 0.2 * crepa
    base = np.array([0.745, 0.705, 0.61])[None, None, :] * (1 + 0.055 * tono[..., None] - 0.1 * usura[..., None])
    base += np.array([0.022, 0.004, -0.028]) * tono[..., None]
    base *= (0.92 + 0.08 * sl(n2, -2, 2)[..., None])
    base *= (0.94 + 0.06 * sl(dbor, 2, 14)[..., None])
    buchini = sl(fbm(32, 0.4, 50), 1.7, 2.6) * lastra  # la pietra leccese e il calcare sono bucherellati
    base *= (1 - 0.2 * buchini)[..., None]
    sporco = np.clip(sl(n1, 0.4, 2.0) * 0.45 + (1 - sl(dbor, 2, 11)) * 0.2 * sl(n2, -1.0, 1.0), 0, 1)
    c = mescola(base, np.array([0.55, 0.47, 0.33]), sporco)
    lich = sl(fbm(27, 1.4, 12), 1.7, 2.5) * lastra
    c = mescola(c, np.array([0.56, 0.57, 0.47]), lich * 0.45)
    c = mescola(c, np.array([0.42, 0.35, 0.25]), crepa * 0.8)
    erbetta = sl(fbm(33, 1.6, 5), 0.9, 1.8)
    gc = mescola(np.broadcast_to(np.array([0.55, 0.47, 0.33]), (N, N, 3)), np.array([0.38, 0.41, 0.18]), erbetta)
    gc = gc * (0.82 + 0.3 * sl(n3, -2, 2)[..., None])
    c = mescola(c, gc, giunto)
    return c, np.clip(sfoca(h, 1.2), 0, 1), normali(sfoca(h, 0.9), 6)


def sterrato():
    """terra battuta chiara con ghiaia minuta"""
    n1, n2, n3 = fbm(31, 2.0, 1), fbm(32, 1.2, 10), fbm(33, 0.5, 80)
    g1, t1 = pietre(34, 96, 0.09)
    g2, t2 = pietre(35, 40, 0.035)
    gh = np.maximum(g1 * 0.7, g2)
    tg = np.where(g1 * 0.7 >= g2, t1, t2)
    h = 0.14 * n2 + 0.55 * gh + 0.018 * n3
    c = colore((0.62, 0.50, 0.355), ((0.53, 0.40, 0.27), sl(n1, 0, 1.6) * 0.8),
               ((0.69, 0.585, 0.43), sl(-n1, 0.3, 1.8) * 0.6), ((0.46, 0.34, 0.23), sl(n2, 0.8, 2.2) * 0.45))
    gcol = np.array([0.69, 0.62, 0.49])[None, None, :] * (1 + 0.12 * tg[..., None])
    c = mescola(c, gcol, sl(gh, 0.05, 0.4) * 0.85)
    c *= (0.92 + 0.08 * sl(n3, -2, 2)[..., None])
    return c, h, normali(sfoca(h, 0.6), 5)


def main():
    suoli = [terra_rossa(), prato(), chianche(), sterrato()]
    for i, (c, h, _) in enumerate(suoli):
        h = 0.06 + 0.94 * (h - h.min()) / (h.max() - h.min())  # mai alfa zero: qualche browser perderebbe il colore
        rgb8 = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8), "RGB")
        a8 = Image.fromarray((h * 255).astype(np.uint8), "L")
        Image.merge("RGBA", (*rgb8.split(), a8)).save(os.path.join(DEST, f"suolo-{i}.webp"), quality=78,
                                                     alpha_quality=100 if i == 2 else 85, method=6)
        Image.merge("RGBA", (*rgb8.resize((256, 256), Image.LANCZOS).split(), a8.resize((256, 256), Image.LANCZOS))).save(
            os.path.join(DEST, f"suolo-l{i}.webp"), quality=80, alpha_quality=85, method=6)
    for a, b in ((0, 1), (2, 3)):
        pk = np.concatenate([suoli[a][2][..., :2], suoli[b][2][..., :2]], -1) * 0.5 + 0.5
        Image.fromarray((pk * 255).astype(np.uint8), "RGBA").save(os.path.join(DEST, f"suolo-n{a}{b}.webp"),
                                                                quality=80, alpha_quality=80, method=6)
    if len(sys.argv) > 1:
        luce = np.array([-0.5, 0.5, 0.7])
        luce /= np.linalg.norm(luce)
        W = Image.new("RGB", (1024, 1024))
        for i, (c, _, n) in enumerate(suoli):
            t = np.clip(c * (0.35 + 0.78 * np.clip(n @ luce, 0, 1))[..., None], 0, 1)
            W.paste(Image.fromarray((t * 255).astype(np.uint8)), ((i % 2) * 512, (i // 2) * 512))
        W.save(sys.argv[1])


if __name__ == "__main__":
    main()
