"""La base di ogni scena: i binari (tracce) del corpo e delle mani, con i valori di partenza di una persona in piedi.

Coordinate: spazio del modello (Y in alto, la nonna guarda +Z, la sua sinistra è +X, piedi a Y = 0, metri del modello:
nel gioco il modello è scalato 0,95, quindi 1 m del mondo = 1,0526 qui). MONDO converte.
"""
import numpy as np
from nucleo import *
from posa import G, SOLO_COLLO
from gesti import Traccia, TracciaMano, respiro, onda

SCALA = 0.95
K = 1 / SCALA            # scala dei nodi degli oggetti: così nel mondo hanno la misura con cui sono modellati
def M(*v):
    """metri del mondo → metri del modello"""
    return np.asarray(v[0] if len(v) == 1 else v, float) / SCALA

class Scena:
    nome = "?"; durata = 4.0; ciclo = True
    ossa_solo = None      # per le clip che si sommano a un'altra (saluto, cenno): solo queste ossa, niente bacino
    # dove sta la nonna quando fa questo gesto (serve a chi legge: i numeri veri stanno in mondo.js)
    luogo = None

    def __init__(self, rig):
        self.rig = rig
        self.bacino = Traccia((0, 0, 0)); self.bacino_rot = Traccia((0, 0, 0)); self.schiena = Traccia((0, 0, 0))
        self.testa = Traccia((0, 0, 0)); self.guarda = None; self.guarda_peso = Traccia(0.0)
        self.mano = {"Left": TracciaMano(), "Right": TracciaMano()}
        self.piede = {"Left": Traccia((0, 0, 0, 0, 0)), "Right": Traccia((0, 0, 0, 0, 0))}     # x, y, z, tallone, gira
        self.fiato = 1.0                              # quanto respira (0 = niente)
        self._incolla = {"Left": [], "Right": []}
        self.prepara()

    def incolla(self, lato, peso, fn):
        """la mano segue un oggetto: peso è una Traccia 0..1, fn(t) rende {pos, f, n, ...} nello spazio del modello"""
        self._incolla[lato].append((peso, fn))

    def prepara(self): pass

    # ---- pose pronte per le mani
    def lungo_i_fianchi(self, lato, **kw):
        """la mano giù lungo il fianco, rilassata (incollata al petto: segue il busto)"""
        s = 1.0 if lato == "Left" else -1.0
        return dict(pos=(s * 0.235, 0.80, 0.045), f=(s * 0.10, -1, 0.12), n=(-s, -0.08, 0.05), sp="Spine2", dita=0.32, pollice=0.25, allarga=0.0, **kw)

    def sul_grembiule(self, lato, **kw):
        """le mani raccolte davanti, una sull'altra, sul grembiule"""
        s = 1.0 if lato == "Left" else -1.0
        y = 0.955 if lato == "Left" else 0.94; z = 0.185 if lato == "Left" else 0.17
        return dict(pos=(s * 0.035, y, z), f=(-s * 0.78, -0.52, 0.30), n=(-s * 0.12, -0.25, -1.0), sp="Hips", dita=0.42, pollice=0.3,
                    polo=(s * 1.0, -0.55, -0.45), allarga=0.0, **kw)

    def sul_fianco(self, lato, **kw):
        """la mano di passaggio sul fianco, il palmo verso l'anca: la tappa fra davanti (grembiule, ginocchio) e dietro
        (reni). Senza, il palmo che si volta da avanti a indietro passava di taglio e l'avambraccio si torceva di 180°
        in un fotogramma (orto e belvedere, 10/12)."""
        s = 1.0 if lato == "Left" else -1.0
        return dict(pos=(s * 0.195, 0.93, 0.01), f=(-s * 0.15, -1.0, 0.05), n=(-s * 1.0, 0.05, 0.0), sp="Hips", dita=0.3,
                    pollice=0.25, polo=(s * 1.0, -0.15, -0.55), allarga=0.0, **kw)

    # ---- ciò che la cottura chiede
    def corpo(self, t):
        r = respiro(t) * self.fiato
        sc = self.schiena(t) + np.array([-0.012 * r, 0, 0])
        c = dict(bacino=self.bacino(t), bacino_rot=self.bacino_rot(t), schiena=sc, testa=self.testa(t) + np.array([0, 0.006 * r, 0]),
                 guarda_peso=float(self.guarda_peso(t)[0]),
                 piedi={l: dict(piede=p[:3], tallone=float(p[3]), gira=float(p[4])) for l, p in ((l, self.piede[l](t)) for l in ("Left", "Right"))})
        c["guarda"] = self.guarda(t) if self.guarda is not None else np.array([0.0, 1.5, 3.0])
        return c

    def mani(self, t, S):
        out = {l: self.mano[l](t, S, l) for l in ("Left", "Right")}
        for l, lista in self._incolla.items():
            for peso, fn in lista:
                w = float(peso(t)[0])
                if w <= 0: continue
                for k, v in fn(t).items(): out[l][k] = out[l][k] + (np.asarray(v, float) - out[l][k]) * w
        return out

    def nodi(self): return []          # gli oggetti di scena: [dict(nome, padre, mesh, pos, rot, scala)]
    def dati(self): return {}          # ciò che il gioco deve sapere del gesto (va negli «extras» del gruppo)
