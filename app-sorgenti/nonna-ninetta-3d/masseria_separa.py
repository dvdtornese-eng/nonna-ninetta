"""1 · Separa la masseria Meshy: tiene case, muri, scale e scogliera; toglie terreno, alberi, viti, pozzo e mare,
che il gioco ridisegna meglio (terreno nuovo, ulivi, viti, pozzo modellato, mare animato).

  python run.sh masseria_separa.py -- <masseria.glb> <masseria-altezze.json> <cartella di uscita>

Scrive: masseria-edifici.blend (solo ciò che resta, già in metri e coordinate del gioco), suolo.npz (quota del
suolo senza case e piante, ogni 50 cm), suolo-colore.png (colore del terreno visto dall'alto) e classi.png (controllo).
"""
import bpy, bmesh, os, sys
import numpy as np
from mathutils import Matrix
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *

src, alt, out = argomenti()[:3]
os.makedirs(out, exist_ok=True)
pulisci()
ob = [o for o in importa(src) if o.type == "MESH"][0]
ob.matrix_world = Matrix.Translation((4, 2.5, 3.9)) @ Matrix.Scale(50, 4) @ ob.matrix_world  # conserva la scala della quantizzazione
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
print("uv dequantizzate", dequantizza_uv(ob))

# ---- quota del suolo: tolgo dalla mappa delle altezze tutto ciò che sporge (case, alberi, viti, muri) ----
d, H = leggi_altezze(alt)
x0, z0, P = d["x0"], d["z0"], d["passo"]
terra = ~np.isnan(H) & (np.nan_to_num(H, nan=-9) > -1.2)
Hl = np.where(terra, np.nan_to_num(H, nan=99), 99.0)
L = ndimage.minimum_filter(Hl, size=15)
sporge = terra & (((Hl - L) > 0.45) | (Hl > 3.0))
ok = terra & ~sporge
iz, ix = np.nonzero(ok)
from scipy.interpolate import griddata
gz, gx = np.mgrid[0:H.shape[0], 0:H.shape[1]]
G = griddata((iz, ix), Hl[ok], (gz, gx), method="linear")
Gn = griddata((iz, ix), Hl[ok], (gz, gx), method="nearest")
G = np.where(np.isnan(G), Gn, G)
G = ndimage.gaussian_filter(G, 1.2)

# ---- dati delle facce ----
n = len(me.polygons)
cen = np.zeros(n * 3); nor = np.zeros(n * 3); area = np.zeros(n)
me.polygons.foreach_get("center", cen); me.polygons.foreach_get("normal", nor); me.polygons.foreach_get("area", area)
cen = cen.reshape(-1, 3); nor = nor.reshape(-1, 3)
X, Z, Y = cen[:, 0], -cen[:, 1], cen[:, 2]
uv = np.zeros(len(me.loops) * 2); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
ls = np.zeros(n, int); me.polygons.foreach_get("loop_start", ls); lt = np.zeros(n, int); me.polygons.foreach_get("loop_total", lt)
uvc = np.add.reduceat(uv, ls) / lt[:, None]
img = [n_.image for n_ in me.materials[0].node_tree.nodes if n_.type == "TEX_IMAGE"][0]
W_, H_ = img.size; px = np.zeros(W_ * H_ * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(H_, W_, 4)
cu = np.clip((uvc[:, 0] % 1) * W_, 0, W_ - 1).astype(int); cv = np.clip((uvc[:, 1] % 1) * H_, 0, H_ - 1).astype(int)
rgb = px[cv, cu, :3]
r, g, b = rgb[:, 0], rgb[:, 1], rgb[:, 2]
suolo = bilineare(G, x0, z0, P, X, Z)
elev = Y - suolo

mare = (b > r + 0.08) & (Y < -1.0)
# fondo e fianchi del plastico (sotto terra): il fondo guarda in giù, i fianchi stanno sul bordo
xs = (X - x0) ; xe = (x0 + (G.shape[1] - 1) * P) - X; zs = Z - z0
fondo = ((nor[:, 2] < -0.3) & (Y < -0.5)) | (((xs < 0.8) | (xe < 0.8) | (zs < 0.8)) & (Y < 0.05) & (np.abs(nor[:, 2]) < 0.5))
verde = (g > r * 1.03) & (g > b * 1.12) & (elev > 0.1)
# impronta delle piante: dove ci sono facce verdi, anche tronchi e rami (marroni) vanno via
imp = np.zeros_like(G, bool)
fi = np.clip(((X[verde] - x0) / P).astype(int), 0, G.shape[1] - 1); fk = np.clip(((Z[verde] - z0) / P).astype(int), 0, G.shape[0] - 1)
imp[fk, fi] = True; imp = ndimage.binary_closing(imp, iterations=2); imp = ndimage.binary_dilation(imp, iterations=2)
ci = np.clip(((X - x0) / P).astype(int), 0, G.shape[1] - 1); ck = np.clip(((Z - z0) / P).astype(int), 0, G.shape[0] - 1)
casa = ndimage.binary_dilation(Hl > 4.5, iterations=1) & ~imp
pianta = verde | (imp[ck, ci] & (elev > 0.08) & ~casa[ck, ci] & (Y < 13))
suolo_f = (nor[:, 2] > 0.55) & (np.abs(elev) < 0.32)
pozzo = ((np.hypot(X - 0, Z - 1.5) < 2.7) & (elev < 3.5)) | ((np.hypot(X - 0, Z - 1.5) < 3.4) & (elev < 1.0))
via = mare | fondo | pianta | suolo_f | pozzo
# immagine di controllo: ogni faccia nel suo punto, colorata per classe (rosso piante, blu mare, giallo suolo, viola pozzo)
from PIL import Image
S = 8; im = np.zeros((int(96 * S), int(72 * S), 3), np.uint8)
pi = np.clip(((X + 32) * S).astype(int), 0, im.shape[1] - 1); pk = np.clip(((Z + 50.5) * S).astype(int), 0, im.shape[0] - 1)
col = (np.clip(rgb, 0, 1) * 255).astype(np.uint8)
im2 = im.copy(); im2[pk, pi] = col
col = col.copy(); col[pianta] = (255, 0, 0); col[mare] = (0, 0, 255); col[suolo_f] = (255, 255, 0); col[pozzo] = (255, 0, 255)
im[pk, pi] = col
Image.fromarray(np.concatenate([im2, im], 1)).save(os.path.join(out, "classi.png"))
for nome, m in (("case", Y > 5), ("tutte", Y > -9)):
    print(nome, "r g b medi", rgb[m].mean(0).round(3), "g/r", np.percentile(g[m] / np.maximum(r[m], 1e-3), [10, 50, 90]).round(3))
print("facce", n, "mare", mare.sum(), "fondo", fondo.sum(), "piante", pianta.sum(), "suolo", suolo_f.sum(), "pozzo", pozzo.sum(), "restano", (~via).sum())

# ---- dove stavano le piante Meshy: macchie verdi (ogni 25 cm) → ulivi, viti e vasi da ridisegnare ----
import json
Q = 0.25; nxq = int(72 / Q); nzq = int(96 / Q)
fv = verde | (pianta & (elev > 0.3))
qi = np.clip(((X[fv] + 32) / Q).astype(int), 0, nxq - 1); qk = np.clip(((Z[fv] + 50.5) / Q).astype(int), 0, nzq - 1)
mq = np.zeros((nzq, nxq), bool); mq[qk, qi] = True; mq = ndimage.binary_closing(mq, iterations=1)
lab, nl = ndimage.label(mq)
hq = np.zeros((nzq, nxq)); np.maximum.at(hq, (qk, qi), elev[fv])
piante = []
for j, sl in enumerate(ndimage.find_objects(lab), 1):
    m = lab[sl] == j; a = m.sum() * Q * Q
    if a < 0.05: continue
    kk, ii = np.nonzero(m); cz = (kk.mean() + sl[0].start + .5) * Q - 50.5; cx = (ii.mean() + sl[1].start + .5) * Q - 32
    r = float(np.sqrt(a / np.pi)); h = float(hq[sl][m].max())
    vigna = (-30 <= cx <= -1.5 and 5 <= cz <= 22.5) or (16.5 <= cx <= 37 and 4 <= cz <= 22.5)
    tipo = "albero" if r > 1.1 else ("vite" if vigna else "vaso")
    piante.append(dict(tipo=tipo, x=round(float(cx), 2), z=round(float(cz), 2), r=round(r, 2), h=round(h, 2)))
json.dump(piante, open(os.path.join(out, "piante.json"), "w"), indent=0)
from collections import Counter
print("piante", Counter(p["tipo"] for p in piante))

# ---- colore del suolo visto dall'alto (prima di togliere le facce): solo facce di suolo ----
np.savez_compressed(os.path.join(out, "suolo.npz"), G=G, terra=terra, x0=x0, z0=z0, passo=P, imp=imp, casa=(Hl > 4.5) & terra)

# le facce del suolo (e quelle sotto le piante, che si vedono dall'alto) servono per il colore del terreno nuovo
def tieni_solo(maschera, nome):
    o2 = ob.copy(); o2.data = ob.data.copy(); o2.name = nome; bpy.context.scene.collection.objects.link(o2)
    bm = bmesh.new(); bm.from_mesh(o2.data); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.nonzero(~maschera)[0]], context="FACES"); bm.to_mesh(o2.data); bm.free()
    return o2
suo = tieni_solo(suolo_f | ((nor[:, 2] > 0.3) & (elev < 0.6) & ~mare & ~fondo), "suolo")
bpy.ops.object.select_all(action="DESELECT"); suo.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "masseria-suolo.blend"))
bpy.data.objects.remove(suo)

bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.nonzero(via)[0]], context="FACES")
# isole piccole rimaste (pezzi di foglie e tronchi)
bm.faces.ensure_lookup_table(); visti = set(); piccole = []
for f in bm.faces:
    if f.index in visti: continue
    isola = []; pila = [f]; visti.add(f.index)
    while pila:
        q = pila.pop(); isola.append(q)
        for e in q.edges:
            for f2 in e.link_faces:
                if f2.index not in visti: visti.add(f2.index); pila.append(f2)
    if sum(q.calc_area() for q in isola) < 0.6: piccole.extend(isola)
bmesh.ops.delete(bm, geom=piccole, context="FACES")
bm.to_mesh(me); bm.free()
print("isole piccole tolte", len(piccole), "facce finali", len(me.polygons))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "masseria-edifici.blend"))
