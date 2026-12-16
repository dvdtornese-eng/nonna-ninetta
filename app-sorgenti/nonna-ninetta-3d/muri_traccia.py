"""6 · Toglie dalla masseria i muretti a secco Meshy (blocchi deformi, con punte), l'orlo del plastico, la costa e i
pezzi rimasti del pozzo vecchio, e le schegge isolate: restano le case. Ricava anche il tracciato dei muri vecchi
(muri.png, per confronto: i muri nuovi seguono disegno.json, ridisegnato su questo tracciato).

  run.sh muri_traccia.py -- <cartella di lavoro>

Legge masseria-edifici.blend e suolo.npz, scrive masseria-edifici-pulita.blend (solo case, scale, portale),
muri.json (tracciati: polilinee [x, z, altezza] in coordinate del gioco) e muri.png (controllo).
"""
import bpy, bmesh, os, sys, json
import numpy as np
from scipy import ndimage
from skimage.morphology import skeletonize
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
lav = argomenti()[0]
bpy.ops.wm.open_mainfile(filepath=os.path.join(lav, "masseria-edifici.blend"))
ob = [o for o in bpy.data.objects if o.type == "MESH"][0]; me = ob.data
S = np.load(os.path.join(lav, "suolo.npz")); G = S["G"]; x0 = float(S["x0"]); z0 = float(S["z0"]); P = float(S["passo"])
casa = ndimage.binary_dilation(S["casa"] & ~S["imp"], iterations=3)      # case, allargate di 1,5 m

n = len(me.polygons); cen = np.zeros(n * 3); me.polygons.foreach_get("center", cen); cen = cen.reshape(-1, 3)
X, Z, Y = cen[:, 0], -cen[:, 1], cen[:, 2]
el = Y - bilineare(G, x0, z0, P, X, Z)
ci = np.clip(((X - x0) / P).round().astype(int), 0, G.shape[1] - 1); ck = np.clip(((Z - z0) / P).round().astype(int), 0, G.shape[0] - 1)
vicino_casa = casa[ck, ci]
muro = (el < 2.6) & ~vicino_casa & (Z < 25.3)
pozzo = (np.hypot(X - 0.5, Z - 1.0) < 4.2) & (el < 2.5)
# fuori dalle case: il bordo del plastico (un orlo sottile), la costa Meshy (la rifà muri.py) e i resti del molo
orlo = (X < -30.6) | (X > 38.6) | (Z < -49.4)
costa = (Z > 25.3) & ~vicino_casa
via = muro | pozzo | (orlo & ~vicino_casa) | costa
print("facce", n, "muri", muro.sum(), "pozzo", pozzo.sum())

# ---- tracciato: le facce dei muri su una griglia di 25 cm, assottigliate a una linea ----
Q = 0.25; NX = int(72 / Q); NZ = int(96 / Q)
m = np.zeros((NZ, NX), bool); hq = np.zeros((NZ, NX))
sel = muro & (el > 0.15)
qi = np.clip(((X[sel] + 32) / Q).astype(int), 0, NX - 1); qk = np.clip(((Z[sel] + 50.5) / Q).astype(int), 0, NZ - 1)
m[qk, qi] = True; np.maximum.at(hq, (qk, qi), el[sel])
m = ndimage.binary_closing(m, iterations=3)
lab, nl = ndimage.label(m)
dim = ndimage.sum(np.ones_like(m), lab, range(1, nl + 1))
m = np.isin(lab, 1 + np.nonzero(dim >= 24)[0])        # macchie sotto 1,5 m² non sono muri
sk = skeletonize(m)
hq = ndimage.maximum_filter(hq, size=7)

# polilinee dallo scheletro: si parte dalle estremità (un solo vicino), poi dai cicli rimasti
vic = lambda k, i: [(k + a, i + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if (a or b) and 0 <= k + a < NZ and 0 <= i + b < NX and sk[k + a, i + b]]
visto = np.zeros_like(sk); linee = []
def segui(k, i):
    pts = [(k, i)]; visto[k, i] = True
    while True:
        nx_ = [p for p in vic(*pts[-1]) if not visto[p]]
        if not nx_: break
        # preferisco il vicino che continua nella stessa direzione
        if len(pts) > 1:
            d0 = np.subtract(pts[-1], pts[-2]); nx_.sort(key=lambda p: -np.dot(np.subtract(p, pts[-1]), d0))
        pts.append(nx_[0]); visto[nx_[0]] = True
    return pts
punti = list(zip(*np.nonzero(sk)))
estremi = [p for p in punti if len(vic(*p)) == 1]
for p in estremi + punti:
    if not visto[p]:
        l = segui(*p)
        if len(l) >= 6: linee.append(l)

def semplifica(pts, eps):
    """Douglas-Peucker."""
    if len(pts) < 3: return pts
    a, b = np.array(pts[0]), np.array(pts[-1]); ab = b - a; L = np.hypot(*ab) or 1e-9
    d = [abs(ab[0] * (p[1] - a[1]) - ab[1] * (p[0] - a[0])) / L for p in pts[1:-1]]
    j = int(np.argmax(d)) + 1
    if d[j - 1] > eps: return semplifica(pts[:j + 1], eps)[:-1] + semplifica(pts[j:], eps)
    return [pts[0], pts[-1]]
out = []
for l in linee:
    xz = [((i + 0.5) * Q - 32, (k + 0.5) * Q - 50.5) for k, i in l]
    xz = semplifica(xz, 0.35)
    h = []
    for x, z in xz:
        k = int((z + 50.5) / Q); i = int((x + 32) / Q); h.append(float(np.clip(hq[min(k, NZ - 1), min(i, NX - 1)], 0.8, 1.6)))
    lung = sum(np.hypot(xz[j + 1][0] - xz[j][0], xz[j + 1][1] - xz[j][1]) for j in range(len(xz) - 1))
    if lung >= 1.5: out.append([[round(x, 2), round(z, 2), round(hh, 2)] for (x, z), hh in zip(xz, h)])
json.dump(out, open(os.path.join(lav, "muri.json"), "w"))
print("muri", len(out), "lunghezza totale", round(sum(sum(np.hypot(a[0] - b[0], a[1] - b[1]) for a, b in zip(l[:-1], l[1:])) for l in out), 1), "m")

from PIL import Image, ImageDraw
im = Image.fromarray(np.dstack([m * 90, sk * 255, m * 40]).astype(np.uint8)).resize((NX * 2, NZ * 2), Image.NEAREST)
dr = ImageDraw.Draw(im)
for l in out:
    dr.line([((x + 32) / Q * 2, (z + 50.5) / Q * 2) for x, z, _ in l], fill=(255, 60, 60), width=3)
im.save(os.path.join(lav, "muri.png"))

# ---- via i muri vecchi, i resti del pozzo e le schegge ----
bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.nonzero(via)[0]], context="FACES")
bm.faces.ensure_lookup_table(); visti = set(); piccole = []
for f in bm.faces:
    if f.index in visti: continue
    isola = []; pila = [f]; visti.add(f.index)
    while pila:
        q = pila.pop(); isola.append(q)
        for e in q.edges:
            for f2 in e.link_faces:
                if f2.index not in visti: visti.add(f2.index); pila.append(f2)
    if sum(q.calc_area() for q in isola) < 2.0: piccole.extend(isola)
bmesh.ops.delete(bm, geom=piccole, context="FACES")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
bm.to_mesh(me); bm.free()
print("schegge tolte", len(piccole), "facce rimaste", len(me.polygons))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(lav, "masseria-edifici-pulita.blend"))
