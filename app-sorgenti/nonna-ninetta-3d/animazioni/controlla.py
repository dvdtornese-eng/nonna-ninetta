"""Controlla che le mani tocchino davvero ciò che dicono di toccare.

    python controlla.py [Sala,Tavola,...]        (senza nomi: tutte le scene che hanno prese)

Per ogni scena cuoce il gesto (come fai.py, senza scrivere niente) e misura:
- portata: quanto il palmo vero (dopo la cinematica inversa) resta lontano dal bersaglio, in ogni istante.
  Sopra 1 cm il braccio non ci arriva: il bersaglio è troppo lontano o il corpo non si china abbastanza;
- prese: negli istanti in cui una mano stringe un oggetto (Oggetto.prendi), quanto il palmo si scosta dal punto di
  presa al momento in cui lo prende e in cui lo lascia, e di quanto l'oggetto salta in quei due fotogrammi; e, per tutto
  il tempo in cui lo tiene, di quanto il verso della mano vera si scosta dal bersaglio (sopra 15° l'oggetto si storce);
  Un salto sopra 5 mm si vede: l'oggetto «teletrasporta» in mano o sul tavolo.
Esce con codice 1 se qualcosa supera i limiti.
"""
import sys, os
import numpy as np
QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from nucleo import *
from gesti import cuoci
import fai

PORTATA_CM, SALTO_CM, GRADI, GRADI_PRESA = 1.0, 0.5, 8.0, 15.0


def angolo(a, b):
    a, b = unita(np.asarray(a, float)), unita(np.asarray(b, float))
    return float(np.degrees(np.arccos(np.clip(np.dot(a, b), -1, 1))))


def controlla(rig, scena, fps=30):
    c = cuoci(rig, scena, fps=fps)
    ts, stati, bers = c["t"], c["stati"], c["bersagli"]
    m = len(stati); male = []
    # 1) portata, in ogni istante
    peggio = {}
    for lato in ("Left", "Right"):
        e = [float(np.linalg.norm(stati[i].palmo(lato) - bers[lato][i]["pos"])) for i in range(m)]
        i = int(np.argmax(e)); peggio[lato] = (e[i] * 100, ts[i])
        if e[i] * 100 > PORTATA_CM: male.append(f"portata {lato}: {e[i]*100:.1f} cm a {ts[i]:.2f} s")
    righe = [f"{scena.nome:10s} portata: sinistra {peggio['Left'][0]:.2f} cm ({peggio['Left'][1]:.2f} s), destra {peggio['Right'][0]:.2f} cm ({peggio['Right'][1]:.2f} s)"]
    # 2) le prese
    if hasattr(scena, "contatti"):
        idx = lambda t: min(m - 1, max(0, int(round(t * fps))))
        for lato, t0, t1 in scena.contatti():
            for quando, t in (("prende", t0), ("lascia", t1)):
                i = idx(t)
                S, b = stati[i], bers[lato][i]
                d = np.linalg.norm(S.palmo(lato) - b["pos"]) * 100
                f, n, _ = S.assi_mano(lato)
                a = max(angolo(f, b["f"]), angolo(n, b["n"]))
                riga = f"  {lato:5s} {quando:6s} a {t:5.2f} s: palmo a {d:.2f} cm, verso {a:.1f}°"
                if d > PORTATA_CM or a > GRADI: male.append(riga.strip())
                righe.append(riga)
            # mentre la tiene: l'oggetto segue il palmo vero, quindi se la mano si gira rispetto al bersaglio (polso al
            # limite, gomito che si ribalta) anche l'oggetto si gira (il chiusino del forno finiva a testa in giù, 10/12)
            peg, tp = 0.0, t0
            for i in range(idx(t0), idx(t1) + 1):
                f, n, _ = stati[i].assi_mano(lato); b = bers[lato][i]
                a = max(angolo(f, b["f"]), angolo(n, b["n"]))
                if a > peg: peg, tp = a, ts[i]
            riga = f"  {lato:5s} tiene  da {t0:5.2f} a {t1:5.2f} s: il verso si scosta al più di {peg:.1f}° ({tp:.2f} s)"
            if peg > GRADI_PRESA: male.append(riga.strip())
            righe.append(riga)
        # i salti degli oggetti: fra un fotogramma e il successivo, rispetto al moto dei vicini
        for nome, (po, ro, sc) in c["oggetti"].items():
            v = np.linalg.norm(np.diff(po, axis=0), axis=1) * 100
            for i in range(1, len(v) - 1):
                if sc[i][0] < 1e-6 or sc[i + 1][0] < 1e-6: continue          # nascosto: può spostarsi dove vuole
                atteso = max(v[i - 1], v[i + 1])
                if v[i] > SALTO_CM and v[i] > 2.5 * atteso:
                    s = f"salto di {nome}: {v[i]:.2f} cm fra {ts[i]:.2f} e {ts[i+1]:.2f} s (intorno {atteso:.2f})"
                    male.append(s); righe.append("  " + s)
    return righe, male


def main():
    nomi = sys.argv[1].split(",") if len(sys.argv) > 1 else None
    rig = Scheletro(fai.MODELLO)
    tutto = []
    for cl in fai.scene():
        s = cl(rig)
        if nomi and s.nome not in nomi: continue
        if not nomi and not hasattr(s, "contatti"): continue
        righe, male = controlla(rig, s)
        print("\n".join(righe)); tutto += [f"{s.nome}: {x}" for x in male]
    print("\nDA SISTEMARE:" if tutto else "\ntutto a posto", *tutto, sep="\n  ")
    sys.exit(1 if tutto else 0)


if __name__ == "__main__": main()
