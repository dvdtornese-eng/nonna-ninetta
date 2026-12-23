"""I gesti della spianatoia oltre all'impastare (solo Godot, entrano con scene_nuove.py): stendere col mattarello,
formare (il filone e le orecchiette col pollice), spargere la farina dalla ciotola e mescolare nella ciotola.
Ognuno si riconosce da lontano per l'attrezzo e per il moto delle mani. Sono clip in più del luogo «tavola»: i dati
che il gioco legge (libera, testa, mira) portano il nome della clip in coda."""
from scena import *
from prese import Oggetto
from scene_tavola import SU, PASTA
from scene_focolare import impugna, LUNGO
import maglie_atti as A

NIENTE = (0.001, 0.001, 0.001)
MIRA = [round(float(v), 4) for v in M(0.0, 1.15, 0.30)]
DAVANTI = (0.0, 1.45, 3.0)

def dati_di(nome, libera, testa=(), mira=MIRA):
    return {"libera_" + nome: [list(x) for x in libera], "testa_" + nome: [list(x) for x in testa], "mira_" + nome: mira}

def china(sc, *chiavi):
    """(t, gradi): il busto si china sul piano, il bacino va un poco indietro"""
    for t, g in chiavi:
        sc.schiena.k(t, (g * G, 0, 0)); sc.bacino.k(t, (0, -0.0006 * g, -0.0012 * g)); sc.bacino_rot.k(t, (0, 0.4 * g * G, 0))

def a_mani(sc, *tempi_modo):
    """le due mani nel grembiule agli istanti dati"""
    for t in tempi_modo:
        for l in ("Left", "Right"): sc.mano[l].k(t, **sc.sul_grembiule(l))


# ------------------------------------------------------------------ stendere
R = A.R_MATTARELLO * K
Z0, CORSA = PASTA[2] - 0.085, 0.165
SFOGLIA_Y = SU + 0.001
PIN_Y = SFOGLIA_Y + A.ALTA_SFOGLIA * K + R
PASSATE = ((1.7, 3.2), (3.2, 4.7), (4.7, 6.2), (6.2, 7.7))        # ognuna: avanti e indietro

class Stendi(Scena):
    nome = "Stendi"; durata = 10.0; luogo = "tavola"

    def prepara(self):
        self.z = Traccia(Z0).k(1.5, Z0)
        for a, b in PASSATE: self.z.k((a + b) / 2, Z0 + CORSA).k(b, Z0)
        self.z.k(10, Z0)
        peso = Traccia(0.0).k(0.7, 0).k(1.45, 1).k(7.85, 1).k(8.6, 0).k(10, 0)
        a_mani(self, 0, 0.7, 8.7, 10)
        for lato, s in (("Left", 1.0), ("Right", -1.0)):
            self.mano[lato].k(1.4, sp=None, pos=(s * 0.095, PIN_Y + R + 0.06, Z0 - 0.02), f=(-s * 0.12, -0.3, 0.95), n=(s * 0.05, -0.95, -0.3),
                              polo=(s * 0.95, -0.25, -0.45), dita=0.2, pollice=0.15, allarga=0.3).k(7.9, pos=(s * 0.095, PIN_Y + R + 0.06, Z0 - 0.02))
            def sul_legno(t, s=s):
                z = float(self.z(t)[0]); u = (z - Z0) / CORSA          # spingendo le mani scivolano in fuori sul legno
                return dict(pos=np.array((s * (0.082 + 0.035 * u), PIN_Y + R + 0.011, z - 0.008)), f=unita((-s * 0.14, -0.12, 0.98)),
                            n=unita((s * 0.04, -0.99, -0.12)), dita=np.full(4, 0.14 + 0.1 * u), pollice=0.12, allarga=0.3,
                            polo=np.array((s * 0.95, -0.25, -0.45)))
            self.incolla(lato, peso, sul_legno)
        china(self, (0, 0), (0.7, 0), (1.5, 17))
        for a, b in PASSATE: china(self, (a + 0.75, 29), (b, 18))
        china(self, (8.0, 16), (8.8, 0), (10, 0))
        # la sfoglia si allarga a ogni passata, poi la ripiega per il giro dopo
        fo = self.forma = Traccia((0.82, 1.0, 0.82)).k(1.7, (0.82, 1.0, 0.82))
        for i, (a, b) in enumerate(PASSATE):
            fo.k((a + b) / 2, (0.95 + 0.14 * i, 0.85 - 0.08 * i, 1.08 + 0.15 * i)).k(b, (0.96 + 0.14 * i, 0.84 - 0.08 * i, 1.05 + 0.14 * i))
        fo.k(8.3, (1.38, 0.6, 1.5)).k(9.6, (0.82, 1.0, 0.82)).k(10, (0.82, 1.0, 0.82))
        sfoglia = PASTA + (0, 0.05, 0.03)
        self.guarda = Traccia(DAVANTI).k(0.5, DAVANTI).k(1.3, sfoglia).k(7.8, sfoglia).k(8.8, DAVANTI).k(10, DAVANTI)
        self.guarda_peso = Traccia(1.0); self.fiato = 1.2

    def oggetti(self, t, S):
        z = float(self.z(t)[0]); sx, sy, sz = self.forma(t)
        return {"og_mattarello": (np.array((0.0, PIN_Y, z)), qasse(X, (z - Z0) / R), (K, K, K)),
                "og_sfoglia": (np.array((0.0, SFOGLIA_Y, PASTA[2] + 0.015)), QI, (K * sx, K * sy, K * sz)),
                "og_pasta": (PASTA, QI, NIENTE)}

    def nodi(self):
        return [dict(nome="og_mattarello", padre="og_tavola", mesh="mattarello", pos=(0.0, PIN_Y, Z0), scala=NIENTE),
                dict(nome="og_sfoglia", padre="og_tavola", mesh="sfoglia", pos=(0.0, SFOGLIA_Y, PASTA[2] + 0.015), scala=NIENTE)]

    def dati(self): return dati_di(self.nome, [[0, 0.8], [8.7, 10]])


# ------------------------------------------------------------------ formare
RF = A.R_FILONE * K
FILONE_Y = SU + RF
PALLA = PASTA + (0.23, 0.0, 0.065)                    # il resto dell'impasto: in fondo a sinistra, fuori dal braccio e dalla mano
LUNGO0, LUNGO1, TOLTO = 0.10, 0.33, 0.055             # il filone: corto, steso, quanto se ne va a ogni pezzo
TAGLI = (5.0, 6.35, 7.7, 9.05)

def posto_orecchietta(i): return np.array((-0.135 + 0.062 * i, SU, PASTA[2] - 0.105))

class Forma(Scena):
    nome = "Forma"; durata = 12.0; luogo = "tavola"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]
        self.lungo = Traccia(LUNGO0).k(1.2, LUNGO0).k(4.4, LUNGO1)
        self.centro = Traccia((0, 0, 0)).k(4.5, (0, 0, 0))
        for i, t in enumerate(TAGLI):
            prima = LUNGO1 - TOLTO * i
            self.lungo.k(t - 0.05, prima).k(t + 0.2, prima - TOLTO); self.centro.k(t - 0.05, (TOLTO * i / 2, 0, 0)).k(t + 0.2, (TOLTO * (i + 1) / 2, 0, 0))
        self.lungo.k(10.6, LUNGO1 - TOLTO * 4).k(11.8, LUNGO0).k(12, LUNGO0); self.centro.k(10.6, (TOLTO * 2, 0, 0)).k(11.8, (0, 0, 0)).k(12, (0, 0, 0))
        # quanto va avanti e indietro sotto i palmi
        self.z = Traccia(0.0).k(1.2, 0)
        for i in range(8): self.z.k(1.4 + 0.4 * i, 0.038 if i % 2 == 0 else -0.038)
        self.z.k(4.6, 0).k(12, 0)

        a_mani(self, 0, 0.6, 11.3, 12)
        peso = Traccia(0.0).k(0.6, 0).k(1.2, 1).k(4.45, 1).k(4.9, 0).k(12, 0)
        for lato, m, s in (("Left", Sx, 1.0), ("Right", Dx, -1.0)):
            alto = dict(sp=None, pos=(s * 0.06, FILONE_Y + 0.07, PASTA[2] - 0.02), f=(-s * 0.2, -0.2, 0.96), n=(0.0, -0.97, -0.2),
                        polo=(s * 0.95, -0.25, -0.45), dita=0.12, pollice=0.1, allarga=0.35)
            m.k(1.15, **alto)
            def sul_filone(t, s=s):
                u = (float(self.lungo(t)[0]) - LUNGO0) / (LUNGO1 - LUNGO0); z = float(self.z(t)[0])
                return dict(pos=np.array((s * (0.05 + 0.085 * u), FILONE_Y + RF + 0.011, PASTA[2] + z - 0.012)), f=unita((-s * 0.18, -0.1, 0.98)),
                            n=unita((0.0, -0.99, -0.1)), dita=np.full(4, 0.1), pollice=0.1, allarga=0.35, polo=np.array((s * 0.95, -0.25, -0.45)))
            self.incolla(lato, peso, sul_filone)
        # la sinistra tiene fermo il capo, la destra stacca il pezzo col pollice e lo trascina verso di sé
        tiene = dict(sp=None, f=(-0.55, -0.25, 0.8), n=(-0.1, -0.95, -0.3), polo=(0.95, -0.25, -0.45), dita=0.3, pollice=0.3, allarga=0.0)
        for i, t in enumerate((4.9, 10.5)):
            x = 0.12
            Sx.k(t, **dict(tiene, pos=(x, FILONE_Y + RF + 0.016, PASTA[2] - 0.035)))
        pinza = dict(sp=None, f=(0.28, -0.62, 0.73), n=(0.45, -0.72, -0.53), polo=(-0.95, -0.2, -0.35), allarga=0.0)
        for i, t in enumerate(TAGLI):
            capo = TOLTO * (i + 1) / 2 - (LUNGO1 - TOLTO * i) / 2 + TOLTO * i / 2       # il capo destro del filone
            sopra = np.array((capo - 0.012, FILONE_Y + 0.09, PASTA[2] - 0.045))
            giu = np.array((capo - 0.012, FILONE_Y + 0.043, PASTA[2] - 0.04))
            arrivo = posto_orecchietta(i) + (-0.012, 0.05, -0.035)
            Dx.k(t - 0.35, arco=(0, 0.04, 0), pos=sopra, dita=0.55, pollice=0.25, **pinza)
            Dx.k(t, pos=giu, dita=0.68, pollice=0.3, **pinza).k(t + 0.45, "io2", pos=arrivo, dita=0.8, pollice=0.2, **pinza)
            Dx.k(t + 0.65, pos=arrivo + (0, 0.035, 0), dita=0.45, pollice=0.2, **pinza)
        china(self, (0, 0), (0.6, 0), (1.3, 22), (4.4, 26), (5.0, 24), (10.4, 24), (11.4, 0), (12, 0))
        su_filo = PASTA + (0, 0.05, -0.02)
        g = self.guarda = Traccia(DAVANTI).k(0.4, DAVANTI).k(1.1, su_filo).k(4.6, su_filo)
        for i, t in enumerate(TAGLI):
            g.k(t - 0.1, posto_orecchietta(i) + (0.0, 0.04, 0.05)).k(t + 0.6, posto_orecchietta(i) + (0.0, 0.02, 0.0))
        g.k(10.8, su_filo).k(11.5, DAVANTI).k(12, DAVANTI)
        self.guarda_peso = Traccia(1.0); self.fiato = 1.2

    def oggetti(self, t, S):
        L = float(self.lungo(t)[0]); c = self.centro(t); z = float(self.z(t)[0])
        out = {"og_filone": (np.array((c[0], FILONE_Y, PASTA[2] + z)), qasse(X, z / RF), (L * K, K, K)),
               "og_pasta": (PALLA, QI, (K * 0.62, K * 0.8, K * 0.62))}
        for i, t0 in enumerate(TAGLI):
            v = 0.001
            if t >= t0 + 0.4: v = max(0.001, min(1.0, (t - t0 - 0.4) / 0.12, (11.7 - t) / 0.6))
            out[f"og_orecchietta_{i + 1}"] = (posto_orecchietta(i), qasse(Y, 0.5 * i), (K * v, K * v, K * v))
        return out

    def nodi(self):
        return ([dict(nome="og_filone", padre="og_tavola", mesh="filone", pos=(0.0, FILONE_Y, PASTA[2]), scala=NIENTE)] +
                [dict(nome=f"og_orecchietta_{i + 1}", padre="og_tavola", mesh="orecchietta", pos=posto_orecchietta(i), scala=NIENTE) for i in range(4)])

    def dati(self): return dati_di(self.nome, [[0, 0.7], [11.2, 12]])


# ------------------------------------------------------------------ spargere e mescolare: la ciotola
RC, HC = A.R_CIOTOLA * K, A.ALTA_CIOTOLA * K
CIOTOLA0 = np.array((0.175, SU, PASTA[2] - 0.045))

def presa_ciotola(centro):
    """la sinistra contro il fianco sinistro della ciotola, le dita in avanti e in basso come la continuazione
    dell'avambraccio (con le dita rigirate verso di lei il polso stava a 100 gradi, 23/12)"""
    phi, xi, chino = 80 * G, -20 * G, -30 * G
    verso = np.array((-np.sin(phi), 0.0, np.cos(phi)))                 # dal palmo alla ciotola
    f = np.array((np.sin(xi) * np.cos(chino), np.sin(chino), np.cos(xi) * np.cos(chino)))
    return dict(pos=np.asarray(centro, float) + (0, HC * 0.6, 0) - verso * (RC + 0.008), f=f, n=unita(verso - f * np.dot(verso, f)))

class Spargi(Scena):
    nome = "Spargi"; durata = 9.0; luogo = "tavola"
    PIOVE = ((2.45, 3.2), (4.25, 5.0), (6.05, 6.8))

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]
        P = self.presa = presa_ciotola(CIOTOLA0); self.scarto = CIOTOLA0 - P["pos"]
        stretta = dict(sp=None, dita=0.55, pollice=0.4, allarga=0.1, polo=(0.95, -0.35, -0.3))
        alta = np.array((0.125, 1.02, 0.29))
        a = lambda c: dict(P, pos=np.asarray(c, float) - self.scarto, **stretta)
        a_mani(self, 0, 0.4, 8.7, 9)
        Sx.k(0.95, arco=(0.05, 0.05, 0), **dict(a(CIOTOLA0 - unita(P["n"]) * 0.05), dita=0.15)).k(1.15, **a(CIOTOLA0)).k(1.9, **a(alta))
        Sx.k(7.0, **a(alta)).k(7.8, **a(CIOTOLA0)).k(8.0, **dict(a(CIOTOLA0), dita=0.15))
        presa = dict(sp=None, f=(0.5, -0.62, 0.6), n=(0.35, -0.72, -0.6), polo=(-0.95, -0.2, -0.3), allarga=0.0)
        piove = dict(sp=None, f=(0.25, -0.35, 0.9), n=(0.2, -0.9, -0.38), polo=(-0.95, -0.2, -0.3), allarga=0.15)
        dentro = alta + (-0.075, HC + 0.045, -0.04)
        for i, (da, fino) in enumerate(self.PIOVE):
            Dx.k(da - 0.55, arco=(0, 0.05, 0), pos=dentro, dita=0.45, pollice=0.3, **presa).k(da - 0.32, pos=dentro + (0, -0.03, 0), dita=0.76, pollice=0.66, **presa)
            lato = -1.0 if i % 2 else 1.0
            passi = np.arange(da, fino + 1e-6, 0.125)
            for j, t in enumerate(passi):                # la spande con un arco largo, alta sopra la sfoglia, sfregando le dita
                u = j / (len(passi) - 1)
                Dx.k(t, "l", pos=(0.03 - 0.19 * u, PASTA[1] + 0.245 + 0.035 * np.sin(np.pi * u), PASTA[2] + lato * 0.05 * np.sin(2 * np.pi * u)),
                     dita=0.55 if j % 2 else 0.74, pollice=0.4 if j % 2 else 0.66, **piove)
        Dx.k(7.5, pos=(-0.11, 1.08, 0.28), dita=0.2, pollice=0.1, **piove)
        china(self, (0, 0), (0.45, 0), (1.1, 20), (1.9, 6), (7.0, 6), (7.8, 20), (8.4, 0), (9, 0))
        sfo = PASTA + (-0.04, 0.02, 0.0); cio = alta + (0, 0.07, 0)
        g = self.guarda = Traccia(DAVANTI).k(0.3, DAVANTI).k(1.0, CIOTOLA0)
        for da, fino in self.PIOVE: g.k(da - 0.4, cio).k(da + 0.15, sfo).k(fino, sfo)
        g.k(7.8, CIOTOLA0).k(8.6, DAVANTI).k(9, DAVANTI)
        self.guarda_peso = Traccia(1.0); self.fiato = 1.1

    def oggetti(self, t, S):
        if 1.15 <= t < 7.85:
            f, n, _ = S.assi_mano("Left"); q = qbasi(self.presa["f"], self.presa["n"], f, n)
            pos = S.palmo("Left") + qrot(q, self.scarto)
        else: pos, q = CIOTOLA0, QI
        return {"og_ciotola_farina": (pos, q, (K, K, K)), "og_sfoglia": (np.array((-0.04, SFOGLIA_Y, PASTA[2])), QI, (K * 1.25, K * 0.8, K * 1.3)),
                "og_pasta": (PASTA, QI, NIENTE)}

    def nodi(self): return [dict(nome="og_ciotola_farina", padre="og_tavola", mesh="ciotola_farina", pos=CIOTOLA0, scala=NIENTE)]

    def dati(self): return dati_di(self.nome, [[0, 0.5], [8.4, 9]])


class Ciotola(Scena):
    """mescola nella ciotola: la sinistra la tiene ferma, la destra gira il cucchiaio di legno"""
    nome = "Ciotola"; durata = 8.0; luogo = "tavola"
    C0 = np.array((0.0, SU, PASTA[2]))
    T0, PERIODO, GIRI = 1.8, 0.95, 5

    def paletta(self, a):
        p = self.C0 + (0.026 * np.cos(a), HC * 0.9, 0.026 * np.sin(a))
        asse = unita((-0.36 + 0.10 * np.cos(a), 0.88, -0.28 + 0.10 * np.sin(a)))
        return p + LUNGO * asse, asse

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]
        P = presa_ciotola(self.C0)
        stretta = dict(P, sp=None, dita=0.5, pollice=0.35, allarga=0.1, polo=(0.95, -0.35, -0.3))
        a_mani(self, 0, 0.5, 7.5, 8)
        Sx.k(1.1, arco=(0.05, 0.05, 0), **stretta).k(6.7, **stretta)
        presa, asse = self.paletta(0.6); self.MANO0 = impugna(presa, asse, (0.35, -0.1, 0.93)); self.PRESA0 = presa; self.ASSE0 = asse
        posato = self.posato()
        pugno = dict(sp=None, polo=(-0.9, -0.4, -0.3), dita=0.86, pollice=0.8, allarga=0.0)
        Dx.k(1.25, arco=(-0.05, 0.05, 0), **dict(pugno, **posato, dita=0.3)).k(1.5, **posato, **pugno)
        fine = self.T0 + self.PERIODO * self.GIRI
        n = int(round(self.PERIODO * self.GIRI / 0.095))
        for i in range(n + 1):
            a = 2 * np.pi * self.GIRI * i / n + 0.6
            presa, asse = self.paletta(a)
            Dx.k(self.T0 + (fine - self.T0) * i / n, "io" if i == 0 else "l", **impugna(presa, asse, (0.35, -0.1, 0.93)), **pugno)
        Dx.k(6.95, **posato, **pugno).k(7.08, **posato, **dict(pugno, dita=0.3))
        china(self, (0, 0), (0.5, 0), (1.4, 22), (6.8, 22), (7.6, 0), (8, 0))
        g = self.guarda = Traccia(DAVANTI).k(0.4, DAVANTI).k(1.2, self.C0).k(6.9, self.C0).k(7.6, DAVANTI).k(8, DAVANTI)
        self.guarda_peso = Traccia(1.0); self.fiato = 1.1

    def posato(self):
        """la destra sul cucchiaio posato: la paletta nella farina e il manico appoggiato all'orlo, verso la sua destra
        (ritto com'è mentre gira, da solo non poteva stare)"""
        paletta = self.C0 + (0.022, HC * 0.72, 0.0)
        asse = unita(self.C0 + (-(RC - 0.004), HC + 0.009, -0.022) - paletta)
        return impugna(paletta + LUNGO * asse, asse, (0.3, -0.45, 0.85))

    def cucchiaio(self, mano, pos=None):
        """posa del cucchiaio stretto da una mano col bersaglio (o gli assi) «mano»; pos = il suo palmo"""
        q = qbasi(self.MANO0["f"], self.MANO0["n"], mano["f"], mano["n"])
        pos = mano["pos"] if pos is None else pos
        return pos + qrot(q, self.PRESA0 - self.MANO0["pos"]), qmul(q, qbasi(Y, Z, -self.ASSE0, self.MANO0["f"]))

    def oggetti(self, t, S):
        if 1.5 <= t < 7.0:
            f, n, _ = S.assi_mano("Right")
            pos, rot = self.cucchiaio(dict(f=f, n=n), S.palmo("Right"))
        else: pos, rot = self.cucchiaio(self.posato())
        return {"og_ciotola_farina": (self.C0, QI, (K, K, K)), "og_cucchiaio": (pos, rot, (K, K, K)), "og_pasta": (PASTA, QI, NIENTE)}

    def nodi(self):
        pos, rot = self.cucchiaio(self.posato())
        return [dict(nome="og_cucchiaio", padre="og_tavola", mesh="mestolo", pos=pos, rot=rot, scala=NIENTE)]

    def dati(self): return dati_di(self.nome, [[0, 0.6], [7.4, 8]])


SCENE = [Stendi, Forma, Spargi, Ciotola]
