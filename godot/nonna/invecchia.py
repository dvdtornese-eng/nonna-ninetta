#!/usr/bin/env python3
"""Fa della nonna una nonna: capelli grigi e bianchi, sopracciglia brizzolate, pelle di una donna di circa 75 anni,
vestito più calmo, grembiule pulito. Stessa persona, stesso modello: cambiano le immagini e le normali della testa.

Gli originali sono le immagini dentro i GLB del gioco three.js (`apps/nonna-ninetta/assets/models/`), che non si
toccano: lo script si può rilanciare quante volte serve e dà sempre lo stesso risultato. Scrive in
`modelli/tex/`, aggiorna `modelli/nonna-ninetta{,-hd}.json` e le normali della testa in `modelli/nonna-ninetta.glb`.

Serve: Python con numpy e Pillow, e il programma `basisu` (pacchetto npm gratuito `basisu`, in `GLTF_LIB`).
  GLTF_LIB=/cartella/con/node_modules python3 nonna/invecchia.py [--anteprima cartella]
  poi: rm .godot/imported/nonna-ninetta* && godot --headless --path . --import
       godot --headless --path . -s res://nonna/mappa_viso.gd
Si rilancia dopo `strumenti/converti.mjs nonna-ninetta nonna-ninetta-hd` (che rimette le immagini di prima)."""
import hashlib
import io
import json
import os
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import invecchia_forma as forma  # noqa: E402
import invecchia_pelle as pelle  # noqa: E402
import invecchia_stoffa as stoffa  # noqa: E402

GODOT = Path(__file__).resolve().parent.parent
MODELLI = GODOT / "modelli"
ORIGINALI = GODOT.parent / "apps" / "nonna-ninetta" / "assets" / "models"
BASISU = Path(os.environ.get("BASISU") or Path(os.environ.get("GLTF_LIB", "/home/claude/gltft"))
              / "node_modules/basisu/bin/linux/x64/basisu")
LATO = 2048
LUMA = pelle.LUMA
# qualità ETC1S: la più alta che non pesa più dell'originale (605 KB e 166 KB)
QUALITA = {2048: 150, 1024: 150}
PESO_MAX = {2048: 605741, 1024: 166167}


IMPORTA_NORMALI = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=4
compress/uastc_level=1
compress/rdo_quality_loss=2.0
mipmaps/generate=true
detect_3d/compress_to=0
"""


def immagini(nome: str) -> dict:
    """le immagini di un GLB del gioco three.js, per nome"""
    j, corpo = forma.apri_glb(ORIGINALI / (nome + ".glb"))
    esito = {}
    for im in j["images"]:
        v = j["bufferViews"][im["bufferView"]]
        inizio = v.get("byteOffset", 0)
        esito[im["name"]] = bytes(corpo[inizio:inizio + v["byteLength"]])
    return esito


def apri_ktx2(dati: bytes) -> np.ndarray:
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "a.ktx2").write_bytes(dati)
        subprocess.run([BASISU, "-unpack", "a.ktx2"], cwd=tmp, check=True, stdout=subprocess.DEVNULL)
        png = sorted(Path(tmp).glob("a_unpacked_rgb_BC7_RGBA_0_0000.png")) \
            or sorted(Path(tmp).glob("a_unpacked_rgb_BC7_RGBA_0_0_0000.png"))
        return np.asarray(Image.open(png[0]).convert("RGB"), np.float32) / 255


def scrivi_ktx2(img: Image.Image, nome: str) -> str:
    """come `strumenti/converti.mjs`: la curva si segna «lineare», sennò Godot 4.8 la espande in RGBA"""
    lato = img.width
    with tempfile.TemporaryDirectory() as tmp:
        img.save(Path(tmp, "a.png"))
        q = QUALITA[lato]
        while True:
            subprocess.run([BASISU, "-ktx2", "-mipmap", "-q", str(q), "-comp_level", "2", "-file", "a.png",
                            "-output_file", "a.ktx2"], cwd=tmp, check=True, stdout=subprocess.DEVNULL)
            dati = bytearray(Path(tmp, "a.ktx2").read_bytes())
            if len(dati) <= PESO_MAX[lato] or q <= 40:
                break
            q -= 10
    d = struct.unpack_from("<I", dati, 48)[0]
    if dati[d + 14] == 2:
        dati[d + 14] = 1
    f = f"{nome}-{hashlib.sha1(dati).hexdigest()[:8]}.ktx2"
    (MODELLI / "tex" / f).write_bytes(dati)
    print(f"  {f}: {len(dati) // 1024} KB (q {q})")
    return f


def scrivi_webp(img: Image.Image, nome: str, peso_max: int) -> str:
    for q in (92, 88, 84, 80, 74, 68):
        b = io.BytesIO()
        img.save(b, "WEBP", quality=q, method=6)
        if b.tell() <= peso_max:
            break
    f = f"{nome}-{hashlib.sha1(b.getvalue()).hexdigest()[:8]}.webp"
    (MODELLI / "tex" / f).write_bytes(b.getvalue())
    # come le altre normali: compresse anche nella scheda grafica (Basis), sennò Godot le tiene intere in memoria
    (MODELLI / "tex" / (f + ".import")).write_text(IMPORTA_NORMALI)
    print(f"  {f}: {b.tell() // 1024} KB (q {q})")
    return f


def classi(tex, P, L):
    """di che cosa è fatto ogni punto: pelle, capelli, vestito, grembiule, scarpe"""
    r, g, b = tex[:, 0], tex[:, 1], tex[:, 2]
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    sat = tex.max(1) - tex.min(1)
    bianco = (L > 0.74) & (sat < 0.16)
    caldo = (r - b > 0.085) & (r >= g) & (L > 0.27)
    c = np.full(len(P), 2)  # vestito
    c[caldo] = 0
    c[bianco & (y < 1.49)] = 3
    c[(y > 1.475) & (L < 0.30)] = 1
    c[(y > 1.50) & (z < -0.035)] = 1
    c[(y > 1.628) & (L < 0.46)] = 1
    c[(y < 0.10) & (L < 0.42)] = 4
    # il davanti del viso è tutto pelle: occhi, sopracciglia, labbra e narici scure comprese
    viso = (np.abs(x - pelle.MEZZO) < 0.058) & (y > 1.455) & (y < 1.606) & (z > 0.045)
    c[viso] = 0
    c[(y > 1.47) & (c >= 2)] = np.where(L[(y > 1.47) & (c >= 2)] < 0.45, 1, 0)
    # le toppe sono frastagliate: decide la maggioranza nello spazio
    voti = np.stack([(c == k) for k in range(5)], 1).astype(np.float32)
    voti = forma.sfoca(P, voti, 0.0042)
    voti[np.arange(len(c)), c] += 0.12
    esito = voti.argmax(1)
    # il bordo del grembiule (e delle bretelle) era a denti: lo decide la media dei vicini, che è un bordo liscio
    quanto = forma.sfoca(P, (esito == 3)[:, None].astype(np.float32), 0.0050)[:, 0]
    altro = np.where(caldo & (y > 1.29), 0, 2)
    esito = np.where((esito == 3) & (quanto < 0.5), altro, esito)
    esito[(quanto >= 0.5) & (esito != 4) & (y < 1.49)] = 3
    esito[viso] = 0
    return esito


def attaccatura(P, nuovo, s, h, L, crocchia):
    """capelli sopra, pelle sotto, e in mezzo un passaggio a ciuffetti: il confine delle toppe è un taglio a denti"""
    testa = np.nonzero((s | h) & (P[:, 1] > 1.46))[0]
    Q = P[testa]
    di_capelli = h[testa]
    quanto = forma.sfoca(Q, di_capelli[:, None].astype(np.float32), 0.0055)[:, 0]
    della_pelle = forma.sfoca(Q, nuovo[testa] * ~di_capelli[:, None], 0.009)
    peso = forma.sfoca(Q, (~di_capelli)[:, None].astype(np.float32), 0.009)[:, 0]
    della_pelle /= np.maximum(peso, 1e-4)[:, None]
    orecchie = (np.abs(Q[:, 0]) > 0.069) & (Q[:, 1] < 1.595)
    vicini = di_capelli | ((quanto > 0.03) & ~orecchie)
    colore_h, _ = pelle.capelli(Q[vicini], np.where(di_capelli[vicini], L[testa][vicini], np.median(L[h])), crocchia)
    filo = forma.rumore(Q[vicini] / np.array([0.0013, 0.0130, 0.0040]), 65)
    a = forma.scalino(0.22, 0.86, quanto[vicini] + (filo - 0.5) * 0.85)
    a = np.where(peso[vicini] < 0.02, 1.0, a)[:, None]
    sotto = np.where((peso[vicini] < 0.02)[:, None], colore_h, della_pelle[vicini])
    sotto = np.where(~di_capelli[vicini][:, None], nuovo[testa][vicini], sotto)
    nuovo[testa[vicini]] = sotto + (colore_h - sotto) * a


def ripara_orlo(tid):
    """1 sui punti vicini al bordo di una toppa (lì l'immagine di prima si è sporcata del colore accanto)"""
    pieno = tid >= 0
    interno = pieno.copy()
    for dy, dx in ((0, 3), (0, -3), (3, 0), (-3, 0), (2, 2), (-2, -2), (2, -2), (-2, 2)):
        interno &= np.roll(pieno, (dy, dx), (0, 1))
    return (pieno & ~interno)


def main() -> None:
    V, N, U, I = forma.mesh_del_corpo(MODELLI / "nonna-ninetta.glb")
    j, corpo = forma.apri_glb(MODELLI / "nonna-ninetta.glb")
    if not j["asset"].get("extras", {}).get("invecchiata"):
        N = forma.normali_lisce(V, N, I).astype(np.float32).astype(np.float64)
        prim = next(m for m in j["meshes"] if m["name"] == "Mesh_0")["primitives"][0]
        inizio, passo, quanti, _, _ = forma.posto(j, prim["attributes"]["NORMAL"])
        for i in range(quanti):
            struct.pack_into("<3f", corpo, inizio + i * passo, *N[i])
        j["asset"].setdefault("extras", {})["invecchiata"] = 1
        forma.scrivi_glb(MODELLI / "nonna-ninetta.glb", j, corpo)
        print("normali della testa rifatte")

    grandi, piccole = immagini("nonna-ninetta-hd"), immagini("nonna-ninetta")
    colore = apri_ktx2(grandi["colore_2048"])
    tid, pesi = forma.raster(U, I, LATO)
    pieno = tid >= 0
    tri = I[tid[pieno]]
    w = pesi[pieno][..., None].astype(np.float64)

    def interpola(A):
        return (A[tri] * w).sum(1)

    T_v, verso_v = forma.tangenti(V, N, U, I)
    P = interpola(V)
    Nn = interpola(N)
    Nn /= np.linalg.norm(Nn, axis=1, keepdims=True) + 1e-12
    T = interpola(T_v)
    T -= Nn * (T * Nn).sum(1, keepdims=True)
    T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-12
    verso = np.sign(interpola(verso_v[:, None])[:, 0] + 1e-9)
    tex = colore[pieno]
    L = tex @ LUMA
    bordo = ripara_orlo(tid)[pieno].astype(np.float32)
    di = classi(tex, P, L)
    print("punti:", {n: int((di == k).sum()) for k, n in enumerate(("pelle", "capelli", "vestito", "grembiule", "scarpe"))})

    nuovo = tex.copy()
    norm = np.tile(np.array([0.0, 0.0, 1.0]), (len(P), 1))
    tieni = np.ones(len(P), np.float32)  # quanto resta delle normali di prima
    s, h, v, g, sc = (di == k for k in range(5))

    nuovo[s] = pelle.pelle(P[s], Nn[s], tex[s], L[s], bordo[s])
    davanti, _ = pelle.zone(P[s], Nn[s])
    nuovo[s] = pelle.sopracciglia(P[s], nuovo[s], davanti)
    norm[s] = pelle.normali_pelle(P[s], Nn[s], T[s], verso[s])
    tieni[s] = 0.25

    crocchia = P[h & (P[:, 2] < -0.092) & (P[:, 1] > 1.48)].mean(0)
    attaccatura(P, nuovo, s, h, L, crocchia)
    tieni[h] = 0.6

    nuovo[v] = stoffa.vestito(P[v], Nn[v], T[v], L[v])
    tieni[v] = 0.35
    nuovo[g] = stoffa.grembiule(P[g], Nn[g], L[g])
    tieni[g] = 0.3

    tela = np.zeros((LATO, LATO, 3), np.float32)
    tela[pieno] = nuovo
    tela = forma.riempi(tela, pieno)
    img = Image.fromarray((np.clip(tela, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")

    # le normali: le nostre, più un poco di quelle di prima
    mie = np.zeros((LATO, LATO, 3), np.float32)
    mie[..., 2] = 1
    mie[pieno] = norm
    resta = np.zeros((LATO, LATO), np.float32)
    resta[pieno] = tieni
    mie = forma.riempi(mie, pieno)
    resta = forma.riempi(resta[..., None], pieno)[..., 0]

    def normali(dati: bytes, lato: int) -> Image.Image:
        prima = np.asarray(Image.open(io.BytesIO(dati)).convert("RGB").resize((lato, lato), Image.BICUBIC), np.float32)
        prima = prima / 255 * 2 - 1
        k = LATO // lato
        m = mie.reshape(lato, k, lato, k, 3).mean((1, 3))
        r = resta.reshape(lato, k, lato, k).mean((1, 3))[..., None]
        n = np.concatenate([m[..., :2] + prima[..., :2] * r, m[..., 2:]], -1)
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        return Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8), "RGB")

    if "--anteprima" in sys.argv:
        dove = Path(sys.argv[sys.argv.index("--anteprima") + 1])
        img.save(dove / "colore.png")
        normali(grandi["normali_1024"], 1024).save(dove / "normali.png")
        mappa = np.zeros((LATO, LATO), np.uint8)
        mappa[pieno] = di * 50 + 40
        Image.fromarray(mappa).save(dove / "classi.png")

    vecchie = set()

    def aggiorna(nome: str, colore_f: str, normali_f: str) -> None:
        f = MODELLI / (nome + ".json")
        info = json.loads(f.read_text())
        m = info["materiali"]["Material_0"]
        vecchie.update({m["colore"], m["normali"]} - {colore_f, normali_f})
        m["colore"], m["normali"] = colore_f, normali_f
        f.write_text(json.dumps(info, separators=(",", ":")))

    normali_hd = scrivi_webp(normali(grandi["normali_1024"], 1024), "normali_anziana_1024", len(grandi["normali_1024"]))
    aggiorna("nonna-ninetta-hd", scrivi_ktx2(img, "colore_anziana_2048"), normali_hd)
    normali_lo = scrivi_webp(normali(piccole["Image_1"], 512), "normali_anziana_512", len(piccole["Image_1"]))
    aggiorna("nonna-ninetta", scrivi_ktx2(img.resize((1024, 1024), Image.LANCZOS), "colore_anziana_1024"), normali_lo)

    # le immagini che nessun modello indica più si tolgono, per non portarsele nel pacco
    usate = "".join(p.read_text() for p in MODELLI.glob("*.json"))
    for f in vecchie:
        if f and f not in usate:
            for p in (MODELLI / "tex").glob(f + "*"):
                p.unlink()


if __name__ == "__main__":
    main()
