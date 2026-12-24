"""Le piccole cose che fa quando aspetta (solo Godot, aggiungi_godot.py). Chi gioca, il 24/12: «troppa roba in idle». Prima,
aspettando il forno, guardando le mani di chi cucina o a riposo, restava per minuti nello stesso giro di respiro.

Ogni clip parte e finisce nella posa di Idle (mani sul grembiule), così si attacca e si stacca senza passi: i piedi non si
muovono. Le sceglie e le alterna nonna/pause.gd.

- PausaGrembiule (3,2 s): si asciuga le mani nel grembiule, guardandole.
- PausaCiocca (3,8 s): con la destra si sistema i capelli alla tempia.
- PausaReni (4,4 s): le mani sulle reni, si stira la schiena e guarda su.
- PausaFianco (5,0 s): il pugno sul fianco, il peso su una gamba, guarda di qua e di là.
- PausaMento (4,4 s): la mano al mento, ci pensa, poi fa di sì.
- PausaAnnusa (3,8 s): si sporge, annusa l'aria di quel che cuoce, fa di sì.
"""
from scena import *

DAVANTI = (0.3, 1.5, 3.0)


class _Pausa(Scena):
    ciclo = False

    def prepara(self):
        S, D = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        S.k(0, **gr("Left")); D.k(0, **gr("Right"))
        # la posa di Idle all'istante zero: da qui si parte e qui si torna
        self.bacino.k(0, (0.012, 0, 0)); self.bacino_rot.k(0, (0, 0, 1.0 * G)); self.schiena.k(0, (1 * G, -1 * G, 0))
        self.guarda = Traccia(DAVANTI); self.guarda_peso = Traccia(0.8); self.testa.k(0, (0, 0, 0))
        self.gesto()
        T = self.durata
        S.k(T, **gr("Left")); D.k(T, **gr("Right"))
        self.bacino.k(T, (0.012, 0, 0)); self.bacino_rot.k(T, (0, 0, 1.0 * G)); self.schiena.k(T, (1 * G, -1 * G, 0))
        self.guarda.k(T, DAVANTI); self.testa.k(T, (0, 0, 0))

    def posa(self, t, china=1.0, gira=0.0, lato=-1.0, dx=0.012, avanti=0.0, anca=0.0, rollio=1.0):
        self.schiena.k(t, (china * G, lato * G, gira * G)); self.bacino.k(t, (dx, -0.004 if abs(dx) > 0.02 else 0.0, avanti))
        self.bacino_rot.k(t, (0, anca * G, rollio * G))


class PausaGrembiule(_Pausa):
    nome = "PausaGrembiule"; durata = 3.2

    def gesto(self):
        gr = self.sul_grembiule
        for i, t in enumerate((0.55, 0.9, 1.25, 1.6, 1.95)):
            s = 1 if i % 2 == 0 else -1
            for lato, v in (("Left", 1), ("Right", -1)):
                p = np.array(gr(lato)["pos"]) + (v * 0.03 * s + v * 0.015, -0.05 + 0.02 * s * v, 0.006)
                self.mano[lato].k(t, **dict(gr(lato), pos=p, dita=0.25))
        for lato in ("Left", "Right"):
            self.mano[lato].k(2.55, **gr(lato))
        self.posa(0.6, 9, 3); self.posa(1.9, 10, -3); self.posa(2.7, 2)
        g = self.guarda
        g.k(0.6, (0.05, 0.75, 0.6)).k(1.9, (0.0, 0.75, 0.6)).k(2.6, (0.4, 1.45, 3.0))


class PausaCiocca(_Pausa):
    nome = "PausaCiocca"; durata = 3.8

    def gesto(self):
        D = self.mano["Right"]; gr = self.sul_grembiule
        tempia = dict(sp="Head", pos=(-0.092, 1.565, 0.055), f=unita((0.3, 0.5, -0.8)), n=unita((1.0, -0.1, 0.05)), polo=(-1.0, -0.85, 0.2),
                      dita=0.18, pollice=0.2, allarga=0.05)
        dietro = dict(tempia, pos=(-0.100, 1.530, -0.022), f=unita((0.25, 0.1, -1.0)), dita=0.34)
        D.k(0.3, **gr("Right"))
        D.k(1.15, arco=(-0.09, -0.02, 0.09), **tempia).k(1.55, **dietro).k(1.85, **tempia).k(2.25, **dietro).k(2.55, **tempia)
        D.k(3.35, arco=(-0.09, -0.02, 0.09), **gr("Right"))
        self.posa(1.2, 1, -6, 2); self.posa(2.5, 2, -5, 2); self.posa(3.4, 1)
        self.testa.k(0.4, (0, 0, 0)).k(1.2, (-6 * G, 5 * G, -8 * G)).k(1.9, (-4 * G, 4 * G, -9 * G)).k(2.3, (-6 * G, 3 * G, -7 * G)).k(3.0, (0, 0, 0))
        self.guarda.k(1.2, (0.9, 1.35, 3.0)).k(2.3, (0.7, 1.4, 3.0)).k(3.1, (0.0, 1.5, 3.0))


class PausaReni(_Pausa):
    nome = "PausaReni"; durata = 4.4

    def gesto(self):
        gr, fi = self.sul_grembiule, self.sul_fianco
        reni = lambda s: dict(sp="Hips", pos=(s * 0.085, 1.005, -0.128), f=(-s * 0.35, -1.0, 0.0), n=(0.0, 0.1, 1.0), polo=(s * 1.0, -0.2, -0.8),
                              dita=0.3, pollice=0.25, allarga=0.0)
        for lato, s in (("Left", 1.0), ("Right", -1.0)):
            m = self.mano[lato]
            # davanti e dietro si passa dal fianco, come al belvedere: il palmo gira dalla parte del corpo
            m.k(0.25, **gr(lato)).k(0.7, arco=(s * 0.06, 0, 0.02), **fi(lato)).k(1.25, arco=(s * 0.06, 0, -0.02), **reni(s))
            m.k(3.0, **reni(s)).k(3.55, arco=(s * 0.06, 0, -0.02), **fi(lato)).k(4.05, arco=(s * 0.06, 0, 0.02), **gr(lato))
        self.posa(1.0, 0, lato=0, dx=0.0); self.posa(1.85, -11, 2, 0, 0.0, 0.035, -4); self.posa(2.55, -12, -3, 1, -0.004, 0.038, -4)
        self.posa(3.4, 1, 0, 0, 0.0)
        g = self.guarda
        g.k(0.9, (0.2, 1.3, 3.0)).k(1.85, (0.5, 7.0, 10.0)).k(2.6, (-0.8, 7.5, 10.0)).k(3.6, (0.0, 1.45, 3.0))
        self.fiato = 1.6


class PausaFianco(_Pausa):
    nome = "PausaFianco"; durata = 5.0

    def gesto(self):
        D = self.mano["Right"]; gr, fi = self.sul_grembiule, self.sul_fianco
        fianco = dict(sp="Hips", pos=(-0.188, 1.035, 0.015), f=unita((0.15, -0.85, -0.5)), n=unita((1.0, 0.1, 0.0)), polo=(-1.0, 0.1, -0.35),
                      dita=0.55, pollice=0.45, allarga=0.0)
        D.k(0.3, **gr("Right")).k(1.1, arco=(-0.07, 0.0, 0.03), **fianco).k(3.9, **fianco).k(4.6, arco=(-0.07, 0.0, 0.03), **gr("Right"))
        self.posa(1.2, 1, 3, -3, 0.042, rollio=4); self.posa(2.6, 1, 10, -3, 0.046, rollio=4); self.posa(3.8, 1, -9, -2, 0.040, rollio=3)
        self.posa(4.6, 1, 0)
        g = self.guarda
        g.k(0.6, DAVANTI).k(1.7, (2.6, 1.45, 3.0)).k(2.6, (2.8, 1.4, 3.0)).k(3.4, (-2.4, 1.5, 3.0)).k(4.1, (-2.2, 1.45, 3.0))


class PausaMento(_Pausa):
    nome = "PausaMento"; durata = 4.4

    def gesto(self):
        S, D = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        mento = dict(sp="Head", pos=(-0.032, 1.428, 0.150), f=unita((0.65, 0.72, -0.22)), n=unita((0.15, 0.2, -1.0)), polo=(-0.45, -1.0, 0.15),
                     dita=0.45, pollice=0.3, allarga=0.0)
        # la sinistra va sotto il gomito destro, di traverso sul grembiule
        sotto = dict(sp="Spine2", pos=(-0.055, 1.085, 0.215), f=unita((-1.0, -0.05, 0.12)), n=unita((0.0, 0.55, -0.85)), polo=(0.9, -0.75, -0.25),
                     dita=0.25, pollice=0.25, allarga=0.0)
        S.k(0.25, **gr("Left")).k(1.0, arco=(0.03, 0.0, 0.06), **sotto).k(3.1, **sotto).k(3.9, arco=(0.03, 0.0, 0.05), **gr("Left"))
        D.k(0.25, **gr("Right")).k(1.15, arco=(-0.06, -0.03, 0.09), **mento).k(3.0, **mento).k(3.85, arco=(-0.06, -0.03, 0.08), **gr("Right"))
        self.posa(1.2, 4, -3); self.posa(2.9, 4, 3); self.posa(3.9, 1)
        self.testa.k(0.6, (0, 0, 0)).k(1.3, (0, -3 * G, 6 * G)).k(2.3, (0, -4 * G, 8 * G)).k(2.55, (0, 10 * G, 2 * G)).k(2.8, (0, -1 * G, 2 * G))
        self.testa.k(3.05, (0, 7 * G, 0)).k(3.4, (0, 0, 0))
        self.guarda.k(1.2, (0.9, 2.1, 3.0)).k(2.2, (-0.7, 2.2, 3.0)).k(2.9, (0.0, 1.4, 3.0))


class PausaAnnusa(_Pausa):
    nome = "PausaAnnusa"; durata = 3.8

    def gesto(self):
        D = self.mano["Right"]; gr = self.sul_grembiule
        # la destra porta il profumo al naso: parte davanti, il palmo verso di sé, e torna indietro due volte
        lontano = dict(sp="Spine2", pos=(-0.175, 1.19, 0.34), f=unita((0.15, 0.55, 1.0)), n=unita((0.35, 0.55, -0.75)), polo=(-0.9, -0.8, -0.15),
                       dita=0.1, pollice=0.15, allarga=0.1)
        vicino = dict(lontano, pos=(-0.10, 1.30, 0.245), f=unita((0.3, 0.9, 0.4)), n=unita((0.3, 0.15, -1.0)), dita=0.3)
        D.k(0.25, **gr("Right")).k(0.85, arco=(-0.05, 0.0, 0.04), **lontano).k(1.25, **vicino).k(1.6, **lontano).k(2.0, **vicino)
        D.k(2.95, arco=(-0.05, 0.0, 0.03), **gr("Right"))
        self.posa(0.9, 9, 2, avanti=0.012, anca=4); self.posa(2.1, 11, -2, avanti=0.016, anca=4); self.posa(2.9, 2)
        self.testa.k(0.5, (0, 0, 0)).k(1.1, (0, -7 * G, 0)).k(1.3, (0, -12 * G, 0)).k(1.55, (0, -5 * G, 0)).k(1.95, (0, -12 * G, 0))
        self.testa.k(2.3, (0, -2 * G, 0)).k(2.65, (0, 9 * G, 0)).k(2.95, (0, -1 * G, 0)).k(3.2, (0, 6 * G, 0)).k(3.5, (0, 0, 0))
        self.guarda.k(0.9, (-0.1, 1.3, 2.0)).k(2.1, (-0.1, 1.35, 2.0)).k(2.6, (0.4, 1.45, 3.0))
        self.fiato = 1.8


SCENE = [PausaGrembiule, PausaCiocca, PausaReni, PausaFianco, PausaMento, PausaAnnusa]
