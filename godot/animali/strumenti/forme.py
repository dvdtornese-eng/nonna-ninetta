"""Gli attrezzi per modellare le bestie: superfici implicite (SDF) → maglia a «surface nets», più i particolari che
una superficie implicita non dà (occhi veri, baffi, penne, ciuffi). Ogni pezzo è un dizionario di vettori:
V posizione, N normale, C colore (l'alfa dice che cosa è: PELO, PIUME, NUDO, OCCHIO), UV e UV2 = posizione di riposo
(così le venature del pelo non «nuotano» quando lo scheletro si muove), J e P ossa e pesi, T triangoli."""
import numpy as np

PELO, PIUME, NUDO, OCCHIO = 1.0, 0.67, 0.33, 0.0


# ------------------------------------------------------------ primitive: (funzione, angolo basso, angolo alto)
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


def campo_di(prim, k):
    def campo(p):
        d = prim[0][0](p)
        for q in prim[1:]:
            d = unisci(d, q[0](p), k)
        return d
    return campo


def sulla_pelle(prim, k, da, verso):
    """Il punto della superficie che si incontra partendo da «da» (dentro) nella direzione «verso»"""
    campo = campo_di([p[0] for p in prim], k)  # prim = [(primitiva, osso)], come in Animale.pezzo
    da, verso = np.array(da, float), unit(verso)
    t = np.linspace(0, 0.6, 1200)
    v = campo(da + np.outer(t, verso))
    fuori = np.argmax(v > 0)
    return da + verso * t[fuori]


def unit(v):
    v = np.array(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


# ------------------------------------------------------------ surface nets
def maglia(prim, passo, k):
    lo = np.min([p[1] for p in prim], axis=0) - passo * 2
    hi = np.max([p[2] for p in prim], axis=0) + passo * 2
    n = np.ceil((hi - lo) / passo).astype(int) + 1
    g = np.stack(np.meshgrid(*[lo[i] + passo * np.arange(n[i]) for i in range(3)], indexing="ij"), -1)
    campo = campo_di(prim, k)
    v = campo(g.reshape(-1, 3)).reshape(n)
    dentro = v < 0
    # un vertice per cella attraversata: media dei punti dove la superficie taglia gli spigoli
    somma = np.zeros(tuple(n - 1) + (3,))
    quanti = np.zeros(tuple(n - 1))
    for asse in range(3):
        a = [slice(None)] * 3
        b = [slice(None)] * 3
        a[asse] = slice(0, -1)
        b[asse] = slice(1, None)
        taglio = dentro[tuple(a)] != dentro[tuple(b)]
        idx = np.argwhere(taglio)
        va = v[tuple(a)][taglio]
        vb = v[tuple(b)][taglio]
        t = va / (va - vb)
        p = lo + passo * idx.astype(float)
        p[:, asse] += passo * t
        o1, o2 = [x for x in range(3) if x != asse]
        for d1 in (0, -1):
            for d2 in (0, -1):
                c = idx.copy()
                c[:, o1] += d1
                c[:, o2] += d2
                ok = np.all((c >= 0) & (c < n - 1), axis=1)
                np.add.at(somma, tuple(c[ok].T), p[ok])
                np.add.at(quanti, tuple(c[ok].T), 1)
    attive = quanti > 0
    num = -np.ones(attive.shape, int)
    num[attive] = np.arange(attive.sum())
    V = somma[attive] / quanti[attive][:, None]
    T = []
    for asse in range(3):
        a = [slice(None)] * 3
        b = [slice(None)] * 3
        a[asse] = slice(0, -1)
        b[asse] = slice(1, None)
        taglio = dentro[tuple(a)] != dentro[tuple(b)]
        o1, o2 = (asse + 1) % 3, (asse + 2) % 3
        for i in np.argwhere(taglio):
            if i[o1] == 0 or i[o2] == 0 or i[o1] >= n[o1] - 1 or i[o2] >= n[o2] - 1:
                continue
            q = []
            for d1, d2 in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
                c = i.copy()
                c[o1] += d1
                c[o2] += d2
                q.append(num[tuple(c)])
            if not dentro[tuple(i)]:
                q = q[::-1]
            T += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
    T = np.array(T)
    # due passi di lisciatura, poi i vertici tornano sulla superficie e le normali vengono dal campo (più lisce)
    for _ in range(2):
        adi = np.zeros_like(V)
        c = np.zeros(len(V))
        for j in range(3):
            for o in (1, 2):
                np.add.at(adi, T[:, j], V[T[:, (j + o) % 3]])
                np.add.at(c, T[:, j], 1)
        V = 0.5 * V + 0.5 * adi / c[:, None]
        e = passo * 0.3
        N = np.stack([campo(V + np.eye(3)[i] * e) - campo(V - np.eye(3)[i] * e) for i in range(3)], 1)
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        V -= N * campo(V)[:, None]
    return V, N, T


def rumore(p, f, seme=1):
    r = np.random.RandomState(seme).rand(32, 32, 32)
    q = p * f
    i = np.floor(q).astype(int)
    t = q - i
    t = t * t * (3 - 2 * t)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (t[:, 0] if dx else 1 - t[:, 0]) * (t[:, 1] if dy else 1 - t[:, 1]) * (t[:, 2] if dz else 1 - t[:, 2])
                out = out + w * r[(i[:, 0] + dx) % 32, (i[:, 1] + dy) % 32, (i[:, 2] + dz) % 32]
    return out


# ------------------------------------------------------------ colori
def rgb(r, g, b):
    # colori in sRGB: il renderer Compatibility legge così il colore dei vertici
    return np.array([r, g, b], float) / 255.0


def tinta(V, colore):
    return np.tile(colore, (len(V), 1))


def sfuma(c, colore, m):
    return c + (colore - c) * np.clip(m, 0, 1)[:, None]


def vicino(V, c, r, bordo=0.02, s=(1, 1, 1)):
    return np.clip((r - np.linalg.norm((V - np.array(c)) / np.array(s), axis=1)) / bordo + 0.5, 0, 1)


# ------------------------------------------------------------ animale
class Animale:
    leggera = False  # la versione per la qualità leggera: superfici grandi più rade, meno ciuffi, occhi più semplici

    def __init__(s, grana=1.0, sigma=0.035):
        s.ossa = []  # (nome, padre, posizione)
        s.pezzi = []
        s.grana = grana  # più grande = maglia più rada (tetto dei triangoli)
        s.sigma = sigma  # quanto i pesi delle ossa si mescolano
        s.caso = np.random.RandomState(5)

    def osso(s, nome, padre, pos):
        s.ossa.append((nome, padre, np.array(pos, float)))

    def indice(s, nome):
        return [o[0] for o in s.ossa].index(nome)

    def _finito(s, V, N, C, T, J, P, tipo, flusso=0.0, uv=None, uv2=None):
        C = np.concatenate([C, np.full((len(V), 1), tipo)], 1) if C.shape[1] == 3 else C
        f = flusso(V) if callable(flusso) else np.full(len(V), float(flusso))
        d = {"V": V, "N": N, "C": C, "T": T, "J": J, "P": P,
             "UV": V[:, :2].copy() if uv is None else uv,
             "UV2": np.stack([V[:, 2], f], 1) if uv2 is None else uv2}
        s.pezzi.append(d)
        return d

    def _rigido(s, n, osso):
        J = np.zeros((n, 4), int)
        J[:, 0] = s.indice(osso)
        P = np.zeros((n, 4))
        P[:, 0] = 1.0
        return J, P

    def pezzo(s, prim, passo, colora, k=0.04, tipo=PELO, flusso=0.0, arruffa=(0.0, 0.0)):
        """Una superficie implicita: prim = [(primitiva, osso)]; colora(V, N) → colori; arruffa = (ampiezza, frequenza)"""
        # solo le superfici larghe si diradano molto: cresta, dita e orecchie sparirebbero nelle maglie della rete
        if passo > 0.009:
            # oltre i 5 cm le zampe sottili dell'asino si spezzano: la leggera non va mai più in là
            passo = min(passo * s.grana * (1.2 if s.leggera else 1.0), 0.052)
        else:
            passo *= min(s.grana * (1.25 if s.leggera else 1.0), 1.75 if s.leggera else 1.55)
        V, N, T = maglia([p[0] for p in prim], passo, k)
        D = np.stack([p[0][0](V) for p in prim], 1)
        W = np.exp(-(D - D.min(1, keepdims=True)) / s.sigma)
        per_osso = np.zeros((len(V), len(s.ossa)))
        for c, p in enumerate(prim):
            i = s.indice(p[1])
            per_osso[:, i] = np.maximum(per_osso[:, i], W[:, c])
        J = np.argsort(-per_osso, axis=1)[:, :4]
        if J.shape[1] < 4:
            J = np.pad(J, ((0, 0), (0, 4 - J.shape[1])))
        P = np.take_along_axis(per_osso, J, 1)
        P /= P.sum(1, keepdims=True)
        if arruffa[0] > 0:
            V = V + N * ((rumore(V, arruffa[1], 7) - 0.5) * 2 * arruffa[0])[:, None]
        return s._finito(V, N, colora(V, N), T, J, P, tipo, flusso)

    def occhio(s, centro, raggio, verso, osso, iride, pupilla=0.0):
        """La calotta dell'occhio; UV = coordinate sul disco (pupilla e riflesso li fa lo shader),
        pupilla: 0 tonda, 1 a fessura verticale (gatto), 2 orizzontale (asino)"""
        d = unit(verso)
        r = unit(np.cross((0, 1, 0), d))
        u = np.cross(d, r)
        anelli, spicchi = (5, 11) if s.leggera else (7, 16)
        V, N, UV = [], [], []
        for i in range(anelli + 1):
            a = np.radians(105) * i / anelli
            for j in range(spicchi):
                b = 2 * np.pi * j / spicchi
                n = r * np.sin(a) * np.cos(b) + u * np.sin(a) * np.sin(b) + d * np.cos(a)
                N.append(n)
                V.append(np.array(centro) + n * raggio)
                UV.append((np.sin(a) * np.cos(b) / 0.94, np.sin(a) * np.sin(b) / 0.94) if a < np.pi / 2
                          else (np.cos(b) * 1.1, np.sin(b) * 1.1))
        T = []
        for i in range(anelli):
            for j in range(spicchi):
                a, b = i * spicchi + j, (i + 1) * spicchi + j
                c, e = (i + 1) * spicchi + (j + 1) % spicchi, i * spicchi + (j + 1) % spicchi
                if i > 0:
                    T.append((a, c, e))
                T.append((a, b, c))
        V = np.array(V)
        J, P = s._rigido(len(V), osso)
        uv2 = np.full((len(V), 2), 0.0)
        uv2[:, 0] = pupilla
        return s._finito(V, np.array(N), tinta(V, iride), np.array(T), J, P, OCCHIO, uv=np.array(UV), uv2=uv2)

    def filo(s, punti, raggi, osso, colore, tipo=NUDO, lati=3):
        """Un tubicino (baffi, ciglia, taglio della bocca): punti del percorso e raggio a ogni punto"""
        punti = np.array(punti, float)
        V, N, T = [], [], []
        for i, p in enumerate(punti):
            t = unit(punti[min(i + 1, len(punti) - 1)] - punti[max(i - 1, 0)])
            a = unit(np.cross(t, (0, 1, 0) if abs(t[1]) < 0.9 else (1, 0, 0)))
            b = np.cross(t, a)
            for j in range(lati):
                an = 2 * np.pi * j / lati
                n = a * np.cos(an) + b * np.sin(an)
                V.append(p + n * raggi[i])
                N.append(n)
        for i in range(len(punti) - 1):
            for j in range(lati):
                a, b = i * lati + j, i * lati + (j + 1) % lati
                c, d = a + lati, b + lati
                T += [(a, b, d), (a, d, c)]
        V = np.array(V)
        J, P = s._rigido(len(V), osso)
        return s._finito(V, np.array(N), tinta(V, colore), np.array(T), J, P, tipo)

    def penna(s, base, punta, largo, faccia, osso, colore, tipo=PIUME, punta_colore=None):
        """Una penna (o una foglia di pelo): lama appuntita a due facce, un po' bombata lungo il rachide"""
        base, punta = np.array(base, float), np.array(punta, float)
        d = punta - base
        n = unit(faccia - unit(d) * np.dot(faccia, unit(d)))
        lato = unit(np.cross(d, n))
        V, N, C, T = [], [], [], []
        passi = [(0.0, 0.35), (0.25, 0.85), (0.55, 1.0), (0.82, 0.7), (1.0, 0.06)]
        for t, w in passi:
            c = base + d * t + n * np.sin(np.pi * t) * largo * 0.25
            col = colore if punta_colore is None else colore + (punta_colore - colore) * t * t
            for m, giu in ((-1, 0.0), (0, 1.0), (1, 0.0)):
                V.append(c + lato * m * largo * w * 0.5 + n * giu * largo * 0.18 * w)
                N.append(unit(n + lato * m * 0.45))
                C.append(col * (1.0 if m == 0 else 0.9))
        quanti = len(V)
        for davanti in (True, False):
            base_i = 0 if davanti else quanti
            for i in range(len(passi) - 1):
                for m in range(2):
                    a, b = base_i + i * 3 + m, base_i + i * 3 + m + 1
                    c, e = a + 3, b + 3
                    T += [(a, b, e), (a, e, c)] if davanti else [(a, e, b), (a, c, e)]
        V = np.array(V + V)
        N = np.array(N + [-x for x in N])
        C = np.array(C + [x * 0.82 for x in C])
        J, P = s._rigido(len(V), osso)
        return s._finito(V, N, C, np.array(T), J, P, tipo)

    def ciuffi(s, pezzo, quanti, lungo, largo, verso, dove=None, alza=0.35, chiaro=0.12):
        """Peli che escono dalla sagoma: triangolini sparsi sulla superficie di un pezzo, stesso colore e stesse ossa.
        verso(p, n) → direzione del pelo; dove(V) → peso 0..1 di dove nascono"""
        V, N, C, J, P, T = (pezzo[k] for k in ("V", "N", "C", "J", "P", "T"))
        if s.leggera:
            quanti, lungo, largo = quanti * 2 // 5, lungo, largo * 1.5  # meno ciuffi, più larghi: la sagoma resta
        aree = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1)
        if dove is not None:
            aree = aree * np.clip(dove((V[T[:, 0]] + V[T[:, 1]] + V[T[:, 2]]) / 3), 0, 1)
        scelti = s.caso.choice(len(T), quanti, p=aree / aree.sum())
        fv, fn, fc, fj, fp, ft, fuv2 = [], [], [], [], [], [], []
        for q, t in enumerate(scelti):
            a, b = sorted(s.caso.rand(2))
            w = np.array([a, b - a, 1 - b])
            p, n, col = w @ V[T[t]], unit(w @ N[T[t]]), w @ C[T[t]]
            d = np.array(verso(p, n), float)
            d = unit(unit(d - n * np.dot(d, n)) + n * alza)
            lato = unit(np.cross(d, n)) * largo * 0.5
            l = lungo * (0.6 + 0.8 * s.caso.rand())
            col = col.copy()
            col[:3] = np.clip(col[:3] * (1.0 + (s.caso.rand() - 0.35) * 2 * chiaro), 0, 1)
            radice = p - n * 0.001
            fv += [radice - lato, radice + lato, radice + d * l]
            fn += [n, n, n]
            fc += [col, col, col]
            piu_vicino = T[t][int(np.argmax(w))]
            fj += [J[piu_vicino]] * 3
            fp += [P[piu_vicino]] * 3
            i = q * 3
            ft += [(i, i + 1, i + 2), (i, i + 2, i + 1)]
        fv = np.array(fv)
        uv2 = np.stack([fv[:, 2], np.full(len(fv), pezzo["UV2"][0, 1])], 1)
        return s._finito(fv, np.array(fn), np.array(fc), np.array(ft), np.array(fj), np.array(fp), PELO, uv2=uv2)

    def tutto(s):
        """Un disegno solo per animale: tutti i pezzi in una superficie"""
        base = 0
        T = []
        for p in s.pezzi:
            T.append(p["T"] + base)
            base += len(p["V"])
        fuori = {k: np.concatenate([p[k] for p in s.pezzi]) for k in ("V", "N", "C", "UV", "UV2", "J", "P")}
        fuori["T"] = np.concatenate(T)
        return fuori
