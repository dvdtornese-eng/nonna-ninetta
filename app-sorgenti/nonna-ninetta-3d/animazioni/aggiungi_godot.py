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
import maglie_atti, pesi_gonna, scene_focolare, scene_forno, scene_pentola, scene_sala, scene_cantina, scene_orto, scene_pozzo

# gesti del gioco three.js da rifare anche qui: nel GLB di partenza l'avambraccio di Sala si rovescia (gesti.srotola);
# in cantina si accovacciava a palla contro la botte, nell'orto la mano le spuntava da dentro il grembiule, al forno
# sportello e braccio destro attraversavano la lastra di pietra (23/12); al focolare il mestolo restava di traverso
# davanti al viso senza arrivare alla bocca (25/12)
RIFATTE = scene_sala.SCENE + scene_cantina.SCENE + scene_orto.SCENE + scene_pozzo.SCENE + scene_forno.SCENE + scene_focolare.SCENE
# oggetti fermi di quelle scene che nel GLB di partenza stanno nel posto sbagliato: si riscrivono anche loro
# (i due cespi già nel cesto dell'orto ne bucavano il fianco e il fondo)
FERMI = {"og_cicoria_c1", "og_cicoria_c2"}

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

def nastro(centro, verso, lungo, largo, giri, passi=12):
    """Una sagna: nastro di pasta attorcigliato, a due facce (il materiale «pasta» ne ha una sola)."""
    d = unita(np.asarray(verso, float)); lato = unita(np.cross(d, [0.0, 1.0, 0.0])); su = np.cross(lato, d)
    P, No, I = [], [], []
    for i in range(passi + 1):
        u = i / passi; a = giri * 2 * np.pi * u
        c = np.asarray(centro, float) + d * lungo * (u - 0.5); t = lato * np.cos(a) + su * np.sin(a) * 0.55
        n = unita(np.cross(t, d)); n = n if n[1] >= 0 else -n
        P += [c - t * largo, c + t * largo]; No += [n, n]
    for i in range(passi):
        k = 2 * i; I += [k, k + 1, k + 3, k, k + 3, k + 2]
    m = len(P); I = np.array(I)
    return np.array(P + P), np.array(No + [-n for n in No]), np.concatenate([I, I[::-1] + m])

def telo(r, rng, lati=20):
    """un telo tondo infarinato, un po' irregolare"""
    P = [(0.0, 0.002, 0.0)] + [(np.cos(f) * r * k, 0.0, np.sin(f) * r * k) for f, k in
                               zip(np.linspace(0, 2 * np.pi, lati, endpoint=False), rng.uniform(0.9, 1.06, lati))]
    I = [x for j in range(lati) for x in (0, 1 + (j + 1) % lati, 1 + j)]
    return np.array(P), np.tile((0.0, 1.0, 0.0), (lati + 1, 1)), np.array(I)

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

def legno_uv(punti, raggi, lati=7, rng=None, nodi=0.0):
    """Ramo di legno storto: anelli irregolari (nodi e solchi), U attorno e V lungo (un giro ogni 0,5 m)."""
    pt, rg = np.asarray(punti, float), np.asarray(raggi, float)
    fitti, fr = [], []
    for i in range(len(pt) - 1):                      # due anelli per tratto, spostati un poco: il fusto non è un cilindro
        for k in (0.0, 0.5):
            m = pt[i] * (1 - k) + pt[i + 1] * k
            if rng is not None and k: m = m + rng.normal(size=3) * rg[i] * 0.35
            fitti.append(m); fr.append(rg[i] * (1 - k) + rg[i + 1] * k)
    fitti.append(pt[-1]); fr.append(rg[-1])
    P, No, U, I, lungo = [], [], [], [], 0.0
    for i, q in enumerate(fitti):
        d = unita(fitti[min(i + 1, len(fitti) - 1)] - fitti[max(i - 1, 0)])
        a = unita(np.cross(d, [0.3, 0.1, 1.0])); b = np.cross(d, a)
        if i: lungo += float(np.linalg.norm(q - fitti[i - 1]))
        for j in range(lati + 1):
            f = 2 * np.pi * (j % lati) / lati; n = a * np.cos(f) + b * np.sin(f)
            gonfio = 1.0 + nodi * (0.6 * np.sin(3 * f + i * 0.9) + 0.4 * np.sin(5 * f - i * 1.7))
            P.append(q + n * fr[i] * gonfio); No.append(n); U.append((j / lati * max(1, round(fr[i] * 2 * np.pi / 0.3)) , lungo / 0.5))
    r = lati + 1
    for i in range(len(fitti) - 1):
        for j in range(lati):
            u, v = i * r + j, i * r + j + 1
            I += [u, v, v + r, u, v + r, u + r]
    return np.array(P), np.array(No), np.array(I), np.array(U)

def rametti(basi, centro, rng, lato=(0.17, 0.25), olive=0.25):
    """Carte di rametto (atlante del verde): picciolo sul punto, punta in fuori e un po' in su; normali verso l'esterno."""
    P, No, U, I = [], [], [], []
    for b in basi:
        fuori = unita(b - centro + rng.normal(size=3) * 0.08)
        su = unita(fuori + rng.normal(size=3) * 0.55 + (0, 0.25, 0)); di = unita(np.cross(su, rng.normal(size=3)))
        h = rng.uniform(*lato); n = unita(fuori + (0, 0.35, 0))
        i = 3 if rng.random() < olive else int(rng.integers(0, 3))
        u0, u1 = i / 4 + 0.004, (i + 1) / 4 - 0.004
        k = len(P)
        P += [b - di * h / 2, b + di * h / 2, b + di * h / 2 + su * h, b - di * h / 2 + su * h]
        U += [(u0, 0.25), (u1, 0.25), (u1, 0.002), (u0, 0.002)]; No += [n] * 4
        I += [k, k + 1, k + 2, k, k + 2, k + 3]
    return np.array(P), np.array(No), np.array(I), np.array(U)

def unisci(*parti):
    P, No, I, U, k = [], [], [], [], 0
    for p, n, i, *u in parti: P.append(p); No.append(n); I.append(i + k); k += len(p); U += u
    out = (np.vstack(P), np.vstack(No), np.concatenate(I))
    return out + (np.vstack(U),) if U else out

def maglie_nuove(p):
    g = p.g; rng = np.random.default_rng(5)
    def mat(nome, colore, ruvido=0.85, due=False):
        g["materials"].append(dict(name=nome, doubleSided=due, pbrMetallicRoughness=dict(baseColorFactor=[*colore, 1.0], metallicFactor=0.0, roughnessFactor=ruvido)))
        return len(g["materials"]) - 1
    def maglia(nome, pezzi):
        prim = []
        for (P, No, I, *U), m in pezzi:
            att = dict(POSITION=p.accessor(P, "VEC3", minmax=True, target=34962), NORMAL=p.accessor(No, "VEC3", target=34962))
            if U: att["TEXCOORD_0"] = p.accessor(U[0], "VEC2", target=34962)
            prim.append(dict(attributes=att,
                             indices=p.accessor(I.astype(np.uint16), "SCALAR", 5123, target=34963), material=m))
        g["meshes"].append(dict(name=nome, primitives=prim)); return len(g["meshes"]) - 1
    # i nomi sono quelli dei materiali in godot/materiali/nonna-ninetta/ (atlante e corteccia del reparto verde)
    legno = mat("ulivo_corteccia", (0.19, 0.155, 0.115)); verde = mat("ulivo_foglie", (0.14, 0.19, 0.09), 0.75, True)
    oliva = mat("oliva", (0.085, 0.022, 0.065), 0.3)    # mature, viola scuro: sul verde e sul grembiule si vedono
    out = {}
    # la legna da ardere: rami corti di olivo, chiusi alle due teste (un materiale solo: una chiamata di disegno)
    def ciocco(c, r, lungo, storto=0.0):
        asse = [np.array((c[0] + storto * k, c[1], c[2] + lungo * (k - 0.5))) for k in (0.0, 0.5, 1.0)]
        teste = []
        for capo, verso in ((asse[0], -1.0), (asse[-1], 1.0)):
            P = [capo] + [capo + np.array((np.cos(f), np.sin(f), 0.0)) * r for f in np.linspace(0, 2 * np.pi, 8)[:-1]]
            I = [k for j in range(7) for k in ((0, 1 + j, 1 + (j + 1) % 7) if verso > 0 else (0, 1 + (j + 1) % 7, 1 + j))]
            teste.append((np.array(P), np.tile((0.0, 0.0, verso), (8, 1)), np.array(I), np.array([(0.5 + 0.5 * p[0], 0.5 + 0.5 * p[1]) for p in P])))
        return legno_uv(asse, [r, r * 0.96, r * 0.92], 7), unisci(*teste)
    r, lungo = N.R_LEGNO, N.L_LEGNO
    uno = ciocco((0.0, 0.0, 0.0), r, lungo)
    out["legnetto"] = maglia("legnetto", [(unisci(*uno), legno)])
    cima = float(N.IN_CIMA[1])                        # il ramo di sopra coincide con quello che lei prende
    pila = [ciocco((0.0, cima, 0.0), r, lungo)]
    piani = int(round((cima - r) / (r * 1.85)))
    for piano in range(piani):
        y = r + piano * (cima - r) / piani
        quanti = 4 - (piano * 2) // piani
        for k in range(quanti):
            x = (k - (quanti - 1) / 2) * r * 2.15 + rng.uniform(-0.006, 0.006)
            pila.append(ciocco((x, y, rng.uniform(-0.03, 0.03)), r * rng.uniform(0.9, 1.08), lungo * rng.uniform(0.86, 1.08), rng.uniform(-0.02, 0.02)))
    pila.append(ciocco(tuple(N.NEL_FUOCO - N.CATASTA), r, lungo))
    out["catasta"] = maglia("catasta", [(unisci(*[x for c in pila for x in c]), legno)])
    # l'olivo dietro il ramo: piede largo con le radici, fusto avvitato, quattro branche, chioma a ciuffi
    T = N.NODO
    fusto = [(0.42, -0.04, 1.18), (0.40, 0.14, 1.17), (0.31, 0.40, 1.10), (0.40, 0.66, 1.05), (0.33, 0.90, 1.12), (0.26, 1.08, 1.11), tuple(T)]
    pezzi = [legno_uv(fusto, [0.21, 0.135, 0.115, 0.125, 0.095, 0.085, 0.07], 11, rng, 0.17),
             legno_uv([(0.47, 0.0, 1.10), (0.36, 0.30, 1.05), (0.30, 0.62, 1.14), (0.29, 0.96, 1.15)], [0.075, 0.065, 0.055, 0.035], 7, rng, 0.2)]
    for dx, dz in ((0.24, 0.05), (-0.16, 0.17), (-0.07, -0.20), (0.11, 0.21)):      # radici che escono da terra
        pezzi.append(legno_uv([(0.42, 0.13, 1.17), (0.42 + dx * 0.6, 0.03, 1.17 + dz * 0.6), (0.42 + dx, -0.04, 1.17 + dz)], [0.08, 0.05, 0.015], 6, rng, 0.15))
    branche = [[tuple(T), (0.45, 1.52, 1.12), (0.66, 1.66, 0.99), (0.80, 1.88, 0.93)],
               [tuple(T), (0.11, 1.52, 1.19), (-0.14, 1.66, 1.14), (-0.38, 1.86, 1.10)],
               [tuple(T), (0.30, 1.60, 1.14), (0.19, 1.86, 1.05), (0.25, 2.12, 0.98)],
               [(0.33, 0.90, 1.12), (0.55, 1.14, 1.18), (0.62, 1.34, 1.27), (0.72, 1.52, 1.30)]]
    for br in branche:
        pezzi.append(legno_uv(br, [0.055, 0.036, 0.022, 0.006], 7, rng, 0.1))
    ciuffi = []                                                       # (centro, raggio, quanti rametti)
    for br in branche:
        ciuffi += [(np.array(br[3]), 0.20, 70), (np.array(br[2]) + (0, 0.08, 0), 0.17, 40)]
    ciuffi += [(np.array((0.20, 1.90, 1.12)), 0.24, 80), (np.array((0.52, 2.02, 1.02)), 0.21, 55), (np.array((-0.08, 2.00, 1.08)), 0.21, 55)]
    carte = []
    for c, r, quanti in ciuffi:
        d = rng.normal(size=(quanti, 3)); d /= np.linalg.norm(d, axis=1)[:, None]
        basi = c + d * (r * rng.uniform(0.25, 1.0, quanti))[:, None] * (1.0, 0.75, 1.0)
        carte.append(rametti(basi, c, rng))
    out["tronco"] = maglia("tronco", [(unisci(*pezzi), legno), (unisci(*carte), verde)])
    # il ramo basso che la nonna tira: origine nel punto del tronco, capo dove la mano lo prende, carico di olive
    c = N.CAPO - T
    # oltre la presa il rametto passa fra le dita e poi sale: verso di lei le foglie le attraversavano l'avambraccio (23/12)
    asse = [np.zeros(3), c * 0.35 + (0, 0.07, 0), c * 0.7 + (0, 0.045, 0), c, c + (-0.06, -0.012, -0.018), c + (-0.095, 0.03, 0.0)]
    legni = [legno_uv(asse, [0.026, 0.018, 0.013, 0.009, 0.006, 0.003], 7)]
    basi, punta = [], []
    for u in (0.3, 0.45, 0.62, 0.78, 0.9):
        base = c * u + (0, 0.07 * max(0, 1 - u), 0); fine = base + rng.normal(size=3) * (0.07, 0.035, 0.05) + (0, 0.035, 0)
        if u > 0.7: fine[2] = max(fine[2], base[2])            # vicino alla mano i rametti vanno verso il tronco
        legni.append(legno_uv([base, (base + fine) / 2 + (0, 0.015, 0), fine], [0.006, 0.0045, 0.002], 4))
        (punta if u > 0.7 else basi).extend(base + (fine - base) * rng.uniform(0.1, 1.0) for _ in range(6))
    punta += [c + np.array((-0.095, 0.03, 0.0)) + rng.normal(size=3) * 0.012 for _ in range(6)]
    ferme = unisci(*[sfera(c + rng.normal(size=3) * (0.09, 0.03, 0.04) + (0.02, -0.035, 0.05), 0.0105) for _ in range(12)])
    # le foglie in punta si aprono in su e indietro: il loro «centro» sta sotto la mano, dalla parte della nonna
    foglie_ramo = unisci(rametti(np.array(basi), c * 0.6, rng, (0.10, 0.15), 0.5), rametti(np.array(punta), c * 1.25 - (0, 0.12, 0), rng, (0.08, 0.12), 0.5))
    out["ramo"] = maglia("ramo", [(unisci(*legni), legno), (foglie_ramo, verde), (ferme, oliva)])
    lino = mat("lino", (0.42, 0.37, 0.30), 0.95); pasta = mat("pasta", (0.8, 0.66, 0.4), 0.82)     # lino scuro: la pasta si vede
    # il sacchetto dei semi: iuta gonfia e storta, la bocca rimboccata, lo spago e i semi che si vedono in cima
    lato = 14
    pt = [(0.002, 0.0), (0.056, 0.003), (0.074, 0.022), (0.072, 0.048), (0.058, 0.074), (0.050, 0.086), (0.066, 0.100), (0.067, 0.110), (0.054, 0.106), (0.002, 0.092)]
    m_ = maglie_atti.tornio(pt, lato)
    angoli = np.tile(2 * np.pi * np.arange(lato) / lato, len(pt)); quote = m_["P"][:, 1]
    pieghe = 1.0 + 0.09 * np.sin(3 * angoli + 40 * quote) + 0.06 * np.sin(5 * angoli - 70 * quote)    # le grinze della tela
    pieno = m_["P"] * np.stack([pieghe, np.ones_like(pieghe), pieghe], axis=1)
    iuta = mat("tela_sacco", (0.36, 0.25, 0.11), 1.0, True)
    spago = tubo([(0.056 * np.cos(f), 0.087, 0.056 * np.sin(f)) for f in np.linspace(0, 2 * np.pi, 17)], [0.0055] * 17, 5)
    semi = [sfera((rng.uniform(-0.036, 0.036), 0.099 + rng.uniform(-0.003, 0.009), rng.uniform(-0.036, 0.036)), 0.0075, 0.9, 5, 3) for _ in range(26)]
    out["sacchetto"] = maglia("sacchetto", [((pieno, m_["N"], m_["I"]), iuta), (spago, legno), (unisci(*semi), pasta)])
    # le sagne stese ad asciugare in cantina: un telo e una decina di nastri (più uno, quello che lei prende)
    stese = []
    for x, z, giro in ((-0.062, -0.028, 0.15), (-0.01, -0.02, -0.1), (0.046, -0.012, 0.2), (-0.055, 0.03, -0.25), (0.005, 0.035, 0.05),
                       (0.06, 0.04, -0.2), (-0.03, 0.078, 0.1), (0.03, 0.08, -0.05), (-0.07, -0.072, 0.35)):
        stese.append(nastro((x, 0.009, z), (np.sin(giro), 0.0, np.cos(giro)) if z > 0.06 else (np.cos(giro), 0.0, np.sin(giro)),
                            0.095 * rng.uniform(0.9, 1.1), 0.0125, 1.25 + rng.uniform(-0.2, 0.2)))
    out["sagne"] = maglia("sagne", [(telo(0.125, rng), lino), (unisci(*stese), pasta)])
    out["sagna"] = maglia("sagna", [(nastro((0, 0, 0), (1.0, 0.0, 0.1), 0.105, 0.013, 1.25), pasta)])
    # quelle che stacca: un mazzetto di tre, da sole fra le dita non si vedevano
    out["manciata"] = maglia("manciata", [(unisci(*[sfera(c, 0.0125) for c in ((0.0, 0.0, 0.0), (0.021, -0.008, 0.006), (0.006, -0.022, -0.012))]), oliva)])
    out["mucchio"] = maglia("mucchio", [(unisci(*[sfera((rng.uniform(-0.12, 0.12), rng.uniform(-0.012, 0.012), rng.uniform(-0.12, 0.12)), 0.0125) for _ in range(90)]), oliva)])
    return out

def riposo_e_dati(p, s, nodi, cotta):
    """Il riposo lo dà il primo istante solo agli oggetti che la scena porta in proprio e sempre in vista: quelli degli
    altri (la pasta, il mestolo) restano com'erano, gli attrezzi nati nascosti restano nascosti. Poi i dati del luogo."""
    in_vista = {n["nome"] for n in nodi if max(n.get("scala", (1, 1, 1))) > 0.002}
    for nome, (po, ro, sc) in cotta["oggetti"].items():
        if nome not in in_vista: continue
        nd = p.g["nodes"][p.nodo[nome]]
        nd["translation"] = [float(x) for x in po[0]]; nd["rotation"] = [float(x) for x in ro[0]]; nd["scale"] = [float(x) for x in sc[0]]
    if s.dati() and s.luogo: p.g["nodes"][p.nodo["og_" + s.luogo]].setdefault("extras", {}).update(s.dati())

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
    print("gonna: pesi ammorbiditi su", pesi_gonna.liscia(aperto), "vertici")
    rig = Scheletro(aperto); TOL = tolleranze(rig)
    p = Pacco(aperto); g = p.g
    esistenti = {m.get("name"): i for i, m in enumerate(g["meshes"])}
    esistenti.update(maglie_nuove(p))
    esistenti.update(maglie_atti.monta(p, scene_focolare.ASSE0, scene_focolare.LUNGO / N.K, scene_pentola.ALTO_SGABELLO))
    for classe in N.SCENE:
        s = classe(rig)
        nodi = s.nodi()
        for n in nodi:
            mesh = esistenti[n["mesh"]] if n.get("mesh") else None
            p.aggiungi_nodo(n["nome"], n.get("padre"), n.get("pos"), n.get("rot"), n.get("scala"), mesh)
        cotta = cuoci(rig, s)
        riposo_e_dati(p, s, nodi, cotta)
        p.aggiungi_clip(cotta, tol_rot=TOL, solo=s.ossa_solo)
    for classe in RIFATTE:           # gli oggetti ci sono già: si cambiano la clip, dove stanno fermi e i dati (mira)
        s = classe(rig)
        cotta = cuoci(rig, s)
        riposo_e_dati(p, s, s.nodi(), cotta)
        for n in s.nodi():
            if n["nome"] in FERMI:
                p.g["nodes"][p.nodo[n["nome"]]].update(translation=[float(x) for x in n["pos"]], rotation=[float(x) for x in n["rot"]],
                                                       scale=[float(x) for x in n["scala"]])
        p.togli_clip({s.nome}); p.aggiungi_clip(cotta, tol_rot=TOL, solo=s.ossa_solo)
    p.scrivi(uscita)
    subprocess.run(["node", os.path.join(strum, "converti.mjs"), "nonna-ninetta"], check=True, env=env)
    fatti = os.path.join(lavoro, "godot/modelli"); meta = os.path.join(RADICE, "godot/modelli")
    for f in ("nonna-ninetta.glb", "nonna-ninetta.json"): shutil.copy(os.path.join(fatti, f), meta)
    for f in glob.glob(os.path.join(fatti, "tex/*")):
        if not os.path.exists(os.path.join(meta, "tex", os.path.basename(f))): shutil.copy(f, os.path.join(meta, "tex")); print("immagine nuova:", os.path.basename(f))
    shutil.rmtree(lavoro)

if __name__ == "__main__": main()
