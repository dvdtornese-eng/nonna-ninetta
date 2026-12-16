"""17a · Gli arredi degli interni, separati una volta sola dal vecchio interni.glb (quello del 6/12, fatto sul Mac).

  run.sh interni_arredi.py <interni.glb vecchio> sorgenti/interni-arredi.glb

Il vecchio interni.glb aveva stanze fatte di scatole (muri, volte, focolare, forno) e dentro i mobili CC0 di Poly Haven
e gli accessori Meshy di Davide, già alleggeriti e messi al loro posto. Qui tengo solo mobili e accessori, con nomi,
materiali e posizioni di allora: la cucina della nonna (tavolo, pentola, brocca, piatto) resta dove le scene delle
animazioni se l'aspettano. Stanze, focolare, forno, travi, ciocchi e brace li rifà interni.py.
"""
import bpy, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *

vecchio, uscita = argomenti()[:2]
pulisci()
nuovi = importa(vecchio)
VIA = ("cucina_", "sala_", "cantina_", "focolare_", "forno_", "trave", "ciocco", "brace", "porta_luce", "finestra_cielo")
via = [o for o in nuovi if o.parent is None and o.name.startswith(VIA)]
for r in via:
    for o in [r] + list(r.children_recursive): bpy.data.objects.remove(o, do_unlink=True)
resto = [o for o in bpy.data.objects]
print("arredi:", sorted(o.name for o in resto if o.parent is None))
esporta_glb(uscita, resto, export_image_quality=88)
