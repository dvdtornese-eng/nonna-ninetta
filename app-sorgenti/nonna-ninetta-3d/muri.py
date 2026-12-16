"""8 · Muretti a secco e scogliera, modellati da zero sulla pianta di disegno.json.

  run.sh muri.py -- <cartella di lavoro (suolo.npz, costa.npz, muro*.webp, roccia*.webp)> <cartella dei modelli del gioco>

Ogni muro è una sezione a scarpa (larga 75 cm alla base, 50 in cima) fatta correre lungo il tracciato ogni 25 cm,
appoggiata al terreno nuovo e un po' interrata; i fianchi si gonfiano appena, come i muri veri, e sono più scuri in
basso (colore dei vertici). Le pietre dei fianchi le fa la tessitura (colore; altezza nell'alfa, che il gioco usa per il
rilievo da vicino; normali). In cima ci sono pietre di copertura vere: sei sassi modellati, ripetuti ~4 volte al metro
con EXT_mesh_gpu_instancing (una chiamata di disegno), girati e scalati a caso. La scogliera scende dal bordo del
terreno fino sotto il mare con sporgenze e rientranze. Scrive muri.glb (muri, pietre di copertura, scogliera).
"""
import bpy, bmesh, os, sys, json, math
from mathutils import Vector
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
lav, dest = argomenti()[:2]
D = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "disegno.json")))
S = np.load(os.path.join(lav, "suolo.npz"))
rg = np.random.default_rng(3)
pulisci()

def rum1(s, seme, f):
    """rumore liscio lungo il muro (somma di sinusoidi con fasi a caso)"""
    r = np.random.default_rng(seme); v = 0
    for k in range(4):
        v = v + np.sin(s * f * (1.7 ** k) + r.uniform(0, 6.3)) / (1.6 ** k)
    return v / 1.9

CAP = []                                   # pietre di copertura: (x, z, y, imbardata, scala x, y, z, inclinazioni)
ABBASSA = 0.07                             # il corpo del muro sta 7 cm sotto: in cima ci vanno le pietre

def muro(pts, h0, seme):
    pts = np.array(pts, float)
    # punti ogni 25 cm, angoli compresi
    P = [pts[0]]
    for a, b in zip(pts[:-1], pts[1:]):
        L = np.hypot(*(b - a)); n = max(1, int(round(L / 0.25)))
        P += [a + (b - a) * t for t in np.linspace(0, 1, n + 1)[1:]]
    P = np.array(P); n = len(P)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
    t = np.gradient(P, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    nrm = np.stack([-t[:, 1], t[:, 0]], -1)
    terra = suolo_quota(S, P[:, 0], P[:, 1])
    h = h0 * (1 + 0.07 * rum1(s, seme, 0.9)) + 0.025 * rum1(s, seme + 2, 4.0) - ABBASSA   # niente denti: solo onde
    gonfia = 0.035 * rum1(s, seme + 1, 2.3)
    tono = 0.05 * rum1(s, seme + 3, 0.5)
    # sezione: (laterale, altezza relativa) da un fianco all'altro, passando per la cima
    prof = [(-0.375, -0.25), (-0.37, 0.30), (-0.33, 0.70), (-0.27, 0.93), (-0.14, 1.03), (0.0, 1.06), (0.14, 1.03),
            (0.27, 0.93), (0.33, 0.70), (0.37, 0.30), (0.375, -0.25)]
    np_ = len(prof); V = []; UV = []; COL = []
    vlen = np.concatenate([[0], np.cumsum([math.hypot(prof[i + 1][0] - prof[i][0], (prof[i + 1][1] - prof[i][1]) * h0) for i in range(np_ - 1)])])
    for i in range(n):
        for j, (lx, ly) in enumerate(prof):
            y = terra[i] + (ly * h[i] if ly > 0 else ly)
            g = gonfia[i] * (1 if lx > 0 else -1) * (0.3 < ly < 0.95)
            off = lx + g
            V.append((P[i, 0] + nrm[i, 0] * off, P[i, 1] + nrm[i, 1] * off, y))
            UV.append((s[i] / 2.0, vlen[j] / 2.0))
            k = (0.50 if ly < 0 else 0.62 + 0.38 * min(1.0, ly / 0.45)) * (1 + tono[i])   # ombra di terra in basso
            COL.append((k, k * 0.985, k * 0.96))
    F = []
    for i in range(n - 1):
        for j in range(np_ - 1):
            a = i * np_ + j; F.append((a, a + np_, a + np_ + 1, a + 1))
    F.append(tuple(range(np_ - 1, -1, -1))); F.append(tuple((n - 1) * np_ + j for j in range(np_)))
    # pietre di copertura: una ogni 20-30 cm, messe di traverso sulla cima, un po' storte, quasi a toccarsi
    si = rg.uniform(0.05, 0.2)
    while si < s[-1] - 0.08:
        k = min(n - 1, int(np.searchsorted(s, si)))
        lat = rg.uniform(-0.05, 0.05)
        x, z = P[k] + nrm[k] * lat
        alto = terra[k] + 1.04 * h[k]
        imb = math.atan2(nrm[k, 1], nrm[k, 0]) + rg.uniform(-0.45, 0.45)
        sc = rg.uniform(0.9, 1.3)
        CAP.append((x, z, alto, imb, sc * rg.uniform(0.9, 1.15), sc * rg.uniform(0.85, 1.1), sc * rg.uniform(0.8, 1.2),
                    rg.uniform(-0.12, 0.12), rg.uniform(-0.12, 0.12)))
        si += rg.uniform(0.2, 0.3)
    return V, F, UV, COL

def mesh_da(nome, parti, mat):
    V, F, UV, COL = [], [], [], []
    for parte in parti:
        v, f, uv = parte[:3]
        o = len(V); V += v; UV += uv; F += [tuple(i + o for i in ff) for ff in f]
        COL += parte[3] if len(parte) > 3 else [(1.0, 1.0, 1.0)] * len(v)
    me = bpy.data.meshes.new(nome)
    me.from_pydata([(x, -z, y) for x, z, y in V], [], F); me.update()
    uvl = me.uv_layers.new(name="UVMap")
    ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for p in me.polygons:
        for li in p.loop_indices:
            vi = me.loops[li].vertex_index; uvl.data[li].uv = UV[vi]; ca.data[li].color = (*COL[vi], 1.0)
    for p in me.polygons: p.use_smooth = True
    me.materials.append(mat)
    ob = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(ob)
    return ob

mm = materiale_pbr("muro", os.path.join(lav, "muro.webp"), os.path.join(lav, "muro-n.webp"), 0.92, 1.0)
muri = mesh_da("muri", [muro(m["p"], m["h"], 10 + k) for k, m in enumerate(D["muri"])], mm)

# ---- pietre di copertura: sei sassi diversi (icosfera schiacciata e storta), ripetuti con le istanze ----
ms = materiale_pbr("sasso", os.path.join(lav, "sasso.webp"), os.path.join(lav, "sasso-n.webp"), 0.9, 0.8)
def sasso_maglia(k):
    rs = np.random.default_rng(200 + k)
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
    lx, ly, lz = rs.uniform(0.17, 0.24), rs.uniform(0.12, 0.17), rs.uniform(0.065, 0.09)  # mezze misure: lungo, largo, alto
    for v in bm.verts:
        p = v.co.copy() * (1 + rs.uniform(-0.16, 0.16))                  # bozze irregolari
        p.x *= lx; p.y *= ly; p.z *= lz
        p.z = min(max(p.z, -lz * 0.55), lz * (0.55 + 0.2 * p.x / lx))  # sotto piatta (appoggiata), sopra una faccia storta
        v.co = p
    tono = rs.uniform(0.6, 0.8)
    me = bpy.data.meshes.new(f"sasso{k}"); bm.to_mesh(me); bm.free()
    uvl = me.uv_layers.new(name="UVMap"); ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for p in me.polygons:
        nn = p.normal
        for li in p.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            uvl.data[li].uv = (c.x * 2 + 0.3 * k, c.y * 2) if abs(nn.z) > 0.6 else ((c.x * 2 + 0.3 * k, c.z * 2) if abs(nn.y) >= abs(nn.x) else (c.y * 2 + 0.3 * k, c.z * 2))
            b = tono * (0.78 + 0.22 * min(1.0, max(0.0, (c.z / lz + 0.55) / 1.2)))   # più scura dove tocca il muro
            ca.data[li].color = (b, b * 0.99, b * 0.97, 1.0)
    for p in me.polygons: p.use_smooth = True
    bm = bmesh.new(); bm.from_mesh(me)
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(65): e.smooth = False
    bm.to_mesh(me); bm.free()
    me.materials.append(ms)
    return me
sassi = [sasso_maglia(k) for k in range(6)]
radici = []
for k, me in enumerate(sassi):
    e = bpy.data.objects.new(f"copertura{k}", None); bpy.context.scene.collection.objects.link(e); radici.append(e)
for i, (x, z, y, imb, sx, sy, sz, ax, ay) in enumerate(CAP):
    k = i % 6 if rg.random() < 0.5 else int(rg.integers(6))
    c = bpy.data.objects.new(f"copertura{k}.{i}", sassi[k]); bpy.context.scene.collection.objects.link(c)
    c.location = (x, -z, y); c.rotation_euler = (ax, ay, -imb); c.scale = (sx, sy, sz); c.parent = radici[k]
print("pietre di copertura", len(CAP))

# ---- scogliera lungo la costa ----
C = np.load(os.path.join(lav, "costa.npz")); cx, cz, cy = C["x"], C["z"], C["y"]
righe = [(0.0, 0.0), (0.25, -0.55), (0.65, -1.4), (0.5, -2.2), (1.1, -3.1), (1.9, -4.6)]   # (avanti, giù) dal bordo
V, UV, F = [], [], []
nx = len(cx)
for i in range(nx):
    sp = 0.6 * rum1(np.array([cx[i]]), 5, 0.7)[0] + 0.25 * rum1(np.array([cx[i]]), 6, 2.9)[0]
    for j, (av, giu) in enumerate(righe):
        y = cy[i] - (0.06 if j else 0.0) + (giu if j < len(righe) - 1 else MARE_Y - 1.8 - cy[i])   # la prima riga sta sul bordo del terreno: a 6 cm sotto lasciava una fessura di luce (D-107)
        a = av * (1 + sp) + (0.4 * rum1(np.array([cx[i]]), 20 + j, 0.6)[0] if 0 < j < len(righe) - 1 else 0)   # onde lente e diverse per riga: il casuale a ogni 50 cm faceva i denti di sega visti dall'alto (D-107)
        V.append((cx[i], cz[i] + a, y)); UV.append((cx[i] / 4.0, (cy[i] - y) / 4.0 + 0.13 * j))
nr = len(righe)
for i in range(nx - 1):
    for j in range(nr - 1):
        a = i * nr + j; F.append((a, a + 1, a + nr + 1, a + nr))
mr = materiale_pbr("roccia", os.path.join(lav, "roccia.webp"), os.path.join(lav, "roccia-n.webp"), 0.95, 1.2)
sco = mesh_da("scogliera", [(V, F, UV)], mr)
print("muri: triangoli", sum(len(p.vertices) - 2 for p in muri.data.polygons), "scogliera", 2 * len(F))
esporta_glb(os.path.join(dest, "muri.glb"), None, export_image_quality=80, export_gpu_instances=True,
            export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(lav, "muri.blend"))
