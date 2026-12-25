"""Il gesto del focolare (15 secondi, poi ricomincia): gira il sugo e lo assaggia.

Si china sulla pentola, prende il mestolo di legno che sta appoggiato all'orlo, gira tre volte e mezza (la mano fa il
cerchio piccolo, la paletta quello grande sul fondo), lo tira su e si gira verso la stanza (la camera del gioco sta alle
sue spalle, a destra: girata così chi gioca le vede il viso), ci soffia sopra due volte con l'altra mano a coppa sotto
perché non goccioli, assaggia, ci pensa, fa di sì con la testa, si rigira, rimette il mestolo dov'era e si pulisce le
mani nel grembiule.

Le misure vengono da interni.glb (strumento: vedi LEGGIMI) e sono riferite alla postazione del gioco DOPO che mondo.js
l'ha avvicinata al camino di VICINO metri: la pentola è larga 18 cm, sta 20 cm sopra la pietra, con l'orlo a 75 cm.
"""
from scena import *

VICINO = 0.44                                   # di quanto mondo.js avvicina la postazione al camino (metri del mondo)
PENTOLA = M(-0.10, 0.0, 0.95 - VICINO)          # il centro della pentola (x: 10 cm alla sua destra)
ORLO, FONDO = M(0.752), M(0.62)                 # l'orlo e il sotto della pentola
BRODO = PENTOLA + (0, M(0.732), 0)              # il pelo del sugo, due dita sotto l'orlo
LUNGO = K * 0.245                               # dall'impugnatura al centro della paletta
SPESSO = 0.014                                  # dal centro del palmo all'asse del manico

def impugna(presa, asse, dita_verso):
    """la mano destra chiusa sul manico: presa = punto dell'impugnatura, asse = dalla paletta verso il fondo del manico
    (lì va il pollice), dita_verso = più o meno dove puntano le nocche"""
    t = unita(asse); f = unita(np.asarray(dita_verso, float) - np.dot(dita_verso, t) * t); n = np.cross(t, f)
    return dict(pos=np.asarray(presa, float) - SPESSO * n, f=f, n=n)

# a riposo il mestolo sta nella pentola, la paletta al centro del fondo e il manico appoggiato all'orlo, verso la sua destra
ASSE0 = unita((-0.621, 0.751, -0.225))
PALETTA0 = PENTOLA + (0, M(0.67), 0)
PRESA0 = PALETTA0 + LUNGO * ASSE0
MANO0 = impugna(PRESA0, ASSE0, (-0.135, 0.18, 0.973))
ROT0 = qbasi(Y, Z, -ASSE0, MANO0["f"])          # il manico lungo l'asse, il cavo della paletta verso le nocche

# il giro: la paletta fa un cerchio sul fondo, la mano uno più piccolo sopra, spostato verso la sua spalla destra
T_GIRA, PERIODO, GIRI = 2.55, 1.2, 3.5
R_PALETTA, R_MANO, PENDE = 0.042, 0.019, np.array([-0.045, 0.0, -0.035])
def giro(a):
    p = PALETTA0 + R_PALETTA * np.array([np.cos(a), 0, np.sin(a)])
    o = PENDE + (R_MANO - R_PALETTA) * np.array([np.cos(a), 0, np.sin(a)])
    asse = np.array([o[0], np.sqrt(LUNGO ** 2 - o[0] ** 2 - o[2] ** 2), o[2]]) / LUNGO
    return p + LUNGO * asse, asse

T_PRESA, T_LASCIA = 2.0, 12.6


class Focolare(Scena):
    nome = "Focolare"; durata = 15.0; luogo = "focolare"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        pugno = dict(sp=None, polo=(-0.9, -0.45, -0.3), dita=0.86, pollice=0.8, allarga=0.0)
        aperta = dict(sp=None, polo=(-0.9, -0.45, -0.3), dita=0.22, pollice=0.1, allarga=0.2)

        # ---- la destra: prende il mestolo, gira, assaggia, lo rimette
        Dx.k(0, **gr("Right")).k(0.75, **gr("Right"))
        via = MANO0["pos"] - 0.07 * MANO0["n"] + (0, 0.04, -0.03)
        Dx.k(1.6, arco=(-0.08, 0.03, 0.02), **dict(MANO0, pos=via), **aperta)
        Dx.k(1.86, **MANO0, **dict(aperta, dita=0.3)).k(T_PRESA, **MANO0, **pugno)
        n_giri = int(round(GIRI * PERIODO / 0.1))
        for i in range(n_giri + 1):
            a = 2 * np.pi * GIRI * i / n_giri + 0.6
            presa, asse = giro(a)
            Dx.k(T_GIRA + GIRI * PERIODO * i / n_giri, "io" if i == 0 else "l", **impugna(presa, asse, (0.35, -0.1, 0.93)), **pugno)
        t_su = T_GIRA + GIRI * PERIODO                                     # 6,75: smette di girare
        presa, asse = giro(2 * np.pi * GIRI + 0.6)
        Dx.k(t_su + 0.42, **impugna(presa + (0.01, 0.15, -0.03), unita(asse + (-0.25, 0, 0.05)), (0.3, 0.1, 0.95)), **pugno)   # lo sfila dritto
        # davanti alla bocca: il manico un poco di lato e in giù, la punta verso le labbra (tutto di traverso, da davanti,
        # pareva un flauto: collaudo di Godot, giro 12), la paletta col cavo in su
        di_traverso = unita((-0.55, -0.2, 0.81))
        def alla_bocca(paletta, osso, manico=di_traverso):
            m = impugna(np.asarray(paletta, float) + LUNGO * manico, manico, (0.0, 1.0, 0.0))
            return dict(m, sp=osso, polo=(-0.6, -0.75, 0.1), dita=0.86, pollice=0.8, allarga=0.0)
        soffia = alla_bocca((0.0, 1.455, 0.22), "Spine2"); beve = alla_bocca((0.0, 1.49, 0.14), "Head"); pensa = alla_bocca((-0.02, 1.33, 0.30), "Spine2", unita((-0.95, -0.04, 0.31)))
        Dx.k(t_su + 1.05, arco=(-0.03, 0.02, 0.05), **soffia).k(9.0, **soffia)
        Dx.k(9.4, **beve).k(9.95, **beve)
        Dx.k(10.45, **pensa).k(11.35, **pensa)
        presa, asse = giro(2.2)
        Dx.k(11.95, arco=(0, 0.03, 0.04), **impugna(presa + (0, 0.13, -0.02), asse, (0.3, 0.05, 0.95)), **pugno)
        Dx.k(12.42, **MANO0, **pugno).k(T_LASCIA, **MANO0, **pugno).k(T_LASCIA + 0.16, **MANO0, **dict(aperta, dita=0.3))
        Dx.k(13.0, **dict(MANO0, pos=via), **aperta)
        Dx.k(13.55, arco=(-0.05, 0, 0), **gr("Right"))

        # ---- la sinistra: sul fianco mentre gira, a coppa sotto il mestolo quando assaggia
        fianco = dict(sp="Hips", pos=(0.20, 0.99, 0.035), f=(-0.25, -0.62, 0.74), n=(-0.95, 0.15, -0.25), polo=(1.0, 0.1, -0.55), dita=0.4, pollice=0.15, allarga=0.1)
        coppa = dict(sp="Spine2", f=(-0.78, 0.08, 0.62), n=(0.05, 0.96, -0.28), polo=(0.75, -0.65, 0.0), dita=0.38, pollice=0.3, allarga=0.0)
        Sx.k(0, **gr("Left")).k(0.85, **gr("Left"))
        Sx.k(1.75, arco=(0.12, -0.02, 0.03), **fianco).k(t_su + 0.25, **fianco)
        Sx.k(t_su + 1.15, arco=(0.08, -0.03, 0.08), pos=(0.015, 1.36, 0.23), **coppa).k(9.0, pos=(0.015, 1.36, 0.23), **coppa)
        Sx.k(9.4, pos=(0.02, 1.395, 0.18), **coppa).k(9.95, pos=(0.02, 1.395, 0.18), **coppa)
        Sx.k(10.45, pos=(0.02, 1.25, 0.28), **coppa).k(11.1, pos=(0.02, 1.25, 0.28), **coppa)
        Sx.k(11.95, arco=(0.06, 0, 0.04), **gr("Left")).k(13.55, **gr("Left"))
        for i, t in enumerate((13.82, 14.08, 14.34, 14.6)):            # si puliscono nel grembiule
            for lato, mano, verso in (("Left", Sx, 1), ("Right", Dx, -1)):
                p = np.array(gr(lato)["pos"]) + (0, verso * (0.03 if i % 2 else -0.03) - 0.02, 0.004)
                mano.k(t, **dict(gr(lato), pos=p, dita=0.28))
        Sx.k(14.85, **gr("Left")).k(15, **gr("Left")); Dx.k(14.85, **gr("Right")).k(15, **gr("Right"))

        # ---- il corpo
        def posa(t, china, gira=0.0, lato=0.0, giu=0.0, avanti=0.0, dx=0.0, anca=0.0, imb=0.0):
            self.schiena.k(t, (china * G, lato * G, gira * G)); self.bacino.k(t, (dx, -giu, avanti)); self.bacino_rot.k(t, (imb * G, anca * G, 0))
        sopra = (34, -5, -2, .04, -.04, -.01, 20)                          # china sulla pentola
        girata = dict(gira=-36, dx=-.035, avanti=-.03, imb=-46)            # voltata verso la stanza, alla sua destra
        posa(0, 0); posa(0.7, 0); posa(1.75, *sopra); posa(t_su + 0.2, *sopra)
        posa(t_su + 1.1, 7, anca=2, **girata); posa(7.95, 7, anca=2, **girata)
        posa(8.12, 11, anca=3, **girata); posa(8.42, 7, anca=2, **girata); posa(8.6, 11, anca=3, **girata); posa(8.95, 6, anca=2, **girata)   # i due soffi
        posa(9.45, 1, anca=-1, **girata); posa(9.95, 1, anca=-1, **girata)                                                                   # beve: si raddrizza
        posa(10.5, 3, lato=2, **girata); posa(11.25, 3, **girata)
        posa(12.05, *sopra); posa(12.75, *sopra); posa(13.6, 0); posa(15, 0)
        # i piedi: per voltarsi apre il destro (un passo indietro e in fuori) e fa perno sul sinistro; poi torna
        pd, ps = self.piede["Right"], self.piede["Left"]
        aperto = (-0.075, 0, -0.10, 0, -62 * G); perno = (0.0, 0, 0.0, 0, -24 * G)
        pd.k(t_su + 0.22, (0, 0, 0, 0, 0)).k(t_su + 0.44, (-0.04, 0.05, -0.05, 0.1, -35 * G)).k(t_su + 0.66, aperto).k(11.3, aperto).k(11.52, (-0.04, 0.05, -0.05, 0.1, -30 * G)).k(11.74, (0, 0, 0, 0, 0))
        ps.k(t_su + 0.6, (0, 0, 0, 0, 0)).k(t_su + 0.8, (0, 0, 0, 0.1, -12 * G)).k(t_su + 1.0, perno).k(11.6, perno).k(11.8, (0, 0, 0, 0.1, -12 * G)).k(12.0, (0, 0, 0, 0, 0))
        self.gira_peso = Traccia(0.0).k(T_GIRA - 0.3, 0).k(T_GIRA + 0.3, 1).k(t_su - 0.2, 1).k(t_su + 0.2, 0).k(15, 0)

        # ---- lo sguardo e la testa
        in_pentola = BRODO + (0, 0.02, 0); davanti = (0.0, 1.45, 3.0)
        g = self.guarda = Traccia(davanti).k(0.5, davanti).k(1.3, in_pentola).k(11.5, in_pentola).k(12.8, in_pentola).k(13.6, (0, 0.95, 0.4)).k(14.5, (0, 0.95, 0.4)).k(14.9, davanti).k(15, davanti)
        # girata verso la stanza la testa non insegue un punto: la muovo io (guarda il mestolo, soffia, beve, ci pensa, fa sì)
        self.guarda_peso = Traccia(1.0).k(t_su + 0.3, 1).k(t_su + 0.9, 0).k(11.35, 0).k(11.95, 1).k(15, 1)
        te = self.testa.k(0, (0, 0, 0)).k(t_su + 0.3, (0, 0, 0)).k(t_su + 1.0, (-4 * G, 20 * G, 0)).k(7.95, (-4 * G, 20 * G, 0))
        te.k(8.12, (-4 * G, 26 * G, 0)).k(8.42, (-4 * G, 20 * G, 0)).k(8.6, (-4 * G, 26 * G, 0)).k(8.95, (-4 * G, 19 * G, 0))          # soffia
        te.k(9.2, (-3 * G, 14 * G, 0)).k(9.5, (0, -6 * G, 0)).k(9.92, (0, -6 * G, 0))                                              # beve col mento in su
        te.k(10.45, (-22 * G, -12 * G, 5 * G)).k(10.9, (-22 * G, -12 * G, 5 * G))                                                   # ci pensa, gli occhi alla stanza
        te.k(11.06, (-14 * G, 9 * G, 0)).k(11.22, (-14 * G, -2 * G, 0)).k(11.38, (-10 * G, 8 * G, 0)).k(11.6, (0, 0, 0)).k(15, (0, 0, 0))   # sì, è buono
        self.fiato = 1.1
        self.in_mano = Traccia(0.0).k(1.88, 0).k(T_PRESA, 1).k(T_LASCIA - 0.14, 1).k(T_LASCIA, 0).k(15, 0)

    def corpo(self, t):
        c = super().corpo(t); w = float(self.gira_peso(t)[0])
        if w > 0:                                   # il busto accompagna il giro
            a = 2 * np.pi * (t - T_GIRA) / PERIODO + 0.6
            c["schiena"] = c["schiena"] + w * G * np.array([1.3 * np.sin(a), 1.2 * np.cos(a), 2.2 * np.cos(a)])
            c["bacino"] = c["bacino"] + w * np.array([0.004 * np.cos(a), 0, 0.003 * np.sin(a)])
        return c

    def oggetti(self, t, S):
        f, n, _ = S.assi_mano("Right")
        gira = qbasi(MANO0["f"], MANO0["n"], f, n)
        pos = S.palmo("Right") + qrot(gira, PRESA0 - MANO0["pos"])
        w = float(self.in_mano(t)[0])
        return {"og_mestolo": (PRESA0 + (pos - PRESA0) * w, qslerp(ROT0, qmul(gira, ROT0), w), (K, K, K))}

    def nodi(self):
        g = "og_focolare"; k3 = (K, K, K)
        return [dict(nome=g),
                dict(nome="og_brodo", padre=g, mesh="brodo", pos=BRODO, scala=k3),
                dict(nome="og_mestolo", padre=g, mesh="mestolo", pos=PRESA0, rot=ROT0, scala=k3)]

    def dati(self):
        # libera: quando non tiene il mestolo (saluto con la mano; altrove un cenno col capo, da sopra la spalla)
        # mira: dove guarda la camera durante il gesto, perché mani e viso stiano sopra il pannello delle ricette
        # testa: girata verso la stanza col mestolo alla bocca la testa la muove la scena, lo sguardo verso chi gioca si spegne
        return dict(vicino=VICINO, libera=[[0, 1.8], [12.8, 15]], testa=[[7.6, 11.6]], mira=[round(float(v), 4) for v in M(-0.05, 1.15, 0.30)])


SCENE = [Focolare]
