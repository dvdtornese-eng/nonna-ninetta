"""Disegna le illustrazioni dei piatti (Blender come modulo Python: pip install bpy pillow).

  python disegna.py --uscita /tmp/piatti [slug …]        solo gli slug dati, oppure tutti
  python disegna.py --uscita DIR --bozza [slug …]        piccole e veloci, per guardarle
"""
import argparse
import os
import sys
import time
import traceback

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
from menu import PIATTI  # noqa: E402
from PIL import Image  # noqa: E402


def disegna(slug, uscita, bozza):
    _didascalia, _alt, tav, f, scatto = PIATTI[slug]
    kit.seme(slug)
    kit.prepara(*((480, 360, 16) if bozza else (1000, 750, 32)))
    kit.tavola(tav)
    f()
    png = os.path.join(uscita, slug + '.png')
    kit.scatta(png, **scatto)
    Image.open(png).convert('RGB').save(os.path.join(uscita, slug + '.webp'), 'WEBP', quality=82, method=6)
    os.remove(png)


if __name__ == '__main__':
    p = argparse.ArgumentParser()
    p.add_argument('slug', nargs='*')
    p.add_argument('--uscita', required=True)
    p.add_argument('--bozza', action='store_true')
    p.add_argument('--salta-fatti', action='store_true')
    a = p.parse_args()
    os.makedirs(a.uscita, exist_ok=True)
    falliti = []
    for slug in (a.slug or list(PIATTI)):
        if a.salta_fatti and os.path.exists(os.path.join(a.uscita, slug + '.webp')):
            continue
        t = time.time()
        try:
            disegna(slug, a.uscita, a.bozza)
            print('FATTO %s %.0f s' % (slug, time.time() - t), flush=True)
        except Exception:
            falliti.append(slug)
            print('ERRORE %s\n%s' % (slug, traceback.format_exc(limit=4)), flush=True)
    print('FINE falliti=%s' % falliti, flush=True)
