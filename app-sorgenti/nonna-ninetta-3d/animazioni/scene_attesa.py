"""Le attese con qualcosa da fare (solo Godot, aggiungi_godot.py). Prima in cantina e al belvedere di notte stava ferma
o si riparava dal sole che non c'era (collaudo del 23/12).

- Asciuga (10 s, cantina al passo «lasciale asciugare»): le sagne stese su un telo di lino sul coperchio della botte; ne prende
  una, la solleva e la gira, ne tasta un'altra, annuisce e si pulisce le mani nel grembiule.
- Sera (12 s, belvedere di notte o col brutto tempo): guarda il mare, sente l'aria (o le gocce) col palmo in su, guarda
  il cielo, si sfrega le mani per il fresco e fa di sì. Nessuna ombra sugli occhi: il sole non c'è.
"""
from scena import *
from prese import Oggetto, mano_porta

# il coperchio della botte (spazio del modello; cantina: scene_cantina.SOPRA sta a questa quota)
Y_COPERCHIO = 0.883
TELO = np.array([-0.15, Y_COPERCHIO, 0.66])                   # il telo di lino, alla destra della brocca
R_TELO = 0.125
SAGNA = TELO + np.array([0.03, 0.012, -0.065])                # quella che prende: la più vicina a lei
ALTRA = TELO + np.array([-0.035, 0.012, 0.015])               # quella che tasta


class Asciuga(Scena):
    nome = "Asciuga"; durata = 10.0; luogo = "cantina"
    sguardo_vmax = 70.0                        # la testa si sposta piano (gradi al secondo)

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        f = unita((0.15, -0.65, 0.75)); n = unita((0.1, -0.75, -0.65))
        pinza = dict(sp=None, f=f, n=n, polo=(-0.9, -0.3, -0.4), dita=0.55, pollice=0.75, allarga=0.0)
        aperta = dict(pinza, dita=0.2, pollice=0.15, allarga=0.15)
        sopra = np.array([0.0, 0.055, -0.01])
        # ---------------- la destra: prende, solleva, gira, rimette; poi tasta quella dietro
        PRESA = dict(pos=SAGNA + (0, 0.018, 0), f=f, n=n)
        self.sagna = Oggetto("og_sagna", SAGNA, QI)
        T0, T1 = 2.3, 4.7
        giu = (SAGNA + np.array([0.02, 0.0, 0.012]), qasse(Y, -28 * G))         # la rimette poco più in là, di sbieco
        su = (SAGNA + np.array([-0.005, 0.095, -0.04]), QI)
        girata = (su[0] + np.array([0.0, 0.008, -0.004]), qmul(qasse(X, 40 * G), qasse(Y, 20 * G)))
        in_mano = lambda posa: dict(mano_porta(PRESA, SAGNA, QI, posa[0], posa[1]), sp=None, polo=(-0.9, -0.3, -0.4), dita=0.55, pollice=0.75, allarga=0.0)
        self.sagna.prendi("Right", T0, T1, PRESA, giu)
        Dx.k(0, **gr("Right")).k(0.8, **gr("Right"))
        Dx.k(1.8, arco=(-0.05, 0.06, -0.02), **dict(aperta, pos=PRESA["pos"] + sopra))
        Dx.k(2.15, **dict(aperta, pos=PRESA["pos"])).k(2.3, **dict(pinza, pos=PRESA["pos"])).k(2.4, **dict(pinza, pos=PRESA["pos"]))
        Dx.k(3.0, **in_mano(su)).k(3.5, **in_mano(girata)).k(3.95, **in_mano(girata))
        Dx.k(4.65, **in_mano(giu)).k(4.75, **in_mano(giu))
        fine = in_mano(giu)["pos"]
        Dx.k(5.0, **dict(aperta, pos=np.asarray(fine) + sopra))
        tasta = dict(aperta, pos=ALTRA + (0.0, 0.03, -0.02), dita=0.12, allarga=0.1)
        Dx.k(5.45, **tasta)
        for i, t in enumerate((5.65, 5.9, 6.15, 6.4)):
            Dx.k(t, **dict(tasta, pos=tasta["pos"] + (0, -0.024 if i % 2 == 0 else 0.0, 0)))
        Dx.k(6.75, **dict(aperta, pos=ALTRA + (0.0, 0.08, -0.04)))
        Dx.k(7.6, arco=(-0.05, 0.02, -0.02), **gr("Right"))
        # ---------------- la sinistra: appoggiata all'orlo della botte mentre si china
        orlo = dict(sp=None, pos=(0.215, 0.935, 0.455), f=unita((-0.4, -0.25, 0.9)), n=unita((0.0, -1.0, -0.28)), polo=(0.9, -0.3, -0.3),
                    dita=0.35, pollice=0.3, allarga=0.05)
        Sx.k(0, **gr("Left")).k(0.8, **gr("Left"))
        Sx.k(1.7, arco=(0.05, 0.06, 0.0), **orlo).k(6.6, **orlo)
        Sx.k(7.5, arco=(0.05, 0.03, -0.01), **gr("Left"))
        # ---------------- si pulisce le mani nel grembiule
        for i, t in enumerate((8.0, 8.3, 8.6, 8.9)):
            s = 1 if i % 2 == 0 else -1
            for lato, mano, v in (("Left", Sx, 1), ("Right", Dx, -1)):
                p = np.array(gr(lato)["pos"]) + (v * 0.028 * s, -0.035, 0.004)
                mano.k(t, **dict(gr(lato), pos=p, dita=0.3))
        for lato, mano in (("Left", Sx), ("Right", Dx)):
            mano.k(9.35, **gr(lato)).k(self.durata, **gr(lato))
        # ---------------- il corpo: china dalle anche sulla botte, la schiena quasi dritta
        def posa(t, china, gira=0.0, giu=0.0, avanti=0.0, anca=0.0):
            self.schiena.k(t, (china * G, 0, gira * G)); self.bacino.k(t, (0.0, -giu, avanti)); self.bacino_rot.k(t, (0, anca * G, 0))
        posa(0, 0); posa(0.8, 0)
        china = dict(gira=6, giu=0.025, avanti=0.04, anca=19)
        posa(1.95, 23, **china); posa(2.5, 23, **china); posa(3.2, 14, 4, 0.015, 0.02, 11); posa(4.0, 14, 4, 0.015, 0.02, 11)
        posa(4.6, 23, **china); posa(6.4, 23, **china); posa(7.6, 3, anca=2); posa(9.35, 3, anca=2); posa(self.durata, 0)
        # ---------------- lo sguardo segue la pasta; annuisce quando ha finito
        davanti = (0.0, 1.45, 3.0)
        g = self.guarda = Traccia(davanti).k(0.6, davanti).k(1.5, SAGNA).k(2.4, SAGNA).k(3.2, su[0]).k(4.0, su[0]).k(4.7, SAGNA)
        g.k(5.4, ALTRA).k(6.5, ALTRA).k(7.3, TELO).k(8.0, TELO).k(9.2, davanti).k(self.durata, davanti)
        self.guarda_peso = Traccia(1.0)
        self.testa.k(0, (0, 0, 0)).k(6.9, (0, 0, 0)).k(7.15, (0, 8 * G, 0)).k(7.4, (0, -1 * G, 0)).k(7.65, (0, 6 * G, 0)).k(7.95, (0, 0, 0)).k(self.durata, (0, 0, 0))

    def oggetti(self, t, S):
        p, q, _ = self.sagna(t, S)
        k = np.array([K, K, K])
        return {"og_sagne": (TELO, QI, k), "og_sagna": (p, q, k)}

    def contatti(self):
        return self.sagna.contatti()

    def nodi(self):
        nulla = (0.001, 0.001, 0.001)          # compaiono solo con la clip: in cantina non sempre c'è pasta ad asciugare
        return [dict(nome="og_sagne", padre="og_cantina", mesh="sagne", pos=TELO, scala=nulla),
                dict(nome="og_sagna", padre="og_cantina", mesh="sagna", pos=SAGNA, scala=nulla)]

    def dati(self):
        return dict(libera_Asciuga=[[0, 1.0], [7.7, self.durata]], testa_Asciuga=[[1.2, 7.9]], mira_Asciuga=[-0.12, 1.02, 0.5])


class Sera(Scena):
    nome = "Sera"; durata = 12.0; luogo = "belvedere"
    sguardo_vmax = 60.0                        # dal palmo al cielo senza frustata (arrivava a 400°/s)

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        # la destra in fuori all'altezza della vita, il palmo in su: sente l'aria, o se piove
        palmo = dict(sp="Hips", pos=(-0.19, 1.085, 0.30), f=unita((-0.2, 0.05, 1.0)), n=(0.0, 1.0, -0.05), polo=(-0.9, -0.55, -0.2),
                     dita=0.08, pollice=0.15, allarga=0.12)
        Dx.k(0, **gr("Right")).k(2.6, **gr("Right"))
        Dx.k(3.5, arco=(-0.07, 0.0, 0.05), **palmo).k(4.6, **dict(palmo, pos=(-0.20, 1.10, 0.31))).k(5.2, **palmo)
        # poi si sfrega le mani davanti al petto basso, per il fresco
        def sfrega(lato, dy, dz=0.0):
            s = 1.0 if lato == "Left" else -1.0
            return dict(sp="Spine2", pos=(s * 0.022, 1.105 + dy, 0.262 + dz), f=unita((-s * 0.25, 0.75, 0.6)), n=(-s, 0.0, 0.0),
                        polo=(s * 0.8, -0.75, -0.2), dita=0.14, pollice=0.2, allarga=0.0)
        Sx.k(0, **gr("Left")).k(5.2, **gr("Left"))
        Sx.k(6.0, arco=(0.05, 0.0, 0.03), **sfrega("Left", 0)); Dx.k(6.0, arco=(-0.05, 0.0, 0.03), **sfrega("Right", 0))
        for i, t in enumerate((6.25, 6.5, 6.75, 7.0, 7.25, 7.5)):
            s = 1 if i % 2 == 0 else -1
            Sx.k(t, **sfrega("Left", 0.022 * s)); Dx.k(t, **sfrega("Right", -0.022 * s))
        Sx.k(7.8, **sfrega("Left", 0)); Dx.k(7.8, **sfrega("Right", 0))
        for lato, mano in (("Left", Sx), ("Right", Dx)):
            mano.k(8.8, arco=(0.04 if lato == "Left" else -0.04, 0.0, 0.02), **gr(lato)).k(self.durata, **gr(lato))
        # ---------------- il corpo: respira il fresco, un filo indietro quando guarda su
        def posa(t, china, gira=0.0, lato=0.0, avanti=0.0):
            self.schiena.k(t, (china * G, lato * G, gira * G)); self.bacino.k(t, (0.0, 0.0, avanti)); self.bacino_rot.k(t, (0, 0, 0))
        posa(0, 0); posa(1.0, 1, 7, -1); posa(2.6, 1, -8, 1); posa(3.6, 3, -5); posa(4.6, -4, -3); posa(5.6, 4, 0)
        posa(7.6, 5, 0); posa(8.8, -5, 0, avanti=0.012); posa(9.9, -5, 2, avanti=0.012); posa(11.0, 0); posa(self.durata, 0)
        # ---------------- dove guarda: il mare a sinistra e a destra, il palmo, il cielo
        mare = lambda x, y=1.15: (x, y, 30.0)
        g = self.guarda = Traccia(mare(1.0)).k(0.6, mare(1.0)).k(1.6, mare(12.0)).k(2.8, mare(-12.0)).k(3.6, (-0.22, 1.05, 0.45))
        g.k(4.2, (-0.22, 1.05, 0.45)).k(4.9, (-2.0, 10.0, 12.0)).k(5.4, (-1.0, 8.0, 12.0)).k(6.2, (0.0, 1.05, 0.55)).k(7.6, (0.0, 1.05, 0.55))
        g.k(8.8, (2.0, 10.0, 12.0)).k(9.8, (3.0, 9.0, 12.0)).k(10.8, mare(0.0)).k(self.durata, mare(1.0))
        self.guarda_peso = Traccia(0.9)
        self.testa.k(0, (0, 0, 0)).k(10.4, (0, 0, 0)).k(10.65, (0, 8 * G, 0)).k(10.9, (0, -1 * G, 0)).k(11.15, (0, 6 * G, 0)).k(11.45, (0, 0, 0)).k(self.durata, (0, 0, 0))
        self.fiato = 1.6

    def nodi(self):
        return []

    def dati(self):
        return dict(libera_Sera=[[0, self.durata]], testa_Sera=[[2.6, 10.2]])


SCENE = [Asciuga, Sera]
