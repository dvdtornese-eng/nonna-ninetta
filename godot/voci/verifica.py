#!/usr/bin/env python3
"""Controlla con i numeri tutti i file audio: durata, volume (LUFS), picco, silenzi ai bordi, clic, cicli, pesi.

    /home/claude/voci/v/bin/python verifica.py [--trascrivi CARTELLA_MODELLO_SHERPA]

Con --trascrivi (serve sherpa-onnx e un modello Whisper ONNX) fa anche ascoltare le frasi a un riconoscitore
locale e riporta quante parole capisce: è la misura della chiarezza. Esce con 1 se qualcosa è fuori misura.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np

import testi
import trattamento as T

QUI = Path(__file__).resolve().parent
AUDIO = QUI.parent / "audio"


def leggi(percorso_o_byte, freq=T.FREQ) -> np.ndarray:
    ingresso = "-" if isinstance(percorso_o_byte, bytes) else str(percorso_o_byte)
    u = subprocess.run(["ffmpeg", "-v", "error", "-i", ingresso, "-f", "f32le", "-ac", "1", "-ar", str(freq), "-"],
                       input=percorso_o_byte if ingresso == "-" else None, capture_output=True, check=True)
    return np.frombuffer(u.stdout, dtype=np.float32).astype(np.float64)


def indice() -> dict:
    voci = {}
    for m in re.finditer(r'^\t"([^"]+)": \["([^"]*)", (\d+), (\d+), ([\d.]+), ([\d.]+), "(\d*)"\],$',
                         (AUDIO / "indice_voce.gd").read_text(), re.M):
        voci[m[1]] = (m[2], int(m[3]), int(m[4]), float(m[5]), float(m[6]), m[7])
    return voci


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--trascrivi", default="")
    a.add_argument("--ricette", default="", help="JSON del ricettario: controlla che ogni testo abbia la sua voce")
    arg = a.parse_args()
    guai = []
    voci = indice()
    file = {"": AUDIO / "voci_fisse.mp3", **{f.stem: f for f in (QUI / "ricette").glob("*.mp3")}}
    dati = {k: f.read_bytes() for k, f in file.items()}

    volumi, picchi, durate, testa, coda = [], [], [], [], []
    for k, (nome, da, quanti, t0, t1, bocca) in voci.items():
        x = leggi(dati[nome][da:da + quanti])
        durate.append(len(x) / T.FREQ)
        volumi.append(T.lufs(x))
        picchi.append(20 * np.log10(np.abs(x).max() + 1e-9))
        vivo = np.nonzero(np.abs(x) > 10 ** (-45 / 20))[0]
        testa.append(vivo[0] / T.FREQ)
        coda.append((len(x) - vivo[-1]) / T.FREQ)
        bordo = max(np.abs(x[:48]).max(), np.abs(x[-48:]).max())
        if not 0.3 < durate[-1] < 30:
            guai.append(f"{k}: durata {durate[-1]:.2f} s")
        if abs(volumi[-1] - T.LUFS) > 1.5:
            guai.append(f"{k}: volume {volumi[-1]:.1f} LUFS")
        if picchi[-1] > -0.3:
            guai.append(f"{k}: picco {picchi[-1]:.1f} dBFS")
        if bordo > 0.02:
            guai.append(f"{k}: bordo a {bordo:.3f}, rischio di clic")
        if testa[-1] > 0.15 or coda[-1] > 0.25:
            guai.append(f"{k}: silenzio {testa[-1]:.2f}/{coda[-1]:.2f} s")
    fisse = dati[""]
    peso = sum(map(len, dati.values()))
    print(f"voce: {len(voci)} frasi, {sum(durate) / 60:.1f} min; durata {min(durate):.2f}–{max(durate):.2f} s")
    print(f"  volume {min(volumi):.1f}…{max(volumi):.1f} LUFS (media {np.mean(volumi):.2f}); picco massimo {max(picchi):.1f} dBFS")
    print(f"  silenzio in testa max {max(testa):.3f} s, in coda max {max(coda):.3f} s")
    print(f"  peso {peso / 1e6:.2f} MB (fisse {len(fisse) / 1e6:.2f} MB, {len(dati) - 1} ricette)")
    if peso > 40e6 or len(fisse) > 3e6:
        guai.append("voce oltre il tetto di peso")

    if arg.ricette:
        elenco = testi.ricette(arg.ricette)
        fisse_t = testi.frasi_fisse(elenco)
        chiavi = {testi.chiave(t) for t in fisse_t}
        mancanti = [t for t in fisse_t if testi.chiave(t) not in voci]
        for r in elenco:
            mancanti += [t for t in testi.frasi_ricetta(r, chiavi)
                         if testi.chiave(t) not in voci and testi.chiave(t) + "@" + r["slug"] not in voci]
        print(f"  testi senza voce: {len(mancanti)}")
        guai += [f"manca la voce: {t}" for t in mancanti[:10]]

    # ambiente ed effetti
    peso_fx = 0
    for f in sorted((AUDIO / "effetti").glob("*.ogg")):
        x = leggi(f, 32000)
        peso_fx += f.stat().st_size
        picco = 20 * np.log10(np.abs(x).max() + 1e-9)
        if picco > -0.5 or picco < -20:
            guai.append(f"{f.name}: picco {picco:.1f} dBFS")
        if f.name.startswith(("amb_", "mestolo_", "versa_1", "friggere_", "secchiata_")):  # i cicli, come in audio/misura.py
            salto = abs(x[0] - x[-1])
            normale = np.percentile(np.abs(np.diff(x)), 99.5)
            rms = [np.sqrt(np.mean(p ** 2)) for p in (x[:32000], x[-32000:])]    # il primo e l'ultimo secondo
            print(f"  {f.stem}: {len(x) / 32000:.1f} s, picco {picco:.1f}, rms {20 * np.log10(np.sqrt(np.mean(x ** 2))):.1f} dB, "
                  f"giunta {salto:.4f} (passo tipico 99,5%: {normale:.4f})")
            if salto > max(normale * 1.5, 0.02) or max(rms) / (min(rms) + 1e-9) > 4:
                guai.append(f"{f.name}: il ciclo si sente alla giunta")
        elif max(abs(x[0]), abs(x[-1])) > 0.02:
            guai.append(f"{f.name}: comincia o finisce di colpo")
    print(f"ambiente ed effetti: {len(list((AUDIO / 'effetti').glob('*.ogg')))} file, {peso_fx / 1e6:.2f} MB")
    if peso_fx > 2.5e6:
        guai.append("effetti oltre 2,5 MB")

    if arg.trascrivi:
        chiarezza(Path(arg.trascrivi), voci, dati, arg.ricette)

    print("\n".join(guai[:40]) if guai else "tutto nelle misure")
    sys.exit(1 if guai else 0)


def chiarezza(modello: Path, voci: dict, dati: dict, ricette: str):
    import sherpa_onnx
    r = sherpa_onnx.OfflineRecognizer.from_whisper(
        encoder=str(modello / "small-encoder.int8.onnx"), decoder=str(modello / "small-decoder.int8.onnx"),
        tokens=str(modello / "small-tokens.txt"), language="it", task="transcribe", num_threads=2)
    elenco = testi.ricette(ricette)
    fisse = testi.frasi_fisse(elenco)
    chiavi = {testi.chiave(t) for t in fisse}
    tutte = fisse + [t for x in elenco for t in testi.frasi_ricetta(x, chiavi)]
    campione = fisse + tutte[len(fisse)::6]      # tutte le fisse e una frase di ricetta ogni sei
    errori = parole_tot = 0
    peggiori = []
    for testo in campione:
        v = voci.get(testi.chiave(testo))
        if not v:
            continue
        x = leggi(dati[v[0]][v[1]:v[1] + v[2]], 16000)
        flusso = r.create_stream()
        flusso.accept_waveform(16000, x.astype(np.float32))
        r.decode_stream(flusso)
        e, n = distanza(parole(testo), parole(flusso.result.text))
        errori += e
        parole_tot += n
        if n and e / n > 0.34:
            peggiori.append((e / n, testo, flusso.result.text.strip()))
    print(f"chiarezza: {len(campione)} frasi, parole riconosciute {100 * (1 - errori / parole_tot):.1f}% "
          f"({errori} errori su {parole_tot}); frasi con oltre un terzo di errori: {len(peggiori)}")
    for q, detto, sentito in sorted(peggiori, reverse=True)[:25]:
        print(f"  {q:.0%}  «{detto}» → «{sentito}»")


NUMERI = {"10": "dieci", "20": "venti", "25": "venticinque", "30": "trenta", "40": "quaranta", "180": "centottanta",
          "200": "duecento", "220": "duecentoventi", "400": "quattrocento", "1": "uno", "2": "due", "3": "tre",
          "4": "quattro", "5": "cinque", "6": "sei", "7": "sette", "8": "otto", "9": "nove"}


def parole(testo: str) -> list:
    t = testi.pronuncia(testo).lower().translate(str.maketrans("àèéìíòóùú", "aeeiioouu"))
    return [NUMERI.get(p, p) for p in re.findall(r"[a-z0-9]+", t)]


def distanza(a: list, b: list):
    d = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        prima, d[0] = d[0], i
        for j, y in enumerate(b, 1):
            prima, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, prima + (x != y))
    return d[-1], len(a)


if __name__ == "__main__":
    main()
