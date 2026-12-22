#!/usr/bin/env python3
"""Registra la voce della nonna (Kokoro, voce if_sara) per le frasi fisse e per le ricette.

    TORNIL_UTENTE=… TORNIL_PASSWORD=… nice -n 15 /home/claude/voci/v/bin/python genera.py
    … genera.py --ricette tutte.json        # ricettario già scaricato
    … genera.py --solo fave-e-cicorie       # una ricetta (e le frasi fisse)
    … genera.py --ricette tutte.json --pronte   # chiude il giro con ciò che è già registrato
Tutte le 150 ricette (anche in revisione): prima `php semi.php`, poi --ricette sul file che scrive.

Ogni frase lavorata resta in cache/: se si interrompe, riparte da dove era; se cambiano testo, pronuncia
o trattamento, si rifà solo quella. Scrive:
    ../audio/voci_fisse.mp3     le frasi fisse, in un pacco solo (nel pck)
    ricette/<slug>.mp3          una per ricetta (fuori dal pck, accanto alla pagina)
    ../audio/indice_voce.gd     chiave del testo → file, inizio, fine, inviluppo della bocca (nel pck)
"""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np
import soundfile as sf

import testi
import trattamento as T

QUI = Path(__file__).resolve().parent
AUDIO = QUI.parent / "audio"
CACHE = QUI / "cache"
MODELLI = Path(os.environ.get("KOKORO", "/home/claude/voci"))
KBPS = "32k"

_kokoro = None


def kokoro():
    global _kokoro
    if _kokoro is None:
        import onnxruntime as ort
        from kokoro_onnx import Kokoro
        o = ort.SessionOptions()
        o.intra_op_num_threads = 2      # la macchina è condivisa
        o.inter_op_num_threads = 1
        sessione = ort.InferenceSession(str(MODELLI / "kokoro-v1.0.onnx"), o, providers=["CPUExecutionProvider"])
        _kokoro = Kokoro.from_session(sessione, str(MODELLI / "voices-v1.0.bin"))
    return _kokoro


def impronta(testo: str) -> str:
    """Cambia se cambia qualcosa che cambia il suono."""
    nonna = dict(T.NONNA, passo=testi.passo(testo, T.NONNA["passo"]))
    base = json.dumps([testi.pronuncia(testo), testi.FONEMI, nonna, T.LUFS, 2], ensure_ascii=False)
    return testi.chiave(testo) + "-" + hashlib.md5(base.encode()).hexdigest()[:8]


def registra(testo: str) -> np.ndarray:
    f = CACHE / (impronta(testo) + ".flac")
    if f.exists():
        return sf.read(f)[0]
    k = kokoro()
    seme = int(testi.chiave(testo), 16)
    x, freq = k.create(testi.fonemi(k.tokenizer, testo), voice="if_sara", speed=testi.passo(testo, T.NONNA["passo"]), is_phonemes=True)
    assert freq == T.FREQ
    y = T.pareggia(T.rifila(T.vecchia(x, seme)))
    tmp = f.with_suffix(".tmp.flac")
    sf.write(tmp, y, T.FREQ)
    tmp.replace(f)
    return sf.read(f)[0]


def comprimi_frase(testo: str):
    """La frase in MP3 mono, senza intestazioni: i pezzi si possono mettere in fila in un file solo."""
    mp3 = CACHE / (impronta(testo) + f"-{KBPS}.mp3")
    x = registra(testo)
    if not mp3.exists():
        wav, tmp = CACHE / "_frase.wav", CACHE / "_frase.mp3"
        sf.write(wav, x, T.FREQ)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libmp3lame", "-b:a", KBPS, "-ac", "1",
                        "-map_metadata", "-1", "-id3v2_version", "0", "-write_xing", "0", str(tmp)], check=True)
        tmp.replace(mp3)
        wav.unlink()
    return mp3.read_bytes(), x


def impacca(frasi: list, destinazione: Path, nome: str) -> dict:
    """Un file solo per gruppo: un MP3 per frase, uno dopo l'altro (il file intero si ascolta anche così).
    Il gioco taglia il pezzo che gli serve e decodifica solo quello. Torna
    {chiave: [nome, primo byte, byte, inizio s, fine s, bocca]}."""
    pezzi, voci, byte, t = [], {}, 0, 0.0
    for i, testo in enumerate(frasi):
        dati, x = comprimi_frase(testo)
        durata = len(dati) * 8 / (int(KBPS[:-1]) * 1000)      # durata vera del pezzo, riempimento del codificatore compreso
        ritardo = 1105 / T.FREQ                                # silenzio che il codificatore mette in testa
        voci[testi.chiave(testo)] = [nome, byte, len(dati), round(t, 3), round(t + durata, 3),
                                     "0" * round(ritardo / 0.05) + T.inviluppo_bocca(x)]
        pezzi.append(dati)
        byte += len(dati)
        t += durata
        print(f"  {nome or 'fisse'} {i + 1}/{len(frasi)}", flush=True)
    destinazione.parent.mkdir(parents=True, exist_ok=True)
    destinazione.write_bytes(b"".join(pezzi))
    return voci


def leggi_indice() -> dict:
    """Le voci già scritte in indice_voce.gd: {chiave: [ricetta, primo byte, byte, inizio, fine, bocca]}."""
    f = AUDIO / "indice_voce.gd"
    if not f.exists():
        return {}
    righe = re.findall(r'^\t"([0-9a-f]+(?:@[a-z0-9-]+)?)": (\[.*\]),$', f.read_text(), re.M)
    return {k: json.loads(v) for k, v in righe}


def gia_registrate(prima: dict, frasi: list, file: Path, nome: str):
    """Le voci di un file già registrato, se l'indice le ha tutte; altrimenti None (il file si rifà intero)."""
    if not prima or not file.exists():
        return None
    esito = {}
    for testo in frasi:
        k = testi.chiave(testo)
        v = next((prima[c] for c in (k, f"{k}@{nome}") if c in prima and prima[c][0] == nome), None)
        if v is None or v[1] + v[2] > file.stat().st_size:
            return None
        esito[k] = v
    return esito


def scrivi_indice(voci: dict, versioni: dict):
    righe = ["extends RefCounted",
             "## Generato da voci/genera.py: non si modifica a mano.",
             "## chiave del testo → [ricetta («» = frasi fisse), primo byte, byte, inizio s, fine s,",
             "## bocca (una cifra ogni 50 ms)]. Il suffisso «@ricetta» è la stessa frase detta in un'altra ricetta.",
             "", "const VERSIONI := {"]
    righe += [f'\t"{k}": "{v}",' for k, v in sorted(versioni.items())]
    righe += ["}", "", "const FRASI := {"]
    righe += [f'\t"{k}": ["{v[0]}", {v[1]}, {v[2]}, {v[3]}, {v[4]}, "{v[5]}"],' for k, v in sorted(voci.items())]
    righe += ["}", ""]
    (AUDIO / "indice_voce.gd").write_text("\n".join(righe))


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--ricette", default="", help="JSON del ricettario già scaricato")
    a.add_argument("--pronte", action="store_true",
                   help="scrive l'indice con ciò che c'è già: registra solo le ricette pubblicate mancanti, le altre solo se tutte in cache/")
    a.add_argument("--solo", default="", help="slug di una sola ricetta (l'indice delle altre si perde)")
    a.add_argument("--solo-mancanti", action="store_true",
                   help="tiene le registrazioni già nell'indice (anche senza cache/) e registra solo ciò che manca")
    arg = a.parse_args()
    CACHE.mkdir(exist_ok=True)
    elenco = testi.ricette(arg.ricette)
    fisse = testi.frasi_fisse(elenco)
    prima = leggi_indice() if arg.solo_mancanti else {}
    voci = gia_registrate(prima, fisse, AUDIO / "voci_fisse.mp3", "")
    if voci is None:
        voci = impacca(fisse, AUDIO / "voci_fisse.mp3", "")
    chiavi_fisse = set(voci)
    versioni = {"": hashlib.md5((AUDIO / "voci_fisse.mp3").read_bytes()).hexdigest()[:8]}
    saltate = 0
    for r in sorted(elenco, key=lambda r: (r.get("stato", "pubblicata") != "pubblicata", r["slug"])):   # prima ciò che si vede
        if arg.solo and r["slug"] != arg.solo:
            continue
        if arg.pronte and r.get("stato", "pubblicata") != "pubblicata" and not all(
                (CACHE / (impronta(t) + ".flac")).exists() for t in testi.frasi_ricetta(r, chiavi_fisse)):
            saltate += 1
            continue
        uscita = QUI / "ricette" / f"{r['slug']}.mp3"
        frasi = testi.frasi_ricetta(r, chiavi_fisse)
        nuove = gia_registrate(prima, frasi, uscita, r["slug"])
        if nuove is None:
            nuove = impacca(frasi, uscita, r["slug"])
        # una frase uguale in due ricette resta registrata in tutte e due; l'indice ne tiene una per chiave
        for k, v in nuove.items():
            voci.setdefault(k if k not in voci else f"{k}@{r['slug']}", v)
        versioni[r["slug"]] = hashlib.md5(uscita.read_bytes()).hexdigest()[:8]
    if not arg.solo:   # via le registrazioni di ricette che non ci sono più
        for f in (QUI / "ricette").glob("*.mp3"):
            if f.stem not in versioni:
                f.unlink()
    scrivi_indice(voci, versioni)
    print("fatto:", len(voci), "frasi,", len(versioni) - 1, "ricette,", saltate, "ancora da registrare")


if __name__ == "__main__":
    main()
