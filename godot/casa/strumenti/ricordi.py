"""Riprende dagli originali (app-sorgenti/nonna-ninetta-3d/sorgenti/interni-arredi.glb) gli oggetti che la riduzione
aveva rovinato: i cinque ricordi di viaggio, il ripieno della zuppa di pesce, il vaso e il ramo d'olivo. Ne fa
modelli/interni-ricordi.glb e interni-ricordi-leggera.glb (telefoni deboli), ciascuno con un atlante solo
(modelli/tex/interni-ricordi*.webp) e un materiale solo. Le tessiture originali sono in centinaia di pezzetti: per
togliere triangoli si semplifica qui e si ricuoce faccia per faccia (la piazza in tutte e due, il resto in leggera).
Uso, da godot/: python3 casa/strumenti/ricordi.py     (servono numpy e pillow; poi si reimporta)"""
import hashlib
import heapq
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

QUI = Path(__file__).resolve().parents[2]
SORGENTE = QUI.parent / "app-sorgenti/nonna-ninetta-3d/sorgenti/interni-arredi.glb"
MODELLI = QUI / "modelli"
ATLANTE = (1024, 768)
# nome -> casella nell'atlante (x, y, lato)
CASELLE = {
    "ricordo_piazza-vizinada": (0, 0, 512),
    "ricordo_basco-frutti-bosco": (512, 0, 256),
    "ricordo_cittadella-deserto": (768, 0, 256),
    "ricordo_costa-sarda": (512, 256, 256),
    "ricordo_mappa-illinois": (768, 256, 256),
    "piatto_zuppa-di-pesce": (0, 512, 256),
    "vaso_fiori": (256, 512, 256),
    "ramo_ulivo": (512, 512, 256),
}
# nome -> triangoli dopo la semplificazione (chi non c'è resta intero)
FACCE_PIENA = {"ricordo_piazza-vizinada": 4400}
FACCE_LEGGERA = {"ricordo_piazza-vizinada": 1600, "piatto_zuppa-di-pesce": 1400, "ramo_ulivo": 1400, "vaso_fiori": 1000,
                 "ricordo_basco-frutti-bosco": 600, "ricordo_cittadella-deserto": 800, "ricordo_costa-sarda": 800,
                 "ricordo_mappa-illinois": 500}
BORDO = 4  # punti di margine dentro ogni casella, perché le miniature non peschino dalla vicina

TIPI = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def leggi_glb(percorso):
    b = percorso.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[20 + n + 8:]


def accessore(j, dati, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    tipo = np.dtype(TIPI[a["componentType"]])
    nc = NC[a["type"]]
    da = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    misura = nc * tipo.itemsize
    passo = v.get("byteStride") or misura
    righe = b"".join(dati[da + k * passo: da + k * passo + misura] for k in range(a["count"]))
    return np.frombuffer(righe, dtype=tipo).reshape(-1, nc)


def quaternione(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def originali():
    """nome -> (punti nel mondo della casa, normali, uv, indici, immagine)"""
    j, dati = leggi_glb(SORGENTE)
    nodi = j["nodes"]
    # il posto di ogni cosa è quello del modello in uso: nel sorgente le tavole stanno 19 cm più in alto
    posti = {n["name"]: n for n in leggi_glb(MODELLI / "interni.glb")[0]["nodes"] if n.get("name") in CASELLE}
    padre = {c: i for i, n in enumerate(nodi) for c in n.get("children", [])}

    def nel_mondo(i):
        m = np.eye(4)
        while i is not None:
            n = nodi[i] if i in padre else posti.get(nodi[i].get("name"), nodi[i])
            t = np.eye(4)
            t[:3, :3] = quaternione(n.get("rotation", [0, 0, 0, 1])) @ np.diag(n.get("scale", [1, 1, 1]))
            t[:3, 3] = n.get("translation", [0, 0, 0])
            m = t @ m
            i = padre.get(i)
        return m

    esito = {}
    for i, n in enumerate(nodi):
        nome = n.get("name", "").removesuffix("_rifatto")
        if nome not in CASELLE or not n.get("name", "").endswith("_rifatto"):
            continue
        figlio = n["children"][0]
        prim = j["meshes"][nodi[figlio]["mesh"]]["primitives"][0]
        at = prim["attributes"]
        m = nel_mondo(figlio)
        pos = accessore(j, dati, at["POSITION"]).astype(np.float64) @ m[:3, :3].T + m[:3, 3]
        nor = accessore(j, dati, at["NORMAL"]).astype(np.float64) @ np.linalg.inv(m[:3, :3])
        nor /= np.linalg.norm(nor, axis=1, keepdims=True) + 1e-12
        uv = accessore(j, dati, at["TEXCOORD_0"]).astype(np.float64)
        ind = accessore(j, dati, prim["indices"]).astype(np.int64).reshape(-1, 3)
        tx = j["materials"][prim["material"]]["pbrMetallicRoughness"]["baseColorTexture"]
        tr = tx.get("extensions", {}).get("KHR_texture_transform")
        if tr:
            uv = uv * tr.get("scale", [1, 1]) + tr.get("offset", [0, 0])
        t = j["textures"][tx["index"]]
        sorgente = t.get("source", t.get("extensions", {}).get("EXT_texture_webp", {}).get("source"))
        v = j["bufferViews"][j["images"][sorgente]["bufferView"]]
        da = v.get("byteOffset", 0)
        img = Image.open(io.BytesIO(dati[da:da + v["byteLength"]])).convert("RGB")
        esito[nome] = (pos, nor, uv, ind, img)
    mancano = set(CASELLE) - set(esito)
    if mancano:
        sys.exit("mancano negli originali: %s" % ", ".join(sorted(mancano)))
    return esito


# --- semplificazione (errore quadratico, lati uniti uno alla volta) -------------------------------

def semplifica(pos, ind, obiettivo):
    chiavi = np.round(pos * 20000).astype(np.int64)
    _, primo, dove = np.unique(chiavi, axis=0, return_index=True, return_inverse=True)
    v = pos[primo].copy()
    f = dove.ravel()[ind]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    facce = [list(t) for t in f]
    di = [set() for _ in range(len(v))]
    for k, t in enumerate(facce):
        for x in t:
            di[x].add(k)
    Q = np.zeros((len(v), 4, 4))
    lati = {}
    for k, (a, b, c) in enumerate(facce):
        n = np.cross(v[b] - v[a], v[c] - v[a])
        area = np.linalg.norm(n)
        if area < 1e-14:
            continue
        n /= area
        piano = np.append(n, -n @ v[a])
        for x in (a, b, c):
            Q[x] += np.outer(piano, piano) * area
        for p, q in ((a, b), (b, c), (c, a)):
            lati.setdefault((min(p, q), max(p, q)), []).append(n)
    # i bordi aperti si tengono al loro posto
    for (p, q), nn in lati.items():
        if len(nn) == 1:
            m = np.cross(v[q] - v[p], nn[0])
            lungo = np.linalg.norm(m)
            if lungo > 1e-12:
                m /= lungo
                piano = np.append(m, -m @ v[p])
                for x in (p, q):
                    Q[x] += np.outer(piano, piano) * lungo * lungo * 4.0

    def costo(a, b):
        q = Q[a] + Q[b]
        scelte = [v[a], v[b], (v[a] + v[b]) / 2]
        try:
            x = np.linalg.solve(q[:3, :3], -q[:3, 3])
            if np.linalg.norm(x - scelte[2]) < np.linalg.norm(v[a] - v[b]):
                scelte.append(x)
        except np.linalg.LinAlgError:
            pass
        h = np.array([np.append(s, 1.0) for s in scelte])
        e = np.einsum("ij,jk,ik->i", h, q, h)
        k = int(np.argmin(e))
        return float(e[k]) + 1e-9 * float(np.sum((v[a] - v[b]) ** 2)), scelte[k]

    versione = [0] * len(v)
    coda = []
    for a, b in lati:
        c, x = costo(a, b)
        coda.append((c, int(a), int(b), 0, 0, tuple(x)))
    heapq.heapify(coda)
    vive = sum(1 for t in facce if t)
    while vive > obiettivo and coda:
        _, a, b, va, vb, x = heapq.heappop(coda)
        if versione[a] != va or versione[b] != vb:
            continue
        x = np.array(x)
        # nessuna faccia si deve rivoltare
        gira = False
        for k in di[a] ^ di[b]:
            t = facce[k]
            prima = [v[i] for i in t]
            dopo = [x if i in (a, b) else v[i] for i in t]
            n0 = np.cross(prima[1] - prima[0], prima[2] - prima[0])
            n1 = np.cross(dopo[1] - dopo[0], dopo[2] - dopo[0])
            l0, l1 = np.linalg.norm(n0), np.linalg.norm(n1)
            if l0 > 1e-12 and (l1 < 1e-12 or n0 @ n1 < 0.1 * l0 * l1):
                gira = True
                break
        if gira:
            continue
        v[a] = x
        Q[a] += Q[b]
        for k in di[a] & di[b]:
            for i in facce[k]:
                if i not in (a, b):
                    di[i].discard(k)
            facce[k] = []
            vive -= 1
        di[a] -= di[b]
        for k in di[b]:
            if facce[k]:
                facce[k] = [a if i == b else i for i in facce[k]]
                di[a].add(k)
        di[a] = {k for k in di[a] if facce[k]}
        di[b] = set()
        versione[a] += 1
        versione[b] += 1
        for n in {i for k in di[a] for i in facce[k]} - {a}:
            c, y = costo(a, n)
            heapq.heappush(coda, (c, a, n, versione[a], versione[n], tuple(y)))
    return v, np.array([t for t in facce if t])


# --- ricottura: ogni faccia nuova ha il suo triangolino di tessitura, col colore preso dall'originale -------

def campiona(pos, uv, ind, img, quanti=700000):
    a, b, c = pos[ind[:, 0]], pos[ind[:, 1]], pos[ind[:, 2]]
    n = np.cross(b - a, c - a)
    area = np.linalg.norm(n, axis=1) / 2
    n /= (area[:, None] * 2) + 1e-14
    caso = np.random.default_rng(7)
    conta = np.maximum(3, np.round(area / area.sum() * quanti).astype(int))
    f = np.repeat(np.arange(len(ind)), conta)
    r1, r2 = np.sqrt(caso.random(len(f))), caso.random(len(f))
    w = np.stack([1 - r1, r1 * (1 - r2), r1 * r2], 1)
    p = (pos[ind[f]] * w[:, :, None]).sum(1)
    t = (uv[ind[f]] * w[:, :, None]).sum(1)
    im = np.asarray(img)
    x = np.clip((t[:, 0] % 1.0) * img.width, 0, img.width - 1).astype(int)
    y = np.clip((t[:, 1] % 1.0) * img.height, 0, img.height - 1).astype(int)
    return p, n[f], im[y, x].astype(np.float32)


def piu_vicini(domande, verso, punti, normali, colori, passo):
    """per ogni domanda il colore del campione più vicino che guarda più o meno dalla stessa parte"""
    base = punti.min(0) - passo
    cella = np.floor((punti - base) / passo).astype(np.int64)
    lato = cella.max(0) + 3
    codice = (cella[:, 0] * lato[1] + cella[:, 1]) * lato[2] + cella[:, 2]
    ordine = np.argsort(codice, kind="stable")
    codice = codice[ordine]
    esito = np.zeros((len(domande), 3), np.float32)
    fatto = np.zeros(len(domande), bool)
    for giro in (1, 2, 4, 8):
        resta = np.where(~fatto)[0]
        if not len(resta):
            break
        q = np.clip(np.floor((domande[resta] - base) / passo).astype(np.int64), 0, lato - 1)
        unici, dove = np.unique(q, axis=0, return_inverse=True)
        dove = dove.ravel()
        spost = np.arange(-giro, giro + 1)
        for k, c in enumerate(unici):
            qui = resta[dove == k]
            vicine = np.stack(np.meshgrid(c[0] + spost, c[1] + spost, indexing="ij"), -1).reshape(-1, 2)
            inizio = (vicine[:, 0] * lato[1] + vicine[:, 1]) * lato[2]
            a = np.searchsorted(codice, inizio + c[2] - giro, "left")
            b = np.searchsorted(codice, inizio + c[2] + giro, "right")
            pezzi = [ordine[i:j] for i, j in zip(a, b) if j > i]
            if not pezzi:
                continue
            cand = np.concatenate(pezzi)
            if len(cand) > 1500:
                cand = cand[:: len(cand) // 1500 + 1]
            d = ((domande[qui][:, None, :] - punti[cand][None]) ** 2).sum(2)
            # chi guarda dall'altra parte conta come più lontano
            d += (verso[qui] @ normali[cand].T < 0.15) * (passo * passo * 3)
            esito[qui] = colori[cand[d.argmin(1)]]
            fatto[qui] = True
    return esito


def ricuoci(pos, uv, ind, img, lato, facce):
    v, f = semplifica(pos, ind, facce)
    # il lato lungo di ogni faccia va sulla diagonale della casellina
    p = v[f]
    lunghi = np.stack([np.linalg.norm(p[:, (i + 1) % 3] - p[:, (i + 2) % 3], axis=1) for i in range(3)], 1)
    gira = lunghi.argmax(1)
    f = np.stack([f[np.arange(len(f)), (gira + i) % 3] for i in range(3)], 1)
    p = v[f]
    fn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-14
    quadri = (len(f) + 1) // 2
    griglia = int(np.ceil(np.sqrt(quadri)))
    s = lato // griglia
    punti, normali, colori = campiona(pos, uv, ind, img)
    # i texel di un quadretto: sotto la diagonale la prima faccia, sopra la seconda
    jj, ii = np.meshgrid(np.arange(s) + 0.5, np.arange(s) + 0.5, indexing="ij")
    prima = (ii + jj) <= s
    m = 1.0
    lungo = s - 3 * m
    angoli_a = np.array([[m, m], [m + lungo, m], [m, m + lungo]])
    angoli_b = s - angoli_a
    domande, verso, dove = [], [], []
    nuove_uv = np.zeros((len(f), 3, 2))
    for k in range(len(f)):
        q, meta = divmod(k, 2)
        ox, oy = (q % griglia) * s, (q // griglia) * s
        angoli = angoli_a if meta == 0 else angoli_b
        nuove_uv[k] = angoli + (ox, oy)
        sel = prima if meta == 0 else ~prima
        x, y = ii[sel], jj[sel]
        if meta == 0:
            a1, a2 = (x - m) / lungo, (y - m) / lungo
        else:
            a1, a2 = (s - m - x) / lungo, (s - m - y) / lungo
        a1, a2 = np.clip(a1, 0, 1), np.clip(a2, 0, 1)
        somma = np.maximum(a1 + a2, 1.0)
        a1, a2 = a1 / somma, a2 / somma
        punto = p[k, 0] + a1[:, None] * (p[k, 1] - p[k, 0]) + a2[:, None] * (p[k, 2] - p[k, 0])
        domande.append(punto)
        verso.append(np.broadcast_to(fn[k], punto.shape))
        dove.append(np.stack([x.astype(int) + ox, y.astype(int) + oy], 1))
    domande, verso, dove = np.concatenate(domande), np.concatenate(verso), np.concatenate(dove)
    passo = (pos.max(0) - pos.min(0)).max() / 90
    tinte = piu_vicini(domande, verso, punti, normali, colori, passo)
    tela = np.full((lato, lato, 3), colori.mean(0), np.float32)
    tela[dove[:, 1], dove[:, 0]] = tinte
    # normali lisce dove le facce quasi continuano, nette agli spigoli dei tetti e dei muri
    peso = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    somme = {}
    for k in range(len(f)):
        for i in range(3):
            somme.setdefault(int(f[k, i]), []).append(k)
    nor = np.zeros((len(f), 3, 3))
    for k in range(len(f)):
        for i in range(3):
            attorno = [h for h in somme[int(f[k, i])] if fn[h] @ fn[k] > 0.55]
            n = peso[attorno].sum(0) if attorno else fn[k]
            nor[k, i] = n / (np.linalg.norm(n) + 1e-14)
    return (p.reshape(-1, 3), nor.reshape(-1, 3), nuove_uv.reshape(-1, 2) / lato,
            np.arange(len(f) * 3).reshape(-1, 3), Image.fromarray(np.clip(tela, 0, 255).astype(np.uint8)))


# --- ritocchi di colore --------------------------------------------------------------------------

def ritocca(nome, img):
    a = np.asarray(img).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    chiaro = a.max(-1)
    if nome == "vaso_fiori":
        # il bianco da plastica diventa smalto avorio, un po' più caldo verso il piede
        neutro = np.clip((chiaro - 150) / 60, 0, 1) * np.clip(1 - (chiaro - a.min(-1)) / 70, 0, 1)
        avorio = np.stack([r * 0.86, g * 0.77, b * 0.6], -1)
        a = a + (avorio - a) * neutro[..., None]
    elif nome == "ramo_ulivo":
        # le foglie slavate tornano verde oliva; le olive (scure) restano
        foglia = np.clip((g - b - 8) / 25, 0, 1) * np.clip((g - r + 14) / 20, 0, 1) * np.clip((chiaro - 90) / 60, 0, 1)
        verde = np.stack([r * 0.46, g * 0.6, b * 0.4], -1)
        a = a + (verde - a) * foglia[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def ripieno_zuppa(pos, ind):
    """della zuppa si tiene il ripieno: il tegame (bucato e macchiato) lo rifà casa/dettagli_sala.gd"""
    centro = (pos.max(0) + pos.min(0)) / 2
    mezzo = (pos.max(0) - pos.min(0)) / 2
    # il tegame ha i manici lungo x: il cerchio del ripieno è largo quanto è fondo il piatto
    raggio = mezzo[2] * 0.84
    c = pos[ind].mean(1) - centro
    # il brodo sta in basso (fra -0,8 e -0,4 della mezza altezza): va tenuto insieme a cozze e pesce
    dentro = (np.hypot(c[:, 0], c[:, 2]) < raggio) & (c[:, 1] > -mezzo[1] * 0.85)
    return ind[dentro]


# --- scrittura -----------------------------------------------------------------------------------

def scrivi_glb(percorso, oggetti):
    pezzi = []
    viste, accessori, maglie, nodi = [], [], [], []
    lungo = 0

    def blocco(arr, tipo, comp, bersaglio, estremi=False):
        nonlocal lungo
        dati = arr.tobytes()
        viste.append({"buffer": 0, "byteOffset": lungo, "byteLength": len(dati), "target": bersaglio})
        a = {"bufferView": len(viste) - 1, "componentType": comp, "count": len(arr), "type": tipo}
        if estremi:
            a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
        accessori.append(a)
        imbottiti = dati + b"\0" * (-len(dati) % 4)
        pezzi.append(imbottiti)
        lungo += len(imbottiti)
        return len(accessori) - 1

    for nome, (pos, nor, uv, ind) in oggetti.items():
        usati, dove = np.unique(ind, return_inverse=True)
        pos, nor, uv = pos[usati], nor[usati], uv[usati]
        dove = dove.ravel()
        indici = dove.astype(np.uint16 if len(usati) < 65535 else np.uint32)
        prim = {"attributes": {
            "POSITION": blocco(pos.astype(np.float32), "VEC3", 5126, 34962, True),
            "NORMAL": blocco(nor.astype(np.float32), "VEC3", 5126, 34962),
            "TEXCOORD_0": blocco(uv.astype(np.float32), "VEC2", 5126, 34962)},
            "indices": blocco(indici, "SCALAR", 5123 if indici.dtype == np.uint16 else 5125, 34963), "material": 0}
        maglie.append({"name": nome, "primitives": [prim]})
        nodi.append({"name": nome, "mesh": len(maglie) - 1})
    j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodi)))}], "nodes": nodi,
         "meshes": maglie, "materials": [{"name": "ricordi_cotto", "doubleSided": True,
                                          "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.75}}],
         "accessors": accessori, "bufferViews": viste, "buffers": [{"byteLength": lungo}]}
    testa = json.dumps(j, separators=(",", ":")).encode()
    testa += b" " * (-len(testa) % 4)
    corpo = b"".join(pezzi)
    percorso.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(testa) + len(corpo))
                         + struct.pack("<I4s", len(testa), b"JSON") + testa
                         + struct.pack("<I4s", len(corpo), b"BIN\0") + corpo)


def fai(nome_file, presi, facce):
    """scrive modelli/<nome_file>.glb con la sua scheda e il suo atlante"""
    atlante = Image.new("RGB", ATLANTE, (128, 110, 90))
    oggetti = {}
    for nome, (pos, nor, uv, ind, img) in presi.items():
        x, y, lato = CASELLE[nome]
        dentro = lato - 2 * BORDO
        if nome == "piatto_zuppa-di-pesce":
            ind = ripieno_zuppa(pos, ind)
        if nome in facce:
            pos, nor, uv, ind, img = ricuoci(pos, uv, ind, img, dentro, facce[nome])
        img = ritocca(nome, img).resize((dentro, dentro), Image.LANCZOS)
        a = np.pad(np.asarray(img), ((BORDO, BORDO), (BORDO, BORDO), (0, 0)), mode="edge")
        atlante.paste(Image.fromarray(a), (x, y))
        uv = (np.array([x + BORDO, y + BORDO]) + np.clip(uv, 0, 1) * dentro) / np.array(ATLANTE)
        oggetti[nome] = (pos, nor, uv, ind)
        print("%-28s %5d triangoli" % (nome, len(ind)))
    buf = io.BytesIO()
    atlante.save(buf, "WEBP", quality=90, method=6)
    nome_tex = "%s-%s.webp" % (nome_file, hashlib.sha1(buf.getvalue()).hexdigest()[:8])
    for vecchio in MODELLI.glob("tex/%s-????????.webp*" % nome_file):
        if not vecchio.name.startswith(nome_tex):
            vecchio.unlink()
    (MODELLI / "tex" / nome_tex).write_bytes(buf.getvalue())
    # nome nuovo, importazione da capo: compressa per la scheda video e con le mipmap, come le altre della casa
    importa = MODELLI / "tex" / (nome_tex + ".import")
    if not importa.exists():
        importa.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
                           'source_file="res://modelli/tex/%s"\n\n[params]\n\ncompress/mode=4\ncompress/lossy_quality=0.85\ncompress/uastc_level=1\n'
                           'compress/rdo_quality_loss=2.0\nmipmaps/generate=true\ndetect_3d/compress_to=0\n' % nome_tex)
    scrivi_glb(MODELLI / (nome_file + ".glb"), oggetti)
    materiale = {"colore": nome_tex, "normali": None, "orm": None, "emissione": None, "occlusione": None,
                 "base": [1, 1, 1, 1], "emette": [0, 0, 0], "ruvido": 0.75, "metallo": 0, "alfa": "OPAQUE",
                 "taglio": 0.5, "due": True, "normale": 1, "ripeti": False, "trasmissione": 0, "speculare": 0.6}
    (MODELLI / (nome_file + ".json")).write_text(json.dumps(
        {"materiali": {"ricordi_cotto": materiale}, "istanze": {}, "extra": {}}, separators=(",", ":")))
    print(nome_file, sum(len(o[3]) for o in oggetti.values()), "triangoli, atlante", len(buf.getvalue()) // 1024, "KB")


def main():
    presi = originali()
    fai("interni-ricordi", presi, FACCE_PIENA)
    fai("interni-ricordi-leggera", presi, FACCE_LEGGERA)


if __name__ == "__main__":
    main()
