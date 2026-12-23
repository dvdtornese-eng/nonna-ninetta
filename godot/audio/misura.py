#!/usr/bin/env python3
"""Controlla i file di audio/effetti: picco vero (4×) non sopra −3 dBFS, niente clic a inizio e fine, cicli senza salti,
e volumi pari dentro ogni famiglia (passi, gesti, versi, interfaccia, avvisi, suoni continui).

    python misura.py        # esce con errore se qualcosa non va
    python misura.py -v     # in più, la forza di ogni file

La forza è quella che si sente col telefono: filtro K (BS.1770), niente sotto i 150 Hz, i 100 ms più pieni (tutto il file
per i cicli), più i dB di `LIVELLO_DB` in effetti_sonori.gd. Ambiente e voci lontane non hanno famiglia: il loro livello
lo decide ambiente_sonoro.gd.
"""
import re
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

QUI = Path(__file__).resolve().parent
CICLI = ("amb_", "mestolo_", "versa_1", "friggere_", "secchiata_")
# famiglia → (traguardo, scarto concesso, nomi)
FAMIGLIE = {
    "passi": (-23.0, 2.5, "passo_ghiaia passo_terra passo_erba passo_foglie passo_bagnato passo_pietra passo_cotto"),
    "gesti": (-21.0, 3.0, "farina taglio secchio_giu secchio_su versa_acqua legna mescola vapore zappa semina soffia "
                          "barattolo olive posa impasto coltello spolvera mattarello orecchietta piatto bicchiere cesto "
                          "tonfo versa_fine forno_apre forno_chiude pala sfrigolio porta"),
    "versi": (-16.0, 2.0, "asino cane gatto gallina gallo pulcino"),
    "interfaccia": (-24.0, 2.0, "tocco pagina voltapagina foglio"),
    "avvisi": (-15.0, 2.5, "timer festa bravo"),
    "continui": (-23.5, 2.0, "mestolo versa friggere secchiata"),
}
FUSA = {"gatto_3": -21.0}  # sono fusa, non un miagolio: restano più piano


def db(v):
    return 20 * np.log10(max(v, 1e-9))


def filtro_k(x, fs):
    """I due filtri di BS.1770 (scaffale acuto e passa-alto), rifatti alla frequenza del file."""
    k = np.tan(np.pi * 1681.974450955533 / fs)
    q, vh = 0.7071752369554196, 10 ** (3.999843853973347 / 20)
    vb, a0 = vh ** 0.4996667741545416, 1 + k / q + k * k
    x = signal.lfilter([(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0],
                       [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], x)
    k, q = np.tan(np.pi * 38.13547087602444 / fs), 0.5003270373238773
    a0 = 1 + k / q + k * k
    return signal.lfilter([1, -2, 1], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], x)


def forza(x, fs, intero):
    y = filtro_k(signal.sosfilt(signal.butter(2, 150, "highpass", fs=fs, output="sos"), x), fs) ** 2
    if not intero:
        n = int(0.1 * fs)
        y = np.convolve(np.pad(y, (0, max(0, n - len(y)))), np.ones(n) / n, "valid")
    return -0.691 + 10 * np.log10(max(y.mean() if intero else y.max(), 1e-12))


def livelli():
    """La tabella LIVELLO_DB del gioco, letta dal sorgente: una sola copia dei numeri."""
    testo = (QUI / "effetti_sonori.gd").read_text(encoding="utf-8")
    blocco = re.search(r"const LIVELLO_DB := \{(.*?)\n\}", testo, re.S).group(1)
    return {n: float(v) for n, v in re.findall(r'&"(\w+)": (-?[\d.]+)', blocco)}


def main():
    guai, peggio, quanti = [], -99.0, 0
    tabella, medie = livelli(), {f: [] for f in FAMIGLIE}
    di_chi = {n: f for f, (_, _, nomi) in FAMIGLIE.items() for n in nomi.split()}
    for f in sorted((QUI / "effetti").glob("*.ogg")):
        x, fs = sf.read(f, dtype="float64")
        vero = db(np.abs(signal.resample_poly(x, 4, 1)).max())
        peggio, quanti = max(peggio, vero), quanti + 1
        if vero > -3.0:
            guai.append(f"{f.name}: picco {vero:.1f} dBFS")
        if f.name.startswith(CICLI):  # il salto fra ultimo e primo campione non deve spiccare sugli altri passi
            if abs(x[0] - x[-1]) > np.percentile(np.abs(np.diff(x)), 99.9):
                guai.append(f"{f.name}: salto alla giunzione del ciclo")
        elif max(db(abs(x[0])), db(abs(x[-1]))) > -40.0:
            guai.append(f"{f.name}: clic a inizio o fine")
        nome = re.sub(r"_\d+$", "", f.stem)
        if nome not in di_chi:
            continue
        famiglia = di_chi[nome]
        traguardo, scarto, _ = FAMIGLIE[famiglia]
        traguardo = FUSA.get(f.stem, traguardo)
        in_piu = tabella.get(f.stem, tabella.get(nome, 0.0))
        sentito = forza(x, fs, famiglia == "continui") + in_piu
        medie[famiglia].append(sentito)
        if "-v" in sys.argv:
            print(f"{f.stem:18s} {famiglia:12s} {sentito:6.1f}  ({in_piu:+.1f} dB)")
        if abs(sentito - traguardo) > scarto:
            guai.append(f"{f.name}: {sentito:.1f} dB, la famiglia «{famiglia}» sta a {traguardo:.0f} ± {scarto:g}")
        if vero + in_piu > -1.0:
            guai.append(f"{f.name}: con {in_piu:+.1f} dB il picco arriva a {vero + in_piu:.1f} dBFS")
    for famiglia, v in medie.items():
        print(f"{famiglia:12s} da {min(v):6.1f} a {max(v):6.1f} dB (traguardo {FAMIGLIE[famiglia][0]:.0f})")
    print(f"{quanti} file, picco vero peggiore {peggio:.2f} dBFS, guai {len(guai)}")
    print("\n".join(guai))
    sys.exit(1 if guai else 0)


if __name__ == "__main__":
    main()
