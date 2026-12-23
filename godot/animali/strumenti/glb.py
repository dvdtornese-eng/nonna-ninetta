"""Scrive i GLB delle bestie. Due modi: uno scheletro nostro (quadrupedi: ossa con la sola posizione, le muove
animali/quadrupede.gd) oppure scheletro e animazioni di un GLB che c'è già, con la maglia cambiata (pennuti)."""
import json
import struct

import numpy as np

_TIPI = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8, 5122: np.int16, 5120: np.int8}
_COMPONENTI = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class _Dati:
    def __init__(s):
        s.bin = bytearray()
        s.viste = []
        s.acc = []

    def aggiungi(s, x, tipo, comp, bersaglio=None, minmax=False):
        b = x.tobytes()
        while len(s.bin) % 4:
            s.bin.append(0)
        v = {"buffer": 0, "byteOffset": len(s.bin), "byteLength": len(b)}
        if bersaglio:
            v["target"] = bersaglio
        s.bin.extend(b)
        s.viste.append(v)
        d = {"bufferView": len(s.viste) - 1, "componentType": comp, "count": len(x), "type": tipo}
        if minmax:
            d["min"] = x.min(0).tolist()
            d["max"] = x.max(0).tolist()
        s.acc.append(d)
        return len(s.acc) - 1

    def primitiva(s, m):
        grande = len(m["V"]) >= 65535
        return {"attributes": {
            "POSITION": s.aggiungi(m["V"].astype(np.float32), "VEC3", 5126, 34962, True),
            "NORMAL": s.aggiungi(m["N"].astype(np.float32), "VEC3", 5126, 34962),
            "COLOR_0": s.aggiungi(m["C"].astype(np.float32), "VEC4", 5126, 34962),
            "TEXCOORD_0": s.aggiungi(m["UV"].astype(np.float32), "VEC2", 5126, 34962),
            "TEXCOORD_1": s.aggiungi(m["UV2"].astype(np.float32), "VEC2", 5126, 34962),
            "JOINTS_0": s.aggiungi(m["J"].astype(np.uint8), "VEC4", 5121, 34962),
            "WEIGHTS_0": s.aggiungi(m["P"].astype(np.float32), "VEC4", 5126, 34962)},
            "indices": s.aggiungi(m["T"].astype(np.uint32 if grande else np.uint16).reshape(-1), "SCALAR",
                                  5125 if grande else 5123, 34963),
            "material": 0}


MATERIALE = [{"name": "pelo", "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": 0.9}}]


def _salva(j, dati, file):
    j["bufferViews"] = dati.viste
    j["accessors"] = dati.acc
    while len(dati.bin) % 4:
        dati.bin.append(0)
    j["buffers"] = [{"byteLength": len(dati.bin)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(file, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(dati.bin)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(dati.bin), 0x004E4942) + bytes(dati.bin))


def scrivi(a, m, file, nome):
    """Quadrupede: le ossa di «a» (solo posizioni) e la maglia «m»"""
    dati = _Dati()
    prim = dati.primitiva(m)
    n = len(a.ossa)
    nodi = []
    for i, (on, padre, pos) in enumerate(a.ossa):
        pp = a.ossa[a.indice(padre)][2] if padre else np.zeros(3)
        d = {"name": on, "translation": (pos - pp).tolist()}
        figli = [k for k, o in enumerate(a.ossa) if o[1] == on]
        if figli:
            d["children"] = figli
        nodi.append(d)
    ibm = np.stack([np.array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -p[0], -p[1], -p[2], 1], np.float32) for _, _, p in a.ossa])
    i_ibm = dati.aggiungi(ibm, "MAT4", 5126)
    nodi.append({"name": nome + "_corpo", "mesh": 0, "skin": 0})
    nodi.append({"name": nome, "children": [i for i, o in enumerate(a.ossa) if not o[1]] + [n]})
    _salva({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [n + 1]}], "nodes": nodi,
            "meshes": [{"name": nome, "primitives": [prim]}], "materials": MATERIALE,
            "skins": [{"joints": list(range(n)), "inverseBindMatrices": i_ibm}]}, dati, file)


def leggi(file):
    b = open(file, "rb").read()
    lungo = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + lungo]), b[28 + lungo:]


def _vettore(j, bin_, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    comp = _COMPONENTI[a["type"]]
    tipo = _TIPI[a["componentType"]]
    passo = v.get("byteStride", 0)
    inizio = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    largo = comp * np.dtype(tipo).itemsize
    if passo and passo != largo:
        grezzo = b"".join(bin_[inizio + k * passo:inizio + k * passo + largo] for k in range(a["count"]))
    else:
        grezzo = bin_[inizio:inizio + a["count"] * largo]
    return np.frombuffer(grezzo, tipo).reshape(a["count"], comp)


def ossa_di(file):
    """[(nome, posizione di riposo nello spazio della maglia)] nell'ordine delle giunture della pelle"""
    j, bin_ = leggi(file)
    pelle = j["skins"][0]
    ibm = _vettore(j, bin_, pelle["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    return [(j["nodes"][o]["name"], np.linalg.inv(ibm[i])[:3, 3]) for i, o in enumerate(pelle["joints"])]


def rivesti(vecchio, m, file, nome):
    """Tiene nodi, pelle e animazioni di «vecchio» e gli mette la maglia «m» (J = indici delle giunture)"""
    j, bin_ = leggi(vecchio)
    dati = _Dati()
    copiati = {}

    def copia(i):
        if i not in copiati:
            a = j["accessors"][i]
            x = _vettore(j, bin_, i).copy()
            d = {k: a[k] for k in ("min", "max", "normalized") if k in a}
            n = dati.aggiungi(x, a["type"], a["componentType"])
            dati.acc[n].update(d)
            copiati[i] = n
        return copiati[i]

    for pelle in j["skins"]:
        pelle["inverseBindMatrices"] = copia(pelle["inverseBindMatrices"])
    for anim in j.get("animations", []):
        for s in anim["samplers"]:
            s["input"] = copia(s["input"])
            s["output"] = copia(s["output"])
    prim = dati.primitiva(m)
    # una maglia sola: il primo nodo che ne aveva una la tiene, gli altri (gli occhi a parte del gallo) la perdono
    primo = True
    for nodo in j["nodes"]:
        if "mesh" in nodo:
            if primo:
                nodo["mesh"] = 0
                primo = False
            else:
                del nodo["mesh"]
                nodo.pop("skin", None)
    for k in ("images", "textures", "samplers", "extensionsUsed", "extensionsRequired", "extensions"):
        j.pop(k, None)
    j["meshes"] = [{"name": nome, "primitives": [prim]}]
    j["materials"] = MATERIALE
    _salva(j, dati, file)
