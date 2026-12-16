"""Nucleo delle animazioni della nonna: lettura del GLB, quaternioni, scheletro e cinematica.

Non serve Blender: solo numpy. Si lavora nello spazio del modello come lo vede il gioco (glTF): Y in alto, la nonna
guarda verso +Z, la sua sinistra è +X, i piedi in Y = 0, 1 unità = 1 metro (nel gioco il modello è poi scalato 0,95).

L'idea che regge tutto: ogni osso ha una rotazione «delta» nello spazio del modello, cioè di quanto è girato rispetto
alla posa di riposo. Orientamento nel mondo = delta × orientamento di riposo. Se un osso non fa nulla di suo, il suo
delta è quello del padre. Così la cinematica inversa (braccia, gambe) e le mani sugli oggetti si calcolano tutte nello
spazio del modello, senza pensare agli assi locali delle ossa; solo alla fine si ricavano le rotazioni locali da
scrivere nel GLB.
"""
import json, struct
import numpy as np

# ------------------------------------------------------------------ GLB
def leggi_glb(percorso):
    b = open(percorso, "rb").read()
    assert b[:4] == b"glTF"
    n = struct.unpack("<I", b[12:16])[0]
    g = json.loads(b[20:20 + n])
    resto = b[20 + n:]
    m = struct.unpack("<I", resto[:4])[0]
    return g, bytearray(resto[8:8 + m])

def scrivi_glb(percorso, g, dati):
    j = json.dumps(g, separators=(",", ":"), ensure_ascii=False).encode()
    j += b" " * (-len(j) % 4)
    dati = bytes(dati) + b"\0" * (-len(dati) % 4)
    g_len = 12 + 8 + len(j) + 8 + len(dati)
    with open(percorso, "wb") as f:
        f.write(b"glTF" + struct.pack("<II", 2, g_len))
        f.write(struct.pack("<I", len(j)) + b"JSON" + j)
        f.write(struct.pack("<I", len(dati)) + b"BIN\0" + dati)

_TIPI = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
_NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

def leggi_accessor(g, dati, i):
    a = g["accessors"][i]; bv = g["bufferViews"][a["bufferView"]]
    t = np.dtype(_TIPI[a["componentType"]]); nc = _NC[a["type"]]
    o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = bv.get("byteStride", 0)
    if passo and passo != t.itemsize * nc:
        v = np.zeros((a["count"], nc), t)
        for k in range(a["count"]): v[k] = np.frombuffer(dati, t, nc, o + k * passo)
    else:
        v = np.frombuffer(dati, t, a["count"] * nc, o).reshape(a["count"], nc).copy()
    if a.get("normalized"):
        v = v.astype(np.float32) / {np.dtype(np.int8): 127, np.dtype(np.uint8): 255, np.dtype(np.int16): 32767, np.dtype(np.uint16): 65535}[t]
    return v

# ------------------------------------------------------------------ quaternioni (x, y, z, w)
def qn(q):
    q = np.asarray(q, float); return q / np.linalg.norm(q)

def qmul(a, b):
    ax, ay, az, aw = a; bx, by, bz, bw = b
    return np.array([aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
                     aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz])

def qinv(q): return np.array([-q[0], -q[1], -q[2], q[3]])

def qrot(q, v):
    v = np.asarray(v, float); u = q[:3]; s = q[3]
    return v + 2 * np.cross(u, np.cross(u, v) + s * v)

def qasse(asse, ang):
    a = np.asarray(asse, float); n = np.linalg.norm(a)
    if n < 1e-12 or abs(ang) < 1e-12: return np.array([0., 0., 0., 1.])
    s = np.sin(ang / 2) / n
    return np.array([a[0] * s, a[1] * s, a[2] * s, np.cos(ang / 2)])

QI = np.array([0., 0., 0., 1.])
X, Y, Z = np.array([1., 0., 0.]), np.array([0., 1., 0.]), np.array([0., 0., 1.])

def unita(v):
    v = np.asarray(v, float); n = np.linalg.norm(v)
    return v / n if n > 1e-12 else v

def qtra(a, b):
    """la rotazione più breve che porta la direzione a sulla direzione b"""
    a = unita(a); b = unita(b); d = float(np.dot(a, b))
    if d > 1 - 1e-10: return QI.copy()
    if d < -1 + 1e-10:
        o = np.cross(a, X if abs(a[0]) < 0.9 else Y); return qasse(o, np.pi)
    c = np.cross(a, b)
    return qn([c[0], c[1], c[2], 1 + d])

def qslerp(a, b, t):
    d = float(np.dot(a, b))
    if d < 0: b = -b; d = -d
    if d > 0.9995: return qn(a + (b - a) * t)
    th = np.arccos(d); s = np.sin(th)
    return (np.sin((1 - t) * th) * a + np.sin(t * th) * b) / s

def qdamat(m):
    t = m[0, 0] + m[1, 1] + m[2, 2]
    if t > 0:
        s = np.sqrt(t + 1) * 2; q = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, s / 4]
    elif m[0, 0] > m[1, 1] and m[0, 0] > m[2, 2]:
        s = np.sqrt(1 + m[0, 0] - m[1, 1] - m[2, 2]) * 2; q = [s / 4, (m[0, 1] + m[1, 0]) / s, (m[0, 2] + m[2, 0]) / s, (m[2, 1] - m[1, 2]) / s]
    elif m[1, 1] > m[2, 2]:
        s = np.sqrt(1 + m[1, 1] - m[0, 0] - m[2, 2]) * 2; q = [(m[0, 1] + m[1, 0]) / s, s / 4, (m[1, 2] + m[2, 1]) / s, (m[0, 2] - m[2, 0]) / s]
    else:
        s = np.sqrt(1 + m[2, 2] - m[0, 0] - m[1, 1]) * 2; q = [(m[0, 2] + m[2, 0]) / s, (m[1, 2] + m[2, 1]) / s, s / 4, (m[1, 0] - m[0, 1]) / s]
    return qn(q)

def base(f, n):
    """matrice con le colonne (t, n, f): f direzione principale, n la normale (resa perpendicolare a f), t = n × f"""
    f = unita(f); n = unita(np.asarray(n, float) - np.dot(n, f) * f); t = np.cross(n, f)
    return np.stack([t, n, f], axis=1)

def qbasi(f0, n0, f1, n1):
    """la rotazione che porta la coppia (f0, n0) sulla coppia (f1, n1)"""
    return qdamat(base(f1, n1) @ base(f0, n0).T)

def torsione(q, asse):
    """angolo della parte di q che gira intorno all'asse (scomposizione swing-twist)"""
    a = unita(asse); p = np.dot(q[:3], a)
    return 2 * np.arctan2(p, q[3])

def qeul(imb=0.0, becc=0.0, roll=0.0):
    """imbardata intorno a Y (positiva: gira alla sua sinistra), beccheggio intorno a X (positivo: si china in avanti),
    rollio intorno a Z (positivo: si inclina alla sua sinistra, cioè la testa va verso +X)"""
    return qmul(qasse(Y, imb), qmul(qasse(X, becc), qasse(Z, -roll)))

# ------------------------------------------------------------------ scheletro
DITA = ("Thumb", "Index", "Middle", "Ring", "Pinky")

class Scheletro:
    def __init__(self, percorso):
        self.g, self.dati = leggi_glb(percorso)
        g = self.g; nodi = g["nodes"]
        self.padre_nodo = {}
        for i, n in enumerate(nodi):
            for c in n.get("children", []): self.padre_nodo[c] = i
        self.ossa = list(g["skins"][0]["joints"])
        self.nome = {i: nodi[i]["name"].split(":")[-1] for i in self.ossa}
        self.indice = {v: k for k, v in self.nome.items()}
        # ordine dal bacino alle dita
        self.ordine = []
        def visita(i):
            if i in self.nome: self.ordine.append(self.nome[i])
            for c in nodi[i].get("children", []): visita(c)
        for r in g["scenes"][0]["nodes"]: visita(r)
        self.padre = {}
        for nome in self.ordine:
            p = self.padre_nodo.get(self.indice[nome])
            self.padre[nome] = self.nome.get(p)
        self.figli = {n: [] for n in self.ordine}
        for n in self.ordine:
            if self.padre[n]: self.figli[self.padre[n]].append(n)
        # riposo: rotazione e posizione nel modello
        self.RL, self.TL, self.RW, self.PW = {}, {}, {}, {}
        for nome in self.ordine:
            n = nodi[self.indice[nome]]
            self.RL[nome] = qn(n.get("rotation", [0, 0, 0, 1])); self.TL[nome] = np.array(n.get("translation", [0, 0, 0]), float)
            p = self.padre[nome]
            if p is None: self.RW[nome] = self.RL[nome]; self.PW[nome] = self.TL[nome]
            else:
                self.RW[nome] = qmul(self.RW[p], self.RL[nome]); self.PW[nome] = self.PW[p] + qrot(self.RW[p], self.TL[nome])
        self._mani()

    def _mani(self):
        """assi della mano a riposo, nel modello: f = verso le dita, t = verso il pollice (lungo le nocche),
        n = fuori dal palmo; presa = il centro del palmo rispetto al polso"""
        self.mano = {}
        for lato in ("Left", "Right"):
            P = self.PW; h = P[lato + "Hand"]
            f = unita(P[lato + "HandMiddle1"] - h)
            t = P[lato + "HandIndex1"] - P[lato + "HandPinky1"]; t = unita(t - np.dot(t, f) * f)
            n = np.cross(t, f) if lato == "Right" else np.cross(f, t)
            self.mano[lato] = dict(f=f, t=t, n=unita(n), palmo=0.075 * f + 0.022 * unita(n), lung=np.linalg.norm(P[lato + "HandMiddle4"] - h))

    def locali(self, D, bacino):
        """dai delta (nello spazio del modello) alle rotazioni locali da scrivere nel GLB"""
        out = {}
        for nome in self.ordine:
            p = self.padre[nome]
            w = qmul(D[nome], self.RW[nome])
            out[nome] = qn(w if p is None else qmul(qinv(qmul(D[p], self.RW[p])), w))
        return out, np.asarray(bacino, float)

    def posizioni(self, D, bacino):
        """posizione nel modello di ogni osso, dati i delta e la posizione del bacino"""
        P = {}
        for nome in self.ordine:
            p = self.padre[nome]
            P[nome] = np.asarray(bacino, float) if p is None else P[p] + qrot(D[p], self.PW[nome] - self.PW[p])
        return P

# ------------------------------------------------------------------ cinematica inversa a due ossa
def due_ossa(S, W, l1, l2, polo):
    """dove sta il gomito (o il ginocchio): S spalla, W polso voluto, polo = da che parte piega.
    Rende (gomito, polso raggiunto): se il bersaglio è troppo lontano il braccio si stende quasi del tutto."""
    v = W - S; d = np.linalg.norm(v)
    dmax = (l1 + l2) * 0.999; dmin = abs(l1 - l2) * 1.02 + 1e-4
    if d > dmax: W = S + v * (dmax / d); d = dmax
    if d < dmin: W = S + (v / max(d, 1e-9)) * dmin; d = dmin
    u = (W - S) / d
    a = (l1 * l1 - l2 * l2 + d * d) / (2 * d)            # dal vertice S al piede dell'altezza
    h = np.sqrt(max(l1 * l1 - a * a, 0.0))
    p = np.asarray(polo, float); p = p - np.dot(p, u) * u; n = np.linalg.norm(p)
    if n < 1e-6:
        p = np.cross(u, X); n = np.linalg.norm(p)
    return S + a * u + h * (p / n), W
