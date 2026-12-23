#!/usr/bin/env python3
"""Rifà le maglie delle bestie in animali/modelli/: asino, gatto, cane (scheletro nostro, li muove quadrupede.gd),
gallina, gallo e pulcino (scheletro e clip di sorgenti/); di ognuno anche la versione «-leggera». Vuole solo numpy.
Uso: python3 godot/animali/strumenti/modella.py godot/animali/modelli [asino gatto cane gallina gallo pulcino]"""
import os
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)  # con «python3 -I» la cartella dello script non c'è

import forme  # noqa: E402
import glb  # noqa: E402
import pennuti  # noqa: E402
import quadrupedi  # noqa: E402

if __name__ == "__main__":
    dest = sys.argv[1]
    quali = sys.argv[2:] or ["asino", "gatto", "cane", "gallina", "gallo", "pulcino"]
    for nome, leggera in [(n, l) for n in quali for l in (False, True)]:
        forme.Animale.leggera = leggera
        coda = "-leggera" if leggera else ""
        file = f"{dest}/{nome}{coda}.glb"
        if hasattr(quadrupedi, nome):
            a = getattr(quadrupedi, nome)()
            m = a.tutto()
            glb.scrivi(a, m, file, nome)
        else:
            sorgente = f"{QUI}/sorgenti/{nome}.glb"
            a = getattr(pennuti, nome)(sorgente)
            m = a.tutto()
            glb.rivesti(sorgente, m, file, nome)
        print(nome + coda, len(m["T"]), "triangoli,", len(m["V"]), "vertici,", os.path.getsize(file) // 1024, "KB")
