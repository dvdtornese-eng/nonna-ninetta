"""10 · Le piante della masseria, modellate da zero e messe al loro posto (vegetazione.glb).

  run.sh piante.py -- <cartella di lavoro (suolo.npz, suolo-miscela.png)> <cartella delle tessiture delle piante> <cartella dei modelli del gioco>

Tecniche da gioco: tronchi e rami con il modificatore Skin (rami nodosi e contorti, corteccia in UV), chiome fatte di
«carte» di foglie con trasparenza prese da un atlante (foglie.webp) e normali piegate verso l'esterno della chioma
(si illuminano come un volume, non come tanti fogli), una sola maglia per ogni pianta ripetuta con l'estensione
EXT_mesh_gpu_instancing (una chiamata di disegno per tipo, anche per migliaia di ciuffi d'erba). L'ordine delle
istanze è mescolato: in qualità leggera il gioco ne disegna solo la prima parte.

Posti: ulivi, alberi da frutto e fichi d'India da disegno.json; vigne ad alberello a sesto quadrato nei due recinti;
orto a file (cicorie e fave); erba sui prati della mappa del suolo e ai piedi dei muretti; gerani in vaso davanti alle case.
Il gioco sceglie per stagione cosa mostrare (foglie della vite e del fico, fiori del mandorlo, uva, frutti).
"""
import bpy, bmesh, os, sys, json, math
import numpy as np
from mathutils import Vector, Matrix
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
import impostori
lav, tes, dest = argomenti()[:3]
D = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "disegno.json")))
S = np.load(os.path.join(lav, "suolo.npz"))
pulisci()

# ------------------------------------------------------------------ materiali
def mat_img(nome, colore, normali=None, ruvido=0.9, alfa=False):
    m = materiale_pbr(nome, os.path.join(tes, colore), os.path.join(tes, normali) if normali else None, ruvido)
    if alfa:
        nt = m.node_tree; t = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
        nt.links.new(t.outputs["Alpha"], nt.nodes["Principled BSDF"].inputs["Alpha"])
    return m
def mat_tinta(nome, rgb, ruvido=0.8):
    m = bpy.data.materials.new(nome); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = ruvido; return m
MAT = dict(corteccia=mat_img("corteccia", "corteccia.webp", "corteccia-n.webp", 0.95),
           corteccia_fico=mat_img("corteccia_fico", "corteccia.webp", "corteccia-n.webp", 0.8),
           foglie=mat_img("foglie", "foglie.webp", None, 0.75, True),
           foglie_vite=mat_img("foglie_vite", "foglie.webp", None, 0.75, True),
           erba=mat_img("erba", "foglie.webp", None, 0.9, True),
           pala=mat_img("pala", "pala.webp", "pala-n.webp", 0.6),
           frutti=mat_tinta("frutti", (0.75, 0.18, 0.08), 0.5), agave=mat_tinta("agave", (0.36, 0.48, 0.44), 0.55),
           vaso=mat_tinta("vaso", (0.58, 0.28, 0.16), 0.85))
# l'immagine delle foglie è una sola: tre materiali (per il vento e le stagioni) la condividono
img_f = MAT["foglie"].node_tree.nodes["Image Texture"].image
for k in ("foglie_vite", "erba"): MAT[k].node_tree.nodes["Image Texture"].image = img_f
for a, b in zip([n for n in MAT["corteccia"].node_tree.nodes if n.type == "TEX_IMAGE"], [n for n in MAT["corteccia_fico"].node_tree.nodes if n.type == "TEX_IMAGE"]):
    b.image = a.image

# ------------------------------------------------------------------ costruttori
def oggetto(nome, me, mat):
    me.materials.clear(); me.materials.append(mat)
    ob = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(ob); return ob

def applica(ob):
    bpy.ops.object.select_all(action="DESELECT"); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    for m in list(ob.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)

def tronco(nome, V, E, R, mat, sub=1, obiettivo=1500, metri=1.2):
    """rami nodosi: scheletro di vertici e spigoli con un raggio per vertice, rivestito dal modificatore Skin"""
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(v) for v in V], E, []); me.update()
    ob = oggetto(nome, me, mat)
    sk = ob.modifiers.new("skin", "SKIN"); sk.branch_smoothing = 0.6
    for i, r in enumerate(R): me.skin_vertices[0].data[i].radius = (r, r)
    me.skin_vertices[0].data[0].use_root = True
    if sub: ob.modifiers.new("liscio", "SUBSURF").levels = sub
    applica(ob)
    tri = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if tri > obiettivo:          # quanti triangoli può avere al massimo (la sagoma resta, spariscono i giri inutili)
        d = ob.modifiers.new("riduci", "DECIMATE"); d.ratio = obiettivo / tri; applica(ob)
    for p in ob.data.polygons: p.use_smooth = True
    # UV della corteccia: proiezione automatica, poi 1 unità = «metri» di corteccia
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0.01, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    me = ob.data; uv = np.zeros(len(me.loops) * 2); me.uv_layers[0].data.foreach_get("uv", uv)
    a3 = sum(p.area for p in me.polygons)
    bm = bmesh.new(); bm.from_mesh(me); lay = bm.loops.layers.uv.active
    a2 = sum(abs(sum((l[lay].uv.x * l.link_loop_next[lay].uv.y - l.link_loop_next[lay].uv.x * l[lay].uv.y) for l in f.loops)) / 2 for f in bm.faces); bm.free()
    k = math.sqrt(a3 / max(a2, 1e-9)) / metri
    me.uv_layers[0].data.foreach_set("uv", uv * k)
    return ob

CELLA = {"ulivo": [0, 1, 2, 3], "vite": [4, 5], "fico": [6], "uva": [7], "mandorlo": [8], "fiori": [9], "melograno": [10],
         "geranio": [11], "erba": [12], "erba_secca": [13], "cicoria": [14], "lentisco": [15]}
def uv_cella(c, u0=0.0, u1=1.0):
    col, riga = c % 4, c // 4
    a, b = col / 4 + u0 / 4, col / 4 + u1 / 4; v0, v1 = 1 - (riga + 1) / 4, 1 - riga / 4
    return [(a, v0), (b, v0), (b, v1), (a, v1)]

def carte(nome, C, mat, centro=None, piega=0.7, su=False):
    """C: lista di (centro, asse orizzontale, asse verticale, cella[, u0, u1]); normali piegate dal centro della chioma"""
    V, F, UV, NN = [], [], [], []
    rmax = max(np.linalg.norm(np.array(c[0]) - centro) for c in C) if centro is not None else 1.0
    for c in C:
        p, a, b, cel = np.array(c[0]), np.array(c[1]), np.array(c[2]), c[3]
        u0, u1 = (c[4], c[5]) if len(c) > 4 else (0.0, 1.0)
        q = [p - a / 2 - b / 2, p + a / 2 - b / 2, p + a / 2 + b / 2, p - a / 2 + b / 2]
        n0 = np.cross(a, b); n0 /= np.linalg.norm(n0) + 1e-9
        if su: nn = np.array([0, 0, 1.0])
        else:
            rad = p - centro; rad[2] *= 0.8; rad /= np.linalg.norm(rad) + 1e-9
            if np.dot(n0, rad) < 0: n0 = -n0
            nn = rad * piega + n0 * (1 - piega); nn /= np.linalg.norm(nn)
        i = len(V); V += [tuple(x) for x in q]; F.append((i, i + 1, i + 2, i + 3)); UV += uv_cella(cel, u0, u1); NN += [tuple(nn)] * 4
    me = bpy.data.meshes.new(nome); me.from_pydata(V, [], F); me.update()
    uvl = me.uv_layers.new(name="UVMap"); uvl.data.foreach_set("uv", np.array(UV, float).ravel())
    for p in me.polygons: p.use_smooth = True
    me.normals_split_custom_set([NN[l.vertex_index] for l in me.loops])
    if centro is not None:
        # ombra dipinta nei vertici: il cuore e il sotto della chioma più scuri (il gioco la moltiplica per il colore)
        P = np.array(V); rr = np.clip(np.linalg.norm(P - centro, axis=1) / rmax, 0, 1); t = np.clip((rr - 0.25) / 0.7, 0, 1)
        ao = (0.42 + 0.58 * t * t * (3 - 2 * t)) * (0.8 + 0.2 * np.clip(0.5 + (P[:, 2] - centro[2]) / rmax, 0, 1))
        ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        ca.data.foreach_set("color", np.array([[ao[l.vertex_index]] * 3 + [1.0] for l in me.loops]).ravel())
    return oggetto(nome, me, mat)

def carta_casuale(rg, p, L, cel, fuori=None, inclina=None):
    """una carta quadrata di lato L orientata a caso (più spesso di fronte all'esterno)"""
    yaw = rg.uniform(0, 2 * np.pi) if fuori is None else math.atan2(fuori[1], fuori[0]) + np.pi / 2 + rg.normal(0, 0.6)
    tilt = rg.normal(0, 0.35) if inclina is None else inclina
    a = np.array([math.cos(yaw), math.sin(yaw), 0.0]) * L
    b = np.array([-math.sin(yaw) * math.sin(tilt), math.cos(yaw) * math.sin(tilt), math.cos(tilt)]) * L
    return (p, a, b, rg.choice(CELLA[cel]) if isinstance(cel, str) else cel)

def cresci(rg, V, E, R, i0, d, L, r0, r1, n, rum, su=0.0):
    cur, p, d = i0, np.array(V[i0], float), np.array(d, float) / np.linalg.norm(d)
    for k in range(1, n + 1):
        d = d + rg.normal(0, rum, 3) * np.array([1, 1, 0.5]); d[2] += su; d /= np.linalg.norm(d)
        p = p + d * L / n; V.append(tuple(p)); R.append(r0 + (r1 - r0) * k / n); E.append((cur, len(V) - 1)); cur = len(V) - 1
    return cur, d

# ------------------------------------------------------------------ le piante
def albero(nome, seme, tipo):
    """ulivo (tronchi contorti che si dividono), fico (più fusti, chioma larga e bassa), mandorlo, melograno (cespuglio)"""
    rg = np.random.default_rng(seme)
    P = dict(ulivo=dict(fusti=(2, 4), hf=1.5, rf=(0.27, 0.15), rami=(2, 4), lr=(1.3, 2.0), apre=0.85, rum=0.28, carte=17, L=0.62, cel="ulivo"),
             fico=dict(fusti=(3, 5), hf=0.9, rf=(0.12, 0.08), rami=(2, 3), lr=(1.4, 1.9), apre=1.5, rum=0.18, carte=8, L=0.75, cel="fico"),
             mandorlo=dict(fusti=(1, 2), hf=1.3, rf=(0.16, 0.11), rami=(3, 5), lr=(1.5, 2.1), apre=0.55, rum=0.22, carte=9, L=0.6, cel="mandorlo"),
             melograno=dict(fusti=(4, 6), hf=0.6, rf=(0.06, 0.045), rami=(1, 3), lr=(0.9, 1.3), apre=0.35, rum=0.25, carte=9, L=0.48, cel="melograno"))[tipo]
    V, E, R, punte = [(0, 0, -0.25)], [], [P["rf"][0] * 1.6], []
    nf = rg.integers(*P["fusti"])
    for s in range(nf):
        a = 2 * np.pi * s / nf + rg.normal(0, 0.3)
        V.append((0.1 * math.cos(a) * nf / 2, 0.1 * math.sin(a) * nf / 2, 0.05)); R.append(P["rf"][0] * 1.15); E.append((0, len(V) - 1))
        lean = 0.35 if tipo == "ulivo" else (0.5 if tipo in ("fico", "melograno") else 0.15)
        top, d = cresci(rg, V, E, R, len(V) - 1, [lean * math.cos(a), lean * math.sin(a), 1], P["hf"] * rg.uniform(0.85, 1.15), *P["rf"], 6, P["rum"], 0.12)
        if tipo == "ulivo":       # nodi e rigonfiamenti del tronco vecchio
            for j in range(len(R) - 6, len(R)): R[j] *= 1 + 0.35 * rg.random() ** 2
        for l in range(rg.integers(*P["rami"])):
            b = a + rg.normal(0, 0.9)
            fine, _ = cresci(rg, V, E, R, top, [P["apre"] * math.cos(b), P["apre"] * math.sin(b), 1], rg.uniform(*P["lr"]), P["rf"][1] * 0.85, 0.05, 5, P["rum"] * 1.2)
            for t in range(rg.integers(2, 4)):
                c = b + rg.normal(0, 0.8)
                tip, _ = cresci(rg, V, E, R, fine, [math.cos(c), math.sin(c), rg.uniform(0.3, 1.1)], rg.uniform(0.6, 1.1), 0.04, 0.015, 3, 0.35)
                punte.append(np.array(V[tip])); punte.append((np.array(V[tip]) + np.array(V[fine])) / 2)
    mc = MAT["corteccia_fico"] if tipo == "fico" else MAT["corteccia"]
    tr = tronco(nome + "_tronco", V, E, R, mc, 1, dict(ulivo=2200, fico=1400, mandorlo=1100, melograno=900)[tipo], 1.0)
    punte = np.array(punte); centro = punte.mean(0); centro[2] -= 0.4
    C, F = [], []
    for q in punte:
        for _ in range(P["carte"]):
            p = q + rg.normal(0, 0.36, 3) * np.array([1, 1, 0.75])
            C.append(carta_casuale(rg, p, P["L"] * rg.uniform(0.8, 1.2), P["cel"], fuori=p[:2] - centro[:2]))
    out = [tr, carte(nome + "_foglie", C, MAT["foglie"], centro)]
    if tipo == "mandorlo":
        Fi = [(c[0] + rg.normal(0, 0.05, 3), c[1], c[2], CELLA["fiori"][0]) for c in C[::2]]
        out.append(carte(nome + "_fiori", Fi, MAT["foglie"], centro))
    if tipo == "melograno":
        out.append(frutti(nome + "_frutti", [c[0] + rg.normal(0, 0.1, 3) for c in C[::20]], 0.045, (0.0, 0.0)))
    return out

def frutti(nome, P, r, _):
    bm = bmesh.new()
    for p in P:
        m = bmesh.ops.create_uvsphere(bm, u_segments=6, v_segments=4, radius=r)
        bmesh.ops.translate(bm, vec=Vector(tuple(p)), verts=m["verts"])
    me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    return oggetto(nome, me, MAT["frutti"])

def vite(nome, seme):
    rg = np.random.default_rng(seme)
    V, E, R = [(0, 0, -0.12)], [], [0.06]
    top, d = cresci(rg, V, E, R, 0, [rg.normal(0, 0.2), rg.normal(0, 0.2), 1], rg.uniform(0.55, 0.75), 0.045, 0.036, 5, 0.32)
    punte = []
    na = rg.integers(3, 5)
    for k in range(na):
        a = 2 * np.pi * k / na + rg.normal(0, 0.3)
        t, _ = cresci(rg, V, E, R, top, [math.cos(a), math.sin(a), 0.9], rg.uniform(0.16, 0.26), 0.026, 0.018, 3, 0.3)
        punte.append(np.array(V[t]))
        # sperone potato
        cresci(rg, V, E, R, t, [math.cos(a), math.sin(a), 1.5], 0.08, 0.014, 0.01, 1, 0.2)
    tr = tronco(nome + "_tronco", V, E, R, MAT["corteccia"], 0, 160, 0.5)
    punte = np.array(punte); centro = punte.mean(0) + np.array([0, 0, 0.1])
    C, U = [], []
    for q in punte:
        for _ in range(6):
            dd = q - centro; dd[2] = 0
            p = q + np.array([0, 0, 0.18]) + rg.normal(0, 0.16, 3) + 0.25 * dd / (np.linalg.norm(dd) + 1e-9)
            C.append(carta_casuale(rg, p, rg.uniform(0.36, 0.46), "vite", fuori=p[:2] - centro[:2]))
        g = q + np.array([0, 0, -0.08]) + rg.normal(0, 0.05, 3); yaw = rg.uniform(0, np.pi)
        for k in range(2):     # grappolo: due carte incrociate che pendono
            y = yaw + k * np.pi / 2; a = np.array([math.cos(y), math.sin(y), 0]) * 0.2
            U.append((g, a, np.array([0, 0, 0.24]), CELLA["uva"][0]))
    return [tr, carte(nome + "_foglie", C, MAT["foglie_vite"], centro), carte(nome + "_uva", U, MAT["foglie_vite"], centro, 0.3)]

def ficodindia(nome, seme):
    """pale ellittiche schiacciate che nascono dal bordo delle pale più vecchie, ognuna girata un po'"""
    rg = np.random.default_rng(seme); bm = bmesh.new(); frutti_p = []
    bm.loops.layers.uv.new("UVMap")     # senza questo calc_uvs non scrive nulla e la pala esce di un colore solo
    def pala(M, liv):
        w, h, t = rg.uniform(0.15, 0.2) * (1.1 if liv == 0 else 1), rg.uniform(0.24, 0.3), 0.032
        r = bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=5, radius=1.0, calc_uvs=True)
        Mf = M @ Matrix.Translation((0, 0, h)) @ Matrix.Diagonal((w, t, h, 1))
        bmesh.ops.transform(bm, matrix=Mf, verts=r["verts"])
        if liv >= 4: 
            for k in range(rg.integers(0, 4)):
                a = rg.uniform(-1.1, 1.1); frutti_p.append(tuple(M @ Vector((w * math.sin(a), 0, h + h * math.cos(a) + 0.03))))
            return
        for k in range(rg.integers(1, 3) if liv < 3 else rg.integers(0, 3)):
            a = rg.uniform(-1.0, 1.0)
            base = Vector((w * math.sin(a) * 0.95, 0, h + h * math.cos(a) * 0.95))
            Mc = M @ Matrix.Translation(base) @ Matrix.Rotation(a * 0.8 + rg.normal(0, 0.25), 4, "Y") @ Matrix.Rotation(rg.normal(0, 0.7), 4, "Z") @ Matrix.Rotation(rg.normal(0, 0.15), 4, "X")
            pala(Mc, liv + 1)
    for k in range(rg.integers(3, 5)):
        a = rg.uniform(0, 2 * np.pi)
        pala(Matrix.Translation((0.25 * math.cos(a), 0.25 * math.sin(a), -0.05)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(rg.normal(0, 0.25), 4, "Y"), 0)
    me = bpy.data.meshes.new(nome + "_pale"); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    return [oggetto(nome + "_pale", me, MAT["pala"]), frutti(nome + "_frutti", frutti_p, 0.035, None)]

def agave(nome, seme):
    rg = np.random.default_rng(seme); V, F = [], []
    nl = 22
    for k in range(nl):
        a = k * 2.39996 + rg.normal(0, 0.1); el = math.radians(78 - 58 * k / nl); L = rg.uniform(0.7, 1.0) * (0.6 + 0.4 * k / nl)
        d = np.array([math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)]); s = np.array([-math.sin(a), math.cos(a), 0])
        n = np.cross(s, d); i0 = len(V); p = np.array([0, 0, 0.05])
        for j in range(8):
            t = j / 7; w = 0.085 * (1 - t) ** 0.8 + 0.004
            dd = d + np.array([0, 0, -0.35 * t * t * (1 - math.sin(el))]); dd /= np.linalg.norm(dd)
            p = p + dd * L / 7 if j else p
            V += [tuple(p - s * w), tuple(p - n * w * 0.35), tuple(p + s * w), tuple(p + n * w * 0.25)]
        for j in range(7):
            b = i0 + 4 * j
            for q in range(4): F.append((b + q, b + (q + 1) % 4, b + 4 + (q + 1) % 4, b + 4 + q))
    me = bpy.data.meshes.new(nome); me.from_pydata(V, [], F); me.update()
    for p in me.polygons: p.use_smooth = True
    return [oggetto(nome, me, MAT["agave"])]

def ciuffo(nome, cel, w, h):
    """una carta sola, in piedi lungo X: il gioco la gira verso la camera (cartello), così costa due triangoli"""
    return [carte(nome, [(np.array([0, 0, h / 2]), np.array([w, 0, 0]), np.array([0, 0, h]), CELLA[cel][0])], MAT["erba"], su=True)]

def rosetta(nome, seme, cel, n, L, u0, u1, inclina):
    rg = np.random.default_rng(seme); C = []
    for k in range(n):
        y = k * 2 * np.pi / n + rg.normal(0, 0.2); t = rg.uniform(*inclina)
        d = np.array([math.cos(y) * math.sin(t), math.sin(y) * math.sin(t), math.cos(t)]); s = np.array([-math.sin(y), math.cos(y), 0])
        l = L * rg.uniform(0.8, 1.15)
        C.append((d * l / 2, s * l * (u1 - u0), d * l, cel, u0, u1))
    return [carte(nome, C, MAT["foglie"], np.array([0, 0, -0.1]), 0.5)]

def geranio(nome, seme):
    rg = np.random.default_rng(seme)
    prof = [(0.0, 0.0), (0.1, 0.0), (0.11, 0.02), (0.15, 0.2), (0.165, 0.2), (0.17, 0.23), (0.155, 0.235), (0.14, 0.215)]
    bm = bmesh.new(); seg = 16; vs = []
    for r, z in prof:
        vs.append([bm.verts.new((r * math.cos(2 * np.pi * i / seg), r * math.sin(2 * np.pi * i / seg), z)) for i in range(seg)])
    for a, b in zip(vs[:-1], vs[1:]):
        for i in range(seg): bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
    me = bpy.data.meshes.new(nome + "_vaso"); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    vaso = oggetto(nome + "_vaso", me, MAT["vaso"])
    C = []
    for k in range(9):
        y = rg.uniform(0, 2 * np.pi); t = rg.uniform(0.0, 0.9)
        p = np.array([0.12 * math.cos(y) * t, 0.12 * math.sin(y) * t, 0.35 + 0.08 * (1 - t)])
        C.append(carta_casuale(rg, p, 0.36, "geranio", fuori=p[:2] if t > 0.2 else None, inclina=rg.normal(0, 0.3)))
    return [vaso, carte(nome + "_pianta", C, MAT["foglie"], np.array([0, 0, 0.2]))]

# ------------------------------------------------------------------ i posti
X0, X1, Z0, Z1 = PLASTICO
def quota(x, z): return float(suolo_quota(S, np.array([x]), np.array([z]))[0])
POSTI = {}
COSTA = np.load(os.path.join(lav, "costa.npz"))
def oltre_costa(x, z): return z > float(np.interp(x, COSTA["x"], COSTA["z"])) - 0.6   # niente piante sul mare
def metti(modelli, x, z, rot=None, sc=1.0, rg=None):
    rot = rg.uniform(0, 2 * np.pi) if rot is None else rot
    if oltre_costa(x, z): return
    for ob in modelli: POSTI.setdefault(ob.name, (ob, []))[1].append((x, z, rot, sc))

rg = np.random.default_rng(7)
ULIVI = [albero(f"ulivo{i}", 100 + i, "ulivo") for i in range(3)]
IMPOSTORI = os.environ.get("NN_IMPOSTORI", "1") != "0"      # NN_IMPOSTORI=0 salta la cottura (qualche minuto)
if IMPOSTORI:
    # D-83: viste da 256 px (KTX2 per la piena, WebP da 128 per chi non apre i KTX2). La tinta è misurata nel gioco: a
    # 41 m la chioma cotta da Cycles veniva più scura e più gialla della maglia vera (si vede più interno in ombra),
    # in tre viste diverse il rapporto in lineare era 1,21-1,27 / 1,21-1,30 / 1,38-1,52 (R G B): qui la media
    for i in range(3): impostori.cuoci(f"ulivo{i}", ULIVI[i], dest, px=256, px_n=128, px_webp=128, ktx2=True, tinta=(1.24, 1.26, 1.44))
for k, (x, z, s) in enumerate(D["ulivi"]): metti(ULIVI[k % 3], x, z, None, s, rg)
FRU = {t: albero(t, 200 + i, t) for i, t in enumerate(("fico", "mandorlo", "melograno"))}
for x, z, t in D["frutteto"]: metti(FRU[t], x, z, None, rg.uniform(0.9, 1.1), rg)
FI = [ficodindia(f"ficoindia{i}", 300 + i) for i in range(2)]
if IMPOSTORI:
    for i in range(2): impostori.cuoci(f"ficoindia{i}", FI[i][:1], dest, px=64, px_n=64)      # solo le pale: i frutti da lontano non si vedono
for k, (x, z) in enumerate(D["fichi_india"]): metti(FI[k % 2], x, z, None, rg.uniform(0.9, 1.2), rg)
AG = agave("agave", 400)
for x, z in [(-26.0, 23.4), (-12.0, 23.6), (4.0, 23.3), (20.0, 23.5), (30.5, 23.7), (37.8, 12.0), (-29.9, -20.0), (-29.9, 10.0), (-4.3, 3.9)]:
    metti(AG, x, z, None, rg.uniform(0.8, 1.15), rg)
VITI = [vite(f"vite{i}", 500 + i) for i in range(3)]
nv = 0
for x0, x1, z0, z1 in D["vigne"]:
    for z in np.arange(z0 + 0.9, z1 - 0.6, 1.6):
        for x in np.arange(x0 + 0.9, x1 - 0.6, 1.6):
            metti(VITI[rg.integers(0, 3)], x + rg.normal(0, 0.06), z + rg.normal(0, 0.06), None, rg.uniform(0.9, 1.1), rg); nv += 1
CIC = rosetta("orto_cicoria", 600, 14, 11, 0.34, 0.27, 0.73, (0.6, 1.25))
FAVE = rosetta("orto_fave", 601, 15, 6, 0.5, 0.05, 0.95, (0.05, 0.45))
ox0, ox1, oz0, oz1 = D["orto"]
for i, z in enumerate(np.arange(oz0 + 0.5, oz1 - 0.3, 0.7)):
    for x in np.arange(ox0 + 0.5, ox1 - 0.4, 0.45 if i % 3 else 0.55):
        if abs(x - (ox0 + ox1) / 2) < 0.6: continue          # il passaggio in mezzo
        metti(FAVE if i % 3 == 2 else CIC, x + rg.normal(0, 0.04), z + rg.normal(0, 0.04), None, rg.uniform(0.8, 1.15), rg)
GER = geranio("geranio", 700)
# davanti alle case, lungo i muri dell'aia [DA VERIFICARE con Davide: posti scelti a occhio sulla pianta]
for x, z in [(-3.2, -3.0), (-2.6, -3.1), (3.0, -3.0), (3.6, -3.05), (9.0, -3.1), (-8.0, -3.0), (-7.5, -3.1), (12.6, -5.6), (13.2, -5.5)]:
    metti(GER, x, z, None, rg.uniform(0.85, 1.15), rg)
ERBA, SECCA = ciuffo("erba", "erba", 0.42, 0.36), ciuffo("erba_secca", "erba_secca", 0.46, 0.42)
mis = np.asarray(Image.open(os.path.join(lav, "suolo-miscela.png")).convert("RGBA")).astype(float) / 255
H, W = mis.shape[:2]; ne = 0
for _ in range(15000):
    x, z = rg.uniform(X0, X1), rg.uniform(Z0, Z1)
    j, i = int((x - X0) / (X1 - X0) * (W - 1)), int((z - Z0) / (Z1 - Z0) * (H - 1))
    if mis[i, j, 1] < 0.55 or any(a <= x <= b and c <= z <= d for a, b, c, d in D["vigne"] + [D["orto"]]): continue
    metti(ERBA if rg.random() < 0.8 else SECCA, x, z, None, rg.uniform(0.7, 1.3), rg); ne += 1
for m in D["muri"]:                              # ciuffi ai piedi dei muretti, da tutte e due le parti
    P = np.array(m["p"], float)
    for a, b in zip(P[:-1], P[1:]):
        L = np.hypot(*(b - a)); t = (b - a) / L; nn = np.array([-t[1], t[0]])
        for s in np.arange(0.3, L, 0.75):
            for sg in (-1, 1):
                if rg.random() < 0.25: continue
                q = a + t * (s + rg.normal(0, 0.15)) + nn * sg * rg.uniform(0.42, 0.6)
                if not (X0 < q[0] < X1 and Z0 < q[1] < Z1): continue
                metti(SECCA if rg.random() < 0.45 else ERBA, q[0], q[1], None, rg.uniform(0.8, 1.4), rg); ne += 1

# ------------------------------------------------------------------ istanze ed esportazione
# ogni maglia sotto un Empty con tanti figli che la condividono → EXT_mesh_gpu_instancing; ordine mescolato
radici = []
for nome, (ob, L) in POSTI.items():
    ob.name = nome + "_maglia"; ob.data.name = nome
    e = bpy.data.objects.new(nome, None); bpy.context.scene.collection.objects.link(e); radici.append(e)
    ordine = rg.permutation(len(L))
    for k in ordine:
        x, z, rot, sc = L[k]
        c = bpy.data.objects.new(f"{nome}.{k}", ob.data); bpy.context.scene.collection.objects.link(c)
        c.location = (x, -z, quota(x, z) - 0.02); c.rotation_euler = (0, 0, rot); c.scale = (sc, sc, sc); c.parent = e
    bpy.data.objects.remove(ob)
esporta_glb(os.path.join(dest, "vegetazione.glb"), None, export_gpu_instances=True, export_image_quality=85, export_normals=True,
            export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=False)
print("vegetazione:", {k: len(v[1]) for k, v in POSTI.items()}, "viti", nv, "erba", ne)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(lav, "vegetazione.blend"))
