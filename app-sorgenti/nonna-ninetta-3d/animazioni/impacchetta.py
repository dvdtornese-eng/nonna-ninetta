"""Mette insieme il modello della nonna: maglia, ossa e tessiture restano quelle del modello di partenza; le clip
vecchie che non servono più escono, quelle nuove e gli oggetti di scena entrano.

Le chiavi si diradano (si tengono solo quelle che servono a restare entro una tolleranza) e le rotazioni si scrivono a
16 bit: pochi kB per ogni secondo di animazione, senza decoder da caricare nel gioco.
"""
import numpy as np, json, struct, copy
from nucleo import *

class Pacco:
    def __init__(self, percorso_base):
        self.g, dati = leggi_glb(percorso_base); self.dati = bytes(dati)
        self.nuovi = bytearray()                    # ciò che si aggiunge in coda
        self.g.setdefault("animations", [])
        self.nodo = {n.get("name"): i for i, n in enumerate(self.g["nodes"])}

    # ---- dati nuovi
    def _vista(self, b, target=None):
        b = bytes(b); self.nuovi += b"\0" * (-len(self.nuovi) % 4)
        v = dict(buffer=0, byteOffset=len(self.dati) + (-len(self.dati) % 4) + len(self.nuovi), byteLength=len(b))
        if target: v["target"] = target
        self.nuovi += b; self.g["bufferViews"].append(v); return len(self.g["bufferViews"]) - 1

    def accessor(self, a, tipo, comp=5126, norm=False, minmax=False, target=None):
        a = np.ascontiguousarray(a, {5126: np.float32, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8, 5120: np.int8}[comp])
        acc = dict(bufferView=self._vista(a.tobytes(), target), componentType=comp, count=int(a.shape[0]), type=tipo)
        if norm: acc["normalized"] = True
        if minmax:
            acc["min"] = np.atleast_1d(a.min(axis=0)).tolist(); acc["max"] = np.atleast_1d(a.max(axis=0)).tolist()
        self.g["accessors"].append(acc); return len(self.g["accessors"]) - 1

    # ---- clip
    def togli_clip(self, nomi):
        self.g["animations"] = [a for a in self.g["animations"] if a.get("name") not in nomi]

    def snellisci_clip(self, tieni_traslazione=("mixamorig:Hips",)):
        """delle clip vecchie restano solo le rotazioni (e lo spostamento del bacino): un terzo dei binari da aggiornare"""
        nodi = self.g["nodes"]
        for a in self.g["animations"]:
            a["channels"] = [c for c in a["channels"] if c["target"]["path"] == "rotation" or
                             (c["target"]["path"] == "translation" and nodi[c["target"]["node"]].get("name") in tieni_traslazione)]

    def cuci_anello(self, nome, passate=2, solo_rampa=("Hips", "UpLeg", "Leg", "Foot", "Toe"), volo=None):
        """Chiude il giro di una clip che si ripete (la camminata di Meshy): nel modello l'ultima chiave non è uguale
        alla prima, e a ogni giro braccia e gambe facevano uno scatto (fino a 7 cm alla mano sinistra).

        Busto e braccia: la differenza si spalma su tutto il giro (l'ultima chiave diventa la prima), poi una media
        mobile circolare leggera ([1, 2, 1] / 4, «passate» volte) toglie gli spigoli intorno alla cucitura; l'ampiezza
        del passo cala di circa il 3 %.
        Bacino e gambe («solo_rampa») non hanno la media, che arrotonderebbe l'appoggio. Per le gambe, se «volo» dice
        quando ciascun piede è in aria ({"Left": [(da, a), ...], "Right": [...]}, secondi della clip), la differenza
        si spalma solo mentre quel piede è in aria: durante l'appoggio la gamba gira come nel modello e il piede non
        scivola. La parte di correzione che resta sull'appoggio è divisa a metà fra prima e dopo la cucitura.
        Rende la correzione più grande alla cucitura (gradi per le rotazioni, cm per gli spostamenti)."""
        a = next((x for x in self.g["animations"] if x.get("name") == nome), None)
        if a is None: return None
        tutto = self.dati + b"\0" * (-len(self.dati) % 4) + bytes(self.nuovi)
        rot_max = pos_max = 0.0
        for c in a["channels"]:
            sm = a["samplers"][c["sampler"]]
            t = leggi_accessor(self.g, tutto, sm["input"])[:, 0].astype(float)
            v = leggi_accessor(self.g, tutto, sm["output"]).astype(float)
            n = len(t) - 1
            if n < 4 or c["target"]["path"] not in ("rotation", "translation"): continue
            nodo = self.g["nodes"][c["target"]["node"]].get("name", "")
            rampa = any(k in nodo for k in solo_rampa)
            pas = 0 if rampa else passate
            lato = next((k for k in (volo or {}) if k in nodo), None) if rampa else None
            if lato:
                # peso di ogni tratto fra due chiavi: 1 se il piede è in aria a entrambe, 0,5 a cavallo, 0 in appoggio
                aria = np.array([any(da - 1e-3 <= x <= a_ + 1e-3 for da, a_ in volo[lato]) for x in t])
                w = (aria[:-1].astype(float) + aria[1:]) / 2 * np.diff(t)
                u = np.concatenate([[0.0], np.cumsum(w)]) / w.sum()
                terra = ~aria[:-1]
                cc = float(u[:-1][terra].mean()) if terra.any() else 0.0
            else:
                u = (t - t[0]) / (t[-1] - t[0]); cc = 0.5 if rampa else 0.0
            if c["target"]["path"] == "rotation":
                v = np.array([qn(q) for q in v])
                for i in range(1, len(v)):
                    if np.dot(v[i], v[i - 1]) < 0: v[i] = -v[i]
                d = qmul(v[0], qinv(v[-1])); rot_max = max(rot_max, 2 * np.degrees(np.arccos(min(1.0, abs(d[3])))))
                v = np.array([qn(qmul(qslerp(np.array([0.0, 0, 0, 1]), d, ui - cc), q)) for ui, q in zip(u, v)])
                ciclo = v[:n]
                for _ in range(pas):
                    ciclo = np.array([qn(ciclo[i - 1] + 2 * ciclo[i] + ciclo[(i + 1) % n]) for i in range(n)])
                v = np.vstack([ciclo, ciclo[:1]])
                out = self.accessor(np.round(v * 32767).astype(np.int16), "VEC4", 5122, norm=True)
            else:
                d = v[0] - v[-1]; pos_max = max(pos_max, 100 * float(np.linalg.norm(d)))
                v = v + (u - cc)[:, None] * d
                ciclo = v[:n]
                for _ in range(pas): ciclo = (np.roll(ciclo, 1, 0) + 2 * ciclo + np.roll(ciclo, -1, 0)) / 4
                v = np.vstack([ciclo, ciclo[:1]])
                out = self.accessor(v, "VEC3")
            sm["output"] = out
        return round(rot_max, 2), round(pos_max, 2)

    def aggiungi_clip(self, cotta, tol_rot=0.2, tol_pos=0.0006, salta=("4", "_End", "headfront"), solo=None):
        """tol_rot: gradi, uno per tutte le ossa oppure {osso: gradi} (vedi tolleranze())"""
        g = self.g; canali, camp = [], []
        tempi = {}
        def tempo(idx):
            k = tuple(idx)
            if k not in tempi: tempi[k] = self.accessor(cotta["t"][list(idx)], "SCALAR", minmax=True)
            return tempi[k]
        def canale(nodo, path, valori, idx, quat):
            v = valori[list(idx)]
            if quat:
                out = self.accessor(np.round(v / np.linalg.norm(v, axis=1, keepdims=True) * 32767).astype(np.int16), "VEC4", 5122, norm=True)
            else:
                out = self.accessor(v, "VEC3")
            camp.append(dict(input=tempo(idx), output=out, interpolation="LINEAR"))
            canali.append(dict(sampler=len(camp) - 1, target=dict(node=nodo, path=path)))
        for nome, q in cotta["ossa"].items():
            if nome.endswith(salta): continue
            if solo is not None and not nome.startswith(tuple(solo)): continue
            tr = tol_rot.get(nome, 0.2) if isinstance(tol_rot, dict) else tol_rot
            canale(self.nodo["mixamorig:" + nome], "rotation", q, dirada_rot(q, tr), True)
        if solo is None: canale(self.nodo["mixamorig:Hips"], "translation", cotta["bacino"], dirada_vec(cotta["bacino"], tol_pos), False)
        for nome, (p, q, s) in cotta["oggetti"].items():
            if nome not in self.nodo: raise KeyError("oggetto di scena senza nodo: " + nome)
            n = self.nodo[nome]
            ip = dirada_vec(p, tol_pos); iq = dirada_rot(q, 0.2 if isinstance(tol_rot, dict) else tol_rot); isc = dirada_vec(s, 0.002)
            if len(ip) > 2 or np.abs(p[0] - np.array(g["nodes"][n].get("translation", [0, 0, 0]))).max() > 1e-5: canale(n, "translation", p, ip, False)
            if len(iq) > 2 or np.abs(np.abs(np.dot(q[0], g["nodes"][n].get("rotation", [0, 0, 0, 1]))) - 1) > 1e-6: canale(n, "rotation", q, iq, True)
            if len(isc) > 2 or np.abs(s[0] - np.array(g["nodes"][n].get("scale", [1, 1, 1]))).max() > 1e-5: canale(n, "scale", s, isc, False)
        g["animations"].append(dict(name=cotta["nome"], channels=canali, samplers=camp))
        return sum(g["accessors"][c["input"]]["count"] for c in camp)

    # ---- nodi e maglie degli oggetti di scena
    def aggiungi_nodo(self, nome, padre=None, pos=None, rot=None, scala=None, mesh=None):
        n = dict(name=nome)
        if pos is not None: n["translation"] = [float(x) for x in pos]
        if rot is not None: n["rotation"] = [float(x) for x in rot]
        if scala is not None: n["scale"] = [float(x) for x in np.broadcast_to(np.asarray(scala, float), (3,))]
        if mesh is not None: n["mesh"] = mesh
        g = self.g; g["nodes"].append(n); i = len(g["nodes"]) - 1; self.nodo[nome] = i
        if padre is None: g["scenes"][0]["nodes"].append(i)
        else: g["nodes"][self.nodo[padre]].setdefault("children", []).append(i)
        return i

    def importa_oggetti(self, percorso):
        """porta dentro maglie, materiali e tessiture di un altro GLB (gli oggetti fatti con Blender).
        Rende {nome_del_nodo: indice della maglia}: i nodi poi si creano con aggiungi_nodo."""
        g2, d2 = leggi_glb(percorso); g = self.g
        mv = {}
        def vista(i):
            if i not in mv:
                v = g2["bufferViews"][i]; o = v.get("byteOffset", 0)
                j = self._vista(d2[o:o + v["byteLength"]], v.get("target"))
                if "byteStride" in v: g["bufferViews"][j]["byteStride"] = v["byteStride"]
                mv[i] = j
            return mv[i]
        ma = {}
        def acc(i):
            if i not in ma:
                a = dict(g2["accessors"][i]); a["bufferView"] = vista(a["bufferView"]); g["accessors"].append(a); ma[i] = len(g["accessors"]) - 1
            return ma[i]
        g.setdefault("images", []); g.setdefault("textures", []); g.setdefault("samplers", []); g.setdefault("materials", [])
        mi, mt, ms, mm = {}, {}, {}, {}
        def tex(i):
            if i not in mt:
                t = copy.deepcopy(g2["textures"][i])
                def img(k):
                    if k not in mi:
                        im = dict(g2["images"][k]); im["bufferView"] = vista(im["bufferView"]); g["images"].append(im); mi[k] = len(g["images"]) - 1
                    return mi[k]
                if "source" in t: t["source"] = img(t["source"])
                for e in t.get("extensions", {}).values():
                    if "source" in e: e["source"] = img(e["source"])
                if "sampler" in t:
                    k = t["sampler"]
                    if k not in ms: g["samplers"].append(g2["samplers"][k]); ms[k] = len(g["samplers"]) - 1
                    t["sampler"] = ms[k]
                g["textures"].append(t); mt[i] = len(g["textures"]) - 1
            return mt[i]
        def mat(i):
            if i not in mm:
                m = copy.deepcopy(g2["materials"][i])
                def gira(d):
                    for k, v in d.items():
                        if isinstance(v, dict):
                            if "index" in v and k.lower().endswith("texture"): v["index"] = tex(v["index"])
                            else: gira(v)
                gira(m); g["materials"].append(m); mm[i] = len(g["materials"]) - 1
            return mm[i]
        out = {}
        for n in g2["nodes"]:
            if "mesh" not in n: continue
            me = copy.deepcopy(g2["meshes"][n["mesh"]])
            for pr in me["primitives"]:
                pr["attributes"] = {k: acc(v) for k, v in pr["attributes"].items()}
                if "indices" in pr: pr["indices"] = acc(pr["indices"])
                if "material" in pr: pr["material"] = mat(pr["material"])
            g["meshes"].append(me); out[n["name"]] = len(g["meshes"]) - 1
        for e in g2.get("extensionsUsed", []):
            if e not in g.setdefault("extensionsUsed", []): g["extensionsUsed"].append(e)
        return out

    # ---- scrittura: si buttano le viste che nessuno usa più e si ricompatta
    def scrivi(self, percorso):
        g = self.g; tutto = self.dati + b"\0" * (-len(self.dati) % 4) + bytes(self.nuovi)
        usa_acc = set()
        for m in g["meshes"]:
            for pr in m["primitives"]:
                usa_acc.update(pr["attributes"].values())
                if "indices" in pr: usa_acc.add(pr["indices"])
                for t in pr.get("targets", []): usa_acc.update(t.values())
        for s in g.get("skins", []):
            if "inverseBindMatrices" in s: usa_acc.add(s["inverseBindMatrices"])
        for a in g["animations"]:
            usati = sorted({c["sampler"] for c in a["channels"]}); rim = {v: k for k, v in enumerate(usati)}
            a["samplers"] = [a["samplers"][k] for k in usati]
            for c in a["channels"]: c["sampler"] = rim[c["sampler"]]
            for s in a["samplers"]: usa_acc.update((s["input"], s["output"]))
        ord_acc = sorted(usa_acc); ma = {v: k for k, v in enumerate(ord_acc)}
        usa_v = {g["accessors"][i]["bufferView"] for i in ord_acc} | {im["bufferView"] for im in g.get("images", []) if "bufferView" in im}
        ord_v = sorted(usa_v); mv = {v: k for k, v in enumerate(ord_v)}
        nuovo = bytearray(); viste = []
        for i in ord_v:
            v = dict(g["bufferViews"][i]); o = v.get("byteOffset", 0)
            nuovo += b"\0" * (-len(nuovo) % 4); v["byteOffset"] = len(nuovo); nuovo += tutto[o:o + v["byteLength"]]; viste.append(v)
        accs = []
        for i in ord_acc:
            a = dict(g["accessors"][i]); a["bufferView"] = mv[a["bufferView"]]; accs.append(a)
        for m in g["meshes"]:
            for pr in m["primitives"]:
                pr["attributes"] = {k: ma[v] for k, v in pr["attributes"].items()}
                if "indices" in pr: pr["indices"] = ma[pr["indices"]]
        for s in g.get("skins", []):
            if "inverseBindMatrices" in s: s["inverseBindMatrices"] = ma[s["inverseBindMatrices"]]
        for a in g["animations"]:
            for s in a["samplers"]: s["input"] = ma[s["input"]]; s["output"] = ma[s["output"]]
        for im in g.get("images", []):
            if "bufferView" in im: im["bufferView"] = mv[im["bufferView"]]
        g["accessors"] = accs; g["bufferViews"] = viste; g["buffers"] = [dict(byteLength=len(nuovo))]
        scrivi_glb(percorso, g, nuovo)
        self.dati = bytes(nuovo); self.nuovi = bytearray()
        return len(nuovo)

# ------------------------------------------------------------------ diradare le chiavi
def _dirada(n, errore, tol):
    """tiene il minimo di chiavi perché l'interpolazione lineare resti entro tol (ricerca golosa, sempre primo e ultimo)"""
    tieni = [0]; a = 0
    while a < n - 1:
        b = a + 1
        # allungo il tratto finché regge
        passo = 1
        while b + passo < n and errore(a, b + passo) <= tol: b += passo; passo *= 2
        while passo > 1:
            passo //= 2
            if b + passo < n and errore(a, b + passo) <= tol: b += passo
        tieni.append(b); a = b
    return tieni

def tolleranze(rig, mm=0.5, minimo=0.03, massimo=1.0):
    """quanto può sbagliare la rotazione di ogni osso (gradi) perché la punta più lontana che porta (dita, testa,
    piede) non si sposti più di mm millimetri. Con 0,2 gradi per tutte, l'errore delle otto ossa fra il bacino e
    la mano si sommava fino a un paio di centimetri, con chiavi in tempi diversi: la mano tremava proprio dove si
    muove piano (al pozzo, sulla corda). Il bacino e la schiena ora tengono molte più chiavi, le dita meno."""
    out = {}
    for nome in rig.ordine:
        giu, lontano = [nome], 0.0
        while giu:
            o = giu.pop(); lontano = max(lontano, float(np.linalg.norm(rig.PW[o] - rig.PW[nome]))); giu += rig.figli[o]
        lontano = max(lontano, 0.03) + (0.18 if nome.endswith(("Head", "Neck")) else 0.0)   # il viso sta davanti al collo
        out[nome] = float(np.clip(np.degrees(mm / 1000 / lontano), minimo, massimo))
    return out

def dirada_vec(v, tol):
    v = np.asarray(v, float); n = len(v)
    if np.abs(v - v[0]).max() < tol * 0.5: return [0, n - 1]
    def err(a, b):
        if b - a < 2: return 0.0
        u = (np.arange(a + 1, b) - a)[:, None] / (b - a)
        return np.abs(v[a + 1:b] - (v[a] + (v[b] - v[a]) * u)).max()
    return _dirada(n, err, tol)

def dirada_rot(q, tol_gradi):
    q = np.asarray(q, float); n = len(q); tol = np.sin(tol_gradi * np.pi / 360)        # |Δq| ≈ sin(angolo/2)
    if np.abs(q - q[0]).max() < tol * 0.5: return [0, n - 1]
    def err(a, b):
        if b - a < 2: return 0.0
        u = (np.arange(a + 1, b) - a)[:, None] / (b - a)
        m = q[a] + (q[b] - q[a]) * u; m /= np.linalg.norm(m, axis=1, keepdims=True)
        return np.linalg.norm(q[a + 1:b] - m, axis=1).max()
    return _dirada(n, err, tol)
