"""Aiuti di `invecchia.py`: la forma della nonna (GLB), dove sta nello spazio ogni punto della sua immagine,
rumore e sfocature in 3D. Lavorare in 3D e non sull'immagine è ciò che toglie le cuciture: l'immagine è a toppe,
ma un colore che dipende solo dal posto sul corpo combacia da sé fra una toppa e l'altra."""
import json
import struct
from pathlib import Path

import numpy as np

TIPI = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}
QUANTI = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def apri_glb(percorso: Path):
    dati = percorso.read_bytes()
    lungo = struct.unpack_from("<I", dati, 12)[0]
    j = json.loads(dati[20:20 + lungo])
    return j, bytearray(dati[20 + lungo + 8:])


def scrivi_glb(percorso: Path, j: dict, corpo: bytearray) -> None:
    testo = json.dumps(j, separators=(",", ":")).encode()
    testo += b" " * (-len(testo) % 4)
    corpo += b"\0" * (-len(corpo) % 4)
    fuori = struct.pack("<4sII", b"glTF", 2, 28 + len(testo) + len(corpo))
    fuori += struct.pack("<I4s", len(testo), b"JSON") + testo
    percorso.write_bytes(fuori + struct.pack("<I4s", len(corpo), b"BIN\0") + bytes(corpo))


def posto(j: dict, indice: int):
    """(inizio, passo, quanti, componenti, tipo) di un accessore dentro il blocco binario"""
    a = j["accessors"][indice]
    v = j["bufferViews"][a["bufferView"]]
    tipo = TIPI[a["componentType"]]
    n = QUANTI[a["type"]]
    passo = v.get("byteStride", 0) or np.dtype(tipo).itemsize * n
    return v.get("byteOffset", 0) + a.get("byteOffset", 0), passo, a["count"], n, tipo


def accessore(j: dict, corpo: bytearray, indice: int) -> np.ndarray:
    inizio, passo, quanti, n, tipo = posto(j, indice)
    largo = np.dtype(tipo).itemsize
    grezzo = np.frombuffer(bytes(corpo), np.uint8, offset=inizio, count=passo * (quanti - 1) + largo * n)
    righe = np.arange(quanti)[:, None] * passo + np.arange(largo * n)
    return grezzo[righe].view(tipo).reshape(quanti, n)


def mesh_del_corpo(percorso: Path):
    """vertici, normali, UV e triangoli della nonna (`Mesh_0`)"""
    j, corpo = apri_glb(percorso)
    p = next(m for m in j["meshes"] if m["name"] == "Mesh_0")["primitives"][0]
    a = p["attributes"]
    return (accessore(j, corpo, a["POSITION"]).astype(np.float64), accessore(j, corpo, a["NORMAL"]).astype(np.float64),
            accessore(j, corpo, a["TEXCOORD_0"]).astype(np.float64), accessore(j, corpo, p["indices"]).astype(int).reshape(-1, 3))


def saldati(V: np.ndarray):
    """indice dei vertici uguali nello spazio (nell'immagine a toppe lo stesso punto è ripetuto)"""
    chiavi = np.round(V * 20000).astype(np.int64)
    _, primo, inv = np.unique(chiavi, axis=0, return_index=True, return_inverse=True)
    return primo, inv.ravel()


def normali_lisce(V, N, I, passi=12, basso=1.43, alto=1.45):
    """Le normali della testa di Meshy sono a schegge (triangoli chiari e scuri intorno a naso e bocca, «cuciture»):
    si rifanno da una copia ammorbidita della forma. La forma vera non si tocca."""
    primo, inv = saldati(V)
    P = V[primo]
    n = len(P)
    T = inv[I]
    E = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])
    E = np.unique(np.concatenate([E, E[:, ::-1]]), axis=0)
    E = E[E[:, 0] != E[:, 1]]
    grado = np.maximum(np.bincount(E[:, 0], minlength=n), 1)[:, None]

    def media(X):
        S = np.zeros_like(X)
        np.add.at(S, E[:, 0], X[E[:, 1]])
        return S / grado

    Q = P.copy()
    for _ in range(passi):
        Q += 0.55 * (media(Q) - Q)
        Q -= 0.476 * (media(Q) - Q)
    facce = np.cross(Q[T[:, 1]] - Q[T[:, 0]], Q[T[:, 2]] - Q[T[:, 0]])
    M = np.zeros((n, 3))
    for k in range(3):
        np.add.at(M, T[:, k], facce)
    M /= np.linalg.norm(M, axis=1, keepdims=True) + 1e-12
    for _ in range(8):
        M = M + media(M)
        M /= np.linalg.norm(M, axis=1, keepdims=True) + 1e-12
    M = M[inv]
    peso = np.clip((V[:, 1] - basso) / (alto - basso), 0, 1)[:, None]
    # nelle pieghe (palpebre, narici) una normale opposta alla sua non si tocca
    M = np.where(((M * N).sum(1) < -0.2)[:, None], N, M)
    out = N * (1 - peso) + M * peso
    return out / (np.linalg.norm(out, axis=1, keepdims=True) + 1e-12)


def tangenti(V, N, U, I):
    """tangenti per vertice lungo u (come le ricava Godot) e verso della bitangente"""
    e1, e2 = V[I[:, 1]] - V[I[:, 0]], V[I[:, 2]] - V[I[:, 0]]
    d1, d2 = U[I[:, 1]] - U[I[:, 0]], U[I[:, 2]] - U[I[:, 0]]
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    r = np.where(np.abs(r) < 1e-14, 1e-14, r)[:, None]
    t = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r
    b = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / r
    T, B = np.zeros_like(V), np.zeros_like(V)
    for k in range(3):
        np.add.at(T, I[:, k], t)
        np.add.at(B, I[:, k], b)
    T -= N * (T * N).sum(1, keepdims=True)
    T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-12
    verso = np.sign((np.cross(N, T) * B).sum(1))
    verso[verso == 0] = 1
    return T, verso


def raster(U, I, lato):
    """per ogni punto dell'immagine: triangolo (-1 = vuoto) e pesi baricentrici"""
    P = U * lato
    tid = -np.ones((lato, lato), np.int32)
    pesi = np.zeros((lato, lato, 3), np.float32)
    for t, (a, b, c) in enumerate(I):
        pa, pb, pc = P[a], P[b], P[c]
        x0, x1 = max(int(min(pa[0], pb[0], pc[0])), 0), min(int(np.ceil(max(pa[0], pb[0], pc[0]))) + 1, lato)
        y0, y1 = max(int(min(pa[1], pb[1], pc[1])), 0), min(int(np.ceil(max(pa[1], pb[1], pc[1]))) + 1, lato)
        den = (pb[1] - pc[1]) * (pa[0] - pc[0]) + (pc[0] - pb[0]) * (pa[1] - pc[1])
        if x1 <= x0 or y1 <= y0 or abs(den) < 1e-12:
            continue
        xs = np.arange(x0, x1) + 0.5 - pc[0]
        ys = (np.arange(y0, y1) + 0.5 - pc[1])[:, None]
        u = ((pb[1] - pc[1]) * xs + (pc[0] - pb[0]) * ys) / den
        v = ((pc[1] - pa[1]) * xs + (pa[0] - pc[0]) * ys) / den
        w = 1 - u - v
        dentro = (u >= -1e-4) & (v >= -1e-4) & (w >= -1e-4)
        tid[y0:y1, x0:x1][dentro] = t
        pesi[y0:y1, x0:x1][dentro] = np.stack([u, v, w], -1)[dentro]
    return tid, pesi


def riempi(img: np.ndarray, pieno: np.ndarray) -> np.ndarray:
    """I vuoti fra le toppe prendono il colore del pieno più vicino: senza, le immagini ridotte (mipmap) tirano dentro
    il nero e il bianco dei vicini e sul viso compaiono puntini e righe."""
    img, pieno = img.copy(), pieno.copy()
    # Prima ogni toppa si allarga di qualche punto col SUO colore: le schegge di triangolo più strette di un punto
    # non coprono nessun centro, e senza questo pescherebbero il colore della toppa vicina (puntini bianchi sul naso).
    for _ in range(8):
        somma = np.zeros_like(img)
        quanti = np.zeros(pieno.shape, np.float32)
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            vicino = np.roll(pieno, (dy, dx), (0, 1))
            somma += np.roll(img, (dy, dx), (0, 1)) * vicino[..., None]
            quanti += vicino
        nuovi = ~pieno & (quanti > 0)
        img[nuovi] = somma[nuovi] / quanti[nuovi][:, None]
        pieno |= nuovi
    livelli = [(img * pieno[..., None], pieno.astype(np.float32))]
    while livelli[-1][0].shape[0] > 1:
        c, w = livelli[-1]
        h = c.shape[0] // 2
        livelli.append((c.reshape(h, 2, h, 2, -1).sum((1, 3)), w.reshape(h, 2, h, 2).sum((1, 3))))
    c, w = livelli[-1]
    esito = c / np.maximum(w, 1e-9)[..., None]
    for c, w in reversed(livelli[:-1]):
        sopra = np.repeat(np.repeat(esito, 2, 0), 2, 1)
        esito = np.where((w > 0)[..., None], c / np.maximum(w, 1e-9)[..., None], sopra)
    return esito


def sfoca(P: np.ndarray, valori: np.ndarray, sigma: float, cella: float = 0.0) -> np.ndarray:
    """media gaussiana dei valori dei punti vicini NELLO SPAZIO (non nell'immagine)"""
    cella = cella or sigma / 2.0
    basso = P.min(0) - 3 * sigma
    q = (P - basso) / cella
    g = (q + 0.5).astype(np.int64)
    forma = tuple(g.max(0) + int(3 * sigma / cella) + 2)
    piatto = np.ravel_multi_index(g.T, forma)
    totale = int(np.prod(forma))
    canali = [np.bincount(piatto, minlength=totale).astype(np.float32).reshape(forma)]
    for k in range(valori.shape[1]):
        canali.append(np.bincount(piatto, weights=valori[:, k], minlength=totale).astype(np.float32).reshape(forma))
    raggio = max(int(round(sigma / cella)), 1)
    for i, c in enumerate(canali):
        for asse in range(3):
            for _ in range(3):  # tre medie mobili ≈ una gaussiana
                s = np.cumsum(np.pad(c, [(raggio + 1, raggio) if a == asse else (0, 0) for a in range(3)]), axis=asse,
                              dtype=np.float64)
                n = c.shape[asse]
                c = (np.take(s, np.arange(2 * raggio + 1, 2 * raggio + 1 + n), axis=asse)
                     - np.take(s, np.arange(n), axis=asse)).astype(np.float32) / (2 * raggio + 1)
        canali[i] = c
    # La lettura è fra le otto celle vicine: presa dalla cella più vicina, i bordi (spalline, colletto) uscivano a scalini.
    i0 = np.floor(q).astype(np.int64)
    f = (q - i0).astype(np.float32)
    letti = np.zeros((len(P), len(canali)), np.float32)
    for angolo in np.ndindex(2, 2, 2):
        quota = np.prod(np.where(np.array(angolo), f, 1.0 - f), axis=1)
        dove = tuple((i0 + angolo).T)
        for k, c in enumerate(canali):
            letti[:, k] += c[dove] * quota
    return letti[:, 1:] / np.maximum(letti[:, :1], 1e-12)


def _caso(ix, iy, iz, seme):
    h = (ix * 374761393 + iy * 668265263 + iz * 1440662683 + seme * 1013904223) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF).astype(np.float32) / 0xFFFFFF


def rumore(P: np.ndarray, seme: int = 0) -> np.ndarray:
    """rumore morbido in 3D fra 0 e 1; `P` è già diviso per la grandezza voluta"""
    i = np.floor(P).astype(np.int64)
    f = (P - i).astype(np.float32)
    f = f * f * (3 - 2 * f)
    esito = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                esito = esito + w * _caso(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seme)
    return esito


def scalino(a: float, b: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def da_linea(x: np.ndarray, y: np.ndarray, punti: list) -> tuple:
    """distanza nel piano (x, y) da una spezzata e posizione lungo di essa (0…1)"""
    migliore = np.full(x.shape, 1e9, np.float32)
    lungo = np.zeros(x.shape, np.float32)
    tratti = [np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(punti, punti[1:])]
    fatto = 0.0
    for (a, b), l in zip(zip(punti, punti[1:]), tratti):
        dx, dy = b[0] - a[0], b[1] - a[1]
        t = np.clip(((x - a[0]) * dx + (y - a[1]) * dy) / max(l * l, 1e-12), 0, 1)
        d = np.hypot(x - a[0] - t * dx, y - a[1] - t * dy).astype(np.float32)
        lungo = np.where(d < migliore, (fatto + t * l) / sum(tratti), lungo)
        migliore = np.minimum(migliore, d)
        fatto += l
    return migliore, lungo
