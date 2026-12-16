"""7 · Tessiture di pietra generate da zero (nessuna licenza di terzi), 512 px che si ripetono senza cuciture:
  muro.webp, muro-n.webp     muretto a secco: pietre calcaree spigolose di due misure (le grosse e le zeppe infilate
                             nei vuoti), bordi spezzati, superficie carsica, vuoti profondi, licheni (2 m × 2 m:
                             u lungo il muro, v in altezza). Colore 768 px; normali 512 px con l'altezza della pietra
                             nell'alfa (0 nei vuoti), che il gioco usa per il rilievo (parallasse) da vicino
  sasso.webp, sasso-n.webp   la faccia di una pietra sola, senza vuoti: le pietre di copertura in cima ai muretti
                             (0.5 m × 0.5 m, 256 px)
  roccia.webp, roccia-n.webp scogliera di calcarenite: strati orizzontali, buchi dell'erosione, crepe (4 m × 4 m)

  python3 tessiture_pietra.py <cartella> [anteprima.png]
"""
import sys, os
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rumore import *

def voronoi_ani(seed, gx, gz, n=N, jitter=0.85, wu=None, wv=None):
    """Voronoi periodico con celle gx × gz (pietre più larghe che alte se gx < gz); distanze in unità di cella.
    wu, wv: spostamento (in frazioni della tessitura) che piega i bordi delle celle, così non sono poligoni dritti."""
    rg = R(seed)
    px = (np.arange(gx)[None, :] + 0.5 + (rg.random((gz, gx)) - 0.5) * jitter)
    pz = (np.arange(gz)[:, None] + 0.5 + (rg.random((gz, gx)) - 0.5) * jitter * 0.7)
    # file sfalsate come in un muro: ogni fila spostata di mezza pietra
    px = px + (np.arange(gz)[:, None] % 2) * 0.5 + (rg.random((gz, 1)) - 0.5) * 0.3
    P = np.stack([(px.ravel() % gx), (pz.ravel() % gz)], -1)
    u = (np.arange(n) + 0.5) / n
    U, V = np.meshgrid(u, u)
    if wu is not None: U = U + wu; V = V + wv
    U = (U % 1.0) * gx; V = (V % 1.0) * gz
    d, i = cKDTree(P, boxsize=[gx, gz]).query(np.stack([U.ravel(), V.ravel()], -1), k=2)
    return d[:, 0].reshape(n, n), d[:, 1].reshape(n, n), i[:, 0].reshape(n, n)

out = sys.argv[1]; os.makedirs(out, exist_ok=True)

# ---- muretto a secco ----
# Le pietre dei muretti salentini: calcare grigio-bianco (ocra dove è scheggiato da poco), posato a file irregolari;
# nei vuoti più larghi qualche zeppa piccola, altrove il vuoto, profondo e scuro. Sulla pietra i buchi del carsismo e
# i licheni (grigio scuro, arancioni, verdognoli). Spigoli netti ma smussati: l'ombra la fa il gioco (rilievo).
M = 768
wu = 0.012 * fbm(48, 2.6, 2, M) + 0.004 * fbm(49, 2.6, 8, M); wv = 0.010 * fbm(50, 2.6, 2, M) + 0.004 * fbm(58, 2.6, 8, M)
GX, GZ = 5, 12
d1, d2, ic = voronoi_ani(41, GX, GZ, M, 0.9, wu, wv)                    # pietre grosse: ~40 × 17 cm
rg = R(42); K = GX * GZ
fuga = rg.uniform(0.045, 0.15, K)[ic]                                    # vuoti di larghezza diversa
tono = rg.uniform(-1, 1, K)[ic]; tipo = rg.random(K)[ic]; incl = rg.uniform(-1, 1, (K, 2))[ic]; alto = rg.uniform(0.7, 1.0, K)[ic]
bordo = d2 - d1
pietra = sl(bordo, fuga, fuga + 0.05)                                    # dove c'è pietra (spigolo netto)
smusso = sl(bordo, fuga, fuga + 0.22) ** 0.55                            # lo spigolo arrotondato, per l'altezza
vuoto = 1 - pietra
largo = ndimage.gaussian_filter(vuoto, 6, mode="wrap")                   # quanto è largo il vuoto lì intorno
e1, e2, ie = voronoi_ani(59, 16, 34, M, 0.9, wu * 1.4, wv * 1.4)         # zeppe: ~12 × 6 cm
K2 = 16 * 34; scelta = R(60).random(K2)[ie] < 0.45; tono2 = R(61).uniform(-1, 1, K2)[ie]
zeppa = sl(e2 - e1, 0.10, 0.16) * scelta * sl(largo, 0.42, 0.6) * vuoto
n1, n2 = fbm(43, 2.2, 2, M), fbm(44, 2.0, 10, M)
u = (np.arange(M) + 0.5) / M; U, V = np.meshgrid(u, u)
pend = incl[..., 0] * ((U + wu) * GX % 1 - 0.5) * 0.3 + incl[..., 1] * ((V + wv) * GZ % 1 - 0.5) * 0.3
buchi = sasso(63, 140, 0.003, 0.008, M)
carso = 0.5 * sl(n2, 0.8, 2.2) + buchi
hp = pietra * smusso * (0.6 + 0.4 * alto + pend + 0.05 * n1) - 0.12 * carso * pietra
hz = zeppa * (0.45 + 0.04 * n2)
h = np.clip(np.maximum(hp, hz), 0, 1)
calce = np.array([0.79, 0.78, 0.74]); grigio = np.array([0.62, 0.62, 0.60]); ocra = np.array([0.80, 0.70, 0.55])
rossa = np.array([0.70, 0.57, 0.46])
base = np.where(tipo[..., None] < 0.5, calce, np.where(tipo[..., None] < 0.78, grigio, np.where(tipo[..., None] < 0.95, ocra, rossa)))
c = base * (1 + 0.10 * tono[..., None]) * (0.93 + 0.07 * sl(n1, -2, 2)[..., None])
cz = np.where(tono2[..., None] > 0, calce, grigio) * (0.9 + 0.08 * tono2[..., None])
su = np.maximum(pietra, zeppa)
c = np.where((zeppa > pietra)[..., None], cz, c)
c *= (1 - 0.28 * np.clip(carso, 0, 1))[..., None]
lich_sc = sl(fbm(47, 1.9, 4, M), 0.7, 1.6) * su; lich_or = sl(fbm(46, 1.8, 6, M), 1.3, 2.0) * su
lich_vr = sl(fbm(64, 1.8, 6, M), 1.0, 1.8) * su
c = c * (1 - 0.6 * lich_sc[..., None]) + np.array([0.27, 0.27, 0.25]) * 0.6 * lich_sc[..., None]
c = c * (1 - 0.6 * lich_or[..., None]) + np.array([0.82, 0.55, 0.22]) * 0.6 * lich_or[..., None]
c = c * (1 - 0.35 * lich_vr[..., None]) + np.array([0.64, 0.68, 0.56]) * 0.35 * lich_vr[..., None]
c *= (0.72 + 0.28 * np.maximum(smusso, zeppa > 0.5))[..., None]          # lo spigolo che gira verso il vuoto
cav = ndimage.gaussian_filter(1 - su, 3, mode="wrap")                    # ombra di cavità vicino ai vuoti
c *= (1 - 0.35 * cav)[..., None]
fondo = np.array([0.12, 0.10, 0.085]) * (0.8 + 0.2 * sl(n1, -2, 2))[..., None] * (1 - 0.5 * sl(largo, 0.3, 0.8))[..., None]
c = c * su[..., None] + fondo * (1 - su)[..., None]
Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(os.path.join(out, "muro.webp"), quality=82, method=6)
nm = normali(ndimage.gaussian_filter(h, 0.8, mode="wrap"), 10)
# normali a 512 px; nell'alfa l'altezza, ammorbidita e a 64 livelli (l'alfa del WebP è senza perdite: così pesa poco)
nm5 = np.array(Image.fromarray(((nm * 0.5 + 0.5) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)) / 255.0
h5 = np.array(Image.fromarray((ndimage.gaussian_filter(h, 2.4, mode="wrap") * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)) / 255.0
salva_rgba(os.path.join(out, "muro-n.webp"), nm5, np.round(h5 * 63) / 63, 82)
prove = [(c, nm)]

# ---- pietra di copertura: lo stesso calcare, senza vuoti ----
S_ = 256
n1, n2 = fbm(70, 2.2, 1, S_), fbm(71, 2.0, 6, S_)
buchi = sasso(72, 30, 0.006, 0.02, S_)
carso = 0.5 * sl(n2, 0.8, 2.2) + buchi
h = np.clip(0.6 + 0.12 * n1 + 0.04 * n2 - 0.25 * carso, 0, 1)
c = np.array([0.74, 0.73, 0.69]) * (0.9 + 0.1 * sl(n1, -2, 2))[..., None] * (1 - 0.3 * np.clip(carso, 0, 1))[..., None]
lich_sc = sl(fbm(73, 1.9, 3, S_), 0.6, 1.5); lich_or = sl(fbm(74, 1.8, 4, S_), 1.2, 1.9); lich_vr = sl(fbm(75, 1.8, 4, S_), 0.9, 1.7)
c = c * (1 - 0.6 * lich_sc[..., None]) + np.array([0.27, 0.27, 0.25]) * 0.6 * lich_sc[..., None]
c = c * (1 - 0.6 * lich_or[..., None]) + np.array([0.82, 0.55, 0.22]) * 0.6 * lich_or[..., None]
c = c * (1 - 0.35 * lich_vr[..., None]) + np.array([0.64, 0.68, 0.56]) * 0.35 * lich_vr[..., None]
Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(os.path.join(out, "sasso.webp"), quality=82, method=6)
salva_normali(os.path.join(out, "sasso-n.webp"), normali(ndimage.gaussian_filter(h, 0.7, mode="wrap"), 5))

# ---- roccia della scogliera ----
n1, n2, n3, n4 = fbm(51, 2.2, 1), fbm(52, 1.4, 6), fbm(53, 0.8, 30), fbm(54, 1.8, 2)
v = (np.arange(N) + 0.5) / N; _, VV = np.meshgrid(v, v)
strati = np.sin((VV * 9 + 0.15 * n4) * 2 * np.pi) * 0.5 + 0.5
d1, d2, _ = voronoi(55, 5); crepe = (1 - sl(d2 - d1, 0.0, 0.05)) * sl(fbm(57, 1.5, 2), -0.3, 0.8)
buchi = sasso(56, 140, 0.004, 0.02)
h = 0.45 + 0.10 * n1 + 0.26 * strati + 0.08 * n2 + 0.03 * n3 - 0.35 * buchi - 0.25 * crepe
h = sl(h, 0, 1)
c = colore((0.74, 0.66, 0.50), ((0.62, 0.55, 0.42), sl(strati, 0.5, 1) * 0.6), ((0.80, 0.74, 0.60), sl(n2, 0.5, 2) * 0.5),
           ((0.45, 0.42, 0.36), sl(n1, 0.8, 2) * 0.5), ((0.30, 0.26, 0.20), np.clip(buchi * 1.5 + crepe * 0.8, 0, 1)))
c *= (0.9 + 0.1 * sl(n3, -2, 2))[..., None]
Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(os.path.join(out, "roccia.webp"), quality=82, method=6)
nm = normali(ndimage.gaussian_filter(h, 0.8), 6); salva_normali(os.path.join(out, "roccia-n.webp"), nm)
prove.append((c, nm))

if len(sys.argv) > 2:
    luce = np.array([-0.5, 0.5, 0.7]); luce /= np.linalg.norm(luce)
    t = [np.clip(c * (0.3 + 0.8 * np.clip(nm @ luce, 0, 1))[..., None], 0, 1) for c, nm in prove]
    t = [np.concatenate([np.concatenate([x, x], 1)] * 2, 0) for x in t]
    t = [np.array(Image.fromarray((x * 255).astype(np.uint8)).resize((1024, 1024))) / 255 for x in t]
    Image.fromarray((np.concatenate(t, 1) * 255).astype(np.uint8)).resize((2048, 1024)).save(sys.argv[2])
