"""Due lavori in più, solo Godot (entrano con scene_nuove.py): al focolare mette un legnetto sulla brace, all'orto
semina pescando i semi dalla tasca del grembiule. Sono il secondo gesto del loro luogo: i dati che il gioco legge
(libera, testa, mira) portano il nome della clip in coda, per non coprire quelli del primo."""
from scena import *
from prese import Oggetto

# ------------------------------------------------------------------ legna
# la brace di interni.glb vista dalla postazione: 0,52 m da terra (nel mondo), mezzo metro davanti a lei, sotto la pentola
VICINO_FOCOLARE = 0.44
R_LEGNO, L_LEGNO = 0.024, 0.34
CATASTA = np.array([-0.40, 0.0, 0.08])                    # alla sua destra, per terra
IN_CIMA = CATASTA + (0, 0.42, 0)                          # il legnetto di sopra: quello che prende
NEL_FUOCO = np.array([-0.10, float(M(0.52)) + R_LEGNO, 0.40])
PRESA_Z = -0.06                                           # lo stringe verso il fondo: la punta va nella brace
T_PRENDE, T_LASCIA = 2.2, 4.3
# nel fuoco c'è già un ciocco che arde (sta nella maglia della catasta): il suo si posa sopra e poi si assesta su quello.
# Prima rimpiccioliva e spariva in un secondo (23/12); adesso non sparisce mai niente
SOPRA_IL_CIOCCO = NEL_FUOCO + (0.008, R_LEGNO * 1.75, 0.004)


class Legna(Scena):
    nome = "Legna"; durata = 9.0; luogo = "focolare"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        sopra = np.array([0.0, R_LEGNO + 0.012, PRESA_Z])
        presa = dict(sp=None, pos=IN_CIMA + sopra, f=unita((0.85, -0.45, 0.2)), n=unita((0.1, -1.0, 0.0)), polo=(-0.9, -0.2, -0.4))
        aperta = dict(presa, dita=0.2, pollice=0.15, allarga=0.1); stretta = dict(presa, dita=0.72, pollice=0.6, allarga=0.0)
        a = lambda dove, **kw: dict(stretta, pos=np.asarray(dove, float) + sopra, **kw)
        self.ramo = Oggetto("og_legnetto", IN_CIMA, scala=(1, 1, 1))
        self.ramo.prendi("Right", T_PRENDE, T_LASCIA, presa, (SOPRA_IL_CIOCCO, QI))

        Dx.k(0, **gr("Right")).k(0.8, **gr("Right"))
        Dx.k(1.75, arco=(-0.06, 0.08, 0), **dict(aperta, pos=presa["pos"] + (0, 0.07, 0)))
        Dx.k(2.05, **aperta).k(T_PRENDE, **stretta).k(2.35, **stretta)
        Dx.k(2.8, **a(IN_CIMA + (0.03, 0.12, 0.0))).k(3.4, **a(SOPRA_IL_CIOCCO + (-0.03, 0.05, -0.12), polo=(-0.9, -0.4, -0.3)))
        Dx.k(4.05, **a(SOPRA_IL_CIOCCO, polo=(-0.9, -0.4, -0.3))).k(T_LASCIA, **a(SOPRA_IL_CIOCCO, polo=(-0.9, -0.4, -0.3)))
        Dx.k(4.5, **dict(a(SOPRA_IL_CIOCCO, polo=(-0.9, -0.4, -0.3)), dita=0.2, pollice=0.15))
        Dx.k(5.1, arco=(-0.05, 0.08, -0.04), **gr("Right"))
        ginocchio = dict(sp="Hips", pos=(0.135, 0.80, 0.16), f=(-0.2, -0.75, 0.65), n=(-0.1, -0.65, -0.75), dita=0.3, pollice=0.25, polo=(1.0, -0.2, -0.4), allarga=0.0)
        Sx.k(0, **gr("Left")).k(0.8, **gr("Left")).k(1.7, **ginocchio).k(4.3, **ginocchio).k(5.1, **gr("Left"))
        # si batte le mani per togliere la segatura, poi le passa sul grembiule
        for i, t in enumerate((5.9, 6.15, 6.4, 6.65)):
            largo = 0.075 if i % 2 == 0 else 0.018
            Dx.k(t, sp="Spine2", pos=(-largo, 1.07, 0.27), f=(0.25, 0.25, 0.93), n=(1.0, 0.05, -0.2), dita=0.1, pollice=0.05, polo=(-0.85, -0.6, -0.2))
            Sx.k(t, sp="Spine2", pos=(largo, 1.07, 0.27), f=(-0.25, 0.25, 0.93), n=(-1.0, 0.05, -0.2), dita=0.1, pollice=0.05, polo=(0.85, -0.6, -0.2))
        for i, t in enumerate((7.2, 7.55)):
            for lato, m in (("Left", Sx), ("Right", Dx)):
                g = gr(lato); s = (1 if lato == "Left" else -1) * (1 if i == 0 else -1)
                m.k(t, **dict(g, pos=np.asarray(g["pos"], float) + (0.02 * s, -0.05, 0.0)))
        Dx.k(8.1, **gr("Right")).k(9, **gr("Right")); Sx.k(8.1, **gr("Left")).k(9, **gr("Left"))

        # ---- il corpo: si accovaccia voltata un poco a destra, poi si raddrizza
        def posa(t, china, gira=0.0, giu=0.0, avanti=0.0, anca=0.0, dx=0.0):
            self.schiena.k(t, (china * G, 0, gira * G)); self.bacino.k(t, (dx, -giu, avanti)); self.bacino_rot.k(t, (0, anca * G, 0))
        # si piega sulle ginocchia col busto quasi dritto: china in avanti la testa finiva sopra la brace, accanto alla pentola
        basso = dict(giu=0.41, avanti=-0.15, anca=24)
        posa(0, 0); posa(0.8, 0)
        posa(1.8, 16, gira=-22, dx=-0.05, **basso); posa(2.4, 16, gira=-22, dx=-0.05, **basso)
        posa(3.2, 14, gira=-6, giu=0.30, avanti=-0.12, anca=20)
        posa(4.0, 18, giu=0.29, avanti=-0.09, anca=22); posa(4.35, 18, giu=0.29, avanti=-0.09, anca=22)
        posa(5.4, 2); posa(7.0, 3); posa(7.5, 7); posa(8.1, 0); posa(9, 0)
        davanti = (0.0, 1.45, 3.0)
        g = self.guarda = Traccia(davanti).k(0.6, davanti).k(1.4, IN_CIMA).k(2.4, IN_CIMA).k(3.3, NEL_FUOCO)
        g.k(5.0, NEL_FUOCO).k(5.8, (0.0, 0.9, 0.5)).k(7.3, (0.0, 0.9, 0.5)).k(8.2, davanti).k(9, davanti)
        self.guarda_peso = Traccia(1.0)

    def oggetti(self, t, S):
        p, q, sc = self.ramo(t, S)
        # si assesta piano sul ciocco che arde, fino a coincidere con quello; lì, coperto, torna in cima alla catasta
        # (dove ne sta uno identico): il salto non si vede né di qua né di là
        if t >= T_LASCIA:
            u = min(1.0, max(0.0, (t - 5.4) / 2.6)); u = u * u * (3 - 2 * u)
            p = SOPRA_IL_CIOCCO + (NEL_FUOCO - SOPRA_IL_CIOCCO) * u
        if t >= 8.2: p = IN_CIMA
        return {"og_legnetto": (p, q, sc)}

    def nodi(self):
        return [dict(nome="og_legnetto", padre="og_focolare", mesh="legnetto", pos=IN_CIMA),
                dict(nome="og_catasta", padre="og_focolare", mesh="catasta", pos=CATASTA)]

    def dati(self):
        return dict(libera_Legna=[[0, 1.2], [7.8, 9]], testa_Legna=[[1.0, 5.2]],
                    mira_Legna=[round(float(v), 4) for v in (NEL_FUOCO * 0.6 + np.array([-0.05, 0.85, 0.05]) * 0.4)])

# ------------------------------------------------------------------ semina
LANCI = (0.9, 3.1, 5.3)          # quando comincia ognuna delle tre seminate
DURA_LANCIO = 0.8                # s dalla presa nel sacchetto al momento in cui i semi partono
# il sacchetto dei semi: prima la sinistra stringeva al grembiule un sacchetto che non c'era (23/12). Lo tira fuori
# dalla tasca, lo regge sul palmo davanti alla pancia, e alla fine lo rimette
T_FUORI, T_DENTRO = (0.3, 0.6), (7.0, 7.35)
ALTO_SACCO = 0.11                # dalla base alla bocca (la maglia «sacchetto» di aggiungi_godot.py)
REGGE = dict(sp="Spine2", pos=(0.075, 1.0, 0.27), f=(-0.8, 0.0, 0.6), n=(0.0, 1.0, 0.0), dita=0.3, pollice=0.25, allarga=0.0,
             polo=(1.0, -0.5, -0.35))


class Semina(Scena):
    nome = "Semina"; durata = 8.0; luogo = "orto"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        tasca = dict(sp="Hips", pos=(0.105, 0.90, 0.19), f=(-0.35, -0.9, 0.1), n=(-0.05, -0.1, -1.0), dita=0.6, pollice=0.5, allarga=0.0, polo=(1.0, -0.3, -0.45))
        # la destra pesca nel sacchetto, carica di lato e spande a ventaglio da sinistra a destra
        pesca = dict(sp="Spine2", pos=(0.045, 1.17, 0.265), f=(0.55, -0.75, 0.35), n=(0.1, -0.5, -0.85), dita=0.55, pollice=0.55, allarga=0.0, polo=(-0.85, -0.6, 0.0))
        carica = dict(sp="Spine2", pos=(-0.04, 1.08, 0.32), f=(0.7, 0.0, 0.7), n=(0.0, -0.9, -0.4), dita=0.85, pollice=0.65, allarga=0.0, polo=(-0.9, -0.5, -0.2))
        lancia = dict(sp="Spine2", pos=(-0.20, 1.14, 0.45), f=(-0.15, 0.05, 1.0), n=(0.15, 1.0, 0.0), dita=0.1, pollice=0.05, allarga=0.5, polo=(-0.8, -0.65, -0.2))
        fine = dict(lancia, pos=(-0.47, 1.14, 0.22), f=(-0.8, 0.05, 0.6), n=(0.25, 0.95, 0.15), dita=0.04, allarga=0.75)
        Dx.k(0, **gr("Right")).k(0.3, **gr("Right"))
        for t in LANCI:
            Dx.k(t, arco=(-0.03, 0.05, 0.05), **pesca).k(t + 0.18, **pesca)
            Dx.k(t + 0.5, arco=(-0.02, 0.02, 0.03), **carica).k(t + DURA_LANCIO, **lancia).k(t + 1.15, **fine).k(t + 1.4, **fine)
        Dx.k(7.4, arco=(-0.02, 0.02, 0.03), **gr("Right")).k(8, **gr("Right"))
        Sx.k(0, **gr("Left")).k(T_FUORI[0], arco=(0.02, 0, 0.02), **tasca).k(T_FUORI[1], **tasca)
        Sx.k(1.2, arco=(0.03, 0, 0.05), **REGGE).k(6.6, **REGGE)
        Sx.k(T_DENTRO[0], arco=(0.03, 0, 0.05), **tasca).k(T_DENTRO[1], **tasca).k(7.75, **gr("Left")).k(8, **gr("Left"))
        self.schiena.k(0, (0, 0, 0)).k(0.3, (0, 0, 0))
        davanti = (0.0, 1.45, 3.0); terra = (0.0, 0.05, 1.5); sacco = (0.04, 1.08, 0.27)
        g = self.guarda = Traccia(davanti).k(0.4, davanti)
        for t in LANCI:
            self.schiena.k(t + 0.05, (7 * G, 0, 6 * G)).k(t + 0.5, (5 * G, 0, 8 * G)).k(t + DURA_LANCIO + 0.1, (8 * G, 0, -4 * G)).k(t + 1.4, (6 * G, 0, -16 * G))
            g.k(t + 0.05, sacco).k(t + DURA_LANCIO, terra).k(t + 1.35, (-1.0, 0.05, 1.0))
            self.bacino.k(t, (0.015, -0.01, 0)).k(t + DURA_LANCIO + 0.2, (-0.02, -0.015, 0.02))
        self.schiena.k(7.5, (0, 0, 0)).k(8, (0, 0, 0)); g.k(7.6, davanti).k(8, davanti)
        self.bacino.k(7.4, (0, 0, 0)).k(8, (0, 0, 0))
        self.guarda_peso = Traccia(1.0)

    def oggetti(self, t, S):
        f, n, _ = S.assi_mano("Left")
        def liscio(x): x = min(1.0, max(0.0, x)); return x * x * (3 - 2 * x)
        # compare mentre la mano risale dalla tasca e se n'è già andato quando ci torna: col palmo girato verso il
        # grembiule il sacco finiva sul polso
        v = liscio((t - 0.65) / 0.35) * (1.0 - liscio((t - 6.7) / 0.3))
        # dritto sul palmo (la sinistra fuori dalla tasca lo porta su)
        return {"og_sacchetto": (S.palmo("Left") + n * 0.012 + f * 0.012, QI, (K * max(0.001, v),) * 3)}

    def nodi(self):
        return [dict(nome="og_sacchetto", padre="og_orto", mesh="sacchetto", pos=(0.1, 0.9, 0.19), scala=(0.001,) * 3)]

    def dati(self):
        return dict(libera_Semina=[[0, 0.3], [7.4, 8]], testa_Semina=[])


SCENE = [Legna, Semina]
