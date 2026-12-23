#!/usr/bin/env python3
"""Ape e bicicletta per Godot, dagli originali Meshy di Davide (20.000 triangoli, immagini WebP).

Quelli del gioco three.js erano ridotti a 4.000 triangoli e si erano rotti (lamiere accartocciate, raggi a schegge).
Gli originali stanno nella storia del repository del sito (versione del 6/12). Scrive in godot/modelli/ la sola
geometria (come converti.mjs), il .json dei materiali e in modelli/tex/ il colore (512 px) e ruvidità/metallo (128).
Le normali degli originali sono quasi piatte (inclinazione media 1,5°): si lasciano fuori.

Uso: python3 godot_meshy.py ape-camper-arancione.glb bici-vintage.glb   (serve Pillow)"""
import hashlib
import io
import json
import struct
import sys
from pathlib import Path

from PIL import Image

MODELLI = Path(__file__).resolve().parents[2] / "godot" / "modelli"
# nome breve delle immagini, lato del colore
NOMI = {"ape-camper-arancione": "ape", "bici-vintage": "bici"}
LATO_COLORE, LATO_ORM = 512, 128


def leggi(percorso: Path):
    b = percorso.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    inizio = 20 + n + 8
    return j, b[inizio:inizio + struct.unpack("<I", b[20 + n:24 + n])[0]]


def pezzo(j, dati, vista):
    v = j["bufferViews"][vista]
    return dati[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]


def immagine(j, dati, riferimento, lato, nome):
    tex = j["textures"][riferimento["index"]]
    sorgente = tex.get("extensions", {}).get("EXT_texture_webp", tex)["source"]
    img = Image.open(io.BytesIO(pezzo(j, dati, j["images"][sorgente]["bufferView"]))).convert("RGB")
    out = io.BytesIO()
    img.resize((lato, lato), Image.LANCZOS).save(out, "WEBP", quality=92, method=6)
    file = f"{nome}-{hashlib.sha1(out.getvalue()).hexdigest()[:8]}.webp"
    (MODELLI / "tex" / file).write_bytes(out.getvalue())
    return file


def converti(origine: Path):
    nome = origine.stem
    j, dati = leggi(origine)
    mat = j["materials"][0]["pbrMetallicRoughness"]
    colore = immagine(j, dati, mat["baseColorTexture"], LATO_COLORE, NOMI[nome] + "-colore")
    orm = immagine(j, dati, mat["metallicRoughnessTexture"], LATO_ORM, NOMI[nome] + "-orm")

    # solo le viste della geometria, riscritte di seguito
    prim = j["meshes"][0]["primitives"][0]
    usati = [prim["indices"], *prim["attributes"].values()]
    nuovo, viste, accessori = bytearray(), [], []
    for i in usati:
        a = dict(j["accessors"][i])
        v = j["bufferViews"][a["bufferView"]]
        viste.append({"buffer": 0, "byteOffset": len(nuovo), "byteLength": v["byteLength"],
                      **{k: v[k] for k in ("byteStride", "target") if k in v}})
        nuovo += pezzo(j, dati, a["bufferView"])
        nuovo += b"\0" * (-len(nuovo) % 4)
        a["bufferView"] = len(viste) - 1
        accessori.append(a)
    glb = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}],
           "meshes": [{"primitives": [{"indices": 0, "material": 0, "attributes": {k: n + 1 for n, k in enumerate(prim["attributes"])}}]}],
           "materials": [{"name": "Material_0", "pbrMetallicRoughness": {}}],
           "accessors": accessori, "bufferViews": viste, "buffers": [{"byteLength": len(nuovo)}]}
    testo = json.dumps(glb, separators=(",", ":")).encode()
    testo += b" " * (-len(testo) % 4)
    (MODELLI / f"{nome}.glb").write_bytes(
        struct.pack("<III", 0x46546C67, 2, 28 + len(testo) + len(nuovo))
        + struct.pack("<II", len(testo), 0x4E4F534A) + testo + struct.pack("<II", len(nuovo), 0x004E4942) + nuovo)

    info = {"colore": colore, "normali": None, "orm": orm, "emissione": None, "occlusione": None, "base": [1, 1, 1, 1],
            "emette": [0, 0, 0], "ruvido": 1, "metallo": 1, "alfa": "OPAQUE", "taglio": 0.5, "due": False, "normale": 1,
            "ripeti": True, "trasmissione": 0, "speculare": 1}
    (MODELLI / f"{nome}.json").write_text(json.dumps({"materiali": {"Material_0": info}, "istanze": {}, "extra": {}}, separators=(",", ":")))
    print(f"{nome}: {accessori[0]['count'] // 3} triangoli, {colore}, {orm}")


for f in sys.argv[1:]:
    converti(Path(f))
