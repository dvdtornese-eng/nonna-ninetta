"""I gesti di tutti i luoghi: ferma con le mani sul grembiule, mentre parla, e i saluti che si sommano a ciò che sta
facendo: SalutoD e SalutoS alzano un braccio solo (mentre cammina), SalutoT è il saluto intero (lascia il lavoro, si
raddrizza e si volta: quando non ha niente in mano), Cenno è il capo soltanto (quando tiene la corda o il mestolo)."""
from scena import *

class Idle(Scena):
    """in piedi, le mani raccolte sul grembiule: respira, sposta il peso da un piede all'altro, guarda intorno"""
    nome = "Idle"; durata = 9.0
    def prepara(self):
        for l in ("Left", "Right"): self.mano[l].k(0, **self.sul_grembiule(l))
        B = self.bacino; R = self.bacino_rot; S = self.schiena
        B.k(0, (0.012, 0, 0)).k(2.2, (0.020, -0.004, 0)).k(4.5, (-0.016, 0, 0)).k(6.8, (-0.022, -0.004, 0)).k(9, (0.012, 0, 0))
        R.k(0, (0, 0, 1.0 * G)).k(2.2, (2 * G, 0, 1.8 * G)).k(4.5, (0, 0, -1.2 * G)).k(6.8, (-2 * G, 0, -1.8 * G)).k(9, (0, 0, 1.0 * G))
        S.k(0, (1 * G, -1 * G, 0)).k(2.2, (2 * G, -2 * G, 2 * G)).k(4.5, (1 * G, 1 * G, 0)).k(6.8, (2 * G, 2 * G, -2 * G)).k(9, (1 * G, -1 * G, 0))
        self.guarda = Traccia((0.3, 1.5, 3.0)).k(2.2, (1.4, 1.45, 3.0)).k(3.4, (1.5, 1.4, 3.0)).k(4.5, (0.0, 1.5, 3.0)).k(6.8, (-1.3, 1.5, 3.0)).k(7.9, (-1.2, 1.42, 3.0)).k(9, (0.3, 1.5, 3.0))
        self.guarda_peso = Traccia(0.8)

class Parla(Scena):
    """mentre racconta: una mano si apre e offre, poi tutte e due, poi tornano sul grembiule"""
    nome = "Parla"; durata = 6.4
    def prepara(self):
        D, S = self.mano["Right"], self.mano["Left"]
        g = self.sul_grembiule
        offre = lambda s, y=1.10, z=0.36, x=0.20: dict(sp="Spine2", pos=(s * x, y, z), f=(s * 0.25, 0.10, 1), n=(-s * 0.25, 1, -0.1), dita=0.12, pollice=0.0, allarga=0.35, polo=None)
        D.k(0, **g("Right")).k(0.7, arco=(0, 0.03, 0.05), **offre(-1)).k(1.15, **offre(-1, 1.13, 0.39, 0.24)).k(1.6, **offre(-1, 1.09, 0.36, 0.2))
        D.k(2.5, **offre(-1, 1.16, 0.38, 0.26)).k(3.0, **offre(-1, 1.12, 0.36, 0.22)).k(3.6, **offre(-1, 1.18, 0.33, 0.30)).k(4.3, **offre(-1, 1.10, 0.35, 0.2)).k(5.3, arco=(0, 0.02, 0.04), **g("Right")).k(6.4, **g("Right"))
        S.k(0, **g("Left")).k(1.9, **g("Left")).k(2.6, arco=(0, 0.03, 0.05), **offre(1, 1.15, 0.38, 0.25)).k(3.1, **offre(1, 1.11, 0.36, 0.21)).k(3.7, **offre(1, 1.17, 0.33, 0.29)).k(4.4, **offre(1, 1.10, 0.35, 0.2)).k(5.4, arco=(0, 0.02, 0.04), **g("Left")).k(6.4, **g("Left"))
        self.schiena.k(0, (2 * G, 0, 0)).k(0.8, (5 * G, -1 * G, 4 * G)).k(2.6, (6 * G, 0, 0)).k(3.6, (3 * G, 0, -2 * G)).k(5.2, (2 * G, 0, 0)).k(6.4, (2 * G, 0, 0))
        self.testa.k(0, (0, 0, 0)).k(0.8, (0, 6 * G, 2 * G)).k(1.2, (0, 0, 2 * G)).k(1.7, (0, 5 * G, 0)).k(2.6, (0, -2 * G, -3 * G)).k(3.1, (0, 5 * G, -2 * G)).k(3.7, (0, -1 * G, 0)).k(4.4, (0, 4 * G, 0)).k(6.4, (0, 0, 0))
        self.bacino.k(0, (0, 0, 0)).k(2.6, (0.01, -0.006, 0.006)).k(5, (-0.008, 0, 0)).k(6.4, (0, 0, 0))

BRACCIO = lambda l: (l + "Shoulder", l + "Arm", l + "ForeArm", l + "Hand")

class _Saluto(Scena):
    """alza la mano all'altezza del viso, il palmo verso chi guarda, e la muove di qua e di là dal gomito.
    Si somma alla clip che sta andando: porta solo il braccio che saluta, la schiena e il collo."""
    durata = 2.7; ciclo = False; lato = "Right"; intero = False
    def prepara(self):
        l = self.lato; s = 1.0 if l == "Left" else -1.0; m = self.mano[l]
        su = lambda dx, giro: dict(sp="Spine2", pos=(s * (0.33 + dx), 1.50 + 0.02 * abs(dx) * 10, 0.20), f=(s * giro, 1, 0.12), n=(0, -0.1, 1),
                                   dita=0.06, pollice=0.0, allarga=0.7, polo=(s * 0.75, -1, -0.25))
        m.k(0, **self.lungo_i_fianchi(l)).k(0.5, modo="o", arco=(s * 0.10, 0, 0.12), **su(0.0, 0.05))
        for i, t in enumerate((0.78, 1.06, 1.34, 1.62, 1.88)):
            m.k(t, **su(0.075 if i % 2 == 0 else -0.06, 0.42 if i % 2 == 0 else -0.26))
        m.k(2.1, **su(0.0, 0.05)).k(2.7, modo="io", arco=(s * 0.08, 0, 0.10), **self.lungo_i_fianchi(l))
        self.mano["Left" if l == "Right" else "Right"].k(0, **self.lungo_i_fianchi("Left" if l == "Right" else "Right"))
        self.schiena.k(0, (0, 0, 0)).k(0.5, (-2 * G, s * 3 * G, 0)).k(2.1, (-2 * G, s * 3 * G, 0)).k(2.7, (0, 0, 0))
        k = 1.0 if self.intero else SOLO_COLLO       # quando la clip porta solo il collo, la sua parte resta quella di prima
        self.testa.k(0, (0, 0, 0)).k(0.5, (0, -3 * G * k, -s * 5 * G * k)).k(0.9, (0, 4 * G * k, -s * 5 * G * k)).k(1.3, (0, -2 * G * k, -s * 4 * G * k)).k(2.1, (0, 0, -s * 3 * G * k)).k(2.7, (0, 0, 0))
        self.fiato = 0.0
        self.ossa_solo = BRACCIO(l) + ("Spine", "Neck")          # «Spine» prende anche Spine1 e Spine2; la testa la gira il gioco
        if self.intero:
            # tutto il corpo: torna dritta dal gesto che stava facendo. Due passettini sul posto all'inizio e due alla
            # fine: sono i piedi che accompagnano il giro verso chi gioca (il giro lo fa mondo.js, qui non c'è)
            self.ossa_solo = None
            for i, lato in enumerate(("Right", "Left")):
                p = self.piede[lato]; lato_peso = 0.014 if lato == "Right" else -0.014
                for a in (0.04 + 0.2 * i, 1.98 + 0.2 * i):
                    p.k(a, (0, 0, 0, 0, 0)).k(a + 0.13, (0, 0.035, 0, 0.12, 0)).k(a + 0.26, (0, 0, 0, 0, 0))
                    self.bacino.k(a + 0.13, (lato_peso, -0.004, 0))
            self.bacino.k(0.62, (0, 0, 0)).k(1.9, (0, 0, 0)).k(2.6, (0, 0, 0))

class SalutoD(_Saluto): nome = "SalutoD"; lato = "Right"
class SalutoS(_Saluto): nome = "SalutoS"; lato = "Left"
class SalutoT(_Saluto):
    """il saluto intero: lascia quello che fa, si raddrizza, si volta e saluta con la destra. Si usa quando non ha
    niente in mano (gli intervalli «libera» scritti da ogni scena)."""
    nome = "SalutoT"; lato = "Right"; intero = True

class Cenno(Scena):
    """ha le mani occupate: saluta con un cenno del capo e delle spalle, senza lasciare quello che fa"""
    nome = "Cenno"; durata = 1.9; ciclo = False; ossa_solo = ("Neck",)
    def prepara(self):
        for l in ("Left", "Right"): self.mano[l].k(0, **self.lungo_i_fianchi(l))
        k = SOLO_COLLO
        self.testa.k(0, (0, 0, 0)).k(0.32, (0, 30 * G * k, 4 * G * k), "o").k(0.62, (0, -8 * G * k, 4 * G * k)).k(0.95, (0, 20 * G * k, 3 * G * k)).k(1.3, (0, -3 * G * k, 2 * G * k)).k(1.9, (0, 0, 0))
        self.fiato = 0.0

# ---------------------------------------------------------------------------------------------- i giri sul posto
# Il corpo lo gira il gioco (mondo.js, GIRA_U0 e GIRA_U1): qui la clip tiene il corpo dritto e fa girare i piedi al
# contrario finché stanno appoggiati, così nel mondo restano fermi; si spostano solo quando fanno il passo. Il profilo
# del giro è lo stesso nei due posti: se cambia qui, cambia anche là.
GIRA_PROFILO = (0.06, 0.94)

def profilo_giro(u):
    """quanto del giro ha fatto il corpo (0..1) a una frazione u della clip"""
    a, b = GIRA_PROFILO
    x = float(np.clip((u - a) / (b - a), 0.0, 1.0))
    return x * x * x * (x * (6 * x - 15) + 10)

class _Gira(Scena):
    """si gira sul posto a piccoli passi, prima il piede dalla parte del giro. Il bacino, la schiena e la testa
    anticipano un poco il giro, come fa chi si volta; il peso passa sul piede che resta giù a ogni passo.
    passi: (piede, inizio, fine, quanto del giro ha fatto quel piede alla fine del passo), tempi in frazioni della clip."""
    ciclo = False; angolo = 90.0; passi = (); alza = 0.04
    def prepara(self):
        for l in ("Left", "Right"): self.mano[l].k(0, **self.lungo_i_fianchi(l))
        self.fiato = 0.0

    def _passo(self, lato, u):
        """direzione del piede nel mondo (frazione del giro) e quanto è alzato (0..1)"""
        fr, su = 0.0, 0.0
        for l, a, b, f in self.passi:
            if l != lato or u <= a: continue
            if u >= b: fr = f; continue
            x = (u - a) / (b - a); s = x * x * (3 - 2 * x)
            fr = fr + (f - fr) * s; su = np.sin(np.pi * x)
        return fr, su

    def corpo(self, t):
        c = super().corpo(t)
        u = t / self.durata; th = self.angolo * G; Yg = th * profilo_giro(u)
        piedi, sposta = {}, 0.0
        for l in ("Left", "Right"):
            fr, su = self._passo(l, u); rel = fr * th - Yg
            p0 = self.rig.PW[l + "ToeBase"]; ca, sa = np.cos(rel), np.sin(rel)
            p = np.array([p0[0] * ca + p0[2] * sa, 0.0, -p0[0] * sa + p0[2] * ca]) - np.array([p0[0], 0.0, p0[2]])
            p[1] = self.alza * su
            piedi[l] = dict(piede=p, tallone=0.16 * su, gira=rel)
            sposta += (-1.0 if l == "Left" else 1.0) * 0.024 * su          # il peso va sul piede che resta giù
        c["piedi"] = piedi
        anticipo = lambda d: th * (profilo_giro(u + d) - profilo_giro(u))
        c["bacino"] = np.asarray(c["bacino"], float) + np.array([sposta, -0.006 * abs(sposta) / 0.024, 0.0])
        c["bacino_rot"] = np.asarray(c["bacino_rot"], float) + np.array([0.8 * anticipo(0.08), 0.0, 0.0])
        c["schiena"] = np.asarray(c["schiena"], float) + np.array([0.0, 0.0, 0.5 * anticipo(0.14)])
        c["testa"] = np.asarray(c["testa"], float) + np.array([float(np.clip(0.7 * anticipo(0.25), -0.6, 0.6)), 0.0, 0.0])
        return c

def _gira(nome, angolo, durata, passi):
    """una clip di giro a sinistra (angolo > 0) o a destra (angolo < 0): i passi si scrivono per il giro a sinistra"""
    if angolo < 0: passi = tuple(("Right" if l == "Left" else "Left", a, b, f) for l, a, b, f in passi)
    return type(nome, (_Gira,), dict(nome=nome, angolo=float(angolo), durata=durata, passi=passi,
                                    __doc__=f"si gira di {abs(angolo):.0f}° a {'sinistra' if angolo > 0 else 'destra'}, a piccoli passi"))

PASSI_GIRO = {
    45: (1.0, (("Left", 0.08, 0.46, 1.0), ("Right", 0.46, 0.86, 1.0))),
    90: (1.4, (("Left", 0.06, 0.36, 0.6), ("Right", 0.36, 0.67, 1.0), ("Left", 0.67, 0.93, 1.0))),
    135: (1.75, (("Left", 0.05, 0.29, 0.42), ("Right", 0.29, 0.53, 0.78), ("Left", 0.53, 0.76, 1.0), ("Right", 0.76, 0.95, 1.0))),
    180: (2.1, (("Left", 0.04, 0.24, 0.32), ("Right", 0.24, 0.44, 0.6), ("Left", 0.44, 0.64, 0.86), ("Right", 0.64, 0.83, 1.0), ("Left", 0.83, 0.97, 1.0))),
}
GIRI = [_gira("GiraS%d" % a, a, d, p) for a, (d, p) in PASSI_GIRO.items() if a < 180] + \
       [_gira("GiraD%d" % a, -a, d, p) for a, (d, p) in PASSI_GIRO.items() if a < 180] + [_gira("Gira180", 180, *PASSI_GIRO[180])]

SCENE = [Idle, Parla, SalutoD, SalutoS, SalutoT, Cenno] + GIRI
