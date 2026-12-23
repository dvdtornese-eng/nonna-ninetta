"""Dolci, pane e le ultime forme."""
import math

from mathutils import Vector, noise

from kit import (TAU, PI, rnd, U, scegli, mat, metti, maglia, griglia, tornio, bozzo, tubo, nastro, lastra,
                 ovale, toro, scatola, nel_cerchio, cupola)
import cibi as c


def frolla(tono=0):
    col = [('#e9b660', '#c4802c'), ('#d99a42', '#a5641c'), ('#efca7e', '#d39a44')][tono]
    return mat(col[0], 0.55, c2=col[1], scala=2.4, bump=0.022, bscala=17, sss=0.15, soglia=(0.4, 0.68))


def briciole(n, punto, colore='#c9903f'):
    """Briciole sulla tovaglia."""
    m = mat(colore, 0.7, inst=0.2)
    me = bozzo(0.022, 0.018, 0.012, m, amp=0.4, div=2)
    for _ in range(n):
        metti(me, (punto[0] + U(-0.5, 0.5), punto[1] + U(-0.25, 0.25), punto[2] + 0.01), (0, 0, U(0, 6)), U(0.4, 1.4))


def biscotto(x, y, z, ang, forma='rett', tono=0, rot=(0, 0), righe=True):
    if forma == 'rett':
        cont = []
        a, b, r = 0.46, 0.23, 0.09
        for cx, cy, a0 in ((a - r, b - r, 0), (-a + r, b - r, PI / 2), (-a + r, -b + r, PI), (a - r, -b + r, 3 * PI / 2)):
            cont += [(cx + r * math.cos(a0 + PI / 2 * i / 5), cy + r * math.sin(a0 + PI / 2 * i / 5)) for i in range(6)]
    elif forma == 'tondo':
        cont = ovale(0.34, 0.34, 36, mosso=0.05)
    else:  # rombo
        cont = [(0.44, 0), (0.22, 0.13), (0, 0.27), (-0.22, 0.13), (-0.44, 0), (-0.22, -0.13), (0, -0.27), (0.22, -0.13)]
    o = metti(lastra(cont, 0.13, frolla(tono), smusso=0.05, amp=0.025, cupola=0.035), (x, y, z), (rot[0], rot[1], ang))
    if righe:
        solco = mat('#c4832f', 0.6)
        for k in (-0.2, 0.0, 0.2):
            me = tubo([(k - 0.05, -0.12, 0.168), (k + 0.05, 0.12, 0.168)], 0.013, solco, lati=6)
            metti(me, (x, y, z), (rot[0], rot[1], ang))
    return o


def ciambella(x, y, z, R=0.9, r=0.36, tono=0, schiaccia=0.72, zucchero=0):
    metti(toro(R, r, frolla(tono), seg=90, lati=24, mosso=0.09, schiaccia=schiaccia), (x, y, z + r * schiaccia))
    if zucchero:
        m = mat('#fbf8ef', 0.6)
        me = bozzo(0.02, 0.02, 0.014, m, amp=0.3, div=1, liscio=False)
        for _ in range(zucchero):
            a, b = U(0, TAU), U(PI * 0.18, PI * 0.82)
            rr = R + r * 1.02 * math.cos(b)
            metti(me, (x + rr * math.cos(a), y + rr * math.sin(a), z + r * schiaccia + r * schiaccia * 1.03 * math.sin(b)),
                  (U(0, 3), U(0, 3), 0), U(0.5, 1.3))


def _settore(R, a0, a1, n=36, centro=True):
    pts = [(R * math.cos(a0 + (a1 - a0) * i / n), R * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
    if centro:
        # anche i due lati dritti sono fitti, così lo smusso non li deforma
        pts += [(pts[-1][0] * k / 8, pts[-1][1] * k / 8) for k in range(7, 0, -1)] + [(0.0, 0.0)]
        pts += [(pts[0][0] * k / 8, pts[0][1] * k / 8) for k in range(1, 8)]
    return pts


def torta(x, y, z, R, strati, taglio=0.9, a_taglio=-PI / 2, cima=None):
    """strati = [(spessore, materiale)]. Manca uno spicchio davanti, così si vedono gli strati."""
    a0 = a_taglio + taglio / 2
    a1 = a_taglio - taglio / 2 + TAU
    zz = z
    for sp, m in strati:
        cont = _settore(R, a0, a1, 72)
        righe = [[(px, py, h) for px, py in cont] for h in (0, sp)]
        v, f = griglia(righe, True)
        n = len(cont)
        f.append(tuple(range(n))[::-1])
        f.append(tuple(range(n, 2 * n)))
        metti(maglia(v, f, m, liscio=False), (x, y, zz))
        zz += sp
    return zz


def fetta_torta(x, y, z, R, strati, apertura=0.75, ang=0.0):
    zz = z
    for sp, m in strati:
        cont = _settore(R, -apertura / 2, apertura / 2, 24)
        n = len(cont)
        v, f = griglia([[(px, py, h) for px, py in cont] for h in (0, sp)], True)
        f.append(tuple(range(n))[::-1])
        f.append(tuple(range(n, 2 * n)))
        metti(maglia(v, f, m, liscio=False), (x, y, zz), (0, 0, ang))
        zz += sp
    return zz


def crostata(x, y, z, R, ripieno, alto=0.3):
    f = frolla(0)
    metti(tornio([(0, 0), (R * 0.93, 0), (R, alto * 0.9), (R * 0.96, alto), (R * 0.9, alto * 0.82), (0, alto * 0.6)], f, 96), (x, y, z))
    for i in range(40):
        a = TAU * i / 40
        metti(bozzo(0.085, 0.06, 0.055, f, amp=0.08, div=3), (x + R * 0.945 * math.cos(a), y + R * 0.945 * math.sin(a), z + alto * 0.95), (0, 0, a))
    c.mucchio(R * 0.9, 0.09, ripieno, z + alto * 0.8, x, y, mosso=0.015, onde=4)
    return z + alto * 0.8 + 0.085


def plumcake(x, y, z, giro=-1.0):
    pasta = mat('#e9b45a', 0.75, c2='#d49638', scala=5, bump=0.03, bscala=20, sss=0.2)
    crosta = mat('#a8611c', 0.45, c2='#c98a35', scala=3, coat=0.2, bump=0.025, bscala=14)
    cont = [(-0.55, 0), (0.55, 0), (0.6, 0.45), (0.66, 0.62), (0.45, 0.8), (0.15, 0.87), (-0.15, 0.87), (-0.45, 0.8), (-0.66, 0.62), (-0.6, 0.45)]
    noci = bozzo(0.06, 0.05, 0.045, mat('#8a5424', 0.5, c2='#5f3612', scala=14), amp=0.35, div=2)
    mela = bozzo(0.13, 0.035, 0.05, mat('#f6e3a8', 0.4, sss=0.4, coat=0.3), amp=0.1, div=3)

    def pezzo(x0, lungo, ang=0.0, sdraiato=False, px=0, py=0):
        def mondo(u, v, w):
            if sdraiato:  # fetta coricata: la faccia guarda in alto
                return Vector((px + u * math.cos(ang) - (w - 0.43) * math.sin(ang), py + u * math.sin(ang) + (w - 0.43) * math.cos(ang), z + v + lungo / 2))
            a, b = x0 + v, u
            return Vector((x + a * math.cos(giro) - b * math.sin(giro), y + a * math.sin(giro) + b * math.cos(giro), z + w))
        righe = []
        for v, k in ((-lungo / 2, 0.96), (-lungo / 2 + 0.03, 1.0), (lungo / 2 - 0.03, 1.0), (lungo / 2, 0.96)):
            righe.append([tuple(mondo(u * k, v, w * k)) for u, w in cont])
        vv, f = griglia(righe, True)
        n = len(cont)
        f.append(tuple(range(n))[::-1])
        f.append(tuple(range(3 * n, 4 * n)))
        metti(maglia(vv, f, crosta, liscio=False))
        faccia = lungo / 2 + 0.006
        punti = [tuple(mondo(u * 0.87, faccia, 0.43 + (w - 0.43) * 0.87)) for u, w in cont]
        metti(maglia(punti, [tuple(range(n))], pasta, liscio=False))
        for _ in range(16):
            u, w = U(-0.4, 0.4), U(0.12, 0.68)
            metti(scegli((noci, noci, mela)), tuple(mondo(u, faccia, w)), (U(0, 3), U(0, 3), U(0, 3)), U(0.6, 1.0))
    pezzo(0.0, 1.35)
    for i, (px, py, a) in enumerate(((0.55, -0.45, 0.25), (1.15, 0.3, -0.2))):
        pezzo(0, 0.19, a, True, px, py)


def budino_cupola(x, y, z, R=0.85, alto=0.75):
    m = mat('#efcf7f', 0.3, c2='#dca84c', scala=4, coat=0.55, sss=0.35, bump=0.014, bscala=14)

    def rg(u):
        return R * (1 - 0.3 * u ** 2)
    seg = 80
    righe = []
    for i in range(12):
        u = i / 11
        righe.append([((rg(u) * (1 + 0.045 * math.cos(TAU * j / seg * 14))) * math.cos(TAU * j / seg),
                       (rg(u) * (1 + 0.045 * math.cos(TAU * j / seg * 14))) * math.sin(TAU * j / seg), alto * u) for j in range(seg)])
    v, f = griglia(righe, True)
    f.append(tuple(range(11 * seg, 12 * seg)))
    metti(maglia(v, f, m), (x, y, z))
    uvetta = bozzo(0.055, 0.04, 0.035, mat('#43210f', 0.3, coat=0.6), amp=0.25, div=3)
    candito = bozzo(0.045, 0.045, 0.035, mat('#e8761a', 0.2, coat=0.8, sss=0.4), amp=0.25, div=2)
    for _ in range(46):
        a, u = U(0, TAU), U(0.08, 0.96)
        rr = rg(u) * (1 + 0.045 * math.cos(a * 14)) - 0.008
        metti(scegli((uvetta, candito)), (x + rr * math.cos(a), y + rr * math.sin(a), z + alto * u), (U(0, 3), U(0, 3), a))
    for px, py in nel_cerchio(14, R * 0.62, 0.14):
        metti(scegli((uvetta, candito)), (x + px, y + py, z + alto + 0.02), (0, 0, U(0, 3)))
    return z + alto


def flan(x, y, z, R=0.72, alto=0.58):
    m = mat('#f2d287', 0.22, c2='#e8bd66', scala=3, coat=0.5, sss=0.5)
    car = mat('#8a3b06', 0.05, c2='#4d1c02', scala=3, coat=1.0, trans=0.35)
    metti(tornio([(0, 0), (R, 0), (R * 0.99, 0.05), (R * 0.8, alto), (R * 0.74, alto + 0.025), (0, alto + 0.025)], m), (x, y, z))
    c.mucchio(R * 0.79, 0.035, car, z + alto + 0.012, x, y, mosso=0.008, anelli=12)
    for i in range(16):
        a = TAU * i / 16 + U(-0.15, 0.15)
        d = Vector((math.cos(a), math.sin(a), 0))
        giu = U(0.12, 0.42)
        metti(tubo([Vector((x, y, z + alto + 0.02)) + d * R * 0.77, Vector((x, y, z + alto - giu * 0.4)) + d * (R * 0.82 + giu * 0.05),
                    Vector((x, y, z + alto - giu)) + d * R * (0.8 + 0.2 * giu / alto)], lambda u: 0.022 + 0.014 * u * u, car, lati=8))
    c.mucchio(R * 1.22, 0.02, car, z, x, y, mosso=0.006, anelli=8)


def pirottino(x, y, z, R=0.36):
    carta_ = mat(scegli(('#e8d5b0', '#c9584a', '#e8d5b0')), 0.75)
    seg = 80
    righe = []
    for r, h in ((R * 0.68, 0.0), (R * 0.92, 0.28)):
        righe.append([((r * (1 + 0.075 * (j % 2))) * math.cos(TAU * j / seg), (r * (1 + 0.075 * (j % 2))) * math.sin(TAU * j / seg), h) for j in range(seg)])
    v, f = griglia(righe, True)
    f.append(tuple(range(seg))[::-1])
    metti(maglia(v, f, carta_, liscio=False), (x, y, z))
    metti(bozzo(R * 0.86, R * 0.86, 0.17, frolla(1), amp=0.05, div=4), (x, y, z + 0.24))
    ciocco = mat('#4a2412', 0.14, c2='#3a1a0c', scala=3, coat=0.8, bump=0.01, bscala=9)
    c.mucchio(R * 0.7, 0.13, ciocco, z + 0.31, x, y, mosso=0.025, onde=6, anelli=12)


def fritti_miele(x0, y0, z, R, h, n):
    """Purceddhruzzi: gnocchetti fritti a mucchio, col miele e la diavolina."""
    m = mat('#d98f2a', 0.22, c2='#a85f10', scala=6, coat=0.9, bump=0.012, bscala=28, sss=0.15, inst=0.1)

    def righe_(p, v):
        if v.z > 0:
            p.z *= 1 - 0.18 * max(0, math.sin(v.x * 15))
        return p
    protos = [bozzo(0.135, 0.1, 0.088, m, amp=0.08, div=3, forma=righe_) for _ in range(4)]
    posti = []
    for i in range(n):
        r, a = R * math.sqrt(rnd.random()), U(0, TAU)
        x, y = x0 + r * math.cos(a), y0 + r * math.sin(a)
        zz = z + 0.08 + cupola(x - x0, y - y0, R * 1.08, h, 0) * (1 if i > n * 0.45 else U(0, 0.8))
        posti.append((x, y, zz))
        metti(scegli(protos), (x, y, zz), (U(-0.6, 0.6), U(-0.6, 0.6), U(0, TAU)))
    colori = [mat(k, 0.25, coat=0.5) for k in ('#e8352b', '#f4f1ea', '#f2c318', '#2f9d4a', '#3a6fd0', '#e86aa0')]
    perle = [bozzo(0.022, 0.022, 0.022, mc, amp=0, div=2) for mc in colori]
    for i in range(300):
        p = scegli(posti[int(n * 0.45):])
        metti(scegli(perle), (p[0] + U(-0.09, 0.09), p[1] + U(-0.09, 0.09), p[2] + U(0.07, 0.11)), (0, 0, 0), U(0.7, 1.2))
    for _ in range(10):
        p = scegli(posti[int(n * 0.5):])
        c.mandorla(p[0], p[1], p[2] + 0.07, pelata=True)


def fico(x, y, z, ang, s=1.0):
    m = mat('#a06a2c', 0.45, c2='#6c4018', scala=5, coat=0.3, bump=0.03, bscala=11, sss=0.2)

    def forma(p, v):
        p.y *= 1 - 0.42 * max(0, v.x) ** 2
        p.z *= 1 - 0.3 * max(0, v.x)
        return p
    metti(bozzo(0.34 * s, 0.27 * s, 0.13 * s, m, amp=0.08, freq=2.2, div=4, forma=forma), (x, y, z + 0.12 * s), (0, 0, ang))
    d = Vector((math.cos(ang), math.sin(ang), 0))
    p = Vector((x, y, z + 0.13 * s))
    metti(tubo([p + d * 0.3 * s, p + d * 0.42 * s + Vector((0, 0, 0.05))], 0.028 * s, m, lati=8))
    c.mandorla(x, y, z + 0.215 * s, rot=(0, 0, ang), s=1.15 * s)


def salame(x, y, z):
    pasta = mat('#4a2616', 0.4, c2='#33180c', scala=5, coat=0.35, bump=0.014, bscala=18)
    fuori = mat('#c28a45', 0.75, c2='#94602a', scala=14, bump=0.04, bscala=26, soglia=(0.45, 0.55))
    nocciola = mat('#d9ae6c', 0.45, c2='#b98743', scala=8)
    biscotto_ = mat('#e2b263', 0.7, c2='#c99142', scala=9, bump=0.02, bscala=30)
    pz = [lastra(ovale(U(0.07, 0.11), U(0.05, 0.08), 9, mosso=0.7, freq=3), 0.012, m, smusso=0.003)
          for m in (biscotto_, biscotto_, biscotto_, nocciola)]
    metti(tubo([(x - 1.25, y + 0.62, z + 0.33), (x - 0.4, y + 0.55, z + 0.34), (x + 0.45, y + 0.42, z + 0.33)],
               lambda u: 0.34 * min(1, 0.72 + 3 * min(u, 1 - u)), fuori, lati=36, passi=12))

    def fetta(px, py, pz_, rx, rz):
        cont = ovale(0.34, 0.34, 48, mosso=0.04)
        o = metti(lastra(cont, 0.13, fuori, smusso=0.035), (px, py, pz_), (rx, 0, rz))
        o2 = metti(lastra([(a * 0.9, b * 0.9) for a, b in cont], 0.012, pasta, smusso=0.003), (px, py, pz_ + 0.128), (rx, 0, rz))
        for qx, qy in nel_cerchio(13, 0.25, 0.1):
            metti(scegli(pz), (px + qx, py + qy, pz_ + 0.142), (0, 0, U(0, 6)))
    # la testa tagliata del salame, col cioccolato e i biscotti in vista
    asse = Vector((0.9, -0.14, -0.01)).normalized()
    fine = Vector((x + 0.45, y + 0.42, z + 0.33))
    q = asse.to_track_quat('Z', 'Y')
    giro = q.to_euler()
    metti(lastra(ovale(0.24, 0.24, 40), 0.02, pasta, smusso=0.005), fine + asse * 0.004, giro)
    for qx, qy in nel_cerchio(9, 0.17, 0.09):
        metti(scegli(pz), fine + asse * 0.026 + q @ Vector((qx, qy, 0)), giro)
    fetta(x + 0.85, y + 0.25, z, 0.0, 0.4)
    fetta(x + 0.5, y - 0.45, z, 0.0, 1.9)
    fetta(x - 0.3, y - 0.55, z, 0.0, 3.3)
    fetta(x - 1.05, y - 0.35, z, 0.0, 5.0)


def puddhica(x, y, z, stella=False, s=1.0):
    pane_ = mat('#d9973f', 0.4, c2='#a5611a', scala=2.6, coat=0.25, bump=0.02, bscala=14, sss=0.15, soglia=(0.4, 0.66))
    if stella:
        cont = []
        for i in range(60):
            t = TAU * i / 60
            r = s * (0.5 + 0.22 * abs(math.cos(t * 2.5)) ** 1.5)
            cont.append((r * math.cos(t), r * math.sin(t)))
        metti(lastra(cont, 0.2 * s, pane_, smusso=0.09, amp=0.03, cupola=0.05), (x, y, z), (0, 0, U(0, 3)))
    else:
        metti(toro(0.4 * s, 0.19 * s, pane_, mosso=0.14, schiaccia=0.8), (x, y, z + 0.15 * s))
        metti(bozzo(0.42 * s, 0.42 * s, 0.07 * s, pane_, amp=0.06, div=4), (x, y, z + 0.07 * s))
    c.uovo(x, y, z + 0.09 * s, s, guscio=True)
    for a in (0.6, -0.9):
        d = Vector((math.cos(a), math.sin(a), 0)) * 0.45 * s
        p = Vector((x, y, z))
        metti(tubo([p - d + Vector((0, 0, 0.24 * s)), p + Vector((0, 0, 0.53 * s)), p + d + Vector((0, 0, 0.24 * s))], 0.055 * s, pane_, lati=10))


def asparagi(n, z, R=0.8, h=0.2):
    m = mat('#5f8f2a', 0.35, c2='#3f6a1c', scala=5, coat=0.4)
    punta = mat('#41601f', 0.45, c2='#5a3f55', scala=16, bump=0.03, bscala=30)
    for px, py in nel_cerchio(n, R * 0.8, 0.12):
        a = U(0, TAU)
        d = Vector((math.cos(a), math.sin(a), 0)) * U(0.2, 0.3)
        zz = z + 0.07 + cupola(px, py, R * 1.1, h, 0) * U(0.6, 1.05)
        p = Vector((px, py, zz))
        metti(tubo([p - d, p, p + d], 0.042, m, lati=10))
        if rnd.random() < 0.65:
            metti(bozzo(0.11, 0.055, 0.052, punta, amp=0.25, freq=3.5, div=3), p + d * 1.3, (0, 0, a))


def cimette(n, R, z, cx=0, cy=0, h=0.0):
    """Cimette di rapa: grappoli verdi."""
    m = mat('#587f24', 0.55, c2='#3c5c17', scala=14, bump=0.03, bscala=30, inst=0.12)
    perla = bozzo(0.042, 0.042, 0.038, m, amp=0.12, div=2)
    for px, py in nel_cerchio(n, R, 0.15):
        zz = z + 0.09 + cupola(px, py, R * 1.15, h, 0) * U(0.6, 1.1)
        for _ in range(18):
            dx, dy = U(-0.09, 0.09), U(-0.09, 0.09)
            metti(perla, (cx + px + dx, cy + py + dy, zz + 0.05 * (1 - (dx * dx + dy * dy) / 0.02)), (U(0, 3), U(0, 3), 0))


def cucchiaio_legno(x, y, z, ang):
    m = mat('#b9854f', 0.5, c2='#9a6a38', scala=3, bump=0.006, bscala=10)
    d = Vector((math.cos(ang), math.sin(ang), 0))
    p = Vector((x, y, z + 0.09))
    metti(tubo([p, p + d * 0.8 + Vector((0, 0, 0.1)), p + d * 1.7 + Vector((0, 0, 0.14))], 0.075, m, lati=12))
    metti(bozzo(0.3, 0.2, 0.07, m, amp=0.02, div=4), p - d * 0.2, (0, 0, ang))


def posata(x, y, z, ang, tipo='forchetta'):
    m = mat('#cfd3d8', 0.22, metal=1.0)
    d = Vector((math.cos(ang), math.sin(ang), 0))
    n = Vector((-d.y, d.x, 0))
    p = Vector((x, y, z + 0.04))
    metti(nastro([p - d * 1.0, p - d * 0.2 + Vector((0, 0, 0.04)), p + d * 0.3], lambda u: 0.15 - 0.09 * u, 0.045, m))
    if tipo == 'forchetta':
        metti(nastro([p + d * 0.26, p + d * 0.42, p + d * 0.52], lambda u: 0.07 + 0.14 * u, 0.04, m))
        for k in range(4):
            off = n * (k - 1.5) * 0.058
            metti(tubo([p + d * 0.5 + off, p + d * 0.7 + off, p + d * 0.88 + off + Vector((0, 0, 0.05))],
                       lambda u: 0.022 * (1 - u * 0.7), m, lati=8))
    else:
        metti(bozzo(0.24, 0.15, 0.04, m, amp=0, div=4), p + d * 0.52, (0, 0, ang))


def tovagliolo(x, y, ang, colore='#3d6f9e'):
    m = mat('#efe6d4', 0.95, bump=0.012, bscala=45)
    s = mat(colore, 0.95, bump=0.012, bscala=45)
    metti(scatola(1.0, 1.7, 0.09, m, 0.03), (x, y, 0), (0, 0, ang))
    for dx in (-0.3, -0.22, 0.28):
        metti(scatola(0.045, 1.66, 0.004, s, 0.001), (x + dx * math.cos(ang), y + dx * math.sin(ang), 0.09), (0, 0, ang))


def bottiglia(x, y, z, liquido, alto=1.7, R=0.38, tappo='#8a5a2c'):
    v = mat('#eef8f4', 0.02, trans=1.0, alpha=0.3, spec=0.7)
    metti(tornio([(0, 0), (R, 0), (R, alto * 0.6), (R * 0.55, alto * 0.74), (R * 0.28, alto * 0.82), (R * 0.28, alto * 0.98), (R * 0.33, alto)], v, 56), (x, y, z))
    l = mat(liquido, 0.05, trans=0.55, coat=0.5)
    metti(tornio([(0, 0.05), (R * 0.94, 0.06), (R * 0.95, alto * 0.56), (R * 0.6, alto * 0.68), (0, alto * 0.69)], l, 56), (x, y, z))
    metti(tornio([(R * 0.25, alto * 0.96), (R * 0.3, alto * 1.09), (0, alto * 1.09)], mat(tappo, 0.7), 40), (x, y, z))
