"""La ciotola di maiolica con i pomodori sul tavolo di cucina (al posto di quella che non si capiva).
Colori nei vertici (lineari). Uso, da godot/: python casa/strumenti/oggetti.py -> modelli/interni-oggetti.glb"""
import math, random
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(5)
C = Vector((0.40, -0.04, 0.822))     # Blender: y = -z di Godot; il piano del tavolo è a 0,82
verts, facce, colori, quale = [], [], [], []


def aggiungi(v, f, c, m):
    k = len(verts)
    verts.extend(v)
    colori.extend([c(p) if callable(c) else c for p in v])
    facce.extend([tuple(i + k for i in x) for x in f])
    quale.extend([m] * len(f))


def tornio(profilo, colori_fasce, n=40):
    """profilo [(r, z)]: una fascia per tratto, ognuna col suo colore (bordi netti)"""
    for (r0, z0), (r1, z1), c in zip(profilo, profilo[1:], colori_fasce):
        v = [C + Vector((math.cos(a) * r, math.sin(a) * r, z)) for r, z in ((r0, z0), (r1, z1)) for a in (2 * math.pi * i / n for i in range(n))]
        col = c if not isinstance(c, list) else None
        k = len(verts)
        aggiungi(v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], col or c[0], 0)
        if col is None:     # fascia a onde: due colori alternati a spicchi
            for i in range(n):
                if (i // 2) % 2:
                    colori[k + i] = colori[k + n + i] = c[1]


BIANCO, BLU, GIALLO = (0.72, 0.68, 0.56), (0.02, 0.07, 0.24), (0.72, 0.5, 0.08)
tornio([(0.0, 0.001), (0.07, 0.001), (0.072, 0.014), (0.115, 0.035), (0.145, 0.082), (0.157, 0.09), (0.146, 0.097), (0.136, 0.085), (0.105, 0.04), (0.0, 0.026)],
       [BIANCO, BLU, BIANCO, [BIANCO, BLU], BLU, BLU, GIALLO, BIANCO, BIANCO])


def pomodoro(dove, r, c):
    n, m = 18, 10
    v = []
    for j in range(m + 1):
        t = -math.pi / 2 + math.pi * j / m
        for i in range(n):
            a = 2 * math.pi * i / n
            k = 1.0 + 0.045 * math.cos(a * 6) * math.cos(t) ** 2
            v.append(dove + Vector((math.cos(a) * math.cos(t) * r * k, math.sin(a) * math.cos(t) * r * k, math.sin(t) * r * 0.82)))
    aggiungi(v, [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(m) for i in range(n)], c, 1)
    cima = dove + Vector((0, 0, r * 0.82))
    for i in range(5):
        a = 2 * math.pi * i / 5 + random.random()
        d, l = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        aggiungi([cima + l * 0.006, cima + d * r * 0.62 + Vector((0, 0, -r * 0.06)), cima - l * 0.006, cima + Vector((0, 0, 0.006))],
                 [(0, 1, 3), (1, 2, 3)], (0.09, 0.26, 0.03), 1)


for i in range(6):
    a = 2 * math.pi * i / 6 + 0.3
    pomodoro(C + Vector((math.cos(a) * 0.078, math.sin(a) * 0.078, 0.074)), random.uniform(0.038, 0.044),
             (random.uniform(0.62, 0.78), random.uniform(0.02, 0.06), 0.008))
pomodoro(C + Vector((0.0, 0.01, 0.116)), 0.045, (0.8, 0.04, 0.008))

me = bpy.data.meshes.new("ciotola")
me.from_pydata(verts, [], facce)
for nome, ruvido in (("oggetti_smalto", 0.2), ("oggetti_frutta", 0.4)):
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    a = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    a.layer_name = "Col"
    b = mat.node_tree.nodes["Principled BSDF"]
    mat.node_tree.links.new(a.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = ruvido
    me.materials.append(mat)
col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
for i, c in enumerate(colori):
    col.data[i].color = (*c, 1.0)
for p, m in zip(me.polygons, quale):
    p.material_index = m
    p.use_smooth = True
o = bpy.data.objects.new("ciotola", me)
bpy.context.collection.objects.link(o)
me.calc_loop_triangles()
print("CIOTOLA", len(me.loop_triangles))
bpy.ops.export_scene.gltf(filepath="modelli/interni-oggetti.glb", export_format="GLB", export_yup=True,
                          export_materials="EXPORT", export_vertex_color="MATERIAL", export_tangents=False, export_animations=False)
