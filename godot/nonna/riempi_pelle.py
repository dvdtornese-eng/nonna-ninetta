#!/usr/bin/env python3
"""Riempie il nero fra un pezzo e l'altro dell'immagine della nonna (colore di Material_0).

L'atlante di Meshy è a pezzetti su fondo nero: nelle copie rimpicciolite (mipmap, e la 1024 della qualità leggera) il
nero entra nei bordi e sul viso compaiono righe sottili dall'orecchio al mento (collaudo iPhone, 24/12). Qui ogni punto
fuori dai pezzi prende il colore dei pezzi vicini; la leggera si rifà da quella grande già pulita.
Si lancia dopo `strumenti/converti.mjs nonna-ninetta nonna-ninetta-hd`, una volta. Serve basisu (BASISU=percorso) e Pillow,
numpy. Uso: BASISU=…/basisu python3 nonna/riempi_pelle.py
"""
import hashlib
import json
import os
import struct
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

MODELLI = Path(__file__).resolve().parent.parent / "modelli"
BASISU = os.environ.get("BASISU", "basisu")
MATERIALE = "Material_0"
# file del modello → (lato dell'immagine, peso massimo in byte: quello di prima, lo controlla test_nonna_aspetto)
USCITE = {"nonna-ninetta-hd": (2048, 606_000), "nonna-ninetta": (1024, 170_000)}
QUALITA = (192, 170, 160, 150, 140, 128, 112, 96, 80)  ## ETC1S: la prima che sta nel peso


def maschera(lato: int) -> np.ndarray:
    """I punti dell'immagine coperti da un triangolo del modello"""
    d = (MODELLI / "nonna-ninetta.glb").read_bytes()
    n = struct.unpack_from("<I", d, 12)[0]
    j = json.loads(d[20:20 + n])
    binario = d[28 + n:]

    def leggi(i: int, tipo: str, campi: int) -> np.ndarray:
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        passo = v.get("byteStride") or np.dtype(tipo).itemsize * campi
        inizio = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        righe = [np.frombuffer(binario, tipo, campi, inizio + k * passo) for k in range(a["count"])]
        return np.array(righe)

    im = Image.new("L", (lato, lato), 0)
    penna = ImageDraw.Draw(im)
    for mesh in j["meshes"]:
        for p in mesh["primitives"]:
            if j["materials"][p.get("material", 0)].get("name") != MATERIALE:
                continue
            uv = leggi(p["attributes"]["TEXCOORD_0"], "<f4", 2) * lato
            tipo = {5123: "<u2", 5125: "<u4"}[j["accessors"][p["indices"]]["componentType"]]
            indici = leggi(p["indices"], tipo, 1).reshape(-1, 3)
            for t in indici:
                penna.polygon([tuple(uv[k]) for k in t], fill=255, outline=255)
    return np.array(im) > 0


def riempi(px: np.ndarray, pieno: np.ndarray, giri: int = 8) -> np.ndarray:
    """Ogni pezzo si allarga nel nero un punto alla volta, coi suoi colori (una media con gli altri portava il chiaro
    del grembiule e della pelle sull'orlo dei capelli). Ciò che resta lontano, che si vede solo nelle copie minuscole,
    prende il colore medio di tutta l'immagine"""
    px, pieno = px.copy(), pieno.copy()
    for _ in range(giri):
        for passo, asse in ((1, 0), (-1, 0), (1, 1), (-1, 1)):
            nuovo = ~pieno & np.roll(pieno, passo, asse)
            px[nuovo] = np.roll(px, passo, asse)[nuovo]
            pieno |= nuovo
    px[~pieno] = px[pieno].mean(0)
    return px


def apri_ktx2(f: Path, tmp: str) -> Image.Image:
    subprocess.run([BASISU, "-unpack", str(f.resolve())], cwd=tmp, check=True, stdout=subprocess.DEVNULL)
    png = next(Path(tmp).glob("*unpacked_rgba_BC7_RGBA_0_0000.png"))
    return Image.open(png).convert("RGB")


def scrivi_ktx2(im: Image.Image, prima: str, peso: int, tmp: str) -> str:
    """Scrive in modelli/tex e restituisce il nome (quello di prima con l'impronta nuova, come converti.mjs)"""
    im.save(Path(tmp) / "a.png")
    for q in QUALITA:
        subprocess.run([BASISU, "-ktx2", "-mipmap", "-q", str(q), "-comp_level", "2", "a.png"], cwd=tmp, check=True,
                       stdout=subprocess.DEVNULL)
        b = bytearray((Path(tmp) / "a.ktx2").read_bytes())
        if len(b) <= peso:
            break
    else:
        raise SystemExit("%s: non sta in %d byte" % (prima, peso))
    d = struct.unpack_from("<I", b, 48)[0]
    if b[d + 4 + 10] == 2:  # come converti.mjs: «lineare», al colore pensa lo shader
        b[d + 4 + 10] = 1
    nome = "%s-%s.ktx2" % (prima.rsplit("-", 1)[0], hashlib.sha1(b).hexdigest()[:8])
    (MODELLI / "tex" / nome).write_bytes(b)
    return nome


def main() -> None:
    schede = {n: json.loads((MODELLI / f"{n}.json").read_text()) for n in USCITE}
    grande = MODELLI / "tex" / schede["nonna-ninetta-hd"]["materiali"][MATERIALE]["colore"]
    if schede["nonna-ninetta-hd"]["materiali"][MATERIALE].get("riempita"):
        print("già pulita")
        return
    with tempfile.TemporaryDirectory() as tmp:
        lato = USCITE["nonna-ninetta-hd"][0]
        px = np.asarray(apri_ktx2(grande, tmp), np.float32)
        pulita = Image.fromarray(riempi(px, maschera(lato)).round().astype(np.uint8))
    for n, (lato, peso) in USCITE.items():
        voce = schede[n]["materiali"][MATERIALE]
        vecchia = MODELLI / "tex" / voce["colore"]
        with tempfile.TemporaryDirectory() as tmp:
            voce["colore"] = scrivi_ktx2(pulita.resize((lato, lato), Image.LANCZOS), vecchia.name, peso, tmp)
        testo = (MODELLI / f"{n}.json").read_text().replace(
            f'"colore":"{vecchia.name}"', f'"colore":"{voce["colore"]}","riempita":true')
        (MODELLI / f"{n}.json").write_text(testo)
        print(n, vecchia.name, vecchia.stat().st_size, "->", voce["colore"], (MODELLI / "tex" / voce["colore"]).stat().st_size)
        vecchia.unlink()
        Path(str(vecchia) + ".uid").unlink(missing_ok=True)


if __name__ == "__main__":
    main()
