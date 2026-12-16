"""2 · Colore del suolo visto dall'alto (solo le facce del terreno Meshy), per il terreno nuovo.
  run.sh suolo_colore.py -- <masseria-suolo.blend> <uscita.png> <pixel per metro>
L'immagine copre esattamente il plastico: x -31.75..39.75, z -50.5..45.5 (coordinate del gioco).
"""
import bpy, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
f, out, ppm = argomenti()[:3]; ppm = float(ppm)
bpy.ops.wm.open_mainfile(filepath=f)
X0, X1, Z0, Z1 = -31.75, 39.75, -50.5, 45.5
for o in list(bpy.data.objects):
    if o.name != "suolo": bpy.data.objects.remove(o)
ob = bpy.data.objects["suolo"]
for m in ob.data.materials:
    nt = m.node_tree; img = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
    em = nt.nodes.new("ShaderNodeEmission"); o_ = [n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"][0]
    nt.links.new(img.outputs["Color"], em.inputs["Color"]); nt.links.new(em.outputs[0], o_.inputs[0])
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 4; sc.cycles.use_denoising = False
sc.view_settings.view_transform = "Standard"; sc.render.film_transparent = True
sc.render.image_settings.color_mode = "RGBA"
cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = max(X1 - X0, Z1 - Z0)
co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
co.location = ((X0 + X1) / 2, -(Z0 + Z1) / 2, 40)
sc.render.resolution_x = round((X1 - X0) * ppm); sc.render.resolution_y = round((Z1 - Z0) * ppm)
sc.render.filepath = out; bpy.ops.render.render(write_still=True)
