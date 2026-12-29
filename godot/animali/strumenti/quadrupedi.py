"""Asino di Martina Franca, gatto tigrato e cane della masseria. I nomi delle ossa sono quelli che le ricette di
animali/ricette.gd cercano (il cane tiene quelli del modello di prima: la ricetta non cambia)."""
import numpy as np

from forme import NUDO, PELO, Animale, capsula, ellissoide, rgb, rumore, sfuma, sulla_pelle, tinta, unit, vicino, campo_di

LATI = (("L", 1), ("R", -1))


def indietro(p, n):
    return (0, -0.35, -1)


def giu(p, n):
    return (0, -1, -0.15)


def verticale(soglia, largo):
    """Il verso del pelo per lo shader: 0 lungo il corpo, 1 lungo le gambe (sotto la soglia)"""
    return lambda V: np.clip((soglia - V[:, 1]) / largo, 0, 1)


# ------------------------------------------------------------ asino: morello, muso e ventre chiari
def asino():
    a = Animale(grana=1.3, sigma=0.035)
    a.osso("radice", None, (0, 0, 0))
    a.osso("anca", "radice", (0, 1.04, -0.36))
    a.osso("schiena", "anca", (0, 1.02, -0.02))
    a.osso("petto", "schiena", (0, 1.02, 0.30))
    a.osso("collo1", "petto", (0, 1.10, 0.46))
    a.osso("collo2", "collo1", (0, 1.27, 0.60))
    a.osso("testa", "collo2", (0, 1.43, 0.72))
    for l, x in LATI:
        a.osso("orecchio_" + l, "testa", (0.065 * x, 1.54, 0.73))
    a.osso("coda1", "anca", (0, 1.16, -0.60))
    a.osso("coda2", "coda1", (0, 0.98, -0.70))
    a.osso("coda3", "coda2", (0, 0.78, -0.72))
    for l, x in LATI:
        a.osso("ant_su_" + l, "petto", (0.155 * x, 0.90, 0.36))
        a.osso("ant_giu_" + l, "ant_su_" + l, (0.14 * x, 0.52, 0.37))
        a.osso("ant_pie_" + l, "ant_giu_" + l, (0.14 * x, 0.14, 0.37))
        a.osso("post_su_" + l, "anca", (0.155 * x, 0.99, -0.40))
        a.osso("post_giu_" + l, "post_su_" + l, (0.165 * x, 0.68, -0.29))
        a.osso("post_cannone_" + l, "post_giu_" + l, (0.15 * x, 0.46, -0.51))
        a.osso("post_pie_" + l, "post_cannone_" + l, (0.15 * x, 0.14, -0.46))
    # la mandibola si apre per ragliare e per masticare: il perno sta dietro, sotto l'orecchio
    a.osso("mascella", "testa", (0, 1.31, 0.86))

    morello, chiaro = rgb(66, 51, 42), rgb(198, 186, 170)

    def pelo(V, N):
        n1, n2 = rumore(V, 9), rumore(V, 55, 2)
        c = tinta(V, morello)
        c = sfuma(c, rgb(98, 74, 56), (n1 - 0.45) * 2.0)
        c = sfuma(c, rgb(40, 31, 27), np.clip((N[:, 1] - 0.7) * 3, 0, 1) * vicino(V, (0, 1.3, 0), 0.6, 0.3, (0.2, 1, 1.2)))
        return c * (0.88 + 0.24 * n2)[:, None]

    def corpo_c(V, N):
        c = pelo(V, N)
        n1 = rumore(V, 9)
        ventre = np.clip((-N[:, 1] - 0.45) * 3, 0, 1) * vicino(V, (0, 0.75, 0.0), 1.0, 0.2, (0.28, 0.22, 0.45))
        c = sfuma(c, rgb(178, 164, 146), ventre * (0.8 + 0.4 * n1))
        gambe = np.clip((0.42 - V[:, 1]) * 4, 0, 1)
        return sfuma(c, rgb(44, 36, 32), gambe * 0.7)

    corpo = [
        (ellissoide((0, 0.99, -0.02), (0.245, 0.265, 0.46)), "schiena"),
        (ellissoide((0, 0.95, 0.05), (0.255, 0.25, 0.30)), "schiena"),
        (ellissoide((0, 1.02, 0.34), (0.215, 0.27, 0.22)), "petto"),
        (ellissoide((0, 1.06, -0.38), (0.235, 0.245, 0.27)), "anca"),
        (ellissoide((0, 1.20, 0.26), (0.085, 0.085, 0.20)), "petto"),
        (capsula((0, 1.06, 0.38), (0, 1.26, 0.60), 0.165, 0.125, (0.82, 1, 1)), "collo1"),
        (capsula((0, 1.26, 0.60), (0, 1.43, 0.73), 0.125, 0.095, (0.82, 1, 1)), "collo2"),
    ]
    stinchi = []  # le gambe sottili sono un pezzo a sé, a maglia fitta: con quella del tronco si spezzavano
    for x in (1, -1):
        l = "L" if x > 0 else "R"
        corpo += [
            (capsula((0.13 * x, 1.05, 0.32), (0.15 * x, 0.82, 0.38), 0.115, 0.075), "ant_su_" + l),
            (capsula((0.15 * x, 0.82, 0.37), (0.14 * x, 0.52, 0.37), 0.07, 0.048), "ant_su_" + l),
            (capsula((0.14 * x, 1.05, -0.40), (0.165 * x, 0.72, -0.32), 0.14, 0.072, (0.82, 1, 1)), "post_su_" + l),
            (capsula((0.165 * x, 0.70, -0.31), (0.152 * x, 0.50, -0.48), 0.074, 0.046), "post_giu_" + l),
        ]
        stinchi += [
            (capsula((0.14 * x, 0.57, 0.372), (0.14 * x, 0.52, 0.375), 0.049, 0.048), "ant_su_" + l),
            (ellissoide((0.14 * x, 0.515, 0.38), (0.052, 0.062, 0.056)), "ant_giu_" + l),
            (capsula((0.14 * x, 0.50, 0.37), (0.14 * x, 0.15, 0.37), 0.038, 0.033), "ant_giu_" + l),
            (capsula((0.14 * x, 0.15, 0.37), (0.14 * x, 0.05, 0.408), 0.04, 0.037), "ant_pie_" + l),
            (capsula((0.155 * x, 0.55, -0.44), (0.15 * x, 0.47, -0.51), 0.05, 0.045), "post_giu_" + l),
            (capsula((0.15 * x, 0.47, -0.51), (0.15 * x, 0.15, -0.46), 0.042, 0.033), "post_cannone_" + l),
            (capsula((0.15 * x, 0.15, -0.46), (0.15 * x, 0.05, -0.422), 0.039, 0.037), "post_pie_" + l),
        ]
    tronco = a.pezzo(corpo, 0.04, corpo_c, 0.05, flusso=verticale(0.8, 0.2))
    a.pezzo(stinchi, 0.022, corpo_c, 0.02, flusso=1.0)
    a.ciuffi(tronco, 260, 0.03, 0.009, giu, lambda V: np.clip((0.82 - V[:, 1]) * 8, 0, 1) * (V[:, 1] > 0.62), 0.15)

    testa = [
        (ellissoide((0, 1.43, 0.79), (0.098, 0.115, 0.12)), "testa"),
        (capsula((0, 1.42, 0.80), (0, 1.24, 1.02), 0.093, 0.064, (0.92, 1, 1)), "testa"),
        (ellissoide((0, 1.21, 1.055), (0.072, 0.066, 0.082)), "testa"),
        (ellissoide((0, 1.34, 0.82), (0.09, 0.085, 0.085)), "testa"),
        (ellissoide((0.062, 1.475, 0.835), (0.036, 0.03, 0.048)), "testa"),
        (ellissoide((-0.062, 1.475, 0.835), (0.036, 0.03, 0.048)), "testa"),
    ]
    for x in (1, -1):
        testa += [(ellissoide((0.036 * x, 1.232, 1.105), (0.026, 0.024, 0.026)), "testa")]
    occhi = {}
    for x in (1, -1):
        verso = unit((0.86 * x, 0.06, 0.5))
        p = sulla_pelle(testa, 0.035, (0, 1.448, 0.835), verso)
        occhi[x] = (p - verso * 0.008, verso)

    def testa_c(V, N):
        n2 = rumore(V, 55, 2)
        c = pelo(V, N)
        c = sfuma(c, chiaro, vicino(V, (0, 1.20, 1.07), 0.118, 0.045) * (0.92 + 0.16 * n2))
        for x in (1, -1):
            o = occhi[x][0]
            c = sfuma(c, rgb(184, 170, 152), vicino(V, o, 0.054, 0.02))
            c = sfuma(c, rgb(46, 34, 30), vicino(V, o, 0.0265, 0.006, (1.15, 0.9, 1.15)))
            # narici scure
            c = sfuma(c, rgb(34, 24, 22), vicino(V, (0.04 * x, 1.236, 1.128), 0.019, 0.006, (0.8, 1.15, 1)))
        c = sfuma(c, rgb(128, 108, 100), vicino(V, (0, 1.185, 1.11), 0.05, 0.02, (1.4, 0.8, 1)))
        return c

    piena = campo_di([q[0] for q in testa], 0.035)

    def linea(p):  # quanto un punto sta sopra la linea della bocca
        return p[:, 1] - (1.2 + (1.04 - p[:, 2]) * 0.42)

    def sotto(dietro):  # il boccone sotto la linea, da «dietro» in avanti: negativo dentro
        return lambda p: np.maximum(linea(p), dietro - p[:, 2])
    ritaglio = sotto(1.02)

    def labbra_c(V, N, verso):
        # dentro la bocca, scuro di sopra e di fondo, la lingua di sotto
        c = testa_c(V, N)
        taglio = np.clip(1.0 - np.abs(linea(V)) / 0.014, 0, 1) * (V[:, 2] > 1.0)
        faccia = np.clip(verso * N[:, 1] * 5.0 - 3.0, 0, 1)  # solo il taglio: sul labbro di fuori restava una riga rosa
        return sfuma(c, rgb(128, 62, 66) if verso > 0 else rgb(74, 30, 32), taglio * faccia)

    lo, hi = np.min([q[0][1] for q in testa], 0), np.max([q[0][2] for q in testa], 0)
    sopra = (lambda p: np.maximum(piena(p), -ritaglio(p)), lo, hi)
    a.pezzo([(sopra, "testa")], 0.0192, lambda V, N: labbra_c(V, N, -1.0), 0.035, flusso=0.45)
    # un filo più stretta dietro l'angolo delle labbra: lì resta nascosta dentro la guancia
    mandibola = (lambda p: np.maximum(piena(p) + 0.004, sotto(0.95)(p)), np.array((-0.09, 1.13, 0.94)), np.array((0.09, 1.25, 1.14)))
    a.pezzo([(mandibola, "mascella")], 0.0124, lambda V, N: labbra_c(V, N, 1.0), 0.02, flusso=0.45)
    # la guancia in fondo alla bocca: di sopra segue la testa, di sotto la mandibola, e aprendo si stende invece di
    # lasciare un buco da cui si vede il cielo
    guancia = a.pezzo([(ellissoide((0, 1.222, 0.975), (0.036, 0.04, 0.046)), "testa")], 0.012,
                      lambda V, N: sfuma(pelo(V, N) * 0.85, rgb(74, 30, 32), np.clip((V[:, 2] - 0.985) * 60, 0, 1)), 0.01, flusso=0.45)
    giu_ = np.clip((0.04 - linea(guancia["V"])) / 0.08, 0, 1)
    guancia["J"][:] = 0
    guancia["P"][:] = 0.0
    guancia["J"][:, 0], guancia["J"][:, 1] = a.indice("testa"), a.indice("mascella")
    guancia["P"][:, 0], guancia["P"][:, 1] = 1.0 - giu_, giu_
    # i denti davanti, nascosti a bocca chiusa: si vedono quando raglia
    avorio = rgb(214, 200, 168)
    for i in range(6):
        x = (i - 2.5) * 0.0115
        z = 1.096 - (x * x) * 9.0  # un dito dietro le labbra: a filo restavano in vista e pareva sogghignasse
        y = 1.2 + (1.04 - z) * 0.42
        a.filo([(x, y + 0.008, z), (x, y - 0.009, z + 0.002)], [0.0052, 0.0042], "testa", avorio, NUDO, 4)
        a.filo([(x, y - 0.012, z - 0.012), (x, y + 0.007, z - 0.009)], [0.005, 0.004], "mascella", avorio, NUDO, 4)

    for l, x in LATI:
        o, verso = occhi[x]
        a.occhio(o, 0.02, verso, "testa", rgb(74, 40, 18), 2.0)
        # palpebra di sopra e ciglia lunghe
        su = np.array((0, 1.0, 0))
        davanti = unit(np.cross(su, verso)) * -x
        arco = [o + verso * 0.012 + davanti * 0.022 * np.cos(t) * x * x + su * (0.004 + 0.016 * np.sin(t)) for t in np.linspace(0, np.pi, 6)]
        a.filo(arco, [0.0035, 0.0055, 0.006, 0.006, 0.0055, 0.0035], "testa", rgb(52, 39, 33), PELO, 4)
        for t in np.linspace(0.5, 2.6, 7):
            p = o + verso * 0.016 + davanti * 0.022 * np.cos(t) + su * (0.004 + 0.016 * np.sin(t))
            a.filo([p, p + verso * 0.016 - su * 0.002 + davanti * 0.006, p + verso * 0.024 - su * 0.012 + davanti * 0.01],
                   [0.0011, 0.0009, 0.0002], "testa", rgb(18, 14, 12), NUDO)
        # la bocca: un taglio scuro dal mento alla guancia
        punti = [(0.0, 1.167, 1.118), (0.035 * x, 1.17, 1.105), (0.06 * x, 1.183, 1.075), (0.064 * x, 1.2, 1.04)]
        punti = [sulla_pelle(testa, 0.035, (0, 1.215, 1.035), np.array(q) - (0, 1.215, 1.035)) for q in punti]
        a.filo(punti, [0.0028, 0.0034, 0.003, 0.0012], "testa", rgb(40, 28, 26))  # il labbro di sopra
    for x in (1, -1):
        l = "L" if x > 0 else "R"

        def orecchio_c(V, N, x=x):
            c = pelo(V, N)
            dentro = np.clip(N[:, 2] * 2.5 - 0.6, 0, 1) * np.clip((1.77 - V[:, 1]) * 12, 0, 1)
            c = sfuma(c, rgb(176, 154, 136), dentro * (0.7 + 0.6 * rumore(V, 80, 4)))
            return sfuma(c, rgb(24, 20, 18), np.clip((V[:, 1] - 1.765) * 25, 0, 1))
        orecchio = a.pezzo([
            (capsula((0.062 * x, 1.52, 0.745), (0.105 * x, 1.68, 0.73), 0.030, 0.048, (1, 1, 0.55)), "orecchio_" + l),
            (capsula((0.105 * x, 1.68, 0.73), (0.135 * x, 1.83, 0.71), 0.048, 0.008, (1, 1, 0.55)), "orecchio_" + l),
        ], 0.0135, orecchio_c, 0.01, flusso=1.0)
        a.ciuffi(orecchio, 60, 0.028, 0.005, lambda p, n: (0, 1, 0.2),
                 lambda V: ((V[:, 2] > 0.735) * np.clip((1.68 - V[:, 1]) * 10, 0, 1)), 0.7, 0.3)
        for z, osso in ((0.405, "ant_pie_" + l), (-0.425, "post_pie_" + l)):
            gamba = 0.14 * x if z > 0 else 0.15 * x

            def zoccolo_c(V, N):
                c = tinta(V, rgb(62, 54, 48)) * (0.8 + 0.4 * rumore(V, 55, 2))[:, None]
                return sfuma(c, rgb(112, 100, 86), np.clip((V[:, 1] - 0.05) * 40, 0, 1) * 0.6)
            a.pezzo([(capsula((gamba, 0.065, z), (gamba, 0.012, z + 0.015), 0.04, 0.052), osso)], 0.017, zoccolo_c, 0.008, NUDO)

    def crine(V, N):
        return tinta(V, rgb(34, 27, 23)) * (0.7 + 0.7 * rumore(V, 90, 3))[:, None]
    cresta = []
    p0 = [(0, 1.245, 0.33, "petto"), (0, 1.345, 0.47, "collo1"), (0, 1.445, 0.57, "collo2"), (0, 1.545, 0.69, "collo2"), (0, 1.555, 0.80, "testa")]
    for (x, y, z, o), (x2, y2, z2, _) in zip(p0, p0[1:]):
        cresta.append((capsula((x, y, z), (x2, y2, z2), 0.026, 0.026, (0.55, 1, 1)), o))
    criniera = a.pezzo(cresta, 0.018, crine, 0.02)
    a.ciuffi(criniera, 320, 0.075, 0.011, lambda p, n: (p[0] * 8, 1.0, -0.55), lambda V: (V[:, 1] > 1.2) * 1.0, 0.25, 0.25)
    # il ciuffo sulla fronte, fra le orecchie
    for i in range(14):
        x = (i - 6.5) * 0.007
        a.penna((x, 1.54, 0.775), (x * 1.6, 1.535 - a.caso.rand() * 0.015, 0.85), 0.016, (0, 1, 0.5), "testa",
                rgb(36, 28, 24) * (0.8 + 0.5 * a.caso.rand()), PELO)
    coda = a.pezzo([
        (capsula((0, 1.19, -0.58), (0, 0.98, -0.70), 0.045, 0.026), "coda1"),
        (capsula((0, 0.98, -0.70), (0, 0.76, -0.72), 0.026, 0.02), "coda2"),
        (capsula((0, 0.76, -0.72), (0, 0.50, -0.725), 0.038, 0.012), "coda3"),
    ], 0.018, crine, 0.02, flusso=1.0)
    a.ciuffi(coda, 240, 0.13, 0.012, giu, lambda V: np.clip((0.82 - V[:, 1]) * 6, 0, 1), 0.18, 0.3)
    return a


# ------------------------------------------------------------ gatto: tigrato; i colori veri li dà il materiale
def gatto():
    a = Animale(grana=1.45, sigma=0.018)
    testa = [
        (ellissoide((0, 0.322, 0.212), (0.064, 0.055, 0.056)), "testa"),
        (ellissoide((0, 0.305, 0.24), (0.04, 0.032, 0.032)), "testa"),
        (ellissoide((0.03, 0.305, 0.228), (0.036, 0.029, 0.031)), "testa"),
        (ellissoide((-0.03, 0.305, 0.228), (0.036, 0.029, 0.031)), "testa"),
        # i cuscinetti dei baffi e il mento
        (ellissoide((0.0118, 0.2955, 0.2665), (0.0145, 0.0115, 0.013)), "testa"),
        (ellissoide((-0.0118, 0.2955, 0.2665), (0.0145, 0.0115, 0.013)), "testa"),
        (ellissoide((0, 0.283, 0.254), (0.016, 0.011, 0.015)), "testa"),
    ]
    occhi = {}
    for x in (1, -1):
        verso = unit((0.36 * x, 0.06, 0.93))
        p = sulla_pelle(testa, 0.012, (0.012 * x, 0.323, 0.215), unit((0.3 * x, 0.1, 0.95)))
        occhi[x] = (p - verso * 0.0095, verso)
    a.osso("radice", None, (0, 0, 0))
    a.osso("anca", "radice", (0, 0.215, -0.11))
    a.osso("schiena", "anca", (0, 0.22, 0.0))
    a.osso("petto", "schiena", (0, 0.225, 0.09))
    a.osso("collo1", "petto", (0, 0.245, 0.135))
    a.osso("collo2", "collo1", (0, 0.275, 0.165))
    a.osso("testa", "collo2", (0, 0.305, 0.19))
    for l, x in LATI:
        a.osso("orecchio_" + l, "testa", (0.035 * x, 0.36, 0.20))
        a.osso("palpebra_" + l, "testa", tuple(occhi[x][0]))
    a.osso("coda1", "anca", (0, 0.24, -0.17))
    a.osso("coda2", "coda1", (0, 0.25, -0.25))
    a.osso("coda3", "coda2", (0, 0.27, -0.33))
    a.osso("coda4", "coda3", (0, 0.31, -0.39))
    for l, x in LATI:
        a.osso("ant_su_" + l, "petto", (0.052 * x, 0.20, 0.095))
        a.osso("ant_giu_" + l, "ant_su_" + l, (0.052 * x, 0.11, 0.085))
        a.osso("ant_pie_" + l, "ant_giu_" + l, (0.052 * x, 0.025, 0.10))
        a.osso("post_su_" + l, "anca", (0.058 * x, 0.21, -0.12))
        a.osso("post_giu_" + l, "post_su_" + l, (0.064 * x, 0.13, -0.07))
        a.osso("post_cannone_" + l, "post_giu_" + l, (0.058 * x, 0.085, -0.155))
        a.osso("post_pie_" + l, "post_cannone_" + l, (0.058 * x, 0.022, -0.13))

    # il rosso del vertice = quanto è riga, il verde = quanto è chiaro, il blu = naso e interni rosa
    def maschere(V, riga=0.0, chiaro=0.0, rosa=0.0):
        return np.stack([np.broadcast_to(m, len(V)) for m in (riga, chiaro, rosa)], 1).astype(float)

    def strisce(V, N, coda=False):
        n1 = rumore(V, 40)
        onda = np.sin(V[:, 2] * 125 + (n1 - 0.5) * 5 + np.abs(V[:, 0]) * 30)
        if coda:
            onda = np.sin((-V[:, 2] + V[:, 1] * 0.7) * 150 + n1 * 2)
        riga = np.clip(onda * 2.0 - 0.6, 0, 1) * np.clip(N[:, 1] + 0.85, 0, 1)
        return np.maximum(riga, vicino(V, (0, 0.31, -0.02), 0.05, 0.03, (0.5, 1, 6)))

    def corpo_c(V, N):
        chiaro = np.maximum(vicino(V, (0, 0.20, 0.17), 0.07, 0.04, (0.8, 1.2, 0.8)), np.clip(-N[:, 1] * 2 - 0.7, 0, 1) * (V[:, 1] > 0.1))
        chiaro = np.maximum(chiaro, np.clip((0.042 - V[:, 1]) * 80, 0, 1))
        return maschere(V, strisce(V, N), chiaro)

    corpo = [
        (ellissoide((0, 0.215, -0.01), (0.078, 0.084, 0.14)), "schiena"),
        (ellissoide((0, 0.225, 0.082), (0.072, 0.09, 0.082)), "petto"),
        (ellissoide((0, 0.215, -0.11), (0.083, 0.09, 0.093)), "anca"),
        (capsula((0, 0.23, 0.10), (0, 0.295, 0.178), 0.06, 0.047), "collo1"),
    ]
    for x in (1, -1):
        l = "L" if x > 0 else "R"
        corpo += [
            (capsula((0.048 * x, 0.21, 0.09), (0.052 * x, 0.11, 0.087), 0.038, 0.024), "ant_su_" + l),
            (capsula((0.052 * x, 0.11, 0.087), (0.052 * x, 0.028, 0.10), 0.023, 0.019), "ant_giu_" + l),
            (ellissoide((0.052 * x, 0.019, 0.114), (0.025, 0.02, 0.033)), "ant_pie_" + l),
            (capsula((0.052 * x, 0.21, -0.12), (0.062 * x, 0.135, -0.075), 0.06, 0.03, (0.75, 1, 1)), "post_su_" + l),
            (capsula((0.062 * x, 0.13, -0.075), (0.058 * x, 0.085, -0.155), 0.028, 0.02), "post_giu_" + l),
            (capsula((0.058 * x, 0.085, -0.155), (0.058 * x, 0.025, -0.13), 0.02, 0.018), "post_cannone_" + l),
            (ellissoide((0.058 * x, 0.019, -0.113), (0.025, 0.02, 0.036)), "post_pie_" + l),
        ]
        for dito in (-1.5, -0.5, 0.5, 1.5):
            corpo += [(ellissoide((0.052 * x + dito * 0.0115, 0.012, 0.14 - abs(dito) * 0.004), (0.0075, 0.009, 0.011)), "ant_pie_" + l),
                      (ellissoide((0.058 * x + dito * 0.012, 0.012, -0.084 - abs(dito) * 0.004), (0.0078, 0.009, 0.011)), "post_pie_" + l)]
    tronco = a.pezzo(corpo, 0.0138, corpo_c, 0.02, flusso=verticale(0.14, 0.06))
    a.ciuffi(tronco, 380, 0.011, 0.003, indietro, lambda V: np.clip((V[:, 1] - 0.13) * 20, 0, 1), 0.25)

    def testa_c(V, N):
        chiaro = np.maximum(vicino(V, (0, 0.291, 0.272), 0.027, 0.01, (1.25, 0.85, 1)), vicino(V, (0, 0.278, 0.255), 0.024, 0.01))
        fronte = np.clip(np.sin(V[:, 0] * 250) * 2 - 0.5, 0, 1) * np.clip((V[:, 1] - 0.342) * 60, 0, 1)
        guance = np.clip(np.sin(V[:, 1] * 420) * 2 - 0.8, 0, 1) * np.clip((np.abs(V[:, 0]) - 0.04) * 80, 0, 1)
        riga = np.maximum(fronte, guance)
        for x in (1, -1):
            o = occhi[x][0]
            chiaro = np.maximum(chiaro, vicino(V, o + (0.001 * x, 0, 0.004), 0.0185, 0.004, (1.1, 0.95, 1)) * 0.55)
            # la riga che dall'angolo dell'occhio va verso la guancia, e i puntini dei baffi
            riga = np.maximum(riga, vicino(V, o + (0.019 * x, -0.004, -0.006), 0.006, 0.003, (2.2, 0.6, 1.5)))
            for dy, dx in ((0.001, 0.0), (-0.004, 0.006), (-0.004, -0.004)):
                riga = np.maximum(riga, vicino(V, (0.014 * x + dx * x, 0.297 + dy, 0.279), 0.0017, 0.001) * 0.8)
        return maschere(V, riga, chiaro)
    guance = a.pezzo(testa, 0.0072, testa_c, 0.012, flusso=0.35)

    naso = sulla_pelle(testa, 0.012, (0, 0.308, 0.23), (0, 0.02, 1))
    a.pezzo([(ellissoide(naso + (0, 0.0008, -0.0016), (0.0078, 0.0048, 0.0042)), "testa"),
             (ellissoide(naso + (0, -0.0028, -0.0016), (0.0032, 0.0042, 0.0038)), "testa")],
            0.0026, lambda V, N: maschere(V, 0.0, 0.0, 1.0), 0.003, NUDO)

    def sul_muso(q):
        centro = np.array((0, 0.296, 0.235))
        return sulla_pelle(testa, 0.012, centro, np.array(q) - centro)
    scuro = np.array((1.0, 0.0, 0.0))
    for x in (1, -1):
        l = "L" if x > 0 else "R"
        bocca = [naso + (0, -0.0066, -0.001)] + [sul_muso(q) + (0, 0, 0.0004) for q in
                                                ((0.001 * x, 0.2935, 0.281), (0.007 * x, 0.2885, 0.279), (0.015 * x, 0.2895, 0.274))]
        a.filo(bocca, [0.0009, 0.0011, 0.001, 0.0004], "testa", scuro, NUDO)
        o, verso = occhi[x]
        a.occhio(o, 0.0128, verso, "testa", rgb(196, 176, 52), 1.0)
        # bordo dell'occhio: una riga scura tutto attorno, come nei gatti veri
        r = unit(np.cross((0, 1, 0), verso))
        u = np.cross(verso, r)
        giro = [o + verso * 0.0082 + r * np.cos(t) * 0.0106 + u * np.sin(t) * 0.0098 for t in np.linspace(0, 2 * np.pi, 13)]
        a.filo(giro, [0.0014] * 13, "testa", scuro, NUDO)
        # la palpebra: scompare dentro l'occhio quando è aperto (la scala il quadrupede). Chiara come il pelo attorno
        # all'occhio: del colore del mantello, chiusa sul gatto nero pareva un buco
        a.pezzo([(ellissoide(o, (0.0146, 0.0146, 0.0146)), "palpebra_" + l)], 0.0042,
                lambda V, N, o=o: maschere(V, vicino(V, o + (0, -0.002, 0.013), 0.016, 0.002, (1.2, 0.16, 1.4)), 0.5), 0.001, PELO)
        # baffi e sopracciglia
        for i, (dy, fuori, cala) in enumerate(((0.004, 0.072, -0.006), (-0.001, 0.08, 0.008), (-0.0055, 0.07, 0.022), (0.0015, 0.058, 0.02))):
            p0 = sul_muso((0.018 * x, 0.2968 + dy, 0.2775 - i * 0.001)) - (0.001 * x, 0, 0.001)
            p1 = p0 + np.array((x * fuori * 0.5, dy * 1.2 - cala * 0.2, 0.004))
            p2 = p0 + np.array((x * fuori, dy * 2 - cala, -0.016))
            a.filo([p0, p1, p2], [0.00075, 0.0006, 0.00025], "testa", np.array((0.0, 1.0, 0.0)), NUDO)
        for dx in (0.0, 0.008):
            p0 = o + verso * 0.006 + np.array((x * (0.001 + dx), 0.0155, 0))
            a.filo([p0, p0 + (x * (0.012 + dx), 0.016, 0.01), p0 + (x * (0.028 + dx * 2), 0.019, 0.004)],
                   [0.0006, 0.0005, 0.0002], "testa", np.array((0.0, 1.0, 0.0)), NUDO)

        def orecchio_c(V, N):
            rosa = np.clip(N[:, 2] * 3 - 1.2, 0, 1) * np.clip((0.405 - V[:, 1]) * 90, 0, 1) * 0.75
            punta = np.clip((V[:, 1] - 0.398) * 70, 0, 1) * 0.6
            return maschere(V, punta, 0.0, rosa)
        orecchio = a.pezzo([(capsula((0.037 * x, 0.355, 0.208), (0.058 * x, 0.424, 0.202), 0.029, 0.002, (1, 1, 0.45)), "orecchio_" + l)],
                           0.0062, orecchio_c, 0.004, flusso=1.0)
        a.ciuffi(orecchio, 30, 0.016, 0.0016, lambda p, n, x=x: (x * 0.6, 0.7, 0.3),
                 lambda V: (V[:, 2] > 0.206) * np.clip((0.385 - V[:, 1]) * 60, 0, 1), 0.8, 0.3)
    # il pelo delle guance, che allarga il muso
    a.ciuffi(guance, 160, 0.015, 0.0028, lambda p, n: (p[0] * 20, -0.35, -0.4),
             lambda V: np.clip((np.abs(V[:, 0]) - 0.033) * 60, 0, 1) * np.clip((0.345 - V[:, 1]) * 60, 0, 1), 0.45)

    punti = [(0, 0.24, -0.17, "coda1"), (0, 0.25, -0.25, "coda2"), (0, 0.27, -0.33, "coda3"), (0, 0.31, -0.39, "coda4"), (0, 0.375, -0.41, "coda4")]

    def coda_c(V, N):
        riga = np.maximum(strisce(V, N, True), np.clip((V[:, 1] - 0.35) * 40, 0, 1))
        return maschere(V, riga)
    coda = a.pezzo([(capsula(p[:3], q[:3], r, r2), p[3]) for p, q, r, r2 in zip(punti, punti[1:], (0.027, 0.026, 0.025, 0.024), (0.026, 0.025, 0.024, 0.016))],
                   0.0105, coda_c, 0.008)
    a.ciuffi(coda, 220, 0.015, 0.0036, indietro, None, 0.45)
    return a


# ------------------------------------------------------------ cane della masseria: meticcio fulvo, petto e calzini crema
def cane():
    a = Animale(grana=1.3, sigma=0.022)
    a.osso("Back", None, (0, 0.443, -0.164))
    a.osso("Torso", "Back", (0, 0.419, -0.042))
    a.osso("Torso3", "Torso", (0, 0.411, 0.17))
    a.osso("Neck1", "Torso3", (0, 0.464, 0.29))
    a.osso("Neck2", "Neck1", (0, 0.51, 0.345))
    a.osso("Neck3", "Neck2", (0, 0.555, 0.385))
    a.osso("testa", "Neck3", (0, 0.602, 0.422))
    a.osso("Tail1", "Back", (0, 0.47, -0.235))
    a.osso("Tail2", "Tail1", (0, 0.545, -0.305))
    a.osso("Tail3", "Tail2", (0, 0.625, -0.295))
    for l, x in LATI:
        a.osso("FrontUpperLeg." + l, "Torso3", (0.072 * x, 0.385, 0.215))
        a.osso("FrontLowerLeg." + l, "FrontUpperLeg." + l, (0.082 * x, 0.245, 0.19))
        a.osso("FrontPaw." + l, "FrontLowerLeg." + l, (0.085 * x, 0.095, 0.214))  # il polso: il piede resta piatto
        a.osso("BackLeg." + l, "Back", (0.08 * x, 0.42, -0.17))
        a.osso("BackUpperLeg." + l, "BackLeg." + l, (0.088 * x, 0.27, -0.10))
        a.osso("BackLowerLeg." + l, "BackUpperLeg." + l, (0.088 * x, 0.14, -0.275))

    fulvo, crema, scuro = rgb(158, 104, 58), rgb(222, 206, 174), rgb(96, 60, 36)

    def mantello(V, N):
        c = tinta(V, fulvo)
        c = sfuma(c, rgb(184, 132, 78), (rumore(V, 14) - 0.45) * 1.8)
        c = sfuma(c, scuro, np.clip((N[:, 1] - 0.35) * 1.6, 0, 1) * np.clip((V[:, 1] - 0.45) * 12, 0, 1) * np.clip((0.3 - V[:, 2]) * 6, 0, 1) * 0.8)
        return c * (0.9 + 0.2 * rumore(V, 60, 2))[:, None]

    def corpo_c(V, N):
        c = mantello(V, N)
        n = (rumore(V, 30, 4) - 0.5) * 0.035
        # petto, ventre e gola crema
        petto = np.clip((V[:, 2] + n - 0.27) * 22, 0, 1) * np.clip((0.55 - V[:, 1] + n) * 14, 0, 1) * np.clip((0.1 - np.abs(V[:, 0])) * 30 + n * 20, 0, 1)
        ventre = np.clip((-N[:, 1] - 0.3) * 2.5, 0, 1) * np.clip((0.42 - V[:, 1]) * 14, 0, 1)
        calzini = np.clip((0.12 + n - V[:, 1]) * 40, 0, 1)
        gola = vicino(V, (0, 0.55, 0.43), 0.075, 0.03, (0.9, 1.2, 0.9))
        for m in (petto, ventre * 0.9, calzini, gola):
            c = sfuma(c, crema, m)
        for x in (1, -1):
            for z in (0.23, -0.25):
                for dito in (-0.55, 0.55):
                    c = sfuma(c, rgb(150, 124, 100), vicino(V, (0.085 * x + dito * 0.02, 0.02, z + 0.048), 0.0045, 0.003, (0.8, 2.4, 2.2)))
        return c

    corpo = [
        (ellissoide((0, 0.425, -0.05), (0.098, 0.108, 0.19)), "Torso"),
        (ellissoide((0, 0.41, 0.14), (0.11, 0.135, 0.13)), "Torso3"),
        (ellissoide((0, 0.445, -0.17), (0.1, 0.105, 0.105)), "Back"),
        (capsula((0, 0.43, 0.19), (0, 0.53, 0.36), 0.112, 0.086, (0.92, 1, 1)), "Neck1"),
        (capsula((0, 0.53, 0.36), (0, 0.605, 0.42), 0.086, 0.072, (0.95, 1, 1)), "Neck2"),
        (capsula((0, 0.565, 0.39), (0, 0.615, 0.43), 0.08, 0.068), "Neck3"),
    ]
    for x in (1, -1):
        l = "L" if x > 0 else "R"
        corpo += [
            (capsula((0.062 * x, 0.42, 0.20), (0.082 * x, 0.265, 0.19), 0.062, 0.036, (0.8, 1, 1)), "FrontUpperLeg." + l),
            (capsula((0.082 * x, 0.245, 0.19), (0.085 * x, 0.11, 0.212), 0.033, 0.025), "FrontLowerLeg." + l),
            (capsula((0.085 * x, 0.105, 0.212), (0.085 * x, 0.038, 0.232), 0.025, 0.025), "FrontPaw." + l),
            (ellissoide((0.085 * x, 0.025, 0.247), (0.036, 0.025, 0.045)), "FrontPaw." + l),
            (capsula((0.07 * x, 0.43, -0.17), (0.09 * x, 0.275, -0.11), 0.082, 0.04, (0.72, 1, 1)), "BackLeg." + l),
            (capsula((0.088 * x, 0.27, -0.11), (0.088 * x, 0.14, -0.272), 0.042, 0.026), "BackUpperLeg." + l),
            (capsula((0.088 * x, 0.14, -0.275), (0.086 * x, 0.042, -0.25), 0.027, 0.023), "BackLowerLeg." + l),
            (ellissoide((0.086 * x, 0.024, -0.232), (0.035, 0.024, 0.046)), "BackLowerLeg." + l),
        ]
        for dito in (-1.5, -0.5, 0.5, 1.5):
            for z, osso in ((0.23, "FrontPaw." + l), (-0.248, "BackLowerLeg." + l)):
                corpo += [(ellissoide((0.085 * x + dito * 0.0165, 0.015, z + 0.052 - abs(dito) * 0.007), (0.01, 0.012, 0.016)), osso)]
    tronco = a.pezzo(corpo, 0.018, corpo_c, 0.028, flusso=verticale(0.27, 0.1))
    a.ciuffi(tronco, 500, 0.02, 0.0055, indietro, lambda V: np.clip((V[:, 1] - 0.3) * 12, 0, 1), 0.22)
    # il collare di pelo sul petto e le frange dietro le cosce
    a.ciuffi(tronco, 160, 0.036, 0.007, giu, lambda V: vicino(V, (0, 0.44, 0.31), 0.1, 0.05), 0.3)
    a.ciuffi(tronco, 80, 0.04, 0.006, giu, lambda V: vicino(V, (0, 0.34, -0.21), 0.11, 0.04, (1.2, 1, 0.5)), 0.3)

    da = a.pezzi.__len__()
    testa = [
        (ellissoide((0, 0.668, 0.455), (0.078, 0.072, 0.078)), "testa"),
        (ellissoide((0.038, 0.64, 0.47), (0.048, 0.042, 0.05)), "testa"),
        (ellissoide((-0.038, 0.64, 0.47), (0.048, 0.042, 0.05)), "testa"),
        (capsula((0, 0.65, 0.50), (0, 0.636, 0.584), 0.043, 0.027, (1.05, 0.9, 1)), "testa"),
        (ellissoide((0, 0.618, 0.55), (0.027, 0.018, 0.044)), "testa"),  # la mandibola
        (ellissoide((0.022, 0.633, 0.555), (0.019, 0.019, 0.034)), "testa"),
        (ellissoide((-0.022, 0.633, 0.555), (0.019, 0.019, 0.034)), "testa"),
        (ellissoide((0.033, 0.708, 0.50), (0.028, 0.017, 0.022)), "testa"),  # le arcate
        (ellissoide((-0.033, 0.708, 0.50), (0.028, 0.017, 0.022)), "testa"),
    ]
    occhi = {}
    for x in (1, -1):
        verso = unit((0.38 * x, 0.06, 0.92))
        p = sulla_pelle(testa, 0.022, (0.01 * x, 0.678, 0.465), unit((0.46 * x, 0.08, 0.89)))
        occhi[x] = (p - verso * 0.0095, verso)

    def testa_c(V, N):
        c = mantello(V, N)
        n = (rumore(V, 45, 4) - 0.5) * 0.02
        muso = np.clip((V[:, 2] - 0.51 + n) * 50, 0, 1) * np.clip((0.668 + n - V[:, 1]) * 60, 0, 1)
        guance = np.clip((0.643 + n - V[:, 1]) * 60, 0, 1)
        lista = np.clip((0.011 - np.abs(V[:, 0]) + n * 0.4) * 160, 0, 1) * np.clip((V[:, 2] - 0.5) * 30, 0, 1) * np.clip((0.72 - V[:, 1]) * 40, 0, 1)
        for m in (muso, guance, lista):
            c = sfuma(c, crema, m)
        for x in (1, -1):
            o = occhi[x][0]
            c = sfuma(c, crema, vicino(V, (0.035 * x, 0.718, 0.52), 0.014, 0.007, (1.2, 0.8, 1.3)))  # le «quattr'occhi»
            c = sfuma(c, rgb(120, 76, 46), vicino(V, o + (0, 0, 0.004), 0.023, 0.008, (1.2, 0.8, 1.2)) * 0.8)
        return c
    faccia = a.pezzo(testa, 0.012, testa_c, 0.022, flusso=0.3)

    def nero(V, N):
        return tinta(V, rgb(30, 24, 22)) * (0.85 + 0.3 * rumore(V, 300, 9))[:, None]
    a.pezzo([(ellissoide((0, 0.648, 0.605), (0.022, 0.0165, 0.015)), "testa"),
             (ellissoide((0, 0.637, 0.607), (0.009, 0.014, 0.011)), "testa")], 0.0058, nero, 0.006, NUDO)

    def sul_muso(q):
        centro = np.array((0, 0.638, 0.53))
        return sulla_pelle(testa, 0.022, centro, np.array(q) - centro)
    for x in (1, -1):
        l = "L" if x > 0 else "R"
        o, verso = occhi[x]
        a.occhio(o, 0.0138, verso, "testa", rgb(112, 62, 22), 0.0)
        r = unit(np.cross((0, 1, 0), verso))
        u = np.cross(verso, r)
        giro = [o + verso * 0.0092 + r * np.cos(t) * 0.0116 + u * np.sin(t) * 0.0096 for t in np.linspace(0, 2 * np.pi, 13)]
        a.filo(giro, [0.0024 if np.sin(t) > 0.3 else 0.0016 for t in np.linspace(0, 2 * np.pi, 13)], "testa", rgb(48, 30, 22), NUDO, 4)
        # la bocca, che dal naso scende e piega in su all'angolo
        bocca = [sul_muso(q) + (0, 0, 0.0006) for q in
                 ((0.002 * x, 0.624, 0.60), (0.014 * x, 0.617, 0.594), (0.028 * x, 0.617, 0.577), (0.038 * x, 0.624, 0.552))]
        a.filo([(0, 0.635, 0.6085)] + bocca, [0.0016, 0.0018, 0.0022, 0.002, 0.0008], "testa", rgb(52, 30, 26), NUDO)
        for dy in (0.0, -0.008):  # i puntini dei baffi e qualche baffo corto
            p0 = sul_muso((0.026 * x, 0.636 + dy, 0.575))
            a.filo([p0, p0 + (x * 0.02, -0.003, 0.004), p0 + (x * 0.038, -0.012, -0.004)], [0.0006, 0.0005, 0.0002], "testa", rgb(222, 204, 176))

        def orecchio_c(V, N):
            c = mantello(V, N)
            dentro = np.clip(N[:, 2] * 4 - 2.6, 0, 1) * np.clip((0.795 - V[:, 1]) * 40, 0, 1)
            c = sfuma(c, rgb(170, 118, 96), dentro * 0.85)
            return sfuma(c, scuro * 0.8, np.clip((V[:, 1] - 0.785) * 40, 0, 1))
        orecchio = a.pezzo([(capsula((0.05 * x, 0.718, 0.45), (0.084 * x, 0.815, 0.437), 0.038, 0.004, (1, 1, 0.42)), "testa")],
                           0.0085, orecchio_c, 0.006, flusso=1.0)
        a.ciuffi(orecchio, 34, 0.024, 0.0028, lambda p, n, x=x: (x * 0.6, 0.7, 0.3),
                 lambda V: (V[:, 2] > 0.444) * np.clip((0.765 - V[:, 1]) * 40, 0, 1), 0.7, 0.3)
    a.ciuffi(faccia, 150, 0.022, 0.0042, lambda p, n: (p[0] * 14, -0.4, -0.6),
             lambda V: np.clip((np.abs(V[:, 0]) - 0.045) * 50 + (0.48 - V[:, 2]) * 20, 0, 1), 0.35)

    # la testa, con occhi, naso, bocca e orecchie, cresce del 9% attorno alla nuca e scende sul collo più corto
    nuca = np.array((0, 0.635, 0.43))
    for p in a.pezzi[da:]:
        p["V"] = nuca + (p["V"] - nuca) * 1.09 + (0, -0.033, -0.008)
        if p["C"][0, 3] > 0.16:
            p["UV"] = p["V"][:, :2].copy()
            p["UV2"] = np.stack([p["V"][:, 2], p["UV2"][:, 1]], 1)

    punti = [(0, 0.45, -0.22, "Tail1"), (0, 0.545, -0.305, "Tail2"), (0, 0.625, -0.295, "Tail3"), (0, 0.65, -0.215, "Tail3")]

    def coda_c(V, N):
        c = mantello(V, N)
        return sfuma(c, crema, np.clip((V[:, 2] + 0.27) * 30, 0, 1) * np.clip((V[:, 1] - 0.57) * 30, 0, 1))
    coda = a.pezzo([(capsula(p[:3], q[:3], r, r2), p[3]) for p, q, r, r2 in zip(punti, punti[1:], (0.033, 0.042, 0.035), (0.042, 0.035, 0.014))],
                   0.013, coda_c, 0.012)
    a.ciuffi(coda, 380, 0.03, 0.008, lambda p, n: (0, 0.2, -1) if p[2] < -0.29 else (0, -0.3, -1), None, 0.45)
    return a
