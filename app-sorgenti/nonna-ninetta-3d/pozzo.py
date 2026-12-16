"""12 · Il pozzo della piazza, modellato da zero: è il cuore della masseria (l'origine delle coordinate è qui).

  run.sh pozzo.py -- <cartella di lavoro> <cartella dei modelli del gioco>

Com'è fatto un pozzo delle masserie salentine, e come l'ho rifatto:
- il basamento tondo di lastre di pietra (chianche), un gradino basso con lo spigolo consumato;
- la «vera» in pietra leccese: zoccolo, toro, fusto e cimasa sporgente, scolpiti al tornio (profilo fatto ruotare),
  in otto conci con le fughe sottili; dentro, la canna scura e l'acqua in fondo;
- l'arco in ferro battuto con i riccioli e la carrucola appesa in cima, la ruota nel piano dell'arco;
- le misure stanno in misure_pozzo.py, perché servono anche a chi anima la nonna;
- il secchio di rame battuto, il suo manico e l'acqua che porta: NON stanno più in pozzo.glb. Sono oggetti di scena
  (LAV/oggetti-pozzo.glb): li muove la nonna quando tira su l'acqua (animazioni/scene_pozzo.py) e la corda la tende
  il gioco fotogramma per fotogramma, dal secchio alla carrucola alle sue mani;
- la pila (abbeveratoio) scavata in un blocco unico, accanto al pozzo, con l'acqua dentro.
Le tessiture (pietra leccese a conci, lastre del basamento) sono generate qui con il rumore di rumore.py: nessuna
immagine di terzi. Il colore dei vertici fa da ombra di contatto (più scuro in basso, nelle fughe e dentro la canna).
Scrive pozzo.glb nei modelli del gioco e pozzo-base.glb (solo il basamento, per le altezze) nella cartella di lavoro.
"""
import bpy, bmesh, os, sys, math
import numpy as np
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
from rumore import fbm, voronoi, sasso, normali, sl, salva_normali, N
from PIL import Image
from scipy import ndimage

lav, dest = argomenti()[:2]
lp = os.path.join(lav, "pozzo"); os.makedirs(lp, exist_ok=True)
pulisci()
rg = np.random.default_rng(12)

# ------------------------------------------------------------------ misure (metri, Blender: Z in alto)
from misure_pozzo import *

# ------------------------------------------------------------------ tessiture
def salva(percorso, rgb, q=82):
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8), "RGB").save(percorso, quality=q, method=6)

def leccese(giunti=True, nome="leccese"):
    """pietra leccese a conci: 1 m × 1 m, fughe verticali a u = 0 e 0.5 (otto conci sul giro della vera);
    senza giunti è la stessa pietra in un blocco solo (la pila)"""
    n = N; u = (np.arange(n) + 0.5) / n; U, V = np.meshgrid(u, u)
    n1, n2, n3 = fbm(201, 2.2, 1), fbm(202, 1.2, 8), fbm(203, 0.7, 40)
    # segni dello scalpello: rumore stirato in diagonale, diverso per ogni concio
    sc = ndimage.gaussian_filter(fbm(204, 0.4, 60), (0.6, 5.0))
    pori = sasso(205, 260, 0.0012, 0.003)
    concio = (U >= 0.5).astype(int)
    fuga_u = np.minimum(np.abs(U - 0.5), np.minimum(U, 1 - U)) * 1.0        # in metri
    fuga = 1 - sl(fuga_u + 0.001 * n2, 0.0012, 0.0045)
    if not giunti: fuga = np.zeros_like(fuga); concio = np.zeros_like(concio)
    h = 0.55 + 0.12 * n1 * 0.3 + 0.05 * sc - 0.35 * pori - 0.6 * fuga
    base = np.array([0.85, 0.79, 0.65])
    tono = np.where(concio[..., None] == 1, 1.0, 0.97) * (0.93 + 0.07 * sl(n1, -2, 2))[..., None]
    c = base * tono * (1 - 0.05 * sl(sc, 0, 2))[..., None]
    miele = sl(fbm(206, 1.8, 2), 0.3, 1.8)                                  # patina color miele
    c = c * (1 - 0.3 * miele[..., None]) + np.array([0.80, 0.66, 0.46]) * 0.3 * miele[..., None]
    nero = sl(fbm(207, 1.6, 3), 1.2, 2.2)                                   # licheni scuri
    c = c * (1 - 0.55 * nero[..., None]) + np.array([0.36, 0.35, 0.31]) * 0.55 * nero[..., None]
    oro = sl(fbm(208, 1.0, 12), 2.0, 2.6)                                   # licheni arancioni, rari
    c = c * (1 - 0.6 * oro[..., None]) + np.array([0.85, 0.55, 0.18]) * 0.6 * oro[..., None]
    c *= (1 - 0.18 * pori)[..., None]
    c = c * (1 - 0.75 * fuga[..., None]) + np.array([0.52, 0.47, 0.39]) * 0.75 * fuga[..., None]
    salva(os.path.join(lp, nome + ".webp"), c)
    salva_normali(os.path.join(lp, nome + "-n.webp"), normali(ndimage.gaussian_filter(h, 0.6), 5))

def basamento(n=1024):
    """le lastre del basamento viste dall'alto: due giri di lastre (8 dentro, 14 fuori), 2.6 m × 2.6 m"""
    u = (np.arange(n) + 0.5) / n * 2 * 1.3 - 1.3; X, Y = np.meshgrid(u, -u)
    r = np.hypot(X, Y); a = np.arctan2(Y, X)
    n1 = fbm(211, 2.0, 1, n); n2 = fbm(212, 2.4, 2, n); n3 = fbm(213, 1.6, 3, n)
    giro = r > 0.88 + 0.01 * n2
    k = np.where(giro, 14, 8); fase = np.where(giro, 0.21, 0.0)
    t = (a / (2 * np.pi) * k + fase + 0.015 * n2) % 1.0
    d_rad = np.minimum(t, 1 - t) * (2 * np.pi * r / k)                      # distanza in metri dalla fuga radiale
    d_anel = np.abs(r - 0.88 - 0.01 * n2)
    d_bordo = np.abs(r - 0.47)
    d = np.minimum(np.minimum(d_rad, d_anel), d_bordo)
    fuga = 1 - sl(d, 0.004, 0.012)
    lastra = (np.floor(a / (2 * np.pi) * k + fase) + 100 * giro).astype(int)
    tono = np.random.default_rng(214).uniform(-1, 1, 400)[lastra % 400]
    usura = sl(-n3, 0.2, 1.6) * sl(r, 1.3, 0.6)                             # dove si cammina la pietra è più chiara
    c = np.array([0.74, 0.70, 0.62]) * (1 + 0.06 * tono[..., None]) * (0.92 + 0.08 * sl(n1, -2, 2))[..., None]
    c = c * (1 - 0.25 * usura[..., None]) + np.array([0.86, 0.82, 0.74]) * 0.25 * usura[..., None]
    nero = sl(fbm(215, 1.5, 4, n), 1.0, 2.2) * sl(r, 0.9, 1.25)
    c = c * (1 - 0.5 * nero[..., None]) + np.array([0.34, 0.33, 0.30]) * 0.5 * nero[..., None]
    muschio = fuga * sl(fbm(216, 1.2, 6, n), -0.2, 1.0)
    c = c * (1 - fuga[..., None]) + (np.array([0.30, 0.27, 0.22]) * (1 - muschio) [..., None] + np.array([0.28, 0.34, 0.16]) * muschio[..., None]) * fuga[..., None]
    h = 0.6 - 0.6 * fuga + 0.03 * n2 + 0.08 * tono * 0.3
    salva(os.path.join(lp, "basamento.webp"), c)
    salva_normali(os.path.join(lp, "basamento-n.webp"), normali(ndimage.gaussian_filter(h, 1.0), 6))

# ---- il secchio di rame: profilo (r, z) dal fondo, su per la parete, il bordo arrotolato, giù per l'interno.
# Serve qui perché la tessitura del secchio segue il profilo (v = metri lungo il profilo / lunghezza totale).
PROF_S = [(0.0, 0.004), (0.074, 0.0), (0.084, 0.003), (0.089, 0.011),              # fondo e spigolo del fondo
          (0.094, 0.06), (0.0965, 0.098), (0.1005, 0.102), (0.1005, 0.110), (0.0975, 0.114),  # costola a metà
          (0.1035, 0.196), (0.107, 0.207), (0.113, 0.213), (0.1165, 0.221), (0.115, 0.229),  # bordo arrotolato
          (0.109, 0.232), (0.1035, 0.227), (0.1005, 0.218),
          (0.087, 0.024), (0.07, 0.016), (0.0, 0.017)]                                 # interno stagnato
_s = [0.0]
for (r1, z1), (r2, z2) in zip(PROF_S[:-1], PROF_S[1:]): _s.append(_s[-1] + math.hypot(r2 - r1, z2 - z1))
V_PROF = [x / _s[-1] for x in _s]
V_BORDO = V_PROF[13]                                  # la cima del bordo: prima è fuori, dopo è dentro

def rame(n=256):
    """rame battuto a mano: le botte del martello (celle di Voronoi a conca), la patina bruna più forte in basso e
    nelle conche, i dorsi lucidati dall'uso, qualche macchia di verderame; dentro è stagnato, consumato e scuro in fondo"""
    u = (np.arange(n) + 0.5) / n; U, Vv = np.meshgrid(u, 1 - u)               # riga 0 = v alto (come in Blender)
    d1, d2, idc = voronoi(301, 30, n, 0.9)
    conca = np.clip(d1 / 0.62, 0, 1) ** 2                                     # 0 al centro della botta, 1 sul dorso
    n1, n2, n3 = fbm(302, 2.0, 2, n), fbm(303, 1.4, 4, n), fbm(304, 1.0, 20, n)
    fuori = (Vv < V_BORDO).astype(float); dentro = 1 - fuori
    bordo = sl(-np.abs(Vv - V_BORDO), -0.08, -0.01)                           # il bordo arrotolato, lucidato dalle mani
    # il colore di un metallo è quello che riflette: il rame vivo è rosa salmone chiaro (sRGB ~0,98 0,82 0,76), non
    # arancio scuro, che da lontano sembrava terracotta; qui un po' più carico, il rame lavorato non è uno specchio
    lucido = np.array([0.92, 0.62, 0.48]); bruno = np.array([0.62, 0.35, 0.24]); scuro = np.array([0.30, 0.16, 0.10])
    pat = np.clip(0.32 + 0.16 * n1 + 0.32 * sl(Vv, 0.35, 0.0) - 0.30 * conca, 0, 1)   # patina: in basso e nelle conche
    c = lucido * (1 - pat[..., None]) + bruno * pat[..., None]
    c = c * (1 - 0.5 * sl(Vv, 0.06, 0.0)[..., None]) + scuro * 0.5 * sl(Vv, 0.06, 0.0)[..., None]   # il fondo, annerito
    c *= (0.9 + 0.1 * sl(n3, -2, 2))[..., None]
    verde = sl(n2, 1.1, 1.9) * (sl(Vv, 0.14, 0.03) + sl(Vv, V_BORDO - 0.12, V_BORDO - 0.04) * 0.6) * fuori
    c = c * (1 - 0.7 * verde[..., None]) + np.array([0.36, 0.55, 0.45]) * 0.7 * verde[..., None]
    c = c * (1 - 0.8 * bordo[..., None]) + np.array([0.98, 0.80, 0.68]) * 0.8 * bordo[..., None]
    # dentro: stagno grigio, consumato dove si vede il rame, sempre più scuro verso il fondo
    stagno = np.array([0.80, 0.80, 0.78]) * (0.9 + 0.1 * sl(n3, -2, 2))[..., None]
    via = sl(n1 + 0.25 * n3, 1.1, 1.9) * 0.8                                 # lo stagno consumato: si vede il rame
    ci = stagno * (1 - via[..., None]) + lucido * 0.8 * via[..., None]
    ci *= (1 - 0.45 * sl(Vv, V_BORDO + 0.1, 0.98))[..., None]   # lo stagno chiaro: da lontano un anello d'argento
    c = c * fuori[..., None] + ci * dentro[..., None]
    h = 0.55 * conca * (fuori + 0.3 * dentro) + 0.04 * n3
    salva(os.path.join(lp, "rame.webp"), c, 86)
    salva_normali(os.path.join(lp, "rame-n.webp"), normali(ndimage.gaussian_filter(h, 0.7), 2.4))

leccese(); leccese(False, "leccese-pieno"); basamento(); rame()

# ------------------------------------------------------------------ materiali
def mat_tex(nome, img, img_n, ruvido, forza=1.0):
    m = materiale_pbr(nome, os.path.join(lp, img), os.path.join(lp, img_n), ruvido, forza)
    return m

def mat_piano(nome, rgb, ruvido, metallo=0.0):
    m = bpy.data.materials.new(nome); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = ruvido
    b.inputs["Metallic"].default_value = metallo
    return m

M_PIETRA = mat_tex("pietra_leccese", "leccese.webp", "leccese-n.webp", 0.86)
M_PILA = mat_tex("pila", "leccese-pieno.webp", "leccese-pieno-n.webp", 0.88)
M_BASE = mat_tex("basamento", "basamento.webp", "basamento-n.webp", 0.9)
M_FERRO = mat_piano("ferro", (0.035, 0.031, 0.028), 0.55, 0.35)
M_RAME = mat_tex("rame", "rame.webp", "rame-n.webp", 0.28)      # rame battuto: metallo vero, la patina è nella tessitura
M_RAME.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 1.0
M_CORDA = mat_piano("corda", (0.50, 0.40, 0.27), 0.95)
M_ACQUA = mat_piano("acqua_pozzo", (0.012, 0.03, 0.03), 0.06)
M_CANNA = mat_piano("canna", (0.10, 0.09, 0.07), 0.95)

def oggetto(nome, V, F, UV=None, mat=None, col=None, liscio=True, spigolo=35):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(v) for v in V], [], [tuple(f) for f in F]); me.update()
    ob = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(ob)
    if mat: me.materials.append(mat)
    if UV is not None:
        uvl = me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            for li, vi in zip(p.loop_indices, p.vertices): uvl.data[li].uv = UV[vi]
    if col is not None:
        ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        for p in me.polygons:
            for li, vi in zip(p.loop_indices, p.vertices): ca.data[li].color = (col[vi], col[vi], col[vi], 1.0)
    for p in me.polygons: p.use_smooth = liscio
    if liscio and spigolo:
        bm = bmesh.new(); bm.from_mesh(me)
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(spigolo): e.smooth = False
        bm.to_mesh(me); bm.free()
    return ob

def tornio(nome, prof, seg, mat, u_giro, col_fn, a0=0.0):
    """ruota il profilo [(r, z, spigolo?)] intorno all'asse Z; u = metri lungo il giro / u_giro tessere, v = metri lungo il profilo"""
    s = [0.0]
    for (r1, z1, *_), (r2, z2, *_) in zip(prof[:-1], prof[1:]): s.append(s[-1] + math.hypot(r2 - r1, z2 - z1))
    V, UV, C, F = [], [], [], []
    for j in range(seg + 1):
        a = a0 + 2 * math.pi * j / seg
        for i, (r, z, *_) in enumerate(prof):
            V.append((r * math.cos(a), r * math.sin(a), z)); UV.append((j / seg * u_giro, s[i])); C.append(col_fn(r, z))
    n = len(prof)
    for j in range(seg):
        for i in range(n - 1):
            a = j * n + i; F.append((a, a + 1, a + 1 + n, a + n))
    return oggetto(nome, V, F, UV, mat, C, spigolo=38)

# ---- basamento: disco con il gradino arrotondato (UV dall'alto, la tessitura delle lastre)
prof_b = [(0.0, ZB), (RI - 0.02, ZB), (RB - 0.05, ZB), (RB - 0.012, ZB - 0.008), (RB, ZB - 0.03), (RB + 0.01, ZB - 0.08), (RB + 0.03, Z0 - 0.06)]
V, UV, C, F = [], [], [], []
seg = 72; n = len(prof_b)
for j in range(seg + 1):
    a = 2 * math.pi * j / seg
    for i, (r, z) in enumerate(prof_b):
        x, y = r * math.cos(a), r * math.sin(a)
        V.append((x, y, z)); UV.append(((x + 1.3) / 2.6, (y + 1.3) / 2.6))
        C.append(1.0 if z >= ZB - 0.01 else 0.8 - 0.25 * (ZB - z) / 0.15)
for j in range(seg):
    for i in range(n - 1):
        a = j * n + i; F.append((a, a + 1, a + 1 + n, a + n))
base = oggetto("basamento", V, F, UV, M_BASE, C, spigolo=50)

# ---- la vera: zoccolo, toro, fusto (appena rastremato), cimasa, labbro e canna
def col_vera(r, z):
    c = 0.62 + 0.38 * min(1, (z - ZB) / 0.35)            # ombra di contatto alla base
    if r < RI + 0.005: c = 0.35 + 0.5 * max(0, min(1, (z - (ZB - 0.3)) / 0.6))
    if r > 0.66 * FV and abs(z - (ZC - 0.07)) < 0.03: c *= 0.85
    return max(0.2, min(1.0, c))
v_ = lambda r: r * FV
prof_v = [(RI, ZB - 0.70), (RI, ZC - 0.02), (RI + 0.02, ZC), (R_PIANO, ZC + 0.008), (v_(0.655), ZC - 0.005), (R_FUORI, ZC - 0.03),
          (v_(0.66), ZC - 0.06), (v_(0.63), ZC - 0.075), (v_(0.605), ZC - 0.085), (v_(0.598), ZC - 0.10),
          (v_(0.585), ZB + 0.45), (v_(0.592), ZB + 0.20), (v_(0.60), ZB + 0.165), (v_(0.625), ZB + 0.15), (v_(0.64), ZB + 0.125),
          (v_(0.643), ZB + 0.10), (v_(0.63), ZB + 0.08), (v_(0.66), ZB + 0.07), (v_(0.665), ZB + 0.0), (v_(0.665), ZB - 0.02)]
vera = tornio("vera", prof_v, 64, M_PIETRA, 3.0, col_vera, a0=math.pi / 16)   # 3 m di giro: sei conci

# ---- dentro la canna: fondo scuro e acqua
prof_c = [(RI - 0.001, ZB - 0.69), (RI - 0.001, ZW - 0.4), (0.0, ZW - 0.4)]
canna = tornio("canna", prof_c, 32, M_CANNA, 1.0, lambda r, z: 0.4)
V = [(0, 0, ZW)] + [(RI * math.cos(2 * math.pi * j / 32), RI * math.sin(2 * math.pi * j / 32), ZW) for j in range(32)]
F = [(0, 1 + j, 1 + (j + 1) % 32) for j in range(32)]
acqua = oggetto("acqua_pozzo", V, F, None, M_ACQUA, None, spigolo=0)

# ---- ferro: tubo lungo una polilinea (sezione quadra smussata, come il ferro battuto)
def tubo(nome, P, raggio, mat, lati=6, chiuso=False):
    P = [Vector(p) for p in P]; V, F = [], []
    up = Vector((0, 0, 1))
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        a = up if abs(t.dot(up)) < 0.95 else Vector((1, 0, 0))
        b1 = t.cross(a).normalized(); b2 = t.cross(b1).normalized()
        for k in range(lati):
            ang = 2 * math.pi * k / lati + math.pi / lati
            V.append(tuple(p + (b1 * math.cos(ang) + b2 * math.sin(ang)) * raggio))
    for i in range(len(P) - 1):
        for k in range(lati):
            a = i * lati + k; b = i * lati + (k + 1) % lati; F.append((a, b, b + lati, a + lati))
    if not chiuso:
        F.append(tuple(range(lati - 1, -1, -1))); F.append(tuple((len(P) - 1) * lati + k for k in range(lati)))
    return oggetto(nome, V, F, None, mat, None, spigolo=60)

ferri = []
for sg in (1, -1):
    # montante: entra nella vera, sale, poi l'arco fino in cima
    P = [(sg * RA, 0, ZB + 0.25), (sg * RA, 0, ZM)]
    for k in range(1, 25):
        a = math.pi / 2 * k / 24
        P.append((sg * RA * math.cos(a), 0, ZM + RA * math.sin(a)))
    ferri.append(tubo("montante", P, 0.017, M_FERRO))
    # staffe che tengono il montante alla pietra
    for z in (ZB + 0.30, ZC - 0.16):
        ferri.append(tubo("staffa", [(sg * (RA + 0.012), -0.03, z), (sg * (RA + 0.012), 0.03, z)], 0.012, M_FERRO))
    # ricciolo a «C» fra montante e arco (spirale che si chiude verso il centro)
    cx, cz = sg * (RA - 0.17), ZM - 0.02
    S = []
    for k in range(40):
        t = k / 39; ang = math.pi * (0.5 + 2.2 * t); rr = 0.16 * (1 - 0.72 * t)
        S.append((cx + sg * rr * math.cos(ang) * -1, 0, cz + rr * math.sin(ang)))
    ferri.append(tubo("ricciolo", S, 0.009, M_FERRO))
    S = []
    for k in range(30):
        t = k / 29; ang = -math.pi * (0.5 + 2.0 * t); rr = 0.11 * (1 - 0.7 * t)
        S.append((sg * (0.16 + rr * math.cos(ang)), 0, ZA - 0.2 + rr * math.sin(ang)))
    ferri.append(tubo("ricciolo_alto", S, 0.008, M_FERRO))
# croce in cima, piccola
ferri.append(tubo("croce", [(0, 0, ZA), (0, 0, ZA + 0.2)], 0.01, M_FERRO))
ferri.append(tubo("croce", [(-0.06, 0, ZA + 0.13), (0.06, 0, ZA + 0.13)], 0.009, M_FERRO))

# ---- carrucola: gancio, forcella e ruota con la gola. La ruota sta nel piano dell'arco (l'asse punta verso chi
# tira): la corda scende a sinistra e a destra del centro, e chi guarda il pozzo di fronte vede la ruota tonda.
ferri.append(tubo("gancio", [(0, 0, ZA), (0, 0, ZA - 0.07)], 0.009, M_FERRO))
for sy in (1, -1):
    ferri.append(tubo("forcella", [(0, 0, ZA - 0.07), (0, sy * 0.03, ZA - 0.11), (0, sy * 0.03, ZR)], 0.008, M_FERRO))
prof_r = [(0.012, 0.022), (RR, 0.022), (RR - 0.006, 0.012), (R_GOLA, 0.0), (RR - 0.006, -0.012), (RR, -0.022), (0.012, -0.022)]
V, F = [], []
for j in range(33):
    a = 2 * math.pi * j / 32
    for (r, x) in prof_r: V.append((-r * math.cos(a), x, ZR + r * math.sin(a)))
n = len(prof_r)
for j in range(32):
    for i in range(n - 1):
        a = j * n + i; F.append((a, a + n, a + 1 + n, a + 1))
ruota = oggetto("ruota", V, F, None, M_FERRO, None, spigolo=50)
ferri.append(tubo("asse", [(0, -0.04, ZR), (0, 0.04, ZR)], 0.007, M_FERRO))

# ---- secchio di rame, con il manico e la sua acqua: oggetti di scena, modellati intorno all'origine (il fondo del
# secchio in 0,0,0) ed esportati a parte. Nel gioco li muove l'animazione della nonna al pozzo.
SX, SY = 0.0, 0.0; ZS = 0.0
V, UV, F = [], [], []
seg = 36; n = len(PROF_S)
for j in range(seg + 1):
    a = 2 * math.pi * j / seg
    for i, (r, z) in enumerate(PROF_S): V.append((SX + r * math.cos(a), SY + r * math.sin(a), ZS + z)); UV.append((j / seg, V_PROF[i]))
for j in range(seg):
    for i in range(n - 1):
        a = j * n + i; F.append((a, a + n, a + 1 + n, a + 1))
secchio = oggetto("secchio", V, F, UV, M_RAME, None, spigolo=70)
# le due orecchie ribattute dove il manico entra nel secchio (una piastrina e il ribattino)
for sx in (-1, 1):
    V = []; F = []
    x0 = SX + sx * 0.1045; y0, z0 = SY, ZS + 0.192
    for dz, w in ((0.0, 0.012), (0.034, 0.012)):
        for dy in (-w, w):
            V += [(x0, y0 + dy, z0 + dz), (x0 + sx * 0.006, y0 + dy, z0 + dz)]
    F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (1, 5, 7, 3), (0, 2, 6, 4)]
    o = oggetto("orecchia", V, F, [(0.5, V_BORDO - 0.06)] * 8, M_RAME, None, liscio=False)
    secchio.select_set(False)
    bpy.context.view_layer.objects.active = secchio
    o.select_set(True); secchio.select_set(True); bpy.ops.object.join(); bpy.ops.object.select_all(action="DESELECT")
secchio.name = "secchio"
# l'acqua del secchio: un disco intorno all'origine (il gioco lo mette all'altezza giusta e lo fa comparire quando è pieno)
M_ACQUA_S = mat_piano("acqua_secchio", (0.05, 0.13, 0.14), 0.05)
V = [(0, 0, 0)] + [(0.0985 * math.cos(2 * math.pi * k / seg), 0.0985 * math.sin(2 * math.pi * k / seg), 0) for k in range(seg)]
acqua_s = oggetto("secchio_acqua", V, [(0, 1 + k, 1 + (k + 1) % seg) for k in range(seg)], None, M_ACQUA_S, None, spigolo=0)
# manico ad arco, dritto: l'origine è sull'asse delle orecchie (a 21,2 cm dal fondo), così ruota come un manico vero
H = [(0.108 * math.cos(math.pi * k / 16), 0, S_ARCO * math.sin(math.pi * k / 16)) for k in range(17)]
manico = tubo("secchio_manico", H, 0.006, M_FERRO)

# ---- la pila (abbeveratoio): un blocco unico di leccese scavato, accanto al pozzo (nel gioco a x -1.85, z -0.3).
# Pareti spesse 8 cm, appena svasate in alto, spigoli arrotondati dall'uso, vasca con il fondo stondato; l'acqua
# dieci centimetri sotto l'orlo, con la riga verde delle alghe; la base scura dove tocca terra.
def pila():
    L, W, Hh, P, E, ZA_ = 1.00, 0.52, 0.42, 0.27, 0.085, 0.32
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector((W, L, Hh)), verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector((0, 0, Hh / 2)), verts=bm.verts)
    for v in bm.verts:                                       # svasata: in alto 2 cm in più per lato
        if v.co.z > Hh - 0.01: v.co.x *= 1 + 0.04 / W; v.co.y *= 1 + 0.04 / L
    top = [f for f in bm.faces if f.normal.z > 0.9 and f.calc_center_median().z > Hh / 2][0]
    bmesh.ops.inset_region(bm, faces=[top], thickness=E, depth=0)
    ex = bmesh.ops.extrude_face_region(bm, geom=[top])
    vv = [g for g in ex["geom"] if isinstance(g, bmesh.types.BMVert)]
    if top.is_valid: bmesh.ops.delete(bm, geom=[top], context="FACES_ONLY")   # l'estrusione lascia la faccia di partenza
    bmesh.ops.translate(bm, vec=Vector((0, 0, -P)), verts=vv)
    for v in vv: v.co.x *= 0.9; v.co.y *= 0.95                # pareti interne a scarpa
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -0.9 and f.calc_center_median().z < 0.01], context="FACES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    sp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.5]
    bmesh.ops.bevel(bm, geom=sp, offset=0.022, segments=3, affect="EDGES", clamp_overlap=True, profile=0.5)
    for z in (0.035, 0.08, ZA_ - 0.012, ZA_ + 0.014):         # righe di vertici per i colori (terra, acqua)
        g = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=g, plane_co=(0, 0, z), plane_no=(0, 0, 1))
    me = bpy.data.meshes.new("pila"); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new("pila", me); bpy.context.collection.objects.link(ob); me.materials.append(M_PILA)
    uvl = me.uv_layers.new(name="UVMap"); ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    xi, yi = W / 2 + 0.02 - E, L / 2 + 0.02 - E               # metà della vasca all'orlo
    for p in me.polygons:
        nn = p.normal
        for li, vi in zip(p.loop_indices, p.vertices):
            v = me.vertices[vi].co
            if abs(nn.z) > 0.7: uvl.data[li].uv = (v.x + 0.31, v.y + 0.62)
            elif abs(nn.x) >= abs(nn.y): uvl.data[li].uv = (v.y + 0.62, v.z + 0.13)
            else: uvl.data[li].uv = (v.x + 0.31, v.z + 0.13)
            dentro = abs(v.x) < xi - 0.004 and abs(v.y) < yi - 0.004 and v.z < Hh - 0.004
            if dentro and v.z < ZA_ - 0.006:                    # sott'acqua: scuro e verdastro, più giù più scuro
                k = 0.55 + 0.25 * (v.z - (Hh - P)) / (ZA_ - Hh + P); c = (0.80 * k, 0.86 * k, 0.68 * k)
            elif dentro and v.z < ZA_ + 0.02:                   # la riga delle alghe sul pelo dell'acqua
                c = (0.42, 0.50, 0.30)
            elif dentro:                                         # sopra l'acqua: bagnata, un po' più scura
                c = (0.80, 0.78, 0.74)
            else:                                                # fuori: più scura in basso, chiara sull'orlo consumato
                k = 0.52 + 0.48 * min(1.0, v.z / 0.12)
                if v.z < 0.05: c = (0.62 * k + 0.08, 0.64 * k + 0.08, 0.50 * k + 0.08)   # umido e un filo di muschio
                else: c = (k, k * 0.99, k * 0.96)
            ca.data[li].color = (*c, 1)
    for p in me.polygons: p.use_smooth = True
    bm = bmesh.new(); bm.from_mesh(me)
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(50): e.smooth = False
    bm.to_mesh(me); bm.free()
    # l'acqua: un piano appena più largo della vasca a quell'altezza (le pareti la chiudono)
    t = (Hh - ZA_) / P; ax, ay = xi * (1 - 0.1 * t) + 0.004, yi * (1 - 0.05 * t) + 0.004
    acq = oggetto("acqua_pila", [(-ax, -ay, ZA_), (ax, -ay, ZA_), (ax, ay, ZA_), (-ax, ay, ZA_)],
                  [(0, 1, 2, 3)], None, M_ACQUA, None, spigolo=0)
    for o in (ob, acq):
        o.location = (-1.85, 0.30, Z0 - 0.06); o.rotation_euler = (0, 0, 0.12)
    return [ob, acq]
pile = pila()

# ------------------------------------------------------------------ esporta
tutti = [base, vera, canna, acqua, ruota] + ferri + pile
for o in tutti:
    o.select_set(True)
# unisco per materiale: meno oggetti, meno chiamate di disegno
gruppi = {}
for o in tutti: gruppi.setdefault(o.data.materials[0].name, []).append(o)
finali = []
for nome, obs in gruppi.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1: bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obs[0].name = "pozzo_" + nome; finali.append(obs[0])
tri = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in finali)
esporta_glb(os.path.join(dest, "pozzo.glb"), finali, export_vertex_color="ACTIVE")
esporta_glb(os.path.join(lav, "pozzo-base.glb"), [o for o in finali if o.name == "pozzo_basamento"])
# gli oggetti di scena del pozzo (li raccoglie oggetti_scena.py insieme a quelli degli altri luoghi)
esporta_glb(os.path.join(lav, "oggetti-pozzo.glb"), [secchio, acqua_s, manico])
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(lav, "pozzo.blend"))
print("pozzo triangoli", tri, "oggetti", [o.name for o in finali])
