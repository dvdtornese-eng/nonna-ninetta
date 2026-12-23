"""Le mani che parlano e le reazioni al tocco (solo Godot, entrano con scene_nuove.py).

Festa (battimani), FestaT e Forza sono i gesti di quando si cucina (nonna.festeggia e nonna.sprona).

Dice1-3 portano solo le braccia: il gioco le somma alla camminata o alla posa ferma mentre lei racconta, una per
pagina del fumetto (nonna/mani.gd). Ride, Spavento e Vieni sono saluti diversi dalla mano alzata: la versione senza
suffisso si somma a ciò che fa (braccia, schiena, collo), quella con la T è di tutto il corpo, per quando lascia il
lavoro e si volta (nonna/saluto.gd)."""
from scena import *

BRACCIA = tuple(l + o for l in ("Left", "Right") for o in ("Shoulder", "Arm", "ForeArm", "Hand"))

def _davanti(pos, f, n, dita=0.15, pollice=0.05, allarga=0.3, polo=None):
    """una mano davanti al petto, data a riposo e incollata alla schiena alta: segue il busto che si volta"""
    return dict(sp="Spine2", pos=pos, f=f, n=n, dita=dita, pollice=pollice, allarga=allarga, polo=polo)

def _lato(lato):
    return 1.0 if lato == "Left" else -1.0

# ------------------------------------------------------------------ mentre parla
class _Dice(Scena):
    durata = 3.2; ossa_solo = BRACCIA
    def fianco(self, lato):
        """la mano che non parla sta sul fianco, da nonna"""
        s = _lato(lato)
        return dict(self.sul_fianco(lato), pos=(s * 0.205, 0.975, 0.035), dita=0.35)

class Dice1(_Dice):
    """spiega: la destra offre col palmo in su e batte il tempo, la sinistra resta sul fianco"""
    nome = "Dice1"
    def prepara(self):
        D = self.mano["Right"]
        palmo = lambda x, y, z: _davanti((-x, y, z), (-0.2, 0.12, 1.0), (0.1, 1.0, -0.15))
        for t, x, y, z in ((0, 0.20, 1.07, 0.32), (0.45, 0.23, 1.17, 0.35), (0.8, 0.20, 1.07, 0.33), (1.2, 0.25, 1.15, 0.36),
                           (1.55, 0.22, 1.08, 0.33), (2.2, 0.31, 1.14, 0.31), (2.7, 0.24, 1.09, 0.32), (3.2, 0.20, 1.07, 0.32)):
            D.k(t, **palmo(x, y, z))
        self.mano["Left"].k(0, **self.fianco("Left"))
        self.fiato = 0.0

class Dice2(_Dice):
    """conta sulle dita: la sinistra aperta, l'indice della destra le tocca una dopo l'altra"""
    nome = "Dice2"
    def prepara(self):
        S, D = self.mano["Left"], self.mano["Right"]
        aperta = lambda dy: _davanti((0.09, 1.11 + dy, 0.30), (-0.55, 0.45, 0.70), (-0.35, 0.35, -0.87), dita=0.04, pollice=0.0, allarga=0.8, polo=(0.8, -0.6, -0.2))
        for t, dy in ((0, 0.0), (0.8, 0.012), (1.6, 0.0), (2.4, 0.012), (3.2, 0.0)):
            S.k(t, **aperta(dy))
        punta = lambda x, y, z: _davanti((x, y, z), (0.75, -0.15, 0.55), (0.1, -1.0, 0.0), dita=(0.05, 0.85, 0.9, 0.9), pollice=0.6, allarga=0.0, polo=(-0.8, -0.6, -0.2))
        D.k(0, **punta(-0.11, 1.20, 0.33))
        for i, t in enumerate((0.45, 1.1, 1.75, 2.4)):
            D.k(t, **punta(-0.075 + 0.02 * i, 1.165 - 0.012 * i, 0.31)).k(t + 0.3, **punta(-0.11, 1.205 - 0.01 * i, 0.33))
        D.k(3.2, **punta(-0.11, 1.20, 0.33))
        self.fiato = 0.0

class Dice3(_Dice):
    """«grande così»: le due mani di fronte, si allargano, si stringono e scuotono appena"""
    nome = "Dice3"
    def prepara(self):
        for l in ("Left", "Right"):
            s = _lato(l)
            largo = lambda x, y, z: _davanti((s * x, y, z), (s * 0.12, 0.2, 1.0), (-s, 0.12, -0.05), dita=0.22, pollice=0.1, allarga=0.25, polo=(s * 0.8, -0.65, -0.3))
            for t, x, y, z in ((0, 0.14, 1.08, 0.31), (0.6, 0.27, 1.13, 0.34), (1.15, 0.29, 1.12, 0.34), (1.7, 0.12, 1.10, 0.32),
                               (2.05, 0.15, 1.16, 0.33), (2.4, 0.13, 1.10, 0.32), (2.75, 0.16, 1.15, 0.33), (3.2, 0.14, 1.08, 0.31)):
                self.mano[l].k(t, **largo(x, y, z))
        self.fiato = 0.0

# ------------------------------------------------------------------ reazioni al tocco
class _Reazione(Scena):
    durata = 2.6; ciclo = False; intero = False
    def pronta(self):
        """dopo le chiavi: la versione che si somma porta solo braccia, schiena e collo"""
        self.fiato = 0.0
        self.ossa_solo = None if self.intero else BRACCIA + ("Spine", "Neck")

class Ride(_Reazione):
    """ride: la destra sul petto, la sinistra sul fianco, le spalle che sussultano e il capo un poco indietro"""
    nome = "Ride"
    def prepara(self):
        D, S = self.mano["Right"], self.mano["Left"]
        giu = self.lungo_i_fianchi
        petto = lambda dy: _davanti((-0.035, 1.17 + dy, 0.19), (0.92, 0.38, 0.1), (0.0, -0.1, -1.0), dita=0.12, pollice=0.05, allarga=0.3, polo=(-0.85, -0.55, -0.15))
        fianco = dict(self.sul_fianco("Left"), pos=(0.205, 0.975, 0.035), dita=0.35)
        D.k(0, **giu("Right")).k(0.45, arco=(-0.05, 0, 0.1), **petto(0))
        S.k(0, **giu("Left")).k(0.5, arco=(0.06, 0, 0.02), **fianco).k(2.0, **fianco).k(2.6, **giu("Left"))
        for i in range(6):
            D.k(0.65 + 0.2 * i, **petto(0.022 if i % 2 == 0 else -0.004))
        D.k(2.0, **petto(0)).k(2.6, arco=(-0.05, 0, 0.1), **giu("Right"))
        self.schiena.k(0, (0, 0, 0)).k(0.45, (-4 * G, 0, 0))
        for i in range(6):
            self.schiena.k(0.6 + 0.2 * i, ((-8 if i % 2 == 0 else -2) * G, 0, 0))
        self.schiena.k(2.0, (2 * G, 0, 0)).k(2.6, (0, 0, 0))
        self.testa.k(0, (0, 0, 0)).k(0.55, (0, -11 * G, 5 * G)).k(1.0, (0, -6 * G, 4 * G)).k(1.4, (0, -10 * G, 3 * G)).k(2.0, (0, 3 * G, 0)).k(2.6, (0, 0, 0))
        self.pronta()

class Spavento(_Reazione):
    """«mi hai fatto spaventare!»: le mani di colpo al petto, si tira indietro, poi butta fuori il fiato e le apre"""
    nome = "Spavento"
    def prepara(self):
        for l in ("Left", "Right"):
            s = _lato(l); m = self.mano[l]
            petto = _davanti((s * 0.085, 1.18, 0.20), (-s * 0.45, 0.88, 0.1), (-s * 0.1, -0.1, -1.0), dita=0.1, pollice=0.0, allarga=0.6, polo=(s * 0.8, -0.65, -0.1))
            aperta = _davanti((s * 0.27, 1.02, 0.29), (s * 0.3, -0.05, 1.0), (-s * 0.15, 1.0, -0.1), dita=0.14, pollice=0.05, allarga=0.4, polo=(s * 0.8, -0.6, -0.4))
            m.k(0, **self.lungo_i_fianchi(l)).k(0.34, modo="o", arco=(s * 0.07, 0, 0.1), **petto).k(1.1, **petto)
            m.k(1.6, **aperta).k(1.95, **aperta).k(2.6, **self.lungo_i_fianchi(l))
        self.schiena.k(0, (0, 0, 0)).k(0.34, (-9 * G, 0, 0), "o").k(1.0, (-5 * G, 0, 0)).k(1.55, (5 * G, 0, 0)).k(2.6, (0, 0, 0))
        self.testa.k(0, (0, 0, 0)).k(0.34, (0, -10 * G, 0), "o").k(1.0, (0, -4 * G, 0)).k(1.4, (0, 6 * G, 5 * G)).k(1.75, (0, 0, -4 * G)).k(2.1, (0, 4 * G, 2 * G)).k(2.6, (0, 0, 0))
        self.pronta()

class Vieni(_Reazione):
    """«vieni, vieni»: la destra avanti col palmo in giù, le dita che richiamano tre volte"""
    nome = "Vieni"
    def prepara(self):
        D, S = self.mano["Right"], self.mano["Left"]
        su = _davanti((-0.19, 1.24, 0.37), (-0.05, 0.45, 0.9), (0.0, -0.9, 0.45), dita=0.05, pollice=0.0, allarga=0.3, polo=(-0.8, -0.65, -0.15))
        giu = dict(su, pos=(-0.19, 1.19, 0.36), f=(-0.05, -0.55, 0.83), n=(0.0, -0.83, -0.55), dita=0.75, pollice=0.3, allarga=0.0)
        D.k(0, **self.lungo_i_fianchi("Right")).k(0.45, arco=(-0.07, 0, 0.1), **su)
        for i in range(3):
            D.k(0.7 + 0.44 * i, **giu).k(0.92 + 0.44 * i, **su)
        D.k(2.1, **su).k(2.6, arco=(-0.06, 0, 0.08), **self.lungo_i_fianchi("Right"))
        fianco = dict(self.sul_fianco("Left"), pos=(0.205, 0.975, 0.035), dita=0.35)
        S.k(0, **self.lungo_i_fianchi("Left")).k(0.5, arco=(0.06, 0, 0.02), **fianco).k(2.0, **fianco).k(2.6, **self.lungo_i_fianchi("Left"))
        self.schiena.k(0, (0, 0, 0)).k(0.45, (5 * G, -3 * G, 0)).k(2.1, (5 * G, -3 * G, 0)).k(2.6, (0, 0, 0))
        self.testa.k(0, (0, 0, 0))
        for i in range(3):
            self.testa.k(0.7 + 0.44 * i, (-4 * G, 6 * G, 6 * G)).k(0.92 + 0.44 * i, (-2 * G, 0, 5 * G))
        self.testa.k(2.6, (0, 0, 0))
        self.pronta()

class RideT(Ride): nome = "RideT"; intero = True
class SpaventoT(Spavento): nome = "SpaventoT"; intero = True
class VieniT(Vieni): nome = "VieniT"; intero = True

# ------------------------------------------------------------------ in cucina: a ricetta finita e quando sprona
class Festa(_Reazione):
    """«brava, brava!»: batte le mani quattro volte davanti al petto, poi le alza aperte, contenta"""
    nome = "Festa"; durata = 3.0
    def prepara(self):
        for l in ("Left", "Right"):
            s = _lato(l); m = self.mano[l]
            def batte(x, y=1.24, s=s):
                return _davanti((s * x, y, 0.29), (-s * 0.12, 0.8, 0.6), (-s, 0.0, 0.05), dita=0.05, pollice=0.05, allarga=0.1, polo=(s * 0.85, -0.55, -0.2))
            su = _davanti((s * 0.28, 1.56, 0.19), (s * 0.22, 1.0, 0.12), (-s * 0.15, -0.05, 1.0), dita=0.04, pollice=0.0, allarga=0.75, polo=(s * 0.9, -0.45, -0.15))
            m.k(0, **self.lungo_i_fianchi(l)).k(0.4, arco=(s * 0.08, 0, 0.1), **batte(0.09))
            for i in range(4):
                m.k(0.55 + 0.32 * i, **batte(-0.022)).k(0.71 + 0.32 * i, **batte(0.09))  # il polso resta 4 cm più fuori
            m.k(2.0, **su).k(2.4, **su).k(3.0, arco=(s * 0.09, 0, 0.06), **self.lungo_i_fianchi(l))
        self.schiena.k(0, (0, 0, 0)).k(0.45, (4 * G, 0, 0)).k(1.7, (3 * G, 0, 0)).k(2.1, (-5 * G, 0, 0)).k(3.0, (0, 0, 0))
        self.testa.k(0, (0, 0, 0))
        for i in range(4):
            self.testa.k(0.55 + 0.32 * i, (0, 5 * G, (4 if i % 2 == 0 else -4) * G)).k(0.71 + 0.32 * i, (0, 0, 0))
        self.testa.k(2.05, (0, -10 * G, 0)).k(2.4, (0, -8 * G, 3 * G)).k(3.0, (0, 0, 0))
        self.pronta()

class Forza(_Reazione):
    """«forza, che ci siamo!»: il pugno destro alzato all'altezza del viso che spinge in su due volte, la sinistra sul
    fianco, il capo che fa sì (basso fra fianco e petto non si leggeva, 23/12)"""
    nome = "Forza"; durata = 2.2
    def prepara(self):
        D, S = self.mano["Right"], self.mano["Left"]
        def pugno(y, x, z):
            return _davanti((x, y, z), (0.12, 1.0, 0.18), (0.75, -0.05, -0.65), dita=0.95, pollice=0.75, allarga=0.0, polo=(-0.75, -0.75, 0.05))
        giu, su = (1.33, -0.25, 0.26), (1.52, -0.29, 0.24)
        D.k(0, **self.lungo_i_fianchi("Right")).k(0.45, arco=(-0.1, 0, 0.14), **pugno(*giu))
        for i in range(2):
            D.k(0.68 + 0.5 * i, **pugno(*su)).k(0.93 + 0.5 * i, **pugno(*giu))
        D.k(1.72, **pugno(*giu)).k(2.2, arco=(-0.09, 0, 0.12), **self.lungo_i_fianchi("Right"))
        fianco = dict(self.sul_fianco("Left"), pos=(0.205, 0.975, 0.035), dita=0.35)
        S.k(0, **self.lungo_i_fianchi("Left")).k(0.5, arco=(0.06, 0, 0.02), **fianco).k(1.7, **fianco).k(2.2, **self.lungo_i_fianchi("Left"))
        self.schiena.k(0, (0, 0, 0)).k(0.45, (4 * G, 3 * G, 0)).k(1.7, (4 * G, 2 * G, 0)).k(2.2, (0, 0, 0))
        self.testa.k(0, (0, 0, 0))
        for i in range(2):
            self.testa.k(0.68 + 0.5 * i, (0, -5 * G, 0)).k(0.93 + 0.5 * i, (0, 9 * G, 0))
        self.testa.k(2.2, (0, 0, 0))
        self.pronta()

class FestaT(Festa): nome = "FestaT"; intero = True

PARLANDO = [Dice1, Dice2, Dice3]
REAZIONI = [Ride, Spavento, Vieni, RideT, SpaventoT, VieniT, Festa, Forza, FestaT]
