"""10 · La mappa delle altezze su cui cammina la nonna (assets/models/masseria-altezze.json): un raggio dall'alto ogni
50 cm sul plastico, contro il terreno nuovo e le cose su cui si cammina (la base del pozzo). Muri e case non ci sono:
la nonna non ci sale, e vicino a un muro i piedi resterebbero sollevati. Valori in centimetri; null = mare.

  run.sh altezze.py -- <cartella dei modelli del gioco> terreno.glb [pozzo.glb ...]
"""
import bpy, os, sys, json
import numpy as np
from mathutils.bvhtree import BVHTree
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
a = argomenti(); dest = a[0]
pulisci()
for f in a[1:]: importa(os.path.join(dest, f))
# alberi di ricerca in coordinate del mondo: prima applico le trasformazioni di ogni oggetto
for o in bpy.data.objects:
    if o.type == "MESH":
        bpy.context.view_layer.objects.active = o; o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
dg = bpy.context.evaluated_depsgraph_get()
alberi = [BVHTree.FromObject(o, dg) for o in bpy.data.objects if o.type == "MESH"]
X0, X1, Z0, Z1 = PLASTICO; P = 0.5
nx = int(round((X1 - X0) / P)) + 1; nz = int(round((Z1 - Z0) / P)) + 1
h = []
for k in range(nz):
    for i in range(nx):
        x, z = X0 + i * P, Z0 + k * P; best = None
        for t in alberi:
            r = t.ray_cast(Vector((x, -z, 60)), Vector((0, 0, -1)), 200)
            if r[0] is not None and (best is None or r[0].z > best): best = r[0].z
        h.append(None if best is None or best < MARE_Y + 0.5 else int(round(best * 100)))
json.dump(dict(x0=X0, z0=Z0, passo=P, nx=nx, nz=nz, h=h), open(os.path.join(dest, "masseria-altezze.json"), "w"), separators=(",", ":"))
print("altezze", nx, "x", nz, "mare", sum(v is None for v in h))
