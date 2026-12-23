"""La posa di un fotogramma: dal «che cosa fa» (bacino, schiena, sguardo, mani sugli oggetti, piedi) ai delta delle ossa.

Unità e assi come in nucleo.py. Gli angoli sono in radianti. Le mani si comandano dicendo dove sta il centro del
palmo, dove puntano le dita (f) e dove guarda il palmo (n): il polso, il gomito e la spalla li trova la cinematica
inversa. La torsione fra mano e avambraccio si spartisce lungo il braccio, perché lo scheletro non ha ossa di
torsione e il polso si strizzerebbe come una caramella.
"""
import numpy as np
from nucleo import *

G = np.pi / 180
PESI_SCHIENA = (("Spine", 0.26), ("Spine1", 0.34), ("Spine2", 0.40))
# come si spartiscono collo e testa la rotazione dello sguardo, e quanto può alzarsi o chinarsi il capo rispetto al petto
COLLO_TESTA = (0.6, 0.4)
BECC_SU, BECC_GIU = 28 * G, 45 * G
# le clip che portano solo il collo (Cenno, saluti col braccio) erano tarate quando il collo ne faceva il 35 %
SOLO_COLLO = 0.35 / COLLO_TESTA[0]
# quanto si chiude ogni falange a pugno pieno
FALANGI = (72 * G, 92 * G, 62 * G)

class Stato:
    def __init__(self, rig):
        self.rig = rig; self.D = {}; self.P = {}; self.bacino = rig.PW["Hips"].copy()
        self.torsione = {}                  # lato -> torsione mano-avambraccio di questo fotogramma (rad)

    # ---- corpo: bacino, schiena, collo e testa
    def corpo(self, c):
        r = self.rig; D = self.D
        self.bacino = r.PW["Hips"] + np.asarray(c.get("bacino", (0, 0, 0)), float)
        D["Hips"] = qeul(*c.get("bacino_rot", (0, 0, 0)))
        becc, lato, tors = c.get("schiena", (0, 0, 0))
        for nome, w in PESI_SCHIENA:
            D[nome] = qmul(D[r.padre[nome]], qeul(tors * w, becc * w, lato * w))
        self._posizioni(("Hips", "Spine", "Spine1", "Spine2", "Neck", "LeftShoulder", "RightShoulder"))
        # testa: guarda un punto (peso 0..1), più un movimento suo (imbardata, beccheggio, rollio)
        imb = becc = 0.0
        g = c.get("guarda"); peso = c.get("guarda_peso", 1.0 if g is not None else 0.0)
        if g is not None and peso > 0:
            occhi = self.P["Neck"] + qrot(D["Spine2"], r.PW["Head"] - r.PW["Neck"] + np.array([0, 0.09, 0.08]))
            v = qrot(qinv(D["Spine2"]), np.asarray(g, float) - occhi)
            imb = np.clip(np.arctan2(v[0], v[2]), -70 * G, 70 * G) * peso
            becc = np.clip(-np.arctan2(v[1], np.hypot(v[0], v[2])), -BECC_SU, BECC_GIU) * peso
        e = c.get("testa", (0, 0, 0))
        # il collo fa la parte grossa e la testa il resto, come le vertebre del collo e l'attaccatura del cranio:
        # con la testa che girava quasi tutto da sola la pelle della nuca si stirava e il collo pareva staccato
        n, h = COLLO_TESTA
        D["Neck"] = qmul(D["Spine2"], qeul((imb + e[0]) * n, (becc + e[1]) * n, e[2] * n))
        D["Head"] = qmul(D["Neck"], qeul((imb + e[0]) * h, (becc + e[1]) * h, e[2] * h))
        self._posizioni(("Head",))

    def _posizioni(self, nomi):
        r = self.rig
        for nome in nomi:
            p = r.padre[nome]
            if p is None: self.P[nome] = self.bacino
            else:
                if p not in self.P: self._posizioni((p,))
                self.P[nome] = self.P[p] + qrot(self.D[p], r.PW[nome] - r.PW[p])

    def punto(self, osso, p_riposo):
        """un punto dato in coordinate di riposo e incollato a un osso: dov'è adesso"""
        r = self.rig
        if osso not in self.P: self._posizioni((osso,))
        return self.P[osso] + qrot(self.D[osso], np.asarray(p_riposo, float) - r.PW[osso])

    def direzione(self, osso, v): return qrot(self.D[osso], np.asarray(v, float))

    # ---- un braccio: clavicola, braccio, avambraccio, mano, dita
    def braccio(self, lato, pos, f, n, polo=None, dita=0.25, pollice=None, alza=0.0, sparti=(0.2, 0.55), allarga=0.0, srotola=None):
        """lato 'Left'/'Right'; pos = centro del palmo; f = verso delle dita; n = dove guarda il palmo.
        srotola = (torsione continua, giri da togliere): la dà gesti.cuoci, vedi gesti.srotola()."""
        r = self.rig; D = self.D; m = r.mano[lato]; s = 1.0 if lato == "Left" else -1.0
        sh, ar, fo, ha = lato + "Shoulder", lato + "Arm", lato + "ForeArm", lato + "Hand"
        Dm = qbasi(m["f"], m["n"], f, n)
        polso = np.asarray(pos, float) - qrot(Dm, m["palmo"])
        # clavicola: segue un poco il bersaglio (su e avanti), come fa la spalla vera
        petto = D["Spine2"]
        S0 = self.P[sh] + qrot(petto, r.PW[ar] - r.PW[sh])
        v = qrot(qinv(petto), polso - S0); l1 = np.linalg.norm(r.PW[fo] - r.PW[ar]); l2 = np.linalg.norm(r.PW[ha] - r.PW[fo])
        su = np.clip(v[1] / (l1 + l2), -0.4, 1.0); av = np.clip(v[2] / (l1 + l2), 0.0, 1.0)
        lontano = np.clip((np.linalg.norm(v) - 0.8 * (l1 + l2)) / (0.3 * (l1 + l2)), 0, 1)
        a_su = (su * 16 * G if su > 0 else su * 5 * G) + alza + lontano * 5 * G
        a_av = av * (9 + 10 * lontano) * G
        D[sh] = qmul(petto, qmul(qasse(Z, s * a_su), qasse(Y, -s * a_av)))
        S = self.P[sh] + qrot(D[sh], r.PW[ar] - r.PW[sh]); self.P[ar] = S
        if polo is None: polo = qrot(petto, np.array([s * 0.55, -1.0, -0.35]))
        E, W = due_ossa(S, polso, l1, l2, polo)
        u0 = r.PW[fo] - r.PW[ar]; f0 = r.PW[ha] - r.PW[fo]; asse_f = unita(f0)
        def avambraccio(Da):
            return qmul(qtra(qrot(Da, f0), W - E), Da)
        Da = qmul(qtra(qrot(D[sh], u0), E - S), D[sh])
        Df = avambraccio(Da)
        # torsione fra mano e avambraccio, spartita: un po' al braccio, metà all'avambraccio, il resto al polso
        def tors(Df):
            q = qmul(qinv(Df), Dm)
            if q[3] < 0: q = -q
            return torsione(q, asse_f)
        t = tors(Df)
        self.torsione[lato] = t
        # l'angolo sta fra -180 e 180: passando di là saltava di un giro e braccio e avambraccio, che ne prendono una
        # parte, si rovesciavano in un fotogramma (170° in Sala, Spargi e Ciotola)
        vicino = lambda a, b: a + 2 * np.pi * np.round((b - a) / (2 * np.pi))
        if srotola is not None: t = vicino(t, srotola[0]) - srotola[1]
        Da = qmul(qasse(E - S, sparti[0] * t), Da); Df = avambraccio(Da); resto = tors(Df)
        if srotola is not None: resto = vicino(resto, srotola[0] - sparti[0] * t) - srotola[1]
        Df = qmul(Df, qasse(asse_f, sparti[1] * resto))
        D[ar], D[fo], D[ha] = Da, Df, Dm
        self.P[fo] = E; self.P[ha] = W
        # dita: chiusura 0 (aperte) .. 1 (pugno). Un numero solo o uno per dito (indice, medio, anulare, mignolo)
        ch = (dita,) * 4 if np.isscalar(dita) else tuple(dita)
        for nome, c in zip(DITA[1:], ch):
            b1 = lato + "Hand" + nome + "1"
            fd = unita(r.PW[lato + "Hand" + nome + "2"] - r.PW[b1])
            asse = np.cross(fd, m["n"])
            d = D[ha]
            # le dita si aprono a ventaglio quando la mano è aperta e si stringono quando si chiude
            vent = {"Index": 1.0, "Middle": 0.25, "Ring": -0.5, "Pinky": -1.2}[nome] * allarga * (1 - c)
            d = qmul(d, qasse(m["n"], s * vent))
            for k in range(3):
                d = qmul(d, qasse(asse, FALANGI[k] * c * (0.92 if nome == "Index" else 1.0)))
                D[lato + "Hand" + nome + str(k + 1)] = d
            D[lato + "Hand" + nome + "4"] = d
        # pollice: da disteso lungo l'indice va a chiudersi sopra le altre dita (verso il palmo e verso il mignolo)
        p = float(np.mean(ch)) if pollice is None else float(pollice)
        meta = unita(0.30 * m["f"] - 0.62 * m["t"] + 0.72 * m["n"])
        for k, fr in enumerate((0.42, 0.78, 1.0)):
            b = lato + "HandThumb" + str(k + 1)
            td = unita(r.PW[lato + "HandThumb" + str(k + 2)] - r.PW[b])
            D[b] = qmul(D[ha], qtra(td, unita(td + (meta - td) * min(1.0, fr * p))))
        D[lato + "HandThumb4"] = D[lato + "HandThumb3"]
        return W

    def palmo(self, lato):
        """dove sta adesso il centro del palmo"""
        m = self.rig.mano[lato]
        return self.P[lato + "Hand"] + qrot(self.D[lato + "Hand"], m["palmo"])

    def assi_mano(self, lato):
        m = self.rig.mano[lato]; q = self.D[lato + "Hand"]
        return qrot(q, m["f"]), qrot(q, m["n"]), qrot(q, m["t"])

    # ---- una gamba: il piede resta dove gli si dice (di solito a terra), il ginocchio piega in avanti
    def gamba(self, lato, piede=(0, 0, 0), tallone=0.0, gira=0.0, polo=None):
        r = self.rig; D = self.D; s = 1.0 if lato == "Left" else -1.0
        up, lg, ft, toe = lato + "UpLeg", lato + "Leg", lato + "Foot", lato + "ToeBase"
        anca = self.bacino + qrot(D["Hips"], r.PW[up] - r.PW["Hips"]); self.P[up] = anca
        # tallone alzato: il piede ruota intorno alla punta
        Dp = qmul(qasse(Y, gira), qasse(X, tallone))
        punta = r.PW[toe] + np.asarray(piede, float)
        cav = punta + qrot(Dp, r.PW[ft] - r.PW[toe])
        l1 = np.linalg.norm(r.PW[lg] - r.PW[up]); l2 = np.linalg.norm(r.PW[ft] - r.PW[lg])
        if polo is None: polo = qrot(qasse(Y, gira), np.array([s * 0.12, 0.0, 1.0]))
        K, A = due_ossa(anca, cav, l1, l2, polo)
        Du = qmul(qtra(qrot(D["Hips"], r.PW[lg] - r.PW[up]), K - anca), D["Hips"])
        Dl = qmul(qtra(qrot(Du, r.PW[ft] - r.PW[lg]), A - K), Du)
        D[up], D[lg], D[ft] = Du, Dl, Dp
        self.P[lg] = K; self.P[ft] = A

    def chiudi(self):
        """le ossa che nessuno ha mosso seguono il padre; poi le rotazioni locali per il GLB"""
        r = self.rig
        for nome in r.ordine:
            if nome not in self.D: self.D[nome] = self.D[r.padre[nome]] if r.padre[nome] else QI.copy()
        return r.locali(self.D, self.bacino)
