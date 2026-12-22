"""Il forno a cupola della cucina, rifatto (terzo giro): basamento di conci, lastra, mensola di pietra, cupola
intonacata, arco di pietra leccese, bocca annerita con la brace, sportello di ferro appoggiato di lato, pala e scopa.
La bocca è dove stava prima (la nonna ci lavora davanti). Colori nei vertici (lineari), niente immagini: la grana
la mette Godot. Uso, da godot/:  python casa/strumenti/forno.py   (bpy come libreria) -> modelli/interni-forno.glb"""
import math, random
import bpy, bmesh
from mathutils import Matrix, Vector, noise

bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(7)

# coordinate Blender (Z in alto): x = x di Godot, y = -z di Godot
FC = Vector((-2.7, 1.9, 0.0))                       # centro della cupola (come app-sorgenti/.../interni.py)
RB = Matrix.Rotation(math.radians(-59.7) - math.pi / 2, 3, "Z")   # +y locale = verso la bocca
SOGLIA = 0.95


def loc(x, y, z):
    return FC + RB @ Vector((x, y, z))


materiali = {}
pezzi = {}   # nome materiale -> [vertici, facce, colori per vertice]


def mat(nome, ruvido=0.95, metallo=0.0):
    if nome not in materiali:
        m = bpy.data.materials.new(nome)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        a = m.node_tree.nodes.new("ShaderNodeVertexColor")
        a.layer_name = "Col"
        m.node_tree.links.new(a.outputs["Color"], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = ruvido
        b.inputs["Metallic"].default_value = metallo
        materiali[nome] = m
        pezzi[nome] = [[], [], []]
    return pezzi[nome]


mat("forno_pietra"); mat("forno_calce"); mat("forno_camera", 1.0); mat("forno_brace", 1.0)
mat("forno_ferro", 0.45, 0.7); mat("forno_legno", 0.7)


def aggiungi(nome, verts, facce, colore):
    """colore: tupla oppure funzione(punto) -> tupla"""
    v, f, c = pezzi[nome]
    k = len(v)
    for p in verts:
        v.append(Vector(p))
        c.append(colore(Vector(p)) if callable(colore) else colore)
    f.extend([tuple(i + k for i in face) for face in facce])


def tinta(base, scarto=0.08):
    k = random.uniform(1 - scarto, 1 + scarto)
    return (base[0] * k, base[1] * k, base[2] * k)


def smussato(nome, angoli, colore, smusso=0.012, segmenti=1):
    """un concio: otto angoli (quattro sotto, quattro sopra, stesso giro) con gli spigoli arrotondati"""
    bm = bmesh.new()
    v = [bm.verts.new(p) for p in angoli]
    for f in [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]:
        bm.faces.new([v[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if smusso > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=smusso, segments=segmenti, affect="EDGES", profile=0.6)
    bm.verts.ensure_lookup_table(); bm.verts.index_update()
    aggiungi(nome, [x.co.copy() for x in bm.verts], [[x.index for x in f.verts] for f in bm.faces], colore)
    bm.free()


def cassa(nome, x0, x1, y0, y1, z0, z1, colore, smusso=0.012, giro=None):
    p = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
    if giro:
        p = [giro(*q) for q in p]
    smussato(nome, [Vector(q) for q in p], colore, smusso)


PIETRA = (0.66, 0.57, 0.40)      # pietra leccese
TUFO = (0.56, 0.47, 0.32)
FUGA = (0.26, 0.23, 0.17)
CALCE = (0.76, 0.73, 0.64)
FERRO = (0.11, 0.11, 0.115)
LEGNO = (0.36, 0.21, 0.09)


def annerisci(c, p, forza=1.0):
    """il nero del fumo sopra la bocca, a chiazze"""
    q = RB.inverted() @ (p - FC)
    d = math.hypot(q.x / 0.23, (q.z - 1.36) / 0.26)
    n = noise.noise(p * 9.0) * 0.35
    k = max(0.0, min(1.0, (1.25 - d + n) * 1.1)) * forza * (1.0 if q.y > 0.3 else 0.0) * (1.0 if q.z > 1.05 else 0.3)
    return tuple(c[i] * (1 - k) + (0.035, 0.026, 0.02)[i] * k for i in range(3))


# ---------------------------------------------------------------- basamento: conci di tufo a filari, col vano della legna
def filare(z0, z1, buco):
    # fronte (verso la stanza, y = 1.10) e fianco est (x = -1.90)
    for asse, a0, a1 in (("x", -3.6, -1.9), ("y", 1.10, 2.8)):
        a = a0
        primo = True
        while a < a1 - 0.01:
            w = random.uniform(0.36, 0.5) * (random.uniform(0.45, 0.7) if primo else 1.0)
            primo = False
            b = min(a1, a + w)
            if a1 - b < 0.14:
                b = a1
            tratti = [(a, b)]
            if asse == "x" and buco:
                tratti = [(u, v) for u, v in ((a, min(b, -3.15)), (max(a, -2.25), b)) if v - u > 0.03]
            for u, v in tratti:
                c = tinta(TUFO, 0.14)
                if asse == "x":
                    cassa("forno_pietra", u + 0.006, v - 0.006, 1.10 + random.uniform(-0.006, 0.004), 1.22, z0 + 0.006, z1 - 0.006, c, 0.018)
                else:
                    cassa("forno_pietra", -2.02, -1.90 - random.uniform(-0.004, 0.006), max(u, 1.22) + 0.006, v - 0.006, z0 + 0.006, z1 - 0.006, c, 0.018)
            a = b


for i, (z0, z1) in enumerate(((0.0, 0.27), (0.27, 0.55), (0.55, 0.84))):
    filare(z0, z1, z0 < 0.5)
# il riempimento dietro le fughe e l'interno del vano
ombra = lambda p: tuple(FUGA[i] * (0.35 + 0.65 * min(1.0, p.z / 0.6)) for i in range(3))
for x0, x1 in ((-3.6, -3.15), (-2.25, -1.91)):
    cassa("forno_pietra", x0, x1, 1.115, 2.8, 0.0, 0.84, FUGA, 0.0)
cassa("forno_pietra", -3.15, -2.25, 1.62, 2.8, 0.0, 0.84, (0.03, 0.022, 0.015), 0.0)
cassa("forno_pietra", -3.15, -2.25, 1.115, 1.62, 0.50, 0.84, ombra, 0.0)
# architrave del vano
cassa("forno_pietra", -3.22, -2.18, 1.085, 1.2, 0.50, 0.585, tinta(PIETRA), 0.014)
# legna a catasta
for riga, (z, n) in enumerate(((0.062, 6), (0.17, 6), (0.275, 5), (0.37, 4))):
    for k in range(n):
        x = -3.07 + k * 0.142 + riga * 0.035 + random.uniform(-0.012, 0.012)
        r = random.uniform(0.047, 0.064)
        y0 = 1.13 + random.uniform(-0.02, 0.05)
        lati = 8
        giro = [(math.cos(a) * r, math.sin(a) * r) for a in (2 * math.pi * j / lati for j in range(lati))]
        v = [(x + a, y, z + b) for y in (y0, y0 + 0.42) for a, b in giro]
        f = [(j, (j + 1) % lati, lati + (j + 1) % lati, lati + j) for j in range(lati)]
        aggiungi("forno_legno", v, f, tinta((0.11, 0.058, 0.025), 0.25))
        # la testa tagliata, chiara, con il cuore più scuro
        testa = [(x + a * 0.96, y0 - 0.002, z + b * 0.96) for a, b in giro] + [(x, y0 - 0.006, z)]
        aggiungi("forno_legno", testa, [(j, (j + 1) % lati, lati) for j in range(lati)][::-1],
                 lambda p, c=Vector((x, y0, z)): (0.22, 0.11, 0.04) if (p - c).length < 0.02 else (0.46, 0.29, 0.13))

# la lastra di pietra leccese sopra il basamento, in quattro pezzi col bordo che sporge
for x0, x1 in ((-3.6, -3.05), (-3.05, -2.45), (-2.45, -1.86)):
    for y0, y1 in ((1.06, 1.75), (1.75, 2.8)):
        cassa("forno_pietra", x0 + 0.003, x1 - 0.003, y0 + 0.003, y1 - 0.003, 0.84, 0.90, tinta((0.6, 0.52, 0.36), 0.07), 0.014)

# ---------------------------------------------------------------- mensola sotto la bocca, con due mensoline
cassa("forno_pietra", -0.37, 0.37, 0.70, 1.00, 0.902, SOGLIA - 0.001, tinta(PIETRA, 0.04), 0.012, loc)
for s in (-0.27, 0.27):
    p = [(s - 0.035, 0.74, 0.80), (s + 0.035, 0.74, 0.80), (s + 0.035, 0.80, 0.80), (s - 0.035, 0.80, 0.80),
         (s - 0.035, 0.74, 0.902), (s + 0.035, 0.74, 0.902), (s + 0.035, 0.97, 0.902), (s - 0.035, 0.97, 0.902)]
    smussato("forno_pietra", [loc(*q) for q in p], tinta(PIETRA, 0.06), 0.012)

# ---------------------------------------------------------------- cupola intonacata (calce stesa a mano: bozzoluta)
R, H = 0.74, 0.77
NU, NV = 48, 14
verts, facce = [], []
for j in range(NV + 1):
    t = (j / NV) * math.pi / 2
    for i in range(NU):
        a = 2 * math.pi * i / NU
        p = Vector((math.cos(a) * math.cos(t) * R, math.sin(a) * math.cos(t) * R, math.sin(t) * H))
        k = 1.0 + noise.noise(p * 5.0) * 0.022 + noise.noise(p * 14.0) * 0.009
        verts.append(Vector((FC.x + p.x * k, FC.y + p.y * k, 0.9 + p.z * k)))
for j in range(NV):
    for i in range(NU):
        q = [j * NU + i, j * NU + (i + 1) % NU, (j + 1) * NU + (i + 1) % NU, (j + 1) * NU + i]
        c = sum((verts[x] for x in q), Vector()) / 4
        l = RB.inverted() @ (c - FC)
        if abs(l.x) < 0.25 and l.y > 0.5 and l.z < 1.33:
            continue                                   # qui entra la galleria della bocca
        if c.x < -3.6 or c.y > 2.8:
            continue                                   # dentro il muro
        facce.append(q)


def col_cupola(p):
    base = tinta(CALCE, 0.025)
    k = 0.62 + 0.38 * min(1.0, (p.z - 0.9) / 0.22)    # l'ombra al piede
    k *= 1.0 + noise.noise(p * 3.0) * 0.03
    return annerisci(tuple(x * k for x in base), p)


aggiungi("forno_calce", verts, facce, col_cupola)
# il cordolo di cocciopesto al piede della cupola
for i in range(20):
    a0, a1 = 2 * math.pi * i / 20 + 0.008, 2 * math.pi * (i + 1) / 20 - 0.008
    p = [(FC.x + math.cos(a) * r, FC.y + math.sin(a) * r, z) for z in (0.9, 0.955) for a, r in ((a0, 0.73), (a0, 0.775), (a1, 0.775), (a1, 0.73))]
    c = Vector(p[1])
    l = RB.inverted() @ (c - FC)
    if c.x < -3.6 or c.y > 2.8 or (abs(l.x) < 0.3 and l.y > 0.6):
        continue
    smussato("forno_pietra", [Vector(q) for q in p], tinta((0.36, 0.17, 0.08), 0.15), 0.012)

# ---------------------------------------------------------------- muretto della bocca, galleria e camera di cottura
MEZZO, IMPOSTA = 0.17, 1.10
arco = [(-MEZZO, SOGLIA), (-MEZZO, IMPOSTA)] + [(-math.cos(math.pi * i / 12) * MEZZO, IMPOSTA + math.sin(math.pi * i / 12) * MEZZO)
                                                for i in range(1, 12)] + [(MEZZO, IMPOSTA), (MEZZO, SOGLIA)]
# muretto intonacato ad arco, più alto della bocca: il contorno di fuori
fuori_m = [(-0.34, 0.90), (-0.34, 1.20)] + [(-math.cos(math.pi * i / 12) * 0.34, 1.20 + math.sin(math.pi * i / 12) * 0.27)
                                          for i in range(1, 12)] + [(0.34, 1.20), (0.34, 0.90)]
dentro_m = [(-MEZZO, 0.90)] + arco[1:-1] + [(MEZZO, 0.90)]
n = len(fuori_m)
v = [loc(x, 0.805, z) for x, z in fuori_m] + [loc(x, 0.805, z) for x, z in dentro_m]
aggiungi("forno_calce", v, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], lambda p: annerisci(tinta(CALCE, 0.02), p))
v = [loc(x, 0.805, z) for x, z in fuori_m] + [loc(x, 0.55, z) for x, z in fuori_m]
aggiungi("forno_calce", v, [(i, n + i, n + i + 1, i + 1) for i in range(n - 1)], lambda p: annerisci(tuple(x * 0.92 for x in CALCE), p))
# la galleria: annerita, più chiara verso fuori
m = len(arco)
v = [loc(x, y, z) for y in (0.835, 0.66, 0.50) for x, z in arco]
f = [(r * m + i, r * m + i + 1, (r + 1) * m + i + 1, (r + 1) * m + i) for r in range(2) for i in range(m - 1)]


def col_gola(p):
    y = (RB.inverted() @ (p - FC)).y
    return (0.10, 0.06, 0.035) if y > 0.8 else (0.035, 0.018, 0.01) if y > 0.6 else (0.045, 0.014, 0.006)


aggiungi("forno_camera", v, f, col_gola)
cassa("forno_camera", -MEZZO, MEZZO, 0.40, 0.835, 0.90, SOGLIA, (0.10, 0.065, 0.04), 0.0, loc)
# la camera: una volta più piccola, vista da dentro; dietro, il riverbero del fuoco
verts, facce, NU, NV = [], [], 28, 8
for j in range(NV + 1):
    t = (j / NV) * math.pi / 2
    for i in range(NU):
        a = 2 * math.pi * i / NU
        verts.append(Vector((FC.x + math.cos(a) * math.cos(t) * 0.64, FC.y + math.sin(a) * math.cos(t) * 0.64, 0.951 + math.sin(t) * 0.58)))
for j in range(NV):
    for i in range(NU):
        q = [j * NU + i, (j + 1) * NU + i, (j + 1) * NU + (i + 1) % NU, j * NU + (i + 1) % NU]
        l = RB.inverted() @ (sum((verts[x] for x in q), Vector()) / 4 - FC)
        if abs(l.x) < 0.24 and l.y > 0.45 and l.z < 1.3:
            continue
        facce.append(q)


def col_camera(p):
    basso = max(0.0, 1.0 - (p.z - 0.95) / 0.42)
    n = 0.75 + noise.noise(p * 11.0) * 0.5
    return (0.028 + 0.33 * basso ** 2 * n, 0.012 + 0.085 * basso ** 2 * n, 0.008 + 0.012 * basso ** 2)


aggiungi("forno_camera", verts, facce, col_camera)
v = [Vector((FC.x, FC.y, 0.951))] + [Vector((FC.x + math.cos(a) * 0.64, FC.y + math.sin(a) * 0.64, 0.951)) for a in (2 * math.pi * i / 28 for i in range(28))]
aggiungi("forno_camera", v, [(0, 1 + i, 1 + (i + 1) % 28) for i in range(28)], (0.07, 0.04, 0.025))
# brace: un letto di pezzi in fondo, con i tizzoni
for k in range(46):
    x, y = random.uniform(-0.26, 0.26), random.uniform(0.02, 0.36)
    r = random.uniform(0.022, 0.05) * (1.0 - abs(x))
    c = loc(x, y, 0.955)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
    bm.verts.index_update()
    aggiungi("forno_brace", [c + Vector((p.co.x, p.co.y, p.co.z * 0.55)) for p in bm.verts], [[x.index for x in f.verts] for f in bm.faces], (1, 1, 1))
    bm.free()
for s, a in ((-0.09, 0.6), (0.1, -0.5), (0.01, 1.5)):
    d = Vector((math.cos(a), math.sin(a), 0)) * 0.13
    lat = Vector((-d.y, d.x, 0)).normalized() * 0.022
    c = Vector((s, 0.2, 0.985))
    q = [c - d - lat, c + d - lat, c + d + lat, c - d + lat]
    p = [loc(*(x - Vector((0, 0, 0.02)))) for x in q] + [loc(*(x + Vector((0, 0, 0.022)))) for x in q]
    smussato("forno_legno", p, (0.03, 0.014, 0.008), 0.012)

# ---------------------------------------------------------------- arco di conci di pietra leccese
DENTRO, LARGO = 0.172, 0.095


def concio(q_dentro, q_fuori):
    """q_*: i due punti (x, z) del filo interno ed esterno; sporge dal muretto"""
    base = [q_dentro[0], q_fuori[0], q_fuori[1], q_dentro[1]]
    p = [loc(x, 0.79, z) for x, z in base] + [loc(x, 0.852, z) for x, z in base]
    c = tinta(PIETRA, 0.09)
    smussato("forno_pietra", p, lambda v: annerisci(c, v, 0.55), 0.011)


for s in (-1, 1):
    for z0, z1 in ((SOGLIA, 1.022), (1.028, IMPOSTA - 0.003)):
        concio(((s * DENTRO, z0), (s * DENTRO, z1)), ((s * (DENTRO + LARGO), z0), (s * (DENTRO + LARGO), z1)))
N = 9
for i in range(N):
    a0, a1 = math.pi * i / N + 0.012, math.pi * (i + 1) / N - 0.012
    largo = LARGO + (0.025 if i == N // 2 else 0.0)    # la chiave più alta
    concio(tuple((math.cos(a) * DENTRO, IMPOSTA + math.sin(a) * DENTRO) for a in (a0, a1)),
           tuple((math.cos(a) * (DENTRO + largo), IMPOSTA + math.sin(a) * (DENTRO + largo)) for a in (a0, a1)))


# ---------------------------------------------------------------- ferro, pala, scopa
def tubo(nome, punti, r, colore, lati=8, chiuso=True):
    verts, n = [], len(punti)
    for i, p in enumerate(punti):
        t = (Vector(punti[min(n - 1, i + 1)]) - Vector(punti[max(0, i - 1)])).normalized()
        a = t.orthogonal().normalized()
        b = t.cross(a)
        rr = r[i] if isinstance(r, (list, tuple)) else r
        verts += [Vector(p) + (a * math.cos(2 * math.pi * j / lati) + b * math.sin(2 * math.pi * j / lati)) * rr for j in range(lati)]
    f = [(i * lati + j, i * lati + (j + 1) % lati, (i + 1) * lati + (j + 1) % lati, (i + 1) * lati + j) for i in range(n - 1) for j in range(lati)]
    if chiuso:
        f.append(tuple(range(lati))[::-1])
        f.append(tuple(range((n - 1) * lati, n * lati)))
    aggiungi(nome, verts, f, colore)


# lo sportello di ferro, appoggiato di taglio al muretto, dall'altra parte rispetto alla nonna e alla sua camera (locale +x = ovest)
def nel_lato(x, z, spess):
    """coordinate dello sportello: in piedi sulla lastra, inclinato contro il muretto"""
    base = Vector((0.54, 0.66, 0.902))
    incl = Matrix.Rotation(math.radians(13), 3, "X")
    q = base + incl @ Vector((x, spess, z))
    return loc(q.x, q.y, q.z)


sag = [(-0.17, 0.0), (0.17, 0.0), (0.17, 0.16)] + [(math.cos(math.pi * i / 10) * 0.17, 0.16 + math.sin(math.pi * i / 10) * 0.17)
                                               for i in range(1, 10)] + [(-0.17, 0.16)]
k = len(sag)
v = [nel_lato(x, z, -0.01) for x, z in sag] + [nel_lato(x, z, 0.008) for x, z in sag]
f = [tuple(range(k))[::-1], tuple(range(k, 2 * k))] + [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)]
aggiungi("forno_ferro", v, f, (0.2, 0.19, 0.18))
tubo("forno_ferro", [nel_lato(x * 0.9, 0.016 + z * 0.9, 0.012) for x, z in sag + sag[:1]], 0.009, FERRO, 6, False)
tubo("forno_ferro", [nel_lato(-0.07, 0.17, 0.008), nel_lato(-0.07, 0.175, 0.055), nel_lato(0.07, 0.175, 0.055), nel_lato(0.07, 0.17, 0.008)], 0.011,
     (0.3, 0.2, 0.08), 8)
for x in (-0.12, 0.12):
    for z in (0.04, 0.24):
        tubo("forno_ferro", [nel_lato(x, z, 0.008), nel_lato(x, z, 0.02)], 0.012, (0.02, 0.018, 0.016), 6)

# la pala e la scopa: appoggiate al basamento nell'angolo ovest, fuori dalla vista di chi guarda la bocca
a = Vector((-3.50, 0.92, 0.012)); b = Vector((-3.52, 1.08, 1.33))
asse = (b - a).normalized()
tubo("forno_legno", [a, a.lerp(b, 0.5), b], 0.017, tinta(LEGNO), 8)
lato_p = asse.cross(Vector((0.35, -1, 0))).normalized()
nor = asse.cross(lato_p).normalized()
contorno = [(-0.025, 0.0), (-0.11, 0.07), (-0.125, 0.30), (-0.09, 0.37), (0.09, 0.37), (0.125, 0.30), (0.11, 0.07), (0.025, 0.0)]
k = len(contorno)
v = [b + lato_p * x + asse * z + nor * s for s in (-0.008, 0.008) for x, z in contorno]
f = [tuple(range(k))[::-1], tuple(range(k, 2 * k))] + [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)]
aggiungi("forno_legno", v, f, lambda p: tinta((0.40, 0.23, 0.095), 0.05) if (p - b).dot(asse) < 0.34 else (0.12, 0.065, 0.03))

# la scopa di saggina
a = Vector((-3.30, 0.93, 0.30)); b = Vector((-3.32, 1.07, 1.18))
tubo("forno_legno", [a, b], 0.014, tinta(LEGNO), 8)
piede = a + (a - b).normalized() * 0.28
tubo("forno_legno", [a + (b - a) * 0.04, a.lerp(piede, 0.35)], [0.022, 0.045], (0.33, 0.21, 0.06), 9)
for k in range(34):
    ang, rr = random.uniform(0, 2 * math.pi), math.sqrt(random.random())
    fine = Vector((piede.x + math.cos(ang) * rr * 0.1, piede.y + math.sin(ang) * rr * 0.055, 0.008 + random.random() * 0.02))
    tubo("forno_legno", [a.lerp(piede, 0.3) + Vector((math.cos(ang), math.sin(ang), 0)) * rr * 0.03, fine], [0.008, 0.0025],
         tinta((0.46, 0.31, 0.09), 0.25), 3, False)
tubo("forno_ferro", [a + (b - a) * 0.02, a + (b - a) * 0.075], 0.025, FERRO, 9)

# ---------------------------------------------------------------- scrittura
for nome, (v, f, c) in pezzi.items():
    me = bpy.data.meshes.new(nome)
    me.from_pydata(v, [], f)
    # pietra, calce, legno e ferro hanno la stessa resa: un materiale solo, un disegno solo
    me.materials.append(materiali[nome if nome in ("forno_camera", "forno_brace") else "forno_pietra"])
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, x in enumerate(c):
        col.data[i].color = (x[0], x[1], x[2], 1.0)
    # UV a scatola (metri): per la grana che mette Godot
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        n = p.normal
        for l in p.loop_indices:
            q = me.vertices[me.loops[l].vertex_index].co
            a_ = (q.y, q.z) if abs(n.x) > max(abs(n.y), abs(n.z)) else (q.x, q.z) if abs(n.y) > abs(n.z) else (q.x, q.y)
            uv.data[l].uv = a_
    if nome == "forno_calce":
        for p in me.polygons:
            p.use_smooth = True
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    me.calc_loop_triangles()
    print("FORNO", nome, len(me.loop_triangles))

bpy.ops.export_scene.gltf(filepath="modelli/interni-forno.glb", export_format="GLB", export_yup=True,
                          export_materials="EXPORT", export_vertex_color="MATERIAL", export_tangents=False, export_animations=False)
