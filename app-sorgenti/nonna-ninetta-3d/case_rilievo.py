"""9a · Rilievo delle case Meshy, per prendere le misure con cui case.py le rimodella. Non serve per rifare il gioco.

  run.sh case_rilievo.py <cartella di lavoro>

Legge LAV/masseria-edifici-pulita.blend (uscita di muri_traccia.py) e scrive in LAV:
- rilievo.npz: l'altezza del modello vista dall'alto ogni 10 cm (raggi verso il basso) e quanto è piana la superficie
  colpita (componente verticale della normale). Da qui vengono i contorni delle ali, dei terrazzi e delle torri.
- rilievo-<lato>.png e rilievo.json: sette prospetti ortogonali con la sola tessitura Meshy (niente luci), 40 px per
  metro, per leggere dove stanno porte, finestre, cornici e comignoli. rilievo.json dice centro, direzione e misure di
  ogni vista, per riportare i pixel in metri.
Le misure lette così sono scritte a mano in case.py: se cambia il modello Meshy si rifà il rilievo e si correggono lì.
"""
import bpy, os, sys, json
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *

lav = argomenti()[0]
bpy.ops.wm.open_mainfile(filepath=os.path.join(lav, "masseria-edifici-pulita.blend"))
ob = [o for o in bpy.data.objects if o.type == "MESH"][0]

# ------------------------------------------------------------------ altezze dall'alto (coordinate Blender: y = -z del gioco)
bvh = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())
P = 0.1; xs = np.arange(-30, 36, P); ys = np.arange(-26, 48, P)
H = np.full((len(ys), len(xs)), np.nan, np.float32); NZ = np.zeros_like(H)
for j, y in enumerate(ys):
    for i, x in enumerate(xs):
        loc, nor, _, _ = bvh.ray_cast(Vector((x, y, 30)), Vector((0, 0, -1)), 60)
        if loc is not None: H[j, i] = loc.z; NZ[j, i] = nor.z
np.savez_compressed(os.path.join(lav, "rilievo.npz"), H=H, NZ=NZ, x0=xs[0], y0=ys[0], P=P)
print("altezze", np.nanmin(H), np.nanmax(H))

# ------------------------------------------------------------------ prospetti con la tessitura come colore piatto
sc = bpy.context.scene
nt = ob.data.materials[0].node_tree; img = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
em = nt.nodes.new("ShaderNodeEmission"); nt.links.new(img.outputs[0], em.inputs[0])
nt.links.new(em.outputs[0], nt.nodes.get("Material Output").inputs[0])
sc.render.engine = "CYCLES"; sc.cycles.samples = 4; sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("fondo"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.1, 0.1, 0.15, 1)
cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; co = bpy.data.objects.new("c", cam)
sc.collection.objects.link(co); sc.camera = co; cam.clip_start = 0.1; cam.clip_end = 200
gioco = lambda x, y, z: Vector((x, -z, y))        # (x, y, z) del gioco → Blender
PX = 40
# nome: centro (gioco), direzione di vista (gioco), larghezza e altezza in metri
VISTE = {"cortile-nord": ((11, 5.5, -12), (0, 0, -1), 24, 12), "cortile-ovest": ((12, 5, -18), (-1, 0, 0), 32, 11),
         "cortile-est": ((10, 5, -18), (1, 0, 0), 32, 11), "fuori-nord": ((10.5, 6, -60), (0, 0, 1), 46, 14),
         "fuori-ovest": ((-30, 5, -24), (1, 0, 0), 32, 11), "fuori-est": ((50, 5.5, -20), (-1, 0, 0), 38, 12),
         "fuori-sud": ((10.5, 5, 15), (0, 0, -1), 46, 12)}
info = {}
for nome, (c, d, W, Hm) in VISTE.items():
    co.location = gioco(*c); co.rotation_euler = gioco(*d).to_track_quat("-Z", "Y").to_euler()
    cam.ortho_scale = max(W, Hm); cam.sensor_fit = "HORIZONTAL" if W >= Hm else "VERTICAL"
    sc.render.resolution_x = int(W * PX); sc.render.resolution_y = int(Hm * PX)
    sc.render.filepath = os.path.join(lav, f"rilievo-{nome}.png"); bpy.ops.render.render(write_still=True)
    info[nome] = dict(centro=c, direzione=d, larghezza=W, altezza=Hm, px_per_metro=PX)
json.dump(info, open(os.path.join(lav, "rilievo.json"), "w"), indent=1)
