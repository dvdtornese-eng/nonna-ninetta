"""11 · Gli animali della masseria, modellati, armati e animati da zero: un GLB per specie.

  run.sh animali.py -- <specie: gallina | gallo | pulcino | gatto | cane | asino> <cartella dei modelli> [anteprima.png]

Come sono fatti (tecniche da gioco, niente primitive appiccicate):
- il corpo è uno scheletro di punti con un raggio ciascuno, rivestito dal modificatore Skin e lisciato (Subsurf):
  ne esce una pelle unica, organica, senza giunture, con zampe, collo e coda attaccati al corpo;
- i dettagli (becco, cresta, bargigli, occhi, orecchie, ali, penne della coda, collare) sono pezzi a parte
  attaccati a un osso solo;
- lo scheletro è fatto a mano per ogni specie; i pesi della pelle si calcolano dalla distanza dalle ossa (le due
  più vicine, sfumate), così ogni punto segue l'osso giusto senza strappi;
- il colore del manto è nei colori dei vertici (macchie, pancia chiara, tigrato, muso bianco...) e il materiale
  «pelo» si può tingere nel gioco: galline bianche e rosse, gatto rosso e gatto nero con la stessa maglia;
- le animazioni sono azioni di Blender a 24 fotogrammi al secondo, fatte con funzioni del tempo che tornano al punto
  di partenza (cicli senza scatti); il gioco le sceglie per nome (cammina, ferma, becca, dorme, seduto...).
Con un terzo argomento disegna con Cycles un'anteprima di ogni animazione, per controllare le pose.
"""
import bpy, bmesh, os, sys, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
arg = argomenti(); SPECIE, dest = arg[0], arg[1]; ANTE = arg[2] if len(arg) > 2 else None
pulisci()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
rg = np.random.default_rng(abs(hash(SPECIE)) % 1000)
sc = bpy.context.scene; sc.render.fps = 24

# ------------------------------------------------------------------ materiali
def mat(nome, rgb, ruvido=0.8, vc=False):
    m = bpy.data.materials.get(nome)
    if m: return m
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = ruvido
    if vc:
        c = nt.nodes.new("ShaderNodeVertexColor"); c.layer_name = "Col"; nt.links.new(c.outputs["Color"], b.inputs["Base Color"])
    else: b.inputs["Base Color"].default_value = (*rgb, 1)
    return m

# ------------------------------------------------------------------ costruzione
PARTI = []          # (oggetto, ossa candidate o nome di un osso solo)
def skin(nome, V, E, R, sub, ossa, materiale, radici=(0,)):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(v) for v in V], E, []); me.update()
    ob = bpy.data.objects.new(nome, me); sc.collection.objects.link(ob)
    m = ob.modifiers.new("skin", "SKIN"); m.branch_smoothing = 0.75; m.use_smooth_shade = True
    for i, r in enumerate(R): me.skin_vertices[0].data[i].radius = (r, r)
    for i in radici: me.skin_vertices[0].data[i].use_root = True
    if sub: ob.modifiers.new("sub", "SUBSURF").levels = sub
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    for mm in list(ob.modifiers): bpy.ops.object.modifier_apply(modifier=mm.name)
    ob.select_set(False)
    me.materials.append(materiale); PARTI.append((ob, ossa)); return ob

def solido(nome, bm, osso, materiale, liscio=True):
    me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = liscio
    ob = bpy.data.objects.new(nome, me); sc.collection.objects.link(ob); me.materials.append(materiale)
    PARTI.append((ob, osso)); return ob

def ellissoide(c, s, rot=None, seg=(12, 8), bm=None):
    bm = bm or bmesh.new(); r = bmesh.ops.create_uvsphere(bm, u_segments=seg[0], v_segments=seg[1], radius=1.0)
    M = Matrix.Translation(Vector(c)) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*s, 1))
    bmesh.ops.transform(bm, matrix=M, verts=r["verts"]); return bm

def cono(a, b, r0, r1=0.0, seg=10, bm=None):
    bm = bm or bmesh.new(); a, b = Vector(a), Vector(b); d = b - a
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r0, radius2=max(r1, 1e-4), depth=d.length)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ q.to_matrix().to_4x4(), verts=r["verts"]); return bm

def lama(punti, larg, spess, bm=None):
    """penna o cresta: striscia lungo i punti, larghezza variabile, con spessore"""
    bm = bm or bmesh.new(); P = [Vector(p) for p in punti]; n = len(P); vs = []
    for i, p in enumerate(P):
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized(); lat = t.cross(Vector((1, 0, 0))).normalized()
        w = larg[i] if hasattr(larg, "__len__") else larg * math.sin(math.pi * (0.15 + 0.85 * i / (n - 1))) + 0.002
        vs.append([bm.verts.new(p + lat * w + Vector((sx * spess, 0, 0))) for sx in (-1, 1) for _ in (0,)] +
                  [bm.verts.new(p - lat * w + Vector((sx * spess, 0, 0))) for sx in (-1, 1)])
    for a, b in zip(vs[:-1], vs[1:]):
        for i, j in ((0, 1), (1, 3), (3, 2), (2, 0)): bm.faces.new((a[i], a[j], b[j], b[i]))
    return bm

OSSA = []
def osso(nome, testa, coda, padre=None): OSSA.append((nome, testa, coda, padre))

def dist_segmento(P, a, b):
    a, b = np.array(a), np.array(b); ab = b - a; t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(P - (a + t[:, None] * ab), axis=1)

def finisci(colore):
    """armatura, pesi, unione dei pezzi, colori dei vertici"""
    ad = bpy.data.armatures.new(SPECIE + "_ossa"); arm = bpy.data.objects.new(SPECIE, ad); sc.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm; arm.select_set(True); bpy.ops.object.mode_set(mode="EDIT")
    for n, h, t, p in OSSA:
        eb = ad.edit_bones.new(n); eb.head = h; eb.tail = t; eb.align_roll(Vector((1, 0, 0)))
    for n, h, t, p in OSSA:
        if p: ad.edit_bones[n].parent = ad.edit_bones[p]
    bpy.ops.object.mode_set(mode="OBJECT"); arm.select_set(False)
    seg = {n: (np.array(h), np.array(t)) for n, h, t, p in OSSA}
    for ob, ossa in PARTI:
        P = np.array([v.co[:] for v in ob.data.vertices])
        if isinstance(ossa, str):
            g = ob.vertex_groups.new(name=ossa); g.add(list(range(len(P))), 1.0, "REPLACE"); continue
        D = np.stack([dist_segmento(P, *seg[o]) for o in ossa], 1)
        W = 1.0 / (D + 0.004) ** 4; idx = np.argsort(-W, 1)[:, :2]
        w2 = np.take_along_axis(W, idx, 1); w2 /= w2.sum(1, keepdims=True)
        gr = {o: ob.vertex_groups.new(name=o) for o in ossa}
        for i in range(len(P)):
            for k in range(2):
                if w2[i, k] > 0.02: gr[ossa[idx[i, k]]].add([i], float(w2[i, k]), "ADD")
    bpy.ops.object.select_all(action="DESELECT")
    for ob, _ in PARTI: ob.select_set(True)
    corpo = PARTI[0][0]; bpy.context.view_layer.objects.active = corpo; bpy.ops.object.join(); corpo.name = SPECIE + "_corpo"
    me = corpo.data; me.name = SPECIE
    ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER"); me.color_attributes.active_color = ca
    col = np.ones((len(me.loops), 4))
    for p in me.polygons:
        pelo = me.materials[p.material_index].name == "pelo"
        for li in p.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            if pelo: col[li, :3] = np.clip(np.array(colore(v)) * (1 + rg.normal(0, 0.035)), 0, 1)
    ca.data.foreach_set("color", col.ravel())
    corpo.parent = arm; mo = corpo.modifiers.new("ossa", "ARMATURE"); mo.object = arm
    return arm, corpo

# ------------------------------------------------------------------ animazione
def clip(arm, nome, N, posa):
    """posa(t) → {osso: [(asse, gradi), ...] | ('loc', (x,y,z)) | ('scala', (x,y,z))}; t da 0 a 1, ciclo chiuso"""
    act = bpy.data.actions.new(SPECIE + "_" + nome); act.use_fake_user = True
    arm.animation_data_create(); arm.animation_data.action = act
    # chiavi solo sulle ossa che la posa muove davvero (file più leggeri); le altre restano a riposo
    mosse = set()
    for f in range(N + 1): mosse |= set(posa(f / N).keys())
    for f in range(N + 1):
        P = posa(f / N)
        for pb in arm.pose.bones:
            if pb.name not in mosse: continue
            pb.rotation_mode = "QUATERNION"
            B = pb.bone.matrix_local.to_3x3().inverted()
            q = Quaternion(); loc = Vector(); s = Vector((1, 1, 1))
            for voce in P.get(pb.name, []):
                if voce[0] == "loc": loc = B @ Vector(voce[1])
                elif voce[0] == "scala": s = Vector(voce[1])
                else: q = q @ Quaternion(B @ Vector(voce[0]), math.radians(voce[1]))
            pb.rotation_quaternion = q; pb.location = loc; pb.scale = s
            pb.keyframe_insert("rotation_quaternion", frame=f + 1)
            voci = [v[0] for f2 in (0, 0.37, 0.71) for v in posa(f2).get(pb.name, [])]
            if "loc" in voci: pb.keyframe_insert("location", frame=f + 1)
            if "scala" in voci: pb.keyframe_insert("scale", frame=f + 1)
    arm.animation_data.action = None
    return act

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
S2 = lambda t: math.sin(2 * math.pi * t)
C2 = lambda t: math.cos(2 * math.pi * t)
def liscio(a, b, t): x = min(1, max(0, (t - a) / (b - a))); return x * x * (3 - 2 * x)
def impulso(t, c, w): return math.exp(-((t - c) / w) ** 2)

# ------------------------------------------------------------------ uccelli
def uccello(gallo=False, pulcino=False):
    k = 1.2 if gallo else (0.33 if pulcino else 1.0)
    s = lambda p: tuple(np.array(p) * k)
    pelo = mat("pelo", (1, 1, 1), 0.9, True); rosso = mat("cresta", (0.75, 0.08, 0.06), 0.55)
    giallo = mat("becco", (0.86, 0.62, 0.2), 0.5); occhio = mat("occhio", (0.08, 0.04, 0.02), 0.15)
    if pulcino:
        solido("corpo", ellissoide(s((0, .02, .17)), (.13 * k, .16 * k, .125 * k), seg=(16, 12)), "corpo", pelo)
        solido("testa", ellissoide(s((0, -.1, .3)), (.092 * k, .095 * k, .09 * k), seg=(14, 10)), "testa", pelo)
    else:
        V = [(0, .16, .30), (0, .09, .27), (0, 0, .245), (0, -.085, .265), (0, -.115, .33), (0, -.125, .39), (0, -.135, .44),
             (0, -.165, .437), (0, .2, .38), (0, .22, .43), (.055, .02, .17), (-.055, .02, .17)]
        R = [.07, .115, .135, .115, .07, .048, .046, .032, .05, .03, .05, .05]
        E = [(9, 8), (8, 0), (0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (2, 10), (2, 11)]
        if gallo: V[3] = (0, -.095, .285); V[4] = (0, -.12, .36); V[5] = (0, -.13, .43); V[6] = (0, -.14, .48); V[7] = (0, -.17, .477); R[4] = .075; R[5] = .055
    corpo_ossa = ["corpo", "collo", "testa", "coda", "gamba_L", "gamba_R"] if not pulcino else ["corpo", "testa", "gamba_L", "gamba_R"]
    if not pulcino: skin("corpo", [s(v) for v in V], E, [r * k for r in R], 2, corpo_ossa, pelo)
    for lato, sg in (("L", 1), ("R", -1)):
        x = .055 * sg
        Vg = [(x, .02, .15), (x, .0, .04), (x, -.01, .012), (x, -.075, .006), (x + .04 * sg, -.05, .006), (x - .035 * sg, -.05, .006), (x, .04, .008)]
        Rg = [.016, .011, .011, .006, .0055, .0055, .005]
        if pulcino: Vg[0] = (x, .02, .3); Rg = [r * 1.8 for r in Rg]
        skin("zampa_" + lato, [s(v) for v in Vg], [(0, 1), (1, 2), (2, 3), (2, 4), (2, 5), (2, 6)], [r * k for r in Rg], 1, ["gamba_" + lato, "piede_" + lato], giallo)
        # ali (ellissoidi schiacciati lungo il fianco) e occhi
        if pulcino:
            solido("ala_" + lato, ellissoide(s((.12 * sg, .03, .18)), (.03 * k, .08 * k, .055 * k), Matrix.Rotation(-0.3, 4, "X")), "corpo", pelo)
            solido("occhio_" + lato, ellissoide(s((.06 * sg, -.165, .32)), (.016 * k,) * 3, seg=(8, 6)), "testa", occhio)
        else:
            solido("ala_" + lato, ellissoide(s((.112 * sg, .02, .262)), (.032 * k, .125 * k, .075 * k), Matrix.Rotation(-0.25, 4, "X")), "ala_" + lato, pelo)
            ey = s((.034 * sg, -.15, .447)) if not gallo else s((.034 * sg, -.155, .487))
            solido("occhio_" + lato, ellissoide(ey, (.0085 * k,) * 3, seg=(8, 6)), "testa", occhio)
    if pulcino:
        solido("becco", cono(s((0, -.18, .29)), s((0, -.23, .28)), .024 * k, 0.0, 8), "testa", giallo)
        return
    hy = .48 if gallo else .44
    solido("becco", cono(s((0, -.185, hy - .005)), s((0, -.225, hy - .015)), .014 * k, 0.0, 10), "testa", giallo)
    # cresta seghettata e bargigli
    n, alt = (6, .05) if gallo else (5, .022)
    pts = []; larg = []
    for i in range(n * 2 + 1):
        t = i / (n * 2); y = -.185 + .09 * t; base = hy + .02 + .008 * math.sin(math.pi * t)
        pts.append((0, y, base + (alt * (0.6 + 0.4 * math.sin(math.pi * t)) if i % 2 else 0))); larg.append(.012 if i % 2 else .006)
    bm = bmesh.new()
    for i in range(len(pts) - 1):
        a, b = Vector(s(pts[i])), Vector(s(pts[i + 1])); c = Vector(s((0, (pts[i][1] + pts[i + 1][1]) / 2, hy + .008)))
        for sx in (-.004 * k, .004 * k):
            pass
    cresta = []
    for i in range(n):
        t0 = i / n; t1 = (i + 1) / n
        y0, y1 = -.18 + .085 * t0, -.18 + .085 * t1; ym = (y0 + y1) / 2
        h = alt * (0.55 + 0.45 * math.sin(math.pi * (i + 0.5) / n))
        bm = cono(s((0, ym, hy + .01)), s((0, ym + .004, hy + .02 + h)), (y1 - y0) * 0.62 * k, 0.003 * k, 8, bm)
    bmesh.ops.scale(bm, vec=Vector((0.35, 1, 1)), verts=bm.verts)
    solido("cresta", bm, "testa", rosso)
    bm = None
    for sg in (1, -1):
        bm = ellissoide(s((.009 * sg, -.18, hy - .045 - (.012 if gallo else 0))), (.006 * k, .012 * k, (.028 if gallo else .016) * k), bm=bm)
    solido("bargigli", bm, "testa", rosso)
    # coda: ventaglio di penne (gallina) o falce di penne lunghe e ricurve (gallo)
    bm = bmesh.new()
    if gallo:
        for j in range(7):
            sx = (j - 3) * .012; a0 = 0.15 + 0.1 * j
            P = [s((sx, .17 + .25 * u * math.cos(a0), .33 + .3 * math.sin(math.pi * u * 0.8) * (1 - .25 * j / 7))) for u in np.linspace(0, 1, 7)]
            bm = lama(P, .022 * k, .002 * k, bm)
    else:
        for j in range(5):
            sx = (j - 2) * .018
            P = [s((sx * (1 + u), .17 + .06 * u, .31 + .13 * u)) for u in np.linspace(0, 1, 5)]
            bm = lama(P, .022 * k, .002 * k, bm)
    solido("coda", bm, "coda", pelo, False)

def ossa_uccello(k, pulcino):
    s = lambda p: Vector(p) * k
    osso("radice", s((0, 0, 0)), s((0, 0, .08)))
    if pulcino:
        osso("corpo", s((0, .1, .17)), s((0, -.05, .2)), "radice"); osso("testa", s((0, -.05, .22)), s((0, -.15, .32)), "corpo")
    else:
        osso("corpo", s((0, .1, .25)), s((0, -.08, .27)), "radice")
        osso("collo", s((0, -.11, .31)), s((0, -.13, .42)), "corpo"); osso("testa", s((0, -.13, .42)), s((0, -.19, .44)), "collo")
        osso("coda", s((0, .12, .28)), s((0, .2, .42)), "corpo")
        for l, sg in (("L", 1), ("R", -1)): osso("ala_" + l, s((.1 * sg, -.06, .28)), s((.11 * sg, .12, .27)), "corpo")
    for l, sg in (("L", 1), ("R", -1)):
        osso("gamba_" + l, s((.055 * sg, .02, .2 if not pulcino else .3)), s((.055 * sg, 0, .04)), "radice")
        osso("piede_" + l, s((.055 * sg, 0, .04)), s((.055 * sg, -.06, .006)), "gamba_" + l)

def clip_uccello(arm, pulcino):
    collo = "testa" if pulcino else "collo"
    def cammina(t):
        P = {"radice": [("loc", (0, 0, .006 * C2(2 * t)))], "corpo": [(Y, 4 * S2(t))], collo: [(X, -10 * S2(2 * t))]}
        for l, ph in (("L", 0), ("R", .5)):
            P["gamba_" + l] = [(X, 28 * S2(t + ph))]; P["piede_" + l] = [(X, 35 * max(0, -C2(t + ph)))]
        if not pulcino: P["coda"] = [(Z, 5 * S2(t))]
        return P
    def becca(t):
        g = impulso(t, .3, .08) + impulso(t, .62, .08)
        return {collo: [(X, (62 if not pulcino else 40) * min(1, liscio(0, .15, t) * (1 - liscio(.8, .95, t)) * 0.6 + 0.4 * g))],
                "corpo": [(X, 14 * liscio(0, .15, t) * (1 - liscio(.8, .95, t)))]}
    def ferma(t):
        yaw = 32 * (liscio(.05, .12, t) - liscio(.45, .52, t)) - 28 * (liscio(.5, .57, t) - liscio(.85, .92, t))
        P = {collo: [(Z, yaw), (Y, 8 * math.sin(t * 6 * math.pi))]}
        if not pulcino:
            P["coda"] = [(Z, 9 * math.sin(t * 50) * impulso(t, .7, .04))]
            for l, sg in (("L", 1), ("R", -1)): P["ala_" + l] = [(Y, -sg * 12 * impulso(t, .72, .03))]
        return P
    clip(arm, "cammina", 14 if pulcino else 16, cammina); clip(arm, "becca", 30, becca); clip(arm, "ferma", 72, ferma)

# ------------------------------------------------------------------ quadrupedi
def quadrupede(Q):
    """Q: punti della schiena, della coda e di una zampa anteriore e una posteriore (sinistre; le destre a specchio)"""
    nomi, V, R, E = [], [], [], []
    def punto(n, p, r):
        nomi.append(n); V.append(p); R.append(r); return len(V) - 1
    def catena(lista, da=None):
        prec = da
        for n, p, r in lista:
            i = punto(n, p, r)
            if prec is not None: E.append((prec, i))
            prec = i
        return prec
    catena(Q["schiena"]); ia = nomi.index(Q["attacco_post"]); ip = nomi.index(Q["attacco_ant"])
    catena(Q["coda"], nomi.index(Q["attacco_coda"]))
    for sg in (1, -1):
        catena([(n + ("_L" if sg > 0 else "_R"), (p[0] * sg, p[1], p[2]), r) for n, p, r in Q["ant"]], ip)
        catena([(n + ("_L" if sg > 0 else "_R"), (p[0] * sg, p[1], p[2]), r) for n, p, r in Q["post"]], ia)
    return V, E, R

def ossa_quadrupede(Q):
    P = {n: p for n, p, r in Q["schiena"] + Q["coda"]}
    for n, p, r in Q["ant"] + Q["post"]:
        P[n + "_L"] = p; P[n + "_R"] = (-p[0], p[1], p[2])
    osso("radice", (0, 0, 0), (0, 0, Q["alt"] * 0.3))
    for nome, a, b, padre in Q["ossa"]:
        osso(nome, Vector(P[a]) if isinstance(a, str) else Vector(a), Vector(P[b]) if isinstance(b, str) else Vector(b), padre)
    for l in ("L", "R"):
        for nome, a, b, padre in Q["ossa_zampa"]:
            osso(nome + "_" + l, Vector(P[a + "_" + l]), Vector(P[b + "_" + l]), padre if padre in ("schiena", "anca") else padre + "_" + l)

def cammina_quadrupede(A, B, coda=("coda1", "coda2", "coda3")):
    def posa(t):
        P = {"radice": [("loc", (0, 0, .012 * A / 25 * C2(2 * t)))], "schiena": [(Y, 2.5 * S2(t))], "collo": [(X, 3 * S2(2 * t))]}
        for l, ph_a, ph_p in (("L", .25, 0), ("R", .75, .5)):
            fa, fp = t + ph_a, t + ph_p
            P["spalla_" + l] = [(X, A * S2(fa))]; P["avamb_" + l] = [(X, B * max(0, -C2(fa)))]
            P["coscia_" + l] = [(X, A * S2(fp))]; P["stinco_" + l] = [(X, -B * 0.8 * max(0, -C2(fp)))]
        for i, c in enumerate(coda): P[c] = [(Z, 8 * S2(t - .15 * i))]
        return P
    return posa

def specie_quadrupede(Q, colore, extra, pose):
    V, E, R = quadrupede(Q)
    pelo = mat("pelo", (1, 1, 1), Q.get("ruvido", 0.9), True)
    ossa = [o[0] for o in Q["ossa"]] + [o[0] + "_" + l for l in ("L", "R") for o in Q["ossa_zampa"]]
    skin("corpo", V, E, R, 2, ossa, pelo)
    extra()
    ossa_quadrupede(Q)
    arm, corpo = finisci(colore)
    for nome, N, f in pose: clip(arm, nome, N, f)
    return arm, corpo

OSSA_ZAMPA = [("spalla", "spalla", "gomito", "schiena"), ("avamb", "gomito", "polso", "spalla"), ("mano", "polso", "zampa", "avamb"),
              ("coscia", "coscia", "ginocchio", "anca"), ("stinco", "ginocchio", "garretto", "coscia"), ("piede", "garretto", "zampa", "stinco")]

def gatto():
    Q = dict(alt=.25, attacco_post="anca", attacco_ant="petto", attacco_coda="coda0",
             schiena=[("coda0", (0, .19, .21), .03), ("anca", (0, .13, .215), .058), ("ventre", (0, .03, .205), .066), ("petto", (0, -.08, .215), .062),
                      ("collo", (0, -.14, .25), .042), ("testa", (0, -.18, .29), .058), ("muso", (0, -.228, .272), .03), ("naso", (0, -.243, .27), .016)],
             coda=[("c1", (0, .25, .205), .022), ("c2", (0, .33, .19), .02), ("c3", (0, .41, .2), .017), ("c4", (0, .47, .24), .014), ("c5", (0, .5, .29), .011)],
             ant=[("spalla", (.038, -.085, .17), .03), ("gomito", (.036, -.095, .095), .021), ("polso", (.035, -.1, .035), .016), ("zampa", (.035, -.118, .012), .017)],
             post=[("coscia", (.042, .13, .17), .042), ("ginocchio", (.042, .085, .1), .026), ("garretto", (.04, .15, .05), .017), ("zampa", (.04, .135, .012), .017)],
             ossa=[("anca", "coda0", "ventre", "radice"), ("schiena", "ventre", "petto", "anca"), ("collo", "petto", "testa", "schiena"),
                   ("testa", "testa", "naso", "collo"), ("coda1", "coda0", "c2", "anca"), ("coda2", "c2", "c4", "coda1"), ("coda3", "c4", "c5", "coda2")],
             ossa_zampa=OSSA_ZAMPA)
    def extra():
        orecchio = mat("orecchio", (0.85, 0.6, 0.6), 0.7)
        for sg, l in ((1, "L"), (-1, "R")):
            bm = cono((.03 * sg, -.172, .325), (.042 * sg, -.168, .382), .022, 0.002, 4)
            bmesh.ops.scale(bm, vec=Vector((1, .45, 1)), verts=bm.verts, space=Matrix.Translation((-.03 * sg, .172, -.325)))
            solido("orecchio_" + l, bm, "testa", mat("pelo", (1, 1, 1)))
            solido("iride_" + l, ellissoide((.026 * sg, -.222, .3), (.012, .008, .012), seg=(10, 8)), "occhio_" + l, mat("occhio_gatto", (0.62, 0.68, 0.2), 0.15))
            solido("pupilla_" + l, ellissoide((.029 * sg, -.229, .3), (.0025, .003, .0095), seg=(6, 6)), "occhio_" + l, mat("occhio", (0.02, 0.02, 0.02), 0.1))
        solido("naso", ellissoide((0, -.256, .276), (.008, .005, .006), seg=(8, 6)), "testa", mat("naso_rosa", (0.8, 0.45, 0.45), 0.5))
        for sg, l in ((1, "L"), (-1, "R")): osso("occhio_" + l, (.026 * sg, -.222, .3), (.026 * sg, -.24, .3), "testa")
    def colore(v):
        x, y, z = v
        striscia = 0.5 + 0.5 * math.sin(y * 70 + 6 * math.sin(z * 40) + 3 * abs(x) * 30)
        base = 0.62 + 0.38 * (1 - striscia) ** 2
        pancia = liscio(.19, .14, z) * (abs(x) < .05)
        return (min(1, base + .35 * pancia),) * 3
    A = 24
    def dorme(t):
        P = {"radice": [("loc", (0, 0, -.135))], "schiena": [("scala", (1, 1, 1 + .035 * S2(t)))],
             "collo": [(X, 32), (Z, -25)], "testa": [(X, 18)],
             "coda1": [(Z, 65), (X, -30)], "coda2": [(Z, 65), (X, -10)], "coda3": [(Z, 55 + 6 * S2(t))]}
        for l in ("L", "R"):
            P["spalla_" + l] = [(X, -78)]; P["avamb_" + l] = [(X, 70)]; P["mano_" + l] = [(X, 10)]
            P["coscia_" + l] = [(X, -70)]; P["stinco_" + l] = [(X, 120)]; P["piede_" + l] = [(X, -45)]
            P["occhio_" + l] = [("scala", (1, 1, .12))]
        return P
    def seduto(t):
        P = {"radice": [("loc", (0, 0, -.05))], "anca": [(X, -38)], "schiena": [(X, -6)], "collo": [(X, 40 + 3 * S2(t)), (Z, 12 * S2(t / 2 if False else t))],
             "coda1": [(X, -20), (Z, 40)], "coda2": [(Z, 35 + 10 * S2(t))], "coda3": [(Z, 25 + 15 * S2(t + .2))]}
        for l in ("L", "R"):
            P["spalla_" + l] = [(X, 44)]; P["coscia_" + l] = [(X, -55)]; P["stinco_" + l] = [(X, 115)]; P["piede_" + l] = [(X, -60)]
        return P
    specie_quadrupede(Q, colore, extra, [("cammina", 24, cammina_quadrupede(A, 40)), ("dorme", 96, dorme), ("seduto", 96, seduto)])

def cane():
    Q = dict(alt=.45, attacco_post="anca", attacco_ant="petto", attacco_coda="coda0", ruvido=0.85,
             schiena=[("coda0", (0, .3, .42), .045), ("anca", (0, .24, .43), .1), ("ventre", (0, .08, .415), .11), ("petto", (0, -.1, .44), .12),
                      ("collo", (0, -.19, .53), .075), ("testa", (0, -.25, .6), .085), ("muso", (0, -.33, .575), .05), ("naso", (0, -.38, .57), .032)],
             coda=[("c1", (0, .37, .47), .03), ("c2", (0, .44, .53), .024), ("c3", (0, .5, .56), .017), ("c4", (0, .54, .57), .012)],
             ant=[("spalla", (.07, -.12, .36), .055), ("gomito", (.065, -.12, .2), .038), ("polso", (.06, -.13, .07), .028), ("zampa", (.06, -.155, .022), .032)],
             post=[("coscia", (.075, .22, .35), .075), ("ginocchio", (.075, .15, .2), .042), ("garretto", (.07, .25, .1), .028), ("zampa", (.07, .23, .022), .032)],
             ossa=[("anca", "coda0", "ventre", "radice"), ("schiena", "ventre", "petto", "anca"), ("collo", "petto", "testa", "schiena"),
                   ("testa", "testa", "naso", "collo"), ("coda1", "coda0", "c2", "anca"), ("coda2", "c2", "c3", "coda1"), ("coda3", "c3", "c4", "coda2")],
             ossa_zampa=OSSA_ZAMPA)
    def extra():
        for sg, l in ((1, "L"), (-1, "R")):
            solido("orecchio_" + l, ellissoide((.078 * sg, -.245, .585), (.014, .05, .075), Matrix.Rotation(-.25 * sg, 4, "Y") @ Matrix.Rotation(.2, 4, "X")), "orecchio_" + l, mat("pelo", (1, 1, 1)))
            solido("occhio_" + l, ellissoide((.042 * sg, -.322, .628), (.016, .011, .016), seg=(10, 8)), "testa", mat("occhio", (0.08, 0.04, 0.02), 0.12))
            osso("orecchio_" + l, (.075 * sg, -.24, .64), (.08 * sg, -.25, .52), "testa")
        solido("tartufo", ellissoide((0, -.405, .58), (.026, .018, .02), seg=(10, 8)), "testa", mat("tartufo", (0.04, 0.03, 0.03), 0.3))
        bm = bmesh.new(); r = bmesh.ops.create_circle(bm, cap_ends=False, segments=20, radius=.088)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((0, -.19, .53)) @ Matrix.Rotation(-0.75, 4, "X"), verts=r["verts"])
        ed = bmesh.ops.extrude_edge_only(bm, edges=bm.edges[:]); bmesh.ops.translate(bm, vec=Vector((0, .012, .02)), verts=[v for v in ed["geom"] if isinstance(v, bmesh.types.BMVert)])
        solido("collare", bm, "collo", mat("collare", (0.62, 0.08, 0.06), 0.6))
    def colore(v):
        x, y, z = v
        bianco = max(liscio(.46, .38, z) * liscio(.25, .29, z) * liscio(-.02, -.12, y) * liscio(.07, .04, abs(x)), liscio(.06, .03, z) * 0.9, liscio(-.34, -.37, y) * liscio(.6, .56, z))
        scuro = liscio(.48, .52, z) * liscio(-.1, .25, y) * (abs(x) < .06) * 0.5
        base = np.array([0.56, 0.36, 0.2]) * (1 - .35 * scuro)
        return tuple(base * (1 - bianco) + np.array([0.93, 0.9, 0.84]) * bianco)
    def sdraiato(t):
        P = {"radice": [("loc", (0, 0, -.24))], "schiena": [("scala", (1, 1, 1 + .03 * S2(2 * t)))], "collo": [(X, 8), (Z, 15 * liscio(.3, .4, t) * (1 - liscio(.8, .9, t)))],
             "coda1": [(X, 45), (Z, 30)], "coda2": [(Z, 20 + 6 * S2(t))]}
        for l in ("L", "R"):
            P["spalla_" + l] = [(X, -80)]; P["avamb_" + l] = [(X, -5)]; P["mano_" + l] = [(X, 10)]
            P["coscia_" + l] = [(X, -75)]; P["stinco_" + l] = [(X, 115)]; P["piede_" + l] = [(X, -40)]
        return P
    def seduto(t, wag=10, f=1):
        P = {"radice": [("loc", (0, 0, -.09))], "anca": [(X, -36)], "schiena": [(X, -8), ("scala", (1, 1, 1 + .02 * S2(4 * t)))], "collo": [(X, 42), (Y, 10 * S2(t) * (f > 1))],
             "coda1": [(X, 60), (Z, wag * S2(f * t))], "coda2": [(Z, wag * S2(f * t - .1))], "coda3": [(Z, wag * S2(f * t - .2))]}
        for l in ("L", "R"):
            P["spalla_" + l] = [(X, 42)]; P["coscia_" + l] = [(X, -55)]; P["stinco_" + l] = [(X, 110)]; P["piede_" + l] = [(X, -55)]
            P["orecchio_" + l] = [(X, 8 * S2(f * t) * (f > 1))]
        return P
    specie_quadrupede(Q, colore, extra, [("cammina", 22, cammina_quadrupede(24, 38)), ("sdraiato", 96, sdraiato),
                                         ("seduto", 96, lambda t: seduto(t, 10, 1)), ("scodinzola", 48, lambda t: seduto(t, 38, 8))])

def asino():
    Q = dict(alt=1.05, attacco_post="anca", attacco_ant="petto", attacco_coda="coda0", ruvido=0.95,
             schiena=[("coda0", (0, .56, .98), .075), ("anca", (0, .42, .95), .29), ("ventre", (0, .1, .89), .345), ("petto", (0, -.26, .95), .295),
                      ("collo1", (0, -.43, 1.1), .215), ("collo2", (0, -.53, 1.28), .165), ("testa", (0, -.61, 1.37), .145), ("muso", (0, -.79, 1.25), .125), ("naso", (0, -.88, 1.19), .1)],
             coda=[("c1", (0, .63, .9), .026), ("c2", (0, .67, .72), .018), ("c3", (0, .68, .56), .02), ("c4", (0, .68, .45), .034)],
             ant=[("spalla", (.14, -.26, .8), .15), ("gomito", (.13, -.25, .55), .092), ("ginocchio", (.12, -.26, .32), .07), ("polso", (.12, -.27, .1), .055), ("zampa", (.12, -.28, .035), .066)],
             post=[("coscia", (.16, .4, .78), .2), ("ginocchio", (.15, .33, .55), .105), ("garretto", (.14, .47, .32), .064), ("polso", (.13, .44, .1), .055), ("zampa", (.13, .43, .035), .066)],
             ossa=[("anca", "coda0", "ventre", "radice"), ("schiena", "ventre", "petto", "anca"), ("collo", "petto", "collo2", "schiena"),
                   ("testa", "collo2", "naso", "collo"), ("coda1", "coda0", "c2", "anca"), ("coda2", "c2", "c3", "coda1"), ("coda3", "c3", "c4", "coda2")],
             ossa_zampa=[("spalla", "spalla", "gomito", "schiena"), ("avamb", "gomito", "ginocchio", "spalla"), ("mano", "ginocchio", "zampa", "avamb"),
                         ("coscia", "coscia", "ginocchio", "anca"), ("stinco", "ginocchio", "garretto", "coscia"), ("piede", "garretto", "zampa", "stinco")])
    # le zampe dell'asino hanno un punto in più: lo tolgo dai nomi delle ossa (polso resta nella pelle)
    def extra():
        for sg, l in ((1, "L"), (-1, "R")):
            bm = cono((.065 * sg, -.57, 1.44), (.12 * sg, -.55, 1.72), .045, .012, 10)
            bmesh.ops.scale(bm, vec=Vector((1, .5, 1)), verts=bm.verts, space=Matrix.Translation((-.065 * sg, .57, -1.44)))
            solido("orecchio_" + l, bm, "orecchio_" + l, mat("pelo", (1, 1, 1)))
            osso("orecchio_" + l, (.065 * sg, -.57, 1.44), (.12 * sg, -.55, 1.72), "testa")
            solido("occhio_" + l, ellissoide((.085 * sg, -.67, 1.38), (.022, .016, .02), seg=(10, 8)), "testa", mat("occhio", (0.08, 0.04, 0.02), 0.12))
        bm = None
        for i, u in enumerate(np.linspace(0, 1, 9)):     # criniera corta e dritta
            p = Vector((0, -.32 - .26 * u, 1.13 + .26 * u)); bm = ellissoide(tuple(p), (.018, .035, .05), bm=bm, seg=(8, 6))
        solido("criniera", bm, "collo", mat("criniera", (0.03, 0.025, 0.022), 0.95))
    def colore(v):
        x, y, z = v
        c = np.array([0.075, 0.062, 0.052])    # mantello morello (asino di Martina Franca)
        bianco = max(liscio(-.74, -.8, y) * liscio(1.32, 1.25, z), liscio(.74, .66, z) * liscio(.5, .58, z) * liscio(-.2, -.1, y) * liscio(.3, .2, y) * liscio(.12, .08, abs(x)) * 0.8,
                     math.exp(-((y + .67) ** 2 + (z - 1.38) ** 2) / .0012) * 0.8)
        scuro = max((abs(x) < .035) * liscio(1.1, 1.14, z) * liscio(-.3, -.2, y) * 0.6, liscio(.35, .1, z) * 0.45, liscio(.06, .03, z),
                    liscio(-.83, -.87, y) * 0.85)
        c = c * (1 - .45 * scuro)
        return tuple(c * (1 - bianco) + np.array([0.62, 0.6, 0.56]) * bianco)
    def bruca(t):
        mast = 3 * math.sin(t * 2 * math.pi * 6)
        P = {"collo": [(X, 62)], "testa": [(X, 25 + mast)], "coda1": [(Z, 14 * S2(t))], "coda2": [(Z, 10 * S2(t - .1))],
             "orecchio_L": [(X, -70), (Y, 12 * impulso(t, .3, .05))], "orecchio_R": [(X, -70), (Y, -10 * impulso(t, .7, .05))], "schiena": [(X, -3)]}
        return P
    def ferma(t):
        return {"collo": [(Z, 8 * S2(t)), (X, 4 * S2(2 * t))], "coda1": [(Z, 25 * impulso(t, .4, .06) * math.sin(t * 60))], "coda2": [(Z, 20 * impulso(t, .42, .06) * math.sin(t * 60))],
                "orecchio_L": [(Y, 20 * impulso(t, .2, .04))], "orecchio_R": [(Y, -25 * impulso(t, .65, .04)), (X, 10 * impulso(t, .66, .05))],
                "schiena": [("scala", (1, 1, 1 + .015 * S2(2 * t)))]}
    specie_quadrupede(Q, colore, extra, [("cammina", 30, cammina_quadrupede(18, 30)), ("bruca", 96, bruca), ("ferma", 120, ferma)])

# ------------------------------------------------------------------ via
if SPECIE in ("gallina", "gallo", "pulcino"):
    pul = SPECIE == "pulcino"; k = 1.2 if SPECIE == "gallo" else (0.33 if pul else 1.0)
    uccello(SPECIE == "gallo", pul)
    ossa_uccello(k, pul)
    if SPECIE == "gallo":
        def colore(v):
            x, y, z = v; z /= k; y /= k
            collo = liscio(.35, .41, z) * liscio(-.02, -.09, y); schiena = liscio(.27, .31, z) * liscio(-.05, .05, y)
            coda = liscio(.12, .17, y)
            c = np.array([0.08, 0.1, 0.08])
            c = c * (1 - schiena) + np.array([0.55, 0.16, 0.06]) * schiena
            c = c * (1 - collo) + np.array([0.85, 0.52, 0.16]) * collo
            return tuple(c * (1 - coda) + np.array([0.04, 0.09, 0.07]) * coda)
    elif pul:
        def colore(v): return (1.0, 0.86, 0.38)
    else:
        def colore(v):
            x, y, z = v
            return tuple(np.array([1, 1, 1]) * (1 - .18 * liscio(.12, .2, y) - .12 * (abs(x) > .1) * liscio(.24, .3, z)))
    arm, corpo = finisci(colore)
    clip_uccello(arm, pul)
elif SPECIE == "gatto": gatto()
elif SPECIE == "cane": cane()
elif SPECIE == "asino": asino()
arm = bpy.data.objects[SPECIE]; corpo = bpy.data.objects[SPECIE + "_corpo"]

esporta_glb(os.path.join(dest, SPECIE + ".glb"), [arm, bpy.data.objects[SPECIE + "_corpo"]], export_animations=True, export_skins=True,
            export_animation_mode="ACTIONS", export_vertex_color="ACTIVE", export_force_sampling=True, export_frame_step=2,
            export_optimize_animation_size=True, export_def_bones=False, export_anim_single_armature=True, export_reset_pose_bones=True)
me = bpy.data.objects[SPECIE + "_corpo"].data
print(SPECIE, "triangoli", sum(len(p.vertices) - 2 for p in me.polygons), "ossa", len(arm.data.bones), "azioni", [a.name for a in bpy.data.actions])

if ANTE:
    sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.device = "CPU"; sc.view_settings.view_transform = "AgX"
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.7, 0.85, 1)
    sl = bpy.data.lights.new("sole", "SUN"); sl.energy = 3.5; so = bpy.data.objects.new("sole", sl); sc.collection.objects.link(so); so.rotation_euler = (0.7, 0.2, 0.6)
    bpy.ops.mesh.primitive_plane_add(size=6); bpy.context.object.data.materials.append(mat("suolo", (0.5, 0.42, 0.32), 0.9))
    dims = corpo.dimensions; L = max(dims) * 1.15
    cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co; cam.lens = 50
    co.location = (L * 1.5, -L * 1.6, L * 0.9); tgt = Vector((0, 0, dims.z * 0.4)); co.rotation_euler = (tgt - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x = 360; sc.render.resolution_y = 300
    arm.animation_data_create(); files = []
    for a in [x for x in bpy.data.actions if x.name.startswith(SPECIE + "_")]:
        arm.animation_data.action = a
        if a.slots: arm.animation_data.action_slot = a.slots[0]
        sc.frame_set(int(a.frame_range[1] * 0.3) + 1)
        f = ANTE.replace(".png", f"-{a.name}.png"); sc.render.filepath = f; bpy.ops.render.render(write_still=True); files.append(f)
    from PIL import Image
    ims = [Image.open(f) for f in files]; tot = Image.new("RGB", (360 * len(ims), 300))
    for i, im in enumerate(ims): tot.paste(im, (360 * i, 0))
    tot.save(ANTE)
