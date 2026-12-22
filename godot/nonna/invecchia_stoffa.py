"""Il vestito e il grembiule (parte di `invecchia.py`): la stoffa di prima era un formicolio di puntini e il ricamo
del grembiule una macchia che sembrava una scritta sfocata. Qui: un fiorellino rado su fondo blu fumo, e lino
color panna con un ricamo netto. Le pieghe cotte nell'immagine di prima si tengono (la sua luce sfocata)."""
import numpy as np

from invecchia_forma import _caso, da_linea, rumore, scalino, sfoca

FONDO = np.array([0.245, 0.262, 0.320], np.float32)
BORDO = np.array([0.470, 0.478, 0.520], np.float32)  # risvolti delle maniche e colletto
FIORI = np.array([[0.640, 0.585, 0.545], [0.560, 0.395, 0.405], [0.600, 0.600, 0.610]], np.float32)
FOGLIA = np.array([0.355, 0.415, 0.365], np.float32)
PANNA = np.array([0.905, 0.885, 0.835], np.float32)
FILO = np.array([0.560, 0.095, 0.110], np.float32)
VERDE = np.array([0.280, 0.390, 0.230], np.float32)


def _sparsi(P, N, T, c, passo, raggio, petali, quanti, colori, seme):
    """fiori (o foglie) su una griglia 3D con posto a caso: la superficie ne taglia alcuni, di misure diverse"""
    B = np.cross(N, T)
    cella = np.floor(P / passo).astype(np.int64)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                q = cella + np.array([dx, dy, dz])
                caso = [_caso(q[:, 0], q[:, 1], q[:, 2], seme + k) for k in range(6)]
                centro = (q + np.stack(caso[:3], 1) * 0.8 + 0.1) * passo
                v = P - centro
                alto = np.einsum("ij,ij->i", v, N)
                u, w = np.einsum("ij,ij->i", v, T), np.einsum("ij,ij->i", v, B)
                largo = np.hypot(u, w)
                dentro = (np.abs(alto) < raggio * 1.1) & (largo < raggio * 1.3) & (caso[3] < quanti)
                i = np.nonzero(dentro)[0]
                if not len(i):
                    continue
                angolo = np.arctan2(w[i], u[i]) + caso[4][i] * 6.283
                orlo = raggio * (0.72 + 0.28 * np.cos(petali * angolo)) if petali > 2 else \
                    raggio * (0.55 + 0.45 * np.cos(angolo) ** 2)
                m = np.clip((orlo - largo[i]) / 0.0009 + 0.5, 0, 1)[:, None]
                tinta = colori[(caso[5][i] * len(colori)).astype(int) % len(colori)]
                c[i] += (tinta - c[i]) * m
                if petali > 2:  # il cuore
                    cuore = np.clip((raggio * 0.27 - largo[i]) / 0.0008 + 0.5, 0, 1)[:, None]
                    c[i] += (np.array([0.62, 0.47, 0.25], np.float32) - c[i]) * cuore
    return c


def vestito(P, N, T, L) -> np.ndarray:
    pieghe = sfoca(P, L[:, None], 0.009)[:, 0]
    luce = pieghe / max(float(np.median(pieghe)), 0.02)
    # il risvolto in fondo alle maniche e il colletto restano in tinta unita
    fuori = np.abs(P[:, 0])
    polso = float(np.percentile(fuori, 99.7))  # dove finisce la manica
    risvolto = scalino(polso - 0.058, polso - 0.055, fuori)
    liscio = np.maximum(risvolto, scalino(1.17, 1.30, luce) * np.exp(-((P[:, 1] - 1.38) / 0.05) ** 2))
    c = FONDO + (BORDO - FONDO) * liscio[:, None]
    c = c * (1 + (rumore(P / 0.0022, 71) - 0.5) * 0.09 + (rumore(P / 0.03, 72) - 0.5) * 0.07)[:, None]
    fiorito = c.copy()
    fiorito = _sparsi(P, N, T, fiorito, 0.021, 0.0042, 2, 0.75, FOGLIA[None], 110)
    fiorito = _sparsi(P, N, T, fiorito, 0.025, 0.0068, 5, 0.82, FIORI, 90)
    c = fiorito + (c - fiorito) * liscio[:, None]
    ombra = np.clip(np.where(liscio > 0.5, 1.0, luce), 0.6, 1.3) ** 0.45
    c *= (1 - 0.35 * np.exp(-((fuori - polso + 0.0575) / 0.0022) ** 2))[:, None]  # la cucitura del risvolto
    return np.clip(c * ombra[:, None], 0, 1)


def _punto(c, x, y, davanti, punti, largo, tinta, tratteggio=0.0):
    """un filo ricamato lungo una spezzata; `tratteggio` è il passo dei punti"""
    d, t = da_linea(x, y, punti)
    m = np.clip((largo - d) / 0.0006 + 0.5, 0, 1) * davanti
    if tratteggio:
        lungo = sum(np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(punti, punti[1:]))
        m = m * np.clip(np.sin(t * lungo / tratteggio * 6.283) * 2.0 + 1.0, 0, 1)
    c += (tinta - c) * m[:, None]


def _fiore(c, x, y, davanti, dove, raggio):
    u, w = x - dove[0], y - dove[1]
    largo = np.hypot(u, w)
    orlo = raggio * (0.68 + 0.32 * np.cos(5 * np.arctan2(w, u) - np.pi / 2 * 5))
    c += (FILO - c) * (np.clip((orlo - largo) / 0.0007 + 0.5, 0, 1) * davanti)[:, None]
    cuore = np.clip((raggio * 0.26 - largo) / 0.0006 + 0.5, 0, 1) * davanti
    c += (np.array([0.86, 0.66, 0.24], np.float32) - c) * cuore[:, None]


def _tralcio(c, x, y, davanti, cx, cy, mezzo, raggio):
    """un tralcio con tre fiori e quattro foglie, largo il doppio di `mezzo`"""
    xs = np.linspace(-mezzo, mezzo, 25)
    onda = [(cx + a, cy + 0.0042 * np.sin(a / mezzo * np.pi * 2)) for a in xs]
    _punto(c, x, y, davanti, onda, 0.0012, VERDE)
    for k in (-0.72, -0.34, 0.34, 0.72):
        a = k * mezzo
        b = cy + 0.0042 * np.sin(k * np.pi * 2)
        su = 1 if int(abs(k) * 10) % 2 else -1
        _punto(c, x, y, davanti, [(cx + a, b), (cx + a + 0.006 * np.sign(k), b + 0.0075 * su)], 0.0022, VERDE)
    for k, r in ((-1.0, 0.72), (0.0, 1.0), (1.0, 0.72)):
        _fiore(c, x, y, davanti, (cx + k * mezzo, cy), raggio * r)


def grembiule(P, N, L) -> np.ndarray:
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    pieghe = sfoca(P, np.clip(L, 0.72, 1.0)[:, None], 0.006)[:, 0]
    ombra = np.clip(pieghe / max(float(np.percentile(pieghe, 70)), 0.1), 0.78, 1.04)
    trama = 1 + (rumore(P / 0.0019, 81) - 0.5) * 0.045 + (rumore(P / 0.045, 82) - 0.5) * 0.05
    # sotto la vita il lino cade a cannelli morbidi
    cade = 1 - 0.03 * scalino(1.02, 0.72, y) * scalino(0.02, 0.06, z) * (0.5 - 0.5 * np.cos(x * 74 + rumore(P / 0.09, 83) * 3))
    c = PANNA * (ombra * trama * cade)[:, None]
    davanti = (scalino(0.1, 0.35, N[:, 2]) * scalino(0.03, 0.07, z)).astype(np.float32)
    # pettorina: riquadro a punto filza e il tralcio in alto
    _punto(c, x, y, davanti, [(-0.072, 1.078), (-0.072, 1.247), (0.069, 1.247), (0.069, 1.078)], 0.0013, FILO, 0.0068)
    _tralcio(c, x, y, davanti, -0.0015, 1.219, 0.043, 0.0098)
    # tasca: orlo, cuciture e un tralcio piccolo
    _punto(c, x, y, davanti, [(-0.184, 0.944), (-0.182, 0.797), (-0.069, 0.797), (-0.069, 0.944)], 0.0011,
           PANNA * 0.72, 0.0060)
    _punto(c, x, y, davanti, [(-0.186, 0.945), (-0.067, 0.945)], 0.0016, PANNA * 0.70)
    _punto(c, x, y, davanti, [(-0.180, 0.909), (-0.073, 0.909)], 0.0012, FILO, 0.0062)
    _tralcio(c, x, y, davanti, -0.1265, 0.927, 0.030, 0.0072)
    return np.clip(c, 0, 1)
