"""I gesti aggiunti per la versione Godot: Dispensa (~12 s), Uliveto (~14 s), Serve (~6 s), Porta (lo strato delle
braccia che portano il piatto camminando) e, in scene_parole.py, le mani che accompagnano le parole e le reazioni al
tocco. Entrano nella copia del modello che va a Godot (aggiungi_godot.py): il GLB del gioco three.js non cambia."""
from scena import *
from prese import presa_di_lato
from scene_parole import PARLANDO, REAZIONI
from scene_lavori import SCENE as LAVORI, R_LEGNO, L_LEGNO, IN_CIMA, NEL_FUOCO, CATASTA
from scene_impasto import SCENE as IMPASTO
from scene_pentola import SCENE as PENTOLA
from scene_attesa import SCENE as ATTESA
from scene_pause import SCENE as PAUSE

# ------------------------------------------------------------------ dispensa
VICINO_DISPENSA = 0.2                                      # la postazione si accosta alla credenza (luoghi.gd VICINO)
CIMA = M(1.18)                                             # il piano della credenza
BARATTOLO = np.array([-0.12, float(CIMA), float(M(0.48))])
R_BAR, H_BAR = 0.064 * K, 0.158 * K                        # la maglia «barattolo»: 12,8 cm di larghezza, 15,8 di altezza

class Dispensa(Scena):
    nome = "Dispensa"; durata = 12.0; luogo = "dispensa"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        stretta = dict(sp=None, dita=0.62, pollice=0.55, allarga=0.0, polo=(-0.9, -0.45, -0.3))
        aperta = dict(stretta, dita=0.18, pollice=0.12, allarga=0.15)
        # la destra stringe il fianco del barattolo (a metà) e lo porta: da lì il barattolo è «mano + scarto»
        P = presa_di_lato(BARATTOLO + (0, H_BAR * 0.45, 0), np.array([0.25, 0, 1.0]), R_BAR, "Right")
        self.presa = P; self.scarto = BARATTOLO - P["pos"]
        # il vaso non sale mai al viso: ai 1,385 di prima la cima arrivava sopra gli occhi e le entrava in fronte di
        # 3 cm («mangia il formaggio», 23/12). Si tiene al petto ed è il naso che scende: cima 4-6 cm sotto il naso
        petto = np.array([-0.07, 1.06, 0.28]); naso = np.array([-0.03, 1.135, 0.285])
        a = lambda base, **kw: dict(dict(P, pos=base + (P["pos"] - BARATTOLO)), **stretta, **kw)
        Dx.k(0, **gr("Right")).k(0.8, **gr("Right"))
        Dx.k(1.6, arco=(-0.05, 0.03, 0), **dict(P, pos=P["pos"] - unita(P["n"]) * 0.06, **aperta))
        Dx.k(2.0, **dict(P, **aperta)).k(2.3, **dict(P, **stretta))
        Dx.k(2.8, **a(BARATTOLO + (0, 0.05, -0.03))).k(3.7, **a(petto)).k(5.4, **a(petto))
        Dx.k(6.2, **a(naso)).k(7.4, **a(naso)).k(8.1, **a(petto)).k(9.1, **a(petto))
        Dx.k(10.0, **a(BARATTOLO + (0, 0.05, -0.03))).k(10.5, **dict(P, **stretta)).k(10.75, **dict(P, **aperta))
        Dx.k(11.4, **gr("Right")).k(12, **gr("Right"))
        # la sinistra toglie il coperchio, lo tiene di lato mentre annusa, lo rimette
        cima = lambda base: np.asarray(base, float) + (0, H_BAR, 0)
        sopra = lambda p, **kw: dict(dict(sp=None, pos=p + np.array([0.012, 0.036, -0.02]), f=(-0.65, -0.1, 0.75), n=(0.05, -1.0, 0.05),
                                          polo=(0.9, -0.45, -0.3), dita=0.45, pollice=0.45, allarga=0.1), **kw)
        fianco = np.array([0.2, 1.13, 0.27])
        Sx.k(0, **gr("Left")).k(3.3, **gr("Left"))
        Sx.k(4.1, arco=(0.05, 0.08, 0), **sopra(cima(petto))).k(4.4, **sopra(cima(petto)))
        Sx.k(4.75, **sopra(cima(petto) + (0, 0.05, 0))).k(5.4, **sopra(fianco)).k(8.0, **sopra(fianco))
        Sx.k(8.55, **sopra(cima(petto) + (0, 0.05, 0))).k(8.85, **sopra(cima(petto))).k(9.05, **sopra(cima(petto)))
        Sx.k(9.8, arco=(0.05, 0.03, 0), **gr("Left")).k(12, **gr("Left"))
        for t, china in ((0, 0), (0.8, 0), (2.0, 10), (2.4, 10), (3.6, 0), (6.0, 0), (6.4, 6), (7.3, 6), (8.0, 0), (9.3, 0), (10.3, 10), (10.7, 10), (11.5, 0), (12, 0)):
            self.schiena.k(t, (china * G, 0, 0))
        su = BARATTOLO + (0, 0.1, 0)
        g = self.guarda = Traccia(su).k(0.8, su).k(2.8, su).k(3.8, (-0.05, 1.15, 0.3)).k(5.6, (-0.05, 1.15, 0.3)).k(6.3, (0, 1.1, 0.5))
        g.k(7.4, (0, 1.1, 0.5)).k(8.3, (-0.05, 1.15, 0.3)).k(9.2, (-0.05, 1.15, 0.3)).k(10.3, su).k(11.0, su).k(12, su)
        self.guarda_peso = Traccia(1.0)
        # annusa: il naso scende due volte sul barattolo; poi fa di sì
        self.testa.k(0, (0, 0, 0)).k(6.2, (0, 0, 0)).k(6.55, (0, 7 * G, 0)).k(6.85, (0, 1 * G, 0)).k(7.15, (0, 7 * G, 0)).k(7.6, (0, -3 * G, 0))
        self.testa.k(7.95, (0, 8 * G, 0)).k(8.3, (0, 0, 0)).k(12, (0, 0, 0))

    def oggetti(self, t, S):
        def nella_mano():
            f, n, _ = S.assi_mano("Right"); q = qbasi(self.presa["f"], self.presa["n"], f, n)
            return S.palmo("Right") + qrot(q, self.scarto), q
        b, qb = nella_mano() if 2.3 <= t < 10.55 else (BARATTOLO, QI)
        c, qc = b + qrot(qb, np.array([0, H_BAR, 0])), qb
        if 4.45 <= t < 8.9:
            sul = S.palmo("Left") + np.array([-0.012, -0.036, 0.02])
            w = min(1.0, (t - 4.45) / 0.25, (8.9 - t) / 0.25)
            c = c + (sul - c) * max(0.0, w); qc = qslerp(qb, qasse(X, 0.25), max(0.0, w))
        k = (K, K, K)
        return {"og_barattolo": (b, qb, k), "og_coperchio": (c, qc, k), "og_legumi_b": (b + qrot(qb, np.array([0, H_BAR * 0.55, 0])), qb, (K * 1.35, K, K * 1.35))}

    def nodi(self):
        g = "og_dispensa"; k = (K, K, K)
        return [dict(nome=g),
                dict(nome="og_barattolo", padre=g, mesh="barattolo", pos=BARATTOLO, scala=k),
                dict(nome="og_coperchio", padre=g, mesh="coperchio_barattolo", pos=BARATTOLO + (0, H_BAR, 0), scala=k),
                dict(nome="og_legumi_b", padre=g, mesh="legumi", pos=BARATTOLO + (0, H_BAR * 0.55, 0), scala=k)]

    def dati(self):
        return dict(libera=[[0, 1.8], [11.0, 12]], testa=[[5.9, 8.4]], mira=[-0.08, 1.2, 0.3])

# ------------------------------------------------------------------ uliveto
CAPO = np.array([0.135, 1.40, 0.43])                        # il capo del ramo, a riposo
NODO = np.array([0.24, 1.30, 1.02])                        # dove il ramo esce dal tronco
# il ramo si piega, non si allunga: stessa distanza dal tronco del capo a riposo (se no restava 12 cm prima della mano)
TIRATO = NODO + unita(np.array([0.10, 1.19, 0.31]) - NODO) * np.linalg.norm(CAPO - NODO)     # dove lo porta la sinistra
OLIVE = [np.array(p) for p in ((-0.06, -0.05, 0.0), (-0.10, -0.035, 0.035), (-0.02, -0.06, 0.05), (-0.13, -0.05, -0.005))]   # rispetto al capo
# la cesta sta su uno sgabello alla sua destra: a terra era nascosta dall'erba e le olive non si vedevano cadere (23/12)
SGABELLO_U, ALTO_U = np.array([-0.37, 0.0, 0.25]), 0.40      # ALTO_U in metri del mondo
GRANDE_CESTA = 0.8
CESTA = SGABELLO_U + (0, float(M(ALTO_U)), 0)
# il palmo quando apre le dita: sopra la cesta, di qua dal manico
SOPRA_CESTA = np.array([-0.30, 0.93, 0.19])
T_PRESE = (3.2, 5.2, 7.2, 9.2)
T_APRE = 1.05                                                # s dalla presa a quando le dita si aprono
G_MODELLO = 9.8 / SCALA

class Uliveto(Scena):
    nome = "Uliveto"; durata = 14.0; luogo = "uliveto"

    def prepara(self):
        self._caduta = {}
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        ramo = dict(sp=None, f=(-1.0, 0.1, 0.25), n=(0.0, -0.3, 1.0), polo=(0.9, -0.55, -0.2), dita=0.6, pollice=0.5, allarga=0.0)
        aperta = dict(ramo, dita=0.2, pollice=0.15)
        Sx.k(0, **gr("Left")).k(0.7, **gr("Left"))
        Sx.k(1.6, arco=(0.05, 0.02, 0.05), pos=CAPO, **aperta).k(1.9, pos=CAPO, **ramo).k(2.8, pos=TIRATO, **ramo)
        Sx.k(9.9, pos=TIRATO, **ramo).k(10.8, pos=CAPO, **ramo).k(11.1, pos=CAPO, **aperta)
        Sx.k(12.0, arco=(0.05, 0, 0.02), **gr("Left")).k(14, **gr("Left"))
        pizzica = dict(sp=None, f=(0.3, 0.25, 1.0), n=(0.3, -1.0, -0.1), polo=(-0.9, -0.45, -0.2), allarga=0.0)
        lascia = dict(sp=None, f=(0.25, -0.45, 0.85), n=(0.1, -0.85, -0.45), polo=(-0.9, -0.3, -0.35), allarga=0.0)
        Dx.k(0, **gr("Right")).k(2.2, **gr("Right"))
        for i, t in enumerate(T_PRESE):
            p = TIRATO + OLIVE[i] + (-0.015, 0.035, -0.045)
            Dx.k(t - 0.15, arco=(-0.05, 0, 0), pos=p, dita=0.25, pollice=0.2, **pizzica).k(t + 0.15, pos=p, dita=0.7, pollice=0.75, **pizzica)
            Dx.k(t + 0.85, arco=(-0.07, 0.04, 0.02), pos=SOPRA_CESTA, dita=0.66, pollice=0.72, **lascia)
            Dx.k(t + T_APRE, pos=SOPRA_CESTA, dita=0.66, pollice=0.72, **lascia).k(t + T_APRE + 0.18, pos=SOPRA_CESTA, dita=0.12, pollice=0.05, **lascia)
        Dx.k(11.1, arco=(-0.05, 0.02, 0), **gr("Right")).k(14, **gr("Right"))
        # si volta un filo verso la cesta mentre ci porta la mano, poi torna al ramo
        def posa(t, china, gira=0.0, lato=0.0): self.schiena.k(t, (china * G, lato * G, gira * G))
        posa(0, 0); posa(0.7, 0); posa(1.8, 9, 6); posa(2.9, 6, 4)
        for t in T_PRESE:
            posa(t + 0.1, 6, 4); posa(t + T_APRE, 9, -10, -5)
        posa(11.6, 0); posa(12.5, -5); posa(13.2, 0); posa(14, 0)
        cima = CAPO + (0, 0.05, 0); g = self.guarda = Traccia(cima).k(0.8, cima).k(1.8, CAPO)
        for i, t in enumerate(T_PRESE):
            g.k(t - 0.3, TIRATO + OLIVE[i]).k(t + 0.25, TIRATO + OLIVE[i]).k(t + T_APRE - 0.1, CESTA + (0, 0.2, 0)).k(t + T_APRE + 0.3, CESTA + (0, 0.1, 0))
        g.k(11.0, CAPO).k(12.5, (0.2, 1.8, 2.0)).k(13.3, cima).k(14, cima)
        self.guarda_peso = Traccia(1.0)
        self.testa.k(0, (0, 0, 0)).k(12.3, (0, 0, 0)).k(12.6, (0, 7 * G, 0)).k(12.9, (0, -1 * G, 0)).k(13.2, (0, 0, 0)).k(14, (0, 0, 0))
        self.fiato = 1.2

    def _capo(self, t, S):
        if 1.9 <= t < 10.85: return S.palmo("Left")
        if t >= 10.85:                                         # lasciato, il ramo vibra un poco
            u = t - 10.85
            return CAPO + np.array([0, 0.035 * np.exp(-u * 3.0) * np.sin(u * 16.0), 0])
        return CAPO

    def _fra_le_dita(self, S):
        """appena oltre i polpastrelli di pollice e indice: lì il mazzetto di olive si vede"""
        f, n, _ = S.assi_mano("Right")
        return S.palmo("Right") + f * 0.062 + n * 0.024

    def oggetti(self, t, S):
        capo = np.asarray(self._capo(t, S), float)
        # il ramo è una maglia che va da 0 (tronco) al capo a riposo: ruota e si accorcia un filo per seguire la mano
        a, b = CAPO - NODO, capo - NODO
        asse = np.cross(unita(a), unita(b)); s = np.linalg.norm(asse)
        q = qasse(asse / s, np.arctan2(s, float(np.dot(unita(a), unita(b))))) if s > 1e-6 else QI
        out = {"og_ramo": (NODO, q, (1, 1, 1))}
        fondo = float(CESTA[1]) + 0.085                        # il mucchio di olive nella cesta
        for i, t0 in enumerate(T_PRESE):
            sul = capo + OLIVE[i]; giu = t0 + T_APRE
            if t < t0: p, v = sul, 1.0
            elif t < giu: p, v = self._fra_le_dita(S), 1.0
            elif t < giu + 0.6:                                # cadono dalle dita nella cesta e si confondono col mucchio
                if (i, "p0") not in self._caduta: self._caduta[(i, "p0")] = self._fra_le_dita(S)
                p0 = self._caduta[(i, "p0")]; u = t - giu
                y = max(fondo, float(p0[1]) - 0.5 * G_MODELLO * u * u)
                p = np.array((p0[0], y, p0[2])); v = max(0.001, 1.0 - max(0.0, u - 0.4) / 0.2)
            else:
                p, v = sul, max(0.001, min(1.0, (t - 11.5) / 1.5))     # sul ramo ne «compaiono» altre per il giro dopo
            out[f"og_oliva_{i + 1}"] = (p, QI, (v, v, v))
        return out

    def nodi(self):
        g = "og_uliveto"; kc = (K * GRANDE_CESTA,) * 3
        return ([dict(nome=g),
                 dict(nome="og_tronco", padre=g, mesh="tronco", pos=(0, 0, 0)),
                 dict(nome="og_ramo", padre=g, mesh="ramo", pos=NODO),
                 dict(nome="og_sgabello_u", padre=g, mesh="sgabello", pos=SGABELLO_U, scala=(K, K * ALTO_U / 0.80, K)),
                 dict(nome="og_cesta_u", padre=g, mesh="cesto", pos=CESTA, scala=kc),
                 dict(nome="og_cesta_u_manico", padre="og_cesta_u", mesh="cesto_manico"),
                 dict(nome="og_cesta_olive", padre=g, mesh="mucchio", pos=CESTA + (0, 0.085, 0), scala=(GRANDE_CESTA,) * 3)] +
                [dict(nome=f"og_oliva_{i + 1}", padre=g, mesh="manciata", pos=CAPO + OLIVE[i]) for i in range(4)])

    def dati(self):
        return dict(libera=[[0, 1.4], [11.3, 14]], testa=[], mira=[-0.08, 1.1, 0.3])

# ------------------------------------------------------------------ porta e serve
def _tiene(lato, pos):
    """la mano sotto il bordo del piatto, palmo in su e un filo verso il centro: il piatto ha 12,6 cm di raggio, con i
    palmi a 14 cm dal mezzo restavano quasi tutti fuori e il piatto galleggiava (23/12)"""
    s = 1.0 if lato == "Left" else -1.0
    return dict(sp="Spine2", pos=(s * 0.118 + pos[0], pos[1], pos[2]), f=(-s * 0.25, -0.05, 1.0), n=(-s * 0.35, 1.0, 0.0),
                polo=(s * 0.7, -0.75, -0.55), dita=0.28, pollice=0.2, allarga=0.0)
TENUTA = np.array([0.0, 1.045, 0.27])

class Porta(Scena):
    """solo le braccia: si somma alla camminata (o alla posa ferma)"""
    nome = "Porta"; durata = 1.6; ossa_solo = ("LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand")

    def prepara(self):
        for l in ("Left", "Right"):
            for t, dy in ((0, 0.0), (0.4, 0.006), (0.8, 0.0), (1.2, 0.006), (1.6, 0.0)):
                self.mano[l].k(t, **_tiene(l, TENUTA + (0, dy, 0)))
        self.fiato = 0.0

class Serve(Scena):
    nome = "Serve"; durata = 6.0; ciclo = False

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]; gr = self.sul_grembiule
        for lato, m in (("Left", Sx), ("Right", Dx)):
            s = 1.0 if lato == "Left" else -1.0
            tiene = _tiene(lato, TENUTA)
            giu = dict(_tiene(lato, (0, 0.86, 0.335)), sp=None)          # dove piatto.gd lo tiene in tavola
            invito = dict(sp="Spine2", pos=(s * 0.23, 1.02, 0.30), f=(s * 0.45, -0.1, 0.9), n=(-s * 0.1, 1.0, -0.1), polo=(s * 0.8, -0.6, -0.4), dita=0.12, pollice=0.1, allarga=0.3)
            m.k(0, **tiene).k(0.8, **_tiene(lato, TENUTA + (0, 0.03, 0.03))).k(2.3, **giu).k(2.6, **giu)
            m.k(3.0, arco=(s * 0.06, 0.02, 0), **dict(giu, pos=np.array(giu["pos"]) + (s * 0.07, 0.03, -0.04)))
            m.k(3.7, **invito).k(4.8, **invito).k(5.6, **gr(lato)).k(6, **gr(lato))
        for t, china in ((0, 0), (0.8, -3), (2.3, 30), (2.6, 30), (3.6, 6), (4.0, 10), (4.6, 4), (5.6, 0), (6, 0)):
            self.schiena.k(t, (china * G, 0, 0))
        for t, giu_ in ((0, 0), (1.0, 0), (2.3, 0.07), (2.6, 0.07), (3.6, 0), (6, 0)):
            self.bacino.k(t, (0, -giu_, -giu_ * 0.6))
        piatto = (0, 0.8, 0.45); avanti = (0, 1.45, 3.0)
        self.guarda = Traccia(avanti).k(0.7, avanti).k(1.4, piatto).k(2.6, piatto).k(3.4, avanti).k(6, avanti)
        self.guarda_peso = Traccia(1.0)
        self.testa.k(0, (0, 0, 0)).k(3.7, (0, 0, 0)).k(4.05, (0, 9 * G, 0)).k(4.4, (0, -1 * G, 0)).k(4.8, (0, 5 * G, 0)).k(5.2, (0, 0, 0)).k(6, (0, 0, 0))

SCENE = [Dispensa, Uliveto, Porta, Serve] + PARLANDO + REAZIONI + LAVORI + IMPASTO + PENTOLA + ATTESA + PAUSE
