"""Il gesto del forno (12 secondi, poi ricomincia): apre lo sportello, sente il caldo, guarda il pane, richiude.

Diciassette passi di ricetta mandano la nonna al forno (l'atto «oven»). La bocca è vera (interni.py, I3): un arco
scavato nel muretto, una galleria di 22 cm e dentro il buio della camera di cottura; sulla soglia della galleria c'è la
pagnotta. Il chiusino di lamiera, con la maniglia a staffa, sta appoggiato davanti alla bocca.

Con la sinistra prende la maniglia dall'alto, tira lo sportello fuori di qualche centimetro e lo porta al fianco
sinistro, il gomito piegato, come si tiene un coperchio. Avvicina il palmo destro alla bocca per sentire il caldo e lo
ritira; appoggia la destra al bordo della lastra di pietra e si china a guardare il pane nella galleria; si rialza,
riporta lo sportello alla bocca e lo spinge al suo posto; si pulisce le mani nel grembiule.

La pala resta appoggiata al fianco del basamento: con la nonna a 45 cm dalla bocca, nell'angolo, una pala di un metro
non entra nella bocca senza passare nel muro o in lei (D-58). Le posizioni vengono dagli Empty TOCCO_forno_* di
interni-arredi.glb (tocchi_arredi.py); `controlla.py Forno` misura che la mano sia davvero sulla maniglia.
"""
from scena import *
from prese import Oggetto, mano_porta
from tocchi import Luogo

VICINO, LATO = 0.15, 0.0                       # metri del mondo: li legge anche mondo.js (dati della scena)
L = Luogo("forno", VICINO, LATO)
BOCCA, PANE, PIANO = L.p("bocca"), L.p("pane"), L.p("piano")
SU_ = np.array([0.0, 1.0, 0.0])
FUORI = unita(np.array([L.asse("bocca")[0], 0.0, L.asse("bocca")[2]]))     # dalla bocca verso di lei
DENTRO = -FUORI
# il chiusino: origine in basso al centro della faccia di dietro; la lastra cresce verso FUORI, la maniglia a 0,19 m
# d'altezza sporge 4,5 cm. A riposo sta davanti alla bocca, dritto
Q_BOCCA = qbasi(np.array([0.0, 1.0, 0.0]), np.array([0.0, 0.0, -1.0]), SU_, FUORI)
MANIGLIA = BOCCA + SU_ * M(0.19) + FUORI * M(0.045)
CENTRO_BOCCA = BOCCA + SU_ * M(0.16)            # a metà dell'arco della bocca
T_DURATA = 12.0


def chiusino_a(maniglia):
    """la posa del chiusino (pos, rot) quando la maniglia sta in «maniglia», sempre dritto e girato verso di lei"""
    return np.asarray(maniglia, float) - SU_ * M(0.19) - FUORI * M(0.045), Q_BOCCA


class Forno(Scena):
    nome = "Forno"; durata = T_DURATA; luogo = "forno"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        stretta = dict(sp=None, dita=0.66, pollice=0.5, allarga=0.0)
        aperta = dict(sp=None, dita=0.2, pollice=0.15, allarga=0.15)
        polo_s = (1.0, 0.0, 0.0); polo_d = (-0.9, -0.45, -0.35)

        # ---- gli oggetti
        self.chi = Oggetto("og_chiusino", BOCCA, Q_BOCCA)

        # ---- la sinistra: la maniglia presa dall'alto, le dita che girano dietro la staffa
        PRESA = dict(pos=MANIGLIA + SU_ * M(0.024) + DENTRO * M(0.006), f=unita(DENTRO - 0.3 * SU_), n=unita(-SU_ + 0.4 * DENTRO))
        # la presa girata intorno alla staffa, le nocche verso l'altro fianco: con le dita dritte nel forno il polso
        # sinistro stava a 90 gradi. Lo sportello non cambia (lo porta dalla posa a posa, qualunque sia la mano)
        gp = qmul(qasse(Y, -60 * G), qasse(X, 15 * G))
        PRESA = dict(pos=MANIGLIA + qrot(gp, PRESA["pos"] - MANIGLIA), f=qrot(gp, PRESA["f"]), n=qrot(gp, PRESA["n"]))
        P0 = (BOCCA, Q_BOCCA)
        fuori = chiusino_a(MANIGLIA + FUORI * M(0.075) + SU_ * M(0.012))           # tirato fuori dalla bocca
        # nel gioco il bordo davanti della lastra di pietra è a 0,25 m davanti a lei, alta 1,0 (misurato nella casa di
        # Godot; il punto TOCCO dice 0,325): lo sportello le passa sopra (tirato fuori ha il fondo a 1,01) e poi le sta
        # davanti, con la lamiera (4,7 cm oltre la maniglia) prima del bordo, mai attraverso
        mezzo = chiusino_a(np.array([0.05, 1.22, 0.19]))                           # verso di lei, sopra la lastra
        fianco = chiusino_a(np.array([0.30, 0.95, 0.16]))                          # tenuto al fianco sinistro
        china_ = chiusino_a(np.array([0.36, 0.86, 0.12]))                          # mentre lei si china (il polso lo inclina: la cima va indietro)
        mano = lambda posa: mano_porta(PRESA, P0[0], P0[1], posa[0], posa[1])
        sopra = dict(PRESA, pos=PRESA["pos"] + SU_ * 0.035 + FUORI * 0.03)
        Sx.k(0, **gr("Left")).k(0.6, **gr("Left"))
        Sx.k(1.35, arco=(0.05, 0.06, 0.02), **sopra, polo=polo_s, **aperta)
        Sx.k(1.55, **PRESA, polo=polo_s, **aperta).k(1.68, **PRESA, polo=polo_s, **stretta)
        T_C0, T_C1 = 1.72, 9.6
        self.chi.prendi("Left", T_C0, T_C1, PRESA)
        Sx.k(1.78, **PRESA, polo=polo_s, **stretta)
        Sx.k(2.2, "l", **mano(fuori), polo=polo_s, **stretta)
        Sx.k(2.5, **mano(mezzo), polo=polo_s, **stretta).k(3.05, **mano(fianco), polo=polo_s, **stretta)
        Sx.k(5.3, **mano(fianco), polo=polo_s, **stretta).k(5.9, **mano(china_), polo=polo_s, **stretta)
        Sx.k(7.3, **mano(china_), polo=polo_s, **stretta).k(7.9, **mano(fianco), polo=polo_s, **stretta)
        Sx.k(8.45, **mano(mezzo), polo=polo_s, **stretta).k(8.85, **mano(fuori), polo=polo_s, **stretta)
        Sx.k(9.3, "l", **PRESA, polo=polo_s, **stretta).k(9.62, **PRESA, polo=polo_s, **stretta)
        Sx.k(9.75, **PRESA, polo=polo_s, **aperta).k(9.95, **sopra, polo=polo_s, **aperta)

        # ---- la destra: il palmo davanti alla bocca a sentire il caldo, poi sul bordo della lastra
        # le dita in su e verso l'altra spalla: ritte in su, col gomito basso, il polso stava a 100 gradi
        dita_c = unita((0.62, 0.62, 0.48))
        caldo = dict(pos=CENTRO_BOCCA + FUORI * M(0.15) + (-0.015, 0, 0), f=dita_c, n=unita(DENTRO - dita_c * np.dot(dita_c, DENTRO)))
        Dx.k(0, **gr("Right")).k(3.0, **gr("Right"))
        Dx.k(3.65, arco=(-0.05, 0.06, 0.0), **caldo, polo=polo_d, dita=0.12, pollice=0.1, allarga=0.35)
        Dx.k(4.1, **dict(caldo, pos=caldo["pos"] + FUORI * 0.02 + (0.01, 0.01, 0)), polo=polo_d, dita=0.12, pollice=0.1, allarga=0.35)
        Dx.k(4.45, **dict(caldo, pos=caldo["pos"] + DENTRO * 0.015), polo=polo_d, dita=0.12, pollice=0.1, allarga=0.35)
        Dx.k(4.7, **dict(caldo, pos=caldo["pos"] + FUORI * 0.07 + (0, -0.02, 0)), polo=polo_d, dita=0.35, pollice=0.3, allarga=0.1)   # scotta: la ritira
        # sul bordo della lastra, a destra della bocca, le dita verso il muretto
        lastra = dict(pos=np.array([-0.25, PIANO[1] + M(0.035), PIANO[2] - M(0.025)]), f=unita((0.06, -0.05, 1.0)), n=(0.0, -1.0, 0.0))
        gomito_su = (-0.9, 0.25, -0.35)                       # gomito alto: col gomito basso l'avambraccio tagliava il bordo
        Dx.k(5.4, arco=(0, 0.05, 0), **dict(lastra, pos=lastra["pos"] + SU_ * 0.04), polo=gomito_su, dita=0.2, pollice=0.2, allarga=0.2)
        Dx.k(5.65, **lastra, polo=gomito_su, dita=0.18, pollice=0.2, allarga=0.25).k(7.35, **lastra, polo=gomito_su, dita=0.18, pollice=0.2, allarga=0.25)
        Dx.k(7.7, **dict(lastra, pos=lastra["pos"] + SU_ * 0.04), polo=gomito_su, dita=0.25, pollice=0.2, allarga=0.15)
        Dx.k(8.4, arco=(-0.03, 0.04, 0), **gr("Right"))

        # ---- le due mani si puliscono nel grembiule, poi a riposo
        def strofina(lato, dx, dy=0.0):
            g = gr(lato); return dict(g, pos=np.asarray(g["pos"], float) + (dx, dy, 0.0))
        Dx.k(9.75, **gr("Right"))
        for i, t in enumerate((10.15, 10.45, 10.75, 11.05)):
            s = 1 if i % 2 == 0 else -1
            Dx.k(t, **strofina("Right", -0.03 * s, -0.04)); Sx.k(t, **strofina("Left", 0.03 * s, -0.025))
        Dx.k(11.5, **gr("Right")).k(T_DURATA, **gr("Right"))
        Sx.k(11.5, **gr("Left")).k(T_DURATA, **gr("Left"))
        self.T = dict(T_C0=T_C0, T_C1=T_C1)

        # ---- il corpo. gira < 0: il busto verso destra (la spalla sinistra avanti, per la maniglia al centro)
        def posa(t, china, gira=0.0, lato=0.0, giu=0.0, avanti=0.0, dx=0.0, anca=0.0, imb=0.0):
            self.schiena.k(t, (china * G, lato * G, gira * G)); self.bacino.k(t, (dx, -giu, avanti)); self.bacino_rot.k(t, (imb * G, anca * G, 0))
        posa(0, 0); posa(0.6, 0)
        posa(1.5, 9, gira=-9, anca=4, avanti=0.01); posa(1.8, 9, gira=-9, anca=4, avanti=0.01)
        posa(2.2, 6, gira=-6, anca=2); posa(3.05, 3, gira=4, imb=3, dx=0.01)                   # lo sportello al fianco
        posa(3.7, 7, gira=-5, anca=3, avanti=0.01, imb=3, dx=0.01); posa(4.45, 8, gira=-5, anca=3, avanti=0.01, imb=3, dx=0.01)
        posa(4.75, 4, gira=-3, imb=3, dx=0.01)                                                 # scotta: si tira indietro
        sbircia = dict(gira=-6, anca=12, giu=0.03, avanti=-0.02, imb=2, dx=0.005)
        posa(5.4, 12, **dict(sbircia, anca=6, giu=0.015)); posa(6.1, 22, **sbircia); posa(7.0, 23, **sbircia)
        posa(7.75, 8, gira=-2, anca=3); posa(8.4, 6, gira=-3, anca=2)
        posa(8.9, 9, gira=-9, anca=4, avanti=0.01); posa(9.65, 9, gira=-9, anca=4, avanti=0.01)
        posa(10.1, 5, anca=2); posa(11.0, 5, anca=2); posa(11.6, 0); posa(T_DURATA, 0)
        # il peso sul piede destro mentre si china (il tallone sinistro si alza appena)
        ps = self.piede["Left"]
        ps.k(5.2, (0, 0, 0, 0, 0)).k(5.9, (0, 0, 0, 0.05, 0)).k(7.3, (0, 0, 0, 0.05, 0)).k(7.9, (0, 0, 0, 0, 0))

        # ---- lo sguardo: la maniglia, lo sportello che esce, la bocca, il pane in fondo, di nuovo la bocca
        davanti = (0.0, 1.45, 3.0); dentro = CENTRO_BOCCA + DENTRO * 0.2
        g = self.guarda = Traccia(davanti).k(0.5, davanti).k(1.1, MANIGLIA).k(2.0, MANIGLIA + FUORI * 0.06)
        g.k(2.8, dentro).k(4.8, dentro).k(5.6, PANE + SU_ * 0.05).k(7.3, PANE + SU_ * 0.05).k(8.3, MANIGLIA + FUORI * 0.06)
        g.k(9.5, MANIGLIA).k(10.2, (0.0, 0.9, 0.5)).k(11.0, (0.0, 0.9, 0.5)).k(11.8, davanti).k(T_DURATA, davanti)
        self.guarda_peso = Traccia(1.0)
        self.fiato = 1.0

    def oggetti(self, t, S):
        return {self.chi.nodo: self.chi(t, S)}

    def contatti(self):
        return self.chi.contatti()

    def nodi(self):
        g = "og_forno"; k3 = (K, K, K)
        # la pala, ferma: il piede a terra accanto al basamento, il manico appoggiato al fianco (a 0,84 m). Il manico è
        # il +Y della maglia; la paletta piatta contro il muro (il suo -Z guarda fuori dal muro, verso est)
        piede, cima = L.p("pala"), L.p("pala_cima")
        est = np.array([L.sinistra[0], 0.0, L.avanti[0]])        # il +X di Blender (fuori dal fianco del basamento)
        q_pala = qbasi(np.array([0.0, 1.0, 0.0]), np.array([0.0, 0.0, -1.0]), unita(cima - piede), unita(est))
        return [dict(nome=g),
                dict(nome="og_chiusino", padre=g, mesh="chiusino", pos=BOCCA, rot=Q_BOCCA, scala=k3),
                dict(nome="og_pagnotta", padre=g, mesh="pagnotta", pos=PANE, scala=k3),
                dict(nome="og_pala", padre=g, mesh="pala", pos=piede + unita(est) * M(0.02), rot=q_pala, scala=k3)]

    def dati(self):
        # libera: mani libere (saluto intero); testa: sente il caldo e guarda il pane, niente sguardo a chi gioca
        return dict(vicino=VICINO, lato=LATO, libera=[[0, 1.2], [11.5, T_DURATA]], testa=[[2.6, 8.2]],
                    mira=[round(float(v), 4) for v in (CENTRO_BOCCA * 0.5 + np.array([0.0, 1.3, 0.1]) * 0.5)])


SCENE = [Forno]
