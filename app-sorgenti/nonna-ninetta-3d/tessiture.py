"""4 · Le quattro tessiture del suolo, generate da zero (rumore periodico e celle di Voronoi), quindi senza licenze
di terzi: terra rossa con le pietre bianche del Salento, prato secco, chianche di pietra leccese, sterrato.
Ogni tessitura si ripete senza cuciture. Uscita (nella cartella dei modelli):
  suolo-0.webp … suolo-3.webp   colore (RGB) + altezza (A), 512 px
  suolo-l0.webp … suolo-l3.webp lo stesso a 256 px, per la qualità leggera
  suolo-n01.webp, suolo-n23.webp  normali di due suoli per immagine (RG = primo, BA = secondo)
  python3 tessiture.py <cartella> [anteprima.png]
"""
import sys, os
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rumore import *
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
T, H, NO = [], [], []
from scipy import ndimage
# 0 · terra rossa: zolle, pietre calcaree spigolose mezze sepolte, qualche paglia
n1, n2, n3 = fbm(1, 2.2), fbm(2, 1.6, 4), fbm(3, 1.0, 30)
d1, d2, _ = voronoi(4, 12); zolle = sl(d2 - d1, 0.0, 0.4)
p1, t1 = pietre(5, 26, 0.10); p2, t2 = pietre(6, 64, 0.08)
sep = sl(fbm(7, 1.8, 3), -0.6, 0.9)                     # dove le pietre affiorano di più
pie = np.maximum(p1 * sep, p2 * (0.4 + 0.6 * sep)); tp = np.where(p1 * sep >= p2 * (0.4 + 0.6 * sep), t1, t2)
h = 0.30 * zolle + 0.10 * n2 + 0.05 * n3 + 0.6 * pie
c = colore((0.40, 0.18, 0.11), ((0.31, 0.13, 0.08), sl(n1, 0.2, 1.6) * 0.8), ((0.50, 0.26, 0.16), sl(-n1, 0.3, 1.8) * 0.6),
           ((0.27, 0.11, 0.07), (1 - zolle) * 0.45), ((0.55, 0.33, 0.21), sl(n3, 1.0, 2.5) * 0.4))
pc = np.array([0.74, 0.69, 0.58])[None, None, :] * (1 + 0.08 * tp[..., None]) * (0.85 + 0.15 * sl(n3, -2, 2)[..., None])
pc = pc * (1 - 0.35 * sl(n2, 0.5, 2.0)[..., None]) + np.array([0.45, 0.22, 0.14]) * 0.35 * sl(n2, 0.5, 2.0)[..., None]
c = c * (1 - sl(pie, 0.02, 0.25)[..., None]) + pc * sl(pie, 0.02, 0.25)[..., None]
T.append(c); H.append(h); NO.append(normali(ndimage.gaussian_filter(h, 0.6), 6))
# 1 · prato secco: tanti fili d'erba verdi e color paglia su terra scura, a chiazze
n1, n2, n3 = fbm(11, 2.0), fbm(12, 1.2, 8), fbm(13, 0.8, 40)
rg = R(14); erba = np.zeros((N, N)); ec = np.zeros((N, N))
dens = sl(n1, -1.0, 0.6)
for _ in range(16000):
    cx, cz = rg.random(2) * N
    if rg.random() > 0.25 + 0.75 * dens[int(cz) % N, int(cx) % N]: continue
    L = rg.uniform(3, 10); a = rg.uniform(0, np.pi * 2); k = rg.random()
    for t in np.linspace(0, 1, 6):
        x = int(cx + np.cos(a) * L * t) % N; z = int(cz + np.sin(a) * L * t) % N
        v = 1 - t * 0.6
        if v > erba[z, x]: erba[z, x] = v; ec[z, x] = k
erba = np.clip(ndimage.grey_dilation(erba, size=(2, 2)) * 1.2, 0, 1)
pie, tp = pietre(15, 40, 0.025)
h = 0.10 * n2 + 0.7 * np.clip(erba, 0, 1) + 0.4 * pie + 0.04 * n3
verdi = np.clip(erba, 0, 1) * (ec < 0.5); paglia = np.clip(erba, 0, 1) * (ec >= 0.5)
c = colore((0.30, 0.24, 0.15), ((0.24, 0.19, 0.11), sl(n2, 0, 1.5)),
           ((0.34, 0.44, 0.14), verdi), ((0.66, 0.58, 0.33), paglia),
           ((0.26, 0.38, 0.10), sl(n1, 0.6, 1.8) * 0.7 * erba), ((0.70, 0.66, 0.56), sl(pie, 0.05, 0.3)))
c *= (0.9 + 0.1 * sl(n3, -2, 2)[..., None])
T.append(c); H.append(h); NO.append(normali(h, 5))
# 2 · chianche: grandi lastre di pietra leccese, bordi irregolari e consumati, giunti con terra e muschio
rg = R(21); n1, n2, n3 = fbm(22, 2.2, 2), fbm(23, 1.0, 20), fbm(24, 0.6, 60)
wx, wz = fbm(25, 2.0, 3) * 4.0, fbm(26, 2.0, 3) * 4.0            # deformazione dei bordi (pixel)
yy, xx = np.mgrid[0:N, 0:N].astype(float); U = (xx + wx) % N; V = (yy + wz) % N
fil = [0]
while fil[-1] < N - 70: fil.append(fil[-1] + int(rg.uniform(62, 168)))     # corsi di altezza diversa (E6, D-65)
fil[-1] = N
riga = np.searchsorted(fil, V, side="right") - 1
idl = np.zeros((N, N), int); dbor = np.zeros((N, N)); tono = {}
for i in range(len(fil) - 1):
    z0_, z1_ = fil[i], fil[i + 1]; x = rg.uniform(0, N); xs_ = [x]
    while xs_[-1] < x + N - 90: xs_.append(xs_[-1] + rg.choice([rg.uniform(70, 120), rg.uniform(120, 260)], p=[.3, .7]))
    xs_[-1] = x + N
    m = riga == i; Ur = (U - x) % N + x
    j = np.searchsorted(xs_, Ur, side="right") - 1
    a_ = np.take(xs_, j); b_ = np.take(xs_, j + 1)
    dx = np.minimum(Ur - a_, b_ - Ur); dz = np.minimum(V - z0_, z1_ - V)
    r = 10.0; ex, ez = np.maximum(r - dx, 0), np.maximum(r - dz, 0)          # angoli arrotondati
    d = np.minimum(np.minimum(dx, dz), r - np.hypot(ex, ez))
    dbor = np.where(m, d, dbor); idl = np.where(m, i * 100 + j, idl)
ids = np.unique(idl); tt = dict(zip(ids, rg.uniform(-1, 1, len(ids)))); T_ = np.vectorize(tt.get)(idl)
# ogni lastra ha la sua usura: qualcuna più scura e consumata, qualcuna più nuova
uu = dict(zip(ids, rg.uniform(0, 1, len(ids)) ** 3)); U_ = np.vectorize(uu.get)(idl)
lastra = sl(dbor, 1.0, 5.0); giunto = 1 - sl(dbor, 0.5, 2.5)
h = 0.55 * lastra ** 0.6 + 0.03 * T_ + 0.05 * n2 * lastra + 0.02 * n3 - 0.10 * sl(n1, 1.0, 2.2) * lastra
base = np.array([0.76, 0.72, 0.62])[None, None, :] * (1 + 0.08 * T_[..., None] - 0.12 * U_[..., None]) + np.array([0.02, 0.0, -0.03]) * T_[..., None]
base = base * (0.93 + 0.07 * sl(n2, -2, 2)[..., None]) * (0.9 + 0.1 * lastra[..., None])
sporco = sl(n1, 0.6, 2.0) * 0.4 + (1 - sl(dbor, 2, 9)) * 0.25
c = base * (1 - sporco[..., None]) + np.array([0.42, 0.38, 0.28]) * sporco[..., None]
lich = sl(fbm(27, 1.4, 12), 1.6, 2.4) * lastra
c = c * (1 - 0.5 * lich[..., None]) + np.array([0.52, 0.55, 0.44]) * 0.5 * lich[..., None]
gc = np.where((n3 > 0.35)[..., None], np.array([0.20, 0.27, 0.10]), np.array([0.25, 0.20, 0.13]))     # più ciuffi nelle fughe
c = c * (1 - giunto[..., None]) + gc * giunto[..., None]
# l'altezza nell'alfa è sfumata appena (1,2 px): la grana a puntini, ripresa dal rilievo delle fughe in piena (D-82),
# faceva gli orli delle lastre a dente di sega; la normale resta quella di prima
T.append(c); H.append(np.clip(ndimage.gaussian_filter(h, 1.2, mode="wrap"), 0, 1)); NO.append(normali(ndimage.gaussian_filter(h, 0.8), 7))
# 3 · sterrato: terra battuta chiara con ghiaia spigolosa
n1, n2, n3 = fbm(31, 2.0, 1), fbm(32, 1.2, 10), fbm(33, 0.5, 80)
g1, t1 = pietre(34, 90, 0.10); g2, t2 = pietre(35, 36, 0.05)
gh = np.maximum(g1 * 0.8, g2); tg = np.where(g1 * 0.8 >= g2, t1, t2)
h = 0.10 * n2 + 0.55 * gh + 0.04 * n3
c = colore((0.62, 0.52, 0.38), ((0.52, 0.42, 0.29), sl(n1, 0, 1.6) * 0.8), ((0.70, 0.62, 0.48), sl(-n1, 0.3, 1.8) * 0.5),
           ((0.44, 0.35, 0.24), sl(n2, 1.0, 2.2) * 0.45))
gcol = np.array([0.74, 0.70, 0.60])[None, None, :] * (1 + 0.1 * tg[..., None])
c = c * (1 - sl(gh, 0.03, 0.3)[..., None]) + gcol * sl(gh, 0.03, 0.3)[..., None]
c *= (0.93 + 0.07 * sl(n3, -2, 2)[..., None])
T.append(c); H.append(h); NO.append(normali(ndimage.gaussian_filter(h, 0.5), 5))

for i, (c, h) in enumerate(zip(T, H)):
    h = 0.06 + 0.94 * (h - h.min()) / (h.max() - h.min())   # mai alfa zero: qualche browser perderebbe il colore
    rgb8 = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8), "RGB"); a8 = Image.fromarray((h * 255).astype(np.uint8), "L")
    # le chianche (2) hanno l'altezza senza perdita: in piena è il rilievo delle fughe (D-82), e l'alfa compresso a 85
    # la riduceva a puntini, che nel rilievo uscivano a dente di sega
    Image.merge("RGBA", (*rgb8.split(), a8)).save(os.path.join(out, f"suolo-{i}.webp"), quality=78,
                                                  alpha_quality=100 if i == 2 else 85, method=6)
    # versione leggera (telefoni piccoli, qualità leggera): 256 px, colore e altezza ridotti separatamente
    Image.merge("RGBA", (*rgb8.resize((256, 256), Image.LANCZOS).split(), a8.resize((256, 256), Image.LANCZOS))).save(
        os.path.join(out, f"suolo-l{i}.webp"), quality=80, alpha_quality=85, method=6)
for k, (a, b) in enumerate(((0, 1), (2, 3))):
    pk = np.concatenate([NO[a][..., :2], NO[b][..., :2]], -1) * 0.5 + 0.5
    Image.fromarray((pk * 255).astype(np.uint8), "RGBA").save(os.path.join(out, f"suolo-n{a}{b}.webp"), quality=80, alpha_quality=80, method=6)
if len(sys.argv) > 2:
    luce = np.array([-0.5, 0.5, 0.7]); luce /= np.linalg.norm(luce)
    tiles = [np.clip(c * (0.35 + 0.75 * np.clip(NO[i] @ luce, 0, 1))[..., None], 0, 1) for i, c in enumerate(T)]
    tiles = [np.concatenate([np.concatenate([t, t], 1)] * 2, 0) for t in tiles]
    Image.fromarray((np.concatenate(tiles, 1) * 255).astype(np.uint8)).resize((2048, 512)).save(sys.argv[2])
