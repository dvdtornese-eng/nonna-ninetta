"""I gesti del focolare oltre al mescolare (solo Godot, entrano con scene_nuove.py): assaggiare e salare, friggere con
la schiumarola (le pittule dall'olio al piatto) e versare dalla brocca nella pentola mentre mescola. Più le mani che
parlano con la sola sinistra, per quando la destra ha da fare. Dove serve un appoggio c'è uno sgabello alla sua
sinistra, che si vede solo mentre fa quel gesto."""
from scena import *
from prese import Oggetto, mano_porta
from scene_focolare import PENTOLA, BRODO, MANO0, PRESA0, ASSE0, ROT0, PALETTA0, LUNGO, impugna, giro
from scene_impasto import NIENTE, DAVANTI, dati_di
import maglie_atti as A

MIRA = [round(float(v), 4) for v in M(-0.05, 1.15, 0.30)]
pugno = dict(sp=None, polo=(-0.9, -0.45, -0.3), dita=0.86, pollice=0.8, allarga=0.0)
aperta = dict(sp=None, polo=(-0.9, -0.45, -0.3), dita=0.22, pollice=0.1, allarga=0.2)
VIA = MANO0["pos"] - 0.07 * MANO0["n"] + (0, 0.04, -0.03)
SGABELLO = np.array((0.37, 0.0, 0.22))
ALTO_SGABELLO = 0.80                                   # metri del mondo


def posa(sc, t, china, gira=0.0, lato=0.0, giu=0.0, avanti=0.0, dx=0.0, anca=0.0, imb=0.0):
    sc.schiena.k(t, (china * G, lato * G, gira * G)); sc.bacino.k(t, (dx, -giu, avanti)); sc.bacino_rot.k(t, (imb * G, anca * G, 0))


class Assaggia(Scena):
    nome = "Assaggia"; durata = 10.0; luogo = "focolare"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        Dx.k(0, **gr("Right")).k(0.4, **gr("Right"))
        Dx.k(1.1, arco=(-0.08, 0.03, 0.02), **dict(MANO0, pos=VIA), **aperta)
        Dx.k(1.35, **MANO0, **dict(aperta, dita=0.3)).k(1.5, **MANO0, **pugno)
        presa, asse = giro(2.2)
        Dx.k(2.05, **impugna(presa + (0.01, 0.15, -0.03), unita(asse + (-0.25, 0, 0.05)), (0.3, 0.1, 0.95)), **pugno)
        di_traverso = unita((-0.95, -0.04, 0.31))
        def alla_bocca(paletta, osso, verso=di_traverso):
            m = impugna(np.asarray(paletta, float) + LUNGO * verso, verso, (0.0, 1.0, 0.0))
            return dict(m, sp=osso, polo=(-0.6, -0.75, 0.1), dita=0.86, pollice=0.8, allarga=0.0)
        soffia = alla_bocca((0.005, 1.45, 0.30), "Spine2"); beve = alla_bocca((0.0, 1.476, 0.146), "Head")
        # mentre ci pensa il manico sale un poco: in piano il polso stava a 82 gradi
        pensa = alla_bocca((-0.02, 1.33, 0.30), "Spine2", unita((-0.9, 0.42, 0.1)))
        Dx.k(2.75, arco=(-0.03, 0.02, 0.05), **soffia).k(4.0, **soffia).k(4.45, **beve).k(5.1, **beve).k(5.6, **pensa).k(6.3, **pensa)
        Dx.k(7.0, arco=(0, 0.03, 0.04), **impugna(presa + (0, 0.13, -0.02), asse, (0.3, 0.05, 0.95)), **pugno)
        Dx.k(7.45, **MANO0, **pugno).k(7.65, **MANO0, **pugno).k(7.8, **MANO0, **dict(aperta, dita=0.3))
        Dx.k(8.2, **dict(MANO0, pos=VIA), **aperta).k(8.9, arco=(-0.05, 0, 0), **gr("Right")).k(10, **gr("Right"))
        # la sinistra a coppa sotto il mestolo, poi il pizzico di sale dalla tasca del grembiule sopra la pentola
        coppa = dict(sp="Spine2", f=(-0.78, 0.08, 0.62), n=(0.05, 0.96, -0.28), polo=(0.75, -0.65, 0.0), dita=0.38, pollice=0.3, allarga=0.0)
        tasca = dict(sp="Hips", pos=(0.105, 0.915, 0.185), f=(-0.25, -0.95, 0.1), n=(-0.05, -0.1, -1.0), dita=0.85, pollice=0.7, allarga=0.0, polo=(0.9, -0.3, -0.45))
        sale = dict(sp=None, f=(-0.45, -0.5, 0.74), n=(-0.15, -0.85, -0.5), polo=(0.9, -0.35, -0.2), allarga=0.0)
        Sx.k(0, **gr("Left")).k(1.9, **gr("Left")).k(2.75, arco=(0.08, -0.03, 0.08), pos=(0.015, 1.36, 0.29), **coppa).k(4.0, pos=(0.015, 1.36, 0.29), **coppa)
        Sx.k(4.45, pos=(0.03, 1.385, 0.19), **coppa).k(5.1, pos=(0.03, 1.385, 0.19), **coppa).k(5.6, pos=(0.02, 1.25, 0.28), **coppa)
        Sx.k(6.5, arco=(0.05, 0, 0.03), **tasca).k(6.9, **tasca)
        sopra = PENTOLA + (0.085, M(0.99), -0.075)
        for i, t in enumerate(np.arange(7.7, 8.85, 0.16)):
            Sx.k(t, "l" if i else "io", arco=None, pos=sopra + (0.014 * (i % 2) - 0.007, 0.006 * (i % 2), 0.01 * np.sin(i * 2.1)),
                 dita=0.58 if i % 2 else 0.76, pollice=0.45 if i % 2 else 0.68, **sale)
        Sx.k(9.6, arco=(0.06, 0, 0.04), **gr("Left")).k(10, **gr("Left"))
        china_ = (34, -5, -2, .04, -.04, -.01, 20)
        girata = dict(gira=-36, dx=-.035, avanti=-.03, imb=-46)
        posa(self, 0, 0); posa(self, 0.4, 0); posa(self, 1.35, *china_); posa(self, 1.9, *china_)
        posa(self, 2.75, 7, anca=2, **girata); posa(self, 3.2, 11, anca=3, **girata); posa(self, 3.45, 7, anca=2, **girata)
        posa(self, 3.7, 11, anca=3, **girata); posa(self, 4.0, 6, anca=2, **girata)
        posa(self, 4.45, 1, anca=-1, **girata); posa(self, 5.1, 1, anca=-1, **girata); posa(self, 5.6, 3, lato=2, **girata); posa(self, 6.2, 3, **girata)
        posa(self, 7.0, *china_); posa(self, 8.8, 30, -3, 0, .035, -.035, 0, 18); posa(self, 9.6, 0); posa(self, 10, 0)
        pd, ps = self.piede["Right"], self.piede["Left"]
        aperto = (-0.075, 0, -0.10, 0, -62 * G); perno = (0.0, 0, 0.0, 0, -24 * G)
        pd.k(2.0, (0, 0, 0, 0, 0)).k(2.2, (-0.04, 0.05, -0.05, 0.1, -35 * G)).k(2.42, aperto).k(6.2, aperto).k(6.42, (-0.04, 0.05, -0.05, 0.1, -30 * G)).k(6.64, (0, 0, 0, 0, 0))
        ps.k(2.35, (0, 0, 0, 0, 0)).k(2.55, (0, 0, 0, 0.1, -12 * G)).k(2.75, perno).k(6.5, perno).k(6.7, (0, 0, 0, 0.1, -12 * G)).k(6.9, (0, 0, 0, 0, 0))
        in_pentola = BRODO + (0, 0.02, 0)
        g = self.guarda = Traccia(DAVANTI).k(0.3, DAVANTI).k(1.1, in_pentola).k(9.0, in_pentola).k(9.7, DAVANTI).k(10, DAVANTI)
        self.guarda_peso = Traccia(1.0).k(2.0, 1).k(2.6, 0).k(6.3, 0).k(6.9, 1).k(10, 1)
        te = self.testa.k(0, (0, 0, 0)).k(2.0, (0, 0, 0)).k(2.7, (-4 * G, 20 * G, 0)).k(3.0, (-4 * G, 20 * G, 0))
        te.k(3.2, (-4 * G, 26 * G, 0)).k(3.45, (-4 * G, 20 * G, 0)).k(3.7, (-4 * G, 26 * G, 0)).k(4.0, (-4 * G, 19 * G, 0))          # soffia
        te.k(4.4, (0, -6 * G, 0)).k(5.1, (0, -6 * G, 0))                                                                            # assaggia
        te.k(5.55, (-22 * G, -12 * G, 9 * G)).k(5.8, (-22 * G, -12 * G, 9 * G)).k(6.0, (-10 * G, -8 * G, -7 * G)).k(6.3, (-18 * G, -9 * G, 6 * G)).k(6.9, (0, 0, 0))
        te.k(9.0, (0, 0, 0)).k(9.2, (0, 9 * G, 0)).k(9.4, (0, -1 * G, 0)).k(9.6, (0, 6 * G, 0)).k(9.85, (0, 0, 0)).k(10, (0, 0, 0))     # ora sì
        self.fiato = 1.1
        self.in_mano = Traccia(0.0).k(1.38, 0).k(1.5, 1).k(7.55, 1).k(7.65, 0).k(10, 0)

    def oggetti(self, t, S):
        f, n, _ = S.assi_mano("Right")
        gira = qbasi(MANO0["f"], MANO0["n"], f, n)
        pos = S.palmo("Right") + qrot(gira, PRESA0 - MANO0["pos"])
        w = float(self.in_mano(t)[0])
        return {"og_mestolo": (PRESA0 + (pos - PRESA0) * w, qslerp(ROT0, qmul(gira, ROT0), w), (K, K, K))}

    def dati(self): return dati_di(self.nome, [[0, 1.0], [8.9, 10]], [[2.4, 6.8]], MIRA)


# ------------------------------------------------------------------ friggere
PIATTO0 = SGABELLO + (0, float(M(ALTO_SGABELLO)), 0)
PIATTO_SU = np.array((0.17, 0.90, 0.37))                                      # il piatto di fianco, senza coprire la pentola
OLIO = np.array((PALETTA0[0], BRODO[1] - 0.045, PALETTA0[2]))
FUORI_ = OLIO + (0, 0.15, -0.02)                  # la schiumarola esce appena sopra l'orlo: più su il manico le andava al viso
SUL_PIATTO = PIATTO_SU + (-0.05, 0.075, 0.0)
CICLI = (2.3, 5.7)
SPOSTO = (np.array((-0.022, 0.012, 0.012)), np.array((0.030, 0.012, -0.022)))  # dove cadono le due manciate

class Friggi(Scena):
    nome = "Friggi"; durata = 11.0; luogo = "focolare"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        # ---- la sinistra: prende il piatto dallo sgabello, lo porta di fianco alla pentola, lo riporta
        # sotto l'orlo dalla sua parte, le dita in avanti, un filo in basso e verso il centro: sono la prosecuzione
        # dell'avambraccio (con le dita dritte in avanti il polso stava a 100 gradi, 23/12)
        verso = np.array((0.0, 0.0, -1.0))
        dita_ = unita((-0.32, -0.34, 0.88)); palmo_ = unita(Y - dita_ * dita_[1])
        def orlo(c, **kw):
            d = dict(sp=None, pos=np.asarray(c, float) + verso * 0.118 * K + (0, -0.004, 0), f=dita_, n=palmo_,
                     polo=(0.9, -0.3, -0.45), dita=0.25, pollice=0.3, allarga=0.0)
            d.update(kw); return d
        self.piatto = Oggetto("og_piatto_fritto", PIATTO0, scala=(K, K, K))
        self.piatto.prendi("Left", 1.0, 10.1, orlo(PIATTO0), (PIATTO0, QI))
        Sx.k(0, **gr("Left")).k(0.3, **gr("Left")).k(0.85, arco=(0.06, 0.05, 0), **orlo(PIATTO0 + (0, 0.05, 0), dita=0.1)).k(1.0, **orlo(PIATTO0)).k(1.1, **orlo(PIATTO0))
        Sx.k(1.9, arco=(0.03, 0.06, 0), **orlo(PIATTO_SU)).k(9.2, **orlo(PIATTO_SU)).k(9.95, arco=(0.03, 0.06, 0), **orlo(PIATTO0)).k(10.1, **orlo(PIATTO0))
        Sx.k(10.3, **orlo(PIATTO0 + (0, 0.05, 0), dita=0.1)).k(10.8, **gr("Left")).k(11, **gr("Left"))
        # ---- la destra: la schiumarola pesca, scola, scuote e rovescia nel piatto
        def alla(testa, rovescia=0.0, cala=0.0, gira=0.0):
            q = qasse(ASSE0, rovescia)                                        # ruota intorno al manico
            if cala: q = qmul(qasse(unita(np.cross(qrot(q, ASSE0), Y)), -cala), q)      # il manico più coricato
            q = qmul(qasse(Y, gira), q)                                       # e girato intorno alla paletta
            # il perno è la paletta: coricando il manico scende la mano e la paletta resta dov'è
            return dict(pos=np.asarray(testa, float) + qrot(q, MANO0["pos"] - PALETTA0), f=qrot(q, MANO0["f"]), n=qrot(q, MANO0["n"]))
        Dx.k(0, **gr("Right")).k(0.8, **gr("Right"))
        # a metà strada le dita in basso e in avanti: passando dal grembiule al manico la mano non si piega indietro
        passando = dict(pos=np.array((-0.25, 0.95, 0.27)), f=unita((0.2, -0.55, 0.8)), n=unita((0.95, 0.1, -0.2)))
        Dx.k(1.12, **passando, **aperta)
        Dx.k(1.45, **dict(alla(PALETTA0), pos=VIA), **aperta)
        Dx.k(1.75, **alla(PALETTA0), **dict(aperta, dita=0.3)).k(1.9, **alla(PALETTA0), **pugno)
        for c in CICLI:
            Dx.k(c, **alla(OLIO), **pugno).k(c + 0.3, **alla(OLIO + (0.02, 0, 0)), **pugno).k(c + 0.85, **alla(FUORI_), **pugno)
            for j in range(5):                                                # la scuote per scolare l'olio
                Dx.k(c + 1.0 + 0.13 * j, **alla(FUORI_ + (0, 0.022 if j % 2 == 0 else -0.014, 0), 0.12 if j % 2 else -0.12), **pugno)
            # la rovescia ruotando il manico verso di sé (+): dall'altra parte (-) il polso si spezzava a 140 gradi
            # sul piatto il manico esce di fianco e in avanti, coricato: la mano resta bassa e davanti al piatto, il polso
            # dritto (con il manico all'indietro stava a 140 gradi e di lato pareva un bastone in faccia, 23/12)
            sopra_ = alla(SUL_PIATTO, -0.25, 0.4, 0.9); versata = alla(SUL_PIATTO, -0.55, 0.52, 0.96)
            Dx.k(c + 2.05, arco=(0, 0.04, 0), **sopra_, **pugno).k(c + 2.45, **versata, **pugno)
            Dx.k(c + 2.65, **versata, **pugno).k(c + 3.15, **alla(FUORI_ + (0, -0.04, 0)), **pugno)
        Dx.k(9.1, **alla(PALETTA0), **pugno).k(9.3, **alla(PALETTA0), **pugno).k(9.45, **alla(PALETTA0), **dict(aperta, dita=0.3))
        Dx.k(9.85, **dict(alla(PALETTA0), pos=VIA), **aperta).k(10.22, **passando, **aperta).k(10.65, **gr("Right")).k(11, **gr("Right"))
        posa(self, 0, 0); posa(self, 0.3, 0); posa(self, 0.85, 17, 0, 10, .035, -.02, .05, 11); posa(self, 1.05, 17, 0, 10, .035, -.02, .05, 11)
        posa(self, 1.45, 31, -4, 1, .037, -.036, .012, 18); posa(self, 1.9, 29, -4, 0, .037, -.033, 0, 18)
        for c in CICLI:
            posa(self, c, 31, -4, -1, .04, -.035, -.005, 18); posa(self, c + 0.9, 24, -3, 0, .03, -.025, 0, 15)
            posa(self, c + 2.3, 21, 6, 2, .025, -.02, .012, 13); posa(self, c + 3.1, 27, -2, 0, .033, -.03, 0, 16)
        posa(self, 9.3, 27, -3, 0, .035, -.03, 0, 17); posa(self, 9.95, 17, 0, 10, .035, -.02, .05, 11); posa(self, 10.1, 17, 0, 10, .035, -.02, .05, 11); posa(self, 10.95, 0); posa(self, 11, 0)
        pentola = OLIO + (0, 0.08, 0)
        g = self.guarda = Traccia(DAVANTI).k(0.2, DAVANTI).k(0.85, PIATTO0).k(1.7, pentola)
        for c in CICLI: g.k(c + 1.5, FUORI_).k(c + 2.2, SUL_PIATTO).k(c + 2.8, PIATTO_SU).k(c + 3.3, pentola)
        g.k(9.3, pentola).k(9.9, PIATTO0).k(10.7, DAVANTI).k(11, DAVANTI)
        self.guarda_peso = Traccia(1.0); self.fiato = 1.0

    def oggetti(self, t, S):
        if 1.9 <= t < 9.3:
            f, n, _ = S.assi_mano("Right"); q = qbasi(MANO0["f"], MANO0["n"], f, n)
            testa = S.palmo("Right") + qrot(q, PALETTA0 - MANO0["pos"])
        else: testa, q = PALETTA0, QI
        pp, pq, ps = self.piatto(t, S)
        out = {"og_schiumarola": (testa, q, (K, K, K)), "og_mestolo": (PRESA0, ROT0, NIENTE),
               "og_piatto_fritto": (pp, pq, ps), "og_sgabello": (SGABELLO, QI, (K, K, K))}
        for i, (c, nome) in enumerate(zip(CICLI, ("og_pittule_a", "og_pittule_b"))):
            sul_mestolo = testa + qrot(q, (0.0, 0.004, 0.0))
            sul_piatto = pp + qrot(pq, SPOSTO[i] + (0, 0.006, 0))
            u = min(1.0, max(0.0, (t - c - 2.3) / 0.3))                      # scivolano giù mentre la rovescia
            v = 0.001 if t < c + 0.25 else max(0.001, min(1.0, (t - c - 0.25) / 0.2, (10.9 - t) / 0.4))
            pos = sul_mestolo + (sul_piatto - sul_mestolo) * u
            out[nome] = (pos, qslerp(q, pq, u), (K * v, K * v, K * v))
        return out

    def nodi(self):
        g = "og_focolare"
        return [dict(nome="og_schiumarola", padre=g, mesh="schiumarola", pos=PALETTA0, scala=NIENTE),
                dict(nome="og_piatto_fritto", padre=g, mesh="piatto_fritto", pos=PIATTO0, scala=NIENTE),
                dict(nome="og_pittule_a", padre=g, mesh="pittule", pos=OLIO, scala=NIENTE),
                dict(nome="og_pittule_b", padre=g, mesh="pittule", pos=OLIO, scala=NIENTE),
                dict(nome="og_sgabello", padre=g, mesh="sgabello", pos=SGABELLO, scala=NIENTE)]

    def dati(self): return dati_di(self.nome, [[0, 0.7], [10.6, 11]], [], MIRA)


# ------------------------------------------------------------------ versare
BROCCA0 = PIATTO0 + (0.02, 0.0, 0.01)
ORLO_B = np.array((-0.052, 0.262, 0.0)) * K                                   # il labbro, dalla parte opposta all'ansa
GOCCIA = PENTOLA + (0.035, float(M(0.90)), -0.04)                             # da dove parte il filo: un palmo sopra l'orlo, non davanti al viso

def inclinata(gradi, labbro):
    """la brocca piegata verso la sua destra, col labbro in «labbro»"""
    q = qasse(Z, gradi * G)
    return np.asarray(labbro, float) - qrot(q, ORLO_B), q

class Aggiungi(Scena):
    nome = "Aggiungi"; durata = 10.0; luogo = "focolare"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        PRESA = dict(pos=BROCCA0 + np.array((0.123, 0.168, 0.0)) * K, f=np.array((0.0, 0.0, 1.0)), n=np.array((-1.0, 0.0, 0.0)))
        stretta = dict(sp=None, dita=0.7, pollice=0.55, allarga=0.0, polo=(0.9, -0.2, -0.4))
        lente = dict(stretta, dita=0.2, pollice=0.15)
        self.bro = Oggetto("og_brocca_acqua", BROCCA0, scala=(K, K, K))
        self.bro.prendi("Left", 1.2, 8.5, PRESA, (BROCCA0, QI))
        mano = lambda posa_: mano_porta(PRESA, BROCCA0, QI, posa_[0], posa_[1])
        su = (BROCCA0 + (0, 0.07, 0), QI)
        pronta, versa, piu = inclinata(12, GOCCIA + (0.0, 0.035, 0)), inclinata(52, GOCCIA), inclinata(66, GOCCIA + (0, 0.005, 0))
        Sx.k(0, **gr("Left")).k(0.35, **gr("Left"))
        Sx.k(1.0, arco=(0.05, 0.06, 0), **dict(PRESA, pos=PRESA["pos"] + (0.04, 0.03, 0)), **lente).k(1.2, **PRESA, **stretta).k(1.3, **PRESA, **stretta)
        Sx.k(1.7, **mano(su), **stretta).k(2.6, arco=(0.02, 0.04, 0), **mano(pronta), **stretta).k(3.3, **mano(versa), **stretta)
        Sx.k(5.2, **mano(piu), **stretta).k(6.6, **mano(piu), **stretta).k(7.2, **mano(pronta), **stretta)
        Sx.k(8.2, arco=(0.02, 0.05, 0), **mano(su), **stretta).k(8.5, **PRESA, **stretta).k(8.6, **PRESA, **stretta)
        Sx.k(8.75, **dict(PRESA, pos=PRESA["pos"] + (0.04, 0.02, 0)), **lente).k(9.4, **gr("Left")).k(10, **gr("Left"))
        # intanto la destra mescola piano
        Dx.k(0, **gr("Right")).k(1.3, **gr("Right"))
        Dx.k(2.3, arco=(-0.08, 0.03, 0.02), **dict(MANO0, pos=VIA), **aperta).k(2.55, **MANO0, **dict(aperta, dita=0.3)).k(2.7, **MANO0, **pugno)
        t0, t1 = 3.0, 7.4
        n = int((t1 - t0) / 0.12)
        for i in range(n + 1):
            presa, asse = giro(2 * np.pi * 3.0 * i / n + 0.6)
            Dx.k(t0 + (t1 - t0) * i / n, "io" if i == 0 else "l", **impugna(presa, asse, (0.35, -0.1, 0.93)), **pugno)
        Dx.k(8.0, **MANO0, **pugno).k(8.2, **MANO0, **pugno).k(8.35, **MANO0, **dict(aperta, dita=0.3))
        Dx.k(8.8, **dict(MANO0, pos=VIA), **aperta).k(9.6, arco=(-0.05, 0, 0), **gr("Right")).k(10, **gr("Right"))
        posa(self, 0, 0); posa(self, 0.35, 0); posa(self, 1.2, 12, 0, 7, .025, -.015, .035, 9)
        posa(self, 2.2, 28, -2, 0, .035, -.03, 0, 17); posa(self, 2.5, 28, -2, 0, .035, -.032, 0, 17); posa(self, 3.3, 29, -2, 2, .035, -.03, 0, 18); posa(self, 7.0, 29, -2, 2, .035, -.03, 0, 18)
        posa(self, 8.2, 28, -2, 1, .034, -.03, .01, 17); posa(self, 8.8, 28, -2, -1, .035, -.03, .005, 17); posa(self, 9.5, 0); posa(self, 10, 0)
        dentro = BRODO + (0, 0.03, 0)
        g = self.guarda = Traccia(DAVANTI).k(0.25, DAVANTI).k(1.0, BROCCA0 + (0, 0.2, 0)).k(2.4, dentro).k(7.4, dentro).k(8.3, BROCCA0 + (0, 0.2, 0)).k(9.3, DAVANTI).k(10, DAVANTI)
        self.guarda_peso = Traccia(1.0); self.fiato = 1.0
        self.in_mano = Traccia(0.0).k(2.58, 0).k(2.7, 1).k(8.1, 1).k(8.2, 0).k(10, 0)

    def oggetti(self, t, S):
        bp, bq, bs = self.bro(t, S)
        f, n, _ = S.assi_mano("Right"); gira = qbasi(MANO0["f"], MANO0["n"], f, n)
        pm = S.palmo("Right") + qrot(gira, PRESA0 - MANO0["pos"]); w = float(self.in_mano(t)[0])
        labbro = bp + qrot(bq, ORLO_B)
        pieno = max(0.0, min(1.0, (t - 3.15) / 0.3, (6.95 - t) / 0.3))         # il filo nasce e si assottiglia
        giu = max(0.001, float(labbro[1] - BRODO[1]))
        filo = (NIENTE if pieno <= 0 else (K * 1.3 * max(0.15, pieno), giu, K * 1.3 * max(0.15, pieno)))
        return {"og_brocca_acqua": (bp, bq, bs), "og_filo": (labbro, QI, filo), "og_sgabello": (SGABELLO, QI, (K, K, K)),
                "og_mestolo": (PRESA0 + (pm - PRESA0) * w, qslerp(ROT0, qmul(gira, ROT0), w), (K, K, K))}

    def nodi(self):
        g = "og_focolare"
        return [dict(nome="og_brocca_acqua", padre=g, mesh="brocca", pos=BROCCA0, scala=NIENTE),
                dict(nome="og_filo", padre=g, mesh="getto", pos=GOCCIA, scala=NIENTE)]

    def dati(self): return dati_di(self.nome, [[0, 0.8], [9.4, 10]], [], MIRA)


# ------------------------------------------------------------------ parla con la sola sinistra
SINISTRA = tuple("Left" + o for o in ("Shoulder", "Arm", "ForeArm", "Hand"))

class _Sinistra(Scena):
    durata = 3.2; ossa_solo = SINISTRA
    def destra(self):
        """la destra non entra nella clip (ha da fare): serve solo ai conti della posa"""
        self.mano["Right"].k(0, **self.sul_grembiule("Right"))
    def davanti(self, pos, f, n, dita, pollice, allarga, polo=(0.8, -0.65, -0.3)):
        return dict(sp="Spine2", pos=pos, f=f, n=n, dita=dita, pollice=pollice, allarga=allarga, polo=polo)

class DiceS1(_Sinistra):
    """offre col palmo in su e batte il tempo"""
    nome = "DiceS1"
    def prepara(self):
        for t, x, y, z in ((0, 0.24, 1.08, 0.28), (0.45, 0.29, 1.18, 0.30), (0.8, 0.25, 1.08, 0.29), (1.2, 0.31, 1.16, 0.31),
                           (1.55, 0.27, 1.09, 0.29), (2.2, 0.36, 1.15, 0.25), (2.7, 0.29, 1.10, 0.28), (3.2, 0.24, 1.08, 0.28)):
            self.mano["Left"].k(t, **self.davanti((x, y, z), (0.3, 0.12, 0.95), (-0.15, 1.0, -0.1), 0.12, 0.05, 0.35))
        self.destra(); self.fiato = 0.0

class DiceS2(_Sinistra):
    """le punte delle dita riunite che vanno su e giù («ma che vuoi?»)"""
    nome = "DiceS2"
    def prepara(self):
        for i in range(9):
            su = 0.05 if i % 2 else 0.0
            # le dita in su e un po' in avanti, il gomito sotto: ritte del tutto il polso stava a 85 gradi
            self.mano["Left"].k(0.4 * i, **self.davanti((0.21, 1.13 + su, 0.30), (-0.22, 0.72, 0.66), (-0.75, -0.2, 0.62), 0.62, 0.62, -0.1,
                                                        polo=(0.65, -0.77, -0.05)))
        self.destra(); self.fiato = 0.0


SCENE = [Assaggia, Friggi, Aggiungi, DiceS1, DiceS2]
