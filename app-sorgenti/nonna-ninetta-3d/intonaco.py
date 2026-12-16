"""13 · Il dettaglio dell'intonaco a calce, generato da zero (nessuna immagine di terzi), 512 px che si ripetono.

La masseria di Meshy ha una tessitura sola, cotta, che da vicino è sfocata. Nel gioco ci stendo sopra questo dettaglio
in coordinate del mondo (proiezione sui tre assi, niente UV): pennellate della calce, granelli, piccole crepe e
macchie larghe. Si scala attorno a 1, quindi non cambia il colore della masseria, ne aggiunge solo la grana.

  intonaco.webp     R = grana fine (0.5 = neutro), G = macchie larghe, B = crepe
  intonaco-n.webp   normali della grana fine

  python3 intonaco.py <cartella dei modelli del gioco>
"""
import sys, os
import numpy as np
from scipy import ndimage
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rumore import fbm, voronoi, sasso, normali, sl, salva_normali, N

out = sys.argv[1]
n1 = fbm(301, 2.4, 1); n2 = fbm(302, 1.2, 10); n3 = fbm(303, 0.6, 50)
# pennellate: rumore stirato in orizzontale e in diagonale, come la calce data a pennello largo
pa = ndimage.gaussian_filter(fbm(304, 0.5, 40), (1.2, 3.5), mode="wrap")
pb = ndimage.gaussian_filter(fbm(305, 0.5, 40), (3.0, 1.4), mode="wrap")
penn = 0.45 * pa / pa.std() + 0.3 * pb / pb.std() + 0.5 * fbm(309, 1.6, 4)
granelli = sasso(306, 500, 0.0012, 0.0035)
d1, d2, _ = voronoi(307, 9)
crepe = (1 - sl(d2 - d1, 0.0, 0.035)) * sl(fbm(308, 1.4, 2), 0.4, 1.4)
fine = 0.5 + 0.10 * penn + 0.05 * n2 + 0.03 * n3 - 0.10 * granelli - 0.22 * crepe
larghe = 0.5 + 0.2 * n1
R = np.clip(fine, 0, 1); G = np.clip(larghe, 0, 1); B = np.clip(crepe, 0, 1)
Image.fromarray((np.stack([R, G, B], -1) * 255).astype(np.uint8), "RGB").save(os.path.join(out, "intonaco.webp"), quality=85, method=6)
h = 0.5 + 0.12 * penn + 0.04 * n3 - 0.12 * granelli - 0.25 * crepe
salva_normali(os.path.join(out, "intonaco-n.webp"), normali(ndimage.gaussian_filter(h, 0.6, mode="wrap"), 6))
print("intonaco", R.mean().round(3), R.std().round(3))
