"""Il gesto della cantina (14 secondi, poi ricomincia): spilla il vino dalla botte nella brocca e ne sente il profumo.

I passi di ricetta che chiedono il vino mandano la nonna in cantina (l'atto «pour»). Davanti a lei c'è la botte ritta;
dal fianco, a 70 cm da terra, esce la cannella di legno con la chiave a T; sul coperchio della botte aspetta la brocca
di terracotta, con l'ansa verso la sua destra.

Con la destra prende la brocca per l'ansa, la solleva oltre l'orlo del coperchio e, china dalle anche, la porta giù
davanti alla botte, di fianco alla cannella; la fa scivolare sotto la bocca della cannella e la tiene lì. Con la
sinistra stringe la chiave e la gira di un quarto: il vino scende. Mentre la brocca si riempie la tiene un poco inclinata
e la raddrizza piano; richiude la chiave, il filo di vino si stacca e cade. Si rialza con la brocca, la porta sotto il
naso e ne sente il profumo, annuisce; la rimette sul coperchio della botte e si pulisce le mani nel grembiule.

La brocca non si posa a terra: sta sospesa sotto il getto. Con la cannella a 55 cm (com'era fino al 23/12) la nonna
doveva accovacciarsi a palla contro la botte, la testa nel petto: ora la spina sta 15 cm sopra il suo Empty (CHINATA).
La chiave non segue il palmo: gira intorno al suo perno, di quanto si è girata
la mano vera (così non si stacca mai dalla cannella). I punti vengono dagli Empty TOCCO_cantina_* di
interni-arredi.glb (tocchi_arredi.py); `controlla.py Cantina` misura le prese.
"""
from scena import *
from prese import Oggetto, mano_porta
from tocchi import Luogo

VICINO, LATO = 0.15, 0.0                       # metri del mondo: li legge anche mondo.js (dati della scena)
L = Luogo("cantina", VICINO, LATO)
SPINA, SOPRA = L.p("spina"), L.p("sopra")
SU_ = np.array([0.0, 1.0, 0.0])
T_DURATA = 14.0

# ---- la cannella: il suo -Z (glTF) esce dalla botte verso di lei, lungo l'asse dell'Empty «spina»
ASSE = unita(np.array([L.asse("spina")[0], 0.0, L.asse("spina")[2]]))
# la spina sta 15 cm sopra il suo Empty (a 70 cm da terra) e un filo dentro il legno, dove la botte rientra: a 55 cm
# la brocca andava tanto in basso che lei doveva accovacciarsi a palla contro la botte, la testa nel petto (23/12)
SPINA = SPINA + np.array([0.0, M(0.15), 0.0]) - ASSE * M(0.015)
ALLUNGA = 1.3                                   # la cannella è più lunga: la brocca deve passare davanti alla pancia
Q_CAN = qbasi(np.array([0.0, 1.0, 0.0]), np.array([0.0, 0.0, -1.0]), SU_, ASSE)
BOCCA_C = SPINA + qrot(Q_CAN, K * np.array([0.0, -0.03, -0.098 * ALLUNGA]))   # la bocca della cannella, in giù
PERNO = SPINA + qrot(Q_CAN, K * np.array([0.0, 0.004, -0.045 * ALLUNGA]))     # il perno della chiave, sopra
T_CHIAVE = PERNO + SU_ * K * 0.032                                     # la traversa della chiave
def q_chiave(gradi):
    """la chiave girata di «gradi» intorno al perno (0 = chiusa, la traversa di traverso alla cannella; 90 = aperta)"""
    return qmul(qasse(Y, gradi * G), Q_CAN)

# ---- la brocca: origine al centro del fondo, alta 26,2 cm; l'ansa (il +X della maglia) verso la destra di lei
Q_B = qmul(qasse(Y, np.pi), Q_CAN)
ALTA_B = K * 0.262
BOCCA_B = np.array([0.0, K * 0.25, 0.0])        # il centro della bocca, nello spazio della brocca (metri del modello)
def presa_ansa(p, q):
    """la destra stretta intorno all'ansa: il palmo fuori dall'ansa, verso la brocca, l'indice in alto, le dita che
    passano dentro l'occhio dell'ansa"""
    n = qrot(q, np.array([-1.0, 0.0, 0.0])); t = qrot(q, SU_)
    return dict(pos=np.asarray(p, float) + qrot(q, K * np.array([0.123, 0.168, 0.0])), f=np.cross(n, t), n=n)
def sotto_bocca(p_bocca, q):
    """la posa della brocca (pos, rot) con il centro della bocca in «p_bocca»"""
    return np.asarray(p_bocca, float) - qrot(q, BOCCA_B), q

# sotto la cannella: la bocca della brocca 3,5 cm sotto quella della cannella
P_SOTTO = sotto_bocca(BOCCA_C - SU_ * M(0.035) - SU_ * K * 0.012, Q_B)
DESTRA = np.array([-1.0, 0.0, 0.0]) * M(0.118)  # di quanto sta a destra della cannella quando scende o risale
P_LATO = (P_SOTTO[0] + DESTRA, Q_B)


# la chinata sotto la cannella: le ginocchia piegate quanto serve e il busto avanti dalle anche, girato di 6° verso
# sinistra perché la spalla destra vada sopra la brocca. La schiena resta quasi dritta: si vede che riempie, non una
# palla rannicchiata (misure con controlla.py e test_nonna_penetrazioni_lavori.gd)
CHINATA = dict(china=17, gira=6, anca=33, giu=0.19, avanti=-0.13, lato=0.0)


class Cantina(Scena):
    nome = "Cantina"; durata = T_DURATA; luogo = "cantina"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        stretta = dict(sp=None, dita=0.7, pollice=0.55, allarga=0.0)
        aperta = dict(sp=None, dita=0.2, pollice=0.15, allarga=0.15)
        pinza = dict(sp=None, dita=0.55, pollice=0.62, allarga=0.0)
        polo_d = (-0.9, -0.3, -0.4); polo_dc = (-0.85, 0.25, -0.45); polo_sc = (0.8, 0.2, 0.3)

        # ---- la brocca
        P0 = (SOPRA, Q_B)
        self.bro = Oggetto("og_brocca", SOPRA, Q_B)
        PRESA = presa_ansa(*P0)
        mano = lambda posa: mano_porta(PRESA, P0[0], P0[1], posa[0], posa[1])
        su = (SOPRA + SU_ * 0.065, Q_B)
        indietro = (np.array([P_LATO[0][0], SOPRA[1] + 0.07, P_LATO[0][2] - 0.03]), Q_B)    # davanti alla botte, sopra l'orlo
        china = (P_LATO[0] + SU_ * 0.03, Q_B)
        solleva = (P_LATO[0] + SU_ * 0.2, Q_B)                                             # a metà della salita
        def inclina(gradi):
            """inclinata intorno alla bocca (che resta sotto il filo di vino): la cima verso la botte"""
            q = qmul(qasse(X, gradi * G), Q_B); bocca = P_SOTTO[0] + qrot(Q_B, BOCCA_B)
            return sotto_bocca(bocca, q)
        al_naso = (np.array([0.012, 1.36, 0.31]) - qrot(qmul(qasse(X, -12 * G), Q_B), BOCCA_B), qmul(qasse(X, -12 * G), Q_B))
        piu_vicino = (al_naso[0] + np.array([0.0, 0.008, -0.012]), al_naso[1])          # si avvicina, non la tocca: l'orlo resta sotto il naso
        sopra_alto = (SOPRA + SU_ * 0.05, Q_B)

        # ---- la destra: la brocca dal coperchio, giù sotto la cannella, al naso, di nuovo sul coperchio
        sopra_ansa = dict(PRESA, pos=PRESA["pos"] + SU_ * 0.05 - PRESA["n"] * 0.04)
        Dx.k(0, **gr("Right")).k(0.7, **gr("Right"))
        Dx.k(1.3, arco=(-0.05, 0.06, -0.02), **sopra_ansa, polo=polo_d, **aperta)
        Dx.k(1.48, **PRESA, polo=polo_d, **aperta).k(1.6, **PRESA, polo=polo_d, **stretta)
        T_B0, T_B1 = 1.64, 10.8
        self.bro.prendi("Right", T_B0, T_B1, PRESA)
        Dx.k(1.7, **PRESA, polo=polo_d, **stretta)
        Dx.k(2.0, **mano(su), polo=polo_d, **stretta)
        Dx.k(2.5, **mano(indietro), polo=polo_d, **stretta)
        Dx.k(3.05, **mano(china), polo=polo_dc, **stretta)
        Dx.k(3.3, **mano(P_LATO), polo=polo_dc, **stretta)
        Dx.k(3.62, **mano(P_SOTTO), polo=polo_dc, **stretta)
        Dx.k(3.9, **mano(inclina(9)), polo=polo_dc, **stretta)
        Dx.k(5.0, **mano(inclina(6)), polo=polo_dc, **stretta)
        Dx.k(6.2, **mano(inclina(0)), polo=polo_dc, **stretta)
        Dx.k(6.95, **mano(P_SOTTO), polo=polo_dc, **stretta)
        Dx.k(7.25, **mano(P_LATO), polo=polo_dc, **stretta)
        Dx.k(7.75, **mano(solleva), polo=polo_dc, **stretta)
        Dx.k(8.35, arco=(0.0, 0.0, 0.06), **mano(al_naso), polo=polo_d, **stretta)
        Dx.k(8.75, **mano(piu_vicino), polo=polo_d, **stretta).k(9.15, **mano(piu_vicino), polo=polo_d, **stretta)
        Dx.k(9.45, **mano(al_naso), polo=polo_d, **stretta)
        Dx.k(10.25, arco=(0.0, 0.04, 0.0), **mano(sopra_alto), polo=polo_d, **stretta)
        Dx.k(10.65, **PRESA, polo=polo_d, **stretta).k(10.82, **PRESA, polo=polo_d, **stretta)
        Dx.k(10.95, **PRESA, polo=polo_d, **aperta).k(11.2, **sopra_ansa, polo=polo_d, **aperta)
        Dx.k(11.75, arco=(-0.04, 0.04, 0.0), **gr("Right"))

        # ---- la sinistra: la chiave, girata di un quarto e poi richiusa
        PK = dict(pos=T_CHIAVE + np.array([0.0, 0.052, -0.03]), f=unita((0.0, -1.0, 0.55)), n=unita((0.0, -0.4, -1.0)))
        # la presa girata intorno alla traversa: con la mano dritta dall'alto il polso stava a 105 gradi
        gp = qmul(qasse(Y, -30 * G), qmul(qasse(X, 30 * G), qasse(Z, -30 * G)))
        PK = dict(pos=T_CHIAVE + qrot(gp, PK["pos"] - T_CHIAVE), f=qrot(gp, PK["f"]), n=qrot(gp, PK["n"]))
        k0 = (PERNO, q_chiave(0))
        gira = lambda gradi: mano_porta(PK, k0[0], k0[1], PERNO, q_chiave(gradi))
        sopra_k = dict(PK, pos=PK["pos"] + SU_ * 0.045 - ASSE * 0.0)
        Sx.k(0, **gr("Left")).k(2.6, **gr("Left"))
        Sx.k(3.05, arco=(0.05, 0.05, 0.03), **sopra_k, polo=polo_sc, **aperta)
        Sx.k(3.22, **PK, polo=polo_sc, **aperta).k(3.34, **PK, polo=polo_sc, **pinza)
        T_K0, T_K1 = 3.36, 6.95
        Sx.k(3.42, **gira(0), polo=polo_sc, **pinza)
        for i, t in enumerate((3.55, 3.68, 3.81)): Sx.k(t, **gira(30 * (i + 1)), polo=polo_sc, **pinza)
        Sx.k(6.4, **gira(90), polo=polo_sc, **pinza)
        for i, t in enumerate((6.53, 6.66, 6.79)): Sx.k(t, **gira(90 - 30 * (i + 1)), polo=polo_sc, **pinza)
        Sx.k(6.97, **gira(0), polo=polo_sc, **pinza)
        Sx.k(7.08, **PK, polo=polo_sc, **aperta).k(7.3, **sopra_k, polo=polo_sc, **aperta)
        Sx.k(8.0, arco=(0.06, 0.02, 0.02), **gr("Left"))
        self.T = dict(T_B0=T_B0, T_B1=T_B1, T_K0=T_K0, T_K1=T_K1)
        self.PK = PK

        # ---- le due mani si puliscono nel grembiule, poi a riposo
        def strofina(lato, dx, dy=0.0):
            g = gr(lato); return dict(g, pos=np.asarray(g["pos"], float) + (dx, dy, 0.0))
        Sx.k(11.75, **gr("Left"))
        for i, t in enumerate((12.1, 12.4, 12.7, 13.0)):
            s = 1 if i % 2 == 0 else -1
            Dx.k(t, **strofina("Right", -0.03 * s, -0.04)); Sx.k(t, **strofina("Left", 0.03 * s, -0.025))
        Dx.k(13.4, **gr("Right")).k(T_DURATA, **gr("Right"))
        Sx.k(13.4, **gr("Left")).k(T_DURATA, **gr("Left"))

        # ---- il corpo. gira > 0: il busto verso sinistra (la spalla destra avanti, verso la brocca sul coperchio)
        def posa(t, china, gira=0.0, lato=0.0, giu=0.0, avanti=0.0, dx=0.0, anca=0.0, imb=0.0):
            self.schiena.k(t, (china * G, lato * G, gira * G)); self.bacino.k(t, (dx, -giu, avanti)); self.bacino_rot.k(t, (imb * G, anca * G, 0))
        posa(0, 0); posa(0.7, 0)
        prende = dict(gira=14, anca=10, avanti=0.01)
        posa(1.45, 22, **prende); posa(1.75, 22, **prende)
        posa(2.5, 14, gira=8, anca=8)
        giu = {k: v for k, v in CHINATA.items() if k != "china"}; c0 = CHINATA["china"]
        posa(3.0, c0 - 4, **giu); posa(3.6, c0, **giu); posa(5.2, c0 - 1, **giu); posa(6.95, c0, **giu)
        posa(7.3, c0, **giu); posa(7.85, 12, gira=5, anca=20, giu=0.09, avanti=-0.08)
        posa(8.4, 5, anca=3); posa(8.8, 8, anca=4); posa(9.2, 8, anca=4); posa(9.5, 5, anca=3)
        posa(10.3, 20, **prende); posa(10.85, 22, **prende)
        posa(11.5, 5, anca=2); posa(12.8, 5, anca=2); posa(13.4, 0); posa(T_DURATA, 0)

        # ---- lo sguardo: la brocca, la cannella, il filo di vino, la chiave, la brocca al naso, il coperchio
        davanti = (0.0, 1.45, 3.0); filo = BOCCA_C - SU_ * 0.03
        g = self.guarda = Traccia(davanti).k(0.45, SOPRA + SU_ * 0.15).k(1.7, SOPRA + SU_ * 0.15)
        g.k(2.5, indietro[0] + SU_ * 0.15).k(3.0, BOCCA_C).k(3.3, T_CHIAVE).k(3.9, filo).k(6.3, filo).k(6.6, T_CHIAVE)
        g.k(7.1, P_LATO[0] + SU_ * 0.2).k(8.3, al_naso[0] + SU_ * 0.24).k(8.95, al_naso[0] + SU_ * 0.2)
        g.k(9.15, al_naso[0] + SU_ * 0.16).k(9.35, al_naso[0] + SU_ * 0.22)                 # annuisce: buono
        g.k(9.9, SOPRA + SU_ * 0.1).k(10.9, SOPRA + SU_ * 0.1).k(11.6, (0.0, 0.9, 0.5)).k(12.8, (0.0, 0.9, 0.5))
        g.k(13.5, davanti).k(T_DURATA, davanti)
        # mentre spilla, gli occhi scendono più della testa: col mento sul petto sembrava raggomitolata (23/12)
        self.guarda_peso = Traccia(1.0).k(0, 1.0).k(2.4, 1.0).k(3.1, 0.45).k(6.8, 0.45).k(7.6, 1.0).k(T_DURATA, 1.0)
        self.fiato = 1.0

    # ---- quanto è girata la chiave: dalla mano sinistra vera, finché la stringe (0 = chiusa, 90 = aperta)
    def gradi_chiave(self, t, S):
        if not (self.T["T_K0"] <= t < self.T["T_K1"]): return 0.0
        _, n, _ = S.assi_mano("Left"); n0 = self.PK["n"]          # il palmo: è quasi orizzontale, si legge meglio delle dita
        a = np.degrees(np.arctan2(n[0], n[2]) - np.arctan2(n0[0], n0[2]))
        a = (a + 180.0) % 360.0 - 180.0
        return float(np.clip(a, 0.0, 90.0))

    def oggetti(self, t, S):
        pb, qb, sb = self.bro(t, S)
        out = {self.bro.nodo: (pb, qb, sb)}
        a = self.gradi_chiave(t, S)
        out["og_chiave_cannella"] = (PERNO, q_chiave(a), np.array([K, K, K]))
        # il filo di vino: scende dalla bocca della cannella fino alla bocca della brocca (cade quando si apre, si stacca
        # e cade quando si chiude). Lo comanda l'apertura vera della chiave
        apre = float(np.clip((a - 25.0) / 45.0, 0.0, 1.0))
        cima, fondo = BOCCA_C[1], (pb + qrot(qb, BOCCA_B - np.array([0.0, K * 0.012, 0.0])))[1]
        g2 = 9.81 / 2 / SCALA
        if t < self.T["T_K0"] + 0.05 or t > self.T["T_K1"] + 0.6:
            out["og_getto_vino"] = (BOCCA_C, QI, np.array([0.001, 0.001, 0.001])); return out
        t_on = self._apertura(0.25); t_off = self._apertura(0.25, chiude=True)
        basso = max(fondo, cima - g2 * max(0.0, t - t_on) ** 2) if t_on is not None and t >= t_on else cima
        alto = cima - (g2 * (t - t_off) ** 2 if t_off is not None and t > t_off else 0.0)
        lung = alto - basso
        largo = 1.0 if (t_off is not None and t > t_off) else apre
        if lung < 0.004 or largo < 0.02:
            out["og_getto_vino"] = (BOCCA_C, QI, np.array([0.001, 0.001, 0.001])); return out
        out["og_getto_vino"] = (np.array([BOCCA_C[0], alto, BOCCA_C[2]]), QI, np.array([K * 1.35 * largo, lung, K * 1.35 * largo]))
        return out

    def _apertura(self, soglia, chiude=False):
        """l'istante in cui la chiave passa «soglia» (in frazione dell'apertura), aprendo o chiudendo: si legge dalle
        chiavi della sinistra (gli istanti sono fissi, il filo non deve dipendere da un fotogramma all'altro)"""
        return 3.55 + 0.13 * (soglia * 3 - 1) if not chiude else 6.53 + 0.13 * ((1 - soglia) * 3 - 1)

    def contatti(self):
        return self.bro.contatti() + [("Left", self.T["T_K0"], self.T["T_K1"])]

    def nodi(self):
        g = "og_cantina"; k3 = (K, K, K)
        return [dict(nome=g),
                dict(nome="og_cannella", padre=g, mesh="cannella", pos=SPINA, rot=Q_CAN, scala=(K, K, K * ALLUNGA)),
                dict(nome="og_chiave_cannella", padre=g, mesh="chiave_cannella", pos=PERNO, rot=q_chiave(0), scala=k3),
                dict(nome="og_getto_vino", padre=g, mesh="getto_vino", pos=BOCCA_C, scala=(0.001, 0.001, 0.001)),
                dict(nome="og_brocca", padre=g, mesh="brocca", pos=SOPRA, rot=Q_B, scala=k3)]

    def dati(self):
        # libera: mani libere (saluto intero); testa: china alla botte e con la brocca al naso, niente sguardo a chi gioca
        return dict(vicino=VICINO, lato=LATO, libera=[[0, 0.7], [13.4, T_DURATA]], testa=[[1.0, 11.0]],
                    mira=[round(float(v), 4) for v in (SPINA * 0.5 + np.array([0.0, 1.3, 0.1]) * 0.5)])


SCENE = [Cantina]
