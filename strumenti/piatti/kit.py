"""Kit per disegnare i piatti con Blender (modulo bpy): scena, materiali, forme, stoviglie, tavole.
Unità: 1 = circa 10 cm. Il piatto sta al centro, la macchina guarda da davanti e dall'alto."""
import math
import random

import bpy
from mathutils import Vector, noise, Matrix, Euler

PI = math.pi
TAU = 2 * math.pi
rnd = random.Random(1)


def seme(testo):
    rnd.seed(testo)


def U(a, b):
    return rnd.uniform(a, b)


def scegli(lista):
    return rnd.choice(lista)


# ---------------------------------------------------------------- colori e materiali
def lin(esa):
    """Da #rrggbb (sRGB) al colore lineare che vuole Blender."""
    if isinstance(esa, tuple):
        return esa
    esa = esa.lstrip('#')
    out = []
    for i in (0, 2, 4):
        c = int(esa[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (out[0], out[1], out[2], 1.0)


_materiali = {}


def mat(colore, rough=0.5, c2=None, scala=4.0, bump=0.0, bscala=18.0, sss=0.0, coat=0.0,
        trans=0.0, metal=0.0, alpha=1.0, inst=0.0, soglia=(0.38, 0.62), spec=0.5):
    """Materiale con macchie di colore (c2), rilievo (bump) e, per le copie, tono diverso (inst)."""
    chiave = (colore, rough, c2, scala, bump, bscala, sss, coat, trans, metal, alpha, inst, soglia, spec)
    if chiave in _materiali:
        return _materiali[chiave]
    m = bpy.data.materials.new('m%d' % len(_materiali))
    nt = m.node_tree
    n = nt.nodes
    p = n['Principled BSDF']
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    p.inputs['Specular IOR Level'].default_value = spec
    p.inputs['Base Color'].default_value = lin(colore)
    if sss:
        p.inputs['Subsurface Weight'].default_value = sss
        p.inputs['Subsurface Scale'].default_value = 0.06
    if coat:
        p.inputs['Coat Weight'].default_value = coat
        p.inputs['Coat Roughness'].default_value = 0.08
    if trans:
        p.inputs['Transmission Weight'].default_value = trans
        p.inputs['IOR'].default_value = 1.4
    if alpha < 1:
        p.inputs['Alpha'].default_value = alpha
    tc = n.new('ShaderNodeTexCoord')
    info = n.new('ShaderNodeObjectInfo')
    # ogni oggetto pesca il disegno in un punto diverso
    somma = n.new('ShaderNodeVectorMath')
    somma.operation = 'ADD'
    nt.links.new(tc.outputs['Object'], somma.inputs[0])
    molt = n.new('ShaderNodeVectorMath')
    molt.operation = 'SCALE'
    molt.inputs['Scale'].default_value = 37.0
    nt.links.new(info.outputs['Random'], molt.inputs[0])
    nt.links.new(molt.outputs[0], somma.inputs[1])
    uscita = None
    if c2:
        tex = n.new('ShaderNodeTexNoise')
        tex.inputs['Scale'].default_value = scala
        tex.inputs['Detail'].default_value = 5.0
        tex.inputs['Roughness'].default_value = 0.65
        nt.links.new(somma.outputs[0], tex.inputs['Vector'])
        rampa = n.new('ShaderNodeValToRGB')
        e = rampa.color_ramp.elements
        e[0].position, e[1].position = soglia
        e[0].color, e[1].color = lin(colore), lin(c2)
        nt.links.new(tex.outputs['Fac'], rampa.inputs['Fac'])
        uscita = rampa.outputs['Color']
    if inst:
        mr = n.new('ShaderNodeMapRange')
        mr.inputs['To Min'].default_value = 1 - inst
        mr.inputs['To Max'].default_value = 1 + inst
        nt.links.new(info.outputs['Random'], mr.inputs['Value'])
        hsv = n.new('ShaderNodeHueSaturation')
        nt.links.new(mr.outputs['Result'], hsv.inputs['Value'])
        if uscita:
            nt.links.new(uscita, hsv.inputs['Color'])
        else:
            hsv.inputs['Color'].default_value = lin(colore)
        uscita = hsv.outputs['Color']
    if uscita:
        nt.links.new(uscita, p.inputs['Base Color'])
    if bump:
        tex = n.new('ShaderNodeTexNoise')
        tex.inputs['Scale'].default_value = bscala
        tex.inputs['Detail'].default_value = 3.0
        nt.links.new(somma.outputs[0], tex.inputs['Vector'])
        b = n.new('ShaderNodeBump')
        b.inputs['Strength'].default_value = 1.0
        b.inputs['Distance'].default_value = bump
        nt.links.new(tex.outputs['Fac'], b.inputs['Height'])
        nt.links.new(b.outputs['Normal'], p.inputs['Normal'])
    _materiali[chiave] = m
    return m


# ---------------------------------------------------------------- oggetti e forme
def metti(mesh, loc=(0, 0, 0), rot=(0, 0, 0), scala=1.0):
    o = bpy.data.objects.new('o', mesh)
    o.location = loc
    o.rotation_euler = rot
    o.scale = (scala, scala, scala) if isinstance(scala, (int, float)) else scala
    bpy.context.scene.collection.objects.link(o)
    return o


def maglia(verts, facce, materiale, liscio=True):
    me = bpy.data.meshes.new('g')
    me.from_pydata(verts, [], facce)
    me.materials.append(materiale)
    if liscio:
        for f in me.polygons:
            f.use_smooth = True
    me.update()
    return me


def griglia(righe, chiusa_u=False):
    """Facce fra anelli consecutivi di uguale lunghezza."""
    n = len(righe[0])
    verts = [v for r in righe for v in r]
    facce = []
    for i in range(len(righe) - 1):
        a, b = i * n, (i + 1) * n
        for j in range(n if chiusa_u else n - 1):
            k = (j + 1) % n
            facce.append((a + j, a + k, b + k, b + j))
    return verts, facce


def tornio(profilo, materiale, seg=96, mosso=0.0):
    """Solido di rotazione dal profilo [(raggio, altezza), …]."""
    righe = []
    for r, z in profilo:
        riga = []
        for j in range(seg):
            a = TAU * j / seg
            d = 1 + mosso * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, z * 4)))
            riga.append((r * d * math.cos(a), r * d * math.sin(a), z))
        righe.append(riga)
    v, f = griglia(righe, True)
    return maglia(v, f, materiale)


_ico = {}


def _icosfera(div):
    if div not in _ico:
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=div, radius=1.0)
        bm.verts.ensure_lookup_table()
        _ico[div] = ([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces])
        bm.free()
    return _ico[div]


def bozzo(sx, sy, sz, materiale, amp=0.12, freq=1.6, div=3, forma=None, liscio=True):
    """Sfera schiacciata e irregolare: la base di quasi tutti i pezzi di cibo."""
    vs, fs = _icosfera(div)
    off = Vector((U(0, 50), U(0, 50), U(0, 50)))
    out = []
    for v in vs:
        d = 1 + amp * noise.noise(v * freq + off) * 2
        p = Vector((v.x * sx * d, v.y * sy * d, v.z * sz * d))
        if forma:
            p = forma(p, v)
        out.append(p)
    return maglia(out, fs, materiale, liscio)


def liscia(punti, passi=6):
    """Curva morbida (Catmull-Rom) per i punti dati."""
    p = [Vector(x) for x in punti]
    if len(p) < 3:
        return p
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        for s in range(passi):
            t = s / passi
            out.append(0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                              + (-a + 3 * b - 3 * c + d) * t ** 3))
    out.append(p[-2])
    return out


def _assi(path):
    """Per ogni punto della curva: tangente, lato e sopra (trasporto senza torsioni)."""
    out = []
    lato = None
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        if lato is None:
            lato = t.orthogonal().normalized()
            if abs(t.z) < 0.9:
                lato = t.cross(Vector((0, 0, 1))).normalized()
        lato = (lato - t * lato.dot(t)).normalized()
        out.append((p, t, lato, t.cross(lato)))
    return out


def tubo(punti, raggio, materiale, lati=8, passi=6, tappi=True, schiaccia=1.0):
    """Tubo lungo la curva; raggio numero o funzione di t fra 0 e 1."""
    path = liscia(punti, passi)
    fr = _assi(path)
    righe = []
    for i, (p, t, a, b) in enumerate(fr):
        u = i / max(1, len(fr) - 1)
        r = raggio(u) if callable(raggio) else raggio
        righe.append([p + a * (r * math.cos(TAU * j / lati)) + b * (r * schiaccia * math.sin(TAU * j / lati))
                      for j in range(lati)])
    v, f = griglia(righe, True)
    if tappi:
        n = len(righe)
        f.append(tuple(range(lati))[::-1])
        f.append(tuple(range((n - 1) * lati, n * lati)))
    return maglia(v, f, materiale)


def nastro(punti, larghezza, spess, materiale, torsione=0.0, passi=8, onda=0.0):
    """Nastro piatto lungo la curva (tagliatelle, filetti, bucce)."""
    path = liscia(punti, passi)
    fr = _assi(path)
    righe = []
    for i, (p, t, a, b) in enumerate(fr):
        u = i / max(1, len(fr) - 1)
        w = larghezza(u) if callable(larghezza) else larghezza
        ang = torsione * u
        a2 = a * math.cos(ang) + b * math.sin(ang)
        b2 = -a * math.sin(ang) + b * math.cos(ang)
        dz = b2 * (onda * math.sin(u * 37))
        h = spess / 2
        righe.append([p - a2 * w / 2 + b2 * h + dz, p + b2 * (h * 1.6) + dz, p + a2 * w / 2 + b2 * h + dz,
                      p + a2 * w / 2 - b2 * h + dz, p - b2 * (h * 1.6) + dz, p - a2 * w / 2 - b2 * h + dz])
    v, f = griglia(righe, True)
    n = len(righe)
    f.append((0, 1, 2, 3, 4, 5)[::-1])
    f.append(tuple((n - 1) * 6 + k for k in range(6)))
    return maglia(v, f, materiale)


def lastra(contorno, alto, materiale, smusso=0.03, amp=0.0, cupola=0.0):
    """Estrude un contorno 2D con bordi arrotondati (biscotti, fettine, foglie spesse)."""
    n = len(contorno)
    cx = sum(p[0] for p in contorno) / n
    cy = sum(p[1] for p in contorno) / n
    livelli = [(0.0, 0.9), (smusso, 1.0), (alto - smusso, 1.0), (alto, 0.92),
               (alto + cupola * 0.6, 0.66), (alto + cupola, 0.34), (alto + cupola * 1.08, 0.02)]
    off = U(0, 40)
    righe = []
    for z, k in livelli:
        riga = []
        for x, y in contorno:
            px, py = cx + (x - cx) * k, cy + (y - cy) * k
            dz = amp * noise.noise(Vector((px * 5 + off, py * 5, z * 8)))
            riga.append((px, py, z + (dz if z > smusso else 0)))
        righe.append(riga)
    v, f = griglia(righe, True)
    f.append(tuple(range(n))[::-1])
    m = len(righe)
    f.append(tuple(range((m - 1) * n, m * n)))
    return maglia(v, f, materiale)


def ovale(a, b, n=32, mosso=0.0, freq=2.0):
    off = U(0, 40)
    out = []
    for i in range(n):
        t = TAU * i / n
        d = 1 + mosso * noise.noise(Vector((math.cos(t) * freq + off, math.sin(t) * freq, 0))) * 2
        out.append((a * math.cos(t) * d, b * math.sin(t) * d))
    return out


def toro(R, r, materiale, seg=72, lati=16, mosso=0.0, schiaccia=1.0, arco=TAU):
    righe = []
    chiuso = arco >= TAU - 1e-3
    tot = seg if chiuso else seg + 1
    for i in range(tot):
        a = arco * i / seg
        c, s = math.cos(a), math.sin(a)
        riga = []
        for j in range(lati):
            b = TAU * j / lati
            d = 1 + mosso * noise.noise(Vector((c * R * 3, s * R * 3, b)))
            rr = R + r * d * math.cos(b)
            riga.append((rr * c, rr * s, r * d * math.sin(b) * schiaccia))
        righe.append(riga)
    if chiuso:
        righe.append(righe[0])
    v, f = griglia(righe, True)
    return maglia(v, f, materiale)


def scatola(sx, sy, sz, materiale, smusso=0.03):
    """Parallelepipedo con gli spigoli morbidi."""
    def cont(a, b, r, n=6):
        out = []
        for cx, cy, a0 in ((a - r, b - r, 0), (-a + r, b - r, PI / 2), (-a + r, -b + r, PI), (a - r, -b + r, 3 * PI / 2)):
            for i in range(n + 1):
                t = a0 + PI / 2 * i / n
                out.append((cx + r * math.cos(t), cy + r * math.sin(t)))
        return out
    return lastra(cont(sx / 2, sy / 2, max(smusso, 0.005)), sz, materiale, smusso=min(smusso, sz / 3))


# ---------------------------------------------------------------- disposizione
def nel_cerchio(n, R, minimo=0.0):
    """n punti sparsi nel cerchio, abbastanza distanti fra loro."""
    punti = []
    tentativi = 0
    d = minimo
    while len(punti) < n:
        r, a = R * math.sqrt(rnd.random()), U(0, TAU)
        p = (r * math.cos(a), r * math.sin(a))
        tentativi += 1
        if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= d * d for q in punti):
            punti.append(p)
            tentativi = 0
        elif tentativi > 60:
            d *= 0.85
            tentativi = 0
    return punti


def cupola(x, y, R, h, base):
    """Altezza di un mucchio di raggio R e altezza h nel punto (x, y)."""
    q = min(1.0, (x * x + y * y) / (R * R))
    return base + h * (1 - q) ** 0.65


# ---------------------------------------------------------------- tavole
def tavola(tipo):
    if tipo.startswith('legno'):
        base = {'legno': ('#b98553', '#9c6b3f'), 'legno-chiaro': ('#d9b184', '#c49564'),
                'legno-scuro': ('#8a5a36', '#6e4427')}[tipo]
        m = mat(base[0], 0.55, c2=base[1], scala=1.3, bump=0.01, bscala=9, inst=0.12)
        for i in range(-5, 6):
            me = scatola(16, 1.18, 0.2, m, 0.025)
            metti(me, (U(-0.4, 0.4), i * 1.2, -0.2))
    elif tipo == 'pietra':
        m = mat('#e8d6b0', 0.8, c2='#d6bf93', scala=2.2, bump=0.03, bscala=7)
        metti(scatola(18, 14, 0.2, m, 0.02), (0, 0, -0.2))
    else:  # tovaglia: «tovaglia-blu», «tovaglia-rossa», «tovaglia-verde», «tovaglia-ocra»
        riga = {'blu': '#3d6f9e', 'rossa': '#b8503f', 'verde': '#6d8f5a', 'ocra': '#c99237'}[tipo.split('-')[1]]
        fondo = mat('#efe6d4', 0.95, bump=0.008, bscala=60)
        striscia = mat(riga, 0.95, bump=0.008, bscala=60)
        metti(scatola(18, 14, 0.2, fondo, 0.01), (0, 0, -0.2))
        for x0 in (-5.2, -2.4, 2.4, 5.2):
            for dx, w in ((0, 0.34), (0.34, 0.07), (-0.34, 0.07)):
                metti(scatola(w, 14, 0.004, striscia, 0.001), (x0 + dx, 0, -0.001))


# ---------------------------------------------------------------- stoviglie (restituiscono z del fondo, raggio utile)
BIANCO = '#f4f0e6'
BLU = '#2f5f8f'


def piatto(colore=BIANCO, bordo=BLU, R=1.45, punti=True):
    m = mat(colore, 0.18, coat=0.5)
    metti(tornio([(0.0, 0.02), (R * 0.58, 0.02), (R * 0.62, 0.0), (R * 0.68, 0.0), (R * 0.97, 0.13), (R, 0.155),
                  (R * 0.975, 0.175), (R * 0.93, 0.165), (R * 0.70, 0.075), (R * 0.62, 0.062), (0.0, 0.06)], m))
    if bordo:
        b = mat(bordo, 0.2, coat=0.5)
        for f, sp in ((0.93, 0.016), (0.76, 0.008)):
            z = 0.075 + (f - 0.70) / 0.23 * 0.09
            metti(toro(R * f, sp, b, schiaccia=0.35), (0, 0, z + 0.002))
        if punti:
            me = bozzo(0.035, 0.022, 0.006, b, amp=0, div=2)
            for i in range(36):
                a = TAU * i / 36
                f = 0.845
                metti(me, (R * f * math.cos(a), R * f * math.sin(a), 0.075 + (f - 0.70) / 0.23 * 0.09 + 0.004),
                      (0, -0.37, a))
    return 0.062, R * 0.62


def fondina(colore=BIANCO, bordo=BLU, R=1.4):
    m = mat(colore, 0.18, coat=0.5)
    metti(tornio([(0.0, 0.0), (R * 0.45, 0.0), (R * 0.66, 0.1), (R * 0.74, 0.36), (R, 0.42), (R * 0.99, 0.445),
                  (R * 0.73, 0.40), (R * 0.68, 0.33), (R * 0.56, 0.13), (R * 0.40, 0.08), (0.0, 0.075)], m))
    if bordo:
        b = mat(bordo, 0.2, coat=0.5)
        for f in (0.955, 0.80):
            z = 0.40 + (f - 0.73) / 0.27 * 0.045
            metti(toro(R * f, 0.013, b, schiaccia=0.4), (0, 0, z))
    return 0.078, R * 0.60


def coccio(R=1.35, alto=0.5, manici=True, dentro='#8a3d1c', fuori='#b8663a'):
    f = mat(fuori, 0.65, c2='#9c4f2a', scala=2.5, bump=0.012, bscala=25)
    d = mat(dentro, 0.16, c2='#6f2c12', scala=2.0, coat=0.6)
    metti(tornio([(0.0, 0.0), (R * 0.7, 0.0), (R * 0.9, 0.08), (R, alto * 0.7), (R * 1.02, alto)], f, mosso=0.008))
    metti(tornio([(R * 1.02, alto), (R * 0.99, alto + 0.05), (R * 0.93, alto + 0.02), (R * 0.9, alto * 0.6),
                  (R * 0.8, 0.14), (R * 0.6, 0.1), (0.0, 0.095)], d, mosso=0.008))
    if manici:
        for lato in (0, PI):
            me = toro(0.3, 0.075, f, seg=32, lati=10, arco=PI)
            o = metti(me, (math.cos(lato) * R * 0.99, math.sin(lato) * R * 0.99, alto * 0.82), (0, 0, lato - PI / 2))
            o.scale = (1.1, 0.85, 1)
    return 0.098, R * 0.78


def ciotola(colore='#3f7a8c', R=1.15, alto=0.6, dentro=BIANCO):
    f = mat(colore, 0.2, coat=0.5)
    d = mat(dentro, 0.18, coat=0.5)
    metti(tornio([(0.0, 0.0), (R * 0.5, 0.0), (R * 0.82, 0.14), (R * 0.97, alto * 0.65), (R, alto)], f))
    metti(tornio([(R, alto), (R * 0.97, alto + 0.035), (R * 0.93, alto), (R * 0.88, alto * 0.6),
                  (R * 0.72, 0.17), (R * 0.42, 0.09), (0.0, 0.085)], d))
    return 0.088, R * 0.74


def teglia(w=3.2, d=2.2, alto=0.36, colore='#9aa0a6', metallo=0.9, fodera=True):
    m = mat(colore, 0.38 if metallo else 0.2, metal=metallo, coat=0 if metallo else 0.5,
            c2='#80868d' if metallo else None, scala=3)
    metti(scatola(w, d, 0.08, m, 0.03))
    for sx, sy, x, y in ((w + 0.1, 0.1, 0, d / 2), (w + 0.1, 0.1, 0, -d / 2), (0.1, d, w / 2, 0), (0.1, d, -w / 2, 0)):
        metti(scatola(sx, sy, alto, m, 0.04), (x, y, 0))
    if fodera:
        carta(w - 0.14, d - 0.14, (0, 0, 0.085))
        return 0.095, min(w, d) / 2 - 0.15
    return 0.082, min(w, d) / 2 - 0.12


def carta(w, d, loc, colore='#e9d9b4', rot=0.0):
    m = mat(colore, 0.85, c2='#dcc595', scala=2.5, bump=0.01, bscala=6)
    n = 28
    off = U(0, 30)
    righe = [[(w * (i / n - 0.5), d * (j / n - 0.5),
               0.018 * noise.noise(Vector((i * 0.35 + off, j * 0.35, 0))) +
               (0.06 if i in (0, n) or j in (0, n) else 0))
              for i in range(n + 1)] for j in range(n + 1)]
    v, f = griglia(righe)
    metti(maglia(v, f, m), loc, (0, 0, rot))


def tagliere(w=3.4, d=2.4, colore='#c99a62', tondo=False, loc=(0, 0, 0)):
    m = mat(colore, 0.5, c2='#a8763f', scala=1.6, bump=0.008, bscala=12)
    if tondo:
        metti(lastra(ovale(w / 2, w / 2, 72), 0.14, m, smusso=0.04), loc)
    else:
        metti(scatola(w, d, 0.14, m, 0.06), loc)
    return loc[2] + 0.14, (w / 2 if tondo else min(w, d) / 2) - 0.1


def vetro(x=0.0, y=0.0, R=0.36, alto=0.8, liquido=None, z=0.0, livello=0.62, gambo=False):
    v = mat('#f6fbff', 0.02, trans=1.0, alpha=0.35, spec=0.6)
    if gambo:
        metti(tornio([(0, 0), (R * 0.8, 0.0), (R * 0.8, 0.03), (0.04, 0.08), (0.04, alto * 0.55),
                      (R * 0.5, alto * 0.68), (R, alto * 1.0), (R * 0.95, alto * 1.45), (R * 0.9, alto * 1.45),
                      (R * 0.94, alto * 1.0), (R * 0.45, alto * 0.72), (0, alto * 0.7)], v, 48), (x, y, z))
        if liquido:
            l = mat(liquido, 0.08, trans=0.55, coat=0.4)
            metti(tornio([(0, alto * 0.71), (R * 0.44, alto * 0.73), (R * 0.9, alto * 1.0), (R * 0.91, alto * 1.18),
                          (0, alto * 1.18)], l, 48), (x, y, z))
        return
    metti(tornio([(0, 0), (R * 0.85, 0.0), (R, alto), (R * 0.95, alto), (R * 0.82, 0.08), (0, 0.08)], v, 48), (x, y, z))
    if liquido:
        l = mat(liquido, 0.1, trans=0.35, coat=0.4)
        h = 0.085 + (alto - 0.1) * livello
        r1 = R * (0.82 + 0.13 * livello)
        metti(tornio([(0, 0.085), (R * 0.81, 0.09), (r1, h), (0, h)], l, 48), (x, y, z))


def barattolo(x, y, contenuto, R=0.62, alto=1.25, z=0.0, telo=True, pezzi=None):
    v = mat('#eef6f4', 0.03, trans=1.0, alpha=0.22, spec=0.7)
    metti(tornio([(0, 0), (R * 0.92, 0), (R, 0.08), (R, alto * 0.82), (R * 0.72, alto * 0.93), (R * 0.72, alto)], v, 56),
          (x, y, z))
    if contenuto:
        l = mat(contenuto[0], 0.3, c2=contenuto[1], scala=6, coat=0.3)
        metti(tornio([(0, 0.05), (R * 0.9, 0.06), (R * 0.955, 0.12), (R * 0.955, alto * 0.76), (0, alto * 0.78)], l, 56),
              (x, y, z))
    if pezzi:
        for i in range(pezzi[1]):
            a, r = U(0, TAU), R * U(0.55, 0.92)
            metti(pezzi[0], (x + r * math.cos(a), y + r * math.sin(a), z + U(0.12, alto * 0.74)),
                  (U(0, 3), U(0, 3), U(0, 3)))
    if telo:
        t = mat('#b84a3c', 0.9, c2='#efe6d4', scala=14, soglia=(0.49, 0.51), bump=0.006, bscala=40)
        metti(tornio([(0, alto + 0.1), (R * 0.8, alto + 0.09), (R * 0.86, alto), (R * 1.0, alto - 0.16)], t, 56, mosso=0.05),
              (x, y, z))
        metti(toro(R * 0.82, 0.022, mat('#c8a165', 0.8)), (x, y, z + alto - 0.02))
    else:
        metti(tornio([(R * 0.76, alto - 0.03), (R * 0.76, alto + 0.11), (0, alto + 0.11)],
                     mat('#c9a24a', 0.35, metal=0.9), 56), (x, y, z))


def coppetta(x=0.0, y=0.0, R=0.62, alto=0.46, colore=BIANCO, z=0.0, fascia=BLU):
    m = mat(colore, 0.18, coat=0.5)
    metti(tornio([(0, 0), (R * 0.62, 0), (R * 0.95, alto * 0.55), (R, alto), (R * 0.96, alto + 0.02),
                  (R * 0.92, alto), (R * 0.85, alto * 0.5), (R * 0.55, 0.08), (0, 0.07)], m, 64), (x, y, z))
    if fascia:
        metti(toro(R * 0.985, 0.012, mat(fascia, 0.2, coat=0.5), lati=8), (x, y, z + alto * 0.83))
    return z + alto * 0.78, R * 0.88


# ---------------------------------------------------------------- scena e scatto
def prepara(larg=1000, alte=750, campioni=40):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _materiali.clear()
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    c = sc.cycles
    c.device = 'CPU'
    c.samples = campioni
    c.use_adaptive_sampling = True
    c.adaptive_threshold = 0.03
    c.use_denoising = True
    c.max_bounces = 8
    c.transparent_max_bounces = 12
    sc.render.resolution_x, sc.render.resolution_y = larg, alte
    sc.view_settings.view_transform = 'Khronos PBR Neutral'
    sc.view_settings.exposure = 0.0
    mondo = bpy.data.worlds.new('w')
    sc.world = mondo
    sfondo = mondo.node_tree.nodes['Background']
    sfondo.inputs['Color'].default_value = lin('#d2d8e0')
    sfondo.inputs['Strength'].default_value = 0.54

    def luce(tipo, energia, colore, loc, **kw):
        l = bpy.data.lights.new('l', tipo)
        l.energy = energia
        l.color = lin(colore)[:3]
        for k, v in kw.items():
            setattr(l, k, v)
        o = bpy.data.objects.new('l', l)
        sc.collection.objects.link(o)
        o.location = loc
        o.rotation_euler = (-Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
        return o

    luce('SUN', 2.85, '#fff3e6', (-5, -1.5, 6), angle=math.radians(22))
    luce('AREA', 55, '#dce9ff', (5.5, -2, 3), size=4.0)
    luce('AREA', 55, '#ffdcae', (1.5, 5, 3.5), size=2.0)


def scatta(percorso, zoom=1.0, alzata=43, centro=(0, 0, 0.18), fstop=0.55):
    sc = bpy.context.scene
    cam = bpy.data.cameras.new('c')
    cam.lens = 72
    d = 7.0 / zoom
    a = math.radians(alzata)
    c = Vector(centro)
    o = bpy.data.objects.new('c', cam)
    sc.collection.objects.link(o)
    o.location = c + Vector((0, -d * math.cos(a), d * math.sin(a)))
    o.rotation_euler = (c - o.location).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = o
    cam.dof.use_dof = True
    cam.dof.focus_distance = d - 0.25
    cam.dof.aperture_fstop = fstop
    sc.render.filepath = percorso
    bpy.ops.render.render(write_still=True)
