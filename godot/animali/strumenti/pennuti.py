"""Gallina, gallo e pulcino: maglia nuova sullo scheletro e sulle clip di prima (sorgenti/). Il piumaggio della gallina
porta nei vertici «luce» (rosso) e «coda» (verde): il colore del manto lo mette modello.gd, uno per gallina."""
import numpy as np

import glb
from forme import NUDO, PELO, PIUME, Animale, capsula, ellissoide, rgb, rumore, sfuma, sulla_pelle, tinta, unit, vicino

LATI = (("L", 1), ("R", -1))


def _scheletro(a, file):
    for nome, pos in glb.ossa_di(file):
        a.osso(nome, None, pos)


# ------------------------------------------------------------ gallina
def gallina(sorgente):
    a = Animale(grana=1.55, sigma=0.012)
    _scheletro(a, sorgente)

    def manto(luce, coda=0.0):
        return np.array((luce, coda, 0.0))

    def piume(V, N, coda=0.0):
        luce = 0.93 + 0.14 * rumore(V, 40, 3) - 0.08 * np.clip(-N[:, 1], 0, 1)
        k = np.broadcast_to(coda, len(V))
        return np.stack([luce, k, np.zeros(len(V))], 1)

    def corpo_c(V, N):
        dietro = np.clip((-0.07 - V[:, 2]) * 14, 0, 1) * np.clip((V[:, 1] - 0.2) * 14, 0, 1)
        return piume(V, N, dietro)

    corpo = [
        (ellissoide((0, 0.217, -0.008), (0.09, 0.09, 0.122)), "corpo"),
        (ellissoide((0, 0.212, 0.06), (0.078, 0.084, 0.076)), "corpo"),
        (capsula((0, 0.235, -0.05), (0, 0.292, -0.128), 0.072, 0.034, (0.85, 1, 1)), "coda"),
        (capsula((0, 0.235, 0.075), (0, 0.33, 0.125), 0.062, 0.037), "collo"),
        (capsula((0, 0.32, 0.128), (0, 0.395, 0.143), 0.038, 0.029), "Bone_017"),
    ]
    for x in (1, -1):
        g = "gamba_L" if x < 0 else "gamba_R"
        corpo.append((ellissoide((0.044 * x, 0.162, 0.008), (0.038, 0.052, 0.046)), g))
    tronco = a.pezzo(corpo, 0.0135, corpo_c, 0.03, PIUME)
    a.ciuffi(tronco, 110, 0.028, 0.01, lambda p, n: (0, -0.45, -1), lambda V: np.clip((V[:, 1] - 0.14) * 20, 0, 1) * (V[:, 1] < 0.33), 0.16, 0.08)
    for p in a.pezzi[-1:]:
        p["C"][:, 3] = PIUME
    testa = [(ellissoide((0, 0.402, 0.148), (0.029, 0.031, 0.033)), "testa"),
             (capsula((0, 0.37, 0.14), (0, 0.40, 0.145), 0.028, 0.028), "testa")]
    occhi = {}
    for x in (1, -1):
        verso = unit((0.94 * x, 0.08, 0.34))
        p = sulla_pelle(testa, 0.012, (0, 0.408, 0.158), verso)
        occhi[x] = (p - verso * 0.0042, verso)

    def testa_c(V, N):
        return piume(V, N)
    a.pezzo(testa, 0.0072, testa_c, 0.012, PIUME)

    def rosso(V, N):
        return tinta(V, rgb(188, 44, 36)) * (0.82 + 0.34 * rumore(V, 220, 5))[:, None]

    def giallo(V, N):
        return tinta(V, rgb(214, 164, 62)) * (0.85 + 0.3 * rumore(V, 160, 6))[:, None]
    # la faccia nuda rossa attorno agli occhi
    for x in (1, -1):
        o, verso = occhi[x]
        a.pezzo([(ellissoide(o - verso * 0.0035, (0.008, 0.0105, 0.012)), "testa")], 0.0033, rosso, 0.002, NUDO)
        a.occhio(o - verso * 0.0002, 0.0068, verso, "testa", rgb(222, 128, 30), 0.0)
        # la palpebra di sopra
        r = unit(np.cross((0, 1, 0), verso))
        u = np.cross(verso, r)
        arco = [o + verso * 0.005 + r * np.cos(t) * 0.0062 + u * np.sin(t) * 0.0058 for t in np.linspace(0, np.pi, 6)]
        a.filo(arco, [0.0012] * 6, "testa", rgb(122, 34, 28))
    # cresta a tre punte, bargigli, becco (mandibola di sopra e di sotto)
    cresta = [(capsula((0, 0.424, 0.148), (0, 0.462, 0.152), 0.011, 0.0048, (0.55, 1, 1)), "Bone_052"),
              (capsula((0, 0.428, 0.165), (0, 0.456, 0.182), 0.0105, 0.0045, (0.55, 1, 1)), "Bone_047"),
              (capsula((0, 0.422, 0.132), (0, 0.447, 0.124), 0.0095, 0.0042, (0.55, 1, 1)), "Bone_053"),
              (capsula((0, 0.424, 0.135), (0, 0.426, 0.172), 0.0095, 0.009, (0.55, 1, 1)), "testa")]
    a.pezzo(cresta, 0.0049, rosso, 0.006, NUDO)
    for x in (1, -1):
        a.pezzo([(capsula((0.007 * x, 0.386, 0.174), (0.009 * x, 0.362, 0.171), 0.0048, 0.0085, (0.7, 1, 1)), "Bone_050")],
                0.0038, rosso, 0.004, NUDO)
    a.pezzo([(capsula((0, 0.405, 0.172), (0, 0.399, 0.207), 0.0115, 0.0014, (0.85, 1, 1)), "Bone_056")], 0.0038, giallo, 0.003, NUDO)
    a.pezzo([(capsula((0, 0.395, 0.17), (0, 0.392, 0.196), 0.007, 0.0012, (0.9, 0.75, 1)), "Bone_055")], 0.0036, giallo, 0.002, NUDO)
    a.filo([(0.0095, 0.3995, 0.176), (0.004, 0.3975, 0.194), (0, 0.3968, 0.206), (-0.004, 0.3975, 0.194), (-0.0095, 0.3995, 0.176)],
           [0.0008] * 5, "Bone_056", rgb(112, 74, 30))
    for x in (1, -1):
        a.filo([(0.0062 * x, 0.409, 0.182), (0.005 * x, 0.408, 0.19)], [0.0014, 0.0008], "Bone_056", rgb(128, 86, 34))

    # ali: un guscio sul fianco e le remiganti che finiscono sopra la coda
    for x in (1, -1):
        a.pezzo([(ellissoide((0.079 * x, 0.232, -0.002), (0.022, 0.056, 0.092)), "corpo"),
                 (ellissoide((0.074 * x, 0.245, 0.035), (0.026, 0.05, 0.05)), "corpo")], 0.0125,
                lambda V, N: piume(V, N) * (0.95, 1, 1), 0.02, PIUME)
        for riga, (y, lungo, quante) in enumerate(((0.252, 0.085, 4), (0.228, 0.1, 5), (0.204, 0.082, 4))):
            for i in range(quante):
                z = 0.03 - i * 0.026
                base = (x * (0.098 - riga * 0.002), y - i * 0.002, z)
                punta = (x * (0.088 - i * 0.008), y - 0.02 - riga * 0.004 + i * 0.006, z - lungo * (0.65 + 0.09 * i))
                a.penna(base, punta, 0.028, (x, 0.25, 0), "corpo", manto(0.9 + 0.05 * riga - 0.015 * i, 0.12 * i), PIUME, manto(0.68, 0.3))
    # coda a ventaglio
    for i in range(11):
        t = (i - 5) / 5.0
        base = (t * 0.022, 0.262 - abs(t) * 0.012, -0.105)
        punta = (t * 0.07, 0.385 - abs(t) * 0.055 + a.caso.rand() * 0.012, -0.19 - 0.015 * abs(t))
        a.penna(base, punta, 0.042, (t * 0.8, 0.35, -0.6), "Bone_003", manto(0.95, 0.75), PIUME, manto(0.72, 1.0))
    for i in range(7):
        t = (i - 3) / 3.0
        a.penna((t * 0.045, 0.268, -0.065), (t * 0.062, 0.305 - abs(t) * 0.03, -0.172), 0.036, (t, 1, -0.3), "coda",
                manto(1.0, 0.2), PIUME, manto(0.85, 0.55))
    # le piume lunghe del collo, che ricadono sulle spalle
    for giro, (y, r, lungo, quante) in enumerate(((0.375, 0.031, 0.045, 14), (0.335, 0.04, 0.052, 16), (0.29, 0.054, 0.058, 16))):
        for i in range(quante):
            an = 2 * np.pi * (i + giro * 0.5) / quante
            zc = 0.143 - (0.40 - y) * 0.42
            n = np.array((np.sin(an), 0.25, np.cos(an)))
            base = np.array((np.sin(an) * r * 0.9, y + 0.012, zc + np.cos(an) * r * 0.9))
            punta = np.array((np.sin(an) * (r + 0.014), y - lungo, zc - 0.012 + np.cos(an) * (r + 0.014)))
            a.penna(base, punta, 0.018, n, "Bone_017" if giro == 0 else "collo", manto(1.04 - 0.02 * giro), PIUME, manto(0.86))

    def zampa(V, N):
        righe = 0.5 + 0.5 * np.sin(V[:, 1] * 900)
        return tinta(V, rgb(208, 158, 58)) * (0.82 + 0.16 * righe + 0.12 * rumore(V, 200, 8))[:, None]
    for x in (1, -1):
        suf = "R" if x > 0 else "L"
        stinco = {"R": ("Bone_008", "Bone_007", "Bone_006"), "L": ("Bone_013", "Bone_012", "Bone_011")}[suf]
        p = {n: a.ossa[a.indice(n)][2] for n in stinco}
        piede = a.ossa[a.indice("piede_" + suf)][2]
        caviglia = (piede[0], 0.02, piede[2])
        a.pezzo([(capsula((0.046 * x, 0.14, 0.03), p[stinco[0]], 0.012, 0.0095), stinco[0]),
                 (capsula(p[stinco[0]], p[stinco[1]], 0.0095, 0.008), stinco[0]),
                 (capsula(p[stinco[1]], caviglia, 0.008, 0.0085), stinco[1])], 0.0058, zampa, 0.006, NUDO)
        dita = {"R": (("Bone_026", "Bone_025", "Bone_024"), ("Bone_030", "Bone_029", "Bone_028"), ("Bone_034", "Bone_033", "Bone_032")),
                "L": (("Bone_038", "Bone_037", "Bone_036"), ("Bone_042", "Bone_041", "Bone_040"), ("Bone_046", "Bone_045", "Bone_044"))}[suf]
        fini = ((0.103 * x, 0.082), (0.02 * x, 0.085), (0.057 * x, 0.118)) if suf == "R" else ((0.05 * x, -0.005), (0.1 * x, 0.082), (0.058 * x, 0.116))
        for catena, fine in zip(dita, fini):
            punti = [np.array(caviglia)] + [a.ossa[a.indice(n)][2] for n in catena] + [np.array((fine[0], 0.004, fine[1]))]
            prim = [(capsula(punti[i], punti[i + 1], 0.0074 - i * 0.0013, 0.0066 - i * 0.0013), catena[min(i, 2)]) for i in range(len(punti) - 1)]
            a.pezzo(prim, 0.0052, zampa, 0.003, NUDO)
            a.filo([punti[-1], punti[-1] + unit(punti[-1] - punti[-2]) * (0.009, 0, 0.009) - (0, 0.002, 0)], [0.0022, 0.0002], catena[2], rgb(96, 70, 40))
        a.filo([caviglia, (0.05 * x, 0.008, 0.018), (0.047 * x, 0.004, 0.004)], [0.006, 0.0045, 0.0008], "piede_" + suf, rgb(200, 150, 56))
    return a


# ------------------------------------------------------------ pulcino: una nuvola di piumino giallo
def pulcino(sorgente):
    a = Animale(grana=1.8, sigma=0.006)
    _scheletro(a, sorgente)

    def piumino(V, N):
        c = tinta(V, rgb(224, 188, 78))
        c = sfuma(c, rgb(236, 213, 130), np.clip((-N[:, 1] + 0.1) * 1.5 + (V[:, 2] - 0.02) * 12, 0, 1))
        c = sfuma(c, rgb(188, 142, 56), np.clip((N[:, 1] - 0.5) * 2, 0, 1) * np.clip((0.02 - V[:, 2]) * 30, 0, 1) * (rumore(V, 70, 3) > 0.45))
        return c * (0.92 + 0.14 * rumore(V, 200, 2))[:, None]

    corpo = a.pezzo([(ellissoide((0, 0.055, -0.007), (0.037, 0.034, 0.046)), "corpo"),
                     (ellissoide((0, 0.06, 0.012), (0.032, 0.033, 0.033)), "corpo"),
                     (capsula((0, 0.062, -0.035), (0, 0.078, -0.065), 0.017, 0.004), "corpo")], 0.0062, piumino, 0.012, PELO, 0.0, (0.0016, 260))
    a.ciuffi(corpo, 170, 0.011, 0.0024, lambda p, n: (0, -0.4, -1), None, 0.7, 0.1)
    testa = [(ellissoide((0, 0.099, 0.024), (0.028, 0.028, 0.029)), "testa"),
             (ellissoide((0, 0.085, 0.02), (0.022, 0.018, 0.022)), "testa")]
    capo = a.pezzo(testa, 0.005, piumino, 0.01, PELO, 0.0, (0.001, 300))
    occhi = {}
    for x in (1, -1):
        verso = unit((0.82 * x, 0.08, 0.57))
        p = sulla_pelle(testa, 0.01, (0, 0.102, 0.026), verso)
        occhi[x] = (p - verso * 0.0035, verso)
    a.ciuffi(capo, 90, 0.0065, 0.0017, lambda p, n: (0, 0.1, -1),
             lambda V: np.clip(1 - vicino(V, occhi[1][0], 0.012, 0.003) - vicino(V, occhi[-1][0], 0.012, 0.003), 0, 1) * (V[:, 2] < 0.043), 0.7, 0.1)

    def becco(V, N):
        return tinta(V, rgb(228, 138, 46)) * (0.9 + 0.2 * rumore(V, 300, 6))[:, None]
    a.pezzo([(capsula((0, 0.097, 0.048), (0, 0.092, 0.068), 0.0082, 0.0006, (1, 0.72, 1)), "testa")], 0.0026, becco, 0.001, NUDO)
    a.pezzo([(capsula((0, 0.0905, 0.047), (0, 0.0885, 0.06), 0.0052, 0.0005, (1, 0.7, 1)), "testa")], 0.0025, becco, 0.001, NUDO)
    for x in (1, -1):
        o, verso = occhi[x]
        a.occhio(o, 0.0058, verso, "testa", rgb(26, 18, 14), 0.0)
        suf = "R" if x > 0 else "L"
        ala = a.pezzo([(ellissoide((0.034 * x, 0.06, -0.01), (0.009, 0.019, 0.029)), "corpo")], 0.0048, piumino, 0.004, PELO)
        a.ciuffi(ala, 40, 0.012, 0.0024, lambda p, n: (0, -0.25, -1), None, 0.3, 0.12)

        def zampa(V, N):
            return tinta(V, rgb(222, 142, 56))
        cima, giu = (0.018 * x, 0.038, -0.006), (0.02 * x, 0.006, -0.008)
        a.pezzo([(capsula(cima, giu, 0.0042, 0.0034), "gamba_" + suf)], 0.0036, zampa, 0.002, NUDO)
        for fine in ((0.033 * x, 0.02), (0.019 * x, 0.028), (0.006 * x, 0.02), (0.022 * x, -0.022)):
            a.filo([giu, ((giu[0] + fine[0]) * 0.5, 0.0045, (giu[2] + fine[1]) * 0.5), (fine[0], 0.0015, fine[1])],
                   [0.0031, 0.0026, 0.0008], "piede_" + suf, rgb(222, 142, 56), NUDO, 4)
    return a


# ------------------------------------------------------------ gallo: mantellina d'oro, sella rame, falci verde nero
def gallo(sorgente):
    a = Animale(grana=1.95, sigma=0.014)
    _scheletro(a, sorgente)
    nero, verde = rgb(24, 24, 28), rgb(28, 58, 52)
    rame, oro, petto = rgb(128, 48, 22), rgb(206, 118, 32), rgb(52, 26, 20)

    def screzia(V, colore, quanto=0.22):
        return tinta(V, colore) * (1.0 - quanto + 2 * quanto * rumore(V, 70, 3))[:, None]

    def corpo_c(V, N):
        c = screzia(V, petto)
        c = sfuma(c, rame, np.clip((N[:, 1] + 0.1) * 2, 0, 1) * np.clip((0.12 - V[:, 2]) * 12, 0, 1))
        c = sfuma(c, oro * 0.8, np.clip((V[:, 1] - 0.44) * 14, 0, 1))  # il collo sotto le lance
        return sfuma(c, nero, np.clip((0.3 - V[:, 1]) * 14, 0, 1))
    corpo = [
        (ellissoide((0, 0.358, -0.035), (0.098, 0.1, 0.14)), "Backbone"),
        (ellissoide((0, 0.385, 0.07), (0.084, 0.1, 0.085)), "Backbone.001"),
        (ellissoide((0, 0.385, -0.12), (0.07, 0.07, 0.08)), "Hip.001"),
        (capsula((0, 0.42, 0.1), (0, 0.55, 0.14), 0.06, 0.038), "Backbone.001"),
        (capsula((0, 0.54, 0.14), (0, 0.65, 0.148), 0.038, 0.029), "Backbone.002"),
    ]
    for x in (1, -1):
        corpo.append((capsula((0.048 * x, 0.32, -0.035), (0.064 * x, 0.225, 0.038), 0.047, 0.022), "Leg_L" if x > 0 else "Leg_R"))
    a.pezzo(corpo, 0.0135, corpo_c, 0.03, PIUME)

    testa = [(ellissoide((0, 0.664, 0.155), (0.029, 0.031, 0.035)), "testa"),
             (capsula((0, 0.63, 0.145), (0, 0.66, 0.15), 0.029, 0.029), "testa")]
    a.pezzo(testa, 0.0054, lambda V, N: screzia(V, oro, 0.12), 0.012, PIUME)
    occhi = {}
    for x in (1, -1):
        verso = unit((0.94 * x, 0.06, 0.34))
        p = sulla_pelle(testa, 0.012, (0, 0.672, 0.166), verso)
        occhi[x] = (p - verso * 0.004, verso)

    def rosso(V, N):
        return tinta(V, rgb(176, 34, 30)) * (0.8 + 0.36 * rumore(V, 220, 5))[:, None]

    def corno(V, N):
        return sfuma(tinta(V, rgb(196, 160, 92)), rgb(96, 74, 46), np.clip((V[:, 1] - 0.668) * 120, 0, 1))
    for x in (1, -1):
        o, verso = occhi[x]
        # la faccia nuda rossa e l'orecchione bianco
        a.pezzo([(ellissoide(o - verso * 0.0032, (0.0085, 0.0125, 0.0145)), "testa")], 0.0034, rosso, 0.002, NUDO)
        a.pezzo([(ellissoide((0.0265 * x, 0.648, 0.156), (0.005, 0.0105, 0.0085)), "testa")], 0.0032,
                lambda V, N: tinta(V, rgb(226, 220, 204)), 0.002, NUDO)
        a.occhio(o, 0.0068, verso, "testa", rgb(214, 110, 24), 0.0)
        r = unit(np.cross((0, 1, 0), verso))
        u = np.cross(verso, r)
        arco = [o + verso * 0.0055 + r * np.cos(t) * 0.0066 + u * np.sin(t) * 0.006 for t in np.linspace(-0.2, np.pi + 0.2, 7)]
        a.filo(arco, [0.0015] * 7, "testa", rgb(112, 24, 22))
    # la cresta grande a cinque punte, i bargigli lunghi, il becco adunco
    punte = ((0.20, 0.734, 0.205), (0.182, 0.756, 0.182), (0.16, 0.762, 0.156), (0.138, 0.752, 0.128), (0.118, 0.728, 0.098))
    cresta = [(capsula((0, 0.695, z0), (0, y, z), 0.012, 0.0045, (0.45, 1, 1)), "Comb") for z0, y, z in punte]
    cresta.append((capsula((0, 0.694, 0.195), (0, 0.69, 0.12), 0.015, 0.012, (0.45, 1, 1)), "Comb"))
    a.pezzo(cresta, 0.0044, rosso, 0.009, NUDO)
    for x, osso in ((1, "Beak_L"), (-1, "Beak_R")):
        a.pezzo([(capsula((0.008 * x, 0.648, 0.18), (0.011 * x, 0.601, 0.176), 0.005, 0.012, (0.55, 1, 1)), osso)], 0.0042, rosso, 0.004, NUDO)
    a.pezzo([(capsula((0, 0.673, 0.182), (0, 0.667, 0.208), 0.0125, 0.006, (0.85, 1, 1)), "Beak"),
             (capsula((0, 0.667, 0.208), (0, 0.654, 0.221), 0.006, 0.0012), "Beak")], 0.0036, corno, 0.003, NUDO)
    a.pezzo([(capsula((0, 0.659, 0.18), (0, 0.655, 0.207), 0.0075, 0.0015, (0.9, 0.7, 1)), "Beak")], 0.0036, corno, 0.002, NUDO)
    a.filo([(0.011, 0.664, 0.184), (0.005, 0.661, 0.204), (0, 0.6605, 0.214), (-0.005, 0.661, 0.204), (-0.011, 0.664, 0.184)],
           [0.0009] * 5, "Beak", rgb(70, 46, 24))

    # la mantellina: lance d'oro che dal capo ricadono sul petto e sulle spalle
    for giro, (y, z, r, lungo, quante) in enumerate(((0.645, 0.146, 0.029, 0.07, 14), (0.6, 0.142, 0.036, 0.085, 16),
                                                      (0.545, 0.132, 0.045, 0.095, 16), (0.49, 0.114, 0.062, 0.1, 18))):
        colore = oro + (rame - oro) * (giro / 4.0)
        for i in range(quante):
            an = 2 * np.pi * (i + giro * 0.5) / quante
            n = np.array((np.sin(an), 0.3, np.cos(an)))
            base = np.array((np.sin(an) * r * 0.92, y + 0.016, z + np.cos(an) * r * 0.92))
            punta = np.array((np.sin(an) * (r + 0.022), y - lungo, z - 0.02 + np.cos(an) * (r + 0.018)))
            osso = "Backbone.002" if giro < 2 else "Backbone.001"
            a.penna(base, punta, 0.02, n, osso, colore * (0.9 + 0.22 * a.caso.rand()), PIUME, colore * 0.72)
    # ali: guscio rame, fascia nera dai riflessi verdi, remiganti
    for x in (1, -1):
        a.pezzo([(ellissoide((0.086 * x, 0.372, -0.012), (0.024, 0.062, 0.098)), "Backbone"),
                 (ellissoide((0.08 * x, 0.39, 0.035), (0.028, 0.052, 0.052)), "Backbone")], 0.0125,
                lambda V, N: sfuma(screzia(V, rame), verde, np.clip((0.375 - V[:, 1]) * 60, 0, 1) * np.clip((V[:, 1] - 0.34) * 60, 0, 1)), 0.02, PIUME)
        for riga, (y, lungo, quante, colore) in enumerate(((0.395, 0.1, 4, rame), (0.363, 0.115, 5, verde), (0.337, 0.105, 4, petto))):
            for i in range(quante):
                z = 0.03 - i * 0.028
                base = (x * (0.109 - riga * 0.003), y - i * 0.002, z)
                punta = (x * (0.096 - i * 0.008), y - 0.028 - riga * 0.004 + i * 0.006, z - lungo * (0.65 + 0.09 * i))
                a.penna(base, punta, 0.03, (x, 0.25, 0), "Backbone", colore * (0.9 + 0.2 * a.caso.rand()), PIUME, colore * 0.6)
    # le lance della sella, che scendono ai lati della coda
    for x in (1, -1):
        for i in range(9):
            z = -0.05 - i * 0.012
            base = (x * (0.035 + i * 0.002), 0.458 - i * 0.004, z)
            punta = (x * (0.095 - i * 0.002), 0.33 - i * 0.004 + a.caso.rand() * 0.02, z - 0.06 - i * 0.004)
            a.penna(base, punta, 0.022, (x, 0.6, -0.2), "Hip.001", oro * (0.8 + 0.3 * a.caso.rand()), PIUME, rame)
    # le timoniere dritte e le falci: ogni falce è una catena di lame che sale e ricade
    for i in range(9):
        t = (i - 4) / 4.0
        a.penna((t * 0.02, 0.4, -0.15), (t * 0.065, 0.53 - abs(t) * 0.07, -0.235 - 0.02 * abs(t)), 0.05,
                (t * 0.9, 0.3, -0.5), "Hip.001", nero, PIUME, verde * 0.8)
    for i, (x, alto, dietro, fine) in enumerate(((0.0, 0.66, -0.34, 0.37), (0.022, 0.62, -0.35, 0.34), (-0.022, 0.615, -0.36, 0.33),
                                                (0.038, 0.565, -0.32, 0.31), (-0.038, 0.555, -0.325, 0.32), (0.008, 0.59, -0.29, 0.40),
                                                (-0.012, 0.6, -0.28, 0.42))):
        p0, p1 = np.array((x * 0.4, 0.405, -0.14)), np.array((x, alto + 0.06, -0.19))
        p2, p3 = np.array((x * 1.6, alto, dietro)), np.array((x * 1.9, fine, dietro - 0.03))
        t = np.linspace(0, 1, 7)[:, None]
        curva = (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t ** 2 * p2 + t ** 3 * p3
        for k in range(len(curva) - 1):
            giu, su = curva[k], curva[k + 1] + (curva[k + 1] - curva[k]) * 0.35
            largo = 0.042 * (1.0 - k / 9.0)
            colore = nero + (verde - nero) * (0.35 + 0.65 * np.sin(np.pi * (k + i % 3) / 7.0) ** 2)
            # la lama un poco voltata all'indietro: di taglio, vista da dietro, pareva un filo
            a.penna(giu, su, largo, (0.7 if x >= 0 else -0.7, 0.35, -0.65), "Hip.001", colore, PIUME)

    def zampa(V, N):
        righe = 0.5 + 0.5 * np.sin(V[:, 1] * 700)
        return tinta(V, rgb(192, 150, 62)) * (0.8 + 0.18 * righe + 0.14 * rumore(V, 200, 8))[:, None]
    for x, s in ((1, "L"), (-1, "R")):
        def osso(n, s=s):
            return a.ossa[a.indice(n % s)][2]
        caviglia = np.array((0.061 * x, 0.028, 0.003))
        # la coscia piumata fino al garretto: nudo resta solo il tarso, sennò camminava sui trampoli
        a.pezzo([(capsula((0.064 * x, 0.235, 0.034), osso("Leg_%s.001"), 0.03, 0.025), "Leg_%s.001" % s),
                 (capsula(osso("Leg_%s.001"), osso("Leg_%s.002"), 0.024, 0.012), "Leg_%s.001" % s)],
                0.0095, lambda V, N: sfuma(screzia(V, petto), nero, np.clip((0.2 - V[:, 1]) * 14, 0, 1)), 0.012, PIUME)
        a.pezzo([(capsula((0.065 * x, 0.232, 0.034), osso("Leg_%s.001"), 0.014, 0.011), "Leg_%s.001" % s),
                 (capsula(osso("Leg_%s.001"), osso("Leg_%s.002"), 0.011, 0.01), "Leg_%s.001" % s),
                 (capsula(osso("Leg_%s.002"), caviglia, 0.01, 0.0105), "Leg_%s.002" % s)], 0.0064, zampa, 0.006, NUDO)
        a.filo([osso("Leg_%s.002") + (-0.006 * x, -0.052, -0.008), osso("Leg_%s.002") + (-0.01 * x, -0.042, -0.027)],
               [0.0045, 0.0004], "Leg_%s.002" % s, rgb(120, 96, 56))  # lo sperone
        for catena, fine in ((("Finger_%s", "Finger_%s.004", "Finger_%s.005"), (0.061, 0.074)),
                             (("Finger_%s.001", "Finger_%s.006", "Finger_%s.007"), (0.105, 0.056)),
                             (("Finger_%s.002", "Finger_%s.008", "Finger_%s.009"), (0.015, 0.058)),
                             (("Finger_%s.012", "Finger_%s.011", "Finger_%s.010"), (0.048, -0.044))):
            punti = [caviglia] + [osso(n) for n in catena[1:]] + [np.array((fine[0] * x, 0.006, fine[1]))]
            prim = [(capsula(punti[i], punti[i + 1], 0.0092 - i * 0.0015, 0.0078 - i * 0.0015), catena[min(i, 2)] % s) for i in range(len(punti) - 1)]
            a.pezzo(prim, 0.0058, zampa, 0.003, NUDO)
            a.filo([punti[-1], punti[-1] + unit(punti[-1] - punti[-2]) * (0.012, 0, 0.012) - (0, 0.004, 0)], [0.003, 0.0002], catena[2] % s, rgb(84, 64, 38))
    return a
