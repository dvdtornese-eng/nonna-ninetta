"""Quanto sta ferma la nonna mentre lavora: il bacino che va avanti e indietro, i piedi che scivolano, la testa che
gira di scatto e quante volte cambia lo sguardo. Misura la clip come la vede il gioco (chiavi diradate, 60 Hz),
nel mondo (metri e gradi veri: il modello sta a SCALA).

    python fermezza.py                 # Pozzo
    python fermezza.py Pozzo Orto
    python fermezza.py --json out.json Pozzo

Nato per il pozzo (Davide, 12/12: «non va bene che saltella all'indietro, deve rimanere ferma, non deve fare la frusta
con la testa»). Tetti della specifica (B4.1-B4.3): bacino in orizzontale ≤ 1 cm dalla sua posizione media, busto chino
≤ 20°, testa ≤ 60°/s, al più 4 cambi di sguardo.
"""
import sys, os, json
import numpy as np
QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from nucleo import *
from gesti import cuoci
from impacchetta import tolleranze
from fluidita import _come_nel_gioco
from scena import SCALA
from fai import MODELLO, scene

def _mondo(rig, L, bac):
    """rotazioni nel modello e posizioni di testa e piedi, fotogramma per fotogramma"""
    n = len(bac); out = dict(testa=np.zeros((n, 4)), petto=np.zeros((n, 4)), Left=np.zeros((n, 3)), Right=np.zeros((n, 3)))
    for i in range(n):
        W, D, P = {}, {}, {}
        for nome in rig.ordine:
            p = rig.padre[nome]
            W[nome] = L[nome][i] if p is None else qmul(W[p], L[nome][i])
            D[nome] = qmul(W[nome], qinv(rig.RW[nome]))
            P[nome] = bac[i] if p is None else P[p] + qrot(D[p], rig.PW[nome] - rig.PW[p])
        out["testa"][i] = D["Head"]; out["petto"][i] = D["Spine2"]
        for lato in ("Left", "Right"): out[lato][i] = P[lato + "Foot"]
    return out

def _gradi(q1, q2):
    d = abs(float(np.dot(q1, q2))); return 2 * np.degrees(np.arccos(min(1.0, d)))

def misura(rig, scena, hz=60):
    cotta = cuoci(rig, scena)
    tt, L, bac = _come_nel_gioco(cotta, hz, tolleranze(rig))
    m = _mondo(rig, L, bac)
    o = {}
    # bacino: quanto si allontana in orizzontale dalla sua posizione media e quanta strada fa avanti e indietro
    xz = bac[:, [0, 2]] * SCALA
    o["bacino_cm_max"] = round(float(np.max(np.linalg.norm(xz - xz.mean(0), axis=1))) * 100, 1)
    o["bacino_strada_cm"] = round(float(np.sum(np.linalg.norm(np.diff(xz, axis=0), axis=1))) * 100, 1)
    o["bacino_giu_cm"] = round(float(bac[:, 1].max() - bac[:, 1].min()) * SCALA * 100, 1)
    # piedi: quanto scivolano (dovrebbero stare piantati)
    for lato in ("Left", "Right"):
        p = m[lato][:, [0, 2]] * SCALA
        o["piede_" + lato + "_cm"] = round(float(np.max(np.linalg.norm(p - p[0], axis=1))) * 100, 1)
    # busto: di quanto si china il petto (l'asse su del petto rispetto alla verticale)
    su = np.array([qrot(q, np.array([0, 1.0, 0])) for q in m["petto"]])
    o["china_max_gradi"] = round(float(np.degrees(np.arccos(np.clip(su[:, 1], -1, 1))).max()), 1)
    # testa: velocità angolare nel mondo e rispetto al petto (la «frusta» è la testa che gira più del busto)
    v = np.array([_gradi(m["testa"][i], m["testa"][i + 1]) for i in range(len(tt) - 1)]) * hz
    rel = [qmul(qinv(m["petto"][i]), m["testa"][i]) for i in range(len(tt))]
    vr = np.array([_gradi(rel[i], rel[i + 1]) for i in range(len(tt) - 1)]) * hz
    o["testa_gradi_s_max"] = round(float(v.max()), 1); o["testa_gradi_s_p95"] = round(float(np.percentile(v, 95)), 1)
    o["collo_gradi_s_max"] = round(float(vr.max()), 1); o["collo_gradi_s_p95"] = round(float(np.percentile(vr, 95)), 1)
    o["testa_oltre_60_s"] = round(float(np.sum(v > 60)) / hz, 2)
    o["quando_testa_max"] = round(float(tt[int(np.argmax(v))]), 2)
    # sguardo: quante chiavi ha la traccia e quante volte il bersaglio salta di più di 20 gradi visto dalla testa
    if getattr(scena, "guarda", None) is not None:
        ch = scena.guarda.ch                                          # i bersagli scelti (la molla dello sguardo è nella cottura)
        o["chiavi_sguardo"] = len(ch)
        occhi = np.array([0.0, 1.55, 0.05])
        dirs = [unita(np.asarray(c[1], float) - occhi) for c in ch]
        # un cambio è un salto di più di 25 gradi fra due bersagli; chi segue il secchio che sale non cambia sguardo
        cambi = sum(1 for a, b in zip(dirs, dirs[1:]) if np.degrees(np.arccos(np.clip(np.dot(a, b), -1, 1))) > 25)
        o["cambi_sguardo"] = int(cambi)
    # mani: quanto il palmo resta lontano da dove la scena lo vuole (corda, secchio): con il bacino fermo le braccia
    # devono arrivarci da sole, entro la portata (~0,515 m)
    for lato in ("Left", "Right"):
        err = [float(np.linalg.norm(S.palmo(lato) - np.asarray(b["pos"], float))) * SCALA
               for S, b in zip(cotta["stati"], cotta["bersagli"][lato])]
        o["mano_" + lato + "_err_cm"] = round(max(err) * 100, 1)
        o["mano_" + lato + "_quando"] = round(float(cotta["t"][int(np.argmax(err))]), 2)
    return dict(nome=scena.nome, durata=round(float(tt[-1]), 2), **o)

def main():
    arg = sys.argv[1:]
    js = arg[arg.index("--json") + 1] if "--json" in arg else None
    nomi = [a for a in arg if not a.startswith("--") and a != js] or ["Pozzo"]
    rig = Scheletro(MODELLO); res = []
    for c in scene():
        if c.nome not in nomi: continue
        r = misura(rig, c(rig)); res.append(r)
        print(json.dumps(r, ensure_ascii=False))
    if js:
        with open(js, "w") as f: json.dump(res, f, indent=1)

if __name__ == "__main__": main()
