"""Il gesto del belvedere (14 secondi, poi ricomincia): si riposa guardando il mare.

  si ferma sul ciglio, le mani sul grembiule · porta la sinistra alla fronte a fare ombra agli occhi · scorre
  l'orizzonte da una parte all'altra, un po' protesa · abbassa la mano e le mette tutte e due sulle reni · si stira
  la schiena all'indietro, il viso al cielo · torna dritta, fa di sì col capo · riporta le mani sul grembiule.

Qui non c'è nessun oggetto: l'oggetto è il mare. La camera del gioco sta alle sue spalle, a sinistra (mondo.js,
FUORI_ST.belvedere): per questo fa ombra con la SINISTRA, col gomito in fuori dalla parte di chi guarda, e le mani
sulle reni si vedono bene. Se la si tocca si volta lei (saluto intero: vedi scene_base.py, SalutoT).
"""
from scena import *

class Belvedere(Scena):
    nome = "Belvedere"; durata = 14.0; luogo = "belvedere"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]
        gr = self.sul_grembiule
        # ---------------- la sinistra fa ombra agli occhi: mano tesa, palmo in giù, il taglio sull'arcata
        ombra = dict(sp="Head", pos=(0.028, 1.622, 0.150), f=(-1.0, -0.10, 0.16), n=(0.0, -1.0, 0.12), polo=(0.9, -0.45, 0.2),
                     dita=0.05, pollice=0.25, allarga=0.0)
        reni = lambda s: dict(sp="Hips", pos=(s * 0.085, 1.005, -0.128), f=(-s * 0.35, -1.0, 0.0), n=(0.0, 0.1, 1.0), polo=(s * 1.0, -0.2, -0.8),
                              dita=0.3, pollice=0.25, allarga=0.0)
        Sx.k(0, **gr("Left")).k(0.8, **gr("Left"))
        Sx.k(1.75, arco=(0.10, 0.0, 0.10), **ombra).k(6.2, **ombra)
        # fra davanti e dietro le mani passano dal fianco (sul_fianco): così il palmo gira dalla parte del corpo
        fi = self.sul_fianco
        # scendendo dalla fronte la mano passa accanto alla spalla, dita in giù e in avanti: l'avambraccio non si torce
        Sx.k(6.5, sp="Hips", pos=(0.24, 1.22, 0.10), f=(-0.5, -0.5, 0.7), n=(-0.5, -0.5, -0.7), polo=(1.0, -0.4, -0.2), dita=0.2,
             pollice=0.25, allarga=0.0)
        Sx.k(6.8, arco=(0.04, 0.0, 0.02), **fi("Left")).k(7.3, arco=(0.06, 0.0, -0.02), **reni(1.0)).k(11.1, **reni(1.0))
        Sx.k(11.65, arco=(0.06, 0, -0.02), **fi("Left")).k(12.2, arco=(0.06, 0, 0.02), **gr("Left")).k(14, **gr("Left"))
        Dx.k(0, **gr("Right")).k(6.35, **gr("Right"))
        Dx.k(6.85, arco=(-0.06, 0, 0.02), **fi("Right")).k(7.35, arco=(-0.06, 0, -0.02), **reni(-1.0)).k(11.2, **reni(-1.0))
        Dx.k(11.75, arco=(-0.06, 0, -0.02), **fi("Right")).k(12.3, arco=(-0.06, 0, 0.02), **gr("Right")).k(14, **gr("Right"))
        # ---------------- il corpo
        def posa(t, china, gira=0.0, lato=0.0, giu=0.0, avanti=0.0, dx=0.0, anca=0.0, modo="io"):
            self.schiena.k(t, (china * G, lato * G, gira * G), modo); self.bacino.k(t, (dx, -giu, avanti), modo); self.bacino_rot.k(t, (0, anca * G, 0), modo)
        posa(0, 0, dx=0.012); posa(0.8, 0, dx=0.012)
        posa(1.8, 5, 6, 0, 0, .015, .01, 3)                     # si protende appena, verso sinistra
        posa(3.3, 6, 13, -2, 0, .02, .02, 3)                    # scorre l'orizzonte: tutto a sinistra…
        posa(5.3, 6, -15, 2, 0, .02, -.02, 3)                   # …e tutto a destra, piano
        posa(6.3, 3, -3, 0, 0, .01, 0, 2)
        posa(7.4, 0, 0, 0, 0, 0, 0, 0)
        posa(8.5, -11, 0, 0, 0, .035, 0, -4)                    # si stira: il bacino avanti, la schiena indietro
        posa(9.5, -12, 2, 1, 0, .038, 0, -4)
        posa(10.5, 0, 0, 0, 0, 0, -.012, 0)
        posa(12.4, 0, dx=-.014); posa(14, 0, dx=0.012)
        # i talloni si alzano appena quando si protende a guardare
        for p in (self.piede["Left"], self.piede["Right"]):
            p.k(1.3, (0, 0, 0, 0, 0)).k(1.9, (0, 0, 0, 0.07, 0)).k(5.6, (0, 0, 0, 0.07, 0)).k(6.3, (0, 0, 0, 0, 0))
        # ---------------- dove guarda: il mare, lontano
        mare = lambda x, y=1.30: (x, y, 30.0)
        g = self.guarda = Traccia(mare(1.0)).k(0.8, mare(1.0)).k(1.8, mare(6.0)).k(3.3, mare(19.0)).k(5.3, mare(-22.0)).k(6.4, mare(-4.0))
        g.k(7.4, mare(0.0)).k(8.5, (0.5, 9.0, 12.0)).k(9.5, (1.0, 9.5, 12.0)).k(10.5, mare(0.0)).k(14, mare(1.0))
        self.guarda_peso = Traccia(0.9)
        # fa di sì, contenta di quel che vede
        self.testa.k(0, (0, 0, 0)).k(10.6, (0, 0, 0)).k(10.85, (0, 9 * G, 0)).k(11.1, (0, -2 * G, 0)).k(11.35, (0, 7 * G, 0)).k(11.65, (0, 0, 0)).k(14, (0, 0, 0))
        self.fiato = 1.5

    def nodi(self):
        return [dict(nome="og_belvedere")]          # nessun oggetto: il gruppo porta solo i dati del gesto

    def dati(self):
        # libera: non tiene niente in mano, se la si tocca si volta e saluta con la mano
        # testa: quando fa ombra agli occhi, e la testa non deve girarsi verso chi gioca (la mano resterebbe a mezz'aria)
        return dict(libera=[[0, 14]], testa=[[1.4, 6.6]])

SCENE = [Belvedere]
