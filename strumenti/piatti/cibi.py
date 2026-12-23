"""I cibi: ogni funzione mette in scena un ingrediente. z è il fondo su cui si posa, R il raggio occupato,
cx/cy il centro. «h» è l'altezza del mucchio: i pezzi seguono la cupola."""
import math

from mathutils import Vector

from kit import (TAU, PI, rnd, U, scegli, mat, metti, maglia, griglia, tornio, bozzo, tubo, nastro, lastra,
                 ovale, toro, scatola, nel_cerchio, cupola)


def _giu(x, y, z, R, h, cx=0, cy=0):
    return cupola(x - cx, y - cy, R * 1.04, h, z)


def _sparsi(n, R, cx, cy, minimo=None):
    d = minimo if minimo is not None else R * 1.25 / math.sqrt(max(n, 1))
    return [(x + cx, y + cy) for x, y in nel_cerchio(n, R, d)]


def _rot(piatto_=0.35):
    return (U(-piatto_, piatto_), U(-piatto_, piatto_), U(0, TAU))


# ------------------------------------------------------------ basi morbide: purè, riso, liquidi, sughi
def mucchio(R, h, materiale, z, cx=0, cy=0, mosso=0.06, onde=2.4, seg=80, anelli=26, bordo=True):
    """Crema, purè, risotto: una cupola morbida con il bordo irregolare."""
    from mathutils import noise
    off = U(0, 50)
    righe = []
    for i in range(anelli + 1):
        q = 1 - i / anelli
        riga = []
        for j in range(seg):
            a = TAU * j / seg
            r = R * q * (1 + 0.07 * noise.noise(Vector((math.cos(a) * 2 + off, math.sin(a) * 2, 0))) * (q ** 2))
            x, y = r * math.cos(a), r * math.sin(a)
            zz = z + h * (1 - q * q) ** 0.55 + mosso * noise.noise(Vector((x * onde + off, y * onde, 0)))
            riga.append((x + cx, y + cy, max(z + 0.004, zz) if q < 0.999 else z))
        righe.append(riga)
    v, f = griglia(righe, True)
    metti(maglia(v, f, materiale))


def crema(R, h, colore, z, cx=0, cy=0, lucido=0.2, c2=None, mosso=0.07):
    mucchio(R, h, mat(colore, 0.28, c2=c2, scala=2.2, coat=lucido, bump=0.004, bscala=30, sss=0.2), z, cx, cy, mosso)


def liquido(R, z, colore, c2=None, trasp=0.0, cx=0, cy=0, olio=0):
    """Brodo o sugo liquido; olio = quante macchioline d'olio in superficie."""
    m = mat(colore, 0.06, c2=c2, scala=1.8, coat=0.5, trans=trasp, bump=0.006, bscala=5)
    mucchio(R, 0.012, m, z, cx, cy, mosso=0.008, anelli=12)
    if olio:
        o = mat('#e0a51e', 0.05, trans=0.55, coat=1.0)
        goccia = bozzo(1, 1, 0.25, o, amp=0.1, div=2)
        for x, y in _sparsi(olio, R * 0.82, cx, cy):
            metti(goccia, (x, y, z + 0.014), (0, 0, U(0, 3)), U(0.012, 0.042))


def grani(n, R, h, z, colore, c2=None, lungo=0.052, largo=0.027, cx=0, cy=0, lucido=0.35, forma='riso'):
    """Riso, farro, pastina, briciole: tante copie dello stesso granello sulla cupola."""
    m = mat(colore, 0.3, c2=c2, scala=7, coat=lucido, inst=0.14, sss=0.25)
    protos = [bozzo(lungo if forma == 'riso' else largo * U(0.9, 1.5), largo, largo * 0.85, m, amp=0.14, div=2)
              for _ in range(4)]
    for _ in range(n):
        r, a = R * math.sqrt(rnd.random()), U(0, TAU)
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        metti(scegli(protos), (x, y, _giu(x, y, z, R, h, cx, cy) + U(-0.008, 0.028)), _rot(0.4))


def salsa(R, z, colore='#b5311a', c2='#8e1f0f', cx=0, cy=0, h=0.07, pezzi=30, R2=None, sopra=None):
    """Sugo lucido a chiazze con pezzetti."""
    m = mat(colore, 0.16, c2=c2, scala=3, coat=0.7, bump=0.008, bscala=14)
    mucchio(R, h, m, z, cx, cy, mosso=0.05, onde=3.5)
    if pezzi:
        pz = bozzo(0.07, 0.055, 0.035, m, amp=0.35, div=2)
        for x, y in _sparsi(pezzi, R2 or R * 0.9, cx, cy, 0.05):
            metti(pz, (x, y, _giu(x, y, z, R, h, cx, cy) + 0.012), _rot(), U(0.5, 1.15))


# ------------------------------------------------------------ pasta
def fili(n, R, h, z, colore='#eccb72', c2=None, spess=0.024, cx=0, cy=0, piatto=1.0, lucido=0.35):
    """Spaghetti, linguine (piatto<1), vermicelli: un nido di fili arrotolati."""
    ms = [mat(colore, 0.3, c2=c2, scala=3, coat=lucido, sss=0.3), mat(colore, 0.3, c2=c2, scala=2, coat=lucido, sss=0.3, inst=0.05)]
    for i in range(n):
        r0 = R * U(0.12, 0.86)
        a0 = U(0, TAU)
        passo = scegli((-1, 1)) * U(0.45, 0.75)
        ox, oy = U(-0.18, 0.18) * R, U(-0.18, 0.18) * R
        liv = U(0.15, 1.0)
        punti = []
        for k in range(U(5, 9).__int__()):
            a = a0 + passo * k
            r = r0 + U(-0.1, 0.1) * R
            x, y = r * math.cos(a) + ox, r * math.sin(a) + oy
            d = math.hypot(x, y)
            if d > R:
                x, y = x * R / d, y * R / d
            punti.append((x + cx, y + cy, z + spess + (cupola(x, y, R * 1.02, h, 0)) * liv + U(-0.025, 0.025)))
        metti(tubo(punti, spess, scegli(ms), lati=7, passi=6, schiaccia=piatto))


def nastri(n, R, h, z, colore='#ecc25f', c2=None, w=0.13, cx=0, cy=0, lungo=(3, 6), fritte=False):
    """Tagliatelle e lasagnette."""
    m = mat(colore, 0.5 if fritte else 0.3, c2=c2, scala=5, coat=0.1 if fritte else 0.35, sss=0.2,
            bump=0.012 if fritte else 0.003, bscala=22)
    for i in range(n):
        a0, r0 = U(0, TAU), R * U(0.1, 0.8)
        x, y = r0 * math.cos(a0), r0 * math.sin(a0)
        dirz = U(0, TAU)
        punti = []
        for k in range(int(U(*lungo))):
            d = math.hypot(x, y)
            if d > R * 0.92:
                dirz = math.atan2(-y, -x) + U(-0.6, 0.6)
            punti.append((x + cx, y + cy, z + 0.03 + cupola(x, y, R * 1.02, h, 0) * U(0.45, 1.0)))
            dirz += U(-1.1, 1.1)
            x += 0.2 * math.cos(dirz)
            y += 0.2 * math.sin(dirz)
        metti(nastro(punti, w * U(0.85, 1.1), 0.02, m, torsione=U(-1.6, 1.6), onda=0.012 if fritte else 0.004))


def _orecchietta(m):
    righe = []
    seg, an = 22, 10
    for i in range(an + 1):
        q = i / an
        r = 0.16 * q
        z = 0.085 * (1 - q * q) - (0.03 if q < 0.35 else 0) * (1 - q / 0.35) + (0.018 if q > 0.82 else 0)
        righe.append([(r * math.cos(TAU * j / seg), r * 0.9 * math.sin(TAU * j / seg),
                       z + 0.006 * math.sin(j * 5.3 + i * 2.1) * (1 if 0.2 < q < 0.8 else 0)) for j in range(seg)])
    sotto = [[(x * 0.93, y * 0.93, z - 0.035) for x, y, z in r] for r in reversed(righe)]
    v, f = griglia(righe + sotto, True)
    return maglia(v, f, m)


def orecchiette(n, R, h, z, colore='#e8c884', c2='#d9b266', cx=0, cy=0):
    m = mat(colore, 0.55, c2=c2, scala=6, bump=0.008, bscala=35, sss=0.25, inst=0.08, coat=0.15)
    protos = [_orecchietta(m) for _ in range(3)]
    for k in range(n):
        x, y = _sparsi(1, R * 0.95, cx, cy, 0)[0]
        liv = U(0.25, 1.0)
        ribalta = PI if rnd.random() < 0.18 else 0
        metti(scegli(protos), (x, y, z + 0.035 + cupola(x - cx, y - cy, R * 1.05, h, 0) * liv),
              (ribalta + U(-0.6, 0.6), U(-0.6, 0.6), U(0, TAU)), U(0.9, 1.1))


def conchigliette(n, R, h, z, colore='#ecd08a', cx=0, cy=0):
    m = mat(colore, 0.5, bump=0.006, bscala=40, sss=0.25, inst=0.08, coat=0.2)
    righe = []
    for i in range(12):
        u = i / 11
        w = 0.035 + 0.11 * math.sin(PI * u) ** 0.8
        righe.append([(0.3 * (u - 0.5), w * math.sin(t), w * 0.95 * (1 - math.cos(t)) * 0.8 + 0.004 * (j % 2))
                      for j, t in enumerate([-2.1 + 4.2 * k / 13 for k in range(14)])])
    sopra = [[(x, y * 0.82, zz * 0.82 + 0.02) for x, y, zz in r] for r in righe]
    v, f = griglia([a + b[::-1] for a, b in zip(righe, sopra)], True)
    me = maglia(v, f, m)
    for x, y in _sparsi(n, R * 0.95, cx, cy, 0.05):
        metti(me, (x, y, z + 0.015 + cupola(x - cx, y - cy, R * 1.05, h, 0) * U(0.25, 1)),
              (U(-1, 1), U(-0.5, 0.5), U(0, TAU)), U(0.85, 1.1))


def gnocchi(n, R, h, z, colore='#efd28c', cx=0, cy=0, taglia=1.0):
    m = mat(colore, 0.45, c2='#e3bd6e', scala=5, bump=0.008, bscala=30, sss=0.35, coat=0.25, inst=0.06)

    def riga(p, v):
        if v.z > 0.1:
            p.z *= 1 - 0.14 * max(0, math.sin(v.y * 16))
        return p
    protos = [bozzo(0.17, 0.125, 0.1, m, amp=0.05, div=4, forma=riga) for _ in range(3)]
    for x, y in _sparsi(n, R * 0.92, cx, cy):
        metti(scegli(protos), (x, y, z + 0.075 + cupola(x - cx, y - cy, R * 1.05, h, 0)), _rot(0.45), taglia * U(0.9, 1.1))


def maccheroncini(n, R, h, z, colore='#d9ad6c', c2='#a9783f', cx=0, cy=0, lungo=0.55, diam=0.055):
    """Fatti al ferretto: tubicini un po' storti, con un solco."""
    m = mat(colore, 0.55, c2=c2, scala=30, soglia=(0.5, 0.62), bump=0.008, bscala=30, sss=0.2, coat=0.15)
    for x, y in _sparsi(n, R * 0.8, cx, cy, 0.03):
        a = U(0, TAU)
        dx, dy = math.cos(a) * lungo / 2, math.sin(a) * lungo / 2
        zz = z + diam + cupola(x - cx, y - cy, R * 1.05, h, 0) * U(0.3, 1)
        punti = [(x - dx, y - dy, zz + U(-0.03, 0.03)), (x + U(-0.07, 0.07), y + U(-0.07, 0.07), zz + 0.02),
                 (x + dx, y + dy, zz + U(-0.03, 0.03))]
        metti(tubo(punti, diam, m, lati=10, passi=8))
        metti(tubo([punti[0], punti[1], punti[2]], diam * 0.16, mat('#6e4a22', 0.8), lati=5, passi=4)) if False else None
        for p, q in ((punti[0], punti[1]), (punti[2], punti[1])):
            dirz = (Vector(p) - Vector(q)).normalized()
            metti(toro(diam * 0.62, diam * 0.3, m, seg=14, lati=8), tuple(Vector(p)), dirz.to_track_quat('Z', 'Y').to_euler())


def tubettini(n, R, h, z, colore='#ecd080', cx=0, cy=0):
    m = mat(colore, 0.4, coat=0.3, sss=0.2, inst=0.08)
    seg = 36
    righe = []
    for r, zz in ((0.085, -0.08), (0.09, -0.075), (0.09, 0.075), (0.085, 0.08), (0.05, 0.08), (0.048, -0.08), (0.085, -0.08)):
        righe.append([((r + (0.006 * math.cos(j * PI) if r > 0.08 else 0)) * math.cos(TAU * j / seg),
                       (r + (0.006 * math.cos(j * PI) if r > 0.08 else 0)) * math.sin(TAU * j / seg), zz) for j in range(seg)])
    v, f = griglia(righe, True)
    me = maglia(v, f, m, liscio=False)
    for x, y in _sparsi(n, R * 0.94, cx, cy, 0.05):
        metti(me, (x, y, z + 0.08 + cupola(x - cx, y - cy, R * 1.05, h, 0) * U(0.2, 1)),
              (PI / 2 + U(-0.7, 0.7), U(-0.7, 0.7), U(0, TAU)), U(0.9, 1.05))


def sagne(n, R, h, z, colore='#ecd090', cx=0, cy=0):
    """Nastri attorcigliati a cavatappi."""
    m = mat(colore, 0.45, c2='#dcb86a', scala=6, bump=0.008, bscala=28, sss=0.25, coat=0.2, inst=0.06)
    for x, y in _sparsi(n, R * 0.72, cx, cy):
        a = U(0, TAU)
        L = U(0.75, 1.0)
        dx, dy = math.cos(a) * L / 2, math.sin(a) * L / 2
        zz = z + 0.11 + cupola(x - cx, y - cy, R * 1.05, h, 0) * U(0.3, 1)
        punti = [(x - dx, y - dy, zz), (x - dx * 0.3 + U(-0.1, 0.1), y - dy * 0.3 + U(-0.1, 0.1), zz + 0.03),
                 (x + dx * 0.3 + U(-0.1, 0.1), y + dy * 0.3 + U(-0.1, 0.1), zz + 0.02), (x + dx, y + dy, zz)]
        metti(nastro(punti, 0.21, 0.025, m, torsione=U(8, 11), passi=18))


# ------------------------------------------------------------ carne
def pezzi_carne(n, R, h, z, colore='#7a3b1c', c2='#4d210d', taglia=0.2, cx=0, cy=0, lucido=0.6, minimo=None):
    m = mat(colore, 0.3, c2=c2, scala=5, coat=lucido, bump=0.025, bscala=14)
    protos = [bozzo(taglia * U(0.9, 1.25), taglia * U(0.75, 1.0), taglia * U(0.55, 0.75), m, amp=0.28, freq=1.9, div=4)
              for _ in range(5)]
    for x, y in _sparsi(n, R, cx, cy, minimo):
        metti(scegli(protos), (x, y, z + taglia * 0.5 + cupola(x - cx, y - cy, R * 1.25, h, 0)), _rot(0.5), U(0.85, 1.1))


def fette(posti, colore='#a8603a', c2='#6d3418', a=0.55, b=0.4, alto=0.11, crosta=True):
    """Braciole, scaloppine, fette di arrosto: posti = [(x, y, z, angolo)]."""
    m = mat(colore, 0.32, c2=c2, scala=2.6, coat=0.5, bump=0.018, bscala=16)
    for x, y, z, ang in posti:
        metti(lastra(ovale(a * U(0.9, 1.1), b * U(0.9, 1.1), 40, mosso=0.12), alto, m, smusso=0.04, amp=0.05, cupola=0.03),
              (x, y, z), (U(-0.05, 0.05), U(-0.05, 0.05), ang))


def osso(punti, r=0.06):
    m = mat('#efe3c6', 0.45, c2='#dcc9a0', scala=8)
    metti(tubo(punti, lambda u: r * (1 + 0.5 * max(0, (u - 0.8) / 0.2)), m, lati=10))
    metti(bozzo(r * 1.5, r * 1.5, r * 1.2, m, amp=0.2, div=3), punti[-1])


def coscia(x, y, z, ang, colore='#c07a2e', c2='#7e4313', s=1.0):
    """Coscia di pollo (o coniglio): polpa a goccia e ossicino."""
    m = mat(colore, 0.28, c2=c2, scala=4, coat=0.6, bump=0.012, bscala=22)
    d = Vector((math.cos(ang), math.sin(ang), 0))
    base = Vector((x, y, z + 0.17 * s))

    def goccia(p, v):
        k = 1 - 0.45 * max(0, v.x)
        p.y *= k
        p.z *= k
        return p
    metti(bozzo(0.42 * s, 0.27 * s, 0.19 * s, m, amp=0.08, div=4, forma=goccia), base, (0, -0.08, ang))
    osso([base + d * 0.3 * s, base + d * 0.66 * s + Vector((0, 0, 0.04))], 0.055 * s)


def polpette(n, R, z, r=0.2, colore='#8b4a22', cx=0, cy=0, minimo=None):
    m = mat(colore, 0.35, c2='#5c2c12', scala=6, coat=0.4, bump=0.022, bscala=18)
    protos = [bozzo(r, r, r * 0.9, m, amp=0.1, div=4) for _ in range(4)]
    for x, y in _sparsi(n, R, cx, cy, minimo):
        metti(scegli(protos), (x, y, z + r * 0.75), _rot(0.3), U(0.85, 1.1))


# ------------------------------------------------------------ pesce e frutti di mare
def pesce(x, y, z, ang, L=1.7, colore='#d9543c', ventre='#f0b49a', pinne='#e8703c', s=1.0):
    """Pesce intero coricato sul fianco."""
    m = mat(colore, 0.25, c2=ventre, scala=1.7, coat=0.7, bump=0.01, bscala=30, soglia=(0.45, 0.66))
    mp = mat(pinne, 0.4, coat=0.3, alpha=0.95, bump=0.01, bscala=40)
    R = Vector((math.cos(ang), math.sin(ang), 0))
    N = Vector((-math.sin(ang), math.cos(ang), 0))
    P = Vector((x, y, z))
    punti = [P + R * (L * (u - 0.5)) + Vector((0, 0, 0.14 * s)) for u in (0, 0.2, 0.45, 0.7, 0.88, 1.0)]

    def rg(u):
        return s * max(0.045, 0.27 * math.sin(PI * min(1, u * 0.78 + 0.08)) ** 0.9 * (1 - 0.72 * max(0, u - 0.45) / 0.55))
    metti(tubo(punti, rg, m, lati=20, passi=8, schiaccia=0.55))

    def tri(a, b, c, alto=0.025):
        metti(lastra([(a.x, a.y), (b.x, b.y), (c.x, c.y)], alto, mp, smusso=0.008), (0, 0, z + 0.11 * s))
    coda = P + R * (L * 0.48)
    tri(coda, coda + R * 0.34 * s + N * 0.24 * s, coda + R * 0.2 * s)
    tri(coda, coda + R * 0.2 * s, coda + R * 0.34 * s - N * 0.24 * s)
    q = P + N * 0.2 * s
    tri(q - R * 0.25, q + N * 0.17 * s + R * 0.02, q + R * 0.22)
    occhio = P - R * (L * 0.37) + N * 0.05 * s + Vector((0, 0, 0.25 * s))
    metti(bozzo(0.062 * s, 0.062 * s, 0.035, mat('#f4e9c4', 0.1, coat=1), amp=0, div=3), occhio)
    metti(bozzo(0.032 * s, 0.032 * s, 0.022, mat('#171310', 0.05, coat=1), amp=0, div=2), occhio + Vector((0, 0, 0.028)))
    branchia = P - R * (L * 0.25) + Vector((0, 0, 0.27 * s))
    metti(tubo([branchia + N * 0.15 * s - Vector((0, 0, 0.08)), branchia + R * 0.07, branchia - N * 0.15 * s - Vector((0, 0, 0.08))],
               0.012, mat('#9c2f1e', 0.4), lati=6))


def tocchi_pesce(n, R, z, cx=0, cy=0, colore='#f6efe0', pelle='#9b9388', taglia=0.27, infarinato=False, h=0.0):
    """Baccalà, cernia: tocchi bianchi a scaglie (o dorati se infarinati e rosolati)."""
    if infarinato:
        m = mat('#e8b457', 0.42, c2='#b9721f', scala=4, coat=0.3, bump=0.025, bscala=20)
    else:
        m = mat(colore, 0.3, c2='#e3d8c2', scala=3, coat=0.4, sss=0.4, bump=0.012, bscala=10)

    def squadra(p, v):
        k = max(abs(v.x), abs(v.y), abs(v.z))
        return p * (1 + 0.35 * (1 / max(k, 0.6) - 1))
    for x, y in _sparsi(n, R, cx, cy):
        s = U(0.85, 1.1)
        zz = z + taglia * 0.45 + cupola(x - cx, y - cy, R * 1.2, h, 0)
        ang = U(0, TAU)
        metti(bozzo(taglia * 1.15, taglia * 0.85, taglia * 0.5, m, amp=0.14, div=4, forma=squadra), (x, y, zz), (0, 0, ang), s)
        if pelle and rnd.random() < 0.6:
            metti(bozzo(taglia * 0.8, taglia * 0.6, taglia * 0.08, mat(pelle, 0.3, c2='#5d574f', scala=9, coat=0.5), amp=0.2, div=3),
                  (x, y, zz + taglia * 0.5 * s), (0, 0, ang), s)


def carpaccio(n, R, z, cx=0, cy=0):
    m = mat('#f7efe2', 0.12, c2='#e8d3bd', scala=4, coat=0.8, trans=0.25, sss=0.3)
    for i, (x, y) in enumerate(_sparsi(n, R * 0.82, cx, cy, 0.22)):
        metti(lastra(ovale(U(0.24, 0.34), U(0.18, 0.26), 30, mosso=0.2), 0.022, m, smusso=0.007, amp=0.03),
              (x, y, z + 0.004 + 0.004 * (i % 6)), (U(-0.04, 0.04), U(-0.04, 0.04), U(0, TAU)))


def acciughe(posti, colore='#8a5b45', chiaro='#c9a58a'):
    m = mat(colore, 0.2, c2=chiaro, scala=9, coat=0.8, metal=0.25)
    for x, y, z, a in posti:
        d = Vector((math.cos(a), math.sin(a), 0)) * 0.24
        p = Vector((x, y, z))
        metti(nastro([p - d, p + Vector((U(-0.05, 0.05), U(-0.05, 0.05), 0.03)), p + d],
                     lambda u: 0.02 + 0.085 * math.sin(PI * u), 0.02, m))


def tentacoli(n, R, z, cx=0, cy=0, colore='#a4375a', ventre='#e8a9a6', L=1.1, r=0.11):
    m = mat(colore, 0.22, c2='#6e1f42', scala=5, coat=0.7, bump=0.012, bscala=25, sss=0.3)
    ms = mat(ventre, 0.3, coat=0.5, sss=0.3)
    ventosa = toro(0.026, 0.013, ms, seg=14, lati=8)
    for i in range(n):
        a = TAU * i / n + U(-0.3, 0.3)
        p = Vector((cx + R * 0.35 * math.cos(a), cy + R * 0.35 * math.sin(a), z + r + U(0, 0.14)))
        punti = [p.copy()]
        verso = scegli((-1, 1))
        d = a + PI / 2 * verso * 0.5
        passo = L / 6
        for k in range(7):
            p = p + Vector((math.cos(d), math.sin(d), 0)) * passo
            d += verso * (0.25 + 0.13 * k)
            passo *= 0.88
            p.z = z + r * (1 - k / 9) + (0.14 if k == 6 else 0.02)
            punti.append(p.copy())
        metti(tubo(punti, lambda u: r * (1 - 0.88 * u) + 0.008, m, lati=12, passi=8))
        fitti = len(punti) * 3
        from kit import liscia
        path = liscia(punti, 8)
        for k in range(3, len(path) - 3, max(1, len(path) // fitti * 1)):
            u = k / len(path)
            q = path[k]
            t = (path[k + 1] - path[k - 1]).normalized()
            lato = t.cross(Vector((0, 0, 1))).normalized() * verso
            rr = r * (1 - 0.88 * u) + 0.008
            dirz = (lato * 0.8 + Vector((0, 0, 0.65))).normalized()
            metti(ventosa, q + dirz * rr * 0.95, dirz.to_track_quat('Z', 'Y').to_euler(), 0.45 + (1 - u) * 0.75)


def anelli_seppia(n, R, z, cx=0, cy=0, h=0.0):
    m = mat('#f3e6da', 0.2, c2='#e2bfae', scala=5, coat=0.7, sss=0.4)
    me = toro(0.12, 0.038, m, seg=30, lati=12, mosso=0.2, schiaccia=1.4)
    for x, y in _sparsi(n, R, cx, cy):
        metti(me, (x, y, z + 0.05 + cupola(x - cx, y - cy, R * 1.2, h, 0)), _rot(0.5), U(0.75, 1.15))


def ciuffi(n, R, z, cx=0, cy=0):
    """Ciuffetti di seppioline."""
    m = mat('#caa3b0', 0.25, c2='#8d5a72', scala=9, coat=0.7, sss=0.3)
    for x, y in _sparsi(n, R, cx, cy):
        for k in range(7):
            a = TAU * k / 7 + U(-0.2, 0.2)
            metti(tubo([(x, y, z + 0.1), (x + 0.09 * math.cos(a), y + 0.09 * math.sin(a), z + 0.13),
                        (x + 0.2 * math.cos(a + 0.4), y + 0.2 * math.sin(a + 0.4), z + 0.06)],
                       lambda u: 0.028 * (1 - u) + 0.006, m, lati=8))


def gambero(x, y, z, ang, s=1.0, rosso=False):
    m = mat('#d8321c' if rosso else '#ef6f37', 0.22, c2='#f7b189', scala=7, coat=0.8, sss=0.3)
    mr = mat('#d9421f', 0.3, coat=0.6)
    punti = []
    for k in range(8):
        t = k / 7
        a = ang + t * 3.9
        r = 0.27 * s * (1 - 0.18 * t)
        punti.append((x + r * math.cos(a), y + r * math.sin(a), z + 0.1 * s + 0.03 * math.sin(t * PI)))
    metti(tubo(punti, lambda u: s * (0.115 - 0.08 * u) * (1 - 0.16 * max(0, math.sin(u * 40)) ** 6), m, lati=14, passi=10))
    fine = Vector(punti[-1])
    d = (fine - Vector(punti[-2])).normalized()
    n_ = Vector((-d.y, d.x, 0))
    for lato in (-1, 0, 1):
        metti(nastro([fine, fine + d * 0.1 * s + n_ * lato * 0.06 * s, fine + d * 0.19 * s + n_ * lato * 0.12 * s],
                     lambda u: s * 0.075 * math.sin(PI * (u * 0.8 + 0.1)), 0.014, mr))
    testa = Vector(punti[0])
    fuori = (testa - Vector(punti[1])).normalized()
    for lato in (-1, 1):
        lato_v = Vector((-fuori.y, fuori.x, 0)) * lato
        metti(tubo([testa, testa + fuori * 0.16 * s + lato_v * 0.14 * s + Vector((0, 0, 0.08)),
                    testa + lato_v * 0.45 * s + Vector((0, 0, 0.02))], 0.007 * s, mr, lati=5))
    metti(bozzo(0.026 * s, 0.026 * s, 0.026 * s, mat('#1a0f0c', 0.05, coat=1), amp=0, div=2),
          testa + Vector((0, 0, 0.09 * s)))


def _valva(a, b, c, m, righe=0, n_u=40, n_v=14):
    out = []
    for i in range(n_v + 1):
        q = i / n_v * PI / 2
        riga = []
        for j in range(n_u):
            t = TAU * j / n_u
            punta = 1 - 0.32 * max(0, -math.cos(t)) ** 2
            k = 1 + (0.035 * math.cos(t * righe) if righe else 0)
            riga.append((a * math.cos(t) * math.cos(q) * k, b * math.sin(t) * math.cos(q) * punta * k, -c * math.sin(q)))
        out.append(riga)
    dentro = [[(x * 0.92, y * 0.92, z * 0.72) for x, y, z in r] for r in reversed(out)]
    v, f = griglia(out + dentro, True)
    return maglia(v, f, m)


def cozze(n, R, z, cx=0, cy=0, h=0.0, minimo=None, chiuse=0.0):
    guscio = mat('#141a26', 0.18, c2='#2b3a55', scala=6, coat=0.8)
    polpa = mat('#ef8f2e', 0.3, c2='#f6c470', scala=6, coat=0.7, sss=0.4)
    v = _valva(0.3, 0.16, 0.11, guscio)
    for x, y in _sparsi(n, R, cx, cy, minimo):
        a = U(0, TAU)
        zz = z + 0.11 + cupola(x - cx, y - cy, R * 1.2, h, 0)
        if rnd.random() < chiuse:
            metti(v, (x, y, zz), (U(-0.3, 0.3), U(-0.3, 0.3), a))
            metti(v, (x, y, zz), (PI, U(-0.2, 0.2), -a))
            continue
        metti(v, (x, y, zz), (U(-0.25, 0.25), U(-0.25, 0.25), a))
        metti(bozzo(0.17, 0.095, 0.055, polpa, amp=0.22, freq=2.4, div=3), (x, y, zz), (0, 0, a))
        metti(toro(0.075, 0.018, mat('#c96a1e', 0.3, coat=0.6), seg=24, lati=8), (x + 0.02, y, zz + 0.045), (0, 0, a))


def vongole(n, R, z, cx=0, cy=0, h=0.0, colore='#d8c3a0', c2='#8d735a', taglia=1.0, chiuse=0.35):
    guscio = mat(colore, 0.3, c2=c2, scala=9, coat=0.5, bump=0.004, bscala=40, inst=0.15)
    polpa = mat('#e9995a', 0.3, c2='#f4c48c', scala=9, coat=0.7, sss=0.4)
    v = _valva(0.2 * taglia, 0.165 * taglia, 0.085 * taglia, guscio, righe=34)
    for x, y in _sparsi(n, R, cx, cy):
        a = U(0, TAU)
        zz = z + 0.09 * taglia + cupola(x - cx, y - cy, R * 1.2, h, 0)
        if rnd.random() < chiuse:
            metti(v, (x, y, zz), (PI + U(-0.4, 0.4), U(-0.4, 0.4), a))
            continue
        metti(v, (x, y, zz), (U(-0.3, 0.3), U(-0.3, 0.3), a))
        metti(bozzo(0.1 * taglia, 0.07 * taglia, 0.036, polpa, amp=0.45, freq=2.6, div=3), (x, y, zz), (0, 0, a))


def ricci_lingue(n, R, z, cx=0, cy=0, h=0.0):
    m = mat('#e8731a', 0.3, c2='#c2500e', scala=14, coat=0.6, sss=0.4, bump=0.012, bscala=45)
    me = bozzo(0.14, 0.048, 0.032, m, amp=0.1, div=3)
    for x, y in _sparsi(n, R, cx, cy):
        metti(me, (x, y, z + 0.035 + cupola(x - cx, y - cy, R * 1.15, h, 0)), _rot(0.3), U(0.75, 1.15))


def riccio_aperto(x, y, z, r=0.42):
    nero = mat('#241a22', 0.35, c2='#4a2f45', scala=8, coat=0.4)
    metti(tornio([(0, 0), (r * 0.8, 0.02), (r, r * 0.45), (r * 0.9, r * 0.52), (r * 0.82, r * 0.46), (r * 0.6, r * 0.2), (0, r * 0.16)],
                 nero, 40), (x, y, z))
    spina = tubo([(0, 0, 0), (0, 0, 0.26)], lambda u: 0.016 * (1 - u) + 0.002, nero, lati=6, passi=3)
    for _ in range(170):
        a, q = U(0, TAU), U(-0.15, 0.75)
        d = Vector((math.cos(a) * math.cos(q), math.sin(a) * math.cos(q), math.sin(q) * 0.6))
        metti(spina, Vector((x, y, z + r * 0.25)) + d * r * 0.92, d.to_track_quat('Z', 'Y').to_euler(), U(0.6, 1.1))
    lingua = bozzo(0.17, 0.05, 0.035, mat('#ef7d18', 0.3, c2='#c95a0c', scala=14, coat=0.6, sss=0.4, bump=0.012, bscala=45), amp=0.1, div=3)
    for k in range(5):
        a = TAU * k / 5
        metti(lingua, (x + r * 0.34 * math.cos(a), y + r * 0.34 * math.sin(a), z + r * 0.3), (0, -0.25, a))


def granchio(x, y, z, ang, s=1.0):
    m = mat('#d95a24', 0.28, c2='#a22f14', scala=6, coat=0.6, bump=0.01, bscala=25)
    metti(bozzo(0.3 * s, 0.22 * s, 0.11 * s, m, amp=0.08, div=4), (x, y, z + 0.12 * s), (0, 0, ang))
    ca, sa = math.cos(ang), math.sin(ang)

    def pt(u, v, w):
        return (x + (u * ca - v * sa) * s, y + (u * sa + v * ca) * s, z + w * s)
    for lato in (-1, 1):
        for k, u in enumerate((-0.17, -0.02, 0.13)):
            metti(tubo([pt(u, lato * 0.17, 0.11), pt(u - 0.08, lato * 0.38, 0.19), pt(u - 0.17, lato * 0.5, 0.03)],
                       lambda t: s * (0.035 - 0.027 * t), m, lati=8, passi=3))
        metti(tubo([pt(0.2, lato * 0.14, 0.11), pt(0.36, lato * 0.3, 0.14), pt(0.45, lato * 0.2, 0.13)], 0.04 * s, m, lati=10))
        for dv in (0.035, -0.035):
            metti(tubo([pt(0.44, lato * 0.2, 0.13), pt(0.55, lato * (0.17 + dv * 2.2), 0.13), pt(0.63, lato * (0.15 + dv * 0.4), 0.12)],
                       lambda t: s * (0.045 - 0.038 * t), m, lati=8))
        metti(bozzo(0.03 * s, 0.03 * s, 0.03 * s, mat('#171310', 0.05, coat=1), amp=0, div=2), pt(0.27, lato * 0.07, 0.2))


# ------------------------------------------------------------ verdure e odori
def _foglia(m, L, W, piega=0.05, onda=0.02, n=10):
    righe = []
    for i in range(n + 1):
        u = i / n
        w = W * math.sin(PI * min(0.999, u * 0.92 + 0.04)) ** 0.85
        riga = []
        for j in range(7):
            v = j / 6 * 2 - 1
            riga.append((L * (u - 0.5), v * w * (1 + 0.12 * math.sin(u * 22 + j)),
                         piega * v * v + onda * math.sin(u * 13 + v * 4) * abs(v) + 0.04 * math.sin(PI * u)))
        righe.append(riga)
    sotto = [[(x, y, z - 0.008) for x, y, z in r] for r in righe]
    v, f = griglia([a + b[::-1] for a, b in zip(righe, sotto)], True)
    return maglia(v, f, m)


def foglie(n, R, z, colore='#3f6b22', c2='#2c4f16', L=0.5, W=0.14, cx=0, cy=0, h=0.0, onda=0.035, lucido=0.45, costa=None):
    """Verdure cotte, foglie di basilico, alloro."""
    m = mat(colore, 0.3, c2=c2, scala=6, coat=lucido, bump=0.006, bscala=30)
    protos = [_foglia(m, L * U(0.8, 1.15), W * U(0.8, 1.2), U(0.02, 0.09), onda) for _ in range(5)]
    mc = mat(costa, 0.35, coat=0.4) if costa else None
    for x, y in _sparsi(n, R, cx, cy, 0.02):
        zz = z + 0.02 + cupola(x - cx, y - cy, R * 1.15, h, 0) * U(0.35, 1)
        a = U(0, TAU)
        metti(scegli(protos), (x, y, zz), (U(-0.5, 0.5), U(-0.3, 0.3), a), U(0.8, 1.15))
        if mc and rnd.random() < 0.5:
            d = Vector((math.cos(a), math.sin(a), 0)) * L * 0.45
            metti(tubo([Vector((x, y, zz + 0.04)) - d, Vector((x, y, zz + 0.07)), Vector((x, y, zz + 0.04)) + d], 0.018, mc, lati=6))


def basilico(x, y, z, n=3, s=1.0):
    m = mat('#3f8c25', 0.35, c2='#2f6e1c', scala=5, coat=0.45, bump=0.01, bscala=16)
    for k in range(n):
        a = TAU * k / n + U(-0.4, 0.4)
        L = U(0.34, 0.44) * s
        metti(_foglia(m, L, L * 0.34, 0.07, 0.012),
              (x + math.cos(a) * L * 0.4, y + math.sin(a) * L * 0.4, z + 0.01 * k), (U(-0.15, 0.15), -0.12, a))


def trito(n, R, z, colore='#3f7d1f', cx=0, cy=0, h=0.0, s=1.0):
    """Prezzemolo tritato, finocchietto, briciole verdi."""
    m = mat(colore, 0.5, inst=0.3)
    protos = [lastra(ovale(0.033 * s, 0.02 * s, 9, mosso=0.6, freq=4), 0.008, m, smusso=0.002) for _ in range(4)]
    for _ in range(n):
        r, a = R * math.sqrt(rnd.random()), U(0, TAU)
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        metti(scegli(protos), (x, y, z + cupola(x - cx, y - cy, R * 1.1, h, 0) + U(0, 0.02)), _rot(0.7), U(0.7, 1.25))


def ciuffetto(x, y, z, colore='#5d8a2c', s=1.0):
    """Finocchietto, nepitella, rosmarino: un rametto."""
    m = mat(colore, 0.55, inst=0.15)
    a = U(0, TAU)
    d = Vector((math.cos(a), math.sin(a), 0))
    p = Vector((x, y, z))
    stelo = [p - d * 0.28 * s, p + Vector((0, 0, 0.04)), p + d * 0.28 * s]
    metti(tubo(stelo, 0.011 * s, m, lati=6))
    ago = tubo([(0, 0, 0), (0.05, 0, 0.012), (0.13, 0, 0.0)], lambda u: 0.009 * s * (1 - u * 0.8), m, lati=5, passi=3)
    for k in range(34):
        u = k / 34
        q = p + d * (u - 0.5) * 0.56 * s + Vector((0, 0, 0.04 * math.sin(PI * u)))
        metti(ago, q, (0, U(-0.3, 0.1), a + scegli((-1, 1)) * U(0.5, 1.4)), U(0.6, 1.1) * s)


def alloro(x, y, z, ang, s=1.0):
    m = mat('#5a6b2f', 0.35, c2='#48571f', scala=4, coat=0.35)
    metti(_foglia(m, 0.55 * s, 0.13 * s, 0.03, 0.006), (x, y, z + 0.02), (U(-0.1, 0.1), U(-0.1, 0.1), ang))


def tondi(n, R, z, r, colore, c2=None, cx=0, cy=0, h=0.0, lucido=0.35, schiaccia=(1, 1, 0.9), minimo=None, sparso=False, rug=0.0):
    """Ceci, piselli, fave, capperi, pinoli, olive: palline sparse sulla cupola."""
    m = mat(colore, 0.35, c2=c2, scala=6, coat=lucido, sss=0.2, inst=0.1, bump=rug, bscala=20)
    protos = [bozzo(r * schiaccia[0], r * schiaccia[1], r * schiaccia[2], m, amp=0.07, div=3) for _ in range(3)]
    posti = _sparsi(n, R, cx, cy, minimo if minimo is not None else (None if sparso else r * 1.7))
    for x, y in posti:
        zz = z + r * schiaccia[2] * 0.8 + cupola(x - cx, y - cy, R * 1.12, h, 0)
        metti(scegli(protos), (x, y, zz), _rot(0.5), U(0.88, 1.1))


def dadi(n, R, z, lato, colore, c2=None, cx=0, cy=0, h=0.0, lucido=0.3, rough=0.4, rug=0.008, spesso=0.8):
    """Patate, pane fritto, melanzane, zucca a dadini."""
    m = mat(colore, rough, c2=c2, scala=5, coat=lucido, bump=rug, bscala=22, inst=0.08)
    protos = [scatola(lato * U(0.85, 1.15), lato * U(0.85, 1.15), lato * spesso, m, lato * 0.18) for _ in range(4)]
    for x, y in _sparsi(n, R, cx, cy, lato * 1.05):
        zz = z + 0.008 + cupola(x - cx, y - cy, R * 1.12, h, 0)
        metti(scegli(protos), (x, y, zz), (U(-0.45, 0.45), U(-0.45, 0.45), U(0, TAU)), U(0.9, 1.1))


def rondelle(n, R, z, r, dentro, buccia=None, cx=0, cy=0, h=0.0, spess=0.06, ondulate=0.12, dorato=None, centro=None):
    """Patate, zucchine, limone, melanzane a fette."""
    m = mat(dentro, 0.3, c2=dorato, scala=3.5, coat=0.45, sss=0.2, bump=0.004, bscala=20, soglia=(0.45, 0.65))
    fetta = lastra(ovale(r, r * 0.92, 36, mosso=ondulate), spess, m, smusso=spess * 0.3, amp=0.02)
    bc = toro(r * 0.96, spess * 0.42, mat(buccia, 0.35, coat=0.5), seg=40, lati=8) if buccia else None
    for x, y in _sparsi(n, R, cx, cy, r * 1.1):
        zz = z + 0.012 + cupola(x - cx, y - cy, R * 1.1, h, 0) * U(0.6, 1)
        rot = (U(-0.25, 0.25), U(-0.25, 0.25), U(0, TAU))
        metti(fetta, (x, y, zz), rot)
        if bc:
            o = metti(bc, (x, y, zz + spess / 2), rot)
            o.scale = (1, 0.92, 1)
        if centro:
            metti(bozzo(r * 0.42, r * 0.38, 0.008, mat(centro, 0.4, coat=0.5), amp=0.15, div=3), (x, y, zz + spess), rot)


def strisce(n, R, z, colore='#c8271a', c2='#8f130c', cx=0, cy=0, h=0.0, w=0.14, L=0.55):
    """Peperoni a falde, cipolla stufata."""
    m = mat(colore, 0.2, c2=c2, scala=4, coat=0.65, sss=0.2, bump=0.005, bscala=18)
    for x, y in _sparsi(n, R, cx, cy, 0.03):
        a = U(0, TAU)
        d = Vector((math.cos(a), math.sin(a), 0)) * L / 2 * U(0.7, 1.2)
        zz = z + 0.02 + cupola(x - cx, y - cy, R * 1.15, h, 0) * U(0.4, 1)
        p = Vector((x, y, zz))
        lato = Vector((-d.y, d.x, 0)).normalized() * U(-0.16, 0.16)
        metti(nastro([p - d, p + lato + Vector((0, 0, 0.05)), p + d], lambda u: w * (0.35 + 0.65 * math.sin(PI * u) ** 0.5), 0.028, m))


def cipolla_anelli(n, R, z, cx=0, cy=0, h=0.0, colore='#e9cf9a', r=0.14):
    m = mat(colore, 0.2, coat=0.6, trans=0.25, sss=0.3)
    for x, y in _sparsi(n, R, cx, cy):
        metti(toro(r * U(0.6, 1.2), 0.018, m, seg=36, lati=8, arco=U(2.6, TAU)),
              (x, y, z + 0.02 + cupola(x - cx, y - cy, R * 1.15, h, 0) * U(0.5, 1)), _rot(0.45))


def pomodorini(n, R, z, cx=0, cy=0, h=0.0, r=0.14, meta=True):
    m = mat('#d9331d', 0.18, c2='#b51e10', scala=4, coat=0.8, sss=0.3)
    polpa = mat('#e8603a', 0.25, c2='#f2a95c', scala=18, coat=0.7, sss=0.4)
    cup = tornio([(0, -r * 0.8), (r * 0.6, -r * 0.65), (r * 0.95, -r * 0.3), (r, 0), (r * 0.82, 0.0), (0, -0.012)], m, 28)
    for x, y in _sparsi(n, R, cx, cy):
        zz = z + r * 0.8 + cupola(x - cx, y - cy, R * 1.15, h, 0)
        rot = (U(-0.6, 0.6), U(-0.6, 0.6), U(0, TAU))
        if meta:
            metti(cup, (x, y, zz), rot)
            metti(bozzo(r * 0.78, r * 0.78, 0.018, polpa, amp=0.1, div=3), (x, y, zz - 0.004), rot)
        else:
            metti(bozzo(r, r, r * 0.92, m, amp=0.03, div=4), (x, y, zz), rot)


def fagiolini(n, R, z, cx=0, cy=0, h=0.0):
    m = mat('#6f9b2c', 0.28, c2='#57801f', scala=4, coat=0.5, bump=0.004, bscala=25)
    for x, y in _sparsi(n, R * 0.6, cx, cy, 0.04):
        a = U(-0.5, 0.5)
        d = Vector((math.cos(a), math.sin(a), 0)) * U(0.55, 0.75)
        zz = z + 0.04 + cupola(x - cx, y - cy, R * 1.1, h, 0) * U(0.3, 1)
        p = Vector((x, y, zz))
        metti(tubo([p - d, p + Vector((0, U(-0.1, 0.1), 0.03)), p + d], lambda u: 0.012 + 0.032 * math.sin(PI * u) ** 0.3, m, lati=9))


def carciofi_spicchi(n, R, z, cx=0, cy=0, fritti=False):
    if fritti:
        m = mat('#e5ad3c', 0.45, c2='#a96a16', scala=7, coat=0.25, bump=0.03, bscala=22)
        cuore = m
    else:
        m = mat('#8c9444', 0.32, c2='#6e4a5e', scala=4, coat=0.45, sss=0.2, soglia=(0.48, 0.68))
        cuore = mat('#d9cf8d', 0.35, c2='#b9b466', scala=6, coat=0.45, sss=0.3)
    for x, y in _sparsi(n, R, cx, cy):
        a = U(0, TAU)
        p = Vector((x, y, z + (0.05 if fritti else 0.11)))
        d = Vector((math.cos(a), math.sin(a), 0))
        nn = Vector((-d.y, d.x, 0))
        metti(bozzo(0.24, 0.13, 0.05 if fritti else 0.095, cuore, amp=0.15, div=4), p, (U(-0.2, 0.2), U(-0.2, 0.2), a))
        for k in range(7):
            u = (k - 3) / 3
            f = _foglia(m, 0.3 - 0.05 * abs(u), 0.075, 0.05, 0.004 if not fritti else 0.02, 8)
            metti(f, p + d * 0.1 + nn * u * 0.07 + Vector((0, 0, 0.055 - 0.025 * abs(u))), (U(-0.15, 0.15), U(-0.25, -0.05), a + u * 0.25))


def cardi(n, R, z, cx=0, cy=0):
    m = mat('#d8c98a', 0.35, c2='#b9933f', scala=3.5, coat=0.45, sss=0.2)
    for x, y in _sparsi(n, R * 0.85, cx, cy, 0.06):
        a = U(-0.4, 0.4)
        d = Vector((math.cos(a), math.sin(a), 0)) * U(0.22, 0.32)
        p = Vector((x, y, z + 0.06 + U(0, 0.08)))
        metti(nastro([p - d, p + Vector((0, 0, 0.03)), p + d], 0.17, 0.055, m))
        for off in (-0.05, 0, 0.05):
            o = Vector((-d.y, d.x, 0)).normalized() * off + Vector((0, 0, 0.045))
            metti(tubo([p - d + o, p + o + Vector((0, 0, 0.033)), p + d + o], 0.012, m, lati=6))


def funghi(n, R, z, cx=0, cy=0, h=0.0):
    m = mat('#e8d3ac', 0.3, c2='#c69d68', scala=4, coat=0.5, sss=0.3)
    b = mat('#8a5a30', 0.35, c2='#6b4220', scala=6, coat=0.4)
    cont = [(-0.09, -0.2), (0.09, -0.2), (0.075, 0.02), (0.23, 0.03), (0.2, 0.13), (0.1, 0.2), (0, 0.22),
            (-0.1, 0.2), (-0.2, 0.13), (-0.23, 0.03), (-0.075, 0.02)]
    fetta = lastra(cont, 0.045, m, smusso=0.014)
    capp = [(0.23 * math.cos(t), 0.04 + 0.185 * math.sin(t)) for t in [PI * i / 16 for i in range(17)]]
    calotta = tubo([(x, y, 0.035) for x, y in capp], 0.028, b, lati=8, passi=3)
    for x, y in _sparsi(n, R, cx, cy):
        rot = (U(-0.35, 0.35), U(-0.35, 0.35), U(0, TAU))
        zz = z + 0.02 + cupola(x - cx, y - cy, R * 1.15, h, 0) * U(0.5, 1)
        s = U(0.8, 1.1)
        metti(fetta, (x, y, zz), rot, s)
        metti(calotta, (x, y, zz), rot, s)


def oliva(x, y, z, colore='#5c3a58', s=1.0):
    m = mat(colore, 0.18, c2='#2f1c34' if colore.startswith('#5') else '#7f8f2e', scala=4, coat=0.7, sss=0.2)
    metti(bozzo(0.14 * s, 0.105 * s, 0.1 * s, m, amp=0.03, div=4), (x, y, z + 0.09 * s), _rot(0.3))


def peperoncino(x, y, z, ang, s=1.0):
    m = mat('#c81d12', 0.15, c2='#8f0f08', scala=4, coat=0.8, sss=0.25)
    d = Vector((math.cos(ang), math.sin(ang), 0))
    n = Vector((-d.y, d.x, 0))
    p = Vector((x, y, z + 0.07 * s))
    punti = [p - d * 0.28 * s, p + n * 0.04 * s, p + d * 0.2 * s + n * 0.04 * s, p + d * 0.38 * s - n * 0.06 * s]
    metti(tubo(punti, lambda u: s * (0.078 * (1 - u ** 1.6) + 0.006), m, lati=14))
    v = mat('#4d7a1e', 0.5)
    metti(tubo([punti[0], punti[0] - d * 0.07 * s + Vector((0, 0, 0.04)), punti[0] - d * 0.13 * s + Vector((0, 0, 0.09))],
               0.022 * s, v, lati=8))
    metti(bozzo(0.06 * s, 0.06 * s, 0.035 * s, v, amp=0.2, div=3), punti[0])


def limone(x, y, z, tipo='meta', s=1.0, ang=0.0):
    buccia = mat('#f0c419', 0.35, c2='#e8b10d', scala=5, coat=0.4, bump=0.008, bscala=45)
    polpa = mat('#f6dc62', 0.15, c2='#fbeea6', scala=14, coat=0.8, sss=0.4, trans=0.15)
    bianco = mat('#fbf5d8', 0.4)
    R = 0.34 * s
    if tipo == 'fetta':
        metti(lastra(ovale(R * 0.86, R * 0.86, 40), 0.06, polpa, smusso=0.01), (x, y, z), (0, 0, ang))
        metti(toro(R * 0.9, 0.032 * s, buccia, lati=10), (x, y, z + 0.03))
        for k in range(8):
            a = TAU * k / 8
            metti(tubo([(x, y, z + 0.063), (x + R * 0.8 * math.cos(a), y + R * 0.8 * math.sin(a), z + 0.063)], 0.008, bianco, lati=5))
        return
    if tipo == 'spicchio':
        def mezza(p, v):
            if v.y < 0:
                p.y *= 0.05
            return p
        metti(bozzo(R * 1.25, R * 0.7, R * 0.55, buccia, amp=0.02, div=5, forma=mezza), (x, y, z + R * 0.45), (0, 0, ang))
        metti(lastra([(a, b * 0.55) for a, b in ovale(R * 1.1, R * 0.85, 30)], 0.02, polpa, smusso=0.005),
              (x, y, z + R * 0.45), (PI / 2, 0, ang))
        return
    metti(tornio([(0, 0), (R * 0.55, 0.03), (R * 0.92, R * 0.35), (R, R * 0.75), (R * 0.94, R * 0.8), (0, R * 0.8)], buccia, 40), (x, y, z))
    metti(lastra(ovale(R * 0.85, R * 0.85, 40), 0.012, polpa, smusso=0.003), (x, y, z + R * 0.8))
    for k in range(9):
        a = TAU * k / 9 + 0.2
        metti(tubo([(x, y, z + R * 0.8 + 0.015), (x + R * 0.8 * math.cos(a), y + R * 0.8 * math.sin(a), z + R * 0.8 + 0.015)],
                   0.007, bianco, lati=5))


def aglio(x, y, z, s=1.0):
    m = mat('#f1e8da', 0.45, c2='#d9c4cf', scala=4)

    def testa(p, v):
        a = math.atan2(v.y, v.x)
        k = 1 - 0.09 * abs(math.sin(a * 4)) ** 0.4 + 0.09
        p.x *= k
        p.y *= k
        if v.z > 0.55:
            p.z += (v.z - 0.55) ** 2 * 0.55 * s
        return p
    metti(bozzo(0.22 * s, 0.22 * s, 0.17 * s, m, amp=0.02, div=5, forma=testa), (x, y, z + 0.16 * s))


def scaglie(n, R, z, colore='#f3e3ae', cx=0, cy=0, h=0.0, s=1.0, sottili=True):
    """Formaggio a scaglie o grattugiato."""
    m = mat(colore, 0.45, sss=0.4, inst=0.08)
    if sottili:
        protos = [lastra(ovale(0.09 * s, 0.055 * s, 14, mosso=0.5, freq=3), 0.012, m, smusso=0.003) for _ in range(5)]
    else:
        protos = [bozzo(0.05 * s, 0.009 * s, 0.007 * s, m, amp=0.2, div=2) for _ in range(4)]
    for _ in range(n):
        r, a = R * math.sqrt(rnd.random()), U(0, TAU)
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        metti(scegli(protos), (x, y, z + cupola(x - cx, y - cy, R * 1.1, h, 0) + U(0.0, 0.05)), _rot(0.7), U(0.7, 1.2))


def polvere(n, R, z, colore, cx=0, cy=0, h=0.0, r=0.012):
    """Pepe, pangrattato, cannella, zucchero a velo."""
    m = mat(colore, 0.7, inst=0.25)
    me = bozzo(r, r, r * 0.6, m, amp=0.3, div=1, liscio=False)
    for _ in range(n):
        rr, a = R * math.sqrt(rnd.random()), U(0, TAU)
        x, y = cx + rr * math.cos(a), cy + rr * math.sin(a)
        metti(me, (x, y, z + cupola(x - cx, y - cy, R * 1.05, h, 0) + U(0, 0.008)), _rot(1), U(0.5, 1.4))


def uovo(x, y, z, s=1.0, sodo=False, guscio=False):
    if guscio:
        metti(bozzo(0.29 * s, 0.22 * s, 0.22 * s, mat('#d99a5e', 0.35, c2='#c98345', scala=14, coat=0.3), amp=0.01, div=4),
              (x, y, z + 0.2 * s), (0, 0, U(0, 3)))
        return
    metti(lastra(ovale(0.32 * s, 0.27 * s, 30, mosso=0.2), 0.07, mat('#fbf8ee', 0.2, coat=0.6, sss=0.3), smusso=0.02, cupola=0.02),
          (x, y, z))
    metti(bozzo(0.12 * s, 0.12 * s, 0.08 * s, mat('#f5a812', 0.12, coat=0.9, sss=0.4), amp=0, div=4), (x, y, z + 0.09))


def fetta_pane(x, y, z, ang, s=1.0, tostata=True):
    crosta = mat('#a2621f', 0.55, c2='#7a430f', scala=5, bump=0.02, bscala=18)
    mollica = mat('#eed49a' if tostata else '#f3e4bd', 0.8, c2='#d3a04e' if tostata else '#e6cf9d', scala=3.5, bump=0.035, bscala=16)
    cont = [(0.5 * math.cos(t) * (1 if math.sin(t) > 0 else 0.9), 0.3 * math.sin(t) + (0.05 if math.sin(t) > 0 else 0))
            for t in [TAU * i / 36 for i in range(36)]]
    cont = [(a * s, b * s) for a, b in cont]
    metti(lastra(cont, 0.14 * s, crosta, smusso=0.04), (x, y, z), (0, 0, ang))
    metti(lastra([(a * 0.86, b * 0.82) for a, b in cont], 0.02, mollica, smusso=0.006, amp=0.02), (x, y, z + 0.135 * s), (0, 0, ang))


def mandorla(x, y, z, pelata=False, rot=None, s=1.0):
    m = mat('#ecd9ae' if pelata else '#a86a33', 0.45, c2='#dcc18a' if pelata else '#86501f', scala=12, bump=0.006, bscala=40)

    def punta(p, v):
        p.y *= 1 - 0.35 * max(0, v.x) ** 2
        return p
    metti(bozzo(0.115 * s, 0.07 * s, 0.042 * s, m, amp=0.02, div=4, forma=punta), (x, y, z + 0.04 * s),
          rot or (U(-0.2, 0.2), U(-0.2, 0.2), U(0, TAU)))


def sedano(n, R, z, cx=0, cy=0, h=0.0):
    """Pezzetti di sedano a mezzaluna."""
    m = mat('#a9c964', 0.28, c2='#c4dc8a', scala=6, coat=0.5, sss=0.35)
    me = toro(0.11, 0.04, m, seg=20, lati=10, arco=2.6, schiaccia=1.3)
    for x, y in _sparsi(n, R, cx, cy):
        metti(me, (x, y, z + 0.05 + cupola(x - cx, y - cy, R * 1.2, h, 0)), _rot(0.3), U(0.85, 1.15))
