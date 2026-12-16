"""9 · Esporta le case della masseria (masseria-edifici-pulita.blend, fatto da muri_traccia.py) per il gioco:
masseria-edifici.glb con la tessitura Meshy a 4096 px, masseria-edifici-leggera.glb a 2048 px per la qualità leggera.
Le coordinate sono già quelle del gioco, in metri: il gioco non scala e non sposta niente.

  run.sh edifici_esporta.py -- <masseria-edifici-pulita.blend> <cartella dei modelli del gioco>
"""
import bpy, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
f, dest = argomenti()[:2]
bpy.ops.wm.open_mainfile(filepath=f)
ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
ob.name = "masseria"
img = [n.image for n in ob.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE"][0]
esporta_glb(os.path.join(dest, "masseria-edifici.glb"), [ob], export_image_quality=80)
img.scale(2048, 2048)
esporta_glb(os.path.join(dest, "masseria-edifici-leggera.glb"), [ob], export_image_quality=80)
