#!/usr/bin/env python3
"""Toglie le scale a zero da modelli/nonna-ninetta.glb.

Il gioco three.js nasconde alcuni oggetti (le fette di zucchina) scalandoli a 0: Godot, importando le animazioni,
ricava la rotazione di ogni nodo dalla sua matrice, e da una matrice nulla non si può («Basis must be normalized»,
22 errori). La scala 0,0001 è identica a vedersi (un decimo di millimetro su un metro) e la matrice resta buona.
Si rilancia dopo `strumenti/converti.mjs nonna-ninetta`. Uso: python3 nonna/sana_modello.py
"""
import json
import struct
from pathlib import Path

MINIMA = 1e-4
FILE = Path(__file__).resolve().parent.parent / "modelli" / "nonna-ninetta.glb"


def main() -> None:
    dati = FILE.read_bytes()
    lung_json = struct.unpack_from("<I", dati, 12)[0]
    j = json.loads(dati[20:20 + lung_json])
    resto = bytearray(dati[20 + lung_json:])  # intestazione del blocco binario (8 byte) e dati
    cambiati = 0
    for nodo in j["nodes"]:
        if "scale" in nodo and any(abs(v) < MINIMA for v in nodo["scale"]):
            nodo["scale"] = [v if abs(v) >= MINIMA else MINIMA for v in nodo["scale"]]
            cambiati += 1
    uscite = set()
    for anim in j.get("animations", []):
        for canale in anim["channels"]:
            if canale["target"]["path"] == "scale":
                uscite.add(anim["samplers"][canale["sampler"]]["output"])
    for indice in uscite:
        acc = j["accessors"][indice]
        assert acc["componentType"] == 5126, "le scale devono essere float"
        vista = j["bufferViews"][acc["bufferView"]]
        passo = vista.get("byteStride", 12)
        inizio = 8 + vista.get("byteOffset", 0) + acc.get("byteOffset", 0)
        for i in range(acc["count"]):
            posto = inizio + i * passo
            v = struct.unpack_from("<3f", resto, posto)
            if any(abs(c) < MINIMA for c in v):
                struct.pack_into("<3f", resto, posto, *[c if abs(c) >= MINIMA else MINIMA for c in v])
                cambiati += 1
        for chiave in ("min", "max"):
            if chiave in acc:
                acc[chiave] = [c if abs(c) >= MINIMA else MINIMA for c in acc[chiave]]
    testo = json.dumps(j, separators=(",", ":")).encode()
    testo += b" " * (-len(testo) % 4)
    fuori = struct.pack("<4sII", b"glTF", 2, 20 + len(testo) + len(resto))
    fuori += struct.pack("<I4s", len(testo), b"JSON") + testo + bytes(resto)
    FILE.write_bytes(fuori)
    print(f"sanati {cambiati} valori")


if __name__ == "__main__":
    main()
