#!/usr/bin/env python3
"""Cuoce le due immagini che gli shader della terra leggono e che non cambiano mai:

  materiali/terreno/mappa.png   sulla pianta del mondo (x −45,75…53,75 · z −64,5…36,5, 12,5 cm a pixel):
      R = piede scuro (1 = aperto, 0 = contro un muro)   G = foglie cadute sotto gli alberi
      B = terra battuta dei sentieri verso i luoghi      (RGB senza alfa)
  materiali/terreno/altezza.png  R = altezza del terreno, (h + 3) / 5
  materiali/terreno/rumore.png   rumore che si ripete senza cuciture: R largo, G medio, B fine, A altro medio

Uso (da godot/): python3 mondo/terra/cuoci_mappe.py     (serve numpy e Pillow)
"""
import json, os, struct
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
G = os.path.abspath(os.path.join(QUI, "../.."))
DEST = os.path.join(G, "materiali/terreno")
X0, Z0, LX, LZ, PASSO = -45.75, -64.5, 99.5, 101.0, 0.125
NX, NZ = int(round(LX / PASSO)), int(round(LZ / PASSO))


def glb(nome):
    """[(nome nodo, vertici Nx3 nel mondo, triangoli Mx3)] di un modello convertito"""
    g = open(os.path.join(G, "modelli", nome + ".glb"), "rb").read()
    lj = struct.unpack("<I", g[12:16])[0]
    j = json.loads(g[20:20 + lj])
    bin_ = g[20 + lj + 8:]

    def leggi(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        tipo = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        passo = v.get("byteStride", 0) or n * np.dtype(tipo).itemsize
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        grezzi = np.frombuffer(bin_, np.uint8, count=passo * (a["count"] - 1) + n * np.dtype(tipo).itemsize, offset=o)
        righe = np.lib.stride_tricks.as_strided(grezzi, (a["count"], n * np.dtype(tipo).itemsize), (passo, 1))
        return np.ascontiguousarray(righe).view(tipo).reshape(a["count"], n)

    fuori = []
    for nodo in j["nodes"]:
        if "mesh" not in nodo:
            continue
        for p in j["meshes"][nodo["mesh"]]["primitives"]:
            v = leggi(p["attributes"]["POSITION"]).astype(np.float64)
            v = v * np.array(nodo.get("scale", [1, 1, 1])) + np.array(nodo.get("translation", [0, 0, 0]))
            fuori.append((nodo.get("name"), v, leggi(p["indices"]).reshape(-1, 3).astype(np.int64)))
    return fuori


ALT = json.load(open(os.path.join(G, "dati/altezze.json")))


def altezze(x, z):
    h = np.array([-285 if v is None else v for v in ALT["h"]], np.float64).reshape(ALT["nz"], ALT["nx"]) / 100
    fx = np.clip((x - ALT["x0"]) / ALT["passo"], 0, ALT["nx"] - 1.001)
    fz = np.clip((z - ALT["z0"]) / ALT["passo"], 0, ALT["nz"] - 1.001)
    i, k = fx.astype(int), fz.astype(int)
    tx, tz = fx - i, fz - k
    a = h[k, i] * (1 - tx) + h[k, i + 1] * tx
    b = h[k + 1, i] * (1 - tx) + h[k + 1, i + 1] * tx
    v = a * (1 - tz) + b * tz
    dentro = (x >= -31.75) & (x <= 39.75) & (z >= -50.5) & (z <= 45.5)
    return np.where(dentro, v, np.where(z < 35, 0.12, -2.85))


def pianta(modelli, sotto=0.8):
    """maschera di ciò che tocca terra: i triangoli che scendono entro `sotto` metri dal suolo, visti dall'alto"""
    im = Image.new("L", (NX, NZ), 0)
    d = ImageDraw.Draw(im)
    for nome in modelli:
        for _, v, t in glb(nome):
            p = v[t]                                   # M × 3 vertici × xyz
            c = p.mean(axis=1)
            basso = p[:, :, 1].min(axis=1) < altezze(c[:, 0], c[:, 2]) + sotto
            px = np.stack([(p[:, :, 0] - X0) / PASSO, (p[:, :, 2] - Z0) / PASSO], -1)
            for tri in px[basso]:
                d.polygon([tuple(q) for q in tri], fill=255, outline=255)
    return im


def sfoca(im, metri):
    return np.asarray(im.filter(ImageFilter.GaussianBlur(metri / PASSO)), np.float64) / 255


def segmenti(punti, larghezza, gx, gz, mosso):
    """quanto ogni pixel è «sentiero»: distanza da una spezzata, con il bordo mosso dal rumore"""
    d = np.full(gx.shape, 1e9)
    for (ax, az), (bx, bz) in zip(punti, punti[1:]):
        vx, vz = bx - ax, bz - az
        t = np.clip(((gx - ax) * vx + (gz - az) * vz) / (vx * vx + vz * vz), 0, 1)
        d = np.minimum(d, np.hypot(gx - ax - t * vx, gz - az - t * vz))
    return np.clip((larghezza + mosso - d) / 0.55, 0, 1)


def rumore_tileabile(n, grana, seme):
    """rumore che combacia ai bordi: rumore bianco filtrato in frequenza (grana = pixel di una macchia)"""
    r = np.random.default_rng(seme).normal(size=(n, n))
    fx = np.fft.fftfreq(n)[None, :]
    fz = np.fft.fftfreq(n)[:, None]
    f = np.hypot(fx, fz)
    filtro = np.exp(-(f * grana) ** 2) / np.maximum(f, 1 / n) ** 0.6
    filtro[0, 0] = 0
    v = np.real(np.fft.ifft2(np.fft.fft2(r) * filtro))
    # spalmato in modo uniforme fra 0 e 1: così le soglie negli shader prendono la parte di superficie voluta
    ordine = v.ravel().argsort().argsort().reshape(n, n)
    return ordine / (n * n - 1)


def main():
    os.makedirs(DEST, exist_ok=True)
    rum = np.stack([rumore_tileabile(256, g, s) for g, s in ((45, 1), (16, 2), (3, 3), (12, 4))], -1)
    Image.fromarray((rum * 255).astype(np.uint8), "RGBA").save(os.path.join(DEST, "rumore.png"), optimize=True)

    gx, gz = np.meshgrid(X0 + (np.arange(NX) + .5) * PASSO, Z0 + (np.arange(NZ) + .5) * PASSO)
    mosso = rum[:, :, 1][np.arange(NZ) % 256][:, np.arange(NX) % 256] * 0.7 - 0.35

    case = pianta(["masseria-edifici"])
    muri = pianta(["muri"], 0.5)
    pozzo = pianta(["pozzo"], 0.45)
    # stretto e scuro contro il muro, più largo e tenue intorno alle case
    scuro = 0.62 * np.clip(sfoca(muri, 0.28) * 1.9, 0, 1)
    scuro = np.maximum(scuro, 0.66 * np.clip(sfoca(case, 0.35) * 1.9, 0, 1))
    scuro = np.maximum(scuro, 0.6 * np.clip(sfoca(pozzo, 0.22) * 1.8, 0, 1))
    largo = 0.3 * np.clip(sfoca(case, 1.6) * 1.7, 0, 1)
    ao = 1 - np.clip(scuro + largo * (1 - scuro), 0, 1)

    foglie = np.zeros(gx.shape)
    info = json.load(open(os.path.join(G, "modelli/vegetazione.json")))
    for nome, raggio in (("ulivo0_tronco", 3.4), ("ulivo1_tronco", 3.4), ("ulivo2_tronco", 3.4),
                         ("fico_tronco", 3.0), ("mandorlo_tronco", 2.4)):
        v = info["istanze"].get(nome, [])
        for i in range(0, len(v), 10):
            d = np.hypot(gx - v[i], gz - v[i + 2])
            foglie = np.maximum(foglie, np.clip(1.15 - d / raggio, 0, 1))

    # i percorsi della nonna (stessi punti di mondo.js): dove passa ogni giorno l'erba non cresce
    sentiero = np.zeros(gx.shape)
    for punti, larg in (
            ([(0, 1.6), (-4.5, 4), (-9, 3.4), (-12.4, 2.4)], 0.55),                 # pozzo → orto
            ([(5, 1.0), (8, 5), (8, 23.5), (6.5, 27.5), (2.9, 28)], 0.75),          # piazza → uliveto
            ([(6.5, 27.5), (5, 31.6)], 0.55),                                       # → belvedere
            ([(5, 0.5), (9, -2.5), (12.4, -5.6), (13, -9)], 0.9),                   # pozzo → portale
            ([(12.4, -5.6), (17.5, -5.6)], 0.5)):                                   # verso l'Ape
        sentiero = np.maximum(sentiero, segmenti(punti, larg, gx, gz, mosso))

    def a8(v):
        return (np.clip(v, 0, 1) * 255 + .5).astype(np.uint8)
    Image.fromarray(np.stack([a8(ao), a8(foglie), a8(sentiero)], -1), "RGB").save(os.path.join(DEST, "mappa.png"), optimize=True)
    # l'altezza basta più rada (25 cm): la leggono i muri per sapere quanto sono alti da terra
    hx, hz = np.meshgrid(X0 + (np.arange(NX // 2) + .5) * PASSO * 2, Z0 + (np.arange(NZ // 2) + .5) * PASSO * 2)
    Image.fromarray(a8((altezze(hx, hz) + 3) / 5), "L").save(os.path.join(DEST, "altezza.png"), optimize=True)
    print("mappa", NX, NZ)


if __name__ == "__main__":
    main()
