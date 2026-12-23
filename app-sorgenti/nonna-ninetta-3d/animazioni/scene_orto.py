"""Il gesto dell'orto (13 secondi, poi ricomincia): coglie un cespo di cicoria.

  guarda la fila · fa mezzo passo e si piega in due, a gambe quasi tese, la sinistra sul ginocchio · stringe il cespo,
  lo torce e lo strappa · si rialza a metà e lo scuote dalla terra · lo lascia cadere nel cesto alla sua destra ·
  si raddrizza con la mano sulle reni, si asciuga la fronte col dorso della mano · si pulisce le mani nel grembiule.

La nonna sta in testa a una fila di cicorie e la guarda (mondo.js: FUORI_ST.orto). Il cespo che coglie è un oggetto
di scena piantato dove la fila continua: mentre lei si asciuga la fronte ne ricresce uno, così il gesto può ricominciare.
"""
from scena import *

FORMA = np.array([1.1, 1.7, 1.1])              # il cespo da cogliere è più dritto e alto di quelli della fila
# strappato e stretto in mano le foglie si raccolgono: largo com'era (47 cm) nel cesto (39 cm) bucava il vimini (23/12)
MAZZO = np.array([0.62, 1.5, 0.62])
PIANTA = np.array([-0.11, 0.050, 0.43])        # la base del cespo: davanti a lei, un po' a destra; il terreno lì sale appena
ALTA = 0.17                                    # dove la mano stringe le foglie, sopra la base
PRESA = PIANTA + np.array([0, ALTA + 0.035, -0.03])            # il palmo quando stringe
F_PRESA, N_PRESA = np.array([0.15, -0.25, 1.0]), np.array([0.0, -1.0, 0.15])
CESTO = np.array([-0.46, 0.024, 0.17])         # il cesto a terra, alla sua destra
NEL_CESTO = CESTO + np.array([0.03, 0.135, -0.02]); Q_CESTO = qmul(qasse(Y, 0.6), qasse(Z, 68 * G))
T_PRESA, T_LASCIA = 2.5, 5.92

class Orto(Scena):
    nome = "Orto"; durata = 13.0; luogo = "orto"

    def prepara(self):
        Sx, Dx = self.mano["Left"], self.mano["Right"]
        gr = self.sul_grembiule
        # ---------------- la destra coglie
        apre = dict(sp=None, f=F_PRESA, n=N_PRESA, polo=(-0.9, 0.1, -0.4), allarga=0.25)
        tiene = dict(sp=None, polo=None, dita=0.82, pollice=0.7, allarga=0.0)
        def gira(a): return qrot(qasse(Y, a * G), F_PRESA)
        Dx.k(0, **gr("Right")).k(0.9, **gr("Right"))
        Dx.k(2.12, arco=(-0.06, 0.02, 0.08), pos=PRESA + (0, 0.09, -0.02), dita=0.15, pollice=0.05, **apre)
        Dx.k(2.36, pos=PRESA, dita=0.22, pollice=0.1, **apre).k(T_PRESA, pos=PRESA, f=F_PRESA, n=N_PRESA, **tiene)
        Dx.k(2.72, pos=PRESA, f=gira(38), n=N_PRESA, **tiene).k(2.94, pos=PRESA, f=gira(-30), n=N_PRESA, **tiene).k(3.1, pos=PRESA, f=F_PRESA, n=N_PRESA, **tiene)
        Dx.k(3.36, "o3", pos=PRESA + (0, 0.13, -0.04), f=F_PRESA, n=N_PRESA, **tiene)                    # lo strappo
        scuote = np.array([-0.22, 0.68, 0.33]); fs, ns = (0.1, -0.3, 1.0), (0.0, -1.0, -0.1)
        Dx.k(4.2, pos=scuote, f=fs, n=ns, **tiene)
        for i, t in enumerate(np.arange(4.34, 4.99, 0.13)):                                               # scuote via la terra
            Dx.k(t, "l", pos=scuote + ((0, -0.055, 0.01) if i % 2 == 0 else (0, 0.02, 0)), f=fs, n=ns, **tiene)
        Dx.k(5.08, pos=scuote, f=fs, n=ns, **tiene)
        sopra = CESTO + np.array([0.10, 0.60, 0.09])           # lo lascia cadere da mezzo metro: non si china due volte
        Dx.k(5.82, arco=(0, 0.04, 0), pos=sopra, f=(0.25, -0.5, 0.85), n=(-0.1, -1.0, -0.2), **tiene)
        Dx.k(T_LASCIA + 0.1, pos=sopra, f=(0.25, -0.5, 0.85), n=(-0.1, -1.0, -0.2), sp=None, polo=None, dita=0.15, pollice=0.05, allarga=0.35)
        petto = dict(sp="Spine2", pos=(-0.15, 1.20, 0.19), f=(0.45, 0.75, 0.3), n=(0.5, -0.2, -0.85), polo=(-0.7, -0.7, -0.1), dita=0.35, pollice=0.3, allarga=0.0)
        Dx.k(6.75, **dict(petto, pos=(-0.2, 1.02, 0.2), f=(0.2, -0.2, 0.9), n=(0.6, -0.6, -0.5)))
        Dx.k(7.4, **petto)                                                 # la mano sale lungo il petto, non a braccio teso
        fronte = dict(sp="Head", f=(1.0, 0.25, 0.0), n=(0.05, -0.15, 1.0), polo=(-0.75, -0.65, 0.2), dita=0.3, pollice=0.25, allarga=0.0)
        Dx.k(7.95, pos=(-0.055, 1.607, 0.14), **fronte).k(8.95, pos=(0.045, 1.612, 0.138), **fronte)
        Dx.k(9.45, **petto).k(9.95, **gr("Right"))
        # ---------------- la sinistra: sul ginocchio mentre è china, sulle reni quando si raddrizza
        # sulla coscia, verso l'esterno: più al centro c'è il grembiule, e la mano gli spuntava da dentro (23/12)
        ginocchio = dict(sp="LeftUpLeg", pos=(0.170, 0.620, 0.100), f=(-0.2, -1.0, 0.25), n=(-0.8, 0.0, -0.6), polo=(1.0, 0.25, -0.2), dita=0.3, pollice=0.2, allarga=0.15)
        reni = dict(sp="Hips", pos=(0.085, 1.005, -0.128), f=(-0.35, -1.0, 0.0), n=(0.0, 0.1, 1.0), polo=(1.0, -0.2, -0.8), dita=0.3, pollice=0.25, allarga=0.0)
        Sx.k(0, **gr("Left")).k(0.95, **gr("Left"))
        Sx.k(1.95, arco=(0.06, 0, 0.05), **ginocchio).k(6.25, **ginocchio)
        fi = self.sul_fianco("Left")
        Sx.k(6.85, arco=(0.08, 0, 0), **fi).k(7.45, arco=(0.06, 0, -0.02), **reni).k(9.5, **reni)
        Sx.k(9.9, arco=(0.06, 0, -0.02), **fi).k(10.35, arco=(0.06, 0, 0.02), **gr("Left"))
        # ---------------- si puliscono nel grembiule: due passate, una mano sale mentre l'altra scende
        for i, t in enumerate((10.62, 10.9, 11.18, 11.46)):
            for lato, mano, verso in (("Left", Sx, 1), ("Right", Dx, -1)):
                p = np.array(gr(lato)["pos"]) + (0, verso * (0.03 if i % 2 else -0.03) - 0.02, 0.004)
                mano.k(t, **dict(gr(lato), pos=p, dita=0.28))
        Sx.k(11.9, **gr("Left")).k(13, **gr("Left")); Dx.k(11.9, **gr("Right")).k(13, **gr("Right"))
        # ---------------- il corpo
        def posa(t, china, gira=0.0, lato=0.0, giu=0.0, avanti=0.0, dx=0.0, anca=0.0):
            self.schiena.k(t, (china * G, lato * G, gira * G)); self.bacino.k(t, (dx, -giu, avanti)); self.bacino_rot.k(t, (0, anca * G, 0))
        posa(0, 0); posa(0.8, 0)
        posa(2.05, 58, 8, 0, .125, -.15, -.02, 86); posa(3.12, 58, 8, 0, .125, -.15, -.02, 86); posa(3.4, 52, 6, 0, .10, -.14, -.02, 78)
        posa(4.2, 30, 0, 0, .05, -.07, -.01, 34); posa(5.08, 30, 0, 0, .05, -.07, -.01, 34)
        posa(5.82, 46, -20, -10, .07, -.08, -.06, 48); posa(6.1, 46, -20, -10, .07, -.08, -.06, 48)
        posa(7.6, -6, 0, 0, 0, .03, 0, -3); posa(8.95, -5, 3, 0, 0, .03, 0, -3); posa(9.9, 0); posa(13, 0)
        # mezzo passo con la destra verso il cespo, e indietro quando ha finito (il piede posa sul terreno che sale)
        p = self.piede["Right"]; passo = (-0.05, 0.012, 0.12, 0, 0)
        p.k(0.62, (0, 0, 0, 0, 0)).k(0.84, (-0.025, 0.045, 0.06, 0.12, 0)).k(1.06, passo).k(9.05, passo).k(9.27, (-0.025, 0.045, 0.06, 0.1, 0)).k(9.5, (0, 0, 0, 0, 0))
        self.bacino.k(0.84, (0.012, -0.004, 0.0)); self.bacino.k(9.27, (0.012, -0.004, 0.0))
        # ---------------- dove guarda
        davanti = (0.0, 1.42, 3.0); fila = (-0.1, 0.35, 2.2); cielo = (0.3, 2.3, 3.0)
        g = self.guarda = Traccia(fila).k(0.8, fila).k(1.9, PIANTA + (0, 0.1, 0)).k(3.4, PIANTA + (0, 0.15, 0)).k(4.2, (-0.24, 0.6, 0.4)).k(5.1, (-0.24, 0.6, 0.4))
        g.k(5.8, NEL_CESTO).k(6.3, NEL_CESTO).k(7.7, cielo).k(9.0, cielo).k(10.4, (0, 0.9, 0.4)).k(11.5, (0, 0.9, 0.4)).k(12.2, fila).k(13, fila)
        self.guarda_peso = Traccia(1.0)
        self.testa.k(0, (0, 0, 0)).k(12.1, (0, 0, 0)).k(12.35, (0, 6 * G, 0)).k(12.6, (0, -1 * G, 0)).k(12.85, (0, 0, 0)).k(13, (0, 0, 0))
        self.fiato = 1.2
        # ---------------- il cespo: piantato, in mano, nel cesto
        self.in_mano = Traccia(0.0).k(T_PRESA - 0.02, 0, "salto").k(T_PRESA, 1, "salto").k(T_LASCIA, 1).k(T_LASCIA + 0.3, 0, "i").k(13, 0)
        self.ricresce = Traccia(1.0).k(T_PRESA - 0.02, 1).k(T_PRESA, 0.001, "salto").k(8.2, 0.001).k(12.2, 1.0).k(13, 1.0)
        # il cespo colto c'è solo da quando lo prende: prima è nascosto (al suo posto c'è quello piantato), e dopo averlo
        # lasciato nel cesto affonda piano fra le foglie mentre ricresce quello nell'orto. Così il giro ricomincia senza
        # salti: nel cesto non sparisce niente e niente compare dal nulla.
        self.vede = Traccia(0.001).k(T_PRESA - 0.02, 0.001, "salto").k(T_PRESA, 1.0, "salto").k(8.5, 1.0).k(12.3, 0.001).k(13, 0.001)

    def oggetti(self, t, S):
        f, n, _ = S.assi_mano("Right")
        rot = qbasi(F_PRESA, N_PRESA, f, n)
        pos = S.palmo("Right") + qrot(rot, PIANTA - PRESA)
        w = float(self.in_mano(t)[0])
        # prima di coglierlo, quello «colto» (nascosto) sta già nella mano, cioè sul cespo piantato: nell'istante in cui
        # l'uno cresce e l'altro sparisce sono nello stesso posto, così fra un fotogramma e l'altro non salta niente
        if t < T_PRESA: w = 1.0
        p = NEL_CESTO + (pos - NEL_CESTO) * w
        if 0 < w < 1 and t > T_LASCIA: p[1] += 0.0                        # cade: la traccia accelera da sola (modo «i»)
        q = qslerp(Q_CESTO, rot, w)
        v = float(self.vede(t)[0])
        if t > 8.5: p[1] -= 0.06 * (1 - v)                                # affonda fra le foglie del cesto
        m = min(1.0, max(0.0, (t - T_PRESA) / 0.9)); forma = FORMA + (MAZZO - FORMA) * m * m * (3 - 2 * m)
        return {"og_cicoria": (p, q, K * forma * v), "og_cicoria_terra": (PIANTA, QI, K * FORMA * float(self.ricresce(t)[0]))}

    def nodi(self):
        g = "og_orto"; k3 = (K, K, K)
        return [dict(nome=g),
                dict(nome="og_cesto", padre=g, mesh="cesto", pos=CESTO, rot=qasse(Y, 0.5), scala=k3),
                dict(nome="og_cesto_manico", padre="og_cesto", mesh="cesto_manico"),
                dict(nome="og_cicoria_c1", padre="og_cesto", mesh="cicoria", pos=(0.02, 0.10, 0.01), rot=qmul(qasse(Y, 2.4), qasse(Z, 40 * G)), scala=(0.55, 1.0, 0.55)),
                dict(nome="og_cicoria_c2", padre="og_cesto", mesh="cicoria", pos=(-0.02, 0.09, -0.03), rot=qmul(qasse(Y, -1.3), qasse(Z, 48 * G)), scala=(0.5, 0.95, 0.5)),
                dict(nome="og_cicoria_terra", padre=g, mesh="cicoria", pos=PIANTA, scala=tuple(K * FORMA)),
                dict(nome="og_cicoria", padre=g, mesh="cicoria", pos=NEL_CESTO, rot=Q_CESTO, scala=tuple(K * FORMA * 0.001))]

    def dati(self):
        # quando non tiene il cespo: lì, se la si tocca, si raddrizza e saluta con la mano; altrove fa un cenno col capo
        # testa: quando ha la mano alla fronte, e la testa non deve girarsi verso chi gioca (la mano resterebbe a mezz'aria)
        return dict(libera=[[0, 2.2], [6.3, 13]], testa=[[7.5, 9.3]])

SCENE = [Orto]
