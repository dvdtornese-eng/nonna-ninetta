"""3 · Il terreno nuovo: una maglia liscia (ogni 50 cm) al posto del terreno spigoloso di Meshy, che continua fuori
dal plastico e scende dolcemente alla quota della campagna. Niente UV: il gioco la colora nello shader con quattro
tessiture ripetute (terra rossa, erba, chianche, sterrato) scelte dalla mappa «suolo-miscela» e tinte dal colore
Meshy visto dall'alto («suolo-colore»), così i campi, l'aia e i sentieri restano dove li ha messi Davide.

  run.sh terreno.py -- <cartella di lavoro con suolo.npz e suolo-colore.png> <cartella dei modelli del gioco>
"""
import bpy, bmesh, os, sys
import numpy as np
from scipy import ndimage
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
lav, dest = argomenti()[:2]
TERRA_Y, COSTA = 0.12, 35.0
X0, X1, Z0, Z1 = -31.75, 39.75, -50.5, 45.5          # il plastico

def riva(x):
    """La linea della riva (z del gioco, per ogni x): non più dritta a z = 35 ma con cale e promontori (D-107). Quattro onde
    lente (37, 19, 9,5 e 4,6 m, fasi fisse: ogni rifacimento dà la stessa costa) spostano la riva di circa ±2 m; verso i
    due fianchi si spengono e tornano a z = 35, dove il gioco ha le sue fasce di campagna con la riva dritta. Il suolo non
    cambia: dove la riva rientra la terra finisce prima (la quota ai bordi è quella di sempre), dove esce il suolo continua
    la sua discesa verso il mare. Le piante restano dove stavano: l'erba oltre la riva la toglie mondo.js (montaVegetazione)."""
    x = np.asarray(x, float)
    f = 1.1 * np.sin(x * 2 * np.pi / 37 + 0.7) + 0.8 * np.sin(x * 2 * np.pi / 19 + 2.1) + 0.45 * np.sin(x * 2 * np.pi / 9.5 + 4.0) + 0.2 * np.sin(x * 2 * np.pi / 4.6 + 1.3)
    ss = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
    return COSTA + 0.8 * f * ss(X0 - 12.0, X0 - 1.0, x) * (1 - ss(X1 + 1.0, X1 + 12.0, x))

# ---- colore visto dall'alto: riempio i buchi (case, piante) dai bordi ----
im = np.asarray(Image.open(os.path.join(lav, "suolo-colore.png")).convert("RGBA")).astype(np.float32) / 255
rgb, a = im[..., :3], (im[..., 3] > 0.5).astype(np.float32)
acc, pes = rgb * a[..., None], a.copy()
for s in (1, 2, 4, 8, 16, 32, 64):      # riempimento a scale crescenti (media pesata)
    br = np.stack([ndimage.gaussian_filter(acc[..., c], s) for c in range(3)], -1); bw = ndimage.gaussian_filter(pes, s)
    buco = pes < 0.999
    if not buco.any(): break
    fill = br / np.maximum(bw, 1e-4)[..., None]
    k = np.clip(bw * 4, 0, 1)[..., None] * buco[..., None]
    acc = np.where(buco[..., None], acc + (fill - acc / np.maximum(pes, 1e-4)[..., None] * (pes[..., None] > 0)) * 0 + fill * k * (1 - pes[..., None]), acc)
    pes = np.where(buco, pes + k[..., 0] * (1 - pes), pes)
col = acc / np.maximum(pes, 1e-4)[..., None]
col = np.where(a[..., None] > 0, rgb, col)
col = np.stack([ndimage.gaussian_filter(col[..., c], 1.0) for c in range(3)], -1)
Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(os.path.join(dest, "suolo-colore.webp"), quality=80)

# ---- miscela dei quattro suoli (R terra rossa, G prato, B chianche; lo sterrato è quello che resta) ----
# Disegno a mano sulla pianta della masseria (coordinate del gioco), con bordi irregolari dal rumore:
# l'aia e il cortile in chianche, le vigne in terra rossa, i sentieri sterrati, il resto prato.
Hc, Wc = col.shape[:2]; ppm = Wc / (X1 - X0)
gx_, gz_ = np.meshgrid(X0 + (np.arange(Wc) + 0.5) / ppm, Z0 + (np.arange(Hc) + 0.5) / ppm)
rr = np.random.default_rng(7)
def rumore(scala, seme):
    w = np.random.default_rng(seme).standard_normal((Hc, Wc)); w = ndimage.gaussian_filter(w, scala * ppm, mode="wrap")
    return w / w.std()
def rett(x0, x1, z0, z1, m=0.8):
    d = np.maximum.reduce([x0 - gx_, gx_ - x1, z0 - gz_, gz_ - z1])
    return np.clip(0.5 - d / m, 0, 1)
def ell(cx, cz, rx, rz, m=0.15):
    d = np.hypot((gx_ - cx) / rx, (gz_ - cz) / rz) - 1
    return np.clip(0.5 - d / m, 0, 1)
def linea(pts, larg, m=0.6):
    d = np.full(gx_.shape, 1e9)
    for (ax, az), (bx, bz) in zip(pts[:-1], pts[1:]):
        vx, vz = bx - ax, bz - az; t = np.clip(((gx_ - ax) * vx + (gz_ - az) * vz) / (vx * vx + vz * vz), 0, 1)
        d = np.minimum(d, np.hypot(gx_ - ax - t * vx, gz_ - az - t * vz))
    return np.clip(0.5 - (d - larg / 2) / m, 0, 1)
r1, r2 = rumore(1.2, 1), rumore(4, 2)
bordi = lambda m: np.clip(m + 0.45 * r1 * (4 * m * (1 - m)), 0, 1)   # bordi irregolari solo dove la maschera passa da 0 a 1
ch = np.maximum.reduce([rett(0.3, 21.2, -27.3, -10.2, 0.8), ell(3.5, -2.0, 10.5, 5.8), ell(12.3, -6.5, 3.2, 2.2), rett(-9.5, 0.5, -9.5, -7.2, 0.6)])
ch = bordi(ch) * np.clip(1 - 0.35 * np.clip(r2 - 0.8, 0, 1), 0, 1)
te = np.maximum(rett(-30.2, -1.6, 5.2, 21.8, 1.2), rett(16.4, 37.2, 4.2, 21.8, 1.2))
st = np.maximum.reduce([linea([(-0.2, 3.5), (-0.2, 23)], 2.6), linea([(5.5, 1.5), (8.0, 5.0), (8.0, 23.5), (6.5, 27.5), (5.0, 31.5)], 2.2),
                        linea([(-30, 23.5), (37, 23.5)], 1.6), linea([(-9, 2.8), (-4.5, 4.0), (-10.5, 3.6)], 1.8),
                        linea([(12.2, -5.0), (8.0, -1.0)], 2.5)])
st = bordi(st) * (1 - ch)
te = bordi(te) * (1 - ch) * (1 - st)
# fuori dai campi: prato, con chiazze di terra e di sterrato dove il colore Meshy è chiaro
lum = col @ np.array([0.3, 0.55, 0.15])
chiaro = np.clip((lum - 0.42) / 0.12, 0, 1)
resto = np.clip(1 - ch - te - st, 0, 1)
st = st + resto * chiaro * 0.6 * np.clip(r2 + 0.5, 0, 1)
te = te + resto * 0.35 * np.clip(-r2 - 0.4, 0, 1)
# la riva (D-107): fra il prato e l'acqua una fascia di sterrato chiaro (sassolini e terra battuta), larga 1-3 m con il
# bordo mosso dal rumore e ciuffi di prato che la rompono nella parte interna, così il prato non arriva più dritto
# sull'acqua e la fascia non sembra un sentiero. d_riva = distanza dalla riva verso nord.
d_riva = riva(gx_) - gz_
larg = 1.9 + 0.9 * rumore(1.6, 5) + 0.35 * r1
fa = np.clip((larg - d_riva) / 1.2, 0, 1) * (d_riva > -2.0)
fa = fa * (1 - 0.7 * np.clip((rumore(0.9, 11) - 0.2) * 2.0, 0, 1) * np.clip((d_riva - 0.5) / 0.8, 0, 1))
st = st + (1 - st) * fa
te, ch = te * (1 - fa), ch * (1 - fa)
pr = np.clip(1 - ch - te - st, 0, 1)
W = np.stack([te, pr, ch, st], -1); W /= np.maximum(W.sum(-1, keepdims=True), 1e-4)
W = np.stack([ndimage.gaussian_filter(W[..., c], 0.6) for c in range(4)], -1)
pic = np.stack([ndimage.zoom(W[..., c], 0.5, order=1) for c in range(3)], -1)
Image.fromarray((np.clip(pic, 0, 1) * 255).astype(np.uint8), "RGB").save(os.path.join(dest, "suolo-miscela.webp"), quality=90)
Image.fromarray((np.clip(pic, 0, 1) * 255).astype(np.uint8), "RGB").save(os.path.join(lav, "suolo-miscela.png"))

# ---- quota: il suolo stimato dentro il plastico, che scende alla campagna fuori ----
S = np.load(os.path.join(lav, "suolo.npz")); G, terra, gx0, gz0, P = S["G"], S["terra"], float(S["x0"]), float(S["z0"]), float(S["passo"])
EX = 14.0                                   # quanto la maglia va oltre il plastico
xs = np.arange(X0 - EX, X1 + EX + 1e-6, 0.5); zs = np.arange(Z0 - EX, COSTA + 3.5, 0.5)     # oltre la costa fino a 3,5 m: i promontori
XX, ZZ = np.meshgrid(xs, zs)
dentro = (XX >= X0) & (XX <= X1) & (ZZ >= Z0) & (ZZ <= Z1)
Gb = bilineare(G, gx0, gz0, P, XX, ZZ)
dbordo = np.maximum.reduce([X0 - XX, XX - X1, Z0 - ZZ, np.zeros_like(XX)])
k = np.clip(dbordo / 10.0, 0, 1); k = k * k * (3 - 2 * k)
Y = Gb * (1 - k) + TERRA_Y * k
# terra: dentro il plastico dove c'è terra (allargata di un passo, così il bordo va sotto la scogliera); fuori fino alla costa
ti = np.clip(np.round((XX - gx0) / P).astype(int), 0, G.shape[1] - 1); tk = np.clip(np.round((ZZ - gz0) / P).astype(int), 0, G.shape[0] - 1)
td = ndimage.binary_dilation(terra, iterations=2)
land = np.where(dentro, td[tk, ti], ZZ < COSTA)
# la costa: la linea riva() (cale e promontori); muri.py ci costruisce sotto la scogliera di roccia fino al mare.
# (Prima era l'ultimo punto di terra di Meshy, smussato e tagliato a z = 35: dritta, con un dente dove Meshy aveva il bordo.)
costa = riva(xs)
land = land | (ZZ <= costa[None, :] + 1.0)      # anche le strisce ai bordi del plastico, dove il modello Meshy non aveva suolo
land &= ZZ <= costa[None, :] + 1.0
# i punti oltre la costa (fino a due passi) si schiacciano sulla linea: il bordo del terreno combacia con la cima
# della scogliera, senza fessure da cui si vede il mare (i triangoli schiacciati non hanno area e si tolgono)
ZZ = np.where(ZZ > costa[None, :], costa[None, :], ZZ)
Gb = bilineare(G, gx0, gz0, P, XX, ZZ)
dbordo = np.maximum.reduce([X0 - XX, XX - X1, Z0 - ZZ, np.zeros_like(XX)])
k = np.clip(dbordo / 10.0, 0, 1); k = k * k * (3 - 2 * k)
Y = Gb * (1 - k) + TERRA_Y * k
nzz, nxx = XX.shape
verts = np.stack([XX.ravel(), -ZZ.ravel(), Y.ravel()], -1)
idx = np.arange(nzz * nxx).reshape(nzz, nxx)
q = land[:-1, :-1] & land[1:, :-1] & land[:-1, 1:] & land[1:, 1:]
a_, b_, c_, d_ = idx[:-1, :-1][q], idx[:-1, 1:][q], idx[1:, 1:][q], idx[1:, :-1][q]
faces = np.stack([a_, d_, c_, b_], -1)
pulisci()
me = bpy.data.meshes.new("terreno"); me.from_pydata(verts.tolist(), [], faces.tolist()); me.update()
ob = bpy.data.objects.new("terreno", me); bpy.context.scene.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=0.01)
bpy.ops.mesh.dissolve_degenerate(threshold=0.01); bpy.ops.mesh.delete_loose(); bpy.ops.object.mode_set(mode="OBJECT")
mod = ob.modifiers.new("piano", "DECIMATE"); mod.decimate_type = "DISSOLVE"; mod.angle_limit = np.radians(0.6)
bpy.ops.object.modifier_apply(modifier="piano")
mod = ob.modifiers.new("tri", "TRIANGULATE"); bpy.ops.object.modifier_apply(modifier="tri")
for p in me.polygons: p.use_smooth = True
mat = bpy.data.materials.new("terreno"); me.materials.append(mat)
print("terreno: vertici", len(me.vertices), "triangoli", len(me.polygons))
# quota esatta della linea di costa, per la cima della scogliera
yc = bilineare(G, gx0, gz0, P, xs, costa)
dc = np.maximum.reduce([X0 - xs, xs - X1, np.zeros_like(xs)]); kc = np.clip(dc / 10.0, 0, 1); kc = kc * kc * (3 - 2 * kc)
np.savez(os.path.join(lav, "costa.npz"), x=xs, z=costa, y=yc * (1 - kc) + TERRA_Y * kc)
esporta_glb(os.path.join(dest, "terreno.glb"), [ob], export_texcoords=False, export_normals=True)
