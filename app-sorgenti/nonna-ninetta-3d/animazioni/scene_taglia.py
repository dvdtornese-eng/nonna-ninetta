"""Il gesto del taglio (12 secondi, poi ricomincia): affetta una zucchina sul tagliere e mette le fette nella ciotola.

Sette passi di ricetta chiedono di tagliare (l'atto «cut»). Il tagliere d'ulivo sta sul tavolo alla destra della
spianatoia: la nonna non ci arriva dalla postazione della tavola, quindi il taglio ha una postazione sua, «tagliere»,
la stessa della tavola spostata di LATO verso la sua destra (mondo.js legge vicino e lato dai dati della scena; D-59).

Prende il coltello posato di piatto sul tagliere e lo gira a lama in giù; con la sinistra tiene ferma la zucchina «a
artiglio», le nocche contro la lama. Quattro tagli a spinta: la lama entra dall'alto, va avanti e giù fino al tagliere;
la fetta si stacca e cade di piatto sulle altre, la sinistra arretra di una fetta. Posa il coltello dov'era, raccoglie
le fette con la destra e le lascia cadere nella ciotola; intanto la sinistra tiene la zucchina (che si riallunga sotto
la mano: così il gesto ricomincia uguale), poi si pulisce le mani nel grembiule.

Le posizioni vengono dagli Empty TOCCO_tavola_* di interni-arredi.glb (tocchi_arredi.py): tagliere, verdure (la
zucchina ancora intera, dietro il tagliere) e ciotola. `controlla.py Taglia` misura la presa del coltello e delle fette.
"""
from scena import *
from prese import Oggetto, mano_porta
from tocchi import Luogo

VICINO, LATO = 0.16, -0.52                     # metri del mondo: li legge anche mondo.js (dati della scena)
L = Luogo("tavola", VICINO, LATO)
ASSE_T, VERDURE, CIOTOLA = L.p("tagliere"), L.p("verdure"), L.p("ciotola")
PIANO = float(ASSE_T[1])
SU = PIANO + float(M(0.02))                    # la faccia di sopra del tagliere
ZZ = float(ASSE_T[2]) + 0.02                   # la riga della zucchina sul tagliere
LUNGA = float(M(0.18))                         # la zucchina intera (dal picciolo alla faccia tagliata)
PICCIOLO = np.array([0.11, SU, ZZ])            # l'origine della zucchina: la punta del picciolo, a sinistra
R_Z = float(M(0.0215))                         # il raggio della zucchina e delle fette
TW = float(M(0.0065))                          # quanto è spessa una fetta
SP_FETTA = 0.0065 / 0.0045                     # la maglia della fetta è spessa 4,5 mm: la scala la porta a 6,5
N_FETTE = 4
T_TAGLI = [2.45 + 1.05 * k for k in range(N_FETTE)]
T_DURATA = 12.0
T_CRESCE = (7.45, 9.35)                        # la zucchina torna lunga sotto la mano sinistra
T_PRESA_F, T_LASCIA_F = 7.8, 8.6               # la destra tiene le fette
SU_ = np.array([0.0, 1.0, 0.0])


def fine(k):
    """dov'è la faccia tagliata della zucchina dopo k fette (x)"""
    return float(PICCIOLO[0] - LUNGA + k * TW)


def liscio(u):
    u = min(1.0, max(0.0, u)); return u * u * (3 - 2 * u)


def lunghezza(t):
    """quante fette mancano alla zucchina all'istante t (frazionario mentre si riallunga)"""
    k = sum(1 for tk in T_TAGLI if t >= tk + 0.1)
    if t >= T_CRESCE[0]:
        k = N_FETTE * (1 - liscio((t - T_CRESCE[0]) / (T_CRESCE[1] - T_CRESCE[0])))
    return k


# ---- il coltello: posato di piatto, la punta in avanti, il filo verso destra e appoggiato (la lama inclinata di 19°
# sul manico); in mano: la punta in avanti, il dorso in alto, inclinato di «p» gradi con la punta in giù
A_POSA = 19 * G
G_POSA = np.array([-0.14, SU + float(M(0.0095)), 0.27])
Q_POSA = qbasi(np.array([0.0, 0, -1]), np.array([0.0, 1, 0]), np.array([0.0, 0, 1]), np.array([np.cos(A_POSA), np.sin(A_POSA), 0.0]))
def q_taglio(p):
    p = p * G
    return qbasi(np.array([0.0, 0, -1]), np.array([0.0, 1, 0]), np.array([0.0, -np.sin(p), np.cos(p)]), np.array([0.0, np.cos(p), np.sin(p)]))


class Fetta(Oggetto):
    """una fetta: nascosta finché la lama non la stacca, poi in piedi, poi cade di piatto sulle altre; dalla mano
    cade nella ciotola e sparisce sotto l'orlo"""
    def __init__(self, k):
        self.k = k; xe = fine(k)
        self.t_appare = T_TAGLI[k] + 0.1; self.t_cade = (T_TAGLI[k] + 0.46, T_TAGLI[k] + 0.74)
        self.perno = np.array([xe, SU, ZZ + 0.003 * ((k * 7) % 3 - 1)])
        self.alza = k * TW * 0.92                              # cade sopra le fette di prima
        sc = np.array([K, K * SP_FETTA, K])
        super().__init__(f"og_fetta_{k + 1}", *self.posa_caduta(0.0), scala=sc)
        tr = Traccia(np.zeros(3)).k(self.t_appare - 0.01, np.zeros(3), "l").k(self.t_appare, sc, "l")
        self.scala = tr; self._sc = sc

    def posa_caduta(self, u):
        """u = 0 in piedi contro la zucchina (l'asse lungo +X), u = 1 distesa: gira intorno allo spigolo di sotto"""
        d = 0.5 * np.pi * liscio(u); r = float(M(0.0215))
        p = self.perno + np.array([-r * np.sin(d), r * np.cos(d) + self.alza * liscio(u), 0.0])
        return p, qasse(np.array([0.0, 0, 1]), d - 0.5 * np.pi)

    def dove(self, t):
        if self.prese and t >= self.prese[-1][2]:              # lasciata sopra la ciotola: cade dentro
            p1, q1 = self.fermo[-1][1], self.fermo[-1][2]
            u = min(1.0, (t - self.prese[-1][2]) / 0.24)
            giu = max(0.0, p1[1] - (PIANO + float(M(0.03))))
            return p1 - np.array([0.0, giu * u * u, 0.0]), q1
        if self.prese and t >= self.prese[-1][1]:
            return super().dove(t)
        return self.posa_caduta((t - self.t_cade[0]) / (self.t_cade[1] - self.t_cade[0]))

    def scala_a(self, t):
        if self.prese and t >= self.prese[-1][2] + 0.17:      # sotto l'orlo della ciotola: sparisce
            return self._sc * max(0.0, 1 - (t - self.prese[-1][2] - 0.17) / 0.08)
        return self.scala(t)

    def __call__(self, t, S):
        p, q, _ = super().__call__(t, S)
        return p, q, self.scala_a(t)


class Taglia(Scena):
    nome = "Taglia"; durata = T_DURATA; luogo = "tagliere"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        polo_s = (0.9, -0.5, -0.3); polo_d = (-0.9, -0.45, -0.35)
        aperta = dict(sp=None, dita=0.2, pollice=0.15, allarga=0.15)
        stretta = dict(sp=None, dita=0.7, pollice=0.6, allarga=0.0)

        # ---- gli oggetti
        self.col = Oggetto("og_coltello_cucina", G_POSA, Q_POSA)
        self.fette = [Fetta(k) for k in range(N_FETTE)]

        # ---- la destra: il manico preso dall'alto (il palmo sopra, le dita lungo il manico), poi girato a lama in giù
        T_, S_ = np.array([0.0, 0, 1]), np.array([np.cos(A_POSA), np.sin(A_POSA), 0.0]); giu_ = np.cross(S_, T_)
        PRESA = dict(pos=G_POSA - giu_ * M(0.024) - T_ * 0.012, f=unita(T_ + 0.2 * giu_), n=giu_)
        mano = lambda g, p: mano_porta(PRESA, G_POSA, Q_POSA, g, q_taglio(p))
        def coltello(t, g, p, modo=None, **kw):
            if modo: Dx.k(t, modo, **mano(g, p), polo=polo_d, **stretta, **kw)
            else: Dx.k(t, **mano(g, p), polo=polo_d, **stretta, **kw)
        sopra = dict(PRESA, pos=PRESA["pos"] - giu_ * 0.035)
        Dx.k(0, **gr("Right")).k(0.65, **gr("Right"))
        Dx.k(1.35, arco=(-0.05, 0.06, 0.0), **sopra, polo=polo_d, **aperta)
        Dx.k(1.52, **PRESA, polo=polo_d, **aperta).k(1.64, **PRESA, polo=polo_d, **stretta)
        T_K0, T_K1 = 1.68, 7.08
        self.col.prendi("Right", T_K0, T_K1, PRESA)
        Dx.k(1.74, **PRESA, polo=polo_d, **stretta)
        coltello(2.0, np.array([fine(0) + TW, SU + 0.10, 0.22]), 30)
        for k, tk in enumerate(T_TAGLI):
            x = fine(k) + TW                                                 # la lama: una fetta dentro la zucchina
            coltello(tk, np.array([x, SU + 0.13, 0.21]), 18)                  # alta, indietro, la punta in giù
            coltello(tk + 0.42, np.array([x, SU + 0.036, 0.268]), 4, "io2")   # avanti e giù fino al tagliere
            coltello(tk + 0.5, np.array([x, SU + 0.036, 0.27]), 4)
            coltello(tk + 0.78, np.array([x + 0.004, SU + 0.10, 0.222]), 14)   # si rialza e torna indietro
        # lo posa dov'era: di nuovo di piatto, il filo verso destra
        Dx.k(6.8, arco=(0, 0.03, 0), **dict(PRESA, pos=PRESA["pos"] + SU_ * 0.045), polo=polo_d, **stretta)
        Dx.k(7.0, **PRESA, polo=polo_d, **stretta).k(7.12, **PRESA, polo=polo_d, **stretta)
        Dx.k(7.24, **PRESA, polo=polo_d, **aperta).k(7.42, **sopra, polo=polo_d, **aperta)
        # le fette: la mano sopra il mucchietto, le dita lo chiudono da davanti e dai lati
        cen = np.mean([f.posa_caduta(1.0)[0] for f in self.fette], axis=0) + (0, TW, 0)
        fF, nF = unita((0.15, -0.62, 0.77)), unita((0.08, -0.78, -0.62))
        PF = dict(pos=cen + (0.0, 0.036, -0.022), f=fF, n=nF)
        pizzica = dict(sp=None, dita=0.62, pollice=0.55, allarga=0.0)
        Dx.k(7.6, arco=(0, 0.03, 0), **dict(PF, pos=PF["pos"] + SU_ * 0.04), polo=polo_d, **aperta)
        Dx.k(7.72, **PF, polo=polo_d, **aperta).k(7.8, **PF, polo=polo_d, **pizzica)
        sopra_c = dict(PF, pos=np.array([CIOTOLA[0] + 0.012, CIOTOLA[1] + M(0.062) + 0.1, CIOTOLA[2] - 0.02]))
        for f in self.fette:
            p0, q0 = f.dove(T_PRESA_F)
            g = qbasi(PF["f"], PF["n"], sopra_c["f"], sopra_c["n"])
            f.prendi("Right", T_PRESA_F, T_LASCIA_F, PF, (sopra_c["pos"] + qrot(g, p0 - PF["pos"]), qmul(g, q0)))
        Dx.k(7.86, **PF, polo=polo_d, **pizzica)
        Dx.k(8.45, arco=(-0.02, 0.05, 0), **sopra_c, polo=polo_d, **pizzica).k(8.6, **sopra_c, polo=polo_d, **pizzica)
        Dx.k(8.72, **dict(sopra_c, pos=sopra_c["pos"] + SU_ * 0.01), polo=polo_d, **aperta)
        Dx.k(8.95, **dict(sopra_c, pos=sopra_c["pos"] + SU_ * 0.03), polo=polo_d, dita=0.3, pollice=0.25, allarga=0.1, sp=None)
        Dx.k(9.6, arco=(-0.03, 0.04, 0), **gr("Right"))

        # ---- la sinistra: l'artiglio sulla zucchina, le punte delle dita piegate, le nocche verso la lama
        def artiglio(xe, dita=0.52):
            return dict(sp=None, pos=np.array([xe + 0.043, SU + 0.088, ZZ - 0.035]), f=unita((-0.22, -0.48, 0.85)),
                        n=unita((-0.12, -0.86, -0.48)), polo=polo_s, dita=dita, pollice=0.35, allarga=0.05)
        def copre(xe):
            return dict(sp=None, pos=np.array([xe + 0.03, SU + 0.074, ZZ - 0.03]), f=unita((-0.45, -0.45, 0.77)),
                        n=unita((-0.3, -0.85, -0.42)), polo=polo_s, dita=0.36, pollice=0.3, allarga=0.05)
        Sx.k(0, **gr("Left")).k(0.75, **gr("Left"))
        Sx.k(1.55, arco=(0.04, 0.06, 0.02), **artiglio(fine(0), 0.3)).k(1.85, **artiglio(fine(0)))
        for k, tk in enumerate(T_TAGLI):
            Sx.k(tk + 0.78, **artiglio(fine(k + 1) - TW))               # ferma mentre taglia
            Sx.k(tk + 1.0, **artiglio(fine(k + 1)))                      # arretra di una fetta
        Sx.k(7.2, **artiglio(fine(N_FETTE)))
        Sx.k(T_CRESCE[0], **copre(fine(N_FETTE)))
        for i in range(1, 6):                                            # la mano segue la faccia della zucchina
            t = T_CRESCE[0] + (T_CRESCE[1] - T_CRESCE[0]) * i / 5
            Sx.k(t, "l", **copre(fine(lunghezza(t))))
        Sx.k(9.75, arco=(0.04, 0.05, 0), **gr("Left"))

        # ---- le due mani si puliscono nel grembiule, poi a riposo
        def strofina(lato, dx, dy=0.0):
            g = gr(lato); return dict(g, pos=np.asarray(g["pos"], float) + (dx, dy, 0.0))
        for i, t in enumerate((10.15, 10.45, 10.75, 11.05)):
            s = 1 if i % 2 == 0 else -1
            Dx.k(t, **strofina("Right", -0.03 * s, -0.04)); Sx.k(t, **strofina("Left", 0.03 * s, -0.025))
        Dx.k(11.5, **gr("Right")).k(T_DURATA, **gr("Right"))
        Sx.k(11.5, **gr("Left")).k(T_DURATA, **gr("Left"))
        self.T = dict(T_K0=T_K0, T_K1=T_K1)

        # ---- il corpo: china sul tagliere, il busto un poco verso destra (gira < 0) per il coltello e la ciotola
        def posa(t, china, gira=0.0, lato=0.0, giu=0.0, avanti=0.0, dx=0.0, anca=0.0, imb=0.0):
            self.schiena.k(t, (china * G, lato * G, gira * G)); self.bacino.k(t, (dx, -giu, avanti)); self.bacino_rot.k(t, (imb * G, anca * G, 0))
        posa(0, 0); posa(0.6, 0)
        posa(1.5, 13, gira=-7, anca=6, giu=0.01, avanti=-0.01); posa(1.9, 13, gira=-5, anca=6, giu=0.01, avanti=-0.01)
        for tk in T_TAGLI:
            posa(tk, 14, gira=-3, anca=6, giu=0.012, avanti=-0.012); posa(tk + 0.45, 16, gira=-3, anca=7, giu=0.014, avanti=-0.012)
        posa(T_TAGLI[-1] + 0.9, 14, gira=-4, anca=6, giu=0.012, avanti=-0.012)
        posa(6.7, 13, gira=-7, anca=6, giu=0.01, avanti=-0.01); posa(7.2, 13, gira=-7, anca=6, giu=0.01, avanti=-0.01)
        posa(7.8, 16, gira=-9, anca=8, giu=0.014, avanti=-0.014)
        posa(8.55, 15, gira=-14, anca=7, giu=0.012, avanti=-0.012, dx=-0.008)
        posa(9.3, 10, gira=-6, anca=4); posa(10.1, 5, anca=2); posa(11.0, 5, anca=2); posa(11.6, 0); posa(T_DURATA, 0)

        # ---- lo sguardo: il coltello, la lama nella zucchina, il coltello posato, le fette, la ciotola, la zucchina
        davanti = (0.0, 1.45, 3.0); taglio = np.array([fine(1), SU + 0.03, ZZ])
        g = self.guarda = Traccia(davanti).k(0.5, davanti).k(1.15, G_POSA + T_ * 0.08).k(2.0, taglio)
        for k, tk in enumerate(T_TAGLI): g.k(tk + 0.5, np.array([fine(k + 1), SU + 0.03, ZZ]))
        g.k(6.4, np.array([fine(N_FETTE), SU + 0.03, ZZ])).k(6.8, G_POSA + T_ * 0.1).k(7.4, cen).k(7.9, cen)
        g.k(8.4, CIOTOLA + (0, 0.05, 0)).k(8.9, CIOTOLA + (0, 0.05, 0)).k(9.4, np.array([fine(0), SU, ZZ]))
        g.k(10.2, (0.0, 0.9, 0.5)).k(11.0, (0.0, 0.9, 0.5)).k(11.8, davanti).k(T_DURATA, davanti)
        self.guarda_peso = Traccia(1.0)
        self.fiato = 1.0

    def oggetti(self, t, S):
        out = {self.col.nodo: self.col(t, S)}
        for f in self.fette: out[f.nodo] = f(t, S)
        sx = (LUNGA - lunghezza(t) * TW) / LUNGA
        out["og_zucchina"] = (PICCIOLO, QI, np.array([K * sx, K, K]))
        return out

    def contatti(self):
        return self.col.contatti() + [c for f in self.fette[:1] for c in f.contatti()]

    def nodi(self):
        g = "og_tagliere"; k3 = (K, K, K)
        return [dict(nome=g),
                dict(nome="og_asse_taglio", padre=g, mesh="tagliere", pos=ASSE_T, scala=k3),
                dict(nome="og_coltello_cucina", padre=g, mesh="coltello_cucina", pos=G_POSA, rot=Q_POSA, scala=k3),
                dict(nome="og_zucchina", padre=g, mesh="zucchina", pos=PICCIOLO, scala=k3),
                dict(nome="og_zucchina_b", padre=g, mesh="zucchina", pos=VERDURE + (M(0.09), 0, 0), rot=qasse(Y, 8 * G), scala=k3),
                dict(nome="og_ciotola", padre=g, mesh="ciotola", pos=CIOTOLA, scala=k3)] + \
               [dict(nome=f"og_fetta_{k + 1}", padre=g, mesh="fetta", pos=PICCIOLO, scala=(0, 0, 0)) for k in range(N_FETTE)]

    def dati(self):
        # libera: mani libere (saluto intero); testa: con il coltello in mano niente sguardo a chi gioca
        return dict(vicino=VICINO, lato=LATO, libera=[[0, 0.7], [11.5, T_DURATA]], testa=[[1.0, 9.6]],
                    mira=[round(float(v), 4) for v in M(-0.04, 1.12, 0.30)])


SCENE = [Taglia]
