"""Quanto è fluido un gesto: conta le «frenate» (la mano, la testa o il busto che si muove, si ferma di colpo e
riparte) e misura gli scatti, sulla clip come la vede il gioco (chiavi diradate, interpolazione lineare a 60 Hz).

    python fluidita.py                 # tutte le scene
    python fluidita.py Pozzo Orto      # solo queste
    python fluidita.py --json out.json Pozzo

Un movimento naturale rallenta solo dove cambia verso o dove tocca qualcosa; una chiave che ferma tutto il corpo
ogni mezzo secondo si vede come un tic. Le frenate si contano al minuto, per punto del corpo.
"""
import sys, os, json
import numpy as np
QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from nucleo import *
from gesti import cuoci
from impacchetta import dirada_rot, dirada_vec, tolleranze
from fai import MODELLO, scene

PUNTI = ("palmo_sx", "palmo_dx", "viso", "petto")

def _cammino(rig, L, bac):
    """dalle rotazioni locali (n, 4) per osso e dal bacino (n, 3) ai punti del corpo nel modello, fotogramma per fotogramma"""
    n = len(bac); out = {k: np.zeros((n, 3)) for k in PUNTI}
    for i in range(n):
        W, D, P = {}, {}, {}
        for nome in rig.ordine:
            p = rig.padre[nome]
            W[nome] = L[nome][i] if p is None else qmul(W[p], L[nome][i])
            D[nome] = qmul(W[nome], qinv(rig.RW[nome]))
            P[nome] = bac[i] if p is None else P[p] + qrot(D[p], rig.PW[nome] - rig.PW[p])
        for k, lato in (("palmo_sx", "Left"), ("palmo_dx", "Right")):
            out[k][i] = P[lato + "Hand"] + qrot(D[lato + "Hand"], rig.mano[lato]["palmo"])
        out["viso"][i] = P["Head"] + qrot(D["Head"], np.array([0, 0.09, 0.10]))      # fra gli occhi, un po' avanti
        out["petto"][i] = P["Spine2"] + qrot(D["Spine2"], np.array([0, 0.05, 0.12]))
    return out

def _come_nel_gioco(cotta, hz=60, tol_rot=None, tol_pos=0.0006):
    """le stesse chiavi che impacchetta.py scrive nel GLB, rilette come le legge three.js (LINEAR, nlerp)"""
    t = cotta["t"]; tt = np.arange(0, t[-1] + 1e-9, 1 / hz)
    def lin(v, idx, quat):
        k = np.asarray(idx); tk = t[k]; vk = v[k]
        j = np.clip(np.searchsorted(tk, tt, side="right") - 1, 0, len(k) - 2)
        u = ((tt - tk[j]) / np.maximum(tk[j + 1] - tk[j], 1e-9))[:, None]
        a, b = vk[j], vk[j + 1]
        if quat:
            b = np.where((np.sum(a * b, axis=1) < 0)[:, None], -b, b)
            m = a + (b - a) * u; return m / np.linalg.norm(m, axis=1, keepdims=True)
        return a + (b - a) * u
    tr = lambda nome: tol_rot.get(nome, 0.2) if isinstance(tol_rot, dict) else (0.2 if tol_rot is None else tol_rot)
    L = {nome: lin(q, dirada_rot(q, tr(nome)), True) for nome, q in cotta["ossa"].items()}
    bac = lin(cotta["bacino"], dirada_vec(cotta["bacino"], tol_pos), False)
    return tt, L, bac

def frenate(p, hz, minimo=0.06, quanto=0.25):
    """quante volte il punto, mentre si muove, cala sotto un quarto della velocità delle due «gobbe» che ha subito
    prima e subito dopo e riparte nello stesso verso. Le gobbe sono le cime più vicine della velocità: un tremolio
    di pochi millimetri vicino a una sosta vera non conta (le sue gobbe stanno sotto minimo, in metri al secondo)."""
    v = np.linalg.norm(np.diff(p, axis=0), axis=1) * hz
    n = len(v); conta = []
    for i in range(1, n - 1):
        if not (v[i] <= v[i - 1] and v[i] < v[i + 1]): continue
        a = i
        while a > 0 and v[a - 1] >= v[a]: a -= 1
        b = i
        while b < n - 1 and v[b + 1] >= v[b]: b += 1
        if min(v[a], v[b]) < minimo or v[i] >= quanto * min(v[a], v[b]): continue
        # tornare indietro (tirare la corda, girare il mestolo) chiede di fermarsi: conta solo chi frena e riparte
        # per lo stesso verso, a meno di 60 gradi da come andava
        da = p[i] - p[a]; db = p[b + 1] - p[i + 1]
        if np.dot(da, db) > 0.5 * np.linalg.norm(da) * np.linalg.norm(db): conta.append(i / hz)
    return conta, v

def misura(rig, scena, hz=60, tol=None):
    """tol: le tolleranze di impacchetta (None = quelle di fai.py, cioè tolleranze(rig))"""
    cotta = cuoci(rig, scena)
    tol = tolleranze(rig) if tol is None else tol
    tt, L, bac = _come_nel_gioco(cotta, hz, tol)
    chiavi = sum(len(dirada_rot(q, tol.get(n, 0.2) if isinstance(tol, dict) else tol)) for n, q in cotta["ossa"].items()
                 if not n.endswith(("4", "_End", "headfront")))
    pts = _cammino(rig, L, bac)
    dur = tt[-1]; out = dict(nome=scena.nome, durata=round(float(dur), 2), punti={})
    for k, p in pts.items():
        quando, v = frenate(p, hz)
        acc = np.linalg.norm(np.diff(p, n=2, axis=0), axis=1) * hz * hz
        out["punti"][k] = dict(frenate=len(quando), al_minuto=round(len(quando) * 60 / dur, 1),
                               quando=[round(q, 2) for q in quando], v_max=round(float(v.max()), 2),
                               acc_p95=round(float(np.percentile(acc, 95)), 1), acc_max=round(float(acc.max()), 1))
    out["al_minuto"] = round(sum(x["frenate"] for x in out["punti"].values()) * 60 / dur, 1)
    out["chiavi"] = int(chiavi)
    return out

def main():
    arg = sys.argv[1:]
    js = arg[arg.index("--json") + 1] if "--json" in arg else None
    nomi = [a for a in arg if not a.startswith("--") and a != js]
    rig = Scheletro(MODELLO); res = []
    tol = float(arg[arg.index("--tol") + 1]) if "--tol" in arg else None       # gradi uguali per tutte (come prima: 0.2)
    if "--tol" in arg: nomi = [a for a in nomi if a != arg[arg.index("--tol") + 1]]
    for c in scene():
        if nomi and c.nome not in nomi: continue
        if not nomi and c.nome.startswith(("Gira", "Saluto", "Cenno")): continue
        r = misura(rig, c(rig), tol=tol); res.append(r)
        p = r["punti"]
        print(f"{r['nome']:10s} {r['durata']:5.1f} s  {r['chiavi']:6d} chiavi  frenate/min {r['al_minuto']:6.1f}  " +
              "  ".join(f"{k} {p[k]['al_minuto']:5.1f} (acc95 {p[k]['acc_p95']:4.1f})" for k in PUNTI))
    if js:
        with open(js, "w") as f: json.dump(res, f, indent=1)

if __name__ == "__main__": main()
