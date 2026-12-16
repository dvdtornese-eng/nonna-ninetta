"""11c-a · Pulcino Meshy: da milioni di triangoli a una maglia leggera con la tessitura cotta (16/12/2026).

    python animali_meshy_cuoci.py -- <cartella MODELILI 3D NINETTA> LAV [specie ...]      (bpy, Blender 5.3)

Il modello Meshy è statico e pesantissimo (4,2 milioni di triangoli e 158 MB): fuori da ogni tetto del gioco. Come per i ricordi della sala (arredi_cuoci.py, 17d) li cuocio da alto a basso:
  1. il file Meshy è l'«alto»; una sua copia saldata scende al budget col Decimate (la maglia è chiusa, niente crepe);
  2. UV nuove (Smart UV Project) e Cycles cuoce il colore dall'alto al basso (metallo ed emissione si spengono prima:
     senza mappa dell'ambiente il metallo è solo buio);
  3. la bestia si gira col muso verso +Z (il gioco), si porta alla misura vera e si posa con le zampe su y = 0.
Il risultato va in LAV/<specie>-cotto.glb; lo prende animali_meshy.mjs (11c-b), che gli dà ossa e clip.
Le due immagini intere restano dov'erano (sul Mac di Davide): il passo non le tocca.
"""
import bpy, bmesh, math, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import argomenti, pulisci, importa, esporta_glb
from mathutils import Vector

# specie: (file Meshy, triangoli, tessitura px, altezza vera in m, giro attorno all'asse su (gradi) perché il muso vada a +Z)
# Il cocker (3,5 milioni di triangoli, steso, muso a +X) provato il 16/12 a 6 e 12 mila triangoli: il Decimate si ferma a 19 mila
# (peli e orecchie non saldati), con la rifusione in voxel il muso e le orecchie si deformano e la cottura lascia buchi neri.
# Non usabile senza una ritopologia a mano: il cane resta lo Shiba (D-91).
SPECIE = {
    "pulcino": ("Meshy_AI_Golden_Chick_20261206_texture.glb", 2500, 512, 0.13, 0),
}
GABBIA, RAGGIO = 0.01, 0.04


def una_maglia(oggetti):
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


def senza_metallo(ob):
    for m in ob.data.materials:
        if not m or not m.use_nodes: continue
        for n in m.node_tree.nodes:
            if n.type != "BSDF_PRINCIPLED": continue
            for nome in ("Metallic", "Emission Strength"):
                if nome in n.inputs:
                    for l in list(n.inputs[nome].links): m.node_tree.links.remove(l)
                    n.inputs[nome].default_value = 0.0


def basso_da(alto, budget):
    basso = alto.copy(); basso.data = alto.data.copy(); basso.name = alto.name + "_basso"
    bpy.context.scene.collection.objects.link(basso)
    misura = max(alto.dimensions)
    bm = bmesh.new(); bm.from_mesh(basso.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=misura * 1e-5)
    bm.to_mesh(basso.data); bm.free()
    bpy.ops.object.select_all(action="DESELECT"); basso.select_set(True); bpy.context.view_layer.objects.active = basso
    # il Decimate si ferma prima del budget dove la maglia ha vertici non saldati (il cocker): più passate, ognuna sul resto
    for _ in range(6):
        t = triangoli(basso)
        if t <= budget * 1.03: break
        md = basso.modifiers.new("riduci", "DECIMATE"); md.ratio = max(budget / t, 0.02); md.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=md.name)
    me = basso.data
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name="UVMap")
    me.materials.clear()
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(60))
    return basso


def cuoci(alto, basso, nome, px):
    mat = bpy.data.materials.new(nome); mat.use_nodes = True
    nt = mat.node_tree; bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    img = bpy.data.images.new(nome + "_colore", px, px, alpha=False)
    col = nt.nodes.new("ShaderNodeTexImage"); col.image = img
    basso.data.materials.append(mat)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 4
    b = sc.render.bake
    misura = max(alto.dimensions)
    b.use_selected_to_active = True; b.cage_extrusion = misura * GABBIA; b.max_ray_distance = misura * RAGGIO
    b.margin_type = "EXTEND"; b.margin = max(8, px // 64)
    bpy.ops.object.select_all(action="DESELECT"); alto.select_set(True); basso.select_set(True)
    bpy.context.view_layer.objects.active = basso
    for n in nt.nodes: n.select = False
    nt.nodes.active = col; col.select = True
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"})
    nt.links.new(col.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Metallic"].default_value = 0.0


def posa(basso, altezza, gradi):
    """muso a +Z del gioco (in Blender -Y), alta «altezza», centrata in x e y, con i piedi su z = 0"""
    bpy.ops.object.select_all(action="DESELECT"); basso.select_set(True); bpy.context.view_layer.objects.active = basso
    basso.rotation_euler = (0, 0, math.radians(gradi))
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    k = altezza / basso.dimensions.z
    basso.scale = (k, k, k)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    v = [basso.matrix_world @ Vector(c) for c in basso.bound_box]
    basso.location = (-(min(p.x for p in v) + max(p.x for p in v)) / 2, -(min(p.y for p in v) + max(p.y for p in v)) / 2, -min(p.z for p in v))
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return k


def main():
    a = argomenti()
    if len(a) < 2: sys.exit("uso: animali_meshy_cuoci.py -- cartella-meshy LAV [specie ...]")
    orig, lav, quali = a[0], a[1], a[2:] or list(SPECIE)
    os.makedirs(lav, exist_ok=True)
    for nome in quali:
        file, budget, px, altezza, gradi = SPECIE[nome]
        t0 = time.time()
        pulisci()
        alto = una_maglia(importa(os.path.join(orig, file)))
        senza_metallo(alto)
        prima = triangoli(alto)
        basso = basso_da(alto, budget)
        cuoci(alto, basso, nome, px)
        bpy.data.objects.remove(alto, do_unlink=True)
        basso.name = nome
        k = posa(basso, altezza, gradi)
        esporta_glb(os.path.join(lav, nome + "-cotto.glb"), [basso], export_image_quality=90)
        d = basso.dimensions
        print(f"{nome:8s} {prima:8d} -> {triangoli(basso):5d} triangoli, scala {k:.4f}, misure x{d.x:.3f} y{d.y:.3f} z{d.z:.3f} (Blender), "
              f"colore {px}  ({time.time() - t0:.0f} s)", flush=True)


main()
