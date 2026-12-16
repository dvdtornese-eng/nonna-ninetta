"""Il gesto della tavola (14 secondi, poi ricomincia): impasta sulla spianatoia.

Tre volte di fila: spinge la pasta in avanti col palmo e col peso delle spalle (la pasta si allunga e si schiaccia, i
talloni si alzano appena), con le dita riprende il lembo lontano e lo ripiega verso di sé, lo preme, e con la destra
le dà un quarto di giro. Poi prende una presa di farina dal mucchietto, la fa piovere sulla pasta, le dà due
colpetti e si pulisce le mani nel grembiule.

Le misure vengono da interni.glb e sono riferite alla postazione DOPO che mondo.js l'ha avvicinata al tavolo di
VICINO metri: il piano è a 82,4 cm, il bordo del tavolo a 19,6 cm dai suoi piedi.
"""
from scena import *

VICINO = 0.16                                   # di quanto mondo.js avvicina la postazione al tavolo (metri del mondo)
PIANO = float(M(0.824))                         # il piano del tavolo
ASSE = np.array([0.0, PIANO, float(M(0.356 - VICINO + 0.03 + 0.215))])     # la spianatoia: a tre dita dal bordo
SU = PIANO + K * 0.022                          # la faccia di sopra della spianatoia
PASTA = np.array([0.0, SU, ASSE[2] - 0.036])    # la pasta, un po' verso di lei
ALTA = K * 0.105                                # quanto è alta la pasta quando è raccolta
MUCCHIO = np.array([-0.19, SU, ASSE[2] + 0.09])     # il mucchietto di farina, in fondo alla sua destra

T0, CICLO, VOLTE = 1.6, 2.5, 3
T_FINE = T0 + CICLO * VOLTE                     # 9,1: ha finito di impastare
T_PIOVE = (10.25, 11.05)                        # la farina cade dalle dita (lo legge mondo.js per i granelli)


class Tavola(Scena):
    nome = "Tavola"; durata = 14.0; luogo = "tavola"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule; z0 = PASTA[2]
        mani = (("Left", Sx, 1.0), ("Right", Dx, -1.0))
        def sopra(s, dz, y, **kw):
            """il palmo sulla pasta, le dita in avanti appena sollevate: spinge con la base della mano"""
            d = dict(sp=None, pos=(s * 0.054, y, z0 + dz), f=(-s * 0.22, 0.26, 0.94), n=(s * 0.05, -0.95, 0.30), polo=(s * 0.95, -0.25, -0.45), dita=0.16, pollice=0.1, allarga=0.3)
            d.update(kw); return d
        def oltre(s, dz, y, chiuse):
            """le dita scavalcano il lembo lontano e lo tirano indietro"""
            return dict(sp=None, pos=(s * 0.052, y, z0 + dz), f=(-s * 0.2, -0.5, 0.84), n=(0.0, -0.8, -0.6), polo=(s * 0.95, -0.25, -0.45), dita=chiuse, pollice=0.25, allarga=0.1)

        for lato, m, s in mani: m.k(0, **gr(lato)).k(0.7, **gr(lato))
        for lato, m, s in mani: m.k(T0, arco=(s * 0.05, 0.05, 0.03), **sopra(s, -0.035, 0.988))
        for i in range(VOLTE):
            t = T0 + i * CICLO
            for lato, m, s in mani:
                piu = 0.008 if lato == "Right" else 0.0                      # la destra spinge un filo piu in là
                m.k(t + 0.55, "io2", **sopra(s, 0.09 + piu, 0.944))           # spinge
                m.k(t + 0.82, arco=(0, 0.02, 0), **oltre(s, 0.135, 0.968, 0.5))                 # scavalca il lembo
                m.k(t + 1.25, arco=(0, 0.035, 0), **oltre(s, 0.02, 1.022, 0.42))                # lo ripiega verso di sé
                m.k(t + 1.5, **sopra(s, -0.02, 0.992))                        # lo preme
            # il quarto di giro: la sinistra tiene ferma, la destra prende il fianco lontano e lo porta verso di sé
            Sx.k(t + 1.72, **sopra(1.0, -0.01, 0.998, dita=0.22)).k(t + 2.15, **sopra(1.0, -0.01, 0.998, dita=0.22))
            giro = dict(sp=None, polo=(-0.95, -0.3, -0.4), dita=0.42, pollice=0.25, allarga=0.15)
            Dx.k(t + 1.74, arco=(-0.03, 0.02, 0), pos=(-0.088, 0.958, z0 + 0.075), f=(0.36, -0.3, 0.88), n=(0.8, -0.35, -0.5), **giro)
            Dx.k(t + 2.15, arco=(-0.035, 0, 0), pos=(-0.118, 0.958, z0 - 0.04), f=(0.15, -0.3, 0.94), n=(0.9, -0.4, 0.15), **giro)
            for lato, m, s in mani: m.k(t + CICLO, arco=(0, 0.03, 0), **sopra(s, -0.035, 0.988))

        # ---- la presa di farina
        Sx.k(T_FINE + 0.5, **sopra(1.0, -0.03, 0.992, pos=(0.085, 0.975, z0 - 0.02), dita=0.25)).k(11.9, **sopra(1.0, -0.03, 0.992, pos=(0.085, 0.975, z0 - 0.02), dita=0.25))
        presa = dict(sp=None, f=(-0.05, -0.72, 0.69), n=(0.3, -0.62, -0.72), polo=(-0.95, -0.2, -0.3), allarga=0.0)
        Dx.k(T_FINE + 0.55, arco=(0, 0.05, 0), pos=MUCCHIO + (0.02, 0.085, -0.045), dita=0.45, pollice=0.3, **presa)
        Dx.k(T_FINE + 0.8, pos=MUCCHIO + (0.02, 0.072, -0.04), dita=0.74, pollice=0.62, **presa)
        piove = dict(sp=None, f=(0.3, -0.55, 0.78), n=(0.25, -0.75, -0.6), polo=(-0.95, -0.2, -0.3), allarga=0.0)
        alto = PASTA + (-0.03, 0.27, 0.0)
        Dx.k(T_PIOVE[0], arco=(0, 0.04, -0.02), pos=alto, dita=0.72, pollice=0.6, **piove)
        passi = np.arange(T_PIOVE[0] + 0.13, T_PIOVE[1], 0.13)
        for i, t in enumerate(passi):                                        # le dita si sfregano, la mano gira piano sopra la pasta
            a = 2 * np.pi * i / len(passi)
            Dx.k(t, "l", pos=alto + (0.04 * np.sin(a), 0.006 * (i % 2), 0.035 * np.sin(2 * a)), dita=0.6 if i % 2 else 0.72, pollice=0.45 if i % 2 else 0.62, **piove)
        Dx.k(T_PIOVE[1] + 0.1, pos=alto, dita=0.4, pollice=0.3, **piove)
        for t in (11.42, 11.76):                                             # due colpetti
            Dx.k(t - 0.14, **sopra(-1.0, 0.0, 1.05, dita=0.12)).k(t, "i", **sopra(-1.0, 0.0, 1.0, dita=0.12))
        Dx.k(11.9, **sopra(-1.0, 0.0, 1.03, dita=0.12))
        for lato, m, s in mani: m.k(12.6, arco=(s * 0.04, 0.03, 0), **gr(lato))
        for i, t in enumerate((12.84, 13.08, 13.32)):                        # si puliscono nel grembiule
            for lato, m, s in mani:
                p = np.array(gr(lato)["pos"]) + (0, s * (0.03 if i % 2 else -0.03) - 0.02, 0.004)
                m.k(t, **dict(gr(lato), pos=p, dita=0.28))
        for lato, m, s in mani: m.k(13.6, **gr(lato)).k(14, **gr(lato))

        # ---- il corpo: si dondola sulla pasta, il peso sulle mani quando spinge
        def posa(t, china, gira=0.0, lato=0.0, giu=0.0, avanti=0.0, dx=0.0, anca=0.0, modo="io"):
            self.schiena.k(t, (china * G, lato * G, gira * G), modo); self.bacino.k(t, (dx, -giu, avanti), modo); self.bacino_rot.k(t, (0, anca * G, 0), modo)
        pd, ps = self.piede["Right"], self.piede["Left"]
        posa(0, 0); posa(0.65, 0); posa(T0, 22, 0, 0, .012, -.028, 0, 10)
        for i in range(VOLTE):
            t = T0 + i * CICLO
            posa(t + 0.55, 31, 0, 0, .024, -.006, 0, 15, "io2"); posa(t + 0.82, 30, 0, 0, .022, -.006, 0, 15)
            posa(t + 1.25, 20, 0, 0, .01, -.032, 0, 9); posa(t + 1.5, 23, 0, 0, .014, -.026, 0, 10)
            posa(t + 1.74, 23, -3, -1, .012, -.028, -.006, 10); posa(t + 2.15, 21, -6, -2, .012, -.03, -.008, 10); posa(t + CICLO, 22, 0, 0, .012, -.028, 0, 10)
            for p in (pd, ps): p.k(t + 0.2, (0, 0, 0, 0, 0)).k(t + 0.55, (0, 0, 0, 0.13, 0)).k(t + 0.95, (0, 0, 0, 0, 0))     # i talloni si alzano quando spinge
        posa(T_FINE + 0.6, 26, -12, -4, .014, -.016, -.02, 12); posa(T_FINE + 0.85, 26, -12, -4, .014, -.016, -.02, 12)
        posa(T_PIOVE[0], 14, -3, 0, .005, -.02, 0, 5); posa(T_PIOVE[1], 14, -2, 0, .005, -.02, 0, 5)
        posa(11.42, 17, 0, 0, .008, -.025, 0, 7); posa(11.9, 15, 0, 0, .006, -.022, 0, 6); posa(12.7, 0); posa(14, 0)

        # ---- lo sguardo
        sulla_pasta = PASTA + (0, 0.06, 0.02); davanti = (0.0, 1.45, 3.0)
        g = self.guarda = Traccia(davanti).k(0.4, davanti).k(1.2, sulla_pasta).k(T_FINE + 0.2, sulla_pasta).k(T_FINE + 0.6, MUCCHIO).k(T_FINE + 0.9, MUCCHIO)
        g.k(T_PIOVE[0], sulla_pasta).k(12.0, sulla_pasta).k(12.8, (0, 0.95, 0.4)).k(13.3, (0, 0.95, 0.4)).k(13.8, davanti).k(14, davanti)
        self.guarda_peso = Traccia(1.0)
        self.fiato = 1.2
        # ---- la pasta: larga, alta, lunga (nello spazio del modello), quanto è scivolata in avanti, quarti di giro
        fo = self.forma = Traccia((1.02, 1.0, 1.02, 0.0)).k(T0, (1.02, 1.0, 1.02, 0.0))
        gi = self.giri = Traccia(0.0).k(T0, 0.0)
        for i in range(VOLTE):
            t = T0 + i * CICLO
            fo.k(t + 0.08, (1.02, 1.0, 1.02, 0.0)).k(t + 0.55, (1.13, 0.57, 1.42, 0.04), "io2").k(t + 0.86, (1.13, 0.57, 1.42, 0.04))
            fo.k(t + 1.25, (1.07, 1.10, 0.98, 0.0)).k(t + 1.5, (1.04, 0.97, 1.04, 0.0)).k(t + 1.74, (1.02, 1.0, 1.02, 0.0)).k(t + CICLO, (1.02, 1.0, 1.02, 0.0))
            gi.k(t + 1.76, float(i)).k(t + 2.15, float(i + 1))
        fo.k(11.28, (1.02, 1.0, 1.02, 0.0))
        for t in (11.42, 11.76): fo.k(t, (1.05, 0.93, 1.05, 0.0), "i").k(t + 0.12, (1.03, 0.97, 1.03, 0.0))
        fo.k(13.2, (1.03, 0.97, 1.03, 0.0)).k(14.0, (1.02, 1.0, 1.02, 0.0)); gi.k(14, float(VOLTE))

    def oggetti(self, t, S):
        lx, ly, lz, av = self.forma(t); q = float(self.giri(t)[0])
        if int(np.floor(q + 0.5)) % 2: lx, lz = lz, lx                       # dopo un quarto di giro gli assi della pasta sono scambiati
        # (durante il giro la pasta è tonda: lo scambio non si vede)
        return {"og_pasta": (PASTA + (0, 0, av), qasse(Y, -np.pi / 2 * q), (K * lx, K * ly, K * lz))}

    def nodi(self):
        g = "og_tavola"; k3 = (K, K, K)
        return [dict(nome=g),
                dict(nome="og_spianatoia", padre=g, mesh="spianatoia", pos=ASSE, scala=k3),
                dict(nome="og_velo", padre="og_spianatoia", mesh="velo_farina", pos=(0.0, 0.0225, -0.03)),
                dict(nome="og_farina", padre="og_spianatoia", mesh="farina", pos=tuple((MUCCHIO - ASSE) / K * np.array([1, 0, 1]) + (0, 0.022, 0))),
                dict(nome="og_pasta", padre=g, mesh="pasta", pos=PASTA, scala=k3)]

    def dati(self):
        # libera: non tiene mai niente, quindi se la si tocca lascia la pasta, si raddrizza e saluta con la mano
        # mira: dove guarda la camera durante il gesto, perché mani e viso stiano sopra il pannello delle ricette
        return dict(vicino=VICINO, piove=list(T_PIOVE), libera=[[0, 14]], mira=[round(float(v), 4) for v in M(0.0, 1.15, 0.30)])


SCENE = [Tavola]
