"""Il gesto del pozzo, da capo a capo (20 secondi, poi ricomincia):

  slega la corda dal gancio · cala il secchio lasciando scorrere la corda · con uno strattone lo fa affondare ·
  lo tira su in quattro bracciate, una mano sopra l'altra · si sporge, lo prende per l'orlo e lo posa sulla cimasa ·
  lo inclina e versa l'acqua nella conca · lo rimanda nella canna · rilega la corda al gancio.

Gli oggetti (secchio, manico, acqua, conca, getto, gancio, corda avanzata) stanno fermi nel mondo, intorno al pozzo:
la clip li muove insieme alle ossa. La corda non è una maglia: il gioco la tende a ogni fotogramma fra il manico del
secchio, la carrucola, i tre punti «og_corda_*» che questa scena muove (dove la tengono le mani) e il gancio.

Misure del pozzo: ../misure_pozzo.py. La nonna sta a DIST dal centro e lo guarda (mondo.js: FUORI_ST.pozzo).
"""
import os, sys
from scena import *
sys.path.insert(0, os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")))
import misure_pozzo as P

DIST = 0.70                                   # metri del mondo dal centro del pozzo
AZ = DIST / SCALA                             # dov'è l'asse del pozzo davanti alla nonna (spazio del modello)
def quota(z): return (z - P.ZB) / SCALA       # una quota del pozzo → altezza sopra i piedi della nonna
def intorno(gradi, raggio, y):
    """un punto intorno al pozzo: l'angolo parte dal lato della nonna e cresce verso la sua sinistra; raggio in metri del mondo"""
    a = gradi * G; r = raggio / SCALA
    return np.array([r * np.sin(a), y, AZ - r * np.cos(a)])

RUOTA = np.array([0.0, quota(P.ZR), AZ])                       # centro della carrucola
RHO = (P.R_GOLA + P.R_CORDA) / SCALA                           # la corda gira a questa distanza dall'asse
Y_ORLO = quota(P.ZC + 0.006)                                   # il piano della cimasa
Y_ACQUA = quota(P.ZW)
T_TIRA = RUOTA + np.array([RHO, 0, 0])                         # da dove la corda scende verso le mani (alla sua sinistra)
T_SECCHIO = RUOTA + np.array([-RHO, 0, 0])                     # da dove scende verso il secchio (alla sua destra)
H0 = np.array([0.05, 0.98, 0.27])                              # la presa bassa: davanti alla pancia, sopra la cimasa
R_ = unita(T_TIRA - H0)                                        # la corda dalle mani alla carrucola
SU = 0.436                                                     # una bracciata: quanta corda passa (e quanto sale il secchio)
def PL(s): return H0 + R_ * s                                  # un punto della corda, s metri sopra la presa bassa
# la corsa delle mani è più corta della corda che passa (il secchio sale di SU): con la stessa le mani le arrivavano
# in faccia a ogni bracciata (23/12); ora si fermano al petto
MANI = 0.30

# il gancio sulla cimasa alla sua sinistra, la corda avanzata a terra lì sotto
A_GANCIO = 32
GANCIO = intorno(A_GANCIO, 0.475, Y_ORLO - 0.004)
FUORI = np.array([np.sin(A_GANCIO * G), 0, -np.cos(A_GANCIO * G)])   # dal centro del pozzo verso il gancio
HP = GANCIO + FUORI * 0.022 + np.array([0, 0.045, 0])          # dove la corda gira intorno al gancio
SPIGOLO = intorno(A_GANCIO, 0.556, Y_ORLO - 0.03)              # dove scavalca lo spigolo della cimasa
MATASSA = intorno(A_GANCIO + 7, 0.74, 0.0)
ROT_MATASSA = qasse(Y, (180 - A_GANCIO - 7) * G)               # il capo della matassa guarda il pozzo
CAPO = MATASSA + K * qrot(ROT_MATASSA, np.array([0.105, 0.057, 0]))
GH = HP + unita(T_TIRA - HP) * 0.08                            # dove la mano prende la corda legata, appena sopra il gancio

# il secchio: dove pende, dove si posa, da che parte versa
A_VERSA = -36                                                  # alla sua destra
VERSA = np.array([np.sin(A_VERSA * G), 0, -np.cos(A_VERSA * G)])
POSA = intorno(A_VERSA, 0.5 * (P.RI + 0.02 + P.R_PIANO), Y_ORLO)
IMB = qasse(Y, np.arctan2(VERSA[0], VERSA[2]))                 # il secchio girato: il suo +Z è il verso in cui versa
PERNO = np.array([0, 0, P.S_FONDO])                            # lo spigolo del fondo su cui fa perno quando versa
BECCO = np.array([0, P.S_ALTO, P.S_BORDO - 0.002])             # il punto dell'orlo da cui esce l'acqua
A_PRESA = 50 * G                                               # dove la destra prende l'orlo (verso di lei)
PRESA = np.array([-np.sin(A_PRESA) * P.S_BORDO, P.S_ALTO + 0.012, np.cos(A_PRESA) * P.S_BORDO])
Y_SU = Y_ORLO + 0.06                                           # il fondo del secchio a fine tirata: sei centimetri sopra la cimasa
Y_GIU = Y_SU - 4 * SU                                          # il fondo quando è affondato
Y_FERMO = 0.72                                                 # a riposo pende nella bocca del pozzo, legato al gancio
CONCA = intorno(A_VERSA, 0.527 + 0.232, 0.0)                   # sotto il becco del secchio inclinato
LIV = 0.118                                                    # l'acqua nella conca (metri sopra il suo fondo)
LAVORO = (0.015, 0.01)                                         # la posa di lavoro del bacino: giù 1,5 cm (ginocchia appena piegate), avanti 1

class Pozzo(Scena):
    nome = "Pozzo"; durata = 20.0; luogo = "pozzo"
    sguardo_vmax = 40.0                          # gradi al secondo: lo sguardo si sposta piano (gesti._sguardo_molla)

    # ---- come una mano stringe la corda: il pugno intorno, il pollice verso la carrucola
    def corda(self, lato, punto, dita=0.9):
        s = 1.0 if lato == "Left" else -1.0
        r = unita(T_TIRA - punto)
        return dict(sp=None, pos=np.asarray(punto) + np.array([s * 0.013, 0, 0]), f=np.cross(X, r), n=(-s, 0, 0), dita=dita,
                    pollice=min(dita, 0.8), polo=None, allarga=0.0)

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]
        c = self.corda
        # ---------------- quando: i tempi delle quattro bracciate (comincia la destra)
        self.tirate = [("Right", 6.30), ("Left", 7.45), ("Right", 8.60), ("Left", 9.75)]; dt = 0.95
        # ---------------- la sinistra: è la mano della corda
        Sx.k(0, **self.sul_grembiule("Left")).k(0.6, **self.sul_grembiule("Left"))
        Sx.k(1.45, arco=(0.05, 0.07, 0.03), **c("Left", GH, 0.9)).k(1.55, **c("Left", GH))
        Sx.k(1.68, **c("Left", GH + (0.025, 0.035, -0.03))).k(1.8, **c("Left", GH + (-0.005, 0.06, -0.05))).k(1.92, **c("Left", GH + (-0.04, 0.05, -0.03)))
        Sx.k(2.45, **c("Left", PL(0.04)))
        for i, t in enumerate(np.arange(2.75, 4.7, 0.5)):                     # lascia scorrere: le mani accompagnano
            Sx.k(t, **c("Left", PL(0.04 + (0.035 if i % 2 else -0.02)), 0.72))
        Sx.k(4.8, **c("Left", PL(0.04), 0.85)).k(6.0, **c("Left", PL(0.04))).k(6.25, **c("Left", PL(0.0)))
        # ---------------- la destra: aiuta con la corda, poi è la mano del secchio
        Dx.k(0, **self.sul_grembiule("Right")).k(1.3, **self.sul_grembiule("Right"))
        Dx.k(2.3, arco=(-0.05, 0.03, 0.06), **c("Right", PL(0.24), 0.35)).k(2.5, **c("Right", PL(0.24)))
        for i, t in enumerate(np.arange(2.75, 4.7, 0.5)):
            Dx.k(t, **c("Right", PL(0.24 + (-0.02 if i % 2 else 0.035)), 0.72))
        Dx.k(4.78, **c("Right", PL(0.24), 0.9))
        Dx.k(4.98, "o", **c("Right", PL(0.21) + (-0.10, 0.02, -0.02))).k(5.25, **c("Right", PL(0.26) + (0.02, 0, 0))).k(5.6, **c("Right", PL(0.24)))
        Dx.k(6.0, **c("Right", PL(0.24), 0.6)).k(6.25, **c("Right", PL(MANI)))
        self.presa = {"Left": Traccia(0.0).k(1.35, 0).k(1.5, 1), "Right": Traccia(0.0).k(2.35, 0).k(2.5, 1)}
        for i, (lato, t0) in enumerate(self.tirate):
            tira, altra = self.mano[lato], self.mano["Left" if lato == "Right" else "Right"]
            nl = "Left" if lato == "Right" else "Right"; s2 = 1.0 if nl == "Left" else -1.0
            tira.k(t0, **c(lato, PL(MANI))).k(t0 + dt, **c(lato, PL(0.0)))
            self.presa[nl].k(t0, 1).k(t0 + 0.1, 0)
            if i < 3:                                                          # l'altra lascia, risale aperta, stringe in alto
                altra.k(t0, **c(nl, PL(0.0))).k(t0 + 0.14, **c(nl, PL(0.03) + (s2 * 0.03, 0, -0.03), 0.4))
                altra.k(t0 + dt - 0.12, arco=(s2 * 0.07, 0, -0.07), **c(nl, PL(MANI) + (s2 * 0.012, 0.01, -0.012), 0.35)).k(t0 + dt + 0.03, **c(nl, PL(MANI)))
                self.presa[nl].k(t0 + dt - 0.06, 0).k(t0 + dt + 0.04, 1)
        # dopo l'ultima bracciata la sinistra tiene la corda (e la molla quanto serve: vedi molla()), la destra va al secchio
        Sx.k(17.25, **c("Left", PL(0.0))).k(17.95, **c("Left", GH + (0, 0.03, 0), 0.78))
        Sx.k(18.08, **c("Left", GH + (0.03, 0.0, 0.03), 0.9)).k(18.2, **c("Left", GH + (0.0, -0.035, -0.03), 0.9))
        Sx.k(18.32, **c("Left", GH + (-0.03, -0.01, 0.02), 0.9)).k(18.45, **c("Left", GH, 0.9)).k(18.62, **c("Left", GH + (0.01, 0.03, -0.03), 0.35))
        Sx.k(19.45, arco=(0.04, 0.05, 0.02), **self.sul_grembiule("Left")).k(20, **self.sul_grembiule("Left"))
        self.presa["Left"].k(18.48, 1).k(18.62, 0).k(20, 0)
        apre = dict(sp=None, f=(-0.25, -0.15, 0.95), n=(0, -1, 0.1), dita=0.25, pollice=0.1, allarga=0.3, polo=None)
        Dx.k(9.89, **c("Right", PL(0.03) + (-0.03, 0, -0.03), 0.4)).k(10.55, arco=(-0.05, 0.05, 0), pos=(-0.09, 1.27, 0.50), **apre)
        Dx.k(17.1, pos=(-0.09, 1.27, 0.50), **apre).k(17.5, pos=(-0.13, 1.22, 0.44), **apre)
        Dx.k(18.45, arco=(-0.04, 0.03, 0.03), **self.sul_grembiule("Right")).k(18.95, **dict(self.sul_grembiule("Right"), pos=(-0.035, 0.90, 0.175)))
        Dx.k(19.4, **self.sul_grembiule("Right")).k(20, **self.sul_grembiule("Right"))
        self.presa["Right"].k(20, 0)
        # ---------------- la corda è legata al gancio (1) o in mano (0)
        self.legata = Traccia(1.0).k(1.62, 1).k(1.9, 0).k(18.1, 0).k(18.4, 1)
        # ---------------- il secchio
        self.sy = Traccia(Y_FERMO).k(2.0, Y_FERMO).k(2.5, Y_FERMO - 0.02).k(2.62, Y_FERMO - 0.02).k(4.7, Y_ACQUA - 0.09).k(5.1, Y_ACQUA - 0.08).k(5.7, Y_GIU, "o").k(6.3, Y_GIU)
        for i, (lato, t0) in enumerate(self.tirate): self.sy.k(t0, Y_GIU + SU * i).k(t0 + dt, Y_GIU + SU * (i + 1))
        self.sy.k(16.3, Y_SU).k(17.25, Y_SU - 0.02).k(18.0, Y_FERMO).k(20, Y_FERMO)
        self.sulla_cimasa = Traccia(0.0).k(11.1, 0).k(12.1, 1).k(16.3, 1).k(17.25, 0, "i")      # 0 pende sotto la carrucola, 1 posato
        self.affonda = Traccia(0.0).k(4.86, 0).k(5.12, 58 * G, "o").k(5.75, 0)                  # si corica sull'acqua e si riempie
        self.versa = Traccia(0.0).k(12.5, 0).k(13.5, 80 * G).k(15.0, 88 * G).k(15.3, 86 * G).k(16.2, 0)
        self.pieno = Traccia(0.0).k(5.3, 0).k(5.7, 1).k(12.55, 1).k(12.72, 0)                   # l'acqua che si vede nel secchio
        self.getto = Traccia(0.0).k(12.92, 0).k(13.15, 1).k(14.6, 1).k(15.2, 0.45).k(15.42, 0)
        self.liv = Traccia(0.0).k(13.1, 0.0, "l").k(15.4, 0.022).k(20, 0.016, "l")              # la conca si riempie (e cala piano: ricomincia)
        self.liv.ch[0] = (0.0, np.array([0.016]), "io")
        # ---------------- le mani che seguono il secchio e la corda
        self.incolla("Right", Traccia(0.0).k(10.5, 0).k(10.95, 1).k(16.85, 1).k(17.15, 0), self.mano_sul_secchio)
        self.incolla("Left", Traccia(0.0).k(10.7, 0).k(10.8, 1).k(17.2, 1).k(17.45, 0), lambda t: dict(pos=self.corda("Left", PL(self.molla(t)))["pos"]))
        # ---------------- il corpo
        # Sta ferma (Davide, 12/12: «non va bene che saltella all'indietro, deve semplicemente rimanere ferma»): il
        # bacino prende una volta la posa di lavoro e non si muove più in orizzontale; a ogni bracciata prima scendeva
        # di 4 cm, tornava avanti di 2 e il busto oscillava di 7 gradi (40 cm di strada in 20 secondi). Ora le braccia
        # tirano e il busto segue appena, con una torsione di pochi gradi verso la mano che sale. Si china davvero
        # solo due volte, piano: per prendere il secchio sotto la carrucola e per rimandarlo giù.
        def posa(t, china, gira, lato=0.0, anca=0.0, giu=LAVORO[0], avanti=LAVORO[1]):
            self.schiena.k(t, (china * G, lato * G, gira * G)); self.bacino.k(t, (0.0, -giu, avanti)); self.bacino_rot.k(t, (0, anca * G, 0))
        posa(0, 0, 0, giu=0, avanti=0); posa(0.6, 0, 0, giu=0, avanti=0)
        posa(1.5, 12, 14, 4, 4); posa(1.95, 11, 10, 2, 3); posa(2.6, 10, 0, 0, 3)
        posa(3.4, 13, 0, 0, 5); posa(4.7, 15, -3, 0, 5); posa(5.1, 15, -6, 0, 5); posa(5.9, 13, 0, 0, 5)
        for i, (lato, t0) in enumerate(self.tirate):
            s = -1.0 if lato == "Right" else 1.0                               # la spalla della mano che sale va un filo avanti
            posa(t0 + 0.1, 13, -s * 4, 0, 5); posa(t0 + dt - 0.1, 13, s * 3, 0, 5)
        posa(9.95, 14, 0, 0, 5)
        posa(10.95, 16, -6, 0, 7, giu=0.03); posa(11.2, 16, -6, 0, 7, giu=0.03)
        posa(12.1, 14, -22, -3, 6); posa(12.5, 13, -26, -4, 5); posa(13.5, 14, -30, -7, 5)
        posa(15.0, 14, -30, -7, 5); posa(16.2, 13, -24, -4, 5); posa(16.95, 16, -10, 0, 7, giu=0.025)
        posa(17.55, 14, 0, 0, 5); posa(18.05, 12, 14, 4, 4); posa(18.5, 12, 14, 4, 4)
        posa(19.45, 0, 0, giu=0, avanti=0); posa(20, 0, 0, giu=0, avanti=0)
        # ---------------- dove guarda: quattro volte in tutto, e piano (gesti._sguardo_molla: al più 40 gradi al secondo)
        # davanti → la corda sul gancio e poi giù nel pozzo, col secchio che scende e risale → la conca mentre versa →
        # di nuovo il pozzo e il gancio → davanti. Prima guardava 14 cose e girava la testa fino a 380 gradi al secondo.
        davanti = (0.0, 1.42, 3.0); bocca = (-0.05, 0.45, AZ); fondo = (-0.05, -0.4, AZ)
        secchio_su = lambda y: (-RHO, min(y + 0.15, 0.6), AZ)
        corda = (np.asarray(HP) + np.asarray(bocca)) / 2                 # fra il gancio e la bocca: la corda che scende
        legare = (T_SECCHIO * (1, 0, 1) + (0, 0.95, 0) + np.asarray(HP)) / 2   # fra la carrucola e il gancio: rimanda e lega
        g = Traccia(davanti).k(0.6, davanti).k(1.6, corda).k(2.3, corda).k(3.2, bocca).k(4.7, fondo).k(6.0, fondo)
        for i, (lato, t0) in enumerate(self.tirate): g.k(t0 + dt * 0.5, secchio_su(Y_GIU + SU * (i + 0.5)))
        g.k(10.95, T_SECCHIO * (1, 0, 1) + (0, 1.15, 0)).k(12.0, POSA + (0, 0.2, 0)).k(12.9, CONCA + (0, 0.15, 0)).k(15.4, CONCA + (0, 0.15, 0))
        g.k(16.6, legare).k(18.4, legare).k(19.7, davanti).k(20, davanti)
        self.guarda = g
        self.guarda_peso = Traccia(1.0)
        self.testa.k(0, (0, 0, 0)).k(20, (0, 0, 0))          # niente scossa di testa a fine gesto: era la «frusta»

    # ------------------------------------------------------------------ il secchio a un istante
    def secchio(self, t):
        """rende: fondo (posizione del nodo), rotazione, manico (rotazione locale), attacco della corda, becco"""
        q = float(self.sulla_cimasa(t)[0]); y = float(self.sy(t)[0])
        pende = np.array([-RHO, y, AZ])
        if t > 17.25:                                                          # lasciato andare, dondola e si ferma
            u = t - 17.25; pende = pende + unita((T_SECCHIO - POSA) * (1, 0, 1)) * 0.045 * np.exp(-u / 0.75) * np.sin(2 * np.pi * u / 1.45)
        elif 2.6 < t < 10.8:                                                   # mentre scende e sale ondeggia appena
            pende = pende + np.array([0.008 * np.sin(2 * np.pi * t / 1.7), 0, 0.012 * np.sin(2 * np.pi * t / 2.3 + 1)])
        base = pende + (POSA - pende) * q + np.array([0, 0.035 * np.sin(np.pi * q), 0])
        a = float(self.affonda(t)[0]); v = float(self.versa(t)[0])
        rot = qmul(IMB, qasse(X, a + v)); perno = PERNO if v > 0 else np.array([0, 0.11, 0])
        pos = base + K * (qrot(IMB, perno) - qrot(rot, perno))
        if a > 0: pos = pos + np.array([0, 0, 0.0])
        orecchie = pos + K * qrot(rot, np.array([0, P.S_MANICO, 0]))
        d = qrot(qinv(rot), T_SECCHIO - orecchie)                              # il manico punta alla carrucola (lo tiene la corda)
        manico = qasse(X, np.arctan2(d[2], d[1]))
        attacco = orecchie + K * qrot(qmul(rot, manico), np.array([0, P.S_ARCO, 0]))
        return dict(pos=pos, rot=rot, manico=manico, attacco=attacco, becco=pos + K * qrot(rot, BECCO), versa=v)

    def molla(self, t):
        """quanta corda la sinistra deve mollare perché il secchio vada dove lo porta la destra"""
        tesa = np.linalg.norm(T_SECCHIO - np.array([-RHO, Y_SU + K * (P.S_MANICO + P.S_ARCO), AZ]))
        return float(np.clip(np.linalg.norm(T_SECCHIO - self.secchio(t)["attacco"]) - tesa, 0.0, 0.34))

    def mano_sul_secchio(self, t):
        """la destra aggancia le dita sull'orlo del secchio e lo segue (il polso gira la metà di quanto gira il secchio)"""
        s = self.secchio(t); mezza = qmul(IMB, qasse(X, 0.5 * s["versa"]))
        verso = np.array([np.sin(A_PRESA), -0.2, -np.cos(A_PRESA)])           # le dita verso il centro del secchio
        return dict(pos=s["pos"] + K * qrot(s["rot"], PRESA), f=qrot(mezza, verso), n=qrot(mezza, np.array([0, -1, 0.15])),
                    dita=np.full(4, 0.55), pollice=0.35, allarga=0.1)

    # ------------------------------------------------------------------ la corda fra le mani
    def corda_fra_le_mani(self, t, S):
        """A e B: dove la corda passa vicino alla mano più alta e a quella più bassa; V: il punto che fa la pancia
        fino al gancio (che parte da B). La corda scende dalla carrucola lungo una retta che passa per le mani che
        stringono; una mano aperta non la sposta, la corda le scorre accanto (resta sulla retta).
        Prima A e B saltavano sulla mano che stringe: quando la mano di sotto mollava, all'inizio di ogni bracciata,
        la pancia ripartiva di colpo 44 cm più in alto e la corda frustava (fino a 20 cm in un fotogramma, 4 volte
        in 4 secondi): era la parte più «epilettica» del gesto (Davide, 12/12)."""
        leg = float(self.legata(t)[0])
        palmi, w = [], []
        for lato in ("Left", "Right"):
            f, n, tt = S.assi_mano(lato)
            palmi.append(S.palmo(lato) + n * 0.012); w.append(float(np.clip(self.presa[lato](t)[0], 0, 1)))
        # la retta: dalla carrucola verso le mani che stringono; se nessuna stringe, la tirata di sempre
        d = (1 - min(1.0, w[0] + w[1])) * unita(H0 - T_TIRA) + sum(wi * unita(p - T_TIRA) for wi, p in zip(w, palmi))
        d = unita(d)
        s = [float(np.dot(p - T_TIRA, d)) for p in palmi]
        su, giu = (0, 1) if s[0] <= s[1] else (1, 0)                  # su: la mano più vicina alla carrucola
        # quando le mani si incrociano (una sale aperta, l'altra tira) i due punti si scambiano: là stanno alla stessa
        # altezza sulla retta, e la distanza dalla retta sfuma a zero perché lo scambio non dia uno scatto
        sfuma = min(1.0, abs(s[1] - s[0]) / 0.05)
        punto = lambda i: T_TIRA + d * s[i] + (palmi[i] - T_TIRA - d * s[i]) * w[i] * sfuma
        Au, Bu = punto(su), punto(giu)
        # legata al gancio: la corda va dalla carrucola al gancio (come prima)
        At = Bt = HP
        A = Au + (At - Au) * leg; B = Bu + (Bt - Bu) * leg
        V = (B + HP) / 2 - np.array([0, 0.3 * np.linalg.norm(B - HP) * (1 - leg), 0]); V[1] = max(V[1], Y_ORLO + 0.03)
        return A, B, V

    # ------------------------------------------------------------------ gli oggetti a un istante
    def oggetti(self, t, S):
        s = self.secchio(t); uno = np.ones(3)
        out = {"og_secchio": (s["pos"], s["rot"], uno * K), "og_secchio_manico": (np.array([0, P.S_MANICO, 0]), s["manico"], uno)}
        p = float(self.pieno(t)[0])
        out["og_secchio_acqua"] = (np.array([0, 0.10 + 0.09 * p, 0]), QI, uno * max(p, 0.001) ** 0.5 * (0.93 + 0.07 * p))
        A, B, V = self.corda_fra_le_mani(t, S)
        out["og_corda_a"] = (A, QI, uno); out["og_corda_b"] = (B, QI, uno); out["og_corda_v"] = (V, QI, uno)
        # il getto: dal becco del secchio giù fino all'acqua della conca
        gt = float(self.getto(t)[0]); liv = LIV + float(self.liv(t)[0])
        lung = max(s["becco"][1] - K * liv, 0.05)
        out["og_getto"] = (s["becco"], QI, np.array([K * 1.5 * gt, lung, K * 1.5 * gt]) if gt > 0.01 else np.array([0.001, 0.001, 0.001]))
        rag = 0.106 + (0.172 - 0.106) * (liv - 0.018) / (0.122 - 0.018)       # la conca si allarga salendo
        out["og_conca_acqua"] = (np.array([0, liv, 0]), QI, np.array([rag, 1, rag]))
        return out

    def nodi(self):
        g = "og_pozzo"; k3 = (K, K, K)
        return [dict(nome=g),
                dict(nome="og_secchio", padre=g, mesh="secchio", scala=k3),
                dict(nome="og_secchio_manico", padre="og_secchio", mesh="secchio_manico", pos=(0, P.S_MANICO, 0)),
                dict(nome="og_corda_s", padre="og_secchio_manico", pos=(0, P.S_ARCO, 0)),
                dict(nome="og_secchio_acqua", padre="og_secchio", mesh="secchio_acqua"),
                dict(nome="og_corda_a", padre=g), dict(nome="og_corda_b", padre=g), dict(nome="og_corda_v", padre=g),
                dict(nome="og_getto", padre=g, mesh="getto"),
                dict(nome="og_conca", padre=g, mesh="conca", pos=CONCA, scala=k3),
                dict(nome="og_conca_acqua", padre="og_conca", mesh="conca_acqua"),
                dict(nome="og_gancio", padre=g, mesh="gancio", pos=GANCIO, rot=qasse(Y, -A_GANCIO * G), scala=k3),
                dict(nome="og_matassa", padre=g, mesh="matassa", pos=MATASSA, rot=ROT_MATASSA, scala=k3)]

    def dati(self):
        r3 = lambda v: [round(float(x), 4) for x in v]
        sotto = SPIGOLO + FUORI * 0.05; sotto[1] = 0.03
        return dict(corda=dict(ruota=r3(RUOTA), raggio=round(RHO, 4), gancio=r3(HP), coda=[r3(SPIGOLO), r3(sotto), r3(CAPO)], spessore=round(P.R_CORDA / SCALA, 4)),
                    # quando non tiene né corda né secchio: lì, se la si tocca, si volta e saluta con la mano; altrove col capo
                    libera=[[0, 0.9], [17.6, 20]],
                    # lo sguardo verso chi gioca resta spento per tutto il gesto (se la si tocca fa un cenno breve, senza
                    # voltare la testa sopra la spalla): la testa la muove solo il lavoro, piano (12/12)
                    testa=[[0.0, 20.0]],
                    # per gli effetti dell'acqua del gioco (effetti.js): la scala x di og_getto a getto pieno, il piano della
                    # cimasa e il raggio del fondo del secchio, tutti nello spazio del gruppo og_pozzo (12/12, blocco 4)
                    acqua=dict(getto=round(K * 1.5, 4), cimasa=round(float(Y_ORLO), 4), fondo=round(P.S_FONDO * K, 4)))

SCENE = [Pozzo]
