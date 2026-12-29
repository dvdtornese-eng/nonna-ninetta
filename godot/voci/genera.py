#!/usr/bin/env python3
"""Registra la voce della nonna (VoxCPM2, voce di riferimento.flac) per le frasi fisse e per le ricette.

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
import random
import re
import subprocess
import sys
import time
import unicodedata
from difflib import SequenceMatcher
from functools import lru_cache
from math import gcd
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

import testi
import trattamento as T

QUI = Path(__file__).resolve().parent
AUDIO = QUI.parent / "audio"
CACHE = QUI / "cache"
MODELLO = os.environ.get("VOXCPM", "openbmb/VoxCPM2")     # Apache 2.0
RIFERIMENTO = QUI / "riferimento.flac"                  # la voce, nata da una descrizione: nessuna persona copiata
TESTO_RIFERIMENTO = ("Ciao, bèddu mèu! Oggi facciamo le orecchiette, come le faceva mia madre. "
                     "Piano piano, con le mani: la pasta non vuole fretta. E assaggia, che il sale si sente solo così.")
KBPS = "48k"

_modello = None


def modello():
    global _modello
    if _modello is None:
        import torch
        from voxcpm import VoxCPM
        from voxcpm.model import voxcpm2
        torch.set_num_threads(int(os.environ.get("FILI", max(1, os.cpu_count() // 2))))   # i core veri
        voxcpm2.pick_runtime_dtype = lambda *_: "float32"    # in bfloat16 le CPU senza istruzioni apposta sono lentissime
        _modello = VoxCPM.from_pretrained(MODELLO, load_denoiser=False, optimize=False, device="cpu")
        # la voce di riferimento si legge una volta sola, non a ogni frase
        _modello.tts_model.build_prompt_cache = lru_cache(maxsize=1)(_modello.tts_model.build_prompt_cache)
    return _modello


def impronta(testo: str) -> str:
    """Cambia se cambia qualcosa che cambia il suono."""
    voce = hashlib.md5(RIFERIMENTO.read_bytes()).hexdigest()[:8]
    base = json.dumps([testi.pronuncia(testo), "voxcpm2", voce, T.LUFS, 2], ensure_ascii=False)
    return testi.chiave(testo) + "-" + hashlib.md5(base.encode()).hexdigest()[:8]


def spezzoni(testo: str, massimo: int = 220) -> list:
    """I testi lunghi si dicono a gruppi di frasi: la voce resta stabile."""
    pezzi, ora = [], ""
    for frase in re.split(r"(?<=[.!?;:…])\s+", testo):
        if ora and len(ora) + len(frase) + 1 > massimo:
            pezzi.append(ora)
            ora = frase
        else:
            ora = f"{ora} {frase}".strip()
    return pezzi + [ora]


def sintetizza(testo: str, seme: int) -> np.ndarray:
    import torch
    m = modello()
    torch.manual_seed(seme)
    np.random.seed(seme)
    random.seed(seme)
    y = m.generate(text=testo, prompt_wav_path=str(RIFERIMENTO), prompt_text=TESTO_RIFERIMENTO,
                   reference_wav_path=str(RIFERIMENTO), cfg_value=2.0, inference_timesteps=10, max_len=600, retry_badcase=False)
    fr = m.tts_model.sample_rate
    d = gcd(fr, T.FREQ)
    return resample_poly(np.asarray(y, dtype=np.float64), T.FREQ // d, fr // d)


BASTA = 0.85        # quanta parte del testo deve ritrovare l'ascolto
TENTATIVI = 6
ACUTA_HZ = 304      # la voce sta sui 228 Hz: cinque semitoni sopra è uno strillo, non più la nonna
MOZZA_DB = -12.0    # finale più forte di così: l'ultima parola è tagliata
_orecchio = None


def trascrivi(y: np.ndarray) -> str:
    global _orecchio
    if _orecchio is None:
        from faster_whisper import WhisperModel
        _orecchio = WhisperModel("small", device="cpu", compute_type="int8")
    pezzi, _ = _orecchio.transcribe(resample_poly(y, 2, 3).astype(np.float32), language="it")
    return " ".join(p.text for p in pezzi)


def lettere(testo: str) -> str:
    """Solo le lettere, senza accenti; i numeri scritti a parole, come li dice la voce."""
    if re.search(r"\d", testo):
        from num2words import num2words
        testo = re.sub(r"\d+", lambda m: num2words(int(m[0]), lang="it"), testo)
    return re.sub(r"[^a-z]", "", unicodedata.normalize("NFD", testo.lower()))


def somiglianza(detto: str, atteso: str) -> float:
    return SequenceMatcher(None, lettere(detto), lettere(atteso), autojunk=False).ratio()


def di_pezzo(pezzo: str, seme: int) -> np.ndarray:
    """Il pezzo detto e riascoltato: se non si capisce, strilla o finisce mozzato si rifà con un altro seme
    e si tiene il migliore."""
    meglio = (-1.0, None)
    for n in range(TENTATIVI):
        y = T.rifila(sintetizza(pezzo, seme + 1000 * n))
        voto = somiglianza(trascrivi(y), pezzo) - 0.25 * (T.finale(y) > MOZZA_DB) - 0.2 * (T.tono(y) > ACUTA_HZ)
        if voto > meglio[0]:
            meglio = (voto, y)
        if voto >= BASTA:
            break
    if meglio[0] < BASTA:
        print(f"  da riascoltare ({meglio[0]:.2f}): {pezzo}", flush=True)
    return meglio[1]


def registra(testo: str) -> np.ndarray:
    f = CACHE / (impronta(testo) + ".flac")
    if f.exists():
        return sf.read(f)[0]
    seme = int(testi.chiave(testo), 16) % 2**31
    pausa = np.zeros(int(0.3 * T.FREQ))
    parti = []
    for i, pezzo in enumerate(spezzoni(testi.pronuncia(testo))):
        parti += [pausa] * bool(i) + [di_pezzo(pezzo, seme + i)]
    y = T.pareggia(np.concatenate(parti))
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


def impacca(frasi: list, destinazione: Path, nome: str, prima: dict = None) -> dict:
    """Un file solo per gruppo: un MP3 per frase, uno dopo l'altro (il file intero si ascolta anche così).
    Il gioco taglia il pezzo che gli serve e decodifica solo quello. Torna
    {chiave: [nome, primo byte, byte, inizio s, fine s, bocca]}."""
    pezzi, voci, byte, t = [], {}, 0, 0.0
    vecchio = destinazione.read_bytes() if prima and destinazione.exists() else b""
    for i, testo in enumerate(frasi):
        k = testi.chiave(testo)
        # con --solo-mancanti le frasi già registrate si riprendono dal file di prima, byte per byte (senza cache/)
        v = next((prima[c] for c in (k, f"{k}@{nome}") if c in prima and prima[c][0] == nome
                  and prima[c][1] + prima[c][2] <= len(vecchio)), None) if prima else None
        dati, x = (vecchio[v[1]:v[1] + v[2]], None) if v else comprimi_frase(testo)
        durata = len(dati) * 8 / (int(KBPS[:-1]) * 1000)      # durata vera del pezzo, riempimento del codificatore compreso
        ritardo = 1105 / T.FREQ                                # silenzio che il codificatore mette in testa
        voci[testi.chiave(testo)] = [nome, byte, len(dati), round(t, 3), round(t + durata, 3),
                                     v[5] if v else "0" * round(ritardo / 0.05) + T.inviluppo_bocca(x)]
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
    a.add_argument("--rifai", default="", help="JSON con le chiavi delle frasi venute male: con --solo-mancanti si registrano di nuovo")
    a.add_argument("--escludi", default="", help="ricettario di un altro giro in corso: con --parte si saltano le sue frasi")
    a.add_argument("--parte", type=int, default=-1, help="registra solo la parte N di --di, senza scrivere i file del gioco")
    a.add_argument("--di", type=int, default=1)
    arg = a.parse_args()
    CACHE.mkdir(exist_ok=True)
    elenco = testi.ricette(arg.ricette)
    fisse = testi.frasi_fisse(elenco)
    prima = leggi_indice() if arg.solo_mancanti else {}
    if arg.rifai:
        via = set(json.loads(Path(arg.rifai).read_text()))
        prima = {k: v for k, v in prima.items() if k.split("@")[0] not in via}
    if arg.parte >= 0:
        chiavi = {testi.chiave(t) for t in fisse}
        tutte = [("", t) for t in fisse] + [(r["slug"], t) for r in sorted(elenco, key=lambda r: r["slug"]) for t in testi.frasi_ricetta(r, chiavi)]
        tutte = [t for nome, t in tutte if not any(c in prima and prima[c][0] == nome
                                                   for c in (testi.chiave(t), f"{testi.chiave(t)}@{nome}"))]
        if arg.escludi:  # le frasi che un altro giro sta già registrando
            altre = testi.ricette(arg.escludi)
            fatte = {testi.chiave(t) for t in testi.frasi_fisse(altre)}
            fatte |= {testi.chiave(t) for r in altre for t in testi.frasi_ricetta(r, fatte)}
            tutte = [t for t in tutte if testi.chiave(t) not in fatte]
        mie = list({impronta(t): t for t in tutte}.values())[arg.parte::arg.di]
        for i, t in enumerate(mie):
            da = time.time()
            y = registra(t)
            print(f"  {i + 1}/{len(mie)}: {len(y) / T.FREQ:.1f} s di voce in {time.time() - da:.0f} s", flush=True)
        return
    voci = gia_registrate(prima, fisse, AUDIO / "voci_fisse.mp3", "")
    if voci is None:
        voci = impacca(fisse, AUDIO / "voci_fisse.mp3", "", prima)
    chiavi_fisse = set(voci)
    versioni = {"": hashlib.md5((AUDIO / "voci_fisse.mp3").read_bytes()).hexdigest()[:8]}
    saltate = 0
    for r in sorted(elenco, key=lambda r: (r.get("stato", "pubblicata") != "pubblicata", r["slug"])):   # prima ciò che si vede
        if arg.solo and r["slug"] != arg.solo:
            continue
        uscita = QUI / "ricette" / f"{r['slug']}.mp3"
        frasi = testi.frasi_ricetta(r, chiavi_fisse)
        nuove = gia_registrate(prima, frasi, uscita, r["slug"])
        if nuove is None:
            if arg.pronte and r.get("stato", "pubblicata") != "pubblicata" and not all(
                    (CACHE / (impronta(t) + ".flac")).exists() for t in frasi):
                saltate += 1
                continue
            nuove = impacca(frasi, uscita, r["slug"], prima)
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
