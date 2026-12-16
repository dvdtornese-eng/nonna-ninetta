"""Fotografia di controllo di un .blend o .glb con Cycles (CPU): vista dall'alto e una o più viste in prospettiva.
  run.sh anteprima.py -- <file> <uscita.png> [larghezza] [vista: alto | x,y,z:tx,ty,tz (coordinate del gioco)] ...
"""
import bpy, os, sys, math
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
a = argomenti(); f, out = a[0], a[1]; W = int(a[2]) if len(a) > 2 else 800; viste = a[3:] or ["alto"]
if f.endswith(".blend"): bpy.ops.wm.open_mainfile(filepath=f)
else:
    pulisci(); importa(f)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.device = "CPU"; sc.cycles.use_denoising = True
sc.view_settings.view_transform = "AgX"
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (0.55, 0.7, 0.95, 1); bg.inputs[1].default_value = 0.8
if not any(o.type == "LIGHT" for o in sc.objects):
    sl = bpy.data.lights.new("sole", "SUN"); sl.energy = 4; sl.angle = 0.05
    so = bpy.data.objects.new("sole", sl); sc.collection.objects.link(so); so.rotation_euler = (math.radians(40), 0, math.radians(30))
cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
def gioco(x, y, z): return Vector((x, -z, y))
for i, v in enumerate(viste):
    if v == "alto":
        cam.type = "ORTHO"; cam.ortho_scale = 100; co.location = (4, 2.5, 60); co.rotation_euler = (0, 0, 0)
        sc.render.resolution_x = int(W * 0.75); sc.render.resolution_y = W
    else:
        p, t = v.split(":"); p = gioco(*map(float, p.split(","))); t = gioco(*map(float, t.split(",")))
        cam.type = "PERSP"; cam.lens = 28; co.location = p
        co.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
        sc.render.resolution_x = W; sc.render.resolution_y = int(W * 0.62)
    sc.render.filepath = out.replace(".png", f"-{i}.png") if len(viste) > 1 else out
    bpy.ops.render.render(write_still=True)
