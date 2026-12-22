#!/usr/bin/env python3
"""Modella asino e gatto (quelli del gioco di prima erano rotto il primo, un pallone con gli occhi il secondo):
superfici implicite (SDF) → maglia a «surface nets» → pesi delle ossa per vicinanza → colori nei vertici → GLB.
Le ossa hanno solo la posizione (nessuna rotazione di riposo): l'animazione la fa animali/quadrupede.gd.
Uso: python3 -I godot/animali/strumenti/modella.py godot/animali/modelli"""
import json, struct, sys
import numpy as np

# ------------------------------------------------------------ primitive
def capsula(a, b, r1, r2, schiaccia=(1, 1, 1)):
    a, b, s = np.array(a, float), np.array(b, float), np.array(schiaccia, float)
    def f(p):
        pa, ba = (p - a) / s, (b - a) / s
        h = np.clip(pa @ ba / max(ba @ ba, 1e-9), 0, 1)
        return (np.linalg.norm(pa - np.outer(h, ba), axis=1) - (r1 + (r2 - r1) * h)) * s.min()
    return f, np.minimum(a, b) - max(r1, r2) * s.max(), np.maximum(a, b) + max(r1, r2) * s.max()

def ellissoide(c, r):
    c, r = np.array(c, float), np.array(r, float)
    def f(p):
        k0 = np.linalg.norm((p - c) / r, axis=1)
        k1 = np.linalg.norm((p - c) / (r * r), axis=1)
        return k0 * (k0 - 1) / np.maximum(k1, 1e-9)
    return f, c - r, c + r

def unisci(d, e, k):
    h = np.clip(0.5 + 0.5 * (e - d) / k, 0, 1)
    return e * (1 - h) + d * h - k * h * (1 - h)

# ------------------------------------------------------------ surface nets
def maglia(prim, passo, k):
    lo = np.min([p[1] for p in prim], axis=0) - passo * 2
    hi = np.max([p[2] for p in prim], axis=0) + passo * 2
    n = np.ceil((hi - lo) / passo).astype(int) + 1
    g = np.stack(np.meshgrid(*[lo[i] + passo * np.arange(n[i]) for i in range(3)], indexing="ij"), -1)
    pts = g.reshape(-1, 3)
    def campo(p):
        d = prim[0][0](p)
        for q in prim[1:]:
            d = unisci(d, q[0](p), k)
        return d
    v = campo(pts).reshape(n)
    dentro = v < 0
    # un vertice per cella attraversata: media dei punti dove la superficie taglia gli spigoli
    somma = np.zeros(tuple(n - 1) + (3,)); quanti = np.zeros(tuple(n - 1))
    for asse in range(3):
        a = [slice(None)] * 3; b = [slice(None)] * 3
        a[asse] = slice(0, -1); b[asse] = slice(1, None)
        taglio = dentro[tuple(a)] != dentro[tuple(b)]
        idx = np.argwhere(taglio)
        va = v[tuple(a)][taglio]; vb = v[tuple(b)][taglio]
        t = va / (va - vb)
        p = lo + passo * idx.astype(float); p[:, asse] += passo * t
        o1, o2 = [x for x in range(3) if x != asse]
        for d1 in (0, -1):
            for d2 in (0, -1):
                c = idx.copy(); c[:, o1] += d1; c[:, o2] += d2
                ok = np.all((c >= 0) & (c < n - 1), axis=1)
                np.add.at(somma, tuple(c[ok].T), p[ok]); np.add.at(quanti, tuple(c[ok].T), 1)
    attive = quanti > 0
    num = -np.ones(attive.shape, int); num[attive] = np.arange(attive.sum())
    V = somma[attive] / quanti[attive][:, None]
    T = []
    for asse in range(3):
        a = [slice(None)] * 3; b = [slice(None)] * 3
        a[asse] = slice(0, -1); b[asse] = slice(1, None)
        taglio = dentro[tuple(a)] != dentro[tuple(b)]
        o1, o2 = (asse + 1) % 3, (asse + 2) % 3
        for i in np.argwhere(taglio):
            if i[o1] == 0 or i[o2] == 0 or i[o1] >= n[o1] - 1 or i[o2] >= n[o2] - 1:
                continue
            q = []
            for d1, d2 in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
                c = i.copy(); c[o1] += d1; c[o2] += d2
                q.append(num[tuple(c)])
            if not dentro[tuple(i)]:
                q = q[::-1]
            T += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
    T = np.array(T)
    # un passo di lisciatura, poi le normali dal gradiente del campo (più lisce di quelle delle facce)
    adi = np.zeros_like(V); c = np.zeros(len(V))
    for j in range(3):
        for o in (1, 2):
            np.add.at(adi, T[:, j], V[T[:, (j + o) % 3]]); np.add.at(c, T[:, j], 1)
    V = 0.5 * V + 0.5 * adi / c[:, None]
    e = passo * 0.3
    N = np.stack([campo(V + np.eye(3)[i] * e) - campo(V - np.eye(3)[i] * e) for i in range(3)], 1)
    V -= (N / np.linalg.norm(N, axis=1, keepdims=True)) * campo(V)[:, None]
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    return V, N, T

def rumore(p, f, seme=1):
    r = np.random.RandomState(seme).rand(32, 32, 32)
    q = p * f; i = np.floor(q).astype(int); t = q - i; t = t * t * (3 - 2 * t)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (t[:, 0] if dx else 1 - t[:, 0]) * (t[:, 1] if dy else 1 - t[:, 1]) * (t[:, 2] if dz else 1 - t[:, 2])
                out = out + w * r[(i[:, 0] + dx) % 32, (i[:, 1] + dy) % 32, (i[:, 2] + dz) % 32]
    return out

# ------------------------------------------------------------ animale
class Animale:
    def __init__(s):
        s.ossa = []  # (nome, padre, posizione)
        s.parti = []  # (gruppo, [(prim, osso)], passo, k, materiale)
        s.grana = 1.0  # più grande = maglia più rada (tetto dei triangoli di ARCHITETTURA)
    def osso(s, nome, padre, pos):
        s.ossa.append((nome, padre, np.array(pos, float)))
    def indice(s, nome):
        return [o[0] for o in s.ossa].index(nome)
    def pezzo(s, gruppo, prim, passo, k=0.04, materiale="pelo"):
        s.parti.append((gruppo, prim, passo, k, materiale))
    def costruisci(s, colora, sigma):
        fuori = {}
        for gruppo, prim, passo, k, mat in s.parti:
            V, N, T = maglia([p[0] for p in prim], passo * s.grana, k)
            D = np.stack([p[0][0](V) for p in prim], 1)
            W = np.exp(-(D - D.min(1, keepdims=True)) / sigma)
            per_osso = np.zeros((len(V), len(s.ossa)))
            for c, p in enumerate(prim):
                i = s.indice(p[1])
                per_osso[:, i] = np.maximum(per_osso[:, i], W[:, c])
            J = np.argsort(-per_osso, axis=1)[:, :4]
            P = np.take_along_axis(per_osso, J, 1); P /= P.sum(1, keepdims=True)
            C = colora(gruppo, V, N)
            g = fuori.setdefault(mat, [[], [], [], [], [], [], 0])
            for i, x in enumerate((V, N, C, J, P)):
                g[i].append(x)
            g[5].append(T + g[6]); g[6] += len(V)
        return {m: [np.concatenate(x) for x in g[:6]] for m, g in fuori.items()}

def scrivi_glb(a, mesh, file, nome):
    bin_ = bytearray(); viste = []; acc = []
    def aggiungi(x, tipo, comp, bersaglio=None, minmax=False):
        b = x.tobytes()
        while len(bin_) % 4: bin_.append(0)
        v = {"buffer": 0, "byteOffset": len(bin_), "byteLength": len(b)}
        if bersaglio: v["target"] = bersaglio
        bin_.extend(b); viste.append(v)
        d = {"bufferView": len(viste) - 1, "componentType": comp, "count": len(x), "type": tipo}
        if minmax:
            d["min"] = x.min(0).tolist(); d["max"] = x.max(0).tolist()
        acc.append(d); return len(acc) - 1
    prim = []; mats = []
    for m, (V, N, C, J, P, T) in mesh.items():
        col = np.concatenate([C, np.ones((len(C), 1))], 1).astype(np.float32)
        prim.append({"attributes": {
            "POSITION": aggiungi(V.astype(np.float32), "VEC3", 5126, 34962, True),
            "NORMAL": aggiungi(N.astype(np.float32), "VEC3", 5126, 34962),
            "COLOR_0": aggiungi(col, "VEC4", 5126, 34962),
            "JOINTS_0": aggiungi(J.astype(np.uint8), "VEC4", 5121, 34962),
            "WEIGHTS_0": aggiungi(P.astype(np.float32), "VEC4", 5126, 34962)},
            "indices": aggiungi(T.astype(np.uint16 if len(V) < 65535 else np.uint32).reshape(-1), "SCALAR", 5123 if len(V) < 65535 else 5125, 34963),
            "material": len(mats)})
        mats.append({"name": m, "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": 0.9}})
    n = len(a.ossa)
    nodi = []
    for i, (on, padre, pos) in enumerate(a.ossa):
        pp = a.ossa[a.indice(padre)][2] if padre else np.zeros(3)
        d = {"name": on, "translation": (pos - pp).tolist()}
        figli = [j for j, o in enumerate(a.ossa) if o[1] == on]
        if figli: d["children"] = figli
        nodi.append(d)
    ibm = np.stack([np.array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -p[0], -p[1], -p[2], 1], np.float32) for _, _, p in a.ossa])
    i_ibm = aggiungi(ibm, "MAT4", 5126)
    nodi.append({"name": nome + "_corpo", "mesh": 0, "skin": 0})
    nodi.append({"name": nome, "children": [i for i, o in enumerate(a.ossa) if not o[1]] + [n]})
    j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [n + 1]}], "nodes": nodi,
         "meshes": [{"name": nome, "primitives": prim}], "materials": mats,
         "skins": [{"joints": list(range(n)), "inverseBindMatrices": i_ibm}],
         "buffers": [{"byteLength": len(bin_)}], "bufferViews": viste, "accessors": acc}
    js = json.dumps(j).encode()
    js += b" " * (-len(js) % 4)
    while len(bin_) % 4: bin_.append(0)
    with open(file, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(bin_)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(bin_), 0x004E4942) + bytes(bin_))
    print(nome, sum(len(m[5]) for m in mesh.values()), "triangoli", len(bin_) // 1024, "KB")

def lin(r, g, b):
    # colori in sRGB: il renderer Compatibility legge così il colore dei vertici
    return np.array([r, g, b], float) / 255.0

def sfuma(c, colore, m):
    return c + (colore - c) * np.clip(m, 0, 1)[:, None]

def vicino(V, c, r, bordo=0.02, s=(1, 1, 1)):
    return np.clip((r - np.linalg.norm((V - c) / np.array(s), axis=1)) / bordo + 0.5, 0, 1)

# ------------------------------------------------------------ asino di Martina Franca: morello, muso e ventre chiari
def asino():
    a = Animale()
    a.grana = 1.25
    a.osso("radice", None, (0, 0, 0))
    a.osso("anca", "radice", (0, 1.04, -0.36))
    a.osso("schiena", "anca", (0, 1.02, -0.02))
    a.osso("petto", "schiena", (0, 1.02, 0.30))
    a.osso("collo1", "petto", (0, 1.10, 0.46))
    a.osso("collo2", "collo1", (0, 1.27, 0.60))
    a.osso("testa", "collo2", (0, 1.43, 0.72))
    for l, x in (("L", 1), ("R", -1)):
        a.osso("orecchio_" + l, "testa", (0.065 * x, 1.54, 0.73))
    a.osso("coda1", "anca", (0, 1.16, -0.60))
    a.osso("coda2", "coda1", (0, 0.98, -0.70))
    a.osso("coda3", "coda2", (0, 0.78, -0.72))
    for l, x in (("L", 1), ("R", -1)):
        a.osso("ant_su_" + l, "petto", (0.155 * x, 0.90, 0.36))
        a.osso("ant_giu_" + l, "ant_su_" + l, (0.14 * x, 0.52, 0.37))
        a.osso("ant_pie_" + l, "ant_giu_" + l, (0.14 * x, 0.14, 0.37))
        a.osso("post_su_" + l, "anca", (0.155 * x, 0.99, -0.40))
        a.osso("post_giu_" + l, "post_su_" + l, (0.165 * x, 0.68, -0.29))
        a.osso("post_cannone_" + l, "post_giu_" + l, (0.15 * x, 0.46, -0.51))
        a.osso("post_pie_" + l, "post_cannone_" + l, (0.15 * x, 0.14, -0.46))
    corpo = [
        (ellissoide((0, 0.99, -0.02), (0.245, 0.265, 0.46)), "schiena"),
        (ellissoide((0, 0.95, 0.05), (0.255, 0.25, 0.30)), "schiena"),
        (ellissoide((0, 1.02, 0.34), (0.215, 0.27, 0.22)), "petto"),
        (ellissoide((0, 1.06, -0.38), (0.235, 0.245, 0.27)), "anca"),
        (ellissoide((0, 1.20, 0.26), (0.085, 0.085, 0.20)), "petto"),
        (capsula((0, 1.06, 0.38), (0, 1.26, 0.60), 0.165, 0.125, (0.82, 1, 1)), "collo1"),
        (capsula((0, 1.26, 0.60), (0, 1.43, 0.73), 0.125, 0.095, (0.82, 1, 1)), "collo2"),
    ]
    for x in (1, -1):
        l = "L" if x > 0 else "R"
        corpo += [
            (capsula((0.13 * x, 1.05, 0.32), (0.15 * x, 0.82, 0.38), 0.115, 0.075), "ant_su_" + l),
            (capsula((0.15 * x, 0.82, 0.37), (0.14 * x, 0.52, 0.37), 0.07, 0.046), "ant_su_" + l),
            (capsula((0.14 * x, 0.52, 0.38), (0.14 * x, 0.50, 0.375), 0.05, 0.05), "ant_giu_" + l),
            (capsula((0.14 * x, 0.50, 0.37), (0.14 * x, 0.15, 0.37), 0.038, 0.032), "ant_giu_" + l),
            (capsula((0.14 * x, 0.15, 0.37), (0.14 * x, 0.06, 0.405), 0.038, 0.036), "ant_pie_" + l),
            (capsula((0.14 * x, 1.05, -0.40), (0.165 * x, 0.72, -0.32), 0.14, 0.072, (0.82, 1, 1)), "post_su_" + l),
            (capsula((0.165 * x, 0.70, -0.31), (0.15 * x, 0.47, -0.51), 0.074, 0.043), "post_giu_" + l),
            (capsula((0.15 * x, 0.47, -0.51), (0.15 * x, 0.15, -0.46), 0.042, 0.032), "post_cannone_" + l),
            (capsula((0.15 * x, 0.15, -0.46), (0.15 * x, 0.06, -0.425), 0.037, 0.036), "post_pie_" + l),
        ]
    a.pezzo("corpo", corpo, 0.042, 0.05)
    a.pezzo("testa", [
        (ellissoide((0, 1.43, 0.79), (0.098, 0.115, 0.12)), "testa"),
        (capsula((0, 1.42, 0.80), (0, 1.24, 1.02), 0.093, 0.064, (0.92, 1, 1)), "testa"),
        (ellissoide((0, 1.21, 1.055), (0.072, 0.066, 0.082)), "testa"),
        (ellissoide((0, 1.34, 0.82), (0.09, 0.085, 0.085)), "testa"),
        (ellissoide((0.066, 1.47, 0.84), (0.038, 0.034, 0.045)), "testa"),
        (ellissoide((-0.066, 1.47, 0.84), (0.038, 0.034, 0.045)), "testa"),
    ], 0.022, 0.035)
    for x in (1, -1):
        l = "L" if x > 0 else "R"
        a.pezzo("orecchio", [
            (capsula((0.062 * x, 1.52, 0.745), (0.105 * x, 1.68, 0.73), 0.030, 0.046, (1, 1, 0.55)), "orecchio_" + l),
            (capsula((0.105 * x, 1.68, 0.73), (0.135 * x, 1.83, 0.71), 0.046, 0.008, (1, 1, 0.55)), "orecchio_" + l),
        ], 0.0145, 0.01)
        a.pezzo("zoccolo", [(capsula((0.14 * x, 0.065, 0.405), (0.14 * x, 0.012, 0.42), 0.04, 0.052), "ant_pie_" + l)], 0.018, 0.008)
        a.pezzo("zoccolo", [(capsula((0.15 * x, 0.065, -0.425), (0.15 * x, 0.012, -0.41), 0.04, 0.052), "post_pie_" + l)], 0.018, 0.008)
        a.pezzo("occhio", [(ellissoide((0.091 * x, 1.455, 0.865), (0.019, 0.019, 0.024)), "testa")], 0.009, 0.005, "occhio")
    cresta = []
    p0 = [(0, 1.245, 0.33, "petto"), (0, 1.345, 0.47, "collo1"), (0, 1.445, 0.57, "collo2"), (0, 1.545, 0.69, "collo2"), (0, 1.555, 0.80, "testa")]
    for (x, y, z, o), (x2, y2, z2, _) in zip(p0, p0[1:]):
        cresta.append((capsula((x, y, z), (x2, y2, z2), 0.028, 0.028, (0.55, 1, 1)), o))
    a.pezzo("criniera", cresta, 0.018, 0.02)
    a.pezzo("coda", [
        (capsula((0, 1.19, -0.58), (0, 0.98, -0.70), 0.045, 0.026), "coda1"),
        (capsula((0, 0.98, -0.70), (0, 0.76, -0.72), 0.026, 0.02), "coda2"),
        (capsula((0, 0.76, -0.72), (0, 0.50, -0.725), 0.042, 0.012), "coda3"),
    ], 0.018, 0.02)

    def colora(g, V, N):
        n1, n2 = rumore(V, 9), rumore(V, 55, 2)
        c = np.tile(lin(54, 43, 36), (len(V), 1))
        c = sfuma(c, lin(80, 60, 46), (n1 - 0.45) * 2.0)
        c *= (0.86 + 0.28 * n2)[:, None]
        chiaro = lin(196, 183, 166)
        if g == "corpo":
            ventre = np.clip((-N[:, 1] - 0.45) * 3, 0, 1) * vicino(V, (0, 0.75, 0.0), 1.0, 0.2, (0.28, 0.22, 0.45))
            c = sfuma(c, lin(172, 158, 140), ventre * (0.8 + 0.4 * n1))
            gambe = np.clip((0.42 - V[:, 1]) * 4, 0, 1)
            c = sfuma(c, lin(40, 32, 28), gambe * 0.7)
        if g == "testa":
            c = sfuma(c, chiaro, vicino(V, (0, 1.20, 1.07), 0.112, 0.05, (1, 1, 1)) * (0.92 + 0.16 * n2))
            for x in (1, -1):
                c = sfuma(c, lin(176, 162, 146), vicino(V, (0.09 * x, 1.455, 0.865), 0.05, 0.025))
                c = sfuma(c, lin(52, 40, 36), vicino(V, (0.091 * x, 1.455, 0.868), 0.026, 0.008))
                c = sfuma(c, lin(32, 24, 22), vicino(V, (0.038 * x, 1.232, 1.125), 0.02, 0.008, (0.8, 1.2, 1)))
            c = sfuma(c, lin(96, 76, 70), vicino(V, (0, 1.165, 1.10), 0.04, 0.015, (1.4, 0.35, 1)))
        if g == "orecchio":
            dentro = np.clip(N[:, 2] * 2.5 - 0.6, 0, 1) * np.clip((1.77 - V[:, 1]) * 12, 0, 1)
            c = sfuma(c, lin(168, 148, 132), dentro * (0.7 + 0.6 * n2))
            c = sfuma(c, lin(24, 20, 18), np.clip((V[:, 1] - 1.77) * 25, 0, 1))
        if g in ("criniera", "coda"):
            c = np.tile(lin(30, 24, 20), (len(V), 1)) * (0.7 + 0.6 * rumore(V, 90, 3))[:, None]
        if g == "zoccolo":
            c = np.tile(lin(48, 42, 38), (len(V), 1)) * (0.8 + 0.4 * n2)[:, None]
        if g == "occhio":
            c = np.tile(lin(14, 10, 8), (len(V), 1))
        return c
    return a, a.costruisci(colora, 0.035)

# ------------------------------------------------------------ gatto: tigrato; il colore vero lo dà il materiale
def gatto():
    a = Animale()
    a.grana = 1.4
    a.osso("radice", None, (0, 0, 0))
    a.osso("anca", "radice", (0, 0.215, -0.11))
    a.osso("schiena", "anca", (0, 0.22, 0.0))
    a.osso("petto", "schiena", (0, 0.225, 0.09))
    a.osso("collo1", "petto", (0, 0.245, 0.135))
    a.osso("collo2", "collo1", (0, 0.275, 0.165))
    a.osso("testa", "collo2", (0, 0.305, 0.19))
    for l, x in (("L", 1), ("R", -1)):
        a.osso("orecchio_" + l, "testa", (0.035 * x, 0.36, 0.20))
        a.osso("palpebra_" + l, "testa", (0.027 * x, 0.338, 0.262))
    a.osso("coda1", "anca", (0, 0.24, -0.17))
    a.osso("coda2", "coda1", (0, 0.25, -0.25))
    a.osso("coda3", "coda2", (0, 0.27, -0.33))
    a.osso("coda4", "coda3", (0, 0.31, -0.39))
    for l, x in (("L", 1), ("R", -1)):
        a.osso("ant_su_" + l, "petto", (0.052 * x, 0.20, 0.095))
        a.osso("ant_giu_" + l, "ant_su_" + l, (0.052 * x, 0.11, 0.085))
        a.osso("ant_pie_" + l, "ant_giu_" + l, (0.052 * x, 0.025, 0.10))
        a.osso("post_su_" + l, "anca", (0.058 * x, 0.21, -0.12))
        a.osso("post_giu_" + l, "post_su_" + l, (0.064 * x, 0.13, -0.07))
        a.osso("post_cannone_" + l, "post_giu_" + l, (0.058 * x, 0.085, -0.155))
        a.osso("post_pie_" + l, "post_cannone_" + l, (0.058 * x, 0.022, -0.13))
    corpo = [
        (ellissoide((0, 0.215, -0.01), (0.083, 0.088, 0.14)), "schiena"),
        (ellissoide((0, 0.222, 0.08), (0.075, 0.088, 0.085)), "petto"),
        (ellissoide((0, 0.215, -0.11), (0.085, 0.09, 0.095)), "anca"),
        (capsula((0, 0.23, 0.10), (0, 0.285, 0.17), 0.062, 0.05), "collo1"),
    ]
    for x in (1, -1):
        l = "L" if x > 0 else "R"
        corpo += [
            (capsula((0.048 * x, 0.21, 0.09), (0.052 * x, 0.11, 0.087), 0.04, 0.026), "ant_su_" + l),
            (capsula((0.052 * x, 0.11, 0.087), (0.052 * x, 0.028, 0.10), 0.025, 0.02), "ant_giu_" + l),
            (ellissoide((0.052 * x, 0.018, 0.115), (0.026, 0.02, 0.036)), "ant_pie_" + l),
            (capsula((0.052 * x, 0.21, -0.12), (0.062 * x, 0.135, -0.075), 0.062, 0.032, (0.75, 1, 1)), "post_su_" + l),
            (capsula((0.062 * x, 0.13, -0.075), (0.058 * x, 0.085, -0.155), 0.03, 0.021), "post_giu_" + l),
            (capsula((0.058 * x, 0.085, -0.155), (0.058 * x, 0.025, -0.13), 0.021, 0.019), "post_cannone_" + l),
            (ellissoide((0.058 * x, 0.018, -0.112), (0.027, 0.02, 0.038)), "post_pie_" + l),
        ]
    a.pezzo("corpo", corpo, 0.013, 0.025)
    testa = [
        (ellissoide((0, 0.322, 0.212), (0.064, 0.055, 0.056)), "testa"),
        (ellissoide((0, 0.302, 0.245), (0.043, 0.032, 0.033)), "testa"),
        (ellissoide((0.028, 0.306, 0.235), (0.035, 0.028, 0.03)), "testa"),
        (ellissoide((-0.028, 0.306, 0.235), (0.035, 0.028, 0.03)), "testa"),
    ]
    a.pezzo("testa", testa, 0.008, 0.016)
    for x in (1, -1):
        l = "L" if x > 0 else "R"
        a.pezzo("orecchio", [(capsula((0.038 * x, 0.357, 0.208), (0.056 * x, 0.418, 0.202), 0.028, 0.002, (1, 1, 0.45)), "orecchio_" + l)], 0.0055, 0.004)
        a.pezzo("occhio", [(ellissoide((0.027 * x, 0.327, 0.2585), (0.0125, 0.0115, 0.01)), "testa")], 0.004, 0.002, "occhio")
        a.pezzo("palpebra", [(ellissoide((0.027 * x, 0.327, 0.260), (0.0145, 0.0135, 0.0115)), "palpebra_" + l)], 0.005, 0.002)
    punti = [(0, 0.24, -0.17, "coda1"), (0, 0.25, -0.25, "coda2"), (0, 0.27, -0.33, "coda3"), (0, 0.31, -0.39, "coda4"), (0, 0.375, -0.41, "coda4")]
    a.pezzo("coda", [(capsula(p[:3], q[:3], r, r2), p[3]) for p, q, r, r2 in zip(punti, punti[1:], (0.027, 0.025, 0.023, 0.022), (0.025, 0.023, 0.022, 0.014))], 0.01, 0.008)

    def colora(g, V, N):
        # in questo modello il rosso del vertice = quanto è riga, il verde = quanto è chiaro, il blu = naso/interni rosa
        n1, n2 = rumore(V, 40), rumore(V, 160, 2)
        riga = np.zeros(len(V)); chiaro = np.zeros(len(V)); rosa = np.zeros(len(V))
        if g in ("corpo", "coda"):
            onda = np.sin(V[:, 2] * 125 + (n1 - 0.5) * 5 + np.abs(V[:, 0]) * 30)
            if g == "coda":
                d = -V[:, 2] + V[:, 1] * 0.7
                onda = np.sin(d * 150 + n1 * 2)
            riga = np.clip(onda * 2.0 - 0.6, 0, 1) * np.clip(N[:, 1] + 0.85, 0, 1)
            riga = np.maximum(riga, vicino(V, (0, 0.31, -0.02), 0.05, 0.03, (0.5, 1, 6)))
        if g == "corpo":
            chiaro = np.maximum(vicino(V, (0, 0.20, 0.17), 0.07, 0.04, (0.8, 1.2, 0.8)), np.clip(-N[:, 1] * 2 - 0.7, 0, 1) * (V[:, 1] > 0.1))
            chiaro = np.maximum(chiaro, np.clip((0.04 - V[:, 1]) * 80, 0, 1))
        if g == "coda":
            riga = np.maximum(riga, np.clip((V[:, 1] - 0.35) * 40, 0, 1))
        if g == "testa":
            chiaro = vicino(V, (0, 0.295, 0.272), 0.033, 0.012, (1.2, 0.9, 1))
            rosa = vicino(V, (0, 0.309, 0.279), 0.0095, 0.004, (1.3, 0.8, 1))
            fronte = np.clip(np.sin(V[:, 0] * 250) * 2 - 0.5, 0, 1) * np.clip((V[:, 1] - 0.342) * 60, 0, 1)
            guance = np.clip(np.sin(V[:, 1] * 420) * 2 - 0.8, 0, 1) * np.clip((np.abs(V[:, 0]) - 0.038) * 80, 0, 1)
            riga = np.maximum(fronte, guance)
            for x in (1, -1):
                riga = np.maximum(riga, vicino(V, (0.027 * x, 0.328, 0.262), 0.0165, 0.003) * 0.8)
        if g == "orecchio":
            rosa = np.clip(N[:, 2] * 3 - 1.2, 0, 1) * np.clip((0.398 - V[:, 1]) * 90, 0, 1)
        c = np.stack([riga, chiaro, rosa], 1)
        if g == "occhio":
            # occhio: iride (rosso = 1) e pupilla a fessura (rosso = 0)
            x = np.abs(np.abs(V[:, 0]) - 0.027)
            iride = 1 - np.clip((0.0034 - x) / 0.0012, 0, 1) * (V[:, 2] > 0.262)
            c = np.stack([iride, n2 * 0, n2 * 0], 1)
        if g == "palpebra":
            c = np.stack([vicino(V, V.mean(0) * 0 + (0.027, 0.322, 0.271), 0.0, 0.001) * 0, chiaro, rosa], 1)
        return c
    return a, a.costruisci(colora, 0.012)

if __name__ == "__main__":
    dest = sys.argv[1]
    for nome, f in (("asino", asino), ("gatto", gatto)):
        a, m = f()
        scrivi_glb(a, m, f"{dest}/{nome}.glb", nome)
