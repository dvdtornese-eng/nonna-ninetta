"""Le maglie degli attrezzi dei gesti nuovi (mattarello, sfoglia, filone, orecchiette, ciotola, schiumarola, pittule,
sgabello). Poche facce, un materiale per pezzo, e solo materiali che il modello ha già: così nonna-ninetta.json non
cambia. Le misure sono in metri del mondo (i nodi hanno scala K)."""
import numpy as np
from nucleo import unita

def tornio(profilo, lati=10, colore=None, asse="y"):
    """solido di rotazione da [(raggio, quota)…], dal basso in alto; asse «x» = coricato lungo x (mattarello, filone)"""
    pr = np.asarray(profilo, float); n = len(pr)
    d = np.gradient(pr, axis=0)
    nn = np.array([unita((dy, -dr)) if np.hypot(dr, dy) > 1e-9 else (1.0, 0.0) for dr, dy in d])
    P, No, I = [], [], []
    for i in range(n):
        for j in range(lati):
            f = 2 * np.pi * j / lati; c, s = np.cos(f), np.sin(f)
            P.append((pr[i, 0] * c, pr[i, 1], pr[i, 0] * s)); No.append((nn[i, 0] * c, nn[i, 1], nn[i, 0] * s))
    for i in range(n - 1):
        for j in range(lati):
            u, v = i * lati + j, i * lati + (j + 1) % lati
            I += [u, u + lati, v, v, u + lati, v + lati]
    P, No = np.array(P), np.array(No)
    if asse == "x":                                  # rotazione di -90° intorno a z: la quota va lungo +x
        giro = np.array([[0.0, 1.0, 0.0], [-1.0, 0.0, 0.0], [0.0, 0.0, 1.0]])
        P, No = P @ giro.T, No @ giro.T
    out = dict(P=P, N=No, I=np.array(I))
    if colore is not None: out["C"] = np.tile(colore, (len(P), 1))
    return out

def sposta(m, di): return dict(m, P=m["P"] + np.asarray(di, float))

def fondi(*parti):
    k = 0; I = []
    for m in parti: I.append(m["I"] + k); k += len(m["P"])
    out = dict(P=np.vstack([m["P"] for m in parti]), N=np.vstack([m["N"] for m in parti]), I=np.concatenate(I))
    if "C" in parti[0]: out["C"] = np.vstack([m["C"] for m in parti])
    return out

def bastone(a, b, r, lati=6, colore=None):
    """un bastoncino fra due punti, chiuso ai capi"""
    a, b = np.asarray(a, float), np.asarray(b, float); d = unita(b - a); lungo = float(np.linalg.norm(b - a))
    m = tornio([(0.0005, 0.0), (r, 0.001), (r, lungo - 0.001), (0.0005, lungo)], lati, colore)
    u = unita(np.cross(d, (0.3, 0.1, 1.0))); v = np.cross(u, d)
    R = np.stack([u, d, v], axis=1)
    return dict(m, P=m["P"] @ R.T + a, N=m["N"] @ R.T)

def palla(c, r, schiaccia=1.0, colore=None, lati=8):
    a = np.linspace(-np.pi / 2, np.pi / 2, 6)
    return sposta(tornio([(max(0.0004, r * np.cos(x)), r * np.sin(x) * schiaccia) for x in a], lati, colore), c)


# ---- gli attrezzi
R_MATTARELLO, R_FILONE, ALTA_SFOGLIA, R_PITTULA = 0.022, 0.015, 0.008, 0.019
R_CIOTOLA, ALTA_CIOTOLA = 0.072, 0.062
TERRACOTTA, DORATO, CERAMICA = (0.50, 0.19, 0.08), (0.66, 0.36, 0.08), (0.80, 0.76, 0.66)

def mattarello():
    r, m = R_MATTARELLO, 0.0115
    return tornio([(0.0005, -0.235), (m, -0.232), (m, -0.165), (m * 0.7, -0.158), (r, -0.152), (r, 0.152), (m * 0.7, 0.158),
                   (m, 0.165), (m, 0.232), (0.0005, 0.235)], 10, asse="x")

def sfoglia():
    h = ALTA_SFOGLIA
    return tornio([(0.0005, 0.0), (0.098, 0.0), (0.104, h * 0.5), (0.097, h), (0.0005, h)], 18)

def filone():
    """lungo 1: il nodo lo stira quanto serve"""
    r = R_FILONE
    return tornio([(0.0005, -0.5), (r * 0.75, -0.485), (r, -0.45), (r, 0.45), (r * 0.75, 0.485), (0.0005, 0.5)], 8, asse="x")

def orecchietta():
    return tornio([(0.0005, 0.009), (0.008, 0.006), (0.014, 0.001), (0.019, 0.005), (0.017, 0.010), (0.009, 0.014), (0.0005, 0.015)], 9)

def ciotola(dentro_farina=True):
    """(ciotola, contenuto): la ciotola di terracotta e la farina che ci sta"""
    R, H = R_CIOTOLA, ALTA_CIOTOLA
    corpo = tornio([(0.0005, 0.0), (R * 0.55, 0.0), (R * 0.82, H * 0.3), (R, H), (R * 0.90, H), (R * 0.76, H * 0.45), (R * 0.45, H * 0.18), (0.0005, H * 0.16)], 14, TERRACOTTA)
    farina = tornio([(R * 0.80, H * 0.55), (R * 0.55, H * 0.72), (R * 0.25, H * 0.86), (0.0005, H * 0.9)], 12)
    return corpo, farina

def schiumarola(manico, lungo):
    """la paletta bucata nell'origine, orizzontale; il manico sale lungo «manico» (unità) per «lungo» metri"""
    d = unita(manico); testa = tornio([(0.0005, -0.004), (0.040, -0.002), (0.046, 0.006), (0.041, 0.007), (0.037, 0.0015), (0.0005, 0.0)], 14)
    # il collo parte dall'orlo della paletta (con una linguetta che ci sta sopra): partendo lungo il manico nasceva
    # due centimetri più in alto e la schiumarola pareva in due pezzi
    piano = unita((d[0], 0.0, d[2])); orlo = piano * 0.040 + (0.0, 0.004, 0.0)
    linguetta = bastone(piano * 0.022 + (0.0, 0.003, 0.0), orlo + d * 0.006, 0.0065, 6)
    collo = bastone(orlo, d * (lungo - 0.06), 0.0055, 6)
    presa = bastone(d * (lungo - 0.06), d * (lungo + 0.075), 0.0085, 7)
    return fondi(testa, linguetta, collo, presa)

def pittule():
    """tre frittelle insieme (un disegno solo)"""
    r = R_PITTULA
    return fondi(palla((-0.020, r * 0.8, 0.004), r, 0.85, DORATO), palla((0.016, r * 0.75, -0.012), r * 0.92, 0.85, DORATO),
                 palla((0.010, r * 0.8, 0.021), r * 0.86, 0.85, DORATO))

def sgabello(alto):
    """tre gambe e la seduta tonda; «alto» = quota della seduta"""
    seduta = tornio([(0.0005, alto - 0.035), (0.135, alto - 0.035), (0.142, alto - 0.018), (0.135, alto), (0.0005, alto)], 16)
    gambe = [bastone((0.16 * np.cos(a), 0.0, 0.16 * np.sin(a)), (0.085 * np.cos(a), alto - 0.03, 0.085 * np.sin(a)), 0.017, 6)
             for a in np.radians((90, 210, 330))]
    return fondi(seduta, *gambe)

def piatto_piano():
    R = 0.125
    return tornio([(0.0005, 0.0), (R * 0.62, 0.0), (R, 0.020), (R, 0.026), (R * 0.66, 0.009), (0.0005, 0.007)], 20, CERAMICA)


def monta(p, K_MANICO, LUNGO_MANICO, alto_sgabello):
    """scrive le maglie nel Pacco e rende {nome: indice}; i materiali sono quelli già nel modello"""
    g = p.g
    mat = {m.get("name"): i for i, m in enumerate(g["materials"])}
    def maglia(nome, *pezzi):
        prim = []
        for m, materiale in pezzi:
            att = dict(POSITION=p.accessor(m["P"], "VEC3", minmax=True, target=34962), NORMAL=p.accessor(m["N"], "VEC3", target=34962))
            if "C" in m: att["COLOR_0"] = p.accessor(m["C"], "VEC3", target=34962)
            prim.append(dict(attributes=att, indices=p.accessor(m["I"].astype(np.uint16), "SCALAR", 5123, target=34963), material=mat[materiale]))
        g["meshes"].append(dict(name=nome, primitives=prim)); return len(g["meshes"]) - 1
    corpo, farina = ciotola()
    return {"mattarello": maglia("mattarello", (mattarello(), "legno_paletta")),
            "sfoglia": maglia("sfoglia", (sfoglia(), "pasta")),
            "filone": maglia("filone", (filone(), "pasta")),
            "orecchietta": maglia("orecchietta", (orecchietta(), "pasta")),
            "ciotola_farina": maglia("ciotola_farina", (corpo, "terracotta"), (farina, "farina")),
            "schiumarola": maglia("schiumarola", (schiumarola(K_MANICO, LUNGO_MANICO), "acciaio")),
            "pittule": maglia("pittule", (pittule(), "pagnotta")),
            "sgabello": maglia("sgabello", (sgabello(alto_sgabello), "legno_paletta")),
            "piatto_fritto": maglia("piatto_fritto", (piatto_piano(), "ceramica"))}
