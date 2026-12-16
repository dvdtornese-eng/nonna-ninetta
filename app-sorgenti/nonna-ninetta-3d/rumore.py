"""Rumore e forme per le tessiture generate da zero (suoli, muri, roccia, cortecce): tutto periodico, quindi ogni
immagine si ripete senza cuciture. Nessuna immagine di terzi: nessuna licenza da rispettare.
"""
import numpy as np
from scipy import ndimage
from PIL import Image

N = 512
R = np.random.default_rng

def fbm(seed, beta=2.0, fmin=1.0, n=N):
    """rumore frattale periodico (spettro 1/f^beta), media 0 e deviazione 1"""
    w = R(seed).standard_normal((n, n))
    fx = np.fft.fftfreq(n) * n; f = np.hypot(*np.meshgrid(fx, fx)); f[0, 0] = 1
    a = np.real(np.fft.ifft2(np.fft.fft2(w) * np.where(f < fmin, 0, f ** (-beta / 2))))
    return (a - a.mean()) / a.std()

def voronoi(seed, celle, n=N, jitter=0.9):
    """celle di Voronoi periodiche: distanza al punto più vicino, al secondo, e indice della cella"""
    from scipy.spatial import cKDTree
    rg = R(seed); g = celle
    px = (np.arange(g)[None, :] + 0.5 + (rg.random((g, g)) - 0.5) * jitter) / g
    pz = (np.arange(g)[:, None] + 0.5 + (rg.random((g, g)) - 0.5) * jitter) / g
    P = np.stack([px.ravel() % 1, pz.ravel() % 1], -1)
    u = (np.arange(n) + 0.5) / n; U, V = np.meshgrid(u, u)
    d, i = cKDTree(P, boxsize=1.0).query(np.stack([U.ravel(), V.ravel()], -1), k=2)
    return (d[:, 0] * g).reshape(n, n), (d[:, 1] * g).reshape(n, n), i[:, 0].reshape(n, n)

def sasso(seed, quanti, rmin, rmax, n=N):
    """sassolini sparsi: altezza a cupola e maschera"""
    rg = R(seed); h = np.zeros((n, n)); u = np.arange(n)
    for _ in range(quanti):
        cx, cz = rg.random(2) * n; r = rg.uniform(rmin, rmax) * n; e = rg.uniform(0.6, 1.0); a = rg.uniform(0, np.pi)
        dx = (u[None, :] - cx + n / 2) % n - n / 2; dz = (u[:, None] - cz + n / 2) % n - n / 2
        x = dx * np.cos(a) + dz * np.sin(a); z = (-dx * np.sin(a) + dz * np.cos(a)) / e
        d = np.hypot(x, z) / r; h = np.maximum(h, np.clip(1 - d * d, 0, 1) ** 0.6)
    return h

def normali(h, forza):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * forza; dz = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * forza
    nn = np.stack([-dx, dz, np.ones_like(h)], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    return nn

def colore(base, *strati, n=N):
    c = np.broadcast_to(np.array(base, float), (n, n, 3)).copy()
    for col, w in strati: c = c * (1 - w[..., None]) + np.array(col, float) * w[..., None]
    return c

def sl(x, a, b): return np.clip((x - a) / (b - a), 0, 1)

def pietre(seed, celle, quota, warp=0.0, n=N):
    """pietre spigolose: alcune celle di Voronoi (scelte a caso) diventano sassi; altezza dal bordo della cella"""
    d1, d2, idc = voronoi(seed, celle, n, 1.0)
    rg = R(seed + 100); scelta = rg.random(celle * celle) < quota; tono = rg.uniform(-1, 1, celle * celle)
    m = scelta[idc]; bordo = d2 - d1
    h = np.where(m, sl(bordo, 0.0, 0.22) ** 0.7, 0.0)
    return h, np.where(m, tono[idc], 0.0)


def salva_rgba(percorso, rgb, alfa, q=80):
    """RGB + alfa (0..1) in WebP; l'alfa non scende mai a zero (qualche browser perderebbe il colore)."""
    a = 0.06 + 0.94 * np.clip(alfa, 0, 1)
    im = Image.merge("RGBA", (*Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8), "RGB").split(),
                              Image.fromarray((a * 255).astype(np.uint8), "L")))
    im.save(percorso, quality=q, alpha_quality=85, method=6)

def salva_normali(percorso, nn, q=82):
    Image.fromarray(((nn * 0.5 + 0.5) * 255).astype(np.uint8), "RGB").save(percorso, quality=q, method=6)
