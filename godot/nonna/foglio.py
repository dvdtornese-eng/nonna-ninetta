#!/usr/bin/env python3
"""Mette più foto in un foglio solo, con il nome sotto. Uso: nonna/foglio.py uscita.png colonne larghezza file…"""
import os
import sys

from PIL import Image, ImageDraw

uscita, colonne, largo = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
foto = [p for p in sys.argv[4:] if os.path.exists(p)]
pezzi = []
for p in foto:
    im = Image.open(p).convert("RGB")
    im = im.resize((largo, round(im.height * largo / im.width)))
    d = ImageDraw.Draw(im)
    nome = os.path.splitext(os.path.basename(p))[0]
    d.rectangle([0, 0, 8 + 6 * len(nome), 14], fill=(0, 0, 0))
    d.text((3, 1), nome, fill=(255, 255, 255))
    pezzi.append(im)
alto = pezzi[0].height
righe = (len(pezzi) + colonne - 1) // colonne
foglio = Image.new("RGB", (colonne * largo, righe * alto), (20, 20, 20))
for i, im in enumerate(pezzi):
    foglio.paste(im, ((i % colonne) * largo, (i // colonne) * alto))
foglio.save(uscita)
