"""Il gesto della sala (12 secondi, poi ricomincia): ripassa il posto apparecchiato.

Ogni ricetta finisce qui (il passo «plate»). La nonna sta al posto di chi mangerà, davanti alla tovaglietta: la sedia
l'ha scostata (interni.py la mette di lato, D-57). Il tavolo è basso (77 cm): per arrivare al posto si china.
Alza il bicchiere controluce e lo gira fra le dita per vedere se è pulito, lo rimette; prende il coltello, gli dà una
lucidata col grembiule e lo rimette; solleva appena il piatto con due mani, lo raddrizza e lo riposa; liscia l'orlo
della tovaglietta dal centro verso fuori e torna dritta con le mani sul grembiule.

Si prende e si rimette tutto dov'era: il gesto ricomincia da capo senza che niente salti. Le posizioni degli oggetti
vengono dagli Empty TOCCO_sala_* di interni-arredi.glb (tocchi_arredi.py), riferite alla postazione spostata di VICINO
in avanti. `controlla.py Sala` misura che le mani siano davvero sugli oggetti.
"""
from scena import *
from prese import Oggetto, mano_porta, mescola, finestra
from tocchi import Luogo

VICINO, LATO = 0.84, 0.0                        # metri del mondo: li legge anche mondo.js (dati della scena)
L = Luogo("sala", VICINO, LATO)
PIATTO, BICCHIERE, COLTELLO, FORCHETTA = (L.p(k) for k in ("piatto", "bicchiere", "coltello", "forchetta"))
PIANO = float(PIATTO[1])                        # il piano del tavolo
BIC_C = BICCHIERE + (0, M(0.045), 0)            # dove si stringe il bicchiere (a metà altezza)
MANICO = COLTELLO + (0, M(0.003), M(-0.05))     # il manico del coltello: verso di lei (la lama punta via)
SU = np.array([0, M(0.002), 0])                 # sopra la tovaglietta
T_DURATA = 12.0


class Sala(Scena):
    nome = "Sala"; durata = T_DURATA; luogo = "sala"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule; fi = self.sul_fianco
        stretta = dict(sp=None, dita=0.62, pollice=0.55, allarga=0.0)
        aperta = dict(sp=None, dita=0.2, pollice=0.15, allarga=0.15)
        polo_d = (-0.9, -0.45, -0.35); polo_s = (0.9, -0.45, -0.35)

        # ---- gli oggetti
        self.bic = Oggetto("og_bicchiere", BICCHIERE + SU)
        self.col = Oggetto("og_coltello", COLTELLO + SU)
        self.pia = Oggetto("og_piatto", PIATTO + SU)

        # ---- la destra: il bicchiere, controluce davanti agli occhi
        # la mano sul fianco destro del bicchiere, le dita in avanti e il pollice in su (con le dita di traverso e il
        # pollice in giù il polso stava a 98 gradi)
        verso = unita((0.99, 0.0, -0.12))                                              # dal palmo al bicchiere
        B = dict(pos=BIC_C - verso * (M(0.036) + 0.014), f=np.array((-verso[2], 0.0, verso[0])), n=verso)
        Dx.k(0, **gr("Right")).k(0.8, **gr("Right"))
        Dx.k(1.5, arco=(-0.02, 0.05, 0.0), **dict(B, pos=B["pos"] + (-0.015, 0.02, -0.05)), polo=polo_d, **aperta)
        Dx.k(1.8, **B, polo=polo_d, **aperta).k(1.95, **B, polo=polo_d, **stretta)
        T_B0, T_B1 = 2.0, 4.35
        self.bic.prendi("Right", T_B0, T_B1, B)
        # controluce col braccio disteso e di lato: davanti al viso sembrava che bevesse (23/12)
        luce = np.array([-0.21, 1.37, 0.40])
        def alzato(gradi, inclina=0.0):
            p0, q0 = self.bic.dove(T_B0); q = qmul(qasse(Y, gradi * G), qasse(X, -inclina * G))
            return mano_porta(B, p0, q0, luce, qmul(q, q0))
        Dx.k(2.65, arco=(0, 0.05, -0.03), **alzato(0, 8), polo=polo_d, **stretta)
        Dx.k(3.05, **alzato(-28, 10), polo=polo_d, **stretta).k(3.45, **alzato(22, 10), polo=polo_d, **stretta).k(3.75, **alzato(0, 6), polo=polo_d, **stretta)
        Dx.k(4.15, arco=(0, 0.04, 0), **dict(B, pos=B["pos"] + (0, 0.006, 0)), polo=polo_d, **stretta)
        Dx.k(4.3, **B, polo=polo_d, **stretta).k(4.45, **B, polo=polo_d, **aperta)
        # si ritira verso di sé: più di lato il braccio non arrivava
        Dx.k(4.7, **dict(B, pos=B["pos"] + (-0.012, 0.025, -0.045)), polo=polo_d, **aperta)

        # ---- la destra: il coltello, lucidato nel grembiule
        sopra = dict(pos=MANICO + (0, 0.022, 0), f=unita((0.12, -0.2, 1.0)), n=(0.0, -1.0, -0.2))
        Dx.k(5.15, arco=(0, 0.03, 0), **dict(sopra, pos=sopra["pos"] + (0, 0.04, 0)), polo=polo_d, **aperta)
        Dx.k(5.4, **sopra, polo=polo_d, **aperta).k(5.55, **sopra, polo=polo_d, dita=0.7, pollice=0.62, allarga=0.0)
        T_C0, T_C1 = 5.6, 7.85
        self.col.prendi("Right", T_C0, T_C1, sopra)
        # davanti al grembiule, la lama di traverso verso la sua sinistra, di piatto
        pc0, qc0 = self.col.dove(T_C0)
        q_gr = qmul(qasse(Y, 90 * G), qc0); p_gr = np.array([0.03, 0.97, 0.27])
        al_grembiule = mano_porta(sopra, pc0, qc0, p_gr, q_gr)
        Dx.k(6.25, arco=(0, 0.06, -0.02), **al_grembiule, polo=polo_d, dita=0.7, pollice=0.62, allarga=0.0).k(7.15, **al_grembiule, polo=polo_d, dita=0.7, pollice=0.62, allarga=0.0)
        Dx.k(7.6, arco=(0, 0.05, 0), **dict(sopra, pos=sopra["pos"] + (0, 0.006, 0)), polo=polo_d, dita=0.7, pollice=0.62, allarga=0.0)
        Dx.k(7.8, **sopra, polo=polo_d, dita=0.7, pollice=0.62, allarga=0.0).k(7.95, **sopra, polo=polo_d, **aperta)
        # la sinistra sul fianco; mentre la destra tiene il coltello davanti al grembiule lo stringe (vedi mani())
        Sx.k(0, **gr("Left")).k(0.9, **gr("Left")).k(1.7, arco=(0.06, -0.02, 0.02), **fi("Left")).k(5.6, **fi("Left")).k(7.7, **fi("Left"))
        self.T = dict(T_C0=T_C0, T_C1=T_C1)

        # ---- le due mani: il piatto, preso per l'orlo a destra e a sinistra, alzato appena e raddrizzato
        r_p = M(0.122)
        PD = dict(pos=PIATTO + (-r_p, M(0.03), 0.0), f=unita((0.75, -0.35, 0.55)), n=unita((0.35, -0.9, 0.1)))
        PS = dict(pos=PIATTO + (r_p, M(0.03), 0.0), f=unita((-0.75, -0.35, 0.55)), n=unita((-0.35, -0.9, 0.1)))
        T_P0, T_P1 = 8.55, 9.45
        self.pia.prendi("Right", T_P0, T_P1, PD)
        pp0, qp0 = self.pia.dove(T_P0)
        def alza(h, gradi):
            """le due mani quando il piatto è alzato di h e girato di «gradi» intorno al suo centro"""
            p1, q1 = pp0 + (0, M(h), 0), qmul(qasse(Y, gradi * G), qp0)
            return mano_porta(PD, pp0, qp0, p1, q1), mano_porta(PS, pp0, qp0, p1, q1)
        presa = dict(dita=0.55, pollice=0.45, allarga=0.0)
        su = lambda m, h: dict(m, pos=m["pos"] + (0, h, 0))
        for mano, P, polo, arco in ((Dx, PD, polo_d, (0, 0.04, 0)), (Sx, PS, polo_s, (0.03, 0.06, 0.03))):
            mano.k(8.25, arco=arco, **su(P, 0.035), polo=polo, **aperta).k(8.45, **P, polo=polo, **aperta).k(8.52, **P, polo=polo, **presa)
        for t, h, gradi in ((8.85, 0.018, -4), (9.1, 0.018, 3)):
            d, s_ = alza(h, gradi)
            Dx.k(t, **d, polo=polo_d, **presa); Sx.k(t, **s_, polo=polo_s, **presa)
        for mano, P, polo in ((Dx, PD, polo_d), (Sx, PS, polo_s)):
            mano.k(9.4, **P, polo=polo, **presa).k(9.5, **P, polo=polo, **aperta).k(9.65, **su(P, 0.03), polo=polo, **aperta)
        # ---- le due mani lisciano l'orlo della tovaglietta (dritta col tavolo), dal centro verso fuori
        orlo = PIATTO[2] + M(0.02) - M(0.155) + M(0.03)
        piatta = lambda x, s: dict(pos=np.array([x, PIANO + 0.016, orlo]), f=unita((s * 0.25, -0.12, 1.0)), n=(0.0, -1.0, 0.1))
        Dx.k(9.95, arco=(0, 0.04, 0), **piatta(PIATTO[0] - M(0.04), -1), polo=polo_d, dita=0.12, pollice=0.1, allarga=0.3)
        Dx.k(10.4, "l", **piatta(PIATTO[0] - M(0.18), -1), polo=polo_d, dita=0.12, pollice=0.1, allarga=0.3)
        Sx.k(9.95, arco=(0, 0.04, 0), **piatta(PIATTO[0] + M(0.04), 1), polo=polo_s, dita=0.12, pollice=0.1, allarga=0.3)
        Sx.k(10.4, "l", **piatta(PIATTO[0] + M(0.18), 1), polo=polo_s, dita=0.12, pollice=0.1, allarga=0.3)
        Dx.k(11.1, arco=(-0.04, 0.04, 0), **gr("Right")).k(T_DURATA, **gr("Right"))
        Sx.k(11.1, arco=(0.04, 0.04, 0), **gr("Left")).k(T_DURATA, **gr("Left"))

        # ---- il corpo: si china quanto serve (il tavolo è basso), un poco verso destra per il bicchiere e il coltello
        def posa(t, china, gira=0.0, lato=0.0, giu=0.0, avanti=0.0, dx=0.0, anca=0.0, imb=0.0):
            self.schiena.k(t, (china * G, lato * G, gira * G)); self.bacino.k(t, (dx, -giu, avanti)); self.bacino_rot.k(t, (imb * G, anca * G, 0))
        # per arrivare in basso si piega alle anche (anca) più che nella schiena, col bacino che va un poco indietro
        D = dict(imb=-6, gira=-4, dx=-0.02)
        giu_b = dict(china=30, anca=22, giu=0.05, avanti=-0.05)            # al bicchiere e al piatto
        giu_c = dict(china=26, anca=16, giu=0.04, avanti=-0.035)           # al coltello (più vicino)
        def posa_(t, **k): posa(t, k.pop("china"), **k)
        posa(0, 0); posa(0.6, 0); posa(1.5, 26, anca=16, giu=0.04, avanti=-0.03, **D); posa_(1.95, **giu_b, **D)
        posa(2.7, 6, lato=-2, **D); posa(3.7, 6, lato=-2, **D); posa_(4.1, **giu_b, **D); posa_(4.35, **giu_b, **D); posa(5.0, 18, anca=8, giu=0.02, **D)
        posa_(5.45, **giu_c, **D); posa(6.3, 10, avanti=-0.01); posa(7.2, 10, avanti=-0.01)
        posa_(7.85, **giu_c, **D)
        posa_(8.5, **giu_b); posa_(9.45, **giu_b)
        posa_(10.25, **dict(giu_b, china=28, anca=20)); posa(10.6, 14, anca=6); posa(11.3, 0); posa(T_DURATA, 0)
        # i piedi: il peso passa un poco sulla destra quando prende bicchiere e coltello (il tallone sinistro si alza appena)
        ps = self.piede["Left"]
        ps.k(1.2, (0, 0, 0, 0, 0)).k(1.8, (0, 0, 0, 0.06, 0)).k(4.6, (0, 0, 0, 0.06, 0)).k(5.2, (0, 0, 0, 0.04, 0)).k(7.9, (0, 0, 0, 0.04, 0)).k(8.4, (0, 0, 0, 0, 0))

        # ---- lo sguardo
        davanti = (0.0, 1.45, 3.0); posto = PIATTO + (0, 0.05, 0)
        g = self.guarda = Traccia(davanti).k(0.5, davanti).k(1.2, BIC_C).k(2.4, BIC_C).k(2.75, luce + (0, 0.04, 0)).k(3.9, luce + (0, 0.04, 0))
        g.k(4.3, BIC_C).k(4.9, MANICO).k(5.6, MANICO).k(6.2, p_gr).k(7.3, p_gr).k(7.8, COLTELLO).k(8.2, posto).k(10.3, posto + (0, 0, -0.08))
        g.k(10.9, davanti).k(T_DURATA, davanti)
        self.guarda_peso = Traccia(1.0)
        self.fiato = 1.0

    def mani(self, t, S):
        out = super().mani(t, S)
        T = self.T; a, b = T["T_C0"] + 0.75, T["T_C1"] - 0.65
        w = finestra(t, a, b, 0.3)
        if w > 0:
            # la sinistra, col grembiule in mano, stringe la lama dall'alto e la strofina due volte dal manico alla punta.
            # Segue il bersaglio della destra (la mano vera non c'è ancora: la cinematica inversa viene dopo)
            p, q = self.col.segui(out["Right"], t)
            punta, su = qrot(q, (0, 0, 1.0)), qrot(q, (0, 1.0, 0))
            u = 0.5 - 0.5 * np.cos(2 * np.pi * (t - a) / ((b - a) / 2))
            n = -su; f = unita(np.cross(n, punta) - 0.35 * su)
            stringe = dict(pos=p + punta * M(0.025 + 0.06 * u) + su * 0.018, f=f, n=n, polo=np.array([0.9, -0.5, -0.2]), dita=np.full(4, 0.62), pollice=0.6, allarga=0.0)
            out["Left"] = mescola(out["Left"], stringe, w)
        return out

    def oggetti(self, t, S):
        return {o.nodo: o(t, S) for o in (self.bic, self.col, self.pia)}

    def contatti(self):
        return self.bic.contatti() + self.col.contatti() + self.pia.contatti()

    def nodi(self):
        g = "og_sala"; k3 = (K, K, K)
        return [dict(nome=g),
                dict(nome="og_tovaglietta", padre=g, mesh="tovaglietta", pos=PIATTO + (0, 0, M(0.02)), scala=k3),
                dict(nome="og_piatto", padre=g, mesh="piatto", pos=PIATTO + SU, scala=k3),
                dict(nome="og_forchetta", padre=g, mesh="forchetta", pos=FORCHETTA + SU, scala=k3),
                dict(nome="og_coltello", padre=g, mesh="coltello", pos=COLTELLO + SU, scala=k3),
                dict(nome="og_bicchiere", padre=g, mesh="bicchiere", pos=BICCHIERE + SU, scala=k3)]

    def dati(self):
        # libera: le mani sono libere (saluto intero); testa: guarda il bicchiere controluce, niente sguardo a chi gioca
        # mira: dove guarda la camera durante il gesto; vicino e lato: di quanto mondo.js sposta la postazione
        return dict(vicino=VICINO, lato=LATO, libera=[[0, 1.4], [11.0, T_DURATA]], testa=[[2.4, 4.0]],
                    mira=[round(float(v), 4) for v in (PIATTO * 0.5 + np.array([0.0, 1.3, 0.1]) * 0.5)])


SCENE = [Sala]
