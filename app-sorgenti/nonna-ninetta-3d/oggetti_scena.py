"""Gli oggetti di scena della nonna: ciò che prende in mano o usa quando si ferma in un luogo.

    run.sh oggetti_scena.py LAV        (prima: pozzo.py, che lascia in LAV il secchio di rame)

Scrive LAV/oggetti-scena.glb. Ogni oggetto è modellato intorno alla propria origine (il punto in cui poggia o in cui
lo si impugna) e NON ha un posto nel mondo: glielo dà l'animazione (animazioni/scene_*.py), che poi animazioni/fai.py
cuoce dentro nonna-ninetta.glb insieme ai movimenti delle ossa. Così mano e oggetto restano insieme per forza.

Assi: qui è Blender (Z in alto). Nel modello della nonna (Y in alto, lei guarda +Z) un punto (x, y, z) di Blender
diventa (x, z, -y): «verso dove guarda la nonna» qui è -Y.

Oggetti:
  pozzo     secchio, secchio_acqua, secchio_manico (da pozzo.py), conca, conca_acqua, getto, gancio, matassa
  orto      cesto, cesto_manico, cicoria
  focolare  mestolo, coperchio, brodo
  tavola    spianatoia, pasta, farina, velo_farina; per il taglio: tagliere, coltello_cucina, zucchina, fetta, ciotola
  sala      tovaglietta, piatto, forchetta, coltello, bicchiere
  cantina   brocca, cannella, chiave_cannella, getto_vino
  dispensa  barattolo, coperchio_barattolo, legumi
  forno     chiusino, pala, pagnotta
"""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
from PIL import Image
from scipy import ndimage

lav = argomenti()[0]
lo = os.path.join(lav, "oggetti"); os.makedirs(lo, exist_ok=True)
pulisci()
rg = np.random.default_rng(31)

# ------------------------------------------------------------------ il secchio viene dal pozzo
importa(os.path.join(lav, "oggetti-pozzo.glb"))
fatti = [bpy.data.objects[n] for n in ("secchio", "secchio_acqua", "secchio_manico")]
M_FERRO = bpy.data.materials["ferro"]

# ------------------------------------------------------------------ attrezzi
def piano(nome, rgb, ruvido, metallo=0.0, due_facce=False, alfa=None):
    m = bpy.data.materials.new(nome); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = ruvido
    b.inputs["Metallic"].default_value = metallo
    m.use_backface_culling = not due_facce
    if alfa is not None:
        b.inputs["Alpha"].default_value = alfa; m.surface_render_method = "BLENDED"
    return m

def maglia(nome, V, F, mat, UV=None, col=None, liscio=True, spigolo=40):
    """col: un colore (r, g, b) per vertice, 0..1 lineare: moltiplica il colore del materiale"""
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(v) for v in V], [], [tuple(f) for f in F]); me.update()
    ob = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(ob); me.materials.append(mat)
    if UV is not None:
        uvl = me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            for li, vi in zip(p.loop_indices, p.vertices): uvl.data[li].uv = UV[vi]
    if col is not None:
        ca = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        for p in me.polygons:
            for li, vi in zip(p.loop_indices, p.vertices): ca.data[li].color = (*col[vi], 1.0)
    for p in me.polygons: p.use_smooth = liscio
    if liscio and spigolo:
        bm = bmesh.new(); bm.from_mesh(me)
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(spigolo): e.smooth = False
        bm.to_mesh(me); bm.free()
    return ob

def tornio(nome, prof, seg, mat, u_giri=None, col_fn=None, spigolo=40):
    """profilo [(r, z)] fatto ruotare intorno a Z. u_giri: quante volte la tessitura gira (None = niente UV)"""
    s = [0.0]
    for (r1, z1), (r2, z2) in zip(prof[:-1], prof[1:]): s.append(s[-1] + math.hypot(r2 - r1, z2 - z1))
    V, UV, C, F = [], [], [], []
    for j in range(seg + 1):
        a = 2 * math.pi * j / seg
        for i, (r, z) in enumerate(prof):
            V.append((r * math.cos(a), r * math.sin(a), z)); UV.append((j / seg * (u_giri or 1), s[i] / 0.064))
            if col_fn: C.append(col_fn(r, z))
    n = len(prof)
    for j in range(seg):
        for i in range(n - 1):
            a = j * n + i; F.append((a, a + n, a + 1 + n, a + 1))
    return maglia(nome, V, F, mat, UV if u_giri else None, C if col_fn else None, spigolo=spigolo)

def tubo(nome, P, raggio, mat, lati=6, col=None):
    """tubo lungo una polilinea; raggio può essere una lista (uno per punto)"""
    P = [Vector(p) for p in P]; V, F = [], []
    R = raggio if isinstance(raggio, (list, tuple)) else [raggio] * len(P)
    b1 = None
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        if b1 is None:
            a = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0)); b1 = t.cross(a).normalized()
        else:
            b1 = (b1 - t * b1.dot(t)).normalized()                       # trasporto parallelo: il tubo non si torce
        b2 = t.cross(b1).normalized()
        for k in range(lati):
            ang = 2 * math.pi * k / lati
            V.append(tuple(p + (b1 * math.cos(ang) + b2 * math.sin(ang)) * R[i]))
    for i in range(len(P) - 1):
        for k in range(lati):
            a = i * lati + k; b = i * lati + (k + 1) % lati; F.append((a, b, b + lati, a + lati))
    F.append(tuple(range(lati - 1, -1, -1))); F.append(tuple((len(P) - 1) * lati + k for k in range(lati)))
    return maglia(nome, V, F, mat, None, [col] * len(V) if col else None, spigolo=60)

def unisci(nome, obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1: bpy.ops.object.join()
    obs[0].name = nome; obs[0].data.name = nome
    bpy.ops.object.select_all(action="DESELECT")
    return obs[0]

def salva(nome, rgb, q=82):
    p = os.path.join(lo, nome); Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).save(p, quality=q, method=6); return p

# ================================================================== POZZO
# ---- conca di terracotta, invetriata dentro: sta a terra accanto al pozzo e la nonna ci versa l'acqua del secchio
M_COTTO = piano("terracotta", (1, 1, 1), 0.74)
def col_cotto(r, z):
    k = 0.70 + 0.30 * min(1.0, z / 0.06)                                  # il piede è più scuro, consumato
    return (0.50 * k, 0.21 * k, 0.10 * k)
VETRO = (0.50, 0.33, 0.07)                                                # l'invetriatura color miele
fuori = [(0.0, 0.0), (0.112, 0.0), (0.12, 0.006), (0.150, 0.06), (0.186, 0.128), (0.204, 0.15), (0.212, 0.158), (0.212, 0.168), (0.205, 0.172)]
dentro = [(0.196, 0.166), (0.188, 0.15), (0.172, 0.122), (0.138, 0.06), (0.106, 0.018), (0.0, 0.014)]
conca = unisci("conca", [tornio("conca", fuori, 32, M_COTTO, None, col_cotto, spigolo=50),
                         tornio("conca_dentro", [fuori[-1]] + dentro, 32, M_COTTO, None, lambda r, z: tuple(c * (0.55 + 0.45 * min(1, z / 0.12)) for c in VETRO), spigolo=50)])
M_ACQUA_B = bpy.data.materials["acqua_secchio"]
seg = 24
V = [(0, 0, 0)] + [(1.0 * math.cos(2 * math.pi * k / seg), 1.0 * math.sin(2 * math.pi * k / seg), 0) for k in range(seg)]
conca_acqua = maglia("conca_acqua", V, [(0, 1 + k, 1 + (k + 1) % seg) for k in range(seg)], M_ACQUA_B, spigolo=0)   # raggio 1: la scala lo porta al livello
# ---- il getto d'acqua: un filo lungo 1 che scende dall'origine (il gioco lo allunga e lo assottiglia con la scala)
M_GETTO = piano("acqua_getto", (0.62, 0.78, 0.84), 0.06, alfa=0.72)
P = [(0.0, 0.0, -k / 8) for k in range(9)]
getto = tubo("getto", P, [0.011 - 0.004 * k / 8 for k in range(9)], M_GETTO, 6)
# ---- gancio di ferro piantato nella cimasa, dove si ferma la corda quando nessuno tira
P = [(0, 0, -0.02), (0, 0, 0.045), (0, 0.012, 0.066), (0, 0.032, 0.072), (0, 0.05, 0.06), (0, 0.056, 0.04)]
gancio = tubo("gancio", P, [0.007, 0.007, 0.0065, 0.006, 0.0055, 0.004], M_FERRO, 6)
# ---- la corda avanzata, arrotolata ai piedi del pozzo
M_CORDA = piano("corda", (0.50, 0.40, 0.27), 0.95)
P = []
for k in range(3 * 18 + 1):
    a = 2 * math.pi * k / 18; giro = k / 18
    r = 0.105 + 0.012 * math.sin(giro * 2.1) + 0.004 * rg.normal()
    P.append((r * math.cos(a), r * math.sin(a), 0.009 + 0.016 * giro + 0.002 * math.sin(a * 2)))
matassa = tubo("matassa", P, 0.009, M_CORDA, 5)

# ================================================================== ORTO
# ---- cesto di vimini: l'intreccio è una tessitura piccola (trama sopra e sotto i montanti)
n = 96
yy, xx = np.mgrid[0:n, 0:n]
riga = (yy // 12); u = (xx / 24.0 + (riga % 2) * 0.5) * 2 * np.pi
onda = 0.5 + 0.5 * np.sin(u)                                              # la trama passa sopra e sotto
tra = np.abs(((yy % 12) - 5.5) / 6.0)                                     # il bordo scuro di ogni giro
k = (0.55 + 0.45 * onda) * (1 - 0.55 * tra ** 3) * (0.93 + 0.07 * ndimage.gaussian_filter(rg.normal(size=(n, n)), 1.2) * 3)
vimini = np.stack([k * 176, k * 128, k * 70], -1)
M_VIMINI = materiale_pbr("vimini", salva("vimini.webp", vimini), None, 0.85)
M_VIMINI_P = piano("vimini_manico", (0.40, 0.27, 0.13), 0.85)
prof = [(0.0, 0.012), (0.125, 0.01), (0.137, 0.0), (0.15, 0.012), (0.172, 0.085), (0.19, 0.165), (0.198, 0.176), (0.196, 0.19),
        (0.186, 0.192), (0.18, 0.178), (0.162, 0.085), (0.142, 0.024), (0.0, 0.024)]
cesto = tornio("cesto", prof, 28, M_VIMINI, 10, None, spigolo=55)
H = [(0.188 * math.cos(math.pi * k / 14), 0, 0.18 + 0.20 * math.sin(math.pi * k / 14)) for k in range(15)]
cesto_manico = tubo("cesto_manico", H, 0.011, M_VIMINI_P, 6)

# ---- un cespo di cicoria: foglie a ciuffo, chiare alla base e verdi in punta
M_FOGLIA = piano("cicoria_foglia", (1, 1, 1), 0.62, due_facce=True)
V, F, C = [], [], []
def foglia(ang, lung, larg, alza, piega, tono):
    """una foglia: striscia di 5 costole, la costola centrale più alta dei bordi (la foglia è a doccia)"""
    b = len(V); ca, sa = math.cos(ang), math.sin(ang)
    for i in range(6):
        t = i / 5
        r = lung * (t ** 0.9) * math.cos(alza * (1 - 0.35 * t))
        z = lung * t * math.sin(alza) - piega * lung * t * t
        w = larg * (math.sin(math.pi * min(1.0, 0.12 + 0.88 * t)) ** 0.75) * (1 + 0.18 * math.sin(t * 17 + ang * 5))
        for sgn in (-1, 0, 1):
            x = r * ca - sgn * w * sa; y = r * sa + sgn * w * ca
            V.append((x, y, max(0.004, z + (0.0 if sgn == 0 else 0.022 * math.sin(math.pi * t)))))
            g = 0.16 + 0.84 * t ** 0.7                                     # dalla costa bianca al verde
            if sgn == 0: g *= 0.72
            C.append((0.62 - 0.50 * g * tono, 0.66 - 0.28 * g, 0.50 - 0.43 * g))
    for i in range(5):
        for k in range(2):
            a = b + i * 3 + k; F.append((a, a + 1, a + 4, a + 3))
for giro, (nf, lung, larg, alza, piega) in enumerate([(9, 0.21, 0.034, 0.42, 0.38), (7, 0.19, 0.03, 0.85, 0.30), (5, 0.16, 0.024, 1.2, 0.16)]):
    for k in range(nf):
        foglia(2 * math.pi * (k + 0.37 * giro) / nf + rg.normal(0, 0.08), lung * rg.uniform(0.85, 1.1), larg, alza + rg.normal(0, 0.06), piega, rg.uniform(0.85, 1.1))
cicoria = maglia("cicoria", V, F, M_FOGLIA, None, C, spigolo=0)

# ================================================================== FOCOLARE
# ---- mestolo di legno: l'origine è dove lo si impugna, la paletta sta verso +Z (nel modello: +Y)
M_LEGNO = piano("legno_mestolo", (0.36, 0.22, 0.10), 0.7)
P = [(0, 0, -0.075), (0, 0, -0.07), (0, 0, 0.0), (0, 0, 0.12), (0, 0, 0.205)]
manico_m = tubo("mestolo", P, [0.004, 0.0075, 0.0072, 0.0062, 0.0058], M_LEGNO, 6, (1, 1, 1))
V, F = [], []
na, nb = 10, 5
for j in range(nb + 1):
    v = j / nb
    for i in range(na):
        a = 2 * math.pi * i / na; rr = math.sin(math.pi * v * 0.5)          # una ciotolina: metà guscio
        V.append((0.027 * rr * math.cos(a), -0.013 * (1 - math.cos(math.pi * v * 0.5)) + 0.004, 0.205 + 0.04 + 0.04 * rr * math.sin(a)))
for j in range(nb):
    for i in range(na):
        a = j * na + i; b = j * na + (i + 1) % na; F.append((a, b, b + na, a + na))
paletta = maglia("paletta", V, F, piano("legno_paletta", (0.33, 0.20, 0.09), 0.7, due_facce=True), None, [(1, 1, 1)] * len(V), spigolo=0)
mestolo = unisci("mestolo", [manico_m, paletta])
# ---- il coperchio (smalto chiaro con il pomolo): mentre si cuoce sta appoggiato di lato
M_SMALTO = piano("smalto_coperchio", (0.80, 0.78, 0.72), 0.32)
prof = [(0.0, 0.052), (0.012, 0.052), (0.016, 0.046), (0.011, 0.036), (0.013, 0.031), (0.05, 0.024), (0.084, 0.01), (0.092, 0.004),
        (0.094, 0.0), (0.086, 0.0), (0.0, 0.004)]
coperchio = tornio("coperchio", prof, 24, M_SMALTO, None, lambda r, z: (0.16, 0.17, 0.22) if r > 0.088 else ((0.2, 0.2, 0.22) if z > 0.03 and r < 0.02 else (1, 1, 1)), spigolo=45)
# ---- ciò che bolle nella pentola: un disco con un'onda appena (il colore è un brodo qualunque)
M_BRODO = piano("brodo", (0.34, 0.20, 0.07), 0.16)
V = [(0, 0, 0.002)]; F = []
for j, r in enumerate((0.03, 0.058, 0.082)):
    for k in range(16):
        a = 2 * math.pi * k / 16; V.append((r * math.cos(a), r * math.sin(a), 0.0015 * math.sin(3 * a + j) if j < 2 else 0.0))
for k in range(16): F.append((0, 1 + k, 1 + (k + 1) % 16))
for j in range(2):
    for k in range(16):
        a = 1 + j * 16 + k; b = 1 + j * 16 + (k + 1) % 16; F.append((a, a + 16, b + 16, b))
brodo = maglia("brodo", V, F, M_BRODO, spigolo=0)

# ================================================================== TAVOLA
# ---- spianatoia: una tavola di legno chiaro con la venatura (tessitura piccola)
n = 128
v = ndimage.gaussian_filter(rg.normal(size=(n, n)), (1.1, 22), mode="wrap"); v = (v - v.min()) / (v.max() - v.min())
anelli = 0.5 + 0.5 * np.sin(v * 38)
k = 0.80 + 0.14 * v + 0.06 * anelli
legno = np.stack([k * 214, k * 176, k * 120], -1)
M_TAVOLA = materiale_pbr("spianatoia", salva("spianatoia.webp", legno), None, 0.72)
LX, LY, LZ = 0.31, 0.215, 0.022
V, UV, F = [], [], []
sm = 0.004
for z, e in ((0.0, sm), (sm, 0.0), (LZ - sm, 0.0), (LZ, sm)):
    for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        V.append((x * (LX - e), y * (LY - e), z)); UV.append((0.5 + x * 0.5 * (LX - e) / LX, 0.5 + y * 0.5 * (LY - e) / LX))
for j in range(3):
    for i in range(4):
        a = j * 4 + i; b = j * 4 + (i + 1) % 4; F.append((a, b, b + 4, a + 4))
F.append((3, 2, 1, 0)); F.append((12, 13, 14, 15))
spianatoia = maglia("spianatoia", V, F, M_TAVOLA, UV, spigolo=30)
# ---- la pasta: una palla morbida, appoggiata (origine sotto). L'animazione la schiaccia e la allunga con la scala
M_PASTA = piano("pasta", (0.80, 0.66, 0.40), 0.82)
V, F = [], []
na, nb = 40, 20             # 12/12 (blocco 1): era 16 × 9, da vicino alla tavola il contorno faceva gli spigoli
for j in range(nb + 1):
    th = math.pi * j / nb
    for i in range(na):
        a = 2 * math.pi * i / na; rr = math.sin(th) ** 0.85
        gob = 1 + 0.045 * math.sin(3 * a + 1.3) * math.sin(th) + 0.03 * math.sin(5 * a) * math.sin(2 * th)
        z = 0.5 - 0.5 * math.cos(th)
        z = z ** 1.35 if z < 0.5 else z                                    # sotto è piatta: poggia sulla tavola
        V.append((0.095 * rr * gob * math.cos(a), 0.095 * rr * gob * math.sin(a), 0.105 * z))
for j in range(nb):
    for i in range(na):
        a = j * na + i; b = j * na + (i + 1) % na; F.append((a, b, b + na, a + na))
pasta = maglia("pasta", V, F, M_PASTA, spigolo=0)
# ---- il mucchietto di farina e il velo di farina sulla spianatoia
M_FARINA = piano("farina", (0.86, 0.84, 0.78), 0.95)
# 12/12 (blocco 1): prima tre anelli da 12 punti con un rumore a caso per punto, da vicino un cono a spigoli. Ora un
# mucchietto morbido (profilo a campana) con 40 punti per anello e un'ondulazione liscia; il rumore a caso del bordo
# viene da un generatore suo, e rg consuma gli stessi numeri di prima (gli oggetti dopo restano identici).
rg.normal(size=36 + 20)
rf = np.random.default_rng(5)
NA, ANELLI, R_FAR, H_FAR = 40, 8, 0.076, 0.048
fase = rf.uniform(0, 2 * math.pi, 3)
onda = lambda a, w: 1 + w * (0.55 * math.sin(3 * a + fase[0]) + 0.3 * math.sin(5 * a + fase[1]) + 0.15 * math.sin(8 * a + fase[2]))
camp = lambda r: (math.exp(-(r / 0.038) ** 2) - math.exp(-(R_FAR / 0.038) ** 2)) / (1 - math.exp(-(R_FAR / 0.038) ** 2))
V = [(0, 0, H_FAR)]; F = []
for j in range(ANELLI):
    r = R_FAR * (j + 1) / ANELLI
    for k in range(NA):
        a = 2 * math.pi * k / NA; q = onda(a, 0.16 * (j + 1) / ANELLI)
        V.append((r * q * math.cos(a), r * q * math.sin(a), H_FAR * camp(r)))
for k in range(NA): F.append((0, 1 + k, 1 + (k + 1) % NA))
for j in range(ANELLI - 1):
    for k in range(NA):
        a = 1 + j * NA + k; b = 1 + j * NA + (k + 1) % NA; F.append((a, a + NA, b + NA, b))   # gli anelli scendono verso fuori: facce in senso antiorario viste da sopra
farina = maglia("farina", V, F, M_FARINA, spigolo=0)
M_VELO = piano("farina_velo", (0.90, 0.88, 0.83), 0.95, alfa=0.5)
V = [(0, 0, 0)]; F = []
for k in range(64):
    a = 2 * math.pi * k / 64; q = 1 + 0.16 * math.sin(2 * a + 0.4) + 0.1 * math.sin(5 * a) + 0.04 * math.sin(11 * a + fase[0])
    V.append((0.19 * q * math.cos(a), 0.135 * q * math.sin(a), 0))
for k in range(64): F.append((0, 1 + k, 1 + (k + 1) % 64))
velo = maglia("velo_farina", V, F, M_VELO, spigolo=0)


# ================================================================== GLI ALTRI LUOGHI (fase 2, 10/12)
def lastra(nome, contorno, spesso, mat, U=(1, 0, 0), V=(0, 1, 0), col=None, UV=None, spigolo=35):
    """una sagoma piatta (contorno in senso antiorario nel piano U-V) con uno spessore lungo U×V, da 0 a «spesso»"""
    U, V = np.asarray(U, float), np.asarray(V, float); W = np.cross(U, V)
    n = len(contorno); Vv, F = [], []
    for w in (0.0, spesso):
        for u, v in contorno: Vv.append(tuple(U * u + V * v + W * w))
    F.append(tuple(range(n - 1, -1, -1))); F.append(tuple(range(n, 2 * n)))
    for i in range(n):
        j = (i + 1) % n; F.append((i, j, j + n, i + n))
    uv = None if UV is None else [UV(u, v) for u, v in contorno] * 2
    return maglia(nome, Vv, F, mat, uv, None if col is None else [col] * len(Vv), spigolo=spigolo)

def tondo(cx, cy, r, a0, a1, n):
    return [(cx + r * math.cos(a0 + (a1 - a0) * k / n), cy + r * math.sin(a0 + (a1 - a0) * k / n)) for k in range(n + 1)]

# ---- SALA: la tovaglietta di lino con la riga, il piatto bianco col bordo blu, forchetta, coltello, il bicchiere
n_ = 64; yy, xx = np.mgrid[0:48, 0:n_]
riga = ((np.minimum(np.minimum(xx, n_ - 1 - xx), np.minimum(yy, 47 - yy)) % 9) < 2) & (np.minimum(np.minimum(xx, n_ - 1 - xx), np.minimum(yy, 47 - yy)) < 9)
trama = 0.94 + 0.06 * ((xx + yy) % 2)
lino = np.stack([np.where(riga, 150, 214) * trama, np.where(riga, 62, 200) * trama, np.where(riga, 48, 172) * trama], -1)
M_LINO = materiale_pbr("tovaglietta", salva("tovaglietta.webp", lino), None, 0.92)
TX, TY = 0.21, 0.155
tovaglietta = lastra("tovaglietta", [(-TX, -TY), (TX, -TY), (TX, TY), (-TX, TY)], 0.002, M_LINO, UV=lambda u, v: (0.5 + u / (2 * TX), 0.5 + v / (2 * TY)))
M_CERAMICA = piano("ceramica", (1, 1, 1), 0.28, due_facce=False)
BIANCO, BLU = (0.86, 0.84, 0.78), (0.10, 0.20, 0.50)
prof = [(0.0, 0.003), (0.06, 0.0), (0.075, 0.0), (0.085, 0.004), (0.112, 0.015), (0.126, 0.023), (0.125, 0.026), (0.121, 0.026),
        (0.108, 0.018), (0.088, 0.010), (0.072, 0.007), (0.0, 0.007)]
piatto = tornio("piatto", prof, 28, M_CERAMICA, None, lambda r, z: BLU if (r > 0.104 and z > 0.012) or 0.064 < r < 0.07 else BIANCO, spigolo=50)
M_ACCIAIO = piano("acciaio", (0.70, 0.70, 0.68), 0.32, metallo=0.55)
forca = [(-0.009, -0.095), (0.009, -0.095), (0.0065, 0.0), (0.004, 0.03), (0.012, 0.05), (0.012, 0.095), (0.0085, 0.095), (0.0085, 0.062),
         (0.0045, 0.062), (0.0045, 0.095), (0.0015, 0.095), (0.0015, 0.062), (-0.0015, 0.062), (-0.0015, 0.095), (-0.0045, 0.095),
         (-0.0045, 0.062), (-0.0085, 0.062), (-0.0085, 0.095), (-0.012, 0.095), (-0.012, 0.05), (-0.004, 0.03), (-0.0065, 0.0)]
forchetta = lastra("forchetta", [(x, -y) for x, y in reversed(forca)], 0.0025, M_ACCIAIO)          # i rebbi verso -Y: lontano da chi mangia
lama_t = [(-0.009, -0.105), (0.009, -0.105), (0.007, 0.0), (0.009, 0.01), (0.0095, 0.09), (0.006, 0.104), (0.0, 0.108), (-0.007, 0.1), (-0.007, 0.0)]
coltello = lastra("coltello", [(x, -y) for x, y in reversed(lama_t)], 0.0025, M_ACCIAIO)
M_VETRO = piano("vetro", (0.80, 0.88, 0.86), 0.04, alfa=0.28)
prof = [(0.0, 0.0), (0.028, 0.0), (0.031, 0.004), (0.036, 0.09), (0.0375, 0.095), (0.0355, 0.095), (0.0335, 0.012), (0.0, 0.009)]
bicchiere = tornio("bicchiere", prof, 20, M_VETRO, None, None, spigolo=60)

# ---- TAVOLA, il taglio: il tagliere d'ulivo, il coltello da cucina, la zucchina, le fette, la ciotola
n_ = 96
v_ = ndimage.gaussian_filter(rg.normal(size=(n_, n_)), (1.0, 14), mode="wrap"); v_ = (v_ - v_.min()) / (v_.max() - v_.min())
k_ = 0.72 + 0.2 * v_ + 0.08 * np.sin(v_ * 30)
M_ULIVO = materiale_pbr("tagliere", salva("tagliere.webp", np.stack([k_ * 150, k_ * 104, k_ * 58], -1)), None, 0.66)
BX, BY = 0.19, 0.12
cont = tondo(BX - 0.03, -BY + 0.03, 0.03, -math.pi / 2, 0, 3) + tondo(BX - 0.03, BY - 0.03, 0.03, 0, math.pi / 2, 3) + \
       tondo(-BX + 0.03, BY - 0.03, 0.03, math.pi / 2, math.pi, 3) + tondo(-BX + 0.03, -BY + 0.03, 0.03, math.pi, 1.5 * math.pi, 3)
tagliere = lastra("tagliere", cont, 0.02, M_ULIVO, UV=lambda u, v: (0.5 + u / 0.4, 0.5 + v / 0.4), spigolo=50)
# il coltello da cucina: origine dove lo si impugna, la punta verso +Y, il dorso verso +Z (nel modello: punta -Z, dorso +Y)
M_MANICO = piano("manico_coltello", (0.20, 0.11, 0.05), 0.55)
manico_c = tubo("coltello_cucina", [(0, -0.055, 0.0), (0, -0.05, 0.0), (0, 0.04, 0.0), (0, 0.048, 0.0)], [0.006, 0.0095, 0.0095, 0.008], M_MANICO, 6, (1, 1, 1))
lama = [(0.046, 0.009), (0.19, 0.009), (0.208, 0.006), (0.222, 0.0), (0.205, -0.012), (0.16, -0.022), (0.10, -0.026), (0.052, -0.026), (0.046, -0.018)]
lama_c = lastra("lama", [(y, z) for y, z in reversed(lama)], 0.0016, M_ACCIAIO, U=(0, 1, 0), V=(0, 0, 1), col=(1, 1, 1))
for v in lama_c.data.vertices: v.co.x -= 0.0008
coltello_cucina = unisci("coltello_cucina", [manico_c, lama_c])
# la zucchina: l'origine è la punta del picciolo, appoggiata; il corpo va verso -X (nel modello: alla destra di chi la
# tiene con la sinistra). La scala in X la accorcia verso il picciolo: così si «consuma» mentre la si affetta
M_ZUCCHINA = piano("zucchina", (1, 1, 1), 0.45)
VERDE, POLPA = (0.10, 0.22, 0.05), (0.78, 0.80, 0.50)
def col_zucchina(r, z):
    if z > 0.176 and r < 0.017: return POLPA                     # la faccia tagliata
    k = 0.8 + 0.2 * math.sin(z * 90)
    return (VERDE[0] * k + (0.25 if z < 0.012 else 0), VERDE[1] * k + (0.15 if z < 0.012 else 0), VERDE[2] * k)
prof = [(0.0, 0.0), (0.004, 0.0), (0.007, 0.006), (0.016, 0.016), (0.0205, 0.035), (0.022, 0.08), (0.0215, 0.14), (0.0205, 0.172), (0.019, 0.178), (0.0, 0.18)]
zucchina = tornio("zucchina", prof, 10, M_ZUCCHINA, None, col_zucchina, spigolo=45)
for v in zucchina.data.vertices:
    x, y, z = v.co; v.co = (-z, y, x + 0.0215)
zucchina.data.update()
prof = [(0.0, 0.0), (0.0195, 0.0), (0.0215, 0.002), (0.0195, 0.0045), (0.0, 0.0045)]
fetta = tornio("fetta", prof, 10, piano("fetta", (1, 1, 1), 0.5), None, lambda r, z: VERDE if r > 0.019 else POLPA, spigolo=50)
prof = [(0.0, 0.0), (0.042, 0.0), (0.046, 0.005), (0.058, 0.03), (0.066, 0.055), (0.068, 0.062), (0.063, 0.062), (0.055, 0.04), (0.04, 0.016), (0.0, 0.012)]
ciotola = tornio("ciotola", prof, 22, piano("ciotola", (1, 1, 1), 0.4), None, lambda r, z: col_cotto(r, z) if (r > 0.064 or z < 0.006) else tuple(c * 0.9 for c in VETRO), spigolo=50)
V, F, C = [(0, 0, 0.036)], [], [POLPA]
for j, (r, z) in enumerate(((0.025, 0.034), (0.05, 0.028))):
    for k in range(12):
        a = 2 * math.pi * k / 12; V.append((r * math.cos(a), r * math.sin(a), z + 0.003 * math.sin(4 * a + j))); C.append(POLPA if (k + j) % 3 else VERDE)
for k in range(12): F.append((0, 1 + k, 1 + (k + 1) % 12))
for k in range(12):
    a = 1 + k; b = 1 + (k + 1) % 12; F.append((a, a + 12, b + 12, b))
ciotola = unisci("ciotola", [ciotola, maglia("fette_ciotola", V, F, ciotola.data.materials[0], None, C, spigolo=0)])

# ---- CANTINA: la brocca di terracotta, la cannella di legno con la chiave, il filo di vino
prof = [(0.0, 0.0), (0.05, 0.0), (0.056, 0.006), (0.074, 0.05), (0.078, 0.09), (0.07, 0.15), (0.045, 0.19), (0.03, 0.215), (0.031, 0.245),
        (0.037, 0.258), (0.034, 0.262), (0.026, 0.25), (0.0, 0.235)]
brocca = tornio("brocca", prof, 18, M_COTTO, None, lambda r, z: tuple(c * 0.85 for c in VETRO) if z > 0.165 else col_cotto(r, z), spigolo=50)
ansa = tubo("ansa", [(0.042, 0, 0.215), (0.07, 0, 0.225), (0.098, 0, 0.205), (0.102, 0, 0.165), (0.09, 0, 0.13), (0.072, 0, 0.115)], 0.009, M_COTTO, 6, col_cotto(0.1, 0.1))
brocca = unisci("brocca", [brocca, ansa])
M_LEGNO_C = piano("legno_cannella", (0.32, 0.20, 0.10), 0.7)
cannella = tubo("cannella", [(0, -0.01, 0), (0, 0.04, 0), (0, 0.082, 0), (0, 0.094, -0.008), (0, 0.098, -0.03)], [0.014, 0.012, 0.011, 0.009, 0.008], M_LEGNO_C, 6, (1, 1, 1))
chiave = unisci("chiave_cannella", [tubo("chiave_cannella", [(0, 0, 0.008), (0, 0, 0.03)], 0.005, M_LEGNO_C, 5, (0.85, 0.85, 0.85)),
                                    tubo("chiave_t", [(-0.026, 0, 0.032), (0.026, 0, 0.032)], 0.0055, M_LEGNO_C, 5, (0.85, 0.85, 0.85))])
M_VINO = piano("vino_getto", (0.30, 0.02, 0.05), 0.08, alfa=0.9)
getto_vino = tubo("getto_vino", [(0.0, 0.0, -k / 8) for k in range(9)], [0.0045 - 0.0012 * k / 8 for k in range(9)], M_VINO, 5)

# ---- DISPENSA: il barattolo invetriato con il coperchio, i legumi nel palmo
prof = [(0.0, 0.0), (0.05, 0.0), (0.056, 0.006), (0.064, 0.05), (0.064, 0.12), (0.056, 0.145), (0.05, 0.15), (0.05, 0.158), (0.044, 0.158), (0.044, 0.15), (0.0, 0.14)]
LEGUME = (0.62, 0.44, 0.24)
barattolo = tornio("barattolo", prof, 18, piano("barattolo", (1, 1, 1), 0.35), None,
                   lambda r, z: LEGUME if (z > 0.135 and r < 0.045) else ((0.55, 0.36, 0.12) if z > 0.02 else col_cotto(r, z)), spigolo=50)
prof = [(0.0, 0.03), (0.008, 0.03), (0.01, 0.022), (0.009, 0.014), (0.05, 0.01), (0.056, 0.004), (0.056, 0.0), (0.04, 0.0), (0.04, -0.008), (0.036, -0.008), (0.0, 0.0)]
coperchio_b = tornio("coperchio_barattolo", prof, 18, piano("coperchio_barattolo", (1, 1, 1), 0.35), None, lambda r, z: (0.55, 0.36, 0.12), spigolo=50)
V, F, C = [(0, 0, 0.018)], [], [LEGUME]
for j, (r, z) in enumerate(((0.016, 0.014), (0.03, 0.006), (0.038, 0.0))):
    for k in range(10):
        a = 2 * math.pi * k / 10; V.append((r * math.cos(a), r * math.sin(a), z)); C.append(tuple(c * rg.uniform(0.7, 1.15) for c in LEGUME))
for k in range(10): F.append((0, 1 + k, 1 + (k + 1) % 10))
for j in range(2):
    for k in range(10):
        a = 1 + j * 10 + k; b = 1 + j * 10 + (k + 1) % 10; F.append((a, a + 10, b + 10, b))
legumi = maglia("legumi", V, F, piano("legumi", (1, 1, 1), 0.6), None, C, spigolo=0)

# ---- FORNO: il chiusino di lamiera con la maniglia, la pala, la pagnotta (dentro, si vedrà con la bocca vera)
M_LAMIERA = piano("lamiera", (0.16, 0.15, 0.14), 0.7, metallo=0.4)
sag = [(-0.185, 0.0), (0.185, 0.0)] + tondo(0.0, 0.175, 0.185, 0.0, math.pi, 10)
chiusino = lastra("chiusino", sag, 0.012, M_LAMIERA, U=(1, 0, 0), V=(0, 0, 1), col=(1, 1, 1), spigolo=50)
for v in chiusino.data.vertices: v.co.y = -v.co.y              # la lastra cresce verso +Y (dalla bocca verso la nonna)
chiusino.data.flip_normals()
maniglia = tubo("maniglia", [(-0.06, 0.012, 0.19), (-0.055, 0.045, 0.19), (0.055, 0.045, 0.19), (0.06, 0.012, 0.19)], 0.006, M_FERRO, 5, (1, 1, 1))
chiusino = unisci("chiusino", [chiusino, maniglia])
M_PALA = piano("pala", (0.52, 0.38, 0.22), 0.75)
# la pala: origine al bordo della paletta (che sta a terra quando è appoggiata), il manico verso +Z, lo spessore verso -Y
pala_l = lastra("pala", tondo(0.0, 0.11, 0.11, -math.pi, 0, 6) + [(0.11, 0.2), (0.03, 0.27), (-0.03, 0.27), (-0.11, 0.2)],
                0.007, M_PALA, U=(1, 0, 0), V=(0, 0, 1), col=(1, 1, 1))
manico_p = tubo("manico_pala", [(0, -0.0035, 0.26), (0, -0.0035, 0.6), (0, -0.0035, 1.0), (0, -0.0035, 1.04)], [0.015, 0.014, 0.014, 0.012], M_PALA, 6, (0.9, 0.9, 0.9))
pala = unisci("pala", [pala_l, manico_p])
M_PANE = piano("pagnotta", (1, 1, 1), 0.8)
V, F, C = [], [], []
for j in range(8):
    th = math.pi / 2 * j / 7
    for i in range(16):
        a = 2 * math.pi * i / 16; r = 0.11 * math.cos(th) ** 0.7; z = 0.075 * math.sin(th)
        taglio = (abs(math.sin(a)) < 0.12 or abs(math.cos(a)) < 0.12) and 0.25 < r / 0.11 < 0.85
        V.append((r * math.cos(a), r * math.sin(a), z - (0.006 if taglio else 0)))
        k = 0.55 + 0.45 * math.sin(th)
        C.append((0.80, 0.62, 0.34) if taglio else (0.62 * k + 0.1, 0.36 * k + 0.04, 0.12 * k))
for j in range(7):
    for i in range(16):
        a = j * 16 + i; b = j * 16 + (i + 1) % 16; F.append((a, b, b + 16, a + 16))
F.append(tuple(range(15, -1, -1)))
pagnotta = maglia("pagnotta", V, F, M_PANE, None, C, spigolo=0)

# ------------------------------------------------------------------ esporta
fatti += [conca, conca_acqua, getto, gancio, matassa, cesto, cesto_manico, cicoria, mestolo, coperchio, brodo, spianatoia, pasta, farina, velo,
          tovaglietta, piatto, forchetta, coltello, bicchiere, tagliere, coltello_cucina, zucchina, fetta, ciotola,
          brocca, cannella, chiave, getto_vino, barattolo, coperchio_b, legumi, chiusino, pala, pagnotta]
for o in fatti: o.location = (0, 0, 0)
tri = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in fatti}
esporta_glb(os.path.join(lav, "oggetti-scena.glb"), fatti, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(lav, "oggetti-scena.blend"))
print("oggetti di scena:", tri, "totale", sum(tri.values()), "triangoli")
