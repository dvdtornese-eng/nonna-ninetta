"""I tempi di un gesto: chiavi con addolcimento, mani legate a un osso o a un punto del mondo, e la cottura
fotogramma per fotogramma (posa.py) in rotazioni delle ossa e movimenti degli oggetti.

Una scena è una classe con:
  nome, durata (secondi), ciclo (True se ricomincia da capo senza salto)
  corpo(t)        -> dict per Stato.corpo, più "piedi": {"Left": {...}, "Right": {...}} per Stato.gamba
  mani(t, S)      -> {"Left": {pos, f, n, polo?, dita, pollice?, ...}, "Right": {...}} nello spazio del modello
  oggetti(t, S)   -> {nome_nodo: (pos, quat, scala)} nello spazio del modello (facoltativo)
"""
import numpy as np
from scipy.ndimage import gaussian_filter1d
from nucleo import *
from posa import Stato, G

# ------------------------------------------------------------------ addolcimenti
def _io(u): return u * u * (3 - 2 * u)
def _io2(u): return u * u * u * (u * (6 * u - 15) + 10)
ADDOLCI = {"io": _io, "io2": _io2, "l": lambda u: u, "i": lambda u: u * u, "o": lambda u: 1 - (1 - u) * (1 - u),
           "i3": lambda u: u ** 3, "o3": lambda u: 1 - (1 - u) ** 3, "salto": lambda u: 1.0 if u >= 1 else 0.0}

# Le chiavi «io» (il modo di sempre) sono morbide: fra due chiavi morbide il moto non si ferma, passa per la chiave
# con la pendenza che gli danno la chiave prima e quella dopo (come le maniglie automatiche di Blender). Si ferma
# solo dove cambia verso, dove due chiavi uguali fanno una sosta, all'inizio e alla fine, e accanto a una chiave
# con un modo suo («l», «i», «o», «io2», «salto»...), che resta com'era.
# Prima ogni chiave «io» fermava tutto (una smoothstep da chiave a chiave): al pozzo, con le chiavi a 0,1-0,5 s,
# mani e testa frenavano e ripartivano più di due volte al secondo e il gesto pareva un tic (Davide, 12/12).
LISCI = ("io",)

def _pendenza(t0, v0, t1, v1, t2, v2):
    """la pendenza in t1 di una curva che passa per le tre chiavi senza mai uscire dai loro valori (Fritsch–Butland,
    come PCHIP): zero dove una componente cambia verso o sosta, altrimenti la media armonica delle due vicine"""
    v0, v1, v2 = (np.asarray(v, float) for v in (v0, v1, v2))
    h0, h1 = t1 - t0, t2 - t1
    if h0 < 1e-6 or h1 < 1e-6: return np.zeros_like(v1)
    d0 = (v1 - v0) / h0; d1 = (v2 - v1) / h1
    w1 = 2 * h1 + h0; w2 = h1 + 2 * h0
    ok = d0 * d1 > 0
    m = np.zeros_like(v1)
    m[ok] = (w1 + w2) / (w1 / d0[ok] + w2 / d1[ok])
    return m

def _hermite(x, a, ma, b, mb, h):
    """da a a b in un tratto lungo h secondi, partendo con pendenza ma e arrivando con mb (con ma = mb = 0 è la
    smoothstep di prima)"""
    x2 = x * x; x3 = x2 * x
    return (2 * x3 - 3 * x2 + 1) * a + (x3 - 2 * x2 + x) * h * ma + (3 * x2 - 2 * x3) * b + (x3 - x2) * h * mb

class Traccia:
    """un valore (numero o vettore) nel tempo. k(t, valore, modo): il modo dice come ci si arriva dalla chiave prima."""
    def __init__(self, v0=None):
        self.ch = []
        if v0 is not None: self.k(0.0, v0)
    def k(self, t, v, modo="io"):
        self.ch.append((float(t), np.atleast_1d(np.asarray(v, float)), modo)); self.ch.sort(key=lambda c: c[0]); return self
    def __call__(self, t):
        ch = self.ch
        if t <= ch[0][0]: return ch[0][1]
        if t >= ch[-1][0]: return ch[-1][1]
        for i in range(len(ch) - 1):
            a, b = ch[i], ch[i + 1]
            if a[0] <= t <= b[0]:
                h = max(b[0] - a[0], 1e-9); x = (t - a[0]) / h
                if b[2] not in LISCI: return a[1] + (b[1] - a[1]) * ADDOLCI[b[2]](x)
                p = ch[i - 1] if i > 0 and a[2] in LISCI else None
                n = ch[i + 2] if i + 2 < len(ch) and ch[i + 2][2] in LISCI else None
                ma = _pendenza(p[0], p[1], a[0], a[1], b[0], b[1]) if p else np.zeros_like(a[1])
                mb = _pendenza(a[0], a[1], b[0], b[1], n[0], n[1]) if n else np.zeros_like(b[1])
                return _hermite(x, a[1], ma, b[1], mb, h)

_F0, _N0 = np.array([0.0, 0, 1]), np.array([0.0, 1, 0])

class TracciaMano:
    """le chiavi di una mano. Ogni chiave: pos (centro del palmo), f (dita), n (palmo), polo (gomito), dita, pollice,
    sp = osso a cui è incollata (coordinate date a riposo) oppure None = spazio del modello,
    arco = spostamento a metà strada (la mano non va mai dritta: fa un arco)."""
    CAMPI = ("pos", "f", "n", "polo", "dita", "pollice", "allarga")
    def __init__(self): self.ch = []
    def k(self, t, modo="io", arco=None, sp="=", **v):
        prima = self.ch[-1] if self.ch else dict(sp=None, polo=None, dita=0.25, pollice=None, allarga=0.0)
        # il pollice, se non detto, segue le dita (non si eredita dalla chiave prima)
        c = dict(prima); c["pollice"] = None; c.update(v); c["t"] = float(t); c["modo"] = modo; c["arco"] = None if arco is None else np.asarray(arco, float)
        if sp != "=": c["sp"] = sp
        self.ch.append(c); self.ch.sort(key=lambda c: c["t"]); return self
    def _mondo(self, c, S, lato):
        sp = c["sp"]; s = 1.0 if lato == "Left" else -1.0
        polo = c["polo"]
        if sp is None:
            out = dict(pos=np.asarray(c["pos"], float), f=np.asarray(c["f"], float), n=np.asarray(c["n"], float))
            out["polo"] = S.direzione("Spine2", (s * 0.55, -1.0, -0.35)) if polo is None else np.asarray(polo, float)
        else:
            out = dict(pos=S.punto(sp, c["pos"]), f=S.direzione(sp, c["f"]), n=S.direzione(sp, c["n"]))
            out["polo"] = S.direzione("Spine2", (s * 0.55, -1.0, -0.35)) if polo is None else S.direzione(sp, polo)
        d = c["dita"]; out["dita"] = np.full(4, d, float) if np.isscalar(d) else np.asarray(d, float)
        out["pollice"] = float(np.mean(out["dita"])) if c["pollice"] is None else float(c["pollice"])
        out["allarga"] = float(c["allarga"])
        return out
    def __call__(self, t, S, lato):
        ch = self.ch
        if t <= ch[0]["t"]: return self._mondo(ch[0], S, lato)
        if t >= ch[-1]["t"]: return self._mondo(ch[-1], S, lato)
        for i in range(len(ch) - 1):
            a, b = ch[i], ch[i + 1]
            if a["t"] <= t <= b["t"]:
                h = max(b["t"] - a["t"], 1e-9); x = (t - a["t"]) / h
                A = self._mondo(a, S, lato); B = self._mondo(b, S, lato)
                QA = qbasi(_F0, _N0, A["f"], A["n"]); QB = qbasi(_F0, _N0, B["f"], B["n"])
                if b["modo"] not in LISCI:
                    u = ADDOLCI[b["modo"]](x); ua = uq = u
                    out = {k: A[k] + (B[k] - A[k]) * u for k in A}
                else:
                    # come Traccia: la mano passa per le chiavi morbide senza fermarsi (pendenze dalle chiavi vicine,
                    # lette dove stanno adesso, anche se sono incollate a un osso)
                    p = ch[i - 1] if i > 0 and a["modo"] in LISCI else None
                    n = ch[i + 2] if i + 2 < len(ch) and ch[i + 2]["modo"] in LISCI else None
                    P = self._mondo(p, S, lato) if p else None; N = self._mondo(n, S, lato) if n else None
                    out = {}
                    for k in A:
                        av = np.atleast_1d(np.asarray(A[k], float)); bv = np.atleast_1d(np.asarray(B[k], float))
                        ma = _pendenza(p["t"], np.atleast_1d(P[k]), a["t"], av, b["t"], bv) if p else 0 * av
                        mb = _pendenza(a["t"], av, b["t"], bv, n["t"], np.atleast_1d(N[k])) if n else 0 * bv
                        v = _hermite(x, av, ma, bv, mb, h)
                        out[k] = float(v[0]) if np.ndim(A[k]) == 0 else v
                    # il verso della mano avanza lungo l'angolo fra le due chiavi, con la stessa regola
                    ang = lambda q1, q2: 2 * np.arccos(min(1.0, abs(float(np.dot(q1, q2)))))
                    d = ang(QA, QB)
                    if d < 1e-6: uq = x
                    else:
                        ma = _pendenza(p["t"], [-ang(qbasi(_F0, _N0, P["f"], P["n"]), QA)], a["t"], [0.0], b["t"], [d]) if p else [0.0]
                        mb = _pendenza(a["t"], [0.0], b["t"], [d], n["t"], [d + ang(QB, qbasi(_F0, _N0, N["f"], N["n"]))]) if n else [0.0]
                        uq = float(_hermite(x, 0.0, ma[0], d, mb[0], h)) / d
                    ua = ADDOLCI["io"](x)
                # il verso della mano (dita f, palmo n) gira come un tutt'uno: mescolati a parte, f e n a metà strada
                # potevano quasi coincidere e la mano si rigirava di colpo (dall'ombra agli occhi al fianco, 10/12)
                Q = qslerp(QA, QB, uq)
                out["f"] = qrot(Q, _F0); out["n"] = qrot(Q, _N0)
                if b["arco"] is not None: out["pos"] = out["pos"] + b["arco"] * np.sin(np.pi * ua)
                return out

# ------------------------------------------------------------------ cottura
def _liscia(a, sigma, ciclo):
    if sigma <= 0 or len(a) < 4: return a
    return gaussian_filter1d(np.asarray(a, float), sigma, axis=0, mode="wrap" if ciclo else "nearest")

def _occhi(S):
    """dove stanno gli occhi della posa S (come in Stato.corpo)"""
    r = S.rig
    return S.P["Neck"] + qrot(S.D["Spine2"], r.PW["Head"] - r.PW["Neck"] + np.array([0, 0.09, 0.08]))

def _sguardo_molla(rig, lisci, m, vmax, fps, ciclo, tempo=0.35):
    """lo sguardo come lo muove una persona tranquilla: l'imbardata e il beccheggio della testa (visti dagli occhi
    veri, fotogramma per fotogramma: col busto chino e girato stanno anche 15 cm più in là) inseguono quelli voluti
    con una molla smorzata e insieme non girano mai più di vmax gradi al secondo. Rende i bersagli nuovi, alla stessa
    distanza. La molla lavora sugli angoli e non sulla direzione: guardando in basso (la conca, 60 gradi sotto
    l'orizzonte) un piccolo passo della direzione è un giro grande della testa intorno al collo.
    Al pozzo lo sguardo saltava fra 14 bersagli e la testa girava fino a 380 gradi al secondo: Davide (12/12) «non
    deve fare la frusta con la testa». In un ciclo si gira due volte e si tiene il secondo giro (la fine combacia)."""
    dt = 1.0 / fps; om = 4.0 / tempo; cap = np.radians(vmax)
    occhi, ang, dist = [], [], []
    for i in range(m):
        c = {k: (v[i] if len(v[i]) > 1 else float(v[i][0])) for k, v in lisci.items()}
        c["guarda_peso"] = 0.0
        S = Stato(rig); S.corpo(c); o = _occhi(S); v = np.asarray(lisci["guarda"][i], float) - o
        occhi.append(o); dist.append(float(np.linalg.norm(v)))
        ang.append([np.arctan2(v[0], v[2]), np.arctan2(v[1], np.hypot(v[0], v[2]))])
    ang = np.array(ang); ang[:, 0] = np.unwrap(ang[:, 0])
    a = ang[0].copy(); w = np.zeros(2); out = np.array(lisci["guarda"], float)
    for giro in range(2 if ciclo else 1):
        for i in range(m):
            if not (giro == 0 and i == 0):
                acc = (ang[i] - a) * om * om - 2 * om * w
                w = w + acc * dt; v = np.linalg.norm(w)
                if v > cap: w = w * (cap / v)
                a = a + w * dt
            ce = np.cos(a[1])
            out[i] = occhi[i] + np.array([ce * np.sin(a[0]), np.sin(a[1]), ce * np.cos(a[0])]) * dist[i]
    return out

def srotola(grezza, ciclo):
    """la torsione fra mano e avambraccio di un gesto senza salti di un giro. Rende (continua, via): «continua»
    prosegue oltre i 180 gradi invece di ricominciare da -180; in un ciclo che così finirebbe un giro più in là
    dell'inizio, «via» toglie quel giro a poco a poco durante l'ultimo movimento della mano."""
    continua = np.unwrap(np.asarray(grezza, float))
    via = np.zeros_like(continua)
    if not ciclo: return continua, via
    passo = lambda d: np.arctan2(np.sin(d), np.cos(d))
    giri = np.round((continua[-1] + passo(continua[0] - continua[-1]) - continua[0]) / (2 * np.pi))
    if giri:
        veloci = np.flatnonzero(np.abs(np.diff(continua)) > np.radians(2.0))
        b = veloci[-1] + 1
        a = veloci[-1]
        for i in veloci[::-1]:
            if a - i > 6: break                    # una sosta di 0,2 s: il movimento di prima è un altro
            a = i
        u = np.clip((np.arange(len(continua)) - a) / max(b - a, 1), 0.0, 1.0)
        via = giri * 2 * np.pi * u * u * (3 - 2 * u)
    return continua, via

def cuoci(rig, scena, fps=30, liscio_corpo=0.07, liscio_mani=0.05):
    """rende {t, ossa: {nome: (n,4)}, bacino: (n,3), oggetti: {nome: (pos, rot, scala)}}"""
    dur = scena.durata; ciclo = getattr(scena, "ciclo", True)
    n = int(round(dur * fps)) + 1; ts = np.arange(n) / fps
    m = n - 1 if ciclo else n                       # in un ciclo l'ultimo fotogramma è il primo
    # 1) corpo
    C = [scena.corpo(t) for t in ts[:m]]
    chiavi = [k for k in C[0] if k not in ("piedi", "guarda")]
    lisci = {k: _liscia(np.array([np.atleast_1d(np.asarray(c[k], float)) for c in C]), liscio_corpo * fps, ciclo) for k in chiavi}
    if C[0].get("guarda") is not None:
        lisci["guarda"] = _liscia(np.array([np.asarray(c["guarda"], float) for c in C]), liscio_corpo * fps, ciclo)
    vmax = getattr(scena, "sguardo_vmax", None)
    if vmax and "guarda" in lisci: lisci["guarda"] = _sguardo_molla(rig, lisci, m, vmax, fps, ciclo)
    stati, grezze = [], {"Left": [], "Right": []}
    for i in range(m):
        c = {k: (v[i] if len(v[i]) > 1 else float(v[i][0])) for k, v in lisci.items()}
        S = Stato(rig); S.corpo(c); stati.append(S)
        for lato in ("Left", "Right"): S.gamba(lato, **(C[i].get("piedi", {}).get(lato, {})))   # le gambe prima: una mano può posarsi sul ginocchio
        mm = scena.mani(ts[i], S)
        for lato in ("Left", "Right"): grezze[lato].append(mm[lato])
    # 2) mani: si lisciano i bersagli nello spazio del modello, poi cinematica inversa
    for lato in ("Left", "Right"):
        campi = {}
        for k in ("pos", "f", "n", "polo", "dita", "pollice", "allarga"):
            campi[k] = _liscia(np.array([np.atleast_1d(np.asarray(g[k], float)) for g in grezze[lato]]), liscio_mani * fps, ciclo)
        for i in range(m):
            g = grezze[lato][i]
            for k in campi: g[k] = campi[k][i] if len(campi[k][i]) > 1 else float(campi[k][i][0])
    ossa = {nome: np.zeros((n, 4)) for nome in rig.ordine}; bac = np.zeros((n, 3)); ogg = {}
    def braccio(i, lato, **kw):
        g = grezze[lato][i]
        stati[i].braccio(lato, g["pos"], g["f"], g["n"], g["polo"], g["dita"], g["pollice"], allarga=g["allarga"], **kw)
    # prima si guarda la torsione di tutto il gesto, poi si cuoce con la torsione continua
    continua = {}
    for lato in ("Left", "Right"):
        for i in range(m): braccio(i, lato)
        continua[lato] = srotola([stati[i].torsione[lato] for i in range(m)], ciclo)
    for i in range(m):
        S = stati[i]
        for lato in ("Left", "Right"):
            braccio(i, lato, srotola=(continua[lato][0][i], continua[lato][1][i]))
            S.gamba(lato, **(C[i].get("piedi", {}).get(lato, {})))
        loc, b = S.chiudi()
        for nome in rig.ordine: ossa[nome][i] = loc[nome]
        bac[i] = b
        if hasattr(scena, "oggetti"):
            for nome, (p, q, s) in scena.oggetti(ts[i], S).items():
                if nome not in ogg: ogg[nome] = (np.zeros((n, 3)), np.zeros((n, 4)), np.zeros((n, 3)))
                ogg[nome][0][i] = p; ogg[nome][1][i] = q; ogg[nome][2][i] = np.broadcast_to(np.asarray(s, float), (3,))
    if ciclo:
        for a in list(ossa.values()) + [bac] + [x for o in ogg.values() for x in o]: a[-1] = a[0]
    for a in list(ossa.values()) + [o[1] for o in ogg.values()]:                      # quaternioni senza salti di segno
        for i in range(1, n):
            if np.dot(a[i], a[i - 1]) < 0: a[i] = -a[i]
    return dict(nome=scena.nome, t=ts, ossa=ossa, bacino=bac, oggetti=ogg, ciclo=ciclo, stati=stati, bersagli=grezze)

# ------------------------------------------------------------------ piccoli aiuti per le scene
def respiro(t, periodo=4.2, quanto=1.0):
    """il respiro: la schiena si apre appena e le spalle salgono un filo"""
    return np.sin(2 * np.pi * t / periodo) * quanto

def onda(t, periodo, fase=0.0): return np.sin(2 * np.pi * (t / periodo + fase))
