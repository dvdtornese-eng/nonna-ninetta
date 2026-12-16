"""Rifà il modello della nonna con le animazioni nuove e gli oggetti di scena.

    python fai.py [--oggetti LAV/oggetti-scena.glb] [--solo Pozzo,Orto] [--prova]

Legge e riscrive apps/nonna-ninetta/assets/models/nonna-ninetta.glb: maglia, ossa e tessiture non cambiano.
Si può rilanciare quante volte si vuole: toglie ciò che aveva aggiunto la volta prima e lo rimette.
"""
import sys, os, json, time, importlib
import numpy as np
QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from nucleo import *
from gesti import cuoci
from impacchetta import Pacco, tolleranze

MODELLO = os.path.normpath(os.path.join(QUI, "../../../apps/nonna-ninetta/assets/models/nonna-ninetta.glb"))
# le clip di una volta che restano (camminata e gesti generici per i luoghi che non hanno ancora il loro)
VECCHIE_DA_TOGLIERE = ("Acqua", "Idle", "Parla", "Saluto", "Running", "Impasta", "Mescola")

def scene(prova=False):
    import scene_prova
    mod = []
    for nome in ("scene_base", "scene_pozzo", "scene_orto", "scene_focolare", "scene_tavola", "scene_belvedere", "scene_sala", "scene_forno", "scene_taglia", "scene_cantina"):
        if os.path.exists(os.path.join(QUI, nome + ".py")): mod.append(importlib.import_module(nome))
    out = []
    for m in mod: out += list(getattr(m, "SCENE"))
    if prova: out.append(scene_prova.Prova)
    return out

def main():
    arg = sys.argv[1:]
    ogg = arg[arg.index("--oggetti") + 1] if "--oggetti" in arg else None
    solo = arg[arg.index("--solo") + 1].split(",") if "--solo" in arg else None
    dest = arg[arg.index("--scrivi") + 1] if "--scrivi" in arg else MODELLO
    rig = Scheletro(MODELLO); TOL = tolleranze(rig)
    p = Pacco(MODELLO); g = p.g
    # ciò che avevo aggiunto la volta prima sta in coda: lo taglio
    segno = g["asset"].get("extras", {}).get("nonna_base")
    conta = lambda: {k: len(g.get(k, [])) for k in ("nodes", "meshes", "materials", "textures", "images", "samplers")}
    if segno:
        for k, n in segno.items(): g[k] = g.get(k, [])[:n]
        g["scenes"][0]["nodes"] = [i for i in g["scenes"][0]["nodes"] if i < segno["nodes"]]
        for n in g["nodes"]:
            if "children" in n: n["children"] = [c for c in n["children"] if c < segno["nodes"]]
        p.nodo = {n.get("name"): i for i, n in enumerate(g["nodes"])}
    else:
        g["asset"].setdefault("extras", {})["nonna_base"] = conta()
    classi = scene("--prova" in arg)
    nuove = [c.nome for c in classi]
    p.togli_clip(set(VECCHIE_DA_TOGLIERE) | set(nuove) | {"Prova"})
    p.snellisci_clip()
    # la camminata di Meshy non chiudeva il giro: si cuce una volta sola (il segno resta nel modello)
    if not g["asset"].get("extras", {}).get("camminata_cucita"):
        # quando ciascun piede è in aria nella camminata di Meshy (25 chiavi da 0 a 0,8 s), misurato dall'altezza
        # dei piedi: il sinistro si alza a 0,633 s e appoggia a 0,2 s (passa dalla cucitura), il destro dal 0,233 al 0,6
        volo = {"Left": [(0.6333, 0.8), (0.0, 0.2)], "Right": [(0.2333, 0.6)]}
        print("camminata cucita (correzione massima: gradi, cm):", p.cuci_anello("Walking", volo=volo))
        g["asset"].setdefault("extras", {})["camminata_cucita"] = True
    maglie = p.importa_oggetti(ogg) if ogg else {}
    fatti = set(); rapporto = []; riposo = set()
    istanze = [c(rig) for c in classi]
    for s in istanze:                               # prima tutti i nodi (più scene possono usare gli stessi oggetti)
        for n in s.nodi():
            if n["nome"] in fatti: continue
            fatti.add(n["nome"])
            mesh = maglie.get(n["mesh"]) if n.get("mesh") else None
            if n.get("mesh") and mesh is None: print("  ! manca la maglia", n["mesh"], "(oggetto", n["nome"] + ")")
            i = p.aggiungi_nodo(n["nome"], n.get("padre"), n.get("pos"), n.get("rot"), n.get("scala"), mesh)
            if n.get("extras"): g["nodes"][i]["extras"] = n["extras"]
    for s in istanze:
        t0 = time.time(); cotta = cuoci(rig, s)
        for nome, (po, ro, sc) in cotta["oggetti"].items():     # a riposo un oggetto sta dov'è al primo fotogramma
            if nome in riposo: continue
            riposo.add(nome); nd = g["nodes"][p.nodo[nome]]
            nd["translation"] = [float(x) for x in po[0]]; nd["rotation"] = [float(x) for x in ro[0]]; nd["scale"] = [float(x) for x in sc[0]]
        nk = p.aggiungi_clip(cotta, tol_rot=TOL, solo=s.ossa_solo)
        rapporto.append((s.nome, s.durata, nk, time.time() - t0))
        d = s.dati()
        if d and s.luogo and ("og_" + s.luogo) in p.nodo:
            g["nodes"][p.nodo["og_" + s.luogo]].setdefault("extras", {}).update(d)
    peso = p.scrivi(dest)
    for nome, dur, nk, sec in rapporto: print(f"  {nome:12s} {dur:5.1f} s  {nk:6d} chiavi  ({sec:.1f} s di cottura)")
    print("clip nel modello:", [a["name"] for a in g["animations"]])
    print("scritto", dest, round(os.path.getsize(dest) / 1e6, 3), "MB")

if __name__ == "__main__": main()
