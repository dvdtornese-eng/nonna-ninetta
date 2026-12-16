"""Ammorbidisce i pesi della pelle intorno al collo della nonna, dentro nonna-ninetta.glb.

Il rig automatico di Meshy passa dal busto al collo e dal collo alla testa in due o tre centimetri, e sulla nuca il
peso della testa scende fin quasi all'attaccatura delle spalle: quando il capo si china (il pozzo, l'orto) la pelle di
quella fascia stretta si stira, la tessitura si sbava sul colletto e il collo pare staccato dal corpo.

Qui i vertici del collo (un cilindro intorno all'asse fra l'osso Neck e l'osso Head, stretto quanto il collo) si
ripesano in funzione dell'altezza lungo l'asse, come in un rig fatto a mano: il collo porta la pelle del collo, la testa
comincia a pesare solo a metà collo e prende tutto all'attaccatura del cranio. Alla base del collo e verso il colletto
il peso nuovo sfuma in quello di prima (spalle e petto), così non nasce nessuno scalino. Si lavora sul file in posto
(stessi byte, stessi accessor): fai.py, dopo, lo legge così com'è. Lo script si segna negli extras e una seconda
volta non fa niente.

    python animazioni/pesi_collo.py apps/nonna-ninetta/assets/models/nonna-ninetta.glb
"""
import json, struct, sys
import numpy as np

SEGNO = "pesi_collo"                     # negli extras di asset: già fatto
RAGGIO, BORDO = 0.072, 0.018           # metri dall'asse: il collo pieno fino a RAGGIO, poi sfuma (il colletto resta com'è)
BASE = (-0.012, 0.03)                  # lungo l'asse, dall'osso Neck: dove il peso nuovo comincia e dove è pieno
TESTA = (0.045, 0.105)                 # dove la testa comincia a pesare e dove pesa tutto (l'osso Head è a 0,071)
CIMA = (0.10, 0.12)                    # sopra, il peso nuovo sfuma di nuovo (mascella e nuca restano della testa)


def leggi(percorso):
    d = open(percorso, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    lb = struct.unpack("<I", d[20 + n:24 + n])[0]
    B = bytearray(d[28 + n:28 + n + lb])
    return j, B


def vista(j, B, i, dtype, nc):
    a = j["accessors"][i]; bv = j["bufferViews"][a["bufferView"]]
    o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    sz = np.dtype(dtype).itemsize; st = bv.get("byteStride") or sz * nc
    assert st == sz * nc, "accessor interlacciato: non previsto"
    return np.frombuffer(B, dtype=dtype, count=a["count"] * nc, offset=o).reshape(-1, nc), o


def main(percorso):
    j, B = leggi(percorso)
    ex = j["asset"].setdefault("extras", {})
    if ex.get(SEGNO):
        print("pesi del collo già rifatti: niente da fare"); return
    pr = j["meshes"][0]["primitives"][0]; at = pr["attributes"]
    assert j["accessors"][at["WEIGHTS_0"]]["componentType"] == 5126 and j["accessors"][at["JOINTS_0"]]["componentType"] == 5121
    P, _ = vista(j, B, at["POSITION"], "<f4", 3)
    J, oj = vista(j, B, at["JOINTS_0"], "u1", 4)
    W, ow = vista(j, B, at["WEIGHTS_0"], "<f4", 4)
    sk = j["skins"][0]; nomi = [j["nodes"][k]["name"] for k in sk["joints"]]
    ibm, _ = vista(j, B, sk["inverseBindMatrices"], "<f4", 16)
    dove = lambda nome: np.linalg.inv(ibm[nomi.index("mixamorig:" + nome)].reshape(4, 4).T)[:3, 3]
    collo, testa = dove("Neck"), dove("Head")

    # pesi densi: una riga per vertice, una colonna per osso
    D = np.zeros((len(P), len(nomi)))
    np.add.at(D, (np.repeat(np.arange(len(P)), 4), J.ravel()), W.ravel())

    # dove sta ogni vertice rispetto al collo: quanto su lungo l'asse (s) e quanto lontano dall'asse (rad)
    asse = testa - collo; asse /= np.linalg.norm(asse)
    rel = P - collo; s = rel @ asse; rad = np.linalg.norm(rel - np.outer(s, asse), axis=1)
    sm = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1))
    forza = (sm((s - BASE[0]) / (BASE[1] - BASE[0])) * (1 - sm((s - CIMA[0]) / (CIMA[1] - CIMA[0])))
             * (1 - sm((rad - RAGGIO) / BORDO)))
    h = sm((s - TESTA[0]) / (TESTA[1] - TESTA[0]))
    voluto = np.zeros_like(D)
    voluto[:, nomi.index("mixamorig:Neck")] = 1 - h; voluto[:, nomi.index("mixamorig:Head")] = h
    D += forza[:, None] * (voluto - D)

    # di nuovo quattro ossa per vertice, pesi che sommano a uno, e si riscrive in posto
    cambiati = np.where(forza > 1e-4)[0]
    for v in cambiati:
        k = np.argsort(-D[v])[:4]; w = D[v, k]; w = np.where(w > 1e-3, w, 0.0); w /= w.sum()
        J[v] = k.astype(np.uint8); W[v] = w.astype(np.float32)
    B[oj:oj + J.nbytes] = J.tobytes(); B[ow:ow + W.nbytes] = W.tobytes()
    ex[SEGNO] = {"raggio": RAGGIO, "base": BASE, "testa": TESTA}
    scrivi(percorso, j, B)
    print(f"pesi del collo rifatti su {len(cambiati)} vertici (di {len(P)})")


def scrivi(percorso, j, B):
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4); B = bytes(B) + b"\0" * (-len(B) % 4)
    tot = 12 + 8 + len(js) + 8 + len(B)
    with open(percorso, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, tot))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(B), 0x004E4942)); f.write(B)


if __name__ == "__main__":
    main(sys.argv[1])
