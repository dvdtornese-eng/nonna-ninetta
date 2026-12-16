"""Scena di prova: pose ferme per controllare gli assi delle mani, la schiena, le gambe. Non va nel gioco."""
from scena import *

class Prova(Scena):
    nome = "Prova"; durata = 8.0; ciclo = False
    def prepara(self):
        for l, s in (("Left", 1), ("Right", -1)):
            m = self.mano[l]
            m.k(0, **self.lungo_i_fianchi(l))
            m.k(1, sp=None, pos=(s * 0.18, 1.10, 0.42), f=(0, 0, 1), n=(0, -1, 0), dita=0.0, pollice=0.0)      # avanti, palmi in giù
            m.k(2, pos=(s * 0.18, 1.10, 0.42), f=(0, 0, 1), n=(0, 1, 0), dita=0.0)                              # palmi in su
            m.k(3, pos=(s * 0.12, 1.15, 0.40), f=(0, 0.3, 1), n=(-s, 0, 0), dita=1.0)                           # pugni, palmi uno verso l'altro
            m.k(4, **self.sul_grembiule(l))
            m.k(5, sp=None, pos=(s * 0.16, 0.45, 0.42), f=(0, -0.8, 0.6), n=(0, -0.6, -0.8), dita=0.5)          # giù verso terra
            m.k(6, **self.lungo_i_fianchi(l))
            m.k(7, sp=None, pos=(s * 0.22, 1.62, 0.25), f=(0, 1, 0.2), n=(0, 0, 1), dita=0.0, allarga=0.5)     # mani in alto, palmi avanti
            m.k(8, **self.lungo_i_fianchi(l))
        self.bacino.k(4, (0, 0, 0)).k(5, (0, -0.30, -0.16)).k(6, (0, 0, 0))
        self.schiena.k(4, (0, 0, 0)).k(5, (55 * G, 0, 0)).k(6, (0, 0, 0)).k(7, (-6 * G, 0, 25 * G)).k(8, (0, 0, 0))
        self.bacino_rot.k(4, (0, 0, 0)).k(5, (0, 22 * G, 0)).k(6, (0, 0, 0))
