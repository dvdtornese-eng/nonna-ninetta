"""I punti in cui la nonna tocca i mobili: si leggono dagli Empty del file degli arredi, non si scrivono nelle scene.

Nel file `sorgenti/interni-arredi.glb` ogni postazione è un Empty `ST_<luogo>` (dove sta la nonna, il suo +Y di Blender
è dove guarda) e accanto ci sono gli Empty `TOCCO_<luogo>_<punto>`: la spina della botte, il bordo del tavolo, la
bocca del forno… Quando arriveranno i mobili nuovi basta spostare gli Empty in Blender e rilanciare `fai.py`.
Per l'uliveto, che sta fuori, gli stessi punti stanno in `disegno.json` (chiave «tocchi»).

Qui un punto diventa una posizione nello spazio del modello della nonna (Y in alto, lei guarda +Z, la sua sinistra è
+X, metri del modello), tenendo conto di quanto mondo.js sposta la postazione: `vicino` in avanti e `lato` verso la sua
sinistra (metri del mondo, gli stessi numeri che la scena scrive nei suoi dati).
"""
import json, os, struct
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
ARREDI = os.path.normpath(os.path.join(QUI, "../sorgenti/interni-arredi.glb"))
DISEGNO = os.path.normpath(os.path.join(QUI, "../disegno.json"))
SCALA = 0.95

def _json_glb(percorso):
    with open(percorso, "rb") as f:
        f.read(12); n, tipo = struct.unpack("<II", f.read(8))
        return json.loads(f.read(n))

def _mat(nd):
    m = np.eye(4)
    if "matrix" in nd: return np.array(nd["matrix"], float).reshape(4, 4).T
    x, y, z, w = nd.get("rotation", (0, 0, 0, 1))
    R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m[:3, :3] = R * np.asarray(nd.get("scale", (1, 1, 1)), float)
    m[:3, 3] = nd.get("translation", (0, 0, 0))
    return m

_CACHE = {}
def _nodi(percorso):
    """{nome: matrice del mondo} di tutti i nodi del file (coordinate glTF, cioè quelle degli interni nel gioco)"""
    if percorso in _CACHE: return _CACHE[percorso]
    g = _json_glb(percorso); nodi = g["nodes"]; padre = {}
    for i, nd in enumerate(nodi):
        for c in nd.get("children", []): padre[c] = i
    out = {}
    def mondo(i):
        m = _mat(nodi[i])
        return mondo(padre[i]) @ m if i in padre else m
    for i, nd in enumerate(nodi):
        if nd.get("name"): out[nd["name"]] = mondo(i)
    _CACHE[percorso] = out
    return out


class Luogo:
    """i punti di un luogo dentro casa, visti dalla nonna nella sua postazione"""
    def __init__(self, nome, vicino=0.0, lato=0.0, percorso=ARREDI):
        n = _nodi(percorso); st = n.get("ST_" + nome)
        if st is None: raise SystemExit(f"manca l'Empty ST_{nome} in {percorso}")
        d = st[:3, :3] @ np.array([0, 0, -1.0])                # dove guarda (come in mondo.js: il -Z dell'Empty)
        self.face = float(np.arctan2(d[0], d[2]))
        self.avanti = np.array([np.sin(self.face), 0, np.cos(self.face)])
        self.sinistra = np.array([np.cos(self.face), 0, -np.sin(self.face)])
        self.origine = st[:3, 3] + self.avanti * vicino + self.sinistra * lato
        self.nome, self.nodi, self.percorso = nome, n, percorso

    def mondo_a_modello(self, p):
        r = np.asarray(p, float) - self.origine
        return np.array([r @ self.sinistra, r[1], r @ self.avanti]) / SCALA

    def p(self, punto):
        """la posizione del punto TOCCO_<luogo>_<punto> nello spazio del modello"""
        m = self.nodi.get(f"TOCCO_{self.nome}_{punto}")
        if m is None: raise SystemExit(f"manca l'Empty TOCCO_{self.nome}_{punto} in {self.percorso}: aggiungilo con tocchi_arredi.py")
        return self.mondo_a_modello(m[:3, 3])

    def asse(self, punto, asse=(0, 0, -1.0)):
        """una direzione dell'Empty nello spazio del modello: di solito il suo +Y di Blender (il -Z del glTF), il «verso»"""
        m = self.nodi[f"TOCCO_{self.nome}_{punto}"]; d = m[:3, :3] @ np.asarray(asse, float); d = d / np.linalg.norm(d)
        return np.array([d @ self.sinistra, d[1], d @ self.avanti])


class LuogoFuori:
    """i punti di un luogo fuori casa (uliveto): stanno in disegno.json, «tocchi»: {"<luogo>": {"st": [x, z, face],
    "<punto>": [dx, dy, dz]}} con dx verso la sua sinistra, dy in alto dal suolo dei piedi, dz in avanti (metri del mondo)"""
    def __init__(self, nome, percorso=DISEGNO):
        d = json.load(open(percorso)).get("tocchi", {}).get(nome)
        if d is None: raise SystemExit(f"manca «tocchi.{nome}» in {percorso}")
        self.d, self.nome = d, nome

    def p(self, punto):
        v = self.d.get(punto)
        if v is None: raise SystemExit(f"manca il punto «{punto}» di «tocchi.{self.nome}» in disegno.json")
        return np.asarray(v, float) / SCALA
