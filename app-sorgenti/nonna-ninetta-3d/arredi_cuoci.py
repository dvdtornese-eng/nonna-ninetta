"""17d · Quattro ricordi della sala cotti su una maglia nuova (blocco 1 del rifacimento, 12/12/2026).

    python arredi_cuoci.py -- <cartella «MODELLI 3D NINETTA LOW POLY»> LAV [radice ...]      (bpy, Blender 5.3)

Gli accessori Meshy degli interni li rifà arredi_meshy.mjs (17c), che riduce tenendo le UV di Meshy. Quattro ricordi
della mensola (costa sarda, mappa dell'Illinois, basco, cittadella) restano però a 6-12 mila triangoli per oggetti di
22 cm: le loro UV sono spezzettate in migliaia di isole e meshoptimizer non chiude i tagli; con l'opzione «Permissive»
li chiude ma la tessitura si stira (mappa e basco irriconoscibili). Per loro faccio come nei giochi, cuocio da alto a
basso:
  1. il file alleggerito del Mac è l'«alto» (texture 1024-2048 px, normali 1024);
  2. una sua copia saldata (i vertici nello stesso punto diventano uno) scende al budget col Decimate, che non apre
     crepe perché la maglia è chiusa;
  3. UV nuove (Smart UV Project) e Cycles cuoce colore, normali e ruvidità dall'alto al basso.
Provata il 12/12 anche sugli altri: va bene sui plastici compatti, non sulle parti sottili. La botte con gli agrumi
perdeva la spina e il secchio diventava schegge, la piazza di Vizinada perdeva il campanile: quelli restano a 17c.
Il risultato va in LAV/arredi/<radice>.glb, accanto a quelli di 17c; arredi_rifai.mjs li mette tutti al loro posto.
"""
import bpy, bmesh, math, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import argomenti, pulisci, importa, esporta_glb

# radice dentro interni-arredi.glb: (file alleggerito del Mac, triangoli, colore px, normali px)
ARREDI = {
    "ricordo_cittadella-deserto": ("cittadella-deserto.glb",    2500,  512,  256),
    "ricordo_costa-sarda":        ("costa-sarda.glb",           2500,  512,  256),
    "ricordo_mappa-illinois":     ("mappa-illinois.glb",        2000,  512,  256),
    "ricordo_basco-frutti-bosco": ("basco-frutti-bosco.glb",    2000,  512,  256),
}
RUVIDITA = 256
# la gabbia della cottura: i raggi partono a 1% della misura fuori dal basso e cercano l'alto fino a 4%
GABBIA, RAGGIO = 0.01, 0.04


def una_maglia(oggetti):
    """tutte le maglie importate in un oggetto solo, con le trasformazioni applicate"""
    maglie = [o for o in oggetti if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in maglie: o.select_set(True)
    bpy.context.view_layer.objects.active = maglie[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(maglie) > 1: bpy.ops.object.join()
    for o in oggetti:
        if o.name in bpy.data.objects and o.type != "MESH": bpy.data.objects.remove(o, do_unlink=True)
    return bpy.context.view_layer.objects.active


def triangoli(ob):
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)


def basso_da(alto, budget):
    """copia saldata e ridotta al budget, con UV nuove"""
    basso = alto.copy(); basso.data = alto.data.copy(); basso.name = alto.name + "_basso"
    bpy.context.scene.collection.objects.link(basso)
    misura = max(alto.dimensions)
    bm = bmesh.new(); bm.from_mesh(basso.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=misura * 1e-5)
    bm.to_mesh(basso.data); bm.free()
    t = triangoli(basso)
    if t > budget:
        md = basso.modifiers.new("riduci", "DECIMATE"); md.ratio = budget / t; md.use_collapse_triangulate = True
        bpy.ops.object.select_all(action="DESELECT"); basso.select_set(True); bpy.context.view_layer.objects.active = basso
        bpy.ops.object.modifier_apply(modifier=md.name)
    me = basso.data
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name="UVMap")
    me.materials.clear()
    bpy.ops.object.select_all(action="DESELECT"); basso.select_set(True); bpy.context.view_layer.objects.active = basso
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
    return basso


def cuoci(alto, basso, nome, colore, normali):
    mat = bpy.data.materials.new(nome); mat.use_nodes = True
    nt = mat.node_tree; bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    def immagine(chi, px, srgb):
        img = bpy.data.images.new(nome + "_" + chi, px, px, alpha=False, float_buffer=False)
        if not srgb: img.colorspace_settings.name = "Non-Color"
        n = nt.nodes.new("ShaderNodeTexImage"); n.image = img; return n
    col, ruv, nor = immagine("colore", colore, True), immagine("ruvidita", RUVIDITA, False), immagine("normali", normali, False)
    basso.data.materials.append(mat)

    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 4
    b = sc.render.bake
    misura = max(alto.dimensions)
    b.use_selected_to_active = True; b.cage_extrusion = misura * GABBIA; b.max_ray_distance = misura * RAGGIO
    b.margin_type = "EXTEND"
    bpy.ops.object.select_all(action="DESELECT"); alto.select_set(True); basso.select_set(True)
    bpy.context.view_layer.objects.active = basso
    def passo(nodo, tipo, px, **kw):
        for n in nt.nodes: n.select = False
        nt.nodes.active = nodo; nodo.select = True
        b.margin = max(4, px // 128)
        bpy.ops.object.bake(type=tipo, **kw)
    passo(col, "DIFFUSE", colore, pass_filter={"COLOR"})
    passo(ruv, "ROUGHNESS", RUVIDITA)
    passo(nor, "NORMAL", normali, normal_space="TANGENT")

    L = nt.links
    L.new(col.outputs["Color"], bsdf.inputs["Base Color"])
    L.new(ruv.outputs["Color"], bsdf.inputs["Roughness"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    L.new(nor.outputs["Color"], nm.inputs["Color"]); L.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Metallic"].default_value = 0.0


def main():
    a = argomenti()
    if len(a) < 2: sys.exit("uso: arredi_cuoci.py -- cartella-low-poly LAV [radice ...]")
    lp, lav, quali = a[0], a[1], a[2:] or list(ARREDI)
    os.makedirs(os.path.join(lav, "arredi"), exist_ok=True)
    for radice in quali:
        file, budget, colore, normali = ARREDI[radice]
        t0 = time.time()
        pulisci()
        alto = una_maglia(importa(os.path.join(lp, file)))
        prima = triangoli(alto)
        basso = basso_da(alto, budget)
        cuoci(alto, basso, radice, colore, normali)
        bpy.data.objects.remove(alto, do_unlink=True)
        basso.name = radice
        esporta_glb(os.path.join(lav, "arredi", radice + ".glb"), [basso], export_image_quality=90, export_tangents=True)
        print(f"{radice:28s} {prima:6d} -> {triangoli(basso):6d} triangoli, {len(basso.data.vertices)} vertici, "
              f"colore {colore}, normali {normali}  ({time.time() - t0:.0f} s)", flush=True)


main()
