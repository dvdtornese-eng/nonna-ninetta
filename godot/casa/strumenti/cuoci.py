"""Metà Blender di cuoci.mjs: riduce le maglie degli interni.
Le scansioni (*_rifatto, migliaia di isole UV) non si sanno ridurre senza sfaldarle: si saldano, si riducono,
si aprono UV nuove e il colore si ricuoce dall'originale. Gli altri arredi hanno UV buone: solo riduzione.
Uso: python cuoci.py lavoro.json  (bpy come libreria)."""
import json, struct, sys
import bpy, bmesh

lavoro = json.load(open(sys.argv[-1]))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=lavoro["glb"])
scena = bpy.context.scene
scena.render.engine = "CYCLES"
scena.cycles.device = "CPU"
scena.cycles.samples = 1


def scegli(*oggetti, attivo):
    bpy.ops.object.select_all(action="DESELECT")
    for o in oggetti:
        o.select_set(True)
    bpy.context.view_layer.objects.active = attivo


def triangoli(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


def riduci(o, meta):
    n = triangoli(o)
    if n <= meta:
        return
    m = o.modifiers.new("r", "DECIMATE")
    m.ratio = meta / n
    m.use_collapse_triangulate = True
    scegli(o, attivo=o)
    bpy.ops.object.modifier_apply(modifier=m.name)


def salda(o, dist):
    b = bmesh.new()
    b.from_mesh(o.data)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=dist)
    b.to_mesh(o.data)
    b.free()
    if o.data.has_custom_normals:
        scegli(o, attivo=o)
        bpy.ops.mesh.customdata_custom_splitnormals_clear()


def emissivo(nome, immagine):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    n = m.node_tree.nodes
    n.clear()
    t = n.new("ShaderNodeTexImage")
    t.image = immagine
    e = n.new("ShaderNodeEmission")
    u = n.new("ShaderNodeOutputMaterial")
    m.node_tree.links.new(t.outputs["Color"], e.inputs["Color"])
    m.node_tree.links.new(e.outputs["Emission"], u.inputs["Surface"])
    n.active = t
    return m


def scrivi(o, f, materiali):
    """triangoli per materiale: posizioni, normali e UV nel sistema del glTF (Y in alto)"""
    me = o.data
    me.calc_loop_triangles()
    normali = me.corner_normals
    uv = me.uv_layers.active.data
    parti = {}
    for t in me.loop_triangles:
        v, ind, mappa = parti.setdefault(materiali[t.material_index], ([], [], {}))
        for l in t.loops:
            p = me.vertices[me.loops[l].vertex_index].co
            nn = normali[l].vector
            q = uv[l].uv
            chiave = (round(p.x, 5), round(p.z, 5), round(-p.y, 5), round(nn.x, 2), round(nn.z, 2), round(-nn.y, 2),
                      round(q.x, 5), round(1.0 - q.y, 5))
            i = mappa.get(chiave)
            if i is None:
                i = mappa[chiave] = len(mappa)
                v.append(chiave)
            ind.append(i)
    for nome, (v, ind, _) in parti.items():
        f.append({"nodo": o.name, "materiale": nome, "v": [x for k in v for x in k], "i": ind})


fatti = []
for o in [o for o in scena.objects if o.type == "MESH"]:
    spec = lavoro["oggetti"].get(o.name)
    if not spec:
        continue
    nomi = [m.name for m in o.data.materials]
    prima = triangoli(o)
    if "cella" not in spec:
        if spec.get("salda"):
            # saldati i vertici doppi (le UV restano per angolo), la riduzione non apre crepe lungo le cuciture
            salda(o, max(o.dimensions) * 0.0002 / max(o.matrix_world.to_scale()))
        riduci(o, spec["meta"])
        scrivi(o, fatti, nomi)
    else:
        basso = o.copy()
        basso.data = o.data.copy()
        scena.collection.objects.link(basso)
        lato = max(o.dimensions)
        salda(basso, lato * 0.0025 / max(o.matrix_world.to_scale()))
        riduci(basso, spec["meta"])
        if spec.get("voxel", True) and triangoli(basso) > spec["meta"] * 1.2:
            # la maglia è a brandelli e non scende: si rifà la pelle a voxel, poi si riduce pulita
            v = basso.modifiers.new("v", "REMESH")
            v.mode = "VOXEL"
            v.voxel_size = lato / 110.0 / max(o.matrix_world.to_scale())
            scegli(basso, attivo=basso)
            bpy.ops.object.modifier_apply(modifier=v.name)
            riduci(basso, spec["meta"])
        for p in basso.data.polygons:
            p.use_smooth = True
        basso.data.set_sharp_from_angle(angle=0.9)
        while basso.data.uv_layers:
            basso.data.uv_layers.remove(basso.data.uv_layers[0])
        basso.data.uv_layers.new(name="UVMap")
        scegli(basso, attivo=basso)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.012)
        bpy.ops.object.mode_set(mode="OBJECT")
        sorgente = bpy.data.images.load(spec["colore"])
        o.data.materials.clear()
        o.data.materials.append(emissivo("alto", sorgente))
        cotta = bpy.data.images.new(o.name, spec["cella"], spec["cella"], alpha=True)
        cotta.generated_color = (0, 0, 0, 0)
        basso.data.materials.clear()
        basso.data.materials.append(emissivo("basso", cotta))
        scegli(o, basso, attivo=basso)
        bpy.ops.object.bake(type="EMIT", use_selected_to_active=True, cage_extrusion=lato * 0.02,
                            max_ray_distance=lato * 0.06, margin=8, margin_type="EXTEND")
        cotta.filepath_raw = spec["uscita"]
        cotta.file_format = "PNG"
        cotta.save()
        basso_nome = o.name
        o.name = "alto_" + basso_nome
        basso.name = basso_nome
        scrivi(basso, fatti, ["interni_cotto"])
        o.hide_render = True
        basso.hide_render = True
    print("RIDOTTO", spec.get("nome", ""), o.name, prima, "->", sum(len(x["i"]) // 3 for x in fatti if x["nodo"] == o.name.replace("alto_", "")))
json.dump(fatti, open(lavoro["uscita"], "w"))
