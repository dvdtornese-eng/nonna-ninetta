#!/usr/bin/env python3
"""Controlla i file di audio/effetti: picco vero (4×) non sopra −3 dBFS, niente clic a inizio e fine, cicli senza salti.

    python misura.py        # esce con errore se qualcosa non va
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

CICLI = ("amb_", "mestolo_", "versa_1", "friggere_", "secchiata_")


def db(v):
    return 20 * np.log10(max(v, 1e-9))


def main():
    guai, peggio, quanti = [], -99.0, 0
    for f in sorted((Path(__file__).resolve().parent / "effetti").glob("*.ogg")):
        x, _ = sf.read(f, dtype="float64")
        vero = db(np.abs(signal.resample_poly(x, 4, 1)).max())
        peggio, quanti = max(peggio, vero), quanti + 1
        if vero > -3.0:
            guai.append(f"{f.name}: picco {vero:.1f} dBFS")
        if f.name.startswith(CICLI):  # il salto fra ultimo e primo campione non deve spiccare sugli altri passi
            if abs(x[0] - x[-1]) > np.percentile(np.abs(np.diff(x)), 99.9):
                guai.append(f"{f.name}: salto alla giunzione del ciclo")
        elif max(db(abs(x[0])), db(abs(x[-1]))) > -40.0:
            guai.append(f"{f.name}: clic a inizio o fine")
    print(f"{quanti} file, picco vero peggiore {peggio:.2f} dBFS, guai {len(guai)}")
    print("\n".join(guai))
    sys.exit(1 if guai else 0)


if __name__ == "__main__":
    main()
