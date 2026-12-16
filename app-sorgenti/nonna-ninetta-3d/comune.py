"""Funzioni comuni agli script Blender di Nonna Ninetta (Blender 5.3, anche come modulo Python `bpy`).

Coordinate: il gioco (three.js) usa Y in alto; Blender usa Z in alto. Un punto del gioco (X, Y, Z) in Blender è
(X, -Z, Y). L'origine è il pozzo, 1 unità = 1 metro. La masseria Meshy è un plastico: nel gioco va a scala ×50
con lo spostamento (4, 3.9, -2.5) (three.js), cioè in Blender scala 50 e spostamento (4, 2.5, 3.9).
"""
import bpy, sys, json, os
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
MODELLI = os.path.normpath(os.path.join(QUI, "../../apps/nonna-ninetta/assets/models"))

def argomenti():
    """gli argomenti dopo «--»; un secondo «--» (run.sh lo aggiunge già da sé) si salta"""
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return a[1:] if a[:1] == ["--"] else a

def pulisci():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def importa(percorso):
    prima = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=percorso)
    return [o for o in bpy.data.objects if o not in prima]

def leggi_altezze(percorso):
    d = json.load(open(percorso))
    H = np.array([np.nan if v is None else v for v in d["h"]], float).reshape(d["nz"], d["nx"]) / 100.0
    return d, H

def bilineare(G, x0, z0, passo, X, Z):
    """Valore della griglia G (righe = Z, colonne = X) nei punti (X, Z) del gioco."""
    nz, nx = G.shape
    fx = np.clip((X - x0) / passo, 0, nx - 1.001); fz = np.clip((Z - z0) / passo, 0, nz - 1.001)
    i = np.floor(fx).astype(int); k = np.floor(fz).astype(int); tx = fx - i; tz = fz - k
    return (G[k, i] * (1 - tx) + G[k, i + 1] * tx) * (1 - tz) + (G[k + 1, i] * (1 - tx) + G[k + 1, i + 1] * tx) * tz

def esporta_glb(percorso, oggetti=None, **kw):
    bpy.ops.object.select_all(action="DESELECT")
    if oggetti:
        for o in oggetti: o.select_set(True)
    opz = dict(filepath=percorso, export_format="GLB", use_selection=bool(oggetti), export_yup=True,
               export_apply=True, export_image_format="WEBP", export_image_quality=82,
               export_animations=False, export_cameras=False, export_lights=False)
    opz.update(kw)
    bpy.ops.export_scene.gltf(**opz)

def dequantizza_uv(ob):
    """gltfpack quantizza le UV e mette scala e spostamento in un nodo Mapping del materiale (KHR_texture_transform):
    li riporto dentro le UV e tolgo il nodo, così le UV sono quelle vere (0..1)."""
    me = ob.data
    for m in me.materials:
        if not m or not m.use_nodes: continue
        nt = m.node_tree
        for mp in [n for n in nt.nodes if n.type == "MAPPING"]:
            s = mp.inputs["Scale"].default_value; l = mp.inputs["Location"].default_value
            uv = np.zeros(len(me.loops) * 2); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
            uv[:, 0] = uv[:, 0] * s[0] + l[0]; uv[:, 1] = uv[:, 1] * s[1] + l[1]
            me.uv_layers[0].data.foreach_set("uv", uv.ravel())
            src = mp.inputs["Vector"].links[0].from_socket if mp.inputs["Vector"].is_linked else None
            for lk in list(mp.outputs["Vector"].links):
                if src: nt.links.new(src, lk.to_socket)
            nt.nodes.remove(mp)
            return True
    return False

TERRA_Y, MARE_Y = 0.12, -2.85
PLASTICO = (-31.75, 39.75, -50.5, 45.5)

def suolo_quota(S, X, Z):
    """Quota del terreno nuovo (come terreno.py): dentro il plastico il suolo stimato, fuori scende in 10 m alla campagna."""
    G, x0, z0, P = S["G"], float(S["x0"]), float(S["z0"]), float(S["passo"])
    X = np.asarray(X, float); Z = np.asarray(Z, float)
    X0, X1, Z0, Z1 = PLASTICO
    d = np.maximum.reduce([X0 - X, X - X1, Z0 - Z, np.zeros_like(X)])
    k = np.clip(d / 10.0, 0, 1); k = k * k * (3 - 2 * k)
    return bilineare(G, x0, z0, P, X, Z) * (1 - k) + TERRA_Y * k

def materiale_pbr(nome, colore, normali=None, ruvido=0.9, forza=1.0):
    """Materiale con tessitura di colore (e normali) da file: l'esportatore glTF li incorpora nel GLB."""
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]; bsdf.inputs["Roughness"].default_value = ruvido
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(colore); nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    if normali:
        tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = bpy.data.images.load(normali); tn.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = forza
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m
