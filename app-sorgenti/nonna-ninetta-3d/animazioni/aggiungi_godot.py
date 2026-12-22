"""I gesti solo di Godot: copia il GLB della nonna, ci aggiunge le clip di scene_nuove.py e gli oggetti nuovi, lo
converte per Godot (strumenti/converti.mjs, in una cartella di lavoro, che sana anche le scale a zero). Il GLB del gioco three.js in
apps/ non cambia. Si rilancia ogni volta che si rifà o riconverte la nonna.

    /home/claude/venv-bpy/v/bin/python aggiungi_godot.py      (serve GLTF_LIB, di partenza /home/claude/gltft)
"""
import os, sys, shutil, subprocess, tempfile, glob
import numpy as np
QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from nucleo import *
from gesti import cuoci
from impacchetta import Pacco, tolleranze
import scene_nuove as N

RADICE = os.path.normpath(os.path.join(QUI, "../../.."))
ORIGINE = os.path.join(RADICE, "apps/nonna-ninetta/assets/models/nonna-ninetta.glb")

APRI = """
import {createRequire} from 'node:module';import path from 'node:path';import {pathToFileURL} from 'node:url';
const req=createRequire(path.join(process.env.GLTF_LIB,'x.js')),imp=async n=>import(pathToFileURL(req.resolve(n)));
const {NodeIO}=await imp('@gltf-transform/core'),{ALL_EXTENSIONS}=await imp('@gltf-transform/extensions'),{MeshoptDecoder}=await imp('meshoptimizer');
await MeshoptDecoder.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
const d=await io.read(process.argv[1]);
for(const e of d.getRoot().listExtensionsUsed())if(e.extensionName==='EXT_meshopt_compression')e.dispose();
await io.write(process.argv[2],d);
"""

# ---- maglie nuove, fatte qui: poche facce, colori pieni
def tubo(punti, raggi, lati=6):
    punti = np.asarray(punti, float); P, No, I = [], [], []
    for i, p in enumerate(punti):
        d = unita(punti[min(i + 1, len(punti) - 1)] - punti[max(i - 1, 0)])
        a = unita(np.cross(d, [0.3, 0.1, 1.0])); b = np.cross(d, a)
        for j in range(lati):
            f = 2 * np.pi * j / lati; n = a * np.cos(f) + b * np.sin(f)
            P.append(p + n * raggi[i]); No.append(n)
    for i in range(len(punti) - 1):
        for j in range(lati):
            u, v = i * lati + j, i * lati + (j + 1) % lati
            I += [u, v, v + lati, u, v + lati, u + lati]
    return np.array(P), np.array(No), np.array(I)

def foglie(centri, rng, lunga=0.055, larga=0.011):
    P, No, I = [], [], []
    for c in centri:
        d = unita(rng.normal(size=3) * (1.0, 0.45, 1.0)); l = unita(np.cross(d, [0, 1.0, 0.2])); n = unita(np.cross(l, d))
        k = len(P); h = lunga * rng.uniform(0.75, 1.15)
        P += [c, c + d * h * 0.5 + l * larga, c + d * h, c + d * h * 0.5 - l * larga]; No += [n] * 4
        I += [k, k + 1, k + 2, k, k + 2, k + 3]
    return np.array(P), np.array(No), np.array(I)

def sfera(c, r, allunga=1.3, n=6, m=5):
    P, No, I = [], [], []
    for i in range(m + 1):
        t = np.pi * i / m
        for j in range(n):
            f = 2 * np.pi * j / n; v = np.array([np.sin(t) * np.cos(f), np.cos(t), np.sin(t) * np.sin(f)])
            P.append(np.asarray(c, float) + v * (r, r * allunga, r)); No.append(v)
    for i in range(m):
        for j in range(n):
            u, v = i * n + j, i * n + (j + 1) % n
            I += [u, v + n, u + n, u, v, v + n]
    return np.array(P), np.array(No), np.array(I)

def unisci(*parti):
    P, No, I, k = [], [], [], 0
    for p, n, i in parti: P.append(p); No.append(n); I.append(i + k); k += len(p)
    return np.vstack(P), np.vstack(No), np.concatenate(I)

def maglie_nuove(p):
    g = p.g; rng = np.random.default_rng(5)
    def mat(nome, colore, ruvido=0.85, due=False):
        g["materials"].append(dict(name=nome, doubleSided=due, pbrMetallicRoughness=dict(baseColorFactor=[*colore, 1.0], metallicFactor=0.0, roughnessFactor=ruvido)))
        return len(g["materials"]) - 1
    def maglia(nome, pezzi):
        prim = []
        for (P, No, I), m in pezzi:
            prim.append(dict(attributes=dict(POSITION=p.accessor(P, "VEC3", minmax=True, target=34962), NORMAL=p.accessor(No, "VEC3", target=34962)),
                             indices=p.accessor(I.astype(np.uint16), "SCALAR", 5123, target=34963), material=m))
        g["meshes"].append(dict(name=nome, primitives=prim)); return len(g["meshes"]) - 1
    legno = mat("ulivo_legno", (0.19, 0.155, 0.115)); verde = mat("ulivo_foglia", (0.10, 0.155, 0.065), 0.75, True)
    argento = mat("ulivo_foglia_chiara", (0.19, 0.24, 0.15), 0.7, True); oliva = mat("oliva", (0.07, 0.085, 0.02), 0.35)
    out = {}
    # il tronco contorto dietro il ramo e la sua chioma
    T = N.NODO
    tronco = [(0.40, -0.02, 1.16), (0.33, 0.35, 1.13), (0.37, 0.72, 1.07), (0.27, 1.05, 1.10), tuple(T), (0.30, 1.62, 1.12), (0.20, 1.92, 1.02)]
    rami = [tubo(tronco, [0.13, 0.095, 0.085, 0.07, 0.06, 0.035, 0.012], 8),
            tubo([(0.37, 0.72, 1.07), (0.62, 1.2, 1.05), (0.75, 1.62, 0.95)], [0.055, 0.03, 0.008]),
            tubo([(0.27, 1.05, 1.10), (-0.05, 1.45, 1.18), (-0.3, 1.72, 1.12)], [0.045, 0.025, 0.007])]
    chiome = [(0.20, 1.95, 1.02), (0.75, 1.68, 0.95), (-0.32, 1.76, 1.12), (0.3, 1.66, 1.15)]
    punti = [np.array(c) + rng.normal(size=3) * (0.14, 0.11, 0.12) for c in chiome for _ in range(110)]
    out["tronco"] = maglia("tronco", [(unisci(*rami), legno), (foglie(punti[::2], rng, 0.075, 0.017), verde), (foglie(punti[1::2], rng, 0.07, 0.015), argento)])
    # il ramo basso: origine nel punto del tronco, capo dove la mano lo prende, qualche rametto carico
    c = N.CAPO - T
    asse = [np.zeros(3), c * 0.35 + (0, 0.07, 0), c * 0.7 + (0, 0.045, 0), c, c + (-0.09, -0.03, -0.035)]
    legni = [tubo(asse, [0.026, 0.018, 0.013, 0.009, 0.004])]
    pf = []
    for u in (0.45, 0.62, 0.78, 0.9, 1.02):
        base = c * u + (0, 0.07 * (1 - u), 0); fine = base + rng.normal(size=3) * (0.07, 0.035, 0.05) + (0, 0.035, 0)
        legni.append(tubo([base, (base + fine) / 2 + (0, 0.015, 0), fine], [0.006, 0.0045, 0.002], 4))
        pf += [base + (fine - base) * rng.uniform(0.2, 1.1) + rng.normal(size=3) * 0.012 for _ in range(22)]
    ferme = unisci(*[sfera(c + rng.normal(size=3) * (0.09, 0.035, 0.05) + (0.02, -0.03, 0.03), 0.009) for _ in range(9)])
    out["ramo"] = maglia("ramo", [(unisci(*legni), legno), (foglie(pf[::2], rng), verde), (foglie(pf[1::2], rng), argento), (ferme, oliva)])
    out["oliva"] = maglia("oliva", [(sfera((0, 0, 0), 0.0115), oliva)])
    out["mucchio"] = maglia("mucchio", [(unisci(*[sfera((rng.uniform(-0.12, 0.12), rng.uniform(-0.012, 0.012), rng.uniform(-0.12, 0.12)), 0.0125) for _ in range(90)]), oliva)])
    return out

def main():
    lavoro = tempfile.mkdtemp(prefix="nonna-godot-")
    dest = os.path.join(lavoro, "apps/nonna-ninetta/assets/models"); os.makedirs(dest)
    strum = os.path.join(lavoro, "godot/strumenti"); os.makedirs(strum)
    shutil.copy(os.path.join(RADICE, "godot/strumenti/converti.mjs"), strum)
    os.makedirs(os.path.join(lavoro, "godot/nonna"))       # converti.mjs sana da sé le scale a zero della nonna
    shutil.copy(os.path.join(RADICE, "godot/nonna/sana_modello.py"), os.path.join(lavoro, "godot/nonna"))
    uscita = os.path.join(dest, "nonna-ninetta.glb")
    env = dict(os.environ, GLTF_LIB=os.environ.get("GLTF_LIB", "/home/claude/gltft"))
    aperto = os.path.join(lavoro, "aperto.glb")          # il GLB del gioco è compresso: prima si apre
    subprocess.run(["node", "--input-type=module", "-e", APRI, ORIGINE, aperto], check=True, env=env)
    rig = Scheletro(aperto); TOL = tolleranze(rig)
    p = Pacco(aperto); g = p.g
    esistenti = {m.get("name"): i for i, m in enumerate(g["meshes"])}
    esistenti.update(maglie_nuove(p))
    for classe in N.SCENE:
        s = classe(rig)
        for n in s.nodi():
            mesh = esistenti[n["mesh"]] if n.get("mesh") else None
            p.aggiungi_nodo(n["nome"], n.get("padre"), n.get("pos"), n.get("rot"), n.get("scala"), mesh)
        cotta = cuoci(rig, s)
        for nome, (po, ro, sc) in cotta["oggetti"].items():
            nd = g["nodes"][p.nodo[nome]]
            nd["translation"] = [float(x) for x in po[0]]; nd["rotation"] = [float(x) for x in ro[0]]; nd["scale"] = [float(x) for x in sc[0]]
        p.aggiungi_clip(cotta, tol_rot=TOL, solo=s.ossa_solo)
        if s.dati() and s.luogo: g["nodes"][p.nodo["og_" + s.luogo]].setdefault("extras", {}).update(s.dati())
    p.scrivi(uscita)
    subprocess.run(["node", os.path.join(strum, "converti.mjs"), "nonna-ninetta"], check=True, env=env)
    fatti = os.path.join(lavoro, "godot/modelli"); meta = os.path.join(RADICE, "godot/modelli")
    for f in ("nonna-ninetta.glb", "nonna-ninetta.json"): shutil.copy(os.path.join(fatti, f), meta)
    for f in glob.glob(os.path.join(fatti, "tex/*")):
        if not os.path.exists(os.path.join(meta, "tex", os.path.basename(f))): shutil.copy(f, os.path.join(meta, "tex")); print("immagine nuova:", os.path.basename(f))
    shutil.rmtree(lavoro)

if __name__ == "__main__": main()
