#!/usr/bin/env python3
"""Alleggerisce un GLB già esportato da Blender, senza librerie esterne.

- NORMAL e TANGENT: da numeri a virgola (12-16 byte) a byte con segno (4 byte), estensione KHR_mesh_quantization
  (il GLTFLoader di three r149 la legge da solo);
- WEIGHTS_n: da virgola a byte (glTF di base), con la somma riportata esattamente a 255;
- TEXCOORD_n: a interi da 16 bit solo se tutte le coordinate stanno fra 0 e 1 (altrimenti restano come sono);
- rotazioni delle animazioni (quaternioni): da virgola (16 byte a chiave) a interi da 16 bit normalizzati (8 byte),
  ammessi dal glTF di base; l'errore è sotto il centesimo di grado. Il GLTFLoader li riporta a virgola da solo.
Le posizioni e i colori dei vertici restano come sono: le posizioni dei corpi con lo scheletro non si possono
ridurre senza toccare le ossa, e i colori scuri perderebbero sfumature.

Uso: python3 quantizza.py file.glb [altri.glb ...]   (riscrive i file e stampa i pesi prima e dopo)
"""
import json
import struct
import sys

import numpy as np

COMP = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def leggi(percorso):
    b = open(percorso, "rb").read()
    lj = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + lj])
    o = 20 + lj
    lb = struct.unpack("<I", b[o:o + 4])[0]
    return j, bytearray(b[o + 8:o + 8 + lb])


def dati(j, binario, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    t = COMP[a["componentType"]]
    n = N[a["type"]]
    inizio = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = v.get("byteStride")
    if passo:
        righe = np.frombuffer(bytes(binario[inizio:inizio + passo * a["count"]]), np.uint8).reshape(a["count"], passo)
        return righe[:, :np.dtype(t).itemsize * n].copy().view(t).reshape(a["count"], n)
    return np.frombuffer(bytes(binario[inizio:inizio + np.dtype(t).itemsize * n * a["count"]]), t).reshape(a["count"], n).copy()


def quantizza(percorso):
    j, binario = leggi(percorso)
    prima = len(binario)
    nuovi = {}  # indice accessorio -> (byte, componentType, normalized, stride)
    usato_ext = False
    for m in j.get("meshes", []):
        for p in m["primitives"]:
            for nome, i in p["attributes"].items():
                if i in nuovi:
                    continue
                a = j["accessors"][i]
                if a["componentType"] != 5126:
                    continue
                d = dati(j, binario, i)
                if nome in ("NORMAL", "TANGENT"):
                    q = np.clip(np.round(d * 127.0), -127, 127).astype(np.int8)
                    if q.shape[1] == 3:
                        q = np.hstack([q, np.zeros((len(q), 1), np.int8)])
                    nuovi[i] = (q.tobytes(), 5120, True, 4)
                    usato_ext = True
                elif nome.startswith("WEIGHTS_"):
                    s = d.sum(1, keepdims=True)
                    s[s == 0] = 1
                    w = d / s * 255.0
                    q = np.floor(w).astype(np.int32)
                    # il resto va al peso con la parte decimale più grande, così la somma fa sempre 255
                    resto = 255 - q.sum(1)
                    ordine = np.argsort(-(w - q), axis=1)
                    for k in range(4):
                        aggiungi = (resto > k).astype(np.int32)
                        np.add.at(q, (np.arange(len(q)), ordine[:, k]), aggiungi)
                    q[d.sum(1) == 0] = 0
                    nuovi[i] = (q.astype(np.uint8).tobytes(), 5121, True, None)
                elif nome.startswith("TEXCOORD_"):
                    if d.min() >= 0.0 and d.max() <= 1.0:
                        q = np.round(d * 65535.0).astype(np.uint16)
                        nuovi[i] = (q.tobytes(), 5123, True, None)
                        usato_ext = True
    # rotazioni delle clip: solo accessori che stanno da soli nella loro vista e che nessun altro usa
    per_vista = {}
    for i, a in enumerate(j["accessors"]):
        if "bufferView" in a:
            per_vista[a["bufferView"]] = per_vista.get(a["bufferView"], 0) + 1
    for an in j.get("animations", []):
        for c in an["channels"]:
            if c["target"].get("path") != "rotation":
                continue
            i = an["samplers"][c["sampler"]]["output"]
            a = j["accessors"][i]
            if i in nuovi or a["componentType"] != 5126 or per_vista.get(a.get("bufferView"), 0) != 1:
                continue
            d = dati(j, binario, i)
            d = d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-12)
            nuovi[i] = (np.clip(np.round(d * 32767.0), -32767, 32767).astype(np.int16).tobytes(), 5122, True, None)
    if not nuovi:
        print(f"{percorso}: niente da ridurre")
        return
    # ricompone il buffer: ogni vista ripresa in ordine, allineata a 4 byte
    nuovo = bytearray()
    vista_di = {a["bufferView"]: i for i, a in enumerate(j["accessors"]) if "bufferView" in a}
    for iv, v in enumerate(j["bufferViews"]):
        while len(nuovo) % 4:
            nuovo.append(0)
        i = vista_di.get(iv)
        if i is not None and i in nuovi:
            byte, comp, norm, passo = nuovi[i]
            a = j["accessors"][i]
            a["componentType"] = comp
            a["normalized"] = norm
            a.pop("min", None)
            a.pop("max", None)
            a.pop("byteOffset", None)
            v["byteLength"] = len(byte)
            if passo:
                v["byteStride"] = passo
            else:
                v.pop("byteStride", None)
            v["byteOffset"] = len(nuovo)
            nuovo += byte
        else:
            inizio = v.get("byteOffset", 0)
            pezzo = binario[inizio:inizio + v["byteLength"]]
            v["byteOffset"] = len(nuovo)
            nuovo += pezzo
    while len(nuovo) % 4:
        nuovo.append(0)
    j["buffers"][0]["byteLength"] = len(nuovo)
    if usato_ext:
        for chiave in ("extensionsUsed", "extensionsRequired"):
            ext = j.setdefault(chiave, [])
            if "KHR_mesh_quantization" not in ext:
                ext.append("KHR_mesh_quantization")
    testo = json.dumps(j, separators=(",", ":")).encode()
    testo += b" " * ((4 - len(testo) % 4) % 4)
    totale = 12 + 8 + len(testo) + 8 + len(nuovo)
    with open(percorso, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, totale))
        f.write(struct.pack("<II", len(testo), 0x4E4F534A))
        f.write(testo)
        f.write(struct.pack("<II", len(nuovo), 0x004E4942))
        f.write(nuovo)
    print(f"{percorso}: dati {prima // 1024} KB -> {len(nuovo) // 1024} KB")


if __name__ == "__main__":
    for p in sys.argv[1:]:
        quantizza(p)
