"""Prendere e posare: un oggetto di scena sta fermo finché una mano non lo prende, la segue, e resta dove la mano lo lascia.

Si usa così (vedi scene_sala.py):

    b = Oggetto("og_bicchiere", pos)
    b.prendi("Right", 2.0, 4.3, MANO)          # MANO = il bersaglio della mano (pos, f, n) nell'istante della presa

Fra le due chiavi la mano deve fermarsi un attimo nel punto di presa (e in quello in cui lascia): la cottura liscia i
bersagli delle mani, e una mano che passa senza fermarsi non è dove dice il bersaglio. `controlla.py` misura quanto
il palmo vero si allontana dal bersaglio negli istanti di contatto.
"""
from scena import *

def mano_porta(mano, p0, q0, p1, q1):
    """dove va la mano (pos, f, n) quando l'oggetto che stringe passa dalla posa (p0, q0) alla posa (p1, q1)"""
    d = qmul(np.asarray(q1, float), qinv(np.asarray(q0, float)))
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    return dict(mano, pos=p1 + qrot(d, np.asarray(mano["pos"], float) - p0), f=qrot(d, mano["f"]), n=qrot(d, mano["n"]))

def presa_di_lato(centro, verso, raggio, lato="Right", alto=0.0):
    """la mano chiusa intorno a un oggetto tondo e dritto (bicchiere, brocca, barattolo): il palmo contro il fianco
    vicino, guarda lungo «verso» (orizzontale, dalla mano all'oggetto); le dita girano intorno dal lato del pollice
    opposto (la destra verso sinistra)"""
    d = unita(np.array([verso[0], 0.0, verso[2]]))
    s = 1.0 if lato == "Right" else -1.0
    f = s * np.array([d[2], 0.0, -d[0]])
    return dict(pos=np.asarray(centro, float) + (0, alto, 0) - d * (raggio + 0.014), f=f, n=d)


_F0, _N0 = np.array([0.0, 0, 1]), np.array([0.0, 1, 0])

def mescola(a, b, w):
    """fra due bersagli di una mano: la posizione in linea, il verso (dita e palmo) girato come un tutt'uno"""
    if w <= 0: return a
    out = dict(a)
    for k in ("pos", "polo", "dita", "pollice", "allarga"):
        if k in b: out[k] = a[k] + (np.asarray(b[k], float) - a[k]) * w
    Q = qslerp(qbasi(_F0, _N0, a["f"], a["n"]), qbasi(_F0, _N0, b["f"], b["n"]), w)
    out["f"], out["n"] = qrot(Q, _F0), qrot(Q, _N0)
    return out

def finestra(t, a, b, rampa=0.25):
    """0 fuori da [a, b], 1 dentro, con le rampe ai bordi (addolcite)"""
    u = min(1.0, max(0.0, (t - a) / rampa), max(0.0, (b - t) / rampa))
    return u * u * (3 - 2 * u)


class Oggetto:
    """un oggetto di scena: fermo, oppure in mano. scala: una Traccia (3 valori) per farlo sparire o comparire"""
    def __init__(self, nodo, pos, rot=QI, scala=(K, K, K)):
        self.nodo = nodo
        self.fermo = [(-1.0, np.asarray(pos, float), np.asarray(rot, float))]
        self.prese = []
        self.scala = Traccia(np.asarray(scala, float))

    def dove(self, t):
        """dov'è quando nessuno lo tiene: l'ultima posa in cui è stato lasciato prima di t"""
        p, q = self.fermo[0][1], self.fermo[0][2]
        for tt, pp, qq in self.fermo:
            if tt <= t: p, q = pp, qq
        return p, q

    def prendi(self, lato, t0, t1, mano, posa=None):
        """la mano «lato» lo stringe da t0 a t1. mano = il suo bersaglio (pos, f, n) a t0. A t1 lo lascia in posa =
        (pos, rot): la mano a t1 deve stare in mano_porta(mano, posa di prima, posa). Senza posa torna dov'era."""
        p0, q0 = self.dove(t0)
        self.prese.append((lato, float(t0), float(t1), dict(mano), p0, q0))
        p1, q1 = posa if posa is not None else (p0, q0)
        self.fermo.append((float(t1), np.asarray(p1, float), np.asarray(q1, float)))
        self.fermo.sort(key=lambda c: c[0])
        return self

    def sposta(self, t, pos, rot=None):
        """da t sta fermo qui (per farlo cadere, scivolare, o metterlo a posto mentre è nascosto)"""
        self.fermo.append((float(t), np.asarray(pos, float), np.asarray(self.dove(t)[1] if rot is None else rot, float)))
        self.fermo.sort(key=lambda c: c[0])
        return self

    def __call__(self, t, S):
        for lato, t0, t1, mano, p0, q0 in self.prese:
            if t0 <= t < t1:
                f, n, _ = S.assi_mano(lato)
                g = qbasi(mano["f"], mano["n"], f, n)
                return S.palmo(lato) + qrot(g, p0 - np.asarray(mano["pos"], float)), qmul(g, q0), self.scala(t)
        p, q = self.dove(t)
        return p, q, self.scala(t)

    def segui(self, bers, t, lato=None):
        """dove sarebbe l'oggetto se la mano fosse proprio nel bersaglio «bers» (serve all'altra mano, prima della
        cinematica inversa); None se a t nessuna mano lo tiene"""
        for l, t0, t1, mano, p0, q0 in self.prese:
            if t0 <= t < t1 and (lato is None or l == lato):
                g = qbasi(mano["f"], mano["n"], bers["f"], bers["n"])
                return np.asarray(bers["pos"], float) + qrot(g, p0 - np.asarray(mano["pos"], float)), qmul(g, q0)
        return None

    def contatti(self):
        """[(lato, t0, t1, pos del bersaglio a t0)]: quando la mano deve essere proprio lì (lo legge controlla.py)"""
        return [(lato, t0, t1) for lato, t0, t1, *_ in self.prese]
